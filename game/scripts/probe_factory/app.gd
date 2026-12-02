extends Control

signal return_requested
signal load_failed(reason: String)

const Model := preload("res://scripts/probe_factory/model.gd")
const View := preload("res://scripts/probe_factory/view.gd")
const Hud := preload("res://scripts/probe_factory/hud.gd")
const ActiveClock := preload("res://scripts/probe_factory/active_clock.gd")
const InteractionTarget := preload("res://scripts/probe_factory/interaction_target.gd")
const Guidance := preload("res://scripts/probe_factory/discovery_guidance.gd")
const MOVE_KEYS := {
	KEY_A: Vector2(-1, 0), KEY_LEFT: Vector2(-1, 0),
	KEY_D: Vector2(1, 0), KEY_RIGHT: Vector2(1, 0),
	KEY_W: Vector2(0, -1), KEY_UP: Vector2(0, -1),
	KEY_S: Vector2(0, 1), KEY_DOWN: Vector2(0, 1),
}
var model := Model.new()
var view := View.new()
var hud := Hud.new()
var actor: Dictionary
var store: RefCounted
var candidate := {}
var transient_review := false
var dirty := false
var dirty_elapsed := 0.0
var saved_active_usec := 0
var saved_revision := 0
var save_failed := false
var exit_intent := ""
var failure_dialog := ConfirmationDialog.new()
var unsaved_dialog := ConfirmationDialog.new()
var original_content_size := Vector2i.ZERO
var original_min_size := Vector2i.ZERO
var ui := {"build": true, "tool": "", "cell": Vector2i(-6, 0), "dir": 0, "selected": -1,
	"focus_device": -1, "focus_ready": false, "blocked": false, "interaction_kind": "",
	"power_from": 0, "power_hover": 0, "show_power_links": true, "paused": false, "stroke": Array([], TYPE_VECTOR2I, "", null),
	"stroke_target": null, "stroke_reuse": false, "stroke_valid": true, "mission": true, "waypoint": {}}
var keys := {}
var pointer := false
var pointer_start := Vector2.ZERO
var interaction_choice := -1
var mouse_position: Variant = null
var tab_pointer_origin := Vector2.ZERO
var focused := true
var ui_elapsed := 0.0
var initialized := false
var frame_samples: Array[float] = []
var simulation_samples: Array[float] = []
var sample_enabled := false
var last_frame_usec := 0
var production_clock := ActiveClock.new()
var engine_active_seconds := 0.0
var statistics_panel := preload("res://scripts/probe_factory/statistics_panel.gd").new()
var core_panel := preload("res://scripts/probe_factory/core_panel.gd").new()
var discovery_panel := preload("res://scripts/probe_factory/discovery_panel.gd").new()
var power_dialog := ConfirmationDialog.new()
var power_choices := OptionButton.new()
var power_description := Label.new()
var pending_salvage := -1
var pending_connections: Array = []
var save_samples: Array[Dictionary] = []
var replacement_preview_id := -1
var replacement_preview_tool := ""


