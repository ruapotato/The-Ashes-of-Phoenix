class_name GorgeRiver
extends Node3D
## The river, and what the raftmen did with it.
##
## A rope hangs across the top of it and across each arm of each fork, with things on it that sound when a raft goes under.
## Every rope runs on down the gorge to the Wicket, the builders' water gate in the wall of the last pool, and lifts a pin
## there - if it is rung in its turn by something that has come all the way down on the water. So the key to the gate is a
## way down the river, and the song the Trestles have a line each of is that key: LOUD, then not where the old man DRINKS,
## then the LIGHT. A wrong rope sounds just as nicely. How many pins came up is only told at the bottom.

const L := preload("res://scripts/world/gorge_land.gd")
const K := preload("res://scripts/world/gorge_kit.gd")
const C := preload("res://scripts/world/canyon_kit.gd")

const TOP_Z := -107.0
const END_Z := 124.0
## [channel, where along it, what hangs there, note]
const ROPES: Array = [["head", TOP_Z, "clapper", 0.75], ["loud", -87.0, "spoon", 1.0], ["quiet", -87.0, "bell", 0.9], ["oldman", -20.0, "bell", 1.12], ["by", -13.0, "spoon", 1.25], ["light", 90.0, "bell", 1.5], ["dark", 89.0, "spoon", 1.34]]
const RIGHT: Array[String] = ["loud", "by", "light"]

var g: Gorge
var course: Array[String] = []           # the arms she has come down since the top rope
var riding := false
var gate: AnimatableBody3D
var pins: Array[Node3D] = []
var ringers: Dictionary = {}             # channel -> [Node3D, ...] that swing
var last_count := -1
var _swing: Dictionary = {}
var _was := Vector3.INF
var _ashore := 0.0
var _mats: Array[ShaderMaterial] = []
var _light_t := 0.0
var _t := 0.0


func _init(gorge: Gorge) -> void:
	g = gorge
	name = "GorgeRiver"
	var m := K.water({})
	_mats.append(m)
	for w: ArrayMesh in L.walls[1]:
		var mi := WorldProps.part(self, w, m)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_falls()
	for r: Array in ROPES:
		_rope(r)
	_line()
	_wicket()


# ---------------------------------------------------------------- water in the air

## Falling water along a line of points, `wide` across at each.
func fall(pts: PackedVector3Array, side: Vector3, wide: Array, speed: float = 2.0) -> void:
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	var run := 0.0
	for i in pts.size():
		if i > 0:
			run += pts[i].distance_to(pts[i - 1])
		for k in 7:
			var f: float = k / 6.0
			var bow: Vector3 = side.cross(Vector3.UP) * (sin(f * PI) * 0.4 + 0.12 * sin(f * 17.0 + i)) * minf(1.0, float(wide[i]) * 0.4)
			v.append(pts[i] + side * lerpf(-0.5, 0.5, f) * float(wide[i]) + bow)
			uv.append(Vector2(f, run))
		if i > 0:
			for k2 in 6:
				var a: int = (i - 1) * 7 + k2
				idx.append_array(PackedInt32Array([a, a + 1, a + 7, a + 1, a + 8, a + 7]))
	var m := K.water({"fall": 1.0, "speed": speed})
	_mats.append(m)
	var mi := WorldProps.part(self, MeshKit.build(v, uv, idx), m)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func spray(p: Vector3, wide: float, deep: float, amount: int, up: float = 1.6) -> void:
	var s: CPUParticles3D = K.mist(Color(0.86, 0.95, 0.92, 0.34), amount, up, 0.95, 1.5)
	s.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	s.emission_box_extents = Vector3(wide * 0.5, 0.1, deep * 0.5)
	s.position = p
	s.emitting = false
	g.start_later.append(s)
	s.visibility_range_end = 75.0
	add_child(s)


