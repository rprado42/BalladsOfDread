class_name KitBuilder
extends RefCounted
## Visual-only helpers that dress the blockout with the Quaternius Medieval Village
## MegaKit (CC0) models and the procedural PS1-style textures. Used by
## tools/build_village.gd (scenes are baked) and by the menu backdrop.
## Nothing here adds collision: gameplay geometry stays in the build script.

const DIR := "res://assets/models/quaternius_medieval/"
const TEX := "res://assets/textures/"

static var _mats: Dictionary = {}

static func kit(parent: Node, model: String, pos: Vector3, rot_deg := 0.0, scl := Vector3.ONE) -> Node3D:
	var n: Node3D = (load(DIR + model + ".gltf") as PackedScene).instantiate()
	n.name = model
	n.position = pos
	n.rotation_degrees.y = rot_deg
	n.scale = scl
	parent.add_child(n)
	return n

## Cached low-res, nearest-filtered, world-triplanar material from assets/textures.
static func tex_mat(tex: String, uv_scale := 0.25, tint := Color.WHITE) -> StandardMaterial3D:
	var key := "%s|%s|%s" % [tex, uv_scale, tint]
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(TEX + tex + ".png")
	m.albedo_color = tint
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	m.roughness = 1.0
	m.metallic_specular = 0.1
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * uv_scale
	_mats[key] = m
	return m

