class_name Cinderling
extends CharacterBody3D
## A hopping lump of living cinder. Two hits put it out.

signal died

var hp: int = 2
var music_cue := ""
var size := 1.0        # 1 = ordinary; the brute is far bigger
var hop_speed := 3.6
var damage := 1
var sight := 11.0      # how far off it notices her (a sealed room may be wider than that)
var _body: MeshInstance3D
var _mat: ShaderMaterial
var _hop: float = 0.0
var _hurt: float = 0.0
var _bite: float = 0.0
var _rng := RandomNumberGenerator.new()
var _woke := false
var brute: BruteBody = null     # what a brute looks like: it has a body of its own
var _home := Vector3.ZERO      # where it woke: it makes for here when it cannot get at her
var _drive := Vector3.ZERO     # the horizontal push of the hop it is in the middle of
var _from := Vector3.ZERO      # where its last hop started
var _balk := 0                 # hops in a row that got it nowhere
var _side := 1.0
var _hang := 0.0               # seconds stuck in mid-air
var dormant := false           # sitting in its room before she comes in: a coal that only glows (FoeKit.hold)


## Made once and shared: a few lumps, the flames for each, the eyes. (A room's worth of them is put down while the
## place is built, or as she comes near: each its own sculpted rock would cost a frame.)
const LOOKS := 6
static var _rocks: Array[Mesh] = []
static var _tongues: Array = []       # per look: three flame meshes
static var _ball: SphereMesh
static var _m_eye: Material
static var _m_flame: Material


static func _make_looks() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7311
	for i in LOOKS:
		_rocks.append(MeshKit.rock(rng, 0.18))
		var three: Array[Mesh] = []
		for k in 3:
			var tip := Vector3((k - 1) * 0.35, 1.1 + rng.randf() * 0.5, -0.2)
			three.append(MeshKit.tube(MeshKit.bezier(Vector3.ZERO, Vector3(0.1, 0.4, 0), Vector3(-0.1, 0.8, -0.1), tip, 6), MeshKit.taper(7, Vector2(0.22, 0.22), Vector2(0.26, 0.26), 0.3), 6))
		_tongues.append(three)
	_ball = SphereMesh.new()
	_ball.radius = 1.0
	_ball.height = 2.0
	_m_eye = Mats.toon(Color(1.0, 0.8, 0.2), {"emission": Color(3.0, 1.4, 0.2), "outline": 0.0})
	_m_flame = Mats.flame(Color(1.0, 0.25, 0.03), Color(1.0, 0.85, 0.3), 2.2, 0.0)


func _init() -> void:
	add_to_group("enemy")
	collision_mask = 5
	_rng.randomize()
	_mat = Mats.toon(Color(0.20, 0.13, 0.12), {"emission": Color(0.5, 0.12, 0.0), "rim": 0.9, "rim_color": Color(1.0, 0.45, 0.1), "outline": 0.012, "shade_soft": 0.02})
	_body = MeshInstance3D.new()
	if _rocks.is_empty():
		_make_looks()
	var look: int = _rng.randi() % LOOKS
	_body.mesh = _rocks[look]
	_body.material_override = _mat
	_body.scale = Vector3(0.42, 0.36, 0.42)
	_body.position.y = 0.36
	add_child(_body)
	for sx: float in [1.0, -1.0]:
		var e := MeshInstance3D.new()
		e.mesh = _ball
		e.material_override = _m_eye
		e.position = Vector3(sx * 0.36, 0.25, 0.80)
		e.scale = Vector3(0.20, 0.26, 0.12)
		_body.add_child(e)
	for k in 3:
		var f := MeshInstance3D.new()
		f.mesh = (_tongues[look] as Array)[k]
		f.material_override = _m_flame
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
	music_cue = "combat"
	_body.visible = false
	brute = BruteBody.new()
	brute.host = self
	add_child(brute)
	move_child(brute, 0)          # (the shape it collides with stays the last of its children)
	hop_speed = 4.6
	var cs: CollisionShape3D = get_child(get_child_count() - 1) as CollisionShape3D
	(cs.shape as SphereShape3D).radius = 0.36 * size
	cs.position.y = 0.36 * size


func take_hit(from: Node3D, dmg: int) -> void:
	if _hurt > 0.0 or hp <= 0:
		return
	if dormant and from != null and absf(from.global_position.y - global_position.y) > 3.0:
		return          # (from another floor: see FoeKit.take_hit)
	hp -= dmg
	_hurt = 0.3
	dormant = false
	var away: Vector3 = global_position - from.global_position
	away.y = 0.0
	velocity = away.normalized() * 6.5 / size + Vector3(0, 4.0 / size, 0)
	_drive = Vector3.ZERO
	if hp <= 0:
		# (it is mostly struck in the middle of a hop: what it leaves lies on the floor under it, not in the air where it was)
		var at: Vector3 = FoeDeath.floor_under(self, from)
		for i in _rng.randi_range(1, 3):
			var s := Sunstone.new()
			s.value = 1
			get_parent().add_child(s)
			s.global_position = FoeDeath.beside(self, at, 0.6)
		if _rng.randf() < 0.25 * size:
			var h := HeartPickup.new()
			get_parent().add_child(h)
			h.global_position = at
		died.emit()
		_body.rotation.y = 0.0
		FoeDeath.fall(self, from, "tumble" if size < 1.5 else "topple", Color(0.42, 0.38, 0.38))


