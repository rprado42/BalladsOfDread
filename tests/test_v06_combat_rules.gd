extends GutTest
## v0.6-B pure combat rules: WeaponRules, MinionHealth, Hotbar, WeaponState, Vitals.spend, HeldPose, equip from the
## backpack, save round trip, and a deterministic duel simulation that pins the balance (one fight is winnable,
## two in a row without bandages are not).

func before_each() -> void:
	ChapterState.reset()

# ---------------- WeaponRules ----------------
func test_tuning_matches_the_design() -> void:
	assert_eq(WeaponRules.STAKE_DAMAGE, 35.0)
	assert_eq(WeaponRules.STAKE_WINDUP, 0.35)
	assert_eq(WeaponRules.STAKE_STAMINA, 20.0)
	assert_eq(WeaponRules.STAKE_DURABILITY, 12)
	assert_eq(WeaponRules.SHOVE_COOLDOWN, 0.6)
	assert_eq(WeaponRules.SHOVE_STAMINA, 15.0)
	assert_eq(WeaponRules.BURN_DPS, 10.0)
	assert_eq(WeaponRules.FIRE_ZONE_TIME, 5.0)
	assert_eq(WeaponRules.SALT_RADIUS, 2.5)
	assert_eq(WeaponRules.SALT_TIME, 12.0)
	assert_eq(WeaponRules.BANDAGE_APPLY_TIME, 1.2)
	assert_eq(Vitals.BANDAGE_HEAL, 40.0)

func test_equippable_items_and_styles() -> void:
	for id in [&"silver_stake", &"salt_ring", &"fire_flask", &"iron_nails", &"bandage"]:
		assert_true(WeaponRules.is_equippable(id), str(id))
		assert_true(ItemDefs.is_known(id))
	assert_false(WeaponRules.is_equippable(&"silver"))
	assert_eq(WeaponRules.style_of(&"silver_stake"), &"melee")
	assert_eq(WeaponRules.style_of(&"fire_flask"), &"throw")
	assert_eq(WeaponRules.style_of(&"salt_ring"), &"place")
	assert_eq(WeaponRules.style_of(&"iron_nails"), &"scatter")
	assert_eq(WeaponRules.style_of(&"bandage"), &"heal")
	assert_true(WeaponRules.is_trap_critical(&"salt_ring"))
	assert_false(WeaponRules.is_trap_critical(&"fire_flask"))

func test_thrall_health_by_variant_and_hits_to_kill() -> void:
	for v in CreatureModels.VARIANTS:
		var hp := WeaponRules.minion_health(v)
		assert_between(hp, 60.0, 90.0, str(v))
		var hits := ceili(hp / WeaponRules.STAKE_DAMAGE)
		assert_between(hits, 2, 3, "%s dies in 2-3 stake hits" % v)

func test_strike_arc() -> void:
	var o := Vector3.ZERO
	var fwd := Vector3(0, 0, -1)
	assert_true(WeaponRules.in_strike_arc(o, fwd, Vector3(0, 0, -2.0)))
	assert_true(WeaponRules.in_strike_arc(o, fwd, Vector3(1.2, 0, -1.5)), "inside the half arc")
	assert_false(WeaponRules.in_strike_arc(o, fwd, Vector3(0, 0, -3.0)), "out of reach")
	assert_false(WeaponRules.in_strike_arc(o, fwd, Vector3(0, 0, 2.0)), "behind")
	assert_false(WeaponRules.in_strike_arc(o, fwd, Vector3(2.0, 0, 0.2)), "beside")
	assert_true(WeaponRules.in_strike_arc(o, fwd, Vector3(0.1, 0, 0.1)), "on top of the attacker")

func test_salt_blocks_crossing_only() -> void:
	var c := Vector3.ZERO
	assert_true(WeaponRules.salt_blocks(c, 2.5, Vector3(5, 0, 0), Vector3(2.0, 0, 0)), "entering is blocked")
	assert_true(WeaponRules.salt_blocks(c, 2.5, Vector3(0, 0, 0), Vector3(3.0, 0, 0)), "leaving the circle counts as crossing")
	assert_false(WeaponRules.salt_blocks(c, 2.5, Vector3(5, 0, 0), Vector3(4.0, 0, 0)), "outside the ring")
	assert_false(WeaponRules.salt_blocks(c, 2.5, Vector3(1, 0, 0), Vector3(0.5, 0, 0)), "inside")

