extends GutTest
## v0.5-B regression audit: EVERY interactable of scenes/village.tscn and scenes/crypt.tscn must be reachable,
## focusable (prompt text), activatable with E and with a left click (real viewport input), and pickups must end
## up in the grid backpack and vanish from the world. Fails when any interactable becomes unreachable or unpickable.

const CELL := 0.5
const RINGS: Array[float] = [0.8, 1.1, 1.5, 1.9, 2.3]
const ANGLE_STEPS := 24
const PLAYER_R := 0.35
const PLAYER_H := 1.7
const EYE := 1.6
const Village_SEARCH_TIME := 1.0

func before_each() -> void:
	ChapterState.reset()
	TranslationServer.set_locale("en")

# ---------------------------------------------------------------- helpers

func _load(path: String) -> Node:
	var v: Node = load(path).instantiate()
	add_child_autofree(v)
	for m in get_tree().get_nodes_in_group("minions"):
		m.queue_free()
	return v

func _interactables(root: Node) -> Array[Node3D]:
	var out: Array[Node3D] = []
	for n in get_tree().get_nodes_in_group("interactable"):
		if n is Node3D and root.is_ancestor_of(n):
			out.append(n)
	return out

func _shape(n: Node) -> CollisionShape3D:
	for c in n.get_children():
		if c is CollisionShape3D:
			return c
	return null

func _free_at(space: PhysicsDirectSpaceState3D, p: Vector3, player: Player) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = PLAYER_R
	cap.height = PLAYER_H
	q.shape = cap
	q.transform = Transform3D(Basis.IDENTITY, Vector3(p.x, 0.06 + PLAYER_H * 0.5, p.z))
	q.collision_mask = player.collision_mask
	q.exclude = [player.get_rid()]
	return space.intersect_shape(q, 1).is_empty()

## Cells (Vector2i) the player capsule can stand on and reach from the spawn on foot (flood fill).
func _reachable(space: PhysicsDirectSpaceState3D, start: Vector3, player: Player, half := 45.0) -> Dictionary:
	var seen := {}
	var s := Vector2i(roundi(start.x / CELL), roundi(start.z / CELL))
	var lim := int(half / CELL)
	var queue: Array[Vector2i] = [s]
	seen[s] = true
	var head := 0
	while head < queue.size():
		var c := queue[head]
		head += 1
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = c + d
			if seen.has(n) or absi(n.x) > lim or absi(n.y) > lim:
				continue
			if _free_at(space, Vector3(n.x * CELL, 0, n.y * CELL), player):
				seen[n] = true
				queue.append(n)
	return seen

func _aim(player: Player, pos: Vector3, target: Vector3) -> void:
	player.global_position = pos
	var eye := pos + Vector3(0, EYE, 0)
	var d := target - eye
	player.rotation.y = atan2(-d.x, -d.z)
	player._pitch = clampf(atan2(d.y, Vector2(d.x, d.z).length()), -1.5, 1.5)
	player.head.rotation.x = player._pitch
	player.head.position.y = EYE

## The sensor runs in _physics_process; call it synchronously (nothing moves, the physics space is static).
func _focus(player: Player) -> Node:
	player.sensor.set_target(player.sensor._find_target())
	return player.sensor.target

func _key_event() -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = KEY_E
	e.keycode = KEY_E
	e.pressed = true
	return e

func _click_event() -> InputEventMouseButton:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	e.position = Vector2(640, 360)
	e.global_position = e.position
	return e

## Candidate standing spots around `n` that the player can really reach, nearest ring first.
func _spots(n: Node3D, reach: Dictionary, space: PhysicsDirectSpaceState3D, player: Player) -> Array[Vector3]:
	var cs := _shape(n)
	var centre := cs.global_position if cs != null else n.global_position
	var out: Array[Vector3] = []
	for r in RINGS:
		for a in ANGLE_STEPS:
			var ang := TAU * a / ANGLE_STEPS
			var p := Vector3(centre.x + cos(ang) * r, 0.0, centre.z + sin(ang) * r)
			if reach.has(Vector2i(roundi(p.x / CELL), roundi(p.z / CELL))) and _free_at(space, p, player):
				out.append(p)
	return out

