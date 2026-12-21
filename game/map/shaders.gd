class_name Shaders
## Shader code for the 3D city. Every material that changes between day and
## night reads the global-style uniform `night` (0 = noon, 1 = midnight), which
## the city sets each frame.

## Buildings: vertex colour walls with a window grid; windows light up at night.
const BUILDING := """
shader_type spatial;
render_mode cull_disabled;
uniform float night = 0.0;
uniform float floor_h = 0.03;
uniform float snow = 0.0;
uniform float late = 0.0;
uniform float bay_w = 0.028;
uniform vec3 sky_tint = vec3(0.55, 0.68, 0.82);
// CC0 surface photos (Poly Haven, fetched by the build); has_tex = 0 keeps the plain look
uniform sampler2D brick_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stain_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tile_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float has_tex = 0.0;
// UV.x: a random number per building; UV.y: 0 house or low-rise, 0.5 mid-rise, 1 tower, -1 rooftop plant.
// UV2.x: height of the building's roof (map units).
varying vec3 wpos;
varying vec3 wnrm;
varying vec2 bid;
varying float roof_y;
float h21(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n21(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y); }
// a photo's colour relative to its own average: multiplies a building's colour without changing its hue
vec3 detail(sampler2D t, vec2 uv) {
	vec3 avg = textureLod(t, vec2(0.5), 12.0).rgb;
	return clamp(texture(t, uv).rgb / max(avg, vec3(0.02)), vec3(0.0), vec3(2.2));
}
float lum(vec3 c) { return dot(c, vec3(0.3, 0.55, 0.15)); }
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	bid = UV;
	roof_y = UV2.x;
	if (UV2.x <= 0.0) {
		// growth towers (a scaled box per instance): seed from where it stands, class from its height
		vec3 o = MODEL_MATRIX[3].xyz;
		float hy = length(MODEL_MATRIX[1].xyz);
		bid = vec2(fract(sin(dot(o.xz, vec2(12.9898, 78.233))) * 43758.5453), hy > 0.45 ? 1.0 : 0.5);
		roof_y = -1.0;
	}
}
void fragment() {
	// vertex colours are written in sRGB
	vec3 base = pow(COLOR.rgb, vec3(2.2));
	float seed = bid.x;
	float cls = bid.y;
	ALBEDO = base;
	ROUGHNESS = 0.85;
	SPECULAR = 0.35;
	if (cls < -0.5) {
		// rooftop plant (stair cores, air handlers, tanks): plain metal with louvres, no windows
		if (abs(wnrm.y) < 0.5) {
			float lv = 1.0 - 0.18 * step(0.5, fract(wpos.y * 900.0));
			ALBEDO = mix(base * lv, vec3(0.9, 0.92, 0.95), snow * 0.3);
			ROUGHNESS = 0.6;
		} else {
			ALBEDO = mix(base * 0.95, vec3(0.9, 0.92, 0.95), snow * 0.92);
		}
	} else if (abs(wnrm.y) < 0.5) {
		float along = dot(wpos.xz, vec2(-wnrm.z, wnrm.x));
		// each building gets its own floor height and window rhythm
		float fh = floor_h * mix(0.9, 1.12, fract(seed * 7.3));
		float bw = bay_w * (cls > 0.75 ? mix(0.55, 0.8, fract(seed * 3.1)) : mix(0.85, 1.35, fract(seed * 5.7)));
		vec2 cell = vec2(along / bw, wpos.y / fh);
		vec2 f = fract(cell);
		float aa = clamp(1.6 - 1.4 * max(fwidth(cell.x), fwidth(cell.y)), 0.0, 1.0);
		float top = roof_y > 0.0 ? roof_y - wpos.y : 1.0;     // distance below the roof line
		bool shop = wpos.y < fh * 1.1 && cls > 0.2;
		bool curtain = cls > 0.75 && fract(seed * 13.7) < 0.6;  // glass towers
		float r = h21(floor(cell) + seed * 91.0);
		// grime: soft vertical streaks and a darker band where walls meet the ground
		float streak = n21(vec2(along * 40.0, wpos.y * 3.0 + seed * 9.0));
		float ao = mix(0.5, 1.0, smoothstep(0.0, 0.045, wpos.y));
		vec3 wall = base * (0.9 + 0.12 * streak);
		if (has_tex > 0.5) {
			// 1 map unit = 100 m: brick photo tiles every 1.2 m, weather stains every ~20 m
			vec2 wuv = vec2(along, wpos.y);
			bool brick = cls < 0.75 && base.r > base.g * 1.12 && base.r > base.b * 1.2;
			if (brick) {
				wall *= mix(vec3(1.0), detail(brick_tex, wuv / 0.012 + seed * 7.0), 0.8);
			}
			float st = lum(detail(stain_tex, wuv / vec2(0.2, 0.14) + seed * 3.0));
			wall *= mix(1.0, st, brick ? 0.25 : 0.4);
		}
		float win;
		if (curtain) {
			// glass curtain wall: thin mullions, a spandrel band at each floor
			win = step(0.06, f.x) * step(f.x, 0.94) * step(0.2, f.y) * step(f.y, 0.97);
		} else if (shop) {
			win = step(0.06, f.x) * step(f.x, 0.94) * step(0.12, f.y) * step(f.y, 0.88);
		} else if (cls < 0.25) {
			// houses and low-rise: fewer, smaller windows
			win = step(0.3, f.x) * step(f.x, 0.7) * step(0.32, f.y) * step(f.y, 0.78);
		} else {
			win = step(0.2, f.x) * step(f.x, 0.8) * step(0.28, f.y) * step(f.y, 0.84);
		}
		// a cornice band just under the roof on mid-rises and houses
		float cornice = (!curtain && top < 0.007 && top > 0.0) ? 1.0 : 0.0;
		win *= 1.0 - cornice;
		// window frame: a dark rim around each opening suggests depth
		float rim = 0.0;
		if (!curtain) {
			vec2 e = min(f - vec2(0.18, 0.26), vec2(0.82, 0.86) - f);
			rim = (1.0 - smoothstep(0.0, 0.06, min(e.x, e.y))) * win;
		}
		// glass reflects the sky (lighter up high), with blinds drawn here and there
		float blind = step(0.8, r);
		vec3 sky = sky_tint * mix(0.55, 1.05, clamp(wpos.y * 0.8, 0.0, 1.0));
		vec3 glass = mix(vec3(0.03, 0.05, 0.08), sky * 0.5, 0.55 + 0.25 * fract(seed * 5.1));
		glass = mix(glass, vec3(0.62, 0.6, 0.55), blind * 0.35);
		if (curtain) {
			vec3 tint = mix(vec3(0.25, 0.42, 0.5), vec3(0.42, 0.45, 0.5), fract(seed * 2.3));
			tint = mix(tint, vec3(0.45, 0.38, 0.28), step(0.8, fract(seed * 4.9)));  // a few bronze towers
			glass = mix(tint * 0.35, sky * 0.55, 0.5);
			wall = mix(base, vec3(0.6, 0.62, 0.64), 0.5);
		}
		float cover = mix(curtain ? 0.88 : 0.33, win, aa);
		wall = mix(wall, wall * 1.25 + 0.04, cornice);
		ALBEDO = mix(wall, glass, cover) * ao * (1.0 - rim * 0.45);
		ROUGHNESS = mix(0.88, curtain ? 0.06 : 0.12, cover);
		METALLIC = cover * (curtain ? 0.55 : 0.25);
		SPECULAR = mix(0.3, 0.6, cover);
		// shops: a coloured awning band over the shopfront
		if (shop && f.y > 0.88) {
			vec3 aw = mix(vec3(0.6, 0.12, 0.1), vec3(0.12, 0.35, 0.28), step(0.5, fract(seed * 17.0)));
			ALBEDO = mix(aw, vec3(0.75, 0.7, 0.55), step(0.7, fract(seed * 23.0)));
			ROUGHNESS = 0.8;
			METALLIC = 0.0;
		}
		float lit = (shop ? step(mix(0.2, 0.8, late), r) : step(mix(0.45, 0.82, late), r)) * win;
		// far away, single windows would shimmer: light whole groups of windows instead,
		// so a night skyline reads as dark walls with lit floors, not an even glow
		vec2 gcell = cell / vec2(4.0, 1.0);
		float aa2 = clamp(1.6 - 1.4 * max(fwidth(gcell.x), fwidth(gcell.y)), 0.0, 1.0);
		float far_lit = step(0.72, h21(floor(gcell) + seed * 17.0)) * 0.4;
		lit = mix(0.04, mix(far_lit, lit, aa), aa2) * night;
		vec3 warm = shop ? vec3(1.0, 0.86, 0.62) : mix(vec3(1.0, 0.74, 0.42), vec3(0.75, 0.86, 1.0), step(0.82, r));
		warm *= 0.7 + 0.6 * h21(floor(cell) + 3.7);
		EMISSION = warm * lit * (shop ? 3.4 : 2.6);
		// towers: a soft wash of light up the base at night
		EMISSION += base * night * 0.5 * (1.0 - smoothstep(0.0, 0.08, wpos.y)) * step(0.5, cls);
	} else if (wnrm.y > 0.5) {
		// roofs: gravel, white membranes, green roofs and dark tar, mixed by building
		float k = fract(seed * 11.3);
		vec3 rc = base;
		if (cls > 0.2) {
			rc = k < 0.35 ? vec3(0.62, 0.62, 0.6) : (k < 0.5 ? vec3(0.3, 0.42, 0.24) : (k < 0.6 ? vec3(0.78, 0.78, 0.76) : base));
		} else {
			// houses and low-rise: shingles, dark tar, pale gravel
			rc = k < 0.3 ? vec3(0.26, 0.26, 0.27) : (k < 0.5 ? vec3(0.55, 0.53, 0.5) : base);
		}
		// membrane seams and gravel, and weathered patches
		float seam = 1.0 - 0.12 * smoothstep(0.92, 1.0, fract(dot(wpos.xz, vec2(0.7, 0.7)) * 70.0 + seed));
		float g = n21(wpos.xz * 600.0) * 0.4 + n21(wpos.xz * 90.0) * 0.6;
		rc *= (0.82 + 0.3 * g) * seam;
		if (has_tex > 0.5) {
			if (cls < 0.2 && k >= 0.3) {
				// houses: clay or slate tiles (4 m tile photo), hue kept from the house's palette
				rc *= mix(vec3(1.0), detail(tile_tex, wpos.xz / 0.04 + seed * 5.0), 0.8);
			}
			// flat roofs and all roofs from afar: weathering
			rc *= mix(1.0, lum(detail(stain_tex, wpos.xz / 0.15 + seed * 2.0)), 0.45);
		}
		ALBEDO = mix(rc, vec3(0.9, 0.92, 0.95), snow * 0.92);
		ROUGHNESS = 0.95;
		// a few small rooftop lights (points, not whole patches of roof)
		float dot_r = 1.0 - step(0.12, length(fract(wpos.xz * 30.0) - 0.5));
		EMISSION = vec3(1.0, 0.3, 0.2) * night * step(0.995, h21(floor(wpos.xz * 30.0))) * dot_r * 4.0;
		// blinking red aircraft lights on the tallest towers
		if (wpos.y > 0.9) {
			float spot = step(0.985, h21(floor(wpos.xz * 45.0))) * (1.0 - step(0.15, length(fract(wpos.xz * 45.0) - 0.5)));
			EMISSION += vec3(1.0, 0.05, 0.02) * spot * step(0.55, sin(TIME * 2.6 + wpos.x * 3.0)) * (0.4 + night * 6.0);
		}
	}
}
"""

