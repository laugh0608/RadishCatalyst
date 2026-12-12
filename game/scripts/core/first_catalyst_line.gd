extends RefCounted

## An optional line in the first-run world. The ore, machines and connected
## belts are the construction record. A preview never reserves any of them.
const Progression := preload("res://data/factory/integrated_progression.gd")
const Grid := preload("res://scripts/core/power_grid.gd")
const Items := preload("res://scripts/core/items.gd")
const PLATES: int = Progression.NODES[Progression.SAMPLE].cost.metal_plate
const NORTH := Vector2i(-20, -13)
const SOUTH := Vector2i(-20, 11)
const SITES := [NORTH, SOUTH]
const STORES := {NORTH: Vector2i(-12, -13), SOUTH: Vector2i(-10, 11)}
enum Step { LOCKED, OFFER, SAMPLE, RESEARCH, COLLECTOR, REACTOR, INPUT, STORE, OUTPUT, SHIP, RUNNING }

var model: RefCounted


func _init(factory: RefCounted) -> void:
	model = factory


static func first_site(ore: Vector2i) -> Vector2i:
	return ore + Vector2i(3, -1)


static func last_site(ore: Vector2i) -> Vector2i:
	return STORES[ore] + Vector2i(-4, -1)


static func belt_cost(ore: Vector2i) -> int:
	return STORES[ore].x - ore.x - 5


static func footprint(type: String, cell: Vector2i) -> Dictionary:
	return {"type": type, "x": cell.x, "z": cell.y}


static func path(ore: Vector2i, site: Vector2i, output: bool) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	var start := site.x + 3 if output else ore.x + 2
	var end: int = STORES[ore].x if output else site.x
	for x in range(start, end):
		cells.append(Vector2i(x, ore.y + 1))
	return cells


func mine() -> Vector2i:
	for ore: Vector2i in SITES:
		if model.entity_at(ore).get("type") == "collector":
			return ore
	return Vector2i.ZERO


func reactor() -> Dictionary:
	var ore := mine()
	if ore != Vector2i.ZERO:
		for x in range(first_site(ore).x, last_site(ore).x + 1):
			var unit: Dictionary = model.entity_at(Vector2i(x, ore.y - 1))
			if unit.get("type") == "reactor":
				return unit
	return {}


func warehouse() -> Dictionary:
	var ore := mine()
	return model.entity_at(STORES[ore]) if ore != Vector2i.ZERO else {}


func received() -> int:
	return warehouse().get("items", {}).get("catalyst", 0)


func step() -> Step:
	if not model.has_catalyst_line():
		if model.supply_id == model.SUPPLY and model.linked() and model.shipped() > 0 and model.first_expansion_placed:
			return Step.OFFER
		return Step.LOCKED
	if not model.discovery.sample_taken:
		return Step.SAMPLE
	if not model.researched.has(Progression.SAMPLE):
		return Step.RESEARCH
	var ore := mine()
	if ore == Vector2i.ZERO:
		return Step.COLLECTOR
	if reactor().is_empty():
		return Step.REACTOR
	if model.entity_at(ore + Vector2i(2, 1)).is_empty():
		return Step.INPUT
	if warehouse().is_empty():
		return Step.STORE
	if model.entity_at(STORES[ore] + Vector2i(-1, 1)).is_empty():
		return Step.OUTPUT
	return Step.RUNNING if model.delivered > 0 else Step.SHIP


func claim_status() -> Dictionary:
	if step() != Step.OFFER:
		return model.failure("需先完成北线交付和并网，研究材料只能领取一次")
	if not model.near_entity(model.entity_at(model.TERMINAL)):
		return model.failure("请靠近北仓领取材料")
	if model.shipped() < PLATES:
		return model.failure("等待北仓收到金属板  %d / %d" % [model.shipped(), PLATES])
	if not model.bag.is_empty():
		return model.failure("请先完成起步装配并腾空背包")
	return model.success()


func claim() -> Dictionary:
	var status := claim_status()
	if not status.ok:
		return status
	Items.add(model.entity_at(model.TERMINAL).items, "metal_plate", -PLATES)
	Items.add(model.bag, "metal_plate", PLATES)
	model.supply_id = model.CATALYST_SUPPLY
	model.revision += 1
	return model.success()


func powered(target: Dictionary) -> bool:
	for node in model.entities:
		if Grid.is_node(node) and model.grid.membership[node.id] == model.grid.membership[model.core.id]:
			if Grid.reachability(node, target, model.discovery.passages, model.map_id).ok:
				return true
	return false


