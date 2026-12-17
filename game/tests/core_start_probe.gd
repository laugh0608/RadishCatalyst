extends "res://tests/first_run_probe.gd"

const Opening := preload("res://scripts/core/core_start_model.gd")
const Rules := Opening.Start
const Store := preload("res://scripts/save/store.gd")
const CASES := ["gathered", "pressed", "repaired"]
var folder: String


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2 or args[0] not in ["write", "read"] or not args[1].is_valid_identifier():
		push_error("Expected write|read and an isolated batch name")
		quit(2)
		return
	folder = ProjectSettings.globalize_path("res://../tools/runtime-intake/check-runs/formal-first-run/core_start/").path_join(args[1])
	print("Core start: ", folder)
	if args[0] == "write":
		if DirAccess.dir_exists_absolute(folder):
			push_error("Use a fresh batch")
			quit(2)
			return
		_exercise()
		_combinations()
	else:
		for checkpoint in CASES:
			_resume(checkpoint)
	print("Core start %s: %d assertions, %d failures" % [args[0], checks, failures])
	quit(0 if failures == 0 else 1)


func _pickup(m: Opening, site: String) -> void:
	var point := Rules.center(site)
	locate(m, point.x, point.y)
	expect(m.gather(site).ok, "pickup " + site)
	expect(not m.gather(site).ok, "one use " + site)


func _save(m: Opening, checkpoint: String) -> void:
	var result := Store.new(folder.path_join(checkpoint)).create(m, checkpoint)
	expect(result.ok, "save %s %s" % [checkpoint, result.get("reason", "")])


func _exercise() -> void:
	var m: Opening = Setup.build(true).model
	expect(m.entities.size() == 1 and m.bag.is_empty() and m.core.items.is_empty(), "only a dormant core")
	expect(not m.core.repaired and m.power_state().available_kw == 0 and m.feedback(m.core).kind == "waiting", "no power")
	expect(not m.started() and not m.repair().ok and not m.start_feed().ok, "no seal or feed")
	expect(not m.research(m.Progression.ASSEMBLY).ok and not m.place("belt", Vector2i.ZERO).ok, "no bypass")
	expect(not m.gather("bogus").ok and not m.gather("yard_resin").ok, "unknown and distant")
	expect(roundtrip(m) != null, "fresh")
	var offline := Codec.snapshot(m, ID, "offline", 1)
	offline.state.generated = 1
	expect(not Codec.decode(offline, ID).ok, "offline factory cannot produce")
	offline.state.generated = 0
	offline.state.entities[0].repaired = true
	expect(not Codec.decode(offline, ID).ok, "cannot forge repair")
	m.advance(1.1)
	_pickup(m, "yard_resin")
	expect(not m.craft_seals(1).ok and m.bag == {Rules.RESIN: 3}, "one ingredient")
	_save(m, "gathered")
	_pickup(m, "yard_scrap")
	expect(m.craft_limit() == 3, "three available")
	var before := Codec.snapshot(m, ID, "p", 1)
	for n in [0, -1, 4, true, 1.5, "1"]:
		expect(not m.craft_seals(n).ok, "invalid amount")
	expect(Codec.snapshot(m, ID, "p", 1).state == before.state, "atomic refusal")
	expect(m.craft_seals(1).ok and m.craft_seals(2).ok and m.bag == {Rules.SEAL: 3}, "split pressing")
	expect(not m.repair().ok and not m.core.repaired, "repair requires proximity")
	_save(m, "pressed")
	locate(m, -8, 20.5)
	expect(m.repair().ok and m.bag == {Rules.SEAL: 2}, "repair debit")
	expect(m.power_state().available_kw == 360 and m.feedback(m.core).kind == "ready", "live grid")
	expect(m.core.items == {"porous_carrier": 2} and m.core.input_cursors.is_empty(), "stock, no delivery")
	expect(m.researched.has(m.Progression.ASSEMBLY) and not m.started(), "research, no feed")
	expect(m.statistics.totals.consumed == {"metal_plate": 4, "porous_carrier": 1}, "one payment")
	expect(not m.repair().ok and not m.start_feed().ok and not m.transfer(m.core.id, "porous_carrier", false, true).ok, "no repeat or withdrawal")
	expect(not m.place("collector", Line.MINE).ok and not m.build_kit().ok, "no starter kit bypass")
	m.advance(1.0)
	expect(m.material_balance().balanced and m.generated == 0 and m.completed == 0, "separate counters")
	_save(m, "repaired")
	_corruption(m)
	var full := Opening.new()
	full.bag[Rules.RESIN] = 199
	locate(full, -12.5, 19.5)
	expect(not full.gather("yard_scrap").ok and full.collected.is_empty() and full.bag.size() == 1, "full bag leaves site")


