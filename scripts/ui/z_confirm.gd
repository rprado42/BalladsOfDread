class_name ZConfirm
extends Control
## Small modal in the menu style: a question and two buttons (default = first). Esc / B answer "no".

signal answered(yes: bool)

var frame_box: PanelContainer
var title_label: Label
var text_label: Label
var yes_button: ZButton
var no_button: ZButton
var _done := false

func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var c := CenterContainer.new()
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(c)
	frame_box = PanelContainer.new()
	var sb := ZUI.box(Color(ZUI.PARCH, 0.97), ZUI.GOLD, 2, 4)
	for k in ["content_margin_left", "content_margin_right"]:
		sb.set(k, 34)
	sb.content_margin_top = 24
	sb.content_margin_bottom = 24
	sb.shadow_color = Color(0, 0, 0, 0.8)
	sb.shadow_size = 24
	frame_box.add_theme_stylebox_override("panel", sb)
	c.add_child(frame_box)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	v.custom_minimum_size = Vector2(620, 0)
	frame_box.add_child(v)
	title_label = Label.new()
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_label.add_theme_font_override("font", ZUI.title_font())
	title_label.add_theme_font_size_override("font_size", ZUI.font_size(30))
	title_label.add_theme_color_override("font_color", ZUI.GOLD_BRIGHT)
	v.add_child(title_label)
	text_label = Label.new()
	text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text_label.add_theme_font_size_override("font_size", ZUI.font_size(26))
	v.add_child(text_label)
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 20)
	v.add_child(h)
	yes_button = ZButton.new()
	yes_button.name = "Yes"
	yes_button.pressed.connect(_answer.bind(true))
	h.add_child(yes_button)
	no_button = ZButton.new()
	no_button.name = "No"
	no_button.pressed.connect(_answer.bind(false))
	h.add_child(no_button)

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.7))

func open(title: String, text: String, yes: String, no: String) -> void:
	title_label.text = title
	text_label.text = text
	yes_button.text = yes
	no_button.text = no
	visible = true
	yes_button.grab_focus()

func _answer(yes: bool) -> void:
	if _done:
		return
	_done = true
	visible = false
	answered.emit(yes)

func _unhandled_input(event: InputEvent) -> void:
	if _done or not is_visible_in_tree():
		return
	if event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"pause"):
		get_viewport().set_input_as_handled()
		ZUI.snd_back()
		_answer(false)
