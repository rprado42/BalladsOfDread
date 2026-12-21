class_name Minion
extends CharacterBody3D

@export var patrol_points: Array[Vector3] = []
@export var walk_speed := 1.8
@export var chase_speed := 3.4
@export var view_distance := 14.0
@export var view_half_angle_deg := 55.0
@export var hearing_range := 20.0
@export var player_path: NodePath

signal caught_player
signal state_changed(prev: StringName, new: StringName)
signal damaged(amount: float, killed: bool)  # the player (or fire / caltrops) hurt this minion
signal died_signal(minion: Minion)

const CATCH_GRACE := 3.0  # seconds after a respawn during which minions cannot see or hit the player

var brain := MinionBrain.new()
var attack := MinionAttack.new()  # contact attack timing (windup, cooldown)
var _rng := RandomNumberGenerator.new()
var _lean := 0.0
var _grace := 0.0
var player: Node3D
var _noise_pos := Vector3.ZERO
var _has_noise := false
var _patrol_i := 0
var variant: StringName = &""  # farmer | miller | acolyte (by sibling index when empty)
var rig: CreatureRig
var _strike_t := 0.0
var _stagger_t := 0.0
var _stagger_total := CreatureAnim.STAGGER_TIME
var _flinch_t := 0.0
var _stun_left := 0.0
var _mutter_t := 0.0
var _last_pos := Vector3.ZERO
var _at_spot := false
var health: MinionHealth = MinionHealth.new()  # v0.6-B: can be hurt and killed (see WeaponRules)
var dead := false
var _knock := Vector3.ZERO
var _scare_t := 0.0
var _scare_from := Vector3.ZERO
var _fire_fx: Node3D
var _death_t := 0.0
const KNOCK_DECAY := 14.0

@onready var agent: NavigationAgent3D = $NavigationAgent3D
@onready var eyes: RayCast3D = $Eyes

func _ready() -> void:
	add_to_group("minions")
	_rng.randomize()
	AudioManager.watch_minion(self)
	if player_path != NodePath():
		player = get_node_or_null(player_path)
	_build_rig()
	health = MinionHealth.for_variant(variant)
	collision_mask |= WeaponRules.SALT_LAYER  # salt rings are walls to minions only
	state_changed.connect(_on_voice_state)
	_mutter_t = _rng.randf_range(6.0, 20.0)
	_last_pos = global_position

func _build_rig() -> void:
	var old := get_node_or_null("MeshInstance3D")
	if old != null:  # the scene's stand-in body is replaced by the articulated thrall
		old.queue_free()
	if variant == &"":
		variant = CreatureModels.VARIANTS[get_index() % CreatureModels.VARIANTS.size()]
	var tint := Color(_rng.randf_range(0.9, 1.05), _rng.randf_range(0.9, 1.03), _rng.randf_range(0.92, 1.08))
	rig = CreatureRig.new()
	rig.name = "Rig"
	add_child(rig)
	rig.build(&"thrall", variant, _rng.randi(), tint)
	rig.scale = Vector3.ONE * _rng.randf_range(0.94, 1.08)
	rig.snap()

## --- voice (3D positional; sounds come from the minion) ---
func voice(kind: StringName) -> void:
	var pitch := _rng.randf_range(0.9, 1.1)
	match kind:
		&"growl":
			AudioManager.play_sfx(&"minion_growl", global_position + Vector3.UP * 1.4, -5.0, &"SFX", pitch)
		&"hiss":
			AudioManager.play_sfx(&"minion_hiss", global_position + Vector3.UP * 1.5, -6.0, &"SFX", pitch)
		&"screech":
			AudioManager.play_sfx(&"minion_chase_screech", global_position + Vector3.UP * 1.5, -3.0, &"SFX", pitch)
		&"whisper":
			AudioManager.play_sfx(&"whisper", global_position + Vector3.UP * 1.4, -12.0, &"SFX", pitch)

func _on_voice_state(prev: StringName, new: StringName) -> void:
	match new:
		&"search":
			voice(&"hiss")  # sniffing around
		&"check_hide":
			voice(&"growl")
		&"investigate":
			if prev == &"patrol":
				voice(&"whisper")
		&"patrol":
			if prev == &"search":
				voice(&"growl")

## Knocked off balance (e.g. by a trap or a thrown object): staggers for `seconds`, cannot attack or move.
func stun(seconds := 1.2, vocal := true) -> void:
	_stun_left = seconds
	_stagger_total = minf(CreatureAnim.STAGGER_TIME, maxf(seconds, 0.3))
	_stagger_t = _stagger_total
	attack.reset()
	if vocal:
		voice(&"screech")

func flinch() -> void:
	if _flinch_t <= 0.0:
		_flinch_t = CreatureAnim.FLINCH_TIME

