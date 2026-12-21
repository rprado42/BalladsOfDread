extends SceneTree
## Regenerates scenes/village.tscn, scenes/crypt.tscn and scenes/menu_backdrop.tscn
## (collision blockout + Quaternius MegaKit visuals + baked navmesh).
## Run: godot --headless -s tools/build_village.gd

var vroot: Node3D
const DOOR_GAP := 1.6  # collision gap of every house door (= Door.width; the navmesh needs >= 1.5 m for agent_radius 0.45 at cell 0.25)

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
func _building(parent: Node, nm: String, c: Vector3, w: float, d: float, door: float = DOOR_GAP, flip := false) -> void:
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

## Prop body: StaticBody3D (optionally scripted) with the baked PropModels mesh + a collider fitted to it.
## The body origin is on the floor; `yaw` rotates the whole prop (models face +Z).
func _model_body(parent: Node, nm: String, pos: Vector3, id: StringName, script_path := "", yaw := 0.0, pad := 0.1, min_edge := 0.3) -> StaticBody3D:
	var b := StaticBody3D.new()
	if script_path != "":
		b.set_script(load(script_path))
	b.name = nm
	b.position = pos
	b.rotation_degrees.y = yaw
	var fit := PropLib.fit_box(id, pad, min_edge)
	var cs := CollisionShape3D.new()
	cs.name = "CollisionShape3D"
	var sh := BoxShape3D.new()
	sh.size = fit.size
	cs.shape = sh
	cs.position = fit.get_center()
	b.add_child(cs)
	var mi := PropLib.instance(id, "Model")
	assert(mi != null, "missing baked prop " + str(id) + " (run tools/build_props.gd)")
	b.add_child(mi)
	parent.add_child(b)
	return b

func _spin(nm: String) -> float:
	return float(nm.hash() % 360)

func _pickup(parent: Node, nm: String, pos: Vector3, item: StringName, clue: StringName = &"") -> void:
	var id: StringName = PropModels.CLUE_MODEL[clue] if item == &"" else PropModels.ITEM_MODEL[item]
	var p := _model_body(parent, nm, pos, id, "res://scripts/world/pickup.gd", _spin(nm), 0.1, 0.4)
	p.set("item", item)
	p.set("clue", clue)

func _lever(parent: Node, puzzle: StringName, step: StringName, pos: Vector3) -> void:
	# the step id doubles as the model id: cask_wine, bell_great, gear_stone ... (the collider is fitted to the whole object)
	var l := _model_body(parent, "Lever_" + str(step), pos, step, "res://scripts/world/puzzle_lever.gd", 0.0, 0.05, 0.3)
	l.set("puzzle_name", puzzle)
	l.set("step_id", step)
	# v0.6: moving parts. Bell: frame + a bell that swings around the crossbeam. Gear: stand + a wheel that spins.
	var sid := str(step)
	var model := l.get_node("Model") as MeshInstance3D
	if sid.begins_with("bell_"):
		var size := sid.substr(5)
		model.mesh = PropLib.mesh(StringName("bell_frame_" + size))
		var post_h := {"small": 0.62 * 0.72 + 0.62, "great": 0.62 * 1.2 + 0.62, "cracked": 0.62 * 0.95 + 0.62}[size] as float
		var sw := Node3D.new()
		sw.name = "Swing"
		sw.position = Vector3(0, post_h, 0)
		var bell := PropLib.instance(StringName("bell_swing_" + size), "Bell")
		sw.add_child(bell)
		l.add_child(sw)
	elif sid.begins_with("gear_"):
		model.mesh = PropLib.mesh(&"gear_stand")
		var sp := Node3D.new()
		sp.name = "Spin"
		sp.position = Vector3(0, 0.78, 0)
		sp.add_child(PropLib.instance(StringName("gear_wheel_" + sid.substr(5)), "Wheel"))
		l.add_child(sp)

func _hiding(parent: Node, nm: String, pos: Vector3, yaw := 0.0) -> void:
	var h := Node3D.new()
	h.set_script(load("res://scripts/world/hiding_spot.gd"))
	h.name = nm
	h.position = pos
	parent.add_child(h)
	_model_body(h, "Body", Vector3.ZERO, &"barrel_hide", "", yaw, 0.04, 0.3)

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

