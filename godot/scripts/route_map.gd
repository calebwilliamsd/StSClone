extends Control
## Draws the act map: a lit backdrop for the region, winding paths and one
## RouteNode button per room. It only reads the run, and never changes it.

signal room_hovered(room_id: String)

const RouteNode = preload("res://scripts/route_node.gd")
const KIND_COLORS := {
	"fight": Color("#b8584a"), "elite": Color("#d9803c"), "rest": Color("#4fa08a"), "shop": Color("#c9a24c"),
	"event": Color("#9272b8"), "treasure": Color("#d8b650"), "boss": Color("#c8433f")
}
# Sky, ground and accent light for each act.
const REGIONS := [
	[Color("#12303a"), Color("#0a141f"), Color("#62d2c6")],
	[Color("#47222a"), Color("#170d15"), Color("#ff8f4d")],
	[Color("#2c2a52"), Color("#0e0d1e"), Color("#b5a4ff")]
]
const LIT := Color("#ffd98f")
const BACKDROP := """
shader_type canvas_item;
uniform vec4 sky : source_color;
uniform vec4 ground : source_color;
uniform vec4 accent : source_color;
uniform int region = 0;
uniform float clock = 0.0;
uniform vec2 extent = vec2(900.0, 700.0);
float cell(vec2 p) { return fract(sin(dot(p, vec2(41.31, 289.17))) * 4375.55); }
float smoke(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(cell(i), cell(i + vec2(1.0, 0.0)), f.x), mix(cell(i + vec2(0.0, 1.0)), cell(i + vec2(1.0, 1.0)), f.x), f.y);
}
float cloud(vec2 p) { return smoke(p) * 0.55 + smoke(p * 2.1 + 7.0) * 0.3 + smoke(p * 4.3 + 3.0) * 0.15; }
void fragment() {
	vec2 p = UV * extent / 100.0;
	vec3 tone = mix(sky.rgb, ground.rgb, smoothstep(0.0, 0.95, UV.y));
	tone *= 0.72 + 0.6 * cloud(p * 0.55 + vec2(clock * 0.015, 0.0));
	float mark = 0.0;
	if (region == 0) {
		// Contours of a flooded harbor, drifting with the tide.
		float depth = cloud(p * 0.42 + vec2(0.0, clock * 0.012)) * 9.0;
		mark = (1.0 - smoothstep(0.0, 0.09, abs(fract(depth) - 0.5))) * 0.11;
	} else if (region == 1) {
		// Hot seams in cooled slag.
		float seam = abs(cloud(p * 0.75) - 0.5);
		mark = (1.0 - smoothstep(0.0, 0.024, seam)) * (0.15 + 0.07 * sin(clock * 0.8 + p.x));
	} else {
		// Rings of sound around a bell, and stars beyond them.
		float away = length(p - vec2(extent.x * 0.005, -0.6));
		mark = (1.0 - smoothstep(0.0, 0.03, abs(fract(away * 0.72 - clock * 0.03) - 0.5))) * 0.14;
		vec2 grid = floor(p * 5.0);
		float star = step(0.975, cell(grid));
		mark += star * (1.0 - smoothstep(0.02, 0.12, length(fract(p * 5.0) - 0.5))) * (0.55 + 0.35 * sin(clock * 1.3 + cell(grid + 4.0) * 40.0));
	}
	tone += accent.rgb * mark;
	// Light falls from the goal at the top.
	tone += accent.rgb * 0.22 * (1.0 - smoothstep(0.0, 0.55, length((UV - vec2(0.5, 0.06)) * vec2(1.1, 1.0))));
	float edge = min(min(UV.x, 1.0 - UV.x) * extent.x, min(UV.y, 1.0 - UV.y) * extent.y);
	tone *= 0.55 + 0.45 * smoothstep(0.0, 90.0, edge);
	COLOR = vec4(tone, 1.0);
}
"""

