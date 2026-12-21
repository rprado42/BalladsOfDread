extends GutTest

func _n() -> Narrator:
	var n := Narrator.new()
	add_child_autofree(n)
	return n

func test_queue_plays_in_order_and_finishes() -> void:
	var n := _n()
	watch_signals(n)
	n.play_intro()
	assert_eq(n.current_key, &"intro_1")
	n.advance(30.0)
	assert_eq(n.current_key, &"intro_2")
	n.advance(30.0)
	n.advance(30.0)
	assert_eq(n.current_key, &"")
	assert_signal_emitted(n, "finished")
	assert_false(n.is_active())

func test_hint_dedupes_and_caps_queue() -> void:
	var n := _n()
	n.hint(&"trap_partial")
	n.hint(&"trap_partial")
	assert_eq(n.queue.size(), 0)
	for k in [&"a", &"b", &"c", &"d", &"e", &"f"]:
		n.hint(k)
	assert_lte(n.queue.size(), Narrator.MAX_QUEUE)

func test_ending_ends_with_song_hook() -> void:
	var n := _n()
	n.play_ending_and_song()
	var keys: Array[StringName] = [n.current_key]
	keys.append_array(n.queue)
	assert_eq(keys.back(), &"song_8")
	assert_true(keys.has(&"song_title"))

func test_longer_text_lasts_longer() -> void:
	assert_gt(Narrator.duration_for("x".repeat(120)), Narrator.duration_for("hi"))
