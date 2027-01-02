extends RefCounted

const IntegratedModel := preload("res://scripts/core/integrated_model.gd")
const FirstRun := preload("res://scripts/core/first_run_model.gd")
const CoreLine := preload("res://scripts/save/core_line_state.gd")
const CoreStart := preload("res://scripts/core/core_start_model.gd")
const OpsModel := preload("res://scripts/core/operations_model.gd")
const Items := preload("res://scripts/core/items.gd")
const Integrated := preload("res://data/factory/integrated_rules.gd")
const Progression := preload("res://data/factory/integrated_progression.gd")

const VERSION := 1
const KIND := "factory_formal"
const MAX_COUNTER := 9007199254740991


static func failure(reason: String) -> Dictionary:
	return {"ok": false, "reason": reason}


static func success(extra: Dictionary = {}) -> Dictionary:
	return {"ok": true}.merged(extra)


static func snapshot(model: RefCounted, id: String, title: String, sequence: int) -> Dictionary:
	# Keep the existing sortable UTC string. Two different worlds can be
	# saved in the same second, and their sequence numbers are unrelated.
	var now := Time.get_unix_time_from_system()
	var seconds := floori(now)
	var saved_at := Time.get_datetime_string_from_unix_time(seconds) + ".%06d" % floori((now - seconds) * 1000000)
	var entities: Array = []
	for source in model.entities:
		var entity: Dictionary = source.duplicate(true)
		if entity.get("entry") is Vector2i:
			entity.entry = [entity.entry.x, entity.entry.y]
		entities.append(entity)
	entities.sort_custom(func(a, b): return int(a.id) < int(b.id))
	var research: Array = model.researched.keys()
	research.sort()
	var document := {
		"world_kind": KIND,
		"save_schema_version": VERSION,
		"world_id": id,
		"name": title,
		"sequence": sequence,
		"saved_at": saved_at,
		"ruleset_id": Integrated.RULESET_ID,
		"map_id": Integrated.MAP_ID,
		"supply_id": model.supply_id,
		"state": {
			"time": model.time,
			"remainder": model.remainder,
			"next_id": model.next_id,
			"next_batch": model.next_batch,
			"generated": model.generated,
			"completed": model.completed,
			"delivered": model.delivered,
			"delivered_batch": model.delivered_batch,
			"kits": model.kits.duplicate(),
			"bag": model.bag.duplicate(),
			"actor": model.actor.duplicate(true),
			"entities": entities,
			"discovery": model.discovery.duplicate(true),
			"extracted_by_item": model.extracted_by_item.duplicate(),
			"completed_by_recipe": model.completed_by_recipe.duplicate(),
			"assembly_counts": model.assembly_counts.duplicate(),
			"batch_recipes": model.batch_recipes.duplicate(),
			"first_expansion_placed": model.first_expansion_placed,
			"research": research,
			"power_links": model.power_links.duplicate(true),
			"automatic_power": model.automatic_power,
			"statistics_ticks": model.statistics.ticks,
		},
	}
	if model is CoreStart:
		document.state.core_start = {"collected": model.collected.duplicate(), "crafted": model.crafted}
	return document


static func decode(value: Variant, expected_id: String) -> Dictionary:
	if not value is Dictionary:
		return failure("存档必须是对象。")
	if value.get("world_kind") != KIND or value.get("save_schema_version") != VERSION:
		return failure("不支持的正式存档版本。")
	if value.get("ruleset_id") != Integrated.RULESET_ID or value.get("map_id") != Integrated.MAP_ID:
		return failure("规则身份不匹配。")
	if value.get("supply_id") not in [Integrated.SUPPLY_ID, FirstRun.PREWIRED_SUPPLY, FirstRun.FIXED_SUPPLY,
			FirstRun.CATALYST_SUPPLY, FirstRun.PASSAGE_SUPPLY, FirstRun.SUPPLY, CoreStart.Start.SUPPLY, OpsModel.SUPPLY]:
		return failure("不支持的正式起步供给。")
	if not _valid_id(value.get("world_id")) or value.world_id != expected_id:
		return failure("世界身份无效。")
	if not value.get("name") is String or value.name.strip_edges().is_empty() or value.name.length() > 48 or "\n" in value.name:
		return failure("世界名称无效。")
	if not _integer(value.get("sequence"), 1):
		return failure("存档序号无效。")
	var state: Variant = value.get("state")
	if not state is Dictionary:
		return failure("存档状态缺失。")
	if state.has("core_start") != (value.supply_id == CoreStart.Start.SUPPLY):
		return failure("起步记录与供给版本不符。")
	var model: IntegratedModel
	match value.supply_id:
		Integrated.SUPPLY_ID: model = IntegratedModel.new()
		CoreStart.Start.SUPPLY: model = CoreStart.new()
		OpsModel.SUPPLY: model = OpsModel.new()
		_: model = FirstRun.new(value.supply_id)
	var loaded := _load_state(model, state)
	if not loaded.ok:
		return loaded
	if model is FirstRun:
		var valid: Dictionary = model.check_restored_line()
		if not valid.ok:
			return valid
	elif model is OpsModel:
		var valid_ops: Dictionary = model.check_restored_ops()
		if not valid_ops.ok:
			return valid_ops
	return success({"model": model, "document": value})


