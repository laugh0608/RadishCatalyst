extends Node3D

## M2-A free construction preview, directional rotation, transfer, recipe
## toggle, kit assembly and confirmed salvage for OperationsModel.
const OpsModel := preload("res://scripts/core/operations_model.gd")
const Integrated := preload("res://data/factory/integrated_rules.gd")

const BUILD_LIST := ["belt", "splitter", "merger", "power_junction", "collector", "refinery", "assembler", "storage"]
const DIRECTIONAL := ["belt", "splitter", "merger"]
const DIR_LABELS := ["东 →", "南 ↓", "西 ←", "北 ↑"]
const GOOD := Color(0.23, 0.97, 0.68, 0.55)
const BAD := Color(1.0, 0.24, 0.19, 0.62)

var model: OpsModel
var font: Font
var active := false
var selected_index := 0
var dir := 0
var cell := Vector2i(-10, 10)

var _preview_mesh: MeshInstance3D
var _preview_mat: StandardMaterial3D
var _arrow_mesh: MeshInstance3D
var _label: Label3D
var _pending_salvage_id := 0
var _pending_salvage_time := 0.0
var _last_status: Dictionary = {}


func _init(ops_model: OpsModel, typeface: Font) -> void:
	model = ops_model
	font = typeface
	visible = false
	_build_preview()


func selected_type() -> String:
	return BUILD_LIST[selected_index]


func toggle_build() -> void:
	if active:
		cancel()
	else:
		active = true
		visible = true
		cell = Vector2i(roundi(model.actor.x), roundi(model.actor.z) - 2)
		refresh()


func cancel() -> void:
	active = false
	visible = false


func select_device(index: int) -> void:
	selected_index = posmod(index, BUILD_LIST.size())
	if active:
		refresh()


func cycle_device(step: int) -> void:
	select_device(selected_index + step)


func rotate_preview() -> void:
	dir = (dir + 1) % 4
	if active:
		refresh()


func adjust(delta: Vector2i) -> void:
	if not active:
		return
	cell = Vector2i(clampi(cell.x + delta.x, -32, 31), clampi(cell.y + delta.y, -32, 31))
	refresh()


func point_at(camera: Camera3D, cursor: Vector2) -> bool:
	var hit: Variant = Plane(Vector3.UP, 0.0).intersects_ray(
		camera.project_ray_origin(cursor), camera.project_ray_normal(cursor)
	)
	if hit == null:
		return false
	var shape: Dictionary = model.CATALOG[selected_type()]
	var w: int = int(shape.w)
	var d: int = int(shape.d)
	cell = Vector2i(
		clampi(roundi(hit.x - w * 0.5), -32, 32 - w),
		clampi(roundi(hit.z - d * 0.5), -32, 32 - d)
	)
	refresh()
	return true


func commit_build() -> Dictionary:
	if not active:
		return model.failure("未开启自由建造")
	var type := selected_type()
	var d := dir if type in DIRECTIONAL else 0
	var result: Dictionary = model.place(type, cell, d, model.actor)
	refresh()
	return result


func refresh() -> void:
	if not active:
		return
	var type := selected_type()
	var shape: Dictionary = model.CATALOG[type]
	var w: float = float(shape.w)
	var d: float = float(shape.d)
	_last_status = model.placement(type, cell, model.actor)
	var ok := bool(_last_status.get("ok", false))
	_preview_mat.albedo_color = GOOD if ok else BAD
	var box := _preview_mesh.mesh as BoxMesh
	box.size = Vector3(w, 0.36, d)
	_preview_mesh.position = Vector3(cell.x + w * 0.5, 0.18, cell.y + d * 0.5)
	_arrow_mesh.visible = type in DIRECTIONAL
	if _arrow_mesh.visible:
		var facing: Vector2i = model.DIRS[dir]
		_arrow_mesh.position = Vector3(cell.x + 0.5 + facing.x * 0.32, 0.42, cell.y + 0.5 + facing.y * 0.32)
	_label.position = Vector3(cell.x + w * 0.5, 1.35, cell.y + d * 0.5)
	var count: int = int(model.kits.get(type, 0))
	var dir_note: String = (" · " + str(DIR_LABELS[dir])) if type in DIRECTIONAL else ""
	var reason: String = "" if ok else ("\n" + str(_last_status.get("reason", "不可放置")))
	_label.text = "%s（余 %d）%s%s" % [str(shape.name), count, dir_note, reason]


func tick(delta: float) -> void:
	if _pending_salvage_time > 0.0:
		_pending_salvage_time -= delta
		if _pending_salvage_time <= 0.0:
			_pending_salvage_id = 0


func interact_device(entity: Dictionary) -> Dictionary:
	if entity.is_empty():
		return model.failure("靠近设备后按 F 启停/查看，按 B 自由建造，按 O 开经营看板")
	if entity.type == Integrated.CORE:
		return model.success({"message": "核心库存：%s  ·  G 存取金属板 · K 装配当前构件(%s) · O 看板" % [
			model.Items.describe(model.core.items), str(model.CATALOG[selected_type()].name)]})
	if entity.type == "storage":
		return model.success({"message": "终端仓 #%d：%s  ·  G 存取金属板" % [int(entity.id), model.Items.describe(entity.items)]})
	if entity.type == model.Energy.GENERATOR:
		if model.seconds_left() <= 0.0 and not entity.enabled:
			return model.failure("发电机电芯已耗尽")
		var toggled: Dictionary = model.set_device_enabled(int(entity.id), not entity.enabled)
		if toggled.ok:
			return model.success({"message": "发电机已%s" % ("启动" if entity.enabled else "停用（保留剩余电芯）")})
		return toggled
	if entity.has("enabled"):
		var changed: Dictionary = model.set_device_enabled(int(entity.id), not entity.enabled)
		if changed.ok:
			var dev_name: String = str(model.CATALOG[entity.type].name)
			return model.success({"message": "%s #%d 已%s" % [dev_name, int(entity.id), "启动" if entity.enabled else "停机"]})
		return changed
	return model.success({"message": "%s #%d：%s" % [str(model.CATALOG[entity.type].name), int(entity.id), str(model.feedback(entity).label)]})


