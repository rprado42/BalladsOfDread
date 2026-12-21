class_name Player
extends CharacterBody3D

signal interacted(target: Node)
signal hurt(amount: float, killed: bool)  # a minion hit landed (HUD flash, sounds)

@export var walk_speed := 3.0
@export var crouch_speed := 1.5
@export var sprint_multiplier := 1.7  # walk_speed x this while sprinting (costs stamina, louder footsteps)
@export var mouse_sensitivity := 0.0025
@export var stick_sensitivity := 2.5
@export var interact_distance := 2.2

const STAND_HEIGHT := 1.6
const CROUCH_HEIGHT := 0.9
const GRAVITY := 9.8
const KNOCK_DECAY := 18.0  # m/s^2 the hit knockback fades at

var hide_session := HidingSession.new()  # phases + held-breath meter while inside a hiding spot
var hide_spot: Node3D  # the HidingSpot the player is inside (null when out)
var hidden := false:  # true while inside a hiding spot (set by begin_hide / end_hide); clearing it from outside aborts the hide
	set(v):
		hidden = v
		if not v and not _hide_internal and hide_session.is_active():
			_abort_hide()
var _hide_internal := false
var _hide_from := Vector3.ZERO
var _hide_from_yaw := 0.0
var _hide_center_yaw := 0.0
var _hide_yaw_off := 0.0
var _return_pos := Vector3.ZERO
var _hide_layer := 1
var _hide_mask := 1
var _hide_overlay: HideOverlay
var _hide_t := 0.0
var sensor: InteractionSensor  # focus target + glow (see InteractionSensor)
var input_device: StringName = &"keyboard"
var vitals: Vitals  # shared with ChapterState (health persists across scenes)
var sprinting := false  # true while stamina is actually being spent
var _sprint_latched := false  # Accessibility: toggle-to-sprint
var _knock := Vector3.ZERO
var _pitch := 0.0
var _crouching := false
var _flicker_t := 0.0
var _steps := FootstepTimer.new()
var _noise := NoiseEmitter.new()
var combat: PlayerCombat  # v0.6-B: hotbar input, strikes, throws, shove (see PlayerCombat)

@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera3D
@onready var torch: OmniLight3D = $Head/Torch
@onready var ray: RayCast3D = $Head/Camera3D/InteractRay

func _ready() -> void:
	add_to_group("player")
	if vitals == null:
		vitals = ChapterState.vitals
	vitals.exhausted_started.connect(_on_exhausted)
	add_child(_noise)
	sensor = InteractionSensor.new()
	sensor.name = "InteractionSensor"
	add_child(sensor)
	combat = PlayerCombat.new()
	combat.name = "PlayerCombat"
	add_child(combat)
	ray.target_position = Vector3(0, 0, -interact_distance)
	head.position.y = STAND_HEIGHT
	_flicker_t = randf() * 10.0

func _exit_tree() -> void:
	if hide_session.is_active():
		AudioManager.set_hide_state(false, false)
	if vitals != null and vitals.exhausted_started.is_connected(_on_exhausted):
		vitals.exhausted_started.disconnect(_on_exhausted)

func _on_exhausted() -> void:
	AudioManager.play_sfx(&"whisper", null, -12.0)  # out-of-breath cue

## Called by a minion whose blow lands. Returns true when the blow kills (health reached 0).
func take_hit(amount: float, from: Vector3, knockback := 0.0) -> bool:
	vitals.damage(amount)
	var away := global_position - from
	away.y = 0.0
	if away.length() > 0.01 and knockback > 0.0:
		_knock = away.normalized() * knockback
	AudioManager.heart_boost = 1.0
	AudioManager.play_sfx(&"impact", null, -2.0)
	AudioManager.play_sfx(&"minion_alert", null, -8.0)
	hurt.emit(amount, vitals.is_dead())
	return vitals.is_dead()

func set_input_device(kind: StringName) -> void:
	if kind != &"keyboard" and kind != &"gamepad":
		return
	input_device = kind
	if Engine.is_editor_hint() or not is_inside_tree():
		return
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if kind == &"keyboard" else Input.MOUSE_MODE_HIDDEN