func test_in_zone() -> void:
	assert_true(WeaponRules.in_zone(Vector3(1, 0, 1), 2.0, Vector3(2, 5, 2)), "height ignored")
	assert_false(WeaponRules.in_zone(Vector3.ZERO, 2.0, Vector3(3, 0, 0)))

# ---------------- MinionHealth ----------------
func test_damage_death_and_pip() -> void:
	var h := MinionHealth.new(60.0)
	watch_signals(h)
	assert_false(h.pip_visible(), "no pip before it is hit")
	assert_eq(h.damage(35.0), 35.0)
	assert_true(h.pip_visible())
	assert_almost_eq(h.fraction(), 25.0 / 60.0, 0.001)
	assert_eq(h.damage(35.0), 25.0, "only what is left")
	assert_true(h.dead)
	assert_signal_emitted(h, "died")
	assert_eq(h.damage(10.0), 0.0, "the dead take nothing")
	assert_false(h.pip_visible(), "no pip over a corpse")

func test_pip_hides_after_a_few_seconds() -> void:
	var h := MinionHealth.new(100.0)
	h.damage(10.0)
	h.tick(MinionHealth.PIP_SHOW_TIME + 0.1)
	assert_false(h.pip_visible())

func test_burning_deals_10_per_second_and_expires() -> void:
	var h := MinionHealth.new(100.0)
	h.ignite()
	assert_true(h.is_burning())
	for i in 60:
		h.tick(1.0 / 60.0)
	assert_almost_eq(h.health, 90.0, 0.3)
	for i in 60 * 4:
		h.tick(1.0 / 60.0)
	assert_false(h.is_burning())
	assert_almost_eq(h.health, 100.0 - WeaponRules.BURN_TIME * WeaponRules.BURN_DPS, 0.5, "total burn = BURN_TIME x DPS")

func test_burn_can_kill() -> void:
	var h := MinionHealth.new(15.0)
	h.ignite(5.0)
	for i in 120:
		h.tick(1.0 / 60.0)
	assert_true(h.dead)
	assert_false(h.is_burning())

func test_slow_scales_speed_and_wears_off() -> void:
	var h := MinionHealth.new(50.0)
	assert_eq(h.speed_scale(), 1.0)
	h.slow(0.45, 1.0)
	assert_eq(h.speed_scale(), 0.45)
	h.tick(1.1)
	assert_eq(h.speed_scale(), 1.0)

# ---------------- Vitals.spend ----------------
func test_spend_stamina_exhaustion_and_regen_delay() -> void:
	var v := Vitals.new()
	assert_true(v.spend(20.0))
	assert_eq(v.stamina, 80.0)
	v.tick(0.5, false)
	assert_eq(v.stamina, 80.0, "regeneration waits REGEN_DELAY after an action")
	v.tick(1.0, false)
	assert_gt(v.stamina, 80.0)
	v.stamina = 10.0
	assert_false(v.spend(15.0), "not enough")
	assert_eq(v.stamina, 10.0)
	v.stamina = 15.0
	assert_true(v.spend(15.0))
	assert_true(v.exhausted, "emptying the bar exhausts")
	assert_false(v.spend(1.0), "no actions while exhausted")

# ---------------- Hotbar ----------------
func _grid_with(ids: Array) -> GridInventory:
	var g := GridInventory.new()
	for id in ids:
		g.add(id, 1)
	return g

func test_equip_fills_first_empty_slot_and_selects() -> void:
	var g := _grid_with([&"silver_stake", &"fire_flask"])
	var hb := Hotbar.new()
	assert_eq(hb.equip(&"silver_stake", g), 0)
	assert_eq(hb.equipped(), &"silver_stake")
	assert_eq(hb.equip(&"fire_flask", g), 1)
	assert_eq(hb.equipped(), &"fire_flask")
	assert_eq(hb.equip(&"silver_stake", g), 0, "already in a slot: just selects it")
	assert_eq(hb.slots, [&"silver_stake", &"fire_flask", &"", &""] as Array[StringName])

func test_cannot_equip_materials_or_missing_items() -> void:
	var g := _grid_with([&"silver"])
	var hb := Hotbar.new()
	assert_eq(hb.equip(&"silver", g), -1)
	assert_eq(hb.equip(&"silver_stake", g), -1, "not in the backpack")
	assert_eq(hb.equipped(), &"")

