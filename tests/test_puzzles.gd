extends GutTest

func _mk(script: GDScript) -> Puzzle:
	var p: Puzzle = script.new()
	p.registry = ClueRegistry.new()
	add_child_autofree(p)
	return p

func _cases() -> Array:
	return [
		[preload("res://scripts/world/puzzle_cellar_key.gd"), &"salt_circle_door"],
		[preload("res://scripts/world/puzzle_church_bell.gd"), &"fire_scorched_church"],
		[preload("res://scripts/world/puzzle_mill_gears.gd"), &"iron_grave_nails"],
	]

func test_correct_sequence_solves_and_adds_clue() -> void:
	for c in _cases():
		var p := _mk(c[0])
		watch_signals(p)
		assert_true(p.attempt(p.solution.duplicate()), str(c[1]))
		assert_signal_emitted(p, "solved")
		assert_true(p.registry.has(c[1]))
		assert_true(p.is_solved)

func test_wrong_sequences_do_nothing() -> void:
	for c in _cases():
		var p := _mk(c[0])
		watch_signals(p)
		var rev := p.solution.duplicate()
		rev.reverse()
		var short := p.solution.duplicate()
		short.pop_back()
		var long := p.solution.duplicate()
		long.append(&"extra")
		for bad in [rev, short, long, [], [&"x", &"y", &"z"]]:
			assert_false(p.attempt(bad))
		assert_signal_not_emitted(p, "solved")
		assert_false(p.registry.has(c[1]))

func test_solving_twice_emits_once() -> void:
	var p := _mk(_cases()[0][0])
	watch_signals(p)
	p.attempt(p.solution.duplicate())
	assert_false(p.attempt(p.solution.duplicate()))
	assert_signal_emit_count(p, "solved", 1)

func test_puzzles_are_distinct() -> void:
	var seen := {}
	for c in _cases():
		var p := _mk(c[0])
		assert_false(seen.has(p.solution))
		seen[p.solution] = true

func test_push_step_buffer_attempts_when_full() -> void:
	var p := _mk(_cases()[0][0])
	for s in p.solution:
		p.push_step(s)
	assert_true(p.is_solved)

# --- village ---
func before_each() -> void:
	ChapterState.reset()

func _village() -> Node:
	var v: Node = load("res://scenes/village.tscn").instantiate()
	add_child_autofree(v)
	return v

func test_village_every_recipe_craftable_from_pickups() -> void:
	var v := _village()
	var inv := {}
	for p in get_tree().get_nodes_in_group("pickup"):
		if p.item != &"":
			inv[p.item] = int(inv.get(p.item, 0)) + 1
	for r in Crafting.RECIPES:
		var need: Dictionary = Crafting.RECIPES[r].ingredients
		for k in need:
			assert_gte(int(inv.get(k, 0)), 1, "no %s for %s" % [k, r])
	# all recipes simultaneously
	var total := {}
	for r in Crafting.RECIPES:
		for k in Crafting.RECIPES[r].ingredients:
			total[k] = int(total.get(k, 0)) + Crafting.RECIPES[r].ingredients[k]
	for k in total:
		assert_gte(int(inv.get(k, 0)), total[k], "not enough %s for all recipes" % k)

func test_village_has_required_content() -> void:
	var v := _village()
	assert_not_null(v.get_node_or_null("Player"))
	assert_not_null(v.get_node_or_null("PlayerSpawn"))
	assert_not_null(v.get_node_or_null("NavigationRegion3D"))
	assert_not_null(v.get_node_or_null("CryptDoor"))
	assert_gte(get_tree().get_nodes_in_group("minions").size(), 2)
	assert_lte(get_tree().get_nodes_in_group("minions").size(), 3)
	assert_gte(get_tree().get_nodes_in_group("hiding_spot").size(), 3)
	assert_gte(get_tree().get_nodes_in_group("checkpoint").size(), 2)
	assert_eq(get_tree().get_nodes_in_group("puzzle").size(), 3)

func test_all_pickups_and_clues_reachable_on_navmesh() -> void:
	var v := _village()
	await get_tree().physics_frame
	await get_tree().physics_frame
	await get_tree().physics_frame
	var map: RID = v.get_node("NavigationRegion3D").get_navigation_map()
	var start: Vector3 = v.get_node("PlayerSpawn").global_position
	var targets := get_tree().get_nodes_in_group("pickup") + get_tree().get_nodes_in_group("puzzle_lever") + get_tree().get_nodes_in_group("crypt_door")
	assert_gt(targets.size(), 10)
	for t in targets:
		var goal: Vector3 = NavigationServer3D.map_get_closest_point(map, t.global_position)
		var path := NavigationServer3D.map_get_path(map, start, goal, true)
		assert_gt(path.size(), 0, "no path to %s" % t.name)
		if path.size() > 0:
			assert_lt(path[path.size() - 1].distance_to(goal), 0.6, "unreachable %s" % t.name)
		var flat := Vector2(goal.x - t.global_position.x, goal.z - t.global_position.z).length()
		assert_lt(flat, 1.6, "%s not near navmesh" % t.name)

func test_interactions_wire_pickup_hiding_and_levers() -> void:
	var v := _village()
	var player: Node = v.get_node("Player")
	var pk: Node
	for c in get_tree().get_nodes_in_group("pickup"):
		if c.item != &"":
			pk = c
	player.interacted.emit(pk)
	assert_true(pk.collected)
	assert_gt(v.inventory.size(), 0)
	var hs: HidingSpot = get_tree().get_nodes_in_group("hiding_spot")[0]
	player.interacted.emit(hs.get_node("Body"))
	assert_true(player.hidden)
	player.interacted.emit(hs.get_node("Body"))
	assert_true(player.hidden, "cannot leave while still climbing in")
	player.hide_session.tick(1.0, false)
	player.interacted.emit(hs.get_node("Body"))
	assert_false(player.hidden)

func test_levers_solve_puzzle_and_clue_goes_to_registry() -> void:
	var v := _village()
	var player: Node = v.get_node("Player")
	var puzzle: Puzzle = v.get_node("Puzzles/CellarKey")
	for s in puzzle.solution:
		for l in get_tree().get_nodes_in_group("puzzle_lever"):
			if l.puzzle_name == &"CellarKey" and l.step_id == s:
				player.interacted.emit(l)
	assert_true(v.registry.has(&"salt_circle_door"))

func test_checkpoint_respawn_keeps_clues() -> void:
	var v := _village()
	v.registry.add(&"silver_pistol_mark")
	var cp: Node = get_tree().get_nodes_in_group("checkpoint")[1]
	v.activate_checkpoint(cp)
	v.get_node("Player").global_position = Vector3(0, 0, 0)
	v.respawn_player()
	assert_lt(v.get_node("Player").global_position.distance_to(cp.global_position), 1.0)
	assert_true(v.registry.has(&"silver_pistol_mark"))
