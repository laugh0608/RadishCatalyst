extends Node3D

const Model := preload("res://scripts/probe_factory/model.gd")
const PowerStatus := preload("res://scripts/probe_factory/power_status.gd")
const Parts := preload("res://scripts/probe_factory/overlays.gd")
const Integrated := preload("res://data/factory/integrated_rules.gd")
const Progression := preload("res://data/factory/integrated_progression.gd")
const Frontier := Integrated.Frontier
const Slots := preload("res://scripts/probe_factory/item_slot.gd")
const ASSET_ROOT := "res://assets/factory/"
const FOUNDATION_CORE_PATH := ASSET_ROOT + "base-core/core-r2.tscn"
const FOUNDATION_REACTOR_PATH := ASSET_ROOT + "base-reactor/reactor-r2.tscn"
const STATUS := {"running": "77d8c6", "ready": "b2c5b3", "waiting": "e2b365", "blocked": "e58864"}
const ROUTING_ATTACHMENTS := ["splitter", "merger", "admission_gate", Integrated.Timed.TYPE]
var resource_error := ""
var prepared := false
var camera := Camera3D.new()
var sun := DirectionalLight3D.new()
var environment := Environment.new()
var inspection_target: Variant = null
var target := Vector3(0, 0.25, 0.3)
var world_model: RefCounted
var yaw := 25.0
var integrated_camera := false
var core_span := 21.0
var zoom := 1.0
var models := {}
var assets := {}
var mesh_faces := {}
var engineer: Node3D
var body: Node3D
var limbs: Array[Node3D] = []
var grid := Node3D.new()
var ghost := Node3D.new()
var selection := Node3D.new()
var focus_highlight := preload("res://scripts/probe_factory/focus_highlight.gd").new()
var logical_pixel_scale := 1.0
var port_hints := Node3D.new()
var port_key := ""
var build_model := Node3D.new()
var build_model_type := ""
var device_affordances := true
var input_hint_mat := Parts.material("73ddd0")
var output_hint_mat := Parts.material("f0c16b")
var barriers: Node3D
var terrain_key := ""
var sample: Node3D
var sample_icon: Sprite3D
var rich_mat := Parts.material("bb8be8", 0.32, 0.24)
var solvent_mat := Parts.material("91d970", 0.3, 0.3)
var wiring := Node3D.new()
var wiring_key := ""
var quiet_wire_mat := Parts.material("8c825e")
var power_range := preload("res://scripts/probe_factory/power_range.gd").new()
var last_revision := -1
var visual_revision := -1
var visual_time := -1.0
var ghost_key := ""
var selection_key := ""
var valid_mat := Parts.material("73d0b3", 0, 0.7)
var invalid_mat := Parts.material("dc8065", 0, 0.7)
var select_mat := Parts.material("edc576", 0.1, 0.65)
var crystal_mat := Parts.material("70c8d1", 0.32, 0.24)
var catalyst_mat := Parts.material("deb25b", 0.5, 0.3)
var cyan_mat := Parts.material("5bd6c8", 0, 0.32)
var dark_mat := Parts.material("273b40", 0.5, 0.42)
var status_mesh := SphereMesh.new()
var status_materials := {}
var cargo_materials := {}


