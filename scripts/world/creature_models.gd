class_name CreatureModels
extends RefCounted
## Articulated low-poly creature parts: the Strigoi's thralls (3 village-role variants) and the Strigoi himself.
## Every part is its own mesh with the ORIGIN AT ITS JOINT so CreatureRig can pose it (see creature_rig.gd).
## Creatures face -Z (Godot forward), stand on y = 0 when the rig is in its rest pose, built with PropMesh.
## Baked by tools/build_props.gd (ids below are part of PropModels.all_ids()).

const VARIANTS: Array[StringName] = [&"farmer", &"miller", &"acolyte"]
const THRALL_PARTS: Array[StringName] = [&"torso", &"head", &"uarm_l", &"uarm_r"]  # per variant
const THRALL_SHARED: Array[StringName] = [&"jaw", &"farm_l", &"farm_r", &"thigh_l", &"thigh_r", &"shin_l", &"shin_r"]
const STRIGOI_PARTS: Array[StringName] = [&"torso", &"head", &"jaw", &"uarm_l", &"uarm_r", &"farm_l", &"farm_r", &"thigh_l", &"thigh_r", &"shin_l", &"shin_r", &"cloak"]

## Head shells: piecewise radius profile (y, half-width), feature strengths, positions. The same table drives the
## geometry here and the face painting in CreatureTextures.
const HEAD_THRALL := {
	"top": 0.23, "bot": 0.025, "sx": 0.95, "sz": 1.12,
	"eye_th": 0.42, "eye_y": 0.12, "nose_y": 0.075, "brow_y": 0.15,
	"socket": 0.024, "hollow": 0.015, "nose": 0.03, "brow": 0.012, "cheekbone": 0.008,
	"r": [[0.23, 0.0], [0.215, 0.045], [0.19, 0.075], [0.15, 0.087], [0.1, 0.085], [0.06, 0.077], [0.025, 0.068]],
	"fang": 0.034,
}
const HEAD_STRIGOI := {
	"top": 0.27, "bot": 0.03, "sx": 0.86, "sz": 1.18,
	"eye_th": 0.36, "eye_y": 0.14, "nose_y": 0.085, "brow_y": 0.17,
	"socket": 0.026, "hollow": 0.02, "nose": 0.04, "brow": 0.016, "cheekbone": 0.012,
	"r": [[0.27, 0.0], [0.255, 0.04], [0.225, 0.07], [0.18, 0.082], [0.12, 0.08], [0.07, 0.07], [0.03, 0.058]],
	"fang": 0.052,
}
const FACE_THETAS: Array[float] = [-3.14159, -2.4, -1.8, -1.35, -1.05, -0.82, -0.62, -0.45, -0.3, -0.15, 0.0, 0.15, 0.3, 0.45, 0.62, 0.82, 1.05, 1.35, 1.8, 2.4, 3.14159]
const FACE_YS: Array[float] = [1.0, 0.93, 0.83, 0.74, 0.66, 0.58, 0.5, 0.42, 0.34, 0.26, 0.17, 0.08, 0.0]  # fraction top..bot

static func all_ids() -> Array[StringName]:
	var out: Array[StringName] = []
	for v in VARIANTS:
		for p in THRALL_PARTS:
			out.append(StringName("thrall_%s_%s" % [v, p]))
	for p in THRALL_SHARED:
		out.append(StringName("thrall_" + str(p)))
	for p in STRIGOI_PARTS:
		out.append(StringName("strigoi_" + str(p)))
	return out

static func is_creature_id(id: StringName) -> bool:
	return str(id).begins_with("thrall_") or str(id).begins_with("strigoi_")

