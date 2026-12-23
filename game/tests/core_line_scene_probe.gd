extends "res://tests/core_start_scene_probe.gd"

## Two accelerated Boot routes and a separate headless walk from spawn.
## No stock, building or shipment is injected.
func _run() -> void:
	await _run_routes("core_line_scene", "Core line")


func _run_routes(topic: String, label: String) -> void:
	core_start = true
	var windowed := DisplayServer.get_name() != "headless"
	print("execution_mode=", "window" if windowed else "headless", " skipped_screenshots=", not windowed)
	create_timer(100 if windowed else 60).timeout.connect(func():
		push_error("Core line scene timed out")
		quit(2)
	)
	for prepared in [false, true]:
		if windowed:
			root.mode = Window.MODE_WINDOWED
			root.size = Vector2i(1100, 720) if prepared else Vector2i(1920, 1080)
			await process_frame
			await process_frame
			if not prepared:
				var deadline := Time.get_ticks_msec() + 25000
				while not root.has_focus():
					if Time.get_ticks_msec() >= deadline:
						push_error("No initial window focus")
						quit(2)
						return
					await process_frame
				root.focus_exited.connect(_lost_focus)
		test_root = Paths.batch(topic)
		print(label, " Boot: ", test_root, " prepared=", prepared, " window=", root.size)
		if windowed:
			shots = test_root.path_join("shots")
			if DirAccess.make_dir_recursive_absolute(shots) != OK:
				expect(false, "Cannot create isolated screenshots")
				break
		await _enter(true)
		if world == null:
			break
		var clock: Clock
		if not windowed:
			clock = Clock.new(boot)
			root.add_child(clock)
		await _from_yard(prepared)
		if failures.is_empty():
			await _to_trunk(prepared)
		if not windowed:
			clock.free()
		if failures.is_empty():
			await _to_core(prepared)
		if not failures.is_empty():
			break
	if not windowed and topic == "core_line_scene" and failures.is_empty():
		await _walk_from_spawn()
		if failures.is_empty():
			await _walk_to_furnace()
	print("%s Boot: %d assertions, %d failures" % [label, checks, failures.size()])
	quit(0 if failures.is_empty() else 1)


## Continue the single-seal walk with real movement and factory time. Measure
## only the interval from opening the bag to closing the assembly result.
func _walk_to_furnace() -> void:
	await _walk_to(-6.5, true)
	await _key(KEY_B)
	await _key(KEY_ENTER)
	expect(world.journey.stage == Stage.FURNACE_FRAME, "walked to splitter with material for one seal")
	if not failures.is_empty():
		return
	var pos: Vector3 = world.player.position
	var clock := Clock.new(boot)
	root.add_child(clock)
	await process_frame
	await _key(KEY_I)
	await _key(KEY_ENTER)
	await _key(KEY_TAB)
	await _key(KEY_ENTER)
	await _key(KEY_ESCAPE)
	expect(clock.elapsed_ms > 0 and clock.totals.walk == 0 and world.player.position == pos, "stationary assembly")
	print("Portable furnace at ", pos, " walk_ms=", clock.totals.walk)
	clock.free()
	await _key(KEY_F5)
	expect(boot.store.sequence == 4 and world.model.kits.refinery == 1, "save furnace before installation")
	await _enter(false)
	if world == null:
		return
	var m: Opening = world.model
	expect(world.player.position.is_equal_approx(pos) and not world.inventory.visible, "continue at splitter")
	expect(world.journey.stage == Stage.PRIMARY and m.bag.is_empty() and m.kits.refinery == 1, "only the kit restored")
	await _key(KEY_B)
	expect(not world.placement.active, "no remote furnace placement")
	await _walk_to(3.5, true)
	await _walk_to(-22.5)
	await _key(KEY_B)
	await _key(KEY_ENTER)
	expect(world.journey.stage == Stage.TRUNK and m.kits.refinery == 0, "walk to install restored furnace")
	expect(m.material_balance().balanced, "balanced after installation")
	if failures.is_empty():
		await _walk_to_press_materials()


