class_name ShrineDeeps
extends Node3D
## The rooms between: what lies between a key and its lock in the Mirrormere Shrine. (shrine.gd builds the rest.)
##
##   THE WEIR          (y 0 to 2.9)  past the Heron's Nook: three terraces with water coming down them, up to an
##                                   opening high over the Hall of the Lamp - which she then crosses on the wing
##   THE LILY STAIR    (y -4.3 to 0) out of the Bell Crypt: stone lilies on tall stems that sink under her
##   THE DROWNED CELLS (y -4.3)      behind the vestry, under the Reed Gallery: long, low and dark
##   THE MILL          (y -4.3 to 2.7) a water-wheel as high as a house, and she is what it lifts
## and three things inside older rooms: the wicks that only a burst can light, the bars they open, and the barge
## of the Long Water, which goes where there is a fire on it.

const T_WICKS := "Light all three wicks at the same moment.\n\nIf you light them one at a time, they go out."
const T_WEIR := "THE WEIR\n\nThe water of the lake flows out over these steps."
const T_LILY := "THE LILY STAIRS\n\nThese stone flowers are not strong. They sink if you stand on them.\nKeep moving."
const T_CELLS := "THE BEDROOMS\n\nThe keepers of the shrine slept here. The rising water woke them up every morning."
const T_MILL := "THE WATER WHEEL\n\nThe keepers rode this wheel up to the floor above."

const LOW := Shrine.LOW
const LILY_C := Vector3(-27.5, 0, -105.0)
const LILY_R := 5.6
const MILL_C := Vector3(60.0, 0.2, -76.0)
const MILL_R := 4.2
const MILL_SPEED := 0.36
const BARGE_SPEED := 1.6
const BARGE_WAY: Array[Vector3] = [Vector3(38.0, 0, -139.3), Vector3(36.0, 0, -142.0), Vector3(30.0, 0, -143.2), Vector3(28.6, 0, -145.4), Vector3(32.0, 0, -147.2), Vector3(38.0, 0, -147.0), Vector3(39.0, 0, -149.0), Vector3(36.0, 0, -150.6)]

var sh: Shrine
var span_bar: Interactable
var span_knock: Interactable
var span_door: StaticBody3D
var lilies: Array = []           # {body, y, sunk, t}
var buckets: Array[AnimatableBody3D] = []
var mill_t := 0.0
var _wheel: Node3D
var _falls: Array = []           # sheets of moving water
var wicks: Dictionary = {}       # name -> Array[Wick]
var vestry_gate: Node3D
var barge: AnimatableBody3D
var barge_fire: FireTarget
var barge_d := 0.0               # how far along its way
var barge_goal := 0              # which end it makes for: 0 near, 1 far
var barge_going := false
var _barge_len := 0.0
var _off_t := 0.0


## A little lamp that burns for a breath and a half.
class Wick extends StaticBody3D:
	signal caught
	var left := 0.0
	var kept := false
	var _flame: Node3D
	var _light: OmniLight3D

	func _init(d: Shrine) -> void:
		add_to_group("flare_target")
		d._part(self, MeshKit.column([[0.0, 0.30, 0.30], [0.12, 0.18, 0.18], [0.7, 0.11, 0.11], [0.8, 0.26, 0.26], [0.92, 0.30, 0.30]], 12), d._trim, Vector3.ZERO)
		d._part(self, MeshKit.ring(0.29, 0.29, Vector2(0.035, 0.035), 16), d._gold, Vector3(0, 0.92, 0))
		_flame = d._flames(self, 0.55)
		_flame.position.y = 0.9
		_flame.visible = false
		_light = OmniLight3D.new()
		_light.light_color = Color(1.0, 0.6, 0.25)
		_light.light_energy = 0.0
		_light.omni_range = 6.0
		_light.position.y = 1.5
		add_child(_light)
		var cs := CollisionShape3D.new()
		var cyl := CylinderShape3D.new()
		cyl.radius = 0.3
		cyl.height = 1.0
		cs.shape = cyl
		cs.position.y = 0.5
		add_child(cs)

	func on_flare(at: Vector3) -> void:
		if kept or Vector2(at.x - global_position.x, at.z - global_position.z).length() > 2.7 or absf(at.y - global_position.y) > 2.0:
			return
		left = 1.5
		show_flame(true)
		caught.emit()

	func show_flame(on: bool) -> void:
		_flame.visible = on
		_light.light_energy = 2.6 if on else 0.0

	func _process(delta: float) -> void:
		if kept or left <= 0.0 or GameState.message_text != "":
			return
		left -= delta
		if left <= 0.0:
			show_flame(false)


func _init(shrine: Shrine) -> void:
	sh = shrine
	name = "Deeps"


# ====================================================================== building helpers

## Walls of any height with doorways at any height in them. doors: {"n": [[x, y, height], ...], ...}
func walls(x0: float, x1: float, zs: float, zn: float, y0: float, h: float, doors: Dictionary, only: Array = ["n", "s", "e", "w"], foot: float = 99.0) -> void:
	for side: String in only:
		var along_x: bool = side == "n" or side == "s"
		var fixed: float = {"n": zn - 0.5, "s": zs + 0.5, "e": x1 + 0.5, "w": x0 - 0.5}[side]
		var a: float = (x0 - 1.0) if along_x else zn - 1.0
		var b: float = (x1 + 1.0) if along_x else zs + 1.0
		var cuts: Array = (doors.get(side, []) as Array).duplicate()
		cuts.sort_custom(func(p: Array, q: Array) -> bool: return p[0] < q[0] or (p[0] == q[0] and p[1] < q[1]))
		var start: float = a
		var i := 0
		while i < cuts.size():
			var c: float = cuts[i][0]
			sh._wall(start, c - 2.0, fixed, along_x, y0, h)
			var y: float = y0
			while i < cuts.size() and is_equal_approx(cuts[i][0], c):
				var sill: float = cuts[i][1]
				var tall: float = cuts[i][2] if (cuts[i] as Array).size() > 2 else 3.6
				if sill > y + 0.05:
					sh._wall(c - 2.0, c + 2.0, fixed, along_x, y, sill)
				y = sill + tall
				if tall > 3.5:
					sh._arch(Vector3(c, sill, fixed) if along_x else Vector3(fixed, sill, c), along_x)
				else:
					sh._block(Vector3(4.4, 0.3, 1.2) if along_x else Vector3(1.2, 0.3, 4.4), Vector3(c, y + 0.02, fixed) if along_x else Vector3(fixed, y + 0.02, c), sh._trim, false)
					for s: float in [-1.95, 1.95]:
						sh._block(Vector3(0.3, tall, 1.16), Vector3(c + s, sill + tall * 0.5, fixed) if along_x else Vector3(fixed, sill + tall * 0.5, c + s), sh._trim, false).rotation.y = 0.0 if along_x else PI * 0.5
				i += 1
			sh._wall(c - 2.0, c + 2.0, fixed, along_x, y, h)
			start = c + 2.0
		sh._wall(start, b, fixed, along_x, y0, h)
		# engaged piers and two string courses, so that a high wall is not a blank one
		var from: float = x0 if along_x else zn
		var to: float = x1 if along_x else zs
		var inward: float = 1.0 if side == "s" or side == "e" else -1.0
		var face: float = fixed - inward * 0.63
		var n: int = maxi(2, int(round((to - from) / 4.6)))
		for k in n + 1:
			var at: float = clampf(lerpf(from, to, float(k) / n), from + 0.32, to - 0.32)
			if cuts.any(func(q: Array) -> bool: return absf(float(q[0]) - at) < 2.8):
				continue
			sh._part(sh._root, MeshKit.column([[minf(y0, foot), 0.36, 0.36], [minf(y0, foot) + 0.4, 0.27, 0.27], [h - 0.9, 0.24, 0.24], [h - 0.5, 0.36, 0.36]], 10), sh._trim, Vector3(at, 0, face) if along_x else Vector3(face, 0, at))
		sh._block(Vector3(to - from, 0.4, 0.44) if along_x else Vector3(0.44, 0.4, to - from), Vector3((from + to) * 0.5, h - 0.4, face) if along_x else Vector3(face, h - 0.4, (from + to) * 0.5), sh._trim, false)


