extends RefCounted

const FirstRun := preload("res://scripts/core/first_run_model.gd")

const JUNCTIONS := [
	[-24, -10], [-24, 0], [-24, 8], [-16, 16], [-24, 21], [-16, 22],
]


static func build(core_start := false) -> Dictionary:
	if core_start:
		return {"ok": true, "model": preload("res://scripts/core/core_start_model.gd").new()}
	var model := FirstRun.new()
	# Start inside the core's interaction radius.
	model.actor.z = 20.5
	model.core.items = model.starting_items.duplicate()
	model.core.items.erase(model.Energy.CELL)
	var research := model.research(model.Progression.ASSEMBLY)
	if not research.ok:
		return research
	for cell in JUNCTIONS:
		var result := model.place("power_junction", Vector2i(cell[0], cell[1]))
		if not result.ok:
			return _failure("power_junction", cell, result)
	var collector := model.place("collector", FirstRun.MINE)
	if not collector.ok:
		return _failure("collector", [-28, -12], collector)
	var refinery := model.place("refinery", FirstRun.PRIMARY)
	if not refinery.ok:
		return _failure("refinery", [-24, 4], refinery)
	var input_path := model.place_path(
		FirstRun.belt_cells([Vector2i(-26, -11), Vector2i(-26, 4), Vector2i(-25, 4)]),
		model.DIRS.find(Vector2i.RIGHT)
	)
	if not input_path.ok:
		return _failure("belt I->F", [], input_path)
	# Keep the last belt facing the empty construction area. A queued plate
	# can leave it without rotating, replacing or refunding the existing end.
	var output_path := model.place_path(FirstRun.main_output(), model.DIRS.find(Vector2i.DOWN))
	if not output_path.ok:
		return _failure("belt F->return", [], output_path)
	for spec in [["assembler", FirstRun.PRESS], ["storage", FirstRun.TERMINAL],
			[model.Energy.GENERATOR, FirstRun.GENERATOR], ["splitter", FirstRun.FORK]]:
		var placed := model.place(spec[0], spec[1], model.DIRS.find(Vector2i.DOWN) if spec[0] == "splitter" else 0)
		if not placed.ok:
			return placed
	var generator := model.entity_at(FirstRun.GENERATOR)
	generator.fuel[model.Energy.CELL] = FirstRun.CELL_COUNT
	# Core west output -> assembler -> west input. The north fork stops at
	# the edge of the building lane until the player connects both ends.
	var service_belts := [
		FirstRun.belt_cells([Vector2i(-12, 23), Vector2i(-16, 23), Vector2i(-16, 24)]),
		FirstRun.belt_cells([FirstRun.PACK_BELT]),
		FirstRun.belt_cells([Vector2i(-25, -7), Vector2i(-15, -7)]),
	]
	for path: Array[Vector2i] in service_belts:
		var destination: Vector2i = path.back() + Vector2i.RIGHT
		var line := model.place_path(path, 0, null if destination == FirstRun.INLET else destination)
		if not line.ok:
			return _failure("service belt", path, line)
	collector.entity.enabled = false
	model.revision += 1
	model._refresh_automatic_power()
	return {"ok": true, "model": model, "collector": collector.entity, "refinery": refinery.entity}


static func _failure(step: String, cell: Array, result: Dictionary) -> Dictionary:
	return {"ok": false, "reason": "%s %s: %s" % [step, str(cell), result.get("reason", "失败")]}
