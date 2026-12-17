extends VBoxContainer
## Explains the room under the pointer, or shows what each map symbol means.

const RouteNode = preload("res://scripts/route_node.gd")
const RouteMap = preload("res://scripts/route_map.gd")
const KINDS := ["fight", "elite", "rest", "shop", "event", "treasure"]
const NAMES := {
	"fight": "Fight", "elite": "Elite", "rest": "Rest", "shop": "Merchant", "event": "Event",
	"treasure": "Treasure", "boss": "Boss"
}
const NOTES := {
	"fight": "A fight. Win gold and a choice of cards.",
	"elite": "A harder fight. Win more gold, better cards and a relic of your choice.",
	"rest": "Recover HP or upgrade a card.",
	"shop": "Spend gold on cards, potions and relics, or remove a card.",
	"event": "A choice with a price and a reward.",
	"treasure": "A sealed strongbox with relics to choose from. No fight.",
	"boss": "The fight that ends this act."
}

class Symbol extends Control:
	var kind := "fight"
	func _draw() -> void:
		var tint: Color = RouteMap.KIND_COLORS[kind]
		var at := size * 0.5
		var r := minf(at.x, at.y) - 1.0
		draw_circle(at, r, tint.darkened(0.42), true, -1.0, true)
		draw_arc(at, r, 0, TAU, 40, tint.lightened(0.1), 1.5, true)
		RouteNode.draw_symbol(self, kind, at, r * 0.58, Color("#fff3da"), tint.darkened(0.6))

## Leaves out the line about keys when the panel is short of space.
var brief := false
var legend: GridContainer
var card: VBoxContainer
var emblem: Symbol
var heading: Label
var status: Label
var note: Label
var leads: Label
var keys: Label

func _ready() -> void:
	add_theme_constant_override("separation", 8)
	custom_minimum_size.y = 178
	var rule := HSeparator.new()
	rule.add_theme_constant_override("separation", 18)
	add_child(rule)
	legend = GridContainer.new()
	legend.columns = 2
	legend.add_theme_constant_override("h_separation", 34)
	legend.add_theme_constant_override("v_separation", 8)
	for kind in KINDS:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		row.add_child(_symbol(kind, 34))
		row.add_child(_text(NAMES[kind], 16, Color("#e5decb")))
		legend.add_child(row)
	add_child(legend)
	card = VBoxContainer.new()
	card.add_theme_constant_override("separation", 6)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	emblem = _symbol("fight", 48)
	top.add_child(emblem)
	var names := VBoxContainer.new()
	names.add_theme_constant_override("separation", 0)
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading = _text("", 20, Color("#edcf9b"))
	status = _text("", 14, Color("#bfb6c4"))
	names.add_child(heading)
	names.add_child(status)
	top.add_child(names)
	card.add_child(top)
	note = _text("", 16, Color("#e5decb"))
	leads = _text("", 15, Color("#bfb6c4"))
	for line in [note, leads]:
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.custom_minimum_size.x = 200
		card.add_child(line)
	add_child(card)
	keys = _text("Arrow keys and Enter also choose a room.", 14, Color("#9a92a4"))
	add_child(keys)
	card.hide()

func _symbol(kind: String, side: float) -> Symbol:
	var symbol := Symbol.new()
	symbol.kind = kind
	symbol.custom_minimum_size = Vector2(side, side)
	symbol.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return symbol

func _text(value: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label

## Shows one room, or the legend when `room` is empty.
func describe(room: Dictionary, rooms: Dictionary, boss_name: String, tile: Control) -> void:
	legend.visible = room.is_empty()
	keys.visible = room.is_empty() and not brief
	card.visible = not room.is_empty()
	if room.is_empty():
		return
	emblem.kind = room.kind
	emblem.queue_redraw()
	heading.text = boss_name if room.kind == "boss" else NAMES[room.kind]
	var place := "Floor %d" % (int(str(room.id).get_slice("-", 0).trim_prefix("f")) + 1)
	if tile.current:
		place += " · You are here"
	elif tile.visited:
		place += " · Cleared"
	elif tile.available:
		place += " · Open now"
	elif tile.reachable:
		place += " · Further along your way"
	else:
		place += " · No longer on your way"
	status.text = place
	note.text = NOTES[room.kind]
	var onward: Array[String] = []
	for id in room.next:
		if rooms.has(id):
			var next_name: String = boss_name if rooms[id].kind == "boss" else NAMES[rooms[id].kind]
			if next_name not in onward:
				onward.append(next_name)
	leads.text = "" if onward.is_empty() else "Leads to: " + " or ".join(onward)
	leads.visible = not onward.is_empty()
