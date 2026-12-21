class_name Intro
extends Control
## Opening: the Sage by the fire tells the legend in a few subtitle beats.
## Timing is driven by advance(delta) so it is testable. Any key/button skips.

signal finished

const BEAT_KEYS: Array[StringName] = [
	&"legend_1", &"legend_2", &"legend_3", &"legend_4", &"legend_5", &"legend_6", &"legend_7", &"legend_8"]
const FADE := 0.9
const SKIP_GRACE := 0.4
const GAME_SCENE := "res://scenes/game.tscn"

## Tests turn this off to avoid swapping the scene.
var go_to_game := true
var index := -1
var done := false
var alpha := 0.0
var _t := 0.0
var _dur := 0.0
var _clock := 0.0
var _label: Label
var _skip_label: Label
var _fire: Polygon2D
var _glow: ColorRect

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	var bg := ColorRect.new()
	bg.color = Color(0.01, 0.01, 0.015)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	_glow = ColorRect.new()
	_glow.color = Color(1.0, 0.45, 0.12, 0.10)
	_glow.set_anchors_preset(Control.PRESET_FULL_RECT)
	_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_glow)
	var scene := Control.new()
	scene.set_anchors_preset(Control.PRESET_CENTER)
	scene.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(scene)
	scene.position = Vector2(640, 380)
	# Fire: flat flame polygon between two logs.
	_fire = Polygon2D.new()
	_fire.color = Color(1.0, 0.55, 0.15)
	_fire.polygon = PackedVector2Array([Vector2(-26, 0), Vector2(-18, -30), Vector2(-6, -18), Vector2(0, -52), Vector2(8, -22), Vector2(20, -34), Vector2(26, 0)])
	scene.add_child(_fire)
	for sx in [-1, 1]:
		var log := Polygon2D.new()
		log.color = Color(0.2, 0.1, 0.05)
		log.polygon = PackedVector2Array([Vector2(sx * 40, 6), Vector2(sx * 40 - 6, -2), Vector2(sx * -6, 4), Vector2(sx * -6, 10)])
		scene.add_child(log)
	# The Sage: hooded silhouette seated beside the fire, lit from the side.
	var sil := Polygon2D.new()
	sil.color = Color(0.015, 0.012, 0.02)
	sil.polygon = PackedVector2Array([
		Vector2(90, 20), Vector2(100, -40), Vector2(96, -90), Vector2(112, -124), Vector2(136, -136),
		Vector2(160, -124), Vector2(174, -90), Vector2(170, -40), Vector2(190, 20)])
	scene.add_child(sil)
	var eyes := Polygon2D.new()
	eyes.color = Color(0.9, 0.75, 0.3)
	eyes.polygon = PackedVector2Array([Vector2(120, -108), Vector2(128, -110), Vector2(128, -105), Vector2(120, -104)])
	scene.add_child(eyes)
	_label = Label.new()
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.anchor_left = 0.1
	_label.anchor_right = 0.9
	_label.anchor_top = 0.72
	_label.anchor_bottom = 0.92
	_label.add_theme_font_size_override("font_size", 22)
	_label.modulate.a = 0.0
	add_child(_label)
	_skip_label = Label.new()
	_skip_label.text = tr("intro_skip")
	_skip_label.anchor_left = 1.0
	_skip_label.anchor_right = 1.0
	_skip_label.anchor_top = 1.0
	_skip_label.anchor_bottom = 1.0
	_skip_label.offset_left = -300
	_skip_label.offset_top = -36
	_skip_label.offset_right = -16
	_skip_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_skip_label.modulate.a = 0.5
	add_child(_skip_label)
	_next()

static func beat_duration(text: String) -> float:
	return maxf(4.0, 2.0 * FADE + 1.5 + text.length() * 0.04)

func advance(delta: float) -> void:
	if done:
		return
	_clock += delta
	_t += delta
	if _t >= _dur:
		_next()
		return
	alpha = clampf(minf(_t / FADE, (_dur - _t) / FADE), 0.0, 1.0)
	if _label != null:
		_label.modulate.a = alpha

func _next() -> void:
	index += 1
	_t = 0.0
	if index >= BEAT_KEYS.size():
		_finish()
		return
	var text := tr(BEAT_KEYS[index])
	_dur = beat_duration(text)
	alpha = 0.0
	if _label != null:
		_label.text = text
		_label.modulate.a = 0.0

func skip() -> void:
	if done:
		return
	_finish()

func _finish() -> void:
	if done:
		return
	done = true
	alpha = 0.0
	finished.emit()
	if go_to_game and is_inside_tree():
		get_tree().change_scene_to_file(GAME_SCENE)

func _unhandled_input(event: InputEvent) -> void:
	if _clock < SKIP_GRACE or done:
		return
	if (event is InputEventKey and event.pressed and not event.echo) or (event is InputEventJoypadButton and event.pressed):
		skip()
		get_viewport().set_input_as_handled()

func _process(delta: float) -> void:
	if _fire != null:
		var f := 1.0 + 0.08 * sin(_clock * 13.0) + 0.05 * sin(_clock * 29.0)
		_fire.scale = Vector2(1.0, f)
		_glow.color.a = 0.08 + 0.03 * sin(_clock * 9.0)
	advance(delta)
