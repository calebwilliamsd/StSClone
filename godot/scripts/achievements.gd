extends RefCounted

# Achievements and lifetime statistics, kept in the run ledger. Both only read
# a finished run, so they never change play. Older ledgers that lack them are
# filled in from the runs they still hold.
const Campaign = preload("res://scripts/campaign.gd")
const Characters = preload("res://scripts/characters.gd")

const LEAN_DECK := 15
const RELIC_HOARD := 15
const HEAVY_PURSE := 500
const OATH_MARKS := [5, 10, 15]

static func list() -> Array:
	var found: Array = [
		{"id": "first_victory", "name": "The Quiet Tower", "text": "Win a full campaign."},
		{"id": "reach_kilnward", "name": "Past the Tideworks", "text": "Reach the Kilnward."},
		{"id": "reach_belfry", "name": "Under the Bells", "text": "Reach the Mute Belfry."},
	]
	for id in Characters.IDS:
		var label: String = Characters.profile(id).label
		found.append({"id": "win_" + id, "name": "%s's Toll" % label,
			"text": "Win a full campaign as the %s." % label})
	found.append({"id": "all_four", "name": "Four Voices", "text": "Win a full campaign with every character."})
	for mark in OATH_MARKS:
		found.append({"id": "oath_%d" % mark, "name": "Sworn to %s" % Campaign.oath(mark).name,
			"text": "Win a full campaign under oath %d (%s) or higher." % [mark, Campaign.oath(mark).name]})
	var last: int = Campaign.OATHS.size() - 1
	found.append({"id": "oath_final", "name": "The Last Oath",
		"text": "Win a full campaign under %s." % Campaign.oath(last).name})
	found.append({"id": "engine_stopped", "name": "Engine Stopped", "text": "Win the Underworks trial after a campaign."})
	found.append({"id": "lean_deck", "name": "Light Satchel",
		"text": "Win a full campaign with %d or fewer cards in the deck." % LEAN_DECK})
	found.append({"id": "full_health", "name": "Not a Scratch", "text": "Win a full campaign at full HP."})
	found.append({"id": "relic_hoard", "name": "Cabinet of Curios",
		"text": "Win a full campaign holding %d or more relics." % RELIC_HOARD})
	found.append({"id": "heavy_purse", "name": "Heavy Purse",
		"text": "Finish a run with %d or more gold." % HEAVY_PURSE})
	return found

static func ids() -> Array:
	return list().map(func(entry): return entry.id)

# The facts about a finished run that achievements and statistics use. Fields
# an old history entry lacks are left out, and the checks that need them skip.
static func summary_of_state(state: Dictionary) -> Dictionary:
	var summary := {
		"won": state.result == "victory" and state.get("actCount", Campaign.ACTS.size()) == Campaign.ACTS.size(),
		"act": state.act, "difficulty": state.difficulty, "rooms": state.roomsCleared,
		"hp": state.hp, "gold": state.gold,
		"character": state.get("character", Characters.BELLKEEPER),
		"trial": state.get("trial_result")}
	if state.has("maxHp"):
		summary.max_hp = state.maxHp
	if state.get("deck") is Array:
		summary.deck_size = state.deck.size()
	if state.get("relics") is Array:
		summary.relics = state.relics.size()
	return summary

static func summary_of_entry(entry: Dictionary) -> Dictionary:
	return {
		"won": entry.result == "victory" and entry.act == Campaign.ACTS.size() - 1,
		"act": entry.act, "difficulty": entry.difficulty, "rooms": entry.rooms,
		"hp": entry.hp, "gold": entry.gold,
		"character": entry.get("character", Characters.BELLKEEPER), "trial": entry.get("trial")}

static func fresh_stats() -> Dictionary:
	var stats := {}
	for id in Characters.IDS:
		stats[id] = {"runs": 0, "victories": 0, "best_oath": -1, "furthest_act": 0, "fewest_rooms": 0, "trials": 0}
	return stats

static func add_to_stats(stats: Dictionary, run: Dictionary) -> Dictionary:
	var updated := stats.duplicate(true)
	var line: Dictionary = updated[run.character]
	line.runs += 1
	line.furthest_act = maxi(line.furthest_act, run.act)
	if run.won:
		line.victories += 1
		line.best_oath = maxi(line.best_oath, run.difficulty)
		line.fewest_rooms = run.rooms if line.fewest_rooms == 0 else mini(line.fewest_rooms, run.rooms)
	if run.get("trial") == "victory":
		line.trials += 1
	return updated

static func earned(run: Dictionary, stats: Dictionary) -> Array:
	var found: Array = []
	if run.act >= 1:
		found.append("reach_kilnward")
	if run.act >= 2:
		found.append("reach_belfry")
	if run.gold >= HEAVY_PURSE:
		found.append("heavy_purse")
	if run.get("trial") == "victory":
		found.append("engine_stopped")
	if not run.won:
		return found
	found.append("first_victory")
	found.append("win_" + run.character)
	if Characters.IDS.all(func(id): return stats[id].victories > 0):
		found.append("all_four")
	for mark in OATH_MARKS:
		if run.difficulty >= mark:
			found.append("oath_%d" % mark)
	if run.difficulty == Campaign.OATHS.size() - 1:
		found.append("oath_final")
	if run.has("deck_size") and run.deck_size <= LEAN_DECK:
		found.append("lean_deck")
	if run.has("max_hp") and run.hp >= run.max_hp:
		found.append("full_health")
	if run.has("relics") and run.relics >= RELIC_HOARD:
		found.append("relic_hoard")
	return found

# Adds one finished run to the ledger's statistics and achievements. Returns
# the ledger and the achievements this run earned for the first time.
static func record(ledger: Dictionary, run: Dictionary, date: String) -> Dictionary:
	var updated := ledger.duplicate(true)
	updated.stats = add_to_stats(updated.stats, run)
	var fresh: Array = []
	for id in earned(run, updated.stats):
		if not updated.achievements.has(id):
			updated.achievements[id] = date
			fresh.append(id)
	return {"ledger": updated, "earned": fresh}

# Fills in statistics and achievements for a ledger saved before they
# existed, from the runs it still holds, oldest first.
static func backfill(ledger: Dictionary) -> Dictionary:
	var updated := ledger.duplicate(true)
	updated.stats = fresh_stats()
	updated.achievements = {}
	var entries: Array = updated.history.duplicate()
	entries.reverse()
	for entry in entries:
		updated = record(updated, summary_of_entry(entry), entry.date).ledger
	return updated

static func valid_stats(value: Variant) -> bool:
	if not value is Dictionary or value.size() != Characters.IDS.size():
		return false
	for id in Characters.IDS:
		var line: Variant = value.get(id)
		if not line is Dictionary or line.size() != 6:
			return false
		for key in ["runs", "victories", "furthest_act", "fewest_rooms", "trials"]:
			if not line.get(key) is int or line[key] < 0:
				return false
		if not line.get("best_oath") is int or line.best_oath < -1 or line.best_oath >= Campaign.OATHS.size() \
				or line.victories > line.runs or line.furthest_act >= Campaign.ACTS.size():
			return false
	return true

static func valid_achievements(value: Variant) -> bool:
	if not value is Dictionary:
		return false
	var known := ids()
	for id in value:
		if not id is String or not known.has(id) or not value[id] is String:
			return false
	return true
