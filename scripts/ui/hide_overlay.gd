class_name HideOverlay
extends CanvasLayer
## What the player sees from inside a hiding spot: dark wood closing in, a narrow slit between slats, a vignette that
## tightens while holding breath, a small breath meter and a hint line. Pure presentation: Player feeds `set_state`.

const SHADER := """
shader_type canvas_item;
uniform float amount = 0.0;  // 0 = open view, 1 = fully inside
uniform float tight = 0.0;   // 0..1 holding breath: the slit narrows a little and the vignette deepens
uniform float aspect = 1.7778;
float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
	vec2 uv = UV;
	float dy = abs(uv.y - 0.5);
	float dx = abs(uv.x - 0.5);
	float slit_h = mix(0.62, 0.115, amount) * (1.0 - 0.28 * tight);
	float slit_w = mix(0.8, 0.44, amount);
	float open_y = smoothstep(slit_h + 0.012, slit_h - 0.012, dy);
	float open_x = smoothstep(slit_w + 0.012, slit_w - 0.012, dx);
	float open_a = open_y * open_x;
	// vertical slats across the opening (dark bars with a lit edge)
	float f = fract(uv.x * 9.0 + 0.5);
	float bar = smoothstep(0.075, 0.055, abs(f - 0.5)) * amount;
	vec3 wood = vec3(0.045, 0.03, 0.02) * (0.7 + 0.5 * hash(floor(uv * vec2(90.0, 30.0))));
	wood += vec3(0.05, 0.035, 0.02) * step(0.5, fract(uv.x * 60.0 + sin(uv.y * 7.0) * 0.3)) * 0.4;
	// vignette inside the slit
	float vig = smoothstep(0.0, 1.0, length(vec2(dx * 1.1, dy * 2.6)));
	float dark = clamp(vig * (0.55 + 0.35 * tight) , 0.0, 0.9);
	vec3 col = wood;
	float a = 1.0 - open_a;
	a = max(a, bar * open_a);
	a = max(a, dark * open_a * amount);
	COLOR = vec4(col, a);
}
"""

var _rect: ColorRect
var _mat: ShaderMaterial
var _bar_bg: ColorRect
var _bar: ColorRect
var _hint: Label
var _amount := 0.0
var _frac := 1.0
var _holding := false

func _init() -> void:
	layer = 6
	process_mode = Node.PROCESS_MODE_PAUSABLE
	_rect = ColorRect.new()
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	var sh := Shader.new()
	sh.code = SHADER
	_mat = ShaderMaterial.new()
	_mat.shader = sh
	_rect.material = _mat
	add_child(_rect)
	_bar_bg = ColorRect.new()
	_bar_bg.color = Color(0, 0, 0, 0.55)
	_bar_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar_bg.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_bar_bg.size = Vector2(220, 10)
	_bar_bg.position = Vector2(-110, -150)
	add_child(_bar_bg)
	_bar = ColorRect.new()
	_bar.color = Color(0.86, 0.82, 0.62)
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.position = Vector2(2, 2)
	_bar.size = Vector2(216, 6)
	_bar_bg.add_child(_bar)
	_hint = Label.new()
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.add_theme_font_size_override("font_size", 20)
	_hint.add_theme_color_override("font_color", Color(0.92, 0.88, 0.76))
	_hint.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	_hint.add_theme_constant_override("outline_size", 6)
	_hint.size = Vector2(900, 30)
	_hint.position = Vector2(-450, -190)
	add_child(_hint)
	visible = false

func show_hint(on: bool) -> void:
	visible = on
	if on:
		_hint.text = tr("hide_hint")

## amount 0..1 (transition), holding breath, breath meter fraction 0..1.
func set_state(amount: float, holding: bool, frac: float) -> void:
	_amount = amount
	_holding = holding
	_frac = frac
	_mat.set_shader_parameter("amount", amount)
	_mat.set_shader_parameter("tight", 1.0 if holding else 0.0)
	_bar_bg.visible = amount > 0.95
	_hint.visible = amount > 0.95
	_bar.size.x = 216.0 * clampf(frac, 0.0, 1.0)
	_bar.color = Color(0.95, 0.9, 0.7) if holding else (Color(0.8, 0.35, 0.3) if frac < 0.25 else Color(0.62, 0.6, 0.5))
