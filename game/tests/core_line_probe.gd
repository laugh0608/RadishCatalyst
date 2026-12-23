extends "res://tests/core_start_probe.gd"

## Exercise real production in v6. Position changes and clock advances are
## synthetic. No player world or prebuilt line supplies an item to this probe.
const CHECKPOINTS := ["multi_ore", "working", "transit", "received", "before_feed"]
const PENDING := {"refinery_kit": "refinery", "assembler_kit": "assembler"}
const CORNER := Vector2i(-9, 19)
const OpeningJourney := preload("res://scripts/world/core_start_journey.gd")


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2 or args[0] not in ["write", "read", "read_legacy"] or not args[1].is_valid_identifier():
		push_error("Expected write|read|read_legacy and an isolated batch name")
		quit(2)
		return
	folder = ProjectSettings.globalize_path("res://../tools/runtime-intake/check-runs/formal-first-run/core_line/").path_join(args[1])
	print("Core line: ", folder)
	if args[0] == "write":
		if DirAccess.dir_exists_absolute(folder):
			push_error("Use a fresh batch")
			quit(2)
			return
		_prepared_route()
		_return_for_frame()
	else:
		for checkpoint in CHECKPOINTS:
			_load_line(checkpoint)
		# Only explicitly selected pre-portable fixtures omit the new saves.
		if args[0] == "read":
			for checkpoint in PENDING:
				_load_line(checkpoint)
	print("Core line %s: %d assertions, %d failures" % [args[0], checks, failures])
	quit(0 if failures == 0 else 1)


func _mine(prepare_furnace: bool) -> Opening:
	var m := Opening.new()
	_pickup(m, "yard_scrap")
	_pickup(m, "yard_resin")
	locate(m, -8, 20.5)
	expect(m.craft_seals(3 if prepare_furnace else 1).ok and m.repair().ok, "repair")
	if not prepare_furnace:
		expect(m.craft_seals(1).ok, "second seal")
	expect(not m.assemble_frame("refinery").ok, "collector first")
	expect(m.assemble_collector().ok, "collector frame")
	if prepare_furnace:
		expect(m.assemble_frame("refinery").ok and m.kits.refinery == 1, "take furnace from home")
		expect(not m.assemble_frame("refinery").ok and m.bag.is_empty(), "one furnace frame")
		expect(roundtrip(m) != null, "two prepared kits before the grid")
	else:
		expect(not m.assemble_frame("refinery").ok and m.kits.refinery == 0, "missing third seal")
	expect(m.install_grid().ok, "grid")
	if not prepare_furnace:
		_pickup(m, "west_resin")
		_pickup(m, "west_scrap")
	locate(m, -29, -11)
	expect(m.install_collector().ok and m.start_collector().ok, "start mine")
	locate(m, -26.5, -6.5)
	_refuse_group(m, "ore_line", "wait for the first ore")
	return m


func _refuse_group(m: Opening, group: String, label: String) -> void:
	var before: Dictionary = Codec.snapshot(m, ID, "p", 1).state
	expect(not m.install_group(group).ok, label)
	expect(Codec.snapshot(m, ID, "p", 1).state == before, label + " leaves all state untouched")


func _install(m: Opening, group: String) -> bool:
	var before: Dictionary = Codec.snapshot(m, ID, "p", 1).state
	var offer := m.group_offer(group)
	expect(offer.ok, "preview %s %s" % [group, offer.get("reason", "")])
	expect(Codec.snapshot(m, ID, "p", 1).state == before, "abandoned preview costs nothing")
	var result := m.install_group(group)
	expect(result.ok, "install %s %s" % [group, result.get("reason", "")])
	if not result.ok:
		return false
	_refuse_group(m, group, "no duplicate " + group)
	return roundtrip(m) != null


