// Cel-shaded material used by nearly everything in the game.
shader_type spatial;
//RENDER_MODE
//KIND  (Mats.toon puts "#define KIND n" here: what the thing is made of, see surface.gdshaderinc. 0 or nothing: plain paint)
#ifndef KIND
#define KIND 0
#endif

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


// Soft hip skinning (used by Ember's pelvis): the lower part of the mesh follows each thigh.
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

// Painted surface texture for static scenery: world-space noise breaks colour into soft dabs and
// roughens the edge of the shadow. Leave at 0 for anything that moves (the pattern is world-anchored).
uniform float grain = 0.0;
uniform float grain_scale = 2.0;
// Moss / grime creeping up from the ground on masonry.
uniform vec3 moss : source_color = vec3(0.24, 0.36, 0.16);
uniform float moss_amount = 0.0;

varying float paint_n;

float hash3(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float vnoise3(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash3(i), hash3(i + vec3(1, 0, 0)), f.x), mix(hash3(i + vec3(0, 1, 0)), hash3(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash3(i + vec3(0, 0, 1)), hash3(i + vec3(1, 0, 1)), f.x), mix(hash3(i + vec3(0, 1, 1)), hash3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

float fbm3(vec3 p) {
	return vnoise3(p) * 0.55 + vnoise3(p * 2.3 + 7.1) * 0.30 + vnoise3(p * 5.1 + 3.7) * 0.15;
}

// Masonry: tile_size > 0 draws mortar lines and per-stone tint from world position (floors and walls).
uniform float tile_size = 0.0;

varying vec3 world_n;
varying vec3 world_p;

#if KIND > 0
#include "res://shaders/surface.gdshaderinc"
#endif


// Living fire: locks ripple and lick upward toward their tips, with bright bands running along them.
// fire_phase is set per mesh so no two locks move together.
uniform float fire = 0.0;
uniform float fire_speed = 2.2;   // how quickly the flames change shape
uniform float fire_clock = -1.0;   // 0 or more: the flames keep this time instead of the engine's
instance uniform float fire_phase = 0.0;

vec3 fire_wave(vec3 v, vec2 uv) {
	float w = uv.y * uv.y * fire;
	float t = fire_clock >= 0.0 ? fire_clock : TIME * fire_speed;
	float p = fire_phase;
	v.x += (sin(t * 7.3 + uv.y * 9.0 + p) * 0.6 + sin(t * 13.1 + uv.y * 17.0 + p * 2.3) * 0.4) * 0.040 * w;
	v.z += (cos(t * 6.1 + uv.y * 8.0 + p * 1.7) * 0.6 + sin(t * 11.7 + uv.y * 15.0 + p) * 0.4) * 0.040 * w;
	v.y += (sin(t * 9.0 + p * 3.1) * 0.5 + 0.5) * 0.045 * w;
	return v;
}

void vertex() {
	if (fire > 0.0) {
		VERTEX = fire_wave(VERTEX, UV);
	}
	if (jiggle_radius > 0.0) {
		VERTEX = jiggle(VERTEX);
	}
	if (hip_skin > 0.0) {
		VERTEX = hip_bend(VERTEX, UV2, false);
		NORMAL = normalize(hip_bend(NORMAL, UV2, true));
	}
	world_n = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
	world_p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
#if KIND > 0
	// the piece's own frame (MeshKit says how it is packed), in metres however the thing has been scaled
	mat3 body = mat3(MODEL_MATRIX);
	lp = VERTEX * vec3(length(body[0]), length(body[1]), length(body[2]));
	ln = NORMAL;
	vec2 code = floor(UV2);
	face = vec4(floor(code.x / 256.0), floor(code.y / 1024.0) * 7.0, 0.0, 0.0);
	sp = vec2(0.0);
	run = vec3(0.0, 1.0, 0.0);
	if (face.x > 0.5) {
		vec3 t = normalize(TANGENT);
		vec3 s = cross(NORMAL, t);
		float along = length(body * t);
		float side = dot(s, s) > 0.01 ? length(body * normalize(s)) : along;
		vec2 size = 0.005 * exp2(mod(code, vec2(256.0, 1024.0)) / vec2(16.0, 64.0)) * vec2(along, side);
		sp = (UV2 - code - 0.001) / 0.998 * size;
		face = vec4(face.x, face.y + mod(floor(size.x * 7.0 + size.y * 53.0), 61.0), size.y, size.x);
		run = body * t / along;
	}
#endif
}

void fragment() {
	float g = pow(clamp(UV.y, 0.0, 1.0), grad_pow);
	float under = smoothstep(0.15, -0.75, normalize(world_n).y);
	ALBEDO = mix(albedo, albedo2, g * gradient) * COLOR.rgb * (1.0 - under * under_shade);
	paint_n = 0.5;
#if KIND > 0
	float groove = 0.0;
	ALBEDO = surface(ALBEDO, world_p, normalize(world_n), groove);
	if (moss_amount > 0.0) {
		ALBEDO = mossy(ALBEDO, world_p, moss, moss_amount, groove);
	}
#else
	if (grain > 0.0) {
		paint_n = fbm3(world_p * grain_scale);
		float dab = smoothstep(0.38, 0.62, paint_n);
		ALBEDO *= mix(1.0 - grain, 1.0 + grain * 0.45, dab);
	}
	if (tile_size > 0.0) {
		vec3 n = abs(normalize(world_n));
		vec2 uv = n.y > 0.5 ? world_p.xz : (n.x > 0.5 ? world_p.zy : world_p.xy);
		uv /= tile_size;
		// hand-laid stones: the joints wander instead of running dead straight
		uv += (vec2(vnoise3(world_p * 0.9), vnoise3(world_p * 0.9 + 31.7)) - 0.5) * 0.16;
		if (n.y <= 0.5) {
			uv.y *= 2.0;
			uv.x += floor(uv.y) * 0.5 + hash3(vec3(floor(uv.y), 3.0, 1.0)) * 0.35;
		}
		vec2 cell = floor(uv);
		vec2 g = abs(fract(uv) - 0.5);
		float edge = max(g.x, g.y);
		float mortar = smoothstep(0.445, 0.485, edge);
		float bevel = smoothstep(0.30, 0.445, edge);
		float tint = fract(sin(dot(cell, vec2(12.9898, 78.233))) * 43758.5453);
		float chipped = step(0.86, fract(tint * 7.31));
		ALBEDO *= (0.80 + 0.30 * tint) * (1.0 - bevel * 0.14) * (1.0 - chipped * 0.18);
		ALBEDO = mix(ALBEDO, ALBEDO * 0.38, mortar);
	}
	if (moss_amount > 0.0) {
		float m = smoothstep(1.6, 0.0, world_p.y + (fbm3(world_p * 1.7) - 0.5) * 2.2) * moss_amount;
		m *= smoothstep(0.35, 0.6, fbm3(world_p * 0.8 + 11.0));
		ALBEDO = mix(ALBEDO, moss * (0.7 + 0.6 * paint_n), m);
	}
#endif
	EMISSION = emission * mix(1.0, g * g, emission_grad);
	if (fire > 0.0) {
		float ft = fire_clock >= 0.0 ? fire_clock : TIME * fire_speed;
		float band = sin(UV.y * 15.0 - ft * 8.5 + fire_phase) * 0.5 + 0.5;
		float flick = sin(ft * 17.0 + fire_phase * 5.0) * 0.5 + 0.5;
		float heat = g * fire * (band * 0.8 + flick * 0.35);
		ALBEDO = mix(ALBEDO, vec3(1.0, 0.70, 0.18), heat * 0.40);
		EMISSION += vec3(1.0, 0.40, 0.05) * heat;
	}
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	float ndl = dot(NORMAL, LIGHT) + (paint_n - 0.5) * grain * 0.9;
	float lit = smoothstep(-shade_soft, shade_soft, ndl) * ATTENUATION;
	vec3 l = LIGHT_COLOR / PI;
	DIFFUSE_LIGHT += l * lit;
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	DIFFUSE_LIGHT += l * rim_color * fres * rim * (0.35 + 0.65 * lit);
	vec3 h = normalize(VIEW + LIGHT);
	float s = smoothstep(0.93, 0.96, dot(NORMAL, h)) * spec * lit;
	SPECULAR_LIGHT += l * s;
}
