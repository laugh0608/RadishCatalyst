extends "res://tests/core_line_probe.gd"

## Two independent processes. Only write creates or damages its own fixtures.
## The read phase never writes, even when it continues a recovered backup.
const CASES := ["early", "ready", "moving", "unsaved", "failed", "backup", "reversed", "broken"]


class WriteFault:
	extends "res://scripts/save/store.gd"

	var reject_next := false

	func _write(file_path: String, text: String) -> Dictionary:
		if reject_next and file_path == path("autosave.tmp.json"):
			reject_next = false
			return _error("injected temporary save failure")
		return super._write(file_path, text)


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2 or args[0] not in ["write", "read"] or not args[1].is_valid_identifier():
		push_error("Expected write|read and an isolated batch name")
		quit(2)
		return
	folder = ProjectSettings.globalize_path("res://../tools/runtime-intake/check-runs/formal-first-run/core_handoff/").path_join(args[1])
	print("Core handoff: ", folder)
	if args[0] == "write":
		if DirAccess.dir_exists_absolute(folder) or DirAccess.make_dir_recursive_absolute(folder) != OK:
			push_error("Use a fresh writable batch")
			quit(2)
			return
		_prepare_cases()
	else:
		for label in CASES:
			_read_case(label)
	print("Core handoff %s: %d assertions, %d failures" % [args[0], checks, failures])
	quit(0 if failures == 0 else 1)


func _prepare_cases() -> void:
	var m := _mine(false)
	m.advance(12.35)
	if not _build_ore_line(m):
		return
	locate(m, -8, 20.5)
	expect(m.craft_seals(2).ok and m.assemble_frame("refinery").ok, "return to prepare furnace")
	if not _build_primary(m):
		return
	locate(m, -8, 20.5)
	var store := Store.new(folder.path_join("guards"))
	_refuse(store, m, "no current world")
	if not _create(store, m, "guards"):
		return
	var no_press: Opening = roundtrip(m)
	if no_press == null:
		return
	locate(no_press, -6.5, 16.5)
	expect(no_press.connect_return(CORNER).ok, "return first")
	locate(no_press, -8, 20.5)
	_refuse(store, no_press, "press missing")
	if not _build_press(m):
		return
	locate(m, -8, 20.5)
	_refuse(store, m, "return missing")
	locate(m, -6.5, 16.5)
	_check_routes(store, m)
	expect(m.connect_return(CORNER).ok, "connect return after press")
	_refuse(store, m, "too far from core")
	locate(m, -8, 20.5)
	# The first real board can still be moving when the player confirms.
	for i in 360:
		if _in_transit(m) and m.entity_at(Line.PRIMARY).processing:
			break
		m.advance(0.25)
	expect(_in_transit(m) and not m.core.items.has("metal_plate"), "no receipt yet")
	_write_case(m, "early")
	for i in 360:
		if m.core.items.get("metal_plate", 0) >= 5 and m.entity_at(Line.PRIMARY).processing:
			break
		m.advance(0.25)
	m.advance(0.013)
	expect(m.line_complete() and m.core.items.get("metal_plate", 0) == 5, "five real receipts")
	expect(_in_transit(m) and m.entity_at(Line.PRIMARY).processing, "belt cargo and active batch coexist")
	_invalid_inputs(store, m)
	for label in CASES:
		if label != "early":
			_write_case(m, label)
	var fresh: Line = Setup.build_prebuilt().model
	expect(fresh.supply_id == Line.SUPPLY and Journey.new(fresh).stage == Journey.Stage.FEED, "prebuilt v5 still starts with feed")
	expect(fresh.start_feed().ok and Journey.new(fresh).stage == Journey.Stage.MINE, "prebuilt v5 must start its own mine")


func _check_routes(store: Store, source: Opening) -> void:
	for x in range(-10, -7):
		for z in range(17, 22):
			var corner := Vector2i(x, z)
			var m: Opening = roundtrip(source)
			if m == null:
				return
			expect(m.connect_return(corner).ok, "connect %s" % corner)
			locate(m, -8, 20.5)
			var line := _handoff(store, m)
			if line == null:
				return
			var start := line.time
			_deliver(line)
			print("First receipt on ", corner, " after ", snappedf(line.time - start, 0.05), " s")
			expect(line.connected_corner() == corner and line.core.input_cursors.get("metal_plate") == x + 11,
				"v5 receives through chosen inlet %s" % corner)


func _create(store: Store, m: Opening, label: String) -> bool:
	var result := store.create(m, label)
	expect(result.ok and store.sequence == 1, "create %s %s" % [label, result.get("reason", "")])
	return result.ok


func _state(m: Line) -> Dictionary:
	return Codec.snapshot(m, ID, "probe", 1).state


