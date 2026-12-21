class_name Intro
extends Control
## Opening: the Bard by the fire strums softly and tells the legend as a ballad-tale in a few subtitle beats.
## Timing is driven by advance(delta) so it is testable. Any key skips; left click advances a beat.

signal finished

const BEAT_KEYS: Array[StringName] = [
	&"legend_1", &"legend_2", &"legend_3", &"legend_4", &"legend_5", &"legend_6", &"legend_7", &"legend_8"]
const FADE := 0.9
const SKIP_GRACE := 0.4
const SUBTITLE_PX := 30
const GAME_SCENE := "res://scenes/game.tscn"

## Tests turn this off to avoid swapping the scene.
var go_to_game := true
## The 3D set is skipped on the headless dummy renderer (nothing to draw, only log noise).
var build_stage := DisplayServer.get_name() != "headless"
var index := -1
var done := false
var alpha := 0.0
var _t := 0.0
var _dur := 0.0
var _clock := 0.0
var _label: Label
var _skip_label: Label
var stage: IntroStage
var _panel: PanelContainer
var _skip_btn: Button

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	# 3D set (renders in the root viewport under the canvas, like the menu backdrop)
	if build_stage:
		stage = IntroStage.new()
		add_child(stage)
	add_child(PostFX.new())
	# subtitle panel: dark, semi-opaque, big text
	_panel = PanelContainer.new()
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.anchor_left = 0.08
	_panel.anchor_right = 0.92
	_panel.anchor_top = 0.72
	_panel.anchor_bottom = 0.93
	_panel.add_theme_stylebox_override("panel", subtitle_box())
	_panel.modulate.a = 0.0
	add_child(_panel)
	_label = Label.new()
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.add_theme_font_size_override("font_size", GameSettings.font_px(SUBTITLE_PX))
	_label.add_theme_color_override("font_color", Color(1.0, 0.97, 0.88))
	_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 1))
	_label.add_theme_constant_override("outline_size", 8)
	_panel.add_child(_label)
	_skip_label = Label.new()
	_skip_label.text = tr("intro_skip")
	_skip_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 1))
	_skip_label.add_theme_constant_override("outline_size", 6)
	_skip_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_skip_label.anchor_left = 0.0
	_skip_label.anchor_right = 1.0
	_skip_label.anchor_top = 0.945
	_skip_label.anchor_bottom = 1.0
	_skip_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_skip_label.add_theme_font_size_override("font_size", GameSettings.font_px(22))
	_skip_label.add_theme_color_override("font_color", Color(0.9, 0.85, 0.7))
	add_child(_skip_label)
	_skip_btn = Button.new()
	_skip_btn.text = tr("intro_skip_btn")
	_skip_btn.anchor_left = 1.0
	_skip_btn.anchor_right = 1.0
	_skip_btn.offset_left = -170
	_skip_btn.offset_right = -24
	_skip_btn.offset_top = 20
	_skip_btn.offset_bottom = 70
	_skip_btn.focus_mode = Control.FOCUS_NONE
	_skip_btn.pressed.connect(skip)
	add_child(_skip_btn)
	_next()

## Dark, semi-opaque rounded plate behind subtitles / HUD text.
static func subtitle_box() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.02, 0.015, 0.02, 0.72)
	sb.border_color = Color(0.55, 0.4, 0.2, 0.6)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 28
	sb.content_margin_right = 28
	sb.content_margin_top = 14
	sb.content_margin_bottom = 14
	return sb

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
	if _panel != null:
		_panel.modulate.a = alpha

func _next() -> void:
	index += 1
	_t = 0.0
	if index >= BEAT_KEYS.size():
		_finish()
		return
	var text := tr(BEAT_KEYS[index])
	_dur = beat_duration(text)
	if index > 0:  # the Bard plucks a note between beats (the first beat opens on the strum from the stage)
		AudioManager.play_sfx(StringName("lute_pluck_%d" % (1 + index % 3)), null, -14.0)
	alpha = 0.0
	if _label != null:
		_label.text = text
		_panel.modulate.a = 0.0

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

## Click / key handling (both ignored for the first SKIP_GRACE seconds).
## Left click advances to the next beat; any key or button skips the whole intro.
func _unhandled_input(event: InputEvent) -> void:
	if _clock < SKIP_GRACE or done:
		return
	# Grab the viewport first: the last beat/skip can leave the tree (scene change),
	# after which get_viewport() is null.
	var vp := get_viewport()
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		advance_beat()
		if vp != null:
			vp.set_input_as_handled()
	elif (event is InputEventKey and event.pressed and not event.echo) or (event is InputEventJoypadButton and event.pressed):
		skip()
		if vp != null:
			vp.set_input_as_handled()

## Jump to the next subtitle beat; after the last one the intro ends.
func advance_beat() -> void:
	if done:
		return
	_next()

func _process(delta: float) -> void:
	if _skip_label != null:
		_skip_label.modulate.a = 0.75 + 0.25 * sin(_clock * 3.0)
	advance(delta)
