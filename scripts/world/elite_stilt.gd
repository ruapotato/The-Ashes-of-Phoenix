class_name EliteStilt
extends FoeElite
## THE STILT (the Shrine) - a heron as tall as a door, made of bronze and reeds to stand in the keepers' garden, and very
## patient. It carries one wing before it like a pavise, and a blade slides off it.
##   It draws its neck back, and stabs - and then it stabs AGAIN. Whoever drops her shield to answer the first is there for
##   the second. Caught on a shield, the second jars it to the knees; let past, its beak sticks in the floor. Crowded, or
##   come at from behind, it throws both wings wide and beats her off. Left alone, it goes up and comes down where she is.
##   A burst of fire, or a bolt, sets light to the reeds: then it thinks about nothing else for a while.

var _hips: Node3D
var _neck: Node3D
var _bend_: Node3D
var _head: Node3D
var _wings: Array[Node3D] = []
var _legs: Array[Node3D] = []
var _shins: Array[Node3D] = []
var _stride := 0.0
var _mark: MeshInstance3D
var _from := Vector3.ZERO
var _aim := Vector3.ZERO
var _burnt := 0.0
var _smoke: CPUParticles3D
var _long := 2.0


func _init() -> void:
	super()
	death = "crumple"
	hp = 6
	thick = 0.45
	head_y = 2.75
	chips = Color(0.45, 0.62, 0.48)
	turn_rate = 3.2
	tells = {"draw": "shield", "stab": "shield", "again": "shield", "stab2": "shield", "spread": "shield", "beat": "shield", "crouch": "shield", "over": "shield"}
	openings = ["jarred", "stuck", "ablaze"]
	collider(capsule_shape(0.42, 2.2), Vector3(0, 1.1, 0))


