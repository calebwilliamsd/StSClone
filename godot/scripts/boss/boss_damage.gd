extends RefCounted
# Boss relics for one group. Every boss relic works for every hero. Each hook is called by
# scripts/boss_relics.gd in every fight where the hero holds any boss relic; check that the
# relic's rule is held (state.rules[rule]) before acting.

const Characters = preload("res://scripts/characters.gd")
# The rule name of every boss relic in this file, matching each relic's "rule".
const RULES := []

static func relics() -> Dictionary:
	return {}

static func fight_start(_rules, _state: Dictionary) -> void:
	pass

# Start of the hero's turn, before Energy is set and cards are drawn.
static func turn_start(_rules, _state: Dictionary) -> void:
	pass

# Start of the hero's turn, after the draw and the board pieces' turn-start effects.
static func after_draw(_rules, _state: Dictionary) -> void:
	pass

# A card was just paid for and is about to resolve.
static func card_played(_rules, _state: Dictionary, _card: Dictionary) -> void:
	pass

# A card has fully resolved and gone to its pile.
static func card_resolved(_rules, _state: Dictionary, _card: Dictionary, _instance: Dictionary) -> void:
	pass

static func hit_bonus(_rules, _state: Dictionary) -> int:
	return 0

static func enemy_hit(_rules, _state: Dictionary, _enemy: Dictionary, _index: int, _loss: int) -> void:
	pass

static func enemy_died(_rules, _state: Dictionary, _enemy: Dictionary, _index: int) -> void:
	pass

# The hero lost HP (loss) or had Block soak a hit (absorbed). source is the attacker's name or a status.
static func player_hit(_rules, _state: Dictionary, _loss: int, _absorbed: int, _source: String) -> void:
	pass

# End of the hero's turn, before enemies act.
static func turn_end(_rules, _state: Dictionary) -> void:
	pass
