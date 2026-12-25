class_name ShrineLurker
extends StaticBody3D
## A mere-eel: it lives under the still water of the Mirrormere Shrine. A ring of ripples shows where it
## is about to rise; it rears up on its long neck, spits a ball of cold water (a raised shield turns it)
## and lingers a moment before it sinks again. It can only be hurt while it is up.
## The big one - the Old Pike - also bites anything that stands too close to where it comes up.

signal died

var hp := 2
var big := false
var active := true
var spots: Array[Vector3] = []     # places it may surface (floor height); empty = where it was put
var water_y := -2.2                # the water surface, relative to the floor it rises beside
var wake_range := 20.0
var _s := 1.0
var _state := "under"
var _timer := 2.0
var _hurt := 0.0
var _acted := false
var _last := -1
var _neck: Node3D
var _ring: MeshInstance3D
var _skin: ShaderMaterial
var _eye: ShaderMaterial
var _shape: CollisionShape3D
var _rng := RandomNumberGenerator.new()


class Glob extends Node3D:
	var vel := Vector3.ZERO
	var owner_body: CollisionObject3D
	var _life := 2.6

	func _init() -> void:
		var ball := SphereMesh.new()
		ball.radius = 0.2
		ball.height = 0.4
		var mi := MeshInstance3D.new()
		mi.mesh = ball
		mi.material_override = Mats.toon(Color(0.5, 0.9, 1.0), {"emission": Color(0.6, 1.6, 2.2), "outline": 0.0})
		add_child(mi)

	func _physics_process(delta: float) -> void:
		_life -= delta
		var step: Vector3 = vel * delta
		var q := PhysicsRayQueryParameters3D.create(global_position, global_position + step, 1)
		if owner_body and is_instance_valid(owner_body):
			q.exclude = [owner_body.get_rid()]
		var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(q)
		global_position += step
		var ember: Node3D = get_tree().get_first_node_in_group("player")
		if ember and (ember.global_position + Vector3(0, 0.9, 0)).distance_to(global_position) < 0.65:
			if ember.has_method("hurt"):
				ember.hurt(1, global_position - vel.normalized() * 0.6)
			queue_free()
		elif not hit.is_empty() or _life <= 0.0:
			queue_free()


func _init(p_big: bool = false) -> void:
	big = p_big
	_s = 1.7 if big else 1.0
	hp = 6 if big else 2
	add_to_group("enemy")
	_rng.randomize()
	_skin = Mats.toon(Color(0.62, 0.80, 0.74), {"color2": Color(0.16, 0.34, 0.40), "gradient": 1.0, "outline": 0.016, "spec": 0.8, "rim": 0.7, "rim_color": Color(0.6, 1.0, 1.0)})
	_eye = Mats.toon(Color(1.0, 0.85, 0.3), {"emission": Color(2.0, 1.2, 0.2), "outline": 0.0})
	var fin := Mats.toon(Color(0.20, 0.50, 0.55), {"outline": 0.01, "double_sided": true})
	_neck = Node3D.new()
	_neck.scale = Vector3.ONE * _s
	_neck.position.y = -6.0
	add_child(_neck)
	_p(MeshKit.tube(MeshKit.bezier(Vector3(0, -3.6, -0.5), Vector3(0, -1.5, -0.7), Vector3(0, 0.4, -0.5), Vector3(0, 1.2, 0.0), 10), [0.34, 0.34, 0.33, 0.32, 0.31, 0.30, 0.29, 0.28, 0.27, 0.26, 0.25], 10), _skin, Vector3.ZERO)
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	_p(ball, _skin, Vector3(0, 1.3, 0.22), Vector3(0.30, 0.26, 0.50))
	_p(ball, _skin, Vector3(0, 1.14, 0.30), Vector3(0.24, 0.10, 0.42))       # the jaw
	for sx: float in [1.0, -1.0]:
		_p(ball, _eye, Vector3(sx * 0.22, 1.42, 0.42), Vector3(0.08, 0.09, 0.08))
		_p(MeshKit.tube(PackedVector3Array([Vector3(sx * 0.2, 1.3, 0.0), Vector3(sx * 0.65, 1.45, -0.25)]), [Vector2(0.03, 0.2), Vector2(0.01, 0.03)], 6, Vector3.UP), fin, Vector3.ZERO)
	for k in 4:
		var y: float = 1.3 - k * 0.55
		_p(MeshKit.tube(PackedVector3Array([Vector3(0, y, -0.3 - k * 0.08), Vector3(0, y + 0.25, -0.75 - k * 0.08)]), [Vector2(0.03, 0.22), Vector2(0.01, 0.03)], 6, Vector3.RIGHT), fin, Vector3.ZERO)
	_ring = MeshInstance3D.new()
	_ring.mesh = MeshKit.ring(1.0, 1.0, Vector2(0.07, 0.03), 28)
	_ring.material_override = Mats.toon(Color(0.7, 0.95, 1.0), {"emission": Color(0.8, 1.6, 2.0), "outline": 0.0})
	_ring.visible = false
	add_child(_ring)
	_shape = CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.5 * _s
	cap.height = 2.3 * _s
	_shape.shape = cap
	_shape.position = Vector3(0, 0.85 * _s, 0.1)
	_shape.disabled = true
	add_child(_shape)
	_timer = _rng.randf_range(1.5, 3.0)


