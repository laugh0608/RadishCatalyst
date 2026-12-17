extends "res://scripts/world/slice_inventory.gd"

## Shared panel, quantity controls and drag lifecycle. The left pane is
## either the one portable recipe or the physical repair socket.
const Opening := preload("res://scripts/core/core_start_model.gd")
var opening: Opening
var _join := Label.new()
var _arrow := Label.new()


func _init(goals: Journey, font: Font) -> void:
	super(goals, font)
	opening = goals.model
	ghost_icon.texture = ICONS[Start.SEAL]
	_label(device, _join, 24, SOFT, "＋")
	_label(device, _arrow, 26, SOFT, "→")
	cancel.text = "收起"


func _layout(_single: bool) -> void:
	super._layout(false)
	var gap := (device.size.x - 48 - 3 * 96) * 0.5
	for i in 3:
		sources[i].position.x = 24 + (gap + 96) * i
	sources[3].hide()
	_rect(_join, 120 + gap * 0.5 - 12, 120, 32, 56)
	_rect(_arrow, 216 + gap * 1.5 - 13, 120, 32, 56)


func open(id := 0) -> void:
	if id != 0 and (id != opening.core.id or not opening.near_entity(opening.core)):
		return
	device_id = id
	_reset()
	quantity = 1
	_viewport_size = get_window().size
	_layout(false)
	show()
	opening.actor.moving = false
	refresh()


func _switch() -> void:
	if switch_button.visible:
		open(0 if _core() else opening.core.id)


func _clear() -> void:
	close()


func refresh() -> void:
	_refresh_after = 0.1
	var near := opening.near_entity(opening.core)
	if _core() and not near:
		close()
		return
	switch_button.visible = near
	switch_button.text = "Tab  合成" if _core() else ("Tab  核心" if opening.core.repaired else "Tab  维修")
	_join.visible = not _core()
	_arrow.visible = not _core()
	_bag_stock(false)
	if _core():
		_repair_page()
	else:
		_craft_page()
	if not _message.is_empty():
		route.text = _message
	if ghost.visible:
		_drag_hint(_landing_ready)


func _craft_page() -> void:
	device_name.text = "随身合成"
	summary.text = "压制密封件    ·    无需供电"
	var limit := opening.craft_limit()
	quantity = clampi(quantity, 1, maxi(limit, 1))
	_show_tile(sources[0], Start.SCRAP, quantity * Start.COST[Start.SCRAP], false)
	_show_tile(sources[1], Start.RESIN, quantity * Start.COST[Start.RESIN], false)
	_show_tile(sources[2], Start.SEAL, quantity, true)
	process_state.text = "密封件用于修复核心和装配起步设备"
	delivery.text = "现有密封件 %d 个    ·    还可合成 %d 个" % [opening.bag.get(Start.SEAL, 0), limit]
	_quantity(limit > 0, quantity, limit, "合成")
	guidance.visible = limit == 0
	route.text = "密封件    /    随身工具"
	detail.text = "消耗铁质残片 ×%d、树脂 ×%d，成品放入背包" % [
		quantity * Start.COST[Start.SCRAP], quantity * Start.COST[Start.RESIN]]
	if limit == 0:
		var missing := PackedStringArray()
		for item in Start.COST:
			var deficit: int = Start.COST[item] - opening.bag.get(item, 0)
			if deficit > 0:
				missing.append("%s ×%d" % [Start.NAMES[item], deficit])
		detail.text = "还缺 " + "、".join(missing)
		guidance.text = "靠近残骸或树脂，按 F 采集"
		if opening.bag.has(Start.SEAL) and not opening.core.repaired:
			guidance.text = "已备好密封件，靠近核心按 F 维修"
		elif opening.core.repaired:
			guidance.text = "核心已修复，剩余材料可保留"
		if opening.crafted == Start.FRAMES.size() + 1:
			detail.text = "起步材料已全部制成密封件"
			guidance.text = "保留剩余密封件供设备装配" if opening.core.repaired else "靠近核心按 F 维修"
	_keys.text = ("← →  数量    Enter  合成    " if limit else "") + ("Tab  核心    " if switch_button.visible else "") + "Esc  收起"


