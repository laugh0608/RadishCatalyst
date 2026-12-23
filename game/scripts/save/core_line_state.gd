extends RefCounted

## Before the first carrier leaves the core, each placed segment is either
## complete or absent. Infer the build from its footprint, not a quest flag.
const Opening := preload("res://scripts/core/core_start_model.gd")
const Line := preload("res://scripts/core/first_run_model.gd")


static func validate(m: Opening) -> Dictionary:
	var expected := Line.Integrated.SUPPLY.duplicate()
	expected[m.Energy.GENERATOR] = 1
	for type in Opening.Start.FRAMES:
		expected[type] -= 1
		if m.frame_assembled(type):
			if not m.core.repaired:
				return m.failure("未修复的核心不能装配机架")
			expected[type] += 1
	var mine := m.entity_at(Line.MINE)
	if m.entities.size() > 1:
		if not m.collector_assembled() or m.entities.size() < 1 + Line.JUNCTIONS.size():
			return m.failure("配电前必须装好采集器")
		for i in Line.JUNCTIONS.size():
			var node := m.entities[i + 1]
			if node.size() != 5 or not _matches(node, "power_junction", Line.JUNCTIONS[i], 0):
				return m.failure("配电线路不完整")
			expected.power_junction -= 1
	if not mine.is_empty():
		if mine.id != 2 + Line.JUNCTIONS.size() or not _collector(m, mine):
			return m.failure("采集器或铁矿产量无效")
		expected.collector -= 1
	elif m.generated != 0:
		return m.failure("没有采集器却有矿石产量")
	if m.frame_assembled("refinery") and not m.collector_assembled():
		return m.failure("主炉机架早于采集器装配")
	var count := 1 + (Line.JUNCTIONS.size() if m.grid_installed() else 0) + int(not mine.is_empty())
	var has_ore := not m.entity_at(Line.FORK).is_empty()
	var primary := m.entity_at(Line.PRIMARY)
	var trunk := not m.entity_at(Line.RETURN_HEAD).is_empty()
	var press := m.entity_at(Line.PRESS)
	if has_ore and (mine.is_empty() or m.generated < 1):
		return m.failure("矿带安装前没有实产铁矿")
	if (not primary.is_empty() and not has_ore) or (primary.is_empty() and (trunk or m.frame_assembled("assembler"))):
		return m.failure("主炉施工顺序不符")
	if not press.is_empty() and not trunk:
		return m.failure("组装机缺少主炉干线")
	var groups := {"ore_line": has_ore, "refinery": not primary.is_empty(), "trunk": trunk, "assembler": not press.is_empty()}
	for group in groups:
		if not groups[group]:
			continue
		for spec in m.group_plan(group):
			var e := m.entity_at(spec.cell)
			if not _matches(e, spec.type, spec.cell, spec.dir):
				return m.failure("施工段残缺或带向不符")
			if e.type in ["splitter", "belt"]:
				var item := "iron_ore" if group == "ore_line" else ("metal_plate" if group == "trunk" else "")
				if not _transport(m, e, item):
					return m.failure("带上货物、批次或朝向无效")
			count += 1
			expected[e.type] -= 1
	if has_ore:
		var gen := m.entity_at(Line.GENERATOR)
		if gen.enabled or gen.burn_remaining_ticks != 0 or gen.fuel != {m.Energy.CELL: Line.CELL_COUNT}:
			return m.failure("北线预留电芯不符")
		if not m.entity_at(Line.TERMINAL).items.is_empty():
			return m.failure("北仓提前收货")
	var corner := m.connected_corner()
	var plates: int = m.core.items.get("metal_plate", 0)
	if corner != Vector2i.ZERO:
		if not trunk:
			return m.failure("主炉回程缺少干线")
		var path := Line.return_path(corner)
		var dock := m.belt_dock_status(path, Vector2i(corner.x, Line.Integrated.CORE_CELL.y))
		if not dock.ok or m.core.input_cursors != ({"metal_plate": dock.input.index + 1} if plates else {}):
			return m.failure("回程入口与实收不符")
		for cell in path:
			if not _transport(m, m.entity_at(cell), "metal_plate"):
				return m.failure("主炉回程在途无效")
		count += path.size()
		expected.belt -= path.size()
	elif plates or not m.core.input_cursors.is_empty():
		return m.failure("回程未接通却已入库")
	if count != m.entities.size() or m.kits != expected:
		return m.failure("起步构件与已安装设备不符")
	if not _production(m, primary, press, corner, plates):
		return m.failure("主炉在制、在途或成品批次不符")
	return m.success()


