extends SceneTree

const BootScene := preload("res://scenes/boot/Boot.tscn")

var failures: Array[String] = []
var checks := 0
var test_root := ""


func _init() -> void:
	call_deferred("_run")


func expect(condition: bool, label: String) -> void:
	checks += 1
	if not condition:
		failures.append(label)
		push_error(label)


func _run() -> void:
	test_root = "user://slice-scene-probe/%d" % Time.get_unix_time_from_system()
	var boot = BootScene.instantiate()
	boot.save_root = test_root
	root.add_child(boot)
	await process_frame
	expect(boot.menu != null, "boot menu built")
	expect(boot.continue_button.disabled, "continue disabled on empty save")
	boot._new_game()
	await process_frame
	await process_frame
	var world = _find_world(boot)
	expect(world != null, "world created")
	if world == null:
		_finish()
		return
	expect(world.model != null, "world model")
	expect(world.player != null, "world player")
	expect(world.hud != null, "world hud")
	expect(world.device_nodes.size() == world.model.entities.size(), "device nodes match entities")
	expect(world.quest_step == 0, "fresh quest starts at core")
	world._interact()
	expect(world.quest_step == 1, "core interaction advances quest")
	world.player.position = Vector3(-29.0, 0.0, -11.0)
	world.model.actor.x = -29.0
	world.model.actor.z = -11.0
	world._interact()
	expect(world.quest_step == 2, "collector interaction advances quest")
	expect(bool(world.model.entity_at(Vector2i(-28, -12)).get("enabled", false)), "collector enabled")
	world.model.advance(180.0, 4000)
	world._update_quest()
	expect(world.quest_step >= 4, "production advances quest")
	world.player.position = Vector3(-8.0, 0.0, 20.0)
	world.model.actor.x = -8.0
	world.model.actor.z = 20.0
	world._interact()
	expect(world.quest_step == 5, "core completion")
	expect(world.completion_panel.visible, "completion panel visible")
	await process_frame
	_finish()


func _find_world(node: Node) -> Node:
	for child in node.get_children():
		if child.get_script() == preload("res://scripts/world/slice_world.gd"):
			return child
		var found := _find_world(child)
		if found != null:
			return found
	return null


func _finish() -> void:
	print("Slice scene probe: %d assertions, %d failures" % [checks, failures.size()])
	for failure in failures:
		push_error(failure)
	_remove_dir(test_root)
	quit(0 if failures.is_empty() else 1)


func _remove_dir(path: String) -> void:
	var dir := DirAccess.open(path)
	if dir == null:
		return
	dir.list_dir_begin()
	var name := dir.get_next()
	while not name.is_empty():
		var child := path.path_join(name)
		if dir.current_is_dir():
			_remove_dir(child)
		else:
			DirAccess.remove_absolute(child)
		name = dir.get_next()
	dir.list_dir_end()
	DirAccess.remove_absolute(path)
