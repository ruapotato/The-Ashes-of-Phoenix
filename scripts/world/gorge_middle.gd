class_name GorgeMiddle
extends AnimatableBody3D
## The middle of the bridge. It came down sixty years ago on something very old and very slow that happened to be passing
## underneath, and was nailed to it by its own iron, and has been carried round and round Harriet's drowned hall ever since.
##
## It is not an enemy: it hurts. Three iron dogs hold the deck to its shell. She has to get above the water on one of the
## stacks, let it come under, drop onto the planks, and knock a dog out before it goes down to try and rub them off. Each
## one gone, it turns about, and is quicker. In the water in front of it is a poor place to be. With the last one out it is
## a different animal: it will lift her to Harriet's door, and afterwards it comes to a bell, and takes her up the river.
##
## +z is its head; its origin is on the water. Flags: gg_dog0..2, gg_middle.

const L := preload("res://scripts/world/gorge_land.gd")
const K := preload("res://scripts/world/gorge_kit.gd")
const C := preload("res://scripts/world/canyon_kit.gd")

const TOP := 1.06                        # the planks, over the water
const ROUND := 11.2                      # how far from the middle of the hall it swims
const PACE: Array[float] = [2.7, 3.5, 4.3, 2.0]
const STAY := 7.5                        # how long it will put up with somebody on its back
const LIFT := 3.05
const DOGS: Array = [Vector3(0.95, TOP, 1.7), Vector3(-0.95, TOP, 0.0), Vector3(0.75, TOP, -1.8)]
## [name, channel, station, how far across, what is offered there, where that goes]
const STOPS: Array = [["last", "last", 139.0, 6.0, "Ride up to the bridge pool", 1], ["pool", "pool", 49.0, 5.0, "Ride up to the Head", 2], ["head", "head", -128.0, 6.0, "Ride down to the last pool", 0]]
const WAY: Array = [["last", 139.0, 121.0], ["light", 118.0, 73.0], ["pool", 70.0, 27.0], ["by", 21.0, -30.0], ["squeeze", -34.0, -57.0], ["quiet", -61.0, -105.0], ["head", -109.0, -128.0]]


## An iron staple as long as her arm, and the sore place round it.
class Dog extends StaticBody3D:
	signal struck

	func take_hit(_from: Node3D, _dmg: int) -> void:
		struck.emit()


var g: Gorge
var cave: GorgeCave
var state := "cruise"                    # cruise, warn, dive, under, rise - rest, lift - away, moored, ferry
var st := 0.0
var at := 0.6                            # its bearing in the hall
var turnabout := 1.0
var low := 0.0                           # how far down it is
var dogs: Array = []                     # [Dog, blows left] or null
var aboard := 0.0
var stop := -1                           # where it is moored
var _to := -1
var _path := PackedVector3Array()
var _run := 0.0
var _neck: Node3D
var _head: Node3D
var _lids: Array[Node3D] = []
var _fins: Array[Node3D] = []
var _deck: Node3D
var _bubbles: CPUParticles3D
var _snap := -1.0
var _snap_cd := 0.0
var _t := 0.0
var _bells: Array[Interactable] = []
var _jetties: Array[Vector3] = []
var _tilt := 0.0


func _init(gorge: Gorge, p_cave: GorgeCave) -> void:
	g = gorge
	cave = p_cave
	name = "GorgeMiddle"
	sync_to_physics = false
	set_meta("nobake", true)
	_model()
	_build_dogs()
	_stops()
	if GameState.flag("gg_middle"):
		state = "rest"
		at = PI
	_place()


func calm() -> bool:
	return GameState.flag("gg_middle")


func left() -> int:
	var n := 0
	for d: Variant in dogs:
		n += 1 if d != null else 0
	return n


# ---------------------------------------------------------------- what it looks like

