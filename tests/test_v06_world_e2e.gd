extends GutTest
## v0.6-A end-to-end: the REAL game scene (Game -> Village), the REAL Player + InteractionSensor, simulated E key
## events pushed through the viewport. "The prompt shows but E does nothing" must never come back:
## bells swing / ring / solve, notes open the parchment panel (and stay open), containers are searched, doors work.

var g: Node
var v: Node
var player: Player

func before_each() -> void:
	ChapterState.reset()
	TranslationServer.set_locale("en")
	g = load("res://scenes/game.tscn").instantiate()
	add_child_autofree(g)
	await get_tree().physics_frame
	await get_tree().physics_frame
	v = g.level
	player = v.get_node("Player")
	for m in get_tree().get_nodes_in_group("minions"):
		m.queue_free()

func after_each() -> void:
	get_tree().paused = false

# ---------------------------------------------------------------- helpers

func _key_e() -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = KEY_E
	e.keycode = KEY_E
	e.pressed = true
	return e

func _center_of(n: Node3D) -> Vector3:
	for c in n.get_children():
		if c is CollisionShape3D:
			return (c as CollisionShape3D).global_position
	return n.global_position

## Stand `dist` metres in front (local +z) of the interactable and look at its collider centre.
func _face(n: Node3D, dist := 1.4, from_dir := Vector3.ZERO) -> void:
	var c := _center_of(n)
	var dir := from_dir if from_dir != Vector3.ZERO else n.global_transform.basis.z
	dir.y = 0.0
	dir = dir.normalized()
	player.global_position = Vector3(c.x, 0.06, c.z) + dir * dist
	var eye := player.global_position + Vector3(0, 1.6, 0)
	var d := c - eye
	player.rotation.y = atan2(-d.x, -d.z)
	player._pitch = clampf(atan2(d.y, Vector2(d.x, d.z).length()), -1.5, 1.5)
	player.head.rotation.x = player._pitch
	player.head.position.y = 1.6
	player.velocity = Vector3.ZERO
	for i in 3:
		await get_tree().physics_frame

## Like _face, but tries the 8 compass directions until the sensor really focuses `n` (items in corners / near walls).
func _face_any(n: Node3D, dist := 1.2) -> bool:
	for k in 8:
		var a := TAU * k / 8.0
		await _face(n, dist, Vector3(cos(a), 0, sin(a)))
		if player.sensor.target == n:
			return true
	return false

func _press_e() -> void:
	get_viewport().push_input(_key_e())

func _lever(step: StringName) -> PuzzleLever:
	for l in get_tree().get_nodes_in_group("puzzle_lever"):
		if l.step_id == step:
			return l
	return null

func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout

# ---------------------------------------------------------------- bells (the owner's bug report)

func test_church_bells_end_to_end() -> void:
	var puzzle: Puzzle = v.get_node("Puzzles/ChurchBell")
	var solved: Array = []
	puzzle.solved.connect(func() -> void: solved.append(true))
	var steps: Array = []
	v.puzzle_step.connect(func(_p: StringName, s: StringName, i: int) -> void: steps.append([s, i]))
	var n := 0
	for s in [&"bell_small", &"bell_great", &"bell_cracked"]:
		var bell := _lever(s)
		await _face(bell)
		assert_eq(player.sensor.target, bell, "the sensor targets %s (prompt shows)" % s)
		assert_eq(InteractInfo.text_for(bell, tr), tr("prompt_step_" + str(s)))
		AudioManager.last_sfx = &""
		_press_e()
		n += 1
		assert_eq(bell.uses, 1, "E rang %s" % s)
		assert_eq(AudioManager.last_sfx, &"bell_toll", "the bell tolls")
		assert_true(bell.fx_busy, "the swing animation is running")
		await _wait(0.3)
		var sw := bell.get_node("Swing") as Node3D
		assert_gt(absf(sw.rotation.x), 0.05, "the bell visibly swings (%s)" % s)
	assert_eq(steps.size(), 3)
	assert_eq(solved.size(), 1, "the right order solved the puzzle")
	assert_true(ChapterState.registry.has(&"fire_scorched_church"), "clue recorded")
	assert_true(ChapterState.journal.is_done(&"fire_scorched_church"), "journal entry unlocked")

