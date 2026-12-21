class_name Narrator
extends Control
## The Bard (the narrator): a portrait plus subtitles on a dark plate. Lines are translation keys;
## timing is driven by advance(delta) so it can be tested without a window.

signal line_started(key: StringName)
signal finished

const INTRO_KEYS: Array[StringName] = [&"intro_1", &"intro_2", &"intro_3"]
const ENDING_KEYS: Array[StringName] = [&"ending_1", &"ending_2"]
## Final bard song: also the hook for chapter 2 (the drifting lantern on the river).
const SONG_KEYS: Array[StringName] = [&"song_title", &"song_1", &"song_2", &"song_3", &"song_4", &"song_5", &"song_6", &"song_7", &"song_8"]
const MAX_QUEUE := 4
const SUBTITLE_PX := 30
const PORTRAIT := "res://assets/ui/bard_portrait.png"

var current_key: StringName = &""
var queue: Array[StringName] = []
var _remaining := 0.0
var _label: Label
var _panel: Control

## Safe area: the plate sits ABOVE the health / stamina bars (HudBars.top_edge()), grows upward with the text and
## never covers them; the interaction prompt stacks above the plate (see InteractPrompt). Margins in px.
const SIDE_MARGIN := 0.04
const BARS_GAP := 14.0
const NO_HUD_BOTTOM := 18.0
const PORTRAIT_SIZE := Vector2(104, 128)

var _name_label: Label

func _ready() -> void:
	add_to_group("narrator")
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# Dark semi-opaque plate: Bard portrait + speaker name + large outlined subtitle text.
	var plate := PanelContainer.new()
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.set_anchors_preset(Control.PRESET_TOP_LEFT)  # positioned by _layout(): above the HUD bars, growing upward
	var sb := Intro.subtitle_box()
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	plate.add_theme_stylebox_override("panel", sb)
	_panel = plate
	add_child(plate)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 20)
	plate.add_child(row)
	var portrait := TextureRect.new()
	portrait.name = "Portrait"
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	portrait.texture = load(PORTRAIT)
	portrait.custom_minimum_size = PORTRAIT_SIZE
	portrait.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(portrait)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	col.add_theme_constant_override("separation", 2)
	row.add_child(col)
	_name_label = Label.new()
	_name_label.name = "Speaker"
	_name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_name_label.text = tr("bard_name")
	_name_label.add_theme_color_override("font_color", Color(0.93, 0.74, 0.38))
	_name_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 1))
	_name_label.add_theme_constant_override("outline_size", 6)
	col.add_child(_name_label)
	_label = Label.new()
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_label.add_theme_color_override("font_color", Color(1.0, 0.97, 0.88))
	_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 1))
	_label.add_theme_constant_override("outline_size", 8)
	col.add_child(_label)
	_apply_text_size()
	_panel.visible = false

## Subtitle size follows the Text size option (>= 28 px at 720p on Normal).
func _apply_text_size() -> void:
	if _label != null:
		_label.add_theme_font_size_override("font_size", GameSettings.font_px(SUBTITLE_PX))
	if _name_label != null:
		_name_label.add_theme_font_size_override("font_size", GameSettings.font_px(22))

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
		_apply_text_size()
		_label.text = text
		_name_label.text = tr("bard_name")
		_panel.visible = true
		_layout()
	line_started.emit(current_key)

## Top edge (viewport y) of the plate while it is visible, else the viewport height. The prompt stacks above it.
func plate_top() -> float:
	if _panel == null or not _panel.visible:
		return get_viewport_rect().size.y
	return _panel.global_position.y

func _process(delta: float) -> void:
	advance(delta)
	_layout()

## Width = viewport minus side margins; height = what the text needs; bottom edge above the HUD bars.
func _layout() -> void:
	if _panel == null or not _panel.visible:
		return
	var vp := get_viewport_rect().size
	var hud: HudBars = null
	if is_inside_tree():
		for h in get_tree().get_nodes_in_group("hud_bars"):
			if h is HudBars and h.get_viewport() == get_viewport():
				hud = h
	var bottom := NO_HUD_BOTTOM
	if hud != null:
		bottom = maxf(NO_HUD_BOTTOM, vp.y - hud.top_edge() + BARS_GAP)
	_panel.size = Vector2(vp.x * (1.0 - 2.0 * SIDE_MARGIN), 0.0)  # the container clamps the height to its content
	_panel.position = Vector2(vp.x * SIDE_MARGIN, vp.y - bottom - _panel.size.y)
