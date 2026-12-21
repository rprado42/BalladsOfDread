extends GutTest
## v0.6-A: real doors and walled interiors (Door, DoorLeaf, village houses, minions opening doors, muffled hearing).

class FakeMinion extends Node3D:
	var heard: Array[float] = []
	func hear_noise(_pos: Vector3, loudness: float) -> void:
		heard.append(loudness)

var v: Node
var player: Player

func before_each() -> void:
	ChapterState.reset()
	TranslationServer.set_locale("en")
	v = load("res://scenes/village.tscn").instantiate()
	add_child_autofree(v)
	for m in get_tree().get_nodes_in_group("minions"):
		m.queue_free()
	player = v.get_node("Player")
	player.set_physics_process(false)
	await get_tree().physics_frame
	await get_tree().physics_frame

func _doors() -> Array:
	return get_tree().get_nodes_in_group("doors")

func _blocked_at(door: Door) -> bool:
	# a player capsule standing in the middle of the doorway
	var q := PhysicsShapeQueryParameters3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.35
	cap.height = 1.7
	q.shape = cap
	q.collision_mask = player.collision_mask
	q.exclude = [player.get_rid()]
	q.transform = Transform3D(Basis.IDENTITY, door.global_position + Vector3(0, 0.91, 0))
	return not door.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()

func _outside(door: Door, dist := 2.0) -> Vector3:
	return door.global_position + door.global_transform.basis.z * dist

func _inside(door: Door, dist := 2.0) -> Vector3:
	return door.global_position - door.global_transform.basis.z * dist

func _settle() -> void:
	await get_tree().create_timer(0.7).timeout
	await get_tree().physics_frame
	await get_tree().physics_frame

# ---------------------------------------------------------------- state, animation, collision

func test_every_house_has_a_real_door_that_starts_closed_and_solid() -> void:
	var names := []
	for d in _doors():
		names.append(str(d.name))
		assert_false(d.is_open, "%s starts closed" % d.name)
		assert_true(_blocked_at(d), "%s is solid while closed" % d.name)
		assert_eq(d.angle_deg(), 0.0)
	names.sort()
	assert_eq(names, ["Door_Cellar", "Door_Church", "Door_Hut1", "Door_Hut2", "Door_Mill"])

func test_e_opens_and_closes_with_a_half_second_swing_and_sounds() -> void:
	var d: Door = v.get_node("Doors/Door_Mill")
	assert_eq(d.press(_outside(d)), &"opened")
	assert_true(d.is_open)
	assert_eq(AudioManager.last_sfx, &"door_creak")
	await get_tree().create_timer(0.2).timeout
	assert_gt(d.angle_deg(), 5.0, "the leaf is swinging")
	assert_lt(d.angle_deg(), 95.0, "and has not finished yet")
	await _settle()
	assert_almost_eq(d.angle_deg(), Door.SWING_DEG, 1.0)
	assert_false(_blocked_at(d), "an open door leaves the doorway free")
	assert_eq(d.press(_outside(d)), &"closed")
	await get_tree().create_timer(0.55).timeout
	assert_eq(AudioManager.last_sfx, &"door_close")
	await _settle()
	assert_eq(d.angle_deg(), 0.0)
	assert_true(_blocked_at(d), "closed again: solid")

func test_the_leaf_swings_away_from_whoever_opens_it() -> void:
	var d: Door = v.get_node("Doors/Door_Church")
	d.press(_outside(d))
	assert_eq(d.swing_dir, 1.0, "opened from outside it swings into the building")
	d.set_open_instant(false)
	d.press(_inside(d))
	d._tick_hold(0.1, false)  # tap
	assert_true(d.is_open)
	assert_eq(d.swing_dir, -1.0, "opened from inside it swings outside")

func test_prompts_open_close_and_hold_hint() -> void:
	var d: Door = v.get_node("Doors/Door_Cellar")
	assert_eq(tr(d.prompt_key(_outside(d))), "Open door")
	assert_string_contains(tr(d.prompt_key(_inside(d))), "hold")
	d.set_open_instant(true)
	assert_eq(tr(d.prompt_key(_outside(d))), "Close door")
	player.global_position = _outside(d, 1.5)
	assert_eq(InteractInfo.text_for(d.leaf, tr), "Close door")
	assert_true(InteractInfo.is_active(d.leaf))

func test_a_door_will_not_close_on_somebody_standing_in_the_doorway() -> void:
	var d: Door = v.get_node("Doors/Door_Hut1")
	d.set_open_instant(true)
	player.global_position = d.global_position
	assert_eq(d.press(player.global_position), &"blocked")
	assert_true(d.is_open)
	player.global_position = _outside(d, 3.0)
	assert_eq(d.press(player.global_position), &"closed")

