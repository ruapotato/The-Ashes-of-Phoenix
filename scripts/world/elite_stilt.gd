class_name EliteStilt
extends FoeElite
## THE STILT (the Shrine) - a heron as tall as a door, made of bronze and reeds to stand in the keepers' garden, and very
## patient. It carries one wing before it like a pavise, and a blade slides off it, from whatever side.
##   It will not be fought up close. Come near and it beats her off with both wings; stand in front of it and it stabs.
##   A shield takes either, and that is all a shield does here. What it likes is to go up, and come down beak first where
##   she is: its shadow follows her on the floor, and then stops following. Still standing in it, she is speared (or,
##   behind a shield, thrown down); gone from it, the beak goes into the floor up to the eyes, and there it stays a while,
##   tail in the air and legs going, and can be cut.
##   A bolt sets light to the reeds: it runs about in a fright, no easier to cut for that.

const COMMIT := 0.42           # seconds into its leap when the shadow stops following her
const LANDS := 1.0             # and when it comes down

var _hips: Node3D
var _neck: Node3D
var _bend_: Node3D
var _head: Node3D
var _wings: Array[Node3D] = []
var _legs: Array[Node3D] = []
var _shins: Array[Node3D] = []
var _stride := 0.0
var _mark: MeshInstance3D
var _ring: MeshInstance3D
var _ring_mat: ShaderMaterial
var _from := Vector3.ZERO
var _aim := Vector3.ZERO
var _burnt := 0.0
var _smoke: CPUParticles3D
var _long := 2.0


func _init() -> void:
	super()
	death = "crumple"
	hp = 8
	thick = 0.45
	head_y = 2.75
	chips = Color(0.45, 0.62, 0.48)
	turn_rate = 3.2
	tells = {"draw": "shield", "stab": "shield", "spread": "shield", "beat": "shield", "over": "dodge"}
	openings = ["stuck"]
	open_cuts = 3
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
	_mark = blot(Color(0.01, 0.02, 0.04, 0.85))
	_mark.visible = false
	add_child(_mark)
	# and a ring round the shadow: pale while it is still following her, hot and still once it has made up its mind
	_ring = MeshInstance3D.new()
	_ring.mesh = WorldProps.mesh("stilt_ring", func() -> Mesh: return MeshKit.ring(1.0, 1.0, Vector2(0.045, 0.02), 40, 4))
	_ring_mat = Mats.toon(Color(1.0, 0.95, 0.8), {"emission": Color(1.2, 1.1, 0.9), "outline": 0.0})
	_ring.material_override = _ring_mat
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring.top_level = true
	_ring.visible = false
	add_child(_ring)


func wake() -> void:
	Sfx.play("chirp", -4.0, 0.28)
	Sfx.play("swing", -8.0, 0.5)


func scorched() -> void:
	if _burnt > 0.0:
		return
	if state in ["over", "stuck"]:
		return
	_burnt = 9.0
	_hide_mark()
	_long = 2.4
	go("ablaze")
	Sfx.play("flame", -3.0, 1.2)
	Sfx.play("chirp", -3.0, 0.4)


func armour(_from: Node3D, dmg: int) -> int:
	return dmg if state in openings else 0


## The dive is the only thing a shield will not take cleanly, so it says so only once the shadow has stopped following.
func coming() -> String:
	if dying:
		return ""
	if state == "crouch":
		return "dodge"
	return str(tells.get(state, ""))


## The shadow has stopped following her: now is the time to be out of it.
func committed() -> bool:
	return state == "over" and st > COMMIT


## Out of the shadow, the shortest way.
func way_out(ember: EmberPlayer) -> Vector3:
	var off: Vector3 = ember.global_position - _aim
	off.y = 0.0
	if off.length() < 0.3:
		off = (ember.global_position - global_position).cross(Vector3.UP)
		off.y = 0.0
	return off.normalized()


## Where it will come down (Vector3.INF if it is not on its way).
func landing() -> Vector3:
	return _aim if state in ["crouch", "over"] else Vector3.INF


func _pull_free() -> void:
	rest = 0.9
	go("recover")
	Sfx.play("swing", -4.0, 0.5)
	puff(global_position + global_basis.z * 1.5 + Vector3(0, 0.15, 0), Color(0.55, 0.5, 0.45), 14, 2.6, 0.16)


func stalk(delta: float, ember: EmberPlayer, to: Vector3, dist: float) -> void:
	_burnt = maxf(0.0, _burnt - delta)
	# it keeps a good way off her, and steps back from her, long-legged
	prowl(to, dist, 5.2, 2.9, delta)
	if rest > 0.0 or st < 0.3:
		return
	if dist < 2.2:
		if begin("spread"):
			Sfx.play("swing", -6.0, 0.6)
	elif dist < 3.5 and in_front(to, 0.85):
		if begin("draw"):
			Sfx.play("chirp", -9.0, 0.45)
	elif dist >= 3.5 and dist < 11.0 and (st > 1.6 or rng.randf() < 0.02):
		if begin("crouch"):
			Sfx.play("swing", -8.0, 0.45)


