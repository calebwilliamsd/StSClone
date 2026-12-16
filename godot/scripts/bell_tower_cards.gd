extends RefCounted

# The Bellkeeper's Bell cards (content version 134 onward).
#
# The Bell sits beside the Bellkeeper from the first turn. Every card you exhaust adds a Peal to it:
# an Attack adds brass, a Skill adds silver and a Power adds gold. At three Peals the Bell rings.
# Each brass Peal deals 6 damage to every enemy, each silver Peal gives 6 Block and each gold Peal
# draws a card. One Peal of each tone is a chord, and a chord pays double.
#
# The pool has three overlapping themes. Brass Band hits hard and exhausts Attacks, Silver Ward
# exhausts Skills for Block, and Composer shapes the Peals into chords. Most cards cost 0 or 1,
# and cards that exhaust themselves sit a little above par because they also feed the Bell.

const Characters = preload("res://scripts/characters.gd")

const VERSION := Characters.BELL_TOWER_VERSION
const TONES := ["brass", "silver", "gold"]

static func _effect(kind: String, amount: int) -> Dictionary:
	return {"kind": kind, "amount": amount}

static func _bell(op: String, amount: int, text: String, extra := {}) -> Dictionary:
	var effect := {"kind": "bell", "op": op, "amount": amount, "text": text}
	effect.merge(extra)
	return effect

static func _peal(tones: Array) -> Dictionary:
	var names: Array = tones.map(func(tone): return str(tone))
	var text := "Add a %s Peal" % names[0] if names.size() == 1 else "Add %s Peals" % " and ".join(names)
	return _bell("peal", tones.size(), text, {"tones": tones})

static func _mod(mod: String, amount: int, text: String) -> Dictionary:
	return _bell("mod", amount, text, {"mod": mod})

static func _card(name: String, type: String, rarity: String, cost: int, effects: Array, upgrade: Dictionary,
		extra := {}) -> Dictionary:
	var card := {"name": name, "type": type, "rarity": rarity, "cost": cost, "effects": effects, "upgrade": upgrade,
		"introduced_in": VERSION, "bell": true}
	card.merge(extra)
	return card

static func _up(effects: Array, extra := {}) -> Dictionary:
	var upgrade := {"effects": effects}
	upgrade.merge(extra)
	return upgrade

static func starting_deck() -> Array:
	return [
		"clapperStrike", "clapperStrike", "clapperStrike", "clapperStrike",
		"tollGuard", "tollGuard", "tollGuard", "tollGuard",
		"hammerOn", "hallowedWard"
	]

