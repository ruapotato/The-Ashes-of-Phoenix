class_name EliteMourner
extends FoeElite
## THE MOURNER (the Hollow) - everybody who was sorry afterwards, and never said so to her face. A tall veil with nobody
## holding it up, and two hands that do not quite belong to it. A blade goes through; there is nothing there to be sorry.
##   It sweeps with one long sleeve: the shield turns that. It clasps its hands, and two more close out of the floor under
##   her feet, where the cold light gathers: no shield is any use against those, and she has to be somewhere else.
##   And it goes down into the floor and gets up BEHIND her, and falls on her, all of it at once. No shield holds that
##   either. But if she is not there when it comes down, it falls on the floor, full length, and the veil is pinned under
##   it: there is a face, after all, and it can be reached. (A burst of fire scorches the veil off too, for a moment.)

var _veil: Node3D
var _face: Node3D
var _hands: Array[Node3D] = []
var _train: Node3D
var _hem: Array[Node3D] = []
var _heart: ShaderMaterial
var _light: OmniLight3D
var _pool: MeshInstance3D         # the dark it goes about in under the floor
var _marks: Array[MeshInstance3D] = []
var _grab: Array[Node3D] = []
var _where := Vector3.ZERO
var _long := 2.4
var _burnt := 0.0
var _sink := 0.0
var _last := ""


func _init() -> void:
	super()
	hp = 8
	thick = 0.5
	head_y = 2.75
	open_cuts = 4
	damage = 2
	roam = 7.5
	chips = Color(0.72, 0.80, 0.95)
	turn_rate = 3.0
	wake_time = 1.1
	tells = {"lift": "shield", "sweep": "shield", "clasp": "dodge", "rise": "dodge", "fall_on": "dodge"}
	openings = ["unveiled"]
	collider(capsule_shape(0.44, 2.2), Vector3(0, 1.1, 0))


