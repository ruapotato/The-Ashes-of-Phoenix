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
const LILY_C := Vector3(-22.5, 0, -87.0)
const LILY_R := 5.6
const MILL_C := Vector3(46.0, 0.2, -65.0)
const MILL_R := 4.2
const MILL_SPEED := 0.36
const BARGE_SPEED := 1.6
const BARGE_WAY: Array[Vector3] = [Vector3(27.0, 0, -106.3), Vector3(25.0, 0, -109.0), Vector3(19.0, 0, -110.2), Vector3(17.6, 0, -112.4), Vector3(21.0, 0, -114.2), Vector3(27.0, 0, -114.0), Vector3(28.0, 0, -116.0), Vector3(25.0, 0, -117.6)]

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


## A sheet of falling water.
func fall(top: Vector3, wide: float, drop: float, along_x: bool) -> void:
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
		var side := Vector3(0, 0, out) if along_x else Vector3(out, 0, 0)
		pts.append(top)
		pts.append(top + side * 1.6 + Vector3(0, -drop * 0.25, 0))
		pts.append(top + side * 2.4 + Vector3(0, -drop * 0.62, 0))
		pts.append(top + side * 2.8 + Vector3(0, -drop, 0))
		var mi: MeshInstance3D = sh._part(sh._root, MeshKit.tube(pts, [Vector2(w * 0.5, 0.05), Vector2(w * 0.49, 0.04), Vector2(w * 0.5, 0.04), Vector2(w * 0.53, 0.05)], 8, Vector3.RIGHT if along_x else Vector3.BACK), m, Vector3.ZERO)
		_falls.append([mi, k * 1.3])
	var foam := Mats.toon(Color(0.8, 0.95, 1.0), {"emission": Color(0.2, 0.35, 0.4), "outline": 0.0})
	for k in int(wide * 2.2):
		var o: float = -wide * 0.5 + 0.2 + k * 0.45
		sh._part(sh._root, sh._ball, foam, top + Vector3(0, -drop + 0.05, 0) + (Vector3(o, 0, 0.3) if along_x else Vector3(0.3, 0, o)), Vector3.ONE * (0.13 + 0.05 * (k % 3)))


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
	sh._link(Vector3(49.5, 0, -33), Vector3(49.5, 0, -37))
	sh._block(Vector3(16, 1.0, 18), Vector3(44, -0.5, -24), sh._stone_dark)
	walls(36, 52, -15, -33, 0.0, 8.4, {"n": [[49.5, 0.0]], "w": [[-22.4, 2.9]]})
	dome(36, 52, -15, -33, 8.4)
	# up in a hook: east, south, and back along the west wall to the opening
	step(44, 52, -19.4, -27.4, 1.45, -0.2)
	step(40.2, 52, -15, -19.4, 2.9, -0.2)
	step(36, 40.2, -15, -28.6, 2.9, -0.2)
	# the water: over the south terrace, into a basin in the crook of the hook, and away under the floor
	var shallow := Mats.toon(Color(0.14, 0.42, 0.50), {"emission": Color(0.03, 0.17, 0.22), "outline": 0.0, "spec": 1.0})
	sh._block(Vector3(3.6, 0.08, 8.6), Vector3(42.1, 0.02, -23.8), shallow, false)
	sh._block(Vector3(4.0, 0.34, 0.4), Vector3(42.1, 0.17, -28.3), sh._trim)
	fall(Vector3(42.1, 2.86, -19.55), 3.2, 2.8, true)
	fall(Vector3(48.4, 2.86, -19.55), 2.6, 1.4, true)
	sh._plaque(Vector3(46.4, 0, -32.2), PI * 0.12, T_WEIR)
	for at: Vector3 in [Vector3(51.7, 3.6, -29.6), Vector3(51.7, 5.4, -20.0), Vector3(44.0, 5.6, -15.3), Vector3(36.3, 6.2, -19.0), Vector3(38.0, 3.4, -32.7)]:
		sh._torch(at)
	sh._fill(Vector3(44, 5.0, -24), 15.0, 1.4)
	sh.pots([Vector3(37.0, 0, -31.9), Vector3(38.0, 0, -32.2), Vector3(51.2, 2.9, -15.8), Vector3(36.8, 2.9, -15.9)])
	for p: Vector3 in [Vector3(48.0, 1.5, -23.4), Vector3(46.0, 3.0, -17.0), Vector3(38.0, 3.0, -21.0)]:
		var s := Sunstone.new()
		s.value = 5
		s.position = p
		sh.add_child(s)
	sh._safe(36, 52, -28.7, -33, Vector3(48.6, 0.3, -31.0))
	sh._safe(36, 40.2, -15, -28.6, Vector3(38.2, 3.2, -22.4))
	sh._say_once("weir", 36, 52, -28.7, -33, "Flick: \"We have to climb these steps. They're wet, so be careful. Jump, grab the edge, and pull yourself up.\"")
	sh._spawn("cinderling", Vector3(42.0, 0.3, -30.5))
	sh._spawn("cinderling", Vector3(48.5, 1.8, -23.0))
	sh._spawn("moth", Vector3(43.0, 5.6, -21.0))
	# (the opening is level with the lane between two lamps, not with a lamp)
	# the far side of the opening is the east wall of the Hall of the Lamp, and nothing under it but the pool
	sh._link(Vector3(33.0, 2.9, -22.4), Vector3(35.0, 2.9, -22.4))


