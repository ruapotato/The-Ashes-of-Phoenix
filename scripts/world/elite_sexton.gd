class_name EliteSexton
extends FoeElite
## THE SEXTON (the Under-Stair) - he buried them, and he has the list, and he does not hold with people getting up again
## unless it is he who rings for them. A long bent man in a cape, with a spade in his hands and a lantern hung behind.
##   He holds the spade across him, and it turns a blade; he turns to keep it between them, and he is not slow about it.
##   He heaves it up and chops; he digs, and flings what he has dug. A shield stops both, and that is all it does.
##   He rings a handbell, and two of his get up out of the floor.
##   But let one of them get up that he did NOT ring for - breathed on by her - and he forgets her entirely: he goes for
##   it with the spade, to put it back where it belongs, with his back to her and the lantern swinging. (It is ash, and
##   the spade goes through it; after a while he gives it up and turns back to her.) The lantern is as good as his heart.

const LANTERN := 1             # what a blow on the lantern is worth, over and above
const SCOLD := 5.5             # how long he keeps at one of hers before he gives it up as a bad job

const HELP := 2                # so many get up at a time

var peals := 0
var risen: Array = []          # whoever has got up at his bell
var _trunk: Node3D
var _hood: Node3D
var _spade: Node3D             # both arms, and the spade in them
var _bell: Node3D
var _lamp: Node3D
var _skirt: Node3D
var _lamp_mat: ShaderMaterial
var _light: OmniLight3D
var _stride := 0.0
var _long := 2.0
var _bell_wait := 3.0
var _flung := false
var _quarry: Raised
var _given_up: Dictionary = {}     # raised ones he has stopped trying to put down: until when
var _chops := 0
var _beat := 0.0


func _init() -> void:
	super()
	death = "crumple"
	hp = 8
	thick = 0.5
	open_cuts = 2
	head_y = 2.6
	damage = 2
	chips = Color(0.62, 0.60, 0.62)
	turn_rate = 3.2
	tells = {"heave": "shield", "chop": "shield", "dig": "shield"}
	openings = []
	collider(capsule_shape(0.46, 2.1), Vector3(0, 1.05, 0))


