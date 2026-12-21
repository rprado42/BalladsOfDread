class_name MenuBackdrop
extends Node3D
## Silhouetted village for the title screen; the camera drifts very slowly.

@export var drift_radius := 1.6
@export var drift_speed := 0.05
var _t := 0.0
var _base := Vector3.ZERO
@onready var cam: Camera3D = $Camera3D

func _ready() -> void:
	_base = cam.position
	cam.look_at(Vector3(0, 3.2, 0))

func _process(delta: float) -> void:
	_t += delta
	cam.position = _base + Vector3(sin(_t * drift_speed * TAU) * drift_radius, sin(_t * drift_speed * 1.7) * 0.25, cos(_t * drift_speed * 0.6 * TAU) * 0.8)
	cam.look_at(Vector3(0, 3.2, 0))
