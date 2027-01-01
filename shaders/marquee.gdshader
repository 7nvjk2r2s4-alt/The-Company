shader_type spatial;
// Bulbs round a sign, lit one after another. They look after themselves.
render_mode unshaded;
global uniform float blacklight;
uniform vec3 on : source_color = vec3(1.0, 0.96, 0.84);
uniform vec3 off : source_color = vec3(0.30, 0.28, 0.22);
uniform float every = 3.0;
varying float lit;
void vertex() { lit = step(fract(float(INSTANCE_ID) / every - TIME * 0.9), 0.99 / every); }
void fragment() { ALBEDO = mix(off, on, lit) * (1.0 - 0.9 * blacklight); }
