extends Node3D

const Integrated := preload("res://data/factory/integrated_rules.gd")

const Journey := preload("res://scripts/world/factory_journey.gd")
const StartJourney := preload("res://scripts/world/core_start_journey.gd")
const StartPlacement := preload("res://scripts/world/core_start_placement.gd")
const StartInventory := preload("res://scripts/world/core_start_inventory.gd")
const Inventory := preload("res://scripts/world/factory_inventory.gd")
const Stage := Journey.Stage
const Placement := preload("res://scripts/world/factory_placement.gd")
const Sightlines := preload("res://scripts/world/factory_sightlines.gd")
const Graybox := preload("res://scripts/world/factory_graybox.gd")
const Line := preload("res://scripts/core/first_run_model.gd")
const OpsModel := preload("res://scripts/core/operations_model.gd")
const OpsDashboard := preload("res://scripts/world/ops_dashboard.gd")
const OpsController := preload("res://scripts/world/ops_controller.gd")
const ChemStep := Line.Catalyst.Step
const Phase := Line.Passage.Step

const PLAYER_SPEED := 4.0
const INTERACT_RANGE := 2.0
const MAP_MIN := -31.0
const MAP_MAX := 31.0

var model: RefCounted
var store: RefCounted

var player: Node3D
var camera: Camera3D
var devices_root: Node3D
var marker: MeshInstance3D
var hud: Control
var target_label: Label
var inventory_label: Label
var inventory: Inventory
var hint := Label.new()
var power_label: Label
var prompt_label: Label
var toast_label: Label
var completion_panel: PanelContainer
var completion_label: Label

var camera_distance := 21.0
var _build_pan := Vector3.ZERO
var device_nodes := {}
var inventory_labels := {}
var last_revision := -1
var journey: Journey
var placement: Placement
var ops: OpsController
var ops_dashboard: OpsDashboard
var cargo_lights: Array[Dictionary] = []
var sightlines := Sightlines.new()
var graybox := Graybox.new(sightlines)
var cargo_materials := {}
var save_button: Button
var toast_timer := 0.0
var _until_in_range := false
var elapsed := 0.0
var font: SystemFont


func _ready() -> void:
	font = SystemFont.new()
	font.font_names = PackedStringArray(["PingFang SC", "Microsoft YaHei", "Noto Sans CJK SC", "Source Han Sans SC", "sans-serif"])
	if model == null or store == null:
		push_error("灰盒世界需要由 Boot 提供模型与存档。")
		set_process(false)
		set_process_unhandled_input(false)
		return
	var colors := {"iron_ore": Color("d68a50"), "metal_plate": Color("a8deff"),
		"porous_carrier": Color("c099ef"), "construction_pack": Color("65f6b4"),
		"crystal": Color("31e4ef"), "catalyst": Color("ff9cc4")}
	for item in colors:
		cargo_materials[item] = _visible_material(colors[item])
	_build_environment()
	_build_ground()
	_build_player()
	_build_camera()
	devices_root = Node3D.new()
	devices_root.name = "Devices"
	add_child(devices_root)
	_build_marker()
	_build_hud()
	_bind_production()
	player.position = Vector3(float(model.actor.x), 0.0, float(model.actor.z))
	_update_camera(0.0, true)
	_update_hud(0.0)
	if not store.last_warning.is_empty():
		_toast(store.last_warning)


func _bind_production() -> void:
	journey = StartJourney.new(model) if model is StartJourney.Opening else Journey.new(model)
	if journey.expanded:
		placement = StartPlacement.new(model, font, sightlines) if journey is StartJourney else Placement.new(model, font, sightlines)
		add_child(placement)
	if journey is StartJourney:
		var opening_panel := StartInventory.new(journey, font)
		opening_panel.handoff_requested.connect(_handoff)
		inventory = opening_panel
		hint.text = "WASD 移动 · 滚轮缩放 · I 背包与合成 · F 交互 · B 建造 · F5 保存"
	elif model is Line and (model.supply_id == Line.SUPPLY or model.has_catalyst_line()):
		inventory = Inventory.new(journey, font)
		hint.text = "黄进青出 · 按住 Alt 查看物流 · WASD 移动 · 滚轮缩放 · I 背包 · F 交互 · B 建造 · F5 保存"
	elif model is OpsModel:
		ops = OpsController.new(model, font)
		add_child(ops)
		ops_dashboard = OpsDashboard.new(model, font)
		hud.add_child(ops_dashboard)
		hint.text = ops.hint_text()
	if inventory != null:
		inventory.transferred.connect(_update_quest)
		hud.add_child(inventory)
	last_revision = model.revision
	_rebuild_devices()


func _handoff_ops() -> void:
	var result: Dictionary = store.prepare_ops_handoff(model)
	if not result.ok:
		_toast(result.reason)
		return
	if _inventory_open():
		inventory.close()
	if inventory != null:
		inventory.queue_free()
		inventory = null
	if placement != null:
		placement.cancel()
		placement.queue_free()
		placement = null
	completion_panel.visible = false
	model = result.model
	_bind_production()
	_toast("已进入 M2 持续经营模式（按 O 打开经营看板，按 F5 保存新主档）。")


