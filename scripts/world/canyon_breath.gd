class_name CanyonBreath
extends Node3D
## The canyon has one breath, and it goes out by the first door it finds open.
##
## Under the river runs a pipe older than anybody, and four stone mouths open off it, one after another up the canyon:
## the Kettle (y 1.7, under the camp), the Reed, Grandfather, and the Crown, at the foot of the head wall. Whichever open
## mouth comes first has all the wind; those above it get none. Only the Crown's wind reaches the Aerie's doorstep. So the
## three below it have to be shut, all at once, by three different hands:
##   the Kettle's lid is in pieces: she must rekindle it, and hold it (mending anything else lets it go)
##   the Reed's lid is whole, and its lever is in the painted room at the top of its own wind, behind bars: ash
##   Grandfather's lid shuts while something heavy lies in the dish up on his ledge: the egg, left behind
##   and the Crown has had a nest jammed in it for a hundred years: fire
## Every mouth above the last one shut is a way up to the next, so nothing here can be undone past mending.
##
## GameState.flags: cn_reed (shut), cn_crown (burnt clear), cn_door (the Aerie has opened: after that all four blow), cn_held
## (which broken thing she was holding, for a save).

const L := preload("res://scripts/world/canyon_land.gd")
const K := preload("res://scripts/world/canyon_kit.gd")
const NAMES: Array[String] = ["the Kettle", "the Reed", "Grandfather", "the Crown"]
const TOPS: Array[float] = [22.0, 34.0, 44.0, 57.0]
const NOTES: Array[float] = [1.50, 1.12, 0.75, 0.56]
const RULE := "ONE BREATH.\nIT GOES OUT BY THE FIRST DOOR IT FINDS OPEN."

var g: Node3D                              # Canyon
var mouths: Array[Vector3] = []
var columns: Array[Wind] = []
var kettle: Broken
var dish: EggPlate
var lever: Node3D
var plug: Plug
var roads: Array[Wind] = []                # the Reed to Grandfather, Grandfather to the Crown (two), and the long way home
var socks: Array = []                      # the streamer at each mouth
var leaves: Array = []                     # the stone petals of each mouth (hinges)
var feathers: Array[Node3D] = []           # the Aerie's door
var now := -1                              # which mouth has the wind: 0..3, 4 none of them, 5 all
var opening := false
var _t := 0.0
var _shut: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _still := 0.0
var _hum := 2.0
var _door_block: StaticBody3D


## A hundred years of sticks.
class Plug extends StaticBody3D:
	signal burnt
	var going := false
	var shaking := 0.0
	var _t := 0.0

	func _init() -> void:
		add_to_group("flare_target")
		set_meta("nobake", true)
		var straw := Color(0.62, 0.47, 0.28)
		FoeKit.part(self, FoeKit.shape("cn_plug", func() -> Array:
			var b: Array = FoeKit.woven(2.05, 1.5, 26, 5, straw, Color(0.30, 0.20, 0.13), 0.085)
			b.append_array(FoeKit.woven(1.7, 1.9, 17, 9, Color(0.42, 0.30, 0.19), straw, 0.075))
			b.append(FoeKit.lump(Vector3(0, 0.75, 0), Vector3(1.75, 0.95, 1.75), Color(0.24, 0.16, 0.10), Color(0.40, 0.28, 0.17), 0.2, 6))
			for k in 26:
				var a: float = k * 2.4
				var r: float = 0.5 + 1.4 * fposmod(k * 0.37, 1.0)
				b.append(FoeKit.stick(Vector3(cos(a) * r, 1.0 - r * 0.2, sin(a) * r), Vector3(cos(a + 0.4) * (r + 1.0), 1.7 + sin(k * 3.0) * 0.4 - r * 0.3, sin(a + 0.4) * (r + 1.0)), 0.07, 0.025, straw.darkened(0.12 * (k % 4)), Vector3(0, 0.15, 0), 5))
			return b), Mats.toon(Color.WHITE, {"outline": 0.02, "shade_soft": 0.12}))
		WorldProps.cyl(self, 1.9, 1.9)

	func on_flare(at: Vector3) -> void:
		if going or not is_inside_tree() or at.distance_to(global_position + Vector3(0, 0.9, 0)) > 3.6:
			return
		going = true
		remove_from_group("flare_target")
		Sfx.play("flare", -2.0, 0.7)
		var fire: CPUParticles3D = FoeKit.motes(Color(1.0, 0.5, 0.12), 90, 5.0, 0.42, 0.9)
		fire.emission_sphere_radius = 1.5
		fire.position.y = 1.0
		add_child(fire)
		fire.emitting = true
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.55, 0.2)
		l.light_energy = 5.0
		l.omni_range = 14.0
		l.position.y = 2.0
		add_child(l)
		var tw := create_tween()
		tw.tween_property(self, "scale", Vector3(1.02, 0.25, 1.02), 1.5).set_ease(Tween.EASE_IN)
		tw.tween_callback(func() -> void:
			burnt.emit()
			queue_free())

	func _process(delta: float) -> void:
		_t += delta
		if not going:
			rotation.z = sin(_t * 31.0) * 0.022 * shaking
			position.x += cos(_t * 27.0) * 0.004 * shaking


