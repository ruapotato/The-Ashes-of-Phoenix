class_name EliteMantis
extends FoeElite
## THE OLD PRAYER (the Heartwood) - a mantis that has knelt in the Mother Tree so long that the bark has grown over it.
## Two sickles folded under its chin, dead leaves for wings, and a hide of bark in two plates.
##   It opens its arms and shuts them like shears. It sways like a leaf and springs, both sickles first. A shield stops
##   either, and the bark turns every blade, and fire runs off it.
##   But it cannot leave a warm egg alone. Set one down and it forgets her: it creeps to the egg and kneels over it, and
##   holds it. Be born out of the egg then, and the fire of it bursts a plate of bark off and sends it reeling. That is
##   when it can be cut. With no bark left it is quick, and it can be cut like anything else.

var plates := 2
var _abdomen: Node3D
var _thorax: Node3D
var _head: Node3D
var _arms: Array[Node3D] = []
var _hooks: Array[Node3D] = []
var _legs: Array[Node3D] = []
var _bark: Array[Node3D] = []
var _wings: Array[Node3D] = []
var _stride := 0.0
var _long := 1.6
var _aim := Vector3.ZERO
var _egg_wait := 0.0
var _scorch := 0.0
var _again := false
var _creep := 0.0
var _held_at := Vector3.INF


func _init() -> void:
	super()
	death = "crumple"
	hp = 6
	thick = 0.5
	head_y = 2.35
	chips = Color(0.48, 0.34, 0.20)
	turn_rate = 3.6
	tells = {"spread": "shield", "shear": "shield", "sway": "shield", "spring": "shield"}
	openings = ["flung"]
	open_cuts = 3
	collider(capsule_shape(0.48, 1.9), Vector3(0, 0.95, 0))


