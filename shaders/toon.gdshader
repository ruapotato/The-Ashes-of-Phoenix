// Cel-shaded material used by nearly everything in the game.
shader_type spatial;
//RENDER_MODE

uniform vec3 albedo : source_color = vec3(1.0);
uniform vec3 albedo2 : source_color = vec3(1.0);
uniform float gradient = 0.0;      // blend albedo -> albedo2 along UV.y
uniform float grad_pow = 1.0;
uniform vec3 emission : source_color = vec3(0.0);
uniform float emission_grad = 0.0; // 1 = emission only toward UV.y = 1
uniform float rim = 0.25;
uniform vec3 rim_color : source_color = vec3(1.0, 0.85, 0.7);
uniform float shade_soft = 0.06;
uniform float spec = 0.0;
uniform float under_shade = 0.28;  // darkens surfaces that face the ground, so forms read in any light


// Soft hip skinning (used by Nix's pelvis): the lower part of the mesh follows each thigh.
uniform float hip_skin = 0.0;
uniform vec2 hip_angle = vec2(0.0);          // thigh pitch: x = +X leg, y = -X leg
uniform vec2 hip_joint = vec2(-0.035, 0.0);  // joint (y, z) in mesh space

vec3 hip_rot(vec3 v, float a, bool is_dir) {
	float c = cos(a);
	float s = sin(a);
	vec2 d = v.yz - (is_dir ? vec2(0.0) : hip_joint);
	v.yz = vec2(d.x * c - d.y * s, d.x * s + d.y * c) + (is_dir ? vec2(0.0) : hip_joint);
	return v;
}

// Linear-blend skinning: w.x = weight of the +X thigh, w.y = weight of the -X thigh (stored in UV2,
// smoothed along the surface at build time so the two legs never drag on each other).
vec3 hip_bend(vec3 v, vec2 w, bool is_dir) {
	w *= hip_skin;
	return v * (1.0 - w.x - w.y) + hip_rot(v, hip_angle.x, is_dir) * w.x + hip_rot(v, hip_angle.y, is_dir) * w.y;
}


// Spring-bone jiggle: vertices near jiggle_center (and its mirror across x) are pushed by an offset
// that the model's Spring3 simulation supplies each frame.
uniform float jiggle_radius = 0.0;
uniform vec3 jiggle_center = vec3(0.0);
uniform vec3 jiggle_a = vec3(0.0);  // offset for the +X side
uniform vec3 jiggle_b = vec3(0.0);  // offset for the -X side

vec3 jiggle(vec3 v) {
	float wa = 1.0 - smoothstep(0.0, jiggle_radius, distance(v, jiggle_center));
	float wb = 1.0 - smoothstep(0.0, jiggle_radius, distance(v, jiggle_center * vec3(-1.0, 1.0, 1.0)));
	return v + jiggle_a * wa + jiggle_b * wb;
}

// Masonry: tile_size > 0 draws mortar lines and per-stone tint from world position (floors and walls).
uniform float tile_size = 0.0;

varying vec3 world_n;
varying vec3 world_p;

void vertex() {
	if (jiggle_radius > 0.0) {
		VERTEX = jiggle(VERTEX);
	}
	if (hip_skin > 0.0) {
		VERTEX = hip_bend(VERTEX, UV2, false);
		NORMAL = normalize(hip_bend(NORMAL, UV2, true));
	}
	world_n = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
	world_p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float g = pow(clamp(UV.y, 0.0, 1.0), grad_pow);
	float under = smoothstep(0.15, -0.75, normalize(world_n).y);
	ALBEDO = mix(albedo, albedo2, g * gradient) * COLOR.rgb * (1.0 - under * under_shade);
	if (tile_size > 0.0) {
		vec3 n = abs(normalize(world_n));
		vec2 uv = n.y > 0.5 ? world_p.xz : (n.x > 0.5 ? world_p.zy : world_p.xy);
		uv /= tile_size;
		if (n.y <= 0.5) {
			uv.y *= 2.0;                              // wall courses are half height...
			uv.x += floor(uv.y) * 0.5;                // ...and staggered like brickwork
		}
		vec2 cell = floor(uv);
		vec2 g = abs(fract(uv) - 0.5);
		float mortar = smoothstep(0.455, 0.49, max(g.x, g.y * (n.y > 0.5 ? 1.0 : 1.0)));
		float tint = fract(sin(dot(cell, vec2(12.9898, 78.233))) * 43758.5453);
		ALBEDO *= mix(0.86 + 0.22 * tint, 0.45, mortar);
	}
	EMISSION = emission * mix(1.0, g * g, emission_grad);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float lit = smoothstep(-shade_soft, shade_soft, ndl) * ATTENUATION;
	vec3 l = LIGHT_COLOR / PI;
	DIFFUSE_LIGHT += l * lit;
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	DIFFUSE_LIGHT += l * rim_color * fres * rim * (0.35 + 0.65 * lit);
	vec3 h = normalize(VIEW + LIGHT);
	float s = smoothstep(0.93, 0.96, dot(NORMAL, h)) * spec * lit;
	SPECULAR_LIGHT += l * s;
}
