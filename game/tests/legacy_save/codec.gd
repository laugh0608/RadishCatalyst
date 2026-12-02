extends "res://tests/legacy_save/codec_v1.gd"

const V1 := preload("res://tests/legacy_save/codec_v1.gd")
const V9 := preload("res://tests/legacy_save/codec_v9.gd")


static func snapshot(model: RefCounted, id: String, title: String, sequence: int) -> Dictionary:
	if model.supply_id == V9.Integrated.SUPPLY_ID:
		return V9.snapshot(model, id, title, sequence)
	return V1.snapshot(model, id, title, sequence)


static func decode(value: Variant, expected_id: String) -> Dictionary:
	if value is Dictionary and value.get("save_schema_version") == 9:
		return V9.decode(value, expected_id)
	return V1.decode(value, expected_id)
