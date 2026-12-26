class_name FoeHuffer
extends FoeKit
## A huffer: a leather bellows that got away from its smithy. It bobs in the air just out of reach, fills
## itself till the seams creak, and blows - and what it blows is grit and a wind nobody can run against.
## Near an edge that is the whole of its plan. A raised shield turns the grit and holds her ground, step by
## step, right up to it; when it is out of breath it sags down to the floor, and that is the moment. Or hit
## it while it is full.

const RANGE := 9.0
const GRIT := 5.5            # within this the grit stings; beyond, there is only the wind
const PUSH := 7.0            # metres a second

var hover := 1.35            # how high it floats over whatever is under it
var _bag: Node3D
var _folds: Array[Node3D] = []
var _boards: Array[Node3D] = []       # above, below
var _nozzle: Node3D
var _fins: Array[Node3D] = []
var _tail: Array[Node3D] = []
var _lids: Array[Node3D] = []
var _full := 0.35            # how much breath is in it
var _wind: CPUParticles3D
var _suck: CPUParticles3D
var _stung := false
var _level := 0.0
var _seen := 0.0


func _init() -> void:
	super()
	hp = 4
	notice = 14.0
	leash = 24.0
	stones = Vector2i(2, 4)
	five_chance = 0.4
	var hide_ := Color(0.72, 0.46, 0.24)
	var worn := Color(0.88, 0.66, 0.40)
	var seam := Color(0.36, 0.20, 0.13)
	var brass := Color(0.90, 0.68, 0.30)
	_bag = pivot(body, Vector3(0, 0.55, 0))
	# the bag is five leather rings that open and close on each other like a concertina
	for k in 5:
		var f: Node3D = pivot(_bag, Vector3(0, 0, -0.44 + k * 0.22))
		part(f, shape("huffer_fold_%d" % k, func() -> Array:
			var r: float = [0.32, 0.47, 0.53, 0.48, 0.34][k]
			var prof: Array = [[-0.16, r * 0.80, r * 0.80], [-0.06, r * 0.97, r * 0.97], [0.0, r * 1.04, r * 1.04], [0.06, r * 0.97, r * 0.97], [0.16, r * 0.80, r * 0.80]]
			if k == 0:
				prof = [[-0.30, 0.05, 0.05], [-0.25, 0.17, 0.17]] + prof
			var b: Array = [bit(MeshKit.column(prof, 18), Vector3.ZERO, Vector3.ONE, Vector3(PI * 0.5, 0, 0), hide_.lerp(worn, 0.25 * (k % 2)), worn)]
			b.append(bit(MeshKit.ring(r * 1.045, r * 1.045, Vector2(0.022, 0.018), 22, 5), Vector3.ZERO, Vector3.ONE, Vector3(PI * 0.5, 0, 0), seam))
			for i in 12:    # stitches
				var a: float = TAU * (i + 0.5 * (k % 2)) / 12.0
				var p := Vector3(sin(a) * r * 1.03, cos(a) * r * 1.03, 0)
				b.append(stick(p + Vector3(0, 0, -0.05), p + Vector3(0, 0, 0.05), 0.012, 0.012, Color(0.93, 0.84, 0.66), Vector3(sin(a), cos(a), 0) * 0.018, 4))
			if k == 1:      # a patch
				b.append(lump(Vector3(0.33, 0.33, 0.03), Vector3(0.15, 0.15, 0.10), Color(0.40, 0.46, 0.36), Color(0.34, 0.38, 0.32), 0.1))
			if k == 3:
				b.append(lump(Vector3(-0.36, -0.22, 0.0), Vector3(0.12, 0.15, 0.10), Color(0.62, 0.26, 0.18), Color(0.5, 0.2, 0.15), 0.1))
			return b), skin)
		_folds.append(f)
	# two boards, above and below, as a bellows has, with the handles behind
	for sy: float in [1.0, -1.0]:
		var board: Node3D = pivot(_bag, Vector3(0, sy * 0.4, 0.42))
		part(board, shape("huffer_board_%d" % int(sy), func() -> Array:
			var wood := Color(0.50, 0.33, 0.20)
			var b: Array = []
			for i in 5:        # planks, cut to a teardrop
				var x: float = (i - 2) * 0.135
				var z0: float = -0.98 + absf(x) * 0.75
				var z1: float = 0.10 - absf(x) * 1.1
				b.append(bit(MeshKit.round_box(Vector3(0.130, 0.07, z1 - z0), 0.025, 0.012, 80 + i), Vector3(x, 0, (z0 + z1) * 0.5), Vector3.ONE, Vector3.ZERO, wood.lerp(Color(0.66, 0.47, 0.29), 0.5 * (i % 2))))
			b.append(stick(Vector3(0, 0, -0.92), Vector3(0, sy * 0.05, -1.38), 0.050, 0.060, wood.darkened(0.2), Vector3(0, sy * 0.03, 0), 8, Color(0.66, 0.47, 0.29)))
			b.append(lump(Vector3(0, sy * 0.05, -1.40), Vector3.ONE * 0.080, Color(0.66, 0.47, 0.29)))
			for z: float in [-0.22, -0.72]:
				b.append(bit(MeshKit.round_box(Vector3(0.56, 0.035, 0.07), 0.012, 0.008, 5), Vector3(0, sy * 0.045, z), Vector3.ONE, Vector3.ZERO, Color(0.36, 0.34, 0.38)))
				for i in 3:
					b.append(lump(Vector3((i - 1) * 0.21, sy * 0.068, z), Vector3(0.028, 0.018, 0.028), brass))
			return b), skin)
		_boards.append(board)
	var face: Node3D = pivot(_folds[4], Vector3(0, 0, 0.10))
	part(face, shape("huffer_face", func() -> Array:
		var b: Array = [bit(MeshKit.column([[0.0, 0.31, 0.31], [0.08, 0.27, 0.27], [0.14, 0.17, 0.17]], 18), Vector3.ZERO, Vector3.ONE, Vector3(PI * 0.5, 0, 0), hide_, worn)]
		for sx: float in [1.0, -1.0]:
			b.append(blade(Vector3(sx * 0.03, 0.20, 0.14), Vector3(sx * 0.27, 0.30, 0.04), 0.05, seam, seam, Vector3(0, 0.03, 0.02), Vector3.UP, 0.03))      # brows
		return b), skin)
	var white := Mats.toon(Color(1.0, 0.96, 0.84), {"outline": 0.008, "emission": Color(0.16, 0.14, 0.1)})
	var black := Mats.toon(Color(0.07, 0.04, 0.04), {"outline": 0.0})
	for sx: float in [1.0, -1.0]:
		var e: Node3D = pivot(face, Vector3(sx * 0.155, 0.135, 0.10))
		part(e, WorldProps.ball(), white, Vector3.ZERO, Vector3(0.075, 0.080, 0.055))
		part(e, WorldProps.ball(), black, Vector3(-sx * 0.015, -0.01, 0.046), Vector3(0.028, 0.034, 0.016))
		var lid: Node3D = pivot(e, Vector3.ZERO)
		part(lid, shape("huffer_lid", func() -> Array: return [lump(Vector3(0, 0.05, 0.008), Vector3(0.088, 0.058, 0.070), hide_, hide_.darkened(0.2))]), skin)
		_lids.append(lid)
		var fin: Node3D = pivot(_folds[2], Vector3(sx * 0.50, 0.05, 0))
		part(fin, shape("huffer_fin_%d" % int(sx), func() -> Array:
			var b: Array = []
			for i in 4:
				var z: float = 0.16 - i * 0.13
				b.append(blade(Vector3(0, 0, z * 0.5), Vector3(sx * (0.50 - 0.05 * i), 0.05, z - 0.12), 0.10, worn, hide_.darkened(0.25), Vector3(0, 0.06, 0), Vector3(0, 0, 1), 0.012, 0.6))
				b.append(stick(Vector3(0, 0.01, z * 0.5), Vector3(sx * (0.50 - 0.05 * i), 0.06, z - 0.12), 0.018, 0.008, seam, Vector3(0, 0.06, 0), 5))
			return b), skin)
		_fins.append(fin)
	_nozzle = pivot(face, Vector3(0, -0.06, 0.12))
	part(_nozzle, shape("huffer_nozzle", func() -> Array:
		return [bit(MeshKit.column([[0.0, 0.13, 0.13], [0.10, 0.095, 0.095], [0.30, 0.062, 0.062], [0.46, 0.050, 0.050], [0.52, 0.075, 0.075], [0.545, 0.070, 0.070]], 14), Vector3.ZERO, Vector3.ONE, Vector3(PI * 0.5, 0, 0), brass.darkened(0.25), brass),
			lump(Vector3(0, 0, 0.542), Vector3(0.054, 0.054, 0.014), Color(0.05, 0.03, 0.03)), bit(MeshKit.ring(0.115, 0.115, Vector2(0.02, 0.022), 16, 5), Vector3(0, 0, 0.09), Vector3.ONE, Vector3(PI * 0.5, 0, 0), brass)]), skin)
	# a string of rag ends for a tail
	var at: Node3D = pivot(_folds[0], Vector3(0, 0, -0.27))
	for k in 4:
		part(at, shape("huffer_tail_%d" % k, func() -> Array:
			var b: Array = [stick(Vector3.ZERO, Vector3(0, 0, -0.28), 0.018, 0.015, Color(0.80, 0.68, 0.46), Vector3(0, -0.02, 0), 5)]
			var c: Color = [Color(0.72, 0.24, 0.16), Color(0.30, 0.44, 0.46), Color(0.84, 0.62, 0.24), Color(0.55, 0.30, 0.42)][k]
			for sx: float in [1.0, -1.0]:
				b.append(blade(Vector3(0, 0, -0.16), Vector3(sx * 0.18, 0.02, -0.16 - 0.05), 0.07, c, c.darkened(0.2), Vector3(0, 0.02, 0), Vector3(0, 0, 1), 0.012, 0.75))
			return b), skin)
		_tail.append(at)
		at = pivot(at, Vector3(0, 0, -0.27))
	_wind = motes(Color(0.86, 0.72, 0.52), 90, 13.0, 0.13, 0.7)
	_wind.direction = Vector3(0, 0.0, 1)
	_wind.spread = 13.0
	_wind.initial_velocity_min = 9.0
	_wind.initial_velocity_max = 15.0
	_wind.damping_min = 0.0
	_wind.damping_max = 2.0
	_wind.emission_sphere_radius = 0.08
	_wind.position = Vector3(0, 0, 0.56)
	_nozzle.add_child(_wind)
	_suck = motes(Color(0.92, 0.84, 0.70), 36, 1.0, 0.08, 0.5)
	_suck.direction = Vector3(0, 0, -1)
	_suck.spread = 8.0
	_suck.gravity = Vector3.ZERO
	_suck.initial_velocity_min = 4.0
	_suck.initial_velocity_max = 5.0
	_suck.damping_min = 0.0
	_suck.damping_max = 0.0
	_suck.emission_sphere_radius = 0.45
	_suck.position = Vector3(0, 0, 2.6)
	_nozzle.add_child(_suck)
	collider(ball_shape(0.55), Vector3(0, 0.55, 0))


