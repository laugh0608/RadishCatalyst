extends SceneTree

const BootScene := preload("res://scenes/boot/Boot.tscn")
const Stage := preload("res://scripts/world/factory_journey.gd").Stage
const Line := preload("res://scripts/core/first_run_model.gd")
const Paths := preload("res://tests/probe_paths.gd")
var failures: Array[String] = []
var checks := 0
var test_root := ""
var shots := ""
var boot
var world


func _init() -> void:
	call_deferred("_run")


func expect(condition: bool, label: String) -> void:
	checks += 1
	if not condition:
		failures.append(label)
		push_error(label)


func _run() -> void:
	test_root = Paths.batch("slice_scene")
	print("Probe saves: ", test_root)
	create_timer(50).timeout.connect(func():
		push_error("Scene probe timed out")
		quit(2)
	)
	await _enter_prebuilt()
	if world == null:
		quit(1)
		return
	expect(world.model != null and world.player != null and world.hud != null, "model, player and hud")
	expect(world.device_nodes.size() == world.model.entities.size(), "node count")
	expect(world.journey.stage == Stage.FEED, "initial core objective")
	await _shot("01-core")
	await _key(KEY_F)
	expect(world.journey.stage == Stage.MINE, "feed opened")
	await _move(-15.8, 26.6)
	world.model.advance(1.4)
	await _shot("01-carriers")
	await _move(-29, -11)
	await _shot("02-mine")
	await _key(KEY_F)
	expect(world.journey.stage == Stage.RETURN, "mine enabled, return belt still open")
	expect(world.model.entity_at(Line.MINE).enabled, "collector state")
	await _return_belt()
	if world == null or not failures.is_empty():
		quit(1)
		return
	world.model.advance(20)
	await _move(-23, 3)
	await _shot("03-iron")
	await _move(-10, 21)
	expect(world.model.core.items.get("metal_plate", 0) >= 4, "four plates available")
	await _transfer_plates()
	expect(world.journey.stage == Stage.CARRY, "withdraw exactly four")
	expect(world.marker.visible, "point to the press from the core")
	await _shot("03-carry")
	await _move(-14, 23)
	expect(not world.marker.visible and world.prompt_label.text.contains("投入"), "handoff prompt leaves ports clear")
	await _shot("04-press")
	await _transfer_plates()
	expect(world.journey.stage == Stage.PROCESS, "assembly started")
	world.model.advance(25)
	await _move(-10, 21)
	expect(world.journey.stage == Stage.ASSEMBLE, "packs delivered")
	await _key(KEY_F)
	expect(world.journey.stage == Stage.START and world.model.kits.refinery == 1, "kit paid")
	await _move(-10.5, -8.2)
	await _key(KEY_F)
	expect(world.journey.stage == Stage.BUILD, "generator enabled")
	await _key(KEY_F5)
	expect(boot.store.sequence == 3, "saved before expansion")
	await _enter(false)
	if world == null:
		quit(1)
		return
	expect(world.journey.stage == Stage.BUILD and world.model.kits.refinery == 1, "continue before expansion")
	expect(world.model.connected_corner() == Vector2i(-9, 19), "return survives save before expansion")
	expect(world.player.position.is_equal_approx(Vector3(-10.5, 0, -8.2)), "position restored")
	await _key(KEY_B)
	expect(world.placement.active, "preview")
	expect(world.placement.west.material_override.albedo_color.is_equal_approx(Color("e0a23acc")), "amber inlet preview")
	expect(world.placement.east.material_override.albedo_color.is_equal_approx(Color("46c8c0cc")), "teal outlet preview")
	expect(world.placement.focus_points().size() >= 11, "both belt spans and the furnace are in the preview")
	expect(_guides_visible(), "show nearby flow during placement")
	await _key(KEY_ESCAPE)
	expect(not world.placement.active and world.model.kits.refinery == 1, "cancel retains kit")
	expect(_ordinary_view(), "cancel removes preview and restores the buildings")
	await _key(KEY_B)
	await _point(Line.INLET)
	expect(not world.placement.west.visible and not world.placement.east.visible
			and world.placement.ports.all(func(port): return not port.visible),
		"off-lane preview has no belt spans or floating port labels")
	await _shot("05-off-lane")
	await _point(Vector2i(-6, -7))
	expect(world.placement.west.visible and world.placement.east.visible,
		"unpowered site on the lane still shows both belt spans")
	await _shot("05-invalid")
	await _point(Vector2i(-6, -7), true)
	expect(world.model.kits.refinery == 1 and not world.model.first_expansion_placed, "invalid click")
	# Deliver hover and key press together. A real pointer event between
	# them would change the starting cell for the keyboard adjustment.
	_motion(_furnace_cursor(Line.DEFAULT_SITE))
	expect(world.placement.cell == Line.DEFAULT_SITE, "hover before key: %s" % world.placement.cell)
	await _key(KEY_LEFT)
	expect(world.placement.cell == Vector2i(-11, -7), "keyboard adjustment: %s" % world.placement.cell)
	expect(world.placement.west.visible and world.placement.ports.all(func(port): return port.visible),
		"valid preview restores port labels")
	await _shot("06-preview")
	await _point(Vector2i(-11, -7), true)
	expect(world.journey.stage == Stage.INPUT and world.model.first_expansion_placed, "mouse placement: %s / %s" % [world.placement.cell, world.toast_label.text])
	if not world.model.first_expansion_placed:
		quit(1)
		return
	expect(world.model.kits.refinery == 0, "placed once")
	var furnace: Dictionary = world.model.second_furnace()
	_check_port(furnace, "input_0", Vector2i.RIGHT, false)
	_check_port(furnace, "output_0", Vector2i.RIGHT, false)
	await _shot("07-install")
	await _key(KEY_F)
	expect(world.journey.stage == Stage.OUTPUT, "input belt")
	_check_port(furnace, "input_0", Vector2i.RIGHT, true)
	_check_port(furnace, "output_0", Vector2i.RIGHT, false)
	await _shot("07-input")
	await _key(KEY_F)
	expect(world.journey.stage == Stage.SHIP, "output belt")
	_check_port(furnace, "output_0", Vector2i.RIGHT, true)
	_check_port(furnace, "output_1", Vector2i.RIGHT, false)
	_check_port(world.model.entity_at(Line.TERMINAL), "input_0", Vector2i.RIGHT, true)
	for end in [Line.INLET, Line.OUTLET]:
		var belt: Dictionary = world.model.entity_at(end)
		var node: Node3D = world.device_nodes[belt.id]
		expect(world.sightlines.guides.any(func(guide): return guide.get_parent() == node and not guide.visible), "new belt has a hidden flow guide at %s" % end)
	world.model.advance(11)
	await _shot("08-output")
	world.model.advance(20)
	await _move(-16.5, -8.2)
	expect(world.journey.stage == Stage.LINK and world.model.shipped() > 0, "independent shipment")
	await _shot("09-link")
	await _key(KEY_F)
	expect(world.journey.stage == Stage.DONE, "completion")
	expect(world.completion_panel.visible and boot.store.sequence == 4, "completion panel and autosave")
	await _shot("10-done")
	await _click(world.save_button)
	expect(not world.completion_panel.visible and boot.store.sequence == 5, "save and continue")
	var count: int = world.model.shipped()
	await _enter(false)
	if world == null:
		quit(1)
		return
	expect(world.journey.stage == Stage.DONE and not world.completion_panel.visible, "no repeated objective")
	expect(world.model.linked() and world.model.kits.refinery == 0, "no second charge")
	_check_port(world.model.second_furnace(), "output_0", Vector2i.RIGHT, true)
	expect(world.model.entity_at(Vector2i(-11, -7)).get("type") == "refinery", "installed device restored")
	world.model.advance(20)
	expect(world.model.shipped() > count and world.model.material_balance().balanced, "north line still operating")
	await _shot("11-continue")
	await _move(-11, -10)
	await _key(KEY_F)
	expect(not world.model.entity_at(Line.GENERATOR).enabled and world.target_label.text.contains("由核心供电"), "switched to core")
	expect(world.prompt_label.text.contains("启动发电"), "idle generator can restart")
	await _key(KEY_F)
	expect(world.target_label.text.contains("可关闭发电机"), "active generator can conserve fuel")
	world.model.advance(310, 6400)
	await process_frame
	await process_frame
	expect(world.model.seconds_left() == 0 and world.target_label.text.contains("由核心供电"), "empty generator on core power")
	expect(world.prompt_label.text.contains("电芯耗尽"), "no switch for depleted cells")
	await _shot("12-depleted")
	print("Slice scene probe: %d assertions, %d failures" % [checks, failures.size()])
	quit(0 if failures.is_empty() else 1)


