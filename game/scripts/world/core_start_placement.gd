extends "res://scripts/world/slice_placement.gd"

## Both operations are fixed footprints. A preview never creates entities,
## changes the automatic grid or transfers ownership of the frame.
const Opening := preload("res://scripts/core/core_start_model.gd")
const Grid := Opening.Grid
const RANGE_COLOR := Color("5bd8fc")
var opening: Opening
var overview := false
var network := Node3D.new()
var mine := Node3D.new()
var _anchors := PackedVector3Array()


func _init(factory: Opening, typeface: Font, view: Sightlines) -> void:
	super(factory, typeface, view)
	opening = factory
	add_child(network)
	add_child(mine)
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


func begin(_return_belt := false) -> void:
	overview = not opening.grid_installed()
	active = true
	visible = true
	network.visible = overview
	mine.visible = not overview
	preview.visible = not overview
	ports[1].visible = not overview
	# Keep the distant name beside the deposit and the close-up label
	# above the engineer, even when standing in the footprint.
	status_label.position = preview.position + (Vector3(-6.8, 0.5, -0.5) if overview else Vector3.UP * 2.7)
	status_label.font_size = 112 if overview else 54
	status_label.pixel_size = 0.011 if overview else 0.005
	refresh()


func refresh() -> void:
	if not active:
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


func hint() -> String:
	if not _status.ok:
		return _status.reason
	var radius := Line.DiscoveryRules.CONSUMER_RANGE
	if overview:
		return "配电节点 ×%d    ·    蓝圈内可接电，覆盖半径 %.0f 格" % [Line.JUNCTIONS.size(), radius]
	return "采集器 ×1    ·    出口朝东    ·    距配电节点 %.1f / %.0f 格" % [_status.distance, radius]


func click_hint() -> String:
	return ("左键点节点或核心" if overview else "左键点 2 × 2 机位") + " / Enter 确认"


func point_at(camera: Camera3D, cursor: Vector2) -> bool:
	var hit: Variant = Plane(Vector3.UP, 0).intersects_ray(camera.project_ray_origin(cursor), camera.project_ray_normal(cursor))
	if hit == null:
		return false
	var point := Vector2i(floori(hit.x), floori(hit.z))
	if overview:
		return point in Line.JUNCTIONS or opening.entity_at(point).get("type") == Line.Integrated.CORE
	return Rect2i(Line.MINE, Vector2i(2, 2)).has_point(point)


func adjust(_step: Vector2i) -> void:
	# Both positions and the east-facing outlet are reserved by the starter layout.
	pass


func commit() -> Dictionary:
	return opening.install_grid() if overview else opening.install_collector()


func focus_points() -> PackedVector3Array:
	return _anchors if overview else PackedVector3Array([preview.position, ports[1].position])
