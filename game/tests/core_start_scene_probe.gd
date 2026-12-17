extends "res://tests/slice_inventory_probe.gd"

const Opening := preload("res://scripts/core/core_start_model.gd")
const Clock := preload("res://tests/slice_review_clock.gd")


func _run() -> void:
	core_start = true
	test_root = Paths.batch("core_start_scene")
	print("Core repair Boot: ", test_root)
	var windowed := DisplayServer.get_name() != "headless"
	print("execution_mode=", "window" if windowed else "headless", " skipped_screenshots=", not windowed)
	if windowed:
		root.mode = Window.MODE_WINDOWED
		root.size = Vector2i(1920, 1080)
		shots = test_root.path_join("shots")
		if DirAccess.make_dir_recursive_absolute(shots) != OK:
			push_error("Cannot create isolated screenshot directory")
			quit(2)
			return
	create_timer(45).timeout.connect(func():
		push_error("Core start scene timed out")
		quit(2)
	)
	await _enter(true)
	if world == null or not world.model is Opening or not failures.is_empty():
		quit(1)
		return
	if windowed:
		root.focus_exited.connect(func():
			push_error("Lost focus, stopping core repair probe")
			quit(2)
		)
	var clock := Clock.new(boot)
	if not windowed:
		root.add_child(clock)
	else:
		clock.free()
	await _prepare_repair()
	if not windowed:
		clock.free()
	if failures.is_empty():
		await _restore_and_drag(windowed)
	if not windowed and failures.is_empty():
		await _walk_from_spawn()
	print("Core repair Boot: %d assertions, %d failures" % [checks, failures.size()])
	quit(0 if failures.is_empty() else 1)


## Independent headless route. Leave actor coordinates and the clock to
## the normal Boot frame loop. Collect resin first and press just one seal.
func _walk_from_spawn() -> void:
	test_root = Paths.batch("core_start_walk")
	print("Core repair walk: ", test_root)
	await _enter(true)
	if world == null:
		return
	var m: Opening = world.model
	await _walk_to_x(-4.0)
	await _key(KEY_F)
	expect(m.bag == {"resin": 3} and world.journey.stage == Stage.GATHER, "resin first")
	await _walk_to_x(-12.0)
	await _key(KEY_F)
	expect(m.bag == {"resin": 3, "iron_scrap": 6} and world.journey.stage == Stage.CRAFT, "walk to scrap")
	await _key(KEY_I)
	await _key(KEY_ENTER)
	await _key(KEY_ESCAPE)
	expect(m.bag.get("seal") == 1 and world.journey.stage == Stage.REPAIR, "one portable craft")
	await _walk_to_x(-8.0)
	await _key(KEY_F)
	await _key(KEY_ENTER)
	await _key(KEY_F5)
	expect(world.journey.stage == Stage.ONLINE and m.core.repaired and boot.store.sequence == 2, "walk back, repair, save")
	await _enter(false)
	if world != null:
		expect(world.model.bag == {"iron_scrap": 4, "resin": 2} and world.model.core.repaired, "remaining raw materials after continue")
		expect(world.model.power_state().available_kw == 360 and not world.inventory.visible, "single seal powers core")


func _walk_to_x(x: float) -> void:
	var direction := signf(x - world.player.position.x)
	var code := KEY_A if direction < 0 else KEY_D
	var deadline := Time.get_ticks_msec() + 6000
	for down in [true, false]:
		var key := InputEventKey.new()
		key.physical_keycode = code
		key.keycode = code
		key.pressed = down
		Input.parse_input_event(key)
		await process_frame
		while down and (x - world.player.position.x) * direction > 0.05 and Time.get_ticks_msec() < deadline:
			await process_frame
	expect(absf(x - world.player.position.x) < 0.5, "walked to x=%.1f" % x)


