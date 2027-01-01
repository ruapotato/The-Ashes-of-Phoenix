class_name GorgeFolk
extends Node3D
## The Trestles, who live under the broken bridge in the pieces that have come off it, and have held up the rest for sixty
## years: Dorrit, who was six the night it fell; Clem, her son, who worries; Bea, his daughter, who doesn't; and Ambrose,
## his brother, who keeps everything anybody has ever dropped off it.
##
## Each of the first three has one line of the raftmen's song (GorgeRiver). Errands: "boats" (Bea's fleet, one in each arm
## the song does not go down) and "sound" (three props to be hit and listened to; one is rotten). And the shame of the
## family, which is that Harriet Trestle built a bridge and it fell down. What really happened is in her room (GorgeCave).

const L := preload("res://scripts/world/gorge_land.gd")
const K := preload("res://scripts/world/gorge_kit.gd")
const C := preload("res://scripts/world/canyon_kit.gd")

const ROTTEN := 2                        # which prop goes "tup"
const DECK := 44.2                       # the underside of what is left of the bridge
const NOTES: Array[float] = [1.0, 1.12, 0.62]
## Dorrit, Clem, Bea, Ambrose. (tools/bake_folk.gd makes their pieces beforehand: made on the spot they cost half a second.)
const LOOKS: Array = [
	{"robe": Color(0.42, 0.20, 0.26), "hair": Color(0.88, 0.87, 0.84), "scale": 0.94, "apron": true},
	{"robe": Color(0.30, 0.36, 0.30), "hair": Color(0.36, 0.28, 0.22), "hat": "cap", "scale": 1.12},
	{"robe": Color(0.76, 0.52, 0.20), "hair": Color(0.40, 0.26, 0.16), "scale": 0.74},
	{"robe": Color(0.28, 0.34, 0.48), "hair": Color(0.46, 0.40, 0.36), "beard": true, "scale": 1.06}]
const BOATS: Array = [["quiet", -80.0, 2.9, "UNSINKABLE"], ["oldman", 7.0, 2.4, "UNSINKABLE II"], ["dark", 105.0, 2.5, "UNSINKABLE III"]]


## A prop: hit it, and it says how it is.
class Prop extends StaticBody3D:
	signal struck

	func take_hit(_from: Node3D, _dmg: int) -> void:
		struck.emit()


var g: Gorge
var dorrit: Villager
var clem: Villager
var bea: Villager
var ambrose: Villager
var props: Array[Prop] = []
var prop_at: Array[Vector3] = []         # where one stands on the catwalk to hit each
var boats: Array[Node3D] = []
var walk: Array[Vector3] = []             # the catwalk: where it leaves the landing, and where it turns
var walk_end := Vector3.ZERO
var _boat_spots: Array[Interactable] = []
var _wedges: Array[Interactable] = []
var _cheered := false
var _t := 0.0


func _init(gorge: Gorge) -> void:
	g = gorge
	name = "GorgeFolk"
	_stubs()
	_props()
	_catwalk()
	_arch_house()
	_drum_house()
	_workshop()
	_yard()
	_people()
	_fleet()


func at(u: float, z: float) -> Vector3:
	return L.ground(u, z)


func work(p: Vector3, r: float) -> void:
	g.works.append([p, r])


# ---------------------------------------------------------------- what is left of the bridge

func _stubs() -> void:
	var z := 45.0
	var c: float = L.centre(z)
	for side: int in [L.WEST, L.EAST]:
		var sg: float = -1.0 if side == L.WEST else 1.0
		var from: float = L.wall_u(side, z, DECK) + 1.5
		var to: float = 5.2
		var b := WorldProps.body(g, Vector3(c, DECK, z))
		# two long bearers, joists, and planks along them, the last few going their own way
		for dz: float in [-1.35, 1.35]:
			K.pole(b, Vector3(sg * from, 0.0, dz), Vector3(sg * (to + 0.7 + dz * 0.2), -0.05, dz), 0.20, "prop")
		var n: int = int((from - to) / 0.42)
		for k in n:
			var u: float = lerpf(to, from, (k + 0.5) / n)
			var droop: float = -0.55 * pow(maxf(0.0, 1.0 - k / 2.5), 2.0)
			K.plank(b, Vector3(sg * u, 0.26 + droop, -1.7 + 0.1 * sin(k * 2.0)), Vector3(sg * u, 0.26 + droop * 0.4, 1.7 + 0.1 * sin(k * 3.0)), 0.36, 0.09, "grey_plank" if k % 3 else "plank")
			if k % 4 == 2:
				K.pole(b, Vector3(sg * u, 0.1, -1.6), Vector3(sg * u, 1.35, -1.65), 0.07)
				K.pole(b, Vector3(sg * u, 0.1, 1.6), Vector3(sg * u, 1.35, 1.65), 0.07)
		for dz2: float in [-1.65, 1.65]:
			C.rope(b, Vector3(sg * from, 1.25, dz2), Vector3(sg * (to + 0.5), 1.0, dz2), 0.25, 0.035)
		# struts back to the wall, and everything that has been hung from it since
		for dz3: float in [-1.2, 1.2]:
			var y: float = DECK - 5.0
			K.pole(b, Vector3(sg * (L.wall_u(side, z + dz3, y) + 0.4), y - DECK, dz3), Vector3(sg * (to + 2.6), -0.1, dz3), 0.15)
		for e: Array in [[1.2, 3.8, -1.1], [2.8, 6.0, 1.3], [4.4, 2.6, -0.4]]:
			var p := Vector3(sg * (to + float(e[0])), -0.1, e[2])
			WorldProps.part(b, MeshKit.tube(PackedVector3Array([p, p + Vector3(0.05, -float(e[1]) * 0.5, 0), p - Vector3(0, float(e[1]), 0)]), [0.03, 0.03, 0.025], 5), WorldProps.mat("rope"))
			WorldProps.part(b, WorldProps.mesh("gg_pot", func() -> Mesh: return C.lathe([[0.0, 0.02], [0.0, 0.15], [0.24, 0.19], [0.26, 0.19], [0.24, 0.17], [0.05, 0.13], [0.05, 0.02]], 12)), K.mat("red" if e[0] < 2.0 else "blue"), p - Vector3(0, float(e[1]) + 0.24, 0))


# ---------------------------------------------------------------- the props

