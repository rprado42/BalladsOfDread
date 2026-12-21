extends Node
## Session root: owns the current level (village or crypt), the narrator,
## pause menu and end screen. Routes level signals to scene changes.

const VILLAGE_SCENE := "res://scenes/village.tscn"
const CRYPT_SCENE := "res://scenes/crypt.tscn"
const GOAL_PX := 24
const GOAL_MAX_W := 620.0
const MENU_SCENE := "res://scenes/main_menu.tscn"

var level: Node
var narrator: Narrator
var _ui: CanvasLayer
var _pause: PauseMenu
var _opts: OptionsMenu
var _inv: InventoryScreen
var _hud: HudBars
var _combat_hud: CombatHud
var _flash: HurtFlash
var _toasts: Toasts
var _confirm: ZConfirm
var _inv_open := false
var _confirm_open := false
var _return_to_pause := false  # a sub-screen (inventory / journal) was opened from the pause menu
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
var _action_bar: ActionBar  # progress of a search / door barricade (v0.6)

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
	var f := _goal_label.get_theme_font("font")
	var wide := f.get_string_size(_goal_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, GameSettings.font_px(GOAL_PX)).x > GOAL_MAX_W
	_goal_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if wide else TextServer.AUTOWRAP_OFF
	_goal_label.custom_minimum_size.x = GOAL_MAX_W if wide else 0.0  # long goals wrap instead of running under the toasts
	_goal_panel.reset_size()

## The interaction prompt follows the player's focus target (hidden while paused, reading or ending).
func _update_prompt() -> void:
	var text := ""
	var key := "E"
	if not (_ending or _paused or _journal_open or _inv_open or _confirm_open or _opts != null or _reader.visible or _end_root.visible) and is_instance_valid(level):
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
	if _paused or _ending or _journal_open or _inv_open or _confirm_open or _opts != null or _reader.visible or _end_root.visible:
		return
	_open_reader(tr("journal_title"), _journal_text(), tr("journal_close"))
	_journal_open = true

func _open_reader(title: String, body: String, footer: String) -> void:
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_reader.open_text(title, body, footer)
	_sync_hud()

func _on_reader_closed() -> void:
	_journal_open = false
	_sync_hud()
	if _return_to_pause:
		_return_to_pause = false
		_show_pause()
		return
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

## Backpack (I / Tab / Select): pauses the game while open.
func open_inventory() -> void:
	if _inv_open or _ending or _journal_open or _confirm_open or _opts != null or _reader.visible or _end_root.visible:
		return
	_inv = InventoryScreen.new()
	_inv.closed.connect(_on_inventory_closed)
	_ui.add_child(_inv)
	_inv_open = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_sync_hud()

func _on_inventory_closed() -> void:
	if _inv != null:
		_inv.queue_free()
		_inv = null
	_inv_open = false
	_sync_hud()
	if _return_to_pause:
		_return_to_pause = false
		_show_pause()
		return
	if not _paused:
		get_tree().paused = false
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _on_note_read(n: Note) -> void:
	if _reader.visible or _paused:
		return
	ChapterState.journal.record(StringName(n.note_id))
	_open_reader("", tr(n.text_key()), tr("note_close"))

## The bars and the goal plate give way to full-screen menus.
func _sync_hud() -> void:
	var menus := _paused or _inv_open or _confirm_open or _opts != null or _journal_open or _reader.visible or _end_root.visible
	_hud.visible = not menus
	_combat_hud.visible = not menus
	_goal_panel.modulate.a = 0.0 if menus else 1.0

func _process(delta: float) -> void:
	_update_prompt()
	_sync_hud()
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
		p.hurt.connect(_on_player_hurt)
		_bind_combat(p)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	AudioManager.enter_level(&"crypt" if scene_path == CRYPT_SCENE else &"village")
	return level

func enter_village() -> void:
	_swap_level(VILLAGE_SCENE, func(v: Node) -> void:
		v.enter_crypt.connect(enter_crypt)
		v.player_died.connect(_on_player_died)
		v.note_read.connect(_on_note_read)
		v.item_stored.connect(func(id: StringName) -> void: _toasts.push(tr("toast_picked") % tr(ItemDefs.name_key(id))))
		v.backpack_full.connect(func(_id: StringName) -> void:
			_toasts.push(tr("toast_full"), Color(1.0, 0.55, 0.45))
			ZUI.snd_denied())
		v.clue_found.connect(func(id: StringName) -> void:
			narrator.hint(StringName("clue_" + str(id)))
			_toasts.push(tr("toast_clue_added")))
		v.puzzle_failed.connect(func(pz: StringName, fails: int) -> void:
			_toasts.push(tr("toast_puzzle_wrong"), Color(1.0, 0.55, 0.45))
			var hint_key := "puzzle_hint_" + str(pz)
			if fails >= 2:
				_toasts.push(tr(hint_key)))
		v.puzzle_solved.connect(func(_pz: StringName) -> void: _toasts.push(tr("toast_puzzle_solved")))
		v.action_progress.connect(func(f: float, text: String) -> void: _action_bar.set_progress(f, text))
		v.search_done.connect(func(s: Node, out: StringName) -> void:
			if out == &"nothing":
				_toasts.push(tr(s.empty_line_key())))
		v.search_note.connect(func(s: Node) -> void: _open_reader("", tr(s.text_key), tr("note_close")))
		v.door_barred.connect(func(_d: Node, b: bool) -> void: _toasts.push(tr("toast_door_barred" if b else "toast_door_unbarred"))))

