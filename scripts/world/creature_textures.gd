class_name CreatureTextures
extends RefCounted
## Procedural 64-256 px textures for the Strigoi's thralls (farmer / miller / acolyte) and the Strigoi himself.
## Painted pixel by pixel from seamless noise: veins, dirt, old blood, cloth weave, tears, brocade. Deterministic.
## Registered in PropTextures.SLOTS with generator names starting "ct_".

# ---------------------------------------------------------------- helpers

static func _nimg(seed: int, freq: float, sz: int, octaves := 3) -> Image:
	var n := FastNoiseLite.new()
	n.seed = seed
	n.frequency = freq
	n.fractal_octaves = octaves
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	return n.get_seamless_image(sz, sz)

## Noise sample 0..1 (wraps).
static func _v(img: Image, x: int, y: int) -> float:
	return img.get_pixel(posmod(x, img.get_width()), posmod(y, img.get_height())).r

static func _put(img: Image, x: int, y: int, c: Color) -> void:
	img.set_pixel(posmod(x, img.get_width()), posmod(y, img.get_height()), Color(c.r, c.g, c.b, 1.0))

static func _mix(img: Image, x: int, y: int, c: Color, k: float) -> void:
	var xx := posmod(x, img.get_width())
	var yy := posmod(y, img.get_height())
	var o := img.get_pixel(xx, yy)
	var r := o.lerp(c, clampf(k, 0.0, 1.0))
	img.set_pixel(xx, yy, Color(r.r, r.g, r.b, 1.0))

static func _blot(img: Image, cx: int, cy: int, r: int, c: Color, rng: RandomNumberGenerator, k := 0.9) -> void:
	for dy in range(-r, r + 1):
		for dx in range(-r, r + 1):
			if dx * dx + dy * dy <= r * r * rng.randf_range(0.55, 1.0):
				_mix(img, cx + dx, cy + dy, c, k)

static func _drip(img: Image, x: int, y: int, length: int, c: Color, k := 0.85) -> void:
	for i in length:
		_mix(img, x, y + i, c, k * (1.0 - float(i) / length * 0.5))

# ---------------------------------------------------------------- skin

## Ashen, waxen skin with dark veins, grave dirt and old blood.
static func _skin_paint(img: Image, sz: int, seed: int, base: Color, blotch: Color, vein: Color, vein_w: float, dirt: float, blood: int) -> void:
	var nz := _nimg(seed, 0.04, sz)
	var fine := _nimg(seed + 1, 0.3, sz, 2)
	var mot := _nimg(seed + 2, 0.09, sz)
	var vn := _nimg(seed + 3, 0.035, sz, 2)
	var vn2 := _nimg(seed + 4, 0.06, sz, 2)
	var dn := _nimg(seed + 5, 0.05, sz)
	for y in sz:
		for x in sz:
			var t := 0.72 + 0.5 * (_v(nz, x, y) - 0.25) + 0.22 * (_v(fine, x, y) - 0.5)
			var c := base * t
			var m := _v(mot, x, y)
			if m > 0.66:
				c = c.lerp(blotch * t, clampf((m - 0.66) * 3.0, 0.0, 0.45))
			var a := absf(_v(vn, x, y) - 0.5)
			var b := absf(_v(vn2, x, y) - 0.5)
			var vv := minf(a, b)
			if vv < vein_w:
				c = c.lerp(vein, 0.75 if vv < vein_w * 0.5 else 0.3)
			if _v(dn, x, y) > 0.62 and dirt > 0.0:
				c = c.lerp(Color(0.26, 0.2, 0.15), dirt * clampf((_v(dn, x, y) - 0.62) * 4.0, 0.0, 1.0))
			img.set_pixel(x, y, Color(c.r, c.g, c.b, 1.0))
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	for k in blood:
		var cx := rng.randi_range(0, sz - 1)
		var cy := rng.randi_range(0, sz - 1)
		var col := Color(0.28, 0.03, 0.03).lerp(Color(0.12, 0.01, 0.02), rng.randf())
		_blot(img, cx, cy, rng.randi_range(1, maxi(2, sz / 28)), col, rng)
		if rng.randf() < 0.5:
			_drip(img, cx, cy, rng.randi_range(3, maxi(5, sz / 9)), col)
	for k in 5:  # cracks / scratches
		var a0 := Vector2(rng.randf() * sz, rng.randf() * sz)
		var dir := Vector2.from_angle(rng.randf() * TAU)
		for i in rng.randi_range(6, sz / 5):
			var p := a0 + dir * i
			_mix(img, int(p.x), int(p.y), Color(0.16, 0.14, 0.17), 0.7)