func prop_line(i: int) -> Array:
	var foot: Vector3 = at(-18.2, 40.5 + i * 6.0)
	return [foot - Vector3(0, 0.6, 0), Vector3(L.centre(45.0) - 8.2 + 0.3 * i, DECK - 0.1, 44.0 + i * 1.0)]


func on_prop(i: int, y: float) -> Vector3:
	var e: Array = prop_line(i)
	return _bent(i, (y - (e[0] as Vector3).y) / ((e[1] as Vector3).y - (e[0] as Vector3).y))


## Nothing this long is straight.
func _bent(i: int, f: float) -> Vector3:
	var e: Array = prop_line(i)
	return (e[0] as Vector3).lerp(e[1], f) + Vector3(0.10 * sin(f * 7.0 + i), 0, 0.10 * cos(f * 6.0 + i * 2.0)) * sin(f * PI)


func _props() -> void:
	for i in 3:
		var e: Array = prop_line(i)
		var p := Prop.new()
		p.set_meta("nobake", true)
		g.add_child(p)
		props.append(p)
		var a: Vector3 = e[0]
		var b: Vector3 = e[1]
		var pts := PackedVector3Array()
		var fat: Array = []
		for k in 13:
			var f: float = k / 12.0
			pts.append(_bent(i, f))
			fat.append(lerpf(0.42, 0.24, f))
		WorldProps.part(p, MeshKit.tube(pts, fat, 11), K.mat("prop"))
		Outdoor.limb_collider(p, a, b, 0.40)
		# scarfed, lashed, patched and painted
		var way: Vector3 = (b - a).normalized()
		for k2 in 6:
			var y: float = a.y + 3.0 + k2 * 6.2 + i
			var q: Vector3 = on_prop(i, y)
			var r: float = lerpf(0.42, 0.24, (y - a.y) / (b.y - a.y))
			for m in 3:
				K.lashing(p, q + way * m * 0.16, way, r)
		var band: Vector3 = on_prop(i, 16.4)
		var girth: float = lerpf(0.42, 0.24, (16.4 - a.y) / (b.y - a.y)) + 0.022
		var ring := WorldProps.part(p, MeshKit.column([[-0.24, girth, girth], [-0.22, girth + 0.012, girth + 0.012], [0.22, girth + 0.008, girth + 0.008], [0.24, girth, girth]], 16), K.mat(["red", "cream", "blue"][i]), band)
		ring.quaternion = Quaternion(Vector3.UP, way)
		WorldProps.box(p, Vector3(1.5, 0.5, 1.4), a + Vector3(0.05, 0.62, 0), K.mat("old"), Vector3.ZERO, true, 0.08)
		work(a, 1.6)
		var id: int = i
		p.struck.connect(func() -> void: _tapped(id))


func _catwalk() -> void:
	var f: Transform3D = L.frame("stair_w")
	var y := 14.0
	var a: Vector3 = f * Vector3(-1.8, 0, 3.4)
	var land: float = L.ledge_u(L.WEST, 34.0, y) - 4.0
	a = Vector3(L.centre(34.4) - land - 0.1, y - 0.02, 34.4)
	var p0: Vector3 = on_prop(0, 15.0)
	var b := Vector3(p0.x + 1.35, 14.5, p0.z - 1.2)
	var p2: Vector3 = on_prop(2, 15.8)
	var c := Vector3(p2.x + 1.35, 15.3, p2.z + 1.0)
	walk = [a, b]
	C.bridge(g, a, b, 0.1)
	C.bridge(g, b, c, 0.1)
	var end: Vector3 = c + Vector3(0.3, 0.0, 1.7)
	var hold := WorldProps.body(g, Vector3.ZERO)
	# a platform at the far end, big enough to stand and look at what you have to look after
	for k in 9:
		K.plank(hold, end + Vector3(-1.5, -0.05, -1.75 + k * 0.42), end + Vector3(1.5, -0.05, -1.75 + k * 0.42), 0.38, 0.08, "plank" if k % 3 else "grey_plank")
	WorldProps.collider(hold, Vector3(3.1, 0.12, 3.8), end + Vector3(0, -0.07, 0))
	for dz: float in [-1.5, 1.5]:
		K.pole(hold, end + Vector3(-1.6, -0.18, dz), end + Vector3(1.6, -0.18, dz), 0.10)
	for q: Vector3 in [Vector3(-1.45, 0, 1.75), Vector3(-1.45, 0, -0.2), Vector3(1.45, 0, 1.75)]:
		K.pole(hold, end + q - Vector3(0, 0.3, 0), end + q + Vector3(0, 1.05, 0), 0.05)
	C.rope(hold, end + Vector3(-1.45, 0.95, -0.2), end + Vector3(-1.45, 0.95, 1.75), 0.1)
	C.rope(hold, end + Vector3(-1.45, 0.95, 1.75), end + Vector3(1.45, 0.95, 1.75), 0.12)
	WorldProps.collider(hold, Vector3(0.1, 1.0, 2.0), end + Vector3(-1.45, 0.5, 0.8))
	WorldProps.collider(hold, Vector3(3.0, 1.0, 0.1), end + Vector3(0, 0.5, 1.75))
	# hung from the stub, on ropes
	for q2: Array in [[b, 0], [b.lerp(c, 0.5), 1], [c, 2], [end + Vector3(1.4, 0, 1.6), 2]]:
		var w: Vector3 = q2[0]
		for sx: float in [-0.9, 0.9]:
			if int(q2[1]) == 2 and sx < 0.0 and w != c:
				continue
			WorldProps.part(hold, MeshKit.tube(PackedVector3Array([w + Vector3(sx, 0.0, 0), Vector3(L.centre(45.0) - 7.6 + sx, DECK, 44.0 + int(q2[1]))]), [0.022, 0.022], 4), WorldProps.mat("rope"))
	walk_end = end
	for i in 3:
		var q3: Vector3 = on_prop(i, 15.4)
		prop_at.append(Vector3(q3.x + 1.25, lerpf(b.y, c.y, clampf((q3.z - b.z) / (c.z - b.z), 0.0, 1.0)) + 0.1, q3.z))
		var id: int = i
		var it := Interactable.new("Set the wedge here", 1.7, func() -> void: _wedge(id))
		it.position = Vector3(q3.x + 0.6, 15.9, q3.z)
		it.enabled = false
		g.add_child(it)
		_wedges.append(it)
	g.surface_zones.append([Vector2((b.x + c.x) * 0.5, (b.z + c.z) * 0.5), 12.0, "wood", 14.9])
	WorldProps.plaque(g, end + Vector3(-1.2, 0.9, 1.4), "Look out", func() -> String:
		return "You can see the pool and the river from here. Above you is the broken end of the bridge.\n---\nFlick: \"%s\"" % ("You can see it from here! Somebody cut it with an axe, forty times!" if GameState.flag("gg_truth") else "That's a really straight edge, for something that broke."), 1.6)


