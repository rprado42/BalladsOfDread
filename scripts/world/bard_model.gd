class_name BardModel
extends Node3D
## The Sage: an old, bearded wanderer in a long robe and a pointed hat, leaning
## on a gnarled staff. Built procedurally from swept tubes with smooth normals
## (see sweep()); no external art. Faces +Z, feet at y = 0, about 1.75 m to the
## shoulders and 2.4 m to the hat tip. Idle: slow breathing and a faint sway.

## The Bard: a middle-aged wandering minstrel in a feathered cap, a patched russet doublet, a long green travel
## cloak and worn boots, with a short beard and a lute held across his chest. Built procedurally from swept tubes
## with smooth normals (see sweep()); no external art. Faces +Z (his left is +X), feet at y = 0, about 1.75 m tall
## (2.1 m with the feather). Idle: breathing, a faint sway, a head that follows the fire, and a soft strumming
## gesture (the right forearm) that emits `strummed` on every stroke so the opening can play a lute pluck.

signal strummed(strength: float)

const DOUBLET := Color(0.42, 0.17, 0.12)
const PATCH_A := Color(0.2, 0.36, 0.3)
const PATCH_B := Color(0.7, 0.52, 0.2)
const HOSE := Color(0.2, 0.17, 0.15)
const LEATHER := Color(0.16, 0.09, 0.06)
const CLOAK := Color(0.1, 0.22, 0.2)
const CAP := Color(0.12, 0.3, 0.22)
const FEATHER := Color(0.88, 0.82, 0.66)
const SKIN := Color(0.78, 0.6, 0.48)
const BEARD := Color(0.24, 0.17, 0.12)
const GREY := Color(0.66, 0.64, 0.6)
const LUTE_WOOD := Color(0.62, 0.36, 0.14)
const LUTE_DARK := Color(0.2, 0.1, 0.05)

## Seconds between strumming phrases and the number of strokes in one phrase.
const PHRASE_GAP := 3.6
const STROKES := 3

var body: Node3D
var hat: Node3D  # the feathered cap (kept under this name: it lags behind the body)
var head_node: Node3D
var lute: Node3D
var forearm_r: Node3D
var strum_count := 0  # strokes made so far
var _t := 0.0
var _phase := 0.0
var _next_stroke := 1.5
var _strokes_left := 0
var _stroke_t := 1.0

# ---------------------------------------------------------------- geometry

## Sweeps a closed ring along `path`. `radii[i]` is the base radius at each path
## point; `mod(angle, t)` scales it (folds); `scale_fn(t)` returns Vector2 scales
## along the ring's N / B axes (elliptical sections); `tint(pos, t)` gives vertex colour.
## Smooth normals come from central differences on the grid (wrapping the seam).
static func sweep(path: PackedVector3Array, radii: PackedFloat32Array, segs := 14,
		mod := Callable(), scale_fn := Callable(), tint := Callable()) -> ArrayMesh:
	var rows := path.size()
	var pos := PackedVector3Array()
	pos.resize(rows * segs)
	var col := PackedColorArray()
	col.resize(rows * segs)
	for j in rows:
		var a := path[maxi(j - 1, 0)]
		var b := path[mini(j + 1, rows - 1)]
		var tan := (b - a).normalized()
		var ref := Vector3(0, 0, 1)
		if absf(tan.dot(ref)) > 0.95:
			ref = Vector3(1, 0, 0)
		var n := (ref - tan * ref.dot(tan)).normalized()
		var bi := tan.cross(n)
		var t := float(j) / float(maxi(rows - 1, 1))
		var sc: Vector2 = scale_fn.call(t) if scale_fn.is_valid() else Vector2.ONE
		for i in segs:
			var ang := TAU * float(i) / float(segs)
			var m: float = mod.call(ang, t) if mod.is_valid() else 1.0
			var r := radii[j] * m
			var p: Vector3 = path[j] + (n * cos(ang) * sc.x + bi * sin(ang) * sc.y) * r
			pos[j * segs + i] = p
			col[j * segs + i] = tint.call(p, t) if tint.is_valid() else Color.WHITE
	var nor := PackedVector3Array()
	nor.resize(rows * segs)
	for j in rows:
		for i in segs:
			var du := pos[j * segs + (i + 1) % segs] - pos[j * segs + (i - 1 + segs) % segs]
			var dv := pos[mini(j + 1, rows - 1) * segs + i] - pos[maxi(j - 1, 0) * segs + i]
			var nn := du.cross(dv)
			if nn.length() < 1e-9:
				nn = (path[mini(j + 1, rows - 1)] - path[maxi(j - 1, 0)])
			nn = nn.normalized()
			# face away from the sweep axis
			var axis_pt := path[j]
			if nn.dot(pos[j * segs + i] - axis_pt) < 0.0 and (pos[j * segs + i] - axis_pt).length() > 1e-5:
				nn = -nn
			nor[j * segs + i] = nn
	# duplicate the seam column for clean indices
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	for j in rows:
		for i in segs + 1:
			var k := j * segs + (i % segs)
			verts.append(pos[k])
			norms.append(nor[k])
			cols.append(col[k])
			uvs.append(Vector2(float(i) / segs, float(j) / maxi(rows - 1, 1)))
	var w := segs + 1
	for j in rows - 1:
		for i in segs:
			var a0 := j * w + i
			var b0 := a0 + 1
			var c0 := a0 + w
			var d0 := c0 + 1
			# outward-facing winding (Godot: clockwise front); verified by the test via normals
			idx.append_array([a0, b0, c0, b0, d0, c0])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_COLOR] = cols
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return mesh

