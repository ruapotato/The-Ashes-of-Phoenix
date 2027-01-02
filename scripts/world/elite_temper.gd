class_name EliteTemper
extends FoeElite
## THE JOURNEYMAN (the Forge) - an iron smith's hand, riveted together out of offcuts, that was told to keep the heat up.
## All iron in front, where its work is; on its back, a pair of leather bellows that keeps its fire going.
##   It turns to keep its front to her, and no blade marks the front. Its one great blow is the hammer brought down from
##   high over its head: that goes through a shield as if it were not there, and a shield held up only gets her knocked
##   further. But a blow like that, missed, beds the hammer in the floor, and it has to stand there and haul at it with
##   its back turned - the bellows heaving in full view. Get round it (or through it, as ash) and cut them.
##   From far off it flicks slag off its tongs; come at it from behind while its hands are free and it swats her away.
##   A shield takes those two.

const BELLOWS := 1             # what a cut in the bellows is worth

var heat := 0.0
var _trunk: Node3D
var _head: Node3D
var _hammer: Node3D
var _tongs: Node3D
var _legs: Array[Node3D] = []
var _steam: CPUParticles3D
var _coals: OmniLight3D
var _grille: ShaderMaterial
var _stride := 0.0
var _flicked := false
var _long := 2.6
var _gasp := 0.0
var _jabs := 0
var _bellows: Node3D


func _init() -> void:
	super()
	death = "topple"
	hp = 7
	thick = 0.62
	head_y = 2.45
	open_cuts = 99
	chips = Color(1.0, 0.55, 0.15)
	turn_rate = 3.6
	tells = {"lift": "dodge", "slam": "dodge", "swat": "shield", "flick": "shield"}
	openings = []
	collider(capsule_shape(0.56, 1.95), Vector3(0, 0.975, 0))


