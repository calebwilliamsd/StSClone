extends SceneTree

# Checks the enemy traits (version 140): every trait in a real fight, that they stay off
# without the enemyTraits option, and that the campaign turns them on from version 140.

const Rules = preload("res://scripts/combat_rules.gd")
const Content = preload("res://scripts/game_content.gd")
const Characters = preload("res://scripts/characters.gd")
const Traits = preload("res://scripts/enemy_traits.gd")
const Run = preload("res://scripts/act_run.gd")

const DECK := ["bellHammer", "bellHammer", "bellHammer", "bellHammer", "bellHammer",
	"closeShutters", "closeShutters", "closeShutters", "closeShutters", "closeShutters"]

var failures := 0
var passes := 0

func _check(ok: bool, label: String) -> void:
	if ok:
		passes += 1
	else:
		failures += 1
		push_error("FAIL: " + label)
		print("FAIL: " + label)

# A fight against the encounter's own enemies, with the traits replaced by the ones given.
func _fight(rules: Rules, encounter: String, traits: Array, traited := true, enemy_hp := 200) -> Dictionary:
	var state: Dictionary = rules.start({"seed": 7, "encounter": encounter, "deck": DECK, "relics": [],
		"potions": [], "hp": 60, "maxHp": 70, "character": Characters.BELLKEEPER, "enemyTraits": traited})
	for index in range(state.enemies.size()):
		var enemy: Dictionary = state.enemies[index]
		enemy.hp = enemy_hp
		enemy.maxHp = enemy_hp
		if traited:
			enemy["traits"] = traits[index].duplicate() if index < traits.size() else {}
	state.energy = 20
	return state

func _add(rules: Rules, state: Dictionary, card: String) -> Dictionary:
	var instance: Dictionary = rules._add_card(state, card)
	state.piles.hand.append(instance)
	return instance

func _play(rules: Rules, state: Dictionary, instance: Dictionary, target := 0) -> bool:
	var aim: Variant = target if rules._needs_target(rules._card_of(instance).effects, "") else null
	return rules.dispatch(state, {"type": "play", "uid": instance.uid, "target": aim}).ok

func _end(rules: Rules, state: Dictionary) -> bool:
	return rules.dispatch(state, {"type": "end"}).ok

func _trait_events(state: Dictionary, key: String) -> Array:
	return state.events.filter(func(event): return event.kind == "trait" and event.trait == key)

func _first_card(type: String, needs_target: bool, rules: Rules) -> String:
	var cards := Content.cards()
	for id in cards:
		var card: Dictionary = cards[id]
		if card.type == type and int(card.cost) <= 3 and card.get("character", Characters.BELLKEEPER) == Characters.BELLKEEPER \
				and rules._needs_target(card.effects, "") == needs_target and not card.get("unplayable", false):
			return id
	return ""

