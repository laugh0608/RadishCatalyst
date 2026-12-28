extends "res://scripts/world/factory_inventory.gd"

signal handoff_requested

## Pin the quoted frame until the player explicitly changes pages. Repeated
## confirmation must never spend another seal on the next machine.
const Opening := preload("res://scripts/core/core_start_model.gd")
enum Page { CRAFT, REPAIR, ASSEMBLY, STOCK }
var opening: Opening
var _page := Page.CRAFT
var _quoted_frame := ""
var _join := Label.new()
var _arrow := Label.new()
var _frame := Label.new()
var _machine := Label.new()


func _init(goals: Journey, font: Font) -> void:
	super(goals, font)
	opening = goals.model
	ghost_icon.texture = ICONS[Start.SEAL]
	_label(device, _join, 24, SOFT, "＋")
	_label(device, _arrow, 26, SOFT, "→")
	_label(sources[0], _frame, 22, INK)
	_label(sources[2], _machine, 22, TEAL)
	for status in [_frame, _machine]:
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
	if id == 0:
		_show_page(Page.CRAFT, 0)
	elif id == opening.core.id and opening.near_entity(opening.core):
		if not opening.core.repaired:
			_show_page(Page.REPAIR, id)
		else:
			_show_page(Page.STOCK if opening.next_frame().is_empty() else Page.ASSEMBLY, id)


func _show_page(page: Page, id: int) -> void:
	# A backpack quote must not target the core or move the camera there.
	var frame := opening.next_frame() if page == Page.ASSEMBLY else ""
	if page == Page.ASSEMBLY and frame.is_empty():
		return
	device_id = id
	_page = page
	_quoted_frame = frame
	_reset()
	quantity = 1
	_viewport_size = get_window().size
	_layout(false)
	show()
	opening.actor.moving = false
	refresh()


func _switch() -> void:
	if not switch_button.visible:
		return
	if _to_assembly():
		_show_page(Page.ASSEMBLY, device_id)
	elif _page == Page.CRAFT:
		open(opening.core.id)
	else:
		open()


func _to_assembly() -> bool:
	if opening.next_frame().is_empty():
		return false
	if _page == Page.CRAFT:
		return true
	return opening.bag.has(Start.SEAL) and (_page == Page.REPAIR or opening.frame_assembled(_quoted_frame))


func _clear() -> void:
	close()


func refresh() -> void:
	_refresh_after = 0.1
	var near := opening.near_entity(opening.core)
	if _core() and not near:
		close()
		return
	var assembly := _to_assembly()
	switch_button.visible = near or assembly or _page == Page.ASSEMBLY
	if assembly:
		switch_button.text = "Tab  装配"
	elif _page == Page.CRAFT:
		switch_button.text = "Tab  核心" if opening.core.repaired else "Tab  维修"
	else:
		switch_button.text = "Tab  合成"
	_join.visible = _page in [Page.CRAFT, Page.ASSEMBLY]
	_arrow.visible = _join.visible
	_frame.visible = _page == Page.ASSEMBLY
	_machine.visible = _page in [Page.ASSEMBLY, Page.STOCK]
	_bag_stock(false)
	match _page:
		Page.CRAFT: _craft_page()
		Page.REPAIR: _repair_page()
		Page.ASSEMBLY: _assembly_page()
		Page.STOCK: _stock_page()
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
		detail.text = "再做 1 个还缺 " + "、".join(missing)
		guidance.text = "靠近残骸或树脂，按 F 采集"
		if opening.crafted == Start.FRAMES.size() + 1:
			detail.text = "起步材料已全部制成密封件"
		var next := opening.next_frame()
		if opening.core.repaired and next.is_empty():
			guidance.text = "起步设备已全部装配" if opening.frame_assembled("assembler") else "安装主炉后，可随身装配组装机"
		elif opening.bag.has(Start.SEAL):
			var action := "装配" + str(Start.FRAME_NAMES[next]) if opening.core.repaired else "维修"
			guidance.text = ("按 Tab " if switch_button.visible else "靠近核心按 F ") + action
	var switch_hint := switch_button.text + "    " if switch_button.visible else ""
	_keys.text = ("← →  数量    Enter  合成    " if limit else "") + switch_hint + "Esc  收起"