func _ready() -> void:
	integrated_camera = world_model != null and Integrated.matches_supply(world_model.supply_id)
	if integrated_camera:
		yaw = 0.0
		var core_path := Integrated.MODEL_PATH
		if world_model.core_upgrades.has(3):
			core_path = Integrated.Controls.CORE_MODEL_PATH
		elif world_model.supply_id == Integrated.SUPPLY_ID:
			core_path = FOUNDATION_CORE_PATH
		assets.base_core = load(core_path)
		resource_error = _check_core_asset(assets.base_core, world_model.core_upgrades.size() + 1)
		if not resource_error.is_empty():
			return
	cargo_materials = {"crystal": crystal_mat, "catalyst": catalyst_mat, "crust_solvent": solvent_mat, "rich_crystal": rich_mat}
	for item in Model.DiscoveryRules.Expansion.NAMES.keys() + Model.DiscoveryRules.Energy.NAMES.keys() + [Frontier.CAPSULE]:
		cargo_materials[item] = Parts.material(Slots.ACCENTS[item], 0.3, 0.5)
	status_mesh.radius = 0.5
	status_mesh.height = 1.0
	for kind in STATUS:
		var mat := Parts.material(STATUS[kind])
		mat.emission_enabled = true
		mat.emission = Color(STATUS[kind])
		mat.emission_energy_multiplier = 0.5
		status_materials[kind] = mat
	for name in ["yard", "ore", "collector", "reactor", "storage", "engineer", "cargo",
		"belt-2", "belt-4", "belt-6", "belt-8", "belt-10", "belt-12", "belt-14"]:
		var asset_path: String = ASSET_ROOT + name + ".glb"
		if name == "reactor" and integrated_camera and world_model.supply_id == Integrated.SUPPLY_ID:
			asset_path = FOUNDATION_REACTOR_PATH
		assets[name] = load(asset_path)
		if not assets[name] is PackedScene:
			resource_error = "缺少工厂模型：" + name
			return
	var yard: Node3D = assets.yard.instantiate()
	add_child(yard)
	yard.scale = Vector3(64.0 / 20.0, 1, 64.0 / 13.0)
	yard.position.z = -0.5 * yard.scale.z
	if world_model != null and world_model.has_method("power_state"):
		for type in ["power_source", "power_junction"]:
			assets[type] = load(ASSET_ROOT + "power/" + type.replace("_", "-") + ".glb")
			if not assets[type] is PackedScene:
				resource_error = "缺少电力模型：" + type
				return
		if Model.DiscoveryRules.routing_world(world_model.supply_id):
			for kind in ["splitter", "merger"]:
				assets[kind] = load(ASSET_ROOT + "routing/" + kind + ".glb")
				if not assets[kind] is PackedScene:
					resource_error = "缺少物流附件模型：" + kind
					return
		if world_model.kits.has("admission_gate"):
			assets.admission_gate = load(ASSET_ROOT + "admission/admission-gate.glb")
			if not assets.admission_gate is PackedScene:
				resource_error = "缺少物品准入口模型"
				return
		if world_model.kits.has(Integrated.Timed.TYPE):
			assets[Integrated.Timed.TYPE] = load(Integrated.Timed.MODEL_PATH)
			if not assets[Integrated.Timed.TYPE] is PackedScene:
				resource_error = "缺少节拍调度器模型"
				return
		if world_model.has_method("assemble"):
			for kind in ["crusher", "refinery", "assembler", "iron-ore", "carbon-ore"]:
				assets[kind] = load(ASSET_ROOT + "expansion/" + kind + ".glb")
				if not assets[kind] is PackedScene:
					resource_error = "缺少生产扩建模型：" + kind
					return
		if integrated_camera or world_model.supply_id == Model.DiscoveryRules.Energy.SUPPLY_ID:
			assets.cell_generator = load(ASSET_ROOT + "energy/cell_generator.glb")
			if not assets.cell_generator is PackedScene:
				resource_error = "缺少电芯发电机模型"
				return
		if world_model.kits.has(Integrated.Storage.TYPE):
			assets[Integrated.Storage.TYPE] = load(Integrated.Storage.MODEL_PATH)
			if not assets[Integrated.Storage.TYPE] is PackedScene:
				resource_error = "缺少电网储能模型"
				return
		barriers = Node3D.new()
		add_child(barriers)
		_build_mineral_barriers()
	var sites: Array[Vector2i] = world_model.ore_sites() if world_model != null else Model.Rules.ore_sites()
	for cell in sites:
		if integrated_camera and world_model.map_id == Frontier.MAP_ID and cell == Frontier.ORE:
			continue
		var mineral: String = world_model.mineral_at(cell) if world_model.has_method("mineral_at") else "crystal"
		var new_ore: bool = mineral in ["iron_ore", "carbon_ore"]
		var ore: Node3D = assets[mineral.replace("_", "-")].instantiate() if new_ore else assets.ore.instantiate()
		add_child(ore)
		ore.position = Vector3(cell.x + (1 if new_ore else 8), 0, cell.y + 1)
		if world_model != null and world_model.has_method("power_state") and world_model.mineral_at(cell) == "rich_crystal":
			ore.scale = Vector3(1, 1.7, 1)
			for part in ore.find_children("*", "MeshInstance3D", true, false):
				part.material_override = rich_mat
	# Imported transparent glass is decorative, as in the Web production yard.
	_disable_transparent_shadows(self)
	engineer = assets.engineer.instantiate()
	add_child(engineer)
	body = engineer.find_child("Body", true, false)
	for i in 4:
		limbs.append(engineer.find_child("Limb%d" % i, true, false))
	_build_lighting()
	add_child(camera)
	camera.current = true
	camera.projection = Camera3D.PROJECTION_PERSPECTIVE if integrated_camera else Camera3D.PROJECTION_ORTHOGONAL
	camera.fov = 35.0 if integrated_camera else camera.fov
	camera.keep_aspect = Camera3D.KEEP_HEIGHT
	camera.near = 0.1
	camera.far = 120
	get_viewport().size_changed.connect(sync_camera)
	sync_camera()
	for node in [grid, ghost, selection, wiring, port_hints, build_model, power_range]:
		add_child(node)
	var grid_mat := Parts.material("89958a", 0, 1)
	for x in range(-32, 33):
		_overlay_box(grid, Vector3(x, 0.035, 0), Vector3(0.014, 0.006, 64), grid_mat)
	for z in range(-32, 33):
		_overlay_box(grid, Vector3(0, 0.035, z), Vector3(64, 0.006, 0.014), grid_mat)
	for mat in [valid_mat, invalid_mat]:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color.a = 0.6
	prepared = true


