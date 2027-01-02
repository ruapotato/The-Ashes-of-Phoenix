class_name ShoreFoeLodger
extends FoeKit
## A lodger: a crab that has moved into somebody's bucket (or boot, or kettle, or a good stoneware jar) and defends it
## as if it had paid for it. From a little way off it is just a bucket. It goes sideways, holds its big claw up in
## front of it like a door, and snatches. The door is shut to a sword, and whatever comes at it from the side or behind
## only rings on the bucket (a shield just sends it scuttling back). But a bucket is no good against a blow from above:
## come down on it with a jump strike and it goes over on its lid, legs in the air, and can be cut.

var kind: int
var _shell: Node3D
var _crab: Node3D
var _claw: Node3D
var _nip: Node3D
var _legs: Array[Node3D] = []
var _eyes: Array[Node3D] = []
var _tuck := 1.0                 # 1 = all indoors
var _tip := 0.0
var _go := 0.0
var _wait := 0.0
var _struck_her := false


func _init(p_kind: int = 0) -> void:
	super()
	kind = p_kind % 4
	hp = 3
	notice = 5.5
	leash = 15.0
	stones = Vector2i(2, 4)
	five_chance = 0.35
	var red := Color(0.90, 0.40, 0.24)
	var dark := Color(0.60, 0.20, 0.17)
	var cream := Color(0.98, 0.82, 0.62)
	skin = Mats.toon(Color.WHITE, {"outline": 0.013, "rim": 0.4, "spec": 0.35, "shade_soft": 0.09, "double_sided": true})
	_shell = pivot(body, Vector3(0, 0.14, -0.10))
	part(_shell, shape("lodger_home_%d" % kind, func() -> Array: return _home()), skin)
	_crab = pivot(body, Vector3(0, 0.22, 0.05))
	part(_crab, shape("lodger_crab", func() -> Array:
		return [lump(Vector3(0, 0, 0.06), Vector3(0.24, 0.13, 0.20), red, dark, 0.06, 3), lump(Vector3(0, -0.05, 0.18), Vector3(0.15, 0.07, 0.09), cream),
			stick(Vector3(0.05, 0.0, 0.25), Vector3(0.18, 0.16, 0.52), 0.012, 0.004, dark, Vector3(0, 0.08, 0), 4), stick(Vector3(-0.05, 0.0, 0.25), Vector3(-0.20, 0.13, 0.50), 0.012, 0.004, dark, Vector3(0, 0.08, 0), 4)]), skin)
	for sx: float in [-1.0, 1.0]:
		var e: Node3D = pivot(_crab, Vector3(sx * 0.09, 0.06, 0.18))
		part(e, shape("lodger_eye_%d" % int(sx), func() -> Array: return [stick(Vector3.ZERO, Vector3(sx * 0.05, 0.20, 0.03), 0.022, 0.018, red, Vector3.ZERO, 5), lump(Vector3(sx * 0.05, 0.225, 0.035), Vector3.ONE * 0.042, Color(0.08, 0.06, 0.09)), lump(Vector3(sx * 0.05 + 0.012, 0.24, 0.068), Vector3.ONE * 0.012, Color.WHITE)], 0.0), skin)
		_eyes.append(e)
		for k in 3:
			var l: Node3D = pivot(_crab, Vector3(sx * 0.19, -0.02, 0.12 - k * 0.12))
			l.rotation.y = -sx * [0.45, 0.0, -0.45][k]
			part(l, shape("lodger_leg_%d" % int(sx), func() -> Array: return [stick(Vector3.ZERO, Vector3(sx * 0.24, 0.13, 0), 0.036, 0.030, red, Vector3.ZERO, 6), stick(Vector3(sx * 0.24, 0.13, 0), Vector3(sx * 0.40, -0.19, 0.02), 0.030, 0.007, red, Vector3(sx * 0.04, 0.02, 0), 6, dark)]), skin)
			_legs.append(l)
	_claw = pivot(_crab, Vector3(-0.17, 0.02, 0.20))
	part(_claw, shape("lodger_arm", func() -> Array: return [stick(Vector3.ZERO, Vector3(-0.10, 0.03, 0.18), 0.05, 0.045, red, Vector3(-0.04, 0.03, 0), 7),
		lump(Vector3(0.02, 0.10, 0.27), Vector3(0.20, 0.19, 0.085), red, cream, 0.08, 9), blade(Vector3(0.10, 0.18, 0.28), Vector3(-0.03, 0.44, 0.30), 0.085, red, cream, Vector3(0.08, 0.03, 0), Vector3.RIGHT, 0.045, 0.3)]), skin)
	_nip = pivot(_claw, Vector3(-0.10, 0.17, 0.28))
	part(_nip, shape("lodger_nip", func() -> Array: return [blade(Vector3.ZERO, Vector3(0.05, 0.27, 0.02), 0.06, red, cream, Vector3(-0.08, 0.02, 0), Vector3.RIGHT, 0.04, 0.3)]), skin)
	var small: Node3D = pivot(_crab, Vector3(0.18, 0.0, 0.20))
	part(small, shape("lodger_small", func() -> Array: return [stick(Vector3.ZERO, Vector3(0.09, 0.02, 0.15), 0.035, 0.03, red, Vector3(0.04, 0.03, 0), 6), lump(Vector3(0.07, 0.05, 0.21), Vector3(0.06, 0.09, 0.04), red, cream), blade(Vector3(0.05, 0.10, 0.21), Vector3(0.08, 0.20, 0.22), 0.03, cream, cream)]), skin)
	collider(ball_shape(0.36), Vector3(0, 0.34, 0))


