extends ColorRect
## The dark cloth behind an overlay: it covers the whole screen, stops clicks
## from reaching what lies under it, and fades in when the overlay opens.

const SHADE := Color(0.0, 0.0, 0.0, 0.76)
const FADE_TIME := 0.18

var fade: Tween

func _init(shade := SHADE) -> void:
	color = shade
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

## Fades in from clear, or appears at once when motion is reduced.
func fade_in(still := false) -> void:
	if fade != null and fade.is_valid():
		fade.kill()
	show()
	if still or not is_inside_tree():
		modulate.a = 1.0
		return
	modulate.a = 0.0
	fade = create_tween()
	fade.tween_property(self, "modulate:a", 1.0, FADE_TIME).set_trans(Tween.TRANS_SINE)
