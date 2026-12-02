extends SceneTree

const Model := preload("res://scripts/probe_factory/model.gd")
const IntegratedModel := preload("res://scripts/probe_factory/integrated_model.gd")
const Codec := preload("res://scripts/probe_factory/save/codec.gd")

const ID := "0123456789abcdef0123456789abcdef"

var failures: Array[String] = []
var checks := 0


func _init() -> void:
	call_deferred("_run")


func expect(condition: bool, label: String) -> void:
	checks += 1
	if not condition:
		failures.append(label)
		push_error(label)


func _line(model: RefCounted) -> void:
	for spec in [["collector", -8, -1], ["reactor", -1, -2], ["storage", 6, -1]]:
		expect(model.place(spec[0], Vector2i(spec[1], spec[2])).ok, "place " + spec[0])
	for x in [-6, -5, -4, -3, -2, 2, 3, 4, 5]:
		expect(model.place("belt", Vector2i(x, 0)).ok, "place line belt")


func _run() -> void:
	var model := Model.new()
	_line(model)
	model.advance(17.375)
	var snapshot := Codec.snapshot(model, ID, "kernel probe", 1)
	var decoded := Codec.decode(JSON.parse_string(JSON.stringify(snapshot, "", true, true)), ID)
	expect(decoded.ok, "base codec roundtrip: " + str(decoded.get("reason", "")))
	if decoded.ok:
		model.advance(90)
		decoded.model.advance(90)
		expect(
			Codec.snapshot(decoded.model, ID, "kernel probe", 1) == Codec.snapshot(model, ID, "kernel probe", 1),
			"base same state after load"
		)
	else:
		model.advance(90)
	var storage: Dictionary = model.entity_at(Vector2i(6, -1))
	expect(storage.get("catalyst", 0) > 0, "base line delivers catalyst")
	expect(model.material_balance().equivalent == model.generated, "base material balance")
	print("base: generated=%d storage_catalyst=%d" % [model.generated, storage.get("catalyst", 0)])

	var integrated := IntegratedModel.new()
	expect(integrated.core != null, "integrated core exists")
	expect(integrated.grid != null, "integrated grid exists")
	integrated.advance(1.0)
	expect(integrated.time >= 0.95, "integrated model advances")
	print(
		"integrated: time=%.2f core_level=%d grid_groups=%d" % [
			integrated.time,
			integrated.core.level,
			integrated.grid.groups.size(),
		]
	)

	var integrated_snapshot := Codec.snapshot(integrated, ID, "kernel probe", 1)
	var integrated_decoded := Codec.decode(
		JSON.parse_string(JSON.stringify(integrated_snapshot, "", true, true)), ID
	)
	expect(
		integrated_decoded.ok,
		"integrated codec roundtrip: " + str(integrated_decoded.get("reason", ""))
	)

	print("Kernel probe: %d assertions, %d failures" % [checks, failures.size()])
	for failure in failures:
		push_error(failure)
	quit(0 if failures.is_empty() else 1)