## A feed is a player action, never a side effect of decode(). Build from
## one detached snapshot so a rejected start cannot mutate the live factory.
static func prepare_handoff(model: RefCounted, id: String, title: String, sequence: int) -> Dictionary:
	if not model is CoreStart or model.supply_id != CoreStart.Start.SUPPLY:
		return failure("当前产线不需要起步交接")
	var document := snapshot(model, id, title, sequence)
	var checked := decode(document, id)
	if not checked.ok:
		return checked
	var opening: CoreStart = checked.model
	var offer := opening.handoff_offer()
	if not offer.ok:
		return offer

	# The verified core is entity 1. Everything else, including in-flight
	# batches, output timing and the selected inlet, belongs to both supplies.
	var state: Dictionary = document.state
	state.erase("core_start")
	state.entities[0].erase("repaired")
	var candidate := FirstRun.new(FirstRun.SUPPLY)
	var loaded := _load_state(candidate, state)
	if not loaded.ok:
		return loaded
	var feed := candidate.start_feed()
	if not feed.ok:
		return feed
	var valid := candidate.check_restored_line()
	if not valid.ok:
		return valid

	# An in-session handoff also retains observations that a disk load resets.
	candidate.statistics.restore(model.statistics.snapshot())
	candidate.statistics.revision = model.statistics.revision
	candidate.statistics_ui = model.statistics_ui.duplicate(true)
	candidate.measure_steps = model.measure_steps
	candidate.step_samples = model.step_samples.duplicate()
	candidate.revision = model.revision + 1
	return success({"model": candidate})


## Hand off a completed M1 world to M2-A operations without writing to disk.
static func prepare_ops_handoff(model: RefCounted, id: String, title: String, sequence: int) -> Dictionary:
	var offer := OpsModel.handoff_offer(model)
	if not offer.ok:
		return offer
	var document := snapshot(model, id, title, sequence)
	var checked := decode(document, id)
	if not checked.ok:
		return checked
	var candidate := OpsModel.new()
	var loaded := _load_state(candidate, document.state)
	if not loaded.ok:
		return loaded
	var valid := candidate.check_restored_ops()
	if not valid.ok:
		return valid
	candidate.statistics.restore(model.statistics.snapshot())
	candidate.statistics.revision = model.statistics.revision
	candidate.statistics_ui = model.statistics_ui.duplicate(true)
	candidate.measure_steps = model.measure_steps
	candidate.step_samples = model.step_samples.duplicate()
	candidate.revision = model.revision + 1
	return success({"model": candidate})