func _init(canyon: Node3D) -> void:
	g = canyon
	name = "CanyonBreath"
	mouths = [L.bank(L.WEST, 62.0, 0.52), L.bank(L.EAST, 8.0, 0.55), L.bank(L.WEST, -46.0, 0.52), L.bank(L.WEST, -113.0, 0.58)]


static func done() -> bool:
	return GameState.flag("cn_door")


func build() -> void:
	for i in 4:
		_mouth(i)
	_dish()
	_lever()
	_roads()
	_door()
	_apply(true)


# ---------------------------------------------------------------- the four mouths

func _mouth(i: int) -> void:
	var p: Vector3 = mouths[i]
	var b := WorldProps.body(g, p, i * 0.7)
	# a collar of worn stone, a dark throat, and as many blue studs as its place in the row
	K.stand(b, K.weathered(K.lathe([[-1.2, 3.1], [-0.1, 2.88], [0.12, 2.80], [0.36, 2.58], [0.58, 2.42], [0.68, 2.26], [0.68, 2.08], [0.56, 1.98], [0.30, 1.90], [0.10, 1.86]], 30), 0.07, p), K.mat("carved"))
	WorldProps.part(b, K.lathe([[0.30, 1.96], [0.301, 0.0]], 24), K.mat("dark"))
	for gr in 5:                             # an old grating, so that nobody falls in
		var gw: float = sqrt(1.96 * 1.96 - pow((gr - 2) * 0.66, 2.0))
		WorldProps.part(b, MeshKit.tube(PackedVector3Array([Vector3(-gw, 0.40, (gr - 2) * 0.66), Vector3(0, 0.42, (gr - 2) * 0.66), Vector3(gw, 0.40, (gr - 2) * 0.66)]), [0.06, 0.065, 0.06], 6), K.mat("bronze"))
	WorldProps.cyl(b, 2.0, 0.55, Vector3(0, -0.12, 0))
	for sp in 3:                             # the wind, going round
		var coil := PackedVector3Array()
		for q in 14:
			var a: float = sp * TAU / 3.0 + q * 0.22
			coil.append(Vector3(cos(a), 0, sin(a)) * (2.66 - q * 0.012) + Vector3(0, 0.34 + 0.018 * q, 0))
		WorldProps.part(b, MeshKit.tube(coil, MeshKit.taper(14, Vector2(0.03, 0.02), Vector2(0.06, 0.03), 0.5), 5), K.mat("blue"))
	for n in i + 1:
		for face_ in 2:
			var a2: float = (n - i * 0.5) * 0.24 + face_ * PI
			WorldProps.part(b, WorldProps.ball(), K.mat("white"), Vector3(sin(a2) * 2.60, 0.20, cos(a2) * 2.60), Vector3(0.12, 0.12, 0.07), Vector3(0, a2, 0))
	# the lid: seven petals of stone
	var hinges: Array[Node3D] = []
	if i == 0:
		kettle = Broken.new("cn_kettle")
		kettle.position = p
		kettle.centre = Vector3(0, 1.0, 0)
		kettle.reach = 9.5
		for k in 7:
			var a3: float = TAU * k / 7.0
			var pv := Transform3D(Basis(Vector3.UP, a3), Vector3(0, 0.56, 0)) * Transform3D(Basis.IDENTITY, Vector3(0, 0, 1.95))
			var mi := WorldProps.part(kettle.whole, _petal(), K.mat("carved"))
			mi.transform = pv
			# what is left of it lies about
			var far: float = 3.5 + 0.7 * absf(sin(k * 2.3))
			var q3: Vector3 = p + Vector3(sin(a3 + 0.2), 0, cos(a3 + 0.2)) * far
			q3.y = g.height_at(q3.x, q3.z)
			for half in 2:
				var piece := WorldProps.part(kettle.ruin, _shard(k * 2 + half), K.mat("carved"), q3 - p + Vector3(sin(k * 3.0 + half) * 0.5, 0.10, cos(k * 5.0 + half * 2.0) * 0.6), Vector3.ONE, Vector3(0.15 * sin(k * 2.0), k * 1.7 + half, 0.12 * cos(k * 3.0)))
				piece.set_meta("piece", true)
		WorldProps.cyl(kettle.whole, 1.9, 1.7)
		g.add_child(kettle)
		if GameState.flags.get("cn_held", "") == "kettle" and not done():
			kettle.set_whole(true)
		kettle.enabled = not done()
		kettle.mended.connect(func(on: bool) -> void:
			g.held(kettle, "kettle", on)
			_apply())
	else:
		for k2 in 7:
			var h := Node3D.new()
			var a4: float = TAU * k2 / 7.0
			h.transform = b.transform * Transform3D(Basis(Vector3.UP, a4), Vector3(sin(a4) * 1.95, 0.56, cos(a4) * 1.95))
			WorldProps.part(h, _petal(), K.mat("carved"))
			g.add_child(h)
			hinges.append(h)
	leaves.append(hinges)
	var col := Wind.new(Vector3(6.4, TOPS[i] - p.y + 1.0, 6.4), Vector3(0, 7.0, 0), Color(1.0, 0.93, 0.80))
	col.position = Vector3(p.x, (TOPS[i] + p.y - 1.0) * 0.5, p.z)
	g.add_child(col)
	columns.append(col)
	_sand_devil(p, i)
	socks.append(K.streamer(g, L.bank(L.WEST if i != 1 else L.EAST, p.z + 4.6, 0.62), 4.2, [K.DYES[0], K.DYES[1], K.DYES[3], K.DYES[5]][i], Vector3(0.4, 1.0, 0.5), 2.8))
	if i > 0:                                  # (nobody ever had to climb up to mind the Kettle)
		_pipe(i)
	if i == 3 and not GameState.flag("cn_crown") and not done():
		plug = Plug.new()
		plug.position = p + Vector3(0, 0.36, 0)
		g.add_child(plug)
		plug.burnt.connect(func() -> void:
			plug = null
			GameState.flags["cn_crown"] = true
			GameState.save_game()
			_apply()
			if now != 3:
				g.say("A hundred years of sticks go up in about four seconds. Behind them is a stone throat, black and round and perfectly clear.\n---\nNothing comes out of it.\n---\nFlick: \"It's open. There's just nobody HOME. The wind's getting out somewhere further down.\""))
	# what is cut in the collar
	var words: Array[String] = [
		"THE KETTLE. First mouth.\n\n" + RULE + "\n---\nThe lid that used to sit on it is lying about in pieces, and the wind is coming out like a shout.",
		"THE REED. Second mouth.\n\n" + RULE + "\n\nIts keeper sits at the top of it, behind the bars, where nobody can lean on the stick by accident.",
		"GRANDFATHER. Third mouth.\n\n" + RULE + "\n\nHe is shut from above. There is a dish. Whatever is put in it must STAY in it; he can tell.",
		"THE CROWN. Last mouth.\n\n" + RULE + "\n\nTHIS ONE GOES ALL THE WAY UP."]
	var nm := ["Kettle", "Reed", "Grandfather", "Crown"]
	var rd := WorldProps.plaque(b, Vector3(0, 0.9, 0), "Read the collar", func() -> String:
		var t: String = words[i]
		if done():
			return t.split("\n---\n")[0] + "\n---\nIt is singing."
		if i == 0 and kettle.on:
			t = t.split("\n---\n")[0] + "\n---\nThe lid is on. You can feel the wind leaning on the underside of it, thinking about where else to go."
		elif now == i:
			t += "\n---\nIt has the wind. All of it."
		elif now == 4:
			t += "\n---\nNothing. But the stone is trembling, all of it, like a held breath."
		elif now < i:
			t += "\n---\nThere is not a breath coming out of it. %s has it all, further down." % NAMES[now].capitalize().replace("The ", "The ")
		if i == 0 and not kettle.on:
			t += "\n---\nFlick: \"It had a LID. You're good with things that had lids. ({rekindle}, if you'd forgotten.)\""
		if i == 3 and plug != null:
			t += "\n---\nOr it would, if something had not built a nest in it. Something large, and then something else on top of that, for about a hundred years. It is dry as paper."
		return t, 3.4)
	rd.name = "Read" + nm[i]


