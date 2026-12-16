extends RefCounted

# Enemy traits (content version 140): passive rules that make the plainer regional fights,
# elites and bosses each test a different deck weakness. Traits are keyed by encounter and
# by enemy position, and only apply when combat options carry "enemyTraits".
#
#   barbs N    Each of your hits on it, even into Block, deals N damage to you.   (many small hits)
#   undertide N  If you dealt it no damage last turn, it heals N and gains N Block on its turn. (slow decks, ignoring a foe)
#   tithe N    At the end of your turn you lose N HP for each unspent Energy.     (clunky hands)
#   hush N     Each card you play after your fifth in a turn gives every enemy N Block. (long combo turns)
#   covet N    Whenever you play a Power, it gains N Strength.                    (power-heavy setups)
#   pecking N  On its turn, if it is the last enemy standing, it gains N Strength. (kill order)
#   spite N    The first time each turn it loses 10 or more HP from one hit, it gains N Strength. (one-shot burst decks)
#   muffle     While it lives, your board piece's start-of-turn bonuses are skipped on even turns. (leaning on the board)

const SPITE_THRESHOLD := 10
const HUSH_FREE_PLAYS := 5

const NAMES := {
	"barbs": "Barbs", "undertide": "Undertide", "tithe": "Tithe", "hush": "Hush",
	"covet": "Covet", "pecking": "Pecking Order", "spite": "Spite", "muffle": "Muffle"
}

const TABLE := {
	# The Tideworks
	"corroded": [{"barbs": 1}],
	"rookery": [{"undertide": 4}, {"covet": 2}],
	"bell_escort": [{"barbs": 1}, {"undertide": 4}],
	"sexton": [{"spite": 2, "covet": 2}],
	"carillon_trial": [{"hush": 3}],
	# Kilnward
	"kiln_sentries": [{"tithe": 2}, {"barbs": 2}],
	"kiln_choir": [{"undertide": 6}, {"pecking": 3}],
	"kiln_elite": [{"muffle": 1, "spite": 2}],
	"furnace_cantor": [{"tithe": 3, "covet": 2}],
	# Mute Belfry
	"hollow_watch": [{"muffle": 1}, {"barbs": 2}],
	"hollow_procession": [{"hush": 2}, {"pecking": 4}],
	"hollow_duet": [{"spite": 3}, {"undertide": 8}],
	"hollow_elite": [{"covet": 3, "tithe": 3}],
	"hollow_crown": [{"hush": 4, "muffle": 1}],
}

static func for_enemy(encounter: String, index: int) -> Dictionary:
	var rows: Array = TABLE.get(encounter, [])
	return rows[index].duplicate() if index < rows.size() else {}

static func describe(key: String, amount: int) -> String:
	match key:
		"barbs":
			return "Each of your hits on it, even into Block, deals %d damage to you." % amount
		"undertide":
			return "If you dealt it no damage on your last turn, it heals %d and gains %d Block on its turn." % [amount, amount]
		"tithe":
			return "At the end of your turn, you lose %d HP for each unspent Energy." % amount
		"hush":
			return "Each card you play after your %s in a turn gives every enemy %d Block." % ["fifth", amount]
		"covet":
			return "Whenever you play a Power, it gains %d Strength." % amount
		"pecking":
			return "On its turn, if it is the last enemy standing, it gains %d Strength." % amount
		"spite":
			return "The first time each turn it loses %d or more HP from one hit, it gains %d Strength." % [SPITE_THRESHOLD, amount]
		"muffle":
			return "While it lives, your board piece's start-of-turn bonuses are skipped on even turns."
	return ""

# One line for the combat log.
static func event_line(event: Dictionary) -> String:
	var amount := int(event.get("amount", 0))
	match str(event.get("trait", "")):
		"barbs":
			return "Barbs  ·  The %s's barbs deal %d to you" % [event.actor, amount]
		"undertide":
			return "Undertide  ·  The %s heals %d and gains %d Block" % [event.actor, amount, amount]
		"tithe":
			return "Tithe  ·  You lose %d HP for unspent Energy" % amount
		"hush":
			return "Hush  ·  Every enemy gains %d Block" % amount
		"covet":
			return "Covet  ·  The %s gains %d Strength" % [event.actor, amount]
		"pecking":
			return "Pecking Order  ·  The %s gains %d Strength" % [event.actor, amount]
		"spite":
			return "Spite  ·  The %s gains %d Strength" % [event.actor, amount]
		"muffle":
			return "Muffle  ·  The %s muffles your board piece this turn" % event.actor
	return "The %s stirs" % event.get("actor", "enemy")

static func label(key: String, amount: int) -> String:
	return NAMES.get(key, key) if key == "muffle" else "%s %d" % [NAMES.get(key, key), amount]

