extends Node
## Autoload "AudioManager": music (crossfading, chase override), SFX (2D/3D),
## looping + random ambience, heartbeat. Pure decisions live in AudioCatalog,
## MusicDirector, AmbienceScheduler and FootstepTimer. Safe under the headless
## dummy audio driver (players just do nothing audible).

const SILENT_DB := -60.0
const MUSIC_FADE := 1.5
const CHASE_FADE_IN := 0.6
const CHASE_FADE_OUT := 2.5

var director := MusicDirector.new()
var current_music: StringName = &""
var default_surface: StringName = &"dirt"
var level: StringName = &""
var sighted := false           # first-sighting stinger already played
var scheduler: AmbienceScheduler
var ambience_loops := {}       # name -> AudioStreamPlayer
var last_sfx: StringName = &""  # for tests / debugging

var _music_a: AudioStreamPlayer
var _music_b: AudioStreamPlayer
var _active: AudioStreamPlayer
var _tween: Tween
var _heart: AudioStreamPlayer
var _heart_t := 0.0
var _rng := RandomNumberGenerator.new()
var _last_step := 0
var hide_inside := false  # the player is inside a hiding spot: muffled mix, heartbeat up (see set_hide_state)
var hide_holding := false  # ... and is holding their breath: heartbeat damped
var _muffle: AudioEffectLowPassFilter
var heart_boost := 0.0  # 0..1, set to 1 when the player is hurt; decays over HEART_BOOST_TIME seconds
const HEART_BOOST_TIME := 4.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rng.randomize()
	AudioBuses.ensure()
	_music_a = _make_player(&"Music")
	_music_b = _make_player(&"Music")
	_active = _music_a
	_heart = _make_player(&"SFX")
	_heart.stream = AudioCatalog.stream(&"heartbeat")
	GameSettings.apply()  # buses exist now: push the saved volumes

func _make_player(bus: StringName) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = bus
	p.volume_db = SILENT_DB
	add_child(p)
	return p

# ---------- levels ----------
## Called when the scene changes: &"menu", &"village" or &"crypt".
func enter_level(p_level: StringName) -> void:
	level = p_level
	set_hide_state(false, false)
	director.clear_chasers()
	stop_ambience()
	match p_level:
		&"menu":
			default_surface = &"dirt"
			play_music(&"menu_theme")
		&"village":
			default_surface = &"dirt"
			play_music(&"village_ambient")
			start_village_ambience()
		&"crypt":
			default_surface = &"stone"
			play_music(&"crypt_tension")
			start_crypt_ambience()

func reset_session() -> void:
	sighted = false

# ---------- music ----------
func play_music(name: StringName, fade := MUSIC_FADE) -> void:
	director.set_base(name, name == &"bard_song")
	_refresh_music(fade)

func stop_music(fade := MUSIC_FADE) -> void:
	director.set_base(&"", false)
	_refresh_music(fade)

## Narrator hook: starts the bard song with the song title line.
func on_narrator_line(key: StringName) -> void:
	var m := AudioCatalog.music_for_line(key)
	if m != &"":
		play_music(m, 2.0)

func _refresh_music(fade: float) -> void:
	var want := director.effective()
	if want == current_music:
		return
	var was_chase := current_music == &"chase"
	current_music = want
	var out := _active
	var inc := _music_b if _active == _music_a else _music_a
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween().set_parallel(true)
	if want != &"":
		inc.stream = AudioCatalog.stream(want)
		inc.volume_db = SILENT_DB
		if inc.stream != null:
			inc.play()
		var f := CHASE_FADE_IN if want == &"chase" else fade
		_tween.tween_property(inc, "volume_db", 0.0, f)
		_active = inc
	var fo := CHASE_FADE_OUT if was_chase else (CHASE_FADE_IN if want == &"chase" else fade)
	_tween.tween_property(out, "volume_db", SILENT_DB, fo)
	_tween.chain().tween_callback(func() -> void:
		if out != _active:
			out.stop())

# ---------- minions ----------
func watch_minion(m: Node) -> void:
	if m.has_signal("state_changed"):
		m.state_changed.connect(on_minion_state.bind(m))
	m.tree_exiting.connect(func() -> void:
		director.set_chasing(m.get_instance_id(), false)
		_refresh_music(CHASE_FADE_OUT))

func on_minion_state(prev: StringName, new: StringName, m: Node) -> void:
	var was := prev == &"chase"
	var now := new == &"chase"
	director.set_chasing(m.get_instance_id(), now)
	var pos = m.global_position if m is Node3D and m.is_inside_tree() else null
	if now and not was:
		if not sighted:
			sighted = true
			play_sfx(&"stinger", null, -6.0)
		play_sfx(&"minion_chase_screech", pos)
	elif new == &"investigate" and prev == &"patrol":
		play_sfx(&"minion_alert", pos, -8.0)
	_refresh_music(CHASE_FADE_OUT if was else CHASE_FADE_IN)

