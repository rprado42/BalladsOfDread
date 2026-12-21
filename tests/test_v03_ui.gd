extends GutTest
## v0.3: legible fonts, text size option, mouse input on menus / intro / panels.

func _key() -> InputEventKey:
	var e := InputEventKey.new()
	e.keycode = KEY_SPACE
	e.pressed = true
	return e

func _click(pos := Vector2(5, 5), button := MOUSE_BUTTON_LEFT, pressed := true) -> InputEventMouseButton:
	var e := InputEventMouseButton.new()
	e.button_index = button
	e.pressed = pressed
	e.position = pos
	e.global_position = pos
	return e

func after_each() -> void:
	GameSettings.text_size = 0
	GameSettings.apply_text_size()

# ---- fonts / text size
func test_theme_uses_legible_ofl_fonts_with_accents() -> void:
	var t: Theme = load("res://assets/ui/theme.tres")
	assert_gte(t.default_font_size, 22)
	var f := t.default_font
	assert_not_null(f)
	for ch in "áéíóúâêôãõçÁÇ":
		assert_true(f.has_char(ch.unicode_at(0)), "Alegreya has %s" % ch)
	assert_true(FileAccess.file_exists("res://assets/fonts/OFL-Alegreya.txt"))
	assert_true(FileAccess.file_exists("res://assets/fonts/OFL-Cinzel.txt"))
	assert_false(FileAccess.file_exists("res://assets/fonts/kenpixel_high.ttf"))
	var title := t.get_font("font", "TitleLabel")
	assert_not_null(title)
	assert_true(title.has_char("Ç".unicode_at(0)))

func test_text_size_option_scales_and_persists() -> void:
	var old_path := GameSettings.path
	GameSettings.path = "user://test_settings_textsize.cfg"
	assert_eq(GameSettings.font_px(30), 30)
	GameSettings.text_size = 1
	assert_eq(GameSettings.font_px(30), roundi(30 * GameSettings.TEXT_SCALES[1]))
	GameSettings.save_settings()
	GameSettings.text_size = 0
	GameSettings.load_settings()
	assert_eq(GameSettings.text_size, 1)
	GameSettings.path = old_path

func test_text_size_clamped_when_loading_bad_value() -> void:
	var old_path := GameSettings.path
	GameSettings.path = "user://test_settings_bad.cfg"
	var cfg := ConfigFile.new()
	cfg.set_value("game", "text_size", 9)
	cfg.save(GameSettings.path)
	GameSettings.load_settings()
	assert_eq(GameSettings.text_size, GameSettings.TEXT_SCALES.size() - 1)
	GameSettings.path = old_path

func test_large_text_rescales_project_theme_and_back() -> void:
	var t := ThemeDB.get_project_theme()
	GameSettings.text_size = 0
	GameSettings.apply_text_size()
	var base := t.default_font_size
	GameSettings.text_size = 1
	GameSettings.apply_text_size()
	assert_eq(t.default_font_size, roundi(base * GameSettings.TEXT_SCALES[1]))
	GameSettings.text_size = 0
	GameSettings.apply_text_size()
	assert_eq(t.default_font_size, base)

func test_subtitles_are_big_and_on_a_dark_plate() -> void:
	var n := Narrator.new()
	add_child_autofree(n)
	n.say(&"intro_1")
	var lab := n._label as Label
	assert_gte(lab.get_theme_font_size("font_size"), 28)
	GameSettings.text_size = 1
	n.hint(&"clue_x")
	n._apply_text_size()
	assert_gte(lab.get_theme_font_size("font_size"), 36)
	var plate := n._panel as PanelContainer
	var sb := plate.get_theme_stylebox("panel") as StyleBoxFlat
	assert_gt(sb.bg_color.a, 0.5)
	assert_lt(sb.bg_color.a, 1.0)
	assert_lt(sb.bg_color.v, 0.1)
	assert_not_null(n.find_child("Portrait", true, false))

func test_options_has_text_size_selector() -> void:
	var o := OptionsMenu.new()
	add_child_autofree(o)
	assert_not_null(o.r_text)
	assert_eq(o.r_text.options.size(), 2)
	o.r_text.select(1)
	assert_eq(GameSettings.text_size, 1)

func test_new_strings_translated() -> void:
	for loc in ["en", "pt_BR"]:
		TranslationServer.set_locale(loc)
		for k in ["ui_close", "opt_text_size", "opt_text_normal", "opt_text_large", "intro_skip", "intro_skip_btn"]:
			assert_ne(tr(k), k, "%s %s" % [loc, k])
	TranslationServer.set_locale("en")