## Surf along shores: turquoise shallows off beaches and white foam where small waves break.
## UV.x: distance along the shore; UV.y: -1..1 across (COLOR.g says which edge is the shore).
const SURF := """
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled;
uniform float night = 0.0;
varying float f;
varying float urban;
varying float along;
float h21(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n21(vec2 p) { vec2 i = floor(p); vec2 q = fract(p); q = q * q * (3.0 - 2.0 * q);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), q.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), q.x), q.y); }
void vertex() {
	f = COLOR.g > 0.5 ? (UV.y + 1.0) * 0.5 : (1.0 - UV.y) * 0.5;
	urban = COLOR.r;
	along = UV.x;
}
void fragment() {
	float d = f * 0.25;                          // map units from the shoreline (strip is 25 m wide)
	float d0 = mix(0.06, 0.018, urban);          // where the sand or the seawall ends
	float x = max(d - d0, 0.0);
	float brk = n21(vec2(along * 90.0, 0.0)) * 0.5 + n21(vec2(along * 300.0, d * 200.0)) * 0.5;
	// a line of foam at the water's edge, and a couple of waves rolling in behind it
	float edge = 1.0 - smoothstep(0.004, 0.02 + 0.012 * brk, x);
	float roll = fract(x * 14.0 + TIME * 0.05 + brk * 0.4);
	float waves = smoothstep(0.8, 0.97, roll) * (1.0 - smoothstep(0.0, 0.14, x)) * smoothstep(0.3, 0.5, brk);
	float foam = max(edge, waves * 0.7) * mix(1.0, 0.55, urban) * (0.75 + 0.25 * brk);
	// shallows: lighter, greener water fading into the lake's own colour
	float shallow = (1.0 - urban) * (1.0 - smoothstep(0.0, 0.17, x)) * 0.5;
	vec3 sh = vec3(0.07, 0.3, 0.3);
	ALBEDO = mix(sh, vec3(0.93, 0.95, 0.95), clamp(foam, 0.0, 1.0));
	ALPHA = clamp(max(shallow, foam * 0.9), 0.0, 1.0) * step(d0 * 0.5, d);
	ROUGHNESS = mix(0.15, 0.7, foam);
	SPECULAR = 0.5;
	EMISSION = vec3(0.02, 0.03, 0.04) * night * foam;
	ALBEDO *= mix(1.0, 0.25, night);
}
"""

