extends RefCounted

const Campaign = preload("res://scripts/campaign.gd")
const Characters = preload("res://scripts/characters.gd")
const Achievements = preload("res://scripts/achievements.gd")
const DEFAULT_PATH := "user://bellwrought-ledger.dat"
const RECORD_LIMIT := 20

static func fresh() -> Dictionary:
	return {"version": 1, "highest_oath": 0, "attempts": 0, "victories": 0, "history": [],
		"stats": Achievements.fresh_stats(), "achievements": {}}

static func restore(value: Dictionary) -> Dictionary:
	if not valid(value):
		return {"ok": false, "reason": "The saved run history is invalid."}
	var ledger := value
	if not ledger.has("stats") or not ledger.has("achievements"):
		ledger = Achievements.backfill(value)
	var highest: int = ledger.highest_oath
	var old_caps := [Campaign.EMPTY_PURSE, Campaign.ALARM_BELLS, Campaign.HEAVY_DRAW, Campaign.RISING_TOLL]
	if highest in old_caps and ledger.history.any(func(entry):
			return entry.difficulty == highest and entry.result == "victory" \
				and entry.act == Campaign.ACTS.size() - 1):
		ledger = ledger.duplicate(true)
		ledger.highest_oath += 1
	return {"ok": true, "ledger": ledger}

static func valid(value: Variant) -> bool:
	if not value is Dictionary or value.get("version") != 1 \
			or not _count(value.get("attempts")) or not _count(value.get("victories")) \
			or value.victories > value.attempts or not _count(value.get("highest_oath")) \
			or value.highest_oath >= Campaign.OATHS.size() or not value.get("history") is Array \
			or value.history.size() > RECORD_LIMIT:
		return false
	if value.has("stats") != value.has("achievements") or (value.has("stats") \
			and (not Achievements.valid_stats(value.stats) or not Achievements.valid_achievements(value.achievements))):
		return false
	for entry in value.history:
		if not entry is Dictionary or not entry.get("id") is String or not entry.get("date") is String \
				or entry.get("result") not in ["victory", "defeat"]:
			return false
		for key in ["seed", "act", "difficulty", "rooms", "hp", "gold"]:
			if not _count(entry.get(key)):
				return false
		if entry.act >= Campaign.ACTS.size() or entry.difficulty >= Campaign.OATHS.size():
			return false
		if entry.has("trial") and (entry.result != "victory" or entry.trial not in ["victory", "defeat"]):
			return false
		if entry.has("character") and not Characters.valid(entry.character):
			return false
	return true

static func _count(value: Variant) -> bool:
	return value is int and value >= 0

static func record(ledger: Dictionary, attempt_id: String, run: Dictionary, date: String) -> Dictionary:
	if attempt_id.is_empty() or run.result not in ["victory", "defeat"]:
		return ledger
	for entry in ledger.history:
		if entry.id == attempt_id:
			return ledger
	var updated := ledger.duplicate(true)
	if not updated.has("stats") or not updated.has("achievements"):
		updated = Achievements.backfill(updated)
	updated.attempts += 1
	if run.result == "victory" and run.actCount == Campaign.ACTS.size():
		updated.victories += 1
		updated.highest_oath = maxi(updated.highest_oath, mini(run.difficulty + 1, Campaign.OATHS.size() - 1))
	updated.history.push_front({
		"id": attempt_id, "date": date, "result": run.result, "seed": run.seed, "act": run.act,
		"difficulty": run.difficulty, "rooms": run.roomsCleared, "hp": run.hp, "gold": run.gold
	})
	if run.get("trial_result") != null:
		updated.history[0]["trial"] = run.trial_result
	if run.has("character"):
		updated.history[0]["character"] = run.character
	if updated.history.size() > RECORD_LIMIT:
		updated.history.pop_back()
	return Achievements.record(updated, Achievements.summary_of_state(run), date).ledger
