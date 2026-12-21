extends GutTest
## v0.5-A: hiding locks the player inside; hidden player is never a chase target; minion inspection rules.

var b: MinionBrain

func before_each() -> void:
	b = MinionBrain.new()
	ChapterState.reset()

# ---------------- HideRules / BreathMeter / HidingSession (pure)

func test_linger_time_is_within_bounds_and_monotonic() -> void:
	assert_eq(HideRules.linger_time(0.0), HideRules.INSPECT_LINGER_MIN)
	assert_eq(HideRules.linger_time(1.0), HideRules.INSPECT_LINGER_MAX)
	assert_lt(HideRules.linger_time(0.4), HideRules.linger_time(0.9))

func test_saw_enter_needs_range_and_line_of_sight() -> void:
	assert_true(HideRules.saw_enter(5.9, true))
	assert_false(HideRules.saw_enter(6.1, true))
	assert_false(HideRules.saw_enter(2.0, false))

func test_exit_notice_range() -> void:
	assert_true(HideRules.exit_notices(2.0, &"search"))
	assert_false(HideRules.exit_notices(3.0, &"search"))

func test_look_arc_is_clamped() -> void:
	var a := HideRules.clamp_look(3.0, 2.0)
	assert_almost_eq(a.x, deg_to_rad(HideRules.LOOK_YAW_DEG), 0.0001)
	assert_almost_eq(a.y, deg_to_rad(HideRules.LOOK_PITCH_UP_DEG), 0.0001)
	assert_almost_eq(HideRules.clamp_look(-3.0, -2.0).y, -deg_to_rad(HideRules.LOOK_PITCH_DOWN_DEG), 0.0001)

func test_breath_drains_empties_locks_then_recovers() -> void:
	var m := BreathMeter.new()
	assert_true(m.tick(1.0, true))
	assert_almost_eq(m.value, HideRules.BREATH_CAPACITY - 1.0, 0.001)
	for i in 5:
		m.tick(1.0, true)
	assert_eq(m.value, 0.0)
	assert_false(m.holding)
	assert_false(m.tick(0.1, true), "cannot hold while recovering")
	m.tick(HideRules.BREATH_RESUME / HideRules.BREATH_REGEN + 0.1, false)
	assert_true(m.tick(0.1, true))

func test_session_phases_and_only_exit_when_inside() -> void:
	var s := HidingSession.new()
	assert_true(s.enter())
	assert_true(s.is_hidden())
	assert_false(s.request_exit(), "still climbing in")
	assert_eq(s.tick(HideRules.ENTER_TIME + 0.01, false), &"entered")
	assert_true(s.request_exit())
	assert_false(s.is_hidden(), "visible once the climb out starts")
	assert_eq(s.tick(HideRules.EXIT_TIME + 0.01, false), &"exited")
	assert_false(s.is_active())

# ---------------- MinionBrain rules

func test_hidden_player_is_not_a_chase_target() -> void:
	assert_ne(b.tick(0.1, true, Vector3.ZERO, false, true), &"chase")
	assert_eq(b.state, &"patrol")

func test_chasing_minion_that_did_not_see_the_climb_loses_target_and_searches_then_patrols() -> void:
	b.tick(0.1, true, Vector3.ZERO, false)
	assert_false(b.player_hid(false, Vector3(4, 0, 4), Vector3(4, 0, 5), 0.5))
	assert_eq(b.state, &"investigate")
	assert_eq(b.last_noise, Vector3(4, 0, 4))
	b.report_arrived()
	assert_eq(b.state, &"search")
	b.tick(HideRules.SEARCH_TIME - 0.5, false, Vector3.ZERO, false, true)
	assert_eq(b.state, &"search")
	b.tick(1.0, false, Vector3.ZERO, false, true)
	assert_eq(b.state, &"patrol", "gives up")

func test_saw_enter_inspects_the_spot() -> void:
	assert_true(b.player_hid(true, Vector3.ZERO, Vector3(2, 0, 0), 0.0))
	assert_eq(b.state, &"check_hide")
	assert_eq(b.hide_spot, Vector3(2, 0, 0))

func test_inspect_holding_breath_survives_a_short_linger() -> void:
	b.player_hid(true, Vector3.ZERO, Vector3.ZERO, 0.0)  # 5 s linger
	assert_eq(b.tick_check(2.0, 5.0, true), &"", "walking over")
	var res := &""
	for i in 40:
		res = b.tick_check(0.25, 0.5, true)
		if res != &"":
			break
	assert_eq(res, &"done")
	assert_eq(b.state, &"search")

func test_inspect_finds_a_breathing_player_quickly() -> void:
	b.player_hid(true, Vector3.ZERO, Vector3.ZERO, 0.0)
	assert_eq(b.tick_check(1.0, 0.5, false), &"")
	assert_eq(b.tick_check(0.6, 0.5, false), &"found")
	assert_eq(b.state, &"chase")

func test_inspect_finds_even_a_holding_player_after_adjacent_time() -> void:
	b.player_hid(true, Vector3.ZERO, Vector3.ZERO, 1.0)  # 8 s linger
	assert_eq(b.tick_check(HideRules.FIND_ADJACENT_TIME - 0.1, 0.5, true), &"")
	assert_eq(b.tick_check(0.2, 0.5, true), &"found")

