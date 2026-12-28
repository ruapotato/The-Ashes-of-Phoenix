class_name ShrineLurker
extends StaticBody3D
## A mere-eel: it lives under the still water of the Mirrormere Shrine. A ring of ripples shows where it
## is about to rise; it rears up on its long neck, spits a ball of cold water (a raised shield turns it)
## and lingers a moment before it sinks again. It can only be hurt while it is up.
## The big one - the Old Pike - also bites anything that stands too close to where it comes up.

signal died

var hp := 2
var big := false:
	set(v):
		big = v
		music_cue = "combat" if v else ""
var music_cue := ""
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
var _jaw: Node3D
var _t := 0.0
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
		add_to_group("shrine_glob")
		var ball := SphereMesh.new()
		ball.radius = 0.2
		ball.height = 0.4
		var mi := MeshInstance3D.new()
		mi.mesh = ball
		mi.material_override = Mats.toon(Color(0.5, 0.9, 1.0), {"emission": Color(0.6, 1.6, 2.2), "outline": 0.0})
		add_child(mi)

	func _physics_process(delta: float) -> void:
		if GameState.message_text != "":
			return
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
				MirrorPlate.turn(ember as EmberPlayer, owner_body, global_position)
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
	var belly := Mats.toon(Color(0.84, 0.86, 0.66), {"color2": Color(0.40, 0.62, 0.58), "gradient": 1.0, "outline": 0.0, "spec": 0.6})
	var maw := Mats.toon(Color(0.35, 0.05, 0.10), {"outline": 0.0})
	var tooth := Mats.toon(Color(0.96, 0.96, 0.88), {"outline": 0.0})
	# the body: a long S out of the water - leaning back, then the neck arching forward over its own coils
	var spine := PackedVector3Array()
	var lower: PackedVector3Array = MeshKit.bezier(Vector3(0, -4.4, -0.4), Vector3(0, -2.5, -1.6), Vector3(0, -0.8, -1.3), Vector3(0, 0.1, -0.45), 9)
	var upper: PackedVector3Array = MeshKit.bezier(Vector3(0, 0.1, -0.45), Vector3(0, 0.9, 0.35), Vector3(0, 1.5, -0.75), Vector3(0, 1.42, -0.05), 9)
	for v in lower:
		spine.append(v)
	for i in range(1, upper.size()):
		spine.append(upper[i])
	var n_sp: int = spine.size()
	# ... and winding from side to side as it rises, so that from the front it is a serpent and not a post
	for i in n_sp:
		var kk: float = float(i) / float(n_sp - 1)
		spine[i].x = 0.62 * sin(kk * TAU * 1.3 + 0.5) * pow(1.0 - kk, 0.55)
	var body_r: Array = []
	var belly_pts := PackedVector3Array()
	var belly_r: Array = []
	var fin_pts := PackedVector3Array()
	var fin_r: Array = []
	for i in n_sp:
		var k: float = float(i) / float(n_sp - 1)
		var r: float = lerpf(0.50, 0.27, pow(k, 0.8)) + 0.03 * sin(k * 9.0)
		body_r.append(Vector2(r, r * 0.86))
		var tan: Vector3 = (spine[mini(i + 1, n_sp - 1)] - spine[maxi(i - 1, 0)]).normalized()
		var front: Vector3 = Vector3.RIGHT.cross(tan).normalized()      # the side that faces her
		belly_pts.append(spine[i] + front * r * 0.40)
		belly_r.append(Vector2(r * 0.55, r * 0.56))
		fin_pts.append(spine[i] - front * (r * 0.85 + 0.10))
		fin_r.append(Vector2(0.018, 0.26 * sin(clampf(k * 1.15, 0.0, 1.0) * PI) + 0.02))
		# a fringe of fin down each flank
		if i % 2 == 1 and k > 0.3 and k < 0.92:
			for sx: float in [1.0, -1.0]:
				var root: Vector3 = spine[i] + Vector3(sx * r * 0.85, 0, 0)
				_p(MeshKit.tube(PackedVector3Array([root, root + Vector3(sx * 0.42, -0.16, -0.22)]), [Vector2(0.03, 0.20), Vector2(0.01, 0.03)], 6, Vector3.UP), fin, Vector3.ZERO)
	_p(MeshKit.tube(spine, body_r, 12), _skin, Vector3.ZERO)
	_p(MeshKit.tube(belly_pts, belly_r, 10), belly, Vector3.ZERO)
	_p(MeshKit.tube(fin_pts, fin_r, 6), fin, Vector3.ZERO)
	# the tail, breaking the surface behind it
	var tail: PackedVector3Array = MeshKit.bezier(Vector3(0.5, water_y - 0.9, -1.9), Vector3(0.7, water_y + 1.1, -2.3), Vector3(0.2, water_y + 0.9, -3.1), Vector3(-0.1, water_y - 0.7, -3.3), 8)
	_p(MeshKit.tube(tail, [Vector2(0.26, 0.30), Vector2(0.24, 0.28), Vector2(0.22, 0.26), Vector2(0.19, 0.24), Vector2(0.16, 0.22), Vector2(0.12, 0.20), Vector2(0.08, 0.20), Vector2(0.04, 0.24), Vector2(0.02, 0.30)], 8), _skin, Vector3.ZERO)
	# the head: a long flat skull, a snout, and a jaw that drops open before it strikes
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	var snout: float = 1.35 if big else 1.0
	_p(ball, _skin, Vector3(0, 1.44, 0.16), Vector3(0.36, 0.28, 0.50))
	_p(ball, _skin, Vector3(0, 1.42, 0.52 * snout), Vector3(0.27, 0.15, 0.46 * snout))
	_p(ball, maw, Vector3(0, 1.34, 0.48 * snout), Vector3(0.21, 0.10, 0.40 * snout))
	_jaw = Node3D.new()
	_jaw.position = Vector3(0, 1.32, 0.12)
	_neck.add_child(_jaw)
	_pj(ball, _skin, Vector3(0, -0.04, 0.38 * snout), Vector3(0.24, 0.08, 0.44 * snout))
	_pj(ball, belly, Vector3(0, -0.08, 0.32 * snout), Vector3(0.20, 0.07, 0.36 * snout))
	for sx: float in [1.0, -1.0]:
		_p(ball, _eye, Vector3(sx * 0.27, 1.56, 0.36), Vector3(0.095, 0.105, 0.095))
		# gill frills, swept back
		for g in 3:
			_p(MeshKit.tube(PackedVector3Array([Vector3(sx * 0.28, 1.54 - g * 0.15, -0.02), Vector3(sx * (0.86 - g * 0.10), 1.72 - g * 0.20, -0.40)]), [Vector2(0.03, 0.20), Vector2(0.01, 0.03)], 6, Vector3.UP), fin, Vector3.ZERO)
		# fins low on the flanks
		_p(MeshKit.tube(PackedVector3Array([Vector3(sx * 0.24, 0.25, -0.30), Vector3(sx * 0.80, -0.10, -0.62)]), [Vector2(0.03, 0.26), Vector2(0.01, 0.05)], 6, Vector3.UP), fin, Vector3.ZERO)
		for t in (5 if big else 3):
			var tz: float = (0.30 + t * 0.13) * snout
			_p(MeshKit.column([[-0.11, 0.004, 0.004], [0.0, 0.03, 0.03]], 5), tooth, Vector3(sx * (0.20 - t * 0.016), 1.37, tz))
			_pj(MeshKit.column([[0.0, 0.028, 0.028], [0.10, 0.004, 0.004]], 5), tooth, Vector3(sx * (0.18 - t * 0.014), -0.01, tz - 0.10))
		if big:
			# the Old Pike has barbels on its chin
			_pj(MeshKit.tube(MeshKit.bezier(Vector3(sx * 0.12, -0.08, 0.80), Vector3(sx * 0.20, -0.16, 0.95), Vector3(sx * 0.26, -0.34, 0.92), Vector3(sx * 0.24, -0.46, 0.80), 6), [0.03, 0.026, 0.022, 0.018, 0.012, 0.008, 0.004], 5), belly, Vector3.ZERO)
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


