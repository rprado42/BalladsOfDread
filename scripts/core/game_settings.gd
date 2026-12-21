class_name GameSettings
extends RefCounted
## User options persisted in user://settings.cfg and applied at runtime.

const LOCALES: Array[String] = ["en", "pt_BR"]

static var path := "user://settings.cfg"
static var locale := ""
static var volume := 0.8  # master, linear 0..1
static var music_volume := 1.0
static var sfx_volume := 1.0  # also drives the Ambience bus
static var mouse_sensitivity := 0.0025
static var stick_sensitivity := 2.5
## Text size option: 0 = Normal, 1 = Large.
const TEXT_SCALES: Array[float] = [1.0, 1.25]
static var text_size := 0
static var sprint_toggle := false  # Accessibility: press Sprint to toggle instead of holding
static var reduce_flash := false  # Accessibility: gentler hurt flash
static var fullscreen := false
static var _theme_base := {}  # "Type/name" -> base font size, captured once from the project theme

static func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		locale = _default_locale()
		return
	locale = str(cfg.get_value("game", "locale", _default_locale()))
	if not LOCALES.has(locale):
		locale = _default_locale()
	volume = clampf(float(cfg.get_value("game", "volume", volume)), 0.0, 1.0)
	music_volume = clampf(float(cfg.get_value("game", "music_volume", music_volume)), 0.0, 1.0)
	sfx_volume = clampf(float(cfg.get_value("game", "sfx_volume", sfx_volume)), 0.0, 1.0)
	text_size = clampi(int(cfg.get_value("game", "text_size", text_size)), 0, TEXT_SCALES.size() - 1)
	sprint_toggle = bool(cfg.get_value("access", "sprint_toggle", sprint_toggle))
	reduce_flash = bool(cfg.get_value("access", "reduce_flash", reduce_flash))
	fullscreen = bool(cfg.get_value("game", "fullscreen", fullscreen))
	mouse_sensitivity = clampf(float(cfg.get_value("controls", "mouse", mouse_sensitivity)), 0.0005, 0.01)
	stick_sensitivity = clampf(float(cfg.get_value("controls", "stick", stick_sensitivity)), 0.5, 6.0)

static func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("game", "locale", locale)
	cfg.set_value("game", "volume", volume)
	cfg.set_value("game", "music_volume", music_volume)
	cfg.set_value("game", "sfx_volume", sfx_volume)
	cfg.set_value("game", "text_size", text_size)
	cfg.set_value("access", "sprint_toggle", sprint_toggle)
	cfg.set_value("access", "reduce_flash", reduce_flash)
	cfg.set_value("game", "fullscreen", fullscreen)
	cfg.set_value("controls", "mouse", mouse_sensitivity)
	cfg.set_value("controls", "stick", stick_sensitivity)
	cfg.save(path)

static func apply() -> void:
	if locale == "":
		locale = _default_locale()
	TranslationServer.set_locale(locale)
	AudioBuses.apply(volume, music_volume, sfx_volume)
	apply_text_size()

## Window mode; skipped on headless servers (tests / CI).
static func apply_window() -> void:
	if DisplayServer.get_name() == "headless":
		return
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)

static func text_scale() -> float:
	return TEXT_SCALES[clampi(text_size, 0, TEXT_SCALES.size() - 1)]

## Pixel size for hand-sized UI text (base value at Normal) honouring the Text size option.
static func font_px(base: int) -> int:
	return roundi(base * text_scale())

## Rescales every font size of the project theme from its captured Normal values.
static func apply_text_size() -> void:
	var t := ThemeDB.get_project_theme()
	if t == null:
		return
	if _theme_base.is_empty():
		_theme_base["_default"] = t.default_font_size
		for ty in t.get_font_size_type_list():
			for n in t.get_font_size_list(ty):
				_theme_base["%s/%s" % [ty, n]] = t.get_font_size(n, ty)
	var k := text_scale()
	t.default_font_size = roundi(_theme_base["_default"] * k)
	for key in _theme_base:
		if key == "_default":
			continue
		var parts: PackedStringArray = key.split("/")
		t.set_font_size(parts[1], parts[0], roundi(_theme_base[key] * k))

static func apply_to_player(p: Player) -> void:
	p.mouse_sensitivity = mouse_sensitivity
	p.stick_sensitivity = stick_sensitivity

static func _default_locale() -> String:
	return "pt_BR" if OS.get_locale().begins_with("pt") else "en"
