extends SceneTree

const Characters = preload("res://scripts/characters.gd")

const Run = preload("res://scripts/act_run.gd")
const Content = preload("res://scripts/game_content.gd")
const Rules = preload("res://scripts/combat_rules.gd")
const Snapshot = preload("res://scripts/campaign_snapshot.gd")
const Tactical = preload("res://tests/tactical_policy.gd")

var checks := 0
var failures := 0

func _initialize() -> void:
	_verify_rooms()
	_verify_rest()
	_verify_victories()
	_verify_notes()
	_verify_pickups()
	_verify_bargains()
	print("Campaign relic checks: %d total, %d failed" % [checks, failures])
	quit(0 if failures == 0 else 1)

func _check(label: String, ok: bool) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("FAIL: " + label)

# Enters the first reachable room of a kind with controlled HP, gold and relics.
func _enter(kind: String, relics: Array, hp := 30, difficulty := 0) -> RefCounted:
	for seed in range(32):
		var run := Run.new(seed, [], 3, difficulty, Characters.BOSS_RELICS_VERSION)
		run.state.hp = hp
		run.state.gold = 100
		run.state.relics = relics.duplicate()
		for floor in run.state.map:
			for node in floor:
				if node.kind != kind:
					continue
				var room: Dictionary = run._rooms[node.id]
				if room.floor > 0:
					var parents: Array = run.state.map[room.floor - 1].filter(func(parent): return node.id in parent.next)
					run.state.current = parents[0].id
					run.state.visited = [parents[0].id]
				if run.enter(node.id).ok:
					return run
	push_error("No fixture for room " + kind)
	return null

func _win(run: RefCounted, hp: int) -> bool:
	var combat: Dictionary = Rules.new().start(run.combat_options())
	combat.result = "victory"
	combat.player.hp = hp
	return run.finish_combat(combat).ok

func _verify_rooms() -> void:
	var shop := _enter("shop", ["tollPurse"])
	var plain_shop := _enter("shop", [])
	_check("Toll Purse gives 35 gold on reaching a merchant", shop.state.gold == 135 and plain_shop.state.gold == 100)
	var event := _enter("event", ["roadsideCairn"])
	_check("Roadside Cairn heals 8 on reaching an event", event.state.hp == 38)
	var healthy := _enter("event", ["roadsideCairn"])
	healthy.state.hp = healthy.state.maxHp - 2
	healthy._campaign_relics("enter_event")
	_check("campaign healing stops at maximum HP", healthy.state.hp == healthy.state.maxHp
		and healthy.state.relicNotes[-1].amount == 2)
	healthy._campaign_relics("enter_event")
	_check("healing nothing leaves no note", healthy.state.relicNotes.size() == 2)

func _verify_rest() -> void:
	var rest := _enter("rest", ["beddingRoll", "whetstoneKit"])
	_check("Bedding Roll is included in the offered recovery", rest.state.offers.heal == 22 and rest.state.hp == 30)
	_check("resting heals the offered 22 and credits Bedding Roll with 8", rest.choose_rest("heal").ok and rest.state.hp == 52
		and rest.state.relicNotes == [{"id": "beddingRoll", "kind": "heal", "amount": 8}])
	var full := _enter("rest", ["beddingRoll"], rest.state.maxHp - 16)
	_check("Bedding Roll adds only the HP still missing", full.state.offers.heal == 16
		and full.state.offers.relic_heal.amount == 2)
	var strict := _enter("rest", ["beddingRoll", "whetstoneKit"], 30, 19)
	var base: int = 14 - strict._oath_rules.rest_penalty
	var cost: int = strict._oath_rules.rest_upgrade_cost
	_check("the hardest oath still applies its rest penalty and upgrade cost", base < 14 and cost > 0
		and strict.state.offers.heal == base + 8 and strict.choose_rest("upgrade", strict.state.offers.upgradable[0]).ok
		and strict.state.hp == 30 - cost + 10)
	var forge := _enter("rest", ["beddingRoll", "whetstoneKit"])
	_check("upgrading heals 10 from Whetstone Kit and nothing from Bedding Roll",
		forge.choose_rest("upgrade", forge.state.offers.upgradable[0]).ok and forge.state.hp == 40)

