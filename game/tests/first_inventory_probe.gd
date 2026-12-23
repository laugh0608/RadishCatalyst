extends "res://tests/first_run_probe.gd"

const Store := preload("res://scripts/save/store.gd")
const Stage := Journey.Stage
const CASES := ["taken", "queued", "working", "moving"]
var folder: String


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2 or not args[1].is_valid_identifier() or args[0] not in ["write", "read"]:
		push_error("Expected write|read and an isolated batch name")
		quit(2)
		return
	folder = ProjectSettings.globalize_path("res://../tools/runtime-intake/check-runs/formal-first-run/inventory/").path_join(args[1])
	if args[0] == "write":
		if DirAccess.dir_exists_absolute(folder):
			push_error("Use a fresh batch")
			quit(2)
			return
		_prepare()
	else:
		for checkpoint in CASES:
			_resume(checkpoint)
	print("Inventory %s: %d assertions, %d failures" % [args[0], checks, failures])
	quit(0 if failures == 0 else 1)


func _save(m: Line, checkpoint: String) -> void:
	var result := Store.new(folder.path_join(checkpoint)).create(m, checkpoint)
	expect(result.ok, "write %s %s" % [checkpoint, result.get("reason", "")])


func _prepare() -> void:
	var m: Line = Setup.build_prebuilt().model
	var core: int = m.core.id
	var press: int = m.entity_at(Line.PRESS).id
	expect(m.supply_id == "factory_first_run_v5" and not m.plate_offer(core, false).ok, "no early offer")
	expect(m.start_feed().ok, "feed")
	locate(m, -29, -11)
	expect(m.set_device_enabled(m.entity_at(Line.MINE).id, true).ok, "mine")
	locate(m, -7.5, 16.5)
	expect(m.connect_return(Line.PREWIRED_CORNER).ok, "return")
	m.advance(115)
	expect(not m.move_plates(core, false, 1).ok, "out of reach")
	locate(m, -10, 21)
	var before := Codec.snapshot(m, ID, "ready", 1)
	expect(m.core.items.metal_plate > 4 and m.plate_offer(core, false).limit == 4, "surplus production capped")
	for n in [0, -1, 5, 1.5, true, "1"]:
		expect(not m.move_plates(core, false, n).ok, "invalid quantity")
	expect(not m.move_plates(press, false, 2).ok and not m.move_plates(-1, true, 1).ok, "invalid device")
	expect(not m.collect_plates().ok and not m.transfer(core, "metal_plate", false, true).ok, "no bypass")
	expect(Codec.snapshot(m, ID, "ready", 1).state == before.state, "atomic refusal")
	var previous := before.duplicate(true)
	previous.supply_id = Line.FIXED_SUPPLY
	var legacy: Line = Codec.decode(previous, ID).model
	expect(not legacy.plate_offer(core, false).ok and legacy.collect_plates().ok, "original v2 withdrawal")
	locate(legacy, -14, 23)
	expect(legacy.transfer(press, "metal_plate", true, true).ok, "original v2 deposit")
	expect(roundtrip(legacy).supply_id == Line.FIXED_SUPPLY, "v2 remains v2")
	var empty := before.duplicate(true)
	empty.state.bag.metal_plate = 0
	expect(not Codec.decode(empty, ID).ok, "no empty stack pointing to press")
	var excessive := before.duplicate(true)
	excessive.state.entities[0].items.metal_plate -= 5
	excessive.state.bag.metal_plate = 5
	expect(not Codec.decode(excessive, ID).ok, "balanced but over budget")
	m.bag.catalyst = 200
	expect(not m.move_plates(core, false, 1).ok, "full bag")
	m.bag.erase("catalyst")
	expect(m.move_plates(core, false, 4).ok and m.move_plates(core, true, 1).ok, "return one")
	expect(not m.move_plates(core, true, 4).ok and m.bag.metal_plate == 3, "no partial retry")
	var stock: int = m.core.items.metal_plate
	m.core.items.metal_plate = Line.Integrated.ITEM_LIMIT - 1
	expect(m.plate_offer(core, true).limit == 1 and not m.move_plates(core, true, 2).ok, "core remaining room")
	m.core.items.metal_plate += 1
	expect(not m.move_plates(core, true, 1).ok and m.bag.metal_plate == 3, "core full")
	m.core.items.metal_plate = stock
	_save(m, "taken")
	locate(m, -14, 23)
	expect(not m.move_plates(press, false, 1).ok, "cannot take inputs")
	expect(m.move_plates(press, true, 1).ok and m.plates_needed() == 1, "single input")
	var single := roundtrip(m)
	if single != null:
		locate(single, -10, 21)
		expect(single.move_plates(core, true, 2).ok, "return remainder")
		expect(Journey.new(single).stage == Stage.PLATES and single.plates_needed() == 3, "can replenish after just one")
		_save(single, "queued")
	expect(m.move_plates(press, true, 1).ok, "start batch")
	m.advance(1.0)
	expect(m.entity_at(Line.PRESS).processing and m.plates_needed() == 1, "invested counted once")
	expect(not m.cancel_batch(press).ok and m.bag == {"metal_plate": 1}, "cannot extract an automatic batch")
	_save(m, "working")
	m.advance(9.1)
	expect(m.entity_at(Vector2i(-12, 25)).cargo == "construction_pack" and m.plates_needed() == 1, "moving counted once")
	_save(m, "moving")


func _resume(checkpoint: String) -> void:
	var store := Store.new(folder.path_join(checkpoint))
	var worlds := store.list_worlds()
	expect(worlds.size() == 1, "one isolated world")
	if worlds.size() != 1:
		return
	var read := store.load_world(worlds[0].world_id)
	expect(read.ok and read.source == "main", "read " + checkpoint)
	if not read.ok:
		return
	var m: Line = read.model
	var press: Dictionary = m.entity_at(Line.PRESS)
	var need := 3 if checkpoint == "queued" else 1
	expect(m.plates_needed() == need and m.supply_id == Line.SUPPLY, "remaining after restore")
	expect(Journey.new(m).stage == (Stage.PLATES if checkpoint == "queued" else Stage.CARRY), "restored objective")
	match checkpoint:
		"taken": expect(m.bag.metal_plate == 3, "three carried")
		"queued": expect(press.input.metal_plate == 1, "one pending")
		"working": expect(press.processing and press.invested.metal_plate == 2, "in machine")
		"moving": expect(m.entity_at(Vector2i(-12, 25)).cargo == "construction_pack", "on belt")
	locate(m, -10, 21)
	expect(not m.move_plates(m.core.id, false, need + 1).ok and m.move_plates(m.core.id, false, need).ok, "exact refill")
	locate(m, -14, 23)
	expect(m.move_plates(press.id, true, m.bag.metal_plate).ok, "load outstanding")
	expect(Journey.new(m).stage == Stage.PROCESS and m.material_balance().balanced, "wait only now")
	m.advance(24)
	locate(m, -10, 21)
	expect(Journey.new(m).stage == Stage.ASSEMBLE and m.build_kit().ok and m.material_balance().balanced, "both delivered")