func sculpt() -> void:
	var bronze := Color(0.50, 0.40, 0.20)
	var verd := Color(0.26, 0.50, 0.42)
	var pale := Color(0.55, 0.72, 0.60)
	var reed := Color(0.62, 0.56, 0.28)
	var green := Color(0.30, 0.42, 0.22)
	var black := Color(0.12, 0.15, 0.17)
	_hips = pivot(body, Vector3(0, 1.22, 0))
	part(_hips, shape("stilt_body", func() -> Array:
		var g := RandomNumberGenerator.new()
		g.seed = 12
		var b: Array = [lump(Vector3(0, 0.14, -0.06), Vector3(0.27, 0.28, 0.50), verd, bronze, 0.05, 4, Vector3(-0.28, 0, 0))]
		# feathers of beaten bronze, laid like tiles, breast to tail
		for row in 7:
			for i in 9:
				var a: float = (i - 4) * 0.36 + 0.18 * (row % 2)
				var z: float = 0.36 - row * 0.13
				var w: float = sqrt(maxf(0.05, 1.0 - pow((z + 0.06) / 0.54, 2.0)))
				var at := Vector3(sin(a) * 0.29 * w, 0.14 + cos(a) * 0.29 * w + z * 0.26, z)
				var out := Vector3(sin(a), cos(a), 0.0)
				b.append(blade(at, at + Vector3(sin(a) * 0.04, 0.01 + cos(a) * 0.02, -0.20), 0.082, verd.lerp(bronze, g.randf() * 0.6), pale.lerp(bronze, g.randf()), out * 0.03, out.cross(Vector3.BACK), 0.012, 0.55))
		for i in 15:      # the tail: cut reeds, bound with cord
			var a: float = (i - 7) * 0.10
			b.append(blade(Vector3(sin(a) * 0.10, 0.06, -0.42), Vector3(sin(a) * 0.62, -0.10 + g.randf_range(-0.12, 0.14), -0.98 + absf(a) * 0.25), 0.04, green, reed, Vector3(0, 0.07, 0), Vector3.RIGHT, 0.012, 0.6))
		b.append(bit(MeshKit.ring(0.14, 0.10, Vector2(0.03, 0.03), 16, 6), Vector3(0, 0.05, -0.47), Vector3.ONE, Vector3(1.3, 0, 0), reed.darkened(0.3)))
		for i in 9:       # and a bib of them at the breast
			var a: float = (i - 4) * 0.16
			b.append(blade(Vector3(sin(a) * 0.15, 0.24, 0.40), Vector3(sin(a) * 0.32, -0.28 + g.randf_range(-0.08, 0.06), 0.40 - absf(a) * 0.12), 0.034, reed, green, Vector3(0, 0, 0.09), Vector3.RIGHT, 0.010, 0.5))
		return b), skin)
	_neck = pivot(_hips, Vector3(0, 0.30, 0.36))
	part(_neck, shape("stilt_neck", func() -> Array:
		var b: Array = [bit(MeshKit.tube(PackedVector3Array([Vector3(0, -0.10, -0.10), Vector3(0, 0.10, 0.0), Vector3(0, 0.34, 0.02), Vector3(0, 0.62, 0)]), [0.15, 0.12, 0.088, 0.075], 12), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, verd, pale)]
		for i in 7:
			b.append(bit(MeshKit.ring(0.106 - i * 0.004, 0.106 - i * 0.004, Vector2(0.014, 0.02), 16, 5), Vector3(0, 0.12 + i * 0.075, 0.006), Vector3.ONE, Vector3.ZERO, bronze.lightened(0.1 * (i % 2))))
		return b), skin)
	_bend_ = pivot(_neck, Vector3(0, 0.62, 0))
	part(_bend_, shape("stilt_neck2", func() -> Array:
		var b: Array = [lump(Vector3.ZERO, Vector3(0.088, 0.088, 0.088), bronze), bit(MeshKit.tube(PackedVector3Array([Vector3.ZERO, Vector3(0, 0.30, 0.0), Vector3(0, 0.58, 0)]), [0.074, 0.062, 0.066], 12), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, pale, verd)]
		for i in 6:
			b.append(bit(MeshKit.ring(0.076, 0.076, Vector2(0.012, 0.018), 14, 5), Vector3(0, 0.08 + i * 0.08, 0), Vector3.ONE, Vector3.ZERO, bronze.lightened(0.1 * (i % 2))))
		return b), skin)
	_head = pivot(_bend_, Vector3(0, 0.62, 0))
	part(_head, shape("stilt_head", func() -> Array:
		var b: Array = [lump(Vector3(0, 0.02, 0.04), Vector3(0.11, 0.115, 0.18), pale, verd, 0.04)]
		# the beak: two long blades of bronze, and it is not for show
		b.append(blade(Vector3(0, 0.035, 0.16), Vector3(0, -0.01, 0.92), 0.062, bronze.lightened(0.25), Color(0.85, 0.72, 0.42), Vector3(0, 0.02, 0), Vector3.RIGHT, 0.045, 0.15))
		b.append(blade(Vector3(0, -0.03, 0.15), Vector3(0, -0.03, 0.84), 0.05, bronze, bronze.lightened(0.2), Vector3(0, -0.015, 0), Vector3.RIGHT, 0.030, 0.15))
		for sx: float in [1.0, -1.0]:
			b.append(blade(Vector3(sx * 0.09, 0.05, 0.14), Vector3(sx * 0.05, 0.10, -0.56), 0.05, black, black.lightened(0.1), Vector3(sx * 0.03, 0.06, 0), Vector3.UP, 0.012, 0.3))
			b.append(blade(Vector3(sx * 0.02, 0.10, -0.06), Vector3(sx * 0.07, 0.02, -0.72), 0.022, black, pale, Vector3(0, 0.12, 0), Vector3.RIGHT, 0.010, 0.4))
			b.append(bit(MeshKit.ring(0.05, 0.05, Vector2(0.012, 0.014), 14, 5), Vector3(sx * 0.103, 0.045, 0.11), Vector3.ONE, Vector3(0, 0, PI * 0.5), bronze.lightened(0.3)))
		return b), skin)
	var eye := Mats.toon(Color(1.0, 0.85, 0.35), {"emission": Color(1.8, 1.2, 0.25), "outline": 0.0})
	for sx: float in [1.0, -1.0]:
		part(_head, WorldProps.ball(), eye, Vector3(sx * 0.098, 0.045, 0.11), Vector3(0.022, 0.036, 0.036))
	for sx: float in [1.0, -1.0]:
		var w: Node3D = pivot(_hips, Vector3(sx * 0.25, 0.26, 0.16))
		part(w, shape("stilt_wing_%d" % int(sx), func() -> Array:
			# folded it hangs down before her like a shield; open it is as wide as a gate. (modelled hanging, facing +Z)
			var g := RandomNumberGenerator.new()
			g.seed = 5
			var b: Array = [stick(Vector3.ZERO, Vector3(sx * 0.10, 0.10, 0.06), 0.075, 0.06, verd, Vector3.ZERO, 8), stick(Vector3(sx * 0.10, 0.10, 0.06), Vector3(sx * 0.62, 0.02, 0.06), 0.06, 0.032, bronze, Vector3(0, 0.05, 0), 8)]
			for row in 3:
				var n: int = 8 - row
				for i in n:
					var k: float = float(i) / float(n - 1)
					var root := Vector3(sx * lerpf(0.02, 0.60, k), 0.08 - 0.05 * k, 0.05 + row * 0.022)
					var drop_: float = [0.98, 0.62, 0.34][row] * (0.72 + 0.28 * sin(k * PI * 0.8 + 0.5))
					b.append(blade(root, root + Vector3(sx * (0.02 + 0.10 * k), -drop_, 0.0), 0.105 - row * 0.012, verd.lerp(black, 0.35 if row == 0 else 0.0), (pale if row else verd).lerp(bronze, g.randf() * 0.5), Vector3(0, 0, 0.05), Vector3.RIGHT, 0.012, 0.6))
			for i in 4:
				b.append(lump(Vector3(sx * (0.12 + i * 0.14), 0.08 - i * 0.012, 0.115), Vector3.ONE * 0.024, bronze.lightened(0.3)))
			return b), skin)
		_wings.append(w)
		var leg: Node3D = pivot(body, Vector3(sx * 0.13, 1.20, -0.04))
		part(leg, shape("stilt_thigh", func() -> Array:
			var b: Array = [lump(Vector3(0, -0.02, 0), Vector3(0.10, 0.17, 0.12), verd, bronze), stick(Vector3(0, -0.08, 0), Vector3(0, -0.60, -0.05), 0.055, 0.034, bronze, Vector3.ZERO, 9), lump(Vector3(0, -0.60, -0.05), Vector3(0.055, 0.055, 0.055), verd)]
			for i in 7:
				var a: float = TAU * i / 7.0
				b.append(blade(Vector3(sin(a) * 0.08, -0.05, cos(a) * 0.09), Vector3(sin(a) * 0.075, -0.33, cos(a) * 0.075), 0.03, reed, green, Vector3(sin(a), 0, cos(a)) * 0.03, Vector3(cos(a), 0, -sin(a)), 0.01, 0.5))
			return b), skin)
		_legs.append(leg)
		var shin: Node3D = pivot(leg, Vector3(0, -0.60, -0.05))
		part(shin, shape("stilt_shin", func() -> Array:
			var b: Array = [stick(Vector3.ZERO, Vector3(0, -0.55, 0.05), 0.032, 0.030, bronze, Vector3.ZERO, 8, verd)]
			for a: float in [0.0, 0.65, -0.65, PI]:
				var long: float = 0.27 if a != PI else 0.16
				b.append(stick(Vector3(0, -0.55, 0.05), Vector3(sin(a) * long, -0.585, 0.05 + cos(a) * long), 0.028, 0.012, bronze, Vector3(0, 0.03, 0), 6, verd))
			return b), skin)
		_shins.append(shin)
	_smoke = motes(Color(1.0, 0.55, 0.15), 26, 2.2, 0.28, 0.7)
	_smoke.position = Vector3(0, 0.3, -0.3)
	_hips.add_child(_smoke)
	_mark = blot(Color(0.02, 0.05, 0.08, 0.6))
	_mark.visible = false
	add_child(_mark)