static func _petal() -> Mesh:
	return WorldProps.mesh("cn_petal", func() -> Mesh:
		# from its hinge (origin) up and over to the middle: -z is inward
		var pts := MeshKit.bezier(Vector3.ZERO, Vector3(0, 0.85, 0.16), Vector3(0, 1.45, -0.9), Vector3(0, 1.52, -1.92), 9)
		var radii: Array = []
		for k in 10:
			var f: float = k / 9.0
			radii.append(Vector2(lerpf(0.88, 0.05, pow(f, 1.5)), lerpf(0.14, 0.07, f)))
		return MeshKit.tube(pts, radii, 10))


static func _shard(k: int) -> Mesh:
	return WorldProps.mesh("cn_shard%d" % (k % 5), func() -> Mesh: return MeshKit.round_box(Vector3(0.95 - (k % 5) * 0.09, 0.17, 0.62 + (k % 3) * 0.12), 0.05, 0.12, 70 + k % 5))


## Sand going round and up at the foot of a column: easier to see than the wind itself.
func _sand_devil(p: Vector3, i: int) -> void:
	var s: CPUParticles3D = FoeKit.motes(Color(0.93, 0.74, 0.50, 0.5), 80, 6.0, 0.13, 1.5)
	s.emission_sphere_radius = 1.6
	s.gravity = Vector3(0, 7.0, 0)
	s.orbit_velocity_min = 0.0
	s.position = p + Vector3(0, 0.6, 0)
	s.emitting = false
	s.visibility_range_end = 120.0
	g.add_child(s)
	columns[i].set_meta("sand", s)