static func build(id: StringName, m: PropMesh) -> void:
	var s := str(id)
	if s.begins_with("thrall_"):
		var rest := s.substr(7)
		for v in VARIANTS:
			if rest.begins_with(str(v) + "_"):
				var part := rest.substr(str(v).length() + 1)
				match part:
					"torso": _thrall_torso(m, v)
					"head": _thrall_head(m, v)
					"uarm_l": _thrall_uarm(m, v, -1.0)
					"uarm_r": _thrall_uarm(m, v, 1.0)
				return
		match rest:
			"jaw": _jaw(m, HEAD_THRALL, &"skin_t", &"thrall_skin")
			"farm_l": _forearm(m, -1.0, false)
			"farm_r": _forearm(m, 1.0, false)
			"thigh_l": _thigh(m, -1.0, false)
			"thigh_r": _thigh(m, 1.0, false)
			"shin_l": _shin(m, -1.0, false)
			"shin_r": _shin(m, 1.0, false)
	elif s.begins_with("strigoi_"):
		match s.substr(8):
			"torso": _strigoi_torso(m)
			"head": _strigoi_head(m)
			"jaw": _jaw(m, HEAD_STRIGOI, &"skin_s", &"strigoi_skin")
			"uarm_l": _strigoi_uarm(m, -1.0)
			"uarm_r": _strigoi_uarm(m, 1.0)
			"farm_l": _forearm(m, -1.0, true)
			"farm_r": _forearm(m, 1.0, true)
			"thigh_l": _thigh(m, -1.0, true)
			"thigh_r": _thigh(m, 1.0, true)
			"shin_l": _shin(m, -1.0, true)
			"shin_r": _shin(m, 1.0, true)
			"cloak": _cloak(m)

# ---------------------------------------------------------------- head shells

static func _head_r(y: float, p: Dictionary) -> float:
	var rows: Array = p.r
	if y >= rows[0][0]:
		return rows[0][1]
	for i in rows.size() - 1:
		var a: Array = rows[i]
		var b: Array = rows[i + 1]
		if y <= a[0] and y >= b[0]:
			return lerpf(b[1], a[1], (y - b[0]) / (a[0] - b[0]))
	return rows[rows.size() - 1][1]

static func _disp(th: float, y: float, p: Dictionary) -> float:
	var d := 0.0
	for s in [-1.0, 1.0]:
		var dth: float = th - s * float(p.eye_th)
		var dy: float = y - float(p.eye_y)
		d -= float(p.socket) * exp(-(dth * dth / 0.036 + dy * dy / 0.00085))
		var ch: float = th - s * (float(p.eye_th) + 0.42)
		var cy: float = y - (float(p.eye_y) - 0.05)
		d -= float(p.hollow) * exp(-(ch * ch / 0.05 + cy * cy / 0.0016))
		var cb: float = th - s * (float(p.eye_th) + 0.2)
		var cby: float = y - (float(p.eye_y) - 0.02)
		d += float(p.cheekbone) * exp(-(cb * cb / 0.02 + cby * cby / 0.0009))
	var ny: float = y - (float(p.nose_y) + 0.022)
	d += float(p.nose) * exp(-(th * th / 0.007 + ny * ny / 0.0014))
	var by: float = y - float(p.brow_y)
	d += float(p.brow) * exp(-(by * by / 0.0004 + th * th / 0.35))
	return d

## A patch of the head surface: rows from `y_hi` to `y_lo`, angles th_lo..th_hi (0 = straight ahead, -Z).
## uv_mode "face": u = angle around, v = crown..lip (matches CreatureTextures). `feat` = facial relief.
static func _shell(m: PropMesh, slot: StringName, p: Dictionary, y_hi: float, y_lo: float, offset: float, feat: bool,
		th_lo := -PI, th_hi := PI, center_y := 0.11, vref := 0.0) -> void:
	var top: float = p.top
	var bot: float = p.bot
	var rng_y := vref if vref > 0.0 else (top - bot)
	var ys: Array[float] = []
	for f in FACE_YS:
		var y := lerpf(y_lo, y_hi, f)
		ys.append(y)
	var ths: Array[float] = []
	for t in FACE_THETAS:
		if t >= th_lo - 0.001 and t <= th_hi + 0.001:
			ths.append(t)
	var pts: Array = []
	for y in ys:
		var row: Array = []
		for th in ths:
			var r := maxf(_head_r(y, p) + offset, 0.0)
			if feat:
				r += _disp(th, y, p)
			row.append(Vector3(sin(th) * r * float(p.sx), y, -cos(th) * r * float(p.sz)))
		pts.append(row)
	for i in ys.size() - 1:
		for j in ths.size() - 1:
			var a: Vector3 = pts[i][j]
			var b: Vector3 = pts[i][j + 1]
			var c: Vector3 = pts[i + 1][j + 1]
			var d: Vector3 = pts[i + 1][j]
			var u0 := (ths[j] + PI) / TAU
			var u1 := (ths[j + 1] + PI) / TAU
			var v0 := (top - ys[i]) / rng_y
			var v1 := (top - ys[i + 1]) / rng_y
			var hint := (a + b + c + d) * 0.25 - Vector3(0, center_y, 0)
			hint.y *= 0.5
			m.quad(slot, a, b, c, d, [Vector2(u0, v0), Vector2(u1, v0), Vector2(u1, v1), Vector2(u0, v1)], hint)

