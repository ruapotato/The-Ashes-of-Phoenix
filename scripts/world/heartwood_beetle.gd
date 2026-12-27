class_name HeartwoodBeetle
extends CharacterBody3D
## THE DEATHWATCH - the beetle that knocks in old wood. It has been eating the Mother Tree from the middle.
##
## It lowers its head and knocks on the floor three times (the tell: you hear it and see the dust jump), then
## runs in a dead straight line. Its shell turns every blade and every bolt. If the run ends in a wall or one
## of the great roots, its horn sticks fast, and the soft part behind the shell is open for a few seconds.
## Hurt, it goes under the floor instead: a hump runs about beneath her, stops, knocks three times, and it
## comes up like a cork. Not to be there is one answer; to be ash is another. It lands on its back.

signal died

const MAX_HP := 12

var hp: int = MAX_HP
var music_cue := "combat"
var arena := Vector3.ZERO          # the middle of the floor it lives on
var arena_r := 8.6                 # and how far out it goes when it is under it
var state := "wait"
var knocks := 0
var charges := 0                   # for tests
var _t := 0.0
var _timer := 1.2
var _dir := Vector3.FORWARD
var _hurt := 0.0
var _dug := false              # whether it went under the floor last time
var _dealt := 0                 # blows felt since it was last on its feet
var _bump := 0
var _hinted := false
var _body: Node3D
var _shell: Array[Node3D] = []     # the two wing cases
var _legs: Array[Node3D] = []
var _head: Node3D
var _soft: ShaderMaterial
var _hump: MeshInstance3D
var _shape: CollisionShape3D
var _shape2: CollisionShape3D
var _dust: CPUParticles3D