## ---- v0.6-B defensive combat ----
## A blow lands. Returns true when it kills. `knockback` = push speed (m/s) away from `from`, `stagger` = seconds it
## cannot act (this interrupts a windup). A hurt minion always knows where the player is.
func take_damage(amount: float, from: Vector3, knockback := 0.0, stagger := 0.0, vocal := true) -> bool:
	if dead:
		return false
	var applied := health.damage(amount)
	AudioManager.play_sfx(&"impact", global_position + Vector3.UP * 1.2, -4.0, &"SFX", _rng.randf_range(0.7, 0.85))
	CombatFx.hit_burst(self, global_position + Vector3.UP * 1.2)
	damaged.emit(applied, health.dead)
	if health.dead:
		_knock = _away(from) * knockback
		die()
		return true
	if knockback > 0.0:
		_knock = _away(from) * knockback
	if stagger > 0.0:
		stun(stagger, false)
	else:
		flinch()
	if vocal:
		voice(&"hiss")
	if player != null and brain.state != &"chase" and not (player.get("hidden") == true):
		var prev := brain.state
		brain.notice_player(player.global_position)
		_emit_if_changed(prev)
	return false

func _away(from: Vector3) -> Vector3:
	var v := global_position - from
	v.y = 0.0
	return v.normalized() if v.length() > 0.01 else -global_transform.basis.z

## Unarmed shove: pushes back, breaks a windup, no damage.
func shove(from: Vector3, force := WeaponRules.SHOVE_KNOCKBACK) -> void:
	if dead:
		return
	_knock = _away(from) * force
	attack.reset()
	attack.delay(0.5)  # it needs a moment to come back at the player
	flinch()
	voice(&"hiss")
	AudioManager.play_sfx(&"impact", global_position + Vector3.UP * 1.0, -9.0, &"SFX", 1.3)

func ignite(seconds := WeaponRules.BURN_TIME) -> void:
	if dead:
		return
	var was := health.is_burning()
	health.ignite(seconds)
	if not was:
		voice(&"screech")
	_set_fire_fx(true)

## Runs away from `from` for a while (fire, salt).
func scare(from: Vector3, seconds := WeaponRules.SCARE_TIME) -> void:
	if dead:
		return
	_scare_from = from
	_scare_t = maxf(_scare_t, seconds)
	attack.reset()
	_stun_left = 0.0

func slow(factor: float, seconds: float) -> void:
	health.slow(factor, seconds)

func is_scared() -> bool:
	return _scare_t > 0.0

func _set_fire_fx(on: bool) -> void:
	if on and _fire_fx == null:
		_fire_fx = FlameFX.build(0.45, false, 0.6)
		_fire_fx.name = "BurnFx"
		_fire_fx.position = Vector3(0, 0.5, 0)
		add_child(_fire_fx)
	elif not on and _fire_fx != null:
		_fire_fx.queue_free()
		_fire_fx = null

func die() -> void:
	if dead:
		return
	dead = true
	var prev := brain.state
	brain.force_patrol()
	attack.reset()
	if prev != brain.state:
		state_changed.emit(prev, brain.state)  # the chase music stops
	remove_from_group("minions")
	collision_layer = 0
	set_physics_process(true)  # the collapse animation runs even if the brain had been switched off
	_set_fire_fx(false)
	_stun_left = 0.0
	_scare_t = 0.0
	_death_t = 0.0
	voice(&"growl")
	AudioManager.play_sfx(&"hide_barrel_thud", global_position, -6.0, &"SFX", 0.7)  # placeholder: the body hitting the ground
	died_signal.emit(self)

func _apply_knock(delta: float) -> void:
	velocity = _knock
	_knock = _knock.move_toward(Vector3.ZERO, KNOCK_DECAY * delta)
	if velocity.length() > 0.05:
		move_and_slide()

func _animate_death(delta: float) -> void:
	_death_t += delta
	velocity = _knock
	_knock = _knock.move_toward(Vector3.ZERO, KNOCK_DECAY * delta)
	if velocity.length() > 0.05:
		move_and_slide()
	if rig == null:
		return
	if _death_t < 0.05:
		rig.set_mode(&"stagger")
		rig.u = 0.0
	rig.update(delta, 0.0)
	var f := clampf(_death_t / 0.85, 0.0, 1.0)
	var fall := f * f * (3.0 - 2.0 * f)
	rig.rotation.x = lerpf(0.0, PI * 0.5, fall)  # collapses onto its back
	rig.position.y = lerpf(0.0, 0.14, fall)
	if _death_t > 2.0:
		set_physics_process(false)

