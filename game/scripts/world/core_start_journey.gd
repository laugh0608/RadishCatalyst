extends "res://scripts/world/slice_journey.gd"

const Opening := preload("res://scripts/core/core_start_model.gd")
const Start := Opening.Start
const ScrapScene := preload("res://scenes/world/Salvage.tscn")
const ResinScene := preload("res://scenes/world/Resin.tscn")
var opening: Opening
var receipt_saved := false


func _init(factory: Opening) -> void:
	opening = factory
	receipt_saved = opening.line_complete()
	super(factory)


func _stage() -> Stage:
	if opening.collector_assembled():
		if not opening.grid_installed():
			return Stage.GRID
		var unit := opening.entity_at(Line.MINE)
		if unit.is_empty():
			return Stage.INSTALL
		if not unit.enabled:
			return Stage.MINE
		if opening.generated == 0:
			return Stage.EXTRACT
		# Once connected, a drained outlet is normal. Never require the
		# next mineral to accumulate in order to build or resume the line.
		if opening.entity_at(Line.FORK).is_empty():
			return Stage.FIRST_ORE
		if not opening.frame_assembled("refinery"):
			return _prepare(Stage.FURNACE_FRAME)
		if opening.entity_at(Line.PRIMARY).is_empty():
			return Stage.PRIMARY
		if opening.entity_at(Line.RETURN_HEAD).is_empty():
			return Stage.TRUNK
		if opening.connected_corner() == Vector2i.ZERO:
			if opening.kits.assembler > 0 and not opening.near_entity(opening.entity_at(Line.RETURN_HEAD)):
				return Stage.PRESS_SITE
			return Stage.RETURN
		if not opening.frame_assembled("assembler"):
			return _prepare(Stage.PRESS_FRAME)
		if opening.entity_at(Line.PRESS).is_empty():
			return Stage.PRESS_SITE
		return Stage.LINE_READY if opening.line_complete() else Stage.WAIT_PLATE
	if opening.core.repaired:
		return Stage.ONLINE if opening.bag.has(Start.SEAL) or opening.craft_limit() else Stage.GATHER
	if opening.bag.has(Start.SEAL):
		return Stage.REPAIR
	return Stage.CRAFT if opening.craft_limit() else Stage.GATHER


func _prepare(goal: Stage) -> Stage:
	return goal if opening.bag.has(Start.SEAL) or opening.craft_limit() else Stage.GATHER


func can_build() -> bool:
	return stage in [Stage.GRID, Stage.INSTALL, Stage.FIRST_ORE, Stage.PRIMARY, Stage.TRUNK, Stage.RETURN, Stage.PRESS_SITE] and in_range()


func next_site() -> String:
	var goal := ""
	var distance := INF
	for item in Start.COST:
		if opening.bag.get(item, 0) >= Start.COST[item]:
			continue
		var site := opening.nearest_site(item)
		if not site.is_empty():
			var d := _offset(site).length()
			if d < distance:
				distance = d
				goal = site
	return goal


func _offset(site: String) -> Vector2:
	return Start.center(site) - Vector2(opening.actor.x, opening.actor.z)


func target() -> Dictionary:
	match stage:
		Stage.REPAIR, Stage.GRID: return opening.core
		Stage.ONLINE, Stage.FURNACE_FRAME, Stage.PRESS_FRAME: return opening.core if opening.bag.has(Start.SEAL) else {}
		Stage.INSTALL: return Opening.MINE_SITE
		Stage.FIRST_ORE, Stage.PRIMARY, Stage.TRUNK, Stage.PRESS_SITE:
			return opening.group_site(opening.build_group())
		Stage.RETURN: return opening.entity_at(Line.RETURN_HEAD)
		Stage.WAIT_PLATE, Stage.LINE_READY: return opening.core
		Stage.MINE, Stage.EXTRACT: return opening.entity_at(Line.MINE)
	return {}


