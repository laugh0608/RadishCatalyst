extends Node3D

const SliceSetup := preload("res://scripts/world/slice_setup.gd")
const Store := preload("res://scripts/save/store.gd")
const Integrated := preload("res://data/factory/integrated_rules.gd")

const PLAYER_SPEED := 4.0
const INTERACT_RANGE := 2.0
const PROMPT_RANGE := 2.6
const MAP_MIN := -31.0
const MAP_MAX := 31.0

var model: RefCounted
var store: RefCounted
var fresh := false
var world_title := "灰盒首程"

var player: Node3D
var camera: Camera3D
var devices_root: Node3D
var marker: MeshInstance3D
var hud: Control
var target_label: Label
var inventory_label: Label
var power_label: Label
var prompt_label: Label
var toast_label: Label
var completion_panel: PanelContainer
var completion_label: Label

var camera_distance := 21.0
var device_nodes := {}
var last_revision := -1
var quest_step := 0
var completed := false
var toast_timer := 0.0
var elapsed := 0.0
var font: SystemFont


func _ready() -> void:
	font = SystemFont.new()
	font.font_names = PackedStringArray(["PingFang SC", "Microsoft YaHei", "Noto Sans CJK SC", "Source Han Sans SC", "sans-serif"])
	if model == null:
		var built := SliceSetup.build()
		if not built.ok:
			push_error("Slice setup failed: " + str(built.get("reason", "")))
			return
		model = built.model
		var save := Store.new()
		save.create(model, world_title)
		store = save
	_build_environment()
	_build_ground()
	_build_player()
	_build_camera()
	devices_root = Node3D.new()
	devices_root.name = "Devices"
	add_child(devices_root)
	_rebuild_devices()
	_build_marker()
	_build_hud()
	_derive_quest()
	player.position = Vector3(float(model.actor.x), 0.0, float(model.actor.z))
	last_revision = model.revision
	_update_camera(0.0, true)
	_update_hud(0.0)


func _process(delta: float) -> void:
	elapsed += delta
	if model == null:
		return
	_handle_movement(delta)
	model.advance(minf(delta, 0.1))
	_update_quest()
	_update_camera(delta, false)
	_update_marker()
	_update_hud(delta)
	if model.revision != last_revision:
		last_revision = model.revision
		_rebuild_devices()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			camera_distance = clampf(camera_distance - 1.0, 16.0, 28.0)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			camera_distance = clampf(camera_distance + 1.0, 16.0, 28.0)
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_F:
			_interact()
		elif event.physical_keycode == KEY_F5:
			_save()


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
	mesh.size = Vector2(128, 128)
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
	body.material_override = _material(Color(0.75, 0.82, 0.9))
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
	mesh.bottom_radius = 0.28
	mesh.height = 3.0
	marker.mesh = mesh
	marker.material_override = _material(Color(1.0, 0.72, 0.2, 0.45), true)
	marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(marker)


