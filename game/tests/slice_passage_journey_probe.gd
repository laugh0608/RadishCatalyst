extends "res://tests/slice_journey_probe.gd"

## Each mode is a fresh Boot process, using real time and input events.
## Only refit copies a source. No direct movement, stock or simulation edits.
const Passage := Line.Passage
const Phase := Passage.Step
const MODES := ["refit", "open", "return", "continue"]

var north := false
var order: Passage


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if (DisplayServer.get_name() != "headless" or args.size() != 4 or args[0] not in MODES
			or args[1] not in ["north", "south"] or not args[2].is_valid_identifier() or not args[3].is_valid_identifier()):
		push_error("Use --headless and -- <refit|open|return|continue> <north|south> <catalyst_batch> <passage_batch>")
		quit(2)
		return
	Engine.max_fps = 60
	var mode := args[0]
	north = args[1] == "north"
	var repo := ProjectSettings.globalize_path("res://..").simplify_path()
	var base := repo.path_join("tools/runtime-intake/check-runs/formal-first-run")
	var source := base.path_join("catalyst-natural").path_join(args[1]).path_join(args[2])
	test_root = base.path_join("passage-natural").path_join(args[1]).path_join(args[3])
	if mode == "refit" and not Paths.copy_completed(source, test_root, true):
		quit(2)
		return
	print("execution_mode=headless synthetic_input=true skipped_screenshots=true ", mode, " ", test_root)
	started_ms = Time.get_ticks_msec()
	await _enter(false)
	if not checked_resume or world == null or not failures.is_empty():
		quit(1)
		return
	order = world.journey.chemistry.passage.order
	var clock := preload("res://tests/slice_review_clock.gd").new(boot)
	root.add_child(clock)
	await process_frame
	expect(boot.store.sequence == 7 + MODES.find(mode), "expected sequence for this stage")
	expect(order.line.mine() == (Line.Catalyst.NORTH if north else Line.Catalyst.SOUTH), "correct factory")
	var before: int = world.model.delivered
	_report_stage("continue")
	if failures.is_empty():
		match mode:
			"refit": await _refit()
			"open": await _open_route()
			"return": await _return_sample()
			"continue": await _after()
	expect(world.model.material_balance().balanced, "balanced")
	expect(world.journey.stage == Stage.DONE and not world.completion_panel.visible, "original journey remains complete")
	expect(world.model.connected_corner() == Vector2i(-10, 20), "preserved return belt")
	expect(world.model.delivered > before, "parallel production")
	expect(boot.store.sequence == mini(10, 8 + MODES.find(mode)), "only explicit saves")
	_report_stage("end")
	print("Passage journey %s %s: %d assertions, %d failures" % [args[1], mode, checks, failures.size()])
	quit(0 if failures.is_empty() else 1)


func _report_stage(label: String) -> void:
	print("%.2fs %s model=%.2f phase=%s seq=%d deliveries=%d stock=%d bag=%s" % [
		(Time.get_ticks_msec() - started_ms) * 0.001, label, world.model.time, Phase.keys()[order.step()],
		boot.store.sequence, world.model.delivered, order.line.received(), world.model.bag])


