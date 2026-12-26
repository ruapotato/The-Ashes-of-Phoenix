// The round chart in the corner of the play screen: a window on the area's chart (or, indoors, on the rooms she has seen).
shader_type canvas_item;

uniform sampler2D chart : filter_linear, repeat_disable;
uniform sampler2D seen : filter_linear, repeat_disable;       // indoors: this storey
uniform sampler2D near_up : filter_linear, repeat_disable;    // ...the one above
uniform sampler2D near_down : filter_linear, repeat_disable;  // ...and below
uniform bool rooms = false;
uniform bool ready = false;
uniform vec2 middle = vec2(0.5);          // where she is, in the chart's uv
uniform float span = 0.2;                 // the disc's width, in the chart's uv
uniform float turn = 0.0;                 // the chart is turned this far, so that north is up
uniform float glow = 0.0;
uniform float cells = 512.0;
uniform bool whole = false;               // the big map's close-up: a square-cornered window instead of a disc
uniform vec2 aspect = vec2(1.0);

const vec3 INK = vec3(0.27, 0.16, 0.09);
const vec3 PAPER = vec3(0.86, 0.76, 0.56);

float h2(vec2 p) {
	uvec2 q = uvec2(ivec2(round(p))) * uvec2(1597334673u, 3812015801u);      // whole numbers: the same on both sides of every seam
	uint n = (q.x ^ q.y) * 1597334673u;
	n ^= n >> 15u;
	return float((n * 2246822519u) >> 8u) / 16777215.0;
}
float n2(vec2 x) {
	vec2 i = floor(x); vec2 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) { return n2(p) * 0.55 + n2(p * 2.3 + 7.0) * 0.3 + n2(p * 5.1 + 19.0) * 0.15; }

// rooms are measured in squares a metre wide; a wide soft look at them rounds the corners off
float room(sampler2D t, vec2 uv) {
	vec2 e = vec2(1.0 / cells);
	float a = texture(t, uv).r * 2.0;
	a += texture(t, uv + vec2(e.x, 0.0) * 0.7).r + texture(t, uv - vec2(e.x, 0.0) * 0.7).r;
	a += texture(t, uv + vec2(0.0, e.y) * 0.7).r + texture(t, uv - vec2(0.0, e.y) * 0.7).r;
	return a / 6.0;
}

void fragment() {
	vec2 d = (UV - 0.5) * aspect;
	float r = length(d) * 2.0;
	float aa = fwidth(r);
	vec2 s = vec2(d.x * cos(turn) - d.y * sin(turn), d.x * sin(turn) + d.y * cos(turn));
	vec2 uv = middle + s * span;
	vec3 paper = PAPER * (0.90 + 0.16 * fbm(uv * 60.0));
	vec3 c = paper;
	if (ready && rooms) {
		vec2 wob = vec2(n2(uv * cells * 0.5), n2(uv * cells * 0.5 + 30.0)) - 0.5;
		uv += wob * 0.6 / cells;
		c = paper * 0.56;
		float hatch = smoothstep(0.35, 0.65, abs(fract((UV.x + UV.y) * 24.0) - 0.5) * 2.0);
		c *= 0.92 + 0.08 * hatch;
		float o = max(room(near_up, uv), room(near_down, uv));
		c = mix(c, paper * 0.72, smoothstep(0.40, 0.54, o));
		float a = room(seen, uv);
		c = mix(c, INK, smoothstep(0.24, 0.36, a));
		c = mix(c, paper * 1.10, smoothstep(0.44, 0.56, a));
	} else if (ready) {
		// sixteen looks inside each pixel: the chart is finer than the disc
		vec2 q = vec2(length(fwidth(uv)) * 0.18);
		vec3 k = vec3(0.0);
		for (int y = 0; y < 4; y++) for (int x = 0; x < 4; x++)
			k += texture(chart, uv + (vec2(float(x), float(y)) - 1.5) * q).rgb / 16.0;
		vec2 out_ = max(-uv, uv - 1.0);
		float past = smoothstep(-0.004, 0.012, max(out_.x, out_.y));
		c = mix(k, paper * 0.80, past);
	}
	if (whole) {
		vec2 e = min(UV, 1.0 - UV);
		c *= mix(0.72, 1.0, smoothstep(0.0, 0.10, min(e.x, e.y * 0.8) + (fbm(UV * 9.0) - 0.5) * 0.05));
		COLOR = vec4(c, 1.0);
	} else {
	// the edge of the paper is older than the middle
	c *= mix(1.0, 0.66, smoothstep(0.62, 1.0, r));
	c = mix(c, vec3(1.0, 0.72, 0.25), glow * smoothstep(0.7, 1.0, r) * 0.5);
	COLOR = vec4(c, (1.0 - smoothstep(1.0 - aa * 1.5, 1.0, r)) * COLOR.a);
	}
}
