extends RefCounted

## The five-step journey stays complete. Its optional follow-up has no
## acknowledgement flag, and selecting an ore never changes the world.
const Line := preload("res://scripts/core/first_run_model.gd")
const Chemistry := Line.Catalyst
const Step := Chemistry.Step
const PassageJourney := preload("res://scripts/world/slice_passage_journey.gd")
const Phase := PassageJourney.Phase

var model: Line
var line: Chemistry
var passage: PassageJourney
var step := Step.LOCKED
var ore := Chemistry.SOUTH


func _init(factory: Line) -> void:
	model = factory
	passage = PassageJourney.new(model)
	line = passage.order.line


func refresh() -> void:
	step = line.step()
	passage.phase = passage.order.step() if step == Step.RUNNING else Phase.LOCKED
	if step > Step.COLLECTOR:
		ore = line.mine()


func select_mine(north: bool) -> void:
	if step == Step.COLLECTOR:
		ore = Chemistry.NORTH if north else Chemistry.SOUTH


func can_preview() -> bool:
	return step in [Step.OFFER, Step.COLLECTOR, Step.REACTOR, Step.STORE] or passage.phase in [Phase.OFFER, Phase.BUILD]


func confirmation() -> bool:
	return step == Step.OFFER or passage.phase == Phase.OFFER


func sliding() -> bool:
	return step == Step.REACTOR or passage.phase == Phase.BUILD


func first_x() -> int:
	return passage.order.first_site().x if passage.phase == Phase.BUILD else Chemistry.first_site(ore).x


func last_x() -> int:
	return passage.order.last_site().x if passage.phase == Phase.BUILD else Chemistry.last_site(ore).x


func confirmation_status() -> Dictionary:
	return passage.order.refit_status() if passage.phase == Phase.OFFER else line.claim_status()


func build_status(device: String, cell: Vector2i) -> Dictionary:
	if passage.phase == Phase.BUILD:
		return passage.order.build_status(cell)
	return line.build_status(device, cell)


func commit(device: String, cell: Vector2i) -> Dictionary:
	if step == Step.OFFER:
		return line.claim()
	match passage.phase:
		Phase.OFFER: return passage.order.refit()
		Phase.BUILD: return passage.order.build(cell)
	return line.build(device, cell)


func target() -> Dictionary:
	match step:
		Step.OFFER: return model.entity_at(Line.TERMINAL)
		Step.SAMPLE: return Chemistry.footprint("power_junction", Vector2i(Line.DiscoveryRules.SAMPLE))
		Step.RESEARCH: return model.core
		Step.COLLECTOR: return Chemistry.footprint("collector", ore)
		Step.REACTOR:
			var site := Chemistry.first_site(ore)
			site.x = clampi(roundi(model.actor.x - 1.5), site.x, Chemistry.last_site(ore).x)
			return Chemistry.footprint("reactor", site)
		Step.INPUT, Step.OUTPUT: return line.reactor()
		Step.STORE: return Chemistry.footprint("storage", Chemistry.STORES[ore])
		Step.RUNNING: return passage.target()
	return {}


func in_range() -> bool:
	if step == Step.RUNNING:
		return passage.in_range()
	if step == Step.SAMPLE:
		return model.near_sample()
	return model.near_entity(target())


func objective() -> String:
	match step:
		Step.SAMPLE: return "样本工艺   ·   到外矿道入口按 F 取矿壳样本"
		Step.RESEARCH: return "样本已取得   ·   回核心按 F 用北仓板材研究"
		Step.COLLECTOR:
			return "选晶矿   ·   ↑ 靠北线（%d 段带）   ↓ 靠核心（%d 段带）" % [
				Chemistry.belt_cost(Chemistry.NORTH), Chemistry.belt_cost(Chemistry.SOUTH)]
		Step.REACTOR: return "在晶矿东侧按 B   ·   选择反应器位置"
		Step.INPUT: return "到反应器旁按 F   ·   接通西侧晶体进料带"
		Step.STORE: return "在东侧仓位按 B   ·   安装催化剂仓"
		Step.OUTPUT: return "回反应器按 F   ·   接通东侧催化剂出料带"
		Step.SHIP:
			if model.completed_by_recipe.basic_catalyst > 0:
				return "催化剂运输中   ·   等待首份到达专仓"
			return "基础催化剂   ·   2 份晶体制成 1 份催化剂"
		Step.RUNNING: return passage.objective()
	return ""


func guidance(bearing: String) -> String:
	match step:
		Step.OFFER:
			return "可选   ·   北仓按 B 领板，研究催化剂" + ("   " + bearing if not bearing.is_empty() else "")
		Step.COLLECTOR:
			var route := "已选%s附近的晶矿" % ("北线" if ore == Chemistry.NORTH else "核心")
			return route + "   ·   " + ("按 B 预览采集器" if bearing.is_empty() else "向" + bearing)
		Step.SHIP: return _production_text()
		Step.RUNNING: return passage.guidance(bearing)
	return bearing