static func ct_thrall_skin(img: Image, sz: int) -> void:
	_skin_paint(img, sz, 301, Color(0.5, 0.52, 0.5), Color(0.42, 0.4, 0.46), Color(0.24, 0.2, 0.3), 0.016, 0.55, 12)

static func ct_strigoi_skin(img: Image, sz: int) -> void:
	_skin_paint(img, sz, 331, Color(0.8, 0.86, 0.92), Color(0.62, 0.68, 0.82), Color(0.28, 0.36, 0.62), 0.03, 0.0, 4)

## Face wrapped around the head (u = angle, front at the centre; v = crown to lip line). `prof` comes from
## CreatureModels.HEAD_*; returns the emission image (glowing eyes only).
static func _face_paint(img: Image, sz: int, prof: Dictionary, seed: int, base: Color, blotch: Color, vein: Color, eye: Color, boss: bool) -> Image:
	_skin_paint(img, sz, seed, base, blotch, vein, 0.03, 0.0 if boss else 0.35, 3 if boss else 7)
	var em := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	em.fill(Color(0, 0, 0, 1))
	var top: float = prof.top
	var bot: float = prof.bot
	var eth: float = prof.eye_th
	var ey: float = prof.eye_y
	var ny: float = prof.nose_y
	var socket := Color(0.05, 0.04, 0.08)
	var hollow := vein.lerp(Color(0.1, 0.1, 0.16), 0.5)
	var vn := _nimg(seed + 9, 0.05, sz, 2)
	for py in sz:
		var yy := lerpf(top, bot, (py + 0.5) / sz)
		for px in sz:
			var th := (px + 0.5) / sz * TAU - PI
			var ath := absf(th)
			if ath > 1.25:
				continue  # the back and sides of the skull stay plain
			var fade := clampf((1.25 - ath) * 3.0, 0.0, 1.0)
			for s in [-1.0, 1.0]:
				var dth: float = th - s * eth
				var dy := yy - ey
				var e := exp(-(dth * dth / 0.036 + dy * dy / 0.00085))
				_mix(img, px, py, socket, clampf(e * 1.5, 0.0, 0.96) * fade)
				var h := exp(-((th - s * (eth + 0.5)) * (th - s * (eth + 0.5)) / 0.05 + (yy - (ey - 0.06)) * (yy - (ey - 0.06)) / 0.0016))
				_mix(img, px, py, hollow, clampf(h * 0.8, 0.0, 0.6) * fade)  # sunken cheeks
				var core := exp(-(dth * dth / 0.0042 + dy * dy / 0.00011))
				if core > 0.3:
					var k := clampf((core - 0.3) * 1.5, 0.0, 1.0)
					em.set_pixel(px, py, Color(eye.r * k, eye.g * k, eye.b * k, 1.0))
					_mix(img, px, py, eye.lerp(Color(1, 1, 0.9), 0.35), k * 0.9)
			var brow := exp(-((yy - (ey + 0.035)) * (yy - (ey + 0.035)) / 0.0003 + th * th / 0.4))
			_mix(img, px, py, Color(0.12, 0.11, 0.16), brow * 0.45 * fade)
			var nose := exp(-(th * th / 0.01 + (yy - (ny - 0.012)) * (yy - (ny - 0.012)) / 0.00025))
			_mix(img, px, py, Color(0.1, 0.1, 0.14), nose * 0.7)
			for s2 in [-1.0, 1.0]:  # nostrils
				var nn := exp(-((th - s2 * 0.075) * (th - s2 * 0.075) / 0.0009 + (yy - (ny - 0.022)) * (yy - (ny - 0.022)) / 0.00007))
				_mix(img, px, py, Color(0.03, 0.02, 0.03), nn)
			var lip := smoothstep(bot + 0.02, bot, yy)  # cracked upper lip
			_mix(img, px, py, Color(0.33, 0.24, 0.3) if not boss else Color(0.5, 0.42, 0.55), lip * 0.8 * fade)
			if lip > 0.5 and (px * 7 + py * 3) % 11 == 0:
				_mix(img, px, py, Color(0.12, 0.03, 0.04), 0.8)
			# forehead veins
			var fv := absf(_v(vn, px, py) - 0.5)
			if fv < 0.018 and yy > ey + 0.04:
				_mix(img, px, py, vein, 0.7 * fade)
	return em

static func ct_thrall_face(img: Image, sz: int) -> Image:
	return _face_paint(img, sz, CreatureModels.HEAD_THRALL, 311, Color(0.5, 0.52, 0.5), Color(0.42, 0.4, 0.46),
		Color(0.24, 0.2, 0.3), Color(1.0, 0.52, 0.12), false)