static func _teeth(m: PropMesh, p: Dictionary, upper: bool, y0: float) -> void:
	var r := _head_r(y0, p)
	var sgn := -1.0 if upper else 1.0
	for k in 9:
		var th := lerpf(-0.42, 0.42, k / 8.0)
		var pos := Vector3(sin(th) * (r - 0.004) * float(p.sx), y0, -cos(th) * (r - 0.004) * float(p.sz))
		var fang := absf(absf(th) - 0.21) < 0.06
		var len := float(p.fang) if fang else 0.012
		var rad := 0.0065 if fang else 0.0058
		m.tube(&"fang", pos, pos + Vector3(0, sgn * len, -0.002), rad, 0.0012 if fang else 0.004, 4)

## Lower face: its origin is the jaw hinge so rotation.x opens the mouth.
static func _jaw(m: PropMesh, p: Dictionary, _tag: StringName, skin: StringName) -> void:
	var hinge := Vector3(0, float(p.bot) + 0.02, 0.072)
	m.at(-hinge)
	var jp := {"top": p.bot, "bot": float(p.bot) - 0.065, "sx": p.sx, "sz": float(p.sz) * 1.06, "eye_th": 9.0, "eye_y": 9.0, "nose_y": 9.0, "brow_y": 9.0,
		"socket": 0.0, "hollow": 0.0, "nose": 0.0, "brow": 0.0, "cheekbone": 0.0,
		"fang": float(p.fang) * 0.6, "r": [[float(p.bot) + 0.002, _head_r(float(p.bot), p) - 0.002], [float(p.bot) - 0.02, _head_r(float(p.bot), p) * 0.85],
			[float(p.bot) - 0.045, _head_r(float(p.bot), p) * 0.55], [float(p.bot) - 0.065, _head_r(float(p.bot), p) * 0.3]]}
	_shell(m, skin, jp, float(p.bot) + 0.002, float(p.bot) - 0.065, 0.0, false, -PI, PI, float(p.bot), 0.07)
	# chin point and floor of the mouth
	m.box(&"thrall_mouth", Vector3(0.09, 0.004, 0.11), Vector3(0, float(p.bot) - 0.003, 0.0), 0.2)
	m.box(&"thrall_mouth", Vector3(0.04, 0.012, 0.06), Vector3(0, float(p.bot) + 0.002, 0.0), 0.2)  # tongue
	_teeth(m, jp, false, float(p.bot) + 0.0)
	m.pop()

# ---------------------------------------------------------------- thrall head