func _return_belt() -> void:
	var original: int = world.model.kits.belt
	await _key(KEY_B)
	expect(not world.placement.active and world.toast_label.text.contains("靠近"), "no remote preview")
	world.model.advance(108, 2400)
	await _move(-5.9, 16.5)
	expect(world.model.entity_at(Line.RETURN_HEAD).cargo == "metal_plate", "queued shipment")
	expect(world.prompt_label.text.contains("B") and not world.model.core.items.has("metal_plate"), "prompt at the head")
	await _shot("02a-queue")
	await _key(KEY_B)
	expect(world.placement.routing and not world.placement.furnace.visible and _guides_visible(), "only belt preview")
	world._update_camera(0.0, true)
	await _shot("02b-choice")
	await _key(KEY_ENTER)
	expect(world.placement.routing and world.model.kits.belt == original, "choose a route first")
	await _key(KEY_LEFT)
	await _key(KEY_DOWN)
	expect(world.placement.route.corner == Vector2i(-8, 18), "keyboard changes the bend")
	await _key(KEY_ESCAPE)
	expect(_ordinary_view() and world.model.kits.belt == original, "no charge on escape")
	_check_port(world.model.core, "input_2", Vector2i.DOWN, false)
	await _key(KEY_B)
	await _key(KEY_RIGHT)
	world._notification(MainLoop.NOTIFICATION_APPLICATION_FOCUS_OUT)
	await process_frame
	expect(not world.placement.active and _ordinary_view(), "no lingering placement after focus loss")
	await _key(KEY_B)
	await _key(KEY_LEFT)
	await _mouse(world.get_viewport().get_visible_rect().size * 0.5, MOUSE_BUTTON_RIGHT)
	expect(not world.placement.active and world.model.kits.belt == original, "right click cancels")
	await _key(KEY_B)
	await _key(KEY_B)
	expect(not world.placement.active and _ordinary_view(), "B cancels")
	await _key(KEY_B)
	await _move(-4.0, 16.5)
	expect(not world.placement.active, "walking away cancels")
	await _move(-5.9, 16.5)
	await _key(KEY_B)
	await _key(KEY_RIGHT)
	expect(world.placement.route.corner == Vector2i(-10, 17), "other keyboard inlet")
	await _key(KEY_F5)
	expect(boot.store.sequence == 2 and world.placement.routing, "save while previewing")
	await _enter(false)
	if world == null:
		return
	expect(world.journey.stage == Stage.RETURN and not world.placement.active and _ordinary_view(), "resume without ghost route")
	expect(world.model.kits.belt == original and world.model.entity_at(Line.RETURN_HEAD).cargo == "metal_plate", "stock and queue restored")
	await _key(KEY_B)
	world._update_camera(0.0, true)
	await _route_point(Vector2i(-7, 19), true)
	expect(world.placement.routing and world.model.kits.belt == original and world.target_label.text.contains("出料口"), "reject outlet click")
	await _shot("02c-outlet")
	await _route_point(Vector2i(-10, 21))
	world.camera_distance = 16
	world._update_camera(0.0, true)
	await process_frame
	await process_frame
	expect(world.placement.route.corner.y == 20, "stationary pointer follows the zoomed grid")
	await _key(KEY_UP)
	var chosen: Vector2i = world.placement.route.corner
	world.camera_distance = 28
	world._update_camera(0.0, true)
	await process_frame
	await process_frame
	expect(world.placement.route.corner == chosen, "keyboard selection survives zoom")
	var port: Vector2 = world.camera.unproject_position(Vector3(-7.5, 0.321, 22.35))
	await _aim(port, false)
	expect(world.placement.route.corner == Vector2i(-8, chosen.y), "direct inlet hover preserves the turn row")
	for zoom in [16, 28, 21]:
		world.camera_distance = zoom
		world._update_camera(0.0, true)
		await _route_point(Vector2i(-9, 19))
		expect(world.placement.route.corner == Vector2i(-9, 19), "mouse selection at %d" % zoom)
		expect(world.target_label.text.contains("7 段"), "updated cost at %d: %s" % [zoom, world.target_label.text])
		var pos: Vector2 = world.camera.unproject_position(Vector3(-9.5, 0.321, 22.35))
		expect(pos.y < root.get_visible_rect().size.y * 0.9, "inlets above prompts at %d" % zoom)
		await _shot("02d-route-%d" % zoom)
	await _route_point(Vector2i(-9, 19), true)
	expect(world.journey.stage == Stage.PLATES and _ordinary_view(), "mouse confirm exits placement")
	expect(world.model.connected_corner() == Vector2i(-9, 19) and world.model.kits.belt == original - 7, "pay for exactly seven belts")
	await _move(-10.5, 20.5)
	await _shot("02e-connected")
	await _key(KEY_B)
	expect(not world.placement.active and world.model.kits.belt == original - 7, "repeat cannot rebuild")


