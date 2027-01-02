shader_type spatial;
// The ground outside his building, at night: the wave pattern off real money, printed on the streets of a town
// that goes on for ever (see City).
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

float hair(float d, float wide, float f) { return 1.0 - smoothstep(wide, wide + f, d); }

// The streets between the plots (see City): a line down the middle and a few cars, white coming and neon going.
vec3 streets(vec2 p) {
	vec2 q = mod(p + 6.0, 12.0) - 6.0;                 // from the middle of the nearest street, each way
	float f = max(fwidth(p.x), fwidth(p.y)) * 1.2;
	vec2 mid = abs(q);
	float dash = step(0.5, fract((mid.x < mid.y ? p.y : p.x) * 0.5));
	float line = hair(min(mid.x, mid.y), 0.04, f) * dash;
	vec2 cars = vec2(0.0);
	for (int i = 0; i < 2; i++) {
		float across = i == 0 ? q.x : q.y;
		float along = i == 0 ? p.y : p.x;
		float way = sign(across);
		float lane = floor((i == 0 ? p.x : p.y) / 12.0 + 0.5);
		float u = fract((along - way * TIME * 2.4) / 9.0 + lane * 0.37 + way * 0.2) * 9.0;
		float dot_at = hair(length(vec2(u - 1.0, abs(across) - 0.62)), 0.16, f);
		cars[way > 0.0 ? 0 : 1] = max(cars[way > 0.0 ? 0 : 1], dot_at);
	}
	return vec3(line, cars) * step(11.0, max(abs(p.x), abs(p.y)));
}

void fragment() {
	float r = length(at.xz);
	float turn = atan(at.z, at.x);
	float net = 0.0;
	for (int i = 0; i < 3 && r > 12.0 && r < 40.0; i++) {
		float k = float(i);
		float wave = sin(turn * petals + k * 2.094) * (0.5 + 0.35 * sin(r * 0.5));
		net = max(net, thread((r + wave) * 0.72, 0.045));
	}
	net *= smoothstep(12.0, 13.5, r) * (1.0 - smoothstep(22.0, 40.0, r));
	vec3 road = r > 11.0 && r < 70.0 ? streets(at.xz) * (1.0 - smoothstep(30.0, 70.0, r)) : vec3(0.0);
	float a = (at.x + at.z) * 0.7071;
	float b = (at.x - at.z) * 0.7071;
	float freq = line_rate(6.0, -VERTEX.z, VIEWPORT_SIZE.y, PROJECTION_MATRIX[1][1]);
	vec4 lines = vec4(a * freq, b * freq, fwidth(a) * freq * 1.3, fwidth(b) * freq * 1.3);
	float hatch = 1.0 - bare(0.5, 0.66, lines);
	float found = searchlight(at.xz, TIME);
	vec3 day = mix(paper * 0.72, gild(ink), max(net * mix(0.22 + 0.4 * found, 0.9, gilt), road.x * 0.3));
	day += hidden * 0.05 + ink * 0.10 * found;
	day = mix(day, gild(ink), road.y);
	day = mix(day, hidden, road.z);
	day *= 1.0 - shadow(at.xz) * mix(0.45, 0.85, hatch);
	vec3 night = mix(paper * 0.15 + hidden * net * 0.6 * glowing(SCREEN_UV), GOLD_LEAF * net * 0.8, gilt);
	ALBEDO = mix(day, night, blacklight);
}
