extends "res://tests/factory_scene_probe.gd"

## Compare the same frozen delivery and camera with normal and inspection
## views. Only the test disables the actor's second pass for a pixel control.
const INLET := Vector2i(-8, 21)
const VIEW := Vector2(-12.1, 20.5)
const NEAR := Vector2(-9.5, 21.4)
const ASSEMBLER := Vector2(-15.8, 26.6)
const HANDOFF := Vector2(-14, 23)


func _run() -> void:
	test_root = Paths.batch("sightlines")
	var start := Time.get_ticks_msec()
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
	await _enter_prebuilt()
	if world == null:
		quit(1)
		return
	world.set_process(false)
	_view(NEAR, 21)
	expect(world.journey.stage == Stage.FEED and _ordinary_view(), "solid roofs on an empty line")
	_check_port(world.model.core, "input_2", Vector2i.DOWN, false)
	_check_service_ports()
	_view(NEAR, 21)
	var goal: Vector3 = world.camera.to_local(world.marker.position)
	for mark in world.graybox.north_marks.values():
		var offset: Vector3 = world.camera.to_local(mark.global_position) - goal
		expect(absf(offset.x) > 0.65 or offset.y > 0.70, "goal marker clear of inlet %s" % mark.position)
	await _shot("01-empty")
	await _check_actor()
	await _check_inspection()
	_view(NEAR, 21)
	await _key(KEY_F)
	await _check_service_belt(Vector2i(-14, 23), "porous_carrier", "06-carrier")
	_view(Vector2(-29, -11), 21)
	await _key(KEY_F)
	expect(world.journey.stage == Stage.RETURN, "mine started from Boot")
	_view(Vector2(-6.5, 16.5), 21)
	await _key(KEY_B)
	await _key(KEY_LEFT)
	await _key(KEY_ENTER)
	_view(NEAR, 21)
	expect(world.journey.stage == Stage.PLATES and world.model.connected_corner() == Line.PREWIRED_CORNER, "player restores the reference shape")
	_check_port(world.model.core, "input_2", Vector2i.DOWN, true)
	if not failures.is_empty():
		quit(1)
		return
	await _shot("06-connected")
	await _check_intake()
	if failures.is_empty():
		_view(HANDOFF, 21)
		expect(not world.marker.visible, "no marker over the north port during handoff")
		await _shot("11-handoff")
		await _transfer_plates()
		_view(ASSEMBLER, 21)
		expect(world.journey.stage == Stage.PROCESS, "hand delivery starts assembly")
		await _check_service_belt(Vector2i(-12, 25), "construction_pack", "12-pack")
		world.model.advance(12.0)
		_view(ASSEMBLER, 21)
		expect(world.journey.stage == Stage.ASSEMBLE and world.model.material_balance().balanced,
			"both construction packs reach the core")
	print("Sightline probe: %d assertions, %d failures, elapsed=%dms" % [checks, failures.size(), Time.get_ticks_msec() - start])
	quit(0 if failures.is_empty() else 1)


func _check_service_ports() -> void:
	var press: Dictionary = world.model.entity_at(Line.PRESS)
	_check_port(world.model.core, "output_3", Vector2i.LEFT, true)
	_check_port(world.model.core, "input_10", Vector2i.RIGHT, true)
	_check_port(press, "input_0", Vector2i.RIGHT, true)
	_check_port(press, "input_1", Vector2i.RIGHT, false)
	_check_port(press, "input_2", Vector2i.DOWN, false)
	_check_port(press, "output_0", Vector2i.RIGHT, true)
	_check_port(world.model.entity_at(Line.MINE), "output_0", Vector2i.RIGHT, true)
	_check_port(world.model.entity_at(Line.GENERATOR), "input_0", Vector2i.RIGHT, false)
	var fork: Dictionary = world.model.entity_at(Line.FORK)
	_check_port(fork, "input_0", Vector2i.DOWN, true)
	_check_port(fork, "output_0", Vector2i.DOWN, true)
	_check_port(fork, "output_1", Vector2i.RIGHT, true)
	_check_port(fork, "output_2", Vector2i.LEFT, false)
	var core: Node3D = world.device_nodes[world.model.core.id]
	var unit: Node3D = world.device_nodes[press.id]
	for zoom in [16, 21, 28]:
		for station in [ASSEMBLER, HANDOFF]:
			_view(station, zoom)
			for tray in [core.get_node("output_3"), core.get_node("input_10"),
					unit.get_node("input_0"), unit.get_node("input_1"),
					unit.get_node("input_2"), unit.get_node("output_0")]:
				var arrow: Node3D = tray.get_node("Flow")
				expect(_unblocked(arrow.global_position), "%s visible from %s at %d" % [tray.name, station, zoom])
			for x in range(-16, -11):
				expect(_unblocked(Vector3(x + 0.5, 0.16, 23.5)), "carrier route clear at %d, zoom %d" % [x, zoom])


