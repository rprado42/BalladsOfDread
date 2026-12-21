extends SceneTree
## Regenerates scenes/village.tscn and scenes/crypt.tscn (blockout + baked navmesh).
## Run: godot --headless -s tools/build_village.gd

var vroot: Node3D

func _initialize() -> void:
	await process_frame
	_village()
	_crypt()
	await process_frame
	quit()

func _own(n: Node, r: Node) -> void:
	for c in n.get_children():
		if c.scene_file_path == "":
			c.owner = r
			_own(c, r)
		else:
			c.owner = r

func _box(parent: Node, nm: String, pos: Vector3, size: Vector3, col := Color(0.3, 0.27, 0.24)) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.name = nm
	b.position = pos
	var cs := CollisionShape3D.new()
	cs.name = "CollisionShape3D"
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	var mi := MeshInstance3D.new()
	mi.name = "MeshInstance3D"
	var bm := BoxMesh.new()
	bm.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	bm.material = mat
	mi.mesh = bm
	b.add_child(cs)
	b.add_child(mi)
	parent.add_child(b)
	return b

## Walled room centred at c, door gap in the +z wall.
func _building(parent: Node, nm: String, c: Vector3, w: float, d: float, door: float = 3.0, flip := false) -> void:
	var f := -1.0 if flip else 1.0  # flip puts the door gap in the -z wall
	var h := 3.5
	var t := 0.4
	var col := Color(0.35, 0.3, 0.26)
	_box(parent, nm + "_N", c + Vector3(0, h / 2, -f * d / 2), Vector3(w, h, t), col)
	_box(parent, nm + "_W", c + Vector3(-w / 2, h / 2, 0), Vector3(t, h, d), col)
	_box(parent, nm + "_E", c + Vector3(w / 2, h / 2, 0), Vector3(t, h, d), col)
	var seg := (w - door) / 2.0
	_box(parent, nm + "_SL", c + Vector3(-(door + seg) / 2, h / 2, f * d / 2), Vector3(seg, h, t), col)
	_box(parent, nm + "_SR", c + Vector3((door + seg) / 2, h / 2, f * d / 2), Vector3(seg, h, t), col)
	_box(parent, nm + "_Lintel", c + Vector3(0, h - 0.4, f * d / 2), Vector3(door, 0.8, t), col)

func _pickup(parent: Node, nm: String, pos: Vector3, item: StringName, clue: StringName = &"") -> void:
	var p := StaticBody3D.new()
	p.set_script(load("res://scripts/world/pickup.gd"))
	p.name = nm
	p.position = pos + Vector3(0, 0.25, 0)
	p.set("item", item)
	p.set("clue", clue)
	var cs := CollisionShape3D.new()
	cs.name = "CollisionShape3D"
	var sh := BoxShape3D.new()
	sh.size = Vector3(0.5, 0.5, 0.5)
	cs.shape = sh
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.4, 0.4, 0.4)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.9, 0.8, 0.3) if clue != &"" else Color(0.6, 0.7, 0.9)
	bm.material = mat
	mi.mesh = bm
	p.add_child(cs)
	p.add_child(mi)
	parent.add_child(p)

func _lever(parent: Node, puzzle: StringName, step: StringName, pos: Vector3) -> void:
	var l := StaticBody3D.new()
	l.set_script(load("res://scripts/world/puzzle_lever.gd"))
	l.name = "Lever_" + str(step)
	l.position = pos + Vector3(0, 0.6, 0)
	l.set("puzzle_name", puzzle)
	l.set("step_id", step)
	var cs := CollisionShape3D.new()
	cs.name = "CollisionShape3D"
	var sh := BoxShape3D.new()
	sh.size = Vector3(0.4, 1.2, 0.4)
	cs.shape = sh
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.4, 1.2, 0.4)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.5, 0.2, 0.2)
	bm.material = mat
	mi.mesh = bm
	l.add_child(cs)
	l.add_child(mi)
	parent.add_child(l)

