// The open sky: a plain wash of colour from the horizon up, a sun and a moon with an edge to them, and a lid of cloud that
// closes over the lot before it rains. (The light itself comes from Main's one directional light, sun by day, moon by night.)
shader_type sky;

uniform vec3 top : source_color = vec3(0.20, 0.36, 0.72);
uniform vec3 horizon : source_color = vec3(1.0, 0.74, 0.52);
uniform vec3 below_near : source_color = vec3(1.0, 0.74, 0.52);
uniform vec3 below : source_color = vec3(0.35, 0.25, 0.22);
uniform vec3 cloud : source_color = vec3(0.50, 0.52, 0.57);
uniform float cover = 0.0;              // 0 open sky .. 1 cloud from edge to edge
uniform float moon = 0.0;               // 0 the light is the sun, 1 it is the moon
uniform float shown = 1.0;              // fades both away as the one hands over to the other
uniform vec3 disc : source_color = vec3(1.0, 0.93, 0.70);

const float SUN_R = 0.040;              // half their width, in radians: bigger than life, as they feel
const float MOON_R = 0.046;

float hash(vec2 p) {
	vec3 q = fract(vec3(mod(p, 289.0).xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

float billow(vec2 p) {
	return noise(p) * 0.52 + noise(p * 2.1 + 7.3) * 0.27 + noise(p * 4.3 + 1.7) * 0.14 + noise(p * 8.7) * 0.07;
}

void sky() {
	float up = EYEDIR.y;
	float c = acos(clamp(up, -1.0, 1.0)) / (PI * 0.5);
	vec3 col;
	if (up >= 0.0) {
		col = mix(horizon, top, clamp(1.0 - pow(c, 1.0 / 0.12), 0.0, 1.0));
	} else {
		col = mix(below_near, below, clamp(1.0 - pow(2.0 - c, 1.0 / 0.02), 0.0, 1.0));
	}
	float open = shown * (1.0 - smoothstep(0.25, 0.80, cover));
	if (LIGHT0_ENABLED && open > 0.0) {
		vec3 d = normalize(LIGHT0_DIRECTION);
		float off = acos(clamp(dot(EYEDIR, d), -1.0, 1.0));
		if (moon < 0.5) {
			col += disc * vec3(1.0, 0.72, 0.42) * exp(-off * 22.0) * 0.30 * open;       // no more than a breath of glow round it
			float face = 1.0 - smoothstep(SUN_R - 0.0018, SUN_R + 0.0008, off);
			vec3 hot = mix(disc, vec3(1.0, 0.98, 0.88), 1.0 - smoothstep(0.0, SUN_R, off) * 0.8);
			col = mix(col, hot * 1.12, face * open);
		} else {
			col += vec3(0.30, 0.40, 0.62) * exp(-off * 30.0) * 0.16 * open;
			vec3 side = normalize(cross(vec3(0.0, 1.0, 0.0), d));
			vec2 at = vec2(dot(EYEDIR, side), dot(EYEDIR, cross(d, side))) / sin(MOON_R);
			float face = 1.0 - smoothstep(MOON_R - 0.0016, MOON_R + 0.0006, off);
			float seas = smoothstep(0.46, 0.60, billow(at * 1.35 + 3.1));
			float pits = smoothstep(0.70, 0.78, noise(at * 5.5 + 11.0));
			vec3 stone = mix(vec3(0.95, 0.95, 0.90), vec3(0.66, 0.71, 0.80), seas * 0.75);
			stone = mix(stone, vec3(0.74, 0.77, 0.82), pits * 0.45);
			stone *= 1.0 - 0.22 * pow(clamp(length(at), 0.0, 1.0), 4.0);
			col = mix(col, stone, face * open);
		}
	}
	if (cover > 0.001) {
		vec2 lid = EYEDIR.xz / (max(up, 0.0) + 0.16);
		float b = billow(lid * 1.15 + vec2(4.0, 9.0));
		// it comes in ragged, and then there is no gap left in it
		float there = smoothstep(1.02 - cover * 1.12, 1.30 - cover * 1.30, b + 0.16);
		vec3 grey = cloud * mix(0.72, 1.14, smoothstep(0.25, 0.75, b));
		grey = mix(grey, cloud * 1.05, smoothstep(0.30, 0.0, up));
		col = mix(col, grey, max(there, smoothstep(0.80, 1.0, cover)) * smoothstep(-0.10, 0.0, up));
		col = mix(col, cloud * 0.8, cover * (1.0 - smoothstep(-0.10, 0.0, up)) * 0.8);
	}
	COLOR = col;
}
