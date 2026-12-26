class_name EliteKiln
extends FoeElite
## THE KILNGUARD (the Sanctum) - an urn that was set to watch a door, and was never told what for. Clay all round, with a
## fire in it, a lid for a hat and another for a buckler. A blade rings on it and does nothing.
##   It rears up on its toes and brings its fist down. It paws the floor and runs at her. From far off it tips its lid and
##   spits a coal. A raised shield stops all three, and the shock of it goes back up its arm: its lid flies open, it
##   reels, and the fire inside can be cut. Step aside instead and the fist sticks in the floor, for a shorter while.
## It teaches the shield: it is the first thing she meets that cannot just be hit.

var _hull: Node3D
var _lid: Node3D
var _arm: Node3D
var _buckler: Node3D
var _legs: Array[Node3D] = []
var _fire: OmniLight3D
var _flames: Node3D
var _stride := 0.0
var _ran := Vector3.ZERO
var _spat := false
var _long := 2.2


func _init() -> void:
	super()
	death = "shatter"
	hp = 6
	thick = 0.55
	head_y = 2.35
	chips = Color(0.74, 0.40, 0.25)
	turn_rate = 2.6
	tells = {"rear": "shield", "slam": "shield", "paw": "shield", "rush": "shield", "puff": "shield"}
	openings = ["reel", "stuck"]
	collider(capsule_shape(0.52, 1.8), Vector3(0, 0.9, 0))


