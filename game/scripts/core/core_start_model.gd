extends "res://scripts/core/first_run_model.gd"

## Only this supply starts without a factory. Salvage never counts as mined
## ore, and hand pressing never issues a production batch.
const Start := preload("res://data/factory/core_start_rules.gd")

const RESERVED_COLLECTORS: int = Integrated.SUPPLY.collector - 1
const MINE_SITE := {"type": "collector", "x": MINE.x, "z": MINE.y}
const OUTLET_CELL := MINE + Vector2i(2, 1)

var collected: Array[String] = []
var crafted := 0


func _init() -> void:
	super(Start.SUPPLY)
	actor.z = 20.5
	core.repaired = false
	for type in Start.FRAMES:
		kits[type] -= 1
	_refresh_automatic_power()


func nearest_site(item := "", within := INF) -> String:
	var point := Vector2(actor.x, actor.z)
	var nearest := ""
	for site in Start.SITES:
		if site in collected or (not item.is_empty() and item != Start.SITES[site].item):
			continue
		var distance := point.distance_to(Start.center(site))
		if distance <= within:
			within = distance
			nearest = site
	return nearest


func gather(site: String) -> Dictionary:
	if not Start.SITES.has(site) or site in collected:
		return failure("这里没有可采集的物资")
	var point := Vector2(actor.x, actor.z)
	var goal := Start.center(site)
	if point.distance_to(goal) > 2.0 or not Grid.line_open(point, goal, discovery.passages, map_id):
		return failure("请靠近采集点")
	var drop: Dictionary = Start.SITES[site]
	if Items.count(bag) + drop.amount > BAG_CAPACITY:
		return failure("背包空间不足，物资仍留在原地")
	Items.add(bag, drop.item, drop.amount)
	collected.append(site)
	revision += 1
	return success({"item": drop.item, "amount": drop.amount})


func craft_limit() -> int:
	var limit := Start.FRAMES.size() + 1 - crafted
	for item in Start.COST:
		limit = mini(limit, floori(float(bag.get(item, 0)) / Start.COST[item]))
	return limit


func craft_seals(amount: Variant) -> Dictionary:
	if not amount is int or amount <= 0 or amount > craft_limit():
		return failure("材料不足或合成数量无效")
	for item in Start.COST:
		Items.add(bag, item, -amount * Start.COST[item])
	Items.add(bag, Start.SEAL, amount)
	crafted += amount
	revision += 1
	return success({"amount": amount})


func repair_status() -> Dictionary:
	if not near_entity(core):
		return failure("请靠近基地核心")
	if core.repaired:
		return failure("核心已修复")
	if bag.get(Start.SEAL, 0) < 1:
		return failure("需要 1 个密封件，请在背包中合成")
	return super.research_status(Progression.ASSEMBLY)


func repair() -> Dictionary:
	var valid := repair_status()
	if not valid.ok:
		return valid
	# Research consumes only the sealed allotment. No player plate enters
	# storage and no delivery cursor advances during the repair.
	var stock := _sealed_stock()
	_consume_payment(stock, research_nodes[Progression.ASSEMBLY].cost)
	researched[Progression.ASSEMBLY] = true
	stock.erase(Energy.CELL)
	core.items = stock
	Items.add(bag, Start.SEAL, -1)
	core.repaired = true
	revision += 1
	_refresh_automatic_power()
	return success()


func _sealed_stock() -> Dictionary:
	if not core.repaired:
		return starting_items.duplicate()
	return {Energy.CELL: CELL_COUNT} if entity_at(GENERATOR).is_empty() else {}


func _research_stock(_id: String) -> Dictionary:
	return _sealed_stock()


func research(_id: String) -> Dictionary:
	return failure("精密装配随核心修复恢复")


## Of the three collector allowances only one is the starter frame. The
## two reserved kits are never presented as available to the player.
func collector_assembled() -> bool:
	return kits.collector > RESERVED_COLLECTORS or entity_at(MINE).get("type") == "collector"


