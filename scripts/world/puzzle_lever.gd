class_name PuzzleLever
extends StaticBody3D

@export var puzzle_name: StringName
@export var step_id: StringName

func _ready() -> void:
	add_to_group("puzzle_lever")
	add_to_group("interactable")
