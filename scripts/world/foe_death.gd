class_name FoeDeath
extends Node3D
## The end of a foe, for everything that has no death of its own. The foe hands its body over and is gone at once - so
## the doors open, the count is kept, nothing can be struck or be hurt by it, and nobody trips over it - while what it
## looked like is thrown back by the last blow, comes down, and burns to ash.
##   FoeDeath.fall(self, from, "tumble")      in place of queue_free(); `from` is whoever struck it (or null)
## Ways to go:
##   tumble   knocked head over heels, bounces, goes dark, and cracks into clinker     (cinders)
##   flutter  one wing gone, round and round and down, and it burns up on the floor    (moths)
##   gutter   a flame in a draught: leans, leaps, gutters, and a thread of smoke       (wisps)
##   topple   rocks on its foot, goes over like a chimney, breaks where it lies        (stone and iron)
##   keel     thrown on its back, legs going, slower, and still                        (beasts)
##   crumple  knees, then face, then ash                                               (anybody who stood up straight)
##   burst    swells, and goes off                                                     (whatever was mostly air)
##   kneel    down on its knees, the head goes forward, the light goes out            (keepers, who may stop now)
##   shatter  a shiver, and it is potsherds                                            (fired clay)
##   still    it lies as it lay, and lets go                                           (what was in pieces already)
##   drain    pulled up thin like smoke, and what is left runs away along the floor    (shadows)
## It belongs to the place the foe was in, and goes with it. While it lasts it is in the group "falling": the heap of
## ash she can raise (Remains) waits for it to finish, and lies where it came to rest.

const GRAVITY := 17.0
const LASTS := {"tumble": 1.0, "flutter": 1.15, "gutter": 0.85, "topple": 1.25, "keel": 1.25, "crumple": 1.2, "burst": 0.62, "drain": 0.9, "kneel": 1.9, "shatter": 0.46, "still": 0.55}
const BURN := 0.42               # the last of it: how long the ash takes to go

var style := "crumple"
var tall := 1.2
var wide := 0.5
var col := Color(0.55, 0.52, 0.52)
var _t := 0.0
var _long := 1.2
var _vel := Vector3.ZERO
var _way := Vector3.BACK         # the way the blow sent it
var _axis := Vector3.RIGHT       # what it goes over
var _limp: Node3D                # turned about the middle of it, or about its foot
var _skin: Node3D                # the foe's own parts, as they were
var _floor := -INF
var _landed := 0
var _burning := false
var _burn_t := 0.0
var _meshes: Array[MeshInstance3D] = []
var _lights: Array[Light3D] = []
var _glows: Array = []           # [material, its emission]
var _rng := RandomNumberGenerator.new()


## Takes over the body of a foe, and frees the foe.
static func fall(foe: Node3D, from: Node3D, p_style: String, p_col: Color = Color(0.55, 0.52, 0.52)) -> FoeDeath:
	if not foe.is_inside_tree() or foe.is_queued_for_deletion():
		return null
	var d := FoeDeath.new()
	d.style = p_style
	d.col = p_col
	d._long = float(LASTS.get(p_style, 1.2))
	foe.get_parent().add_child(d)
	d.global_transform = Transform3D(Basis.IDENTITY, foe.global_position)
	d._take(foe)
	if from != null and is_instance_valid(from):
		var away: Vector3 = foe.global_position - from.global_position
		away.y = 0.0
		if away.length() > 0.05:
			d._way = away.normalized()
	d._begin()
	for g: StringName in [&"enemy", &"flare_target"]:
		if foe.is_in_group(g):
			foe.remove_from_group(g)
	if foe is CollisionObject3D:
		(foe as CollisionObject3D).collision_layer = 0
	foe.queue_free()
	return d


func _init() -> void:
	add_to_group("falling")
	_rng.randomize()
	_limp = Node3D.new()
	add_child(_limp)
	_skin = Node3D.new()
	_limp.add_child(_skin)


