extends Control

signal action(name: String, value: Variant)

const Model := preload("res://scripts/probe_factory/model.gd")
const Items := preload("res://scripts/probe_factory/items.gd")
const PowerRange := preload("res://scripts/probe_factory/power_range.gd")
const Guidance := preload("res://scripts/probe_factory/discovery_guidance.gd")
const InteractionTarget := preload("res://scripts/probe_factory/interaction_target.gd")
const Integrated := preload("res://data/factory/integrated_rules.gd")
const DIRECTIONS := ["东 →", "南 ↓", "西 ←", "北 ↑"]
var buttons := {}
var world_slot := Control.new()
var world_image := TextureRect.new()
var subviewport := SubViewport.new()
var mission_panel: PanelContainer
var inspector: PanelContainer
var footer: PanelContainer
var mission := Label.new()
var totals := Label.new()
var notice := Label.new()
var bag := Label.new()
var coordinates := Label.new()
var details := Label.new()
var inspector_scroll := ScrollContainer.new()
var placement_reason := Label.new()
var connection_preview := Label.new()
var connection_preview_slot := VBoxContainer.new()
var power_connection := Label.new()
var assembly_row := HBoxContainer.new()
var assembly_target := OptionButton.new()
var assembly_info := Label.new()
var tool_row := HFlowContainer.new()
var placement_row := HBoxContainer.new()
var build_help := Label.new()
var power_help := Label.new()
var cell_x := SpinBox.new()
var cell_z := SpinBox.new()
var help_panel: PanelContainer
var sample_button: Button
var interaction_button: Button
var admission_markers := preload("res://scripts/probe_factory/admission_markers.gd").new()
var quota_notice := preload("res://scripts/probe_factory/quota_notice.gd").new()
var waypoint_panel: PanelContainer
var waypoint_map := preload("res://scripts/probe_factory/waypoint_map.gd").new()
var waypoint_title: Label
var waypoint_distance: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_theme()
	var stack := VBoxContainer.new()
	stack.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stack.add_theme_constant_override("separation", 0)
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(stack)
	_build_header(stack)
	world_slot.size_flags_vertical = Control.SIZE_EXPAND_FILL
	world_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_child(world_slot)
	world_image.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	world_image.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	world_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	world_image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	world_slot.add_child(world_image)
	subviewport.size = Vector2i(1440, 650)
	subviewport.handle_input_locally = false
	subviewport.gui_disable_input = true
	subviewport.own_world_3d = true
	subviewport.msaa_3d = Viewport.MSAA_4X
	world_image.add_child(subviewport)
	world_image.texture = subviewport.get_texture()
	world_image.resized.connect(_sync_render_resolution)
	get_window().size_changed.connect(_sync_render_resolution.call_deferred)
	_sync_render_resolution.call_deferred()
	world_slot.add_child(admission_markers)
	_build_world_panels()
	_build_footer(stack)


func _build_theme() -> void:
	theme = Theme.new()
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["PingFang SC", "Noto Sans CJK SC", "Microsoft YaHei"])
	theme.default_font = font
	theme.default_font_size = 15
	theme.set_color("font_color", "Label", Color("e2e5d5"))
	for state in ["normal", "hover", "pressed", "disabled"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color({"normal": "293f3f", "hover": "405b56", "pressed": "d3ac65", "disabled": "293635"}[state])
		style.border_color = Color("60766b")
		style.set_border_width_all(1)
		style.set_corner_radius_all(5)
		style.content_margin_left = 13
		style.content_margin_right = 13
		style.content_margin_top = 9
		style.content_margin_bottom = 9
		theme.set_stylebox(state, "Button", style)
	theme.set_color("font_color", "Button", Color("e2e5d5"))
	theme.set_color("font_pressed_color", "Button", Color("223833"))
	theme.set_color("font_hover_color", "Button", Color("ffffff"))
	theme.set_color("font_disabled_color", "Button", Color("718079"))


func _panel(parent: Node, padded := true) -> PanelContainer:
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.075, 0.145, 0.148, 0.95)
	style.set_corner_radius_all(6)
	if padded:
		style.content_margin_left = 16
		style.content_margin_right = 16
		style.content_margin_top = 12
		style.content_margin_bottom = 12
	panel.add_theme_stylebox_override("panel", style)
	parent.add_child(panel)
	return panel


