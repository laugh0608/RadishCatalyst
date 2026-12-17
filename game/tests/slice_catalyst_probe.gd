extends "res://tests/slice_journey_probe.gd"

## Use a copy of the completed natural journey. Tests may write only to a
## fresh batch. The same Boot actions drive headless checks and screenshots.
const Chemistry := Line.Catalyst
const Step := Chemistry.Step
var ore: Vector2i


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2 or args[0] not in ["north", "south"] or not args[1].is_valid_identifier():
		push_error("Use -- <north|south> <completed_natural_batch>")
		quit(2)
		return
	ore = Chemistry.NORTH if args[0] == "north" else Chemistry.SOUTH
	started_ms = Time.get_ticks_msec()
	var repo := ProjectSettings.globalize_path("res://..").simplify_path()
	var source := repo.path_join("tools/runtime-intake/check-runs/formal-first-run/natural").path_join(args[1])
	test_root = Paths.batch("catalyst")
	if not Paths.copy_completed(source, test_root):
		quit(2)
		return
	if DisplayServer.get_name() != "headless":
		root.mode = Window.MODE_WINDOWED
		root.size = Vector2i(1440, 900)
		var batch := Crypto.new().generate_random_bytes(6).hex_encode()
		shots = repo.path_join("assets/art-intake/" + Time.get_date_string_from_system() + "-catalyst-preview").path_join(batch)
		if DirAccess.make_dir_recursive_absolute(shots) != OK:
			push_error("Cannot create screenshot directory")
			quit(2)
			return
		print("Window probe shots: ", shots)
	print("execution_mode=", DisplayServer.get_name(), " synthetic_input=true explicit_steps=true skipped_screenshots=", shots.is_empty())
	print("Catalyst saves: ", test_root)
	create_timer(75).timeout.connect(func():
		push_error("Catalyst probe timed out")
		quit(2)
	)
	await _enter(false)
	if world == null or not checked_resume or not failures.is_empty():
		quit(1)
		return
	await _claim()
	if failures.is_empty():
		await _research()
	if failures.is_empty():
		await _construction()
	if failures.is_empty():
		await _production()
	print("Catalyst scene ", args[0], ": ", checks, " assertions, ", failures.size(), " failures, elapsed=", Time.get_ticks_msec() - started_ms, "ms")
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
	await super._click(button)


func _focus_lost() -> void:
	push_error("Window lost focus, stopping input")
	quit(2)


func _step_is(expected: Step) -> void:
	var actual: Step = world.journey.chemistry.step
	expect(world.journey.stage == Stage.DONE and not world.completion_panel.visible, "main journey remains complete")
	expect(actual == expected, "expected %s, got %s: %s" % [Step.keys()[expected], Step.keys()[actual], world.target_label.text])
	expect(world.target_label.get_line_count() <= 2, "two-line objective: " + world.target_label.text)


func _save_continue(expected: Step) -> void:
	var before: int = boot.store.sequence
	await _key(KEY_F5)
	expect(boot.store.sequence == before + 1, "saved once: " + world.toast_label.text)
	checked_resume = false
	await _enter(false)
	expect(checked_resume and boot.store.sequence == before + 1, "continued from latest save")
	_step_is(expected)


func _claim() -> void:
	var initial_supply: String = world.model.supply_id
	_step_is(Step.OFFER)
	expect(world.target_label.text.contains("可选"), "optional after completion")
	await _move(-11, -10)
	await _key(KEY_B)
	expect(not world.placement.active, "cannot claim remotely")
	await _move(-3.6, -7.5)
	if world.model.shipped() == 1:
		await _key(KEY_B)
		expect(not world.placement.active and world.model.bag.is_empty(), "wait for second plate")
		world.model.advance(12)
	await _key(KEY_F)
	expect(world.toast_label.text.contains("北线终端仓"), "F still inspects stock")
	await _key(KEY_B)
	expect(world.placement.claiming() and world.target_label.text.contains("旧版"), "save warning")
	await _shot("01-claim")
	await _key(KEY_F)
	await _mouse(Vector2(450, 450))
	expect(world.model.supply_id == initial_supply and world.model.bag.is_empty(), "only Enter accepts")
	await _key(KEY_ESCAPE)
	expect(not world.placement.active, "cancel claim")
	if shots.is_empty():
		await _key(KEY_B)
		world._notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
		expect(not world.placement.active and world.model.supply_id == initial_supply, "focus cancels")
		await _key(KEY_B)
		await _save_continue(Step.OFFER)
	await _key(KEY_B)
	var previous: int = boot.store.sequence
	var count: int = world.model.shipped()
	# Check the debit synchronously. The next physics tick may also deliver
	# a plate from a conveyor that was nearly at the warehouse on load.
	var key := InputEventKey.new()
	key.physical_keycode = KEY_ENTER
	key.keycode = KEY_ENTER
	key.pressed = true
	root.push_input(key, true)
	expect(world.model.shipped() == count - 2 and boot.store.sequence == previous, "withdraw without saving")
	print("Claim tick ", world.model.statistics.ticks, " north ", count, " -> ", world.model.shipped(), " bag ", world.model.bag)
	await _key_state(KEY_ENTER, false)
	await _key(KEY_ENTER)
	_step_is(Step.SAMPLE)
	expect(world.model.supply_id == Line.CATALYST_SUPPLY and world.model.bag.get("metal_plate") == 2, "one payment reserved")
	await _save_continue(Step.SAMPLE)