## Each mouth's old stone pipe goes up the cliff beside it to where its keeper sat.
func _pipe(i: int) -> void:
	var wall: int = [L.WEST, L.EAST, L.WEST, L.HEAD][i]
	var s: float = [70.5, 13.5, -40.0, -19.0][i]
	var top: float = [18.5, 27.0, 37.0, 46.0][i]
	var first: Vector3 = (L.face(wall, s, 4.0, 0.5)[0] as Vector3)
	var n: Vector3 = L.face(wall, s, 4.0)[1]
	var pts := PackedVector3Array([mouths[i] + (Vector3(first.x, 0, first.z) - Vector3(mouths[i].x, 0, mouths[i].z)).normalized() * 2.4 + Vector3(0, -0.15, 0)])
	pts.append(Vector3(first.x, mouths[i].y + 0.5, first.z).lerp(pts[0], 0.3))
	var y := 4.0
	while y < top - 0.5:
		var p: Vector3 = L.face(wall, s, y, 0.50)[0]
		var was: Vector3 = pts[pts.size() - 1]
		if y > 4.5 and absf((p - was).dot(n)) > 2.7:
			# a ledge: people walk along there, so the pipe goes in under it and comes out of the cliff behind
			pts.append(was - n * 1.6 + Vector3(0, 0.25, 0))
			_pipe_run(pts)
			pts = PackedVector3Array([p - n * 1.8 + Vector3(0, 1.2, 0), p + Vector3(0, 1.9, 0)])
			y += 2.4
		else:
			pts.append(p)
		y += 1.2
	pts.append((L.face(wall, s, top - 0.2, 0.42)[0] as Vector3))
	pts.append((L.face(wall, s, top - 0.2, 0.30)[0] as Vector3) + Vector3(0, 1.9, 0))
	_pipe_run(pts, true)


func _pipe_run(pts: PackedVector3Array, last: bool = false) -> void:
	var b := WorldProps.body(g, Vector3.ZERO)
	var fat: Array = []
	for k in pts.size():
		fat.append(0.52 if k < pts.size() - 1 or not last else 0.66)
	K.stand(b, MeshKit.tube(pts, fat, 12), K.mat("carved"))
	for k2 in range(2, pts.size() - 1):
		if k2 % 4 == 0:
			var ring := WorldProps.part(b, MeshKit.ring(0.55, 0.55, Vector2(0.08, 0.10), 14, 6), K.mat("blue" if (k2 / 4) % 2 == 0 else "red"), pts[k2])
			ring.basis = Basis(Quaternion(Vector3.UP, (pts[k2 + 1] - pts[k2 - 1]).normalized()))
	if last:
		WorldProps.part(b, WorldProps.ball(), K.mat("dark"), pts[pts.size() - 1], Vector3(0.5, 0.04, 0.5))


# ---------------------------------------------------------------- the hands that shut them

## Grandfather's dish, on his ledge: a bronze pan on three chains under a stout beam, and the rope that goes down to him.
func _dish() -> void:
	var p: Vector3 = L.bench(L.WEST, 1, -50.0, 0.36)
	g.spots["dish"] = [p, PI * 0.5]
	var b := WorldProps.body(g, p)
	for sz: float in [-1.0, 1.0]:
		WorldProps.part(b, MeshKit.tube(PackedVector3Array([Vector3(-0.2, -0.4, sz * 1.75), Vector3(0, 1.6, sz * 1.5), Vector3(0.0, 3.1, sz * 1.25)]), [0.17, 0.15, 0.12], 8), WorldProps.mat("dark_wood"))
		WorldProps.cyl(b, 0.2, 3.0, Vector3(0, 0, sz * 1.55))
	WorldProps.part(b, MeshKit.tube(PackedVector3Array([Vector3(0, 3.0, -1.8), Vector3(0, 3.12, 0), Vector3(0, 3.0, 1.8)]), [0.13, 0.16, 0.13], 8), WorldProps.mat("dark_wood"))
	WorldProps.part(b, MeshKit.ring(0.24, 0.24, Vector2(0.06, 0.09), 16, 6), K.mat("bronze"), Vector3(0.0, 2.86, 0), Vector3.ONE, Vector3(PI * 0.5, 0, 0))
	dish = EggPlate.new(0.85)
	dish.position = p + Vector3(0, 0.02, 0)
	g.add_child(dish)
	WorldProps.part(dish._dish, K.lathe([[0.02, 0.55], [0.06, 0.86], [0.14, 0.98], [0.145, 0.92], [0.085, 0.80]], 26), K.mat("bronze"))
	for k in 3:
		var a: float = TAU * k / 3.0 + PI * 0.5
		WorldProps.part(dish._dish, MeshKit.tube(PackedVector3Array([Vector3(cos(a) * 0.95, 0.13, sin(a) * 0.95), Vector3(cos(a) * 0.5, 1.4, sin(a) * 0.5), Vector3(0, 2.72, 0)]), [0.028, 0.024, 0.024], 5), K.mat("bronze"))
	var lip: Vector3 = L.bench(L.WEST, 1, -50.0, 0.0) - p
	K.rope(b, Vector3(0, 2.9, 0), lip + Vector3(0.7, 2.2, 0), 0.10, 0.035)
	WorldProps.part(b, MeshKit.tube(PackedVector3Array([lip + Vector3(-0.5, -0.4, 0), lip + Vector3(0.1, 1.2, 0), lip + Vector3(0.75, 2.3, 0)]), [0.14, 0.12, 0.09], 7), WorldProps.mat("dark_wood"))
	K.rope(b, lip + Vector3(0.7, 2.2, 0), mouths[2] - p + Vector3(-2.2, 0.7, 0), -0.4, 0.03)
	dish.changed.connect(func(_d: bool) -> void: _apply())
	WorldProps.plaque(b, Vector3(1.0, 0.9, 0.9), "Look at the dish", func() -> String:
		if done():
			return "Grandfather's dish. It has gone up for good, and the rope hums."
		if now == 2 or dish.down:
			return "A bronze dish on three chains, a hand's breadth off the rock, worn bright in the middle. A rope goes from it over the edge and all the way down to Grandfather's lid.\n\nOn the rim: WHILE I AM HEAVY HE IS SHUT.\n---\nFlick: \"So somebody's got to stay up here and be heavy. For as long as it takes. ...Not it.\""
		return "A bronze dish on three chains. A rope goes down from it to Grandfather's lid.\n\nOn the rim: WHILE I AM HEAVY HE IS SHUT.", 1.9)