func _walk_to_press_materials() -> void:
	await _walk_to(2.5, true)
	await _walk_to(-21.5)
	await _key(KEY_F)
	await _key(KEY_F)
	await _key(KEY_I)
	await _key(KEY_ENTER)
	await _key(KEY_TAB)
	expect(world.inventory.confirm.text.contains("装配组装机"), "press available before trunk")
	await _key(KEY_F5)
	expect(boot.store.sequence == 5 and world.inventory.visible, "save with pending portable quote")
	await _enter(false)
	if world == null:
		return
	var m: Opening = world.model
	expect(not world.inventory.visible and m.bag == {"seal": 1} and m.kits.assembler == 0, "quote not committed")
	await _key(KEY_I)
	await _key(KEY_TAB)
	await _key(KEY_ENTER)
	expect(world.inventory.guidance.text.contains("出板干线"), "trunk before installation")
	await _key(KEY_F5)
	expect(boot.store.sequence == 6 and m.kits.assembler == 1, "save with press result open")
	await _enter(false)
	if world == null:
		return
	m = world.model
	expect(not world.inventory.visible and m.kits.assembler == 1 and m.bag.is_empty(), "press kit without draft")
	expect(world.journey.stage == Stage.TRUNK and m.material_balance().balanced, "trunk still required")


func _from_yard(prepared: bool) -> void:
	var m: Opening = world.model
	await _move(-12.5, 20)
	await _key(KEY_F)
	await _move(-3.5, 20)
	await _key(KEY_F)
	await _move(-8, 20.5)
	await _key(KEY_I)
	if prepared:
		await _key(KEY_RIGHT)
		await _key(KEY_RIGHT)
	await _key(KEY_ENTER)
	await _key(KEY_TAB)
	await _key(KEY_ENTER)
	expect(m.core.repaired, "repair by keyboard")
	ui = world.inventory
	if prepared:
		await _key(KEY_TAB)
		expect(ui.device_id == m.core.id and ui.device_name.text == "核心装配", "nearby assembly remains available")
	else:
		await _key(KEY_ESCAPE)
		await _move(-16, 18)
		await _key(KEY_I)
		await _key(KEY_TAB)
		expect(ui.device_id == 0 and not ui.confirm.visible and ui.detail.text.contains("还需"), "missing seal explained")
		await _key(KEY_ENTER)
		expect(not m.collector_assembled() and m.crafted == 1, "cannot assemble from raw materials")
		await _key(KEY_TAB)
		await _key(KEY_ENTER)
		await _key(KEY_TAB)
		expect(ui.device_id == 0 and ui.device_name.text == "随身装配" and ui.confirm.text.contains("采集器"), "portable collector")
		await _shot("00b-collector")
	await _key(KEY_ENTER)
	await _key(KEY_ENTER)
	expect(m.collector_assembled() and not m.frame_assembled("refinery"), "second enter never buys furnace")
	await _shot("01-choice")
	if prepared:
		await _key(KEY_TAB)
		expect(world.inventory.confirm.text.contains("装配主炉"), "separate main furnace quote")
		await _shot("02-furnace")
		await _key(KEY_ENTER)
	await _key(KEY_ESCAPE)
	expect(m.frame_assembled("refinery") == prepared, "optional early furnace")
	if not prepared:
		await _key(KEY_B)
		expect(not world.placement.active and not m.grid_installed(), "no remote wiring")
		await _move(-8, 20.5)
	await _key(KEY_B)
	await _key(KEY_ENTER)
	if not prepared:
		await _west_materials()
	await _move(-29, -11)
	await _key(KEY_B)
	await _key(KEY_ENTER)
	await _key(KEY_F)
	await _wait_for_ore()
	if not prepared:
		m.advance(11.35)
		expect(m.outlet_ore() == 12 and m.craft_limit() == 2, "all four sites, accumulated ore")
		if DisplayServer.get_name() == "headless":
			expect(m.set_device_enabled(m.entity_at(Line.MINE).id, false).ok, "pause after extraction")
			await process_frame
			await process_frame
			expect(world.journey.stage == Stage.MINE, "restart offered")
			await _key(KEY_F)
			expect(world.journey.stage == Stage.FIRST_ORE and m.outlet_ore() >= 12, "restart without losing ore")
	await _shot("03-fork-goal")