func _button(parent: Node, id: String, text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(func(): action.emit(id, null))
	parent.add_child(button)
	buttons[id] = button
	return button


func _label(parent: Node, text: String, size := 15) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	parent.add_child(label)
	return label


func _build_header(parent: Node) -> void:
	var header := _panel(parent)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	header.add_child(row)
	_label(row, "RC  异星催化", 24)
	var subtitle := _label(row, "工厂世界")
	subtitle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	subtitle.add_theme_color_override("font_color", Color("a8bdb0"))
	row.add_child(totals)
	_button(row, "inventory", "背包 I")
	_button(row, "statistics", "生产统计")
	_button(row, "pause", "暂停")


func _build_world_panels() -> void:
	mission_panel = _panel(world_slot)
	mission_panel.position = Vector2(20, 22)
	mission_panel.custom_minimum_size.x = 230
	var mission_stack := VBoxContainer.new()
	mission_panel.add_child(mission_stack)
	mission.custom_minimum_size.x = 198
	mission.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	mission_stack.add_child(mission)
	world_slot.add_child(quota_notice)
	quota_notice.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	quota_notice.offset_left = 270
	quota_notice.offset_right = -20
	quota_notice.offset_top = 22
	quota_notice.locate.connect(func(id): action.emit("quota_gate", id))
	_button(mission_stack, "guide_action", "开始首条产线")
	_button(mission_stack, "pack_statistics", "查看构件包实收").hide()
	_button(mission_stack, "mission", "收起目标")
	_button(mission_stack, "discovery", "工艺、物料与矿道")
	inspector = _panel(world_slot)
	inspector.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	inspector.anchor_bottom = 1.0
	inspector.offset_left = -350
	inspector.offset_right = -20
	inspector.offset_top = 22
	inspector.offset_bottom = -72
	inspector_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	inspector.add_child(inspector_scroll)
	var detail_stack := VBoxContainer.new()
	detail_stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_stack.add_theme_constant_override("separation", 8)
	inspector_scroll.add_child(detail_stack)
	details.custom_minimum_size.x = 234
	details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail_stack.add_child(details)
	_button(detail_stack, "deposit", "投入回收物品")
	_button(detail_stack, "rotate_selected", "旋转传送带 R")
	_button(detail_stack, "salvage", "拆回构件和全部货物")
	_button(detail_stack, "close_inspector", "关闭详情")
	var camera_panel := _panel(world_slot, false)
	camera_panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	camera_panel.offset_left = -250
	camera_panel.offset_right = -20
	camera_panel.offset_top = -52
	camera_panel.offset_bottom = -12
	var camera_row := HBoxContainer.new()
	camera_panel.add_child(camera_row)
	_button(camera_row, "camera_left", "↶ Q")
	_button(camera_row, "camera_right", "E ↷")
	_button(camera_row, "zoom_out", "−")
	_button(camera_row, "zoom_in", "+")
	camera_panel.name = "CameraPanel"
	waypoint_panel = _panel(world_slot)
	waypoint_panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	waypoint_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	waypoint_panel.offset_left = -244
	waypoint_panel.offset_right = -20
	waypoint_panel.offset_top = -381
	waypoint_panel.offset_bottom = -68
	var waypoint_stack := VBoxContainer.new()
	waypoint_panel.add_child(waypoint_stack)
	waypoint_title = _label(waypoint_stack, "", 16)
	_label(waypoint_stack, "↑ 北     ▲ 你     ◯ 目标", 13)
	waypoint_stack.add_child(waypoint_map)
	waypoint_distance = _label(waypoint_stack, "", 14)
	_button(waypoint_stack, "clear_waypoint", "关闭定位")
	waypoint_panel.hide()
	help_panel = _panel(world_slot)
	help_panel.position = Vector2(265, 22)
	_label(help_panel, "WASD / 方向键移动 · 鼠标只选择 / 操作\n1–4 选构件 · R 转带向 · Enter 精确放置\n按住鼠标拖铺，松开确认；回拖可缩短\nEsc 依次取消拖铺 / 构件 / 详情 / 建造\nQ / E 转相机 · 滚轮缩放\nF 近身交互 · Tab 切换目标 · I 背包\n金色出口 → 传送带 → 青色入口\n电力图标：✓ 可用 / × 未接网 / ⊘ 无供电 / ! 不足\n电力可用但缺料时，设备仍会待机\n关闭窗口自动保存；后台继续生产")
	help_panel.hide()
	sample_button = _button(world_slot, "sample", "矿壳样本 · F 拾取")
	sample_button.hide()
	interaction_button = _button(world_slot, "interact", "F  查看设备")
	interaction_button.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	interaction_button.offset_top = -64
	interaction_button.offset_bottom = -18
	interaction_button.hide()



func _build_footer(parent: Node) -> void:
	footer = _panel(parent)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 8)
	footer.add_child(rows)
	var first := HBoxContainer.new()
	first.add_theme_constant_override("separation", 12)
	rows.add_child(first)
	_button(first, "build", "建造中 B")
	notice.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	first.add_child(notice)
	_button(first, "power_links", "电网连线：开").tooltip_text = "切换连线，不隐藏电力状态图标。\n✓ 电力可用（含待机） · × 未接网 · ⊘ 无供电 / 电源关闭 · ! 供电不足"
	_button(first, "help", "操作说明")
	_button(first, "save", "保存")
	_button(first, "return", "保存并返回")
	tool_row.add_theme_constant_override("separation", 10)
	rows.add_child(tool_row)
	for type in Model.CATALOG.keys():
		var button := _button(tool_row, type, Model.CATALOG[type].name)
		if type in ["splitter", "merger", "admission_gate"]:
			button.icon = load("res://assets/icons/factory_" + type + ".svg")
			button.add_theme_constant_override("icon_max_width", 22)
			button.tooltip_text = "单物品筛选 · 不限量或本轮总配额；配置后允许来料" if type == "admission_gate" else "一入三出，跳过堵塞出口；单件行程 1 秒" if type == "splitter" else "三入一出，轮流接收；单件行程 1 秒"

	rows.add_child(assembly_row)
	assembly_row.add_child(assembly_target)
	for type in Model.DiscoveryRules.Expansion.ASSEMBLY_COST:
		assembly_target.add_item("装配：" + Model.CATALOG[type].name)
		assembly_target.set_item_metadata(assembly_target.item_count - 1, type)
		if type == "refinery": assembly_target.select(assembly_target.item_count - 1)
	assembly_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	assembly_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	assembly_row.add_child(assembly_info)
	_button(assembly_row, "assemble", "装配一批")
	assembly_row.hide()
	rows.add_child(placement_row)
	placement_row.add_theme_constant_override("separation", 10)
	_label(placement_row, "落位 X")
	_configure_spin(cell_x, "cell_x")
	_label(placement_row, "Z")
	_configure_spin(cell_z, "cell_z")
	_button(placement_row, "rotate", "方向：东 →")
	_button(placement_row, "place", "放置 Enter")
	_button(placement_row, "cancel", "取消 Esc")
	placement_row.add_child(placement_reason)
	connection_preview.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	connection_preview.add_theme_color_override("font_color", Color("b1d5cb"))
	connection_preview.tooltip_text = "接口接通后仍需来料与空位；未连接时可先放置，再铺带接线。"
	rows.add_child(connection_preview_slot)
	connection_preview_slot.add_child(connection_preview)
	var line_height := ceilf(connection_preview.get_theme_font("font").get_height(connection_preview.get_theme_font_size("font_size")))
	connection_preview_slot.custom_minimum_size.y = 3 * line_height + 2 * connection_preview.get_theme_constant("line_spacing")
	connection_preview_slot.hide()
	connection_preview.hide()
	power_help.text = PowerRange.legend()
	power_help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	power_help.add_theme_color_override("font_color", Color("b1d5cb"))
	rows.add_child(power_help)
	power_help.hide()
	power_connection.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rows.add_child(power_connection)
	power_connection.hide()
	var last := HBoxContainer.new()
	rows.add_child(last)
	build_help.text = "WASD 移动 · 拖动铺带 · Q / E 转角 · 滚轮缩放"
	build_help.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	build_help.add_theme_font_size_override("font_size", 13)
	last.add_child(build_help)
	bag.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bag.add_theme_font_size_override("font_size", 13)
	last.add_child(bag)
	coordinates.add_theme_font_size_override("font_size", 13)
	last.add_child(coordinates)


