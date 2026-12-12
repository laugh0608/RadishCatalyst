extends RefCounted

## One manual reactor serves a finite field order. Its inputs, output and
## active batch belong to the normal production simulation.
const Chemistry := preload("res://scripts/core/first_catalyst_line.gd")
const Items := preload("res://scripts/core/items.gd")
const Rules := preload("res://data/factory/discovery_rules.gd")
const GATE := Vector2i(Rules.PASSAGES.outer.x, 0)
const DEPOSIT := Vector2i(10, -1)
const DOSES: int = Rules.PASSAGES.outer.cost
const PAIR: int = Rules.RECIPES.crust_solvent.input.catalyst
const REQUIRED: int = Rules.RECIPES.solvent_trial.input.catalyst + (DOSES - 1) * PAIR
const REWARD: int = Rules.RECIPES.rich_catalyst.output.catalyst
# Keep the east and west ports clear of all return and furnace belt variants.
const SITES := {
	Chemistry.NORTH: [Vector2i(-10, -16), Vector2i(-7, -16)],
	Chemistry.SOUTH: [Vector2i(-15, 14), Vector2i(-12, 14)],
}
enum Step { LOCKED, OFFER, BUILD, PICKUP, FEED, WORK, COLLECT, OPEN, HARVEST, COMPLETE }

var model: RefCounted
var line: Chemistry


func _init(factory: RefCounted) -> void:
	model = factory
	line = Chemistry.new(model)


func first_site() -> Vector2i:
	return SITES[line.mine()][0]


func last_site() -> Vector2i:
	return SITES[line.mine()][1]


func machine() -> Dictionary:
	if model.supply_id != model.PASSAGE_SUPPLY or not SITES.has(line.mine()):
		return {}
	var first := first_site()
	for x in range(first.x, last_site().x + 1):
		var e: Dictionary = model.entity_at(Vector2i(x, first.y))
		if e.get("type") == "reactor":
			return e
	return {}


func withdrawn() -> int:
	return model.delivered - line.received()


func pickup_amount() -> int:
	var available := mini(REQUIRED - withdrawn(), line.received())
	return available - available % PAIR


func step() -> Step:
	if model.supply_id == model.CATALYST_SUPPLY and line.step() == Chemistry.Step.RUNNING:
		return Step.OFFER
	if model.supply_id != model.PASSAGE_SUPPLY:
		return Step.LOCKED
	var unit := machine()
	if unit.is_empty():
		return Step.BUILD
	if model.discovery.passages.outer:
		if model.extracted_by_item.rich_crystal == 0:
			return Step.HARVEST
		if model.completed_by_recipe.rich_catalyst == 1 and unit.output.is_empty():
			return Step.COMPLETE
	elif model.bag.get("crust_solvent", 0) == DOSES:
		return Step.OPEN
	elif withdrawn() < REQUIRED and model.bag.get("catalyst", 0) < PAIR:
		# A ready dose can be collected even if the next pair hasn't arrived.
		# While walking to the store, keep the pickup available there too.
		if unit.output.is_empty() or not model.near_entity(unit):
			return Step.PICKUP
	if unit.processing or not unit.input.is_empty():
		return Step.WORK
	return Step.FEED if unit.output.is_empty() else Step.COLLECT


func refit_status() -> Dictionary:
	if step() != Step.OFFER or not model.near_entity(model.core):
		return model.failure("请在催化剂投产后回到核心改装")
	if model.kits.crusher != 1 or model.kits.reactor != 0 or model.assembly_costs.crusher != model.assembly_costs.reactor:
		return model.failure("没有可等价改装的闲置粉碎机构件")
	return model.success()


func refit() -> Dictionary:
	var valid := refit_status()
	if not valid.ok:
		return valid
	model.kits.crusher -= 1
	model.kits.reactor += 1
	model.supply_id = model.PASSAGE_SUPPLY
	model.revision += 1
	return model.success()


func site_allowed(cell: Vector2i) -> bool:
	return cell.y == first_site().y and cell.x >= first_site().x and cell.x <= last_site().x