func sculpt() -> void:
	var iron := Color(0.30, 0.30, 0.34)
	var dark := Color(0.15, 0.15, 0.18)
	var rust := Color(0.42, 0.24, 0.16)
	var hide_ := Color(0.38, 0.23, 0.14)
	var brass := Color(0.72, 0.52, 0.22)
	_grille = Mats.toon(Color(1.0, 0.42, 0.08), {"emission": Color(1.4, 0.4, 0.05), "outline": 0.0})
	_trunk = pivot(body, Vector3(0, 0.74, 0))
	part(_trunk, shape("temper_trunk", func() -> Array:
		var g := RandomNumberGenerator.new()
		g.seed = 9
		var b: Array = [bit(MeshKit.column([[-0.10, 0.30, 0.27], [0.0, 0.36, 0.33], [0.22, 0.44, 0.40], [0.50, 0.55, 0.46], [0.72, 0.56, 0.45], [0.88, 0.44, 0.36], [0.98, 0.24, 0.22]], 20), Vector3.ZERO, Vector3.ONE, Vector3(0.10, 0, 0), dark, iron)]
		# plates lapped over one another, no two alike, each with its row of rivets
		for row in 3:
			for i in 7:
				var a: float = TAU * (i + 0.5 * (row % 2)) / 7.0 + 0.2
				if row == 1 and cos(a) > 0.75:
					continue                 # the firebox door goes here
				var y: float = 0.14 + row * 0.27
				var r0: float = [0.44, 0.53, 0.54][row]
				var tilt: float = [-0.30, -0.12, 0.42][row]
				var way := Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, tilt)
				var at := Vector3(sin(a) * r0, y + cos(a) * -0.03, cos(a) * r0 * 0.86)
				b.append(bit(MeshKit.round_box(Vector3(0.44, 0.31, 0.05), 0.025, 0.02, 70 + i + row * 9), at, Vector3.ONE, way.get_euler(), iron.lerp(rust, g.randf() * 0.7), iron.lerp(dark, g.randf())))
				for q: Vector2 in [Vector2(-0.17, 0.11), Vector2(0.17, 0.11), Vector2(-0.17, -0.11), Vector2(0.17, -0.11)]:
					b.append(lump(at + way * Vector3(q.x, q.y, 0.032), Vector3.ONE * 0.026, iron.lightened(0.25)))
		for sx: float in [1.0, -1.0]:       # the straps and a leather apron, burnt along the hem
			b.append(bit(MeshKit.tube(MeshKit.bezier(Vector3(sx * 0.20, 0.36, 0.49), Vector3(sx * 0.26, 0.86, 0.56), Vector3(sx * 0.26, 1.08, 0.12), Vector3(sx * 0.20, 0.70, -0.46), 9), FoeElite.radii(9, 0.03, 0.035, 0.03), 6), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, hide_))
		for i in 7:
			var x: float = (i - 3) * 0.115
			b.append(blade(Vector3(x, 0.34, 0.47 - absf(x) * 0.20), Vector3(x * 1.2, -0.44 + g.randf_range(-0.07, 0.09), 0.45 - absf(x) * 0.25), 0.085, hide_, hide_.darkened(0.55), Vector3(0, 0, 0.09), Vector3.RIGHT, 0.022, 0.6))
		b.append(bit(MeshKit.ring(0.40, 0.37, Vector2(0.035, 0.045), 24, 6), Vector3(0, 0.02, 0.0), Vector3.ONE, Vector3(0.06, 0, 0), hide_.darkened(0.2)))
		b.append(bit(MeshKit.round_box(Vector3(0.15, 0.12, 0.05), 0.02, 0.01, 4), Vector3(0, 0.04, 0.40), Vector3.ONE, Vector3.ZERO, brass))
		# the flue on its back
		b.append(bit(MeshKit.column([[0.0, 0.11, 0.11], [0.30, 0.10, 0.10], [0.62, 0.095, 0.095], [0.66, 0.14, 0.14], [0.74, 0.13, 0.13], [0.72, 0.08, 0.08]], 14), Vector3(0.16, 0.66, -0.40), Vector3.ONE, Vector3(-0.22, 0, -0.10), dark, rust))
		for y: float in [0.16, 0.44]:
			b.append(bit(MeshKit.ring(0.115, 0.115, Vector2(0.016, 0.022), 14, 5), Vector3(0.16, 0.66, -0.40) + Basis.from_euler(Vector3(-0.22, 0, -0.10)) * Vector3(0, y, 0), Vector3.ONE, Vector3(-0.22, 0, -0.10), brass))
		# bars of the firebox door
		b.append(bit(MeshKit.ring(0.17, 0.15, Vector2(0.03, 0.04), 20, 6), Vector3(0, 0.50, 0.49), Vector3.ONE, Vector3(PI * 0.5 - 0.1, 0, 0), iron.lightened(0.1)))
		for i in 4:
			b.append(stick(Vector3((i - 1.5) * 0.072, 0.37, 0.50), Vector3((i - 1.5) * 0.072, 0.63, 0.50), 0.017, 0.017, dark, Vector3(0, 0, 0.02), 6))
		return b), skin)
	part(_trunk, WorldProps.ball(), _grille, Vector3(0, 0.50, 0.42), Vector3(0.155, 0.135, 0.06))
	_head = pivot(_trunk, Vector3(0, 0.98, 0.10))
	part(_head, shape("temper_head", func() -> Array:
		var b: Array = [bit(MeshKit.column([[-0.04, 0.13, 0.13], [0.02, 0.20, 0.21], [0.10, 0.215, 0.225], [0.26, 0.20, 0.21], [0.36, 0.14, 0.15], [0.40, 0.05, 0.05]], 16), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, iron, dark)]
		b.append(bit(MeshKit.ring(0.222, 0.232, Vector2(0.016, 0.026), 22, 6), Vector3(0, 0.10, 0), Vector3.ONE, Vector3.ZERO, brass))
		b.append(blade(Vector3(0, 0.38, -0.02), Vector3(0, 0.05, 0.245), 0.05, iron.lightened(0.15), iron, Vector3(0, 0.09, 0.09), Vector3.RIGHT, 0.03, 0.4))
		# a welder's visor, tipped down, with a slot in it
		b.append(bit(MeshKit.round_box(Vector3(0.33, 0.085, 0.05), 0.025, 0.012, 8), Vector3(0, 0.235, 0.205), Vector3.ONE, Vector3(-0.22, 0, 0), iron.lightened(0.05)))
		b.append(bit(MeshKit.round_box(Vector3(0.31, 0.12, 0.05), 0.03, 0.015, 9), Vector3(0, 0.055, 0.215), Vector3.ONE, Vector3(0.12, 0, 0), iron, dark))
		for i in 3:
			b.append(stick(Vector3((i - 1) * 0.075, 0.02, 0.243), Vector3((i - 1) * 0.075, 0.085, 0.243), 0.011, 0.011, Color(0.04, 0.03, 0.04), Vector3.ZERO, 5))
		for sx: float in [1.0, -1.0]:
			b.append(lump(Vector3(sx * 0.215, 0.17, 0.03), Vector3(0.04, 0.055, 0.055), brass))
		return b), skin)
	part(_head, shape("temper_slot", func() -> Array: return [bit(MeshKit.round_box(Vector3(0.29, 0.075, 0.03), 0.01, 0.0, 2), Vector3(0, 0.155, 0.205), Vector3.ONE, Vector3.ZERO, Color(0.03, 0.02, 0.02))], 0.0), skin)
	for sx: float in [1.0, -1.0]:
		part(_head, WorldProps.ball(), _grille, Vector3(sx * 0.075, 0.155, 0.218), Vector3(0.036, 0.020, 0.012))
	for sx: float in [-1.0, 1.0]:
		var arm: Node3D = pivot(_trunk, Vector3(sx * 0.56, 0.78, 0.02))
		part(arm, shape("temper_arm_%d" % int(sx), func() -> Array:
			var elbow := Vector3(sx * 0.10, -0.36, 0.02)
			var hand := Vector3(sx * 0.02, -0.50, 0.40)
			var b: Array = [lump(Vector3.ZERO, Vector3(0.20, 0.19, 0.20), iron, dark, 0.05), bit(MeshKit.ring(0.19, 0.19, Vector2(0.02, 0.03), 18, 6), Vector3(sx * 0.03, -0.03, 0), Vector3.ONE, Vector3(0, 0, sx * 0.4), brass)]
			b.append(stick(Vector3(0, -0.08, 0), elbow, 0.105, 0.085, dark, Vector3.ZERO, 10, iron))
			b.append(lump(elbow, Vector3(0.115, 0.105, 0.115), iron.lightened(0.05)))
			b.append(stick(elbow, hand, 0.10, 0.125, iron, Vector3(0, -0.02, 0), 10, rust))
			b.append(bit(MeshKit.ring(0.13, 0.13, Vector2(0.022, 0.03), 16, 6), hand - Vector3(0, -0.02, 0.10), Vector3.ONE, Vector3(1.25, 0, 0), hide_))
			b.append(lump(hand, Vector3(0.125, 0.115, 0.13), hide_, hide_.darkened(0.3), 0.08, 6))
			for f in 4:
				b.append(stick(hand + Vector3((f - 1.5) * 0.055, 0.06, 0.08), hand + Vector3((f - 1.5) * 0.055, -0.07, 0.115), 0.030, 0.026, hide_, Vector3(0, 0, 0.045), 7))
			if sx < 0.0:      # the hammer
				b.append(stick(hand + Vector3(0, -0.22, 0.02), hand + Vector3(0, 0.80, 0.02), 0.038, 0.032, Color(0.46, 0.32, 0.18), Vector3.ZERO, 8, Color(0.30, 0.19, 0.11)))
				var hd: Vector3 = hand + Vector3(0, 0.84, 0.02)
				b.append(bit(MeshKit.round_box(Vector3(0.27, 0.25, 0.58), 0.05, 0.02, 33), hd, Vector3.ONE, Vector3.ZERO, iron, dark))
				for sz: float in [1.0, -1.0]:
					b.append(bit(MeshKit.round_box(Vector3(0.32, 0.30, 0.11), 0.04, 0.02, 34), hd + Vector3(0, 0, sz * 0.30), Vector3.ONE, Vector3.ZERO, iron.lightened(0.18)))
				b.append(bit(MeshKit.round_box(Vector3(0.30, 0.10, 0.12), 0.02, 0.01, 35), hd, Vector3.ONE, Vector3.ZERO, brass))
				b.append(lump(hd + Vector3(0, 0.14, 0), Vector3(0.05, 0.04, 0.04), Color(0.46, 0.32, 0.18)))
			else:             # the tongs, and what is in them
				for s: float in [1.0, -1.0]:
					b.append(stick(hand + Vector3(s * 0.05, 0.0, -0.18), hand + Vector3(-s * 0.03, 0.02, 0.30), 0.022, 0.020, dark, Vector3(0, 0, 0), 6))
					b.append(stick(hand + Vector3(-s * 0.03, 0.02, 0.30), hand + Vector3(-s * 0.04, 0.03, 0.56), 0.022, 0.026, iron, Vector3(-s * 0.05, 0, 0), 6))
				b.append(lump(hand + Vector3(0, 0.02, 0.30), Vector3.ONE * 0.034, brass))
			return b), skin)
		if sx < 0.0:
			_hammer = arm
		else:
			_tongs = arm
			part(arm, WorldProps.mesh("temper_slag", func() -> Mesh: return MeshKit.blob(5, 0.3, 1.8)), Mats.toon(Color(1.0, 0.45, 0.1), {"emission": Color(2.4, 0.8, 0.1), "outline": 0.0}), Vector3(0.02, -0.47, 0.96), Vector3(0.10, 0.09, 0.12))
	for sx: float in [1.0, -1.0]:
		var leg: Node3D = pivot(body, Vector3(sx * 0.24, 0.68, 0))
		part(leg, shape("temper_leg", func() -> Array:
			var b: Array = [lump(Vector3.ZERO, Vector3(0.17, 0.16, 0.17), dark), stick(Vector3.ZERO, Vector3(0, -0.34, 0.02), 0.13, 0.11, iron, Vector3.ZERO, 10, dark), lump(Vector3(0, -0.32, 0.06), Vector3(0.115, 0.11, 0.10), iron.lightened(0.12))]
			b.append(bit(MeshKit.column([[0.0, 0.17, 0.17], [0.06, 0.18, 0.18], [0.22, 0.13, 0.13], [0.34, 0.12, 0.12]], 14), Vector3(0, -0.66, 0), Vector3.ONE, Vector3.ZERO, dark, iron))
			b.append(lump(Vector3(0, -0.60, 0.16), Vector3(0.16, 0.085, 0.20), iron, dark, 0.06, 12))
			b.append(bit(MeshKit.ring(0.145, 0.145, Vector2(0.016, 0.02), 16, 5), Vector3(0, -0.44, 0), Vector3.ONE, Vector3.ZERO, brass))
			return b), skin)
		_legs.append(leg)
	# the bellows on its back: two pear-shaped boards with the leather pleated between them, a brass nose down into the
	# firebox, and the fire showing red through the cracks in the leather
	var pear := PackedVector2Array()
	for i in 13:
		var a: float = PI * i / 12.0
		pear.append(Vector2(cos(a) * 0.25, 0.08 + sin(a) * 0.22))
	pear.append(Vector2(-0.07, -0.30))
	pear.append(Vector2(0.07, -0.30))
	var wood := Color(0.40, 0.26, 0.14)
	var leather := Color(0.34, 0.17, 0.09)
	var back: Node3D = pivot(_trunk, Vector3(-0.06, 0.52, -0.50))
	back.rotation.x = 0.18
	part(back, shape("temper_bellows_board", func() -> Array:
		var b: Array = [bit(BossBody.cut(pear, 0.05, 0.25), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, wood, wood.darkened(0.4))]
		b.append(stick(Vector3(0, -0.26, 0.02), Vector3(0, -0.44, 0.16), 0.045, 0.025, Color(0.72, 0.52, 0.22), Vector3.ZERO, 7))
		return b), skin)
	_bellows = pivot(back, Vector3(0, 0, -0.03))
	part(_bellows, shape("temper_bellows", func() -> Array:
		var b: Array = []
		for k in 4:      # the pleats, standing out past the boards all round
			b.append(bit(BossBody.cut(pear, 0.05, 0.3), Vector3(0, -0.01, -0.045 - k * 0.055), Vector3.ONE * (1.12 - 0.05 * (k % 2)), Vector3.ZERO, leather.lightened(0.12 * (k % 2)), leather.darkened(0.3)))
		b.append(bit(BossBody.cut(pear, 0.05, 0.25), Vector3(0, 0, -0.27), Vector3.ONE, Vector3.ZERO, wood, wood.darkened(0.4)))
		for q: Vector2 in [Vector2(-0.15, 0.2), Vector2(0.15, 0.2), Vector2(-0.1, -0.12), Vector2(0.1, -0.12)]:
			b.append(lump(Vector3(q.x, q.y, -0.30), Vector3.ONE * 0.028, Color(0.72, 0.52, 0.22)))
		b.append(bit(MeshKit.round_box(Vector3(0.05, 0.36, 0.03), 0.01, 0.01, 5), Vector3(0, 0.05, -0.305), Vector3.ONE, Vector3.ZERO, Color(0.72, 0.52, 0.22)))
		return b), skin)
	var seam := Mats.toon(Color(1.0, 0.45, 0.10), {"emission": Color(2.4, 0.75, 0.1), "outline": 0.0})
	part(_bellows, WorldProps.mesh("temper_bellows_glow", func() -> Mesh: return BossBody.cut(pear, 0.03, 0.2)), seam, Vector3(0, -0.01, -0.125), Vector3.ONE * 1.16)
	_steam = motes(Color(0.85, 0.85, 0.88), 34, 3.4, 0.42, 0.9)
	_steam.position = Vector3(0.0, 0.55, -0.75)
	_trunk.add_child(_steam)
	_coals = OmniLight3D.new()
	_coals.light_color = Color(1.0, 0.45, 0.12)
	_coals.omni_range = 5.0
	_coals.light_energy = 0.5
	_coals.position = Vector3(0, 0.6, 0.9)
	_trunk.add_child(_coals)