func _build_ore_line(m: Opening) -> bool:
	locate(m, -8, 20.5)
	_refuse_group(m, "ore_line", "no remote construction")
	locate(m, -25.5, -6.5)
	_refuse_group(m, "ore_line", "actor in splitter footprint")
	locate(m, -26.5, -6.5)
	var ore := m.outlet_ore()
	var progress: float = m.entity_at(Line.MINE).progress
	if not _install(m, "ore_line"):
		return false
	expect(m.outlet_ore() == ore and m.entity_at(Line.MINE).progress == progress, "install preserves stock and partial work")
	expect(m.kits.belt == 229 and m.kits.splitter == 3 and m.kits.storage == 1, "16 + 11 belts, one splitter and one store")
	expect(m.entity_at(Line.FORK).type == "splitter" and m.entity_at(Line.TERMINAL).items.is_empty(), "north extension reserved")
	expect(not m.rotate(m.entity_at(Line.FORK).id).ok and not m.place_path(Line.main_output()).ok, "no build or rotation bypass")
	var generator := m.entity_at(Line.GENERATOR)
	expect(not generator.enabled and generator.fuel == {Line.Energy.CELL: 5} and m.kits.cell_generator == 0, "five sealed cells transferred once")
	locate(m, -11, -10)
	expect(not m.set_device_enabled(generator.id, true).ok, "no early activation")
	m.advance(0.1)
	expect(m.outlet_ore() == ore - 1 and m.entity_at(Opening.OUTLET_CELL).cargo == "iron_ore", "existing ore leaves via first belt")
	expect(m.material_balance().balanced, "no ore or fuel lost on connection")
	return true


func _build_primary(m: Opening) -> bool:
	locate(m, -23, 5)
	_refuse_group(m, "refinery", "actor in furnace footprint")
	locate(m, -22.5, 3.5)
	_refuse_group(m, "trunk", "no output belts without a furnace")
	if not _install(m, "refinery") or not _install(m, "trunk"):
		return false
	expect(m.kits.refinery == 0 and m.kits.belt == 201 and m.assembly_counts.refinery == 0, "main furnace and 28 outgoing belts")
	expect(m.entity_at(Line.PRIMARY).recipe_id == "direct_refining", "first recipe")
	return true


func _build_press(m: Opening) -> bool:
	locate(m, -8, 20.5)
	expect(m.assemble_frame("assembler").ok and m.bag.is_empty(), "last seal becomes press")
	expect(m.crafted == 4 and not m.assemble_frame("assembler").ok, "only four seals")
	expect(roundtrip(m) != null, "unplaced assembler")
	return _install_press(m)


func _install_press(m: Opening) -> bool:
	locate(m, -14, 25)
	_refuse_group(m, "assembler", "actor in assembler footprint")
	locate(m, -14.5, 23.5)
	var before: int = m.kits.belt
	if not _install(m, "assembler"):
		return false
	expect(m.kits.assembler == 0 and m.kits.belt == before - 7, "press, six supply belts and one return")
	expect(m.entity_at(Line.PRESS).recipe_id == "construction_assembly", "press ready for later feed")
	expect(not m.set_device_enabled(m.entity_at(Line.PRESS).id, false).ok, "no manual press shutdown")
	return true


func _prepared_route() -> void:
	var m := _mine(true)
	m.advance(52.0)
	expect(m.generated == 50 and m.outlet_ore() == 50, "full unconnected collector stops")
	m = roundtrip(m)
	if m == null or not _build_ore_line(m):
		return
	m.advance(1.2)
	expect(m.generated > 50, "mining resumes after drainage")
	if not _build_primary(m):
		return
	var furnace := m.entity_at(Line.PRIMARY)
	expect(not m.set_device_enabled(furnace.id, false).ok, "no manual furnace shutdown")
	for i in 160:
		if furnace.processing:
			break
		m.advance(0.25)
	expect(furnace.processing and furnace.invested == {"iron_ore": 2}, "real ore charged")
	if not furnace.processing:
		return
	_interrupt_furnace(m, furnace)
	_save(m, "working")
	_pickup(m, "west_scrap")
	_pickup(m, "west_resin")
	expect(m.craft_seals(1).ok, "last seal on the way back")
	m.advance(10.0)
	expect(_in_transit(m) and not m.core.items.has("metal_plate"), "plate moving down trunk")
	if not _build_press(m):
		return
	expect(not m.line_complete() and m.kits.belt == 194, "press built while plates in transit")
	m.advance(35.0)
	var head := m.entity_at(Line.RETURN_HEAD)
	expect(head.cargo == "metal_plate" and head.progress >= 1.0, "plate queued at open end")
	expect(not m.core.items.has("metal_plate") and not m.connect_return(CORNER).ok, "no transfer across gap or remote return")
	locate(m, -6.5, 16.5)
	var before: Dictionary = Codec.snapshot(m, ID, "p", 1).state
	for bad in [Vector2i(-7, 18), Vector2i(-11, 17), Vector2i(-9, 22)]:
		expect(not m.connect_return(bad).ok, "reject reversed or off-grid inlet")
	expect(Codec.snapshot(m, ID, "p", 1).state == before, "bad routes leave queue intact")
	for x in range(-10, -7):
		for z in range(17, 22):
			_one_return(m, Vector2i(x, z))