func _tapped(i: int) -> void:
	Sfx.play("bell" if i != ROTTEN or GameState.quest("sound") == 2 else "block", -7.0, NOTES[i] if GameState.quest("sound") != 2 else [1.0, 1.12, 1.25][i])
	if GameState.quest("sound") == 2:
		GameState.toast("Tonnnnng")
		return
	GameState.toast("Tup." if i == ROTTEN else "Tonnnnng")
	if GameState.quest("sound") != 1 or GameState.flag("gg_prop%d" % i):
		return
	GameState.flags["gg_prop%d" % i] = true
	if _heard() == 3 and not GameState.flag("gg_wedge"):
		g.say("Flick: \"Two of them went tonng, and one went TUP. That one sounded different!\"")


func _heard() -> int:
	var n := 0
	for i in 3:
		n += 1 if GameState.flag("gg_prop%d" % i) else 0
	return n


func _wedge(i: int) -> void:
	if i != ROTTEN:
		Sfx.play("bell", -7.0, NOTES[i])
		g.say("There is no gap under this post for the wedge. You knock on it, and it makes a clear sound.\n\nThis post is fine.")
		return
	GameState.flags["gg_wedged"] = true
	for w in _wedges:
		w.enabled = false
	_show_wedge()
	Sfx.play("block", -3.0, 0.7)
	g.say("The wood is soft here, and there is a big gap under the post. You push the wedge in, and then you hit it with your sword until it is tight.\n\nSomething creaks, high up in the dark. Then you knock on the post again, and it rings.\n---\nFlick: \"Tonnng! Now it sounds just like the others!\"")
	GameState.save_game()


func _show_wedge() -> void:
	var p: Vector3 = on_prop(ROTTEN, 15.7)
	for k in 2:
		WorldProps.part(self, WorldProps.mesh("gg_wedge", func() -> Mesh: return MeshKit.tube(PackedVector3Array([Vector3.ZERO, Vector3(0.38, 0.03, 0), Vector3(0.52, 0.04, 0)]), [Vector2(0.03, 0.09), Vector2(0.10, 0.11), Vector2(0.11, 0.115)], 6, Vector3.UP)), K.mat("red"), p + Vector3(0.22, 0.16 * k, 0.05), Vector3.ONE, Vector3(0, 0.3 - 0.5 * k, 0.12))


# ---------------------------------------------------------------- where they live

func _window(b: Node3D, p: Vector3, r: float, yaw: float) -> void:
	WorldProps.part(b, WorldProps.ball(), K.mat("warm"), p, Vector3(r, r, 0.06), Vector3(0, yaw, 0))
	WorldProps.part(b, MeshKit.ring(r + 0.03, r + 0.03, Vector2(0.06, 0.07), 18, 6), K.mat("prop"), p, Vector3.ONE, Vector3(PI * 0.5, yaw, 0))
	for a: float in [0.0, PI * 0.5]:
		var d: Vector3 = Basis(Vector3.UP, yaw) * Vector3(cos(a), sin(a), 0) * r
		WorldProps.part(b, MeshKit.tube(PackedVector3Array([p - d + Basis(Vector3.UP, yaw).z * 0.07, p + d + Basis(Vector3.UP, yaw).z * 0.07]), [0.022, 0.022], 5), K.mat("prop"))


## A round-topped door of three planks, `at` the middle of its sill, facing +z.
func _door(b: Node3D, p: Vector3, col: String) -> void:
	for k in 5:
		var x: float = (k - 2) * 0.24
		var h: float = 1.72 + 0.42 * sqrt(1.0 - pow(absf(x) / 0.62, 2.0))
		WorldProps.part(b, MeshKit.round_box(Vector3(0.23, h, 0.09), 0.025, 0.02, 60 + k), K.mat(col), p + Vector3(x, h * 0.5, 0))
	var pts := PackedVector3Array([p + Vector3(-0.72, 0, 0.02)])
	for k2 in 11:
		var a: float = PI * k2 / 10.0
		pts.append(p + Vector3(-cos(a) * 0.72, 1.69 + sin(a) * 0.54, 0.02))
	pts.append(p + Vector3(0.72, 0, 0.02))
	WorldProps.part(b, MeshKit.tube(pts, pts_fat(pts.size(), 0.085), 8), K.mat("prop"))
	for y: float in [0.45, 1.50]:
		WorldProps.box(b, Vector3(1.05, 0.08, 0.03), p + Vector3(0, y, 0.065), K.mat("rust"), Vector3.ZERO, false, 0.01)
	WorldProps.part(b, WorldProps.ball(), K.mat("bronze"), p + Vector3(0.40, 0.95, 0.08), Vector3.ONE * 0.055)
	WorldProps.box(b, Vector3(1.6, 0.16, 0.62), p + Vector3(0, -0.02, 0.34), K.mat("old"), Vector3.ZERO, true, 0.05)


static func pts_fat(n: int, r: float) -> Array:
	var out: Array = []
	for i in n:
		out.append(r)
	return out


func _chimney(b: Node3D, p: Vector3, tall: float) -> void:
	WorldProps.part(b, MeshKit.tube(PackedVector3Array([p, p + Vector3(0, tall * 0.55, 0), p + Vector3(0.10, tall * 0.62, 0), p + Vector3(0.13, tall, 0)]), [0.13, 0.13, 0.13, 0.125], 10), K.mat("rust"))
	WorldProps.part(b, MeshKit.column([[0.0, 0.24, 0.24], [0.05, 0.24, 0.24], [0.20, 0.03, 0.03]], 12), K.mat("rust"), p + Vector3(0.13, tall + 0.10, 0))
	var s: CPUParticles3D = K.mist(Color(0.70, 0.75, 0.74, 0.30), 14, 0.9, 0.75, 4.5)
	s.spread = 10.0
	s.gravity = Vector3(0.10, 0.06, 0)
	s.position = p + Vector3(0.13, tall + 0.3, 0)
	s.emitting = false
	s.visibility_range_end = 60.0
	g.start_later.append(s)
	b.add_child(s)


