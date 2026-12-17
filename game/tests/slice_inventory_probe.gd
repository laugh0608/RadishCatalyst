extends "res://tests/slice_scene_probe.gd"

## Boot + synthetic input. Only the isolated probe moves the actor and advances time.
const Bag := preload("res://scripts/world/slice_inventory.gd")
var ui: Bag


func _run() -> void:
	test_root = Paths.batch("inventory_scene")
	print("Inventory Boot: ", test_root)
	if DisplayServer.get_name() != "headless":
		root.mode = Window.MODE_WINDOWED
		root.size = Vector2i(1920, 1080)
		shots = test_root.path_join("shots")
		if DirAccess.make_dir_recursive_absolute(shots) != OK:
			push_error("Cannot create isolated screenshot directory")
			quit(2)
			return
	create_timer(45).timeout.connect(func():
		push_error("Inventory probe timed out")
		quit(2)
	)
	await _enter(true)
	if world == null or not failures.is_empty():
		quit(1)
		return
	if not shots.is_empty():
		root.focus_exited.connect(func():
			push_error("Lost focus, stopping inventory probe")
			quit(2)
		)
	ui = world.inventory
	await _key(KEY_I)
	expect(ui.visible and not ui.device.visible and not ui.confirm.visible, "independent bag")
	await _key(KEY_B)
	await _key(KEY_ENTER)
	expect(ui.visible and not world.placement.active and not world.model.started(), "no world command")
	await _key(KEY_I)
	await _key(KEY_F)
	await _move(-29, -11)
	await _key(KEY_F)
	await _move(-7.5, 16.5)
	await _key(KEY_B)
	await _key(KEY_LEFT)
	await _key(KEY_ENTER)
	await _move(-10, 21)
	await _key(KEY_F)
	expect(ui.visible and not ui.confirm.visible and ui.detail.text.contains("等待"), "waiting for first plate")
	if not ui.visible:
		quit(1)
		return
	world.model.advance(115)
	ui.refresh()
	expect(ui.quantity == Line.PLATES and ui.device_id == world.model.core.id, "available after arrival")
	await _key(KEY_LEFT)
	world.model.advance(9)
	ui.refresh()
	expect(ui.quantity == 3, "future production cannot increase a pending quantity")
	# A competing model operation can invalidate the amount before release.
	_hold(ui.sources[0], ui.backpack)
	var core_id: int = world.model.core.id
	expect(world.model.move_plates(core_id, false, 2).ok, "stock changed in flight")
	_release(ui.backpack)
	expect(world.model.bag.get("metal_plate") == 2 and ui.route.text.contains("未转移"),
		"refuse stale amount without partial transfer")
	expect(world.model.move_plates(core_id, true, 2).ok, "restore prior stock")
	ui.refresh()
	await _mouse(_center(ui.sources[0]))
	await _key(KEY_LEFT)
	_check_ports()
	await _shot("01-core")
	await _drag(ui.sources[0], ui.device)
	expect(world.model.bag.is_empty(), "same side")
	await _drag(ui.sources[0], world.target_label)
	expect(ui.visible and world.model.bag.is_empty(), "drop outside panel")
	_hold(ui.sources[0], ui.backpack)
	await _key(KEY_ESCAPE)
	_release(ui.backpack)
	expect(ui.visible and world.model.bag.is_empty() and not ui.ghost.visible, "cancel drag")
	_hold(ui.sources[0], ui.backpack)
	ui._notification(Node.NOTIFICATION_WM_MOUSE_EXIT)
	_release(ui.backpack)
	expect(world.model.bag.is_empty() and not ui.ghost.visible, "pointer exit cancels")
	_hold(ui.sources[0], ui.close_button)
	_release(ui.close_button)
	expect(ui.visible and world.model.bag.is_empty(), "no click through")
	_hold(ui.sources[0], ui.backpack)
	expect(ui.ghost.visible and ui.ghost_count.text == "3", "lift three")
	await _shot("02-drag")
	_release(ui.backpack)
	await _key(KEY_ENTER)
	expect(world.model.bag.get("metal_plate") == 3 and ui.selected == null, "release once")
	await _mouse(_center(ui.carried[0]))
	await _click(ui.minus)
	await _key(KEY_LEFT)
	await _drag(ui.carried[0], ui.sources[0])
	expect(world.model.bag.get("metal_plate") == 2 and ui.route.text.contains("存回"), "return one by drag")
	_hold(ui.sources[0], ui.backpack)
	expect(ui.ghost.visible, "pending drag before save")
	await _key(KEY_F5)
	expect(boot.store.sequence == 2, "save while open")
	await _enter(false)
	if world == null:
		quit(1)
		return
	ui = world.inventory
	expect(not ui.visible and world.model.bag.get("metal_plate") == 2, "only committed inventory survives")
	await _check_full_stack()
	# Replay the saved partial pickup to test quantity selection and buttons.
	await _enter(false)
	if world == null:
		quit(1)
		return
	ui = world.inventory
	await _key(KEY_I)
	await _mouse(_center(ui.carried[0]))
	expect(not ui.confirm.visible and ui.detail.text.contains("每包"), "read-only independent bag")
	world._notification(MainLoop.NOTIFICATION_APPLICATION_FOCUS_OUT)
	expect(ui.visible and ui.selected == ui.carried[0] and not ui.confirm.visible, "standalone bag survives focus loss")
	await _shot("03-backpack")
	await _key(KEY_ESCAPE)
	await _move(-12.1, 23)
	expect(world.journey.inventory_targets().size() == 2, "both devices reachable")
	await _key(KEY_F)
	var press: Dictionary = world.model.entity_at(Line.PRESS)
	expect(ui.device_id == press.id and ui.quantity == 2, "press preferred with plates")
	_check_ports()
	await _key(KEY_LEFT)
	await _key(KEY_TAB)
	expect(ui.device_id == world.model.core.id and ui.quantity == 2, "tab discards draft")
	await _click(ui.switch_button)
	expect(ui.device_id == press.id, "mouse switches back")
	await _key(KEY_LEFT)
	_hold(ui.carried[0], ui.sources[0])
	world._notification(MainLoop.NOTIFICATION_APPLICATION_FOCUS_OUT)
	_release(ui.sources[0])
	expect(ui.visible and ui.device_id == press.id and ui.selected == ui.carried[0] and ui.quantity == 1,
		"focus preserves press and partial selection")
	expect(not ui.ghost.visible and world.model.plates_fed() == 0, "release after focus loss does not feed")
	await _shot("03-focus-return")
	_hold(ui.confirm, ui.confirm)
	ui.refresh()
	expect(press.input.get("metal_plate", 0) == 0, "press without release")
	_release(ui.confirm)
	await process_frame
	expect(press.input.get("metal_plate") == 1 and ui.process_state.text.contains("还缺 1"), "one plate waiting")
	await _shot("04-partial")
	await _drag(ui.sources[0], ui.backpack)
	expect(world.model.plates_fed() == 1 and world.model.bag.metal_plate == 1, "cannot pull out queued plates")
	await _drag(ui.carried[0], ui.summary)
	expect(world.model.plates_fed() == 2, "drop onto machine background")
	expect(world.journey.stage == Stage.PLATES and world.model.plates_needed() == 2, "can replenish while in process")
	var tick: int = world.model.statistics.ticks
	var progress: float = press.progress
	await _key(KEY_B)
	# Key events consume render frames, which can both fall in the same 50 ms step.
	var deadline := Time.get_ticks_msec() + 1000
	while world.model.statistics.ticks == tick and Time.get_ticks_msec() < deadline:
		await process_frame
	print("Panel open: ticks %d -> %d, work %.2f -> %.2f" % [
		tick, world.model.statistics.ticks, progress, press.progress])
	expect(ui.visible and not world.placement.active, "no building while open")
	expect(world.model.statistics.ticks > tick and press.progress > progress, "production continues")
	if shots.is_empty():
		_check_production_feedback(press)
	await _key(KEY_TAB)
	_hold(ui.sources[0], ui.backpack)
	world._notification(MainLoop.NOTIFICATION_APPLICATION_FOCUS_OUT)
	_release(ui.backpack)
	expect(ui.visible and ui.selected == ui.sources[0] and ui.quantity == 2 and not ui.ghost.visible
		and world.model.bag.is_empty(), "core stays open without committing interrupted drag")
	if not shots.is_empty():
		root.size = Vector2i(1100, 720)
		await process_frame
		await process_frame
	expect(ui.device_id == world.model.core.id and ui.quantity == 2, "replenish at same spot")
	_check_ports()
	await _shot("05-refill")
	await _key(KEY_ENTER)
	await _key(KEY_TAB)
	expect(ui.device_id == press.id and ui.quantity == 2, "reloaded press")
	await _shot("06-press")
	_hold(ui.carried[0], ui.sources[0])
	expect(ui.ghost.visible and ui.detail.text.contains("松开投入组装机"), "second batch drag")
	await _shot("06-press-drag")
	_release(ui.sources[0])
	await _key(KEY_ENTER)
	expect(world.journey.stage == Stage.PROCESS and world.model.bag.is_empty(), "all four fed")
	await _shot("07-working")
	world.model.advance(25)
	await process_frame
	await process_frame
	ui.refresh()
	expect(not ui.visible and world.journey.stage == Stage.ASSEMBLE, "actual arrival unlocks assembly")
	await _move(-10, 21)
	await _key(KEY_F)
	expect(world.model.kits.refinery == 1 and world.model.material_balance().balanced, "craft once")
	print("Inventory scene probe: %d assertions, %d failures" % [checks, failures.size()])
	quit(0 if failures.is_empty() else 1)