func _interrupt_furnace(m: Opening, furnace: Dictionary) -> void:
	var progress: float = furnace.progress
	var batch: int = furnace.active_batch
	m.automatic_power = false
	expect(m.disconnect_power(furnace.power_node_id, furnace.id).ok, "isolate furnace")
	m.advance(2.0)
	expect(furnace.progress == progress and furnace.active_batch == batch, "no work or duplicate batch without power")
	m.automatic_power = true
	m._refresh_automatic_power()
	m.advance(0.25)
	expect(furnace.progress > progress and furnace.active_batch == batch, "resume same batch")


func _one_return(source: Opening, corner: Vector2i) -> void:
	var m: Opening = roundtrip(source)
	if m == null:
		return
	var head := m.entity_at(Line.RETURN_HEAD).duplicate(true)
	var count := 5 + (-7 - corner.x)
	expect(m.return_status(corner).ok and m.connect_return(corner).ok, "connect %s" % corner)
	expect(m.connected_corner() == corner and m.entity_at(Line.RETURN_HEAD) == head, "same queue and corner %s" % corner)
	expect(not m.connect_return(corner).ok and m.kits.belt == 194 - count, "exact return charge")
	expect(not m.line_complete() and not m.core.items.has("metal_plate"), "installation alone is not delivery")
	if m.connected_corner() != corner:
		return
	m = roundtrip(m)
	if m == null:
		return
	m.advance(12.0)
	expect(m.core.items.get("metal_plate", 0) > 0 and m.core.input_cursors.get("metal_plate") == corner.x + 11, "received via %s" % corner)
	expect(m.line_complete() and m.connected_corner() == corner and not m.started(), "v6 endpoint %s" % corner)
	expect(roundtrip(m) != null, "receipt restored")
	if corner == CORNER and m.line_complete():
		_before_feed(m)
		_save(m, "before_feed")
		_damage(m)


func _return_for_frame() -> void:
	var m := _mine(false)
	m.advance(12.35)
	_check_accumulated(m)
	_save(m, "multi_ore")
	locate(m, -29, -11)
	expect(m.set_device_enabled(m.entity_at(Line.MINE).id, false).ok, "pause after ore")
	m = roundtrip(m)
	if m == null:
		return
	var journey := OpeningJourney.new(m)
	expect(journey.stage == Journey.Stage.MINE and journey.in_range(), "offer restart after load")
	expect(m.start_collector().ok, "restart without resetting existing ore")
	journey.refresh()
	expect(journey.stage == Journey.Stage.FIRST_ORE, "already mined")
	_check_accumulated(m)
	if not _build_ore_line(m):
		return
	var portable: Opening = roundtrip(m)
	if portable != null:
		_portable_frames(portable, true)
	locate(m, -22.5, 3.5)
	_refuse_group(m, "refinery", "no free main furnace")
	locate(m, -8, 20.5)
	expect(m.craft_seals(2).ok and m.assemble_frame("refinery").ok, "use existing materials at home")
	expect(not m.assemble_frame("assembler").ok and m.bag == {Rules.SEAL: 1}, "install main furnace before assembling press")
	if not _build_primary(m):
		return
	locate(m, -6.5, 16.5)
	expect(m.connect_return(CORNER).ok and m.kits.belt == 194, "connect without a press")
	for i in 180:
		m.advance(0.25)
		if m.completed > 0:
			break
	_check_transit(m)
	_save(m, "transit")
	_wait_for_receipt(m)
	_save(m, "received")
	if _build_press(m):
		_before_feed(m)


func _portable_frames(m: Opening, save_cases: bool) -> void:
	# Fork the unprepared route after connecting the ore feed. Old multi-ore
	# fixtures must also be able to finish both frames without a return trip.
	expect(not m.near_entity(m.core), "outside core range after first ore")
	_refuse_frame(m, "refinery", "raw ingredients cannot replace a seal")
	expect(m.craft_seals(2).ok and m.frame_offer("refinery").ok and m.assemble_frame("refinery").ok, "portable furnace")
	_check_pending(m, "refinery")
	if save_cases:
		_save(m, "refinery_kit")
	if not _build_primary(m):
		return
	_assemble_press_here(m)
	_check_pending(m, "assembler")
	if save_cases:
		_save(m, "assembler_kit")


func _assemble_press_here(m: Opening) -> void:
	expect(not m.near_entity(m.core) and m.bag == {Rules.SEAL: 1}, "last seal at the furnace")
	_refuse_frame(m, "refinery", "no second furnace from a spare seal")
	expect(m.frame_offer("assembler").ok and m.assemble_frame("assembler").ok, "portable press")


