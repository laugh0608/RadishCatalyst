extends "res://tests/slice_catalyst_probe.gd"

## Same Boot and physical-key/mouse routing in both modes. Unlike the
## natural path, this probe moves the actor and advances production explicitly.
const Passage := Line.Passage
const Phase := Passage.Step

var site: Vector2i
var order: Passage:
	get: return world.journey.chemistry.passage.order


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2 or args[0] not in ["north", "south"] or not args[1].is_valid_identifier():
		push_error("Use -- <north|south> <completed_catalyst_batch>")
		quit(2)
		return
	ore = Chemistry.NORTH if args[0] == "north" else Chemistry.SOUTH
	started_ms = Time.get_ticks_msec()
	var repo := ProjectSettings.globalize_path("res://..").simplify_path()
	var base := repo.path_join("tools/runtime-intake/check-runs/formal-first-run/catalyst-natural")
	test_root = Paths.batch("passage")
	if not Paths.copy_completed(base.path_join(args[0]).path_join(args[1]), test_root, true):
		quit(2)
		return
	if DisplayServer.get_name() != "headless":
		root.mode = Window.MODE_WINDOWED
		root.size = Vector2i(1440, 900)
		var date := Time.get_date_string_from_system()
		shots = repo.path_join("assets/art-intake/" + date + "-passage-preview").path_join(test_root.get_file())
		if DirAccess.make_dir_recursive_absolute(shots) != OK:
			push_error("Cannot create screenshot directory")
			quit(2)
			return
		print("Window probe shots: ", shots)
	print("execution_mode=", DisplayServer.get_name(), " synthetic_input=true explicit_steps=true skipped_screenshots=", shots.is_empty())
	print("Passage saves: ", test_root)
	create_timer(75).timeout.connect(func():
		push_error("Passage probe timed out")
		quit(2)
	)
	await _enter(false)
	if world == null or not checked_resume or not failures.is_empty():
		quit(1)
		return
	expect(order.line.mine() == ore, "correct mine")
	await _convert()
	if failures.is_empty():
		await _place()
	if failures.is_empty():
		await _doses()
	if failures.is_empty():
		await _tunnel()
	if failures.is_empty():
		await _reward()
	print("Passage scene ", args[0], ": ", checks, " assertions, ", failures.size(), " failures, elapsed=", Time.get_ticks_msec() - started_ms, "ms")
	quit(0 if failures.is_empty() else 1)


func _phase(expected: Phase) -> void:
	_step_is(Step.RUNNING)
	expect(order.step() == expected and world.journey.chemistry.passage.phase == expected,
		"expected %s got %s: %s" % [Phase.keys()[expected], Phase.keys()[order.step()], world.target_label.text])
	expect(world.inventory_label.get_line_count() <= 6, "compact inventory: " + world.inventory_label.text)


func _convert() -> void:
	_phase(Phase.OFFER)
	expect(world.target_label.text.contains("可选"), "optional")
	await _key(KEY_B)
	expect(not world.placement.active, "no remote conversion")
	await _shot("01-offer")
	await _move(-10, 21)
	await _key(KEY_F)
	expect(world.toast_label.text.contains("核心库存"), "F still inspects core")
	await _key(KEY_B)
	expect(world.placement.claiming() and world.target_label.text.contains("旧版"), "compatibility warning")
	await _shot("02-refit")
	await _key(KEY_F)
	await _mouse(Vector2(450, 450))
	expect(world.model.supply_id == Line.CATALYST_SUPPLY and world.model.kits.crusher == 1, "only Enter accepts")
	await _key(KEY_ESCAPE)
	expect(not world.placement.active, "cancel")
	if shots.is_empty():
		await _key(KEY_B)
		world._notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
		expect(not world.placement.active and order.step() == Phase.OFFER, "focus cancels")
		await _key(KEY_B)
		await _save_continue(Step.RUNNING)
		_phase(Phase.OFFER)
	var sequence: int = boot.store.sequence
	await _key(KEY_B)
	await _key(KEY_ENTER)
	_phase(Phase.BUILD)
	expect(boot.store.sequence == sequence and world.model.kits.crusher == 0 and world.model.kits.reactor == 1, "one exchange, no autosave")
	await _key(KEY_B)
	expect(not world.placement.active, "cannot preview remotely")
	if shots.is_empty():
		await _save_continue(Step.RUNNING)
		_phase(Phase.BUILD)


func _station() -> void:
	await _move(site.x + 1.5, site.y + (3.5 if ore == Chemistry.NORTH else -0.5))


