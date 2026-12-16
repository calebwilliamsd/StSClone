extends SceneTree

# Checks the Glasswright's Crucible (version 135): Fuse, the furnace's tints, Heat that vents at 10,
# the new card pool and starter deck, the retired older pool, and that older runs keep their cards.

const Rules = preload("res://scripts/combat_rules.gd")
const Content = preload("res://scripts/game_content.gd")
const Characters = preload("res://scripts/characters.gd")
const Run = preload("res://scripts/act_run.gd")
const Crucible = preload("res://scripts/crucible_cards.gd")

const DECK := ["blowpipe", "blowpipe", "blowpipe", "blowpipe", "blowpipe",
	"glaze", "glaze", "glaze", "glaze", "glaze"]

var failures := 0
var passes := 0

func _check(ok: bool, label: String) -> void:
	if ok:
		passes += 1
	else:
		failures += 1
		push_error("FAIL: " + label)
		print("FAIL: " + label)

func _fight(rules: Rules, deck := DECK, enemy_hp := 200, character := Characters.GLASSWRIGHT, relics := []) -> Dictionary:
	var state: Dictionary = rules.start({"seed": 7, "encounter": "rookery", "deck": deck, "relics": relics,
		"potions": [], "hp": 50, "maxHp": 66, "character": character})
	for enemy in state.enemies:
		enemy.hp = enemy_hp
		enemy.maxHp = enemy_hp
	return state

func _living(state: Dictionary) -> int:
	for index in range(state.enemies.size()):
		if state.enemies[index].hp > 0:
			return index
	return -1

func _give(rules: Rules, state: Dictionary, card_id: String, upgraded := false) -> Dictionary:
	var instance: Dictionary = rules._add_card(state, card_id, upgraded)
	state.piles.hand.append(instance)
	return instance

func _play(rules: Rules, state: Dictionary, instance: Dictionary) -> bool:
	var aim: Variant = null
	if rules._needs_target(rules._card_of(instance).effects, ""):
		aim = _living(state)
	return rules.dispatch(state, {"type": "play", "uid": instance.uid, "target": aim}).ok

# Puts a fresh copy of the card in hand and plays it, with plenty of Energy.
func _give_and_play(rules: Rules, state: Dictionary, card_id: String, upgraded := false) -> bool:
	var instance := _give(rules, state, card_id, upgraded)
	state.energy = 9
	return _play(rules, state, instance)

func _enemy_hp(state: Dictionary) -> int:
	return state.enemies.reduce(func(total, enemy): return total + int(enemy.hp), 0)

func _alive(state: Dictionary) -> int:
	return state.enemies.filter(func(enemy): return enemy.hp > 0).size()

func _fuse(rules: Rules, state: Dictionary, first: Dictionary, second: Dictionary) -> Dictionary:
	return rules.dispatch(state, {"type": "fuse", "uids": [first.uid, second.uid]})

func _initialize() -> void:
	var rules := Rules.new()
	_check(rules.validation_error.is_empty(), "content validates: " + str(rules.validation_error))
	_pool_checks()
	_heat_checks(rules)
	_fuse_checks(rules)
	_card_checks(rules)
	_run_checks()
	print("test_glass_crucible: %d passed, %d failed" % [passes, failures])
	quit(1 if failures > 0 else 0)