func sculpt() -> void:
	var clay := Color(0.70, 0.36, 0.22)
	var dark := Color(0.40, 0.18, 0.12)
	var slip := Color(0.90, 0.74, 0.50)
	var black := Color(0.13, 0.09, 0.09)
	var fire := Mats.toon(Color(1.0, 0.55, 0.12), {"emission": Color(2.6, 0.95, 0.12), "outline": 0.0})
	_hull = pivot(body, Vector3(0, 0.42, 0))
	part(_hull, shape("kiln_hull", func() -> Array:
		var g := RandomNumberGenerator.new()
		g.seed = 3
		var b: Array = [bit(MeshKit.column([[0.0, 0.20, 0.20], [0.05, 0.27, 0.27], [0.10, 0.24, 0.24], [0.20, 0.33, 0.33], [0.38, 0.49, 0.48], [0.58, 0.57, 0.56], [0.76, 0.57, 0.56], [0.92, 0.50, 0.49], [1.06, 0.38, 0.38], [1.14, 0.30, 0.30], [1.22, 0.29, 0.29], [1.30, 0.35, 0.35], [1.35, 0.37, 0.37], [1.33, 0.30, 0.30], [1.18, 0.24, 0.24]], 26, true, false), Vector3.ZERO, Vector3.ONE, Vector3(0, 0, 0.02), dark, clay)]
		# the potter's rings, and a band of slip with feathers brushed on it
		for e: Array in [[0.29, 0.415, 0.016], [0.47, 0.535, 0.022], [0.90, 0.515, 0.022], [0.99, 0.445, 0.014]]:
			b.append(bit(MeshKit.ring(e[1], e[1], Vector2(e[2], e[2] * 1.3), 30, 6), Vector3(0, e[0], 0), Vector3.ONE, Vector3(0, 0, 0.02), slip if e[2] > 0.02 else black))
		for i in 11:
			var a: float = TAU * i / 11.0
			var out := Vector3(sin(a), 0, cos(a))
			b.append(blade(out * 0.565 + Vector3(0, 0.52, 0), out * 0.575 + Vector3(0, 0.86, 0), 0.10, black, dark, out * 0.02, Vector3(cos(a), 0, -sin(a)), 0.012, 0.6))
			b.append(blade(out * 0.578 + Vector3(0, 0.58, 0), out * 0.588 + Vector3(0, 0.78, 0), 0.04, slip, slip, out * 0.018, Vector3(cos(a), 0, -sin(a)), 0.010, 0.5))
		# old cracks, mended once with pitch
		var wall := func(y: float) -> float:       # how far out the pot is at a height
			for e: Array in [[0.20, 0.33, 0.38, 0.485], [0.38, 0.485, 0.58, 0.565], [0.58, 0.565, 0.76, 0.565], [0.76, 0.565, 0.92, 0.495], [0.92, 0.495, 1.06, 0.38]]:
				if y <= float(e[2]):
					return lerpf(e[1], e[3], (y - float(e[0])) / (float(e[2]) - float(e[0])))
			return 0.38
		for i in 6:
			var a: float = g.randf() * TAU
			var y: float = g.randf_range(0.25, 0.68)
			for k in 3:
				var a2: float = a + g.randf_range(-0.16, 0.16)
				var r0: float = wall.call(y)
				var r1: float = wall.call(y + 0.12)
				b.append(stick(Vector3(sin(a) * r0, y, cos(a) * r0), Vector3(sin(a2) * r1, y + 0.12, cos(a2) * r1), 0.010, 0.007, black, Vector3.ZERO, 5))
				a = a2
				y += 0.11
		for sx: float in [1.0, -1.0]:      # the handles
			b.append(bit(MeshKit.tube(MeshKit.bezier(Vector3(sx * 0.30, 1.18, 0), Vector3(sx * 0.60, 1.28, 0), Vector3(sx * 0.72, 1.02, 0), Vector3(sx * 0.50, 0.86, 0), 9), FoeElite.radii(9, 0.05, 0.055, 0.05), 8), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, clay, dark))
		b.append(bit(MeshKit.ring(0.33, 0.33, Vector2(0.045, 0.03), 26, 7), Vector3(0, 1.345, 0), Vector3.ONE, Vector3.ZERO, clay.lightened(0.08)))
		return b), skin)
	# what lives in it
	part(_hull, shape("kiln_dark", func() -> Array: return [bit(MeshKit.column([[1.10, 0.27, 0.27], [1.27, 0.29, 0.29]], 16), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, Color(0.10, 0.03, 0.02))], 0.0), skin)
	for sx: float in [1.0, -1.0]:
		part(_hull, WorldProps.ball(), fire, Vector3(sx * 0.115, 1.37, 0.24), Vector3(0.055, 0.075, 0.04), Vector3(0, 0, sx * 0.35))
	_flames = pivot(_hull, Vector3(0, 1.25, 0))
	var fm := Mats.flame(Color(1.0, 0.30, 0.04), Color(1.0, 0.86, 0.35), 2.2, 0.0)
	for k in 5:
		var a: float = TAU * k / 5.0
		part(_flames, WorldProps.mesh("kiln_flame%d" % k, func() -> Mesh:
			return MeshKit.tube(MeshKit.bezier(Vector3.ZERO, Vector3(0.06, 0.2, 0), Vector3(-0.07, 0.42, 0.04), Vector3(0.03, 0.62 + 0.1 * (k % 2), 0), 7), MeshKit.taper(8, Vector2(0.09, 0.09), Vector2(0.12, 0.12), 0.3), 7)), fm, Vector3(sin(a) * 0.13, 0, cos(a) * 0.13), Vector3.ONE, Vector3(0, a, 0))
	_fire = OmniLight3D.new()
	_fire.light_color = Color(1.0, 0.5, 0.15)
	_fire.omni_range = 4.0
	_fire.light_energy = 0.7
	_fire.position = Vector3(0, 1.6, 0.3)
	_hull.add_child(_fire)
	_lid = pivot(_hull, Vector3(0, 1.38, -0.33))
	part(_lid, shape("kiln_lid", func() -> Array:
		var b: Array = [bit(MeshKit.column([[0.0, 0.40, 0.40], [0.05, 0.44, 0.44], [0.10, 0.41, 0.41], [0.20, 0.27, 0.27], [0.27, 0.12, 0.12], [0.32, 0.07, 0.07], [0.37, 0.11, 0.11], [0.45, 0.13, 0.13], [0.51, 0.08, 0.08]], 24), Vector3(0, 0.04, 0.33), Vector3.ONE, Vector3(0.03, 0, -0.04), dark, clay.lightened(0.05))]
		b.append(bit(MeshKit.ring(0.40, 0.40, Vector2(0.018, 0.02), 28, 6), Vector3(0, 0.15, 0.33), Vector3.ONE, Vector3(0.03, 0, -0.04), slip))
		for i in 8:
			var a: float = TAU * i / 8.0
			b.append(blade(Vector3(sin(a) * 0.37, 0.17, 0.33 + cos(a) * 0.37), Vector3(sin(a) * 0.17, 0.285, 0.33 + cos(a) * 0.17), 0.055, black, black, Vector3(0, 0.02, 0), Vector3(cos(a), 0, -sin(a)), 0.012, 0.4))
		return b), skin)
	# the arm that does the work: coils of clay, one on another, and a fist like a loaf
	_arm = pivot(_hull, Vector3(-0.50, 0.92, 0.04))
	part(_arm, shape("kiln_arm", func() -> Array:
		var b: Array = [lump(Vector3(-0.05, 0.0, 0), Vector3(0.17, 0.16, 0.17), clay, dark)]
		for i in 7:
			var k: float = i / 6.0
			b.append(lump(Vector3(-0.12 - 0.13 * sin(k * PI), -0.08 - k * 0.34, 0.05 + k * 0.30), Vector3(0.125, 0.075, 0.125) * (1.0 + 0.15 * k), clay.lerp(dark, 0.35 * (i % 2)), clay, 0.05, 5 + i, Vector3(-0.7, 0, 0.25)))
		var fist := Vector3(-0.10, -0.50, 0.46)
		b.append(lump(fist, Vector3(0.25, 0.23, 0.25), clay, dark, 0.10, 21))
		for f in 4:
			b.append(lump(fist + Vector3(0.155 - f * 0.105, -0.02, 0.17), Vector3(0.066, 0.13, 0.10), clay.lightened(0.05), dark, 0.05, 31 + f))
			b.append(lump(fist + Vector3(0.155 - f * 0.105, 0.09, 0.19), Vector3(0.055, 0.05, 0.06), slip, clay, 0.05, 3))
		b.append(lump(fist + Vector3(0.21, 0.03, 0.06), Vector3(0.075, 0.08, 0.14), clay, dark, 0.05, 41, Vector3(0, 0.5, 0)))
		b.append(bit(MeshKit.ring(0.17, 0.17, Vector2(0.03, 0.03), 18, 6), fist + Vector3(0, 0.15, -0.13), Vector3.ONE, Vector3(-0.8, 0, 0), black))
		return b), skin)
	_buckler = pivot(_hull, Vector3(0.50, 0.84, 0.08))
	part(_buckler, shape("kiln_buckler", func() -> Array:
		var b: Array = [lump(Vector3(0.05, 0, 0), Vector3(0.13, 0.13, 0.13), clay, dark)]
		for i in 4:
			b.append(lump(Vector3(0.12, -0.04 - i * 0.04, 0.06 + i * 0.075), Vector3(0.085, 0.085, 0.07), clay.lerp(dark, 0.35 * (i % 2)), clay, 0.05, 6 + i))
		var at := Vector3(0.05, -0.12, 0.42)
		b.append(bit(MeshKit.column([[0.0, 0.31, 0.31], [0.04, 0.33, 0.33], [0.08, 0.28, 0.28], [0.12, 0.13, 0.13], [0.16, 0.07, 0.07], [0.21, 0.09, 0.09], [0.24, 0.04, 0.04]], 22), at, Vector3.ONE, Vector3(PI * 0.5, 0, 0), dark, clay))
		b.append(bit(MeshKit.ring(0.24, 0.24, Vector2(0.016, 0.016), 24, 6), at + Vector3(0, 0, 0.095), Vector3.ONE, Vector3(PI * 0.5, 0, 0), slip))
		return b), skin)
	for sx: float in [1.0, -1.0]:
		var leg: Node3D = pivot(body, Vector3(sx * 0.20, 0.50, 0))
		part(leg, shape("kiln_leg", func() -> Array:
			var b: Array = []
			for i in 4:
				b.append(lump(Vector3(0, -0.06 - i * 0.085, 0), Vector3(0.125 - i * 0.008, 0.065, 0.125 - i * 0.008), clay.lerp(dark, 0.4 * (i % 2)), clay, 0.05, 8 + i))
			b.append(lump(Vector3(0, -0.42, 0.07), Vector3(0.15, 0.085, 0.22), clay, dark, 0.08, 14))
			for f in 3:
				b.append(lump(Vector3((f - 1) * 0.09, -0.44, 0.25), Vector3(0.05, 0.05, 0.06), slip, clay, 0.05, 3))
			return b), skin)
		_legs.append(leg)


