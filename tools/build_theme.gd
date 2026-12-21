extends SceneTree
## Builds res://assets/ui/theme.tres from Kenney UI Adventure pack art (CC0) + Alegreya / Cinzel fonts (OFL).
## Run: godot --headless -s tools/build_theme.gd   (after `--import`)

const K := "res://assets/ui/kenney/"
const TEXT := Color(0.93, 0.87, 0.72)
const TEXT_HOVER := Color(1.0, 0.97, 0.85)
const TEXT_DIM := Color(0.72, 0.66, 0.56)

func _initialize() -> void:
	await process_frame
	var t := Theme.new()
	var font: Font = load("res://assets/fonts/Alegreya.ttf")
	var bold := FontVariation.new()
	bold.base_font = font
	bold.variation_opentype = {"wght": 700}
	var title := FontVariation.new()
	title.base_font = load("res://assets/fonts/Cinzel.ttf")
	title.variation_opentype = {"wght": 700}
	t.default_font = font
	t.default_font_size = 24
	# ---- Label
	t.set_color("font_color", "Label", TEXT)
	t.set_color("font_shadow_color", "Label", Color(0, 0, 0, 0.85))
	t.set_constant("shadow_offset_x", "Label", 2)
	t.set_constant("shadow_offset_y", "Label", 2)
	t.set_color("font_outline_color", "Label", Color(0, 0, 0, 0.95))
	t.set_constant("outline_size", "Label", 5)
	# title variation
	t.add_type("TitleLabel")
	t.set_type_variation("TitleLabel", "Label")
	t.set_font("font", "TitleLabel", title)
	t.set_font_size("font_size", "TitleLabel", 76)
	t.set_color("font_color", "TitleLabel", Color(0.8, 0.12, 0.1))
	t.set_color("font_shadow_color", "TitleLabel", Color(0, 0, 0, 0.95))
	t.set_constant("shadow_offset_x", "TitleLabel", 4)
	t.set_constant("shadow_offset_y", "TitleLabel", 4)
	t.set_constant("outline_size", "TitleLabel", 8)
	t.add_type("SubtitleLabel")
	t.set_type_variation("SubtitleLabel", "Label")
	t.set_font("font", "SubtitleLabel", bold)
	t.set_font_size("font_size", "SubtitleLabel", 30)
	t.set_color("font_color", "SubtitleLabel", Color(0.75, 0.68, 0.55))
	# ---- Button / OptionButton
	for ty in ["Button", "OptionButton"]:
		t.set_stylebox("normal", ty, _sb("buttonLong_brown", 12, 22, 12))
		t.set_stylebox("hover", ty, _sb("buttonLong_beige", 12, 22, 12))
		t.set_stylebox("pressed", ty, _sb("buttonLong_brown_pressed", 12, 22, 12))
		t.set_stylebox("focus", ty, _sb("buttonLong_beige", 12, 22, 12))
		var dis := _sb("buttonLong_brown", 12, 22, 12)
		dis.modulate_color = Color(0.5, 0.5, 0.5, 0.8)
		t.set_stylebox("disabled", ty, dis)
		t.set_font("font", ty, bold)
		t.set_font_size("font_size", ty, 28)
		t.set_color("font_color", ty, TEXT)
		t.set_color("font_hover_color", ty, Color(0.15, 0.09, 0.04))  # on the light (beige) hover plate
		t.set_color("font_focus_color", ty, Color(0.15, 0.09, 0.04))
		t.set_color("font_pressed_color", ty, TEXT_HOVER)
		t.set_color("font_disabled_color", ty, TEXT_DIM)
		t.set_color("font_outline_color", ty, Color(0, 0, 0, 0.6))
		t.set_constant("outline_size", ty, 0)
	# ---- Panels
	t.set_stylebox("panel", "Panel", _sb("panel_brown", 18, 20, 18))
	t.set_stylebox("panel", "PanelContainer", _sb("panel_brown", 18, 20, 18))
	t.add_type("ParchmentPanel")
	t.set_type_variation("ParchmentPanel", "PanelContainer")
	t.set_stylebox("panel", "ParchmentPanel", _sb("panel_beige", 18, 26, 18))
	t.add_type("ParchmentLabel")
	t.set_type_variation("ParchmentLabel", "Label")
	t.set_color("font_color", "ParchmentLabel", Color(0.22, 0.14, 0.07))
	t.set_color("font_shadow_color", "ParchmentLabel", Color(1, 1, 1, 0.0))
	t.set_constant("outline_size", "ParchmentLabel", 0)
	t.set_font("font", "ParchmentLabel", bold)
	# ---- Sliders
	var track := _sb("barBack_horizontalMid", 6, 6, 6)
	track.content_margin_top = 8
	track.content_margin_bottom = 8
	var fill := _sb("barRed_horizontalMid", 6, 6, 6)
	t.set_stylebox("slider", "HSlider", track)
	t.set_stylebox("grabber_area", "HSlider", fill)
	t.set_stylebox("grabber_area_highlight", "HSlider", fill)
	var knob: Texture2D = load(K + "iconCircle_beige.png")
	t.set_icon("grabber", "HSlider", knob)
	t.set_icon("grabber_highlight", "HSlider", knob)
	t.set_icon("grabber_disabled", "HSlider", knob)
	t.set_constant("center_grabber", "HSlider", 0)
	# ---- Popups (OptionButton lists)
	t.set_stylebox("panel", "PopupMenu", _sb("panel_brown", 14, 14, 14))
	t.set_stylebox("hover", "PopupMenu", _sb("buttonLong_beige", 10, 12, 10))
	t.set_color("font_color", "PopupMenu", TEXT)
	t.set_color("font_hover_color", "PopupMenu", Color(0.15, 0.09, 0.04))
	# ---- misc
	t.set_stylebox("panel", "TooltipPanel", _sb("panel_brown", 10, 10, 10))
	t.set_font_size("normal_font_size", "RichTextLabel", 24)
	t.set_font_size("bold_font_size", "RichTextLabel", 24)
	t.set_color("font_color", "RichTextLabel", TEXT)
	t.set_color("default_color", "RichTextLabel", TEXT)
	print("theme save: ", ResourceSaver.save(t, "res://assets/ui/theme.tres"))
	quit()

## 9-patch box from a Kenney PNG. m = nine-patch edge, content margins h/v.
func _sb(tex: String, m: int, hpad: int, vpad: int) -> StyleBoxTexture:
	var s := StyleBoxTexture.new()
	s.texture = load(K + tex + ".png")
	s.texture_margin_left = m
	s.texture_margin_right = m
	s.texture_margin_top = m
	s.texture_margin_bottom = m
	s.content_margin_left = hpad
	s.content_margin_right = hpad
	s.content_margin_top = vpad
	s.content_margin_bottom = vpad
	return s
