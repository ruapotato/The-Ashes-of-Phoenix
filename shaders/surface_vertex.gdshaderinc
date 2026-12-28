// Goes inside vertex(): unpacks what surface.gdshaderinc draws by.
{
	// the piece's own frame (MeshKit says how it is packed), in metres however the thing has been scaled
	mat3 body = mat3(MODEL_MATRIX);
	lp = VERTEX * vec3(length(body[0]), length(body[1]), length(body[2]));
	ln = NORMAL;
	vec2 code = floor(UV2);
	face = vec4(floor(code.x / 256.0), floor(code.y / 1024.0) * 7.0, 0.0, 0.0);
	sp = vec2(0.0);
	run = vec3(0.0, 1.0, 0.0);
	if (face.x > 0.5) {
		vec3 t = normalize(TANGENT);
		vec3 s = cross(NORMAL, t);
		float along = length(body * t);
		float side = dot(s, s) > 0.01 ? length(body * normalize(s)) : along;
		vec2 size = 0.005 * exp2(mod(code, vec2(256.0, 1024.0)) / vec2(16.0, 64.0)) * vec2(along, side);
		sp = (UV2 - code - 0.001) / 0.998 * size;
		face = vec4(face.x, face.y + mod(floor(size.x * 7.0 + size.y * 53.0), 61.0), size.y, size.x);
		run = body * t / along;
	}
}