func _ready() -> void:
	get_window().title = "异星催化 · 基地核心复核" if transient_review else "异星催化 · 工厂世界"
	ui.transient_review = transient_review
	original_content_size = get_window().content_scale_size
	original_min_size = get_window().min_size
	actor = model.actor
	get_tree().auto_accept_quit = false
	get_window().content_scale_size = Vector2i(1440, 900)
	get_window().min_size = Vector2i(1100, 720)
	view.world_model = model
	add_child(hud)
	hud.subviewport.add_child(view)
	if not view.prepared:
		load_failed.emit(view.resource_error if not view.resource_error.is_empty() else "工厂视图未能完整重建。")
		return
	hud.action.connect(_action)
	get_window().focus_exited.connect(_focus_lost)
	get_window().focus_entered.connect(_focus_gained)
	get_window().mouse_exited.connect(func(): mouse_position = null; _stop_pointer())
	core_panel.theme = hud.theme
	add_child(core_panel)
	core_panel.closed.connect(_refresh)
	core_panel.pause_requested.connect(func(): _set_paused(not ui.paused))
	if transient_review:
		hud.announce("基地核心复核 · 进度保留在本次会话。")
	elif Model.DiscoveryRules.Integrated.matches_supply(model.supply_id):
		hud.announce("在目标面板定位铁矿，准备首条产线。" if model.completed_by_recipe.direct_refining == 0
			else "在目标面板查看当前工厂进度。")
	else:
		hud.announce("从青色矿点开始，选择采集器放下第一台设备。")
	_refresh()
	view.draw(model, actor, ui)
	hud.sync_sample(view, model, ui)
	_build_save_dialogs()
	_build_power_dialog()
	discovery_panel.theme = hud.theme
	add_child(discovery_panel)
	discovery_panel.visibility_changed.connect(_capture_active_time)
	discovery_panel.mine_location_requested.connect(_locate_mine_goal)
	discovery_panel.device_action.connect(_device_action)
	discovery_panel.closed.connect(_refresh)
	statistics_panel.theme = hud.theme
	add_child(statistics_panel)
	statistics_panel.locate_requested.connect(_locate_statistics_device)
	statistics_panel.pause_requested.connect(func(): _set_paused(not ui.paused))
	if not candidate.is_empty():
		var accepted: Dictionary = store.accept(candidate)
		if not accepted.ok:
			initialized = false
			load_failed.emit(accepted.reason)
			return
		if accepted.has("recovered_from"):
			hud.announce("已从备份恢复：" + accepted.recovered_from.get_file())
		elif accepted.get("upgraded_admission", false):
			hud.announce("已升级物品准入口，原 V4 存档已独立备份。")
		elif accepted.get("upgraded_routing", false):
			hud.announce("已升级分流与汇合，原档已独立备份。")
		elif accepted.get("upgraded_automatic", false):
			hud.announce("已启用范围自动供电；升级前进度已独立备份。")
	if store != null and not store.last_warning.is_empty():
		hud.announce(store.last_warning)
	saved_revision = model.revision
	initialized = true
	focused = get_window().has_focus()
	production_clock.start(Time.get_ticks_usec(), _producing())
	last_frame_usec = production_clock.last_usec


func _process(delta: float) -> void:
	if not initialized:
		return
	var frame_usec := Time.get_ticks_usec()
	var frame_interval_ms := (frame_usec - last_frame_usec) / 1000.0 if last_frame_usec > 0 else 0.0
	last_frame_usec = frame_usec
	_capture_active_time(frame_usec)
	var dt := delta
	if _producing():
		var before := Time.get_ticks_usec()
		engine_active_seconds += delta
		model.advance(0, 8)
		if sample_enabled:
			simulation_samples.append((Time.get_ticks_usec() - before) / 1000.0)
		if not statistics_panel.visible and not discovery_panel.visible and not core_panel.visible:
			_movement(minf(dt, 0.06))
		else:
			actor.moving = false
	else:
		actor.moving = false
	if sample_enabled and focused:
		frame_samples.append(frame_interval_ms)
	_tick_save(frame_interval_ms / 1000.0)
	view.follow_actor(actor)
	hud.sync_markers(view, model, ui)
	if _sync_focus():
		hud.refresh(model, actor, ui, focused)
	ui_elapsed += delta
	if ui_elapsed >= 0.12:
		_refresh()
		ui_elapsed = 0
	if statistics_panel.visible:
		statistics_panel.status.text = "  已暂停" if ui.paused else "  后台生产中" if not focused else "  生产继续运行"
	view.draw(model, actor, ui)
	hud.sync_sample(view, model, ui)
	hud.sync_passage_prompt(view, ui)


func _movement(dt: float) -> void:
	var input := Vector2.ZERO
	for key in keys:
		input += MOVE_KEYS[key]
	var angle := deg_to_rad(view.yaw)
	var direction := Vector2(input.x * cos(angle) + input.y * sin(angle), -input.x * sin(angle) + input.y * cos(angle))
	if input != Vector2.ZERO:
		view.inspection_target = null
	# Mouse selection never supplies a movement destination.
	actor.target = null
	model.move_actor(actor, direction.x, direction.y, dt)


func _focus_lost() -> void:
	focused = false
	_capture_active_time()
	_stop_pointer()
	keys.clear()
	actor.target = null
	actor.moving = false


func _focus_gained() -> void:
	focused = true
	_capture_active_time()


func _producing() -> bool:
	return initialized and not ui.paused and not failure_dialog.visible and not unsaved_dialog.visible and not power_dialog.visible and not discovery_panel.pauses_production()


func _capture_active_time(now_usec: int = -1) -> void:
	if not initialized:
		return
	production_clock.sample(Time.get_ticks_usec() if now_usec < 0 else now_usec, _producing())
	# 状态切换 / 保存时只归集余量；固定步仍在活动帧按预算处理。
	model.advance(production_clock.consume(), 0)