func _handoff() -> void:
	if not inventory is StartInventory or not inventory.visible:
		return
	var result: Dictionary = store.prepare_handoff(model)
	if not result.ok:
		inventory.show_handoff_error(result.reason)
		return
	# Close the old page before replacing its bindings. A second Enter must
	# not take plates, and cargo lights must follow the adopted entities.
	inventory.close()
	inventory.queue_free()
	placement.cancel()
	placement.queue_free()
	model = result.model
	_bind_production()
	_toast("核心西口已开启，载体正送往组装机。按 F5 保存进度。")


func _process(delta: float) -> void:
	elapsed += delta
	if model == null:
		return
	if not completion_panel.visible and not _inventory_open():
		_handle_movement(delta)
	model.advance(minf(delta, 0.1))
	if ops != null:
		ops.tick(delta)
	_update_quest()
	var preview := PackedVector3Array()
	if placement != null and placement.active:
		if (placement.chemistry != null or placement is StartPlacement or placement.routing) and not journey.in_range():
			var routing := placement.routing
			placement.cancel()
			_toast("已离开带尾，取消接带。" if routing else "已离开操作范围，取消预览。")
		else:
			placement.refresh()
			preview = placement.focus_points()
	if model.revision != last_revision:
		last_revision = model.revision
		_rebuild_devices()
	_update_cargo()
	graybox.update_delivery(delta)
	_update_camera(delta, false)
	if placement != null and placement.routing:
		placement.route.sync_pointer(camera)
	sightlines.update(camera, player.global_position, preview)
	_update_marker()
	_update_hud(delta)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		sightlines.clear()
		if _inventory_open():
			inventory.cancel_drag()
		if placement != null:
			placement.cancel()
		if ops != null:
			ops.cancel()


func _unhandled_input(event: InputEvent) -> void:
	if _inventory_open():
		if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_F5:
			_save()
		return
	if event is InputEventKey and event.physical_keycode == KEY_ALT:
		if not event.echo:
			sightlines.inspecting = event.pressed and not completion_panel.visible
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_F5:
			_save()
			return
		if completion_panel.visible:
			if event.physical_keycode == KEY_ESCAPE:
				completion_panel.visible = false
			return
		if ops != null and _handle_ops_key(event.physical_keycode):
			return
		if placement != null and placement.active:
			match event.physical_keycode:
				KEY_ESCAPE, KEY_B:
					placement.cancel()
				KEY_LEFT: placement.adjust(Vector2i.LEFT)
				KEY_RIGHT: placement.adjust(Vector2i.RIGHT)
				KEY_UP: placement.adjust(Vector2i.UP)
				KEY_DOWN: placement.adjust(Vector2i.DOWN)
				KEY_ENTER, KEY_KP_ENTER: _confirm_build()
				KEY_F:
					if not placement is StartPlacement and not placement.routing and placement.chemistry == null:
						_confirm_build()
			return
		match event.physical_keycode:
			KEY_I:
				if inventory != null:
					_open_inventory(0)
			KEY_F: _interact()
			KEY_M:
				if ops == null and OpsModel.handoff_offer(model).ok:
					_handoff_ops()
			KEY_UP, KEY_DOWN:
				if journey.expanded and journey.chemistry.step == ChemStep.COLLECTOR:
					journey.chemistry.select_mine(event.physical_keycode == KEY_UP)
					toast_label.visible = false
			KEY_B:
				if journey is StartJourney:
					if journey.can_build():
						toast_label.hide()
						placement.begin(journey.stage == Stage.RETURN)
					else:
						_toast(journey.objective())
				elif journey.expanded and journey.chemistry.can_preview():
					_begin_chemistry()
				elif journey.stage == Stage.BUILD or (journey.stage == Stage.RETURN and journey.in_range()):
					toast_label.visible = false
					placement.begin(journey.stage == Stage.RETURN)
				elif journey.stage == Stage.RETURN:
					_toast("靠近标记处的传送带末端再按 B。")
				else:
					_toast(journey.objective())
	elif event is InputEventMouseMotion and ops != null and ops.active:
		ops.point_at(camera, event.position)
	elif event is InputEventMouseMotion and placement != null and placement.active:
		placement.point_at(camera, event.position)
	elif event is InputEventMouseButton and event.pressed and not completion_panel.visible:
		if _grid_overview() and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			return
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			camera_distance = clampf(camera_distance - 1.0, 16.0, 28.0)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			camera_distance = clampf(camera_distance + 1.0, 16.0, 28.0)
		elif ops != null and ops.active:
			if event.button_index == MOUSE_BUTTON_RIGHT:
				ops.cancel()
			elif event.button_index == MOUSE_BUTTON_LEFT:
				ops.point_at(camera, event.position)
				var placed := ops.commit_build()
				if not placed.ok:
					_toast(placed.reason)
		elif placement != null and placement.active:
			if event.button_index == MOUSE_BUTTON_RIGHT:
				placement.cancel()
			elif event.button_index == MOUSE_BUTTON_LEFT:
				if placement.point_at(camera, event.position):
					_confirm_build()
				elif placement is StartPlacement:
					_toast(placement.click_hint())
				elif not placement.claiming():
					_toast("请点击预览区域，或按 Enter 确认。")


func _begin_chemistry() -> void:
	if not journey.in_range():
		_toast("请先靠近金色标记。", true)
		return
	if journey.chemistry.confirmation():
		var status := journey.chemistry.confirmation_status()
		if not status.ok:
			_toast(status.reason)
			return
	toast_label.visible = false
	placement.begin_chemistry(journey.chemistry)