func _falls() -> void:
	# the Head: it comes out of the dark at the end of the gorge, breaks on a shelf, and comes down in two
	var c: float = L.centre(-150.0)
	var lv: float = L.level(L.centre(-146.0), -146.0)
	fall(PackedVector3Array([Vector3(c - 0.4, 37.0, -153.4), Vector3(c - 0.2, 36.4, -151.4), Vector3(c, 33.0, -150.6), Vector3(c, 23.5, -150.2)]), Vector3.RIGHT, [2.6, 3.0, 3.6, 4.4], 2.6)
	fall(PackedVector3Array([Vector3(c - 0.4, 23.9, -150.4), Vector3(c - 0.7, 23.75, -147.6), Vector3(c - 1.0, 22.6, -146.2), Vector3(c - 1.2, 18.0, -145.5), Vector3(c - 1.4, lv - 0.1, -145.0)]), Vector3.RIGHT, [4.4, 4.9, 5.4, 6.2, 7.2], 2.4)
	fall(PackedVector3Array([Vector3(c + 2.6, 23.7, -149.4), Vector3(c + 3.9, 22.9, -147.6), Vector3(c + 4.6, 17.0, -146.9), Vector3(c + 4.8, lv - 0.1, -146.5)]), Vector3.RIGHT, [1.4, 1.6, 2.0, 2.4], 2.0)
	var b := WorldProps.body(g, Vector3(c + 0.6, 21.6, -149.8))
	K.lump(b, K.hewn(5, Vector3(12.0, 5.4, 8.6)), "lip")
	spray(Vector3(c - 1.2, lv + 0.2, -144.6), 8.0, 2.5, 80, 2.6)
	spray(Vector3(c - 0.2, 23.8, -149.4), 4.0, 1.2, 24, 1.2)
	# where the arms step down
	for e: Array in [["loud", -89.4, 7.0], ["loud", -79.2, 7.0], ["oldman", -1.6, 7.0], ["dark", 94.6, 6.6]]:
		var p: Vector3 = L.midstream(e[0], e[1])
		spray(p + Vector3(0, 0.15, 0.6), e[2], 1.4, 36, 1.5)
	# threads of it down the walls
	for e2: Array in [[L.WEST, -118.0, 1.0], [L.EAST, -66.0, 1.3], [L.WEST, -44.0, 0.8], [L.EAST, 12.0, 0.9], [L.WEST, 96.0, 1.2], [L.EAST, 116.0, 1.0], [L.EAST, -98.0, 0.9]]:
		var side: int = e2[0]
		var z: float = e2[1]
		var out := Vector3(1.0 if side == L.WEST else -1.0, 0, 0)
		var pts := PackedVector3Array()
		var wide: Array = []
		var y: float = L.RIM - 1.0
		var x := 0.0
		var first := true
		while y > L.base(side, z) - 0.3:
			var q: Vector3 = L.on_wall(side, z, y, 0.25)
			var u: float = (q.x - L.centre(z)) * -out.x
			x = u if first else minf(x - 0.02, u)            # (water does not run back under)
			first = false
			pts.append(Vector3(L.centre(z) - out.x * x, y, z))
			wide.append(float(e2[2]) * (0.7 + 0.6 * float(pts.size()) / 24.0))
			y -= 1.7
		pts.append(Vector3(pts[pts.size() - 1].x, L.height(pts[pts.size() - 1].x, z) + 0.02, z))
		wide.append(float(e2[2]) * 1.5)
		fall(pts, Vector3(0, 0, 1), wide, 1.7)
		spray(pts[pts.size() - 1] + Vector3(0, 0.1, 0), 1.6, 1.6, 14, 1.0)


# ---------------------------------------------------------------- the ropes