func _check_pending(m: Opening, type: String) -> void:
	expect(not m.near_entity(m.core) and m.build_group() == type, "portable kit selected for placement: " + type)
	expect(m.kits[type] == 1 and m.assembly_counts[type] == 0 and m.crafted == 4, "one prepaid starter kit: " + type)
	expect(m.material_balance().balanced and not m.build_kit().ok, "no industrial assembly from a frame")
	_refuse_frame(m, type, "cannot spend a frame twice: " + type)
	_refuse_group(m, type, "portable assembly does not allow remote placement: " + type)
	var pending := Codec.snapshot(m, ID, "pending", 1)
	for amount in [0, 2]:
		pending.state.kits[type] = amount
		expect(not Codec.decode(pending, ID).ok, "reject missing or duplicated portable kit: " + type)
	if type == "refinery":
		expect(m.bag == {Rules.SEAL: 1} and m.kits.assembler == 0, "fourth seal unspent")
		_refuse_frame(m, "assembler", "furnace must be installed before press assembly")
	else:
		expect(m.bag.is_empty() and m.kits.refinery == 0 and m.next_frame().is_empty(), "all frames paid once")


func _resume_pending(m: Opening, type: String) -> void:
	_check_pending(m, type)
	locate(m, -8, 20.5)
	_refuse_frame(m, type, "core cannot reissue a saved portable kit: " + type)
	if type == "refinery":
		if not _build_primary(m):
			return
		_assemble_press_here(m)
	if not _install_press(m):
		return
	locate(m, -6.5, 16.5)
	expect(m.connect_return(CORNER).ok, "route after portable assembly")
	for i in 360:
		if m.line_complete():
			break
		m.advance(0.25)
	_before_feed(m)
	locate(m, -8, 20.5)
	expect(m.handoff_offer().ok, "restored kits lead to the normal carrier offer")


func _check_accumulated(m: Opening) -> void:
	expect(m.collected.size() == 4 and m.crafted == 2 and m.bag == {Rules.SCRAP: 4, Rules.RESIN: 2}, "all four sites and two remaining seals' worth")
	expect(m.generated == 12 and m.outlet_ore() == 12 and absf(m.entity_at(Line.MINE).progress - 0.35) < 1e-9, "multi-ore checkpoint")
	expect(not m.frame_assembled("refinery") and m.craft_limit() == 2, "can still prepare both frames")


func _in_transit(m: Opening) -> bool:
	for cell in Line.main_output():
		if m.entity_at(cell).get("cargo") == "metal_plate":
			return true
	return false


func _check_transit(m: Opening) -> void:
	expect(m.completed == 1 and _in_transit(m) and not m.core.items.has("metal_plate"), "first plate in transit only")
	expect(m.connected_corner() == CORNER and m.kits.belt == 194 and m.entity_at(Line.PRESS).is_empty(), "return first, no press")
	expect(not m.line_complete() and not m.started() and m.material_balance().balanced, "no early completion")


func _wait_for_receipt(m: Opening) -> void:
	for i in 180:
		if m.core.items.has("metal_plate"):
			break
		m.advance(0.25)
	expect(m.core.items.get("metal_plate") == 1 and m.core.input_cursors.get("metal_plate") == 2, "first real receipt")
	expect(not m.line_complete() and m.entity_at(Line.PRESS).is_empty(), "can receive before building press")
	locate(m, -8, 20.5)
	expect(not m.move_plates(m.core.id, false, 1).ok and not m.start_feed().ok, "no early withdrawal or dispatch")


func _before_feed(m: Opening) -> void:
	expect(m.line_complete() and m.supply_id == Rules.SUPPLY and not m.started(), "stop before feed")
	expect(m.core.items.get("porous_carrier") == 2 and m.core.items.get("metal_plate", 0) > 0, "plates and carriers coexist")
	expect(m.bag.is_empty() and m.crafted == 4 and m.kits.belt == 187 and m.material_balance().balanced, "all starter costs settled")
	for type in Rules.FRAMES:
		expect(m.frame_assembled(type) and m.assembly_counts[type] == 0, "starter only " + type)
	locate(m, -8, 20.5)
	expect(not m.start_feed().ok and not m.collect_plates().ok and not m.move_plates(m.core.id, false, 1).ok, "no v5 feed or plate transfer")
	expect(not m.transfer(m.core.id, "metal_plate", false, true).ok, "no generic withdrawal")
	locate(m, -14.5, 23.5)
	var press := m.entity_at(Line.PRESS)
	expect(not m.move_plates(press.id, true, 1).ok and press.input.is_empty(), "no early investment")
	expect(m.entity_at(Line.GENERATOR).fuel == {Line.Energy.CELL: 5}, "generator remains unfired")