func _visual_blockers(root: Node, except: Node) -> Array[AABB]:
	var out: Array[AABB] = []
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var c: Node = stack.pop_back()
		if c == except or c.name == &"GroundVisual" or str(c.name).begins_with("Roof") or str(c.name).begins_with("Rubble") or str(c.name) == "Strigoi" or c is CharacterBody3D or c.is_in_group("minions") or "Arch" in str(c.name) or str(c.name).begins_with("@Node3D@") or str(c.name) == "Dust":
			continue
		if c is MeshInstance3D and c.mesh != null and c.get_parent() != null and not (c.get_parent() is StaticBody3D and (c.get_parent() as Node).is_in_group("interactable")):
			var bb: AABB = c.global_transform * c.get_aabb()
			if bb.size.y > 0.3 and bb.size.y < 6.0:
				out.append(bb)
		stack.append_array(c.get_children())
	return out

func _visually_clear(eye: Vector3, target: Vector3, blockers: Array[AABB]) -> bool:
	for bb in blockers:
		if bb.has_point(target):
			continue  # the item is set into this wall / frame (doors): that is not hiding it
		if bb.intersects_segment(eye, target - (target - eye).normalized() * 0.15):
			return false
	return true

## Audit one scene. mode = "key" (E) or "mouse" (left click pushed through the viewport).
func _audit(path: String, mode: String) -> Dictionary:
	var root := _load(path)
	await get_tree().physics_frame
	await get_tree().physics_frame
	# houses start with closed doors (solid): a player opens them with E; the audit opens them so interiors are reachable
	for d in get_tree().get_nodes_in_group("doors"):
		d.set_open_instant(true)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var player: Player = root.get_node("Player")
	player.set_physics_process(false)
	var space := player.get_world_3d().direct_space_state
	var spawn := (root.get_node("PlayerSpawn") as Node3D).global_position if root.has_node("PlayerSpawn") else player.global_position
	var reach := _reachable(space, spawn, player)
	var report := {"root": root, "player": player, "problems": [], "count": 0, "detail": {}}
	var problems: Array = report.problems
	var seen_ids := {}
	for n in _interactables(root):
		report.count += 1
		var nm := str(n.name)
		var cs := _shape(n)
		if cs == null or cs.disabled or cs.shape == null:
			problems.append("%s: no active collision shape" % nm)
			continue
		var centre := cs.global_position
		# item buried inside another collider / sunk below the floor / out of reach in height
		var pq := PhysicsPointQueryParameters3D.new()
		pq.position = centre
		pq.collision_mask = 0xFFFFF
		pq.exclude = [n.get_rid()] if n is CollisionObject3D else []
		for h in space.intersect_point(pq, 4):
			var col := h.collider as Node
			if col != null and str(col.name) != "Floor" and col != n and not n.is_ancestor_of(col) and not col.is_ancestor_of(n):
				problems.append("%s: collider centre buried inside %s" % [nm, col.get_path()])
		if centre.y < 0.0 or centre.y > 2.4:
			problems.append("%s: collider centre at implausible height %.2f" % [nm, centre.y])
		# collider must really cover the model (v0.4 swapped the models)
		var mi := n.get_node_or_null("Model") as MeshInstance3D
		if mi != null and mi.mesh != null:
			var mb := mi.global_transform * mi.get_aabb()
			var sb := (cs.shape as BoxShape3D).size if cs.shape is BoxShape3D else Vector3.ONE
			var cb := AABB(centre - sb * 0.5, sb)  # axis-aligned approximation is enough for the overlap check
			var inter := mb.grow(0.25).intersection(cb.grow(0.25))
			if inter.size == Vector3.ZERO or mb.get_center().distance_to(centre) > maxf(0.6, mb.size.length() * 0.6):
				problems.append("%s: collider does not match its model (collider %s, model %s)" % [nm, cb, mb])
		var blockers := _visual_blockers(root, n)
		var key := str(root.get_path_to(n))
		if seen_ids.has(key):
			problems.append("%s: duplicate node path" % key)
		seen_ids[key] = true
		# reachable spots + focus from each
		var spots := _spots(n, reach, space, player)
		if spots.is_empty():
			problems.append("%s: no reachable standing spot within %.1f m" % [nm, RINGS[-1]])
			continue
		var ok: Array[Vector3] = []
		var stolen: Dictionary = {}
		for p in spots:
			_aim(player, p, centre)
			var t := _focus(player)
			if t == n:
				ok.append(p)
			elif t != null:
				stolen[str(t.name)] = true
		var frac := float(ok.size()) / float(spots.size())
		report.detail[nm] = {"spots": spots.size(), "focused": ok.size(), "stolen_by": stolen.keys()}
		# VISUAL line of sight: kit walls / door leaves have no colliders of their own, so physics says "reachable"
		# while the model is hidden behind them (v0.4: the table and the toy horse stood behind a door leaf)
		var seen_n := 0
		var mcen := (mi.global_transform * mi.get_aabb()).get_center() if mi != null and mi.mesh != null else centre
		var near_n := 0
		for p in ok:
			if Vector2(p.x - centre.x, p.z - centre.z).length() <= 1.6:
				near_n += 1
				if _visually_clear(p + Vector3(0, EYE, 0), mcen, blockers):
					seen_n += 1

		report.detail[nm]["visible_from_near"] = "%d/%d" % [seen_n, near_n]
		if near_n > 0 and float(seen_n) / float(near_n) < 0.8:
			problems.append("%s: model visually hidden behind geometry from %d of %d close focusable spots" % [nm, near_n - seen_n, near_n])
		if ok.is_empty():
			problems.append("%s: never focusable from %d reachable spots (focus stolen by %s)" % [nm, spots.size(), stolen.keys()])
			continue
		if frac < 0.3:
			problems.append("%s: focusable from only %d of %d reachable spots" % [nm, ok.size(), spots.size()])
		# prompt text
		_aim(player, ok[ok.size() / 2], centre)
		_focus(player)
		var txt := InteractInfo.text_for(n, tr)
		if txt == "" or txt.begins_with("prompt_") or txt.begins_with("item_"):
			problems.append("%s: no localized prompt (%s)" % [nm, txt])
		# activate
		var note_seen: Array = []
		var search_note_seen: Array = []
		var note_cb := func(x: Node) -> void: note_seen.append(x)
		var snote_cb := func(x: Node) -> void: search_note_seen.append(x)
		if root.has_signal("note_read"):
			root.note_read.connect(note_cb)
			root.search_note.connect(snote_cb)
		var fired: Array = []
		var cb := func(t: Node) -> void: fired.append(t)
		player.interacted.connect(cb)
		var ev: InputEvent = _key_event() if mode == "key" else _click_event()
		if mode == "key":
			player._unhandled_input(ev)
		else:
			get_viewport().push_input(ev)
		player.interacted.disconnect(cb)
		if fired.size() != 1 or fired[0] != n:
			problems.append("%s: %s did not fire interacted for the focused node" % [nm, mode])
			if root.has_signal("note_read"):
				root.note_read.disconnect(note_cb)
				root.search_note.disconnect(snote_cb)
			continue
		await _check_effect(root, n, player, problems, nm, note_seen, search_note_seen)
		if root.has_signal("note_read"):
			root.note_read.disconnect(note_cb)
			root.search_note.disconnect(snote_cb)
	for k in report.detail:
		gut.p("AUDIT-DETAIL %s %s" % [k, report.detail[k]])
	for pr in problems:
		gut.p("AUDIT %s [%s]: %s" % [path.get_file(), mode, pr])
	return report

