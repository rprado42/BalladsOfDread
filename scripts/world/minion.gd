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

@onready var agent: NavigationAgent3D = $NavigationAgent3D
@onready var eyes: RayCast3D = $Eyes

func _ready() -> void:
	add_to_group("minions")
	_rng.randomize()
	AudioManager.watch_minion(self)
	if player_path != NodePath():
		player = get_node_or_null(player_path)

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
	_grace = maxf(0.0, _grace - delta)
	var sees := _grace <= 0.0 and can_see(player)
	var prev := brain.state
	var state := brain.tick(delta, sees, _noise_pos, _has_noise)
	_has_noise = false
	if state != prev:
		brain.report_progress()
		state_changed.emit(prev, state)
	var hittable: bool = state == &"chase" and player != null and _grace <= 0.0 and player.get("hidden") != true
	var flat := Vector2(global_position.x - player.global_position.x, global_position.z - player.global_position.z).length() if player != null else INF
	match attack.tick(delta, flat, hittable):
		&"windup":
			AudioManager.play_sfx(&"minion_alert", global_position, -4.0)
		&"strike":
			_lean = -0.45  # lunge forward
			if player.has_method("take_hit") and player.take_hit(MinionAttack.roll_damage(_rng), global_position, MinionAttack.KNOCKBACK):
				caught_player.emit()  # the blow was fatal: the level respawns the player
				return
	# telegraph: rear back while winding up, then ease to rest
	_lean = lerpf(_lean, 0.5 * attack.windup_fraction(), minf(1.0, 10.0 * delta))
	$MeshInstance3D.rotation.x = _lean
	if attack.phase == &"windup":
		velocity = Vector3.ZERO
		var to_p := player.global_position - global_position
		to_p.y = 0.0
		if to_p.length() > 0.1:
			look_at(global_position + to_p, Vector3.UP)
		return
	var target := global_position
	var speed := walk_speed
	match state:
		&"chase":
			target = player.global_position
			speed = chase_speed
		&"investigate", &"search":
			target = brain.last_noise if state == &"investigate" else global_position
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
		if state != &"patrol" and not agent.is_target_reachable():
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