func panel_objective() -> String:
	if opening.core.repaired:
		return "核心已恢复供电    ·    精密装配已恢复"
	if opening.bag.has(Start.SEAL):
		if _core():
			return "安装密封件    ·    拖到维修位或点击安装"
		return "密封件已备好    ·    " + ("按 Tab 转到核心维修" if switch_button.visible else "收起背包，回到核心旁按 F")
	if opening.craft_limit():
		return "修复基地核心    ·    " + ("按 Tab 切换到合成" if _core() else "选择数量，确认合成密封件")
	return journey.objective()


func _repair_page() -> void:
	var ready: bool = opening.core.repaired
	var available: bool = opening.repair_status().ok
	device_name.text = "基地核心" if ready else "核心维修"
	summary.text = "供电正常    ·    精密装配已恢复" if ready else "密封失效    ·    需要 1 个密封件"
	var cost: Dictionary = opening.research_nodes[opening.Progression.ASSEMBLY].cost
	_show_tile(sources[0], Start.SEAL, int(ready), false, "已安装" if ready else "维修位")
	if available:
		sources[0].add_theme_stylebox_override("panel", _picked)
	_show_tile(sources[1], PLATE, cost[PLATE], false, "板材消耗" if ready else "封存板材")
	_show_tile(sources[2], "porous_carrier", cost.porous_carrier, false, "载体消耗" if ready else "封存载体")
	process_state.text = "核心仓库    ·    多孔载体 ×%d" % opening.core.items.get("porous_carrier", 0) if ready else "维修时消耗封存板材和载体"
	delivery.text = "剩余密封件可用于设备装配" if ready else "封存材料由核心提供，无需采集"
	_quantity(available, 1, 1, "安装")
	for control in [minus, plus, maximum, amount]:
		control.hide()
	guidance.visible = not available
	if ready:
		route.text = "核心已修复    ·    供电 %.0f kW" % opening.power_state().available_kw
		detail.text = "消耗 1 个密封件    ·    背包余量 %d" % opening.bag.get(Start.SEAL, 0)
		guidance.text = "本次维修完成，设备装配尚未开放"
	elif available:
		route.text = "密封件    ·    背包  →  维修位"
		detail.text = "拖到维修位或点击安装    ·    供电 0 → %.0f kW" % opening.Integrated.BASE_KW
	else:
		route.text = "基地核心    ·    供电 0 kW"
		detail.text = "铁质残片 ×2  +  树脂 ×1  →  密封件 ×1"
		guidance.text = "Tab  打开随身合成" if opening.craft_limit() else "靠近残骸和树脂，按 F 采集"
	_keys.text = ("Enter  安装    " if available else "") + "Tab  随身合成    Esc  收起"


func _adjust(step: int) -> void:
	if not _core() and confirm.visible:
		quantity = clampi(quantity + step, 1, opening.craft_limit())
		_message = ""
		refresh()


func _select(slot: Panel) -> void:
	if slot not in carried:
		return
	selected = slot
	_message = ""
	refresh()


func _commit() -> void:
	if not visible or not confirm.visible:
		return
	var result := opening.repair() if _core() else opening.craft_seals(quantity)
	_reset()
	quantity = 1
	if result.ok:
		if not _core():
			_message = "密封件 ×%d 已放入背包" % result.amount
		transferred.emit()
	else:
		_message = result.reason
	refresh()


func _can_drag(slot: Panel) -> bool:
	return _core() and confirm.visible and slot in carried and slot.get_meta("item") == Start.SEAL


func _can_drop(point: Vector2) -> bool:
	return _held != null and _held == selected and _can_drag(_held) and _tile_rect(sources[0]).has_point(point)


func _drag_hint(landing: bool) -> void:
	# Only the socket accepts this drop. Keep its caption and status clear.
	_highlight()
	if landing:
		ghost.position = sources[0].global_position - global_position
	ghost.add_theme_stylebox_override("panel", _landing if landing else _picked)
	sources[0].add_theme_stylebox_override("panel", _picked)
	detail.text = "松开安装 1 个密封件" if landing else "请拖到「维修位」，其他位置松开无效"
	_keys.text = "Esc  取消拖动"
