extends BoardPiece
## The Starreader's Orrery: a painted brass orrery whose three planets are the face-up
## top cards of the draw pile, top card on the left in the ringed cup. Each planet is
## coloured by its card's type (Attack red, Skill teal, Power gold with a ring, others
## grey) and shows its cost. When all three can be played and share a cost they glow
## gold, brighter while an Eclipse is ready. The fight's three Constellations sit in the
## corners as small star figures, lit step by step; spare Eclipses are the dark discs in
## the lower right.
##
## Planets glide along the orbits whenever the face-up cards change: forward as cards are
## drawn, round on a reorder, up and away on an Orrery play, down into the plinth on a
## sink and into the hand on a take. An Eclipse pulls all three into the sun under a dark
## disc with a gold corona; a finished Constellation flares its stars.

const Style = preload("res://scripts/slice/slice_style.gd")

## The art is drawn for this size; everything below is placed in these coordinates.
const DESIGN := Vector2(232, 180)
const SUN := Vector2(116, 65.5)
## Orbit ellipses of the painted tracks (x and y radius), inner to outer.
const TRACKS := [Vector2(51.4, 25.6), Vector2(79.7, 39.8), Vector2(106.3, 53.1)]
## Cups for the face-up cards, top card first: track and angle in degrees (-90 faces the viewer).
const CUPS := [Vector2(2, -154), Vector2(1, -90), Vector2(2, -26)]
## Planets rest a little above the cup they sit in.
const SEAT := Vector2(0, -9)
const PLANET := 36.0
const TOP_SCALE := 1.1
const STAR_GROUPS := [Vector2(30, 17), Vector2(202, 17), Vector2(32, 160)]
const ECLIPSE_SPOT := Vector2(212, 160)
const ECLIPSE_STEP := 23.0
const ECLIPSE_SHOWN := 4

const GOLD := Color("#ffc95a")
const TYPE_TINT := {"attack": Color("#ff7a5a"), "skill": Color("#6ff0dc"), "power": Color("#ffd36a")}
const TYPE_NAMES := {"attack": "Attack", "skill": "Skill", "power": "Power"}
const PLANET_KINDS := ["attack", "skill", "power", "other"]
## Each Constellation keeps its own small figure (three star points around its centre).
const FIGURES := {
	"The Archer": [Vector2(-15, 5), Vector2(-1, -5), Vector2(15, 2)],
	"The Tortoise": [Vector2(-15, -3), Vector2(0, 5), Vector2(15, -3)],
	"The Lantern": [Vector2(-14, 4), Vector2(0, -6), Vector2(14, 4)],
	"The Hound": [Vector2(-16, -1), Vector2(-2, 5), Vector2(14, -5)],
	"The Loom": [Vector2(-15, -5), Vector2(-1, 1), Vector2(15, 5)],
	"The Crown": [Vector2(-14, 2), Vector2(0, -5), Vector2(14, 2)],
}

## uid -> planet record {node, body, aura, cost, kind, name, at: Vector3(track rx, ry, angle), slot}
var _planets := {}
## Planets that left the face-up three in the latest render, waiting for an event to claim them.
var _leaving := {}
## Planets that joined in the latest render, not yet animated in.
var _joining := {}
var _join_delay := 0.0
var _settle_queued := false

var _top_ring: TextureRect
## A warm light behind the sun and orbits while the three costs match.
var _align_glow: TextureRect
var _reach_tag: Label
var _planet_layer: Control
var _groups: Array = []
var _group_names: Array = []
var _eclipse_tokens: Array = []
var _eclipse_layer: Control
var _ready_pulse: Tween
var _matched := false
var _eclipse_ready := false
var _seen := false

func piece_height() -> float:
	return DESIGN.y