func _home() -> Array:
	var iron := Color(0.52, 0.56, 0.60)
	match kind:
		1:      # a boot
			var hide_ := Color(0.42, 0.26, 0.16)
			return [bit(MeshKit.tube(PackedVector3Array([Vector3(0, 0.0, 0.16), Vector3(0, 0.12, -0.10), Vector3(0, 0.42, -0.20), Vector3(0, 0.72, -0.18)]), [Vector2(0.21, 0.17), Vector2(0.23, 0.22), Vector2(0.19, 0.20), Vector2(0.23, 0.24)], 14, Vector3.RIGHT, true, true), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, hide_, hide_.lightened(0.15)),
				lump(Vector3(0, 0.02, 0.20), Vector3(0.21, 0.15, 0.26), hide_), bit(MeshKit.ring(0.235, 0.245, Vector2(0.03, 0.05), 18, 6), Vector3(0, 0.70, -0.18), Vector3.ONE, Vector3.ZERO, Color(0.80, 0.66, 0.42)),
				stick(Vector3(-0.1, 0.30, 0.02), Vector3(0.1, 0.34, 0.01), 0.012, 0.012, Color(0.9, 0.8, 0.6), Vector3.ZERO, 4), stick(Vector3(0.1, 0.42, 0.0), Vector3(-0.1, 0.46, -0.01), 0.012, 0.012, Color(0.9, 0.8, 0.6), Vector3.ZERO, 4)]
		2:      # a kettle
			var cu := Color(0.80, 0.46, 0.28)
			return [bit(MeshKit.column([[0.0, 0.26, 0.26], [0.08, 0.33, 0.33], [0.26, 0.34, 0.34], [0.42, 0.25, 0.25], [0.47, 0.14, 0.14], [0.52, 0.13, 0.13], [0.55, 0.05, 0.05]], 18), Vector3(0, 0.02, -0.06), Vector3.ONE, Vector3(-0.2, 0, 0), cu, cu.lightened(0.25)), lump(Vector3(0, 0.60, -0.17), Vector3.ONE * 0.045, Color(0.2, 0.15, 0.13)),
				stick(Vector3(0.28, 0.20, -0.06), Vector3(0.52, 0.46, -0.10), 0.075, 0.035, cu, Vector3(0.05, -0.04, 0), 8), stick(Vector3(-0.24, 0.44, -0.12), Vector3(0.22, 0.46, -0.12), 0.022, 0.022, Color(0.25, 0.18, 0.15), Vector3(0, 0.30, -0.04), 6)]
		3:      # a stoneware jar
			var clay := Color(0.74, 0.60, 0.44)
			return [bit(MeshKit.column([[0.0, 0.20, 0.20], [0.10, 0.31, 0.31], [0.34, 0.35, 0.35], [0.52, 0.22, 0.22], [0.60, 0.17, 0.17], [0.68, 0.23, 0.23]], 18), Vector3(0, 0.02, -0.05), Vector3.ONE, Vector3(-0.35, 0, 0.1), clay, clay.lightened(0.2)), bit(MeshKit.ring(0.345, 0.345, Vector2(0.03, 0.03), 22, 5), Vector3(0.0, 0.31, -0.17), Vector3.ONE, Vector3(-0.35, 0, 0.1), Color(0.20, 0.38, 0.56))]
	# a bucket, upside down
	var b: Array = [bit(MeshKit.column([[0.0, 0.35, 0.35], [0.03, 0.36, 0.36], [0.06, 0.335, 0.335], [0.50, 0.25, 0.25], [0.54, 0.24, 0.24]], 20), Vector3(0, 0.0, -0.05), Vector3.ONE, Vector3(-0.16, 0, 0), iron, iron.lightened(0.2)),
		stick(Vector3(0.33, 0.10, -0.06), Vector3(-0.30, 0.20, -0.22), 0.014, 0.014, Color(0.3, 0.3, 0.32), Vector3(0, 0.10, -0.42), 5)]
	for y: float in [0.16, 0.40]:
		b.append(bit(MeshKit.ring(0.355 - y * 0.20, 0.355 - y * 0.20, Vector2(0.022, 0.012), 20, 4), Vector3(0, y, -0.05 - y * 0.16), Vector3.ONE, Vector3(-0.16, 0, 0), Color(0.36, 0.38, 0.42)))
	return b


