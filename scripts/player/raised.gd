class_name Raised
extends CharacterBody3D
## A fallen foe that Ember has breathed on: grey, crumbling, and on her side. It keeps by her, goes for whatever
## threatens her, and is spent after so many blows or so much time. Told to stay it stands where it is - on a
## floor plate, say: it weighs what it weighed (EggPlate feels group "raised").

const LIFE := 50.0
const BLOWS := 9
const SPEED := 5.4
const SIGHT := 11.0

signal spent

var staying := false
var life := LIFE
var blows := BLOWS
var target: Node3D = null
var struck := 0                  # for tests
var _flies := false
var _body: Node3D
var _mesh: MeshInstance3D
var _tall := 1.2
var _t := 0.0
var _strike := 0.0
var _swing := -1.0
var _hop := 0.0
var _going := false
var _light: OmniLight3D


func _init(from: Remains) -> void:
	add_to_group("raised")
	collision_layer = 0            # nobody trips over it, and no blade of hers finds it
	collision_mask = 5
	_flies = from.flies
	_tall = from.tall
	_body = Node3D.new()
	add_child(_body)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var any := false
	for e: Array in from.figure:
		var m: Mesh = e[0]
		for s in m.get_surface_count():
			if m is ArrayMesh and (m as ArrayMesh).surface_get_primitive_type(s) != Mesh.PRIMITIVE_TRIANGLES:
				continue
			WorldProps.append(st, m, s, e[1])
			any = true
	if not any:
		st.append_from(WorldProps.ball(), 0, Transform3D(Basis.from_scale(Vector3.ONE * 0.4), Vector3(0, 0.4, 0)))
	_mesh = MeshInstance3D.new()
	_mesh.mesh = st.commit()
	_mesh.material_override = Remains._mat()
	_body.add_child(_mesh)
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.32
	cap.height = maxf(0.9, minf(_tall, 1.7))
	cs.shape = cap
	cs.position.y = cap.height * 0.5
	add_child(cs)
	_light = OmniLight3D.new()
	_light.light_color = Color(0.45, 0.72, 1.0)
	_light.light_energy = 1.3
	_light.omni_range = 4.0
	_light.position.y = _tall * 0.6
	add_child(_light)


func _ready() -> void:
	_mesh.set_instance_shader_parameter("hold", 0.0)
	_body.scale = Vector3(1.3, 0.1, 1.3)
	create_tween().tween_property(_body, "scale", Vector3.ONE, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Sfx.play("wisp", -5.0, 0.7)
	Sfx.play("rustle", -6.0, 0.7)


func let_go() -> void:
	if _going:
		return
	_going = true
	remove_from_group("raised")
	Sfx.play("rustle", -6.0, 0.6)
	spent.emit()
	var tw := create_tween()
	tw.tween_property(_body, "scale", Vector3(1.5, 0.05, 1.5), 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(queue_free)


func _pick(ember: Node3D) -> Node3D:
	var best: Node3D = null
	var best_d := SIGHT
	for e in get_tree().get_nodes_in_group("enemy"):
		var n := e as Node3D
		if n == null or not n.has_method("take_hit") or not n.is_visible_in_tree() or absf(n.global_position.y - global_position.y) > 3.0:
			continue
		var d: float = minf(n.global_position.distance_to(global_position), n.global_position.distance_to(ember.global_position) + 1.0)
		if d < best_d:
			best = n
			best_d = d
	return best


func _physics_process(delta: float) -> void:
	if GameState.message_text != "" and not _going:
		return
	_t += delta
	life -= delta
	var left: float = minf(life / LIFE * 1.6, float(blows) / BLOWS)
	_mesh.set_instance_shader_parameter("hold", clampf(minf(_t * 1.6, 0.35 + left * 0.75), 0.0, 1.0))
	_light.light_energy = 0.6 + 0.8 * clampf(left, 0.0, 1.0)
	var ember := get_tree().get_first_node_in_group("player") as EmberPlayer
	if ember == null or _going or _t < 0.6:
		return
	if life <= 0.0 or blows <= 0:
		let_go()
		return
	_strike = maxf(0.0, _strike - delta)
	target = _pick(ember)
	var goal: Vector3 = global_position
	var near := 0.3
	if target != null and not (staying and target.global_position.distance_to(global_position) > 2.2):
		goal = target.global_position
		near = 1.15
	elif not staying:
		goal = ember.global_position - ember.global_basis.z * 1.4 + ember.global_basis.x * 0.9
		near = 1.1
		if global_position.distance_to(ember.global_position) > 16.0 or absf(global_position.y - ember.global_position.y) > 5.0 and ember.is_on_floor():
			global_position = ember.global_position - ember.global_basis.z * 0.8 + Vector3(0, 0.2, 0)      # it is ash: it drifts after her
			velocity = Vector3.ZERO
	var to: Vector3 = goal - global_position
	to.y = 0.0
	var go := Vector3.ZERO
	if to.length() > near:
		go = to.normalized() * SPEED * clampf((to.length() - near) * 1.5, 0.35, 1.0)
	velocity.x = move_toward(velocity.x, go.x, 24.0 * delta)
	velocity.z = move_toward(velocity.z, go.z, 24.0 * delta)
	velocity.y = -0.5 if is_on_floor() else velocity.y - 21.0 * delta
	# up small steps
	if is_on_floor() and is_on_wall() and go.length() > 1.0:
		velocity.y = 5.0
	move_and_slide()
	var face: Vector3 = to if target != null and to.length() < 3.0 else Vector3(velocity.x, 0, velocity.z)
	if face.length() > 0.2:
		rotation.y = rotate_toward(rotation.y, atan2(face.x, face.z), 9.0 * delta)
	# a rocking, hopping gait does for whatever it used to be; a lunge for every blow
	var pace: float = Vector2(velocity.x, velocity.z).length()
	_hop += delta * pace * 2.4
	var lunge := 0.0
	if _swing >= 0.0:
		_swing += delta
		lunge = sin(clampf(_swing / 0.32, 0.0, 1.0) * PI)
		if _swing > 0.14 and _swing - delta <= 0.14 and target != null and is_instance_valid(target):
			target.call("take_hit", self, 1)
			struck += 1
			blows -= 1
			Sfx.play("hit", -8.0, 0.7)
		if _swing > 0.32:
			_swing = -1.0
	elif target != null and to.length() < 1.6 and _strike <= 0.0:
		_strike = 0.95
		_swing = 0.0
	_body.position = Vector3(0, absf(sin(_hop)) * 0.10 * minf(1.0, pace) + (0.5 + sin(_t * 2.0) * 0.12 if _flies else 0.0), lunge * 0.55)
	_body.rotation = Vector3(lunge * 0.5, 0, sin(_hop) * 0.07 * minf(1.0, pace))


## It cannot be hurt by what it has already died of.
func take_hit(_from: Node3D, _dmg: int) -> void:
	pass
