uniform vec3 paper : source_color = vec3(0.94, 0.89, 0.80);
uniform vec3 ink : source_color = vec3(0.11, 0.17, 0.165);
uniform float weight = 1.0;                         // how heavy the lines are
uniform float deep = 0.0;                            // holds the light back, for things that are black
uniform float spacing = 5.0;                        // pixels between lines, at 720 high
uniform float solid = 0.0;                          // 1 = paint, 0 = engraving
uniform float drawn = 0.0;                          // how far age has turned the paint into an engraving
uniform float broad = 0.5;                          // how close together the paint's own lines are
uniform vec3 hidden : source_color = vec3(0.0);     // what this surface shows under the blacklight
uniform float flash = 0.0;                          // turns it to bare paper for a moment
uniform float lift = 0.0;                           // brightens it, for things that are switched on
uniform bool world_lines = false;                   // for parts that must line up with their neighbours
uniform vec4 room = vec4(0.0);                       // for the building: the middle of the room that's lit (x, z), and how lit it is. w is how dark the rest gets
uniform vec4 ahead = vec4(0.0);                      // and the two he could go to next (x, z, x, z)
uniform vec2 ahead_lit = vec2(0.0);                  // with their lights on, how lit those are
uniform vec3 dusk : source_color = vec3(0.05, 0.08, 0.075);
uniform bool vertex_paint = false;                  // the vertex color is the paint (coins)
uniform bool yields = false;                         // it's cut away where it stands in front of him, as the walls are
uniform bool sewn = false;                          // many pieces in one mesh, each with its own ink (Kit.sew)
uniform bool rigged = false;                        // the pieces move, and their lines move with them
uniform vec4 coats[12] : source_color;              // what each sewn piece is painted; the last number is `drawn`

varying vec3 at;                                    // where on the object, in metres
varying vec3 facing;
varying vec3 place;                                 // where it is in the building
varying vec3 tint;
varying vec4 own;                                   // this piece: weight, deep, lift, and how much it flashes
varying float aged;
varying float crease;                               // baked corners and folds: 1 = open, 0 = deep
varying vec3 pen;                                   // the ink here. Away from the light it's the night's
varying vec4 lines;                                 // two sets of lines and their softness, for light()
varying float fill;
varying float gloom;
varying float left;                                 // 1 = paint here, 0 = bare paper between the lines of it
varying float milled;                               // coins: the dark line between one and the next

void vertex() {
	vec3 stretch = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	at = world_lines ? place : VERTEX * stretch;
	facing = world_lines ? normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz) : NORMAL;
	tint = vertex_paint ? COLOR.rgb : paper;
	crease = vertex_paint ? 1.0 : COLOR.r;
	own = vec4(weight, deep, lift, flash);
	aged = drawn;
	if (sewn) {
		vec4 coat = coats[int(CUSTOM1.w + 0.5)];
		tint = coat.rgb;
		aged = coat.a;
		own = vec4(CUSTOM0.xyz + vec3(0.0, 0.0, lift), flash);
		if (rigged) {
			at = CUSTOM2.xyz * stretch;
			facing = CUSTOM3.xyz;
			own = vec4(CUSTOM0.xy, lift, flash * CUSTOM0.z);
		}
	}
}

// An engraver has no pink. As he ages the paint keeps its color and there is less of it: solid, then thick
// lines, then thin ones, and only then does the black come in over the top.
float paint_left() { return solid * (1.0 - smoothstep(0.62, 0.98, aged)); }
float heavy() { return own.x * (1.0 + 0.55 * gloom); }
vec3 dark_of(vec3 c) { return mix(gild(pen), c * vec3(0.66, 0.56, 0.62), paint_left()); }
vec3 mine_now() { return mix(vec3(0.976, 0.953, 0.89), tint, left) * milled * (1.0 - 0.46 * gloom); }

vec3 unlit_print() {
	vec3 mine = mine_now();
	return mix(mix(dark_of(mine), mine, bare(fill, heavy(), lines) * (1.0 - paint_left())), mine, own.w);
}

vec3 sunlit_print(float sun) {
	sun *= crease;
	sun = mix(sun, sun * sun * sun * 0.95, own.y);           // only the brightest edge gets through
	sun *= 1.0 - 0.45 * gloom;
	vec3 mine = mine_now();
	return mix(mix(dark_of(mine), mine, mix(bare(fill + sun, heavy(), lines), smoothstep(0.20, 0.26, sun), paint_left())), mine, own.w);
}