# Raw numbers before the power scale below.
static func _base_cards() -> Dictionary:
	var ring_if_two := _bell("ring", 2, "If the Bell holds 2+ Peals, it rings now")
	return {
		# Basics.
		"clapperStrike": _card("Clapper Strike", "attack", "basic", 1, [_effect("attack", 6)], _up([_effect("attack", 9)])),
		"tollGuard": _card("Toll Guard", "skill", "basic", 1, [_effect("block", 5)], _up([_effect("block", 8)])),

		# Brass Band commons: hard hits that exhaust into brass Peals.
		"hammerOn": _card("Hammer On", "attack", "common", 1, [_effect("attack", 9)], _up([_effect("attack", 12)]),
			{"exhaust": true}),
		"ringOut": _card("Ring Out", "attack", "common", 1, [_effect("attack", 5), ring_if_two],
			_up([_effect("attack", 8), ring_if_two])),
		"shatteredToll": _card("Shattered Toll", "attack", "common", 0, [_effect("attack", 5)], _up([_effect("attack", 8)]),
			{"exhaust": true}),
		"pealSweep": _card("Peal Sweep", "attack", "common", 1, [_effect("area", 6)], _up([_effect("area", 9)]),
			{"exhaust": true}),
		"trebleCall": _card("Treble Call", "attack", "common", 1,
			[_effect("attack", 7), _bell("if_tones", 2, "If the Bell holds 2+ tones, draw 1", {"effects": [_effect("draw", 1)]})],
			_up([_effect("attack", 10), _bell("if_tones", 2, "If the Bell holds 2+ tones, draw 1", {"effects": [_effect("draw", 1)]})])),

		# Silver Ward commons: Block that exhausts into silver Peals.
		"hallowedWard": _card("Hallowed Ward", "skill", "common", 1, [_effect("block", 9)], _up([_effect("block", 12)]),
			{"exhaust": true}),
		"bellRope": _card("Bell Rope", "skill", "common", 0, [_effect("block", 4), _effect("draw", 1)],
			_up([_effect("block", 6), _effect("draw", 1)]), {"exhaust": true}),
		"vigilWard": _card("Vigil Ward", "skill", "common", 1,
			[_effect("block", 6), _bell("if_tone", 4, "+4 Block if the Bell holds silver", {"tone": "silver", "effects": [_effect("block", 4)]})],
			_up([_effect("block", 8), _bell("if_tone", 5, "+5 Block if the Bell holds silver", {"tone": "silver", "effects": [_effect("block", 5)]})])),

		# Composer commons: Peals of a chosen tone.
		"graceNote": _card("Grace Note", "skill", "common", 0, [_bell("missing", 1, "Add a Peal the Bell is missing")],
			_up([_bell("missing", 1, "Add a Peal the Bell is missing"), _effect("draw", 1)]), {"exhaust": true}),
		"overtone": _card("Overtone", "skill", "common", 1, [_effect("draw", 2)], _up([_effect("draw", 2)], {"cost": 0}),
			{"exhaust": true}),
		"bronzeBell": _card("Bronze Bell", "attack", "common", 1, [_effect("attack", 5), _effect("block", 5), _peal(["silver"])],
			_up([_effect("attack", 7), _effect("block", 7), _peal(["silver"])]), {"exhaust": true}),

		# Uncommons: the synergy layer.
		"brazenPeal": _card("Brazen Peal", "power", "uncommon", 1, [_mod("brass", 2, "Brass Peals deal 2 more")],
			_up([_mod("brass", 2, "Brass Peals deal 2 more")], {"cost": 0})),
		"carillonRush": _card("Carillon Rush", "attack", "uncommon", 1, [{"kind": "attack", "amount": 3, "hits": 3}],
			_up([{"kind": "attack", "amount": 4, "hits": 3}]), {"exhaust": true}),
		"brazenWake": _card("Brazen Wake", "attack", "uncommon", 1,
			[_effect("attack", 7), _bell("exhaust_top", 1, "Exhaust the top card of your draw pile")],
			_up([_effect("attack", 10), _bell("exhaust_top", 1, "Exhaust the top card of your draw pile")])),
		"ringingBlow": _card("Ringing Blow", "attack", "uncommon", 2,
			[_effect("attack", 12), _bell("ring", 1, "The Bell rings now if it holds a Peal")],
			_up([_effect("attack", 16), _bell("ring", 1, "The Bell rings now if it holds a Peal")])),
		"knell": _card("Knell", "attack", "uncommon", 1, [_bell("attack_peals", 5, "Deal 5 damage\n+3 per Peal on the Bell", {"bonus": 3})],
			_up([_bell("attack_peals", 6, "Deal 6 damage\n+4 per Peal on the Bell", {"bonus": 4})])),
		"echoShield": _card("Echo Shield", "skill", "uncommon", 1,
			[_effect("block", 5), _mod("echo", 4, "Next ring, each silver Peal also deals 4 to all enemies")],
			_up([_effect("block", 7), _mod("echo", 6, "Next ring, each silver Peal also deals 6 to all enemies")])),
		"sanctuaryToll": _card("Sanctuary Toll", "power", "uncommon", 1,
			[_mod("sanctuary", 1, "Block from silver Peals stays until your next turn")],
			_up([_mod("sanctuary", 1, "Block from silver Peals stays until your next turn")], {"cost": 0})),
		"silentHours": _card("Silent Hours", "power", "uncommon", 1,
			[_mod("silent", 4, "Turn start: gain 4 Block if the Bell holds silver")],
			_up([_mod("silent", 6, "Turn start: gain 6 Block if the Bell holds silver")])),
		"votive": _card("Votive", "skill", "uncommon", 1, [_bell("block_peals", 3, "Gain 3 Block\n+3 per Peal on the Bell", {"bonus": 3})],
			_up([_bell("block_peals", 5, "Gain 5 Block\n+4 per Peal on the Bell", {"bonus": 4})])),
		"tuningFork": _card("Tuning Fork", "skill", "uncommon", 0, [_bell("tune", 1, "Retune a repeated Peal to a missing tone"), _effect("draw", 1)],
			_up([_bell("tune", 1, "Retune a repeated Peal to a missing tone"), _effect("draw", 2)])),
		"hymn": _card("Hymn", "power", "uncommon", 1, [_mod("hymn", 1, "Whenever the Bell plays a chord, gain 1 Energy")],
			_up([_mod("hymn", 1, "Whenever the Bell plays a chord, gain 1 Energy")], {"cost": 0})),
		"counterpoint": _card("Counterpoint", "skill", "uncommon", 1, [_peal(["brass", "gold"])],
			_up([_peal(["brass", "gold"])], {"cost": 0}), {"exhaust": true}),
		"changeRinging": _card("Change Ringing", "skill", "uncommon", 1,
			[_effect("draw", 1), _bell("draw_tones", 1, "Draw 1 more per tone on the Bell")],
			_up([_effect("draw", 1), _bell("draw_tones", 1, "Draw 1 more per tone on the Bell")], {"cost": 0})),

		# Rares: unusual, and one copy is plenty.
		"clangor": _card("Clangor", "attack", "rare", 2,
			[_bell("exhaust_hand", 5, "Exhaust your hand. Each Attack exhausted deals 5 to all enemies")],
			_up([_bell("exhaust_hand", 5, "Exhaust your hand. Each Attack exhausted deals 5 to all enemies")], {"cost": 1}),
			{"exhaust": true}),
		"vesper": _card("Vesper", "power", "rare", 2, [_mod("vesper", 1, "When the Bell rings, heal 1 per silver Peal")],
			_up([_mod("vesper", 1, "When the Bell rings, heal 1 per silver Peal")], {"cost": 1})),
		"crescendo": _card("Crescendo", "power", "rare", 2, [_mod("crescendo", 1, "Each chord this fight pays 50% more than the last")],
			_up([_mod("crescendo", 1, "Each chord this fight pays 50% more than the last")], {"cost": 1})),
		"bourdonStrike": _card("Bourdon Strike", "attack", "rare", 2, [_effect("attack", 18), _peal(["brass", "brass"])],
			_up([_effect("attack", 24), _peal(["brass", "brass"])]), {"exhaust": true}),
		"consecrate": _card("Consecrate", "power", "rare", 2, [_mod("consecrate", 1, "Block from the Bell also deals half as damage to all enemies")],
			_up([_mod("consecrate", 1, "Block from the Bell also deals half as damage to all enemies")], {"cost": 1})),
		"grandCarillon": _card("Grand Carillon", "skill", "rare", 1, [_mod("double", 1, "The Bell's next ring happens twice")],
			_up([_mod("double", 1, "The Bell's next ring happens twice"), _effect("draw", 1)]), {"exhaust": true}),
	}

# Bench runs showed the pool at the plain 6-damage-per-Energy rate wins almost no runs at the final
# oath, so every drafted card's plain damage and Block is scaled up by half. Basics keep their numbers.
const POWER_SCALE := 1.65

static func _scaled(effects: Array) -> Array:
	var out: Array = []
	for effect in effects:
		var copy: Dictionary = effect.duplicate(true)
		if str(copy.get("kind", "")) in ["attack", "area", "block"]:
			copy.amount = int(ceil(int(copy.amount) * POWER_SCALE))
		out.append(copy)
	return out

static func cards() -> Dictionary:
	var result := _base_cards()
	for id in result:
		var card: Dictionary = result[id]
		if str(card.rarity) == "basic":
			continue
		card.effects = _scaled(card.effects)
		if card.upgrade.has("effects"):
			card.upgrade.effects = _scaled(card.upgrade.effects)
	return result