static func _vline(ys: Array, rs: Array, dx := Callable(), dz := Callable()) -> Array:
	var path := PackedVector3Array()
	var radii := PackedFloat32Array()
	for k in ys.size():
		var y: float = ys[k]
		path.append(Vector3(dx.call(y) if dx.is_valid() else 0.0, y, dz.call(y) if dz.is_valid() else 0.0))
		radii.append(rs[k])
	return [path, radii]

static func limb_mesh(points: Array, radii: Array, segs := 10) -> ArrayMesh:
	var path := PackedVector3Array()
	var rr := PackedFloat32Array()
	for k in points.size():
		path.append(points[k])
		rr.append(radii[k])
	return sweep(path, rr, segs)

## Patched doublet: waist to collar, flared skirt at the hem, broad shoulders, slightly stooped (a man who carries a lute).
static func doublet_mesh() -> ArrayMesh:
	var ys := [0.8, 0.86, 0.95, 1.1, 1.25, 1.38, 1.46, 1.51, 1.55]
	var rs := [0.25, 0.22, 0.19, 0.17, 0.185, 0.205, 0.17, 0.1, 0.085]
	var lean := func(y: float) -> float: return 0.03 * smoothstep(0.9, 1.5, y)
	var pl := _vline(ys, rs, Callable(), lean)
	var folds := func(ang: float, t: float) -> float:
		var low := 1.0 - smoothstep(0.0, 0.3, t)
		return 1.0 + low * 0.05 * sin(ang * 9.0) + 0.012 * sin(ang * 4.0 + t * 7.0)
	var sc := func(t: float) -> Vector2:
		var up := smoothstep(0.35, 0.75, t)
		return Vector2(lerpf(0.95, 0.74, up), lerpf(1.0, 1.22, up))
	var tint := func(p: Vector3, _t: float) -> Color:
		var d := lerpf(0.7, 1.0, smoothstep(0.8, 1.3, p.y))
		return Color(d, d, d)
	return sweep(pl[0], pl[1], 24, folds, sc, tint)

