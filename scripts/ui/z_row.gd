class_name ZRow
extends Control
## Base of the option rows (ZSlider, ZChoice): label on the left, control on the right, pulsing gold
## highlight when focused. Hover focuses; arrow keys / stick change the value (see subclasses).

signal activated

var label_text := ""
var hint_text := ""  # shown by the owner in the footer while focused
var _t := 0.0

func _init() -> void:
	focus_mode = Control.FOCUS_ALL
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	custom_minimum_size = Vector2(0, ZUI.font_size(26) + 26)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL

func _ready() -> void:
	mouse_entered.connect(func() -> void:
		if not has_focus():
			grab_focus())
	focus_entered.connect(func() -> void:
		_t = 0.0
		ZUI.snd_move()
		queue_redraw())
	focus_exited.connect(queue_redraw)

func _process(delta: float) -> void:
	if has_focus():
		_t += delta
		queue_redraw()

func _font() -> Font:
	return get_theme_font("font", "Label")

func _fs() -> int:
	return ZUI.font_size(26)

func _draw_row_back() -> void:
	var r := Rect2(Vector2.ZERO, size)
	if has_focus():
		var a := 0.55 + 0.45 * sin(_t * 5.0)
		draw_rect(r, Color(0.28, 0.2, 0.08, 0.7))
		draw_rect(r, Color(ZUI.GOLD_BRIGHT, a), false, 2.0)
		ZUI.diamond(self, Vector2(-9, size.y * 0.5), 5.0, Color(ZUI.GOLD_BRIGHT, a))
	else:
		draw_rect(r, Color(0, 0, 0, 0.22))
		draw_line(Vector2(0, size.y - 1), Vector2(size.x, size.y - 1), Color(ZUI.GOLD_DIM, 0.5), 1.0)

func _draw_label() -> float:
	var f := _font()
	var col := ZUI.GOLD_BRIGHT if has_focus() else ZUI.TEXT
	var y := size.y * 0.5 + f.get_ascent(_fs()) * 0.5 - f.get_descent(_fs()) * 0.5
	draw_string_outline(f, Vector2(16, y), label_text, HORIZONTAL_ALIGNMENT_LEFT, size.x * 0.4, _fs(), 4, Color(0, 0, 0, 0.9))
	draw_string(f, Vector2(16, y), label_text, HORIZONTAL_ALIGNMENT_LEFT, size.x * 0.4, _fs(), col)
	return y

func _text_at(txt: String, x: float, y: float, col: Color, width := -1.0, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	var f := _font()
	draw_string_outline(f, Vector2(x, y), txt, align, width, _fs(), 4, Color(0, 0, 0, 0.9))
	draw_string(f, Vector2(x, y), txt, align, width, _fs(), col)
