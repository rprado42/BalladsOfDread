class_name ZUI
extends RefCounted
## Shared look of the menus (options, pause, inventory): dark parchment with gold line work, Zelda-style
## menu feel. Palette, fonts, style boxes, sounds and a small set of vector glyphs.

const GOLD := Color(0.84, 0.69, 0.33)
const GOLD_BRIGHT := Color(1.0, 0.88, 0.52)
const GOLD_DIM := Color(0.46, 0.37, 0.19)
const PARCH := Color(0.105, 0.08, 0.055)
const PARCH_LIGHT := Color(0.17, 0.13, 0.085)
const PARCH_DEEP := Color(0.06, 0.045, 0.03)
const TEXT := Color(0.94, 0.88, 0.73)
const TEXT_DIM := Color(0.63, 0.57, 0.46)
const RED := Color(0.72, 0.16, 0.13)
const GREEN := Color(0.45, 0.72, 0.32)

static var _title_font: Font
static var _noise_tex: Texture2D

static func title_font() -> Font:
	if _title_font == null:
		var fv := FontVariation.new()
		fv.base_font = load("res://assets/fonts/Cinzel.ttf")
		fv.variation_opentype = {"wght": 700}
		_title_font = fv
	return _title_font

## Dark parchment grain (tiled at low alpha over panels).
static func grain() -> Texture2D:
	if _noise_tex == null:
		var img := Image.create(96, 96, false, Image.FORMAT_RGBA8)
		var rng := RandomNumberGenerator.new()
		rng.seed = 4242
		for y in 96:
			for x in 96:
				var v := rng.randf()
				var a := 0.0 if v < 0.55 else (v - 0.55) * 0.9
				img.set_pixel(x, y, Color(1.0, 0.9, 0.7, a))
		_noise_tex = ImageTexture.create_from_image(img)
	return _noise_tex

static func box(fill: Color, border := Color(0, 0, 0, 0), bw := 0, radius := 3) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = border
	s.set_border_width_all(bw)
	s.set_corner_radius_all(radius)
	return s

static func glow_box(fill: Color, border: Color, bw: int, glow: float) -> StyleBoxFlat:
	var s := box(fill, border, bw)
	s.shadow_color = Color(GOLD.r, GOLD.g, GOLD.b, glow)
	s.shadow_size = 10
	return s

# ---- sounds (AudioManager SFX bus; silent if the file is missing)
static func snd_move() -> void:
	AudioManager.play_sfx(&"ui_move", null, -9.0)

static func snd_confirm() -> void:
	AudioManager.play_sfx(&"ui_confirm", null, -6.0)

static func snd_back() -> void:
	AudioManager.play_sfx(&"ui_back", null, -6.0)

static func snd_denied() -> void:
	AudioManager.play_sfx(&"ui_denied", null, -6.0)

static func font_size(base: int) -> int:
	return GameSettings.font_px(base)

# ---- decorations
static func diamond(ci: CanvasItem, c: Vector2, r: float, col: Color) -> void:
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)]), col)

## Gold double border with corner brackets around `rect`.
static func ornate_border(ci: CanvasItem, rect: Rect2, col := GOLD) -> void:
	ci.draw_rect(rect, col, false, 2.0)
	var inner := rect.grow(-7)
	ci.draw_rect(inner, Color(col.r, col.g, col.b, 0.45), false, 1.0)
	var L := 26.0
	for corner in [rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]:
		var sx := 1.0 if corner.x <= rect.position.x + 1.0 else -1.0
		var sy := 1.0 if corner.y <= rect.position.y + 1.0 else -1.0
		var p: Vector2 = corner + Vector2(sx * 7.0, sy * 7.0)
		ci.draw_line(p, p + Vector2(sx * L, 0), GOLD_BRIGHT, 3.0)
		ci.draw_line(p, p + Vector2(0, sy * L), GOLD_BRIGHT, 3.0)
		diamond(ci, corner + Vector2(sx * 7.0, sy * 7.0), 5.0, GOLD_BRIGHT)

## Horizontal rule with a centre diamond.
static func flourish(ci: CanvasItem, y: float, x0: float, x1: float, col := GOLD) -> void:
	var mid := (x0 + x1) * 0.5
	ci.draw_line(Vector2(x0, y), Vector2(mid - 14, y), col, 1.5)
	ci.draw_line(Vector2(mid + 14, y), Vector2(x1, y), col, 1.5)
	diamond(ci, Vector2(mid, y), 6.0, col)
	diamond(ci, Vector2(mid - 22, y), 3.0, col)
	diamond(ci, Vector2(mid + 22, y), 3.0, col)