func _load_line(checkpoint: String) -> void:
	var store := Store.new(folder.path_join(checkpoint))
	var worlds := store.list_worlds()
	expect(worlds.size() == 1, "isolated " + checkpoint)
	if worlds.size() != 1:
		return
	var result := store.load_world(worlds[0].world_id)
	expect(result.ok and result.source == "main" and result.model is Opening, "read %s %s" % [checkpoint, result.get("reason", "")])
	if not result.ok or not result.model is Opening:
		return
	var m: Opening = result.model
	expect(store.sequence == 1 and store.title == checkpoint and m.supply_id == Rules.SUPPLY, "v6 checkpoint identity")
	expect(m.material_balance().balanced and not m.started(), "balanced " + checkpoint)
	match checkpoint:
		"multi_ore":
			_check_accumulated(m)
			if _build_ore_line(m):
				m.advance(0.55)
				expect(m.generated == 13, "partial progress survives connection")
				_portable_frames(m, false)
		"refinery_kit", "assembler_kit":
			_resume_pending(m, PENDING[checkpoint])
		"working":
			var furnace := m.entity_at(Line.PRIMARY)
			expect(furnace.processing and furnace.invested == {"iron_ore": 2} and m.completed == 0, "first batch restored")
			m.advance(10.0)
			expect(m.completed == 1 and _in_transit(m), "same batch reaches trunk")
		"transit":
			_check_transit(m)
			_wait_for_receipt(m)
		"received":
			_wait_for_receipt(m)
			if _build_press(m):
				_before_feed(m)
		"before_feed":
			_before_feed(m)
			var received: int = m.core.items.metal_plate
			m.advance(20.0)
			expect(m.core.items.metal_plate > received, "continued production after read")
			_before_feed(m)
	expect(roundtrip(m) != null, "resumed " + checkpoint)


func _damage(m: Opening) -> void:
	var valid := Codec.snapshot(m, ID, "ready", 1)
	var generator: int = m.entity_at(Line.GENERATOR).id - 1
	var furnace: int = m.entity_at(Line.PRIMARY).id - 1
	var splitter: int = m.entity_at(Line.FORK).id - 1
	var press: int = m.entity_at(Line.PRESS).id - 1
	var mutations := {
		"duplicate frame": func(s): s.kits.assembler += 1,
		"missing frame count": func(s): s.kits.erase("refinery"),
		"unpowered furnace": func(s): s.entities[furnace].power_node_id = 0,
		"disabled furnace": func(s): s.entities[furnace].enabled = false,
		"disabled press": func(s): s.entities[press].enabled = false,
		"unexpected cargo": func(s): s.entities[splitter].cargo = "porous_carrier",
		"industrial frame": func(s): s.assembly_counts.refinery += 1,
		"refunded seal": func(s): s.bag.seal = 1,
		"missing cell": func(s): s.entities[generator].fuel[Line.Energy.CELL] -= 1,
		"active generator": func(s): s.entities[generator].enabled = true,
		"premature feed": func(s): s.entities[0].outputs.OUT_W0.enabled = true,
		"fake shipment": func(s): s.entities[0].items.metal_plate += 1,
		"wrong inlet": func(s): s.entities[0].input_cursors.metal_plate = 3,
		"absent inlet": func(s): s.entities[0].input_cursors.clear(),
		"wrong splitter": func(s): s.entities[splitter].dir = 0,
		"wrong recipe": func(s): s.entities[furnace].recipe_id = "mixed_refining",
		"missing batch": func(s): s.batch_recipes.clear(),
		"free belt": func(s): s.kits.belt += 1,
	}
	for label in mutations:
		var bad := valid.duplicate(true)
		mutations[label].call(bad.state)
		expect(not Codec.decode(bad, ID).ok, "reject " + label)
	for cell in [Opening.OUTLET_CELL, Vector2i(-18, -7), Line.RETURN_HEAD, CORNER, Line.PACK_BELT, Vector2i(-16, 24)]:
		var reversed := valid.duplicate(true)
		var belt: Dictionary = reversed.state.entities[m.entity_at(cell).id - 1]
		belt.dir = (belt.dir + 2) % 4
		expect(not Codec.decode(reversed, ID).ok, "reject reversed belt %s" % cell)