static func _load_state(model: RefCounted, state: Dictionary) -> Dictionary:
	if not _number(state.get("time"), 0.0, 1.0e12) or not _number(state.get("remainder"), 0.0, 3600.0):
		return failure("时钟无效。")
	if not _integer(state.get("next_id"), 2) or not _integer(state.get("next_batch"), 1):
		return failure("实例或批次序号无效。")
	if not _integer(state.get("statistics_ticks"), 0):
		return failure("统计时钟无效。")
	var statistics_ticks: int = int(state.statistics_ticks)
	if abs(float(state.time) - statistics_ticks * model.STEP) > model.STEP + 0.000001:
		return failure("时钟与统计刻度不一致。")
	for key in ["generated", "completed", "delivered", "delivered_batch"]:
		if not _integer(state.get(key), 0):
			return failure("累计计数无效。")
	if int(state.completed) >= int(state.next_batch) or int(state.delivered_batch) >= int(state.next_batch):
		return failure("累计计数与批次序列矛盾。")
	if int(state.delivered) > int(state.completed):
		return failure("交付数大于完工数。")
	if not _items(state.get("kits"), model.kits.keys(), Progression.MAX_OWNED):
		return failure("构件库存无效。")
	var bag_items: Array = CoreStart.Start.NAMES.keys() if model is CoreStart else model.item_ids
	if not _items(state.get("bag"), bag_items, FirstRun.BAG_CAPACITY):
		return failure("背包无效。")
	if not _discovery(state.get("discovery"), model):
		return failure("发现状态无效。")
	var research: Variant = state.get("research")
	if not research is Array:
		return failure("研究集合无效。")
	var last_id := ""
	for id in research:
		if not id is String or not model.research_nodes.has(id) or id <= last_id:
			return failure("研究集合无效。")
		last_id = id
	if not Progression.BASE in research:
		return failure("缺少起步研究。")
	var entities: Variant = state.get("entities")
	if not entities is Array:
		return failure("实体列表无效。")
	var core_source := {}
	var last_entity := 0
	var occupancy := {}
	for source in entities:
		if not source is Dictionary or not _integer(source.get("id"), last_entity + 1, int(state.next_id) - 1):
			return failure("实体序号无效。")
		last_entity = int(source.id)
		var type: Variant = source.get("type")
		if not type is String or not model.CATALOG.has(type):
			return failure("实体类型未知。")
		if not _entity_geometry(source, model):
			return failure("实体位置、方向或占地无效。")
		var shape: Dictionary = model.CATALOG[type]
		for x in range(int(source.x), int(source.x) + int(shape.w)):
			for z in range(int(source.z), int(source.z) + int(shape.d)):
				var cell := Vector2i(x, z)
				if occupancy.has(cell):
					return failure("实体占地重叠。")
				occupancy[cell] = true
		if type == Integrated.CORE:
			if not core_source.is_empty() or int(source.id) != model.core.id or source.x != model.core.x or source.z != model.core.z:
				return failure("核心身份或位置无效。")
			if not _core(source, model):
				return failure("核心字段无效。")
			core_source = source
		else:
			var valid := _entity(source, model, int(state.next_batch), int(state.next_id))
			if not valid.ok:
				return valid
	if core_source.is_empty():
		return failure("缺少基地核心。")
	for id in research:
		var node: Dictionary = model.research_nodes[id]
		if int(core_source.level) < int(node.level):
			return failure("研究等级前置无效。")
		if not node.requires.all(func(dep): return dep in research):
			return failure("研究依赖无效。")
		if not model.research_fact_missing(id).is_empty():
			return failure("研究缺少发现事实。")
	for level in range(2, int(core_source.level) + 1):
		if not model.core_upgrades.has(level) or not model.core_upgrades[level].requires.all(func(id): return id in research):
			return failure("核心等级缺少研究前置。")
	if not _counts(state.get("extracted_by_item"), model.extracted_by_item.keys()):
		return failure("采集计数无效。")
	if not _counts(state.get("completed_by_recipe"), model.recipes.keys()):
		return failure("配方计数无效。")
	if not _items(state.get("assembly_counts"), model.kits.keys(), Progression.MAX_OWNED):
		return failure("装配计数无效。")
	if not _batch_recipes(state.get("batch_recipes"), model, int(state.next_batch)):
		return failure("活批来源无效。")
	if not state.get("first_expansion_placed") is bool or not state.get("automatic_power") is bool:
		return failure("扩建或供电状态无效。")
	if not _power_links(state.get("power_links"), int(state.next_id)):
		return failure("电力连接无效。")
	if not state.get("actor") is Dictionary:
		return failure("人物状态无效。")
	var actor: Dictionary = state.actor
	if not _number(actor.get("x"), -31.7, 31.7) or not _number(actor.get("z"), -31.7, 31.7) or not _number(actor.get("angle"), -PI, PI):
		return failure("人物位置或朝向无效。")
	if model is CoreStart and not _load_start(model, state, core_source):
		return failure("单核心开局的采集、维修或设备记录无效。")
	var loaded_entities: Array[Dictionary] = []
	for source in entities:
		loaded_entities.append(source.duplicate(true))
	model.entities = loaded_entities
	for entity in model.entities:
		_normalize_entity(entity)
		if entity.type == Integrated.CORE:
			model.core = entity
	model.researched.clear()
	for id in research:
		model.researched[id] = true
	model.kits = _normalized_items(state.kits)
	model.bag = _normalized_items(state.bag)
	model.actor.merge(actor, true)
	model.extracted_by_item = _normalized_items(state.extracted_by_item)
	model.completed_by_recipe = _normalized_items(state.completed_by_recipe)
	model.assembly_counts = _normalized_items(state.assembly_counts)
	model.batch_recipes = state.batch_recipes.duplicate()
	model.first_expansion_placed = state.first_expansion_placed
	model.power_links = _normalized_links(state.power_links)
	model.automatic_power = state.automatic_power
	model.next_id = int(state.next_id)
	model.next_batch = int(state.next_batch)
	model.generated = int(state.generated)
	model.completed = int(state.completed)
	model.delivered = int(state.delivered)
	model.delivered_batch = int(state.delivered_batch)
	# Reconstruct the same derived seconds as a live simulation step. Numeric
	# JSON round trips can lose a few ULPs even with full precision enabled.
	model.time = statistics_ticks * model.STEP
	model.remainder = float(state.remainder)
	model.statistics.ticks = statistics_ticks
	model.statistics.current = model.statistics.new_bucket(statistics_ticks)
	model.statistics.buckets.clear()
	if statistics_ticks > 0:
		model.statistics.buckets.append(model.statistics.new_bucket(maxi(0, statistics_ticks - 20)))
	model.statistics.revision = 0
	model.revision = 0
	model.order_revision = -1
	model.ordered_entities.clear()
	model.power = {}
	model.power_revision = -1
	model.power_time = -1.0
	model.rebuild_indexes()
	model._refresh_automatic_power()
	# Automatic reconnect must not silently repair incomplete v6 saves.
	if model is CoreStart:
		if model.power_links != _normalized_links(state.power_links):
			return failure("起步配电线路与实际节点不符。")
		for source in entities:
			if source.has("power_node_id") and source.power_node_id != model.by_id(int(source.id)).power_node_id:
				return failure("起步设备接电节点不符。")
		var line := CoreLine.validate(model)
		if not line.ok:
			return line
	if model.blocked_for_actor(model.actor.x, model.actor.z):
		return failure("人物位于阻挡中。")
	return success()


