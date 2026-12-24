// Stylised eye drawn procedurally on a flattened sphere (radius 1 in object space).
shader_type spatial;
render_mode unshaded;

uniform vec3 iris_a : source_color = vec3(1.0, 0.62, 0.08);
uniform vec3 iris_b : source_color = vec3(0.75, 0.16, 0.02);
uniform vec2 look = vec2(-0.06, 0.04);
uniform float side = 1.0;

varying vec2 p;

void vertex() {
	p = VERTEX.xy;
}

void fragment() {
	vec3 col = mix(vec3(0.94, 0.92, 0.91), vec3(0.62, 0.58, 0.66), smoothstep(0.0, 0.8, p.y));
	vec2 q = vec2((p.x - look.x * side) * 1.25, p.y - look.y);
	float d = length(q);
	float iris_m = smoothstep(0.80, 0.76, d);
	vec3 iris = mix(iris_a, iris_b, smoothstep(-0.6, 0.6, q.y));
	iris = mix(iris, iris_b * 0.35, smoothstep(0.62, 0.78, d));
	iris = mix(iris, vec3(0.08, 0.02, 0.02), smoothstep(0.36, 0.31, d));
	iris += vec3(1.0, 0.75, 0.25) * smoothstep(0.42, 0.0, length(q - vec2(0.0, -0.45))) * 0.5;
	col = mix(col, iris, iris_m);
	// highlights (light from upper left for both eyes)
	col = mix(col, vec3(0.98), smoothstep(0.20, 0.16, length(q - vec2(-0.26, 0.30))));
	col = mix(col, vec3(0.98), smoothstep(0.09, 0.07, length(q - vec2(0.28, -0.30))) * 0.8);
	// upper lid: dark lash band, lifted at the outer corner
	float lash = 0.66 - 0.22 * p.x * p.x + 0.08 * p.x * side;
	col = mix(col, col * 0.55, smoothstep(lash - 0.30, lash, p.y) * 0.6);
	col = mix(col, vec3(0.13, 0.03, 0.03), smoothstep(lash - 0.04, lash + 0.02, p.y));
	ALBEDO = col;
}
