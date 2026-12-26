// A strip of cloth that hangs, or streams out along whatever wind is blowing where it is tied. UV.y runs from the
// knot (0) to the loose end (1); the mesh is a flat strip one metre long down -y.
shader_type spatial;
render_mode cull_disabled;

uniform vec3 colour : source_color = vec3(0.9, 0.3, 0.2);
uniform vec3 colour2 : source_color = vec3(0.98, 0.9, 0.7);
uniform float stripes = 4.0;
instance uniform vec3 blow = vec3(0.0);       // in the strip's own space; its length is how hard (0 to 1)
instance uniform float seed_ = 0.0;
instance uniform float long_ = 1.0;

void vertex() {
	float v = UV.y;
	float k = clamp(length(blow), 0.0, 1.0);
	vec3 to = k > 0.001 ? blow / max(length(blow), 0.001) : vec3(0.0, -1.0, 0.0);
	// it starts out along the wind and sags under its own weight
	vec3 along = normalize(mix(vec3(0.0, -1.0, 0.0), to + vec3(0.0, -0.10, 0.0), smoothstep(0.0, 0.35, k)));
	vec3 side = normalize(cross(along, abs(along.y) > 0.8 ? vec3(0.0, 0.0, 1.0) : vec3(0.0, 1.0, 0.0)));
	vec3 up = cross(side, along);
	float t = TIME * (2.0 + 9.0 * k) + seed_ * 7.0;
	float wave = sin(v * 7.0 - t) * 0.10 + sin(v * 13.0 - t * 1.4 + 1.0) * 0.045;
	float amp = v * (0.05 + 0.95 * k);
	vec3 across = mix(vec3(1.0, 0.0, 0.0), up, smoothstep(0.0, 0.3, k) * step(abs(along.y), 0.8));
	vec3 off = normalize(cross(along, across));
	VERTEX = across * VERTEX.x + along * v * long_ + off * wave * amp * long_;
	NORMAL = normalize(off + along * cos(v * 7.0 - t) * 0.5 * k);
}

void fragment() {
	float b = step(0.5, fract(UV.y * stripes));
	vec3 c = mix(colour, colour2, b);
	c *= 0.86 + 0.14 * sin(UV.x * 40.0) * sin(UV.y * 160.0);
	ALBEDO = c;
	EMISSION = c * 0.10;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	float ndl = abs(dot(NORMAL, LIGHT));
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * (0.35 + 0.65 * smoothstep(0.1, 0.5, ndl)) * ATTENUATION;
}