func panel_objective() -> String:
	if opening.core.repaired:
		if _page == Page.ASSEMBLY and opening.frame_assembled(_quoted_frame):
			return "%s已装配    ·    收起面板继续施工" % Start.FRAME_NAMES[_quoted_frame]
		var next := opening.next_frame()
		if next.is_empty():
			if _page == Page.STOCK:
				return "确认送出载体    ·    取板另行操作" if confirm.visible else "核心仓库    ·    仅查看库存"
			if opening.frame_assembled("assembler"):
				return "起步设备已全部装配    ·    查看随身物品"
			return "组装机需 1 个密封件    ·    安装主炉后可随身装配"
		var machine: String = Start.FRAME_NAMES[next]
		if next == "refinery" and not opening.grid_installed() and _core() and opening.bag.has(Start.SEAL):
			return "可先装配主炉    ·    或收起面板按 B 配电"
		if opening.bag.has(Start.SEAL):
			if _page == Page.ASSEMBLY:
				return device_name.text + "    ·    确认装配" + machine
			return "密封件已备好    ·    按 Tab 装配" + machine
		if opening.craft_limit():
			return "装配%s还需 1 个密封件    ·    " % machine + ("确认合成" if _page == Page.CRAFT else "按 Tab 随身合成")
		return "装配%s还需 1 个密封件    ·    收起面板采集原料" % machine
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
	_single_action(available, "安装")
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


func _single_action(available: bool, action: String) -> void:
	_quantity(available, 1, 1, action)
	for control in [minus, plus, maximum, amount]:
		control.hide()
	guidance.visible = not available
	_keys.text = ("Enter  " + action + "    " if available else "") + switch_button.text + "    Esc  收起"


func _stock_text() -> String:
	return "核心仓库  ·  金属板 ×%d  ·  多孔载体 ×%d" % [
		opening.core.items.get(PLATE, 0), opening.core.items.get("porous_carrier", 0)]


func _pending_frames() -> String:
	var pending := PackedStringArray()
	if opening.collector_assembled() and opening.entity_at(Line.MINE).is_empty():
		pending.append("采集器 ×1")
	for type in ["refinery", "assembler"]:
		if opening.kits[type] > 0:
			pending.append("%s ×1" % Start.FRAME_NAMES[type])
	return "构件栏  ·  待放置  " + ("、".join(pending) if not pending.is_empty() else "无")


func _stock_page() -> void:
	var has_press := opening.frame_assembled("assembler")
	var installed := not opening.entity_at(Line.PRESS).is_empty()
	var offer := opening.handoff_offer()
	device_name.text = "核心仓库"
	summary.text = "起步产线已接通    ·    组装机待料" if offer.ok else "查看库存    ·    尚未送出载体"
	_show_tile(sources[0], PLATE, opening.core.items.get(PLATE, 0), false)
	_show_tile(sources[1], "porous_carrier", opening.core.items.get("porous_carrier", 0), false)
	_show_tile(sources[2], "", 0, false, "组装机" if has_press else "主炉")
	_machine.text = "已安装" if installed else "待放置"
	process_state.text = _stock_text()
	delivery.text = _pending_frames() if not installed else "基础供电  %.0f kW" % opening.power_state().available_kw
	_single_action(offer.ok, "送出载体")
	if not offer.ok:
		route.text = "自产板回库"
		detail.text = "入库后计入库存，带上与炉内的板材单独计算"
		guidance.text = offer.reason
		return
	confirm.text = "送出载体 × %d" % Line.PACKS
	route.text = "多孔载体 ×%d    ·    核心西口 → 组装机" % Line.PACKS
	detail.text = "确认后沿传送带自动送出，金属板留在仓库"
	delivery.text = "金属板已入库，启动输送后可取板" if opening.line_complete() else "首板尚未入库，可先启动载体输送"