## A piece of the first bridge that came down on its feet: an arch of cut stone, walled up at both ends and moved into.
func _arch_house() -> void:
	var p: Vector3 = at(-16.2, 37.0)
	var b := WorldProps.body(g, p - Vector3(0, 0.25, 0), PI * 0.5 + 0.12)
	K.voussoirs(b, 2.75, 1.05, 4.2, 0.05, PI - 0.05, 3)
	# the piece it was joined to, still trying to go on
	for e: Array in [[Vector3(-4.4, 1.9, 0.2), 0.5, 0], [Vector3(-5.0, 0.55, -0.4), 0.2, 1], [Vector3(4.5, 0.5, 0.6), -0.3, 2]]:
		WorldProps.box(b, Vector3(1.25, 1.05, 2.6 - 0.4 * int(e[2])), e[0], K.mat("old"), Vector3(0.05, 0.2 * int(e[2]), e[1]), true, 0.12)
	for end: float in [1.0, -1.0]:
		# rubble wall, set back under the arch
		var sh := KeepKit.Sheet.new()
		for k in 18:
			var a0: float = PI * k / 18.0
			var a1: float = PI * (k + 1) / 18.0
			var r := 2.82
			sh.quad(Vector3(-cos(a0) * r, 0, end * 1.55), Vector3(-cos(a1) * r, 0, end * 1.55), Vector3(-cos(a1) * r, sin(a1) * r, end * 1.55), Vector3(-cos(a0) * r, sin(a0) * r, end * 1.55), Vector3(0, 0, end), Vector3(0, 0, end), Vector2.ZERO, Vector2.ONE)
		WorldProps.part(b, sh.mesh(), K.mat("wall_old"))
	WorldProps.collider(b, Vector3(5.2, 2.6, 3.3), Vector3(0, 1.3, 0))
	_door(b, Vector3(-0.55, 0.24, 1.66), "red")
	_window(b, Vector3(1.25, 1.35, 1.60), 0.42, 0.0)
	_window(b, Vector3(0.15, 2.38, 1.60), 0.20, 0.0)
	_chimney(b, Vector3(1.6, 3.2, -0.8), 1.9)
	# a balcony on top, a box of herbs, a boot
	for k3 in 7:
		K.plank(b, Vector3(-1.5 + k3 * 0.42, 3.98 - 0.05 * absf(k3 - 3.0), -1.9), Vector3(-1.5 + k3 * 0.42, 3.98 - 0.05 * absf(k3 - 3.0), 2.1), 0.36, 0.07, "plank" if k3 % 3 else "grey_plank")
	WorldProps.box(b, Vector3(1.1, 0.26, 0.34), Vector3(1.25, 0.78, 1.86), K.mat("plank"), Vector3.ZERO, false, 0.03)
	var herbs: Array = []
	for k4 in 7:
		herbs.append(b.transform * Transform3D(Basis(Vector3.UP, k4 * 2.0).scaled(Vector3.ONE * 0.42), Vector3(0.85 + k4 * 0.135, 0.88, 1.86)))
	g.batch(K.spire(0), K.mat("petal_white"), herbs, 45.0)
	K.lamp(g, b.transform * Vector3(-1.75, 2.75, 2.35), 0.35)
	WorldProps.part(b, MeshKit.tube(PackedVector3Array([Vector3(-1.75, 2.9, 1.7), Vector3(-1.75, 2.85, 2.4)]), [0.03, 0.025], 5), K.mat("rust"))
	work(p, 5.0)


