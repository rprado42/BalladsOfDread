class_name GameSettings
extends RefCounted
## User options persisted in user://settings.cfg and applied at runtime.

const LOCALES: Array[String] = ["en", "pt_BR"]

static var path := "user://settings.cfg"
static var locale := ""
static var volume := 0.8  # linear 0..1
static var mouse_sensitivity := 0.0025
static var stick_sensitivity := 2.5

static func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		locale = _default_locale()
		return
	locale = str(cfg.get_value("game", "locale", _default_locale()))
	if not LOCALES.has(locale):
		locale = _default_locale()
	volume = clampf(float(cfg.get_value("game", "volume", volume)), 0.0, 1.0)
	mouse_sensitivity = clampf(float(cfg.get_value("controls", "mouse", mouse_sensitivity)), 0.0005, 0.01)
	stick_sensitivity = clampf(float(cfg.get_value("controls", "stick", stick_sensitivity)), 0.5, 6.0)

static func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("game", "locale", locale)
	cfg.set_value("game", "volume", volume)
	cfg.set_value("controls", "mouse", mouse_sensitivity)
	cfg.set_value("controls", "stick", stick_sensitivity)
	cfg.save(path)

static func apply() -> void:
	if locale == "":
		locale = _default_locale()
	TranslationServer.set_locale(locale)
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(volume, 0.0001)))

static func apply_to_player(p: Player) -> void:
	p.mouse_sensitivity = mouse_sensitivity
	p.stick_sensitivity = stick_sensitivity

static func _default_locale() -> String:
	return "pt_BR" if OS.get_locale().begins_with("pt") else "en"
