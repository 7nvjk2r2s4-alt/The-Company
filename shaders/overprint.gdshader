shader_type spatial;
// The Courier is never lost behind anything. Where something stands in front of them they are printed on
// top of it, in ruled lines of their own red.
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_back, shadows_disabled, fog_disabled;
global uniform float blacklight;
global uniform vec4 him;                    // where they stand, and how wide they are
uniform sampler2D depth_map : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec3 ink : source_color = vec3(0.886, 0.278, 0.169);

void fragment() {
	vec4 there = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depth_map, SCREEN_UV).r * 2.0 - 1.0, 1.0);
	float covered = -VERTEX.z + there.z / there.w;          // how far in front of them the nearest thing is
	float px = VIEWPORT_SIZE.y / 720.0;
	float line = abs(fract((FRAGCOORD.x + FRAGCOORD.y) / (4.6 * px)) - 0.5) * 2.0;
	vec2 aside = (INV_VIEW_MATRIX * vec4(there.xyz / there.w, 1.0)).xz - him.xz;
	if (covered < 0.15 || length(aside) < him.w) discard;    // their own arm doesn't count
	ALBEDO = ink;
	ALPHA = smoothstep(0.30, 0.42, line) * (1.0 - blacklight);
}