func wake() -> void:
	Sfx.play("block", -4.0, 0.4)


## Iron in front and round the sides. The bellows on its back are leather.
func armour(from: Node3D, dmg: int) -> int:
	return dmg + BELLOWS - 1 if _back_to(from) else 0


func _back_to(from: Node3D) -> bool:
	return state in ["bedded", "lift", "slam"] and is_behind(from, 0.05)


func is_open(ember: EmberPlayer) -> bool:
	return not dying and state == "bedded" and _long - st > 0.25


## The bellows: where to cut.
func soft_spot() -> Vector3:
	return global_position - global_basis.z * 0.55


func felt(from: Node3D, dmg: int) -> void:
	super(from, dmg)
	Sfx.play("rustle", -3.0, 0.7)
	Sfx.play("flame", -6.0, 1.7)
	_gasp = 1.0
	_steam.restart()
	puff(global_position - global_basis.z * 0.7 + Vector3(0, 1.3, 0), Color(0.85, 0.85, 0.88), 18, 2.6, 0.3)


func turned(from: Node3D) -> void:
	super(from)
	Sfx.play("block", -4.0, 0.8)


func scorched() -> void:
	heat = maxf(heat, 0.4)          # it glows for a moment; iron does not mind fire


func stalk(delta: float, ember: EmberPlayer, to: Vector3, dist: float) -> void:
	prowl(to, dist, 2.6, 2.4, delta)
	if rest > 0.0 or st < 0.3:
		return
	if dist < 2.6 and is_behind(ember, -0.2):
		if begin("swat"):
			Sfx.play("swing", -6.0, 0.8)
	elif dist < 3.4 and in_front(to, 0.75):
		# a jab of the tongs, or the great blow: turn and turn about, mostly
		var big: bool = _jabs >= 1 and rng.randf() < 0.4 or _jabs >= 2
		if begin("lift" if big else "swat"):
			_jabs = 0 if big else _jabs + 1
			if big:
				Sfx.play("block", -8.0, 0.42)
				Sfx.play("flare", -10.0, 0.5)
			else:
				Sfx.play("swing", -6.0, 0.8)
	elif dist > 4.4 and dist < 11.0 and in_front(to, 0.8) and rng.randf() < 0.025:
		if begin("flick"):
			_flicked = false


