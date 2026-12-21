class_name PropTextures
extends RefCounted
## Procedural 64-128 px textures for the hand-made props (generated once by tools/build_props.gd and stored in
## the material resources under assets/models/props/materials/). Deterministic: fixed seeds.

const SIZE := 128

## slot -> [generator method, size, extra material flags]
const SLOTS := {
	&"wood": ["_wood", 128, {}],
	&"wood_dark": ["_wood_dark", 128, {}],
	&"pine": ["_pine", 64, {}],
	&"iron": ["_iron", 128, {}],
	&"silver": ["_silver", 128, {"emit": 0.22}],
	&"bronze": ["_bronze", 128, {}],
	&"bronze_cracked": ["_bronze_cracked", 128, {}],
	&"burlap": ["_burlap", 128, {}],
	&"cloth_blue": ["_cloth_blue", 128, {"two_sided": true}],
	&"cloth_blue_end": ["_cloth_end", 64, {}],
	&"cloth_stained": ["_cloth_stained", 128, {"two_sided": true}],
	&"cloth_dark": ["_cloth_dark", 64, {"two_sided": true}],
	&"glass_amber": ["_glass_amber", 64, {"emit": 0.35}],
	&"cork": ["_cork", 32, {}],
	&"wax": ["_wax", 32, {}],
	&"rope": ["_rope", 64, {}],
	&"log": ["_log", 128, {}],
	&"log_end": ["_log_end", 64, {}],
	&"salt_white": ["_salt_white", 64, {"emit": 0.12}],
	&"stone": ["_stone", 128, {}],
	&"stone_scar": ["_stone_scar", 128, {"emit": 0.18}],
	&"stone_dark": ["_stone_dark", 128, {}],
	&"sigil_carved": ["_sigil_carved", 128, {}],
	&"sigil_glow": ["_sigil_glow", 128, {"emit": 1.0}],
	&"parchment": ["_parchment", 64, {}],
	&"book_pages": ["_book_pages", 128, {}],
	&"leather": ["_leather", 32, {}],
	&"torch_wrap": ["_torch_wrap", 64, {}],
	&"board_scratch": ["_board_scratch", 128, {}],
	&"board_tally": ["_board_tally", 128, {}],
	&"label_red": ["_label_red", 32, {}],
	&"label_amber": ["_label_amber", 32, {}],
	&"label_green": ["_label_green", 32, {}],
	&"wick": ["_wick", 16, {}],
	&"plain_dark": ["_plain_dark", 16, {}],
	&"flame": ["_flame", 32, {"emit": 1.0}],
	&"skin": ["_skin", 64, {}],
	&"eye_glow": ["_eye_glow", 16, {"emit": 1.0}],
	&"lantern_glow": ["_flame", 32, {"emit": 1.2}],
	# --- creatures (generators live in CreatureTextures, names start with "ct_")
	&"thrall_skin": ["ct_thrall_skin", 128, {}],
	&"thrall_face": ["ct_thrall_face", 256, {"emit": 0.9}],
	&"thrall_mouth": ["ct_thrall_mouth", 32, {}],
	&"thrall_hair": ["ct_thrall_hair", 64, {"two_sided": true}],
	&"thrall_farmer": ["ct_thrall_farmer", 128, {"two_sided": true}],
	&"thrall_miller": ["ct_thrall_miller", 128, {"two_sided": true}],
	&"thrall_acolyte": ["ct_thrall_acolyte", 128, {"two_sided": true}],
	&"thrall_trousers": ["ct_thrall_trousers", 64, {"two_sided": true}],
	&"fang": ["ct_fang", 32, {}],
	&"nail": ["ct_nail", 16, {}],
	&"strigoi_skin": ["ct_strigoi_skin", 128, {}],
	&"strigoi_face": ["ct_strigoi_face", 256, {"emit": 1.4}],
	&"strigoi_hair": ["ct_strigoi_hair", 64, {"two_sided": true}],
	&"strigoi_coat": ["ct_strigoi_coat", 128, {"two_sided": true}],
	&"strigoi_cloak": ["ct_strigoi_cloak", 128, {"two_sided": true}],
	&"strigoi_lace": ["ct_strigoi_lace", 64, {"two_sided": true}],
	&"strigoi_gold": ["ct_strigoi_gold", 32, {}],
}