func frame_assembled(type: String) -> bool:
	match type:
		"collector": return collector_assembled()
		"refinery": return kits.refinery > 0 or entity_at(PRIMARY).get("type") == type
		"assembler": return kits.assembler > 0 or entity_at(PRESS).get("type") == type
	return false


func next_frame() -> String:
	if not core.repaired:
		return ""
	if not collector_assembled():
		return "collector"
	if not frame_assembled("refinery"):
		return "refinery"
	if not entity_at(PRIMARY).is_empty() and not frame_assembled("assembler"):
		return "assembler"
	return ""


func frame_offer(type: String) -> Dictionary:
	# Repair releases the same three starter frames to both assembly pages.
	# Only the resulting kit travels. Construction still checks the site.
	if not core.repaired:
		return failure("请先修复基地核心，解锁起步机架")
	if type not in Start.FRAMES or type != next_frame():
		return failure("机架已用完或前置设备尚未建好")
	if not bag.has(Start.SEAL):
		return failure("还需 1 个密封件，可在背包中合成")
	return success()


func assemble_frame(type: String) -> Dictionary:
	var offer := frame_offer(type)
	if not offer.ok:
		return offer
	Items.add(bag, Start.SEAL, -1)
	kits[type] += 1
	revision += 1
	return success()


func assembly_offer() -> Dictionary:
	return frame_offer("collector")


func assemble_collector() -> Dictionary:
	return assemble_frame("collector")


func grid_installed() -> bool:
	return entity_at(JUNCTIONS[0]).get("type") == "power_junction"


func grid_offer() -> Dictionary:
	if not core.repaired or not collector_assembled():
		return failure("请先修复核心并装配采集器")
	if not near_entity(core):
		return failure("请靠近基地核心确认配电线路")
	if grid_installed():
		return failure("配电线路已接入")
	if kits.power_junction < JUNCTIONS.size():
		return failure("配电节点不足")
	for cell in JUNCTIONS:
		var valid := placement("power_junction", cell, actor)
		if not valid.ok:
			return valid.merged({"conflict": cell})
	return success()


func install_grid() -> Dictionary:
	var valid := grid_offer()
	if not valid.ok:
		return valid
	# All six distinct, fixed footprints are validated before the first debit.
	for cell in JUNCTIONS:
		_place_entity("power_junction", cell, 0)
	_refresh_automatic_power()
	return success()


func mine_offer(cell: Vector2i = MINE, dir := 0) -> Dictionary:
	if not core.repaired or not grid_installed() or kits.collector != RESERVED_COLLECTORS + 1:
		return failure("需要已装配的采集器和核心配电线路")
	if cell != MINE or mineral_at(cell) != "iron_ore" or dir != 0:
		return failure("请对准西北铁矿，出矿口朝东")
	if not near_entity(MINE_SITE):
		return failure("请靠近西北铁矿")
	var valid := placement("collector", cell, actor)
	if not valid.ok:
		return valid
	if not entity_at(OUTLET_CELL).is_empty():
		return failure("请留出东侧出矿口")
	var node := entity_at(JUNCTIONS[0])
	var reach := Grid.reachability(node, MINE_SITE, discovery.passages, map_id)
	grid.rebuild(self)
	var network: int = grid.membership.get(node.id, -1)
	if not reach.ok or network < 0 or core.id not in grid.groups[network].sources:
		return failure("矿床未接入核心电网")
	return reach


func install_collector(cell: Vector2i = MINE, dir := 0) -> Dictionary:
	var valid := mine_offer(cell, dir)
	if not valid.ok:
		return valid
	var placed := super.place("collector", cell, dir, actor)
	if placed.ok:
		placed.entity.enabled = false
	return placed


func start_collector() -> Dictionary:
	var unit := entity_at(MINE)
	if unit.get("type") != "collector":
		return failure("请先在铁矿安装采集器")
	var network: int = power_state().devices[unit.id].network
	if network < 0 or core.id not in grid.groups[network].sources:
		return failure("采集器未接入核心电网")
	return set_device_enabled(unit.id, true)


