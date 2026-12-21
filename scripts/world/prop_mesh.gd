class_name PropMesh
extends RefCounted
## Tiny procedural low-poly mesh builder for the hand-made props (see PropModels).
## Geometry is grouped by texture "slot" (one ArrayMesh surface per slot). Every triangle is auto-oriented
## against a normal hint, so primitives never come out inside-out. Flat shading (hard facets) is the default
## for the PS1 look; smooth normals are opt-in per primitive.

var _d := {}
var _xf := Transform3D.IDENTITY
var _stack: Array[Transform3D] = []

static func xf(pos := Vector3.ZERO, rot_deg := Vector3.ZERO, scl := Vector3.ONE) -> Transform3D:
	var b := Basis.from_euler(Vector3(deg_to_rad(rot_deg.x), deg_to_rad(rot_deg.y), deg_to_rad(rot_deg.z)))
	return Transform3D(b.scaled(scl), pos)

## Basis whose +Y axis points along `dir`.
static func basis_y(dir: Vector3) -> Basis:
	var d := dir.normalized()
	if d.is_equal_approx(Vector3.UP):
		return Basis.IDENTITY
	if d.is_equal_approx(Vector3.DOWN):
		return Basis(Vector3.RIGHT, PI)
	var axis := Vector3.UP.cross(d).normalized()
	return Basis(axis, Vector3.UP.angle_to(d))

func push(t: Transform3D) -> PropMesh:
	_stack.append(_xf)
	_xf = _xf * t
	return self

func at(pos := Vector3.ZERO, rot_deg := Vector3.ZERO, scl := Vector3.ONE) -> PropMesh:
	return push(xf(pos, rot_deg, scl))

func pop() -> PropMesh:
	_xf = _stack.pop_back()
	return self

func _slot(s: StringName) -> Dictionary:
	if not _d.has(s):
		_d[s] = {"v": PackedVector3Array(), "n": PackedVector3Array(), "uv": PackedVector2Array()}
	return _d[s]

func slots() -> Array:
	return _d.keys()

func triangle_count() -> int:
	var c := 0
	for s in _d:
		c += _d[s].v.size() / 3
	return c

func bounds() -> AABB:
	var bb := AABB()
	var first := true
	for s in _d:
		for v in _d[s].v:
			if first:
				bb = AABB(v, Vector3.ZERO)
				first = false
			else:
				bb = bb.expand(v)
	return bb

## One triangle. `n` = 3 normals (smooth) or empty (flat). `hint` orients the face when n is empty.
func tri(s: StringName, a: Vector3, b: Vector3, c: Vector3, uv: Array, n: Array = [], hint := Vector3.ZERO) -> void:
	a = _xf * a
	b = _xf * b
	c = _xf * c
	var g := (b - a).cross(c - a)
	if g.length_squared() < 1e-14:
		return
	var nb := _xf.basis.inverse().transposed()
	var nn: Array = []
	var h := nb * hint if hint != Vector3.ZERO else Vector3.ZERO
	if n.size() == 3:
		for k in 3:
			nn.append((nb * (n[k] as Vector3)).normalized())
		h = nn[0] + nn[1] + nn[2]
	# Godot front faces are clockwise: the visible side faces -g.
	var flip := h != Vector3.ZERO and (-g).dot(h) < 0.0
	var uvs: Array = uv.duplicate()
	if flip:
		var t := b
		b = c
		c = t
		var tu: Vector2 = uvs[1]
		uvs[1] = uvs[2]
		uvs[2] = tu
		if nn.size() == 3:
			var tn: Vector3 = nn[1]
			nn[1] = nn[2]
			nn[2] = tn
		g = -g
	var d: Dictionary = _slot(s)
	if nn.is_empty():
		var fn := (-g).normalized()
		nn = [fn, fn, fn]
	d.v.append_array([a, b, c])
	d.n.append_array(nn)
	d.uv.append_array(uvs)

func quad(s: StringName, p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, uv: Array, hint := Vector3.ZERO) -> void:
	tri(s, p0, p1, p2, [uv[0], uv[1], uv[2]], [], hint)
	tri(s, p0, p2, p3, [uv[0], uv[2], uv[3]], [], hint)

# ---------------------------------------------------------------- primitives

const _FACES := [
	["+x", [Vector3i(1, -1, -1), Vector3i(1, -1, 1), Vector3i(1, 1, 1), Vector3i(1, 1, -1)], Vector3.RIGHT],
	["-x", [Vector3i(-1, -1, 1), Vector3i(-1, -1, -1), Vector3i(-1, 1, -1), Vector3i(-1, 1, 1)], Vector3.LEFT],
	["+z", [Vector3i(-1, -1, 1), Vector3i(1, -1, 1), Vector3i(1, 1, 1), Vector3i(-1, 1, 1)], Vector3.BACK],
	["-z", [Vector3i(1, -1, -1), Vector3i(-1, -1, -1), Vector3i(-1, 1, -1), Vector3i(1, 1, -1)], Vector3.FORWARD],
	["+y", [Vector3i(-1, 1, 1), Vector3i(1, 1, 1), Vector3i(1, 1, -1), Vector3i(-1, 1, -1)], Vector3.UP],
	["-y", [Vector3i(-1, -1, -1), Vector3i(1, -1, -1), Vector3i(1, -1, 1), Vector3i(-1, -1, 1)], Vector3.DOWN],
]