static func make(slot: StringName) -> Dictionary:
	var def: Array = SLOTS[slot]
	var sz: int = def[1]
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var out := {"albedo": img, "emission": null}
	var gen := Callable(CreatureTextures, def[0]) if str(def[0]).begins_with("ct_") else Callable(PropTextures, def[0])
	var res: Variant = gen.call(img, sz)
	if res is Image:
		out.emission = res
	return out

# ---------------------------------------------------------------- helpers

static func _noise(seed: int, freq: float, octaves := 3) -> FastNoiseLite:
	var n := FastNoiseLite.new()
	n.seed = seed
	n.frequency = freq
	n.fractal_octaves = octaves
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	return n

static func _fill(img: Image, c: Color) -> void:
	img.fill(c)

static func _line(img: Image, a: Vector2, b: Vector2, c: Color, w := 1) -> void:
	var steps := int(maxf(absf(b.x - a.x), absf(b.y - a.y))) + 1
	for i in steps + 1:
		var p := a.lerp(b, float(i) / steps)
		for dx in range(-(w - 1) / 2, w / 2 + 1):
			for dy in range(-(w - 1) / 2, w / 2 + 1):
				var x := int(p.x) + dx
				var y := int(p.y) + dy
				if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height():
					img.set_pixel(x, y, c)

static func _shade(c: Color, k: float) -> Color:
	return Color(clampf(c.r * k, 0, 1), clampf(c.g * k, 0, 1), clampf(c.b * k, 0, 1), c.a)

# ---------------------------------------------------------------- wood / bark

static func _wood(img: Image, sz: int) -> void:
	var nz := _noise(3, 0.04)
	var gr := _noise(4, 0.9)
	for y in sz:
		for x in sz:
			var plank := x / 32
			var grain := gr.get_noise_2d(x * 0.12 + plank * 17.0, y * 0.9)
			var tone := 0.62 + 0.28 * nz.get_noise_2d(x * 2.0 + plank * 9.0, y * 0.3) + 0.12 * grain
			tone *= 0.88 + 0.12 * float(plank % 2)
			var c := Color(0.50, 0.33, 0.18) * tone
			if x % 32 < 2:
				c = Color(0.12, 0.08, 0.05)
			elif x % 32 == 2:
				c = Color(0.28, 0.18, 0.1)
			img.set_pixel(x, y, Color(c.r, c.g, c.b, 1.0))
	for k in 14:  # knots
		var kx := (k * 53) % sz
		var ky := (k * 97 + 11) % sz
		if kx % 32 > 4 and kx % 32 < 28:
			for dy in range(-2, 3):
				for dx in range(-1, 2):
					img.set_pixel((kx + dx) % sz, (ky + dy) % sz, Color(0.16, 0.1, 0.06))

static func _wood_dark(img: Image, sz: int) -> void:
	_wood(img, sz)
	for y in sz:
		for x in sz:
			var c := img.get_pixel(x, y)
			img.set_pixel(x, y, Color(c.r * 0.55, c.g * 0.5, c.b * 0.48))

static func _pine(img: Image, sz: int) -> void:
	var gr := _noise(8, 0.7)
	for y in sz:
		for x in sz:
			var t := 0.75 + 0.25 * gr.get_noise_2d(x * 0.3, y * 1.3)
			img.set_pixel(x, y, Color(0.74, 0.52, 0.28) * t)
			img.set_pixel(x, y, Color(img.get_pixel(x, y).r, img.get_pixel(x, y).g, img.get_pixel(x, y).b, 1.0))

