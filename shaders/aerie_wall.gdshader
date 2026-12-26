// The walls of the Aerie: sandstone the wind cut, banded like the canyon it stands in, with what the people who lived
// here put over it in each wing (painted curls, sailcloth, scale tiles, a painted night) - and in the still rooms, dust.
// UV is in metres: along the wall, and up it. The bands follow the height in the world, so they run from room to room.
shader_type spatial;
//RENDER_MODE

uniform vec3 dark : source_color = vec3(0.42, 0.22, 0.14);
uniform vec3 mid_ : source_color = vec3(0.80, 0.48, 0.28);
uniform vec3 light_ : source_color = vec3(0.96, 0.80, 0.60);
uniform vec3 skin_a : source_color = vec3(0.1, 0.4, 0.4);
uniform vec3 skin_b : source_color = vec3(0.9, 0.8, 0.6);
uniform vec3 skin_c : source_color = vec3(0.9, 0.4, 0.2);
uniform int skin = 0;           // 0 bare, 1 a painted dado of wind-curls, 2 sailcloth, 3 scale tiles, 4 a painted night, 5 planks
uniform float skin_top = 3.0;
uniform float skin_left = 0.8;
uniform float dust = 0.0;       // how deep the stillness lies on it
uniform float bump = 0.7;
uniform float haze = 0.0;       // for what is seen far off
uniform vec3 haze_col : source_color = vec3(0.9, 0.7, 0.6);
uniform float mist = 0.0;       // whether its foot goes down into the cloud along the bottom of the canyon
uniform vec3 mist_col : source_color = vec3(1.0, 0.93, 0.87);
uniform float out_ = 1.0;

varying vec2 uvm;
varying vec3 wp;
varying vec3 wn;
varying float shade_n;
varying float gloss;

float h2(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}
float n2(vec2 x) {
	vec2 i = floor(x);
	vec2 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y);
}
float f2(vec2 p) {
	return n2(p) * 0.55 + n2(p * 2.1 + 5.3) * 0.30 + n2(p * 4.3 + 9.1) * 0.15;
}

void vertex() {
	uvm = UV;
	NORMAL *= out_;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}

// a curl of wind: a spiral drawn in one stroke
float curl(vec2 q, float s) {
	float r = length(q);
	float a = atan(q.y, q.x * s);
	float t = fract(r * 2.6 - a / TAU);
	return smoothstep(0.17, 0.10, abs(t - 0.5)) * smoothstep(0.98, 0.90, r) * smoothstep(0.02, 0.10, r);
}

