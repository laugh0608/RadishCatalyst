extends "res://scripts/core/integrated_model.gd"

## Fixed starter supply. The new lane uses the normal grid, recipes and kits.
const PREWIRED_SUPPLY := "factory_first_run_v1"
const FIXED_SUPPLY := "factory_first_run_v2"
const CATALYST_SUPPLY := "factory_first_run_v3"
const PASSAGE_SUPPLY := "factory_first_run_v4"
const SUPPLY := "factory_first_run_v5"
const BAG_CAPACITY := 200
const Passage := preload("res://scripts/core/first_passage.gd")
const Catalyst := preload("res://scripts/core/first_catalyst_line.gd")
## Stable installation order for the prebuilt line and the v6 grid.
const JUNCTIONS := [
	Vector2i(-24, -10), Vector2i(-24, 0), Vector2i(-24, 8),
	Vector2i(-16, 16), Vector2i(-24, 21), Vector2i(-16, 22),
]
const MINE := Vector2i(-28, -12)
const PRIMARY := Vector2i(-24, 4)
const PRESS := Vector2i(-15, 24)
const PACK_BELT := Vector2i(-12, 25)
const FORK := Vector2i(-26, -7)
const GENERATOR := Vector2i(-10, -11)
const TERMINAL := Vector2i(-3, -8)
const LINK := Vector2i(-17, -10)
const INLET := Vector2i(-14, -7)
const OUTLET := Vector2i(-4, -7)
const DEFAULT_SITE := Vector2i(-10, -7)
const NORTH_BELTS := OUTLET.x - INLET.x - 1
const RETURN_HEAD := Vector2i(-7, 16)
const RETURN_START := RETURN_HEAD + Vector2i.DOWN
const RETURN_END_Z := Integrated.CORE_CELL.y - 1
const WEST_INLET: int = Integrated.CORE_CELL.x + Integrated.CELLS[0][0].x
const EAST_INLET: int = Integrated.CORE_CELL.x + Integrated.CELLS[0][2].x
const PREWIRED_CORNER := Vector2i(-8, 17)
const CELL_COUNT := 5
const PACKS: int = Expansion.ASSEMBLY_COST.refinery
const PER_PACK: int = Expansion.RECIPES.construction_assembly.input.metal_plate
const PLATES: int = PER_PACK * PACKS


func _init(supply: String = SUPPLY) -> void:
	super()
	supply_id = supply
	kits[Energy.GENERATOR] = 1
	starting_items = Progression.NODES[Progression.ASSEMBLY].cost.duplicate()
	Items.add(starting_items, "porous_carrier", PACKS * Expansion.RECIPES.construction_assembly.input.porous_carrier)
	Items.add(starting_items, Energy.CELL, CELL_COUNT)


func device_unlocked(type: String) -> bool:
	# The single preinstalled unit grants neither research nor extra kits.
	if type == Energy.GENERATOR:
		return kits[type] == 1 and entity_at(GENERATOR).is_empty()
	return super.device_unlocked(type)


func survey_sample(pickup := false) -> Dictionary:
	if supply_id != CATALYST_SUPPLY or not pickup:
		return failure("请先在北仓领取研究用板")
	return super.survey_sample(true)


func _research_stock(id: String) -> Dictionary:
	# The optional research is paid at the core, directly from the shipment.
	return bag if id == Progression.SAMPLE else super._research_stock(id)


func research_status(id: String) -> Dictionary:
	if id != Progression.ASSEMBLY and (id != Progression.SAMPLE or supply_id != CATALYST_SUPPLY):
		return failure("首程尚未开放这项研究")
	return super.research_status(id)


func has_catalyst_line() -> bool:
	return supply_id in [CATALYST_SUPPLY, PASSAGE_SUPPLY]