## Roads: vertex colour by day; dark asphalt with sodium glow at night.
const ROAD := """
shader_type spatial;
render_mode cull_disabled;
uniform float night = 0.0;
uniform float has_tex = 0.0;
uniform float snow = 0.0;
uniform float wet = 0.0;
uniform sampler2D asphalt : source_color, filter_linear_mipmap, repeat_enable;
varying vec3 wpos;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 base = pow(COLOR.rgb, vec3(2.2));
	if (has_tex > 0.5) {
		vec3 t = texture(asphalt, wpos.xz * 2.2).rgb;
		base *= mix(vec3(1.0), t / max(dot(t, vec3(0.333)), 0.05), 0.55);
	}
	// Winter roads are pale with salt and slush; rain darkens the asphalt
	// and gives it a reflective film that catches street and vehicle lights.
	base = mix(base, base * vec3(1.05, 1.03, 1.0) + vec3(0.06), snow * 0.6);
	base = mix(base, base * vec3(0.58, 0.62, 0.68), wet * 0.5);
	ALBEDO = mix(base, base * 0.45, night * 0.6);
	ROUGHNESS = mix(mix(0.9, 0.55, snow), 0.16, wet);
	SPECULAR = mix(0.3, 0.85, wet);
	METALLIC = wet * 0.08;
	// street lamps every ~35 m on both kerbs (UV.x = distance along, UV.y = -1..1 across;
	// surfaces without UVs, like markings and sidewalks, keep the plain glow)
	float lit = 0.55;
	if (UV != vec2(0.0)) {
		float sp = 0.25;
		float a = fract(UV.x / sp + step(0.0, UV.y) * 0.5) - 0.5;   // lamps staggered side to side
		float pool = exp(-a * a * 28.0) * smoothstep(-0.2, 1.0, abs(UV.y));
		float head = (1.0 - smoothstep(0.015, 0.03, abs(a) * sp)) * smoothstep(0.82, 0.95, abs(UV.y));
		lit = 0.12 + 0.9 * pool + 6.0 * head;
	}
	EMISSION = vec3(1.0, 0.62, 0.28) * COLOR.a * night * lit;
}
"""

