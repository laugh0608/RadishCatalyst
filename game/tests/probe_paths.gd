extends RefCounted

## Each run owns a new directory. Keep evidence even on early setup failure.
static func batch(topic: String) -> String:
	var repo := ProjectSettings.globalize_path("res://..").simplify_path()
	var id := Crypto.new().generate_random_bytes(12).hex_encode()
	return repo.path_join("tools/runtime-intake/check-runs/formal-first-run").path_join(topic).path_join(id)


static func copy_completed(source: String, test_root: String, catalyst := false) -> bool:
	const Store := preload("res://scripts/save/store.gd")
	const Line := preload("res://scripts/core/first_run_model.gd")
	if DirAccess.dir_exists_absolute(test_root):
		push_error("Use a fresh checkpoint directory")
		return false
	var parent := Store.new(source)
	var records := parent.list_worlds()
	if records.size() != 1:
		push_error("Expected a completed journey with one world")
		return false
	var read := parent.load_world(records[0].world_id)
	if not read.ok or read.source != "main" or not read.model is Line:
		push_error("Requires a valid first journey main save")
		return false
	var expected := [Line.CATALYST_SUPPLY] if catalyst else [Line.SUPPLY, Line.FIXED_SUPPLY]
	var step := Line.Catalyst.Step.RUNNING if catalyst else Line.Catalyst.Step.OFFER
	if read.model.supply_id not in expected or Line.Catalyst.new(read.model).step() != step:
		push_error("Requires a completed %s main save" % str(expected))
		return false
	var target := test_root.path_join(records[0].world_id)
	if DirAccess.make_dir_recursive_absolute(target) != OK:
		push_error("Cannot create " + target)
		return false
	for name in ["metadata.json", "autosave.json", "autosave.bak.json"]:
		if DirAccess.copy_absolute(parent.path(name), target.path_join(name)) != OK:
			push_error("Failed to copy " + name)
			return false
		if FileAccess.get_sha256(parent.path(name)) != FileAccess.get_sha256(target.path_join(name)):
			push_error("Checkpoint copy mismatch")
			return false
	return true
