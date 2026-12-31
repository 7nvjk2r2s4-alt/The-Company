shader_type canvas_item;
// Whatever is drawn, only its dark parts, in one pale color, as if the paper were thinner there.

uniform vec4 mark : source_color = vec4(0.80, 0.73, 0.58, 1.0);

void fragment() {
	float dark = 1.0 - dot(COLOR.rgb, vec3(0.3, 0.59, 0.11));
	COLOR = vec4(mark.rgb, COLOR.a * mark.a * smoothstep(0.02, 0.7, dark));
}
