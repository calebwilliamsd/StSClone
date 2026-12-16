extends RefCounted
# Time boss relics (version 141): four relics any hero can take after an act's boss. Each bends how turns,
# draws and plays follow one another, and reads a run-long counter (state.bossGrowth[id]) that only climbs.
#   Stolen Hour: every few turns you end, the enemies are skipped and you take another turn at once.
#   Endless Ribbon: the cards you played last turn are the first cards you draw.
#   Chronicle Quill: each fight opens with free copies of the cards you played most in the last one.
#   Merging Forge: matching cards in your hand fuse into one card that resolves again and again.
# The helpers below repeat boss_relics.gd's small ones, since that script preloads this one.

const Characters = preload("res://scripts/characters.gd")

const STOLEN_HOUR := "boss_stolen_hour"
const ENDLESS_RIBBON := "boss_endless_ribbon"
const CHRONICLE_QUILL := "boss_chronicle_quill"
const MERGING_FORGE := "boss_merging_forge"
# The rule name of every boss relic in this file, matching each relic's "rule".
const RULES := [STOLEN_HOUR, ENDLESS_RIBBON, CHRONICLE_QUILL, MERGING_FORGE]

# Stolen Hour steals every 3rd turn you end. 6 Minutes make it every 2nd turn, and each 6 after that
# give stolen turns 1 more Energy.
const HOUR_PERIOD := 3
const HOUR_FLOOR := 2
const HOUR_STEP := 6
# Endless Ribbon: every 30 Loops draw 1 more card each turn.
const RIBBON_STEP := 30
# Chronicle Quill remembers 3 cards, plus 1 for every 4 Pages.
const QUILL_CARDS := 3
const QUILL_STEP := 4
# Merging Forge: every 8 Seams make fused cards resolve once more.
const FORGE_STEP := 8
# The most cards one turn's fusing may draw, as a guard; a hand can never hold more anyway.
const FORGE_DRAW_LIMIT := 20
# Hand size, as in combat_rules.gd (not preloaded here, since it preloads boss_relics.gd).
const HAND_LIMIT := 10

static func relics() -> Dictionary:
	return {
		"stolenHour": {"name": "Stolen Hour", "rule": STOLEN_HOUR,
			"description": "Every 3rd time you end your turn, the enemies don't act and you take another turn at once. Each stolen turn adds a Minute; 6 Minutes make it every 2nd turn, and each 6 more give stolen turns +1 Energy."},
		"endlessRibbon": {"name": "Endless Ribbon", "rule": ENDLESS_RIBBON,
			"description": "At the start of your turn, you draw the cards you played last turn first, the latest first. Each card that comes back adds a Loop, and every 30 Loops draw 1 more card each turn."},
		"chronicleQuill": {"name": "Chronicle Quill", "rule": CHRONICLE_QUILL,
			"description": "Each fight starts with copies of the 3 cards you played most last fight (at first, your costliest) in hand, free that turn and kept for the fight. Each fight adds a Page, and every 4 Pages remember 1 more card."},
		"mergingForge": {"name": "Merging Forge", "rule": MERGING_FORGE,
			"description": "At the start of your turn, matching cards in your hand fuse into one that resolves once more per copy, and you draw a card for each copy absorbed. Each fusion adds a Seam, and every 8 Seams make fused cards resolve once more."},
	}

# ---- Helpers (the same as boss_relics.gd's) ----

static func _held(state: Dictionary, rule: String) -> String:
	return state.get("rules", {}).get(rule, "")

static func _growth(state: Dictionary, id: String) -> int:
	return int(state.get("bossGrowth", {}).get(id, 0))

static func _grow(rules, state: Dictionary, id: String, amount := 1) -> void:
	if id.is_empty() or amount <= 0:
		return
	if not state.has("bossGrowth"):
		state["bossGrowth"] = {}
	state.bossGrowth[id] = _growth(state, id) + amount
	rules._log(state, "boss_growth", {"id": id, "amount": amount, "total": state.bossGrowth[id]})

static func _remember(state: Dictionary, id: String, value: Variant) -> void:
	if not state.has("bossMemory"):
		state["bossMemory"] = {}
	state.bossMemory[id] = value

# ---- Payoffs, read from the counters ----

# Every this many turn ends, one is stolen.
static func hour_period(state: Dictionary, id: String) -> int:
	return maxi(HOUR_FLOOR, HOUR_PERIOD - _growth(state, id) / HOUR_STEP)

# Extra Energy on a stolen turn: one per step past the floor.
static func hour_energy(state: Dictionary, id: String) -> int:
	return maxi(0, _growth(state, id) / HOUR_STEP - (HOUR_PERIOD - HOUR_FLOOR))