func sculpt() -> void:
	var ash := Color(0.66, 0.67, 0.74)
	var deep := Color(0.17, 0.18, 0.25)
	var grey := Color(0.40, 0.41, 0.50)
	var pale := Color(0.90, 0.89, 0.90)
	_heart = Mats.toon(Color(0.7, 0.88, 1.0), {"emission": Color(0.9, 1.6, 2.4), "outline": 0.0})
	_train = pivot(body, Vector3.ZERO)
	part(_train, shape("mourner_gown", func() -> Array:
		var g := RandomNumberGenerator.new()
		g.seed = 41
		var b: Array = [bit(MeshKit.column([[0.22, 0.20, 0.20], [0.55, 0.27, 0.25], [1.0, 0.21, 0.18], [1.35, 0.20, 0.16], [1.62, 0.26, 0.18], [1.80, 0.17, 0.14], [1.90, 0.08, 0.08]], 18), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, deep.darkened(0.3), grey)]
		for ring_ in 3:       # hanging grey, burnt to lace at the bottom, and it does not touch the floor
			for i in 17:
				var a: float = TAU * (i + 0.33 * ring_) / 17.0
				var out := Vector3(sin(a), 0, cos(a))
				var top: float = 1.62 - ring_ * 0.30
				b.append(blade(out * Vector3(0.20, 0, 0.16) + Vector3(0, top, 0), out * (0.50 - 0.06 * ring_) + Vector3(sin(a * 3.0) * 0.05, 0.10 + g.randf_range(-0.02, 0.20) + ring_ * 0.10, 0), 0.075, ash.lerp(grey, g.randf() * 0.7), deep.lerp(grey, g.randf() * 0.4), Vector3(0, 0, 0) - out * 0.05, Vector3(cos(a), 0, -sin(a)), 0.016, 0.72))
		return b), skin)
	for i in 6:      # tatters that trail
		var a: float = TAU * i / 6.0 + 0.3
		var h: Node3D = pivot(_train, Vector3(sin(a) * 0.30, 0.55, cos(a) * 0.30))
		h.set_meta("a", a)
		part(h, shape("mourner_tatter_%d" % (i % 3), func() -> Array:
			var b: Array = []
			for k in 3:
				b.append(blade(Vector3((k - 1) * 0.07, 0, 0), Vector3((k - 1) * 0.13, -0.42 - 0.08 * ((k + i) % 3), 0.04 * k), 0.05, grey, deep, Vector3(0.03 * k, 0, 0.05), Vector3.RIGHT, 0.010, 0.5))
			return b), skin, Vector3.ZERO, Vector3.ONE, Vector3(0, a, 0))
		_hem.append(h)
	_face = pivot(body, Vector3(0, 1.92, 0.02))
	part(_face, shape("mourner_face", func() -> Array:
		# a mask with its eyes shut, cracked from the hair to the chin; long hair, all ash
		var b: Array = [lump(Vector3(0, 0.12, 0), Vector3(0.150, 0.205, 0.150), pale, pale.darkened(0.08), 0.025, 5)]
		b.append(blade(Vector3(0, 0.15, 0.138), Vector3(0, 0.055, 0.176), 0.022, pale, pale, Vector3(0, 0.01, 0.012), Vector3.RIGHT, 0.022, 0.65))
		for sx: float in [1.0, -1.0]:
			b.append(stick(Vector3(sx * 0.030, 0.135, 0.142), Vector3(sx * 0.105, 0.130, 0.112), 0.009, 0.006, deep, Vector3(0, -0.022, 0.012), 5))
			b.append(blade(Vector3(sx * 0.028, 0.200, 0.140), Vector3(sx * 0.115, 0.178, 0.105), 0.012, grey, grey, Vector3(0, 0.022, 0.01), Vector3.UP, 0.010, 0.4))
			b.append(stick(Vector3(sx * 0.066, 0.110, 0.140), Vector3(sx * 0.072, -0.02, 0.122), 0.007, 0.003, Color(0.45, 0.60, 0.85), Vector3(0, 0, 0.012), 4))
		b.append(lump(Vector3(0, 0.005, 0.138), Vector3(0.034, 0.014, 0.016), Color(0.62, 0.50, 0.54)))
		for e: Array in [[Vector3(0.05, 0.31, 0.09), Vector3(0.015, 0.22, 0.145)], [Vector3(0.015, 0.22, 0.145), Vector3(0.050, 0.155, 0.140)], [Vector3(0.050, 0.155, 0.142), Vector3(0.025, 0.05, 0.150)], [Vector3(0.025, 0.05, 0.150), Vector3(0.045, -0.06, 0.105)]]:
			b.append(stick(e[0], e[1], 0.007, 0.007, deep, Vector3.ZERO, 4))
		var g := RandomNumberGenerator.new()
		g.seed = 9
		for i in 22:
			var a: float = lerpf(0.75, TAU - 0.75, i / 21.0)
			var out := Vector3(sin(a), 0, cos(a))
			b.append(blade(out * 0.06 + Vector3(0, 0.31, -0.02), out * 0.21 + Vector3(0, -0.48 - g.randf() * 0.30, -0.05), 0.044, ash.lerp(grey, g.randf()), deep.lerp(grey, g.randf()), out * 0.13 + Vector3(0, 0.05, 0), Vector3(cos(a), 0, -sin(a)), 0.016, 0.35))
		return b), skin)
	# the veil: over all of it, down past the breast, held by a ring of dead flowers
	_veil = pivot(body, Vector3(0, 2.24, 0.0))
	part(_veil, shape("mourner_veil", func() -> Array:
		var g := RandomNumberGenerator.new()
		g.seed = 43
		var b: Array = []
		for lay_ in 2:
			for i in 17:
				var a: float = TAU * (i + 0.5 * lay_) / 17.0
				var out := Vector3(sin(a), 0, cos(a))
				var long: float = (1.05 if lay_ == 0 else 0.78) + g.randf_range(-0.10, 0.10) + 0.18 * absf(sin(a * 0.5))
				var pts: PackedVector3Array = MeshKit.bezier(out * 0.02 + Vector3(0, 0.035, 0), out * 0.24 + Vector3(0, 0.03, 0), out * (0.235 + 0.02 * lay_) + Vector3(0, -0.38, 0.03), out * Vector3(0.40, 0, 0.36) + Vector3(0, -long, 0.03), 10)
				b.append(bit(MeshKit.tube(pts, MeshKit.taper(pts.size(), Vector2(0.020, 0.010), Vector2(0.072, 0.012), 0.75, 0.018), 6, Vector3(cos(a), 0, -sin(a))), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, ash.lightened(0.18), grey.lerp(ash, g.randf())))
		b.append(bit(MeshKit.ring(0.195, 0.195, Vector2(0.018, 0.018), 22, 6), Vector3(0, 0.0, 0), Vector3.ONE, Vector3(0.08, 0, 0), deep))
		for i in 11:
			var a: float = TAU * i / 11.0
			var at := Vector3(sin(a) * 0.205, 0.01 - cos(a) * 0.015, cos(a) * 0.205)
			for p in 5:
				var pa: float = TAU * p / 5.0
				var n := Vector3(sin(a), 0.35, cos(a)).normalized()
				var side: Vector3 = n.cross(Vector3.UP).normalized()
				var pet: Vector3 = side * cos(pa) + n.cross(side) * sin(pa)
				b.append(blade(at, at + pet * 0.062 + n * 0.022, 0.026, grey if i % 3 else Color(0.52, 0.30, 0.34), pale.darkened(0.25), n * 0.018, n.cross(pet), 0.008, 0.6))
			b.append(lump(at + Vector3(sin(a), 0.35, cos(a)).normalized() * 0.018, Vector3.ONE * 0.018, deep))
		return b), skin)
	# hands, with a yard of sleeve to each and no arm
	for sx: float in [1.0, -1.0]:
		var h: Node3D = pivot(body, Vector3(sx * 0.48, 1.22, 0.30))
		part(h, shape("mourner_hand_%d" % int(sx), func() -> Array: return _hand(sx, pale, ash, grey, deep, true)), skin)
		_hands.append(h)
	_light = OmniLight3D.new()
	_light.light_color = Color(0.65, 0.82, 1.0)
	_light.light_energy = 1.0
	_light.omni_range = 5.0
	_light.position = Vector3(0, 1.5, 0.7)
	body.add_child(_light)
	part(body, WorldProps.mesh("mourner_heart", func() -> Mesh: return MeshKit.gem(5, 0.5, 1.2, 1.0, 0.1)), _heart, Vector3(0, 1.36, 0.17), Vector3(0.09, 0.09, 0.07))
	_pool = blot(Color(0.03, 0.04, 0.09, 0.85))
	_pool.visible = false
	add_child(_pool)
	for sx: float in [1.0, -1.0]:
		var m: MeshInstance3D = blot(Color(0.35, 0.65, 1.0, 0.75))
		m.visible = false
		add_child(m)
		_marks.append(m)
		var h: Node3D = Node3D.new()
		h.top_level = true
		h.visible = false
		add_child(h)
		part(h, shape("mourner_grab_%d" % int(sx), func() -> Array: return _hand(sx, Color(0.62, 0.76, 0.95), ash, grey, deep, false)), skin, Vector3.ZERO, Vector3.ONE * 2.6)
		_grab.append(h)