var run
var still := false
var tiles: Dictionary = {}
var centers: Dictionary = {}
var rooms: Dictionary = {}
var reachable: Dictionary = {}
var onward: Dictionary = {}
var legal: Array = []
var hovered := ""
var clock := 0.0
var radius := 22.0
## The least height of a floor. An act too tall for the window scrolls instead of shrinking further.
const ROW_MIN := 48.0
const CROWN := 34.0
## How far the view has moved up the act, from 0 at its first floor to `reach` at its boss.
var pan := 0.0
var reach := 0.0
var row := 60.0
var glide: Tween
var dragging := false
var seen_room := "?"
## Width kept clear at the right for the panel that explains the route.
var side_room := 0.0
var backdrop: ColorRect
var paint: ShaderMaterial

func _ready() -> void:
	clip_contents = true
	resized.connect(arrange)
	backdrop = ColorRect.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	backdrop.show_behind_parent = true
	var shader := Shader.new()
	shader.code = BACKDROP
	paint = ShaderMaterial.new()
	paint.shader = shader
	backdrop.material = paint
	add_child(backdrop)

## Builds one button per room. `names` maps each room to the words on its button.
func show_run(current_run, names: Dictionary, enter: Callable, style: Callable) -> void:
	run = current_run
	for tile in tiles.values():
		remove_child(tile)
		tile.queue_free()
	tiles.clear()
	rooms.clear()
	hovered = ""
	onward.clear()
	var state: Dictionary = run.state
	legal = run.legal_rooms()
	for floor in state.map:
		for room in floor:
			rooms[room.id] = room
	reachable = _ahead(state.current)
	for floor in state.map:
		for room in floor:
			var tile: Button = style.call(names[room.id])
			tile.set_script(RouteNode)
			tile.kind = room.kind
			tile.tint = KIND_COLORS[room.kind]
			tile.visited = room.id in state.visited
			tile.current = room.id == state.current
			tile.available = room.id in legal
			tile.reachable = reachable.has(room.id)
			tile.still = still
			tile.choice = legal.find(room.id) + 1 if legal.size() > 1 else 0
			tile.disabled = not tile.available
			tile.focus_mode = Control.FOCUS_ALL if tile.available else Control.FOCUS_NONE
			tile.pressed.connect(enter.bind(room.id))
			tile.mouse_entered.connect(_hover.bind(room.id))
			tile.mouse_exited.connect(_unhover.bind(room.id))
			tile.focus_entered.connect(_hover.bind(room.id))
			tile.focus_exited.connect(_unhover.bind(room.id))
			add_child(tile)
			tile.prepare()
			tiles[room.id] = tile
	var region: Array = REGIONS[clampi(state.act, 0, REGIONS.size() - 1)]
	paint.set_shader_parameter("sky", region[0])
	paint.set_shader_parameter("ground", region[1])
	paint.set_shader_parameter("accent", region[2])
	paint.set_shader_parameter("region", clampi(state.act, 0, REGIONS.size() - 1))
	arrange()
	var here := "%d/%s" % [state.act, state.current]
	if here != seen_room:
		# The view follows the climb: each step up brings the next floors into sight.
		var first := seen_room == "?" or not seen_room.begins_with("%d/" % state.act)
		seen_room = here
		look_at_floor(_floor_of(state.current) if not state.current.is_empty() else 0, not first)

## Every room that can still be entered from `from`. An empty start means the whole first floor.
func _ahead(from: String) -> Dictionary:
	var found := {}
	var open: Array = []
	if from.is_empty():
		for room in run.state.map[0] if not run.state.map.is_empty() else []:
			open.append(room.id)
	elif rooms.has(from):
		open = rooms[from].next.duplicate()
	while not open.is_empty():
		var id: String = open.pop_back()
		if found.has(id) or not rooms.has(id):
			continue
		found[id] = true
		open.append_array(rooms[id].next)
	return found