func _model() -> void:
	var skin := Mats.toon(Color.WHITE, {"outline": 0.02, "rim": 0.45, "rim_color": Color(0.7, 1.0, 0.85), "shade_soft": 0.10, "spec": 0.15})
	var hide := Color(0.44, 0.47, 0.33)
	var pale := Color(0.80, 0.75, 0.52)
	var horn := Color(0.36, 0.28, 0.19)
	var moss := Color(0.24, 0.38, 0.14)
	var lump := FoeKit.lump
	var shell := FoeKit.part(self, FoeKit.shape("gg_mid_shell", func() -> Array:
		var b: Array = [lump.call(Vector3(0, 0.02, 0), Vector3(2.55, 0.86, 3.45), horn, horn.darkened(0.3), 0.05, 5)]
		# plates, lapped like slates, and a rim of smaller ones
		for r in 5:
			var z: float = 2.5 - r * 1.25
			for s: float in [-1.0, 1.0]:
				var w: float = 1.0 - 0.28 * absf(r - 2.0) * 0.6
				b.append(lump.call(Vector3(s * 1.55 * w, 0.46 - 0.07 * absf(r - 2.0), z), Vector3(0.86 * w, 0.34, 0.80), horn.lerp(pale, 0.22 + 0.12 * (r % 2)), horn.darkened(0.25), 0.05, 20 + r, Vector3(0.10, 0, -s * 0.36)))
		for k in 26:
			var a: float = TAU * k / 26.0
			b.append(lump.call(Vector3(sin(a) * 2.50, -0.04 + 0.05 * sin(k * 2.0), cos(a) * 3.40), Vector3(0.36, 0.17, 0.42), horn.lerp(pale, 0.35), horn.darkened(0.2), 0.06, 40 + k % 5, Vector3(0, a, 0)))
		# sixty years of whatever settles
		for k2 in 22:
			var a2: float = k2 * 2.4
			var rr: float = 0.70 + 0.22 * absf(sin(k2 * 1.7))
			b.append(lump.call(Vector3(sin(a2) * 2.35 * rr, 0.62 - 0.42 * rr * rr + 0.12, cos(a2) * 3.2 * rr), Vector3(0.34, 0.14, 0.30) * (0.7 + 0.6 * absf(sin(k2 * 3.1))), moss, moss.lightened(0.18), 0.22, 60 + k2 % 6))
		return b), skin)
	shell.set_meta("nobake", true)
	_neck = FoeKit.pivot(self, Vector3(0, 0.05, 2.9))
	FoeKit.part(_neck, FoeKit.shape("gg_mid_neck", func() -> Array:
		var b: Array = []
		for i in 7:
			var f: float = i / 6.0
			b.append(lump.call(Vector3(0, 0.05 + 0.62 * f * f, 0.15 + 1.65 * f), Vector3(0.62 - 0.20 * f, 0.52 - 0.14 * f, 0.42), hide.lerp(pale, 0.10 + 0.10 * (i % 2)), hide.darkened(0.25), 0.07, 80 + i))
		return b), skin)
	_head = FoeKit.pivot(_neck, Vector3(0, 0.74, 1.95))
	FoeKit.part(_head, FoeKit.shape("gg_mid_head", func() -> Array:
		var b: Array = [lump.call(Vector3(0, 0.05, 0.10), Vector3(0.52, 0.44, 0.66), hide, hide.darkened(0.2), 0.05, 3),
			lump.call(Vector3(0, 0.08, 0.66), Vector3(0.33, 0.27, 0.42), hide.lerp(pale, 0.25), hide, 0.04, 4),
			lump.call(Vector3(0, -0.12, 0.46), Vector3(0.37, 0.17, 0.56), pale, pale.darkened(0.2), 0.04, 6),
			# a beak, hooked over at the end, and a wattle of loose skin under the chin
			lump.call(Vector3(0, 0.10, 0.98), Vector3(0.23, 0.15, 0.24), pale.lerp(horn, 0.25), horn, 0.03, 7),
			lump.call(Vector3(0, 0.0, 1.10), Vector3(0.17, 0.12, 0.10), pale.lerp(horn, 0.45), horn, 0.03, 9),
			lump.call(Vector3(0, -0.26, 0.10), Vector3(0.24, 0.20, 0.46), pale, hide, 0.10, 12)]
		for s: float in [-1.0, 1.0]:
			b.append(lump.call(Vector3(s * 0.33, 0.29, 0.42), Vector3(0.23, 0.21, 0.25), hide.lerp(pale, 0.5), hide, 0.04, 8))      # the socket
			b.append(lump.call(Vector3(s * 0.31, 0.53, 0.32), Vector3(0.25, 0.08, 0.28), moss, moss.lightened(0.15), 0.18, 9, Vector3(-0.1, 0, s * -0.25)))      # brows
			b.append(lump.call(Vector3(s * 0.10, 0.215, 1.10), Vector3(0.022, 0.020, 0.030), Color(0.06, 0.06, 0.05)))
			b.append(FoeKit.stick(Vector3(s * 0.12, -0.08, 0.90), Vector3(s * 0.42, -0.04, 0.42), 0.022, 0.012, Color(0.14, 0.13, 0.10), Vector3(0, 0.05, 0), 5))
		for k in 13:      # a beard, of weed
			b.append(FoeKit.blade(Vector3(-0.30 + k * 0.05, -0.20, 0.35 + 0.35 * sin(k * PI / 12.0)), Vector3(-0.34 + k * 0.057, -0.62 - 0.16 * absf(sin(k * 2.1)), 0.28 + 0.35 * sin(k * PI / 12.0)), 0.045, moss, moss.lightened(0.25), Vector3(0, 0, 0.06)))
		return b), skin)
	var eye := Mats.toon(Color(0.95, 0.66, 0.20), {"emission": Color(0.35, 0.20, 0.04), "outline": 0.0, "spec": 1.0})
	for s2: float in [-1.0, 1.0]:
		FoeKit.part(_head, WorldProps.ball(), eye, Vector3(s2 * 0.38, 0.31, 0.52), Vector3(0.150, 0.155, 0.150))
		FoeKit.part(_head, WorldProps.ball(), Mats.toon(Color(0.05, 0.04, 0.03), {"outline": 0.0, "spec": 1.0}), Vector3(s2 * 0.445, 0.31, 0.625), Vector3(0.055, 0.090, 0.055))
		var lid: Node3D = FoeKit.pivot(_head, Vector3(s2 * 0.38, 0.31, 0.52))
		FoeKit.part(lid, FoeKit.shape("gg_mid_lid", func() -> Array: return [lump.call(Vector3(0, 0.085, 0.01), Vector3(0.185, 0.115, 0.185), Color(0.52, 0.53, 0.38), hide, 0.03, 11)]), skin)
		lid.rotation.z = -s2 * 0.38           # (it is not cross, it is miserable)
		_lids.append(lid)
	for e: Array in [[1.0, 1.9, 1.0], [-1.0, 1.9, 1.0], [1.0, -2.1, 0.72], [-1.0, -2.1, 0.72]]:
		var fin: Node3D = FoeKit.pivot(self, Vector3(float(e[0]) * 2.0, -0.28, e[1]))
		var sx: float = e[0]
		var big: float = e[2]
		FoeKit.part(fin, FoeKit.shape("gg_mid_fin_%d_%d" % [int(sx), int(big * 10.0)], func() -> Array:
			var b: Array = []
			for i in 6:
				var f: float = i / 5.0
				b.append(lump.call(Vector3(sx * 2.1 * f, -0.12 * f, -0.75 * f * f) * big, Vector3(0.36, 0.15 - 0.06 * f, 0.50 - 0.22 * f) * big, hide.lerp(pale, 0.10 + 0.14 * (i % 2)), hide.darkened(0.2), 0.05, 90 + i))
			return b), skin)
		_fins.append(fin)
	# and the bridge
	_deck = Node3D.new()
	_deck.set_meta("nobake", true)
	add_child(_deck)
	for x: float in [-1.15, 1.15]:
		K.pole(_deck, Vector3(x, TOP - 0.24, -3.0), Vector3(x, TOP - 0.24, 3.0 - 0.3 * x), 0.15, "prop")
	for k in 15:
		var z2: float = -2.85 + k * 0.41
		if k == 4:
			continue
		K.plank(_deck, Vector3(-1.62 + 0.08 * sin(k * 2.0), TOP - 0.045, z2), Vector3(1.62 + 0.08 * sin(k * 3.0), TOP - 0.045 + 0.02 * sin(k * 5.0), z2 + 0.03 * sin(k * 2.7)), 0.37, 0.09, "grey_plank" if k % 3 else "plank")
	for e2: Array in [[-1.5, -2.7, 0.85], [-1.55, 0.3, 1.0], [1.5, 2.3, 0.95], [1.55, -0.6, 0.55]]:
		K.pole(_deck, Vector3(e2[0], TOP - 0.2, e2[1]), Vector3(float(e2[0]) * 1.06, TOP + float(e2[2]), float(e2[1]) + 0.06), 0.065)
	C.rope(_deck, Vector3(-1.59, TOP + 0.8, -2.65), Vector3(-1.63, TOP + 0.92, 0.35), 0.45, 0.026)
	var tail := FoeKit.part(self, FoeKit.shape("gg_mid_tail", func() -> Array: return [FoeKit.stick(Vector3(0, -0.05, -3.2), Vector3(0, -0.30, -4.6), 0.26, 0.05, hide, Vector3(0, 0.15, 0), 8)]), skin)
	tail.set_meta("nobake", true)
	WorldProps.bake(_deck)
	# to stand on: the planks. To bump into: a lower, wider body
	WorldProps.collider(self, Vector3(3.3, 0.30, 6.1), Vector3(0, TOP - 0.15, 0))
	WorldProps.collider(self, Vector3(4.6, 0.95, 5.4), Vector3(0, 0.05, 0))
	WorldProps.collider(self, Vector3(3.2, 0.8, 6.8), Vector3(0, 0.0, 0))
	_bubbles = FoeKit.motes(Color(0.80, 0.97, 0.95, 0.7), 60, 1.6, 0.22, 0.9)
	_bubbles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_bubbles.emission_box_extents = Vector3(2.6, 0.05, 3.4)
	_bubbles.direction = Vector3.UP
	_bubbles.emitting = false
	add_child(_bubbles)


