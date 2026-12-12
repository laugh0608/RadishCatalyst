extends "res://tests/slice_scene_probe.gd"

## Freeze the same real shipment for alternate views. Only this test swaps
## the shell material to compare against an opaque device at the same tick.
const INLET := Vector2i(-8, 21)
const VIEW := Vector2(-12.1, 20.5)


func _run() -> void:
	test_root = Paths.batch("sightlines")
	if DisplayServer.get_name() != "headless":
		root.mode = Window.MODE_WINDOWED
		root.size = Vector2i(1440, 810)
		var repo := ProjectSettings.globalize_path("res://..").simplify_path()
		var date := Time.get_date_string_from_system()
		shots = repo.path_join("assets/art-intake/" + date + "-sightlines-preview").path_join(test_root.get_file())
		if DirAccess.make_dir_recursive_absolute(shots) != OK:
			push_error("Could not create screenshot directory")
			quit(2)
			return
		print("Sightline shots: ", shots)
	print("execution_mode=", DisplayServer.get_name(), " synthetic_input=true explicit_steps=true skipped_screenshots=", shots.is_empty())
	print("Probe saves: ", test_root)
	create_timer(40).timeout.connect(func():
		push_error("Sightline probe timed out")
		quit(2)
	)
	await _enter(true)
	if world == null:
		quit(1)
		return
	await _key(KEY_F)
	await _move(-29, -11)
	await _key(KEY_F)
	expect(world.journey.stage == Stage.PLATES, "mine started from Boot")
	world.set_process(false)
	_view(VIEW, 21.0)
	var cells: PackedByteArray = world.sightlines.belt_map.get_data()
	_check_map()
	await _shot("01-empty")
	var model: Line = world.model
	var last: Dictionary = model.entity_at(INLET)
	model.advance(80.0)
	for tick in 240:
		if last.cargo == "metal_plate" and last.progress >= 0.45:
			break
		model.advance(model.STEP)
	expect(last.cargo == "metal_plate" and model.core.items.get("metal_plate") == 3, "fourth plate at the north intake")
	if not failures.is_empty():
		quit(1)
		return
	var before := model.time
	_view(VIEW, 21.0)
	var body: MeshInstance3D = world.device_nodes[model.core.id].get_child(0)
	var bounds: AABB = body.global_transform * body.get_aabb()
	var cargo: MeshInstance3D = world.device_nodes[last.id].get_child(1)
	expect(cargo.visible, "physical cargo visible")
	expect(bounds.intersects_segment(world.camera.global_position, world.player.position + Vector3.UP * 0.6) == null, "actor alone would not trigger fade")
	var opaque_plate := Color.BLACK
	var opaque_roof := Color.BLACK
	var roof_point := bounds.position + Vector3(bounds.size.x - 1.0, bounds.size.y, 1.0)
	if not shots.is_empty():
		body.material_override = world._material(world._type_color(model.core.type))
		await _shot("02-opaque")
		opaque_plate = _sample(cargo.global_position + Vector3.UP * 0.09)
		opaque_roof = _sample(roof_point)
		body.material_override = world.sightlines.material
	for zoom in [21, 16, 28]:
		_view(VIEW, zoom)
		expect(bounds.intersects_segment(world.camera.global_position, cargo.global_position) != null, "occluded plate at %d" % zoom)
		await _shot("03-inlet-%d" % zoom)
		if not shots.is_empty():
			_check_plate(cargo, opaque_plate)
			if zoom == 21:
				var roof := _sample(roof_point)
				expect(absf(roof.r - opaque_roof.r) < 0.04 and absf(roof.b - opaque_roof.b) < 0.04, "rest of roof retains its color")
	_view(Vector2(-9.5, 21.4), 21)
	expect(bounds.intersects_segment(world.camera.global_position, world.player.position + Vector3.UP * 0.6) != null, "simultaneous occlusion")
	await _shot("04-actor")
	if not shots.is_empty():
		_check_plate(cargo, opaque_plate)
		expect(_sample(world.player.position + Vector3.UP * 0.8).r > 0.72, "actor visible through roof")
	_view(Vector2(-14.2, 22.6), 21)
	await _shot("05-assembler")
	_view(Vector2(-15.5, 17.5), 28)
	await _shot("06-away")
	if not shots.is_empty():
		var restored := _sample(cargo.global_position + Vector3.UP * 0.09)
		expect(absf(restored.r - opaque_plate.r) < 0.04 and absf(restored.b - opaque_plate.b) < 0.04, "solid again at distance")
	_view(VIEW, 21)
	expect(model.time == before and last.cargo == "metal_plate", "views do not advance the model")
	model.advance(0.35)
	_view(VIEW, 21)
	await _shot("07-arrival")
	if not shots.is_empty():
		_check_plate(cargo, opaque_plate)
		root.size = Vector2i(960, 540)
		await _shot("07-small")
		_check_plate(cargo, opaque_plate)
		root.size = Vector2i(1440, 810)
	model.advance(0.6)
	_view(VIEW, 21)
	expect(last.cargo.is_empty() and model.core.items.get("metal_plate") == 4, "plate delivered once")
	expect(cells == world.sightlines.belt_map.get_data(), "no cargo-dependent holes")
	expect(model.material_balance().balanced, "stock balanced")
	await _shot("08-delivered")
	await _key(KEY_F)
	_view(Vector2(-14.2, 22.6), 21)
	expect(world.journey.stage == Stage.CARRY and model.bag.get("metal_plate") == 4, "nearby pickup unchanged")
	await _shot("09-carry")
	print("Sightline probe: %d assertions, %d failures" % [checks, failures.size()])
	quit(0 if failures.is_empty() else 1)


func _sample(point: Vector3) -> Color:
	var image := root.get_texture().get_image()
	var uv: Vector2 = world.camera.unproject_position(point) / root.get_visible_rect().size
	var pixel := Vector2i(uv * Vector2(image.get_size()))
	var color := image.get_pixelv(pixel)
	print("sample ", pixel, " ", color.to_html(false))
	return color


func _check_plate(cargo: MeshInstance3D, opaque: Color) -> void:
	var color := _sample(cargo.global_position + Vector3.UP * 0.09)
	expect(color.r > opaque.r + 0.16 and color.g > 0.75 and color.b > 0.8, "bright plate reaches intake")


func _view(point: Vector2, zoom: float) -> void:
	expect(not world.model.blocked_for_actor(point.x, point.y), "open viewpoint %s" % point)
	world.player.position = Vector3(point.x, 0.0, point.y)
	world.camera_distance = zoom
	world._process(0.0)


func _check_map() -> void:
	const Rules := Line.Rules
	var mask: Image = world.sightlines.belt_map
	var mismatches := 0
	for x in range(Rules.MIN_CELL, Rules.MAX_CELL):
		for z in range(Rules.MIN_CELL, Rules.MAX_CELL):
			var is_belt: bool = world.model.entity_at(Vector2i(x, z)).get("type") == "belt"
			if is_belt != (mask.get_pixel(x - Rules.MIN_CELL, z - Rules.MIN_CELL).r > 0.5):
				mismatches += 1
	expect(mismatches == 0, "mask matches every built cell")
