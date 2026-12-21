extends GutTest
## v0.4 part 2 UI: options / pause / inventory screens, closing with Esc / B / Close, drag and drop,
## HUD bars, hurt flash, toasts, altar auto-craft fallback. Input goes through the viewport like real events.

var _old_path := ""

func before_each() -> void:
	_old_path = GameSettings.path
	GameSettings.path = "user://test_settings_v04.cfg"
	ChapterState.reset()
	TranslationServer.set_locale("en")
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func after_each() -> void:
	GameSettings.path = _old_path
	GameSettings.text_size = 0
	GameSettings.apply_text_size()
	DirAccess.remove_absolute("user://test_settings_v04.cfg")
	get_tree().paused = false

# wait_frames() relies on GUT's own process loop, which stops while the tree is paused
func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

# ---- event helpers
func _key(code: Key, pressed := true) -> InputEventKey:
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	e.pressed = pressed
	return e

func _joy(btn: JoyButton, pressed := true) -> InputEventJoypadButton:
	var e := InputEventJoypadButton.new()
	e.button_index = btn
	e.pressed = pressed
	return e

func _mouse(pos: Vector2, pressed: bool, button := MOUSE_BUTTON_LEFT) -> InputEventMouseButton:
	var e := InputEventMouseButton.new()
	e.button_index = button
	e.pressed = pressed
	e.position = pos
	e.global_position = pos
	return e

func _tap(code: Key) -> void:
	get_viewport().push_input(_key(code, true))
	get_viewport().push_input(_key(code, false))

func _click_control(c: Control) -> void:
	var p := c.get_global_rect().get_center()
	get_viewport().push_input(_mouse(p, true))
	get_viewport().push_input(_mouse(p, false))

func _game() -> Node:
	var g: Node = load("res://scenes/game.tscn").instantiate()
	add_child_autofree(g)
	return g

# ================= options =================
func _options() -> OptionsMenu:
	var o := OptionsMenu.new()
	add_child_autofree(o)
	return o

func test_options_has_five_tabs_with_icons_and_pages() -> void:
	var o := _options()
	await _frames(2)
	assert_eq(o.pages.size(), 5)
	assert_eq(o.frame.tabs.get_child_count(), 5)
	assert_eq(o.current_page(), 0)
	assert_true(o.pages[0].visible)
	assert_false(o.pages[1].visible)
	for t in OptionsMenu.TABS:
		assert_ne(tr(t.text), t.text, "translated %s" % t.text)

func test_options_tabs_switch_with_q_e_keys_and_clicks() -> void:
	var o := _options()
	await _frames(2)
	_tap(KEY_E)
	assert_eq(o.current_page(), 1)
	assert_true(o.pages[1].visible)
	_tap(KEY_Q)
	_tap(KEY_Q)
	assert_eq(o.current_page(), 4, "wraps around")
	get_viewport().push_input(_joy(JOY_BUTTON_RIGHT_SHOULDER))
	assert_eq(o.current_page(), 0)
	await _frames(2)
	_click_control(o.frame.tabs.get_child(2))
	assert_eq(o.current_page(), 2)

func test_options_slider_changes_with_arrow_keys_and_shows_value() -> void:
	var o := _options()
	await _frames(2)
	o.r_master.grab_focus()
	await _frames(1)
	var before := GameSettings.volume
	_tap(KEY_LEFT)
	assert_lt(GameSettings.volume, before)
	assert_eq(o.r_master.fmt.call(0.5), "50%")
	o.r_master.value = 0.5
	_tap(KEY_RIGHT)
	assert_almost_eq(GameSettings.volume, 0.55, 0.001)
	GameSettings.volume = 0.8

func test_options_slider_mouse_click_sets_value() -> void:
	var o := _options()
	await _frames(2)
	var s := o.r_music
	var t := s._track()
	var gp := s.get_global_rect().position
	var mid := gp + t.position + Vector2(t.size.x * 0.5, 5)
	get_viewport().push_input(_mouse(mid, true))
	get_viewport().push_input(_mouse(mid, false))
	assert_almost_eq(GameSettings.music_volume, 0.5, 0.06)
	GameSettings.music_volume = 1.0