## Simulates the whole interaction that E / a click started and asserts a concrete outcome.
func _check_effect(root: Node, n: Node3D, player: Player, problems: Array, nm: String, note_seen: Array = [], search_note_seen: Array = []) -> void:
	if n is Searchable:
		if root.search_target != n:
			problems.append("%s: E did not start a search" % nm)
			return
		root.advance_search(0.3)
		if n.is_searched():
			problems.append("%s: search finished far too early" % nm)
		root.advance_search(Village_SEARCH_TIME)
		if root.search_target != null:
			problems.append("%s: search never finished" % nm)
		if not n.is_searched():
			problems.append("%s: not marked searched in ChapterState" % nm)
		match n.outcome():
			&"item":
				if ChapterState.grid.count_of(n.loot_item) < n.loot_count:
					problems.append("%s: loot %s did not reach the backpack" % [nm, n.loot_item])
			&"clue":
				if not ChapterState.registry.has(n.loot_clue):
					problems.append("%s: clue not registered" % nm)
			&"note":
				if search_note_seen.size() != 1:
					problems.append("%s: found note was not shown" % nm)
				elif TranslationServer.translate(n.text_key) == n.text_key:
					problems.append("%s: note text %s is not localized" % [nm, n.text_key])
		if InteractInfo.text_for(n, tr) != "" or InteractInfo.is_active(n):
			problems.append("%s: still offers a prompt after being searched" % nm)
		root.begin_search(n)
		if root.search_target != null:
			problems.append("%s: a searched container can be searched again" % nm)
	elif n is DoorLeaf:
		# the E / click that was just simulated acted on an OPEN door (the audit opens them): it must have closed it,
		# unless the player stood in the doorway (then it refuses so nobody is trapped)
		var door: Door = n.door()
		if door.is_open and not door.zone_occupied():
			problems.append("%s: E on an open door did not close it" % nm)
		if not door.is_open:
			door.press(door.global_position + door.global_transform.basis.z * 3.0)  # from outside: opens at once
			if not door.is_open:
				problems.append("%s: could not be opened again" % nm)
		door.set_open_instant(true)
	elif n is Note:
		if note_seen.size() != 1 or note_seen[0] != n:
			problems.append("%s: reading the note did not open the reader signal" % nm)
		elif TranslationServer.translate(n.text_key()) == n.text_key():
			problems.append("%s: note text not localized" % nm)
	elif n is Pickup:
		if not n.collected or n.visible:
			problems.append("%s: pickup not collected / still visible" % nm)
		if n.item != &"" and ChapterState.grid.count_of(n.item) < 1:
			problems.append("%s: item %s did not reach the backpack" % [nm, n.item])
		if n.clue != &"" and not ChapterState.registry.has(n.clue):
			problems.append("%s: clue %s not registered" % [nm, n.clue])
		if not ChapterState.collected.has(StringName(n.name)):
			problems.append("%s: not recorded in ChapterState.collected" % nm)
		await get_tree().process_frame
		await get_tree().physics_frame
		await get_tree().physics_frame
		var cs := _shape(n)
		if cs != null and not cs.disabled:
			problems.append("%s: collider still enabled after pickup" % nm)
	elif n is PuzzleLever:
		if n.uses != 1 or n.fx_log.is_empty():
			problems.append("%s: no swing / turn / spin effect played" % nm)
		var pz := root.get_node("Puzzles/" + str(n.puzzle_name))
		# the last step of a sequence empties the buffer (attempt), so "in buffer" or "attempt made" both count
		if not (pz._buffer.has(n.step_id) or pz._buffer.is_empty()):
			problems.append("%s: lever step did not reach puzzle %s" % [nm, n.puzzle_name])
	elif n.get_parent() is HidingSpot:
		if not (n.get_parent() as HidingSpot).occupied:
			problems.append("%s: hiding spot did not toggle" % nm)
		(n.get_parent() as HidingSpot).exit(player)