static func ct_strigoi_face(img: Image, sz: int) -> Image:
	return _face_paint(img, sz, CreatureModels.HEAD_STRIGOI, 341, Color(0.8, 0.86, 0.92), Color(0.62, 0.68, 0.82),
		Color(0.28, 0.36, 0.62), Color(1.0, 0.1, 0.07), true)

static func ct_thrall_mouth(img: Image, sz: int) -> void:
	for y in sz:
		for x in sz:
			var t := 0.7 + 0.3 * sin(x * 0.9 + y * 0.4)
			img.set_pixel(x, y, Color(0.2 * t, 0.03 * t, 0.04 * t, 1.0))

static func ct_fang(img: Image, sz: int) -> void:
	var nz := _nimg(351, 0.1, sz)
	for y in sz:
		for x in sz:
			var t := 0.75 + 0.35 * (_v(nz, x, y) - 0.5)
			var c := Color(0.83, 0.77, 0.6) * t
			c = c.lerp(Color(0.5, 0.38, 0.22), clampf(float(y) / sz - 0.5, 0.0, 1.0))  # stained toward the gum
			img.set_pixel(x, y, Color(c.r, c.g, c.b, 1.0))

static func ct_nail(img: Image, sz: int) -> void:
	for y in sz:
		for x in sz:
			var t := 0.8 + 0.2 * sin(x * 1.3)
			img.set_pixel(x, y, Color(0.3 * t, 0.24 * t, 0.15 * t, 1.0))

static func ct_thrall_hair(img: Image, sz: int) -> void:
	var nz := _nimg(361, 0.6, sz, 2)
	for y in sz:
		for x in sz:
			var t := 0.5 + 0.9 * (_v(nz, x * 3, y) - 0.4)
			var c := Color(0.12, 0.1, 0.1) * t
			if (x * 5 + y) % 23 == 0:
				c = Color(0.32, 0.3, 0.3)  # grey strands
			img.set_pixel(x, y, Color(c.r, c.g, c.b, 1.0))

static func ct_strigoi_hair(img: Image, sz: int) -> void:
	var nz := _nimg(362, 0.7, sz, 2)
	for y in sz:
		for x in sz:
			var t := 0.6 + 0.7 * (_v(nz, x * 3, y) - 0.4)
			var c := Color(0.82, 0.83, 0.88) * t
			img.set_pixel(x, y, Color(minf(c.r, 1.0), minf(c.g, 1.0), minf(c.b, 1.0), 1.0))

# ---------------------------------------------------------------- cloth

## Woven cloth: weave, sweat stains, grime toward the hem (v grows downward in texture space), blood, tears, patches.
static func _cloth_paint(img: Image, sz: int, seed: int, base: Color, grime: float, blood: int, flour: float, tears: int) -> void:
	var nz := _nimg(seed, 0.07, sz)
	var fib := _nimg(seed + 1, 0.5, sz, 2)
	var st := _nimg(seed + 2, 0.035, sz)
	for y in sz:
		for x in sz:
			var w := 0.78 + 0.22 * (1.0 if ((x / 2) + (y / 2)) % 2 == 0 else 0.0)
			var t := w * (0.78 + 0.5 * (_v(nz, x, y) - 0.25)) * (0.9 + 0.2 * (_v(fib, x, y) - 0.5))
			var c := base * t
			var s := _v(st, x, y)
			if s > 0.55:
				c = c.lerp(Color(0.36, 0.3, 0.16), clampf((s - 0.55) * 2.4, 0.0, 0.6))  # sweat / mildew
			var bottom := clampf(float(y) / sz * 1.6 - 0.45, 0.0, 1.0)
			c = c.lerp(Color(0.17, 0.12, 0.08), bottom * grime)  # hem dirt
			if flour > 0.0 and _v(st, x + 40, y + 11) > 0.5:
				c = c.lerp(Color(0.82, 0.82, 0.78), flour * clampf((_v(st, x + 40, y + 11) - 0.5) * 3.0, 0.0, 1.0))
			img.set_pixel(x, y, Color(c.r, c.g, c.b, 1.0))
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	for k in blood:
		var cx := rng.randi_range(0, sz - 1)
		var cy := rng.randi_range(0, sz - 1)
		var col := Color(0.26, 0.03, 0.03)
		_blot(img, cx, cy, rng.randi_range(2, maxi(3, sz / 16)), col, rng, 0.85)
		if rng.randf() < 0.6:
			_drip(img, cx, cy, rng.randi_range(4, sz / 5), col)
	for k in tears:  # ragged holes: dark skin-grey showing through
		var cx2 := rng.randi_range(4, sz - 5)
		var cy2 := rng.randi_range(4, sz - 5)
		_blot(img, cx2, cy2, rng.randi_range(2, maxi(3, sz / 20)), Color(0.07, 0.06, 0.06), rng, 1.0)
	for k in 3:  # clumsy stitches
		var x0 := rng.randi_range(8, sz - 24)
		var y0 := rng.randi_range(8, sz - 8)
		for i in 8:
			if i % 2 == 0:
				_mix(img, x0 + i * 2, y0, Color(0.5, 0.44, 0.3), 0.9)

