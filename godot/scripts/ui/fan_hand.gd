extends Control
## Holds the hand as a gentle fan of cards along a shallow arc. Each card button
## keeps an upright slot that receives the pointer; only its face tilts, lifts
## and grows. Slots never overlap, and the raised card's slot widens and grows
## upward, so moving the pointer across the hand never makes a card flicker.

const CombatCard = preload("res://scripts/combat_card.gd")
const Style = preload("res://scripts/slice/slice_style.gd")
const CARD_SCALE := 0.78
## A raised card grows to this many times its resting size.
const RAISE := 1.45
## Kept for callers that ask for the raised size directly.
const RAISED_SCALE := CARD_SCALE * RAISE
## Tilt per card from the middle, and the most the outer cards tilt.
const LEAN_STEP := 0.05
const LEAN_MOST := 0.15
## How far the outer cards of a full fan sit below the middle, at full size.
const ARC_DROP := 18.0
## Room left under the resting cards and under a raised card.
const FOOT := 24.0
const RAISED_FOOT := 8.0
const HOVER_TIME := 0.14
const ARRIVE_TIME := 0.34
const ARRIVE_GAP := 0.075
const HINT_WIDTH := 270.0

## The player's draw and discard piles, in this control's coordinates.
var draw_from := Vector2.ZERO
var discard_to := Vector2.ZERO
var exhaust_to := Vector2.ZERO
var reduce_motion := false
## Cards get smaller in a short window, so the fighters' health stays in view.
var rest_scale := CARD_SCALE
## Room kept clear at each side for the Energy stone, piles and End turn.
var side_room := 210.0
## Flying faces and the raised card's note are drawn here, above the hand, so
## the hand itself holds only cards.
var flights: Control
var hint: PanelContainer
var hint_text: Label
## A card picked up by the pointer, drawn in the drag preview.
var ghost: Control
## Cards sent away in this frame, so their flights and new draws are staggered.
var _leaving := 0
var _leaving_frame := -1

func _ready() -> void:
	resized.connect(func(): arrange(true))
	flights = Control.new()
	flights.name = "HandFlights"
	flights.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flights.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	flights.z_index = 30
	hint = PanelContainer.new()
	hint.name = "CardNote"
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint.add_theme_stylebox_override("panel", _hint_box())
	hint.custom_minimum_size = Vector2(HINT_WIDTH, 0)
	hint.hide()
	hint_text = Style.label("", "body", 16, Style.INK, 4)
	hint_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint_text.custom_minimum_size = Vector2(HINT_WIDTH - 24.0, 0)
	hint.add_child(hint_text)
	flights.add_child(hint)
	_flight_layer.call_deferred()

func _hint_box() -> StyleBoxFlat:
	var box := Style.panel(Color(0.07, 0.05, 0.04, 0.94), Color("#c79a52"), 2, 8)
	box.set_content_margin_all(12)
	return box

## The layer sits beside the hand, under the same parent, with the same rect.
func _flight_layer() -> Control:
	if flights.get_parent() == null and get_parent() != null:
		get_parent().add_child(flights)
	return flights

func cards() -> Array:
	return get_children().filter(func(child): return child is CombatCard and not child.is_queued_for_deletion())

## Records where each card's face is, so a redrawn hand carries on from there.
func remember() -> Dictionary:
	var places := {}
	for card in cards():
		places[card.get_meta("card_uid", -1)] = {"at": card.position + card.face.position, "turn": card.face.rotation,
			"scale": card.face.scale, "arrive_at": card.get_meta("arrive_at", 0)}
	return places

## The resting place of one card: its center, tilt and the gap to its neighbors.
func slot(index: int, count: int) -> Dictionary:
	var card_size := CombatCard.NATIVE * rest_scale
	var room := maxf(card_size.x, size.x - side_room * 2.0)
	var step := minf(card_size.x * 0.95, (room - card_size.x) / maxf(1.0, count - 1))
	var offset := index - (count - 1) * 0.5
	var lean := clampf(offset * minf(LEAN_STEP, 0.30 / maxf(1.0, count - 1)), -LEAN_MOST, LEAN_MOST)
	var drop := ARC_DROP * rest_scale / CARD_SCALE * pow(lean / LEAN_MOST, 2.0)
	var center := Vector2(size.x * 0.5 + offset * step, size.y - FOOT - card_size.y * 0.5 + drop)
	return {"center": center, "turn": lean, "step": step}