func test_select_unequips_with_an_empty_slot_and_wheel_cycles() -> void:
	var g := _grid_with([&"silver_stake"])
	var hb := Hotbar.new()
	hb.equip(&"silver_stake", g)
	hb.select(2)
	assert_eq(hb.equipped(), &"", "an empty slot means hands free")
	hb.select(0)
	hb.cycle(1)
	assert_eq(hb.selected, 1)
	hb.cycle(-1)
	hb.cycle(-1)
	assert_eq(hb.selected, 3, "wraps")

func test_full_hotbar_replaces_the_selected_slot() -> void:
	var g := _grid_with([&"silver_stake", &"fire_flask", &"salt_ring", &"iron_nails", &"bandage"])
	var hb := Hotbar.new()
	for id in [&"silver_stake", &"fire_flask", &"salt_ring", &"iron_nails"]:
		hb.equip(id, g)
	hb.select(1)
	assert_eq(hb.equip(&"bandage", g), 1)
	assert_eq(hb.slot_of(&"fire_flask"), -1)

func test_consume_removes_from_backpack_and_clears_slot() -> void:
	var g := _grid_with([&"fire_flask"])
	var hb := Hotbar.new()
	hb.equip(&"fire_flask", g)
	assert_true(hb.consume(&"fire_flask", g))
	assert_eq(g.count_of(&"fire_flask"), 0)
	assert_eq(hb.equipped(), &"")
	assert_eq(hb.slots[0], &"")
	assert_false(hb.consume(&"fire_flask", g), "nothing left")

func test_two_copies_keep_the_slot_until_the_last_is_used() -> void:
	var g := _grid_with([&"fire_flask", &"fire_flask"])
	var hb := Hotbar.new()
	hb.equip(&"fire_flask", g)
	hb.consume(&"fire_flask", g)
	assert_eq(hb.equipped(), &"fire_flask")
	hb.consume(&"fire_flask", g)
	assert_eq(hb.equipped(), &"")

func test_sync_clears_items_that_left_the_backpack() -> void:
	var g := _grid_with([&"silver_stake", &"bandage"])
	var hb := Hotbar.new()
	hb.equip(&"silver_stake", g)
	hb.equip(&"bandage", g)
	g.remove_item(&"silver_stake", 1)
	assert_true(hb.sync(g))
	assert_eq(hb.slots[0], &"")
	assert_eq(hb.equipped(), &"bandage")

func test_stake_wear_and_break() -> void:
	var g := _grid_with([&"silver_stake"])
	var hb := Hotbar.new()
	hb.equip(&"silver_stake", g)
	assert_eq(hb.uses_left(&"silver_stake"), 12)
	for i in 11:
		assert_false(hb.wear_hit(&"silver_stake", g))
	assert_eq(hb.uses_left(&"silver_stake"), 1)
	assert_true(hb.wear_hit(&"silver_stake", g), "the 12th hit breaks it")
	assert_eq(g.count_of(&"silver_stake"), 0)
	assert_eq(hb.equipped(), &"")
	assert_eq(hb.uses_left(&"silver_stake"), 12, "wear is forgotten with the item")

func test_hotbar_dict_round_trip_and_tolerance() -> void:
	var g := _grid_with([&"silver_stake", &"bandage"])
	var hb := Hotbar.new()
	hb.equip(&"silver_stake", g)
	hb.equip(&"bandage", g)
	for i in 3:
		hb.wear_hit(&"silver_stake", g)
	var d := hb.to_dict()
	var hb2 := Hotbar.new()
	assert_true(hb2.from_dict(JSON.parse_string(JSON.stringify(d))))
	assert_eq(hb2.slots, hb.slots)
	assert_eq(hb2.selected, 1)
	assert_eq(hb2.uses_left(&"silver_stake"), 9)
	assert_false(hb2.from_dict("junk"))
	assert_false(hb2.from_dict({"slots": ["a"], "selected": 0}))
	assert_true(hb2.from_dict({"slots": ["silver", "", "", ""], "selected": 0}))
	assert_eq(hb2.equipped(), &"", "unknown / non-equippable ids load as empty")

# ---------------- backpack: Equip / Use ----------------
func test_session_equip_and_unequip_toggle() -> void:
	var g := GridInventory.new()
	g.place(&"silver_stake", 0, 0)
	var vit := Vitals.new()
	var hb := Hotbar.new()
	var s := InventorySession.new(g, vit, hb)
	watch_signals(s)
	assert_true(s.is_selected_equippable())
	assert_eq(s.equip_selected(), &"equipped")
	assert_eq(hb.equipped(), &"silver_stake")
	assert_true(s.is_selected_equipped())
	assert_signal_emitted(s, "equipped")
	assert_eq(s.equip_selected(), &"unequipped")
	assert_eq(hb.equipped(), &"")
	assert_eq(hb.slot_of(&"silver_stake"), -1)

