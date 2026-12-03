class_name RunSave
extends RefCounted

# User-data-only, versioned save envelope. The payload uses Godot's primitive
# Variant encoding; decoding never permits Objects. Read recovery does not
# overwrite files, so a valid backup survives an interrupted or corrupt write.
const DEFAULT_PATH := "user://bellwrought-run.dat"
const HEADER := "BELLWROUGHT_RUN:1\n"
const MAX_BYTES := 4 * 1024 * 1024
const MAX_DEPTH := 64
const MAX_NODES := 250000

static func _safe_path(path: String) -> bool:
	if not path.begins_with("user://"):
		return false
	var relative := path.trim_prefix("user://")
	if relative.is_empty() or relative.contains("\\") or relative.ends_with("/"):
		return false
	for part in relative.split("/"):
		if part.is_empty() or part == "." or part == "..":
			return false
	return true

static func _validate_value(value: Variant, depth: int, budget: Dictionary) -> String:
	budget["nodes"] += 1
	if budget["nodes"] > MAX_NODES or depth > MAX_DEPTH:
		return "Snapshot is too deep or complex."
	match typeof(value):
		TYPE_NIL, TYPE_BOOL, TYPE_INT, TYPE_STRING:
			return ""
		TYPE_FLOAT:
			return "Snapshot contains a nonfinite number." if is_nan(value) or is_inf(value) else ""
		TYPE_ARRAY:
			for entry in value:
				var error := _validate_value(entry, depth + 1, budget)
				if not error.is_empty():
					return error
			return ""
		TYPE_DICTIONARY:
			for key in value:
				if typeof(key) != TYPE_STRING:
					return "Snapshot keys must be strings."
				var error := _validate_value(value[key], depth + 1, budget)
				if not error.is_empty():
					return error
			return ""
	return "Snapshot contains an unsupported storage type."

static func _snapshot_error(snapshot: Variant) -> String:
	if typeof(snapshot) != TYPE_DICTIONARY:
		return "Snapshot must be a Dictionary."
	return _validate_value(snapshot, 0, {"nodes": 0})

static func _checksum(payload: PackedByteArray) -> String:
	var context := HashingContext.new()
	context.start(HashingContext.HASH_SHA256)
	context.update(payload)
	return context.finish().hex_encode()

static func _envelope(snapshot: Dictionary) -> PackedByteArray:
	var payload := var_to_bytes(snapshot)
	var raw := HEADER.to_utf8_buffer()
	raw.append_array(_checksum(payload).to_utf8_buffer())
	raw.append(10)
	raw.append_array(payload)
	return raw

static func _decode(raw: PackedByteArray) -> Dictionary:
	var header_bytes := HEADER.to_utf8_buffer()
	if raw.size() < header_bytes.size() + 65 or raw.size() > MAX_BYTES:
		return {"ok": false, "reason": "Save size or header is invalid."}
	if raw.slice(0, header_bytes.size()) != header_bytes:
		return {"ok": false, "reason": "Save signature or format version is invalid."}
	var offset := header_bytes.size()
	if raw[offset + 64] != 10:
		return {"ok": false, "reason": "Save checksum header is invalid."}
	var declared := raw.slice(offset, offset + 64).get_string_from_utf8()
	var payload := raw.slice(offset + 65)
	if declared != _checksum(payload):
		return {"ok": false, "reason": "Save checksum failed."}
	var snapshot: Variant = bytes_to_var(payload)
	var error := _snapshot_error(snapshot)
	if not error.is_empty():
		return {"ok": false, "reason": error}
	return {"ok": true, "snapshot": snapshot, "raw": raw}

static func _read_file(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {"ok": false, "reason": "Save file is missing."}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {"ok": false, "reason": "Save file could not be opened."}
	var length := file.get_length()
	if length <= 0 or length > MAX_BYTES:
		file.close()
		return {"ok": false, "reason": "Save file size is invalid."}
	var raw := file.get_buffer(length)
	file.close()
	if raw.size() != length:
		return {"ok": false, "reason": "Save file is incomplete."}
	return _decode(raw)

static func _write_raw(path: String, raw: PackedByteArray) -> bool:
	var absolute := ProjectSettings.globalize_path(path)
	if DirAccess.make_dir_recursive_absolute(absolute.get_base_dir()) != OK:
		return false
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_buffer(raw)
	file.flush()
	var successful := file.get_error() == OK
	file.close()
	return successful

static func _rename(from_path: String, to_path: String) -> bool:
	return DirAccess.rename_absolute(
		ProjectSettings.globalize_path(from_path),
		ProjectSettings.globalize_path(to_path)) == OK

static func _remove_file(path: String) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

static func write(snapshot: Dictionary, save_path: String = DEFAULT_PATH, preserve_backup := false) -> Dictionary:
	if not _safe_path(save_path):
		return {"ok": false, "reason": "Save path must stay within user data."}
	var error := _snapshot_error(snapshot)
	if not error.is_empty():
		return {"ok": false, "reason": error}
	var raw := _envelope(snapshot)
	if raw.size() > MAX_BYTES:
		return {"ok": false, "reason": "Snapshot exceeds the save size limit."}
	var temp := save_path + ".tmp"
	if not _write_raw(temp, raw) or not _read_file(temp)["ok"]:
		return {"ok": false, "reason": "Temporary save failed verification."}
	# After recovery, keep the known good backup until a new active file is installed.
	var active := {} if preserve_backup else _read_file(save_path)
	if active.get("ok", false):
		var backup_temp := save_path + ".bak.tmp"
		if not _write_raw(backup_temp, active["raw"]) or not _read_file(backup_temp)["ok"]:
			return {"ok": false, "reason": "Could not stage the previous good save."}
		if not _rename(backup_temp, save_path + ".bak"):
			return {"ok": false, "reason": "Could not preserve the previous good save."}
	if not _rename(temp, save_path):
		return {"ok": false, "reason": "Could not install the new save."}
	if not _read_file(save_path)["ok"]:
		return {"ok": false, "reason": "Installed save failed verification."}
	return {"ok": true}

static func _restore_candidate(path: String, restore: Callable, recovered: bool) -> Dictionary:
	var candidate := _read_file(path)
	if not candidate.ok:
		return candidate
	var result: Dictionary = restore.call(candidate.snapshot) if restore.is_valid() else {"ok": true}
	if result.ok:
		result["snapshot"] = candidate.snapshot
		result["recovered"] = recovered
	return result

static func read(save_path: String = DEFAULT_PATH, restore: Callable = Callable()) -> Dictionary:
	if not _safe_path(save_path):
		return {"ok": false, "reason": "Save path must stay within user data."}
	var active := _restore_candidate(save_path, restore, false)
	if active.ok:
		return active
	var backup := _restore_candidate(save_path + ".bak", restore, true)
	if backup.ok:
		return backup
	return {"ok": false, "reason": "Could not restore either save. " + str(active.reason)}

static func exists(save_path: String = DEFAULT_PATH) -> bool:
	return _safe_path(save_path) and (
		FileAccess.file_exists(save_path) or FileAccess.file_exists(save_path + ".bak"))

static func remove(save_path: String = DEFAULT_PATH) -> Dictionary:
	if not _safe_path(save_path):
		return {"ok": false, "reason": "Save path must stay within user data."}
	for suffix in ["", ".tmp", ".bak", ".bak.tmp"]:
		_remove_file(save_path + suffix)
	return {"ok": not exists(save_path)}