## A shallow dome: ribs from the walls to a ring, over a dark lid.
func dome(x0: float, x1: float, zs: float, zn: float, h: float, rise: float = 2.4) -> void:
	var c := Vector3((x0 + x1) * 0.5, h, (zs + zn) * 0.5)
	sh._block(Vector3(x1 - x0 + 2.0, 0.4, zs - zn + 2.0), c + Vector3(0, rise + 0.5, 0), sh._roof, false)
	for k in 8:
		var a: float = k * TAU / 8.0 + PI / 8.0
		var out := Vector3(cos(a), 0, sin(a))
		var reach: float = minf((x1 - x0) * 0.5 / maxf(absf(out.x), 0.01), (zs - zn) * 0.5 / maxf(absf(out.z), 0.01)) - 0.2
		sh._part(sh._root, MeshKit.tube(PackedVector3Array([c + out * reach + Vector3(0, -0.5, 0), c + out * reach * 0.86 + Vector3(0, rise * 0.55, 0), c + out * reach * 0.5 + Vector3(0, rise * 0.92, 0), c + out * 1.5 + Vector3(0, rise, 0)]), [0.26, 0.23, 0.2, 0.2], 7, Vector3(-out.z, 0, out.x)), sh._trim, Vector3.ZERO)
	sh._part(sh._root, MeshKit.ring(1.5, 1.5, Vector2(0.2, 0.2), 24), sh._gold, c + Vector3(0, rise, 0))


## The wall above the cornice, up to the lid of a dome.
func skirt(x0: float, x1: float, zs: float, zn: float, h: float, rise: float = 2.4) -> void:
	for s: float in [zn - 0.5, zs + 0.5]:
		sh._block(Vector3(x1 - x0 + 2.0, rise + 0.4, 1.0), Vector3((x0 + x1) * 0.5, h + (rise + 0.4) * 0.5, s), sh._stone_dark, false)
	for s: float in [x0 - 0.5, x1 + 0.5]:
		sh._block(Vector3(1.0, rise + 0.4, zs - zn + 2.0), Vector3(s, h + (rise + 0.4) * 0.5, (zs + zn) * 0.5), sh._stone_dark, false)


## Cuts a corner off a square room. sx, sz: which corner (+1 east / south).
func cut_corner(x: float, z: float, sx: float, sz: float, cut: float, y0: float = 0.0, h: float = Dungeon.H) -> void:
	var mid := Vector3(x - sx * cut * 0.5, (y0 + h) * 0.5 - 0.02, z - sz * cut * 0.5)
	var out := Vector3(sx, 0, sz).normalized()
	var yaw: float = atan2(out.x, out.z)
	sh._block(Vector3(cut * sqrt(2.0) + 0.9, h - y0 - 0.04, 1.0), mid + out * 0.5, sh._stone_dark).rotation.y = yaw
	sh._block(Vector3(cut * sqrt(2.0) + 0.4, 0.45, 0.34), Vector3(mid.x, y0 + 0.22, mid.z) - out * 0.06, sh._trim, false).rotation.y = yaw
	sh._block(Vector3(cut * sqrt(2.0) + 0.4, 0.45, 0.4), Vector3(mid.x, h - 0.5, mid.z) - out * 0.06, sh._trim, false).rotation.y = yaw


## A terrace: solid from its foot to its top, with a worn lip.
func step(x0: float, x1: float, zs: float, zn: float, top: float, foot: float) -> void:
	var c := Vector3((x0 + x1) * 0.5, (top + foot) * 0.5, (zs + zn) * 0.5)
	sh._block(Vector3(x1 - x0, top - foot, zs - zn), c, sh._stone)
	sh._block(Vector3(x1 - x0 + 0.14, 0.2, zs - zn + 0.14), Vector3(c.x, top - 0.14, c.z), sh._trim, false)


## A sheet of falling water. `way`: which side of its lip it leans out to (+1 south or east, -1 north or west).
func fall(top: Vector3, wide: float, drop: float, along_x: bool, way: float = 1.0) -> void:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.55, 0.85, 0.95, 0.5)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.emission_enabled = true
	m.emission = Color(0.10, 0.34, 0.42)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 0.1
	for k in 3:
		var w: float = wide * (0.9 - 0.22 * k)
		var out: float = 0.10 + 0.10 * k
		var pts := PackedVector3Array()
		var side: Vector3 = (Vector3(0, 0, out) if along_x else Vector3(out, 0, 0)) * way
		pts.append(Vector3.ZERO)          # (round its own top: it swells and thins as it falls)
		pts.append(side * 1.6 + Vector3(0, -drop * 0.25, 0))
		pts.append(side * 2.4 + Vector3(0, -drop * 0.62, 0))
		pts.append(side * 2.8 + Vector3(0, -drop, 0))
		var mi: MeshInstance3D = sh._part(sh._root, MeshKit.tube(pts, [Vector2(w * 0.5, 0.05), Vector2(w * 0.49, 0.04), Vector2(w * 0.5, 0.04), Vector2(w * 0.53, 0.05)], 8, Vector3.RIGHT if along_x else Vector3.BACK), m, top)
		_falls.append([mi, k * 1.3])
	var foam := Mats.toon(Color(0.8, 0.95, 1.0), {"emission": Color(0.2, 0.35, 0.4), "outline": 0.0})
	for k in int(wide * 2.2):
		var o: float = -wide * 0.5 + 0.2 + k * 0.45
		sh._part(sh._root, sh._ball, foam, top + Vector3(0, -drop + 0.05, 0) + (Vector3(o, 0, 0.3 * way) if along_x else Vector3(0.3 * way, 0, o)), Vector3.ONE * (0.13 + 0.05 * (k % 3)))


