extends "res://scripts/core/integrated_model.gd"

## M2-A operations supply: unlocks free layout, transfer and basic expansion
## on a completed M1 world while preserving schema v1 material/energy balance.
const FirstRun := preload("res://scripts/core/first_run_model.gd")
const SUPPLY := "factory_m2_ops_v1"
const BAG_CAPACITY := 200
const BASE_DEVICES := ["collector", "refinery", "assembler", "storage", "power_junction", "belt", "splitter", "merger"]
const M2A_RESEARCH := [Progression.BASE, Progression.ASSEMBLY, Progression.SAMPLE]


func _init() -> void:
	super()
	supply_id = SUPPLY
	automatic_power = true
	kits[Energy.GENERATOR] = 1
	starting_items = Progression.NODES[Progression.ASSEMBLY].cost.duplicate()
	Items.add(starting_items, "porous_carrier", FirstRun.PACKS * Expansion.RECIPES.construction_assembly.input.porous_carrier)
	Items.add(starting_items, Energy.CELL, FirstRun.CELL_COUNT)


static func handoff_offer(model: RefCounted) -> Dictionary:
	if not model is FirstRun:
		return failure("只有完成 M1 扩建的世界才能交接进入 M2 持续经营")
	if not (model.first_expansion_placed and model.north_delivered() and model.linked()):
		return failure("请先完成第二台精炼炉、北仓交板与主网并网")
	if not model.near_entity(model.core):
		return failure("请靠近基地核心确认进入 M2 持续经营")
	return success()


func device_unlocked(type: String) -> bool:
	if type == Energy.GENERATOR:
		return false
	if type == "reactor":
		return researched.has(Progression.SAMPLE)
	if type not in BASE_DEVICES:
		return false
	return super.device_unlocked(type)


func research_status(id: String) -> Dictionary:
	if id not in M2A_RESEARCH:
		return failure("M2-A 暂未开放该研究，留待 M2-B 评审")
	return super.research_status(id)


func salvage(id: int, confirmed := false) -> Dictionary:
	var e: Dictionary = by_id(id)
	if e.get("type", "") == Energy.GENERATOR:
		return failure("M2-A 暂不回收电芯发电机，可按 F 停用保留电芯余时")
	return super.salvage(id, confirmed)


func transfer(id: int, item: String, putting: bool, all_items: bool) -> Dictionary:
	var e: Dictionary = by_id(id)
	if e.get("type", "") == Energy.GENERATOR:
		return failure("M2-A 保留电芯封存，可按 F 启停发电机调峰")
	return super.transfer(id, item, putting, all_items)


func seconds_left() -> float:
	var total := 0.0
	for e in entities:
		if e.type == Energy.GENERATOR:
			total += (int(e.burn_remaining_ticks) + int(e.fuel.get(Energy.CELL, 0)) * Integrated.BURN_TICKS) * STEP
	return total


func cells_remaining() -> int:
	var count := 0
	for e in entities:
		if e.type == Energy.GENERATOR:
			count += int(e.fuel.get(Energy.CELL, 0))
	return count


func check_restored_ops() -> Dictionary:
	if not automatic_power or not researched.has(Progression.ASSEMBLY):
		return failure("M2 经营档缺少自动供电或精密装配前置")
	if completed_by_recipe.size() != recipes.size() or assembly_counts.size() != assembly_costs.size():
		return failure("M2 经营档配方或装配计数不完整")
	if kits.size() != Integrated.SUPPLY.size() + 1 or not kits.has(Energy.GENERATOR):
		return failure("M2 经营档构件清单不完整")
	if int(completed_by_recipe.get(Energy.RECIPE, 0)) > 0:
		return failure("M2-A 不支持自产电芯存档")
	var generators: Array = entities.filter(func(e: Dictionary) -> bool: return e.type == Energy.GENERATOR)
	if generators.size() != 1:
		return failure("M2-A 须保留唯一的北线电芯发电机")
	var generator: Dictionary = generators[0]
	if not generator.fuel.is_empty() and (generator.fuel.size() != 1 or not generator.fuel.has(Energy.CELL)
			or int(generator.fuel[Energy.CELL]) < 1 or int(generator.fuel[Energy.CELL]) > FirstRun.CELL_COUNT):
		return failure("M2 经营档发电机燃料无效")
	var activated: int = FirstRun.CELL_COUNT - int(generator.fuel.get(Energy.CELL, 0))
	var ticks_spent: int = activated * Integrated.BURN_TICKS - int(generator.burn_remaining_ticks)
	if activated < 0 or ticks_spent < 0 or ticks_spent > statistics.ticks:
		return failure("M2 经营档发电机余时与已消耗电芯不符")
	statistics.totals.cells_activated = activated
	statistics.totals.fuel_released_kj = ticks_spent * (Energy.GENERATOR_KW * STEP)
	if not material_balance().balanced:
		return failure("M2 经营档原料、在制品与成品不守恒")
	return success()