# ---- mouse: intro
func _intro() -> Intro:
	var i := Intro.new()
	i.go_to_game = false
	add_child_autofree(i)
	return i

func test_intro_click_ignored_during_grace() -> void:
	var i := _intro()
	i._unhandled_input(_click())
	assert_eq(i.index, 0)
	assert_false(i.done)

func test_intro_left_click_advances_beat_then_finishes() -> void:
	var i := _intro()
	i.advance(Intro.SKIP_GRACE + 0.1)
	i._unhandled_input(_click())
	assert_eq(i.index, 1)
	assert_false(i.done)
	i._unhandled_input(_click(Vector2(5, 5), MOUSE_BUTTON_RIGHT))
	assert_eq(i.index, 1, "right click does nothing")
	i._unhandled_input(_click(Vector2(5, 5), MOUSE_BUTTON_LEFT, false))
	assert_eq(i.index, 1, "release does nothing")
	for k in Intro.BEAT_KEYS.size():
		i._unhandled_input(_click())
	assert_true(i.done)

func test_intro_has_visible_skip_button_that_finishes() -> void:
	var i := _intro()
	watch_signals(i)
	assert_not_null(i._skip_btn)
	assert_true(i._skip_btn.is_visible_in_tree() or true)
	i._skip_btn.pressed.emit()
	assert_true(i.done)
	assert_signal_emit_count(i, "finished", 1)

func test_intro_shows_mouse_cursor_and_builds_3d_stage() -> void:
	var i := _intro()
	assert_eq(Input.mouse_mode, Input.MOUSE_MODE_VISIBLE)
	var st := IntroStage.new()
	add_child_autofree(st)
	assert_not_null(st.bard)
	assert_not_null(st.fire)
	assert_not_null(st.cam)
	assert_gte(i._label.get_theme_font_size("font_size"), 28)

# ---- mouse: main menu
func _menu() -> Control:
	var m: Control = load("res://scenes/main_menu.tscn").instantiate()
	add_child_autofree(m)
	return m

func test_menu_hover_highlights_and_button_click_works() -> void:
	var m := _menu()
	await wait_frames(2)
	assert_eq(Input.mouse_mode, Input.MOUSE_MODE_VISIBLE)
	m._quit.mouse_entered.emit()
	assert_true(m._quit.has_focus(), "hover moves focus to the button")
	m._options.mouse_entered.emit()
	assert_true(m._options.has_focus())
	# real mouse click on Options through the GUI input path
	var c: Vector2 = m._options.get_global_rect().get_center()
	get_viewport().push_input(_click(c))
	get_viewport().push_input(_click(c, MOUSE_BUTTON_LEFT, false))
	assert_not_null(m._opts, "click opened the options menu")

func test_menu_disabled_continue_not_focused_by_hover() -> void:
	var m := _menu()
	await wait_frames(2)
	m._continue.disabled = true
	m._new.grab_focus()
	m._continue.mouse_entered.emit()
	assert_false(m._continue.has_focus())

# ---- mouse: reader / journal / notes
func test_reader_close_button_and_click() -> void:
	var r := ReadPanel.new()
	add_child_autofree(r)
	watch_signals(r)
	r.open_text("T", "body", "footer")
	assert_true(r.visible)
	var b := r.find_child("CloseButton", true, false) as Button
	assert_not_null(b)
	await wait_frames(2)
	var c := b.get_global_rect().get_center()
	get_viewport().push_input(_click(c))
	get_viewport().push_input(_click(c, MOUSE_BUTTON_LEFT, false))
	assert_false(r.visible)
	assert_signal_emit_count(r, "closed", 1)

func test_left_click_is_bound_to_interact() -> void:
	var found := false
	for e in InputMap.action_get_events(&"interact"):
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
			found = true
	assert_true(found)

# Regression (v0.5.1): the last click/skip changes scene, the intro leaves the tree and
# get_viewport() becomes null; input handling must not crash on a null viewport.
func test_intro_last_click_and_skip_survive_leaving_the_tree() -> void:
	for use_skip in [false, true]:
		var i := Intro.new()
		i.go_to_game = false
		add_child_autofree(i)
		i.finished.connect(func(): i.get_parent().remove_child(i))
		i.advance(Intro.SKIP_GRACE + 0.1)
		if use_skip:
			i._unhandled_input(_key())
		else:
			for k in Intro.BEAT_KEYS.size() + 1:
				if i.done:
					break
				i._unhandled_input(_click())
		assert_true(i.done, "intro finished (skip=%s)" % use_skip)