func mover(shape: Shape3D, at: Vector3, sink: float) -> AnimatableBody3D:
	var b := AnimatableBody3D.new()
	b.sync_to_physics = false
	b.position = at
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.position.y = -sink
	b.add_child(cs)
	sh.add_child(b)
	return b


func glim(at: Vector3, energy: float = 1.6, reach: float = 7.0) -> void:
	var bright := Mats.toon(Color(0.5, 0.9, 1.0), {"emission": Color(0.5, 1.5, 2.0), "outline": 0.0})
	sh._part(sh._root, MeshKit.gem(6, 0.5, 0.9, 0.9, 0.1), bright, at, Vector3(0.28, 0.4, 0.28))
	var l := OmniLight3D.new()
	l.light_color = Color(0.4, 0.9, 1.0)
	l.light_energy = energy
	l.omni_range = reach
	l.position = at + Vector3(0, -0.4, 0)
	sh._root.add_child(l)


# ====================================================================== the weir

func build_weir() -> void:
	var h := 9.4
	sh._link(Vector3(63.5, 0, -35), Vector3(63.5, 0, -39))
	sh._block(Vector3(22, 1.0, 22), Vector3(55, -0.5, -24), sh._stone_dark)
	walls(44, 66, -13, -35, 0.0, h, {"n": [[63.5, 0.0]], "w": [[-22.4, 2.9]]})
	dome(44, 66, -13, -35, h)
	skirt(44, 66, -13, -35, h)
	# up in a hook: east, south, and back along the west wall to the opening
	step(54, 66, -19.4, -27.4, 1.45, -0.2)
	step(48.2, 66, -13, -19.4, 2.9, -0.2)
	step(44, 48.2, -13, -28.6, 2.9, -0.2)
	# the water: over the south terrace, into a basin in the crook of the hook, and away under the floor
	var shallow := Mats.toon(Color(0.14, 0.42, 0.50), {"emission": Color(0.03, 0.17, 0.22), "outline": 0.0, "spec": 1.0})
	sh._block(Vector3(5.6, 0.08, 8.6), Vector3(51.1, 0.02, -23.8), shallow, false)
	sh._block(Vector3(6.0, 0.34, 0.4), Vector3(51.1, 0.17, -28.3), sh._trim)
	fall(Vector3(51.1, 2.86, -19.55), 4.8, 2.8, true, -1.0)
	fall(Vector3(58.6, 2.86, -19.55), 3.6, 1.4, true, -1.0)
	# where it comes from: three mouths high in the south wall, and the runnels it has worn in the terrace
	for x: float in [51.1, 58.6]:
		sh._block(Vector3(1.8, 0.012, 5.9), Vector3(x, 2.906, -16.2), shallow, false)
		sh._part(sh._root, MeshKit.ring(0.8, 0.8, Vector2(0.16, 0.2), 24), sh._trim, Vector3(x, 6.0, -13.12)).rotation.x = PI * 0.5
		sh._part(sh._root, MeshKit.column([[-0.02, 0.74, 0.74], [0.02, 0.74, 0.74]], 20), sh._roof, Vector3(x, 6.0, -13.1)).rotation.x = PI * 0.5
		fall(Vector3(x, 5.6, -13.3), 1.2, 2.7, true, -1.0)
	sh._plaque(Vector3(60.4, 0, -34.2), PI * 0.12, T_WEIR)
	for at: Vector3 in [Vector3(65.7, 3.6, -30.6), Vector3(65.7, 5.4, -20.0), Vector3(55.0, 5.6, -13.3), Vector3(44.3, 6.2, -17.0), Vector3(46.0, 3.4, -34.7), Vector3(54.0, 3.4, -34.7)]:
		sh._torch(at)
	sh._fill(Vector3(55, 5.6, -24), 20.0, 1.5)
	sh.dress_.hoop(Vector3(54.0, 6.6, -26.5), 1.5, h + 2.2, 2.0)
	sh.dress_.reeds(Vector3(49.6, 0, -34.5), 4.2, true, 2.6)
	sh.dress_.fallen(Vector3(45.4, 0, -30.4), 0.35)
	sh.dress_.rubble(Vector3(65.0, 0, -28.4), 1.0)
	sh.dress_.puddle(Vector3(56.4, 0, -30.2), 1.3)
	sh.pots([Vector3(46.8, 0, -34.2), Vector3(56.6, 0, -34.3), Vector3(65.2, 2.9, -13.8), Vector3(44.8, 2.9, -13.9)])
	for p: Vector3 in [Vector3(60.0, 1.5, -23.4), Vector3(58.0, 3.0, -16.4), Vector3(46.0, 3.0, -21.0)]:
		var s := Sunstone.new()
		s.value = 5
		s.position = p
		sh.add_child(s)
	sh._safe(44, 66, -28.7, -35, Vector3(62.6, 0.3, -32.0))
	sh._safe(44, 48.2, -13, -28.6, Vector3(46.2, 3.2, -22.4))
	sh._say_once("weir", 44, 66, -28.7, -35, "Flick: \"These steps are all wet. Be careful!\"")
	sh._spawn("cinderling", Vector3(52.0, 0.3, -31.5))
	sh._spawn("cinderling", Vector3(60.5, 1.8, -23.0))
	sh._spawn("moth", Vector3(54.0, 5.6, -22.0))
	# (the opening is level with the lane between two lamps, not with a lamp)
	# the far side of the opening is the east wall of the Hall of the Lamp, and nothing under it but the pool
	sh._block(Vector3(6.0, 1.0, 4.0), Vector3(40.0, 2.4, -22.4), sh._stone_dark)
	for z: float in [-24.9, -19.9]:
		sh._block(Vector3(6.0, 4.6, 1.0), Vector3(40.0, 4.2, z), sh._stone_dark)
	sh._block(Vector3(6.0, 0.4, 5.0), Vector3(40.0, 6.7, -22.4), sh._roof, false)
	glim(Vector3(40.0, 5.6, -22.4), 1.4, 6.0)