func _disable_transparent_shadows(node: Node) -> void:
	if node is MeshInstance3D:
		for surface in node.mesh.get_surface_count():
			var mat = node.get_active_material(surface)
			if mat is BaseMaterial3D and mat.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
				node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for child in node.get_children():
		_disable_transparent_shadows(child)


func _build_lighting() -> void:
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("344643")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("d7ebef")
	environment.ambient_light_energy = 0.4
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	var sky := Sky.new()
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color("b6caca")
	sky_material.sky_horizon_color = Color("d7ebef")
	sky_material.ground_bottom_color = Color("536052")
	sky_material.ground_horizon_color = Color("88958a")
	sky.sky_material = sky_material
	environment.sky = sky
	environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	environment.tonemap_exposure = 0.8
	environment.ssao_enabled = true
	environment.ssao_radius = 0.6
	environment.ssao_intensity = 1.2
	var world_environment := WorldEnvironment.new()
	world_environment.environment = environment
	add_child(world_environment)
	add_child(sun)
	sun.position = Vector3(-9, 16, 9)
	sun.look_at(Vector3.ZERO)
	sun.light_color = Color("fff0ce")
	sun.light_energy = 1.0
	sun.light_angular_distance = 0.5
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 65
	sun.shadow_bias = 0.025
	sun.shadow_normal_bias = 0.06


static func _check_core_asset(scene: Resource, max_tier: int) -> String:
	if not scene is PackedScene:
		return "缺少基地核心模型"
	var asset := scene.instantiate() as Node3D
	var anchors := asset.find_child("Ports", true, false)
	var tiers := asset.find_child("TierModules", true, false)
	var error := ""
	if tiers == null or tiers.get_child_count() != max_tier:
		error = "基地核心缺少等级模块"
	else:
		for level in range(1, max_tier + 1):
			if not tiers.has_node(Progression.TIER_LABELS[level]):
				error = "基地核心缺少等级模块"
				break
	if error.is_empty() and (anchors == null or anchors.get_child_count() != 16):
		error = "基地核心必须有 16 个锚点"
	if error.is_empty():
		for role in ["input", "output"]:
			for port in Integrated.ports(Vector2i.ZERO, role):
				var anchor := anchors.get_node_or_null("Port_" + port.id) as Node3D
				if anchor == null or not (asset.transform * anchors.transform * anchor.position).is_equal_approx(Integrated.anchor(port)):
					error = "基地核心锚点坐标不符：" + port.id
					break
			if not error.is_empty():
				break
	asset.free()
	return error


func adjust_zoom(direction: int) -> void:
	if integrated_camera:
		core_span = clampf(core_span - direction, 16.0, 28.0)
	else:
		zoom = clampf(zoom + direction * 0.1, 0.45, 1.5)


func sync_camera() -> void:
	var viewport_size := get_viewport().get_visible_rect().size
	if viewport_size.y <= 0:
		return
	var pitch := deg_to_rad(50)
	var angle := deg_to_rad(yaw)
	var distance := core_span / (2.0 * tan(deg_to_rad(camera.fov) / 2.0)) if integrated_camera else 40.0
	camera.position = target + Vector3(sin(angle) * cos(pitch), sin(pitch), cos(angle) * cos(pitch)) * distance
	camera.look_at(target)
	camera.size = maxf(21, 31 / (viewport_size.x / viewport_size.y)) / zoom


func ground(screen: Vector2) -> Variant:
	return Plane(Vector3.UP, 0).intersects_ray(camera.project_ray_origin(screen), camera.project_ray_normal(screen))


func project(point: Vector3) -> Vector2:
	return camera.unproject_position(point)


func belt_inlet(screen: Vector2, cell: Vector2i) -> Dictionary:
	var origin := camera.project_ray_origin(screen)
	var direction := camera.project_ray_normal(screen)
	var best := INF
	var inlet := {}
	for hint in port_hints.get_children():
		if not hint.has_meta("inlet"):
			continue
		var dock: Vector2i = hint.get_meta("cell")
		var center := Vector3(dock.x + 0.5, hint.position.y + 0.15, dock.y + 0.5)
		var hit_point = Plane(Vector3.UP, center.y).intersects_ray(origin, direction)
		if hit_point == null or absf(hit_point.x - center.x) > 0.42 or absf(hit_point.z - center.z) > 0.42:
			continue
		var distance := screen.distance_squared_to(project(center))
		if distance < best:
			best = distance
			inlet = {"dock": dock, "target": hint.get_meta("inlet")}
	if not inlet.is_empty():
		return inlet
	# A click on the inlet's device tile also works when it identifies one port.
	var device: Dictionary = world_model.entity_at(cell)
	if device.is_empty() or device.type == "belt":
		return {}
	for port in Model.BeltLogistics.ports(world_model, device, "input"):
		if Vector2i(port.x, port.z) != cell:
			continue
		if not inlet.is_empty():
			return {}
		inlet = {"dock": cell + Vector2i(port.dx, port.dz), "target": cell}
	return inlet