func sculpt() -> void:
	var wood := Color(0.40, 0.29, 0.18)
	var dark := Color(0.20, 0.14, 0.10)
	var moss := Color(0.36, 0.46, 0.20)
	var pale := Color(0.72, 0.62, 0.40)
	var leaf := Color(0.58, 0.34, 0.14)
	var gold := Color(0.80, 0.56, 0.20)
	_abdomen = pivot(body, Vector3(0, 0.86, -0.12))
	part(_abdomen, shape("mantis_abdomen", func() -> Array:
		var b: Array = [bit(MeshKit.tube(PackedVector3Array([Vector3(0, 0.0, 0.18), Vector3(0, 0.02, -0.05), Vector3(0, -0.02, -0.40), Vector3(0, 0.04, -0.78), Vector3(0, 0.18, -1.08)]), [Vector2(0.10, 0.10), Vector2(0.20, 0.17), Vector2(0.27, 0.21), Vector2(0.20, 0.16), Vector2(0.04, 0.04)], 14), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, moss.darkened(0.2), pale.darkened(0.2))]
		for i in 7:
			var k: float = i / 6.0
			b.append(bit(MeshKit.ring(0.16 + 0.12 * sin(k * PI), 0.13 + 0.09 * sin(k * PI), Vector2(0.018, 0.026), 18, 5), Vector3(0, 0.02 + 0.10 * k * k - 0.03 * sin(k * PI), -0.12 - k * 0.76), Vector3.ONE, Vector3(PI * 0.5 + 0.18 * k, 0, 0), dark))
		return b), skin)
	# dead leaves, laid along its back
	for sx: float in [1.0, -1.0]:
		var w: Node3D = pivot(_abdomen, Vector3(sx * 0.07, 0.17, 0.05))
		part(w, shape("mantis_wing_%d" % int(sx), func() -> Array:
			var b: Array = []
			for i in 4:
				var x: float = sx * (0.02 + i * 0.065)
				b.append(blade(Vector3(x * 0.4, 0.02 - i * 0.012, 0), Vector3(x * 1.6, 0.05 - i * 0.05, -1.12 + i * 0.13), 0.17 - i * 0.012, leaf.lerp(dark, 0.18 * i), gold.lerp(leaf, 0.25 * i), Vector3(sx * 0.05, 0.10, 0), Vector3.RIGHT, 0.014, 0.6))
				b.append(stick(Vector3(x * 0.4, 0.04 - i * 0.012, -0.02), Vector3(x * 1.5, 0.075 - i * 0.05, -1.02 + i * 0.13), 0.014, 0.004, dark, Vector3(sx * 0.05, 0.10, 0), 5))
			return b), skin)
		_wings.append(w)
	_thorax = pivot(body, Vector3(0, 0.90, 0.08))
	part(_thorax, shape("mantis_thorax", func() -> Array:
		var b: Array = [bit(MeshKit.tube(PackedVector3Array([Vector3(0, -0.06, -0.14), Vector3(0, 0.18, 0.02), Vector3(0, 0.52, 0.12), Vector3(0, 0.84, 0.17), Vector3(0, 0.98, 0.19)]), [Vector2(0.13, 0.13), Vector2(0.15, 0.14), Vector2(0.115, 0.11), Vector2(0.15, 0.12), Vector2(0.06, 0.06)], 13), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, moss.darkened(0.25), pale.darkened(0.1))]
		for i in 6:
			b.append(stick(Vector3(-0.09, 0.16 + i * 0.12, 0.12 + i * 0.022), Vector3(0.09, 0.16 + i * 0.12, 0.12 + i * 0.022), 0.013, 0.013, dark, Vector3(0, -0.03, 0.045), 5))
		return b), skin)
	_head = pivot(_thorax, Vector3(0, 1.02, 0.20))
	part(_head, shape("mantis_head", func() -> Array:
		# a heart-shaped wedge with the point down, all eyes and no forehead
		var b: Array = [lump(Vector3(0, 0.06, 0.02), Vector3(0.20, 0.085, 0.10), moss, wood, 0.04), lump(Vector3(0, -0.04, 0.05), Vector3(0.115, 0.13, 0.085), moss.lightened(0.05), pale, 0.04)]
		for sx: float in [1.0, -1.0]:
			b.append(blade(Vector3(sx * 0.03, -0.13, 0.08), Vector3(sx * 0.012, -0.25, 0.13), 0.028, dark, pale, Vector3(sx * 0.04, 0, 0.02), Vector3.RIGHT, 0.02, 0.3))
			b.append(stick(Vector3(sx * 0.05, 0.12, 0.06), Vector3(sx * 0.44, 0.46, 0.18), 0.014, 0.004, dark, Vector3(sx * -0.02, 0.17, 0.06), 5))
			b.append(blade(Vector3(sx * 0.09, 0.11, -0.02), Vector3(sx * 0.16, 0.33, -0.10), 0.05, wood, dark, Vector3(0, 0, -0.02), Vector3.RIGHT, 0.03, 0.25))      # thorns of bark
		b.append(blade(Vector3(0, 0.12, 0.0), Vector3(0, 0.36, -0.10), 0.05, wood, dark, Vector3(0, 0, 0.02), Vector3.RIGHT, 0.03, 0.25))
		return b), skin)
	var eye := Mats.toon(Color(0.95, 0.85, 0.30), {"emission": Color(1.5, 1.15, 0.2), "outline": 0.008})
	for sx: float in [1.0, -1.0]:
		part(_head, WorldProps.ball(), eye, Vector3(sx * 0.18, 0.07, 0.055), Vector3(0.075, 0.10, 0.08), Vector3(0, 0, -sx * 0.5))
		part(_head, WorldProps.ball(), Mats.toon(Color(0.05, 0.03, 0.03), {"outline": 0.0}), Vector3(sx * 0.19, 0.06, 0.122), Vector3(0.016, 0.026, 0.014))
	for sx: float in [1.0, -1.0]:
		var arm: Node3D = pivot(_thorax, Vector3(sx * 0.13, 0.76, 0.18))
		part(arm, shape("mantis_arm_%d" % int(sx), func() -> Array:
			var b: Array = [lump(Vector3.ZERO, Vector3(0.085, 0.085, 0.085), wood), bit(MeshKit.tube(PackedVector3Array([Vector3.ZERO, Vector3(sx * 0.05, -0.22, 0.10), Vector3(sx * 0.07, -0.42, 0.26), Vector3(sx * 0.06, -0.52, 0.42)]), [0.055, 0.085, 0.080, 0.050], 10), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, moss, wood)]
			for i in 5:
				var k: float = 0.25 + i * 0.14
				b.append(blade(Vector3(sx * 0.055, -0.52 * k, 0.40 * k * k + 0.06), Vector3(sx * 0.02, -0.52 * k + 0.09, 0.40 * k * k + 0.17), 0.022, dark, pale, Vector3.ZERO, Vector3.RIGHT, 0.016, 0.3))
			return b), skin)
		_arms.append(arm)
		var hook: Node3D = pivot(arm, Vector3(sx * 0.06, -0.52, 0.42))
		part(hook, shape("mantis_hook_%d" % int(sx), func() -> Array:
			# the sickle: hinged at the elbow, shut upward against the arm
			var b: Array = [lump(Vector3.ZERO, Vector3(0.062, 0.062, 0.062), wood)]
			b.append(blade(Vector3(0, 0.0, 0.0), Vector3(-sx * 0.10, 0.86, 0.24), 0.030, wood, Color(0.92, 0.86, 0.66), Vector3(0, 0.06, 0.20), Vector3.RIGHT, 0.085, 0.3))
			for i in 7:
				var k: float = 0.12 + i * 0.10
				var c := Vector3(-sx * 0.10 * k, 0.86 * k, 0.24 * k + 0.55 * k * (1.0 - k))
				b.append(blade(c + Vector3(0, 0, -0.03), c + Vector3(-sx * 0.01, -0.03, -0.13), 0.020, dark, pale, Vector3.ZERO, Vector3.RIGHT, 0.016, 0.3))
			return b), skin)
		_hooks.append(hook)
		for j in 2:       # four long legs, out to the sides
			var leg: Node3D = pivot(body, Vector3(sx * 0.10, 0.86, 0.02 - j * 0.24))
			leg.set_meta("sx", sx)
			leg.set_meta("j", j)
			var fz: float = 0.34 if j == 0 else -0.50
			part(leg, shape("mantis_leg_%d_%d" % [int(sx), j], func() -> Array:
				var knee := Vector3(sx * 0.42, 0.24, fz * 0.55)
				var foot := Vector3(sx * 0.72, -0.84, fz)
				var b: Array = [stick(Vector3.ZERO, knee, 0.046, 0.034, moss, Vector3(0, 0.05, 0), 8, wood), lump(knee, Vector3.ONE * 0.048, dark), stick(knee, foot, 0.032, 0.018, wood, Vector3(sx * 0.05, 0, 0), 7, dark), stick(foot, foot + Vector3(sx * 0.10, -0.005, fz * 0.18), 0.018, 0.010, dark, Vector3(0, 0.02, 0), 5)]
				for i in 3:
					var c: Vector3 = knee.lerp(foot, 0.2 + i * 0.2)
					b.append(blade(c, c + Vector3(sx * 0.07, 0.05, 0), 0.016, dark, pale, Vector3.ZERO, Vector3.BACK, 0.012, 0.3))
				return b), skin)
			_legs.append(leg)
	# the bark: one plate over the breast and shoulders, one over the back
	for n in 2:
		var pl: Node3D = pivot(_thorax if n == 0 else _abdomen, Vector3.ZERO)
		part(pl, shape("mantis_bark_%d" % n, func() -> Array:
			var g := RandomNumberGenerator.new()
			g.seed = 50 + n
			var b: Array = []
			if n == 0:
				for i in 15:
					var a: float = (i % 5 - 2) * 0.52 + g.randf_range(-0.1, 0.1)
					var row: int = i / 5
					var y: float = 0.28 + row * 0.24
					var at := Vector3(sin(a) * 0.19, y, 0.07 + row * 0.03 + cos(a) * 0.15)
					b.append(bit(MeshKit.blob(60 + i, 0.30, 1.8), at, Vector3(0.10, 0.17, 0.045), Vector3(-0.12, a, g.randf_range(-0.2, 0.2)), wood, dark))
					b.append(stick(at + Vector3(sin(a) * 0.04, -0.12, cos(a) * 0.04), at + Vector3(sin(a) * 0.045, 0.13, cos(a) * 0.045), 0.015, 0.009, dark, Vector3(0.01, 0, 0.01), 4))
				for sx: float in [1.0, -1.0]:
					b.append(blade(Vector3(sx * 0.16, 0.80, 0.10), Vector3(sx * 0.42, 1.04, 0.0), 0.10, wood, dark, Vector3(0, 0.06, 0), Vector3.BACK, 0.05, 0.3))
				b.append(lump(Vector3(0.12, 0.56, 0.28), Vector3(0.08, 0.035, 0.05), Color(0.78, 0.52, 0.28), pale, 0.1, 9))      # a shelf of fungus
				b.append(lump(Vector3(0.14, 0.47, 0.27), Vector3(0.06, 0.028, 0.04), Color(0.78, 0.52, 0.28), pale, 0.1, 9))
			else:
				for i in 12:
					var a: float = (i % 3 - 1) * 0.8 + g.randf_range(-0.1, 0.1)
					var z: float = -0.02 - (i / 3) * 0.20
					var r0: float = 0.24 + 0.06 * sin(clampf(-z / 0.7, 0.0, 1.0) * PI)
					b.append(bit(MeshKit.blob(80 + i, 0.30, 1.8), Vector3(sin(a) * r0, 0.05 + cos(a) * r0 * 0.95, z), Vector3(0.15, 0.05, 0.15), Vector3(g.randf_range(-0.1, 0.1), 0, -a), wood, dark))
				for i in 6:
					b.append(lump(Vector3(g.randf_range(-0.14, 0.14), 0.31, -0.05 - i * 0.11), Vector3(0.07, 0.03, 0.07), moss.lightened(0.05), moss, 0.2, 3 + i))
			return b), skin)
		_bark.append(pl)


