extends RefCounted

## The marker may point to the mouth of the tunnel. Actions always check
## the final destination, so a waypoint can never spend or grant items.
const Line := preload("res://scripts/core/first_run_model.gd")
const Passage := Line.Passage
const Phase := Passage.Step
const Chemistry := Line.Catalyst
const WEST := Passage.GATE + Vector2i.LEFT
const EAST := Passage.GATE + Vector2i(4, 0)

var model: Line
var order: Passage
var phase := Phase.LOCKED


func _init(factory: Line) -> void:
	model = factory
	order = Passage.new(model)


func target() -> Dictionary:
	match phase:
		Phase.OFFER: return model.core
		Phase.BUILD:
			var site := order.first_site()
			site.x = clampi(roundi(model.actor.x - 1.5), site.x, order.last_site().x)
			return Chemistry.footprint("reactor", site)
		Phase.PICKUP: return order.line.warehouse()
		Phase.OPEN: return Chemistry.footprint("power_junction", WEST)
		Phase.HARVEST:
			if model.actor.x < Passage.GATE.x and absf(model.actor.z) > 1.6:
				return Chemistry.footprint("power_junction", WEST)
			if model.actor.x < EAST.x:
				return Chemistry.footprint("power_junction", EAST)
			return Chemistry.footprint("power_junction", Passage.DEPOSIT)
		Phase.FEED, Phase.WORK, Phase.COLLECT:
			if model.actor.x >= EAST.x and absf(model.actor.z) > 1.6:
				return Chemistry.footprint("power_junction", EAST)
			if model.actor.x >= WEST.x + 0.6:
				return Chemistry.footprint("power_junction", WEST)
			return order.machine()
	return {}


func in_range() -> bool:
	match phase:
		Phase.OPEN: return model.near_passage("outer")
		Phase.HARVEST: return order.at_deposit()
		Phase.FEED, Phase.WORK, Phase.COLLECT: return model.near_entity(order.machine())
	return model.near_entity(target())


func objective() -> String:
	var rich: bool = model.discovery.passages.outer
	match phase:
		Phase.OFFER:
			if order.line.received() >= 200:
				return "催化剂仓已满   ·   已收 200 份"
			return "化工线已投产   ·   催化剂入仓 %d 份   ·   F5 保存" % order.line.received()
		Phase.BUILD: return "在催化剂仓旁按 B   ·   选择制剂机位置"
		Phase.PICKUP:
			if order.pickup_amount() == 0:
				return "等专仓凑齐 2 份催化剂   ·   现有 %d 份" % order.line.received()
			return "到催化剂仓按 F 领料   ·   每批 2 份"
		Phase.FEED:
			if rich: return "带富集晶体回制剂机   ·   按 F 投料"
			if model.discovery.trial_completed: return "回制剂机按 F   ·   每批 2 份催化剂"
			return "到制剂机按 F 试制   ·   样本和 2 份催化剂"
		Phase.WORK:
			if rich: return "正在加工富集晶体   ·   产出 3 份催化剂"
			if not model.discovery.trial_completed: return "正在试制首份解壳剂"
			return "正在制作解壳剂   ·   第 %d / %d 批" % [model.bag.get("crust_solvent", 0) + 1, Passage.DOSES]
		Phase.COLLECT:
			if rich: return "富晶加工完成   ·   到制剂机按 F 取催化剂"
			return "到制剂机按 F 取解壳剂" + ("   ·   同时投入下一批" if order.can_continue() else "")
		Phase.OPEN: return "带齐 4 份解壳剂   ·   到外矿道西口按 F 开路"
		Phase.HARVEST:
			if order.at_deposit(): return "找到富集晶体   ·   按 F 采集"
			return "外矿道已通   ·   穿过入口寻找紫色富晶"
		Phase.COMPLETE: return "富晶加工完成   ·   3 份催化剂已放入背包"
	return ""


