class_name ThrownItem
extends Node3D
## A flask or a handful of nails in flight (simple ballistic arc, swept against the world). On landing it makes a
## FireZone (flask) or Caltrops (nails) and a loud noise.

const GRAVITY := 14.0
const MAX_LIFE := 3.0

var kind: StringName = &"fire_flask"  # fire_flask | iron_nails
var velocity := Vector3.ZERO
var thrower: CollisionObject3D
var landed := false
var _life := 0.0
var _model: Node3D

func _ready() -> void:
	_model = PropLib.instance(kind, "Model")
	if _model != null:
		_model.scale = Vector3.ONE * 0.9
		add_child(_model)
	else:
		var mi := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.08
		sm.height = 0.16
		mi.mesh = sm
		_model = mi
		add_child(mi)

func _physics_process(delta: float) -> void:
	if landed:
		return
	_life += delta
	var from := global_position
	velocity.y -= GRAVITY * delta
	var to := from + velocity * delta
	_model.rotate_x(delta * 9.0)
	var q := PhysicsRayQueryParameters3D.create(from, to, 1)
	if thrower != null:
		q.exclude = [thrower.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty():
		land(hit.position)
		return
	global_position = to
	if to.y <= 0.02 or _life >= MAX_LIFE:
		land(Vector3(to.x, maxf(to.y, 0.0), to.z))

func land(point: Vector3) -> void:
	if landed:
		return
	landed = true
	var parent := get_parent()
	if parent == null:
		queue_free()
		return
	var effect: Node3D
	if kind == &"fire_flask":
		effect = FireZone.new()
		AudioManager.play_sfx(&"impact", point, -3.0, &"SFX", 1.5)  # placeholder: glass breaking
	else:
		effect = Caltrops.new()
		AudioManager.play_sfx(&"pickup", point, -2.0, &"SFX", 1.4)  # placeholder: nails scattering
	parent.add_child(effect)
	effect.global_position = Vector3(point.x, maxf(point.y, 0.0), point.z)
	get_tree().call_group("minions", "hear_noise", point, 0.9)
	queue_free()