func sample_screen() -> Vector2:
	return project(Vector3(Model.DiscoveryRules.SAMPLE.x, 0.85, Model.DiscoveryRules.SAMPLE.y))


func hit_sample(screen: Vector2) -> bool:
	if not world_model.has_method("near_sample") or world_model.discovery.sample_taken:
		return false
	if screen.distance_to(sample_screen()) <= 18:
		return true
	var at = ground(screen)
	return at != null and Vector2(at.x, at.z).distance_to(Model.DiscoveryRules.SAMPLE) <= 0.65


## Broad-phase bounds followed by triangles, so empty model corners do not steal clicks.
func hit(screen: Vector2) -> int:
	var origin := camera.project_ray_origin(screen)
	var direction := camera.project_ray_normal(screen)
	var distance := INF
	var found := -1
	var ground_point = ground(screen)
	if ground_point == null or world_model == null:
		return -1
	# Commands may request a focus target before the next draw synchronizes new entities.
	if last_revision != world_model.revision:
		_rebuild(world_model)
	var candidates := {}
	# Tall machines project toward the camera, bounded by maximum model height.
	for x in range(floori(ground_point.x) - 5, floori(ground_point.x) + 6):
		for z in range(floori(ground_point.z) - 5, floori(ground_point.z) + 6):
			var e: Dictionary = world_model.entity_at(Vector2i(x, z))
			if not e.is_empty():
				candidates[e.id] = true
	for id in candidates:
		for part in models[id].hit_parts:
			if not part.is_visible_in_tree():
				continue
			var inverse: Transform3D = part.global_transform.affine_inverse()
			var local_origin: Vector3 = inverse * origin
			var local_direction: Vector3 = inverse.basis * direction
			if part.get_aabb().intersects_ray(local_origin, local_direction) == null:
				continue
			var faces: PackedVector3Array = mesh_faces[part.mesh.get_instance_id()]
			for index in range(0, faces.size(), 3):
				var at = Geometry3D.ray_intersects_triangle(local_origin, local_direction, faces[index], faces[index + 1], faces[index + 2])
				if at == null:
					continue
				var point: Vector3 = part.global_transform * at
				var d := origin.distance_squared_to(point)
				if d < distance:
					distance = d
					found = id
	return found


static func travel_position(entry: Vector2i, dir: int, progress: float) -> Vector2:
	var out: Vector2i = Model.DIRS[dir]
	if (entry.x * out.x + entry.y * out.y) == 0:
		var center := Vector2(entry + out) * 0.5
		var start := atan2(-out.y, -out.x)
		var sweep := atan2(out.x * entry.y - out.y * entry.x, (out.x * entry.x + out.y * entry.y))
		var angle := start + sweep * progress
		return center + Vector2(cos(angle), sin(angle)) * 0.5
	return Vector2(entry) * (0.5 - progress) if progress < 0.5 else Vector2(out) * (progress - 0.5)


static func _overlay_box(parent: Node3D, at: Vector3, size: Vector3, mat: Material) -> MeshInstance3D:
	var part := Parts.box(parent, at, size, mat)
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return part


static func footprint(parent: Node3D, cell: Vector2i, def: Dictionary, mat: Material) -> void:
	var x: float = cell.x
	var z: float = cell.y
	_overlay_box(parent, Vector3(x + def.w * 0.5, 0.075, z), Vector3(def.w, 0.025, 0.04), mat)
	_overlay_box(parent, Vector3(x + def.w * 0.5, 0.075, z + def.d), Vector3(def.w, 0.025, 0.04), mat)
	_overlay_box(parent, Vector3(x, 0.075, z + def.d * 0.5), Vector3(0.04, 0.025, def.d), mat)
	_overlay_box(parent, Vector3(x + def.w, 0.075, z + def.d * 0.5), Vector3(0.04, 0.025, def.d), mat)


static func arrow(parent: Node3D, cell: Vector2i, dir: int, mat: Material) -> Node3D:
	var root := Node3D.new()
	parent.add_child(root)
	root.position = Vector3(cell.x + 0.5, 0.15, cell.y + 0.5)
	root.rotation.y = -dir * PI / 2
	_overlay_box(root, Vector3(-0.08, 0, 0), Vector3(0.48, 0.035, 0.065), mat)
	for sign_value in [-1, 1]:
		var branch := _overlay_box(root, Vector3(0.16, 0, sign_value * 0.07), Vector3(0.22, 0.035, 0.065), mat)
		branch.rotation.y = sign_value * PI / 4
	return root


func clear_node(node: Node) -> void:
	for child in node.get_children():
		node.remove_child(child)
		child.queue_free()