func _confirm_build() -> void:
	var result := placement.commit()
	if not result.ok:
		# The live placement hint already shows the current rejection reason.
		placement.refresh()
		return
	placement.cancel()
	_update_quest()


func _build_environment() -> void:
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.03, 0.04, 0.05)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.55, 0.6, 0.7)
	environment.ambient_light_energy = 0.65
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var world_environment := WorldEnvironment.new()
	world_environment.environment = environment
	add_child(world_environment)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -35, 0)
	sun.light_energy = 1.35
	sun.shadow_enabled = true
	add_child(sun)


func _build_ground() -> void:
	var mesh := PlaneMesh.new()
	# The v6 grid overview looks beyond the normal follow camera. Only
	# extend the background, leaving map and construction bounds unchanged.
	mesh.size = Vector2(192, 128) if model is StartJourney.Opening else Vector2(128, 128)
	var material := ShaderMaterial.new()
	material.shader = preload("res://assets/shaders/graybox_grid.gdshader")
	var ground := MeshInstance3D.new()
	ground.mesh = mesh
	ground.material_override = material
	add_child(ground)


func _build_player() -> void:
	player = Node3D.new()
	player.name = "Player"
	var body := MeshInstance3D.new()
	var mesh := CapsuleMesh.new()
	mesh.radius = 0.36
	mesh.height = 1.5
	body.mesh = mesh
	body.position = Vector3(0, 0.75, 0)
	body.material_override = _visible_material(Color(0.75, 0.82, 0.9))
	Sightlines.bind_actor(body.material_override)
	player.add_child(body)
	add_child(player)


func _build_camera() -> void:
	camera = Camera3D.new()
	camera.fov = 35.0
	camera.current = true
	add_child(camera)


func _build_marker() -> void:
	marker = MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.28
	mesh.height = 0.65
	mesh.bottom_radius = 0.0
	marker.mesh = mesh
	marker.material_override = _material(Color(1.0, 0.72, 0.2, 0.68), true)
	marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(marker)


func _rebuild_devices() -> void:
	for child in devices_root.get_children():
		child.queue_free()
	device_nodes.clear()
	inventory_labels.clear()
	cargo_lights.clear()
	sightlines.begin_layout()
	var passage: bool = model.supply_id == Line.PASSAGE_SUPPLY
	if passage:
		graybox.update_passage(self, model.discovery.passages.outer, model.extracted_by_item.rich_crystal > 0)
	for entity in model.entities:
		var node := Node3D.new()
		node.name = "%s_%d" % [entity.type, entity.id]
		var shape: Dictionary = model.CATALOG[entity.type]
		var width: int = int(shape.w)
		var depth: int = int(shape.d)
		var height := _type_height(entity.type)
		node.position = Vector3(entity.x, 0.0, entity.z)
		var catalyst_store := _is_catalyst_store(entity)
		var manual := _is_solvent_reactor(entity)
		if catalyst_store:
			graybox.build_catalyst_store(node, _type_color(entity.type))
		elif manual:
			graybox.build_solvent_reactor(node, entity)
		else:
			graybox.build(node, entity, Vector3(width, height, depth), _type_color(entity.type))
		if not manual:
			graybox.build_ports(node, model, entity)
		if entity.has("cargo") or (journey is StartJourney and entity.type == "collector"):
			var light := MeshInstance3D.new()
			var cargo_mesh := BoxMesh.new()
			cargo_mesh.size = Vector3(0.42, 0.18, 0.42)
			light.mesh = cargo_mesh
			light.visible = false
			if entity.type == "collector":
				node.get_node("output_0").add_child(light)
				light.position = Vector3(0, 0.20, -0.20)
			else:
				node.add_child(light)
			cargo_lights.append({"light": light, "entity": entity})
		if entity.type == "belt":
			sightlines.add_belt(node, model.DIRS[entity.dir])
		var label_text := _device_label(entity)
		if not label_text.is_empty():
			var label := Label3D.new()
			label.text = label_text
			label.font = font
			label.font_size = 44
			label.outline_size = 10
			label.modulate = Color(0.9, 0.95, 1.0)
			if entity.type in [Integrated.CORE, "assembler"]:
				inventory_labels[entity.id] = label
			label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			label.no_depth_test = true
			label.position = _label_anchor(entity.type, shape)
			if catalyst_store:
				label.position = Vector3(1.30, 1.05, 1.73)
			elif manual:
				label.position = Vector3(1.5, 1.03, 2.65)
			node.add_child(label)
		devices_root.add_child(node)
		device_nodes[entity.id] = node
	if journey is StartJourney:
		journey.build_sites(devices_root, font)
	for cell in model.ore_sites():
		if passage and cell.x >= Line.Passage.GATE.x:
			continue
		if model.entity_at(cell).is_empty():
			_deposit(Vector2(cell) + Vector2(0.5, 0.5), Color(0.2, 0.85, 0.9))
	if journey.expanded and journey.chemistry.step == ChemStep.SAMPLE:
		_deposit(Line.DiscoveryRules.SAMPLE, Color("ffc768"))