func _refuse(store: Store, m: Line, label: String) -> void:
	var before := _state(m)
	var supply := m.supply_id
	var seq := store.sequence
	var result := store.prepare_handoff(m)
	expect(not result.ok and not result.get("reason", "").is_empty(), "refuse " + label)
	expect(m.supply_id == supply and _state(m) == before and store.sequence == seq, "atomic refusal " + label)


func _invalid_inputs(store: Store, m: Opening) -> void:
	var mutations := {
		"stopped mine": func(o): o.entity_at(Line.MINE).enabled = false,
		"refunded seal": func(o): o.bag.seal = 1,
		"unpaid research": func(o): o.researched.erase(o.Progression.ASSEMBLY),
		"wrong payment": func(o): o.crafted -= 1,
		"missing site": func(o): o.collected.pop_back(),
		"lost carrier": func(o): o.core.items.porous_carrier -= 1,
		"wrong receipt": func(o): o.core.input_cursors.metal_plate = 3,
		"wrong fuel": func(o): o.entity_at(Line.GENERATOR).fuel[Line.Energy.CELL] -= 1,
		"missing production batch": func(o): o.batch_recipes.clear(),
		"broken power": func(o): o.power_links.pop_back(),
	}
	for label in mutations:
		var bad: Opening = roundtrip(m)
		if bad == null:
			return
		mutations[label].call(bad)
		_refuse(store, bad, label)
	for cell in [Line.PACK_BELT, Line.carrier_path()[0], Vector2i(-18, -7), CORNER]:
		var bad: Opening = roundtrip(m)
		if bad == null:
			return
		var belt := bad.entity_at(cell)
		belt.dir = (belt.dir + 2) % 4
		_refuse(store, bad, "reversed belt %s" % cell)


func _handoff(store: Store, m: Opening) -> Line:
	var before := _state(m)
	var stats := m.statistics.snapshot()
	var id := store.current_id()
	var seq := store.sequence
	var result := store.prepare_handoff(m)
	expect(result.ok, "prepare handoff " + str(result.get("reason", "")))
	if not result.ok:
		return null
	var line: Line = result.model
	expect(line.supply_id == Line.SUPPLY and not line is Opening, "normal v5 model")
	expect(m.supply_id == Rules.SUPPLY and _state(m) == before, "no mutation while preparing")
	expect(store.current_id() == id and store.sequence == seq, "no new world or save")
	expect(line.statistics.snapshot() == stats, "keep live statistics through the switch")
	# Only the two v6 records and the west output may change here. Inventory
	# moves on simulation ticks and no producer or belt should be rebuilt.
	before.erase("core_start")
	before.entities[0].erase("repaired")
	before.entities[0].outputs.OUT_W0 = {"item": "porous_carrier", "enabled": true, "cooldown_ticks": Line.Integrated.COOLDOWN_TICKS}
	expect(_state(line) == before, "same actor, time, remainder, kits, equipment IDs, cargo, batches, stock and power")
	_refuse(store, line, "already on v5")
	expect(not line.start_feed().ok and _state(line) == before, "no duplicate feed or cooldown reset")
	expect(Journey.new(line).stage == Journey.Stage.PLATES and line.bag.is_empty(), "no restart or pickup")
	return line


func _write_case(m: Opening, label: String) -> void:
	var store := WriteFault.new(folder.path_join(label))
	if not _create(store, m, label):
		return
	var main := store.path("autosave.json")
	var backup := store.path("autosave.bak.json")
	var meta := store.path("metadata.json")
	var pre_hash := FileAccess.get_sha256(main)
	var pre_meta := FileAccess.get_sha256(meta)
	var original := _state(m)
	var line := _handoff(store, m)
	if line == null:
		return
	expect(FileAccess.get_sha256(main) == pre_hash and FileAccess.get_sha256(meta) == pre_meta and not FileAccess.file_exists(backup), "no implicit publication")
	if label == "moving":
		line.advance(1.25)
		_check_moving(line)
	if label == "ready":
		var cells := Line.carrier_path()
		cells.append(Line.PACK_BELT)
		for cell in cells:
			var damaged := Codec.snapshot(line, ID, "reversed", 1)
			_reverse_belt(damaged, cell)
			var decoded := Codec.decode(damaged, ID)
			expect(not decoded.ok and decoded.reason.contains("组装机连接带"), "reject reversed service belt %s" % cell)
	if label == "failed":
		store.reject_next = true
		var attempt := store.save(line)
		expect(not attempt.ok and not store.reject_next and store.sequence == 1, "actual temporary write failure")
		expect(FileAccess.get_sha256(main) == pre_hash and FileAccess.get_sha256(meta) == pre_meta and not FileAccess.file_exists(backup), "failed save keeps v6 intact")
		expect(line.started() and line.supply_id == Line.SUPPLY, "failed save keeps live v5")
	elif label != "unsaved":
		var saved := store.save(line)
		expect(saved.ok and store.sequence == 2 and store.last_warning.is_empty(), "publish v5 " + str(saved.get("reason", "")))
		if not saved.ok:
			return
		expect(FileAccess.get_sha256(backup) == pre_hash, "backup is original v6")
		if label == "reversed":
			# Snapshot directly as save() does. A second JSON parse/stringify
			# would round the sub-tick remainder as well as changing the belt.
			var damaged := Codec.snapshot(line, store.current_id(), store.title, store.sequence)
			_reverse_belt(damaged, Line.carrier_path()[0])
			expect(store._write(main, JSON.stringify(damaged, "", true, true)).ok, "damage only the first west belt")
		elif label in ["backup", "broken"]:
			_break_save(main)
			if label == "broken":
				_break_save(backup)
	_deliver(line)
	expect(_state(m) == original, "advancing v5 does not alter the v6 source")


