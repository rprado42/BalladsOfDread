extends GutTest
## v0.6-B combat with real nodes: a real Player with an equipped Silver Stake next to a real Minion on a floor.
## Strikes hurt and kill, stagger interrupts a windup, fire burns, salt blocks, exhaustion forbids, the stake breaks,
## the shove pushes without damage, bandage heals, hotbar input works, the held view follows the hotbar.

class NoiseSpy extends Node3D:
	var loudness: Array[float] = []
	func hear_noise(_pos: Vector3, l: float) -> void:
		loudness.append(l)

func before_each() -> void:
	ChapterState.reset()
	GameSettings.sprint_toggle = false

func _phys(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func _arena() -> Player:
	var floor_body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(200, 1, 200)
	cs.shape = box
	floor_body.add_child(cs)
	floor_body.position = Vector3(0, -0.5, 0)
	add_child_autofree(floor_body)
	var p: Player = load("res://scenes/player.tscn").instantiate()
	add_child_autofree(p)
	p.global_position = Vector3(0, 0.05, 0)
	await _phys(3)
	return p

## A thrall `dist` metres in front of the player (-Z). Its own brain is off unless `brain` is set.
func _minion(p: Player, dist := 1.6, variant := &"farmer", brain := false) -> Minion:
	var m: Minion = load("res://scenes/minion.tscn").instantiate()
	m.variant = variant
	m.player = p
	m.position = p.global_position + Vector3(0, 0, -dist)  # before add_child: it must not spawn inside the player
	add_child_autofree(m)
	m.set_physics_process(brain)
	await _phys(2)
	return m

func _equip(p: Player, id: StringName) -> void:
	ChapterState.grid.add(id, 1)
	ChapterState.equip(id)
	p.combat.hotbar.changed.emit()

func _swing(p: Player) -> void:
	p.combat.use_down = true
	p.combat.use_pressed()
	p.combat.use_down = false
	await _phys(30)  # windup 0.35 s + a little
	await _phys(50)  # recovery

# ---------------- equipping ----------------
func test_equipping_from_the_backpack_shows_the_held_model() -> void:
	var p := await _arena()
	assert_eq(p.combat.held_view.shown_id, &"")
	assert_false(p.combat.held_view.visible)
	ChapterState.grid.add(&"silver_stake", 1)
	var s := InventorySession.new(ChapterState.grid, ChapterState.vitals, ChapterState.hotbar)
	assert_eq(s.equip_selected(), &"equipped")
	await _phys(2)
	assert_eq(p.combat.equipped(), &"silver_stake")
	assert_eq(p.combat.held_view.shown_id, &"silver_stake")
	assert_true(p.combat.held_view.visible)
	assert_not_null(p.combat.held_view.grip.get_child(0), "the stake model is under the grip")
	ChapterState.hotbar.select(3)  # empty slot = unequip
	await _phys(2)
	assert_eq(p.combat.held_view.shown_id, &"")
	assert_false(p.combat.held_view.visible)

func test_held_view_renders_in_its_own_world_under_the_post_layer() -> void:
	var p := await _arena()
	var hv := p.combat.held_view
	assert_eq(hv.layer, -2, "below PostFX (-1): it gets the same retro look, and it is a screen overlay: no wall clipping")
	assert_true(hv.vp.own_world_3d)
	assert_true(hv.vp.transparent_bg)
	assert_eq(hv.vp.render_target_update_mode, SubViewport.UPDATE_DISABLED, "no cost with hands free")
	_equip(p, &"fire_flask")
	assert_eq(hv.vp.render_target_update_mode, SubViewport.UPDATE_ALWAYS)

func test_every_equippable_item_has_a_held_model() -> void:
	for id in WeaponRules.EQUIPPABLE:
		var m := HeldItemView.make_model(id)
		assert_gt(m.find_children("*", "MeshInstance3D", true, false).size(), 0, "%s has a mesh" % id)
		m.free()
	for mi in HeldItemView.make_model(&"silver_stake").find_children("*", "MeshInstance3D", true, false):
		assert_eq(mi.mesh.get_class(), "ArrayMesh", "hand-built mesh, no bare primitive")

func test_keys_and_wheel_select_slots() -> void:
	var p := await _arena()
	for id in [&"silver_stake", &"fire_flask", &"salt_ring"]:
		ChapterState.grid.add(id, 1)
		ChapterState.equip(id)
	var k := InputEventKey.new()
	k.keycode = KEY_1
	k.physical_keycode = KEY_1
	k.pressed = true
	p._unhandled_input(k)
	assert_eq(p.combat.equipped(), &"silver_stake")
	k.keycode = KEY_2
	k.physical_keycode = KEY_2
	p._unhandled_input(k)
	assert_eq(p.combat.equipped(), &"fire_flask")
	k.keycode = KEY_4
	k.physical_keycode = KEY_4
	p._unhandled_input(k)
	assert_eq(p.combat.equipped(), &"", "slot 4 is empty: hands free")
	var w := InputEventMouseButton.new()
	w.button_index = MOUSE_BUTTON_WHEEL_UP
	w.pressed = true
	p._unhandled_input(w)
	assert_eq(p.combat.hotbar.selected, 2, "the wheel moves through the slots")
	var rb := InputEventJoypadButton.new()
	rb.button_index = JOY_BUTTON_RIGHT_SHOULDER
	rb.pressed = true
	p._unhandled_input(rb)
	assert_eq(p.combat.hotbar.selected, 3, "RB = next")
	var lb := InputEventJoypadButton.new()
	lb.button_index = JOY_BUTTON_LEFT_SHOULDER
	lb.pressed = true
	p._unhandled_input(lb)
	p._unhandled_input(lb)
	assert_eq(p.combat.hotbar.selected, 1, "LB = previous")

func test_left_click_uses_the_item_instead_of_interacting() -> void:
	var p := await _arena()
	watch_signals(p)
	_equip(p, &"silver_stake")
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = true
	p._unhandled_input(ev)
	assert_eq(p.combat.weapon.phase, &"windup", "the click starts the swing")
	assert_signal_not_emitted(p, "interacted")
	ChapterState.hotbar.select(-1)
	p.combat.weapon.phase = &"idle"
	var ev2 := InputEventMouseButton.new()
	ev2.button_index = MOUSE_BUTTON_LEFT
	ev2.pressed = true
	p._unhandled_input(ev2)
	assert_eq(p.combat.weapon.phase, &"idle", "hands free: the click is left to interact (E still works too)")

# ---------------- stake ----------------
func test_stake_strike_hurts_a_minion_in_front() -> void:
	var p := await _arena()
	_equip(p, &"silver_stake")
	var m := await _minion(p, 1.6, &"farmer")
	watch_signals(p.combat)
	await _swing(p)
	assert_almost_eq(m.health.health, 25.0, 0.01, "60 - 35")
	assert_signal_emitted(p.combat, "struck")
	assert_gt(p.combat.hit_marker, -1.0)
	assert_eq(p.vitals.stamina < 100.0, true, "the swing cost stamina")

func test_stake_kills_after_n_hits_and_the_corpse_is_out_of_the_group() -> void:
	var p := await _arena()
	_equip(p, &"silver_stake")
	var m := await _minion(p, 1.6, &"acolyte")  # 90 health: 3 hits
	watch_signals(m, )
	await _swing(p)
	assert_false(m.dead)
	m.global_position = p.global_position + Vector3(0, 0, -1.6)
	await _swing(p)
	assert_false(m.dead, "2 hits are not enough for 90 health")
	m.global_position = p.global_position + Vector3(0, 0, -1.6)
	await _swing(p)
	assert_true(m.dead, "the third hit kills")
	assert_false(m.is_in_group("minions"), "removed from patrol / noise / heartbeat")
	assert_eq(m.collision_layer, 0, "a corpse does not block anything")
	assert_signal_emitted(m, "died_signal")
	await _phys(80)
	assert_gt(m.rig.rotation.x, 1.2, "it collapsed onto its back")

func test_nothing_in_front_means_a_whiff_and_no_wear() -> void:
	var p := await _arena()
	_equip(p, &"silver_stake")
	var m := await _minion(p, 1.6, &"farmer")
	m.global_position = p.global_position + Vector3(0, 0, 3.0)  # behind
	await _swing(p)
	assert_eq(m.health.health, 60.0)
	assert_eq(ChapterState.hotbar.uses_left(&"silver_stake"), 12, "a miss does not wear the stake")
	assert_lt(p.vitals.stamina, 100.0, "but it still tired the player")

func test_stagger_interrupts_the_minions_windup() -> void:
	var p := await _arena()
	var m := await _minion(p, 1.2, &"miller")
	m.attack.tick(0.01, 1.0, true)  # starts the windup
	assert_eq(m.attack.phase, &"windup")
	m.take_damage(WeaponRules.STAKE_DAMAGE, p.global_position, WeaponRules.STAKE_KNOCKBACK, WeaponRules.STAKE_STAGGER)
	assert_eq(m.attack.phase, &"idle", "the telegraph was cancelled")
	assert_gt(m._stun_left, 0.0, "it cannot act while staggered")
	assert_gt(m._knock.length(), 0.0, "and it is pushed back")
	assert_eq(m.health.health, 40.0)

func test_a_hit_minion_notices_the_player() -> void:
	var p := await _arena()
	var m := await _minion(p, 6.0, &"miller")
	m.brain.state = &"patrol"
	m.take_damage(35.0, p.global_position, 3.0, 0.25)
	assert_eq(m.brain.state, &"chase")

func test_combat_noise_is_loud() -> void:
	var p := await _arena()
	_equip(p, &"silver_stake")
	var m := await _minion(p, 1.6, &"farmer")
	var spy := NoiseSpy.new()
	spy.add_to_group("minions")
	add_child_autofree(spy)
	await _swing(p)
	assert_true(spy.loudness.has(WeaponRules.NOISE_HIT), "a landed blow is a LOUD noise: the neighbourhood hears it (%s)" % str(spy.loudness))

func test_no_strikes_while_exhausted() -> void:
	var p := await _arena()
	_equip(p, &"silver_stake")
	var m := await _minion(p, 1.6, &"farmer")
	p.vitals.stamina = 0.0
	p.vitals.exhausted = true
	watch_signals(p.combat)
	p.combat.use_down = true
	assert_eq(p.combat.use_pressed(), &"exhausted")
	await _phys(60)
	assert_eq(m.health.health, 60.0)
	assert_signal_emitted(p.combat, "denied")
	# partly recovered but under the cost: still no
	p.vitals.exhausted = false
	p.vitals.stamina = 19.0
	assert_eq(p.combat.use_pressed(), &"exhausted")

func test_stake_breaks_after_twelve_hits() -> void:
	var p := await _arena()
	_equip(p, &"silver_stake")
	var m := await _minion(p, 1.6, &"farmer")
	m.health = MinionHealth.new(99999.0)
	watch_signals(p.combat)
	for i in 11:
		p.combat.strike()
	assert_eq(ChapterState.grid.count_of(&"silver_stake"), 1)
	assert_eq(ChapterState.hotbar.uses_left(&"silver_stake"), 1)
	p.combat.strike()
	assert_eq(ChapterState.grid.count_of(&"silver_stake"), 0, "the 12th hit snaps it")
	assert_signal_emitted(p.combat, "stake_broke")
	assert_eq(p.combat.equipped(), &"", "hands free again")
	assert_eq(p.combat.held_view.shown_id, &"")

# ---------------- shove ----------------
func test_shove_pushes_without_damage_and_has_a_cooldown() -> void:
	var p := await _arena()
	var m := await _minion(p, 1.3, &"farmer")
	m.attack.tick(0.01, 1.0, true)
	assert_eq(m.attack.phase, &"windup")
	assert_eq(p.combat.shove(), &"started")
	assert_eq(p.combat.shove(), &"cooldown", "0.6 s cooldown")
	await _phys(14)
	assert_eq(m.health.health, 60.0, "no damage")
	assert_gt(m._knock.length(), 1.0, "pushed back")
	assert_ne(m.attack.phase, &"windup", "its attack was broken")
	assert_almost_eq(p.vitals.stamina, 85.0, 1.5)
	await _phys(40)
	assert_eq(p.combat.shove(), &"started")

func test_shove_works_with_hands_free_and_through_the_input_map() -> void:
	var p := await _arena()
	var m := await _minion(p, 1.3, &"farmer")
	var f := InputEventKey.new()
	f.keycode = KEY_F
	f.physical_keycode = KEY_F
	f.pressed = true
	p._unhandled_input(f)
	await _phys(14)
	assert_gt(m._knock.length(), 0.5)
	var rc := InputEventMouseButton.new()
	rc.button_index = MOUSE_BUTTON_RIGHT
	rc.pressed = true
	assert_true(InputMap.event_is_action(rc, &"shove"))

# ---------------- fire ----------------
func test_fire_zone_burns_and_scares_then_burns_out() -> void:
	var p := await _arena()
	var m := await _minion(p, 6.0, &"miller")
	var z := FireZone.new()
	add_child_autofree(z)
	z.global_position = m.global_position
	z.burn_minions()
	assert_true(m.health.is_burning())
	assert_true(m.is_scared(), "it runs from the fire")
	for i in 60:
		m.health.tick(1.0 / 60.0)
	assert_almost_eq(m.health.health, 65.0, 0.4, "10 damage per second")
	z.time_left = 0.01
	await _phys(3)
	assert_false(is_instance_valid(z) and z.is_inside_tree(), "the fire dies after its time")

func test_fire_flask_thrown_lands_as_a_fire_zone_and_is_consumed() -> void:
	var p := await _arena()
	_equip(p, &"fire_flask")
	p.combat.use_down = true
	p.combat.use_pressed()
	p.combat.use_down = false
	await _phys(25)  # windup done: the flask is in the air
	assert_eq(ChapterState.grid.count_of(&"fire_flask"), 0, "consumed on use")
	assert_eq(p.combat.equipped(), &"", "the slot emptied")
	await _phys(120)
	var zones := get_tree().get_nodes_in_group("fire_zones")
	assert_eq(zones.size(), 1, "the splash burns")
	var z: FireZone = zones[0]
	assert_lt(z.global_position.z, -3.0, "it landed ahead of the player")
	assert_almost_eq(z.time_left, WeaponRules.FIRE_ZONE_TIME, 1.5)

func test_burning_minion_dies_and_stops_burning() -> void:
	var p := await _arena()
	var m := await _minion(p, 6.0, &"farmer", true)
	m.health = MinionHealth.new(12.0)
	m.ignite(5.0)
	await _phys(120)
	assert_true(m.dead, "burnt to death")
	assert_null(m._fire_fx, "the flames are put out with it")

# ---------------- salt ----------------
func test_salt_ring_blocks_a_minion_for_its_duration() -> void:
	var p := await _arena()
	_equip(p, &"salt_ring")
	var m := await _minion(p, 7.0, &"farmer")
	p.combat.use_down = true
	p.combat.use_pressed()
	p.combat.use_down = false
	await _phys(30)
	var rings := get_tree().get_nodes_in_group("salt_rings")
	assert_eq(rings.size(), 1, "the ring is on the ground")
	assert_eq(ChapterState.grid.count_of(&"salt_ring"), 0, "consumed")
	var ring: SaltRing = rings[0]
	assert_eq(ring.collision_layer, WeaponRules.SALT_LAYER)
	assert_eq(p.collision_mask & WeaponRules.SALT_LAYER, 0, "the player walks through his own salt")
	assert_ne(m.collision_mask & WeaponRules.SALT_LAYER, 0, "minions collide with it")
	for i in 120:  # the minion pushes towards the player
		m.velocity = Vector3(0, 0, 3.4)
		m.move_and_slide()
		await _phys(1)
	var d := Vector2(m.global_position.x, m.global_position.z - p.global_position.z).length()
	assert_gt(d, WeaponRules.SALT_RADIUS, "it could not get inside the circle (%.2f m from the centre)" % d)
	assert_gt(d - 0.4, WeaponRules.SALT_RADIUS - 0.2 - 0.3, "stopped at the wall")
	ring.time_left = 0.05  # time runs out
	await _phys(5)
	assert_false(is_instance_valid(ring) and ring.is_inside_tree(), "the ring is gone after 12 s")
	for i in 120:
		m.velocity = Vector3(0, 0, 3.4)
		m.move_and_slide()
		await _phys(1)
	d = Vector2(m.global_position.x, m.global_position.z - p.global_position.z).length()
	assert_lt(d, 1.5, "after it expires the minion walks straight in")

func test_salt_ring_lasts_twelve_seconds() -> void:
	var r := SaltRing.new()
	assert_eq(r.time_left, 12.0)
	assert_eq(r.radius, 2.5)
	r.free()

func test_salt_ring_pushes_out_a_minion_standing_inside() -> void:
	var p := await _arena()
	var m := await _minion(p, 1.0, &"farmer")
	var r := SaltRing.new()
	add_child_autofree(r)
	r.global_position = p.global_position
	assert_gt(m._knock.length(), 1.0, "thrown out of the circle")
	assert_true(m.is_scared())

# ---------------- nails ----------------
func test_caltrops_hurt_once_and_slow() -> void:
	var p := await _arena()
	var m := await _minion(p, 6.0, &"miller")
	var c := Caltrops.new()
	add_child_autofree(c)
	c.global_position = m.global_position
	c.cross_check()
	c.cross_check()
	assert_almost_eq(m.health.health, 75.0 - WeaponRules.NAILS_DAMAGE, 0.01, "hurt once per patch")
	assert_eq(m.health.speed_scale(), WeaponRules.NAILS_SLOW)

func test_iron_nails_thrown_become_caltrops() -> void:
	var p := await _arena()
	_equip(p, &"iron_nails")
	p.combat.use_down = true
	p.combat.use_pressed()
	p.combat.use_down = false
	await _phys(25 + 120)
	assert_eq(get_tree().get_nodes_in_group("caltrops").size(), 1)
	assert_eq(ChapterState.grid.count_of(&"iron_nails"), 0)

# ---------------- bandage ----------------
func test_bandage_hold_heals_40_and_is_used_up() -> void:
	var p := await _arena()
	_equip(p, &"bandage")
	p.vitals.damage(50.0)
	p.combat.use_down = true
	assert_eq(p.combat.use_pressed(), &"started")
	await _phys(60)
	assert_eq(p.vitals.health, 50.0, "not yet after 1 s")
	await _phys(30)
	p.combat.use_down = false
	assert_eq(p.vitals.health, 90.0)
	assert_eq(ChapterState.grid.count_of(&"bandage"), 0)
	assert_eq(p.combat.equipped(), &"")

func test_releasing_early_keeps_the_bandage() -> void:
	var p := await _arena()
	_equip(p, &"bandage")
	p.vitals.damage(50.0)
	p.combat.use_down = true
	p.combat.use_pressed()
	await _phys(30)
	p.combat.use_down = false
	await _phys(60)
	assert_eq(p.vitals.health, 50.0)
	assert_eq(ChapterState.grid.count_of(&"bandage"), 1)

func test_bandage_at_full_health_is_refused() -> void:
	var p := await _arena()
	_equip(p, &"bandage")
	watch_signals(p.combat)
	p.combat.use_down = true
	assert_eq(p.combat.use_pressed(), &"healthy")
	assert_signal_emitted(p.combat, "denied")
	assert_eq(ChapterState.grid.count_of(&"bandage"), 1)

func test_getting_hit_breaks_the_windup() -> void:
	var p := await _arena()
	_equip(p, &"silver_stake")
	var m := await _minion(p, 1.6, &"farmer")
	p.combat.use_down = true
	p.combat.use_pressed()
	p.combat.use_down = false
	await _phys(8)
	p.take_hit(30.0, p.global_position + Vector3(0, 0, -2))
	await _phys(40)
	assert_eq(m.health.health, 60.0, "the interrupted swing never landed")

# ---------------- rules of engagement ----------------
func test_no_attacking_while_hidden_or_dead() -> void:
	var p := await _arena()
	_equip(p, &"silver_stake")
	p.hidden = true
	p.combat.use_down = true
	assert_eq(p.combat.use_pressed(), &"none")
	p.hidden = false
	p.vitals.damage(1000.0)
	assert_eq(p.combat.use_pressed(), &"none")

func test_strike_picks_the_nearest_minion_only() -> void:
	var p := await _arena()
	_equip(p, &"silver_stake")
	var a := await _minion(p, 2.0, &"farmer")
	var b := await _minion(p, 1.3, &"farmer")
	p.combat.strike()
	assert_eq(a.health.health, 60.0)
	assert_eq(b.health.health, 25.0)

func test_equipped_state_survives_a_level_swap_through_chapter_state() -> void:
	var p := await _arena()
	_equip(p, &"silver_stake")
	var p2: Player = load("res://scenes/player.tscn").instantiate()
	add_child_autofree(p2)
	await _phys(2)
	assert_eq(p2.combat.equipped(), &"silver_stake", "a new player (new level) starts with the same hotbar")
	assert_eq(p2.combat.held_view.shown_id, &"silver_stake")
