extends RefCounted

## Objectives are a view of durable production facts. No scene-local counter
## or model-wide batch count can stand in for a shipment on the new line.
const Line := preload("res://scripts/core/first_run_model.gd")
const Chemistry := preload("res://scripts/world/slice_catalyst_journey.gd")
enum Stage { FEED, MINE, RETURN, PLATES, CARRY, PROCESS, ASSEMBLE, START, BUILD, INPUT, OUTPUT, SHIP, LINK, DONE, GATHER, CRAFT, REPAIR, ONLINE, GRID, INSTALL, EXTRACT, FIRST_ORE, FURNACE_FRAME, PRIMARY, TRUNK, PRESS_FRAME, PRESS_SITE, WAIT_PLATE, LINE_READY }

var model: RefCounted
var expanded: bool
var stage: Stage
var furnace: Dictionary
var chemistry: Chemistry


func _init(factory: RefCounted) -> void:
	model = factory
	expanded = model is Line
	if expanded:
		chemistry = Chemistry.new(model)
	refresh()


func refresh() -> void:
	if not expanded:
		# The original starter never recorded the last acknowledgement.
		# A delivered plate is its last verifiable production milestone.
		if model.core.items.get("metal_plate", 0) > 0:
			stage = Stage.DONE
		else:
			stage = Stage.PLATES if model.entity_at(Line.MINE).get("enabled", false) else Stage.MINE
		return
	furnace = model.second_furnace() if model.first_expansion_placed else {}
	stage = _stage()
	if stage == Stage.DONE:
		chemistry.refresh()


func _stage() -> Stage:
	if not model.started():
		return Stage.FEED
	if not model.entity_at(Line.MINE).enabled:
		return Stage.MINE
	if model.assembly_counts.refinery == 0:
		if model.has_manual_return() and model.connected_corner() == Vector2i.ZERO:
			return Stage.RETURN
		if model.bag.has("metal_plate"):
			return Stage.CARRY
		var needs_pickup: bool = model.plates_needed() > 0 if model.supply_id == Line.SUPPLY else not model.packs_in_progress()
		if needs_pickup:
			return Stage.PLATES
		return Stage.ASSEMBLE if model.core.items.get("construction_pack", 0) >= Line.PACKS else Stage.PROCESS
	if not furnace.is_empty() and model.north_delivered():
		return Stage.DONE if model.linked() else Stage.LINK
	if not model.powered():
		return Stage.LINK if model.seconds_left() <= 0 else Stage.START
	if furnace.is_empty():
		return Stage.BUILD
	if model.entity_at(Line.INLET).is_empty():
		return Stage.INPUT
	if model.entity_at(Line.OUTLET).is_empty():
		return Stage.OUTPUT
	return Stage.SHIP


func target() -> Dictionary:
	match stage:
		Stage.FEED, Stage.ASSEMBLE: return model.core
		Stage.MINE: return model.entity_at(Line.MINE)
		Stage.RETURN: return model.entity_at(Line.RETURN_HEAD)
		Stage.PLATES:
			if (not expanded or not model.has_manual_return()) and model.completed_by_recipe.get("direct_refining", 0) == 0:
				return model.entity_at(Line.PRIMARY)
			return model.core
		Stage.CARRY, Stage.PROCESS: return model.entity_at(Line.PRESS)
		Stage.START, Stage.BUILD: return model.entity_at(Line.GENERATOR)
		Stage.INPUT, Stage.OUTPUT: return furnace
		Stage.SHIP: return model.entity_at(Line.TERMINAL)
		Stage.LINK: return {"x": Line.LINK.x, "z": Line.LINK.y, "type": "power_junction"}
		Stage.DONE:
			if expanded:
				return chemistry.target()
	return {}