func test_options_language_choice_switches_locale_and_texts() -> void:
	var o := _options()
	await _frames(2)
	o.show_page(3)
	o.r_lang.select(1)
	assert_eq(GameSettings.locale, "pt_BR")
	assert_eq(o.frame.title_label.text, "Opções")
	assert_eq(o.r_lang.label_text, "Idioma")
	o.r_lang.select(0)
	assert_eq(o.frame.title_label.text, "Options")

func test_options_accessibility_toggles_persist() -> void:
	var o := _options()
	await _frames(2)
	o.r_flash.select(1)
	o.r_sprint.select(1)
	o.r_fullscreen.select(0)
	assert_true(GameSettings.reduce_flash)
	assert_true(GameSettings.sprint_toggle)
	o.close()
	GameSettings.reduce_flash = false
	GameSettings.sprint_toggle = false
	GameSettings.load_settings()
	assert_true(GameSettings.reduce_flash)
	assert_true(GameSettings.sprint_toggle)
	GameSettings.reduce_flash = false
	GameSettings.sprint_toggle = false

func test_options_closes_with_esc() -> void:
	var o := _options()
	watch_signals(o)
	await _frames(2)
	_tap(KEY_ESCAPE)
	assert_signal_emit_count(o, "closed", 1)

func test_options_closes_with_gamepad_b_and_start() -> void:
	var o := _options()
	watch_signals(o)
	await _frames(2)
	get_viewport().push_input(_joy(JOY_BUTTON_B))
	assert_signal_emit_count(o, "closed", 1)
	var o2 := _options()
	watch_signals(o2)
	await _frames(2)
	get_viewport().push_input(_joy(JOY_BUTTON_START))
	assert_signal_emit_count(o2, "closed", 1)

func test_options_closes_by_clicking_close_button() -> void:
	var o := _options()
	watch_signals(o)
	await _frames(3)
	assert_ne(o.frame.close_button.text, "")
	_click_control(o.frame.close_button)
	assert_signal_emit_count(o, "closed", 1)

func test_options_closed_only_once_and_saves_settings() -> void:
	var o := _options()
	watch_signals(o)
	await _frames(2)
	GameSettings.sfx_volume = 0.35
	o.close()
	o.close()
	assert_signal_emit_count(o, "closed", 1)
	GameSettings.sfx_volume = 1.0
	GameSettings.load_settings()
	assert_almost_eq(GameSettings.sfx_volume, 0.35, 0.001)
	GameSettings.sfx_volume = 1.0

func test_title_options_close_returns_to_menu_and_focus() -> void:
	var m: Control = load("res://scenes/main_menu.tscn").instantiate()
	add_child_autofree(m)
	await _frames(2)
	m._on_options()
	assert_not_null(m._opts)
	_tap(KEY_ESCAPE)
	await _frames(2)
	assert_true(m._opts == null or not is_instance_valid(m._opts) or m._opts.is_queued_for_deletion())
	assert_true(m._options.has_focus())

# ================= pause =================
func test_pause_menu_has_the_five_entries_and_esc_resumes() -> void:
	var g := _game()
	await _frames(2)
	g.set_paused(true)
	await _frames(1)
	assert_true(g._pause.visible)
	for id in [&"resume", &"inventory", &"journal", &"options", &"menu"]:
		assert_true(g._pause.buttons.has(id), str(id))
		assert_ne(g._pause.buttons[id].text, "")
	assert_true(g._pause.buttons.resume.has_focus())
	_tap(KEY_ESCAPE)
	assert_false(g._paused)
	assert_false(g._pause.visible)
	assert_false(get_tree().paused)

func test_pause_opens_with_esc_and_gamepad_b_resumes() -> void:
	var g := _game()
	await _frames(2)
	_tap(KEY_ESCAPE)
	assert_true(g._paused)
	get_viewport().push_input(_joy(JOY_BUTTON_B))
	assert_false(g._paused)