func _pool_checks() -> void:
	var cards := Content.cards()
	var pool := Crucible.cards()
	_check(pool.size() >= 30 and pool.size() <= 34, "the Crucible pool has 30 to 34 cards: %d" % pool.size())
	var counts := {"basic": 0, "common": 0, "uncommon": 0, "rare": 0}
	var expensive := 0
	for id in pool:
		_check(cards.has(id) and cards[id].get("crucible", false), id + " is in the game's cards")
		var card: Dictionary = cards[id]
		counts[card.rarity] += 1
		expensive += int(card.cost >= 2)
		_check(card.get("introduced_in") == Characters.GLASS_CRUCIBLE_VERSION, id + " arrives with the Crucible")
		_check(card.get("character") == Characters.GLASSWRIGHT, id + " belongs to the Glasswright")
		_check(not card.has("retired_in"), id + " is not retired")
		_check(card.has("upgrade") and not card.upgrade.effects.is_empty(), id + " has an upgrade")
		_check(int(card.cost) <= 2, id + " costs 2 or less")
	_check(counts == {"basic": 2, "common": 11, "uncommon": 13, "rare": 6}, "rarities are spread: " + str(counts))
	_check(expensive <= 6, "most cards cost 0 or 1: %d cost 2" % expensive)
	for id in ["glassScore", "glassApron", "glassKilnTap", "glassAnnealingOven", "glassCrownGlass"]:
		_check(cards[id].get("retired_in") == Characters.GLASS_CRUCIBLE_VERSION, id + " leaves new runs")
	_check(not cards.glassShard.has("retired_in"), "Glass Shards stay for older fights")
	_check(not cards.clapperStrike.has("retired_in"), "Bellkeeper cards stay")
	_check(Content.starting_deck(Characters.GLASSWRIGHT, true, true, Characters.GLASS_CRUCIBLE_VERSION) == Crucible.starting_deck(),
		"the new starter deck")
	_check(Content.starting_deck(Characters.GLASSWRIGHT, true, true, Characters.BELL_TOWER_VERSION).has("glassScore"),
		"older starter deck kept")
	_check(Content.starting_deck(Characters.GLASSWRIGHT).has("glassScore"), "the default call keeps the older deck")

func _heat_checks(rules: Rules) -> void:
	var state := _fight(rules)
	_check(state.has("crucible") and state.crucible.fuses == 1, "a Glasswright with Crucible cards has a Crucible")
	_check(not _fight(rules, ["glassScore", "glassApron"]).has("crucible"), "an older deck has no Crucible")
	_check(not _fight(rules, ["clapperStrike", "tollGuard"], 200, Characters.BELLKEEPER).has("crucible"),
		"only the Glasswright has a Crucible")
	_check(rules.heat_limit(state) == 10, "Heat runs to 10")
	_check(_fight(rules, DECK, 200, Characters.GLASSWRIGHT, ["bankedCrucible"]).player.heat == 2,
		"Banked Crucible still starts the fight with 2 Heat")

	# Blowpipe deals 6 and adds 1 Heat.
	state = _fight(rules)
	var before := _enemy_hp(state)
	_give_and_play(rules, state, "blowpipe")
	_check(before - _enemy_hp(state) == 6 and state.player.heat == 1, "Blowpipe: 6 damage, 1 Heat")

	# At 10 Heat the Crucible vents: 8 to every enemy, 3 to you, and Heat resets.
	state = _fight(rules)
	state.player.heat = 9
	state.player.block = 0
	before = _enemy_hp(state)
	var hp: int = state.player.hp
	_give_and_play(rules, state, "blowpipe")
	_check(before - _enemy_hp(state) == 6 + 8 * _alive(state), "the vent deals 8 to each enemy: %d" % (before - _enemy_hp(state)))
	_check(state.player.hp == hp - 3, "the vent deals 3 to you")
	_check(state.player.heat == 0 and state.crucible.vents == 1, "Heat resets after the vent")
	_check(state.events.any(func(event): return event.kind == "vent" and event.amount == 10), "the vent is logged")

	# The vent's 3 damage hits Block first.
	state = _fight(rules)
	state.player.heat = 8
	state.player.block = 10
	hp = state.player.hp
	_give_and_play(rules, state, "bellows")
	_check(state.player.hp == hp and state.player.block == 7, "Block takes the vent's 3 damage")

	# Heat past 10 is lost.
	state = _fight(rules)
	state.player.heat = 9
	_give_and_play(rules, state, "bellows", true)
	_check(state.player.heat == 0, "Heat past the vent is lost: %d" % state.player.heat)