# ====================================================================== the lily stair

func build_lilies() -> void:
	# out of the crypt's west wall, by a passage that floods with it
	sh._block(Vector3(2.98, 1.0, 6.0), Vector3(-10.5, LOW - 0.5, -78.5), sh._stone_dark)
	sh._wall(-13, -9, -75.0, true, LOW - 1.0, -0.05)
	sh._wall(-13, -9, -82.0, true, LOW - 1.0, -0.05)
	sh._block(Vector3(2.2, 0.5, 6.0), Vector3(-11, LOW + 3.45, -78.5), sh._stone_dark)
	sh._tide_water(-13, -9, -75.5, -81.5)
	glim(Vector3(-11, LOW + 2.6, -78.5))
	walls(-32, -13, -77, -97, LOW - 5.4, 5.6, {"e": [[-79.5, LOW, 3.2]], "s": [[-15.5, 0.0]]})
	for q: Array in [[-32.0, -77.0, -1.0, 1.0], [-32.0, -97.0, -1.0, -1.0], [-13.0, -97.0, 1.0, -1.0]]:
		cut_corner(q[0], q[1], q[2], q[3], 5.0, LOW - 5.4, 5.6)
	dome(-32, -13, -77, -97, 5.6)
	# (its own water: the walls above go down into it)
	var level: float = LOW - 0.7
	sh._block(Vector3(19, 0.1, 20), Vector3(-22.5, level, -87), sh._water, false)
	sh._block(Vector3(19, 1.0, 20), Vector3(-22.5, level - 4.2, -87), sh._stone_dark, false)
	sh._pools.append([Rect2(-32, -97, 19, 20), level - 0.6])
	var glow := OmniLight3D.new()
	glow.light_color = Color(0.2, 0.8, 0.9)
	glow.light_energy = 1.4
	glow.omni_range = 14.0
	glow.position = Vector3(-22.5, level + 1.0, -87)
	sh.add_child(glow)
	# the landing at the foot, and the one over it that she is climbing to
	step(-17.4, -13, -77, -84.6, LOW, LOW - 4.0)
	sh._block(Vector3(8.6, 0.6, 2.9), Vector3(-17.3, -0.3, -78.45), sh._stone)
	sh._block(Vector3(8.8, 0.2, 3.1), Vector3(-17.3, -0.14, -78.45), sh._trim, false)
	for x: float in [-21.2, -17.6]:
		sh._part(sh._root, MeshKit.tube(PackedVector3Array([Vector3(x, -2.2, -77.1), Vector3(x, -0.6, -79.4)]), [0.12, 0.3], 7, Vector3.RIGHT), sh._trim, Vector3.ZERO)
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
	sh._plaque(Vector3(-13.9, LOW, -83.6), -PI * 0.5, T_LILY)
	for at: Vector3 in [Vector3(-13.3, LOW + 3.0, -84.6), Vector3(-22.0, -0.6, -96.7), Vector3(-31.7, 0.6, -87.0), Vector3(-19.4, 3.2, -77.3)]:
		sh._torch(at)
	sh._fill(Vector3(-22.5, 0.5, -87), 15.0, 1.5)
	sh.pots([Vector3(-13.7, 0.0, -78.9)])
	sh._low_safe(-17.4, -13, -77, -84.6, Vector3(-14.6, LOW + 0.3, -80.6))
	sh._safe(-21.6, -13, -77, -79.9, Vector3(-16.0, 0.3, -78.2))
	sh._say_once("lily", -17.4, -13, -77, -84.6, "Flick: \"Look, big stone flowers! Wait, that one just moved. I think they sink, so don't stand on them for long.\"", true)
	sh._link(Vector3(-15.5, 0, -77), Vector3(-15.5, 0, -75))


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
	vestry_gate = sh._gate(Vector3(17.5, LOW, -48), false)
	build_wicks("vestry", Vector3(13.6, LOW, -48), vestry_gate)
	sh._plaque(Vector3(16.3, LOW, -45.4), PI + 0.3, T_WICKS)
	sh._block(Vector3(16, 1.0, 16), Vector3(26, LOW - 0.5, -45), sh._stone)
	walls(18, 34, -37, -53, LOW - 1.0, -0.98, {"w": [[-48.0, LOW, 3.2]], "n": [[28.0, LOW, 3.2]]}, ["n", "s", "e", "w"])
	sh._block(Vector3(16.4, 0.3, 16.4), Vector3(26, -1.1, -45), sh._roof, false)
	# squat piers in rows, joined by low arches; stone cots between them
	for x: float in [22.0, 26.0, 30.0]:
		for z: float in [-40.6, -45.0, -49.4]:
			var body := StaticBody3D.new()
			body.position = Vector3(x, LOW, z)
			sh._part(body, MeshKit.column([[0.0, 0.62, 0.62], [0.3, 0.46, 0.46], [2.2, 0.42, 0.42], [2.8, 0.7, 0.7], [3.15, 0.95, 0.95]], 12), sh._trim, Vector3.ZERO)
			var cs := CollisionShape3D.new()
			var cyl := CylinderShape3D.new()
			cyl.radius = 0.46
			cyl.height = 3.2
			cs.shape = cyl
			cs.position.y = 1.6
			body.add_child(cs)
			sh.add_child(body)
	for z: float in [-40.6, -45.0, -49.4]:
		sh._block(Vector3(15.8, 0.34, 0.5), Vector3(26, LOW + 2.98, z), sh._trim, false)
	for q: Vector3 in [Vector3(32.8, 0, -39.0), Vector3(32.8, 0, -43.0), Vector3(32.8, 0, -47.0), Vector3(20.0, 0, -38.2), Vector3(24.0, 0, -38.2)]:
		var long_z: bool = q.x > 32.0
		sh._block(Vector3(1.2, 0.5, 2.2) if long_z else Vector3(2.2, 0.5, 1.2), q + Vector3(0, LOW + 0.25, 0), sh._stone_dark)
		sh._block(Vector3(1.0, 0.16, 0.5) if long_z else Vector3(0.5, 0.16, 1.0), q + Vector3(0, LOW + 0.56, 0) + (Vector3(0, 0, -0.75) if long_z else Vector3(-0.75, 0, 0)), sh._trim, false)
	# what the tide has left standing on the floor
	var wet := Mats.toon(Color(0.14, 0.38, 0.44), {"emission": Color(0.02, 0.12, 0.15), "outline": 0.0, "spec": 1.0})
	for q: Array in [[Vector3(24.2, 0, -43.0), 1.7], [Vector3(28.4, 0, -47.2), 1.3], [Vector3(20.4, 0, -47.0), 1.0], [Vector3(30.8, 0, -41.0), 1.2]]:
		sh._part(sh, MeshKit.column([[0.0, float(q[1]), float(q[1]) * 0.8], [0.012, float(q[1]), float(q[1]) * 0.8]], 20), wet, (q[0] as Vector3) + Vector3(0, LOW, 0))
	for q: Vector3 in [Vector3(24.0, LOW + 2.4, -45.0), Vector3(30.0, LOW + 2.4, -51.0), Vector3(28.0, LOW + 2.4, -39.4)]:
		glim(q, 1.5, 8.0)
	sh._tide_water(18, 34, -37, -53)
	var keep: Node3D = sh._root
	var low := Node3D.new()
	low.position.y = LOW
	sh.add_child(low)
	sh._root = low
	sh.pots([Vector3(33.2, 0, -51.9), Vector3(32.3, 0, -52.2), Vector3(18.8, 0, -38.0), Vector3(18.8, 0, -52.1)])
	sh._root = keep
	sh._plaque(Vector3(20.6, LOW, -51.8), 0.35, T_CELLS)
	sh._low_safe(18, 34, -37, -53, Vector3(19.4, LOW + 0.3, -48.0))
	sh._say_once("cells", 18, 33, -38, -52, "Flick: \"People slept down here? I wouldn't like that. What if the water came up in the middle of the night?\"", true)
	# north, then east, to the mill
	sh._block(Vector3(4.0, 1.0, 7.0), Vector3(28, LOW - 0.5, -56.5), sh._stone_dark)
	sh._block(Vector3(7.0, 1.0, 4.0), Vector3(33.5, LOW - 0.5, -58), sh._stone_dark)
	sh._wall(-61, -53, 25.5, false, LOW - 1.0, -1.02)
	sh._wall(-56, -54, 30.5, false, LOW - 1.0, -1.02)
	sh._wall(25, 37, -60.5, true, LOW - 1.0, -1.02)
	sh._wall(30, 36.9, -55.5, true, LOW - 1.0, -1.02)
	sh._block(Vector3(11.8, 0.3, 7.0), Vector3(31.0, -1.12, -57.2), sh._roof, false)
	sh._tide_water(26, 30, -53, -60)
	sh._tide_water(30, 37, -56, -60)
	sh._low_safe(26, 37, -53, -60, Vector3(28.0, LOW + 0.3, -58.0))
	glim(Vector3(28.0, LOW + 2.6, -58.0))