## Axis-aligned (in local space) box / frustum. `top` scales the top face (x, z). `faces` maps "+z" etc.
## to another slot that then covers the whole face with UV 0..1 (decals, carved fronts).
func box(s: StringName, size: Vector3, center := Vector3.ZERO, tile := 0.5, top := Vector2.ONE, faces := {}) -> void:
	var h := size * 0.5
	for f in _FACES:
		var cs: Array = f[1]
		var p: Array = []
		for c in cs:
			var k := top if c.y > 0 else Vector2.ONE
			p.append(center + Vector3(c.x * h.x * k.x, c.y * h.y, c.z * h.z * k.y))
		var w := size.x
		var hh := size.y
		match f[0]:
			"+x", "-x":
				w = size.z
			"+y", "-y":
				hh = size.z
		var slot := s
		var uv: Array
		if faces.has(f[0]):
			slot = faces[f[0]]
			uv = [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)]
		else:
			uv = [Vector2(0, hh / tile), Vector2(w / tile, hh / tile), Vector2(w / tile, 0), Vector2(0, 0)]
		quad(slot, p[0], p[1], p[2], p[3], uv, f[2])

## Surface of revolution around local Y. profile = (radius, y) points bottom to top.
## `pslots` optionally gives a slot per profile segment; slots ending in "_end" are mapped as planar discs.
## `urep` fixes how often the texture wraps around (0 = from circumference / tile).
func lathe(s: StringName, profile: PackedVector2Array, segs := 10, smooth := false, tile := 0.5, squash := Vector2.ONE,
		jitter := 0.0, seed := 1, pslots: Array = [], phase := 0.0, urep := 0) -> void:
	var rows := profile.size()
	var rmax := 0.001
	for pt in profile:
		rmax = maxf(rmax, pt.x)
	var rep := urep if urep > 0 else maxi(1, int(round(TAU * rmax / tile)))
	var pos: Array = []
	var nor: Array = []
	var vlen: Array = [0.0]
	for i in rows:
		if i > 0:
			vlen.append(vlen[i - 1] + (profile[i] - profile[i - 1]).length())
	for i in rows:
		var pr: Vector2 = profile[i]
		var tan2 := (profile[mini(i + 1, rows - 1)] - profile[maxi(i - 1, 0)])
		var n2 := Vector2(tan2.y, -tan2.x).normalized() if tan2.length() > 1e-6 else Vector2.RIGHT
		var rowp: Array = []
		var rown: Array = []
		for j in segs + 1:
			var ang := TAU * (float(j % segs) + phase) / float(segs)
			var k := 1.0
			if jitter > 0.0:
				k += jitter * (_hash(i * 31 + (j % segs) * 7 + seed) - 0.5) * 2.0
			rowp.append(Vector3(pr.x * k * cos(ang) * squash.x, pr.y, pr.x * k * sin(ang) * squash.y))
			rown.append(Vector3(n2.x * cos(ang) / squash.x, n2.y, n2.x * sin(ang) / squash.y).normalized())
		pos.append(rowp)
		nor.append(rown)
	for i in rows - 1:
		var sl := s
		if i < pslots.size():
			sl = pslots[i]
		var planar := str(sl).ends_with("_end")
		for j in segs:
			var a: Vector3 = pos[i][j]
			var b: Vector3 = pos[i][j + 1]
			var c: Vector3 = pos[i + 1][j + 1]
			var d: Vector3 = pos[i + 1][j]
			var u0 := float(j) / segs * rep
			var u1 := float(j + 1) / segs * rep
			var v0: float = vlen[i] / tile
			var v1: float = vlen[i + 1] / tile
			var ua := Vector2(u0, v0)
			var ub := Vector2(u1, v0)
			var uc := Vector2(u1, v1)
			var ud := Vector2(u0, v1)
			if planar:
				var rr := maxf(rmax, 0.001) * 2.0
				ua = Vector2(0.5 + a.x / rr, 0.5 + a.z / rr)
				ub = Vector2(0.5 + b.x / rr, 0.5 + b.z / rr)
				uc = Vector2(0.5 + c.x / rr, 0.5 + c.z / rr)
				ud = Vector2(0.5 + d.x / rr, 0.5 + d.z / rr)
			var hint: Vector3 = (nor[i][j] + nor[i][j + 1] + nor[i + 1][j + 1] + nor[i + 1][j])
			if smooth:
				tri(sl, a, b, c, [ua, ub, uc], [nor[i][j], nor[i][j + 1], nor[i + 1][j + 1]])
				tri(sl, a, c, d, [ua, uc, ud], [nor[i][j], nor[i + 1][j + 1], nor[i + 1][j]])
			else:
				tri(sl, a, b, c, [ua, ub, uc], [], hint)
				tri(sl, a, c, d, [ua, uc, ud], [], hint)

