// The country past the edge of Sunreach Field, and Mount Pyre: nothing here is ever nearer than a few hundred metres, so
// the patterns are large. Turf and woods where the land lies easy (vertex colour), ribs and gullies running down the
// steep faces, tilted and broken beds only hinted at, bare stone up high and ragged snow on what is highest.
shader_type spatial;
render_mode fog_disabled;        // it has its own haze, thinner than the fog: at a mile the fog would leave only an outline

uniform vec3 pale : source_color = vec3(0.66, 0.62, 0.58);
uniform vec3 warm : source_color = vec3(0.50, 0.42, 0.38);
uniform vec3 cool : source_color = vec3(0.36, 0.36, 0.43);
uniform vec3 wood_color : source_color = vec3(0.16, 0.30, 0.13);
uniform vec3 snow : source_color = vec3(0.93, 0.95, 1.0);
uniform float snow_from = 205.0;
uniform float woods = 1.0;           // 0: nothing grows (the volcano, the burnt north)
uniform float turf = 1.0;            // how much of the vertex colour shows on easy ground
uniform float tree_line = 120.0;
uniform vec3 haze_color : source_color = vec3(1.0, 0.78, 0.6);
uniform float haze_density = 0.0007;
uniform float haze_thin = 0.30;      // past the first few hundred metres the air is this much clearer than the fog says
uniform float lava = 0.0;            // 1: Mount Pyre, with fire running down it
uniform float scale = 1.0;           // a mesh drawn larger than life has its patterns made larger with it

varying vec3 wp;
varying vec3 wn;
varying vec3 lp;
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
	lp = VERTEX;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}