static func ribbon_draw(state: Dictionary, id: String) -> int:
	return _growth(state, id) / RIBBON_STEP

static func quill_cards(state: Dictionary, id: String) -> int:
	return QUILL_CARDS + _growth(state, id) / QUILL_STEP

static func forge_bonus(state: Dictionary, id: String) -> int:
	return _growth(state, id) / FORGE_STEP

# A card a hero's board has reshaped (a Crucible fusion, a hatched or dreamed form) is left alone.
static func _reshaped(instance: Dictionary) -> bool:
	return instance.has("form") or instance.has("dream") or instance.has("fused")

# Cards Merging Forge may fuse: plain Attacks and Skills.
static func _forgeable(rules, instance: Dictionary) -> bool:
	if _reshaped(instance):
		return false
	var card: Dictionary = rules._card_of(instance)
	return card.get("type") in ["attack", "skill"] and not card.get("unplayable", false)

static func _quill_key(instance: Dictionary) -> String:
	return str(instance.card) + ("+" if instance.get("upgraded", false) else "")

# ---- Hooks ----

static func fight_start(rules, state: Dictionary) -> void:
	var quill := _held(state, CHRONICLE_QUILL)
	if not quill.is_empty():
		_quill_open(rules, state, quill)
	if not _held(state, ENDLESS_RIBBON).is_empty():
		state["bossRibbon"] = []
	if not _held(state, STOLEN_HOUR).is_empty():
		state["bossHourEnds"] = 0

# Picks the remembered cards (with nothing remembered, the costliest in the deck), then starts this fight's count.
static func _quill_open(rules, state: Dictionary, id: String) -> void:
	var memory: Variant = state.get("bossMemory", {}).get(id)
	var tally: Dictionary = memory.tally if memory is Dictionary and memory.get("tally") is Dictionary else {}
	var counts := {}
	for key in tally:
		if rules.definitions.has(str(key).trim_suffix("+")) and int(tally[key]) > 0:
			counts[str(key)] = int(tally[key])
	if counts.is_empty():
		for instance in state.piles.draw:
			var card: Dictionary = rules._card_of(instance)
			if not _reshaped(instance) and card.get("type") in ["attack", "skill", "power"] and not card.get("unplayable", false):
				counts[_quill_key(instance)] = int(card.get("cost", 0))
	var picks: Array = counts.keys()
	picks.sort_custom(func(a, b): return counts[a] > counts[b] or (counts[a] == counts[b] and a < b))
	state["bossQuill"] = picks.slice(0, quill_cards(state, id))
	_remember(state, id, {"tally": {}})
	_grow(rules, state, id)

static func turn_start(rules, state: Dictionary) -> void:
	var ribbon := _held(state, ENDLESS_RIBBON)
	if not ribbon.is_empty() and state.has("bossRibbon"):
		_ribbon_rewind(rules, state, ribbon)

# Last turn's played cards leave the discard pile for the top of the draw pile, so the newest is drawn first.
static func _ribbon_rewind(rules, state: Dictionary, id: String) -> void:
	var played: Array = state.bossRibbon
	state.bossRibbon = []
	var back := []
	var discard: Array = state.piles.discard
	for uid in played:
		for index in range(discard.size()):
			if discard[index].uid == uid:
				state.piles.draw.append(discard.pop_at(index))
				back.append(uid)
				break
	state["bossRibbonBack"] = back
	if not back.is_empty():
		rules._log(state, "relic", {"id": id})

static func after_draw(rules, state: Dictionary) -> void:
	var quill := _held(state, CHRONICLE_QUILL)
	if not quill.is_empty() and state.has("bossQuill"):
		_quill_deal(rules, state, quill)
	var ribbon := _held(state, ENDLESS_RIBBON)
	if not ribbon.is_empty():
		var extra := ribbon_draw(state, ribbon)
		if extra > 0:
			rules._log(state, "relic", {"id": ribbon})
			rules._draw(state, extra)
		var back: Array = state.get("bossRibbonBack", [])
		state.erase("bossRibbonBack")
		_grow(rules, state, ribbon, state.piles.hand.filter(func(instance): return instance.uid in back).size())
	var forge := _held(state, MERGING_FORGE)
	if not forge.is_empty():
		_forge(rules, state, forge)
	var hour := _held(state, STOLEN_HOUR)
	if not hour.is_empty() and state.get("bossHourStolen", false):
		state.erase("bossHourStolen")
		var energy := hour_energy(state, hour)
		if energy > 0:
			state.energy += energy
			rules._log(state, "energy", {"source": hour, "amount": energy})