func _build() -> void:
	art.texture = texture("orrery_base.png")
	_align_glow = TextureRect.new()
	_align_glow.texture = _radial_texture()
	_align_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_align_glow.size = Vector2(176, 104)
	_align_glow.modulate = Color(GOLD, 0.0)
	add_child(_align_glow)
	move_child(_align_glow, art.get_index())
	_top_ring = token("orrery_top.png", Vector2.ZERO, 50)
	_top_ring.hide()
	_reach_tag = Style.label("", "number", 12, Color("#cfd8ff"), 4)
	_reach_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_reach_tag.size = Vector2(26, 16)
	_reach_tag.hide()
	overlay.add_child(_reach_tag)
	_planet_layer = Control.new()
	_planet_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(_planet_layer)
	_eclipse_layer = Control.new()
	_eclipse_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(_eclipse_layer)
	resized.connect(_relayout)

## Where a design point lands in the piece, which may be wider than the art.
func _at(point: Vector2) -> Vector2:
	return point + (size - DESIGN) * 0.5

func _orbit_point(at: Vector3) -> Vector2:
	var angle := deg_to_rad(at.z)
	return _at(SUN + Vector2(cos(angle) * at.x, -sin(angle) * at.y) + SEAT)

func _cup(slot: int) -> Vector3:
	var cup: Vector2 = CUPS[slot]
	var track: Vector2 = TRACKS[int(cup.x)]
	return Vector3(track.x, track.y, cup.y)

static func planet_kind(card: Dictionary) -> String:
	var kind := str(card.get("type", ""))
	return kind if kind in ["attack", "skill", "power"] else "other"

static func lit_steps(star: Dictionary) -> int:
	return star.pattern.size() if star.get("done", false) else mini(int(star.get("progress", 0)), star.pattern.size())

# --- State -------------------------------------------------------------------------------

func show_state(current: Dictionary) -> void:
	if not current.has("orrery"):
		return
	var orrery: Dictionary = current.orrery
	_show_planets(orrery, int(current.get("energy", 0)))
	_show_stars(orrery.stars)
	_show_eclipses(orrery)
	_show_alignment(bool(orrery.matched), bool(orrery.eclipse_ready))
	_seen = true

func _show_planets(orrery: Dictionary, energy: int) -> void:
	var cards: Array = orrery.cards
	var fresh := not _seen or _planets.is_empty()
	var uids := cards.map(func(card): return int(card.uid))
	for uid in _planets.keys():
		if not uids.has(uid):
			_leaving[uid] = _planets[uid]
			_planets.erase(uid)
			_joining.erase(uid)
	for slot in range(cards.size()):
		var card: Dictionary = cards[slot]
		var uid := int(card.uid)
		var record: Dictionary = _planets.get(uid, {})
		if record.is_empty() or record.kind != planet_kind(card):
			if not record.is_empty():
				record.node.queue_free()
			record = _make_planet(card)
			_planets[uid] = record
			record.at = _cup(slot)
			record.slot = slot
			_place(record)
			if not fresh:
				record.node.modulate.a = 0.0
				_joining[uid] = record
		elif int(record.slot) != slot:
			record.slot = slot
			_glide(record, _cup(slot))
		record.name = str(card.name)
		record.cost.text = str(int(card.cost)) if planet_kind(card) != "other" else ""
		var extra := int(card.get("extra", 0))
		record.node.tooltip_text = "%s · %s · costs %d%s" % [card.name, TYPE_NAMES.get(card.type, str(card.type).capitalize()), int(card.cost),
			("\nTop of the Orrery: play it for %d Energy" % (int(card.cost) + extra)) if slot == 0 else ""]
	var top: Dictionary = cards[0] if not cards.is_empty() else {}
	_top_ring.visible = not top.is_empty()
	_top_ring.position = _orbit_point(_cup(0)) - _top_ring.size * 0.5
	var ready: bool = not top.is_empty() and top.reachable and int(top.cost) + int(top.extra) <= energy
	_top_ring.modulate = Color(1, 1, 1, 1.0 if ready else 0.4)
	_reach_tag.visible = not top.is_empty() and int(top.extra) > 0 and planet_kind(top) != "other"
	_reach_tag.text = "+%d" % int(top.get("extra", 0))
	_reach_tag.position = _orbit_point(_cup(0)) + Vector2(10, -32)
	if not _leaving.is_empty() or not _joining.is_empty():
		_queue_settle()