## A hiding spot was entered (called by HidingSpot BEFORE the player's state changes). Did this minion see it?
func on_player_hid(spot_pos: Vector3, player_pos: Vector3, roll: float) -> void:
	if player == null:
		return
	var d := global_position.distance_to(player_pos)
	var fwd := -global_transform.basis.z
	var to := player_pos - global_position
	var in_cone := rad_to_deg(fwd.angle_to(Vector3(to.x, 0, to.z))) <= view_half_angle_deg or brain.state == &"chase"
	var saw := _grace <= 0.0 and in_cone and HideRules.saw_enter(d, _clear_to(player_pos))
	var prev := brain.state
	var seen_at := player_pos
	if not saw:  # lost the target: it only knows roughly where it last saw it
		seen_at += Vector3(_rng.randf_range(-2.5, 2.5), 0.0, _rng.randf_range(-2.5, 2.5))
	brain.player_hid(saw, seen_at, spot_pos, roll)
	attack.reset()
	_has_noise = false
	if prev != brain.state:
		brain.report_progress()
		state_changed.emit(prev, brain.state)

## The player climbs out. A minion close enough notices straight away (dangerous but possible).
func on_player_exit(player_pos: Vector3) -> void:
	var d := global_position.distance_to(player_pos)
	if _grace <= 0.0 and HideRules.exit_notices(d, brain.state):
		var prev := brain.state
		brain.notice_player(player_pos)
		state_changed.emit(prev, brain.state)

func _clear_to(pos: Vector3) -> bool:
	var to := pos + Vector3.UP * 1.0 - eyes.global_position
	eyes.target_position = eyes.to_local(eyes.global_position + to)
	eyes.force_raycast_update()
	return not eyes.is_colliding() or eyes.get_collider() == player

## After the player is caught and respawned: back to patrol, brief safe window.
func reset_after_catch() -> void:
	var prev := brain.state
	brain.force_patrol()
	attack.reset()
	if prev != brain.state:
		state_changed.emit(prev, brain.state)
	_has_noise = false
	_grace = CATCH_GRACE

func hear_noise(pos: Vector3, loudness: float) -> void:
	if loudness >= 0.95 and brain.state == &"patrol" and global_position.distance_to(pos) <= 6.0:
		flinch()  # a loud crash right next to it startles it
	if global_position.distance_to(pos) <= hearing_range * loudness:
		_noise_pos = pos
		_has_noise = true

func can_see(target: Node3D) -> bool:
	if target == null:
		return false
	var to := target.global_position + Vector3.UP * 1.0 - eyes.global_position
	if not HidingSpot.can_be_seen(target.get("hidden") == true, to.length()):
		return false
	if to.length() > view_distance:
		return false
	var fwd := -global_transform.basis.z
	if rad_to_deg(fwd.angle_to(Vector3(to.x, 0, to.z))) > view_half_angle_deg:
		return false
	eyes.target_position = eyes.to_local(eyes.global_position + to)
	eyes.force_raycast_update()
	return eyes.is_colliding() and eyes.get_collider() == target

func _physics_process(delta: float) -> void:
	if dead:
		_animate_death(delta)
		return
	_think(delta)
	_animate(delta)

func _emit_if_changed(prev: StringName) -> void:
	if brain.state != prev:
		brain.report_progress()
		state_changed.emit(prev, brain.state)