func wake() -> void:
	Sfx.play("rustle", -2.0, 0.7)
	Sfx.play("step_wood", -4.0, 1.6)


func armour(_from: Node3D, dmg: int) -> int:
	return dmg if state == "flung" or plates <= 0 else 0


func turned(from: Node3D) -> void:
	Sfx.play("step_wood", 0.0, 0.7)
	Sfx.play("block", -14.0, 0.8)
	_recoil(from, 0.4)
	spark(from, chips, 8)


func _split() -> void:
	if plates <= 0:
		return
	plates -= 1
	_bark[plates].visible = false
	Sfx.play("step_wood", 2.0, 0.45)
	Sfx.play("hit", -2.0, 0.8)
	puff(_bark[plates].global_position + Vector3(0, 0.5, 0), chips, 26, 4.2, 0.2)


## Fire on bark: it smokes, and it minds it no more than that. Unless it is the egg it was holding that has burst.
func scorched() -> void:
	if _scorch > 0.0:
		return
	_scorch = 1.5
	puff(global_position + Vector3(0, 1.2, 0), Color(0.35, 0.32, 0.30), 14, 1.6, 0.3)
	Sfx.play("flame", -9.0, 1.4)


func on_flare(at: Vector3) -> void:
	if dying:
		return
	if state == "cradle" and at.distance_to(global_position + Vector3(0, 0.8, 0)) < 3.0 and ember_hatched():
		_burst()
		return
	super(at)


