extends SceneTree

const Run = preload("res://scripts/act_run.gd")
const Rules = preload("res://scripts/combat_rules.gd")
const Snapshot = preload("res://scripts/campaign_snapshot.gd")
const Characters = preload("res://scripts/characters.gd")

var checks := 0
var failures := 0
var rules := Rules.new()

func _initialize() -> void:
	var neutral := Run.new(42)._draftable_cards(Characters.NEUTRAL)
	_check("six neutral cards with upgrades are available in v29", rules.validation_error.is_empty()
		and neutral.size() == 6 and neutral.all(func(id): return rules.definitions[id].has("upgrade")))
	_check("neutral is a card owner and cannot be selected as a character", not Characters.valid(Characters.NEUTRAL)
		and not rules.setup_error(_options(neutral, Characters.NEUTRAL)).is_empty())
	for character in Characters.IDS:
		_verify_ownership(character, neutral)
		_verify_offers(character)
	_verify_bulwark()
	_verify_support()
	_verify_group_attacks()
	print("Neutral card checks: %d total, %d failed" % [checks, failures])
	quit(int(failures > 0))

func _check(label: String, passed: bool) -> void:
	checks += 1
	if not passed:
		failures += 1
		push_error("FAIL: " + label)

func _options(deck: Array, character := Characters.BELLKEEPER, encounter := "corroded") -> Dictionary:
	return {"seed": 42, "deck": deck, "encounter": encounter, "character": character}

func _hand(state: Dictionary, id: String) -> Dictionary:
	for card in state.piles.hand:
		if card.card == id:
			return card
	return {}

func _play(state: Dictionary, id: String, target := -1) -> bool:
	var card := _hand(state, id)
	return not card.is_empty() and rules.dispatch(state, {"type": "play", "uid": card.uid, "target": target}).ok

func _verify_ownership(character: String, neutral: Array) -> void:
	var class_card: String = Characters.profile(character).starter_basics[0]
	var deck := [class_card, {"card": "neutralBulwarkLash", "upgraded": true}, "neutralTravelingForge"]
	var run := Run.new(42, deck, 3, 0, Run.VERSION, character)
	var old_run := Run.new(42, deck, 3, 0, Run.VERSION - 1, character)
	_check(character + " receives no neutrals in its starter or normal class pool",
		not Run.new(42, [], 3, 0, Run.VERSION, character).initial_deck.any(func(id): return id in neutral)
		and not run._reward_pool().any(func(id): return id in neutral) and old_run._draftable_cards(Characters.NEUTRAL).is_empty())
	_check(character + " starts combat with each neutral card",
		rules.setup_error(_options(neutral, character)).is_empty())
	_check(character + " rejects neutral cards in a v28 saved starting deck", not Snapshot.restore(Snapshot.take(old_run)).ok)
	var other := "glassScore" if character == Characters.BELLKEEPER else "bellHammer"
	var foreign := Run.new(42, [other], 3, 0, Run.VERSION, character)
	_check(character + " still rejects foreign class cards in combat and saves",
		not rules.setup_error(_options([other], character)).is_empty() and not Snapshot.restore(Snapshot.take(foreign)).ok)
	run.enter(run.legal_rooms()[0])
	var state := rules.start(run.combat_options())
	var played := _play(state, "neutralTravelingForge") and _play(state, "neutralBulwarkLash", 0)
	var restored := Snapshot.restore(Snapshot.take(run, state.commands))
	_check(character + " restores a mixed active deck with an upgraded neutral play exactly",
		played and restored.ok and restored.run.state == run.state and restored.combat == state)

func _verify_offers(character: String) -> void:
	var prior := Run.new(47, [], 3, 19, Run.VERSION - 1, character)
	var latest := Run.new(47, [], 3, 19, Run.VERSION, character)
	var neutral := latest._draftable_cards(Characters.NEUTRAL)
	_check(character + " normal Thin offerings reward and RNG are identical to v28",
		prior._reward_cards(false) == latest._reward_cards(false) and prior.state.rng == latest.state.rng)
	var old_elite := prior._reward_cards(true)
	var new_elite := latest._reward_cards(true)
	_check(character + " elite third slot is neutral and keeps the first two picks and draw count",
		new_elite.size() == 3 and old_elite.slice(0, 2) == new_elite.slice(0, 2)
		and new_elite[2] in neutral and prior.state.rng == latest.state.rng)
	var old_stock := prior._shop_cards()
	var new_stock := latest._shop_cards()
	var card: Dictionary = rules.definitions[new_stock[2].id]
	var price: int = {"common": 45, "uncommon": 65, "rare": 90}[card.rarity]
	_check(character + " merchant keeps two class cards and sells one neutral at its rarity price",
		new_stock.size() == 3 and old_stock.slice(0, 2) == new_stock.slice(0, 2)
		and new_stock[2].id in neutral and new_stock[2].price == price and prior.state.rng == latest.state.rng)

