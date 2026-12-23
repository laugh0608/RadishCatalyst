extends "res://tests/first_run_probe.gd"

## All choices start with the same real queue, including the plate at the
## open end. A successful placement must not reset the transport clock.
const Stage := Journey.Stage


func _run() -> void:
	var built := Setup.build_prebuilt()
	expect(built.ok, "initial layout")
	if built.ok:
		_exercise(built.model)
	print("First return probe: %d assertions, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)


func _exercise(m: Line) -> void:
	expect(m.supply_id == Line.SUPPLY and Codec.VERSION == 1, "new supply, same format")
	expect(m.entity_at(Line.RETURN_START).is_empty() and m.kits.belt == 194, "open end and six unspent belts")
	expect(not m.connect_return(Line.PREWIRED_CORNER).ok, "no bypass before feed")
	var fresh := roundtrip(m)
	if fresh == null:
		return
	_prewired(fresh)
	expect(m.start_feed().ok, "feed")
	locate(m, -29, -11)
	expect(m.set_device_enabled(m.entity_at(Line.MINE).id, true).ok, "mine on")
	expect(Journey.new(m).stage == Stage.RETURN, "route while the primary starts")
	expect(not m.connect_return(Line.PREWIRED_CORNER).ok, "no remote construction")
	m.advance(108.0, 2400)
	var head := m.entity_at(Line.RETURN_HEAD)
	expect(head.cargo == "metal_plate" and head.progress >= 1.0, "blocked at the open end")
	expect(not m.core.items.has("metal_plate") and m.material_balance().balanced, "no delivery across gap")
	locate(m, -6.5, 16.5)
	var queue := roundtrip(m)
	if queue == null:
		return
	expect(Journey.new(queue).stage == Stage.RETURN, "resume queued plate")
	_rejections(queue)
	var count := 0
	for x in range(-10, -7):
		for z in range(17, 22):
			_route(m, Vector2i(x, z))
			count += 1
	expect(count == 15, "three inputs times five rows")
	print("checked ", count, " routes from queued tick ", m.statistics.ticks)


func _route(source: Line, corner: Vector2i) -> void:
	var m := roundtrip(source)
	if m == null:
		return
	var head := m.entity_at(Line.RETURN_HEAD).duplicate(true)
	var before: int = m.kits.belt
	var expected := 5 + (-7 - corner.x)
	var status := m.return_status(corner)
	expect(status.ok and status.port.x == corner.x and status.path.size() == expected, "preview %s" % corner)
	if not status.ok:
		return
	expect(m.connect_return(corner).ok and m.connected_corner() == corner, "built %s" % corner)
	expect(head == m.entity_at(Line.RETURN_HEAD), "open belt and queued item unchanged")
	expect(not m.connect_return(corner).ok and m.kits.belt == before - expected, "single exact charge")
	expect(Journey.new(m).stage == Stage.PLATES and not m.core.items.has("metal_plate"), "wait for physical delivery")
	var queued := roundtrip(m)
	if queued == null:
		return
	queued.advance(13.0)
	expect(queued.core.items.get("metal_plate", 0) > 0 and queued.core.input_cursors.get("metal_plate") == corner.x + 11, "receiving port %s" % corner)
	expect(queued.material_balance().balanced, "conservation after queue moves")
	var restored := roundtrip(queued)
	if restored != null:
		expect(restored.connected_corner() == corner, "same turn after load")
		queued.advance(5.0)
		restored.advance(5.0)
		expect(queued.core.items == restored.core.items and queued.kits == restored.kits, "resume flow")
	if corner == Vector2i(-9, 19):
		_broken_routes(m)
		var delivered := Codec.snapshot(queued, ID, "probe", 1)
		delivered.state.entities[0].input_cursors.metal_plate = 3
		expect(not Codec.decode(delivered, ID).ok, "reject stock attributed to a different inlet")
		delivered.state.entities[0].input_cursors.erase("metal_plate")
		expect(not Codec.decode(delivered, ID).ok, "stock requires evidence of intake")


func _rejections(m: Line) -> void:
	var before: Dictionary = Codec.snapshot(m, ID, "probe", 1).state
	for corner in [Vector2i(-7, 19), Vector2i(-11, 19), Vector2i(-9, 16), Vector2i(-10, 22), Vector2i(32, -999)]:
		expect(not m.connect_return(corner).ok, "reject invalid corner %s" % corner)
	expect(m.return_status(Vector2i(-7, 19)).reason.contains("出料口"), "explain outlet")
	m.kits.belt = 16
	expect(not m.connect_return(Vector2i(-10, 19)).ok, "protect nine belts for expansion")
	m.kits.belt = before.kits.belt
	expect(Codec.snapshot(m, ID, "probe", 1).state == before, "rejections leave model untouched")
	var missing := Codec.snapshot(m, ID, "probe", 1)
	missing.supply_id = Line.PREWIRED_SUPPLY
	expect(not Codec.decode(missing, ID).ok, "old line cannot have a gap")
	expect(m.place("belt", Vector2i(-9, 21)).ok, "fixture obstacle at the very end")
	before = Codec.snapshot(m, ID, "probe", 1).state
	expect(not m.connect_return(Vector2i(-9, 18)).ok, "late collision rejects the whole span")
	expect(before == Codec.snapshot(m, ID, "probe", 1).state, "no partially built prefix")
	expect(not Codec.decode(Codec.snapshot(m, ID, "probe", 1), ID).ok, "reject isolated belt in save")


func _broken_routes(m: Line) -> void:
	var valid := Codec.snapshot(m, ID, "probe", 1)
	var damaged := valid.duplicate(true)
	damaged.state.entities[0].input_cursors.metal_plate = 2
	expect(not Codec.decode(damaged, ID).ok, "no previous delivery while all plates are queued")
	damaged = valid.duplicate(true)
	damaged.state.kits.belt += 1
	expect(not Codec.decode(damaged, ID).ok, "reject wrong belt balance")
	damaged = valid.duplicate(true)
	damaged.supply_id = Line.PREWIRED_SUPPLY
	expect(not Codec.decode(damaged, ID).ok, "old fixed layout cannot use another port")
	damaged = valid.duplicate(true)
	damaged.supply_id = "unknown"
	expect(not Codec.decode(damaged, ID).ok, "unrecognized supply")
	for cell in [Vector2i(-7, 15), Line.RETURN_HEAD, Line.RETURN_START, Vector2i(-8, 19), Vector2i(-9, 21)]:
		damaged = valid.duplicate(true)
		var idx: int = damaged.state.entities.find_custom(func(e): return e.x == cell.x and e.z == cell.y)
		damaged.state.entities[idx].dir = Line.DIRS.find(Vector2i.UP)
		expect(not Codec.decode(damaged, ID).ok, "reversed cell %s" % cell)
		damaged.state.entities.remove_at(idx)
		damaged.state.kits.belt += 1
		expect(not Codec.decode(damaged, ID).ok, "missing refunded cell %s" % cell)


func _prewired(m: Line) -> void:
	# Construct the earlier layout independently of the new build command.
	var path: Array[Vector2i] = [Vector2i(-7, 17), Vector2i(-8, 17), Vector2i(-8, 18),
		Vector2i(-8, 19), Vector2i(-8, 20), Vector2i(-8, 21)]
	expect(m.place_path(path, Line.DIRS.find(Vector2i.DOWN)).ok, "old belt shape")
	m.supply_id = Line.PREWIRED_SUPPLY
	var restored := roundtrip(m)
	if restored == null:
		return
	expect(restored.supply_id == Line.PREWIRED_SUPPLY and restored.kits.belt == 188, "preserve old supply")
	expect(restored.start_feed().ok, "old feed")
	locate(restored, -29, -11)
	expect(restored.set_device_enabled(restored.entity_at(Line.MINE).id, true).ok, "old mine")
	expect(Journey.new(restored).stage == Stage.PLATES, "old supply skips new action")
	locate(restored, -6.5, 16.5)
	expect(not restored.connect_return(Vector2i(-10, 19)).ok, "no new expense on the old line")
	restored.advance(105)
	expect(restored.core.items.get("metal_plate", 0) >= 4, "old line delivers")
	roundtrip(restored)