func invalidate() -> void:
	focus_highlight.clear()
	for v in models.values():
		remove_child(v.root)
		v.root.queue_free()
	models.clear()
	last_revision = -1
	visual_revision = -1
	visual_time = -1.0
	ghost_key = ""
	selection_key = ""
	port_key = ""
	build_model_type = ""
	clear_node(build_model)


func _build(e: Dictionary, mask: int, inlet_conflict: bool) -> Dictionary:
	var root := Node3D.new()
	add_child(root)
	var def: Dictionary = Model.CATALOG[e.type]
	root.position = Vector3(e.x + def.w * 0.5, 0, e.z + def.d * 0.5)
	var result := {"root": root, "mask": mask, "dir": e.dir, "level": e.get("level", 0), "inlet_conflict": inlet_conflict}
	if e.type == "belt":
		var belt: Node3D = assets["belt-%d" % mask].instantiate()
		root.add_child(belt)
		result.focus_parts = belt.find_children("*", "MeshInstance3D", true, false)
		belt.rotation.y = -e.dir * PI / 2
		var cargo: Node3D = assets.cargo.instantiate()
		root.add_child(cargo)
		result.cargo = cargo
		result.cargo_mesh = cargo.find_children("*", "MeshInstance3D", true, false)[0]
		if inlet_conflict:
			for angle in [-45.0, 45.0]:
				var mark := _overlay_box(root, Vector3(0, 0.48, 0), Vector3(0.31, 0.02, 0.06), status_materials.blocked)
				mark.rotation_degrees.y = angle
	else:
		var asset: Node3D = assets[e.type].instantiate()
		root.add_child(asset)
		if e.type == Integrated.CORE:
			var tiers := asset.find_child("TierModules", true, false)
			for tier in tiers.get_children():
				tier.visible = tier.name == Progression.TIER_LABELS[e.level]
			result.output_icons = {}
			for port in Integrated.ports(Vector2i.ZERO, "output"):
				var icon := Sprite3D.new()
				icon.billboard = BaseMaterial3D.BILLBOARD_ENABLED
				icon.pixel_size = 0.012
				icon.position = Integrated.anchor(port) + Vector3(port.dx * 0.20, 0.55, port.dz * 0.20)
				icon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				root.add_child(icon)
				result.output_icons[port.id] = icon
		result.focus_parts = asset.find_children("*", "MeshInstance3D", true, false)
		var is_attachment: bool = e.type in ROUTING_ATTACHMENTS
		if is_attachment:
			asset.rotation.y = -e.dir * PI / 2
			var cargo: Node3D = assets.cargo.instantiate()
			root.add_child(cargo)
			result.cargo = cargo
			result.cargo_mesh = cargo.find_children("*", "MeshInstance3D", true, false)[0]
		if e.type != Integrated.CORE:
			var lamp_height: float = 0.62 if is_attachment else {"crusher": 1.8, "refinery": 2.6, "assembler": 2.2, "reactor": 3.4, Integrated.Storage.TYPE: 0.76}.get(e.type, 2.1)
			result.lamp = Parts.mesh(root, status_mesh, Vector3(-def.w * 0.5 + 0.22, lamp_height, def.d * 0.5 - 0.2), status_materials.waiting)
			if world_model.has_method("power_state") and PowerStatus.supports(e):
				result.power_icon = PowerStatus.marker(root, Vector3(def.w * 0.5 - 0.2, result.lamp.position.y + 0.35, -def.d * 0.5 + 0.2))
				result.power_kind = ""
			result.lamp.scale = Vector3.ONE * 0.21
			if is_attachment:
				result.lamp.scale *= 0.55
			result.lamp_mat = status_materials.waiting
			_overlay_box(root, Vector3(0, 0.035, def.d * 0.5 + 0.15), Vector3(def.w * 0.8, 0.04, 0.12), dark_mat)
			result.bar = _overlay_box(root, Vector3(0, 0.064, def.d * 0.5 + 0.15), Vector3(def.w * 0.8, 0.025, 0.12), cyan_mat)
	result.hit_parts = root.find_children("*", "MeshInstance3D", true, false)
	for part in result.hit_parts:
		var mesh_id: int = part.mesh.get_instance_id()
		if not mesh_faces.has(mesh_id):
			mesh_faces[mesh_id] = part.mesh.get_faces()
	return result


func _rebuild(model: RefCounted) -> void:
	for id in models.keys():
		if model.by_id(id).is_empty():
			remove_child(models[id].root)
			models[id].root.queue_free()
			models.erase(id)
	for e in model.entities:
		var mask := 0
		var inlet_conflict := Model.BeltLogistics.belt_input_conflict(model, e)
		if e.type == "belt":
			for side in model.belt_inputs(e):
				mask |= 1 << ((side - e.dir + 4) % 4)
			if mask == 0:
				mask = 4
		if models.has(e.id) and (models[e.id].mask != mask or models[e.id].dir != e.dir or models[e.id].level != e.get("level", 0) or models[e.id].inlet_conflict != inlet_conflict):
			remove_child(models[e.id].root)
			models[e.id].root.queue_free()
			models.erase(e.id)
		if not models.has(e.id):
			models[e.id] = _build(e, mask, inlet_conflict)
	var used_meshes := {}
	for v in models.values():
		for part in v.hit_parts:
			used_meshes[part.mesh.get_instance_id()] = true
	for mesh_id in mesh_faces.keys():
		if not used_meshes.has(mesh_id):
			mesh_faces.erase(mesh_id)
	last_revision = model.revision