func wake() -> void:
	Sfx.play("chirp", -4.0, 0.28)
	Sfx.play("swing", -8.0, 0.5)


func scorched() -> void:
	if _burnt > 0.0:
		return
	_burnt = 9.0
	_mark.visible = false
	_long = 2.4
	go("ablaze")
	Sfx.play("flame", -3.0, 1.2)
	Sfx.play("chirp", -3.0, 0.4)


func armour(from: Node3D, dmg: int) -> int:
	return dmg if state in openings or is_behind(from) else 0


func felt(from: Node3D, dmg: int) -> void:
	super(from, dmg)
	if not state in openings and hp > 0 and not state in ["over", "crouch"]:
		go("spread")          # it does not like anybody back there
		rest = 0.4


func stalk(delta: float, ember: EmberPlayer, to: Vector3, dist: float) -> void:
	_burnt = maxf(0.0, _burnt - delta)
	prowl(to, dist, 2.9, 2.7, delta)
	if rest > 0.0 or st < 0.3:
		return
	if dist < 1.7 or dist < 2.6 and is_behind(ember, 0.0):
		if begin("spread"):
			Sfx.play("swing", -6.0, 0.6)
	elif dist < 3.4 and in_front(to, 0.85):
		if begin("draw"):
			Sfx.play("chirp", -9.0, 0.45)
	elif dist > 4.2 and dist < 8.0 and rng.randf() < 0.025:
		if begin("crouch"):
			Sfx.play("swing", -8.0, 0.45)


