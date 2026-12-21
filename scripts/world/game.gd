extends Node
## Session root: owns the current level (village or crypt), the narrator,
## pause menu and end screen. Routes level signals to scene changes.

const VILLAGE_SCENE := "res://scenes/village.tscn"
const CRYPT_SCENE := "res://scenes/crypt.tscn"
const GOAL_PX := 24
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
var _goal_label: Label
var _goal_panel: PanelContainer
var _reader: ReadPanel
var _idle := IdleHint.new()
var _journal_open := false
var _prompt: InteractPrompt

func _ready() -> void:
	GameSettings.load_settings()
	GameSettings.apply()
	_build_ui()
	narrator.line_started.connect(AudioManager.on_narrator_line)
	var intro := ChapterState.pending_intro
	ChapterState.pending_intro = false
	enter_village()
	if intro:
		_wake_up()
	_refresh_goal()
	ChapterState.journal.changed.connect(_refresh_goal)

## After the opening: the player wakes at dawn in the cottage.
func _wake_up() -> void:
	ChapterState.journal.record(&"woke")
	narrator.say(&"wake_1")
	_fade.color = Color(0, 0, 0, 1)
	_fade.modulate.a = 1.0
	var tw := create_tween()
	tw.tween_property(_fade, "modulate:a", 0.0, 3.0)
	tw.tween_callback(func() -> void: _fade.color = Color(0.4, 0, 0, 0.8))

func _refresh_goal() -> void:
	var o := ChapterState.journal.current_objective()
	_goal_label.text = "" if o == &"" else tr(Journal.objective_key(o))
	_goal_label.add_theme_font_size_override("font_size", GameSettings.font_px(GOAL_PX))
	_goal_panel.visible = o != &""
	_goal_panel.reset_size()

## The interaction prompt follows the player's focus target (hidden while paused, reading or ending).
func _update_prompt() -> void:
	var text := ""
	var key := "E"
	if not (_ending or _paused or _journal_open or _reader.visible or _end_root.visible) and is_instance_valid(level):
		var p := level.get_node_or_null("Player") as Player
		if p != null and p.sensor != null:
			text = InteractInfo.text_for(p.sensor.target, tr)
			if p.input_device == &"gamepad":
				key = "A"
	_prompt.set_prompt(text, key)

func _journal_text() -> String:
	var j := ChapterState.journal
	var out := ""
	var o := j.current_objective()
	if o != &"":
		out += "%s: %s\n\n" % [tr("journal_goal"), tr(Journal.objective_key(o))]
	var es := j.entries()
	if es.is_empty():
		out += tr("journal_empty")
	for e in es:
		out += "- %s\n\n" % tr(Journal.entry_key(e))
	return out

func open_journal() -> void:
	if _paused or _ending or _journal_open or _reader.visible or _end_root.visible:
		return
	_open_reader(tr("journal_title"), _journal_text(), tr("journal_close"))
	_journal_open = true

func _open_reader(title: String, body: String, footer: String) -> void:
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_reader.open_text(title, body, footer)

func _on_reader_closed() -> void:
	_journal_open = false
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _on_note_read(n: Note) -> void:
	if _reader.visible or _paused:
		return
	ChapterState.journal.record(StringName(n.note_id))
	_open_reader("", tr(n.text_key()), tr("note_close"))

func _process(delta: float) -> void:
	_update_prompt()
	if _ending or _paused or not is_instance_valid(level):
		return
	var g := level.get_node_or_null("Guidance") as Guidance
	if g == null:
		return
	var progress := ChapterState.journal.events.size() + ChapterState.collected.size() + ChapterState.crafted.size()
	var obj := ChapterState.journal.current_objective()
	if _idle.tick(delta, progress) and obj != &"":
		narrator.hint(StringName(Journal.hint_key(obj)))
	if _idle.cue_active and obj != &"":
		if g.target != obj:
			g.show_for(obj)
	elif g.is_showing():
		g.hide_cue()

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
	AudioManager.enter_level(&"crypt" if scene_path == CRYPT_SCENE else &"village")
	return level

func enter_village() -> void:
	_swap_level(VILLAGE_SCENE, func(v: Node) -> void:
		v.enter_crypt.connect(enter_crypt)
		v.player_died.connect(_on_player_died)
		v.note_read.connect(_on_note_read)
		v.clue_found.connect(func(id: StringName) -> void: narrator.hint(StringName("clue_" + str(id)))))

func enter_crypt() -> void:
	var crafted_before := ChapterState.crafted.size()
	ChapterState.craft_all()
	if ChapterState.crafted.size() > crafted_before:
		AudioManager.play_sfx(&"craft")
	ChapterState.checkpoint = &"CP_Crypt"
	_swap_level(CRYPT_SCENE, func(c: Node) -> void:
		c.items = ChapterState.crafted_items()
		c.narrator_hint.connect(narrator.hint)
		c.leave_requested.connect(enter_village)
		c.trap_won.connect(_on_trap_won))
	narrator.hint(&"crypt_enter")
	AudioManager.play_sfx(&"torch_ignite", null, -6.0)
	AudioManager.play_sfx(&"whisper", null, -10.0)

func _on_player_died() -> void:
	AudioManager.play_sfx(&"impact", null, -4.0)
	AudioManager.play_sfx(&"whisper", null, -8.0)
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
	if event.is_action_pressed(&"journal"):
		open_journal()
		get_viewport().set_input_as_handled()
		return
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
	add_child(PostFX.new())  # retro pixelation/grain, below the HUD layer
	_ui = CanvasLayer.new()
	_ui.layer = 10
	add_child(_ui)
	narrator = Narrator.new()
	_ui.add_child(narrator)
	_goal_panel = PanelContainer.new()  # HUD objective on a dark semi-opaque plate
	_goal_panel.position = Vector2(16, 14)
	_goal_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var gsb := Intro.subtitle_box()
	gsb.content_margin_top = 8
	gsb.content_margin_bottom = 8
	gsb.content_margin_left = 16
	gsb.content_margin_right = 16
	_goal_panel.add_theme_stylebox_override("panel", gsb)
	_ui.add_child(_goal_panel)
	_goal_label = Label.new()
	_goal_label.add_theme_font_size_override("font_size", GameSettings.font_px(GOAL_PX))
	_goal_label.add_theme_color_override("font_color", Color(1.0, 0.96, 0.84))
	_goal_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 1))
	_goal_label.add_theme_constant_override("outline_size", 6)
	_goal_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_goal_panel.add_child(_goal_label)
	_prompt = InteractPrompt.new()
	_ui.add_child(_prompt)
	_reader = ReadPanel.new()
	_reader.closed.connect(_on_reader_closed)
	_ui.add_child(_reader)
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
	var pause_panel := PanelContainer.new()
	center.add_child(pause_panel)
	_pause_box = VBoxContainer.new()
	_pause_box.custom_minimum_size = Vector2(320, 0)
	pause_panel.add_child(_pause_box)
	_pause_title = Label.new()
	_pause_title.theme_type_variation = &"SubtitleLabel"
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
	_end_title.theme_type_variation = &"SubtitleLabel"
	_end_title.add_theme_font_size_override("font_size", 32)
	ebox.add_child(_end_title)
	_end_btn = _mk_btn(ebox, _to_menu)

func _mk_btn(parent: Node, cb: Callable) -> Button:
	var b := Button.new()
	b.pressed.connect(cb)
	parent.add_child(b)
	return b