func follow_actor(actor: Dictionary) -> void:
	var follow: Vector3 = inspection_target if inspection_target != null else Vector3(actor.x, 0.25, actor.z - (0.0 if integrated_camera else 4.0))
	if target.distance_squared_to(follow) > 0.0001:
		target = follow
		sync_camera()


func draw(model: RefCounted, actor: Dictionary, ui: Dictionary) -> void:
	if world_model != model:
		invalidate()
	world_model = model
	follow_actor(actor)
	if last_revision != model.revision:
		_rebuild(model)
	engineer.position = Vector3(actor.x, 0, actor.z)
	engineer.rotation.y = actor.angle
	var gait: float = sin(actor.walk * 7) * 0.48 if actor.moving else 0.0
	for i in limbs.size():
		limbs[i].rotation.x = gait * (1 if i < 2 else -1) * (1 if i % 2 == 0 else -1)
	body.position.y = absf(sin(actor.walk * 7)) * 0.035 if actor.moving else 0
	grid.visible = ui.build
	_sync_wiring(model, ui)
	power_range.sync(model, actor, ui, device_affordances)
	_sync_device_affordances(model, ui)
	if model.has_method("power_state") and terrain_key != str(model.discovery):
		_build_mineral_barriers()
	if is_instance_valid(sample_icon):
		sample_icon.scale = Vector3.ONE / zoom
	var valid: bool = not ui.tool.is_empty() and model.placement(ui.tool, ui.cell, actor).ok
	var hover_belt: bool = ui.tool == "belt" and model.entity_at(ui.cell).get("type", "") == "belt"
	var stroke_target = ui.get("stroke_target")
	var stroke_valid: bool = ui.get("stroke_valid", true)
	var next_ghost := str([ui.tool, ui.cell, ui.dir, valid, hover_belt, ui.stroke, stroke_target, stroke_valid])
	if next_ghost != ghost_key:
		clear_node(ghost)
		ghost_key = next_ghost
		if not ui.stroke.is_empty():
			var dirs := Model.path_directions(ui.stroke, ui.dir, stroke_target)
			var mat := valid_mat if stroke_valid else invalid_mat
			for i in ui.stroke.size():
				footprint(ghost, ui.stroke[i], Model.CATALOG.belt, mat)
				var marker := arrow(ghost, ui.stroke[i], dirs[i], mat)
				if i == 0 and ui.get("stroke_reuse", false):
					marker.position.y = 0.70
		elif not ui.tool.is_empty() and not hover_belt:
			var def: Dictionary = Model.CATALOG[ui.tool]
			var mat := valid_mat if valid else invalid_mat
			footprint(ghost, ui.cell, def, mat)
			_overlay_box(ghost, Vector3(ui.cell.x + def.w * 0.5, 0.065, ui.cell.y + def.d * 0.5), Vector3(def.w, 0.035, def.d), mat)
			if ui.tool == "belt":
				arrow(ghost, ui.cell, ui.dir, mat)
	var selected_id: int = ui.get("focus_device", -1) if ui.get("focus_device", -1) != -1 else ui.selected
	var focus_id: int = ui.get("panel_device", -1) if ui.get("blocked", false) else ui.get("focus_device", -1)
	focus_highlight.sync(models.get(focus_id, {}), logical_pixel_scale)
	var next_selection := str([selected_id, model.revision])
	if next_selection != selection_key:
		clear_node(selection)
		selection_key = next_selection
		var e: Dictionary = model.by_id(selected_id)
		if not e.is_empty():
			footprint(selection, Vector2i(e.x, e.z), Model.CATALOG[e.type], select_mat)
	# 生产视觉只在固定步或建造 / 投入命令改变状态后更新；人物、相机与预览仍逐帧处理。
	if visual_revision == model.revision and visual_time == model.time:
		return
	visual_revision = model.revision
	visual_time = model.time
	_sync_production(model)