## Readable story prop (modelled, text comes from the locale key = nm).
func _note(parent: Node, nm: String, pos: Vector3, id: StringName, yaw := 0.0) -> void:
	var n := _model_body(parent, nm, pos, id, "res://scripts/world/note.gd", yaw, 0.1, 0.35)
	n.set("note_id", StringName(nm))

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
	nm.agent_radius = 0.45  # door gaps are 1.6 m, player capsule radius is 0.35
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
		KitBuilder.barrel(b, "Visual", Vector3(0, -0.45, 0), float(bp.x * 7.0 + bp.z * 13.0))
	# yard fences west/east of the cottage and along the inner road
	var fz := [22.0, 24.0, 26.0, 28.0]
	for z in fz:
		for x in [-6.5, 6.5]:
			var f := _prop_body(pr, "Fence_%d_%d" % [x, z], Vector3(x, 0, z), Vector3(0.15, 0.8, 2.0))
			KitBuilder.kit(f, "Prop_WoodenFence_Single", Vector3(0, -0.4, 0), 90.0)
	for x in [-12.0, -10.0, 12.0, 14.0]:  # (x = 10 would block the hut 2 doorway)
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

## Furniture body: collider fitted to the baked model, inside the navmesh region (minions walk around it).
## `kind` != "" makes it a Searchable with the given loot ({"item": id, "count": n, "clue": id, "text": locale key}).
func _furn(parent: Node, nm: String, pos: Vector3, id: StringName, yaw: float, kind := &"", loot := {}) -> StaticBody3D:
	var b := _model_body(parent, nm, pos, id, "res://scripts/world/searchable.gd" if kind != &"" else "", yaw, 0.06, 0.3)
	if kind != &"":
		b.set("kind", kind)
		b.set("loot_item", loot.get("item", &""))
		b.set("loot_count", loot.get("count", 1))
		b.set("loot_clue", loot.get("clue", &""))
		b.set("text_key", loot.get("text", ""))
	return b

## Makes an existing prop body (crates, barrels outside) searchable.
func _searchable_prop(pr: Node, nm: String, kind: StringName, loot := {}) -> void:
	var b := pr.get_node(nm) as StaticBody3D
	assert(b != null, "no prop " + nm)
	b.set_script(load("res://scripts/world/searchable.gd"))
	b.set("kind", kind)
	b.set("loot_item", loot.get("item", &""))
	b.set("loot_count", loot.get("count", 1))
	b.set("loot_clue", loot.get("clue", &""))
	b.set("text_key", loot.get("text", ""))

## v0.6: furniture + searchable loot in every house. Door lanes (2 m either side of each doorway) stay clear.
## Essential crafting materials stay as floor pickups; the containers hold extras, notes and "nothing here".
func _interiors(geo: Node3D) -> void:
	var fu := Node3D.new()
	fu.name = "Furniture"
	geo.add_child(fu)
	# cottage (door torn off): the bed the player woke in, a chest with linen, a table
	_furn(fu, "Table_Cottage", Vector3(-2.6, 0, 28.0), &"furn_table", 0.0, &"table")
	_furn(fu, "Bed_Cottage", Vector3(3.9, 0, 30.9), &"furn_bed", 180.0, &"bed", {"text": "search_note_Bed_Cottage"})
	_furn(fu, "Chest_Cottage", Vector3(-4.5, 0, 29.4), &"furn_chest", 90.0, &"chest", {"item": &"cloth"})
	# hut 1
	_furn(fu, "Bed_Hut1", Vector3(-10.2, 0, 14.8), &"furn_bed", 180.0, &"bed", {"item": &"cloth"})
	_furn(fu, "Chest_Hut1", Vector3(-5.5, 0, 13.4), &"furn_chest", 270.0, &"chest", {"item": &"oil"})
	_furn(fu, "Table_Hut1", Vector3(-7.0, 0, 15.2), &"furn_table", 0.0, &"table", {"text": "search_note_Table_Hut1"})
	_furn(fu, "Stool_Hut1", Vector3(-8.5, 0, 15.1), &"furn_stool", 0.0)
	# hut 2
	_furn(fu, "Bed_Hut2", Vector3(10.2, 0, 14.2), &"furn_bed", 180.0, &"bed")
	_furn(fu, "Shelf_Hut2", Vector3(10.6, 0, 11.9), &"furn_shelf", 270.0, &"shelf", {"item": &"salt"})
	_furn(fu, "Table_Hut2", Vector3(7.9, 0, 13.6), &"furn_table", 90.0, &"table", {"item": &"wood"})
	# cellar house
	_furn(fu, "Table_Cellar", Vector3(-17.8, 0, 1.4), &"furn_table", 90.0, &"table", {"text": "search_note_Table_Cellar"})
	_furn(fu, "Shelf_Cellar", Vector3(-15.45, 0, -2.0), &"furn_shelf", 270.0, &"shelf", {"item": &"oil"})
	_furn(fu, "Chest_Cellar", Vector3(-15.55, 0, 2.2), &"furn_chest", 270.0, &"chest", {"item": &"silver"})
	_furn(fu, "Stool_Cellar", Vector3(-18.2, 0, -3.8), &"furn_stool", 0.0)
	# mill
	_furn(fu, "Chest_Mill", Vector3(15.55, 0, 2.5), &"furn_chest", 90.0, &"chest", {"item": &"iron"})
	_furn(fu, "Crate_Mill", Vector3(16.2, 0, -1.2), &"furn_crate", 20.0, &"crate", {"item": &"wood"})
	_furn(fu, "Shelf_Mill", Vector3(22.8, 0, -4.55), &"furn_shelf", 0.0, &"shelf", {"item": &"cloth"})
	_furn(fu, "Table_Mill", Vector3(21.4, 0, -0.9), &"furn_table", 0.0, &"table")
	# church
	_furn(fu, "Chest_Church", Vector3(6.5, 0, -14.5), &"furn_chest", 270.0, &"chest", {"item": &"silver"})
	_furn(fu, "Shelf_Church", Vector3(6.55, 0, -17.2), &"furn_shelf", 270.0, &"shelf", {"item": &"cloth"})
	_furn(fu, "Cupboard_Church", Vector3(-6.5, 0, -17.2), &"furn_cupboard", 90.0, &"cupboard", {"text": "search_note_Cupboard_Church"})
	# outdoors: crates and barrels in the yards
	var pr := geo.get_node("Props")
	_searchable_prop(pr, "Crates1", &"crate", {"item": &"wood"})
	_searchable_prop(pr, "Crates3", &"crate")
	_searchable_prop(pr, "Barrel_-5_25", &"barrel", {"item": &"cloth"})
	_searchable_prop(pr, "Barrel_5_24", &"barrel")
	_searchable_prop(pr, "Barrel_24_7", &"barrel", {"item": &"salt"})
	_searchable_prop(pr, "Barrel_-24_7", &"barrel", {"item": &"oil"})

