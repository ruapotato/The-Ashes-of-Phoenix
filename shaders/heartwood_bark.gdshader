// The inside of a living tree: bark and split wood on curved walls. UV is in metres (along the wall, up it).
shader_type spatial;

uniform vec3 dark : source_color = vec3(0.16, 0.09, 0.06);
uniform vec3 light_ : source_color = vec3(0.48, 0.30, 0.18);
uniform vec3 seep : source_color = vec3(1.0, 0.55, 0.12);   // what shows through the deepest cracks
uniform float seep_amount = 0.0;
uniform vec3 moss : source_color = vec3(0.22, 0.34, 0.16);
uniform float moss_amount = 0.0;
uniform float bump = 0.55;
uniform vec3 emission_all : source_color = vec3(0.0);

varying vec2 uvm;
varying float shade_n;

float h2(vec2 p) {
	p = fract(p * vec2(0.3183, 0.3679) + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * 23.0 * (p.x + p.y));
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

// height of the bark: long upright plates parted by wandering cracks, with knots here and there
vec3 bark(vec2 p) {
	vec2 cell = floor(p / vec2(3.3, 2.7));
	vec2 kc = (cell + 0.25 + 0.5 * vec2(h2(cell), h2(cell + 7.7))) * vec2(3.3, 2.7);
	float has = step(0.62, h2(cell + 3.1));
	vec2 kd = (p - kc) * vec2(1.0, 0.72);
	float kr = length(kd);
	float knot = has * smoothstep(0.62, 0.0, kr);
	vec2 q = p;
	// the grain parts round a knot: it has closed again before the edge of the knot's own square of wall, and
	// straight above and below the knot the two halves meet (it was a step there, and showed as a seam)
	q.x += has * clamp(kd.x / 0.22, -1.0, 1.0) * 0.45 * exp(-kr * kr * 3.0) * smoothstep(0.48, 0.30, kr);
	q.x += (n2(p * vec2(0.5, 0.35)) - 0.5) * 1.3;
	float plate = abs(f2(q * vec2(1.55, 0.26)) - 0.5) * 2.0;
	float crack = 1.0 - smoothstep(0.0, 0.16, plate);
	float fibre = f2(q * vec2(9.0, 0.7));
	float ring = sin(kr * 34.0 + n2(p * 3.0) * 3.0) * 0.5 + 0.5;
	float hgt = mix((1.0 - crack) * 0.75 + fibre * 0.35, 0.55 + ring * 0.35 - smoothstep(0.16, 0.0, kr) * 0.7, smoothstep(0.1, 0.5, knot));
	return vec3(hgt, crack * (1.0 - smoothstep(0.1, 0.5, knot)), fibre);
}

void vertex() {
	uvm = UV;
}

void fragment() {
	vec3 b = bark(uvm);
	float broad = f2(uvm * 0.35 + 2.0);
	vec3 col = mix(dark, light_, clamp(b.x * 0.85 + (broad - 0.5) * 0.7, 0.0, 1.0));
	col *= 0.86 + 0.28 * smoothstep(0.4, 0.62, b.z);
	col = mix(col, dark * 0.35, b.y * 0.85);
	if (moss_amount > 0.0) {
		float m = smoothstep(2.6, 0.0, uvm.y + (f2(uvm * 0.8) - 0.5) * 4.0) * smoothstep(0.42, 0.60, f2(uvm * 0.7 + 11.0));
		col = mix(col, moss * (0.6 + 0.8 * b.z), m * moss_amount);
	}
	ALBEDO = col * COLOR.rgb;
	// lean the light over the relief
	float h = b.x * 0.16;
	vec3 dpx = dFdx(VERTEX);
	vec3 dpy = dFdy(VERTEX);
	vec3 r1 = cross(dpy, NORMAL);
	vec3 r2 = cross(NORMAL, dpx);
	float det = dot(dpx, r1);
	vec3 g = sign(det) * (dFdx(h) * r1 + dFdy(h) * r2);
	float far = smoothstep(26.0, 8.0, -VERTEX.z);
	NORMAL = normalize(abs(det) * NORMAL - g * bump * far);
	shade_n = b.z;
	float vein = smoothstep(0.80, 1.0, b.y) * smoothstep(0.50, 0.70, f2(uvm * vec2(0.45, 0.22) + 21.0));
	EMISSION = emission_all + seep * vein * seep_amount * (0.75 + 0.25 * sin(TIME * 1.1 + uvm.y * 1.7 + uvm.x));
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	float ndl = dot(NORMAL, LIGHT) + (shade_n - 0.5) * 0.35;
	float lit = mix(smoothstep(-0.10, 0.16, ndl), clamp(ndl, 0.0, 1.0), 0.35) * ATTENUATION;
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * lit;
}
