extends SceneTree
# Builds res://assets/ui/theme.tres, the look shared by every screen and dialog.
# Usage: godot --headless --path . --script res://tools/build_theme.gd
# project.godot names the result as the default theme, so a control needs no
# styling of its own unless it plays a special part.

const Style = preload("res://scripts/slice/slice_style.gd")
const DIRECTORY := "res://assets/ui/"

# Hover brightens a plate past its own art, so the change reads at a glance.
const HOVER_LIFT := Color(1.16, 1.12, 1.06)
const FOCUS := Color("#ffd27a")
const BRIGHT := Color("#fffaf0")
const DIM := Color("#7f7a71")
const SHADOW := Color(0, 0, 0, 0.5)
# The corner cut of each plate texture, for the focus ring that hugs it.
const CHAMFER := {"button": 12, "ember": 12, "choice": 15}

var theme := Theme.new()

func _initialize() -> void:
	theme.default_font = Style.font("body")
	theme.default_font_size = 17
	_buttons()
	_fields()
	_panels()
	_windows()
	_ranges()
	var problem := ResourceSaver.save(theme, DIRECTORY + "theme.tres")
	print("Theme saved" if problem == OK else "Theme not saved: %d" % problem)
	quit(problem)

func patch(name: String, margin: Vector2, content: Vector2, spill := 6.0) -> StyleBoxTexture:
	var box := StyleBoxTexture.new()
	box.texture = load(DIRECTORY + name + ".png")
	box.texture_margin_left = margin.x
	box.texture_margin_right = margin.x
	box.texture_margin_top = margin.y
	box.texture_margin_bottom = margin.y
	# The shadow and glow around the plate draw outside the control.
	box.set_expand_margin_all(spill)
	box.content_margin_left = content.x
	box.content_margin_right = content.x
	box.content_margin_top = content.y
	box.content_margin_bottom = content.y
	return box

# Every plated button reads the same way: hover lifts the plate into warm light,
# a press sinks it and drops the plate and its words by a pixel or two, keyboard
# and controller focus get a gold ring, and a disabled plate goes grey and flat.
func _button_set(type: String, name: String, margin: Vector2, content: Vector2) -> void:
	theme.set_stylebox("normal", type, patch(name, margin, content))
	var hover := patch(name + "_hover", margin, content)
	hover.modulate_color = HOVER_LIFT
	theme.set_stylebox("hover", type, hover)
	theme.set_stylebox("pressed", type, _sunk(patch(name + "_pressed", margin, content)))
	# A toggle that is on keeps its sunk plate under the pointer, a little lit.
	var lit := _sunk(patch(name + "_pressed", margin, content))
	lit.modulate_color = HOVER_LIFT
	theme.set_stylebox("hover_pressed", type, lit)
	theme.set_stylebox("disabled", type, patch(("button" if name == "ember" else name) + "_disabled", margin, content))
	theme.set_stylebox("focus", type, focus_ring(CHAMFER.get(name, 12)))

# Sinks a plate: its drawing moves down a pixel and its contents two.
func _sunk(box: StyleBoxTexture) -> StyleBoxTexture:
	box.expand_margin_top -= 1
	box.expand_margin_bottom += 1
	box.content_margin_top += 2
	box.content_margin_bottom = maxf(box.content_margin_bottom - 2, 0)
	return box

# A gold ring just outside a plate. The cut corners of the plates are matched
# with one-step corners; a soft-edged control asks for round ones.
static func focus_ring(corner: int, round := false, grow := 4.0) -> StyleBoxFlat:
	var ring := StyleBoxFlat.new()
	ring.draw_center = false
	ring.border_color = FOCUS
	ring.set_border_width_all(2)
	ring.set_corner_radius_all(corner)
	ring.corner_detail = 8 if round else 1
	ring.set_expand_margin_all(grow)
	ring.shadow_color = Color(FOCUS, 0.35)
	ring.shadow_size = 6
	ring.anti_aliasing = true
	return ring

