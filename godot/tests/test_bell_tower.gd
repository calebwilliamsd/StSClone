extends SceneTree

# Checks the Bellkeeper's Bell (version 134): Peals from exhausted cards, rings and chords,
# the new card pool and starter deck, the retired older pool, and that older runs keep their cards.

const Rules = preload("res://scripts/combat_rules.gd")
const Content = preload("res://scripts/game_content.gd")
const Characters = preload("res://scripts/characters.gd")
const Run = preload("res://scripts/act_run.gd")
const BellTower = preload("res://scripts/bell_tower_cards.gd")

const DECK := ["clapperStrike", "clapperStrike", "clapperStrike", "clapperStrike", "clapperStrike",
	"tollGuard", "tollGuard", "tollGuard", "tollGuard", "tollGuard"]

var failures := 0
var passes := 0

func _check(ok: bool, label: String) -> void:
	if ok:
		passes += 1
	else:
		failures += 1
		push_error("FAIL: " + label)
		print("FAIL: " + label)

func _fight(rules: Rules, deck := DECK, enemy_hp := 200, character := Characters.BELLKEEPER) -> Dictionary:
	var state: Dictionary = rules.start({"seed": 7, "encounter": "rookery", "deck": deck, "relics": [],
		"potions": [], "hp": 50, "maxHp": 64, "character": character})
	for enemy in state.enemies:
		enemy.hp = enemy_hp
		enemy.maxHp = enemy_hp
	return state

func _living(state: Dictionary) -> int:
	for index in range(state.enemies.size()):
		if state.enemies[index].hp > 0:
			return index
	return -1

# Puts a fresh copy of the card in hand and plays it, with plenty of Energy.
func _give_and_play(rules: Rules, state: Dictionary, card_id: String, upgraded := false) -> bool:
	var instance: Dictionary = rules._add_card(state, card_id, upgraded)
	state.piles.hand.append(instance)
	state.energy = 9
	var aim: Variant = null
	if rules._needs_target(rules._card_of(instance).effects, ""):
		aim = _living(state)
	return rules.dispatch(state, {"type": "play", "uid": instance.uid, "target": aim}).ok

func _enemy_hp(state: Dictionary) -> int:
	return state.enemies.reduce(func(total, enemy): return total + int(enemy.hp), 0)

func _rings(state: Dictionary) -> Array:
	return state.events.filter(func(event): return event.kind == "bell_ring")

func _initialize() -> void:
	var rules := Rules.new()
	_check(rules.validation_error.is_empty(), "content validates: " + str(rules.validation_error))
	_pool_checks()
	_bell_checks(rules)
	_card_checks(rules)
	_run_checks()
	print("test_bell_tower: %d passed, %d failed" % [passes, failures])
	quit(1 if failures > 0 else 0)

func _pool_checks() -> void:
	var cards := Content.cards()
	var pool := BellTower.cards()
	_check(pool.size() >= 30, "the Bell pool has at least 30 cards")
	var counts := {"basic": 0, "common": 0, "uncommon": 0, "rare": 0}
	for id in pool:
		var card: Dictionary = cards[id]
		counts[card.rarity] += 1
		_check(card.get("introduced_in") == Characters.BELL_TOWER_VERSION, id + " arrives with the Bell")
		_check(not card.has("character"), id + " belongs to the Bellkeeper")
		_check(not card.has("retired_in"), id + " is not retired")
		_check(card.has("upgrade") and not card.upgrade.effects.is_empty(), id + " has an upgrade")
		_check(int(card.cost) <= 2, id + " costs 2 or less")
	_check(counts.common >= 10 and counts.uncommon >= 10 and counts.rare >= 5, "rarities are spread: " + str(counts))
	for id in ["bellHammer", "closeShutters", "hookAndBrace", "tollTwice", "cathedralSweep"]:
		_check(cards[id].get("retired_in") == Characters.BELL_TOWER_VERSION, id + " leaves new runs")
	for id in cards:
		if cards[id].get("character") == Characters.GLASSWRIGHT:
			_check(not cards[id].has("retired_in") or cards[id].retired_in != Characters.BELL_TOWER_VERSION,
				"Glasswright cards stay")
			break
	_check(Content.starting_deck(Characters.BELLKEEPER, true, true, Characters.BELL_TOWER_VERSION) == BellTower.starting_deck(),
		"the new starter deck")
	_check(Content.starting_deck(Characters.BELLKEEPER, true, true, Characters.ACT_CURVE_VERSION).has("bellHammer"), "older starter deck kept")

