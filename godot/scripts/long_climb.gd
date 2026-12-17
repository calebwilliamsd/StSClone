extends RefCounted
# The long climb (campaign version 142): acts of fifteen rooms and a boss on a branching map, fights that do not
# repeat within an act, and the tables for its bigger rewards. Older versions keep act_map.gd and their own tables.

const ClimbCards = preload("res://scripts/climb_cards.gd")
const Campaign = preload("res://scripts/campaign.gd")

const LANES := 5
const PATHS := 7
const BOSS_FLOOR := 15
const TREASURE_FLOOR := 8
const REST_FLOOR := 14
# Elites and rests wait until the deck has had a few fights to grow.
const FIRST_HARD_FLOOR := 5
const MIN_ELITES := 3
const MIN_SHOPS := 2
const MIN_EVENTS := 4
const MAP_STREAM := 0x4c434c42
const ATTEMPTS := 300
# How often each kind is drawn for a room without a fixed kind.
const KIND_WEIGHTS := {"fight": 44, "event": 23, "elite": 13, "rest": 11, "shop": 9}
const NO_REPEAT := ["elite", "rest", "shop"]

# The first two fights of an act come from its gentle pool.
const GENTLE_FIGHTS := 2
const GENTLE := [
	["corroded", "rookery", Campaign.MIMIC_POOL],
	["kiln_sentries", "kiln_choir", Campaign.SLAG_HOUNDS],
	["hollow_watch", "hollow_procession", Campaign.VESPER_THIEVES],
]
const FIERCE := [
	["bell_escort", Campaign.BRINE_LEECHES, Campaign.TIDEGLASS_PATROL, Campaign.REEF_SHELLBACKS],
	[Campaign.KILN_SAPPERS, Campaign.CASTING_CREW, Campaign.EMBER_HUSKS],
	[Campaign.DIRGE_MOURNERS, Campaign.KNELL_ECHOES, Campaign.LANTERN_WAKE, Campaign.DUET_ENCOUNTER],
]
const ELITES := [
	["sexton", Campaign.LOCKWARDEN, Campaign.WRECK_CREW, Campaign.BARNACLE_HULK, Campaign.DROWNED_ANCHORITE],
	["kiln_elite", Campaign.SLAGWRIGHT, Campaign.BELLOWS_TWINS, Campaign.REFLUX_SMELTER, Campaign.KILN_COLOSSUS],
	["hollow_elite", Campaign.HUSH_ABBESS, Campaign.TOWER_CLOCK, Campaign.SILENT_VERGER, Campaign.BELFRY_WATCHMAN],
]

# Rewards.
const REST_PERCENT := 30
const BOSS_GOLD := 75
const STRONGBOX_GOLD := 45
const RELIC_CHOICES := 2
const BOSS_CARDS := 3
# The chance in percent that a reward card comes already upgraded, by act.
const UPGRADED_CHANCE := [0, 25, 45]
# Each common card offered makes the next rare a little likelier, until one appears.
const RARE_START := -4
const RARE_STEP := 1
const NEUTRAL_CHANCE := 25
const SHOP_OWN_CARDS := 4
const SHOP_POTIONS := 3
const SHOP_RELIC_PRICES := [95, 120, 145]

# Enemy toughness by hero: HP percent at each act's first room, at its last room, and for its boss.
const ENEMY_HP := {
	"bellkeeper": [[115, 170, 165], [240, 340, 370], [350, 460, 480]],
	"glasswright": [[100, 145, 140], [200, 275, 290], [300, 385, 400]],
	"mothbinder": [[100, 145, 140], [200, 270, 280], [300, 385, 400]],
	"starreader": [[115, 175, 175], [230, 315, 335], [340, 450, 470]],
}
const ATTACK_LIMIT := 24
# Extra damage on every enemy hit, in the same order.
const ENEMY_ATTACK := {
	"bellkeeper": [[1, 3, 3], [7, 12, 11], [17, 22, 21]],
	"glasswright": [[0, 2, 2], [3, 7, 7], [14, 20, 19]],
	"mothbinder": [[0, 2, 2], [3, 6, 6], [14, 20, 19]],
	"starreader": [[1, 4, 4], [5, 9, 9], [17, 23, 21]],
}

static func toughness(table: Dictionary, character: String, act: int, floor_index: int) -> int:
	var row: Array = table[character][clampi(act, 0, 2)]
	if floor_index >= BOSS_FLOOR:
		return row[2]
	return roundi(lerpf(row[0], row[1], floor_index / float(REST_FLOOR)))

