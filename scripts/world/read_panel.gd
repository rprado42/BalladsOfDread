class_name ReadPanel
extends Control
## Full-screen reading overlay (notes, journal). Works while the tree is
## paused; closes with interact / cancel / pause / journal.

signal closed

var _title: Label
var _body: RichTextLabel
var _footer: Label

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false
	var bg := ColorRect.new()
	bg.color = Color(0, 0, 0, 0.82)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(640, 0)
	box.add_theme_constant_override("separation", 12)
	center.add_child(box)
	_title = Label.new()
	_title.add_theme_font_size_override("font_size", 28)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_title)
	_body = RichTextLabel.new()
	_body.bbcode_enabled = false
	_body.fit_content = true
	_body.scroll_active = false
	_body.custom_minimum_size = Vector2(640, 0)
	box.add_child(_body)
	_footer = Label.new()
	_footer.modulate.a = 0.6
	_footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_footer)

func open_text(title: String, body: String, footer: String) -> void:
	_title.text = title
	_body.text = body
	_footer.text = footer
	visible = true

func body_text() -> String:
	return _body.text

func close() -> void:
	if not visible:
		return
	visible = false
	closed.emit()

func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	for a in [&"interact", &"ui_cancel", &"pause", &"journal"]:
		if event.is_action_pressed(a):
			get_viewport().set_input_as_handled()
			close()
			return
