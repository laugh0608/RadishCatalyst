extends RefCounted

const FormalCodec := preload("res://scripts/save/formal_codec.gd")

const DEFAULT_ROOT := "user://saves"
const MAX_WORLDS := 30

var root: String
var world_id := ""
var title := ""
var sequence := 0
var loaded := false
var last_warning := ""
var _using_backup := false


func _init(save_root: String = DEFAULT_ROOT) -> void:
	root = save_root


func path(name: String = "") -> String:
	if name.is_empty():
		return root.path_join(world_id)
	return root.path_join(world_id).path_join(name)


func current_id() -> String:
	return world_id


func create(model: RefCounted, name: String) -> Dictionary:
	if name.strip_edges().is_empty() or name.length() > 48 or "\n" in name:
		return _error("请输入 1–48 个字符的单行世界名称。")
	if DirAccess.make_dir_recursive_absolute(root) != OK:
		return _error("无法创建存档目录。")
	if list_worlds().size() >= MAX_WORLDS:
		return _error("最多保留 %d 个世界。" % MAX_WORLDS)
	var id := Crypto.new().generate_random_bytes(16).hex_encode()
	if DirAccess.make_dir_recursive_absolute(root.path_join(id)) != OK:
		return _error("无法创建世界目录。")
	world_id = id
	title = name.strip_edges()
	sequence = 0
	loaded = true
	_using_backup = false
	var saved := save(model)
	if not saved.ok:
		return saved
	saved.world_id = id
	saved.name = title
	return saved


## Prepare against this world's current identity. Only save() advances the
## sequence, rotates the backup or clears a recovery warning.
func prepare_handoff(model: RefCounted) -> Dictionary:
	if not loaded or world_id.is_empty():
		return _error("当前没有可交接的世界。")
	return FormalCodec.prepare_handoff(model, world_id, title, sequence)


func prepare_ops_handoff(model: RefCounted) -> Dictionary:
	if not loaded or world_id.is_empty():
		return _error("当前没有可交接的世界。")
	return FormalCodec.prepare_ops_handoff(model, world_id, title, sequence)


func save(model: RefCounted) -> Dictionary:
	if not loaded or world_id.is_empty():
		return _error("当前没有可写的世界。")
	var next_sequence := sequence + 1
	var document := FormalCodec.snapshot(model, world_id, title, next_sequence)
	var checked := FormalCodec.decode(document, world_id)
	if not checked.ok:
		return _error("保存校验失败：" + str(checked.get("reason", "未知错误")))
	var serialized := JSON.stringify(document, "", true, true)
	var tmp := path("autosave.tmp.json")
	var written := _write(tmp, serialized)
	if not written.ok:
		return written
	if FileAccess.get_sha256(tmp) != serialized.sha256_text():
		return _error("临时档读回哈希不一致。")
	var readback := FormalCodec.decode(_read_json(tmp), world_id)
	if not readback.ok:
		return _error("临时档读回校验失败：" + str(readback.get("reason", "未知错误")))
	var main := path("autosave.json")
	# Following recovery the backup is the last readable checkpoint. Do
	# not replace it with the main file that just failed validation.
	if FileAccess.file_exists(main) and not _using_backup:
		if DirAccess.copy_absolute(main, path("autosave.bak.json")) != OK:
			return _error("恢复副本写入失败，主档保持不变。")
	if DirAccess.rename_absolute(tmp, main) != OK:
		return _error("主档发布失败，原主档与恢复副本已保留。")
	sequence = next_sequence
	_using_backup = false
	var metadata := {
		"world_id": world_id,
		"name": title,
		"sequence": sequence,
		"schema_version": FormalCodec.VERSION,
		"ruleset_id": document.ruleset_id,
		"map_id": document.map_id,
		"supply_id": document.supply_id,
		"saved_at": document.saved_at,
		"time": document.state.time,
		"sha256": FileAccess.get_sha256(main),
	}
	var metadata_written := _write_atomic(path("metadata.json"), JSON.stringify(metadata, "", true, true))
	last_warning = "" if metadata_written.ok else "进度已保存；摘要更新失败，下次从主档重建。"
	return {"ok": true, "world_id": world_id, "name": title, "sequence": sequence, "warning": last_warning}