func _fuse_checks(rules: Rules) -> void:
	# Two Attacks fuse into one red card that costs both and does both.
	var state := _fight(rules)
	state.piles.hand.clear()
	var first := _give(rules, state, "blowpipe")
	var second := _give(rules, state, "blowpipe")
	_give(rules, state, "glaze")
	state.energy = 3
	_check(_fuse(rules, state, first, second).ok, "two Attacks fuse")
	_check(state.energy == 2 and state.crucible.fuses == 0 and state.crucible.fused == 1, "the Fuse costs 1 Energy and the fight's Fuse")
	_check(state.piles.hand.size() == 2, "two cards became one")
	var fused: Dictionary = state.piles.hand[0]
	var card: Dictionary = rules._card_of(fused)
	_check(card.name == "Blowpipe + Blowpipe" and card.cost == 2 and card.type == "attack", "the fused card: " + str(card.name))
	_check(state.crucible.tint == "red", "two Attacks tint the furnace red")
	var before := _enemy_hp(state)
	_check(_play(rules, state, fused), "the fused card plays")
	_check(before - _enemy_hp(state) == 16, "both hits land with red's +2 each: %d" % (before - _enemy_hp(state)))
	_check(state.player.heat == 2, "both Heat effects apply")
	_check(state.piles.discard.any(func(item): return item.uid == fused.uid), "the fused card stays for the fight")
	var a := _give(rules, state, "blowpipe")
	var b := _give(rules, state, "glaze")
	state.energy = 3
	_check(not _fuse(rules, state, a, b).ok, "only one Fuse per fight")
	_check(not rules.dispatch(state, {"type": "fuse", "uids": [a.uid, a.uid]}).ok, "a card cannot fuse with itself")

	# Red tint adds 2 to plain Attacks.
	before = _enemy_hp(state)
	_give_and_play(rules, state, "blowpipe")
	_check(before - _enemy_hp(state) == 8, "red: Blowpipe deals 8")

	# Two Skills tint blue: Block effects give 2 more.
	state = _fight(rules)
	state.piles.hand.clear()
	first = _give(rules, state, "glaze")
	second = _give(rules, state, "glaze")
	state.energy = 3
	_fuse(rules, state, first, second)
	_check(state.crucible.tint == "blue" and rules._card_of(state.piles.hand[0]).type == "skill", "two Skills tint blue")
	var block: int = state.player.block
	_play(rules, state, state.piles.hand[0])
	_check(state.player.block - block == 14, "blue: 7 + 7 Block")

	# A mixed pair tints gold: draw 1 more each turn.
	state = _fight(rules, DECK, 500)
	state.piles.hand.clear()
	first = _give(rules, state, "glaze")
	second = _give(rules, state, "blowpipe")
	state.energy = 3
	_fuse(rules, state, first, second)
	_check(state.crucible.tint == "gold", "a mixed pair tints gold")
	rules.dispatch(state, {"type": "end"})
	_check(state.piles.hand.size() == 6, "gold: 6 cards at turn start: %d" % state.piles.hand.size())

	# Powers cannot be fused, and the Fuse needs its Energy.
	state = _fight(rules)
	first = _give(rules, state, "temperedHand")
	second = _give(rules, state, "blowpipe")
	state.energy = 3
	_check(not _fuse(rules, state, first, second).ok, "a Power cannot be fused")
	first = _give(rules, state, "glaze")
	state.energy = 0
	_check(not _fuse(rules, state, first, second).ok, "the Fuse costs 1 Energy")

	# Gather Batch makes the next Fuse free.
	state = _fight(rules)
	_give_and_play(rules, state, "gatherBatch")
	first = _give(rules, state, "glaze")
	second = _give(rules, state, "blowpipe")
	state.energy = 0
	_check(_fuse(rules, state, first, second).ok and state.energy == 0, "Gather Batch: the next Fuse costs 0")

	# Glass Hammer hits for 40 inside a fused card; Rough Cast for 24.
	state = _fight(rules)
	first = _give(rules, state, "glassHammer")
	second = _give(rules, state, "roughCast")
	state.energy = 9
	_fuse(rules, state, first, second)
	var hammer: Dictionary = state.piles.hand.filter(func(item): return item.has("fused"))[0]
	_check(rules._card_of(hammer).cost == 3, "Glass Hammer + Rough Cast costs 3")
	before = _enemy_hp(state)
	_play(rules, state, hammer)
	_check(before - _enemy_hp(state) == 42 + 26, "fused Glass Hammer 40 and Rough Cast 24, each +2 red: %d" % (before - _enemy_hp(state)))

	# The furnace keeps every tint until the fight ends: a second Fuse adds blue beside red.
	state = _fight(rules)
	state.piles.hand.clear()
	_give_and_play(rules, state, "secondFiring")
	_check(state.crucible.fuses == 2 and state.crucible.free == 1, "Second Firing: another Fuse, and it is free")
	first = _give(rules, state, "blowpipe")
	second = _give(rules, state, "blowpipe")
	state.energy = 3
	_fuse(rules, state, first, second)
	_check(state.energy == 3, "the free Fuse costs nothing")
	first = _give(rules, state, "glaze")
	second = _give(rules, state, "glaze")
	_fuse(rules, state, first, second)
	_check(Rules.crucible_has_tint(state.crucible, "red") and Rules.crucible_has_tint(state.crucible, "blue")
		and Rules.crucible_tints(state.crucible) == 2, "red and blue are both held")
	before = _enemy_hp(state)
	_give_and_play(rules, state, "blowpipe")
	_check(before - _enemy_hp(state) == 8, "red still adds 2 after the blue Fuse")
	block = state.player.block
	_give_and_play(rules, state, "glaze")
	_check(state.player.block - block == 7, "blue adds 2")

	# A fused card keeps working after a replay of the same commands.
	state = _fight(rules)
	var options := {"seed": 7, "encounter": "rookery", "deck": DECK, "relics": [], "potions": [], "hp": 50, "maxHp": 66,
		"character": Characters.GLASSWRIGHT}
	state = rules.start(options)
	var cards: Array = state.piles.hand.filter(func(item): return rules.can_fuse(rules._card_of(item)))
	_check(rules.dispatch(state, {"type": "fuse", "uids": [cards[0].uid, cards[1].uid]}).ok, "a fight's own cards fuse")
	rules.dispatch(state, {"type": "end"})
	_check(rules.replay(options, state.commands) == state, "a fight with a Fuse replays exactly")

	# The view shows the Crucible.
	var seen: Dictionary = rules.view(state)
	_check(seen.has("crucible") and seen.crucible.fuses == 0 and seen.crucible.has("fuse_cost"), "the view shows the Crucible")