func _configure_spin(spin: SpinBox, id: String) -> void:
	spin.min_value = -32
	spin.max_value = 31
	spin.step = 1
	spin.custom_minimum_size.x = 92
	spin.value_changed.connect(func(value): action.emit(id, int(value)))
	placement_row.add_child(spin)


func _sync_render_resolution() -> void:
	# Canvas stretching enlarges the UI without resizing nested render targets.
	# Render the world at its displayed pixel size, including Retina/window scaling.
	var pixel_scale := get_viewport().get_stretch_transform().get_scale()
	var resolution := Vector2i((world_image.size * pixel_scale).round()).max(Vector2i(2, 2))
	if subviewport.size != resolution:
		subviewport.size = resolution


func viewport_to_screen(point: Vector2) -> Vector2:
	return world_image.global_position + point * world_image.size / Vector2(subviewport.size)


func world_panels() -> Array:
	return [mission_panel, quota_notice, inspector, help_panel, sample_button, interaction_button, world_slot.get_node("CameraPanel"), waypoint_panel]


func sync_waypoint(model: RefCounted, actor: Dictionary, ui: Dictionary, camera_yaw: float) -> void:
	var waypoint: Dictionary = ui.waypoint
	waypoint_panel.visible = not waypoint.is_empty() and not inspector.visible and not ui.blocked
	if not waypoint_panel.visible:
		return
	buttons.clear_waypoint.text = "返回工厂目标" if waypoint.get("mine", false) else "关闭定位"
	waypoint_title.text = waypoint.action_label.trim_prefix("定位")
	waypoint_distance.text = waypoint_map.sync(model, actor, waypoint.point, camera_yaw)