func _pj(mesh: Mesh, mat: Material, pos: Vector3, scl: Vector3 = Vector3.ONE) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.scale = scl
	_jaw.add_child(mi)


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
			# (it lives in the water: what it leaves lands by her)
			var ember: EmberPlayer = get_tree().get_first_node_in_group("player") as EmberPlayer
			s.global_position = FoeDeath.beside(ember, FoeDeath.floor_under(ember, null), 1.2) if ember else global_position
		died.emit()
		_state = "dead"
		remove_from_group("enemy")
		var tw := create_tween()
		# it rears, thrashes from side to side, and goes over into the water
		var side: float = 1.0 if _rng.randf() < 0.5 else -1.0
		tw.tween_property(_neck, "position:y", _neck.position.y + 0.45, 0.14).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(_neck, "rotation:z", -0.45 * side, 0.14)
		tw.tween_property(_neck, "rotation:z", 0.55 * side, 0.18)
		tw.tween_property(_neck, "rotation:z", -0.35 * side, 0.16)
		tw.tween_callback(Sfx.play.bind("splash", -3.0, 0.7))
		tw.tween_property(_neck, "rotation:z", 1.75 * side, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(_neck, "position:y", -4.5, 0.80).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_callback(queue_free)
	elif big:
		_timer = minf(_timer, 0.6)      # stung, it goes under again
		_acted = true                   # - flinching, not biting: a quick blade is rewarded, not punished


func _physics_process(delta: float) -> void:
	_t += delta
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
			# it sways as it watches her, and its jaw drops open just before it strikes
			_neck.rotation.z = sin(_t * 2.4) * 0.07
			_jaw.rotation.x = lerpf(_jaw.rotation.x, 0.55 if (since > 0.45 and not _acted) else 0.12, 1.0 - exp(-12.0 * delta))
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