func _reverse_belt(document: Dictionary, cell: Vector2i) -> void:
	for e in document.state.entities:
		if e.type == "belt" and Vector2i(e.x, e.z) == cell:
			e.dir = (int(e.dir) + 2) % 4
			return
	expect(false, "missing fixture belt %s" % cell)


func _break_save(file_path: String) -> void:
	var file := FileAccess.open(file_path, FileAccess.WRITE)
	expect(file != null, "open isolated fixture")
	if file != null:
		file.store_string("{}")
		file.close()


func _check_moving(m: Line) -> void:
	expect(m.core.items.get("porous_carrier") == 1 and m.entity_at(Line.carrier_path()[0]).cargo == "porous_carrier", "first carrier on west belt")
	expect(m.material_balance().balanced, "carrier in transit balanced")


func _deliver(m: Line) -> void:
	var received: int = m.core.items.get("metal_plate", 0)
	# At the earliest valid handoff even the first ore may still be on
	# the belt. Observe both arrivals, bounded by the return probe horizon.
	for i in 432:
		m.advance(0.25)
		if m.core.items.get("metal_plate", 0) > received and m.entity_at(Line.PRESS).input.get("porous_carrier", 0) == 2:
			break
	expect(m.entity_at(Line.PRESS).input == {"porous_carrier": 2} and not m.core.items.has("porous_carrier"), "two actual arrivals")
	expect(m.core.items.get("metal_plate", 0) > received and m.plate_offer(m.core.id, false).ok, "production continues and plates available")
	expect(m.bag.is_empty() and m.plates_fed() == 0 and m.completed_by_recipe.construction_assembly == 0, "no plate withdrawal or investment")
	expect(Journey.new(m).stage == Journey.Stage.PLATES and not m.start_feed().ok, "remain at pickup")
	expect(m.material_balance().balanced and roundtrip(m) != null, "post-feed conservation")


func _read_case(label: String) -> void:
	var store := Store.new(folder.path_join(label))
	var worlds := store.list_worlds()
	expect(worlds.size() == 1, "one world " + label)
	if worlds.size() != 1:
		return
	var meta: Dictionary = worlds[0]
	var result := store.load_world(meta.world_id)
	if label == "broken":
		expect(not result.ok and not store.loaded and store.sequence == 0, "two damaged files fail explicitly")
		return
	expect(result.ok and store.current_id() == meta.world_id and store.title == label, "read " + label)
	if not result.ok:
		return
	var backup := label in ["backup", "reversed"]
	var opening := backup or label in ["unsaved", "failed"]
	expect(result.source == ("backup" if backup else "main") and store.last_warning.is_empty() != backup, "reported source " + label)
	expect(store.sequence == (1 if opening else 2), "restored sequence " + label)
	if not backup:
		expect(meta.sha256 == FileAccess.get_sha256(store.path("autosave.json")) and meta.sequence == store.sequence, "main matches summary")
		expect(meta.supply_id == result.document.supply_id, "supply matches summary")
	var m: Line = result.model
	expect(m.material_balance().balanced and m.connected_corner() == CORNER and m.bag.is_empty(), "route and material restored")
	if opening:
		expect(m is Opening and m.supply_id == Rules.SUPPLY and not m.started(), "restore v6 before confirmation")
		if not m is Opening:
			return
		m = _handoff(store, m)
		if m == null:
			return
	else:
		expect(not m is Opening and m.supply_id == Line.SUPPLY and m.started(), "restore live v5")
		expect(not result.document.state.has("core_start") and not m.core.has("repaired"), "v6 records gone")
		_refuse(store, m, "no second handoff on continue")
	if label == "moving":
		_check_moving(m)
	else:
		expect(m.core.items.get("porous_carrier") == 2 and m.core.outputs.OUT_W0.cooldown_ticks == Line.Integrated.COOLDOWN_TICKS, "before first dispatch")
		expect(m.core.items.get("metal_plate", 0) == (0 if label == "early" else 5), "exact receipt count")
		expect(m.entity_at(Line.PRIMARY).processing and _in_transit_line(m), "live furnace and plate cargo restored")
	_deliver(m)


func _in_transit_line(m: Line) -> bool:
	return m.entities.any(func(e): return e.get("cargo") == "metal_plate")