# ====================================================================== the lily stair

func build_lilies() -> void:
	# out of the crypt's west wall, and along the outside of it, by a passage that floods with it
	sh._block(Vector3(5.0, 1.0, 18.0), Vector3(-14.5, LOW - 0.5, -90.5), sh._stone_dark)
	sh._wall(-18, -13, -81.0, true, LOW - 1.0, -0.05)
	sh._wall(-17, -13, -100.0, true, LOW - 1.0, -0.05)
	sh._wall(-94, -81.5, -17.5, false, LOW - 1.0, -0.05)
	sh._wall(-91, -87, -12.5, false, LOW - 1.0, -0.05)
	sh._block(Vector3(5.0, 0.5, 19.0), Vector3(-15, LOW + 3.45, -90.5), sh._stone_dark)
	for z: float in [-86.6, -90.4, -94.2]:
		for s: float in [-1.0, 1.0]:
			sh._part(sh._root, MeshKit.tube(PackedVector3Array([Vector3(-15 + s * 1.95, LOW, z), Vector3(-15 + s * 1.9, LOW + 2.2, z), Vector3(-15 + s * 1.2, LOW + 3.0, z), Vector3(-15, LOW + 3.15, z)]), [0.26, 0.22, 0.2, 0.2], 7, Vector3.BACK), sh._trim, Vector3.ZERO)
	sh._tide_water(-17, -12, -81.5, -99.5)
	sh.dress_.puddle(Vector3(-15.4, LOW, -92.2), 1.0)
	for z: float in [-84.0, -92.3, -98.0]:
		glim(Vector3(-15, LOW + 2.7, z))
	walls(-37, -18, -95, -115, LOW - 5.4, 5.6, {"e": [[-97.5, LOW, 3.2]], "s": [[-20.5, 0.0]]})
	for q: Array in [[-37.0, -95.0, -1.0, 1.0], [-37.0, -115.0, -1.0, -1.0], [-18.0, -115.0, 1.0, -1.0]]:
		cut_corner(q[0], q[1], q[2], q[3], 5.0, LOW - 5.4, 5.6)
	dome(-37, -18, -95, -115, 5.6)
	skirt(-37, -18, -95, -115, 5.6)
	# (its own water: the walls above go down into it)
	var level: float = LOW - 0.7
	sh._block(Vector3(19, 0.1, 20), Vector3(-27.5, level, -105), sh._water, false)
	sh._block(Vector3(19, 1.0, 20), Vector3(-27.5, level - 4.2, -105), sh._stone_dark, false)
	sh._pools.append([Rect2(-37, -115, 19, 20), level - 0.6])
	var glow := OmniLight3D.new()
	glow.light_color = Color(0.2, 0.8, 0.9)
	glow.light_energy = 1.4
	glow.omni_range = 14.0
	glow.position = Vector3(-27.5, level + 1.0, -105)
	sh.add_child(glow)
	# the landing at the foot, and the one over it that she is climbing to
	step(-22.4, -18, -95, -102.6, LOW, LOW - 4.0)
	sh._block(Vector3(8.6, 0.6, 2.9), Vector3(-22.3, -0.3, -96.45), sh._stone)
	sh._block(Vector3(8.8, 0.2, 3.1), Vector3(-22.3, -0.14, -96.45), sh._trim, false)
	for x: float in [-26.2, -22.6]:
		sh._part(sh._root, MeshKit.tube(PackedVector3Array([Vector3(x, -2.2, -95.1), Vector3(x, -0.6, -97.4)]), [0.12, 0.3], 7, Vector3.RIGHT), sh._trim, Vector3.ZERO)
	var leaf := Mats.toon(Color(0.40, 0.66, 0.56), {"outline": 0.014, "spec": 0.5, "grain": 0.25, "grain_scale": 3.0})
	var heart := Mats.toon(Color(0.95, 0.72, 0.82), {"outline": 0.01, "emission": Color(0.25, 0.08, 0.14)})
	for i in 6:
		var a: float = deg_to_rad(i * 50.0)
		var y: float = LOW + 0.55 + i * 0.63
		var cyl := CylinderShape3D.new()
		cyl.radius = 1.3
		cyl.height = 0.3
		var b: AnimatableBody3D = mover(cyl, LILY_C + Vector3(cos(a) * LILY_R, y, -sin(a) * LILY_R), 0.15)
		sh._part(b, MeshKit.column([[-7.0, 0.22, 0.22], [-1.2, 0.2, 0.2], [-0.35, 0.6, 0.6], [-0.12, 1.28, 1.28], [0.0, 1.3, 1.3]], 18), leaf, Vector3.ZERO)
		sh._part(b, MeshKit.ring(1.27, 1.27, Vector2(0.07, 0.10), 22), sh._gold, Vector3(0, -0.02, 0))
		for k in 6:
			var c: float = k * TAU / 6.0 + i
			sh._part(b, MeshKit.tube(PackedVector3Array([Vector3(cos(c), 0, sin(c)) * 1.05 + Vector3(0, -0.12, 0), Vector3(cos(c), 0, sin(c)) * 1.5 + Vector3(0, 0.02, 0), Vector3(cos(c), 0, sin(c)) * 1.66 + Vector3(0, 0.2, 0)]), [Vector2(0.4, 0.04), Vector2(0.34, 0.03), Vector2(0.03, 0.02)], 6, Vector3(-sin(c), 0, cos(c))), heart, Vector3.ZERO)
		lilies.append({"body": b, "y": y, "sunk": 0.0, "t": 0.0})
	sh._plaque(Vector3(-18.9, LOW, -101.6), -PI * 0.5, T_LILY)
	for at: Vector3 in [Vector3(-18.3, LOW + 3.0, -102.6), Vector3(-27.0, -0.6, -114.7), Vector3(-36.7, 0.6, -105.0), Vector3(-24.4, 3.2, -95.3)]:
		sh._torch(at)
	sh._fill(Vector3(-27.5, 0.5, -105), 15.0, 1.5)
	sh.pots([Vector3(-18.7, 0.0, -96.9)])
	sh._low_safe(-22.4, -18, -95, -102.6, Vector3(-19.6, LOW + 0.3, -98.6))
	sh._low_safe(-17, -13, -81.5, -99.5, Vector3(-15.0, LOW + 0.3, -88.0))
	sh._safe(-26.6, -18, -95, -97.9, Vector3(-21.0, 0.3, -96.2))
	sh._say_once("lily", -22.4, -18, -95, -102.6, "Flick: \"Look, big stone flowers! Wait, that one just moved. I think they sink, so don't stand on them for long.\"", true)
	sh._link(Vector3(-20.5, 0, -95), Vector3(-20.5, 0, -93))