func _route_point(cell: Vector2i, confirm := false) -> void:
	var pos: Vector2 = world.camera.unproject_position(Vector3(cell.x + 0.5, 0.15, cell.y + 0.5))
	await _aim(pos, confirm)


## Only the legacy route needs its old starting layout. Seed a real v5 save
## and click Continue, leaving the production new-game button untouched.
func _enter_prebuilt() -> void:
	var built := preload("res://scripts/world/world_setup.gd").build_prebuilt()
	if not built.ok or not _check_root():
		expect(false, "prebuilt v5 fixture: " + str(built.get("reason", "invalid directory")))
		return
	var store := preload("res://scripts/save/store.gd").new(test_root)
	if not store.list_worlds().is_empty():
		expect(false, "prebuilt v5 needs an empty directory")
		return
	var created := store.create(built.model, "灰盒首程")
	if not created.ok:
		expect(false, "create prebuilt v5: " + str(created.get("reason", "")))
		return
	await _enter(false, true)
	if world != null:
		expect(boot.store.current_id() == created.world_id and world.model.supply_id == Line.SUPPLY, "continue prebuilt v5")


func _check_root() -> bool:
	var base := ProjectSettings.globalize_path("res://../tools/runtime-intake/check-runs/formal-first-run").simplify_path()
	return test_root.simplify_path().begins_with(base + "/")


