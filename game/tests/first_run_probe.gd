extends SceneTree

const Setup := preload("res://scripts/world/world_setup.gd")
const Line := preload("res://scripts/core/first_run_model.gd")
const Codec := preload("res://scripts/save/formal_codec.gd")
const Journey := preload("res://scripts/world/factory_journey.gd")
const ID := "0123456789abcdef0123456789abcdef"

var checks := 0
var failures := 0


func _init() -> void:
	call_deferred("_run")


func expect(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)


func locate(m: Line, x: float, z: float) -> void:
	expect(not m.blocked_for_actor(x, z), "free test position %s" % Vector2(x, z))
	m.actor.x = x
	m.actor.z = z


func roundtrip(m: Line) -> Line:
	var snapshot := Codec.snapshot(m, ID, "probe", 1)
	var decoded := Codec.decode(JSON.parse_string(JSON.stringify(snapshot, "", true, true)), ID)
	expect(decoded.ok, "decode: " + str(decoded.get("reason", "")))
	if not decoded.ok:
		return null
	var copy: Line = decoded.model
	var restored: Dictionary = Codec.snapshot(copy, ID, "probe", 1).state
	# JSON may round fractional seconds by a few ULPs. All discrete facts
	# must compare exactly, including every belt and batch.
	expect(absf(restored.remainder - snapshot.state.remainder) < 1e-12, "fractional time")
	restored.remainder = snapshot.state.remainder
	for i in restored.entities.size():
		var e: Dictionary = restored.entities[i]
		if e.has("progress") and absf(e.progress - snapshot.state.entities[i].progress) < 1e-12:
			e.progress = snapshot.state.entities[i].progress
	expect(restored == snapshot.state, "unchanged snapshot")
	expect(copy.material_balance().balanced, "material balance")
	expect(copy.energy_balance() == m.energy_balance(), "fuel restored")
	return copy


