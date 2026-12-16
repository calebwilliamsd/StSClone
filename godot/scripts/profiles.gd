class_name Profiles
extends RefCounted

# Three profile slots. Each slot has its own run save and its own run history
# (records, oath unlocks and achievements). Settings are shared by all slots.
# Slot 1 uses the file names the game used before profiles existed, so a
# player's earlier run and records stay in Profile 1.
const RunSave = preload("res://scripts/run_save.gd")
const Ledger = preload("res://scripts/campaign_ledger.gd")
const Snapshot = preload("res://scripts/campaign_snapshot.gd")
const Characters = preload("res://scripts/characters.gd")
const Settings = preload("res://scripts/game_settings.gd")
const Localization = preload("res://scripts/localization.gd")

const SLOT_COUNT := 3

# The slot the title screen chose. The act screen reads its paths from it.
static var active := 1
# Tests point every slot at a scratch folder so real profiles stay untouched.
static var storage_override := ""

static func valid_slot(slot: Variant) -> bool:
	return slot is int and slot >= 1 and slot <= SLOT_COUNT

static func run_path(slot: int) -> String:
	if not storage_override.is_empty():
		return storage_override.path_join("profile-%d-run.dat" % slot)
	return RunSave.DEFAULT_PATH if slot == 1 else "user://bellwrought-run-profile%d.dat" % slot

static func ledger_path(slot: int) -> String:
	if not storage_override.is_empty():
		return storage_override.path_join("profile-%d-ledger.dat" % slot)
	return Ledger.DEFAULT_PATH if slot == 1 else "user://bellwrought-ledger-profile%d.dat" % slot

# The last slot the player used, kept in the settings file.
static func load_slot(settings_path := Settings.DEFAULT_PATH) -> int:
	return Settings.profile_slot_of(Settings.load_from(settings_path))

static func remember(slot: int, settings_path := Settings.DEFAULT_PATH) -> bool:
	if not valid_slot(slot):
		return false
	var settings := Settings.load_from(settings_path)
	settings.profile_slot = slot
	return Settings.save_to(settings, settings_path)

# The unfinished run at a save path, or an empty Dictionary.
static func run_info(path: String) -> Dictionary:
	if path.is_empty() or not RunSave.exists(path):
		return {}
	var restored := RunSave.read(path, Snapshot.restore)
	if not restored.ok:
		return {}
	var state: Dictionary = restored.run.state
	if state.result != null:
		return {}
	return {"character": Characters.profile(restored.run.character_id()).label,
		"act": state.act + 1, "hp": state.hp, "max_hp": state.maxHp}

static func run_summary(path: String) -> String:
	var info := run_info(path)
	if info.is_empty():
		return ""
	return Localization.text("RUN_SUMMARY") % [info.character, info.act, info.hp, info.max_hp]

static func summary(slot: int) -> Dictionary:
	var info := run_info(run_path(slot))
	var wins := 0
	var has_ledger := RunSave.exists(ledger_path(slot))
	if has_ledger:
		var receipt := RunSave.read(ledger_path(slot), Ledger.restore)
		if receipt.ok:
			wins = receipt.ledger.victories
	return {"slot": slot, "run": info, "wins": wins,
		"empty": info.is_empty() and not has_ledger and not RunSave.exists(run_path(slot))}

# The text on a slot's button: its name, its run or "Empty", and its wins.
static func describe(entry: Dictionary) -> String:
	var lines := [Localization.text("PROFILE_NAME") % entry.slot]
	if entry.empty:
		lines.append(Localization.text("PROFILE_EMPTY"))
		lines.append(" ")
	else:
		var info: Dictionary = entry.run
		if info.is_empty():
			lines.append(Localization.text("PROFILE_NO_RUN"))
		else:
			lines.append("%s · %s" % [info.character,
				Localization.text("PROFILE_RUN_LINE") % [info.act, info.hp, info.max_hp]])
		lines.append(Localization.text("PROFILE_WINS") % entry.wins)
	return "\n".join(lines)

# Removes a slot's run, its backup and its history. Settings are kept.
static func delete(slot: int) -> bool:
	if not valid_slot(slot):
		return false
	var run_removed: bool = RunSave.remove(run_path(slot)).ok
	var ledger_removed: bool = RunSave.remove(ledger_path(slot)).ok
	return run_removed and ledger_removed