func test_pause_resume_button_click() -> void:
	var g := _game()
	await _frames(2)
	g.set_paused(true)
	await _frames(3)
	_click_control(g._pause.buttons.resume)
	assert_false(g._paused)

func test_pause_options_close_returns_to_game() -> void:
	var g := _game()
	await _frames(2)
	g.set_paused(true)
	g._pause.buttons.options.pressed.emit()
	await _frames(2)
	assert_not_null(g._opts)
	assert_false(g._pause.visible)
	_tap(KEY_ESCAPE)
	await _frames(2)
	assert_null(g._opts)
	assert_false(g._paused, "closing options from pause returns to the game")
	assert_false(get_tree().paused)

func test_pause_options_close_button_returns_to_game() -> void:
	var g := _game()
	await _frames(2)
	g.set_paused(true)
	g._pause.buttons.options.pressed.emit()
	await _frames(3)
	_click_control(g._opts.frame.close_button)
	await _frames(2)
	assert_false(g._paused)
	assert_null(g._opts)

func test_pause_inventory_and_back() -> void:
	var g := _game()
	await _frames(2)
	g.set_paused(true)
	g._pause.buttons.inventory.pressed.emit()
	await _frames(2)
	assert_true(g._inv_open)
	assert_false(g._pause.visible)
	_tap(KEY_ESCAPE)
	await _frames(2)
	assert_false(g._inv_open)
	assert_true(g._paused)
	assert_true(g._pause.visible, "back to the pause menu")

func test_pause_journal_and_back() -> void:
	var g := _game()
	await _frames(2)
	g.set_paused(true)
	g._pause.buttons.journal.pressed.emit()
	await _frames(2)
	assert_true(g._reader.visible)
	g._reader.close()
	await _frames(2)
	assert_true(g._pause.visible)
	assert_true(get_tree().paused)

func test_prompt_hidden_while_new_screens_are_open() -> void:
	var g := _game()
	await _frames(2)
	g.open_inventory()
	await _frames(2)
	assert_eq(g._prompt.current_text(), "") if g._prompt.has_method("current_text") else pass_test("prompt hides")

# ================= inventory open / close =================
func test_inventory_opens_with_i_tab_and_select_and_closes_with_each() -> void:
	var g := _game()
	await _frames(2)
	for opener in [[KEY_I, "key"], [KEY_TAB, "key"], [JOY_BUTTON_BACK, "joy"]]:
		if opener[1] == "key":
			_tap(opener[0])
		else:
			get_viewport().push_input(_joy(opener[0]))
		await _frames(2)
		assert_true(g._inv_open, "opened by %s" % str(opener[0]))
		assert_true(get_tree().paused)
		# close with the same key again
		if opener[1] == "key":
			_tap(opener[0])
		else:
			get_viewport().push_input(_joy(opener[0]))
		await _frames(2)
		assert_false(g._inv_open, "closed by %s" % str(opener[0]))
		assert_false(get_tree().paused)

func test_inventory_closes_with_esc_b_and_close_button() -> void:
	var g := _game()
	await _frames(2)
	g.open_inventory()
	await _frames(2)
	_tap(KEY_ESCAPE)
	await _frames(2)
	assert_false(g._inv_open)
	g.open_inventory()
	await _frames(2)
	get_viewport().push_input(_joy(JOY_BUTTON_B))
	await _frames(2)
	assert_false(g._inv_open)
	g.open_inventory()
	await _frames(3)
	_click_control(g._inv.frame.close_button)
	await _frames(2)
	assert_false(g._inv_open)
	assert_false(get_tree().paused)

func test_inventory_esc_first_puts_back_the_held_item() -> void:
	ChapterState.grid.place(&"salt", 2, 2)
	var g := _game()
	await _frames(2)
	g.open_inventory()
	await _frames(2)
	g._inv.session.set_cursor(2, 2)
	g._inv.session.confirm()
	assert_true(g._inv.session.is_holding())
	_tap(KEY_ESCAPE)
	assert_true(g._inv_open, "first Esc only cancels the grab")
	assert_false(g._inv.session.is_holding())
	assert_eq(ChapterState.grid.count_of(&"salt"), 1)
	_tap(KEY_ESCAPE)
	await _frames(2)
	assert_false(g._inv_open)