func show_handoff_error(reason: String) -> void:
	_message = "未启动输送    ·    " + reason
	refresh()


func _assembly_page() -> void:
	var machine: String = Start.FRAME_NAMES[_quoted_frame]
	var offer := opening.frame_offer(_quoted_frame)
	var assembled := opening.frame_assembled(_quoted_frame)
	var seals: int = opening.bag.get(Start.SEAL, 0)
	device_name.text = "核心装配" if _core() else "随身装配"
	summary.text = "机架 ×1  +  密封件 ×1  →  %s ×1" % machine
	# Frame and machine are states of one allocation, never transferable stacks.
	_show_tile(sources[0], "", 0, false, "专用机架")
	_frame.text = "已用" if assembled else "可用"
	_show_tile(sources[1], Start.SEAL, seals, false, "背包密封件")
	_show_tile(sources[2], "", 0, false, machine)
	_machine.text = "待放置" if assembled else "待装配"
	process_state.text = "核心已解锁机架    ·    每种限 1 副"
	delivery.text = _pending_frames()
	_single_action(offer.ok, "装配" + machine)
	if assembled:
		route.text = "%s ×1 已放入构件栏" % machine
		detail.text = "装配已用机架 ×1、密封件 ×1    ·    密封件余量 %d" % seals
		guidance.text = _assembly_hint()
	else:
		route.text = "装配%s    ·    成品进入构件栏" % machine
		if offer.ok:
			detail.text = "机架 1 → 0    密封件 %d → %d    待放置 0 → 1" % [seals, seals - 1]
		else:
			detail.text = offer.reason
			guidance.text = "按 Tab 合成密封件" if opening.craft_limit() else "采齐残片和树脂，再按 I 合成"


func _assembly_hint() -> String:
	if _quoted_frame == "collector":
		var grid := "按 B 配电" if opening.near_entity(opening.core) else "回核心按 B 配电"
		if _to_assembly():
			return "Tab 再装配主炉，或收起后" + grid
		if opening.craft_limit():
			return "Tab 合成密封件备主炉，或收起后" + grid
		return "收起后%s，稍后可随身装配主炉" % grid
	if _quoted_frame == "assembler":
		if opening.entity_at(Line.RETURN_HEAD).is_empty():
			return "先在主炉旁按 B 铺出板干线，再去核心西侧安装"
		return "前往核心西侧机位，按 B 安装组装机"
	if not opening.grid_installed():
		return "在核心旁按 B 配电，再到西北铁矿安装采集器"
	if opening.entity_at(Line.MINE).is_empty():
		return "前往西北铁矿，安装采集器后再建主炉"
	if opening.entity_at(Line.FORK).is_empty():
		return "出矿后先到分流处按 B 铺矿带，再去安装主炉"
	return "收起面板，前往主炉机位按 B 安装"


func _adjust(step: int) -> void:
	if _page == Page.CRAFT and confirm.visible:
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
	match _page:
		Page.REPAIR: result = opening.repair()
		Page.STOCK:
			handoff_requested.emit()
			return
		Page.ASSEMBLY: result = opening.assemble_frame(_quoted_frame)
		Page.CRAFT: result = opening.craft_seals(quantity)
	_reset()
	quantity = 1
	if result.ok:
		if _page == Page.CRAFT:
			_message = "密封件 ×%d 已放入背包" % result.amount
		transferred.emit()
	else:
		_message = result.reason
	refresh()


func _can_drag(slot: Panel) -> bool:
	return _page == Page.REPAIR and confirm.visible and slot in carried and slot.get_meta("item") == Start.SEAL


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
