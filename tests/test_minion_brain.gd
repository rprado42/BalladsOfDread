extends GutTest

var b: MinionBrain

func before_each() -> void:
	b = MinionBrain.new()

func test_starts_patrol() -> void:
	assert_eq(b.tick(0.1, false, Vector3.ZERO, false), &"patrol")

func test_sees_player_chases() -> void:
	assert_eq(b.tick(0.1, true, Vector3.ZERO, false), &"chase")

func test_noise_investigates() -> void:
	assert_eq(b.tick(0.1, false, Vector3(3, 0, 4), true), &"investigate")
	assert_eq(b.last_noise, Vector3(3, 0, 4))

func test_sight_beats_noise() -> void:
	assert_eq(b.tick(0.1, true, Vector3.ONE, true), &"chase")

func test_lose_sight_5s_goes_search() -> void:
	b.tick(0.1, true, Vector3.ZERO, false)
	assert_eq(b.tick(4.0, false, Vector3.ZERO, false), &"chase")
	assert_eq(b.tick(1.1, false, Vector3.ZERO, false), &"search")

func test_search_8s_goes_patrol() -> void:
	b.tick(0.1, true, Vector3.ZERO, false)
	b.tick(5.1, false, Vector3.ZERO, false)
	assert_eq(b.tick(7.0, false, Vector3.ZERO, false), &"search")
	assert_eq(b.tick(1.1, false, Vector3.ZERO, false), &"patrol")

func test_investigate_8s_silence_goes_patrol() -> void:
	b.tick(0.1, false, Vector3.ONE, true)
	assert_eq(b.tick(7.0, false, Vector3.ZERO, false), &"investigate")
	assert_eq(b.tick(1.1, false, Vector3.ZERO, false), &"patrol")

func test_new_noise_resets_timer() -> void:
	b.tick(0.1, false, Vector3.ONE, true)
	b.tick(7.0, false, Vector3.ZERO, false)
	b.tick(0.1, false, Vector3.ONE, true)
	assert_eq(b.tick(7.0, false, Vector3.ZERO, false), &"investigate")

func test_stuck_returns_to_patrol_after_timeout() -> void:
	b.tick(0.1, false, Vector3(50, 0, 50), true)
	assert_eq(b.state, &"investigate")
	assert_false(b.report_stuck(1.0))
	assert_eq(b.state, &"investigate")
	assert_true(b.report_stuck(MinionBrain.STUCK_TIMEOUT))
	assert_eq(b.state, &"patrol")

func test_progress_resets_stuck() -> void:
	b.tick(0.1, false, Vector3.ONE, true)
	b.report_stuck(MinionBrain.STUCK_TIMEOUT - 0.5)
	b.report_progress()
	assert_false(b.report_stuck(1.0))
	assert_eq(b.state, &"investigate")
