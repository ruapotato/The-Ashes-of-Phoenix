// The world map's paper: parchment, the sea with its ripple lines, the coast, and the land in washes of colour with the hills
// shaded in. Everything drawn with a pen goes on top (scripts/ui/map_ink.gd). With `cloud` on it paints only the parts nobody
// has walked into yet, over the pen work.
shader_type canvas_item;

uniform sampler2D land : filter_linear, repeat_disable;       // r: how far out to sea, g: height
uniform sampler2D wash : filter_linear, repeat_disable;
uniform sampler2D fog : filter_linear, repeat_disable;
uniform vec2 lo = vec2(-350.0, -275.0);        // the corner of the pictures above, and their size, in map units
uniform vec2 extent = vec2(608.0, 528.0);
uniform vec2 view_lo = vec2(0.0);              // what this rectangle shows
uniform vec2 view_size = vec2(600.0);
uniform vec2 pixels = vec2(800.0, 600.0);
uniform bool cloud = false;

const vec3 INK = vec3(0.27, 0.16, 0.09);
const vec3 PAPER = vec3(0.89, 0.80, 0.61);

float h2(vec2 p) {
	uvec2 q = uvec2(ivec2(round(p))) * uvec2(1597334673u, 3812015801u);      // whole numbers: the same on both sides of every seam
	uint n = (q.x ^ q.y) * 1597334673u;
	n ^= n >> 15u;
	return float((n * 2246822519u) >> 8u) / 16777215.0;
}
float n2(vec2 x) {
	vec2 i = floor(x); vec2 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y);
}
const mat2 TW = mat2(vec2(0.80, 0.60), vec2(-0.60, 0.80));       // each octave is turned, so that no squares show
float fbm(vec2 p) {
	p = TW * p;
	float a = n2(p) * 0.5;
	p = TW * p * 2.1 + 7.0; a += n2(p) * 0.27;
	p = TW * p * 2.05 + 19.0; a += n2(p) * 0.15;
	p = TW * p * 2.07 + 31.0; a += n2(p) * 0.08;
	return a;
}

vec3 paper(vec2 px, vec2 m) {
	vec3 c = PAPER;
	c *= 0.90 + 0.18 * fbm(m * 0.018 + 3.0);                                   // old stains
	c *= 0.965 + 0.07 * fbm(px * 0.30);                                        // tooth
	c *= 0.985 + 0.03 * n2(vec2(px.x * 0.05, px.y * 0.9));                     // laid lines
	float blot = smoothstep(0.60, 0.72, fbm(m * 0.011 + 40.0));
	c = mix(c, c * vec3(0.93, 0.87, 0.77), blot);
	return c;
}

// how far outside the pictures a place is: a wide window sees past their edges, and there it is all open sea
float past(vec2 m) {
	vec2 o = max(max(lo + 3.0 - m, m - lo - extent + 3.0), vec2(0.0));
	return length(o);
}
vec2 look(vec2 m) { return texture(land, (m - lo) / extent).rg + vec2(past(m) * 1.6, 0.0); }

