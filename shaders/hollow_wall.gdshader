// Walls remembered in ash: rough stones of every size, no two rows of them, and grey ash caked over them so that only some
// of the stones show. What was on the wall in the place it remembers is half there, and slips. When a room is put right its colour runs out
// across it from `heart_at`, and the pattern slides home.
// UV is in metres: along the wall, and up it.
shader_type spatial;
//RENDER_MODE

uniform vec3 ash_dark : source_color = vec3(0.13, 0.135, 0.15);
uniform vec3 ash_light : source_color = vec3(0.52, 0.52, 0.545);
uniform vec3 dark_ : source_color = vec3(0.14, 0.12, 0.13);
uniform vec3 light_ : source_color = vec3(0.50, 0.45, 0.42);
uniform vec3 skin_a : source_color = vec3(0.4, 0.1, 0.1);
uniform vec3 skin_b : source_color = vec3(0.8, 0.6, 0.3);
uniform int skin = 0;         // 0 ash 1 great ashlar and a frieze 2 fish-scale tiles 3 brick 4 woven twigs 5 coursed stone 6 slanting bands 7 niches 8 plaster and posts 9 hung cloth
uniform vec3 heart_at = vec3(0.0);
uniform float spread = -10.0;
uniform float out_ = 1.0;
uniform float glow = 0.0;     // seen from outside: the light within
uniform float bump = 0.8;

#define KIND 99
#include "res://shaders/surface.gdshaderinc"

varying vec2 uvm;
varying vec3 wp;
varying float shade_n;

float h2(vec2 p) {
	p = fract(p * vec2(0.3183, 0.3679) + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * 23.0 * (p.x + p.y));
}
float n2(vec2 x) {
	vec2 i = floor(x);
	vec2 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y);
}
float f2(vec2 p) {
	return n2(p) * 0.55 + n2(p * 2.1 + 5.3) * 0.30 + n2(p * 4.3 + 9.1) * 0.15;
}

// cells() of the shared drawing, but looking at four neighbours and not nine: the points keep nearer their middles.
vec4 stones4(vec2 p) {
	vec2 i = floor(p - 0.5);
	float a = 9.0;
	float b = 9.0;
	vec2 to = vec2(0.0);
	float id = 0.0;
	for (int k = 0; k < 4; k++) {
		vec2 g = i + vec2(float(k & 1), float(k >> 1));
		vec2 h = h22(g);
		vec2 q = g + 0.18 + 0.64 * h - p;
		float d = dot(q, q);
		if (d < a) {
			b = a;
			a = d;
			to = q;
			id = h.x;
		} else if (d < b) {
			b = d;
		}
	}
	return vec4(sqrt(b) - sqrt(a), -to, id);
}

// x height, y joint, z tint
vec3 courses(vec2 p, vec2 size, float joint) {
	float row = floor(p.y / size.y);
	p.x += (mod(row, 2.0) * 0.5 + 0.35 * h2(vec2(row, 3.0))) * size.x;
	vec2 c = floor(p / size);
	vec2 q = abs(fract(p / size) - 0.5) * size;
	vec2 d = size * 0.5 - q;
	float e = min(d.x, d.y);
	return vec3(smoothstep(0.0, joint * 3.5, e) * (0.8 + 0.2 * h2(c + 9.0)), 1.0 - smoothstep(joint * 0.4, joint, e), h2(c));
}

void vertex() {
	uvm = UV;
	NORMAL *= out_;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	face = vec4(0.0);
	sp = vec2(0.0);
	run = vec3(0.0);
	lp = VERTEX;
	ln = NORMAL;
}

