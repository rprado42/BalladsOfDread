class_name ReadPanel
extends Control
## Full-screen reading overlay (notes, journal). Works while the tree is
## paused; closes with interact / cancel / pause / journal.

signal closed

var _title: Label
var _body: RichTextLabel
var _footer: Label
var _close_btn: Button
var _opened_frame := -1  # the key press that opened the panel (E on a note) is still travelling through _unhandled_input: it must not close it again

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	var bg := ColorRect.new()
	bg.color = Color(0, 0, 0, 0.82)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	panel.theme_type_variation = &"ParchmentPanel"  # Kenney parchment plate
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(640, 0)
	box.add_theme_constant_override("separation", 12)
	panel.add_child(box)
	_title = Label.new()
	_title.theme_type_variation = &"ParchmentLabel"
	_title.add_theme_font_size_override("font_size", GameSettings.font_px(34))
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_title)
	_body = RichTextLabel.new()
	_body.bbcode_enabled = false
	_body.fit_content = true
	_body.scroll_active = false
	_body.custom_minimum_size = Vector2(640, 0)
	_body.add_theme_color_override("default_color", Color(0.12, 0.07, 0.03))
	box.add_child(_body)
	_footer = Label.new()
	_footer.theme_type_variation = &"ParchmentLabel"
	_footer.modulate.a = 0.8
	_footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_footer)
	_close_btn = Button.new()
	_close_btn.name = "CloseButton"
	_close_btn.text = tr("ui_close")
	_close_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_close_btn.pressed.connect(close)
	box.add_child(_close_btn)

func open_text(title: String, body: String, footer: String) -> void:
	_title.text = title
	_title.add_theme_font_size_override("font_size", GameSettings.font_px(34))
	_body.add_theme_font_size_override("normal_font_size", GameSettings.font_px(26))
	_close_btn.text = tr("ui_close")
	_body.text = body
	_footer.text = footer
	visible = true
	_opened_frame = Engine.get_process_frames()
	_close_btn.grab_focus()

func body_text() -> String:
	return _body.text

func close() -> void:
	if not visible:
		return
	visible = false
	closed.emit()

func _unhandled_input(event: InputEvent) -> void:
	if not visible or Engine.get_process_frames() == _opened_frame:
		return
	for a in [&"interact", &"ui_cancel", &"pause", &"journal"]:
		if event.is_action_pressed(a):
			get_viewport().set_input_as_handled()
			close()
			return