func sync_markers(view: Node3D, model: RefCounted, ui: Dictionary) -> void:
	view.logical_pixel_scale = Vector2(subviewport.size).y / maxf(1, world_image.size.y)
	admission_markers.sync(view, model, self, ui)


func world_point(screen: Vector2) -> Variant:
	if not world_image.get_global_rect().has_point(screen):
		return null
	for panel in world_panels():
		if panel.visible and panel.get_global_rect().has_point(screen):
			return null
	return (screen - world_image.global_position) * Vector2(subviewport.size) / world_image.size


func sync_sample(view: Node3D, model: RefCounted, ui: Dictionary) -> void:
	sample_button.visible = model.has_method("near_sample") and not model.discovery.sample_taken \
		and model.near_sample() and not ui.get("blocked", false) and ui.get("focus_device", -1) == -1 and ui.tool.is_empty() and ui.get("power_from", 0) == 0
	if not sample_button.visible:
		return
	var at := viewport_to_screen(view.sample_screen()) - world_slot.global_position
	var lower := Vector2(8, 8)
	var upper := (world_slot.size - sample_button.size - Vector2(8, 8)).max(lower)
	sample_button.position = (at + Vector2(20, -sample_button.size.y * 0.5)).clamp(lower, upper)
	sample_button.text = "矿壳样本 · F 拾取"
	if ui.get("interaction_count", 0) > 1:
		sample_button.text += " · Tab 切换"
	sample_button.tooltip_text = "背包已满，请先腾出空间" if Items.count(model.bag) >= 200 else "拾取并记录调查结果"


