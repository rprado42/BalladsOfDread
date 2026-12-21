class_name ZChoice
extends ZRow
## Choice row: label and "< value >" (languages, On/Off, Normal/Large). Arrows / click cycle the value.

signal selected_changed(index: int)

var options: Array[String] = []
var selected := 0
var wrap := true

func set_options(opts: Array[String]) -> void:
	options = opts
	selected = clampi(selected, 0, maxi(0, opts.size() - 1))
	queue_redraw()

func select(i: int, emit := true) -> void:
	if options.is_empty():
		return
	var n := options.size()
	var ni := posmod(i, n) if wrap else clampi(i, 0, n - 1)
	if ni == selected:
		return
	selected = ni
	ZUI.snd_move()
	if emit:
		selected_changed.emit(selected)
	queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		grab_focus()
		select(selected + (-1 if event.position.x < size.x * 0.62 else 1))
		accept_event()
	elif event.is_action_pressed(&"ui_left"):
		select(selected - 1)
		accept_event()
	elif event.is_action_pressed(&"ui_right") or event.is_action_pressed(&"ui_accept"):
		select(selected + 1)
		accept_event()

func _draw() -> void:
	_draw_row_back()
	var y := _draw_label()
	var f := _font()
	var txt := options[selected] if selected < options.size() else ""
	var cx := size.x * 0.62
	var col := ZUI.GOLD_BRIGHT if has_focus() else ZUI.TEXT
	_text_at(txt, cx - 120, y, col, 240, HORIZONTAL_ALIGNMENT_CENTER)
	var a := ZUI.GOLD_BRIGHT if has_focus() else ZUI.GOLD_DIM
	var h := 10.0
	draw_colored_polygon(PackedVector2Array([Vector2(cx - 140, size.y * 0.5), Vector2(cx - 140 + h, size.y * 0.5 - h), Vector2(cx - 140 + h, size.y * 0.5 + h)]), a)
	draw_colored_polygon(PackedVector2Array([Vector2(cx + 140, size.y * 0.5), Vector2(cx + 140 - h, size.y * 0.5 - h), Vector2(cx + 140 - h, size.y * 0.5 + h)]), a)