func _rebuild_devices() -> void:
	for child in devices_root.get_children():
		child.queue_free()
	device_nodes.clear()
	for entity in model.entities:
		var node := Node3D.new()
		node.name = "%s_%d" % [entity.type, entity.id]
		var shape: Dictionary = model.CATALOG[entity.type]
		var width: int = int(shape.w)
		var depth: int = int(shape.d)
		var height := _type_height(entity.type)
		var body := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(width, height, depth)
		body.mesh = mesh
		body.position = Vector3(width * 0.5, height * 0.5, depth * 0.5)
		body.material_override = _material(_type_color(entity.type))
		node.position = Vector3(entity.x, 0.0, entity.z)
		node.add_child(body)
		var label_text := _type_label(entity.type)
		if not label_text.is_empty():
			var label := Label3D.new()
			label.text = label_text
			label.font = font
			label.font_size = 44
			label.outline_size = 10
			label.modulate = Color(0.9, 0.95, 1.0)
			label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			label.no_depth_test = true
			label.position = Vector3(width * 0.5, height + 0.9, depth * 0.5)
			node.add_child(label)
		devices_root.add_child(node)
		device_nodes[entity.id] = node
	for cell in model.ore_sites():
		var ore := MeshInstance3D.new()
		var ore_mesh := BoxMesh.new()
		ore_mesh.size = Vector3(0.45, 0.5, 0.45)
		ore.mesh = ore_mesh
		ore.material_override = _material(Color(0.2, 0.85, 0.9))
		ore.position = Vector3(cell.x + 0.5, 0.25, cell.y + 0.5)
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
	target_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var target_panel := _panel()
	target_panel.add_child(target_label)
	target_panel.anchor_left = 0.5
	target_panel.anchor_right = 0.5
	target_panel.offset_left = -380
	target_panel.offset_right = 380
	target_panel.offset_top = 20
	target_panel.offset_bottom = 92
	hud.add_child(target_panel)

	inventory_label = Label.new()
	_style_label(inventory_label, 20)
	inventory_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var inventory_panel := _panel()
	inventory_panel.add_child(inventory_label)
	inventory_panel.offset_left = 24
	inventory_panel.offset_top = 24
	inventory_panel.offset_right = 300
	inventory_panel.offset_bottom = 210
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
	power_panel.offset_bottom = 140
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

	var hint := Label.new()
	_style_label(hint, 16)
	hint.text = "WASD 移动 · 滚轮缩放 · F 交互 · F5 保存"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hint.anchor_left = 1.0
	hint.anchor_right = 1.0
	hint.anchor_top = 1.0
	hint.anchor_bottom = 1.0
	hint.offset_left = -360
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
	var save_button := Button.new()
	save_button.text = "保存并继续"
	save_button.add_theme_font_override("font", font)
	save_button.add_theme_font_size_override("font_size", 20)
	save_button.pressed.connect(func() -> void:
		_save()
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


func _type_height(type: String) -> float:
	match type:
		Integrated.CORE: return 2.8
		"collector": return 1.6
		"refinery": return 2.4
		"storage": return 1.8
		"cell_generator": return 2.0
		"power_source": return 1.4
		"power_junction": return 0.7
		"belt": return 0.15
		"splitter", "merger", "admission_gate": return 0.6
		_: return 1.0


func _type_color(type: String) -> Color:
	match type:
		Integrated.CORE: return Color(0.32, 0.42, 0.58)
		"collector": return Color(0.22, 0.55, 0.38)
		"refinery": return Color(0.62, 0.38, 0.18)
		"storage": return Color(0.3, 0.32, 0.36)
		"cell_generator": return Color(0.6, 0.3, 0.25)
		"power_source": return Color(0.35, 0.7, 0.45)
		"power_junction": return Color(0.75, 0.62, 0.18)
		"belt": return Color(0.18, 0.2, 0.24)
		_: return Color(0.42, 0.45, 0.5)


func _type_label(type: String) -> String:
	match type:
		Integrated.CORE: return "基地核心"
		"collector": return "铁采集器"
		"refinery": return "精炼炉"
		"storage": return "终端仓"
		"cell_generator": return "发电机"
		_: return ""


func _derive_quest() -> void:
	if fresh:
		quest_step = 0
		return
	if int(model.core.items.get("metal_plate", 0)) > 0:
		quest_step = 4
	elif int(model.completed_by_recipe.get("direct_refining", 0)) > 0:
		quest_step = 3
	elif _collector_enabled():
		quest_step = 2
	else:
		quest_step = 1


func _collector_enabled() -> bool:
	var collector := _find_entity("collector")
	return not collector.is_empty() and bool(collector.get("enabled", false))


func _quest_text() -> String:
	match quest_step:
		0: return "目标 1/5：走到基地核心，按 F 查看库存"
		1: return "目标 2/5：走到矿点采集器，按 F 启用采集"
		2: return "目标 3/5：等待精炼炉产出第一批金属板"
		3: return "目标 4/5：等待金属板经传送带进入核心"
		4: return "目标 5/5：回到基地核心，按 F 完成首程"
		_: return "首程完成：可继续观察产线，F5 保存"


func _target_type() -> String:
	match quest_step:
		0, 3, 4: return Integrated.CORE
		1: return "collector"
		2: return "refinery"
		_: return ""


func _find_entity(type: String) -> Dictionary:
	for entity in model.entities:
		if entity.type == type:
			return entity
	return {}


func _update_quest() -> void:
	if quest_step == 2 and int(model.completed_by_recipe.get("direct_refining", 0)) >= 1:
		quest_step = 3
		_toast("精炼炉已产出第一批金属板。")
	if quest_step == 3 and int(model.core.items.get("metal_plate", 0)) >= 1:
		quest_step = 4
		_toast("金属板已进入核心。回到核心完成首程。")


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


func _update_camera(delta: float, snap: bool) -> void:
	if player == null or camera == null:
		return
	var horizontal := cos(deg_to_rad(50.0)) * camera_distance
	var vertical := sin(deg_to_rad(50.0)) * camera_distance
	var desired := player.position + Vector3(0.0, vertical, horizontal)
	if snap or delta <= 0.0:
		camera.position = desired
	else:
		camera.position = camera.position.lerp(desired, clampf(delta * 10.0, 0.0, 1.0))
	camera.look_at(player.position + Vector3(0.0, 1.0, 0.0), Vector3.UP)


func _update_marker() -> void:
	if completed or quest_step > 4:
		marker.visible = false
		return
	var target := _find_entity(_target_type())
	if target.is_empty():
		marker.visible = false
		return
	var shape: Dictionary = model.CATALOG[target.type]
	marker.visible = true
	marker.position = Vector3(
		target.x + int(shape.w) * 0.5,
		3.4 + sin(elapsed * 2.0) * 0.25,
		target.z + int(shape.d) * 0.5
	)


func _update_hud(delta: float) -> void:
	target_label.text = _quest_text()
	inventory_label.text = "核心库存\n金属板 %d\n多孔载体 %d\n晶体 %d\n催化剂 %d" % [
		int(model.core.items.get("metal_plate", 0)),
		int(model.core.items.get("porous_carrier", 0)),
		int(model.core.items.get("crystal", 0)),
		int(model.core.items.get("catalyst", 0)),
	]
	var state: Dictionary = model.power_state()
	power_label.text = "核心供电 %.0f kW\n请求 %.0f kW · 可用 %.0f kW\n缺口 %.0f kW" % [
		Integrated.BASE_KW,
		float(state.get("request_kw", 0.0)),
		float(state.get("available_kw", 0.0)),
		float(state.get("deficit_kw", 0.0)),
	]
	var near := _nearest_entity(PROMPT_RANGE)
	prompt_label.text = _prompt_text(near)
	if toast_timer > 0.0:
		toast_timer -= delta
		if toast_timer <= 0.0:
			toast_label.visible = false


func _nearest_entity(max_distance: float) -> Dictionary:
	var best := {}
	var best_distance := max_distance
	for entity in model.entities:
		if entity.type in ["belt", "splitter", "merger", "admission_gate", "power_junction", "power_source"]:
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
	match entity.type:
		Integrated.CORE: return "F 查看基地核心"
		"collector": return "F 启用 / 查看采集器"
		"refinery": return "F 查看精炼炉"
		"storage": return "F 查看终端仓"
		"cell_generator": return "F 查看发电机"
		_: return "F 查看"


func _interact() -> void:
	var entity := _nearest_entity(INTERACT_RANGE)
	if entity.is_empty():
		_toast("靠近设备后再按 F。")
		return
	if entity.type == Integrated.CORE:
		if quest_step == 0:
			quest_step = 1
			_toast("核心库存已确认。去矿点采集器启用采集。")
		elif quest_step == 4:
			_complete()
		else:
			_toast("核心库存：金属板 %d" % int(model.core.items.get("metal_plate", 0)))
	elif entity.type == "collector":
		if quest_step == 1:
			if not model.near_entity(entity):
				_toast("再靠近采集器一点。")
				return
			var result: Dictionary = model.set_device_enabled(entity.id, true)
			if result.ok:
				quest_step = 2
				_toast("采集器已启用。等待精炼炉产出。")
			else:
				_toast(str(result.get("reason", "启用失败")))
		else:
			_toast("采集器：%s" % ("运行中" if bool(entity.get("enabled", false)) else "已停用"))
	elif entity.type == "refinery":
		_toast("精炼炉：%s" % ("加工中" if bool(entity.get("processing", false)) else "等待来料"))
	else:
		_toast("这里暂时没有可执行操作。")


func _complete() -> void:
	completed = true
	quest_step = 5
	_save()
	completion_label.text = "首程完成\n铁矿石已变成金属板并进入核心。\n可继续观察产线，或保存后返回。"
	completion_panel.visible = true


func _save() -> void:
	if store == null:
		_toast("存档未初始化。")
		return
	var result: Dictionary = store.save(model)
	if result.ok:
		_toast("已保存（序号 %d）。" % int(result.get("sequence", 0)))
	else:
		_toast("保存失败：" + str(result.get("reason", "")))


func _toast(message: String) -> void:
	toast_label.text = message
	toast_label.visible = true
	toast_timer = 3.0
