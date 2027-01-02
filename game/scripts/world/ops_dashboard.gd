extends PanelContainer

## Read-only M2-A operations observation panel. Reads model.ops_snapshot()
## directly and keeps optional before/after baselines in session memory only.
const OpsModel := preload("res://scripts/core/operations_model.gd")

var model: OpsModel
var font: Font
var window_seconds := 60
var baseline: Dictionary = {}

var _title: Label
var _rates: Label
var _power: Label
var _stock: Label
var _issues: Label
var _compare: Label
var _window_btn: Button
var _baseline_btn: Button
var _clear_btn: Button
var _refresh_after := 0.0
var _viewport_size := Vector2i.ZERO


func _init(ops_model: OpsModel, typeface: Font) -> void:
	model = ops_model
	font = typeface
	visible = false
	_build_ui()


func toggle() -> void:
	visible = not visible
	if visible:
		_layout()
		refresh()


func record_baseline() -> Dictionary:
	baseline = model.ops_snapshot(window_seconds)
	refresh()
	return baseline


func clear_baseline() -> void:
	baseline = {}
	refresh()


func _toggle_window() -> void:
	window_seconds = 300 if window_seconds == 60 else 60
	_window_btn.text = "窗口：%d秒" % window_seconds
	refresh()


func _process(delta: float) -> void:
	if not visible:
		return
	var current_size := get_window().size
	if _viewport_size != current_size:
		_viewport_size = current_size
		_layout()
	_refresh_after -= delta
	if _refresh_after <= 0.0:
		refresh()


func refresh() -> void:
	_refresh_after = 0.25
	var snap: Dictionary = model.ops_snapshot(window_seconds)
	var sampled: int = int(snap.sampled_seconds)
	var win_len: int = int(snap.window_seconds)
	var warm := "（读档后从当前重新累积）" if sampled < win_len else ""
	_title.text = "经营观测看板  ·  采样 %d / %d 秒%s" % [sampled, win_len, warm]

	var r: Dictionary = snap.rates
	_rates.text = "吞吐（件/分）\n铁矿 产 %.1f / 耗 %.1f  ·  金属板 产 %.1f / 交 %.1f\n多孔载体 产 %.1f  ·  构件包 产 %.1f" % [
		float(r.iron_ore_produced), float(r.iron_ore_consumed),
		float(r.metal_plate_produced), float(r.metal_plate_delivered),
		float(r.porous_carrier_produced), float(r.construction_pack_produced),
	]

	var p: Dictionary = snap.power
	var pace := "降速 %.0f%%" % (float(p.ratio) * 100.0) if bool(p.slowed) else "满速 100%"
	var gen_state := "运行 %.0f kW" % float(p.generator_kw) if bool(p.generator_enabled) else "已停机"
	_power.text = "供电与电芯（%s）\n负载 %.0f / 实供 %.0f kW  ·  基础 %.0f  ·  缺口 %.0f\n弃能 %.0f kW  ·  发电机 %s  ·  余 %d 芯 / %d 秒" % [
		pace, float(p.request_kw), float(p.supplied_kw), float(p.base_supplied_kw),
		float(p.deficit_kw), float(p.spill_kw), gen_state,
		int(p.cells_remaining), ceili(float(p.seconds_left)),
	]

	var s: Dictionary = snap.stock
	var store_parts: PackedStringArray = PackedStringArray()
	for st in s.stores:
		store_parts.append("仓#%d %d/%d（板%d）" % [int(st.id), int(st.total), int(st.capacity), int(st.plates)])
	var store_text := "无终端仓" if store_parts.is_empty() else " · ".join(store_parts)
	_stock.text = "库存\n核心：板 %d · 载体 %d · 构件包 %d  ·  背包 %d / %d\n%s" % [
		int(s.core_plates), int(s.core_carriers), int(s.core_packs),
		int(s.bag_count), OpsModel.BAG_CAPACITY, store_text,
	]

	var issues: Array = snap.issues
	if issues.is_empty():
		_issues.text = "瓶颈与阻塞：当前无异常设备"
	else:
		var lines: PackedStringArray = PackedStringArray(["瓶颈与阻塞（%d 项）" % issues.size()])
		for i in mini(issues.size(), 5):
			var it: Dictionary = issues[i]
			var dev_name: String = str(model.CATALOG.get(it.type, {}).get("name", it.type))
			lines.append("· %s #%d：%s" % [dev_name, int(it.id), str(it.label)])
		if issues.size() > 5:
			lines.append("· 其余 %d 项省略" % (issues.size() - 5))
		_issues.text = "\n".join(lines)

	_clear_btn.visible = not baseline.is_empty()
	if baseline.is_empty():
		_compare.text = "前后对比：尚未记录基线（点击下方记录，调整后 60 秒对照）"
	else:
		var diff: Dictionary = OpsModel.compare_snapshots(baseline, snap)
		_compare.text = "基线对比（已过 %d 秒）\nΔ 板产 %+.1f/分  ·  Δ 板交 %+.1f/分  ·  Δ 包产 %+.1f/分\nΔ 负载 %+.0f kW  ·  Δ 缺口 %+.0f  ·  Δ 弃能 %+.0f  ·  Δ 异常 %+d" % [
			int(round(float(diff.elapsed_seconds))),
			float(diff.plate_produced_delta), float(diff.plate_delivered_delta),
			float(diff.pack_produced_delta), float(diff.request_kw_delta),
			float(diff.deficit_kw_delta), float(diff.spill_kw_delta), int(diff.issue_count_delta),
		]


