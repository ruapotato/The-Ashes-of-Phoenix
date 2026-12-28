// Hearthvale's ground: turf where it lies easy (vertex colour, as everywhere), broken stones at the foot of the faces, beds of
// rock one over another where it is steep, bare stone up high and snow on what is highest. COLOR.a: 1 = a road or a
// river bed, which keep the colour they were given.
shader_type spatial;

uniform vec3 pale : source_color = vec3(0.74, 0.66, 0.56);
uniform vec3 warm : source_color = vec3(0.64, 0.49, 0.38);
uniform vec3 cool : source_color = vec3(0.47, 0.44, 0.46);
uniform vec3 dark : source_color = vec3(0.35, 0.30, 0.31);
uniform vec3 turf_high : source_color = vec3(0.40, 0.50, 0.24);
uniform vec3 snow : source_color = vec3(0.93, 0.95, 1.0);
uniform float snow_from = 50.0;
uniform float detail = 1.0;          // 0 on the far range: nothing there is near enough for the small patterns

varying vec3 wp;
varying vec3 wn;
varying float paint;

float h3(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}
float n3(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}

void fragment() {
	vec3 n = normalize(wn);
	float big = n3(wp * 0.13);
	float mid = n3(wp * 0.55 + 7.0);
	float fine = mix(0.5, n3(wp * 2.3 + 3.0), detail);
	paint = mid * 0.5 + fine * 0.5;
	vec3 turf = COLOR.rgb * mix(0.80, 1.10, smoothstep(0.36, 0.64, mid * 0.6 + fine * 0.4));
	float keep = COLOR.a;

	// the beds: a dip to the south-east, wandering, each bed of its own thickness and colour, with a dark line under it
	float y = wp.y + wp.x * 0.045 - wp.z * 0.03 + (big - 0.5) * 3.4 + (mid - 0.5) * 0.7;
	float b = y * 0.42 + 0.35 * sin(y * 0.9) + 0.22 * sin(y * 2.3);
	float bed = floor(b);
	float in_bed = fract(b);
	float pick = fract(sin(bed * 12.9898) * 43758.5453);
	vec3 rock = pick < 0.34 ? pale : (pick < 0.62 ? warm : (pick < 0.86 ? cool : mix(cool, dark, 0.6)));
	float seam = smoothstep(0.0, 0.10, in_bed) * smoothstep(1.0, 0.86, in_bed);
	rock *= mix(0.58, 1.0, mix(1.0, seam, 0.85)) * mix(0.86, 1.08, in_bed);
	// cracks running down through them, and lichen
	float crack = n3(vec3(wp.x * 0.9, wp.y * 0.10 + bed * 3.7, wp.z * 0.9));
	rock *= mix(1.0, mix(0.62, 1.0, smoothstep(0.30, 0.42, crack)), detail * 0.85 + 0.15);
	rock *= mix(0.86, 1.10, smoothstep(0.35, 0.65, paint));
	rock = mix(rock, vec3(0.56, 0.56, 0.38), 0.30 * smoothstep(0.62, 0.78, big) * smoothstep(0.2, 0.6, n.y));

	// broken stone where the face gives way to the slope under it
	float cell = n3(wp * vec3(1.9, 1.2, 1.9) + 21.0);
	vec3 scree = mix(warm, pale, 0.45) * mix(0.62, 1.12, smoothstep(0.34, 0.60, cell * 0.6 + fine * 0.4));

	float lie = n.y + (mid - 0.5) * mix(0.16, 0.42, smoothstep(2.5, 7.0, wp.y)) + (fine - 0.5) * 0.06;
	float high = smoothstep(16.0, 34.0, wp.y + (big - 0.5) * 16.0);
	vec3 grass = mix(turf, turf_high * mix(0.72, 1.08, paint), smoothstep(4.0, 14.0, wp.y));
	grass = mix(grass, mix(pale, cool, 0.5) * mix(0.8, 1.05, paint), high * 0.75);          // thin up there: stone shows through
	vec3 c = mix(rock, scree, smoothstep(0.60, 0.70, lie));
	c = mix(c, grass, smoothstep(0.76, 0.84, lie));
	c = mix(c, turf, keep);
	float white = smoothstep(snow_from - 5.0, snow_from + 5.0, wp.y + (big - 0.5) * 14.0 + (mid - 0.5) * 5.0) * smoothstep(0.42, 0.58, lie);
	c = mix(c, snow * mix(0.90, 1.0, paint), white);
	ALBEDO = c;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	float ndl = dot(NORMAL, LIGHT) + (paint - 0.5) * 0.22;
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * smoothstep(-0.30, 0.34, ndl) * ATTENUATION;
}
