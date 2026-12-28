extends "res://scripts/world/factory_placement.gd"

## Fixed groups use the same plan as construction. The adjustable final
## stretch uses the existing return preview, including its inlet checks.
const Opening := preload("res://scripts/core/core_start_model.gd")
const Grid := Opening.Grid
const RANGE_COLOR := Color("5bd8fc")
var opening: Opening
var overview := false
var network := Node3D.new()
var mine := Node3D.new()
var _anchors := PackedVector3Array()
var _view: Sightlines
var _group := ""
var _works := Node3D.new()
var _cells: Dictionary[Vector2i, MeshInstance3D] = {}
var _focus := PackedVector3Array()
var _bounds := PackedVector3Array()
var _belts := 0
var _blocked: MeshInstance3D
var _arrow := Sightlines.indicator_material(Color("ebfff8"))
var _belt := Sightlines.indicator_material(Color("147568"))
var _turn := Sightlines.indicator_material(Color("edb950"))
var _machine := Sightlines.indicator_material(Color("154753"))
var _conflict := Sightlines.indicator_material(BAD)
var _normal: Material


func _init(factory: Opening, typeface: Font, view: Sightlines) -> void:
	super(factory, typeface, view)
	opening = factory
	_view = view
	add_child(network)
	add_child(mine)
	add_child(_works)
	_show_ports(false)
	west.material_override = Sightlines.indicator_material(BAD)
	west.scale = Vector3(0.96, 0.10, 0.96)
	preview.position = Vector3(Line.MINE.x + 1, 0.08, Line.MINE.y + 1)
	preview.scale = Vector3(2, 0.14, 2)
	var outlet := Vector3(Opening.OUTLET_CELL.x + 0.5, 0.19, Opening.OUTLET_CELL.y + 0.5)
	view.direction_mark(mine, outlet, Vector2i.RIGHT, Sightlines.indicator_material(OUTGOING))
	ports[1].text = "出矿 →"
	ports[1].position = outlet + Vector3(0.55, 0.69, 0)
	ports[1].font_size = 54
	_build_network()


func _build_network() -> void:
	var nodes := [opening.core]
	for point in Line.JUNCTIONS:
		var node := {"type": "power_junction", "x": point.x, "z": point.y}
		var center := Grid.center(node)
		var anchor := Vector3(center.x, 0.1, center.y)
		_anchors.append(anchor)
		var pad := _highlight(GOOD)
		pad.reparent(network, false)
		pad.position = anchor
		pad.scale = Vector3(1, 0.16, 1)
		_ring(network, anchor)
		for other in nodes:
			if Grid.reachability(other, node, opening.discovery.passages, opening.map_id).ok:
				var start := Grid.center(other)
				_link(network, Vector3(start.x, 0.1, start.y), anchor)
		nodes.append(node)
	# Show local coverage only. A line through the east port looks like
	# a conveyor carrying ore from the collector to the junction.
	_ring(mine, _anchors[0])


func _ring(parent: Node3D, center: Vector3) -> void:
	var radius := Line.DiscoveryRules.CONSUMER_RANGE
	var ring := MeshInstance3D.new()
	var mesh := TorusMesh.new()
	mesh.outer_radius = radius + 0.04
	mesh.inner_radius = radius - 0.04
	ring.mesh = mesh
	ring.position = center
	ring.material_override = Sightlines.indicator_material(RANGE_COLOR)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(ring)


func _link(parent: Node3D, start: Vector3, end: Vector3) -> void:
	var bar := _highlight(Color("55ffc9"))
	bar.reparent(parent, false)
	bar.position = (start + end) / 2
	bar.scale = Vector3(0.16, 0.04, start.distance_to(end))
	bar.rotation.y = atan2(end.x - start.x, end.z - start.z)


func begin(return_belt := false) -> void:
	_group = "" if return_belt else opening.build_group()
	overview = not return_belt and _group.is_empty() and not opening.grid_installed()
	network.visible = overview
	_works.visible = not _group.is_empty()
	furnace.visible = not return_belt and not _works.visible
	mine.visible = furnace.visible and not overview
	if return_belt:
		super.begin(true)
		return
	active = true
	visible = true
	if _works.visible:
		_draw_group()
		refresh()
		return
	preview.visible = not overview
	ports[1].visible = not overview
	# Keep the distant name beside the deposit and the close-up label
	# above the engineer, even when standing in the footprint.
	status_label.position = preview.position + (Vector3(-6.8, 0.5, -0.5) if overview else Vector3.UP * 2.7)
	status_label.font_size = 112 if overview else 54
	status_label.pixel_size = 0.011 if overview else 0.005
	refresh()


