extends SceneTree

const SliceSetup := preload("res://scripts/world/slice_setup.gd")
const FormalCodec := preload("res://scripts/save/formal_codec.gd")
const Store := preload("res://scripts/save/store.gd")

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
	var built := SliceSetup.build()
	expect(built.ok, "build: " + str(built.get("reason", "")))
	print("slice setup: built ", built.ok)
	if not built.ok:
		_finish()
		return
	var model: RefCounted = built.model
	var collector: Dictionary = built.collector
	collector.enabled = true
	model._refresh_automatic_power()
	print("slice setup: advancing")
	model.advance(180.0, 4000)
	print("slice setup: advanced")
	expect(int(model.completed_by_recipe.get("direct_refining", 0)) >= 1, "refinery produced")
	expect(int(model.core.items.get("metal_plate", 0)) >= 1, "core received plate")
	expect(model.material_balance().balanced, "material balance")
	print("slice setup: plates=%d refined=%d generated=%d" % [
		int(model.core.items.get("metal_plate", 0)),
		int(model.completed_by_recipe.get("direct_refining", 0)),
		model.generated,
	])

	test_root = "user://slice-setup-probe/%d" % Time.get_unix_time_from_system()
	var store := Store.new(test_root)
	var created := store.create(model, "slice setup")
	expect(created.ok, "create save: " + str(created.get("reason", "")))
	if created.ok:
		var loaded := store.load_world(created.world_id)
		expect(loaded.ok, "load save: " + str(loaded.get("reason", "")))
		if loaded.ok:
			model.advance(30.0)
			loaded.model.advance(30.0)
			var state_a: Dictionary = FormalCodec.snapshot(model, created.world_id, "slice setup", 1).state
			var state_b: Dictionary = FormalCodec.snapshot(loaded.model, created.world_id, "slice setup", 1).state
			expect(state_a == state_b, "same state after 30 seconds")
	_finish()


func _finish() -> void:
	print("Slice setup probe: %d assertions, %d failures" % [checks, failures.size()])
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