func _deposit(point: Vector2, color: Color) -> void:
	var ore := MeshInstance3D.new()
	var ore_mesh := BoxMesh.new()
	ore_mesh.size = Vector3(0.45, 0.5, 0.45)
	ore.mesh = ore_mesh
	ore.material_override = _material(color)
	ore.position = Vector3(point.x, 0.25, point.y)
	ore.rotation_degrees.y = 45
	devices_root.add_child(ore)


func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	hud = Control.new()
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(hud)

	target_label = Label.new()
	_style_label(target_label, 24)
	target_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	target_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var target_panel := _panel()
	target_panel.add_child(target_label)
	target_panel.anchor_left = 0.5
	target_panel.anchor_right = 0.5
	target_panel.offset_left = -380
	target_panel.offset_right = 380
	target_panel.offset_top = 20
	target_panel.offset_bottom = 122
	hud.add_child(target_panel)

	inventory_label = Label.new()
	_style_label(inventory_label, 20)
	inventory_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var inventory_panel := _panel()
	inventory_panel.add_child(inventory_label)
	inventory_panel.offset_left = 24
	inventory_panel.offset_top = 24
	inventory_panel.offset_right = 300
	inventory_panel.offset_bottom = 265
	hud.add_child(inventory_panel)

	power_label = Label.new()
	_style_label(power_label, 20)
	power_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var power_panel := _panel()
	power_panel.add_child(power_label)
	power_panel.anchor_left = 1.0
	power_panel.anchor_right = 1.0
	power_panel.offset_left = -320
	power_panel.offset_right = -24
	power_panel.offset_top = 24
	power_panel.offset_bottom = 222
	hud.add_child(power_panel)

	prompt_label = Label.new()
	_style_label(prompt_label, 22)
	prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt_label.anchor_left = 0.5
	prompt_label.anchor_right = 0.5
	prompt_label.anchor_top = 1.0
	prompt_label.anchor_bottom = 1.0
	prompt_label.offset_left = -420
	prompt_label.offset_right = 420
	prompt_label.offset_top = -78
	prompt_label.offset_bottom = -34
	hud.add_child(prompt_label)

	toast_label = Label.new()
	_style_label(toast_label, 20)
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_label.visible = false
	toast_label.anchor_left = 0.5
	toast_label.anchor_right = 0.5
	toast_label.anchor_top = 1.0
	toast_label.anchor_bottom = 1.0
	toast_label.offset_left = -420
	toast_label.offset_right = 420
	toast_label.offset_top = -126
	toast_label.offset_bottom = -88
	hud.add_child(toast_label)

	_style_label(hint, 16)
	hint.text = "黄进青出，大箭头已接通 · 按住 Alt 查看物流 · WASD 移动 · 滚轮缩放 · F 交互 · B 建造 · F5 保存"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hint.anchor_left = 1.0
	hint.anchor_right = 1.0
	hint.anchor_top = 1.0
	hint.anchor_bottom = 1.0
	hint.offset_left = -770
	hint.offset_right = -24
	hint.offset_top = -42
	hint.offset_bottom = -14
	hud.add_child(hint)

	completion_panel = _panel()
	completion_panel.visible = false
	completion_panel.anchor_left = 0.5
	completion_panel.anchor_right = 0.5
	completion_panel.anchor_top = 0.5
	completion_panel.anchor_bottom = 0.5
	completion_panel.offset_left = -280
	completion_panel.offset_right = 280
	completion_panel.offset_top = -130
	completion_panel.offset_bottom = 130
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	completion_label = Label.new()
	_style_label(completion_label, 22)
	completion_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	completion_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	completion_label.text = "首程完成"
	box.add_child(completion_label)
	save_button = Button.new()
	save_button.text = "保存并继续"
	save_button.add_theme_font_override("font", font)
	save_button.add_theme_font_size_override("font_size", 20)
	save_button.pressed.connect(func() -> void:
		if _save():
			completion_panel.visible = false
	)
	box.add_child(save_button)
	completion_panel.add_child(box)
	hud.add_child(completion_panel)


func _style_label(label: Label, size: int) -> void:
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", Color(0.88, 0.92, 0.96))
	label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.9))
	label.add_theme_constant_override("outline_size", 4)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _panel() -> PanelContainer:
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.04, 0.05, 0.07, 0.84)
	style.corner_radius_top_left = 8
	style.corner_radius_top_right = 8
	style.corner_radius_bottom_left = 8
	style.corner_radius_bottom_right = 8
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	panel.add_theme_stylebox_override("panel", style)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return panel


func _material(color: Color, transparent := false) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.85
	if transparent:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return material


func _visible_material(color: Color) -> StandardMaterial3D:
	# Preserve contrast on small cargo and the actor beneath cast shadows.
	var material := _material(color)
	material.disable_receive_shadows = true
	return material


func _label_anchor(type: String, shape: Dictionary) -> Vector3:
	var center := Vector3(shape.w * 0.5, _type_height(type), shape.d * 0.5)
	# Keep labels on the near half of each roof. In the fixed C2 projection
	# the far half can overlap a player walking behind the building.
	if type == Integrated.CORE:
		return center + Vector3(0, 0.35, 1.95)
	if type == "assembler":
		return center + Vector3(0, 0.06, 0.8)
	if type == "collector":
		return center + Vector3(-0.26, -0.20, 0.48)
	if type in ["cell_generator", "storage"]:
		return center + Vector3(0.26, -0.20, 0.48)
	if type in ["refinery", "reactor"]:
		return center + Vector3(0, 0.06, 1.1)
	return center + Vector3.UP * 0.9