func _button_colors(type: String) -> void:
	theme.set_color("font_color", type, Style.INK)
	theme.set_color("font_hover_color", type, BRIGHT)
	theme.set_color("font_focus_color", type, BRIGHT)
	theme.set_color("font_pressed_color", type, Style.GOLD)
	theme.set_color("font_hover_pressed_color", type, Color("#ffd98f"))
	theme.set_color("font_disabled_color", type, DIM)
	theme.set_color("font_outline_color", type, Style.OUTLINE)
	theme.set_constant("outline_size", type, 4)

func _buttons() -> void:
	for type in ["Button", "OptionButton", "MenuButton"]:
		_button_set(type, "button", Vector2(22, 20), Vector2(20, 8))
		_button_colors(type)
		theme.set_font("font", type, Style.font("title"))
		theme.set_font_size("font_size", type, 18)
	theme.set_constant("arrow_margin", "OptionButton", 14)
	# The one action a screen wants next.
	theme.set_type_variation("EmberButton", "Button")
	_button_set("EmberButton", "ember", Vector2(22, 20), Vector2(24, 9))
	_button_colors("EmberButton")
	# A wide row that holds an offer and its wording.
	theme.set_type_variation("ChoiceButton", "Button")
	_button_set("ChoiceButton", "choice", Vector2(30, 28), Vector2(20, 11))
	_button_colors("ChoiceButton")
	theme.set_font("font", "ChoiceButton", Style.font("body"))
	# Text or an icon with no plate until the pointer reaches it.
	theme.set_type_variation("QuietButton", "Button")
	_button_colors("QuietButton")
	for state in ["normal", "disabled"]:
		theme.set_stylebox(state, "QuietButton", StyleBoxEmpty.new())
	var quiet_hover := patch("plate", Vector2(18, 18), Vector2(8, 4), 4)
	quiet_hover.modulate_color = HOVER_LIFT
	theme.set_stylebox("hover", "QuietButton", quiet_hover)
	theme.set_stylebox("pressed", "QuietButton", _sunk(patch("plate", Vector2(18, 18), Vector2(8, 4), 4)))
	theme.set_stylebox("hover_pressed", "QuietButton", _sunk(patch("plate", Vector2(18, 18), Vector2(8, 4), 4)))
	theme.set_stylebox("focus", "QuietButton", focus_ring(9, true, 2))
	for type in ["CheckButton", "CheckBox"]:
		for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
			var clear := StyleBoxEmpty.new()
			clear.set_content_margin_all(4)
			theme.set_stylebox(state, type, clear)
		theme.set_stylebox("focus", type, focus_ring(9, true, 1))
		_button_colors(type)
		for state in [["checked", "switch_on"], ["unchecked", "switch_off"], ["checked_disabled", "switch_on_disabled"], ["unchecked_disabled", "switch_off_disabled"]]:
			theme.set_icon(state[0], type, load("res://assets/ui/%s.png" % state[1]))
	for type in ["HSlider", "VSlider"]:
		theme.set_icon("grabber", type, load("res://assets/ui/grabber.png"))
		theme.set_icon("grabber_highlight", type, load("res://assets/ui/grabber_hover.png"))

