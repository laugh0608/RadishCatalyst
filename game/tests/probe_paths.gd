extends RefCounted

const Store := preload("res://scripts/save/store.gd")

## Each run owns a new directory. Keep evidence even on early setup failure.
static func batch(topic: String) -> String:
	var repo := ProjectSettings.globalize_path("res://..").simplify_path()
	var id := Crypto.new().generate_random_bytes(12).hex_encode()
	return repo.path_join("tools/runtime-intake/check-runs/formal-first-run").path_join(topic).path_join(id)


static func copy_completed(source: String, test_root: String, catalyst := false) -> bool:
	const Line := preload("res://scripts/core/first_run_model.gd")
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
	return copy_checkpoint(parent, test_root)


## Fork a checked main save into an empty directory. A first save has
## no previous checkpoint. Later saves must include their original backup.
static func copy_checkpoint(parent: Store, test_root: String) -> bool:
	if not parent.loaded or parent.sequence < 1 or not parent.last_warning.is_empty() or DirAccess.dir_exists_absolute(test_root):
		push_error("Expected a loaded main save and a fresh checkpoint directory")
		return false
	var target := test_root.path_join(parent.current_id())
	if DirAccess.make_dir_recursive_absolute(target) != OK:
		push_error("Cannot create " + target)
		return false
	for name in ["metadata.json", "autosave.json", "autosave.bak.json"]:
		if name == "autosave.bak.json" and parent.sequence == 1 and not FileAccess.file_exists(parent.path(name)):
			continue
		if DirAccess.copy_absolute(parent.path(name), target.path_join(name)) != OK:
			push_error("Failed to copy " + name)
			return false
		if FileAccess.get_sha256(parent.path(name)) != FileAccess.get_sha256(target.path_join(name)):
			push_error("Checkpoint copy mismatch")
			return false
	return true
