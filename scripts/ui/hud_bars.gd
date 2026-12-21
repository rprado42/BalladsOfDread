class_name HudBars
extends Control
## HUD bottom-left: health (heart, red) and stamina (bolt, gold). Follows a Vitals object; the stamina bar
## fades out while full, flashes grey when exhausted, health throbs when low.

var vitals: Vitals
var health_bar: ZBar
var stamina_bar: ZBar
var _stamina_alpha := 0.0
var _col: VBoxContainer

func _init(p_vitals: Vitals = null) -> void:
	vitals = p_vitals
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	col.offset_left = 24
	col.offset_bottom = -22
	col.offset_top = -92
	col.offset_right = 340
	col.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(col)
	_col = col
	add_to_group("hud_bars")
	health_bar = ZBar.new()
	health_bar.glyph = &"heart"
	col.add_child(health_bar)
	stamina_bar = ZBar.new()
	stamina_bar.glyph = &"bolt"
	stamina_bar.custom_minimum_size = Vector2(300, 24)
	stamina_bar.color_a = Color(0.95, 0.8, 0.35)
	stamina_bar.color_b = Color(0.55, 0.42, 0.12)
	col.add_child(stamina_bar)

## Viewport y of the top edge of the bars (subtitles and prompts keep above it).
func top_edge() -> float:
	return _col.global_position.y if _col != null and _col.is_inside_tree() else get_viewport_rect().size.y

func _process(_delta: float) -> void:
	if vitals == null:
		return
	health_bar.fraction = vitals.health_fraction()
	health_bar.pulse = vitals.low_health_factor() if not GameSettings.reduce_flash else 0.0
	health_bar.value_text = "%d" % ceili(vitals.health)
	stamina_bar.fraction = vitals.stamina_fraction()
	var busy := vitals.stamina_fraction() < 0.999 or vitals.sprinting
	_stamina_alpha = move_toward(_stamina_alpha, 1.0 if busy else 0.0, _delta * (4.0 if busy else 0.8))
	stamina_bar.modulate.a = 0.25 + 0.75 * _stamina_alpha
	if vitals.exhausted:
		stamina_bar.color_a = Color(0.6, 0.6, 0.62)
		stamina_bar.color_b = Color(0.3, 0.3, 0.33)
		stamina_bar.pulse = 1.0
	else:
		stamina_bar.color_a = Color(0.95, 0.8, 0.35)
		stamina_bar.color_b = Color(0.55, 0.42, 0.12)
		stamina_bar.pulse = 0.0
