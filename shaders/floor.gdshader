shader_type spatial;
// Office floors, printed in the floor's own color. Laid out by world position, so they line up between rooms.
render_mode ambient_light_disabled, specular_disabled;
#include "res://shaders/engrave.gdshaderinc"

uniform vec3 paper : source_color = vec3(0.94, 0.89, 0.80);
uniform vec3 ink : source_color = vec3(0.4, 0.5, 0.45);
uniform vec3 hidden : source_color = vec3(0.2, 0.9, 0.7);
uniform int pattern = 0;       // 0 lino, 1 planks, 2 raised floor, 3 marquetry, 4 carpet
uniform vec3 dim : source_color = vec3(0.7, 0.68, 0.6);      // the same paper with nobody in the room
uniform float lit[9];          // the room he is in is cleaner paper; row by row, by where they are

varying vec3 at;
varying vec4 lines;
varying float base_tone;
varying vec3 sheet;            // the paper in this room
varying float stroke;          // drawn lines: joints, borders
varying vec3 cut;              // the ink here: a room with nobody in it is nearly all ink
varying float here;            // how lit this room is
varying float moon;            // light through the blinds of an outside wall
uniform vec3 dusk : source_color = vec3(0.05, 0.08, 0.075);

void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

float hair(float d, float w, float f) { return 1.0 - smoothstep(w, w + f, d); }

// What comes in through the windows of the two outside walls and lies across a dark floor in stripes: how
// far in from the wall, how far along it, and how the light leans.
float blinds(float in_from, float along, float f) {
	float slid = along + in_from * 0.62;
	float pane = abs(abs(mod(slid + 3.0, 6.0) - 3.0) - 1.45);
	float deep = smoothstep(0.55, 0.55 + f, in_from) * (1.0 - smoothstep(3.1, 3.1 + f, in_from));
	float slat = smoothstep(0.34, 0.34 + f * 5.0, comb(in_from * 2.6));
	return deep * slat * (1.0 - smoothstep(0.60, 0.60 + f, pane)) * smoothstep(0.03, 0.03 + f, pane);
}