func _combinations() -> void:
	# Every subset, independent of the suggested route, before and after repair.
	var sites := Rules.SITES.keys()
	for mask in (1 << sites.size()):
		var m := Opening.new()
		for i in sites.size():
			if mask & (1 << i):
				_pickup(m, sites[i])
		var limit := m.craft_limit()
		for count in range(limit + 1):
			if count > 0:
				expect(m.craft_seals(1).ok, "craft one")
			var loaded: Opening = roundtrip(m)
			if loaded == null:
				return
			locate(loaded, -8, 20.5)
			expect(loaded.repair().ok == (count > 0), "repair needs a seal")
			if count > 0:
				expect(roundtrip(loaded) != null, "repaired subset")


func _corruption(m: Opening) -> void:
	var valid := Codec.snapshot(m, ID, "p", 1)
	for mutate in [
		func(s): s.erase("core_start"),
		func(s): s.core_start.collected.append("unknown"),
		func(s): s.core_start.collected.append("yard_resin"),
		func(s): s.core_start.crafted = 2.5,
		func(s): s.core_start.crafted = 4,
		func(s): s.bag.seal += 1,
		func(s): s.bag.iron_scrap = 1,
		func(s): s.entities[0].items.metal_plate = 4,
		func(s): s.entities[0].repaired = false,
		func(s): s.entities[0].erase("repaired"),
		func(s): s.entities[0].outputs.OUT_W0.item = "porous_carrier",
		func(s): s.kits.collector += 1,
		func(s): s.research.erase("precision_assembly"),
		func(s): s.generated = 1,
		func(s): s.extracted_by_item.iron_ore = 1,
		func(s): s.discovery.passages.outer = true,
		func(s): s.completed_by_recipe.direct_refining = 1,
	]:
		var damaged := valid.duplicate(true)
		mutate.call(damaged.state)
		expect(not Codec.decode(damaged, ID).ok, "v6 rejects invalid state")
	var legacy := Codec.snapshot(Setup.build().model, ID, "v5", 1)
	expect(legacy.supply_id == Line.SUPPLY and not legacy.state.has("core_start") and Codec.decode(legacy, ID).ok, "default is v5")
	legacy.state.core_start = valid.state.core_start
	expect(not Codec.decode(legacy, ID).ok, "old supply rejects start records")
	legacy.state.erase("core_start")
	legacy.state.entities[0].repaired = false
	expect(not Codec.decode(legacy, ID).ok, "old supply rejects repair field")


func _resume(checkpoint: String) -> void:
	var store := Store.new(folder.path_join(checkpoint))
	var worlds := store.list_worlds()
	expect(worlds.size() == 1, checkpoint)
	if worlds.size() != 1:
		return
	var result := store.load_world(worlds[0].world_id)
	expect(result.ok and result.source == "main" and result.model is Opening, "read " + checkpoint)
	if not result.ok:
		return
	var m: Opening = result.model
	expect(m.material_balance().balanced and m.power_state().available_kw == (360 if checkpoint == "repaired" else 0), "power and stock")
	locate(m, -3.5, 19.5)
	expect(not m.gather("yard_resin").ok, "collected stays empty")
	if checkpoint == "gathered":
		_pickup(m, "yard_scrap")
		expect(m.craft_seals(3).ok, "craft after load")
	locate(m, -8, 20.5)
	expect(m.repair().ok == (checkpoint != "repaired"), "pay once across processes")
	expect(m.bag == {Rules.SEAL: 2} and m.core.items == {"porous_carrier": 2}, "same outcome")
	_pickup(m, "west_scrap")
	_pickup(m, "west_resin")
	expect(m.craft_seals(1).ok and m.crafted == 4 and m.bag == {Rules.SEAL: 3}, "three frame seals remain")
	expect(roundtrip(m) != null and store.save(m).ok, "resave")