func _research() -> void:
	await _move(1.1, 2.5)
	expect(world.prompt_label.text.contains("拾取"), "sample in range")
	await _shot("02-sample")
	await _key(KEY_F)
	_step_is(Step.RESEARCH)
	expect(world.model.bag.get("crust_sample") == 1, "sample acquired")
	await _move(-10, 21)
	await _shot("03-research")
	await _key(KEY_F)
	_step_is(Step.COLLECTOR)
	expect(world.model.bag == {"crust_sample": 1}, "sample retained")
	await _key(KEY_UP)
	expect(world.journey.chemistry.ore == Chemistry.NORTH, "north selected")
	await _key(KEY_DOWN)
	expect(world.journey.chemistry.ore == Chemistry.SOUTH, "south selected")
	if ore == Chemistry.NORTH:
		await _key(KEY_UP)
	expect(world.target_label.text.contains("已选") and world.target_label.text.contains("格"), "distinct mine choice and travel direction")
	await _shot("04-mine-choice")


func _construction() -> void:
	await _move(ore.x + 1, ore.y + 1)
	await _key(KEY_B)
	await _key(KEY_ENTER)
	expect(world.placement.active and world.target_label.text.contains("移开"), "actor blocks mine")
	expect(not world.placement.status_label.visible, "no text on the engineer's head")
	await _shot("05-occupied")
	await _move(ore.x - 4, ore.y + 1)
	expect(not world.placement.active and world.model.kits.collector == 2, "leaving cancels")
	await _move(ore.x + 1, ore.y + 3)
	await _key(KEY_B)
	await _shot("06-collector")
	await _key(KEY_ENTER)
	_step_is(Step.REACTOR)
	expect(world.journey.chemistry.ore == ore, "mine fixes the line")
	await _move(-15.5, ore.y + 3)
	if shots.is_empty():
		await _key(KEY_B)
		await _save_continue(Step.REACTOR)
		await _key(KEY_B)
		await _mouse(Vector2(20, 20), MOUSE_BUTTON_RIGHT)
		expect(not world.placement.active and _ordinary_view(), "right click clears logistics")
	await _key(KEY_B)
	await _key(KEY_RIGHT)
	expect(world.placement.cell.x == -16, "choose next legal column")
	await _key(KEY_LEFT)
	expect(world.placement.cell.x == -17, "choose first column")
	if shots.is_empty():
		await _mouse(Vector2(20, 20))
		expect(world.placement.active and world.model.kits.reactor == 1, "missed click never confirms")
	for zoom in [16, 21, 28]:
		world.camera_distance = zoom
		world._update_camera(0.0, true)
		var x := -17 if ore == Chemistry.NORTH else -16
		var point: Vector2 = world.camera.unproject_position(Vector3(x + 1.5, 0, ore.y + 0.5))
		await _aim(point, false)
		expect(world.placement.cell == Vector2i(x, ore.y - 1), "mouse position at zoom %d" % zoom)
		await _shot("07-preview-%d" % zoom)
		if zoom == 28:
			await _aim(point, true)
	world.camera_distance = 21
	_step_is(Step.INPUT)
	expect(not world.placement.active and _ordinary_view(), "clear preview after mouse commit")
	_check_port(world.model.entity_at(ore), "output_0", Vector2i.RIGHT, false)
	_check_port(world.journey.chemistry.line.reactor(), "input_0", Vector2i.RIGHT, false)
	await _key(KEY_F)
	_step_is(Step.STORE)
	_check_port(world.model.entity_at(ore), "output_0", Vector2i.RIGHT, true)
	_check_port(world.journey.chemistry.line.reactor(), "input_0", Vector2i.RIGHT, true)
	var store: Vector2i = Chemistry.STORES[ore]
	await _move(store.x + 1, store.y + 3)
	await _key(KEY_B)
	await _shot("08-warehouse")
	await _key(KEY_ENTER)
	_step_is(Step.OUTPUT)
	_check_port(world.journey.chemistry.line.warehouse(), "input_0", Vector2i.RIGHT, false)