func _check_full_stack() -> void:
	await _key(KEY_F)
	await _key(KEY_ENTER)
	await _key(KEY_ESCAPE)
	await _move(-14, 23)
	await _key(KEY_F)
	var m: Line = world.model
	var press := m.entity_at(Line.PRESS)
	expect(ui.visible and ui.device_id == press.id and ui.quantity == 4 and m.bag.get("metal_plate") == 4,
		"manual review setup: four carried, none fed")
	for invalid in [ui.sources[1], ui.sources[2], ui.sources[3], ui.backpack, ui.close_button]:
		await _drag(ui.carried[0], invalid)
		expect(ui.visible and m.plates_fed() == 0 and m.bag.get("metal_plate") == 4, "reject non-input drop")
	for what in [Node.NOTIFICATION_WM_MOUSE_EXIT, Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
		_hold(ui.carried[0], ui.sources[0])
		ui._notification(what)
		_release(ui.sources[0])
		expect(ui.visible and not ui.ghost.visible and ui.quantity == 4 and m.plates_fed() == 0,
			"exit cancels only the gesture")
	_hold(ui.carried[0], ui.sources[0])
	await _key(KEY_ESCAPE)
	_release(ui.sources[0])
	expect(ui.visible and m.plates_fed() == 0, "Escape cancels machine drop")
	_hold(ui.carried[0], ui.sources[0])
	ui.refresh()
	expect(ui.ghost.visible and ui.ghost_count.text == "4" and ui.detail.text.contains("松开投入组装机"),
		"drag into plate input")
	await _shot("03-press-four")
	_release(ui.sources[0])
	_release(ui.sources[0])
	await _key(KEY_ENTER)
	expect(m.bag.is_empty() and m.plates_fed() == 4 and m.material_balance().balanced
		and ui.route.text.contains("已投入组装机"), "full drop commits once")
	await _shot("03-fed-four")


func _check_production_feedback(press: Dictionary) -> void:
	# Missing carriers and a blocked output are not normal states of the
	# starter supply. Exercise these labels on copies without changing stock.
	var queued := press.duplicate(true)
	queued.processing = false
	queued.invested = {}
	queued.input = {"metal_plate": Line.PER_PACK}
	expect(ui._production(queued).contains("等待载体"), "missing automatic carrier")
	queued.output = {"construction_pack": 1}
	expect(ui._production(queued).contains("等待出口"), "output still blocked")
	var m: Line = world.model
	var work: float = press.progress
	var batch: int = press.active_batch
	m.automatic_power = false
	expect(m.disconnect_power(press.power_node_id, press.id).ok, "isolated power fault")
	m.advance(1)
	ui.refresh()
	expect(press.progress == work and ui.process_state.text.contains("本批暂停"), "suspended with power status")
	m.automatic_power = true
	m._refresh_automatic_power()
	m.advance(0.5)
	ui.refresh()
	expect(press.progress > work and press.active_batch == batch and ui.process_state.text.contains("加工中"),
		"resumes original batch")


func _check_ports() -> void:
	var original: float = world.camera_distance
	for zoom in [16, 21, 28]:
		world.camera_distance = zoom
		world._update_camera(0, true)
		for unit in [world.model.core, world.model.entity_at(Line.PRESS)]:
			var node: Node3D = world.device_nodes[unit.id]
			var arrows := node.find_children("Flow", "Node3D", true, false)
			expect(not arrows.is_empty(), "ports present")
			for arrow in arrows:
				var point: Vector2 = world.camera.unproject_position(arrow.global_position)
				expect(root.get_visible_rect().has_point(point) and not ui.get_global_rect().has_point(point),
					"visible port %s at %s, zoom %d" % [arrow.get_path(), point, zoom])
	world.camera_distance = original
	world._update_camera(0, true)
	world._update_marker()
	expect(not world.marker.visible and world.inventory_labels[ui.device_id].font_size == 54, "highlight follows selected device")


func _center(control: Control) -> Vector2:
	return control.get_global_rect().get_center()


func _hold(slot: Control, destination: Control) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.button_mask = MOUSE_BUTTON_MASK_LEFT
	event.pressed = true
	event.position = _center(slot)
	root.push_input(event, true)
	var motion := InputEventMouseMotion.new()
	motion.button_mask = MOUSE_BUTTON_MASK_LEFT
	motion.position = _center(destination)
	root.push_input(motion, true)


func _release(destination: Control) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = _center(destination)
	root.push_input(event, true)


func _drag(slot: Control, destination: Control) -> void:
	_hold(slot, destination)
	_release(destination)
	await process_frame
	await process_frame
