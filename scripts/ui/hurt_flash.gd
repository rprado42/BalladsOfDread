class_name HurtFlash
extends ColorRect
## Red screen-edge vignette: a quick flash when the player is hit plus a slow throb at low health.
## "Reduce screen flash" (Accessibility) caps the strength and removes the throb.

const FLASH_TIME := 0.9
const SHADER_CODE := """
shader_type canvas_item;
uniform float intensity : hint_range(0.0, 1.0) = 0.0;
void fragment() {
	vec2 uv = (UV - 0.5) * vec2(1.0, 0.85);
	float d = length(uv) * 1.55;
	float v = smoothstep(0.30, 1.0, d);
	COLOR = vec4(0.62, 0.02, 0.02, clamp((v * 0.9 + 0.10) * intensity, 0.0, 1.0));
}
"""

var vitals: Vitals
var _flash := 0.0
var _t := 0.0
var strength := 0.0  # last computed intensity (for tests)

func _init(p_vitals: Vitals = null) -> void:
	vitals = p_vitals
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var sh := Shader.new()
	sh.code = SHADER_CODE
	var m := ShaderMaterial.new()
	m.shader = sh
	material = m
	color = Color.WHITE

func hit(amount := 30.0) -> void:
	_flash = clampf(0.55 + amount / 60.0, 0.0, 1.0)

func compute(delta_flash: float, low: float, t: float, reduce: bool) -> float:
	var s := delta_flash
	if not reduce:
		s += low * (0.28 + 0.12 * sin(t * 6.0))
	return clampf(s, 0.0, 0.45 if reduce else 1.0)

func _process(delta: float) -> void:
	_t += delta
	_flash = maxf(0.0, _flash - delta / FLASH_TIME)
	var low := vitals.low_health_factor() if vitals != null else 0.0
	strength = compute(_flash, low, _t, GameSettings.reduce_flash)
	(material as ShaderMaterial).set_shader_parameter("intensity", strength)
	visible = strength > 0.003