static func _log(img: Image, sz: int) -> void:
	var gr := _noise(12, 0.35)
	for y in sz:
		for x in sz:
			var t := 0.5 + 0.5 * gr.get_noise_2d(x * 0.5, y * 0.07)
			var c := Color(0.27, 0.18, 0.11) * (0.65 + 0.7 * t)
			if (x + int(gr.get_noise_2d(y * 0.1, 3.0) * 6.0)) % 12 < 2:
				c = Color(0.1, 0.065, 0.04)
			img.set_pixel(x, y, Color(c.r, c.g, c.b, 1.0))

static func _log_end(img: Image, sz: int) -> void:
	var nz := _noise(14, 0.1)
	for y in sz:
		for x in sz:
			var d := Vector2(x - sz / 2.0 + 0.5, y - sz / 2.0 + 0.5).length() / (sz / 2.0)
			var c := Color(0.27, 0.18, 0.11)
			if d < 0.88:
				var ringv := sin(d * 34.0 + nz.get_noise_2d(x, y) * 2.5)
				c = Color(0.72, 0.52, 0.3) * (0.82 + 0.18 * ringv)
				if d < 0.08:
					c = Color(0.45, 0.3, 0.16)
			img.set_pixel(x, y, Color(c.r, c.g, c.b, 1.0))
	_line(img, Vector2(sz * 0.5, sz * 0.5), Vector2(sz * 0.82, sz * 0.46), Color(0.3, 0.19, 0.1))  # a crack

# ---------------------------------------------------------------- metals

static func _iron(img: Image, sz: int) -> void:
	var nz := _noise(21, 0.06)
	var rust := _noise(22, 0.12)
	for y in sz:
		for x in sz:
			var t := 0.5 + 0.5 * nz.get_noise_2d(x, y)
			var c := Color(0.34, 0.34, 0.38) * (0.7 + 0.5 * t)
			var r := rust.get_noise_2d(x, y)
			if r > 0.25:
				c = c.lerp(Color(0.42, 0.2, 0.09), clampf((r - 0.25) * 2.2, 0, 0.85))
			img.set_pixel(x, y, Color(c.r, c.g, c.b, 1.0))
	for k in 18:
		var x := (k * 41) % sz
		var y := (k * 67) % sz
		_line(img, Vector2(x, y), Vector2(x + 14, y + 3), Color(0.38, 0.38, 0.42))

static func _silver(img: Image, sz: int) -> void:
	var nz := _noise(31, 0.5)
	var tar := _noise(32, 0.05)
	for y in sz:
		for x in sz:
			var t := 0.8 + 0.2 * nz.get_noise_2d(x * 0.15, y * 1.6)
			var c := Color(0.8, 0.83, 0.88) * t
			var d := tar.get_noise_2d(x, y)
			if d > 0.2:
				c = c.lerp(Color(0.38, 0.4, 0.46), clampf((d - 0.2) * 1.6, 0, 0.7))
			img.set_pixel(x, y, Color(c.r, c.g, c.b, 1.0))
	for k in 5:
		_line(img, Vector2(k * 26 + 4, 0), Vector2(k * 26 + 16, sz), Color(0.97, 0.98, 1.0))

static func _bronze(img: Image, sz: int) -> void:
	var nz := _noise(41, 0.05)
	var ver := _noise(42, 0.05)
	for y in sz:
		for x in sz:
			var t := 0.82 + 0.25 * nz.get_noise_2d(x * 0.5, y)
			var c := Color(0.62, 0.42, 0.17) * t
			var v := ver.get_noise_2d(x + 40, y) + float(y) / sz * 0.35 - 0.1  # patina creeps up from the lip
			if v > 0.2:
				c = c.lerp(Color(0.2, 0.46, 0.35), clampf((v - 0.2) * 2.0, 0, 0.8))
			img.set_pixel(x, y, Color(c.r, c.g, c.b, 1.0))
	for yy in [20, 21, 60, 61, 110]:  # cast mouldings
		for x in sz:
			img.set_pixel(x, yy, img.get_pixel(x, yy) * 0.55)
	for yy in [22, 62]:
		for x in sz:
			img.set_pixel(x, yy, img.get_pixel(x, yy) * 1.25)