func _bell_checks(rules: Rules) -> void:
	var state := _fight(rules)
	_check(state.has("bell"), "a Bellkeeper with Bell cards has a Bell")
	_check(not _fight(rules, ["bellHammer", "closeShutters"]).has("bell"), "an older deck has no Bell")
	_check(not _fight(rules, Content.starting_deck(Characters.GLASSWRIGHT), 200, Characters.GLASSWRIGHT).has("bell"),
		"only the Bellkeeper has a Bell")

	# Three exhausted Attacks ring brass: 6 damage to every enemy for each.
	state = _fight(rules)
	var before := _enemy_hp(state)
	_give_and_play(rules, state, "shatteredToll")
	_give_and_play(rules, state, "shatteredToll")
	_check(state.bell.peals == ["brass", "brass"], "two brass Peals: " + str(state.bell.peals))
	_give_and_play(rules, state, "shatteredToll")
	_check(state.bell.peals.is_empty(), "the third Peal rings the Bell")
	var living: int = state.enemies.filter(func(enemy): return enemy.hp > 0).size()
	_check(before - _enemy_hp(state) == 27 + 18 * living, "brass ring deals 18 to each enemy: %d" % (before - _enemy_hp(state)))
	_check(_rings(state).size() == 1 and not _rings(state)[0].chord, "one plain ring")

	# A chord pays double: brass 12, silver 12 Block, gold 2 draws.
	state = _fight(rules)
	state.piles.hand.clear()
	var block_before: int = state.player.block
	_give_and_play(rules, state, "counterpoint")
	_check(_rings(state).size() == 1 and _rings(state)[0].chord, "Counterpoint plus its own Peal plays a chord")
	_check(state.player.block - block_before == 12, "chord silver gives 12 Block")
	_check(state.piles.hand.size() == 2, "chord gold draws 2: %d" % state.piles.hand.size())
	_check(state.bell.chords == 1, "the chord is counted")

	# Grace Note fills the tone the Bell lacks, and Tuning Fork fixes a repeat.
	state = _fight(rules)
	_give_and_play(rules, state, "graceNote")
	_check(state.bell.peals == ["gold", "silver"], "Grace Note adds gold, then pealed silver: " + str(state.bell.peals))
	state = _fight(rules)
	state.bell.peals = ["silver", "silver"]
	_give_and_play(rules, state, "tuningFork")
	_check(state.bell.peals == ["silver", "gold"], "Tuning Fork retunes the repeat: " + str(state.bell.peals))

	# Ring Out rings early with two Peals.
	state = _fight(rules)
	state.bell.peals = ["brass", "silver"]
	_give_and_play(rules, state, "ringOut")
	_check(_rings(state).size() == 1 and state.bell.peals.is_empty(), "Ring Out rings with two Peals")

	# Recast cards peal again when they are exhausted a second time.
	state = _fight(rules)
	_give_and_play(rules, state, "hammerOn")
	_check(state.piles.exhaust[-1].get("pealed", false), "an exhausted card is marked as pealed")
	var instance: Dictionary = state.piles.exhaust.pop_back()
	instance.erase("pealed")
	state.piles.hand.append(instance)
	state.energy = 3
	rules.dispatch(state, {"type": "play", "uid": instance.uid, "target": _living(state)})
	_check(state.bell.peals == ["brass", "brass"], "a returned card peals again")