func _tick_lilies(delta: float, ember: EmberPlayer) -> void:
	for l: Dictionary in lilies:
		var b: AnimatableBody3D = l["body"]
		var p: Vector3 = ember.global_position - b.global_position
		var on: bool = ember.is_on_floor() and Vector2(p.x, p.z).length() < 1.6 and absf(p.y) < 0.4
		if on:
			if float(l["t"]) == 0.0:
				Sfx.play("stone", -16.0, 2.2)
			l["t"] = float(l["t"]) + delta
		else:
			l["t"] = 0.0
		var goal: float = 5.5 if float(l["t"]) > 0.45 else 0.0
		l["sunk"] = move_toward(float(l["sunk"]), goal, delta * (1.15 if goal > 0.0 else 1.6)) if on or float(l["sunk"]) > 0.0 else 0.0
		b.position.y = float(l["y"]) - float(l["sunk"]) - (0.03 * sin(l["t"] * 40.0) if on and float(l["t"]) < 0.45 else 0.0)


# ====================================================================== the wicks

## Three wicks round a mark on the floor. Lit together, they lower `gate` and stay lit.
func build_wicks(id: String, at: Vector3, gate: Node3D) -> void:
	var list: Array = []
	for k in 3:
		var a: float = k * TAU / 3.0 + 0.52
		var w := Wick.new(sh)
		w.position = at + Vector3(cos(a), 0, sin(a)) * 1.9
		sh.add_child(w)
		list.append(w)
		w.caught.connect(func() -> void: _on_wick(id, gate))
	wicks[id] = list
	sh._part(sh, MeshKit.ring(0.8, 0.8, Vector2(0.06, 0.02), 24), sh._gold, at + Vector3(0, 0.02, 0))
	sh._part(sh, MeshKit.ring(1.9, 1.9, Vector2(0.04, 0.02), 36), sh._gold, at + Vector3(0, 0.02, 0))


func _on_wick(id: String, gate: Node3D) -> void:
	var list: Array = wicks[id]
	if list.any(func(w: Wick) -> bool: return w.left <= 0.0):
		if not sh._said.has("wick_" + id):
			sh._said["wick_" + id] = true
			GameState.show_message("The wick burns for a moment, and then goes out.\n\nThe other two are still dark. They have to be lit together.")
		return
	if sh.done(id + "_gate"):
		return
	keep_wicks(id)
	sh._drop_gate(gate)
	sh.mark(id + "_gate")


func keep_wicks(id: String) -> void:
	for w: Wick in wicks[id]:
		w.kept = true
		w.show_flame(true)


# ====================================================================== the drowned cells

func build_cells() -> void:
	# through bars in the back of the vestry
	vestry_gate = sh._gate(Vector3(21.5, LOW, -48), false)
	build_wicks("vestry", Vector3(17.6, LOW, -48), vestry_gate)
	sh._plaque(Vector3(20.3, LOW, -45.4), PI + 0.3, T_WICKS)
	sh._block(Vector3(24, 1.0, 24), Vector3(34, LOW - 0.5, -51), sh._stone)
	walls(22, 46, -39, -63, LOW - 1.0, -0.98, {"w": [[-48.0, LOW, 3.2]], "n": [[32.0, LOW, 3.2]]}, ["n", "s", "e", "w"])
	sh._block(Vector3(24.4, 0.3, 24.4), Vector3(34, -1.1, -51), sh._roof, false)
	# squat piers in rows, joined by low arches both ways; stone cots along the walls between them
	var rows: Array[float] = [-44.8, -51.0, -57.2]
	var files: Array[float] = [27.8, 34.4, 40.8]
	for x: float in files:
		for z: float in rows:
			var body := StaticBody3D.new()
			body.position = Vector3(x, LOW, z)
			sh._part(body, MeshKit.column([[0.0, 0.62, 0.62], [0.3, 0.46, 0.46], [2.0, 0.42, 0.42], [2.5, 0.62, 0.62], [3.15, 1.35, 1.35]], 12), sh._trim, Vector3.ZERO)
			var cs := CollisionShape3D.new()
			var cyl := CylinderShape3D.new()
			cyl.radius = 0.46
			cyl.height = 3.2
			cs.shape = cyl
			cs.position.y = 1.6
			body.add_child(cs)
			sh.add_child(body)
	for z: float in rows:
		sh._block(Vector3(23.8, 0.3, 0.5), Vector3(34, LOW + 3.0, z), sh._trim, false)
	for x: float in files:
		sh._block(Vector3(0.5, 0.3, 23.8), Vector3(x, LOW + 3.0, -51), sh._trim, false)
	var blanket := Mats.toon(Color(0.20, 0.30, 0.34), {"outline": 0.0, "grain": 0.5, "grain_scale": 5.0})
	var cots: Array[Vector3] = [Vector3(44.9, 0, -41.4), Vector3(44.9, 0, -45.4), Vector3(44.9, 0, -49.4), Vector3(44.9, 0, -53.4), Vector3(44.9, 0, -57.4), Vector3(24.8, 0, -40.0), Vector3(29.0, 0, -40.0), Vector3(33.2, 0, -40.0), Vector3(37.4, 0, -40.0), Vector3(23.0, 0, -55.0), Vector3(23.0, 0, -59.0)]
	for q: Vector3 in cots:
		var long_z: bool = q.x > 44.0 or q.x < 24.0
		sh._block(Vector3(1.2, 0.5, 2.2) if long_z else Vector3(2.2, 0.5, 1.2), q + Vector3(0, LOW + 0.25, 0), sh._stone_dark)
		sh._block(Vector3(1.0, 0.16, 0.5) if long_z else Vector3(0.5, 0.16, 1.0), q + Vector3(0, LOW + 0.56, 0) + (Vector3(0, 0, -0.75) if long_z else Vector3(-0.75, 0, 0)), sh._trim, false)
		if int(absf(q.z) + q.x) % 2 == 0:          # what is left of a blanket, stuck to the stone
			sh._block(Vector3(1.26, 0.05, 1.2) if long_z else Vector3(1.2, 0.05, 1.26), q + Vector3(0, LOW + 0.52, 0) + (Vector3(0, 0, 0.4) if long_z else Vector3(0.4, 0, 0)), blanket, false)
	# what the tide has left standing on the floor
	for q: Array in [[Vector3(30.8, 0, -47.8), 1.5], [Vector3(37.4, 0, -54.0), 1.8], [Vector3(25.4, 0, -51.6), 1.0], [Vector3(42.4, 0, -47.4), 1.2], [Vector3(31.4, 0, -60.2), 1.2]]:
		sh.dress_.puddle((q[0] as Vector3) + Vector3(0, LOW, 0), q[1])
	for q: Vector3 in [Vector3(31.1, LOW + 2.4, -47.9), Vector3(37.6, LOW + 2.4, -47.9), Vector3(31.1, LOW + 2.4, -54.1), Vector3(37.6, LOW + 2.4, -54.1), Vector3(24.6, LOW + 2.4, -59.8), Vector3(43.4, LOW + 2.4, -60.4), Vector3(37.6, LOW + 2.4, -41.6)]:
		glim(q, 1.5, 9.0)
	sh._tide_water(22, 46, -39, -63)
	var keep: Node3D = sh._root
	var low := Node3D.new()
	low.position.y = LOW
	sh.add_child(low)
	sh._root = low
	sh.pots([Vector3(45.2, 0, -61.9), Vector3(44.3, 0, -62.2), Vector3(22.8, 0, -40.0), Vector3(22.8, 0, -62.1), Vector3(40.6, 0, -39.8), Vector3(38.0, 0, -62.2)])
	sh.dress_.basin(Vector3(41.0, 0, -61.6), 0.8)
	sh._root = keep
	sh._plaque(Vector3(25.8, LOW, -61.8), 0.35, T_CELLS)
	sh._low_safe(22, 46, -39, -63, Vector3(23.4, LOW + 0.3, -48.0))
	sh._say_once("cells", 22, 45, -40, -62, "Flick: \"People slept down here? I wouldn't like that. What if the water came up in the middle of the night?\"", true)
	# north, then east, to the mill
	sh._block(Vector3(4.0, 1.0, 6.0), Vector3(32, LOW - 0.5, -66), sh._stone_dark)
	sh._block(Vector3(14.0, 1.0, 4.0), Vector3(41.0, LOW - 0.5, -67), sh._stone_dark)
	sh._wall(-70, -64, 29.5, false, LOW - 1.0, -1.02)
	sh._wall(30, 48, -69.5, true, LOW - 1.0, -1.02)
	sh._wall(34, 47, -64.5, true, LOW - 1.0, -1.02)
	sh._block(Vector3(18.8, 0.3, 7.0), Vector3(38.4, -1.12, -66.8), sh._roof, false)
	sh._tide_water(30, 34, -63, -69)
	sh._tide_water(34, 48, -65, -69)
	sh._low_safe(30, 48, -63, -69, Vector3(32.0, LOW + 0.3, -67.0))
	glim(Vector3(32.0, LOW + 2.6, -67.0))
	glim(Vector3(41.0, LOW + 2.6, -67.0))


