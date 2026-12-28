extends SceneTree

## Run twice, once per project. Only the observations cross the project boundary.
const WORLD_ID := "0123456789abcdef0123456789abcdef"
const OUTPUT := "tools/runtime-intake/check-runs/formal-catalyst-parity"
const JUNCTIONS := [
	Vector2i(-24, -10), Vector2i(-24, 0), Vector2i(-24, 8),
	Vector2i(-16, 16), Vector2i(-24, 21), Vector2i(-16, 22),
]
const SITES := {
	"south": [Vector2i(-20, 11), Vector2i(-16, 10), Vector2i(-10, 11)],
	"north": [Vector2i(-20, -13), Vector2i(-17, -14), Vector2i(-12, -13)],
}
const TICKS_PER_SECOND := 20
const WARMUP_SECONDS := 100
const PRODUCTION_SECONDS := 120
const CHECKPOINTS := ["processing", "in_transit", "received"]


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	quit(0 if _check() else 1)


func _fail(reason: String) -> bool:
	push_error(reason)
	return false


func _check() -> bool:
	var args := OS.get_cmdline_user_args()
	var project := ProjectSettings.globalize_path("res://").simplify_path().trim_suffix("/")
	var expected_dir := "client-demo" if args.size() >= 1 and args[0] == "client" else (args[0] if args.size() >= 1 else "")
	if DisplayServer.get_name() != "headless" or args.size() != 2 or args[0] not in ["client", "game"] \
			or project.get_file() != expected_dir or not args[1].is_valid_identifier():
		return _fail("Expected --headless --path <legacy/client-demo|game> --script <probe> -- <client|game> <new_batch>")
	var legacy := args[0] == "client"
	var repo_root := project.get_base_dir().get_base_dir() if legacy else project.get_base_dir()
	var root := repo_root.path_join(OUTPUT)
	var batch := root.path_join(args[1])
	var reference := batch.path_join("client.jsonl")
	var output := batch.path_join(args[0] + ".jsonl")
	if legacy:
		if DirAccess.make_dir_recursive_absolute(root) != OK or DirAccess.make_dir_absolute(batch) != OK:
			return _fail("Cannot create a fresh batch: " + batch)
	elif not FileAccess.file_exists(reference) or FileAccess.file_exists(output):
		return _fail("Expected a client-only batch: " + batch)

	var factory := load("res://scripts/factory/integrated_model.gd" if legacy else "res://scripts/core/integrated_model.gd")
	var codec := load("res://scripts/factory/save/codec_v9.gd" if legacy else "res://scripts/save/formal_codec.gd")
	if not factory or not codec or not factory.can_instantiate() or not codec.can_instantiate():
		return _fail("Missing project model or codec")
	var control := PackedStringArray()
	var trace := PackedStringArray()
	for site in SITES:
		if not _simulate(factory.new(), null, site, control) or not _simulate(factory.new(), codec, site, trace):
			return false
	if trace.is_empty():
		return _fail("Empty production trace")
	if trace != control:
		return _difference(control, trace, "uninterrupted run")
	var data := "\n".join(trace) + "\n"
	if FileAccess.file_exists(output):
		return _fail("Trace already exists: " + output)
	var file := FileAccess.open(output, FileAccess.WRITE)
	if not file:
		return _fail("Cannot open %s (%s)" % [output, error_string(FileAccess.get_open_error())])
	var written := file.store_string(data)
	file.close()
	if not written or FileAccess.get_file_as_string(output) != data:
		return _fail("Incomplete trace: " + output)
	if not legacy:
		var expected := FileAccess.get_file_as_string(reference)
		if expected != data:
			return _difference(expected.trim_suffix("\n").split("\n"), trace, "client")
	print("Catalyst ", "reference" if legacy else "parity", " OK: ", trace.size(), " samples, ", output)
	return true