## A long hand, palm in and fingers up; with a sleeve falling away below it, or torn off short.
static func _hand(sx: float, pale: Color, ash: Color, grey: Color, deep: Color, sleeve: bool) -> Array:
	var b: Array = [lump(Vector3(0, 0.02, 0), Vector3(0.045, 0.085, 0.068), pale, pale.darkened(0.1), 0.04, 6), stick(Vector3(0, -0.05, 0), Vector3(sx * 0.02, -0.20, -0.03), 0.040, 0.032, pale, Vector3.ZERO, 8, ash)]
	for f in 4:
		var z: float = 0.052 - f * 0.035
		var long: float = [0.13, 0.155, 0.145, 0.11][f]
		var k1 := Vector3(-sx * 0.012, 0.09 + long * 0.45, z * 1.25)
		b.append(stick(Vector3(0, 0.08, z), k1, 0.0165, 0.0145, pale, Vector3.ZERO, 7))
		b.append(lump(k1, Vector3.ONE * 0.017, pale.darkened(0.06)))
		b.append(stick(k1, k1 + Vector3(-sx * long * 0.42, long * 0.50, z * 0.15), 0.0145, 0.007, pale, Vector3(sx * 0.008, 0.01, 0), 7, ash))
	b.append(stick(Vector3(-sx * 0.01, -0.01, 0.055), Vector3(-sx * 0.05, 0.085, 0.105), 0.019, 0.010, pale, Vector3(0, 0, 0.018), 7))
	var g := RandomNumberGenerator.new()
	g.seed = 77
	for i in 9:
		var a: float = TAU * i / 9.0
		var out := Vector3(sin(a), 0, cos(a))
		if sleeve:
			b.append(blade(out * 0.05 + Vector3(sx * 0.01, -0.10, -0.02), out * 0.17 + Vector3(-sx * 0.10, -0.62 - g.randf() * 0.24, -0.20), 0.062, ash, grey.lerp(deep, g.randf()), out * 0.05, Vector3(cos(a), 0, -sin(a)), 0.014, 0.7))
		else:
			b.append(blade(out * 0.035 + Vector3(sx * 0.02, -0.14, -0.03), out * 0.13 + Vector3(sx * 0.02, -0.34, -0.03), 0.040, grey, deep, out * 0.03, Vector3(cos(a), 0, -sin(a)), 0.014, 0.6))
	return b