# ---------------------------------------------------------------- audits

func test_village_every_interactable_with_E() -> void:
	var r: Dictionary = await _audit("res://scenes/village.tscn", "key")
	assert_gte(r.count, 11 + 9 + 6 + 4 + 1, "all village interactables were found")
	assert_eq(r.problems, [], "village problems")

func test_village_every_interactable_with_left_click() -> void:
	var r: Dictionary = await _audit("res://scenes/village.tscn", "mouse")
	assert_eq(r.problems, [], "village problems (click)")

func test_crypt_every_interactable_with_E() -> void:
	var r: Dictionary = await _audit("res://scenes/crypt.tscn", "key")
	assert_gte(r.count, 5, "altar, bell, sigil, gate and exit door")
	assert_eq(r.problems, [], "crypt problems")

func test_crypt_every_interactable_with_left_click() -> void:
	var r: Dictionary = await _audit("res://scenes/crypt.tscn", "mouse")
	assert_eq(r.problems, [], "crypt problems (click)")

func test_interact_is_bound_to_E_and_left_click() -> void:
	var has_key := false
	var has_mouse := false
	for e in InputMap.action_get_events(&"interact"):
		if e is InputEventKey and e.physical_keycode == KEY_E:
			has_key = true
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
			has_mouse = true
	assert_true(has_key and has_mouse)

