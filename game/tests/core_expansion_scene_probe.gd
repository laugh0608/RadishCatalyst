extends "res://tests/factory_journey_probe.gd"

## Each headless mode continues a byte-for-byte copy, leaving every previous
## checkpoint available for independent verification. Window mode replays the
## same inputs in one process, never as evidence of a process restart.
const Opening := preload("res://scripts/core/core_start_model.gd")
const Inventory := preload("res://scripts/world/factory_inventory.gd")
const Store := preload("res://scripts/save/store.gd")
const STEPS := ["handoff", "split", "prepare", "build", "continue"]
const SEQUENCE := {"handoff": 1, "split": 2, "prepare": 3, "build": 4, "continue": 6, "control": 5}
const CORNER := Vector2i(-9, 19)

# The default Boot route saves in transit and at the confirmation panel
# before its handoff save. The shorter model fixture saves only once before it.
var from_default := false


func _sequence(mode: String) -> int:
	return SEQUENCE[mode] + (2 if from_default else 0)


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var windowed := DisplayServer.get_name() != "headless"
	if args.size() < 2 or (args[0] != "window" if windowed else not SEQUENCE.has(args[0])):
		push_error("Expected -- <handoff|split|prepare|build|continue|control> <batch> headless, or -- window <batch>")
		quit(2)
		return
	var mode := args[0]
	if not windowed and args.size() == 3 and args[2] == "default" and mode in ["split", "prepare", "build", "continue"]:
		if args[1].length() != 24 or not args[1].is_valid_hex_number():
			push_error("Expected a core_handoff_scene directory ID")
			quit(2)
			return
		from_default = true
	elif not args[1].is_valid_identifier() or args.size() != (4 if mode == "control" else 2):
		push_error("Use <mode> <batch>, split through continue with <batch> default, or control with world ID and main SHA-256")
		quit(2)
		return
	if not _checkpoint(mode, args[1]):
		quit(2)
		return
	started_ms = Time.get_ticks_msec()
	print("Core expansion ", mode, " pid=", OS.get_process_id(), " synthetic_input=true explicit_steps=false ", test_root)
	if windowed:
		shots = test_root.path_join("shots")
		if DirAccess.make_dir_recursive_absolute(shots) != OK:
			push_error("Cannot create screenshot directory")
			quit(2)
			return
		root.mode = Window.MODE_WINDOWED
		root.size = Vector2i(1920, 1080)
		await process_frame
		await process_frame
		for step in ["split", "prepare", "build", "continue"]:
			await _play(step)
			if not failures.is_empty():
				break
	else:
		await _play(mode)
	print("Core expansion %s: %d assertions, %d failures" % [mode, checks, failures.size()])
	quit(0 if failures.is_empty() else 1)


func _checkpoint(mode: String, batch: String) -> bool:
	var base := ProjectSettings.globalize_path("res://../tools/runtime-intake/check-runs/formal-first-run/")
	var folder := base.path_join("default_expansion" if from_default else "core_expansion").path_join(batch)
	test_root = folder.path_join(mode)
	# Control is supplied separately, already copied into check-runs.
	if mode == "control":
		var args := OS.get_cmdline_user_args()
		var records := Store.new(test_root).list_worlds()
		if records.size() != 1 or records[0].world_id != args[2] or records[0].sha256 != args[3]:
			push_error("Missing or mismatched isolated post-grid control")
			return false
		return true
	var source: String
	if mode == "window":
		test_root = Paths.batch("core_expansion_window")
		source = folder.path_join("handoff")
	elif from_default and mode == "split":
		source = base.path_join("core_handoff_scene").path_join(batch)
	elif mode == "handoff":
		# The unsaved switch case preserves the last published v6 save.
		source = base.path_join("core_handoff").path_join(batch).path_join("unsaved")
	else:
		source = folder.path_join(STEPS[STEPS.find(mode) - 1])
	var parent := Store.new(source)
	var records := parent.list_worlds()
	if records.size() != 1:
		push_error("Expected a single world in " + source)
		return false
	var read := parent.load_world(records[0].world_id)
	var expected := _sequence("split" if mode == "window" else mode)
	if not read.ok or read.source != "main" or parent.sequence != expected or records[0].sha256 != FileAccess.get_sha256(parent.path("autosave.json")):
		push_error("Wrong source checkpoint for " + mode)
		return false
	return Paths.copy_checkpoint(parent, test_root)