static func _thrall_head(m: PropMesh, v: StringName) -> void:
	var p := HEAD_THRALL
	_shell(m, &"thrall_face", p, p.top, p.bot, 0.0, true)
	m.box(&"thrall_mouth", Vector3(0.1, 0.004, 0.12), Vector3(0, float(p.bot) + 0.001, 0.0), 0.2)  # mouth ceiling
	_teeth(m, p, true, float(p.bot))
	m.tube(&"thrall_skin", Vector3(0, -0.05, 0.015), Vector3(0, 0.05, 0.0), 0.04, 0.036, 6, &"", false, 0.2)  # neck
	for s in [-1.0, 1.0]:  # ears
		m.tube(&"thrall_skin", Vector3(s * 0.082, 0.11, 0.03), Vector3(s * 0.108, 0.125, 0.02), 0.014, 0.004, 4)
	match v:
		&"farmer":  # matted lank hair, thin on top
			_shell(m, &"thrall_hair", p, 0.235, 0.17, 0.009, false)
			_shell(m, &"thrall_hair", p, 0.17, 0.02, 0.011, false, 1.0, PI)
			_shell(m, &"thrall_hair", p, 0.17, 0.02, 0.011, false, -PI, -1.0)
			for k in 9:
				var th := lerpf(1.2, PI, k / 8.0) * (1.0 if k % 2 == 0 else -1.0)
				var pos := Vector3(sin(th) * 0.09, 0.12, -cos(th) * 0.1)
				m.tube(&"thrall_hair", pos, pos + Vector3(sin(th) * 0.012, -0.17 - 0.03 * (k % 3), 0.012), 0.012, 0.003, 4)
		&"miller":  # balding, grey side tufts
			for s in [-1.0, 1.0]:
				_shell(m, &"thrall_hair", p, 0.14, 0.04, 0.01, false, 0.95 if s > 0 else -PI, PI if s > 0 else -0.95)
			_shell(m, &"thrall_hair", p, 0.12, 0.03, 0.011, false, 2.0, PI)
			_shell(m, &"thrall_hair", p, 0.12, 0.03, 0.011, false, -PI, -2.0)
		&"acolyte":  # tonsure: ring of hair, bare scarred crown
			_shell(m, &"thrall_hair", p, 0.15, 0.04, 0.009, false, 1.25, PI)
			_shell(m, &"thrall_hair", p, 0.15, 0.04, 0.009, false, -PI, -1.25)
			for k in 4:
				var pos2 := Vector3(0.0, 0.222, -0.015 + k * 0.012)
				m.box(&"thrall_mouth", Vector3(0.05, 0.004, 0.006), pos2, 0.1)  # scars on the bare scalp

# ---------------------------------------------------------------- thrall torso

static func _hanging_rags(m: PropMesh, slot: StringName, y: float, radius: float, count: int, length: float, sz: float, seed: int) -> void:
	for k in count:
		var a := TAU * (k + 0.5) / count
		var l := length * (0.6 + 0.6 * PropMesh._hash(seed + k))
		var w := TAU * radius / count * 0.8
		var c := Vector3(sin(a) * radius, y, -cos(a) * radius * sz)
		var n := Vector3(sin(a), 0, -cos(a) * sz).normalized()
		var tg := Vector3(n.z, 0, -n.x)
		var pts: Array = []
		for i in 3:
			var row: Array = []
			var t := float(i) / 2.0
			for j in 2:
				row.append(c + tg * (j - 0.5) * w * (1.0 - 0.35 * t) - Vector3(0, t * l, 0) + n * (0.012 + 0.018 * t) + tg * 0.01 * sin(k + i))
			pts.append(row)
		m.grid(slot, pts, 0.5, true)

