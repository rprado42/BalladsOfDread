extends GutTest

func _intro() -> Intro:
	var i := Intro.new()
	i.go_to_game = false
	add_child_autofree(i)
	return i

func test_has_six_to_eight_beats_all_translated() -> void:
	assert_gte(Intro.BEAT_KEYS.size(), 6)
	assert_lte(Intro.BEAT_KEYS.size(), 8)
	TranslationServer.set_locale("en")
	for k in Intro.BEAT_KEYS:
		assert_ne(tr(k), str(k), "en %s" % k)
	TranslationServer.set_locale("pt_BR")
	for k in Intro.BEAT_KEYS:
		assert_ne(tr(k), str(k), "pt %s" % k)
	TranslationServer.set_locale("en")

func test_beats_play_in_order_with_fade_and_finish() -> void:
	var i := _intro()
	watch_signals(i)
	assert_eq(i.index, 0)
	i.advance(0.0)
	assert_eq(i.alpha, 0.0)
	i.advance(Intro.FADE * 0.5)
	assert_gt(i.alpha, 0.0)
	i.advance(Intro.FADE)
	assert_eq(i.alpha, 1.0)
	var n := 0
	while not i.done and n < 1000:
		i.advance(1.0)
		n += 1
	assert_true(i.done)
	assert_signal_emit_count(i, "finished", 1)

func test_skip_finishes_once() -> void:
	var i := _intro()
	watch_signals(i)
	i.skip()
	i.skip()
	assert_true(i.done)
	assert_signal_emit_count(i, "finished", 1)

func test_input_ignored_during_grace_then_skips() -> void:
	var i := _intro()
	var ev := InputEventKey.new()
	ev.pressed = true
	ev.keycode = KEY_SPACE
	i._unhandled_input(ev)
	assert_false(i.done)
	i.advance(Intro.SKIP_GRACE + 0.1)
	i._unhandled_input(ev)
	assert_true(i.done)
