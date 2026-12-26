class_name AerieLull
extends FoeKit
## A lull: a heap of old dust that has gone to sleep on something, usually a wind. It has a sleepy face, two mittens
## and other people's buttons in it, and it is much heavier than it looks. Woken, it gathers itself up tall (that is
## the warning), flops at whoever woke it, and lies flat for a while getting its breath: that is the moment. While it
## lives, whatever it was sitting on stays stopped up.

const FLOP := 2.3

var big := 1.0
var _heap: Node3D
var _face: Node3D
var _lids: Array[Node3D] = []
var _mitts: Array[Node3D] = []
var _shade: MeshInstance3D
var _struck_her := false
var _snore := 0.0


func _init(p_big: float = 1.0) -> void:
	super()
	big = p_big
	hp = 3 if big < 1.4 else 6
	notice = 7.5
	leash = 13.0
	stones = Vector2i(1, 3)
	five_chance = 0.3
	heart_chance = 0.45
	skin = Mats.toon(Color.WHITE, {"outline": 0.0, "rim": 0.55, "rim_color": Color(0.95, 0.95, 1.0), "shade_soft": 0.35})
	_heap = pivot(body, Vector3.ZERO)
	part(_heap, shape("lull_heap", func() -> Array: return heap_bits(1.0, 11), 0.22, 2.2), skin, Vector3.ZERO, Vector3.ONE * big)
	_face = pivot(_heap, Vector3(0, 0.66, 0.60) * big)
	_face.scale = Vector3.ONE * big
	build_face(_face, _lids, skin)
	for sx: float in [-1.0, 1.0]:
		var m: Node3D = pivot(_heap, Vector3(sx * 0.62, 0.40, 0.42) * big)
		part(m, shape("lull_mitt_%d" % int(sx), func() -> Array:
			var c := Color(0.52, 0.51, 0.55)
			return [stick(Vector3.ZERO, Vector3(sx * 0.22, -0.16, 0.34), 0.16, 0.13, c, Vector3(sx * 0.10, 0.08, 0), 9, c.lightened(0.2)), lump(Vector3(sx * 0.24, -0.19, 0.40), Vector3(0.19, 0.13, 0.22), c.lightened(0.15), c.lightened(0.3), 0.05, 8), lump(Vector3(sx * 0.10, -0.15, 0.42), Vector3(0.08, 0.07, 0.11), c.lightened(0.1), c.lightened(0.3), 0.05, 9)], 0.2), skin, Vector3.ZERO, Vector3.ONE * big)
		_mitts.append(m)
	_shade = shade_under(0.75)
	add_child(_shade)
	collider(capsule_shape(0.58 * big, 1.25 * big), Vector3(0, 0.62 * big, 0))


