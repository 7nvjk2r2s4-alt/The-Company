shader_type spatial;
// Everything outside his building, in the dark: the wave pattern off real money, and past it one building
// after another, all the same as his, each with one person in it paying their way across.
render_mode unshaded;
#include "res://shaders/engrave.gdshaderinc"

uniform vec3 paper : source_color = vec3(0.05, 0.08, 0.075);
uniform vec3 ink : source_color = vec3(0.8, 0.82, 0.74);
uniform vec3 hidden : source_color = vec3(0.1, 0.5, 0.9);
uniform float petals = 24.0;
uniform float tall = 1.0;                 // height of the building, for its shadow
varying vec3 at;

void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

float thread(float v, float wide) {
	float f = fwidth(v) * 1.3;
	return (1.0 - smoothstep(wide, wide + f, comb(v))) * (1.0 - smoothstep(0.3, 0.8, f));
}

// Is this spot in the shadow of the building? The sun's direction must match the light in OverheadView.
float shadow(vec2 p) {
	vec2 slant = vec2(-0.525, 0.675);
	vec2 a = (-9.35 - p) / slant;
	vec2 b = (9.35 - p) / slant;
	float near = max(max(min(a.x, b.x), min(a.y, b.y)), 0.0);
	float far = min(min(max(a.x, b.x), max(a.y, b.y)), tall);
	return step(near, far);
}

const float APART = 27.0;                 // from the middle of one building to the middle of the next
float odd(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float hair(float d, float wide, float f) { return 1.0 - smoothstep(wide, wide + f, d); }

// Where the one in this building has got to: five rooms from corner to corner, two ways to go at every door.
vec2 walker(vec2 id) {
	float when = TIME * 0.045 + odd(id) * 7.0;
	float along = fract(when) * 5.0;
	float ways = odd(id + floor(when));
	vec2 from = vec2(-9.0, -6.0);
	vec2 to = vec2(-6.0);
	for (int i = 0; i < 5; i++) {
		if (along < 1.0 || i == 4) break;
		along -= 1.0;
		from = to;
		ways = fract(ways * 7.31);
		bool right = to.y > 5.0 || (to.x < 5.0 && ways > 0.5);
		to += right ? vec2(6.0, 0.0) : vec2(0.0, 6.0);
	}
	return mix(from, to, clamp(along * 1.4 - 0.2, 0.0, 1.0));
}

// How much light there is here from the others: x is the lines of their walls, y the lit rooms, z them.
vec3 others(vec2 p) {
	vec2 id = floor(p / APART + 0.5);
	if (id == vec2(0.0)) return vec3(0.0);
	vec2 q = p - id * APART;
	float f = max(fwidth(p.x), fwidth(p.y)) * 1.2;
	vec2 a = abs(q);
	float in_it = step(max(a.x, a.y), 9.0);
	vec2 inner = abs(a - 3.0);
	float wall = max(hair(abs(max(a.x, a.y) - 9.0), 0.09, f), in_it * hair(min(inner.x, inner.y), 0.04, f));
	vec2 who = walker(id);
	vec2 room = abs(q - floor(who / 6.0 + 0.5) * 6.0);
	float bright = step(max(room.x, room.y), 3.0) * in_it;
	return vec3(wall, 0.35 * in_it + bright, hair(length(q - who), 0.34, f));
}

void fragment() {
	float r = length(at.xz);
	float turn = atan(at.z, at.x);
	float net = 0.0;
	for (int i = 0; i < 3; i++) {
		float k = float(i);
		float wave = sin(turn * petals + k * 2.094) * (0.5 + 0.35 * sin(r * 0.5));
		net = max(net, thread((r + wave) * 0.72, 0.045));
	}
	net *= smoothstep(12.0, 13.5, r) * (1.0 - smoothstep(15.0, 30.0, r));
	vec3 them = others(at.xz) * (1.0 - smoothstep(30.0, 95.0, r));
	float a = (at.x + at.z) * 0.7071;
	float b = (at.x - at.z) * 0.7071;
	float freq = line_rate(6.0, -VERTEX.z, VIEWPORT_SIZE.y, PROJECTION_MATRIX[1][1]);
	vec4 lines = vec4(a * freq, b * freq, fwidth(a) * freq * 1.3, fwidth(b) * freq * 1.3);
	float hatch = 1.0 - bare(0.5, 0.66, lines);
	vec3 day = mix(paper, gild(ink), max(net * mix(0.24, 0.9, gilt), them.x * 0.34));
	day = mix(day, gild(ink), them.y * 0.10 + them.z * 0.9);
	day *= 1.0 - shadow(at.xz) * mix(0.35, 0.75, hatch);
	vec3 night = mix(paper * 0.15 + hidden * net * 0.6 * glowing(SCREEN_UV), GOLD_LEAF * net * 0.8, gilt);
	ALBEDO = mix(day, night, blacklight);
}