func sculpt() -> void:
	var cloth := Color(0.20, 0.22, 0.29)
	var worn := Color(0.40, 0.40, 0.46)
	var bone := Color(0.84, 0.80, 0.68)
	var wood := Color(0.44, 0.31, 0.19)
	var iron := Color(0.42, 0.43, 0.48)
	var clay := Color(0.40, 0.29, 0.21)
	var brass := Color(0.80, 0.60, 0.26)
	_skirt = pivot(body, Vector3.ZERO)
	part(_skirt, shape("sexton_skirt", func() -> Array:
		var g := RandomNumberGenerator.new()
		g.seed = 31
		var b: Array = [bit(MeshKit.column([[0.10, 0.36, 0.34], [0.30, 0.34, 0.31], [0.70, 0.28, 0.25], [1.05, 0.24, 0.21]], 18), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, cloth.darkened(0.45), cloth)]
		for ring_ in 2:       # hanging folds, muddy to the knee
			for i in 15:
				var a: float = TAU * (i + 0.5 * ring_) / 15.0
				var out := Vector3(sin(a), 0, cos(a))
				var r0: float = 0.23 + 0.02 * ring_
				b.append(blade(out * r0 + Vector3(0, 1.02 - ring_ * 0.05, 0), out * (0.44 - 0.05 * ring_) + Vector3(0, 0.05 + g.randf_range(0.0, 0.12) + ring_ * 0.22, 0), 0.085, worn.lerp(cloth, 0.4 + 0.5 * g.randf()), clay.lerp(cloth, 0.3 + 0.3 * ring_), out * 0.03, Vector3(cos(a), 0, -sin(a)), 0.030, 0.75))
		for sx: float in [1.0, -1.0]:
			b.append(lump(Vector3(sx * 0.15, 0.06, 0.26), Vector3(0.10, 0.075, 0.20), clay.darkened(0.3), clay.darkened(0.5), 0.08, 4))
		b.append(bit(MeshKit.ring(0.255, 0.225, Vector2(0.028, 0.036), 20, 6), Vector3(0, 1.0, 0), Vector3.ONE, Vector3.ZERO, clay.darkened(0.2)))
		for i in 5:           # keys, and tags off toes
			b.append(blade(Vector3(-0.20 + i * 0.03, 0.98, 0.16), Vector3(-0.22 + i * 0.035, 0.76 - 0.03 * (i % 2), 0.20), 0.026, bone if i % 2 else brass, bone.darkened(0.2) if i % 2 else brass, Vector3(0, 0, 0.02), Vector3.RIGHT, 0.010, 0.7))
		return b), skin)
	_trunk = pivot(body, Vector3(0, 1.0, 0))
	part(_trunk, shape("sexton_trunk", func() -> Array:
		var g := RandomNumberGenerator.new()
		g.seed = 32
		# bent forward from the waist, and humped
		var b: Array = [bit(MeshKit.tube(PackedVector3Array([Vector3(0, -0.02, 0), Vector3(0, 0.30, 0.02), Vector3(0, 0.62, 0.10), Vector3(0, 0.84, 0.24)]), [Vector2(0.24, 0.21), Vector2(0.28, 0.24), Vector2(0.31, 0.24), Vector2(0.15, 0.15)], 16), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, cloth, worn)]
		b.append(lump(Vector3(0, 0.62, -0.10), Vector3(0.28, 0.24, 0.22), cloth, cloth.darkened(0.3), 0.10, 5))
		for ring_ in 3:       # a cape in three tiers
			for i in 15:
				var a: float = TAU * (i + 0.5 * (ring_ % 2)) / 15.0
				var out := Vector3(sin(a), 0, cos(a))
				var top: Vector3 = out * (0.13 + 0.035 * ring_) + Vector3(0, 0.86 - ring_ * 0.10, 0.18 - ring_ * 0.05)
				b.append(blade(top, out * Vector3(0.45, 0, 0.36) * (0.82 + 0.10 * ring_) + Vector3(0, 0.50 - ring_ * 0.17 + g.randf_range(-0.03, 0.04), 0.06), 0.088, worn.lerp(cloth, 0.3 * ring_), cloth.lerp(clay, 0.25), out * 0.07 + Vector3(0, 0.05, 0), Vector3(cos(a), 0, -sin(a)), 0.024, 0.7))
		# the crook his lantern hangs from, up out of the hump and over behind
		b.append(bit(MeshKit.tube(MeshKit.bezier(Vector3(0.05, 0.40, -0.22), Vector3(0.05, 1.10, -0.26), Vector3(0.03, 1.42, -0.50), Vector3(0.0, 1.10, -0.70), 12), FoeElite.radii(12, 0.030, 0.025, 0.015), 7), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, wood, wood.darkened(0.4)))
		return b), skin)
	_hood = pivot(_trunk, Vector3(0, 0.84, 0.28))
	part(_hood, shape("sexton_hood", func() -> Array:
		var b: Array = []
		# the hood: laid over a hoop, with a long tail
		for i in 13:
			var a: float = lerpf(-2.35, 2.35, i / 12.0)
			var rim := Vector3(sin(a) * 0.185, 0.14 + cos(a) * 0.225, 0.17 - 0.03 * absf(a))
			b.append(blade(rim, Vector3(sin(a) * 0.07, 0.19 + cos(a) * 0.12, -0.26), 0.085, worn, cloth, Vector3(sin(a) * 0.08, cos(a) * 0.09, 0), Vector3(cos(a), -sin(a), 0), 0.026, 0.35))
		b.append(blade(Vector3(0, 0.26, -0.18), Vector3(0.05, -0.12, -0.52), 0.09, cloth, cloth.darkened(0.3), Vector3(0, 0.10, -0.12), Vector3.RIGHT, 0.05, 0.25))
		# what is in it: a long patient face, mostly bone
		b.append(lump(Vector3(0, 0.15, 0.03), Vector3(0.125, 0.165, 0.125), bone, bone.darkened(0.15), 0.04, 6))
		b.append(lump(Vector3(0, 0.02, 0.085), Vector3(0.080, 0.095, 0.075), bone, bone.darkened(0.25), 0.05, 7))
		b.append(blade(Vector3(0, 0.17, 0.145), Vector3(0, 0.065, 0.215), 0.030, bone.lightened(0.05), bone, Vector3(0, 0.01, 0.025), Vector3.RIGHT, 0.030, 0.6))
		for sx: float in [1.0, -1.0]:
			b.append(lump(Vector3(sx * 0.055, 0.165, 0.128), Vector3(0.036, 0.042, 0.026), Color(0.05, 0.04, 0.06)))
			b.append(blade(Vector3(sx * 0.018, 0.222, 0.145), Vector3(sx * 0.105, 0.195, 0.115), 0.024, bone, bone.darkened(0.3), Vector3(0, 0.02, 0.015), Vector3.UP, 0.022, 0.4))
			b.append(blade(Vector3(sx * 0.10, 0.10, 0.09), Vector3(sx * 0.055, -0.09, 0.12), 0.030, worn.lightened(0.2), worn.lightened(0.4), Vector3(sx * 0.03, 0, 0.03), Vector3.BACK, 0.02, 0.5))      # whiskers
		b.append(stick(Vector3(-0.05, 0.0, 0.158), Vector3(0.05, 0.0, 0.158), 0.009, 0.009, Color(0.10, 0.07, 0.08), Vector3(0, -0.012, 0.006), 5))
		return b), skin)
	_lamp_mat = Mats.toon(Color(0.65, 0.85, 1.0), {"emission": Color(0.8, 1.5, 2.2), "outline": 0.0})
	for sx: float in [1.0, -1.0]:
		part(_hood, WorldProps.ball(), _lamp_mat, Vector3(sx * 0.055, 0.162, 0.150), Vector3.ONE * 0.014)
	_lamp = pivot(_trunk, Vector3(0, 1.10, -0.70))
	part(_lamp, shape("sexton_lamp", func() -> Array:
		var b: Array = [bit(MeshKit.ring(0.045, 0.045, Vector2(0.010, 0.010), 12, 5), Vector3(0, -0.035, 0), Vector3.ONE, Vector3(PI * 0.5, 0, 0), iron)]
		b.append(bit(MeshKit.column([[-0.17, 0.155, 0.155], [-0.13, 0.12, 0.12], [-0.08, 0.05, 0.05], [-0.06, 0.03, 0.03]], 6), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, brass, brass.darkened(0.3)))
		b.append(bit(MeshKit.column([[-0.50, 0.14, 0.14], [-0.46, 0.15, 0.15], [-0.43, 0.11, 0.11]], 6), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, brass, brass.darkened(0.2)))
		for i in 6:
			var a: float = TAU * i / 6.0
			b.append(stick(Vector3(cos(a) * 0.115, -0.45, sin(a) * 0.115), Vector3(cos(a) * 0.125, -0.16, sin(a) * 0.125), 0.012, 0.012, brass.darkened(0.2), Vector3.ZERO, 5))
		return b), skin)
	part(_lamp, WorldProps.mesh("sexton_flame", func() -> Mesh: return MeshKit.gem(6, 0.5, 1.1, 0.8, 0.2)), _lamp_mat, Vector3(0, -0.31, 0), Vector3(0.13, 0.13, 0.13))
	_light = OmniLight3D.new()
	_light.light_color = Color(0.6, 0.82, 1.0)
	_light.omni_range = 6.0
	_light.light_energy = 1.6
	_light.position = Vector3(0, -0.31, 0)
	_lamp.add_child(_light)
	_spade = pivot(_trunk, Vector3(0, 0.62, 0.18))
	part(_spade, shape("sexton_spade", func() -> Array:
		# carried slantwise across him: grip low by the right hip, blade high by the left shoulder
		var lo := Vector3(-0.40, -0.42, 0.34)
		var hi := Vector3(0.42, 0.50, 0.40)
		var way: Vector3 = (hi - lo).normalized()
		var flat_: Vector3 = way.cross(Vector3.BACK).normalized()
		var b: Array = [stick(lo, hi, 0.030, 0.034, wood, Vector3.ZERO, 8, wood.lightened(0.15)), stick(lo - flat_ * 0.09, lo + flat_ * 0.09, 0.028, 0.028, wood.darkened(0.2), Vector3.ZERO, 7)]
		var rot: Vector3 = Basis(flat_, way, flat_.cross(way)).get_euler()
		b.append(stick(hi - way * 0.16, hi + way * 0.10, 0.046, 0.040, iron, Vector3.ZERO, 8))
		b.append(bit(MeshKit.round_box(Vector3(0.31, 0.38, 0.030), 0.014, 0.012, 11), hi + way * 0.28, Vector3.ONE, rot, iron, iron.lightened(0.15)))
		b.append(bit(MeshKit.shield_face(0.155, 0.02, 0.20, 0.02), hi + way * 0.46 + Vector3(0, 0, 0.004), Vector3(1, 1, 1), (Basis(flat_, way, flat_.cross(way)) * Basis(Vector3.BACK, PI)).get_euler(), iron.lightened(0.15), clay))
		b.append(bit(MeshKit.shield_face(0.155, 0.02, 0.20, 0.02), hi + way * 0.46 - Vector3(0, 0, 0.004), Vector3(1, 1, 1), (Basis(flat_, way, flat_.cross(way)) * Basis(Vector3.BACK, PI) * Basis(Vector3.UP, PI)).get_euler(), iron, clay))
		for s: float in [1.0, -1.0]:
			b.append(stick(hi + way * 0.11 + flat_ * s * 0.15, hi + way * 0.11 + flat_ * s * 0.03, 0.022, 0.024, iron.lightened(0.1), Vector3.ZERO, 6))
		b.append(stick(hi + way * 0.10 + Vector3(0, 0, 0.022), hi + way * 0.36 + Vector3(0, 0, 0.022), 0.017, 0.006, iron.lightened(0.2), Vector3.ZERO, 5))
		# sleeves, and hands that have done a great deal of this
		for e: Array in [[Vector3(-0.29, 0.02, -0.06), lo + way * 0.16, -1.0], [Vector3(0.29, 0.02, -0.06), lo + way * 0.78, 1.0]]:
			var sh: Vector3 = e[0]
			var hand: Vector3 = e[1]
			var elbow: Vector3 = sh.lerp(hand, 0.5) + Vector3(float(e[2]) * 0.16, -0.10, -0.04)
			b.append(stick(sh, elbow, 0.105, 0.085, cloth, Vector3(float(e[2]) * 0.03, 0, 0), 9, worn))
			b.append(stick(elbow, hand.lerp(elbow, 0.22), 0.090, 0.115, worn, Vector3(0, -0.02, 0), 9, cloth))
			b.append(stick(hand.lerp(elbow, 0.34), hand, 0.040, 0.046, bone, Vector3.ZERO, 7))
			for f in 4:
				var at: Vector3 = hand + way * (f - 1.5) * 0.034
				b.append(stick(at + Vector3(0, 0.01, -0.035), at + Vector3(0.0, -0.01, 0.048), 0.018, 0.014, bone, flat_ * 0.045, 6))
		return b), skin)
	_bell = pivot(_trunk, Vector3(-0.30, 0.66, 0.10))
	part(_bell, shape("sexton_bell", func() -> Array:
		var hand := Vector3(-0.16, 0.62, 0.30)
		var b: Array = [stick(Vector3.ZERO, Vector3(-0.20, 0.22, 0.12), 0.105, 0.085, cloth, Vector3.ZERO, 9, worn), stick(Vector3(-0.20, 0.22, 0.12), hand - Vector3(0, 0.12, 0.02), 0.085, 0.105, worn, Vector3.ZERO, 9, cloth), stick(hand - Vector3(0, 0.13, 0.02), hand, 0.040, 0.050, bone, Vector3.ZERO, 7)]
		b.append(stick(hand - Vector3(0, 0.07, 0), hand + Vector3(0, 0.10, 0), 0.026, 0.022, wood, Vector3.ZERO, 7))
		b.append(bit(MeshKit.column([[0.0, 0.17, 0.17], [0.03, 0.165, 0.165], [0.12, 0.11, 0.11], [0.22, 0.09, 0.09], [0.27, 0.04, 0.04]], 16, false), hand + Vector3(0, 0.36, 0), Vector3.ONE, Vector3(PI, 0, 0), brass, brass.lightened(0.2)))
		b.append(lump(hand + Vector3(0, 0.38, 0), Vector3.ONE * 0.042, iron))
		return b), skin)
	_bell.visible = false


