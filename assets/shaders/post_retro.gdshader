shader_type canvas_item;
// Retro post: low internal resolution (pixelation), colour posterise, film grain, vignette.
// Drawn on a CanvasLayer below the HUD so UI stays crisp.
uniform sampler2D screen_tex : hint_screen_texture, filter_nearest, repeat_disable;
uniform vec2 pixel_res = vec2(480.0, 270.0);
uniform float levels = 40.0;
uniform float grain = 0.07;
uniform float vignette = 0.55;
uniform vec3 tint = vec3(1.0, 0.97, 0.93);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 uv = (floor(SCREEN_UV * pixel_res) + 0.5) / pixel_res;
	vec3 c = texture(screen_tex, uv).rgb;
	float n = hash(floor(SCREEN_UV * pixel_res) + floor(TIME * 24.0) * 17.31) - 0.5;
	c += n * grain;
	c *= tint;
	c = floor(c * levels + 0.5) / levels;
	float v = distance(SCREEN_UV, vec2(0.5));
	c *= 1.0 - smoothstep(0.35, 0.95, v) * vignette;
	COLOR = vec4(c, 1.0);
}