func _p(mesh: Mesh, mat: Material, pos: Vector3, scl: Vector3 = Vector3.ONE) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.scale = scl
	_neck.add_child(mi)


func is_up() -> bool:
	return _state == "up"


func take_hit(_from: Node3D, dmg: int) -> void:
	if _state != "up" or _hurt > 0.0 or hp <= 0:
		return
	hp -= mini(dmg, 1) if big else dmg
	_hurt = 0.3
	Sfx.play("hit", -4.0, 0.7)
	if hp <= 0:
		_shape.set_deferred("disabled", true)
		for i in (6 if big else 2):
			var s := Sunstone.new()
			s.value = 5 if big else 1
			get_parent().add_child(s)
			var ember: Node3D = get_tree().get_first_node_in_group("player")
			var at: Vector3 = ember.global_position if ember else global_position
			s.global_position = at + Vector3(_rng.randf_range(-1.2, 1.2), 0.1, _rng.randf_range(-1.2, 1.2))
		died.emit()
		_state = "dead"
		var tw := create_tween()
		tw.tween_property(_neck, "position:y", -7.0, 0.9).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		tw.tween_callback(queue_free)
	elif big:
		_timer = minf(_timer, 0.6)      # stung, it goes under again


func _physics_process(delta: float) -> void:
	_hurt = maxf(0.0, _hurt - delta)
	_skin.set_shader_parameter("emission", Color(1.6, 1.6, 1.6) if _hurt > 0.0 else Color(0, 0, 0))
	if _state == "dead" or not active or GameState.message_text != "":
		return
	var ember: Node3D = get_tree().get_first_node_in_group("player")
	if ember == null:
		return
	var to: Vector3 = ember.global_position - global_position
	var flat := Vector3(to.x, 0, to.z)
	_timer -= delta
	match _state:
		"under":
			if flat.length() > wake_range or absf(to.y) > 3.0:
				_timer = maxf(_timer, 0.8)
			elif _timer <= 0.0:
				if not spots.is_empty():
					_pick_spot(ember.global_position)
				_state = "tell"
				_timer = 0.9
				_ring.visible = true
				_ring.position.y = water_y + 0.06
				Sfx.play("stone", -16.0, 2.2)
		"tell":
			var k: float = 1.0 - _timer / 0.9
			_ring.scale = Vector3.ONE * (0.4 + 1.6 * k) * _s
			if _timer <= 0.0:
				_state = "up"
				_timer = 3.0 if big else 2.4
				_acted = false
				_ring.visible = false
				_shape.disabled = false
				rotation.y = atan2(flat.x, flat.z)
				create_tween().tween_property(_neck, "position:y", 0.0, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		"up":
			rotation.y = lerp_angle(rotation.y, atan2(flat.x, flat.z), 1.0 - exp(-6.0 * delta))
			var since: float = (3.0 if big else 2.4) - _timer
			_eye.set_shader_parameter("emission", Color(4.0, 0.6, 0.2) if (since > 0.45 and not _acted) else Color(2.0, 1.2, 0.2))
			if not _acted and since > 0.95:
				_acted = true
				if big and flat.length() < 3.6:
					var tw := create_tween()
					tw.tween_property(_neck, "rotation:x", 0.9, 0.1)
					tw.tween_property(_neck, "rotation:x", 0.0, 0.4)
					Sfx.play("swing", -3.0, 0.6)
					if ember.has_method("hurt"):
						ember.hurt(1, global_position)
				else:
					for i in (3 if big else 1):
						_spit(ember.global_position + Vector3(0, 0.9, 0), (i - 1) * 0.22 if big else 0.0)
			if _timer <= 0.0:
				_state = "under"
				_timer = _rng.randf_range(1.2, 1.9) if big else _rng.randf_range(2.2, 3.6)
				_shape.disabled = true
				create_tween().tween_property(_neck, "position:y", -6.0, 0.35).set_trans(Tween.TRANS_SINE)


func _pick_spot(near: Vector3) -> void:
	var order: Array = range(spots.size())
	order.sort_custom(func(a: int, b: int) -> bool: return spots[a].distance_to(near) < spots[b].distance_to(near))
	var pick: int = order[0]
	if pick == _last and order.size() > 1:
		pick = order[1]
	elif order.size() > 1 and _rng.randf() < 0.3:
		pick = order[1]
	_last = pick
	global_position = spots[pick]


func _spit(at: Vector3, swerve: float) -> void:
	var g := Glob.new()
	g.owner_body = self
	get_parent().add_child(g)
	var from: Vector3 = global_position + Vector3(0, 1.3 * _s, 0)
	g.global_position = from
	g.vel = (at - from).normalized().rotated(Vector3.UP, swerve) * (8.0 if big else 7.0)
	Sfx.play("swing", -8.0, 1.6)