# ---- vector glyphs for tabs / menu entries (no art files needed)
static func glyph(ci: CanvasItem, kind: StringName, c: Vector2, r: float, col: Color) -> void:
	var w := maxf(2.0, r * 0.14)
	match kind:
		&"audio":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-r, -r * 0.35), c + Vector2(-r * 0.35, -r * 0.35), c + Vector2(r * 0.25, -r * 0.8), c + Vector2(r * 0.25, r * 0.8), c + Vector2(-r * 0.35, r * 0.35), c + Vector2(-r, r * 0.35)]), col)
			ci.draw_arc(c + Vector2(r * 0.15, 0), r * 0.55, -0.9, 0.9, 10, col, w)
			ci.draw_arc(c + Vector2(r * 0.15, 0), r * 0.95, -0.9, 0.9, 12, col, w)
		&"video":
			ci.draw_rect(Rect2(c + Vector2(-r, -r * 0.72), Vector2(r * 2, r * 1.3)), col, false, w)
			ci.draw_line(c + Vector2(0, r * 0.6), c + Vector2(0, r * 0.95), col, w)
			ci.draw_line(c + Vector2(-r * 0.5, r * 0.95), c + Vector2(r * 0.5, r * 0.95), col, w)
			ci.draw_arc(c + Vector2(0, -r * 0.07), r * 0.35, 0, TAU, 14, col, w * 0.8)
		&"controls":
			ci.draw_rect(Rect2(c + Vector2(-r, -r * 0.5), Vector2(r * 2, r * 1.05)), col, false, w)
			ci.draw_line(c + Vector2(-r * 0.55, -r * 0.2), c + Vector2(-r * 0.55, r * 0.3), col, w)
			ci.draw_line(c + Vector2(-r * 0.8, r * 0.05), c + Vector2(-r * 0.3, r * 0.05), col, w)
			ci.draw_circle(c + Vector2(r * 0.4, -r * 0.05), r * 0.13, col)
			ci.draw_circle(c + Vector2(r * 0.7, r * 0.2), r * 0.13, col)
		&"language":
			ci.draw_arc(c, r * 0.95, 0, TAU, 24, col, w)
			ci.draw_arc(c, r * 0.95 * 0.45, 0, TAU, 14, col, w * 0.7)  # inner ring reads as a meridian
			ci.draw_line(c + Vector2(-r * 0.95, 0), c + Vector2(r * 0.95, 0), col, w * 0.7)
			ci.draw_line(c + Vector2(0, -r * 0.95), c + Vector2(0, r * 0.95), col, w * 0.7)
		&"access":
			ci.draw_arc(c + Vector2(0, -r * 0.62), r * 0.22, 0, TAU, 10, col, w)
			ci.draw_line(c + Vector2(-r * 0.7, -r * 0.2), c + Vector2(r * 0.7, -r * 0.2), col, w)
			ci.draw_line(c + Vector2(0, -r * 0.2), c + Vector2(0, r * 0.35), col, w)
			ci.draw_line(c + Vector2(0, r * 0.35), c + Vector2(-r * 0.45, r * 0.95), col, w)
			ci.draw_line(c + Vector2(0, r * 0.35), c + Vector2(r * 0.45, r * 0.95), col, w)
		&"bag":
			ci.draw_rect(Rect2(c + Vector2(-r * 0.75, -r * 0.35), Vector2(r * 1.5, r * 1.25)), col, false, w)
			ci.draw_arc(c + Vector2(0, -r * 0.35), r * 0.45, PI, TAU, 10, col, w)
			ci.draw_line(c + Vector2(-r * 0.75, r * 0.2), c + Vector2(r * 0.75, r * 0.2), col, w * 0.8)
			ci.draw_rect(Rect2(c + Vector2(-r * 0.17, r * 0.1), Vector2(r * 0.34, r * 0.28)), col)
		&"clues", &"journal":
			ci.draw_rect(Rect2(c + Vector2(-r * 0.7, -r * 0.9), Vector2(r * 1.4, r * 1.8)), col, false, w)
			for i in 3:
				ci.draw_line(c + Vector2(-r * 0.4, -r * 0.45 + i * r * 0.45), c + Vector2(r * 0.4, -r * 0.45 + i * r * 0.45), col, w * 0.7)
		&"close":
			ci.draw_line(c + Vector2(-r * 0.7, -r * 0.7), c + Vector2(r * 0.7, r * 0.7), col, w * 1.5)
			ci.draw_line(c + Vector2(-r * 0.7, r * 0.7), c + Vector2(r * 0.7, -r * 0.7), col, w * 1.5)
		&"resume":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.6, -r * 0.8), c + Vector2(r * 0.8, 0), c + Vector2(-r * 0.6, r * 0.8)]), col)
		&"options":
			ci.draw_arc(c, r * 0.55, 0, TAU, 16, col, w * 1.6)
			for i in 8:
				var a := i * TAU / 8.0
				ci.draw_line(c + Vector2(cos(a), sin(a)) * r * 0.7, c + Vector2(cos(a), sin(a)) * r * 1.0, col, w * 1.6)
		&"save":
			ci.draw_rect(Rect2(c + Vector2(-r * 0.8, -r * 0.8), Vector2(r * 1.6, r * 1.6)), col, false, w)
			ci.draw_rect(Rect2(c + Vector2(-r * 0.45, -r * 0.8), Vector2(r * 0.9, r * 0.5)), col)
			ci.draw_rect(Rect2(c + Vector2(-r * 0.45, r * 0.1), Vector2(r * 0.9, r * 0.7)), col, false, w * 0.8)
		&"menu":
			ci.draw_arc(c + Vector2(0, -r * 0.05), r * 0.55, PI, TAU, 10, col, w)
			ci.draw_rect(Rect2(c + Vector2(-r * 0.75, -r * 0.05), Vector2(r * 1.5, r * 0.95)), col, false, w)
			ci.draw_line(c + Vector2(0, r * 0.1), c + Vector2(0, r * 0.7), col, w)
		&"heart":
			var pts := PackedVector2Array()
			for i in 24:
				var t := i * TAU / 24.0
				var hx := 16.0 * pow(sin(t), 3)
				var hy := -(13.0 * cos(t) - 5.0 * cos(2 * t) - 2.0 * cos(3 * t) - cos(4 * t))
				pts.append(c + Vector2(hx, hy) * (r / 17.0))
			ci.draw_colored_polygon(pts, col)
		&"bolt":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(r * 0.2, -r), c + Vector2(-r * 0.6, r * 0.15), c + Vector2(-r * 0.05, r * 0.15), c + Vector2(-r * 0.25, r), c + Vector2(r * 0.65, -r * 0.2), c + Vector2(r * 0.1, -r * 0.2)]), col)
		_:
			diamond(ci, c, r * 0.6, col)
