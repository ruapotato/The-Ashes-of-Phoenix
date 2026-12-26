class_name EarwigRanch
extends Node3D
## Tansy's earwig ranch in Sunreach Field, and the short errand that earns Ember her mount:
##   0  cinderlings are pestering the last saddle-earwig in the paddock - drive them off
##   1  she is rattled: take a sunpetal, go close, then stand STILL and let her come to you
##   2  she will carry you: mount up
##   3  ride round the three beacon posts and back to Tansy before the hourglass runs out
##   4  she is yours (GameState.flags["earwig"]); from then on she turns up in every outdoor area
## Also here: practice pots, and a rock nook closed by ironbriar that only her pincers can open.
##
## Add it to an outdoor area with EarwigRanch.place(area). Everything is built in _ready from the
## area's own height_at(), so it sits on whatever the ground does there.

const PADDOCK_R := 10.0
const TRIAL_TIME := 75.0
const CENTRE := Vector2(-112.0, -34.0)

var area: Node3D
var centre := CENTRE
var stage := 0
var bug: Earwig
var tansy: Villager
var foes: Array[Node] = []
var beacons: Array[Node3D] = []
var beacon_at: Array[Vector3] = []
var next_beacon := 0
var time_left := 0.0
var has_petal := false
var trust := 0.0
var bramble: EarwigBramble
var pots: Array[Node] = []

var _basket: Interactable
var _old_goal := ""
var _spook := 0.0
var _wander := 0.0
var _hint := 0.0
var _said: Dictionary = {}
var _rng := RandomNumberGenerator.new()
var _rings: Array[MeshInstance3D] = []
var _ball: SphereMesh


## Builds the ranch in `p_area` (an Outdoor). Call from the area's _init or _ready.
static func place(p_area: Node3D, at: Vector2 = CENTRE) -> EarwigRanch:
	var r := EarwigRanch.new()
	r.area = p_area
	r.centre = at
	r.name = "EarwigRanch"
	p_area.add_child(r)
	return r


## A notice for somewhere else (Hearthvale), pointing riders at the ranch.
static func place_notice(p_area: Node3D, x: float, z: float, yaw: float, parent: Node3D = null) -> void:
	var wood := Mats.toon(Color(0.50, 0.32, 0.18), {"outline": 0.012, "grain": 0.35, "grain_scale": 6.0})
	var s := StaticBody3D.new()
	s.position = Vector3(x, p_area.call("height_at", x, z), z)
	s.rotation.y = yaw
	(parent if parent != null else p_area).add_child(s)
	for sx: float in [-0.5, 0.5]:
		_mesh(s, MeshKit.column([[0.0, 0.06, 0.06], [1.7, 0.05, 0.05]], 8), wood, Vector3(sx, 0, 0))
	_mesh(s, MeshKit.round_box(Vector3(1.25, 0.8, 0.07), 0.03), Mats.toon(Color(0.80, 0.66, 0.42), {"outline": 0.012, "grain": 0.3, "grain_scale": 8.0}), Vector3(0, 1.25, 0.03))
	# a little painted earwig, so it reads from a distance
	var ink := Mats.toon(Color(0.44, 0.16, 0.07), {"outline": 0.0})
	_mesh(s, MeshKit.tube(PackedVector3Array([Vector3(-0.30, 1.25, 0.075), Vector3(0.0, 1.29, 0.075), Vector3(0.22, 1.25, 0.075)]), [Vector2(0.05, 0.01), Vector2(0.09, 0.01), Vector2(0.04, 0.01)], 8, Vector3.UP), ink)
	for sy: float in [1.0, -1.0]:
		_mesh(s, MeshKit.tube(MeshKit.bezier(Vector3(0.22, 1.25 + sy * 0.02, 0.075), Vector3(0.32, 1.25 + sy * 0.11, 0.075), Vector3(0.44, 1.25 + sy * 0.10, 0.075), Vector3(0.47, 1.25 + sy * 0.01, 0.075), 6), [0.02, 0.018, 0.016, 0.013, 0.01, 0.006, 0.002], 5), ink)
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.3, 1.7, 0.2)
	cs.shape = box
	cs.position.y = 0.85
	s.add_child(cs)
	var it := Interactable.new("Read the notice", 2.4, func() -> void:
		GameState.show_message("TANSY'S EARWIG RANCH\nSunreach Field, first paddock past the gorge.\n\nSaddle-earwigs broken, shod and boarded. Steady, sure-footed, will not swim.\nBring your own nerve."))
	it.position = Vector3(0, 1.0, 0.3)
	s.add_child(it)


