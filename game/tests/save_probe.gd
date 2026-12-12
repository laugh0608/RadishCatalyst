extends SceneTree

const IntegratedModel := preload("res://scripts/core/integrated_model.gd")
const FormalCodec := preload("res://scripts/save/formal_codec.gd")
const Store := preload("res://scripts/save/store.gd")
const Progression := preload("res://data/factory/integrated_progression.gd")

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
	test_root = preload("res://tests/probe_paths.gd").batch("save")
	DirAccess.make_dir_recursive_absolute(test_root)
	var model := IntegratedModel.new()
	var site: Vector2i = model.ore_sites()[0]
	var placed := model.place("collector", site)
	expect(placed.ok, "place collector: " + str(placed.get("reason", "")))
	model.researched[Progression.SAMPLE] = true
	model.discovery.sample_taken = true
	for spec in [["belt", -4, 20], ["storage", -4, 12], ["reactor", -4, 16], ["refinery", -4, 8]]:
		var result := model.place(spec[0], Vector2i(spec[1], spec[2]))
		expect(result.ok, "place " + spec[0] + ": " + str(result.get("reason", "")))
	model.advance(5.0)

	var store := Store.new(test_root)
	var created := store.create(model, "save probe")
	expect(created.ok, "create: " + str(created.get("reason", "")))
	if not created.ok:
		_finish()
		return
	var id: String = created.world_id
	var state_before: Dictionary = FormalCodec.snapshot(model, id, "save probe", 1).state

	var loaded := store.load_world(id)
	expect(loaded.ok, "load main: " + str(loaded.get("reason", "")))
	expect(loaded.get("source") == "main", "load uses main")
	if loaded.ok:
		var state_loaded: Dictionary = FormalCodec.snapshot(loaded.model, id, "save probe", 1).state
		expect(state_loaded == state_before, "loaded state equals saved state")

	model.advance(3.0)
	expect(loaded.ok, "loaded model available for continuation")
	if loaded.ok:
		loaded.model.advance(3.0)
		var state_a: Dictionary = FormalCodec.snapshot(model, id, "save probe", 1).state
		var state_b: Dictionary = FormalCodec.snapshot(loaded.model, id, "save probe", 1).state
		expect(state_a == state_b, "same state after 3 seconds")
		if state_a != state_b:
			_diff(state_a, state_b)

	var second := store.save(model)
	expect(second.ok, "second save: " + str(second.get("reason", "")))
	expect(second.sequence == 2, "second save sequence")
	var main_path: String = store.path("autosave.json")
	var file := FileAccess.open(main_path, FileAccess.WRITE)
	if file != null:
		file.store_string("{\"broken\":true}")
		file.close()
	var recovered := store.load_world(id)
	expect(recovered.ok, "load backup: " + str(recovered.get("reason", "")))
	expect(recovered.get("source") == "backup", "recovery uses backup")
	if recovered.ok:
		expect(int(recovered.document.sequence) == 1, "backup sequence is previous save")
		var recovered_state: Dictionary = FormalCodec.snapshot(recovered.model, id, "save probe", 1).state
		expect(recovered_state == state_before, "backup state equals first save")
		expect(store.last_warning.contains("序号 1") and recovered.warning == store.last_warning, "visible recovery warning")
		var backup := store.path("autosave.bak.json")
		var good_hash := FileAccess.get_sha256(backup)
		expect(store.save(recovered.model).ok and store.sequence == 2, "save again after recovery")
		expect(FileAccess.get_sha256(backup) == good_hash, "keep the last readable backup")
		expect(store.load_world(id).get("source") == "main" and store.last_warning.is_empty(), "clear recovery state")
		var published := FileAccess.get_sha256(main_path)
		recovered.model.advance(0.5)
		expect(store.save(recovered.model).ok and FileAccess.get_sha256(backup) == published, "normal rotation resumes")
	expect(store.list_worlds().size() == 1, "list worlds")

	_finish()


func _diff(a: Variant, b: Variant, path := "") -> void:
	if a is Dictionary and b is Dictionary:
		for key in a:
			if not b.has(key):
				print("diff missing in b: ", path, "/", key)
			else:
				_diff(a[key], b[key], path + "/" + str(key))
		for key in b:
			if not a.has(key):
				print("diff missing in a: ", path, "/", key)
	elif a is Array and b is Array:
		if a.size() != b.size():
			print("diff array size: ", path, " ", a.size(), " != ", b.size())
		for index in mini(a.size(), b.size()):
			_diff(a[index], b[index], path + "/" + str(index))
	elif a != b:
		print("diff value: ", path, " ", a, " != ", b)


func _finish() -> void:
	print("Save probe: %d assertions, %d failures" % [checks, failures.size()])
	for failure in failures:
		push_error(failure)
	quit(0 if failures.is_empty() else 1)