func build_status(type: String, cell: Vector2i) -> Dictionary:
	var current := step()
	var ore := mine()
	match type:
		"collector":
			if current != Step.COLLECTOR or cell not in SITES:
				return model.failure("请研究样本工艺后选择西北或西南晶矿")
			ore = cell
		"reactor":
			if current != Step.REACTOR:
				return model.failure("需先安装晶矿采集器，每条线只能放一台反应器")
			if cell.y != first_site(ore).y or cell.x < first_site(ore).x or cell.x > last_site(ore).x:
				return model.failure("沿晶矿东侧选址，两端各留一格接带")
		"storage":
			if current != Step.STORE or cell != STORES[ore]:
				return model.failure("请接通进料，再到东侧仓位安装催化剂仓")
		_:
			return model.failure("请选择晶矿采集器、反应器或催化剂仓")
	var target := footprint(type, cell)
	if not model.near_entity(target):
		return model.failure("请走到预选位置两格内")
	var valid: Dictionary = model.placement(type, cell, model.actor)
	if not valid.ok:
		return valid
	if type != "storage" and not powered(target):
		return model.failure("此位置未接入核心电网")
	if type != "storage":
		if model.kits.belt < belt_cost(ore):
			return model.failure("两端共需 %d 段传送带" % belt_cost(ore))
		for x in range(ore.x + 2, STORES[ore].x):
			if not model.entity_at(Vector2i(x, ore.y + 1)).is_empty():
				return model.failure("沿线有设备占用，请检查接带空间")
	if type == "collector":
		if model.mineral_at(ore) != "crystal" or model.kits.reactor < 1 or model.kits.storage < 1:
			return model.failure("需要晶矿、反应器和催化剂仓构件")
	return model.success()


func build(type: String, cell: Vector2i) -> Dictionary:
	var status := build_status(type, cell)
	if not status.ok:
		return status
	return model.place(type, cell, 0, model.actor)


func next_belt() -> Array[Vector2i]:
	var current := step()
	if current not in [Step.INPUT, Step.OUTPUT]:
		return []
	var unit := reactor()
	return path(mine(), Vector2i(unit.x, unit.z), current == Step.OUTPUT)


func connect_belt(output: bool) -> Dictionary:
	if step() != (Step.OUTPUT if output else Step.INPUT):
		return model.failure("请按顺序接通反应器的进料与出料")
	if not model.near_entity(reactor()):
		return model.failure("请靠近反应器接带")
	var cells := next_belt()
	return model.place_path(cells, model.DIRS.find(Vector2i.RIGHT), cells.back() + Vector2i.RIGHT)


func check_restored(extra_reactor := false) -> Dictionary:
	var active: bool = model.has_catalyst_line()
	var converted: bool = model.supply_id == model.PASSAGE_SUPPLY
	var research: bool = model.researched.has(Progression.SAMPLE)
	var found: bool = model.discovery.sample_taken
	if model.discovery.surveyed != found or model.discovery.passages.inner \
			or (not converted and (model.discovery.trial_completed or model.discovery.passages.outer)):
		return model.failure("首程调查状态与开放工艺不符")
	if model.researched.size() != 2 + int(research) or (research and not found):
		return model.failure("首程研究与样本不符")
	if active:
		if not model.linked() or not model.first_expansion_placed or not model.started():
			return model.failure("领取研究用板前必须完成北线并网")
		var expected := {} if research else {"metal_plate": PLATES}
		if found:
			expected.crust_sample = 1
		if not converted and model.bag != expected:
			return model.failure("北仓领料、样本或研究付款与背包不符")
		if converted and not research:
			return model.failure("未研究样本工艺不能改装制剂机")
		if not converted and model.kits.crusher != model.Integrated.SUPPLY.crusher:
			return model.failure("改装前粉碎机构件数量不符")
	elif found or research or (model.first_expansion_placed and not model.bag.is_empty()):
		return model.failure("未领取北仓材料的存档不能含有样本工艺进度")
	var ore := mine()
	var unit := reactor()
	var store := warehouse()
	if not _valid_equipment(ore, unit, store, research, extra_reactor):
		return model.failure("晶矿、反应器或专仓的位置、供电与构件不符")
	if not _valid_production(ore, unit, store):
		return model.failure("催化剂加工、传送或入仓记录不符")
	return model.success()


func _valid_equipment(ore: Vector2i, unit: Dictionary, store: Dictionary, research: bool, extra_reactor: bool) -> bool:
	var installed := {"collector": 1 + int(ore != Vector2i.ZERO), "reactor": int(not unit.is_empty()) + int(extra_reactor),
		"storage": 1 + int(not store.is_empty())}
	for type in installed:
		var converted := int(type == "reactor" and model.supply_id == model.PASSAGE_SUPPLY)
		if model.kits[type] + installed[type] != model.Integrated.SUPPLY[type] + converted or model.assembly_counts[type] != 0:
			return false
	for e in model.entities:
		if installed.has(e.type):
			installed[e.type] -= 1
	if installed.collector != 0 or installed.reactor != 0 or installed.storage != 0:
		return false
	if ore == Vector2i.ZERO:
		return true
	var miner: Dictionary = model.entity_at(ore)
	for device in [miner, unit, store]:
		if not device.is_empty() and device.dir != 0:
			return false
	if not research or Vector2i(miner.x, miner.z) != ore or miner.mineral != "crystal" or miner.get("enabled") != true:
		return false
	if not (miner.get("progress") is float or miner.get("progress") is int) or miner.progress < 0 or miner.progress >= model.collector_cycle(miner):
		return false
	if model.grid.membership.get(miner.power_node_id) != model.grid.membership[model.core.id]:
		return false
	if not store.is_empty() and (store.type != "storage" or Vector2i(store.x, store.z) != STORES[ore]):
		return false
	if unit.is_empty():
		return store.is_empty()
	if unit.x < first_site(ore).x or unit.x > last_site(ore).x or unit.z != first_site(ore).y:
		return false
	return unit.recipe_id == "basic_catalyst" and unit.get("enabled") == true and model.grid.membership.get(unit.power_node_id) == model.grid.membership[model.core.id]


