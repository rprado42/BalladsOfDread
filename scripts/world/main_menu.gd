extends Control
## Main menu: New Game, Continue (only with a valid save), Options, Quit.

const GAME_SCENE := "res://scenes/game.tscn"
const INTRO_SCENE := "res://scenes/intro.tscn"

var _title: Label
var _new: Button
var _continue: Button
var _options: Button
var _quit: Button
var _opts: OptionsMenu

func _ready() -> void:
	GameSettings.load_settings()
	GameSettings.apply()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.03, 0.02, 0.03)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(360, 0)
	box.add_theme_constant_override("separation", 10)
	center.add_child(box)
	_title = Label.new()
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_font_size_override("font_size", 32)
	box.add_child(_title)
	_new = _button(box, _on_new)
	_continue = _button(box, _on_continue)
	_options = _button(box, _on_options)
	_quit = _button(box, func(): get_tree().quit())
	_retranslate()
	_new.grab_focus()

func _button(parent: Node, cb: Callable) -> Button:
	var b := Button.new()
	b.pressed.connect(cb)
	parent.add_child(b)
	return b

func _retranslate() -> void:
	_title.text = tr("menu_title")
	_new.text = tr("menu_new")
	_continue.text = tr("menu_continue")
	_continue.disabled = not ChapterState.has_save()
	_options.text = tr("menu_options")
	_quit.text = tr("menu_quit")

func _on_new() -> void:
	ChapterState.reset()
	ChapterState.pending_intro = true  # Game wakes the player after the intro
	get_tree().change_scene_to_file(INTRO_SCENE)

func _on_continue() -> void:
	if ChapterState.load_game():
		ChapterState.pending_intro = false
		get_tree().change_scene_to_file(GAME_SCENE)
	else:
		_continue.disabled = true

func _on_options() -> void:
	_opts = OptionsMenu.new()
	_opts.closed.connect(func():
		_opts.queue_free()
		_retranslate()
		_options.grab_focus())
	add_child(_opts)