func _build_dogs() -> void:
	for i in 3:
		if GameState.flag("gg_dog%d" % i) or calm():
			dogs.append(null)
			continue
		var d := Dog.new()
		d.position = DOGS[i]
		d.rotation.y = 0.35 * (i - 1)
		add_child(d)
		var pts := PackedVector3Array([Vector3(-0.34, -0.45, 0), Vector3(-0.34, 0.26, 0), Vector3(-0.27, 0.36, 0), Vector3(0.27, 0.36, 0), Vector3(0.34, 0.26, 0), Vector3(0.34, -0.45, 0)])
		WorldProps.part(d, MeshKit.tube(pts, [0.05, 0.062, 0.066, 0.066, 0.062, 0.05], 8, Vector3.BACK), K.mat("rust"))
		for sx: float in [-0.34, 0.34]:
			WorldProps.part(d, MeshKit.column([[-0.01, 0.20, 0.17], [0.03, 0.15, 0.13], [0.04, 0.07, 0.07]], 12), Mats.toon(Color(0.60, 0.20, 0.14), {"emission": Color(0.35, 0.05, 0.02), "outline": 0.0}), Vector3(sx, 0.0, 0))
		var cs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(0.75, 0.42, 0.18)
		cs.shape = box
		cs.position.y = 0.20
		d.add_child(cs)
		var id: int = i
		d.struck.connect(func() -> void: _hit(id))
		dogs.append([d, 3])


