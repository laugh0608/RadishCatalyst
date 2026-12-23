extends "res://tests/first_run_probe.gd"

const Chemistry := Line.Catalyst
const Step := Chemistry.Step
const SAMPLE := Line.Progression.SAMPLE


func _run() -> void:
	var start := Setup.build_prebuilt()
	expect(start.ok, "setup")
	if start.ok:
		var ready := _north(start.model)
		if ready != null:
			var researched := _opt_in(ready)
			if researched != null:
				for ore: Vector2i in Chemistry.SITES:
					for x in range(Chemistry.first_site(ore).x, Chemistry.last_site(ore).x + 1):
						var copy := roundtrip(researched)
						if copy != null:
							_build(copy, ore, Vector2i(x, ore.y - 1))
	print("First catalyst probe: %d assertions, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)


func _north(m: Line) -> Line:
	var line := Chemistry.new(m)
	expect(line.step() == Step.LOCKED and not line.claim().ok, "fresh supply")
	expect(m.start_feed().ok, "start feed")
	locate(m, -29, -11)
	expect(m.set_device_enabled(m.entity_at(Line.MINE).id, true).ok, "mine")
	locate(m, -7.5, 16.5)
	expect(m.connect_return(Line.PREWIRED_CORNER).ok, "select matching return")
	m.advance(105)
	locate(m, -10, 21)
	expect(m.move_plates(m.core.id, false, Line.PLATES).ok, "assembly plates")
	locate(m, -14, 23)
	expect(m.move_plates(m.entity_at(Line.PRESS).id, true, Line.PLATES).ok, "load press")
	m.advance(25)
	locate(m, -10, 21)
	expect(m.build_kit().ok, "assemble")
	locate(m, -11, -10)
	expect(m.set_device_enabled(m.entity_at(Line.GENERATOR).id, true).ok, "start generator")
	expect(m.build_furnace(Line.DEFAULT_SITE).ok, "install")
	locate(m, -9, -8)
	expect(m.connect_furnace().ok and m.connect_furnace().ok, "connect north")
	while m.shipped() == 0 and m.time < 180:
		m.advance(m.STEP)
	expect(m.shipped() == 1 and line.step() == Step.LOCKED, "delivery alone insufficient")
	locate(m, -18, -9)
	expect(m.bridge_grid().ok, "link")
	locate(m, -3.5, -7.5)
	expect(not line.claim().ok and m.shipped() == 1 and m.supply_id == Line.SUPPLY, "no partial withdrawal")
	while m.shipped() < 2 and m.time < 200:
		m.advance(m.STEP)
	expect(m.shipped() == 2 and line.step() == Step.OFFER, "two plates")
	var before := Codec.snapshot(m, ID, "starter", 4)
	var old := before.duplicate(true)
	old.supply_id = Line.PREWIRED_SUPPLY
	var previous := Codec.decode(old, ID)
	expect(previous.ok, "prewired completed save")
	if previous.ok:
		expect(not Chemistry.new(previous.model).claim().ok and previous.model.supply_id == Line.PREWIRED_SUPPLY, "v1 no offer")
	old.supply_id = Line.FIXED_SUPPLY
	var fixed := Codec.decode(old, ID)
	expect(fixed.ok and Chemistry.new(fixed.model).claim().ok and fixed.model.supply_id == Line.CATALYST_SUPPLY, "v2 claim still opens v3")
	var invalid := before.duplicate(true)
	invalid.supply_id = Line.CATALYST_SUPPLY
	expect(not Codec.decode(invalid, ID).ok, "new id alone never sufficient")
	expect(not m.transfer(m.entity_at(Line.TERMINAL).id, "metal_plate", false, true).ok, "no unconfirmed pickup")
	expect(line.claim_status().ok and Codec.snapshot(m, ID, "starter", 4).state == before.state, "preview has no side effects")
	return roundtrip(m)


func _opt_in(m: Line) -> Line:
	var line := Chemistry.new(m)
	locate(m, 2, 2)
	expect(not line.claim().ok and not m.survey_sample(true).ok, "no remote pickup or early survey")
	locate(m, -3.5, -7.5)
	expect(line.claim().ok and not line.claim().ok, "one withdrawal")
	expect(m.bag == {"metal_plate": 2} and m.shipped() == 0 and m.supply_id == Line.CATALYST_SUPPLY, "empty store")
	m = roundtrip(m)
	if m == null:
		return null
	expect(m.north_delivered() and Journey.new(m).stage == Journey.Stage.DONE, "no rollback")
	expect(Chemistry.new(m).step() == Step.SAMPLE, "resume at survey")
	var corrupt := Codec.snapshot(m, ID, "downgrade", 5)
	corrupt.supply_id = Line.SUPPLY
	expect(not Codec.decode(corrupt, ID).ok, "cannot downgrade carrying plates")
	locate(m, -10, 21)
	expect(not m.research(SAMPLE).ok and not m.survey_sample(true).ok, "requires actual visit")
	locate(m, 2, 2)
	expect(m.survey_sample(true).ok and not m.survey_sample(true).ok, "one sample")
	expect(not m.research(SAMPLE).ok and m.bag.metal_plate == 2, "research at core")
	m = roundtrip(m)
	if m == null:
		return null
	expect(Chemistry.new(m).step() == Step.RESEARCH, "resume with sample")
	locate(m, -10, 21)
	var stock: Dictionary = m.core.items.duplicate()
	var lacking := roundtrip(m)
	if lacking != null:
		lacking.bag.erase("metal_plate")
		expect(not lacking.research(SAMPLE).ok and lacking.core.items == stock, "no payment from core")
	expect(m.research(SAMPLE).ok and not m.research(SAMPLE).ok, "one payment")
	expect(m.core.items == stock and m.bag == {"crust_sample": 1}, "only carried plates consumed")
	expect(m.recipe_available("basic_catalyst") and not m.recipe_available("solvent_trial") and not m.recipe_available("crust_solvent"), "one recipe")
	expect(not m.research(m.Progression.POWDERS).ok and not m.discovery.passages.outer, "no other unlocks")
	return roundtrip(m)


func _build(m: Line, ore: Vector2i, cell: Vector2i) -> void:
	var line := Chemistry.new(m)
	var stock: Vector2i = Chemistry.STORES[ore]
	var belts: int = m.kits.belt
	expect(line.step() == Step.COLLECTOR and not line.build("collector", ore).ok, "no remote mine")
	expect(not line.build("collector", Vector2i(-20, -1)).ok, "unpowered site excluded")
	locate(m, ore.x, ore.y)
	expect(not line.build("collector", ore).ok, "cannot stand in mine")
	locate(m, ore.x - 1, ore.y + 1)
	expect(line.build("collector", ore).ok and not line.build("collector", ore).ok, "one mine")
	m = roundtrip(m)
	if m == null:
		return
	line = Chemistry.new(m)
	expect(line.mine() == ore and line.step() == Step.REACTOR, "preserve location")
	locate(m, cell.x + 1, cell.y + 1)
	expect(not line.build("reactor", cell).ok and m.kits.reactor == 1, "actor collision")
	locate(m, cell.x + 1, cell.y - 1)
	expect(not line.build("reactor", cell + Vector2i.UP).ok, "no alternate row")
	expect(line.build("reactor", cell).ok and not line.build("reactor", cell).ok, "one reactor")
	expect(not line.connect_belt(true).ok and not line.build("storage", stock).ok, "ordered connections")
	m = roundtrip(m)
	if m == null:
		return
	line = Chemistry.new(m)
	var input := line.next_belt()
	expect(input.size() == cell.x - ore.x - 2 and line.step() == Step.INPUT, "input plan")
	expect(line.connect_belt(false).ok and not line.connect_belt(false).ok, "one input")
	m.advance(9)
	expect(line.reactor().processing, "actual first batch")
	m = roundtrip(m)
	if m == null:
		return
	line = Chemistry.new(m)
	expect(line.step() == Step.STORE, "resume in progress")
	if cell == Chemistry.first_site(ore):
		_power_loss(m, line)
	locate(m, stock.x + 1, stock.y - 1)
	expect(line.build("storage", stock).ok and not line.build("storage", stock).ok, "dedicated warehouse")
	m.advance(12)
	expect(line.step() == Step.OUTPUT and line.reactor().output.get("catalyst") == 1, "blocked at unconnected output")
	expect(line.received() == 0 and m.delivered == 0 and not line.connect_belt(true).ok, "no remote or early delivery")
	m = roundtrip(m)
	if m == null:
		return
	line = Chemistry.new(m)
	locate(m, cell.x + 1, cell.y - 1)
	var output := line.next_belt()
	expect(output.size() + input.size() == Chemistry.belt_cost(ore), "quoted cost")
	expect(line.connect_belt(true).ok and not line.connect_belt(true).ok, "one output")
	expect(belts - m.kits.belt == (3 if ore == Chemistry.NORTH else 5), "exact debit")
	m.advance(0.25)
	expect(line.step() == Step.SHIP and m.entity_at(output.front()).cargo == "catalyst", "visible cargo before receipt")
	if cell == Chemistry.last_site(ore):
		_reject_corruption(m, output)
	m = roundtrip(m)
	if m == null:
		return
	line = Chemistry.new(m)
	m.advance(5)
	expect(line.step() == Step.RUNNING and line.received() == 1 and m.delivered == 1, "real delivery")
	if cell == Chemistry.last_site(ore):
		var duplicate := Codec.snapshot(m, ID, "duplicate delivery", 10)
		duplicate.state.delivered_batch = line.reactor().active_batch
		expect(line.reactor().processing and not Codec.decode(duplicate, ID).ok, "active batch cannot be the last delivery")
	m = roundtrip(m)
	if m == null:
		return
	m.advance(21)
	expect(Chemistry.new(m).received() == 3 and m.shipped() > 0 and m.material_balance().balanced, "both lines continue")
	expect(m.kits.collector == 1 and m.kits.storage == 0 and m.kits.reactor == 0, "actual kits")
	print("Catalyst ", ore, " via ", cell, " belts ", input.size(), "+", output.size(), " received ", m.delivered)


func _power_loss(m: Line, line: Chemistry) -> void:
	# Inject an isolated endpoint fault without changing the real supply.
	var unit := line.reactor()
	var before: float = unit.progress
	m.automatic_power = false
	expect(m.disconnect_power(unit.power_node_id, unit.id).ok, "test cut")
	m.advance(2)
	expect(unit.progress == before and unit.processing, "pause with investment")
	m.automatic_power = true
	m._refresh_automatic_power()
	m.advance(0.5)
	expect(unit.progress > before and m.material_balance().balanced, "resume exactly once")


func _reject_corruption(m: Line, output: Array[Vector2i]) -> void:
	var good := Codec.snapshot(m, ID, "probe", 9)
	var line := Chemistry.new(m)
	var belt := m.entity_at(output.front())
	expect(line.reactor().processing and belt.batch > 0, "next batch processing while first is in transit")
	for spec in [[line.reactor(), "recipe_id", "solvent_trial"], [belt, "dir", 2],
			[belt, "entry", [1, 0]], [belt, "batch", line.reactor().active_batch],
			[line.reactor(), "dir", 1], [line.warehouse(), "dir", 2],
			[m.entity_at(line.mine()), "mineral", "iron_ore"], [line.warehouse(), "z", 30]]:
		var bad := good.duplicate(true)
		for e in bad.state.entities:
			if e.id == spec[0].id:
				e[spec[1]] = spec[2]
		expect(not Codec.decode(bad, ID).ok, "reject corrupt " + spec[0].type + "." + spec[1])
	var wrong := good.duplicate(true)
	wrong.state.kits.storage = 1
	expect(not Codec.decode(wrong, ID).ok, "reject extra kit")
	wrong = good.duplicate(true)
	wrong.state.delivered = 1
	expect(not Codec.decode(wrong, ID).ok, "reject early credit")
	wrong = good.duplicate(true)
	wrong.state.discovery.sample_taken = false
	expect(not Codec.decode(wrong, ID).ok, "reject unpaid research prerequisite")
