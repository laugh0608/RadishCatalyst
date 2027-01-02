extends SceneTree

## Headless M2-A verification probe: validates M1->M2 handoff guards,
## bottleneck telemetry, spill stop, >360 kW overload + peak shaving,
## baseline comparison, and cross-process save/load conservation.
const Setup := preload("res://scripts/world/world_setup.gd")
const Line := preload("res://scripts/core/first_run_model.gd")
const OpsModel := preload("res://scripts/core/operations_model.gd")
const Store := preload("res://scripts/save/store.gd")
const FormalCodec := preload("res://scripts/save/formal_codec.gd")

var checks := 0
var failures := 0


func expect(cond: bool, label: String) -> void:
	checks += 1
	if not cond:
		failures += 1
		push_error("FAIL: " + label)


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var batch := args[0] if args.size() >= 1 and args[0].is_valid_identifier() else "default_m2a"
	var folder := ProjectSettings.globalize_path(
		"res://../tools/runtime-intake/check-runs/formal-first-run/m2_ops/"
	).path_join(batch)
	DirAccess.make_dir_recursive_absolute(folder)
	var m1: Line = _build_completed_m1()
	if m1 == null:
		quit(1)
		return
	var store := Store.new(folder)
	var created: Dictionary = store.create(m1, "m2-ops-test")
	expect(created.ok, "create M1 completed fixture world")
	var v5_seq: int = store.sequence

	# Guard: too far from core must fail without mutating M1.
	m1.actor.x = -24.0
	m1.actor.z = -10.0
	var far := store.prepare_ops_handoff(m1)
	expect(not far.ok, "reject ops handoff when far from core")
	expect(m1.supply_id == Line.SUPPLY, "M1 supply untouched after rejected handoff")

	# Valid handoff near core; disk sequence must not change yet.
	m1.actor.x = -8.0
	m1.actor.z = 20.5
	var handoff := store.prepare_ops_handoff(m1)
	expect(handoff.ok, "handoff completed M1 world to factory_m2_ops_v1")
	expect(store.sequence == v5_seq, "handoff does not write disk")
	if not handoff.ok:
		quit(1)
		return
	var ops: OpsModel = handoff.model
	expect(ops.supply_id == OpsModel.SUPPLY, "candidate uses factory_m2_ops_v1")
	expect(ops.material_balance().balanced, "material balance holds right after handoff")

	# Bottleneck 1: running generator on 144 kW grid wastes cells; stopping fixes it.
	ops.advance(65.0)
	var before_stop: Dictionary = ops.ops_snapshot(60)
	expect(int(before_stop.sampled_seconds) == 60, "60s stats window populated")
	expect(float(before_stop.power.request_kw) < 360.0, "dual-furnace load stays below 360 kW base")
	expect(float(before_stop.power.generator_kw) > 0.0, "running generator burns cells despite base capacity")
	var gen := ops.entity_at(Line.GENERATOR)
	ops.actor.x = float(gen.x)
	ops.actor.z = float(gen.z) - 0.5
	expect(not ops.salvage(int(gen.id), true).ok, "M2-A forbids salvaging unique generator")
	expect(ops.set_device_enabled(int(gen.id), false).ok, "stop generator to preserve cells")
	var cells_before := ops.seconds_left()
	ops.advance(15.0)
	expect(is_equal_approx(ops.seconds_left(), cells_before), "stopped generator preserves cell time")
	var after_stop: Dictionary = ops.ops_snapshot(60)
	var stop_diff: Dictionary = OpsModel.compare_snapshots(before_stop, after_stop)
	expect(float(after_stop.power.generator_kw) == 0.0 and float(after_stop.power.spill_kw) == 0.0, "generator output and spill drop to zero")
	expect(float(stop_diff.elapsed_seconds) >= 14.9, "baseline delta tracks elapsed time")

	# Lock M2-B research and allow direct_sintering recipe toggle on free refinery.
	ops.actor.x = -8.0
	ops.actor.z = 20.5
	expect(not ops.research_status(ops.Progression.POWDERS).ok, "M2-B powder research stays locked")
	expect(not ops.research_status(ops.Progression.CELLS).ok, "M2-B cell research stays locked")

	# Expand load above 360 kW using real mined ore & crystal (no starting_items cheat).
	var crystal_site := Vector2i(-20, -1)
	var crystal_col := ops.place("collector", crystal_site, 0)
	expect(crystal_col.ok, "place real crystal collector at (-20, -1)")
	var junc := ops.place("power_junction", Vector2i(-18, 6), 0)
	expect(junc.ok, "place expansion power junction at (-18, 6)")
	ops.advance(6.0)
	var mine_unit := ops.entity_at(Line.MINE)
	var crystal_unit := ops.entity_at(crystal_site)
	expect(int(mine_unit.buffer.get("iron_ore", 0)) >= 10, "iron collector accumulated real ore buffer")
	expect(int(crystal_unit.buffer.get("crystal", 0)) >= 3, "crystal collector mined real crystal")

	ops.kits.refinery += 5
	var extra_sites: Array[Vector2i] = [
		Vector2i(-20, 6), Vector2i(-17, 6), Vector2i(-15, 6), Vector2i(-20, 9), Vector2i(-17, 9),
	]
	var extra_furnaces: Array[Dictionary] = []
	for cell in extra_sites:
		var placed := ops.place("refinery", cell, 0)
		expect(placed.ok, "place expansion refinery at %s" % str(cell))
		if placed.ok:
			extra_furnaces.append(placed.entity)
	# Switch one empty extra furnace to direct_sintering and feed real crystal;
	# feed remaining four refineries with real iron ore from the iron collector buffer.
	var sinter_target: Dictionary = extra_furnaces[0]
	ops.actor.x = float(sinter_target.x)
	ops.actor.z = float(sinter_target.z) - 0.5
	expect(ops.change_recipe(int(sinter_target.id), "direct_sintering").ok, "switch refinery to direct_sintering")
	ops.Items.add(crystal_unit.buffer, "crystal", -3)
	ops.Items.add(sinter_target.input, "crystal", 3)
	for i in range(1, extra_furnaces.size()):
		ops.Items.add(mine_unit.buffer, "iron_ore", -2)
		ops.Items.add(extra_furnaces[i].input, "iron_ore", 2)
	ops.revision += 1

	ops.advance(0.2)
	var overload: Dictionary = ops.ops_snapshot(60)
	expect(float(overload.power.request_kw) > 360.0, "expanded factory crosses 360 kW base limit")
	expect(bool(overload.power.slowed) and float(overload.power.deficit_kw) > 0.0, "overload causes real deficit and slowdown")
	expect(float(overload.power.ratio) < 1.0, "power allocation ratio drops below 100%")

	# Re-enable preserved generator to shave peak load back to 100% speed.
	ops.actor.x = float(gen.x)
	ops.actor.z = float(gen.z) - 0.5
	expect(ops.set_device_enabled(int(gen.id), true).ok, "re-enable generator for peak shaving")
	ops.advance(0.2)
	var recovered: Dictionary = ops.ops_snapshot(60)
	expect(not bool(recovered.power.slowed) and float(recovered.power.deficit_kw) <= 1e-6, "generator restores full speed above 360 kW")

	# Persist ops_v1 world and verify roundtrip + M1 backup integrity.
	var saved := store.save(ops)
	expect(saved.ok and int(saved.sequence) == v5_seq + 1, "save factory_m2_ops_v1 increments sequence")
	var reader := Store.new(folder)
	var loaded := reader.load_world(store.current_id())
	expect(loaded.ok and loaded.model is OpsModel, "reload factory_m2_ops_v1 from disk")
	if loaded.ok:
		var reloaded: OpsModel = loaded.model
		expect(reloaded.supply_id == OpsModel.SUPPLY, "reloaded supply is factory_m2_ops_v1")
		expect(reloaded.material_balance().balanced, "reloaded ops world remains materially balanced")
		expect(reloaded.entities.size() == ops.entities.size(), "reloaded entity count matches")
	var backup_doc: Variant = JSON.parse_string(FileAccess.get_file_as_string(store.path("autosave.bak.json")))
	var backup_decoded := FormalCodec.decode(backup_doc, store.current_id())
	expect(backup_decoded.ok and backup_decoded.model is Line, "previous M1 v5 world preserved in autosave.bak.json")

	print("M2 ops probe: %d assertions, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)


func _build_completed_m1() -> Line:
	var built := Setup.build_prebuilt()
	expect(built.ok, "build prebuilt v5 world")
	if not built.ok:
		return null
	var m: Line = built.model
	m.actor.x = -8.0
	m.actor.z = 20.5
	expect(m.start_feed().ok, "start carrier feed")
	var mine := m.entity_at(Line.MINE)
	m.actor.x = float(mine.x)
	m.actor.z = float(mine.z) + 2.5
	expect(m.set_device_enabled(int(mine.id), true).ok, "enable iron collector")
	m.actor.x = float(Line.RETURN_HEAD.x)
	m.actor.z = float(Line.RETURN_HEAD.y)
	expect(m.connect_return(Vector2i(-8, 17)).ok, "connect main return")
	for _i in 600:
		if m.core.items.get("metal_plate", 0) >= Line.PLATES:
			break
		m.advance(0.25)
	m.actor.x = -8.0
	m.actor.z = 20.5
	expect(m.move_plates(int(m.core.id), false, Line.PLATES).ok, "take plates from core")
	var press := m.entity_at(Line.PRESS)
	m.actor.x = float(press.x)
	m.actor.z = float(press.z)
	expect(m.move_plates(int(press.id), true, Line.PLATES).ok, "feed plates to assembler")
	for _i in 600:
		if m.core.items.get("construction_pack", 0) >= Line.PACKS:
			break
		m.advance(0.25)
	m.actor.x = -8.0
	m.actor.z = 20.5
	expect(m.build_kit().ok, "assemble second refinery")
	var gen := m.entity_at(Line.GENERATOR)
	m.actor.x = float(gen.x)
	m.actor.z = float(gen.z)
	expect(m.set_device_enabled(int(gen.id), true).ok, "start north generator")
	expect(m.build_furnace(Line.DEFAULT_SITE).ok, "place north refinery")
	var north := m.second_furnace()
	m.actor.x = float(north.x)
	m.actor.z = float(north.z)
	expect(m.connect_furnace().ok and m.connect_furnace().ok, "connect north belts")
	for _i in 600:
		if m.north_delivered():
			break
		m.advance(0.25)
	m.actor.x = float(Line.LINK.x) - 1.2
	m.actor.z = float(Line.LINK.y) + 0.5
	expect(m.bridge_grid().ok, "bridge north grid to core")
	expect(m.first_expansion_placed and m.north_delivered() and m.linked(), "M1 main completion facts hold")
	return m