## A pier of the same bridge, on its side: a drum of stone with a door in the end of it. Ambrose has all of it.
func _drum_house() -> void:
	var p: Vector3 = at(-15.6, 51.0)
	var yaw: float = PI * 0.5 + 0.42
	var b := WorldProps.body(g, p + Vector3(0, 1.35, 0), yaw)
	var pts := PackedVector3Array()
	var fat: Array = []
	for k in 12:
		var f: float = k / 11.0
		pts.append(Vector3(0, 0.05 * sin(f * 3.0), lerpf(-3.3, 2.5, f)))
		fat.append(Vector2(2.0, 1.85) * (1.0 + 0.05 * sin(f * 9.0)) * (0.80 if k == 0 else 1.0))
	C.stand(b, C.weathered(MeshKit.tube(pts, fat, 28), 0.10, p, 1.4), K.mat("wall_old"))
	# the courses it was built in stand out as hoops, and one is loose
	for z: float in [-2.2, -0.6, 1.0, 2.35]:
		WorldProps.part(b, MeshKit.ring(1.93, 2.07, Vector2(0.16, 0.20), 30, 7), K.mat("old"), Vector3(0, 0, z), Vector3.ONE, Vector3(PI * 0.5, 0, 0.03 * z))
	WorldProps.part(b, MeshKit.column([[0.0, 1.78, 1.65], [0.05, 1.76, 1.63]], 28), K.mat("wall_old"), Vector3(0, 0, 2.50), Vector3.ONE, Vector3(PI * 0.5, 0, 0))
	_door(b, Vector3(0.1, -1.28, 2.62), "blue")
	_window(b, Vector3(-1.05, 0.10, 2.58), 0.27, 0.0)
	_window(b, Vector3(1.98, 0.35, 0.2), 0.34, PI * 0.5)
	_chimney(b, Vector3(-0.5, 1.75, -1.6), 1.6)
	# a board over the door, and the overflow
	WorldProps.box(b, Vector3(2.2, 0.42, 0.07), Vector3(0.1, 1.18, 2.72), K.mat("cream"), Vector3(0, 0, 0.03), false, 0.02)
	for k2 in 8:
		WorldProps.part(b, WorldProps.mesh("gg_letters%d" % (k2 % 3), func() -> Mesh: return MeshKit.round_box(Vector3([0.16, 0.10, 0.21][k2 % 3], 0.035, 0.01), 0.004)), K.mat("dark"), Vector3(-0.72 + k2 * 0.235, 1.18 + 0.03 * (k2 * 0.235 - 0.7), 2.765), Vector3(1.1, 2.4, 1.0), Vector3(0, 0, 0.03))
	var s: Vector3 = b.transform * Vector3(2.9, 0, 2.6)
	var rack := WorldProps.body(g, L.ground(s.x - L.centre(s.z), s.z), yaw - 0.5)
	for y: float in [0.45, 1.0, 1.55]:
		K.plank(rack, Vector3(-1.1, y, 0), Vector3(1.1, y, 0), 0.42, 0.05)
	for x: float in [-1.0, 1.0]:
		K.pole(rack, Vector3(x, -0.3, 0), Vector3(x * 1.03, 1.85, 0), 0.055)
	WorldProps.collider(rack, Vector3(2.3, 1.8, 0.45), Vector3(0, 0.9, 0))
	# boots, mostly
	var boot: Mesh = WorldProps.mesh("gg_boot", func() -> Mesh:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		WorldProps.append(st, MeshKit.tube(PackedVector3Array([Vector3(0, 0.05, 0), Vector3(0, 0.16, 0), Vector3(0, 0.30, -0.01), Vector3(0, 0.33, -0.01)]), [Vector2(0.055, 0.075), Vector2(0.05, 0.06), Vector2(0.065, 0.07), Vector2(0.07, 0.075)], 10), 0, Transform3D.IDENTITY)
		WorldProps.append(st, MeshKit.tube(PackedVector3Array([Vector3(0, 0.05, -0.07), Vector3(0, 0.055, 0.05), Vector3(0, 0.05, 0.15), Vector3(0, 0.04, 0.20)]), [0.05, 0.06, 0.055, 0.02], 10), 0, Transform3D.IDENTITY)
		return st.commit())
	for k3 in 9:
		WorldProps.part(rack, boot, [K.mat("trunk"), K.mat("rust"), K.mat("prop"), K.mat("blue")][(k3 * 3) % 4], Vector3(-0.88 + (k3 % 5) * 0.42 + 0.1 * (k3 / 5), [0.475, 1.025][k3 / 5], 0.02), Vector3.ONE * (0.85 + 0.25 * absf(sin(k3 * 2.0))), Vector3(0, 0.4 * sin(k3 * 2.0), 0))
	WorldProps.part(rack, WorldProps.mesh("gg_horn", func() -> Mesh: return C.lathe([[0.0, 0.20], [0.03, 0.17], [0.12, 0.09], [0.28, 0.045], [0.75, 0.022], [0.78, 0.035]], 14)), K.mat("bronze"), Vector3(-0.75, 1.78, 0.04), Vector3.ONE, Vector3(0.1, 0, -PI * 0.5 + 0.12))
	WorldProps.part(rack, WorldProps.mesh("gg_pot", func() -> Mesh: return C.lathe([[0.0, 0.02], [0.0, 0.15], [0.24, 0.19], [0.26, 0.19], [0.24, 0.17], [0.05, 0.13], [0.05, 0.02]], 12)), K.mat("cream"), Vector3(0.62, 1.58, 0))
	WorldProps.part(rack, MeshKit.column([[0.0, 0.26, 0.26], [0.04, 0.15, 0.15], [0.20, 0.12, 0.12], [0.24, 0.02, 0.02]], 14), WorldProps.mat("hay"), Vector3(0.95, 1.05, 0.03))
	WorldProps.plaque(rack, Vector3(0, 0.95, 0.4), "Look along the shelves", "LOST AND FOUND. Everything has a neat label on it.\n\nLEFT BOOT. LEFT BOOT. LEFT BOOT, WET. TROMBONE. HAT. WEDDING RING. FISH. DOOR. SOMEBODY'S LUNCH, PLEASE DO NOT OPEN.\n---\nFlick: \"Why are they all left boots?\"", 2.2)
	K.lamp(g, b.transform * Vector3(1.35, 1.0, 3.1), 0.3)
	work(p, 4.6)
	work(s, 1.6)


## The last of the timber deck to come down, propped up where it landed.
func _workshop() -> void:
	var p: Vector3 = at(-15.0, 28.6)
	var b := WorldProps.body(g, p, PI * 0.5 - 0.10)
	for x: float in [-2.6, 2.6]:
		for z: float in [-1.7, 1.7]:
			var h: float = 2.35 if z > 0.0 else 3.1
			K.pole(b, Vector3(x * 1.05, -0.5, z * 1.05), Vector3(x, h, z), 0.11, "prop", true)
	for z2: float in [-1.7, 1.7]:
		var h2: float = 2.42 if z2 > 0.0 else 3.17
		K.pole(b, Vector3(-3.2, h2, z2), Vector3(3.2, h2 + 0.05, z2), 0.12)
	for k in 15:
		var x2: float = -3.1 + k * 0.443
		if k == 11:
			continue
		K.plank(b, Vector3(x2, 3.38 + 0.02 * sin(k * 3.0), -2.5), Vector3(x2, 2.42 + 0.03 * sin(k * 2.0), 2.4), 0.41, 0.07, "grey_plank" if k % 4 else "plank")
	WorldProps.collider(b, Vector3(6.6, 0.12, 5.1), Vector3(0, 2.92, 0), Vector3(0.19, 0, 0))
	# bench, vice, mallets by size, pots of the same red
	WorldProps.box(b, Vector3(3.4, 0.12, 0.85), Vector3(-0.6, 0.86, -1.1), K.mat("plank"), Vector3.ZERO, false, 0.03)
	for x3: float in [-2.1, 0.9]:
		WorldProps.box(b, Vector3(0.16, 0.86, 0.7), Vector3(x3, 0.42, -1.1), K.mat("prop"), Vector3.ZERO, false, 0.03)
	WorldProps.collider(b, Vector3(3.4, 0.95, 0.85), Vector3(-0.6, 0.47, -1.1))
	for k2 in 5:
		var s: float = 0.55 + 0.17 * k2
		var m := Vector3(-1.95 + k2 * 0.62, 2.35, -1.62)
		WorldProps.part(b, MeshKit.tube(PackedVector3Array([m, m - Vector3(0, 0.62 * s, 0)]), [0.025 * s + 0.01, 0.03 * s + 0.01], 6), K.mat("plank"))
		WorldProps.part(b, MeshKit.round_box(Vector3(0.34, 0.20, 0.20) * s, 0.03), K.mat("prop"), m - Vector3(0, 0.70 * s, 0))
	K.pole(b, Vector3(-2.6, 2.40, -1.66), Vector3(1.4, 2.40, -1.66), 0.04)
	for k3 in 4:               # (the sword breaks each)
		var pot := Breakable.stand(b, Vector3(-1.9 + k3 * 0.55, 0.92, -1.05 + 0.1 * sin(k3 * 2.0)), k3 * 1.3, "pot", Vector3(0.38, 0.26, 0.38))
		WorldProps.part(pot, WorldProps.mesh("gg_pot", func() -> Mesh: return C.lathe([[0.0, 0.02], [0.0, 0.15], [0.24, 0.19], [0.26, 0.19], [0.24, 0.17], [0.05, 0.13], [0.05, 0.02]], 12)), K.mat(["red", "red", "cream", "red"][k3]))
		WorldProps.cyl(pot, 0.18, 0.26)
	# spare planks, sorted by how sorry they are
	for k4 in 9:
		K.plank(b, Vector3(1.7 + (k4 % 3) * 0.36, 0.06 + (k4 / 3) * 0.10, -1.9 + 0.1 * sin(k4)), Vector3(1.75 + (k4 % 3) * 0.36, 0.06 + (k4 / 3) * 0.10, 1.2 + 0.2 * sin(k4 * 2.0)), 0.32, 0.08, "grey_plank" if k4 % 2 else "plank")
	WorldProps.collider(b, Vector3(1.2, 0.36, 3.2), Vector3(2.1, 0.17, -0.3))
	K.lamp(g, b.transform * Vector3(0.6, 2.62, 1.3), 0.3)
	work(p, 4.8)