void fragment() {
	vec3 n = normalize(wn);
	vec3 p = wp / scale;
	float big = n3(p * 0.011);
	float mid = n3(p * 0.045 + 7.0);
	float fine = n3(p * 0.19 + 3.0);
	paint = mid * 0.55 + fine * 0.45;

	// the stone: one colour in the main, warmer and cooler by the furlong
	vec3 rock = mix(mix(warm, pale, smoothstep(0.30, 0.70, big)), cool, 0.6 * smoothstep(0.42, 0.70, n3(p * 0.007 + 17.0)));
	// beds on a slant, broken every hundred paces, and only showing here and there
	float along = p.x * 0.62 + p.z * 0.78 + (n3(p * 0.006 + 3.0) - 0.5) * 240.0;
	float slab = floor(along / 110.0);
	float slip = (fract(sin(slab * 78.233) * 43758.5453) - 0.5) * 60.0;
	float y = p.y + p.x * 0.10 - p.z * 0.07 + slip + (big - 0.5) * 50.0 + (mid - 0.5) * 9.0;
	float b = y / 19.0 + 0.4 * sin(y * 0.11);
	float bed = floor(b);
	float in_bed = fract(b);
	float shows = smoothstep(0.45, 0.70, n3(vec3(p.x * 0.012, bed * 1.9, p.z * 0.012)));
	rock *= mix(1.0, mix(0.80, 1.10, fract(sin(bed * 12.9898) * 43758.5453)), 0.7 * shows);
	rock *= mix(1.0, mix(0.72, 1.0, smoothstep(0.0, 0.16, in_bed)), shows);
	// ribs and gullies running down the face: this is what makes it a mountain from a mile off
	float rib = n3(vec3(p.x * 0.050, p.y * 0.006, p.z * 0.050) + slab * 5.0);
	float gully = n3(vec3(p.x * 0.14, p.y * 0.012, p.z * 0.14) + 40.0);
	rock *= mix(0.62, 1.10, smoothstep(0.42, 0.54, rib));
	rock *= 1.0 - 0.40 * smoothstep(0.05, 0.01, abs(gully - 0.5));
	rock *= mix(0.90, 1.08, fine);

	float lie = n.y + (mid - 0.5) * 0.22 + (fine - 0.5) * 0.10;
	// easy ground: the colour the land was given, with woods in drifts below the tree line, thickest in the folds
	vec3 grass = COLOR.rgb * mix(0.84, 1.10, smoothstep(0.35, 0.65, paint));
	float drift = smoothstep(0.40, 0.58, n3(p * 0.016 + 60.0) * 0.7 + (1.0 - rib) * 0.3);
	float crowns = smoothstep(0.30, 0.55, n3(p * 0.42 + 11.0));
	float trees = woods * drift * smoothstep(tree_line + 25.0, tree_line - 25.0, p.y + (mid - 0.5) * 50.0) * smoothstep(0.62, 0.80, lie);
	grass = mix(grass, wood_color * mix(0.62, 1.25, crowns), trees * 0.9);
	grass *= mix(1.0, mix(0.74, 1.08, smoothstep(0.42, 0.54, rib)) * (1.0 - 0.35 * smoothstep(0.05, 0.01, abs(gully - 0.5))), smoothstep(0.97, 0.86, n.y));          // folds in the easy ground too
	// scree under the faces
	vec3 scree = mix(rock, pale, 0.35) * mix(0.82, 1.08, fine);
	vec3 c = mix(rock, scree, smoothstep(0.66, 0.76, lie));
	c = mix(c, grass, turf * smoothstep(0.80, 0.90, lie) * (1.0 - 0.7 * smoothstep(tree_line + 30.0, tree_line + 90.0, p.y)));
	// snow lies on what is not too steep, and comes lower in the gullies
	float white = smoothstep(snow_from - 14.0, snow_from + 14.0, p.y + (big - 0.5) * 50.0 + (0.5 - gully) * 30.0 + (fine - 0.5) * 10.0) * smoothstep(0.30, 0.50, lie);
	c = mix(c, snow * mix(0.90, 1.0, paint), white);
	vec3 fire = vec3(0.0);
	if (lava > 0.0) {
		// rivers of it from the notches in the rim: they wander, thin out, crust over and break
		float a = atan(lp.x, lp.z);
		float down = clamp((205.0 - lp.y) / 205.0, 0.0, 1.0);
		float r = length(lp.xz);
		for (int k = 0; k < 4; k++) {
			float fk = float(k);
			float home = (k == 0) ? 0.12 : (k == 1) ? -0.62 : (k == 2) ? 0.95 : -1.75;
			float reach = (k == 0) ? 0.70 : (k == 1) ? 0.50 : (k == 2) ? 0.62 : 0.72;
			float bend = home + (n3(vec3(lp.y * 0.035, fk * 9.0, 1.0)) - 0.5) * 0.50 * down * (1.0 - 0.5 * down) + (n3(vec3(lp.y * 0.13, fk * 9.0, 5.0)) - 0.5) * 7.0 / max(r, 30.0);
			float off = abs(a - bend) * r;
			float wide = mix(3.4, 1.0, down / reach) * (0.55 + 0.9 * n3(vec3(lp.y * 0.09, fk * 5.0, 9.0))) * smoothstep(reach, reach - 0.16, down);
			float crust = smoothstep(0.34, 0.62, n3(vec3(a * 26.0, lp.y * 0.16, fk)) + 0.30 * (1.0 - down));
			float hot = smoothstep(wide, wide * 0.45, off) * step(0.05, wide);
			c *= 1.0 - 0.55 * smoothstep(wide * 3.6 + 1.0, wide, off) * step(0.05, wide);       // burnt black beside it
			fire = max(fire, mix(vec3(0.75, 0.10, 0.02), vec3(1.0, 0.30, 0.03), crust) * hot * mix(0.35, 1.0, crust));
			fire += vec3(0.30, 0.06, 0.01) * exp(-off / (wide * 2.2 + 0.5)) * step(0.05, wide) * 0.5;
		}
		c = mix(c, vec3(0.20, 0.13, 0.13), 0.6 * smoothstep(150.0, 200.0, lp.y));       // soot round the crown
	}
	float far = length(VERTEX);
	float air = 1.0 - exp(-(min(far, 420.0) + max(far - 420.0, 0.0) * haze_thin) * haze_density);
	ALBEDO = c * (1.0 - air);
	EMISSION = haze_color * air * (1.0 - clamp(max(fire.r, fire.g), 0.0, 1.0) * 0.7) + fire * 1.15;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	float ndl = dot(NORMAL, LIGHT) + (paint - 0.5) * 0.30;
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * smoothstep(-0.30, 0.34, ndl) * ATTENUATION;
}