func _difference(reference: PackedStringArray, trace: PackedStringArray, label: String) -> bool:
	for i in mini(reference.size(), trace.size()):
		if reference[i] == trace[i]:
			continue
		var actual: Dictionary = JSON.parse_string(trace[i])
		var expected: Variant = JSON.parse_string(reference[i])
		if expected is Dictionary:
			for key in actual:
				if not expected.has(key) or actual[key] != expected[key]:
					return _fail("%s tick %d differs from %s in %s" % [actual.site, actual.tick, label, key])
		return _fail("Invalid or different %s trace at line %d" % [label, i + 1])
	return _fail("Different %s trace length or line endings" % label)


func _ok(result: Dictionary, label: String) -> bool:
	return result.ok or _fail(label + ": " + result.reason)


func _belt(model: RefCounted, corners: Array[Vector2i], destination: Vector2i) -> bool:
	var path: Array[Vector2i] = []
	for cell in corners:
		var extended: Dictionary = model.extend_path(path, cell)
		if not _ok(extended, "extend belt to " + str(cell)):
			return false
		path = extended.path
	return _ok(model.place_path(path, 0, destination), "connect belt to " + str(destination))


func _build(model: RefCounted, ore: Vector2i, reactor: Vector2i, store: Vector2i) -> bool:
	for cell in JUNCTIONS:
		if not _ok(model.place("power_junction", cell), "junction " + str(cell)):
			return false
	if not _ok(model.place("collector", Vector2i(-28, -12)), "iron mine") \
			or not _ok(model.place("refinery", Vector2i(-24, 4)), "refinery"):
		return false
	if not _belt(model, [Vector2i(-26, -11), Vector2i(-26, 4), Vector2i(-25, 4)], Vector2i(-24, 4)):
		return false
	if not _belt(model, [Vector2i(-22, 4), Vector2i(-11, 4), Vector2i(-11, 10),
			Vector2i(-7, 10), Vector2i(-7, 17), Vector2i(-8, 17), Vector2i(-8, 21)], Vector2i(-8, 22)):
		return false

	# Both integrated worlds pay from the core. The first-run backpack has its own probe.
	model.advance(WARMUP_SECONDS)
	var plates: int = model.core.items.get("metal_plate", 0)
	model.actor.x = 2.0
	model.actor.z = 2.0
	if not _ok(model.survey_sample(true), "take sample"):
		return false
	model.actor.x = -10.0
	model.actor.z = 21.0
	if not _ok(model.research(model.Progression.SAMPLE), "research"):
		return false
	if plates < 2 or model.core.items.get("metal_plate", 0) != plates - 2:
		return _fail("Research must spend two produced plates")
	if not _ok(model.place("power_junction", Vector2i(-17, -10)), "north link") \
			or not _ok(model.place("collector", ore), "crystal mine") \
			or not _ok(model.place("reactor", reactor), "reactor") \
			or not _ok(model.place("storage", store), "warehouse"):
		return false
	var inlet := reactor + Vector2i(0, 2)
	var outlet := reactor + Vector2i(3, 2)
	var dock := store + Vector2i.DOWN
	return _belt(model, [ore + Vector2i(2, 1), inlet + Vector2i.LEFT], inlet) \
		and _belt(model, [outlet, dock + Vector2i.LEFT], dock)


func _sample(model: RefCounted, site: String, tick: int, energy_j: int, event: String) -> String:
	var balance: Dictionary = model.material_balance()
	if not balance.balanced:
		return ""
	var belts := []
	var machines := []
	for entity in model.entities:
		if entity.type == "belt":
			belts.append([entity.x, entity.z, entity.dir, entity.entry.x, entity.entry.y,
				entity.cargo, entity.batch, roundi(entity.progress / model.STEP), entity.cursor])
		elif entity.type != "power_junction":
			machines.append(entity)
	var power: Dictionary = model.power_state()
	return JSON.stringify({
		"site": site, "tick": tick, "world_tick": model.statistics.ticks, "checkpoint": event,
		"energy_j": energy_j, "available_kw": power.available_kw, "request_kw": power.request_kw,
		"supplied_kw": power.supplied_kw, "deficit_kw": power.deficit_kw,
		"extracted": model.extracted_by_item, "completed": model.completed_by_recipe,
		"delivered": model.delivered, "delivered_batch": model.delivered_batch,
		"balance": balance, "bag": model.bag, "kits": model.kits,
		"next_batch": model.next_batch, "batches": model.batch_recipes, "actor": model.actor,
		"research": model.researched, "machines": machines, "belts": belts,
	})