## The middle of things: a fire, benches, washing, and the notice.
func _yard() -> void:
	var c: Vector3 = at(-12.4, 44.2)
	WorldProps.campfire(g, c.x, c.z)
	WorldProps.bench(g, at(-14.6, 44.8).x, 44.8, PI * 0.5)
	WorldProps.bench(g, at(-12.9, 42.0).x, 42.0, 0.2)
	work(c, 3.4)
	var a: Vector3 = at(-13.0, 54.9)
	var b: Vector3 = at(-18.6, 57.0)
	WorldProps.laundry(g, Vector2(a.x, a.z), Vector2(b.x, b.z))
	work((a + b) * 0.5, 3.2)
	var s: Vector3 = at(-10.8, 40.3)
	var n := WorldProps.body(g, s, PI * 0.5 - 0.25)
	for x: float in [-1.15, 1.15]:
		K.pole(n, Vector3(x, -0.5, 0), Vector3(x * 1.02, 2.35, 0), 0.08, "prop", true)
	var old := Node3D.new()
	old.set_meta("nobake", true)
	n.add_child(old)
	for k in 3:
		WorldProps.part(old, WorldProps.mesh("gg_notice%d" % k, func() -> Mesh: return MeshKit.round_box(Vector3(2.62 - 0.06 * k, 0.345, 0.055), 0.02, 0.02, 14 + k)), K.mat("cream"), Vector3(0.02 * k, 1.0 + k * 0.36, 0.08), Vector3.ONE, Vector3(0, 0, 0.012 * (k - 1)))
	for r in 3:
		for k2 in 9:
			if (r * 9 + k2) % 7 == 6:
				continue
			WorldProps.part(old, WorldProps.mesh("gg_letters%d" % ((k2 + r) % 3), func() -> Mesh: return MeshKit.round_box(Vector3([0.16, 0.10, 0.21][(k2 + r) % 3], 0.035, 0.01), 0.004)), K.mat("red" if r == 1 and k2 > 4 else "dark"), Vector3(-1.0 + k2 * 0.25, 1.0 + (2 - r) * 0.36, 0.115), Vector3(1.0, 3.0, 1.0))
	WorldProps.plaque(n, Vector3(0, 1.1, 0.4), "Read the notice", func() -> String:
		if GameState.flag("gg_told"):
			return "The paint is still wet.\n\nTHIS BRIDGE DID NOT FALL.\nHARRIET TRESTLE BUILT IT, AND SHE CUT IT DOWN TO KEEP US SAFE."
		return "THE LOW BRIDGE\n\nBridge down. Awaiting repairs.\n- the Trestles", 2.4)
	work(s, 1.8)
	WorldProps.crates(g, at(-11.4, 26.6).x, 26.6, 3)
	WorldProps.barrel(g, at(-12.2, 32.6).x, 32.6)
	WorldProps.barrel(g, at(-11.7, 33.4).x, 33.4)
	work(at(-11.4, 26.6), 1.3)
	work(at(-12.0, 33.0), 1.2)
	# a landing for boats, of a sort
	var dock := WorldProps.body(g, Vector3.ZERO)
	var d0: Vector3 = at(-9.6, 36.4)
	var lv: float = L.level(d0.x, d0.z)
	for k3 in 8:
		K.plank(dock, Vector3(d0.x + k3 * 0.40, lv + 0.36, 35.5), Vector3(d0.x + k3 * 0.40, lv + 0.36, 37.3 + 0.1 * sin(k3 * 2.0)), 0.37, 0.07, "plank" if k3 % 3 else "grey_plank")
	WorldProps.collider(dock, Vector3(3.3, 0.10, 1.9), Vector3(d0.x + 1.4, lv + 0.34, 36.4))
	WorldProps.collider(dock, Vector3(1.6, 0.10, 1.9), Vector3(d0.x - 0.95, lv + 0.18, 36.4), Vector3(0, 0, 0.24))
	for q: Vector3 in [Vector3(1.0, 0, 35.6), Vector3(2.9, 0, 35.6), Vector3(1.0, 0, 37.2), Vector3(2.9, 0, 37.2)]:
		K.pole(dock, Vector3(d0.x + q.x, L.height(d0.x + q.x, q.z) - 0.4, q.z), Vector3(d0.x + q.x, lv + (0.9 if q.x > 2.0 else 0.4), q.z), 0.085)
	work(d0, 2.2)
	g.surface_zones.append([Vector2(d0.x + 1.4, 36.4), 1.9, "wood", lv + 0.36])


# ---------------------------------------------------------------- who says what

func _put(v: Villager, u: float, z: float, yaw: float) -> Villager:
	v.position = at(u, z)
	v.rotation.y = yaw
	g.add_child(v)
	work(v.position, 1.0)
	return v


func _people() -> void:
	dorrit = _put(Villager.new(LOOKS[0], [""]), -12.9, 45.9, 1.4)
	clem = _put(Villager.new(LOOKS[1], [""]), -12.2, 30.8, 1.2)
	bea = _put(Villager.new(LOOKS[2], [""]), -10.7, 37.6, 1.5)
	ambrose = _put(Villager.new(LOOKS[3], [""]), -11.9, 49.6, 1.7)
	# (an errand that has already said its piece answers with a blank)
	dorrit.lead = _dorrit
	clem.lead = _clem
	bea.lead = _bea
	ambrose.lead = _ambrose
	ambrose.trader = "ambrose"


func _verse(who: String) -> void:
	GameState.flags["gg_verse_" + who] = true