func _layout() -> void:
	var vp := get_window().size
	var narrow := vp.x < 1280 or vp.y < 800
	var width := 396 if narrow else 436
	var bottom := mini(vp.y - 92, 540 if narrow else 590)
	anchor_left = 1.0
	anchor_right = 1.0
	anchor_top = 0.0
	anchor_bottom = 0.0
	offset_left = -width - 20
	offset_right = -20
	offset_top = 20
	offset_bottom = maxi(340, bottom)


func _build_ui() -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.04, 0.06, 0.09, 0.90)
	style.border_color = Color(0.28, 0.62, 0.72, 0.75)
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	add_theme_stylebox_override("panel", style)
	mouse_filter = Control.MOUSE_FILTER_STOP

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 8)
	add_child(root)

	_title = _label(18, Color(0.65, 0.92, 0.96))
	_rates = _label(16, Color(0.88, 0.93, 0.98))
	_power = _label(16, Color(0.95, 0.90, 0.75))
	_stock = _label(16, Color(0.86, 0.94, 0.90))
	_issues = _label(15, Color(0.98, 0.78, 0.64))
	_compare = _label(15, Color(0.74, 0.95, 0.82))
	for item in [_title, _rates, _power, _stock, _issues, _compare]:
		root.add_child(item)

	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 8)
	_window_btn = _button("窗口：60秒", _toggle_window)
	_baseline_btn = _button("记录基线", func() -> void: record_baseline())
	_clear_btn = _button("清除基线", clear_baseline)
	_clear_btn.visible = false
	var close_btn := _button("收起 (O)", func() -> void: visible = false)
	for btn in [_window_btn, _baseline_btn, _clear_btn, close_btn]:
		buttons.add_child(btn)
	root.add_child(buttons)


func _label(size: int, color: Color) -> Label:
	var lbl := Label.new()
	lbl.add_theme_font_override("font", font)
	lbl.add_theme_font_size_override("font_size", size)
	lbl.add_theme_color_override("font_color", color)
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return lbl


func _button(text: String, callback: Callable) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.add_theme_font_override("font", font)
	btn.add_theme_font_size_override("font_size", 15)
	btn.pressed.connect(callback)
	return btn
