extends Node3D

const Line := preload("res://scripts/core/first_run_model.gd")
const Sightlines := preload("res://scripts/world/slice_sightlines.gd")
const ReturnPreview := preload("res://scripts/world/slice_return_preview.gd")
const Chemistry := preload("res://scripts/world/slice_catalyst_journey.gd")
const Step := Chemistry.Step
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
var ports: Array[Label3D] = []
var chemistry: Chemistry
var _device: String
var _status: Dictionary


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
		ports.append(label)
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


func begin_chemistry(goal: Chemistry) -> void:
	chemistry = goal
	active = true
	visible = true
	furnace.visible = not claiming()
	var target := goal.target()
	_device = target.type
	cell = Vector2i(target.x, target.z)
	refresh()


func claiming() -> bool:
	return chemistry != null and chemistry.step == Step.OFFER


func commit() -> Dictionary:
	if routing:
		return model.connect_return(route.corner)
	if claiming():
		return chemistry.line.claim()
	if chemistry != null:
		return chemistry.line.build(_device, cell)
	return model.build_furnace(cell)


func cancel() -> void:
	active = false
	visible = false
	routing = false
	route.visible = false
	chemistry = null


func adjust(step: Vector2i) -> void:
	if routing:
		route.adjust(step)
	elif chemistry != null:
		if chemistry.step == Step.REACTOR and step.x != 0:
			cell.x = clampi(cell.x + step.x, Line.Catalyst.first_site(chemistry.ore).x, Line.Catalyst.last_site(chemistry.ore).x)
			refresh()
	elif step.x != 0:
		cell.x = clampi(cell.x + step.x, Line.INLET.x, Line.OUTLET.x)
		refresh()


func point_at(camera: Camera3D, cursor: Vector2) -> bool:
	if routing:
		route.point_at(camera, cursor)
		return true
	var hit: Variant = Plane(Vector3.UP, 0).intersects_ray(camera.project_ray_origin(cursor), camera.project_ray_normal(cursor))
	if hit == null or claiming():
		return false
	if chemistry != null:
		var shape: Dictionary = model.CATALOG[_device]
		if hit.z < cell.y - 0.5 or hit.z > cell.y + shape.d + 0.5:
			return false
		if chemistry.step == Step.REACTOR:
			var left := Line.Catalyst.first_site(chemistry.ore).x
			var right := Line.Catalyst.last_site(chemistry.ore).x
			if hit.x < left or hit.x > right + shape.w:
				return false
			cell.x = clampi(roundi(hit.x - shape.w * 0.5), left, right)
		elif hit.x < cell.x or hit.x > cell.x + shape.w:
			return false
	else:
		cell = Vector2i(roundi(hit.x - 1.0), Line.INLET.y)
	refresh()
	return true


func refresh() -> void:
	if not active:
		return
	if routing:
		route.refresh()
		return
	if chemistry != null:
		_refresh_chemistry()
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


func _refresh_chemistry() -> void:
	if claiming():
		_status = chemistry.line.claim_status()
		return
	_status = chemistry.line.build_status(_device, cell)
	var shape: Dictionary = model.CATALOG[_device]
	furnace.position = Vector3(cell.x, 0, cell.y)
	# The south store sits directly in front of the main return. Keep the
	# highlight on the ground there, and under the actor for invalid sites.
	var height := 0.18 if chemistry.step == Step.STORE or not _status.ok else 1.1
	preview.position = Vector3(shape.w * 0.5, height * 0.5, shape.d * 0.5)
	preview.scale = Vector3(shape.w, height, shape.d)
	site_material.albedo_color = GOOD if _status.ok else BAD
	status_label.visible = _status.ok
	status_label.text = "可建造  ·  %d × %d" % [shape.w, shape.d]
	status_label.position = preview.position + Vector3.UP * (height * 0.5 + 0.16)
	west.visible = chemistry.step == Step.REACTOR
	east.visible = west.visible
	for port in ports:
		port.visible = west.visible
	if not west.visible:
		return
	var left := Line.Catalyst.path(chemistry.ore, cell, false).size()
	var right := Line.Catalyst.path(chemistry.ore, cell, true).size()
	west.position = Vector3(-left * 0.5, 0.12, 2.5)
	east.position = Vector3(3 + right * 0.5, 0.12, 2.5)
	west.scale = Vector3(left, 0.18, 0.86)
	east.scale = Vector3(right, 0.18, 0.86)
	ports[0].text = "晶体 →"
	ports[1].text = "→ 成品"
	ports[0].position = west.position + Vector3.UP * 0.55
	ports[1].position = east.position + Vector3.UP * 0.55


func hint() -> String:
	if routing:
		return route.hint()
	if chemistry != null:
		return chemistry.preview_hint(cell) if _status.ok else _status.reason
	var result := model.site_status(cell)
	if not result.ok:
		return result.reason
	return "西进东出   ·   耗精炼炉 1 台   ·   进矿带 %d 格，出料带 %d 格" % [cell.x - Line.INLET.x, Line.OUTLET.x - cell.x - 1]


func focus_points() -> PackedVector3Array:
	if routing:
		return route.focus_points()
	var points := PackedVector3Array()
	if claiming():
		return points
	points.append(furnace.position + preview.position)
	if chemistry != null:
		if west.visible:
			for x in range(chemistry.ore.x + 2, Line.Catalyst.STORES[chemistry.ore].x):
				points.append(Vector3(x + 0.5, 0.12, cell.y + 2.5))
		return points
	if west.visible:
		for x in range(Line.INLET.x, Line.OUTLET.x + 1):
			points.append(Vector3(x + 0.5, 0.12, cell.y + 0.5))
		for x in [cell.x, cell.x + 1]:
			points.append(Vector3(x + 0.5, 0.12, cell.y + 2.5))
	return points