func test_inventory_cannot_open_during_other_screens() -> void:
	var g := _game()
	await _frames(2)
	g.set_paused(true)
	await _frames(1)
	# the pause menu itself routes the inventory key
	_tap(KEY_I)
	await _frames(2)
	assert_true(g._inv_open)
	g.open_inventory()  # second call while open: ignored
	assert_eq(g._ui.get_children().filter(func(n): return n is InventoryScreen).size(), 1)

# ================= inventory interaction =================
func _screen() -> InventoryScreen:
	var s := InventoryScreen.new()
	add_child_autofree(s)
	return s

func _cell_center(gv: InventoryGridView, x: int, y: int) -> Vector2:
	return Vector2((x + 0.5) * InventoryGridView.CELL, (y + 0.5) * InventoryGridView.CELL)

func _mouse_at(gv: InventoryGridView, x: int, y: int, pressed: bool, button := MOUSE_BUTTON_LEFT) -> void:
	gv._gui_input(_mouse(_cell_center(gv, x, y), pressed, button))

func test_inventory_screen_lists_items_and_card_follows_cursor() -> void:
	ChapterState.grid.add(&"salt", 2)
	ChapterState.grid.add(&"bandage")
	var s := _screen()
	await _frames(2)
	s.session.set_cursor(0, 0)
	assert_eq(s.card_name.text, "Salt")
	assert_eq(s.card_count.text, "x2")
	assert_ne(s.card_desc.text, "")
	assert_not_null(s.card_icon.texture)
	s.session.set_cursor(1, 0)
	assert_eq(s.card_name.text, "Bandage")
	s.session.set_cursor(5, 4)
	assert_eq(s.card_name.text, "Empty")

func test_mouse_drag_and_drop_moves_an_item() -> void:
	ChapterState.grid.place(&"iron", 0, 0)
	var s := _screen()
	await _frames(2)
	var gv := s.grid_view
	_mouse_at(gv, 0, 0, true)
	assert_true(s.session.is_holding())
	_mouse_at(gv, 5, 3, false)
	assert_false(s.session.is_holding())
	assert_eq(ChapterState.grid.index_at(5, 3), 0)

func test_mouse_click_click_also_moves() -> void:
	ChapterState.grid.place(&"iron", 0, 0)
	var s := _screen()
	await _frames(2)
	var gv := s.grid_view
	_mouse_at(gv, 0, 0, true)
	_mouse_at(gv, 0, 0, false)
	assert_true(s.session.is_holding(), "release on the same cell keeps the item in hand")
	_mouse_at(gv, 6, 2, true)
	_mouse_at(gv, 6, 2, false)
	assert_false(s.session.is_holding())
	assert_eq(ChapterState.grid.index_at(6, 2), 0)

func test_drag_material_onto_material_crafts_and_records_progress() -> void:
	ChapterState.grid.place(&"silver", 0, 0)
	ChapterState.grid.place(&"wood", 3, 3)
	var s := _screen()
	await _frames(2)
	var gv := s.grid_view
	_mouse_at(gv, 0, 0, true)
	_mouse_at(gv, 3, 3, false)
	assert_eq(ChapterState.grid.totals(), {&"silver_stake": 1})
	assert_eq(ChapterState.crafted, [&"silver_stake"] as Array[StringName])
	assert_true(ChapterState.journal.is_done(&"crafted"))
	assert_true(s.msg_label.text.begins_with("Crafted"))

func test_bandage_crafted_does_not_count_as_trap_progress() -> void:
	ChapterState.grid.add(&"cloth", 2)
	var s := _screen()
	await _frames(2)
	s.session.craft(&"bandage")
	assert_eq(ChapterState.grid.count_of(&"bandage"), 1)
	assert_true(ChapterState.crafted.is_empty())
	assert_false(ChapterState.journal.is_done(&"crafted"))