func sync_passage_prompt(view: Node3D, ui: Dictionary) -> void:
	var passage: Dictionary = InteractionTarget.PASSAGES.get(ui.get("interaction_kind", ""), {})
	if not interaction_button.visible or passage.is_empty():
		return
	var entrance: Vector2 = passage.point
	var screen := viewport_to_screen(view.project(Vector3(entrance.x, 1.0, entrance.y))) - world_slot.global_position
	var margin := Vector2(8, 8)
	var upper := (world_slot.size - interaction_button.size - margin).max(margin)
	interaction_button.position = (screen - Vector2(interaction_button.size.x * 0.5, interaction_button.size.y)).clamp(margin, upper)


func announce(message: String, error := false) -> void:
	notice.text = message
	notice.add_theme_color_override("font_color", Color("efab86" if error else "d4dfc7"))


func refresh(model: RefCounted, actor: Dictionary, ui: Dictionary, _focused: bool) -> void:
	var integrated: bool = Integrated.matches_supply(model.supply_id)
	buttons.save.visible = not ui.get("transient_review", false)
	buttons.return.text = "结束复核" if ui.get("transient_review", false) else "保存并返回"
	totals.text = "催化剂入仓  %d    %02d:%02d" % [model.delivered, int(model.time) / 60, int(model.time) % 60]
	quota_notice.refresh(model)
	buttons.power_links.visible = model.has_method("power_state")
	buttons.power_links.text = "电网连线：" + ("开" if ui.get("show_power_links", true) else "关")
	buttons.pause.text = "继续" if ui.paused else "暂停"
	buttons.build.text = "建造中 B" if ui.build else "进入建造 B"
	tool_row.visible = ui.build
	assembly_row.visible = ui.build and not integrated and model.has_method("assemble") and not model.assembly_costs.is_empty()
	if assembly_row.visible:
		_sync_assembly(model)
		var type: String = assembly_target.get_selected_metadata()
		var cost: int = model.assembly_costs[type]
		var quantity: int = Model.DiscoveryRules.Expansion.yield_for(type)
		var remaining: int = Model.DiscoveryRules.Expansion.MAX_OWNED - model.owned_count()
		assembly_info.text = "%d 包 → %d 件 · 背包 %d 包 · 总额 %d/326（已放 %d / 库存 %d）" % [cost, quantity, model.bag.get("construction_pack", 0), model.owned_count(), model.entities.size(), Items.count(model.kits)]
		buttons.assemble.disabled = model.bag.get("construction_pack", 0) < cost or remaining < quantity
		buttons.assemble.tooltip_text = "还缺 %d 包、%d 个预算空位；只从背包扣包，整批发放。" % [maxi(0, cost - model.bag.get("construction_pack", 0)), maxi(0, quantity - remaining)]
	if model.has_method("assemble"):
		totals.text = "构件包已产 %d · 第二炉%s  %02d:%02d" % [model.completed_by_recipe.construction_assembly, "已落位" if model.first_expansion_placed else "待扩建", int(model.time) / 60, int(model.time) % 60]
	if model.supply_id == Model.DiscoveryRules.Energy.SUPPLY_ID:
		totals.text = "电芯已产 %d · 已激活 %d · 构件包 %d  %02d:%02d" % [model.completed_by_recipe.cell_assembly, model.statistics.totals.cells_activated, model.completed_by_recipe.construction_assembly, int(model.time) / 60, int(model.time) % 60]
	if integrated:
		totals.text = "核心 %s · 板材在库 %d　%02d:%02d" % [model.Progression.TIER_LABELS[model.core.level], model.core.items.get("metal_plate", 0), int(model.time) / 60, int(model.time) % 60]
	placement_row.visible = not ui.tool.is_empty()
	connection_preview.hide()
	connection_preview_slot.hide()
	power_help.visible = not PowerRange.origin(model, ui).is_empty()
	power_connection.hide()
	if power_help.visible:
		power_help.text = PowerRange.legend(model.automatic_power)
	for type in Model.CATALOG.keys():
		buttons[type].visible = model.kits.has(type) and (type != "cell_generator" or (model.device_unlocked(type) if integrated else model.first_expansion_placed))
		if not model.kits.has(type):
			continue
		if integrated:
			var id: String = model.device_research(type)
			var locked: bool = not model.device_unlocked(type)
			buttons[type].disabled = locked
			if locked and id != "":
				var node: Dictionary = model.research_nodes[id]
				buttons[type].tooltip_text = "先在基地核心研究%s · %s" % [node.name, Items.describe(node.cost)]
			elif type == Integrated.Timed.TYPE:
				buttons[type].tooltip_text = "单槽后进前出 · 仅在设定窗口内按额度放行 · 无需供电"
			elif type in ["reactor", "crusher", "assembler"]:
				buttons[type].tooltip_text = ""
		var name: String = "采集器" if integrated and type == "collector" else Model.CATALOG[type].name
		buttons[type].text = "%s  %d" % [name, model.kits[type]]
		buttons[type].modulate = Color("eac178" if ui.tool == type else "ffffff")
	if not ui.tool.is_empty():
		cell_x.set_value_no_signal(ui.cell.x)
		cell_z.set_value_no_signal(ui.cell.y)
		buttons.rotate.visible = ui.tool in ["belt", "splitter", "merger", "admission_gate", Integrated.Timed.TYPE]
		buttons.rotate.text = "方向：" + DIRECTIONS[ui.dir]
		var valid: Dictionary = model.placement(ui.tool, ui.cell, actor)
		var replacement: Dictionary = model.placement_replacement(ui.tool, ui.cell)
		placement_reason.text = "可放置" if valid.ok else valid.reason
		if ui.tool == "belt":
			var hovered: Dictionary = model.entity_at(ui.cell)
			if hovered.get("type", "") == "belt":
				placement_reason.text = Model.BeltLogistics.BELT_CONFLICT if Model.BeltLogistics.belt_input_conflict(model, hovered) else "已有传送带 · 可从未接通的末端拖动"
		if valid.ok and not replacement.is_empty():
			var recovered := Items.contents(replacement)
			placement_reason.text = "替换传送带 · 返还带 ×1" + ("" if recovered.is_empty() else " · 物料回收至背包")
		buttons.place.disabled = not valid.ok
		if ui.tool == "power_junction" and model.automatic_power:
			_show_junction_link(model, ui.cell, valid.ok)
		if Model.DiscoveryRules.routing_world(model.supply_id):
			var preview := {"type": ui.tool, "x": ui.cell.x, "z": ui.cell.y, "dir": ui.dir}
			var connections: String = model.Logistics.preview_text(model, preview)
			# Reserve the same height while hovering and dragging so screen-to-grid mapping stays stable.
			connection_preview_slot.visible = not connections.is_empty()
			connection_preview.text = "接口预览 · 可先放置再接线\n" + connections
			connection_preview.visible = valid.ok and ui.stroke.is_empty() and not connections.is_empty()
	bag.text = "背包：" + Items.describe(model.bag) if model.has_method("power_state") else "回收箱：晶体 %d / 催化剂 %d" % [model.bag.crystal, model.bag.catalyst]
	buttons.discovery.visible = model.has_method("power_state")
	buttons.discovery.text = "样本与矿道" if integrated else "工艺、物料与矿道"
	buttons.inventory.visible = model.has_method("power_state")
	buttons.statistics.visible = model.has_method("power_state")
	coordinates.text = "X %.1f / Z %.1f" % [actor.x, actor.z]
	var e: Dictionary = model.by_id(ui.selected)
	var powered: bool = model.has_method("power_state")
	inspector.visible = not powered and not e.is_empty()
	inspector.anchor_bottom = 0.0
	inspector.offset_bottom = 22
	inspector.offset_left = -286
	inspector_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	if not powered and not e.is_empty():
		var info := ""
		match e.type:
			"collector": info = "晶体缓冲 %d / 50\n采集速度 1 个 / 秒\n金色出口位于右侧" % e.buffer
			"reactor": info = "晶体输入 %d / 2\n催化剂输出 %d / 1\n%s\n左进右出，接口在前排" % [e.input, e.output, "加工 %.1f / 10 秒" % e.progress if e.processing else "每批 2 晶体 → 1 催化剂"]
			"storage": info = "晶体 %d · 催化剂 %d\n容量 %d / 200\n青色入口位于左侧" % [e.crystal, e.catalyst, e.crystal + e.catalyst]
			"belt": info = "方向 %s\n带上物品：%s\n速度 1 格 / 秒" % [DIRECTIONS[e.dir], {"": "空", "crystal": "晶体", "catalyst": "催化剂"}[e.cargo]]
		details.text = "%s\n%s\n\n%s" % [Model.CATALOG[e.type].name, model.feedback(e).label, info]
		buttons.rotate_selected.visible = e.type in ["belt", "splitter", "merger", "admission_gate", Integrated.Timed.TYPE]
		buttons.deposit.visible = e.type in ["collector", "reactor", "storage"]
		buttons.deposit.disabled = Items.count(model.bag) == 0
	var target: Dictionary = model.by_id(ui.get("focus_device", -1))
	var passage: Dictionary = InteractionTarget.PASSAGES.get(ui.get("interaction_kind", ""), {})
	interaction_button.visible = powered and not ui.get("blocked", false) and (not passage.is_empty() or not target.is_empty())
	if interaction_button.visible:
		if not passage.is_empty():
			interaction_button.text = "F  " + passage.label
		else:
			interaction_button.text = ("F  查看 " if ui.focus_ready else "走近后操作 · ") + "%s #%d" % [Model.CATALOG[target.type].name, target.id]
			if target.type == "admission_gate":
				interaction_button.text += " · " + Items.NAMES.get(target.filter_item, "待配置")
				var gate_state: String = admission_markers.status(target)
				if gate_state in ["closed", "complete"]:
					interaction_button.text += " · " + ("配额完成" if gate_state == "complete" else "停止接收")
					if not target.cargo.is_empty(): interaction_button.text += " · 尾货排空中"
			interaction_button.position = Vector2(20.0 if integrated else (world_slot.size.x - interaction_button.size.x) * 0.5,
				world_slot.size.y - 64.0)
		if ui.get("interaction_count", 0) > 1 and ui.interaction_index >= 0:
			interaction_button.text += "  ·  Tab 切换 %d/%d" % [ui.interaction_index + 1, ui.interaction_count]
		interaction_button.disabled = not ui.focus_ready
	var text := "建立产线\n晶体 → 催化剂\n\n采集器覆盖青色矿点。金色出口接带，送入青色入口；反应器每批消耗 2 晶体，加工 10 秒。"
	if model.delivered > 0:
		text = "继续扩建\n已有 %d 件催化剂入仓\n\n走到其他青色矿点建立第二条产线。保存后可从启动菜单继续这个世界。" % model.delivered
	if integrated:
		text = "首件板材回仓\n铁矿 → 精炼炉 → 核心\n\n靠近核心按 F 查看库存，在接口页配置出料。用配电节点将核心电力送到矿点和精炼炉。"
		if model.core.level == 2:
			text = "核心 II\n在研究页解锁工业电芯、混料冶炼与矿渣回用。"
			if model.discovery.passages.inner:
				text = "富集矿道已开放\n可将富集晶体加工为催化剂，在生产统计查看产量与用电。"
			elif model.recipe_available("slag_sintering"):
				text = "联产与回用已解锁\n在样本与矿道面板查看试制和开路要求。"
			elif model.statistics.totals.cells_activated > 0:
				text = "已启动电芯供电\n维持供料并观察用电与弃能。可继续研究混料冶炼与矿渣回用。"
			elif model.recipe_available("cell_assembly"):
				text = "电芯供电\n装配并放置发电机，接入电芯后在设备面板启用。无负载也会燃烧。"
		elif model.core.items.has("metal_plate") or model.researched.size() > 1:
			text = "从产线到研究\n在核心提交板材和载体。精炼炉可切换到直接烧结，矿壳样本在外矿道入口。"
		if model.map_id == Integrated.Frontier.MAP_ID and model.discovery.trial_completed and not model.researched.has(Integrated.Frontier.RESEARCH):
			text = "研究开拓工具\n在核心 II 的研究页查看解壳剂、电芯等成本。"
		if model.core_upgrades.has(3):
			if model.core.level == 3:
				text = "核心 III 已启用\n保留 360 kW 额定功率。可继续既有生产和开拓。"
				if model.kits.has(Integrated.Storage.TYPE):
					text = "电网储能\n研究电网缓冲后装配储能。靠近配电节点落位，观察充放电。" if not model.device_unlocked(Integrated.Storage.TYPE) else "电网储能\n用低负载时的发电余电充电，在供电不足时补缺。"
			elif model.core.level == 2 and model.researched.has(model.Progression.REUSE):
				text = "升级核心 III\n在核心的等级页查看前置与材料。"
		var location: Dictionary = ui.waypoint if ui.waypoint.get("mine", false) else Guidance.integrated_location(model)
		text = location.get("mission", text)
		buttons.pack_statistics.visible = ui.mission and location.get("pack_statistics", false)
		buttons.guide_action.visible = ui.mission and not location.is_empty()
		if not location.is_empty():
			buttons.guide_action.text = location.action_label
			buttons.guide_action.tooltip_text = location.next
	elif model.has_method("power_state"):
		var step := Guidance.current(model)
		text = Guidance.describe(step)
		buttons.guide_action.text = step.action_label
		buttons.guide_action.tooltip_text = step.next
		buttons.guide_action.visible = ui.mission
	else:
		buttons.guide_action.hide()
	mission.text = text if ui.mission else text.split("\n")[0]
	buttons.mission.text = "收起目标" if ui.mission else "展开目标"


