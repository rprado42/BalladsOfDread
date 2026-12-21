class_name Narrator
extends Control
## The Sage: a hooded silhouette plus subtitles. Lines are translation keys;
## timing is driven by advance(delta) so it can be tested without a window.

signal line_started(key: StringName)
signal finished

const INTRO_KEYS: Array[StringName] = [&"intro_1", &"intro_2", &"intro_3"]
const ENDING_KEYS: Array[StringName] = [&"ending_1", &"ending_2"]
## Final bard song: also the hook for chapter 2 (the drifting lantern on the river).
const SONG_KEYS: Array[StringName] = [&"song_title", &"song_1", &"song_2", &"song_3", &"song_4", &"song_5", &"song_6", &"song_7", &"song_8"]
const MAX_QUEUE := 4

var current_key: StringName = &""
var queue: Array[StringName] = []
var _remaining := 0.0
var _label: Label
var _panel: Control

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel = Control.new()
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_panel)
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.55)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.anchor_left = 0.0
	shade.anchor_right = 1.0
	shade.anchor_top = 1.0
	shade.anchor_bottom = 1.0
	shade.offset_top = -120
	_panel.add_child(shade)
	# Hooded silhouette (flat polygon, no art assets).
	var sil := Polygon2D.new()
	sil.color = Color(0.02, 0.02, 0.03, 0.95)
	sil.polygon = PackedVector2Array([
		Vector2(0, 0), Vector2(18, -30), Vector2(14, -62), Vector2(28, -86), Vector2(44, -96), Vector2(60, -86),
		Vector2(74, -62), Vector2(70, -30), Vector2(88, 0)])
	sil.position = Vector2(24, 0)
	var sil_anchor := Control.new()
	sil_anchor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sil_anchor.anchor_top = 1.0
	sil_anchor.anchor_bottom = 1.0
	sil_anchor.add_child(sil)
	_panel.add_child(sil_anchor)
	var eyes := Polygon2D.new()
	eyes.color = Color(0.9, 0.75, 0.3)
	eyes.polygon = PackedVector2Array([Vector2(38, -78), Vector2(44, -80), Vector2(44, -76), Vector2(38, -75)])
	sil.add_child(eyes)
	_label = Label.new()
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.anchor_left = 0.0
	_label.anchor_right = 1.0
	_label.anchor_top = 1.0
	_label.anchor_bottom = 1.0
	_label.offset_left = 150
	_label.offset_right = -40
	_label.offset_top = -110
	_label.offset_bottom = -10
	_panel.add_child(_label)
	_panel.visible = false

func is_active() -> bool:
	return current_key != &"" or not queue.is_empty()

## Duration of a line grows with its text length.
static func duration_for(text: String) -> float:
	return maxf(3.0, 1.5 + text.length() * 0.055)

func say(key: StringName) -> void:
	queue.append(key)
	if current_key == &"":
		_next()

func say_many(keys: Array[StringName]) -> void:
	for k in keys:
		say(k)

## Short reactive line (clue, trap result, death). Drops the oldest queued
## hints if too many pile up and ignores an immediate repeat.
func hint(key: StringName) -> void:
	if key == current_key or (not queue.is_empty() and queue.back() == key):
		return
	while queue.size() >= MAX_QUEUE:
		queue.pop_front()
	say(key)

func play_intro() -> void:
	say_many(INTRO_KEYS)

func play_ending_and_song() -> void:
	say_many(ENDING_KEYS)
	say_many(SONG_KEYS)

func advance(delta: float) -> void:
	if current_key == &"":
		return
	_remaining -= delta
	if _remaining <= 0.0:
		_next()

func skip() -> void:
	if current_key != &"":
		_next()

func _next() -> void:
	if queue.is_empty():
		current_key = &""
		if _panel != null:
			_panel.visible = false
		finished.emit()
		return
	current_key = queue.pop_front()
	var text := tr(current_key)
	if SONG_KEYS.has(current_key) and current_key != &"song_title":
		text = "~ %s ~" % text
	_remaining = duration_for(text)
	if _label != null:
		_label.text = text
		_panel.visible = true
	line_started.emit(current_key)

func _process(delta: float) -> void:
	advance(delta)