func _hiding(parent: Node, nm: String, pos: Vector3) -> void:
	var h := Node3D.new()
	h.set_script(load("res://scripts/world/hiding_spot.gd"))
	h.name = nm
	h.position = pos
	parent.add_child(h)
	_box(h, "Body", Vector3(0, 0.9, 0), Vector3(1.0, 1.8, 0.8), Color(0.2, 0.15, 0.1))

func _checkpoint(parent: Node, nm: String, pos: Vector3) -> void:
	var a := Area3D.new()
	a.set_script(load("res://scripts/world/checkpoint.gd"))
	a.name = nm
	a.position = pos
	var cs := CollisionShape3D.new()
	cs.name = "CollisionShape3D"
	var sh := BoxShape3D.new()
	sh.size = Vector3(2, 2, 2)
	cs.shape = sh
	a.add_child(cs)
	parent.add_child(a)

## Readable story prop. Collision cube + coloured mesh; text comes from the locale key = nm.
func _note(parent: Node, nm: String, pos: Vector3, col: Color, size := Vector3(0.5, 0.35, 0.4)) -> void:
	var n := StaticBody3D.new()
	n.set_script(load("res://scripts/world/note.gd"))
	n.name = nm
	n.position = pos + Vector3(0, size.y / 2.0, 0)
	n.set("note_id", StringName(nm))
	var cs := CollisionShape3D.new()
	cs.name = "CollisionShape3D"
	var sh := BoxShape3D.new()
	sh.size = size + Vector3(0.2, 0.2, 0.2)
	cs.shape = sh
	var mi := MeshInstance3D.new()
	mi.name = "MeshInstance3D"
	var bm := BoxMesh.new()
	bm.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	bm.material = mat
	mi.mesh = bm
	n.add_child(cs)
	n.add_child(mi)
	parent.add_child(n)

## Flat, non-colliding stain/decal for the blood trail.
func _stain(parent: Node, nm: String, pos: Vector3, sz: Vector2) -> void:
	var mi := MeshInstance3D.new()
	mi.name = nm
	mi.position = pos + Vector3(0, 0.02, 0)
	var bm := BoxMesh.new()
	bm.size = Vector3(sz.x, 0.02, sz.y)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.32, 0.03, 0.03)
	bm.material = mat
	mi.mesh = bm
	parent.add_child(mi)

func _trigger(parent: Node, nm: String, pos: Vector3, size: Vector3, ev: StringName) -> void:
	var a := Area3D.new()
	a.set_script(load("res://scripts/world/event_trigger.gd"))
	a.name = nm
	a.position = pos
	a.set("event", ev)
	var cs := CollisionShape3D.new()
	cs.name = "CollisionShape3D"
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	a.add_child(cs)
	parent.add_child(a)

func _env(r: Node3D, dawn := false) -> void:
	var we := WorldEnvironment.new()
	we.name = "WorldEnvironment"
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.02, 0.02, 0.04)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.12, 0.12, 0.2)
	e.fog_enabled = true
	e.fog_density = 0.05
	e.fog_light_color = Color(0.1, 0.1, 0.14)
	if dawn:  # village at first light: cold grey-rose haze, still dim
		e.background_color = Color(0.16, 0.1, 0.11)
		e.ambient_light_color = Color(0.2, 0.17, 0.2)
		e.fog_density = 0.045
		e.fog_light_color = Color(0.2, 0.15, 0.15)
	we.environment = e
	r.add_child(we)

func _bake(region: NavigationRegion3D) -> void:
	var nm := NavigationMesh.new()
	nm.agent_radius = 0.5
	nm.agent_height = 1.75
	nm.agent_max_climb = 0.25
	nm.cell_size = 0.25
	nm.cell_height = 0.25
	nm.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	var data := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(nm, data, region)
	NavigationServer3D.bake_from_source_geometry_data(nm, data)
	print("navmesh polygons: ", nm.get_polygon_count())
	region.navigation_mesh = nm