func wake() -> void:
	Sfx.play("bell", -9.0, 0.5)
	Sfx.play("rustle", -6.0, 0.5)


func armour(from: Node3D, dmg: int) -> int:
	return dmg + LANTERN if _lantern_to(from) else 0


func _lantern_to(from: Node3D) -> bool:
	return state == "scold" and not from is Raised and is_behind(from, -0.2)


func is_open(ember: EmberPlayer) -> bool:
	return not dying and state == "scold" and _quarry != null


## The lantern: where to strike.
func soft_spot() -> Vector3:
	return global_position - global_basis.z * 0.5


func felt(from: Node3D, dmg: int) -> void:
	super(from, dmg)
	if hp <= 0:
		return
	# the lantern flares and gutters; he hunches, and goes on with what he is doing
	Sfx.play("bell", -6.0, 1.6)
	Sfx.play("flame", -6.0, 1.3)
	puff(global_position - global_basis.z * 0.55 + Vector3(0, 1.2, 0), Color(1.0, 0.75, 0.35), 16, 2.6, 0.12)


func turned(from: Node3D) -> void:
	super(from)
	if state == "toll" and from is EmberPlayer:
		# a blow on the spade while the bell goes: it stops ringing, and he has to start again
		_bell_wait = 5.0
		rest = 0.8
		go("recover")
		Sfx.play("bell", -3.0, 0.42)