func objective() -> String:
	match stage:
		Stage.GATHER:
			var drop: Dictionary = Start.SITES[next_site()]
			var task := "修复基地核心"
			if opening.core.repaired:
				task = "装配" + str(opening.CATALOG[opening.next_frame()].name)
			return "%s    ·    靠近%s，按 F 采集" % [task, Start.NAMES[drop.item]]
		Stage.CRAFT: return "修复基地核心    ·    按 I 合成密封件"
		Stage.REPAIR: return "密封件已备好    ·    回到核心旁按 F 维修"
		Stage.ONLINE:
			if not opening.bag.has(Start.SEAL):
				return "装配采集器    ·    按 I 再合成 1 个密封件"
			return "核心已供电    ·    在核心旁按 F 装配采集器"
		Stage.GRID: return "采集器已装配    ·    在核心旁按 B 预览配电线路"
		Stage.INSTALL: return "前往西北铁矿    ·    在矿床旁按 B 安装采集器"
		Stage.MINE: return "采集器已就位    ·    靠近按 F 启动"
		Stage.EXTRACT: return "采集器已启动    ·    观察东侧出矿口"
		Stage.FIRST_ORE: return "首份铁矿已产出    ·    到分流处按 B 铺设矿带"
		Stage.FURNACE_FRAME, Stage.PRESS_FRAME:
			var machine := "主炉" if stage == Stage.FURNACE_FRAME else "组装机"
			if not opening.bag.has(Start.SEAL):
				return "装配%s    ·    按 I 合成密封件" % machine
			return "密封件已备好    ·    回到核心按 F 装配%s" % machine
		Stage.PRIMARY: return "沿矿带到主炉机位    ·    按 B 安装精炼炉"
		Stage.TRUNK: return "在主炉旁按 B    ·    将出板干线铺到核心北侧"
		Stage.RETURN: return "到核心北侧带尾按 B    ·    选择回库入口与拐点"
		Stage.PRESS_SITE: return "前往核心西侧    ·    按 B 安装组装机与连接带"
		Stage.WAIT_PLATE: return "回程已接通    ·    可回核心按 F 送载体"
		Stage.LINE_READY:
			return "自产板已回库    ·    回核心按 F 送载体" + ("    ·    本段已保存" if receipt_saved else "")
	return ""


func in_range() -> bool:
	if stage == Stage.GATHER:
		return _offset(next_site()).length() <= 2.0
	return super.in_range()


func direction() -> String:
	match stage:
		Stage.GATHER:
			return compass(_offset(next_site())) if not in_range() else "F  采集到背包"
		Stage.CRAFT: return "铁质残片 ×2  +  树脂 ×1"
		Stage.ONLINE:
			if not opening.bag.has(Start.SEAL):
				return "铁质残片 ×2  +  树脂 ×1    ·    随身合成"
		Stage.GRID:
			if in_range():
				return "确认配电后前往西北铁矿" if opening.kits.refinery else "可先按 F 备主炉，也可出矿后回核心装配"
		Stage.INSTALL:
			if in_range():
				return "站在矿床外，留出 2 × 2 机位"
		Stage.EXTRACT:
			return opening.feedback(opening.entity_at(Line.MINE)).label
		Stage.FIRST_ORE:
			return "东侧出矿 ×%d  ·  尚未接带，矿石暂存    %s" % [opening.outlet_ore(), _bearing()]
		Stage.FURNACE_FRAME, Stage.PRESS_FRAME:
			if not opening.bag.has(Start.SEAL):
				return "背包材料足够    ·    2 份残片 + 1 份树脂"
		Stage.TRUNK:
			if in_range():
				return "主炉每批用 2 份铁矿，产 1 块金属板"
		Stage.RETURN:
			if in_range():
				return "三个黄色入口任选其一"
			if not opening.frame_assembled("assembler") and not opening.bag.has(Start.SEAL) and not opening.craft_limit():
				return "沿途采集%s，备组装机密封件    ·    " % Start.NAMES[Start.SITES[next_site()].item] + _bearing()
			return _bearing()
		Stage.WAIT_PLATE:
			return _delivery() if in_range() else _bearing()
		Stage.LINE_READY:
			return "核心实收 %d 块    ·    组装机已就位" % opening.core.items.metal_plate if in_range() else _bearing()
	return _bearing()


