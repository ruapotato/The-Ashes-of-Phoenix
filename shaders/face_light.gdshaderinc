// How Ember's skin takes light, on the face and on the lids alike.

// 1 for a living skin, 0 for one with the colour gone out of it (HollowGirl.drain).
float colourful(vec3 c) {
	float hi = max(c.r, max(c.g, c.b));
	float lo = min(c.r, min(c.g, c.b));
	return smoothstep(0.15, 0.45, (hi - lo) / max(hi, 0.001));
}

vec3 skin_light(vec3 n, vec3 l, vec3 v, vec3 colour, float atten, vec3 rim) {
	float lit = smoothstep(-0.45, 0.45, dot(n, l)) * atten;
	float fres = pow(1.0 - clamp(dot(n, v), 0.0, 1.0), 3.0);
	return colour * lit + colour * rim * fres * 0.25 * (0.35 + 0.65 * lit);
}
