class_name Checkpoint
extends Area3D

signal reached(cp: Node)

var _armed := false

func _ready() -> void:
	add_to_group("checkpoint")
	body_entered.connect(func(b: Node) -> void:
		if b is Player and _armed:
			reached.emit(self))
	# The level moves the player to the saved checkpoint in its own _ready; ignore the overlap physics reports
	# for the spawn position during the first frames (it made the saved checkpoint flip back to CP_Start).
	await get_tree().physics_frame
	await get_tree().physics_frame
	_armed = true