func _verify_victories() -> void:
	var fight := _enter("fight", ["pilgrimsFlask", "bountyLedger"])
	var plain := _enter("fight", [])
	_check("an ordinary victory heals 2 and pays no bounty", _win(fight, 30) and _win(plain, 30)
		and fight.state.hp == 32 and fight.state.gold == plain.state.gold)
	var elite := _enter("elite", ["pilgrimsFlask", "bountyLedger"])
	var plain_elite := _enter("elite", [])
	_check("an elite victory heals 2 and pays 40 more gold", _win(elite, 30) and _win(plain_elite, 30)
		and elite.state.hp == 32 and elite.state.gold == plain_elite.state.gold + 40)
	var awarded := false
	var paid_itself := false
	for seed in range(1, 2000):
		var fresh := _enter("elite", [])
		fresh.state.rng = seed
		# Bounty Ledger left new runs at version 126; Trophy Hook is the win_elite relic they can award.
		var before: int = fresh.state.deck.size()
		if not _win(fresh, 30) or not fresh.state.relics.has("trophyHook"):
			continue
		awarded = true
		paid_itself = fresh.state.deck.size() != before
		break
	_check("an elite that awards Trophy Hook does not also pay it", awarded and not paid_itself)
	var lost := _enter("fight", ["pilgrimsFlask"])
	var combat: Dictionary = Rules.new().start(lost.combat_options())
	combat.result = "defeat"
	combat.player.hp = 0
	_check("a defeat heals nothing", lost.finish_combat(combat).ok and lost.state.hp == 0 and lost.state.result == "defeat")

# Buys one relic from a merchant stocked with it, through the real shop action.
func _buy(id: String, hp := 30) -> RefCounted:
	var run := _enter("shop", [], hp)
	run.state.gold = 200
	run.state.offers.relic = {"id": id, "price": 100}
	return run if run.shop_action("buy_relic").ok and run.state.relics == [id] else null