## Validate the fixed v6 layout before reconnect can change endpoint identities.
## Industrial assembly and research remain independent of the starter frame.
static func _load_start(model: CoreStart, state: Dictionary, core: Dictionary) -> bool:
	var start: Variant = state.core_start
	if not start is Dictionary or not start.get("collected") is Array or start.size() != 2:
		return false
	if not _integer(start.get("crafted"), 0, CoreStart.Start.FRAMES.size() + 1):
		return false
	for site in start.collected:
		if not site is String or not CoreStart.Start.SITES.has(site) or site in model.collected:
			return false
		model.collected.append(site)
	model.crafted = int(start.crafted)
	if not state.automatic_power or state.first_expansion_placed or state.delivered or state.delivered_batch:
		return false
	if _normalized_items(state.assembly_counts) != model.assembly_counts:
		return false
	var completed := model.completed_by_recipe.duplicate()
	completed.direct_refining = int(state.completed)
	var extracted := model.extracted_by_item.duplicate()
	extracted.iron_ore = int(state.generated)
	if _normalized_items(state.completed_by_recipe) != completed or _normalized_items(state.extracted_by_item) != extracted:
		return false
	if core.level != 1 or core.dir != 0 or not core.output_cursors.is_empty():
		return false
	for port in core.outputs.values():
		if port.enabled or not port.item.is_empty() or port.cooldown_ticks != 0:
			return false
	if state.research != ([Progression.BASE, Progression.ASSEMBLY] if core.repaired else [Progression.BASE]):
		return false
	# Check fields before normalization or automatic reconnection can
	# replace a forged value. The post-load check uses the rebuilt indexes.
	if state.next_id != state.entities.size() + 1 or state.kits.size() != model.kits.size():
		return false
	for e in state.entities:
		match e.type:
			"collector", "refinery", "assembler":
				if not e.get("enabled") is bool or not _integer(e.get("power_node_id"), 1, int(state.next_id) - 1):
					return false
				if not _number(e.get("progress"), 0) or (e.type != "collector" and not _integer(e.get("output_cursor"), 0, 1)):
					return false
			"belt":
				if not _integer(e.get("cursor"), 0, int(state.next_id) - 1):
					return false
			"splitter":
				if not _integer(e.get("output_cursor"), 0, 2):
					return false
			"base_core", "power_junction", "cell_generator", "storage": pass
			_: return false
		if e.has("power_node_id") and e.type not in ["collector", "refinery", "assembler"]:
			return false
	return true


