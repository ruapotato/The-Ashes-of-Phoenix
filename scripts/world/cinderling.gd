class_name Cinderling
extends CharacterBody3D
## A hopping lump of living cinder. Two hits put it out.

signal died

var hp: int = 2
var size := 1.0        # 1 = ordinary; the brute is far bigger
var hop_speed := 3.6
var damage := 1
var _body: MeshInstance3D
var _mat: ShaderMaterial
var _hop: float = 0.0
var _hurt: float = 0.0
var _bite: float = 0.0
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	add_to_group("enemy")
	collision_mask = 5
	_rng.randomize()
	_mat = Mats.toon(Color(0.20, 0.13, 0.12), {"emission": Color(0.5, 0.12, 0.0), "rim": 0.9, "rim_color": Color(1.0, 0.45, 0.1), "outline": 0.012, "shade_soft": 0.02})
	_body = MeshInstance3D.new()
	_body.mesh = MeshKit.rock(_rng, 0.18)
	_body.material_override = _mat
	_body.scale = Vector3(0.42, 0.36, 0.42)
	_body.position.y = 0.36
	add_child(_body)
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	var m_eye := Mats.toon(Color(1.0, 0.8, 0.2), {"emission": Color(3.0, 1.4, 0.2), "outline": 0.0})
	for sx: float in [1.0, -1.0]:
		var e := MeshInstance3D.new()
		e.mesh = ball
		e.material_override = m_eye
		e.position = Vector3(sx * 0.36, 0.25, 0.80)
		e.scale = Vector3(0.20, 0.26, 0.12)
		_body.add_child(e)
	var m_flame := Mats.flame(Color(1.0, 0.25, 0.03), Color(1.0, 0.85, 0.3), 2.2, 0.0)
	for k in 3:
		var tip := Vector3((k - 1) * 0.35, 1.1 + _rng.randf() * 0.5, -0.2)
		var f := MeshInstance3D.new()
		f.mesh = MeshKit.tube(MeshKit.bezier(Vector3.ZERO, Vector3(0.1, 0.4, 0), Vector3(-0.1, 0.8, -0.1), tip, 6), MeshKit.taper(7, Vector2(0.22, 0.22), Vector2(0.26, 0.26), 0.3), 6)
		f.material_override = m_flame
		f.position = Vector3((k - 1) * 0.3, 0.7, 0)
		_body.add_child(f)
	var cs := CollisionShape3D.new()
	var sh := SphereShape3D.new()
	sh.radius = 0.36
	cs.shape = sh
	cs.position.y = 0.36
	add_child(cs)
	_hop = _rng.randf_range(0.2, 1.0)


## Turns this cinderling into a Cinder Brute: big, tough, slow, and it hits harder.
func make_brute() -> void:
	size = 2.4
	hp = 7
	hop_speed = 4.6
	var cs: CollisionShape3D = get_child(get_child_count() - 1) as CollisionShape3D
	(cs.shape as SphereShape3D).radius = 0.36 * size
	cs.position.y = 0.36 * size


func take_hit(from: Node3D, dmg: int) -> void:
	if _hurt > 0.0:
		return
	hp -= dmg
	_hurt = 0.3
	var away: Vector3 = global_position - from.global_position
	away.y = 0.0
	velocity = away.normalized() * 6.5 / size + Vector3(0, 4.0 / size, 0)
	if hp <= 0:
		for i in _rng.randi_range(1, 3):
			var s := Sunstone.new()
			s.value = 1
			get_parent().add_child(s)
			s.global_position = global_position + Vector3(_rng.randf_range(-0.6, 0.6), 0.0, _rng.randf_range(-0.6, 0.6))
		if _rng.randf() < 0.25 * size:
			var h := HeartPickup.new()
			get_parent().add_child(h)
			h.global_position = global_position
		died.emit()
		queue_free()


func _physics_process(delta: float) -> void:
	_hurt = maxf(0.0, _hurt - delta)
	_bite = maxf(0.0, _bite - delta)
	var ember: Node3D = get_tree().get_first_node_in_group("player")
	if is_on_floor():
		velocity.x = move_toward(velocity.x, 0.0, 14.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 14.0 * delta)
		_hop -= delta
		if _hop <= 0.0 and ember and _hurt <= 0.0:
			var to: Vector3 = ember.global_position - global_position
			to.y = 0.0
			if to.length() < 11.0:
				velocity = to.normalized() * hop_speed + Vector3(0, 5.0 + size, 0)
				rotation.y = atan2(to.x, to.z)
			_hop = _rng.randf_range(0.7, 1.1) * (1.0 + (size - 1.0) * 0.5)
	else:
		velocity.y -= 18.0 * delta
	move_and_slide()
	if ember and _bite <= 0.0 and ember.global_position.distance_to(global_position) < 0.85 * size:
		_bite = 0.6
		if ember.has_method("hurt"):
			ember.hurt(damage, global_position)
	# squash and stretch with the hop, flash when struck
	var stretch: float = clampf(velocity.y * 0.03, -0.12, 0.2)
	_body.scale = Vector3(0.42 - stretch * 0.5, 0.36 + stretch, 0.42 - stretch * 0.5) * size
	_body.position.y = 0.36 * size
	_mat.set_shader_parameter("emission", Color(1.5, 0.8, 0.4) if _hurt > 0.0 else Color(0.5, 0.12, 0.0))