func wake() -> void:
	Sfx.play("stone", -7.0, 1.7)
	Sfx.play("flame", -8.0, 0.8)


## From behind there is a crack nobody mended.
func armour(from: Node3D, dmg: int) -> int:
	return dmg if state in openings or is_behind(from, -0.55) else 0


func turned(from: Node3D) -> void:
	super(from)
	if state == "idle":
		rouse()


func stalk(delta: float, ember: EmberPlayer, to: Vector3, dist: float) -> void:
	prowl(to, dist, 2.6, 2.3, delta)
	if rest > 0.0 or st < 0.35 or not in_front(to, 0.8):
		return
	if dist < 2.95:
		if begin("rear"):
			Sfx.play("stone", -9.0, 2.0)
	elif dist < 6.0 and rng.randf() < 0.04:
		if begin("paw"):
			Sfx.play("step_stone", -2.0, 0.6)
	elif dist >= 5.0 and rng.randf() < 0.03:
		if begin("puff"):
			_spat = false
			Sfx.play("flame", -8.0, 0.6)


func act(delta: float, ember: EmberPlayer, to: Vector3, dist: float) -> void:
	match state:
		"rear":
			stand(delta)
			if st < 0.5:
				turn(to, 3.0, delta)
			if st > 0.78:
				go("slam")
				velocity = global_basis.z * 3.0
				Sfx.play("swing", -3.0, 0.5)
		"slam":
			stand(delta)
			if st > 0.09:
				_answer(blow(ember, 2.35, damage))
			if st > 0.17 and state == "slam":
				_thud()
				go("recover" if _struck else "stuck")
				_long = 1.25
		"paw":
			stand(delta)
			turn(to, 3.2, delta)
			if st > 0.8:
				_ran = global_basis.z
				go("rush")
				Sfx.play("flare", -10.0, 0.6)
		"rush":
			velocity.x = move_toward(velocity.x, _ran.x * 8.2, 40.0 * delta)
			velocity.z = move_toward(velocity.z, _ran.z * 8.2, 40.0 * delta)
			_answer(blow(ember, 1.25, damage, 0.2))
			if state != "rush":
				return
			if st > 0.15 and is_on_wall():
				_thud()
				_long = 1.7
				go("reel")
			elif st > 0.85 or _struck or st > 0.15 and at_edge():
				go("recover")
		"puff":
			stand(delta)
			turn(to, 4.0, delta)
			if st > 0.75 and not _spat:
				_spat = true
				throw(ember, global_position + global_basis.z * 0.5 + Vector3(0, 1.75, 0), 8.5, Color(1.0, 0.45, 0.1), Color(2.4, 0.8, 0.1))
				Sfx.play("flare", -9.0, 1.3)
			if st > 1.1:
				rest = 1.0
				go("stalk")
		"reel", "stuck":
			stand(delta, 9.0)
			if st > _long:
				go("recover")
				rest = 0.5


