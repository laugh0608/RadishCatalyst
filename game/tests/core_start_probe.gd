extends "res://tests/first_run_probe.gd"

const Opening := preload("res://scripts/core/core_start_model.gd")
const Rules := Opening.Start
const Store := preload("res://scripts/save/store.gd")
const REPAIR_CASES := ["gathered", "pressed", "repaired"]
const ORE_CASES := ["assembled", "installed", "first_ore"]
var folder: String


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2 or args[0] not in ["write", "read", "read_repair"] or not args[1].is_valid_identifier():
		push_error("Expected write|read|read_repair and an isolated batch name")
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
		_first_ore()
	else:
		for checkpoint in REPAIR_CASES:
			_resume(checkpoint, args[0] == "read_repair")
		if args[0] == "read":
			for checkpoint in ORE_CASES:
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


func _refuse_frame(m: Opening, type: String, label: String) -> void:
	var before: Dictionary = Codec.snapshot(m, ID, "frame", 1).state
	expect(not m.frame_offer(type).ok and not m.assemble_frame(type).ok, label)
	expect(Codec.snapshot(m, ID, "frame", 1).state == before, label + " leaves all state untouched")


func _exercise() -> void:
	var m: Opening = Setup.build()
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
	_refuse_frame(m, "collector", "portable assembly requires a repaired core")
	_save(m, "pressed")
	locate(m, -8, 20.5)
	expect(not m.assemble_collector().ok and not m.install_grid().ok, "repair first even with spare seals")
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
	expect(m.assembly_offer().ok and m.assemble_collector().ok, "spare seal needs no extra craft")
	expect(m.bag == {Rules.SEAL: 1} and not m.assemble_collector().ok, "one frame, even with a spare seal")
	expect(roundtrip(m) != null, "assembly with a spare seal")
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
	var legacy := Codec.snapshot(Setup.build_prebuilt().model, ID, "v5", 1)
	expect(legacy.supply_id == Line.SUPPLY and not legacy.state.has("core_start") and Codec.decode(legacy, ID).ok, "prebuilt v5 has no opening fields")
	legacy.state.core_start = valid.state.core_start
	expect(not Codec.decode(legacy, ID).ok, "old supply rejects start records")
	legacy.state.erase("core_start")
	legacy.state.entities[0].repaired = false
	expect(not Codec.decode(legacy, ID).ok, "old supply rejects repair field")


func _resume(checkpoint: String, read_only := false) -> void:
	var store := Store.new(folder.path_join(checkpoint))
	var worlds := store.list_worlds()
	expect(worlds.size() == 1, checkpoint)
	if worlds.size() != 1:
		return
	var result := store.load_world(worlds[0].world_id)
	expect(result.ok and result.source == "main" and result.model is Opening, "read " + checkpoint)
	if not result.ok:
		return
	if store.sequence != 1:
		expect(false, "Expected original sequence 1 for %s. Use a fresh write batch or a copy of its first save." % checkpoint)
		return
	var m: Opening = result.model
	if checkpoint in ORE_CASES:
		_resume_ore(m, checkpoint)
		expect(store.save(m).ok, "resave " + checkpoint)
		return
	expect(m.material_balance().balanced and m.power_state().available_kw == (360 if checkpoint == "repaired" else 0), "power and stock")
	locate(m, -3.5, 19.5)
	expect(not m.gather("yard_resin").ok, "collected stays empty")
	if checkpoint == "gathered":
		_pickup(m, "yard_scrap")
		expect(m.craft_seals(3).ok, "craft after load")
	locate(m, -8, 20.5)
	expect(m.repair().ok == (checkpoint != "repaired"), "pay once across processes")
	expect(m.bag == {Rules.SEAL: 2} and m.core.items == {"porous_carrier": 2}, "same outcome")
	if read_only:
		# Previous versions' three checkpoints stay reusable as compatibility fixtures.
		expect(not m.collector_assembled() and m.kits.collector == 2, "sealed frame on original save")
		expect(m.assembly_offer().ok and m.assemble_collector().ok, "assemble after old save " + checkpoint)
		expect(m.kits.collector == 3 and m.bag == {Rules.SEAL: 1}, "only one seal charged")
		expect(roundtrip(m) != null, "first-batch world as second-batch snapshot")
		return
	_pickup(m, "west_scrap")
	_pickup(m, "west_resin")
	expect(m.craft_seals(1).ok and m.crafted == 4 and m.bag == {Rules.SEAL: 3}, "three frame seals remain")
	expect(roundtrip(m) != null and store.save(m).ok, "resave")