static func _thrall_torso(m: PropMesh, v: StringName) -> void:
	var cloth: StringName = &"thrall_farmer"
	var hem := -0.2
	match v:
		&"miller": cloth = &"thrall_miller"
		&"acolyte":
			cloth = &"thrall_acolyte"
			hem = -0.62
	var prof := PackedVector2Array([Vector2(0.0, hem)])
	if v == &"acolyte":
		prof.append_array(PackedVector2Array([Vector2(0.3, hem), Vector2(0.27, -0.4), Vector2(0.22, -0.18), Vector2(0.17, 0.05)]))
	else:
		prof.append_array(PackedVector2Array([Vector2(0.21, hem), Vector2(0.2, -0.08), Vector2(0.15, 0.05)]))
	prof.append_array(PackedVector2Array([Vector2(0.16, 0.2), Vector2(0.185, 0.38), Vector2(0.2, 0.49), Vector2(0.11, 0.57), Vector2(0.055, 0.6), Vector2(0.0, 0.6)]))
	# the open end of the hem is a lathe cap pointing down: keep it, it hides the hips from below
	m.lathe(cloth, prof, 12, false, 0.34, Vector2(1.0, 0.64), 0.05, 31)
	# chest torn open: bare ashen skin and ribs showing through the tunic
	m.box(&"thrall_skin", Vector3(0.07, 0.16, 0.012), Vector3(0, 0.43, -0.125), 0.2, Vector2(0.8, 1.0))
	m.tube(&"thrall_skin", Vector3(0, 0.5, 0.01), Vector3(0, 0.62, 0.0), 0.05, 0.04, 6, &"", false, 0.2)  # neck base
	# rope belt, hanging end and a few tatters
	m.ring(&"rope", Vector3(0, 0.05, 0), Vector3.UP, 0.185, 0.016, 14, 4, Vector2(1.0, 0.66))
	m.tube(&"rope", Vector3(0.1, 0.05, -0.12), Vector3(0.12, -0.2, -0.13), 0.013, 0.01, 4)
	m.tube(&"rope", Vector3(0.12, -0.2, -0.13), Vector3(0.13, -0.28, -0.12), 0.01, 0.004, 4)
	_hanging_rags(m, cloth, hem + 0.02 if v != &"acolyte" else -0.55, 0.23 if v != &"acolyte" else 0.29, 7, 0.16, 0.64, 3)
	match v:
		&"farmer":
			m.tube(&"leather", Vector3(-0.2, 0.5, -0.05), Vector3(0.14, 0.12, -0.14), 0.014, 0.014, 4)  # sack strap across the chest
			m.box(&"thrall_farmer", Vector3(0.09, 0.1, 0.05), Vector3(0.15, 0.04, -0.07), 0.2)  # small hip pouch
		&"miller":
			var pts: Array = []  # a stiff flour-stained apron over the tunic
			for i in 4:
				var row: Array = []
				for j in 3:
					var t := float(i) / 3.0
					row.append(Vector3(lerpf(-0.12, -0.17, t) + 0.12 * j * (1.0 + 0.4 * t), 0.4 - t * 0.62, -0.15 - 0.03 * t + 0.01 * sin(j * 2.0 + i)))
				pts.append(row)
			m.grid(&"thrall_farmer", pts, 0.5, true)
			m.tube(&"rope", Vector3(-0.1, 0.4, -0.14), Vector3(0, 0.6, -0.04), 0.008, 0.008, 4)
			m.tube(&"rope", Vector3(0.1, 0.4, -0.14), Vector3(0, 0.6, -0.04), 0.008, 0.008, 4)
		&"acolyte":
			m.ring(&"thrall_miller", Vector3(0, 0.56, 0.0), Vector3.UP, 0.075, 0.016, 10, 4, Vector2(1.0, 0.85))  # pale collar
			m.tube(&"rope", Vector3(-0.05, 0.57, -0.06), Vector3(0, 0.34, -0.15), 0.006, 0.006, 4)
			m.tube(&"rope", Vector3(0.05, 0.57, -0.06), Vector3(0, 0.34, -0.15), 0.006, 0.006, 4)
			m.box(&"wood_dark", Vector3(0.016, 0.1, 0.012), Vector3(0, 0.3, -0.16), 0.1)  # wooden cross
			m.box(&"wood_dark", Vector3(0.064, 0.016, 0.012), Vector3(0, 0.32, -0.16), 0.1)
			m.lathe(cloth, PackedVector2Array([Vector2(0.09, 0.45), Vector2(0.11, 0.5), Vector2(0.09, 0.62), Vector2(0.0, 0.62)]), 8, false, 0.3, Vector2(1.0, 0.9), 0.05, 7)
			m.at(Vector3(0, 0.56, 0.1), Vector3(-30, 0, 0))
			m.box(cloth, Vector3(0.18, 0.12, 0.05), Vector3.ZERO, 0.3)  # bunched hood on the back
			m.pop()

# ---------------------------------------------------------------- limbs (shared by thralls and the Strigoi)

