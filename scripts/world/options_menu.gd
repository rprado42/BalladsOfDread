class_name OptionsMenu
extends Control
## Zelda-style options screen: full-screen parchment-and-gold frame, tabs along the top (Audio, Video / Text,
## Controls, Language, Accessibility), glowing cursor, sliders with value text. Closes with the Close button,
## Esc / gamepad B (ui_cancel / pause) and tells its owner through `closed` (pause: back to the game,
## title: back to the title menu).

signal closed

const TABS: Array[Dictionary] = [
	{"glyph": &"audio", "text": "opt_tab_audio"}, {"glyph": &"video", "text": "opt_tab_video"},
	{"glyph": &"controls", "text": "opt_tab_controls"}, {"glyph": &"language", "text": "opt_tab_language"},
	{"glyph": &"access", "text": "opt_tab_access"}]
const LEGEND: Array[Array] = [
	["ctl_move", "W A S D  /  L-Stick"], ["ctl_look", "Mouse  /  R-Stick"], ["ctl_sprint", "Shift  /  L-Stick click, LT"],
	["ctl_crouch", "Ctrl  /  B"], ["ctl_interact", "E, Click  /  A"], ["ctl_inventory", "I, Tab  /  Select"],
	["ctl_journal", "J  /  Y"], ["ctl_pause", "Esc  /  Start"]]

var frame: ZFrame
var pages: Array[Control] = []
var _legend_labels: Array[Label] = []
var r_master: ZSlider
var r_music: ZSlider
var r_sfx: ZSlider
var r_fullscreen: ZChoice
var r_text: ZChoice
var r_mouse: ZSlider
var r_stick: ZSlider
var r_lang: ZChoice
var r_flash: ZChoice
var r_sprint: ZChoice
var _closing := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame = ZFrame.new(true)
	add_child(frame)
	frame.close_pressed.connect(close)
	frame.tabs.setup(TABS)
	frame.tabs.tab_selected.connect(show_page)
	# --- Audio
	var p0 := _page()
	r_master = _slider(p0, 0.0, 1.0, 0.05, GameSettings.volume, func(v: float) -> void:
		GameSettings.volume = v
		GameSettings.apply())
	r_music = _slider(p0, 0.0, 1.0, 0.05, GameSettings.music_volume, func(v: float) -> void:
		GameSettings.music_volume = v
		GameSettings.apply())
	r_sfx = _slider(p0, 0.0, 1.0, 0.05, GameSettings.sfx_volume, func(v: float) -> void:
		GameSettings.sfx_volume = v
		GameSettings.apply())
	# --- Video / Text
	var p1 := _page()
	r_fullscreen = _choice(p1, GameSettings.fullscreen as int, func(i: int) -> void:
		GameSettings.fullscreen = i == 1
		GameSettings.apply_window())
	r_text = _choice(p1, GameSettings.text_size, func(i: int) -> void:
		GameSettings.text_size = i
		GameSettings.apply_text_size()
		_refit())
	# --- Controls
	var p2 := _page()
	r_mouse = _slider(p2, 0.0005, 0.01, 0.0005, GameSettings.mouse_sensitivity, func(v: float) -> void: GameSettings.mouse_sensitivity = v)
	r_mouse.fmt = func(v: float) -> String: return "%.1f" % (v * 1000.0)
	r_stick = _slider(p2, 0.5, 6.0, 0.25, GameSettings.stick_sensitivity, func(v: float) -> void: GameSettings.stick_sensitivity = v)
	r_stick.fmt = func(v: float) -> String: return "%.2f" % v
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 28)
	grid.add_theme_constant_override("v_separation", 0)
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p2.add_child(grid)
	for i in LEGEND.size():
		var l := Label.new()
		l.add_theme_font_size_override("font_size", ZUI.font_size(22))
		l.add_theme_color_override("font_color", ZUI.GOLD)
		l.custom_minimum_size = Vector2(150, 0)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		grid.add_child(l)
		_legend_labels.append(l)
		var k := Label.new()
		k.text = LEGEND[i][1]
		k.add_theme_font_size_override("font_size", ZUI.font_size(22))
		k.add_theme_color_override("font_color", ZUI.TEXT)
		k.custom_minimum_size = Vector2(300, 0)
		k.mouse_filter = Control.MOUSE_FILTER_IGNORE
		grid.add_child(k)
	# --- Language
	var p3 := _page()
	r_lang = _choice(p3, maxi(GameSettings.LOCALES.find(GameSettings.locale), 0), func(i: int) -> void:
		GameSettings.locale = GameSettings.LOCALES[i]
		GameSettings.apply()
		_retranslate())
	# --- Accessibility
	var p4 := _page()
	r_flash = _choice(p4, GameSettings.reduce_flash as int, func(i: int) -> void: GameSettings.reduce_flash = i == 1)
	r_sprint = _choice(p4, GameSettings.sprint_toggle as int, func(i: int) -> void: GameSettings.sprint_toggle = i == 1)
	_retranslate()
	show_page(0)

