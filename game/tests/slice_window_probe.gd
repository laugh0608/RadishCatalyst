extends "res://tests/slice_scene_probe.gd"


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Requires a windowed run.")
		quit(2)
		return
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1440, 900)
	var repo := ProjectSettings.globalize_path("res://..").simplify_path()
	var args := OS.get_cmdline_user_args()
	if args == PackedStringArray(["review"]):
		boot = BootScene.instantiate()
		boot.save_root = repo.path_join("tools/runtime-intake/review-worlds/formal-first-run")
		print("Manual Boot saves: ", boot.save_root)
		root.add_child(boot)
		root.add_child(preload("res://tests/slice_review_clock.gd").new(boot))
		return
	if not args.is_empty():
		push_error("Expected no user arguments for screenshots or -- review for manual play")
		quit(2)
		return
	var date := Time.get_date_string_from_system()
	var batch := Crypto.new().generate_random_bytes(6).hex_encode()
	shots = repo.path_join("assets/art-intake/" + date + "-first-run-preview").path_join(batch)
	if DirAccess.make_dir_recursive_absolute(shots) != OK:
		push_error("Cannot create screenshot directory")
		quit(2)
		return
	print("Window probe shots: ", shots)
	await super._run()
