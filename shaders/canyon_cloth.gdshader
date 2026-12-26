// Cloth in the wind: flags, sails, streamers, kite tails. Vertex colour is the dye; UV.x is how far from the edge that is
// tied (0 held, 1 loose), UV.y runs across. blow = 0 hangs it straight down.
shader_type spatial;
render_mode cull_disabled;

uniform float blow = 1.0;
uniform float reach = 0.22;
uniform float rate = 5.0;
uniform float weave = 1.0;

varying vec3 wp;
varying float fold;

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float loose = UV.x * UV.x;
	float ph = dot(w, vec3(0.9, 1.3, 1.1));
	float a = sin(TIME * rate + ph - UV.x * 5.0) + 0.5 * sin(TIME * rate * 1.9 + ph * 1.7 - UV.x * 8.0);
	VERTEX += NORMAL * a * reach * loose * blow;
	VERTEX.y += cos(TIME * rate * 0.8 + ph) * reach * 0.35 * loose * blow;
	fold = a * loose * blow;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 c = pow(COLOR.rgb, vec3(2.2));
	float threads = 0.94 + 0.06 * sin(wp.y * 90.0) * sin((wp.x + wp.z) * 90.0);
	c *= mix(1.0, threads, weave) * (1.0 + fold * 0.10);
	c *= 0.90 + 0.10 * smoothstep(0.0, 0.08, UV.y) * smoothstep(1.0, 0.92, UV.y);
	ALBEDO = c;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	// thin enough for the sun to come through
	float lit = mix(smoothstep(-0.15, 0.25, ndl), 0.72, 0.45);
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * lit * ATTENUATION;
}