func _production_text() -> String:
	var unit := line.reactor()
	var power: Dictionary = model.power_state().devices[unit.id]
	if power.request_kw > 0 and power.fraction < 1:
		return model.feedback(unit).label
	if unit.processing:
		if step == Step.SHIP and model.completed_by_recipe.basic_catalyst > 0:
			return "下一批剩余 %d 秒" % ceili(model.recipes.basic_catalyst.seconds - unit.progress)
		return "反应中   ·   本批剩余 %d 秒" % ceili(model.recipes.basic_catalyst.seconds - unit.progress)
	if not unit.output.is_empty():
		return "反应器等待出料"
	return "反应器进料   ·   晶体 %d / 2" % unit.input.get("crystal", 0)


func inventory() -> String:
	if step == Step.RUNNING and passage.phase > Phase.OFFER:
		return passage.inventory()
	var rows := PackedStringArray(["核心板材  %d" % model.core.items.get("metal_plate", 0), "北仓板材  %d" % model.shipped()])
	if step <= Step.RESEARCH:
		rows.append("背包板材  %d / %d" % [model.bag.get("metal_plate", 0), Chemistry.PLATES])
		rows.append("矿壳样本  %d / 1" % model.bag.get("crust_sample", 0))
	else:
		rows.append("样本工艺  已研究")
		if step < Step.SHIP:
			rows.append("传送带  %d 段" % model.kits.belt)
		if step >= Step.INPUT:
			rows.append("反应器晶体  %d / 2" % line.reactor().input.get("crystal", 0))
			rows.append("已制催化剂  %d" % model.completed_by_recipe.basic_catalyst)
			rows.append("催化剂入仓  %d" % line.received())
	return "\n".join(rows)


func action() -> String:
	match step:
		Step.RUNNING: return passage.action()
		Step.OFFER:
			if model.shipped() < Chemistry.PLATES:
				return "北仓板材  %d / %d   ·   F 查看库存" % [model.shipped(), Chemistry.PLATES]
			return "B 查看领板说明   ·   F 查看北仓"
		Step.SAMPLE: return "F  拾取矿壳样本"
		Step.RESEARCH: return "F  研究样本工艺   ·   消耗背包板材 ×%d" % Chemistry.PLATES
		Step.COLLECTOR: return "B  预览晶矿采集器"
		Step.REACTOR: return "B  预览反应器"
		Step.INPUT, Step.OUTPUT:
			return "F  接通%s   ·   消耗 %d 段传送带" % ["进料" if step == Step.INPUT else "出料", line.next_belt().size()]
		Step.STORE: return "B  预览催化剂仓"
	return ""


func interact() -> Dictionary:
	match step:
		Step.RUNNING: return passage.interact()
		Step.SAMPLE: return model.survey_sample(true)
		Step.RESEARCH: return model.research(Line.Progression.SAMPLE)
		Step.INPUT, Step.OUTPUT: return line.connect_belt(step == Step.OUTPUT)
	return model.failure("请按 B 预览后确认")


func preview_title() -> String:
	match passage.phase:
		Phase.OFFER: return "改装制剂机   ·   1 个闲置粉碎机构件换 1 个反应器构件"
		Phase.BUILD: return "制剂机选址   ·   移动鼠标或按 ← →"
	match step:
		Step.OFFER: return "开启样本工艺   ·   从北仓领取 %d 块金属板" % Chemistry.PLATES
		Step.COLLECTOR: return "晶矿采集器   ·   确认后选定" + ("北线" if ore == Chemistry.NORTH else "核心") + "附近的晶矿"
		Step.REACTOR: return "反应器选址   ·   移动鼠标或按 ← →"
		Step.STORE: return "催化剂仓   ·   在反应器东侧接收成品"
	return ""


func preview_hint(cell: Vector2i) -> String:
	match passage.phase:
		Phase.OFFER: return "保留原线   ·   改装后再保存，旧版无法打开新进度"
		Phase.BUILD: return "耗反应器构件 1 个   ·   手动取放，无需接带"
	match step:
		Step.OFFER: return "领取后再保存，旧版将无法打开新进度"
		Step.COLLECTOR: return "耗采集器 1 台   ·   全线还需 %d 段带" % Chemistry.belt_cost(ore)
		Step.REACTOR:
			return "耗反应器 1 台   ·   进料 %d 段，出料 %d 段" % [
				Chemistry.path(ore, cell, false).size(), Chemistry.path(ore, cell, true).size()]
		Step.STORE: return "耗仓库 1 座   ·   只收催化剂"
	return ""
