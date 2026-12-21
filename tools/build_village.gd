extends SceneTree
## Regenerates scenes/village.tscn, scenes/crypt.tscn and scenes/menu_backdrop.tscn
## (collision blockout + Quaternius MegaKit visuals + baked navmesh).
## Run: godot --headless -s tools/build_village.gd

var vroot: Node3D

func _initialize() -> void:
	await process_frame
	_village()
	_crypt()
	_menu_backdrop()
	await process_frame
	quit()

func _own(n: Node, r: Node) -> void:
	for c in n.get_children():
		c.owner = r
		# instanced kit models and runtime-built nodes (torches, particles) keep their own children
		if c.scene_file_path == "" and not c.is_in_group("runtime_built"):
			_own(c, r)

## Collision box. `tex` = procedural texture name -> textured mesh; `visible_mesh=false` -> collider only.
func _box(parent: Node, nm: String, pos: Vector3, size: Vector3, col := Color(0.3, 0.27, 0.24), tex := "", uv := 0.25, visible_mesh := true) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.name = nm
	b.position = pos
	var cs := CollisionShape3D.new()
	cs.name = "CollisionShape3D"
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	b.add_child(cs)
	if visible_mesh:
		var mi := MeshInstance3D.new()
		mi.name = "MeshInstance3D"
		var bm := BoxMesh.new()
		bm.size = size
		if tex != "":
			bm.material = KitBuilder.tex_mat(tex, uv, col)
		else:
			var mat := StandardMaterial3D.new()
			mat.albedo_color = col
			bm.material = mat
		mi.mesh = bm
		b.add_child(mi)
	parent.add_child(b)
	return b

## Walled room centred at c, door gap in the +z wall.
## Collision shell only; KitBuilder.house() draws the visible walls on top.
func _building(parent: Node, nm: String, c: Vector3, w: float, d: float, door: float = 1.6, flip := false) -> void:
	var f := -1.0 if flip else 1.0  # flip puts the door gap in the -z wall
	var h := 3.1
	var t := 0.4
	var col := Color(0.35, 0.3, 0.26)
	_box(parent, nm + "_N", c + Vector3(0, h / 2, -f * d / 2), Vector3(w, h, t), col, "", 0.25, false)
	_box(parent, nm + "_W", c + Vector3(-w / 2, h / 2, 0), Vector3(t, h, d), col, "", 0.25, false)
	_box(parent, nm + "_E", c + Vector3(w / 2, h / 2, 0), Vector3(t, h, d), col, "", 0.25, false)
	var seg := (w - door) / 2.0
	_box(parent, nm + "_SL", c + Vector3(-(door + seg) / 2, h / 2, f * d / 2), Vector3(seg, h, t), col, "", 0.25, false)
	_box(parent, nm + "_SR", c + Vector3((door + seg) / 2, h / 2, f * d / 2), Vector3(seg, h, t), col, "", 0.25, false)
	_box(parent, nm + "_Lintel", c + Vector3(0, h - 0.4, f * d / 2), Vector3(door, 0.8, t), col, "", 0.25, false)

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
	mat.emission_enabled = true
	mat.emission = mat.albedo_color
	mat.emission_energy_multiplier = 0.6
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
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
	bm.material = KitBuilder.tex_mat("wood", 0.8, Color(0.85, 0.45, 0.4))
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
	_box(h, "Body", Vector3(0, 0.9, 0), Vector3(1.0, 1.8, 0.8), Color(0.55, 0.45, 0.4), "wood", 0.6)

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
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = 0.25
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
	bm.material = KitBuilder.tex_mat("blood", 1.0, Color(0.9, 0.7, 0.7))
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