void fragment() {
	vec2 px = UV * pixels;
	vec2 m = view_lo + UV * view_size;
	float u = view_size.x / pixels.x;          // map units to a pixel
	vec3 page = paper(px, m);
	if (cloud) {
		vec2 w = (vec2(n2(m * 0.05), n2(m * 0.05 + 30.0)) - 0.5) * 30.0;
		float f = 0.0;
		for (int i = 0; i < 8; i++) {
			float a = float(i) * 0.7854;
			f += texture(fog, (m + w + vec2(cos(a), sin(a)) * (i % 2 == 0 ? 12.0 : 6.0) - lo) / extent).r / 8.0;
		}
		f *= 1.0 - smoothstep(0.0, 1.0, past(m + w));
		// the edge is a bank of cloud: rounded heads, each with its own line of ink
		float puff = 0.0;
		vec2 g = m * 0.085;
		for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
			vec2 id = floor(g) + vec2(float(x), float(y));
			vec2 c = id + 0.5 + (vec2(h2(id), h2(id + 9.0)) - 0.5) * 0.75;
			puff = max(puff, 1.0 - length(g - c) / (0.62 + 0.30 * h2(id + 4.0)));
		}
		float e = f + (puff - 0.34) * 1.15 * smoothstep(0.02, 0.30, f) * (1.0 - smoothstep(0.86, 1.0, f));
		float aw = max(fwidth(e), 0.002);
		float cover = smoothstep(0.42 - aw, 0.42 + aw, e);
		vec3 c = page * mix(0.93, 1.05, smoothstep(0.42, 0.85, e));
		float rim = 1.0 - smoothstep(0.6, 2.2, abs(e - 0.42) / aw);
		float inner = (1.0 - smoothstep(0.4, 1.4, abs(e - 0.62) / aw)) * smoothstep(0.40, 0.55, n2(m * 0.10 + 5.0)) + (1.0 - smoothstep(0.4, 1.4, abs(e - 0.80) / aw)) * smoothstep(0.55, 0.68, n2(m * 0.10 + 25.0)) * 0.6;
		c = mix(c, INK, rim * 0.62 + inner * 0.28);
		COLOR = vec4(c, max(cover, rim * 0.8));
	} else {
		vec2 wob = (vec2(n2(m * 0.17), n2(m * 0.17 + 60.0)) - 0.5) * 4.4;
		vec2 v = look(m + wob);
		float s = v.x + (n2(TW * m * 0.55) - 0.5) * 1.1;
		// ---- the sea: a wash that fades away from the land, and the ripple lines engravers put round a coast
		vec3 sea = mix(vec3(0.44, 0.62, 0.63), vec3(0.72, 0.74, 0.62), smoothstep(0.0, 30.0, s));
		vec3 c = mix(page, page * sea * 1.22, 0.88 - 0.38 * smoothstep(8.0, 60.0, s));
		float w = max(u, 0.05);
		for (int i = 1; i <= 5; i++) {
			float k = float(i);
			float at = k * 2.1 + k * k * 0.34;
			float gap = smoothstep(0.24 + k * 0.045, 0.36 + k * 0.045, n2(m * 0.16 + k * 13.0));
			c = mix(c, vec3(0.17, 0.33, 0.38), (1.0 - smoothstep(w * 0.4, w * 1.3, abs(s - at))) * gap * (0.62 - k * 0.09));
		}
		// far out: little waves, here and there
		vec2 cell = vec2(26.0, 15.0);
		vec2 q = m / cell + vec2(0.5 * floor(mod(m.y / cell.y, 2.0)), 0.0);
		vec2 id = floor(q);
		if (h2(id + 3.0) > 0.62 && s > 17.0) {
			vec2 l = (fract(q) - 0.5) * cell;
			float y = abs(l.y + 1.1 * cos(l.x * 1.25)) ;
			c = mix(c, vec3(0.17, 0.33, 0.38), (1.0 - smoothstep(w * 0.4, w * 1.3, y)) * (1.0 - smoothstep(4.2, 5.4, abs(l.x))) * 0.50);
		}
		// ---- the land
		float aa = max(fwidth(s), 0.001);
		float on = smoothstep(aa, -aa, s);
		if (on > 0.0) {
			float d = 2.2;
			vec2 g = vec2(look(m + vec2(d, 0.0)).y - look(m - vec2(d, 0.0)).y, look(m + vec2(0.0, d)).y - look(m - vec2(0.0, d)).y) / (2.0 * d);
			vec3 t = texture(wash, (m + wob * 2.2 - lo) / extent).rgb;
			vec3 l = page * mix(vec3(1.0), t * 1.16, 0.74);
			l *= 0.92 + 0.17 * fbm(m * 0.075 + 80.0);                          // the wash pooled as it dried
			float lit = clamp(dot(g, vec2(0.75, 0.65)) * 0.34, -0.42, 0.42);
			l *= 1.0 + (lit > 0.0 ? lit * 0.42 : lit * 0.95);
			l = mix(l, l * vec3(0.80, 0.74, 0.62), (1.0 - smoothstep(0.0, 5.0, -s)) * 0.75);      // darker along the coast
			c = mix(c, l, on);
		}
		float pen = 1.1 + 0.7 * n2(m * 0.3);
		c = mix(c, INK, (1.0 - smoothstep(pen * 0.7, pen * 1.6, abs(s) / aa)) * 0.94);
		COLOR = vec4(c, 1.0);
	}
}