func _type_height(type: String) -> float:
	match type:
		Integrated.CORE: return 2.8
		"collector": return 1.6
		"refinery": return 2.4
		"reactor": return 2.1
		"assembler": return 1.0
		"storage": return 1.8
		"cell_generator": return 2.0
		"power_source": return 1.4
		"power_junction": return 0.7
		"belt", "splitter", "merger", "admission_gate", Integrated.Timed.TYPE: return Sightlines.BELT_HEIGHT
		_: return 1.0


func _type_color(type: String) -> Color:
	match type:
		Integrated.CORE:
			if journey is StartJourney:
				return Color("327e82") if model.core.repaired else Color("505b69")
			return Color(0.32, 0.42, 0.58)
		"collector": return Color(0.22, 0.55, 0.38)
		"refinery": return Color(0.62, 0.38, 0.18)
		"reactor": return Color("ac4678")
		"assembler": return Color(0.35, 0.3, 0.62)
		"storage": return Color(0.3, 0.32, 0.36)
		"cell_generator": return Color(0.6, 0.3, 0.25)
		"power_source": return Color(0.35, 0.7, 0.45)
		"power_junction": return Color(0.75, 0.62, 0.18)
		"belt": return Color(0.18, 0.2, 0.24)
		_: return Color(0.42, 0.45, 0.5)


func _is_catalyst_store(entity: Dictionary) -> bool:
	return entity.type == "storage" and journey.expanded and model.has_catalyst_line() and Vector2i(entity.x, entity.z) != Line.TERMINAL


func _is_solvent_reactor(entity: Dictionary) -> bool:
	return entity.type == "reactor" and model.supply_id == Line.PASSAGE_SUPPLY and entity.recipe_id != "basic_catalyst"


func _device_label(entity: Dictionary) -> String:
	match entity.type:
		Integrated.CORE:
			if journey is StartJourney:
				return "基地核心 · 已供电" if model.core.repaired else "基地核心 · 密封失效"
			return "基地核心"
		"collector": return "晶矿采集器" if entity.mineral == "crystal" else "铁采集器"
		"refinery": return "北线精炼炉" if entity.x != Line.PRIMARY.x else "精炼炉"
		"reactor": return "制剂机（手动）" if _is_solvent_reactor(entity) else "反应器"
		"assembler": return "组装机"
		"storage": return "催化剂仓" if _is_catalyst_store(entity) else "北线终端仓"
		"cell_generator": return "发电机"
		_: return ""


func _update_cargo() -> void:
	for pair in cargo_lights:
		var e: Dictionary = pair.entity
		var light: MeshInstance3D = pair.light
		if e.type == "collector":
			light.visible = e.buffer.get("iron_ore", 0) > 0
			light.material_override = cargo_materials.iron_ore
			continue
		light.visible = cargo_materials.has(e.cargo)
		if not light.visible:
			continue
		light.material_override = cargo_materials[e.cargo]
		var side: Vector2i = e.entry if e.progress < 0.5 else model.DIRS[e.dir]
		var offset := Vector2(side) * absf(e.progress - 0.5)
		light.position = Vector3(0.5 + offset.x, 0.25, 0.5 + offset.y)


func _update_quest() -> void:
	if ops != null:
		return
	var previous := journey.stage
	var chemistry := journey.chemistry.step if journey.expanded else ChemStep.LOCKED
	var phase := journey.chemistry.passage.phase if journey.expanded else Phase.LOCKED
	journey.refresh()
	if journey.expanded and (chemistry != journey.chemistry.step or phase != journey.chemistry.passage.phase):
		toast_label.visible = false
	if previous == journey.stage:
		return
	toast_label.visible = false
	if placement != null and journey.stage != Stage.BUILD:
		placement.cancel()
	if journey.stage == Stage.DONE:
		if _inventory_open():
			inventory.close()
		sightlines.clear()
		completion_panel.visible = true
		_save()


func _handle_movement(delta: float) -> void:
	var input := Vector2.ZERO
	if Input.is_key_pressed(KEY_W):
		input.y -= 1.0
	if Input.is_key_pressed(KEY_S):
		input.y += 1.0
	if Input.is_key_pressed(KEY_A):
		input.x -= 1.0
	if Input.is_key_pressed(KEY_D):
		input.x += 1.0
	if input.length_squared() > 0.0:
		input = input.normalized()
		var next_x := clampf(player.position.x + input.x * PLAYER_SPEED * delta, MAP_MIN, MAP_MAX)
		var next_z := clampf(player.position.z + input.y * PLAYER_SPEED * delta, MAP_MIN, MAP_MAX)
		if not model.blocked_for_actor(next_x, next_z):
			player.position.x = next_x
			player.position.z = next_z
		elif not model.blocked_for_actor(next_x, player.position.z):
			player.position.x = next_x
		elif not model.blocked_for_actor(player.position.x, next_z):
			player.position.z = next_z
	model.actor.x = player.position.x
	model.actor.z = player.position.z
	model.actor.moving = input.length_squared() > 0.0


func _grid_overview() -> bool:
	return placement is StartPlacement and placement.active and placement.overview