func _set_paused(paused: bool) -> void:
	ui.paused = paused
	_capture_active_time()
	if paused:
		_stop_pointer()
		keys.clear()
		actor.target = null


func _sync_replacement_direction() -> void:
	var replacement := model.placement_replacement(ui.tool, ui.cell)
	var id: int = replacement.get("id", -1)
	if id != replacement_preview_id or ui.tool != replacement_preview_tool:
		if id != -1:
			ui.dir = model.placement_direction(ui.tool, ui.cell)
		replacement_preview_id = id
		replacement_preview_tool = ui.tool


func _refresh() -> void:
	_sync_replacement_direction()
	_sync_focus()
	if ui.waypoint.get("mine", false):
		var goal := Guidance.foundation_mine_goal(model)
		if hud.notice.text == ui.waypoint.next and goal.next != ui.waypoint.next:
			hud.announce(goal.next)
		ui.waypoint = goal.merged({"mine": true})
	elif ui.waypoint.has("goal_step"):
		var guide := Guidance.integrated_location(model)
		if ui.waypoint.goal_step != guide.get("goal_step") or ui.waypoint.point != guide.get("point"):
			_clear_waypoint()
		elif ui.waypoint.next != guide.next:
			if hud.notice.text == ui.waypoint.next:
				hud.announce(guide.next)
			ui.waypoint = guide
	discovery_panel.sync_session(ui.paused, focused)
	if core_panel.visible:
		core_panel.refresh(ui.paused)
	hud.refresh(model, actor, ui, focused)
	hud.sync_waypoint(model, actor, ui, view.yaw)


func _sync_focus() -> bool:
	var before := [ui.focus_device, ui.focus_ready, ui.interaction_kind, ui.get("interaction_index", -1), ui.get("interaction_count", 0), ui.blocked]
	ui.blocked = core_panel.visible or discovery_panel.visible or statistics_panel.visible or failure_dialog.visible or unsaved_dialog.visible or power_dialog.visible
	ui.panel_device = discovery_panel.selected if discovery_panel.visible and discovery_panel.device_only else -1
	if core_panel.visible:
		ui.panel_device = model.core.id
	var target := _interaction_target()
	ui.focus_device = target.get("id", -1) if target.get("kind", "") == "device" else -1
	ui.focus_ready = target.get("ready", false)
	ui.interaction_kind = target.get("kind", "")
	ui.interaction_count = target.get("count", 0)
	ui.interaction_index = target.get("index", -1)
	return before != [ui.focus_device, ui.focus_ready, ui.interaction_kind, ui.interaction_index, ui.interaction_count, ui.blocked]


func _clear_waypoint() -> void:
	if ui.waypoint.has("goal_step") and hud.notice.text == ui.waypoint.next:
		hud.announce("")
	ui.waypoint = {}


func _stop_pointer() -> void:
	pointer = false
	ui.stroke.clear()
	ui.stroke_target = null
	ui.stroke_reuse = false
	ui.stroke_valid = true
	ui.power_from = 0
	ui.power_hover = 0


func _choose(type: String) -> void:
	replacement_preview_id = -1
	_stop_pointer()
	ui.build = true
	ui.tool = type
	ui.selected = -1
	ui.cell = Model.REFERENCE.get(type, Vector2i(-12, -5))
	if type == "collector" and model.has_method("power_state"):
		ui.cell = Vector2i(-20, -1)
	actor.target = null
	hud.announce("拖到入口箭头可接带；也可从已有带末端拖向下游。R 转向，Esc 取消。" if type == "belt" else "移动鼠标选择落位，点击放置；也可在下方 X / Z 精确调整。")


func _commit() -> void:
	if ui.tool.is_empty():
		return
	_sync_replacement_direction()
	var result := model.place(ui.tool, ui.cell, ui.dir, actor)
	if not result.ok:
		hud.announce(result.reason, true)
		return
	var e: Dictionary = result.entity
	if result.has("replaced_belt"):
		var recovered: String = model.Items.describe(result.recovered_items)
		hud.announce("已替换为%s，返还传送带 ×1%s" % [Model.CATALOG[e.type].name,
			"。" if result.recovered_items.is_empty() else "；物料已回收至背包：" + recovered])
	else:
		hud.announce(Model.CATALOG[e.type].name + "已放置。")
	if e.type == "belt":
		ui.cell = Vector2i(e.x, e.z) + Model.DIRS[ui.dir]
	else:
		ui.tool = ""
		ui.selected = e.id