func _card_checks(rules: Rules) -> void:
	# Thermal Shock deals 4 per Heat and spends it; Slack Tub turns Heat into Block.
	var state := _fight(rules)
	state.player.heat = 6
	var before := _enemy_hp(state)
	_give_and_play(rules, state, "thermalShock")
	_check(before - _enemy_hp(state) == 5 + 24 and state.player.heat == 0, "Thermal Shock: 5 + 4 per Heat from 6 Heat")
	state = _fight(rules)
	state.player.heat = 5
	var block: int = state.player.block
	_give_and_play(rules, state, "slackTub")
	_check(state.player.block - block == 6 + 10 and state.player.heat == 0, "Slack Tub: 6 + 2 per Heat from 5 Heat")

	# Heat spenders pay only with enough Heat.
	state = _fight(rules)
	state.player.heat = 3
	before = _enemy_hp(state)
	_give_and_play(rules, state, "emberGlass")
	_check(before - _enemy_hp(state) == 18 and state.player.heat == 1, "Ember Glass: 10 + 8 for 2 Heat")
	before = _enemy_hp(state)
	_give_and_play(rules, state, "emberGlass")
	_check(before - _enemy_hp(state) == 10 and state.player.heat == 1, "Ember Glass: 10 without the Heat")
	block = state.player.block
	state.player.heat = 3
	_give_and_play(rules, state, "firebrick")
	_check(state.player.block - block == 14 + 9 and state.player.heat == 0, "Firebrick: 14 + 9 for 3 Heat")
	block = state.player.block
	_give_and_play(rules, state, "flux")
	_check(state.player.block - block == 9, "Flux: 9 without the Heat")

	# Cooling Bath spends 3 Heat for Energy and a card.
	state = _fight(rules)
	state.player.heat = 4
	var hand: int = state.piles.hand.size()
	var cooling := _give(rules, state, "coolingBath")
	state.energy = 0
	_play(rules, state, cooling)
	_check(state.energy == 1 and state.player.heat == 1 and state.piles.hand.size() == hand + 1, "Cooling Bath: 1 Energy, draw 1")

	# Annealed Skin doubles the vent and spares you; Furnace Heart keeps 5 Heat; Lingering Glow pays Block and a card.
	state = _fight(rules)
	_give_and_play(rules, state, "annealedSkin")
	_give_and_play(rules, state, "furnaceHeart")
	_give_and_play(rules, state, "lingeringGlow")
	state.player.heat = 9
	state.player.block = 0
	before = _enemy_hp(state)
	var hp: int = state.player.hp
	hand = state.piles.hand.size()
	_give_and_play(rules, state, "bellows")
	_check(before - _enemy_hp(state) == 16 * _alive(state), "Annealed Skin: the vent deals 16 each")
	_check(state.player.hp == hp, "Annealed Skin: the vent spares you")
	_check(state.player.heat == 5, "Furnace Heart keeps 5 Heat: %d" % state.player.heat)
	_check(state.player.block == 6 and state.piles.hand.size() == hand + 2, "Lingering Glow: 6 Block and a card")

	# Ember Bed adds Heat at the start of each turn.
	state = _fight(rules, DECK, 500)
	_give_and_play(rules, state, "emberBed")
	var heat: int = state.player.heat
	rules.dispatch(state, {"type": "end"})
	_check(state.player.heat == heat + 3, "Ember Bed: +3 Heat at turn start")

	# Tempered Hand gives Strength for each Fuse, Magnum Opus returns the first fused card each turn.
	state = _fight(rules)
	_give_and_play(rules, state, "temperedHand")
	_give_and_play(rules, state, "magnumOpus")
	_check(state.crucible.fuses == 2, "Magnum Opus adds a Fuse")
	var first := _give(rules, state, "blowpipe")
	var second := _give(rules, state, "glaze")
	state.energy = 9
	_fuse(rules, state, first, second)
	var fused: Dictionary = state.piles.hand.filter(func(item): return item.has("fused"))[0]
	_check(rules._card_of(fused).cost == 2 and int(state.player.status.get("strength", 0)) == 2, "Tempered Hand: a Fuse gives 2 Strength")
	_play(rules, state, fused)
	_check(state.piles.hand.any(func(item): return item.uid == fused.uid), "Magnum Opus returns the fused card")
	_play(rules, state, fused)
	_check(not state.piles.hand.any(func(item): return item.uid == fused.uid), "only once per turn")

	# Second Firing allows another Fuse.
	state = _fight(rules)
	_give_and_play(rules, state, "secondFiring")
	_check(state.crucible.fuses == 2, "Second Firing: one more Fuse")

	# Millefiori fuses the whole hand into one card that costs 2 less.
	state = _fight(rules)
	state.piles.hand.clear()
	for id in ["blowpipe", "glaze", "roughCast"]:
		_give(rules, state, id)
	_give(rules, state, "temperedHand")
	_give_and_play(rules, state, "millefiori")
	var melded: Array = state.piles.hand.filter(func(item): return item.has("fused"))
	_check(melded.size() == 1 and state.piles.hand.size() == 2, "Millefiori leaves one fused card and the Power")
	_check(rules._card_of(melded[0]).cost == 1 and state.crucible.fuses == 1, "Millefiori: 3 costs 1, and the Fuse is kept")
	_check(state.crucible.tint == "gold", "a mixed hand tints gold")

	# Tints: panes, Prism Cut, Leadline, Oculus, Deep Stain, Kaleidoscope.
	state = _fight(rules)
	before = _enemy_hp(state)
	_give_and_play(rules, state, "redPane")
	_check(before - _enemy_hp(state) == 14, "Red Pane: 14 without red")
	_give_and_play(rules, state, "leadline")
	_check(state.crucible.tint == "red" and Rules.crucible_tints(state.crucible) == 1, "Leadline tints an untinted furnace red")
	before = _enemy_hp(state)
	_give_and_play(rules, state, "redPane")
	_check(before - _enemy_hp(state) == 22, "Red Pane: 14 + 6 + red 2")
	_give_and_play(rules, state, "leadline")
	_check(Rules.crucible_has_tint(state.crucible, "red") and Rules.crucible_has_tint(state.crucible, "blue"), "Leadline adds blue beside red")
	block = state.player.block
	_give_and_play(rules, state, "bluePane")
	_check(state.player.block - block == 21, "Blue Pane: 13 + 6 + blue 2")
	_give_and_play(rules, state, "deepStain")
	block = state.player.block
	_give_and_play(rules, state, "glaze")
	_check(state.player.block - block == 9, "Deep Stain: blue gives 4")
	_give_and_play(rules, state, "oculus")
	before = _enemy_hp(state)
	_give_and_play(rules, state, "prismCut")
	_check(before - _enemy_hp(state) == 12 + 18 + 4, "Oculus: Prism Cut counts 3 tints, red doubled")
	before = _enemy_hp(state)
	_give_and_play(rules, state, "kaleidoscope")
	_check(before - _enemy_hp(state) == (6 + 18 + 4) * _alive(state), "Kaleidoscope: 6 + 6 per tint to all")

	# Maker's Mark counts Fuses.
	state = _fight(rules)
	first = _give(rules, state, "glaze")
	second = _give(rules, state, "glaze")
	state.energy = 3
	_fuse(rules, state, first, second)
	before = _enemy_hp(state)
	_give_and_play(rules, state, "makersMark")
	_check(before - _enemy_hp(state) == 19, "Maker's Mark: 12 + 7 per Fuse")

	# Gather Batch adds a free Fuse.
	state = _fight(rules)
	_give_and_play(rules, state, "gatherBatch")
	_check(state.crucible.fuses == 2 and state.crucible.free == 1, "Gather Batch: another Fuse, and it is free")

	# Every card in the pool can be played without errors.
	for id in Crucible.cards():
		for upgraded in [false, true]:
			state = _fight(rules)
			_check(_give_and_play(rules, state, id, upgraded), "%s%s plays" % [id, "+" if upgraded else ""])
	# Every Attack and Skill can be fused and played.
	for id in Crucible.cards():
		var definition: Dictionary = Content.cards()[id]
		if not definition.type in ["attack", "skill"]:
			continue
		state = _fight(rules)
		first = _give(rules, state, id)
		second = _give(rules, state, "blowpipe")
		state.energy = 9
		_check(_fuse(rules, state, first, second).ok, id + " fuses")
		fused = state.piles.hand.filter(func(item): return item.has("fused"))[0]
		_check(_play(rules, state, fused), id + " plays fused")

