extends GutTest
## v0.4 part 2 gameplay rules wired together: sprint + noise, minion contact damage and death, health and
## backpack persistence.

const StateScript := preload("res://scripts/core/chapter_state.gd")
const PATH := "user://test_save_v04.json"

func before_each() -> void:
	ChapterState.reset()
	GameSettings.sprint_toggle = false
	Input.action_release(&"move_forward")
	Input.action_release(&"sprint")

func after_each() -> void:
	Input.action_release(&"move_forward")
	Input.action_release(&"sprint")
	GameSettings.sprint_toggle = false
	DirAccess.remove_absolute(PATH)

# ---- helpers
func _phys(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

class NoiseSpy extends Node:
	var loudness: Array[float] = []
	func hear_noise(_pos: Vector3, l: float) -> void:
		loudness.append(l)

func _arena() -> Dictionary:
	var floor_body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(200, 1, 200)
	cs.shape = box
	floor_body.add_child(cs)
	floor_body.position = Vector3(0, -0.5, 0)
	add_child_autofree(floor_body)
	var spy := NoiseSpy.new()
	spy.add_to_group("minions")
	add_child_autofree(spy)
	var p: Player = load("res://scenes/player.tscn").instantiate()
	add_child_autofree(p)
	p.global_position = Vector3(0, 0.05, 0)
	await _phys(3)
	return {"player": p, "spy": spy}

func _key(code: Key, pressed := true) -> InputEventKey:
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	e.pressed = pressed
	return e

# ================= sprint =================
func test_sprint_spends_stamina_and_moves_faster() -> void:
	var a := await _arena()
	var p: Player = a.player
	Input.action_press(&"move_forward")
	var z0 := p.global_position.z
	await _phys(30)
	var walked := absf(p.global_position.z - z0)
	assert_false(p.sprinting)
	assert_eq(ChapterState.vitals.stamina, Vitals.MAX_STAMINA)
	Input.action_press(&"sprint")
	z0 = p.global_position.z
	await _phys(30)
	var ran := absf(p.global_position.z - z0)
	assert_true(p.sprinting)
	assert_gt(ran, walked * 1.4)
	assert_lt(ChapterState.vitals.stamina, Vitals.MAX_STAMINA - 5.0)

func test_sprint_needs_movement_and_stops_at_zero_stamina() -> void:
	var a := await _arena()
	var p: Player = a.player
	Input.action_press(&"sprint")
	await _phys(10)
	assert_false(p.sprinting, "standing still: no sprint")
	assert_eq(ChapterState.vitals.stamina, Vitals.MAX_STAMINA)
	Input.action_press(&"move_forward")
	ChapterState.vitals.stamina = 3.0  # below the start threshold
	await _phys(10)
	assert_false(p.sprinting)

func test_exhaustion_blocks_sprint_in_game_and_plays_breath_cue() -> void:
	var a := await _arena()
	var p: Player = a.player
	watch_signals(ChapterState.vitals)
	Input.action_press(&"move_forward")
	Input.action_press(&"sprint")
	ChapterState.vitals.stamina = Vitals.SPRINT_START_MIN + 0.5
	await _phys(40)
	assert_signal_emitted(ChapterState.vitals, "exhausted_started")
	assert_true(ChapterState.vitals.exhausted)
	assert_false(p.sprinting, "locked out while exhausted")
	p._on_exhausted()
	assert_eq(AudioManager.last_sfx, &"whisper", "out-of-breath cue")

func test_sprint_footsteps_make_more_noise_than_walking() -> void:
	var a := await _arena()
	var spy: NoiseSpy = a.spy
	Input.action_press(&"move_forward")
	await _phys(80)
	assert_gt(spy.loudness.size(), 0)
	var walk_max: float = spy.loudness.max()
	assert_almost_eq(walk_max, FootstepTimer.LOUDNESS_WALK, 0.001)
	spy.loudness.clear()
	Input.action_press(&"sprint")
	await _phys(80)
	assert_gt(spy.loudness.size(), 0)
	assert_almost_eq(float(spy.loudness.max()), FootstepTimer.LOUDNESS_SPRINT, 0.001)

func test_sprint_toggle_option_latches_until_you_stop() -> void:
	GameSettings.sprint_toggle = true
	var a := await _arena()
	var p: Player = a.player
	Input.action_press(&"move_forward")
	get_viewport().push_input(_key(KEY_SHIFT, true))
	get_viewport().push_input(_key(KEY_SHIFT, false))
	await _phys(15)
	assert_true(p.sprinting, "still sprinting without holding the key")
	Input.action_release(&"move_forward")
	await _phys(5)
	assert_false(p.sprinting)
	Input.action_press(&"move_forward")
	await _phys(5)
	assert_false(p.sprinting, "stopping cleared the latch")

# ================= being hit =================
func test_take_hit_damages_knocks_back_and_reports_kill() -> void:
	var a := await _arena()
	var p: Player = a.player
	var seen := []
	p.hurt.connect(func(amount: float, killed: bool) -> void: seen.append([amount, killed]))
	var z0 := p.global_position.z
	var killed := p.take_hit(30.0, Vector3(0, 0, -2.0), MinionAttack.KNOCKBACK)
	assert_false(killed)
	assert_eq(ChapterState.vitals.health, 70.0)
	assert_eq(seen, [[30.0, false]])
	await _phys(6)
	assert_gt(p.global_position.z, z0 + 0.2, "pushed away from the attacker")
	assert_gt(AudioManager.heart_boost, 0.9)
	p.take_hit(30.0, Vector3(0, 0, -2.0))
	assert_true(p.take_hit(30.0, Vector3(0, 0, -2.0)) == false or ChapterState.vitals.health <= 10.0)
	assert_true(p.take_hit(30.0, Vector3(0, 0, -2.0)))

# ---- minion in the village
func _village_game() -> Node:
	var g: Node = load("res://scenes/game.tscn").instantiate()
	add_child_autofree(g)
	await get_tree().process_frame
	return g

func _prep_minion(g: Node) -> Dictionary:
	var v: Node = g.level
	var m: Minion = v.get_node("Minions").get_child(0)
	var p: Player = v.player
	p.global_position = Vector3(0, 0.1, 30)
	m.global_position = p.global_position + Vector3(1.0, 0, 0)
	m.brain.state = &"chase"
	m._grace = 0.0
	return {"v": v, "m": m, "p": p}

func test_minion_contact_attack_telegraphs_then_hurts_once_per_cooldown() -> void:
	var g := await _village_game()
	var d := _prep_minion(g)
	var m: Minion = d.m
	var p: Player = d.p
	var hurt_amounts := []
	p.hurt.connect(func(a: float, _k: bool) -> void: hurt_amounts.append(a))
	m._physics_process(0.016)
	assert_eq(m.attack.phase, &"windup")
	assert_eq(ChapterState.vitals.health, 100.0, "no damage during the telegraph")
	assert_eq(m.velocity, Vector3.ZERO, "stops to wind up")
	m._physics_process(MinionAttack.WINDUP + 0.05)
	assert_eq(hurt_amounts.size(), 1)
	assert_between(hurt_amounts[0], 25.0, 35.0)
	assert_eq(ChapterState.vitals.health, 100.0 - hurt_amounts[0])
	m._physics_process(0.3)
	m._physics_process(0.3)
	assert_eq(hurt_amounts.size(), 1, "cooldown")
	m._physics_process(MinionAttack.COOLDOWN)
	m._physics_process(0.016)
	m._physics_process(MinionAttack.WINDUP + 0.05)
	assert_eq(hurt_amounts.size(), 2)

func test_hiding_player_is_not_attacked_and_far_player_neither() -> void:
	var g := await _village_game()
	var d := _prep_minion(g)
	var m: Minion = d.m
	var p: Player = d.p
	p.hidden = true
	m._physics_process(0.016)
	assert_eq(m.attack.phase, &"idle")
	p.hidden = false
	m.global_position = p.global_position + Vector3(6, 0, 0)
	m._physics_process(0.016)
	assert_eq(m.attack.phase, &"idle")

func test_patrolling_minion_never_attacks() -> void:
	var g := await _village_game()
	var d := _prep_minion(g)
	var m: Minion = d.m
	m.brain.state = &"patrol"
	m._physics_process(0.016)
	assert_eq(m.attack.phase, &"idle")

func test_fatal_hit_respawns_with_full_health_keeping_clues_and_backpack() -> void:
	var g := await _village_game()
	var d := _prep_minion(g)
	var v: Node = d.v
	var m: Minion = d.m
	var p: Player = d.p
	ChapterState.registry.add(&"silver_pistol_mark")
	ChapterState.grid.add(&"salt", 2)
	ChapterState.grid.add(&"silver_stake")
	v.get_node("Checkpoints/CP_Crossroads").reached.emit(v.get_node("Checkpoints/CP_Crossroads"))
	ChapterState.vitals.health = 20.0  # one hit from death
	var died := [false]
	v.player_died.connect(func() -> void: died[0] = true)
	m._physics_process(0.016)
	m._physics_process(MinionAttack.WINDUP + 0.05)
	assert_true(died[0])
	assert_eq(ChapterState.vitals.health, Vitals.MAX_HEALTH, "full health after the respawn")
	assert_lt(p.global_position.distance_to(v.get_node("Checkpoints/CP_Crossroads").global_position), 0.1)
	assert_true(ChapterState.registry.has(&"silver_pistol_mark"))
	assert_eq(ChapterState.grid.count_of(&"salt"), 2)
	assert_eq(ChapterState.grid.count_of(&"silver_stake"), 1)
	assert_eq(m.attack.phase, &"idle", "minions reset after the respawn")

func test_health_does_not_regenerate_by_itself() -> void:
	var a := await _arena()
	ChapterState.vitals.damage(50.0)
	await _phys(60)
	assert_eq(ChapterState.vitals.health, 50.0)

func test_bandage_in_backpack_restores_40() -> void:
	ChapterState.grid.add(&"cloth", 2)
	assert_true(ChapterState.grid.craft(&"bandage").ok)
	ChapterState.vitals.damage(55.0)
	var s := InventorySession.new(ChapterState.grid, ChapterState.vitals)
	s.set_cursor(0, 0)
	assert_eq(s.use_selected(), &"used")
	assert_eq(ChapterState.vitals.health, 85.0)

# ================= persistence =================
func _state() -> Node:
	var st = StateScript.new()
	st.save_path = PATH
	add_child_autofree(st)
	return st

func test_health_and_backpack_round_trip() -> void:
	var st := _state()
	st.vitals.damage(35.0)
	st.grid.add(&"salt", 3)
	st.grid.add(&"silver_stake")
	st.grid.rotate_at(1)
	st.grid.add(&"bandage")
	st.save()
	var o := _state()
	assert_true(o.load_game())
	assert_eq(o.vitals.health, 65.0)
	assert_eq(o.grid.totals(), st.grid.totals())
	assert_eq(o.grid.entries.size(), st.grid.entries.size())
	for i in st.grid.entries.size():
		assert_eq(o.grid.entries[i], st.grid.entries[i])

func test_load_keeps_the_same_vitals_object() -> void:
	var st := _state()
	st.vitals.damage(10.0)
	st.save()
	var o := _state()
	var ref: Vitals = o.vitals
	assert_true(o.load_game())
	assert_same(o.vitals, ref, "Player / HUD hold the reference")
	assert_eq(ref.health, 90.0)

func test_reset_restores_health_and_empties_backpack() -> void:
	var st := _state()
	st.vitals.damage(80.0)
	st.grid.add(&"salt")
	st.reset()
	assert_eq(st.vitals.health, Vitals.MAX_HEALTH)
	assert_true(st.grid.is_empty())

func test_old_save_without_grid_or_health_loads_into_the_backpack() -> void:
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	f.store_string('{"clues":["silver_pistol_mark"],"inventory":{"salt":2,"cloth":1},"crafted":["silver_stake"],"checkpoint":"CP_Start","collected":[]}')
	f.close()
	var st := _state()
	assert_true(st.load_game())
	assert_eq(st.grid.count_of(&"salt"), 2)
	assert_eq(st.grid.count_of(&"cloth"), 1)
	assert_eq(st.grid.count_of(&"silver_stake"), 1, "crafted items of an old save are put in the pack")
	assert_eq(st.vitals.health, Vitals.MAX_HEALTH)
	assert_eq(st.crafted_items().size(), 1)

func test_bad_grid_or_health_rejects_the_whole_save() -> void:
	var base := '"clues":[],"inventory":{},"crafted":[],"checkpoint":"CP_Start","collected":[]'
	for extra in [',"grid":5', ',"grid":{"items":[{"id":"bogus","x":0,"y":0,"count":1}]}', ',"health":"high"',
			',"grid":{"items":[{"id":"salt","x":99,"y":0,"count":1}]}']:
		var f := FileAccess.open(PATH, FileAccess.WRITE)
		f.store_string("{" + base + extra + "}")
		f.close()
		var st := _state()
		st.vitals.damage(10.0)
		assert_false(st.load_game(), extra)
		assert_eq(st.vitals.health, 90.0, "state untouched")

func test_saved_zero_health_loads_as_full() -> void:
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	f.store_string('{"clues":[],"inventory":{},"crafted":[],"checkpoint":"CP_Start","collected":[],"health":0}')
	f.close()
	var st := _state()
	assert_true(st.load_game())
	assert_eq(st.vitals.health, Vitals.MAX_HEALTH)

func test_craft_all_uses_the_grid_and_records_history() -> void:
	var st := _state()
	st.grid.add(&"silver")
	st.grid.add(&"wood", 2)
	st.grid.add(&"salt")
	st.grid.add(&"cloth", 2)
	st.craft_all()
	assert_eq(st.crafted, [&"silver_stake", &"salt_ring"] as Array[StringName])
	assert_eq(st.grid.count_of(&"silver_stake"), 1)
	assert_eq(st.grid.count_of(&"wood"), 1)
	assert_true(st.journal.is_done(&"crafted"))
