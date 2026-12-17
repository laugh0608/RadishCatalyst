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
	if opening.core.repaired:
		return Stage.ONLINE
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
	return opening.core if stage == Stage.REPAIR else {}


func objective() -> String:
	match stage:
		Stage.GATHER:
			var drop: Dictionary = Start.SITES[next_site()]
			return "修复基地核心    ·    靠近%s，按 F 采集" % Start.NAMES[drop.item]
		Stage.CRAFT: return "修复基地核心    ·    按 I 合成密封件"
		Stage.REPAIR: return "密封件已备好    ·    回到核心旁按 F 维修"
		Stage.ONLINE: return "核心已恢复供电    ·    F5 保存进度"
	return ""


func in_range() -> bool:
	if stage == Stage.GATHER:
		return _offset(next_site()).length() <= 2.0
	return opening.near_entity(opening.core)


func direction() -> String:
	match stage:
		Stage.GATHER:
			return compass(_offset(next_site())) if not in_range() else "F  采集到背包"
		Stage.CRAFT: return "铁质残片 ×2  +  树脂 ×1"
		Stage.REPAIR: return _bearing()
		Stage.ONLINE: return "精密装配已恢复    ·    仓库收到 2 份多孔载体"
	return ""


func action() -> String:
	var site := opening.nearest_site("", 2.0)
	if not site.is_empty():
		var drop: Dictionary = Start.SITES[site]
		return "F  采集%s ×%d" % [Start.NAMES[drop.item], drop.amount]
	if opening.near_entity(opening.core):
		return "F  查看基地核心" if opening.core.repaired else "F  打开核心维修"
	return ""


func inventory_text() -> String:
	return "随身背包\n铁质残片  %d\n树脂  %d\n密封件  %d" % [
		opening.bag.get(Start.SCRAP, 0), opening.bag.get(Start.RESIN, 0), opening.bag.get(Start.SEAL, 0)]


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