func _valid_production(ore: Vector2i, unit: Dictionary, store: Dictionary) -> bool:
	# No other starter recipe extracts or consumes crystal. Count material at
	# its legitimate destinations as well as the global conservation check.
	var crystals := 0
	var product := 0
	var made: int = model.completed_by_recipe.basic_catalyst
	if model.supply_id != model.PASSAGE_SUPPLY and model.delivered != received():
		return false
	if (model.delivered > 0) != (model.delivered_batch > 0):
		return false
	if model.batch_recipes.has(str(model.delivered_batch)):
		return false
	if not store.is_empty() and (Items.count(store.items) != received() or received() > 200):
		return false
	if ore != Vector2i.ZERO:
		var buffer: Dictionary = model.entity_at(ore).buffer
		crystals = buffer.get("crystal", 0)
		if crystals != Items.count(buffer) or crystals > 50:
			return false
	for candidate: Vector2i in SITES:
		if candidate == ore and not unit.is_empty():
			continue
		for x in range(candidate.x + 2, STORES[candidate].x):
			if not model.entity_at(Vector2i(x, candidate.y + 1)).is_empty():
				return false
	if not unit.is_empty():
		var site := Vector2i(unit.x, unit.z)
		var input := path(ore, site, false)
		var output := path(ore, site, true)
		var feeding: bool = not model.entity_at(input.front()).is_empty()
		var sending: bool = not model.entity_at(output.back()).is_empty()
		if (not feeding and not store.is_empty()) or (sending and store.is_empty()):
			return false
		if not _valid_span(input, feeding, "crystal") or not _valid_span(output, sending, "catalyst"):
			return false
		if not _valid_batch(unit) or (not feeding and (unit.processing or made > 0 or not unit.input.is_empty())):
			return false
		crystals += unit.input.get("crystal", 0) + unit.invested.get("crystal", 0)
		product += unit.output.get("catalyst", 0)
		for cell in input:
			crystals += int(model.entity_at(cell).get("cargo") == "crystal")
		# Single producer, one unit per batch, no branches. Walking from the
		# reactor to the warehouse must encounter strictly older shipments.
		var batch_limit: int = maxi(unit.active_batch, unit.output_batch)
		if batch_limit == 0:
			batch_limit = model.next_batch
		for cell in output:
			var belt: Dictionary = model.entity_at(cell)
			if belt.get("cargo") != "catalyst":
				continue
			if belt.batch >= batch_limit:
				return false
			batch_limit = belt.batch
			product += 1
		if model.delivered_batch >= batch_limit:
			return false
	return model.extracted_by_item.get("crystal") == crystals + made * model.recipes.basic_catalyst.input.crystal and made == product + model.delivered


func _valid_span(cells: Array[Vector2i], built: bool, item: String) -> bool:
	for cell in cells:
		var e: Dictionary = model.entity_at(cell)
		if not built:
			if not e.is_empty():
				return false
			continue
		if e.get("type") != "belt" or model.DIRS[e.dir] != Vector2i.RIGHT or e.entry != Vector2i.LEFT:
			return false
		if e.cargo not in ["", item] or (e.cargo == "" and e.progress != 0):
			return false
		if e.cargo == "catalyst":
			if model.batch_recipes.get(str(e.batch)) != "basic_catalyst":
				return false
		elif e.batch != 0:
			return false
	return true


func _valid_batch(unit: Dictionary) -> bool:
	var recipe: Dictionary = model.recipes.basic_catalyst
	if Items.count(unit.input) != unit.input.get("crystal", 0) or Items.count(unit.input) > recipe.input.crystal:
		return false
	if unit.processing:
		if unit.invested != recipe.input or not unit.output.is_empty() or unit.progress >= recipe.seconds:
			return false
		if model.batch_recipes.get(str(unit.active_batch)) != "basic_catalyst":
			return false
	elif unit.active_batch != 0 or unit.progress != 0 or not unit.invested.is_empty():
		return false
	if unit.output.is_empty():
		return unit.output_batch == 0
	return unit.output == recipe.output and model.batch_recipes.get(str(unit.output_batch)) == "basic_catalyst"