func test_walls_are_thick_and_solid() -> void:
	var geo := v.get_node("NavigationRegion3D/Geometry")
	for nm in ["Cellar", "Church", "Mill", "Hut1", "Hut2", "Cottage"]:
		for side in ["_N", "_W", "_E", "_SL", "_SR"]:
			var b := geo.get_node(nm + side) as StaticBody3D
			var sz := ((b.get_child(0) as CollisionShape3D).shape as BoxShape3D).size
			assert_gte(minf(sz.x, sz.z), 0.4 - 0.001, "%s%s is a thick wall" % [nm, side])
			assert_gte(sz.y, 3.0, "%s%s reaches the ceiling" % [nm, side])
	# walking into a wall of the mill from outside is stopped
	var wall := geo.get_node("Mill_E") as StaticBody3D
	player.global_position = wall.global_position + Vector3(2.0, 0.06 - wall.global_position.y, 0)
	assert_true(player.test_move(player.global_transform, Vector3(-3, 0, 0)), "the east wall stops the player")

func test_a_closed_door_blocks_walking_and_an_open_one_does_not() -> void:
	var d: Door = v.get_node("Doors/Door_Mill")
	player.global_position = _outside(d, 1.5) + Vector3(0, 0.06, 0)
	var into := -d.global_transform.basis.z * 3.0
	assert_true(player.test_move(player.global_transform, into), "closed: blocked")
	d.set_open_instant(true)
	await get_tree().physics_frame
	await get_tree().physics_frame
	assert_false(player.test_move(player.global_transform, into), "open: free to walk in")

# ---------------------------------------------------------------- senses

func test_a_closed_door_blocks_line_of_sight_and_an_open_one_does_not() -> void:
	var d: Door = v.get_node("Doors/Door_Church")
	var space := d.get_world_3d().direct_space_state
	var from := _outside(d, 3.0) + Vector3(0, 1.6, 0)
	var to := _inside(d, 3.0) + Vector3(0, 1.0, 0)
	var q := PhysicsRayQueryParameters3D.create(from, to)
	assert_false(space.intersect_ray(q).is_empty(), "closed: the leaf blocks the minion's eyes")
	d.set_open_instant(true)
	await get_tree().physics_frame
	await get_tree().physics_frame
	assert_true(space.intersect_ray(q).is_empty(), "open: a clear line")

func test_hearing_is_halved_through_a_closed_door() -> void:
	var d: Door = v.get_node("Doors/Door_Church")
	var ear := FakeMinion.new()
	add_child_autofree(ear)
	ear.add_to_group("minions")
	ear.global_position = _outside(d, 3.0)
	var emitter := NoiseEmitter.new()
	add_child_autofree(emitter)
	emitter.emit_at(_inside(d, 3.0), 1.0)
	assert_almost_eq(ear.heard[0], Door.MUFFLE, 0.001, "closed door: x0.5")
	d.set_open_instant(true)
	emitter.emit_at(_inside(d, 3.0), 1.0)
	assert_almost_eq(ear.heard[1], 1.0, 0.001, "open door: full")
	d.set_open_instant(false)
	emitter.emit_at(_outside(d, 6.0), 1.0)  # both on the same side
	assert_almost_eq(ear.heard[2], 1.0, 0.001)

# ---------------------------------------------------------------- barricade + minions

func test_hold_e_inside_bars_the_door_and_a_tap_just_opens_it() -> void:
	var d: Door = v.get_node("Doors/Door_Mill")
	var prog: Array = []
	d.bar_progress.connect(func(f: float) -> void: prog.append(f))
	assert_eq(d.press(_inside(d)), &"hold")
	d._tick_hold(0.5, true)
	assert_false(d.barred)
	d._tick_hold(0.6, true)
	assert_true(d.barred, "held for 1 s: barred")
	assert_eq(AudioManager.last_sfx, &"door_bar")
	assert_gt(prog.size(), 1)
	assert_eq(prog[-1], -1.0, "the progress bar hides again")
	assert_false(d.is_open)
	assert_eq(d.press(_outside(d)), &"barred_out", "from outside a barred door will not open")
	assert_eq(tr(d.prompt_key(_inside(d))), "Remove the bar")
	assert_eq(d.press(_inside(d)), &"unbarred")
	assert_false(d.barred)
	# a tap
	d.press(_inside(d))
	d._tick_hold(0.1, false)
	assert_true(d.is_open, "tap = open")

func _minion_at(d: Door, side: float) -> FakeMinion:
	var m := FakeMinion.new()
	add_child_autofree(m)
	m.add_to_group("minions")
	m.global_position = d.global_position + d.global_transform.basis.z * side
	return m

func test_a_minion_opens_a_closed_door_after_a_delay() -> void:
	var d: Door = v.get_node("Doors/Door_Cellar")
	var m := _minion_at(d, 0.8)
	var opened: Array = []
	d.minion_opened.connect(func(by: Node) -> void: opened.append(by))
	for i in 10:
		d.tick_minions(0.1)  # 1.0 s
	assert_false(d.is_open, "not yet: it is thumping")
	for i in 7:
		d.tick_minions(0.1)  # 1.7 s
	assert_true(d.is_open, "opens after ~1.5 s")
	assert_eq(opened, [m])