func test_wrong_bell_order_gives_feedback_and_resets() -> void:
	var puzzle: Puzzle = v.get_node("Puzzles/ChurchBell")
	var failed: Array = []
	v.puzzle_failed.connect(func(p: StringName, fails: int) -> void: failed.append([p, fails]))
	for s in [&"bell_great", &"bell_small", &"bell_cracked"]:
		await _face(_lever(s))
		_press_e()
	assert_false(puzzle.is_solved)
	assert_eq(failed, [[&"ChurchBell", 1]], "a wrong order is reported")
	assert_eq(AudioManager.last_sfx, &"puzzle_wrong", "and sounds wrong")
	for s in [&"bell_small", &"bell_great", &"bell_cracked"]:
		await _face(_lever(s))
		_press_e()
	assert_true(puzzle.is_solved, "the buffer was reset: the right order still works")

func test_cellar_casks_turn_and_the_objective_advances() -> void:
	for e in [&"woke", &"trail", &"silver_pistol_mark"]:
		ChapterState.journal.record(e)
	assert_eq(ChapterState.journal.current_objective(), &"salt_circle_door")
	for s in [&"cask_wine", &"cask_ale", &"cask_oil"]:
		var cask := _lever(s)
		await _face(cask, 1.3)
		assert_eq(player.sensor.target, cask)
		var before := (cask.get_node("Model") as Node3D).rotation.y
		_press_e()
		await _wait(0.5)
		assert_ne((cask.get_node("Model") as Node3D).rotation.y, before, "the cask turns (%s)" % s)
	assert_true(ChapterState.registry.has(&"salt_circle_door"))
	assert_eq(ChapterState.journal.current_objective(), &"crafted", "objective advanced")

func test_mill_gears_spin() -> void:
	for s in [&"gear_iron", &"gear_wood", &"gear_stone"]:
		var gear := _lever(s)
		await _face(gear, 1.3)
		assert_eq(player.sensor.target, gear)
		_press_e()
		await _wait(0.3)
		assert_ne((gear.get_node("Spin") as Node3D).rotation.z, 0.0, "the gear wheel spins (%s)" % s)
	assert_true(ChapterState.registry.has(&"iron_grave_nails"))

# ---------------------------------------------------------------- notes open the parchment (the second bug)

func test_every_note_opens_the_parchment_panel_and_stays_open() -> void:
	var notes := get_tree().get_nodes_in_group("note")
	assert_eq(notes.size(), 6)
	for n in notes:
		var focused: bool = await _face_any(n)
		assert_true(focused, "focus on %s" % n.name)
		_press_e()
		assert_true(g._reader.visible, "%s: E opened the reader" % n.name)
		await get_tree().process_frame
		assert_true(g._reader.visible, "%s: the same key press did not close it again" % n.name)
		assert_ne(g._reader.body_text(), "", "%s has text" % n.name)
		assert_ne(g._reader.body_text(), n.text_key(), "%s text is localized" % n.name)
		g._reader.close()  # the player closes it
		get_tree().paused = false
		await get_tree().process_frame

func test_reader_closes_with_a_later_e_press() -> void:
	var n: Node3D = get_tree().get_nodes_in_group("note")[0]
	await _face(n, 1.2)
	_press_e()
	assert_true(g._reader.visible)
	await get_tree().process_frame
	await get_tree().process_frame
	_press_e()
	assert_false(g._reader.visible, "a second E closes the panel")

# ---------------------------------------------------------------- searching

