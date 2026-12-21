extends GutTest
## v0.4 part 2: health / stamina rules, sprint noise, minion contact attack timing.

var v: Vitals

func before_each() -> void:
	v = Vitals.new()

func _run(seconds: float, sprint: bool) -> void:
	var t := 0.0
	while t < seconds:
		v.tick(0.05, sprint)
		t += 0.05

# ---- stamina
func test_starts_full() -> void:
	assert_eq(v.health, Vitals.MAX_HEALTH)
	assert_eq(v.stamina, Vitals.MAX_STAMINA)
	assert_false(v.exhausted)

func test_sprint_drains_stamina_at_documented_rate() -> void:
	_run(1.0, true)
	assert_almost_eq(v.stamina, Vitals.MAX_STAMINA - Vitals.SPRINT_DRAIN, 1.5)
	assert_true(v.sprinting)

func test_not_sprinting_means_no_drain_and_tick_reports_it() -> void:
	assert_false(v.tick(0.1, false))
	assert_eq(v.stamina, Vitals.MAX_STAMINA)

func test_regen_waits_for_delay_then_refills() -> void:
	_run(2.0, true)
	var low := v.stamina
	_run(Vitals.REGEN_DELAY - 0.2, false)
	assert_almost_eq(v.stamina, low, 0.01, "no regeneration during the delay")
	_run(2.0, false)
	assert_gt(v.stamina, low + 5.0)

func test_drains_to_zero_then_exhausted_and_locked() -> void:
	watch_signals(v)
	_run(4.7, true)
	assert_eq(v.stamina, 0.0)
	assert_true(v.exhausted)
	assert_signal_emitted(v, "exhausted_started")
	assert_false(v.tick(0.05, true), "cannot sprint while exhausted")

func test_exhausted_unlocks_only_at_threshold() -> void:
	_run(4.7, true)
	assert_true(v.exhausted)
	_run(2.0, false)  # past the regen delay, but still under the threshold
	assert_lt(v.stamina, Vitals.EXHAUST_RECOVER)
	assert_true(v.exhausted)
	assert_false(v.tick(0.05, true), "locked out below the threshold")
	var guard := 0
	while v.exhausted and guard < 400:
		v.tick(0.05, false)
		guard += 1
	assert_false(v.exhausted)
	assert_gte(v.stamina, Vitals.EXHAUST_RECOVER)
	assert_true(v.tick(0.05, true), "can sprint again after recovering")

func test_cannot_start_sprint_below_minimum() -> void:
	v.stamina = Vitals.SPRINT_START_MIN - 1.0
	assert_false(v.tick(0.05, true))

func test_stamina_never_exceeds_max() -> void:
	_run(30.0, false)
	assert_eq(v.stamina, Vitals.MAX_STAMINA)

# ---- health
func test_damage_reduces_health_and_reports_applied() -> void:
	assert_eq(v.damage(30.0), 30.0)
	assert_eq(v.health, 70.0)
	assert_false(v.is_dead())

func test_damage_clamps_and_emits_died_once() -> void:
	watch_signals(v)
	v.damage(80.0)
	assert_eq(v.damage(80.0), 20.0)
	assert_true(v.is_dead())
	assert_eq(v.health, 0.0)
	assert_signal_emit_count(v, "died", 1)
	assert_eq(v.damage(10.0), 0.0, "no damage after death")
	assert_signal_emit_count(v, "died", 1)

func test_heal_clamps_to_max_and_bandage_value() -> void:
	v.damage(60.0)
	assert_eq(v.heal(Vitals.BANDAGE_HEAL), 40.0)
	assert_eq(v.health, 80.0)
	assert_eq(v.heal(999.0), 20.0)
	assert_eq(v.heal(5.0), 0.0)

func test_nonpositive_damage_ignored() -> void:
	assert_eq(v.damage(0.0), 0.0)
	assert_eq(v.damage(-5.0), 0.0)
	assert_eq(v.health, Vitals.MAX_HEALTH)

func test_low_health_factor() -> void:
	assert_eq(v.low_health_factor(), 0.0)
	v.health = Vitals.MAX_HEALTH * Vitals.LOW_HEALTH_FRACTION * 0.5
	assert_almost_eq(v.low_health_factor(), 0.5, 0.01)
	v.health = 0.0
	assert_eq(v.low_health_factor(), 1.0)

