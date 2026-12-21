extends GutTest
## Scene flow: game -> village -> crypt -> village, death, win.

func before_each() -> void:
	ChapterState.reset()
	TranslationServer.set_locale("en")

func _game() -> Node:
	var g: Node = load("res://scenes/game.tscn").instantiate()
	add_child_autofree(g)
	return g

func test_game_starts_in_village() -> void:
	var g := _game()
	assert_not_null(g.level.get_node_or_null("CryptDoor"))

func test_enter_crypt_passes_crafted_items_and_leave_returns() -> void:
	ChapterState.registry.add(&"silver_pistol_mark")
	ChapterState.registry.add(&"salt_circle_door")
	ChapterState.inventory = {&"silver": 1, &"wood": 1, &"salt": 1, &"cloth": 1}
	var g := _game()
	g.level.enter_crypt.emit()
	await get_tree().process_frame
	assert_true(g.level is Crypt)
	assert_eq(TrapSequence.resolve(g.level.items), &"win")
	g.level.leave_requested.emit()
	await get_tree().process_frame
	assert_not_null(g.level.get_node_or_null("CryptDoor"))
	assert_eq(ChapterState.checkpoint, &"CP_Crypt")
	var pl: Node3D = g.level.get_node("Player")
	assert_lt(pl.global_position.distance_to(g.level.get_node("Checkpoints/CP_Crypt").global_position), 0.1)

func test_crypt_without_items_hints() -> void:
	var g := _game()
	g.level.enter_crypt.emit()
	await get_tree().process_frame
	g.level.get_node("Player").interacted.emit(g.level.get_node("Altar"))
	assert_eq(g.narrator.current_key, &"crypt_enter")
	assert_true(g.narrator.queue.has(&"trap_missing_weakness"))

func test_death_respawns_at_checkpoint_keeping_progress() -> void:
	var g := _game()
	var v: Node = g.level
	v.registry.add(&"silver_pistol_mark")
	v.inventory[&"salt"] = 1
	v.get_node("Checkpoints/CP_Crossroads").reached.emit(v.get_node("Checkpoints/CP_Crossroads"))
	v.get_node("Player").global_position = Vector3(10, 0.1, 10)
	v.get_node("Minions").get_child(0).caught_player.emit()
	assert_lt(v.get_node("Player").global_position.distance_to(v.get_node("Checkpoints/CP_Crossroads").global_position), 0.1)
	assert_true(v.registry.has(&"silver_pistol_mark"))
	assert_eq(v.inventory.get(&"salt"), 1)
	assert_true(g.narrator.current_key == &"death_hint" or g.narrator.queue.has(&"death_hint"))

func test_win_marks_completed_and_plays_song() -> void:
	var g := _game()
	g._on_trap_won()
	assert_true(ChapterState.completed)
	assert_eq(g.narrator.current_key, &"ending_1")

func test_collected_pickups_stay_collected_on_reload() -> void:
	var g := _game()
	var pk: Node
	for c in get_tree().get_nodes_in_group("pickup"):
		if c.item != &"":
			pk = c
	g.level.get_node("Player").interacted.emit(pk)
	var nm := pk.name
	g.enter_village()
	await get_tree().process_frame
	assert_false(g.level.get_node("Pickups/" + str(nm)).visible)

func test_main_menu_scene_instantiates() -> void:
	var m: Node = load("res://scenes/main_menu.tscn").instantiate()
	add_child_autofree(m)
	assert_gt(m.get_child_count(), 0)