## She came out of the egg it was holding, just now.
func ember_hatched() -> bool:
	return _seen != null and _seen.hatching or _seen != null and _seen.global_position.distance_to(_held_at) < 2.2


func _burst() -> void:
	_split()
	_long = 2.8
	var away: Vector3 = global_position - _held_at
	away.y = 0.0
	velocity = (away.normalized() if away.length() > 0.05 else -global_basis.z) * 3.0 + Vector3(0, 3.0, 0)
	go("flung")
	Sfx.play("flame", -1.0, 0.9)
	Sfx.play("chirp", -4.0, 0.35)
	puff(global_position + Vector3(0, 1.0, 0), Color(1.0, 0.6, 0.2), 30, 4.0, 0.18)


## Where the egg is that it wants, or Vector3.INF.
func egg_wanted() -> Vector3:
	var egg: PhoenixEgg = PhoenixEgg.out(get_tree())
	if egg == null or _egg_wait > 0.0 or absf(egg.global_position.y - global_position.y) > 1.5:
		return Vector3.INF
	if Vector2(egg.global_position.x - home.x, egg.global_position.z - home.z).length() > roam + 1.5:
		return Vector3.INF
	return egg.global_position


func stalk(delta: float, ember: EmberPlayer, to: Vector3, dist: float) -> void:
	var quick: float = 1.35 if plates <= 0 else 1.0
	_scorch = maxf(0.0, _scorch - delta)
	_egg_wait = maxf(0.0, _egg_wait - delta)
	var egg_at: Vector3 = egg_wanted()
	if egg_at != Vector3.INF:
		var way: Vector3 = egg_at - global_position
		way.y = 0.0
		if way.length() < 12.0:
			# it creeps to it, low, and forgets her altogether
			turn(way, 5.0, delta)
			walk(way, 2.6, delta)
			_creep = 1.0
			if way.length() < 1.05:
				_long = 7.0
				_held_at = egg_at
				go("cradle")
				Sfx.play("chirp", -10.0, 0.4)
				Sfx.play("rustle", -6.0, 0.5)
			return
	_creep = 0.0
	prowl(to, dist, 3.2, 2.9 * quick, delta)
	if rest > 0.0 or st < 0.3 or not in_front(to, 0.7):
		return
	if dist < 3.6 and rng.randf() < 0.6:
		if begin("spread"):
			_again = plates <= 0
			Sfx.play("rustle", -6.0, 1.3)
	elif dist > 2.4 and dist < 6.5 and rng.randf() < 0.12:
		if begin("sway"):
			Sfx.play("rustle", -5.0, 0.8)