func _update_camera(delta: float, snap: bool) -> void:
	if player == null or camera == null:
		return
	var viewing_devices := _inventory_open() and inventory.device_id != 0
	var distance := maxf(22.0, camera_distance) if viewing_devices else camera_distance
	var overview := _grid_overview()
	var frame: AABB = placement.construction_frame() if placement is StartPlacement else AABB()
	if overview:
		distance = 76.0
	elif frame.has_surface():
		distance = maxf(distance, maxf(frame.size.x * 1.35, frame.size.z * 2.0) + 6.0)
	var horizontal := cos(deg_to_rad(50.0)) * distance
	var vertical := sin(deg_to_rad(50.0)) * distance
	var desired := player.position + Vector3(0.0, vertical, horizontal)
	# Move both ends of the camera arm to keep the whole route in view.
	var pan := Vector3.ZERO
	if overview:
		pan = Vector3(-17, 0, 10) - player.position
	elif frame.has_surface():
		pan = frame.get_center() - player.position
	elif placement != null and placement.routing:
		pan = placement.route.camera_focus() - player.position
	elif journey is StartJourney and not _inventory_open():
		# Fit the core and the two nearby sites above the bottom prompts.
		var separation := Vector2(player.position.x - Integrated.SPAWN.x, player.position.z - 20.5).length()
		pan.z = 2.6 * (1.0 - smoothstep(1.0, 6.5, separation))
	elif _inventory_open():
		# Frame both sets of ports in the open area, even when switching in place.
		if viewing_devices:
			var west := minf(model.core.x if journey is StartJourney else Line.PRESS.x - 1, player.position.x - 1)
			var east := maxf(model.core.x + model.CATALOG[Integrated.CORE].w, player.position.x + 1)
			pan.x = (west + east) * 0.5 - player.position.x
			pan.z = Line.PRESS.y - player.position.z
		var width := inventory.size.x + 32
		pan.x += distance * tan(deg_to_rad(camera.fov * 0.5)) * width / get_viewport().get_visible_rect().size.y
	if snap or delta <= 0.0:
		camera.position = desired
		_build_pan = pan
	else:
		var weight := clampf(delta * 10.0, 0.0, 1.0)
		camera.position = (camera.position - _build_pan).lerp(desired, weight)
		_build_pan = _build_pan.lerp(pan, weight)
	camera.position += _build_pan
	camera.look_at(player.position + Vector3.UP + _build_pan, Vector3.UP)


func _update_marker() -> void:
	if ops != null:
		marker.visible = false
		return
	var goal := journey.target()
	var active_id := inventory.device_id if _inventory_open() else 0
	for id in inventory_labels:
		var label: Label3D = inventory_labels[id]
		label.modulate = Color("8be9d4") if id == active_id else Color(0.9, 0.95, 1.0)
		label.outline_modulate = Color("07504a") if id == active_id else Color.BLACK
		if journey is StartJourney and id == model.core.id and model.core.repaired:
			label.modulate = Color("f0fffc")
			label.outline_modulate = Color("123139")
			label.text = "基地核心" if _grid_overview() else _device_label(model.core)
			label.pixel_size = 0.018 if _grid_overview() else 0.005
		label.font_size = 54 if id == active_id else 44
	if journey.stage == Stage.GATHER and not _inventory_open():
		journey.site_marker(marker, elapsed)
		return
	marker.visible = not _inventory_open() and not completion_panel.visible and not goal.is_empty() and not (placement != null and placement.active)
	if not marker.visible:
		return
	var in_range := journey.in_range()
	var shape: Dictionary = model.CATALOG[goal.type]
	var anchor := _label_anchor(goal.type, shape) + Vector3.UP * 0.9
	marker.scale = Vector3.ONE * (0.8 if goal.type == "assembler" else 1.0)
	if journey.expanded and journey.chemistry.passage.phase in [Phase.BUILD, Phase.FEED, Phase.WORK, Phase.COLLECT] and goal.type == "reactor":
		anchor = Vector3(1.5, 2.18, 1.5)
	elif journey.expanded and (journey.chemistry.step == ChemStep.STORE or journey.chemistry.passage.phase == Phase.PICKUP):
		anchor = Vector3(1, 0.85, 1.54)
	elif journey.expanded and journey.chemistry.step in [ChemStep.SAMPLE, ChemStep.COLLECTOR, ChemStep.REACTOR]:
		anchor = Vector3(shape.w * 0.5, 1.1, shape.d * 0.5)
	elif journey.stage == Stage.LINK:
		anchor.y = 0.5
	elif journey.stage == Stage.RETURN:
		anchor.y = 1.0
	elif goal.type == "assembler":
		# The north inlet is directly above the label on screen. Point at
		# the empty shoulder until the local interaction prompt takes over.
		if in_range:
			marker.visible = false
			return
		anchor = Vector3(2.52, 1.80, 1.68)
	var goal_point := Vector3(goal.x, 0.0, goal.z) + anchor
	marker.position = goal_point + Vector3.UP * sin(elapsed * 3.0) * 0.18
	# In reach the prompt already identifies the target. Keep the cue out
	# of the actor's silhouette, including the rim through a taller device.
	if in_range:
		var offset := camera.to_local(goal_point) - camera.to_local(player.position + Vector3.UP * 0.75)
		if absf(offset.x) < 0.75 and absf(offset.y) < 1.1:
			marker.visible = false


