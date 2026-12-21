class_name ActionBar
extends Control
## Small centred progress bar with a caption ("Searching...", "Barring the door..."). Hidden unless a timed
## action (search, barricade) is in progress. set_progress(frac, text): frac < 0 hides it.

var _bar: ProgressBar
var _label: Label

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	var col := VBoxContainer.new()  # same trick as InteractPrompt: a full-rect column, content pushed to the bottom
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	col.alignment = BoxContainer.ALIGNMENT_END
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(col)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(box)
	var gap := Control.new()  # sits above the interaction prompt plate
	gap.custom_minimum_size = Vector2(0, 290)
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(gap)
	_label = Label.new()
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.add_theme_font_size_override("font_size", GameSettings.font_px(24))
	_label.add_theme_color_override("font_color", Color(1.0, 0.96, 0.84))
	_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 1))
	_label.add_theme_constant_override("outline_size", 6)
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(_label)
	_bar = ProgressBar.new()
	_bar.custom_minimum_size = Vector2(340, 16)
	_bar.max_value = 1.0
	_bar.show_percentage = false
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.85, 0.62, 0.25)
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0.08, 0.06, 0.05, 0.85)
	back.border_color = Color(0.55, 0.42, 0.22)
	back.set_border_width_all(2)
	_bar.add_theme_stylebox_override("fill", fill)
	_bar.add_theme_stylebox_override("background", back)
	box.add_child(_bar)

func set_progress(frac: float, text := "") -> void:
	visible = frac >= 0.0
	if visible:
		_bar.value = clampf(frac, 0.0, 1.0)
		_label.text = text

func shown_text() -> String:
	return _label.text if visible else ""
