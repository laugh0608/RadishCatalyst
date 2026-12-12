extends RefCounted

## Graybox dimensions only. Occupancy, port locations and intake are still
## owned by the model. North is the far side in the fixed C2 view.
const Integrated := preload("res://data/factory/integrated_rules.gd")
const Passage := preload("res://scripts/core/first_passage.gd")
const OuterPassage := preload("res://scenes/world/OuterPassage.tscn")
const SolventReactor := preload("res://scenes/world/SolventReactor.tscn")
const Sightlines := preload("res://scripts/world/slice_sightlines.gd")
const IN_COLOR := Color("e0a23a")
const OUT_COLOR := Color("46c8c0")
const ARRIVAL_TIME := 0.45

var sightlines: Sightlines
var north_marks := {}
var _core: Dictionary
var _plates := 0
var _pulse := 0.0
var _receiving: StandardMaterial3D
var _passage: Node3D
var _reactor: Dictionary
var _status: StandardMaterial3D


func _init(view: Sightlines) -> void:
	sightlines = view


func build(node: Node3D, entity: Dictionary, size: Vector3, color: Color) -> void:
	match entity.type:
		Integrated.CORE:
			_core = entity
			_plates = entity.items.get("metal_plate", 0)
			_receiving = null
			_pulse = 0.0
			north_marks.clear()
			_box(node, Vector3(size.x, 0.24, size.z), Vector3.ZERO, Color("34465a"))
			_box(node, Vector3(size.x - 0.24, 0.92, size.z - 1.62),
				Vector3(0.12, 0.24, 1.5), color.darkened(0.17))
			_box(node, Vector3(size.x - 1.5, size.y - 1.16, size.z - 3.28),
				Vector3(0.75, 1.16, 2.83), color)
			_north_ports(node)
		"assembler":
			_box(node, Vector3(size.x, 0.40, size.z), Vector3.ZERO, color.darkened(0.30))
			_box(node, Vector3(size.x - 0.2, size.y - 0.40, size.z - 1.05),
				Vector3(0.1, 0.40, 1.0), color)
		_:
			_box(node, size, Vector3.ZERO, color)


func build_catalyst_store(node: Node3D, color: Color) -> void:
	# At the south site the main plate return runs right along the far edge.
	# Keep the 2 × 2 pad, with the tall part and its label on the near side.
	_box(node, Vector3(2, 0.22, 2), Vector3.ZERO, color.darkened(0.18))
	_box(node, Vector3(1.88, 0.26, 1.36), Vector3(0.06, 0.22, 0.64), color.darkened(0.08))
	_box(node, Vector3(1.76, 0.60, 0.78), Vector3(0.12, 0.48, 1.22), color)


func build_solvent_reactor(node: Node3D, entity: Dictionary) -> void:
	var unit := SolventReactor.instantiate()
	node.add_child(unit)
	for part in unit.get_children():
		if part is MeshInstance3D and part.position.y > 0.24:
			sightlines.blockers.append(part)
	_reactor = entity
	_status = Sightlines.indicator_material(Color("547081"))
	unit.get_node("Status").material_override = _status


func update_passage(world: Node3D, opened: bool, harvested: bool) -> void:
	# Terrain outlives each rebuild of the factory devices.
	if _passage == null:
		_passage = OuterPassage.instantiate()
		_passage.position = Vector3(Passage.GATE.x, 0, Passage.GATE.y)
		var deposit: Node3D = _passage.get_node("Open/RichCrystal")
		deposit.position = Vector3(Passage.DEPOSIT.x + 0.5, 0, Passage.DEPOSIT.y + 0.5) - _passage.position
		world.add_child(_passage)
	_passage.get_node("Seal").visible = not opened
	_passage.get_node("Open").visible = opened
	_passage.get_node("Open/RichCrystal").visible = not harvested


func _box(node: Node3D, size: Vector3, corner: Vector3, color: Color) -> void:
	var body := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	body.mesh = mesh
	body.position = corner + size * 0.5
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.85
	material.render_priority = -8
	body.material_override = material
	node.add_child(body)
	if corner.y + size.y > 0.5:
		sightlines.blockers.append(body)


func _north_ports(node: Node3D) -> void:
	for role in ["input", "output"]:
		for port in Integrated.ports(Vector2i.ZERO, role):
			if port.dz != -1:
				continue
			var incoming: bool = role == "input"
			_box(node, Vector3(0.85, 0.07, 0.76), Vector3(port.x + 0.075, 0.24, 0.0), Color("1d2a3c"))
			var material := Sightlines.indicator_material(IN_COLOR if incoming else OUT_COLOR)
			var mark := sightlines.direction_mark(node, Vector3(port.x + 0.5, 0.321, 0.35),
				Vector2i.DOWN if incoming else Vector2i.UP, material)
			if incoming:
				north_marks[port.index] = mark


func update_delivery(delta: float) -> void:
	if _status != null:
		if not _reactor.output.is_empty():
			_status.albedo_color = Color("85ffd4")
		elif _reactor.processing or not _reactor.input.is_empty():
			_status.albedo_color = IN_COLOR
		else:
			_status.albedo_color = Color("547081")
	var count: int = _core.items.get("metal_plate", 0)
	if count > _plates:
		# The core advances its round-robin cursor on accepted cargo only.
		var next: int = _core.input_cursors.get("metal_plate", 0)
		var port := posmod(next - 1, Integrated.ports(Vector2i.ZERO, "input").size())
		if north_marks.has(port):
			if _receiving != null:
				_receiving.albedo_color = IN_COLOR
			_receiving = north_marks[port].material_override
			_pulse = ARRIVAL_TIME
	_plates = count
	if _receiving != null:
		_pulse = maxf(0.0, _pulse - delta)
		_receiving.albedo_color = IN_COLOR.lerp(Color("fffce0"), _pulse / ARRIVAL_TIME)
		if _pulse == 0.0:
			_receiving = null