func _make_planet(card: Dictionary) -> Dictionary:
	var kind := planet_kind(card)
	var node := Control.new()
	node.size = Vector2(PLANET, PLANET)
	node.pivot_offset = node.size * 0.5
	node.mouse_filter = Control.MOUSE_FILTER_PASS
	var aura := TextureRect.new()
	aura.texture = _radial_texture()
	aura.mouse_filter = Control.MOUSE_FILTER_IGNORE
	aura.size = Vector2(PLANET, PLANET) * 1.9
	aura.position = (node.size - aura.size) * 0.5
	aura.pivot_offset = aura.size * 0.5
	aura.modulate = Color(GOLD, 0.0)
	node.add_child(aura)
	var body := TextureRect.new()
	body.texture = texture("orrery_planet_%s.png" % kind)
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	body.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	body.size = node.size
	body.pivot_offset = node.size * 0.5
	node.add_child(body)
	var cost := Style.label("", "number", 16, Color("#fff6e0"), 5)
	cost.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cost.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	cost.size = node.size
	cost.position = Vector2(0, 1)
	node.add_child(cost)
	_planet_layer.add_child(node)
	return {"node": node, "body": body, "aura": aura, "cost": cost, "kind": kind, "name": str(card.name), "slot": 0, "at": Vector3.ZERO, "tween": null}

func _place(record: Dictionary) -> void:
	var node: Control = record.node
	node.position = _orbit_point(record.at) - node.size * 0.5
	var top := TOP_SCALE if int(record.slot) == 0 else 1.0
	node.scale = Vector2(top, top)

func _relayout() -> void:
	for record in _planets.values():
		_place(record)
	if _top_ring != null:
		_top_ring.position = _orbit_point(_cup(0)) - _top_ring.size * 0.5
		_reach_tag.position = _orbit_point(_cup(0)) + Vector2(10, -32)
		_align_glow.position = _at(SUN + Vector2(0, 22)) - _align_glow.size * 0.5
	for index in range(_groups.size()):
		_groups[index].position = _at(STAR_GROUPS[index]) - _groups[index].size * 0.5
	_layout_eclipses()

## Moves a planet along the orbits to a new cup, sweeping its angle and track together.
func _glide(record: Dictionary, goal: Vector3, time := 0.5, delay := 0.0) -> void:
	if record.tween != null and record.tween.is_valid():
		record.tween.kill()
	var node: Control = record.node
	var top := TOP_SCALE if int(record.slot) == 0 else 1.0
	if still:
		record.at = goal
		_place(record)
		return
	var start: Vector3 = record.at
	var tween := node.create_tween()
	record.tween = tween
	tween.tween_interval(delay)
	tween.tween_method(func(t: float):
		record.at = start.lerp(goal, t)
		node.position = _orbit_point(record.at) - node.size * 0.5, 0.0, 1.0, time).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.parallel().tween_property(node, "scale", Vector2(top, top), time)

func _queue_settle() -> void:
	if _settle_queued:
		return
	_settle_queued = true
	_settle.call_deferred()

## After play_events has had its chance to claim them, planets that left fall towards the
## hand (a draw) and new planets rise from behind the sun into their cups.
func _settle() -> void:
	_settle_queued = false
	for record in _leaving.values():
		_leave(record, "draw")
	_leaving.clear()
	for record in _joining.values():
		_join(record, str(record.get("from", "")), _join_delay)
	_joining.clear()
	_join_delay = 0.0