func _answer(got: String) -> void:
	if got == "blocked":
		_long = 2.3
		velocity = -global_basis.z * 3.2
		go("reel")
		Sfx.play("stone", -4.0, 2.4)
		Sfx.play("block", -6.0, 0.55)
	elif got == "hit":
		rest = 1.2
		go("recover")


func _thud() -> void:
	Sfx.play("stone", -3.0, 1.8)
	puff(global_position + global_basis.z * 1.0 + Vector3(0, 0.1, 0), Color(0.62, 0.55, 0.5), 14, 3.0, 0.22)


func stance(delta: float) -> void:
	var pace: float = Vector2(velocity.x, velocity.z).length()
	_stride += pace * delta * 4.2
	var sw: float = sin(_stride) * minf(1.0, pace)
	var lean := Vector3(0.05, 0, sw * 0.09)
	var up: float = 0.42 + absf(cos(_stride)) * 0.05 * minf(1.0, pace) + sin(t * 2.3) * 0.008
	var arm := Vector3(0.1 + sw * 0.25, 0, 0)
	var guard := Vector3(-0.15, 0.25, 0)
	var lid := Vector3(-0.05 - 0.04 * absf(sin(t * 5.0)), 0, 0)
	var rate := 12.0
	var flame := 0.12
	match state:
		"idle":
			up = 0.24
			arm = Vector3(0.45, 0, 0.2)
			guard = Vector3(0.25, 0.4, 0)
			lid = Vector3(0.02, 0, 0)
			flame = 0.0
		"wake":
			lid = Vector3(-0.5 * absf(sin(st * 9.0)), 0, 0)
			lean.z = sin(st * 24.0) * 0.06
			flame = 0.6
		"rear":
			var k: float = smoothstep(0.0, 0.55, st)
			lean = Vector3(-0.32 * k, 0.25 * k, sin(st * 40.0) * 0.015 * k)
			arm = Vector3(-2.75 * k, 0, 0.15)
			up += 0.10 * k
			flame = 0.5 * k
		"slam":
			lean = Vector3(0.50, -0.2, 0)
			arm = Vector3(0.25, 0.2, 0)
			up = 0.36
			rate = 34.0
		"stuck":
			lean = Vector3(0.48 - 0.10 * maxf(0.0, sin(st * 11.0)), -0.2, 0)
			arm = Vector3(0.28, 0.2, 0)
			lid = Vector3(-0.7, 0, 0)
			up = 0.36
			flame = 0.7
			rate = 20.0
		"paw":
			lean = Vector3(0.36, 0, sin(st * 14.0) * 0.05)
			arm = Vector3(0.9, 0, 0.3)
			guard = Vector3(-0.35, -0.35, 0)
			up = 0.36
			flame = 0.35
		"rush":
			lean = Vector3(0.52, 0, sin(st * 30.0) * 0.06)
			arm = Vector3(1.0, 0, 0.35)
			guard = Vector3(-0.4, -0.45, 0)
			flame = 0.5
		"puff":
			var k: float = smoothstep(0.0, 0.6, st)
			lean = Vector3(-0.22 * k, 0, 0) if st < 0.75 else Vector3(0.34, 0, 0)
			lid = Vector3(-1.0 * k, 0, 0)
			flame = k
			rate = 18.0
		"reel":
			lean = Vector3(-0.30 + 0.10 * sin(st * 7.0), 0, 0.20 * sin(st * 4.6))
			arm = Vector3(-0.7 + 0.3 * sin(st * 6.0), 0, -0.9)
			guard = Vector3(-0.2, 0, 1.0)
			lid = Vector3(-1.75 + 0.15 * sin(st * 13.0), 0, 0)
			flame = 1.0
			rate = 16.0
	bend(_hull, lean, rate, delta)
	_hull.position.y = near_to(_hull.position.y, up, rate, delta)
	bend(_arm, arm, rate * 1.3, delta)
	bend(_buckler, guard, rate, delta)
	bend(_lid, lid, rate, delta)
	var lick: float = maxf(0.02, near_to(_flames.scale.y, flame, 10.0, delta))
	_flames.scale = Vector3(minf(1.0, 0.5 + lick * 0.6), lick, minf(1.0, 0.5 + lick * 0.6))
	_flames.visible = lick > 0.05
	_flames.rotation.y += delta * 3.0
	_fire.light_energy = 0.3 + lick * 2.0 + 0.15 * sin(t * 17.0)
	for i in 2:
		var s: float = 1.0 if i == 0 else -1.0
		var kick: float = 0.0
		if state == "paw" and i == 1:
			kick = sin(st * 14.0) * 0.7
		_legs[i].rotation.x = near_to(_legs[i].rotation.x, sw * s * 0.8 + kick, 18.0, delta)
		_legs[i].position.y = 0.50 + _hull.position.y - 0.42 if state != "idle" else 0.38
		_legs[i].scale.y = _legs[i].position.y / 0.50