func arrange() -> void:
	if run == null or tiles.is_empty():
		return
	paint.set_shader_parameter("extent", size)
	var floors: Array = run.state.map
	var wide := size.x - side_room
	row = maxf(ROW_MIN, (size.y - 26.0 - CROWN) / floors.size())
	reach = maxf(0.0, row * floors.size() + 26.0 + CROWN - size.y)
	pan = clampf(pan, 0.0, reach)
	radius = clampf(row * 0.33, 17.0, 27.0)
	var left := 34.0
	# Acts of eight floors have three lanes, and the long climb's have five.
	var lanes := 5.0 if floors.size() > 8 else 3.0
	for index in range(floors.size()):
		for room in floors[index]:
			var seed := hash("%s/%d" % [room.id, run.state.act])
			var sway := Vector2((seed % 101) / 50.0 - 1.0, ((seed / 101) % 101) / 50.0 - 1.0)
			var at := Vector2(left + (wide - left) * (room.lane + 0.42 - 0.08 * float(lanes > 3.0)) / lanes, _height_of(index))
			if floors[index].size() > 1:
				at += sway * Vector2(minf(34.0, wide * 0.028), row * 0.07)
			var disc := radius
			if room.kind == "boss":
				disc = radius * 1.5
				at.y = 18.0 + disc + pan - reach
			centers[room.id] = at
			tiles[room.id].place(at, disc)
	# Left and right step between the open rooms instead of leaving the map.
	var order := legal.filter(func(id): return tiles.has(id))
	order.sort_custom(func(a, b): return centers[a].x < centers[b].x)
	for index in range(order.size()):
		tiles[order[index]].focus_neighbor_left = tiles[order[posmod(index - 1, order.size())]].get_path()
		tiles[order[index]].focus_neighbor_right = tiles[order[(index + 1) % order.size()]].get_path()
	queue_redraw()

## Where a floor's middle stands on screen.
func _height_of(index: int) -> float:
	return size.y - 13.0 - row * (index + 0.5) + pan

static func _floor_of(id: String) -> int:
	return int(id.get_slice("-", 0).trim_prefix("f"))

## Brings a floor near the lower third of the view, so the way ahead fills the rest.
func look_at_floor(index: int, smooth := true) -> void:
	slide_to(row * (index + 0.5) - size.y * 0.3, smooth)