func act(delta: float, ember: EmberPlayer, to: Vector3, dist: float) -> void:
	match state:
		"lift":
			stand(delta)
			if st < 0.5:
				turn(to, 3.4, delta)
			heat = minf(0.3, st * 0.4)          # (the firebox roars as it heaves: a glow, not a soft, hot iron)
			if st > 0.95:
				go("slam")
				velocity = global_basis.z * 3.0
				Sfx.play("swing", -1.0, 0.38)
		"slam":
			stand(delta)
			if st > 0.08 and not _struck:
				_struck = true
				_hit_floor()
				if can_touch(ember, 2.9, 0.5) and not ember.untouchable():
					# through the shield as if it were not there: up, it only throws her further
					var held: bool = ember.guarding
					ember.hurt(damage, global_position, true)
					var away: Vector3 = to.normalized() if to.length() > 0.05 else global_basis.z
					ember.velocity = away * (8.5 if held else 6.0) + Vector3(0, 4.0, 0)
					if held:
						Sfx.play("block", 0.0, 0.5)
						Sfx.play("shatter", -10.0, 1.6)
						puff(ember.global_position + Vector3(0, 1.1, 0) - away * 0.4, Color(1.0, 0.85, 0.5), 16, 4.0, 0.1)
					rest = 1.2
				else:
					_long = 2.3
					go("bedded")
					Sfx.play("block", -3.0, 0.36)
					return
			if st > 0.55:
				rest = 0.8
				go("stalk")
		"bedded":
			# it cannot let go of its hammer, and it cannot turn with it in the floor
			stand(delta, 14.0)
			heat = maxf(0.0, heat - delta * 0.35)
			if fmod(st, 0.5) < delta:
				Sfx.play("block", -12.0, 0.5 + 0.05 * sin(st * 5.0))
				puff(global_position + global_basis.z * 1.5 + Vector3(0, 0.08, 0), Color(0.5, 0.46, 0.45), 5, 1.8, 0.14)
			if st > _long:
				rest = 0.6
				go("stalk")
				Sfx.play("swing", -5.0, 0.5)
				Sfx.play("stone", -6.0, 1.9)
		"swat":
			if st < 0.5:
				stand(delta)
				turn(to, 6.0, delta)
			elif st - delta < 0.5:
				velocity = global_basis.z * 3.0
			if st > 0.5:
				var got: String = blow(ember, 2.9, damage, 0.2)
				if got != "" or st > 0.7:
					rest = 0.9
					go("recover")
		"flick":
			stand(delta)
			turn(to, 4.0, delta)
			if st > 0.72 and not _flicked:
				_flicked = true
				throw(ember, global_position + global_basis * Vector3(0.5, 1.2, 0.9), 10.0, Color(1.0, 0.45, 0.08), Color(3.0, 1.0, 0.1), 0.18)
				Sfx.play("flare", -11.0, 0.8)
			if st > 1.0:
				rest = 0.7
				go("stalk")


