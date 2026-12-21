class_name InteractPrompt
extends Control
## HUD prompt near the bottom centre: a key cap ("E") + the verb and object ("Pick up Salt").
## Dark plate (Intro.subtitle_box), Alegreya through the project theme. Fades in/out with the focus.

const PX := 28
var _cap: PanelContainer
var _cap_label: Label
var _label: Label
var _gap: Control
var _alpha := 0.0
var _want := false
var key_text := "E"

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var col := VBoxContainer.new()
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	col.alignment = BoxContainer.ALIGNMENT_END
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(col)
	var plate := PanelContainer.new()
	plate.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(plate)
	_gap = Control.new()  # keeps the plate above the subtitle box
	_gap.custom_minimum_size = Vector2(0, 200)
	_gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(_gap)
	var sb := Intro.subtitle_box()
	sb.content_margin_left = 16
	sb.content_margin_right = 26
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	plate.add_theme_stylebox_override("panel", sb)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.add_child(row)
	_cap = PanelContainer.new()
	_cap.custom_minimum_size = Vector2(46, 46)
	_cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cap.add_theme_stylebox_override("panel", key_cap_style())
	row.add_child(_cap)
	_cap_label = Label.new()
	_cap_label.text = key_text
	_cap_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_cap_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_cap_label.add_theme_color_override("font_color", Color(0.1, 0.07, 0.05))
	_cap_label.add_theme_color_override("font_outline_color", Color(0.95, 0.9, 0.75, 0.0))
	_cap_label.add_theme_constant_override("outline_size", 0)
	_cap_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	_cap_label.add_theme_font_size_override("font_size", 30)
	_cap_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cap.add_child(_cap_label)
	_label = Label.new()
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.add_theme_color_override("font_color", Color(1.0, 0.96, 0.84))
	_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 1))
	_label.add_theme_constant_override("outline_size", 6)
	_label.add_theme_font_size_override("font_size", GameSettings.font_px(PX))
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(_label)
	modulate.a = 0.0
	visible = false

## Raised cream key cap with a darker lower edge, like a physical key.
static func key_cap_style() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.9, 0.84, 0.68)
	sb.border_color = Color(0.45, 0.33, 0.18)
	sb.set_border_width_all(2)
	sb.border_width_bottom = 6
	sb.set_corner_radius_all(7)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 2
	sb.content_margin_bottom = 2
	return sb

## Show `text` (empty hides). `key` is the glyph on the cap.
func set_prompt(text: String, key := "E") -> void:
	_want = text != ""
	if _want:
		if _label.text != text:
			_label.text = text
		if _cap_label.text != key:
			_cap_label.text = key
		_label.add_theme_font_size_override("font_size", GameSettings.font_px(PX))

## Distance from the bottom edge to the prompt plate: a fixed share of the screen, or just above the subtitle plate
## when that is taller (the prompt never collides with the subtitles, the portrait or the HUD bars below them).
static func gap_for(viewport_h: float, subtitle_top_y: float) -> float:
	return maxf(viewport_h * 0.25, viewport_h - subtitle_top_y + 12.0)

func _plate_top() -> float:
	if is_inside_tree():
		for n in get_tree().get_nodes_in_group("narrator"):
			if n is Narrator and n.get_viewport() == get_viewport():
				return (n as Narrator).plate_top()
	return get_viewport_rect().size.y

func is_showing() -> bool:
	return _want

func _process(delta: float) -> void:
	_gap.custom_minimum_size.y = gap_for(get_viewport_rect().size.y, _plate_top())
	_alpha = move_toward(_alpha, 1.0 if _want else 0.0, delta * 8.0)
	modulate.a = _alpha
	visible = _alpha > 0.01