static func _mesh(parent: Node3D, mesh: Mesh, mat: Material, pos := Vector3.ZERO, rot := Vector3.ZERO, scl := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	mi.scale = scl
	parent.add_child(mi)
	return mi


func _h(x: float, z: float) -> float:
	return area.call("height_at", x, z)


func _g(dx: float, dz: float) -> Vector3:
	return Vector3(centre.x + dx, _h(centre.x + dx, centre.y + dz), centre.y + dz)


func _solid(at: Vector3) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.position = at
	add_child(b)
	return b


func _box(parent: Node3D, bsize: Vector3, pos: Vector3, rot := Vector3.ZERO) -> void:
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = bsize
	cs.shape = sh
	cs.position = pos
	cs.rotation = rot
	parent.add_child(cs)


func _ready() -> void:
	_rng.seed = 808
	_ball = SphereMesh.new()
	_ball.radius = 1.0
	_ball.height = 2.0
	_ball.radial_segments = 14
	_ball.rings = 7
	var owned: bool = GameState.flags.get("earwig", false)
	stage = 4 if owned else 0
	_clear_ground()
	_build_paddock()
	_build_yard()
	_build_beacons()
	_build_nook()
	if not owned:
		bug = Earwig.new()
		bug.tame = false
		bug.mountable = false
		bug.state = Earwig.State.WILD
		bug.position = _g(0, 0) + Vector3(0, 0.3, 0)
		bug.rotation.y = 2.4
		add_child(bug)
		bug.mounted.connect(_on_mounted)
		for k in 3:
			var a: float = TAU * k / 3.0 + 0.5
			var c := Cinderling.new()
			c.position = _g(sin(a) * 4.5, cos(a) * 4.5) + Vector3(0, 0.04, 0)
			add_child(c)
			foes.append(c)


## Trees, rocks and bushes the area scattered where the paddock and yard now stand are taken out.
func _clear_ground() -> void:
	var bushes: Variant = area.get("_bush_meshes")
	for n in area.get_children():
		if n == self or not (n is Node3D) or n.get_script() != null:
			continue
		var p: Vector3 = (n as Node3D).position
		var d: float = Vector2(p.x - centre.x, p.z - centre.y).length()
		var yard: float = Vector2(p.x - (centre.x + 5.0), p.z - (centre.y + 15.0)).length()
		if d > PADDOCK_R + 3.5 and yard > 9.0:
			continue
		if n is StaticBody3D:
			var plain := true
			for c in n.get_children():
				if c is Interactable or (c is CollisionShape3D and (c as CollisionShape3D).shape is ConcavePolygonShape3D):
					plain = false
			if plain:
				n.queue_free()
		elif n is MeshInstance3D and bushes is Array and (bushes as Array).has((n as MeshInstance3D).mesh):
			n.queue_free()


func _build_paddock() -> void:
	var wood := Mats.toon(Color(0.52, 0.36, 0.22), {"outline": 0.014, "grain": 0.35, "grain_scale": 6.0})
	var post_mesh: ArrayMesh = MeshKit.column([[-0.4, 0.10, 0.10], [0.95, 0.085, 0.085], [1.02, 0.05, 0.05]], 8)
	var n: int = 26
	var gate: float = 0.0            # the gap faces +Z, toward the road
	for k in n:
		var a0: float = TAU * (k - 0.5) / n
		var a1: float = TAU * (k + 0.5) / n
		var p0: Vector3 = _g(sin(a0) * PADDOCK_R, cos(a0) * PADDOCK_R)
		var p1: Vector3 = _g(sin(a1) * PADDOCK_R, cos(a1) * PADDOCK_R)
		var open: bool = absf(angle_difference(TAU * float(k) / n, gate)) < 0.2
		var post := _solid(p0)
		_mesh(post, post_mesh, wood)
		if open:
			# gate posts carry a lantern each
			if absf(angle_difference(a1, gate)) < absf(angle_difference(a0, gate)):
				_mesh(post, MeshKit.gem(6, 0.5, 0.9, 0.9, 0.2), Mats.toon(Color(1.0, 0.6, 0.15), {"emission": Color(2.2, 0.9, 0.15), "outline": 0.006}), Vector3(0, 1.22, 0), Vector3.ZERO, Vector3(0.2, 0.2, 0.2))
				var post2 := _solid(p1)
				_mesh(post2, post_mesh, wood)
				_mesh(post2, MeshKit.gem(6, 0.5, 0.9, 0.9, 0.2), Mats.toon(Color(1.0, 0.6, 0.15), {"emission": Color(2.2, 0.9, 0.15), "outline": 0.006}), Vector3(0, 1.22, 0), Vector3.ZERO, Vector3(0.2, 0.2, 0.2))
			continue
		# two rails, laid along the slope from post to post
		var mid: Vector3 = (p0 + p1) * 0.5
		var along: Vector3 = p1 - p0
		var span := _solid(mid)
		var z: Vector3 = along.normalized()
		var x: Vector3 = Vector3.UP.cross(z).normalized()
		span.basis = Basis(x, z.cross(x), z)
		for y: float in [0.42, 0.82]:
			_mesh(span, MeshKit.round_box(Vector3(0.07, 0.13, along.length() + 0.1), 0.03, 0.01, k), wood, Vector3(0, y, 0), Vector3(0, 0, _rng.randf_range(-0.08, 0.08)))
		_box(span, Vector3(0.18, 0.92, along.length()), Vector3(0, 0.46, 0))


func _build_yard() -> void:
	var wood := Mats.toon(Color(0.46, 0.30, 0.18), {"outline": 0.014, "grain": 0.35, "grain_scale": 6.0})
	var thatch := Mats.toon(Color(0.86, 0.70, 0.36), {"color2": Color(0.62, 0.46, 0.22), "gradient": 1.0, "outline": 0.02, "grain": 0.4, "grain_scale": 5.0})
	var hay := Mats.toon(Color(0.92, 0.78, 0.38), {"outline": 0.014, "grain": 0.4, "grain_scale": 7.0})
	# a lean-to stable beside the gate
	var shed := _solid(_g(-7.5, 15.0))
	shed.rotation.y = 0.5
	for sx: float in [-2.2, 2.2]:
		for sz: float in [-1.4, 1.4]:
			var hgt: float = 2.9 if sz > 0.0 else 2.1
			_mesh(shed, MeshKit.column([[-0.5, 0.11, 0.11], [hgt, 0.09, 0.09]], 8), wood, Vector3(sx, 0, sz))
			var cs := CollisionShape3D.new()
			var cyl := CylinderShape3D.new()
			cyl.radius = 0.14
			cyl.height = hgt
			cs.shape = cyl
			cs.position = Vector3(sx, hgt * 0.5, sz)
			shed.add_child(cs)
	_mesh(shed, MeshKit.round_box(Vector3(5.4, 0.22, 3.9), 0.09, 0.03, 5), thatch, Vector3(0, 2.62, 0), Vector3(0.28, 0, 0))
	_mesh(shed, MeshKit.round_box(Vector3(4.6, 1.5, 0.12), 0.04, 0.02, 3), wood, Vector3(0, 1.0, -1.45))
	_box(shed, Vector3(4.6, 2.0, 0.2), Vector3(0, 1.0, -1.45))
	for k in 3:
		_mesh(shed, MeshKit.round_box(Vector3(1.0, 0.62, 0.7), 0.12, 0.04, 20 + k), hay, Vector3(-1.4 + k * 1.05, 0.31 + (0.6 if k == 1 else 0.0), -0.8), Vector3(0, k * 0.4, 0))
	_box(shed, Vector3(3.2, 1.2, 0.9), Vector3(-0.3, 0.6, -0.8))
	# a spare saddle on a rail, and a trough
	_mesh(shed, MeshKit.tube(PackedVector3Array([Vector3(1.0, 0.95, 0.6), Vector3(2.1, 0.95, 0.6)]), [0.05, 0.05], 8), wood)
	_mesh(shed, _ball, Mats.toon(Color(0.72, 0.13, 0.11), {"spec": 0.35, "outline": 0.01}), Vector3(1.55, 1.04, 0.6), Vector3.ZERO, Vector3(0.24, 0.10, 0.30))
	var trough := _solid(_g(-2.6, 13.4))
	trough.rotation.y = -0.3
	_mesh(trough, MeshKit.round_box(Vector3(1.8, 0.5, 0.7), 0.08, 0.02, 9), wood, Vector3(0, 0.3, 0))
	_mesh(trough, MeshKit.round_box(Vector3(1.6, 0.08, 0.5), 0.03), Mats.toon(Color(0.30, 0.62, 0.78), {"outline": 0.0, "spec": 1.0}), Vector3(0, 0.52, 0))
	_box(trough, Vector3(1.8, 0.6, 0.7), Vector3(0, 0.3, 0))
	# Tansy, her basket of sunpetals and her sign
	tansy = Villager.new({"robe": Color(0.30, 0.52, 0.30), "hair": Color(0.92, 0.62, 0.20), "hat": "straw", "scale": 1.05}, [Callable(self, "_tansy_says")])
	tansy.position = _g(5.2, 13.6)
	tansy.rotation.y = PI
	add_child(tansy)
	var basket := _solid(_g(8.8, 12.4))
	_mesh(basket, MeshKit.column([[0.0, 0.26, 0.26], [0.34, 0.36, 0.36], [0.38, 0.33, 0.33]], 12), Mats.toon(Color(0.70, 0.52, 0.28), {"outline": 0.012, "grain": 0.4, "grain_scale": 12.0}))
	var petal := Mats.toon(Color(1.0, 0.78, 0.18), {"color2": Color(1.0, 0.45, 0.10), "gradient": 1.0, "emission": Color(0.35, 0.18, 0.0), "outline": 0.006, "double_sided": true})
	for k in 9:
		var a: float = k * 2.4
		_mesh(basket, _ball, petal, Vector3(sin(a) * 0.17, 0.38 + (k % 3) * 0.03, cos(a) * 0.17), Vector3(0.5, a, 0.3), Vector3(0.12, 0.018, 0.075))
	var bcs := CollisionShape3D.new()
	var bcyl := CylinderShape3D.new()
	bcyl.radius = 0.34
	bcyl.height = 0.4
	bcs.shape = bcyl
	bcs.position.y = 0.2
	basket.add_child(bcs)
	_basket = Interactable.new("Take a sunpetal", 2.0, _take_petal)
	_basket.position = Vector3(0, 0.6, 0)
	basket.add_child(_basket)
	place_notice(area, centre.x + 9.5, centre.y + 20.5, 0.35, self)
	# practice pots by the trough
	for k in 4:
		var pot := Pot.new()
		pot.position = _g(-0.4 + k * 0.85, 15.2 + (k % 2) * 0.5)
		add_child(pot)
		pots.append(pot)


func _build_beacons() -> void:
	var wood := Mats.toon(Color(0.46, 0.30, 0.18), {"outline": 0.014, "grain": 0.35, "grain_scale": 6.0})
	for off: Vector2 in [Vector2(30, 13), Vector2(52, -9), Vector2(20, -32)]:
		var at: Vector3 = _g(off.x, off.y)
		var b := Node3D.new()
		b.position = at
		add_child(b)
		for sx: float in [-3.2, 3.2]:
			_mesh(b, MeshKit.column([[-1.2, 0.13, 0.13], [3.3, 0.10, 0.10]], 8), wood, Vector3(sx, 0, 0))
		var ring := _mesh(b, MeshKit.ring(1.0, 1.0, Vector2(0.09, 0.09), 24, 8), Mats.toon(Color(1.0, 0.7, 0.2), {"emission": Color(2.0, 0.9, 0.15), "outline": 0.0}), Vector3(0, 3.6, 0), Vector3.ZERO, Vector3(0.9, 0.9, 0.9))
		_mesh(b, MeshKit.gem(6, 0.5, 0.9, 0.9, 0.12), Mats.toon(Color(1.0, 0.72, 0.15), {"emission": Color(2.4, 1.1, 0.15), "spec": 1.0, "outline": 0.01}), Vector3(0, 3.6, 0), Vector3.ZERO, Vector3(0.5, 0.5, 0.5))
		_mesh(b, MeshKit.tube(PackedVector3Array([Vector3(-3.2, 3.25, 0), Vector3(0, 2.9, 0), Vector3(3.2, 3.25, 0)]), [0.03, 0.03, 0.03], 6, Vector3.UP), wood)
		beacons.append(b)
		beacon_at.append(at)
		_rings.append(ring)
		b.visible = false


## A horseshoe of boulders with a hoard inside and ironbriar across the mouth.
func _build_nook() -> void:
	var c: Vector2 = Vector2(-10.0, -30.0)
	var rock := Mats.toon(Color(0.56, 0.52, 0.50), {"outline": 0.02, "rim": 0.2, "shade_soft": 0.06, "grain": 0.35, "grain_scale": 2.2, "moss_amount": 0.8})
	var mouth: float = PI / 2.0          # opens toward +X
	for k in 11:
		var a: float = mouth + 0.62 + (TAU - 1.24) * k / 10.0
		var p: Vector3 = _g(c.x + sin(a) * 5.0, c.y + cos(a) * 5.0)
		var s := _solid(p + Vector3(0, 0.6, 0))
		var sc: float = _rng.randf_range(2.3, 3.0)
		_mesh(s, MeshKit.blob(70 + k % 4, 0.22, 1.1, 0.5), rock, Vector3.ZERO, Vector3(0, _rng.randf() * TAU, 0), Vector3(sc * 0.8, sc * 1.25, sc * 0.8))
		var cs := CollisionShape3D.new()
		var cyl := CylinderShape3D.new()
		cyl.radius = sc * 0.72
		cyl.height = sc * 2.6
		cs.shape = cyl
		s.add_child(cs)
	bramble = EarwigBramble.new(5.2, "briar_ranch")
	bramble.position = _g(c.x + sin(mouth) * 4.6, c.y + cos(mouth) * 4.6)
	bramble.rotation.y = mouth + PI / 2.0
	add_child(bramble)
	if not GameState.flags.get("briar_ranch", false):
		for k in 6:
			var a: float = TAU * k / 6.0
			var st := Sunstone.new()
			st.value = 20 if k % 2 == 0 else 5
			st.position = _g(c.x + sin(a) * 1.6, c.y + cos(a) * 1.6)
			add_child(st)
	var sign_at: Vector3 = _g(c.x + 8.5, c.y + 2.5)
	var s2 := _solid(sign_at)
	s2.rotation.y = PI / 2.0
	var wood := Mats.toon(Color(0.50, 0.32, 0.18), {"outline": 0.012, "grain": 0.35, "grain_scale": 6.0})
	_mesh(s2, MeshKit.column([[0.0, 0.07, 0.07], [1.5, 0.055, 0.055]], 8), wood)
	_mesh(s2, MeshKit.round_box(Vector3(0.95, 0.42, 0.07), 0.03), Mats.toon(Color(0.72, 0.55, 0.32), {"outline": 0.012, "grain": 0.3, "grain_scale": 8.0}), Vector3(0, 1.25, 0.06))
	var it := Interactable.new("Read the sign", 2.2, func() -> void:
		GameState.show_message("TANSY'S STRONGBOX. Keep out.\n\n(The ironbriar keeps out everyone but the earwigs anyway. That is the point of ironbriar.)"))
	it.position = Vector3(0, 1.0, 0.3)
	s2.add_child(it)


# ---------------------------------------------------------------- the errand

func _say_once(key: String, text: String) -> void:
	if _said.has(key):
		return
	_said[key] = true
	GameState.show_message(text)


func _tansy_says() -> String:
	match stage:
		0:
			if _old_goal == "":
				_old_goal = GameState.objective
			GameState.set_objective("Drive the cinderlings out of Tansy's paddock")
			return "Rancher Tansy: \"Mind the fence, love - and mind HER. That's %s, the last of my saddle-earwigs, and those cinderlings have been singeing her tail since sun-up. She's wound tight as a watch-spring. I can't get near with a bucket, never mind a blade.\n\nYou've got a blade.\"" % Earwig.NAME
		1:
			GameState.set_objective("Take a sunpetal, go close to %s, then stand still" % Earwig.NAME)
			if has_petal:
				return "Rancher Tansy: \"Go on, then. In close, nice and slow - and then don't move a muscle. She has to think it was her idea.\""
			return "Rancher Tansy: \"Neatly done! Now she's rattled, so don't go stamping up to her - an earwig bolts from anything that runs at it. Take a sunpetal from my basket, go in close, then stand STILL and let her come and find it.\n\nSweet tooth on her like you would not believe.\""
		2:
			GameState.set_objective("Mount %s and ride round Tansy's three beacons" % Earwig.NAME)
			return "Rancher Tansy: \"Well, I'll be. She let you! Right - last thing. Anyone can SIT on an earwig. Climb up, take her round my three beacon posts and back to me before the hourglass runs dry.\n\nDo that and she's yours. She's wasted in a paddock.\""
		3:
			return "Rancher Tansy: \"What are you doing down here? The sand's running! Under the beacons, then back to me.\""
	var tips: Array[String] = [
		"Rancher Tansy: \"Whistle and she'll come - clear across the field, she's got ears like... well. Like an earwig. {block} gives her a honeydrop; they grow back if you let her breathe.\"",
		"Rancher Tansy: \"She won't swim, won't jump off a cliff and won't go down a hole. Everything else, she'll have a go at. Low fences she takes in her stride if you give her a run at them.\"",
		"Rancher Tansy: \"See that ironbriar on my strongbox, round the back of the paddock? No blade'll touch it. Her pincers go through it like shears through wool. ...I'd forgotten that when I planted it, so help yourself.\"",
		"Rancher Tansy: \"Mother earwigs tuck their young in, did you know? Only bug that does. She'll look after you the same. Mind her feelers near that little bird, though.\"",
	]
	_hint += 1.0
	return tips[int(_hint - 1.0) % tips.size()]


func _take_petal() -> void:
	if stage != 1:
		if stage == 0:
			GameState.show_message("Sunpetals: honey-sweet, earwigs love them. %s is in no mood to eat while the cinderlings are at her." % Earwig.NAME)
		else:
			GameState.show_message("%s has had hers. (Flick eyes the basket, and says nothing, pointedly.)" % Earwig.NAME)
		return
	if has_petal:
		GameState.show_message("One is plenty. She can smell it from there.")
		return
	has_petal = true
	GameState.show_message("You take a SUNPETAL. It smells of honey and warm dust.")
	GameState.show_message("Flick: \"Is that for me? ...It's for the bug. Of course it's for the bug.\"")
	GameState.set_objective("Go close to %s, then stand still and let her come" % Earwig.NAME)


func _on_mounted() -> void:
	if stage == 2:
		stage = 3
		_start_trial()
		GameState.show_message("%s shifts under you, then settles.\n\nSteer: move          Spur: {block} (spends a honeydrop)\nPincers: {attack}     Get down: {interact} or {jump}" % Earwig.NAME.to_upper())


func _start_trial() -> void:
	next_beacon = 0
	time_left = TRIAL_TIME
	for i in beacons.size():
		beacons[i].visible = true
		_rings[i].scale = Vector3.ONE * 0.9
	GameState.set_objective("Ride under the three beacons, then back to Tansy")


func _earn() -> void:
	stage = 4
	GameState.flags["earwig"] = true
	bug.tame = true
	bug.hud_text = ""
	for b in beacons:
		b.visible = false
	GameState.set_objective(_old_goal)
	GameState.save_game()
	Sfx.play("item", -4.0)
	GameState.show_message("Rancher Tansy: \"Clean round, and sand to spare! She's yours, Ember. Feed her a sunpetal now and then, whistle when you want her, and don't ask her to swim.\"")
	GameState.show_message("%s the earwig will carry you.\n\nWhistle for her: {whistle}          Spur: {block} (honeydrops grow back)\nPincers: {attack} - they cut ironbriar no sword will touch." % Earwig.NAME.to_upper())
	GameState.show_message("Flick: \"Fine. She can stay. But I ride up front, I am still the favourite, and if she pats me with that feeler one more time I'm biting it.\"")


func _process(delta: float) -> void:
	if stage >= 4 or bug == null or not is_instance_valid(bug):
		return
	var ember := get_tree().get_first_node_in_group("player") as EmberPlayer
	if ember == null:
		return
	var home: Vector3 = _g(0, 0)
	var d: float = ember.global_position.distance_to(bug.global_position)
	var ember_speed: float = Vector2(ember.velocity.x, ember.velocity.z).length()
	_spook = maxf(0.0, _spook - delta)
	match stage:
		0:
			# pestered: she skitters about the paddock with her tail up
			bug.model.alarm = move_toward(bug.model.alarm, 1.0, delta * 2.0)
			_wander -= delta
			if _wander <= 0.0:
				_wander = _rng.randf_range(1.2, 2.6)
				var a: float = _rng.randf() * TAU
				bug.set_goal(home + Vector3(sin(a), 0, cos(a)) * _rng.randf_range(1.0, 6.0), 6.0)
				if _rng.randf() < 0.5:
					bug.model.clack()
			var alive := 0
			for f in foes:
				if is_instance_valid(f):
					alive += 1
			if alive == 0:
				stage = 1
				_wander = 0.0
				bug.has_goal = false
				GameState.set_objective("Speak to Rancher Tansy")
				GameState.show_message("The last cinderling pops like a chestnut.\n\nIn the middle of the paddock the big earwig turns a slow, suspicious circle, pincers high.")
				GameState.show_message("Flick: \"It's looking at us. Why is it looking at us? I don't like the pliers on the back end.\"")
		1:
			bug.model.alarm = move_toward(bug.model.alarm, 0.45 * (1.0 - trust), delta * 0.6)
			if ember_speed > 3.0 and d < 6.5 and _spook <= 0.0:
				# ran at her: she bolts to the far side of the paddock
				_spook = 2.5
				trust = maxf(0.0, trust - 0.3)
				var away: Vector3 = home - ember.global_position
				away.y = 0.0
				bug.set_goal(home + away.normalized() * 6.5, 9.0)
				bug.model.startle()
				bug.model.alarm = 1.0
				EarwigSfx.of(self).play("balk", -6.0)
				if GameState.message_text == "":
					_say_once("ran", "Flick: \"You ran at her. I wouldn't come to you either. Stand STILL - let her do the walking.\"")
			elif _spook <= 0.0 and d < 10.0 and ember_speed < 0.4:
				if has_petal:
					bug.set_goal(ember.global_position, 1.7, 2.35)
					if d < 3.0:
						trust += delta / 2.4
						bug.model.gaze_w = 1.0
				else:
					bug.set_goal(ember.global_position, 1.4, 5.0)
					_hint += delta
					if _hint > 4.0 and d < 6.5 and GameState.message_text == "":
						_say_once("sniff", "Flick: \"She's sniffing. You haven't got anything she wants. Ask the lady in the hat.\"")
			elif _spook <= 0.0:
				bug.has_goal = false
			if trust >= 1.0:
				stage = 2
				has_petal = false
				bug.has_goal = false
				bug.mountable = true
				bug.state = Earwig.State.WAIT
				bug.model.alarm = 0.0
				bug.model.eat()
				bug.model.clack()
				EarwigSfx.of(self).play("munch", -5.0)
				EarwigSfx.of(self).play("purr", -8.0)
				GameState.set_objective("Speak to Rancher Tansy")
				GameState.show_message("Two long feelers pat down your arm, your shoulder, your hair -\n\nand the sunpetal is gone. %s clacks her pincers twice, very softly." % Earwig.NAME)
				GameState.show_message("Flick: \"She TOUCHED me. With the feeler. Ember, she touched me! ...Tell her if she does it again I'm moving to your other shoulder.\"")
		2:
			bug.model.alarm = move_toward(bug.model.alarm, 0.0, delta)
		3:
			if GameState.message_text == "":
				time_left -= delta
			if next_beacon < beacon_at.size():
				var at: Vector3 = beacon_at[next_beacon]
				_rings[next_beacon].scale = Vector3.ONE * (0.9 + 0.25 * sin(Time.get_ticks_msec() * 0.006))
				_rings[next_beacon].rotation.y += delta * 2.0
				if bug.is_ridden() and Vector2(bug.global_position.x - at.x, bug.global_position.z - at.z).length() < 4.2:
					beacons[next_beacon].visible = false
					next_beacon += 1
					Sfx.play("pickup", -3.0, 1.0 + next_beacon * 0.12)
					if next_beacon == beacon_at.size():
						GameState.set_objective("Ride back to Tansy!")
				bug.hud_text = "Beacons %d / %d     %d s" % [next_beacon, beacon_at.size(), int(ceil(maxf(time_left, 0.0)))]
			else:
				bug.hud_text = "Back to Tansy!     %d s" % int(ceil(maxf(time_left, 0.0)))
				if bug.is_ridden() and bug.global_position.distance_to(tansy.global_position) < 8.0:
					_earn()
					return
			if time_left <= 0.0:
				_start_trial()
				GameState.show_message("Rancher Tansy, cupping her hands: \"Sand's run out, love! Never mind - go round again. She likes you well enough.\"")