func wake() -> void:
	Sfx.play("wisp", -3.0, 0.5)


func scorched() -> void:
	if _burnt > 0.0 or state in ["under", "sink"]:
		return
	_burnt = 9.0
	_clear_marks()
	_long = 1.2
	go("unveiled")
	Sfx.play("flame", -2.0, 0.9)
	puff(global_position + Vector3(0, 2.0, 0), Color(1.0, 0.7, 0.35), 24, 3.0, 0.2)


func turned(from: Node3D) -> void:
	Sfx.play("wisp", -9.0, 1.2)
	spark(from, Color(0.6, 0.65, 0.8), 10)


func blow_from() -> Vector3:
	return global_position


func way_out(ember: EmberPlayer) -> Vector3:
	if state in ["rise", "fall_on"]:
		# away from it, the way it is facing: out from under
		var fwd: Vector3 = global_basis.z
		fwd.y = 0.0
		var side: Vector3 = fwd.cross(Vector3.UP) * _side
		return (fwd * 0.8 + side * 0.6).normalized()
	var off: Vector3 = ember.global_position - _where
	off.y = 0.0
	if off.length() < 0.35:
		off = global_basis.x * _side
	return ember.global_position + off.normalized() * 3.0 - ember.global_position


func stalk(delta: float, ember: EmberPlayer, to: Vector3, dist: float) -> void:
	_burnt = maxf(0.0, _burnt - delta)
	prowl(to, dist, 3.4, 2.3, delta)
	if rest > 0.0 or st < 0.35:
		return
	if dist < 3.8 and in_front(to, 0.7) and _last != "lift":
		if begin("lift"):
			_last = "lift"
			Sfx.play("wisp", -6.0, 0.8)
	elif rng.randf() < 0.05 and dist < 9.0:
		var next: String = "sink" if _last != "sink" else ("clasp" if rng.randf() < 0.6 else "lift")
		if next == "lift" and dist > 3.0:
			next = "clasp"
		if begin(next):
			_last = next
			if next == "clasp":
				_where = ember.global_position
				Sfx.play("bell", -8.0, 0.4)
			elif next == "sink":
				Sfx.play("rustle", -3.0, 0.5)