## The cells' company comes when the water is out, like that of the well.
func wake_cells() -> void:
	for q: Array in [["cinderling", Vector3(28, 0.3, -43)], ["cinderling", Vector3(24, 0.3, -50.5)], ["cinderling", Vector3(31.4, 0.3, -51)], ["cinderling", Vector3(20.2, 0.3, -42.8)]]:
		sh._low_foes.append(sh._spawn(q[0], (q[1] as Vector3) + Vector3(0, LOW, 0)))


# ====================================================================== the mill

func build_mill() -> void:
	sh._block(Vector3(18, 1.0, 20), Vector3(46, LOW - 0.5, -65), sh._stone_dark)
	walls(37, 55, -55, -75, LOW - 1.0, 9.4, {"w": [[-71.0, 2.7, 3.2], [-58.0, LOW, 3.2]]})
	for q: Array in [[55.0, -55.0, 1.0, 1.0], [55.0, -75.0, 1.0, -1.0]]:
		cut_corner(q[0], q[1], q[2], q[3], 3.4, LOW, 9.4)
	dome(37, 55, -55, -75, 9.4)
	# the race it stands in: a channel in the floor, and the water that turns it coming down the east wall
	var shallow := Mats.toon(Color(0.14, 0.42, 0.50), {"emission": Color(0.03, 0.17, 0.22), "outline": 0.0, "spec": 1.0})
	sh._block(Vector3(17.6, 0.06, 3.4), Vector3(46, LOW + 0.02, MILL_C.z), shallow, false)
	sh._block(Vector3(4.2, 0.4, 2.4), Vector3(53.0, 6.2, MILL_C.z), sh._stone_dark)
	fall(Vector3(51.0, 6.3, MILL_C.z), 2.0, 10.4, false)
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
	sh._block(Vector3(18, 0.6, 6.6), Vector3(46, 2.4, -71.7), sh._stone)
	sh._block(Vector3(18, 0.2, 6.8), Vector3(46, 2.56, -71.7), sh._trim, false)
	for x: float in [40.0, 46.0, 52.0]:
		sh._block(Vector3(0.8, 6.4, 0.8), Vector3(x, LOW + 3.2, -69.4), sh._trim)
	sh._block(Vector3(3.2, 1.0, 4.0), Vector3(34.6, 2.2, -71.0), sh._stone_dark)
	for z: float in [-73.5, -68.5]:
		sh._block(Vector3(2.0, 3.6, 1.0), Vector3(35.0, 4.4, z), sh._stone_dark)
	sh._block(Vector3(2.0, 0.4, 5.0), Vector3(35.0, 6.1, -71.0), sh._roof, false)
	sh._plaque(Vector3(40.4, LOW, -60.8), PI * 0.75, T_MILL)
	for at: Vector3 in [Vector3(37.3, LOW + 3.2, -62.0), Vector3(46.0, LOW + 3.2, -55.3), Vector3(54.7, LOW + 3.4, -61.0), Vector3(37.3, 5.6, -66.0), Vector3(46.0, 5.8, -74.7), Vector3(51.0, 5.8, -74.7)]:
		sh._torch(at)
	sh._fill(Vector3(46, 2.0, -64), 18.0, 1.7)
	var keep: Node3D = sh._root
	var low := Node3D.new()
	low.position.y = LOW
	sh.add_child(low)
	sh._root = low
	sh.pots([Vector3(38.2, 0, -73.8), Vector3(39.1, 0, -74.1), Vector3(47.8, 0, -56.0), Vector3(52.6, 0, -73.0)])
	sh._root = keep
	sh.pots([Vector3(38.0, 2.7, -74.2), Vector3(38.9, 2.7, -74.3)])
	sh._low_safe(37, 55, -55, -75, Vector3(39.6, LOW + 0.3, -58.0))
	sh._safe(37, 55, -68.4, -75, Vector3(43.0, 3.0, -71.4))
	sh._say_once("mill", 37, 55, -55, -67, "Flick: \"That's the biggest wheel I've ever seen! Get on at the bottom, and get off at the top. Can we go around twice?\"", true)


func _place_buckets() -> void:
	for i in buckets.size():
		var a: float = mill_t * MILL_SPEED + i * TAU / 6.0 - PI * 0.5
		buckets[i].position = MILL_C + Vector3(cos(a) * MILL_R, sin(a) * MILL_R, 0)
	_wheel.rotation.z = mill_t * MILL_SPEED + PI / 6.0


func wake_mill() -> void:
	for q: Array in [["cinderling", Vector3(43, 0.3, -60)], ["cinderling", Vector3(50, 0.3, -59)], ["moth", Vector3(50, 4.6, -62)]]:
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
			GameState.show_message("The fire in the bowl is burning. The boat is ready to go.\n\nStep onto it, and it will leave."))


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
			var side: int = 0 if ember.global_position.z > -112.0 else 1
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
		if not sh._said.has("cells_foes") and sh._in(p, 18.0, 34.0, -37.0, -53.0):
			sh._said["cells_foes"] = true
			wake_cells()
		if not sh._said.has("mill_foes") and sh._in(p, 37.0, 55.0, -55.0, -75.0):
			sh._said["mill_foes"] = true
			wake_mill()