void fragment() {
#ifdef SITTER
	bool in_sun = IN_SHADOW_PASS;
#else
	bool in_sun = PROJECTION_MATRIX[3][3] > 0.5;
	if (in_sun) ALBEDO = how_far(-VERTEX.z);              // all the sun wants to know
	else {
#endif
	vec3 n = abs(normalize(facing));
	float wave = 0.10 * sin(at.x * 1.7 + at.z * 1.1) + 0.05 * sin(at.y * 3.1 + at.x * 0.7);
	float a;
	float b;
	if (n.y > 0.72) { a = (at.x + at.z) * 0.7071 + wave; b = (at.x - at.z) * 0.7071 + wave; }
	else { a = at.y + wave * 0.35; b = (n.x > n.z ? at.z : at.x) * 0.8 + at.y * 0.6; }
	float freq = line_rate(spacing, -VERTEX.z, VIEWPORT_SIZE.y, PROJECTION_MATRIX[1][1]);
	lines = vec4(a * freq, b * freq * 0.85, max(fwidth(a) * freq * 1.3, 0.02), max(fwidth(b) * freq * 1.1, 0.02));
	if ((world_lines || yields) && !in_sun && in_the_way(INV_VIEW_MATRIX[3].xyz, place, 0.2)) discard;
	fill = (0.16 + 0.10 * n.y) * crease * (1.0 - own.y) + own.z;
	pen = ink;
	gloom = 0.0;
	if (world_lines) {
		vec2 off = abs(place.xz - room.xy);
		float lit = room.z * (1.0 - smoothstep(3.24, 3.30, max(off.x, off.y)));
		if (ahead_lit.x + ahead_lit.y > 0.0) {
			vec4 far = abs(place.xzxz - ahead);
			vec2 there = ahead_lit * (1.0 - smoothstep(vec2(3.0), vec2(3.06), vec2(max(far.x, far.y), max(far.z, far.w))));
			lit = max(lit, max(there.x, there.y));
		}
		gloom = room.w * (1.0 - lit);
		gloom = max(gloom, 0.9 * step(place.y, -0.42));       // the front of the building, down to the street
		pen = mix(ink, dusk, gloom);
	}
	milled = 1.0;
	if (vertex_paint) {
		float rim = UV.y < 0.5 ? smoothstep(0.30, 0.42, UV.y) : smoothstep(0.205, 0.235, length(UV - vec2(UV.x < 0.5 ? 0.25 : 0.75, 0.75)));
		milled = 1.0 - 0.62 * mix(rim, 0.25, clamp(fwidth(UV.y) * 5.0 - 0.6, 0.0, 1.0));
	}
	float cover = 1.0 - smoothstep(0.26, 0.96, aged);
	float soft = max(lines.z * broad, 0.02);
	left = aged < 0.27 ? 1.0 : 1.0 - smoothstep(cover - soft, cover + soft, comb(lines.x * broad));
	left *= 1.0 - smoothstep(0.96, 0.99, aged);            // the very last of it goes
	vec3 day = unlit_print();
	vec3 now = day;
	if (blacklight > 0.0) {
		vec3 night = dark_of(mine_now()) * 0.03 + hidden * glowing(SCREEN_UV) * (0.25 + 0.75 * smoothstep(0.3, 0.7, comb(lines.x * 0.5)));
		// The person and the coins are never printed in gold. They just light up.
		vec3 leaf = mix(GOLD_LEAF * (1.0 - bare(fill + 0.22 + 0.25 * n.y, heavy(), lines)), day, solid);
		now = mix(day, mix(night, leaf, gilt), blacklight);
	}
#ifdef SITTER
	ALBEDO = vec3(1.0);
	ROUGHNESS = 1.0;
	EMISSION = now;
}

void light() {
	DIFFUSE_LIGHT += sun_adds(unlit_print(), sunlit_print(clamp(dot(NORMAL, LIGHT) * 1.15, 0.0, 1.0) * ATTENUATION)) * (1.0 - blacklight) * LIGHT_COLOR / PI;
}
#else
	float sun = clamp(sunlight(place, normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz)) * 1.15, 0.0, 1.0);
	ALBEDO = sun > 0.0 ? in_the_sun(now, day, sunlit_print(sun)) : now;
	}
}
#endif
