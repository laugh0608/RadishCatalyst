extends RefCounted

## Graybox dimensions only. Occupancy, port locations and intake are still
## owned by the model. North is the far side in the fixed C2 view.
const Integrated := preload("res://data/factory/integrated_rules.gd")
const Logistics := preload("res://scripts/core/logistics.gd")
const Passage := preload("res://scripts/core/first_passage.gd")
const OuterPassage := preload("res://scenes/world/OuterPassage.tscn")
const SolventReactor := preload("res://scenes/world/SolventReactor.tscn")
const Sightlines := preload("res://scripts/world/factory_sightlines.gd")
const IN_COLOR := Color("e0a23a")
const OUT_COLOR := Color("46c8c0")
const ARRIVAL_TIME := 0.45
const DECK := 0.24
const PORT_DEPTH := 0.60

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
			_box(node, Vector3(size.x, DECK, size.z), Vector3.ZERO, Color("34465a"))
			_box(node, Vector3(size.x - 1.6, 0.92, size.z - 2.3),
				Vector3(0.8, DECK, 1.5), color.darkened(0.17))
			_box(node, Vector3(size.x - 2.6, size.y - 1.16, size.z - 3.85),
				Vector3(1.3, 1.16, 2.83), color)
			if entity.has("repaired"):
				var lamp := MeshInstance3D.new()
				var strip := BoxMesh.new()
				strip.size = Vector3(2.8, 0.07, 0.16)
				lamp.mesh = strip
				lamp.position = Vector3(3.0, size.y + 0.04, 3.08)
				lamp.material_override = Sightlines.indicator_material(Color("62ffcb") if entity.repaired else Color("ff7848"))
				node.add_child(lamp)
		"assembler":
			# The carrier belt runs behind the whole press. Leave the far
			# edge low enough to see the load even from the south at 16.
			_box(node, Vector3(size.x, DECK, size.z), Vector3.ZERO, color.darkened(0.36))
			_box(node, Vector3(1.66, 0.31, 1.14), Vector3(0.67, DECK, 0.86), color.darkened(0.16))
			_box(node, Vector3(1.46, size.y - 0.55, 0.72), Vector3(0.77, 0.55, 1.28), color)
		"collector", "refinery", "crusher", "reactor", "storage", "cell_generator":
			# Keep the terminal cells on the deck clear of the housing.
			var left := 0.08 if entity.type == "collector" else PORT_DEPTH
			var right := 0.08 if entity.type in ["storage", "cell_generator"] else PORT_DEPTH
			_box(node, Vector3(size.x - left - right, size.y - DECK, size.z - 0.12),
				Vector3(left, DECK, 0.06), color)
			_box(node, Vector3(size.x, DECK, size.z), Vector3.ZERO, color.darkened(0.35))
		_:
			_box(node, size, Vector3.ZERO, color)


func build_catalyst_store(node: Node3D, color: Color) -> void:
	# At the south site the main plate return runs right along the far edge.
	# Keep the 2 × 2 pad, with the tall part and its label on the near side.
	_box(node, Vector3(2, DECK, 2), Vector3.ZERO, color.darkened(0.18))
	_box(node, Vector3(1.34, 0.24, 1.36), Vector3(PORT_DEPTH, DECK, 0.64), color.darkened(0.08))
	_box(node, Vector3(1.18, 0.60, 0.78), Vector3(0.70, 0.48, 1.22), color)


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


func build_ports(node: Node3D, model: RefCounted, entity: Dictionary) -> void:
	# Called only at layout rebuild. A physical connection is independent
	# of whether the belt is empty or the machine is currently powered.
	if entity.type == "belt":
		return
	var compact := Logistics.transport(entity)
	for role in ["input", "output"]:
		var incoming: bool = role == "input"
		for port in Logistics.ports(model, entity, role):
			var link := Logistics.input_connection(model, entity, port) if incoming else Logistics.output_connection(model, port)
			var normal := Vector3(port.dx, 0, port.dz)
			var center := Vector3(port.x - entity.x + 0.5, Sightlines.BELT_HEIGHT if compact else DECK, port.z - entity.z + 0.5)
			var tray := Node3D.new()
			tray.name = "%s_%d" % [role, port.index]
			tray.position = center + normal * 0.5
			tray.rotation.y = atan2(normal.x, normal.z)
			if compact:
				tray.scale = Vector3.ONE * 0.40
			node.add_child(tray)
			var mark := _port_tray(tray, incoming, link.ok)
			if entity.type == Integrated.CORE and incoming and port.dz == -1:
				north_marks[port.index] = mark


func _port_tray(tray: Node3D, incoming: bool, connected: bool) -> MeshInstance3D:
	# Local +Z faces out. Only connected trays reach the edge of the pad.
	var depth := PORT_DEPTH if connected else PORT_DEPTH - 0.14
	_box(tray, Vector3(0.76, 0.07, depth), Vector3(-0.38, 0, -PORT_DEPTH), Color("1d2a3c"))
	if connected:
		for x in [-0.43, 0.36]:
			_box(tray, Vector3(0.07, 0.14, depth), Vector3(x, 0, -PORT_DEPTH), Color("708698"))
	var material := Sightlines.indicator_material(IN_COLOR if incoming else OUT_COLOR)
	var mark := sightlines.direction_mark(tray, Vector3(0, 0.081, -PORT_DEPTH + depth * 0.5),
		Vector2i.UP if incoming else Vector2i.DOWN, material)
	mark.name = "Flow"
	if not connected:
		mark.scale = Vector3.ONE * 0.70
	return mark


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