func _think(delta: float) -> void:
	_grace = maxf(0.0, _grace - delta)
	_strike_t = maxf(0.0, _strike_t - delta)
	_flinch_t = maxf(0.0, _flinch_t - delta)
	_stagger_t = maxf(0.0, _stagger_t - delta)
	var dot := health.tick(delta)
	if dot > 0.0 and health.dead:
		damaged.emit(dot, true)
		die()
		return
	if _fire_fx != null and not health.is_burning():
		_set_fire_fx(false)
	if _stun_left > 0.0:
		_stun_left -= delta
		_apply_knock(delta)
		return
	if _scare_t > 0.0:
		_scare_t -= delta
		attack.reset()
		var away := _away(_scare_from)
		velocity = away * chase_speed * health.speed_scale() + _knock
		_knock = _knock.move_toward(Vector3.ZERO, KNOCK_DECAY * delta)
		look_at(global_position + away, Vector3.UP)
		move_and_slide()
		return
	if _knock.length() > 0.05:  # pushed by a blow / shove: slides back, whatever it was doing
		velocity = _knock
		move_and_slide()
		_knock = _knock.move_toward(Vector3.ZERO, KNOCK_DECAY * delta)
	var p_hidden: bool = player != null and player.get("hidden") == true
	# a hidden player is never a valid target: no sight, no chase, no attack (HideRules)
	var sees := _grace <= 0.0 and not p_hidden and can_see(player)
	var prev := brain.state
	if sees:
		brain.last_seen = player.global_position
	var state := brain.tick(delta, sees, _noise_pos, _has_noise, p_hidden)
	_has_noise = false
	_emit_if_changed(prev)
	var hittable: bool = state == &"chase" and player != null and _grace <= 0.0 and not p_hidden
	var flat := Vector2(global_position.x - player.global_position.x, global_position.z - player.global_position.z).length() if player != null else INF
	match attack.tick(delta, flat, hittable):
		&"windup":
			voice(&"growl")
		&"strike":
			_strike_t = CreatureAnim.STRIKE_TIME
			if player.has_method("take_hit") and player.take_hit(MinionAttack.roll_damage(_rng), global_position, MinionAttack.KNOCKBACK):
				caught_player.emit()  # the blow was fatal: the level respawns the player
				return
	if attack.phase == &"windup":
		velocity = Vector3.ZERO
		var to_p := player.global_position - global_position
		to_p.y = 0.0
		if to_p.length() > 0.1:
			look_at(global_position + to_p, Vector3.UP)
		return
	if state == &"patrol":
		_mutter_t -= delta
		if _mutter_t <= 0.0:
			_mutter_t = _rng.randf_range(12.0, 30.0)
			AudioManager.play_sfx(&"minion_growl", global_position + Vector3.UP * 1.4, -14.0, &"SFX", _rng.randf_range(0.8, 0.95))
	var target := global_position
	var speed := walk_speed * health.speed_scale()
	_at_spot = false
	match state:
		&"chase":
			# never homes in on a player it cannot see: it runs to the last place it saw them
			target = player.global_position if sees else brain.last_seen
			speed = chase_speed * health.speed_scale()
		&"investigate":
			target = brain.last_noise
		&"check_hide":
			target = brain.hide_spot
			var ds := Vector2(global_position.x - target.x, global_position.z - target.z).length()
			_at_spot = ds <= HideRules.SPOT_ADJACENT_RANGE
			var hs: Variant = player.get("hide_session") if player != null else null
			var holding: bool = hs != null and hs.holding_breath()
			var pre := brain.state
			var res := brain.tick_check(delta, ds, holding)
			if res == &"found":
				_emit_if_changed(pre)
				if player.has_method("force_exit_hiding"):
					player.force_exit_hiding()
				voice(&"screech")
				return
			if res == &"done":
				_emit_if_changed(pre)
				return
			if _at_spot:
				velocity = Vector3.ZERO
				var to_s := target - global_position
				to_s.y = 0.0
				if to_s.length() > 0.1:
					look_at(global_position + to_s, Vector3.UP)
				return
		&"patrol":
			if not patrol_points.is_empty():
				target = patrol_points[_patrol_i]
				if global_position.distance_to(target) < 0.8:
					_patrol_i = (_patrol_i + 1) % patrol_points.size()
	if NavigationServer3D.map_get_iteration_id(agent.get_navigation_map()) == 0:
		return  # navmap not synchronized yet (first frames)
	agent.target_position = target
	if state == &"search":
		rotate_y(delta * 1.2)
		return
	if agent.is_navigation_finished():
		velocity = Vector3.ZERO
		if state == &"investigate":
			var pre2 := brain.state
			brain.report_arrived()  # reached the place: now it searches here, then gives up
			_emit_if_changed(pre2)
		elif state != &"patrol" and not agent.is_target_reachable():
			brain.report_stuck(delta)
		return
	if not agent.is_target_reachable():
		if brain.report_stuck(delta):
			return
	else:
		brain.report_progress()
	var dir := (agent.get_next_path_position() - global_position)
	dir.y = 0
	if dir.length() > 0.05:
		dir = dir.normalized()
		velocity = dir * speed
		look_at(global_position + dir, Vector3.UP)
		move_and_slide()

func _animate(delta: float) -> void:
	if rig == null:
		return
	var moved := Vector2(global_position.x - _last_pos.x, global_position.z - _last_pos.z).length()
	_last_pos = global_position
	var spd := clampf(moved / maxf(delta, 0.0001) / chase_speed, 0.0, 1.0)
	rig.speed = lerpf(rig.speed, spd, minf(1.0, 8.0 * delta))
	var mode := CreatureAnim.mode_for(brain.state, rig.speed, attack.phase, _at_spot)
	var u := 0.0
	if _stagger_t > 0.0:
		mode = &"stagger"
		u = 1.0 - _stagger_t / _stagger_total
	elif _strike_t > 0.0:
		mode = &"strike"
		u = 1.0 - _strike_t / CreatureAnim.STRIKE_TIME
	elif _flinch_t > 0.0:
		mode = &"flinch"
		u = 1.0 - _flinch_t / CreatureAnim.FLINCH_TIME
	elif mode == &"windup":
		u = attack.windup_fraction()
	rig.set_mode(mode)
	rig.u = u
	rig.update(delta, moved)