## Long travel cloak hanging from the shoulders; the front is pulled in so it opens over the doublet.
static func cloak_mesh() -> ArrayMesh:
	var ys := [0.28, 0.45, 0.7, 0.95, 1.2, 1.4, 1.5, 1.56]
	var rs := [0.5, 0.45, 0.4, 0.37, 0.36, 0.34, 0.24, 0.15]
	var back := func(y: float) -> float: return -0.07 - 0.03 * smoothstep(0.7, 0.3, y)
	var pl := _vline(ys, rs, Callable(), back)
	var open_front := func(ang: float, t: float) -> float:
		var front := smoothstep(0.1, 0.8, cos(ang))
		var open := smoothstep(0.82, 0.55, t)  # the collar (top) stays closed
		var folds := 1.0 + 0.07 * sin(ang * 6.0 + t * 3.0) * (1.0 - t * 0.6) + 0.03 * sin(ang * 11.0 - t * 5.0)
		return folds * (1.0 - 0.66 * front * open)
	var sc := func(_t: float) -> Vector2: return Vector2(0.9, 1.12)
	var tint := func(p: Vector3, _t: float) -> Color:
		var d := lerpf(0.5, 1.0, smoothstep(0.25, 1.1, p.y))  # road dust toward the hem
		return Color(d, d, d)
	return sweep(pl[0], pl[1], 26, open_front, sc, tint)

static func leg_mesh() -> ArrayMesh:
	return limb_mesh([Vector3(0, 0.92, 0), Vector3(0, 0.7, 0.02), Vector3(0, 0.46, 0.0)], [0.1, 0.085, 0.07], 10)

static func boot_shaft_mesh() -> ArrayMesh:
	var path := PackedVector3Array([Vector3(0, 0.5, 0), Vector3(0, 0.4, 0), Vector3(0, 0.25, 0.0), Vector3(0, 0.1, 0.01), Vector3(0, 0.04, 0.02)])
	var rr := PackedFloat32Array([0.098, 0.082, 0.074, 0.076, 0.07])
	var cuff := func(ang: float, t: float) -> float: return 1.0 + 0.1 * (1.0 - smoothstep(0.0, 0.2, t)) + 0.02 * sin(ang * 3.0)
	return sweep(path, rr, 12, cuff)

static func boot_foot_mesh() -> ArrayMesh:
	var path := PackedVector3Array([Vector3(0, 0.06, -0.08), Vector3(0, 0.06, 0.06), Vector3(0, 0.055, 0.2), Vector3(0, 0.05, 0.27)])
	var rr := PackedFloat32Array([0.062, 0.07, 0.062, 0.025])
	var sc := func(_t: float) -> Vector2: return Vector2(1.0, 0.8)
	return sweep(path, rr, 10, Callable(), sc)

## Soft felt cap: slouched crown that flops back, turned-up brim. Origin at the middle of the brim.
static func cap_mesh() -> ArrayMesh:
	var ys := [-0.03, 0.0, 0.03, 0.08, 0.14, 0.2, 0.24]
	var rs := [0.155, 0.158, 0.15, 0.135, 0.105, 0.065, 0.02]
	var path := PackedVector3Array()
	var radii := PackedFloat32Array()
	for k in ys.size():
		var f := clampf((float(ys[k]) - 0.05) / 0.2, 0.0, 1.0)
		path.append(Vector3(0.03 * f, ys[k], -0.07 * f * f))
		radii.append(rs[k])
	var wave := func(ang: float, t: float) -> float: return 1.0 + 0.05 * sin(ang * 3.0 + 0.7) * smoothstep(0.2, 0.9, t) + 0.025 * sin(ang * 7.0)
	return sweep(path, radii, 20, wave)

static func brim_mesh() -> ArrayMesh:
	var path := PackedVector3Array([Vector3(0, -0.035, 0), Vector3(0, -0.02, 0), Vector3(0, 0.0, 0), Vector3(0, 0.03, 0)])
	var rr := PackedFloat32Array([0.21, 0.205, 0.19, 0.16])
	var curl := func(ang: float, _t: float) -> float: return 1.0 + 0.05 * cos(ang)  # a little longer in front
	return sweep(path, rr, 22, curl)

## A long curved pheasant feather: thin flat leaf swept in an arc, tip drooping back.
static func feather_mesh() -> ArrayMesh:
	var path := PackedVector3Array()
	var radii := PackedFloat32Array()
	for k in 12:
		var t := float(k) / 11.0
		path.append(Vector3(0.0 + 0.1 * t, 0.0 + 0.3 * sin(t * 1.9), -0.02 - 0.28 * t * t))
		radii.append(0.004 + 0.045 * pow(sin(minf(t * 3.14159 * 0.98 + 0.12, 3.14159)), 0.8))
	var sc := func(_t: float) -> Vector2: return Vector2(0.18, 1.0)
	return sweep(path, radii, 8, Callable(), sc)