func act(delta: float, ember: EmberPlayer, to: Vector3, dist: float) -> void:
	_scorch = maxf(0.0, _scorch - delta)
	match state:
		"spread":
			turn(to, 3.6, delta)
			walk(to, 2.2 if dist > 1.9 else 0.0, delta)
			if st > (0.72 if plates > 0 else 0.58):
				go("shear")
				velocity = global_basis.z * 3.6
				Sfx.play("swing", -1.0, 1.25)
		"shear":
			stand(delta)
			if st > 0.07:
				var got: String = blow(ember, 2.45, damage, 0.3)
				if got == "hit":
					rest = 1.2
					go("recover")
					return
				if got == "blocked":
					if _again:
						_again = false
						go("spread")
						return
					rest = 0.7
					velocity = -global_basis.z * 3.5
					go("recover")
					Sfx.play("step_wood", 0.0, 0.8)
					return
			if st > 0.22:
				rest = 0.6
				go("recover")
		"sway":
			stand(delta)
			turn(to, 4.0, delta)
			if st > 0.85:
				var off: Vector3 = ember.global_position - home
				off.y = 0.0
				_aim = home + off.limit_length(roam - 0.3)
				go("spring")
				velocity.y = 5.4
				Sfx.play("swing", -1.0, 0.7)
		"spring":
			var left: Vector3 = _aim - global_position
			left.y = 0.0
			var v: Vector3 = (left / maxf(0.09, 0.52 - st)).limit_length(13.0)
			velocity.x = v.x
			velocity.z = v.z
			var got2: String = blow(ember, 1.35, damage, 0.1) if st > 0.12 else ""
			if got2 == "hit":
				rest = 1.2
				velocity.x = 0.0
				velocity.z = 0.0
				go("recover")
			elif got2 == "blocked" or st > 0.2 and is_on_floor():
				_long = 0.9
				velocity.x = 0.0
				velocity.z = 0.0
				go("stuck")
				Sfx.play("step_wood", 0.0, 0.5)
				Sfx.play("stone", -7.0, 2.2)
				puff(global_position + global_basis.z * 0.8 + Vector3(0, 0.1, 0), chips, 14, 3.0, 0.16)
			elif st > 1.4:
				go("recover")
		"smoulder":
			var a: float = st * 5.0
			walk(Vector3(cos(a), 0, sin(a)), 2.4, delta)
			if st > _long:
				go("recover")
		"cradle":
			stand(delta)
			var egg: PhoenixEgg = PhoenixEgg.out(get_tree())
			if egg != null:
				turn(egg.global_position - global_position, 4.0, delta)
				if fmod(st, 1.1) < delta:
					Sfx.play("chirp", -16.0, 0.35)
			if egg == null and st > 0.3 or st > _long:
				_egg_wait = 2.5
				rest = 0.4
				go("recover")
		"stuck", "flung":
			stand(delta, 9.0)
			if st > _long:
				rest = 0.35
				go("recover")


func go(next: String) -> void:
	if state == "cradle" and next != "cradle":
		_egg_wait = maxf(_egg_wait, 2.5)
	super(next)


