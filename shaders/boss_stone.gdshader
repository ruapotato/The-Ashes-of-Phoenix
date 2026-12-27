// The hide of the great ones: fired clay, wet stone, clinker, iron. Everything is worked out in the piece's own space, so
// the pattern goes along with a thing that moves (the toon shader's grain is pinned to the world, and would crawl).
// Colours are painted into the mesh. On top of them: blotches, the lines it was built up in, chips, soot or slime from below,
// moss on what faces the sky, and cracks - dark when it is cold, and lit from inside when it is hot.
shader_type spatial;
render_mode diffuse_toon, specular_disabled;

uniform vec3 tint : source_color = vec3(1.0);
uniform int detail = 2;                      // the graphics step: 0 a few plain cracks, 1 nearly all of it, 2 everything
uniform float size = 1.0;                   // above 1 for small pieces: the whole pattern finer
uniform float grain = 0.35;
uniform float bands = 0.10;                 // the lines of its making, across it
uniform float chips = 0.35;
uniform float cracks = 0.6;                 // how much of it is cracked, 0 to 1
uniform float crack_scale = 2.4;
uniform float heat = 0.0;                   // what shows in the cracks
uniform vec3 heat_color : source_color = vec3(1.0, 0.36, 0.07);
uniform float glowing = 0.0;                // the whole of it, hot right through
uniform vec3 grime : source_color = vec3(0.10, 0.08, 0.08);
uniform float grime_amount = 0.4;
uniform vec3 moss : source_color = vec3(0.24, 0.36, 0.16);
uniform float moss_amount = 0.0;
uniform float wet = 0.0;
uniform float rim = 0.3;
uniform vec3 rim_color : source_color = vec3(1.0, 0.75, 0.5);
uniform float flash = 0.0;
uniform float shade_soft = 0.07;

varying vec3 at;
varying float up;