func test_search_a_chest_end_to_end() -> void:
	var chest: Searchable = v.get_node("NavigationRegion3D/Geometry/Furniture/Chest_Hut1")
	await _face(chest, 1.2)
	assert_eq(player.sensor.target, chest)
	assert_eq(InteractInfo.text_for(chest, tr), "Search the chest")
	_press_e()
	assert_eq(v.search_target, chest, "E started the search")
	assert_eq(AudioManager.last_sfx, &"rummage")
	await _wait(0.4)
	assert_true(g._action_bar.visible, "a progress bar shows while searching")
	assert_eq(ChapterState.grid.count_of(&"oil"), 0, "not yet")
	await _wait(0.9)
	assert_eq(ChapterState.grid.count_of(&"oil"), 1, "the loot went into the backpack")
	assert_true(ChapterState.searched.has(&"Chest_Hut1"))
	assert_false(g._action_bar.visible)
	await get_tree().physics_frame
	await get_tree().physics_frame
	assert_null(player.sensor.target, "no prompt once searched")

func test_search_an_empty_table_says_nothing_here() -> void:
	var t: Searchable = v.get_node("NavigationRegion3D/Geometry/Furniture/Table_Cottage")
	await _face(t, 1.2)
	_press_e()
	await _wait(1.2)
	assert_true(t.is_searched())
	assert_eq(ChapterState.grid.totals().size(), 0)

func test_search_a_note_container_opens_the_parchment() -> void:
	var b: Searchable = v.get_node("NavigationRegion3D/Geometry/Furniture/Bed_Cottage")
	await _face(b, 1.4, Vector3(-1, 0, 0))
	_press_e()
	await _wait(1.2)
	assert_true(g._reader.visible)
	assert_string_contains(g._reader.body_text(), "He knows my name")

func test_searched_state_persists_in_chapter_state_and_save() -> void:
	var c: Searchable = v.get_node("NavigationRegion3D/Geometry/Furniture/Chest_Cottage")
	await _face(c, 1.2)
	v.begin_search(c)
	v.advance_search(1.0)
	assert_eq(ChapterState.grid.count_of(&"cloth"), 1)
	ChapterState.save_path = "user://v06_save.json"
	ChapterState.save()
	ChapterState.reset()
	assert_true(ChapterState.searched.is_empty())
	assert_true(ChapterState.load_game())
	assert_true(c.is_searched(), "searched survives save / load")
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://v06_save.json"))
	ChapterState.save_path = "user://save.json"

func test_a_full_backpack_does_not_consume_the_container() -> void:
	var grid := ChapterState.grid
	while grid.can_add(&"bandage", 1):
		grid.add(&"bandage", 1)
	var c: Searchable = v.get_node("NavigationRegion3D/Geometry/Furniture/Chest_Cottage")
	await _face(c, 1.2)
	v.begin_search(c)
	v.advance_search(1.0)
	assert_false(c.is_searched(), "still searchable once there is room")

func test_every_crafting_supply_is_obtainable() -> void:
	var need := {&"silver": 1, &"salt": 1, &"iron": 1, &"oil": 1, &"wood": 2, &"cloth": 4}
	var have := {}
	for p in get_tree().get_nodes_in_group("pickup"):
		if p.item != &"":
			have[p.item] = int(have.get(p.item, 0)) + 1
	for s in get_tree().get_nodes_in_group("searchable"):
		if s.loot_item != &"":
			have[s.loot_item] = int(have.get(s.loot_item, 0)) + s.loot_count
	for k in need:
		assert_gte(int(have.get(k, 0)), int(need[k]), "enough %s in the village" % k)
	var extras := 0
	for s in get_tree().get_nodes_in_group("searchable"):
		if s.loot_item != &"":
			extras += 1
	assert_gte(extras, 8, "a sensible amount of loot hides in houses and yards")

func test_spare_silver_and_salt_keep_the_ending_winnable() -> void:
	var have := {}
	for p in get_tree().get_nodes_in_group("pickup"):
		if p.item != &"":
			have[p.item] = int(have.get(p.item, 0)) + 1
	for s in get_tree().get_nodes_in_group("searchable"):
		if s.loot_item != &"":
			have[s.loot_item] = int(have.get(s.loot_item, 0)) + s.loot_count
	assert_gte(int(have.get(&"silver", 0)), 3, "silver for the stake, plus 2 spares")
	assert_gte(int(have.get(&"salt", 0)), 3, "salt for the ring, plus 2 spares")
	assert_gte(int(have.get(&"wood", 0)), 3)
	assert_gte(int(have.get(&"cloth", 0)), 5)
