shader_type spatial;
// Rows of little bulbs on a dark board. A machine's blink as they please; a sign's chase each other round the edge.
render_mode unshaded, cull_disabled;
global uniform float blacklight;
uniform vec2 count = vec2(10.0, 3.0);
uniform float frame = 0.0;       // 1 = only round the edge, with bare board in the middle
uniform float on = 1.0;
uniform float pace = 1.0;        // how fast they go
uniform vec3 lit : source_color = vec3(1.0, 0.90, 0.62);

float some(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

void fragment() {
	vec2 g = UV * count;
	vec2 cell = floor(g);
	float d = length(fract(g) - 0.5);
	float edge = step(0.5, step(cell.x, 0.5) + step(count.x - 1.5, cell.x) + step(cell.y, 0.5) + step(count.y - 1.5, cell.y));
	float beat;
	if (frame > 0.5) {
		// how far round the edge this one is
		float way = cell.y < 0.5 ? cell.x : (cell.x > count.x - 1.5 ? count.x + cell.y : (cell.y > count.y - 1.5 ? 2.0 * count.x + count.y - cell.x : 2.0 * (count.x + count.y) - cell.y));
		beat = step(0.5, fract(way / 3.0 - TIME * 1.6 * pace));
	} else beat = step(0.45, some(cell + floor(TIME * 3.0 * pace + some(cell.yx) * 3.0) * 7.0));
	float here = mix(1.0, edge, frame);
	vec3 board = mix(vec3(0.045, 0.065, 0.062), vec3(0.976, 0.953, 0.89), frame * (1.0 - edge));
	float w = fwidth(g.x) * 1.2;
	float bulb = here * (1.0 - smoothstep(0.30 - w, 0.30 + w, d));
	float bright = on * beat;
	vec3 c = mix(board, mix(vec3(0.20, 0.20, 0.17), lit, bright), bulb);
	c += lit * here * bright * 0.30 * smoothstep(0.62, 0.25, d) * (1.0 - bulb);
	ALBEDO = mix(c, c * vec3(0.10, 0.10, 0.22), blacklight);
}
