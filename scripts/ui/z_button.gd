class_name ZButton
extends Button
## Menu button in the dark-parchment / gold style: optional vector glyph, glowing pulsing cursor when
## focused (hover and keyboard / gamepad focus look the same), tick sound on focus, confirm sound on press.

@export var glyph_kind: StringName = &""
var align_left := true
var _t := 0.0

func _init() -> void:
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	alignment = HORIZONTAL_ALIGNMENT_LEFT
	add_theme_stylebox_override("normal", ZUI.box(Color(0.0, 0.0, 0.0, 0.28), Color(ZUI.GOLD_DIM, 0.55), 1))
	add_theme_stylebox_override("hover", ZUI.glow_box(Color(0.30, 0.22, 0.09, 0.85), ZUI.GOLD_BRIGHT, 2, 0.28))
	add_theme_stylebox_override("focus", ZUI.glow_box(Color(0.30, 0.22, 0.09, 0.85), ZUI.GOLD_BRIGHT, 2, 0.28))
	add_theme_stylebox_override("pressed", ZUI.glow_box(Color(0.42, 0.3, 0.1, 0.95), ZUI.GOLD_BRIGHT, 2, 0.4))
	add_theme_stylebox_override("disabled", ZUI.box(Color(0, 0, 0, 0.2), Color(ZUI.GOLD_DIM, 0.25), 1))
	for st in ["normal", "hover", "focus", "pressed", "disabled"]:
		var sb: StyleBoxFlat = get_theme_stylebox(st)
		sb.content_margin_left = 20
		sb.content_margin_right = 20
		sb.content_margin_top = 8
		sb.content_margin_bottom = 8
	add_theme_color_override("font_color", ZUI.TEXT)
	add_theme_color_override("font_hover_color", ZUI.GOLD_BRIGHT)
	add_theme_color_override("font_focus_color", ZUI.GOLD_BRIGHT)
	add_theme_color_override("font_pressed_color", Color.WHITE)
	add_theme_color_override("font_disabled_color", ZUI.TEXT_DIM)
	add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	add_theme_constant_override("outline_size", 4)

func _ready() -> void:
	add_theme_font_size_override("font_size", ZUI.font_size(28))
	if glyph_kind != &"":
		add_theme_constant_override("h_separation", 12)
		for st in ["normal", "hover", "focus", "pressed", "disabled"]:
			(get_theme_stylebox(st) as StyleBoxFlat).content_margin_left = 62
	mouse_entered.connect(func() -> void:
		if not disabled and not has_focus():
			grab_focus())
	focus_entered.connect(func() -> void:
		_t = 0.0
		ZUI.snd_move())
	pressed.connect(ZUI.snd_confirm)

func _process(delta: float) -> void:
	if has_focus():
		_t += delta
		queue_redraw()

func _draw() -> void:
	var col := ZUI.GOLD_BRIGHT if (has_focus() or is_hovered()) else (ZUI.TEXT_DIM if disabled else ZUI.GOLD)
	if glyph_kind != &"":
		ZUI.glyph(self, glyph_kind, Vector2(34, size.y * 0.5), minf(size.y * 0.3, 16.0), col)
	if has_focus():
		var a := 0.55 + 0.45 * sin(_t * 5.0)
		var c := Color(ZUI.GOLD_BRIGHT.r, ZUI.GOLD_BRIGHT.g, ZUI.GOLD_BRIGHT.b, a)
		draw_rect(Rect2(Vector2.ZERO, size).grow(2), c, false, 2.0)
		ZUI.diamond(self, Vector2(-9, size.y * 0.5), 5.0, c)