## The Reed's stick, in the painted room, behind its bars.
func _lever() -> void:
	var m: Array = K.mouth("room")
	var f := Transform3D(Basis(Vector3.UP, float(m[1])), m[0])
	var at: Vector3 = f * Vector3(2.05, 0, -3.5)
	var b := WorldProps.body(g, at, float(m[1]))
	K.stand(b, K.weathered(MeshKit.column([[-0.2, 0.62, 0.5], [0.4, 0.5, 0.4], [0.72, 0.46, 0.36], [0.78, 0.3, 0.24]], 12), 0.06, at), K.mat("carved"))
	lever = Node3D.new()
	lever.position = Vector3(0, 0.7, 0)
	b.add_child(lever)
	WorldProps.part(lever, MeshKit.tube(PackedVector3Array([Vector3.ZERO, Vector3(0, 0.6, 0.02), Vector3(0, 1.15, 0)]), [0.06, 0.05, 0.045], 7), WorldProps.mat("dark_wood"))
	WorldProps.part(lever, WorldProps.ball(), K.mat("blue"), Vector3(0, 1.2, 0), Vector3.ONE * 0.11)
	lever.rotation.z = -0.6 if GameState.flag("cn_reed") else 0.6
	var it := Interactable.new("Lean on the stick", 1.8, _lean)
	it.position = Vector3(-0.5, 1.0, 0)
	b.add_child(it)
	g.spots["lever"] = [f * Vector3(0.95, 0.05, -3.5), float(m[1]) + PI * 0.5]


func _lean() -> void:
	if done():
		g.say("The stick has gone slack. The Reed is singing, and does not need anybody's advice.")
		return
	var shut: bool = not GameState.flag("cn_reed")
	GameState.flags["cn_reed"] = shut
	Sfx.play("stone", -6.0, 0.9)
	create_tween().tween_property(lever, "rotation:z", -0.6 if shut else 0.6, 0.5).set_trans(Tween.TRANS_BACK)
	_apply()
	GameState.save_game()
	if shut and kettle.on:
		g.say("It goes over with a groan, and a long way down seven petals of stone fold up over the Reed.\n---\nThe wind stops. You can hear it, under your feet, going past.")
	elif shut:
		g.say("It goes over with a groan. A long way down, seven petals of stone fold up over the Reed, which was not blowing anyway.")
	else:
		g.say("The stick swings back, and the Reed opens again.")


func _roads() -> void:
	var a: Vector3 = L.bench(L.EAST, 1, -6.0, 0.0)
	roads.append(_road(Vector3(a.x - 4.0, 30.5, a.z), Vector3(mouths[2].x, 30.5, mouths[2].z), Vector2(9.0, 11.0), 6.5, 1.2))
	# (the gorge has a waist here: the road goes through the middle of it, in two pieces)
	var waist := Vector3(L.centre(-78.0) - 1.5, 44.5, -78.0)
	roads.append(_road(Vector3(mouths[2].x - 5.0, 44.5, -50.0), waist, Vector2(9.0, 13.0), 7.0, 1.1))
	roads.append(_road(waist, Vector3(mouths[3].x, 44.5, mouths[3].z), Vector2(9.0, 13.0), 7.0, 1.1))
	roads.append(_road(Vector3(L.centre(-120.0) + 5.0, 43.5, -121.0), Vector3(L.centre(52.0) - 3.0, 20.0, 52.0), Vector2(9.0, 11.0), 8.5, 0.0))