func _cancel() -> void:
	if ui.power_from != 0:
		_stop_pointer()
		hud.announce("已取消接线。")
	elif pointer:
		_stop_pointer()
		hud.announce("已取消本次拖动铺带。")
	elif not ui.tool.is_empty():
		ui.tool = ""
		hud.announce("已取消放置。")
	elif ui.selected != -1:
		ui.selected = -1
	elif ui.build:
		ui.build = false
		hud.announce("观察模式：WASD 移动，点击设备查看。")


func _turn() -> void:
	_sync_replacement_direction()
	if ui.tool in ["belt", "splitter", "merger", "admission_gate", Model.DiscoveryRules.Integrated.Timed.TYPE]:
		ui.dir = (ui.dir + 1) % 4
	elif ui.selected != -1:
		var result := model.rotate(ui.selected)
		hud.announce("物流构件已转向。" if result.ok else result.reason, not result.ok)


func _action(name: String, value: Variant) -> void:
	if core_panel.visible:
		return
	if Model.DiscoveryRules.Integrated.matches_supply(model.supply_id) and model.kits.has(name) and not model.device_unlocked(name):
		return
	if Model.CATALOG.has(name) and model.kits.has(name):
		_choose(name)
	else:
		match name:
			"assemble":
				if not Model.DiscoveryRules.Integrated.matches_supply(model.supply_id) and model.has_method("assemble") and not model.assembly_costs.is_empty():
					var result: Dictionary = model.assemble(hud.assembly_target.get_selected_metadata())
					if result.ok: _choose(result.type)
					hud.announce("已装配 %s ×%d，构件已入库存；选择格位放置。" % [Model.CATALOG[result.type].name, result.quantity] if result.ok else result.reason, not result.ok)
			"guide_action": _guide_action()
			"clear_waypoint": _clear_waypoint()
			"power_links": ui.show_power_links = not ui.show_power_links
			"quota_gate": _locate_statistics_device(int(value))
			"inventory":
				if model.has_method("power_state"):
					_stop_pointer()
					keys.clear()
					actor.target = null
					discovery_panel.show_inventory(model)
					_capture_active_time()
			"sample": _pick_sample()
			"interact": _interact()
			"power_connect":
				_stop_pointer()
				ui.tool = ""
				ui.power_from = ui.selected
				hud.announce("点击目标节点 / 用电设备接线；Esc 或右键取消。")
			"device_toggle":
				var e := model.by_id(ui.selected)
				if model.has_method("set_device_enabled") and not e.is_empty():
					var result: Dictionary = model.set_device_enabled(e.id, not e.enabled)
					hud.announce("设备已恢复运行。" if result.ok and e.enabled else "设备已停机，库存、进度与物流保留。" if result.ok else result.reason, not result.ok)
			"power_toggle":
				var e := model.by_id(ui.selected)
				if e.get("type", "") == "power_source":
					var result: Dictionary = model.set_source_enabled(e.id, not e.enabled)
					hud.announce("电源状态已更新。" if result.ok else result.reason, not result.ok)
			"power_disconnect": _show_power_connections()
			"build":
				_stop_pointer()
				ui.build = not ui.build
				ui.tool = ""
			"place": _commit()
			"cancel": _cancel()
			"rotate", "rotate_selected": _turn()
			"close_inspector": ui.selected = -1
			"cell_x": ui.cell.x = value
			"cell_z": ui.cell.y = value
			"mission": ui.mission = not ui.mission
			"pause": _set_paused(not ui.paused)
			"help": hud.help_panel.visible = not hud.help_panel.visible
			"save": _save_now()
			"return": _request_exit("return")
			"salvage":
				var result := model.salvage(ui.selected)
				if result.ok:
					ui.selected = -1
					hud.announce("已回收%s及货物：%s" % [Model.CATALOG[result.type].name, preload("res://scripts/probe_factory/items.gd").describe(result.items)] if model.has_method("power_state") else "已回收%s、%d 晶体、%d 催化剂。" % [Model.CATALOG[result.type].name, result.items.crystal, result.items.catalyst])
				elif result.get("needs_confirmation", false):
					pending_salvage = ui.selected
					pending_connections = result.connections
					power_choices.hide()
					power_description.text = result.reason + "\n连接（节点 → 节点 / 设备 ID）：" + str(result.connections)
					power_dialog.popup_centered(Vector2i(560, 200))
				else:
					hud.announce(result.reason, true)
			"statistics", "pack_statistics":
				_stop_pointer()
				keys.clear()
				actor.target = null
				statistics_panel.show_for(model, "construction_pack" if name == "pack_statistics" else "")
			"device": _open_device(ui.selected)
			"discovery":
				_stop_pointer()
				keys.clear()
				actor.target = null
				discovery_panel.show_for(model)
				_capture_active_time()
			"deposit":
				var result := model.deposit(ui.selected)
				hud.announce("已投入 %d 件回收物品。" % result.amount if result.ok else result.reason, not result.ok)
			"camera_left": view.yaw -= 15
			"camera_right": view.yaw += 15
			"zoom_out": view.adjust_zoom(-1)
			"zoom_in": view.adjust_zoom(1)
	view.sync_camera()
	_refresh()