func recipe_available(id: String) -> bool:
	if supply_id == PASSAGE_SUPPLY and researched.has(Progression.SAMPLE):
		match id:
			"solvent_trial": return discovery.sample_taken and not discovery.trial_completed
			"crust_solvent": return discovery.trial_completed and completed_by_recipe.crust_solvent < Passage.DOSES - 1
			"rich_catalyst":
				# One field sample, without unlocking the inner mine's industrial recipe.
				return discovery.passages.outer and extracted_by_item.rich_crystal == 1 and completed_by_recipe.rich_catalyst == 0
	if id in Progression.NODES[Progression.SAMPLE].recipes and id != "basic_catalyst":
		return false
	return super.recipe_available(id)


func feedback(e: Dictionary) -> Dictionary:
	var state := super.feedback(e)
	if supply_id != PASSAGE_SUPPLY or e.type != "reactor" or e.recipe_id == "basic_catalyst":
		return state
	if e.processing or not e.input.is_empty() or not e.output.is_empty():
		return state
	# This reactor selects its own next charge. Never ask for the manual
	# recipe switch offered in free construction worlds.
	var detail := "试制需要矿壳样本和 2 份催化剂"
	if completed_by_recipe.rich_catalyst == 1:
		detail = "富晶加工完成，已取走 3 份催化剂"
	elif completed_by_recipe.solvent_trial + completed_by_recipe.crust_solvent == Passage.DOSES:
		detail = "等待带回 1 份富集晶体"
	elif discovery.trial_completed:
		detail = "下一批需要 2 份催化剂"
	state.label = detail
	state.production = detail
	return state


func change_recipe(id: int, recipe_id: String) -> Dictionary:
	if supply_id == SUPPLY:
		return failure("扩建设备按预设配方生产")
	if supply_id == PASSAGE_SUPPLY:
		return failure("首程反应器按各自产线的工艺运行")
	return super.change_recipe(id, recipe_id)


func cancel_batch(id: int) -> Dictionary:
	if supply_id in [SUPPLY, PASSAGE_SUPPLY]:
		return failure("首程加工中的批次不可取消")
	return super.cancel_batch(id)


func transfer(id: int, item: String, putting: bool, all_items: bool) -> Dictionary:
	if supply_id == SUPPLY:
		return failure("请在核心或组装机面板选择本次扩建用板")
	if supply_id == PASSAGE_SUPPLY:
		return failure("请在催化剂仓按整批领料，在制剂机按配方取放")
	if supply_id == CATALYST_SUPPLY or (supply_id == FIXED_SUPPLY and by_id(id).get("type") == "storage"):
		return failure("首程仓库只在北仓按需领用研究材料")
	return super.transfer(id, item, putting, all_items)


func placement(type: String, cell: Vector2i, player: Variant = null) -> Dictionary:
	if type == Energy.GENERATOR and cell != GENERATOR:
		return failure("首程发电机仅可安装在北线机位")
	return super.placement(type, cell, player)