func helpers() -> int:
	risen = risen.filter(func(e: Variant) -> bool: return is_instance_valid(e) and not (e as Node).is_queued_for_deletion() and (e as Node).is_in_group("enemy"))
	return risen.size()


## One of hers, up without his leave, near enough for him to see it (and not one he has already given up on).
func _uninvited() -> Raised:
	var best: Raised = null
	var best_d := 11.0
	for n in get_tree().get_nodes_in_group("raised"):
		var r := n as Raised
		if r == null or r.is_queued_for_deletion() or absf(r.global_position.y - global_position.y) > 2.5:
			continue
		if float(_given_up.get(r.get_instance_id(), -1.0)) > t:
			continue
		var d: float = r.global_position.distance_to(global_position)
		if d < best_d:
			best = r
			best_d = d
	return best


func stalk(delta: float, ember: EmberPlayer, to: Vector3, dist: float) -> void:
	_bell_wait = maxf(0.0, _bell_wait - delta)
	var r: Raised = _uninvited()
	if r != null:
		_quarry = r
		_chops = 0
		go("scold")
		Sfx.play("bell", -4.0, 0.55)
		Sfx.play("rustle", -4.0, 0.45)
		return
	prowl(to, dist, 2.7, 2.0, delta)
	if rest > 0.0 or st < 0.3:
		return
	if _bell_wait <= 0.0 and dist > 3.0 and helpers() == 0:
		go("toll")
		return
	if not in_front(to, 0.8):
		return
	if dist < 3.1:
		if begin("heave"):
			Sfx.play("rustle", -5.0, 0.6)
	elif dist > 3.8 and dist < 10.0 and rng.randf() < 0.03:
		if begin("dig"):
			_flung = false
			Sfx.play("stone", -5.0, 1.9)


