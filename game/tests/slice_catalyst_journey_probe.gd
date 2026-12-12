extends "res://tests/slice_journey_probe.gd"

## Three new processes start from a byte-for-byte copy of the completed
## journey. The original checkpoint remains usable by the scene probes.
const Step := Line.Catalyst.Step
var line: Line.Catalyst
var north_route := false


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if (DisplayServer.get_name() != "headless" or args.size() != 3 or args[0] not in ["sample", "line", "receive"]
			or args[1] not in ["north", "south"] or not args[2].is_valid_identifier()):
		push_error("Use --headless and -- <sample|line|receive> <north|south> <completed_natural_batch>")
		quit(2)
		return
	Engine.max_fps = 60
	var mode := args[0]
	north_route = args[1] == "north"
	var repo := ProjectSettings.globalize_path("res://..").simplify_path()
	var base := repo.path_join("tools/runtime-intake/check-runs/formal-first-run")
	test_root = base.path_join("catalyst-natural").path_join(args[1]).path_join(args[2])
	if mode == "sample" and not Paths.copy_completed(base.path_join("natural").path_join(args[2]), test_root):
		quit(2)
		return
	print("execution_mode=headless synthetic_input=true skipped_screenshots=true ", mode, " ", test_root)
	started_ms = Time.get_ticks_msec()
	await _enter(false)
	if not checked_resume or world == null or not failures.is_empty():
		quit(1)
		return
	line = world.journey.chemistry.line
	var clock := preload("res://tests/slice_review_clock.gd").new(boot)
	root.add_child(clock)
	await process_frame
	_record_chemistry("continue")
	match mode:
		"sample": await _sample()
		"line": await _line()
		"receive": await _receive()
	expect(world.model.material_balance().balanced, "conserved")
	expect(world.journey.stage == Stage.DONE and not world.completion_panel.visible, "no repeated completion")
	expect(world.model.connected_corner() == Vector2i(-10, 20), "original logistics preserved")
	if mode == "sample":
		expect(clock.totals.north_pickup > 0 and clock.totals.walk > 0, "walk and wait at north store")
	else:
		expect(clock.totals.catalyst_shipment > 0, "record wait for first catalyst")
	_record_chemistry("end")
	print("Catalyst journey %s: %d assertions, %d failures" % [mode, checks, failures.size()])
	quit(0 if failures.is_empty() else 1)


func _sample() -> void:
	expect(line.step() == Step.OFFER and boot.store.sequence == 4, "completed journey")
	if not await _walk(0, -3.8) or not await _until(func(): return world.model.shipped() >= 2, 15):
		return
	await _key(KEY_B)
	expect(world.placement.claiming(), "read warning")
	await _key(KEY_ENTER)
	expect(line.step() == Step.SAMPLE and world.model.bag.get("metal_plate") == 2, "picked up two plates")
	_record_chemistry("carry")
	if not await _walk(2, 2.5) or not await _walk(0, 1.1):
		return
	await _key(KEY_F)
	expect(line.step() == Step.RESEARCH and world.model.discovery.sample_taken, "actual sample")
	await _key(KEY_F5)
	expect(boot.store.sequence == 5, "saved with sample")


func _line() -> void:
	expect(line.step() == Step.RESEARCH and boot.store.sequence == 5, "resume carrying")
	if not await _walk(2, 20.5) or not await _walk(0, -9):
		return
	await _key(KEY_F)
	expect(line.step() == Step.COLLECTOR and world.model.bag == {"crust_sample": 1}, "research paid")
	_record_chemistry("research")
	await _key(KEY_UP if north_route else KEY_DOWN)
	var ore := Line.Catalyst.NORTH if north_route else Line.Catalyst.SOUTH
	# The north service aisle lies between the line and the grid junction.
	if not await _walk(0, -19) or not await _walk(2, -10.5 if north_route else 14.0):
		return
	await _key(KEY_B)
	await _key(KEY_ENTER)
	expect(line.step() == Step.REACTOR and line.mine() == ore, "chosen deposit")
	if not await _walk(0, -15.5):
		return
	await _key(KEY_B)
	await _key(KEY_LEFT if north_route else KEY_RIGHT)
	await _key(KEY_ENTER)
	expect(line.step() == Step.INPUT and line.reactor().get("x") == (-17 if north_route else -16), "chosen reactor")
	await _key(KEY_F)
	expect(line.step() == Step.STORE, "feeding")
	_record_chemistry("feed")
	if not await _walk(0, Line.Catalyst.STORES[ore].x + 1):
		return
	await _key(KEY_B)
	await _key(KEY_ENTER)
	expect(line.step() == Step.OUTPUT, "warehouse")
	if not await _walk(0, -15.5 if north_route else -14.5):
		return
	await _key(KEY_F)
	expect(line.step() == Step.SHIP, "connected")
	_record_chemistry("output")
	if not await _until(func(): return world.model.completed_by_recipe.basic_catalyst > 0, 25):
		return
	expect(line.step() == Step.SHIP and line.received() == 0, "batch alone does not count")
	await _key(KEY_F5)
	expect(boot.store.sequence == 6, "saved in transit")


func _receive() -> void:
	expect(line.step() == Step.SHIP and boot.store.sequence == 6 and line.received() == 0, "in transit on continue")
	if not await _until(func(): return line.step() == Step.RUNNING, 6):
		return
	expect(line.received() == 1 and world.model.delivered == 1, "first shipment")
	_record_chemistry("first arrival")
	var north: int = world.model.shipped()
	var core: int = world.model.core.items.get("metal_plate", 0)
	if not await _until(func(): return line.received() >= 3, 25):
		return
	expect(world.model.shipped() > north and world.model.core.items.get("metal_plate", 0) > core, "all three lines deliver")
	expect(boot.store.sequence == 6, "no automatic save")
	await _key(KEY_F5)
	expect(boot.store.sequence == 7, "save after production")


func _record_chemistry(label: String) -> void:
	print("%.2fs %s model=%.2f step=%s seq=%d core=%d north=%d warehouse=%d" % [
		(Time.get_ticks_msec() - started_ms) * 0.001, label, world.model.time,
		Step.keys()[line.step()], boot.store.sequence, world.model.core.items.get("metal_plate", 0),
		world.model.shipped(), line.received()])