static func generate(seed: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed ^ MAP_STREAM
	var floors: Array = []
	for _attempt in range(ATTEMPTS):
		floors = _paths(rng)
		if _fill(floors, rng):
			break
	return floors

# Walks several routes up the act. Each steps at most one lane and never crosses an earlier one.
static func _paths(rng: RandomNumberGenerator) -> Array:
	var links: Array = []
	for _floor in range(REST_FLOOR):
		links.append({})
	var used: Array = []
	for _floor in range(REST_FLOOR + 1):
		used.append({})
	var first_lane := -1
	for path in range(PATHS):
		var lane := rng.randi_range(0, LANES - 1)
		if path == 0:
			first_lane = lane
		elif path == 1 and lane == first_lane:
			lane = (lane + rng.randi_range(1, LANES - 1)) % LANES
		used[0][lane] = true
		for floor_index in range(REST_FLOOR):
			var steps := []
			for step in [-1, 0, 1]:
				var target: int = lane + step
				if target < 0 or target >= LANES:
					continue
				if step != 0 and links[floor_index].get(target, {}).has(lane):
					continue
				steps.append(target)
			var next_lane: int = steps[rng.randi_range(0, steps.size() - 1)]
			if not links[floor_index].has(lane):
				links[floor_index][lane] = {}
			links[floor_index][lane][next_lane] = true
			lane = next_lane
			used[floor_index + 1][lane] = true
	var floors: Array = []
	for floor_index in range(REST_FLOOR + 1):
		var rooms: Array[Dictionary] = []
		for lane in range(LANES):
			if not used[floor_index].has(lane):
				continue
			var onward: Array[String] = []
			if floor_index == REST_FLOOR:
				onward.append(room_id(BOSS_FLOOR, LANES / 2))
			else:
				for target in range(LANES):
					if links[floor_index].get(lane, {}).has(target):
						onward.append(room_id(floor_index + 1, target))
			rooms.append({"id": room_id(floor_index, lane), "kind": _fixed_kind(floor_index), "lane": lane, "next": onward})
		floors.append(rooms)
	var boss_next: Array[String] = []
	floors.append([{"id": room_id(BOSS_FLOOR, LANES / 2), "kind": "boss", "lane": LANES / 2, "next": boss_next}])
	return floors

static func room_id(floor_index: int, lane: int) -> String:
	return "f%d-l%d" % [floor_index, lane]

static func _fixed_kind(floor_index: int) -> String:
	return {0: "fight", TREASURE_FLOOR: "treasure", REST_FLOOR: "rest"}.get(floor_index, "")

# Gives every open room a kind. False when the act came out short of elites, merchants, events or rests.
static func _fill(floors: Array, rng: RandomNumberGenerator) -> bool:
	var counts := {"fight": 0, "event": 0, "elite": 0, "rest": 0, "shop": 0}
	for floor_index in range(1, REST_FLOOR):
		if floor_index == TREASURE_FLOOR:
			continue
		for room in floors[floor_index]:
			var barred := {}
			if floor_index < FIRST_HARD_FLOOR:
				barred["elite"] = true
				barred["rest"] = true
			if floor_index == 1:
				barred["shop"] = true
			if floor_index == REST_FLOOR - 1:
				barred["rest"] = true
			for parent in floors[floor_index - 1]:
				if room.id not in parent.next:
					continue
				if parent.kind in NO_REPEAT:
					barred[parent.kind] = true
				# The rooms a passage leads to differ, so every fork is a real choice.
				for sibling in floors[floor_index]:
					if sibling.id != room.id and sibling.id in parent.next and not sibling.kind.is_empty():
						barred[sibling.kind] = true
			var allowed := {}
			for kind in KIND_WEIGHTS:
				if not barred.has(kind):
					allowed[kind] = KIND_WEIGHTS[kind]
			room.kind = _draw(allowed if not allowed.is_empty() else {"fight": 1}, rng)
			counts[room.kind] += 1
	return counts.elite >= MIN_ELITES and counts.shop >= MIN_SHOPS and counts.event >= MIN_EVENTS and counts.rest >= 1 \
		and _fights_on_every_route(floors)

static func _draw(weights: Dictionary, rng: RandomNumberGenerator) -> String:
	var total := 0
	for kind in weights:
		total += weights[kind]
	var roll := rng.randi_range(0, total - 1)
	for kind in weights:
		roll -= weights[kind]
		if roll < 0:
			return kind
	return "fight"

# Even the calmest route has some fights to grow a deck, and the busiest is not all fights.
static func _fights_on_every_route(floors: Array) -> bool:
	var least := {}
	var most := {}
	for floor_index in range(floors.size() - 1, -1, -1):
		for room in floors[floor_index]:
			var low := 99
			var high := 0
			for id in room.next:
				low = mini(low, least[id])
				high = maxi(high, most[id])
			var own := int(room.kind in ["fight", "elite"])
			least[room.id] = own + (0 if room.next.is_empty() else low)
			most[room.id] = own + high
	for room in floors[0]:
		if least[room.id] < 4 or most[room.id] > 10:
			return false
	return true

# --- The gift at the gate ---------------------------------------------------------------------------

# What a new run can start with: two plain gifts, one gift with a price and one wager on a boss relic.
# `roll` gives a fresh number for each step and never touches the run's reward rolls.
static func gifts(run, roll: Callable) -> Array:
	var rares: Array = run._reward_pool().filter(func(id): return run._cards[id].get("rarity", "common") == "rare")
	var relics: Array = run._available_relics()
	var plain := [
		{"id": "vigor", "label": "A draught from the well", "max_hp": 9},
		{"id": "purse", "label": "A heavy purse", "gold": 110},
		{"id": "whetstone", "label": "The smith's blessing", "upgrades": 2},
		{"id": "pruning", "label": "A lighter pack", "remove_basics": 2},
		{"id": "belt", "label": "The apothecary's parcel", "potions": 3},
	]
	if not rares.is_empty():
		plain.append({"id": "rare", "label": "A rare card", "card": rares[roll.call(1) % rares.size()]})
	if relics.size() > 1:
		plain.append({"id": "keepsake", "label": "A traveler's keepsake", "relic": relics[roll.call(2) % relics.size()]})
	var found := [plain.pop_at(roll.call(3) % plain.size()), plain.pop_at(roll.call(4) % plain.size())]
	var priced := [
		{"id": "silt_purse", "label": "The dredger's hoard", "gold": 260,
			"card": ClimbCards.CURSES[roll.call(9) % ClimbCards.CURSES.size()]},
		{"id": "blood_smith", "label": "Temper yourself", "upgrades": 4, "lose_max_hp": 7},
	]
	if rares.size() > 1:
		priced.append({"id": "blood_rare", "label": "A costly lesson", "card": rares[roll.call(5) % rares.size()],
			"upgraded": true, "lose_max_hp": 6})
	if relics.size() > 1:
		var taken: Array = found.map(func(gift): return gift.get("relic", ""))
		var left := relics.filter(func(id): return id not in taken)
		priced.append({"id": "all_in", "label": "Empty your purse", "relic": left[roll.call(6) % left.size()], "lose_gold": true, "max_hp": 5})
	found.append(priced[roll.call(7) % priced.size()])
	var boss := []
	for id in run._relics:
		if run._relics[id].get("boss", false) and run._relics[id].introduced_in <= run.state.version:
			boss.append(id)
	boss.sort()
	var wager := {"id": "wager", "label": "Trade your keepsake", "relic": boss[roll.call(8) % boss.size()]}
	if run.state.relics.is_empty():
		# The Bellkeeper starts with no relic to trade, so the wager costs health instead.
		wager.label = "A wager with the tower"
		wager["lose_max_hp"] = 12
	else:
		wager["lose_relic"] = run.state.relics[0]
	found.append(wager)
	for gift in found:
		gift["detail"] = _gift_detail(run, gift)
	return found

static func _gift_detail(run, gift: Dictionary) -> String:
	var words: Array[String] = []
	if gift.has("lose_max_hp"):
		words.append("Lose %d maximum HP." % gift.lose_max_hp)
	if gift.has("lose_gold"):
		words.append("Lose all your gold.")
	if gift.has("lose_relic"):
		words.append("Give up %s." % run._relics[gift.lose_relic].name)
	if gift.has("max_hp"):
		words.append("Gain %d maximum HP." % gift.max_hp)
	if gift.has("gold"):
		words.append("Gain %d gold." % gift.gold)
	if gift.has("upgrades"):
		words.append("Upgrade %d random cards." % gift.upgrades)
	if gift.has("remove_basics"):
		words.append("Remove %d random starting cards." % gift.remove_basics)
	if gift.has("potions"):
		words.append("Fill your potion belt.")
	if gift.has("card"):
		var curse: bool = run._cards[gift.card].type == "curse"
		words.append("Add %s%s." % [run._cards[gift.card].name, ", a Curse" if curse else ("+" if gift.get("upgraded", false) else "")])
	if gift.has("relic"):
		words.append("Take %s%s. %s" % ["the boss relic " if run._relics[gift.relic].get("boss", false) else "",
			run._relics[gift.relic].name, run._relics[gift.relic].description])
	return " ".join(words)
