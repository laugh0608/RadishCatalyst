extends RefCounted

const SUPPLY := "factory_first_run_v6"
const SCRAP := "iron_scrap"
const RESIN := "resin"
const SEAL := "seal"
const NAMES := {SCRAP: "铁质残片", RESIN: "树脂", SEAL: "密封件"}
const COST := {SCRAP: 2, RESIN: 1}
const FRAMES := ["collector", "refinery", "assembler"]
const FRAME_NAMES := {"collector": "采集器", "refinery": "主炉", "assembler": "组装机"}
const SITES := {
	"yard_scrap": {"cell": Vector2i(-13, 19), "item": SCRAP, "amount": 6},
	"yard_resin": {"cell": Vector2i(-4, 19), "item": RESIN, "amount": 3},
	"west_scrap": {"cell": Vector2i(-22, 1), "item": SCRAP, "amount": 2},
	"west_resin": {"cell": Vector2i(-21, 3), "item": RESIN, "amount": 1},
}


static func center(site: String) -> Vector2:
	return Vector2(SITES[site].cell) + Vector2(0.5, 0.5)
