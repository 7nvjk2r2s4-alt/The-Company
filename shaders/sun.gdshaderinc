// The sun never moves and neither does the building, so its shadow is drawn once, when a floor opens, and kept. What
// does move has a small map of its own, drawn every frame (see SunMap). Every surface reads both while it's being
// printed, so nothing in the building is ever drawn twice.
#include "res://shaders/engrave.gdshaderinc"

global uniform sampler2D sun_still : filter_nearest, repeat_disable;
global uniform sampler2D sun_moving : filter_nearest, repeat_disable;
global uniform mat4 sun_at;                   // from a place in the building to a place on either map, and how deep
global uniform float daylight;                // they turn it down towards closing time
const vec3 TO_SUN = vec3(-0.39899, 0.75998, 0.51299);      // as in SunMap

// The sun's own two cameras are the only flat ones. What they see is how far away it is, in two bytes.
const float DEEP = 64.0;
// What this renderer does to a color on its way to the screen: very nearly nothing, but two bytes have to be exact.
vec3 as_srgb(vec3 c) { return max(vec3(1.055) * pow(c, vec3(0.416666667)) - vec3(0.055), vec3(0.0)); }
vec3 on_screen(vec3 c) { return as_srgb(c * (c * (c * 0.305306011 + 0.682171111) + 0.012522878)); }
vec3 how_far(float depth) {
	float d = clamp(depth / DEEP, 0.0, 0.999) * 200.0;
	vec3 want = vec3((floor(d) + 50.0) / 255.0, (floor(fract(d) * 199.0 + 0.5) + 50.0) / 255.0, 1.0);
	return want * 2.0 - on_screen(want);
}

float reaches(vec2 two_bytes, float deep) { return step(deep, (floor(two_bytes.r * 255.0 + 0.5) - 50.0 + (two_bytes.g * 255.0 - 50.0) / 199.0) / 200.0); }

float shade(sampler2D map, vec3 q) {
	if (q.x < 0.002 || q.y < 0.002 || q.x > 0.998 || q.y > 0.998) return 1.0;
	vec2 t = q.xy * vec2(textureSize(map, 0)) - 0.5;
	ivec2 i = ivec2(floor(t));
	vec2 f = t - floor(t);
	// Two opposite corners first. Nearly everywhere they agree, and that's the answer; only an edge needs all four.
	vec2 one = texelFetch(map, i, 0).rg;
	vec2 two = texelFetch(map, i + ivec2(1, 1), 0).rg;
	vec4 lit = vec4(reaches(one, q.z), 0.0, 0.0, reaches(two, q.z));
	if (lit.x == lit.w) return lit.x;
	lit.y = reaches(texelFetch(map, i + ivec2(1, 0), 0).rg, q.z);
	lit.z = reaches(texelFetch(map, i + ivec2(0, 1), 0).rg, q.z);
	return mix(mix(lit.x, lit.y, f.x), mix(lit.z, lit.w, f.x), f.y);
}

// How much sun gets to this place on a surface facing this way.
float sunlight(vec3 p, vec3 n) {
	float facing_it = dot(n, TO_SUN);
	if (facing_it <= 0.0) return 0.0;
	vec3 q = (sun_at * vec4(p + n * 0.045 + TO_SUN * 0.03, 1.0)).xyz;
	float still = shade(sun_still, q);
	return still <= 0.0 ? 0.0 : facing_it * min(still, shade(sun_moving, q));
}

// The light is added the way it always has been here: to the finished print, not to the ink. It's what makes the
// lit room look like clean paper. `print` is what's on the page already.
vec3 in_the_sun(vec3 print, vec3 unlit, vec3 sunlit) {
	vec3 more = max(sunlit - unlit, vec3(0.0)) * (1.0 - blacklight);
	if (daylight < 0.999) more = as_srgb(pow((more + 0.055) / 1.055, vec3(2.4)) * daylight);
	return min(print + more, vec3(1.0));
}
