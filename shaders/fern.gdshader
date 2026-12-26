// Ferns: a slow nod in the wind, light through the fronds, and they thin away in front of the camera.
shader_type spatial;
render_mode cull_disabled, diffuse_toon, specular_disabled;

uniform vec3 root_color : source_color = vec3(0.07, 0.17, 0.07);
uniform vec3 tip_color : source_color = vec3(0.33, 0.52, 0.19);

varying float tone;

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	tone = fract(sin(dot(w.xz, vec2(12.99, 78.23))) * 43758.5);
	float bend = length(VERTEX.xz);
	VERTEX.y += sin(TIME * 1.1 + w.x * 0.4 + w.z * 0.3 + bend * 2.0) * 0.045 * bend;
}

void fragment() {
	float near = -VERTEX.z;
	float grid = fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715))));
	if (smoothstep(1.2, 4.2, near) < grid + 0.02) {
		discard;
	}
	ALBEDO = mix(root_color, tip_color * mix(0.72, 1.2, tone), UV.y);
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz + NORMAL * 0.35);
	BACKLIGHT = vec3(0.10, 0.18, 0.05);
	ROUGHNESS = 1.0;
}
