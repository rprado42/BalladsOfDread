class_name Checkpoint
extends Area3D

signal reached(cp: Node)

func _ready() -> void:
	add_to_group("checkpoint")
	body_entered.connect(func(b: Node) -> void:
		if b is Player:
			reached.emit(self))
