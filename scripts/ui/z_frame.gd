class_name ZFrame
extends Control
## Full-screen menu frame: dimmed backdrop, dark parchment plate with a double gold border and corner
## ornaments, Cinzel title, optional tab strip, body area, key-hint footer and a Close / Back button.
## Used by the options, pause and inventory screens so they share one look.

signal close_pressed

const PAD_X := 64.0
const PAD_TOP := 34.0
const PAD_BOTTOM := 30.0

var title_label: Label
var tabs: ZTabs
var body: MarginContainer
var hint_label: Label
var close_button: ZButton
var _footer: HBoxContainer
var _col: VBoxContainer

func _init(with_tabs := false) -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP  # the menu eats clicks: nothing behind it reacts
	var m := MarginContainer.new()
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	m.add_theme_constant_override("margin_left", int(PAD_X + 28))
	m.add_theme_constant_override("margin_right", int(PAD_X + 28))
	m.add_theme_constant_override("margin_top", int(PAD_TOP + 8))
	m.add_theme_constant_override("margin_bottom", int(PAD_BOTTOM + 8))
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(m)
	_col = VBoxContainer.new()
	_col.add_theme_constant_override("separation", 6)
	_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_child(_col)
	title_label = Label.new()
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_label.add_theme_font_override("font", ZUI.title_font())
	title_label.add_theme_font_size_override("font_size", ZUI.font_size(32 if with_tabs else 36))
	title_label.add_theme_color_override("font_color", ZUI.GOLD_BRIGHT)
	title_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 1))
	title_label.add_theme_constant_override("outline_size", 8)
	title_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	title_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_col.add_child(title_label)
	if with_tabs:
		tabs = ZTabs.new()
		_col.add_child(tabs)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 8)
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_col.add_child(gap)
	body = MarginContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_col.add_child(body)
	_footer = HBoxContainer.new()
	_footer.add_theme_constant_override("separation", 20)
	_footer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_col.add_child(_footer)
	hint_label = Label.new()
	hint_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint_label.add_theme_font_size_override("font_size", 20)  # key hints stay small so they never push the buttons off the frame
	hint_label.add_theme_color_override("font_color", ZUI.TEXT_DIM)
	hint_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_footer.add_child(hint_label)
	close_button = ZButton.new()
	close_button.name = "CloseButton"
	close_button.glyph_kind = &"close"
	close_button.pressed.connect(func() -> void: close_pressed.emit())
	_footer.add_child(close_button)

func _ready() -> void:
	title_label.item_rect_changed.connect(queue_redraw)
	visibility_changed.connect(queue_redraw)
	await get_tree().process_frame  # the layout is final after one frame: redraw the flourish under it
	queue_redraw()

func plate_rect() -> Rect2:
	return Rect2(Vector2(PAD_X, PAD_TOP), size - Vector2(PAD_X * 2.0, PAD_TOP + PAD_BOTTOM))

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.0, 0.0, 0.0, 0.93))
	var r := plate_rect()
	draw_rect(r, ZUI.PARCH)
	# vertical vignette: lighter in the middle, like candle-lit parchment
	var steps := 24
	for i in steps:
		var t := float(i) / steps
		var a := 0.22 * sin(t * PI)
		draw_rect(Rect2(r.position + Vector2(0, t * r.size.y), Vector2(r.size.x, r.size.y / steps + 1)), Color(ZUI.PARCH_LIGHT, a))
	draw_texture_rect(ZUI.grain(), r, true, Color(1, 1, 1, 0.07))
	ZUI.ornate_border(self, r)
	var tr := title_label.get_global_rect()
	if tabs == null:
		ZUI.flourish(self, tr.end.y - global_position.y + 6.0, r.position.x + 80, r.end.x - 80)
	else:
		var tb := tabs.get_global_rect()
		draw_line(Vector2(r.position.x + 20, tb.end.y - global_position.y + 2), Vector2(r.end.x - 20, tb.end.y - global_position.y + 2), Color(ZUI.GOLD, 0.7), 1.5)

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		queue_redraw()

func set_close_text(t: String) -> void:
	close_button.text = t