func _page() -> Control:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	v.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	v.custom_minimum_size = Vector2(900, 0)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.visible = false
	frame.body.add_child(v)
	pages.append(v)
	return v

func _slider(page: Control, lo: float, hi: float, step: float, val: float, cb: Callable) -> ZSlider:
	var s := ZSlider.new()
	s.min_value = lo
	s.max_value = hi
	s.step = step
	s.value = val
	s.value_changed.connect(cb)
	page.add_child(s)
	return s

func _choice(page: Control, sel: int, cb: Callable) -> ZChoice:
	var c := ZChoice.new()
	c.selected = sel
	c.options = ["", ""]
	c.selected_changed.connect(cb)
	page.add_child(c)
	return c

func _refit() -> void:
	for p in pages:
		for r in p.get_children():
			if r is ZRow:
				r.custom_minimum_size.y = ZUI.font_size(26) + 26
	for l in _legend_labels:
		l.add_theme_font_size_override("font_size", ZUI.font_size(22))
	frame.hint_label.add_theme_font_size_override("font_size", ZUI.font_size(22))

func _retranslate() -> void:
	frame.title_label.text = tr("opt_title")
	frame.set_close_text(tr("opt_close"))
	frame.hint_label.text = tr("opt_hint")
	frame.tabs.retranslate(TABS.map(func(t: Dictionary) -> String: return tr(t.text)))
	r_master.label_text = tr("opt_volume")
	r_music.label_text = tr("opt_music")
	r_sfx.label_text = tr("opt_sfx")
	r_fullscreen.label_text = tr("opt_fullscreen")
	r_fullscreen.set_options([tr("opt_off"), tr("opt_on")])
	r_text.label_text = tr("opt_text_size")
	r_text.set_options([tr("opt_text_normal"), tr("opt_text_large")])
	r_mouse.label_text = tr("opt_mouse")
	r_stick.label_text = tr("opt_stick")
	for i in LEGEND.size():
		_legend_labels[i].text = tr(LEGEND[i][0])
	r_lang.label_text = tr("opt_language")
	r_lang.set_options(["English", "Português (Brasil)"])
	r_flash.label_text = tr("opt_reduce_flash")
	r_flash.set_options([tr("opt_off"), tr("opt_on")])
	r_sprint.label_text = tr("opt_sprint_toggle")
	r_sprint.set_options([tr("opt_off"), tr("opt_on")])
	for p in pages:
		for r in p.get_children():
			if r is ZRow:
				r.queue_redraw()

func show_page(i: int) -> void:
	for j in pages.size():
		pages[j].visible = j == i
	frame.tabs.current = i
	for r in pages[i].get_children():
		if r is ZRow:
			r.grab_focus()
			break

func current_page() -> int:
	return frame.tabs.current

## Saves the settings and tells the owner. Safe to call twice.
func close() -> void:
	if _closing:
		return
	_closing = true
	GameSettings.save_settings()
	ZUI.snd_back()
	closed.emit()

func _unhandled_input(event: InputEvent) -> void:
	if _closing or not is_visible_in_tree():
		return
	if event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"pause"):
		get_viewport().set_input_as_handled()
		close()
	elif frame.tabs.handle_input(event):
		get_viewport().set_input_as_handled()