func _dorrit() -> String:
	if GameState.flag("gg_told") or GameState.flag("gg_verse_dorrit") and not GameState.flag("gg_truth"):
		var after: String = AfterWords.once(dorrit, "Dorrit")
		if after != "":
			return after
	if GameState.flag("gg_told"):
		return "Dorrit: \"Forty strokes. She must have used the good axe.\"\n\nShe looks up at the end of the bridge for a while.\n\nDorrit: \"I don't think we should build the middle part again. She had a good reason.\""
	if GameState.flag("gg_truth"):
		_tell()
		return " "
	if not GameState.flag("gg_verse_dorrit"):
		_verse("dorrit")
		g.say("Dorrit: \"You came all the way down here? You're soaking wet! Come and sit by the fire.\"\n---\nDorrit: \"I'm Dorrit Trestle. My mother built that bridge. I was six years old on the night it fell. We've looked after the rest of it ever since.\"\n---\nDorrit: \"Do you want to hear the old river song? Each of us knows one line. This is mine, and it comes first:\n\n   Down from the Head with the load on your knee,\n   where the water shouts LOUDEST, that's the way for me.\"\n---\nDorrit: \"Clem has the next line. Go and ask him.\"")
		return " "
	if GameState.flag("gg_middle"):
		return "Dorrit: \"That huge animal in the pool has our bridge on its back!\"\n\nShe counts the boards.\n\nDorrit: \"That's the middle part! We've been looking for it for sixty years!\""
	if GameState.flag("gg_wicket"):
		return "Dorrit: \"The Wicket is open? My mother's workshop is in there. She closed it herself, after that night. She never talked about it. She only ever said that she was sorry about the bridge.\"\n\nShe looks down at her hands.\n\nDorrit: \"So we've all been sorry about the bridge ever since.\""
	return "Dorrit: \"Where the water shouts LOUDEST, that's the way for me. That's my line of the song.\""


## What she has come to say.
func _tell() -> void:
	GameState.flags["gg_told"] = true
	g.say("You tell them about the light, the grey footprints, the forty strokes, and the girl with the other axe. Nobody interrupts you. Clem and Ambrose come closer to listen.\n---\nDorrit: \"So it didn't fall.\"\n\nYou shake your head.\n\nDorrit: \"She CUT it down herself.\"\n\nYou nod.\n---\nClem: \"I've been saying sorry to people about that bridge for sixty years!\"\n---\nDorrit: \"Did she say what was coming across?\"\n\nYou tell her that it was tall.\n\nDorrit is quiet for a while. Then she gets up, takes down the old notice, and looks for some paint.\n---\nAmbrose: \"This is for you. It's all the shiny things that people have dropped off the bridge. I think you've earned it.\"\n\nHe gives you FIFTY SUNSTONES.")
	GameState.add_sunstones(50)
	GameState.save_game()


func _clem() -> String:
	if not GameState.flag("gg_verse_clem"):
		_verse("clem")
		g.say("Clem: \"Careful, please don't lean on that! I'm Clem Trestle, and I look after this bridge. It's not going to fall down. At least, I hope not.\"\n---\nClem: \"You want to hear the song? This is my line, and it's the second one:\n\n   Where the OLD MAN is drinking, don't drink with him, son;\n   there's a drier way by, and a drier way done.\"\n---\nClem: \"My daughter Bea knows the end. She's down by the river, singing.\"")
		return " "
	match GameState.quest("sound"):
		0:
			g.errand("sound", 1, "Sound Timber")
			g.say("Clem: \"Do you have good ears? I check the three big posts of the bridge every morning. I hit each one, and it should go tonng. But my ears are bad now, and I can't hear it anymore.\"\n---\nClem: \"Could you do it for me? Go up the west stairs, and along the walkway. Hit all three posts with your sword. If one of them doesn't go tonng, please come and tell me.\"")
			return " "
		1:
			if GameState.flag("gg_wedged"):
				g.errand("sound", 2, "Sound Timber")
				g.say("Clem: \"I heard that! I could even feel it in my boots! It's fixed!\"\n\nHe sits down and takes out a sandwich. His hands are shaking.\n---\nClem: \"I was so worried that I haven't slept for months. Please take this. I was saving it for a new post, but now I don't need one.\"\n\nHe gives you SIXTY SUNSTONES.")
				GameState.add_sunstones(60)
				GameState.save_game()
				return " "
			if GameState.flag("gg_wedge"):
				return "Clem: \"Push the red wedge under the bad post, and hit it until the post rings. And please be careful up there.\""
			if _heard() == 3:
				GameState.flags["gg_wedge"] = true
				for w in _wedges:
					w.enabled = true
				g.say("Clem: \"One of them went TUP?\"\n\nHe turns pale.\n\nClem: \"Then it's rotten. Here, take this wedge. I painted it red. Push it in under the bad post, and hit it hard. It won't fit under the good ones.\"")
				return " "
			return "Clem: \"You have to test all three posts. %s so far. Go up the west stairs, along the walkway, and hit each one with your sword.\"" % ["None", "One", "Two"][mini(2, _heard())]
	if GameState.flag("game_done"):
		return str(AfterWords.lines_for("Clem", "gorge")[0])
	if GameState.flag("gg_told"):
		return "Clem: \"I changed the number on our sign. Now it tells you how long the bridge has been safe.\""
	if GameState.flag("gg_middle"):
		return "Clem: \"Have you seen it? It's still wearing the middle of our bridge, and the boards are as good as new! My grandmother was a great builder.\""
	return "Clem: \"All three posts go tonng now. I had two breakfasts today, I was so happy!\""


func boats_found() -> int:
	var n := 0
	for i in 3:
		n += 1 if GameState.flag("gg_boat%d" % i) else 0
	return n