func test_a_barred_door_holds_a_minion_for_about_six_seconds() -> void:
	var d: Door = v.get_node("Doors/Door_Cellar")
	d.set_barred(true)
	_minion_at(d, 0.8)
	for i in 55:
		d.tick_minions(0.1)  # 5.5 s
	assert_false(d.is_open, "still holding")
	for i in 8:
		d.tick_minions(0.1)
	assert_true(d.is_open, "broken after ~6 s")
	assert_false(d.barred)

func test_a_minion_walking_past_does_not_open_a_door() -> void:
	var d: Door = v.get_node("Doors/Door_Cellar")
	var m := _minion_at(d, 6.0)
	for i in 40:
		d.tick_minions(0.1)
	assert_false(d.is_open)
	m.queue_free()

func test_a_real_minion_is_blocked_by_a_closed_door_and_gets_through_an_open_one() -> void:
	var d: Door = v.get_node("Doors/Door_Mill")
	var scene: PackedScene = load("res://scenes/minion.tscn")
	var m: Minion = scene.instantiate()
	v.get_node("Minions").add_child(m)
	m.global_position = _outside(d, 1.2)
	m.player = player
	await get_tree().physics_frame
	assert_true(m.test_move(m.global_transform, -d.global_transform.basis.z * 3.0), "the closed leaf stops it")
	d.set_open_instant(true)
	await get_tree().physics_frame
	await get_tree().physics_frame
	assert_false(m.test_move(m.global_transform, -d.global_transform.basis.z * 3.0), "open: it walks in")

# ---------------------------------------------------------------- interiors are playable

func test_interiors_are_in_the_navmesh_and_everything_inside_is_reachable() -> void:
	await get_tree().physics_frame
	var map: RID = v.get_node("NavigationRegion3D").get_navigation_map()
	var start: Vector3 = v.get_node("PlayerSpawn").global_position
	var targets: Array = get_tree().get_nodes_in_group("searchable") + get_tree().get_nodes_in_group("pickup") + get_tree().get_nodes_in_group("note")
	assert_gt(targets.size(), 40)
	for t in targets:
		# solid containers carve their own hole out of the navmesh: stand in front of them (any side is fine, try all four)
		var best := 99.0
		var reached := false
		for k in 4:
			var a := TAU * k / 4.0
			var spot: Vector3 = t.global_position + Vector3(cos(a), 0, sin(a)) * (1.3 if t is Searchable else 0.0)
			var goal := NavigationServer3D.map_get_closest_point(map, spot)
			var path := NavigationServer3D.map_get_path(map, start, goal, true)
			if path.size() > 0 and path[path.size() - 1].distance_to(goal) < 0.6 and Vector2(goal.x - spot.x, goal.z - spot.z).length() < 1.0:
				reached = true
				break
		assert_true(reached, "%s reachable on the navmesh" % t.name)
	# the doors themselves are not cut out of the navmesh (minions path through and open them)
	for d in _doors():
		var goal := NavigationServer3D.map_get_closest_point(map, d.global_position)
		var path := NavigationServer3D.map_get_path(map, start, goal, true)
		assert_lt(path[path.size() - 1].distance_to(goal), 0.6, "%s doorway reachable" % d.name)

func test_every_house_has_light_and_furniture_inside() -> void:
	for nm in ["Cellar", "Church", "Mill", "Hut1", "Hut2", "Cottage"]:
		assert_not_null(v.get_node_or_null("TorchIn" + nm), "%s has interior light" % nm)
		assert_not_null(v.get_node_or_null(nm + "_Visual/Ceiling"), "%s has a ceiling" % nm)
		assert_not_null(v.get_node_or_null(nm + "_Visual/InteriorFloor"), "%s has a floor" % nm)
	var kinds := {}
	for s in get_tree().get_nodes_in_group("searchable"):
		kinds[s.kind] = true
	for k in ["table", "chest", "shelf", "bed", "cupboard", "crate", "barrel"]:
		assert_true(kinds.has(k), "searchable %s exists" % k)

func test_a_patrolling_minion_opens_the_cellar_door_and_walks_in() -> void:
	# Minion2's patrol starts at the cellar doorway and leads inside: the closed leaf stops it, it thumps, opens, enters
	var d: Door = v.get_node("Doors/Door_Cellar")
	var m: Minion = v.get_node_or_null("Minions/Minion2")
	if m == null:  # before_each freed the minions: build one like the village does
		m = (load("res://scenes/minion.tscn") as PackedScene).instantiate()
		v.get_node("Minions").add_child(m)
		var pts: Array[Vector3] = [Vector3(-20, 0, 6), Vector3(-20, 0, -4), Vector3(-26, 0, 0)]
		m.set("patrol_points", pts)
		m.global_position = pts[0]
	m.player = player
	player.global_position = Vector3(0, 0.1, 30)
	var entered := false
	for i in 330:
		await get_tree().physics_frame
		if m.global_position.z < 3.0:
			entered = true
			break
	assert_true(d.is_open, "the minion opened the door")
	assert_true(entered, "and walked into the house")