func test_session_use_equips_tools_and_heals_with_bandage() -> void:
	var g := GridInventory.new()
	g.place(&"fire_flask", 0, 0)
	g.place(&"bandage", 3, 0)
	var vit := Vitals.new()
	var hb := Hotbar.new()
	var s := InventorySession.new(g, vit, hb)
	assert_eq(s.use_selected(), &"equipped", "Use on a weapon equips it")
	hb.equip(&"bandage", g)
	vit.damage(50.0)
	s.set_cursor(3, 0)
	assert_eq(s.use_selected(), &"used", "Use on a bandage still heals")
	assert_eq(vit.health, 90.0, "heals 40")
	assert_eq(hb.slot_of(&"bandage"), -1, "the used bandage left the hotbar too")

func test_session_equip_refuses_materials_and_while_holding() -> void:
	var g := GridInventory.new()
	g.place(&"salt", 0, 0)
	g.place(&"silver_stake", 2, 0)
	var hb := Hotbar.new()
	var s := InventorySession.new(g, Vitals.new(), hb)
	assert_eq(s.equip_selected(), &"unusable")
	s.set_cursor(2, 0)
	s.confirm()
	assert_eq(s.equip_selected(), &"none", "not while a item is held")
	s.cancel()

func test_session_without_hotbar_cannot_equip() -> void:
	var g := GridInventory.new()
	g.place(&"silver_stake", 0, 0)
	assert_eq(InventorySession.new(g).equip_selected(), &"unusable")

# ---------------- WeaponState ----------------
func test_stake_swing_timing_and_stamina() -> void:
	var w := WeaponState.new()
	var v := Vitals.new()
	assert_eq(w.begin(&"silver_stake", v), &"started")
	assert_eq(v.stamina, 80.0, "20 stamina per swing")
	assert_eq(w.begin(&"silver_stake", v), &"busy")
	var fired := false
	var t := 0.0
	while t < 0.5 and not fired:
		fired = w.tick(1.0 / 60.0) == &"fire"
		t += 1.0 / 60.0
	assert_true(fired)
	assert_almost_eq(t, WeaponRules.STAKE_WINDUP, 0.03, "the blow lands after the 0.35 s windup")
	assert_true(w.is_busy(), "recovering")
	var ready := false
	for i in 90:
		if w.tick(1.0 / 60.0) == &"ready":
			ready = true
			break
	assert_true(ready)
	assert_false(w.is_busy())

func test_no_swing_when_exhausted_or_short_on_stamina() -> void:
	var w := WeaponState.new()
	var v := Vitals.new()
	v.stamina = 19.0
	assert_eq(w.begin(&"silver_stake", v), &"exhausted")
	assert_eq(v.stamina, 19.0)
	v.stamina = 100.0
	v.exhausted = true
	assert_eq(w.begin(&"silver_stake", v), &"exhausted")
	assert_false(w.is_busy())

func test_interrupt_breaks_a_windup_without_refund() -> void:
	var w := WeaponState.new()
	var v := Vitals.new()
	w.begin(&"silver_stake", v)
	w.tick(0.1)
	assert_true(w.interrupt())
	for i in 60:
		assert_ne(w.tick(1.0 / 60.0), &"fire", "an interrupted swing never lands")
	assert_eq(v.stamina, 80.0)

func test_bandage_needs_the_button_held_for_1_2_seconds() -> void:
	var w := WeaponState.new()
	var v := Vitals.new()
	assert_eq(w.begin(&"bandage", v, true), &"started")
	var done := false
	for i in 60:  # 1.0 s: not yet
		if w.tick(1.0 / 60.0, true) == &"applied":
			done = true
	assert_false(done)
	for i in 20:
		if w.tick(1.0 / 60.0, true) == &"applied":
			done = true
	assert_true(done)
	assert_eq(v.stamina, 100.0, "bandaging is not tiring")

func test_releasing_the_bandage_cancels() -> void:
	var w := WeaponState.new()
	w.begin(&"bandage", Vitals.new(), true)
	w.tick(0.5, true)
	assert_eq(w.tick(0.1, false), &"cancelled")
	assert_false(w.is_busy())