# ---------------------------------------------------------------- state / identity

func test_no_duplicate_ids_across_levels() -> void:
	var names := {}
	for path in ["res://scenes/village.tscn", "res://scenes/crypt.tscn"]:
		var root := _load(path)
		for n in _interactables(root):
			var key := str(n.name)
			if n is Pickup:
				assert_false(names.has(key), "pickup name %s is unique (ChapterState.collected is keyed by it)" % key)
				names[key] = true
		root.queue_free()
		await get_tree().process_frame
	var steps := {}
	var notes := {}
	var v := _load("res://scenes/village.tscn")
	for n in _interactables(v):
		if n is PuzzleLever:
			assert_false(steps.has(n.step_id), "lever step %s unique" % n.step_id)
			steps[n.step_id] = true
		if n is Note:
			assert_false(notes.has(n.note_id), "note id %s unique" % n.note_id)
			notes[n.note_id] = true

func test_collected_state_survives_save_and_only_hides_collected_pickups() -> void:
	var v := _load("res://scenes/village.tscn")
	await get_tree().physics_frame
	var salt: Pickup = v.get_node("Pickups/Salt")
	v._collect(salt)
	assert_true(ChapterState.grid.count_of(&"salt") == 1)
	ChapterState.save_path = "user://audit_save.json"
	ChapterState.save()
	ChapterState.reset()
	assert_true(ChapterState.collected.is_empty(), "new game clears collected")
	assert_true(ChapterState.load_game())
	v.queue_free()
	await get_tree().process_frame
	var v2 := _load("res://scenes/village.tscn")
	await get_tree().physics_frame
	assert_false((v2.get_node("Pickups/Salt") as Pickup).visible, "collected salt stays gone after reload")
	for p in v2.get_node("Pickups").get_children():
		if p.name != &"Salt":
			assert_true(p.visible and not (p as Pickup).collected, "%s still collectable after reload" % p.name)
			assert_false(_shape(p).disabled, "%s collider enabled after reload" % p.name)
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://audit_save.json"))
	ChapterState.save_path = "user://save.json"

func test_new_game_after_collecting_makes_everything_pickable_again() -> void:
	var v := _load("res://scenes/village.tscn")
	for p in v.get_node("Pickups").get_children():
		v._collect(p)
	ChapterState.reset()
	v.queue_free()
	await get_tree().process_frame
	var v2 := _load("res://scenes/village.tscn")
	await get_tree().physics_frame
	for p in v2.get_node("Pickups").get_children():
		assert_true(p.visible and not (p as Pickup).collected, "%s fresh" % p.name)

func test_every_pickup_fits_the_backpack_in_any_order() -> void:
	var v := _load("res://scenes/village.tscn")
	var ps: Array = v.get_node("Pickups").get_children()
	for round_i in 3:
		ChapterState.reset()
		for p in ps:
			p.collected = false
			p.visible = true
		ps.shuffle()
		for p in ps:
			v._collect(p)
			assert_true(p.collected, "%s went into the backpack (round %d)" % [p.name, round_i])
		assert_eq(ChapterState.grid.count_of(&"cloth"), 4)
		assert_eq(ChapterState.grid.count_of(&"wood"), 2)

func test_a_pickup_with_a_full_backpack_stays_in_the_world() -> void:
	var v := _load("res://scenes/village.tscn")
	var grid := ChapterState.grid
	while grid.can_add(&"bandage", 1):
		grid.add(&"bandage", 1)
	var salt: Pickup = v.get_node("Pickups/Salt")
	v._collect(salt)
	assert_false(salt.collected)
	assert_true(salt.visible)

func test_every_pickup_is_big_enough_to_see() -> void:
	var v := _load("res://scenes/village.tscn")
	for p in v.get_node("Pickups").get_children():
		var mi := p.get_node("Model") as MeshInstance3D
		var bb := mi.global_transform * mi.get_aabb()
		assert_gte(maxf(bb.size.x, maxf(bb.size.y, bb.size.z)), 0.6, "%s is at least 0.6 m across (tiny models were invisible on the floor)" % p.name)
		var cs := _shape(p)
		assert_gte((cs.shape as BoxShape3D).size.x * (cs.shape as BoxShape3D).size.z, 0.2, "%s has a collider you can aim at" % p.name)