func _show_junction_link(model: RefCounted, cell: Vector2i, valid: bool) -> void:
	power_connection.show()
	power_connection.add_theme_color_override("font_color", Color("b1d5cb"))
	power_connection.text = "接电预览 · 选择可放置位置"
	if not valid:
		return
	var link := PowerRange.junction_link(model, cell)
	if link.is_empty():
		power_connection.text = "接电预览 · 场内暂无电源或节点"
		return
	var limit: float = PowerRange.Grid.Rules.NODE_RANGE
	var state := "可自动接入"
	var color := Color("9de5d5")
	match link.rank:
		PowerRange.Link.NO_SUPPLY:
			state = "可连通，上游无电"
			color = Color("f0c16b")
		PowerRange.Link.UNREACHABLE:
			state = "超出范围" if link.distance > limit + 1e-9 else "矿壳阻挡"
			color = Color("ff967f")
	power_connection.add_theme_color_override("font_color", color)
	power_connection.text = "接电预览 · %s #%d · %.2f / %.0f 格 · %s" % [
		Model.CATALOG[link.node.type].name, link.node.id, link.distance, limit, state]


func _sync_assembly(model: RefCounted) -> void:
	var types: Array = model.assembly_costs.keys().filter(func(type): return type != "cell_generator" or model.first_expansion_placed)
	var previous: Variant = assembly_target.get_selected_metadata() if assembly_target.item_count > 0 else null
	var current: Array = []
	for i in assembly_target.item_count: current.append(assembly_target.get_item_metadata(i))
	if current == types: return
	assembly_target.clear()
	for type in types:
		assembly_target.add_item("装配：" + Model.CATALOG[type].name)
		assembly_target.set_item_metadata(assembly_target.item_count - 1, type)
		if type == previous: assembly_target.select(assembly_target.item_count - 1)