func _open_menu() -> void:
	world = null
	if boot != null:
		boot.free()
		await process_frame
	if not _check_root():
		push_error("Boot probe outside check-runs/formal-first-run")
		quit(2)
		return
	boot = BootScene.instantiate()
	boot.save_root = test_root
	root.add_child(boot)
	await process_frame
	await process_frame


func _enter(fresh: bool, prebuilt := false) -> void:
	await _open_menu()
	if not is_instance_valid(boot):
		return
	expect(boot.menu != null and boot.continue_button.disabled == fresh, "menu enabled state")
	if fresh or prebuilt:
		await _shot("00-menu")
	for button in boot.menu.find_children("*", "Button", true, false):
		if button.text == ("新游戏" if fresh else "继续"):
			await _click(button)
	await process_frame
	world = null if boot.menu.visible else boot.get_child(-1)
	expect(world != null, "Boot entered world: " + boot.status_label.text)
	if fresh and world != null:
		expect(world.model.supply_id == preload("res://data/factory/core_start_rules.gd").SUPPLY, "new game uses v6")
		expect(world.model.entities.size() == 1 and world.model.bag.is_empty() and world.journey.stage == Stage.GATHER, "start at one dormant core")


func _move(x: float, z: float) -> void:
	expect(not world.model.blocked_for_actor(x, z), "test position")
	world.player.position = Vector3(x, 0, z)
	await process_frame
	await process_frame