static func _thrall_uarm(m: PropMesh, v: StringName, sx: float) -> void:
	m.tube(&"thrall_skin", Vector3.ZERO, Vector3(0, -0.29, 0), 0.042, 0.034, 6, &"", false, 0.3, 0.04, 5)
	m.lathe(&"thrall_skin", PackedVector2Array([Vector2(0, -0.04), Vector2(0.05, -0.02), Vector2(0.055, 0.02), Vector2(0, 0.05)]), 6, true, 0.2)
	match v:
		&"farmer":  # torn short sleeve
			m.tube(&"thrall_farmer", Vector3(0, 0.03, 0), Vector3(0, -0.12, 0), 0.062, 0.058, 7, &"", false, 0.3, 0.06, 9)
			_hanging_rags(m, &"thrall_farmer", -0.1, 0.058, 4, 0.08, 1.0, 12)
		&"miller":
			m.tube(&"thrall_miller", Vector3(0, 0.03, 0), Vector3(0, -0.25, 0), 0.062, 0.05, 7, &"", false, 0.3, 0.05, 10)
			_hanging_rags(m, &"thrall_miller", -0.24, 0.05, 4, 0.07, 1.0, 14)
		&"acolyte":  # wide cassock sleeve
			m.tube(&"thrall_acolyte", Vector3(0, 0.03, 0), Vector3(0, -0.29, 0), 0.062, 0.095, 8, &"", false, 0.3, 0.06, 11)
			_hanging_rags(m, &"thrall_acolyte", -0.28, 0.095, 5, 0.1, 1.0, 16)

static func _finger(m: PropMesh, base: Vector3, spread: float, boss: bool) -> void:
	var l1 := 0.05 if not boss else 0.07
	var l2 := 0.045 if not boss else 0.07
	var r := 0.0085 if not boss else 0.0065
	var j1 := base + Vector3(spread, -l1, -0.012)
	var j2 := j1 + Vector3(spread * 0.5, -l2 * 0.8, -l2 * 0.6)
	m.tube(&"thrall_skin" if not boss else &"strigoi_skin", base, j1, r, r * 0.8, 4)
	m.tube(&"thrall_skin" if not boss else &"strigoi_skin", j1, j2, r * 0.8, r * 0.6, 4)
	var tip := j2 + Vector3(0, -0.03 if not boss else -0.06, -0.025 if not boss else -0.03)
	m.tube(&"nail", j2, tip, r * 0.7, 0.0015, 4)

static func _forearm(m: PropMesh, sx: float, boss: bool) -> void:
	var skin: StringName = &"strigoi_skin" if boss else &"thrall_skin"
	var len := 0.32 if boss else 0.28
	m.tube(skin, Vector3.ZERO, Vector3(0, -len, 0), 0.034 if not boss else 0.032, 0.025, 6, &"", false, 0.3, 0.03, 21)
	if boss:  # lace cuff
		m.tube(&"strigoi_lace", Vector3(0, -len + 0.09, 0), Vector3(0, -len - 0.02, 0), 0.04, 0.075, 8, &"", false, 0.2)
	else:
		_hanging_rags(m, &"thrall_trousers", -len + 0.12, 0.04, 3, 0.07, 1.0, 40)
	m.at(Vector3(0, -len, 0))
	m.box(skin, Vector3(0.07, 0.085, 0.026), Vector3(0, -0.044, 0), 0.2)  # palm
	for k in 4:
		_finger(m, Vector3((k - 1.5) * 0.019, -0.085, 0.0), (k - 1.5) * 0.008, boss)
	var th := Vector3(sx * 0.04, -0.03, -0.005)  # thumb
	m.tube(skin, th, th + Vector3(sx * 0.022, -0.04, -0.03), 0.009, 0.007, 4)
	m.tube(&"nail", th + Vector3(sx * 0.022, -0.04, -0.03), th + Vector3(sx * 0.03, -0.07, -0.05), 0.006, 0.0015, 4)
	m.pop()

static func _thigh(m: PropMesh, sx: float, boss: bool) -> void:
	var slot: StringName = &"strigoi_cloak" if boss else &"thrall_trousers"
	var len := 0.54 if boss else 0.46
	m.tube(slot, Vector3.ZERO, Vector3(0, -len, 0), 0.07 if not boss else 0.062, 0.052 if not boss else 0.048, 7, &"", false, 0.3, 0.05, 33)
	m.lathe(slot, PackedVector2Array([Vector2(0, 0.04), Vector2(0.075, 0.02), Vector2(0.078, -0.03), Vector2(0, -0.04)]), 6, true, 0.3)

