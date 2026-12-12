extends RefCounted

## A view of the built layout, independent of moving cargo or quest progress.
const Rules := preload("res://data/factory/rules.gd")
const Placement := preload("res://scripts/world/slice_placement.gd")
const GRID_SIZE := Rules.MAX_CELL - Rules.MIN_CELL
const BELT_HEIGHT := 0.15

var material := ShaderMaterial.new()
var belt_map := Image.create_empty(GRID_SIZE, GRID_SIZE, false, Image.FORMAT_R8)
var belt_texture := ImageTexture.create_from_image(belt_map)


func _init() -> void:
	material.shader = preload("res://assets/shaders/graybox_sightlines.gdshader")
	# Keep the shell below the projected build guides, labels and quest pin.
	material.render_priority = -8
	material.set_shader_parameter(&"belts", belt_texture)
	material.set_shader_parameter(&"grid_min", float(Rules.MIN_CELL))
	material.set_shader_parameter(&"belt_height", BELT_HEIGHT)


func rebuild(entities: Array[Dictionary]) -> void:
	belt_map.fill(Color.BLACK)
	for e in entities:
		if e.type == "belt":
			belt_map.set_pixel(e.x - Rules.MIN_CELL, e.z - Rules.MIN_CELL, Color.WHITE)
	belt_texture.update(belt_map)


func bind_shell(body: MeshInstance3D, color: Color) -> void:
	body.material_override = material
	var tint := color.srgb_to_linear()
	body.set_instance_shader_parameter(&"body_tint", Vector3(tint.r, tint.g, tint.b))


func update(actor: Vector3, placement: Placement) -> void:
	material.set_shader_parameter(&"actor", actor)
	var site := Vector4.ZERO
	var lane := Vector4.ZERO
	if placement != null and placement.active and placement.west.visible:
		var center := placement.preview.global_position
		var size := placement.preview.scale * 0.5
		site = Vector4(center.x, center.z, size.x, size.z)
		var west := placement.west
		var east := placement.east
		var start := west.global_position.x - west.scale.x * 0.5
		var end := east.global_position.x + east.scale.x * 0.5
		lane = Vector4((start + end) * 0.5, west.global_position.z, (end - start) * 0.5, west.scale.z * 0.5)
	material.set_shader_parameter(&"site", site)
	material.set_shader_parameter(&"lane", lane)
