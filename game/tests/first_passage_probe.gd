extends "res://tests/first_catalyst_probe.gd"

const Passage := Line.Passage
const Phase := Passage.Step


func _run() -> void:
	var start := Setup.build_prebuilt()
	expect(start.ok, "setup")
	if start.ok:
		var ready := _north(start.model)
		if ready != null:
			var paid := _opt_in(ready)
			if paid != null:
				for ore: Vector2i in Chemistry.SITES:
					_sites(paid, ore)
	print("First passage probe: %d assertions, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)


func _sites(paid: Line, ore: Vector2i) -> void:
	var m := roundtrip(paid)
	if m == null:
		return
	var line := Chemistry.new(m)
	var store: Vector2i = Chemistry.STORES[ore]
	var unit := Chemistry.first_site(ore)
	locate(m, ore.x - 1, ore.y + 1)
	expect(line.build("collector", ore).ok, "collector")
	locate(m, unit.x + 1, unit.y - 1)
	expect(line.build("reactor", unit).ok and line.connect_belt(false).ok, "first reactor and input")
	locate(m, store.x + 1, store.y + 2.5)
	expect(line.build("storage", store).ok, "warehouse")
	locate(m, unit.x + 1, unit.y - 1)
	expect(line.connect_belt(true).ok, "output")
	locate(m, -10, 21)
	var route := Passage.new(m)
	expect(not route.refit().ok and not m.recipe_available("solvent_trial"), "no early activation")
	m.advance(18)
	expect(line.received() == 1 and route.step() == Phase.OFFER, "actual receipt")
	var before := Codec.snapshot(m, ID, "offer", 1)
	expect(route.refit_status().ok and Codec.snapshot(m, ID, "offer", 1).state == before.state, "preview is inert")
	before.supply_id = Line.PASSAGE_SUPPLY
	expect(not Codec.decode(before, ID).ok, "identifier alone cannot confirm conversion")
	locate(m, store.x + 1, store.y + 2.5)
	expect(not route.refit().ok and m.kits.crusher == 1, "core required")
	locate(m, -10, 21)
	expect(route.refit().ok and not route.refit().ok, "convert once")
	expect(m.supply_id == Line.PASSAGE_SUPPLY and m.kits.crusher == 0 and m.kits.reactor == 1, "exchange kits")
	expect(not route.build(route.first_site()).ok and not route.pickup().ok, "no remote construction or early pickup")
	var downgrade := Codec.snapshot(m, ID, "refit", 2)
	downgrade.supply_id = Line.CATALYST_SUPPLY
	expect(not Codec.decode(downgrade, ID).ok, "cannot discard refit")
	_reject_refit_errors(m)
	for x in range(route.first_site().x, route.last_site().x + 1):
		var candidate := roundtrip(m)
		if candidate == null:
			return
		var site := Vector2i(x, route.first_site().y)
		var p := Passage.new(candidate)
		locate(candidate, x + 1, site.y + 1)
		expect(not p.build(site).ok and candidate.kits.reactor == 1, "actor in footprint")
		_at_machine(candidate, site)
		expect(not p.build(site + Vector2i.UP).ok, "outside lane")
		expect(p.build(site).ok and not p.build(site).ok, "install once")
		expect(candidate.kits.reactor == 0 and p.machine().recipe_id == "solvent_trial", "independent reactor")
		_order(candidate, site, store, x == route.first_site().x)


func _at_machine(m: Line, site: Vector2i) -> void:
	locate(m, site.x + 1.5, site.y + (3.5 if site.y < 0 else -0.5))


func _order(m: Line, site: Vector2i, store: Vector2i, split: bool) -> void:
	var p := Passage.new(m)
	locate(m, store.x + 1, store.y + 2.5)
	expect(not p.pickup().ok and p.line.received() == 1, "no half batches")
	m.advance(10 if split else 70)
	expect(p.pickup().ok and not p.pickup().ok, "take only available pairs")
	expect(p.withdrawn() == (2 if split else 8) and p.line.received() == 0, "empty warehouse")
	expect(p.line.step() == Step.RUNNING and Journey.new(m).stage == Journey.Stage.DONE, "delivery is durable")
	expect(not m.transfer(p.line.warehouse().id, "catalyst", true, true).ok, "no freeform transfer")
	if split:
		_reject_split_pair(m, p)
	m = roundtrip(m)
	if m == null:
		return
	p = Passage.new(m)
	locate(m, 3, 0)
	expect(not p.operate().ok and not p.open_gate().ok and not p.harvest().ok, "no remote feed or early passage")
	expect(m.blocked_for_actor(5, 0) and not m.recipe_available("rich_catalyst"), "closed mine")
	_at_machine(m, site)
	expect(p.operate().ok and not p.operate().ok, "one investment")
	expect(p.machine().input == m.recipes.solvent_trial.input and not m.bag.has("crust_sample"), "sample charged")
	m = roundtrip(m)
	if m == null:
		return
	for n in range(4):
		p = Passage.new(m)
		var unit := p.machine()
		var recipe := "solvent_trial" if n == 0 else "crust_solvent"
		expect(unit.recipe_id == recipe and unit.input == m.recipes[recipe].input, "batch %d inputs" % n)
		m.advance(0.5)
		expect(unit.processing and unit.invested == m.recipes[recipe].input, "invested once")
		expect(m.power_state().devices[unit.id].request_kw == m.recipes[recipe].kw, "recipe power")
		if n == 0 and split:
			expect(not m.cancel_batch(unit.id).ok and p.step() == Phase.PICKUP, "investment held while gathering")
			_reject_batch_errors(m, unit)
			_cut(m, unit)
		if n == 1 and split:
			locate(m, store.x + 1, store.y + 2.5)
		m = roundtrip(m)
		if m == null:
			return
		p = Passage.new(m)
		unit = p.machine()
		m.advance(m.recipes[recipe].seconds - unit.progress - m.STEP)
		expect(unit.processing and unit.output.is_empty(), "not ready one tick early")
		m.advance(m.STEP)
		expect(unit.output == {"crust_solvent": 1} and unit.output_batch > 0, "actual finished dose")
		expect(m.bag.get("crust_solvent", 0) == n and not p.open_gate().ok, "wait for collection")
		m = roundtrip(m)
		if m == null:
			return
		p = Passage.new(m)
		if p.step() == Phase.PICKUP:
			locate(m, store.x + 1, store.y + 2.5)
			m.advance(20)
			expect(p.pickup().ok, "additional pickup before taking finished dose")
			_at_machine(m, site)
		expect(p.step() == Phase.COLLECT and p.operate().ok and not p.operate().ok, "collect once and refill")
		expect(m.bag.get("crust_solvent") == n + 1 and p.machine().output_batch == 0, "collected doses")
		if p.step() == Phase.PICKUP and p.machine().input.is_empty():
			m = roundtrip(m)
			if m == null:
				return
			p = Passage.new(m)
			locate(m, store.x + 1, store.y + 2.5)
			m.advance(10)
			expect(p.pickup().ok, "additional pickup after taking finished dose")
			_at_machine(m, site)
			expect(p.operate().ok, "resume empty machine")
		if n == 0:
			expect(not m.recipe_available("solvent_trial") and m.discovery.trial_completed, "unique trial")
	expect(m.bag == {"crust_solvent": 4} and p.withdrawn() == 8 and p.step() == Phase.OPEN, "four carried doses")
	expect(not m.recipe_available("crust_solvent") and not p.open_gate().ok, "no fifth dose or remote opening")
	_reward(m, site)


func _cut(m: Line, unit: Dictionary) -> void:
	var progress: float = unit.progress
	var batch: int = unit.active_batch
	m.automatic_power = false
	expect(m.disconnect_power(unit.power_node_id, unit.id).ok, "disconnect in test only")
	m.advance(3.0)
	expect(unit.progress == progress and unit.active_batch == batch, "power loss suspends an investment")
	m.automatic_power = true
	m._refresh_automatic_power()
	m.advance(0.5)
	expect(unit.progress > progress and unit.active_batch == batch, "same batch resumes")


func _reward(m: Line, site: Vector2i) -> void:
	m = roundtrip(m)
	if m == null:
		return
	var p := Passage.new(m)
	locate(m, 3, 0)
	expect(p.open_gate().ok and not p.open_gate().ok and m.bag.is_empty(), "exact passage debit")
	expect(not m.blocked_for_actor(5, 0) and m.blocked_for_actor(5, 3) and m.blocked_for_actor(21, 0), "only outer route opens")
	expect(not p.harvest().ok and not m.open_passage("inner").ok, "actual visit required")
	m = roundtrip(m)
	if m == null:
		return
	p = Passage.new(m)
	locate(m, 10.5, -0.5)
	expect(p.harvest().ok and not p.harvest().ok and m.bag == {"rich_crystal": 1}, "one field sample")
	expect(not p.operate().ok and m.extracted_by_item.rich_crystal == 1, "no remote conversion")
	m = roundtrip(m)
	if m == null:
		return
	p = Passage.new(m)
	_at_machine(m, site)
	expect(p.operate().ok and m.bag.is_empty(), "load rich crystal")
	m.advance(6)
	expect(p.machine().processing and m.power_state().devices[p.machine().id].request_kw == 80, "rich power")
	m = roundtrip(m)
	if m == null:
		return
	p = Passage.new(m)
	m.advance(6)
	expect(p.machine().output == {"catalyst": 3} and m.bag.is_empty(), "three waiting")
	m = roundtrip(m)
	if m == null:
		return
	p = Passage.new(m)
	var delivered := m.delivered
	expect(p.operate().ok and m.bag == {"catalyst": 3} and m.delivered == delivered, "reward belongs to bag")
	m = roundtrip(m)
	if m == null:
		return
	p = Passage.new(m)
	var duplicate := Codec.snapshot(m, ID, "reward", 12)
	duplicate.state.bag.catalyst += 3
	expect(not Codec.decode(duplicate, ID).ok, "no duplicate reward in save")
	var moved := Codec.snapshot(m, ID, "reward", 12)
	moved.state.bag.erase("catalyst")
	for e in moved.state.entities:
		if e.id == p.line.warehouse().id:
			e.items.catalyst = e.items.get("catalyst", 0) + 3
	expect(not Codec.decode(moved, ID).ok, "reward cannot be passed off as deliveries")
	expect(p.step() == Phase.COMPLETE and not p.operate().ok and not p.harvest().ok, "no second reward")
	m.advance(22)
	expect(m.delivered >= delivered + 2 and p.withdrawn() == 8 and m.material_balance().balanced, "first line continues")
	expect(m.bag == {"catalyst": 3} and not m.recipe_available("rich_catalyst"), "limited recipe")
	print("Passage ", p.line.mine(), " at ", site, " receipts=", m.delivered, " stock=", p.line.received())

func _reject_refit_errors(m: Line) -> void:
	var snapshot := Codec.snapshot(m, ID, "refit", 2)
	var changed := snapshot.duplicate(true)
	changed.state.extracted_by_item.erase("rich_crystal")
	expect(not Codec.decode(changed, ID).ok, "missing extraction count")
	changed = snapshot.duplicate(true)
	changed.state.kits.crusher += 1
	expect(not Codec.decode(changed, ID).ok, "no duplication of converted kit")
	changed = snapshot.duplicate(true)
	changed.state.discovery.passages.outer = true
	expect(not Codec.decode(changed, ID).ok, "no opening without doses")
	changed = snapshot.duplicate(true)
	changed.state.next_batch += 1
	expect(not Codec.decode(changed, ID).ok, "unaccounted batch")
	changed = snapshot.duplicate(true)
	changed.state.generated += 1
	expect(not Codec.decode(changed, ID).ok, "false extraction counter")


func _reject_split_pair(m: Line, p: Passage) -> void:
	var changed := Codec.snapshot(m, ID, "pickup", 3)
	changed.state.bag.catalyst -= 1
	for e in changed.state.entities:
		if e.id == p.line.warehouse().id:
			e.items.catalyst = 1
	expect(not Codec.decode(changed, ID).ok, "balanced but not an entire pair")
	_at_machine(m, p.first_site())
	expect(not m.change_recipe(p.machine().id, "basic_catalyst").ok, "manual recipe fixed")


func _reject_batch_errors(m: Line, unit: Dictionary) -> void:
	var snapshot := Codec.snapshot(m, ID, "trial", 4)
	var changed := snapshot.duplicate(true)
	changed.state.batch_recipes[str(unit.active_batch)] = "basic_catalyst"
	expect(not Codec.decode(changed, ID).ok, "wrong invested recipe")
	changed = snapshot.duplicate(true)
	for e in changed.state.entities:
		if e.id == unit.id:
			e.progress = m.recipes.solvent_trial.seconds
	expect(not Codec.decode(changed, ID).ok, "unfinished batch cannot reach duration")
	changed = snapshot.duplicate(true)
	changed.state.bag.crust_sample = 1
	expect(not Codec.decode(changed, ID).ok, "invested sample cannot remain in bag")