func check_restored_line() -> Dictionary:
	if completed_by_recipe.size() != recipes.size() or assembly_counts.size() != assembly_costs.size():
		return failure("首程配方或装配计数不完整")
	if kits.size() != Integrated.SUPPLY.size() + 1 or not kits.has(Energy.GENERATOR):
		return failure("首程构件清单不完整")
	for spec in [[MINE, "collector"], [PRIMARY, "refinery"], [PRESS, "assembler"],
			[FORK, "splitter"], [GENERATOR, Energy.GENERATOR], [TERMINAL, "storage"]]:
		var unit := entity_at(spec[0])
		if unit.get("type") != spec[1] or Vector2i(unit.x, unit.z) != spec[0]:
			return failure("首程预置设备缺失或移位")
		if spec[1] in ["collector", "assembler", "refinery"] and not unit.get("enabled") is bool:
			return failure("首程设备开关无效")
	if not automatic_power or not researched.has(Progression.ASSEMBLY):
		return failure("首程供给与电网或研究不符")
	if entity_at(PRESS).recipe_id != "construction_assembly" or entity_at(PRIMARY).recipe_id != "direct_refining":
		return failure("首程预置设备配方无效")
	if (started() and core.outputs.OUT_W0.item != "porous_carrier") or (entity_at(MINE).enabled and not started()):
		return failure("载体输送或采集状态无效")
	if not _valid_return():
		return failure("主炉回程、传送带数量或核心收料记录不符")
	if supply_id == SUPPLY and not _valid_ore_feed():
		return failure("铁矿分流器、主炉矿带或北线预留矿带不符")
	if supply_id == SUPPLY and not _valid_press_belts():
		return failure("组装机连接带方向、在途货物或载体数量不符")
	if supply_id == SUPPLY and not _valid_plate_supply():
		return failure("背包板材、在制投入或构件包数量与本次扩建不符")
	var generator := entity_at(GENERATOR)
	if not generator.fuel.is_empty() and (generator.fuel.size() != 1 or not generator.fuel.has(Energy.CELL)
			or generator.fuel[Energy.CELL] < 1 or generator.fuel[Energy.CELL] > CELL_COUNT):
		return failure("首程发电机燃料无效")
	# No cell production, transfers or salvage on this supply. The sealed
	# magazine and remaining ticks determine the lifetime fuel debit.
	var activated: int = CELL_COUNT - generator.fuel.get(Energy.CELL, 0)
	var ticks_spent: int = activated * Integrated.BURN_TICKS - generator.burn_remaining_ticks
	if ticks_spent < 0 or ticks_spent > statistics.ticks:
		return failure("发电机余时与已消耗电芯不符")
	statistics.totals.cells_activated = activated
	# Match the simulation's exact 6 kJ per step before multiplying by the tick count.
	statistics.totals.fuel_released_kj = ticks_spent * (Energy.GENERATOR_KW * STEP)
	var extra := second_furnace()
	var made: int = assembly_counts.refinery
	if made > 1 or first_expansion_placed != (not extra.is_empty()) or kits.refinery + int(first_expansion_placed) != made:
		return failure("首程装配记录与精炼炉数量不符")
	if not extra.is_empty() and (not extra.get("enabled") is bool or extra.recipe_id != "direct_refining"
			or not on_lane(Vector2i(extra.x, extra.z))):
		return failure("北线精炼炉状态无效")
	if not _valid_lane(extra):
		return failure("北线设备、传送带或并网状态不符")
	var extra_reactor := false
	if supply_id == PASSAGE_SUPPLY:
		var passage := Passage.new(self)
		var restored := passage.check_restored()
		if not restored.ok:
			return restored
		extra_reactor = not passage.machine().is_empty()
	var chemistry := Catalyst.new(self).check_restored(extra_reactor)
	if not chemistry.ok:
		return chemistry
	if not material_balance().balanced:
		return failure("首程原料、在制品与成品不守恒")
	return success()


## Both v5 origins share the fixed ore feed. A valid kit count alone
## cannot detect a reversed belt upstream of the buildable northern lane.
func _valid_ore_feed() -> bool:
	for path: Array[Vector2i] in [ore_path(), north_branch()]:
		var directions := path_directions(path, DIRS.find(Vector2i.RIGHT))
		for i in path.size():
			var unit := entity_at(path[i])
			var type := "splitter" if path[i] == FORK else "belt"
			if unit.get("type") != type or unit.dir != directions[i] or unit.cargo not in ["", "iron_ore"]:
				return false
	return true