func settle() -> void:
	_level = global_position.y + hover
	global_position.y = _level
	reset_physics_interpolation()


func full() -> bool:
	return state == "breathe" and st > 0.35


## Full to bursting, a blow lets twice as much out of it.
func armour(_from: Node3D, dmg: int) -> int:
	return dmg * 2 if full() else dmg


func felt(from: Node3D, _dmg: int) -> void:
	Sfx.play("pop", -2.0, 0.4)
	shove(from, 5.0, 1.0)
	if full():
		Sfx.play("wisp", -3.0, 1.8)
		go("spent")


func think(delta: float, ember: EmberPlayer, to: Vector3, dist: float) -> void:
	# it holds its height over the ground below it - or, over a drop, over where the ground was
	var hit: Dictionary = floor_at(global_position, 0.6, 5.0)
	var low: float = 0.12 if state == "spent" else hover
	if not hit.is_empty():
		_level = (hit["position"] as Vector3).y + low
	elif state != "spent" and state != "idle":
		_level = maxf(_level, ember.global_position.y + 0.4)
	var goal := Vector3.ZERO
	var pace := 2.6
	var aim: Vector3 = to
	_wind.emitting = false
	_suck.emitting = false
	match state:
		"idle":
			_full = near_to(_full, 0.35 + 0.1 * sin(t * 1.3), 3.0, delta)
			goal = home + Vector3(sin(t * 0.4) * 1.6, 0, cos(t * 0.33) * 1.6) - global_position
			pace = 0.9
			aim = goal
			if wants(ember, dist) and absf(ember.global_position.y - global_position.y) < 4.0:
				go("near")
				Sfx.play("wisp", -10.0, 1.3)
		"near":
			_full = near_to(_full, 0.3, 4.0, delta)
			if not wants(ember, dist, true):
				go("idle")
			else:
				goal = to.normalized() * (dist - 5.2)
				if st > 0.9 and dist < 7.0 and in_front(to, 0.9):
					go("breathe")
					Sfx.play("wisp", -5.0, 0.7)
		"breathe":
			_full = near_to(_full, 1.0, 3.2, delta)
			_suck.emitting = true
			if st > 1.15:
				go("blow")
				_stung = false
				_seen = 0.0
				Sfx.play("flare", -3.0, 0.7)
		"blow":
			_full = lerpf(1.0, 0.0, minf(st / 1.7, 1.0))
			_wind.emitting = true
			_blow(ember, to, dist, delta)
			_seen += delta
			if _seen > 0.45:
				_seen = 0.0
				Sfx.play("wisp", -8.0, 1.7)
			if st > 1.7:
				go("spent")
		"spent":
			_full = near_to(_full, 0.0, 8.0, delta)
			if st > 2.4:
				go("near")
	goal.y = 0.0
	var want: Vector3 = goal.limit_length(1.0) * pace
	if state == "blow":
		want = -global_basis.z * 0.9          # it kicks
	velocity.x = move_toward(velocity.x, want.x, 7.0 * delta)
	velocity.z = move_toward(velocity.z, want.z, 7.0 * delta)
	velocity.y = clampf((_level + sin(t * 2.1) * 0.09 - global_position.y) * 5.0, -3.2, 3.2)
	move_and_slide()
	turn(aim, 0.55 if state == "blow" else 3.2, delta)


