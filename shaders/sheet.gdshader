shader_type spatial;
// A loose form: a pale sheet with a dark edge and a few lines of print.
render_mode unshaded, cull_disabled;
global uniform float blacklight;
uniform float rows = 5.0;
void fragment() {
	vec2 e = min(UV, 1.0 - UV);
	float edge = 1.0 - smoothstep(0.05, 0.08, min(e.x * 1.4, e.y));
	float row = step(0.55, fract(UV.y * rows)) * step(0.16, e.x) * step(0.14, e.y) * step(UV.x, 0.86 - 0.35 * step(0.8, UV.y));
	vec3 page = mix(vec3(0.95, 0.91, 0.80), vec3(0.03, 0.06, 0.055), max(edge, row * 0.75));
	ALBEDO = mix(page, vec3(0.02, 0.03, 0.06) + row * vec3(0.1, 0.4, 0.6), blacklight);
}