static func _shin(m: PropMesh, sx: float, boss: bool) -> void:
	var len := 0.54 if boss else 0.46
	if boss:  # tall riding boot with a tarnished buckle
		m.tube(&"leather", Vector3.ZERO, Vector3(0, -len + 0.05, 0), 0.05, 0.043, 7, &"", false, 0.3)
		m.box(&"leather", Vector3(0.095, 0.06, 0.26), Vector3(0, -len + 0.03, -0.07), 0.3)
		m.box(&"strigoi_gold", Vector3(0.02, 0.03, 0.01), Vector3(0, -0.3, -0.05), 0.1)
		return
	m.tube(&"thrall_skin", Vector3.ZERO, Vector3(0, -len + 0.04, 0.0), 0.048, 0.03, 6, &"", false, 0.3, 0.03, 44)
	m.tube(&"thrall_trousers", Vector3(0, 0.02, 0), Vector3(0, -0.14, 0), 0.058, 0.066, 7, &"", false, 0.3, 0.08, 45)  # torn cuff
	_hanging_rags(m, &"thrall_trousers", -0.13, 0.066, 4, 0.06, 1.0, 47)
	m.box(&"thrall_skin", Vector3(0.085, 0.045, 0.2), Vector3(0, -len + 0.025, -0.06), 0.2, Vector2(0.8, 0.9))  # bare foot
	m.box(&"thrall_skin", Vector3(0.07, 0.07, 0.08), Vector3(0, -len + 0.05, 0.03), 0.2)  # heel
	for k in 3:
		m.tube(&"nail", Vector3((k - 1) * 0.027, -len + 0.03, -0.16), Vector3((k - 1) * 0.03, -len + 0.025, -0.205), 0.011, 0.002, 4)

# ---------------------------------------------------------------- the Strigoi

static func _strigoi_torso(m: PropMesh) -> void:
	var coat := PackedVector2Array([Vector2(0.0, -0.62), Vector2(0.33, -0.62), Vector2(0.3, -0.4), Vector2(0.23, -0.14), Vector2(0.17, 0.05), Vector2(0.18, 0.2),
		Vector2(0.21, 0.4), Vector2(0.245, 0.56), Vector2(0.12, 0.66), Vector2(0.06, 0.7), Vector2(0.0, 0.7)])
	m.lathe(&"strigoi_coat", coat, 12, false, 0.34, Vector2(1.0, 0.62), 0.05, 61)
	m.tube(&"strigoi_skin", Vector3(0, 0.6, 0.01), Vector3(0, 0.76, 0.0), 0.05, 0.042, 6, &"", false, 0.2)
	m.ring(&"strigoi_coat", Vector3(0, 0.68, 0.02), Vector3.UP, 0.085, 0.03, 10, 4, Vector2(1.0, 0.9))  # standing collar
	for sx in [-1.0, 1.0]:  # raised collar points
		m.box(&"strigoi_coat", Vector3(0.035, 0.1, 0.03), Vector3(sx * 0.075, 0.74, 0.04), 0.2, Vector2(0.5, 0.6))
	m.box(&"strigoi_gold", Vector3(0.09, 0.012, 0.09), Vector3(-0.2, 0.575, 0.0), 0.1)  # epaulettes
	m.box(&"strigoi_gold", Vector3(0.09, 0.012, 0.09), Vector3(0.2, 0.575, 0.0), 0.1)
	# lace jabot at the throat and a column of gold buttons
	var pts: Array = []
	for i in 4:
		var row: Array = []
		for j in 3:
			var t := float(i) / 3.0
			row.append(Vector3((j - 1) * 0.06 * (1.0 + 0.5 * t), 0.62 - t * 0.26, -0.135 - 0.04 * sin(t * 3.0) - 0.01 * j))
		pts.append(row)
	m.grid(&"strigoi_lace", pts, 0.5, true)
	for k in 6:
		m.box(&"strigoi_gold", Vector3(0.018, 0.018, 0.01), Vector3(0.05, 0.3 - k * 0.1, -0.138 - 0.0 * k), 0.1)
	m.ring(&"strigoi_gold", Vector3(0, 0.07, 0), Vector3.UP, 0.18, 0.012, 12, 4, Vector2(1.0, 0.64))  # sash buckle ring
	# coat tails and torn hem
	for k in 5:
		var a := PI * (0.65 + 0.175 * k)
		var l := 0.22 + 0.12 * PropMesh._hash(65 + k)
		var c := Vector3(sin(a) * 0.3, -0.58, -cos(a) * 0.3 * 0.62)
		var n := Vector3(sin(a), 0, -cos(a) * 0.62).normalized()
		var tg := Vector3(n.z, 0, -n.x)
		var pp: Array = []
		for i in 3:
			var row2: Array = []
			var t2 := float(i) / 2.0
			for j in 2:
				row2.append(c + tg * (j - 0.5) * 0.13 - Vector3(0, t2 * l, 0) + n * 0.02 * t2)
			pp.append(row2)
		m.grid(&"strigoi_coat", pp, 0.5, true)

