extends "res://tests/slice_scene_probe.gd"

## Three independent Boot processes. No teleporting, injected materials or
## explicit simulation steps. Run the modes in order with a fresh batch name.
var started_ms := 0


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if DisplayServer.get_name() != "headless" or args.size() != 2 or args[0] not in ["prepare", "build", "continue"] or not args[1].is_valid_identifier():
		push_error("Use --headless and -- <prepare|build|continue> <new_batch_identifier>")
		quit(2)
		return
	Engine.max_fps = 60
	var mode := args[0]
	var repo := ProjectSettings.globalize_path("res://..").simplify_path()
	test_root = repo.path_join("tools/runtime-intake/check-runs/formal-first-run/natural").path_join(args[1])
	if (mode == "prepare") == DirAccess.dir_exists_absolute(test_root):
		push_error("Expected a new batch for prepare, an existing batch for build or continue")
		quit(2)
		return
	print("execution_mode=headless synthetic_input=true skipped_screenshots=true ", mode, " ", test_root)
	started_ms = Time.get_ticks_msec()
	await _enter(mode == "prepare")
	if world == null or not world.model is Line or not failures.is_empty():
		quit(1)
		return
	var clock := preload("res://tests/slice_review_clock.gd").new(boot)
	root.add_child(clock)
	await process_frame
	_record("Boot")
	match mode:
		"prepare": await _prepare()
		"build": await _build()
		"continue": await _resume()
	expect(world.model.material_balance().balanced, "stock balanced")
	var measured := 0
	for amount in clock.totals.values():
		measured += amount
	expect(measured == clock.elapsed_ms and measured > 0, "disjoint timing buckets")
	if mode == "prepare":
		expect(clock.totals.walk > 0 and clock.totals.routing > 0 and clock.totals.plates_near_core > 0, "walk, routing and stationary pre-delivery time")
	if world.model.supply_id == Line.SUPPLY:
		expect(world.model.connected_corner() == Vector2i(-10, 20), "chosen inlet and bend persist")
	_record("end")
	print("Journey %s: %d assertions, %d failures" % [mode, checks, failures.size()])
	quit(0 if failures.is_empty() else 1)


func _prepare() -> void:
	await _key(KEY_F)
	if not await _walk(0, -29) or not await _walk(2, -11):
		return
	await _key(KEY_F)
	_record("mine on")
	if not await _walk(2, 18.1) or not await _walk(0, -5.9):
		return
	expect(world.journey.stage == Stage.RETURN and world.journey.in_range(), "reached the open belt")
	await _key(KEY_B)
	for i in 3:
		await _key(KEY_LEFT)
		await _key(KEY_DOWN)
	await _key(KEY_ENTER)
	if world.journey.stage != Stage.PLATES or world.model.connected_corner() != Vector2i(-10, 20):
		expect(false, "build the longest route: " + world.target_label.text)
		return
	_record("return connected")
	if not await _walk(2, 20.5) or not await _walk(0, -10):
		return
	_record("at core")
	if not await _until(func(): return world.model.core.items.get("metal_plate", 0) >= Line.PLATES, 120):
		return
	await _key(KEY_F)
	_record("plates collected")
	if not await _walk(0, -14) or not await _walk(2, 23):
		return
	await _key(KEY_F)
	_record("press loaded")
	if not await _walk(2, 20.5) or not await _walk(0, -10.4):
		return
	if not await _until(func(): return world.journey.stage == Stage.ASSEMBLE, 35):
		return
	await _key(KEY_F)
	_record("kit paid")
	if not await _walk(2, -8.2):
		return
	await _key(KEY_F)
	await _key(KEY_F5)
	expect(world.journey.stage == Stage.BUILD and boot.store.sequence == 2, "saved before building")


func _build() -> void:
	if world.journey.stage != Stage.BUILD or boot.store.sequence != 2 or world.model.kits.refinery != 1:
		expect(false, "expected prebuild checkpoint")
		return
	await _key(KEY_B)
	await _key(KEY_ESCAPE)
	expect(not world.placement.active and world.model.kits.refinery == 1, "cancel")
	await _key(KEY_B)
	await _key(KEY_LEFT)
	await _key(KEY_ENTER)
	await _key(KEY_F)
	await _key(KEY_F)
	_record("belts connected")
	if not await _walk(0, -16.5):
		return
	if not await _until(func(): return world.journey.stage == Stage.LINK, 45):
		return
	await _key(KEY_F)
	expect(world.completion_panel.visible and boot.store.sequence == 3, "completed and saved")
	if world.completion_panel.visible:
		await _click(world.save_button)
	expect(not world.completion_panel.visible and boot.store.sequence == 4, "saved by button")


func _resume() -> void:
	expect(world.journey.stage == Stage.DONE and not world.completion_panel.visible, "no repeated task")
	expect(boot.store.sequence == 4 and world.model.kits.refinery == 0, "sequence and kit")
	expect(world.model.entity_at(Vector2i(-11, -7)).get("type") == "refinery" and world.model.linked(), "site and power")
	var count: int = world.model.shipped()
	await _until(func(): return world.model.shipped() > count, 22)


func _record(label: String) -> void:
	print("%.2fs %s   model=%.2f stage=%s pos=%s seq=%d core=%s kit=%d kW=%.0f north=%d" % [
		(Time.get_ticks_msec() - started_ms) * 0.001, label, world.model.time, Stage.keys()[world.journey.stage],
		world.player.position, boot.store.sequence, world.model.core.items, world.model.kits.refinery,
		world.model.power_state().available_kw, world.model.shipped()])


func _until(condition: Callable, seconds: int) -> bool:
	var deadline := Time.get_ticks_msec() + seconds * 1000
	while not condition.call():
		if Time.get_ticks_msec() > deadline:
			expect(false, "timeout at %s: %s" % [world.player.position, world.target_label.text])
			return false
		await process_frame
	return true


func _walk(axis: int, target: float) -> bool:
	var direction := signf(target - world.player.position[axis])
	var code := KEY_A if direction < 0 else KEY_D
	if axis == 2:
		code = KEY_W if direction < 0 else KEY_S
	_movement(code, true)
	var reached := await _until(func(): return (target - world.player.position[axis]) * direction <= 0.04, 15)
	_movement(code, false)
	await process_frame
	return reached


func _movement(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)
