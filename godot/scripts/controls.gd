extends RefCounted

# The game's named input actions. Their default keys and controller buttons
# live in project.godot; the player's changes are saved in the settings file
# under "bindings" as {action: {"keys": [keycode], "pads": [button]}}. An
# action or kind left out keeps its default.
const ACTIONS := ["confirm", "cancel", "pause", "end_turn", "map_left", "map_right", "fullscreen",
	"pick_1", "pick_2", "pick_3", "pick_4", "pick_5", "pick_6", "pick_7", "pick_8", "pick_9"]
const LABELS := {
	"confirm": "Confirm",
	"cancel": "Cancel or back",
	"pause": "Pause menu",
	"end_turn": "End turn",
	"map_left": "Route: previous room",
	"map_right": "Route: next room",
	"fullscreen": "Full screen",
	"pick_1": "Pick 1", "pick_2": "Pick 2", "pick_3": "Pick 3",
	"pick_4": "Pick 4", "pick_5": "Pick 5", "pick_6": "Pick 6",
	"pick_7": "Pick 7", "pick_8": "Pick 8", "pick_9": "Pick 9",
}
const KINDS := ["keys", "pads"]
# Escape always backs out of a rebind, so it cannot be given to a new action.
const RESERVED_KEYS := [KEY_ESCAPE]
const MAX_PER_KIND := 4
# Menus follow Confirm and Cancel too, so a rebound controller button works there.
const MIRRORS := {"confirm": "ui_accept", "cancel": "ui_cancel"}
const PAD_NAMES := {
	JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y",
	JOY_BUTTON_BACK: "Back", JOY_BUTTON_GUIDE: "Guide", JOY_BUTTON_START: "Start",
	JOY_BUTTON_LEFT_STICK: "Left stick press", JOY_BUTTON_RIGHT_STICK: "Right stick press",
	JOY_BUTTON_LEFT_SHOULDER: "Left bumper", JOY_BUTTON_RIGHT_SHOULDER: "Right bumper",
	JOY_BUTTON_DPAD_UP: "D-pad up", JOY_BUTTON_DPAD_DOWN: "D-pad down",
	JOY_BUTTON_DPAD_LEFT: "D-pad left", JOY_BUTTON_DPAD_RIGHT: "D-pad right",
}

# True while the Controls window waits for a key, so screens ignore that press.
static var capturing := false

# The codes project.godot gives an action, of one kind.
static func default_codes(action: String, kind: String) -> Array:
	var codes := []
	var setting: Variant = ProjectSettings.get_setting("input/" + action)
	if typeof(setting) != TYPE_DICTIONARY:
		return codes
	for event in setting.get("events", []):
		var code := _code(event, kind)
		if code >= 0:
			codes.append(code)
	return codes

static func _code(event: InputEvent, kind: String) -> int:
	if kind == "keys" and event is InputEventKey:
		return int(event.keycode if event.keycode != KEY_NONE else event.physical_keycode)
	if kind == "pads" and event is InputEventJoypadButton:
		return int(event.button_index)
	return -1

static func codes(bindings: Dictionary, action: String, kind: String) -> Array:
	var entry: Dictionary = bindings.get(action, {})
	return (entry[kind] as Array).duplicate() if entry.has(kind) else default_codes(action, kind)

# Keeps known actions with whole, valid codes. Values that match the defaults
# are dropped, so an untouched game saves no bindings at all.
static func sanitize(raw: Variant) -> Dictionary:
	var clean := {}
	if typeof(raw) != TYPE_DICTIONARY:
		return clean
	for action in ACTIONS:
		var entry: Variant = raw.get(action)
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		for kind in KINDS:
			var list: Variant = entry.get(kind)
			if typeof(list) != TYPE_ARRAY or list.is_empty() or list.size() > MAX_PER_KIND:
				continue
			var kept := []
			for value in list:
				if typeof(value) not in [TYPE_INT, TYPE_FLOAT] or is_nan(float(value)) or float(value) != floorf(float(value)):
					kept.clear()
					break
				var code := int(value)
				var valid := code > 0 and code < (1 << 23) and not RESERVED_KEYS.has(code) if kind == "keys" \
					else code >= 0 and code < JOY_BUTTON_SDL_MAX
				if not valid or kept.has(code):
					kept.clear()
					break
				kept.append(code)
			if kept.is_empty() or kept == default_codes(action, kind):
				continue
			if not clean.has(action):
				clean[action] = {}
			clean[action][kind] = kept
	return clean

