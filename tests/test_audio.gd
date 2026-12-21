extends GutTest

func test_every_catalog_sound_loads_and_loops_are_flagged() -> void:
	var all: Array[StringName] = []
	all.append_array(AudioCatalog.MUSIC)
	all.append_array(AudioCatalog.AMBIENCE)
	all.append_array(AudioCatalog.SFX)
	assert_eq(all.size(), 47)  # +4 lute cues (v0.5-B), +4 v0.6 (rummage, puzzle_wrong, door_bar, door_creak)
	for n in all:
		var s := AudioCatalog.stream(n)
		assert_not_null(s, "%s loads" % n)
		if s is AudioStreamOggVorbis:
			assert_eq(s.loop, AudioCatalog.LOOPS.has(n), "%s loop flag" % n)
	assert_true(AudioCatalog.stream(&"chase").loop)
	assert_true(AudioCatalog.stream(&"wind_loop").loop)
	assert_false(AudioCatalog.stream(&"bard_song").loop)
	assert_false(AudioCatalog.stream(&"bell_toll").loop)
	assert_null(AudioCatalog.stream(&"nope"))

func test_buses_exist_and_follow_settings() -> void:
	var old := [GameSettings.volume, GameSettings.music_volume, GameSettings.sfx_volume]
	GameSettings.volume = 0.5
	GameSettings.music_volume = 0.25
	GameSettings.sfx_volume = 0.75
	GameSettings.apply()
	for b in ["Master", "Music", "SFX", "Ambience"]:
		assert_ne(AudioServer.get_bus_index(b), -1, b)
	assert_almost_eq(db_to_linear(AudioServer.get_bus_volume_db(0)), 0.5, 0.01)
	assert_almost_eq(db_to_linear(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Music"))), 0.25, 0.01)
	assert_almost_eq(db_to_linear(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("SFX"))), 0.75, 0.01)
	assert_almost_eq(db_to_linear(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Ambience"))), 0.75, 0.01)
	GameSettings.volume = old[0]
	GameSettings.music_volume = old[1]
	GameSettings.sfx_volume = old[2]
	GameSettings.apply()

func test_music_and_sfx_volume_persist() -> void:
	var old_path := GameSettings.path
	var old := [GameSettings.music_volume, GameSettings.sfx_volume]
	GameSettings.path = "user://test_settings_audio.cfg"
	GameSettings.music_volume = 0.3
	GameSettings.sfx_volume = 0.6
	GameSettings.save_settings()
	GameSettings.music_volume = 1.0
	GameSettings.sfx_volume = 1.0
	GameSettings.load_settings()
	assert_almost_eq(GameSettings.music_volume, 0.3, 0.001)
	assert_almost_eq(GameSettings.sfx_volume, 0.6, 0.001)
	DirAccess.remove_absolute(GameSettings.path)
	GameSettings.path = old_path
	GameSettings.music_volume = old[0]
	GameSettings.sfx_volume = old[1]

func test_music_director_chase_override_and_lock() -> void:
	var d := MusicDirector.new()
	d.set_base(&"village_ambient")
	assert_eq(d.effective(), &"village_ambient")
	d.set_chasing(1, true)
	d.set_chasing(2, true)
	assert_eq(d.effective(), &"chase")
	d.set_chasing(1, false)
	assert_eq(d.effective(), &"chase", "still one chaser")
	d.set_chasing(2, false)
	assert_eq(d.effective(), &"village_ambient")
	d.set_chasing(3, true)
	d.set_base(&"bard_song", true)
	assert_eq(d.effective(), &"bard_song", "locked track beats chase")

func test_manager_switches_music_on_minion_state() -> void:
	AudioManager.enter_level(&"village")
	assert_eq(AudioManager.current_music, &"village_ambient")
	var m := Node3D.new()
	add_child_autofree(m)
	AudioManager.sighted = false
	AudioManager.on_minion_state(&"patrol", &"chase", m)
	assert_eq(AudioManager.current_music, &"chase")
	assert_true(AudioManager.sighted)
	AudioManager.on_minion_state(&"chase", &"search", m)
	assert_eq(AudioManager.current_music, &"village_ambient")
	AudioManager.enter_level(&"crypt")
	assert_eq(AudioManager.current_music, &"crypt_tension")
	assert_eq(AudioManager.default_surface, &"stone")
	AudioManager.on_narrator_line(&"song_title")
	assert_eq(AudioManager.current_music, &"bard_song")
	AudioManager.enter_level(&"menu")
	assert_eq(AudioManager.current_music, &"menu_theme")

func test_minion_signal_drives_manager() -> void:
	AudioManager.enter_level(&"village")
	var m: Minion = load("res://scenes/minion.tscn").instantiate()
	add_child_autofree(m)
	m.brain.state = &"chase"
	m.state_changed.emit(&"patrol", &"chase")
	assert_eq(AudioManager.current_music, &"chase")
	m.reset_after_catch()
	assert_eq(AudioManager.current_music, &"village_ambient")
	m.state_changed.emit(&"patrol", &"chase")
	m.free()
	assert_eq(AudioManager.current_music, &"village_ambient", "freed minion stops the chase")

func test_ambience_scheduler_interval_30_to_90() -> void:
	var s := AmbienceScheduler.new([&"crow_distant", &"bell_toll"] as Array[StringName], 7)
	for i in 200:
		var t := s.next_interval()
		assert_between(t, 30.0, 90.0)
	var fired := {}
	for i in 5000:
		var ev := s.tick(1.0)
		if ev != &"":
			fired[ev] = true
	assert_true(fired.has(&"crow_distant") and fired.has(&"bell_toll"))
	var s2 := AmbienceScheduler.new([&"creak"] as Array[StringName], 3)
	assert_between(s2.time_left(), 30.0, 90.0)
	assert_eq(s2.tick(29.9), &"", "never fires before 30 s")

func test_village_ambience_layers() -> void:
	AudioManager.enter_level(&"village")
	assert_true(AudioManager.ambience_loops.has(&"wind_loop"))
	assert_true(AudioManager.ambience_loops.has(&"night_insects"))
	assert_not_null(AudioManager.scheduler)
	AudioManager.enter_level(&"crypt")
	assert_false(AudioManager.ambience_loops.has(&"wind_loop"))

func test_footstep_timer_crouch_is_slower_and_quieter() -> void:
	var t := FootstepTimer.new()
	var walk := 0
	for i in 100:
		if t.advance(0.1, false, true):
			walk += 1
	var c := FootstepTimer.new()
	var crouch := 0
	for i in 100:
		if c.advance(0.1, true, true):
			crouch += 1
	assert_eq(walk, int(10.0 / FootstepTimer.STRIDE_WALK))
	assert_gt(crouch, walk, "shorter stride when crouched")
	assert_lt(FootstepTimer.volume_db(true), FootstepTimer.volume_db(false))
	assert_lt(FootstepTimer.loudness(true), FootstepTimer.loudness(false))
	assert_false(FootstepTimer.new().advance(5.0, false, false), "no steps in the air")
	assert_false(FootstepTimer.new().advance(0.0, false, true), "no steps standing still")

func test_footstep_variants_and_surface() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var last := 0
	for i in 200:
		var v := AudioCatalog.pick_variant(last, rng)
		assert_between(v, 1, 3)
		assert_ne(v, last)
		last = v
	for s in AudioCatalog.SURFACES:
		for v in range(1, 4):
			assert_not_null(AudioCatalog.stream(AudioCatalog.footstep_name(s, v)))
	var n := Node.new()
	add_child_autofree(n)
	assert_eq(AudioCatalog.surface_of(n, &"dirt"), &"dirt")
	n.add_to_group("surface_wood")
	assert_eq(AudioCatalog.surface_of(n, &"dirt"), &"wood")
	var m := Node.new()
	add_child_autofree(m)
	m.set_meta("surface", "stone")
	assert_eq(AudioCatalog.surface_of(m, &"dirt"), &"stone")

func test_heartbeat_speeds_up_when_near() -> void:
	var far := AudioCatalog.heartbeat_mix(30.0, false)
	var mid := AudioCatalog.heartbeat_mix(10.0, false)
	var near := AudioCatalog.heartbeat_mix(2.0, false)
	assert_lt(far.volume_db, -50.0)
	assert_gt(near.pitch_scale, mid.pitch_scale)
	assert_gt(mid.pitch_scale, 0.9)
	assert_gt(near.volume_db, mid.volume_db)
	assert_gt(AudioCatalog.heartbeat_mix(2.0, true).pitch_scale, near.pitch_scale)

func test_play_sfx_unknown_and_known() -> void:
	assert_false(AudioManager.play_sfx(&"does_not_exist"))
	assert_true(AudioManager.play_sfx(&"pickup"))
	assert_true(AudioManager.play_sfx(&"door_open", Vector3(1, 0, 2)))

func test_player_footstep_feeds_noise_emitter() -> void:
	var p: Player = load("res://scenes/player.tscn").instantiate()
	add_child_autofree(p)
	assert_true(p.is_in_group("player"))
	var listener := FakeListener.new()
	listener.add_to_group("minions")
	add_child_autofree(listener)
	p._footstep()
	assert_eq(listener.heard.size(), 1)
	assert_almost_eq(listener.heard[0], FootstepTimer.LOUDNESS_WALK, 0.001)
	p._crouching = true
	p._footstep()
	assert_almost_eq(listener.heard[1], FootstepTimer.LOUDNESS_CROUCH, 0.001)

class FakeListener extends Node:
	var heard: Array[float] = []
	func hear_noise(_pos: Vector3, loudness: float) -> void:
		heard.append(loudness)
