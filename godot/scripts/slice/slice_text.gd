extends RefCounted
## Card and intent wording for the vertical slice. Numbers already include
## Strength, Weak, Vulnerable and Dexterity, colored when they differ.

const Style = preload("res://scripts/slice/slice_style.gd")
const CombatLab = preload("res://scripts/combat_lab.gd")

const KEYWORDS := {
	"Block": "Until your next turn, Block prevents damage.",
	"Vulnerable": "Takes 50% more damage from attacks.",
	"Weak": "Deals 25% less damage with attacks.",
	"Strength": "Adds damage to every attack hit.",
	"Dexterity": "Adds Block to every Block gain from cards.",
	"Exhaust": "Removed until the end of combat when played.",
	"Retain": "Stays in your hand at the end of your turn.",
	"Copper Splinter": "A 0-cost attack that deals 3 damage and Exhausts.",
	"Energy": "Spent to play cards. Refills to 3 each turn."
}

static func _number(value: int, base: int) -> String:
	if value > base:
		return "[color=%s]%d[/color]" % [Style.hex(Style.UP), value]
	if value < base:
		return "[color=%s]%d[/color]" % [Style.hex(Style.DOWN), value]
	return str(value)

static func _key(word: String) -> String:
	return "[color=%s]%s[/color]" % [Style.hex(Style.KEYWORD), word]

static func attack_value(amount: int, player: Dictionary, enemy: Variant) -> int:
	var base := maxi(0, amount + int(player.status.strength))
	var weak := 3 if int(player.status.weak) > 0 else 4
	var vulnerable := 2
	if enemy is Dictionary and int(enemy.status.get("vulnerable", 0)) > 0:
		vulnerable = 3
	return (base * weak * vulnerable) / 8

static func describe(card: Dictionary, player: Dictionary, enemy: Variant, definitions: Dictionary) -> String:
	var lines: Array[String] = []
	if card.get("retain", false):
		lines.append(_key("Retain") + ".")
	for effect in card.effects:
		var amount: int = effect.get("amount", 0)
		match effect.kind:
			"attack":
				var value := attack_value(amount, player, enemy)
				var hits: int = effect.get("hits", 1)
				if hits == 1:
					lines.append("Deal %s damage." % _number(value, amount))
				else:
					lines.append("Deal %s damage %d times." % [_number(value, amount), hits])
			"block":
				var block := maxi(0, amount + int(player.status.dexterity))
				lines.append("Gain %s %s." % [_number(block, amount), _key("Block")])
			"status":
				var status := str(effect.status).capitalize()
				if effect.target == "enemy":
					lines.append("Apply %d %s." % [amount, _key(status)])
				else:
					lines.append("Gain %d %s." % [amount, _key(status)])
			"create":
				var created: String = definitions[effect.card].name
				lines.append("Add %d %s%s to your hand." % [amount, _key(created), "s" if amount != 1 else ""])
			"selfLoss":
				lines.append("Lose %d HP." % amount)
			"energy":
				lines.append("Gain %d %s." % [amount, _key("Energy")])
			"draw":
				lines.append("Draw %d card%s." % [amount, "" if amount == 1 else "s"])
			"heal":
				lines.append("Heal %d HP." % amount)
			_:
				lines.append(CombatLab.effect_text([effect], definitions))
	if card.get("exhaust", false):
		lines.append(_key("Exhaust") + ".")
	return "[center]" + "\n".join(lines) + "[/center]"

static func keywords_of(card: Dictionary, definitions: Dictionary) -> Array[String]:
	var found: Array[String] = []
	var add := func(word: String):
		if not found.has(word):
			found.append(word)
	if card.get("retain", false):
		add.call("Retain")
	for effect in card.effects:
		match effect.kind:
			"block":
				add.call("Block")
			"status":
				add.call(str(effect.status).capitalize())
			"create":
				add.call(definitions[effect.card].name)
			"energy":
				add.call("Energy")
	if card.get("exhaust", false):
		add.call("Exhaust")
	return found.filter(func(word): return KEYWORDS.has(word))

static func intent_summary(intent: Variant) -> Dictionary:
	# Icon kind, the number to print beside it, and a one-line tooltip.
	if intent == null:
		return {}
	match intent.kind:
		"attack":
			var count: int = intent.get("hits", 1)
			if count > 1:
				return {"icon": "attack", "value": "%dx%d" % [intent.amount, count],
					"title": "Peal", "text": "Intends to attack for %d damage %d times." % [intent.amount, count]}
			return {"icon": "attack", "value": str(intent.amount),
				"title": "Aggressive", "text": "Intends to attack for %d damage." % intent.amount}
		"charged_attack":
			var hits: int = intent.get("hits", 1)
			return {"icon": "heavy", "value": "%dx%d" % [intent.amount, hits] if hits > 1 else str(intent.amount),
				"title": "Double Toll", "text": ("Intends to attack for %d damage %d times.
" % [intent.amount, hits])
					+ "[color=#f2c46b]Break all of its Block to interrupt it.[/color]"}
		"brace", "block":
			return {"icon": "defend", "value": "",
				"title": "Bracing", "text": "Intends to gain %d Block, then wind up a Double Toll.
" % intent.amount
					+ "[color=#f2c46b]Breaking that Block interrupts the Toll.[/color]"}
		"recover":
			return {"icon": "stunned", "value": "",
				"title": "Staggered", "text": "Its guard is broken. It reels and will not attack this turn."}
		"strength":
			return {"icon": "buff", "value": "",
				"title": "Strengthening", "text": "Intends to gain %d Strength." % intent.amount}
	var text := str(intent.kind).capitalize()
	return {"icon": "unknown", "value": str(intent.get("amount", "")), "title": text, "text": text}
