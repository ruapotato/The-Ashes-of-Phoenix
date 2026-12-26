// Molten stone: slabs of dark crust drifting on something much too bright, breaking and healing as they go.
shader_type spatial;
render_mode unshaded, shadows_disabled;

uniform vec3 crust : source_color = vec3(0.23, 0.07, 0.05);
uniform vec3 warm : source_color = vec3(0.78, 0.12, 0.02);
uniform vec3 hot : source_color = vec3(1.0, 0.42, 0.05);
uniform vec3 core : source_color = vec3(1.0, 0.80, 0.30);
uniform float size = 1.0;            // metres to a slab, roughly
uniform float speed = 1.0;
uniform vec2 flow = vec2(0.05, 0.11);
uniform float glow = 1.35;

varying vec3 wp;

vec2 hash2(vec2 p) {
	uvec2 q = uvec2(ivec2(round(p))) * uvec2(1597334673u, 3812015801u);      // whole numbers: the same on both sides of every seam
	uint n = (q.x ^ q.y) * 1597334673u;
	n ^= n >> 15u;
	uint m = n * 2246822519u;
	return vec2(float(m >> 8u), float((m * 3266489917u) >> 8u)) / 16777215.0;
}

float vn(vec2 x) {
	vec2 i = floor(x);
	vec2 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash2(i).x, hash2(i + vec2(1, 0)).x, f.x), mix(hash2(i + vec2(0, 1)).x, hash2(i + vec2(1, 1)).x, f.x), f.y);
}

// distance to the nearest crack between slabs, and which slab this is
vec3 slabs(vec2 p, float t) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	float d1 = 9.0;
	float d2 = 9.0;
	vec2 who = vec2(0.0);
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 g = vec2(float(x), float(y));
			vec2 h = hash2(i + g);
			vec2 o = g + 0.5 + 0.36 * sin(t * 0.35 + TAU * h) - f;
			float d = dot(o, o);
			if (d < d1) {
				d2 = d1;
				d1 = d;
				who = h;
			} else if (d < d2) {
				d2 = d;
			}
		}
	}
	return vec3(sqrt(d2) - sqrt(d1), who);
}

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = wp.xz + vec2(wp.y * 0.7, wp.y * 0.4);
	float t = TIME * speed;
	p += flow * t;
	vec2 warp = vec2(vn(p * 0.55 + t * 0.06), vn(p * 0.55 + 31.0 - t * 0.05)) - 0.5;
	vec3 s = slabs((p + warp * 1.7) / size * 0.62, t);
	float fine = vn(p * 2.6 + t * 0.10) * 0.6 + vn(p * 6.3 - t * 0.14) * 0.4;
	// some reaches run open, some are nearly closed over
	float open = vn(p * 0.21 + 9.0 + t * 0.03);
	float heat = 1.0 - s.x * (1.9 - open * 1.1) + (fine - 0.5) * 0.42 + (open - 0.5) * 0.55 + sin(t * 0.8 + s.y * TAU) * 0.05;
	vec3 c = crust * (0.75 + 0.5 * fine) * (0.8 + 0.4 * s.z);
	c = mix(c, warm, smoothstep(0.36, 0.44, heat));
	c = mix(c, hot, smoothstep(0.60, 0.67, heat));
	c = mix(c, core, smoothstep(0.90, 0.97, heat));
	ALBEDO = c * mix(1.0, glow, smoothstep(0.36, 0.95, heat));
}
