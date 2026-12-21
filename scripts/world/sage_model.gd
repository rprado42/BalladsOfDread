class_name SageModel
extends Node3D
## The Sage: an old, bearded wanderer in a long robe and a pointed hat, leaning
## on a gnarled staff. Built procedurally from swept tubes with smooth normals
## (see sweep()); no external art. Faces +Z, feet at y = 0, about 1.75 m to the
## shoulders and 2.4 m to the hat tip. Idle: slow breathing and a faint sway.

const ROBE := Color(0.17, 0.18, 0.25)
const CLOAK := Color(0.11, 0.12, 0.17)
const SKIN := Color(0.7, 0.58, 0.5)
const BEARD := Color(0.86, 0.85, 0.8)
const WOOD := Color(0.16, 0.1, 0.06)

var body: Node3D
var hat: Node3D
var staff_node: Node3D
var _t := 0.0
var _phase := 0.0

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

static func robe_mesh() -> ArrayMesh:
	# hem -> waist -> chest -> shoulders -> neck. Radius per height.
	var ys := [0.0, 0.05, 0.25, 0.5, 0.75, 0.98, 1.15, 1.3, 1.42, 1.5, 1.56, 1.6]
	var rs := [0.56, 0.54, 0.46, 0.38, 0.31, 0.27, 0.28, 0.3, 0.3, 0.2, 0.11, 0.095]
	var lean := func(y: float) -> float: return 0.1 * smoothstep(0.7, 1.5, y)  # stooped forward
	var pl := _vline(ys, rs, Callable(), lean)
	var folds := func(ang: float, t: float) -> float:
		var low := 1.0 - smoothstep(0.0, 0.55, t)
		return 1.0 + low * (0.07 * sin(ang * 7.0 + t * 4.0) + 0.035 * sin(ang * 13.0 - t * 6.0)) \
			+ 0.02 * sin(ang * 3.0 + t * 8.0)
	var sc := func(t: float) -> Vector2:
		var up := smoothstep(0.4, 0.72, t)
		return Vector2(lerpf(1.0, 0.78, up), lerpf(1.0, 1.28, up))  # N=z narrower, B=x wider at shoulders
	var tint := func(p: Vector3, _t: float) -> Color:
		var d := lerpf(0.55, 1.0, smoothstep(0.0, 0.7, p.y))  # soot/dirt toward the hem
		return Color(d, d, d)
	return sweep(pl[0], pl[1], 28, folds, sc, tint)

static func cloak_mesh() -> ArrayMesh:
	## A darker half-cloak draped over the shoulders and back.
	var ys := [0.45, 0.7, 0.95, 1.2, 1.38, 1.47, 1.53]
	var rs := [0.46, 0.4, 0.37, 0.37, 0.36, 0.26, 0.18]
	var lean := func(y: float) -> float: return -0.05 + 0.08 * smoothstep(0.7, 1.5, y)
	var pl := _vline(ys, rs, Callable(), lean)
	var folds := func(ang: float, t: float) -> float:
		return 1.0 + 0.06 * sin(ang * 5.0 + t * 3.0) * (1.0 - t * 0.5)
	var sc := func(t: float) -> Vector2: return Vector2(0.92, 1.18)
	return sweep(pl[0], pl[1], 24, folds, sc)

static func hat_mesh() -> ArrayMesh:
	## Wide brim + tall cone whose tip droops sideways and back. Origin at the head top.
	var ys := [-0.05, -0.02, 0.0, 0.03, 0.12, 0.3, 0.5, 0.7, 0.88, 1.0]
	var rs := [0.42, 0.37, 0.27, 0.19, 0.17, 0.14, 0.1, 0.065, 0.03, 0.006]
	var path := PackedVector3Array()
	var radii := PackedFloat32Array()
	for k in ys.size():
		var f := clampf((float(ys[k]) - 0.1) / 0.9, 0.0, 1.0)
		path.append(Vector3(0.22 * f * f, ys[k], -0.3 * f * f))
		radii.append(rs[k])
	var wave := func(ang: float, t: float) -> float:
		return 1.0 + 0.05 * sin(ang * 5.0 + 1.0) * (1.0 - smoothstep(0.1, 0.4, t))
	return sweep(path, radii, 24, wave)