static func _strigoi_uarm(m: PropMesh, sx: float) -> void:
	m.tube(&"strigoi_coat", Vector3(0, 0.03, 0), Vector3(0, -0.34, 0), 0.062, 0.05, 8, &"", false, 0.3, 0.04, 71)
	m.lathe(&"strigoi_coat", PackedVector2Array([Vector2(0, -0.04), Vector2(0.065, -0.02), Vector2(0.07, 0.03), Vector2(0, 0.06)]), 6, true, 0.2)
	_hanging_rags(m, &"strigoi_coat", -0.33, 0.05, 3, 0.05, 1.0, 72)

static func _strigoi_head(m: PropMesh) -> void:
	var p := HEAD_STRIGOI
	_shell(m, &"strigoi_face", p, p.top, p.bot, 0.0, true)
	m.box(&"thrall_mouth", Vector3(0.1, 0.004, 0.12), Vector3(0, float(p.bot) + 0.001, 0.0), 0.2)
	_teeth(m, p, true, float(p.bot))
	m.tube(&"strigoi_skin", Vector3(0, -0.06, 0.015), Vector3(0, 0.05, 0.0), 0.04, 0.036, 6, &"", false, 0.2)
	for s in [-1.0, 1.0]:  # pointed ears
		m.tube(&"strigoi_skin", Vector3(s * 0.074, 0.13, 0.035), Vector3(s * 0.12, 0.185, 0.03), 0.016, 0.003, 4)
	# slicked-back long white hair
	_shell(m, &"strigoi_hair", p, 0.275, 0.2, 0.01, false)
	_shell(m, &"strigoi_hair", p, 0.2, 0.0, 0.012, false, 1.1, PI)
	_shell(m, &"strigoi_hair", p, 0.2, 0.0, 0.012, false, -PI, -1.1)
	for k in 11:
		var th := lerpf(1.25, PI, k / 10.0) * (1.0 if k % 2 == 0 else -1.0)
		var pos := Vector3(sin(th) * 0.082, 0.16, -cos(th) * 0.095)
		m.tube(&"strigoi_hair", pos, pos + Vector3(sin(th) * 0.01, -0.32 - 0.05 * (k % 3), 0.045), 0.011, 0.003, 4)

static func _cloak(m: PropMesh) -> void:
	# tattered cloak hanging from the shoulders (origin = the neck line, hangs to the back, +Z)
	var cols := 11
	var rows := 6
	var pts: Array = []
	for i in rows:
		var row: Array = []
		var t := float(i) / (rows - 1)
		for j in cols:
			var a := lerpf(-1.25, 1.25, float(j) / (cols - 1))
			var rad := 0.2 + 0.27 * t
			var y := 0.66 - t * (1.25 + 0.3 * PropMesh._hash(j * 7 + 3) * t)  # ragged hem: each column ends at its own length
			row.append(Vector3(sin(a) * rad, y, cos(a) * rad * 0.8 + 0.09 + 0.05 * t))
		pts.append(row)
	m.grid(&"strigoi_cloak", pts, 0.5, true)
