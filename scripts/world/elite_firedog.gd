class_name EliteFiredog
extends FoeElite
## THE FIREDOG (the Burnt Keep) - the pair of iron dogs that held the logs in the great hearth, and the poker, the tongs,
## a yard of chain and one live coal. The house burned and nobody let them out; the fire put them together, and holds them.
##   It circles, drops its chest and leaps; or it sits back, its ribs glow, and it breathes fire along the floor. A shield
##   turns both. It is iron all round, and fast. Only the sides of the grate are holes, and a blade through them loosens
##   it, if she can ever get at them.
##   But it is something the fire has made whole, like a bridge or a bell, and what is made whole can be let go. When it
##   has spent its fire on a leap or a breath, and stands shaking its head or panting, look at it with Rekindle, and it
##   falls to pieces where it stands. What it IS is the coal lying in the middle of them. Put
##   that out before the pieces find one another again, or it all has to be done over.

const FRAME := 3

var frame := FRAME             # how much of it is still holding together
var _trunk: Node3D
var _head: Node3D
var _jaw: Node3D
var _tail: Node3D
var _legs: Array[Node3D] = []
var _coal: Node3D
var _breath: CPUParticles3D
var _ribs: ShaderMaterial
var _light: OmniLight3D
var _loose: Array[Node3D] = []     # the parts that fly apart, and where each belongs
var _set: Array[Transform3D] = []
var _strewn: Array[Transform3D] = []
var _stride := 0.0
var _apart := 0.0
var _long := 1.5
var _ran := Vector3.ZERO
var _tick := 0.0
var _met := false
var _bond: Bond
var _eyed := 0.0
var _heap_long := 4.6


func _init() -> void:
	super()
	death = "still"
	hp = 6
	thick = 0.55
	head_y = 1.85
	after = "stalk"
	open_cuts = 3
	chips = Color(1.0, 0.6, 0.25)
	turn_rate = 4.2
	tells = {"crouch": "shield", "leap": "shield", "draw": "shield", "breathe": "shield"}
	openings = ["heap"]
	_bond = Bond.new("firedog")
	_bond.dog = self
	_bond.on = true
	_bond.reach = 8.5
	_bond.centre = Vector3(0, 0.7, 0)
	_bond.mended.connect(func(on_: bool) -> void:
		if not on_ and not dying:
			_let_go())
	add_child(_bond)
	collider(capsule_shape(0.50, 1.3), Vector3(0, 0.65, 0))