## The cells' company comes when the water is out, like that of the well.
func wake_cells() -> void:
	for q: Array in [["cinderling", Vector3(37.6, 0.3, -48)], ["cinderling", Vector3(31, 0.3, -58.5)], ["cinderling", Vector3(42.4, 0.3, -56)], ["cinderling", Vector3(27.4, 0.3, -42.4)]]:
		sh._low_foes.append(sh._spawn(q[0], (q[1] as Vector3) + Vector3(0, LOW, 0)))


# ====================================================================== the mill

func build_mill() -> void:
	var h := 10.6
	sh._block(Vector3(24, 1.0, 24), Vector3(60, LOW - 0.5, -76), sh._stone_dark)
	walls(48, 72, -64, -88, LOW - 1.0, h, {"w": [[-82.0, 2.7, 3.2], [-67.0, LOW, 3.2]]})
	for q: Array in [[72.0, -64.0, 1.0, 1.0], [72.0, -88.0, 1.0, -1.0]]:
		cut_corner(q[0], q[1], q[2], q[3], 4.4, LOW, h)
	dome(48, 72, -64, -88, h)
	skirt(48, 72, -64, -88, h)
	# the race it stands in: a channel in the floor, and the water that turns it coming down the east wall
	var shallow := Mats.toon(Color(0.14, 0.42, 0.50), {"emission": Color(0.03, 0.17, 0.22), "outline": 0.0, "spec": 1.0})
	sh._block(Vector3(23.6, 0.06, 3.4), Vector3(60, LOW + 0.02, MILL_C.z), shallow, false)
	sh._block(Vector3(7.2, 0.4, 2.4), Vector3(68.4, 6.2, MILL_C.z), sh._stone_dark)
	for sz: float in [-1.1, 1.1]:
		sh._block(Vector3(7.2, 0.5, 0.22), Vector3(68.4, 6.55, MILL_C.z + sz), sh._trim, false)
	sh._block(Vector3(7.0, 0.05, 1.9), Vector3(68.4, 6.46, MILL_C.z), shallow, false)
	sh._block(Vector3(0.7, 6.0 - LOW, 1.6), Vector3(69.0, (6.0 + LOW) * 0.5, MILL_C.z), sh._trim)
	fall(Vector3(65.0, 6.3, MILL_C.z), 2.0, 10.4, false)
	# the wheel
	_wheel = Node3D.new()
	_wheel.position = MILL_C
	sh.add_child(_wheel)
	var wood := Mats.toon(Color(0.42, 0.30, 0.18), {"outline": 0.012, "grain": 0.4, "grain_scale": 4.0})
	for sz: float in [-1.75, 1.75]:
		sh._part(_wheel, MeshKit.ring(MILL_R, MILL_R, Vector2(0.16, 0.12), 40), wood, Vector3(0, 0, sz)).rotation.x = PI * 0.5
		sh._part(_wheel, MeshKit.ring(MILL_R * 0.55, MILL_R * 0.55, Vector2(0.09, 0.08), 30), wood, Vector3(0, 0, sz)).rotation.x = PI * 0.5
		for k in 6:
			var spoke: MeshInstance3D = sh._part(_wheel, MeshKit.round_box(Vector3(MILL_R, 0.2, 0.16), 0.05), wood, Vector3(0, 0, sz))
			spoke.rotation.z = k * TAU / 6.0
			spoke.position += Vector3(cos(k * TAU / 6.0), sin(k * TAU / 6.0), 0) * MILL_R * 0.5
	sh._part(_wheel, MeshKit.column([[-2.6, 0.34, 0.34], [2.6, 0.34, 0.34]], 14), sh._trim, Vector3.ZERO).rotation.x = PI * 0.5
	for sz: float in [-2.5, 2.5]:
		sh._block(Vector3(0.9, MILL_C.y - LOW + 0.2, 0.7), Vector3(MILL_C.x, (MILL_C.y + LOW) * 0.5, MILL_C.z + sz), sh._stone)
	for i in 6:
		var box := BoxShape3D.new()
		box.size = Vector3(1.9, 0.26, 3.0)
		var b: AnimatableBody3D = mover(box, MILL_C, 0.13)
		sh._part(b, MeshKit.round_box(Vector3(1.9, 0.2, 3.0), 0.05), wood, Vector3(0, -0.1, 0))
		for sx: float in [-1.0, 1.0]:
			sh._part(b, MeshKit.round_box(Vector3(0.14, 0.3, 3.06), 0.04), sh._gold, Vector3(sx * 0.9, -0.12, 0))
		buckets.append(b)
	_place_buckets()
	# the gallery it carries her to
	sh._block(Vector3(24, 0.6, 8.6), Vector3(60, 2.4, -83.7), sh._stone)
	sh._block(Vector3(24, 0.2, 8.8), Vector3(60, 2.56, -83.7), sh._trim, false)
	for x: float in [51.0, 57.0, 63.0, 69.0]:
		sh._block(Vector3(0.8, 6.4, 0.8), Vector3(x, LOW + 3.2, -80.4), sh._trim)
		for s: float in [-1.0, 1.0]:
			sh._part(sh._root, MeshKit.tube(PackedVector3Array([Vector3(x + s * 0.3, 0.2, -80.4), Vector3(x + s * 0.8, 1.4, -80.4), Vector3(x + s * 2.4, 2.05, -80.4)]), [0.2, 0.22, 0.2], 7, Vector3.BACK), sh._trim, Vector3.ZERO)
	sh._block(Vector3(4.2, 1.0, 4.0), Vector3(45.1, 2.2, -82.0), sh._stone_dark)
	for z: float in [-84.5, -79.5]:
		sh._block(Vector3(4.0, 3.6, 1.0), Vector3(45.0, 4.4, z), sh._stone_dark)
	sh._block(Vector3(4.0, 0.4, 5.0), Vector3(45.0, 6.1, -82.0), sh._roof, false)
	sh._plaque(Vector3(51.4, LOW, -70.6), PI * 0.75, T_MILL)
	for at: Vector3 in [Vector3(48.3, LOW + 3.2, -72.0), Vector3(56.0, LOW + 3.2, -64.3), Vector3(64.0, LOW + 3.2, -64.3), Vector3(71.7, LOW + 3.4, -71.0), Vector3(48.3, 5.6, -76.0), Vector3(56.0, 5.8, -87.7), Vector3(64.0, 5.8, -87.7)]:
		sh._torch(at)
	sh._fill(Vector3(60, 2.6, -74), 22.0, 1.7)
	for x: float in [54.0, 66.0]:
		glim(Vector3(x, 1.3, -84.0), 1.8, 8.0)
	# what it ground: two millstones leaning by the wall, one still flat on its bed, and the sacks
	for q: Array in [[Vector3(69.4, 0.9, -65.6), Vector3(1.25, 0, 0)], [Vector3(67.2, 0.88, -65.3), Vector3(1.32, 0.1, 0)]]:
		var stone: MeshInstance3D = sh._part(sh._root, MeshKit.column([[-0.17, 0.86, 0.86], [-0.12, 0.92, 0.92], [0.12, 0.92, 0.92], [0.17, 0.86, 0.86]], 24), sh._stone, (q[0] as Vector3) + Vector3(0, LOW, 0))
		stone.rotation = q[1]
	sh._part(sh._root, MeshKit.column([[0.0, 1.35, 1.35], [0.4, 1.25, 1.25], [0.42, 1.0, 1.0], [0.78, 1.0, 1.0], [0.80, 0.16, 0.16], [0.98, 0.14, 0.14]], 26), sh._stone, Vector3(62.0, LOW, -66.0))
	sh.dress_.solid(Vector3(62.0, LOW, -66.0), 1.25, 0.8)
	var sack := Mats.toon(Color(0.56, 0.50, 0.38), {"outline": 0.012, "grain": 0.5, "grain_scale": 7.0})
	for k in 5:
		sh._part(sh._root, MeshKit.blob(70 + k, 0.14, 1.6, 0.4), sack, Vector3(59.3 - (k % 3) * 0.85, LOW + (0.32 if k < 3 else 0.86), -64.9 - 0.25 * (k % 2)), Vector3(0.46, 0.42, 0.36))
	for k in 3:
		sh.dress_.solid(Vector3(59.3 - k * 0.85, LOW, -65.0), 0.4, 0.8)
	sh.dress_.puddle(Vector3(54.6, LOW, -68.6), 1.2)
	sh.dress_.border(48, 72, -79.6, -88, 1.2, 0.4, 2.7)
	sh.dress_.basin(Vector3(56.0, 2.7, -86.9), 0.8)
	sh.dress_.bench(Vector3(62.0, 2.7, -87.5), 3.4, true)
	var keep: Node3D = sh._root
	var low := Node3D.new()
	low.position.y = LOW
	sh.add_child(low)
	sh._root = low
	sh.pots([Vector3(49.2, 0, -86.8), Vector3(50.1, 0, -87.1), Vector3(53.2, 0, -65.0), Vector3(67.6, 0, -86.6)])
	sh._root = keep
	sh.pots([Vector3(49.0, 2.7, -87.2), Vector3(49.9, 2.7, -87.3)])
	sh._low_safe(48, 72, -64, -88, Vector3(50.6, LOW + 0.3, -67.0))
	sh._safe(48, 72, -79.4, -88, Vector3(54.0, 3.0, -82.6))
	sh._say_once("mill", 48, 72, -64, -78, "Flick: \"That's the biggest wheel I've ever seen! Can we go around twice?\"", true)