func test_shove_cooldown_stamina_and_delay() -> void:
	var w := WeaponState.new()
	var v := Vitals.new()
	assert_eq(w.try_shove(v), &"started")
	assert_eq(v.stamina, 85.0)
	assert_eq(w.try_shove(v), &"cooldown")
	var landed := false
	for i in 20:
		if w.tick(1.0 / 60.0) == &"shove":
			landed = true
	assert_true(landed, "the push lands a moment after the press")
	for i in 40:
		w.tick(1.0 / 60.0)
	assert_eq(w.try_shove(v), &"started", "0.6 s later it is ready again")
	v.stamina = 10.0
	for i in 60:
		w.tick(1.0 / 60.0)
	assert_eq(w.try_shove(v), &"exhausted")

func test_shove_is_free_of_a_weapon() -> void:
	var w := WeaponState.new()
	assert_eq(w.begin(&"silver", Vitals.new()), &"none", "materials cannot be used")

# ---------------- MinionAttack.delay ----------------
func test_attack_delay_holds_the_minion_back() -> void:
	var a := MinionAttack.new()
	a.delay(0.5)
	var started := false
	for i in 20:  # 0.33 s
		if a.tick(1.0 / 60.0, 1.0, true) == &"windup":
			started = true
	assert_false(started)
	for i in 20:
		if a.tick(1.0 / 60.0, 1.0, true) == &"windup":
			started = true
	assert_true(started, "it comes back after the delay")

# ---------------- HeldPose ----------------
func test_held_pose_phases_move_the_item() -> void:
	for style in [&"melee", &"throw", &"scatter", &"place", &"heal"]:
		var idle := HeldPose.pose(style, &"idle", 0.0, 1.0, 0.0)
		var phase := &"apply" if style == &"heal" else &"windup"
		var act := HeldPose.pose(style, phase, 0.9, 1.0, 0.0)
		assert_ne(idle.pos, act.pos, "%s moves while acting" % style)
		assert_true(is_finite((act.pos as Vector3).length()))
	var rec := HeldPose.pose(&"melee", &"recover", 0.1, 1.0, 0.0)
	assert_lt(rec.pos.z, HeldPose.idle(1.0, 0.0).pos.z - 0.05, "the stake thrusts forward")
	assert_gt(HeldPose.draw_offset(0.0).length(), HeldPose.draw_offset(0.3).length())
	assert_eq(HeldPose.draw_offset(0.3), Vector3.ZERO)

# ---------------- save ----------------
func test_hotbar_persists_in_the_save() -> void:
	ChapterState.save_path = "user://test_save_v06.json"
	ChapterState.grid.add(&"silver_stake", 1)
	ChapterState.grid.add(&"bandage", 1)
	ChapterState.equip(&"silver_stake")
	ChapterState.equip(&"bandage")
	ChapterState.hotbar.wear_hit(&"silver_stake", ChapterState.grid)
	ChapterState.hotbar.select(0)
	ChapterState.save()
	ChapterState.reset()
	assert_eq(ChapterState.hotbar.equipped(), &"", "reset empties the hotbar")
	assert_true(ChapterState.load_game())
	assert_eq(ChapterState.hotbar.equipped(), &"silver_stake")
	assert_eq(ChapterState.hotbar.slot_of(&"bandage"), 1)
	assert_eq(ChapterState.hotbar.uses_left(&"silver_stake"), 11)
	DirAccess.remove_absolute("user://test_save_v06.json")
	ChapterState.save_path = "user://save.json"

func test_old_save_without_hotbar_loads_with_empty_hotbar() -> void:
	ChapterState.save_path = "user://test_save_v06b.json"
	ChapterState.grid.add(&"silver_stake", 1)
	ChapterState.save()
	var f := FileAccess.open(ChapterState.save_path, FileAccess.READ)
	var d: Dictionary = JSON.parse_string(f.get_as_text())
	f.close()
	d.erase("hotbar")
	f = FileAccess.open(ChapterState.save_path, FileAccess.WRITE)
	f.store_string(JSON.stringify(d))
	f.close()
	ChapterState.hotbar.slots[0] = &"silver_stake"
	assert_true(ChapterState.load_game())
	assert_eq(ChapterState.hotbar.equipped(), &"")
	DirAccess.remove_absolute("user://test_save_v06b.json")
	ChapterState.save_path = "user://save.json"