func guidance(bearing: String) -> String:
	var detail := ""
	match phase:
		Phase.OFFER: detail = "可选   ·   回核心按 B 改装制剂机，开通外矿道"
		Phase.BUILD: detail = "北线晶矿旁" if order.line.mine() == Chemistry.NORTH else "核心西北侧"
		Phase.PICKUP, Phase.WORK: detail = _status()
		Phase.HARVEST, Phase.FEED:
			var goal := target()
			if goal.type == "power_junction" and goal.x in [WEST.x, EAST.x]:
				var entry := WEST if phase == Phase.HARVEST else EAST
				detail = "先对准通道入口" if goal.x == entry.x else "穿过通道"
		Phase.COMPLETE: detail = "原化工线保留   ·   F5 保存"
	if detail.is_empty(): return bearing
	return detail if bearing.is_empty() else detail + "   ·   " + bearing


func _status() -> String:
	var unit := order.machine()
	if not unit.output.is_empty():
		return "制剂机有 1 份解壳剂待取"
	if unit.input.is_empty() and not unit.processing:
		return "已领 %d / %d 份" % [order.withdrawn(), Passage.REQUIRED]
	var power: Dictionary = model.power_state().devices[unit.id]
	if power.request_kw > 0 and power.fraction < 1:
		return model.feedback(unit).label
	var name := "试制" if unit.recipe_id == "solvent_trial" else "制剂机"
	return "%s剩余 %d 秒" % [name, ceili(model.recipes[unit.recipe_id].seconds - unit.progress)]


func inventory() -> String:
	var rows := PackedStringArray(["催化剂仓  %d / 200" % order.line.received(),
		"累计入仓  %d" % model.delivered,
		"背包催化剂  %d" % model.bag.get("catalyst", 0)])
	if model.discovery.passages.outer:
		rows.append("外矿道  已通")
		rows.append("背包富晶  %d" % model.bag.get("rich_crystal", 0))
	else:
		rows.append("背包解壳剂  %d / %d" % [model.bag.get("crust_solvent", 0), Passage.DOSES])
		rows.append("矿壳样本  %d" % model.bag.get("crust_sample", 0))
		if phase == Phase.BUILD: rows.append("待装制剂机  1")
		else: rows.append("已领原料  %d / %d" % [order.withdrawn(), Passage.REQUIRED])
	return "\n".join(rows)


func action() -> String:
	match phase:
		Phase.OFFER: return "B  查看改装说明   ·   F  查看核心"
		Phase.BUILD: return "B  预览制剂机"
		Phase.PICKUP:
			var amount := order.pickup_amount()
			return "F  领取 %d 份催化剂" % amount if amount > 0 else "需凑齐 2 份   ·   F 查看专仓"
		Phase.FEED:
			if model.discovery.passages.outer: return "F  投入 1 份富集晶体   ·   12 秒"
			if model.discovery.trial_completed: return "F  投入 2 份催化剂   ·   8 秒"
			return "F  用样本和 2 份催化剂试制   ·   10 秒"
		Phase.COLLECT:
			if model.discovery.passages.outer: return "F  将 3 份催化剂收入背包"
			return "F  取 1 份解壳剂" + ("，续投 2 份催化剂" if order.can_continue() else "")
		Phase.OPEN: return "F  消耗 4 份解壳剂，打通外矿道"
		Phase.HARVEST: return "F  采集 1 份富集晶体   ·   仅此一次"
	return ""


func interact() -> Dictionary:
	match phase:
		Phase.PICKUP:
			if order.pickup_amount() == 0:
				return model.failure("催化剂仓现有 %d 份，每批需要 2 份" % order.line.received())
			return order.pickup()
		Phase.FEED, Phase.COLLECT: return order.operate()
		Phase.OPEN: return order.open_gate()
		Phase.HARVEST: return order.harvest()
	return model.failure("请按 B 预览后确认")
