extends Node3D

## Local construction overlay. The model owns the route and performs all
## checks again on confirmation. Nothing here enters the occupancy index.
const Line := preload("res://scripts/core/first_run_model.gd")
const Sightlines := preload("res://scripts/world/factory_sightlines.gd")
const SURFACE := Sightlines.BELT_HEIGHT
const FIELD := Color("24788f8f")
const ROUTE := Color("177965")
const TURN := Color("f4b548")
const INVALID := Color("b73e3d")

var model: Line
var corner := Vector2i.ZERO
var status := {}
var _pads: Dictionary[Vector2i, MeshInstance3D] = {}
var _arrows: Dictionary[Vector2i, MeshInstance3D] = {}
var _field := Sightlines.indicator_material(FIELD)
var _route := Sightlines.indicator_material(ROUTE)
var _turn := Sightlines.indicator_material(TURN)
var _invalid := Sightlines.indicator_material(INVALID)
var _light := Sightlines.indicator_material(Color("e7fff9"))
var _dark := Sightlines.indicator_material(Color("172e3c"))
var _focus := PackedVector3Array()
var _revision := -1
var _shown := Vector2i.ZERO
var _using_mouse := false
var _cursor := Vector2.ZERO


func _init(factory: Line, view: Sightlines) -> void:
	model = factory
	_field.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.93, SURFACE, 0.93)
	for x in range(Line.WEST_INLET, Line.RETURN_START.x + 1):
		for z in range(Line.RETURN_START.y, Line.RETURN_END_Z + 1):
			var cell := Vector2i(x, z)
			var pad := MeshInstance3D.new()
			pad.mesh = mesh
			pad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			pad.position = Vector3(x + 0.5, SURFACE * 0.5, z + 0.5)
			add_child(pad)
			_pads[cell] = pad
			_arrows[cell] = view.direction_mark(pad, Vector3.UP * (SURFACE * 0.5 + 0.012), Vector2i.DOWN, _light)
	for x in range(Line.WEST_INLET, Line.EAST_INLET + 1):
		_focus.append(Vector3(x + 0.5, 0.32, Line.Integrated.CORE_CELL.y + 0.35))
	visible = false


func begin() -> void:
	corner = Vector2i.ZERO
	_using_mouse = false
	_revision = -1
	visible = true
	refresh()


func focus_points() -> PackedVector3Array:
	return _focus


func camera_focus() -> Vector3:
	return Vector3((Line.WEST_INLET + Line.RETURN_START.x + 1) * 0.5, 0.0,
		(Line.RETURN_HEAD.y + Line.Integrated.CORE_CELL.y) * 0.5)


func point_at(camera: Camera3D, cursor: Vector2) -> void:
	_using_mouse = true
	_cursor = cursor
	sync_pointer(camera)


func sync_pointer(camera: Camera3D) -> void:
	# A stationary pointer can cross cells while the view is panning or
	# zooming. Keep hover and click on the same cell without stealing keys.
	if not _using_mouse:
		return
	var origin := camera.project_ray_origin(_cursor)
	var ray := camera.project_ray_normal(_cursor)
	var hit: Variant = Plane(Vector3.UP, SURFACE).intersects_ray(origin, ray)
	if hit == null:
		corner = Vector2i.ZERO
	else:
		var cell := Vector2i(floori(hit.x), floori(hit.z))
		# A direct click on an inlet changes the column, keeping the row.
		if cell.y == Line.Integrated.CORE_CELL.y and cell.x >= Line.WEST_INLET and cell.x <= Line.RETURN_START.x:
			cell.y = corner.y if _pads.has(corner) else Line.RETURN_END_Z
		corner = cell
	refresh()


func adjust(step: Vector2i) -> void:
	_using_mouse = false
	if not _pads.has(corner):
		corner = Vector2i(Line.WEST_INLET if step.x > 0 else Line.EAST_INLET, Line.RETURN_START.y)
		if step.y < 0:
			corner.y = Line.RETURN_END_Z
	else:
		corner.x = clampi(corner.x + step.x, Line.WEST_INLET, Line.EAST_INLET)
		corner.y = clampi(corner.y + step.y, Line.RETURN_START.y, Line.RETURN_END_Z)
	refresh()


func refresh() -> void:
	if _shown == corner and _revision == model.revision:
		return
	_shown = corner
	_revision = model.revision
	status = model.return_status(corner)
	for cell in _pads:
		_pads[cell].visible = cell.x <= Line.EAST_INLET
		_pads[cell].material_override = _field
		_arrows[cell].visible = false
	var path: Array[Vector2i] = status.path if status.ok else Line.return_path(corner)
	for i in path.size():
		var cell := path[i]
		var pad := _pads[cell]
		pad.visible = true
		pad.material_override = (_turn if cell == corner else _route) if status.ok else _invalid
		var direction: Vector2i = path[i + 1] - cell if i + 1 < path.size() else Vector2i.DOWN
		var arrow := _arrows[cell]
		arrow.rotation.y = atan2(direction.x, direction.y)
		arrow.material_override = _dark if cell == corner and status.ok else _light
		arrow.visible = true


func hint() -> String:
	if not status.ok:
		return status.reason
	return "%s   ·   第 %d 格转弯   ·   消耗 %d 段传送带" % [
		status.port.name, corner.y - Line.RETURN_START.y + 1, status.path.size()]