## Transit lines: their own colour, glowing softly (more at night).
const LINE := """
shader_type spatial;
render_mode cull_disabled;
uniform float night = 0.0;
uniform float ghost = 0.0;
uniform float time_scale = 1.0;
void fragment() {
	ALBEDO = pow(COLOR.rgb, vec3(2.2));
	ROUGHNESS = 0.4;
	float pulse = ghost > 0.5 ? 0.5 + 0.5 * sin(TIME * 3.0) : 1.0;
	EMISSION = ALBEDO * (0.5 + night * 2.2) * pulse;
	ALPHA = ghost > 0.5 ? 0.55 : 1.0;
}
"""

## Lake and river water with moving ripples and sky reflections.
const WATER := """
shader_type spatial;
render_mode cull_disabled;
uniform float night = 0.0;
uniform vec3 deep : source_color = vec3(0.012, 0.06, 0.11);
uniform vec3 shallow : source_color = vec3(0.04, 0.2, 0.28);
uniform vec3 sky_col = vec3(0.55, 0.7, 0.85);
varying vec3 wpos;
float h21(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n21(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y); }
// the slope of a small wave field, built from a few moving noise layers
vec2 waves(vec2 p, float t) {
	vec2 g = vec2(0.0);
	float a = 1.0;
	float fr = 1.0;
	for (int i = 0; i < 4; i++) {
		vec2 q = p * fr + vec2(t * (0.6 + float(i) * 0.3), -t * 0.4 * float(i));
		float e = 0.05;
		float c = n21(q);
		g += a * vec2(n21(q + vec2(e, 0.0)) - c, n21(q + vec2(0.0, e)) - c) / e;
		a *= 0.55;
		fr *= 2.1;
	}
	return g;
}
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = wpos.xz;
	float t = TIME * 0.5;
	// fine ripples up close, longer swells further out
	vec2 g = waves(p * 9.0, t) * 0.05 + waves(p * 1.3 + 4.0, t * 0.4) * 0.06;
	NORMAL_MAP = normalize(vec3(0.5 + g.x, 0.5 + g.y, 1.0));
	NORMAL_MAP_DEPTH = 1.0;
	float m = n21(p * 0.6);
	vec3 col = mix(shallow, deep, 0.55 + 0.35 * m);
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 5.0);
	vec3 refl = mix(sky_col, sky_col * 0.15, night);
	ALBEDO = mix(col * mix(1.0, 0.25, night), refl * 0.6, 0.04 + fres * 0.35);
	ROUGHNESS = 0.1;
	METALLIC = 0.0;
	SPECULAR = 0.65;
	// a moonlit or lamplit sheen at night
	EMISSION = vec3(0.04, 0.06, 0.1) * night * fres;
}
"""