func slide_to(target: float, smooth := true) -> void:
	target = clampf(target, 0.0, reach)
	if glide != null:
		glide.kill()
		glide = null
	if still or not smooth or not is_inside_tree():
		_set_pan(target)
		return
	glide = create_tween()
	glide.tween_method(_set_pan, pan, target, 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func _set_pan(value: float) -> void:
	pan = value
	arrange()

## The wheel, or dragging the background, moves along an act too tall for the window.
func _gui_input(event: InputEvent) -> void:
	if reach <= 0.0:
		return
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			dragging = event.pressed
		elif event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			slide_to(pan + row * (1.5 if event.button_index == MOUSE_BUTTON_WHEEL_UP else -1.5))
			accept_event()
	elif event is InputEventMouseMotion and dragging:
		if glide != null:
			glide.kill()
			glide = null
		_set_pan(clampf(pan + event.relative.y, 0.0, reach))
	elif event is InputEventPanGesture:
		_set_pan(clampf(pan - event.delta.y * 20.0, 0.0, reach))

func _hover(id: String) -> void:
	hovered = id
	onward = _ahead(id)
	onward[id] = true
	queue_redraw()
	room_hovered.emit(id)

func _unhover(id: String) -> void:
	if hovered != id:
		return
	hovered = ""
	onward.clear()
	queue_redraw()
	room_hovered.emit("")

## Moves the keyboard to a room that can be entered. Returns false when none can.
func focus_route(step: int) -> bool:
	if legal.is_empty():
		return false
	var order := legal.duplicate()
	order.sort_custom(func(a, b): return centers[a].x < centers[b].x)
	var at := -1
	for index in range(order.size()):
		if tiles[order[index]].has_focus():
			at = index
	at = posmod(at + step, order.size()) if at >= 0 else (0 if step >= 0 else order.size() - 1)
	tiles[order[at]].grab_focus()
	look_at_floor(_floor_of(order[at]) - 1)
	return true

func _process(delta: float) -> void:
	if still or not is_visible_in_tree():
		return
	clock += delta
	paint.set_shader_parameter("clock", clock)
	queue_redraw()

func _path(from: String, to: String) -> PackedVector2Array:
	var a: Vector2 = centers[from]
	var b: Vector2 = centers[to]
	var bend := ((hash(from + to) % 100) / 50.0 - 1.0) * 14.0
	var rise := (a.y - b.y) * 0.5
	var points := PackedVector2Array()
	for step in range(25):
		points.append(a.bezier_interpolate(a + Vector2(bend, -rise), b + Vector2(-bend, rise), b, step / 24.0))
	return points

func _dotted(points: PackedVector2Array, color: Color, width: float, start: float, stop: float, dash := 8.0, gap := 8.0, march := 0.0) -> void:
	var length := 0.0
	for index in range(points.size() - 1):
		length += points[index].distance_to(points[index + 1])
	var walked := 0.0
	for index in range(points.size() - 1):
		var a := points[index]
		var b := points[index + 1]
		var span := a.distance_to(b)
		var at := 0.0
		while at < span:
			var place := walked + at
			var phase := fposmod(place - march, dash + gap)
			var run_on := minf(span - at, (dash - phase) if phase < dash else (dash + gap - phase))
			run_on = maxf(run_on, 0.25)
			if phase < dash and place > start and place < length - stop:
				draw_line(a.lerp(b, at / span), a.lerp(b, minf(1.0, (at + run_on) / span)), color, width, true)
			at += run_on
		walked += span

func _draw() -> void:
	if run == null or tiles.is_empty():
		return
	var state: Dictionary = run.state
	var floors: Array = state.map
	var font := get_theme_default_font()
	# Floor marks on the left edge.
	for index in range(floors.size() - 1):
		var y := _height_of(index)
		var here: bool = not state.current.is_empty() and str(state.current).begins_with("f%d-" % index)
		draw_line(Vector2(34, y), Vector2(size.x - side_room - 12, y), Color(1, 1, 1, 0.035), 1.0)
		draw_string(font, Vector2(11, y + 5), str(index + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 14,
			LIT if here else Color(1, 1, 1, 0.34))
	var taken := {}
	for index in range(state.visited.size() - 1):
		taken[str(state.visited[index]) + ">" + str(state.visited[index + 1])] = true
	for floor in floors:
		for room in floor:
			for target in room.next:
				if not centers.has(target):
					continue
				var points := _path(room.id, target)
				var near: float = tiles[room.id].disc + 5.0
				var far: float = tiles[target].disc + 5.0
				var lit: bool = onward.has(room.id) and onward.has(target)
				if taken.has(room.id + ">" + target):
					draw_polyline(points, Color(LIT, 0.16), 11.0, true)
					draw_polyline(points, LIT, 3.5, true)
				elif room.id == state.current and target in legal:
					_dotted(points, Color(LIT, 0.22), 9.0, near, far, 400.0, 0.0)
					_dotted(points, LIT, 3.5, near, far, 10.0, 7.0, clock * 22.0)
				elif lit:
					_dotted(points, Color(0.98, 0.93, 0.82, 0.95), 3.0, near, far)
				elif reachable.has(room.id) or room.id == state.current:
					_dotted(points, Color(0.86, 0.84, 0.92, 0.20 if not hovered.is_empty() else 0.50), 2.5, near, far)
				else:
					_dotted(points, Color(0.8, 0.8, 0.9, 0.13), 2.0, near, far, 3.0, 9.0)
	if reach > 0.0:
		# A slim rail shows how much of the act is in view.
		var track := Rect2(4.0, 12.0, 3.0, size.y - 24.0)
		var share := size.y / (size.y + reach)
		draw_rect(track, Color(1, 1, 1, 0.08))
		draw_rect(Rect2(track.position.x, track.position.y + track.size.y * (1.0 - share) * (1.0 - pan / reach), 3.0, track.size.y * share), Color(LIT, 0.55))
