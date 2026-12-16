extends SceneTree

# Checks the status badges under each fighter: every status, trait and enemy
# ability has its own icon, and hovering a badge gives a tooltip for that one.

const StatusGlyphs = preload("res://scripts/ui/glyphs_status.gd")
const MechanicGlyphs = preload("res://scripts/ui/glyphs_mechanic.gd")
const Badges = preload("res://scripts/ui/status_badges.gd")
const FighterPlate = preload("res://scripts/ui/fighter_plate.gd")
const Traits = preload("res://scripts/enemy_traits.gd")

const STATUSES := ["strength", "dexterity", "vulnerable", "weak", "poison", "scorch"]
const ABILITIES := ["mantle", "vigil", "molten", "moorings", "censer", "reflux", "accrete", "clock",
	"stoke", "grief", "burst", "shell", "glaze"]

var failures := 0
var passes := 0

func _check(ok: bool, label: String) -> void:
	if ok:
		passes += 1
	else:
		failures += 1
		push_error("FAIL: " + label)
		print("FAIL: " + label)

class Canvas extends Control:
	var drawn := {}
	func _draw() -> void:
		for key in STATUSES + Traits.NAMES.keys():
			drawn[key] = StatusGlyphs.draw(self, key, Vector2(20, 20), 30)
		for key in ABILITIES:
			drawn["ability " + key] = MechanicGlyphs.draw(self, key, Vector2(20, 20), 30)
		drawn["unknown"] = StatusGlyphs.draw(self, "nothing", Vector2.ZERO, 30) or MechanicGlyphs.draw(self, "nothing", Vector2.ZERO, 30)

func _initialize() -> void:
	var canvas := Canvas.new()
	canvas.size = Vector2(40, 40)
	root.add_child(canvas)
	canvas.queue_redraw()
	await process_frame
	await process_frame
	for key in STATUSES + Traits.NAMES.keys():
		_check(canvas.drawn.get(key, false), "%s has a status or trait icon" % key)
	for key in ABILITIES:
		_check(canvas.drawn.get("ability " + key, false), "%s has an ability icon" % key)
	_check(canvas.drawn.has("unknown") and not canvas.drawn.unknown, "unknown keys draw nothing")
	_check(Badges.tone_for("strength", 2) == "buff" and Badges.tone_for("strength", -1) == "debuff"
		and Badges.tone_for("poison", 3) == "debuff", "help and harm get their own rim")
	var plate := FighterPlate.new()
	plate.title = "Gutter Chime"
	plate.hp = 20
	plate.max_hp = 30
	plate.tooltip_text = "Gutter Chime"
	plate.tip_heading = "Gutter Chime"
	plate.badges = [{"key": "poison", "tone": "debuff", "name": "Poison", "amount": "5", "text": "Loses 5 HP."},
		{"key": "barbs", "tone": "trait", "name": "Barbs", "amount": "1", "text": "Each hit deals 1 to you."}]
	root.add_child(plate)
	plate.place(Vector2(200, 300), Vector2(200, 100), 236, 0)
	plate.queue_redraw()
	await process_frame
	await process_frame
	_check(plate.badge_spots.size() == 2, "each badge has a spot under the bar")
	var spot := plate.badge_spots[1].get_center()
	var tip := plate._get_tooltip(spot)
	_check(tip.begins_with("Barbs 1") and tip.contains("Each hit deals 1 to you."), "a badge's tooltip explains that badge")
	var single: Control = plate._make_custom_tooltip(tip)
	var whole: Control = plate._make_custom_tooltip(plate._get_tooltip(Vector2(plate.size.x * 0.5, 4)))
	_check(single != null and whole != null and whole.get_child_count() > single.get_child_count(),
		"the plate's own tooltip lists every badge, a badge's lists one")
	single.free()
	whole.free()
	print("%d checks passed, %d failed" % [passes, failures])
	quit(1 if failures > 0 else 0)
