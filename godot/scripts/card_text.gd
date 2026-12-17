extends RefCounted

# One card's cost, type and rules text, as the route map, the shop, the deck
# list and the Library show it. Effect wording comes from the combat screen.
const BattleUI = preload("res://scripts/combat_lab.gd")
const Characters = preload("res://scripts/characters.gd")

static func describe(cards: Dictionary, id: String, upgraded := false) -> String:
	var card: Dictionary = cards[id]
	var version: Dictionary = card.upgrade if upgraded else card
	var tags: Array[String] = []
	for keyword in ["exhaust", "retain", "ethereal"]:
		if card.get(keyword, false):
			tags.append(keyword.capitalize())
	var details := "%s Energy · %s%s\n%s" % [BattleUI.CombatCard.cost_text(card.merged(version, true)), card.type.capitalize(),
		" · Neutral" if card.get("character") == Characters.NEUTRAL else "", BattleUI.effect_text(version.effects, cards)]
	if not tags.is_empty():
		details += "\n" + " · ".join(tags)
	return details
