extends RefCounted

## Logistics inspection is a temporary view of real belts. Building previews
## supply their own focus points and never enter the permanent belt list.
const BELT_HEIGHT := 0.15
const INSPECT_RADIUS := 8.0
const FADE := 0.64
const Placement := preload("res://scripts/world/slice_placement.gd")

var inspecting := false
var guides: Array[MeshInstance3D] = []
var blockers: Array[MeshInstance3D] = []
var _showing := false
var _wedge := _make_wedge()
var _guide_material := indicator_material(Color("98ede8"))


static func bind_actor(material: StandardMaterial3D) -> void:
	var rim := ShaderMaterial.new()
	rim.shader = preload("res://assets/shaders/graybox_sightlines.gdshader")
	rim.render_priority = 1
	material.next_pass = rim


static func indicator_material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = color
	return material


static func _make_wedge() -> ArrayMesh:
	# Two strokes of a V on the horizontal surface. Default flow faces +Z.
	var mesh := ArrayMesh.new()
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([
		Vector3(-0.29, 0, -0.23), Vector3(-0.29, 0, -0.06), Vector3(0, 0, 0.22),
		Vector3(0.29, 0, -0.06), Vector3(0.29, 0, -0.23), Vector3(0, 0, 0.04)
	])
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 2, 1, 2, 0, 5, 2, 4, 3, 4, 2, 5])
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func direction_mark(parent: Node3D, point: Vector3, direction: Vector2i, material: Material) -> MeshInstance3D:
	var mark := MeshInstance3D.new()
	mark.mesh = _wedge
	mark.material_override = material
	mark.position = point
	mark.rotation.y = atan2(direction.x, direction.y)
	mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mark)
	return mark


func begin_layout() -> void:
	guides.clear()
	blockers.clear()
	_showing = false


func add_belt(node: Node3D, direction: Vector2i) -> void:
	var mark := direction_mark(node, Vector3(0.5, BELT_HEIGHT + 0.012, 0.5), direction, _guide_material)
	mark.visible = false
	guides.append(mark)


func clear() -> void:
	inspecting = false
	_restore()


func _restore() -> void:
	if not _showing:
		return
	for mark in guides:
		mark.visible = false
	for body in blockers:
		body.transparency = 0.0
	_showing = false


func update(camera: Camera3D, actor: Vector3, placement: Placement) -> void:
	var building := placement != null and placement.active
	if not inspecting and not building:
		_restore()
		return
	_showing = true
	var targets := PackedVector3Array()
	if building:
		targets = placement.focus_points()
	var point := Vector2(actor.x, actor.z)
	for mark in guides:
		var pos := mark.global_position
		mark.visible = point.distance_squared_to(Vector2(pos.x, pos.z)) <= INSPECT_RADIUS * INSPECT_RADIUS
		if mark.visible:
			targets.append(pos)
	for body in blockers:
		var bounds: AABB = body.global_transform * body.get_aabb()
		var obstructs := false
		for target in targets:
			if bounds.intersects_segment(camera.global_position, target) != null:
				obstructs = true
				break
		body.transparency = FADE if obstructs else 0.0