func _valid_lane(extra: Dictionary) -> bool:
	var has_input := not entity_at(INLET).is_empty()
	var has_output := not entity_at(OUTLET).is_empty()
	if (has_input and extra.is_empty()) or (has_output and not has_input) or (north_delivered() and not has_output):
		return false
	if linked() and (grid.membership[core.id] != grid.membership[entity_at(GENERATOR).id] or (not north_delivered() and seconds_left() > 0)):
		return false
	var furnaces := 0
	for e in entities:
		if e.type == "refinery":
			furnaces += 1
	if furnaces != 1 + int(first_expansion_placed):
		return false
	for x in range(INLET.x, OUTLET.x + 1):
		var e := entity_at(Vector2i(x, INLET.y))
		if not extra.is_empty() and x in [extra.x, extra.x + 1]:
			continue
		var needs_belt: bool = not extra.is_empty() and (has_input if x < extra.x else has_output)
		if needs_belt:
			if e.get("type") != "belt" or e.dir != DIRS.find(Vector2i.RIGHT):
				return false
		elif not e.is_empty():
			return false
	return true


func second_furnace() -> Dictionary:
	for e in entities:
		if e.type == "refinery" and Vector2i(e.x, e.z) != PRIMARY:
			return e
	return {}


func started() -> bool:
	return core.outputs.OUT_W0.enabled


func start_feed() -> Dictionary:
	if started():
		return failure("载体输送已启动")
	return configure_output(core.id, "OUT_W0", "porous_carrier", true)


static func belt_cells(points: Array[Vector2i]) -> Array[Vector2i]:
	var cells: Array[Vector2i] = [points[0]]
	for target: Vector2i in points.slice(1):
		var cursor: Vector2i = cells.back()
		var delta := target - cursor
		var step := delta.sign()
		assert(step.x == 0 or step.y == 0)
		for _i in absi(delta.x) + absi(delta.y):
			cursor += step
			cells.append(cursor)
	return cells


static func ore_path() -> Array[Vector2i]:
	return belt_cells([Vector2i(-26, -11), Vector2i(-26, 4), Vector2i(-25, 4)])


static func north_branch() -> Array[Vector2i]:
	return belt_cells([FORK + Vector2i.RIGHT, INLET + Vector2i.LEFT])


static func carrier_path() -> Array[Vector2i]:
	return belt_cells([Vector2i(-12, 23), Vector2i(-16, 23), Vector2i(-16, 24)])


static func main_output() -> Array[Vector2i]:
	return belt_cells([Vector2i(-22, 4), Vector2i(-11, 4), Vector2i(-11, 10), Vector2i(-7, 10), RETURN_HEAD])


static func return_path(corner: Vector2i) -> Array[Vector2i]:
	# Include the outlet column in the preview so a reversed connection
	# has a visible explanation. Only real dockable inputs may be built.
	if corner.x < WEST_INLET or corner.x > RETURN_START.x or corner.y < RETURN_START.y or corner.y > RETURN_END_Z:
		return []
	return belt_cells([RETURN_START, Vector2i(RETURN_START.x, corner.y), corner, Vector2i(corner.x, RETURN_END_Z)])


func _belt_faces(cell: Vector2i, direction: Vector2i) -> bool:
	var belt := entity_at(cell)
	return belt.get("type") == "belt" and DIRS[belt.dir] == direction


func connected_corner() -> Vector2i:
	# Follow only the permitted south, west, south spans. The empty
	# sentinel is outside the build area. No separate quest flag is saved.
	if not _belt_faces(RETURN_HEAD, Vector2i.DOWN):
		return Vector2i.ZERO
	var cell := RETURN_START
	while cell.y <= RETURN_END_Z and _belt_faces(cell, Vector2i.DOWN):
		cell.y += 1
	while cell.x > WEST_INLET and _belt_faces(cell, Vector2i.LEFT):
		cell.x -= 1
	if cell.x > EAST_INLET or cell.y > RETURN_END_Z:
		return Vector2i.ZERO
	for z in range(cell.y, RETURN_END_Z + 1):
		if not _belt_faces(Vector2i(cell.x, z), Vector2i.DOWN):
			return Vector2i.ZERO
	return cell


func has_manual_return() -> bool:
	return supply_id in [FIXED_SUPPLY, SUPPLY]


func _can_route() -> bool:
	return started() and entity_at(MINE).enabled