func _unhandled_input(event: InputEvent) -> void:
	if combat != null and combat.handle_input(event):
		return  # hotbar / use / shove consumed it (a held item takes the left click away from interact)
	if event is InputEventMouseMotion:
		if input_device != &"keyboard":
			set_input_device(&"keyboard")
		_look(-event.relative * mouse_sensitivity)
	elif event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.5):
		if input_device != &"gamepad":
			set_input_device(&"gamepad")
	elif event is InputEventKey and event.pressed and input_device != &"keyboard":
		set_input_device(&"keyboard")
	if event.is_action_pressed(&"interact"):
		_interact()
	elif event.is_action_pressed(&"sprint") and GameSettings.sprint_toggle:
		_sprint_latched = not _sprint_latched

func _look(delta: Vector2) -> void:
	if hide_session.is_active():
		if hide_session.phase == &"in":  # peeking through the gap: a limited arc around the hatch direction
			var a := HideRules.clamp_look(_hide_yaw_off + delta.x, _pitch + delta.y)
			_hide_yaw_off = a.x
			_pitch = a.y
			rotation.y = _hide_center_yaw + _hide_yaw_off
			head.rotation.x = _pitch
		return
	rotate_y(delta.x)
	_pitch = clampf(_pitch + delta.y, -1.5, 1.5)
	head.rotation.x = _pitch

func _interact() -> void:
	if sensor != null and sensor.target != null:
		interacted.emit(sensor.target)  # what the HUD prompt shows is what E activates
		return
	ray.force_raycast_update()
	if ray.is_colliding():
		interacted.emit(ray.get_collider())

# ---------------------------------------------------------------- hiding

func can_exit_hide() -> bool:
	return hide_session.phase == &"in"

## Climb into `spot`: locked inside (no walking, no world collision), camera in the spot with a limited look arc.
func begin_hide(spot: Node3D) -> void:
	if hide_session.is_active() or not hide_session.enter():
		return
	hide_spot = spot
	_hide_from = global_position
	_hide_from_yaw = rotation.y
	_return_pos = global_position
	var dir: Vector3 = spot.gap_direction() if spot.has_method("gap_direction") else -global_transform.basis.z
	_hide_center_yaw = atan2(-dir.x, -dir.z)
	_hide_yaw_off = 0.0
	_hide_t = 0.0
	_hide_layer = collision_layer
	_hide_mask = collision_mask
	collision_layer = 0
	collision_mask = 0
	velocity = Vector3.ZERO
	_knock = Vector3.ZERO
	sprinting = false
	_set_hidden_flag(true)
	var body := spot.get_node_or_null("Body")
	if sensor != null and body != null:
		sensor.forced_target = body  # the prompt shows "leave hiding place", E / click activates it
	if _hide_overlay == null:
		_hide_overlay = HideOverlay.new()
		add_child(_hide_overlay)
	_hide_overlay.show_hint(true)

## Start climbing out (only once fully inside). Returns false while still climbing in.
func end_hide() -> bool:
	if not hide_session.request_exit():
		return false
	_set_hidden_flag(false)  # visible to minions from now on
	return true

func _set_hidden_flag(v: bool) -> void:
	_hide_internal = true
	hidden = v
	_hide_internal = false

## A minion found the player (or anything else forces them out): same climb out, no choice.
func force_exit_hiding() -> void:
	if hide_session.phase == &"entering" or hide_session.phase == &"in":
		hide_session.force_exit()
		_set_hidden_flag(false)
		if hide_spot != null and "occupied" in hide_spot:
			hide_spot.occupied = false

func _abort_hide() -> void:
	hide_session.abort()
	_finish_hide()

func _finish_hide() -> void:
	collision_layer = _hide_layer
	collision_mask = _hide_mask
	if sensor != null:
		sensor.forced_target = null
	if hide_spot != null and "occupied" in hide_spot:
		hide_spot.occupied = false
	hide_spot = null
	_pitch = 0.0
	head.rotation.x = 0.0
	if _hide_overlay != null:
		_hide_overlay.set_state(0.0, false, 1.0)
		_hide_overlay.show_hint(false)
	AudioManager.set_hide_state(false, false)

func _wants_breath_hold() -> bool:
	return Input.is_physical_key_pressed(KEY_SPACE) or (InputMap.has_action(&"sprint") and Input.is_action_pressed(&"sprint"))