func _interaction_target() -> Dictionary:
	if not initialized or not model.has_method("power_state") or ui.blocked or not ui.tool.is_empty() or ui.power_from != 0:
		return {}
	var target := InteractionTarget.resolve(model, interaction_choice)
	if interaction_choice != -1:
		if target.id == interaction_choice: return target
		interaction_choice = -1
		return target
	if mouse_position != null:
		var screen = hud.world_point(mouse_position)
		if screen != null:
			var id := _pointer_hit(mouse_position, screen)
			if id != -1:
				var nearby := InteractionTarget.candidates(model)
				var index := nearby.find_custom(func(t): return t.id == id)
				if index == -1 and InteractionTarget.PASSAGES.has(target.kind):
					return target
				return {"kind": "device", "id": id, "ready": model.near_entity(model.by_id(id)), "count": nearby.size(), "index": index}
			if view.hit_sample(screen):
				return {"kind": "sample", "id": 0, "ready": model.near_sample(), "count": 0, "index": -1}
	return target


func _pointer_hit(position: Vector2, screen: Vector2) -> int:
	var marker := hud.admission_markers.hit(position)
	return marker if marker != -1 and not model.by_id(marker).is_empty() else view.hit(screen)


func _cycle_interaction() -> void:
	var nearby := InteractionTarget.candidates(model)
	if nearby.is_empty(): return
	var target := _interaction_target()
	var index := nearby.find_custom(func(t): return t.id == target.get("id", -1))
	interaction_choice = nearby[(index + 1) % nearby.size()].id
	tab_pointer_origin = mouse_position if mouse_position != null else get_global_mouse_position()
	_refresh()


func _interact() -> void:
	var target := _interaction_target()
	if target.get("kind", "") == "device":
		_open_device(target.id)
	elif target.get("kind", "") == "sample":
		_pick_sample()
	elif InteractionTarget.PASSAGES.has(target.get("kind", "")):
		_action("discovery", null)
		return
	_refresh()


func _open_device(id: int) -> void:
	var e := model.by_id(id)
	if e.is_empty():
		return
	ui.selected = id
	if not model.near_entity(e):
		hud.announce("%s #%d：请走到两格内操作；Tab 可切换附近目标。" % [Model.CATALOG[e.type].name, id])
		return
	_stop_pointer()
	ui.tool = ""
	keys.clear()
	actor.target = null
	actor.moving = false
	if e.type == Model.DiscoveryRules.Integrated.CORE:
		core_panel.open(model)
	else:
		discovery_panel.show_device(model, id, view.assets.get(e.type))
	_capture_active_time()


func _device_action(name: String, id: int) -> void:
	var e := model.by_id(id)
	if e.is_empty() or not model.near_entity(e):
		discovery_panel.close_panel()
		hud.announce("设备已不可交互，请重新走近。", true)
		return
	ui.selected = id
	if name == "power_connect":
		discovery_panel.close_panel()
	_action(name, null)
	if discovery_panel.visible:
		if name in ["device_toggle", "power_toggle", "rotate_selected", "salvage"] and not power_dialog.visible:
			discovery_panel.result_label.text = hud.notice.text
			discovery_panel.result_label.add_theme_color_override("font_color", hud.notice.get_theme_color("font_color"))
		discovery_panel.refresh()


func _pick_sample() -> void:
	if not model.has_method("near_sample") or not ui.tool.is_empty() or ui.power_from != 0:
		return
	actor.target = null
	var result: Dictionary = model.survey_sample(true)
	hud.announce("已拾取矿壳样本，可在反应器中选择矿壳试制。" if result.ok else result.reason, not result.ok)
	_refresh()


func _click_sample() -> void:
	if model.near_sample():
		_pick_sample()
	else:
		hud.announce("样本在两格外；请用 WASD 走近，再按 F 或点击拾取。", true)