func build_status(cell: Vector2i) -> Dictionary:
	if step() != Step.BUILD or not site_allowed(cell):
		return model.failure("请在制剂机选址范围内安装")
	var target := Chemistry.footprint("reactor", cell)
	if not model.near_entity(target):
		return model.failure("请走到预选位置两格内")
	var valid: Dictionary = model.placement("reactor", cell, model.actor)
	if not valid.ok:
		return valid
	if not line.powered(target):
		return model.failure("此处未接入核心电网")
	return model.success()


func build(cell: Vector2i) -> Dictionary:
	var valid := build_status(cell)
	if not valid.ok:
		return valid
	var result: Dictionary = model.place("reactor", cell, 0, model.actor)
	if result.ok:
		result.entity.recipe_id = "solvent_trial"
	return result


func pickup() -> Dictionary:
	if step() != Step.PICKUP or not model.near_entity(line.warehouse()):
		return model.failure("请在需要原料时靠近催化剂仓")
	var amount := pickup_amount()
	if amount <= 0:
		return model.failure("每批需要 %d 份，专仓现有 %d 份" % [PAIR, line.received()])
	Items.add(line.warehouse().items, "catalyst", -amount)
	Items.add(model.bag, "catalyst", amount)
	model.revision += 1
	return model.success({"amount": amount})


func next_recipe() -> String:
	if model.discovery.passages.outer:
		return "rich_catalyst"
	return "crust_solvent" if model.discovery.trial_completed else "solvent_trial"


func can_continue() -> bool:
	return not model.discovery.passages.outer and model.bag.get("catalyst", 0) >= PAIR


func operate() -> Dictionary:
	var stage := step()
	var unit := machine()
	if stage not in [Step.FEED, Step.COLLECT] or not model.near_entity(unit):
		return model.failure("请靠近制剂机，等本批完成后操作")
	var feed := stage == Step.FEED or can_continue()
	var recipe := next_recipe()
	var cost: Dictionary = model.recipes[recipe].input
	# Validate the next charge before moving either side of this exchange.
	if feed and (not model.recipe_available(recipe) or not Items.contains(model.bag, cost)):
		return model.failure("缺少本批随身原料或配方尚未开放")
	if stage == Step.COLLECT:
		Items.merge(model.bag, unit.output)
		unit.output.clear()
		unit.output_batch = 0
		model.prune_batches()
	if feed:
		Items.merge(model.bag, cost, -1)
		unit.recipe_id = recipe
		unit.input = cost.duplicate()
	model.revision += 1
	return model.success()


func open_gate() -> Dictionary:
	if step() != Step.OPEN:
		return model.failure("请带齐四份解壳剂再开路")
	return model.open_passage("outer")


func at_deposit() -> bool:
	return model.near_entity(Chemistry.footprint("power_junction", DEPOSIT))


func harvest() -> Dictionary:
	if step() != Step.HARVEST or not at_deposit() or model.mineral_at(DEPOSIT) != "rich_crystal":
		return model.failure("须穿过外矿道，靠近富晶矿点取样一次")
	Items.add(model.bag, "rich_crystal", 1)
	model.extracted_by_item.rich_crystal += 1
	model.generated += 1
	model.statistics.event("produced", "rich_crystal", 1)
	model.revision += 1
	return model.success()


