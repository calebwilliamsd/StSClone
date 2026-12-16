extends VBoxContainer

# The profile row on the title screen: one button per slot showing its run and
# wins, and a button that deletes the chosen slot after a confirmation.

signal slot_chosen(slot: int)
signal slot_deleted(slot: int)

const Profiles = preload("res://scripts/profiles.gd")

var slot := 1
var slot_buttons: Array[Button] = []
var delete_button: Button
var delete_confirm: ConfirmationDialog

func _init(chosen := 1) -> void:
	slot = chosen if Profiles.valid_slot(chosen) else 1
	add_theme_constant_override("separation", 8)
	var heading := Label.new()
	heading.text = tr("PROFILE_HEADING")
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 15)
	heading.add_theme_color_override("font_color", Color("#b9ad96"))
	add_child(heading)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(row)
	var group := ButtonGroup.new()
	for index in range(1, Profiles.SLOT_COUNT + 1):
		var button := Button.new()
		button.toggle_mode = true
		button.button_group = group
		button.custom_minimum_size = Vector2(146, 80)
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.add_theme_font_size_override("font_size", 14)
		button.pressed.connect(choose.bind(index))
		row.add_child(button)
		slot_buttons.append(button)
	delete_button = Button.new()
	delete_button.text = tr("PROFILE_DELETE")
	delete_button.theme_type_variation = "QuietButton"
	delete_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	delete_button.custom_minimum_size = Vector2(170, 28)
	delete_button.add_theme_font_size_override("font_size", 14)
	delete_button.pressed.connect(ask_delete)
	add_child(delete_button)
	delete_confirm = ConfirmationDialog.new()
	delete_confirm.title = tr("PROFILE_DELETE_TITLE")
	delete_confirm.ok_button_text = tr("PROFILE_DELETE_OK")
	delete_confirm.confirmed.connect(confirm_delete)
	add_child(delete_confirm)
	refresh()

func refresh() -> void:
	for index in slot_buttons.size():
		var entry := Profiles.summary(index + 1)
		var button := slot_buttons[index]
		button.text = Profiles.describe(entry)
		button.accessibility_name = button.text.replace("\n", ", ")
		button.set_pressed_no_signal(index + 1 == slot)
		button.set_meta("empty", entry.empty)
	delete_button.disabled = slot_buttons[slot - 1].get_meta("empty")

func choose(index: int) -> void:
	if not Profiles.valid_slot(index):
		return
	slot = index
	refresh()
	slot_chosen.emit(slot)

func ask_delete() -> void:
	delete_confirm.dialog_text = tr("PROFILE_DELETE_TEXT") % slot
	delete_confirm.popup_centered()

func confirm_delete() -> void:
	Profiles.delete(slot)
	refresh()
	slot_deleted.emit(slot)
