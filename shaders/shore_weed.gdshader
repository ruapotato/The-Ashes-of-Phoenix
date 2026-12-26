// Reeds, kelp and sea grass: UV.y runs up the blade. `slow` sways it like something under water.
shader_type spatial;
render_mode cull_disabled, world_vertex_coords;

uniform vec3 root_color : source_color = vec3(0.10, 0.24, 0.12);
uniform vec3 tip_color : source_color = vec3(0.55, 0.66, 0.28);
uniform float bend = 0.25;
uniform float slow = 0.0;
uniform float tide = 0.0;
uniform float day = 1.0;

varying float up;
varying float tone;
varying float wy;

void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	float h = VERTEX.y - o.y;
	float w = UV.y * UV.y;
	float t = TIME * mix(1.5, 0.7, slow);
	float ph = o.x * 0.35 + o.z * 0.27;
	float s = sin(t + ph + h * mix(0.2, 0.9, slow)) + 0.45 * sin(t * 2.3 + ph * 2.1 + UV2.x * 6.28);
	VERTEX.x += s * bend * w * max(h, 0.2) * 0.5;
	VERTEX.z += cos(t * 0.8 + ph * 1.3 + h * 0.6 * slow) * bend * w * max(h, 0.2) * 0.35;
	up = UV.y;
	tone = fract(sin(dot(o.xz, vec2(12.9898, 78.233))) * 43758.5453);
	wy = VERTEX.y;
}

void fragment() {
	vec3 c = mix(root_color, tip_color * (0.8 + 0.4 * tone), smoothstep(0.0, 0.9, up));
	float under = max(tide - wy, 0.0);
	c = mix(c, vec3(0.05, 0.25, 0.33) * (0.3 + 0.7 * day), 1.0 - exp(-under * 0.11));
	ALBEDO = c;
	NORMAL = normalize(mix(NORMAL, normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz), 0.6));
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	BACKLIGHT = c * 0.5;
}
