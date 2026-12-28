extends Panel

## Stock is owned by FirstRun. Tiles show counts, not physical storage slots.
const Line := preload("res://scripts/core/first_run_model.gd")
const Items := preload("res://scripts/core/items.gd")
const PLATE := "metal_plate"
const PACK := "construction_pack"
const Start := preload("res://data/factory/core_start_rules.gd")
const ICONS := {
	Start.SCRAP: preload("res://assets/ui/inventory/iron_scrap.svg"),
	Start.RESIN: preload("res://assets/ui/inventory/resin.svg"),
	Start.SEAL: preload("res://assets/ui/inventory/seal.svg"),
	PLATE: preload("res://assets/ui/inventory/metal_plate.svg"),
	PACK: preload("res://assets/ui/inventory/construction_pack.svg"),
	"porous_carrier": preload("res://assets/ui/inventory/porous_carrier.svg"),
	"crust_sample": preload("res://assets/ui/inventory/crust_sample.svg"),
	"crust_solvent": preload("res://assets/ui/inventory/crust_solvent.svg"),
	"rich_crystal": preload("res://assets/ui/inventory/rich_crystal.svg"),
	"catalyst": preload("res://assets/ui/inventory/catalyst.svg"),
}
const PAPER := Color("e9efed")
const INK := Color("18353a")
const SOFT := Color("456167")
const MINT := Color("8be9d4")
const WHITE := Color("edf2f5")
const TEAL := Color("08716c")
const DARK := Color("15252bf7")

var device := Panel.new()
var backpack := Panel.new()
var device_name := Label.new()
var switch_button := Button.new()
var close_button := Button.new()
var summary := Label.new()
var process_state := Label.new()
var delivery := Label.new()
var capacity := Label.new()
var bag_note := Label.new()
var route := Label.new()
var detail := Label.new()
var guidance := Label.new()
var minus := Button.new()
var amount := Label.new()
var plus := Button.new()
var maximum := Button.new()
var cancel := Button.new()
var confirm := Button.new()
var ghost := Panel.new()
var ghost_count := Label.new()
var ghost_icon: TextureRect
var tiles: Array[Panel] = []
var sources: Array[Panel] = []
var carried: Array[Panel] = []
var _dock := Control.new()
var _bag_title := Label.new()
var _keys := Label.new()
var _font: Font
var _compact := false
var _normal := _box(PAPER)
var _available := _box(Color("d9f1eb"), TEAL, 2)
var _landing := _box(Color("b6efdf"), TEAL, 5)
var _tile := _box(Color("43585e"), Color("60757a"), 2)
var _picked := _box(Color("234e52"), MINT, 4)
var _empty := _box(Color("d6e0de"))


func _box(fill: Color, border := Color.TRANSPARENT, thickness := 0) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.set_corner_radius_all(9)
	style.set_border_width_all(thickness)
	style.border_color = border
	return style


func _label(parent: Control, label: Label, pixels: int, color: Color, text := "") -> void:
	parent.add_child(label)
	label.mouse_filter = MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font", _font)
	label.add_theme_font_size_override("font_size", pixels)
	label.add_theme_color_override("font_color", color)
	label.text = text
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER


func _button(parent: Control, button: Button, label: String, primary := false) -> void:
	parent.add_child(button)
	button.focus_mode = FOCUS_NONE
	button.text = label
	button.add_theme_font_override("font", _font)
	button.add_theme_font_size_override("font_size", 22)
	button.add_theme_stylebox_override("normal", _box(MINT if primary else Color("2b424a")))
	button.add_theme_stylebox_override("hover", _box(Color("aff9e6") if primary else Color("3b565d")))
	button.add_theme_stylebox_override("pressed", _box(Color("68cdbb") if primary else Color("496770")))
	button.add_theme_stylebox_override("disabled", _box(Color("23363c")))
	for state in ["font_color", "font_hover_color", "font_pressed_color"]:
		button.add_theme_color_override(state, INK if primary else WHITE)
	button.add_theme_color_override("font_disabled_color", Color("819397"))


func _rect(node: Control, x: float, y: float, w: float, h: float) -> void:
	node.position = Vector2(x, y)
	node.size = Vector2(w, h)


func _picture(parent: Panel) -> TextureRect:
	var icon := TextureRect.new()
	parent.add_child(icon)
	icon.mouse_filter = MOUSE_FILTER_IGNORE
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_rect(icon, 8, 3, 80, 76)
	return icon


func _create_tile(parent: Panel) -> Panel:
	var slot := Panel.new()
	parent.add_child(slot)
	slot.size = Vector2(96, 96)
	_picture(slot)
	var count := Label.new()
	_label(slot, count, 24, WHITE)
	count.add_theme_color_override("font_outline_color", DARK)
	count.add_theme_constant_override("outline_size", 5)
	count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_rect(count, 4, 59, 84, 34)
	var title := Label.new()
	_label(slot, title, 20, INK)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rect(title, -6, 98, 108, 32)
	var check := Label.new()
	_label(slot, check, 22, MINT, "✓")
	_rect(check, 6, 0, 28, 30)
	tiles.append(slot)
	return slot


