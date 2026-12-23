extends Control

const Store := preload("res://scripts/save/store.gd")
const CoreStart := preload("res://scripts/core/core_start_model.gd")
const SliceSetup := preload("res://scripts/world/slice_setup.gd")
const SliceWorldScene := preload("res://scenes/world/SliceWorld.tscn")

var save_root := Store.DEFAULT_ROOT
var core_start := false
var store: RefCounted
var menu: Control
var status_label: Label
var continue_button: Button
var font: SystemFont


func _ready() -> void:
	font = SystemFont.new()
	font.font_names = PackedStringArray(["PingFang SC", "Microsoft YaHei", "Noto Sans CJK SC", "Source Han Sans SC", "sans-serif"])
	store = Store.new(save_root)
	_build_menu()
	_refresh_continue()


func _build_menu() -> void:
	menu = Control.new()
	menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(menu)
	var background := ColorRect.new()
	background.color = Color(0.03, 0.04, 0.05)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu.add_child(background)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu.add_child(center)
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(520, 0)
	box.add_theme_constant_override("separation", 16)
	center.add_child(box)
	var title := Label.new()
	title.text = "异星催化"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_label(title, 52)
	box.add_child(title)
	var subtitle := Label.new()
	subtitle.text = "单核心开局 · 首次送载体" if core_start else "正式项目 · 灰盒首程"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_label(subtitle, 22)
	subtitle.add_theme_color_override("font_color", Color(0.65, 0.72, 0.8))
	box.add_child(subtitle)
	var new_button := Button.new()
	new_button.text = "新游戏"
	_style_button(new_button)
	new_button.pressed.connect(_new_game)
	box.add_child(new_button)
	continue_button = Button.new()
	continue_button.text = "继续"
	_style_button(continue_button)
	continue_button.pressed.connect(_continue)
	box.add_child(continue_button)
	var quit_button := Button.new()
	quit_button.text = "退出"
	_style_button(quit_button)
	quit_button.pressed.connect(func() -> void: get_tree().quit())
	box.add_child(quit_button)
	status_label = Label.new()
	_style_label(status_label, 18)
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status_label.text = "WASD 移动 · 滚轮缩放 · F 交互 · B 建造 · F5 保存"
	box.add_child(status_label)


func _style_label(label: Label, size: int) -> void:
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", Color(0.88, 0.92, 0.96))
	label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.9))
	label.add_theme_constant_override("outline_size", 4)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _style_button(button: Button) -> void:
	button.add_theme_font_override("font", font)
	button.add_theme_font_size_override("font_size", 22)
	button.custom_minimum_size = Vector2(0, 48)


func _refresh_continue() -> void:
	continue_button.disabled = store.list_worlds().is_empty()


func _isolated_start() -> bool:
	var intake := ProjectSettings.globalize_path("res://..").simplify_path().path_join("tools/runtime-intake")
	var path := save_root.simplify_path()
	return path.begins_with(intake.path_join("check-runs/formal-first-run/")) or path.begins_with(intake.path_join("review-worlds/formal-first-run-"))


func _new_game() -> void:
	if core_start and not _isolated_start():
		status_label.text = "单核心开局仅限独立验证目录"
		return
	var built := SliceSetup.build(core_start)
	if not built.ok:
		status_label.text = "创建失败：" + str(built.get("reason", ""))
		return
	var created: Dictionary = store.create(built.model, "单核心开局" if core_start else "灰盒首程")
	if not created.ok:
		status_label.text = "创建存档失败：" + str(created.get("reason", ""))
		return
	_start_world(built.model)


func _continue() -> void:
	var worlds: Array = store.list_worlds()
	if worlds.is_empty():
		return
	var loaded: Dictionary = store.load_world(str(worlds[0].get("world_id", "")))
	if not loaded.ok:
		status_label.text = "读取失败：" + str(loaded.get("reason", ""))
		return
	if loaded.model is CoreStart and not _isolated_start():
		status_label.text = "单核心存档仅限独立验证目录"
		return
	_start_world(loaded.model)


func _start_world(model: RefCounted) -> void:
	menu.visible = false
	# Leave world clicks to the 3D scene once the full-screen menu closes.
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var world = SliceWorldScene.instantiate()
	world.set("model", model)
	world.set("store", store)
	add_child(world)