static func _valid_id(value: Variant) -> bool:
	return value is String and value.length() == 32 and value.is_valid_hex_number()


static func _integer(value: Variant, minimum := -MAX_COUNTER, maximum := MAX_COUNTER) -> bool:
	return (value is int or value is float) and is_finite(value) and value == floor(value) and value >= minimum and value <= maximum


static func _number(value: Variant, minimum := -1.0e12, maximum := 1.0e12) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and value >= minimum and value <= maximum


static func _items(value: Variant, known: Array, maximum: int) -> bool:
	if not value is Dictionary:
		return false
	for key in value:
		if not key is String or key not in known or not _integer(value[key], 0, maximum):
			return false
	return true


static func _counts(value: Variant, known: Array) -> bool:
	return _items(value, known, MAX_COUNTER)


static func _normalized_items(value: Dictionary) -> Dictionary:
	var result := {}
	for key in value:
		result[key] = int(value[key])
	return result


static func _normalized_links(value: Array) -> Array:
	var result: Array = []
	for pair in value:
		result.append([int(pair[0]), int(pair[1])])
	return result


static func _normalize_entity(entity: Dictionary) -> void:
	for key in ["id", "x", "z", "dir", "cursor", "output_cursor", "input_cursor", "batch", "active_batch", "output_batch", "power_node_id", "burn_remaining_ticks", "stored_j", "cooldown_ticks", "level"]:
		if entity.has(key):
			entity[key] = int(entity[key])
	for key in ["buffer", "input", "output", "invested", "items", "fuel"]:
		if entity.get(key) is Dictionary:
			entity[key] = _normalized_items(entity[key])
	for key in ["input_cursors", "output_cursors"]:
		if entity.get(key) is Dictionary:
			entity[key] = _normalized_items(entity[key])
	if entity.get("entry") is Array and entity.entry.size() == 2:
		entity.entry = Vector2i(int(entity.entry[0]), int(entity.entry[1]))
	if entity.get("outputs") is Dictionary:
		for id in entity.outputs:
			if entity.outputs[id] is Dictionary:
				entity.outputs[id]["cooldown_ticks"] = int(entity.outputs[id].get("cooldown_ticks", 0))


static func _discovery(value: Variant, model: RefCounted) -> bool:
	if not value is Dictionary:
		return false
	for key in ["surveyed", "sample_taken", "trial_completed"]:
		if not value.get(key) is bool:
			return false
	if not value.get("passages") is Dictionary:
		return false
	for key in ["outer", "inner"]:
		if not value.passages.get(key) is bool:
			return false
	if model is CoreStart and value != model.discovery:
		return false
	model.discovery = value.duplicate(true)
	return true


static func _entity_geometry(source: Dictionary, model: RefCounted) -> bool:
	var type: String = source.type
	var shape: Dictionary = model.CATALOG[type]
	if not _integer(source.get("x"), -32, 31) or not _integer(source.get("z"), -32, 31):
		return false
	if int(source.x) + int(shape.w) > 32 or int(source.z) + int(shape.d) > 32:
		return false
	return _integer(source.get("dir"), 0, 3)


