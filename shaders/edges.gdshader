shader_type spatial;
// The engraver's outline: a fine line wherever two surfaces meet or one passes in front of another.
// Covers the whole screen and works from depth alone. Along a flat surface 1/depth changes evenly, so any
// unevenness is an edge.
render_mode unshaded, cull_disabled, depth_test_disabled, shadows_disabled, fog_disabled;
global uniform float blacklight;
uniform sampler2D depth_map : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec3 ink : source_color = vec3(0.1, 0.15, 0.14);
uniform float strength = 0.8;

void vertex() { POSITION = vec4(VERTEX.xy, 0.5, 1.0); }

void fragment() {
	vec2 px = max(1.0, VIEWPORT_SIZE.y / 720.0 * 0.8) / VIEWPORT_SIZE;
	float c = texture(depth_map, SCREEN_UV).r;
	float l = texture(depth_map, SCREEN_UV - vec2(px.x, 0.0)).r;
	float r = texture(depth_map, SCREEN_UV + vec2(px.x, 0.0)).r;
	float u = texture(depth_map, SCREEN_UV - vec2(0.0, px.y)).r;
	float d = texture(depth_map, SCREEN_UV + vec2(0.0, px.y)).r;
	float uneven = (abs(l + r - 2.0 * c) + abs(u + d - 2.0 * c)) / max(c, 0.00001);
	ALBEDO = ink;
	ALPHA = smoothstep(0.00035, 0.0012, uneven) * strength * (1.0 - blacklight);
}
