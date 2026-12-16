extends Control
## Holds the hand as a fan of cards. Each card button keeps an upright slot that
## receives the pointer; only its face tilts, lifts and grows.

const CombatCard = preload("res://scripts/combat_card.gd")
const CARD_SCALE := 0.78
const RAISED_SCALE := 1.08
## The player's draw and discard piles, in this control's coordinates.
var draw_from := Vector2.ZERO
var discard_to := Vector2.ZERO
var exhaust_to := Vector2.ZERO
var reduce_motion := false
## Cards get smaller in a short window, so the fighters' health stays in view.
var rest_scale := CARD_SCALE
## Room kept clear at each side for the Energy stone, piles and End turn.
var side_room := 210.0

func _ready() -> void:
	resized.connect(func(): arrange(true))

func cards() -> Array:
	return get_children().filter(func(child): return child is CombatCard and not child.is_queued_for_deletion())

## Records where each card's face is, so a redrawn hand carries on from there.
func remember() -> Dictionary:
	var places := {}
	for card in cards():
		places[card.get_meta("card_uid", -1)] = {"at": card.position + card.face.position, "turn": card.face.rotation,
			"scale": card.face.scale}
	return places

func slot(index: int, count: int) -> Dictionary:
	var card_size := CombatCard.NATIVE * rest_scale
	var room := maxf(card_size.x, size.x - side_room * 2.0)
	var step := minf(card_size.x + 6.0, (room - card_size.x) / maxf(1.0, count - 1))
	var offset := index - (count - 1) * 0.5
	var lean := clampf(offset * 0.034, -0.17, 0.17)
	return {"center": Vector2(size.x * 0.5 + offset * step, size.y - card_size.y * 0.5 - 6.0 + absf(offset) * absf(offset) * 2.2), "turn": lean}

## Moves every card to its place. New cards fly from the draw pile.
func arrange(at_once := false, places := {}) -> void:
	var all := cards()
	var raised := -1
	for index in range(all.size()):
		if all[index].is_raised() or all[index].highlighted:
			raised = index
	var arrivals := 0
	for card in all:
		if not is_equal_approx(card.card_scale, rest_scale):
			card.card_scale = rest_scale
			card.custom_minimum_size = CombatCard.NATIVE * rest_scale
			card.size = card.custom_minimum_size
	for index in range(all.size()):
		var card = all[index]
		var home := slot(index, all.size())
		card.position = home.center - card.size * 0.5
		var pivot: Vector2 = CombatCard.NATIVE * 0.5
		var center := Vector2(card.size * 0.5)
		var turn: float = home.turn
		var grow := rest_scale
		if index == raised:
			turn = 0.0
			grow = RAISED_SCALE
			center.y = size.y - 10.0 - CombatCard.NATIVE.y * RAISED_SCALE * 0.5 - card.position.y
		elif raised >= 0:
			var gap := index - raised
			center.x += signf(gap) * maxf(0.0, 46.0 - 15.0 * (absi(gap) - 1))
		card.z_index = 20 if index == raised else 0
		var goal: Vector2 = center - pivot
		if card.glide != null and card.glide.is_valid():
			card.glide.kill()
		var uid: int = card.get_meta("card_uid", -1)
		var delay := 0.0
		if not places.is_empty() or card.has_meta("arriving"):
			if places.has(uid):
				card.face.position = places[uid].at - card.position
				card.face.rotation = places[uid].turn
				card.face.scale = places[uid].scale
			elif card.has_meta("arriving") and not reduce_motion:
				card.face.position = draw_from - pivot - card.position
				card.face.scale = Vector2.ONE * 0.12
				card.face.rotation = -0.5
				delay = arrivals * 0.05
				arrivals += 1
		card.remove_meta("arriving")
		if at_once or reduce_motion:
			card.face.position = goal
			card.face.rotation = turn
			card.face.scale = Vector2.ONE * grow
			continue
		card.glide = card.create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		var time := 0.16 if delay == 0.0 and arrivals == 0 else 0.30
		card.glide.tween_property(card.face, "position", goal, time).set_delay(delay)
		card.glide.tween_property(card.face, "rotation", turn, time).set_delay(delay)
		card.glide.tween_property(card.face, "scale", Vector2.ONE * grow, time).set_delay(delay)

## Sends a card that left the hand to its pile. The picture is only for show.
func send_away(card: Control, played: bool, exhausted: bool) -> void:
	if reduce_motion or not is_inside_tree():
		return
	var face: Control = card.face
	var start := card.position + face.position
	if card.glide != null and card.glide.is_valid():
		card.glide.kill()
	card.remove_child(face)
	add_child(face)
	face.position = start
	face.z_index = 30
	var flight := face.create_tween()
	if played:
		var middle := Vector2(size.x * 0.5, size.y - 430.0) - CombatCard.NATIVE * 0.5
		flight.set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		flight.tween_property(face, "position", middle, 0.16)
		flight.tween_property(face, "rotation", 0.0, 0.16)
		flight.tween_property(face, "scale", Vector2.ONE * 0.8, 0.16)
		flight.chain().tween_interval(0.10)
		flight.chain()
	else:
		flight.set_parallel()
	if exhausted:
		card.shade.set_shader_parameter("dissolve", 0.0)
		flight.tween_property(card.shade, "shader_parameter/dissolve", 1.0, 0.4)
		flight.tween_property(face, "modulate:a", 0.0, 0.4)
	else:
		flight.tween_property(face, "position", discard_to - CombatCard.NATIVE * 0.5, 0.26).set_ease(Tween.EASE_IN)
		flight.tween_property(face, "rotation", 0.7, 0.26)
		flight.tween_property(face, "scale", Vector2.ONE * 0.1, 0.26)
	flight.chain().tween_callback(face.queue_free)
