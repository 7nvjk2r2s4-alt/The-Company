shader_type canvas_item;
// Shows the portrait inside an oval, on a ground of fine engraved lines, like the face on a note.
global uniform float blacklight;
uniform vec4 ink : source_color = vec4(0.18, 0.42, 0.32, 1.0);
uniform vec4 paper : source_color = vec4(0.976, 0.953, 0.89, 1.0);
uniform bool bare = false;      // just him, with no oval and no engraving
void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	vec4 face = texture(TEXTURE, UV);
	float shade = 0.24 + 0.44 * smoothstep(-0.9, 1.0, p.x * 0.6 + p.y);
	float u = p.y * 26.0;
	float f = fwidth(u) * 1.2;
	float line = 1.0 - smoothstep(shade, shade + f, abs(fract(u) - 0.5) * 2.0);
	vec3 ground = mix(paper.rgb, ink.rgb, line * 0.8);
	if (bare) COLOR = face;
	else COLOR = vec4(mix(ground, face.rgb, face.a), 1.0 - smoothstep(0.985 - fwidth(r), 0.985, r));
}
