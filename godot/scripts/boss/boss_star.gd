extends RefCounted
# Boss relics for one group. Each hook is called by scripts/boss_relics.gd for every fight;
# check that the relic's rule is held (BossRelics.held_id) before acting.

const Characters = preload("res://scripts/characters.gd")
# The rule name of every boss relic in this file, matching each relic's "rule".
const RULES := []

static func relics() -> Dictionary:
	return {}

static func fight_start(_rules, _state: Dictionary) -> void:
	pass

static func turn_start(_rules, _state: Dictionary) -> void:
	pass

static func card_played(_rules, _state: Dictionary, _card: Dictionary) -> void:
	pass

static func hit_bonus(_rules, _state: Dictionary) -> int:
	return 0

static func enemy_hit(_rules, _state: Dictionary, _enemy: Dictionary, _index: int, _loss: int) -> void:
	pass

static func enemy_died(_rules, _state: Dictionary, _enemy: Dictionary, _index: int) -> void:
	pass

static func turn_end(_rules, _state: Dictionary) -> void:
	pass
