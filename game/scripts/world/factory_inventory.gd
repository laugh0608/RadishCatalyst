extends "res://scripts/world/factory_inventory_view.gd"

signal transferred

const Journey := preload("res://scripts/world/factory_journey.gd")
const DRAG_DISTANCE := 7.0
var journey: Journey
var model: Line
var device_id := 0
var selected: Panel
var quantity := 0
var _start := Vector2.ZERO
var _landing_ready := false
var _held: Panel
var _message := ""
var _receipt := ""
var _viewport_size := Vector2i.ZERO
var _refresh_after := 0.0


func _init(goals: Journey, font: Font) -> void:
	journey = goals
	model = goals.model
	_build_view(font)
	close_button.pressed.connect(close)
	switch_button.pressed.connect(_switch)
	minus.pressed.connect(_adjust.bind(-1))
	plus.pressed.connect(_adjust.bind(1))
	maximum.pressed.connect(_adjust.bind(Line.PLATES))
	cancel.pressed.connect(_clear)
	confirm.pressed.connect(_commit)


func open(id := 0) -> void:
	device_id = id
	_reset()
	_viewport_size = get_window().size
	_layout(id == 0)
	show()
	model.actor.moving = false
	if id != 0:
		if _core() or model.bag.has(PLATE):
			selected = sources[0] if _core() else carried[0]
			quantity = _offer().get("limit", 0)
	refresh()


func close() -> void:
	_reset()
	device_id = 0
	hide()


func _reset() -> void:
	_stop_drag()
	selected = null
	quantity = 0
	_message = ""
	_receipt = ""


func _clear() -> void:
	_reset()
	refresh()


func _switch() -> void:
	if device_id == 0:
		return
	for unit in journey.inventory_targets():
		if unit.id != device_id:
			open(unit.id)
			return


func _core() -> bool:
	return device_id == model.core.id


func _putting() -> bool:
	return selected in carried


func _offer() -> Dictionary:
	return model.plate_offer(device_id, _putting())


func _process(delta: float) -> void:
	if not visible:
		return
	if _viewport_size != get_window().size:
		_stop_drag()
		_viewport_size = get_window().size
		_layout(device_id == 0)
		refresh()
	_refresh_after -= delta
	if _refresh_after <= 0:
		refresh()


func refresh() -> void:
	_refresh_after = 0.1
	var single := device_id == 0
	if not single:
		var nearby := journey.inventory_targets()
		if not nearby.any(func(unit: Dictionary) -> bool: return unit.id == device_id):
			close()
			return
		switch_button.visible = nearby.size() > 1
		switch_button.text = "Tab  组装机" if _core() else "Tab  核心"
		_device_stock()
	_bag_stock(single)
	_actions()
	guidance.visible = not single and not confirm.visible
	if guidance.visible:
		guidance.text = _next_action()
	if single:
		_keys.text = "↑ ↓  选择物品     ·     I / Esc  收起"
	elif confirm.visible:
		_keys.text = "↑ ↓  选择     ← →  数量     Enter  确认     Esc  关闭"
	else:
		_keys.text = "↑ ↓  选择物品     ·     F / Esc  返回现场"
	if ghost.visible:
		_drag_hint(_landing_ready)


func _bag_stock(single: bool) -> void:
	var contents := model.bag.keys()
	var count := Items.count(model.bag)
	capacity.text = "%d / %d" % [count, Line.BAG_CAPACITY]
	bag_note.text = "背包为空" if count == 0 else "已携带 %d 种物品" % contents.size()
	for i in carried.size():
		var item: String = contents[i] if i < contents.size() else ""
		var slot := carried[i]
		slot.visible = i < (5 if single or _compact else 3)
		_show_tile(slot, item, model.bag.get(item, 0), slot == selected and not item.is_empty())


func _next_action() -> String:
	if model.plates_fed() == Line.PLATES:
		return "板材已投齐，等两包入库后到核心装配"
	if model.bag.has(PLATE):
		if not _core():
			return "拖动背包里的金属板到「待加工板」继续投料"
		return "按 Tab 切到组装机投料" if switch_button.visible else "收起面板，带板去西侧组装机"
	if _core():
		return "选中仓库里的金属板，可按需领取" if model.core.items.has(PLATE) else "等待主炉送来金属板"
	return "按 Tab 切到核心补领板材" if switch_button.visible else "回到核心补领板材"