## The body of one: lumps on lumps of lint, wider at the foot, with threads, quills and buttons caught in it.
static func heap_bits(k: float, seed_: int) -> Array:
	var g := RandomNumberGenerator.new()
	g.seed = seed_
	var dark_ := Color(0.40, 0.39, 0.43)
	var pale := Color(0.72, 0.71, 0.75)
	var b: Array = [lump(Vector3(0, 0.42, 0) * k, Vector3(0.68, 0.52, 0.64) * k, dark_, pale, 0.07, 5), lump(Vector3(0, 0.80, 0.06) * k, Vector3(0.50, 0.42, 0.50) * k, dark_.lightened(0.1), pale, 0.07, 6)]
	for i in 26:
		var y: float = 0.10 + 1.0 * pow(i / 25.0, 1.15)
		var a: float = i * 2.4
		var r: float = 0.70 * sqrt(maxf(0.06, 1.0 - pow(y / 1.24, 2.0)))
		if cos(a) > 0.55 and y > 0.45 and y < 0.95:
			continue                              # (leave room for a face)
		var s: float = g.randf_range(0.17, 0.29) * (1.1 - 0.35 * y)
		b.append(lump(Vector3(sin(a) * r, maxf(y, s * 0.55), cos(a) * r) * k, Vector3(s * 1.15, s * 0.85, s * 1.1) * k, dark_.lerp(pale, g.randf_range(0.0, 0.4)), pale, 0.075, 20 + i % 9, Vector3(0, a, 0)))
		if i % 2 == 0 and cos(a) < 0.35:        # and wisps of it stand up at the back
			var o2 := Vector3(sin(a), 0.5, cos(a)).normalized()
			var at: Vector3 = Vector3(sin(a) * r, maxf(y, s * 0.55), cos(a) * r) + o2 * s * 0.5
			b.append(stick(at * k, (at + o2 * 0.24 + Vector3(0.06 * sin(i), 0.03, 0)) * k, 0.028 * k, 0.004 * k, pale.darkened(0.12), Vector3(0.06 * cos(i * 2.0), 0.05, 0.05 * sin(i * 2.0)) * k, 5, pale))
	for i in 9:                                # a skirt of it lying on the floor
		var a: float = TAU * i / 9.0 + 0.2
		b.append(lump(Vector3(sin(a) * 0.72, 0.07, cos(a) * 0.70) * k, Vector3(0.28, 0.09, 0.24) * k, pale.darkened(0.12), pale, 0.08, 30 + i, Vector3(0, a, 0)))
	for i in 6:
		var a: float = 1.1 + i * 0.83
		var y: float = g.randf_range(0.5, 1.05)
		var o := Vector3(sin(a), 0, cos(a)) * 0.52
		b.append(blade((o + Vector3(0, y, 0)) * k, (o * 1.65 + Vector3(0, y + 0.34, 0)) * k, 0.045 * k, Color(0.86, 0.84, 0.82), Color(0.62, 0.52, 0.48), Vector3(0, 0.08, 0) * k, Vector3(cos(a), 0, -sin(a))))
	for e: Array in [[0.9, 0.62, Color(0.74, 0.22, 0.16)], [-1.2, 0.84, Color(0.90, 0.70, 0.26)], [2.7, 0.55, Color(0.14, 0.44, 0.50)]]:
		var a: float = e[0]
		var o := Vector3(sin(a), 0, cos(a))
		b.append(bit(MeshKit.column([[-0.02, 0.07, 0.07], [0.02, 0.075, 0.075], [0.03, 0.05, 0.05]], 12), (o * 0.66 + Vector3(0, float(e[1]), 0)) * k, Vector3.ONE * k, Vector3(PI * 0.5, 0, 0) if absf(a) < 0.1 else Vector3(1.2, a, 0), e[2]))
	return b


## A face for one, about the middle of its brow: two heavy-lidded eyes, a soft nose, a mouth that has just yawned.
static func build_face(at: Node3D, lids: Array[Node3D], fur: Material) -> void:
	var white_ := Mats.toon(Color(0.88, 0.88, 0.80), {"outline": 0.0, "spec": 0.6, "emission": Color(0.12, 0.12, 0.10)})
	var dark_ := Mats.toon(Color(0.11, 0.10, 0.14), {"outline": 0.0, "spec": 0.8})
	var sad := Mats.toon(Color(0.30, 0.29, 0.34), {"outline": 0.0})
	for sx: float in [-1.0, 1.0]:
		var o := Vector3(sx * 0.185, 0.06, 0.02)
		part(at, WorldProps.ball(), white_, o, Vector3(0.115, 0.115, 0.075))
		part(at, WorldProps.ball(), dark_, o + Vector3(sx * -0.018, -0.030, 0.058), Vector3(0.050, 0.055, 0.026))
		var lid: Node3D = pivot(at, o + Vector3(0, 0.02, 0.0))
		part(lid, shape("lull_lid", func() -> Array: return [lump(Vector3(0, 0.062, 0.022), Vector3(0.140, 0.068, 0.095), Color(0.56, 0.55, 0.60), Color(0.66, 0.65, 0.70), 0.04, 2)], 0.1), fur)
		lids.append(lid)
		part(at, shape("lull_bag", func() -> Array: return [lump(Vector3.ZERO, Vector3(0.115, 0.030, 0.050), Color(0.44, 0.42, 0.50))], 0.1), fur, o + Vector3(0, -0.115, 0.035))
	part(at, shape("lull_nose", func() -> Array: return [lump(Vector3.ZERO, Vector3(0.085, 0.060, 0.065), Color(0.40, 0.36, 0.42), Color(0.52, 0.46, 0.52), 0.05, 4)], 0.1), fur, Vector3(0, -0.085, 0.095))
	part(at, MeshKit.tube(PackedVector3Array([Vector3(-0.13, -0.235, 0.065), Vector3(-0.05, -0.205, 0.100), Vector3(0.05, -0.205, 0.100), Vector3(0.13, -0.235, 0.065)]), [0.008, 0.017, 0.017, 0.008], 6), sad).name = "Smile"