func sculpt() -> void:
	var iron := Color(0.27, 0.26, 0.29)
	var dark := Color(0.13, 0.12, 0.14)
	var rust := Color(0.44, 0.23, 0.14)
	var brass := Color(0.78, 0.55, 0.22)
	_ribs = Mats.toon(Color(1.0, 0.40, 0.08), {"emission": Color(1.6, 0.45, 0.05), "outline": 0.0})
	_trunk = pivot(body, Vector3(0, 0.80, 0))
	part(_trunk, shape("dog_trunk", func() -> Array:
		# the grate itself: a back-bar, and ribs of square iron bent round where the logs lay
		var b: Array = [stick(Vector3(0, 0.20, 0.42), Vector3(0, 0.14, -0.56), 0.065, 0.055, iron, Vector3(0, 0.08, 0), 8, dark)]
		for i in 7:
			var k: float = i / 6.0
			var z: float = 0.36 - i * 0.135
			var w: float = 0.29 - 0.10 * absf(k - 0.25)- 0.06 * k
			for sx: float in [1.0, -1.0]:
				b.append(bit(MeshKit.tube(MeshKit.bezier(Vector3(0, 0.22, z), Vector3(sx * w * 1.25, 0.18, z), Vector3(sx * w * 1.35, -0.20, z + 0.03), Vector3(sx * 0.05, -0.27 + 0.07 * k, z + 0.05), 9), FoeElite.radii(9, 0.036, 0.034, 0.028), 6), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, iron.lerp(rust, 0.3 * (i % 3)), dark))
			b.append(lump(Vector3(0, 0.255, z), Vector3(0.036, 0.05, 0.036), brass if i % 2 == 0 else iron))
		b.append(stick(Vector3(0, -0.27, 0.40), Vector3(0, -0.20, -0.42), 0.034, 0.030, iron, Vector3(0, -0.02, 0), 7))
		# shoulders and haunches of cast iron, scrolled as founders will
		for sx: float in [1.0, -1.0]:
			b.append(lump(Vector3(sx * 0.23, 0.03, 0.33), Vector3(0.105, 0.20, 0.17), iron, dark, 0.05, 6))
			b.append(lump(Vector3(sx * 0.20, 0.0, -0.44), Vector3(0.11, 0.21, 0.19), iron, dark, 0.05, 7))
			b.append(bit(MeshKit.ring(0.085, 0.085, Vector2(0.018, 0.022), 16, 5), Vector3(sx * 0.325, 0.05, 0.33), Vector3.ONE, Vector3(0, 0, PI * 0.5), brass))
			b.append(bit(MeshKit.ring(0.095, 0.095, Vector2(0.018, 0.022), 16, 5), Vector3(sx * 0.305, 0.02, -0.44), Vector3.ONE, Vector3(0, 0, PI * 0.5), brass))
		return b), skin)
	_head = pivot(_trunk, Vector3(0, 0.22, 0.44))
	part(_head, shape("dog_head", func() -> Array:
		var b: Array = [stick(Vector3(0, -0.10, -0.08), Vector3(0, 0.20, 0.14), 0.125, 0.105, iron, Vector3(0, 0.02, 0.02), 10, dark)]
		b.append(lump(Vector3(0, 0.27, 0.19), Vector3(0.155, 0.135, 0.17), iron, dark, 0.05, 8))
		b.append(bit(MeshKit.tube(PackedVector3Array([Vector3(0, 0.27, 0.26), Vector3(0, 0.25, 0.42), Vector3(0, 0.235, 0.56), Vector3(0, 0.23, 0.60)]), [Vector2(0.125, 0.085), Vector2(0.095, 0.062), Vector2(0.080, 0.050), Vector2(0.04, 0.03)], 12), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, iron, rust))
		b.append(lump(Vector3(0, 0.275, 0.59), Vector3(0.042, 0.032, 0.03), dark))
		for sx: float in [1.0, -1.0]:
			b.append(blade(Vector3(sx * 0.09, 0.36, 0.14), Vector3(sx * 0.17, 0.60, 0.02), 0.070, iron, brass, Vector3(sx * 0.02, 0, 0.03), Vector3.RIGHT, 0.028, 0.35))       # ears, like finials
			b.append(stick(Vector3(sx * 0.03, 0.36, 0.33), Vector3(sx * 0.135, 0.355, 0.25), 0.030, 0.024, dark, Vector3(0, 0.015, 0.01), 6))
			for i in 3:
				b.append(blade(Vector3(sx * (0.082 - i * 0.012), 0.22, 0.38 + i * 0.075), Vector3(sx * (0.080 - i * 0.012), 0.13 + i * 0.012, 0.39 + i * 0.075), 0.022, brass, brass.lightened(0.3), Vector3.ZERO, Vector3.BACK, 0.018, 0.2))
		# a collar, and a yard of chain that has come off whatever it was fast to
		b.append(bit(MeshKit.ring(0.145, 0.145, Vector2(0.026, 0.042), 20, 6), Vector3(0, 0.03, 0.02), Vector3.ONE, Vector3(0.65, 0, 0), brass))
		for i in 5:
			b.append(bit(MeshKit.ring(0.036, 0.050, Vector2(0.012, 0.012), 12, 5), Vector3(0.03 * sin(i * 1.7), -0.12 - i * 0.075, 0.13 + 0.01 * i), Vector3.ONE, Vector3(PI * 0.5, PI * 0.5 * (i % 2), 0), iron.lightened(0.15)))
		return b), skin)
	_jaw = pivot(_head, Vector3(0, 0.19, 0.24))
	part(_jaw, shape("dog_jaw", func() -> Array:
		var b: Array = [bit(MeshKit.tube(PackedVector3Array([Vector3(0, 0, 0), Vector3(0, -0.015, 0.16), Vector3(0, 0.0, 0.31)]), [Vector2(0.095, 0.04), Vector2(0.075, 0.034), Vector2(0.03, 0.02)], 10), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, dark, iron)]
		for sx: float in [1.0, -1.0]:
			for i in 2:
				b.append(blade(Vector3(sx * 0.055, 0.0, 0.18 + i * 0.08), Vector3(sx * 0.052, 0.085, 0.19 + i * 0.08), 0.02, brass, brass.lightened(0.3), Vector3.ZERO, Vector3.BACK, 0.016, 0.2))
		return b), skin)
	for sx: float in [1.0, -1.0]:
		part(_head, WorldProps.ball(), _ribs, Vector3(sx * 0.088, 0.315, 0.315), Vector3(0.034, 0.028, 0.026))
	_tail = pivot(_trunk, Vector3(0, 0.16, -0.58))
	part(_tail, shape("dog_tail", func() -> Array:       # the poker
		return [stick(Vector3.ZERO, Vector3(0, 0.46, -0.34), 0.030, 0.022, iron, Vector3(0, -0.10, -0.08), 7, dark), lump(Vector3(0, 0.48, -0.35), Vector3(0.045, 0.055, 0.045), brass), blade(Vector3(0, 0.36, -0.29), Vector3(0, 0.34, -0.46), 0.03, iron, dark, Vector3(0, 0.02, 0), Vector3.UP, 0.02, 0.3)]), skin)
	for i in 4:
		var sx: float = 1.0 if i % 2 == 0 else -1.0
		var fore: bool = i < 2
		var leg: Node3D = pivot(_trunk, Vector3(sx * (0.25 if fore else 0.22), 0.0, 0.33 if fore else -0.44))
		part(leg, shape("dog_leg_%d" % i, func() -> Array:
			var knee := Vector3(0, -0.36, 0.05 if fore else -0.15)
			var foot := Vector3(0, -0.74, 0.01 if fore else 0.0)
			var b: Array = [stick(Vector3.ZERO, knee, 0.070, 0.045, iron, Vector3(0, 0, 0.03 if fore else 0.05), 8, dark), lump(knee, Vector3.ONE * 0.056, brass), stick(knee, foot, 0.045, 0.036, iron, Vector3(0, 0, -0.02), 8, rust)]
			b.append(lump(foot + Vector3(0, -0.02, 0.05), Vector3(0.080, 0.045, 0.115), iron, dark, 0.05, 9))
			for c in 3:
				b.append(blade(foot + Vector3((c - 1) * 0.045, -0.015, 0.13), foot + Vector3((c - 1) * 0.055, -0.045, 0.22), 0.020, brass, dark, Vector3(0, 0.015, 0), Vector3.RIGHT, 0.018, 0.2))
			return b), skin)
		_legs.append(leg)
	_loose = [_trunk, _head, _tail, _legs[0], _legs[1], _legs[2], _legs[3]]
	# the coal: a thing in its own right, held in the ribs, and it stays when they go
	_coal = pivot(body, Vector3(0, 0.78, 0.02))
	part(_coal, WorldProps.mesh("dog_coal", func() -> Mesh: return MeshKit.blob(23, 0.24, 1.8)), _ribs, Vector3.ZERO, Vector3(0.17, 0.15, 0.21))
	part(_coal, shape("dog_crust", func() -> Array:
		var g := RandomNumberGenerator.new()
		g.seed = 4
		var b: Array = []
		for i in 14:
			var d: Vector3 = Vector3(g.randf_range(-1, 1), g.randf_range(-0.8, 1), g.randf_range(-1, 1)).normalized()
			b.append(lump(d * Vector3(0.155, 0.135, 0.195), Vector3(0.055, 0.05, 0.06) * g.randf_range(0.7, 1.2), dark, Color(0.30, 0.12, 0.08), 0.25, 5 + i))
		return b), skin)
	_light = OmniLight3D.new()
	_light.light_color = Color(1.0, 0.45, 0.12)
	_light.omni_range = 5.0
	_coal.add_child(_light)
	_breath = motes(Color(1.0, 0.55, 0.12), 90, 8.0, 0.42, 0.52)
	_breath.direction = Vector3(0, 0, 1)
	_breath.local_coords = false
	_breath.spread = 15.0
	_breath.gravity = Vector3(0, 0.8, 0)
	_breath.damping_min = 1.0
	_breath.damping_max = 3.0
	_breath.initial_velocity_min = 5.0
	_breath.emission_sphere_radius = 0.10
	_breath.position = Vector3(0, 0.22, 0.60)
	_head.add_child(_breath)
	for n: Node3D in _loose:
		_set.append(n.transform)
		_strewn.append(n.transform)