func objective() -> String:
	var plates: int = model.core.items.get("metal_plate", 0)
	match stage:
		Stage.FEED: return "1/5   在核心按 F，将起步载体送往组装机"
		Stage.MINE: return "1/5   前往西北矿点，按 F 启动铁矿采集器"
		Stage.RETURN:
			if in_range():
				return "2/5   按 B 将带尾接到核心的黄色进料口"
			return "2/5   前往核心北侧的传送带末端，按 B 接带"
		Stage.PLATES:
			if not expanded:
				return "预置线   等待第一块金属板送入核心"
			if model.supply_id == Line.SUPPLY:
				var need: int = model.plates_needed()
				if plates == 0:
					return "2/5   等待金属板入库   ·   还需领取 %d 块" % need
				return "2/5   核心按 F 取板   ·   可取 %d 块，还需领取 %d 块" % [mini(plates, need), need]
			if plates < Line.PLATES:
				if model.supply_id == Line.FIXED_SUPPLY:
					return "2/5   回程已接通   ·   核心收到金属板 %d / %d" % [plates, Line.PLATES]
				if model.completed_by_recipe.direct_refining == 0:
					return "2/5   跟随矿带到精炼炉，等待首批金属板"
				return "2/5   顺着出料带返回核心   ·   金属板 %d / %d" % [plates, Line.PLATES]
			return "2/5   在核心按 F 领取 %d 块金属板" % Line.PLATES
		Stage.CARRY:
			if model.supply_id == Line.SUPPLY and model.plates_needed() > 0:
				return "2/5   西侧组装机按 F 投板   ·   还需从核心补领 %d 块" % model.plates_needed()
			return "2/5   走到核心西侧组装机，按 F 投入金属板"
		Stage.PROCESS:
			return "2/5   组装机正在供货   ·   构件包入库 %d / %d" % [model.core.items.get("construction_pack", 0), Line.PACKS]
		Stage.ASSEMBLE: return "3/5   在核心按 F，用 %d 个构件包装配精炼炉" % Line.PACKS
		Stage.START: return "3/5   北线独立供电   ·   到发电机旁按 F 启动"
		Stage.BUILD: return "4/5   到北线发电机旁按 B，选择第二台炉的位置"
		Stage.INPUT: return "5/5   靠近新炉按 F，铺设西侧进矿带"
		Stage.OUTPUT: return "5/5   在新炉按 F，将东侧出料口接到北仓"
		Stage.SHIP: return "5/5   观察新炉出料，等待第一块金属板到达北仓"
		Stage.LINK:
			if model.shipped() == 0:
				return "电芯耗尽   ·   靠近联络点按 F 接入核心电网"
			return "5/5   首板已到北仓   ·   靠近联络点按 F 并网"
		Stage.DONE:
			if not expanded:
				return "预置线已产板   ·   新游戏可体验主动扩建"
			if chemistry.step > Chemistry.Step.OFFER:
				return chemistry.objective()
			if model.seconds_left() <= 0 or not model.entity_at(Line.GENERATOR).enabled:
				return "首程完成   ·   北线已并网，由核心供电"
			return "首程完成   ·   北线已并网，可关闭发电机节省电芯"
	return ""


func inventory_text() -> String:
	var text := "核心库存\n金属板  %d" % model.core.items.get("metal_plate", 0)
	if expanded:
		if chemistry.step > Chemistry.Step.OFFER:
			return chemistry.inventory()
		text += "\n构件包  %d\n背包板材  %d" % [
			model.core.items.get("construction_pack", 0), model.bag.get("metal_plate", 0)]
		if stage <= Stage.PROCESS:
			var press: Dictionary = model.entity_at(Line.PRESS)
			text += "\n组装机载体  %d\n主炉已产板  %d" % [
				press.input.get("porous_carrier", 0), model.completed_by_recipe.direct_refining]
			if stage == Stage.PROCESS and press.processing:
				text += "\n组装剩余  %d 秒" % ceili(model.recipes[press.recipe_id].seconds - press.progress)
			elif stage == Stage.RETURN:
				var head: Dictionary = model.entity_at(Line.RETURN_HEAD)
				text += "\n" + ("带尾有板，等待接通" if head.cargo == "metal_plate" else "回程带待接通")
			elif stage == Stage.PLATES:
				var primary: Dictionary = model.entity_at(Line.PRIMARY)
				text += "\n精炼余 %d 秒" % ceili(model.recipes[primary.recipe_id].seconds - primary.progress) if primary.processing else "\n主炉等待铁矿"
		else:
			text += "\n待建炉  %d\n北仓板材  %d" % [model.kits.refinery, model.shipped()]
	return text