## Cars and trains: body colour by day, head- and tail-lights (custom data) at night.
const VEHICLE := """
shader_type spatial;
render_mode cull_disabled;
uniform float night = 0.0;
varying vec4 glow;
void vertex() { glow = INSTANCE_CUSTOM; }
void fragment() {
	ALBEDO = pow(COLOR.rgb, vec3(2.2));
	ROUGHNESS = 0.35;
	METALLIC = 0.3;
	// UV2.x marks lamps on the built models: 1 headlight, 2 tail light, 3 lit window
	float lamp = UV2.x;
	vec3 e = glow.rgb * (0.15 + night * 3.0) * glow.a;
	if (lamp > 0.5 && lamp < 1.5) {
		e = vec3(1.0, 0.93, 0.78) * (0.3 + night * 5.0);
	} else if (lamp > 1.5 && lamp < 2.5) {
		e = vec3(1.0, 0.1, 0.06) * (0.3 + night * 3.5);
	} else if (lamp > 2.5) {
		e = vec3(1.0, 0.85, 0.55) * night * 1.6;
		ALBEDO = mix(ALBEDO, vec3(1.0, 0.85, 0.55), night * 0.5);
		ROUGHNESS = 0.08;
		METALLIC = 0.0;
	}
	EMISSION = e;
}
"""