# The first line keeps its lifetime delivery count even after an empty pickup.
# The hand-carried reward never travels on the original output belt.
func check_restored() -> Dictionary:
	if not model.extracted_by_item.has("rich_crystal") or not _valid_totals():
		return model.failure("采集、加工或批次总数不符")
	if line.step() != Chemistry.Step.RUNNING or not SITES.has(line.mine()) or model.delivered < 1:
		return model.failure("改装前必须已有催化剂实际入仓")
	var unit := machine()
	if model.kits.crusher != 0 or model.assembly_counts.crusher != 0 or model.kits.reactor != int(unit.is_empty()):
		return model.failure("制剂机构件改装记录不符")
	for entity in model.entities:
		if entity.type == "crusher":
			return model.failure("已改装的粉碎机构件不能重复安装")
	var taken := withdrawn()
	if taken < 0 or taken > REQUIRED or taken % PAIR != 0 or (unit.is_empty() and taken != 0):
		return model.failure("专仓实存和整批领用量不符")
	var made: Dictionary = model.completed_by_recipe
	var trial: int = made.solvent_trial
	var normal: int = made.crust_solvent
	var doses := trial + normal
	var opened: bool = model.discovery.passages.outer
	var sampled: int = model.extracted_by_item.rich_crystal
	var processed: int = made.rich_catalyst
	if trial != int(model.discovery.trial_completed) or normal > (DOSES - 1) * trial \
			or (opened and doses != DOSES) or sampled > int(opened) or processed > sampled:
		return model.failure("试制、开路或富晶回报顺序无效")
	if not unit.is_empty() and not _valid_machine(unit, doses, sampled, processed):
		return model.failure("制剂机位置、配方或加工批次无效")
	var held: Dictionary = Items.contents(unit) if not unit.is_empty() else {}
	var carried := {
		"crust_sample": 1 - trial - held.get("crust_sample", 0),
		"catalyst": taken - doses * PAIR + processed * REWARD - held.get("catalyst", 0),
		"crust_solvent": doses - int(opened) * DOSES - held.get("crust_solvent", 0),
		"rich_crystal": sampled - processed - held.get("rich_crystal", 0),
	}
	var expected := {}
	for item in carried:
		if carried[item] < 0:
			return model.failure("制剂原料、待取成品与累计产量矛盾")
		if carried[item] > 0:
			expected[item] = carried[item]
	if model.bag != expected:
		return model.failure("随身原料、解壳剂或富晶回报不符")
	return model.success()


# This route has neither cancelled batches nor manual recipe changes. All
# starts are accounted for by completed recipes and the live investments.
func _valid_totals() -> bool:
	if Items.count(model.extracted_by_item) != model.generated or Items.count(model.completed_by_recipe) != model.completed:
		return false
	var active := 0
	var references := {}
	for e in model.entities:
		if e.type in model.process_types:
			active += int(e.processing)
			for batch in [e.active_batch, e.output_batch]:
				if batch > 0 and model.batch_recipes.get(str(batch)) != e.recipe_id:
					return false
		for key in ["active_batch", "output_batch", "batch"]:
			var batch: Variant = e.get(key, 0)
			if not batch is int or batch < 0:
				return false
			if batch > 0:
				if not model.batch_recipes.has(str(batch)):
					return false
				references[str(batch)] = true
	return model.next_batch == model.completed + active + 1 and references.size() == model.batch_recipes.size()


func _valid_machine(unit: Dictionary, doses: int, sampled: int, processed: int) -> bool:
	if not site_allowed(Vector2i(unit.x, unit.z)) or unit.dir != 0 or unit.get("enabled") != true:
		return false
	if model.grid.membership.get(unit.power_node_id) != model.grid.membership[model.core.id]:
		return false
	var recipe: Dictionary = model.recipes[unit.recipe_id]
	var charged: bool = unit.processing or not unit.input.is_empty()
	var ready: bool = not unit.output.is_empty()
	if charged and ready:
		return false
	if unit.processing:
		if not unit.input.is_empty() or unit.invested != recipe.input or unit.progress <= 0 or unit.progress >= recipe.seconds:
			return false
	elif not unit.invested.is_empty() or unit.progress != 0 or (charged and unit.input != recipe.input):
		return false
	if ready and unit.output != recipe.output:
		return false
	if (unit.active_batch > 0) != unit.processing or (unit.output_batch > 0) != ready:
		return false
	var batch := maxi(unit.active_batch, unit.output_batch)
	if batch != 0 and (model.batch_recipes.get(str(batch)) != unit.recipe_id or batch == model.delivered_batch):
		return false
	if batch != 0:
		for entity in model.entities:
			if entity.id != unit.id and batch in [entity.get("batch"), entity.get("active_batch"), entity.get("output_batch")]:
				return false
	match unit.recipe_id:
		"solvent_trial":
			return doses == int(ready) or (doses == 1 and not ready and not charged)
		"crust_solvent":
			if doses == 0 or model.discovery.passages.outer and ready:
				return false
			if charged:
				return doses < DOSES
			return doses > 1 and processed == 0
		"rich_catalyst":
			return sampled == 1 and processed == int(not charged)
	return false