func _village() -> void:
	vroot = Node3D.new()
	vroot.name = "Village"
	get_root().add_child(vroot)
	_env(vroot, true)
	var region := NavigationRegion3D.new()
	region.name = "NavigationRegion3D"
	vroot.add_child(region)
	var geo := Node3D.new()
	geo.name = "Geometry"
	region.add_child(geo)
	_box(geo, "Ground", Vector3(0, -0.5, 0), Vector3(70, 1, 70), Color(0.15, 0.17, 0.12))
	_building(geo, "Cellar", Vector3(-20, 0, 0), 10, 10)
	_building(geo, "Church", Vector3(0, 0, -16), 14, 10)
	_building(geo, "Mill", Vector3(20, 0, 0), 10, 10)
	# perimeter wall with crypt gate gap in the north
	for s in [["N_L", Vector3(-19, 1.5, -33), Vector3(32, 3, 0.6)], ["N_R", Vector3(19, 1.5, -33), Vector3(32, 3, 0.6)],
			["S", Vector3(0, 1.5, 33), Vector3(70, 3, 0.6)], ["W", Vector3(-34.7, 1.5, 0), Vector3(0.6, 3, 66)], ["E", Vector3(34.7, 1.5, 0), Vector3(0.6, 3, 66)]]:
		_box(geo, "Wall_" + s[0], s[1], s[2], Color(0.25, 0.25, 0.25))
	# a few houses/obstacles in the open
	_box(geo, "Hut1", Vector3(-8, 1.2, 14), Vector3(5, 2.4, 4))
	_box(geo, "Hut2", Vector3(9, 1.2, 12), Vector3(4, 2.4, 5))
	_box(geo, "Well", Vector3(0, 0.6, 4), Vector3(2, 1.2, 2), Color(0.4, 0.4, 0.4))
	# the player's cottage (door faces north), spawn inside
	_building(geo, "Cottage", Vector3(0, 0, 29.5), 8, 6, 2.0, true)
	_bake(region)
	# spawn
	var spawn := Marker3D.new()
	spawn.name = "PlayerSpawn"
	spawn.position = Vector3(0, 0.1, 30.2)
	vroot.add_child(spawn)
	var player: Node = load("res://scenes/player.tscn").instantiate()
	player.name = "Player"
	player.position = spawn.position
	vroot.add_child(player)
	# pickups: every recipe craftable at once (silver 1, salt 1, iron 1, oil 1, wood 2, cloth 2)
	var pk := Node3D.new()
	pk.name = "Pickups"
	vroot.add_child(pk)
	_pickup(pk, "ClueSilverMark", Vector3(-8, 0, 20), &"", &"silver_pistol_mark")
	_pickup(pk, "Salt", Vector3(-23, 0, -2), &"salt")
	_pickup(pk, "Cloth1", Vector3(-17, 0, -3), &"cloth")
	_pickup(pk, "Cloth2", Vector3(-17, 0, 3), &"cloth")
	_pickup(pk, "Silver", Vector3(-4, 0, -19), &"silver")
	_pickup(pk, "Oil", Vector3(4, 0, -19), &"oil")
	_pickup(pk, "Iron", Vector3(23, 0, -2), &"iron")
	_pickup(pk, "Wood1", Vector3(23, 0, 3), &"wood")
	_pickup(pk, "Wood2", Vector3(5, 0, 22), &"wood")
	# puzzles
	var pz := Node3D.new()
	pz.name = "Puzzles"
	vroot.add_child(pz)
	for e in [["CellarKey", "res://scripts/world/puzzle_cellar_key.gd"], ["ChurchBell", "res://scripts/world/puzzle_church_bell.gd"], ["MillGears", "res://scripts/world/puzzle_mill_gears.gd"]]:
		var n := Node.new()
		n.set_script(load(e[1]))
		n.name = e[0]
		pz.add_child(n)
	var lv := Node3D.new()
	lv.name = "Levers"
	vroot.add_child(lv)
	var cellar := PuzzleCellarKey.new()
	var church := PuzzleChurchBell.new()
	var mill := PuzzleMillGears.new()
	var order := [&"a", &"b", &"c"]
	var spots := {
		&"CellarKey": [cellar, Vector3(-24, 0, -3.5)],
		&"ChurchBell": [church, Vector3(-3, 0, -20)],
		&"MillGears": [mill, Vector3(16, 0, -3.5)],
	}
	for k in spots:
		var steps: Array = spots[k][0].solution.duplicate()
		steps.sort()  # physical order differs from solution order
		for i in steps.size():
			_lever(lv, k, steps[i], spots[k][1] + Vector3(i * 2.0, 0, 0))
	# hiding spots
	var hs := Node3D.new()
	hs.name = "HidingSpots"
	vroot.add_child(hs)
	_hiding(hs, "HideCellar", Vector3(-24, 0, 3.5))
	_hiding(hs, "HideChurch", Vector3(5, 0, -20))
	_hiding(hs, "HideMill", Vector3(24, 0, 4))
	_hiding(hs, "HideYard", Vector3(-12, 0, 18))
	# checkpoints
	var cps := Node3D.new()
	cps.name = "Checkpoints"
	vroot.add_child(cps)
	_checkpoint(cps, "CP_Start", Vector3(0, 1, 30))
	_checkpoint(cps, "CP_Crossroads", Vector3(0, 1, 0))
	_checkpoint(cps, "CP_Crypt", Vector3(0, 1, -28))
	# opening signs: broken door, blood trail from the cottage to the silver-marked stones
	var sg := Node3D.new()
	sg.name = "Signs"
	vroot.add_child(sg)
	var door_leaf := _box(sg, "BrokenDoor", Vector3(-1.6, 0.35, 25.2), Vector3(1.6, 0.12, 0.9), Color(0.25, 0.15, 0.08))
	door_leaf.rotation_degrees = Vector3(0, 28, 6)
	var trail_pts := [Vector3(0, 0, 26.4), Vector3(-0.4, 0, 25), Vector3(-1.2, 0, 23.6), Vector3(-2.4, 0, 22.4), Vector3(-3.8, 0, 21.6),
			Vector3(-5.2, 0, 20.8), Vector3(-6.6, 0, 20.2), Vector3(-7.6, 0, 20.1)]
	for i in trail_pts.size():
		_stain(sg, "Stain%d" % i, trail_pts[i], Vector2(0.9 - i * 0.05, 0.6))
	_trigger(sg, "TrailTrigger", Vector3(-1.2, 1.0, 23.6), Vector3(4, 2, 3), &"trail")
	# environmental storytelling (text = locale key = node name)
	var nt := Node3D.new()
	nt.name = "Notes"
	vroot.add_child(nt)
	_note(nt, "note_door", Vector3(-8, 0, 11.2), Color(0.55, 0.45, 0.3), Vector3(0.7, 0.5, 0.5))
	_note(nt, "note_cloth", Vector3(0, 0, 2.7), Color(0.2, 0.3, 0.6), Vector3(0.6, 0.12, 0.5))
	_note(nt, "note_toy", Vector3(9, 0, 8.6), Color(0.5, 0.33, 0.15), Vector3(0.35, 0.3, 0.2))
	_note(nt, "note_scratch", Vector3(-23.8, 0, 0.8), Color(0.45, 0.4, 0.35), Vector3(0.5, 0.9, 0.12))
	_note(nt, "note_ledger", Vector3(-6, 0, -14), Color(0.8, 0.75, 0.6), Vector3(0.5, 0.15, 0.4))
	_note(nt, "note_tally", Vector3(24.2, 0, 0.8), Color(0.7, 0.7, 0.68), Vector3(0.5, 0.9, 0.12))
	# soft guidance: lantern shows at the current objective's anchor after the player idles
	var gd := Node3D.new()
	gd.name = "Guidance"
	gd.set_script(load("res://scripts/world/guidance.gd"))
	vroot.add_child(gd)
	var anc := Node3D.new()
	anc.name = "Anchors"
	gd.add_child(anc)
	for a in [[&"woke", Vector3(0, 0, 29)], [&"trail", Vector3(-1.2, 0, 23.6)], [&"silver_pistol_mark", Vector3(-8, 0, 20)],
			[&"salt_circle_door", Vector3(-22, 0, -3)], [&"crafted", Vector3(0, 0, -15)], [&"crypt", Vector3(0, 0, -30)]]:
		var m := Marker3D.new()
		m.name = str(a[0])
		m.position = a[1]
		anc.add_child(m)
	# crypt door (north gate)
	var door := _box(vroot, "CryptDoor", Vector3(0, 1.4, -33), Vector3(4, 2.8, 0.6), Color(0.15, 0.1, 0.1))
	door.add_to_group("crypt_door", true)
	# minions
	var mscene: PackedScene = load("res://scenes/minion.tscn")
	var routes := [
		[Vector3(-10, 0, 8), Vector3(10, 0, 8), Vector3(10, 0, -6), Vector3(-10, 0, -6)],
		[Vector3(-20, 0, 6), Vector3(-20, 0, -4), Vector3(-26, 0, 0)],
		[Vector3(-8, 0, -22), Vector3(8, 0, -22), Vector3(8, 0, -12), Vector3(-8, 0, -12)],
	]
	var ms := Node3D.new()
	ms.name = "Minions"
	vroot.add_child(ms)
	for i in routes.size():
		var m: Node3D = mscene.instantiate()
		m.name = "Minion%d" % (i + 1)
		m.position = routes[i][0]
		var pts: Array[Vector3] = []
		pts.assign(routes[i])
		m.set("patrol_points", pts)
		ms.add_child(m)
	_own(vroot, vroot)
	vroot.set_script(load("res://scripts/world/village.gd"))
	_save(vroot, "res://scenes/village.tscn")

