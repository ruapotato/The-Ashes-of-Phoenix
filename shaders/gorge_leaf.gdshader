// Everything green in the gorge: ferns, reeds, creepers, ivy. UV.y runs from where it is held (0) to its loose end (1);
// it nods in the draught off the river, lets the light through, and thins away right in front of the camera.
shader_type spatial;
render_mode cull_disabled, diffuse_toon, specular_disabled;

uniform vec3 root_color : source_color = vec3(0.04, 0.12, 0.05);
uniform vec3 tip_color : source_color = vec3(0.30, 0.48, 0.14);
uniform float sway = 0.05;
uniform float rate = 1.2;
uniform vec3 shine : source_color = vec3(0.0);

varying float tone;

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	tone = fract(sin(dot(w.xz, vec2(12.99, 78.23))) * 43758.5);
	float loose = UV.y * UV.y;
	float ph = w.x * 0.5 + w.z * 0.4 + tone * 3.0;
	VERTEX.x += (sin(TIME * rate + ph) + 0.4 * sin(TIME * rate * 2.7 + ph * 1.7)) * sway * loose;
	VERTEX.z += cos(TIME * rate * 0.8 + ph) * sway * loose;
	VERTEX.y += sin(TIME * rate * 0.9 + ph * 1.3) * sway * 0.5 * loose;
}

void fragment() {
	float near = -VERTEX.z;
	float grid = fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715))));
	if (smoothstep(0.7, 2.6, near) < grid + 0.02) {
		discard;
	}
	ALBEDO = mix(root_color, tip_color * mix(0.72, 1.22, tone), UV.y) * COLOR.rgb;
	EMISSION = shine * UV.y;
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz + NORMAL * 0.5);
	BACKLIGHT = tip_color * 0.35;
	ROUGHNESS = 1.0;
}