func wake() -> void:
	Sfx.play("block", -5.0, 0.5)
	Sfx.play("flame", -7.0, 0.5)


## Iron all round, but the sides of a grate are mostly holes.
func armour(from: Node3D, dmg: int) -> int:
	if state in openings or state in ["stalk", "shaken", "panting"] and _flank(from):
		return dmg
	return 0


func _flank(from: Node3D) -> bool:
	var side: Vector3 = from.global_position - global_position
	side.y = 0.0
	return side.length() > 0.05 and absf(global_basis.z.dot(side.normalized())) < 0.55


func take_hit(from: Node3D, dmg: int) -> void:
	if state == "heap" or dying:
		super(from, dmg)
		return
	if _hurt > 0.0:
		return
	if armour(from, dmg) <= 0:
		_hurt = 0.2
		turned(from)
		return
	# whole, a blow only loosens it
	_hurt = 0.28
	_blow_t = 0.0
	_flash = 0.14
	frame -= dmg * (EmberPlayer.keen if from is EmberPlayer else 1)
	felt(from, dmg)
	Sfx.play("block", -7.0, 0.7)
	if frame <= 0:
		_fall_apart(from)


func is_open(ember: EmberPlayer) -> bool:
	return super(ember)


## Whether Rekindle would take hold of it now.
func can_let_go() -> bool:
	return not dying and _bond.on and _bond.enabled and not _bond.busy