func _preview(cell: Vector2i, screen: Vector2) -> void:
	var inlet := view.belt_inlet(screen, cell)
	var aim: Vector2i = inlet.get("dock", cell)
	var destination: Vector2i = inlet.get("target", cell)
	ui.cell = aim
	ui.stroke_target = null
	ui.stroke_valid = true
	if ui.stroke.is_empty() and model.entity_at(aim).get("type", "") == "belt":
		ui.stroke.append(aim)
		ui.stroke_reuse = true
	var result := model.extend_path(ui.stroke, aim, int(ui.stroke_reuse))
	ui.stroke = result.path
	if inlet.is_empty() or (not ui.stroke.is_empty() and ui.stroke.back() == aim):
		var dock := model.belt_dock_status(ui.stroke, destination)
		if dock.ok or dock.get("conflict", false):
			ui.stroke_target = destination
		if dock.get("conflict", false):
			ui.stroke_valid = false
			hud.announce(dock.reason, true)
			return
	if ui.stroke_reuse and (ui.stroke.size() > 1 or ui.stroke_target != null):
		var dir := Model.path_directions(ui.stroke, ui.dir, ui.stroke_target)[0]
		var join := model.belt_join_status(model.entity_at(ui.stroke[0]), dir)
		ui.stroke_valid = join.ok
		if not join.ok:
			hud.announce(join.reason, true)
			return
	if ui.stroke_target != null:
		hud.announce("松开接通 · 需新增 %d 段传送带" % (ui.stroke.size() - int(ui.stroke_reuse)))
	elif ui.stroke_reuse and ui.stroke.size() == 1 and result.ok:
		hud.announce("从这段传送带拖向下游，或点击相邻设备的入口箭头。")
	else:
		hud.announce("预览 %d 段 · 松开铺设，回拖缩短，Esc 取消" % (ui.stroke.size() - int(ui.stroke_reuse)) if result.ok else result.reason, not result.ok)


func _input(event: InputEvent) -> void:
	# Keep the pointer current while a panel owns input, so closing it cannot
	# restore the stale pre-panel hover target.
	if initialized and event is InputEventMouse:
		mouse_position = event.position
		if event is InputEventMouseMotion and interaction_choice != -1 and event.position.distance_to(tab_pointer_origin) >= 4:
			interaction_choice = -1
	if not initialized or statistics_panel.visible or failure_dialog.visible or unsaved_dialog.visible or power_dialog.visible or discovery_panel.visible or core_panel.visible:
		return
	if event is InputEventKey:
		if not event.pressed:
			keys.erase(event.physical_keycode)
		elif not event.echo and event.physical_keycode == KEY_TAB and model.has_method("power_state") and ui.tool.is_empty() and ui.power_from == 0 and not pointer:
			_cycle_interaction()
			get_viewport().set_input_as_handled()
		return
	if not event is InputEventMouse:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
		_cancel()
		return
	var screen = hud.world_point(event.position)
	if screen == null:
		if pointer:
			_stop_pointer()
			hud.announce("已离开场地，本次铺带预览已取消。")
		return
	var point = view.ground(screen)
	if point == null:
		return
	var cell := Vector2i(floori(point.x), floori(point.z))
	if ui.power_from != 0:
		var hit := view.hit(screen)
		ui.power_hover = hit if hit != -1 else model.entity_at(cell).get("id", 0)
		var valid: Dictionary = Model.success() if ui.power_hover == 0 else model.Grid.connection(model, ui.power_from, ui.power_hover)
		if ui.power_hover != 0:
			hud.announce("距离 %.1f 格 · 点击接线" % valid.distance if valid.ok else valid.reason, not valid.ok)
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			var result: Dictionary = model.connect_power(ui.power_from, ui.power_hover)
			hud.announce("已连接。可继续选择目标；Esc 结束。" if result.ok else result.reason, not result.ok)
		_refresh()
		return
	if event is InputEventMouseMotion:
		if not ui.tool.is_empty():
			ui.cell = cell
			if pointer and ui.tool == "belt":
				if not event.button_mask & MOUSE_BUTTON_MASK_LEFT:
					_stop_pointer()
				else:
					_preview(cell, screen)
			_refresh()
	elif event is InputEventMouseButton:
		if event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN] and event.pressed:
			_action("zoom_in" if event.button_index == MOUSE_BUTTON_WHEEL_UP else "zoom_out", null)
			return
		if event.button_index != MOUSE_BUTTON_LEFT:
			return
		if event.pressed:
			interaction_choice = -1
			# Release precision-field focus so movement/shortcuts work from the field.
			var owner := get_viewport().gui_get_focus_owner()
			if owner:
				owner.release_focus()
			pointer = true
			pointer_start = event.position
			actor.target = null
			if ui.tool == "belt":
				ui.cell = cell
				ui.stroke.clear()
				_preview(cell, screen)
		elif pointer:
			if ui.tool == "belt":
				_preview(cell, screen)
				var path: Array[Vector2i] = ui.stroke.duplicate()
				var target = ui.stroke_target
				var reuse: bool = ui.stroke_reuse
				_stop_pointer()
				var result := model.place_path(path, ui.dir, target, reuse)
				var message := "传送带已接通。" if target != null else "已铺设 %d 段传送带。" % result.get("entities", []).size()
				hud.announce(message if result.ok else result.reason, not result.ok)
			else:
				_stop_pointer()
				if pointer_start.distance_to(event.position) > 8:
					return
				if not ui.tool.is_empty():
					ui.cell = cell
					_commit()
				else:
					var id := _pointer_hit(event.position, screen)
					if id == -1 and view.hit_sample(screen):
						ui.selected = -1
						_click_sample()
						_refresh()
						return
					ui.selected = id
					if ui.selected != -1 and model.has_method("power_state"):
						_open_device(ui.selected)
		_refresh()