func _verify_pickups() -> void:
	var plain := _enter("shop", [])
	var rng: int = plain.state.rng
	var thread := _buy("stoutThread")
	_check("Stout Thread raises maximum and current HP by 8", thread.state.hp == 38
		and thread.state.maxHp == plain.state.maxHp + 8 and thread.state.gold == 100)
	_check("Sealed Purse pays 90 gold once", _buy("sealedPurse").state.gold == 190)
	var ladle := _buy("warmLadle")
	_check("Warm Ladle heals 24 and stops at maximum HP", ladle.state.hp == 54
		and _buy("warmLadle", plain.state.maxHp - 5).state.hp == plain.state.maxHp)
	var sash := _buy("deepSash")
	_check("Deep Sash adds one empty potion slot", sash.state.potions.size() == plain.state.potions.size() + 1
		and sash.state.potions.count(null) == sash.state.potions.size())
	sash.state.potions.fill("sparkVial")
	var last_slot: int = sash.state.potions.size() - 1
	sash.shop_action("leave")
	sash.continue_route()
	while sash._rooms[sash.legal_rooms()[0]].kind not in ["fight", "elite", "boss"]:
		sash.enter(sash.legal_rooms()[0])
		sash.state.phase = "route"
	sash.enter(sash.legal_rooms()[0])
	var rules := Rules.new()
	var fight: Dictionary = rules.start(sash.combat_options())
	_check("combat uses and returns the potion in the added slot", rules.dispatch(fight, {"type": "potion", "slot": last_slot, "target": 0}).ok
		and fight.potions.size() == last_slot + 1 and fight.potions[last_slot] == null)
	fight.result = "victory"
	_check("the campaign accepts a fight with the larger belt", sash.finish_combat(fight).ok and sash.state.potions[last_slot] == null)
	var gift := _buy("grindersGift")
	var upgraded: Array = gift.state.deck.filter(func(entry): return entry is Dictionary and entry.get("upgraded", false))
	_check("Grinder's Gift upgrades exactly two cards and names them", upgraded.size() == 2
		and gift.state.deck.size() == plain.state.deck.size() and gift.state.relicNotes[-1].names.size() == 2)
	var crate := _buy("crateOfVials")
	_check("Crate of Vials fills two empty slots", crate.state.potions.count(null) == crate.state.potions.size() - 2
		and crate.state.relicNotes[-1].names.size() == 2)
	_check("random pickups spend no campaign RNG", gift.state.rng == rng and crate.state.rng == rng)
	var full := _enter("shop", [])
	full.state.potions.fill("sparkVial")
	full._gain_relic("crateOfVials")
	var finished := _enter("shop", [])
	finished.state.deck = [{"card": "bellHammer", "upgraded": true}]
	finished._gain_relic("grindersGift")
	_check("a full belt and a finished deck gain nothing, lose nothing and say so", full.state.relicNotes[-1].kind == "none"
		and full.state.potions.all(func(id): return id == "sparkVial") and finished.state.relicNotes[-1].kind == "none"
		and not full.state.has("relicGains") and not finished.state.has("relicGains")
		and finished.state.deck.size() == 1)
	var boss := _enter("shop", [])
	boss.state.phase = "boss_reward"
	boss.state.relicNotes = [{"id": "pilgrimsFlask", "kind": "heal", "amount": 2}]
	boss.state.offers = {"relic": "stoutThread", "heal": 0}
	_check("a boss cache applies its pickup and replaces the earlier note", boss.choose_boss_reward("cache").ok
		and boss.state.maxHp == plain.state.maxHp + 8 and boss.state.relicNotes.map(func(note): return note.id) == ["stoutThread"])

# Opens a boss passage that offers one bargain, then takes it.
func _bargain(id: String, gold := 80) -> RefCounted:
	var run := _enter("shop", [], 60)
	run.state.gold = gold
	run.state.phase = "boss_reward"
	run.state.offers = {"relic": "tollPurse", "heal": 4, "bargain": id}
	return run if run.choose_boss_reward("bargain").ok and run.state.relics == [id] and run.state.phase == "act_break" else null

