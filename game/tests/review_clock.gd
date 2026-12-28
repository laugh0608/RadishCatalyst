extends Node

## Test-only wall clock. Observe the Boot world after simulation. Do not
## infer player intent from time spent standing still or record raw input.
const Opening := preload("res://scripts/core/core_start_model.gd")
const Line := preload("res://scripts/core/first_run_model.gd")
const Stage := preload("res://scripts/world/factory_journey.gd").Stage
const Step := Line.Catalyst.Step
const Phase := Line.Passage.Step

var boot: Control
var world: Node3D
var headless := false
var previous_ms := -1
var previous_position := Vector3.ZERO
var previous_bucket := ""
var last_event := []
var north_threshold := 2
var elapsed_ms := 0
var totals := {"walk": 0, "routing": 0, "plates_near_core": 0, "plates_elsewhere": 0,
	"packs": 0, "shipment": 0, "north_pickup": 0, "catalyst_shipment": 0,
	"passage_materials": 0, "passage_work": 0, "other": 0}


func _init(menu: Control) -> void:
	boot = menu
	process_priority = 1
	headless = DisplayServer.get_name() == "headless"


func _ready() -> void:
	if not headless:
		get_window().focus_exited.connect(_pause)


func _pause() -> void:
	if previous_ms >= 0:
		_report("focus_out")
		previous_ms = -1


func _process(_delta: float) -> void:
	if boot.menu.visible or (not headless and not get_window().has_focus()):
		return
	if world == null:
		world = boot.get_child(-1)
		if not world.model is Line:
			print("Review clock skipped for previous supply")
			set_process(false)
			return
		# A resumed, completed world can already have more than two plates.
		# Report the next delivery once, without streaming every later batch.
		if not world.model is Opening:
			north_threshold = maxi(2, world.model.shipped() + 1)
		world.tree_exiting.connect(_finish)
	var now := Time.get_ticks_msec()
	var pos: Vector3 = world.player.position
	var model: Line = world.model
	var stage: int = world.journey.stage
	if previous_ms >= 0:
		var bucket := previous_bucket if pos.is_equal_approx(previous_position) else "walk"
		totals[bucket] += now - previous_ms
		elapsed_ms += now - previous_ms
	var plates: int = model.core.items.get("metal_plate", 0)
	var step: Step = world.journey.chemistry.step
	var phase: Phase = world.journey.chemistry.passage.phase
	var event: Array
	if model is Opening:
		event = [stage, model.collected.size(), model.crafted, boot.store.sequence, world._inventory_open(), world.placement.active,
			model.frame_assembled("refinery"), model.frame_assembled("assembler"), model.completed > 0,
			plates > 0, not model.entity_at(Line.PRESS).is_empty(), model.connected_corner() != Vector2i.ZERO]
	else:
		event = [stage, step, phase, model.bag.get("crust_solvent", 0), boot.store.sequence, world.placement.active, world.completion_panel.visible,
			mini(plates, Line.PLATES), mini(model.shipped(), north_threshold), model.linked(),
			world._inventory_open(), model.bag.get("metal_plate", 0), model.plates_fed(),
			model.supply_id, model.core.items.get("porous_carrier", 0), model.entity_at(Line.PRESS).input.get("porous_carrier", 0)]
	if previous_ms < 0 or event != last_event:
		_report("start_or_resume" if previous_ms < 0 else "change")
		last_event = event
	previous_ms = now
	previous_position = pos
	previous_bucket = "other"
	if stage == Stage.RETURN:
		previous_bucket = "routing"
	elif stage == Stage.PLATES and plates < (model.plates_needed() if model.supply_id == Line.SUPPLY else Line.PLATES):
		previous_bucket = "plates_near_core" if model.near_entity(model.core) else "plates_elsewhere"
	elif stage == Stage.PROCESS:
		previous_bucket = "packs"
	elif stage == Stage.SHIP:
		previous_bucket = "shipment"
	elif step == Step.OFFER and not world.completion_panel.visible and model.shipped() < Line.Catalyst.PLATES and world.journey.in_range():
		previous_bucket = "north_pickup"
	elif step == Step.SHIP:
		previous_bucket = "catalyst_shipment"
	elif phase == Phase.WORK:
		previous_bucket = "passage_work"
	elif phase == Phase.PICKUP and world.journey.in_range() and world.journey.chemistry.passage.order.pickup_amount() == 0:
		previous_bucket = "passage_materials"


func _finish() -> void:
	if previous_ms >= 0:
		_report("exit")


func _report(event: String) -> void:
	var model: Line = world.model
	if model is Opening:
		print("review ", JSON.stringify({
			"event": event, "mode": "synthetic" if headless else "manual",
			"supply_id": model.supply_id, "feed_open": model.started(), "carrier_stock": model.core.items.get("porous_carrier", 0),
			"elapsed_ms": elapsed_ms, "totals_ms": totals, "stage": Stage.keys()[world.journey.stage],
			"model_s": snappedf(model.time, 0.05), "sequence": boot.store.sequence,
			"sites": model.collected.size(), "crafted": model.crafted, "repaired": model.core.repaired,
			"assembled": model.collector_assembled(), "grid": model.grid_installed(), "preview": world.placement.active,
			"installed": not model.entity_at(Line.MINE).is_empty(), "ore": model.outlet_ore(), "mined": model.generated,
			"furnace_frame": model.frame_assembled("refinery"), "press_frame": model.frame_assembled("assembler"),
			"fork": not model.entity_at(Line.FORK).is_empty(), "primary": not model.entity_at(Line.PRIMARY).is_empty(),
			"press": not model.entity_at(Line.PRESS).is_empty(), "returned": model.connected_corner() != Vector2i.ZERO,
			"refined": model.completed, "received": model.core.items.get("metal_plate", 0), "ready": model.line_complete(),
			"inventory_open": world._inventory_open(), "kw": model.power_state().available_kw
		}))
		return
	print("review ", JSON.stringify({
		"event": event, "mode": "synthetic" if headless else "manual",
		"supply_id": model.supply_id, "feed_open": model.started(), "carrier_stock": model.core.items.get("porous_carrier", 0),
		"carrier_input": model.entity_at(Line.PRESS).input.get("porous_carrier", 0),
		"carrier_transit": model.entities.filter(func(e): return e.get("cargo") == "porous_carrier").size(),
		"elapsed_ms": elapsed_ms, "totals_ms": totals,
		"stage": Stage.keys()[world.journey.stage], "model_s": snappedf(model.time, 0.05),
		"chemistry": Step.keys()[world.journey.chemistry.step], "catalyst": model.delivered,
		"passage": Phase.keys()[world.journey.chemistry.passage.phase], "doses": model.bag.get("crust_solvent", 0),
		"bag_catalyst": model.bag.get("catalyst", 0), "rich_crystal": model.bag.get("rich_crystal", 0),
		"sequence": boot.store.sequence, "preview": world.placement.active,
		"panel": world.completion_panel.visible, "linked": model.linked(),
		"plates": model.core.items.get("metal_plate", 0), "kit": model.kits.refinery,
		"inventory_open": world._inventory_open(), "bag_plates": model.bag.get("metal_plate", 0), "fed": model.plates_fed(),
		"north": model.shipped(), "kw": model.power_state().available_kw
	}))