## The card that is lifted: the one under the pointer first, then the one with
## focus, then one held for aiming, then the selected one.
func _raised_index(all: Array) -> int:
	for rank in range(4):
		for index in range(all.size()):
			var card = all[index]
			if card.has_meta("dragged"):
				continue
			if (rank == 0 and card.is_hovered()) or (rank == 1 and card.has_focus()) or (rank == 2 and card.has_meta("held")) \
					or (rank == 3 and card.highlighted):
				return index
	return -1

## Moves every card to its place. New cards fly from the draw pile.
func arrange(at_once := false, places := {}) -> void:
	var all := cards()
	var count := all.size()
	var raised := _raised_index(all)
	var rest_size := CombatCard.NATIVE * rest_scale
	var lift := rest_scale * RAISE
	var lifted_size := CombatCard.NATIVE * lift
	var now := Time.get_ticks_msec()
	var waiting := 0.0
	if _leaving_frame == Engine.get_process_frames() and _leaving > 0:
		waiting = 0.18 + 0.03 * _leaving
	var arrivals := 0
	var homes := []
	for index in range(count):
		homes.append(slot(index, count))
	var step: float = homes[0].step if count > 0 else rest_size.x
	# How far the raised card's neighbors move aside so its face stays clear.
	var push := maxf(rest_size.x * 0.2, lifted_size.x * 0.5 + rest_size.x * 0.5 - step + 8.0)
	var hold_half := maxf(rest_size.x * 0.5, lifted_size.x * 0.42)
	for index in range(count):
		var card = all[index]
		var home: Dictionary = homes[index]
		card.card_scale = rest_scale
		card.custom_minimum_size = Vector2.ZERO
		# The upright slot that takes the pointer.
		var left: float = home.center.x - rest_size.x * 0.5
		var right: float = home.center.x + rest_size.x * 0.5
		if step < rest_size.x:
			if index > 0:
				left = home.center.x - step * 0.5
			if index < count - 1:
				right = home.center.x + step * 0.5
		var top: float = home.center.y - rest_size.y * 0.5
		var center: Vector2 = home.center
		var turn: float = home.turn
		var grow := rest_scale
		if raised >= 0:
			var middle: float = homes[raised].center.x
			if index == raised:
				left = middle - hold_half
				right = middle + hold_half
				top = size.y - RAISED_FOOT - lifted_size.y
				turn = 0.0
				grow = lift
				center = Vector2(clampf(middle, lifted_size.x * 0.5 + 8.0, maxf(lifted_size.x * 0.5 + 8.0, size.x - lifted_size.x * 0.5 - 8.0)),
					size.y - RAISED_FOOT - lifted_size.y * 0.5)
			else:
				var gap := index - raised
				center.x += signf(gap) * push * pow(0.8, absi(gap) - 1)
				if gap < 0:
					right = minf(right, middle - hold_half)
				else:
					left = maxf(left, middle + hold_half)
		if right - left < 16.0:
			if index < raised:
				left = right - 16.0
			else:
				right = left + 16.0
		if card.shake != null and card.shake.is_valid():
			card.shake.kill()
		var spot := Vector2(left, top)
		var moved: Vector2 = spot - card.position
		card.position = spot
		card.size = Vector2(right - left, maxf(16.0, size.y - top))
		# The face stays where it was on screen while its slot moves under it.
		card.face.position -= moved
		card.z_index = 20 if index == raised else 0
		var goal: Vector2 = center - card.position - CombatCard.NATIVE * 0.5
		if card.glide != null and card.glide.is_valid():
			card.glide.kill()
		var uid: int = card.get_meta("card_uid", -1)
		var delay := 0.0
		var time := HOVER_TIME
		if places.has(uid):
			card.face.position = places[uid].at - card.position
			card.face.rotation = places[uid].turn
			card.face.scale = places[uid].scale
			if places[uid].arrive_at > now:
				card.set_meta("arrive_at", places[uid].arrive_at)
		elif card.has_meta("arriving") and not reduce_motion and not at_once:
			card.face.position = draw_from - CombatCard.NATIVE * 0.5 - card.position
			card.face.scale = Vector2.ONE * rest_scale * 0.18
			card.face.rotation = -0.6
			card.face.modulate.a = 0.0
			delay = waiting + arrivals * ARRIVE_GAP
			card.set_meta("arrive_at", now + int((delay + ARRIVE_TIME) * 1000.0))
			arrivals += 1
		card.remove_meta("arriving")
		# A card still on its way from the draw pile keeps its own pace.
		var due: int = card.get_meta("arrive_at", 0)
		if due > now and not at_once and not reduce_motion:
			time = minf(ARRIVE_TIME, (due - now) / 1000.0)
			delay = maxf(delay, (due - now) / 1000.0 - time)
		else:
			card.remove_meta("arrive_at")
		var shown := 0.35 if card.has_meta("dragged") else 1.0
		if at_once or reduce_motion:
			card.face.position = goal
			card.face.rotation = turn
			card.face.scale = Vector2.ONE * grow
			card.face.modulate.a = shown
			continue
		card.glide = card.create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		card.glide.tween_property(card.face, "position", goal, time).set_delay(delay)
		card.glide.tween_property(card.face, "rotation", turn, time).set_delay(delay)
		card.glide.tween_property(card.face, "scale", Vector2.ONE * grow, time).set_delay(delay) \
			.set_trans(Tween.TRANS_BACK if index == raised else Tween.TRANS_CUBIC)
		card.glide.tween_property(card.face, "modulate:a", shown, minf(time, 0.12)).set_delay(delay)
	_show_hint(all[raised] if raised >= 0 else null, homes[raised].center.x if raised >= 0 else 0.0, lifted_size)

