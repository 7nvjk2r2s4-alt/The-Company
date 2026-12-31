shader_type spatial;
// Office floor tiles, laid out by world position so they line up between rooms.
uniform vec3 base : source_color = vec3(0.09, 0.15, 0.18);
uniform vec3 glow : source_color = vec3(0.35, 0.85, 0.9);
uniform float lit = 0.0;
varying vec3 world;
void vertex() { world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = world.xz * 1.5;
	vec2 cell = floor(p);
	float shade = fract(sin(dot(cell, vec2(12.9898, 78.233))) * 43758.5453);
	vec2 edge = min(fract(p), 1.0 - fract(p));
	float wide = fwidth(p.x) + fwidth(p.y);
	float grout = 1.0 - smoothstep(0.02, 0.02 + wide, min(edge.x, edge.y));
	ALBEDO = base * (0.82 + shade * 0.4) * (1.0 - grout * 0.45);
	ROUGHNESS = 0.35 + shade * 0.3;
	EMISSION = glow * lit * (0.03 + grout * 0.10);
}