func _bea() -> String:
	if not GameState.flag("gg_verse_bea"):
		_verse("bea")
		g.say("Bea: \"Did you fall down here, or did you jump? Can I do it too?\"\n\nClem (from some way off): \"No, Bea!\"\n---\nBea: \"I know the last line of the song, and it's the best one:\n\n   Then follow the LIGHT to the widow's front door,\n   and she'll let you in if you've not come ASHORE!\"\n---\nBea: \"That means you can't get out of the water before the end. That's cheating.\"")
		return " "
	match GameState.quest("boats"):
		0:
			g.errand("boats", 1, "The Trestle Fleet")
			var had: int = boats_found()
			g.say("Bea: \"I'm not allowed to swim in the river, so I send my BOATS. I put three of them in, all the way up at the Head, and none of them came back.\"\n---\nBea: \"They didn't go the way the song goes, because I looked there. So they must have gone the OTHER ways, one down each. You're allowed to go in the river. Could you look for them, please?\"\n---\nFlick: \"Sure! We're really good at finding things.\"" + ("\n---\nYou show her what you have already found (%d of 3). Bea looks at the boats, and then at you, and she cannot believe it." % had if had > 0 else ""))
			if had == 3:
				return _bea()
			return " "
		1:
			if boats_found() == 3:
				g.errand("boats", 2, "The Trestle Fleet")
				g.say("Bea puts all three boats in a row. One has a hole in it, and one has a snail in it. The last one came through the dark tunnel, and she says that it is the bravest.\n---\nBea: \"You can have my best thing. I found it in the river, and it's warm. Grandma said I should keep it for the right person. I think that's you, because it just got warmer.\"")
				GameState.add_shard()
				GameState.save_game()
				return " "
			return "Bea: \"%s so far! They're somewhere the song does NOT go.\"" % ["None", "One", "Two"][boats_found()]
	if GameState.flag("game_done"):
		return str(AfterWords.lines_for("Bea", "gorge")[0])
	if GameState.flag("gg_middle"):
		return "Bea: \"You rode on its back! I want to do that, too! Dad says I have to wait until I'm thirty.\""
	return "Bea: \"I'm building a new boat! This one is going to have a lid.\""


func _ambrose() -> String:
	if not GameState.flag("gg_said_amb"):
		GameState.flags["gg_said_amb"] = true
		g.say("Ambrose: \"This is the lost and found. Have you lost anything?\"\n---\nAmbrose: \"People drop so many things off the bridge. I have hats and boots, and even a TROMBONE. But nobody ever comes down here to ask for them.\"\n---\nAmbrose: \"I don't have a line of the song. I only know the tune. The others haven't sung it together for years.\"")
		return " "
	if GameState.flag("gg_told"):
		return "Ambrose: \"I have a new label. It says FOUND, and it's for the bridge.\"\n\nHe looks up and smiles."
	if GameState.flag("gg_middle"):
		return "Ambrose: \"You found the middle of the bridge! I wrote a label for it forty years ago, just in case.\""
	if Trade.stage() >= 4:
		return "Ambrose: \"The surveyor got his hat back? That's the first time anybody has ever got something back from here!\""
	if Trade.stage() == 3:
		return "Ambrose: \"I hope you find the surveyor. If he doesn't want his hat anymore, just bring it back.\""
	return Villager.by_story([["night", "Ambrose: \"At night I can hear things falling into the water. It's mostly boots. I don't know why people take their boots off up there.\""],
		["", "Ambrose: \"Last month a hat came down. It belongs to a surveyor. If you meet one without a hat, please tell him that I have it.\""]]).call()


# ---------------------------------------------------------------- the fleet

func _fleet() -> void:
	var hull: Mesh = WorldProps.mesh("gg_boat_hull", func() -> Mesh: return MeshKit.tube(PackedVector3Array([Vector3(0, 0.07, -0.34), Vector3(0, 0.02, -0.26), Vector3(0, 0, 0), Vector3(0, 0.02, 0.24), Vector3(0, 0.09, 0.40)]), [Vector2(0.10, 0.07), Vector2(0.15, 0.10), Vector2(0.17, 0.11), Vector2(0.12, 0.09), Vector2(0.01, 0.02)], 12))
	for i in 3:
		var e: Array = BOATS[i]
		var m: Vector3 = L.midstream(e[0], e[1])
		var rock: Vector3 = m + Vector3(float(e[2]) + 0.7, 0, 0.75)
		rock.y = L.height(rock.x, rock.z) + 0.5
		var s: float = clampf((m.y + 0.8 - rock.y) * 0.8, 0.9, 1.7)
		K.boulder(g, rock, s, "river")
		var b := Node3D.new()
		b.position = m + Vector3(float(e[2]) - 0.1, 0.03, -0.9)
		b.rotation = Vector3(0.05, 0.6 + i * 0.7, 0.10)
		add_child(b)
		WorldProps.part(b, hull, K.mat(["red", "blue", "cream"][i]))
		WorldProps.part(b, MeshKit.column([[0.0, 0.016, 0.016], [0.62, 0.010, 0.010]], 6), K.mat("plank"), Vector3(0, 0.05, 0.02))
		var cl := CanyonKit.Cloth.new()
		cl.strip(Vector3(0.0, 0.60, 0.02), Vector3(0.0, 0.18, 0.02), Vector3(0.0, 0.52, -0.28), Vector3(0.0, 0.18, -0.36), Color(0.90, 0.85, 0.70), 5)
		C.hang(b, cl)
		boats.append(b)
		var id: int = i
		var it := Interactable.new("Take the little boat", 3.0, func() -> void: _take_boat(id))
		it.set_meta("sunken", true)
		b.add_child(it)
		_boat_spots.append(it)
		if GameState.flag("gg_boat%d" % i):
			b.visible = false
			it.enabled = false


func _take_boat(i: int) -> void:
	GameState.flags["gg_boat%d" % i] = true
	boats[i].visible = false
	_boat_spots[i].enabled = false
	Sfx.play("pickup", -5.0, 1.2)
	# (not a message: she is in the middle of a river)
	GameState.toast("%s  (%d of 3)" % [BOATS[i][3], boats_found()])


func _ready() -> void:
	var on: bool = GameState.flag("gg_wedge") and not GameState.flag("gg_wedged")
	for w in _wedges:
		w.enabled = on
	if GameState.flag("gg_wedged"):
		_show_wedge()


func _process(delta: float) -> void:
	_t += delta
	for i in boats.size():
		if boats[i].visible:
			boats[i].position.y = L.midstream(BOATS[i][0], BOATS[i][1]).y + 0.03 + 0.03 * sin(_t * 2.3 + i)
			boats[i].rotation.z = 0.10 + 0.08 * sin(_t * 1.7 + i * 2.0)
	# somebody going past on the river is an event
	var ember := get_tree().get_first_node_in_group("player") as EmberPlayer
	if ember != null and g.river.riding and ember.swimming and not _cheered and absf(ember.global_position.z - 37.0) < 3.0:
		_cheered = true
		GameState.toast("Bea: \"Go FASTER!\"   Clem: \"No, SLOWER!\"")
	elif _cheered and not g.river.riding:
		_cheered = false