func armour(from: Node3D, dmg: int) -> int:
	if state == "tumbled":
		return dmg
	if state == "idle":
		go("wake")
		return 0
	var ember := from as EmberPlayer
	if ember != null and ember.jump_attack > 0:
		# down on the rim, from above: over it goes
		_over()
	return 0


func _over() -> void:
	go("tumbled")
	velocity = Vector3(0, 2.6, 0)
	Sfx.play("block", -3.0, 0.7)
	Sfx.play("step_wood", -4.0, 1.6)
	puff(global_position + Vector3(0, 0.3, 0), Color(0.75, 0.70, 0.62), 12, 2.4, 0.14)


func turned(from: Node3D) -> void:
	# a clang on the bucket, or on the claw
	Sfx.play("block", -7.0, 1.2 if state != "circle" else 1.6)
	shove(from, 2.0, 0.0)
	if state == "circle":
		_wait = minf(_wait, 0.25)


func felt(from: Node3D, _dmg: int) -> void:
	shove(from, 3.5, 1.5)
	Sfx.play("block", -9.0, 1.5)
	if state != "tumbled":
		go("circle")
		_wait = 0.5


func think(delta: float, ember: EmberPlayer, to: Vector3, dist: float) -> void:
	fall(delta)
	match state:
		"idle":
			stand(delta)
			if dist < 3.4 and absf(ember.global_position.y - global_position.y) < 1.4 and not ember.swimming:
				go("wake")
		"wake":
			stand(delta)
			turn(to, 4.0, delta)
			if st > 0.65:
				go("circle")
				_wait = rng.randf_range(0.9, 1.6)
		"circle":
			if ember.swimming or not wants(ember, dist, true):
				if walk_home(1.8, delta):
					go("idle")
				move_and_slide()
				return
			turn(to, 5.0, delta)
			_wait -= delta
			# sideways, always sideways
			var around: Vector3 = to.normalized().rotated(Vector3.UP, PI * 0.5) * _side + to.normalized() * clampf(dist - 2.2, -1.0, 1.0) * 0.8
			if not walk(around, 2.6, delta):
				_side = -_side
			if _wait <= 0.0 and dist < 3.0 and in_front(to, 0.8):
				go("wind")
				Sfx.play("cluck", -10.0, 1.7)
		"wind":
			stand(delta)
			turn(to, 3.0, delta)
			if st > 0.50:
				go("snatch")
				_struck_her = false
				velocity = global_basis.z * 7.0 + Vector3(0, 1.2, 0)
				Sfx.play("swing", -9.0, 1.3)
		"snatch":
			velocity.x = move_toward(velocity.x, 0.0, 14.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 14.0 * delta)
			if not _struck_her and dist < 1.15 and in_front(to, 0.3) and absf(ember.global_position.y - global_position.y) < 1.2:
				_struck_her = true
				if strike(ember, global_position) == "blocked":
					# on a shield it only rocks back: there is nothing in that
					velocity = -global_basis.z * 4.0
					Sfx.play("block", -6.0, 1.1)
			if st > 0.45 and state == "snatch":
				go("spent")
		"spent":
			stand(delta)
			if st > 0.9:
				go("circle")
				_side = -_side
				_wait = rng.randf_range(0.8, 1.8)
		"tumbled":
			stand(delta, 6.0)
			if st > 2.6:
				go("circle")
				_wait = 0.9
	move_and_slide()