static func beard_mesh() -> ArrayMesh:
	var ys := [0.0, -0.05, -0.1, -0.15, -0.2, -0.235]
	var rs := [0.1, 0.108, 0.1, 0.076, 0.04, 0.008]
	var path := PackedVector3Array()
	var radii := PackedFloat32Array()
	for k in ys.size():
		path.append(Vector3(0.0, ys[k], 0.015 * k))
		radii.append(rs[k])
	var wave := func(ang: float, t: float) -> float: return 1.0 + 0.1 * sin(ang * 5.0 + t * 8.0) * t
	var sc := func(_t: float) -> Vector2: return Vector2(0.62, 1.0)
	var tint := func(p: Vector3, t: float) -> Color:
		var g := smoothstep(0.35, 0.9, t) * 0.35 + 0.1 * sin(p.x * 60.0)  # flecks of grey toward the chin
		return Color(1.0, 1.0, 1.0).lerp(Color(2.4, 2.3, 2.2), clampf(g, 0.0, 0.5))
	return sweep(path, radii, 14, wave, sc, tint)

## Pear-shaped lute body (half a gourd): a lathe-like sweep along local +Y, flattened front to back.
static func lute_body_mesh() -> ArrayMesh:
	var ys := [-0.34, -0.31, -0.24, -0.15, -0.05, 0.04, 0.11, 0.15]
	var rs := [0.015, 0.1, 0.17, 0.205, 0.2, 0.15, 0.085, 0.045]
	var path := PackedVector3Array()
	var radii := PackedFloat32Array()
	for k in ys.size():
		path.append(Vector3(0, ys[k], 0))
		radii.append(rs[k])
	var ribs := func(ang: float, _t: float) -> float: return 1.0 + 0.018 * sin(ang * 18.0)  # staves
	var sc := func(t: float) -> Vector2: return Vector2(lerpf(0.5, 0.42, t), 1.0)  # N = z (depth), B = x
	return sweep(path, radii, 36, ribs, sc)

func _mat(c: Color, rough := 1.0, vcol := false, rim := 0.9) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.vertex_color_use_as_albedo = vcol
	m.rim_enabled = true  # the campfire's glow outlines him
	m.rim = rim
	m.rim_tint = 0.55
	return m

func _mi(nm: String, mesh: Mesh, mat: Material, parent: Node3D, at := Vector3.ZERO) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.name = nm
	m.mesh = mesh
	m.material_override = mat
	m.position = at
	parent.add_child(m)
	return m

func _sphere(nm: String, parent: Node3D, mat: Material, at: Vector3, r: float, sc := Vector3.ONE) -> MeshInstance3D:
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0
	sm.radial_segments = 12
	sm.rings = 8
	var m := _mi(nm, sm, mat, parent, at)
	m.scale = sc
	return m

func _box(nm: String, parent: Node3D, mat: Material, at: Vector3, size: Vector3) -> MeshInstance3D:
	var bm := BoxMesh.new()
	bm.size = size
	return _mi(nm, bm, mat, parent, at)

# ---------------------------------------------------------------- assembly

