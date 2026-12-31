shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;
// The shadow of something about to land. It's hatched like every other shadow, and it fills in as it falls.

uniform vec3 ink : source_color = vec3(0.086, 0.125, 0.122);
uniform float nearly = 0.0;      // 0 when it leaves, 1 when it lands

varying vec3 at;
varying vec3 around;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	around = VERTEX;
}

void fragment() {
	float a = (at.x + at.z * 0.35) * 8.0;
	float soft = fwidth(a);
	float line = abs(fract(a) - 0.5) * 2.0;
	float cover = mix(0.25, 0.92, nearly);
	float hatch = smoothstep(cover + soft, cover - soft, line);
	ALBEDO = ink;
	ALPHA = clamp(hatch, 0.0, 1.0) * 0.86;
}