## Ground: fields and lawns, greyer and more built up toward town centres,
## with a fine detail texture (two scales so it doesn't look tiled) and snow.
const GROUND := """
shader_type spatial;
uniform float night = 0.0;
uniform vec3 base_col : source_color = vec3(0.40, 0.52, 0.27);
uniform vec3 town_col : source_color = vec3(0.37, 0.38, 0.36);
uniform float snow = 0.0;
uniform float has_tex = 0.0;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 towns[48];
uniform int n_towns = 0;
// paving around apartment, office and shop buildings (a mask painted by city3d.gd)
uniform sampler2D paved : filter_linear;
uniform vec4 paved_rect = vec4(0.0, 0.0, 0.0, 0.0);
// seasons for the tree canopy painted on the ground (same values as the 3D trees)
uniform float autumn = 0.0;
uniform float bare = 0.0;
// 1 for park polygons (same shader, own material): mown lawn with groves of trees
uniform float park = 0.0;
varying vec3 wpos;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float lum(vec3 c) { return dot(c, vec3(0.333)); }
float h21(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n21(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y); }
float fbm(vec2 p) { float v = 0.0; float a = 0.5; for (int i = 0; i < 4; i++) { v += a * n21(p); p *= 2.03; a *= 0.5; } return v; }
// Tree canopy seen from above: crowns ~7 m across (1 map unit = 100 m), each lit on its
// sun side and shaded where it meets the next. Returns rgb and the crown height (0..1) in a.
vec4 canopy(vec2 wp) {
	vec2 p = wp / 0.07;
	vec2 ip = floor(p);
	float best = 9.0;
	vec2 bo = vec2(0.0);
	float bh = 0.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 c = ip + vec2(float(x), float(y));
			float hx = h21(c);
			float hy = h21(c + 17.3);
			vec2 o = c + vec2(hx, hy) * 0.8 + 0.1 - p;
			float r = 0.75 + 0.4 * h21(c + 5.1);
			float d = length(o) / r;
			if (d < best) { best = d; bo = o / r; bh = h21(c + 9.7); }
		}
	}
	// a dome per crown: brighter on its sun side, dark in the gaps between crowns
	float crown = sqrt(clamp(1.0 - best * best, 0.0, 1.0));
	float sun = dot(-bo, normalize(vec2(-0.6, 0.8)));
	float shade = mix(0.18, 1.0, crown) * (0.8 + 0.45 * sun * crown);
	shade *= 0.8 + 0.4 * n21(p * 5.0 + bh * 40.0);   // clumps of leaves
	vec3 leaf = mix(vec3(0.08, 0.16, 0.05), vec3(0.2, 0.29, 0.08), bh);
	leaf = mix(leaf, mix(vec3(0.5, 0.22, 0.05), vec3(0.6, 0.42, 0.08), bh), autumn * step(0.25, bh));
	leaf = mix(leaf, vec3(0.26, 0.23, 0.19), bare * 0.8);
	// from far away single crowns would shimmer: blend to their average
	float aa = clamp(1.4 - 1.2 * fwidth(p.x), 0.0, 1.0);
	return vec4(leaf * mix(0.62, shade, aa), crown);
}
void fragment() {
	float urban = 0.0;
	for (int i = 0; i < n_towns; i++) {
		float d = distance(wpos.xz, towns[i].xy);
		urban = max(urban, towns[i].w * (1.0 - smoothstep(towns[i].z * 0.35, towns[i].z, d)));
	}
	// out in the country the land is a patchwork of fields; inside towns it is lawns and lots
	float town = 0.0;
	for (int i = 0; i < n_towns; i++) {
		float d = distance(wpos.xz, towns[i].xy);
		town = max(town, 1.0 - smoothstep(towns[i].z * 0.9, towns[i].z * 2.2, d));
	}
	vec2 fp = wpos.xz * 0.35 + vec2(fbm(wpos.xz * 0.15), fbm(wpos.xz * 0.15 + 7.0)) * 1.2;
	vec2 cid = floor(fp);
	vec2 cf = fract(fp);
	float k = h21(cid);
	vec3 field = base_col;
	if (k < 0.15) field = vec3(0.4, 0.4, 0.25);
	else if (k < 0.3) field = vec3(0.52, 0.52, 0.3);
	else if (k < 0.5) field = vec3(0.33, 0.48, 0.22);
	else if (k < 0.62) field = vec3(0.45, 0.53, 0.28);
	float furrow = 0.95 + 0.05 * sin((k > 0.5 ? cf.x : cf.y) * 160.0);
	float hedge = smoothstep(0.02, 0.0, min(min(cf.x, cf.y), min(1.0 - cf.x, 1.0 - cf.y)));
	field = mix(field * furrow, vec3(0.2, 0.3, 0.15), hedge * 0.6);
	vec3 lawn = base_col * (0.9 + 0.2 * fbm(wpos.xz * 1.5));
	vec3 land = mix(mix(field, base_col, 0.45), lawn, town);
	land *= 0.88 + 0.24 * fbm(wpos.xz * 0.08);
	vec3 c = mix(land, town_col * (0.9 + 0.2 * fbm(wpos.xz * 2.0)), smoothstep(0.3, 0.85, urban));
	if (park > 0.5) {
		// mown stripes about 4 m wide, a little greener than lawns around houses
		float stripe = 0.94 + 0.06 * step(0.5, fract(dot(wpos.xz, vec2(0.6, 0.8)) * 25.0));
		c = vec3(0.1, 0.2, 0.05) * stripe * (0.9 + 0.2 * fbm(wpos.xz * 3.0));   // linear (about #5a7c3e)
		urban = 0.0;
	}
	if (has_tex > 0.5) {
		float avg = max(lum(textureLod(tex, vec2(0.5), 12.0).rgb), 0.05);
		float a = lum(texture(tex, wpos.xz * 0.35).rgb) / avg;
		float b = lum(texture(tex, wpos.xz * 0.043 + 0.37).rgb) / avg;
		c *= mix(1.0, clamp(a * 0.5 + b * 0.5, 0.4, 1.8), 0.45 * (1.0 - urban * 0.6));
	}
	// tree cover: leafy neighbourhoods around town centres, woodlots and stream valleys out in the country
	float leafy = town * (1.0 - smoothstep(0.3, 0.7, urban)) * smoothstep(0.4, 0.56, fbm(wpos.xz * 0.9 + 3.0));
	float wood = (1.0 - town) * smoothstep(0.56, 0.64, fbm(wpos.xz * 0.22 + 11.0));
	float cover = max(leafy * 0.9, wood);
	if (park > 0.5) {
		cover = smoothstep(0.45, 0.62, fbm(wpos.xz * 2.2 + 5.0));   // groves 20-40 m across, open lawns between
	}
	if (cover > 0.01) {
		vec4 cn = canopy(wpos.xz);
		// ragged edges: crowns, not a hard outline
		float edge = smoothstep(0.0, 0.25, cover - (1.0 - cn.a) * 0.35);
		c = mix(c, cn.rgb, edge);
	}
	float paved_v = 0.0;
	if (paved_rect.z > 0.0) {
		vec2 puv = (wpos.xz - paved_rect.xy) / paved_rect.zw;
		if (puv.x > 0.0 && puv.y > 0.0 && puv.x < 1.0 && puv.y < 1.0) {
			float pv = smoothstep(0.4, 0.6, texture(paved, puv).r);
			// concrete slabs with joints, a little staining
			vec2 sl = fract(wpos.xz * 45.0);
			float joint = 1.0 - 0.12 * (1.0 - smoothstep(0.0, 0.06, min(min(sl.x, sl.y), min(1.0 - sl.x, 1.0 - sl.y))));
			vec3 pc = vec3(0.43, 0.43, 0.41) * joint * (0.88 + 0.2 * fbm(wpos.xz * 9.0));
			c = mix(c, pc, pv * 0.9);
			paved_v = pv;
		}
	}
	c = mix(c, vec3(0.88, 0.9, 0.93), snow);
	ALBEDO = c;
	ROUGHNESS = 0.95;
	SPECULAR = 0.2;
	// at night built-up land picks up street and shop light: warm pools on paving, a faint glow in town
	float pools = 0.55 + 0.45 * n21(wpos.xz * 40.0);
	EMISSION = vec3(1.0, 0.62, 0.32) * night * (0.018 * smoothstep(0.3, 0.9, urban) + 0.12 * paved_v * pools) * (1.0 + snow);
}
"""

