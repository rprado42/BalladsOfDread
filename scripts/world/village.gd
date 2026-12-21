extends Node3D
## Thin wiring: player interactions -> pickups, hiding spots, puzzle levers,
## crypt door, checkpoints. Logic lives in core classes.

signal enter_crypt
signal player_died
signal clue_found(id: StringName)
signal note_read(note: Note)
signal item_stored(id: StringName)  # a material went into the backpack
signal backpack_full(id: StringName)  # no room: the item stays where it is
signal puzzle_step(puzzle: StringName, step: StringName, index: int)  # a bell / cask / gear was used
signal puzzle_failed(puzzle: StringName, fails: int)  # wrong order: the sequence resets
signal puzzle_solved(puzzle: StringName)
signal action_progress(frac: float, text: String)  # timed action (search, barring a door); frac < 0 hides the bar
signal search_done(target: Node, outcome: StringName)  # "item" | "clue" | "note" | "nothing" | "full"
signal search_note(s: Searchable)  # a text found inside a container: Game shows it on the parchment panel
signal door_barred(door: Door, barred: bool)

const SEARCH_TIME := 0.8  # seconds of rummaging before a container gives up its contents
const SEARCH_ABORT_DIST := 3.2

## Shared with the ChapterState autoload so progress survives scene changes.
var registry: ClueRegistry:
	get: return ChapterState.registry
var inventory: Dictionary:  # read-only flat view of the backpack; use ChapterState.grid to change it
	get: return ChapterState.grid.totals()
var checkpoint_pos := Vector3.ZERO
var search_target: Searchable = null  # the container being searched right now
var search_t := 0.0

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
		var pname := StringName(p.name)
		p.step_accepted.connect(func(step: StringName, idx: int) -> void: puzzle_step.emit(pname, step, idx))
		p.failed.connect(func() -> void:
			AudioManager.play_sfx(&"puzzle_wrong", null, -4.0)
			puzzle_failed.emit(pname, p.fail_count))
		p.solved.connect(func() -> void: puzzle_solved.emit(pname))
	for d in get_tree().get_nodes_in_group("doors"):
		d.bar_progress.connect(func(f: float) -> void: action_progress.emit(f, tr("action_bar_door")))
		d.barred_changed.connect(func(b: bool) -> void: door_barred.emit(d, b))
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
	elif target is Searchable:
		begin_search(target)
	elif target is DoorLeaf:
		var door: Door = target.door()
		if door != null:
			door.press(player.global_position)
	elif target is PuzzleLever:
		var pz := get_node_or_null("Puzzles/" + str(target.puzzle_name))
		target.play_fx()  # swing / turn / spin + sound, every single use (even once the puzzle is solved)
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

# ---------------------------------------------------------------- searching

func begin_search(s: Searchable) -> void:
	if s.is_searched() or search_target != null:
		return
	search_target = s
	search_t = 0.0
	AudioManager.play_sfx(&"rummage", s.global_position + Vector3(0, 0.8, 0), -2.0)
	action_progress.emit(0.0, tr("action_search"))

func cancel_search() -> void:
	if search_target != null:
		search_target = null
		action_progress.emit(-1.0, "")

func _process(delta: float) -> void:
	advance_search(delta)

## Advances the running search by `delta`; finishes it at SEARCH_TIME. (_process feeds it; tests call it directly.)
func advance_search(delta: float) -> void:
	if search_target == null:
		return
	if not is_instance_valid(search_target) or player.global_position.distance_to(search_target.global_position) > SEARCH_ABORT_DIST:
		cancel_search()
		return
	search_t += delta
	action_progress.emit(clampf(search_t / SEARCH_TIME, 0.0, 1.0), tr("action_search"))
	if search_t >= SEARCH_TIME:
		var s := search_target
		search_target = null
		action_progress.emit(-1.0, "")
		_finish_search(s)

func _finish_search(s: Searchable) -> void:
	var out := s.outcome()
	if out == &"item" and not ChapterState.grid.can_add(s.loot_item, s.loot_count):
		AudioManager.play_sfx(&"creak", null, -6.0)
		backpack_full.emit(s.loot_item)
		search_done.emit(s, &"full")
		return  # not marked: come back with room in the pack
	ChapterState.searched.append(StringName(s.name))
	match out:
		&"item":
			AudioManager.play_sfx(&"pickup")
			ChapterState.grid.add(s.loot_item, s.loot_count)
			for i in s.loot_count:
				item_stored.emit(s.loot_item)
		&"clue":
			AudioManager.play_sfx(&"pickup")
			registry.add(s.loot_clue)
		&"note":
			AudioManager.play_sfx(&"pickup", null, -6.0)
			search_note.emit(s)
		_:
			AudioManager.play_sfx(&"creak", null, -8.0)
	search_done.emit(s, out)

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