func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo or statistics_panel.visible or failure_dialog.visible or unsaved_dialog.visible or power_dialog.visible or discovery_panel.visible or core_panel.visible:
		return
	if event.physical_keycode == KEY_ESCAPE:
		_cancel()
		_refresh()
		return
	if MOVE_KEYS.has(event.physical_keycode):
		keys[event.physical_keycode] = true
		return
	if pointer:
		return
	match event.physical_keycode:
		KEY_F: _interact()
		KEY_I: _action("inventory", null)
		KEY_1: _action("collector", null)
		KEY_2: _action("refinery" if Model.DiscoveryRules.Integrated.matches_supply(model.supply_id) else "reactor", null)
		KEY_3: _action("storage", null)
		KEY_4: _action("belt", null)
		KEY_B: _action("build", null)
		KEY_R: _action("rotate", null)
		KEY_Q: _action("camera_left", null)
		KEY_E: _action("camera_right", null)
		KEY_ENTER: _action("place", null)


func _build_save_dialogs() -> void:
	failure_dialog.title = "保存未完成"
	failure_dialog.ok_button_text = "重试保存"
	failure_dialog.cancel_button_text = "取消退出 / 留在世界"
	failure_dialog.confirmed.connect(_retry_save)
	failure_dialog.canceled.connect(func(): exit_intent = "")
	failure_dialog.add_button("不保存退出…", true, "discard")
	failure_dialog.custom_action.connect(func(_name): unsaved_dialog.popup_centered(Vector2i(480, 180)))
	add_child(failure_dialog)
	unsaved_dialog.title = "确认放弃未保存进度"
	unsaved_dialog.dialog_text = "本次未保存的改动将丢失。确认退出？"
	unsaved_dialog.ok_button_text = "确认不保存退出"
	unsaved_dialog.cancel_button_text = "返回"
	unsaved_dialog.confirmed.connect(func(): _finish_exit())
	# 二次确认属于失败对话框，避免两个独占弹窗同时竞争根窗口。
	failure_dialog.add_child(unsaved_dialog)


func _tick_save(delta: float) -> void:
	if store == null or not initialized:
		return
	if model.revision != saved_revision or actor.moving:
		dirty = true
	var periodic_elapsed := (production_clock.active_usec - saved_active_usec) / 1000000.0
	if dirty:
		dirty_elapsed += delta
	if not save_failed and (dirty_elapsed >= 2.0 or periodic_elapsed >= 30.0):
		_save_now(false)


func _save_now(notify_success := true) -> bool:
	if store == null:
		return false
	_capture_active_time()
	var save_begin := Time.get_ticks_usec()
	var result: Dictionary = store.save(model)
	if sample_enabled:
		save_samples.append({"at_usec": save_begin, "duration_ms": (Time.get_ticks_usec() - save_begin) / 1000.0, "ok": result.ok})
	if not result.ok:
		save_failed = true
		dirty = true
		_set_paused(true)
		failure_dialog.dialog_text = result.reason + "\n当前进度仍保留在内存，可重试保存。"
		failure_dialog.popup_centered(Vector2i(550, 220))
		hud.announce(result.reason, true)
		return false
	save_failed = false
	dirty = false
	dirty_elapsed = 0
	saved_active_usec = production_clock.active_usec
	saved_revision = model.revision
	if notify_success or not result.warning.is_empty():
		hud.announce("已保存 · " + store.world_name if result.warning.is_empty() else result.warning)
	return true


