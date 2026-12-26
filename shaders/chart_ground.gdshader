// The ground of one area, drawn as a chart: colour washes, hill shading, contour lines, roads and water, from the area's own
// height, path and water functions (AreaChart samples them into textures). Rendered once per area.
shader_type canvas_item;

uniform sampler2D heights : filter_linear, repeat_disable;     // metres
uniform sampler2D paths : filter_linear, repeat_disable;       // 0..1
uniform sampler2D waters : filter_linear, repeat_disable;      // depth of water: above 0 is wet
uniform vec2 grid = vec2(128.0);
uniform float cell = 2.0;             // metres between samples
uniform float px_m = 3.0;             // chart pixels to a metre
uniform float contour = 3.0;          // metres between contour lines
uniform vec3 land = vec3(0.80, 0.77, 0.52);
uniform vec3 land2 = vec3(0.70, 0.72, 0.44);
uniform vec3 rock = vec3(0.70, 0.60, 0.47);
uniform vec3 road = vec3(0.93, 0.83, 0.62);
uniform vec3 water = vec3(0.45, 0.64, 0.68);
uniform float high = 1000.0;          // ground above this is the solid rock round a gorge
uniform float low = -1000.0;          // ground below this is the floor of something she would fall into

const vec3 INK = vec3(0.27, 0.16, 0.09);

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
float fbm(vec2 p) { return n2(p) * 0.5 + n2(p * 2.1 + 7.0) * 0.3 + n2(p * 4.3 + 19.0) * 0.2; }

// smoother than the grid it was measured on
vec2 soft(vec2 uv) {
	vec2 p = uv * grid - 0.5;
	vec2 f = fract(p);
	return (floor(p) + 0.5 + f * f * (3.0 - 2.0 * f)) / grid;
}
float hgt(vec2 uv) { return texture(heights, uv).r; }

void fragment() {
	vec2 m = UV * grid * cell;               // metres from the corner
	vec2 wob = (vec2(fbm(m * 0.35), fbm(m * 0.35 + 40.0)) - 0.5) * 1.3;
	vec2 uv = UV + wob / (grid * cell);
	vec2 e = 1.0 / grid;
	float h = (hgt(uv) * 2.0 + hgt(uv + vec2(e.x, 0.0) * 0.6) + hgt(uv - vec2(e.x, 0.0) * 0.6) + hgt(uv + vec2(0.0, e.y) * 0.6) + hgt(uv - vec2(0.0, e.y) * 0.6)) / 6.0;
	vec2 g = vec2(hgt(uv + vec2(e.x, 0.0)) - hgt(uv - vec2(e.x, 0.0)), hgt(uv + vec2(0.0, e.y)) - hgt(uv - vec2(0.0, e.y))) / (2.0 * cell);
	float steep = length(g);
	vec3 c = mix(land, land2, smoothstep(0.35, 0.65, fbm(m * 0.09)));
	c *= 0.93 + 0.14 * fbm(m * 0.8 + 11.0);
	c = mix(c, rock, smoothstep(0.35, 1.1, steep) * 0.85);
	// light from the north-west, as on every old map
	float lit = dot(normalize(vec3(-g.x, 1.0, -g.y)), normalize(vec3(-0.6, 0.75, -0.6)));
	c *= mix(1.0, clamp(0.44 + lit * 0.76, 0.58, 1.14), 0.85);
	// contour lines
	float q = h / contour;
	float line = abs(fract(q + 0.5) - 0.5) / max(fwidth(q), 0.0001);
	c = mix(c, INK, (1.0 - smoothstep(0.4, 1.5, line)) * 0.26 * smoothstep(0.05, 0.16, steep) * (1.0 - smoothstep(1.4, 3.0, steep)));
	// cliffs: strokes running downhill
	vec2 dir = steep > 0.001 ? g / steep : vec2(1.0, 0.0);
	float along = dot(m, vec2(-dir.y, dir.x)) * 0.95;
	float stroke = smoothstep(0.62, 0.90, n2(vec2(along * 1.6, dot(m, dir) * 0.25)));
	c = mix(c, INK, stroke * smoothstep(0.7, 1.6, steep) * 0.36);
	// the deep places
	c = mix(c, vec3(0.20, 0.14, 0.12), smoothstep(low + 3.0, low - 3.0, h) * 0.80);
	float solid = smoothstep(high - 12.0, high, h);
	c = mix(c, rock * (0.80 + 0.22 * fbm(m * 0.12)) * (0.93 + 0.07 * smoothstep(0.3, 0.7, abs(fract((m.x + m.y) * 0.16) - 0.5) * 2.0)), solid);
	// roads, with an inked edge
	float p = texture(paths, soft(uv)).r;
	float rough = (fbm(m * 1.1 + 70.0) - 0.5) * 0.16;
	c = mix(c, INK, smoothstep(0.16, 0.34, p + rough) * (1.0 - smoothstep(0.38, 0.60, p + rough)) * 0.50);
	c = mix(c, road, smoothstep(0.36, 0.56, p + rough) * 0.92);
	// water, darker with depth, an ink shore and a ripple line inside it
	float w = texture(waters, uv).r;
	float aw = max(fwidth(w), 0.0005);
	float wet = smoothstep(-aw, aw, w);
	vec3 wc = mix(water * 1.12, water * 0.72, smoothstep(0.1, 3.5, w)) * (0.95 + 0.1 * fbm(m * 0.5));
	float off = w / max(length(vec2(dFdx(w), dFdy(w))), 0.0001);       // pixels in from the shore
	wc = mix(wc, vec3(0.86, 0.93, 0.90), (1.0 - smoothstep(0.5, 1.6, abs(off - 6.0))) * 0.45);
	c = mix(c, wc, wet);
	c = mix(c, INK, (1.0 - smoothstep(0.8, 2.2, abs(off))) * 0.80);
	COLOR = vec4(c, 1.0);
}
