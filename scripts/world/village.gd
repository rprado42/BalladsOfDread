extends Node3D
## Thin wiring: player interactions -> pickups, hiding spots, puzzle levers,
## crypt door, checkpoints. Logic lives in core classes.

signal enter_crypt
signal player_died
signal clue_found(id: StringName)
signal note_read(note: Note)
signal item_stored(id: StringName)  # a material went into the backpack
signal backpack_full(id: StringName)  # no room: the item stays where it is

## Shared with the ChapterState autoload so progress survives scene changes.
var registry: ClueRegistry:
	get: return ChapterState.registry
var inventory: Dictionary:  # read-only flat view of the backpack; use ChapterState.grid to change it
	get: return ChapterState.grid.totals()
var checkpoint_pos := Vector3.ZERO

@onready var player: Player = $Player

func _ready() -> void:
	checkpoint_pos = $PlayerSpawn.global_position
	var saved_cp := get_node_or_null("Checkpoints/" + str(ChapterState.checkpoint))
	if saved_cp != null:
		checkpoint_pos = saved_cp.global_position
	player.global_position = checkpoint_pos
	for p in get_tree().get_nodes_in_group("pickup"):
		if ChapterState.collected.has(StringName(p.name)):
			_hide_pickup(p)
	registry.clue_added.connect(func(id: StringName) -> void: clue_found.emit(id))
	player.interacted.connect(_on_interacted)
	for p in $Puzzles.get_children():
		p.registry = registry
	for t in get_tree().get_nodes_in_group("event_trigger"):
		t.triggered.connect(func(e: StringName) -> void: ChapterState.journal.record(e))
	for cp in get_tree().get_nodes_in_group("checkpoint"):
		cp.reached.connect(activate_checkpoint)
	for m in get_tree().get_nodes_in_group("minions"):
		m.player = player
		m.caught_player.connect(_on_player_caught)

func _on_interacted(target: Node) -> void:
	if target is Pickup:
		_collect(target)
	elif target is Note:
		note_read.emit(target)
	elif target is PuzzleLever:
		var pz := get_node_or_null("Puzzles/" + str(target.puzzle_name))
		if pz != null:
			pz.push_step(target.step_id)
	elif target.is_in_group("crypt_door"):
		AudioManager.play_sfx(&"door_open")
		enter_crypt.emit()
	elif target.get_parent() is HidingSpot:
		var spot: HidingSpot = target.get_parent()
		spot.toggle(player)
		if spot.occupied:
			AudioManager.play_sfx(&"hide_barrel")
			AudioManager.play_sfx(&"hide_barrel_thud", null, -6.0)
		else:
			AudioManager.play_sfx(&"creak", null, -8.0)

func _collect(p: Pickup) -> void:
	if p.collected:
		return
	if p.item != &"" and not ChapterState.grid.can_add(p.item, 1):
		AudioManager.play_sfx(&"creak", null, -6.0)
		backpack_full.emit(p.item)  # leave it where it lies
		return
	p.collected = true
	AudioManager.play_sfx(&"pickup")
	ChapterState.collected.append(StringName(p.name))
	if p.item != &"":
		ChapterState.grid.add(p.item, 1)
		item_stored.emit(p.item)
	if p.clue != &"":
		registry.add(p.clue)
	_hide_pickup(p)

func _hide_pickup(p: Pickup) -> void:
	p.collected = true
	p.visible = false
	p.get_node("CollisionShape3D").set_deferred("disabled", true)

func activate_checkpoint(cp: Node) -> void:
	checkpoint_pos = cp.global_position
	ChapterState.checkpoint = StringName(cp.name)

func _on_player_caught() -> void:
	player_died.emit()
	respawn_player()

## Death during preparation: back to last checkpoint; clues/inventory persist.
func respawn_player() -> void:
	player.global_position = checkpoint_pos
	player.velocity = Vector3.ZERO
	player.hidden = false
	ChapterState.vitals.reset_full()  # clues and backpack are kept; health is restored
	for m in get_tree().get_nodes_in_group("minions"):
		m.reset_after_catch()