func _ready() -> void:
	add_to_group("runtime_built")
	_phase = randf() * 6.0
	body = Node3D.new()
	body.name = "Body"
	add_child(body)
	var doublet_mat := _mat(DOUBLET, 0.95, true)
	var cloak_mat := _mat(CLOAK, 1.0, true)
	var skin_mat := _mat(SKIN, 0.8)
	var hose_mat := _mat(HOSE, 1.0)
	var leather := _mat(LEATHER, 0.7, false, 0.6)
	var beard_mat := _mat(BEARD, 1.0, true)
	var grey_mat := _mat(GREY, 1.0)
	var patch_a := _mat(PATCH_A, 1.0)
	var patch_b := _mat(PATCH_B, 1.0)
	# legs and boots (a relaxed stance, one boot a little forward)
	for sx in [-1.0, 1.0]:
		var side := "L" if sx > 0 else "R"
		var leg := Node3D.new()
		leg.name = "Leg" + side
		leg.position = Vector3(sx * 0.11, 0, 0.04 if sx > 0 else -0.03)
		body.add_child(leg)
		_mi("Hose" + side, leg_mesh(), hose_mat, leg)
		_mi("Boot" + side, boot_shaft_mesh(), leather, leg)
		_mi("Foot" + side, boot_foot_mesh(), leather, leg)
	_mi("Doublet", doublet_mesh(), doublet_mat, body)
	_mi("Cloak", cloak_mesh(), cloak_mat, body)
	# stitched-on patches and a belt
	_box("PatchChest", body, patch_a, Vector3(0.08, 1.24, 0.13), Vector3(0.1, 0.12, 0.012)).rotation.z = 0.2
	_box("PatchHip", body, patch_b, Vector3(-0.1, 1.02, 0.16), Vector3(0.09, 0.09, 0.012)).rotation.z = -0.15
	_box("PatchShoulder", body, patch_b, Vector3(0.22, 1.43, 0.02), Vector3(0.1, 0.012, 0.09))
	var belt := _mi("Belt", limb_mesh([Vector3(0, 0.99, 0), Vector3(0, 1.03, 0)], [0.205, 0.2], 24), leather, body)
	belt.scale = Vector3(0.95, 1.0, 0.8)
	_box("Buckle", body, patch_b, Vector3(0, 1.01, 0.165), Vector3(0.05, 0.05, 0.015))
	_box("Pouch", body, leather, Vector3(0.2, 0.93, 0.09), Vector3(0.1, 0.12, 0.08)).rotation.z = 0.1
	# neck, scarf
	_mi("Neck", limb_mesh([Vector3(0, 1.5, 0.02), Vector3(0, 1.64, 0.06)], [0.055, 0.05], 10), skin_mat, body)
	_mi("Scarf", limb_mesh([Vector3(0, 1.49, 0.03), Vector3(0, 1.56, 0.04)], [0.12, 0.1], 14), patch_b, body)
	# head
	head_node = Node3D.new()
	head_node.name = "HeadRoot"
	head_node.position = Vector3(0, 1.72, 0.07)
	body.add_child(head_node)
	_sphere("Head", head_node, skin_mat, Vector3.ZERO, 0.115, Vector3(0.9, 1.08, 1.0))
	_sphere("Nose", head_node, skin_mat, Vector3(0, -0.03, 0.115), 0.027, Vector3(0.85, 1.3, 1.5))
	_sphere("Jaw", head_node, skin_mat, Vector3(0, -0.06, 0.03), 0.08, Vector3(1.0, 0.8, 1.0))
	for sx in [-1.0, 1.0]:
		var side := "L" if sx > 0 else "R"
		var brow := _sphere("Brow" + side, head_node, beard_mat, Vector3(sx * 0.05, 0.035, 0.1), 0.03, Vector3(1.6, 0.5, 0.9))
		brow.rotation.z = -sx * (0.12 if sx > 0 else -0.28)  # one brow raised: the storyteller's look
		brow.position.y += 0.012 if sx < 0 else 0.0
		var eye := _sphere("Eye" + side, head_node, _eye_mat(), Vector3(sx * 0.047, 0.005, 0.103), 0.012)
		eye.scale = Vector3(1.0, 1.0, 0.7)
		_sphere("Cheek" + side, head_node, _mat(SKIN.lerp(Color(0.8, 0.35, 0.28), 0.35), 0.9), Vector3(sx * 0.07, -0.035, 0.085), 0.03, Vector3(1.2, 0.8, 0.6))
		_sphere("Ear" + side, head_node, skin_mat, Vector3(sx * 0.103, -0.005, -0.005), 0.026, Vector3(0.5, 1.0, 0.8))
		var tuft := _sphere("Hair" + side, head_node, grey_mat, Vector3(sx * 0.1, 0.02, -0.03), 0.042, Vector3(0.7, 1.0, 1.2))
		tuft.rotation.z = sx * 0.2
		var mo := _sphere("Moustache" + side, head_node, beard_mat, Vector3(sx * 0.034, -0.055, 0.11), 0.036, Vector3(1.5, 0.55, 0.8))
		mo.rotation.z = sx * 0.35
	_sphere("Mouth", head_node, _mat(Color(0.28, 0.08, 0.07), 0.8), Vector3(0, -0.081, 0.108), 0.02, Vector3(1.4, 0.35, 0.5))
	_mi("Beard", beard_mesh(), beard_mat, head_node, Vector3(0, -0.055, 0.06))
	# feathered cap (cap, turned-up brim, long feather) tilted back and a little sideways
	hat = Node3D.new()
	hat.name = "Hat"
	hat.position = Vector3(0, 0.085, -0.005)
	hat.rotation = Vector3(deg_to_rad(-6.0), 0.0, deg_to_rad(7.0))
	head_node.add_child(hat)
	var cap_mat := _mat(CAP, 1.0)
	_mi("CapMesh", cap_mesh(), cap_mat, hat)
	_mi("Brim", brim_mesh(), _mat(CAP.darkened(0.12), 1.0), hat)
	_mi("Band", limb_mesh([Vector3(0, 0.0, 0), Vector3(0, 0.035, 0)], [0.158, 0.156], 20), patch_b, hat)
	var feather := _mi("Feather", feather_mesh(), _mat(FEATHER, 0.9), hat, Vector3(0.12, 0.03, 0.02))
	feather.rotation = Vector3(0.0, deg_to_rad(-20.0), deg_to_rad(-12.0))
	# arms: sleeves in doublet red with a patch at one elbow; the right forearm pivots for strumming
	var sleeve := _mat(DOUBLET.lightened(0.04), 0.95)
	_mi("ArmL_upper", limb_mesh([Vector3(0.24, 1.42, 0.0), Vector3(0.3, 1.27, 0.07), Vector3(0.33, 1.14, 0.14)], [0.07, 0.07, 0.062]), sleeve, body)
	_mi("ArmL_fore", limb_mesh([Vector3(0.33, 1.14, 0.14), Vector3(0.36, 1.2, 0.25), Vector3(0.37, 1.24, 0.33)], [0.058, 0.05, 0.04]), sleeve, body)
	_sphere("HandL", body, skin_mat, Vector3(0.37, 1.25, 0.35), 0.043, Vector3(0.9, 1.0, 1.2))
	_mi("ArmR_upper", limb_mesh([Vector3(-0.24, 1.42, 0.0), Vector3(-0.29, 1.26, 0.05), Vector3(-0.3, 1.13, 0.12)], [0.07, 0.07, 0.062]), sleeve, body)
	forearm_r = Node3D.new()
	forearm_r.name = "ForearmR"
	forearm_r.position = Vector3(-0.3, 1.13, 0.12)  # elbow
	body.add_child(forearm_r)
	_mi("ArmR_fore", limb_mesh([Vector3.ZERO, Vector3(0.12, -0.09, 0.14), Vector3(0.24, -0.12, 0.27)], [0.058, 0.05, 0.04]), sleeve, forearm_r)
	_sphere("HandR", forearm_r, skin_mat, Vector3(0.26, -0.125, 0.3), 0.043, Vector3(1.1, 0.8, 1.2))
	# the lute, held across the chest, neck up toward his left
	lute = Node3D.new()
	lute.name = "Lute"
	lute.position = Vector3(-0.02, 1.05, 0.3)
	lute.rotation = Vector3(deg_to_rad(-8.0), deg_to_rad(8.0), deg_to_rad(-62.0))
	body.add_child(lute)
	var wood := _mat(LUTE_WOOD, 0.55, true, 0.7)
	var dark := _mat(LUTE_DARK, 0.7, false, 0.5)
	_mi("LuteBody", lute_body_mesh(), wood, lute)
	_sphere("SoundHole", lute, dark, Vector3(0, -0.04, 0.085), 0.045, Vector3(1.0, 1.0, 0.25))
	_sphere("Rose", lute, _mat(Color(0.8, 0.62, 0.3), 0.6), Vector3(0, -0.04, 0.09), 0.055, Vector3(1.0, 1.0, 0.15))
	_box("Bridge", lute, dark, Vector3(0, -0.2, 0.083), Vector3(0.12, 0.022, 0.02))
	_box("Neck", lute, dark, Vector3(0, 0.38, 0.0), Vector3(0.056, 0.5, 0.034))
	_box("Fingerboard", lute, _mat(Color(0.1, 0.05, 0.03), 0.5), Vector3(0, 0.34, 0.022), Vector3(0.05, 0.42, 0.014))
	var head := _box("Pegbox", lute, dark, Vector3(0, 0.67, -0.04), Vector3(0.07, 0.17, 0.04))
	head.rotation.x = deg_to_rad(55.0)  # the lute's bent-back peg box
	for k in 3:
		_box("Peg%d" % k, lute, wood, Vector3(0.05 if k % 2 == 0 else -0.05, 0.64 + k * 0.035, -0.06), Vector3(0.05, 0.014, 0.014))
	var string_mat := _mat(Color(0.92, 0.88, 0.72), 0.4, false, 0.2)
	for k in 5:
		var s := _box("String%d" % k, lute, string_mat, Vector3(-0.02 + k * 0.01, 0.2, 0.052), Vector3(0.0035, 0.96, 0.0035))
		s.position.y = 0.14
	_phase_init()