func pose(delta: float) -> void:
	_tuck = near_to(_tuck, 1.0 if state == "idle" else 0.0, 7.0, delta)
	_tip = near_to(_tip, 1.0 if state == "tumbled" else 0.0, 9.0, delta)
	_go += delta * Vector2(velocity.x, velocity.z).length() * 5.0
	# indoors: nothing to be seen but the bucket (and, if one looks, an eye)
	_crab.scale = Vector3.ONE * lerpf(1.0, 0.16, _tuck)
	_crab.position = Vector3(0, lerpf(0.22, 0.14, _tuck), lerpf(0.05, -0.12, _tuck))
	_shell.position.y = lerpf(0.16, 0.0, _tuck) + absf(sin(_go)) * 0.03 * (1.0 - _tuck)
	var lean: float = 0.0
	var claw := Vector3(0.15, 0.35, 0.0)            # held across, like a door
	var open := 0.15
	match state:
		"wind":
			var k: float = smoothstep(0.0, 0.4, st)
			claw = Vector3(-0.75 * k, 0.10, 0.25 * k)
			open = 0.15 + 0.75 * k
			lean = -0.22 * k
		"snatch":
			claw = Vector3(0.65, 0.0, 0.0)
			open = -0.1 if _struck_her or st > 0.2 else 0.8
			lean = 0.20
		"spent":
			claw = Vector3(0.85, -0.2, 0.0)
			open = 0.3 + 0.2 * sin(t * 20.0)
	if state == "tumbled":
		claw = Vector3(sin(t * 14.0) * 0.5, 0, 0)
	_claw.rotation = _claw.rotation.lerp(claw, 1.0 - exp(-16.0 * delta))
	_nip.rotation.z = near_to(_nip.rotation.z, open, 18.0, delta)
	body.rotation = Vector3(near_to(body.rotation.x, lean, 12.0, delta), 0, _tip * PI * 0.92 + sin(t * 11.0) * 0.08 * _tip)
	body.position.y = _tip * 0.62
	for i in _legs.size():
		var sx: float = -1.0 if i < 3 else 1.0
		_legs[i].rotation.z = sin(_go + (i % 3) * 2.1 + (0.0 if sx > 0.0 else PI)) * 0.30 * minf(1.0, Vector2(velocity.x, velocity.z).length()) + (sin(t * 17.0 + i) * 0.6 if state == "tumbled" else 0.0)
	for j in 2:
		_eyes[j].rotation = Vector3(sin(t * 1.3 + j) * 0.15, 0, sin(t * 0.9 + j * 2.0) * 0.12)
