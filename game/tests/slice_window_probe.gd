extends SceneTree

const BootScene := preload("res://scenes/boot/Boot.tscn")

var shots := ""


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Requires a windowed run.")
		quit(2)
		return
	root.size = Vector2i(1440, 900)
	root.mode = Window.MODE_WINDOWED
	root.move_to_center()
	var repo_root := ProjectSettings.globalize_path("res://").path_join("..").simplify_path()
	shots = repo_root.path_join("assets/art-intake/2026-12-02-graybox")
	DirAccess.make_dir_recursive_absolute(shots)
	var boot = BootScene.instantiate()
	boot.save_root = "user://slice-window-probe/%d" % Time.get_unix_time_from_system()
	root.add_child(boot)
	await _wait(0.6)
	await _shot("00-menu.png")
	boot._new_game()
	await _wait(1.0)
	var world = _find_world(boot)
	if world == null:
		push_error("world missing")
		quit(2)
		return
	await _shot("01-core-view.png")
	world._interact()
	await _wait(0.3)
	world.player.position = Vector3(-29.0, 0.0, -11.0)
	world.model.actor.x = -29.0
	world.model.actor.z = -11.0
	await _wait(0.8)
	await _shot("02-collector-view.png")
	world._interact()
	world.model.advance(90.0, 2000)
	world._update_quest()
	await _wait(0.5)
	await _shot("03-line-running.png")
	world.player.position = Vector3(-8.0, 0.0, 20.0)
	world.model.actor.x = -8.0
	world.model.actor.z = 20.0
	await _wait(0.8)
	await _shot("04-core-return.png")
	world._interact()
	world._update_hud(0.0)
	await _wait(0.3)
	await _shot("05-completed.png")
	print("Window probe shots: ", shots)
	quit(0)


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	image.save_png(shots.path_join(name))
	print("shot: ", name)


func _find_world(node: Node) -> Node:
	for child in node.get_children():
		if child.get_script() == preload("res://scripts/world/slice_world.gd"):
			return child
		var found := _find_world(child)
		if found != null:
			return found
	return null