func _device_stock() -> void:
	var press := model.entity_at(Line.PRESS)
	var received: int = model.core.items.get(PACK, 0)
	var shipping := int(model.entity_at(Line.PACK_BELT).cargo == PACK)
	var remaining := model.plates_needed()
	device_name.text = "核心仓库" if _core() else "组装机"
	if _core():
		summary.text = "精炼炉扩建   /   还需领取 %d 块板" % remaining if remaining else "扩建用板已领齐"
		_show_tile(sources[0], PLATE, model.core.items.get(PLATE, 0), selected == sources[0])
		_show_tile(sources[1], PACK, received, selected == sources[1])
		_show_tile(sources[2], "", 0, false)
		_show_tile(sources[3], "", 0, false)
		process_state.text = "组装机已收板 %d / %d    ·    每包用 %d 块" % [model.plates_fed(), Line.PLATES, Line.PER_PACK]
	else:
		summary.text = "每包需 %d 块板 + 1 份载体   ·   %d 秒 / 批" % [Line.PER_PACK, model.recipes[press.recipe_id].seconds]
		_show_tile(sources[0], PLATE, press.input.get(PLATE, 0), selected == sources[0], "待加工板")
		_show_tile(sources[1], "porous_carrier", press.input.get("porous_carrier", 0), selected == sources[1], "自动进料")
		_show_tile(sources[2], PACK, press.output.get(PACK, 0), selected == sources[2], "东侧出料")
		_show_tile(sources[3], PACK, shipping, selected == sources[3], "在途")
		process_state.text = _production(press)
	delivery.text = "构件包自动回库   ·   已入库 %d / %d" % [received, Line.PACKS]
	if shipping > 0:
		delivery.text += "   ·   在途 %d" % shipping


func _production(press: Dictionary) -> String:
	if not press.output.is_empty():
		return "等待出口送出构件包"
	if not press.enabled:
		return "组装机停机"
	var state := model.feedback(press)
	if press.processing:
		if state.kind == "waiting":
			return "本批暂停   ·   " + state.power
		var seconds := ceili(model.recipes[press.recipe_id].seconds - press.progress)
		return "第 %d 批加工中   ·   已投 %d 块板   ·   余 %d 秒" % [
			model.completed_by_recipe.construction_assembly + 1, press.invested[PLATE], seconds]
	if model.completed_by_recipe.construction_assembly == Line.PACKS:
		return "加工完成，等待回库"
	var missing: int = Line.PER_PACK - press.input.get(PLATE, 0)
	if missing > 0:
		return "本批还缺 %d 块板   ·   %s" % [missing, "从背包拖板投料" if model.bag.has(PLATE) else "请到核心补领"]
	return "等待载体自动送入" if not press.input.has("porous_carrier") else state.label


func _actions() -> void:
	if selected == null:
		_quantity(false, 0, 0, "")
		route.text = _message
		detail.text = _receipt
		if _message.is_empty():
			if device_id == 0:
				route.text = "随身物品"
				detail.text = "靠近设备后按 F 交互"
			elif model.plates_fed() == Line.PLATES:
				route.text = "板材已投齐"
				detail.text = "可收起面板，组装和运输会继续"
			else:
				route.text = "扩建备料"
				detail.text = "将板材拖到对面栏，松手即可转移" if _core() else "每包用 2 块板，支持分次投料"
		return
	var item: String = selected.get_meta("item")
	if device_id == 0:
		_quantity(false, 0, 0, "")
		route.text = "%s × %d" % [Items.NAMES[item], model.bag[item]]
		detail.text = "每包用 2 块，共需 2 包" if item == PLATE and not model.has_catalyst_line() else "随身携带中   ·   仅可查看"
		return
	if item != PLATE or (not _core() and not _putting()):
		_quantity(false, 0, 0, "")
		route.text = Items.NAMES.get(item, item)
		detail.text = "构件包自动回库，在核心装配精炼炉" if item == PACK else "组装机自动处理，不能手动取出"
		return
	var offer := _offer()
	route.text = "金属板      " + ("核心仓库  →  背包" if not _putting() else ("背包  →  核心仓库" if _core() else "背包  →  组装机"))
	if not offer.ok:
		_quantity(false, 0, 0, "")
		detail.text = offer.reason
		return
	if quantity == 0:
		quantity = offer.limit
	var delta := quantity if _putting() else -quantity
	var stock: int = model.core.items.get(PLATE, 0) if _core() else model.plates_fed()
	var bag: int = model.bag.get(PLATE, 0)
	detail.text = "%s %d → %d     背包 %d → %d" % ["仓库" if _core() else "累计投板", stock, stock + delta, bag, bag - delta]
	detail.text += "     ·   拖到对面松手转移" if _core() else "     ·   拖到待加工板投料"
	var verb := "取到背包" if not _putting() else ("存回核心" if _core() else "投入组装机")
	_quantity(true, quantity, offer.limit, verb)


func _select(slot: Panel) -> void:
	if selected != slot:
		_reset()
		selected = slot
		refresh()