float hash3(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float vnoise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash3(i), hash3(i + vec3(1, 0, 0)), f.x), mix(hash3(i + vec3(0, 1, 0)), hash3(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash3(i + vec3(0, 0, 1)), hash3(i + vec3(1, 0, 1)), f.x), mix(hash3(i + vec3(0, 1, 1)), hash3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

// How near to the crack between two shards, and which shard it is.
vec2 shards(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	float a = 8.0;
	float b = 8.0;
	float id = 0.0;
	for (int k = 0; k < 27; k++) {
		vec3 g = vec3(float(k % 3), float((k / 3) % 3), float(k / 9)) - 1.0;
		vec3 c = i + g;
		vec3 o = vec3(hash3(c), hash3(c + 17.3), hash3(c + 41.7));
		vec3 r = g + o - f;
		float d = dot(r, r);
		if (d < a) {
			b = a;
			a = d;
			id = o.x;
		} else if (d < b) {
			b = d;
		}
	}
	return vec2(sqrt(b) - sqrt(a), id);
}

void vertex() {
	at = VERTEX * size + vec3(37.0);
	up = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz).y;
}

// The same for less: only the eight nearest shards, which stray less from their places, and one roll of the dice for each.
vec2 shards_quick(vec3 x) {
	vec3 i = floor(x - 0.5);
	vec3 f = x - i;
	float a = 8.0;
	float b = 8.0;
	float id = 0.0;
	for (int k = 0; k < 8; k++) {
		vec3 g = vec3(float(k & 1), float((k >> 1) & 1), float(k >> 2));
		float h = hash3(i + g);
		vec3 r = g + 0.5 + 0.62 * (fract(h * vec3(1.0, 61.7, 317.3)) - 0.5) - f;
		float d = dot(r, r);
		if (d < a) {
			b = a;
			a = d;
			id = h;
		} else if (d < b) {
			b = d;
		}
	}
	return vec2(sqrt(b) - sqrt(a), id);
}

void fragment() {
	vec3 c = COLOR.rgb * tint;
	float big = vnoise(at * 2.3);
	float fine = 0.5;
	if (detail > 0) {
		big = big * 0.6 + vnoise(at * 5.7) * 0.4;
		fine = vnoise(at * 19.0);
	}
	c *= mix(1.0 - grain, 1.0 + grain * 0.45, smoothstep(0.34, 0.66, big));
	c *= 0.90 + 0.20 * fine;
	if (bands > 0.0) {
		c *= 1.0 - bands * smoothstep(0.55, 0.95, sin(at.y * 34.0 + big * 7.0) * 0.5 + 0.5);
	}
	// chips: little bites out of the face of it, pale inside and dark along one side
	if (chips > 0.0 && detail > 0) {
		float bite = vnoise(at * 7.3 + 5.0);
		c = mix(c, c * 1.45 + vec3(0.02), chips * smoothstep(0.76, 0.80, bite));
		c *= 1.0 - chips * 0.55 * (smoothstep(0.72, 0.76, bite) - smoothstep(0.76, 0.80, bite));
	}
	// grime where the light does not reach, and moss where the rain would
	c = mix(c, grime, grime_amount * smoothstep(0.1, -0.8, up + (big - 0.5) * 0.9));
	if (moss_amount > 0.0) {
		float ragged = detail > 0 ? vnoise(at * 6.0) : big;
		float m = moss_amount * smoothstep(0.25, 0.75, up + (ragged - 0.5) * 1.1);
		c = mix(c, moss * (0.6 + 0.8 * fine), m);
	}
	c *= 1.0 - 0.28 * smoothstep(0.15, -0.75, up);
	// cracks: this is the dear part, so it is only worked out where there are any
	float lip = 0.0;
	float deep = 0.0;
	float where = cracks > 0.0 ? smoothstep(1.02 - cracks, 1.16 - cracks, vnoise(at * 1.4 + 11.0) + 0.25) : 0.0;
	if (detail == 0) {
		if (where > 0.0) {
			float seam = abs(vnoise(at * crack_scale * 1.25 + 3.0) - 0.5);
			lip = smoothstep(0.045, 0.020, seam) * where;
			deep = smoothstep(0.024, 0.006, seam) * where;
		}
	} else {
		vec2 sh = vec2(1.0, 0.5);
		if (where > 0.0) {
			vec3 q = at * crack_scale;
			if (detail > 1) {
				sh = shards(q + (vec3(vnoise(at * 5.0), vnoise(at * 5.0 + 9.0), vnoise(at * 5.0 + 21.0)) - 0.5) * 0.5);
			} else {
				sh = shards_quick(q + (vnoise(at * 5.0) - 0.5) * vec3(0.5, -0.4, 0.45));
			}
			sh.y = mix(0.5, sh.y, smoothstep(0.0, 0.25, where));
		}
		lip = smoothstep(0.085, 0.035, sh.x) * where;
		deep = smoothstep(0.045, 0.012, sh.x) * where;
		c *= 0.90 + 0.18 * sh.y;
	}
	c = mix(c, c * 0.22, lip);
	ALBEDO = mix(c, vec3(1.0, 0.55, 0.2), glowing * 0.5);
	float beat = 0.82 + 0.18 * sin(TIME * 3.1 + at.y * 2.0);
	EMISSION = heat_color * (deep * heat * 3.2 + lip * heat * 0.55) * beat + heat_color * glowing * (0.5 + 0.9 * big) + vec3(0.75, 0.62, 0.48) * flash;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float lit = smoothstep(-shade_soft, shade_soft, ndl) * ATTENUATION;
	vec3 l = LIGHT_COLOR / PI;
	DIFFUSE_LIGHT += l * lit;
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	DIFFUSE_LIGHT += l * rim_color * fres * (rim + wet) * (0.35 + 0.65 * lit);
	float s = smoothstep(0.90, 0.95, dot(NORMAL, normalize(VIEW + LIGHT))) * wet * lit;
	SPECULAR_LIGHT += l * s;
}
