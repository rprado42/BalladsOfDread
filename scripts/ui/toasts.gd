class_name Toasts
extends VBoxContainer
## Short notices at the top right ("Picked up Salt", "Backpack full"). Fade out by themselves.

const LIFETIME := 2.6
var shown: Array[String] = []  # texts pushed so far (tests)

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	offset_left = -440
	offset_right = -20
	offset_top = 18
	grow_horizontal = Control.GROW_DIRECTION_BEGIN
	add_theme_constant_override("separation", 6)
	process_mode = Node.PROCESS_MODE_ALWAYS

func push(text: String, tint := ZUI.GOLD_BRIGHT) -> void:
	shown.append(text)
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", _plate())
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	l.add_theme_font_size_override("font_size", ZUI.font_size(24))
	l.add_theme_color_override("font_color", tint)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(l)
	add_child(p)
	if get_child_count() > 4:
		get_child(0).queue_free()
	var tw := create_tween()
	tw.tween_interval(LIFETIME)
	tw.tween_property(p, "modulate:a", 0.0, 0.6)
	tw.tween_callback(p.queue_free)

func _plate() -> StyleBoxFlat:
	var s := ZUI.box(Color(ZUI.PARCH_DEEP, 0.9), Color(ZUI.GOLD, 0.8), 1)
	s.content_margin_left = 16
	s.content_margin_right = 16
	s.content_margin_top = 6
	s.content_margin_bottom = 6
	return s