func act(delta: float, ember: EmberPlayer, to: Vector3, dist: float) -> void:
	_burnt = maxf(0.0, _burnt - delta)
	match state:
		"draw", "again":
			walk(to, 1.6 if dist > 2.2 else 0.0, delta)
			turn(to, 4.0, delta)
			if st > (0.72 if state == "draw" else 0.55):
				go("stab" if state == "draw" else "stab2")
				velocity = global_basis.z * 2.6
				Sfx.play("swing", -3.0, 1.1 if state == "stab" else 0.85)
		"stab", "stab2":
			stand(delta, 10.0)
			var first: bool = state == "stab"
			if st > 0.07:
				var got: String = blow(ember, 2.85, damage, 0.86)
				if got == "hit":
					rest = 1.3
					go("recover")
					return
				if got == "blocked" and not first:
					_long = 2.1
					velocity = -global_basis.z * 2.0
					go("jarred")
					Sfx.play("block", -3.0, 0.5)
					return
			if st > 0.20:
				if first:
					go("again")
				else:
					_long = 1.6
					go("stuck")
					Sfx.play("step_wood", -2.0, 1.4)
					puff(global_position + global_basis.z * 1.7 + Vector3(0, 0.1, 0), chips, 10, 2.4, 0.14)
		"spread":
			stand(delta)
			if st > 0.62:
				go("beat")
				Sfx.play("swing", 0.0, 0.42)
		"beat":
			stand(delta)
			var got2: String = blow(ember, 2.2, damage, -1.0)
			if got2 != "" or st > 0.22:
				rest = 0.8
				go("recover")
		"crouch":
			stand(delta)
			turn(to, 4.0, delta)
			_aim = ember.global_position
			if st > 0.6:
				_from = global_position
				var off: Vector3 = _aim - home
				off.y = 0.0
				_aim = home + off.limit_length(roam - 0.3)
				go("over")
				velocity.y = 9.0
				Sfx.play("swing", -2.0, 0.4)
		"over":
			# up, and down where she was
			var left: Vector3 = _aim - global_position
			left.y = 0.0
			velocity.x = left.x / maxf(0.12, 0.92 - st)
			velocity.z = left.z / maxf(0.12, 0.92 - st)
			velocity = Vector3(velocity.x, velocity.y, velocity.z).limit_length(13.0)
			var under: Dictionary = floor_at(_aim, 1.5, 3.0)
			_mark.visible = not under.is_empty()
			if _mark.visible:
				lay(_mark, under, 0.5 + 0.7 * minf(1.0, st / 0.8))
			if st > 0.3 and is_on_floor():
				_mark.visible = false
				velocity = Vector3.ZERO
				var got3: String = blow(ember, 1.7, damage, -1.0)
				Sfx.play("stone", -4.0, 2.0)
				puff(global_position + Vector3(0, 0.1, 0), Color(0.6, 0.62, 0.6), 18, 3.2, 0.2)
				_long = 2.0 if got3 == "blocked" else 1.1
				go("recover" if got3 == "hit" else "jarred")
			elif st > 1.6:
				_mark.visible = false
				go("recover")
		"ablaze":
			var a: float = st * 4.0
			walk(Vector3(sin(a), 0, cos(a)), 2.2, delta)
			turn(Vector3(sin(a), 0, cos(a)), 6.0, delta)
			if st > _long:
				go("recover")
		"jarred", "stuck":
			stand(delta, 9.0)
			if st > _long:
				rest = 0.5
				go("recover")


func die() -> void:
	super()
	_mark.visible = false
	_smoke.emitting = false