func _place_buckets() -> void:
	for i in buckets.size():
		var a: float = mill_t * MILL_SPEED + i * TAU / 6.0 - PI * 0.5
		buckets[i].position = MILL_C + Vector3(cos(a) * MILL_R, sin(a) * MILL_R, 0)
	_wheel.rotation.z = mill_t * MILL_SPEED + PI / 6.0


func wake_mill() -> void:
	for q: Array in [["cinderling", Vector3(57, 0.3, -69.5)], ["cinderling", Vector3(65, 0.3, -69)], ["moth", Vector3(64, 4.6, -72)]]:
		sh._low_foes.append(sh._spawn(q[0], (q[1] as Vector3) + Vector3(0, LOW, 0)))


# ====================================================================== the way out of the span

func build_span_bar() -> void:
	span_door = sh.door_at(Vector3(-9.5, 0, -60), false, true)
	span_knock = Interactable.new("Try the door", 2.4, func() -> void: GameState.show_message("The door does not open. There is a bar across it on the other side."))
	span_knock.position = Vector3(-8.0, 1.0, -60)
	sh.add_child(span_knock)
	span_bar = Interactable.new("Lift the bar from the door", 2.6, open_span)
	span_bar.position = Vector3(-11.4, 1.0, -60)
	sh.add_child(span_bar)


