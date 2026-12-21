class_name ZBar
extends Control
## Status bar on a dark plate with gold trim and a glyph (health = heart, stamina = bolt).
## `fraction` is shown with a smooth fill and a pale "ghost" that trails behind recent losses.

var fraction := 1.0
var glyph: StringName = &"heart"
var color_a := Color(0.85, 0.2, 0.16)   # bright edge
var color_b := Color(0.5, 0.07, 0.07)   # dark body
var value_text := ""
var pulse := 0.0       # 0..1 extra throb (low health / exhausted)
var shown := 1.0
var ghost := 1.0
var _t := 0.0

func _init() -> void:
	custom_minimum_size = Vector2(300, 30)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func snap() -> void:
	shown = fraction
	ghost = fraction

func _process(delta: float) -> void:
	_t += delta
	shown = lerpf(shown, fraction, minf(1.0, 12.0 * delta))
	if ghost > shown:
		ghost = maxf(shown, ghost - 0.35 * delta)
	else:
		ghost = shown
	queue_redraw()

func _draw() -> void:
	var plate := Rect2(Vector2.ZERO, size)
	draw_rect(plate, Color(ZUI.PARCH_DEEP, 0.88))
	var gx := size.y + 8.0
	var bar := Rect2(Vector2(gx, 6), Vector2(size.x - gx - 8, size.y - 12))
	draw_rect(bar, Color(0, 0, 0, 0.75))
	if ghost > shown:
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * ghost, bar.size.y)), Color(0.95, 0.85, 0.7, 0.55))
	var w := bar.size.x * clampf(shown, 0.0, 1.0)
	var throb := 1.0 + pulse * 0.25 * sin(_t * 9.0)
	draw_rect(Rect2(bar.position, Vector2(w, bar.size.y)), color_b * throb)
	draw_rect(Rect2(bar.position, Vector2(w, bar.size.y * 0.5)), color_a * throb)
	draw_rect(Rect2(bar.position, Vector2(w, 2)), Color(1, 1, 1, 0.25))
	for i in range(1, 10):  # tick marks
		var x := bar.position.x + bar.size.x * i / 10.0
		draw_line(Vector2(x, bar.end.y - 4), Vector2(x, bar.end.y), Color(0, 0, 0, 0.5), 1.0)
	draw_rect(bar, Color(ZUI.GOLD, 0.9), false, 1.5)
	draw_rect(plate, Color(ZUI.GOLD, 0.85), false, 2.0)
	ZUI.glyph(self, glyph, Vector2(size.y * 0.5 + 3, size.y * 0.5), size.y * 0.33, color_a.lightened(0.15))
	if value_text != "":
		var f := get_theme_font("font", "Label")
		var fs := 18
		draw_string_outline(f, Vector2(bar.position.x + 8, bar.end.y - 5), value_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 4, Color(0, 0, 0, 0.95))
		draw_string(f, Vector2(bar.position.x + 8, bar.end.y - 5), value_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, ZUI.TEXT)