func _build_view(font: Font) -> void:
	_font = font
	name = "Inventory"
	hide()
	add_theme_stylebox_override("panel", _box(DARK, Color("61777b"), 2))
	for pane in [device, backpack]:
		add_child(pane)
		pane.add_theme_stylebox_override("panel", _normal)
	_label(device, device_name, 30, INK)
	_button(device, switch_button, "Tab  切换")
	_label(device, summary, 21, TEAL)
	_label(device, process_state, 21, SOFT)
	_label(device, delivery, 21, SOFT)
	_label(backpack, _bag_title, 28, INK, "随身背包")
	_label(backpack, capacity, 22, TEAL)
	_label(backpack, bag_note, 20, SOFT)
	_button(backpack, close_button, "×")
	for i in 4:
		sources.append(_create_tile(device))
	for i in 5:
		carried.append(_create_tile(backpack))
	add_child(_dock)
	_label(_dock, route, 24, WHITE)
	_label(_dock, detail, 22, MINT)
	_label(_dock, guidance, 22, WHITE)
	_label(_dock, _keys, 20, Color("bbcdd1"))
	_button(_dock, minus, "−")
	_label(_dock, amount, 24, WHITE)
	amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_button(_dock, plus, "＋")
	_button(_dock, maximum, "最大")
	_button(_dock, cancel, "取消")
	_button(_dock, confirm, "", true)
	add_child(ghost)
	ghost.mouse_filter = MOUSE_FILTER_IGNORE
	ghost.add_theme_stylebox_override("panel", _picked)
	ghost.size = Vector2(96, 96)
	ghost_icon = _picture(ghost)
	ghost_icon.texture = ICONS[PLATE]
	_label(ghost, ghost_count, 24, WHITE)
	ghost_count.add_theme_color_override("font_outline_color", DARK)
	ghost_count.add_theme_constant_override("outline_size", 5)
	_rect(ghost_count, 61, 57, 35, 36)
	ghost.hide()


func _layout(single: bool) -> void:
	var area := get_viewport_rect().size
	_compact = get_window().size.x < 1300 or area.x < 1500
	var stacked := _compact and not single
	var w := 616.0 if single or stacked else 880.0
	var h := 432.0 if single else (824.0 if stacked else 556.0)
	_rect(self, area.x - w - 32, (area.y - h) * 0.5 + 26, w, h)
	device.visible = not single
	_rect(device, 12, 12, 592 if stacked else 484, 326)
	var bag_width := 592 if stacked or single else 364
	_rect(backpack, 12 if stacked or single else 504, 346 if stacked else 12, bag_width, 260 if stacked or single else 326)
	_rect(device_name, 20, 10, 282, 48)
	_rect(switch_button, device.size.x - 157, 12, 137, 46)
	_rect(summary, 20, 61, device.size.x - 40, 35)
	_rect(process_state, 20, 241, device.size.x - 40, 36)
	_rect(delivery, 20, 278, device.size.x - 40, 36)
	_rect(_bag_title, 20, 10, 178, 48)
	_rect(capacity, 182, 14, bag_width - 256, 42)
	_rect(close_button, bag_width - 64, 12, 46, 46)
	_rect(bag_note, 20, 61, bag_width - 40, 35)
	for i in sources.size():
		sources[i].position = Vector2(20 + i * 115, 102)
	for i in carried.size():
		carried[i].position = Vector2(20 + i * 114, 102)
	var y := backpack.position.y + backpack.size.y + 12
	_rect(_dock, 24, y, w - 48, h - y)
	_rect(route, 0, 0, w - 48, 40)
	_rect(detail, 0, 41, w - 48, 37)
	_rect(guidance, 0, 87, w - 48, 48)
	_rect(minus, 0, 90, 52, 52)
	_rect(amount, 54, 90, 52, 52)
	_rect(plus, 110, 90, 52, 52)
	_rect(maximum, 172, 90, 84, 52)
	_rect(cancel, w - 339, 90, 84, 52)
	_rect(confirm, w - 245, 90, 197, 52)
	_rect(_keys, 0, h - y - 49, w - 48, 38)


func _tile_rect(slot: Panel) -> Rect2:
	var rect := slot.get_global_rect()
	rect.size.y += 34  # Include the caption below the icon.
	return rect


func _show_tile(slot: Panel, item: String, count: int, picked: bool, caption := "") -> void:
	slot.set_meta("item", item)
	var icon := slot.get_child(0) as TextureRect
	var number := slot.get_child(1) as Label
	var title := slot.get_child(2) as Label
	var check := slot.get_child(3) as Label
	icon.texture = ICONS.get(item)
	icon.modulate.a = 0.42 if count == 0 else 1.0
	number.text = str(count) if not item.is_empty() else ""
	title.text = caption if not caption.is_empty() else Items.NAMES.get(item, Start.NAMES.get(item, ""))
	check.visible = picked
	slot.add_theme_stylebox_override("panel", _picked if picked else (_empty if item.is_empty() else _tile))


func _quantity(enabled: bool, n: int, upper: int, verb: String) -> void:
	for control in [minus, amount, plus, maximum, cancel, confirm]:
		control.visible = enabled
	amount.text = str(n)
	minus.disabled = n <= 1
	plus.disabled = n >= upper
	maximum.disabled = plus.disabled
	confirm.text = "%s × %d" % [verb, n] if enabled else ""


func _highlight(destination: Panel = null, ready := false) -> void:
	for pane in [device, backpack]:
		var style := _normal
		if pane == destination:
			style = _landing if ready else _available
		pane.add_theme_stylebox_override("panel", style)
