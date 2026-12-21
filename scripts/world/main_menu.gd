extends Control
## Main menu: New Game, Continue (only with a valid save), Options, Quit.

const GAME_SCENE := "res://scenes/game.tscn"
const INTRO_SCENE := "res://scenes/intro.tscn"

const VERSION := "v0.4"
const BACKDROP := preload("res://scenes/menu_backdrop.tscn")

var _title: Label
var _subtitle: Label
var _new: Button
var _continue: Button
var _options: Button
var _quit: Button
var _opts: OptionsMenu

func _ready() -> void:
	GameSettings.load_settings()
	GameSettings.apply()
	GameSettings.apply_window()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	AudioManager.reset_session()
	AudioManager.enter_level(&"menu")
	set_anchors_preset(Control.PRESET_FULL_RECT)
	# fogged night village behind the UI (3D renders in the root viewport under the canvas)
	add_child(BACKDROP.instantiate())
	add_child(PostFX.new())
	var shade := ColorRect.new()  # darkens the left side so the title reads
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var grad := Gradient.new()
	grad.set_color(0, Color(0, 0, 0, 0.78))
	grad.set_color(1, Color(0, 0, 0, 0.0))
	var gt := GradientTexture2D.new()
	gt.gradient = grad
	gt.fill_from = Vector2(0, 0.5)
	gt.fill_to = Vector2(0.75, 0.5)
	var shade_tex := TextureRect.new()
	shade_tex.texture = gt
	shade_tex.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade_tex.stretch_mode = TextureRect.STRETCH_SCALE
	shade_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade_tex)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 72)
	margin.add_theme_constant_override("margin_top", 56)
	margin.add_theme_constant_override("margin_bottom", 40)
	add_child(margin)
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_BEGIN
	margin.add_child(col)
	_title = Label.new()
	_title.theme_type_variation = &"TitleLabel"
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_title.custom_minimum_size = Vector2(640, 0)
	col.add_child(_title)
	_subtitle = Label.new()
	_subtitle.theme_type_variation = &"SubtitleLabel"
	col.add_child(_subtitle)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 48)
	col.add_child(gap)
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(340, 0)
	box.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	box.add_theme_constant_override("separation", 6)
	col.add_child(box)
	var fill := Control.new()
	fill.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(fill)
	var credit := Label.new()
	credit.text = "Art: Quaternius, Kenney (CC0). Fonts: Alegreya, Cinzel (OFL).  -  %s" % VERSION
	credit.modulate.a = 0.8
	col.add_child(credit)
	_fade_in()
	_new = _button(box, _on_new)
	_continue = _button(box, _on_continue)
	_options = _button(box, _on_options)
	_quit = _button(box, func(): get_tree().quit())
	_retranslate()
	_new.grab_focus()

func _fade_in() -> void:
	var black := ColorRect.new()
	black.color = Color.BLACK
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(black)
	var tw := create_tween()
	tw.tween_property(black, "color:a", 0.0, 1.8)
	tw.tween_callback(black.queue_free)

func _button(parent: Node, cb: Callable) -> Button:
	var b := Button.new()
	b.pressed.connect(cb)
	b.mouse_entered.connect(func() -> void:  # hover = focus highlight
		if not b.disabled:
			b.grab_focus())
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	parent.add_child(b)
	return b

func _retranslate() -> void:
	_title.text = tr("menu_title")
	_subtitle.text = tr("menu_subtitle")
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