func _first_ore() -> void:
	# Reproduce the single-seal route without opening the player's saved world.
	var m := Opening.new()
	_pickup(m, "yard_scrap")
	_pickup(m, "yard_resin")
	locate(m, -8, 20.5)
	expect(m.craft_seals(1).ok and m.repair().ok, "one seal spent on repair")
	m = roundtrip(m)
	if m == null:
		return
	expect(m.bag == {Rules.SCRAP: 4, Rules.RESIN: 2}, "original remainder")
	expect(not m.assembly_offer().ok and not m.assemble_collector().ok, "need a second seal")
	expect(m.craft_seals(1).ok and not m.install_grid().ok, "grid requires assembly")
	locate(m, -29, -11)
	expect(not m.near_entity(m.core) and not m.install_collector().ok, "no free kit at the mine")
	_refuse_frame(m, "refinery", "portable assembly still requires the collector first")
	_refuse_frame(m, "cell_generator", "no portable industrial equipment")
	expect(m.assembly_offer().ok and m.assemble_frame("collector").ok and m.collector_assembled(), "portable collector")
	_refuse_frame(m, "collector", "no duplicate portable collector")
	expect(m.kits.collector == 3 and m.assembly_counts.collector == 0, "frame kept separate from industrial count")
	expect(m.bag == {Rules.SCRAP: 2, Rules.RESIN: 1} and m.material_balance().balanced, "assembly debit")
	_save(m, "assembled")
	var lost_kit := Codec.snapshot(m, ID, "pending", 1)
	lost_kit.state.kits.collector -= 1
	expect(not Codec.decode(lost_kit, ID).ok, "assembly cannot lose the paid kit")
	expect(not m.install_grid().ok and not m.install_collector().ok, "need grid confirmed at the core")
	locate(m, -8, 20.5)
	_refuse_frame(m, "collector", "core cannot reissue the portable collector")
	var before := Codec.snapshot(m, ID, "p", 1)
	expect(not m.place("power_junction", Vector2i(-24, -10)).ok, "no partial grid")
	expect(not m.start_collector().ok and not m.install_collector().ok, "no prebuilt collector")
	expect(m.grid_offer().ok, "preview the full grid")
	expect(Codec.snapshot(m, ID, "p", 1).state == before.state, "preview or refusal cannot spend the grid")
	expect(m.install_grid().ok and m.grid_installed() and not m.install_grid().ok, "one grid")
	expect(m.entities.size() == 7 and m.kits.power_junction == 6, "exactly six junctions paid")
	expect(roundtrip(m) != null, "grid before installation")
	var partial := Codec.snapshot(m, ID, "grid", 1)
	partial.state.entities.pop_back()
	partial.state.next_id -= 1
	partial.state.kits.power_junction += 1
	partial.state.power_links = partial.state.power_links.filter(func(pair): return partial.state.next_id not in pair)
	expect(not Codec.decode(partial, ID).ok, "refund cannot legitimize a partial grid")
	expect(not m.install_collector().ok, "no remote install")
	locate(m, -27, -11)
	expect(not m.install_collector().ok and m.kits.collector == 3, "actor blocks placement")
	locate(m, -29, -11)
	before = Codec.snapshot(m, ID, "p", 1)
	expect(not m.install_collector(Line.MINE + Vector2i.RIGHT).ok, "wrong anchor")
	expect(not m.install_collector(Line.MINE, 1).ok, "wrong direction")
	expect(not m.place("collector", Line.MINE).ok, "generic placement cannot spend the frame")
	m.automatic_power = false
	var node := m.entity_at(Line.JUNCTIONS[0])
	expect(m.disconnect_power(node.id, m.entity_at(Line.JUNCTIONS[1]).id).ok, "isolate mine junction")
	expect(not m.install_collector().ok, "junction without supply cannot enable installation")
	m.automatic_power = true
	m._refresh_automatic_power()
	expect(m.mine_offer().ok, "preview after reconnecting")
	expect(Codec.snapshot(m, ID, "p", 1).state == before.state, "invalid placement retains kit and grid")
	expect(m.install_collector().ok and not m.install_collector().ok, "install once")
	var unit := m.entity_at(Line.MINE)
	if unit.is_empty():
		expect(false, "missing collector")
		return
	expect(not m.salvage(unit.id, true).ok and m.kits.collector == 2, "installed frame cannot be collected again")
	expect(unit.mineral == "iron_ore" and unit.dir == 0 and not unit.enabled, "dormant iron collector")
	var outlet := Line.port(unit, "output")
	expect(Vector2i(outlet.x + outlet.dx, outlet.z + outlet.dz) == Vector2i(-26, -11), "east outlet for the later belt")
	expect(unit.power_node_id == node.id, "nearest connected junction")
	m.advance(2)
	expect(unit.progress == 0 and unit.buffer.is_empty() and m.generated == 0, "idle machine cannot mine")
	_save(m, "installed")
	locate(m, -8, 20.5)
	expect(not m.start_collector().ok, "no remote start")
	locate(m, -29, -11)
	expect(m.start_collector().ok and not m.start_collector().ok, "single start")
	_power_loss(m, unit)
	expect(unit.buffer == {"iron_ore": 1} and m.outlet_ore() == 1 and m.generated == 1 and m.extracted_by_item.iron_ore == 1, "first real ore")
	expect(not m.transfer(unit.id, "iron_ore", false, true).ok, "no manual withdrawal")
	expect(m.material_balance().balanced and not m.started() and m.completed == 0, "no feed or smelting")
	_save(m, "first_ore")
	_ore_corruption(m)