func _place() -> void:
	site = order.first_site() + Vector2i.RIGHT
	await _move(site.x + 1.5, site.y + 1.5)
	await _key(KEY_B)
	await _key(KEY_ENTER)
	expect(world.placement.active and not world.placement.status_label.visible, "actor blocks construction")
	expect(world.target_label.text.contains("移开"), "occupied reason")
	await _shot("03-occupied")
	await _move(-10, 21)
	expect(not world.placement.active and world.model.kits.reactor == 1, "leaving clears preview")
	await _station()
	await _key(KEY_B)
	await _key(KEY_LEFT)
	expect(world.placement.cell == order.first_site(), "keyboard left")
	await _key(KEY_RIGHT)
	expect(world.placement.cell == site and not world.placement.west.visible, "keyboard right, no conveyor ports")
	if shots.is_empty():
		await _mouse(Vector2(24, 22))
		expect(world.placement.active, "missed click")
		await _mouse(Vector2(24, 22), MOUSE_BUTTON_RIGHT)
		expect(not world.placement.active, "right click cancels")
		await _key(KEY_B)
	var belts: int = world.model.kits.belt
	for zoom in [16, 21, 28]:
		world.camera_distance = zoom
		world._update_camera(0.0, true)
		var point: Vector2 = world.camera.unproject_position(Vector3(site.x + 1.5, 0, site.y + 1.5))
		await _aim(point, false)
		expect(world.placement.cell == site and world.placement.status_label.visible, "ready at zoom %d" % zoom)
		expect(world.placement.preview.scale.y <= 0.2, "preview stays below the engineer")
		await _shot("04-preview-%d" % zoom)
		if zoom == 28:
			await _aim(point, true)
	world.camera_distance = 21
	_phase(Phase.PICKUP)
	if order.machine().is_empty():
		return
	expect(world.model.kits.belt == belts and _ordinary_view(), "no belts or lingering inspection")
	expect(world._device_label(order.machine()) == "制剂机（手动）" and world._device_label(order.line.reactor()) == "反应器", "distinct labels")
	var manual: Node3D = world.device_nodes[order.machine().id]
	expect(not manual.has_node("input_0") and not manual.has_node("output_0"), "no automatic ports on manual reactor")
	expect(world._device_label(order.line.warehouse()) == "催化剂仓", "retained warehouse")


func _doses() -> void:
	var store: Vector2i = Chemistry.STORES[ore]
	world.model.advance(32)
	await _move(store.x + 1, store.y + 2.5)
	var taken := order.pickup_amount()
	expect(taken >= 6 and world.prompt_label.text.contains("领取"), "even batches available")
	await _shot("05-pickup")
	await _key(KEY_F)
	_phase(Phase.FEED)
	expect(order.withdrawn() == taken and world.model.bag.get("catalyst") == taken, "exact pickup")
	await _station()
	await _shot("06-charge")
	await _key(KEY_F)
	world.model.advance(3)
	await process_frame
	await process_frame
	_phase(Phase.WORK)
	expect(order.machine().processing and not world.model.bag.has("crust_sample"), "trial in progress")
	await _shot("07-trial")
	await _save_continue(Step.RUNNING)
	_phase(Phase.WORK)
	expect(order.machine().recipe_id == "solvent_trial" and order.machine().processing, "same trial restored")
	world.model.advance(12)
	for n in Passage.DOSES:
		await process_frame
		await process_frame
		_phase(Phase.COLLECT)
		expect(world.model.bag.get("crust_solvent", 0) == n, "not in bag yet")
		if n == 0:
			expect(world.prompt_label.text.contains("续投"), "next charge disclosed")
			await _shot("08-refill")
		await _key(KEY_F)
		expect(world.model.bag.get("crust_solvent", 0) == n + 1, "collected dose")
		if order.step() == Phase.PICKUP:
			world.model.advance(42)
			await _move(store.x + 1, store.y + 2.5)
			await _key(KEY_F)
			await _station()
			if order.step() == Phase.FEED:
				await _key(KEY_F)
		if n == 0:
			_phase(Phase.WORK)
			await _shot("09-normal")
		world.model.advance(10)
	await process_frame
	await process_frame
	_phase(Phase.OPEN)
	expect(order.withdrawn() == 8 and world.model.bag == {"crust_solvent": 4}, "four carried doses")
	if shots.is_empty():
		await _key(KEY_F)
		expect(world.toast_label.text.contains("等待带回"), "idle reactor explains next input")


