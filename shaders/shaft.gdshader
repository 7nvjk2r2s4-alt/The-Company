shader_type spatial;
// A beam of light you can see in the haze, thin and hard-edged. UV.x is across it, UV.y how far along.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://shaders/engrave.gdshaderinc"
uniform vec3 color : source_color = vec3(0.8, 0.9, 0.8);
uniform float strength = 0.10;
uniform float sweep = -1.0;           // which searchlight it follows, or -1 for one that stays put
uniform float width = 4.0;
void vertex() {
	if (sweep >= 0.0) {
		// From a roof a long way off to wherever its pool of light is.
		vec3 from = NODE_POSITION_WORLD;
		vec2 to = beam_at(sweep, TIME);
		vec3 along = vec3(to.x, from.y - 14.0, to.y) - from;
		vec3 side = normalize(cross(along, CAMERA_POSITION_WORLD - from));
		VERTEX = along * UV.y + side * (UV.x - 0.5) * mix(0.5, width * 2.0, UV.y);
	}
}
void fragment() {
	float x = abs(UV.x - 0.5) * 2.0;
	float body = (1.0 - smoothstep(0.86, 1.0, x)) * (0.55 + 0.45 * x);
	ALBEDO = color * strength * body * (1.0 - blacklight) * mix(1.0, 0.25, UV.y);
}
