shader_type spatial;
// The other buildings, at night, as an engraver would cut them: black, with the light picked out. One mesh, one
// draw. Only the sides the camera can ever see are in it. UV is metres across and down a wall from its top left,
// UV2 is how big the wall is, and COLOR is which building it is, what kind of face, and how bright its side is.
render_mode unshaded, cull_disabled;
#include "res://shaders/engrave.gdshaderinc"

uniform vec3 dark : source_color = vec3(0.03, 0.05, 0.05);
uniform vec3 pale : source_color = vec3(0.8, 0.82, 0.74);
uniform vec3 glow : source_color = vec3(0.1, 0.8, 0.6);       // the floor's neon, in the street and a window here and there
uniform float street = -0.9;
varying vec3 at;
varying vec4 who;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	who = COLOR;
}

float odd(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float hair(float d, float wide, float f) { return 1.0 - smoothstep(wide, wide + f, d); }

// Somebody else's floor, seen from above: nine rooms, one of them lit, and a dot paying its way across.
vec3 someone(vec2 q, float seed) {
	float when = TIME * 0.045 + seed * 7.0;
	float along = fract(when) * 5.0;
	float ways = odd(vec2(seed, floor(when)));
	vec2 from = vec2(-1.5, -1.0);
	vec2 to = vec2(-1.0);
	for (int i = 0; i < 5; i++) {
		if (along < 1.0 || i == 4) break;
		along -= 1.0;
		from = to;
		ways = fract(ways * 7.31);
		bool right = to.y > 0.5 || (to.x < 0.5 && ways > 0.5);
		to += right ? vec2(1.0, 0.0) : vec2(0.0, 1.0);
	}
	vec2 here = mix(from, to, clamp(along * 1.4 - 0.2, 0.0, 1.0));
	vec2 room = abs(q - floor(here + 0.5));
	vec2 inner = abs(abs(q) - 0.5);
	float f = max(fwidth(q.x), fwidth(q.y)) * 1.2;
	return vec3(hair(min(inner.x, inner.y), 0.02, f), step(max(room.x, room.y), 0.5), hair(length(q - here), 0.13, f));
}

void fragment() {
	float away = length(at.xz);
	float f = max(fwidth(UV.x), fwidth(UV.y)) * 1.2;
	vec2 edge = min(UV, UV2 - UV);
	float line = 0.0;             // what's cut in pale ink
	float window = 0.0;
	float neon = 0.0;
	float tone = who.b;           // how much of the wall's own engraving shows
	if (who.g < 0.25) {           // a wall: piers all the way up, windows between them, a bright edge at the top
		float pier = abs(fract(UV.x / 1.1 + 0.5) - 0.5) * 1.1;
		line = 0.5 * hair(pier, 0.035, f) * (1.0 - smoothstep(0.10, 0.3, f));
		line = max(line, hair(min(edge.x, UV.y), 0.05, f));
		line = max(line, 0.6 * hair(abs(UV.y - 0.34), 0.03, f));
		vec2 cell = vec2(floor(UV.x / 1.1), floor((UV.y - 0.5) / 0.95));
		vec2 in_cell = vec2(fract(UV.x / 1.1) - 0.5, fract((UV.y - 0.5) / 0.95) - 0.5);
		float pane = (1.0 - smoothstep(0.24, 0.24 + f, abs(in_cell.x))) * (1.0 - smoothstep(0.30, 0.30 + f, abs(in_cell.y))) * step(0.5, UV.y);
		float pick = odd(cell + who.r * 91.7);
		float on = step(0.80, pick);
		window = pane * mix(0.10, 0.85, on) * mix(0.55, 1.0, fract(pick * 37.0));
		neon = pane * step(0.965, pick);
	} else if (who.g < 0.5) {     // a step in the roof
		line = hair(min(edge.x, edge.y), 0.05, f);
		line = max(line, 0.45 * hair(abs(min(edge.x, edge.y) - 0.28), 0.025, f));
	} else if (who.g < 0.75) {    // somebody's floor
		vec3 them = someone((UV / UV2 - 0.5) * 3.0, who.r);
		line = max(hair(min(edge.x, edge.y), 0.07, f), them.x * 0.6);
		window = them.y * 0.42;
		line = max(line, them.z);
	} else neon = 1.0;            // the light on a mast
	float u = (who.g < 0.25 ? at.y : (at.x + at.z) * 0.7071) * line_rate(5.0, -VERTEX.z, VIEWPORT_SIZE.y, PROJECTION_MATRIX[1][1]);
	float cut = smoothstep(0.70, 0.95, comb(u)) * tone;
	float found = searchlight(at.xz, TIME);
	float far = 1.0 - smoothstep(34.0, 74.0, away);
	float low = 1.0 - smoothstep(0.0, 9.0, at.y - street);        // the street lights everything from underneath
	vec3 c = dark * (0.55 + 0.5 * tone) + glow * 0.10 * low * low;
	c = mix(c, pale, clamp(cut * (0.20 + 0.5 * found) + line * (0.34 + 0.4 * found), 0.0, 1.0));
	c = mix(c, pale * vec3(1.0, 0.93, 0.74), window * 0.55);
	c = mix(c, glow, neon * 0.9);
	c = mix(dark * 0.8, c, far);
	ALBEDO = mix(c, dark * 0.12 + glow * neon * glowing(SCREEN_UV), blacklight);
	ALBEDO = mix(ALBEDO, GOLD_LEAF * line, blacklight * gilt);
}
