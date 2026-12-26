class_name WorldThornback
extends CharacterBody3D
## A thornback: it sits off the path looking exactly like a bush until something warm walks by, then gets up
## on too many legs and rushes it. Three blows put it down - or one burst of fire; it is very dry.

signal died

var hp := 3
var awake := false
var _rush := 0.0
var _rest := 0.0
var _bite := 0.0
var _hurt := 0.0
var _t := 0.0
var _dir := Vector3.ZERO
var _shell: Node3D
var _legs: Array[Node3D] = []
var _eyes: Array[MeshInstance3D] = []


func _init() -> void:
	add_to_group("enemy")
	collision_mask = 5
	_shell = Node3D.new()
	add_child(_shell)
	var leaf := Mats.toon(Color(0.26, 0.44, 0.18), {"color2": Color(0.14, 0.26, 0.12), "gradient": 1.0, "outline": 0.02, "outline_color": Color(0.05, 0.1, 0.03), "grain": 0.42, "grain_scale": 2.6, "shade_soft": 0.10})
	WorldProps.part(_shell, WorldProps.mesh("thorn_body", func() -> Mesh: return MeshKit.blob(91, 0.30, 1.8, 0.55)), leaf, Vector3(0, 0.38, 0), Vector3(0.85, 0.62, 0.95))
	var thorn := WorldProps.mat("bramble")
	for k in 9:
		var a: float = TAU * k / 9.0
		WorldProps.part(_shell, WorldProps.mesh("thorn_spike", func() -> Mesh: return MeshKit.column([[0.0, 0.06, 0.06], [0.42, 0.005, 0.005]], 5)), thorn, Vector3(sin(a) * 0.45, 0.62 + 0.14 * sin(k * 2.0), cos(a) * 0.5), Vector3.ONE, Vector3(cos(a) * 0.9, 0, -sin(a) * 0.9))
	WorldProps.bake(_shell)
	var eye := Mats.toon(Color(1.0, 0.85, 0.2), {"emission": Color(2.6, 1.6, 0.2), "outline": 0.0})
	for sx: float in [1.0, -1.0]:
		var e := WorldProps.part(_shell, WorldProps.ball(), eye, Vector3(sx * 0.2, 0.36, 0.82), Vector3(0.07, 0.05, 0.04))
		e.visible = false
		_eyes.append(e)
		for k in 3:
			var leg := Node3D.new()
			leg.position = Vector3(sx * 0.5, 0.22, -0.4 + k * 0.4)
			leg.scale.x = sx
			add_child(leg)
			WorldProps.part(leg, WorldProps.mesh("thorn_leg", func() -> Mesh: return MeshKit.tube(PackedVector3Array([Vector3(0, 0, 0), Vector3(0.3, 0.22, 0), Vector3(0.5, -0.22, 0)]), [0.05, 0.045, 0.02], 5)), thorn)
			leg.visible = false
			_legs.append(leg)
	var cs := CollisionShape3D.new()
	var sh := SphereShape3D.new()
	sh.radius = 0.55
	cs.shape = sh
	cs.position.y = 0.5
	add_child(cs)


func take_hit(from: Node3D, dmg: int) -> void:
	if _hurt > 0.0 or hp <= 0:
		return
	_wake()
	hp -= 3 if dmg >= 2 else dmg       # a burst of fire finishes it at once
	_hurt = 0.3
	var away: Vector3 = global_position - from.global_position
	away.y = 0.0
	velocity = away.normalized() * 5.0 + Vector3(0, 3.0, 0)
	if hp <= 0:
		for i in randi_range(3, 5):
			var s := Sunstone.new()
			s.value = 5 if i == 0 else 1
			get_parent().add_child(s)
			s.global_position = global_position + Vector3(randf_range(-0.7, 0.7), 0.0, randf_range(-0.7, 0.7))
		if randf() < 0.4:
			var h := HeartPickup.new()
			get_parent().add_child(h)
			h.global_position = global_position
		died.emit()
		FoeDeath.fall(self, from, "keel", Color(0.40, 0.44, 0.28))


func _wake() -> void:
	if awake:
		return
	awake = true
	for l in _legs:
		l.visible = true
	for e in _eyes:
		e.visible = true
	Sfx.play("hit", -10.0, 0.6)
	_rest = 0.5


func _physics_process(delta: float) -> void:
	_t += delta
	_hurt = maxf(0.0, _hurt - delta)
	_bite = maxf(0.0, _bite - delta)
	var ember: Node3D = get_tree().get_first_node_in_group("player")
	if ember == null:
		return
	var to: Vector3 = ember.global_position - global_position
	to.y = 0.0
	if not awake:
		if to.length() < 3.6 and absf(ember.global_position.y - global_position.y) < 2.0:
			_wake()
		return
	_shell.position.y = lerpf(_shell.position.y, 0.22, 1.0 - exp(-8.0 * delta))
	if to.length() > 26.0:
		# lost her: settle down and be a bush again
		awake = false
		_shell.position.y = 0.0
		for l in _legs:
			l.visible = false
		for e in _eyes:
			e.visible = false
		return
	if _rush > 0.0:
		_rush -= delta
		velocity.x = move_toward(velocity.x, _dir.x * 6.4, 40.0 * delta)
		velocity.z = move_toward(velocity.z, _dir.z * 6.4, 40.0 * delta)
		if _rush <= 0.0:
			_rest = randf_range(0.7, 1.2)
	else:
		velocity.x = move_toward(velocity.x, 0.0, 20.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 20.0 * delta)
		_rest -= delta
		if to.length() > 0.1:
			rotation.y = lerp_angle(rotation.y, atan2(to.x, to.z), 1.0 - exp(-6.0 * delta))
		if _rest <= 0.0 and _hurt <= 0.0:
			_dir = to.normalized()
			_rush = 0.8
	velocity.y = velocity.y - 20.0 * delta if not is_on_floor() else -0.5
	move_and_slide()
	var run: float = Vector2(velocity.x, velocity.z).length()
	for i in _legs.size():
		_legs[i].rotation.y = sin(_t * 22.0 + i * 2.1) * 0.5 * minf(1.0, run / 3.0)
	_shell.rotation.z = sin(_t * 18.0) * 0.05 * minf(1.0, run / 3.0)
	if _bite <= 0.0 and ember.global_position.distance_to(global_position) < 1.15:
		_bite = 0.9
		if ember.has_method("hurt"):
			ember.hurt(1, global_position)
