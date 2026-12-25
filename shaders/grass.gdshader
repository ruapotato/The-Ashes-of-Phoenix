// Meadow grass, adapted from the drone-adventure grass shader.
// Mesh layout comes from MeshKit.grass_clump().
shader_type spatial;
render_mode cull_disabled, world_vertex_coords;

uniform vec4 ground_color : source_color = vec4(0.36, 0.55, 0.19, 1.0);
uniform vec4 root_color : source_color = vec4(0.14, 0.33, 0.09, 1.0);
uniform vec4 tip_color : source_color = vec4(0.55, 0.78, 0.24, 1.0);
uniform vec4 dry_color : source_color = vec4(0.90, 0.72, 0.32, 1.0);
uniform float dry_amount : hint_range(0.0, 1.0) = 0.5;
uniform float dry_patch_cover : hint_range(0.0, 1.0) = 0.35;
uniform float hue_variation : hint_range(0.0, 0.3) = 0.08;
uniform float root_blend_height : hint_range(0.0, 1.0) = 0.3;
uniform float translucency : hint_range(0.0, 2.0) = 0.6;
uniform float normal_up_bend : hint_range(0.0, 1.0) = 0.7;

uniform vec2 wind_direction = vec2(1.0, 0.35);
uniform float wind_strength = 0.22;
uniform float wind_speed = 1.3;
uniform float gust_scale = 0.045;

// Set every frame from meadow.gd so the grass parts around Amber.
uniform vec3 player_position = vec3(0.0, -100000.0, 0.0);
uniform float push_radius = 0.8;
uniform float push_strength = 0.9;

uniform float fade_start = 38.0;
uniform float fade_end = 62.0;

varying float v_height;
varying vec3 v_tint;
varying float v_gust;
varying float v_patch;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash12(i), hash12(i + vec2(1, 0)), u.x),
			mix(hash12(i + vec2(0, 1)), hash12(i + vec2(1, 1)), u.x), u.y);
}

float dry_patch(vec2 xz, float cover) {
	float n = vnoise(xz * 0.06) * 0.7 + vnoise(xz * 0.23) * 0.3;
	float th = mix(0.95, 0.3, cover);
	return smoothstep(th - 0.22, th + 0.22, n);
}

vec3 hue_shift(vec3 c, float a) {
	const vec3 k = vec3(0.57735);
	float ca = cos(a);
	return c * ca + cross(k, c) * sin(a) + k * dot(k, c) * (1.0 - ca);
}

void vertex() {
	vec3 origin = MODEL_MATRIX[3].xyz;
	float inst_rand = hash12(origin.xz * 7.13);
	float dist = distance(origin, CAMERA_POSITION_WORLD);
	float cut = mix(fade_start, fade_end, inst_rand);
	float keep = 1.0 - smoothstep(cut - 5.0, cut, dist);
	v_height = 0.0;
	v_tint = vec3(0.0);
	v_gust = 0.0;
	v_patch = 0.0;
	if (keep <= 0.0) {
		VERTEX = origin - vec3(0.0, 1.0, 0.0);
	} else {
		float inst_scale = length(MODEL_MATRIX[1].xyz);
		float h_world = UV2.y * inst_scale;
		float h01 = UV.y;
		vec2 wdir = normalize(wind_direction);
		float along = dot(origin.xz, wdir);
		float t = TIME * wind_speed;
		float gust = vnoise(origin.xz * gust_scale - wdir * t * 0.6);
		float wave = sin(along * 0.9 - t * 2.1 + inst_rand * 1.5) * 0.35
				+ sin(along * 2.3 - t * 3.7 + UV2.x * 6.28) * 0.15;
		float sway = (gust * 0.9 + 0.15) * (1.0 + wave);
		v_gust = gust;
		float bend = h01 * h01;
		float blade_h = h_world / max(h01, 0.05);
		vec3 offset = vec3(wdir.x, 0.0, wdir.y) * sway * wind_strength * blade_h * bend;
		offset.xz += vec2(-wdir.y, wdir.x) * sin(t * 5.0 + UV2.x * 40.0 + along) * 0.02 * bend * inst_scale;
		// Amber pushes blades aside as she walks through.
		vec2 to_v = VERTEX.xz - player_position.xz;
		float pd = length(to_v);
		float low = 1.0 - smoothstep(0.6, 1.4, abs(player_position.y - origin.y));
		float push = (1.0 - smoothstep(push_radius * 0.3, push_radius, pd)) * low * push_strength;
		offset.xz += (to_v / max(pd, 1e-3)) * push * blade_h * bend * 1.2;
		float off_len = length(offset.xz);
		float max_off = h_world * 0.92;
		if (off_len > max_off) {
			offset.xz *= max_off / off_len;
			off_len = max_off;
		}
		offset.y -= h_world - sqrt(max(h_world * h_world - off_len * off_len, 0.0));
		VERTEX += offset;
		VERTEX.y -= (1.0 - keep) * (h_world + 0.06 * inst_scale);
		v_height = h01;
		float patch = dry_patch(origin.xz, dry_patch_cover);
		v_patch = patch * dry_amount;
		vec3 tip = mix(tip_color.rgb, dry_color.rgb, v_patch + UV2.x * 0.12);
		tip = hue_shift(tip, (inst_rand - 0.5) * hue_variation * 2.0 + (UV2.x - 0.5) * hue_variation);
		tip *= 0.85 + 0.3 * UV2.x;
		v_tint = tip;
	}
}

void fragment() {
	float h = v_height;
	vec3 col = mix(root_color.rgb, v_tint, smoothstep(0.0, 0.85, h));
	vec3 ground = mix(ground_color.rgb, dry_color.rgb * 0.6, v_patch);
	col = mix(ground, col, smoothstep(0.0, root_blend_height, h));
	col *= 1.0 + v_gust * 0.15 * h;
	ALBEDO = col;
	vec3 up_view = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	NORMAL = normalize(mix(NORMAL, up_view, normal_up_bend));
	ROUGHNESS = 0.7;
	SPECULAR = 0.1;
	AO = mix(0.45, 1.0, smoothstep(0.0, 0.7, h));
	AO_LIGHT_AFFECT = 0.6;
	BACKLIGHT = col * translucency * (0.3 + 0.7 * h);
}
