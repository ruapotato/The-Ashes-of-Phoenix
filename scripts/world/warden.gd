class_name Warden
extends CharacterBody3D
## The Stillwater Warden: a moss-grown stone guardian with a cold blue heart.
## It lumbers after Ember, rears up (the tell), then brings both arms down. A raised shield turns the
## blow; stepping out of its reach avoids it. It is slow to recover - that is the time to strike.

signal died

const MAX_HP := 8

var hp: int = MAX_HP
var music_cue := ""       # "combat" / "boss": the music played while this one is near and alive
var shockwave := false     # its slam sends a ring across the floor: be in the air when it arrives
var _ring: MeshInstance3D
var _ring_r := -1.0
var _state := "chase"
var _timer := 0.0
var _hurt := 0.0
var _body: Node3D
var _arms: Array[Node3D] = []
var _core_mat: ShaderMaterial
var _t := 0.0
var _core := Color(0.4, 0.85, 1.0)


func _init(stone_col: Color = Color(0.42, 0.50, 0.50), core_col: Color = Color(0.4, 0.85, 1.0)) -> void:
	add_to_group("enemy")
	collision_mask = 5
	_core = core_col
	_core_mat = Mats.toon(core_col, {"emission": core_col * 2.4, "outline": 0.0})
	_body = Node3D.new()
	add_child(_body)
	_build_look(stone_col)
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 1.0
	cap.height = 3.5
	cs.shape = cap
	cs.position.y = 1.75
	add_child(cs)


## What it looks like. (The two arms are turned by the fight; a body of its own - see BossBody - only needs them to be there.)
func _build_look(stone_col: Color) -> void:
	var stone := Mats.toon(stone_col, {"outline": 0.03, "shade_soft": 0.05})
	var dark := Mats.toon(stone_col.darkened(0.35), {"outline": 0.03, "shade_soft": 0.05})
	var moss := Mats.toon(Color(0.26, 0.42, 0.22), {"outline": 0.0})
	_p(_body, MeshKit.round_box(Vector3(2.0, 1.7, 1.3), 0.25, 0.08, 3), stone, Vector3(0, 2.0, 0))
	_p(_body, MeshKit.round_box(Vector3(1.5, 0.9, 1.1), 0.2, 0.08, 4), dark, Vector3(0, 1.0, 0))
	_p(_body, MeshKit.round_box(Vector3(0.9, 0.75, 0.9), 0.2, 0.06, 5), stone, Vector3(0, 3.15, 0.1))
	_p(_body, MeshKit.gem(6, 0.5, 0.9, 0.9, 0.1), _core_mat, Vector3(0, 2.05, 0.62), Vector3(0.7, 0.8, 0.3))
	for sx: float in [1.0, -1.0]:
		_p(_body, MeshKit.gem(4, 0.5, 0.5, 0.5, 0.1), _core_mat, Vector3(sx * 0.2, 3.2, 0.55), Vector3(0.22, 0.14, 0.1))
		_p(_body, MeshKit.blob(11, 0.3, 1.6, 0.4), moss, Vector3(sx * 0.8, 2.85, -0.1), Vector3(0.5, 0.25, 0.5))
		_p(_body, MeshKit.round_box(Vector3(0.6, 0.9, 0.7), 0.15, 0.05, 6), dark, Vector3(sx * 0.5, 0.45, 0))
		var arm := Node3D.new()
		arm.position = Vector3(sx * 1.25, 2.6, 0)
		_body.add_child(arm)
		_arms.append(arm)
		_p(arm, MeshKit.column([[0.2, 0.34, 0.34], [-1.0, 0.30, 0.30], [-1.9, 0.46, 0.46], [-2.2, 0.38, 0.38]], 10), stone)
		_p(arm, MeshKit.round_box(Vector3(0.9, 0.7, 0.9), 0.2, 0.08, 7), dark, Vector3(0, -2.1, 0))