func _fields() -> void:
	theme.set_stylebox("normal", "LineEdit", patch("field", Vector2(16, 16), Vector2(12, 6), 5))
	theme.set_stylebox("read_only", "LineEdit", patch("field", Vector2(16, 16), Vector2(12, 6), 5))
	var typing := patch("button_hover", Vector2(22, 20), Vector2(12, 6), 5)
	typing.draw_center = false
	theme.set_stylebox("focus", "LineEdit", typing)
	theme.set_color("font_color", "LineEdit", Style.INK)
	theme.set_color("font_uneditable_color", "LineEdit", Style.INK_DIM)
	theme.set_color("caret_color", "LineEdit", Style.GOLD)
	theme.set_stylebox("panel", "ItemList", patch("field", Vector2(16, 16), Vector2(12, 10), 5))
	theme.set_stylebox("focus", "ItemList", StyleBoxEmpty.new())
	for state in ["selected", "selected_focus", "hovered_selected", "hovered_selected_focus"]:
		theme.set_stylebox(state, "ItemList", _flat(Color("#7a3d1d"), Color("#f2c46b"), 1, 5))
	theme.set_stylebox("hovered", "ItemList", _flat(Color(1, 0.85, 0.55, 0.10), Color.TRANSPARENT, 0, 5))
	for state in ["cursor", "cursor_unfocused"]:
		theme.set_stylebox(state, "ItemList", StyleBoxEmpty.new())
	theme.set_color("font_color", "ItemList", Style.INK)
	theme.set_color("font_selected_color", "ItemList", Color("#fff8e6"))
	theme.set_color("font_hovered_color", "ItemList", Color("#fff8e6"))
	theme.set_constant("v_separation", "ItemList", 7)

func _panels() -> void:
	for type in ["Panel", "PanelContainer"]:
		theme.set_stylebox("panel", type, patch("panel", Vector2(36, 36), Vector2(22, 20), 7))
	theme.set_type_variation("PlatePanel", "PanelContainer")
	theme.set_stylebox("panel", "PlatePanel", patch("plate", Vector2(18, 18), Vector2(13, 9), 5))
	theme.set_type_variation("BarPanel", "PanelContainer")
	theme.set_stylebox("panel", "BarPanel", patch("bar", Vector2(16, 14), Vector2(18, 4), 7))
	theme.set_stylebox("panel", "TooltipPanel", patch("tooltip", Vector2(21, 21), Vector2(18, 14), 4))
	theme.set_color("font_color", "TooltipLabel", Style.INK)
	theme.set_font_size("font_size", "TooltipLabel", 17)
	theme.set_color("font_outline_color", "TooltipLabel", Style.OUTLINE)
	theme.set_constant("outline_size", "TooltipLabel", 3)
	theme.set_constant("line_spacing", "TooltipLabel", 3)
	# Plain text gets a soft drop shadow, so it holds up where it sits over art.
	theme.set_color("font_color", "Label", Style.INK)
	theme.set_color("font_shadow_color", "Label", SHADOW)
	theme.set_constant("shadow_offset_x", "Label", 0)
	theme.set_constant("shadow_offset_y", "Label", 2)
	theme.set_constant("shadow_outline_size", "Label", 2)
	theme.set_color("default_color", "RichTextLabel", Style.INK)
	theme.set_color("font_shadow_color", "RichTextLabel", SHADOW)
	theme.set_constant("shadow_offset_x", "RichTextLabel", 0)
	theme.set_constant("shadow_offset_y", "RichTextLabel", 2)
	theme.set_constant("shadow_outline_size", "RichTextLabel", 2)
	theme.set_font("bold_font", "RichTextLabel", Style.font("title"))
	theme.set_font("normal_font", "RichTextLabel", Style.font("body"))
	theme.set_type_variation("HeadingLabel", "Label")
	theme.set_font("font", "HeadingLabel", Style.font("title"))
	theme.set_font_size("font_size", "HeadingLabel", 28)
	theme.set_color("font_color", "HeadingLabel", Style.GOLD)
	theme.set_color("font_outline_color", "HeadingLabel", Style.OUTLINE)
	theme.set_constant("outline_size", "HeadingLabel", 6)
	theme.set_stylebox("panel", "TabContainer", patch("plate", Vector2(18, 18), Vector2(14, 12), 5))
	for type in ["TabContainer", "TabBar"]:
		theme.set_stylebox("tab_selected", type, patch("ember", Vector2(22, 20), Vector2(18, 7), 5))
		theme.set_stylebox("tab_unselected", type, patch("button", Vector2(22, 20), Vector2(18, 7), 5))
		theme.set_stylebox("tab_hovered", type, patch("button_hover", Vector2(22, 20), Vector2(18, 7), 5))
		theme.set_stylebox("tab_focus", type, StyleBoxEmpty.new())
		theme.set_color("font_selected_color", type, Color("#fff8e6"))
		theme.set_color("font_unselected_color", type, Style.INK_DIM)
		theme.set_font("font", type, Style.font("title"))