## Doors live OUTSIDE the navmesh region (closed leaves must not cut the doorways out of the navmesh: minions path
## "through" a door and open it, see Door.tick_minions).
func _doors() -> void:
	var dr := Node3D.new()
	dr.name = "Doors"
	vroot.add_child(dr)
	var door_script: GDScript = load("res://scripts/world/door.gd")
	for e in [["Door_Cellar", Vector3(-20, 0, 5), 0.0], ["Door_Church", Vector3(0, 0, -11), 0.0], ["Door_Mill", Vector3(20, 0, 5), 0.0],
			["Door_Hut1", Vector3(-8, 0, 12), 180.0], ["Door_Hut2", Vector3(9, 0, 9.5), 180.0]]:
		dr.add_child(door_script.build(e[0], e[1], e[2], DOOR_GAP))  # via load(): door.gd uses autoloads, which a -s script cannot name at compile time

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
	KitBuilder.house(vroot, "Cellar", Vector3(-20, 0, 0), 10, 10, 1, true, "Roof_RoundTiles_8x8", Vector2(9.96, 10.33), true, true, true, false)
	KitBuilder.house(vroot, "Church", Vector3(0, 0, -16), 14, 10, 1, true, "Roof_RoundTiles_8x14", Vector2(9.96, 15.71), true, true, false, false)
	KitBuilder.house(vroot, "Mill", Vector3(20, 0, 0), 10, 10, 1, false, "Roof_RoundTiles_8x8", Vector2(9.96, 10.33), true, true, true, false)
	# perimeter wall with crypt gate gap in the north (stone texture, rubble at the foot)
	for s in [["N_L", Vector3(-19, 1.5, -33), Vector3(32, 3, 0.6)], ["N_R", Vector3(19, 1.5, -33), Vector3(32, 3, 0.6)],
			["S", Vector3(0, 1.5, 33), Vector3(70, 3, 0.6)], ["W", Vector3(-34.7, 1.5, 0), Vector3(0.6, 3, 66)], ["E", Vector3(34.7, 1.5, 0), Vector3(0.6, 3, 66)]]:
		_box(geo, "Wall_" + s[0], s[1], s[2], Color(0.7, 0.7, 0.68), "cobble", 0.3)
	# a few houses/obstacles in the open (solid boxes dressed as huts)
	_building(geo, "Hut1", Vector3(-8, 0, 14), 6, 4, DOOR_GAP, true)
	_building(geo, "Hut2", Vector3(9, 0, 12.5), 4, 6, DOOR_GAP, true)
	KitBuilder.house(vroot, "Hut1", Vector3(-8, 0, 14), 6, 4, -1, false, "Roof_RoundTiles_4x6", Vector2(5.52, 7.58), true, true, true, false)
	KitBuilder.house(vroot, "Hut2", Vector3(9, 0, 12.5), 4, 6, -1, false, "Roof_RoundTiles_4x6", Vector2(5.52, 7.58), false, true, false, false)
	_box(geo, "Well", Vector3(0, 0.6, 4), Vector3(2, 1.2, 2), Color.WHITE, "", 0.25, false)
	KitBuilder.well(vroot, "WellVisual", Vector3(0, 0, 4))
	# the player's cottage (door faces north, leaf torn off), spawn inside
	_building(geo, "Cottage", Vector3(0, 0, 29.5), 10, 6, 1.6, true)
	KitBuilder.house(vroot, "Cottage", Vector3(0, 0, 29.5), 10, 6, -1, false, "Roof_RoundTiles_6x10", Vector2(8.24, 11.85), true, true, true, false)
	_props(geo, vroot)
	_interiors(geo)
	_bake(region)
	_doors()
	# spawn
	var spawn := Marker3D.new()
	spawn.name = "PlayerSpawn"
	spawn.position = Vector3(0, 0.1, 30.2)
	vroot.add_child(spawn)
	var player: Node = load("res://scenes/player.tscn").instantiate()
	player.name = "Player"
	player.position = spawn.position
	vroot.add_child(player)
	# pickups: every recipe craftable at once (silver 1, salt 1, iron 1, oil 1, wood 2, cloth 4: bandage costs 2 cloth, so crafting one can never starve the salt ring)
	var pk := Node3D.new()
	pk.name = "Pickups"
	vroot.add_child(pk)
	_pickup(pk, "ClueSilverMark", Vector3(-8, 0, 20), &"", &"silver_pistol_mark")
	_pickup(pk, "Salt", Vector3(-23, 0, -2), &"salt")
	_pickup(pk, "Cloth1", Vector3(-17, 0, -3), &"cloth")
	_pickup(pk, "Cloth2", Vector3(-17, 0, 3), &"cloth")
	_pickup(pk, "Cloth3", Vector3(-19, 0, 0.2), &"cloth")
	_pickup(pk, "Cloth4", Vector3(21, 0, 0.5), &"cloth")
	_pickup(pk, "Silver", Vector3(-4, 0, -19), &"silver")
	_pickup(pk, "Oil", Vector3(4, 0, -19), &"oil")
	# spares so the ending stays winnable if a stake breaks or a salt ring is spent on thralls (v0.6)
	_pickup(pk, "Silver2", Vector3(3.5, 0, -13.8), &"silver")
	_pickup(pk, "Salt2", Vector3(-22.5, 0, 1.0), &"salt")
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
	_hiding(hs, "HideCellar", Vector3(-24, 0, 3.5), 90.0)
	_hiding(hs, "HideChurch", Vector3(5, 0, -20), 0.0)
	_hiding(hs, "HideMill", Vector3(24, 0, 4), 270.0)
	_hiding(hs, "HideYard", Vector3(-12, 0, 18), 35.0)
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
	_note(nt, "note_door", Vector3(-10.6, 0, 9.9), &"note_table", 15.0)
	_note(nt, "note_cloth", Vector3(0, 0.06, 2.5), &"note_wool", 20.0)
	_note(nt, "note_toy", Vector3(10.8, 0, 7.4), &"note_horse", 140.0)
	_note(nt, "note_scratch", Vector3(-24.45, 0, 0.8), &"board_scratch", 90.0)
	_note(nt, "note_ledger", Vector3(-6, 0, -14), &"lectern_book", 0.0)
	_note(nt, "note_tally", Vector3(24.45, 0, 0.8), &"board_tally", 270.0)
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
	var door := _box(vroot, "CryptDoor", Vector3(0, 1.4, -33), Vector3(6, 2.8, 0.6), Color.WHITE, "", 0.25, false)
	door.add_to_group("crypt_door", true)
	door.add_to_group("interactable", true)
	var gate := PropLib.instance(&"crypt_gate", "Model")
	door.add_child(gate)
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
	_torch(vroot, "TorchInChurchE", Vector3(6.0, 0, -12.4), 1.5)  # the nave needs more than one light
	_torch(vroot, "TorchInChurchW", Vector3(-5.6, 0, -19.9), 1.4)
	_torch(vroot, "TorchInHut1", Vector3(-5.8, 0, 15.4), 1.3)
	_torch(vroot, "TorchInHut2", Vector3(7.5, 0, 10.5), 1.3)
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
	# interactables: altar (begin), bell (lure), sigil (activate), winch (close the gate), exit door
	for e in [["Altar", Vector3(0, 0, 6), &"altar", 0.0, "begin"], ["LureBell", Vector3(-5, 0, 0), &"bell_small", 0.0, "lure"],
			["Sigil", Vector3(5, 0, 0), &"sigil_pedestal", 0.0, "activate"], ["Gate", Vector3(0, 0, -9), &"winch", 0.0, "close"],
			["ExitDoor", Vector3(0, 0, 11.55), &"crypt_door", 180.0, "exit"]]:
		var b := _model_body(r, e[0], e[1], e[2], "", e[3], 0.06, 0.3)
		b.set_meta("crypt_action", e[4])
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