func _west_materials() -> void:
	await _move(-20.5, 3.5)
	await _key(KEY_F)
	await _move(-21.5, 1.5)
	await _key(KEY_F)
	expect(world.model.collected.size() == 4, "west salvage and resin")


func _preview(label: String) -> void:
	await _key(KEY_B)
	expect(world.placement.active, "preview " + label)
	await create_timer(0.55).timeout
	for point in world.placement.focus_points():
		expect(root.get_visible_rect().has_point(world.camera.unproject_position(point)), "visible " + label)
	await _shot(label)


func _to_trunk(prepared: bool) -> void:
	var m: Opening = world.model
	await _move(-25.5, -6.5)
	await _key(KEY_B)
	await _key(KEY_ENTER)
	expect(world.placement.active and m.kits.belt == 256 and world.target_label.text.contains("工程师"), "occupied splitter")
	await _shot("04-blocked")
	await _move(-26.5, -6.5)
	await _key(KEY_ESCAPE)
	expect(not world.placement.active and m.kits.belt == 256, "cancel whole ore group")
	await _preview("05-ore-line")
	await _mouse(world.camera.unproject_position(Vector3(-25.5, 0, -6.5)))
	expect(m.kits.belt == 229 and not world.placement.active, "commit by clicking splitter")
	if not failures.is_empty():
		return
	if not prepared:
		expect(world.journey.stage == Stage.FURNACE_FRAME and not world.marker.visible, "craft existing materials first")
		var pos: Vector3 = world.player.position
		await _key(KEY_I)
		await _key(KEY_RIGHT)
		await _key(KEY_ENTER)
		await _click(ui.switch_button)
		await _key(KEY_RIGHT)
		expect(ui.device_id == 0 and ui.quantity == 1 and not ui.plus.visible, "single portable frame by mouse")
		await _key(KEY_ESCAPE)
		expect(m.bag == {"seal": 2} and m.kits.refinery == 0, "cancel without debit")
		expect(not world.marker.visible and world.target_label.text.contains("随身装配主炉"), "no return to core")
		await _key(KEY_I)
		await _key(KEY_TAB)
		expect(ui.device_id == 0 and ui.confirm.text.contains("装配主炉"), "portable furnace at splitter")
		await _shot("06-late-frame")
		await _click(ui.confirm)
		await _key(KEY_ENTER)
		expect(m.bag == {"seal": 1} and m.kits.assembler == 0, "repeat does not use last seal")
		await _key(KEY_TAB)
		expect(ui.device_name.text == "随身合成" and not ui.switch_button.visible, "no remote stock or early press")
		await _key(KEY_ESCAPE)
		expect(world.player.position == pos, "no walking during furnace assembly")
	expect(world.journey.stage == Stage.PRIMARY and m.kits.refinery == 1, "main furnace ready")
	await _move(-22.5, 3.5)
	await _preview("07-primary")
	await _key(KEY_ENTER)
	expect(world.journey.stage == Stage.TRUNK, "primary before output")
	await _key(KEY_B)
	world._notification(MainLoop.NOTIFICATION_APPLICATION_FOCUS_OUT)
	expect(not world.placement.active and m.kits.belt == 229, "lost focus cancels output")
	await _preview("08-trunk")
	await _key(KEY_ENTER)
	expect(world.journey.stage == Stage.RETURN and m.kits.belt == 201, "output to open end")
	if prepared:
		expect(world.target_label.text.contains("备组装机密封件"), "remind about the last seal")
		await _west_materials()
		await _key(KEY_I)
		await _key(KEY_ENTER)
		await _key(KEY_ESCAPE)
	expect(m.crafted == 4 and m.bag == {"seal": 1}, "all seals accounted for")
	for i in 180:
		if m.completed > 0:
			break
		m.advance(0.25)
	await process_frame
	expect(m.completed == 1 and not m.core.items.has("metal_plate"), "first plate moving, not received")
	await _move(-21, 3.5)
	await _shot("09-transit")
	await _key(KEY_F5)
	expect(boot.store.sequence == 2, "save first plate in transit")


