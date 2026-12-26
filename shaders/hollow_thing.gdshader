// Things that stand in the remembered rooms: grey until the room is put right, then whatever colour they were.
shader_type spatial;
//RENDER_MODE

uniform vec3 albedo : source_color = vec3(1.0);
uniform vec3 albedo2 : source_color = vec3(1.0);
uniform vec3 emission : source_color = vec3(0.0);
uniform float spec = 0.0;
uniform float grain = 0.35;
uniform float grain_scale = 4.0;
uniform float pale = 0.5;            // how light a grey it is
uniform vec3 heart_at = vec3(0.0);
uniform float spread = -10.0;

varying vec3 wp;
varying vec3 wn;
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

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}

void fragment() {
	float life = smoothstep(0.0, 4.5, spread - distance(wp, heart_at));
	paint_n = vnoise3(wp * grain_scale) * 0.6 + vnoise3(wp * grain_scale * 2.6 + 7.0) * 0.4;
	float dab = smoothstep(0.36, 0.64, paint_n);
	float under = smoothstep(0.15, -0.75, normalize(wn).y);
	vec3 c = mix(albedo, albedo2, UV.y) * COLOR.rgb;
	float l = dot(c, vec3(0.3, 0.55, 0.15));
	float lk = fract(wp.y * 5.0 + 1.6 * vnoise3(wp * vec3(1.3, 0.5, 1.3)));
	vec3 g = mix(vec3(0.115, 0.12, 0.135), vec3(0.60, 0.60, 0.625), clamp(pale * 0.55 + l * 0.6 + 0.10 * (lk - 0.5), 0.0, 1.0));
	vec3 col = mix(g, c, life);
	col *= mix(1.0 - grain, 1.0 + grain * 0.45, dab) * (1.0 - under * 0.3);
	ALBEDO = col;
	float brim = exp(-pow((spread - distance(wp, heart_at) - 1.4) * 1.3, 2.0));
	EMISSION = emission * life + vec3(1.0, 0.55, 0.20) * brim * 0.7;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	float ndl = dot(NORMAL, LIGHT) + (paint_n - 0.5) * grain * 0.9;
	float lit = smoothstep(-0.09, 0.09, ndl) * ATTENUATION;
	vec3 l = LIGHT_COLOR / PI;
	DIFFUSE_LIGHT += l * lit;
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	DIFFUSE_LIGHT += l * fres * 0.22 * (0.35 + 0.65 * lit);
	vec3 h = normalize(VIEW + LIGHT);
	SPECULAR_LIGHT += l * smoothstep(0.93, 0.96, dot(NORMAL, h)) * spec * lit;
}