static func _bronze_cracked(img: Image, sz: int) -> void:
	_bronze(img, sz)
	var x := 20.0
	var dark := Color(0.04, 0.03, 0.03, 1.0)
	for y in sz:
		x += sin(y * 0.9) * 1.6 + 0.2
		for dx in range(-1, 2):
			img.set_pixel(clampi(int(x) + dx, 0, sz - 1), y, dark)

# ---------------------------------------------------------------- cloth / sacking

static func _burlap(img: Image, sz: int) -> void:
	var nz := _noise(51, 0.2)
	for y in sz:
		for x in sz:
			var weave := 0.78 + 0.22 * (1.0 if (x / 3 + y / 3) % 2 == 0 else 0.0)
			if x % 3 == 0 or y % 3 == 0:
				weave *= 0.82
			var t := weave * (0.85 + 0.2 * nz.get_noise_2d(x, y))
			var c := Color(0.62, 0.5, 0.3) * t
			img.set_pixel(x, y, Color(c.r, c.g, c.b, 1.0))
	for k in 3:  # stencil-ish dark band
		for x in range(8, sz - 8):
			img.set_pixel(x, 52 + k, Color(0.25, 0.2, 0.12))

static func _weave(img: Image, sz: int, base: Color, seed: int) -> void:
	var nz := _noise(seed, 0.09)
	for y in sz:
		for x in sz:
			var w := 0.8 + 0.2 * (1.0 if (x / 2 + y / 2) % 2 == 0 else 0.0)
			var t := w * (0.85 + 0.3 * nz.get_noise_2d(x, y))
			var c := base * t
			img.set_pixel(x, y, Color(c.r, c.g, c.b, 1.0))

static func _cloth_blue(img: Image, sz: int) -> void:
	_weave(img, sz, Color(0.14, 0.27, 0.78), 61)

static func _cloth_stained(img: Image, sz: int) -> void:
	_weave(img, sz, Color(0.14, 0.27, 0.78), 62)
	var st := _noise(63, 0.04)
	for y in sz:
		for x in sz:
			var s := st.get_noise_2d(x, y)
			if s > 0.1:
				var c := img.get_pixel(x, y).lerp(Color(0.25, 0.04, 0.04), clampf((s - 0.1) * 2.4, 0, 0.85))
				img.set_pixel(x, y, Color(c.r, c.g, c.b, 1.0))
	for k in 6:  # frayed dark threads
		_line(img, Vector2(k * 21, 0), Vector2(k * 21 + 4, sz), Color(0.12, 0.17, 0.4))

static func _cloth_dark(img: Image, sz: int) -> void:
	_weave(img, sz, Color(0.28, 0.2, 0.15), 64)

static func _cloth_end(img: Image, sz: int) -> void:
	for y in sz:
		for x in sz:
			var v := Vector2(x - sz / 2.0 + 0.5, y - sz / 2.0 + 0.5)
			var d := v.length() / (sz / 2.0)
			var spiral := sin(d * 40.0 + atan2(v.y, v.x) * 2.0)
			var c := Color(0.2, 0.3, 0.62) * (0.7 + 0.3 * spiral)
			if d < 0.16:
				c = Color(0.55, 0.4, 0.22)
			img.set_pixel(x, y, Color(c.r, c.g, c.b, 1.0))

static func _rope(img: Image, sz: int) -> void:
	for y in sz:
		for x in sz:
			var t := 0.5 + 0.5 * sin((x + y) * 0.55)
			var c := Color(0.62, 0.5, 0.32) * (0.6 + 0.5 * t)
			img.set_pixel(x, y, Color(c.r, c.g, c.b, 1.0))

static func _leather(img: Image, sz: int) -> void:
	var nz := _noise(71, 0.3)
	for y in sz:
		for x in sz:
			var c := Color(0.32, 0.19, 0.1) * (0.8 + 0.3 * nz.get_noise_2d(x, y))
			img.set_pixel(x, y, Color(c.r, c.g, c.b, 1.0))

