// The Far Shore's water: clear where it is shallow, going green and then blue as the bottom drops away, with a
// line of foam along every beach. It reads the depth from the land itself (depth_map), so it is the same from
// above and below.
shader_type spatial;
render_mode cull_disabled, depth_draw_opaque, specular_disabled;

uniform sampler2D depth_map : filter_linear, repeat_disable;
uniform float half_size = 140.0;
uniform float tide = 0.0;
uniform float day = 1.0;
uniform vec3 shallow : source_color = vec3(0.50, 0.86, 0.78);
uniform vec3 middle : source_color = vec3(0.13, 0.60, 0.68);
uniform vec3 deep : source_color = vec3(0.04, 0.27, 0.47);
uniform vec3 night_tint : source_color = vec3(0.10, 0.17, 0.33);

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

float swell(vec2 p) {
	return sin(p.x * 0.35 + TIME * 0.9) * 0.045 + sin(p.y * 0.52 - TIME * 1.15 + p.x * 0.14) * 0.035;
}

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += swell(wp.xz) * smoothstep(138.0, 104.0, max(abs(wp.x), abs(wp.z)));
}

void fragment() {
	vec2 uv = (wp.xz + half_size) / (2.0 * half_size);
	float bed = texture(depth_map, clamp(uv, vec2(0.004), vec2(0.996))).r;
	float far = smoothstep(half_size * 0.92, half_size * 1.25, length(wp.xz));
	float d = mix(max(tide - bed, 0.0), 11.0, far);
	float a = vn(wp.xz * 0.55 + vec2(TIME * 0.22, TIME * 0.13)) * 0.6 + vn(wp.xz * 1.5 - vec2(TIME * 0.31, TIME * 0.17)) * 0.4;
	vec3 c = mix(shallow, middle, smoothstep(0.2, 3.4, d));
	c = mix(c, deep, smoothstep(3.2, 9.5, d));
	// long light brush strokes where the swell catches the sky
	float rip = abs(fract(a * 2.3 + wp.z * 0.06 + sin(wp.x * 0.08) * 0.4) - 0.5);
	float glint = smoothstep(0.055, 0.0, rip) * smoothstep(0.42, 0.72, vn(wp.xz * 0.16 + TIME * 0.04));
	// foam: two lines that come up the sand and go back
	float run = 0.16 + 0.10 * sin(TIME * 0.8 + wp.x * 0.11 + wp.z * 0.09);
	float foam = smoothstep(run + 0.10, run - 0.02, d + (a - 0.5) * 0.18);
	foam = max(foam, 0.6 * smoothstep(0.05, 0.0, abs(d - run * 2.4 - 0.12 + (a - 0.5) * 0.25)));
	foam *= (1.0 - far);
	float dist = length(CAMERA_POSITION_WORLD - wp);
	float up = FRONT_FACING ? 1.0 : 0.0;
	vec3 col = mix(c, vec3(0.95, 0.98, 0.94), clamp(foam * 0.9 + glint * 0.42 * smoothstep(90.0, 20.0, dist), 0.0, 1.0));
	col = mix(night_tint * (0.55 + 0.45 * c), col, day);
	ALBEDO = col;
	float clear_ = mix(0.22, 0.90, smoothstep(0.2, 8.5, d));
	// looking along the water one sees less of what is under it
	float graze = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 3.0);
	ALPHA = clamp(max(clear_ + graze * 0.45, foam * 0.85), 0.0, 0.97) * smoothstep(0.0, 0.03, d);
	if (!FRONT_FACING) {
		// from below: a bright ceiling
		ALBEDO = mix(vec3(0.10, 0.22, 0.32), vec3(0.62, 0.92, 0.94), day) * (0.75 + 0.5 * a);
		ALPHA = 0.55;
	}
	EMISSION = col * (0.06 + 0.10 * day) + vec3(1.0, 0.96, 0.85) * glint * 0.14 * day * up;
	vec2 e = vec2(0.35, 0.0);
	float nx = vn((wp.xz + e.xy) * 0.9 + TIME * 0.35) - vn((wp.xz - e.xy) * 0.9 + TIME * 0.35);
	float nz = vn((wp.xz + e.yx) * 0.9 + TIME * 0.35) - vn((wp.xz - e.yx) * 0.9 + TIME * 0.35);
	vec3 nw = normalize(vec3(-nx * 0.30, 1.0, -nz * 0.30));
	NORMAL = normalize((VIEW_MATRIX * vec4(FRONT_FACING ? nw : -nw, 0.0)).xyz);
	ROUGHNESS = 0.14;
	SPECULAR = 0.45;
	METALLIC = 0.0;
}