func _blow(ember: EmberPlayer, to: Vector3, dist: float, delta: float) -> void:
	if dist > RANGE or absf(ember.global_position.y + 0.9 - global_position.y - 0.5) > 2.4 or not in_front(to, 0.90) or ember._ash > 0.0 or ember.frozen:
		return
	# no wind through a wall
	var q := PhysicsRayQueryParameters3D.create(global_position + Vector3(0, 0.55, 0), ember.global_position + Vector3(0, 0.9, 0), 1)
	q.exclude = [get_rid(), ember.get_rid()]
	if not get_world_3d().direct_space_state.intersect_ray(q).is_empty():
		return
	var braced: bool = ember.guarding and ember.global_basis.z.dot(-to.normalized()) > 0.3
	if braced:
		if not _stung and dist < GRIT:
			_stung = true
			Sfx.play("block", -9.0, 1.4)
		return
	if not ember.is_mounted():
		carry(ember, global_basis.z * PUSH * (1.0 - 0.45 * dist / RANGE) * delta)
	if dist < GRIT and not _stung and st > 0.12:
		if strike(ember, global_position) != "":
			_stung = true


func pose(delta: float) -> void:
	var f: float = _full
	var creak: float = sin(t * 34.0) * 0.012 * smoothstep(0.75, 1.0, f)
	# full, the folds stand apart and swell; empty, they lie on each other
	for k in 5:
		_folds[k].position.z = (k - 2) * lerpf(0.115, 0.285, f)
		var s: float = lerpf(0.86, 1.24, f) + creak * (1.0 + k * 0.2)
		_folds[k].scale = Vector3(s, s, lerpf(0.72, 1.35, f))
		_folds[k].rotation.z = sin(t * 1.4 + k * 0.5) * 0.03
		if state == "spent":
			_folds[k].position.y = near_to(_folds[k].position.y, -0.05 * absf(k - 2.0), 5.0, delta)
		else:
			_folds[k].position.y = near_to(_folds[k].position.y, 0.0, 8.0, delta)
	# the boards ride on the bag, and gape at the handle end as it fills
	for i in 2:
		var sy: float = 1.0 if i == 0 else -1.0
		_boards[i].position = Vector3(0, sy * lerpf(0.33, 0.50, f), lerpf(0.34, 0.60, f))
		_boards[i].rotation.x = sy * lerpf(-0.02, 0.20, f)
	var nod := 0.0
	var lid := 0.35
	var fin: float = sin(t * 9.0) * 0.45
	var nose := 1.0
	match state:
		"breathe":
			nod = -0.30 * smoothstep(0.0, 1.0, st)
			lid = 0.0
			nose = 1.25
			fin = 0.7
		"blow":
			nod = 0.05
			lid = 0.75
			nose = 1.45 + sin(t * 50.0) * 0.06
			fin = -0.5 + sin(t * 40.0) * 0.08
		"spent":
			nod = 0.38 + sin(t * 8.0) * 0.05       # panting
			lid = 0.62
			nose = 0.85 + 0.12 * sin(t * 8.0)
			fin = -0.9 + sin(t * 8.0) * 0.1
	body.rotation.x = near_to(body.rotation.x, nod, 8.0, delta)
	body.rotation.z = sin(t * 1.7) * 0.06 + (sin(t * 45.0) * 0.22 if _hurt > 0.0 else 0.0)
	_nozzle.scale = Vector3(nose, nose, lerpf(_nozzle.scale.z, 1.2 if state == "blow" else 1.0, 0.2))
	for i in 2:
		var sx: float = 1.0 if i == 0 else -1.0
		_fins[i].rotation.z = near_to(_fins[i].rotation.z, sx * fin, 24.0, delta)
		_lids[i].rotation.x = near_to(_lids[i].rotation.x, lerpf(-0.9, 0.3, 1.0 if fmod(t, 3.3) < 0.1 else lid), 18.0, delta)
	for k in _tail.size():
		_tail[k].rotation.x = -0.28 + sin(t * 3.0 - k * 0.9) * 0.18 - (0.25 if state == "spent" else 0.0)
		_tail[k].rotation.y = sin(t * 2.3 - k * 0.8) * 0.28


func die() -> void:
	_wind.emitting = false
	_suck.emitting = false
	Sfx.play("wisp", 0.0, 2.2)
	super()
	velocity = Vector3(rng.randf_range(-2, 2), 3.0, rng.randf_range(-2, 2))


## Everything left in it comes out at once, and it goes round and round the way they do.
func die_pose(k: float) -> void:
	var d: float = get_physics_process_delta_time()
	var a: float = k * 17.0
	global_position += Vector3(cos(a) * 5.0, 3.2 * (1.0 - k * 1.3), sin(a) * 5.0) * d * (1.0 - k * 0.4)
	rotation.y -= 17.0 / 0.75 * d
	body.rotation.x = sin(a * 1.7) * 0.7
	for i in 5:
		_folds[i].position.z = (i - 2) * lerpf(0.2, 0.06, k)
	body.scale = Vector3.ONE * (1.0 - k * 0.75)