func _take(foe: Node3D) -> void:
	_skin.global_transform = foe.global_transform
	var box := AABB(Vector3.ZERO, Vector3.ZERO)
	var any := false
	for e: Array in Remains.likeness(foe):
		var b: AABB = (e[1] as Transform3D) * (e[0] as Mesh).get_aabb()
		box = box.merge(b) if any else b
		any = true
	tall = clampf(box.end.y, 0.3, 5.0)
	wide = clampf(maxf(box.size.x, box.size.z) * 0.5, 0.2, 2.5)
	for c in foe.get_children():
		if c is CollisionShape3D or c is CPUParticles3D or not c is Node3D or (c as Node3D).top_level or not (c as Node3D).visible:
			continue
		c.reparent(_skin, true)
	for n: Node in _skin.find_children("*", "", true, false):
		if n is MeshInstance3D:
			_meshes.append(n as MeshInstance3D)
			var m := (n as MeshInstance3D).material_override as ShaderMaterial
			if m != null and not _glows.any(func(g: Array) -> bool: return g[0] == m):
				var e: Variant = m.get_shader_parameter("emission")
				if typeof(e) == TYPE_COLOR and not (e as Color).is_equal_approx(Color.BLACK):
					_glows.append([m, e])
		elif n is Light3D:
			_lights.append(n as Light3D)
		elif n is CPUParticles3D:
			(n as CPUParticles3D).emitting = false


## Sets the middle that it turns about, without moving it.
func _hinge(at: Vector3) -> void:
	_limp.position = at
	_skin.global_position -= at


func _begin() -> void:
	_axis = Vector3.UP.cross(_way).normalized()
	_floor = _under(global_position)
	# (materials may be shared by others of its kind: this one dims its own)
	for g: Array in _glows:
		var mine: ShaderMaterial = (g[0] as ShaderMaterial).duplicate() as ShaderMaterial
		for mi in _meshes:
			if mi.material_override == g[0]:
				mi.material_override = mine
		g[0] = mine
	match style:
		"tumble":
			_hinge(Vector3(0, minf(tall, wide * 2.0) * 0.5, 0))
			_vel = _way * _rng.randf_range(4.6, 6.0) + Vector3(0, 4.6, 0)
		"flutter":
			_vel = _way * 3.4 + Vector3(0, 2.6, 0)
		"gutter":
			_vel = _way * 1.6
		"keel":
			_hinge(Vector3(0, minf(tall, wide * 2.0) * 0.45, 0))
			_vel = _way * 3.8 + Vector3(0, 4.2, 0)
		"crumple":
			_vel = _way * 3.2
		"topple":
			# it goes over on the edge of its foot, not through the middle of it
			_hinge(_way * minf(wide, 0.9) * 0.55)
			_vel = _way * 0.8
		"kneel":
			_way = _skin.global_basis.z          # forward, whichever way it was struck
			_way.y = 0.0
			_way = _way.normalized()
			_axis = Vector3.UP.cross(_way).normalized()
		"burst":
			_hinge(Vector3(0, tall * 0.5, 0))
			_vel = _way * 1.4
	Sfx.play("hit", -4.0, 0.55)


func _under(at: Vector3) -> float:
	var q := PhysicsRayQueryParameters3D.create(at + Vector3(0, 0.6, 0), at - Vector3(0, 9.0, 0), 1)
	var skip: Array[RID] = []
	var hit: Dictionary = {}
	for i in 6:
		q.exclude = skip
		hit = get_world_3d().direct_space_state.intersect_ray(q)
		if hit.is_empty():
			return -INF
		if not hit["collider"] is CharacterBody3D:
			return (hit["position"] as Vector3).y
		skip.append((hit["collider"] as CollisionObject3D).get_rid())
	return -INF


## Moves by its own speed: not through walls, and down to the floor. True when it comes to the floor.
func _carry(delta: float, bounce: float, drag: float = 0.0, fall_: float = GRAVITY) -> bool:
	_vel.y -= fall_ * delta
	_vel -= _vel * minf(1.0, drag * delta)
	var step := Vector3(_vel.x, 0, _vel.z) * delta
	if step.length() > 0.0001:
		var from: Vector3 = global_position + Vector3(0, 0.45, 0)
		var q := PhysicsRayQueryParameters3D.create(from, from + step + step.normalized() * minf(wide, 0.7), 1)
		var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(q)
		if not hit.is_empty() and not hit["collider"] is CharacterBody3D:
			var n: Vector3 = hit["normal"]
			n.y = 0.0
			_vel = _vel.bounce(n.normalized()) * 0.35 if n.length() > 0.3 else _vel
			step = Vector3.ZERO
		global_position += step
		_floor = _under(global_position)
	global_position.y += _vel.y * delta
	if _floor != -INF and global_position.y <= _floor and _vel.y <= 0.0:
		global_position.y = _floor
		var hard: bool = _vel.y < -2.0
		_vel = Vector3(_vel.x * 0.55, -_vel.y * bounce if hard else 0.0, _vel.z * 0.55)
		if hard:
			_landed += 1
		return hard
	return false