# The first turn's copies: free in hand while there is room, the rest on top of the draw pile.
static func _quill_deal(rules, state: Dictionary, id: String) -> void:
	var picks: Array = state.bossQuill
	state.erase("bossQuill")
	if picks.is_empty():
		return
	rules._log(state, "relic", {"id": id})
	for key in picks:
		var copy: Dictionary = rules._add_card(state, str(key).trim_suffix("+"), str(key).ends_with("+"))
		if state.piles.hand.size() < HAND_LIMIT:
			copy["free"] = true
			state.piles.hand.append(copy)
		else:
			state.piles.draw.append(copy)
		rules._log(state, "boss_copy", {"id": id, "card": rules._card_of(copy).name, "uid": copy.uid})

# Fuses matching pairs until none are left, drawing a card for each copy absorbed (which may make new pairs).
static func _forge(rules, state: Dictionary, id: String) -> void:
	var hand: Array = state.piles.hand
	var draws := 0
	while true:
		var pair := _forge_pair(rules, hand)
		if pair.is_empty():
			break
		var keep: Dictionary = hand[pair[0]]
		var absorbed: Dictionary = hand.pop_at(pair[1])
		keep["bossForge"] = int(keep.get("bossForge", 0)) + int(absorbed.get("bossForge", 0)) + 1
		# The absorbed copy is set aside, in no pile, until the fight ends.
		if not state.has("bossForgeAside"):
			state["bossForgeAside"] = []
		state.bossForgeAside.append(absorbed)
		rules._log(state, "boss_fuse", {"id": id, "card": rules._card_of(keep).name, "uid": keep.uid,
			"absorbed": absorbed.uid, "copies": int(keep.bossForge) + 1})
		_grow(rules, state, id)
		if draws < FORGE_DRAW_LIMIT:
			draws += 1
			rules._draw(state, 1)

static func _forge_pair(rules, hand: Array) -> Array:
	for first in range(hand.size()):
		if not _forgeable(rules, hand[first]):
			continue
		for second in range(first + 1, hand.size()):
			if hand[second].card == hand[first].card and hand[second].upgraded == hand[first].upgraded \
					and _forgeable(rules, hand[second]):
				return [first, second]
	return []

# How many more times a played card resolves (called through boss_relics.gd's extra_repeats).
static func extra_repeats(_rules, state: Dictionary, instance: Dictionary, card: Dictionary) -> int:
	var forge := _held(state, MERGING_FORGE)
	var copies := int(instance.get("bossForge", 0))
	if forge.is_empty() or copies <= 0 or card.get("type") == "power":
		return 0
	return copies + forge_bonus(state, forge)

static func card_played(_rules, _state: Dictionary, _card: Dictionary) -> void:
	pass

static func card_resolved(_rules, state: Dictionary, _card: Dictionary, instance: Dictionary) -> void:
	if not _held(state, ENDLESS_RIBBON).is_empty() and state.has("bossRibbon"):
		var discard: Array = state.piles.discard
		if not discard.is_empty() and discard[-1].uid == instance.uid:
			state.bossRibbon.append(instance.uid)
	var quill := _held(state, CHRONICLE_QUILL)
	if not quill.is_empty() and not _reshaped(instance):
		var memory: Variant = state.get("bossMemory", {}).get(quill)
		var tally: Dictionary = memory.tally if memory is Dictionary and memory.get("tally") is Dictionary else {}
		var key := _quill_key(instance)
		tally[key] = int(tally.get(key, 0)) + 1
		_remember(state, quill, {"tally": tally})

static func hit_bonus(_rules, _state: Dictionary) -> int:
	return 0

static func enemy_hit(_rules, _state: Dictionary, _enemy: Dictionary, _index: int, _loss: int) -> void:
	pass

static func enemy_died(_rules, _state: Dictionary, _enemy: Dictionary, _index: int) -> void:
	pass

static func player_hit(_rules, _state: Dictionary, _loss: int, _absorbed: int, _source: String) -> void:
	pass

static func turn_end(_rules, _state: Dictionary) -> void:
	pass

# Called through boss_relics.gd's steals_turn once the hand is put away and before any enemy acts.
# Counts the turn's end; on every Nth, the enemies are skipped and the hero takes another turn at once.
static func steals_turn(rules, state: Dictionary) -> bool:
	var hour := _held(state, STOLEN_HOUR)
	if hour.is_empty() or not state.has("bossHourEnds"):
		return false
	# Turns ended since the last stolen one, so a period that shrinks mid-fight never steals twice in a row.
	state.bossHourEnds += 1
	if int(state.bossHourEnds) < hour_period(state, hour):
		return false
	state.bossHourEnds = 0
	rules._log(state, "relic", {"id": hour})
	rules._log(state, "boss_stolen_turn", {"id": hour, "turn": int(state.turn) + 1})
	_grow(rules, state, hour)
	state["bossHourStolen"] = true
	return true