func act(delta: float, ember: EmberPlayer, to: Vector3, dist: float) -> void:
	_burnt = maxf(0.0, _burnt - delta)
	match state:
		"lift":
			turn(to, 3.4, delta)
			walk(to, 1.8 if dist > 2.0 else 0.0, delta)
			if st > 0.82:
				go("sweep")
				velocity = global_basis.z * 3.0
				Sfx.play("swing", -1.0, 0.5)
		"sweep":
			stand(delta)
			var got: String = blow(ember, 2.6, damage, 0.1) if st > 0.08 else ""
			if got != "" or st > 0.25:
				rest = 0.9 if got != "hit" else 1.4
				go("recover")
		"clasp":
			stand(delta)
			turn(to, 2.5, delta)
			# the light gathers where she is, and stops following her a good while before the hands come
			if st < 0.55:
				_where = _where.lerp(ember.global_position, 1.0 - exp(-9.0 * delta))
			_show_marks(minf(st / 0.9, 1.0))
			if st > 1.15:
				go("clap")
				Sfx.play("stone", -2.0, 1.6)
				Sfx.play("hit", 0.0, 0.4)
				puff(_where + Vector3(0, 0.3, 0), chips, 26, 3.6, 0.2)
				var off: Vector3 = ember.global_position - _where
				if Vector2(off.x, off.z).length() < 1.25 and absf(off.y) < 1.3:
					strike(ember, ember.global_position, damage)      # from under her own feet: nothing to raise a shield against
		"clap":
			stand(delta)
			_hands_up(st)
			if st > 0.6:
				_clear_marks()
				rest = 0.9
				go("stalk")
		"sink":
			stand(delta)
			if st > 0.55:
				collision_layer = 0
				go("under")
		"under":
			# it goes round her, wide, and comes up at her back
			var goal: Vector3 = ember.global_position - ember.global_basis.z * 2.0
			var way: Vector3 = goal - global_position
			way.y = 0.0
			walk(way, 7.0 if way.length() > 0.6 else 0.0, delta, 50.0)
			if st > 0.75 and way.length() < 0.8 or st > 1.7:
				_where = global_position
				collision_layer = 1
				go("rise")
				rotation.y = atan2(to.x, to.z)
				Sfx.play("wisp", 0.0, 0.62)
				Sfx.play("rustle", -4.0, 1.2)
		"rise":
			stand(delta)
			turn(to, 4.5, delta)
			if st > 0.95:
				go("fall_on")
				velocity = global_basis.z * 5.0
				Sfx.play("swing", 0.0, 0.42)
		"fall_on":
			stand(delta, 12.0)
			var got2 := ""
			if st > 0.08 and not _struck and can_touch(ember, 2.4, 0.35) and not ember.untouchable():
				# all of it at once, from above: a shield is no roof
				_struck = true
				ember.hurt(damage, global_position + Vector3(0, 2.0, 0), true)
				got2 = "hit"
			if got2 == "hit":
				rest = 1.4
				go("recover")
			elif st > 0.28:
				# it fell on nobody, full length, and the veil is pinned under it
				_long = 3.0
				go("unveiled")
				Sfx.play("rustle", 0.0, 1.5)
				Sfx.play("stone", -6.0, 0.7)
				puff(global_position + global_basis.z * 1.2 + Vector3(0, 0.2, 0), chips, 30, 3.0, 0.2)
		"unveiled":
			stand(delta, 9.0)
			if st > _long:
				rest = 0.6
				go("recover")


func go(next: String) -> void:
	super(next)
	if next != "under":
		collision_layer = 1
	if not next in ["clasp", "clap"]:
		_clear_marks()


func _show_marks(k: float) -> void:
	var under: Dictionary = floor_at(_where + Vector3(0, 0.3, 0), 1.2, 3.0)
	for i in 2:
		_marks[i].visible = not under.is_empty()
		if _marks[i].visible:
			var s: float = 1.0 if i == 0 else -1.0
			lay(_marks[i], under, 0.45 + 0.85 * k)
			_marks[i].global_position += _side_way() * s * 0.45 * (1.4 - k)
			_grab[i].visible = k > 0.35
			_grab[i].global_transform = Transform3D(Basis(Vector3.UP, atan2(_side_way().x, _side_way().z) - PI * 0.5), (under["position"] as Vector3) + _side_way() * s * 1.05 + Vector3(0, -0.62 + 0.45 * smoothstep(0.35, 1.0, k), 0))


func _side_way() -> Vector3:
	return global_basis.x