func open_span() -> void:
	if not span_bar.enabled:
		return
	span_bar.enabled = false
	span_knock.enabled = false
	sh._move_door(span_door, true)
	sh.mark("span_bar")
	GameState.show_message("You lift the bar, and the door opens. The Tide Cistern is on the other side. Now you have a short way back.")


# ====================================================================== the barge of the long water

func build_barge() -> void:
	for i in BARGE_WAY.size() - 1:
		_barge_len += BARGE_WAY[i].distance_to(BARGE_WAY[i + 1])
	var box := BoxShape3D.new()
	box.size = Vector3(4.0, 0.5, 4.0)
	barge = mover(box, BARGE_WAY[0], 0.25)
	var wood := Mats.toon(Color(0.42, 0.30, 0.18), {"outline": 0.012, "grain": 0.4, "grain_scale": 5.0})
	for k in 7:
		sh._part(barge, MeshKit.round_box(Vector3(0.54, 0.4, 4.0 - 0.18 * absf(k - 3)), 0.07), wood, Vector3(-1.71 + k * 0.57, -0.2, 0))
	for sz: float in [-1.45, 1.45]:
		sh._part(barge, MeshKit.round_box(Vector3(4.1, 0.14, 0.26), 0.04), sh._gold, Vector3(0, -0.03, sz))
	# a heron's neck at each end
	for s: float in [-1.0, 1.0]:
		sh._part(barge, MeshKit.tube(MeshKit.bezier(Vector3(s * 1.9, -0.3, 0), Vector3(s * 2.7, 0.2, 0), Vector3(s * 2.0, 1.0, 0), Vector3(s * 2.5, 1.45, 0), 9), [0.2, 0.17, 0.14, 0.12, 0.11, 0.1, 0.1, 0.12, 0.13, 0.05], 8, Vector3.BACK), wood, Vector3.ZERO)
		sh._part(barge, sh._ball, wood, Vector3(s * 2.46, 1.46, 0), Vector3(0.24, 0.17, 0.15))
		sh._part(barge, MeshKit.tube(PackedVector3Array([Vector3(s * 2.6, 1.45, 0), Vector3(s * 3.2, 1.3, 0)]), [0.07, 0.01], 6, Vector3.BACK), sh._gold, Vector3.ZERO)
	var block := CollisionShape3D.new()
	var round_ := CylinderShape3D.new()
	round_.radius = 0.52
	round_.height = 0.36
	block.shape = round_
	block.position = Vector3(0, 0.18, -1.2)
	barge.add_child(block)
	barge_fire = FireTarget.new()
	# (on a block: a bolt thrown from the bank flies at the height of her chest)
	sh._part(barge, MeshKit.column([[0.0, 0.62, 0.62], [0.1, 0.5, 0.5], [0.28, 0.46, 0.46], [0.36, 0.56, 0.56]], 12), sh._trim, Vector3(0, 0, -1.2))
	barge_fire.position = Vector3(0, 0.34, -1.2)
	barge.add_child(barge_fire)
	barge_fire.kindled.connect(func() -> void:
		Sfx.play("stone", -8.0, 0.8)
		if not sh._said.has("barge"):
			sh._said["barge"] = true
			GameState.show_message("The fire in the bowl is burning. The boat is ready to go."))


func _barge_at(d: float) -> Vector3:
	for i in BARGE_WAY.size() - 1:
		var s: float = BARGE_WAY[i].distance_to(BARGE_WAY[i + 1])
		if d <= s:
			return BARGE_WAY[i].lerp(BARGE_WAY[i + 1], d / s)
		d -= s
	return BARGE_WAY[BARGE_WAY.size() - 1]


func aboard(ember: EmberPlayer) -> bool:
	var p: Vector3 = ember.global_position - barge.global_position
	return absf(p.x) < 2.2 and absf(p.z) < 2.2 and p.y > -0.3 and p.y < 2.4


func _tick_barge(delta: float, ember: EmberPlayer) -> void:
	var on: bool = aboard(ember)
	if on and barge_fire.lit and not barge_going and ember.is_on_floor():
		barge_going = true
		barge_goal = 1 if barge_d < _barge_len * 0.5 else 0
	if not on:
		_off_t += delta
		# she is off it: it goes home to whichever side she is on, and waits there
		if _off_t > 1.2:
			barge_going = false
			var side: int = 0 if ember.global_position.z > -145.0 else 1
			barge_d = move_toward(barge_d, 0.0 if side == 0 else _barge_len, delta * 4.0)
	else:
		_off_t = 0.0
		if barge_going:
			barge_d = move_toward(barge_d, _barge_len * barge_goal, delta * BARGE_SPEED)
			if is_equal_approx(barge_d, _barge_len * barge_goal) and barge_goal == 1:
				sh.reach_far_bank()
	var at: Vector3 = _barge_at(barge_d)
	barge.position = Vector3(at.x, -0.12 + 0.05 * sin(sh._clock * 1.3), at.z)


# ====================================================================== every step

func restore() -> void:
	if sh.done("span_bar") or sh.done("l_pike"):
		span_bar.enabled = false
		span_knock.enabled = false
		sh._set_door(span_door, true)
	if sh.done("vestry_gate") or sh.done("k_vestry"):
		vestry_gate.position.y -= 4.0
		keep_wicks("vestry")
	if sh.done("treasury_gate"):
		keep_wicks("treasury")
	if sh.done("piles"):
		sh._relight(barge_fire)


func _physics_process(delta: float) -> void:
	var ember := get_tree().get_first_node_in_group("player") as EmberPlayer
	if ember == null or sh == null:
		return
	# (while a message is up she is held still: so is whatever could carry her off or drop her)
	if GameState.message_text != "":
		return
	mill_t += delta
	_place_buckets()
	_tick_lilies(delta, ember)
	_tick_barge(delta, ember)
	for f: Array in _falls:
		var mi: MeshInstance3D = f[0]
		var k: float = 1.0 + 0.035 * sin(sh._clock * 7.0 + float(f[1]))
		mi.scale = Vector3(k, 1.0, k)
	var p: Vector3 = ember.global_position
	if not sh._tide_high and p.y < -2.0:
		if not sh._said.has("cells_foes") and sh._in(p, 22.0, 46.0, -39.0, -63.0):
			sh._said["cells_foes"] = true
			wake_cells()
		if not sh._said.has("mill_foes") and sh._in(p, 48.0, 72.0, -64.0, -88.0):
			sh._said["mill_foes"] = true
			wake_mill()