func _init() -> void:
	add_to_group("enemy")
	collision_mask = 5
	var shell := Mats.toon(Color(0.46, 0.24, 0.13), {"color2": Color(0.78, 0.47, 0.22), "gradient": 1.0, "rim": 0.7, "rim_color": Color(0.7, 1.0, 0.9), "outline": 0.025, "spec": 0.7})
	var dark := Mats.toon(Color(0.22, 0.15, 0.14), {"rim": 0.6, "rim_color": Color(0.6, 0.9, 0.85), "outline": 0.018, "spec": 0.4})
	_soft = Mats.toon(Color(0.86, 0.62, 0.42), {"emission": Color(0.22, 0.08, 0.02), "outline": 0.012})
	_body = Node3D.new()
	add_child(_body)
	# the soft barrel of it, ringed like a grub
	_p(_body, MeshKit.tube(PackedVector3Array([Vector3(0, 1.0, 0.7), Vector3(0, 1.05, 0.0), Vector3(0, 1.0, -0.8), Vector3(0, 0.9, -1.6), Vector3(0, 0.8, -2.15)]), [Vector2(0.80, 0.58), Vector2(0.98, 0.72), Vector2(0.98, 0.72), Vector2(0.70, 0.52), Vector2(0.18, 0.15)], 18), _soft)
	for k in 5:
		_p(_body, MeshKit.ring(0.98 - 0.09 * k, 0.74 - 0.07 * k, Vector2(0.035, 0.035), 22), dark, Vector3(0, 1.02 - 0.03 * k, -0.35 - 0.36 * k)).rotation.x = PI * 0.5
	for sx: float in [1.0, -1.0]:
		var wing := Node3D.new()
		wing.position = Vector3(sx * 0.08, 1.70, 0.55)
		_body.add_child(wing)
		_shell.append(wing)
		var dome := _p(wing, MeshKit.shaped_column([[-0.02, 0.34, 0.20, 0.06], [0.5, 0.60, 0.40, 0.06], [1.3, 0.66, 0.46, 0.06], [2.1, 0.50, 0.36, 0.06], [2.7, 0.10, 0.10, 0.04]], 22), shell, Vector3(sx * 0.46, -0.22, 0.25))
		dome.rotation = Vector3(-PI * 0.5, 0, sx * -0.10)
		for k in 3:     # raised ribs down the case
			_p(wing, MeshKit.tube(MeshKit.bezier(Vector3(sx * (0.20 + k * 0.26), 0.12 - k * 0.07, 0.1), Vector3(sx * (0.26 + k * 0.30), 0.28 - k * 0.10, -0.6), Vector3(sx * (0.26 + k * 0.28), 0.26 - k * 0.10, -1.5), Vector3(sx * (0.12 + k * 0.10), -0.05, -2.3), 8), [0.03, 0.045, 0.05, 0.05, 0.05, 0.045, 0.04, 0.03, 0.01], 6), dark)
	# the hood it draws its head into, and the head, which is mostly for knocking with
	_p(_body, MeshKit.shaped_column([[0.0, 0.88, 0.62, 0.40], [0.45, 0.98, 0.72, 0.40], [0.95, 0.78, 0.56, 0.36], [1.2, 0.40, 0.30, 0.2]], 24), shell, Vector3(0, 1.05, 0.45)).rotation.x = PI * 0.5
	_head = Node3D.new()
	_head.position = Vector3(0, 0.95, 1.5)
	_body.add_child(_head)
	_p(_head, WorldProps.ball(), dark, Vector3(0, 0, 0.12), Vector3(0.50, 0.44, 0.40))
	_p(_head, MeshKit.tube(MeshKit.bezier(Vector3(0, 0.22, 0.30), Vector3(0, 0.42, 0.75), Vector3(0, 0.36, 1.10), Vector3(0, 0.62, 1.45), 8), [0.20, 0.18, 0.16, 0.14, 0.12, 0.10, 0.08, 0.05, 0.02], 9), shell)
	var eye := Mats.toon(Color(0.75, 1.0, 0.55), {"emission": Color(1.5, 2.2, 0.8), "outline": 0.0})
	for sx: float in [1.0, -1.0]:
		_p(_head, WorldProps.ball(), eye, Vector3(sx * 0.36, 0.10, 0.34), Vector3(0.10, 0.12, 0.09))
		_p(_head, MeshKit.tube(MeshKit.bezier(Vector3(sx * 0.2, -0.22, 0.40), Vector3(sx * 0.55, -0.25, 0.70), Vector3(sx * 0.42, -0.2, 0.98), Vector3(sx * 0.08, -0.2, 1.02), 7), [0.09, 0.09, 0.08, 0.07, 0.06, 0.04, 0.03, 0.01], 7), dark)
		_p(_head, MeshKit.tube(MeshKit.bezier(Vector3(sx * 0.24, 0.30, 0.2), Vector3(sx * 0.6, 0.8, 0.5), Vector3(sx * 1.0, 0.9, 0.3), Vector3(sx * 1.35, 0.6, 0.1), 8), [0.035, 0.03, 0.03, 0.03, 0.03, 0.035, 0.045, 0.055, 0.03], 5), dark)
	for k in 6:
		var sx: float = -1.0 if k < 3 else 1.0
		var leg := Node3D.new()
		leg.position = Vector3(sx * 0.72, 0.85, 0.75 - (k % 3) * 0.85)
		_body.add_child(leg)
		_legs.append(leg)
		_p(leg, MeshKit.tube(PackedVector3Array([Vector3.ZERO, Vector3(sx * 0.55, 0.42, 0), Vector3(sx * 0.95, 0.30, 0), Vector3(sx * 1.15, -0.42, 0.05), Vector3(sx * 1.38, -0.84, 0.12)]), [0.16, 0.15, 0.12, 0.09, 0.03], 7), dark)
		for j in 3:
			_p(leg, MeshKit.gem(4, 0.5, 1.2, 0.2, 0.05), dark, Vector3(sx * (0.98 + j * 0.10), 0.12 - j * 0.28, 0.02), Vector3(0.09, 0.14, 0.09)).rotation.z = -sx * 1.2
	_shape = CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.95
	cap.height = 2.5
	_shape.shape = cap
	_shape.rotation.x = PI * 0.5
	_shape.position = Vector3(0, 1.0, 0.15)
	add_child(_shape)
	_shape2 = CollisionShape3D.new()
	var tail := SphereShape3D.new()
	tail.radius = 0.70
	_shape2.shape = tail
	_shape2.position = Vector3(0, 0.9, -1.55)
	add_child(_shape2)
	_hump = MeshInstance3D.new()
	_hump.mesh = MeshKit.blob(5, 0.22, 1.5, 0.8)
	_hump.material_override = Mats.toon(Color(0.22, 0.20, 0.20), {"outline": 0.015, "grain": 0.5, "grain_scale": 3.0})
	_hump.visible = false
	add_child(_hump)
	_dust = FoeKit.motes(Color(0.60, 0.54, 0.48), 26, 3.4, 0.16, 0.6)
	_dust.one_shot = true
	_dust.explosiveness = 0.95
	add_child(_dust)


func _p(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3 = Vector3.ZERO, scl: Vector3 = Vector3.ONE) -> MeshInstance3D:
	return WorldProps.part(parent, mesh, mat, pos, scl)