# ---------- SFX ----------
## One-shot. `position` (Vector3) makes it 3D; null plays it flat. Returns false if unknown.
func play_sfx(name: StringName, position: Variant = null, volume_db := 0.0, bus: StringName = &"SFX", pitch := 1.0) -> bool:
	var s := AudioCatalog.stream(name)
	if s == null:
		return false
	last_sfx = name
	if position is Vector3 and is_inside_tree():
		var p3 := AudioStreamPlayer3D.new()
		p3.stream = s
		p3.bus = bus
		p3.volume_db = volume_db
		p3.pitch_scale = pitch
		p3.unit_size = 8.0
		p3.max_distance = 50.0
		add_child(p3)
		p3.global_position = position
		p3.finished.connect(p3.queue_free)
		p3.play()
	else:
		var p := AudioStreamPlayer.new()
		p.stream = s
		p.bus = bus
		p.volume_db = volume_db
		p.pitch_scale = pitch
		add_child(p)
		p.finished.connect(p.queue_free)
		p.play()
	return true

func play_footstep(surface: StringName, crouching: bool, position: Variant = null, sprinting := false) -> void:
	_last_step = AudioCatalog.pick_variant(_last_step, _rng)
	play_sfx(AudioCatalog.footstep_name(surface, _last_step), position, FootstepTimer.volume_db(crouching, sprinting))

# ---------- ambience ----------
## Starts a looping ambience layer (no-op if already playing).
func play_ambience(name: StringName, volume_db := 0.0, fade := 3.0) -> void:
	if ambience_loops.has(name):
		return
	var s := AudioCatalog.stream(name)
	if s == null:
		return
	var p := _make_player(&"Ambience")
	p.stream = s
	p.play()
	create_tween().tween_property(p, "volume_db", volume_db, fade)
	ambience_loops[name] = p

func stop_ambience(fade := 1.5) -> void:
	for n in ambience_loops.keys():
		var p: AudioStreamPlayer = ambience_loops[n]
		var tw := create_tween()
		tw.tween_property(p, "volume_db", SILENT_DB, fade)
		tw.tween_callback(p.queue_free)
	ambience_loops.clear()
	scheduler = null

func start_village_ambience() -> void:
	play_ambience(&"wind_loop", -6.0)
	play_ambience(&"night_insects", -12.0)
	scheduler = AmbienceScheduler.new([&"crow_distant", &"bell_toll"] as Array[StringName])

func start_crypt_ambience() -> void:
	scheduler = AmbienceScheduler.new([&"creak", &"whisper"] as Array[StringName])

func _play_scheduled(name: StringName) -> void:
	var pos = null
	var pl := get_tree().get_first_node_in_group("player") as Node3D
	if pl != null and name != &"whisper":
		var a := _rng.randf() * TAU  # somewhere 30-45 m away
		pos = pl.global_position + Vector3(cos(a), 4.0, sin(a)) * _rng.randf_range(30.0, 45.0)
	var db := -10.0 if name == &"whisper" else -4.0
	play_sfx(name, pos, db, &"Ambience")

# ---------- hiding ----------
## Called every frame by the Player while hidden. Inside a spot everything is muffled (low-pass on Master) and the
## heartbeat is up; holding breath damps the heart.
func set_hide_state(inside: bool, holding: bool) -> void:
	if inside == hide_inside and holding == hide_holding:
		return
	hide_inside = inside
	hide_holding = holding
	if _muffle == null:
		_muffle = AudioEffectLowPassFilter.new()
		_muffle.cutoff_hz = 20500.0
		AudioServer.add_bus_effect(0, _muffle)
	var tw := create_tween()
	tw.tween_property(_muffle, "cutoff_hz", 1300.0 if inside else 20500.0, 0.35)

# ---------- heartbeat ----------
func _process(delta: float) -> void:
	if scheduler != null:
		var ev := scheduler.tick(delta)
		if ev != &"":
			_play_scheduled(ev)
	heart_boost = maxf(0.0, heart_boost - delta / HEART_BOOST_TIME)
	_heart_t -= delta
	if _heart_t <= 0.0:
		_heart_t = 0.15
		_update_heartbeat()

func nearest_minion_distance() -> float:
	var pl := get_tree().get_first_node_in_group("player") as Node3D
	if pl == null:
		return INF
	var best := INF
	for m in get_tree().get_nodes_in_group("minions"):
		if m is Node3D:
			best = minf(best, (m as Node3D).global_position.distance_to(pl.global_position))
	return best

func _update_heartbeat() -> void:
	var mix := AudioCatalog.heartbeat_mix(nearest_minion_distance(), director.chaser_count() > 0)
	var target: float = mix.volume_db
	var pain := maxf(heart_boost, ChapterState.vitals.low_health_factor())
	if pain > 0.0:  # hurt / nearly dead: the heart pounds regardless of minion distance
		target = maxf(target, lerpf(-22.0, -3.0, pain))
		mix.pitch_scale = maxf(mix.pitch_scale, lerpf(1.0, 1.6, pain))
	if hide_inside:  # hearing your own heart in the barrel; holding breath calms it
		target = maxf(target, -9.0 if not hide_holding else -24.0)
		if hide_holding:
			target = minf(target, -18.0)
	_heart.volume_db = lerpf(_heart.volume_db, target, 0.35)
	_heart.pitch_scale = lerpf(_heart.pitch_scale, mix.pitch_scale, 0.35)
	if target > -50.0 and not _heart.playing and _heart.stream != null:
		_heart.play()
	elif target <= -50.0 and _heart.volume_db < -50.0 and _heart.playing:
		_heart.stop()