static func beard_mesh() -> ArrayMesh:
	var ys := [0.0, -0.08, -0.2, -0.34, -0.48, -0.6, -0.68]
	var rs := [0.1, 0.12, 0.125, 0.105, 0.075, 0.04, 0.008]
	var path := PackedVector3Array()
	var radii := PackedFloat32Array()
	for k in ys.size():
		path.append(Vector3(0.0, ys[k], 0.0))
		radii.append(rs[k])
	var wave := func(ang: float, t: float) -> float:
		return 1.0 + 0.1 * sin(ang * 4.0 + t * 9.0) * t
	var sc := func(t: float) -> Vector2: return Vector2(0.55, 1.0)  # flat front-to-back
	return sweep(path, radii, 14, wave, sc)

static func limb_mesh(points: Array, radii: Array, segs := 10) -> ArrayMesh:
	var path := PackedVector3Array()
	var rr := PackedFloat32Array()
	for k in points.size():
		path.append(points[k])
		rr.append(radii[k])
	return sweep(path, rr, segs)

static func staff_mesh() -> ArrayMesh:
	var path := PackedVector3Array()
	var radii := PackedFloat32Array()
	var h := 2.15
	for k in 21:
		var t := float(k) / 20.0
		var y := t * h
		path.append(Vector3(0.03 * sin(t * 9.0) + 0.02 * sin(t * 23.0), y, 0.025 * sin(t * 7.0 + 1.0)))
		var knot := 0.012 * sin(t * 40.0)
		radii.append(0.035 + 0.012 * smoothstep(0.85, 1.0, t) + knot)
	var gnarl := func(ang: float, t: float) -> float:
		return 1.0 + 0.12 * sin(ang * 3.0 + t * 14.0)
	return sweep(path, radii, 9, gnarl)

static func staff_curl_mesh() -> ArrayMesh:
	## Curled crown of the staff: a hooked twig wrapping round a glowing orb.
	var path := PackedVector3Array()
	var radii := PackedFloat32Array()
	for k in 14:
		var t := float(k) / 13.0
		var ang := t * TAU * 0.8 + 3.8
		path.append(Vector3(cos(ang) * 0.11 * (0.4 + t), 2.12 + 0.12 * t + 0.06 * sin(t * 6.0), sin(ang) * 0.11 * (0.4 + t)))
		radii.append(0.03 - 0.02 * t)
	return sweep(path, radii, 7)

# ---------------------------------------------------------------- assembly

static func _mat(c: Color, rough := 1.0, vcol := false, rim := 0.9) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.vertex_color_use_as_albedo = vcol
	m.rim_enabled = true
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