func _place_press(portable := false) -> void:
	if portable:
		await _key(KEY_I)
		await _key(KEY_TAB)
		expect(world.inventory.device_id == 0 and world.inventory.device_name.text == "随身装配", "press by furnace")
	else:
		await _key(KEY_F)
		expect(world.inventory.device_id == world.model.core.id, "press by core")
	expect(world.inventory.confirm.visible and world.inventory.confirm.text.contains("装配组装机"), "press quote")
	await _shot("10-press-frame")
	await _key(KEY_ENTER)
	await _key(KEY_ENTER)
	expect(world.model.kits.assembler == 1 and world.model.bag.is_empty(), "one press only")
	await _key(KEY_ESCAPE)
	await _move(-14.5, 23.5)
	await _preview("11-press")
	await _key(KEY_ENTER)
	expect(world.model.entity_at(Line.PRESS).get("type") == "assembler", "installed with both service belts")


func _to_core(prepared: bool) -> void:
	await _enter(false)
	if world == null:
		return
	var clock: Clock
	if DisplayServer.get_name() == "headless":
		clock = Clock.new(boot)
		root.add_child(clock)
	var m: Opening = world.model
	expect(world.journey.stage == Stage.RETURN and m.completed == 1 and m.bag == {"seal": 1}, "restore transit")
	if prepared:
		await _place_press(true)
		expect(world.journey.stage == Stage.RETURN and not m.line_complete(), "press before return")
	await _move(-6.5, 16.5)
	await _key(KEY_B)
	await _key(KEY_LEFT)
	await _key(KEY_LEFT)
	await _key(KEY_DOWN)
	await _key(KEY_DOWN)
	expect(world.placement.routing and world.placement.route.corner == Vector2i(-9, 19), "select return")
	await _shot("12-return")
	await _key(KEY_ENTER)
	expect(m.connected_corner() == Vector2i(-9, 19) and not m.line_complete(), "route alone is not receipt")
	if failures.is_empty():
		await _at_core(m, prepared)
	if clock != null:
		clock.free()
	if failures.is_empty():
		await _enter(false)
		if world != null:
			_check_continued()


func _receive_and_install(m: Opening, prepared: bool) -> void:
	if not failures.is_empty():
		return
	for i in 180:
		if m.core.items.has("metal_plate"):
			break
		m.advance(0.25)
	await _move(-8, 20.5)
	expect(m.core.items.get("metal_plate") == 1 and not m.started(), "actual first receipt")
	if not prepared:
		expect(world.journey.stage == Stage.PRESS_FRAME, "receive before press")
		await _place_press()
		await _move(-8, 20.5)
	expect(world.journey.stage == Stage.LINE_READY and m.line_complete(), "ready only after receipt and construction")


func _at_core(m: Opening, prepared: bool) -> void:
	await _receive_and_install(m, prepared)
	await _shot("13-received")
	await _key(KEY_F)
	expect(world.inventory.confirm.visible and not m.started() and m.bag.is_empty(), "opening stock does not send")
	expect(world.inventory.process_state.text.contains("金属板 ×1"), "actual warehouse quantity")
	await _shot("14-stock")
	await _key(KEY_ESCAPE)
	expect(not m.started() and m.core.items.porous_carrier == 2 and m.bag.is_empty(), "cancel feed")
	await _key(KEY_F5)
	expect(boot.store.sequence == 3 and world.target_label.text.contains("本段已保存"), "save receipt")
	await _shot("15-saved")


func _check_continued() -> void:
	var m: Opening = world.model
	expect(m.line_complete() and m.material_balance().balanced and not m.started(), "restore line before feed")
	expect(m.supply_id == Opening.Start.SUPPLY and m.core.items.porous_carrier == 2 and m.kits.belt == 187, "unchanged supply and cost")
	expect(world.journey.stage == Stage.LINE_READY and not world.completion_panel.visible, "no v5 completion")
	expect(world.target_label.text.contains("本段已保存"), "saved milestone restored")