## The raised card's note sits beside it rather than over its face.
func _show_hint(card: Control, middle: float, lifted_size: Vector2) -> void:
	if hint == null:
		return
	var note: String = card.tooltip_text.strip_edges() if card != null else ""
	if note.is_empty() or card.has_meta("held") or not is_visible_in_tree():
		hint.hide()
		return
	_flight_layer()
	hint_text.text = note
	hint.reset_size()
	middle = clampf(middle, lifted_size.x * 0.5 + 8.0, maxf(lifted_size.x * 0.5 + 8.0, size.x - lifted_size.x * 0.5 - 8.0))
	var right := middle + lifted_size.x * 0.5 + 14.0
	var x := right if right + hint.size.x <= size.x - 8.0 else middle - lifted_size.x * 0.5 - 14.0 - hint.size.x
	# Level with the lower part of the raised card: over its neighbors, clear of the fighters above.
	var y := clampf(size.y - RAISED_FOOT - lifted_size.y * 0.62, 8.0, maxf(8.0, size.y - hint.size.y - 8.0))
	var was_hidden := not hint.visible
	hint.position = Vector2(x, y)
	hint.show()
	if was_hidden and not reduce_motion:
		hint.modulate.a = 0.0
		hint.create_tween().tween_property(hint, "modulate:a", 1.0, 0.12).set_delay(0.06)
	elif reduce_motion:
		hint.modulate.a = 1.0

## Lifts a card that is about to be aimed.
func hold(card: Control) -> void:
	card.set_meta("held", true)
	arrange()

func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAG_END and is_inside_tree():
		var changed := false
		for card in cards():
			for mark in ["dragged", "held"]:
				if card.has_meta(mark):
					card.remove_meta(mark)
					changed = true
		ghost = null
		if changed:
			arrange()

## The drag preview of a card carried to the stage. It trails the pointer a
## little and leans the way it moves, starting from the card's place in hand.
## The card left behind in the hand fades until the drag ends.
func carry(card: Control, copy: Control) -> Control:
	var preview := DragGhost.new()
	preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	preview.card = copy
	preview.still = reduce_motion
	preview.start = card.face.get_global_transform() * (CombatCard.NATIVE * 0.5)
	preview.uid = card.get_meta("card_uid", -1)
	copy.mouse_filter = Control.MOUSE_FILTER_IGNORE
	copy.position = -CombatCard.NATIVE * copy.card_scale * 0.5
	preview.add_child(copy)
	ghost = preview
	card.set_meta("dragged", true)
	arrange()
	return preview