func return_status(corner: Vector2i) -> Dictionary:
	if not has_manual_return() or connected_corner() != Vector2i.ZERO:
		return failure("主炉回程已接通")
	if not _can_route():
		return failure("请先启动西北铁矿采集器")
	if not _belt_faces(RETURN_HEAD, Vector2i.DOWN):
		return failure("主炉出料带末端方向不符")
	if not near_entity(entity_at(RETURN_HEAD)):
		return failure("请靠近核心北侧的传送带末端")
	var path := return_path(corner)
	if path.is_empty():
		return failure("在三个黄色入口前的方格内选择拐点")
	if corner.x == RETURN_START.x:
		return failure("青色箭头是出料口，请改选左侧黄色进料口")
	var destination := Vector2i(corner.x, Integrated.CORE_CELL.y)
	var dock := belt_dock_status(path, destination)
	if not dock.ok:
		return failure(dock.reason)
	if kits.belt < path.size() + NORTH_BELTS:
		return failure("传送带不足，需为北线预留 %d 段" % NORTH_BELTS)
	for cell in path:
		var valid := placement("belt", cell)
		if not valid.ok:
			return valid
	return success({"path": path, "destination": destination, "port": dock.input})


func connect_return(corner: Vector2i) -> Dictionary:
	var status := return_status(corner)
	if not status.ok:
		return status
	return place_path(status.path, DIRS.find(Vector2i.DOWN), status.destination)


func _valid_return() -> bool:
	var belt_count := 0
	for entity in entities:
		if entity.type == "belt":
			belt_count += 1
	if belt_count + kits.belt != Integrated.SUPPLY.belt:
		return false
	var trunk := main_output()
	for i in trunk.size():
		var next: Vector2i = trunk[i + 1] if i + 1 < trunk.size() else RETURN_START
		if not _belt_faces(trunk[i], next - trunk[i]):
			return false
	var occupied := 0
	for x in range(WEST_INLET, RETURN_START.x + 1):
		for z in range(RETURN_START.y, RETURN_END_Z + 1):
			if not entity_at(Vector2i(x, z)).is_empty():
				occupied += 1
	# Plates can only enter through this line. The cursor is kept even
	# after pickup, so it must agree with stock and subsequent processing.
	var received: bool = (core.items.has("metal_plate") or bag.has("metal_plate")
		or packs_in_progress() or assembly_counts.refinery > 0)
	if received != core.input_cursors.has("metal_plate"):
		return false
	if occupied == 0:
		return has_manual_return() and not received
	var corner := connected_corner()
	if corner == Vector2i.ZERO or occupied != return_path(corner).size():
		return false
	if supply_id == PREWIRED_SUPPLY:
		if corner != PREWIRED_CORNER:
			return false
	elif not entity_at(MINE).enabled:
		return false
	if not received:
		return true
	var dock := belt_dock_status(return_path(corner), Vector2i(corner.x, Integrated.CORE_CELL.y))
	return dock.ok and core.input_cursors.metal_plate == dock.input.index + 1


## Count each plate once, regardless of where a finished pack is travelling.
func plates_fed() -> int:
	var press := entity_at(PRESS)
	return (press.input.get("metal_plate", 0) + press.invested.get("metal_plate", 0)
		+ completed_by_recipe.construction_assembly * PER_PACK)


func plates_needed() -> int:
	return PLATES - plates_fed() - bag.get("metal_plate", 0)


func _valid_press_belts() -> bool:
	var path := carrier_path()
	var carriers: int = core.items.get("porous_carrier", 0)
	for i in path.size():
		var next: Vector2i = path[i + 1] if i + 1 < path.size() else PRESS
		if not _belt_faces(path[i], next - path[i]):
			return false
		var cargo: String = entity_at(path[i]).cargo
		if cargo not in ["", "porous_carrier"]:
			return false
		carriers += int(cargo == "porous_carrier")
	var press := entity_at(PRESS)
	carriers += press.input.get("porous_carrier", 0) + press.invested.get("porous_carrier", 0)
	var remaining: int = PACKS - completed_by_recipe.construction_assembly
	return carriers == remaining * recipes.construction_assembly.input.porous_carrier and _belt_faces(PACK_BELT, Vector2i.RIGHT)