## Cylinder / cone between two points. `cap` slot (e.g. "log_end") closes both ends when non-empty.
func tube(s: StringName, a: Vector3, b: Vector3, r0: float, r1: float, segs := 8, cap: StringName = &"", smooth := false,
		tile := 0.5, jitter := 0.0, seed := 1) -> void:
	var dir := b - a
	var len := dir.length()
	if len < 1e-6:
		return
	push(Transform3D(basis_y(dir), a))
	var prof := PackedVector2Array([Vector2(0, 0), Vector2(r0, 0), Vector2(r1, len), Vector2(0, len)])
	var ps: Array = [cap if cap != &"" else s, s, cap if cap != &"" else s]
	lathe(s, prof, segs, smooth, tile, Vector2.ONE, jitter, seed, ps)
	pop()

## Simple polygon (CCW in XY) extruded along Z (centred). Caps are triangulated, so concave outlines work.
func extrude(s: StringName, poly: PackedVector2Array, thick: float, tile := 0.5, center := Vector3.ZERO, cap: StringName = &"") -> void:
	var n := poly.size()
	var hz := thick * 0.5
	var cs := cap if cap != &"" else s
	for i in n:
		var p := poly[i]
		var q := poly[(i + 1) % n]
		var e := q - p
		var nrm := Vector3(e.y, -e.x, 0).normalized()
		var len := e.length()
		quad(s, center + Vector3(p.x, p.y, -hz), center + Vector3(q.x, q.y, -hz), center + Vector3(q.x, q.y, hz),
				center + Vector3(p.x, p.y, hz), [Vector2(0, 0), Vector2(len / tile, 0), Vector2(len / tile, thick / tile), Vector2(0, thick / tile)], nrm)
	var idx := Geometry2D.triangulate_polygon(poly)
	for k in range(0, idx.size(), 3):
		var pa := poly[idx[k]]
		var pb := poly[idx[k + 1]]
		var pc := poly[idx[k + 2]]
		for side in [1.0, -1.0]:
			tri(cs, center + Vector3(pa.x, pa.y, hz * side), center + Vector3(pb.x, pb.y, hz * side), center + Vector3(pc.x, pc.y, hz * side),
					[pa / tile * 0.5 + Vector2(0.5, 0.5), pb / tile * 0.5 + Vector2(0.5, 0.5), pc / tile * 0.5 + Vector2(0.5, 0.5)], [], Vector3(0, 0, side))

## Closed 2D section swept along a path (planar paths: `axis` is the fixed binormal).
## section is in (N, B) coordinates, CCW. closed=true loops the path (rings, rope).
func sweep(s: StringName, path: PackedVector3Array, section: PackedVector2Array, axis := Vector3.UP, closed := false,
		smooth := false, tile := 0.5, caps := true) -> void:
	var np := path.size()
	var ns := section.size()
	var frames: Array = []
	for i in np:
		var prev := path[(i - 1 + np) % np] if closed else path[maxi(i - 1, 0)]
		var nxt := path[(i + 1) % np] if closed else path[mini(i + 1, np - 1)]
		var t := (nxt - prev).normalized()
		var nn := axis.cross(t).normalized()
		frames.append([t, nn])
	var area := 0.0
	for k in ns:
		var p0 := section[k]
		var p1 := section[(k + 1) % ns]
		area += p0.x * p1.y - p1.x * p0.y
	var sgn := 1.0 if area >= 0.0 else -1.0
	var perim: Array = [0.0]
	for k in ns:
		perim.append(perim[k] + (section[(k + 1) % ns] - section[k]).length())
	var seg_count := np if closed else np - 1
	var plen: Array = [0.0]
	for i in np:
		plen.append(plen[i] + (path[(i + 1) % np] - path[i]).length())
	var ring: Array = []
	for i in np:
		var r: Array = []
		for k in ns:
			r.append(path[i] + frames[i][1] * section[k].x + axis * section[k].y)
		ring.append(r)
	for i in seg_count:
		var i2 := (i + 1) % np
		for k in ns:
			var k2 := (k + 1) % ns
			var a: Vector3 = ring[i][k]
			var b: Vector3 = ring[i][k2]
			var c: Vector3 = ring[i2][k2]
			var d: Vector3 = ring[i2][k]
			var uu0: float = plen[i] / tile
			var uu1: float = plen[i + 1] / tile
			var vv0: float = perim[k] / tile
			var vv1: float = perim[k + 1] / tile
			var uvs := [Vector2(uu0, vv0), Vector2(uu0, vv1), Vector2(uu1, vv1), Vector2(uu1, vv0)]
			if smooth:
				var na := _sec_normal(section, k, sgn, frames[i][1], axis)
				var nb2 := _sec_normal(section, k2, sgn, frames[i][1], axis)
				var nc := _sec_normal(section, k2, sgn, frames[i2][1], axis)
				var nd := _sec_normal(section, k, sgn, frames[i2][1], axis)
				tri(s, a, b, c, [uvs[0], uvs[1], uvs[2]], [na, nb2, nc])
				tri(s, a, c, d, [uvs[0], uvs[2], uvs[3]], [na, nc, nd])
			else:
				var e := section[k2] - section[k]
				var n2 := Vector2(e.y, -e.x).normalized() * sgn
				var hint: Vector3 = frames[i][1] * n2.x + axis * n2.y
				quad(s, a, b, c, d, uvs, hint)
	if caps and not closed:
		for end in 2:
			var idx := 0 if end == 0 else np - 1
			var cen := path[idx]
			var hint: Vector3 = -frames[idx][0] if end == 0 else frames[idx][0]
			for k in ns:
				var k2 := (k + 1) % ns
				tri(s, cen, ring[idx][k], ring[idx][k2], [Vector2(0.5, 0.5), Vector2(0.5 + section[k].x / tile, 0.5 + section[k].y / tile),
						Vector2(0.5 + section[k2].x / tile, 0.5 + section[k2].y / tile)], [], hint)