func _bare_arms() -> void:
	for i in 2:
		_arms.append(FoeKit.pivot(_body, Vector3.ZERO))


## What is left of it when it has had enough.
func _go_down(from: Node3D) -> void:
	FoeDeath.fall(self, from, "kneel")


func _p(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3 = Vector3.ZERO, scl: Vector3 = Vector3.ONE) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.scale = scl
	parent.add_child(mi)


func take_hit(from: Node3D, dmg: int) -> void:
	if _hurt > 0.0 or hp <= 0:
		return
	# its stone turns most blows; it only truly feels them while it is recovering from a slam
	hp -= dmg if _state == "recover" else 0
	_hurt = 0.25
	if _state != "recover":
		Sfx.play("block", -8.0, 0.6)
	if hp <= 0:
		died.emit()
		_go_down(from)


func _physics_process(delta: float) -> void:
	if GameState.message_text != "":
		return      # the world holds its breath while she reads
	_t += delta
	_hurt = maxf(0.0, _hurt - delta)
	_core_mat.set_shader_parameter("emission", Color(3.0, 3.0, 3.0) if _hurt > 0.0 else (Color(2.6, 1.2, 0.3) if _state == "recover" else _core * 2.4))
	if hp <= 0:
		return
	var ember: Node3D = get_tree().get_first_node_in_group("player")
	if ember == null:
		return
	var to: Vector3 = ember.global_position - global_position
	to.y = 0.0
	var dist: float = to.length()
	_timer -= delta
	var raise: float = 0.0
	match _state:
		"chase":
			rotation.y = lerp_angle(rotation.y, atan2(to.x, to.z), 1.0 - exp(-3.0 * delta))
			velocity = to.normalized() * 2.4
			if dist < 3.2:
				_state = "windup"
				_timer = 0.9
		"windup":
			velocity = Vector3.ZERO
			raise = 1.0 - _timer / 0.9
			if _timer <= 0.0:
				_state = "slam"
				_timer = 0.15
				Sfx.play("stone", -3.0, 1.6)
				var fwd: Vector3 = global_basis.z
				if dist < 3.8 and fwd.dot(to.normalized()) > 0.25 and ember.has_method("hurt"):
					ember.hurt(1, global_position)
				if shockwave:
					_ring_r = 1.5
		"slam":
			raise = -0.35
			if _timer <= 0.0:
				_state = "recover"
				_timer = 2.0
		"recover":
			raise = -0.35
			velocity = Vector3.ZERO
			if _timer <= 0.0:
				_state = "chase"
	velocity.y = -4.0
	move_and_slide()
	# the shockwave: a low ring racing outward across the floor
	if _ring_r >= 0.0:
		if _ring == null:
			_ring = MeshInstance3D.new()
			_ring.mesh = MeshKit.ring(1.0, 1.0, Vector2(0.10, 0.22), 40)
			_ring.material_override = Mats.toon(_core, {"emission": _core * 3.0, "outline": 0.0})
			_ring.top_level = true
			add_child(_ring)
		var before: float = _ring_r
		_ring_r += 11.0 * delta
		_ring.visible = true
		_ring.global_position = global_position + Vector3(0, 0.15, 0)
		_ring.scale = Vector3(_ring_r, 1.0, _ring_r)
		if dist >= before and dist < _ring_r and (ember as CharacterBody3D).is_on_floor() and ember.has_method("hurt"):
			ember.hurt(1, global_position)
		if _ring_r > 16.0:
			_ring_r = -1.0
			_ring.visible = false
	for i in 2:
		_arms[i].rotation.x = lerpf(_arms[i].rotation.x, -2.6 * raise if raise > 0.0 else 1.2 * -raise * 0.0 - 0.9 * (1.0 if raise < 0.0 else 0.0), 1.0 - exp(-14.0 * delta))
	_body.position.y = sin(_t * 1.6) * 0.04