func _run() -> void:
	_check_previous_supply()
	var built := Setup.build_prebuilt()
	expect(built.ok, "setup: " + str(built.get("reason", "")))
	if built.ok:
		run_line(built.model)
	print("First run probe: %d assertions, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)


func _check_previous_supply() -> void:
	var previous := Codec.IntegratedModel.new()
	var placed := previous.place("collector", Line.MINE)
	expect(placed.ok, "original collector")
	var journey := Journey.new(previous)
	expect(journey.stage == Journey.Stage.PLATES, "old supply waits for first shipment")
	# Simulate an already delivered plate on the original layout. Its last
	# acknowledgement was never part of the v1 save.
	previous.Items.add(previous.core.items, "metal_plate", 1)
	var record := JSON.stringify(Codec.snapshot(previous, ID, "old", 3), "", true, true)
	var loaded := Codec.decode(JSON.parse_string(record), ID)
	expect(loaded.ok, "previous formal v1 remains readable: " + str(loaded.get("reason", "")))
	if loaded.ok:
		journey = Journey.new(loaded.model)
		expect(not journey.expanded and journey.stage == Journey.Stage.DONE, "no repeated final objective")


func run_line(m: Line) -> void:
	expect(m.material_balance().balanced and not m.core.items.has("metal_plate"), "no free plates")
	expect(m.start_feed().ok and not m.start_feed().ok, "one feed")
	locate(m, -29, -11)
	expect(m.set_device_enabled(m.entity_at(Line.MINE).id, true).ok, "mine active")
	locate(m, -7.5, 16.5)
	expect(m.connect_return(Vector2i(-9, 19)).ok, "connect middle port")
	m.advance(105)
	print("first line ", m.core.items, " press ", m.entity_at(Line.PRESS).input)
	expect(m.entity_at(Line.PRESS).input.get("porous_carrier") == 2, "carriers reach press")
	locate(m, -10, 21)
	var count: int = m.core.items.get("metal_plate", 0)
	expect(m.move_plates(m.core.id, false, Line.PLATES).ok and not m.move_plates(m.core.id, false, Line.PLATES).ok, "one withdrawal")
	expect(m.core.items.get("metal_plate", 0) == count - 4, "four plates debited")
	m = roundtrip(m)
	if m == null:
		return
	locate(m, -14, 23)
	expect(m.move_plates(m.entity_at(Line.PRESS).id, true, Line.PLATES).ok, "load press")
	m.advance(8.5)
	m = roundtrip(m)
	if m == null:
		return
	m.advance(16)
	print("assembly ", m.core.items)
	locate(m, -10, 21)
	expect(m.build_kit().ok and not m.build_kit().ok, "assemble just once")
	expect(m.kits.refinery == 1 and not m.core.items.has("construction_pack"), "kit paid")
	m = roundtrip(m)
	if m == null:
		return
	locate(m, -11, -10)
	var gen := m.entity_at(Line.GENERATOR)
	expect(not m.build_furnace(Line.DEFAULT_SITE).ok, "no power")
	expect(m.set_device_enabled(gen.id, true).ok, "start generator")
	m.advance(3.5)
	expect(m.power_state().available_kw == 480 and not m.linked(), "separate supplies")
	var before: Dictionary = Codec.snapshot(m, ID, "probe", 1).state
	for site in [Line.GENERATOR, Vector2i(-8, -6), Vector2i(-6, -7), Vector2i(32, 30)]:
		expect(not m.build_furnace(site).ok, "reject invalid site %s" % site)
	expect(before == Codec.snapshot(m, ID, "probe", 1).state, "invalid placement has no effects")
	m = roundtrip(m)
	if m == null:
		return
	_check_ore_feed(m)
	_check_empty_generator(m)
	locate(m, -9, -6)
	expect(not m.site_status(Line.DEFAULT_SITE).ok, "cannot build over actor")
	locate(m, -11, -10)
	var site := Vector2i(-11, -7)
	expect(m.site_status(site).ok and m.site_status(Line.DEFAULT_SITE).ok, "choice of sites")
	expect(m.build_furnace(site).ok and not m.build_furnace(Line.DEFAULT_SITE).ok, "single install")
	expect(m.first_expansion_placed and m.kits.refinery == 0, "kit spent")
	expect(m.entity_at(site).power_node_id == gen.id, "independent feed")
	locate(m, -10, -8)
	m.advance(10)
	expect(m.shipped() == 0 and m.entity_at(site).input.is_empty(), "no delivery before connection")
	expect(m.connect_furnace().ok, "connect input")
	m.advance(16)
	expect(m.shipped() == 0 and m.entity_at(site).output.has("metal_plate"), "blocked output")
	m = roundtrip(m)
	if m == null:
		return
	expect(m.connect_furnace().ok and not m.connect_furnace().ok, "connect output only once")
	m.advance(20)
	print("second line ", m.shipped(), " energy ", m.energy_balance(), " core ", m.core.items)
	expect(m.shipped() > 0, "real delivery")
	expect(m.set_device_enabled(gen.id, false).ok, "stop")
	m.advance(10)
	var off := m.shipped()
	m.advance(10)
	expect(m.shipped() == off and m.power_state().deficit_kw > 0, "main cannot power isolated line")
	expect(m.set_device_enabled(gen.id, true).ok, "restart")
	m = roundtrip(m)
	if m == null:
		return
	var stalled := roundtrip(m)
	if stalled == null:
		return
	locate(m, -18, -9)
	expect(m.bridge_grid().ok and not m.bridge_grid().ok, "bridge only once")
	expect(m.grid.membership[gen.id] == m.grid.membership[m.core.id], "joined grid")
	m = roundtrip(m)
	if m == null:
		return
	locate(m, -11, -10)
	expect(m.set_device_enabled(gen.id, false).ok, "stop after linking")
	m.advance(30)
	expect(m.shipped() > off and m.power_state().deficit_kw == 0, "core powers line")
	var broken := Codec.snapshot(m, ID, "probe", 1)
	broken.state.first_expansion_placed = false
	expect(not Codec.decode(broken, ID).ok, "reject false placement flag")
	broken = Codec.snapshot(m, ID, "probe", 1)
	broken.state.entities[0].items.metal_plate = 999
	expect(not Codec.decode(broken, ID).ok, "reject invented stock")
	stalled.advance(310, 6400)
	expect(stalled.seconds_left() == 0 and not stalled.powered(), "fuel exhausted")
	stalled = roundtrip(stalled)
	if stalled != null:
		locate(stalled, -18, -9)
		expect(stalled.bridge_grid().ok, "recover after exhaustion")
		expect(stalled.material_balance().balanced, "no lost material")


func _check_ore_feed(m: Line) -> void:
	# A reversed belt can preserve every kit and piece of ore while
	# preventing the new furnace from ever receiving a second delivery.
	var cells := Line.ore_path()
	cells.append_array(Line.north_branch())
	for cell in cells:
		var document := Codec.snapshot(m, ID, "north", 1)
		for e in document.state.entities:
			if Vector2i(e.x, e.z) == cell:
				e.dir = (int(e.dir) + 2) % 4
				break
		var read := Codec.decode(document, ID)
		expect(not read.ok and read.reason.contains("矿带"), "reject reversed ore feed %s" % cell)


func _check_empty_generator(m: Line) -> void:
	var copy := roundtrip(m)
	if copy == null:
		return
	copy.advance(310, 6400)
	expect(Journey.new(copy).stage == Journey.Stage.LINK, "fuel ran out before building")
	locate(copy, -18, -9)
	expect(copy.bridge_grid().ok, "emergency connection without shipment")
	copy = roundtrip(copy)
	if copy == null:
		return
	expect(Journey.new(copy).stage == Journey.Stage.BUILD, "still needs a new furnace")
	expect(Journey.new(copy).action().is_empty(), "no generator switch after emergency connection")
	locate(copy, -11, -10)
	expect(copy.build_furnace(Line.DEFAULT_SITE).ok, "build on grid power")
	var snapshot := Codec.snapshot(copy, ID, "probe", 1)
	snapshot.state.completed_by_recipe.erase("construction_assembly")
	expect(not Codec.decode(snapshot, ID).ok, "reject incomplete production counters")
	expect(copy.linked() and copy.seconds_left() == 0 and copy.shipped() == 0, "grid first, no north receipt")
	expect(Journey.new(copy).stage == Journey.Stage.INPUT, "emergency link still needs the inlet")
	locate(copy, -10, -8)
	expect(copy.connect_furnace().ok, "connect the grid-powered furnace inlet")
	var furnace := copy.second_furnace()
	if furnace.is_empty():
		return
	for i in 120:
		if furnace.output.has("metal_plate"):
			break
		copy.advance(0.25)
	expect(furnace.output.get("metal_plate") == 1 and copy.shipped() == 0, "first north plate held at furnace")
	expect(Journey.new(copy).stage == Journey.Stage.OUTPUT, "refining alone cannot finish")
	var batch: int = furnace.output_batch
	expect(copy.connect_furnace().ok, "connect the grid-powered furnace outlet")
	for i in 40:
		if copy.entity_at(Line.OUTLET).get("cargo") == "metal_plate":
			break
		copy.advance(0.25)
	expect(batch > 0 and copy.entity_at(Line.OUTLET).get("batch") == batch, "same batch on final belt")
	expect(copy.shipped() == 0 and Journey.new(copy).stage == Journey.Stage.SHIP, "grid and in-transit plate cannot finish")
	copy = roundtrip(copy)
	if copy == null:
		return
	expect(copy.linked() and Journey.new(copy).stage == Journey.Stage.SHIP, "continue waiting for north receipt")
	for i in 40:
		if copy.shipped() > 0:
			break
		copy.advance(copy.STEP)
	expect(copy.shipped() == 1 and Journey.new(copy).stage == Journey.Stage.DONE, "first stored plate completes a linked line")
	copy = roundtrip(copy)
	if copy == null:
		return
	expect(copy.shipped() == 1 and Journey.new(copy).stage == Journey.Stage.DONE, "completion survives roundtrip")
	copy.advance(20.0)
	expect(copy.shipped() > 1 and copy.seconds_left() == 0 and copy.power_state().deficit_kw == 0, "core keeps supplying north")
	expect(copy.supply_id == Line.SUPPLY and copy.bag.is_empty() and copy.material_balance().balanced, "stop before optional withdrawal")
