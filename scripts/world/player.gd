class_name Player
extends CharacterBody3D

signal interacted(target: Node)

@export var walk_speed := 3.0
@export var crouch_speed := 1.5
@export var mouse_sensitivity := 0.0025
@export var stick_sensitivity := 2.5
@export var interact_distance := 2.2

const STAND_HEIGHT := 1.6
const CROUCH_HEIGHT := 0.9
const GRAVITY := 9.8

var hidden := false  # set by HidingSpot
var sensor: InteractionSensor  # focus target + glow (see InteractionSensor)
var input_device: StringName = &"keyboard"
var _pitch := 0.0
var _crouching := false
var _flicker_t := 0.0
var _steps := FootstepTimer.new()
var _noise := NoiseEmitter.new()

@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera3D
@onready var torch: OmniLight3D = $Head/Torch
@onready var ray: RayCast3D = $Head/Camera3D/InteractRay

func _ready() -> void:
	add_to_group("player")
	add_child(_noise)
	sensor = InteractionSensor.new()
	sensor.name = "InteractionSensor"
	add_child(sensor)
	ray.target_position = Vector3(0, 0, -interact_distance)
	head.position.y = STAND_HEIGHT
	_flicker_t = randf() * 10.0

func set_input_device(kind: StringName) -> void:
	if kind != &"keyboard" and kind != &"gamepad":
		return
	input_device = kind
	if Engine.is_editor_hint() or not is_inside_tree():
		return
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if kind == &"keyboard" else Input.MOUSE_MODE_HIDDEN

func _unhandled_input(event: InputEvent) -> void:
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

func _look(delta: Vector2) -> void:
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

func _physics_process(delta: float) -> void:
	var look := Input.get_vector(&"look_left", &"look_right", &"look_up", &"look_down") if InputMap.has_action(&"look_left") else Vector2.ZERO
	if look != Vector2.ZERO:
		_look(-look * stick_sensitivity * delta)
	_crouching = Input.is_action_pressed(&"crouch")
	var target_h := CROUCH_HEIGHT if _crouching else STAND_HEIGHT
	head.position.y = lerpf(head.position.y, target_h, minf(1.0, 10.0 * delta))
	var dir := Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_back")
	var wish := (transform.basis * Vector3(dir.x, 0, dir.y)).normalized()
	var speed := crouch_speed if _crouching else walk_speed
	velocity.x = wish.x * speed
	velocity.z = wish.z * speed
	velocity.y = 0.0 if is_on_floor() else velocity.y - GRAVITY * delta
	var before := global_position
	move_and_slide()
	var moved := Vector2(global_position.x - before.x, global_position.z - before.z).length()
	if _steps.advance(moved, _crouching, is_on_floor()) and not hidden:
		_footstep()

func _footstep() -> void:
	var collider: Object = null
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		if c.get_normal().y > 0.7:
			collider = c.get_collider()
			break
	var surface := AudioCatalog.surface_of(collider, AudioManager.default_surface)
	AudioManager.play_footstep(surface, _crouching)
	_noise.emit_at(global_position, FootstepTimer.loudness(_crouching))

func _process(delta: float) -> void:
	_flicker_t += delta
	torch.light_energy = 1.2 + 0.25 * sin(_flicker_t * 11.0) + 0.15 * sin(_flicker_t * 23.7 + 1.3)
