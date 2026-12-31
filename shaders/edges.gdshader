shader_type spatial;
// The engraver's outline: a fine line wherever two surfaces meet or one passes in front of another.
// Covers the whole screen and works from depth alone. Along a flat surface 1/depth changes evenly, so any
// unevenness is an edge.
render_mode unshaded, cull_disabled, depth_test_disabled, shadows_disabled, fog_disabled;
global uniform float blacklight;
global uniform float gilt;
global uniform vec4 him;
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
	// The Courier has an outline of his own, and from far away two sets of lines would only clog him.
	vec4 there = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, c * 2.0 - 1.0, 1.0);
	vec3 spot = (INV_VIEW_MATRIX * vec4(there.xyz / there.w, 1.0)).xyz - him.xyz;
	if (spot.y > 0.05 && spot.y < 4.0 && length(spot.xz) < him.w) uneven *= 1.0 - smoothstep(24.0, 38.0, -there.z / there.w);
	ALBEDO = mix(ink, mix(vec3(0.79, 0.54, 0.06), vec3(0.98, 0.72, 0.16), blacklight), gilt);
	ALPHA = smoothstep(0.00035, 0.0012, uneven) * strength * max(1.0 - blacklight, gilt);
}