## Open to a blade: stuck fast, or on its back.
func open_() -> bool:
	return state == "stuck" or state == "flipped"


func take_hit(from: Node3D, dmg: int) -> void:
	if hp <= 0 or _hurt > 0.0 or state == "under" or state == "knock_under":
		return
	_hurt = 0.28
	if not open_():
		Sfx.play("block", -6.0, 0.7)
		if not _hinted:
			_bump += 1
			if _bump >= 3:
				_hinted = true
				GameState.show_message("Flick: \"Its front is as hard as a door! But its back looks soft.\"")
		return
	hp -= dmg
	_dealt += dmg
	Sfx.play("hit", -3.0, 0.7)
	if hp <= 0:
		remove_from_group("enemy")
		state = "dead"
		collision_layer = 0
		_timer = 1.6
		died.emit()
	elif _dealt >= 4:
		_timer = minf(_timer, 0.3)      # that is as much as it will stand still for


func _burst(at: Vector3, n: float = 1.0) -> void:
	_dust.global_position = at
	_dust.scale_amount_max = 1.5 * n
	_dust.restart()


func _knock() -> void:
	knocks += 1
	Sfx.play("hit", -1.0, 0.42)
	Sfx.play("step_wood", 0.0, 0.5)
	_burst(global_position + global_basis.z * (2.0 if state == "knock" else 0.0) + Vector3(0, 0.1, 0))


func _physics_process(delta: float) -> void:
	if GameState.message_text != "":
		return
	_t += delta
	_hurt = maxf(0.0, _hurt - delta)
	_soft.set_shader_parameter("emission", Color(1.6, 1.2, 0.9) if _hurt > 0.0 and open_() else (Color(0.95, 0.36, 0.08) if open_() else Color(0.10, 0.04, 0.01)))
	var ember: EmberPlayer = get_tree().get_first_node_in_group("player") as EmberPlayer
	if ember == null:
		return
	_timer -= delta
	var to: Vector3 = ember.global_position - global_position
	to.y = 0.0
	var before: float = _timer + delta
	var spread := 0.0
	var stride := 0.0
	var nod := 0.0
	var sink := 0.0
	var roll := 0.0
	match state:
		"wait":
			_face(to, 3.4, delta)
			stride = 0.4
			velocity = velocity.move_toward(Vector3.ZERO, 20.0 * delta)
			if to.length() < 2.4 and _timer < 0.8 and not ember.untouchable() and absf(ember.global_position.y - global_position.y) < 1.6:
				ember.hurt(1, global_position)       # leaning on it is not wise
			if _timer <= 0.0:
				if hp <= MAX_HP * 0.7 and not _dug:
					state = "under"
					_timer = 2.6
					_dug = true
					Sfx.play("stone", -4.0, 0.8)
					_burst(global_position + Vector3(0, 0.2, 0), 2.0)
				else:
					_dug = false
					state = "knock"
					_timer = 1.5
		"knock":
			# it goes on turning after her until the last knock, and then it is too late to change its mind
			velocity = Vector3.ZERO
			if _timer > 0.42:
				_face(to, 2.6, delta)
			for k: float in [1.4, 0.95, 0.5]:
				if before > k and _timer <= k:
					_knock()
			nod = pow(maxf(0.0, sin((1.5 - _timer) * PI / 0.45)), 2.0)
			if _timer <= 0.0:
				state = "run"
				_dealt = 0
				_timer = 2.6
				charges += 1
				_dir = global_basis.z
				Sfx.play("swing", -2.0, 0.45)
		"run":
			velocity = _dir * (13.0 if hp > MAX_HP * 0.6 else 14.5)
			stride = 2.6
			if to.length() < 2.0 and _dir.dot(to.normalized()) > -0.2 and absf(ember.global_position.y - global_position.y) < 1.7:
				# a shield will not stop this: it only makes it kinder
				if not ember.untouchable():
					var side: Vector3 = _dir.cross(Vector3.UP) * (1.0 if _dir.cross(Vector3.UP).dot(to) > 0.0 else -1.0)
					ember.hurt(1, ember.global_position - side)
			if _timer <= 0.0:
				state = "wait"
				_timer = 1.0
		"stuck":
			velocity = Vector3.ZERO
			spread = 1.0
			stride = 1.5
			if _timer <= 0.0:
				state = "wait"
				_timer = 1.3
				velocity = -_dir * 5.0
				Sfx.play("stone", -8.0, 1.4)
		"under":
			sink = 1.0
			var want: Vector3 = to.normalized() * minf(to.length() * 3.0, 7.2 if arena_r > 10.0 else 6.4)
			velocity.x = move_toward(velocity.x, want.x, 22.0 * delta)
			velocity.z = move_toward(velocity.z, want.z, 22.0 * delta)
			if _timer <= 0.0:
				state = "knock_under"
				_timer = 1.25
				velocity = Vector3.ZERO
		"knock_under":
			sink = 1.0
			velocity = Vector3.ZERO
			for k: float in [1.2, 0.85, 0.5]:
				if before > k and _timer <= k:
					_knock()
			_hump.scale = Vector3(1.7, 0.42 + 0.25 * absf(sin(_t * 18.0)), 1.7)
			if _timer <= 0.0:
				state = "flipped"
				_dealt = 0
				_timer = 4.2
				Sfx.play("shatter", -4.0, 0.5)
				_burst(global_position + Vector3(0, 0.3, 0), 2.6)
				if to.length() < 2.3:
					ember.hurt(1, global_position)
		"flipped":
			velocity = Vector3.ZERO
			roll = 1.0
			stride = 2.2
			if _timer <= 0.0:
				state = "wait"
				_timer = 1.3
		"dead":
			velocity = Vector3.ZERO
			roll = 1.0
			_body.position.y += 0.012 * sin(_timer * 40.0) * maxf(0.0, _timer - 0.5)       # its legs going, slower
			if _timer <= 0.35:
				FoeDeath.fall(self, null, "still")
				return
	var under: bool = state == "under" or state == "knock_under"
	_shape.disabled = under
	_shape2.disabled = under
	_hump.visible = under
	if state == "under":
		_hump.scale = Vector3(1.3, 0.55, 1.3)
	if under:
		global_position += velocity * delta
		var off: Vector3 = global_position - arena
		off.y = 0.0
		if off.length() > arena_r:
			off = off.normalized() * arena_r
			global_position = Vector3(arena.x + off.x, global_position.y, arena.z + off.z)
	else:
		velocity.y = -4.0
		move_and_slide()
		if state == "run":
			for i in get_slide_collision_count():
				var c: KinematicCollision3D = get_slide_collision(i)
				if c.get_normal().y < 0.4 and c.get_normal().dot(_dir) < -0.35 and not c.get_collider() is CharacterBody3D:
					state = "stuck"
					_timer = 3.6
					Sfx.play("hit", 0.0, 0.35)
					Sfx.play("stone", -4.0, 1.2)
					_burst(global_position + _dir * 1.8 + Vector3(0, 1.0, 0), 2.0)
					break
	_pose(delta, spread, stride, nod, sink, roll)