func test_inspect_has_a_hard_cap_no_softlock() -> void:
	b.player_hid(true, Vector3.ZERO, Vector3(50, 0, 50), 0.5)
	var res := &""
	for i in 60:
		res = b.tick_check(1.0, 40.0, true)  # never arrives
		if res != &"":
			break
	assert_eq(res, &"done")
	assert_eq(b.state, &"search")
	b.tick(HideRules.SEARCH_TIME + 0.1, false, Vector3.ZERO, false)
	assert_eq(b.state, &"patrol")

func test_no_non_chase_state_lasts_forever() -> void:
	b.tick(0.1, false, Vector3.ONE, true)
	for i in 100:
		b.tick(1.0, false, Vector3.ZERO, false, false)
	assert_eq(b.state, &"patrol")

func test_exit_notice_makes_minion_chase() -> void:
	b.notice_player(Vector3.ONE)
	assert_eq(b.state, &"chase")
	assert_eq(b.last_seen, Vector3.ONE)

# ---------------- real HidingSpot + Player + Minion

func _village() -> Node:
	var v: Node = load("res://scenes/village.tscn").instantiate()
	add_child_autofree(v)
	return v

func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func test_hidden_player_cannot_walk_and_is_snapped_inside() -> void:
	var v := _village()
	for m in get_tree().get_nodes_in_group("minions"):
		m.queue_free()
	var pl: Player = v.get_node("Player")
	var spot: HidingSpot = v.get_node("HidingSpots/HideYard")
	pl.global_position = spot.global_position + Vector3(0, 0.1, 1.6)
	await _frames(2)
	spot.toggle(pl)
	assert_true(pl.hidden)
	await _frames(40)  # past the enter transition
	assert_eq(pl.hide_session.phase, &"in")
	assert_lt(Vector2(pl.global_position.x - spot.global_position.x, pl.global_position.z - spot.global_position.z).length(), 0.05)
	assert_eq(pl.collision_layer, 0, "world collision off while inside")
	var inside := pl.global_position
	Input.action_press(&"move_forward")
	Input.action_press(&"move_left")
	await _frames(30)
	assert_eq(pl.global_position, inside, "movement input does nothing while hidden")
	Input.action_release(&"move_forward")
	Input.action_release(&"move_left")
	# only the exit action leaves; then the player is back at the spot they entered from with collision restored
	spot.toggle(pl)
	assert_false(pl.hidden)
	await _frames(40)
	assert_false(pl.hide_session.is_active())
	assert_ne(pl.collision_layer, 0)
	assert_false(spot.occupied)

func test_minion_never_chases_or_tracks_a_hidden_player_and_gives_up() -> void:
	var v := _village()
	var pl: Player = v.get_node("Player")
	var spot: HidingSpot = v.get_node("HidingSpots/HideYard")
	var m: Minion = get_tree().get_nodes_in_group("minions")[0]
	for o in get_tree().get_nodes_in_group("minions"):
		if o != m:
			o.queue_free()
	m._grace = 0.0
	pl.global_position = spot.global_position + Vector3(0, 0.1, 1.6)
	m.global_position = pl.global_position + Vector3(9, 0, 0)  # too far to have seen the climb
	m.brain.state = &"chase"
	await _frames(2)
	spot.toggle(pl)
	await _frames(40)
	assert_true(pl.hidden)
	assert_ne(m.brain.state, &"chase", "lost the target")
	assert_ne(m.brain.state, &"check_hide", "did not see the climb")
	# it must give up on its own, whatever the navmesh does
	for i in 60:
		m._physics_process(1.0)
		assert_ne(m.brain.state, &"chase")
	assert_true(pl.hidden)
	assert_eq(m.brain.state, &"patrol", "back on patrol, not glued to the barrel")

func test_minion_that_saw_the_climb_inspects_then_leaves_or_finds() -> void:
	var v := _village()
	var pl: Player = v.get_node("Player")
	var spot: HidingSpot = v.get_node("HidingSpots/HideYard")
	var m: Minion = get_tree().get_nodes_in_group("minions")[0]
	for o in get_tree().get_nodes_in_group("minions"):
		if o != m:
			o.queue_free()
	m._grace = 0.0
	pl.global_position = spot.global_position + Vector3(0, 0.1, 1.6)
	m.global_position = pl.global_position + Vector3(0, 0, 3.0)
	m.look_at(pl.global_position, Vector3.UP)
	m.brain.state = &"chase"
	await _frames(2)
	spot.toggle(pl)
	assert_eq(m.brain.state, &"check_hide", "saw the player climb in within 6 m")
	await _frames(40)
	# simulate arrival and a breathing player: found within seconds and thrown out of the barrel
	m.global_position = spot.global_position + Vector3(0, 0, 1.2)
	for i in 10:
		m._physics_process(0.25)
	assert_false(pl.hidden, "a minion adjacent to a breathing player finds them")
	assert_eq(m.brain.state, &"chase")
