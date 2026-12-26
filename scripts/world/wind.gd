class_name Wind
extends Node3D
## A body of moving air: a column that rises off a vent, or a stream that blows along a gorge. It takes hold of
## Ember only while her wings are open (gliding), and of the phoenix egg always, a little. On foot she hardly
## feels it, unless `shoves` is set.
##
##   Wind.new(size, flow)      a box of air centred on the node; flow is the speed it carries her at (m/s), in the
##                             node's own axes, so the node can be turned
##   w.on = false              it dies down (streaks fade); w.on = true, it gets up again. Fades over about a second.
##   w.pulse = Vector2(3, 2)   blows three seconds, rests two, over and over; w.phase shifts it. blowing() asks.
##   w.shoves = 6.0            also pushes her along on foot, that fast (0: does not)
## Riding any wind gives her wingbeats back (see EmberPlayer, "updraft").

var size: Vector3
var flow: Vector3
var on := true
var pulse := Vector2.ZERO
var phase := 0.0
var shoves := 0.0
var strength := 1.0             # what it is blowing at this moment, 0 to 1
var _t := 0.0
var _streaks: CPUParticles3D


func _init(p_size: Vector3 = Vector3(5, 12, 5), p_flow: Vector3 = Vector3(0, 6, 0), tint: Color = Color(0.92, 0.97, 1.0)) -> void:
	size = p_size
	flow = p_flow
	add_to_group("wind")
	var dir: Vector3 = flow.normalized()
	var along: float = absf(dir.x) * size.x + absf(dir.y) * size.y + absf(dir.z) * size.z
	_streaks = CPUParticles3D.new()
	_streaks.amount = clampi(int(size.x * size.y * size.z / 9.0), 18, 110)
	_streaks.lifetime = clampf(along / maxf(flow.length() * 1.6, 1.0), 0.6, 3.0)
	_streaks.preprocess = _streaks.lifetime
	_streaks.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_streaks.emission_box_extents = Vector3(size.x * 0.44, size.y * 0.44, size.z * 0.44) * (Vector3.ONE - dir.abs() * 0.92)
	_streaks.position = -dir * along * 0.46
	_streaks.direction = dir
	_streaks.spread = 3.0
	_streaks.initial_velocity_min = flow.length() * 1.3
	_streaks.initial_velocity_max = flow.length() * 1.9
	_streaks.gravity = Vector3.ZERO
	_streaks.particle_flag_align_y = true
	_streaks.visibility_aabb = AABB(-size, size * 2.0)
	var fade := Gradient.new()
	fade.set_color(0, Color(tint, 0.0))
	fade.add_point(0.25, Color(tint, 0.42))
	fade.set_color(2, Color(tint, 0.0))
	_streaks.color_ramp = fade
	var q := QuadMesh.new()
	q.size = Vector2(0.035, 1.25)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y if absf(dir.y) > 0.7 else BaseMaterial3D.BILLBOARD_DISABLED
	m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA      # (right in front of the eye they look like planks)
	m.distance_fade_min_distance = 2.0
	m.distance_fade_max_distance = 6.0
	q.material = m
	_streaks.mesh = q
	add_child(_streaks)


func blowing() -> bool:
	return strength > 0.5


func contains(p: Vector3) -> bool:
	var l: Vector3 = to_local(p)
	return absf(l.x) < size.x * 0.5 and absf(l.y) < size.y * 0.5 and absf(l.z) < size.z * 0.5


## The wind at a point, everything that blows there added up. Zero where the air is still.
static func at(tree: SceneTree, p: Vector3) -> Vector3:
	var sum := Vector3.ZERO
	for n in tree.get_nodes_in_group("wind"):
		var w := n as Wind
		if w != null and w.strength > 0.02 and w.is_visible_in_tree() and w.contains(p):
			sum += w.global_basis.orthonormalized() * w.flow * w.strength
	return sum


func _physics_process(delta: float) -> void:
	_t += delta
	var want := 1.0 if on else 0.0
	if on and pulse != Vector2.ZERO:
		want = 1.0 if fposmod(_t + phase, pulse.x + pulse.y) < pulse.x else 0.0
	strength = move_toward(strength, want, delta * 1.8)
	if _streaks.emitting != (want > 0.0):
		_streaks.emitting = want > 0.0
	if shoves > 0.0 and strength > 0.05:
		var ember := get_tree().get_first_node_in_group("player") as EmberPlayer
		if ember != null and not ember.frozen and not ember.gliding and ember._ash <= 0.0 and GameState.message_text == "" and contains(ember.global_position + Vector3(0, 0.8, 0)):
			var dir: Vector3 = global_basis.orthonormalized() * flow.normalized()
			dir.y = 0.0
			ember.move_and_collide(dir * shoves * strength * delta)