func _cycle(step: int) -> void:
	var choices: Array[Panel] = []
	for slot in tiles:
		if slot.is_visible_in_tree() and slot.get_meta("item") != "":
			choices.append(slot)
	if choices.is_empty():
		return
	var index := choices.find(selected)
	_select(choices[posmod(index + step, choices.size()) if index >= 0 else 0])


func _adjust(step: int) -> void:
	if confirm.visible:
		var offer := _offer()
		if offer.ok:
			quantity = clampi(quantity + step, 1, offer.limit)
		refresh()


func _commit() -> void:
	if not visible or selected == null or not confirm.visible or selected.get_meta("item") != PLATE:
		return
	var putting := _putting()
	var result := model.move_plates(device_id, putting, quantity)
	_reset()
	if result.ok:
		_message = "金属板 × %d   %s" % [result.amount, "已放入背包" if not putting else ("已存回核心" if _core() else "已投入组装机")]
		var stock: int = model.core.items.get(PLATE, 0) if _core() else model.plates_fed()
		_receipt = "%s %d    ·    背包余量 %d" % ["仓库余量" if _core() else "累计投板", stock, model.bag.get(PLATE, 0)]
		transferred.emit()
	else:
		_message = "未转移   ·   请重新选择"
		_receipt = result.reason
	refresh()


func cancel_drag() -> void:
	if _held != null:
		_stop_drag()
		refresh()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_MOUSE_EXIT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		cancel_drag()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed:
		if event.physical_keycode == KEY_F5:
			return
		get_viewport().set_input_as_handled()
		if event.echo:
			return
		if _held != null:
			if event.physical_keycode == KEY_ESCAPE:
				cancel_drag()
			return
		match event.physical_keycode:
			KEY_I, KEY_F, KEY_ESCAPE: close()
			KEY_TAB: _switch()
			KEY_LEFT: _adjust(-1)
			KEY_RIGHT: _adjust(1)
			KEY_UP: _cycle(-1)
			KEY_DOWN: _cycle(1)
			KEY_ENTER, KEY_KP_ENTER: _commit()
	elif event is InputEventMouseMotion and _held != null:
		get_viewport().set_input_as_handled()
		if (event.button_mask & MOUSE_BUTTON_MASK_LEFT) == 0:
			cancel_drag()
		elif event.position.distance_to(_start) >= DRAG_DISTANCE or ghost.visible:
			_drag(event.position)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_pick(event)
		elif _held != null:
			get_viewport().set_input_as_handled()
			var valid := ghost.visible and _can_drop(event.position)
			_stop_drag()
			if valid:
				_commit()
			else:
				refresh()


func _pick(event: InputEventMouseButton) -> void:
	for slot in tiles:
		if not slot.is_visible_in_tree() or not _tile_rect(slot).has_point(event.position):
			continue
		get_viewport().set_input_as_handled()
		if slot.get_meta("item") == "":
			return
		_select(slot)
		if _can_drag(slot):
			_start = event.position
			_held = slot
		return


func _can_drag(_slot: Panel) -> bool:
	return confirm.visible and (_core() or _putting())


func _can_drop(point: Vector2) -> bool:
	if _held == null or _held != selected or not confirm.visible:
		return false
	var destination := device if _putting() else backpack
	if not destination.get_global_rect().has_point(point):
		return false
	if not _core():
		# Only loose plates can be fed. The other machine slots show automatic flows.
		if not _putting():
			return false
		for slot in sources:
			if slot != sources[0] and _tile_rect(slot).has_point(point):
				return false
	for button in [switch_button, close_button]:
		if button.is_visible_in_tree() and button.get_global_rect().has_point(point):
			return false
	return true


func _drag(point: Vector2) -> void:
	var landing := _can_drop(point)
	_landing_ready = landing
	_highlight(device if _putting() else backpack, landing)
	ghost.show()
	ghost_count.text = str(quantity)
	var offset := Vector2(-48, -75) if _core() else Vector2(15, -68)
	ghost.position = point - global_position + offset
	_drag_hint(landing)


func _drag_hint(landing: bool) -> void:
	if _core():
		detail.text = ("松开放入" if landing else "拖到") + ("核心仓库" if _putting() else "背包") + "   ·   金属板 × %d" % quantity
		_keys.text = "松开鼠标  转移至高亮栏     ·     Esc  取消拖动"
	else:
		sources[0].add_theme_stylebox_override("panel", _picked)
		detail.text = ("松开投入组装机" if landing else "拖到「待加工板」") + "   ·   金属板 × %d" % quantity
		_keys.text = "松开鼠标  投料" if landing else "此处松开不会投料"
		_keys.text += "     ·     Esc  取消拖动"


func _stop_drag() -> void:
	_held = null
	ghost.hide()
	_highlight()