## kind: "dawn" (village), "crypt", "night" (title backdrop)
func _env(r: Node3D, kind := "crypt") -> void:
	var we := WorldEnvironment.new()
	we.name = "WorldEnvironment"
	var e := Environment.new()
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.fog_enabled = true
	e.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	if kind == "crypt":
		e.background_mode = Environment.BG_COLOR
		e.background_color = Color(0.01, 0.01, 0.015)
		e.ambient_light_color = Color(0.14, 0.15, 0.2)
		e.ambient_light_energy = 0.8
		e.fog_density = 0.04
		e.fog_light_color = Color(0.04, 0.05, 0.06)
	else:
		var sky := Sky.new()
		var sm := ProceduralSkyMaterial.new()
		if kind == "dawn":  # first light: cold violet zenith, rose-orange horizon
			sm.sky_top_color = Color(0.07, 0.08, 0.2)
			sm.sky_horizon_color = Color(0.62, 0.34, 0.32)
			sm.ground_horizon_color = Color(0.35, 0.22, 0.24)
			sm.ground_bottom_color = Color(0.06, 0.05, 0.06)
			e.ambient_light_color = Color(0.2, 0.19, 0.27)
			e.ambient_light_energy = 0.6
			e.fog_density = 0.03
			e.fog_light_color = Color(0.32, 0.22, 0.24)
		else:  # night
			sm.sky_top_color = Color(0.015, 0.02, 0.06)
			sm.sky_horizon_color = Color(0.09, 0.1, 0.2)
			sm.ground_horizon_color = Color(0.06, 0.06, 0.1)
			sm.ground_bottom_color = Color(0.01, 0.01, 0.02)
			e.ambient_light_color = Color(0.08, 0.09, 0.16)
			e.ambient_light_energy = 0.8
			e.fog_density = 0.035
			e.fog_light_color = Color(0.07, 0.08, 0.15)
		sm.sky_curve = 0.2
		sm.sun_angle_max = 0.0
		sky.sky_material = sm
		e.background_mode = Environment.BG_SKY
		e.sky = sky
		e.fog_sky_affect = 0.8
	we.environment = e
	r.add_child(we)
	if kind != "crypt":
		var moon := DirectionalLight3D.new()
		moon.name = "Moonlight"
		moon.rotation_degrees = Vector3(-42, 35, 0) if kind == "dawn" else Vector3(-30, -50, 0)
		moon.light_color = Color(0.58, 0.64, 0.95)
		moon.light_energy = 0.55 if kind == "dawn" else 0.45
		moon.shadow_enabled = true
		moon.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
		moon.directional_shadow_max_distance = 70.0
		moon.shadow_blur = 1.5
		moon.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
		r.add_child(moon)

func _torch(parent: Node, nm: String, pos: Vector3, energy := 1.8) -> Torch:
	var t := Torch.new()
	t.name = nm
	t.position = pos
	t.light_energy = energy
	parent.add_child(t)
	return t

func _dust(parent: Node, pos: Vector3, ext: Vector3, amount := 60) -> void:
	var d := DustMotes.new()
	d.name = "Dust"
	d.position = pos
	d.extents = ext
	d.speck_amount = amount
	parent.add_child(d)

func _bake(region: NavigationRegion3D) -> void:
	var nm := NavigationMesh.new()
	nm.agent_radius = 0.5  # door gaps are 1.6 m, player capsule radius is 0.35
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

func _roads(r: Node3D) -> void:
	var rd := Node3D.new()
	rd.name = "Roads"
	r.add_child(rd)
	KitBuilder.slab(rd, "RoadNS", Vector3(0, 0.03, -3.5), Vector2(3.2, 59), "road", 0.3, Color(0.85, 0.82, 0.8))
	KitBuilder.slab(rd, "RoadEW", Vector3(0, 0.03, 7), Vector2(40, 2.6), "road", 0.3, Color(0.85, 0.82, 0.8))
	KitBuilder.slab(rd, "LinkCellar", Vector3(-20, 0.03, 6.2), Vector2(2.2, 4), "road", 0.3, Color(0.85, 0.82, 0.8))
	KitBuilder.slab(rd, "LinkMill", Vector3(20, 0.03, 6.2), Vector2(2.2, 4), "road", 0.3, Color(0.85, 0.82, 0.8))
	KitBuilder.slab(rd, "Crossroads", Vector3(0, 0.035, 0), Vector2(6, 6), "cobble", 0.4, Color(0.75, 0.73, 0.7))

## Static dressing with simple collision, kept away from pickups, levers and patrol lines.
func _prop_body(parent: Node, nm: String, pos: Vector3, size: Vector3, rot := 0.0) -> StaticBody3D:
	var b := _box(parent, nm, pos + Vector3(0, size.y / 2.0, 0), size, Color.WHITE, "", 0.25, false)
	b.rotation_degrees.y = rot
	return b