func act(delta: float, ember: EmberPlayer, to: Vector3, dist: float) -> void:
	_bell_wait = maxf(0.0, _bell_wait - delta)
	match state:
		"heave":
			stand(delta)
			if st < 0.6:
				turn(to, 2.6, delta)
			if st > 0.86:
				go("chop")
				velocity = global_basis.z * 3.0
				Sfx.play("swing", 0.0, 0.5)
		"chop":
			stand(delta)
			if st > 0.09:
				var got: String = blow(ember, 2.6, damage, 0.62)
				if got == "blocked":
					rest = 0.7
					velocity = -global_basis.z * 2.6
					go("recover")
					Sfx.play("block", -2.0, 0.5)
					return
				if got == "hit":
					rest = 1.4
					go("recover")
					return
			if st > 0.18:
				_long = 1.0
				go("stuck")
				Sfx.play("stone", -3.0, 2.1)
				puff(global_position + global_basis.z * 1.7 + Vector3(0, 0.1, 0), Color(0.45, 0.36, 0.28), 16, 3.2, 0.18)
		"dig":
			stand(delta)
			turn(to, 3.0, delta)
			if st > 0.80 and not _flung:
				_flung = true
				for k in 2:
					var s: Shot = throw(ember, global_position + global_basis.z * 0.9 + Vector3(0, 1.0, 0), 9.0 - k * 2.2, Color(0.36, 0.26, 0.18), Color(0, 0, 0), 0.24 - k * 0.05)
					s.damage = 1
				Sfx.play("swing", -3.0, 0.7)
			if st > 1.15:
				rest = 0.8
				go("stalk")
		"toll":
			stand(delta)
			turn(to, 2.0, delta)
			if fmod(st, 0.5) < delta and st < 1.9:
				Sfx.play("bell", -3.0, 0.72)
			if st > 1.9:
				peals += 1
				_bell_wait = 9.0
				rest = 0.8
				_get_up()
				go("stalk")
		"stuck":
			stand(delta, 9.0)
			if st > _long:
				rest = 0.5
				go("recover")
		"scold":
			# after the one that got up without him; the spade, again and again, until it lies down
			if _quarry == null or not is_instance_valid(_quarry) or not _quarry.is_in_group("raised"):
				_quarry = _uninvited()
				if _quarry == null:
					rest = 0.6
					_bell_wait = maxf(_bell_wait, 3.0)
					go("recover")
					return
			var way: Vector3 = _quarry.global_position - global_position
			way.y = 0.0
			turn(way, 5.0, delta)
			if way.length() > 1.5:
				walk(way, 2.6, delta)
				_beat = minf(_beat, 0.5)
			else:
				stand(delta)
			_beat += delta
			if _beat > 1.05 and way.length() < 2.0:
				_beat = 0.0
				_chops += 1
				Sfx.play("swing", -2.0, 0.55)
				Sfx.play("stone", -4.0, 1.6)
				puff(_quarry.global_position + Vector3(0, 0.6, 0), Color(0.55, 0.75, 1.0), 14, 2.6, 0.18)
			if st > SCOLD:
				# the spade goes through it every time: he gives it up, and turns on her instead
				_given_up[_quarry.get_instance_id()] = t + 14.0
				_quarry = null
				rest = 0.5
				_bell_wait = maxf(_bell_wait, 3.0)
				go("recover")
				Sfx.play("rustle", -4.0, 0.4)