func _ready() -> void:
	add_to_group("runtime_built")
	_phase = randf() * 6.0
	body = Node3D.new()
	body.name = "Body"
	add_child(body)
	var robe_mat := _mat(ROBE, 1.0, true)
	var cloak_mat := _mat(CLOAK)
	var skin_mat := _mat(SKIN, 0.85)
	var beard_mat := _mat(BEARD, 0.95)
	var wood_mat := _mat(WOOD, 0.9, false, 0.4)
	_mi("Robe", robe_mesh(), robe_mat, body)
	_mi("Cloak", cloak_mesh(), cloak_mat, body)
	# head
	var head := MeshInstance3D.new()
	head.name = "Head"
	var sm := SphereMesh.new()
	sm.radius = 0.115
	sm.height = 0.25
	sm.radial_segments = 16
	sm.rings = 10
	head.mesh = sm
	head.material_override = skin_mat
	head.position = Vector3(0, 1.7, 0.1)
	head.scale = Vector3(0.9, 1.05, 1.0)
	body.add_child(head)
	# nose, brow, eyes
	var nose := MeshInstance3D.new()
	nose.name = "Nose"
	var nm := SphereMesh.new()
	nm.radius = 0.028
	nm.height = 0.07
	nose.mesh = nm
	nose.material_override = skin_mat
	nose.position = Vector3(0, 1.675, 0.215)
	nose.scale = Vector3(0.9, 1.3, 1.4)
	body.add_child(nose)
	for sx in [-1.0, 1.0]:
		var brow := MeshInstance3D.new()
		brow.name = "Brow%s" % ("L" if sx < 0 else "R")
		var bm := SphereMesh.new()
		bm.radius = 0.03
		bm.height = 0.05
		brow.mesh = bm
		brow.material_override = beard_mat
		brow.position = Vector3(sx * 0.05, 1.725, 0.19)
		brow.scale = Vector3(1.6, 0.6, 1.0)
		brow.rotation.z = -sx * 0.25
		body.add_child(brow)
		var eye := MeshInstance3D.new()
		eye.name = "Eye%s" % ("L" if sx < 0 else "R")
		var em := SphereMesh.new()
		em.radius = 0.011
		em.height = 0.022
		eye.mesh = em
		var emat := StandardMaterial3D.new()
		emat.albedo_color = Color(0.9, 0.82, 0.55)
		emat.emission_enabled = true
		# keep eyes barely visible under the brim: a faint spark
		emat.emission = Color(0.9, 0.7, 0.3)
		emat.emission_energy_multiplier = 0.9
		eye.material_override = emat
		eye.position = Vector3(sx * 0.047, 1.7, 0.2)
		body.add_child(eye)
		# moustache
		var mo := MeshInstance3D.new()
		mo.name = "Moustache%s" % ("L" if sx < 0 else "R")
		var mm := SphereMesh.new()
		mm.radius = 0.04
		mm.height = 0.06
		mo.mesh = mm
		mo.material_override = beard_mat
		mo.position = Vector3(sx * 0.035, 1.635, 0.205)
		mo.scale = Vector3(1.4, 0.7, 0.8)
		mo.rotation.z = sx * 0.4
		body.add_child(mo)
	_mi("Beard", beard_mesh(), beard_mat, body, Vector3(0, 1.64, 0.15))
	# hat
	hat = Node3D.new()
	hat.name = "Hat"
	hat.position = Vector3(0, 1.8, 0.08)
	hat.rotation.x = deg_to_rad(8.0)  # brim tipped forward over the eyes
	body.add_child(hat)
	_mi("HatMesh", hat_mesh(), _mat(Color(0.16, 0.17, 0.24), 1.0), hat)
	# arms: a sleeve to the staff hand, the other opened toward the fire
	var arm_mat := robe_mat
	_mi("ArmStaff", limb_mesh([Vector3(0.3, 1.42, 0.04), Vector3(0.4, 1.28, 0.16), Vector3(0.44, 1.12, 0.26)], [0.075, 0.085, 0.105]), _mat(ROBE.lightened(0.04)), body)
	_mi("ArmOpen", limb_mesh([Vector3(-0.3, 1.42, 0.04), Vector3(-0.4, 1.25, 0.2), Vector3(-0.38, 1.17, 0.42)], [0.075, 0.085, 0.115]), _mat(ROBE.lightened(0.04)), body)
	for p in [Vector3(0.44, 1.07, 0.29), Vector3(-0.38, 1.13, 0.5)]:
		var hnd := MeshInstance3D.new()
		hnd.name = "Hand"
		var hm := SphereMesh.new()
		hm.radius = 0.045
		hm.height = 0.09
		hnd.mesh = hm
		hnd.material_override = skin_mat
		hnd.position = p
		hnd.scale = Vector3(0.8, 1.0, 1.2)
		body.add_child(hnd)
	# staff (not part of the breathing body)
	staff_node = Node3D.new()
	staff_node.name = "Staff"
	staff_node.position = Vector3(0.44, 0.0, 0.29)
	add_child(staff_node)
	_mi("StaffShaft", staff_mesh(), wood_mat, staff_node)
	_mi("StaffCurl", staff_curl_mesh(), wood_mat, staff_node)
	var orb := MeshInstance3D.new()
	orb.name = "StaffOrb"
	var om := SphereMesh.new()
	om.radius = 0.045
	om.height = 0.09
	om.radial_segments = 10
	om.rings = 6
	orb.mesh = om
	var omat := StandardMaterial3D.new()
	omat.albedo_color = Color(0.5, 0.7, 0.9)
	omat.emission_enabled = true
	omat.emission = Color(0.4, 0.65, 1.0)
	omat.emission_energy_multiplier = 1.4
	orb.material_override = omat
	orb.position = Vector3(0, 2.2, 0)
	staff_node.add_child(orb)
	var glow := OmniLight3D.new()
	glow.name = "OrbGlow"
	glow.light_color = Color(0.45, 0.65, 1.0)
	glow.light_energy = 0.35
	glow.omni_range = 2.5
	glow.position = Vector3(0, 2.2, 0.05)
	staff_node.add_child(glow)

func _process(delta: float) -> void:
	idle(delta)

## Breathing and a faint sway; the hat lags behind the body.
func idle(delta: float) -> void:
	_t += delta
	if body == null:
		return
	var br := sin(_t * 1.5 + _phase)
	body.scale = Vector3(1.0 + 0.004 * br, 1.0 + 0.008 * br, 1.0 + 0.004 * br)
	body.rotation.z = 0.012 * sin(_t * 0.6 + _phase)
	body.rotation.x = 0.01 * sin(_t * 0.45 + _phase * 2.0)
	hat.rotation.z = 0.03 * sin(_t * 0.6 + _phase - 0.7)