func _physics_process(delta: float) -> void:
	if GameState.message_text != "" and _t > 0.0 and style != "burst" and not _burning:
		return            # the world holds its breath while she reads
	_t += delta
	var k: float = _t / _long
	match style:
		"tumble":
			if _carry(delta, 0.42):
				Sfx.play("step_stone", -3.0, 1.2 - 0.25 * _landed)
				FoeKit.puff_in(get_parent(), global_position + Vector3(0, 0.1, 0), Color(1.0, 0.55, 0.2), 8, 2.4, 0.1)
			var slow: float = maxf(0.0, 1.0 - k * 0.8)
			_limp.rotate(_axis, 13.0 * delta * slow)
			_dim(1.0 - k)
			if k >= 1.0:
				_shatter()
				return
		"flutter":
			if _landed == 0:
				var a: float = _t * 15.0
				var land: bool = _carry(delta, 0.0, 1.6, 9.0)
				_limp.position = Vector3(cos(a), 0, sin(a)) * 0.22
				_limp.rotation = Vector3(0.7 * sin(a * 0.7), a, 0.9)
				if land:
					Sfx.play("rustle", -7.0, 1.6)
			else:
				_limp.rotation = Vector3(0, _limp.rotation.y, move_toward(_limp.rotation.z, 0.25 * sin(_t * 40.0) * maxf(0.0, 1.0 - k), 0.2))
				_limp.position.y = 0.12
			_dim(1.0 - k)
			if (_landed > 0 and k > 0.62) or k >= 1.0:
				_burn()
		"gutter":
			_carry(delta, 0.0, 1.0, 0.0)
			var lick: float = 1.0 + 0.55 * sin(_t * 41.0) * (1.0 - k)
			_limp.scale = Vector3(1.0 - 0.75 * k, maxf(0.05, (1.0 - k * k) * lick * 1.25), 1.0 - 0.75 * k)
			_limp.rotation = _axis * (0.75 * sin(_t * 17.0) * (1.0 - k) + 0.4)
			_dim((1.0 - k) * (0.6 + 0.6 * absf(sin(_t * 33.0))))
			if fmod(_t, 0.12) < delta:
				_smoke(1)
			if k >= 1.0:
				Sfx.play("flame", -13.0, 2.4)
				_smoke(9)
				queue_free()
		"topple":
			_carry(delta, 0.0, 3.0)
			var rock: float = 0.10 * sin(_t * 15.0) * maxf(0.0, 1.0 - _t * 2.6)
			var over: float = smoothstep(0.0, 1.0, clampf((_t - 0.22) / 0.50, 0.0, 1.0))
			over = over * over
			var after: float = maxf(0.0, _t - 0.72)
			var settle: float = 0.07 * exp(-after * 9.0) * absf(sin(after * 22.0)) if after > 0.0 else 0.0
			_limp.basis = Basis(_axis, rock + (PI * 0.5 - 0.03) * over - settle)
			_dim(1.0 - k * 1.3)
			if _t > 0.72 and _landed < 50:
				_landed = 50
				Sfx.play("stone", 0.0, 1.5)
				Sfx.play("hit", 0.0, 0.35)
				for i in 4:
					FoeKit.puff_in(get_parent(), global_position + _way * tall * (0.2 + i * 0.25) + Vector3(0, 0.15, 0), Color(0.6, 0.57, 0.55), 10, 2.8, 0.30)
			if k >= 0.92:
				_burn()
		"keel":
			if _carry(delta, 0.30):
				Sfx.play("step_wood", -3.0, 0.7)
				FoeKit.puff_in(get_parent(), global_position + Vector3(0, 0.1, 0), col, 8, 2.0, 0.16)
			var flip: float = smoothstep(0.0, 0.36, k) * PI
			var kick: float = 0.20 * sin(_t * 27.0) * maxf(0.0, 0.85 - k) * (1.0 if k > 0.36 else 0.0)
			_limp.basis = Basis(_axis, flip) * Basis(Vector3.UP, kick) * Basis(_way, kick)
			_dim(1.0 - k)
			if k >= 0.95:
				_burn()
		"crumple":
			_carry(delta, 0.0, 4.0)
			# back on its heels, down on its knees, and then all the way
			var back: float = sin(clampf(_t / 0.26, 0.0, 1.0) * PI) * 0.26
			var knees: float = smoothstep(0.16, 0.42, _t)
			var down: float = pow(smoothstep(0.42, 0.78, _t), 1.6)
			_limp.basis = Basis(_axis, back + 0.10 * knees * (1.0 - down) + (PI * 0.5 - 0.05) * down)
			_limp.position.y = -0.24 * tall * knees * (1.0 - down) + 0.18 * wide * down
			if down >= 1.0 and _landed < 50:
				_landed = 50
				Sfx.play("rustle", -2.0, 0.55)
				Sfx.play("hit", -7.0, 0.5)
				FoeKit.puff_in(get_parent(), global_position + _way * tall * 0.5 + Vector3(0, 0.15, 0), Color(0.6, 0.57, 0.56), 16, 2.2, 0.26)
			_dim(1.0 - k)
			if k >= 0.85:
				_burn()
		"kneel":
			_carry(delta, 0.0, 6.0)
			var stagger: float = sin(clampf(_t / 0.4, 0.0, 1.0) * PI) * 0.12
			var go_down: float = smoothstep(0.30, 0.75, _t)
			var bow: float = smoothstep(0.70, 1.35, _t)
			_limp.basis = Basis(_axis, -stagger + 0.10 * go_down + 0.34 * bow)
			_limp.position = Vector3(0, -0.20 * tall * go_down, 0) - _way * 0.10 * tall * bow
			if go_down >= 1.0 and _landed < 50:
				_landed = 50
				Sfx.play("stone", -1.0, 1.3)
				Sfx.play("hit", -2.0, 0.35)
				for i in 5:
					FoeKit.puff_in(get_parent(), global_position + Vector3(cos(i * 1.26), 0.1, sin(i * 1.26)) * wide, Color(0.6, 0.57, 0.55), 9, 2.4, 0.3)
			_dim(1.0 - smoothstep(0.9, 1.7, _t))
			if k >= 0.95:
				_burn()
		"shatter":
			_limp.position = Vector3(_rng.randf_range(-1, 1), 0, _rng.randf_range(-1, 1)) * 0.035
			_dim(1.0 + 1.6 * k)
			if k >= 1.0:
				if Pot._shards.is_empty():
					Pot._build_shards()
				for i in 3:
					WorldBreak.burst(get_parent(), global_position + Vector3(0, tall * (0.08 + 0.26 * i), 0), Basis(Vector3.UP, i * 1.3) * Basis.from_scale(Vector3.ONE * wide * [1.0, 1.5, 0.9][i]), Pot._shards, Pot._shard_mat, global_position - _way, col, {"speed": 3.0 + i * 0.5, "up": 3.0 + i, "hold": 0.9, "floor": -tall * (0.08 + 0.26 * i), "dust": 1.0})
				Sfx.play("shatter", 0.0, 0.62)
				Sfx.play("stone", -3.0, 2.2)
				Sfx.play("flame", -5.0, 0.8)
				FoeKit.puff_in(get_parent(), global_position + Vector3(0, tall * 0.5, 0), Color(1.0, 0.6, 0.2), 34, 5.0, 0.16)
				queue_free()
		"still":
			_limp.position.y = 0.012 * sin(_t * 70.0) * (1.0 - k)
			_dim(1.0 - k)
			if k >= 1.0:
				_burn()
		"burst":
			_carry(delta, 0.0, 2.0, 1.0)
			var swell: float = 1.0 + 0.42 * smoothstep(0.0, 0.8, k) + 0.05 * sin(_t * 60.0) * k
			_limp.scale = Vector3(swell, 1.0 + (swell - 1.0) * 0.6, swell)
			_dim(1.0 + k)
			if k >= 1.0:
				Sfx.play("pop", 0.0, 0.7)
				Sfx.play("splash", -9.0, 1.4)
				FoeKit.puff_in(get_parent(), global_position + Vector3(0, tall * 0.5, 0), col, 46, 6.5, 0.2)
				FoeKit.puff_in(get_parent(), global_position + Vector3(0, tall * 0.5, 0), col.lightened(0.4), 20, 3.0, 0.34)
				queue_free()
		"drain":
			var up: float = smoothstep(0.0, 0.55, k)
			var out: float = smoothstep(0.5, 1.0, k)
			_limp.scale = Vector3(1.0 - 0.7 * up + 1.8 * out, maxf(0.03, (1.0 + 1.0 * up) * (1.0 - out)), 1.0 - 0.7 * up + 1.8 * out)
			_limp.rotation.y += delta * 9.0 * up
			if k >= 0.72:
				_burn()
	if _burning:
		_burn_t += delta
		var h: float = 1.0 - _burn_t / BURN
		for m in _meshes:
			if is_instance_valid(m):
				m.set_instance_shader_parameter("hold", clampf(h, 0.0, 1.0))
		_dim(h)
		if h <= 0.0:
			queue_free()