func _update_hud(delta: float) -> void:
	var building := placement != null and placement.active
	var browsing := _inventory_open()
	power_label.get_parent().visible = not browsing and not (ops_dashboard != null and ops_dashboard.visible)
	inventory_label.get_parent().visible = not browsing
	hint.visible = not browsing and not _grid_overview()
	prompt_label.visible = not browsing
	target_label.text = ops.objective_text() if ops != null else journey.objective()
	var direction := "" if ops != null else journey.direction()
	if not browsing and not direction.is_empty():
		target_label.text += "\n" + direction
	inventory_label.text = ops.inventory_text() if ops != null else journey.inventory_text()
	power_label.text = ops.power_text() if ops != null else journey.power_text()
	var nearby := journey.inventory_targets() if inventory != null else []
	if browsing:
		if inventory is StartInventory:
			target_label.text = inventory.panel_objective()
		elif inventory.device_id:
			target_label.text = "2/5   扩建备料   ·   已投板 %d / %d   ·   构件包入库 %d / %d" % [
				model.plates_fed(), Line.PLATES, model.core.items.get("construction_pack", 0), Line.PACKS]
		if not target_label.text.contains("\n"):
			target_label.text += "\nEsc  关闭面板    ·    F5  保存进度"
	elif building and placement is StartPlacement:
		target_label.text = placement.title() + "\n" + placement.hint()
		prompt_label.text = placement.click_hint() + "    ·    右键 / Esc 取消"
	elif building and placement.chemistry != null:
		target_label.text = placement.chemistry.preview_title() + "\n" + placement.hint()
		if placement.claiming():
			var verb := "改装" if placement.chemistry.passage.phase == Phase.OFFER else "领板"
			prompt_label.text = "Enter 确认%s    ·    Esc 取消" % verb
		else:
			prompt_label.text = "左键 / Enter 放置    ·    右键 / Esc 取消"
	elif building and placement.routing:
		target_label.text = "2/5   回程接带   ·   ← → 选入口，↑ ↓ 选拐点\n" + placement.hint()
		prompt_label.text = "左键 / Enter 铺设    ·    右键 / Esc 取消"
	elif building:
		target_label.text = "4/5   北线选址   ·   移动鼠标或按 ← →\n" + placement.hint()
		prompt_label.text = "左键 / Enter 放置    ·    右键 / Esc 取消"
	elif journey is StartJourney:
		prompt_label.text = journey.action()
	elif not nearby.is_empty():
		prompt_label.text = "F  打开核心仓库" if nearby[0].id == model.core.id else "F  打开组装机"
		if nearby[0].id != model.core.id and model.bag.has("metal_plate"):
			prompt_label.text += " · 投入板材"
		if nearby.size() > 1:
			prompt_label.text += "    ·    面板内 Tab 切换"
	elif not journey.action().is_empty() and journey.in_range():
		prompt_label.text = journey.action()
	else:
		prompt_label.text = _prompt_text(_nearest_entity(INTERACT_RANGE))
		if ops == null and OpsModel.handoff_offer(model).ok:
			prompt_label.text += "    ·    M  进入 M2 持续经营"
	if toast_timer > 0.0:
		toast_timer -= delta
		if toast_timer <= 0.0 or (_until_in_range and journey.in_range()):
			toast_label.visible = false


func _handle_ops_key(code: Key) -> bool:
	if code == KEY_O and ops_dashboard != null:
		ops_dashboard.toggle()
		return true
	if code == KEY_ESCAPE and not ops.active and ops_dashboard != null and ops_dashboard.visible:
		ops_dashboard.visible = false
		return true
	if code == KEY_B:
		ops.toggle_build()
		return true
	if code >= KEY_1 and code <= KEY_8:
		ops.select_device(int(code - KEY_1))
		_toast("已选构件：%s（余 %d）" % [str(model.CATALOG[ops.selected_type()].name), int(model.kits.get(ops.selected_type(), 0))])
		return true
	if code == KEY_BRACKETLEFT or code == KEY_BRACKETRIGHT:
		ops.cycle_device(-1 if code == KEY_BRACKETLEFT else 1)
		_toast("已选构件：%s（余 %d）" % [str(model.CATALOG[ops.selected_type()].name), int(model.kits.get(ops.selected_type(), 0))])
		return true
	if ops.active:
		match code:
			KEY_ESCAPE: ops.cancel()
			KEY_R: ops.rotate_preview()
			KEY_LEFT: ops.adjust(Vector2i.LEFT)
			KEY_RIGHT: ops.adjust(Vector2i.RIGHT)
			KEY_UP: ops.adjust(Vector2i.UP)
			KEY_DOWN: ops.adjust(Vector2i.DOWN)
			KEY_ENTER, KEY_KP_ENTER:
				var res := ops.commit_build()
				if not res.ok:
					_toast(res.reason)
			_: return false
		return true
	var near_any := _nearest_entity(INTERACT_RANGE, code == KEY_X)
	var feedback_res: Dictionary = {}
	match code:
		KEY_F: feedback_res = ops.interact_device(near_any)
		KEY_G: feedback_res = ops.quick_transfer(near_any)
		KEY_C: feedback_res = ops.toggle_recipe(near_any)
		KEY_K: feedback_res = ops.assemble_selected()
		KEY_X: feedback_res = ops.request_salvage(near_any)
		_: return false
	_toast(str(feedback_res.get("message", feedback_res.get("reason", ""))))
	return true