func act(delta: float, ember: EmberPlayer, to: Vector3, dist: float) -> void:
	_burnt = maxf(0.0, _burnt - delta)
	match state:
		"draw":
			walk(to, 1.6 if dist > 2.2 else 0.0, delta)
			turn(to, 4.0, delta)
			if st > 0.72:
				go("stab")
				velocity = global_basis.z * 2.6
				Sfx.play("swing", -3.0, 1.1)
		"stab":
			stand(delta, 10.0)
			if st > 0.07:
				var got: String = blow(ember, 2.85, damage, 0.86)
				if got != "":
					# on a shield it only rocks back on its heels: there is nothing in that for her
					rest = 1.0 if got == "hit" else 0.6
					velocity = -global_basis.z * (0.0 if got == "hit" else 2.0)
					go("recover")
					return
			if st > 0.24:
				rest = 0.6
				go("recover")
		"spread":
			stand(delta)
			turn(to, 3.0, delta)
			if st > 0.62:
				go("beat")
				Sfx.play("swing", 0.0, 0.42)
		"beat":
			stand(delta)
			var got2: String = blow(ember, 2.2, damage, -1.0)
			if got2 != "":
				ember.velocity += Vector3(to.normalized().x, 0, to.normalized().z) * 6.0
			if got2 != "" or st > 0.22:
				rest = 0.8
				go("recover")
		"crouch":
			stand(delta)
			turn(to, 4.0, delta)
			_aim = _inside(ember.global_position)
			_show_mark(0.25)
			if st > 0.55:
				_from = global_position
				go("over")
				velocity.y = 10.0
				Sfx.play("swing", -2.0, 0.4)
				Sfx.play("chirp", -6.0, 0.3)
		"over":
			# up - the shadow under her all the while - and then it has made up its mind, and down
			if st < COMMIT:
				_aim = _aim.lerp(_inside(ember.global_position), 1.0 - exp(-12.0 * delta))
			elif st - delta < COMMIT:
				Sfx.play("swing", -3.0, 0.75)
			var left: Vector3 = _aim - global_position
			left.y = 0.0
			var due: float = maxf(0.1, LANDS - st)
			velocity.x = left.x / due
			velocity.z = left.z / due
			var flat: Vector2 = Vector2(velocity.x, velocity.z).limit_length(14.0)
			velocity.x = flat.x
			velocity.z = flat.y
			_show_mark(0.6 + 0.6 * minf(1.0, st / COMMIT))
			if st > 0.3 and is_on_floor():
				_hide_mark()
				velocity = Vector3.ZERO
				Sfx.play("stone", -3.0, 2.0)
				puff(global_position + Vector3(0, 0.1, 0), Color(0.6, 0.62, 0.6), 22, 3.4, 0.2)
				var got3: String = blow(ember, 1.6, damage + 1, -1.0)
				if got3 == "":
					# nobody there: the beak goes in to the eyes
					_long = 2.6
					go("stuck")
					Sfx.play("step_wood", -1.0, 1.3)
					Sfx.play("block", -8.0, 0.5)
					puff(global_position + global_basis.z * 0.9 + Vector3(0, 0.1, 0), Color(0.5, 0.44, 0.36), 16, 2.4, 0.16)
				else:
					rest = 1.0
					velocity = -global_basis.z * 2.0
					go("recover")
			elif st > 1.7:
				_hide_mark()
				go("recover")
		"ablaze":
			var a: float = st * 4.0
			walk(Vector3(sin(a), 0, cos(a)), 2.2, delta)
			turn(Vector3(sin(a), 0, cos(a)), 6.0, delta)
			if st > _long:
				go("recover")
		"stuck":
			stand(delta, 9.0)
			if fmod(st, 0.45) < delta:
				Sfx.play("step_wood", -9.0, 1.6 + 0.2 * sin(st * 3.0))
				puff(global_position + global_basis.z * 1.05 + Vector3(0, 0.05, 0), Color(0.5, 0.44, 0.36), 5, 1.6, 0.12)
			if st > _long:
				_pull_free()


## Within its ring, where it can come down.
func _inside(p: Vector3) -> Vector3:
	var off: Vector3 = p - home
	off.y = 0.0
	return home + off.limit_length(roam - 0.3)


func _show_mark(size: float) -> void:
	var under: Dictionary = floor_at(_aim, 1.5, 3.0)
	_mark.visible = not under.is_empty()
	_ring.visible = _mark.visible
	if _mark.visible:
		lay(_mark, under, size)
		var set_: bool = committed()
		lay(_ring, under, size * (1.0 if set_ else 1.35 + 0.15 * sin(t * 14.0)), 0.07)
		_ring_mat.set_shader_parameter("emission", Color(3.0, 0.9, 0.15) if set_ else Color(1.2, 1.1, 0.9))


func _hide_mark() -> void:
	_mark.visible = false
	_ring.visible = false


func die() -> void:
	super()
	_hide_mark()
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
		"draw":
			var k: float = smoothstep(0.0, 0.45, st)
			n1 = lerpf(-0.55, -1.20, k)
			n2 = lerpf(0.95, 2.05, k)
			hd = lerpf(-0.36, -0.80, k)
			tip = -0.14 * k
			rate = 14.0
		"stab":
			n1 = 1.05
			n2 = 0.22
			hd = -1.12 + 1.25
			tip = 0.34
			y = 1.08
			knee = 0.35
			rate = 40.0
		"stuck":
			# beak in the floor to the eyes, tail up, wings and legs going: hauling at it
			var tug: float = maxf(0.0, sin(st * 9.0))
			n1 = 1.55 - tug * 0.12
			n2 = 0.55
			hd = 0.75
			tip = 0.78 - tug * 0.10
			y = 1.02 + tug * 0.05
			knee = 0.25 + 0.35 * tug
			wing0 = Vector3(0, 0.5 + 0.3 * tug, 1.5 + tug * 0.4)
			wing1 = Vector3(0, -0.5 - 0.3 * tug, -1.5 - tug * 0.4)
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
			var dive: float = smoothstep(COMMIT - 0.05, COMMIT + 0.2, st)
			n1 = lerpf(-0.6, 1.3, dive)
			n2 = lerpf(1.4, 0.35, dive)
			hd = lerpf(-0.2, 0.7, dive)
			tip = lerpf(-0.2, 0.75, dive)
			knee = 0.7
			rate = 18.0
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