func outlet_ore() -> int:
	return entity_at(MINE).get("buffer", {}).get("iron_ore", 0)


## Orders are derived from the actual footprints and frame inventory.
## The return and the press can be built in either order.
func build_group() -> String:
	if generated == 0:
		return ""
	if entity_at(FORK).is_empty():
		return "ore_line"
	if entity_at(PRIMARY).is_empty():
		return "refinery" if kits.refinery > 0 else ""
	if entity_at(RETURN_HEAD).is_empty():
		return "trunk"
	return "assembler" if kits.assembler > 0 else ""


func group_site(group: String) -> Dictionary:
	match group:
		"ore_line": return {"type": "splitter", "x": FORK.x, "z": FORK.y}
		"refinery", "trunk": return {"type": "refinery", "x": PRIMARY.x, "z": PRIMARY.y}
		"assembler": return {"type": "assembler", "x": PRESS.x, "z": PRESS.y}
	return {}


## Preview, installation and restoration share the same directed paths.
## The splitter owns its cell from the outset and never replaces live cargo.
func group_plan(group: String) -> Array[Dictionary]:
	var plan: Array[Dictionary] = []
	match group:
		"ore_line":
			_append_route(plan, ore_path(), PRIMARY)
			_append_route(plan, north_branch(), INLET)
			plan.append({"type": "storage", "cell": TERMINAL, "dir": 0})
			plan.append({"type": Energy.GENERATOR, "cell": GENERATOR, "dir": 0})
		"refinery":
			plan.append({"type": group, "cell": PRIMARY, "dir": 0})
		"trunk":
			_append_route(plan, main_output(), RETURN_START)
		"assembler":
			plan.append({"type": group, "cell": PRESS, "dir": 0})
			_append_route(plan, carrier_path(), PRESS)
			_append_route(plan, [PACK_BELT], PACK_BELT + Vector2i.RIGHT)
	return plan


func _append_route(plan: Array[Dictionary], path: Array[Vector2i], destination: Vector2i) -> void:
	var dirs := path_directions(path, 0, destination)
	for i in path.size():
		plan.append({"type": "splitter" if path[i] == FORK else "belt", "cell": path[i], "dir": dirs[i]})


func group_offer(group: String) -> Dictionary:
	if group.is_empty() or group != build_group():
		return failure("施工条件已变化，请重新查看目标")
	if not near_entity(group_site(group)):
		return failure("请靠近施工位置")
	var plan := group_plan(group)
	var remaining := kits.duplicate()
	for spec in plan:
		var valid := placement(spec.type, spec.cell, actor)
		if not valid.ok:
			return valid.merged({"conflict": spec.cell})
		if not entity_at(spec.cell).is_empty() or spec.dir < 0 or spec.dir >= DIRS.size():
			return failure("线路被占用或方向错误").merged({"conflict": spec.cell})
		remaining[spec.type] -= 1
		if remaining[spec.type] < 0:
			return failure("本段构件不足")
	return success({"plan": plan})


func install_group(group: String) -> Dictionary:
	var valid := group_offer(group)
	if not valid.ok:
		return valid
	# Fixed groups are disjoint. No tick, input or stock transfer can
	# intervene between the complete preflight and this synchronous commit.
	for spec in valid.plan:
		if spec.type == "belt":
			_place_entity(spec.type, spec.cell, spec.dir)
		else:
			var placed := super.place(spec.type, spec.cell, spec.dir, actor)
			if not placed.ok:
				return placed
			if spec.type == Energy.GENERATOR:
				placed.entity.fuel[Energy.CELL] = CELL_COUNT
	return success()


func has_manual_return() -> bool:
	return true


func _can_route() -> bool:
	return not entity_at(RETURN_HEAD).is_empty() and entity_at(MINE).get("enabled", false)


func connect_return(corner: Vector2i) -> Dictionary:
	var status := return_status(corner)
	if not status.ok:
		return status
	var dirs := path_directions(status.path, 0, status.destination)
	for i in status.path.size():
		_place_entity("belt", status.path[i], dirs[i])
	return success()


