extends "res://tests/slice_scene_probe.gd"

## Three independent Boot processes. No teleporting, injected materials or
## explicit simulation steps. Run the modes in order with a fresh batch name.
const Codec := preload("res://scripts/save/formal_codec.gd")
const World := preload("res://scripts/world/slice_world.gd")
const SITE := Vector2i(-11, -7)

var started_ms := 0
var checked_resume := false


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
	if mode == "prepare":
		await _enter_prebuilt()
	else:
		await _enter(false)
		expect(checked_resume, "checked the restored world before production resumed")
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


func _click(button: Button) -> void:
	# Allow the ordinary window to acquire its first real focus. Never
	# activate the app or resume driving it after the user switches away.
	if not shots.is_empty() and not checked_resume and not root.focus_exited.is_connected(_focus_lost):
		var deadline := Time.get_ticks_msec() + 25000
		var previous: String = boot.status_label.text
		boot.status_label.text = "自动复核等待窗口进入前台，切换窗口将结束检查。"
		while not root.has_focus():
			if Time.get_ticks_msec() >= deadline:
				push_error("No initial window focus")
				quit(2)
				return
			await process_frame
		root.focus_exited.connect(_focus_lost)
		boot.status_label.text = previous
	if button == boot.continue_button:
		var records: Array = boot.store.list_worlds()
		if records.size() != 1:
			expect(false, "expected one world in the isolated journey")
			return
		# Boot handles this signal first. Inspect the new world synchronously,
		# before the mouse helper yields and the first belt can advance.
		button.pressed.connect(_check_resume.bind(records.front()), CONNECT_ONE_SHOT)
	await super._click(button)


func _focus_lost() -> void:
	push_error("Window lost focus, stopping input")
	quit(2)


func _check_resume(meta: Dictionary) -> void:
	if boot.menu.visible:
		return  # _enter reports the Boot error.
	var resumed := boot.get_child(-1) as World
	if resumed == null or not resumed.model is Line:
		expect(false, "continued the first-run world")
		return
	var main: String = boot.store.path("autosave.json")
	expect(meta.get("world_id") == boot.store.current_id() and meta.get("sequence") == boot.store.sequence,
		"resumed the recorded world and sequence")
	expect(meta.get("sha256") == FileAccess.get_sha256(main), "main save matches metadata")
	var saved: Variant = JSON.parse_string(FileAccess.get_file_as_string(main))
	if not saved is Dictionary or not saved.get("state") is Dictionary:
		expect(false, "readable main save")
		return
	var snapshot := Codec.snapshot(resumed.model, boot.store.current_id(), boot.store.title, boot.store.sequence)
	expect(meta.get("supply_id") == snapshot.supply_id and saved.get("supply_id") == snapshot.supply_id,
		"metadata, main save and world have the same supply")
	# JSON numbers are floats on read. Compare both states in that form,
	# including in-flight cargo, active batches and remaining fuel ticks.
	var restored: Variant = JSON.parse_string(JSON.stringify(snapshot.state, "", true, true))
	expect(saved.state == restored, "complete production state restored at tick %d" % snapshot.state.statistics_ticks)
	var actor: Dictionary = snapshot.state.actor
	expect(resumed.player.position.is_equal_approx(Vector3(actor.x, 0, actor.z)), "saved player position")
	expect(not resumed.placement.active and not resumed.completion_panel.visible, "no transient UI on continue")
	checked_resume = true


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
	await _transfer_plates()
	_record("plates collected")
	if not await _walk(0, -14) or not await _walk(2, 23):
		return
	await _transfer_plates()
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


func _build(prebuild_sequence := 2) -> void:
	if world.journey.stage != Stage.BUILD or boot.store.sequence != prebuild_sequence or world.model.kits.refinery != 1:
		expect(false, "expected prebuild checkpoint")
		return
	var kits: Dictionary = world.model.kits.duplicate()
	expect(world.model.powered() and not world.model.linked(), "independent power before building")
	await _key(KEY_B)
	expect(world.placement.active, "preview opened after continue")
	await _shot("08-preview")
	await _key(KEY_ESCAPE)
	expect(not world.placement.active and world.model.kits == kits, "cancel retains all kits")
	await _key(KEY_B)
	if shots.is_empty():
		await _key(KEY_LEFT)
		await _key(KEY_ENTER)
	else:
		await _point(SITE, true)
	kits.refinery -= 1
	expect(world.journey.stage == Stage.INPUT and world.model.kits == kits,
		"placing consumes only the furnace")
	await _key(KEY_F)
	kits.belt -= SITE.x - Line.INLET.x
	expect(world.journey.stage == Stage.OUTPUT and world.model.kits == kits
		and world.model.entity_at(Line.OUTLET).is_empty(), "charge only the input span")
	await _key(KEY_F)
	kits.belt -= Line.OUTLET.x - SITE.x - 1
	expect(world.journey.stage == Stage.SHIP and world.model.kits == kits, "charge only the output span")
	_record("belts connected")
	await _shot("09-connected")
	if not await _walk(0, -16.5):
		return
	if not await _until(func(): return world.journey.stage == Stage.LINK, 45):
		return
	await _key(KEY_F)
	expect(world.completion_panel.visible and boot.store.sequence == prebuild_sequence + 1, "completed and saved")
	await _shot("10-done")
	if world.completion_panel.visible:
		await _click(world.save_button)
	expect(not world.completion_panel.visible and boot.store.sequence == prebuild_sequence + 2, "saved by button")


func _resume(sequence := 4, site := SITE) -> void:
	expect(world.journey.stage == Stage.DONE and not world.completion_panel.visible, "no repeated task")
	expect(boot.store.sequence == sequence and world.model.kits.refinery == 0, "sequence and kit")
	expect(world.model.entity_at(site).get("type") == "refinery" and world.model.linked(), "site and power")
	var count: int = world.model.shipped()
	var plates: int = world.model.core.items.get("metal_plate", 0)
	var both_delivered := func(): return world.model.shipped() > count and world.model.core.items.get("metal_plate", 0) > plates
	if not await _until(both_delivered, 22):
		return
	expect(world.journey.stage == Stage.DONE and boot.store.sequence == sequence and not world.completion_panel.visible,
		"both deliveries continue without another completion or save")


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