func _hit_floor() -> void:
	Sfx.play("stone", -2.0, 1.6)
	Sfx.play("hit", -4.0, 0.5)
	puff(global_position + global_basis.z * 1.7 + Vector3(0, 0.1, 0), Color(1.0, 0.65, 0.3), 20, 3.8, 0.16)
	puff(global_position + global_basis.z * 1.7 + Vector3(0, 0.1, 0), Color(0.5, 0.46, 0.45), 14, 2.4, 0.26)


func die() -> void:
	super()
	_steam.emitting = false


func stance(delta: float) -> void:
	var pace: float = Vector2(velocity.x, velocity.z).length()
	_stride += pace * delta * 3.4
	var sw: float = sin(_stride) * minf(1.0, pace * 0.7)
	var y: float = 0.74 - absf(sw) * 0.03 + sin(t * 2.0) * 0.012
	var lean := Vector3(0.06, sw * 0.10, sw * 0.05)
	var ham := Vector3(-0.15 - sw * 0.35, 0, -0.08)          # carried upright at its side
	var tng := Vector3(0.10 + sw * 0.35, 0, 0.10)
	var head := Vector3(0.05, sin(t * 0.8) * 0.2, 0)
	var rate := 11.0
	match state:
		"idle":
			lean = Vector3(0.22, 0, 0)
			ham = Vector3(0.25, 0, -0.05)
			tng = Vector3(0.4, 0, 0.05)
			head = Vector3(0.45, 0, 0)
			y = 0.70
		"wake":
			head = Vector3(-0.2, 0, sin(st * 22.0) * 0.06)
			ham = Vector3(-0.6 * sin(minf(st / 0.8, 1.0) * PI), 0, -0.2)
		"lift":
			var k: float = smoothstep(0.0, 0.6, st)
			lean = Vector3(-0.26 * k, -0.30 * k, 0)
			ham = Vector3(-1.75 * k, 0, -0.12)
			y += 0.05 * k + sin(st * 44.0) * 0.006 * k
		"slam":
			lean = Vector3(0.52, 0.22, 0)
			ham = Vector3(1.05, 0, 0.12)
			y = 0.62
			rate = 30.0 if st < 0.3 else 8.0
		"flick":
			var k: float = smoothstep(0.0, 0.55, st)
			lean = Vector3(-0.1 * k, 0.55 * k, 0)
			tng = Vector3(-0.2 * k, 0.6 * k, 0.2)
			if st > 0.68:
				lean = Vector3(0.2, -0.5, 0)
				tng = Vector3(-0.8, -0.5, 0)
				rate = 26.0
		"bedded":
			# both hands on the haft, heaving; the bellows going like a dog's sides
			var heave: float = maxf(0.0, sin(st * 7.0))
			lean = Vector3(0.62 - 0.10 * heave, 0.05 * sin(st * 3.0), 0)
			ham = Vector3(1.10 - 0.12 * heave, 0, 0.12)
			tng = Vector3(0.95 - 0.10 * heave, 0, -0.35)
			head = Vector3(0.30, 0, 0)
			y = 0.60 + 0.03 * heave
			rate = 16.0
		"swat":
			var k: float = smoothstep(0.0, 0.45, st)
			lean = Vector3(0.0, -0.9 * k, 0)
			tng = Vector3(-0.6 * k, -0.9 * k, 0.3)
			if st > 0.5:
				lean = Vector3(0.15, 0.7, 0)
				tng = Vector3(-0.5, 0.9, 0.2)
				rate = 28.0
	_steam.emitting = _gasp > 0.5
	_gasp = maxf(0.0, _gasp - delta * 1.6)
	if state != "lift" and state != "slam" and state != "bedded":
		heat = maxf(0.0, heat - delta * 1.5)
	# the bellows: slow at a walk, quick when it is hauling, and a gasp when they are cut
	var pump: float = sin(t * (9.0 if state == "bedded" else 2.4))
	_bellows.scale = Vector3(1.0, 1.0, 0.75 + 0.25 * pump - 0.3 * _gasp)
	# black, then cherry, then orange: the whole hide of it
	var h: float = heat * (1.0 + 0.10 * sin(t * 13.0))
	glow = Color(h * 1.05, h * h * 0.40, h * h * 0.05)
	_grille.set_shader_parameter("emission", Color(1.0 + h * 2.6, 0.28 + h * 1.1, 0.04 + h * 0.2))
	_coals.light_energy = 0.4 + h * 2.6
	_trunk.position.y = near_to(_trunk.position.y, y, rate, delta)
	bend(_trunk, lean, rate, delta)
	bend(_hammer, ham, rate, delta)
	bend(_tongs, tng, rate, delta)
	bend(_head, head, rate, delta)
	for i in 2:
		var s: float = 1.0 if i == 0 else -1.0
		_legs[i].rotation.x = near_to(_legs[i].rotation.x, sw * s * 0.65, 18.0, delta)
		_legs[i].position.y = 0.68 + maxf(0.0, sw * s) * 0.05