func _props(geo: Node3D, r: Node3D) -> void:
	var pr := Node3D.new()
	pr.name = "Props"
	geo.add_child(pr)
	# crate stacks
	for c in [["Crates1", Vector3(-14.5, 0, 8.5), 12.0], ["Crates2", Vector3(15, 0, 8.7), -20.0], ["Crates3", Vector3(-30, 0, -12), 0.0],
			["Crates4", Vector3(30, 0, -14), 35.0], ["Crates5", Vector3(-30, 0, 22), 10.0], ["Crates6", Vector3(27, 0, 24), -15.0]]:
		var b := _prop_body(pr, c[0], c[1], Vector3(1.1, 1.06, 1.1), c[2])
		KitBuilder.kit(b, "Prop_Crate", Vector3(0, -0.53, 0))
		var up := KitBuilder.kit(b, "Prop_Crate", Vector3(0.9, -0.53, 0.25), 25.0, Vector3(0.8, 0.8, 0.8))
		up.name = "CrateSmall"
	# a wagon left in the road, and a second one abandoned in the yard
	for wg in [["Wagon1", Vector3(15, 0, 19), 20.0], ["Wagon2", Vector3(-24, 0, 14), -60.0]]:
		var w := _prop_body(pr, wg[0], wg[1] + Vector3(0, 0, 0), Vector3(1.9, 1.3, 3.8), wg[2])
		KitBuilder.kit(w, "Prop_Wagon", Vector3(0, -0.65, 1.1))
	# barrels
	for bp in [Vector3(-5.4, 0, 24.5), Vector3(-5.9, 0, 25.5), Vector3(5.4, 0, 24.2), Vector3(24.5, 0, 7.5), Vector3(-24.6, 0, 7.4), Vector3(3.0, 0, -9.6), Vector3(-3.0, 0, -9.8)]:
		var b := _prop_body(pr, "Barrel_%d_%d" % [bp.x, bp.z], bp, Vector3(0.75, 0.9, 0.75))
		KitBuilder.barrel(b, "Visual", Vector3(0, -0.45, 0))
	# yard fences west/east of the cottage and along the inner road
	var fz := [22.0, 24.0, 26.0, 28.0]
	for z in fz:
		for x in [-6.5, 6.5]:
			var f := _prop_body(pr, "Fence_%d_%d" % [x, z], Vector3(x, 0, z), Vector3(0.15, 0.8, 2.0))
			KitBuilder.kit(f, "Prop_WoodenFence_Single", Vector3(0, -0.4, 0), 90.0)
	for x in [-12.0, -10.0, 10.0, 12.0]:
		var f := _prop_body(pr, "RoadFence_%d" % x, Vector3(x, 0, 9.4), Vector3(2.0, 0.8, 0.15))
		KitBuilder.kit(f, "Prop_WoodenFence_Single", Vector3(0, -0.4, 0), 0.0)
	# rubble along the perimeter (decor only)
	var rb := Node3D.new()
	rb.name = "Rubble"
	r.add_child(rb)
	var i := 0
	for p in [Vector3(-28, 0, 31.8), Vector3(-12, 0, 31.9), Vector3(14, 0, 31.7), Vector3(30, 0, 31.8), Vector3(-33.7, 0, -20), Vector3(33.6, 0, 10), Vector3(-33.6, 0, 8), Vector3(-24, 0, -31.8), Vector3(24, 0, -31.9)]:
		KitBuilder.kit(rb, "Prop_Brick%d" % (1 + i % 4), p, i * 47.0).name = "Rubble%d" % i
		i += 1