func _hands_up(s_: float) -> void:
	var shut: float = smoothstep(0.0, 0.10, s_)
	var gone: float = smoothstep(0.35, 0.6, s_)
	for i in 2:
		var s: float = 1.0 if i == 0 else -1.0
		var yaw: float = atan2(_side_way().x, _side_way().z) - PI * 0.5
		_grab[i].global_transform = Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, s * 0.30 * shut), _where + _side_way() * s * lerpf(1.05, 0.22, shut) + Vector3(0, 0.62 * shut - 1.9 * gone, 0))


func _clear_marks() -> void:
	for i in _marks.size():
		_marks[i].visible = false
		_grab[i].visible = false


func die() -> void:
	super()
	_clear_marks()
	_pool.visible = false
	Sfx.play("wisp", 0.0, 0.4)


## Nothing falls. It lets go of the shape, and goes up.
func die_pose(k: float) -> void:
	var f: float = smoothstep(0.1, 1.0, k)
	body.position.y = f * 0.7
	body.scale = Vector3(1.0 - 0.55 * f, 1.0 + 0.35 * f, 1.0 - 0.55 * f) * (1.0 - smoothstep(0.75, 1.0, k) * 0.98)
	body.rotation.y += 0.05
	_light.light_energy = 1.0 + 3.0 * sin(f * PI)
	if k > 0.25 and fmod(k, 0.14) < 0.016:
		puff(global_position + Vector3(0, 1.0 + f, 0), chips, 12, 1.6, 0.2)


