shader_type spatial;
// The heavy line round anything printed in intaglio: the same shape, a little fatter, seen from inside.
render_mode unshaded, cull_front, shadows_disabled;

#include "res://shaders/engrave.gdshaderinc"
uniform vec3 ink : source_color = vec3(0.09, 0.12, 0.12);
uniform vec3 hidden : source_color = vec3(0.0);
uniform float width = 1.6;                 // pixels, at 720 high
uniform float push = 0.0;                  // metres further away, so it only shows round the outside of a group
uniform int form = 0;                      // 0 = round shapes, 1 = boxes, 2 = upright cylinders, 3 = baked into the mesh
uniform bool yields = false;               // cut away in front of him
uniform bool sewn = false;                 // several pieces in one mesh, and some of them have no line

varying vec3 place;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 stretch = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	vec3 out_dir = NORMAL;
	if (form == 1) out_dir = sign(VERTEX);
	if (form == 2) out_dir = vec3(normalize(VERTEX.xz + 0.00001).x, sign(VERTEX.y), normalize(VERTEX.xz + 0.00001).y);
	if (form == 3) out_dir = CUSTOM1.xyz;
	float away = -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z;
	float metres = width / 720.0 * 2.0 * away / abs(PROJECTION_MATRIX[1][1]);
	if (sewn) metres *= CUSTOM0.w;
	VERTEX += out_dir * metres / stretch;
	if (PROJECTION_MATRIX[3][3] > 0.5) VERTEX = vec3(0.0);      // the sun's own camera: outlines cast no shadow
	vec4 seen = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	seen.xyz *= 1.0 + push / max(0.1, -seen.z);
	POSITION = PROJECTION_MATRIX * seen;
}

void fragment() {
	if (yields && in_the_way(INV_VIEW_MATRIX[3].xyz, place, -1.0)) discard;
	ALBEDO = mix(gild(ink), mix(hidden * glowing(SCREEN_UV), GOLD_LEAF, gilt), blacklight);
}