func _hide_physics(delta: float) -> void:
	_hide_t += delta
	var ev := hide_session.tick(delta, _wants_breath_hold())
	var p := hide_session.progress()
	var spot_pos: Vector3 = hide_spot.global_position if hide_spot != null else global_position
	match hide_session.phase:
		&"entering":
			var e := p * p * (3.0 - 2.0 * p)
			global_position = _hide_from.lerp(spot_pos, e)
			rotation.y = lerp_angle(_hide_from_yaw, _hide_center_yaw, e)
			_pitch = lerpf(_pitch, 0.0, minf(1.0, 8.0 * delta))
			head.rotation.x = _pitch
		&"in":
			global_position = spot_pos
		&"exiting":
			var e2 := p * p * (3.0 - 2.0 * p)
			global_position = _return_pos.lerp(spot_pos, e2)
	var eye := lerpf(STAND_HEIGHT, HideRules.EYE_HEIGHT, p)
	if hide_session.phase == &"in" and not hide_session.breath.holding:
		eye += sin(_hide_t * 1.7) * 0.006  # shallow breathing
	head.position.y = lerpf(head.position.y, eye, minf(1.0, 12.0 * delta))
	velocity = Vector3.ZERO
	vitals.tick(delta, false)  # stamina recovers while hiding
	var holding := hide_session.holding_breath()
	if _hide_overlay != null:
		_hide_overlay.set_state(p, holding, hide_session.breath.fraction())
	AudioManager.set_hide_state(hide_session.phase == &"in" or hide_session.phase == &"entering", holding)
	if ev == &"exited":
		_finish_hide()

func _physics_process(delta: float) -> void:
	if hide_session.is_active():
		var lk := Input.get_vector(&"look_left", &"look_right", &"look_up", &"look_down") if InputMap.has_action(&"look_left") else Vector2.ZERO
		if lk != Vector2.ZERO:
			_look(-lk * stick_sensitivity * delta)
		_hide_physics(delta)
		return
	var look := Input.get_vector(&"look_left", &"look_right", &"look_up", &"look_down") if InputMap.has_action(&"look_left") else Vector2.ZERO
	if look != Vector2.ZERO:
		_look(-look * stick_sensitivity * delta)
	_crouching = Input.is_action_pressed(&"crouch")
	var target_h := CROUCH_HEIGHT if _crouching else STAND_HEIGHT
	head.position.y = lerpf(head.position.y, target_h, minf(1.0, 10.0 * delta))
	var dir := Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_back")
	var wish := (transform.basis * Vector3(dir.x, 0, dir.y)).normalized()
	var moving := dir.length() > 0.1
	var held := _sprint_latched if GameSettings.sprint_toggle else (InputMap.has_action(&"sprint") and Input.is_action_pressed(&"sprint"))
	if not moving:
		_sprint_latched = false
	sprinting = vitals.tick(delta, held and moving and not _crouching and not hidden and is_on_floor())
	var speed := crouch_speed if _crouching else (walk_speed * sprint_multiplier if sprinting else walk_speed)
	velocity.x = wish.x * speed + _knock.x
	velocity.z = wish.z * speed + _knock.z
	_knock = _knock.move_toward(Vector3.ZERO, KNOCK_DECAY * delta)
	velocity.y = 0.0 if is_on_floor() else velocity.y - GRAVITY * delta
	var before := global_position
	move_and_slide()
	var moved := Vector2(global_position.x - before.x, global_position.z - before.z).length()
	if _steps.advance(moved, _crouching, is_on_floor(), sprinting) and not hidden:
		_footstep()

func _footstep() -> void:
	var collider: Object = null
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		if c.get_normal().y > 0.7:
			collider = c.get_collider()
			break
	var surface := AudioCatalog.surface_of(collider, AudioManager.default_surface)
	AudioManager.play_footstep(surface, _crouching, null, sprinting)
	_noise.emit_at(global_position, FootstepTimer.loudness(_crouching, sprinting))

func _process(delta: float) -> void:
	_flicker_t += delta
	torch.light_energy = 1.2 + 0.25 * sin(_flicker_t * 11.0) + 0.15 * sin(_flicker_t * 23.7 + 1.3)