func _village() -> void:
	vroot = Node3D.new()
	vroot.name = "Village"
	get_root().add_child(vroot)
	_env(vroot, "dawn")
	var region := NavigationRegion3D.new()
	region.name = "NavigationRegion3D"
	vroot.add_child(region)
	var geo := Node3D.new()
	geo.name = "Geometry"
	region.add_child(geo)
	# ground: one collider, visual split in 10 m tiles (compat renderer caps lights per mesh)
	_box(geo, "Ground", Vector3(0, -0.5, 0), Vector3(70, 1, 70), Color.WHITE, "", 0.25, false)
	var gv := Node3D.new()
	gv.name = "GroundVisual"
	geo.add_child(gv)
	for gx in 7:
		for gz in 7:
			KitBuilder.mesh_box(gv, "G%d_%d" % [gx, gz], Vector3(-30 + gx * 10, -0.5, -30 + gz * 10), Vector3(10, 1, 10), "dirt", 0.3, Color(0.8, 0.8, 0.75))
	KitBuilder.mesh_box(gv, "FarGround", Vector3(0, -0.55, 0), Vector3(400, 1, 400), "dirt", 0.12, Color(0.45, 0.45, 0.45))
	_roads(vroot)
	_building(geo, "Cellar", Vector3(-20, 0, 0), 10, 10)
	_building(geo, "Church", Vector3(0, 0, -16), 14, 10)
	_building(geo, "Mill", Vector3(20, 0, 0), 10, 10)
	KitBuilder.house(vroot, "Cellar", Vector3(-20, 0, 0), 10, 10, 1, true, "Roof_RoundTiles_8x8", Vector2(9.96, 10.33), true, true, true)
	KitBuilder.house(vroot, "Church", Vector3(0, 0, -16), 14, 10, 1, true, "Roof_RoundTiles_8x14", Vector2(9.96, 15.71), true, true, false)
	KitBuilder.house(vroot, "Mill", Vector3(20, 0, 0), 10, 10, 1, false, "Roof_RoundTiles_8x8", Vector2(9.96, 10.33), true, true, true)
	# perimeter wall with crypt gate gap in the north (stone texture, rubble at the foot)
	for s in [["N_L", Vector3(-19, 1.5, -33), Vector3(32, 3, 0.6)], ["N_R", Vector3(19, 1.5, -33), Vector3(32, 3, 0.6)],
			["S", Vector3(0, 1.5, 33), Vector3(70, 3, 0.6)], ["W", Vector3(-34.7, 1.5, 0), Vector3(0.6, 3, 66)], ["E", Vector3(34.7, 1.5, 0), Vector3(0.6, 3, 66)]]:
		_box(geo, "Wall_" + s[0], s[1], s[2], Color(0.7, 0.7, 0.68), "cobble", 0.3)
	# a few houses/obstacles in the open (solid boxes dressed as huts)
	_box(geo, "Hut1", Vector3(-8, 1.55, 14), Vector3(6, 3.1, 4), Color.WHITE, "", 0.25, false)
	_box(geo, "Hut2", Vector3(9, 1.55, 12.5), Vector3(4, 3.1, 6), Color.WHITE, "", 0.25, false)
	KitBuilder.house(vroot, "Hut1", Vector3(-8, 0, 14), 6, 4, -1, false, "Roof_RoundTiles_4x6", Vector2(5.52, 7.58), true, true, true)
	KitBuilder.house(vroot, "Hut2", Vector3(9, 0, 12.5), 4, 6, -1, false, "Roof_RoundTiles_4x6", Vector2(5.52, 7.58), false, true, false)
	_box(geo, "Well", Vector3(0, 0.6, 4), Vector3(2, 1.2, 2), Color.WHITE, "", 0.25, false)
	KitBuilder.well(vroot, "WellVisual", Vector3(0, 0, 4))
	# the player's cottage (door faces north, leaf torn off), spawn inside
	_building(geo, "Cottage", Vector3(0, 0, 29.5), 10, 6, 1.6, true)
	KitBuilder.house(vroot, "Cottage", Vector3(0, 0, 29.5), 10, 6, -1, false, "Roof_RoundTiles_6x10", Vector2(8.24, 11.85), true, true, true, false)
	_props(geo, vroot)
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
	var door_leaf := _box(sg, "BrokenDoor", Vector3(-1.6, 0.35, 25.2), Vector3(1.6, 0.12, 0.9), Color.WHITE, "", 0.25, false)
	door_leaf.rotation_degrees = Vector3(0, 28, 6)
	# the kit door leaf, torn off its hinges and lying on its face
	var dm := KitBuilder.kit(door_leaf, "Door_1_Round", Vector3(-0.55, 0.0, 0.0), 0.0)
	dm.rotation_degrees = Vector3(90, 0, 90)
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
	# gate fills the whole 6 m gap (it was 4 m: players could slip around it)
	var door := _box(vroot, "CryptDoor", Vector3(0, 1.4, -33), Vector3(6, 2.8, 0.6), Color(0.5, 0.42, 0.38), "wood", 0.5)
	door.add_to_group("crypt_door", true)
	KitBuilder.kit(door, "Wall_Arch", Vector3(0, -1.4, 0.34), 0.0, Vector3(3.0, 1.0, 1.0))
	_torch(vroot, "TorchCrypt_L", Vector3(-3.6, 0, -31.7), 2.2)
	_torch(vroot, "TorchCrypt_R", Vector3(3.6, 0, -31.7), 2.2)
	# door torches (warm pools of light guiding the eye) + lantern at the crossroads
	_torch(vroot, "TorchCellar_L", Vector3(-22, 0, 5.8))
	_torch(vroot, "TorchCellar_R", Vector3(-18, 0, 5.8))
	_torch(vroot, "TorchChurch_L", Vector3(-2.2, 0, -10.2))
	_torch(vroot, "TorchChurch_R", Vector3(2.2, 0, -10.2))
	_torch(vroot, "TorchMill_L", Vector3(18, 0, 5.8))
	_torch(vroot, "TorchMill_R", Vector3(22, 0, 5.8))
	_torch(vroot, "TorchCottage", Vector3(2.4, 0, 25.6), 1.4)
	# interior candles/torches so the rooms are readable
	_torch(vroot, "TorchInCottage", Vector3(-3.6, 0, 31.4), 1.3)
	_torch(vroot, "TorchInCellar", Vector3(-16.2, 0, 3.6), 1.3)
	_torch(vroot, "TorchInChurch", Vector3(-6.2, 0, -13.0), 1.5)
	_torch(vroot, "TorchInMill", Vector3(24.0, 0, -4.0), 1.3)
	_torch(vroot, "TorchCrossroads", Vector3(2.6, 0, 0.5), 1.4)
	_dust(vroot, Vector3(0, 2.0, 0), Vector3(30, 2.0, 30), 120)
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
	_env(r, "crypt")
	var region := NavigationRegion3D.new()
	region.name = "NavigationRegion3D"
	r.add_child(region)
	var geo := Node3D.new()
	geo.name = "Geometry"
	region.add_child(geo)
	var st := Color(0.8, 0.82, 0.85)
	_box(geo, "Floor", Vector3(0, -0.5, 0), Vector3(16, 1, 24), Color(0.7, 0.72, 0.75), "crypt_stone", 0.5)
	_box(geo, "WallN", Vector3(0, 2, -12), Vector3(16, 4, 0.5), st, "crypt_stone", 0.4)
	_box(geo, "WallW", Vector3(-8, 2, 0), Vector3(0.5, 4, 24), st, "crypt_stone", 0.4)
	_box(geo, "WallE", Vector3(8, 2, 0), Vector3(0.5, 4, 24), st, "crypt_stone", 0.4)
	_box(geo, "WallS", Vector3(0, 2, 12), Vector3(16, 4, 0.5), st, "crypt_stone", 0.4)
	KitBuilder.mesh_box(r, "Ceiling", Vector3(0, 4.15, 0), Vector3(16.5, 0.3, 24.5), "crypt_stone", 0.4, Color(0.6, 0.62, 0.65))
	# pillars + arches along the side walls
	for z in [-8.0, -2.0, 4.0, 9.0]:
		for sx in [-1, 1]:
			KitBuilder.mesh_box(r, "Pillar_%d_%d" % [sx, z], Vector3(sx * 7.6, 2.0, z), Vector3(0.7, 4.0, 0.7), "crypt_stone", 0.5, Color(0.7, 0.72, 0.75))
	for z in [-10.5, 10.5]:
		KitBuilder.kit(r, "Wall_Arch", Vector3(0, 0, z), 0.0 if z < 0 else 180.0, Vector3(3.5, 1.2, 1.0))
	var i := 0
	for p in [Vector3(-6.4, 0, -10.8), Vector3(6.6, 0, -10.6), Vector3(-6.8, 0, 8.4), Vector3(6.5, 0, 10.5), Vector3(-2.6, 0, -5.5)]:
		KitBuilder.kit(r, "Prop_Brick%d" % (1 + i % 4), p, i * 61.0).name = "Rubble%d" % i
		i += 1
	# torches (the crypt is nearly black without them) and drifting dust
	for tp in [Vector3(-7.0, 0, -9.0), Vector3(7.0, 0, -9.0), Vector3(-7.0, 0, 0.0), Vector3(7.0, 0, 0.0), Vector3(-7.0, 0, 8.0), Vector3(7.0, 0, 8.0), Vector3(-1.6, 0, 10.8), Vector3(1.6, 0, 10.8)]:
		_torch(r, "Torch_%d_%d" % [tp.x, tp.z], tp, 2.6)
	_dust(r, Vector3(0, 2.0, 0), Vector3(7, 1.8, 11), 90)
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
		var tx := "wood" if e[0] == "Gate" or e[0] == "ExitDoor" else "crypt_stone"
		var b := _box(r, e[0], e[1], Vector3(1.2, 1.0, 1.2), Color(0.95, 0.8, 0.8), tx, 0.8)
		b.set_meta("crypt_action", e[2])
	_own(r, r)
	r.set_script(load("res://scripts/world/crypt.gd"))
	_save(r, "res://scenes/crypt.tscn")