## Sky with a sun disc, a warm glow at dawn and dusk, and stars at night.
const SKY := """
shader_type sky;
uniform vec3 top_col : source_color = vec3(0.32, 0.55, 0.85);
uniform vec3 hor_col : source_color = vec3(0.78, 0.86, 0.92);
uniform vec3 ground_col : source_color = vec3(0.55, 0.53, 0.48);
uniform vec3 glow_col : source_color = vec3(1.0, 0.55, 0.25);
uniform float glow_amt = 0.0;
uniform float night = 0.0;
uniform float cloud_t = 0.0;
uniform float cloud_cover = 0.45;
float hash(vec3 p) { p = fract(p * 0.3183099 + 0.1); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
float h21(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n21(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y); }
float fbm(vec2 p) { float v = 0.0; float a = 0.5; for (int i = 0; i < 5; i++) { v += a * n21(p); p = p * 2.02 + vec2(1.7, 9.2); a *= 0.5; } return v; }
void sky() {
	float y = EYEDIR.y;
	vec3 c = mix(hor_col, top_col, pow(smoothstep(-0.02, 0.6, y), 0.7));
	c = mix(c, ground_col, smoothstep(0.0, -0.08, y));
	vec3 sun_dir = vec3(0.0, 1.0, 0.0);
	vec3 sun_col = vec3(1.0);
	float sd = 0.0;
	if (LIGHT0_ENABLED) {
		sun_dir = LIGHT0_DIRECTION;
		sun_col = LIGHT0_COLOR * LIGHT0_ENERGY;
		sd = max(dot(EYEDIR, LIGHT0_DIRECTION), 0.0);
		c += glow_col * pow(sd, 6.0) * glow_amt * (1.0 - smoothstep(0.0, 0.5, y));
		c += sun_col * pow(sd, 64.0) * 0.25;
	}
	// clouds on a dome: fluffy fbm shapes lit from the sun's side
	if (y > 0.0) {
		vec2 uv = EYEDIR.xz / (y + 0.12) * 1.4 + vec2(cloud_t * 0.02, cloud_t * 0.008);
		float d = fbm(uv);
		float cov = smoothstep(1.0 - cloud_cover, 1.05 - cloud_cover * 0.5, d);
		float d2 = fbm(uv + sun_dir.xz * 0.06);
		float shade = clamp(0.6 + (d - d2) * 3.0, 0.35, 1.15);
		vec3 day_cloud = mix(vec3(0.72, 0.75, 0.8), vec3(1.0), shade) * mix(vec3(1.0), glow_col * 1.3, glow_amt * 0.5);
		vec3 cl = mix(day_cloud, vec3(0.06, 0.07, 0.1), night);
		c = mix(c, cl, cov * smoothstep(0.0, 0.12, y) * 0.9);
	}
	// the sun's disc, and stars at night
	if (LIGHT0_ENABLED && !AT_CUBEMAP_PASS) {
		c += sun_col * smoothstep(0.9993, 0.9998, sd) * 6.0;
	}
	vec3 g = floor(EYEDIR * 260.0);
	float s = step(0.9975, hash(g)) * night * smoothstep(0.02, 0.25, y);
	c += vec3(s) * (0.5 + 0.5 * hash(g + 3.0));
	COLOR = c;
}
"""