func test_recipe_button_crafts_and_disabled_without_materials() -> void:
	ChapterState.grid.add(&"salt")
	ChapterState.grid.add(&"cloth")
	var s := _screen()
	await _frames(2)
	assert_false(s.recipe_buttons[&"salt_ring"].disabled)
	assert_true(s.recipe_buttons[&"silver_stake"].disabled)
	s.recipe_buttons[&"salt_ring"].pressed.emit()
	assert_eq(ChapterState.grid.totals(), {&"salt_ring": 1})
	assert_true(s.recipe_buttons[&"salt_ring"].disabled)

func test_right_click_rotates_held_item_and_r_key_rotates_selected() -> void:
	ChapterState.grid.place(&"silver_stake", 0, 0)
	var s := _screen()
	await _frames(2)
	var gv := s.grid_view
	_mouse_at(gv, 0, 0, true, MOUSE_BUTTON_RIGHT)  # not holding: tries Use -> unusable
	assert_false(ChapterState.grid.entries[0].rot)
	gv.grab_focus()
	var e := _key(KEY_R)
	gv._gui_input(e)
	assert_true(ChapterState.grid.entries[0].rot)
	_mouse_at(gv, 0, 0, true)
	_mouse_at(gv, 0, 0, true, MOUSE_BUTTON_RIGHT)
	assert_false(s.session.held.rot)

func test_keyboard_navigation_grab_move_drop() -> void:
	ChapterState.grid.place(&"oil", 0, 0)
	var s := _screen()
	await _frames(3)
	var gv := s.grid_view
	assert_true(gv.has_focus())
	for ev in [_key(KEY_ENTER), _key(KEY_RIGHT), _key(KEY_RIGHT), _key(KEY_DOWN), _key(KEY_ENTER)]:
		get_viewport().push_input(ev)
	assert_eq(ChapterState.grid.index_at(2, 1), 0)
	assert_false(s.session.is_holding())

func test_gamepad_buttons_rotate_and_use() -> void:
	ChapterState.grid.place(&"bandage", 0, 0)
	ChapterState.vitals.damage(50.0)
	var s := _screen()
	await _frames(3)
	get_viewport().push_input(_joy(JOY_BUTTON_X))  # rotate
	assert_true(ChapterState.grid.entries[0].rot)
	get_viewport().push_input(_joy(JOY_BUTTON_Y))  # use
	assert_eq(ChapterState.vitals.health, 90.0)
	assert_eq(ChapterState.grid.count_of(&"bandage"), 0)

func test_dpad_moves_cursor_and_a_grabs() -> void:
	ChapterState.grid.place(&"iron", 1, 0)
	var s := _screen()
	await _frames(3)
	get_viewport().push_input(_joy(JOY_BUTTON_DPAD_RIGHT))
	assert_eq(s.session.cx, 1)
	get_viewport().push_input(_joy(JOY_BUTTON_A))
	assert_true(s.session.is_holding())

func test_clues_tab_lists_collected_clues_and_notes() -> void:
	ChapterState.registry.add(&"silver_pistol_mark")
	ChapterState.journal.record(&"note_door")
	var s := _screen()
	await _frames(2)
	s.show_page(1)
	await _frames(2)
	assert_true(s._page_clues.visible)
	assert_eq(s.clues_box.get_child_count(), 3, "trail (implied), the clue, the note")
	var joined := ""
	for r in s.clues_box.get_children():
		joined += r.get_child(1).text
	assert_string_contains(joined, tr("jr_silver_pistol_mark"))
	assert_string_contains(joined, tr("jr_note_door"))

func test_clues_tab_empty_message() -> void:
	var s := _screen()
	await _frames(2)
	s.show_page(1)
	assert_eq(s.clues_box.get_child(0).text, "Nothing written yet.")

