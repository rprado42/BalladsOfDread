class_name ZSlider
extends ZRow
## Slider row: label, gold track with knob, and the value as text ("80%"). Mouse press/drag, arrows and stick.

signal value_changed(v: float)

var min_value := 0.0
var max_value := 1.0
var step := 0.05
var value := 0.5
var fmt: Callable = func(v: float) -> String: return "%d%%" % roundi(v * 100.0)
var _drag := false

func set_value_silent(v: float) -> void:
	value = clampf(snappedf(v, step), min_value, max_value)
	queue_redraw()

func _apply(v: float) -> void:
	var nv := clampf(snappedf(v, step), min_value, max_value)
	if is_equal_approx(nv, value):
		return
	value = nv
	ZUI.snd_move()
	value_changed.emit(value)
	queue_redraw()

func _track() -> Rect2:
	var x0 := size.x * 0.44
	return Rect2(x0, size.y * 0.5 - 5, size.x * 0.40 - 8, 10)

func _frac() -> float:
	return (value - min_value) / maxf(0.00001, max_value - min_value)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_drag = event.pressed
		if event.pressed:
			grab_focus()
			_from_x(event.position.x)
		accept_event()
	elif event is InputEventMouseMotion and _drag:
		_from_x(event.position.x)
		accept_event()
	elif event.is_action_pressed(&"ui_left"):
		_apply(value - step)
		accept_event()
	elif event.is_action_pressed(&"ui_right"):
		_apply(value + step)
		accept_event()

func _from_x(x: float) -> void:
	var t := _track()
	_apply(min_value + clampf((x - t.position.x) / t.size.x, 0.0, 1.0) * (max_value - min_value))

func _draw() -> void:
	_draw_row_back()
	var y := _draw_label()
	var t := _track()
	draw_rect(t, Color(0, 0, 0, 0.6))
	draw_rect(t, Color(ZUI.GOLD_DIM, 0.9), false, 1.0)
	var fill := Rect2(t.position, Vector2(t.size.x * _frac(), t.size.y))
	draw_rect(fill, Color(ZUI.GOLD, 0.85 if has_focus() else 0.6))
	var kx := t.position.x + t.size.x * _frac()
	ZUI.diamond(self, Vector2(kx, size.y * 0.5), 11.0 if has_focus() else 9.0, ZUI.GOLD_BRIGHT if has_focus() else ZUI.GOLD)
	ZUI.diamond(self, Vector2(kx, size.y * 0.5), 5.0, ZUI.PARCH_DEEP)
	_text_at(str(fmt.call(value)), t.end.x + 18, y, ZUI.TEXT, size.x - t.end.x - 24)
