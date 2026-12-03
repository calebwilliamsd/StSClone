extends SceneTree

const Save = preload("res://scripts/run_save.gd")

var checks := 0
var failures := 0

func _check(label: String, ok: bool) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("FAIL: " + label)

func _replace_bytes(path: String, bytes: PackedByteArray) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file != null:
		file.store_buffer(bytes)
		file.close()

func _initialize() -> void:
	var path := "user://run-save-test-%d.dat" % Time.get_ticks_usec()
	Save.remove(path)
	var first := {
		"version": 1, "seed": 42, "phase": "route", "hp": 64,
		"deck": ["bellHammer", {"card": "closeShutters", "upgraded": true}],
		"potions": [null, "sparkVial"], "stats": {"gold": 99, "won": false}
	}
	var second: Dictionary = first.duplicate(true)
	second["phase"] = "combat"
	second["hp"] = 47
	second["stats"]["gold"] = 121
	var third: Dictionary = second.duplicate(true)
	third["phase"] = "reward"
	third["hp"] = 31

	_check("new save path has no file", not Save.exists(path))
	_check("first write succeeds", Save.write(first, path)["ok"])
	var loaded: Dictionary = Save.read(path)
	_check("primitive snapshot round-trips", loaded["ok"]
		and loaded["snapshot"] == first and not loaded["recovered"])
	_check("active save exists", Save.exists(path))
	_check("second write replaces active", Save.write(second, path)["ok"])
	loaded = Save.read(path)
	_check("active is latest snapshot", loaded["ok"]
		and loaded["snapshot"] == second and not loaded["recovered"])
	_check("previous good save backed up", FileAccess.file_exists(path + ".bak"))

	var invalid := {"version": 1, "node": RefCounted.new()}
	_check("object storage rejected before write", not Save.write(invalid, path)["ok"])
	loaded = Save.read(path)
	_check("invalid write preserves active", loaded["ok"] and loaded["snapshot"] == second)
	var bad_key := {4: "numeric key"}
	_check("nonstrings keys rejected", not Save.write(bad_key, path)["ok"])
	_check("path traversal rejected", not Save.write(first, "user://../outside.dat")["ok"]
		and not Save.exists("user://../outside.dat"))
	_check("absolute path rejected", not Save.write(first, "C:/outside.dat")["ok"])

	_replace_bytes(path, PackedByteArray([1, 2, 3, 4]))
	loaded = Save.read(path)
	_check("corrupt active recovers prior good backup", loaded["ok"]
		and loaded["snapshot"] == first and loaded["recovered"])
	_check("new write over corrupt active succeeds", Save.write(third, path)["ok"])
	loaded = Save.read(path)
	_check("new active is readable", loaded["ok"] and loaded["snapshot"] == third
		and not loaded["recovered"])
	_replace_bytes(path, PackedByteArray([0, 0]))
	loaded = Save.read(path)
	_check("corrupt active never replaced known good backup", loaded["ok"]
		and loaded["snapshot"] == first and loaded["recovered"])

	# A missing active file also falls back without consuming the backup.
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	loaded = Save.read(path)
	_check("missing active recovers backup", loaded["ok"]
		and loaded["snapshot"] == first and loaded["recovered"])
	_check("backup alone counts as an existing save", Save.exists(path))

	# A fresh file has no backup. Damage it and confirm a clear read failure.
	var single := path + ".single"
	Save.remove(single)
	_check("single write succeeds", Save.write(first, single)["ok"])
	_replace_bytes(single, PackedByteArray([9, 8, 7]))
	_check("no valid backup reports failure", not Save.read(single)["ok"])
	_check("cleanup removes single save", Save.remove(single)["ok"]
		and not Save.exists(single))
	_check("cleanup removes active and backup", Save.remove(path)["ok"]
		and not Save.exists(path))

	print("Run save checks: ", checks, " total, ", failures, " failed")
	quit(1 if failures else 0)