func _dim(k: float) -> void:
	k = maxf(0.0, k)
	for l in _lights:
		if is_instance_valid(l):
			if not l.has_meta("was"):
				l.set_meta("was", l.light_energy)
			l.light_energy = float(l.get_meta("was")) * k
	if not _burning:
		for g: Array in _glows:
			(g[0] as ShaderMaterial).set_shader_parameter("emission", (g[1] as Color) * k)


## What is left of it catches, and is ash, and blows away along the floor.
func _burn() -> void:
	if _burning:
		return
	_burning = true
	Sfx.play("rustle", -8.0, 1.1)
	if _ash == null:
		_ash = ShaderMaterial.new()
		_ash.shader = load("res://shaders/foe_ash.gdshader")
	for m in _meshes:
		if is_instance_valid(m):
			m.material_override = _ash
			m.set_instance_shader_parameter("hold", 1.0)
	var mid: Vector3 = _middle()
	var p: CPUParticles3D = FoeKit.motes(Color(0.66, 0.65, 0.68), clampi(int(wide * tall * 34.0), 14, 60), 1.5, 0.14, 0.9)
	p.one_shot = true
	p.explosiveness = 0.92
	p.direction = (_way + Vector3(0, 0.8, 0)).normalized()
	p.emission_sphere_radius = clampf(wide * 0.8, 0.2, 1.2)
	get_parent().add_child(p)
	p.global_position = mid
	p.finished.connect(p.queue_free)
	p.emitting = true