func line_complete() -> bool:
	return core.items.get("metal_plate", 0) > 0 and not entity_at(PRESS).is_empty() and connected_corner() != Vector2i.ZERO


## Arrival of the first plate is observable, not a condition for opening
## the service belt. The codec checks the complete layout at confirmation.
func handoff_offer() -> Dictionary:
	if not near_entity(core):
		return failure("请靠近基地核心")
	if not core.repaired or not researched.has(Progression.ASSEMBLY):
		return failure("请先修复核心")
	if not entity_at(MINE).get("enabled", false):
		return failure("请先启动铁矿采集器")
	if entity_at(PRIMARY).is_empty() or connected_corner() == Vector2i.ZERO:
		return failure("请先接通主炉回程")
	if entity_at(PRESS).is_empty():
		return failure("请先安装组装机与连接带")
	if crafted != Start.FRAMES.size() + 1 or collected.size() != Start.SITES.size() or not bag.is_empty():
		return failure("起步材料和机架尚未结清")
	if started() or core.items.get("porous_carrier", 0) != PACKS:
		return failure("核心西口或载体库存异常")
	return success()


func device_unlocked(type: String) -> bool:
	return core.repaired and type in ["collector", "power_junction", "refinery", "assembler",
		"belt", "splitter", "storage", Energy.GENERATOR]


func place_path(_path: Array[Vector2i], _dir := 0, _destination: Variant = null, _reuse_start := false) -> Dictionary:
	return failure("请在指定工位施工")


func rotate(_id: int) -> Dictionary:
	return failure("起步产线的方向固定")


func set_device_enabled(id: int, enabled: bool) -> Dictionary:
	match by_id(id).get("type"):
		Energy.GENERATOR: return failure("北线电芯留给扩建使用")
		"refinery", "assembler": return failure("起步加工设备按供电和来料自动运行")
	return super.set_device_enabled(id, enabled)


func change_recipe(_id: int, _recipe_id: String) -> Dictionary:
	return failure("起步设备使用固定配方")


func cancel_batch(_id: int) -> Dictionary:
	return failure("起步设备不可取消加工")


func place(_type: String, _cell: Vector2i, _dir := -1, _player: Variant = null) -> Dictionary:
	return failure("起步设备请按 B 在指定位置确认施工")


func salvage(_id: int, _confirmed := false) -> Dictionary:
	return failure("起步设备暂不可回收")


func configure_output(_id: int, _port_id: String, _item: String, _enabled: bool) -> Dictionary:
	return failure("请在核心仓库确认送出载体")


func transfer(_id: int, _item: String, _putting: bool, _all_items: bool) -> Dictionary:
	return failure("起步物资仅用于随身合成、维修与装配")


func material_balance() -> Dictionary:
	var balance := super.material_balance()
	Items.merge(balance.held, _sealed_stock())
	for site in collected:
		var drop: Dictionary = Start.SITES[site]
		Items.add(balance.expected, drop.item, drop.amount)
	for item in Start.COST:
		balance.expected[item] = balance.expected.get(item, 0) - crafted * Start.COST[item]
	balance.expected[Start.SEAL] = crafted - int(core.repaired)
	for type in Start.FRAMES:
		balance.expected[Start.SEAL] -= int(frame_assembled(type))
	balance.balanced = true
	for item in balance.expected.keys() + balance.held.keys():
		if balance.held.get(item, 0) != balance.expected.get(item, 0):
			balance.balanced = false
			break
	return balance


func check_restored_line() -> Dictionary:
	var stock := {"porous_carrier": PACKS} if core.repaired else {}
	if core.items.get("metal_plate", 0) > 0:
		stock.metal_plate = core.items.metal_plate
	if core.items != stock or researched.has(Progression.ASSEMBLY) != core.repaired:
		return failure("核心维修与研究支出、载体库存不符")
	for item in bag:
		if not Start.NAMES.has(item) or bag[item] <= 0:
			return failure("起步背包中有无效物资")
	if not material_balance().balanced:
		return failure("采集、合成、维修与装配用料不守恒")
	return success()