func test_load_drops_hotbar_items_missing_from_the_backpack() -> void:
	ChapterState.save_path = "user://test_save_v06c.json"
	ChapterState.save()
	var f := FileAccess.open(ChapterState.save_path, FileAccess.READ)
	var d: Dictionary = JSON.parse_string(f.get_as_text())
	f.close()
	d["hotbar"] = {"slots": ["silver_stake", "", "", ""], "selected": 0, "wear": {}}
	f = FileAccess.open(ChapterState.save_path, FileAccess.WRITE)
	f.store_string(JSON.stringify(d))
	f.close()
	assert_true(ChapterState.load_game())
	assert_eq(ChapterState.hotbar.slots[0], &"", "a stake that is not in the pack cannot be equipped")
	DirAccess.remove_absolute("user://test_save_v06c.json")
	ChapterState.save_path = "user://save.json"

# ---------------- balance: a deterministic duel ----------------
## Player (stake, always swings when ready and in reach) vs a thrall that approaches at chase speed and attacks with
## the real MinionAttack timing. Returns {damage, hits_taken, kills_in, hits_landed}. `skill`: seconds the player
## waits before the first swing (reaction time).
func _duel(hp: float, react := 0.0) -> Dictionary:
	var dt := 1.0 / 60.0
	var w := WeaponState.new()
	var v := Vitals.new()
	var h := MinionHealth.new(hp)
	var atk := MinionAttack.new()
	var dist := 3.2
	var stun := 0.0
	var taken := 0.0
	var hits_taken := 0
	var landed := 0
	var t := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	while t < 20.0 and not h.dead and taken < 200.0:
		t += dt
		v.tick(dt, false)
		var ev := w.tick(dt)
		if ev == &"fire" and dist <= WeaponRules.STAKE_REACH:
			h.damage(WeaponRules.STAKE_DAMAGE)
			landed += 1
			stun = WeaponRules.STAKE_STAGGER
			atk.reset()
			dist += WeaponRules.STAKE_KNOCKBACK * WeaponRules.STAKE_KNOCKBACK / 28.0
		if not w.is_busy() and dist <= WeaponRules.STAKE_REACH and t >= react:
			w.begin(&"silver_stake", v)
		if h.dead:
			break
		if stun > 0.0:
			stun -= dt
			continue
		var e := atk.tick(dt, dist, true)
		if e == &"strike":
			taken += 30.0
			hits_taken += 1
			w.interrupt()
			dist += MinionAttack.KNOCKBACK * MinionAttack.KNOCKBACK / (2.0 * 18.0)  # the player is thrown back (Player.KNOCK_DECAY)
		if atk.phase != &"windup" and dist > 1.2:
			dist -= 3.4 * dt
	return {"damage": taken, "hits_taken": hits_taken, "kills_in": t, "hits_landed": landed, "dead": h.dead}

func test_duel_one_thrall_is_winnable_with_the_stake() -> void:
	for hp in [60.0, 75.0, 90.0]:
		var r := _duel(hp)
		gut.p("duel hp=%s -> %s" % [hp, r])
		assert_true(r.dead, "the stake kills a %d-health thrall" % hp)
		assert_lt(r.damage, 100.0, "and the player survives a single fight")
		assert_eq(r.hits_landed, ceili(hp / 35.0))

func test_duel_fights_are_costly_not_free() -> void:
	for hp in [60.0, 75.0, 90.0]:
		assert_gte(float(_duel(hp).damage), 30.0, "even a perfect fight against a %d-health thrall costs a blow" % hp)

func test_duel_two_in_a_row_without_bandages_is_too_much() -> void:
	var mean := 0.0
	for hp in [60.0, 75.0, 90.0]:
		mean += float(_duel(hp).damage) / 3.0
	gut.p("mean damage per fight (perfect play): %s" % mean)
	assert_gte(mean * 2.0, Vitals.MAX_HEALTH * 0.9, "two average fights in a row take (nearly) all the health")
	assert_lt(mean, Vitals.MAX_HEALTH * 0.6, "but one is survivable")
	# 4 hits (25-35 each) still kill: the player is a weak peasant
	assert_lte(Vitals.MAX_HEALTH / MinionAttack.DAMAGE_MIN, 4.0)

func test_duel_a_bandage_restores_a_fight_worth_of_health() -> void:
	assert_gte(Vitals.BANDAGE_HEAL, float(_duel(60.0).damage), "one bandage pays for a farmer fight")