func _production() -> void:
	await _move(-15.5, ore.y + 3)
	var before: int = world.model.kits.belt
	await _key(KEY_F)
	_step_is(Step.SHIP)
	expect(world.model.kits.belt < before, "output paid")
	_check_port(world.journey.chemistry.line.reactor(), "output_0", Vector2i.RIGHT, true)
	_check_port(world.journey.chemistry.line.warehouse(), "input_0", Vector2i.RIGHT, true)
	world.model.advance(5)
	await _shot("09-processing")
	var start: float = world.model.time
	while world.model.completed_by_recipe.basic_catalyst == 0 and world.model.time < start + 18:
		world.model.advance(world.model.STEP)
	await process_frame
	await process_frame
	_step_is(Step.SHIP)
	expect(world.model.delivered == 0 and world.cargo_lights.any(func(pair): return pair.entity.cargo == "catalyst" and pair.light.visible), "in transit before credit")
	await _shot("10-cargo")
	if shots.is_empty():
		await _save_continue(Step.SHIP)
	world.model.advance(5)
	await process_frame
	await process_frame
	_step_is(Step.RUNNING)
	expect(world.model.delivered == 1 and world.inventory_label.text.contains("催化剂入仓  1"), "one real arrival")
	await _shot("11-arrival")
	await _save_continue(Step.RUNNING)
	var received: int = world.model.delivered
	var north: int = world.model.shipped()
	world.model.advance(21)
	await process_frame
	await process_frame
	expect(world.model.delivered >= received + 2 and world.model.shipped() > north, "parallel production after reload")
	expect(world.model.material_balance().balanced and _ordinary_view(), "conserved and no lingering preview")
	var store: Vector2i = Chemistry.STORES[ore]
	await _move(store.x + 1, store.y + 3)
	await _key(KEY_F)
	expect(world.toast_label.text.contains("催化剂仓"), "inspect product")
	await _shot("12-continue")
	if ore == Chemistry.SOUTH:
		await _check_return_visibility()


func _check_return_visibility() -> void:
	# The south warehouse borders two cells of the original plate return.
	# Freeze one real moving plate, then compare all C2 zooms on that tick.
	world.set_process(false)
	var before: float = world.model.time
	var belt: Dictionary = world.model.entity_at(Vector2i(-10, 10))
	for tick in 240:
		if belt.cargo == "metal_plate" and belt.progress >= 0.45 and belt.progress < 0.6:
			break
		world.model.advance(world.model.STEP)
	world._update_cargo()
	world._update_hud(world.model.time - before)
	expect(belt.cargo == "metal_plate" and belt.progress >= 0.45 and belt.progress < 0.6, "plate passing behind warehouse")
	expect(world.cargo_lights.any(func(pair): return pair.entity == belt and pair.light.visible), "return plate mesh visible")
	var node: Node3D = world.device_nodes[world.journey.chemistry.line.warehouse().id]
	for zoom in [16, 21, 28]:
		world.camera_distance = zoom
		world._update_camera(0.0, true)
		for x in [-9.5, -8.5]:
			for height in [0.16, 0.34]:
				var point := Vector3(x, height, 10.5)
				var blocked := false
				for body in node.get_children():
					if body is MeshInstance3D:
						var bounds: AABB = body.global_transform * body.get_aabb()
						blocked = blocked or bounds.intersects_segment(world.camera.global_position, point) != null
				expect(not blocked, "return belt behind store visible at %s, zoom %d" % [point, zoom])
		await _shot("13-return-%d" % zoom)
	world.set_process(true)
