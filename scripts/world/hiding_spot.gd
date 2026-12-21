class_name HidingSpot
extends Node3D
## While a player is hidden, minions farther than SEE_DISTANCE cannot see them.

const SEE_DISTANCE := 1.5

var occupied := false

func _ready() -> void:
	add_to_group("hiding_spot")
	var body := get_node_or_null("Body")
	if body != null:
		body.add_to_group("interactable")  # the collider the player aims at

static func can_be_seen(player_hidden: bool, distance: float) -> bool:
	return not player_hidden or distance <= SEE_DISTANCE

func enter(player: Node) -> void:
	player.hidden = true
	occupied = true

func exit(player: Node) -> void:
	player.hidden = false
	occupied = false

func toggle(player: Node) -> void:
	if occupied:
		exit(player)
	else:
		enter(player)