## The shadow under something heavy: dark nearly to its edge, so that some of it shows past the thing it belongs to.
static func shade_under(strength: float) -> MeshInstance3D:
	var mi: MeshInstance3D = FoeKit.blot(Color(0.20, 0.10, 0.12, strength))
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1, 1, 1, 1))
	ramp.add_point(0.62, Color(1, 1, 1, 0.85))
	ramp.set_color(2, Color(1, 1, 1, 0))
	var tex := GradientTexture2D.new()
	tex.gradient = ramp
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	(mi.material_override as StandardMaterial3D).albedo_texture = tex
	(mi.material_override as StandardMaterial3D).disable_fog = true     # (the haze here is the colour of the floor)
	return mi


## 0 shut, 1 as wide open as they go (which is not very).
static func set_lids(lids: Array[Node3D], open_: float, k: float) -> void:
	for l in lids:
		l.scale.y = lerpf(l.scale.y, lerpf(2.0, 1.0, smoothstep(0.0, 0.6, open_)), k)
		l.position.y = lerpf(l.position.y, lerpf(-0.035, 0.105, open_), k)


func felt(_from: Node3D, _dmg: int) -> void:
	puff(global_position + Vector3(0, 0.7, 0) * big, Color(0.72, 0.71, 0.75), 16, 2.6, 0.30)
	if state == "idle":
		go("rear")


func think(delta: float, ember: EmberPlayer, to: Vector3, dist: float) -> void:
	match state:
		"idle":
			stand(delta)
			_snore += delta
			if wants(ember, dist):
				go("rear")
		"rear":
			stand(delta)
			turn(to, 4.0, delta)
			if st > 0.95:
				go("flop")
				_struck_her = false
				var far: float = minf(dist, 4.2)
				var flat: Vector3 = to.normalized() * (far / 0.62) if safe(global_position + to.normalized() * far) else Vector3.ZERO
				velocity = Vector3(flat.x, 6.4, flat.z)
				Sfx.play("swing", -8.0, 0.5)
		"flop":
			if st > 0.15 and is_on_floor():
				go("flat")
				velocity = Vector3.ZERO
				Sfx.play("stone", -7.0, 0.6)
				puff(global_position + Vector3(0, 0.2, 0), Color(0.74, 0.73, 0.77), 34, 5.0, 0.34)
				if dist < FLOP * big and absf(ember.global_position.y - global_position.y) < 0.8:
					strike(ember, global_position)
		"flat":
			stand(delta)
			if st > 1.9:
				go("rear" if wants(ember, dist, true) else "back")
		"back":
			if walk_home(1.4, delta):
				go("idle")
			elif wants(ember, dist):
				go("rear")
	fall(delta)


func pose(delta: float) -> void:
	_shade.global_position = Vector3(global_position.x, minf(global_position.y, _footing.y) + 0.04, global_position.z)
	_shade.scale = Vector3.ONE * 1.45 * big * _heap.scale.x
	var want := Vector3.ONE
	var open_ := 0.0
	var wave := 0.0
	match state:
		"idle":
			var br: float = sin(t * 1.5)
			want = Vector3(1.0 + 0.03 * br, 1.0 - 0.05 * br, 1.0 + 0.03 * br)
			open_ = 0.0
		"rear":
			want = Vector3(0.80, 1.36, 0.80)
			open_ = 1.0
			wave = 1.0
		"flop":
			want = Vector3(0.92, 1.14, 1.08)
			open_ = 1.0
			wave = 1.3
		"flat":
			want = Vector3(1.32, 0.56, 1.32)
			open_ = 0.35
		"back":
			want = Vector3(1.0 + 0.05 * sin(t * 6.0), 1.0 - 0.07 * sin(t * 6.0), 1.0)
			open_ = 0.5
	if _hurt > 0.0:
		want *= Vector3(1.12, 0.88, 1.12)
	var k: float = 1.0 - exp(-(16.0 if state == "flat" else 7.0) * delta)
	_heap.scale = _heap.scale.lerp(want, k)
	set_lids(_lids, open_, k)
	for i in 2:
		var sx: float = -1.0 if i == 0 else 1.0
		_mitts[i].rotation = _mitts[i].rotation.lerp(Vector3(-1.5 * wave, 0, sx * 0.4 * wave), k)


func die_pose(k: float) -> void:
	_heap.scale = Vector3(1.0 + k * 0.7, maxf(0.04, 1.0 - k), 1.0 + k * 0.7)


func die() -> void:
	puff(global_position + Vector3(0, 0.6, 0), Color(0.78, 0.77, 0.80), 50, 6.0, 0.36)
	super()