## Two of them, out of the floor to either side of him: cinders, no more than that. They are gone when he is.
func _get_up() -> void:
	for k in HELP:
		var at: Vector3 = global_position + global_basis.x * (1.7 if k == 0 else -1.7) + global_basis.z * 0.4
		if not safe(at):
			at = global_position - global_basis.z * 1.3
		var c := Cinderling.new()
		get_parent().add_child(c)
		c.global_position = at + Vector3(0, 0.35, 0)
		risen.append(c)
		puff(at + Vector3(0, 0.2, 0), Color(0.6, 0.75, 0.95), 20, 2.6, 0.24)
	Sfx.play("rustle", -2.0, 0.6)


func die() -> void:
	super()
	for e: Variant in risen:
		if is_instance_valid(e) and not (e as Node).is_queued_for_deletion():
			(e as Cinderling).take_hit(self, 9)
	Sfx.play("bell", -3.0, 0.35)


func stance(delta: float) -> void:
	var pace: float = Vector2(velocity.x, velocity.z).length()
	_stride += pace * delta * 2.6
	var on: float = minf(1.0, pace * 0.7)
	var limp: float = sin(_stride) * on
	var y: float = 1.0 + absf(limp) * 0.04 + sin(t * 1.7) * 0.01
	var lean := Vector3(0.16 + 0.05 * limp, 0, limp * 0.07)
	var sp := Vector3.ZERO
	var spp := Vector3(0, 0.62, 0.18)
	var head := Vector3(-0.05, sin(t * 0.7) * 0.22, limp * 0.06)
	var rate := 10.0
	var ring := 0.0
	match state:
		"idle":
			lean = Vector3(0.36, 0, 0)
			head = Vector3(0.35, 0, 0)
		"wake":
			var k: float = smoothstep(0.0, 0.7, st)
			lean = Vector3(lerpf(0.36, 0.0, k), 0, 0)
			head = Vector3(lerpf(0.35, -0.2, k), 0, 0.2 * k)
		"heave":
			var k: float = smoothstep(0.0, 0.6, st)
			lean = Vector3(-0.32 * k, -0.35 * k, 0)
			sp = Vector3(-1.35 * k, 0, -0.30 * k)
			spp = Vector3(0, 0.62 + 0.42 * k, 0.12)
			y += 0.05 * k + sin(st * 42.0) * 0.006 * k
		"chop":
			lean = Vector3(0.62, 0.15, 0)
			sp = Vector3(1.05, 0, 0.62)
			spp = Vector3(0, 0.52, 0.46)
			y = 0.92
			rate = 32.0
		"stuck":
			var tug: float = maxf(0.0, sin(st * 9.0))
			lean = Vector3(0.70 - 0.16 * tug, 0.1, 0)
			sp = Vector3(1.05, 0, 0.62)
			spp = Vector3(0, 0.52 + 0.03 * tug, 0.46)
			head = Vector3(-0.3, 0, 0)
			y = 0.90 + 0.03 * tug
			rate = 18.0
		"dig":
			if st < 0.72:
				lean = Vector3(0.55, 0.30, 0)
				sp = Vector3(1.25, 0, 0.55)
				spp = Vector3(0, 0.44, 0.34)
				y = 0.92
			else:
				lean = Vector3(-0.20, -0.50, 0)
				sp = Vector3(-0.55, 0, 0.35)
				spp = Vector3(0, 0.80, 0.30)
				rate = 24.0
		"toll":
			ring = sin(st * TAU * 2.0)
			lean = Vector3(-0.12, 0, 0.10 * ring)
			head = Vector3(-0.35, 0, 0.12 * ring)
			sp = Vector3(0.35, 0, 0)
			spp = Vector3(0.05, 0.42, 0.14)
		"scold":
			# the spade up and down at whatever it is, in time with his chops
			var c: float = clampf(_beat / 1.05, 0.0, 1.0)
			var up: float = smoothstep(0.0, 0.75, c) * (1.0 - smoothstep(0.88, 1.0, c))
			lean = Vector3(lerpf(0.55, -0.25, up), 0, 0)
			sp = Vector3(lerpf(1.0, -1.3, up), 0, lerpf(0.55, -0.25, up))
			spp = Vector3(0, lerpf(0.52, 1.0, up), lerpf(0.42, 0.12, up))
			head = Vector3(0.2, 0, 0)
			rate = 20.0 if up > 0.5 else 30.0
		"reel":
			var w: float = sin(st * 6.0)
			lean = Vector3(-0.34 + 0.08 * w, 0, 0.18 * sin(st * 4.0))
			sp = Vector3(0.25 + 0.2 * w, 0, -0.75)
			spp = Vector3(0.05, 0.50, 0.14)
			head = Vector3(-0.35, 0, 0.35 * sin(st * 7.0))
			rate = 14.0
	_bell.visible = state == "toll"
	_bell.rotation = Vector3(0, 0, 0.42 * ring)
	_trunk.position.y = near_to(_trunk.position.y, y, rate, delta)
	bend(_trunk, lean, rate, delta)
	bend(_spade, sp, rate, delta)
	slide(_spade, spp, rate, delta)
	bend(_hood, head - Vector3(lean.x * 0.5, 0, 0), rate, delta)
	_skirt.rotation = Vector3(0.05 * on, 0, limp * 0.05)
	_skirt.scale.y = near_to(_skirt.scale.y, y, rate, delta)
	# the lantern hangs straight down, more or less, and swings after him
	_lamp.rotation = Vector3(-_trunk.rotation.x + 0.10 * sin(t * 2.1) - 0.18 * on * cos(_stride), 0, -_trunk.rotation.z + 0.12 * sin(t * 1.7 + 1.0))
	_light.light_energy = 1.5 + 0.2 * sin(t * 9.0) + (0.8 * absf(ring))