static func _torch_wrap(img: Image, sz: int) -> void:
	var nz := _noise(81, 0.15)
	for y in sz:
		for x in sz:
			var band := 0.5 + 0.5 * sin((x + y * 1.4) * 0.5)
			var c := Color(0.2, 0.14, 0.09) * (0.55 + 0.6 * band) * (0.8 + 0.3 * nz.get_noise_2d(x, y))
			if nz.get_noise_2d(x * 2.0, y * 2.0) > 0.35:
				c = Color(0.03, 0.03, 0.03)
			img.set_pixel(x, y, Color(c.r, c.g, c.b, 1.0))

# ---------------------------------------------------------------- glass, cork, wax, salt

static func _glass_amber(img: Image, sz: int) -> void:
	for y in sz:
		for x in sz:
			var edge := absf(float(x) / sz * 2.0 - 1.0)
			var c := Color(0.78, 0.4, 0.06).lerp(Color(0.35, 0.14, 0.02), edge * edge)
			c = c * (0.7 + 0.35 * (1.0 - float(y) / sz))
			if x > sz * 0.62 and x < sz * 0.7 and y > sz * 0.15 and y < sz * 0.8:
				c = Color(1.0, 0.85, 0.5)  # specular streak
			img.set_pixel(x, y, Color(c.r, c.g, c.b, 1.0))

static func _cork(img: Image, sz: int) -> void:
	var nz := _noise(91, 0.4)
	for y in sz:
		for x in sz:
			var c := Color(0.62, 0.45, 0.27) * (0.75 + 0.35 * nz.get_noise_2d(x, y))
			img.set_pixel(x, y, Color(c.r, c.g, c.b, 1.0))

static func _wax(img: Image, sz: int) -> void:
	for y in sz:
		for x in sz:
			var c := Color(0.92, 0.86, 0.68) * (0.9 + 0.1 * sin(x * 0.7))
			img.set_pixel(x, y, Color(c.r, c.g, c.b, 1.0))

static func _wick(img: Image, sz: int) -> void:
	img.fill(Color(0.08, 0.06, 0.05))

static func _plain_dark(img: Image, sz: int) -> void:
	img.fill(Color(0.1, 0.09, 0.09))

static func _salt_white(img: Image, sz: int) -> void:
	var nz := _noise(95, 0.5)
	for y in sz:
		for x in sz:
			var c := Color(0.92, 0.93, 0.95) * (0.8 + 0.3 * nz.get_noise_2d(x, y))
			if nz.get_noise_2d(x * 3.0, y * 3.0) > 0.45:
				c = Color(1, 1, 1)
			img.set_pixel(x, y, Color(c.r, c.g, c.b, 1.0))

# ---------------------------------------------------------------- stone, sigil

static func _stone_base(img: Image, sz: int, tone: float, seed: int) -> void:
	var nz := _noise(seed, 0.05)
	var sp := _noise(seed + 1, 0.8)
	for y in sz:
		for x in sz:
			var t := 0.7 + 0.35 * nz.get_noise_2d(x, y) + 0.15 * sp.get_noise_2d(x, y)
			var c := Color(0.42, 0.41, 0.4) * t * tone
			var m := nz.get_noise_2d(x * 0.5 + 99, y * 0.5)
			if m > 0.3:
				c = c.lerp(Color(0.2, 0.3, 0.18), clampf((m - 0.3), 0, 0.5))  # moss
			img.set_pixel(x, y, Color(c.r, c.g, c.b, 1.0))

static func _stone(img: Image, sz: int) -> void:
	_stone_base(img, sz, 1.0, 101)

static func _stone_dark(img: Image, sz: int) -> void:
	_stone_base(img, sz, 0.6, 111)

