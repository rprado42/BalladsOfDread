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
	assert_true(ChapterState.grid.craft(&"silver_stake").ok)  # crafted in the backpack, not automatically
	assert_true(ChapterState.grid.craft(&"salt_ring").ok)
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
	ChapterState.grid.add(&"salt", 1)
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

func test_new_game_wakes_player_with_first_objective() -> void:
	ChapterState.pending_intro = true
	var g := _game()
	assert_true(ChapterState.journal.is_done(&"woke"))
	assert_eq(g.narrator.current_key, &"wake_1")
	assert_eq(g._goal_label.text, tr("obj_trail"))
	assert_false(ChapterState.pending_intro)

func test_continue_skips_wake_up() -> void:
	ChapterState.pending_intro = false
	var g := _game()
	assert_false(g.narrator.is_active())
	assert_false(ChapterState.journal.is_done(&"woke"))

func test_trail_trigger_and_clue_advance_hud() -> void:
	var g := _game()
	g.level.get_node("Signs/TrailTrigger").fire()
	assert_true(ChapterState.journal.is_done(&"trail"))
	assert_eq(g._goal_label.text, tr("obj_silver_pistol_mark"))
	g.level.registry.add(&"silver_pistol_mark")
	assert_eq(g._goal_label.text, tr("obj_salt_circle_door"))

func test_reading_note_unlocks_journal_entry_and_opens_reader() -> void:
	var g := _game()
	var n: Note = g.level.get_node("Notes/note_toy")
	g.level.get_node("Player").interacted.emit(n)
	assert_true(ChapterState.journal.is_done(&"note_toy"))
	assert_true(g._reader.visible)
	assert_eq(g._reader.body_text(), tr("note_toy"))
	assert_true(get_tree().paused)
	g._reader.close()
	assert_false(get_tree().paused)

func test_journal_lists_entries() -> void:
	var g := _game()
	g.level.registry.add(&"silver_pistol_mark")
	g.open_journal()
	assert_true(g._reader.visible)
	assert_string_contains(g._reader.body_text(), tr("jr_silver_pistol_mark"))
	g._reader.close()
	assert_false(get_tree().paused)

func test_idle_speaks_hint_and_shows_lantern_then_progress_clears() -> void:
	var g := _game()
	g._process(61.0)
	assert_true(g.narrator.current_key == &"hint_woke" or g.narrator.queue.has(&"hint_woke"))
	var gd: Guidance = g.level.get_node("Guidance")
	assert_true(gd.is_showing())
	ChapterState.journal.record(&"woke")
	g._process(0.1)
	assert_false(gd.is_showing())

func test_village_has_story_props() -> void:
	var g := _game()
	assert_eq(g.level.get_node("Notes").get_child_count(), 6)
	assert_not_null(g.level.get_node("Signs/BrokenDoor"))
	for o in Journal.OBJECTIVES:
		assert_not_null(g.level.get_node("Guidance").anchor_for(o), str(o))
