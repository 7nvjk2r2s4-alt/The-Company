shader_type canvas_item;
// A light security-monitor look: darker corners and faint scan lines.
void fragment() {
	vec2 c = UV - 0.5;
	float corner = smoothstep(0.42, 0.86, length(c * vec2(1.05, 1.0)));
	float line = 0.035 * step(0.5, fract(FRAGCOORD.y / 3.0));
	COLOR = vec4(0.01, 0.02, 0.03, corner * 0.55 + line);
}