func _prepare_repair() -> void:
	var m: Opening = world.model
	ui = world.inventory
	expect(m.entities.size() == 1 and world.device_nodes.size() == 1, "core only")
	expect(m.power_state().available_kw == 0 and world.power_label.text.contains("0 kW"), "offline")
	expect(world.journey.stage == Stage.GATHER and world.marker.visible, "points to nearby supplies")
	expect(world.devices_root.has_node("yard_scrap") and world.devices_root.has_node("yard_resin"), "two nearby sites")
	await _shot("01-yard")
	await _key(KEY_F)
	expect(ui.visible and ui.device_id == m.core.id and not ui.confirm.visible, "read fault without materials")
	await _shot("02-fault")
	await _key(KEY_TAB)
	await _key(KEY_ENTER)
	expect(ui.device_id == 0 and not ui.confirm.visible and m.bag.is_empty(), "no phantom craft")
	await _key(KEY_ESCAPE)
	await _move(-12.5, 20)
	await _key(KEY_F)
	expect(m.bag == {"iron_scrap": 6} and not world.devices_root.has_node("yard_scrap"), "salvage collected once")
	await _key(KEY_F)
	await _key(KEY_F5)
	expect(boot.store.sequence == 2 and m.collected.size() == 1, "save after first pickup")
	await _move(-3.5, 20)
	await _key(KEY_F)
	expect(m.bag == {"iron_scrap": 6, "resin": 3} and world.journey.stage == Stage.CRAFT, "ingredients")
	await _key(KEY_I)
	expect(ui.visible and ui.device.visible and ui.confirm.visible and ui.quantity == 1, "portable craft")
	await _key(KEY_B)
	await _key(KEY_RIGHT)
	expect(not world.placement.active and ui.quantity == 2 and m.crafted == 0, "draft amount")
	await _click(ui.maximum)
	expect(ui.quantity == 3 and ui.plus.disabled, "maximum")
	await _shot("03-craft")
	await _click(ui.cancel)
	expect(not ui.visible and m.crafted == 0, "cancel costs nothing")
	await _key(KEY_I)
	await _key(KEY_ENTER)
	expect(m.crafted == 1 and m.bag.get("seal") == 1 and m.craft_limit() == 2, "craft one")
	await _key(KEY_ESCAPE)
	await _move(-8, 20.5)
	await _key(KEY_F)
	expect(ui.device_id == m.core.id and ui.confirm.visible, "repair from mixed bag")
	var seal := ui.carried.filter(func(slot): return slot.get_meta("item") == "seal")
	expect(seal.size() == 1, "one seal stack among raw materials")
	for slot in ui.carried:
		if slot.get_meta("item") in ["iron_scrap", "resin"]:
			await _drag(slot, ui.sources[0])
	expect(not m.core.repaired and m.bag.seal == 1, "raw materials cannot repair")
	if not seal.is_empty():
		_hold(seal[0], ui.sources[0])
		expect(ui.ghost.visible, "mixed bag seal drag")
		await _key(KEY_ESCAPE)
		_release(ui.sources[0])
	await _key(KEY_TAB)
	expect(ui.device_id == 0 and ui.visible, "reachable crafting from repair")
	await _click(ui.maximum)
	await _click(ui.confirm)
	expect(m.bag == {"seal": 3} and world.journey.stage == Stage.REPAIR, "finish batch")
	await _key(KEY_ESCAPE)
	await _move(-8, 20.5)
	await _key(KEY_F)
	expect(ui.device_id == m.core.id and ui.confirm.visible, "repair socket ready")
	await _drag(ui.carried[0], ui.sources[1])
	expect(not m.core.repaired, "sealed plates reject repair drop")
	_hold(ui.carried[0], ui.sources[0])
	expect(ui.ghost.visible and ui.detail.text.contains("松开安装"), "seal ghost")
	expect(not ui.ghost.get_global_rect().intersects(ui.summary.get_global_rect()), "drag clears diagnosis")
	await _shot("04-drag")
	world._notification(MainLoop.NOTIFICATION_APPLICATION_FOCUS_OUT)
	_release(ui.sources[0])
	expect(ui.visible and not ui.ghost.visible and not m.core.repaired and m.bag.seal == 3, "focus cancels drag only")
	_hold(ui.carried[0], ui.sources[0])
	await _key(KEY_ESCAPE)
	_release(ui.sources[0])
	expect(ui.visible and not m.core.repaired, "Esc cancels only drag")
	await _key(KEY_F5)
	expect(boot.store.sequence == 3, "save pending repair")
	await _click(ui.confirm)
	await _key(KEY_ENTER)
	expect(m.core.repaired and m.power_state().available_kw == 360 and m.bag.seal == 2, "button and no duplicate")
	expect(world.target_label.text.count("F5") == 1, "single save prompt")
	await _shot("05-online")


func _restore_and_drag(windowed: bool) -> void:
	if windowed:
		root.size = Vector2i(1100, 720)
		await process_frame
		await process_frame
	await _enter(false)
	if world == null:
		return
	var m: Opening = world.model
	ui = world.inventory
	expect(not ui.visible and not m.core.repaired and m.bag == {"seal": 3}, "resume saved facts without drafts")
	expect(world.journey.stage == Stage.REPAIR and m.collected.size() == 2, "no regeneration")
	await _key(KEY_F)
	_hold(ui.carried[0], ui.sources[0])
	ui._notification(Node.NOTIFICATION_WM_MOUSE_EXIT)
	_release(ui.sources[0])
	expect(not m.core.repaired and ui.visible, "mouse exit cancels gesture")
	_hold(ui.carried[0], ui.sources[0])
	expect(ui.ghost.visible and ui._landing_ready, "valid landing")
	expect(not ui.ghost.get_global_rect().intersects(ui.summary.get_global_rect()), "compact drag clears diagnosis")
	await _shot("06-repair")
	_release(ui.sources[0])
	_release(ui.sources[0])
	await _key(KEY_ENTER)
	expect(ui.visible and not ui.confirm.visible and m.core.repaired and m.bag == {"seal": 2}, "drop exactly one")
	expect(world.journey.stage == Stage.ONLINE and not world.completion_panel.visible, "no factory completion")
	expect(m.power_state().available_kw == 360 and m.material_balance().balanced, "actual grid and materials")
	await _key(KEY_ESCAPE)
	await _key(KEY_F5)
	expect(boot.store.sequence == 4 and m.entities.size() == 1, "save repaired core")
	await _shot("07-restored")
	await _enter(false)
	if world == null:
		return
	expect(world.journey.stage == Stage.ONLINE and world.model.power_state().available_kw == 360, "power after continue")
	expect(world.model.core.items == {"porous_carrier": 2} and world.model.bag == {"seal": 2}, "no second debit")
	expect(not world.inventory.visible and not world.devices_root.has_node("yard_resin"), "no transient UI or spent pickup")
	await _key(KEY_B)
	await _key(KEY_F)
	await _key(KEY_ENTER)
	expect(not world.placement.active and world.model.entities.size() == 1 and world.model.bag.seal == 2, "stop before assembly")
	await _key(KEY_TAB)
	await _shot("08-carried")
	await _key(KEY_ESCAPE)
