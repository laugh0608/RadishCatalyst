extends RefCounted

## Each run owns a new directory. Keep evidence even on early setup failure.
static func batch(topic: String) -> String:
	var repo := ProjectSettings.globalize_path("res://..").simplify_path()
	var id := Crypto.new().generate_random_bytes(12).hex_encode()
	return repo.path_join("tools/runtime-intake/check-runs/formal-first-run").path_join(topic).path_join(id)