func _run_checks() -> void:
	var run := Run.new(9, [], 3, 0, Characters.GLASS_CRUCIBLE_VERSION, Characters.GLASSWRIGHT)
	_check(run.state.deck.map(func(entry): return entry.card if entry is Dictionary else entry) == Crucible.starting_deck(),
		"a new run starts with the Crucible deck")
	_check(run.state.maxHp == Run.new(9, [], 3, 0, Characters.BELL_TOWER_VERSION, Characters.GLASSWRIGHT).state.maxHp,
		"the Glasswright keeps its maximum HP")
	var offered: Array = run._draftable_cards(Characters.GLASSWRIGHT)
	_check(offered.size() >= 28, "rewards draw from the Crucible pool: %d" % offered.size())
	_check(offered.all(func(id): return Content.cards()[id].get("crucible", false)), "rewards offer only Crucible cards")
	var old := Run.new(9, [], 3, 0, Characters.BELL_TOWER_VERSION, Characters.GLASSWRIGHT)
	var old_offer: Array = old._draftable_cards(Characters.GLASSWRIGHT)
	_check(old_offer.has("glassPrismEdge") and not old_offer.has("redPane"), "an older run keeps its own pool")
	_check(old.state.deck.any(func(entry): return (entry.card if entry is Dictionary else entry) == "glassScore"),
		"an older run keeps its own starter deck")
	_check(Run.VERSION == Characters.GLASS_CRUCIBLE_VERSION, "new runs use the Crucible version")