func _delivery() -> String:
	var furnace := opening.entity_at(Line.PRIMARY)
	if opening.completed > 0:
		return "金属板在途    ·    沿回程带进入核心仓库"
	if furnace.processing:
		return "主炉正在精炼    ·    约 %d 秒出板" % ceili(opening.recipes.direct_refining.seconds - furnace.progress)
	return "铁矿正沿矿带送往主炉    ·    炉内 %d / 2" % furnace.input.get("iron_ore", 0)


func action() -> String:
	if can_build() and stage not in [Stage.GRID, Stage.INSTALL]:
		return "B  预览回程带" if stage == Stage.RETURN else "B  预览施工"
	var site := opening.nearest_site("", 2.0)
	if not site.is_empty():
		var drop: Dictionary = Start.SITES[site]
		return "F  采集%s ×%d" % [Start.NAMES[drop.item], drop.amount]
	if opening.near_entity(opening.core):
		if stage in [Stage.WAIT_PLATE, Stage.LINE_READY]:
			return "F  查看载体输送    ·    F5  保存进度" if not receipt_saved else "F  查看载体输送"
		if stage == Stage.GRID:
			return "B  配电预览    ·    F  查看核心"
		if not opening.next_frame().is_empty():
			return "F  核心装配    ·    I  随身合成"
		return "F  查看基地核心" if opening.core.repaired else "F  打开核心维修"
	if stage == Stage.INSTALL and in_range():
		return "B  预览采集器"
	if opening.near_entity(opening.entity_at(Line.MINE)):
		return "F  启动采集器" if stage == Stage.MINE else "F  查看出口"
	return ""


func inventory_text() -> String:
	var text := "随身背包\n铁质残片  %d\n树脂  %d\n密封件  %d" % [
		opening.bag.get(Start.SCRAP, 0), opening.bag.get(Start.RESIN, 0), opening.bag.get(Start.SEAL, 0)]
	if opening.collector_assembled():
		text += "\n构件栏  采集器 ×1" if opening.entity_at(Line.MINE).is_empty() else "\n采集器  已安装"
	if opening.kits.refinery > 0:
		text += "\n待放置  主炉 ×1"
	if opening.kits.assembler > 0:
		text += "\n待放置  组装机 ×1"
	if not opening.entity_at(Line.PRIMARY).is_empty():
		text += "\n核心收板  %d" % opening.core.items.get("metal_plate", 0)
	return text


func power_text() -> String:
	var text: String = "基地核心\n" + opening.feedback(opening.core).label
	if opening.grid_installed():
		text += "\n配电节点  %d / %d" % [Line.JUNCTIONS.size(), Line.JUNCTIONS.size()]
	var unit := opening.entity_at(Line.MINE)
	if not unit.is_empty():
		var load_kw: float = opening.power_state().devices[unit.id].supplied_kw
		text += "\n采集器  %.0f kW\n出口铁矿  %d / %d" % [load_kw, opening.outlet_ore(), opening.COLLECTOR_CAPACITY]
	if not opening.entity_at(Line.PRIMARY).is_empty():
		text += "\n主炉产板  %d" % opening.completed
	return text


func build_sites(parent: Node3D, font: Font) -> void:
	for site in Start.SITES:
		if site in opening.collected:
			continue
		var drop: Dictionary = Start.SITES[site]
		var scene := ScrapScene if drop.item == Start.SCRAP else ResinScene
		var node := scene.instantiate() as Node3D
		node.name = site
		var point := Start.center(site)
		node.position = Vector3(point.x, 0, point.y)
		var label := Label3D.new()
		label.font = font
		label.text = "%s ×%d" % [Start.NAMES[drop.item], drop.amount]
		label.font_size = 42
		label.outline_size = 10
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.position.y = 1.32
		label.modulate = Color("dcf3ff") if drop.item == Start.SCRAP else Color("ffe1a0")
		node.add_child(label)
		parent.add_child(node)


func site_marker(marker: MeshInstance3D, elapsed: float) -> void:
	marker.visible = not in_range()
	if marker.visible:
		var point := Start.center(next_site())
		marker.position = Vector3(point.x, 2.33 + sin(elapsed * 3.0) * 0.13, point.y)