func _nearest_entity(max_distance: float, include_passive := false) -> Dictionary:
	var best := {}
	var best_distance := max_distance
	for entity in model.entities:
		if not include_passive and entity.type in ["belt", "splitter", "merger", "admission_gate", "power_junction", "power_source"]:
			continue
		var distance := _distance_to(entity)
		if distance <= best_distance:
			best = entity
			best_distance = distance
	return best


func _distance_to(entity: Dictionary) -> float:
	var shape: Dictionary = model.CATALOG[entity.type]
	var width: int = int(shape.w)
	var depth: int = int(shape.d)
	var dx := maxf(maxf(entity.x - player.position.x, 0.0), player.position.x - entity.x - width)
	var dz := maxf(maxf(entity.z - player.position.z, 0.0), player.position.z - entity.z - depth)
	return Vector2(dx, dz).length()


func _prompt_text(entity: Dictionary) -> String:
	if entity.is_empty():
		return ""
	if entity.type == "cell_generator" and model.assembly_counts.refinery > 0:
		if model.seconds_left() <= 0:
			return "F  查看发电机（电芯耗尽）"
		return "F  停止发电" if entity.enabled else "F  启动发电"
	return "F  查看" + _device_label(entity)


func _inventory_open() -> bool:
	return inventory != null and inventory.visible


func _open_inventory(id: int) -> void:
	sightlines.clear()
	toast_label.hide()
	inventory.open(id)


func _interact() -> void:
	if journey is StartJourney:
		var site: String = model.nearest_site("", INTERACT_RANGE)
		if not site.is_empty():
			var result: Dictionary = model.gather(site)
			_update_quest()
			_toast("已放入背包    %s ×%d" % [StartJourney.Start.NAMES[result.item], result.amount] if result.ok else result.reason)
		elif model.near_entity(model.core):
			_open_inventory(model.core.id)
		elif model.near_entity(model.entity_at(Line.MINE)):
			if journey.stage == Stage.MINE:
				var started: Dictionary = model.start_collector()
				if not started.ok:
					_toast(started.reason)
				_update_quest()
			else:
				_toast("东侧出口  ·  铁矿 ×%d  ·  %s" % [model.outlet_ore(), model.feedback(model.entity_at(Line.MINE)).label])
		else:
			_toast(journey.objective())
		return
	var nearby := journey.inventory_targets()
	if not nearby.is_empty():
		_open_inventory(nearby[0].id)
		return
	var offer := journey.expanded and journey.chemistry.confirmation()
	if not offer and not journey.action().is_empty() and journey.in_range():
		var result := journey.interact()
		if result.ok:
			_update_quest()
		else:
			_toast(result.reason)
		return
	var entity := _nearest_entity(INTERACT_RANGE)
	if entity.is_empty():
		if journey.expanded and journey.chemistry.passage.phase == Phase.HARVEST:
			_toast("请靠近紫色富晶后再按 F。", true)
		elif journey.expanded and journey.chemistry.passage.phase == Phase.OPEN:
			_toast("请靠近外矿道西侧入口。", true)
		else:
			_toast("靠近设备后再按 F。", true)
		return
	match entity.type:
		Integrated.CORE:
			_toast("核心库存  ·  " + model.Items.describe(model.core.items))
		"cell_generator":
			if model.assembly_counts.refinery == 0:
				_toast("北线独立供电。请先在核心装配精炼炉。")
			elif model.seconds_left() <= 0:
				_toast("电芯已用完。" + ("北线由核心供电。" if model.linked() else "请到联络点并网。"))
			else:
				var changed: Dictionary = model.set_device_enabled(entity.id, not entity.enabled)
				if not changed.ok:
					_toast(changed.reason)
				_update_quest()
		"storage":
			_toast(_device_label(entity) + "  ·  " + model.Items.describe(entity.items))
		_:
			_toast(_device_label(entity) + "  ·  " + model.feedback(entity).label)


func _save() -> bool:
	var result: Dictionary = store.save(model)
	if result.ok and journey is StartJourney and journey.stage == Stage.LINE_READY:
		journey.receipt_saved = true
	var message: String = result.get("warning", "")
	if not result.ok:
		message = "保存失败：" + result.reason
	elif message.is_empty():
		message = "已保存（序号 %d）。" % result.sequence
	_toast(message)
	if completion_panel.visible:
		var summary := "北线已并网，第二台精炼炉已向北仓交付金属板。" if journey.expanded else "预置线已产板。新游戏可体验主动扩建。"
		completion_label.text = "首程完成\n%s\n%s" % [summary, message]
		save_button.text = "保存并继续" if result.ok else "重试保存"
	return result.ok


func _toast(message: String, until_in_range := false) -> void:
	toast_label.offset_left = -900 if _inventory_open() else -420
	toast_label.offset_right = -60 if _inventory_open() else 420
	if journey is StartJourney and _inventory_open():
		var center := hud.size.x * 0.5
		toast_label.offset_left = 24 - center
		toast_label.offset_right = inventory.position.x - 16 - center
	_until_in_range = until_in_range
	toast_label.text = message
	toast_label.visible = true
	toast_timer = 3.0