## Trees: green in summer, fall colours in October, bare with snow in winter.
const TREE := """
shader_type spatial;
render_mode cull_disabled;
uniform float autumn = 0.0;
uniform float bare = 0.0;
uniform float snow = 0.0;
uniform float conifer = -1.0;   // -1: built-in tree (some are evergreen), 0 broadleaf model, 1 pine model
varying float trunk;
varying float seed;
varying vec3 nrm;
void vertex() {
	// kit models mark bark in UV2.x (1 bark, 0.25 leaves); the built-in tree has a short trunk
	trunk = UV2.x > 0.5 ? 1.0 : (UV2.x > 0.1 ? 0.0 : (VERTEX.y < 0.028 ? 1.0 : 0.0));
	seed = fract(sin(float(INSTANCE_ID) * 12.9898) * 43758.5453);
	// bare trees: the crown shrinks to a thin, twiggy shape
	if (trunk < 0.5 && conifer < 0.5) {
		VERTEX.xz *= mix(1.0, 0.55, bare);
		VERTEX.y = mix(VERTEX.y, 0.03 + (VERTEX.y - 0.03) * 0.85, bare);
	}
	nrm = NORMAL;
}
void fragment() {
	vec3 c = pow(COLOR.rgb, vec3(2.2));
	if (trunk > 0.5) {
		ALBEDO = vec3(0.12, 0.08, 0.05);
	} else {
		vec3 fall = mix(vec3(0.75, 0.22, 0.05), vec3(0.95, 0.62, 0.08), seed);
		fall = mix(fall, vec3(0.55, 0.06, 0.04), step(0.8, seed));
		vec3 evergreen = vec3(0.05, 0.16, 0.07);
		bool pine = conifer < -0.5 ? seed < 0.18 : conifer > 0.5;
		if (conifer > -0.5) evergreen = c * 0.8;
		vec3 leaf = pine ? evergreen : mix(c, fall, autumn);
		vec3 twigs = vec3(0.16, 0.12, 0.10);
		ALBEDO = pine ? leaf : mix(leaf, twigs, bare);
		ALBEDO = mix(ALBEDO, vec3(0.9, 0.92, 0.95), snow * smoothstep(0.2, 0.8, nrm.y) * 0.85);
	}
	ROUGHNESS = 0.95;
}
"""