## Title-screen backdrop: fogged night village seen from the road, slow camera drift.
func _menu_backdrop() -> void:
	var r := Node3D.new()
	r.name = "MenuBackdrop"
	get_root().add_child(r)
	_env(r, "night")
	var cam := Camera3D.new()
	cam.name = "Camera3D"
	cam.position = Vector3(-2.5, 3.0, 22)
	cam.fov = 62.0
	r.add_child(cam)
	var gv := Node3D.new()
	gv.name = "Ground"
	r.add_child(gv)
	for gx in 8:
		for gz in 10:
			KitBuilder.mesh_box(gv, "G%d_%d" % [gx, gz], Vector3(-40 + gx * 10, -0.5, 30 - gz * 10), Vector3(10, 1, 10), "dirt", 0.3, Color(0.7, 0.7, 0.75))
	KitBuilder.mesh_box(gv, "FarGround", Vector3(0, -0.55, -20), Vector3(400, 1, 400), "dirt", 0.12, Color(0.4, 0.4, 0.45))
	KitBuilder.slab(r, "Road", Vector3(0, 0.03, -10), Vector2(3.4, 70), "road", 0.3, Color(0.7, 0.7, 0.75))
	KitBuilder.house(r, "Church", Vector3(0, 0, -26), 14, 10, 1, true, "Roof_RoundTiles_8x14", Vector2(9.96, 15.71), true, true, false)
	# bell tower: two stacked storeys of brick + conical roof
	KitBuilder.house(r, "TowerLow", Vector3(-9.6, 0, -24), 4, 4, 1, true, "", Vector2.ZERO, true, false)
	KitBuilder.house(r, "TowerHigh", Vector3(-9.6, 3.1, -24), 4, 4, 0, true, "Roof_Tower_RoundTiles", Vector2(5.66, 5.42), true, false, false, true, false)
	KitBuilder.house(r, "HutA", Vector3(-11, 0, 4), 6, 4, 1, false, "Roof_RoundTiles_4x6", Vector2(5.52, 7.58), true, true, true)
	KitBuilder.house(r, "HutB", Vector3(10, 0, 0), 4, 6, 1, true, "Roof_RoundTiles_4x6", Vector2(5.52, 7.58), false, true, false)
	KitBuilder.house(r, "Mill", Vector3(-18, 0, -10), 10, 10, 1, false, "Roof_RoundTiles_8x8", Vector2(9.96, 10.33), true, true, true)
	KitBuilder.house(r, "HutC", Vector3(19, 0, -14), 6, 4, 1, false, "Roof_RoundTiles_4x6", Vector2(5.52, 7.58), true, true, true)
	KitBuilder.well(r, "Well", Vector3(2.5, 0, 6))
	KitBuilder.kit(r, "Prop_Wagon", Vector3(5.5, 0, 12), 25.0)
	KitBuilder.kit(r, "Prop_Crate", Vector3(-6, 0, 11), 10.0)
	for x in [-6.0, -4.0, 4.0, 6.0]:
		KitBuilder.kit(r, "Prop_WoodenFence_Single", Vector3(x, 0, 14), 0.0)
	_torch(r, "TorchLeft", Vector3(-1.9, 0, -19.6), 2.4)
	_torch(r, "TorchRight", Vector3(1.9, 0, -19.6), 2.4)
	_torch(r, "TorchHut", Vector3(-9.0, 0, 6.4), 1.8)
	_dust(r, Vector3(0, 2.5, 0), Vector3(14, 2.5, 22), 100)
	_own(r, r)
	r.set_script(load("res://scripts/world/menu_backdrop.gd"))
	_save(r, "res://scenes/menu_backdrop.tscn")

func _save(n: Node, path: String) -> void:
	var ps := PackedScene.new()
	print(path, " pack: ", ps.pack(n))
	print(path, " save: ", ResourceSaver.save(ps, path))
