class_name ZTabs
extends HBoxContainer
## Tab strip along the top of a menu frame: glyph + label per tab, gold underline and glow on the current
## one. Q / E (gamepad LB / RB) and mouse clicks switch tabs; the owner connects `tab_selected`.

signal tab_selected(index: int)

var current := 0
var _tabs: Array[Control] = []

func _init() -> void:
	alignment = BoxContainer.ALIGNMENT_CENTER
	add_theme_constant_override("separation", 10)

## tabs: [{glyph, text}, ...]
func setup(tabs: Array) -> void:
	for c in get_children():
		c.queue_free()
	_tabs.clear()
	for i in tabs.size():
		var t := ZTab.new()
		t.glyph = tabs[i].glyph
		t.text_key = tabs[i].text
		t.pressed_cb = func() -> void: select(i)
		add_child(t)
		_tabs.append(t)
	select(0, false)

func retranslate(texts: Array) -> void:
	for i in _tabs.size():
		_tabs[i].text = texts[i]
		_tabs[i].update_minimum_size()
		_tabs[i].queue_redraw()

func select(i: int, emit := true) -> void:
	var n := _tabs.size()
	if n == 0:
		return
	current = posmod(i, n)
	for j in n:
		_tabs[j].active = j == current
		_tabs[j].queue_redraw()
	if emit:
		ZUI.snd_confirm()
		tab_selected.emit(current)

func step(d: int) -> void:
	select(current + d)

## Handles inv_tab_prev / inv_tab_next. Returns true when consumed.
func handle_input(event: InputEvent) -> bool:
	if event.is_action_pressed(&"inv_tab_prev"):
		step(-1)
		return true
	if event.is_action_pressed(&"inv_tab_next"):
		step(1)
		return true
	return false

class ZTab extends Control:
	var glyph: StringName
	var text_key := ""
	var text := ""
	var active := false
	var pressed_cb: Callable
	var _hover := false

	func _init() -> void:
		focus_mode = Control.FOCUS_NONE
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	func _ready() -> void:
		mouse_entered.connect(func() -> void:
			_hover = true
			queue_redraw())
		mouse_exited.connect(func() -> void:
			_hover = false
			queue_redraw())

	func _get_minimum_size() -> Vector2:
		var f := get_theme_font("font", "Label")
		var fs := ZUI.font_size(24)
		return Vector2(58 + f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 22, 52)

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			pressed_cb.call()
			accept_event()

	func _draw() -> void:
		var col := ZUI.GOLD_BRIGHT if active else (ZUI.GOLD if _hover else ZUI.TEXT_DIM)
		if active:
			draw_rect(Rect2(Vector2.ZERO, size), Color(0.3, 0.22, 0.09, 0.7))
			draw_rect(Rect2(Vector2(0, size.y - 4), Vector2(size.x, 4)), ZUI.GOLD_BRIGHT)
			draw_rect(Rect2(Vector2.ZERO, size), Color(ZUI.GOLD, 0.8), false, 1.5)
		elif _hover:
			draw_rect(Rect2(Vector2.ZERO, size), Color(0.2, 0.15, 0.06, 0.5))
		ZUI.glyph(self, glyph, Vector2(30, size.y * 0.5 - 1), 13.0, col)
		var f := get_theme_font("font", "Label")
		var fs := ZUI.font_size(24)
		var y := size.y * 0.5 + f.get_ascent(fs) * 0.5 - f.get_descent(fs) * 0.5
		draw_string_outline(f, Vector2(54, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 4, Color(0, 0, 0, 0.9))
		draw_string(f, Vector2(54, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