func _rope(r: Array) -> void:
	var id: String = r[0]
	var z: float = r[1]
	var c: Array = L.CHANNELS.filter(func(e: Array) -> bool: return e[0] == id)[0]
	var mid: float = L.tab(c[3], z)
	var w: float = L.tab(c[4], z) + 1.3
	var lv: float = L.tab(c[5], z, false)
	var a: Vector3 = L.ground(mid - w, z)
	var b: Vector3 = L.ground(mid + w, z)
	var hold := WorldProps.body(g, Vector3.ZERO)
	var tops: Array[Vector3] = []
	for p: Vector3 in [a, b]:
		var lean: float = 0.10 if p == a else -0.10
		var top := Vector3(p.x - lean * 3.0, lv + 3.7, z)
		K.pole(hold, p - Vector3(0, 0.6, 0), top, 0.13, "prop", true)
		K.lashing(hold, top - Vector3(0, 0.28, 0), Vector3.UP, 0.13)
		tops.append(top - Vector3(0, 0.25, 0))
		g.works.append([p, 0.8])
	C.rope(hold, tops[0], tops[1], 0.55, 0.026)
	var list: Array = []
	var n: int = 3 + int(w * 0.6)
	for k in n:
		var f: float = (k + 1.0) / (n + 1.0)
		var h := Node3D.new()
		h.position = tops[0].lerp(tops[1], f) - Vector3(0, sin(f * PI) * 0.55, 0)
		h.set_meta("nobake", true)
		add_child(h)
		var drop: float = h.position.y - lv - (0.95 + 0.22 * sin(k * 2.3))
		WorldProps.part(h, MeshKit.tube(PackedVector3Array([Vector3.ZERO, Vector3(0, -drop, 0)]), [0.014, 0.014], 4), WorldProps.mat("rope"))
		var foot := Vector3(0, -drop, 0)
		match str(r[2]):
			"bell":
				WorldProps.part(h, WorldProps.mesh("gg_bell", func() -> Mesh: return C.lathe([[0.02, 0.03], [0.0, 0.09], [-0.05, 0.13], [-0.20, 0.155], [-0.29, 0.20], [-0.33, 0.235], [-0.33, 0.205], [-0.20, 0.13], [-0.06, 0.09]], 16)), K.mat("bronze"), foot)
				WorldProps.part(h, WorldProps.ball(), K.mat("rust"), foot - Vector3(0, 0.33, 0), Vector3(0.05, 0.07, 0.05))
			"spoon":
				for s in 2:
					var o := Vector3(0.07 * (s * 2 - 1), -0.02, 0.03 * s)
					WorldProps.part(h, WorldProps.mesh("gg_spoon", func() -> Mesh: return MeshKit.tube(PackedVector3Array([Vector3.ZERO, Vector3(0, -0.25, 0), Vector3(0, -0.34, 0.01), Vector3(0, -0.44, 0.02), Vector3(0, -0.53, 0.01)]), [Vector2(0.022, 0.016), Vector2(0.026, 0.016), Vector2(0.075, 0.018), Vector2(0.095, 0.020), Vector2(0.03, 0.012)], 9)), K.mat("plank"), foot + o, Vector3.ONE, Vector3(0, 0.4 * s, 0.10 * (s * 2 - 1)))
			_:
				WorldProps.part(h, WorldProps.mesh("gg_clapper", func() -> Mesh: return MeshKit.round_box(Vector3(0.16, 0.62, 0.09), 0.03, 0.03, 4)), K.mat("red" if k % 2 == 0 else "cream"), foot - Vector3(0, 0.30, 0))
		list.append(h)
	ringers[id] = list
	# a mark on the post, so that a rope can be talked about
	if id == "head":
		WorldProps.plaque(g, tops[1] - Vector3(0, 2.2, 0), "Look at the first rope", "A rope across the river, hung with painted slats. It goes over a wheel on the post, down the wall, and away along the gorge as far as you can see, held up on hooks.\n\nCut in the post, by a great many different knives:\n\nCAST OFF HERE. SING IT AS YOU GO.\nDRY FEET, DEAD ROPE.", 2.6)


## All the ropes go the same way: along the west wall, on hooks, to the Wicket.
func _line() -> void:
	var was := Vector3.INF
	var hold := WorldProps.body(g, Vector3.ZERO)
	var z: float = TOP_Z
	while z < 131.0:
		var p: Vector3 = L.on_wall(L.WEST, z, L.base(L.WEST, z) + 8.6, 0.35)
		WorldProps.part(hold, WorldProps.mesh("gg_hook", func() -> Mesh: return MeshKit.tube(PackedVector3Array([Vector3(-0.7, 0.05, 0), Vector3(-0.1, 0.02, 0), Vector3(0.06, 0.0, 0), Vector3(0.07, 0.13, 0)]), [0.05, 0.045, 0.04, 0.03], 6)), K.mat("rust"), p - Vector3(0, 0.05, 0))
		if was != Vector3.INF:
			for k in 2:
				C.rope(hold, was + Vector3(0, 0.05 * k, 0), p + Vector3(0, 0.05 * k, 0), 0.5 + 0.35 * k, 0.018)
		was = p
		z += 11.9
	var f: Transform3D = L.frame("wicket")
	C.rope(hold, was, f * Vector3(0, 6.9, 1.7), 0.3, 0.022)


## How many of the three she got right.
func count() -> int:
	var n := 0
	for i in mini(3, course.size()):
		n += 1 if course[i] == RIGHT[i] else 0
	return n


func ring(id: String) -> void:
	for r: Array in ROPES:
		if r[0] == id:
			Sfx.play("ring" if r[2] == "bell" else "block", -7.0 if r[2] == "bell" else -5.0, float(r[3]) * (1.0 if r[2] == "bell" else 1.35))
	_swing[id] = 1.0
	if id == "head":
		riding = true
		course.clear()
		_ashore = 0.0
		if not GameState.flag("gg_wicket"):
			GameState.toast("Cast off")
	elif riding:
		course.append(id)