func _unblocked(point: Vector3) -> bool:
	for body in world.sightlines.blockers:
		var bounds: AABB = body.global_transform * body.get_aabb()
		if bounds.intersects_segment(world.camera.global_position, point) != null:
			return false
	return true


func _check_service_belt(cell: Vector2i, item: String, prefix: String) -> void:
	var belt: Dictionary = world.model.entity_at(cell)
	for tick in 300:
		if belt.cargo == item and belt.progress >= 0.45 and belt.progress < 0.6:
			break
		world.model.advance(world.model.STEP)
	expect(belt.cargo == item and belt.progress >= 0.45 and belt.progress < 0.6, item + " at belt midpoint")
	if belt.cargo != item:
		return
	var before: float = world.model.time
	for zoom in [16, 21, 28]:
		_view(ASSEMBLER, zoom)
		var cargo: MeshInstance3D = world.device_nodes[belt.id].get_child(1)
		var top := cargo.global_position + Vector3.UP * 0.09
		expect(cargo.visible and _unblocked(top), "%s visible at %d" % [item, zoom])
		await _shot("%s-%d" % [prefix, zoom])
		if not shots.is_empty():
			_check_service_pixel(top, item)
			if zoom == 21:
				root.size = Vector2i(960, 540)
				await _shot(prefix + "-small")
				_check_service_pixel(top, item)
				root.size = Vector2i(1440, 810)
	expect(world.model.time == before and belt.cargo == item, "same cargo and tick across zooms")


func _check_service_pixel(point: Vector3, item: String) -> void:
	var image := root.get_texture().get_image()
	var pixel := image.get_pixelv(_pixel(image, point))
	print(item, " zoom=", world.camera_distance, " size=", image.get_size(), " pixel=", pixel.to_html(false))
	if item == "porous_carrier":
		expect(pixel.r > 0.72 and pixel.b > 0.85 and pixel.b > pixel.g, "purple carrier visible")
	else:
		expect(pixel.g > 0.80 and pixel.b > 0.65 and pixel.g > pixel.r, "green pack visible")


func _check_actor() -> void:
	var primary: Dictionary = world.model.entity_at(Line.PRIMARY)
	var body: MeshInstance3D = world.device_nodes[primary.id].get_child(0)
	var bounds := body.global_transform * body.get_aabb()
	for pose in [["02-hidden", 3.62, true, true], ["03-partial", 2.55, true, false], ["04-clear", 1.5, false, false]]:
		_view(Vector2(-23.3, pose[1]), 21)
		var actor: Vector3 = world.player.position
		var eye: Vector3 = world.camera.global_position
		expect((bounds.intersects_segment(eye, actor + Vector3.UP * 0.3) != null) == pose[2], pose[0] + " feet")
		expect((bounds.intersects_segment(eye, actor + Vector3.UP * 1.4) != null) == pose[3], pose[0] + " head")
		expect(_ordinary_view(), "character does not fade the wall")
		var label: Label3D = body.get_parent().get_child(-1)
		var gap: float = world.camera.to_local(actor).y - world.camera.to_local(label.global_position).y
		expect(gap > 0.25, "refinery label clear of actor's feet")
		await _shot(pose[0])
		if not shots.is_empty():
			await _check_rim(actor, pose[2])


func _check_rim(actor: Vector3, occluded: bool) -> void:
	var base: Material = world.player.get_child(0).material_override
	var rim := base.next_pass
	var actual := root.get_texture().get_image()
	base.next_pass = null
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var control := root.get_texture().get_image()
	base.next_pass = rim
	var center := _pixel(actual, actor + Vector3.UP * 0.75)
	var changed := 0
	for x in range(center.x - 30, center.x + 30):
		for y in range(center.y - 48, center.y + 48):
			var color := actual.get_pixel(x, y)
			if color.b > 0.82 and color.g > control.get_pixel(x, y).g + 0.18:
				changed += 1
	print("rim pixels ", changed)
	expect(changed > 24 if occluded else changed == 0, "only the hidden actor gets a light rim")


func _check_inspection() -> void:
	_view(ASSEMBLER, 21)
	await _shot("05-assembler")
	await _key_state(KEY_ALT, true)
	_view(ASSEMBLER, 21)
	expect(_guides_visible(), "Alt shows nearby belt directions")
	expect(world.sightlines.blockers.all(func(body): return body.transparency == 0.0),
		"clear service belt no longer requires a transparent press")
	await _shot("06-inspect")
	_view(NEAR, 21)
	await _shot("06-north")
	_view(Vector2(-28, 26), 28)
	expect(_ordinary_view(), "moving away clears the local guides and fade")
	_view(ASSEMBLER, 21)
	await _key_state(KEY_ALT, false)
	_view(ASSEMBLER, 21)
	expect(_ordinary_view(), "Alt release restores the ordinary view")
	# Keep a positive obstruction control after lowering the press.
	var covered := PackedVector3Array([Vector3(-13.5, 0.16, 25.6)])
	world.sightlines.update(world.camera, world.player.global_position, covered)
	var press: Node3D = world.device_nodes[world.model.entity_at(Line.PRESS).id]
	var faded := 0
	for body in world.sightlines.blockers:
		if body.transparency > 0.0:
			expect(body.get_parent() == press, "unrelated housings remain solid")
			faded += 1
	expect(faded > 0, "a covered preview still fades the obstructing press")
	_view(ASSEMBLER, 21)
	expect(_ordinary_view(), "removing the preview restores the press")
	await _key_state(KEY_ALT, true)
	_view(ASSEMBLER, 21)
	world._notification(MainLoop.NOTIFICATION_APPLICATION_FOCUS_OUT)
	expect(not world.sightlines.inspecting and _ordinary_view(), "focus loss cancels inspection")
	await _key_state(KEY_ALT, false)