static func mesh_box(parent: Node, nm: String, pos: Vector3, size: Vector3, tex: String, uv := 0.25, tint := Color.WHITE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nm
	mi.position = pos
	var bm := BoxMesh.new()
	bm.size = size
	bm.material = tex_mat(tex, uv, tint)
	mi.mesh = bm
	parent.add_child(mi)
	return mi

## Flat decal-like slab (roads, indoor floors); no collision.
static func slab(parent: Node, nm: String, pos: Vector3, size: Vector2, tex: String, uv := 0.25, tint := Color.WHITE, rot_deg := 0.0) -> MeshInstance3D:
	var mi := mesh_box(parent, nm, pos, Vector3(size.x, 0.04, size.y), tex, uv, tint)
	mi.rotation_degrees.y = rot_deg
	return mi

## Scenery barrel (staves + iron hoops, PropModels "barrel"); `pos` is the base of the barrel.
static func barrel(parent: Node, nm: String, pos: Vector3, yaw := 0.0) -> MeshInstance3D:
	var mi := PropLib.instance(&"barrel", nm)
	mi.position = pos
	mi.rotation_degrees.y = yaw
	parent.add_child(mi)
	return mi

## Dress a walled room/house centred at `c` (footprint w x d, both even numbers).
## door: +1 door in the +z wall, -1 in the -z wall, 0 none.
## brick: stone (uneven brick) walls instead of plaster. roof: model name; ridge_x: ridge runs along x.
static func house(parent: Node, nm: String, c: Vector3, w: float, d: float, door: int, brick: bool,
		roof := "", roof_dims := Vector2.ZERO, ridge_x := true, windows := true, chimney := false, door_leaf := true, gable := true) -> Node3D:
	var root := Node3D.new()
	root.name = nm + "_Visual"
	root.position = c
	parent.add_child(root)
	var kind := "UnevenBrick" if brick else "Plaster"
	var wall_h := 3.1
	for side in 4:
		var rot: float = [0.0, 180.0, 90.0, 270.0][side]
		var length: float = w if side < 2 else d
		var r := deg_to_rad(rot)
		var outward := Vector3(sin(r), 0, cos(r))
		var tangent := Vector3(cos(r), 0, -sin(r))
		var edge := outward * ((d if side < 2 else w) / 2.0)
		var has_door := (side == 0 and door > 0) or (side == 1 and door < 0)
		var count := int(round(length / 2.0))
		for i in count:
			var t := -length / 2.0 + 1.0 + 2.0 * i
			var model := "Wall_%s_Straight" % kind
			if has_door and i == count / 2:
				model = "Wall_%s_Door_Round" % kind
			elif windows and i % 2 == 1:
				model = "Wall_%s_Window_Wide_Round" % kind
			var p := edge + outward * 0.11 + tangent * t
			kit(root, model, p, rot).name = "%s_%d_%d" % [model, side, i]
	for cx in [-1, 1]:
		for cz in [-1, 1]:
			kit(root, "Corner_Exterior_Wood", Vector3(cx * w / 2.0, 0, cz * d / 2.0), 0.0)
	if door != 0 and door_leaf:
		# door leaf standing open, swung outward against the wall
		var dz := d / 2.0 * door
		var hx := -0.65 if door > 0 else 0.65
		var door_node := kit(root, "Door_1_Round", Vector3(hx, 0.0, dz + 0.12 * door), -90.0 if door > 0 else 90.0)
		door_node.name = "Door"
	if roof != "":
		# roof meshes are ~symmetric; scale span/length to the footprint + eave overhang
		var span := d if ridge_x else w
		var length2 := w if ridge_x else d
		var sx := (span + 1.6) / roof_dims.x
		var sz := (length2 + 1.4) / roof_dims.y
		var rr := Node3D.new()
		rr.name = "Roof"
		rr.position = Vector3(0, wall_h, 0)
		rr.rotation_degrees.y = 90.0 if ridge_x else 0.0
		root.add_child(rr)
		kit(rr, roof, Vector3.ZERO, 0.0, Vector3(sx, sx, sz))
		# gable infill under the slopes, at both ends of the ridge
		var gable_span := span
		var gs := (gable_span + 0.4) / 8.5
		for e in ([-1, 1] if gable else []):
			var gp := Vector3(0, wall_h - 0.05, 0)
			var g_rot := 0.0
			if ridge_x:
				gp.x = e * (w / 2.0 + 0.1)
				g_rot = 90.0 if e > 0 else 270.0
			else:
				gp.z = e * (d / 2.0 + 0.1)
				g_rot = 0.0 if e > 0 else 180.0
			kit(root, "Roof_Front_Brick8", gp, g_rot, Vector3(gs, gs * 0.8, 1.0))
	if chimney:
		kit(root, "Prop_Chimney", Vector3(w / 2.0 - 1.2, wall_h + 1.4, -d / 4.0), 0.0, Vector3(1.0, 1.4, 1.0))
	if door != 0:
		# v0.6: a real ceiling under the roof so the room is closed (and the roof underside never shows the sky)
		mesh_box(root, "Ceiling", Vector3(0, wall_h - 0.06, 0), Vector3(w - 0.3, 0.12, d - 0.3), "wood", 0.5, Color(0.5, 0.45, 0.4))
	# wooden floor inside
	slab(root, "InteriorFloor", Vector3(0, 0.03, 0), Vector2(w - 0.8, d - 0.8), "wood", 0.5, Color(0.8, 0.75, 0.7))
	return root

## Rustic well: stone ring + posts + little roof.
static func well(parent: Node, nm: String, pos: Vector3) -> Node3D:
	var root := Node3D.new()
	root.name = nm
	root.position = pos
	parent.add_child(root)
	var mi := MeshInstance3D.new()
	mi.name = "Ring"
	mi.position = Vector3(0, 0.6, 0)
	var cm := CylinderMesh.new()
	cm.top_radius = 0.95
	cm.bottom_radius = 1.0
	cm.height = 1.2
	cm.radial_segments = 10
	cm.rings = 1
	cm.material = tex_mat("cobble", 0.6)
	mi.mesh = cm
	root.add_child(mi)
	for sx in [-1, 1]:
		mesh_box(root, "Post%d" % sx, Vector3(sx * 0.85, 1.6, 0), Vector3(0.14, 2.0, 0.14), "wood", 0.8, Color(0.7, 0.62, 0.55))
	for z in [-1, 1]:
		var rf := kit(root, "Roof_Wooden_2x1", Vector3(0, 2.45, 0.0), 0.0 if z > 0 else 180.0, Vector3(0.95, 0.55, 0.75))
		rf.name = "RoofHalf%d" % z
	return root