func _eye_mat() -> StandardMaterial3D:
	var emat := StandardMaterial3D.new()
	emat.albedo_color = Color(0.14, 0.1, 0.07)
	emat.emission_enabled = true
	emat.emission = Color(0.9, 0.6, 0.25)  # a spark of firelight
	emat.emission_energy_multiplier = 0.7
	return emat

func _phase_init() -> void:
	_next_stroke = 1.2 + randf() * 0.8

func _process(delta: float) -> void:
	idle(delta)

## One strumming stroke now (also used by tests). Emits `strummed`.
func strum(strength := 1.0) -> void:
	strum_count += 1
	_stroke_t = 0.0
	strummed.emit(strength)

## Breathing, a faint sway, a head that drifts toward the fire, and a strumming phrase every few seconds.
func idle(delta: float) -> void:
	_t += delta
	if body == null:
		return
	var br := sin(_t * 1.5 + _phase)
	body.scale = Vector3(1.0 + 0.004 * br, 1.0 + 0.008 * br, 1.0 + 0.004 * br)
	body.rotation.z = 0.012 * sin(_t * 0.6 + _phase)
	body.rotation.x = 0.01 * sin(_t * 0.45 + _phase * 2.0)
	if head_node != null:
		head_node.rotation.y = 0.22 * sin(_t * 0.31 + _phase)
		head_node.rotation.x = 0.05 * sin(_t * 0.5 + _phase * 1.7) - 0.03
	if hat != null:
		hat.rotation.z = deg_to_rad(7.0) + 0.03 * sin(_t * 0.6 + _phase - 0.7)
	# strumming phrase: STROKES strokes 0.5 s apart, then a pause
	_next_stroke -= delta
	if _next_stroke <= 0.0:
		if _strokes_left <= 0:
			_strokes_left = STROKES
		strum(1.0 if _strokes_left == STROKES else 0.7)
		_strokes_left -= 1
		_next_stroke = 0.5 if _strokes_left > 0 else PHRASE_GAP
	_stroke_t = minf(_stroke_t + delta / 0.42, 1.0)
	if forearm_r != null:
		var dir := 1.0 if strum_count % 2 == 0 else -1.0
		forearm_r.rotation.x = deg_to_rad(8.0) * sin(_stroke_t * PI) * dir
		forearm_r.rotation.z = deg_to_rad(4.0) * sin(_stroke_t * PI) * dir
	if lute != null:
		lute.rotation.z = deg_to_rad(-62.0) + 0.012 * sin(_stroke_t * PI) * (1.0 if strum_count % 2 == 0 else -1.0)
