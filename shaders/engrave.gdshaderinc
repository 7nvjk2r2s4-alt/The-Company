// Shared by everything printed: line spacing that suits the camera, and how much paper shows at a tone.

// Walls and furniture never hide him. Where one stands between us and him it's drawn cut away.
global uniform vec4 him;                    // where he stands, and how wide he is
bool in_the_way(vec3 eye, vec3 p, float margin) {
	vec3 aim = him.xyz + vec3(0.0, him.w * 1.35, 0.0) - eye;
	float far = length(aim);
	float along = dot(p - eye, aim / far);
	if ((p.z < -8.75 && him.z > -8.8) || (p.x > 8.75 && him.x < 8.8)) return false;   // the two outside walls are always behind him
	return p.y > him.y + 0.05 && along < far - him.w * margin && length(p - eye - aim / far * along) * far / along < him.w * 1.9;
}

// Two searchlights that go over the city all night, a long way from his building. Where each is, and how much of it falls here.
vec2 beam_at(float k, float now) {
	float w = now * 0.13 + k * 2.6;
	return vec2(21.0 + 15.0 * sin(w * 1.27 + k), -21.0 + 17.0 * cos(w));
}
float searchlight(vec2 p, float now) {
	float near = min(distance(p, beam_at(0.0, now)), distance(p, beam_at(1.0, now)));
	return 1.0 - smoothstep(4.0, 4.6, near);
}

// 0 in the middle of a line, 1 half way to the next one.
float comb(float u) { return abs(fract(u) - 0.5) * 2.0; }

// How much bare paper shows at this tone. Lines swell as it darkens, then a second set crosses them.
// l.xy = the two line coordinates, l.zw = how soft their edges are.
float bare(float tone, float weight, vec4 l) {
	float w = clamp((0.96 - tone) * weight - 0.06, 0.0, 0.9);
	float w2 = clamp((0.40 - tone) * 1.3 * weight, 0.0, 0.75);
	float open = w < 0.01 ? 1.0 : smoothstep(w - l.z, w + l.z, comb(l.x));
	return open * (w2 < 0.01 ? 1.0 : smoothstep(w2 - l.w, w2 + l.w, comb(l.y)));
}

// Lines per metre, so they sit `spacing` pixels apart (at 720 high). As the camera nears, new ones appear
// between the old ones, so nothing slides.
float line_rate(float spacing, float away, float tall, float lens) {
	float per_metre = tall * abs(lens) * 0.5 / max(0.1, away);
	return exp2(floor(log2(per_metre / (spacing * tall / 720.0)) + 0.5));
}

// This renderer adds the sun on top of the unlit picture, and it converts light for the screen before it
// adds. So the sun pass works out what has to be added to turn `unlit` into `sunlit`, and converts it back.
vec3 sun_adds(vec3 unlit, vec3 sunlit) {
	vec3 c = max(sunlit - unlit, vec3(0.0));
	return mix(pow((c + 0.055) / 1.055, vec3(2.4)), c / 12.92, step(c, vec3(0.04045)));
}

// Lights out: hidden ink shows only where the blacklight points. lamp.x is where across the screen,
// lamp.y how wide the pool is, and 0 means the lamp is off.
global uniform float blacklight;
global uniform vec2 lamp;

// When a legendary lands, every line in the world is printed in gold: gold on black while the lights are
// still out, then gold on paper, until the floor's own ink creeps back.
global uniform float gilt;
const vec3 GOLD_LEAF = vec3(0.98, 0.72, 0.16);
const vec3 GOLD_INK = vec3(0.79, 0.54, 0.06);
vec3 gild(vec3 ink) { return mix(ink, GOLD_INK, gilt); }
float glowing(vec2 screen) { return lamp.y <= 0.0 ? 0.0 : exp(-pow((screen.x - lamp.x) / lamp.y, 2.0)); }
