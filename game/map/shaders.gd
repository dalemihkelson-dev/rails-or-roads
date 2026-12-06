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
uniform float detail = 0.0;   // 1 at the Cinematic graphics level: facade and roof detail
varying vec3 wpos;
varying vec3 wnrm;
float h21(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y); }
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	// vertex colours are written in sRGB
	vec3 base = pow(COLOR.rgb, vec3(2.2));
	// a little grime and variation, and darker where walls meet the ground
	// a soft vertical gradient: a touch darker low down, lighter near the top
	base *= 0.92 + 0.1 * smoothstep(0.0, 1.5, wpos.y);
	ALBEDO = base;
	ROUGHNESS = 0.85;
	SPECULAR = 0.3;
	if (abs(wnrm.y) < 0.5) {
		float ao = mix(0.55, 1.0, smoothstep(0.0, 0.05, wpos.y));
		float along = dot(wpos.xz, vec2(-wnrm.z, wnrm.x));
		vec2 cell = vec2(along / bay_w, wpos.y / floor_h);
		vec2 f = fract(cell);
		// fade the window grid out where it would shimmer (far away), keep its average look
		float aa = clamp(1.6 - 1.4 * max(fwidth(cell.x), fwidth(cell.y)), 0.0, 1.0);
		bool shop = wpos.y < floor_h * 1.15;
		float win = shop ? step(0.08, f.x) * step(f.x, 0.92) * step(0.15, f.y) * step(f.y, 0.85)
			: step(0.18, f.x) * step(f.x, 0.82) * step(0.28, f.y) * step(f.y, 0.82);
		float r = h21(floor(cell) + floor(wpos.xz * 7.0));
		vec3 glass = mix(vec3(0.05, 0.08, 0.12), base * 0.35, 0.3);
		float cover = mix(0.33, win, aa);
		if (detail > 0.5) {
			// weathering streaks under the windows and slab lines between floors
			float grime = vn(vec2(along * 90.0, wpos.y * 6.0));
			base *= 1.0 - 0.1 * grime * aa;
			base *= 1.0 - 0.18 * (1.0 - smoothstep(0.0, 0.07, f.y)) * aa * (shop ? 0.0 : 1.0);
			// glass picks up the sky at grazing angles; some windows have pale blinds by day
			float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
			glass = mix(glass, vec3(0.42, 0.52, 0.62) * (1.0 - night * 0.9), clamp(0.15 + fres * 0.7, 0.0, 1.0));
			glass = mix(glass, vec3(0.62, 0.6, 0.55), step(0.82, r) * (1.0 - night) * 0.6);
		}
		ALBEDO = mix(base, glass, cover * 0.85) * ao;
		ROUGHNESS = mix(0.85, mix(0.1, 0.04, detail), cover);
		METALLIC = cover * 0.3;
		float lit = (shop ? step(mix(0.25, 0.85, late), r) : step(mix(0.42, 0.8, late), r)) * win;
		lit = mix(0.06, lit, aa) * night;
		vec3 warm = shop ? vec3(1.0, 0.86, 0.62) : mix(vec3(1.0, 0.76, 0.42), vec3(0.72, 0.84, 1.0), step(0.85, r));
		EMISSION = warm * lit * (shop ? 3.0 : 2.4);
	} else if (wnrm.y > 0.5) {
		// roofs: gravel, darker edges, a few rooftop lights at night
		vec3 roof = base;
		if (detail > 0.5) {
			// gravel and tar patches, darker toward low parapets
			roof *= 0.86 + 0.22 * vn(wpos.xz * 160.0) * vn(wpos.xz * 37.0 + 3.1);
		}
		ALBEDO = mix(roof, vec3(0.88, 0.9, 0.94), snow * 0.92);
		ROUGHNESS = 0.95;
		EMISSION = vec3(1.0, 0.3, 0.2) * night * step(0.995, h21(floor(wpos.xz * 30.0))) * 4.0;
		// blinking red aircraft lights on the tallest towers
		if (wpos.y > 0.9) {
			float spot = step(0.985, h21(floor(wpos.xz * 45.0)));
			EMISSION += vec3(1.0, 0.05, 0.02) * spot * step(0.55, sin(TIME * 2.6 + wpos.x * 3.0)) * (0.4 + night * 6.0);
		}
	}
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
	EMISSION = vec3(1.0, 0.62, 0.28) * COLOR.a * night * 0.55;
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
uniform vec3 deep : source_color = vec3(0.06, 0.2, 0.33);
uniform vec3 shallow : source_color = vec3(0.2, 0.42, 0.55);
uniform float detail = 0.0;   // 1 at the Cinematic graphics level: finer waves, glossier with sky fresnel
varying vec3 wpos;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = wpos.xz;
	float t = TIME * 0.35;
	float a = sin(p.x * 1.7 + t * 2.0) * 0.5 + sin(p.y * 2.3 - t * 1.6) * 0.5 + sin((p.x + p.y) * 4.1 + t * 3.1) * 0.25;
	float b = cos(p.x * 2.1 - t * 1.3) * 0.5 + cos(p.y * 1.9 + t * 2.2) * 0.5 + cos((p.x - p.y) * 3.7 - t * 2.7) * 0.25;
	NORMAL_MAP = normalize(vec3(0.5 + a * 0.07, 0.5 + b * 0.07, 1.0));
	if (detail > 0.5) {
		float c2 = sin(p.x * 9.3 + p.y * 4.1 + t * 5.0) * 0.5 + sin(p.x * -6.7 + p.y * 11.3 - t * 4.2) * 0.5;
		float d2 = cos(p.x * 7.9 - p.y * 8.6 + t * 4.6) * 0.5 + cos(p.x * 12.1 + p.y * 5.3 + t * 3.7) * 0.5;
		NORMAL_MAP = normalize(vec3(0.5 + a * 0.06 + c2 * 0.035, 0.5 + b * 0.06 + d2 * 0.035, 1.0));
	}
	vec3 col = mix(shallow, deep, 0.6);
	ALBEDO = mix(col, col * 0.25, night * 0.8);
	// our own soft sky tint at grazing angles instead of a bright mirror of the sky
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	ALBEDO = mix(ALBEDO, vec3(0.32, 0.45, 0.55) * (1.0 - night * 0.8), fres * mix(0.35, 0.6, detail));
	ROUGHNESS = mix(0.22, 0.07, detail);
	METALLIC = 0.0;
	SPECULAR = mix(0.2, 0.5, detail);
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
uniform vec3 base_col : source_color = vec3(0.42, 0.52, 0.3);
uniform vec3 town_col : source_color = vec3(0.5, 0.49, 0.46);
uniform float snow = 0.0;
uniform float has_tex = 0.0;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 towns[48];
uniform int n_towns = 0;
uniform float detail = 0.0;   // 1 at the Cinematic graphics level: field patchwork and macro variation
varying vec3 wpos;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float lum(vec3 c) { return dot(c, vec3(0.333)); }
float gh(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float gn(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(gh(i), gh(i + vec2(1, 0)), f.x), mix(gh(i + vec2(0, 1)), gh(i + vec2(1, 1)), f.x), f.y); }
void fragment() {
	float urban = 0.0;
	for (int i = 0; i < n_towns; i++) {
		float d = distance(wpos.xz, towns[i].xy);
		urban = max(urban, towns[i].w * (1.0 - smoothstep(towns[i].z * 0.35, towns[i].z, d)));
	}
	vec3 c = mix(base_col, town_col, urban);
	if (has_tex > 0.5) {
		float avg = max(lum(textureLod(tex, vec2(0.5), 12.0).rgb), 0.05);
		float a = lum(texture(tex, wpos.xz * 0.35).rgb) / avg;
		float b = lum(texture(tex, wpos.xz * 0.043 + 0.37).rgb) / avg;
		c *= mix(1.0, clamp(a * 0.5 + b * 0.5, 0.4, 1.8), 0.5 * (1.0 - urban * 0.6));
	}
	if (detail > 0.5) {
		// farm field patchwork (about 400 m fields on a slightly rotated grid) fading into towns
		vec2 q = mat2(vec2(0.96, 0.28), vec2(-0.28, 0.96)) * wpos.xz / vec2(4.2, 2.6);
		q.x += gh(vec2(floor(q.y), 7.0)) * 3.0;   // offset each row so fields don't line up
		vec2 cell = floor(q), fq = fract(q);
		// split some fields in two or three so sizes vary
		float parts = 1.0 + floor(gh(cell + 11.3) * 3.0);
		float sub = floor(fq.x * parts);
		fq.x = fract(fq.x * parts);
		cell = cell * 4.0 + vec2(sub, 0.0);
		float k = gh(cell);
		vec3 field = k < 0.25 ? vec3(0.62, 0.6, 0.36) : k < 0.45 ? vec3(0.36, 0.5, 0.24) : k < 0.6 ? vec3(0.5, 0.44, 0.3) : vec3(0.44, 0.55, 0.29);
		float rows = 0.94 + 0.06 * sin((k > 0.5 ? q.x : q.y) * 90.0);
		float hedge = 1.0 - (1.0 - smoothstep(0.0, 0.03, min(min(fq.x, fq.y), min(1.0 - fq.x, 1.0 - fq.y)))) * 0.35;
		float rural = 1.0 - smoothstep(0.1, 0.5, urban);
		c = mix(c, c * (field / vec3(0.42, 0.52, 0.3)) * rows * hedge, rural * 0.7);
		c *= 0.88 + 0.24 * gn(wpos.xz * 0.15);   // large soft variation, no tiling
	}
	c = mix(c, vec3(0.88, 0.9, 0.93), snow);
	ALBEDO = c;
	ROUGHNESS = 0.95;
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
float hash(vec3 p) { p = fract(p * 0.3183099 + 0.1); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
void sky() {
	float y = EYEDIR.y;
	vec3 c = mix(hor_col, top_col, smoothstep(0.0, 0.55, y));
	c = mix(c, ground_col, smoothstep(0.0, -0.08, y));
	if (LIGHT0_ENABLED) {
		float d = dot(EYEDIR, LIGHT0_DIRECTION);
		c += LIGHT0_COLOR * smoothstep(0.9993, 0.9998, d) * 6.0 * LIGHT0_ENERGY;
		c += glow_col * pow(max(d, 0.0), 6.0) * glow_amt * (1.0 - smoothstep(0.0, 0.5, y));
	}
	vec3 g = floor(EYEDIR * 260.0);
	float s = step(0.9975, hash(g)) * night * smoothstep(0.02, 0.25, y);
	c += vec3(s) * (0.6 + 0.4 * sin(TIME * 2.0 + hash(g + 3.0) * 30.0));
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
varying float trunk;
varying float seed;
varying vec3 nrm;
void vertex() {
	trunk = VERTEX.y < 0.028 ? 1.0 : 0.0;
	seed = fract(sin(float(INSTANCE_ID) * 12.9898) * 43758.5453);
	// bare trees: the crown shrinks to a thin, twiggy shape
	if (trunk < 0.5) {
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
		bool conifer = seed < 0.18;
		vec3 leaf = conifer ? evergreen : mix(c, fall, autumn);
		vec3 twigs = vec3(0.16, 0.12, 0.10);
		ALBEDO = conifer ? leaf : mix(leaf, twigs, bare);
		ALBEDO = mix(ALBEDO, vec3(0.9, 0.92, 0.95), snow * smoothstep(0.2, 0.8, nrm.y) * 0.85);
	}
	ROUGHNESS = 0.95;
}
"""