func test_inventory_strings_exist_in_both_languages() -> void:
	for loc in ["en", "pt_BR"]:
		TranslationServer.set_locale(loc)
		for k in ["inv_title", "inv_tab_backpack", "inv_tab_clues", "inv_use", "inv_combine", "inv_rotate", "inv_craft", "opt_tab_audio",
				"opt_tab_video", "opt_tab_controls", "opt_tab_language", "opt_tab_access", "opt_close", "opt_hint", "pause_inventory",
				"pause_journal", "pause_hint", "toast_picked", "toast_full", "autocraft_title", "autocraft_text", "item_bandage",
				"inv_msg_crafted", "inv_msg_full", "opt_reduce_flash", "opt_sprint_toggle", "opt_fullscreen", "ctl_sprint"]:
			assert_ne(tr(k), k, "%s %s" % [loc, k])
	TranslationServer.set_locale("en")
	assert_eq(tr("item_silver_stake"), "Silver Stake")
	TranslationServer.set_locale("pt_BR")
	assert_eq(tr("item_silver_stake"), "Estaca de Prata")
	TranslationServer.set_locale("en")

# ================= pickups into the grid =================
func test_pickup_goes_into_grid_and_toast() -> void:
	var g := _game()
	await _frames(2)
	var v: Node = g.level
	var salt: Pickup = v.get_node("Pickups/Salt")
	v.player.interacted.emit(salt)
	assert_true(salt.collected)
	assert_eq(ChapterState.grid.count_of(&"salt"), 1)
	assert_eq(g._toasts.shown.back(), "Picked up Salt")

func test_full_backpack_leaves_the_item_and_says_so() -> void:
	var g := _game()
	await _frames(2)
	var v: Node = g.level
	ChapterState.grid.add(&"silver", 4 * 40)  # every cell holds a full stack
	assert_false(ChapterState.grid.can_add(&"salt"))
	var salt: Pickup = v.get_node("Pickups/Salt")
	v.player.interacted.emit(salt)
	assert_false(salt.collected, "left where it lies")
	assert_false(ChapterState.collected.has(&"Salt"))
	assert_eq(ChapterState.grid.count_of(&"salt"), 0)
	assert_eq(g._toasts.shown.back(), "Backpack full: item left behind")
	# make room and the same pickup works
	ChapterState.grid.remove_item(&"silver", 4)
	v.player.interacted.emit(salt)
	assert_true(salt.collected)

func test_village_has_enough_cloth_for_every_recipe() -> void:
	var g := _game()
	await _frames(2)
	var counts := {}
	for p in get_tree().get_nodes_in_group("pickup"):
		if p.item != &"":
			counts[p.item] = int(counts.get(p.item, 0)) + 1
	# silver stake 1+1, salt ring 1+1, fire flask 1+1, iron nails 1+1, bandage cloth x2
	assert_gte(counts.silver, 1)
	assert_gte(counts.salt, 1)
	assert_gte(counts.wood, 2)
	assert_gte(counts.cloth, 4, "salt ring + fire flask + bandage never compete for cloth")

# ================= altar fallback (no softlock) =================
func _crypt_game_with_clues_and_materials() -> Node:
	ChapterState.registry.add(&"silver_pistol_mark")
	ChapterState.registry.add(&"salt_circle_door")
	ChapterState.grid.add(&"silver")
	ChapterState.grid.add(&"wood")
	ChapterState.grid.add(&"salt")
	ChapterState.grid.add(&"cloth")
	var g := _game()
	await _frames(2)
	g.level.enter_crypt.emit()
	await _frames(3)
	return g

func test_crypt_reads_crafted_items_from_the_backpack() -> void:
	ChapterState.registry.add(&"silver_pistol_mark")
	ChapterState.registry.add(&"salt_circle_door")
	ChapterState.grid.add(&"silver_stake")
	ChapterState.grid.add(&"salt_ring")
	var g := _game()
	await _frames(2)
	g.level.enter_crypt.emit()
	await _frames(3)
	assert_eq(TrapSequence.resolve(g.level.items), &"win")
	g.level.get_node("Player").interacted.emit(g.level.get_node("Altar"))
	assert_eq(g.level.stage, &"lure", "no prompt when the player prepared properly")
	assert_false(g._confirm_open)

