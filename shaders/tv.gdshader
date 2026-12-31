shader_type spatial;
// What's on. Six channels, drawn in ink like everything else the Company owns, and snow while it changes.
render_mode unshaded, cull_disabled;
#include "res://shaders/engrave.gdshaderinc"

uniform float channel = 0.0;     // which of the six
uniform float snow = 0.0;        // 1 while it's changing
uniform float on = 0.0;          // 0 is a dark screen with the room in it
uniform vec3 glow : source_color = vec3(0.976, 0.953, 0.89);

float disc(vec2 p, float r) { float d = length(p) - r; return 1.0 - smoothstep(-fwidth(d), fwidth(d), d); }
float slab(vec2 p, vec2 b) { vec2 q = abs(p) - b; float d = max(q.x, q.y); return 1.0 - smoothstep(-fwidth(d), fwidth(d), d); }
float bars(float x, float cover) { float f = abs(fract(x) - 0.5) * 2.0; float s = fwidth(x) * 2.0; return smoothstep(1.0 - cover - s, 1.0 - cover + s, f); }
float noise(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

// How much ink there is at this point of the picture.
float picture(vec2 p, int n) {
	float t = TIME;
	if (n == 0) {                                   // the news
		float back = 0.45 * bars(p.y * 5.0, 0.35);
		float box = slab(p - vec2(0.72, 0.42), vec2(0.36, 0.30));
		float ink = mix(back, 0.0, box) + box * bars((p.x + p.y) * 7.0 + t * 1.5, 0.45);
		float man = max(disc(p - vec2(-0.25, 0.22), 0.30), disc((p - vec2(-0.25, -0.62)) * vec2(0.8, 1.0), 0.52));
		ink = mix(ink, 0.0, man);
		ink = max(ink, disc((p - vec2(-0.25, -0.62)) * vec2(0.8, 1.0), 0.52) * (1.0 - slab(p - vec2(-0.25, -0.3), vec2(0.07, 0.2))));
		ink = max(ink, disc((p - vec2(-0.25, 0.42)) * vec2(1.0, 1.7), 0.30));
		ink = max(ink, disc((p - vec2(-0.25, 0.10)) * vec2(1.0, 1.0 + 1.6 * step(0.5, fract(t * 3.0))), 0.07));
		return max(ink, step(p.y, -0.72));
	}
	if (n == 1) {                                   // a pinwheel: somebody's about to win something
		float a = atan(p.y, p.x) / 6.28318 * 12.0 + t * 1.1;
		float wheel = disc(p, 0.88) * step(0.5, fract(a));
		return max(max(wheel, disc(p, 0.95) - disc(p, 0.88)), disc(p, 0.16));
	}
	if (n == 2) {                                   // the sea, and the sun going into it
		float sea = step(p.y, -0.05 + 0.03 * sin(p.x * 7.0 + t * 2.0));
		float ink = sea * bars(p.y * 6.0 + 0.25 * sin(p.x * 5.0 + t * 2.4), 0.55);
		float sun = disc(p - vec2(0.2, 0.05), 0.42) * (1.0 - sea);
		float rays = step(0.5, fract(atan(p.y - 0.05, p.x - 0.2) / 6.28318 * 18.0)) * (1.0 - disc(p - vec2(0.2, 0.05), 0.54)) * (1.0 - sea);
		return max(max(ink, rays * 0.8), sun * 0.0);
	}
	if (n == 3) {                                   // an eye, which is only an advert
		vec2 q = vec2(p.x * 0.72, abs(p.y));
		float lid = 1.0 - smoothstep(0.0, 0.03, length(q + vec2(0.0, 0.62)) - 1.06);
		vec2 look = p - vec2(0.34 * sin(t * 1.7), 0.0);
		float ink = mix(bars(p.y * 6.0, 0.5), 0.0, lid);
		ink = max(ink, lid * (disc(look, 0.36) - disc(look, 0.30) + disc(look, 0.20)));
		return clamp(ink, 0.0, 1.0);
	}
	if (n == 4) {                                   // the test card
		float grid = max(bars(p.x * 3.0, 0.08), bars(p.y * 3.0, 0.08));
		float c = disc(p, 0.82);
		float inside = p.y > 0.25 ? bars(p.x * (4.0 + 5.0 * step(0.0, p.x)), 0.5) : (p.y > -0.2 ? step(0.5, fract((p.x + 1.4) * 1.8)) : step(0.0, p.x * (p.y + 0.55)));
		return mix(grid, inside, c);
	}
	// a cowboy film: hills, and somebody riding over them
	float hill = step(p.y, -0.35 + 0.22 * sin(p.x * 2.2 + t * 1.3) + 0.08 * sin(p.x * 6.0 + t * 3.0));
	vec2 r = p - vec2(0.0, -0.02 + 0.22 * sin(t * 1.3) + 0.05 * abs(sin(t * 9.0)));
	float rider = max(max(slab(r - vec2(0.0, 0.0), vec2(0.26, 0.10)), slab(r - vec2(0.27, 0.16), vec2(0.07, 0.14))), max(slab(r - vec2(-0.02, 0.24), vec2(0.09, 0.17)), max(disc(r - vec2(-0.02, 0.48), 0.10), slab(r - vec2(-0.02, 0.56), vec2(0.20, 0.03)))));
	float legs = slab(r - vec2(0.18 * sin(t * 14.0) * 0.6 + 0.12, -0.2), vec2(0.03, 0.14)) + slab(r - vec2(-0.18 * sin(t * 14.0) * 0.6 - 0.12, -0.2), vec2(0.03, 0.14));
	return clamp(max(max(hill * (0.35 + 0.65 * bars(p.y * 8.0 + p.x, 0.5)), rider), legs) , 0.0, 1.0);
}

void fragment() {
	vec2 p = (UV - 0.5) * vec2(2.66, -2.0);
	p *= 1.0 + 0.05 * dot(p, p);                    // the glass bulges
	float roll = snow * 0.5;
	float ink = picture(vec2(p.x, mod(p.y + 1.0 + roll * 3.0, 2.0) - 1.0), int(channel + 0.5));
	float hiss = step(0.5, noise(floor(p * vec2(26.0, 20.0)) + floor(TIME * 30.0)));
	ink = mix(ink, hiss, smoothstep(0.25, 0.7, snow));
	float lines = 0.10 * bars(p.y * 14.0, 0.4);
	vec3 dark = vec3(0.045, 0.065, 0.062);
	vec3 lit = mix(glow, dark, clamp(ink + lines, 0.0, 1.0));
	vec3 off = dark + 0.16 * vec3(1.0) * smoothstep(0.30, 0.26, abs(p.x + p.y * 0.5 - 0.55)) * step(-0.3, p.y);
	vec3 day = mix(off, lit * (1.0 + 0.12 * snow), on);
	ALBEDO = mix(day, day * vec3(0.10, 0.10, 0.22), blacklight);
}