void fragment() {
	vec2 wq = vec2(wp.x + wp.y * 0.21, wp.z - wp.y * 0.17);       // (the world's own grid: no seam where a wall closes on itself)
	vec2 gq = vec2(wp.x - wp.z * 0.83 + wp.y * 0.13, wp.y * 1.07 + (wp.x + wp.z) * 0.31);
	float grit = f2(gq * 3.1) * 0.7 + f2(gq * 10.0 + 3.0) * 0.3;
	float broad = f2(wq * 0.23 + 2.0);
	// the bands: thick and thin, leaning a little, swept into scallops
	float y = wp.y + (n2(wq * 0.12) - 0.5) * 3.4 + (n2(wq * 0.45 + 8.0) - 0.5) * 0.7;
	float b1 = n2(vec2(y * 0.42, 3.0));
	float b2 = n2(vec2(y * 1.7, 11.0));
	float b3 = n2(vec2(y * 6.5, 23.0));
	float line = smoothstep(0.74, 0.80, n2(vec2(y * 3.3, 41.0)));
	float tone = b1 * 0.62 + b2 * 0.30 + b3 * 0.16 + (grit - 0.5) * 0.30 + (broad - 0.5) * 0.4;
	vec3 col = mix(dark, mid_, smoothstep(0.18, 0.52, tone));
	col = mix(col, light_, smoothstep(0.50, 0.86, tone));
	col = mix(col, dark * 0.75, line * 0.5);
	float hgt = b2 * 0.45 + b3 * 0.40 + grit * 0.25 - line * 0.25;
	gloss = 0.0;
	if (skin > 0) {
		float edge = skin_top + (f2(uvm * vec2(0.8, 0.3) + 13.0) - 0.5) * (skin == 2 ? 0.5 : 1.5);
		float on = smoothstep(edge, edge - 0.10, uvm.y) * smoothstep(0.0, 0.05, f2(uvm * 0.62 + 31.0) - (0.62 - skin_left * 0.44));
		vec3 c = skin_a;
		float sh = 0.5;
		if (skin == 1) {
			// plaster, and along it a running border of curls, each blowing into the next
			c = skin_a * (0.86 + 0.28 * grit);
			vec2 q = vec2(uvm.x / 1.9, (uvm.y - skin_top + 1.15) / 0.95);
			float id = floor(q.x);
			vec2 f = vec2(fract(q.x) - 0.5, q.y) * vec2(2.0, 1.0);
			float s = mod(id, 2.0) < 0.5 ? 1.0 : -1.0;
			c = mix(c, skin_b, curl(f * vec2(1.0, s), 1.0) * 0.95);
			float rail = smoothstep(0.06, 0.04, abs(q.y - 1.0)) + smoothstep(0.06, 0.04, abs(q.y + 1.0));
			c = mix(c, skin_c, clamp(rail, 0.0, 1.0));
			float low_ = step(q.y, -1.0);
			vec2 z = vec2(uvm.x * 1.3, uvm.y * 1.3 + 0.22 * sin(uvm.x * 2.6));
			c = mix(c, mix(skin_a * 0.72, skin_c * 0.9, smoothstep(0.44, 0.47, abs(fract(z.y) - 0.5))), low_);
		} else if (skin == 2) {
			// sailcloth: broad seamed panels, reef-points, a patch here and there
			float px = uvm.x / 1.55;
			float id = floor(px);
			float f = fract(px);
			float seam = smoothstep(0.045, 0.02, min(f, 1.0 - f));
			float weave = 0.5 + 0.25 * sin(uvm.x * 90.0) * sin(uvm.y * 90.0);
			c = mix(skin_b, skin_a, step(0.62, h2(vec2(id, 4.0))));
			c = mix(c, skin_c, step(0.88, h2(vec2(id, 9.0))));
			c *= 0.80 + 0.22 * grit + 0.10 * weave + 0.10 * sin(f * 3.1416);
			float st = step(0.5, fract(uvm.y * 6.0)) * smoothstep(0.014, 0.008, abs(min(f, 1.0 - f) - 0.055));
			c = mix(c, vec3(0.30, 0.20, 0.14), st * 0.8);
			vec2 pc = floor(vec2(px * 1.0, uvm.y / 1.3));
			vec2 pq = vec2(f, fract(uvm.y / 1.3)) - vec2(0.34, 0.30) - 0.36 * vec2(h2(pc + 3.0), h2(pc + 5.0));
			float pa = (h2(pc + 11.0) - 0.5) * 1.2;
			pq = vec2(pq.x * cos(pa) - pq.y * sin(pa), pq.x * sin(pa) + pq.y * cos(pa));
			float patch_ = step(0.91, h2(pc + 17.0)) * step(max(abs(pq.x) * (0.8 + 0.7 * h2(pc + 7.0)), abs(pq.y)), 0.17);
			c = mix(c, skin_c * (0.8 + 0.4 * grit), patch_ * 0.85);
			c *= 1.0 - seam * 0.30;
			sh = 0.4 + 0.35 * sin(f * 3.1416) + weave * 0.08;
		} else if (skin == 3) {
			// scale tiles, lapped like a fish
			vec2 g = uvm / vec2(0.46, 0.34);
			float row = floor(g.y);
			float best = 0.0;
			vec2 idb = vec2(0.0);
			for (int k = 0; k < 2; k++) {
				float rr = row + float(k);
				vec2 q = vec2(fract(g.x + mod(rr, 2.0) * 0.5) - 0.5, g.y - rr);
				float d = length(q * vec2(1.7, 0.86) - vec2(0.0, 0.10));
				if (d < 0.95) {
					best = 0.95 - d;
					idb = vec2(floor(g.x + mod(rr, 2.0) * 0.5), rr);
				}
			}
			float t = h2(idb);
			c = mix(skin_a * (0.55 + 0.75 * t), skin_b, step(0.86, t) * 0.8);
			c = mix(c, skin_c, step(0.95, h2(idb + 5.0)));
			c *= 0.35 + 0.75 * smoothstep(0.0, 0.16, best);
			sh = 0.3 + 0.7 * smoothstep(0.0, 0.5, best);
			gloss = on * 0.7;
		} else if (skin == 4) {
			// a night, painted by somebody who lay on their back to look at it
			float sw = f2(uvm * 0.5 + vec2(0.0, 0.4 * sin(uvm.x * 0.5)));
			c = mix(skin_a * 0.7, skin_a * 1.5, sw);
			vec2 g = uvm / 0.62;
			vec2 q = fract(g) - 0.5 + 0.55 * (vec2(h2(floor(g)), h2(floor(g) + 7.0)) - 0.5);
			float a = atan(q.y, q.x);
			float star = smoothstep(0.02, 0.0, length(q) - 0.05 - 0.07 * pow(abs(cos(a * 2.5)), 6.0) * h2(floor(g) + 3.0));
			c = mix(c, skin_b, star * step(0.45, h2(floor(g) + 1.0)));
		} else {
			float px = uvm.x / 0.36;
			float id = floor(px);
			float f = fract(px);
			float grain = n2(vec2(uvm.x * 22.0, uvm.y * 1.3 + id * 9.0));
			c = mix(skin_a, skin_b, clamp(0.30 + 0.5 * h2(vec2(id, 2.0)) + (grain - 0.5) * 0.6, 0.0, 1.0));
			c *= 1.0 - 0.7 * smoothstep(0.05, 0.01, min(f, 1.0 - f));
			float nail = smoothstep(0.030, 0.020, length(vec2((f - 0.5) * 0.36, fract(uvm.y / 1.4) * 1.4 - 0.2)));
			c = mix(c, skin_c, nail);
			sh = 0.5 + 0.2 * grain - 0.4 * smoothstep(0.05, 0.01, min(f, 1.0 - f));
		}
		float rim_ = smoothstep(0.0, 0.16, f2(uvm * 0.62 + 31.0) - (0.62 - skin_left * 0.44));
		c = mix(c * 0.6, c, rim_);
		col = mix(col, c, on);
		hgt = mix(hgt, sh + 0.2, on);
	}
	if (dust > 0.0) {
		// what the stillness leaves: every ledge of it furred over, and the colour gone out of the rest
		float g0 = dot(col, vec3(0.32, 0.50, 0.18));
		col = mix(col, vec3(g0) * vec3(0.94, 0.95, 1.02), dust * 0.86);
		float fur = smoothstep(0.35, 0.75, f2(uvm * vec2(0.8, 1.6) + 3.0) + b3 * 0.35);
		col = mix(col, vec3(0.62, 0.61, 0.63) * (0.75 + 0.4 * grit), fur * dust * 0.72);
		float drip = smoothstep(0.55, 0.9, n2(vec2(uvm.x * 3.0, uvm.y * 0.25)));
		col *= 1.0 - drip * dust * 0.25;
		hgt = mix(hgt, 0.4 + 0.3 * fur, dust * 0.6);
		gloss *= 1.0 - dust;
	}
	ALBEDO = mix(col * COLOR.rgb, haze_col, haze);
	float h = hgt * 0.14;
	vec3 dpx = dFdx(VERTEX);
	vec3 dpy = dFdy(VERTEX);
	vec3 r1 = cross(dpy, NORMAL);
	vec3 r2 = cross(NORMAL, dpx);
	float det = dot(dpx, r1);
	vec3 g = sign(det) * (dFdx(h) * r1 + dFdy(h) * r2);
	float far = smoothstep(30.0, 8.0, -VERTEX.z);
	NORMAL = normalize(abs(det) * NORMAL - g * bump * far);
	if (mist > 0.0) {
		float m = smoothstep(-12.0, -44.0, wp.y + (n2(wq * 0.13 + vec2(TIME * 0.05, 0.0)) - 0.5) * 14.0);
		if (mist > 1.5) {            // far off, it goes into the cloud just where the painted canyon behind it does
			vec3 dv = normalize(wp - CAMERA_POSITION_WORLD);
			m = smoothstep(-0.17, -0.44, dv.y);
			//FADE
		}
		ALBEDO *= 1.0 - m;
		EMISSION = mist_col * m * 0.93;
	}
	shade_n = grit;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	float ndl = dot(NORMAL, LIGHT) + (shade_n - 0.5) * 0.24;
	float lit = mix(smoothstep(-0.12, 0.20, ndl), clamp(ndl, 0.0, 1.0), 0.40) * ATTENUATION;
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * lit;
	vec3 hv = normalize(VIEW + LIGHT);
	SPECULAR_LIGHT += LIGHT_COLOR / PI * pow(max(dot(NORMAL, hv), 0.0), 34.0) * gloss * 0.7 * ATTENUATION;
}
