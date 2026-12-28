class_name PhoenixEgg
extends CharacterBody3D
## The phoenix egg. Ember sets it down, goes on, and when she likes she burns up where she stands and is
## born again out of the egg, wherever it has got to by then. There is only ever one.
##
## What it is good for, and what dungeons may rely on:
##   - it has weight: anything that asks for group "egg" (EggPlate) feels it, as it feels Ember;
##   - it rides: moving floors (AnimatableBody3D) carry it;
##   - it floats: anything in group "swim_area" that answer water_level(p) and current_at(p) carry it off;
##   - the wind carries it (Wind): up a rising column at half her speed, and rolling along before a cross wind;
##   - it is small: it goes through any opening 0.5 m high, but not through bars (layers 1 and 3);
##   - hatching lets go a burst of fire at the egg: every "flare_target" there hears on_flare(where);
##   - it cannot be broken. If it falls out of the world, or a "no_egg" rule takes it, it is back in her hands.

const RADIUS := 0.22
const HEIGHT := 0.52
const GRAVITY := 21.0
const KILL_Y := -28.0

var drift := Vector3.ZERO      # set by anything that wants to push it along (wind); cleared every frame
var afloat := false
var _t := 0.0
var _shell: Node3D
var _light: OmniLight3D


func _init() -> void:
	add_to_group("egg")
	collision_layer = 8         # layer 4: nothing trips over it
	collision_mask = 5
	floor_snap_length = 0.35
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = RADIUS
	cap.height = HEIGHT
	cs.shape = cap
	cs.position.y = HEIGHT * 0.5
	add_child(cs)
	_shell = Node3D.new()
	add_child(_shell)
	dress(_shell)
	_light = OmniLight3D.new()
	_light.light_color = Color(1.0, 0.62, 0.25)
	_light.light_energy = 1.6
	_light.omni_range = 5.0
	_light.position.y = 0.6
	add_child(_light)


## The look of it, standing on the origin of `on` (she holds one up, too, when she finds it: EmberAnim).
static func dress(on: Node3D) -> void:
	var m := Mats.toon(Color(1.0, 0.74, 0.40), {"color2": Color(0.93, 0.36, 0.10), "gradient": 1.0, "emission": Color(0.55, 0.20, 0.03), "outline": 0.012, "rim": 0.6, "rim_color": Color(1.0, 0.8, 0.4), "grain": 0.3, "grain_scale": 9.0})
	_part(on, MeshKit.column([[0.0, 0.05, 0.05], [0.04, 0.13, 0.13], [0.13, 0.195, 0.195], [0.22, 0.215, 0.215], [0.33, 0.19, 0.19], [0.44, 0.125, 0.125], [0.51, 0.05, 0.05], [0.525, 0.005, 0.005]], 18), m, Vector3.ZERO)
	# a band of gold leaves about its middle, the same mark as on the Mother Tree's door
	var gold := Mats.toon(Color(1.0, 0.80, 0.3), {"emission": Color(0.8, 0.4, 0.05), "spec": 0.8, "outline": 0.004})
	_part(on, MeshKit.ring(0.214, 0.214, Vector2(0.012, 0.016), 24, 6), gold, Vector3(0, 0.22, 0))
	for k in 9:
		var a: float = TAU * k / 9.0
		var o := Vector3(cos(a), 0, sin(a))
		_part(on, MeshKit.tube(PackedVector3Array([o * 0.214 + Vector3(0, 0.22, 0), o * 0.206 + Vector3(0, 0.30, 0), o * 0.168 + Vector3(0, 0.385, 0)]), [Vector2(0.022, 0.012), Vector2(0.028, 0.012), Vector2(0.004, 0.006)], 5), gold, Vector3.ZERO)


static func _part(on: Node3D, mesh: Mesh, mat: Material, pos: Vector3) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	on.add_child(mi)


## The one egg that is out in the world, or null.
static func out(tree: SceneTree) -> PhoenixEgg:
	for e in tree.get_nodes_in_group("egg"):
		if e is PhoenixEgg and not e.is_queued_for_deletion():
			return e as PhoenixEgg
	return null


func _ready() -> void:
	_shell.scale = Vector3.ONE * 0.2
	create_tween().tween_property(_shell, "scale", Vector3.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _physics_process(delta: float) -> void:
	_t += delta
	var beat: float = pow(maxf(0.0, sin(_t * 2.6)), 6.0)
	_light.light_energy = 1.3 + beat * 1.4
	var wy := -INF
	var flow := Vector3.ZERO
	for a in get_tree().get_nodes_in_group("swim_area"):
		if a.is_queued_for_deletion():
			continue
		var y: float = a.call("water_level", global_position)      # the highest water here is the one it floats on
		if y > wy:
			wy = y
			flow = a.call("current_at", global_position) if a.has_method("current_at") else Vector3.ZERO
	afloat = wy > -INF and global_position.y < wy - 0.12
	if afloat:
		velocity.y = move_toward(velocity.y, clampf((wy - 0.24 - global_position.y) * 5.0, -2.0, 2.0), 12.0 * delta)
		velocity.x = move_toward(velocity.x, flow.x + drift.x, 4.0 * delta)
		velocity.z = move_toward(velocity.z, flow.z + drift.z, 4.0 * delta)
		_shell.rotation = Vector3(sin(_t * 1.7) * 0.16, 0, cos(_t * 1.3) * 0.16)
	else:
		velocity.y = -0.5 if is_on_floor() else velocity.y - GRAVITY * delta
		velocity.x = move_toward(velocity.x, drift.x, 14.0 * delta)
		velocity.z = move_toward(velocity.z, drift.z, 14.0 * delta)
		_shell.rotation = Vector3(0, 0, sin(_t * 21.0) * 0.05 * beat)
	drift = Vector3.ZERO
	var air: Vector3 = Wind.at(get_tree(), global_position + Vector3(0, 0.3, 0))
	if air != Vector3.ZERO and not afloat:
		# a rising wind bears it up, slowly; a cross wind rolls it along
		if air.y > 2.0:
			velocity.y = move_toward(velocity.y, air.y * 0.45, 30.0 * delta)
			floor_snap_length = 0.0
		velocity.x = move_toward(velocity.x, air.x * 0.5, 26.0 * delta)
		velocity.z = move_toward(velocity.z, air.z * 0.5, 26.0 * delta)
	else:
		floor_snap_length = 0.35
	move_and_slide()
	if global_position.y < KILL_Y:
		take_back("Flick: \"The egg fell down into nothing, but now it's back in your bag. That's pretty handy!\"")


## Gone from the world and back in her hands, without a hatching.
func take_back(why: String = "") -> void:
	remove_from_group("egg")
	Sfx.play("pickup", -8.0, 0.8)
	if why != "":
		GameState.show_message(why)
	queue_free()