func _refit() -> void:
	expect(order.step() == Phase.OFFER, "operating catalyst line")
	if not await _walk(0, -13.1 if north else -11.4) or not await _walk(2, 20.5) or not await _walk(0, -9.3):
		return
	await _key(KEY_B)
	expect(world.placement.claiming() and world.target_label.text.contains("旧版"), "read warning at core")
	await _key(KEY_ENTER)
	expect(order.step() == Phase.BUILD and world.model.kits.reactor == 1, "converted")
	_report_stage("converted")
	if north:
		if not await _walk(0, -13.1) or not await _walk(2, -16.8) or not await _walk(0, -8.5):
			return
	else:
		if not await _walk(2, 17.8) or not await _walk(0, -11.8):
			return
	await _key(KEY_B)
	await _key(KEY_RIGHT if north else KEY_LEFT)
	await _key(KEY_ENTER)
	expect(order.step() == Phase.PICKUP and order.machine().get("x") == (-9 if north else -14), "selected site")
	if not failures.is_empty() or not await _walk(0, -10.7 if north else -10.45) or not await _walk(2, -13.6 if north else 13.55):
		return
	await _key(KEY_F)
	expect(order.step() == Phase.FEED and order.withdrawn() >= 2, "carried a whole lot")
	var receipt_at_charge: int = world.model.delivered
	await _key(KEY_F)
	if not await _until(func(): return order.machine().progress >= 1.0, 4):
		return
	# The southern build takes less than one 10 s catalyst cycle.
	if not north and not await _until(func(): return world.model.delivered > receipt_at_charge, 10):
		return
	expect(not world.model.bag.has("crust_sample") and order.machine().processing, "trial started")
	await _key(KEY_F5)


func _open_route() -> void:
	if order.machine().is_empty() or not order.machine().processing:
		expect(false, "trial must resume in progress")
		return
	for n in Passage.DOSES:
		if order.step() == Phase.PICKUP:
			if not await _until(func(): return order.pickup_amount() > 0 or order.step() == Phase.COLLECT, 23):
				return
			if order.step() == Phase.PICKUP:
				await _key(KEY_F)
		if not await _until(func(): return order.step() == Phase.COLLECT, 12):
			return
		expect(world.model.bag.get("crust_solvent", 0) == n, "waiting for pickup")
		await _key(KEY_F)
		expect(world.model.bag.get("crust_solvent") == n + 1, "collected one dose")
		_report_stage("collected")
		if order.step() == Phase.PICKUP and order.machine().input.is_empty() and not order.machine().processing:
			if not await _until(func(): return order.pickup_amount() > 0, 23):
				return
			await _key(KEY_F)
			await _key(KEY_F)
	expect(order.step() == Phase.OPEN and order.withdrawn() == 8, "order complete")
	if north:
		if not await _walk(0, -13.1) or not await _walk(2, 0.4) or not await _walk(0, 3.1):
			return
	elif not await _walk(0, 3.1) or not await _walk(2, 0.4):
		return
	expect(world.model.blocked_for_actor(5, 0), "sealed")
	await _key(KEY_F)
	expect(order.step() == Phase.HARVEST and world.model.bag.is_empty(), "paid at west entrance")
	if not await _walk(0, 10.4):
		return
	await _key(KEY_F)
	expect(order.step() == Phase.FEED and world.model.bag == {"rich_crystal": 1}, "harvested once")
	await _key(KEY_F5)


func _return_sample() -> void:
	expect(order.step() == Phase.FEED and world.player.position.x > 8, "resumed on far side")
	if not await _walk(0, 3.1):
		return
	if north:
		if not await _walk(0, -13.1) or not await _walk(2, -13.6) or not await _walk(0, -10.7):
			return
	elif not await _walk(2, 13.55) or not await _walk(0, -10.45):
		return
	await _key(KEY_F)
	expect(order.step() == Phase.WORK and world.model.bag.is_empty(), "charged rich crystal")
	if not await _until(func(): return order.step() == Phase.COLLECT, 15):
		return
	expect(world.model.bag.is_empty() and order.machine().output == {"catalyst": 3}, "ready, not collected")
	await _key(KEY_F)
	expect(order.step() == Phase.COMPLETE and world.model.bag == {"catalyst": 3}, "actual reward")
	await _key(KEY_F5)


func _after() -> void:
	expect(order.step() == Phase.COMPLETE and not world.marker.visible, "no extra target")
	await _key(KEY_F)
	var delivered: int = world.model.delivered
	if not await _until(func(): return world.model.delivered >= delivered + 2, 22):
		return
	expect(world.model.bag == {"catalyst": 3} and order.withdrawn() == 8, "no repeat grant")
	expect(world.model.completed_by_recipe.rich_catalyst == 1 and world.model.extracted_by_item.rich_crystal == 1,
		"one rich batch")
