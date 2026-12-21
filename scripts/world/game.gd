extends Node
## Session root: owns the current level (village or crypt), the narrator,
## pause menu and end screen. Routes level signals to scene changes.

const VILLAGE_SCENE := "res://scenes/village.tscn"
const CRYPT_SCENE := "res://scenes/crypt.tscn"
const MENU_SCENE := "res://scenes/main_menu.tscn"

var level: Node
var narrator: Narrator
var _ui: CanvasLayer
var _pause_root: Control
var _pause_box: VBoxContainer
var _pause_title: Label
var _btns := {}
var _opts: OptionsMenu
var _fade: ColorRect
var _end_root: Control
var _end_title: Label
var _end_btn: Button
var _paused := false
var _ending := false

func _ready() -> void:
	GameSettings.load_settings()
	GameSettings.apply()
	_build_ui()
	var intro := ChapterState.pending_intro
	ChapterState.pending_intro = false
	enter_village()
	if intro:
		narrator.play_intro()

# ---------- levels ----------
func _swap_level(scene_path: String, setup: Callable = Callable()) -> Node:
	if level != null:
		level.queue_free()
		remove_child(level)
	level = (load(scene_path) as PackedScene).instantiate()
	if setup.is_valid():
		setup.call(level)  # before add_child: Crypt.items must be set before use
	add_child(level)
	var p := level.get_node_or_null("Player") as Player
	if p != null:
		GameSettings.apply_to_player(p)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	return level

func enter_village() -> void:
	_swap_level(VILLAGE_SCENE, func(v: Node) -> void:
		v.enter_crypt.connect(enter_crypt)
		v.player_died.connect(_on_player_died)
		v.clue_found.connect(func(id: StringName) -> void: narrator.hint(StringName("clue_" + str(id)))))

func enter_crypt() -> void:
	ChapterState.craft_all()
	ChapterState.checkpoint = &"CP_Crypt"
	_swap_level(CRYPT_SCENE, func(c: Node) -> void:
		c.items = ChapterState.crafted_items()
		c.narrator_hint.connect(narrator.hint)
		c.leave_requested.connect(enter_village)
		c.trap_won.connect(_on_trap_won))
	narrator.hint(&"crypt_enter")

func _on_player_died() -> void:
	narrator.hint(&"death_hint")
	_fade.modulate.a = 1.0
	create_tween().tween_property(_fade, "modulate:a", 0.0, 1.2)

func _on_trap_won() -> void:
	_ending = true
	ChapterState.completed = true
	narrator.finished.connect(_show_end, CONNECT_ONE_SHOT)
	narrator.play_ending_and_song()

func _show_end() -> void:
	_end_title.text = tr("end_title")
	_end_btn.text = tr("end_back")
	_end_root.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_end_btn.grab_focus()

# ---------- pause ----------
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"pause") and not _end_root.visible:
		set_paused(not _paused)
		get_viewport().set_input_as_handled()

func set_paused(on: bool) -> void:
	_paused = on
	get_tree().paused = on
	_pause_root.visible = on
	if on:
		_retranslate_pause()
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		_btns.resume.grab_focus()
	else:
		if _opts != null:
			_opts.queue_free()
			_opts = null
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _retranslate_pause() -> void:
	_pause_title.text = tr("pause_title")
	_btns.resume.text = tr("pause_resume")
	_btns.save.text = tr("pause_save")
	_btns.options.text = tr("menu_options")
	_btns.menu.text = tr("pause_menu")

func _on_save() -> void:
	ChapterState.save()
	narrator.hint(&"pause_saved")

func _on_options() -> void:
	_opts = OptionsMenu.new()
	_opts.process_mode = Node.PROCESS_MODE_ALWAYS
	_opts.closed.connect(func() -> void:
		_opts.queue_free()
		_opts = null
		_retranslate_pause()
		var p := level.get_node_or_null("Player") as Player
		if p != null:
			GameSettings.apply_to_player(p))
	_pause_root.add_child(_opts)

func _to_menu() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(MENU_SCENE)

# ---------- ui ----------
func _build_ui() -> void:
	_ui = CanvasLayer.new()
	_ui.layer = 10
	add_child(_ui)
	narrator = Narrator.new()
	_ui.add_child(narrator)
	_fade = ColorRect.new()
	_fade.color = Color(0.4, 0, 0, 0.8)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.modulate.a = 0.0
	_ui.add_child(_fade)
	_pause_root = Control.new()
	_pause_root.process_mode = Node.PROCESS_MODE_ALWAYS
	_pause_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause_root.visible = false
	_ui.add_child(_pause_root)
	var bg := ColorRect.new()
	bg.color = Color(0, 0, 0, 0.75)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause_root.add_child(bg)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause_root.add_child(center)
	_pause_box = VBoxContainer.new()
	_pause_box.custom_minimum_size = Vector2(320, 0)
	center.add_child(_pause_box)
	_pause_title = Label.new()
	_pause_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pause_box.add_child(_pause_title)
	_btns.resume = _mk_btn(_pause_box, func() -> void: set_paused(false))
	_btns.save = _mk_btn(_pause_box, _on_save)
	_btns.options = _mk_btn(_pause_box, _on_options)
	_btns.menu = _mk_btn(_pause_box, _to_menu)
	_end_root = Control.new()
	_end_root.process_mode = Node.PROCESS_MODE_ALWAYS
	_end_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_end_root.visible = false
	_ui.add_child(_end_root)
	var ebg := ColorRect.new()
	ebg.color = Color(0, 0, 0, 0.95)
	ebg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_end_root.add_child(ebg)
	var ec := CenterContainer.new()
	ec.set_anchors_preset(Control.PRESET_FULL_RECT)
	_end_root.add_child(ec)
	var ebox := VBoxContainer.new()
	ec.add_child(ebox)
	_end_title = Label.new()
	_end_title.add_theme_font_size_override("font_size", 28)
	ebox.add_child(_end_title)
	_end_btn = _mk_btn(ebox, _to_menu)

func _mk_btn(parent: Node, cb: Callable) -> Button:
	var b := Button.new()
	b.pressed.connect(cb)
	parent.add_child(b)
	return b