## A stream of air from one place to another. lift: how fast it climbs as it goes (0: it follows the line down).
func _road(a: Vector3, b: Vector3, across: Vector2, speed: float, lift: float) -> Wind:
	var d: Vector3 = b - a
	var w := Wind.new(Vector3(across.x, across.y, d.length()), Vector3(0, lift, -speed), Color(1.0, 0.95, 0.86))
	w.position = (a + b) * 0.5
	w.basis = Basis.looking_at(d.normalized(), Vector3.UP)
	w.on = false
	g.add_child(w)
	return w


# ---------------------------------------------------------------- who has the wind

func has_it() -> int:
	if done():
		return 5
	if not kettle.on:
		return 0
	if not GameState.flag("cn_reed"):
		return 1
	if not dish.down:
		return 2
	if not GameState.flag("cn_crown"):
		return 4
	return 3


func _apply(quiet: bool = false) -> void:
	var was: int = now
	now = has_it()
	for i in 4:
		columns[i].on = now == 5 or now == i
		if quiet:
			columns[i].strength = 1.0 if columns[i].on else 0.0
	roads[0].on = now == 2
	roads[1].on = now == 3
	roads[2].on = now == 3
	roads[3].on = now == 5
	if quiet:
		for r in roads:
			r.strength = 1.0 if r.on else 0.0
		for i2 in 4:
			_shut[i2] = _want_shut(i2)
		_pose()
		return
	if now == was:
		return
	if now < 4:
		_sing(now)
	elif now == 4:
		Sfx.play("stone", -8.0, 0.5)
	_tell(was)
	g.goal()


func _want_shut(i: int) -> float:
	if done():
		return 0.0
	match i:
		1:
			return 1.0 if GameState.flag("cn_reed") else 0.0
		2:
			return 1.0 if dish.down else 0.0
	return 0.0


## A mouth's own note, from wherever it is.
func _sing(i: int, db: float = -7.0) -> void:
	for k in 3:
		get_tree().create_timer(0.02 + 0.5 * k).timeout.connect(func() -> void: Sfx.play("wisp", db - k * 4.0, NOTES[i]))
	Sfx.play("bell", db - 8.0, NOTES[i])


## What there is to say the first time the wind moves house.
func _tell(was: int) -> void:
	var id: String = "cn_said_%d" % now
	if now == 0 and was > 0:
		# she has let the Kettle go: it takes everything, from under whatever she was riding
		if not GameState.flag("cn_said_lost"):
			GameState.flags["cn_said_lost"] = true
			g.say("Down the canyon the Kettle's lid lets go, and the wind goes with it. You hear it start to shout again.\n---\nFlick: \"One thing at a time, Ember. That's the rule with mending. You mended that, so you un-mended THAT.\"")
		else:
			GameState.toast("The Kettle has the wind again")
		return
	if GameState.flag(id) or was < 0:
		if now < 4:
			GameState.toast("%s has the wind" % NAMES[now].capitalize())
		return
	GameState.flags[id] = true
	match now:
		1:
			g.say("The shout stops as if somebody had put a hand over its mouth. The kites over the camp come down one after another, politely.\n---\nThen, a good way up the canyon on the other bank, something begins to hum.\n---\nFlick: \"It's gone and found another door! That one up there. By the green.\"")
		2:
			g.say("Lower, this time, and further up: a note so deep you feel it in your boots before you hear it.\n---\nFlick: \"That's Grandfather. He sounds like somebody moving a wardrobe.\"")
		4:
			g.say("Every streamer in the canyon falls straight down.\n---\nIt is very quiet. The rock is trembling. Up at the far end, at the foot of the head wall, something made of sticks is starting to rattle.\n---\nFlick: \"It's got nowhere to go. It's leaning on the last one. Ember, it's going to be so CROSS when it gets out.\"")
		3:
			g.say("The Crown opens its throat and the whole canyon goes into it.\n---\nIt goes up, and up, past the swallows, past the green, right to the doorstep in the head wall, where nobody has knocked since before there were maps.\n---\nFlick: \"That's our lift.\"")


func _physics_process(delta: float) -> void:
	_t += delta
	for i in range(1, 4):
		_shut[i] = move_toward(_shut[i], _want_shut(i), delta * 0.9)
	_pose()
	for i2 in 4:
		var s: CPUParticles3D = columns[i2].get_meta("sand")
		var blows: bool = columns[i2].blowing()
		if s.emitting != blows:
			s.emitting = blows
		(socks[i2][1] as ShaderMaterial).set_shader_parameter("blow", columns[i2].strength)
		_droop(i2)
	if plug != null:
		plug.shaking = 1.0 if now == 4 else 0.0
	_hum -= delta
	var ember := get_tree().get_first_node_in_group("player") as EmberPlayer
	if ember == null:
		return
	if _hum <= 0.0 and GameState.message_text == "":
		_hum = 5.5
		var i3: int = now if now < 4 else -1
		if now == 5:
			i3 = int(_t / 5.5) % 4
		if i3 >= 0:
			var d: float = ember.global_position.distance_to(mouths[i3] + Vector3(0, 10, 0))
			if d < 95.0:
				Sfx.play("wisp", lerpf(-12.0, -36.0, d / 95.0), NOTES[i3])
	if now == 3 and not opening and GameState.message_text == "" and ember.is_on_floor() and not ember.frozen:
		var o: Vector3 = ember.global_position
		if o.y > 44.5 and o.y < 49.0 and o.z < L.HEAD_Z - 20.0 and absf(o.x) < 14.0:
			opening = true
			_open_door(ember)