func _valid_plate_supply() -> bool:
	var press := entity_at(PRESS)
	var recipe: Dictionary = recipes.construction_assembly
	if not bag.is_empty() and (bag.size() != 1 or bag.get("metal_plate", 0) <= 0):
		return false
	if not press.output.is_empty() and (press.output != recipe.output or press.processing):
		return false
	if press.invested != (recipe.input if press.processing else {}):
		return false
	if press.processing != (press.active_batch > 0) or press.progress >= recipe.seconds:
		return false
	if not press.processing and press.progress != 0:
		return false
	for item in press.input:
		if not recipe.input.has(item) or press.input[item] <= 0 or press.input[item] > recipe.input[item] * input_batches:
			return false
	if plates_needed() < 0 or (assembly_counts.refinery > 0 and completed_by_recipe.construction_assembly != PACKS):
		return false
	var ready: int = completed_by_recipe.construction_assembly - assembly_counts.refinery * PACKS
	var belt := entity_at(PACK_BELT)
	if belt.cargo not in ["", "construction_pack"]:
		return false
	return ready == core.items.get("construction_pack", 0) + press.output.get("construction_pack", 0) + int(belt.cargo == "construction_pack")


func plate_offer(id: int, putting: bool) -> Dictionary:
	if supply_id != SUPPLY or not started() or connected_corner() == Vector2i.ZERO:
		return failure("接通主炉回程后才能取放板材")
	if assembly_counts.refinery > 0 or completed_by_recipe.construction_assembly >= PACKS:
		return failure("本次扩建已备齐板材")
	var unit := by_id(id)
	var press := entity_at(PRESS)
	if unit.is_empty() or (id != core.id and id != press.id):
		return failure("此设备不接收扩建板材")
	if not near_entity(unit):
		return failure("已离开设备，请回到两格以内")
	var carried: int = bag.get("metal_plate", 0)
	if not putting:
		if id != core.id:
			return failure("已投入的板材由组装机加工")
		var need := plates_needed()
		if need <= 0:
			return failure("领料已足，请到组装机投料")
		var stock: int = core.items.get("metal_plate", 0)
		if stock <= 0:
			return failure("等待主炉送来金属板")
		var space := BAG_CAPACITY - Items.count(bag)
		if space <= 0:
			return failure("背包已满")
		return success({"limit": mini(need, mini(stock, space))})
	if carried <= 0:
		return failure("背包里没有金属板")
	var room := input_room(unit, "metal_plate", true)
	if id == press.id:
		room = mini(room, PLATES - plates_fed())
	if room <= 0:
		return failure("核心没有空位" if id == core.id else "组装机暂时不能收料")
	return success({"limit": mini(carried, room)})


func move_plates(id: int, putting: bool, amount: Variant) -> Dictionary:
	if not amount is int or amount <= 0:
		return failure("数量必须是正整数")
	var offer := plate_offer(id, putting)
	if not offer.ok:
		return offer
	if amount > offer.limit:
		return failure("当前最多可转移 %d 块，请重新选择" % offer.limit)
	var stock: Dictionary = core.items if id == core.id else by_id(id).input
	Items.add(stock, "metal_plate", amount if putting else -amount)
	Items.add(bag, "metal_plate", -amount if putting else amount)
	revision += 1
	return success({"amount": amount})


func collect_plates() -> Dictionary:
	if supply_id not in [PREWIRED_SUPPLY, FIXED_SUPPLY]:
		return failure("当前供给不能整批领取起步板材")
	if not started() or not near_entity(core):
		return failure("请靠近已启动的基地核心")
	if bag.get("metal_plate", 0) > 0 or packs_in_progress():
		return failure("本次装配已领料")
	if core.items.get("metal_plate", 0) < PLATES or Items.count(bag) + PLATES > BAG_CAPACITY:
		return failure("需要 %d 块金属板和足够的背包空间" % PLATES)
	Items.add(core.items, "metal_plate", -PLATES)
	Items.add(bag, "metal_plate", PLATES)
	revision += 1
	return success()