static func valid(traits: Variant) -> bool:
	if not traits is Dictionary:
		return false
	for key in traits:
		if not NAMES.has(key) or typeof(traits[key]) != TYPE_INT or traits[key] <= 0:
			return false
	return true

static func _living(state: Dictionary, key: String) -> Array:
	return state.enemies.filter(func(enemy): return enemy.hp > 0 and int(enemy.get("traits", {}).get(key, 0)) > 0)

static func _strongest(state: Dictionary, key: String) -> int:
	var best := 0
	for enemy in _living(state, key):
		best = maxi(best, int(enemy.traits[key]))
	return best

# Called at the start of each player turn, before the board pieces act.
static func turn_start(rules: Object, state: Dictionary) -> void:
	state["traitPlays"] = 0
	state["muffled"] = int(state.turn) % 2 == 0 and not _living(state, "muffle").is_empty()
	if state.muffled:
		rules._log(state, "trait", {"actor": _living(state, "muffle")[0].name, "trait": "muffle", "amount": 0})
	for enemy in state.enemies:
		if enemy.has("traits"):
			enemy["traitHurtNow"] = false
			enemy["traitSpited"] = false

# Called after a card's cost is paid and before its effects resolve.
static func card_played(rules: Object, state: Dictionary, card: Dictionary) -> void:
	if not state.has("traitPlays"):
		return
	state.traitPlays += 1
	if card.type == "power":
		for enemy in _living(state, "covet"):
			rules._log(state, "trait", {"actor": enemy.name, "trait": "covet", "amount": enemy.traits.covet})
			rules._give_status(state, enemy, "strength", int(enemy.traits.covet))
	var hush := _strongest(state, "hush")
	if hush > 0 and int(state.traitPlays) > HUSH_FREE_PLAYS:
		rules._log(state, "trait", {"actor": _living(state, "hush")[0].name, "trait": "hush", "amount": hush})
		for enemy in state.enemies:
			if enemy.hp > 0:
				rules._gain_block(state, enemy, hush)

# Called from _damage for every hit the player lands on an enemy, after the HP changes.
static func enemy_hit(rules: Object, state: Dictionary, enemy: Dictionary, loss: int, absorbed: int, status: String) -> void:
	if not enemy.has("traits") or loss + absorbed <= 0:
		return
	enemy["traitHurtNow"] = true
	var traits: Dictionary = enemy.traits
	if status.is_empty() and int(traits.get("barbs", 0)) > 0 and state.player.hp > 0:
		rules._log(state, "trait", {"actor": enemy.name, "trait": "barbs", "amount": traits.barbs})
		rules._damage(state, state.player, int(traits.barbs), -1, false, enemy.name)
	if int(traits.get("spite", 0)) > 0 and loss >= SPITE_THRESHOLD and enemy.hp > 0 and not enemy.get("traitSpited", false):
		enemy["traitSpited"] = true
		rules._log(state, "trait", {"actor": enemy.name, "trait": "spite", "amount": traits.spite})
		rules._give_status(state, enemy, "strength", int(traits.spite))

# Called at the very start of _end_turn, while unspent Energy is still known.
static func turn_end(rules: Object, state: Dictionary) -> void:
	var tithe := _strongest(state, "tithe")
	if tithe > 0 and int(state.energy) > 0 and state.player.hp > 0:
		rules._log(state, "trait", {"actor": _living(state, "tithe")[0].name, "trait": "tithe", "amount": tithe * int(state.energy)})
		rules._damage(state, state.player, tithe * int(state.energy), -1, true, "")
	for enemy in state.enemies:
		if enemy.has("traits"):
			enemy["traitHurtLast"] = enemy.get("traitHurtNow", false)

# Called on the enemy's turn right after its Block resets.
static func enemy_turn(rules: Object, state: Dictionary, index: int) -> void:
	var enemy: Dictionary = state.enemies[index]
	if not enemy.has("traits") or enemy.hp <= 0:
		return
	var traits: Dictionary = enemy.traits
	if int(traits.get("undertide", 0)) > 0 and not enemy.get("traitHurtLast", true):
		var amount := int(traits.undertide)
		var healed := mini(amount, int(enemy.maxHp) - int(enemy.hp))
		enemy.hp += healed
		rules._log(state, "trait", {"actor": enemy.name, "trait": "undertide", "amount": amount, "target": index})
		rules._gain_block(state, enemy, amount)
	if int(traits.get("pecking", 0)) > 0 and state.enemies.filter(func(other): return other.hp > 0).size() == 1:
		rules._log(state, "trait", {"actor": enemy.name, "trait": "pecking", "amount": traits.pecking, "target": index})
		rules._give_status(state, enemy, "strength", int(traits.pecking))