func cancel() -> void:
	super.cancel()
	if not _group.is_empty():
		_group = ""
		_cells.clear()
		_focus.clear()
		_bounds.clear()
		_blocked = null
		_normal = null
		_belts = 0
		for node in _works.get_children():
			node.queue_free()


func _caption(text: String, anchor: Vector3) -> void:
	var caption := _label(text)
	caption.reparent(_works, false)
	caption.position = anchor
	caption.pixel_size = 0.011 if _group in ["ore_line", "trunk"] else 0.006
	_bounds.append(anchor)


func _draw_group() -> void:
	for spec in opening.group_plan(_group):
		var origin: Vector2i = spec.cell
		var shape: Dictionary = Line.CATALOG[spec.type]
		var pad := _highlight(GOOD)
		pad.reparent(_works, false)
		pad.position = Vector3(origin.x + shape.w * 0.5, 0.075, origin.y + shape.d * 0.5)
		pad.scale = Vector3(shape.w - 0.06, 0.15, shape.d - 0.06)
		for x in range(origin.x, origin.x + shape.w):
			for z in range(origin.y, origin.y + shape.d):
				_cells[Vector2i(x, z)] = pad
				_focus.append(Vector3(x + 0.5, 0.17, z + 0.5))
		var center := pad.position + Vector3.UP * 0.09
		match spec.type:
			"belt":
				_belts += 1
				pad.material_override = _belt
				_view.direction_mark(_works, center, Line.DIRS[spec.dir], _arrow)
			"splitter":
				pad.material_override = _turn
				_caption("↖ 分流器", center + Vector3(2.35, 0.5, 1.75))
			"storage":
				_caption("北仓", center + Vector3.UP * 0.8)
			"cell_generator":
				_caption("发电机 · 停机", center + Vector3.UP * 0.8)
			"refinery", "assembler":
				pad.material_override = _machine
				var name_text := "主炉" if spec.type == "refinery" else "组装机"
				_caption("%s  %d × %d" % [name_text, shape.w, shape.d], center + Vector3(0, 0.4, 0.48))
				_machine_ports(spec.type, origin)
	if _group == "ore_line":
		_caption("北线预留", Vector3(Line.DEFAULT_SITE.x + 1, 0.4, Line.INLET.y + 0.5))
		_caption("主炉机位", Vector3(Line.PRIMARY.x + 1.75, 0.4, Line.PRIMARY.y + 0.5))
		_bounds.append(Vector3(Line.MINE.x, 0, Line.MINE.y))
	elif _group == "trunk":
		_caption("主炉出板 →", Vector3(Line.PRIMARY.x + 8, 1.5, Line.PRIMARY.y + 0.5))
		_caption("带尾", Vector3(Line.RETURN_HEAD.x + 2.1, 0.6, Line.RETURN_HEAD.y + 0.5))
		_bounds.append(Vector3(Line.PRIMARY.x, 0, Line.PRIMARY.y))
	_bounds.append_array(_focus)


func _machine_ports(type: String, origin: Vector2i) -> void:
	# Only the primary input and output connect to these starter belts.
	var machine := {"type": type, "x": origin.x, "z": origin.y}
	for role in ["input", "output"]:
		var port: Dictionary = Line.Logistics.ports(opening, machine, role)[0]
		var incoming: bool = role == "input"
		var color := Graybox.IN_COLOR if incoming else Graybox.OUT_COLOR
		var normal := Vector2i(port.dx, port.dz)
		_view.direction_mark(_works, Vector3(port.x + 0.5, 0.17, port.z + 0.5),
			-normal if incoming else normal, Sightlines.indicator_material(color))


func _refresh_group() -> void:
	_status = opening.group_offer(_group)
	var blocked: MeshInstance3D
	if not _status.ok and _status.has("conflict"):
		blocked = _cells.get(_status.conflict)
	if _blocked == blocked:
		return
	if _blocked != null:
		_blocked.material_override = _normal
	_blocked = blocked
	if _blocked != null:
		_normal = _blocked.material_override
		_blocked.material_override = _conflict