static func _stone_scar(img: Image, sz: int) -> Image:
	_stone_base(img, sz, 0.9, 121)
	var em := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	em.fill(Color(0, 0, 0, 1))
	for k in 9:  # deep silver gouges, as if clawed and burnt by silver
		var x := 8 + k * 14
		var a := Vector2(x, 10 + (k * 23) % 40)
		var b := a + Vector2(30 + (k * 7) % 20, 52 + (k * 11) % 30)
		_line(img, a, b, Color(0.82, 0.86, 0.92), 2)
		_line(em, a, b, Color(0.5, 0.52, 0.56), 2)
		_line(img, a + Vector2(3, 0), b + Vector2(3, 0), Color(0.12, 0.12, 0.13), 1)
	return em

static func _draw_sigil(img: Image, sz: int, col: Color) -> void:
	var c := Vector2(sz / 2.0, sz / 2.0)
	var r := sz * 0.42
	for a in 180:
		var p := c + Vector2(cos(a * TAU / 180.0), sin(a * TAU / 180.0)) * r
		_line(img, p, p, col, 3)
		var p2 := c + Vector2(cos(a * TAU / 180.0), sin(a * TAU / 180.0)) * (r * 0.72)
		_line(img, p2, p2, col, 2)
	var pts: Array[Vector2] = []
	for k in 5:
		var a2 := -PI / 2.0 + k * TAU / 5.0
		pts.append(c + Vector2(cos(a2), sin(a2)) * r * 0.95)
	for k in 5:
		_line(img, pts[k], pts[(k + 2) % 5], col, 3)
	for k in 8:  # outer runes
		var a3 := k * TAU / 8.0
		var p3 := c + Vector2(cos(a3), sin(a3)) * (r * 1.12)
		_line(img, p3, p3 + Vector2(cos(a3 + 1.0), sin(a3 + 1.0)) * 5.0, col, 2)

static func _sigil_carved(img: Image, sz: int) -> void:
	_stone_base(img, sz, 0.85, 131)
	_draw_sigil(img, sz, Color(0.05, 0.03, 0.03))

static func _sigil_glow(img: Image, sz: int) -> Image:
	_stone_base(img, sz, 0.7, 141)
	_draw_sigil(img, sz, Color(0.55, 0.1, 0.06))
	var em := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	em.fill(Color(0, 0, 0, 1))
	_draw_sigil(em, sz, Color(1.0, 0.28, 0.1))
	return em

# ---------------------------------------------------------------- paper & boards

static func _parchment(img: Image, sz: int) -> void:
	var nz := _noise(151, 0.07)
	for y in sz:
		for x in sz:
			var edge := minf(minf(x, sz - 1 - x), minf(y, sz - 1 - y)) / (sz * 0.2)
			var t := 0.85 + 0.2 * nz.get_noise_2d(x, y)
			var c := Color(0.84, 0.74, 0.52) * t * (0.55 + 0.45 * clampf(edge, 0, 1))
			img.set_pixel(x, y, Color(c.r, c.g, c.b, 1.0))
	for ln in 8:
		var y := 12 + ln * 6
		var x := 8
		while x < sz - 12:
			var w := 3 + (x * 7 + ln * 13) % 9
			_line(img, Vector2(x, y), Vector2(mini(x + w, sz - 10), y), Color(0.18, 0.1, 0.06), 1)
			x += w + 3

static func _book_pages(img: Image, sz: int) -> void:
	_parchment(img, sz)
	for y in sz:
		img.set_pixel(sz / 2, y, Color(0.3, 0.22, 0.12))
		img.set_pixel(sz / 2 - 1, y, Color(0.55, 0.45, 0.3))
	for k in 3:
		_line(img, Vector2(sz * 0.7, 20 + k * 9), Vector2(sz * 0.9, 20 + k * 9), Color(0.45, 0.04, 0.04), 2)  # blot lines

