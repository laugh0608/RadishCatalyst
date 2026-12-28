extends "res://tests/factory_scene_probe.gd"

## Exercise the real menu without overriding its new-game choice. Both fault
## injections are confined to fresh physical copies of core_handoff/ready.
const Opening := preload("res://scripts/core/core_start_model.gd")
const Store := preload("res://scripts/save/store.gd")


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if DisplayServer.get_name() != "headless" or args.size() != 1 or not args[0].is_valid_identifier():
		push_error("Expected --headless and -- <core_handoff_batch>")
		quit(2)
		return
	var base := ProjectSettings.globalize_path("res://../tools/runtime-intake/check-runs/formal-first-run/")
	var folder := base.path_join("default_opening").path_join(args[0])
	var source := Store.new(base.path_join("core_handoff").path_join(args[0]).path_join("ready"))
	var records := source.list_worlds()
	if DirAccess.dir_exists_absolute(folder) or records.size() != 1:
		push_error("Expected a fresh destination and one ready world")
		quit(2)
		return
	var read := source.load_world(records[0].world_id)
	if not read.ok or read.source != "main" or read.document.supply_id != Line.SUPPLY or source.sequence != 2:
		push_error("Expected the v5 main save after handoff")
		quit(2)
		return
	print("Default opening Boot: ", folder, " source=", source.current_id())
	var hashes := _hashes(source)
	test_root = folder.path_join("mixed")
	if Paths.copy_checkpoint(source, test_root):
		await _mixed(source.current_id(), hashes)
	else:
		expect(false, "copy mixed checkpoint")
	test_root = folder.path_join("recovery")
	if failures.is_empty() and Paths.copy_checkpoint(source, test_root):
		await _recover(source.current_id(), hashes)
	else:
		expect(false, "recovery checkpoint unavailable")
	expect(_hashes(source) == hashes, "original checkpoint untouched")
	print("Default opening Boot: %d assertions, %d failures" % [checks, failures.size()])
	quit(0 if failures.is_empty() else 1)


func _hashes(store: Store) -> Array:
	return [FileAccess.get_sha256(store.path("autosave.json")), FileAccess.get_sha256(store.path("autosave.bak.json")),
		FileAccess.get_sha256(store.path("metadata.json"))]


func _damage(path: String) -> bool:
	var file := FileAccess.open(path, FileAccess.WRITE)
	expect(file != null, "open copied checkpoint for fault injection")
	if file == null:
		return false
	file.store_string("{}")
	file.close()
	return true


## These cases intentionally differ from _enter(): Continue is enabled when
## choosing New Game, and a failed Continue must leave the menu visible.
func _menu() -> void:
	await _open_menu()
	expect(boot.menu.visible and not boot.continue_button.disabled, "world available to continue")


func _mixed(id: String, hashes: Array) -> void:
	var old := Store.new(test_root)
	var read := old.load_world(id)
	expect(read.ok and _hashes(old) == hashes, "copied v5 world")
	if not read.ok:
		return
	await _menu()
	for button in boot.menu.find_children("*", "Button", true, false):
		if button.text == "新游戏":
			await _click(button)
	expect(not boot.menu.visible and boot.store.sequence == 1, "new game beside existing save")
	if boot.menu.visible:
		return
	var fresh: String = boot.store.current_id()
	expect(fresh != id and boot.store.list_worlds().size() == 2 and _hashes(old) == hashes, "preserve existing world")
	world = boot.get_child(-1)
	expect(world.model is Opening and world.model.supply_id == Opening.Start.SUPPLY, "default is v6")
	expect(world.model.entities.size() == 1 and world.model.bag.is_empty() and world.journey.stage == Stage.GATHER, "empty start")
	var new_path: String = boot.store.path("autosave.json")
	var new_hash := FileAccess.get_sha256(new_path)
	await _enter(false)
	if world == null:
		return
	expect(boot.store.current_id() == fresh and world.model is Opening and not world.model.core.repaired, "latest v6")
	expect(old.save(read.model).ok, "make v5 most recent")
	await _enter(false)
	if world == null:
		return
	expect(boot.store.current_id() == id and world.model.supply_id == Line.SUPPLY and world.model.started(), "latest v5")
	if not _damage(old.path("autosave.json")) or not _damage(old.path("autosave.bak.json")):
		return
	await _menu()
	await _click(boot.continue_button)
	expect(boot.menu.visible and boot.status_label.text.contains("读取失败") and not boot.store.loaded, "no fallback to another world")
	expect(FileAccess.get_sha256(new_path) == new_hash, "unrelated v6 remains unchanged")


func _recover(id: String, hashes: Array) -> void:
	if not _damage(test_root.path_join(id).path_join("autosave.json")):
		return
	await _enter(false)
	if world == null:
		return
	expect(boot.store.current_id() == id and boot.store.sequence == 1 and world.model is Opening, "restore same v6 world")
	expect(world.toast_label.visible and world.toast_label.text.contains("备份") and world.toast_label.text.contains("序号 1"), "recovery warning")
	expect(not world.model.started() and world.model.core.items.get("porous_carrier") == 2, "no implicit dispatch")
	await _key(KEY_F5)
	expect(boot.store.sequence == 2 and _hashes(boot.store)[1] == hashes[1], "republish v6 and preserve good backup")
	await _enter(false)
	if world == null:
		return
	expect(boot.store.current_id() == id and boot.store.sequence == 2 and boot.store.last_warning.is_empty(), "normal main load")
	expect(world.model is Opening and not world.model.started() and world.journey.stage == Stage.LINE_READY, "confirm again after recovery")
	await _key(KEY_F)
	await _key(KEY_ENTER)
	await _key(KEY_ENTER)
	expect(world.model.supply_id == Line.SUPPLY and world.model.started(), "reconfirmed v5 handoff")
	for tick in 60:
		if world.model.entity_at(Line.PRESS).input.get("porous_carrier", 0) == 2:
			break
		world.model.advance(0.25)
	await _key(KEY_F5)
	await _enter(false)
	if world == null:
		return
	var line: Line = world.model
	expect(boot.store.current_id() == id and boot.store.sequence == 3 and line.supply_id == Line.SUPPLY, "resume v5 after recovery")
	expect(line.entity_at(Line.PRESS).input == {"porous_carrier": 2} and line.bag.is_empty() and line.plates_fed() == 0, "two receipts, no withdrawal")
	expect(not line.start_feed().ok and line.material_balance().balanced, "no second dispatch")
