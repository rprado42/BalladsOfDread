class_name DoorLeaf
extends StaticBody3D
## The door leaf of a Door (Door/Hinge/Leaf). It is the thing the player aims at: solid when closed, a thin plank when open.

func _ready() -> void:
	add_to_group("interactable")
	add_to_group("door_leaf")

func door() -> Door:
	var h := get_parent()
	return h.get_parent() as Door if h != null else null
