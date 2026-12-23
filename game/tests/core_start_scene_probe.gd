extends "res://tests/slice_inventory_probe.gd"

const Opening := preload("res://scripts/core/core_start_model.gd")
const Clock := preload("res://tests/slice_review_clock.gd")


func _run() -> void:
	core_start = true
	var windowed := DisplayServer.get_name() != "headless"
	print("execution_mode=", "window" if windowed else "headless", " skipped_screenshots=", not windowed)
	create_timer(90 if windowed else 60).timeout.connect(func():
		push_error("Core start scene timed out")
		quit(2)
	)
	if windowed:
		root.mode = Window.MODE_WINDOWED
		# Repeat the whole route so each layout has the same checkpoints.
		# Keep the same window but never reuse a prior world's saves.
		for size in [Vector2i(1920, 1080), Vector2i(1100, 720)]:
			root.size = size
			await process_frame
			await process_frame
			print("Window: ", root.size, " viewport: ", root.get_visible_rect().size)
			await _run_layout(true)
			if not failures.is_empty():
				break
	else:
		await _run_layout(false)
		if failures.is_empty():
			await _walk_from_spawn()
	print("Core start Boot: %d assertions, %d failures" % [checks, failures.size()])
	quit(0 if failures.is_empty() else 1)


func _lost_focus() -> void:
	push_error("Lost focus, stopping core start probe")
	quit(2)


func _run_layout(windowed: bool) -> void:
	test_root = Paths.batch("core_start_scene")
	print("Core start Boot: ", test_root)
	if windowed:
		shots = test_root.path_join("shots")
		if DirAccess.make_dir_recursive_absolute(shots) != OK:
			expect(false, "Cannot create isolated screenshot directory")
			return
	await _enter(true)
	if world == null or not world.model is Opening or not failures.is_empty():
		expect(false, "Expected an isolated v6 world")
		return
	if windowed and not root.focus_exited.is_connected(_lost_focus):
		root.focus_exited.connect(_lost_focus)
	var clock: Clock
	if not windowed:
		clock = Clock.new(boot)
		root.add_child(clock)
	await _prepare_repair()
	if not windowed:
		clock.free()
	if failures.is_empty():
		await _restore_and_drag()
	if failures.is_empty():
		await _install_and_start()


## Independent headless route. Leave actor coordinates and the clock to
## the normal Boot frame loop. Collect resin first and press just one seal.
func _walk_from_spawn() -> void:
	test_root = Paths.batch("core_start_walk")
	print("Core start walk: ", test_root)
	await _enter(true)
	if world == null:
		return
	var m: Opening = world.model
	await _walk_to(-4.0)
	await _key(KEY_F)
	expect(m.bag == {"resin": 3} and world.journey.stage == Stage.GATHER, "resin first")
	await _walk_to(-12.0)
	await _key(KEY_F)
	expect(m.bag == {"resin": 3, "iron_scrap": 6} and world.journey.stage == Stage.CRAFT, "walk to scrap")
	await _key(KEY_I)
	await _key(KEY_ENTER)
	await _key(KEY_ESCAPE)
	expect(m.bag.get("seal") == 1 and world.journey.stage == Stage.REPAIR, "one portable craft")
	await _walk_to(-8.0)
	await _key(KEY_F)
	await _key(KEY_ENTER)
	await _key(KEY_F5)
	expect(world.journey.stage == Stage.ONLINE and m.core.repaired and boot.store.sequence == 2, "walk back, repair, save")
	await _enter(false)
	if world == null:
		return
	m = world.model
	expect(m.bag == {"iron_scrap": 4, "resin": 2} and m.core.repaired, "remaining raw materials after continue")
	expect(m.power_state().available_kw == 360 and not world.inventory.visible, "single seal powers core")
	var clock := Clock.new(boot)
	root.add_child(clock)
	await _key(KEY_F)
	expect(not world.inventory.confirm.visible, "no seal, no assembly")
	await _key(KEY_TAB)
	await _key(KEY_ENTER)
	await _key(KEY_TAB)
	expect(world.inventory.confirm.visible and m.crafted == 2, "replacement seal ready")
	await _key(KEY_ENTER)
	await _key(KEY_ESCAPE)
	expect(world.journey.stage == Stage.GRID and m.bag == {"iron_scrap": 2, "resin": 1}, "single-seal route assembled")
	await _key(KEY_B)
	await _key(KEY_ENTER)
	expect(world.journey.stage == Stage.INSTALL and m.grid_installed(), "grid built in world")
	await _walk_to(-27.0)
	await _walk_to(-9.0, true)
	await _key(KEY_B)
	expect(world.placement.active and world.target_label.text.contains("出口朝东"), "walked into build range")
	await _key(KEY_ENTER)
	await _key(KEY_F)
	await _wait_for_ore()
	await _key(KEY_F5)
	expect(boot.store.sequence == 3 and m.material_balance().balanced, "saved natural first ore")
	clock.free()


