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
	// (the mountain has broken: every few strides along, the whole stack has slipped up or down against its neighbour)
	float along = wp.x * 0.62 + wp.z * 0.78 + (n3(wp * 0.045 + 3.0) - 0.5) * 34.0;
	float slab = floor(along / 15.0);
	float at_break = abs(fract(along / 15.0) - 0.5) * 2.0;          // 1 at the break
	float slip = (fract(sin(slab * 78.233) * 43758.5453) - 0.5) * 9.0;
	float y = wp.y + wp.x * 0.045 - wp.z * 0.03 + slip + (big - 0.5) * 5.0 + (mid - 0.5) * 0.9;
	float b = y * 0.42 + 0.35 * sin(y * 0.9) + 0.22 * sin(y * 2.3);
	float bed = floor(b);
	float in_bed = fract(b);
	float pick = fract(sin(bed * 12.9898) * 43758.5453);
	// one stone in the main, and only a bed here and there of another; each thins out and is lost, and comes back further on
	vec3 body = mix(mix(warm, pale, 0.45), cool, 0.55 * smoothstep(0.40, 0.72, n3(wp * 0.055 + 17.0)));
	vec3 other = pick < 0.40 ? pale : (pick < 0.72 ? warm : mix(cool, dark, 0.4));
	float shows = smoothstep(0.50, 0.70, n3(vec3(wp.x * 0.06, bed * 1.9, wp.z * 0.06)));
	vec3 rock = mix(body, other, shows * 0.75);
	float seam = smoothstep(0.0, 0.10, in_bed) * smoothstep(1.0, 0.86, in_bed);
	rock *= mix(0.62, 1.0, mix(1.0, seam, 0.25 + 0.6 * smoothstep(0.35, 0.65, n3(vec3(wp.x * 0.11, bed * 5.3, wp.z * 0.11)))));
	rock *= mix(0.92, 1.05, in_bed);
	rock *= mix(1.0, 0.60, smoothstep(0.955, 0.995, at_break));
	// great upright joints, and dark streaks where water runs down
	float joint = n3(vec3(wp.x * 0.34, wp.y * 0.035, wp.z * 0.34) + slab * 5.0);
	rock *= mix(0.78, 1.06, smoothstep(0.36, 0.56, joint));
	rock *= 1.0 - 0.30 * smoothstep(0.60, 0.80, n3(vec3(wp.x * 0.75, wp.y * 0.028, wp.z * 0.75) + 40.0));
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
	c *= mix(0.66, 1.0, smoothstep(-20.0, -1.0, wp.y));          // down in the gorge the light gives out
	ALBEDO = c;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	float ndl = dot(NORMAL, LIGHT) + (paint - 0.5) * 0.22;
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * smoothstep(-0.30, 0.34, ndl) * ATTENUATION;
}
