shader_type spatial;
// The sheet the building stands on: note paper with a guilloche rosette, the wave pattern on real money.
render_mode unshaded;
#include "res://shaders/engrave.gdshaderinc"

uniform vec3 paper : source_color = vec3(0.94, 0.89, 0.80);
uniform vec3 ink : source_color = vec3(0.4, 0.5, 0.45);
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

void fragment() {
	float r = length(at.xz);
	float turn = atan(at.z, at.x);
	float net = 0.0;
	for (int i = 0; i < 3; i++) {
		float k = float(i);
		float wave = sin(turn * petals + k * 2.094) * (0.5 + 0.35 * sin(r * 0.5));
		net = max(net, thread((r + wave) * 0.72, 0.045));
	}
	net *= smoothstep(12.0, 13.5, r) * (1.0 - smoothstep(24.0, 42.0, r));
	float a = (at.x + at.z) * 0.7071;
	float b = (at.x - at.z) * 0.7071;
	float freq = line_rate(6.0, -VERTEX.z, VIEWPORT_SIZE.y, PROJECTION_MATRIX[1][1]);
	vec4 lines = vec4(a * freq, b * freq, fwidth(a) * freq * 1.3, fwidth(b) * freq * 1.3);
	float open = mix(1.0, bare(0.28, 0.66, lines), shadow(at.xz));
	vec3 day = mix(gild(ink), mix(paper, gild(ink), net * mix(0.42, 0.9, gilt)), open);
	vec3 night = mix(paper * 0.012 + hidden * net * 0.6 * glowing(SCREEN_UV), GOLD_LEAF * net * 0.8, gilt);
	ALBEDO = mix(day, night, blacklight);
}