func _sec_normal(section: PackedVector2Array, k: int, sgn: float, n_axis: Vector3, axis: Vector3) -> Vector3:
	var ns := section.size()
	var e := section[(k + 1) % ns] - section[(k - 1 + ns) % ns]
	var n2 := Vector2(e.y, -e.x).normalized() * sgn
	return n_axis * n2.x + axis * n2.y

static func circle_section(r: float, n := 6) -> PackedVector2Array:
	var p := PackedVector2Array()
	for k in n:
		var a := TAU * k / n
		p.append(Vector2(cos(a), sin(a)) * r)
	return p

static func rect_section(w: float, h: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(-w / 2, -h / 2), Vector2(w / 2, -h / 2), Vector2(w / 2, h / 2), Vector2(-w / 2, h / 2)])

## Torus-like ring (rope loop, iron ring): radius R around `axis` (a direction) at `center`.
func ring(s: StringName, center: Vector3, axis: Vector3, big_r: float, small_r: float, segs := 12, rsegs := 5, squash := Vector2.ONE) -> void:
	push(Transform3D(basis_y(axis), center))
	var path := PackedVector3Array()
	for k in segs:
		var a := TAU * k / segs
		path.append(Vector3(cos(a) * big_r * squash.x, 0, sin(a) * big_r * squash.y))
	sweep(s, path, circle_section(small_r, rsegs), Vector3.UP, true, true, 0.2)
	pop()

## Regular grid of points (rows x cols), double-sided: cloth, paper, banners.
func grid(s: StringName, pts: Array, tile := 0.5, two_sided := true) -> void:
	var rows := pts.size()
	var cols: int = (pts[0] as Array).size()
	for i in rows - 1:
		for j in cols - 1:
			var a: Vector3 = pts[i][j]
			var b: Vector3 = pts[i][j + 1]
			var c: Vector3 = pts[i + 1][j + 1]
			var d: Vector3 = pts[i + 1][j]
			var uv := [Vector2(j, i) * (1.0 / tile) * 0.1, Vector2(j + 1, i) * (1.0 / tile) * 0.1,
					Vector2(j + 1, i + 1) * (1.0 / tile) * 0.1, Vector2(j, i + 1) * (1.0 / tile) * 0.1]
			var nrm := ((b - a).cross(d - a)).normalized()
			quad(s, a, b, c, d, uv, nrm)
			if two_sided:
				quad(s, a, b, c, d, uv, -nrm)

static func _hash(i: int) -> float:
	var x := sin(float(i) * 12.9898) * 43758.5453
	return x - floor(x)

# ---------------------------------------------------------------- output

func build(material_for: Callable) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	var keys := _d.keys()
	keys.sort()
	for s in keys:
		var dd: Dictionary = _d[s]
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = dd.v
		arr[Mesh.ARRAY_NORMAL] = dd.n
		arr[Mesh.ARRAY_TEX_UV] = dd.uv
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		var idx := mesh.get_surface_count() - 1
		mesh.surface_set_name(idx, str(s))
		if material_for.is_valid():
			mesh.surface_set_material(idx, material_for.call(s))
	return mesh