func power_text() -> String:
	var state: Dictionary = model.power_state()
	var text := "电网  ·  kW\n负载 %.0f   可用 %.0f\n余量 %.0f   缺口 %.0f" % [
		state.request_kw, state.available_kw, state.available_kw - state.supplied_kw, state.deficit_kw]
	if expanded:
		var gen: Dictionary = model.entity_at(Line.GENERATOR)
		text += "\n北线  ·  %s\n发电 %.0f   余 %d 秒" % [
			"已并网" if model.linked() else "独立", state.sources[gen.id], ceili(model.seconds_left())]
		if not furnace.is_empty():
			text += "\n新炉  " + model.feedback(furnace).label
	return text


func inventory_targets() -> Array[Dictionary]:
	var nearby: Array[Dictionary] = []
	if model.supply_id != Line.SUPPLY or stage not in [Stage.PLATES, Stage.CARRY, Stage.PROCESS]:
		return nearby
	var press: Dictionary = model.entity_at(Line.PRESS)
	for unit: Dictionary in [model.core, press] if stage == Stage.PLATES else [press, model.core]:
		if model.near_entity(unit):
			nearby.append(unit)
	return nearby


func action() -> String:
	match stage:
		Stage.FEED: return "F  输送 2 份多孔载体"
		Stage.MINE: return "F  启动采集器"
		Stage.RETURN: return "B  铺设回程传送带"
		Stage.PLATES:
			if model.supply_id == Line.SUPPLY:
				return "F  打开核心仓库"
			if expanded and model.core.items.get("metal_plate", 0) >= Line.PLATES:
				return "F  领取金属板 ×%d" % Line.PLATES
		Stage.CARRY: return "F  打开组装机" if model.supply_id == Line.SUPPLY else "F  投入背包中的金属板"
		Stage.ASSEMBLE: return "F  装配精炼炉（消耗 %d 个构件包）" % Line.PACKS
		Stage.START: return "F  启动发电机（持续耗电芯）"
		Stage.BUILD:
			if model.seconds_left() > 0:
				return "B  建造精炼炉    ·    F  停止发电"
		Stage.INPUT, Stage.OUTPUT:
			return "F  接通%s   ·   消耗 %d 段传送带" % ["进料" if stage == Stage.INPUT else "出料", model.next_belt(furnace).size()]
		Stage.LINK: return "F  安装配电节点，接入主网"
		Stage.DONE:
			if expanded:
				return chemistry.action()
	return ""


func interact() -> Dictionary:
	if model.supply_id == Line.SUPPLY and stage in [Stage.PLATES, Stage.CARRY]:
		return model.failure("请在面板选择板材和数量")
	match stage:
		Stage.FEED: return model.start_feed()
		Stage.MINE: return model.set_device_enabled(target().id, true)
		Stage.RETURN: return model.failure("在带尾按 B 选择入口与拐点。")
		Stage.PLATES: return model.collect_plates()
		Stage.CARRY: return model.transfer(target().id, "metal_plate", true, true)
		Stage.ASSEMBLE: return model.build_kit()
		Stage.START, Stage.BUILD: return model.set_device_enabled(target().id, stage == Stage.START)
		Stage.INPUT, Stage.OUTPUT: return model.connect_furnace()
		Stage.LINK: return model.bridge_grid()
		Stage.DONE:
			if expanded:
				return chemistry.interact()
	return model.failure("当前没有待执行的生产操作")


func in_range() -> bool:
	if stage == Stage.DONE and expanded:
		return chemistry.in_range()
	if stage == Stage.LINK:
		return Vector2(model.actor.x, model.actor.z).distance_to(Vector2(Line.LINK) + Vector2(0.5, 0.5)) <= 2.5
	return not target().is_empty() and model.near_entity(target())


func direction() -> String:
	if stage == Stage.DONE and expanded:
		return chemistry.guidance(_bearing())
	return _bearing()


func _bearing() -> String:
	var goal := target()
	if goal.is_empty() or in_range():
		return ""
	var shape: Dictionary = model.CATALOG[goal.type]
	var delta := Vector2(goal.x + shape.w * 0.5 - model.actor.x, goal.z + shape.d * 0.5 - model.actor.z)
	return compass(delta)


static func compass(delta: Vector2) -> String:
	var bearing := roundi(delta.angle() / (PI / 4.0))
	var label: String = ["东 →", "东南 ↘", "南 ↓", "西南 ↙", "西 ←", "西北 ↖", "北 ↑", "东北 ↗"][posmod(bearing, 8)]
	return "%s   %d 格" % [label, ceili(delta.length())]