## Let go, by Rekindle: it comes apart all at once.
func _let_go() -> void:
	_bond.enabled = false
	frame = 0
	Sfx.play("shatter", -4.0, 0.6)
	Sfx.play("flame", -4.0, 0.5)
	_fall_apart(who() if who() != null else self)
	_heap_long = 5.2


func _fall_apart(from: Node3D) -> void:
	_breath.emitting = false
	go("heap")
	open_cuts = 4
	velocity = Vector3.ZERO
	var away: Vector3 = global_basis.inverse() * (global_position - from.global_position)
	away.y = 0.0
	# each piece somewhere near, flat on the floor (the head keeps hold of nothing, so it is set against the trunk)
	for i in _loose.size():
		var a: float = TAU * i / _loose.size() + rng.randf_range(-0.3, 0.3)
		var out := Vector3(sin(a), 0, cos(a)) * rng.randf_range(0.55, 0.85)
		var parent_inv: Transform3D = Transform3D.IDENTITY
		if i > 0:
			parent_inv = _strewn[0].affine_inverse()
		var tilt := Basis.from_euler(Vector3(PI * 0.5 * (1.0 if i % 2 == 0 else -1.0) + rng.randf_range(-0.2, 0.2), rng.randf() * TAU, 0.0))
		var at := Transform3D(tilt, out + Vector3(0, 0.10, 0))
		if i == 0:
			at = Transform3D(Basis.from_euler(Vector3(0.12, 0.5, 1.45)), away.normalized() * 0.55 + Vector3(0, 0.26, 0))
		_strewn[i] = parent_inv * at if i > 0 else at
	Sfx.play("block", 0.0, 0.42)
	Sfx.play("stone", -4.0, 2.3)
	puff(global_position + Vector3(0, 0.5, 0), chips, 26, 4.4, 0.14)


func scorched() -> void:
	pass         # fire is what it eats


func stalk(delta: float, ember: EmberPlayer, to: Vector3, dist: float) -> void:
	prowl(to, dist, 3.6, 4.4, delta)
	if dist > 2.9 and dist < 4.6:
		walk(to.cross(Vector3.UP) * _side + to * 0.12, 3.6, delta)      # round and round, a dog about a bull
	if rest > 0.0 or st < 0.4 or not in_front(to, 0.7):
		return
	if dist < 5.4 and rng.randf() < 0.05:
		if begin("crouch"):
			Sfx.play("stone", -10.0, 2.4)
	elif dist < 4.2 and rng.randf() < 0.03:
		if begin("draw"):
			Sfx.play("flame", -5.0, 0.45)