func _walk_to(goal: float, along_z := false) -> void:
	var axis := Vector3.AXIS_Z if along_z else Vector3.AXIS_X
	var direction := signf(goal - world.player.position[axis])
	var code := KEY_A if direction < 0 else KEY_D
	if along_z:
		code = KEY_W if direction < 0 else KEY_S
	var deadline := Time.get_ticks_msec() + 11000
	for down in [true, false]:
		var key := InputEventKey.new()
		key.physical_keycode = code
		key.keycode = code
		key.pressed = down
		Input.parse_input_event(key)
		await process_frame
		while down and (goal - world.player.position[axis]) * direction > 0.05 and Time.get_ticks_msec() < deadline:
			await process_frame
	expect(absf(goal - world.player.position[axis]) < 0.5, "walked to %.1f" % goal)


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
	expect(world.toast_label.visible and world.toast_label.get_global_rect().end.x <= ui.global_position.x, "save message clears inventory")
	await _click(ui.confirm)
	await _key(KEY_ENTER)
	expect(m.core.repaired and m.power_state().available_kw == 360 and m.bag.seal == 2, "button and no duplicate")
	expect(world.target_label.text.count("F5") == 1, "single save prompt")
	await _shot("05-online")


func _restore_and_drag() -> void:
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
	expect(not ui.ghost.get_global_rect().intersects(ui.summary.get_global_rect()), "repair drag clears diagnosis")
	await _shot("06-repair")
	_release(ui.sources[0])
	_release(ui.sources[0])
	await _key(KEY_ENTER)
	expect(ui.visible and not ui.confirm.visible and m.core.repaired and m.bag == {"seal": 2}, "drop exactly one")
	expect(world.journey.stage == Stage.ONLINE and not world.completion_panel.visible, "no factory completion")
	expect(m.power_state().available_kw == 360 and m.material_balance().balanced, "actual grid and materials")
	await _key(KEY_TAB)
	expect(ui.confirm.visible and ui.device_id == m.core.id and ui.confirm.text.contains("装配"), "repair to assembly with spare")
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
	ui = world.inventory
	expect(not world.placement.active and world.model.entities.size() == 1 and world.model.bag.seal == 2, "no automatic assembly")
	expect(ui.confirm.visible and ui.confirm.text.contains("装配采集器"), "explicit assembly quote")
	await _shot("08-assembly")
	await _click(ui.confirm)
	await _key(KEY_ENTER)
	expect(not ui.confirm.visible and world.model.bag == {"seal": 1}, "only one debit")
	await _shot("08-assembled")
	await _key(KEY_ESCAPE)
	expect(world.journey.stage == Stage.GRID and world.inventory_label.text.contains("采集器 ×1"), "one available kit")