static func _event(kind: String, code: int) -> InputEvent:
	if kind == "keys":
		var key := InputEventKey.new()
		key.keycode = code as Key
		return key
	var button := InputEventJoypadButton.new()
	button.device = -1
	button.button_index = code as JoyButton
	return button

# Resets every action to project.godot, then applies the saved changes.
static func apply(bindings: Dictionary) -> void:
	InputMap.load_from_project_settings()
	var clean := sanitize(bindings)
	for action in ACTIONS:
		if not InputMap.has_action(action):
			continue
		for kind in KINDS:
			if not clean.get(action, {}).has(kind):
				continue
			for event in InputMap.action_get_events(action):
				if _code(event, kind) >= 0:
					InputMap.action_erase_event(action, event)
			for code in clean[action][kind]:
				InputMap.action_add_event(action, _event(kind, code))
	for action in MIRRORS:
		for event in InputMap.action_get_events(action):
			if not InputMap.action_has_event(MIRRORS[action], event):
				InputMap.action_add_event(MIRRORS[action], event)

static func kind_of(event: InputEvent) -> String:
	if event is InputEventKey:
		return "keys"
	if event is InputEventJoypadButton:
		return "pads"
	return ""

# Gives `action` the pressed key or button in place of its old ones of that
# kind. If another action already uses it, that action takes this one's old
# key in a swap. With nothing to swap, the change is refused.
static func rebind(bindings: Dictionary, action: String, event: InputEvent) -> Dictionary:
	var kind := kind_of(event)
	if kind.is_empty() or not ACTIONS.has(action):
		return {"ok": false, "bindings": bindings, "message": "Press a key or a controller button."}
	var code := _code(event, kind)
	if kind == "keys" and RESERVED_KEYS.has(code):
		return {"ok": false, "bindings": bindings, "message": "Escape is kept for backing out."}
	if code <= 0 and kind == "keys":
		return {"ok": false, "bindings": bindings, "message": "That key cannot be read."}
	var next := bindings.duplicate(true)
	var old := codes(next, action, kind)
	var message := "%s is now %s." % [LABELS[action], code_text(kind, code)]
	for other in ACTIONS:
		if other == action or not codes(next, other, kind).has(code):
			continue
		var replacement := -1
		for candidate in old:
			if candidate != code and not RESERVED_KEYS.has(candidate) and not codes(next, other, kind).has(candidate):
				replacement = candidate
				break
		var theirs := codes(next, other, kind)
		if replacement < 0 and theirs.size() > 1:
			theirs.erase(code)
			_put(next, other, kind, theirs)
			message += " %s no longer uses it." % LABELS[other]
			continue
		if replacement < 0:
			return {"ok": false, "bindings": bindings, "message": "%s already uses %s, and %s has nothing to give it in exchange." % [
				LABELS[other], code_text(kind, code), LABELS[action]]}
		theirs[theirs.find(code)] = replacement
		_put(next, other, kind, theirs)
		message += " %s moved to %s." % [LABELS[other], code_text(kind, replacement)]
	_put(next, action, kind, [code])
	return {"ok": true, "bindings": sanitize(next), "message": message}

static func _put(bindings: Dictionary, action: String, kind: String, list: Array) -> void:
	if not bindings.has(action):
		bindings[action] = {}
	bindings[action][kind] = list

static func code_text(kind: String, code: int) -> String:
	if kind == "keys":
		return OS.get_keycode_string(code)
	return PAD_NAMES.get(code, "Button %d" % code)

static func describe(bindings: Dictionary, action: String, kind: String) -> String:
	var names := []
	for code in codes(bindings, action, kind):
		names.append(code_text(kind, code))
	return ", ".join(names) if not names.is_empty() else "—"
