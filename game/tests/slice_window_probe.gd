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
	if not args.is_empty() and args[0] in ["review", "core-review"]:
		var opening := args[0] == "core-review"
		if opening and args.size() != 2:
			push_error("Use -- core-review batch_identifier")
			quit(2)
			return
		if args.size() > 2 or (args.size() == 2 and not args[1].is_valid_identifier()):
			push_error("Use -- review [batch_identifier]")
			quit(2)
			return
		# Keep a copied checkpoint separate from newer manual worlds.
		var folder := "formal-first-run" + ("-" + args[1] if args.size() == 2 else "")
		if opening:
			folder = "formal-first-run-core-" + args[1]
		boot = BootScene.instantiate()
		boot.core_start = opening
		boot.save_root = repo.path_join("tools/runtime-intake/review-worlds").path_join(folder)
		print("Manual Boot saves: ", boot.save_root)
		root.add_child(boot)
		root.add_child(preload("res://tests/slice_review_clock.gd").new(boot))
		return
	if not args.is_empty():
		push_error("Expected no user arguments for screenshots, -- review [batch_identifier] or -- core-review batch_identifier")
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


func _click(button: Button) -> void:
	# The initial mode switch can emit focus_exited before the menu is
	# drawn. The menu shot and super._click both require actual focus.
	if not root.focus_exited.is_connected(_focus_lost):
		root.focus_exited.connect(_focus_lost)
	await super._click(button)


func _focus_lost() -> void:
	push_error("Window lost focus, stopping input")
	quit(2)