func _verify_bulwark() -> void:
	var id := "neutralBulwarkLash"
	var options := _options(["neutralTravelingForge", id])
	var state := rules.start(options)
	var before := state.duplicate(true)
	var card := _hand(state, id)
	var forecast := rules.preview(state, card, 0)
	_check("Bulwark Lash forecasts 8 without Block and preview leaves the fight unchanged",
		forecast.size() == 1 and forecast[0].amount == 8 and state == before)
	_play(state, "neutralTravelingForge")
	forecast = rules.preview(state, card, 0)
	_check("seven Block adds three to a targeted attack and the attack spends no Block",
		forecast.size() == 1 and forecast[0].amount == 11 and _play(state, id, 0)
		and state.player.block == 7 and state.enemies[0].hp == 27 and rules.replay(options, state.commands) == state)
	var capped := rules.start(_options([{"card": id, "upgraded": true}]))
	capped.player.block = 40
	capped.player.status.strength = 1
	capped.enemies[0].status.vulnerable = 1
	capped.enemies[0].block = 4
	_check("upgraded Lash caps at eight bonus damage, then applies Strength, Vulnerable and enemy Block",
		_play(capped, id, 0) and capped.enemies[0].hp == 14 and capped.enemies[0].block == 0 and capped.player.block == 40)

func _verify_support() -> void:
	var lantern := rules.start(_options(["neutralWaypostLantern"], Characters.MOTHBINDER, "rookery"))
	_check("Waypost Lantern guards and Weakens only the selected enemy",
		not _play(lantern, "neutralWaypostLantern") and _play(lantern, "neutralWaypostLantern", 1)
		and lantern.player.block == 6 and lantern.enemies[0].status.weak == 0 and lantern.enemies[1].status.weak == 1)
	var rations := rules.start(_options([{"card": "neutralTrailRations", "upgraded": true}]).merged({"hp": 63, "maxHp": 64}))
	_check("Trail Rations+ caps recovery at maximum HP and Exhausts after gaining Block",
		_play(rations, "neutralTrailRations") and rations.player.hp == 64 and rations.player.block == 7
		and rations.piles.exhaust.size() == 1)
	var forge := rules.start(_options([{"card": "neutralTravelingForge", "upgraded": true}]))
	rules.dispatch(forge, {"type": "end"})
	_check("Traveling Forge+ Retains, repays its Energy and Exhausts after gaining Block",
		not _hand(forge, "neutralTravelingForge").is_empty() and _play(forge, "neutralTravelingForge")
		and forge.energy == 3 and forge.player.block == 10 and forge.piles.exhaust.size() == 1)

func _verify_group_attacks() -> void:
	var options := _options([], Characters.STARREADER, "rookery")
	options.deck = ["neutralRidgeLine", "starStrike", "starStrike", "starStrike", "starStrike", "starStrike"]
	options.openingHandSize = 6
	var ridge := rules.start(options)
	ridge.piles.draw.append(ridge.piles.hand.pop_at(0 if ridge.piles.hand[0].card != "neutralRidgeLine" else 1))
	_check("Ridge Line hits both enemies and draws one card",
		_play(ridge, "neutralRidgeLine") and ridge.enemies[0].hp == 17 and ridge.enemies[1].hp == 22
		and ridge.piles.hand.size() == 5 and ridge.piles.draw.is_empty())
	var flare := rules.start(_options([{"card": "neutralSignalFire", "upgraded": true}], Characters.STARREADER, "rookery"))
	_check("Signal Fire hits both enemies before making only the chosen enemy Vulnerable",
		not _play(flare, "neutralSignalFire") and _play(flare, "neutralSignalFire", 0) and flare.energy == 1
		and flare.enemies[0].hp == 9 and flare.enemies[1].hp == 14
		and flare.enemies[0].status.vulnerable == 3 and flare.enemies[1].status.vulnerable == 0)