static func _matches(e: Dictionary, type: String, cell: Vector2i, dir: int) -> bool:
	return e.get("type") == type and e.x == cell.x and e.z == cell.y and e.dir == dir


static func _ticks(seconds: float) -> bool:
	var ticks := seconds / Line.STEP
	return absf(ticks - roundf(ticks)) < 1e-8


static func _collector(m: Opening, unit: Dictionary) -> bool:
	if not _matches(unit, "collector", Line.MINE, 0) or unit.size() != 10 or unit.mineral != "iron_ore":
		return false
	var ore := m.outlet_ore()
	if ore > m.COLLECTOR_CAPACITY or unit.buffer != ({"iron_ore": ore} if ore else {}):
		return false
	if ore == m.COLLECTOR_CAPACITY and unit.progress != 0:
		return false
	var cycle := m.collector_cycle(unit)
	if not _ticks(unit.progress) or roundi(unit.progress / m.STEP) >= roundi(cycle / m.STEP):
		return false
	return m.generated * cycle + unit.progress <= m.time + 1e-8


static func _transport(m: Opening, e: Dictionary, item: String) -> bool:
	if not _ticks(e.progress) or not e.entry in Line.DIRS:
		return false
	if e.type == "belt" and e.cursor != 0:
		var source := m.entity_at(Vector2i(e.x, e.z) + e.entry)
		if source.get("id") != e.cursor or m.DIRS.find(e.entry) not in m.input_sides[e.id]:
			return false
	if e.cargo.is_empty():
		return e.batch == 0 and e.progress == 0
	if e.type == "belt" and e.cursor == 0:
		return false
	if e.type == "splitter" and e.entry != -m.DIRS[e.dir]:
		return false
	return e.cargo == item and (e.batch > 0 if item == "metal_plate" else e.batch == 0)


## With the carrier gate still closed there is one productive machine.
## Every unreceived plate has one live batch, in FIFO order from core to furnace.
static func _production(m: Opening, furnace: Dictionary, press: Dictionary, corner: Vector2i, received: int) -> bool:
	if not press.is_empty():
		if not press.enabled or press.recipe_id != "construction_assembly" or press.processing or press.progress or press.active_batch or press.output_batch:
			return false
		if not press.invested.is_empty() or not press.input.is_empty() or not press.output.is_empty():
			return false
	if furnace.is_empty():
		return m.completed == 0 and m.next_batch == 1 and m.batch_recipes.is_empty()
	var recipe: Dictionary = m.recipes.direct_refining
	if not furnace.enabled or furnace.recipe_id != "direct_refining":
		return false
	if not _ticks(furnace.progress) or roundi(furnace.progress / m.STEP) >= roundi(recipe.seconds / m.STEP):
		return false
	if m.completed * recipe.seconds + furnace.progress > m.time + 1e-8:
		return false
	var waiting: int = furnace.input.get("iron_ore", 0)
	if waiting > m.input_batches * recipe.input.iron_ore or furnace.input != ({"iron_ore": waiting} if waiting else {}):
		return false
	var live := {}
	var batch := received
	var path: Array[Vector2i] = []
	if not m.entity_at(Line.RETURN_HEAD).is_empty():
		path = Line.main_output()
	if corner != Vector2i.ZERO:
		path.append_array(Line.return_path(corner))
	path.reverse()
	for cell in path:
		var belt := m.entity_at(cell)
		if belt.cargo.is_empty():
			continue
		batch += 1
		if batch != belt.batch:
			return false
		live[str(batch)] = furnace.recipe_id
	if not furnace.output.is_empty():
		batch += 1
		if furnace.output != recipe.output or furnace.output_batch != batch or furnace.processing:
			return false
		live[str(batch)] = furnace.recipe_id
	elif furnace.output_batch != 0:
		return false
	if batch != m.completed:
		return false
	if furnace.processing:
		batch += 1
		if furnace.active_batch != batch or furnace.invested != recipe.input or furnace.progress <= 0:
			return false
		live[str(batch)] = furnace.recipe_id
	elif furnace.progress != 0 or furnace.active_batch != 0 or not furnace.invested.is_empty():
		return false
	return m.next_batch == batch + 1 and m.batch_recipes == live
