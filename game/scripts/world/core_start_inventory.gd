extends "res://scripts/world/slice_inventory.gd"

## The core keeps its repair receipt until the player explicitly opens
## assembly. Repeating a repair gesture must never spend another seal.
const Opening := preload("res://scripts/core/core_start_model.gd")
var opening: Opening
var _repair_page_open := false
var _join := Label.new()
var _arrow := Label.new()
var _frame := Label.new()
var _collector := Label.new()


func _init(goals: Journey, font: Font) -> void:
	super(goals, font)
	opening = goals.model
	ghost_icon.texture = ICONS[Start.SEAL]
	_label(device, _join, 24, SOFT, "＋")
	_label(device, _arrow, 26, SOFT, "→")
	_label(sources[0], _frame, 22, INK)
	_label(sources[2], _collector, 22, TEAL)
	for status in [_frame, _collector]:
		status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_rect(status, 0, 0, 96, 96)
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
	_repair_page_open = _core() and not opening.core.repaired
	_reset()
	quantity = 1
	_viewport_size = get_window().size
	_layout(false)
	show()
	opening.actor.moving = false
	refresh()


func _switch() -> void:
	if switch_button.visible:
		open(opening.core.id if not _core() or _to_assembly() else 0)


func _to_assembly() -> bool:
	return _repair_page_open and opening.core.repaired and opening.bag.has(Start.SEAL)


func _clear() -> void:
	close()


func refresh() -> void:
	_refresh_after = 0.1
	var near := opening.near_entity(opening.core)
	if _core() and not near:
		close()
		return
	switch_button.visible = near
	if _core():
		switch_button.text = "Tab  装配" if _to_assembly() else "Tab  合成"
	elif not opening.core.repaired:
		switch_button.text = "Tab  维修"
	else:
		switch_button.text = "Tab  核心" if opening.collector_assembled() else "Tab  装配"
	_join.visible = not _repair_page_open
	_arrow.visible = not _repair_page_open
	_frame.visible = _core() and not _repair_page_open
	_collector.visible = _frame.visible
	_bag_stock(false)
	if _repair_page_open:
		_repair_page()
	elif _core():
		_assembly_page()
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
		if opening.crafted == Start.FRAMES.size() + 1:
			detail.text = "起步材料已全部制成密封件"
		if opening.collector_assembled():
			guidance.text = "采集器已装配，剩余材料可保留"
		elif opening.bag.has(Start.SEAL):
			var action := "装配采集器" if opening.core.repaired else "维修"
			guidance.text = ("按 Tab " if switch_button.visible else "靠近核心按 F ") + action
	var switch_hint := switch_button.text + "    " if switch_button.visible else ""
	_keys.text = ("← →  数量    Enter  合成    " if limit else "") + switch_hint + "Esc  收起"


func panel_objective() -> String:
	if opening.core.repaired:
		if opening.collector_assembled():
			if not opening.entity_at(Line.MINE).is_empty():
				return "采集器已安装    ·    收起面板查看西北铁矿"
			return "采集器已装配    ·    " + ("前往西北铁矿" if opening.grid_installed() else "收起面板，在核心旁按 B 配电")
		if opening.bag.has(Start.SEAL):
			if _core() and not _repair_page_open:
				return "核心装配    ·    确认制作第一台采集器"
			return "密封件已备好    ·    " + ("按 Tab 转到装配" if switch_button.visible else "回到核心旁按 F 装配")
		if opening.craft_limit():
			return "装配采集器还需 1 个密封件    ·    " + ("按 Tab 随身合成" if _core() else "确认合成")
		return "装配采集器还需 1 个密封件    ·    收起面板，采集缺少的材料"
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
	_core_action(available, "安装")
	if ready:
		route.text = "核心已修复    ·    供电 %.0f kW" % opening.power_state().available_kw
		detail.text = "消耗 1 个密封件    ·    背包余量 %d" % opening.bag.get(Start.SEAL, 0)
		if _to_assembly():
			guidance.text = "按 Tab 查看采集器机架和装配用料"
		elif opening.craft_limit():
			guidance.text = "按 Tab 合成 1 个密封件，再按 Tab 装配"
		else:
			guidance.text = "采齐材料后，按 I 合成密封件"
	elif available:
		var seals: int = opening.bag[Start.SEAL]
		route.text = "密封件    ·    背包 %d → %d    维修位 0 → 1" % [seals, seals - 1]
		detail.text = "拖到维修位或点击安装    ·    供电 0 → %.0f kW" % opening.Integrated.BASE_KW
	else:
		route.text = "基地核心    ·    供电 0 kW"
		detail.text = "铁质残片 ×2  +  树脂 ×1  →  密封件 ×1"
		guidance.text = "Tab  打开随身合成" if opening.craft_limit() else "靠近残骸和树脂，按 F 采集"


func _core_action(available: bool, action: String) -> void:
	_quantity(available, 1, 1, action)
	for control in [minus, plus, maximum, amount]:
		control.hide()
	guidance.visible = not available
	_keys.text = ("Enter  " + action + "    " if available else "") + switch_button.text + "    Esc  收起"


func _assembly_page() -> void:
	var offer := opening.assembly_offer()
	var assembled := opening.collector_assembled()
	var placed := not opening.entity_at(Line.MINE).is_empty()
	var seals: int = opening.bag.get(Start.SEAL, 0)
	device_name.text = "核心装配"
	summary.text = "机架 ×1  +  密封件 ×1  →  采集器 ×1"
	# Frame and machine are states of one allocation, never transferable stacks.
	_show_tile(sources[0], "", 0, false, "专用机架")
	_frame.text = "已用" if assembled else "封存"
	_show_tile(sources[1], Start.SEAL, seals, false, "背包密封件")
	_show_tile(sources[2], "", 0, false, "采集器")
	_collector.text = "已安装" if placed else ("待放置" if assembled else "待装配")
	process_state.text = "供电 %.0f kW    ·    核心仓库  多孔载体 ×%d" % [
		opening.power_state().available_kw, opening.core.items.get("porous_carrier", 0)]
	delivery.text = "构件栏    ·    待放置采集器 ×%d" % int(assembled and not placed)
	_core_action(offer.ok, "装配采集器")
	if assembled:
		route.text = "采集器已安装在西北铁矿" if placed else "采集器 ×1 已放入构件栏"
		detail.text = "装配已用机架 ×1、密封件 ×1    ·    密封件余量 %d" % seals
		if placed:
			guidance.text = "到西北铁矿查看采集器出口"
		elif opening.grid_installed():
			guidance.text = "前往西北铁矿，在矿床旁按 B 安装"
		else:
			guidance.text = "收起面板，在核心旁按 B 预览配电线路"
	else:
		route.text = "装配采集器    ·    成品进入构件栏"
		if offer.ok:
			detail.text = "机架 1 → 0    密封件 %d → %d    待放置 0 → 1" % [seals, seals - 1]
		else:
			detail.text = offer.reason
			guidance.text = "按 Tab 合成密封件" if opening.craft_limit() else "采齐残片和树脂，再按 I 合成"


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
	var result: Dictionary
	if _repair_page_open:
		result = opening.repair()
	elif _core():
		result = opening.assemble_collector()
	else:
		result = opening.craft_seals(quantity)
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
	return _repair_page_open and confirm.visible and slot in carried and slot.get_meta("item") == Start.SEAL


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
