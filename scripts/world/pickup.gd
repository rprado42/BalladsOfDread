class_name Pickup
extends StaticBody3D
## Collectable: a crafting material (item) and/or a clue marker (clue).

@export var item: StringName = &""
@export var clue: StringName = &""
var collected := false

func _ready() -> void:
	add_to_group("pickup")
	add_to_group("interactable")
	InteractionSensor.add_glint(self)
