// The gorge's river. One sheet: UV is where it is in metres, vertex colour r how deep, g how fast, b how steeply it is
// falling just here, a how it slides across
// as it goes (0..1). The pattern is carried along with the water, twice over and out of
// step, so that fast water and slow water may lie side by side without the pattern being pulled apart.
// fall = 1: water in the air (UV.x across 0..1, UV.y metres down).
shader_type spatial;
render_mode cull_disabled, depth_draw_opaque, specular_disabled;

uniform vec3 shallow : source_color = vec3(0.34, 0.62, 0.50);
uniform vec3 middle : source_color = vec3(0.06, 0.36, 0.32);
uniform vec3 deep : source_color = vec3(0.012, 0.145, 0.160);
uniform float fall = 0.0;
uniform float still = 0.0;         // a pool in a cave: no vertex colours
uniform float speed = 1.6;
uniform float day = 1.0;

varying vec3 wp;

float h2(vec2 p) {
	vec3 a = fract(vec3(p.xyx) * 0.1031);
	a += dot(a, a.yzx + 33.33);
	return fract((a.x + a.y) * a.z);
}

float vn(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y);
}

float ripple(vec2 q, float rush) {
	return vn(q * vec2(2.1, mix(1.6, 0.55, rush))) * 0.45 + vn(q * vec2(5.0, mix(3.8, 1.3, rush)) + 9.0) * 0.35 + vn(q * vec2(11.0, mix(8.0, 3.0, rush)) + 31.0) * 0.20;
}

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (fall < 0.5) {
		float g = mix(COLOR.g, 0.05, still);
		VERTEX.y += (sin(wp.x * 1.3 + TIME * 2.1 + wp.z * 0.7) * 0.02 + sin(wp.z * 1.9 - TIME * 5.0) * 0.045 * g) * smoothstep(0.02, 0.3, mix(COLOR.r, 0.5, still));
	}
}

void fragment() {
	if (fall > 0.5) {
		float edge = min(UV.x, 1.0 - UV.x) * 2.0;
		vec2 q = vec2(UV.x * 8.0, UV.y * 0.30 - TIME * speed * 1.5);
		float a = vn(q) * 0.6 + vn(q * vec2(2.7, 1.4) + 5.0) * 0.4;
		float strand = smoothstep(0.34, 0.66, a);
		ALBEDO = mix(middle * 1.4, vec3(0.88, 0.96, 0.95), strand * 0.85 + 0.1) * mix(0.32, 1.0, day);
		ALPHA = clamp((0.26 + 0.62 * strand) * smoothstep(0.0, 0.30, edge + (a - 0.5) * 0.7), 0.0, 0.92);
		EMISSION = vec3(0.08, 0.12, 0.12) * strand * day;
	} else {
		float d = mix(COLOR.r, 0.8, still);
		float g = mix(COLOR.g, 0.05, still);
		float steep = COLOR.b * (1.0 - still);
		// (u, z): the pattern is slid along, never turned, or it would be wrung like a cloth where the river bends
		vec2 way = vec2((COLOR.a * 2.0 - 1.0) * step(0.01, g), 1.0);
		float cyc = 0.55;
		float p0 = fract(TIME / cyc);
		float p1 = fract(TIME / cyc + 0.5);
		float v = g * 8.0 * cyc;
		vec2 q0 = UV - way * v * (p0 - 0.5);
		vec2 q1 = UV - way * v * (p1 - 0.5) + 17.0;
		float slow = TIME * 0.12;
		float a = mix(ripple(q0 + slow, g), ripple(q1 - slow, g), abs(p0 - 0.5) * 2.0);
		vec3 c = mix(shallow, middle, smoothstep(0.06, 0.42, d));
		c = mix(c, deep, smoothstep(0.40, 1.0, d));
		// glints lying along the way it goes
		float glint = smoothstep(mix(0.50, 0.58, g), mix(0.86, 0.70, g), a) * (0.16 + 0.42 * g) + smoothstep(0.035, 0.0, abs(a - 0.52)) * 0.05;
		// white water: where it is quick over shallow ground, where it falls, and a thin line along the shore
		float foam = smoothstep(0.62 - 0.34 * g, 0.80 - 0.30 * g, a) * smoothstep(0.30, 0.75, g);
		foam = max(foam, steep * smoothstep(0.24, 0.50, a));
		foam = max(foam, smoothstep(0.10, 0.03, d + (a - 0.5) * 0.10) * 0.75 * (1.0 - still));
		float graze = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 3.0);
		c = mix(c, vec3(0.30, 0.52, 0.46), graze * 0.40 * smoothstep(0.10, 0.95, a));          // the green light off the walls
		vec3 col = mix(c, vec3(0.86, 0.95, 0.92), clamp(glint + foam * 0.92, 0.0, 1.0));
		col = mix(vec3(0.06, 0.12, 0.20) * (0.4 + 0.6 * a) + vec3(0.30, 0.38, 0.46) * clamp(foam * 0.42 + glint * 0.30, 0.0, 1.0), col, day);
		ALBEDO = col;
		ALPHA = clamp(max(mix(0.30, 0.88, smoothstep(0.05, 0.85, d)) + graze * 0.4, foam * 0.92), 0.0, 0.97) * smoothstep(0.0, 0.03, d);
		if (!FRONT_FACING) {
			ALBEDO = mix(vec3(0.08, 0.17, 0.22), vec3(0.50, 0.84, 0.76), day) * (0.7 + 0.5 * a);
			ALPHA = 0.55;
		}
		EMISSION = col * (0.05 + 0.08 * day);
		float nx = vn(UV * 1.6 + vec2(0.4, 0.0) + TIME * 0.4) - vn(UV * 1.6 - vec2(0.4, 0.0) + TIME * 0.4);
		float nz = vn(UV * 1.6 + vec2(0.0, 0.4) + TIME * 0.4) - vn(UV * 1.6 - vec2(0.0, 0.4) + TIME * 0.4);
		vec3 bump = (VIEW_MATRIX * vec4(-nx * 0.3, 0.0, -nz * 0.3, 0.0)).xyz;
		NORMAL = normalize(NORMAL + bump);
		ROUGHNESS = 0.4;
		SPECULAR = 0.0;
	}
}
