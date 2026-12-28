// Leaves (scripts/gen/foliage.gd): real little blades standing on a dark mass, each with its own ink edge.
// UV.x: 0 in the middle of a blade, 1 at its rim. UV.y: 0 where it is held, 1 at its tip. COLOR: its shade; alpha 0 = the dark
// inside of the crown. There is no outline pass: the inked blades are the outline.
shader_type spatial;
render_mode cull_disabled, world_vertex_coords;

uniform vec3 albedo : source_color = vec3(0.30, 0.55, 0.20);
uniform float dark = 0.52;        // how light the inside of the crown is beside the leaves
uniform float flutter = 0.045;
uniform vec3 emission : source_color = vec3(0.0);
uniform float ink = 0.75;
uniform float near_fade = 0.0;    // over 0: blades closer to the camera than this thin away (crowns she climbs about in)

varying float is_leaf;

void vertex() {
	is_leaf = COLOR.a;
	float ph = dot(VERTEX, vec3(1.7, 2.3, 1.3));
	float gust = 0.55 + 0.45 * sin(TIME * 0.5 + VERTEX.x * 0.08 + VERTEX.z * 0.06);
	float loose = UV.y * COLOR.a * flutter * gust;
	VERTEX += vec3(sin(TIME * 2.3 + ph), 0.8 * sin(TIME * 3.1 + ph * 1.6), cos(TIME * 1.9 + ph)) * loose;
}

void fragment() {
	if (near_fade > 0.0) {
		float grid = fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715))));
		if (smoothstep(near_fade * 0.35, near_fade, -VERTEX.z) < grid + 0.02) {
			discard;
		}
	}
	float e = abs(UV.x);
	float far = smoothstep(0.18, 0.75, fwidth(e));            // too small on the screen to draw a line round
	float line = smoothstep(0.80, 0.92, e) * (1.0 - far) * ink * step(0.5, is_leaf);
	vec3 c = albedo * COLOR.rgb * 1.42 * mix(0.84, 1.08, UV.y);
	c *= mix(1.0, 0.92, far);
	vec3 inside = albedo * COLOR.rgb * dark * vec3(0.92, 0.95, 1.1);      // what shows between the leaves
	c = mix(inside, c, step(0.5, is_leaf));
	ALBEDO = mix(c, c * vec3(0.20, 0.22, 0.26), line);
	EMISSION = emission * COLOR.rgb;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;                                      // a blade is lit the way the crown is there, whichever side shows
	}
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	float lit = smoothstep(-0.10, 0.16, dot(NORMAL, LIGHT)) * ATTENUATION;
	vec3 l = LIGHT_COLOR / PI;
	DIFFUSE_LIGHT += l * lit;
	// the sun through the leaves, when she looks toward it
	float through = pow(clamp(dot(-VIEW, LIGHT), 0.0, 1.0), 3.0) * ATTENUATION;
	DIFFUSE_LIGHT += l * through * 0.45 * is_leaf;
}
