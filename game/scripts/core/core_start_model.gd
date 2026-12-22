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
	return {Energy.CELL: CELL_COUNT} if core.repaired else starting_items.duplicate()


func _research_stock(_id: String) -> Dictionary:
	return _sealed_stock()


func research(_id: String) -> Dictionary:
	return failure("精密装配随核心修复恢复")


## Of the three collector allowances only one is the starter frame. The
## two reserved kits are never presented as available to the player.
func collector_assembled() -> bool:
	return kits.collector > RESERVED_COLLECTORS or entity_at(MINE).get("type") == "collector"


func assembly_offer() -> Dictionary:
	if not core.repaired or not near_entity(core):
		return failure("请靠近修复后的基地核心")
	if collector_assembled():
		return failure("采集器机架已用完")
	if not bag.has(Start.SEAL):
		return failure("还需 1 个密封件，可在背包中合成")
	return success()


func assemble_collector() -> Dictionary:
	var offer := assembly_offer()
	if not offer.ok:
		return offer
	Items.add(bag, Start.SEAL, -1)
	kits.collector += 1
	revision += 1
	return success()


func grid_installed() -> bool:
	return entity_at(JUNCTIONS[0]).get("type") == "power_junction"


func grid_offer() -> Dictionary:
	if not core.repaired or not near_entity(core) or not collector_assembled():
		return failure("请先在核心装配采集器")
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


func device_unlocked(type: String) -> bool:
	return core.repaired and type in ["collector", "power_junction"]


func place(_type: String, _cell: Vector2i, _dir := -1, _player: Variant = null) -> Dictionary:
	return failure("起步设备请按 B 在指定位置确认施工")


func salvage(_id: int, _confirmed := false) -> Dictionary:
	return failure("起步设备暂不可回收")


func configure_output(_id: int, _port_id: String, _item: String, _enabled: bool) -> Dictionary:
	return failure("核心暂未开放送出载体")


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
	balance.expected[Start.SEAL] = crafted - int(core.repaired) - int(collector_assembled())
	balance.balanced = true
	for item in balance.expected.keys() + balance.held.keys():
		if balance.held.get(item, 0) != balance.expected.get(item, 0):
			balance.balanced = false
			break
	return balance


func check_restored_line() -> Dictionary:
	var stock := {"porous_carrier": PACKS} if core.repaired else {}
	if core.items != stock or researched.has(Progression.ASSEMBLY) != core.repaired:
		return failure("核心维修与研究支出、载体库存不符")
	for item in bag:
		if not Start.NAMES.has(item) or bag[item] <= 0:
			return failure("起步背包中有无效物资")
	if not material_balance().balanced:
		return failure("采集、合成、维修与装配用料不守恒")
	return success()