func enter_crypt() -> void:
	ChapterState.checkpoint = &"CP_Crypt"
	_swap_level(CRYPT_SCENE, func(c: Node) -> void:
		c.items = ChapterState.crafted_items()  # what the player crafted in the backpack
		c.items_provider = ChapterState.crafted_items
		c.autocraft_provider = ChapterState.autocraft_offer
		c.autocraft_offered.connect(_on_autocraft_offered.bind(c))
		c.narrator_hint.connect(narrator.hint)
		c.leave_requested.connect(enter_village)
		c.trap_won.connect(_on_trap_won))
	narrator.hint(&"crypt_enter")
	AudioManager.play_sfx(&"torch_ignite", null, -6.0)
	AudioManager.play_sfx(&"whisper", null, -10.0)

## Altar fallback: materials in the pack that were never crafted -> offer to craft them now.
func _on_autocraft_offered(recipes: Array, crypt: Node) -> void:
	var names: Array[String] = []
	for r in recipes:
		names.append(tr(ItemDefs.name_key(r)))
	_confirm_open = true
	_sync_hud()
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_confirm.open(tr("autocraft_title"), tr("autocraft_text") % ", ".join(names), tr("autocraft_yes"), tr("autocraft_no"))
	_confirm.answered.connect(func(yes: bool) -> void:
		_confirm_open = false
		_sync_hud()
		get_tree().paused = false
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		if yes:
			ChapterState.craft_all()
			AudioManager.play_sfx(&"craft")
		if is_instance_valid(crypt):
			crypt.items = ChapterState.crafted_items()
			crypt.begin_attempt(crypt.items), CONNECT_ONE_SHOT)

## v0.6-B: the combat HUD follows the new player; denied actions and a broken stake become toasts.
func _bind_combat(p: Player) -> void:
	_combat_hud.bind(p)
	p.combat.denied.connect(_on_combat_denied)
	p.combat.stake_broke.connect(func() -> void: _toasts.push(tr("toast_stake_broke"), Color(1.0, 0.55, 0.45)))
	p.combat.item_spent.connect(_on_item_spent)

func _on_combat_denied(reason: StringName) -> void:
	if reason == &"exhausted":
		_toasts.push(tr("toast_exhausted"), Color(1.0, 0.7, 0.45))
	elif reason == &"healthy":
		_toasts.push(tr("inv_msg_healthy"))

func _on_item_spent(id: StringName) -> void:
	if id != &"silver_stake" and id != &"bandage":
		_toasts.push(tr("toast_used_up") % tr(ItemDefs.name_key(id)))

func _on_player_hurt(amount: float, _killed: bool) -> void:
	_flash.hit(amount)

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
	if event.is_action_pressed(&"inventory"):
		open_inventory()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed(&"journal"):
		open_journal()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed(&"pause") and not _end_root.visible and not _inv_open and not _confirm_open and _opts == null and not _journal_open:
		set_paused(not _paused)
		get_viewport().set_input_as_handled()

func set_paused(on: bool) -> void:
	_paused = on
	get_tree().paused = on
	_sync_hud()
	if on:
		_show_pause()
	else:
		_pause.visible = false
		_return_to_pause = false
		if _opts != null:
			_opts.queue_free()
			_opts = null
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _show_pause() -> void:
	var o := ChapterState.journal.current_objective()
	_pause.open("" if o == &"" else tr(Journal.objective_key(o)), ChapterState.vitals)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _on_pause_inventory() -> void:
	_pause.visible = false
	_return_to_pause = true
	open_inventory()

func _on_pause_journal() -> void:
	_pause.visible = false
	_return_to_pause = true
	_journal_open = true
	_open_reader(tr("journal_title"), _journal_text(), tr("journal_close"))

func _on_save() -> void:
	ChapterState.save()
	_toasts.push(tr("pause_saved"))
	AudioManager.play_sfx(&"pickup", null, -4.0)

func _on_options() -> void:
	if _opts != null:
		return
	_pause.visible = false
	_opts = OptionsMenu.new()
	_sync_hud()
	_opts.closed.connect(func() -> void:  # Close / Esc / B: back to the game
		if _opts != null:
			_opts.queue_free()
			_opts = null
		var p := level.get_node_or_null("Player") as Player
		if p != null:
			GameSettings.apply_to_player(p)
		set_paused(false))
	_ui.add_child(_opts)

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
	_action_bar = ActionBar.new()
	_ui.add_child(_action_bar)
	_flash = HurtFlash.new(ChapterState.vitals)
	_ui.add_child(_flash)
	_hud = HudBars.new(ChapterState.vitals)
	_ui.add_child(_hud)
	_combat_hud = CombatHud.new(ChapterState.hotbar)
	_ui.add_child(_combat_hud)
	_toasts = Toasts.new()
	_ui.add_child(_toasts)
	_reader = ReadPanel.new()
	_reader.closed.connect(_on_reader_closed)
	_ui.add_child(_reader)
	_fade = ColorRect.new()
	_fade.color = Color(0.4, 0, 0, 0.8)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.modulate.a = 0.0
	_ui.add_child(_fade)
	_pause = PauseMenu.new()
	_pause.visible = false
	_pause.resume_requested.connect(func() -> void: set_paused(false))
	_pause.inventory_requested.connect(_on_pause_inventory)
	_pause.journal_requested.connect(_on_pause_journal)
	_pause.save_requested.connect(_on_save)
	_pause.options_requested.connect(_on_options)
	_pause.menu_requested.connect(_to_menu)
	_ui.add_child(_pause)
	_confirm = ZConfirm.new()
	_confirm.visible = false
	_ui.add_child(_confirm)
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
	_end_btn.alignment = HORIZONTAL_ALIGNMENT_CENTER

func _mk_btn(parent: Node, cb: Callable) -> Button:
	var b := ZButton.new()
	b.pressed.connect(cb)
	parent.add_child(b)
	return b
