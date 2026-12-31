shader_type spatial;
// Draws a surface as a steel engraving. Shade is ink lines that follow the form and swell where it is
// darker. Every shape in the game uses this one shader, in one of three weights (see Kit):
//   underprint  the building: pale, thin lines
//   intaglio    anything that takes money: near-black and heavy
//   solid       the person, their things and the coins: flat paint, until age draws the lines in
render_mode ambient_light_disabled, specular_disabled, cull_back;

#include "res://shaders/engrave.gdshaderinc"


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
uniform bool vertex_paint = false;                  // the vertex color is the paint (coins)
uniform bool sewn = false;                          // many pieces in one mesh, each with its own ink (Kit.sew)
uniform bool rigged = false;                        // the pieces move, and their lines move with them
uniform vec4 coats[12] : source_color;              // what each sewn piece is painted; the last number is `drawn`

varying vec3 at;                                    // where on the object, in metres
varying vec3 facing;
varying vec3 tint;
varying vec4 own;                                   // this piece: weight, deep, lift, and how much it flashes
varying float aged;
varying float crease;                               // baked corners and folds: 1 = open, 0 = deep
varying vec4 lines;                                 // two sets of lines and their softness, for light()
varying float fill;
varying float left;                                 // 1 = paint here, 0 = bare paper between the lines of it
varying float milled;                               // coins: the dark line between one and the next

void vertex() {
	vec3 stretch = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	at = world_lines ? (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz : VERTEX * stretch;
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
// Walls and furniture never hide him. Where one stands between us and him the building is drawn cut away.
global uniform vec4 him;
bool in_the_way(vec3 eye) {
	vec3 aim = him.xyz + vec3(0.0, him.w * 1.35, 0.0) - eye;
	float far = length(aim);
	float along = dot(at - eye, aim / far);
	return along < far - him.w * 0.8 && length(at - eye - aim / far * along) * far / along < him.w * 1.9;
}

float paint_left() { return solid * (1.0 - smoothstep(0.62, 0.98, aged)); }
vec3 dark_of(vec3 c) { return mix(gild(ink), c * vec3(0.66, 0.56, 0.62), paint_left()); }

void fragment() {
	vec3 n = abs(normalize(facing));
	float wave = 0.10 * sin(at.x * 1.7 + at.z * 1.1) + 0.05 * sin(at.y * 3.1 + at.x * 0.7);
	float a;
	float b;
	if (n.y > 0.72) { a = (at.x + at.z) * 0.7071 + wave; b = (at.x - at.z) * 0.7071 + wave; }
	else { a = at.y + wave * 0.35; b = (n.x > n.z ? at.z : at.x) * 0.8 + at.y * 0.6; }
	float freq = line_rate(spacing, -VERTEX.z, VIEWPORT_SIZE.y, PROJECTION_MATRIX[1][1]);
	lines = vec4(a * freq, b * freq * 0.85, max(fwidth(a) * freq * 1.3, 0.02), max(fwidth(b) * freq * 1.1, 0.02));
	if (world_lines && !IN_SHADOW_PASS && in_the_way(INV_VIEW_MATRIX[3].xyz)) discard;
	fill = (0.16 + 0.10 * n.y) * crease * (1.0 - own.y) + own.z;
	milled = 1.0;
	if (vertex_paint) {
		float rim = UV.y < 0.5 ? smoothstep(0.30, 0.42, UV.y) : smoothstep(0.205, 0.235, length(UV - vec2(UV.x < 0.5 ? 0.25 : 0.75, 0.75)));
		milled = 1.0 - 0.62 * mix(rim, 0.25, clamp(fwidth(UV.y) * 5.0 - 0.6, 0.0, 1.0));
	}
	float cover = 1.0 - smoothstep(0.26, 0.96, aged);
	float soft = max(lines.z * broad, 0.02);
	left = aged < 0.27 ? 1.0 : 1.0 - smoothstep(cover - soft, cover + soft, comb(lines.x * broad));
	vec3 mine = mix(vec3(0.976, 0.953, 0.89), tint, left) * milled;
	vec3 low = dark_of(mine);
	vec3 day = mix(mix(low, mine, bare(fill, own.x, lines) * (1.0 - paint_left())), mine, own.w);
	vec3 night = low * 0.03 + hidden * glowing(SCREEN_UV) * (0.25 + 0.75 * smoothstep(0.3, 0.7, comb(lines.x * 0.5)));
	// The person and the coins are never printed in gold. They just light up.
	vec3 leaf = mix(GOLD_LEAF * (1.0 - bare(fill + 0.22 + 0.25 * n.y, own.x, lines)), day, solid);
	night = mix(night, leaf, gilt);
	ALBEDO = vec3(1.0);
	ROUGHNESS = 1.0;
	EMISSION = mix(day, night, blacklight);
}

void light() {
	float sun = clamp(dot(NORMAL, LIGHT) * 1.15, 0.0, 1.0) * ATTENUATION * crease;
	sun = mix(sun, sun * sun * sun * 0.95, own.y);           // only the brightest edge gets through
	vec3 mine = mix(vec3(0.976, 0.953, 0.89), tint, left) * milled;
	vec3 low = dark_of(mine);
	vec3 unlit = mix(mix(low, mine, bare(fill, own.x, lines) * (1.0 - paint_left())), mine, own.w);
	vec3 sunlit = mix(mix(low, mine, mix(bare(fill + sun, own.x, lines), smoothstep(0.20, 0.26, sun), paint_left())), mine, own.w);
	DIFFUSE_LIGHT += sun_adds(unlit, sunlit) * (1.0 - blacklight) * LIGHT_COLOR / PI;
}