void fragment() {
	float life = smoothstep(0.0, 4.5, spread - distance(wp, heart_at));
	vec2 p = uvm;
	// the slip: every so often along the wall the picture steps up or down by a hand or two, and leans
	if (skin != 0) {
		float strip = floor(p.x / 1.7 + 0.3 * sin(p.y * 0.6));
		float wrong = 1.0 - life;
		p.y += (h2(vec2(strip, 7.0)) - 0.5) * 1.1 * wrong;
		p.x += (n2(p * vec2(0.5, 0.35) + 3.0) - 0.5) * 0.9 * wrong;
	}
	float grit = f2(uvm * 3.1);
	float broad = skin == 0 ? 0.5 + 0.7 * (n2(uvm * 0.42 + 2.0) - 0.5) : f2(uvm * 0.33 + 2.0);
	// where the ash has caked: in lobes that sag, thickest at the foot. What is left between them is the stone
	vec2 lobe = uvm * vec2(0.62, 0.44);
	float curd = n2(uvm * vec2(1.7, 1.2) + 4.0);
	float cake = n2(lobe + 11.0) * 0.62 + curd * 0.26 + (grit - 0.5) * 0.30 + 0.30 * smoothstep(1.3, 0.0, uvm.y);
	float caked = smoothstep(0.490, 0.525, cake);
	float paper = 0.45 + 0.45 * cake;
	float gap = 0.0;
	float rough = 0.0;         // how far the wall stands out here
	vec3 stones = vec3(1.0);
	float pxm = max(length(dFdx(uvm)), length(dFdy(uvm))) * 0.7;
	if (skin == 0 && caked < 0.999) {          // (nothing to draw under the ash)
		vec2 at = uvm * vec2(0.80, 1.30) + (vec2(grit, curd) - 0.5) * 0.34;
		vec4 st = stones4(at);
		float d = st.x * 0.5 - 0.012 - 0.030 * broad * grit;
		float dir = st.w * 40.0;
		vec2 way = vec2(cos(dir), sin(dir));
		float odd = h11(st.w * 57.0);
		float cut = dot(st.yz, way);
		// each its own tone, split a little deeper on one side, light on its upper edge, and now and then a crack
		stones = mix(vec3(0.93, 0.99, 1.06), vec3(1.06, 0.99, 0.91), odd) * (0.84 + 0.30 * st.w);
		stones *= 1.0 - 0.10 * smoothstep(0.0, 0.02 + pxm, cut - 0.02 - 0.20 * odd + 0.10 * (grit - 0.5));
		stones *= 1.0 + (1.0 - smoothstep(0.030, 0.045 + pxm, d)) * clamp(st.z * 1.6, -0.18, 0.14);
		gap = 0.8 * ink(abs(cut + 0.30 * (grit - 0.5) + 0.12 * (curd - 0.5)), 0.004, pxm) * step(0.84, odd);
		gap = max(gap, (1.0 - smoothstep(-pxm * 0.5, 0.012 + pxm, d)) * clamp(0.12 / max(pxm, 0.0001), 0.3, 1.0));
		rough = smoothstep(-0.02, 0.16, d) * (0.62 + 0.38 * h11(st.w * 77.0)) + 0.55 * cut;
	}
	// what the wall was
	vec3 c = mix(dark_, light_, clamp(0.35 + (grit - 0.5) * 0.7 + (broad - 0.5) * 0.8, 0.0, 1.0));
	float hg = 0.5;
	float joint = 0.0;
	float mark = 0.0;          // where the pattern shows, in the grey
	float lampy = 0.0;
	if (skin == 1) {
		vec3 s = courses(p, vec2(1.7, 0.85), 0.05);
		c = mix(dark_, light_, 0.25 + 0.6 * s.z + (grit - 0.5) * 0.4);
		float band = smoothstep(0.02, 0.0, abs(p.y - 3.1) - 0.42);
		float tooth = smoothstep(0.02, -0.02, (p.y - 2.72) - 0.72 * (1.0 - abs(fract(p.x / 0.72) - 0.5) * 2.0));
		vec3 fr = mix(skin_a, skin_b, tooth);
		c = mix(c, fr, band);
		mark = max(s.y * 0.7 * (1.0 - band), band * (0.35 + 0.5 * tooth));
		joint = s.y * (1.0 - band);
		hg = mix(s.x, 0.7 + 0.3 * tooth, band);
	} else if (skin == 2) {
		vec2 q = p / vec2(0.62, 0.40);
		float row = floor(q.y);
		q.x += mod(row, 2.0) * 0.5;
		vec2 f = vec2(fract(q.x) - 0.5, fract(q.y));
		float r = length(vec2(f.x, (f.y - 1.0) * 0.66));
		float edge = smoothstep(0.42, 0.50, r);
		float t = h2(floor(vec2(q.x, row)) + 3.0);
		c = mix(mix(skin_a, skin_b, t * t), dark_, edge * 0.85);
		c = mix(c, light_, smoothstep(5.2, 5.6, p.y + broad));
		mark = edge * 0.8 + t * 0.25;
		joint = edge;
		hg = 1.0 - r;
	} else if (skin == 3) {
		vec3 s = courses(p, vec2(0.62, 0.24), 0.025);
		c = mix(skin_a, skin_b, s.z) * (0.75 + 0.5 * grit);
		c = mix(c, dark_, smoothstep(0.55, 0.8, broad));
		mark = s.y * 0.8;
		joint = s.y;
		hg = s.x;
	} else if (skin == 4) {
		vec2 a = vec2(p.x * 1.3 + p.y * 0.55, p.y * 2.7 - p.x * 0.35);
		vec2 b = vec2(p.x * 1.1 - p.y * 0.7, p.y * 2.2 + p.x * 0.6);
		float ta = abs(fract(a.y + 0.4 * n2(a * 0.8)) - 0.5) * 2.0;
		float tb = abs(fract(b.y + 0.4 * n2(b * 0.8 + 9.0)) - 0.5) * 2.0;
		float over = step(0.5, fract(a.x * 0.5 + floor(a.y) * 0.5));
		float tw = mix(ta, tb, over);
		c = mix(light_, skin_a, h2(vec2(floor(a.y), floor(b.y)))) * (0.35 + 0.75 * (1.0 - tw * tw));
		c = mix(c, skin_b, 0.6 * step(0.93, h2(vec2(floor(a.y) + 4.0, floor(a.x * 0.4)))));
		mark = tw * tw;
		joint = smoothstep(0.8, 1.0, tw);
		hg = 1.0 - tw * tw;
	} else if (skin == 5) {
		vec3 s = courses(p, vec2(1.10, 0.50), 0.05);
		c = mix(dark_, light_, 0.20 + 0.6 * s.z + (grit - 0.5) * 0.5);
		float rail = smoothstep(0.03, 0.0, abs(p.y - 1.5) - 0.16) + smoothstep(0.03, 0.0, abs(p.y - 3.6) - 0.12);
		c = mix(c, mix(skin_a, skin_b, step(0.8, h2(vec2(floor(p.x / 0.45), 1.0)))), clamp(rail, 0.0, 1.0));
		mark = max(s.y * 0.8, rail * 0.45);
		joint = s.y;
		hg = s.x + rail * 0.2;
	} else if (skin == 6) {
		float b = p.y * 0.9 + p.x * 0.16 + 0.35 * n2(p * vec2(0.3, 0.8));
		float t = h2(vec2(floor(b), 5.0));
		c = mix(mix(dark_, light_, t), skin_a, step(0.62, t) * 0.75);
		vec2 dq = vec2(fract(p.x / 0.9) - 0.5, (fract(b) - 0.5));
		float dia = step(abs(dq.x) + abs(dq.y), 0.26) * step(0.8, h2(vec2(floor(b), 8.0)));
		c = mix(c, skin_b, dia * 0.9);
		joint = smoothstep(0.06, 0.0, min(fract(b), 1.0 - fract(b)));
		mark = joint * 0.8 + step(0.62, t) * 0.25 + dia * 0.4;
		hg = 0.4 + 0.5 * t;
	} else if (skin == 7) {
		vec2 cell = vec2(0.86, 1.02);
		vec2 q = p / cell;
		vec2 id = floor(q);
		vec2 f = (fract(q) - 0.5) * cell;
		float arch = max(abs(f.x) - 0.24, max(-f.y - 0.36, f.y > 0.10 ? length(vec2(f.x, f.y - 0.10)) - 0.24 : -1.0));
		float in_ = smoothstep(0.01, -0.01, arch);
		c = mix(c, dark_ * 0.35, in_);
		float rim = smoothstep(0.05, 0.02, abs(arch - 0.03));
		c = mix(c, skin_b, rim * 0.6);
		float wick = smoothstep(0.17, 0.0, length((f - vec2(0.0, -0.18)) * vec2(1.0, 0.6)));
		lampy = in_ * step(0.45, h2(id + 3.0)) * wick * (0.8 + 0.2 * sin(TIME * 3.0 + h2(id) * 40.0));
		mark = in_ * 0.9 + rim * 0.2;
		joint = in_;
		hg = 1.0 - in_ * 0.9;
	} else if (skin == 8) {
		float post = smoothstep(0.02, -0.02, abs(fract(p.x / 2.3) - 0.5) * 2.3 - 0.14);
		float beam = smoothstep(0.02, -0.02, abs(p.y - 2.7) - 0.13) + smoothstep(0.02, -0.02, abs(p.y - 0.12) - 0.14);
		float brace = smoothstep(0.02, -0.02, abs(abs(fract(p.x / 2.3) - 0.5) * 2.3 - (2.7 - p.y) * 0.55) - 0.09) * step(p.y, 2.7) * step(1.0, p.y);
		float tim = clamp(post + beam + brace, 0.0, 1.0);
		c = mix(light_ * (0.86 + 0.25 * grit), skin_a * (0.7 + 0.6 * n2(p * vec2(9.0, 1.4))), tim);
		c = mix(c, skin_b, smoothstep(3.6, 4.4, p.y + broad) * 0.85);
		mark = tim * 0.85;
		hg = 0.4 + 0.5 * tim;
	} else if (skin == 9) {
		float fold = 0.5 + 0.5 * sin(p.x * 5.2 + 1.6 * n2(p * vec2(0.9, 0.35)));
		float w = floor(p.x / 1.6);
		c = mix(skin_a, skin_b, h2(vec2(w, 2.0))) * (0.45 + 0.75 * fold);
		mark = (1.0 - fold) * 0.75;
		hg = fold;
	}
	c = mix(c, dark_ * 0.3, joint * 0.6);
	// the grey of it
	float tone = 0.50 + (grit - 0.5) * 0.34 + (broad - 0.5) * 0.60;
	vec3 g = mix(ash_dark, ash_light, clamp(tone, 0.0, 1.0));
	g = mix(g * stones, ash_dark * 0.62, gap * 0.85);
	vec3 crust = mix(ash_dark, ash_light, clamp(tone + 0.17 + 0.12 * (grit - 0.5), 0.0, 1.0));
	crust *= 1.0 + 0.16 * (1.0 - smoothstep(0.015, 0.03, cake - 0.51));          // the lip of it catches the light
	g *= 1.0 - 0.22 * smoothstep(0.44, 0.50, cake) * (skin == 0 ? 1.0 : 0.3);          // and shades what is under it
	g = mix(g, crust, caked * (skin == 0 ? 1.0 : 0.55));
	g = mix(g, ash_dark * 0.45, mark * 0.62);
	vec3 col = mix(g, c * (0.90 + 0.25 * paper), life);
	float brim = exp(-pow((spread - distance(wp, heart_at) - 1.4) * 1.3, 2.0));
	float pall = smoothstep(3.6, 9.0, uvm.y);
	col *= 1.0 - 0.42 * pall * (1.0 - 0.5 * life);
	ALBEDO = col * COLOR.rgb;
	float h = mix(mix(rough * 0.75, 0.55 + 0.75 * (cake - 0.5), caked) + grit * 0.35 + (1.0 - mark) * 0.35, hg * 0.75 + grit * 0.3 + paper * 0.15, life) * 0.15;
	vec3 dpx = dFdx(VERTEX);
	vec3 dpy = dFdy(VERTEX);
	vec3 r1 = cross(dpy, NORMAL);
	vec3 r2 = cross(NORMAL, dpx);
	float det = dot(dpx, r1);
	vec3 gr = sign(det) * (dFdx(h) * r1 + dFdy(h) * r2);
	float far = smoothstep(26.0, 7.0, -VERTEX.z);
	NORMAL = normalize(abs(det) * NORMAL - gr * bump * far);
	shade_n = grit;
	EMISSION = vec3(1.0, 0.55, 0.20) * brim * 0.9 + vec3(1.0, 0.66, 0.26) * lampy * life * 2.2;
	if (out_ < 0.0) {
		// a lantern: the light within comes through between the stones, and where the ash is thin
		float thin = 0.30 + 0.45 * gap + 0.14 * (1.0 - caked) + 0.62 * smoothstep(0.35, 0.72, broad) * smoothstep(0.0, 2.2, uvm.y);
		EMISSION += vec3(1.0, 0.50, 0.17) * glow * thin * 0.42;
	}
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	float ndl = dot(NORMAL, LIGHT) + (shade_n - 0.5) * 0.30;
	float lit = mix(smoothstep(-0.10, 0.18, ndl), clamp(ndl, 0.0, 1.0), 0.35) * ATTENUATION;
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * lit;
}