func _power_loss(m: Opening, unit: Dictionary) -> void:
	var half := m.collector_cycle(unit) / 2
	m.advance(half)
	var progress: float = unit.progress
	expect(progress > 0 and unit.buffer.is_empty(), "no early ore")
	# Cut this endpoint in a test model only. Rejoin the same automatic grid.
	m.automatic_power = false
	expect(m.disconnect_power(unit.power_node_id, unit.id).ok, "test disconnect")
	m.advance(2)
	expect(unit.progress == progress and m.generated == 0, "no work without power")
	m.automatic_power = true
	m._refresh_automatic_power()
	expect(m.set_device_enabled(unit.id, false).ok, "stop mid-cycle")
	m.advance(2)
	expect(unit.progress == progress and m.generated == 0, "no work while stopped")
	expect(roundtrip(m) != null, "stopped mid-cycle")
	expect(m.start_collector().ok, "restart")
	m.advance(half)


func _ore_corruption(m: Opening) -> void:
	var good := Codec.snapshot(m, ID, "first", 1)
	var mutations := {
		"duplicate frame": func(s): s.kits.collector += 1,
		"free junction": func(s): s.kits.power_junction += 1,
		"industrial assembly": func(s): s.assembly_counts.collector = 1,
		"refunded seal": func(s): s.bag.seal = 1,
		"moved junction": func(s): s.entities[1].x += 1,
		"missing link": func(s): s.power_links.pop_back(),
		"manual grid": func(s): s.automatic_power = false,
		"disconnected endpoint": func(s): s.entities[-1].power_node_id = 0,
		"wrong direction": func(s): s.entities[-1].dir = 1,
		"wrong mineral": func(s): s.entities[-1].mineral = "crystal",
		"wrong anchor": func(s): s.entities[-1].x -= 1,
		"missing switch": func(s): s.entities[-1].erase("enabled"),
		"negative progress": func(s): s.entities[-1].progress = -1,
		"fractional power tick": func(s): s.entities[-1].progress = m.STEP / 2,
		"almost complete tick": func(s): s.entities[-1].progress = 1.0 - 1.0e-12,
		"completed cycle": func(s): s.entities[-1].progress = 1.0,
		"extra ore": func(s): s.entities[-1].buffer.iron_ore += 1,
		"wrong extraction": func(s): s.extracted_by_item.iron_ore += 1,
		"wrong production": func(s): s.generated += 1,
	}
	for label in mutations:
		var broken := good.duplicate(true)
		mutations[label].call(broken.state)
		expect(not Codec.decode(broken, ID).ok, "reject " + label)
	# An internally balanced shipment is still impossible before its first cycle.
	var too_early := good.duplicate(true)
	too_early.state.time = 0.0
	too_early.state.statistics_ticks = 0
	expect(not Codec.decode(too_early, ID).ok, "reject first ore without time to mine")


func _resume_ore(m: Opening, checkpoint: String) -> void:
	expect(m.collector_assembled() and m.assembly_counts.collector == 0 and m.crafted == 2, "one starter frame")
	expect(m.bag == {Rules.SCRAP: 2, Rules.RESIN: 1} and m.material_balance().balanced, "no repeated charge")
	expect(m.core.items == {"porous_carrier": 2} and m.power_state().available_kw == 360, "core stock and power")
	locate(m, -8, 20.5)
	expect(not m.assemble_collector().ok and not m.repair().ok, "no reissue on continue")
	if checkpoint == "assembled":
		expect(not m.grid_installed() and m.kits.collector == 3 and m.entities.size() == 1, "pending kit restored")
		expect(m.install_grid().ok, "build grid after continue")
		locate(m, -29, -11)
		expect(m.install_collector().ok, "place saved kit")
	else:
		expect(m.grid_installed() and not m.install_grid().ok, "no duplicate grid")
		locate(m, -29, -11)
	var unit := m.entity_at(Line.MINE)
	expect(not unit.is_empty() and m.kits.collector == 2 and not m.install_collector().ok, "single installation")
	if unit.is_empty():
		return
	if checkpoint == "first_ore":
		expect(unit.enabled and unit.buffer == {"iron_ore": 1} and m.generated == 1, "ore survives unchanged")
		m.advance(m.collector_cycle(unit) / 2)
		expect(unit.progress > 0 and unit.buffer.iron_ore == 1 and m.generated == 1, "no duplicated ore")
	else:
		expect(not unit.enabled and unit.buffer.is_empty() and m.generated == 0, "continue dormant")
		expect(m.start_collector().ok, "start after continue")
		m.advance(m.collector_cycle(unit))
		expect(unit.buffer == {"iron_ore": 1} and m.generated == 1, "one ore from resumed machine")
	expect(m.material_balance().balanced and roundtrip(m) != null, "balanced first ore " + checkpoint)
