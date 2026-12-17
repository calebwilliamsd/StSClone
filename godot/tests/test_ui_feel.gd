extends SceneTree

# The shared button response and the theme's button states.
const Sounds = preload("res://scripts/slice/slice_audio.gd")
const IconButton = preload("res://scripts/ui/icon_button.gd")
const TitleScene = preload("res://scenes/title_screen.tscn")

var checks := 0
var failed := false

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var feel = root.get_node_or_null("UiFeel")
	_check(feel != null, "The button response must run as an autoload.")
	if feel == null:
		_finish()
		return
	feel.still = false
	_check_theme()

	var plain := Button.new()
	plain.text = "Plain"
	plain.size = Vector2(200, 44)
	root.add_child(plain)
	var icon := IconButton.make(func(_c, _p): pass, Vector2(40, 40), "Icon")
	root.add_child(icon)
	var option := OptionButton.new()
	root.add_child(option)
	var opted := Button.new()
	opted.set_meta("no_feel", true)
	root.add_child(opted)
	await process_frame
	_check(plain.has_meta("_feel") and plain.pivot_offset_ratio == Vector2(0.5, 0.5),
		"A plain button is adopted and scales about its center.")
	_check(not icon.has_meta("_feel") and not option.has_meta("_feel") and not opted.has_meta("_feel"),
		"Buttons with their own script, option buttons and opted-out buttons are left alone.")
	_check(feel.scale_for(plain) == 1.0, "A button at rest keeps its size.")

	# A real push dips the button; a press emitted by code alone changes nothing.
	plain.pressed.emit()
	_check(plain.scale == Vector2.ONE, "A press from code does not move the button.")
	plain.button_down.emit()
	_check(is_equal_approx(feel.scale_for(plain), feel.PRESS_SCALE), "A pushed button dips.")
	plain.button_up.emit()
	_check(feel.scale_for(plain) == 1.0, "A released button returns to its size away from the pointer.")
	# A real push whose press plays nothing gets the plain click, once.
	Sounds.heard.clear()
	plain.button_down.emit()
	plain.pressed.emit()
	plain.button_up.emit()
	await process_frame
	await process_frame
	_check(Sounds.heard.count(feel.PRESS_SOUND) == 1, "A silent press clicks once (heard %s)." % [Sounds.heard])
	var voiced := Button.new()
	voiced.pressed.connect(func(): Sounds.ui("menu_open"))
	root.add_child(voiced)
	await process_frame
	Sounds.heard.clear()
	voiced.button_down.emit()
	voiced.pressed.emit()
	voiced.button_up.emit()
	await process_frame
	await process_frame
	_check(Sounds.heard == ["menu_open"], "A press with its own sound does not click as well (heard %s)." % [Sounds.heard])

	# Reduced motion keeps every button its size.
	feel._settings_changed({"reduced_motion": true})
	plain.button_down.emit()
	_check(feel.scale_for(plain) == 1.0 and plain.scale == Vector2.ONE, "With reduced motion a pushed button keeps its size.")
	plain.button_up.emit()
	feel._settings_changed({"reduced_motion": false})

	# The title screen leads with one large lit action.
	var title = TitleScene.instantiate()
	title.save_path = ""
	root.add_child(title)
	await process_frame
	var lead: Button = title.buttons["new"]
	_check(lead.theme_type_variation == "EmberButton" and lead.custom_minimum_size.x > title.buttons["settings"].custom_minimum_size.x,
		"With no saved run, New run is the large lit button.")
	_check(title.profile_picker.delete_button.disabled and title.profile_picker.delete_button.modulate.a == 0.0,
		"Delete profile is not offered for an empty profile.")
	title.queue_free()
	for button in [plain, icon, option, opted, voiced]:
		button.queue_free()
	await process_frame
	_finish()

func _check_theme() -> void:
	var theme: Theme = load(ProjectSettings.get_setting("gui/theme/custom"))
	for type in ["Button", "EmberButton", "ChoiceButton"]:
		var normal := theme.get_stylebox("normal", type)
		var pressed := theme.get_stylebox("pressed", type)
		_check(pressed.content_margin_top > normal.content_margin_top, "%s sinks its words when pressed." % type)
		var focus := theme.get_stylebox("focus", type) as StyleBoxFlat
		_check(focus != null and not focus.draw_center and focus.border_width_top >= 2, "%s shows a focus ring." % type)
		_check(theme.get_stylebox("disabled", type) != normal and theme.get_stylebox("hover", type) != normal,
			"%s has its own hover and disabled plates." % type)
	_check(theme.get_font_size("font_size", "TooltipLabel") >= 16, "Tooltips are set at a readable size.")

func _finish() -> void:
	print("UI feel checks: %d total, %s" % [checks, "0 failed" if not failed else "some failed"])
	quit(1 if failed else 0)

func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failed = true
		push_error("FAIL: " + message)
