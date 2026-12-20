extends Node3D
## Thin wiring: player interactions -> pickups, hiding spots, puzzle levers,
## crypt door, checkpoints. Logic lives in core classes.

signal enter_crypt

var registry := ClueRegistry.new()
var inventory: Dictionary = {}
var checkpoint_pos := Vector3.ZERO

@onready var player: Player = $Player

func _ready() -> void:
	checkpoint_pos = $PlayerSpawn.global_position
	player.global_position = checkpoint_pos
	player.interacted.connect(_on_interacted)
	for p in $Puzzles.get_children():
		p.registry = registry
	for cp in get_tree().get_nodes_in_group("checkpoint"):
		cp.reached.connect(activate_checkpoint)
	for m in get_tree().get_nodes_in_group("minions"):
		m.player = player

func _on_interacted(target: Node) -> void:
	if target is Pickup:
		_collect(target)
	elif target is PuzzleLever:
		var pz := get_node_or_null("Puzzles/" + str(target.puzzle_name))
		if pz != null:
			pz.push_step(target.step_id)
	elif target.is_in_group("crypt_door"):
		enter_crypt.emit()
	elif target.get_parent() is HidingSpot:
		target.get_parent().toggle(player)

func _collect(p: Pickup) -> void:
	if p.collected:
		return
	p.collected = true
	if p.item != &"":
		inventory[p.item] = int(inventory.get(p.item, 0)) + 1
	if p.clue != &"":
		registry.add(p.clue)
	p.visible = false
	p.get_node("CollisionShape3D").set_deferred("disabled", true)

func activate_checkpoint(cp: Node) -> void:
	checkpoint_pos = cp.global_position

## Death during preparation: back to last checkpoint; clues/inventory persist.
func respawn_player() -> void:
	player.global_position = checkpoint_pos
	player.velocity = Vector3.ZERO
	player.hidden = false