func _sync_device_affordances(model: RefCounted, ui: Dictionary) -> void:
	# Both formal 3D worlds share device geometry and logistics ports, independent of power rules.
	var enabled := device_affordances
	port_hints.visible = enabled
	build_model.visible = enabled and not ui.tool.is_empty() and ui.tool != "belt"
	if not enabled:
		return
	if build_model.visible:
		if build_model_type != ui.tool:
			clear_node(build_model)
			build_model_type = ui.tool
			var asset: Node3D = assets[ui.tool].instantiate()
			build_model.add_child(asset)
			for mesh in asset.find_children("*", "MeshInstance3D", true, false):
				mesh.transparency = 0.45
				mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var shape: Dictionary = Model.CATALOG[ui.tool]
		build_model.rotation.y = -ui.dir * PI / 2 if ui.tool in ROUTING_ATTACHMENTS else 0.0
		build_model.position = Vector3(ui.cell.x + shape.w * 0.5, 0.06, ui.cell.y + shape.d * 0.5)
	var key := str([model.revision, ui.tool, ui.cell, ui.dir, ui.selected])
	if key == port_key:
		return
	port_key = key
	clear_node(port_hints)
	for e in model.entities:
		if e.type in ROUTING_ATTACHMENTS and ui.tool != "belt":
			continue
		var shape: Dictionary = Model.CATALOG[e.type]
		var center := Vector2(e.x + shape.w * 0.5, e.z + shape.d * 0.5)
		if e.id == ui.selected or (not ui.tool.is_empty() and center.distance_to(Vector2(ui.cell)) <= 9):
			_port_hint(model, e, not ui.tool.is_empty())
	if not ui.tool.is_empty():
		_port_hint(model, {"type": ui.tool, "x": ui.cell.x, "z": ui.cell.y, "dir": ui.dir}, true)


func _port_hint(model: RefCounted, e: Dictionary, show_dock: bool) -> void:
	if e.type == "belt":
		return
	for role in ["input", "output"]:
		var ports: Array = []
		if Model.DiscoveryRules.routing_world(model.supply_id):
			ports = model.Logistics.ports(model, e, role)
		else:
			var p := Model.port(e, role)
			if not p.is_empty(): ports.append(p)
		for port in ports:
			var cell := Vector2i(port.x + port.dx, port.z + port.dz)
			var hint := Node3D.new()
			hint.set_meta("cell", cell)
			hint.set_meta("role", role)
			hint.set_meta("entity_id", e.get("id", -1))
			if role == "input" and show_dock and e.has("id"):
				hint.set_meta("inlet", Vector2i(port.x, port.z))
			port_hints.add_child(hint)
			var mat := input_hint_mat if role == "input" else output_hint_mat
			var outward := Vector2i(port.dx, port.dz)
			var direction: int = Model.DIRS.find(-outward if role == "input" else outward)
			var marker := arrow(hint, cell, direction, mat)
			if show_dock:
				hint.position.y = 0.55 if not model.entity_at(cell).is_empty() else 0.02
				footprint(hint, cell, {"w": 1, "d": 1}, mat)
			else:
				marker.scale = Vector3(0.7, 1, 0.7)
				marker.position.x -= port.dx * 0.27
				marker.position.z -= port.dz * 0.27
				marker.position.y = 0.6


func _sync_production(model: RefCounted) -> void:
	var power_state: Dictionary = model.power_state() if model.has_method("power_state") else {}
	for e in model.entities:
		var v: Dictionary = models[e.id]
		if e.type == Integrated.CORE:
			for id in v.output_icons:
				var config: Dictionary = e.outputs[id]
				var icon: Sprite3D = v.output_icons[id]
				icon.texture = Slots.TEXTURES.get(config.item)
				icon.visible = not config.item.is_empty()
				icon.modulate.a = 1.0 if config.enabled else 0.45
			continue
		if v.has("power_icon"):
			var power_kind := PowerStatus.kind(model, e, power_state)
			if power_kind != v.power_kind:
				v.power_icon.texture = PowerStatus.texture(power_kind)
				v.power_icon.set_meta("power_kind", power_kind)
				v.power_kind = power_kind
		var def: Dictionary = Model.CATALOG[e.type]
		if e.type == "belt":
			v.cargo.visible = not e.cargo.is_empty()
			if v.cargo.visible:
				v.cargo_mesh.material_override = cargo_materials[e.cargo]
				var p := travel_position(e.entry, e.dir, e.progress)
				v.cargo.position = Vector3(p.x, 0.53, p.y)
				v.cargo.rotation.y = model.time * 0.4
				v.cargo.scale = Vector3.ONE * (0.9 if e.cargo == "catalyst" else 1.0)
		else:
			if e.type in ROUTING_ATTACHMENTS:
				v.cargo.visible = not e.cargo.is_empty() and e.progress < 0.28
				if v.cargo.visible:
					var p: Vector2 = Vector2(e.entry) * (0.5 - e.progress)
					v.cargo.position = Vector3(p.x, 0.28, p.y)
					v.cargo.scale = Vector3.ONE * 0.45
					v.cargo_mesh.material_override = cargo_materials[e.cargo]
			var f: Dictionary = model.feedback(e)
			v.lamp_mat = status_materials[f.kind]
			v.lamp.material_override = v.lamp_mat
			var progress := 0.0
			if model.has_method("power_state"):
				match e.type:
					"reactor", "crusher", "refinery", "assembler": progress = e.progress / model.recipes[e.recipe_id].seconds if e.processing else (1.0 if not e.output.is_empty() else 0.0)
					"splitter", "merger", "admission_gate", Integrated.Timed.TYPE: progress = e.progress
					"collector": progress = model.Items.count(e.buffer) / 50.0
					"storage": progress = model.Items.count(e.items) / 200.0
					Integrated.Storage.TYPE: progress = e.stored_j / float(Integrated.Storage.CAPACITY_J)
			else:
				match e.type:
					"reactor": progress = e.progress / 10.0 if e.processing else (1.0 if e.output > 0 else 0.0)
					"collector": progress = e.buffer / 50.0
					"storage": progress = (e.crystal + e.catalyst) / 200.0
			v.bar.scale.x = maxf(0.001, progress)
			v.bar.position.x = -(1 - progress) * def.w * 0.4


