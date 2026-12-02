extends "res://scripts/probe_factory/save/codec_v1.gd"

const Stats := preload("res://scripts/probe_factory/statistics.gd")
const Config := preload("res://data/factory/discovery_rules.gd")
const RECORD_FIELDS := Stats.ENERGY + Stats.MATERIAL


static func near(a: float, b: float) -> bool:
	return absf(a - b) <= 1e-7 + 1e-10 * maxf(absf(a), absf(b))


static func items(value: Variant, limit := MAX_NUMBER, allowed: Array = Config.ITEMS) -> bool:
	if not value is Dictionary:
		return false
	for item in value:
		if item not in allowed or not integer(value[item], 1, limit):
			return false
	return true


static func valid_record(r: Variant, duration: float, installed_kw := 240.0, request_kw := 1440.0, allowed: Array = Config.ITEMS, names: Array = RECORD_FIELDS) -> bool:
	if not fields(r, names):
		return false
	for key in Stats.ENERGY:
		if not number(r[key], 0, 1e15):
			return false
	for key in Stats.MATERIAL:
		if not items(r[key], MAX_NUMBER, allowed):
			return false
	return near(r.supplied_kj, r.used_kj) and near(r.requested_kj, r.used_kj + r.deficit_kj) and r.used_kj <= r.available_kj + 1e-7 and r.available_kj <= r.installed_kj + 1e-7 and r.installed_kj <= installed_kw * duration + 1e-7 and r.requested_kj <= request_kw * duration + 1e-7


static func validate(value: Variant, time: float, model: RefCounted) -> Dictionary:
	var engineering: bool = model.supply_id == Config.Engineering.SUPPLY_ID
	var installed_kw: float = Config.Engineering.INSTALLED_KW if engineering else 240.0
	var request_kw: float = Config.Engineering.REQUEST_KW if engineering else 1440.0
	var timeline := validate_timeline(value, time, installed_kw, request_kw)
	if not timeline.ok: return timeline
	var totals: Dictionary = value.totals
	var made: Dictionary = totals.produced
	var used: Dictionary = totals.consumed
	var d: Dictionary = model.discovery
	var basic: int = int(used.get("crystal", 0)) / 2
	var rich: int = int(used.get("rich_crystal", 0))
	var solvents: int = int(made.get("crust_solvent", 0))
	var spent := (4 if d.passages.outer else 0) + (8 if d.passages.inner else 0)
	if int(used.get("crystal", 0)) % 2 != 0 or made.get("catalyst", 0) != basic + 3 * rich or used.get("catalyst", 0) != 2 * solvents or used.get("crust_solvent", 0) != spent:
		return failure("配方产消或开路耗材不守恒。")
	if made.get("crust_sample", 0) != 0 or used.get("crust_sample", 0) != int(d.trial_completed) or totals.acquired.get("crust_sample", 0) != int(d.sample_taken):
		return failure("唯一样本取得与研究记录矛盾。")
	if (solvents > 0) != d.trial_completed or (rich > 0 and not d.trial_completed) or (made.get("rich_crystal", 0) > 0 and not d.passages.outer):
		return failure("新物料记录早于解锁事实。")
	if made.get("crystal", 0) + made.get("rich_crystal", 0) != model.generated or basic + rich + solvents != model.completed or totals.delivered.get("catalyst", 0) != model.delivered:
		return failure("产消记账与世界累计计数不一致。")
	var balance: Dictionary = model.material_balance()
	for item in Config.ITEMS:
		if item != "crust_sample" and totals.acquired.get(item, 0) != 0:
			return failure("普通物料不能从外部取得。")
		if made.get(item, 0) - used.get(item, 0) + totals.acquired.get(item, 0) != balance.held.get(item, 0):
			return failure("物料产消与全世界持有量不一致。")
		if totals.delivered.get(item, 0) > made.get(item, 0) and item not in ["crystal", "rich_crystal"]:
			return failure("入仓件数超过可物流产物。")
	if balance.equivalent + 4 * spent != made.get("crystal", 0) + 6 * made.get("rich_crystal", 0):
		return failure("矿物等价值不守恒。")
	return {"ok": true}


static func validate_timeline(value: Variant, time: float, installed_kw: float, request_kw: float, allowed: Array = Config.ITEMS, extra_fields: Array = []) -> Dictionary:
	if not fields(value, ["ticks", "totals", "buckets", "current"]) or not integer(value.ticks, 0, 20000000000000):
		return failure("统计字段或模拟步计数无效。")
	var total_fields := RECORD_FIELDS + extra_fields
	var bucket_fields := total_fields + ["start_tick", "ticks"]
	if absf(time - value.ticks * 0.05) > 1e-6 or not valid_record(value.totals, time, installed_kw, request_kw, allowed, total_fields):
		return failure("统计累计量与时钟或能量不一致。")
	if not value.buckets is Array or value.buckets.size() != mini(600, int(value.ticks) / 20):
		return failure("近期统计完整秒数量不一致。")
	var expected: int = int(value.ticks) - int(value.ticks) % 20 - value.buckets.size() * 20
	var summed := Stats.record()
	var records: Array = value.buckets.duplicate()
	records.append(value.current)
	for i in records.size():
		var r: Variant = records[i]
		var count := 20 if i < value.buckets.size() else int(value.ticks) % 20
		if not valid_record(r, count * 0.05, installed_kw, request_kw, allowed, bucket_fields):
			return failure("统计桶字段、数值或能量无效。")
		if not integer(r.start_tick) or r.start_tick != expected or not integer(r.ticks, 0, 20) or r.ticks != count:
			return failure("统计桶重叠、缺失或超长。")
		for kind in Stats.MATERIAL:
			for item in r[kind]:
				summed[kind][item] = summed[kind].get(item, 0) + r[kind][item]
		for key in Stats.ENERGY:
			summed[key] += r[key]
		expected += count
	for key in Stats.ENERGY:
		if summed[key] > value.totals[key] and not near(summed[key], value.totals[key]):
			return failure("近期电量超过累计电量。")
		if value.ticks < 12020 and not near(summed[key], value.totals[key]):
			return failure("未截断历史与累计电量不同。")
	for kind in Stats.MATERIAL:
		for item in allowed:
			var total: Variant = value.totals[kind].get(item, 0)
			var recent: Variant = summed[kind].get(item, 0)
			if recent > total or (value.ticks < 12020 and recent != total):
				return failure("近期物料与累计量不一致。")
	return {"ok": true}