func refresh() -> void:
	if not active:
		return
	if routing:
		super.refresh()
		return
	if not _group.is_empty():
		_refresh_group()
		return
	_status = opening.grid_offer() if overview else opening.mine_offer()
	site_material.albedo_color = GOOD if _status.ok else BAD
	status_label.text = "西北铁矿 →" if overview else ("采集器 2 × 2" if _status.ok else "机位受阻")
	west.visible = not _status.ok
	if west.visible:
		var conflict: Vector2i = _status.get("conflict", Vector2i(
			clampi(floori(opening.actor.x), Line.MINE.x, Line.MINE.x + 1),
			clampi(floori(opening.actor.z), Line.MINE.y, Line.MINE.y + 1)))
		west.position = Vector3(conflict.x + 0.5, 0.22, conflict.y + 0.5)


func title() -> String:
	if routing:
		return "回程接带    ·    ← → 选入口，↑ ↓ 选拐点"
	match _group:
		"ore_line": return "西北铁矿 → 主炉    ·    预留北线"
		"refinery": return "主炉机位    ·    西侧进矿，东侧出板"
		"trunk": return "主炉 → 核心北侧    ·    出板干线"
		"assembler": return "组装机    ·    预留载体带与回库带"
	return "核心 → 西北铁矿    ·    整段配电" if overview else "西北铁矿    ·    采集器机位"


func hint() -> String:
	if routing:
		return super.hint()
	if not _status.ok:
		return _status.reason
	match _group:
		"ore_line": return "传送带 ×%d    ·    分流器、北仓、停机发电机各 1 台" % _belts
		"refinery":
			var recipe: Dictionary = opening.recipes.direct_refining
			return "精炼炉 ×1    ·    每批 %d 份铁矿 → %d 块金属板" % [recipe.input.iron_ore, recipe.output.metal_plate]
		"trunk": return "传送带 ×%d    ·    到带尾再选回库入口" % _belts
		"assembler": return "组装机 ×1    ·    传送带 ×%d    ·    暂不送出载体" % _belts
	var radius := Line.DiscoveryRules.CONSUMER_RANGE
	if overview:
		return "配电节点 ×%d    ·    蓝圈内可接电，覆盖半径 %.0f 格" % [Line.JUNCTIONS.size(), radius]
	return "采集器 ×1    ·    出口朝东    ·    距配电节点 %.1f / %.0f 格" % [_status.distance, radius]


func click_hint() -> String:
	if routing:
		return "左键 / Enter 铺设"
	if not _group.is_empty():
		return "左键点高亮区 / Enter 确认"
	return ("左键点节点或核心" if overview else "左键点 2 × 2 机位") + " / Enter 确认"


func point_at(camera: Camera3D, cursor: Vector2) -> bool:
	if routing:
		return super.point_at(camera, cursor)
	var surface := 0.0 if _group.is_empty() else Sightlines.BELT_HEIGHT
	var hit: Variant = Plane(Vector3.UP, surface).intersects_ray(camera.project_ray_origin(cursor), camera.project_ray_normal(cursor))
	if hit == null:
		return false
	var point := Vector2i(floori(hit.x), floori(hit.z))
	if not _group.is_empty():
		return _cells.has(point)
	if overview:
		return point in Line.JUNCTIONS or opening.entity_at(point).get("type") == Line.Integrated.CORE
	return Rect2i(Line.MINE, Vector2i(2, 2)).has_point(point)


func adjust(step: Vector2i) -> void:
	if routing:
		super.adjust(step)


func commit() -> Dictionary:
	if routing:
		return super.commit()
	if not _group.is_empty():
		return opening.install_group(_group)
	return opening.install_grid() if overview else opening.install_collector()


func focus_points() -> PackedVector3Array:
	if routing:
		return super.focus_points()
	if not _group.is_empty():
		return _focus
	return _anchors if overview else PackedVector3Array([preview.position, ports[1].position])


func construction_frame() -> AABB:
	var frame: AABB
	if not _bounds.is_empty():
		frame = AABB(_bounds[0], Vector3.ZERO)
		for point in _bounds:
			frame = frame.expand(point)
	return frame
