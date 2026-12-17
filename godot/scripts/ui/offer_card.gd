extends "res://scripts/combat_card.gd"
## A card offered outside a fight: a reward, a ware or a card to upgrade.
## It can rise a little under the pointer, and it can carry a second face that
## shows the card after an upgrade. That face fades in over the current one on
## hover or focus, with every word and number the upgrade changes in green.

signal preview_changed(showing: bool)

const FADE_TIME := 0.16
const CHANGED := "#8ff08a"

## How far the face rises while the pointer rests on it, at native size.
var lift := 0.0
## Keeps the upgraded face in view, for a fixed before-and-after display.
var always_upgraded := false
var upgraded_card: Dictionary = {}
var upgraded_lines := ""
var base_face: Control
var upgrade_face: Control
var upgrade_heading: Label
var upgrade_cost: Label
var upgrade_body: RichTextLabel
var shades: Array[ShaderMaterial] = []
var showing_upgrade := false
var fade: Tween

## Call before the card enters the tree.
func preview_upgrade(definition: Dictionary, effect_text: String) -> void:
	upgraded_card = definition
	upgraded_lines = effect_text

func _ready() -> void:
	super._ready()
	base_face = face
	shades = [shade]
	if not upgraded_card.is_empty():
		_build_upgrade_face()
	_sync_face()

func _build_upgrade_face() -> void:
	var kept := {"card": card, "lines": effect_lines, "face": face, "shade": shade, "plate": plate,
		"heading": heading, "cost": cost_label, "type": type_label, "body": body, "font": body_font}
	var before_wording := _wording(card, effect_lines)
	card = upgraded_card
	effect_lines = upgraded_lines
	_build_face(keyword_tags(card))
	upgrade_face = face
	upgrade_heading = heading
	upgrade_cost = cost_label
	upgrade_body = body
	shades.append(shade)
	upgrade_body.text = "[center]" + marked_changes(before_wording, _wording(card, effect_lines)) + "[/center]"
	if int(kept.card.get("cost", 0)) != int(card.get("cost", 0)) and not card.get("unplayable", false):
		upgrade_cost.label_settings = upgrade_cost.label_settings.duplicate()
		upgrade_cost.label_settings.font_color = Style.UP
		var was := _line("was %s" % str(kept.card.cost), "number", 13, Style.UP, 4, Rect2(-6, 42, 60, 18))
		was.name = "CostWas"
	upgrade_face.modulate.a = 1.0 if always_upgraded else 0.0
	card = kept.card
	effect_lines = kept.lines
	face = kept.face
	shade = kept.shade
	plate = kept.plate
	heading = kept.heading
	cost_label = kept.cost
	type_label = kept.type
	body = kept.body
	body_font = kept.font

static func _wording(definition: Dictionary, lines: String) -> String:
	var tags := keyword_tags(definition)
	return lines + ("\n" + " · ".join(tags) if not tags.is_empty() else "")

## The upgraded wording as card text, with the words and numbers that differ
## from the current wording in green. Unchanged words keep their keyword gold.
static func marked_changes(before: String, after: String) -> String:
	var old_words := _tokens(before)
	var new_words := _tokens(after)
	var kept := _common(old_words, new_words)
	var marked := ""
	var run := ""
	var run_changed := false
	for index in new_words.size():
		var word: String = new_words[index]
		var changed: bool = not kept[index] and not word.strip_edges().is_empty()
		if word.strip_edges().is_empty():
			changed = run_changed
		if changed != run_changed and not run.is_empty():
			marked += _paint_run(run, run_changed)
			run = ""
		run_changed = changed
		run += word
	return marked + _paint_run(run, run_changed)

static func _paint_run(words: String, changed: bool) -> String:
	if not changed:
		return color_keywords(words)
	return "[color=%s]%s[/color]" % [CHANGED, words.replace("[", "[lb]")]

static func _tokens(wording: String) -> Array[String]:
	var found: Array[String] = []
	var pattern := RegEx.create_from_string("\\s+|[^\\s]+")
	for hit in pattern.search_all(wording):
		found.append(hit.get_string())
	return found

## For each word of `after`, whether it is part of the longest run of words the
## two texts share in order.
static func _common(before: Array[String], after: Array[String]) -> Array[bool]:
	var rows := before.size() + 1
	var cols := after.size() + 1
	var table := PackedInt32Array()
	table.resize(rows * cols)
	for i in range(before.size() - 1, -1, -1):
		for j in range(after.size() - 1, -1, -1):
			table[i * cols + j] = table[(i + 1) * cols + j + 1] + 1 if before[i] == after[j] \
				else maxi(table[(i + 1) * cols + j], table[i * cols + j + 1])
	var shared: Array[bool] = []
	shared.resize(after.size())
	shared.fill(false)
	var i := 0
	var j := 0
	while i < before.size() and j < after.size():
		if before[i] == after[j]:
			shared[j] = true
			i += 1
			j += 1
		elif table[(i + 1) * cols + j] >= table[i * cols + j + 1]:
			i += 1
		else:
			j += 1
	return shared

func _sync_face() -> void:
	if base_face == null:
		return
	var raised := is_raised()
	var grows := raised and not disabled
	for material in shades:
		material.set_shader_parameter("playable", 1.0 if glows and not disabled else 0.0)
		material.set_shader_parameter("highlight", 1.0 if highlighted or grows else 0.0)
	var upgraded := upgrade_face != null and (always_upgraded or raised)
	if upgraded != showing_upgrade:
		showing_upgrade = upgraded
		preview_changed.emit(upgraded)
	if fade != null and fade.is_valid():
		fade.kill()
	if upgrade_face != null:
		if reduce_motion:
			upgrade_face.modulate.a = 1.0 if upgraded else 0.0
		else:
			fade = create_tween()
			fade.tween_property(upgrade_face, "modulate:a", 1.0 if upgraded else 0.0, FADE_TIME).set_trans(Tween.TRANS_SINE)
	if not moves_itself:
		return
	if glide != null and glide.is_valid():
		glide.kill()
	z_index = 1 if raised else 0
	var size_now := Vector2.ONE * card_scale * (1.05 if grows else 1.0)
	var place := NATIVE * (card_scale - 1.0) * 0.5 - Vector2(0, lift * card_scale if grows else 0.0)
	var faces: Array[Control] = [base_face]
	if upgrade_face != null:
		faces.append(upgrade_face)
	if reduce_motion:
		for each in faces:
			each.scale = size_now
			each.position = place
		return
	glide = create_tween().set_parallel()
	for each in faces:
		glide.tween_property(each, "scale", size_now, 0.12).set_trans(Tween.TRANS_QUAD)
		glide.tween_property(each, "position", place, 0.12).set_trans(Tween.TRANS_QUAD)