func _pose() -> void:
	for i in range(1, 4):
		var hs: Array = leaves[i]
		for k in hs.size():
			var f: float = smoothstep(0.0, 1.0, clampf(_shut[i] * 1.5 - k * 0.07, 0.0, 1.0))
			(hs[k] as Node3D).rotation = Vector3(lerpf(1.55, 0.0, f), TAU * k / 7.0 + i * 0.7, 0)


## With no wind in it a streamer hangs down its pole.
func _droop(i: int) -> void:
	var e: Array = socks[i]
	var mi: MeshInstance3D = e[0]
	var k: float = columns[i].strength
	var want := Transform3D(Basis(Vector3(0.5, 0, -0.4).normalized(), lerpf(2.25, 0.0, k)), Vector3.ZERO)
	var top: Vector3 = e[2]
	mi.transform = Transform3D(want.basis, top - want.basis * top)


# ---------------------------------------------------------------- the Aerie's door

## Eleven stone feathers shut over an arch, like a wing folded across a face.
func _door() -> void:
	var m: Array = K.mouth("door")
	var p: Vector3 = m[0]
	K.hollow(g, "door", PackedVector3Array([Vector3(0, 0, 0.5), Vector3(0, 0, -3.0), Vector3(0, 0, -7.0), Vector3(0, 0, -11.0)]), [[4.2, 9.2], [3.9, 9.0], [3.4, 8.4], [2.6, 7.0]], "passage", "rock", 0.25)
	# the rock over it is bored like a flute, and there is a broad step up
	var front := WorldProps.body(g, p)
	for h in 9:
		var ha: float = (h - 4.0) * 0.30
		var hp := Vector3(sin(ha) * 8.2, 2.7 + cos(ha) * 9.4, 0)
		var on: Vector3 = L.face(L.HEAD, hp.x, p.y + hp.y, 0.50 if h == 4 else 0.25)[0]
		var hr: float = 0.62 - 0.05 * absf(h - 4.0)
		WorldProps.part(front, WorldProps.ball(), K.mat("dark"), on - p, Vector3(hr, hr, 0.10), Vector3(-0.12, 0, 0))
		WorldProps.part(front, MeshKit.ring(hr + 0.08, hr + 0.08, Vector2(0.42, 0.15), 18, 7), K.mat("carved"), on - p + Vector3(0, 0, 0.02), Vector3.ONE, Vector3(PI * 0.5 - 0.12, 0, 0))
	# what there is to see of the inside: not much, and a long way back a little light that is not daylight
	WorldProps.part(front, MeshKit.round_box(Vector3(9.0, 10.0, 0.2), 0.05), K.mat("dark"), Vector3(0, 4.4, -6.4))
	var far := OmniLight3D.new()
	far.light_color = Color(0.45, 0.75, 1.0)
	far.light_energy = 1.6
	far.omni_range = 7.0
	far.position = Vector3(0, 2.6, -4.6)
	far.distance_fade_enabled = true
	far.distance_fade_begin = 60.0
	front.add_child(far)
	for st in 2:
		K.stand(front, K.weathered(MeshKit.column([[-0.7, 7.6 - st, 4.6 - st], [-0.02 + st * 0.08, 6.4 - st, 3.3 - st], [0.02 + st * 0.08, 6.0 - st, 3.0 - st]], 40), 0.02, p), K.mat("carved"), Vector3(0, 0, 0.6))
	for k in FEATHERS:
		var pv := Node3D.new()
		var a: float = (k - (FEATHERS - 1) * 0.5) / ((FEATHERS - 1) * 0.5) * SPREAD
		pv.position = p + Vector3(0, -0.30, 0.75 + 0.11 * (k % 2) + k * 0.012)
		g.add_child(pv)
		# as long as the arch lets it be, in that direction
		var ln := 2.0
		while ln < 10.0 and cos(a) * ln < L.arch(clampf(sin(a) * ln / 4.2, -1.0, 1.0)) * 9.2 + 0.7 and absf(sin(a) * ln) < 4.7:
			ln += 0.1
		var pts := MeshKit.bezier(Vector3.ZERO, Vector3(0, ln * 0.35, 0.18), Vector3(0, ln * 0.7, 0.12), Vector3(0, ln, -0.15), 10)
		var radii: Array = []
		var fat: float = clampf(ln * 0.155, 0.62, 1.35)
		for q in 11:
			var f: float = q / 10.0
			var tip: float = 1.0 if f < 0.72 else sqrt(maxf(0.0, 1.0 - pow((f - 0.72) / 0.285, 2.0)))
			radii.append(Vector2(lerpf(0.26, fat, smoothstep(0.0, 0.75, f)) * tip + 0.02, 0.12))
		WorldProps.part(pv, MeshKit.tube(pts, radii, 12), K.mat("carved"))
		var quill: Array = []
		var shaft := PackedVector3Array()
		for q2 in 11:
			quill.append(Vector2(lerpf(0.12, 0.03, q2 / 10.0), 0.07))
			shaft.append(pts[q2] + Vector3(0, -0.12, 0.12))
		var dye: String = ["blue", "red", "white"][k % 3]
		WorldProps.part(pv, MeshKit.tube(shaft, quill, 6), K.mat(dye))
		for bar in 6:
			for sx: float in [-1.0, 1.0]:
				var fb: float = 0.34 + bar * 0.09
				var w: float = (radii[int(fb * 10.0)] as Vector2).x
				var z: float = pts[int(fb * 10.0)].z
				WorldProps.part(pv, MeshKit.tube(PackedVector3Array([Vector3(sx * 0.07, ln * fb, z + 0.13), Vector3(sx * w * 0.78, ln * fb + w * 0.42, z + 0.09)]), [Vector2(0.04, 0.03), Vector2(0.015, 0.02)], 5), K.mat(dye))
		WorldProps.bake(pv)
		feathers.append(pv)
	_fan(1.0 if done() else 0.0)
	var b := WorldProps.body(g, p)
	b.set_meta("nobake", true)
	WorldProps.collider(b, Vector3(9.0, 10.0, 1.0), Vector3(0, 4.6, 0.3))
	_door_block = b
	if done():
		b.queue_free()
		return
	var it := WorldProps.plaque(b, Vector3(0, 1.4, 1.5), "Look at the door", "Eleven stone feathers, the longest as long as a boat, folded across an arch like a wing across a face. There is no handle, no keyhole and nobody to ask.\n\nThe rock over it is bored with holes, like a flute.", 3.0)
	it.name = "Look"


