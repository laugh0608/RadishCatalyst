extends "res://tests/core_line_scene_probe.gd"

## Reuse the real construction route, including a Boot continue in transit.
## The wide route confirms after receipt. The narrow one sends before receipt.
var saved_world := ""


func _run() -> void:
	await _run_routes("core_handoff_scene", "Core handoff")


func _at_core(m: Opening, prepared: bool) -> void:
	if prepared:
		await _move(-8, 20.5)
		expect(world.journey.stage == Stage.WAIT_PLATE and not m.line_complete(), "press ready before first receipt")
	else:
		await _receive_and_install(m, prepared)
	if not failures.is_empty():
		return
	var scene: Node3D = world
	var player: Node3D = world.player
	var pos := player.position
	var old_panel: Bag = world.inventory
	var old_placement: Node3D = world.placement
	saved_world = boot.store.current_id()
	await _shot("13-ready")
	await _key(KEY_F)
	expect(old_panel.visible and old_panel.confirm.text.contains("送出载体"), "core offers explicit confirmation")
	expect(not m.started() and m.core.items.porous_carrier == 2 and m.bag.is_empty(), "opening does not commit")
	await _key(KEY_ESCAPE)
	expect(not old_panel.visible and not m.started() and boot.store.sequence == 2, "cancel leaves v6")
	await _key(KEY_F)
	await _key(KEY_F5)
	expect(old_panel.visible and boot.store.sequence == 3 and not m.started(), "save v6 while reviewing")
	var hash_before := FileAccess.get_sha256(boot.store.path("autosave.json"))
	if DisplayServer.get_name() == "headless":
		# A stale offer must be checked again. Restore the test-only defect
		# synchronously before another simulation step or any disk write.
		m.kits.belt += 1
		old_panel.confirm.pressed.emit()
		m.kits.belt -= 1
		expect(world.model == m and old_panel.visible and not m.started(), "failed validation keeps live v6")
		expect(old_panel.route.text.contains("未启动输送"), "diagnostic remains visible")
		await _key(KEY_ESCAPE)
		await _key(KEY_F)
	await _shot("14-offer")
	if not failures.is_empty():
		return
	var before := m.time
	if prepared:
		await _mouse(_center(old_panel.confirm))
	else:
		await _key(KEY_ENTER)
	await _key(KEY_ENTER)
	expect(world == scene and world.player == player and player.position == pos, "same scene and player")
	expect(boot.store.current_id() == saved_world and boot.store.sequence == 3, "same store and sequence")
	expect(FileAccess.get_sha256(boot.store.path("autosave.json")) == hash_before, "still v6 on disk")
	expect(not is_instance_valid(old_panel) and not is_instance_valid(old_placement), "release old controls")
	var line: Line = world.model
	expect(not line is Opening and line.supply_id == Line.SUPPLY and line.started(), "west output enabled on v5")
	if not failures.is_empty():
		return
	expect(line.time >= before and line.connected_corner() == Vector2i(-9, 19), "same clock and corner")
	expect(line.entity_at(Line.MINE).enabled and world.journey.stage == Stage.PLATES, "skip restart and routing")
	expect(world.inventory.model == line and world.placement.model == line and world.journey.model == line, "all controls rebound")
	expect(not world.inventory.visible and not world.completion_panel.visible and line.bag.is_empty(), "no automatic pickup")
	expect(not world.hint.text.contains("合成") and world.target_label.text.contains("2/5"), "normal guidance")
	expect(world.target_label.text.contains("等待金属板入库" if prepared else "可取"), "objective follows receipt")
	for pair in world.cargo_lights:
		expect(is_same(pair.entity, line.by_id(pair.entity.id)), "cargo follows active belt")
	await _shot("15-started")
	await _key(KEY_I)
	expect(world.inventory.visible and not world.inventory.device.visible, "plain bag after handoff")
	await _key(KEY_ESCAPE)
	for i in 60:
		if line.entity_at(Line.PRESS).input.get("porous_carrier", 0) == 2:
			break
		line.advance(0.25)
	await process_frame
	await process_frame
	expect(line.entity_at(Line.PRESS).input == {"porous_carrier": 2} and not line.core.items.has("porous_carrier"), "real carrier receipt")
	expect(line.bag.is_empty() and line.plates_fed() == 0 and line.material_balance().balanced, "no plate transfer")
	await _key(KEY_F)
	expect(world.inventory.device_id == line.core.id and world.inventory.visible, "normal core panel")
	expect(world.inventory.confirm.visible == line.core.items.has("metal_plate"), "withdrawal depends on stock")
	await _shot("16-inventory")
	await _key(KEY_ESCAPE)
	await _key(KEY_F5)
	expect(boot.store.sequence == 4 and FileAccess.get_sha256(boot.store.path("autosave.bak.json")) == hash_before, "v5 save and v6 backup")
	await _shot("17-saved")


func _check_continued() -> void:
	var line: Line = world.model
	expect(boot.store.current_id() == saved_world and boot.store.sequence == 4, "continue same world")
	expect(not line is Opening and line.supply_id == Line.SUPPLY and line.started(), "continue v5")
	expect(world.journey.stage == Stage.PLATES and not world.completion_panel.visible, "resume before pickup")
	expect(line.bag.is_empty() and line.plates_fed() == 0 and line.entity_at(Line.PRESS).input == {"porous_carrier": 2}, "no duplicate transfer")
	expect(line.material_balance().balanced and not line.start_feed().ok, "conserved and cannot resend")