func stance(delta: float) -> void:
	var pace: float = Vector2(velocity.x, velocity.z).length()
	_stride += pace * delta * 3.2
	var rock: float = sin(t * 2.2) * 0.05          # it is never quite still: a leaf in no wind
	var y := 0.0
	var tip := Vector3(0.05 + rock, 0, rock * 0.8)
	var arm := Vector3(-0.55, 0, 0)                  # in prayer
	var hook := Vector3(-0.10, 0, 0)
	var out := 0.0                                   # arms swung away from each other
	var head := Vector3(0.1, sin(t * 0.9) * 0.35, sin(t * 0.6) * 0.12)
	var wing := 0.0
	var tail := rock * 0.6
	var rate := 11.0
	match state:
		"idle":
			head = Vector3(0.45, 0, 0)
			tip = Vector3(0.10 + rock * 0.5, 0, 0)
		"wake":
			wing = sin(minf(st / 0.9, 1.0) * PI)
			out = 0.9 * wing
			tip = Vector3(-0.25 * wing, 0, 0)
			head = Vector3(-0.2, 0, 0.5 * sin(st * 5.0))
		"spread":
			var k: float = smoothstep(0.0, 0.5, st)
			out = 1.35 * k
			arm = Vector3(-1.05 * k - 0.2, 0, 0)
			hook = Vector3(0.75 * k, 0, 0)
			tip = Vector3(-0.22 * k, 0, 0)
			wing = 0.7 * k
			head = Vector3(-0.1, 0, 0)
		"shear":
			out = -0.35
			arm = Vector3(-0.75, 0, 0)
			hook = Vector3(1.25, 0, 0)
			tip = Vector3(0.50, 0, 0)
			rate = 34.0
		"sway":
			var s: float = sin(st * 9.0)
			tip = Vector3(-0.30, 0, 0.26 * s)
			y = -0.28 * smoothstep(0.0, 0.5, st)
			head = Vector3(0.1, 0, -0.26 * s)
			arm = Vector3(-1.1, 0, 0)
			hook = Vector3(0.2, 0, 0)
			wing = 0.25 + 0.12 * absf(s)
		"spring":
			tip = Vector3(0.55, 0, 0)
			arm = Vector3(-1.35, 0, 0)
			hook = Vector3(1.15, 0, 0)
			wing = 1.0 + 0.2 * sin(st * 40.0)
			tail = 0.3
			rate = 26.0
		"stuck":
			var tug: float = maxf(0.0, sin(st * 10.0))
			tip = Vector3(0.92 - 0.12 * tug, 0, 0.05 * sin(st * 5.0))
			arm = Vector3(-0.35, 0, 0)
			hook = Vector3(1.75, 0, 0)
			head = Vector3(-0.6, 0.3 * sin(st * 10.0), 0)
			y = -0.18 + 0.05 * tug
			wing = 0.35 * tug
			tail = 0.25
			rate = 22.0
		"flung":
			out = 1.5
			arm = Vector3(-1.6 + 0.2 * sin(st * 7.0), 0, 0)
			hook = Vector3(0.9, 0, 0)
			tip = Vector3(-0.42, 0, 0.14 * sin(st * 5.0))
			head = Vector3(-0.3, 0, 0.4 * sin(st * 6.0))
			wing = 0.9
			rate = 16.0
		"smoulder":
			out = 0.9 + 0.4 * sin(st * 17.0)
			arm = Vector3(-1.4, 0, 0)
			hook = Vector3(0.6, 0, 0)
			wing = 0.8 + 0.4 * sin(st * 30.0)
			head = Vector3(-0.4, 0, 0.4 * sin(st * 12.0))
		"cradle":
			tip = Vector3(0.95, 0, rock * 2.0)
			out = 0.5
			arm = Vector3(-0.25, 0, 0)
			hook = Vector3(0.9, 0, 0)
			head = Vector3(0.1, 0, 0.3 * sin(st * 2.0))
			y = -0.22
	glow = Color(0.6, 0.18, 0.02) * (0.6 + 0.4 * sin(t * 18.0)) if state == "smoulder" else Color(0, 0, 0)
	y += absf(sin(_stride * 1.0)) * 0.03 * minf(1.0, pace)
	_thorax.position.y = near_to(_thorax.position.y, 0.90 + y, rate, delta)
	_abdomen.position.y = near_to(_abdomen.position.y, 0.86 + y, rate, delta)
	bend(_thorax, tip, rate, delta)
	bend(_abdomen, Vector3(tail - tip.x * 0.12, 0, 0), rate, delta)
	bend(_head, head - Vector3(tip.x * 0.6, 0, 0), rate, delta)
	for i in 2:
		var s: float = 1.0 if i == 0 else -1.0
		bend(_arms[i], arm + Vector3(0, s * out, 0), rate, delta)
		bend(_hooks[i], hook, rate, delta)
		bend(_wings[i], Vector3(0.75 * wing, s * 0.75 * wing, s * 0.5 * wing), rate, delta)
	for l: Node3D in _legs:
		var s: float = l.get_meta("sx")
		var j: int = l.get_meta("j")
		var ph: float = _stride + (0.0 if (s > 0.0) == (j == 0) else PI)
		var k: float = minf(1.0, pace * 0.6)
		l.position.y = _abdomen.position.y
		# planted feet: the leg folds outward as the body sinks
		l.rotation = Vector3(0, s * sin(ph) * 0.28 * k, s * (maxf(0.0, cos(ph)) * 0.22 * k - (l.position.y - 0.86) * 1.1))