func stance(delta: float) -> void:
	var pace: float = Vector2(velocity.x, velocity.z).length()
	var sway: float = sin(t * 1.3)
	var y: float = 0.12 + 0.05 * sin(t * 1.9)
	var lean := Vector3(0.10 * minf(1.0, pace * 0.5), 0, 0.03 * sway)
	var h0 := Vector3(0.34, 1.18 + 0.03 * sway, 0.34)         # hands held before it
	var h1 := Vector3(-0.34, 1.18 - 0.03 * sway, 0.34)
	var r0 := Vector3(0.5, 0.2, 0.3)
	var r1 := Vector3(0.5, -0.2, -0.3)
	var rate := 9.0
	var down := 0.0
	var off := 0.0                 # the veil: 0 on, 1 thrown back
	var bow := 0.30
	match state:
		"idle":
			h0 = Vector3(0.05, 1.20, 0.34)
			h1 = Vector3(-0.05, 1.20, 0.34)
			r0 = Vector3(0.3, 0, 0.15)
			r1 = Vector3(0.3, 0, -0.15)
			lean = Vector3(0.12, 0, 0)
			bow = 0.5
		"wake":
			bow = 0.5 - 0.6 * smoothstep(0.2, 0.9, st)
			y = 0.12 + 0.20 * smoothstep(0.0, 0.9, st)
		"lift":
			var k: float = smoothstep(0.0, 0.6, st)
			h1 = Vector3(-0.34 - 0.45 * k, 1.18 + 1.0 * k, 0.34 - 0.55 * k)
			r1 = Vector3(-0.5 * k, 0, 0.7 * k)
			lean = Vector3(-0.12 * k, -0.40 * k, 0.08 * k)
			rate = 12.0
		"sweep":
			h1 = Vector3(0.65, 0.95, 1.15)
			r1 = Vector3(1.4, 0.9, 0.6)
			lean = Vector3(0.30, 0.55, 0)
			rate = 26.0
		"clasp":
			var k: float = smoothstep(0.0, 1.0, st)
			h0 = Vector3(0.62 - 0.10 * k, 1.55, 0.55)
			h1 = Vector3(-0.62 + 0.10 * k, 1.55, 0.55)
			r0 = Vector3(0, 0, 0.35)
			r1 = Vector3(0, 0, -0.35)
			bow = -0.1
			y = 0.26
		"clap":
			h0 = Vector3(0.06, 1.45, 0.62)
			h1 = Vector3(-0.06, 1.45, 0.62)
			r0 = Vector3(0, 0, 0.1)
			r1 = Vector3(0, 0, -0.1)
			bow = 0.4
			rate = 30.0
		"sink":
			down = smoothstep(0.0, 0.5, st)
			h0 = Vector3(0.45, 1.9, 0.2)
			h1 = Vector3(-0.45, 1.9, 0.2)
		"under":
			down = 1.0
		"rise":
			down = 1.0 - smoothstep(0.0, 0.42, st)
			var k: float = smoothstep(0.25, 0.8, st)
			h0 = Vector3(0.55, 1.4 + 0.95 * k, 0.15)
			h1 = Vector3(-0.55, 1.4 + 0.95 * k, 0.15)
			r0 = Vector3(-0.4, 0, -0.3)
			r1 = Vector3(-0.4, 0, 0.3)
			lean = Vector3(-0.22 * k, 0, 0)
			y = 0.12 + 0.25 * k
			bow = -0.1
			rate = 13.0
		"fall_on":
			h0 = Vector3(0.25, 0.85, 1.25)
			h1 = Vector3(-0.25, 0.85, 1.25)
			r0 = Vector3(1.5, 0, 0)
			r1 = Vector3(1.5, 0, 0)
			lean = Vector3(0.60, 0, 0)
			y = 0.0
			rate = 28.0
		"unveiled":
			off = smoothstep(0.0, 0.25, st) * (1.0 - smoothstep(_long - 0.35, _long, st))
			h0 = Vector3(0.20 + 0.03 * sin(st * 9.0), 1.72, 0.40)       # trying to cover its face, and not managing
			h1 = Vector3(-0.55, 0.85, 0.15)
			r0 = Vector3(0.2, 0.6, 0.5)
			r1 = Vector3(1.2, 0, -0.4)
			lean = Vector3(0.26 + 0.05 * sin(st * 5.0), 0, 0.10 * sin(st * 3.0))
			bow = 0.12
			y = 0.0
			rate = 15.0
	_sink = near_to(_sink, down, 16.0, delta)
	body.position.y = near_to(body.position.y, y, rate, delta) if _sink < 0.02 else y * (1.0 - _sink)
	body.scale = Vector3(1.0 + 0.5 * _sink, maxf(0.02, 1.0 - _sink), 1.0 + 0.5 * _sink)
	body.visible = _sink < 0.95
	_pool.visible = _sink > 0.1
	if _pool.visible:
		var under: Dictionary = floor_at(global_position + Vector3(0, 0.2, 0))
		_pool.visible = not under.is_empty()
		if _pool.visible:
			lay(_pool, under, 1.0 * _sink * (1.0 + 0.1 * sin(t * 17.0)), 0.04)
	bend(_train, lean, rate, delta)
	slide(_face, Vector3(lean.y * 0.4, 1.92 - absf(lean.x) * 0.10, 0.02 + sin(lean.x) * 1.85), rate, delta)
	bend(_face, Vector3(bow - off * 0.15, lean.y * 0.6, lean.z), rate, delta)
	# the veil is carried by the head, or slides off behind it
	var head: Transform3D = _face.transform
	var worn_: Vector3 = head * Vector3(0, 0.32, 0)
	var back_: Vector3 = head * Vector3(0.12, 0.10, -0.24)
	_veil.position = worn_.lerp(back_, off)
	_veil.rotation = Vector3(_face.rotation.x * 0.35 - 0.95 * off + 0.03 * sin(t * 2.7), lean.y * 0.5, 0.03 * sin(t * 2.1) + 0.25 * off)
	_veil.scale = Vector3(1.0 - 0.30 * off, 1.0, 1.0 - 0.30 * off)
	slide(_hands[0], h0, rate, delta)
	slide(_hands[1], h1, rate, delta)
	bend(_hands[0], r0, rate, delta)
	bend(_hands[1], r1, rate, delta)
	for h: Node3D in _hem:
		var a: float = h.get_meta("a")
		h.rotation = Vector3(0.22 * sin(t * 2.3 + a * 2.0) - 0.30 * minf(1.0, pace * 0.4), 0, 0.18 * cos(t * 1.9 + a * 3.0))
	_heart.set_shader_parameter("emission", Color(0.9, 1.6, 2.4) * (0.7 + 0.3 * sin(t * 4.0) + 1.4 * off))
	_light.light_energy = 0.9 + 1.2 * off