func packs_in_progress() -> bool:
	var press := entity_at(PRESS)
	return press.input.has("metal_plate") or press.processing or completed_by_recipe.construction_assembly > 0


func build_kit() -> Dictionary:
	if assembly_counts.refinery > 0:
		return failure("第二台精炼炉已装配")
	return assemble("refinery")


func linked() -> bool:
	return entity_at(LINK).get("type") == "power_junction"


func shipped() -> int:
	return entity_at(TERMINAL).items.get("metal_plate", 0)


func north_delivered() -> bool:
	# A validated chemistry world has already withdrawn two plates from this store.
	return shipped() > 0 or has_catalyst_line()


func seconds_left() -> float:
	var generator := entity_at(GENERATOR)
	return (generator.burn_remaining_ticks + generator.fuel.get(Energy.CELL, 0) * Integrated.BURN_TICKS) * STEP


func bridge_grid() -> Dictionary:
	if linked() or (shipped() == 0 and seconds_left() > 0):
		return failure("北线首板入仓或燃料耗尽后才能并网")
	if Vector2(actor.x, actor.z).distance_to(Vector2(LINK) + Vector2(0.5, 0.5)) > 2.5:
		return failure("请靠近联络点")
	return place("power_junction", LINK, 0, actor)


func powered() -> bool:
	return linked() or (entity_at(GENERATOR).enabled and seconds_left() > 0)


static func on_lane(cell: Vector2i) -> bool:
	return cell.y == INLET.y and cell.x > INLET.x and cell.x + 2 <= OUTLET.x


func site_status(cell: Vector2i) -> Dictionary:
	if not second_furnace().is_empty():
		return failure("北线精炼炉已建成")
	var status := placement("refinery", cell, actor)
	if not status.ok:
		return status
	if not on_lane(cell):
		return failure("对准北线东西向矿带，两端各留一格接带")
	if not powered():
		return failure("北线无电，请启动发电机或恢复并网")
	var target := {"type": "refinery", "x": cell.x, "z": cell.y}
	if not Grid.reachability(entity_at(GENERATOR), target, discovery.passages, map_id).ok:
		return failure("超出北线供电范围，请移近发电机")
	if not near_entity(entity_at(GENERATOR)) and not near_entity(target):
		return failure("请靠近发电机或预选炉位再施工")
	if kits.belt < NORTH_BELTS:
		return failure("传送带不足，无法接入两端")
	for x in range(INLET.x, OUTLET.x + 1):
		if not entity_at(Vector2i(x, INLET.y)).is_empty():
			return failure("北线接带通道被占用")
	return success()


func build_furnace(cell: Vector2i) -> Dictionary:
	var status := site_status(cell)
	if not status.ok:
		return status
	return place("refinery", cell, 0, actor)


func next_belt(furnace: Dictionary) -> Array[Vector2i]:
	var path: Array[Vector2i] = []
	if furnace.is_empty():
		return path
	if entity_at(INLET).is_empty():
		for x in range(INLET.x, furnace.x):
			path.append(Vector2i(x, INLET.y))
	elif entity_at(OUTLET).is_empty():
		for x in range(furnace.x + 2, OUTLET.x + 1):
			path.append(Vector2i(x, OUTLET.y))
	return path


func connect_furnace() -> Dictionary:
	var furnace := second_furnace()
	if furnace.is_empty() or not near_entity(furnace):
		return failure("请靠近北线精炼炉")
	var path := next_belt(furnace)
	if path.is_empty():
		return failure("两侧传送带已接通")
	return place_path(path, DIRS.find(Vector2i.RIGHT))