# ---------------------------------------------------------------- the iron

func _hit(i: int) -> void:
	if dogs[i] == null or state == "under":
		return
	var d: Array = dogs[i]
	d[1] = int(d[1]) - 1
	var n: Dog = d[0]
	Sfx.play("block", -3.0, 0.8 + 0.15 * (3 - int(d[1])))
	n.position.y += 0.10
	n.rotation.z += 0.12
	FoeKit.puff_in(self, DOGS[i] + Vector3(0, 0.3, 0), Color(1.0, 0.70, 0.35), 10, 2.4, 0.10)
	if int(d[1]) > 0:
		return
	dogs[i] = null
	GameState.flags["gg_dog%d" % i] = true
	n.collision_layer = 0
	var tw := create_tween()
	tw.tween_property(n, "position", n.position + Vector3(1.4, 2.6, 0.5), 0.45).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(n, "rotation", Vector3(4.0, 2.0, 6.0), 0.9)
	tw.tween_property(n, "position", n.position + Vector3(3.6, -4.0, 1.0), 0.5).set_ease(Tween.EASE_IN)
	tw.tween_callback(n.queue_free)
	Sfx.play("wisp", -2.0, 0.35)
	if left() == 0:
		_freed()
		return
	GameState.toast("One dog out - %d to go" % left())
	_go("warn")
	st = 1.2                       # (it goes under almost at once)