func _physics_process(delta: float) -> void:
	if GameState.message_text != "":
		return      # the world holds its breath while she reads
	_hurt = maxf(0.0, _hurt - delta)
	_bite = maxf(0.0, _bite - delta)
	var ember: Node3D = get_tree().get_first_node_in_group("player")
	if not _woke:
		_woke = true
		_home = global_position
		_from = global_position
	if global_position.y < _home.y - 25.0:
		# fell out of the world (or down a shaft nobody can follow it into): back to where it woke
		global_position = _home
		velocity = Vector3.ZERO
		_drive = Vector3.ZERO
		_balk = 0
		reset_physics_interpolation()
	if dormant:
		# it settles where it was put and smoulders, breathing slowly, until she is in its room
		if not is_on_floor():          # (once it has come to rest it need not be moved at all)
			velocity = Vector3(0, velocity.y - 18.0 * delta, 0)
			move_and_slide()
		var breath: float = sin(Time.get_ticks_msec() * 0.0021 + _hop * 9.0) * 0.025
		_body.scale = Vector3(0.43 + breath, 0.34 - breath, 0.43 + breath) * size
		_body.position.y = 0.36 * size - 0.02
		_mat.set_shader_parameter("emission", Color(0.38 + breath * 3.0, 0.09, 0.0))
		return
	var perch: Node3D = _perch()
	if perch != null:
		# never rest on her head (or a fellow's back): up there nothing can reach it. Slide off.
		var off: Vector3 = global_position - perch.global_position
		off.y = 0.0
		if off.length() < 0.05:
			off = Vector3(cos(_rng.randf() * TAU), 0.0, sin(_rng.randf() * TAU))
		velocity = off.normalized() * 3.5 + Vector3(0, 2.5, 0)
		_drive = Vector3.ZERO
	elif is_on_floor():
		_drive = Vector3.ZERO
		velocity.x = move_toward(velocity.x, 0.0, 14.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 14.0 * delta)
		_hop -= delta
		if _hop <= 0.0 and ember and _hurt <= 0.0:
			var to: Vector3 = ember.global_position - global_position
			to.y = 0.0
			if to.length() < sight:
				# a hop that got it nowhere, and she is not simply standing in its way: something low
				# or narrow is. Twice running and it tries round one side, then the other; if that
				# goes on for long it gives up and makes for where it woke, and comes at her afresh.
				var touching: bool = to.length() < 0.36 * size + 1.0
				if not touching and Vector2(global_position.x - _from.x, global_position.z - _from.z).length() < 0.3:
					_balk += 1
				else:
					_balk = 0
				_from = global_position
				var dir: Vector3 = to.normalized()
				if _balk >= 8:
					var back: Vector3 = _home - global_position
					back.y = 0.0
					if back.length() > 1.5:
						dir = back.normalized()
					else:
						_balk = 0
				elif _balk >= 2:
					_side = -_side
					dir = dir.rotated(Vector3.UP, _side * deg_to_rad(65.0))
				velocity = dir * hop_speed + Vector3(0, 5.0 + size, 0)
				_drive = dir * hop_speed
				rotation.y = atan2(to.x, to.z)
			_hop = _rng.randf_range(0.7, 1.1) * (1.0 + (size - 1.0) * 0.5)
	else:
		velocity.y -= 18.0 * delta
		# a sill or a step met on the way up must not take the whole hop away: it keeps pressing
		# forward until it lands (a creature in the way does stop it, as before)
		if _drive != Vector3.ZERO and _hurt <= 0.0:
			velocity.x = _drive.x
			velocity.z = _drive.z
	var before: Vector3 = global_position
	move_and_slide()
	for i in get_slide_collision_count():
		if get_slide_collision(i).get_collider() is CharacterBody3D:
			_drive = Vector3.ZERO
	# wedged in the air (between a wall and a pillar, say, on faces too steep to stand on): it would
	# hang there for ever, never hopping, so it kicks itself loose
	if not is_on_floor() and global_position.distance_to(before) < 0.6 * delta:
		_hang += delta
		if _hang > 0.6:
			_hang = 0.0
			var out := Vector3.ZERO
			for i in get_slide_collision_count():
				out += get_slide_collision(i).get_normal()
			out.y = 0.0
			if out.length() < 0.1:
				out = _home - global_position
				out.y = 0.0
			if out.length() < 0.1:
				out = Vector3(cos(_rng.randf() * TAU), 0.0, sin(_rng.randf() * TAU))
			velocity = out.normalized() * 4.0 + Vector3(0, 4.0, 0)
			_drive = Vector3.ZERO
	else:
		_hang = 0.0
	if ember and _bite <= 0.0 and ember.global_position.distance_to(global_position) < 0.36 * size + 0.5:
		# (not through bars, or the leaf of a door)
		var mid: Vector3 = global_position + Vector3(0, 0.36 * size, 0)
		var between := PhysicsRayQueryParameters3D.create(mid, ember.global_position + Vector3(0, 0.5, 0), 5, [get_rid()])
		var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(between)
		if hit.is_empty() or hit["collider"] == ember or hit["collider"] is CharacterBody3D:
			_bite = 0.6
			if ember.has_method("hurt"):
				ember.hurt(damage, global_position)
	# squash and stretch with the hop, flash when struck
	var stretch: float = clampf(velocity.y * 0.03, -0.12, 0.2)
	_body.scale = Vector3(0.42 - stretch * 0.5, 0.36 + stretch, 0.42 - stretch * 0.5) * size
	_body.position.y = 0.36 * size
	_mat.set_shader_parameter("emission", Color(1.5, 0.8, 0.4) if _hurt > 0.0 else Color(0.5, 0.12, 0.0))


## The creature it has come down on top of, if any: Ember, or another of its kind.
func _perch() -> Node3D:
	for i in get_slide_collision_count():
		var c: KinematicCollision3D = get_slide_collision(i)
		if c.get_normal().y > 0.35 and c.get_collider() is CharacterBody3D:
			return c.get_collider() as Node3D
	return null