static func _core(source: Dictionary, model: RefCounted) -> bool:
	if model is CoreStart:
		if not source.get("repaired") is bool or source.size() != model.core.size():
			return false
	elif source.has("repaired"):
		return false
	if not _integer(source.get("level"), 1, model.core_upgrades.size() + 1):
		return false
	if not _items(source.get("items"), model.item_ids, Integrated.ITEM_LIMIT):
		return false
	if not source.get("outputs") is Dictionary:
		return false
	var expected := {}
	for port in Integrated.ports(Integrated.CORE_CELL, "output"):
		expected[port.id] = true
	if source.outputs.size() != expected.size():
		return false
	for id in source.outputs:
		if not expected.has(id) or not source.outputs[id] is Dictionary:
			return false
		var port: Dictionary = source.outputs[id]
		if not port.get("item") is String or port.item not in [""] + model.admission_items:
			return false
		if not port.get("enabled") is bool or (port.item.is_empty() and port.enabled):
			return false
		if not _integer(port.get("cooldown_ticks"), 0, Integrated.COOLDOWN_TICKS):
			return false
	for role in ["input", "output"]:
		var cursors: Variant = source.get(role + "_cursors")
		if not cursors is Dictionary:
			return false
		var limit: int = Integrated.ports(Integrated.CORE_CELL, role).size()
		for key in cursors:
			if key not in model.admission_items or not _integer(cursors[key], 0, limit - 1):
				return false
	return true


static func _entity(source: Dictionary, model: RefCounted, next_batch: int, next_id: int) -> Dictionary:
	var type: String = source.type
	if type == "collector":
		var mineral: Variant = source.get("mineral")
		if not mineral is String or not (mineral in ["crystal", "rich_crystal", "iron_ore", "carbon_ore"]):
			return failure("采集器矿物无效。")
		if not _items(source.get("buffer"), model.item_ids, Integrated.ITEM_LIMIT):
			return failure("采集器缓冲无效。")
	elif type in ["reactor", "crusher", "refinery", "assembler"]:
		if not source.get("recipe_id") is String or not model.recipes.has(source.recipe_id):
			return failure("加工配方无效。")
		for key in ["input", "output", "invested"]:
			if not _items(source.get(key), model.item_ids, Integrated.ITEM_LIMIT):
				return failure("加工库存无效。")
		if not source.get("processing") is bool or not _number(source.get("progress"), 0.0, 3600.0):
			return failure("加工状态无效。")
		for key in ["active_batch", "output_batch"]:
			if not _integer(source.get(key), 0, next_batch - 1):
				return failure("加工批次无效。")
	elif type == "storage":
		if not _items(source.get("items"), model.item_ids, Integrated.ITEM_LIMIT):
			return failure("仓储库存无效。")
	elif type == Integrated.Storage.TYPE:
		if not source.get("enabled") is bool or not _integer(source.get("stored_j"), 0, Integrated.Storage.CAPACITY_J):
			return failure("储能状态无效。")
		if not _integer(source.get("power_node_id"), 0, next_id - 1):
			return failure("储能归网无效。")
	elif type in ["cell_generator"]:
		if not source.get("enabled") is bool or not _items(source.get("fuel"), model.item_ids, 1000000):
			return failure("发电机状态无效。")
		if not _integer(source.get("burn_remaining_ticks"), 0, Integrated.BURN_TICKS):
			return failure("燃烧余时无效。")
	elif type == "power_source":
		if not source.get("enabled") is bool:
			return failure("电源状态无效。")
	elif type == "power_junction":
		pass
	elif type in ["belt", "splitter", "merger", "admission_gate", Integrated.Timed.TYPE]:
		if not source.get("cargo") is String or (not source.cargo.is_empty() and source.cargo not in model.item_ids):
			return failure("带面货物无效。")
		if not source.get("entry") is Array or source.entry.size() != 2:
			return failure("带面入口无效。")
		if not _integer(source.entry[0], -1, 1) or not _integer(source.entry[1], -1, 1):
			return failure("带面入口无效。")
		if not _number(source.get("progress"), 0.0, 1.0):
			return failure("带面进度无效。")
		if not _integer(source.get("batch"), 0, next_batch - 1):
			return failure("带面批次无效。")
	else:
		return failure("未支持的实体类型：" + type)
	return success()


static func _batch_recipes(value: Variant, model: RefCounted, next_batch: int) -> bool:
	if not value is Dictionary:
		return false
	for key in value:
		if not key is String or not key.is_valid_int() or not _integer(int(key), 1, next_batch - 1):
			return false
		if not value[key] is String or not model.recipes.has(value[key]):
			return false
	return true


static func _power_links(value: Variant, next_id: int) -> bool:
	if not value is Array:
		return false
	for pair in value:
		if not pair is Array or pair.size() != 2:
			return false
		for id in pair:
			if not _integer(id, 1, next_id - 1):
				return false
	return true