func _tunnel() -> void:
	await _move(3.0, 0.2)
	var tunnel: Node3D = world.get_node("OuterPassage")
	expect(tunnel.get_node("Seal").visible and not tunnel.get_node("Open").visible, "visible obstruction")
	expect(world.model.blocked_for_actor(5, 0) and world.prompt_label.text.contains("4 份"), "cost shown")
	await _shot("10-sealed")
	await _key(KEY_F)
	_phase(Phase.HARVEST)
	expect(world.model.bag.is_empty() and not world.model.blocked_for_actor(5, 0), "passage opens")
	if shots.is_empty():
		await _save_continue(Step.RUNNING)
		_phase(Phase.HARVEST)
	tunnel = world.get_node("OuterPassage")
	expect(not tunnel.get_node("Seal").visible and tunnel.get_node("Open").visible, "same opening visible")
	expect(world.journey.target().x == 8 and not world.journey.in_range(), "outbound waypoint")
	await _shot("11-open")
	await _move(6, 0)
	await _key(KEY_F)
	expect(order.step() == Phase.HARVEST and world.model.bag.is_empty(), "no remote pickup in tunnel")
	expect(world.toast_label.visible and world.toast_label.text.contains("紫色富晶"), "direct player to the deposit")
	await _move(9.2, -0.5)
	expect(world.prompt_label.text.contains("仅此一次") and world.journey.target().x == 10, "actual deposit")
	expect(not world.toast_label.visible, "obsolete approach hint cleared on arrival")
	await _shot("12-ore")
	await _key(KEY_F)
	_phase(Phase.FEED)
	expect(world.model.bag == {"rich_crystal": 1}, "one field sample")
	expect(not world.get_node("OuterPassage/Open/RichCrystal").visible, "exhausted deposit")
	await _move(9.5, 3.0)
	expect(world.journey.target().x == 8 and not world.journey.in_range(), "return to east mouth")
	await _save_continue(Step.RUNNING)
	_phase(Phase.FEED)
	expect(world.model.bag == {"rich_crystal": 1}, "resumed behind barrier")
	expect(world.target_label.text.contains("先对准通道入口") and not world.target_label.text.contains("向西"), "align with mouth before crossing")
	await _shot("13-return")
	await _move(6.2, 0.2)
	expect(world.journey.target().x == 3 and not world.journey.in_range(), "through tunnel first")
	expect(world.target_label.text.contains("穿过通道") and world.target_label.text.contains("西 ←"), "return bearing")
	await _move(3, 0)
	expect(world.journey.target().get("id") == order.machine().id, "then back to the correct reactor")


func _reward() -> void:
	await _station()
	await _key(KEY_F)
	world.model.advance(5)
	await process_frame
	await process_frame
	_phase(Phase.WORK)
	expect(order.machine().recipe_id == "rich_catalyst" and world.model.bag.is_empty(), "rich conversion")
	await _shot("14-rich")
	world.model.advance(8)
	await process_frame
	await process_frame
	_phase(Phase.COLLECT)
	expect(world.model.bag.is_empty() and order.machine().output == {"catalyst": 3}, "three waiting")
	await _shot("15-ready")
	if shots.is_empty():
		await _save_continue(Step.RUNNING)
		_phase(Phase.COLLECT)
	await _key(KEY_F)
	_phase(Phase.COMPLETE)
	expect(not world.marker.visible and world.model.bag == {"catalyst": 3}, "three collected")
	expect(order.withdrawn() == 8, "warehouse not credited")
	await _key(KEY_I)
	expect(world.inventory.visible and not world.inventory.device.visible, "bag after reward")
	await _key(KEY_DOWN)
	expect(world.inventory.route.text.contains("催化剂 × 3") and not world.inventory.confirm.visible, "read-only reward stack")
	await _key(KEY_ESCAPE)
	await _shot("16-reward")
	await _save_continue(Step.RUNNING)
	_phase(Phase.COMPLETE)
	var before: int = world.model.delivered
	world.model.advance(23)
	await _key(KEY_F)
	expect(world.model.delivered >= before + 2 and world.model.bag == {"catalyst": 3}, "line continues, no repeated reward")
	expect(world.toast_label.text.contains("已取走 3 份"), "completed reactor does not request a recipe change")
	expect(world.model.material_balance().balanced and _ordinary_view(), "conserved and clear")
	if not shots.is_empty():
		root.size = Vector2i(960, 540)
	await _move(site.x + 1.5, site.y - 0.5)
	await _shot("17-continue")