## Sends a card that left the hand on its way. `goes` is where it went: "discard",
## "exhaust", "power" or "draw" (true and false stand for exhaust and discard).
## A played card first heads for `aim`, or the middle of the stage when no
## target is given. The picture is only for show.
func send_away(card: Control, played: bool, goes: Variant = "discard", aim := Vector2(-1, -1)) -> void:
	if goes is bool:
		goes = "exhaust" if goes else "discard"
	if reduce_motion or not is_inside_tree():
		return
	var layer := _flight_layer()
	if layer.get_parent() == null:
		return
	if _leaving_frame != Engine.get_process_frames():
		_leaving_frame = Engine.get_process_frames()
		_leaving = 0
	var order := _leaving
	_leaving += 1
	var native := CombatCard.NATIVE
	var face: Control = card.face
	var middle: Vector2 = card.position + face.position + native * 0.5
	var start_scale: Vector2 = face.scale
	var start_turn: float = face.rotation
	if is_instance_valid(ghost) and ghost.uid == card.get_meta("card_uid", -2) and is_instance_valid(ghost.card):
		# A card let go over the stage leaves from where it was dropped.
		var dropped: Control = ghost.card
		middle = get_global_transform().affine_inverse() * (dropped.face.get_global_transform() * (native * 0.5))
		start_scale = dropped.face.scale
		start_turn = dropped.rotation
	if card.glide != null and card.glide.is_valid():
		card.glide.kill()
	card.remove_child(face)
	layer.add_child(face)
	face.position = middle - native * 0.5
	face.scale = start_scale
	face.rotation = start_turn
	face.modulate.a = 1.0
	face.z_index = 0
	layer.move_child(hint, -1)
	var flight := face.create_tween().set_trans(Tween.TRANS_CUBIC)
	if played:
		var center := Vector2(size.x * 0.5, size.y - 430.0)
		if aim.x >= 0.0:
			center = middle.lerp(aim, 0.55)
			center.y = minf(center.y, size.y - 380.0)
		flight.set_parallel().set_ease(Tween.EASE_OUT)
		flight.tween_property(face, "position", center - native * 0.5, 0.18)
		flight.tween_property(face, "rotation", 0.0, 0.18)
		flight.tween_property(face, "scale", Vector2.ONE * rest_scale * 1.15, 0.18)
		flight.chain().tween_property(face, "modulate", Color(1.35, 1.25, 1.1, 1.0), 0.08)
		flight.chain()
	else:
		flight.set_parallel()
	match goes:
		"exhaust":
			card.shade.set_shader_parameter("dissolve", 0.0)
			flight.tween_property(card.shade, "shader_parameter/dissolve", 1.0, 0.42)
			flight.tween_property(face, "modulate", Color(1, 1, 1, 0), 0.42)
			flight.tween_property(face, "position:y", -40.0, 0.42).as_relative()
		"power":
			flight.tween_property(face, "modulate", Color(1.4, 1.3, 1.0, 0.0), 0.3)
			flight.tween_property(face, "scale", Vector2.ONE * rest_scale * 1.5, 0.3)
		_:
			var to := draw_from if goes == "draw" else discard_to
			var time := 0.26 if played else 0.24
			var wait := 0.0 if played else order * 0.035
			flight.tween_property(face, "position", to - native * 0.5, time).set_ease(Tween.EASE_IN).set_delay(wait)
			flight.tween_property(face, "rotation", 0.7 if to.x > size.x * 0.5 else -0.7, time).set_delay(wait)
			flight.tween_property(face, "scale", Vector2.ONE * 0.1, time).set_ease(Tween.EASE_IN).set_delay(wait)
			flight.tween_property(face, "modulate", Color(1, 1, 1, 0.35 if played else 0.6), time).set_delay(wait)
	flight.chain().tween_callback(face.queue_free)

## The preview the pointer carries. Godot moves this control to the pointer;
## the card inside eases after it and leans the way it moves.
class DragGhost extends Control:
	var card: Control
	var start := Vector2.ZERO
	var still := false
	var uid := -1
	var _placed := false

	func _process(delta: float) -> void:
		if not is_instance_valid(card):
			return
		card.pivot_offset = card.size * 0.5
		var target := global_position - card.size * 0.5
		if not _placed:
			_placed = true
			card.global_position = target if still else start - card.size * 0.5
		if still:
			card.global_position = target
			return
		var before := card.global_position
		card.global_position = before.lerp(target, 1.0 - exp(-delta * 22.0))
		var lean := clampf((card.global_position.x - before.x) * 0.012, -0.28, 0.28)
		card.rotation = lerpf(card.rotation, lean, 1.0 - exp(-delta * 12.0))