func _check_intake() -> void:
	var model: Line = world.model
	var last: Dictionary = model.entity_at(INLET)
	model.advance(80.0)
	for tick in 240:
		if last.cargo == "metal_plate" and last.progress >= 0.45:
			break
		model.advance(model.STEP)
	expect(last.cargo == "metal_plate" and model.core.items.get("metal_plate") == 3, "fourth plate at the north intake")
	if not failures.is_empty():
		return
	var before := model.time
	_view(VIEW, 21)
	var cargo: MeshInstance3D = world.device_nodes[last.id].get_child(1)
	expect(cargo.visible, "physical cargo visible")
	var mark: Material = world.graybox.north_marks[2].material_override
	# Drain the earlier arrival cue without advancing the frozen simulation.
	world.graybox.update_delivery(0.5)
	var resting: Color = mark.albedo_color
	for zoom in [21, 16, 28]:
		_view(VIEW, zoom)
		expect(_ordinary_view(), "no transparent walls at %d" % zoom)
		var top := cargo.global_position + Vector3.UP * 0.09
		for body in world.sightlines.blockers:
			var bounds: AABB = body.global_transform * body.get_aabb()
			if bounds.intersects_segment(world.camera.global_position, top) != null:
				expect(false, "roof covers incoming plate at %d" % zoom)
		await _shot("07-inlet-%d" % zoom)
		_check_plate(cargo)
	_view(NEAR, 21)
	await _shot("07-near")
	_check_plate(cargo)
	expect(model.time == before and last.cargo == "metal_plate", "views do not advance the model")
	model.advance(0.35)
	_view(VIEW, 21)
	await _shot("08-arrival")
	_check_plate(cargo)
	if not shots.is_empty():
		root.size = Vector2i(960, 540)
		await _shot("08-small")
		_check_plate(cargo)
		root.size = Vector2i(1440, 810)
	model.advance(0.6)
	_view(VIEW, 21)
	expect(last.cargo.is_empty() and model.core.items.get("metal_plate") == 4, "plate delivered once")
	expect(mark.albedo_color != resting and world.graybox.north_marks[0].material_override.albedo_color == resting, "only receiving inlet pulses")
	expect(model.material_balance().balanced, "stock balanced")
	await _shot("09-delivered")
	world.graybox.update_delivery(0.5)
	expect(mark.albedo_color == resting, "short arrival cue expires")
	await _transfer_plates()
	var press: Node3D = world.device_nodes[model.entity_at(Line.PRESS).id]
	var inlet: Node3D = press.get_node("input_2/Flow")
	for zoom in [16, 21, 28]:
		for station in [VIEW, Vector2(-10, 21)]:
			_view(station, zoom)
			var right: Vector2 = world.camera.unproject_position(inlet.global_position + Vector3.RIGHT * 0.21)
			var left: Vector2 = world.camera.unproject_position(world.marker.position + Vector3.LEFT * 0.23)
			expect(world.marker.visible and left.x > right.x, "distant objective clear of press inlet at %d" % zoom)
	_view(Vector2(-14.2, 22.6), 21)
	expect(world.journey.stage == Stage.CARRY and model.bag.get("metal_plate") == 4, "nearby pickup unchanged")
	await _shot("10-carry")


func _pixel(image: Image, point: Vector3) -> Vector2i:
	var uv: Vector2 = world.camera.unproject_position(point) / root.get_visible_rect().size
	return Vector2i(uv * Vector2(image.get_size()))


func _check_plate(cargo: MeshInstance3D) -> void:
	if shots.is_empty():
		return
	var image := root.get_texture().get_image()
	var pixel := _pixel(image, cargo.global_position + Vector3.UP * 0.09)
	var color := image.get_pixelv(pixel)
	print("plate ", pixel, " ", color.to_html(false))
	expect(color.g > 0.75 and color.b > 0.80, "bright plate visible on arrival")


func _view(point: Vector2, zoom: float) -> void:
	expect(not world.model.blocked_for_actor(point.x, point.y), "open viewpoint %s" % point)
	world.player.position = Vector3(point.x, 0.0, point.y)
	world.camera_distance = zoom
	world._process(0.0)