## Read-only operational metrics for the M2-A dashboard and probes.
func ops_snapshot(window_seconds: int = 60) -> Dictionary:
	var win_len: int = 300 if window_seconds == 300 else 60
	var win: Dictionary = statistics.window(win_len)
	var sampled: int = int(win.seconds)
	var scale: float = 60.0 / float(sampled) if sampled > 0 else 0.0
	var p: Dictionary = power_state()
	var issues: Array[Dictionary] = []
	var stores: Array[Dictionary] = []
	var gen_enabled := false
	var gen_kw := 0.0
	for e in entities:
		if e.type == "storage":
			var total_items: int = Items.count(e.items)
			stores.append({
				"id": int(e.id),
				"x": int(e.x),
				"z": int(e.z),
				"plates": int(e.items.get("metal_plate", 0)),
				"total": total_items,
				"capacity": 200,
			})
		if e.type == Energy.GENERATOR:
			gen_enabled = bool(e.enabled)
			gen_kw = float(p.sources.get(e.id, 0.0))
			if e.enabled and float(p.spill_kw) > 1e-6:
				issues.append({"id": int(e.id), "type": e.type, "kind": "spill", "label": "固定燃烧有弃能 %.0f kW" % float(p.spill_kw)})
			elif e.enabled and gen_kw > 0.0 and float(p.request_kw) <= Integrated.BASE_KW:
				issues.append({"id": int(e.id), "type": e.type, "kind": "waste", "label": "核心供电已足，可停机省电芯"})
			continue
		if e.type in ["belt", "splitter", "merger", "admission_gate", "power_junction", "power_source", Integrated.CORE]:
			continue
		var fb: Dictionary = feedback(e)
		if fb.kind in ["blocked", "waiting"]:
			issues.append({"id": int(e.id), "type": e.type, "kind": str(fb.kind), "label": str(fb.label)})
	var req_kw: float = float(p.request_kw)
	var sup_kw: float = float(p.supplied_kw)
	var ratio: float = 1.0 if req_kw <= 1e-6 else minf(1.0, sup_kw / req_kw)
	return {
		"ticks": int(statistics.ticks),
		"window_seconds": win_len,
		"sampled_seconds": sampled,
		"rates": {
			"iron_ore_produced": float(win.produced.get("iron_ore", 0)) * scale,
			"iron_ore_consumed": float(win.consumed.get("iron_ore", 0)) * scale,
			"metal_plate_produced": float(win.produced.get("metal_plate", 0)) * scale,
			"metal_plate_delivered": float(win.delivered.get("metal_plate", 0)) * scale,
			"construction_pack_produced": float(win.produced.get("construction_pack", 0)) * scale,
			"porous_carrier_produced": float(win.produced.get("porous_carrier", 0)) * scale,
		},
		"power": {
			"request_kw": req_kw,
			"supplied_kw": sup_kw,
			"base_supplied_kw": float(p.base_supplied_kw),
			"cell_supplied_kw": float(p.cell_supplied_kw),
			"available_kw": float(p.available_kw),
			"deficit_kw": float(p.deficit_kw),
			"spill_kw": float(p.spill_kw),
			"ratio": ratio,
			"slowed": float(p.deficit_kw) > 1e-6,
			"generator_enabled": gen_enabled,
			"generator_kw": gen_kw,
			"cells_remaining": cells_remaining(),
			"seconds_left": seconds_left(),
		},
		"stock": {
			"core_plates": int(core.items.get("metal_plate", 0)),
			"core_carriers": int(core.items.get("porous_carrier", 0)),
			"core_packs": int(core.items.get("construction_pack", 0)),
			"bag_count": Items.count(bag),
			"stores": stores,
		},
		"issues": issues,
		"issue_count": issues.size(),
	}


static func compare_snapshots(baseline: Dictionary, current: Dictionary) -> Dictionary:
	if baseline.is_empty() or current.is_empty():
		return {}
	return {
		"plate_produced_delta": float(current.rates.metal_plate_produced) - float(baseline.rates.metal_plate_produced),
		"plate_delivered_delta": float(current.rates.metal_plate_delivered) - float(baseline.rates.metal_plate_delivered),
		"pack_produced_delta": float(current.rates.construction_pack_produced) - float(baseline.rates.construction_pack_produced),
		"request_kw_delta": float(current.power.request_kw) - float(baseline.power.request_kw),
		"deficit_kw_delta": float(current.power.deficit_kw) - float(baseline.power.deficit_kw),
		"spill_kw_delta": float(current.power.spill_kw) - float(baseline.power.spill_kw),
		"issue_count_delta": int(current.issue_count) - int(baseline.issue_count),
		"elapsed_seconds": float(int(current.ticks) - int(baseline.ticks)) * STEP,
	}