func _play(mode: String) -> void:
	checked_resume = false
	await _enter(false)
	expect(checked_resume, "inspected first frame before simulation")
	if world == null or not failures.is_empty():
		return
	var m: Line = world.model
	var id: String = boot.store.current_id()
	var hash_before := FileAccess.get_sha256(boot.store.path("autosave.json"))
	expect(boot.store.sequence == _sequence(mode) and boot.store.last_warning.is_empty(), "expected main checkpoint")
	expect(not world.inventory.visible and not world.inventory.ghost.visible and world.inventory.selected == null,
		"no panel, drag or selection restored")
	expect(m.connected_corner() == (Line.PREWIRED_CORNER if mode == "control" else CORNER), "original plate inlet")
	expect(m.supply_id == (Opening.Start.SUPPLY if mode == "handoff" else Line.SUPPLY), "expected supply")
	expect(m.material_balance().balanced, "conserved on entry")
	print("Loaded ", id, " sha256=", hash_before)
	_record(mode + " start")
	if not failures.is_empty():
		return
	match mode:
		"handoff": await _handoff()
		"split": await _split()
		"prepare": await _finish_loading()
		"build": await _expand()
		"continue", "control": await _observe(mode == "control")
	var line: Line = world.model
	expect(boot.store.current_id() == id and line.supply_id == Line.SUPPLY, "same v5 world")
	expect(line.material_balance().balanced and not line.discovery.sample_taken, "conserved, no optional withdrawal")
	var main := FileAccess.get_sha256(boot.store.path("autosave.json"))
	if mode in ["continue", "control"]:
		expect(main == hash_before, "observation did not rewrite the save")
	else:
		expect(main != hash_before and boot.store.last_warning.is_empty(), "save published")
		if mode != "build":
			expect(FileAccess.get_sha256(boot.store.path("autosave.bak.json")) == hash_before, "previous main is backup")
	_record(mode + " end")
	print("End ", id, " sha256=", main)


func _handoff() -> void:
	var opening: Opening = world.model
	expect(opening.line_complete() and not opening.started() and opening.core.items.porous_carrier == 2, "before west dispatch")
	await _key(KEY_F)
	await _key(KEY_ENTER)
	var line: Line = world.model
	expect(line.started() and world.journey.stage == Stage.PLATES, "west output opens on v5")
	if not failures.is_empty() or not await _until(func(): return line.entity_at(Line.PRESS).input.get("porous_carrier") == 2, 16):
		return
	_check_plates(0, 0, 4)
	expect(not line.core.items.has("porous_carrier"), "both carriers received")
	await _key(KEY_F5)
	expect(boot.store.sequence == 2, "saved after receipt before pickup")


func _check_plates(carried: int, fed: int, needed: int) -> void:
	var m: Line = world.model
	expect(m.bag.get("metal_plate", 0) == carried and m.plates_fed() == fed and m.plates_needed() == needed,
		"bag %d, fed %d, missing %d" % [carried, fed, needed])
	expect(m.material_balance().balanced, "plates conserved")
	print("Plates bag=", m.bag.get("metal_plate", 0), " fed=", m.plates_fed(), " outstanding=", m.plates_needed(), " core=", m.core.items.get("metal_plate", 0))


func _split() -> void:
	var m: Line = world.model
	var ui: Inventory = world.inventory
	var press := m.entity_at(Line.PRESS)
	expect(world.journey.stage == Stage.PLATES and press.input == {"porous_carrier": 2}, "ready to pick up")
	if from_default:
		expect(boot.store.title == "单核心开局" and m.bag.is_empty() and m.plates_fed() == 0, "default Boot checkpoint")
		if not await _until(func(): return m.core.items.get("metal_plate", 0) >= 4, 45):
			return
	await _key(KEY_F)
	expect(ui.device_id == m.core.id and ui.quantity == 4, "only four offered against surplus stock")
	await _key(KEY_LEFT)
	await _shot("01-take-three")
	await _drag(ui.sources[0], ui.backpack)
	expect(m.bag.get("metal_plate") == 3 and ui.selected == null, "drop itself commits three before Enter")
	await _key(KEY_ENTER)
	_check_plates(3, 0, 1)
	await _mouse(_center(ui.carried[0]))
	await _key(KEY_LEFT)
	await _key(KEY_LEFT)
	await _drag(ui.carried[0], ui.sources[0])
	_check_plates(2, 0, 2)
	expect(ui.route.text.contains("存回"), "return receipt")
	await _shot("02-return-one")
	await _key(KEY_ESCAPE)
	if not failures.is_empty() or not await _walk(0, -12.1) or not await _walk(2, 23.0):
		return
	await _key(KEY_F)
	expect(ui.device_id == press.id and ui.quantity == 2, "press preferred with plates")
	await _key(KEY_LEFT)
	_hold(ui.carried[0], ui.sources[0])
	expect(ui.ghost.visible and ui.quantity == 1, "one plate held")
	world._notification(MainLoop.NOTIFICATION_APPLICATION_FOCUS_OUT)
	_release(ui.sources[0])
	expect(ui.visible and not ui.ghost.visible and ui.selected == ui.carried[0] and ui.quantity == 1, "interruption keeps draft only")
	_check_plates(2, 0, 2)
	await _drag(ui.carried[0], ui.sources[0])
	_check_plates(1, 1, 2)
	expect(press.input.get("metal_plate") == 1 and not press.processing and ui.process_state.text.contains("还缺 1"), "one queued")
	await _shot("03-queued")
	_hold(ui.carried[0], ui.sources[0])
	expect(ui.ghost.visible, "uncommitted second plate")
	await _key(KEY_F5)
	expect(boot.store.sequence == _sequence("prepare"), "saved during drag")
	_check_plates(1, 1, 2)