func test_reset_full_and_dict_round_trip() -> void:
	v.damage(45.0)
	var d := v.to_dict()
	var o := Vitals.new()
	assert_true(o.from_dict(d))
	assert_eq(o.health, 55.0)
	v.reset_full()
	assert_eq(v.health, Vitals.MAX_HEALTH)
	assert_false(o.from_dict("nope"))
	assert_false(o.from_dict({"health": "x"}))
	assert_true(o.from_dict({"health": 0}))
	assert_eq(o.health, Vitals.MAX_HEALTH, "a saved 0 means a fresh respawn")
	assert_true(o.from_dict({"health": 9999}))
	assert_eq(o.health, Vitals.MAX_HEALTH)

# ---- footsteps
func test_sprint_footsteps_are_louder_than_walking() -> void:
	assert_gt(FootstepTimer.loudness(false, true), FootstepTimer.loudness(false, false) * 2.0)
	assert_eq(FootstepTimer.loudness(true, true), FootstepTimer.loudness(true, false), "crouch wins over sprint")
	assert_gt(FootstepTimer.volume_db(false, true), FootstepTimer.volume_db(false, false))

func test_sprint_stride_is_longer() -> void:
	var a := FootstepTimer.new()
	var b := FootstepTimer.new()
	var walk_steps := 0
	var run_steps := 0
	for i in 100:
		if a.advance(0.1, false, true, false):
			walk_steps += 1
		if b.advance(0.1, false, true, true):
			run_steps += 1
	assert_gt(walk_steps, run_steps)

# ---- minion contact attack
func test_attack_windup_then_strike() -> void:
	var a := MinionAttack.new()
	assert_eq(a.tick(0.1, 1.0, true), &"windup")
	assert_eq(a.phase, &"windup")
	assert_eq(a.tick(MinionAttack.WINDUP * 0.5, 1.0, true), &"")
	assert_gt(a.windup_fraction(), 0.4)
	assert_eq(a.tick(MinionAttack.WINDUP, 1.0, true), &"strike")
	assert_eq(a.phase, &"cooldown")

func test_attack_cooldown_blocks_next_windup() -> void:
	var a := MinionAttack.new()
	a.tick(0.1, 1.0, true)
	a.tick(MinionAttack.WINDUP + 0.01, 1.0, true)
	assert_eq(a.tick(MinionAttack.COOLDOWN * 0.5, 1.0, true), &"")
	assert_eq(a.phase, &"cooldown")
	a.tick(MinionAttack.COOLDOWN * 0.6, 1.0, true)
	assert_eq(a.phase, &"idle")
	assert_eq(a.tick(0.1, 1.0, true), &"windup")

func test_attack_needs_range_and_hittable_target() -> void:
	var a := MinionAttack.new()
	assert_eq(a.tick(0.1, MinionAttack.RANGE + 0.5, true), &"")
	assert_eq(a.tick(0.1, 1.0, false), &"")
	assert_eq(a.phase, &"idle")

func test_attack_cancelled_when_target_hides_and_whiffs_when_out_of_reach() -> void:
	var a := MinionAttack.new()
	a.tick(0.1, 1.0, true)
	assert_eq(a.tick(0.1, 1.0, false), &"cancel")
	assert_eq(a.phase, &"idle")
	a.tick(0.1, 1.0, true)
	assert_eq(a.tick(MinionAttack.WINDUP + 0.01, MinionAttack.STRIKE_RANGE + 1.0, true), &"cancel", "stepped away: whiff")
	assert_eq(a.phase, &"cooldown")

func test_damage_roll_in_range() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 60:
		var d := MinionAttack.roll_damage(rng)
		assert_between(d, 25, 35)
	assert_gte(MinionAttack.COOLDOWN, 1.1)
	assert_lte(MinionAttack.COOLDOWN, 1.3)

func test_four_hits_kill_from_full_health() -> void:
	var hits := 0
	while not v.is_dead():
		v.damage(MinionAttack.DAMAGE_MIN)
		hits += 1
	assert_between(hits, 3, 4)