func _transfer_plates() -> void:
	await _key(KEY_F)
	expect(world.inventory.visible and world.inventory.quantity == Line.PLATES, "panel offers all four")
	await _key(KEY_ENTER)
	expect(world.inventory.selected == null, "commit clears selection")
	await _key(KEY_ESCAPE)
	expect(not world.inventory.visible, "return to world")


func _key(code: Key) -> void:
	for down in [true, false]:
		await _key_state(code, down)


func _key_state(code: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = down
	root.push_input(event, true)
	await process_frame


func _check_port(device: Dictionary, slot: String, flow: Vector2i, connected: bool) -> void:
	var node: Node3D = world.device_nodes[device.id]
	var mark := node.get_node_or_null(slot + "/Flow") as MeshInstance3D
	var label := "%s %s" % [device.type, slot]
	expect(mark != null and mark.is_visible_in_tree(), label + " permanent mark")
	if mark == null:
		return
	var direction := mark.global_basis.z.normalized()
	expect(direction.is_equal_approx(Vector3(flow.x, 0, flow.y)), label + " world flow direction")
	var color := Color("e0a23a") if slot.begins_with("input_") else Color("46c8c0")
	expect(mark.material_override.albedo_color.is_equal_approx(color), label + " role color")
	expect(is_equal_approx(mark.scale.x, 1.0 if connected else 0.70), label + " connection size")


func _guides_visible() -> bool:
	return world.sightlines.guides.any(func(guide): return guide.visible)


func _ordinary_view() -> bool:
	return not _guides_visible() and world.sightlines.blockers.all(func(body): return body.transparency == 0.0)


func _furnace_cursor(cell: Vector2i) -> Vector2:
	return world.camera.unproject_position(Vector3(cell.x + 1, 0, cell.y + 1.5))


func _point(cell: Vector2i, confirm := false) -> void:
	await _aim(_furnace_cursor(cell), confirm)


func _aim(pos: Vector2, confirm: bool) -> void:
	if confirm:
		await _mouse(pos)
	else:
		_motion(pos)
		# process_frame is emitted before the world's _process. After a
		# screenshot, the first signal precedes the HUD update.
		await process_frame
		await process_frame


func _click(button: Button) -> void:
	if not shots.is_empty():
		await RenderingServer.frame_post_draw
		if not root.has_focus():
			push_error("Window lost focus before click")
			quit(2)
			return
	var activations := [0]
	var observe := func(): activations[0] += 1
	button.pressed.connect(observe)
	await _mouse(button.get_global_transform_with_canvas() * (button.size * 0.5))
	button.pressed.disconnect(observe)
	expect(activations[0] == 1, "single click activation: " + button.text)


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


func _motion(pos: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = pos
	motion.window_id = root.get_window_id()
	root.push_input(motion, true)


func _mouse(pos: Vector2, button := MOUSE_BUTTON_LEFT) -> void:
	# A single gesture must not interleave with a physical pointer move.
	_motion(pos)
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = button
		event.window_id = root.get_window_id()
		event.button_mask = (MOUSE_BUTTON_MASK_LEFT if button == MOUSE_BUTTON_LEFT else MOUSE_BUTTON_MASK_RIGHT) if down else 0
		event.position = pos
		event.pressed = down
		root.push_input(event, true)
	await process_frame
	await process_frame


func _shot(id: String) -> void:
	if shots.is_empty():
		return
	await create_timer(0.6).timeout
	await RenderingServer.frame_post_draw
	if not root.has_focus():
		push_error("Window lost focus")
		quit(2)
		return
	var image := root.get_texture().get_image()
	expect(image.save_png(shots.path_join(id + ".png")) == OK, "screenshot " + id)