static func ct_thrall_farmer(img: Image, sz: int) -> void:
	_cloth_paint(img, sz, 371, Color(0.46, 0.38, 0.27), 0.7, 5, 0.0, 6)

static func ct_thrall_miller(img: Image, sz: int) -> void:
	_cloth_paint(img, sz, 381, Color(0.62, 0.6, 0.52), 0.45, 4, 0.5, 4)

static func ct_thrall_acolyte(img: Image, sz: int) -> void:
	_cloth_paint(img, sz, 391, Color(0.2, 0.17, 0.18), 0.5, 7, 0.0, 5)
	for x in range(0, sz, 8):  # pleats
		for y in sz:
			_mix(img, x, y, Color(0.07, 0.06, 0.07), 0.35)

static func ct_thrall_trousers(img: Image, sz: int) -> void:
	_cloth_paint(img, sz, 401, Color(0.3, 0.26, 0.2), 0.8, 3, 0.0, 4)

static func ct_strigoi_coat(img: Image, sz: int) -> void:
	var nz := _nimg(411, 0.06, sz)
	var mold := _nimg(412, 0.05, sz)
	for y in sz:
		for x in sz:
			var lat := absf(fposmod(x / 16.0 + y / 16.0, 1.0) - 0.5) + absf(fposmod(x / 16.0 - y / 16.0, 1.0) - 0.5)
			var d := 0.78 + 0.4 * (_v(nz, x, y) - 0.4)
			var c := Color(0.2, 0.04, 0.07) * d
			if lat < 0.42:
				c = Color(0.3, 0.07, 0.1) * d  # damask diamonds
			if lat < 0.16:
				c = Color(0.52, 0.4, 0.14) * d * 0.85  # gold thread
			var mm := _v(mold, x, y)
			if mm > 0.6:
				c = c.lerp(Color(0.28, 0.34, 0.3), clampf((mm - 0.6) * 2.5, 0.0, 0.6))  # mildew
			if mm < 0.33:
				c = c.lerp(Color(0.5, 0.5, 0.52), clampf((0.33 - mm) * 2.0, 0.0, 0.4))  # dust
			img.set_pixel(x, y, Color(c.r, c.g, c.b, 1.0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 413
	for k in 5:
		_blot(img, rng.randi_range(0, sz - 1), rng.randi_range(0, sz - 1), rng.randi_range(2, 4), Color(0.05, 0.03, 0.04), rng, 1.0)  # moth holes

static func ct_strigoi_cloak(img: Image, sz: int) -> void:
	var nz := _nimg(421, 0.08, sz)
	var fib := _nimg(422, 0.3, sz, 2)
	for y in sz:
		for x in sz:
			var t := 0.55 + 0.7 * (_v(nz, x, y) - 0.3) + 0.3 * (_v(fib, x * 4, y) - 0.5)
			var c := Color(0.1, 0.09, 0.12) * t
			if _v(nz, x + 30, y + 50) > 0.62:
				c = c.lerp(Color(0.42, 0.42, 0.44), 0.35)  # cobweb dust
			if x % 9 == 0:
				c *= 0.7
			img.set_pixel(x, y, Color(c.r, c.g, c.b, 1.0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 423
	for k in 9:
		_blot(img, rng.randi_range(0, sz - 1), rng.randi_range(0, sz - 1), rng.randi_range(2, 5), Color(0.02, 0.02, 0.03), rng, 1.0)

static func ct_strigoi_lace(img: Image, sz: int) -> void:
	for y in sz:
		for x in sz:
			var hole := (x % 6 < 2) and (y % 6 < 2)
			var c := Color(0.74, 0.68, 0.5) if not hole else Color(0.22, 0.2, 0.17)
			c *= 0.85 + 0.15 * sin(x * 0.5 + y * 0.3)
			img.set_pixel(x, y, Color(c.r, c.g, c.b, 1.0))

static func ct_strigoi_gold(img: Image, sz: int) -> void:
	var nz := _nimg(431, 0.2, sz)
	for y in sz:
		for x in sz:
			var t := 0.7 + 0.6 * (_v(nz, x, y) - 0.4)
			var c := Color(0.62, 0.46, 0.17) * t
			if _v(nz, x + 10, y) > 0.6:
				c = c.lerp(Color(0.2, 0.3, 0.24), 0.6)  # verdigris
			img.set_pixel(x, y, Color(c.r, c.g, c.b, 1.0))