func _verify_bargains() -> void:
	var plain := _enter("shop", [])
	var heart := _bargain("glassHeart")
	_check("Glass Heart takes 14 maximum HP and caps current HP", heart.state.maxHp == plain.state.maxHp - 14
		and heart.state.hp == mini(60, heart.state.maxHp) and heart.state.relicNotes.map(func(note): return note.kind) == ["lost_max_hp"])
	var seal := _bargain("debtorsSeal")
	_check("Debtor's Seal pays 220 gold", seal.state.gold == 300)
	var rest := _enter("rest", ["debtorsSeal"], 30)
	_check("Debtor's Seal makes resting heal 8 less", rest.state.offers.heal == 6)
	var strict := _enter("rest", ["debtorsSeal", "beddingRoll"], 30, 19)
	_check("Debtor's Seal, Bedding Roll and the rest oath add up", strict.state.offers.heal == 14 - strict._oath_rules.rest_penalty)
	var stone := _bargain("hungryGrindstone")
	_check("Hungry Grindstone upgrades four cards and takes all gold", stone.state.gold == 0
		and stone.state.deck.filter(func(entry): return entry is Dictionary and entry.get("upgraded", false)).size() == 4
		and stone.state.relicNotes.map(func(note): return note.kind) == ["upgrade", "lost_gold"])
	var finished := _enter("rest", [], 30)
	_check("a rest site cannot be skipped while it can still help", not finished.choose_rest("leave").ok)
	finished.state.offers.heal = 0
	finished.state.offers.upgradable = []
	_check("a rest site with nothing to do lets the run move on", finished.choose_rest("leave").ok and finished.state.phase == "room_done")
	# Every real boss passage from v90 offers one bargain; ordinary relic sources never do.
	var offered := {}
	var clean := true
	var restored_ok := false
	for seed in range(40):
		var run := Run.new(seed)
		var older := Run.new(seed, [], 3, 0, Content.ABACUS_RELICS_VERSION)
		for passage in [run, older]:
			passage.state.current = passage.state.map[-1][0].id
		var id: Variant = run._bargain_offer()
		offered[id] = true
		clean = clean and older._bargain_offer() == null and not run._available_relics().has(id)
	_check("bargains appear only at boss passages, and all six turn up", clean and offered.size() == 6 and not offered.has(null))
	for seed in range(60):
		# Version 140 enemies are much tougher than this simple route clearer, so it keeps the 139 enemies.
		var played := Run.new(seed, [], 3, 0, Characters.ACT_HEAL_VERSION)
		while played.state.result == null and played.state.phase == "route":
			if not played.enter(played.legal_rooms()[0]).ok or not _clear_room(played):
				break
		if played.state.phase != "boss_reward":
			continue
		restored_ok = played.state.offers.has("bargain") and played.choose_boss_reward("bargain").ok
		var restored := Snapshot.restore(Snapshot.take(played))
		restored_ok = restored_ok and restored.ok and restored.run.state == played.state
		break
	_check("a naturally won bargain restores exactly from its journal", restored_ok)

func _clear_room(run: RefCounted) -> bool:
	match run.state.phase:
		"combat":
			var rules := Rules.new()
			var combat: Dictionary = rules.start(run.combat_options())
			while combat.result == null:
				if not rules.dispatch(combat, Tactical.choose(rules.view(combat))).ok:
					return false
			run.finish_combat(combat)
			if run.state.phase == "reward":
				run.choose_reward("skip")
		"rest":
			if run.state.offers.upgradable.is_empty():
				run.choose_rest("heal" if run.state.offers.heal > 0 else "leave")
			else:
				run.choose_rest("upgrade", run.state.offers.upgradable[0])
		"shop":
			run.shop_action("leave")
		"event":
			run.choose_event("leave")
		"treasure":
			run.claim_treasure()
	if run.state.phase == "room_done":
		run.continue_route()
	return run.state.phase == "route"

func _verify_notes() -> void:
	var run := _enter("shop", ["tollPurse"])
	_check("the merchant note names the relic and its gold", run.state.relicNotes == [{"id": "tollPurse", "kind": "gold", "amount": 35}]
		and run.state.relicGains == {"tollPurse": 1})
	run.shop_action("leave")
	run.continue_route()
	run.state.relics = []
	_check("the note clears on entering the next room", run.enter(run.legal_rooms()[0]).ok and not run.state.has("relicNotes")
		and run.state.relicGains == {"tollPurse": 1})
	# A run that earns its relic normally must come back from its journal with the same gains.
	for version in [Content.WAYFARER_RELICS_VERSION, Content.SATCHEL_RELICS_VERSION]:
		_check("a v%d journal restores an earned relic's payouts exactly" % version, _restores_earned_relic(version))
	var plain := _enter("shop", [])
	_check("runs without campaign relics gain no extra state", not plain.state.has("relicNotes") and not plain.state.has("relicGains"))

func _restores_earned_relic(version: int) -> bool:
	for seed in range(120):
		var played := Run.new(seed, [], 3, 0, version)
		while played.state.result == null and not played.legal_rooms().is_empty() and not played.state.has("relicGains"):
			if not played.enter(played.legal_rooms()[0]).ok or not _clear_room(played):
				break
		if played.state.has("relicGains"):
			var restored := Snapshot.restore(Snapshot.take(played))
			return restored.ok and restored.run.state == played.state and restored.run.journal == played.journal
	return false