func _card_checks(rules: Rules) -> void:
	# Brazen Peal raises brass damage to 8.
	var state := _fight(rules)
	_give_and_play(rules, state, "brazenPeal")
	state.bell.peals = ["brass", "brass", "brass"]
	var before := _enemy_hp(state)
	rules._toll_bell(state)
	var living: int = state.enemies.filter(func(enemy): return enemy.hp > 0).size()
	_check(before - _enemy_hp(state) == 24 * living, "Brazen Peal: 24 to each enemy")

	# Sanctuary Toll keeps silver Block through the next turn.
	state = _fight(rules)
	_give_and_play(rules, state, "sanctuaryToll")
	state.bell.peals = ["silver", "silver", "silver"]
	rules._toll_bell(state)
	_check(int(state.get("setBlock", 0)) == 18, "Sanctuary Toll keeps 18 Block")

	# Vesper heals per silver Peal.
	state = _fight(rules)
	_give_and_play(rules, state, "vesper")
	state.player.hp = 40
	state.bell.peals = ["silver", "silver", "brass"]
	rules._toll_bell(state)
	_check(state.player.hp == 42, "Vesper heals 2")

	# Crescendo grows each chord by half.
	state = _fight(rules, DECK, 500)
	_give_and_play(rules, state, "crescendo")
	state.bell.peals = ["brass", "silver", "gold"]
	rules._toll_bell(state)
	state.bell.peals = ["brass", "silver", "gold"]
	var hp_before := _enemy_hp(state)
	rules._toll_bell(state)
	living = state.enemies.filter(func(enemy): return enemy.hp > 0).size()
	_check(hp_before - _enemy_hp(state) == 18 * living, "second Crescendo chord deals 18 each")

	# Hymn gives Energy on a chord, and Grand Carillon rings twice.
	state = _fight(rules)
	_give_and_play(rules, state, "hymn")
	state.energy = 0
	state.bell.peals = ["brass", "silver", "gold"]
	rules._toll_bell(state)
	_check(state.energy == 1, "Hymn: 1 Energy per chord")
	state = _fight(rules)
	_give_and_play(rules, state, "grandCarillon")
	state.bell.peals.append("brass")
	state.bell.peals.append("brass")
	rules._toll_bell(state)
	_check(_rings(state).size() == 2, "Grand Carillon rings twice")

	# Clangor exhausts the hand, and every Attack in it hits everything.
	state = _fight(rules)
	state.piles.hand.clear()
	for id in ["clapperStrike", "clapperStrike", "tollGuard"]:
		state.piles.hand.append(rules._add_card(state, id))
	before = _enemy_hp(state)
	_give_and_play(rules, state, "clangor")
	_check(state.piles.hand.size() <= 2, "Clangor empties the hand before the ring draws")
	_check(_rings(state).size() >= 1, "Clangor's four exhausted cards ring the Bell")
	_check(_enemy_hp(state) < before, "Clangor deals damage")

	# Knell and Votive count Peals.
	state = _fight(rules)
	state.bell.peals = ["brass", "silver"]
	before = _enemy_hp(state)
	_give_and_play(rules, state, "knell")
	_check(before - _enemy_hp(state) == 11, "Knell: 5 + 3 per Peal")
	state = _fight(rules)
	state.bell.peals = ["brass", "silver"]
	var block := int(state.player.block)
	_give_and_play(rules, state, "votive")
	_check(int(state.player.block) - block == 9, "Votive: 3 + 3 per Peal")

	# Every card in the pool can be played without errors.
	for id in BellTower.cards():
		for upgraded in [false, true]:
			state = _fight(rules)
			_check(_give_and_play(rules, state, id, upgraded), "%s%s plays" % [id, "+" if upgraded else ""])

	# The view shows the Bell.
	state = _fight(rules)
	state.bell.peals = ["gold"]
	var seen: Dictionary = rules.view(state)
	_check(seen.has("bell") and seen.bell.peals == ["gold"] and not seen.bell.has("ringing"), "the view shows the Bell")

func _run_checks() -> void:
	var run := Run.new(9, [], 3, 0, Characters.BELL_TOWER_VERSION, Characters.BELLKEEPER)
	_check(run.state.deck.map(func(entry): return entry.card if entry is Dictionary else entry) == BellTower.starting_deck(),
		"a new run starts with the Bell deck")
	_check(run.state.maxHp == 64, "the Bellkeeper keeps 64 HP")
	var offered: Array = run._draftable_cards(Characters.BELLKEEPER)
	_check(offered.size() >= 28, "rewards draw from the Bell pool: %d" % offered.size())
	_check(offered.all(func(id): return Content.cards()[id].get("bell", false)), "rewards offer only Bell cards")
	var old := Run.new(9, [], 3, 0, Characters.ACT_CURVE_VERSION, Characters.BELLKEEPER)
	var old_offer: Array = old._draftable_cards(Characters.BELLKEEPER)
	_check(old_offer.has("tollTwice") and not old_offer.has("hammerOn"), "an older run keeps its own pool")
	_check(old.state.deck.any(func(entry): return (entry.card if entry is Dictionary else entry) == "bellHammer"),
		"an older run keeps its own starter deck")
