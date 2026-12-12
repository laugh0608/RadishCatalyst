extends RefCounted

const FirstRun := preload("res://scripts/core/first_run_model.gd")

const JUNCTIONS := [
	[-24, -10], [-24, 0], [-24, 8], [-16, 16], [-24, 21], [-16, 22],
]


static func build() -> Dictionary:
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
		_path([[-26, -11], [-26, 4], [-25, 4]]),
		model.DIRS.find(Vector2i.RIGHT)
	)
	if not input_path.ok:
		return _failure("belt I->F", [], input_path)
	var output_path := model.place_path(
		_path([[-22, 4], [-11, 4], [-11, 9], [-11, 10], [-10, 10], [-7, 10], [-7, 17], [-8, 17], [-8, 21]]),
		model.DIRS.find(Vector2i.DOWN)
	)
	if not output_path.ok:
		return _failure("belt F->core", [], output_path)
	for spec in [["assembler", FirstRun.PRESS], ["storage", FirstRun.TERMINAL],
			[model.Energy.GENERATOR, FirstRun.GENERATOR], ["splitter", FirstRun.FORK]]:
		var placed := model.place(spec[0], spec[1], model.DIRS.find(Vector2i.DOWN) if spec[0] == "splitter" else 0)
		if not placed.ok:
			return placed
	var generator := model.entity_at(FirstRun.GENERATOR)
	generator.fuel[model.Energy.CELL] = FirstRun.CELL_COUNT
	# Core west output -> assembler -> west input. The north fork stops at
	# the edge of the building lane until the player connects both ends.
	for points in [[[-12, 23], [-16, 23], [-16, 24]], [[-12, 25]], [[-25, -7], [-15, -7]]]:
		var path := _path(points)
		var destination: Vector2i = path.back() + Vector2i.RIGHT
		var line := model.place_path(path, 0, null if destination == FirstRun.INLET else destination)
		if not line.ok:
			return _failure("service belt", points, line)
	collector.entity.enabled = false
	model.revision += 1
	model._refresh_automatic_power()
	return {"ok": true, "model": model, "collector": collector.entity, "refinery": refinery.entity}


static func _path(points: Array) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	result.append(Vector2i(points[0][0], points[0][1]))
	for point in points.slice(1):
		var target := Vector2i(point[0], point[1])
		while result.back() != target:
			var current: Vector2i = result.back()
			var delta: Vector2i = target - current
			result.append(current + Vector2i(signi(delta.x), signi(delta.y)))
	return result


static func _failure(step: String, cell: Array, result: Dictionary) -> Dictionary:
	return {"ok": false, "reason": "%s %s: %s" % [step, str(cell), result.get("reason", "失败")]}