func _face(to: Vector3, rate: float, delta: float) -> void:
	if to.length() > 0.1:
		rotation.y = rotate_toward(rotation.y, atan2(to.x, to.z), rate * delta)


func _pose(delta: float, spread: float, stride: float, nod: float, sink: float, roll: float) -> void:
	var k: float = 1.0 - exp(-10.0 * delta)
	for i in 2:
		var sx: float = 1.0 if i == 0 else -1.0
		_shell[i].rotation.y = lerpf(_shell[i].rotation.y, -sx * (0.62 * spread + 0.03 * sin(_t * 3.0)), k)
		_shell[i].rotation.x = lerpf(_shell[i].rotation.x, 0.55 * spread, k)
	for i in 6:
		var ph: float = _t * 11.0 * stride + (i % 3) * 2.1 + (0.0 if i < 3 else PI)
		_legs[i].rotation.y = sin(ph) * 0.35 * minf(stride, 1.0)
		_legs[i].rotation.z = maxf(0.0, cos(ph)) * 0.22 * minf(stride, 1.0) * (1.0 if i >= 3 else -1.0)
	_head.rotation.x = lerpf(_head.rotation.x, nod * 0.9, 1.0 - exp(-22.0 * delta))
	_body.position.y = lerpf(_body.position.y, -2.9 * sink + roll * 2.05, 1.0 - exp(-(16.0 if roll > 0.0 else 7.0) * delta))
	_body.rotation.z = lerpf(_body.rotation.z, PI * roll, 1.0 - exp(-9.0 * delta))
	if state == "stuck":
		_body.rotation.y = sin(_t * 16.0) * 0.05
	else:
		_body.rotation.y = lerpf(_body.rotation.y, 0.0, k)