func _crypt() -> void:
	var r := Node3D.new()
	r.name = "Crypt"
	get_root().add_child(r)
	_env(r)
	var region := NavigationRegion3D.new()
	region.name = "NavigationRegion3D"
	r.add_child(region)
	var geo := Node3D.new()
	geo.name = "Geometry"
	region.add_child(geo)
	_box(geo, "Floor", Vector3(0, -0.5, 0), Vector3(16, 1, 24))
	_box(geo, "WallN", Vector3(0, 2, -12), Vector3(16, 4, 0.5))
	_box(geo, "WallW", Vector3(-8, 2, 0), Vector3(0.5, 4, 24))
	_box(geo, "WallE", Vector3(8, 2, 0), Vector3(0.5, 4, 24))
	_box(geo, "WallS", Vector3(0, 2, 12), Vector3(16, 4, 0.5))
	_bake(region)
	var spawn := Marker3D.new()
	spawn.name = "PlayerSpawn"
	spawn.position = Vector3(0, 0.1, 9)
	r.add_child(spawn)
	var player: Node = load("res://scenes/player.tscn").instantiate()
	player.name = "Player"
	player.position = spawn.position
	r.add_child(player)
	# interactables: altar (begin), bell (lure), sigil (activate), gate (close), exit door
	for e in [["Altar", Vector3(0, 0.5, 6), "begin"], ["LureBell", Vector3(-5, 0.5, 0), "lure"], ["Sigil", Vector3(5, 0.5, 0), "activate"],
			["Gate", Vector3(0, 0.5, -9), "close"], ["ExitDoor", Vector3(0, 1.4, 11.6), "exit"]]:
		var b := _box(r, e[0], e[1], Vector3(1.2, 1.0, 1.2), Color(0.4, 0.3, 0.3))
		b.set_meta("crypt_action", e[2])
	_own(r, r)
	r.set_script(load("res://scripts/world/crypt.gd"))
	_save(r, "res://scenes/crypt.tscn")

func _save(n: Node, path: String) -> void:
	var ps := PackedScene.new()
	print(path, " pack: ", ps.pack(n))
	print(path, " save: ", ResourceSaver.save(ps, path))