func act(delta: float, ember: EmberPlayer, to: Vector3, dist: float) -> void:
	match state:
		"crouch":
			stand(delta)
			turn(to, 5.0, delta)
			if st > 0.62:
				_ran = to.normalized() if to.length() > 0.1 else global_basis.z
				go("leap")
				velocity = _ran * clampf(dist * 2.1, 5.0, 10.5) + Vector3(0, 3.6, 0)
				Sfx.play("swing", -1.0, 0.65)
		"leap":
			velocity.x = _ran.x * maxf(4.0, Vector2(velocity.x, velocity.z).length())
			velocity.z = _ran.z * maxf(4.0, Vector2(velocity.x, velocity.z).length())
			var got: String = blow(ember, 1.35, damage + 1, 0.0)
			if got == "blocked":
				velocity = -_ran * 3.6 + Vector3(0, 2.4, 0)
				_long = 1.9
				go("shaken")
				Sfx.play("block", -2.0, 0.46)
			elif got == "hit":
				velocity = -_ran * 2.0
				rest = 1.3
				go("recover")
			elif st > 0.25 and is_on_floor() or st > 1.2:
				_long = 0.9           # past her, and its claws will not hold on the flags
				go("shaken")
				Sfx.play("stone", -7.0, 2.6)
		"draw":
			stand(delta)
			turn(to, 3.4, delta)
			if st > 0.95:
				go("breathe")
				_tick = 0.10
				_breath.emitting = true
				Sfx.play("flare", -1.0, 0.75)
		"breathe":
			stand(delta)
			turn(to, 0.9, delta)
			_tick -= delta
			if _tick <= 0.0:
				_tick = 0.42
				_struck = false
				blow(ember, 4.0, damage, 0.86)
			if st > 1.35:
				_breath.emitting = false
				_long = 1.8
				go("panting")
		"shaken", "panting":
			stand(delta, 10.0)
			if st > _long:
				rest = 0.5
				go("stalk")
		"heap":
			velocity.x = 0.0
			velocity.z = 0.0
			if st > _heap_long or _cuts >= 3:
				go("mend")
				Sfx.play("block", -4.0, 0.9)
				Sfx.play("rustle", -4.0, 0.8)
		"mend":
			stand(delta)
			if st > 0.9:
				frame = FRAME - 1
				open_cuts = 3
				_heap_long = 4.6
				_bond.on = true
				rest = 0.6
				go("stalk")
				Sfx.play("block", -2.0, 0.6)


## (Loose, it gives four cuts at the coal; it is the coal that decides when it has had enough, not the last pose.)
func felt(from: Node3D, dmg: int) -> void:
	if state == "heap":
		Sfx.play("flame", -5.0, 1.5)
		Sfx.play("hit", -2.0, 0.9)
		spark(from, Color(1.0, 0.7, 0.3), 18)
		_cuts += 1
		_recoil(from, 0.4)
		return
	super(from, dmg)


func die() -> void:
	super()
	_breath.emitting = false
	Sfx.play("flame", 0.0, 1.8)


