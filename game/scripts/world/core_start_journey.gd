extends "res://scripts/world/slice_journey.gd"

const Opening := preload("res://scripts/core/core_start_model.gd")
const Start := Opening.Start
const ScrapScene := preload("res://scenes/world/Salvage.tscn")
const ResinScene := preload("res://scenes/world/Resin.tscn")
var opening: Opening


func _init(factory: Opening) -> void:
	opening = factory
	super(factory)


func _stage() -> Stage:
	if opening.collector_assembled():
		if not opening.grid_installed():
			return Stage.GRID
		var unit := opening.entity_at(Line.MINE)
		if unit.is_empty():
			return Stage.INSTALL
		if opening.outlet_ore() > 0:
			return Stage.FIRST_ORE
		return Stage.EXTRACT if unit.enabled else Stage.MINE
	if opening.core.repaired:
		return Stage.ONLINE if opening.bag.has(Start.SEAL) or opening.craft_limit() else Stage.GATHER
	if opening.bag.has(Start.SEAL):
		return Stage.REPAIR
	return Stage.CRAFT if opening.craft_limit() else Stage.GATHER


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
		Stage.ONLINE: return opening.core if opening.bag.has(Start.SEAL) else {}
		Stage.INSTALL: return Opening.MINE_SITE
		Stage.MINE, Stage.EXTRACT: return opening.entity_at(Line.MINE)
	return {}


func objective() -> String:
	match stage:
		Stage.GATHER:
			var drop: Dictionary = Start.SITES[next_site()]
			var task := "装配采集器" if opening.core.repaired else "修复基地核心"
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
		Stage.FIRST_ORE: return "首份铁矿已产出    ·    按 F5 保存进度"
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
				return "接通 %d 个配电节点，将电力送到西北铁矿" % Line.JUNCTIONS.size()
		Stage.INSTALL:
			if in_range():
				return "站在矿床外，留出 2 × 2 机位"
		Stage.EXTRACT:
			return opening.feedback(opening.entity_at(Line.MINE)).label
		Stage.FIRST_ORE:
			return "东侧出口  铁矿 ×%d    ·    尚未接带，矿石暂存于出口" % opening.outlet_ore()
	return _bearing()


func action() -> String:
	var site := opening.nearest_site("", 2.0)
	if not site.is_empty():
		var drop: Dictionary = Start.SITES[site]
		return "F  采集%s ×%d" % [Start.NAMES[drop.item], drop.amount]
	if opening.near_entity(opening.core):
		if stage == Stage.GRID:
			return "B  配电预览    ·    F  查看核心"
		if opening.core.repaired and not opening.collector_assembled():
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
	return text


func power_text() -> String:
	var text: String = "基地核心\n" + opening.feedback(opening.core).label
	if opening.grid_installed():
		text += "\n配电节点  %d / %d" % [Line.JUNCTIONS.size(), Line.JUNCTIONS.size()]
	var unit := opening.entity_at(Line.MINE)
	if not unit.is_empty():
		var load_kw: float = opening.power_state().devices[unit.id].supplied_kw
		text += "\n采集器  %.0f kW\n出口铁矿  %d / %d" % [load_kw, opening.outlet_ore(), opening.COLLECTOR_CAPACITY]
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