func _freed() -> void:
	GameState.flags["gg_middle"] = true
	_go("rest")
	_snap = -1.0
	g.say("The last of the iron goes spinning away into the dark, and for a moment nothing happens at all.\n\nThen it lets out a breath that must have been in there for sixty years. It smells of ponds. The whole hall hums with it.\n---\nIt turns its head right round, the way very old things do, a piece at a time, and looks at the girl on its back. It does not seem at all surprised to see her.\n---\nFlick: \"It's a - it was only - it had NAILS in it! It wasn't being horrible! It was being NAILED!\"\n---\nFlick: \"...It's still wearing the bridge. I don't think it minds the bridge. I think it LIKES the bridge.\"")
	GameState.save_game()


func _go(next: String) -> void:
	state = next
	st = 0.0


# ---------------------------------------------------------------- where it stops on the river

func moor(i: int) -> Vector3:
	var s: Array = STOPS[i]
	var z: float = s[2]
	return Vector3(L.midstream(s[1], z).x + float(s[3]), L.midstream(s[1], z).y, z)


func _stops() -> void:
	for i in STOPS.size():
		var m: Vector3 = moor(i)
		# a little stage out from the towpath, and a bell on a post
		var b := WorldProps.body(g, Vector3.ZERO)
		var x0: float = m.x + 2.75
		var x1: float = x0
		while L.shore(x1, m.z) < 1.4 and x1 < x0 + 9.0:
			x1 += 0.4
		var y0: float = m.y + 0.62
		var y1: float = L.height(x1, m.z) - 0.05
		var n: int = int((x1 - x0) / 0.42)
		for k in n + 1:
			var f: float = float(k) / n
			var p := Vector3(lerpf(x0, x1, f), lerpf(y0, y1, smoothstep(0.55, 1.0, f)), m.z)
			K.plank(b, p + Vector3(0.18, -0.04, -0.95), p + Vector3(0.18, -0.04, 0.95), 0.38, 0.08, "plank" if k % 3 else "grey_plank")
			if k % 3 == 0 and f < 0.9:
				for dz: float in [-0.8, 0.8]:
					K.pole(b, Vector3(p.x + 0.2, L.height(p.x, m.z + dz) - 0.4, m.z + dz), p + Vector3(0.2, -0.10, dz), 0.085)
		var va := PackedVector3Array()
		var vs := PackedVector3Array()
		for k2 in 13:
			var f2: float = k2 / 12.0
			va.append(Vector3(lerpf(x0, x1 + 0.6, f2), lerpf(y0, y1 - 0.12, smoothstep(0.55, 1.0, f2)), m.z))
			vs.append(Vector3(0, 0, 1))
		b.add_child(NestwoodVillage.strip_shape(va, vs, 0.98))
		var post := Vector3(x0 + 0.9, y0, m.z - 1.05)
		K.pole(b, Vector3(post.x, L.height(post.x, post.z) - 0.4, post.z), post + Vector3(0, 1.75, 0), 0.09, "prop", true)
		K.pole(b, post + Vector3(0, 1.62, 0), post + Vector3(-0.42, 1.66, 0.05), 0.045)
		WorldProps.part(b, WorldProps.mesh("gg_bell", func() -> Mesh: return C.lathe([[0.02, 0.03], [0.0, 0.09], [-0.05, 0.13], [-0.20, 0.155], [-0.29, 0.20], [-0.33, 0.235], [-0.33, 0.205], [-0.20, 0.13], [-0.06, 0.09]], 16)), K.mat("bronze"), post + Vector3(-0.38, 1.60, 0.05))
		g.works.append([Vector3(x1 - 0.5, y1, m.z), 1.8])
		g.surface_zones.append([Vector2((x0 + x1) * 0.5, m.z), (x1 - x0) * 0.5 + 0.4, "wood", y0])
		_jetties.append(Vector3(x0 + 1.0, y0 + 0.05, m.z))
		var id: int = i
		var it := Interactable.new("Ring the bell", 2.0, func() -> void: _called(id))
		it.position = post + Vector3(0.1, 1.0, 0.7)
		g.add_child(it)
		_bells.append(it)