func quick_transfer(entity: Dictionary) -> Dictionary:
	if entity.is_empty():
		return model.failure("请靠近核心、终端仓或加工设备再按 G 存取金属板")
	var bag_plates: int = int(model.bag.get("metal_plate", 0))
	var putting := bag_plates > 0
	var result: Dictionary = model.transfer(int(entity.id), "metal_plate", putting, true)
	if not result.ok and putting:
		result = model.transfer(int(entity.id), "metal_plate", false, true)
		putting = false
	if result.ok:
		var verb := "存入" if putting else "取出"
		return model.success({"message": "已向 %s #%d %s金属板（背包现余 %d）" % [
			str(model.CATALOG[entity.type].name), int(entity.id), verb, int(model.bag.get("metal_plate", 0))]})
	return result


func toggle_recipe(entity: Dictionary) -> Dictionary:
	if entity.is_empty() or entity.type != "refinery":
		return model.failure("请靠近精炼炉再按 C 切换配方（直炼金属板 / 直接烧结载体）")
	var next_recipe := "direct_sintering" if entity.recipe_id == "direct_refining" else "direct_refining"
	var result: Dictionary = model.change_recipe(int(entity.id), next_recipe)
	if result.ok:
		return model.success({"message": "精炼炉 #%d 已切换为：%s" % [int(entity.id), str(model.recipes[next_recipe].name)]})
	return result


func assemble_selected() -> Dictionary:
	var type := selected_type()
	var result: Dictionary = model.assemble(type)
	if result.ok:
		return model.success({"message": "核心已装配 %s ×%d（现余 %d）" % [
			str(model.CATALOG[type].name), int(result.quantity), int(model.kits.get(type, 0))]})
	return result


func request_salvage(entity: Dictionary) -> Dictionary:
	if entity.is_empty():
		return model.failure("请靠近要回收的设备或传送带再按 X")
	var id: int = int(entity.id)
	var confirmed := _pending_salvage_id == id and _pending_salvage_time > 0.0
	if not confirmed:
		_pending_salvage_id = id
		_pending_salvage_time = 4.0
		return model.failure("再按一次 X 确认回收 %s #%d（物品退回背包）" % [str(model.CATALOG[entity.type].name), id])
	_pending_salvage_id = 0
	_pending_salvage_time = 0.0
	var result: Dictionary = model.salvage(id, true)
	if result.ok:
		return model.success({"message": "已回收 %s #%d" % [str(model.CATALOG[entity.type].name), id]})
	return result


func objective_text() -> String:
	if active:
		var shape: Dictionary = model.CATALOG[selected_type()]
		var kit_n: int = int(model.kits.get(selected_type(), 0))
		return "M2 自由建造  ·  %s（余 %d）  ·  1–8 / [ ] 切换  ·  R 转向  ·  左键/Enter 放置" % [str(shape.name), kit_n]
	return "M2 持续经营  ·  按 O 开经营观测看板对照瓶颈与前后收益  ·  按 B 自由建造调整产线"


func hint_text() -> String:
	return "O 经营看板 · B 建造(1–8/R转向) · F 启停 · G 存取板 · C 切炉配方 · K 核心装配 · X 回收 · F5 保存"


func inventory_text() -> String:
	var c: Dictionary = model.core.items
	return "M2 经营库存\n核心板材  %d\n核心载体  %d\n构件包  %d\n背包板材  %d\n当前构件  %s ×%d" % [
		int(c.get("metal_plate", 0)), int(c.get("porous_carrier", 0)),
		int(c.get("construction_pack", 0)), int(model.bag.get("metal_plate", 0)),
		str(model.CATALOG[selected_type()].name), int(model.kits.get(selected_type(), 0)),
	]


func power_text() -> String:
	var p: Dictionary = model.power_state()
	var spill_note := "\n弃能  %.0f kW" % float(p.spill_kw) if float(p.spill_kw) > 1e-6 else ""
	return "电网  ·  kW\n负载 %.0f   可用 %.0f\n实供 %.0f   缺口 %.0f%s\n电芯余  %d 芯 / %d 秒" % [
		float(p.request_kw), float(p.available_kw), float(p.supplied_kw), float(p.deficit_kw),
		spill_note, model.cells_remaining(), ceili(model.seconds_left()),
	]


func _build_preview() -> void:
	_preview_mesh = MeshInstance3D.new()
	_preview_mesh.mesh = BoxMesh.new()
	_preview_mat = StandardMaterial3D.new()
	_preview_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_preview_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_preview_mat.albedo_color = GOOD
	_preview_mesh.material_override = _preview_mat
	_preview_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_preview_mesh)

	_arrow_mesh = MeshInstance3D.new()
	var arrow_box := BoxMesh.new()
	arrow_box.size = Vector3(0.28, 0.16, 0.28)
	_arrow_mesh.mesh = arrow_box
	var arrow_mat := StandardMaterial3D.new()
	arrow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	arrow_mat.albedo_color = Color(0.98, 0.92, 0.45)
	_arrow_mesh.material_override = arrow_mat
	_arrow_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_arrow_mesh)

	_label = Label3D.new()
	_label.font = font
	_label.font_size = 48
	_label.outline_size = 10
	_label.no_depth_test = true
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(_label)