func _windows() -> void:
	# Dialogs are drawn inside the game window, title and all.
	var border := patch("panel", Vector2(36, 36), Vector2(0, 0), 7)
	border.expand_margin_top = 50
	border.expand_margin_left = 16
	border.expand_margin_right = 16
	border.expand_margin_bottom = 16
	for state in ["embedded_border", "embedded_unfocused_border"]:
		theme.set_stylebox(state, "Window", border)
	theme.set_constant("title_height", "Window", 40)
	theme.set_font("title_font", "Window", Style.font("title"))
	theme.set_font_size("title_font_size", "Window", 23)
	theme.set_color("title_color", "Window", Style.GOLD)
	theme.set_constant("title_outline_size", "Window", 6)
	theme.set_color("title_outline_modulate", "Window", Style.OUTLINE)
	theme.set_constant("close_h_offset", "Window", 24)
	theme.set_constant("close_v_offset", "Window", 28)
	var body := StyleBoxFlat.new()
	body.bg_color = Color("#141a25")
	body.set_content_margin_all(12)
	theme.set_stylebox("panel", "AcceptDialog", body)
	theme.set_constant("buttons_separation", "AcceptDialog", 14)
	theme.set_stylebox("panel", "PopupMenu", patch("tooltip", Vector2(18, 18), Vector2(12, 10), 4))
	theme.set_stylebox("hover", "PopupMenu", _flat(Color("#7a3d1d"), Color("#f2c46b"), 1, 5))
	theme.set_color("font_color", "PopupMenu", Style.INK)
	theme.set_color("font_hover_color", "PopupMenu", Color("#fff8e6"))
	theme.set_color("font_disabled_color", "PopupMenu", Color("#8d877c"))
	theme.set_constant("v_separation", "PopupMenu", 8)

func _ranges() -> void:
	for type in ["HSlider", "VSlider"]:
		var groove := _flat(Color("#0c1018"), Color("#6d5433"), 1, 5)
		groove.content_margin_top = 5
		groove.content_margin_bottom = 5
		theme.set_stylebox("slider", type, groove)
		for state in ["grabber_area", "grabber_area_highlight"]:
			theme.set_stylebox(state, type, _flat(Color("#c8692c"), Color("#f2c46b"), 1, 5))
	for type in ["VScrollBar", "HScrollBar"]:
		var track := _flat(Color(0.03, 0.04, 0.06, 0.6), Color.TRANSPARENT, 0, 5)
		track.set_content_margin_all(4)
		theme.set_stylebox("scroll", type, track)
		theme.set_stylebox("grabber", type, _flat(Color("#80633a"), Color.TRANSPARENT, 0, 5))
		theme.set_stylebox("grabber_highlight", type, _flat(Color("#c49a58"), Color.TRANSPARENT, 0, 5))
		theme.set_stylebox("grabber_pressed", type, _flat(Color("#f2c46b"), Color.TRANSPARENT, 0, 5))
	theme.set_stylebox("background", "ProgressBar", _flat(Color("#0c1018"), Color("#6d5433"), 1, 5))
	theme.set_stylebox("fill", "ProgressBar", _flat(Color("#c8692c"), Color.TRANSPARENT, 0, 5))
	var rule := StyleBoxLine.new()
	rule.color = Color(0.76, 0.58, 0.34, 0.5)
	rule.thickness = 2
	theme.set_stylebox("separator", "HSeparator", rule)

func _flat(fill: Color, edge: Color, width: int, radius: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = edge
	box.set_border_width_all(width)
	box.set_corner_radius_all(radius)
	return box