func _called(i: int) -> void:
	if not calm():
		Sfx.play("ring", -6.0, 0.7)
		g.say("It is a good bell, with nobody at the other end of it. The mooring rings on the stage are far too big for any boat.\n---\nFlick: \"What ties up HERE?\"")
		return
	if state == "moored" and stop == i:
		_ride(i)
		return
	if state == "ferry":
		return
	Sfx.play("ring", -4.0, 0.7)
	stop = i
	_go("moored")
	low = -5.0
	at = 0.0


func _ride(i: int) -> void:
	_to = int(STOPS[i][5])
	_path = _route(i, _to)
	_run = 0.0
	_go("ferry")
	var ember := get_tree().get_first_node_in_group("player") as EmberPlayer
	ember.frozen = true
	GameState.set_prompt("")
	for b in _bells:
		b.enabled = false
	Sfx.play("wisp", -8.0, 0.4)


func _route(from: int, to: int) -> PackedVector3Array:
	var pts := PackedVector3Array()
	for w: Array in WAY:
		var z: float = w[1]
		while z >= float(w[2]):
			var p: Vector3 = L.midstream(w[0], z)
			if w[0] == "quiet" and absf(z + 80.0) < 9.0:
				p.x -= 1.2 * (1.0 - absf(z + 80.0) / 9.0)        # (round the stone the Unsinkable is on)
			pts.append(p)
			z -= 3.0
	var zs: Array = [139.0, 49.0, -128.0]
	var out := PackedVector3Array([moor(from)])
	var up: bool = float(zs[to]) < float(zs[from])
	if not up:
		pts.reverse()
	for p2: Vector3 in pts:
		if absf(p2.z - float(zs[from])) < 7.0 or absf(p2.z - float(zs[to])) < 7.0:
			continue
		if p2.z < maxf(zs[from], zs[to]) and p2.z > minf(zs[from], zs[to]):
			out.append(p2)
	out.append(moor(to))
	return out


# ---------------------------------------------------------------- what it does

func _on_back(ember: EmberPlayer) -> bool:
	var l: Vector3 = to_local(ember.global_position)
	return absf(l.x) < 1.9 and absf(l.z) < 3.3 and l.y > TOP - 0.35 and l.y < TOP + 0.6


func _physics_process(delta: float) -> void:
	var ember := get_tree().get_first_node_in_group("player") as EmberPlayer
	if ember == null:
		return
	var inside: bool = cave.holds(ember.global_position)
	if state in ["moored", "ferry", "away"]:
		if inside and state != "ferry":
			_go("rest")
			at = PI
			low = 0.0
	elif not inside:
		if calm():
			_go("away")
			_place()
		return
	if state == "away" or (GameState.message_text != "" and state != "ferry"):
		return
	st += delta
	_t += delta
	_snap_cd = maxf(0.0, _snap_cd - delta)
	match state:
		"moored":
			low = move_toward(low, 0.0, delta * 2.4)
			_bubbles.emitting = low < -0.3
			_bells[stop].prompt = STOPS[stop][4]
			for i in _bells.size():
				_bells[i].enabled = true
				if i != stop:
					_bells[i].prompt = "Ring the bell"
		"ferry":
			_ferry(delta, ember)
		"rest":
			_rest(delta, ember)
		_:
			_swim(delta, ember)
	_place()
	if state == "ferry":
		ember.global_position = to_global(Vector3(0, TOP + 0.02, 0.6))
		ember.velocity = Vector3.ZERO
		ember.rotation.y = rotation.y
	_pose(delta, ember)