func _join(record: Dictionary, from: String, delay: float) -> void:
	var node: Control = record.node
	var goal: Vector3 = record.at
	var top := TOP_SCALE if int(record.slot) == 0 else 1.0
	if still:
		_place(record)
		var calm := node.create_tween()
		calm.tween_interval(delay)
		calm.tween_property(node, "modulate:a", 1.0, 0.25)
		return
	# New planets come round from behind the sun; ones sent back to the top drop from above.
	record.at = Vector3(goal.x * 0.35, goal.y * 0.35, 90.0) if from != "above" else goal
	_place(record)
	if from == "above":
		node.position.y -= 70.0
	node.scale = Vector2(0.45, 0.45)
	var tween := node.create_tween()
	record.tween = tween
	tween.tween_interval(delay)
	tween.tween_property(node, "modulate:a", 1.0, 0.2)
	if from == "above":
		tween.parallel().tween_property(node, "position:y", node.position.y + 70.0, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	else:
		var start: Vector3 = record.at
		tween.parallel().tween_method(func(t: float):
			record.at = start.lerp(goal, t)
			node.position = _orbit_point(record.at) - node.size * 0.5, 0.0, 1.0, 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(node, "scale", Vector2(top, top), 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if from == "above":
		tween.tween_callback(func(): burst(GOLD, node.position + node.size * 0.5, 10, 70.0, 0.0, 180.0, Vector2.UP, 0.5))

## Sends a planet that left the face-up three on its way, then frees it.
## how: "draw" (towards the hand), "play" (up and away), "take" (into the hand),
## "sink" (down into the plinth), "behind" (back round behind the sun), "eclipse" (into the sun).
func _leave(record: Dictionary, how: String, delay := 0.0) -> void:
	var node: Control = record.node
	if record.tween != null and record.tween.is_valid():
		record.tween.kill()
	var tween := node.create_tween()
	tween.tween_interval(delay)
	if still:
		tween.tween_property(node, "modulate:a", 0.0, 0.25)
		tween.tween_callback(node.queue_free)
		return
	var centre := node.position
	match how:
		"play":
			tween.tween_property(node, "scale", node.scale * 1.35, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tween.tween_property(node, "position", centre + Vector2(18, -90), 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tween.parallel().tween_property(node, "scale", Vector2(0.5, 0.5), 0.4)
			tween.parallel().tween_property(node, "modulate:a", 0.0, 0.35).set_delay(0.08)
		"take":
			tween.tween_property(node, "position", centre + Vector2(6, 110), 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
			tween.parallel().tween_property(node, "modulate:a", 0.0, 0.3).set_delay(0.15)
		"sink":
			var floor := _at(Vector2(SUN.x, 132)) - node.size * 0.5
			tween.tween_property(node, "position", floor, 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
			tween.parallel().tween_property(node, "scale", Vector2(0.3, 0.3), 0.5)
			tween.parallel().tween_property(node, "modulate", Color(0.4, 0.4, 0.7, 0.0), 0.5)
		"behind":
			var start: Vector3 = record.at
			var back := Vector3(start.x * 0.35, start.y * 0.35, 90.0)
			tween.tween_method(func(t: float):
				node.position = _orbit_point(start.lerp(back, t)) - node.size * 0.5, 0.0, 1.0, 0.45).set_trans(Tween.TRANS_SINE)
			tween.parallel().tween_property(node, "scale", Vector2(0.45, 0.45), 0.45)
			tween.parallel().tween_property(node, "modulate:a", 0.0, 0.4)
		"eclipse":
			var heart := _at(SUN) - node.size * 0.5
			tween.tween_property(node, "position", heart, 0.38).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tween.parallel().tween_property(node, "scale", Vector2(0.25, 0.25), 0.38)
			tween.parallel().tween_property(node, "modulate:a", 0.0, 0.2).set_delay(0.2)
		_:
			tween.tween_property(node, "position", centre + Vector2(0, 46), 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tween.parallel().tween_property(node, "modulate:a", 0.0, 0.3)
	tween.tween_callback(node.queue_free)

func _claim_leaving(card_name: String) -> Dictionary:
	for uid in _leaving:
		if _leaving[uid].name == card_name:
			var record: Dictionary = _leaving[uid]
			_leaving.erase(uid)
			return record
	return {}

func _claim_joining(card_name: String) -> Dictionary:
	for uid in _joining:
		if _joining[uid].name == card_name:
			return _joining[uid]
	return {}

# --- Constellations ----------------------------------------------------------------------

func _show_stars(stars: Array) -> void:
	var names := stars.map(func(star): return str(star.name))
	if names != _group_names:
		for group in _groups:
			group.queue_free()
		_groups.clear()
		_group_names = names
		for index in range(mini(stars.size(), STAR_GROUPS.size())):
			_groups.append(_make_group(stars[index], index))
	for index in range(_groups.size()):
		var star: Dictionary = stars[index]
		var group: Control = _groups[index]
		var lit := lit_steps(star)
		var before: int = group.get_meta("lit", -1)
		var done := bool(star.get("done", false))
		var points: Array = group.get_meta("points")
		for step in range(points.size()):
			var parts: Dictionary = points[step]
			var on := step < lit
			parts.lit.visible = on
			parts.dim.visible = not on
			if on and before >= 0 and step >= before and not done and not still:
				_pop(parts.lit, 1.7, 0.35, (step - before) * 0.07)
		var line: Line2D = group.get_meta("line")
		line.default_color = Color(GOLD, 0.85) if done else Color(0.75, 0.8, 1.0, 0.28 + 0.12 * lit)
		line.width = 1.6 if done else 1.1
		var glow_rect: TextureRect = group.get_meta("glow")
		glow_rect.modulate = Color(GOLD, 0.38 if done else 0.0)
		group.set_meta("lit", lit)
		var steps: Array = star.pattern.map(func(kind): return TYPE_NAMES.get(kind, str(kind).capitalize()))
		group.tooltip_text = "%s%s\n%s\n%s" % [star.name, "  (finished)" if done else "  (%d/%d this turn)" % [lit, star.pattern.size()],
			" › ".join(steps), star.text]

func _make_group(star: Dictionary, index: int) -> Control:
	var group := Control.new()
	group.size = Vector2(44, 22)
	group.mouse_filter = Control.MOUSE_FILTER_PASS
	group.position = _at(STAR_GROUPS[index])
	overlay.add_child(group)
	var figure: Array = FIGURES.get(str(star.name), FIGURES["The Archer"])
	var glow_rect := TextureRect.new()
	glow_rect.texture = _radial_texture()
	glow_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glow_rect.size = Vector2(70, 46)
	glow_rect.position = -glow_rect.size * 0.5
	glow_rect.modulate = Color(GOLD, 0.0)
	group.add_child(glow_rect)
	var line := Line2D.new()
	line.points = PackedVector2Array(figure.map(func(point): return point * 1.1))
	line.width = 1.1
	line.antialiased = true
	group.add_child(line)
	var points := []
	for step in range(figure.size()):
		var kind := str(star.pattern[step]) if step < star.pattern.size() else ""
		var dim := _star_rect("orrery_star_dim.png", figure[step] * 1.1, 15.0)
		dim.modulate = Color(TYPE_TINT.get(kind, Color.WHITE), 0.95)
		group.add_child(dim)
		var lit := _star_rect("orrery_star_lit.png", figure[step] * 1.1, 19.0)
		lit.hide()
		group.add_child(lit)
		points.append({"dim": dim, "lit": lit})
	group.set_meta("points", points)
	group.set_meta("line", line)
	group.set_meta("glow", glow_rect)
	group.set_meta("lit", -1)
	group.set_meta("name", str(star.name))
	# The group's own box is only for its tooltip; centre it on the figure.
	group.pivot_offset = Vector2.ZERO
	for child in group.get_children():
		if child is Control:
			child.position += group.size * 0.5
	line.position = group.size * 0.5
	group.position -= group.size * 0.5
	return group

func _star_rect(file: String, point: Vector2, side: float) -> TextureRect:
	var rect := TextureRect.new()
	rect.texture = texture(file)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rect.size = Vector2(side, side)
	rect.position = point - rect.size * 0.5
	rect.pivot_offset = rect.size * 0.5
	return rect

func _pop(node: Control, amount: float, time: float, delay := 0.0) -> void:
	var tween := node.create_tween()
	tween.tween_interval(delay)
	tween.tween_property(node, "scale", Vector2(amount, amount), time * 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(node, "scale", Vector2.ONE, time * 0.7).set_trans(Tween.TRANS_SINE)

func _group_centre(group: Control) -> Vector2:
	return group.position + group.size * 0.5

# --- Eclipses and alignment --------------------------------------------------------------

func _show_eclipses(orrery: Dictionary) -> void:
	var left := maxi(0, int(orrery.eclipses))
	var shown := mini(left + int(orrery.eclipsed), ECLIPSE_SHOWN)
	left = mini(left, shown)
	while _eclipse_tokens.size() < shown:
		var rect := _star_rect("orrery_eclipse.png", Vector2.ZERO, 24.0)
		_eclipse_layer.add_child(rect)
		_eclipse_tokens.append(rect)
		if _seen and not still:
			rect.scale = Vector2(0.2, 0.2)
			var grow := rect.create_tween()
			grow.tween_property(rect, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	while _eclipse_tokens.size() > shown:
		_eclipse_tokens.pop_back().queue_free()
	for index in range(_eclipse_tokens.size()):
		# Spare Eclipses are bright; spent ones stay as faint discs so the count reads.
		_eclipse_tokens[index].modulate = Color(1, 1, 1, 1.0) if index < left else Color(0.55, 0.5, 0.7, 0.35)
		_eclipse_tokens[index].tooltip_text = "Eclipse: when all three Orrery cards share a cost, play them all free.\n%d left this fight" % left
		_eclipse_tokens[index].mouse_filter = Control.MOUSE_FILTER_PASS
	_layout_eclipses()

func _layout_eclipses() -> void:
	for index in range(_eclipse_tokens.size()):
		var rect: TextureRect = _eclipse_tokens[index]
		rect.position = _at(ECLIPSE_SPOT - Vector2(ECLIPSE_STEP * index, 0)) - rect.size * 0.5

func _show_alignment(matched: bool, eclipse_ready: bool) -> void:
	var changed := matched != _matched or eclipse_ready != _eclipse_ready
	_matched = matched
	_eclipse_ready = eclipse_ready
	for record in _planets.values():
		record.aura.modulate = Color(GOLD, (0.75 if eclipse_ready else 0.5) if matched else 0.0)
	if changed or not _seen:
		if _ready_pulse != null and _ready_pulse.is_valid():
			_ready_pulse.kill()
		_align_glow.position = _at(SUN + Vector2(0, 22)) - _align_glow.size * 0.5
		_align_glow.modulate = Color(GOLD, 0.34 if eclipse_ready else (0.2 if matched else 0.0))
		if eclipse_ready and not still and is_inside_tree():
			# A slow breath on the gold while an Eclipse waits.
			_ready_pulse = create_tween().set_loops()
			_ready_pulse.tween_property(_align_glow, "modulate:a", 0.46, 1.1).set_trans(Tween.TRANS_SINE)
			_ready_pulse.tween_property(_align_glow, "modulate:a", 0.26, 1.1).set_trans(Tween.TRANS_SINE)
		if matched and _seen and changed and not still:
			for record in _planets.values():
				_pop(record.aura, 1.4, 0.5)

# --- Events ------------------------------------------------------------------------------

func play_event(event: Dictionary, _current: Dictionary, index: int) -> bool:
	var delay := index * 0.12
	match str(event.get("kind", "")):
		"orrery_reorder":
			ring(Color(GOLD, 0.7), _at(SUN), 60.0, 0.5, delay, 2.0)
			ring(Color(GOLD, 0.45), _at(SUN), 95.0, 0.6, delay + 0.1, 1.5)
			flash(Color(0.25, 0.2, 0.05), 0.4, delay)
			return true
		"orrery_play":
			var record := _claim_leaving(str(event.get("card", "")))
			var from := _orbit_point(_cup(0))
			if not record.is_empty():
				from = record.node.position + record.node.size * 0.5
				_leave(record, "play", delay)
			burst(GOLD, from, 18, 130.0, delay, 50.0, Vector2.UP, 0.6)
			ring(GOLD, from, 30.0, 0.4, delay, 2.0)
			return true
		"orrery_take":
			var record := _claim_leaving(str(event.get("card", "")))
			if not record.is_empty():
				_leave(record, "take", delay)
				burst(Color("#6ff0dc"), record.node.position + record.node.size * 0.5, 10, 60.0, delay, 60.0, Vector2.DOWN, 0.5)
			return true
		"orrery_sink":
			var record := _claim_leaving(str(event.get("card", "")))
			if not record.is_empty():
				_leave(record, "sink", delay)
			ring(Color("#8a7ab0"), _at(Vector2(SUN.x, 132)), 40.0, 0.5, delay + 0.3, 2.0)
			return true
		"orrery_seek", "orrery_return":
			var record := _claim_joining(str(event.get("card", "")))
			if not record.is_empty():
				record["from"] = "above"
			# The card pushed out of the three goes back round behind the sun, deeper in the pile.
			for uid in _leaving.keys():
				_leave(_leaving[uid], "behind", delay)
			_leaving.clear()
			glow(Color("#b8a0ff"), 0.7, delay, 0.5)
			return true
		"orrery_eclipse":
			_eclipse(delay)
			return true
		"orrery_star":
			_constellation(str(event.get("name", "")), delay)
			return true
		"orrery_align":
			glow(GOLD, 0.8, delay, 0.7)
			ring(GOLD, _at(SUN), 100.0, 0.7, delay, 3.0)
			return true
		"orrery_mod":
			glow(Color("#b8a0ff"), 0.7, delay, 0.5)
			pulse(1.04, 0.35, delay)
			return true
	return false

func _eclipse(delay: float) -> void:
	var heart := _at(SUN)
	var order := 0
	for uid in _leaving.keys():
		_leave(_leaving[uid], "eclipse", delay + order * 0.06)
		order += 1
	_leaving.clear()
	# The next three planets wait until the eclipse has passed.
	_join_delay = delay + 1.25
	var disc := _star_rect("orrery_eclipse.png", Vector2.ZERO, 132.0)
	disc.position = heart - disc.size * 0.5
	disc.modulate.a = 0.0
	fx.add_child(disc)
	var tween := disc.create_tween()
	tween.tween_interval(delay + 0.25)
	if still:
		tween.tween_property(disc, "modulate:a", 1.0, 0.3)
		tween.tween_interval(0.5)
		tween.tween_property(disc, "modulate:a", 0.0, 0.5)
	else:
		disc.scale = Vector2(0.3, 0.3)
		tween.tween_property(disc, "modulate:a", 1.0, 0.25)
		tween.parallel().tween_property(disc, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tween.parallel().tween_property(disc, "rotation", 0.5, 1.3)
		tween.tween_interval(0.45)
		tween.tween_property(disc, "modulate:a", 0.0, 0.55)
		tween.parallel().tween_property(disc, "scale", Vector2(1.25, 1.25), 0.55)
	tween.tween_callback(disc.queue_free)
	glow(GOLD, 1.4, delay + 0.25, 0.55)
	ring(GOLD, heart, 120.0, 0.8, delay + 0.4, 4.0)
	ring(Color("#ffe6a8"), heart, 80.0, 0.6, delay + 0.55, 2.0)
	burst(GOLD, heart, 36, 170.0, delay + 0.45, 180.0, Vector2.UP, 0.9)
	shake(3.0, 0.35, delay + 0.3)
	# The token of the Eclipse just spent (the first faint one) gives a last throb.
	for rect in _eclipse_tokens:
		if rect.modulate.a > 0.9:
			continue
		var spent: Tween = rect.create_tween()
		spent.tween_interval(delay)
		spent.tween_property(rect, "scale", Vector2(1.5, 1.5), 0.15)
		spent.tween_property(rect, "scale", Vector2.ONE, 0.3)
		break

func _constellation(star_name: String, delay: float) -> void:
	for group in _groups:
		if group.get_meta("name") != star_name:
			continue
		var centre := _group_centre(group)
		var points: Array = group.get_meta("points")
		for step in range(points.size()):
			var lit: TextureRect = points[step].lit
			lit.show()
			if not still:
				_pop(lit, 2.0, 0.5, delay + step * 0.09)
		var line: Line2D = group.get_meta("line")
		var shine := line.create_tween()
		shine.tween_interval(delay)
		shine.tween_property(line, "width", 3.2, 0.15)
		shine.tween_property(line, "width", 1.6, 0.5)
		ring(GOLD, centre, 42.0, 0.6, delay + 0.2, 2.5)
		burst(GOLD, centre, 16, 90.0, delay + 0.2, 180.0, Vector2.UP, 0.6)
		glow(GOLD, 0.7, delay, 0.45)
		return