func _initialize() -> void:
	var rules := Rules.new()
	_check(rules.validation_error.is_empty(), "content validates: " + str(rules.validation_error))
	var fights := Content.encounters()
	for encounter in Traits.TABLE:
		var rows: Array = Traits.TABLE[encounter]
		_check(fights.has(encounter), encounter + " is a real encounter")
		_check(fights.has(encounter) and rows.size() == fights[encounter].size(), encounter + " gives traits to each of its enemies")
		_check(rows.all(func(row): return Traits.valid(row) and not row.is_empty()), encounter + " traits are known and positive")
		for row in rows:
			for key in row:
				_check(not Traits.describe(key, int(row[key])).is_empty() and not Traits.label(key, int(row[key])).is_empty(),
					"%s has text" % key)

	# Traits stay off without the option, so older runs fight the same enemies.
	var plain := _fight(rules, "corroded", [], false)
	_check(not plain.enemies[0].has("traits") and not plain.has("traitPlays"), "traits stay off without enemyTraits")
	var real: Dictionary = rules.start({"seed": 7, "encounter": "rookery", "deck": DECK, "relics": [], "potions": [],
		"hp": 60, "maxHp": 70, "enemyTraits": true})
	_check(real.enemies[0].traits == {"undertide": 4} and real.enemies[1].traits == {"covet": 2},
		"the option reads traits from the table")
	_check(rules.dispatch(real.duplicate(true), {"type": "end"}).ok, "a traited fight can end its turn")

	# Barbs: each hit costs the player, even into Block; Poison-style damage does not.
	var barbs := _fight(rules, "corroded", [{"barbs": 2}])
	barbs.player.block = 0
	var hp_before: int = barbs.player.hp
	_check(_play(rules, barbs, _add(rules, barbs, "bellHammer")), "Bell Hammer plays against Barbs")
	_check(barbs.player.hp == hp_before - 2 and _trait_events(barbs, "barbs").size() == 1, "Barbs deals 2 back for one hit")
	barbs.enemies[0].block = 50
	hp_before = barbs.player.hp
	_play(rules, barbs, _add(rules, barbs, "bellHammer"))
	_check(barbs.player.hp == hp_before - 2, "Barbs answers a hit into Block too")
	var barbs_off := _fight(rules, "corroded", [{}])
	hp_before = barbs_off.player.hp
	_play(rules, barbs_off, _add(rules, barbs_off, "bellHammer"))
	_check(barbs_off.player.hp == hp_before, "no Barbs, no recoil")

	# Covet: Powers feed the enemy Strength.
	var power := _first_card("power", false, rules)
	_check(not power.is_empty(), "a Power card exists for the Covet check")
	var covet := _fight(rules, "corroded", [{"covet": 3}])
	var strength_before: int = covet.enemies[0].status.strength
	_play(rules, covet, _add(rules, covet, power))
	_check(covet.enemies[0].status.strength == strength_before + 3, "Covet gives 3 Strength for a Power")
	_play(rules, covet, _add(rules, covet, "closeShutters"))
	_check(covet.enemies[0].status.strength == strength_before + 3, "Covet ignores a Skill")

	# Hush: the sixth card in a turn gives every enemy Block, the fifth does not.
	var hush := _fight(rules, "rookery", [{"hush": 3}, {}])
	for _count in range(5):
		_play(rules, hush, _add(rules, hush, "closeShutters"))
	_check(hush.enemies[1].block == 0 and _trait_events(hush, "hush").is_empty(), "Hush is quiet for five cards")
	_play(rules, hush, _add(rules, hush, "closeShutters"))
	_check(hush.enemies[0].block == 3 and hush.enemies[1].block == 3, "the sixth card gives every enemy 3 Block")

	# Tithe: unspent Energy costs HP through Block at the end of the turn.
	var tithe := _fight(rules, "corroded", [{"tithe": 2}])
	tithe.energy = 3
	tithe.player.block = 30
	hp_before = tithe.player.hp
	_end(rules, tithe)
	_check(_trait_events(tithe, "tithe").size() == 1 and _trait_events(tithe, "tithe")[0].amount == 6,
		"Tithe takes 2 for each of 3 unspent Energy")
	var spent := _fight(rules, "corroded", [{"tithe": 2}])
	spent.energy = 0
	_end(rules, spent)
	_check(_trait_events(spent, "tithe").is_empty(), "Tithe takes nothing when every Energy is spent")

	# Spite: a hit of 10 or more gives Strength once per turn.
	var spite := _fight(rules, "corroded", [{"spite": 2}])
	rules._damage(spite, spite.enemies[0], 12, 0, false, spite.player.name)
	rules._damage(spite, spite.enemies[0], 12, 0, false, spite.player.name)
	_check(spite.enemies[0].status.strength == 2 and _trait_events(spite, "spite").size() == 1, "Spite triggers once a turn")
	var small := _fight(rules, "corroded", [{"spite": 2}])
	rules._damage(small, small.enemies[0], 9, 0, false, small.player.name)
	_check(small.enemies[0].status.strength == 0, "Spite ignores a hit under 10")

	# Undertide: an untouched enemy heals and guards on its turn; a struck one does not.
	var tide := _fight(rules, "rookery", [{"undertide": 5}, {}], true, 200)
	tide.enemies[0].hp = 150
	_end(rules, tide)
	_check(_trait_events(tide, "undertide").size() == 1 and tide.enemies[0].hp == 155, "Undertide heals 5 when left alone")
	var struck := _fight(rules, "rookery", [{"undertide": 5}, {}], true, 200)
	struck.enemies[0].hp = 150
	_play(rules, struck, _add(rules, struck, "bellHammer"), 0)
	_end(rules, struck)
	_check(_trait_events(struck, "undertide").is_empty(), "Undertide does nothing after you hit it")

	# Pecking Order: Strength only once its ally is gone.
	var pecking := _fight(rules, "rookery", [{}, {"pecking": 3}])
	_end(rules, pecking)
	_check(_trait_events(pecking, "pecking").is_empty(), "Pecking Order waits while an ally stands")
	var alone := _fight(rules, "rookery", [{}, {"pecking": 3}])
	alone.enemies[0].hp = 0
	var alone_strength: int = alone.enemies[1].status.strength
	_end(rules, alone)
	_check(_trait_events(alone, "pecking").size() == 1 and alone.enemies[1].status.strength >= alone_strength + 3,
		"Pecking Order gives 3 Strength to the last enemy")

	# Muffle: even turns are muffled while the enemy lives.
	var muffle := _fight(rules, "corroded", [{"muffle": 1}])
	_check(not muffle.get("muffled", true), "turn 1 is not muffled")
	_end(rules, muffle)
	_check(muffle.result != null or muffle.get("muffled", false), "turn 2 is muffled")
	_check(muffle.result != null or _trait_events(muffle, "muffle").size() == 1, "a muffled turn is logged")
	for event in [{"trait": "barbs", "actor": "Beadle", "amount": 1}, {"trait": "muffle", "actor": "Deacon", "amount": 0}]:
		_check(not Traits.event_line(event).is_empty(), "%s has a log line" % event.trait)
	var calm := _fight(rules, "corroded", [{}])
	_end(rules, calm)
	_check(not calm.get("muffled", false), "no Muffle, no muffled turn")

	# The campaign turns traits on from version 140 only.
	var newer := Run.new(42, [], 3, 0, Characters.ENEMY_TRAITS_VERSION)
	newer.enter(newer.legal_rooms()[0])
	_check(newer.combat_options().get("enemyTraits", false), "version 140 campaign fights carry traits")
	var older := Run.new(42, [], 3, 0, Characters.ACT_HEAL_VERSION)
	older.enter(older.legal_rooms()[0])
	_check(not older.combat_options().has("enemyTraits"), "version 139 campaign fights do not")

	var curve := []
	for act in [0, 1, 2]:
		newer.state.act = act
		curve.append([newer.combat_options().enemyHpPercent, newer.combat_options().enemyAttackBonus])
	_check(curve == [[135, 2], [190, 3], [255, 6]], "version 140 enemies have more HP and hit harder in every act: " + str(curve))

	print("enemy traits: %d passed, %d failed" % [passes, failures])
	quit(1 if failures > 0 else 0)