func _swim(delta: float, ember: EmberPlayer) -> void:
	var gone: int = 3 - left()
	if not GameState.flag("gg_said_hall") and ember.global_position.x < GorgeCave.HALL.x + 18.5 and ember.global_position.y > 0.1:
		GameState.flags["gg_said_hall"] = true
		g.say("The pool in here is moving. No: something in the pool is moving, and the pool is going along with it.\n\nIt has a shell like an upturned boat, and it is wearing a BRIDGE. Planks, rail, posts and all, held on with three iron staples as long as an arm. The places where they go in are red.\n---\nFlick: \"That's the middle. Ember. That's the MIDDLE. They've been looking for that for sixty YEARS and it's been going round in HERE.\"")
		return
	at += turnabout * PACE[gone] / ROUND * delta * (0.6 if state == "warn" else 1.0)
	var on: bool = _on_back(ember) and ember.is_on_floor()
	match state:
		"cruise":
			if on:
				aboard += delta
				if aboard > STAY - 2.0:
					_go("warn")
					Sfx.play("wisp", -4.0, 0.42)
			else:
				aboard = maxf(0.0, aboard - delta * 0.5)
			_bubbles.emitting = false
			_think_snap(delta, ember)
		"warn":
			_bubbles.emitting = true
			_tilt = 0.09 * sin(st * 9.0)
			if st > 2.0:
				_go("dive")
				Sfx.play("splash", -3.0, 0.6)
		"dive":
			_tilt = lerpf(_tilt, 0.0, 0.1)
			low = move_toward(low, -4.4, delta * 3.2)
			if low <= -4.39:
				_go("under")
				aboard = 0.0
				if 3 - left() == 1 or 3 - left() == 2:
					turnabout = -1.0 if 3 - left() == 1 else 1.0
		"under":
			_bubbles.emitting = false
			if st > 3.2:
				_go("rise")
		"rise":
			_bubbles.emitting = true
			low = move_toward(low, 0.0, delta * 2.6)
			if low >= -0.01:
				_go("cruise")
				Sfx.play("splash", -6.0, 0.7)


## In the water right in front of it she is one more thing that is going to hurt.
func _think_snap(delta: float, ember: EmberPlayer) -> void:
	var mouth: Vector3 = _head.global_position + global_basis.z * 0.8
	var off: Vector3 = ember.global_position + Vector3(0, 1.0, 0) - mouth
	if _snap >= 0.0:
		_snap += delta
		if _snap > 0.62 and _snap - delta <= 0.62:
			Sfx.play("bite", -4.0, 0.7)
			if off.length() < 2.3 and ember.swimming:
				FoeKit.land_blow(ember, global_position, 1)
		if _snap > 1.2:
			_snap = -1.0
			_snap_cd = 2.6
		return
	if ember.swimming and _snap_cd <= 0.0 and off.length() < 3.3:
		_snap = 0.0


func _rest(delta: float, ember: EmberPlayer) -> void:
	_bubbles.emitting = false
	_tilt = lerpf(_tilt, 0.0, 0.05)
	var d: float = wrapf(PI - at, -PI, PI)
	if absf(d) > 0.02:
		at += signf(d) * minf(absf(d), 2.2 / ROUND * delta)
		low = move_toward(low, 0.0, delta * 2.0)
		return
	# somebody on its back: it knows what they want
	var on: bool = _on_back(ember)
	if on and st > 0.6:
		low = move_toward(low, LIFT, delta * 1.15)
	elif not on and ember.is_on_floor() or ember.swimming:
		low = move_toward(low, 0.0, delta * 1.3)
		st = 0.0


func _ferry(delta: float, ember: EmberPlayer) -> void:
	low = move_toward(low, 0.0, delta)
	var total := 0.0
	for i in _path.size() - 1:
		total += _path[i].distance_to(_path[i + 1])
	var pace: float = 7.5 * smoothstep(-1.0, 7.0, _run + 1.5) * clampf((total - _run) / 7.0, 0.22, 1.0)
	_run += pace * delta
	if _run >= total - 0.05:
		stop = _to
		_go("moored")
		ember.global_position = _jetties[stop]
		ember.velocity = Vector3.ZERO
		ember.frozen = false
		Sfx.play("splash", -12.0, 0.8)