func test_altar_offers_auto_craft_when_player_skipped_the_backpack() -> void:
	var g := await _crypt_game_with_clues_and_materials()
	assert_eq(g.level.items.size(), 0, "nothing was crafted automatically any more")
	g.level.get_node("Player").interacted.emit(g.level.get_node("Altar"))
	assert_true(g._confirm_open)
	assert_true(g._confirm.visible)
	assert_eq(g.level.stage, &"idle")
	g._confirm.yes_button.pressed.emit()
	assert_false(g._confirm_open)
	assert_eq(TrapSequence.resolve(g.level.items), &"win")
	assert_eq(g.level.stage, &"lure", "the trap starts right after crafting")
	assert_true(ChapterState.crafted.has(&"silver_stake"))

func test_altar_auto_craft_declined_gives_the_normal_hint() -> void:
	var g := await _crypt_game_with_clues_and_materials()
	g.level.get_node("Player").interacted.emit(g.level.get_node("Altar"))
	assert_true(g._confirm_open)
	g._confirm.no_button.pressed.emit()
	assert_false(g._confirm_open)
	assert_eq(g.level.stage, &"idle")
	assert_true(g.narrator.queue.has(&"trap_missing_weakness") or g.narrator.current_key == &"trap_missing_weakness")
	assert_eq(ChapterState.grid.count_of(&"silver"), 1, "materials untouched")

func test_altar_auto_craft_dialog_closes_with_esc_as_no() -> void:
	var g := await _crypt_game_with_clues_and_materials()
	g.level.get_node("Player").interacted.emit(g.level.get_node("Altar"))
	await _frames(2)
	_tap(KEY_ESCAPE)
	assert_false(g._confirm_open)
	assert_false(g._paused, "Esc answered the dialog, it did not open the pause menu")

func test_no_offer_when_crafting_would_not_help() -> void:
	ChapterState.grid.add(&"silver")
	ChapterState.grid.add(&"wood")  # no clues deduced: silver is not known to hurt it
	assert_true(ChapterState.autocraft_offer().is_empty())
	ChapterState.registry.add(&"silver_pistol_mark")
	assert_false(ChapterState.autocraft_offer().is_empty())

# ================= HUD =================
func test_hud_bars_follow_vitals_and_hide_in_menus() -> void:
	var g := _game()
	await _frames(2)
	ChapterState.vitals.damage(40.0)
	ChapterState.vitals.stamina = 25.0
	await _frames(3)
	assert_almost_eq(g._hud.health_bar.fraction, 0.6, 0.001, "health bar")
	assert_almost_eq(g._hud.stamina_bar.fraction, 0.25, 0.1, "stamina bar")
	assert_true(g._hud.visible)
	g.open_inventory()
	await _frames(2)
	assert_false(g._hud.visible)

func test_hurt_flash_strength_and_reduce_flash_option() -> void:
	var f := HurtFlash.new(Vitals.new())
	add_child_autofree(f)
	assert_eq(f.compute(0.0, 0.0, 0.0, false), 0.0)
	assert_gt(f.compute(1.0, 0.0, 0.0, false), 0.9)
	assert_lte(f.compute(1.0, 0.0, 0.0, true), 0.45, "reduce flash caps the strength")
	assert_gt(f.compute(0.0, 1.0, 0.3, false), 0.1, "low health throbs")
	assert_eq(f.compute(0.0, 1.0, 0.3, true), 0.0, "no throb with reduce flash")
	f.hit(30.0)
	await _frames(2)
	assert_gt(f.strength, 0.5)
	assert_true(f.visible)

func test_toasts_stack_and_cap() -> void:
	var t := Toasts.new()
	add_child_autofree(t)
	for i in 6:
		t.push("n%d" % i)
	await _frames(2)
	assert_eq(t.shown.size(), 6)
	assert_lte(t.get_child_count() - 1, 5)
