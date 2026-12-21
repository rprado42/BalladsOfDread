class_name OptionsMenu
extends Control
## Language, master volume and control sensitivities. Emits `closed` on Back.

signal closed

var _title: Label
var _lang_label: Label
var _lang: OptionButton
var _vol_label: Label
var _vol: HSlider
var _music_label: Label
var _music: HSlider
var _sfx_label: Label
var _sfx: HSlider
var _mouse_label: Label
var _mouse: HSlider
var _stick_label: Label
var _stick: HSlider
var _text_label: Label
var _text_size: OptionButton
var _controls: Label
var _back: Button

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0, 0, 0, 0.88)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(520, 0)
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)
	_title = Label.new()
	_title.theme_type_variation = &"SubtitleLabel"
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_title)
	_lang_label = Label.new()
	box.add_child(_lang_label)
	_lang = OptionButton.new()
	_lang.add_item("English", 0)
	_lang.add_item("Português (Brasil)", 1)
	_lang.selected = maxi(GameSettings.LOCALES.find(GameSettings.locale), 0)
	_lang.item_selected.connect(_on_lang)
	box.add_child(_lang)
	_vol_label = Label.new()
	box.add_child(_vol_label)
	_vol = _slider(0.0, 1.0, 0.05, GameSettings.volume, _on_volume)
	box.add_child(_vol)
	_music_label = Label.new()
	box.add_child(_music_label)
	_music = _slider(0.0, 1.0, 0.05, GameSettings.music_volume, _on_music)
	box.add_child(_music)
	_sfx_label = Label.new()
	box.add_child(_sfx_label)
	_sfx = _slider(0.0, 1.0, 0.05, GameSettings.sfx_volume, _on_sfx)
	box.add_child(_sfx)
	_mouse_label = Label.new()
	box.add_child(_mouse_label)
	_mouse = _slider(0.0005, 0.01, 0.0005, GameSettings.mouse_sensitivity, _on_mouse)
	box.add_child(_mouse)
	_stick_label = Label.new()
	box.add_child(_stick_label)
	_stick = _slider(0.5, 6.0, 0.25, GameSettings.stick_sensitivity, _on_stick)
	box.add_child(_stick)
	_text_label = Label.new()
	box.add_child(_text_label)
	_text_size = OptionButton.new()
	_text_size.add_item("", 0)
	_text_size.add_item("", 1)
	_text_size.selected = GameSettings.text_size
	_text_size.item_selected.connect(_on_text_size)
	box.add_child(_text_size)
	_controls = Label.new()
	_controls.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_controls)
	_back = Button.new()
	_back.pressed.connect(_on_back)
	box.add_child(_back)
	_retranslate()
	_back.grab_focus()

func _slider(lo: float, hi: float, step: float, val: float, cb: Callable) -> HSlider:
	var s := HSlider.new()
	s.min_value = lo
	s.max_value = hi
	s.step = step
	s.value = val
	s.value_changed.connect(cb)
	return s

func _retranslate() -> void:
	_title.text = tr("opt_title")
	_lang_label.text = tr("opt_language")
	_vol_label.text = tr("opt_volume")
	_music_label.text = tr("opt_music")
	_sfx_label.text = tr("opt_sfx")
	_mouse_label.text = tr("opt_mouse")
	_stick_label.text = tr("opt_stick")
	_text_label.text = tr("opt_text_size")
	_text_size.set_item_text(0, tr("opt_text_normal"))
	_text_size.set_item_text(1, tr("opt_text_large"))
	_controls.text = "%s\n%s" % [tr("opt_controls_title"), tr("opt_controls_text")]
	_back.text = tr("opt_back")

func _on_lang(idx: int) -> void:
	GameSettings.locale = GameSettings.LOCALES[idx]
	GameSettings.apply()
	_retranslate()

func _on_text_size(idx: int) -> void:
	GameSettings.text_size = idx
	GameSettings.apply_text_size()

func _on_volume(v: float) -> void:
	GameSettings.volume = v
	GameSettings.apply()

func _on_music(v: float) -> void:
	GameSettings.music_volume = v
	GameSettings.apply()

func _on_sfx(v: float) -> void:
	GameSettings.sfx_volume = v
	GameSettings.apply()

func _on_mouse(v: float) -> void:
	GameSettings.mouse_sensitivity = v

func _on_stick(v: float) -> void:
	GameSettings.stick_sensitivity = v

func _on_back() -> void:
	GameSettings.save_settings()
	closed.emit()
