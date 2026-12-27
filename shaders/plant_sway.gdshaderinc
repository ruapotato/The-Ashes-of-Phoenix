// How a plant that can be cut moves: a slow nod in the wind, a shiver along the leaves, and leaning out of her way.
// Shared by the plant and the ink line round it, or the one would leave the other.
uniform vec3 player_position = vec3(0.0, -100000.0, 0.0);

vec3 sway(vec3 world, vec3 root, float tall) {
	float h = max(0.0, world.y - root.y);
	float bend = h * h / max(tall, 0.1);
	float t = TIME;
	float ph = root.x * 0.35 + root.z * 0.25;
	float gust = sin(t * 0.7 + ph) * 0.5 + 0.5;
	vec2 off = vec2(1.0, 0.35) * (0.05 + 0.10 * gust * (0.7 + 0.3 * sin(t * 2.3 + ph * 3.0))) * bend;
	off += vec2(sin(t * 4.1 + world.x * 5.0 + ph), cos(t * 3.7 + world.z * 5.0)) * 0.014 * h;
	vec2 to = root.xz - player_position.xz;
	float d = length(to);
	float push = (1.0 - smoothstep(0.25, 0.95, d)) * (1.0 - smoothstep(0.8, 1.6, abs(player_position.y - root.y)));
	off += to / max(d, 0.001) * push * 0.75 * bend;
	world.xz += off;
	world.y -= dot(off, off) * 0.6;
	return world;
}