func _finish_loading() -> void:
	var m: Line = world.model
	var ui: Inventory = world.inventory
	var press := m.entity_at(Line.PRESS)
	_check_plates(1, 1, 2)
	expect(world.journey.stage == Stage.CARRY and press.input.get("metal_plate") == 1, "resume queued work")
	if not shots.is_empty():
		root.size = Vector2i(1100, 720)
		await process_frame
		await process_frame
	await _key(KEY_F)
	expect(ui.device_id == press.id and ui.quantity == 1, "only the remaining plate")
	await _key(KEY_ENTER)
	if not await _until(func(): return press.processing, 2):
		return
	_check_plates(0, 2, 2)
	await _key(KEY_TAB)
	expect(ui.device_id == m.core.id and ui.quantity == 2, "refill limited by first batch")
	await _shot("04-refill")
	await _key(KEY_ENTER)
	_check_plates(2, 2, 0)
	await _key(KEY_TAB)
	await _drag(ui.carried[0], ui.summary)
	_check_plates(0, 4, 0)
	expect(world.journey.stage == Stage.PROCESS, "wait for both deliveries")
	await _shot("05-working")
	var returning := func(): return m.completed_by_recipe.construction_assembly == 2 and m.entity_at(Line.PACK_BELT).cargo == "construction_pack"
	if not await _until(returning, 32):
		return
	expect(ui.visible and m.core.items.get("construction_pack") == 1 and world.journey.stage == Stage.PROCESS, "second pack not counted in transit")
	var denied := m.build_kit()
	expect(not denied.ok and denied.reason.contains("构件包") and m.kits.refinery == 0 and m.core.items.get("construction_pack") == 1, "no early charge")
	_record("second pack in transit")
	if not await _until(func(): return world.journey.stage == Stage.ASSEMBLE, 4):
		return
	expect(m.core.items.get("construction_pack") == 2 and m.kits.refinery == 0, "two actual receipts before payment")
	# Delivery is settled on the simulation tick. The device panel checks
	# its targets on its own 0.1 s refresh, without manual input.
	var received := Time.get_ticks_msec()
	if not await _until(func(): return not ui.visible, 1):
		return
	print("Device panel closed after ", Time.get_ticks_msec() - received, " ms")
	await _shot("06-received")
	if not await _walk(2, 20.5) or not await _walk(0, -10.4):
		return
	await _key(KEY_F)
	expect(m.kits.refinery == 1 and not m.core.items.has("construction_pack") and m.assembly_counts.refinery == 1, "two packs paid once")
	if not await _walk(2, -8.2):
		return
	await _key(KEY_F)
	await _key(KEY_B)
	expect(world.placement.active and world.journey.stage == Stage.BUILD, "uncommitted expansion preview")
	await _key(KEY_F5)
	expect(boot.store.sequence == _sequence("build") and m.kits.refinery == 1 and m.second_furnace().is_empty(), "saved before placing")
	await _shot("07-prebuild")


func _expand() -> void:
	var m: Line = world.model
	expect(m.assembly_counts.refinery == 1 and m.kits.refinery == 1 and m.second_furnace().is_empty(), "one paid kit, no furnace yet")
	expect(m.power_state().available_kw == 480 and not m.linked() and m.seconds_left() > 0, "independent generator retained")
	var kits := m.kits.duplicate()
	await _build(_sequence("build"))
	kits.refinery -= 1
	kits.belt -= Line.NORTH_BELTS
	kits.power_junction -= 1
	expect(m.kits == kits and m.assembly_counts.refinery == 1, "single furnace, nine belts, one junction")
	expect(m.linked() and m.shipped() > 0 and world.journey.stage == Stage.DONE, "delivered and connected")


func _observe(control: bool) -> void:
	var m: Line = world.model
	var kits := m.kits.duplicate()
	var count := m.entities.size()
	await _resume(_sequence("control" if control else "continue"), Line.DEFAULT_SITE if control else SITE)
	expect(m.kits == kits and m.entities.size() == count and m.assembly_counts.refinery == 1, "no repayment or repeated construction")
	expect(m.power_state().deficit_kw == 0 and m.bag.is_empty(), "supplied and empty bag")
	await _shot("11-continued")
