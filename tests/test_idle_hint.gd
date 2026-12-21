extends GutTest

func test_fires_after_threshold_without_progress() -> void:
	var h := IdleHint.new()
	assert_false(h.tick(59.0, 0))
	assert_true(h.tick(2.0, 0))

func test_progress_resets_timer() -> void:
	var h := IdleHint.new()
	h.tick(50.0, 0)
	assert_false(h.tick(50.0, 1))
	assert_false(h.tick(59.0, 1))
	assert_true(h.tick(2.0, 1))

func test_repeats_after_another_threshold() -> void:
	var h := IdleHint.new()
	assert_true(h.tick(61.0, 0))
	assert_false(h.tick(30.0, 0))
	assert_true(h.tick(31.0, 0))

func test_active_flag_follows_idle_and_clears_on_progress() -> void:
	var h := IdleHint.new()
	assert_false(h.cue_active)
	h.tick(61.0, 0)
	assert_true(h.cue_active)
	h.tick(1.0, 1)
	assert_false(h.cue_active)