func load_world(id: String) -> Dictionary:
	var main := root.path_join(id).path_join("autosave.json")
	var result := _read_document(main, id)
	if result.ok:
		_adopt(result.document, id)
		_using_backup = false
		last_warning = ""
		return result.merged({"source": "main"})
	var backup := root.path_join(id).path_join("autosave.bak.json")
	result = _read_document(backup, id)
	if result.ok:
		_adopt(result.document, id)
		_using_backup = true
		last_warning = "主档不可读，已从备份恢复到序号 %d。" % sequence
		return result.merged({"source": "backup", "warning": last_warning})
	return result


func list_worlds() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var dir := DirAccess.open(root)
	if dir == null:
		return result
	dir.list_dir_begin()
	var name := dir.get_next()
	while not name.is_empty():
		if dir.current_is_dir() and not name.begins_with("."):
			var folder := root.path_join(name)
			var info := _read_metadata(folder.path_join("metadata.json"))
			if not _matches_folder(info, name):
				info = _recover_metadata(folder.path_join("autosave.json"))
			if not _matches_folder(info, name):
				info = _recover_metadata(folder.path_join("autosave.bak.json"))
			if _matches_folder(info, name):
				result.append(info)
		name = dir.get_next()
	dir.list_dir_end()
	result.sort_custom(_more_recent)
	return result


static func _matches_folder(info: Dictionary, folder: String) -> bool:
	return info.get("world_id") == folder and info.get("saved_at") is String and not info.saved_at.is_empty()


## Legacy timestamps have second precision. A tie must not depend on
## directory enumeration order or which supply the world uses.
static func _more_recent(a: Dictionary, b: Dictionary) -> bool:
	var left := str(a.saved_at)
	var right := str(b.saved_at)
	return a.world_id < b.world_id if left == right else left > right


func _adopt(document: Dictionary, id: String) -> void:
	world_id = id
	title = str(document.get("name", ""))
	sequence = int(document.get("sequence", 0))
	loaded = true


func _read_document(file_path: String, id: String) -> Dictionary:
	var value = _read_json(file_path)
	if value == null:
		return _error("无法读取存档：" + file_path.get_file())
	var decoded := FormalCodec.decode(value, id)
	if not decoded.ok:
		return decoded
	return {"ok": true, "model": decoded.model, "document": value}


func _read_json(file_path: String) -> Variant:
	if not FileAccess.file_exists(file_path):
		return null
	var file := FileAccess.open(file_path, FileAccess.READ)
	if file == null:
		return null
	var text := file.get_as_text()
	file.close()
	return JSON.parse_string(text)


func _read_metadata(file_path: String) -> Dictionary:
	var value = _read_json(file_path)
	return value if value is Dictionary else {}


func _recover_metadata(file_path: String) -> Dictionary:
	var value = _read_json(file_path)
	if not value is Dictionary or value.get("world_kind") != FormalCodec.KIND or not value.get("state") is Dictionary:
		return {}
	return {
		"world_id": value.get("world_id", ""),
		"name": value.get("name", ""),
		"sequence": value.get("sequence", 0),
		"saved_at": value.get("saved_at", ""),
		"time": value.get("state", {}).get("time", 0.0),
	}


func _write(file_path: String, text: String) -> Dictionary:
	var file := FileAccess.open(file_path, FileAccess.WRITE)
	if file == null:
		return _error("无法写入 " + file_path.get_file())
	file.store_string(text)
	file.flush()
	var error := file.get_error()
	file.close()
	return {"ok": true} if error == OK else _error("写入未完成：" + error_string(error))


func _write_atomic(file_path: String, text: String) -> Dictionary:
	var tmp := file_path + ".tmp"
	var written := _write(tmp, text)
	if not written.ok:
		return written
	if DirAccess.rename_absolute(tmp, file_path) != OK:
		return _error("摘要发布失败。")
	return {"ok": true}


func _error(message: String) -> Dictionary:
	return {"ok": false, "reason": message}