func _arrive() -> void:
	riding = false
	last_count = count()
	if GameState.flag("gg_wicket"):
		return
	if last_count == 3:
		for i in 3:
			_lift_pin(i, 0.25 + i * 0.5, true)
		get_tree().create_timer(1.9).timeout.connect(open_wicket)
		return
	for i2 in last_count:
		_lift_pin(i2, 0.25 + i2 * 0.5, false)
	Sfx.play("stone", -12.0, 1.5)
	g.say([
		"Three pins hold the gate in the wall. The ropes twitch, all the way down the gorge, and not one of them comes up.",
		"Three pins hold the gate in the wall. The ropes twitch, and ONE of them comes up, thinks about it, and drops back.",
		"Three pins hold the gate in the wall. The ropes twitch, and TWO of them come up. The third does not, and they all go home together."][last_count]
		+ ("\n---\nFlick: \"So close! One fork wrong. It didn't say WHICH. Gates never do.\"" if last_count == 2 else "\n---\nFlick: \"We went a wrong way somewhere. It's a song, isn't it? Everybody down here's got a bit of it.\""))


func _lift_pin(i: int, wait: float, stay: bool) -> void:
	var tw := create_tween()
	tw.tween_interval(wait)
	tw.tween_callback(func() -> void: Sfx.play("block", -4.0, 0.7 + 0.12 * i))
	tw.tween_property(pins[i], "position:y", 1.1, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if not stay:
		tw.tween_interval(2.2 - wait)
		tw.tween_property(pins[i], "position:y", 0.0, 0.18).set_ease(Tween.EASE_IN)
		tw.tween_callback(func() -> void: Sfx.play("block", -6.0, 0.55))


func open_wicket() -> void:
	if GameState.flag("gg_wicket"):
		return
	GameState.flags["gg_wicket"] = true
	Sfx.play("stone", -2.0, 0.5)
	create_tween().tween_property(gate, "position:y", _gate_y() + 6.1, 2.6).set_trans(Tween.TRANS_QUAD)
	spray(L.frame("wicket") * Vector3(0, 2.7, 1.0), 6.0, 1.5, 50, 1.8)
	g.start_later[g.start_later.size() - 1].emitting = true
	g.say("LOUD, and not where the old man drinks, and the light. Three pins, one after another, and they stay up.\n\nThe gate in the wall gives a long wooden groan, like somebody getting out of a chair, and goes up. Nobody has been through it for sixty years. The water goes in as if it had only been waiting to be asked.\n---\nFlick: \"It was a KEY. The song was a KEY. And they've been using it to wash up to.\"")
	GameState.save_game()


# ---------------------------------------------------------------- the Wicket

func _gate_y() -> float:
	return L.sill("wicket")


func _wicket() -> void:
	var f: Transform3D = L.frame("wicket")
	K.frame(WorldProps.body(g, f.origin, f.basis.get_euler().y), Vector3.ZERO, 3.0, 7.2, 1.25, "lip", f.origin)
	gate = AnimatableBody3D.new()
	gate.sync_to_physics = false
	gate.position = f.origin
	gate.basis = f.basis
	g.add_child(gate)
	for k in 13:
		var x: float = -2.95 + k * 0.49
		var h: float = 7.1 - 0.12 * absf(sin(k * 2.1))
		WorldProps.part(gate, WorldProps.mesh("gg_gate%d" % (k % 4), func() -> Mesh: return MeshKit.round_box(Vector3(0.45, h, 0.20), 0.05, 0.05, 90 + k % 4)), K.mat("grey_plank" if k % 3 else "plank"), Vector3(x, h * 0.5 - 0.1, -0.55), Vector3.ONE, Vector3(0, 0.03 * sin(k * 3.0), 0))
	for y: float in [1.2, 3.55, 5.7]:
		WorldProps.box(gate, Vector3(6.1, 0.42, 0.22), Vector3(0, y, -0.34), K.mat("prop"), Vector3(0, 0, 0.012 * sin(y)), false, 0.06)
	for sx: float in [-1.9, 1.9]:
		WorldProps.box(gate, Vector3(0.22, 6.6, 0.06), Vector3(sx, 3.4, -0.20), K.mat("rust"), Vector3.ZERO, false, 0.02)
		for y2: float in [1.2, 3.55, 5.7]:
			WorldProps.part(gate, WorldProps.ball(), K.mat("rust"), Vector3(sx, y2, -0.17), Vector3(0.07, 0.07, 0.05))
	WorldProps.collider(gate, Vector3(6.3, 7.4, 0.45), Vector3(0, 3.6, -0.5))
	# three pins as thick as her arm, through the sill-beam into the gate, each on a rope of its own
	var beam := WorldProps.body(g, f.origin, f.basis.get_euler().y)
	WorldProps.box(beam, Vector3(6.8, 0.5, 0.5), Vector3(0, 4.6, 0.35), K.mat("prop"), Vector3.ZERO, false, 0.06)
	for i in 3:
		var p := Node3D.new()
		p.position = f * Vector3(-1.5 + i * 1.5, 4.6, 0.35)
		p.basis = f.basis
		add_child(p)
		var inner := Node3D.new()
		p.add_child(inner)
		WorldProps.part(inner, MeshKit.column([[-0.95, 0.09, 0.09], [-0.6, 0.14, 0.14], [0.55, 0.15, 0.15], [0.62, 0.23, 0.23], [0.86, 0.22, 0.22], [0.92, 0.12, 0.12]], 12), K.mat(["red", "cream", "blue"][i]))
		K.lashing(inner, Vector3(0, 0.45, 0), Vector3.UP, 0.15)
		WorldProps.part(inner, MeshKit.tube(PackedVector3Array([Vector3(0, 0.9, 0), Vector3(0, 2.4, 0.2 * (i - 1))]), [0.02, 0.02], 5), WorldProps.mat("rope"))
		pins.append(inner)
	WorldProps.plaque(g, L.ground(-L.foot(L.WEST, 137.6) + 1.2, 137.6) + Vector3(0, 1.0, 0), "Look at the gate", func() -> String:
		if GameState.flag("gg_wicket"):
			return "The Wicket, with its feet up. The three pins are still in the air. Dark water goes in under it, not in any hurry."
		return "A gate of black timber, set in the wall and going down into the water. Three painted pins hold it shut, each on a rope, and the ropes go up the wall and away upriver.\n\nOver it, in tall plain letters: THE WICKET. NOTHING PASSES BUT WHAT CAME DOWN SINGING.\n---\nFlick: \"There's no handle. There's never a handle. ...The handle's UP there somewhere, isn't it? It's the whole river.\"", 2.8)
	g.works.append([L.ground(-L.foot(L.WEST, 137.6) + 1.2, 137.6), 1.4])
	if GameState.flag("gg_wicket"):
		gate.position.y = _gate_y() + 6.1
		for p2 in pins:
			p2.position.y = 1.1


# ---------------------------------------------------------------- every frame

func _process(delta: float) -> void:
	_t += delta
	_light_t -= delta
	if _light_t <= 0.0:
		_light_t = 0.3
		var day: float = GameState.daylight()
		for m in _mats:
			m.set_shader_parameter("day", day)
	for id: String in ringers:
		var s: float = maxf(0.03, float(_swing.get(id, 0.0)) - delta * 0.35)
		_swing[id] = s
		var list: Array = ringers[id]
		for k in list.size():
			(list[k] as Node3D).rotation = Vector3(-sin(_t * 6.5 + k * 0.7) * 0.75 * s * s - 0.02 * sin(_t + k), 0, cos(_t * 5.1 + k) * 0.3 * s * s)


func _physics_process(delta: float) -> void:
	var ember := get_tree().get_first_node_in_group("player") as EmberPlayer
	if ember == null or ember.frozen:
		_was = Vector3.INF
		return
	var p: Vector3 = ember.global_position
	# up to her waist in fast water she cannot simply stand there: it has her by the legs
	if not ember.swimming and ember.is_on_floor() and GameState.message_text == "" and L.inside(p.x, p.z):
		var deep: float = L.level(p.x, p.z) - p.y
		if deep > 0.75 and deep < 1.5:
			FoeKit.carry(ember, L.flow(p.x, p.z) * delta * 0.55 * smoothstep(0.75, 1.15, deep))
	var was: Vector3 = _was
	_was = p
	if was == Vector3.INF or p.distance_to(was) > 3.0:
		if riding:
			riding = false            # (put back on the bank, or burned to an egg: that is not coming down on the water)
		return
	for r: Array in ROPES:
		var z: float = r[1]
		if (was.z - z) * (p.z - z) > 0.0 or was.z == p.z:
			continue
		var mid: Vector3 = L.midstream(r[0], z)
		var c: Array = L.CHANNELS.filter(func(e: Array) -> bool: return e[0] == r[0])[0]
		if absf(p.x - mid.x) > L.tab(c[4], z) + 0.6 or p.y > mid.y + 1.6:
			continue
		if p.z > was.z and ember.swimming:
			ring(r[0])
		else:
			_swing[r[0]] = 0.6
			Sfx.play("block", -16.0, 1.6)
	if not riding:
		return
	if ember.swimming:
		_ashore = 0.0
		if p.z > END_Z and was.z <= END_Z:
			_arrive()
	elif ember.is_on_floor():
		_ashore += delta
		if _ashore > 1.6:
			riding = false
			if not GameState.flag("gg_wicket"):
				GameState.toast("Dry feet, dead rope")