func _simulate(model: RefCounted, codec: GDScript, site: String, trace: PackedStringArray) -> bool:
	var layout: Array = SITES[site]
	var reactor: Vector2i = layout[1]
	var store: Vector2i = layout[2]
	if not _build(model, layout[0], reactor, store):
		return false
	var start_tick := WARMUP_SECONDS * TICKS_PER_SECOND
	if model.STEP != 1.0 / TICKS_PER_SECOND or model.statistics.ticks != start_tick:
		return _fail(site + " invalid initial clock")
	var energy_j := 0
	var reloads: Array[int] = []
	var arrivals: Array[int] = []
	var initial := _sample(model, site, 0, 0, "")
	if initial.is_empty():
		return _fail(site + " unbalanced starting materials")
	trace.append(initial)
	for tick in range(1, PRODUCTION_SECONDS * TICKS_PER_SECOND + 1):
		var power: Dictionary = model.power_state()
		var supplied: float = power.supplied_kw * model.STEP
		var before: float = model.statistics.totals.supplied_kj
		model.advance(model.STEP)
		if model.statistics.ticks != start_tick + tick:
			return _fail("%s tick %d clock mismatch" % [site, tick])
		# The formal codec starts new statistics totals on load. Measure the delta of this step only.
		if power.deficit_kw != 0 or power.request_kw != power.supplied_kw \
				or not is_equal_approx(model.statistics.totals.supplied_kj - before, supplied):
			return _fail("%s tick %d power mismatch" % [site, tick])
		energy_j += roundi(supplied * 1000.0)
		var received: bool = model.delivered != arrivals.size()
		if received:
			arrivals.append(tick)
		if model.delivered != arrivals.size() or model.entity_at(store).items.get("catalyst", 0) != model.delivered:
			return _fail("%s tick %d warehouse mismatch" % [site, tick])
		var reload: bool = (reloads.is_empty() and model.entity_at(reactor).processing) \
			or (reloads.size() == 1 and model.entity_at(reactor + Vector2i(3, 2)).cargo == "catalyst") \
			or (reloads.size() == 2 and model.delivered == 1)
		if not reload and not received and tick % TICKS_PER_SECOND != 0:
			continue
		var event: String = CHECKPOINTS[reloads.size()] if reload else ""
		var sample := _sample(model, site, tick, energy_j, event)
		if sample.is_empty():
			return _fail("%s tick %d unbalanced materials" % [site, tick])
		trace.append(sample)
		if reload:
			reloads.append(tick)
			if codec == null:
				continue
			var doc: Dictionary = codec.snapshot(model, WORLD_ID, "parity", reloads.size())
			var read: Dictionary = codec.decode(JSON.parse_string(JSON.stringify(doc, "", true, true)), WORLD_ID)
			if not _ok(read, site + " " + event):
				return false
			model = read.model
			if _sample(model, site, tick, energy_j, event) != sample:
				return _fail("%s tick %d changed on reload (%s)" % [site, tick, event])
	var plates: int = model.core.items.get("metal_plate", 0)
	if reloads.size() != CHECKPOINTS.size() or arrivals.size() != 11 or plates != 18:
		return _fail("%s incomplete production: reloads=%s receipts=%s plates=%d" % [site, reloads, arrivals, plates])
	if codec != null:
		print(site, " loads=", reloads, " receipts=", arrivals, " plates=", plates,
			" supplied_kJ=", energy_j / 1000.0)
	return true
