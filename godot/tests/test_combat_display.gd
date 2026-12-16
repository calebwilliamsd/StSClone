extends SceneTree

# Presentation checks: every card's text fits its frame at a readable size, and
# floating captions that start together stay apart.
const Lab = preload("res://scripts/combat_lab.gd")
const CombatCard = preload("res://scripts/combat_card.gd")
const Rules = preload("res://scripts/combat_rules.gd")
const Stage = preload("res://scripts/combat_stage.gd")

var checks := 0
var failures := 0

func _check(label: String, result: bool) -> void:
	checks += 1
	if not result:
		failures += 1
		push_error("FAIL: " + label)

func _initialize() -> void:
	call_deferred("_exercise")

func _exercise() -> void:
	await _verify_cards()
	await _verify_captions()
	print("Combat display checks: %d total, %d failed" % [checks, failures])
	quit(1 if failures > 0 else 0)

func _verify_cards() -> void:
	var rules := Rules.new()
	var crowded: Array[String] = []
	var small := 0
	var total := 0
	var pictured := 0
	for id in rules.definitions:
		for upgraded in [false, true]:
			if upgraded and not rules.definitions[id].has("upgrade"):
				continue
			var card: Dictionary = rules._card_of({"card": id, "upgraded": upgraded})
			var compact: bool = card.effects.any(func(effect): return effect.kind in ["temper", "follow", "omen", "cold", "alight", "dimmed", "fulfilled", "kept", "cracked", "brim", "fester", "peal", "aligned", "annealed", "pattern"])
			var button := CombatCard.new()
			button.configure(card, Lab.effect_text(card.effects, rules.definitions, compact), true, false, true)
			root.add_child(button)
			button.size = button.custom_minimum_size
			await process_frame
			var heading: Label = button.heading
			var name_width: float = heading.label_settings.font.get_string_size(heading.text, HORIZONTAL_ALIGNMENT_LEFT, -1,
				heading.label_settings.font_size).x
			total += 1
			small += int(button.body_font < 15)
			if button.body.position.y + button.body.get_content_height() > CombatCard.NATIVE.y - 12 or name_width > heading.size.x:
				crowded.append("%s (%d px, name %d px)" % [card.name, button.body.get_content_height(), name_width])
			pictured += int(ResourceLoader.exists("res://assets/slice/art/%s.jpg" % id) or ResourceLoader.exists("res://assets/slice/art/%s.png" % id))
			button.free()
	_check("every card's text stays inside its panel: %s" % ", ".join(crowded), total > 400 and crowded.is_empty())
	_check("most cards keep a large text size", small * 5 < total)
	_check("every card has its own picture", pictured == total)

func _verify_captions() -> void:
	var stage := Stage.new()
	root.add_child(stage)
	await process_frame
	var effect := Node3D.new()
	root.add_child(effect)
	var tween := effect.create_tween().set_parallel()
	for _index in range(3):
		stage._float_caption(effect, tween, "+7 BLOCK", Color.WHITE, Vector3(0, 2, 0))
	stage._float_caption(effect, tween, "+7 BLOCK", Color.WHITE, Vector3(4, 2, 0))
	var heights: Array = effect.get_children().map(func(caption): return snappedf(caption.position.y, 0.01))
	_check("captions at one spot stack and a distant one does not move", heights == [2.0, 2.32, 2.64, 2.0])
	effect.free()
	var later := Node3D.new()
	root.add_child(later)
	stage._float_caption(later, later.create_tween().set_parallel(), "+7 BLOCK", Color.WHITE, Vector3(0, 2, 0))
	_check("finished captions free their place", is_equal_approx(later.get_child(0).position.y, 2.0))
	later.free()
	stage.free()
