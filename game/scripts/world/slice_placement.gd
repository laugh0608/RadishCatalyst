extends Node3D

const Line := preload("res://scripts/core/first_run_model.gd")
const Sightlines := preload("res://scripts/world/slice_sightlines.gd")
const ReturnPreview := preload("res://scripts/world/slice_return_preview.gd")
const GOOD := Color(0.23, 0.97, 0.68, 0.55)
const BAD := Color(1.0, 0.24, 0.19, 0.62)
const INCOMING := Color(0.32, 0.82, 1.0, 0.8)
const OUTGOING := Color(1.0, 0.78, 0.25, 0.8)
var model: Line
var cell := Line.DEFAULT_SITE
var status_label: Label3D
var preview: MeshInstance3D
var west: MeshInstance3D
var east: MeshInstance3D
var site_material: StandardMaterial3D
var display_font: Font
var active := false
var routing := false
var route: ReturnPreview
var furnace := Node3D.new()


func _init(factory: Line, typeface: Font, view: Sightlines) -> void:
	model = factory
	display_font = typeface
	route = ReturnPreview.new(factory, view)
	add_child(route)
	add_child(furnace)
	preview = _highlight(GOOD)
	site_material = preview.material_override
	west = _highlight(INCOMING)
	east = _highlight(OUTGOING)
	status_label = _label("")
	for port in [["进矿 →", -0.8], ["→ 出板", 2.8]]:
		var label := _label(port[0])
		label.position = Vector3(port[1], 0.9, 0.5)
	visible = false


func _highlight(color: Color) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = BoxMesh.new()
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.render_priority = -5
	material.albedo_color = color
	n.material_override = material
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	furnace.add_child(n)
	return n


func _label(text: String) -> Label3D:
	var label := Label3D.new()
	label.font = display_font
	label.font_size = 54
	label.outline_size = 12
	label.render_priority = 3
	label.outline_render_priority = 2
	label.no_depth_test = true
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.text = text
	furnace.add_child(label)
	return label


func begin(return_belt := false) -> void:
	active = true
	visible = true
	routing = return_belt
	furnace.visible = not routing
	if routing:
		route.begin()
		return
	cell = Line.DEFAULT_SITE
	refresh()


func cancel() -> void:
	active = false
	visible = false
	routing = false
	route.visible = false


func adjust(step: Vector2i) -> void:
	if routing:
		route.adjust(step)
	elif step.x != 0:
		cell.x = clampi(cell.x + step.x, Line.INLET.x, Line.OUTLET.x)
		refresh()


func point_at(camera: Camera3D, cursor: Vector2) -> void:
	if routing:
		route.point_at(camera, cursor)
		return
	var hit: Variant = Plane(Vector3.UP, 0).intersects_ray(camera.project_ray_origin(cursor), camera.project_ray_normal(cursor))
	if hit != null:
		cell = Vector2i(roundi(hit.x - 1.0), Line.INLET.y)
		refresh()


func refresh() -> void:
	if not active:
		return
	if routing:
		route.refresh()
		return
	var result := model.site_status(cell)
	furnace.position = Vector3(cell.x, 0, cell.y)
	preview.position = Vector3(1, 0.7, 1.5)
	preview.scale = Vector3(2, 1.4, 3)
	site_material.albedo_color = GOOD if result.ok else BAD
	status_label.text = "可建造  ·  2 × 3" if result.ok else "无法放置"
	status_label.position = Vector3(1, 1.45, 2.1)
	west.visible = Line.on_lane(cell)
	east.visible = west.visible
	if west.visible:
		var left := cell.x - Line.INLET.x
		var right := Line.OUTLET.x - cell.x - 1
		west.position = Vector3(-left * 0.5, 0.12, 0.5)
		east.position = Vector3(2 + right * 0.5, 0.12, 0.5)
		west.scale = Vector3(left, 0.18, 0.86)
		east.scale = Vector3(right, 0.18, 0.86)


func hint() -> String:
	if routing:
		return route.hint()
	var result := model.site_status(cell)
	if not result.ok:
		return result.reason
	return "西进东出   ·   耗精炼炉 1 台   ·   进矿带 %d 格，出料带 %d 格" % [cell.x - Line.INLET.x, Line.OUTLET.x - cell.x - 1]


func focus_points() -> PackedVector3Array:
	if routing:
		return route.focus_points()
	var points := PackedVector3Array()
	points.append(furnace.position + preview.position)
	if west.visible:
		for x in range(Line.INLET.x, Line.OUTLET.x + 1):
			points.append(Vector3(x + 0.5, 0.12, cell.y + 0.5))
		for x in [cell.x, cell.x + 1]:
			points.append(Vector3(x + 0.5, 0.12, cell.y + 2.5))
	return points