## The floor under it, for the heap of ash it leaves; INF while it has none under it.
func lies() -> Vector3:
	if _floor == -INF:
		return Vector3.INF
	var at: Vector3 = _middle()
	return Vector3(at.x, _floor, at.z)


## Where the most of it is lying.
func _middle() -> Vector3:
	return _limp.global_transform * (_limp.global_transform.affine_inverse() * _skin.global_position) + (_limp.global_basis.orthonormalized() * Vector3(0, tall * 0.5, 0) if style in ["topple", "crumple"] else Vector3(0, 0.2, 0))


func _smoke(n: int) -> void:
	FoeKit.puff_in(get_parent(), global_position + Vector3(0, tall * 0.4, 0), Color(0.5, 0.5, 0.56), n, 1.0, 0.24)


static var _ash: ShaderMaterial
static var _clinker: Array = []

func _shatter() -> void:
	if _clinker.is_empty():
		for i in 7:
			var a: float = TAU * i / 7.0
			_clinker.append([MeshKit.blob(90 + i, 0.40, 2.0), Vector3(cos(a), 0.4 + 0.5 * (i % 3), sin(a))])
	var s: float = clampf(wide, 0.2, 1.2)
	var bits: Array = []
	for e: Array in _clinker:
		bits.append([e[0], (e[1] as Vector3) * 0.8])
	var hot := Mats.toon(Color(0.17, 0.12, 0.12), {"emission": Color(0.22, 0.05, 0.0), "outline": 0.0, "rim": 0.5, "rim_color": Color(1.0, 0.4, 0.1)})
	WorldBreak.burst(get_parent(), global_position, Basis.from_scale(Vector3.ONE * s * 0.42), bits, hot, global_position - _way, Color(0.42, 0.38, 0.38), {"speed": 2.4, "up": 2.8, "hold": 0.7, "dust": 0.8})
	Sfx.play("shatter", -8.0, 0.6)
	Sfx.play("flame", -14.0, 2.0)
	queue_free()