func _build_mineral_barriers() -> void:
	clear_node(barriers)
	terrain_key = str(world_model.discovery)
	# Imported ore clusters follow the same permanent passage facts as collision.
	for start_x in ([4, 20] if world_model.map_id in [Model.DiscoveryRules.MAP_ID, Model.DiscoveryRules.Expansion.MAP_ID, Integrated.MAP_ID, Frontier.MAP_ID] else []):
		for z in range(-32, 32, 2):
			if z in [-2, 0] and world_model.discovery.passages["outer" if start_x == 4 else "inner"]:
				continue
			for x in [start_x, start_x + 2]:
				var shell: Node3D = assets.ore.instantiate()
				barriers.add_child(shell)
				shell.position = Vector3(x + 8, 0, z + 1)

	if world_model.map_id == Frontier.MAP_ID and world_model.discovery.passages.outer:
		for x in range(Frontier.POCKET.position.x, Frontier.POCKET.end.x):
			for z in range(Frontier.POCKET.position.y, Frontier.POCKET.end.y):
				if Model.DiscoveryRules.open_cell(Vector2i(x, z), world_model.discovery.passages, Frontier.MAP_ID):
					continue
				var shell: Node3D = assets.ore.instantiate()
				barriers.add_child(shell)
				shell.scale = Vector3.ONE * 0.5
				shell.position = Vector3(x + 4, 0, z + 0.5)
		if world_model.discovery.passages[Frontier.PASSAGE]:
			var coal: Node3D = assets["carbon-ore"].instantiate()
			barriers.add_child(coal)
			coal.position = Vector3(Frontier.ORE.x + 1, 0, Frontier.ORE.y + 1)
			coal.scale.y = 1.35

	if not world_model.discovery.sample_taken:
		sample = assets.ore.instantiate()
		barriers.add_child(sample)
		sample.scale = Vector3.ONE * 0.3
		sample.position = Vector3(2.5 + 7 * 0.3, 0.04, 2.5)
		sample_icon = Sprite3D.new()
		sample_icon.texture = preload("res://assets/icons/factory_crust_sample.svg")
		sample_icon.pixel_size = 0.014
		sample_icon.position = Vector3(Model.DiscoveryRules.SAMPLE.x, 0.85, Model.DiscoveryRules.SAMPLE.y)
		sample_icon.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		sample_icon.shaded = false
		sample_icon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		barriers.add_child(sample_icon)


func _wire(a: Vector2, b: Vector2, material: Material) -> void:
	var from := Vector3(a.x, 0.18, a.y)
	var to := Vector3(b.x, 0.18, b.y)
	var mesh := _overlay_box(wiring, (from + to) / 2, Vector3(0.055, 0.025, from.distance_to(to)), material)
	mesh.look_at(to, Vector3.UP)


func _sync_wiring(model: RefCounted, ui: Dictionary) -> void:
	if not model.has_method("power_state"):
		return
	var key := str([model.revision, ui.get("show_power_links", true), ui.get("power_from", 0), ui.get("power_hover", 0), ui.selected])
	if key == wiring_key:
		return
	wiring_key = key
	clear_node(wiring)
	if not ui.get("show_power_links", true) and ui.get("power_from", 0) == 0:
		return
	var pairs: Array = model.power_links.duplicate(true)
	for e in model.entities:
		if e.get("power_node_id", 0) != 0:
			pairs.append([e.power_node_id, e.id])
	if ui.get("show_power_links", true):
		for pair in pairs:
			_wire(model.Grid.center(model.by_id(pair[0])), model.Grid.center(model.by_id(pair[1])), select_mat if ui.selected in pair else quiet_wire_mat)
	if ui.get("power_from", 0) != 0 and ui.get("power_hover", 0) != 0 and ui.power_from != ui.power_hover:
		var a: Dictionary = model.by_id(ui.power_from)
		var b: Dictionary = model.by_id(ui.power_hover)
		if not a.is_empty() and not b.is_empty():
			var valid: Dictionary = model.Grid.connection(model, a.id, b.id)
			_wire(model.Grid.center(a), model.Grid.center(b), valid_mat if valid.ok else invalid_mat)