func _install_and_start() -> void:
	await _key(KEY_B)
	var m: Opening = world.model
	expect(world.placement.active and world.placement.overview and m.entities.size() == 1, "grid preview only")
	await create_timer(0.6).timeout
	for point in world.placement.focus_points():
		var pos: Vector2 = world.camera.unproject_position(point)
		expect(root.get_visible_rect().has_point(pos), "junction in overview")
	expect(world.target_label.text.contains("半径 6 格"), "coverage explained")
	var zoom: float = world.camera_distance
	await _mouse(Vector2(500, 410), MOUSE_BUTTON_WHEEL_UP)
	expect(world.camera_distance == zoom, "overview preserves walk zoom")
	await _shot("09-grid")
	await _mouse(world.camera.unproject_position(Vector3(-23.5, 0, -4.5)))
	expect(world.placement.active and world.toast_label.text.contains("节点或核心"), "wire is not a node")
	await _key(KEY_ESCAPE)
	expect(not world.placement.active and m.kits.power_junction == 12, "cancel grid")
	await _key(KEY_B)
	await _key(KEY_F5)
	await _enter(false)
	if world == null:
		return
	m = world.model
	expect(not world.placement.active and not m.grid_installed() and m.kits.collector == 3, "only pending kit restored")
	await _key(KEY_B)
	await create_timer(0.5).timeout
	await _mouse(world.camera.unproject_position(Vector3(-23.5, 0, -9.5)))
	expect(m.grid_installed() and m.kits.power_junction == 6 and world.journey.stage == Stage.INSTALL, "commit six")
	await _shot("09-route")
	await _key(KEY_B)
	expect(not world.placement.active, "no remote mine construction")
	await _move(-27, -11)
	await _key(KEY_B)
	await _key(KEY_ENTER)
	expect(world.placement.active and world.target_label.text.contains("工程师") and m.kits.collector == 3, "actor blocks site")
	await _shot("10-blocked")
	await _move(-27, -9)
	expect(world.target_label.text.contains("出口朝东"), "moving clear revalidates")
	world._notification(MainLoop.NOTIFICATION_APPLICATION_FOCUS_OUT)
	expect(not world.placement.active and m.kits.collector == 3, "focus loss cancels mine preview")
	await _key(KEY_B)
	await _move(-27, -5)
	expect(not world.placement.active and m.kits.collector == 3, "leaving cancels preview")
	await _move(-29, -11)
	await _key(KEY_B)
	await _mouse(Vector2(40, 470))
	expect(world.placement.active and m.entity_at(Line.MINE).is_empty(), "missed click is not a placement")
	await _mouse(Vector2(40, 470), MOUSE_BUTTON_RIGHT)
	expect(not world.placement.active and m.kits.collector == 3, "right click cancels")
	await _key(KEY_B)
	await _shot("11-site")
	await _mouse(world.camera.unproject_position(Vector3(-27, 0, -11)))
	expect(world.journey.stage == Stage.MINE and m.kits.collector == 2 and not world.placement.active, "place by click")
	if m.entity_at(Line.MINE).is_empty():
		return
	_check_port(m.entity_at(Line.MINE), "output_0", Vector2i.RIGHT, false)
	await _key(KEY_F5)
	await _enter(false)
	if world == null:
		return
	m = world.model
	expect(not m.entity_at(Line.MINE).enabled and m.outlet_ore() == 0, "dormant after continue")
	await _shot("12-installed")
	await _key(KEY_F)
	await _wait_for_ore()
	await _key(KEY_F5)
	expect(boot.store.sequence == 7 and not world.completion_panel.visible, "first ore saved explicitly")
	await _shot("13-ore")
	await _enter(false)
	if world == null:
		return
	expect(world.journey.stage == Stage.FIRST_ORE and world.model.outlet_ore() == 1, "continue without duplicate")
	expect(world.model.bag == {"seal": 1} and not world.model.started(), "no extra debit, no feed")


func _wait_for_ore() -> void:
	var m: Opening = world.model
	expect(world.journey.stage == Stage.EXTRACT and m.outlet_ore() == 0, "start alone does not award ore")
	var deadline := Time.get_ticks_msec() + 3000
	while m.outlet_ore() == 0 and Time.get_ticks_msec() < deadline:
		await process_frame
	expect(m.outlet_ore() == 1 and m.generated == 1 and world.journey.stage == Stage.FIRST_ORE, "real first ore")
	expect(world.target_label.text.contains("尚未接带") and world.power_label.text.contains("出口铁矿  1"), "ore and explanation")
	expect(world.cargo_lights.size() == 1 and world.cargo_lights[0].light.visible, "ore visible at outlet")
	expect(not world.completion_panel.visible and m.entities.size() == 8 and not m.started(), "no third batch")