## A place on the way, and the way it goes there.
func _along(d: float) -> Array:
	for i in _path.size() - 1:
		var s: float = _path[i].distance_to(_path[i + 1])
		if d <= s or i == _path.size() - 2:
			return [_path[i].lerp(_path[i + 1], clampf(d / maxf(s, 0.01), 0.0, 1.0)), (_path[i + 1] - _path[i]).normalized()]
		d -= s
	return [_path[0], Vector3.FORWARD]


func _place() -> void:
	visible = state != "away"
	collision_layer = 0 if state == "away" else 1
	match state:
		"away":
			position = Vector3(GorgeCave.HALL.x, -40.0, GorgeCave.HALL.y)
		"moored":
			var up: float = 0.0 if stop == 2 else PI
			rotation = Vector3(0, up, 0)
			position = moor(stop) + Vector3(0, low + 0.03 * sin(_t * 1.3), 0)
		"ferry":
			var e: Array = _along(_run)
			var a: Array = _along(_run + 4.0)
			var way: Vector3 = ((e[1] as Vector3) + (a[1] as Vector3) + ((a[0] as Vector3) - (e[0] as Vector3)) * 0.2)
			rotation = Vector3(0, lerp_angle(rotation.y, atan2(way.x, way.z), 0.05), 0)
			position = (e[0] as Vector3) + Vector3(0, low + 0.04 * sin(_t * 2.0), 0)
		_:
			# (at rest it lies alongside the quay)
			var r: float = ROUND
			if state == "rest":
				r = lerpf(ROUND, GorgeCave.HR - 2.2, 1.0 - smoothstep(0.0, 0.5, absf(wrapf(PI - at, -PI, PI))))
			var o := Vector3(cos(at), 0, sin(at))
			var fwd := Vector3(-o.z, 0, o.x) * turnabout
			basis = Basis(Vector3.UP, atan2(fwd.x, fwd.z)) * Basis(Vector3.BACK, _tilt)
			position = Vector3(GorgeCave.HALL.x, low + 0.05 * sin(_t * 1.1), GorgeCave.HALL.y) + o * r


func _pose(delta: float, ember: EmberPlayer) -> void:
	var pace: float = 1.0 if state in ["cruise", "warn", "dive", "ferry"] else 0.35
	for i in _fins.size():
		var s: float = 1.0 if i % 2 == 0 else -1.0
		_fins[i].rotation = Vector3(0.25 * sin(_t * 2.1 * pace + 1.2 + (i / 2) * 1.8), s * 0.30 * sin(_t * 2.1 * pace + (i / 2) * 1.8), -s * 0.22 * sin(_t * 2.1 * pace + (i / 2) * 1.8))
	var out := 0.0
	var low_: float = 0.0
	if _snap >= 0.0:
		out = lerpf(0.0, -0.75, smoothstep(0.0, 0.5, _snap)) if _snap < 0.55 else lerpf(1.1, 0.0, smoothstep(0.62, 1.2, _snap))
		low_ = 0.25
	_neck.position.z = lerpf(_neck.position.z, 2.9 + out, 1.0 - exp(-(24.0 if _snap > 0.5 else 8.0) * delta))
	_neck.rotation.x = lerpf(_neck.rotation.x, low_ + 0.05 * sin(_t * 0.9), 1.0 - exp(-6.0 * delta))
	var look := 0.12 * sin(_t * 0.5)
	if calm() and state in ["rest", "moored"]:
		var l: Vector3 = to_local(ember.global_position) - Vector3(0, 0.8, 4.8)
		look = clampf(atan2(l.x, l.z), -1.0, 1.0)
	_neck.rotation.y = lerpf(_neck.rotation.y, look * 0.6, 1.0 - exp(-2.0 * delta))
	_head.rotation.y = lerpf(_head.rotation.y, look * 0.5, 1.0 - exp(-2.0 * delta))
	# half shut when it is easy in itself, screwed up when it is not, and a slow blink
	var shut: float = 0.35 if calm() else 0.62
	if fposmod(_t, 5.3) < 0.28:
		shut = 1.0
	for lid in _lids:
		lid.rotation.x = lerpf(lid.rotation.x, lerpf(-0.9, 0.55, shut), 1.0 - exp(-14.0 * delta))