func stance(delta: float) -> void:
	# (only when it has spent its fire, on a leap or a breath, is it loose enough in itself to be let go)
	_bond.enabled = _bond.on and state in ["shaken", "panting"]
	_eyed = maxf(0.0, _eyed - delta)
	var loose: bool = state == "heap"
	_apart = move_toward(_apart, 1.0 if loose else 0.0, delta * (5.0 if loose else 1.3))
	var pace: float = Vector2(velocity.x, velocity.z).length()
	_stride += pace * delta * 3.0
	var sw: float = sin(_stride) * minf(1.0, pace * 0.5)
	var bob: float = absf(cos(_stride)) * 0.05 * minf(1.0, pace * 0.5)
	var y: float = 0.80 + bob
	var tip := Vector3(sw * 0.05, 0, 0)
	var head := Vector3(0.05, sin(t * 1.3) * 0.12, 0)
	var jaw := 0.15 + 0.08 * sin(t * 7.0)
	var tail := Vector3(0, sin(t * 5.0) * 0.25, 0)
	var fore := sw * 0.75
	var hind := -sw * 0.75
	var rate := 14.0
	var g := 0.9 + 0.2 * sin(t * 6.0)
	match state:
		"idle":              # lying as they lay in the hearth
			y = 0.76
			head = Vector3(0.30, 0, 0)
			jaw = 0.0
			tail = Vector3(0.4, 0, 0)
			g = 0.35
		"wake":
			tip = Vector3(0.25 * sin(minf(st / 0.8, 1.0) * PI), 0, sin(st * 38.0) * 0.05)
			head = Vector3(-0.5, 0, sin(st * 30.0) * 0.25)
			jaw = 0.6
		"crouch":
			var k: float = smoothstep(0.0, 0.4, st)
			y = lerpf(0.80, 0.60, k)
			tip = Vector3(0.24 * k, 0, 0)
			fore = -0.85 * k
			hind = 0.35 * k
			head = Vector3(-0.35 * k, 0, 0)
			tail = Vector3(-0.5, sin(st * 26.0) * 0.4, 0)
			jaw = 0.15
			g = 1.3
		"leap":
			tip = Vector3(-0.30 if st < 0.2 else 0.18, 0, 0)
			fore = -1.15
			hind = 1.05
			head = Vector3(-0.15, 0, 0)
			jaw = 0.75
			rate = 24.0
			g = 1.6
		"draw":
			var k: float = smoothstep(0.0, 0.5, st)
			tip = Vector3(-0.42 * k, 0, 0)
			y = 0.80 - 0.10 * k
			fore = 0.38 * k
			hind = -0.75 * k
			head = Vector3(-0.45 * k, 0, 0)
			jaw = 0.1
			g = 1.0 + 3.0 * k
		"breathe":
			tip = Vector3(0.06, 0, sin(st * 40.0) * 0.012)
			head = Vector3(0.12, 0.16 * sin(st * 5.0), 0)
			jaw = 0.85
			fore = -0.2
			hind = 0.15
			g = 2.6
			rate = 20.0
		"shaken":
			var s: float = sin(st * 26.0) * maxf(0.0, 1.0 - st * 0.5)
			y = 0.70
			tip = Vector3(0.12, 0, s * 0.10)
			head = Vector3(0.25, s * 0.5, s * 0.55)
			fore = -0.35
			hind = 0.3
			jaw = 0.4
		"panting":
			var s: float = sin(st * 13.0)
			y = 0.72 + s * 0.02
			tip = Vector3(0.10, 0, 0)
			head = Vector3(0.45 + s * 0.05, 0, 0)
			jaw = 0.7 + s * 0.1
			fore = -0.30
			hind = 0.25
			g = 0.5
		"heap":
			g = 2.0 + sin(t * 9.0) * 0.8 + st * 0.4
		"mend":
			g = 2.4
	if _eyed > 0.0:
		# looked at with Rekindle in hand, the joins show: every piece of it lit at the edges, and rattling
		g += 1.2 + 0.6 * sin(t * 24.0)
		tip.z += sin(t * 47.0) * 0.03
		head.z += sin(t * 39.0) * 0.08
		if fmod(t, 0.2) < delta:
			puff(global_position + Vector3(0, 0.8, 0), Color(1.0, 0.75, 0.35), 4, 1.2, 0.08)
	glow = Color(0.9, 0.5, 0.2) * (0.35 + 0.15 * sin(t * 24.0)) if _eyed > 0.0 else Color(0, 0, 0)
	_ribs.set_shader_parameter("emission", Color(1.5, 0.42, 0.05) * g)
	_light.light_energy = 0.5 + g * 0.6
	bend(_jaw, Vector3(jaw, 0, 0), rate, delta)
	if _apart <= 0.0:
		_trunk.position = _trunk.position.lerp(Vector3(0, y, 0), 1.0 - exp(-rate * delta))
		bend(_trunk, tip, rate, delta)
		_head.position = _set[1].origin
		_tail.position = _set[2].origin
		bend(_head, head - Vector3(tip.x * 0.7, 0, 0), rate, delta)
		bend(_tail, tail, rate, delta)
		for i in 4:
			_legs[i].position = _set[i + 3].origin
			var way: float = (fore if i < 2 else hind) * (1.0 if i % 2 == 0 or pace < 0.5 or state in ["leap", "crouch"] else -1.0)
			bend(_legs[i], Vector3(way - _trunk.rotation.x, 0, 0), 20.0, delta)
	else:
		var k: float = smoothstep(0.0, 1.0, _apart)
		for i in _loose.size():
			var x: Transform3D = _set[i].interpolate_with(_strewn[i], k)
			x.origin.y += sin(k * PI) * (0.35 if i == 0 else 0.15)
			if loose and _apart >= 1.0 and st > 2.4:      # they are feeling for each other
				x.origin += Vector3(sin(t * 31.0 + i), absf(sin(t * 23.0 + i * 2.0)), cos(t * 29.0 + i)) * 0.012 * (st - 2.4)
			_loose[i].transform = x
	_coal.position = Vector3(0, lerpf(_trunk.position.y - 0.02, 0.22, smoothstep(0.0, 1.0, _apart)), 0.02)
	_coal.scale = Vector3.ONE * (1.0 + 0.55 * _apart + 0.05 * sin(t * 9.0))
	_coal.rotation.y += delta * _apart * 0.8
	head_y = lerpf(1.85, 1.05, _apart)


## What Rekindle takes hold of: the fire that holds it together. (It is never mended by her, only let go.)
class Bond extends Broken:
	var dog: EliteFiredog

	func show_ghost() -> void:
		if dog != null and is_instance_valid(dog):
			dog._eyed = 0.12