func _request_exit(intent: String) -> void:
	exit_intent = intent
	_set_paused(true)
	if transient_review or _save_now():
		_finish_exit()


func _retry_save() -> void:
	if _save_now() and not exit_intent.is_empty():
		_finish_exit()


func _finish_exit() -> void:
	if store != null:
		var result: Dictionary = store.release()
		if not result.ok:
			hud.announce(result.reason, true)
			return
	initialized = false
	if exit_intent == "quit":
		get_tree().quit()
	else:
		return_requested.emit()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and initialized:
		_request_exit("quit")


func _exit_tree() -> void:
	keys.clear()
	if store != null:
		store.release()
	get_window().content_scale_size = original_content_size
	get_window().min_size = original_min_size
	get_tree().auto_accept_quit = true


func _build_power_dialog() -> void:
	power_dialog.title = "电力连接"
	power_dialog.ok_button_text = "确认"
	power_dialog.cancel_button_text = "取消"
	add_child(power_dialog)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 16)
	power_dialog.add_child(content)
	power_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	power_description.custom_minimum_size = Vector2(520, 60)
	content.add_child(power_description)
	power_choices.custom_minimum_size = Vector2(450, 40)
	content.add_child(power_choices)
	power_dialog.confirmed.connect(func():
		var result: Dictionary
		if pending_salvage != -1:
			# Revalidate the displayed connection set before destructive confirmation.
			if model.connections(pending_salvage) != pending_connections:
				hud.announce("连接已变化，请重新确认回收。", true)
				return
			result = model.call("salvage", pending_salvage, true)
			if result.ok:
				ui.selected = -1
		else:
			var pair: Array = pending_connections[power_choices.selected]
			result = model.disconnect_power(pair[0], pair[1])
		hud.announce("连接已更新。" if result.ok else result.reason, not result.ok)
		_refresh())


func _show_power_connections() -> void:
	pending_salvage = -1
	pending_connections = model.connections(ui.selected)
	if pending_connections.is_empty():
		return
	_stop_pointer()
	power_choices.clear()
	for pair in pending_connections:
		power_choices.add_item("节点 #%d — 节点 / 设备 #%d" % pair)
	power_choices.show()
	power_description.text = "选择要断开的连接。设备保留，停电不退还已用电量。"
	power_dialog.popup_centered(Vector2i(560, 220))


func _locate_statistics_device(id: int) -> void:
	var entity := model.by_id(id)
	if entity.is_empty():
		hud.announce("设备已经拆除。", true)
		return
	_stop_pointer()
	keys.clear()
	actor.target = null
	ui.tool = ""
	ui.selected = id
	var center: Vector2 = model.Grid.center(entity)
	view.inspection_target = Vector3(center.x, 0.25, center.y)
	statistics_panel.hide()
	_refresh()
	hud.announce("已定位设备 #%d；人物未移动，行走后恢复跟随。" % id)


func _locate_mine_goal() -> void:
	var goal := Guidance.foundation_mine_goal(model)
	if goal.is_empty(): return
	if discovery_panel.visible:
		discovery_panel.close_panel()
	_apply_guide_action(goal.merged({"mine": true}))
	_refresh()


func _guide_action() -> void:
	if not model.has_method("power_state"):
		return
	# Re-evaluate at activation: production or removal may have changed the next step.
	if ui.waypoint.get("mine", false):
		_locate_mine_goal()
	else:
		_apply_guide_action(Guidance.current(model))


func _apply_guide_action(step: Dictionary) -> void:
	if step.is_empty():
		return
	match step.action:
		"build":
			_choose(step.tool)
			if step.has("cell"):
				ui.cell = step.cell
		"device":
			_locate_statistics_device(step.target_id)
			var e := model.by_id(step.target_id)
			if model.near_entity(e):
				_action("device", null)
		"location":
			_stop_pointer()
			keys.clear()
			actor.target = null
			ui.tool = ""
			ui.selected = -1
			if Model.DiscoveryRules.Integrated.matches_supply(model.supply_id):
				view.inspection_target = null
				ui.waypoint = step
			else:
				view.inspection_target = Vector3(step.point.x, 0.25, step.point.y)
		"statistics", "discovery": _action(step.action, null)
	hud.announce(step.next)