static func _board_scratch(img: Image, sz: int) -> void:
	_wood(img, sz)
	for y in sz:
		for x in sz:
			var c := img.get_pixel(x, y)
			img.set_pixel(x, y, Color(c.r * 0.7, c.g * 0.68, c.b * 0.66, 1.0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for k in 14:
		var a := Vector2(rng.randf_range(10, 118), rng.randf_range(10, 100))
		_line(img, a, a + Vector2(rng.randf_range(-10, 10), rng.randf_range(14, 36)), Color(0.78, 0.66, 0.5), 1)
	for k in 4:  # claw gouges
		_line(img, Vector2(70 + k * 6, 20), Vector2(96 + k * 4, 118), Color(0.9, 0.8, 0.62), 2)
	for k in 4:  # crude block letters
		var x0 := 12 + k * 12
		_line(img, Vector2(x0, 70), Vector2(x0, 94), Color(0.85, 0.74, 0.56), 2)
		_line(img, Vector2(x0, 70), Vector2(x0 + 7, 70), Color(0.85, 0.74, 0.56), 2)
		_line(img, Vector2(x0, 82), Vector2(x0 + 6, 82), Color(0.85, 0.74, 0.56), 2)

static func _board_tally(img: Image, sz: int) -> void:
	var nz := _noise(161, 0.08)
	for y in sz:
		for x in sz:
			var c := Color(0.16, 0.17, 0.18) * (0.8 + 0.3 * nz.get_noise_2d(x, y))
			img.set_pixel(x, y, Color(c.r, c.g, c.b, 1.0))
	var chalk := Color(0.92, 0.9, 0.84)
	for g in 7:  # seven nights
		var gx := 10 + (g % 3) * 38
		var gy := 12 + (g / 3) * 34
		var n := 4 if g < 6 else 3
		for t in n:
			_line(img, Vector2(gx + t * 6, gy), Vector2(gx + t * 6 + (g % 2), gy + 24), chalk, 2)
		if g < 6:
			_line(img, Vector2(gx - 3, gy + 20), Vector2(gx + 24, gy + 3), chalk, 2)

static func _label(img: Image, sz: int, c: Color) -> void:
	img.fill(Color(0.88, 0.8, 0.6))
	for y in range(3, sz - 3):
		for x in range(3, sz - 3):
			img.set_pixel(x, y, c)
	for y in range(sz / 2 - 4, sz / 2 + 4):
		for x in range(sz / 2 - 4, sz / 2 + 4):
			if (x - sz / 2 + 0.5) * (x - sz / 2 + 0.5) + (y - sz / 2 + 0.5) * (y - sz / 2 + 0.5) < 16.0:
				img.set_pixel(x, y, Color(0.9, 0.85, 0.65))

static func _label_red(img: Image, sz: int) -> void:
	_label(img, sz, Color(0.5, 0.06, 0.1))

static func _label_amber(img: Image, sz: int) -> void:
	_label(img, sz, Color(0.7, 0.45, 0.08))

static func _label_green(img: Image, sz: int) -> void:
	_label(img, sz, Color(0.25, 0.4, 0.15))

static func _flame(img: Image, sz: int) -> void:
	for y in sz:
		for x in sz:
			var t := float(y) / sz
			var c := Color(1.0, 0.95, 0.6).lerp(Color(1.0, 0.35, 0.05), t)
			img.set_pixel(x, y, Color(c.r, c.g, c.b, 1.0))

static func _skin(img: Image, sz: int) -> void:
	var nz := _noise(171, 0.12)
	var vein := _noise(172, 0.25)
	for y in sz:
		for x in sz:
			var t := 0.75 + 0.35 * nz.get_noise_2d(x, y)
			var c := Color(0.58, 0.6, 0.54) * t
			var v := vein.get_noise_2d(x, y)
			if absf(v) < 0.05:
				c = c.lerp(Color(0.25, 0.3, 0.4), 0.7)  # dark veins
			if nz.get_noise_2d(x + 50, y) > 0.4:
				c = c.lerp(Color(0.35, 0.28, 0.2), 0.5)  # grave dirt
			img.set_pixel(x, y, Color(c.r, c.g, c.b, 1.0))

static func _eye_glow(img: Image, sz: int) -> void:
	img.fill(Color(1.0, 0.25, 0.1))