const FEATHERS := 11
const SPREAD := 1.42

## Shut (0) they are one wing folded over the arch. Open (1) they have slid apart and stand up either side of it, two wings.
func _fan(k: float) -> void:
	var p: Vector3 = K.mouth("door")[0]
	var half: int = (FEATHERS - 1) / 2
	for i in feathers.size():
		var side: float = float(i - half) / half
		var way: float = 1.0 if i > half else -1.0           # (the middle one goes with the left)
		# the outermost go first, and the rest follow
		var f: float = smoothstep(0.0, 1.0, clampf(k * 1.5 - (1.0 - absf(side)) * 0.5, 0.0, 1.0))
		var open: float = way * lerpf(0.06, 1.28, absf(side))
		feathers[i].rotation.z = -lerpf(side * SPREAD, open, f)
		feathers[i].position.x = p.x + lerpf(0.0, way * 5.6, f)


func _open_door(ember: EmberPlayer) -> void:
	ember.frozen = true
	var cam := Camera3D.new()
	cam.fov = 60.0
	cam.far = 500.0
	g.add_child(cam)
	var p: Vector3 = K.mouth("door")[0]
	cam.look_at_from_position(p + Vector3(5.5, 2.4, 17.0), p + Vector3(0, 4.6, 0))
	cam.make_current()
	for i in 4:
		Sfx.play("bell", -7.0, NOTES[i])
		Sfx.play("wisp", -9.0, NOTES[i])
		await get_tree().create_timer(0.55).timeout
	Sfx.play("stone", -3.0, 0.5)
	var tw := create_tween()
	tw.tween_method(_fan, 0.0, 1.0, 2.6).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(cam, "global_position", p + Vector3(2.5, 3.0, 13.5), 2.8)
	for i2 in 5:
		await get_tree().create_timer(0.5).timeout
		Sfx.play("stone", -9.0, 0.7 + i2 * 0.08)
	if tw.is_running():
		await tw.finished
	GameState.flags["cn_door"] = true
	GameState.flags.erase("cn_held")
	Broken.held = null if Broken.held == kettle else Broken.held
	kettle.enabled = false
	if kettle.on:
		kettle.crumble()
	_door_block.queue_free()
	await get_tree().create_timer(0.5).timeout
	(g.get("rig_camera") as Callable).call()
	cam.queue_free()
	ember.frozen = false
	g.door_open()
	_apply()
	GameState.save_game()
	g.say("Four notes, one on top of another: the Kettle, the Reed, Grandfather, the Crown. The rock over the door plays them back, and the wing unfolds.\n---\nBehind it is a dark place, very tall, with a wind in it that has never been anywhere else.\n---\nDown in the canyon all four mouths have opened at once. Nobody needs to hold anything any more.\n---\nFlick: \"It only wanted to hear the whole tune. ...Your egg's still in that dish, by the way. Hold {egg} and it'll come home.\"" if PhoenixEgg.out(get_tree()) != null else "Four notes, one on top of another. The rock over the door plays them back, and the wing unfolds.\n---\nBehind it is a dark place, very tall, with a wind in it that has never been anywhere else.\n---\nDown in the canyon all four mouths have opened at once. Nobody needs to hold anything any more.\n---\nFlick: \"It only wanted to hear the whole tune.\"")