void fragment() {
	vec2 p = at.xz;
	vec2 fw = fwidth(p);
	float f = max(fw.x, fw.y) * 1.2;
	float a = (p.x + p.y) * 0.7071;
	float b = (p.x - p.y) * 0.7071;
	float tone = 0.86;
	stroke = 0.0;
	vec2 room = mod(p + 3.0, 6.0) - 3.0;             // from the middle of this room
	if (pattern == 0) {                              // checked lino, the dark squares hatched the other way
		vec2 cell = floor(p);
		bool odd = mod(cell.x + cell.y, 2.0) > 0.5;
		tone = odd ? 0.80 : 1.0;
		if (odd) a = b;
		vec2 e = min(fract(p), 1.0 - fract(p));
		stroke = 0.5 * hair(min(e.x, e.y), 0.008, f);
	} else if (pattern == 1) {                       // planks
		float row = floor(p.y / 0.5);
		float shift = fract(sin(row * 12.9898) * 43758.5) * 3.0;
		float plank = floor((p.x + shift) / 2.4);
		float pick = fract(sin(dot(vec2(row, plank), vec2(12.98, 78.23))) * 43758.5);
		tone = 0.72 + 0.2 * pick;
		a = p.y + 0.05 * sin(p.x * 2.3 + pick * 9.0);
		float ex = abs(fract((p.x + shift) / 2.4) - 0.5) * 2.4;
		stroke = max(hair(abs(fract(p.y / 0.5) - 0.5) * -0.5 + 0.25, 0.008, f), hair(1.2 - ex, 0.008, f));
	} else if (pattern == 2) {                       // raised computer floor: big panels with round holes
		vec2 cell = floor(p / 1.5);
		bool grille = fract(sin(dot(cell, vec2(12.98, 78.23))) * 43758.5) > 0.62;
		vec2 e = min(fract(p / 1.5), 1.0 - fract(p / 1.5)) * 1.5;
		tone = 0.88;
		a = p.x;
		stroke = hair(min(e.x, e.y), 0.02, f);
		if (grille) {
			vec2 dotp = (fract(p * 4.0) - 0.5) / 4.0;
			stroke = max(stroke, hair(length(dotp), 0.055, f) * step(0.14, min(e.x, e.y)));
		}
	} else if (pattern == 3) {                       // showroom marquetry: diamonds in diamonds
		vec2 q = vec2(p.x + p.y, p.x - p.y) * 0.5;
		vec2 c = abs(fract(q) - 0.5);
		float d = max(c.x, c.y);
		tone = d < 0.17 ? 0.55 : (d < 0.33 ? 0.96 : 0.76);
		if (d >= 0.33) a = p.x;
		stroke = max(hair(abs(d - 0.33), 0.006, f), max(hair(abs(d - 0.17), 0.006, f), hair(0.5 - d, 0.006, f)));
	} else {                                         // executive carpet: a woven border and a rosette
		float edge = 3.0 - max(abs(room.x), abs(room.y));
		float r = length(room);
		float turn = atan(room.y, room.x);
		tone = 0.70;
		a = r + 0.16 * sin(turn * 12.0);
		b = r - 0.16 * sin(turn * 12.0);
		if (r > 2.0) { tone = 0.84; a = p.x; b = p.y; }
		stroke = max(hair(abs(edge - 0.35), 0.02, f), hair(abs(edge - 0.52), 0.01, f));
		stroke = max(stroke, hair(abs(edge - 0.44 - 0.05 * sin((abs(room.x) > abs(room.y) ? room.y : room.x) * 18.0)), 0.012, f));
	}
	// The room darkens towards its walls, the way a corner does.
	float wall = 3.0 - max(abs(room.x), abs(room.y));
	tone -= 0.16 * (1.0 - smoothstep(0.0, 0.9, wall));
	ivec2 place = clamp(ivec2(floor(p / 6.0 + 1.5)), ivec2(0), ivec2(2));
	here = lit[place.y * 3 + place.x];
	// Hard light from above, in the one room he's in. Everywhere else it's nearly all ink.
	tone = mix(tone - 0.40, tone + 0.10, smoothstep(0.0, 0.8, here));
	moon = max(blinds(p.y + 9.0, p.x, f), blinds(9.0 - p.x, -p.y, f)) * (1.0 - smoothstep(0.3, 0.9, here));
	tone += 0.55 * moon;
	cut = mix(dusk, ink, smoothstep(0.1, 1.0, here));
	float freq = line_rate(7.0, -VERTEX.z, VIEWPORT_SIZE.y, PROJECTION_MATRIX[1][1]);
	lines = vec4(a * freq, b * freq, max(fwidth(a) * freq * 1.3, 0.02), max(fwidth(b) * freq * 1.3, 0.02));
	base_tone = tone;
	sheet = mix(mix(ink, dim, 0.75) * mix(0.48, 1.0, smoothstep(0.0, 0.5, here)), paper, smoothstep(0.3, 1.0, here));
	sheet = mix(sheet, mix(dim, hidden, 0.45) * 1.15, moon);
	ALBEDO = vec3(1.0);
	ROUGHNESS = 1.0;
	vec3 day = mix(gild(cut), sheet, bare(tone * 0.36, 0.72, lines) * (1.0 - stroke));
	vec3 night = ink * 0.02 + hidden * glowing(SCREEN_UV) * (stroke * 0.5 + 0.35 * (1.0 - bare(tone, 0.8, lines)));
	night = mix(night, GOLD_LEAF * (0.75 * stroke + 0.6 * (1.0 - bare(tone, 0.8, lines))), gilt);
	EMISSION = mix(day, night, blacklight);
}

void light() {
	float sun = ATTENUATION * clamp(dot(NORMAL, LIGHT) * 1.3, 0.0, 1.0);
	vec3 unlit = mix(gild(cut), sheet, bare(base_tone * 0.36, 0.72, lines) * (1.0 - stroke));
	vec3 sunlit = mix(gild(cut), sheet, bare(mix(base_tone * 0.36, base_tone, sun), 0.72, lines) * (1.0 - stroke));
	DIFFUSE_LIGHT += sun_adds(unlit, sunlit) * (1.0 - blacklight) * LIGHT_COLOR / PI;
}