func stance(delta: float) -> void:
	var pace: float = Vector2(velocity.x, velocity.z).length()
	_stride += pace * delta * 3.0
	var sw: float = sin(_stride) * minf(1.0, pace * 0.6)
	var y: float = 1.22 + sin(t * 1.8) * 0.012 + absf(cos(_stride)) * 0.03 * minf(1.0, pace)
	var tip := 0.0
	# neck joints: an S at rest, a spear when it strikes
	var n1 := -0.55
	var n2 := 0.95
	var hd := -0.36 + sin(t * 1.1) * 0.05
	var wing0 := Vector3(0, -1.35, 0.10)            # the pavise: swung round in front of the breast
	var wing1 := Vector3(0.1, 1.25, 0.05)           # the other, along its side
	var rate := 11.0
	var knee := 0.12
	_smoke.emitting = state == "ablaze"
	match state:
		"idle":
			n1 = -0.75
			n2 = 1.5
			hd = -0.5
		"wake":
			var k: float = sin(minf(st / 0.8, 1.0) * PI)
			wing0 = Vector3(0, 0.1, 1.5 * k)
			wing1 = Vector3(0, -0.1, -1.5 * k)
			n1 = -0.1
			n2 = 0.1
			hd = -0.5 * k
		"draw", "again":
			var k: float = smoothstep(0.0, 0.45, st)
			n1 = lerpf(-0.55, -1.20, k)
			n2 = lerpf(0.95, 2.05, k)
			hd = lerpf(-0.36, -0.80, k)
			tip = -0.14 * k
			rate = 14.0
		"stab", "stab2":
			n1 = 1.05
			n2 = 0.22
			hd = -1.12 + 1.25
			tip = 0.34
			y = 1.08
			knee = 0.35
			rate = 40.0
		"stuck":
			var tug: float = maxf(0.0, sin(st * 12.0))
			n1 = 1.35 - tug * 0.10
			n2 = 0.45
			hd = 0.62
			tip = 0.46 - tug * 0.08
			y = 0.98 + tug * 0.04
			knee = 0.5
			wing0 = Vector3(0, -0.2, 0.9 + tug * 0.3)
			wing1 = Vector3(0, 0.2, -0.9 - tug * 0.3)
			rate = 22.0
		"spread":
			var k: float = smoothstep(0.0, 0.4, st)
			wing0 = Vector3(0, 0.35 * k, 1.75 * k)
			wing1 = Vector3(0, -0.35 * k, -1.75 * k)
			n1 = -0.9
			n2 = 1.2
			y = 1.27
		"beat":
			wing0 = Vector3(-0.4, -0.9, 0.55)
			wing1 = Vector3(-0.4, 0.9, -0.55)
			rate = 36.0
		"crouch":
			y = 0.86
			knee = 0.85
			tip = 0.12
			wing0 = Vector3(0, 0.2, 1.0)
			wing1 = Vector3(0, -0.2, -1.0)
		"over":
			var fl: float = sin(st * 16.0)
			wing0 = Vector3(0, 0.1, 1.55 + fl * 0.45)
			wing1 = Vector3(0, -0.1, -1.55 - fl * 0.45)
			n1 = 0.75
			n2 = 0.3
			hd = 1.1
			tip = 0.3
			knee = 0.7
			rate = 18.0
		"jarred":
			y = 0.72 + 0.03 * sin(st * 6.0)
			knee = 1.12
			n1 = 0.9 + 0.12 * sin(st * 5.0)
			n2 = 0.7
			hd = -0.2 + 0.3 * sin(st * 5.0 + 1.0)
			tip = 0.1
			wing0 = Vector3(0.1, 0.2, 0.75)
			wing1 = Vector3(0.1, -0.2, -0.75)
			rate = 15.0
		"ablaze":
			var fl: float = sin(st * 21.0)
			wing0 = Vector3(0, 0, 1.3 + fl * 0.6)
			wing1 = Vector3(0, 0, -1.3 - fl * 0.6)
			n1 = -0.3 + 0.3 * sin(st * 9.0)
			n2 = 0.2
			hd = -0.7
			rate = 22.0
	glow = Color(0.9, 0.3, 0.05) * (0.6 + 0.4 * sin(t * 20.0)) if state == "ablaze" else Color(0, 0, 0)
	_hips.position.y = near_to(_hips.position.y, y, rate, delta)
	bend(_hips, Vector3(tip, 0, sw * 0.03), rate, delta)
	bend(_neck, Vector3(n1, 0, 0), rate, delta)
	bend(_bend_, Vector3(n2, 0, 0), rate, delta)
	bend(_head, Vector3(hd, sin(t * 0.7) * 0.15 if state == "stalk" else 0.0, 0), rate, delta)
	bend(_wings[0], wing0, rate, delta)
	bend(_wings[1], wing1, rate, delta)
	for i in 2:
		var s: float = 1.0 if i == 0 else -1.0
		var lift: float = maxf(0.0, cos(_stride + (0.0 if i == 0 else PI))) * minf(1.0, pace * 0.5)
		if state == "idle" and i == 1:
			lift = 1.6                 # it stands on one leg, as they do
		# thigh forward by the knee's bend, shin back by twice that: the foot stays under it
		var k: float = _legs[i].get_meta("knee", 0.1)
		k = near_to(k, knee, rate, delta)
		_legs[i].set_meta("knee", k)
		_legs[i].position.y = _hips.position.y - 0.02
		_legs[i].rotation.x = near_to(_legs[i].rotation.x, k + sw * s * 0.5 - lift * 0.55, 20.0, delta)
		_shins[i].rotation.x = near_to(_shins[i].rotation.x, -2.0 * k + lift * 1.0, 20.0, delta)
