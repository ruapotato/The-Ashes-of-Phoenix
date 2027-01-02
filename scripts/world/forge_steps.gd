class_name ForgeSteps
extends Node3D
## The rooms between: what lies between a key and its lock in the Pyre Forge. (forge.gd builds the rest.)
##
##   THE ASH YARD    (y 0)   behind the Smith's Rest: heaps of old clinker, crossed first on the ground, and once
##                           more, much later, from a balcony at its north wall
##   THE HAMMERS     (y 0)   an L of a passage under three trip-hammers that nobody told to stop; out by a barred
##                           door into the Anvil Court
##   THE LADLE CHAIN (y 0)   ladles going round and round over the slag: get on, get off, and hop the wall they
##                           pass under
##   THE CASTING FLOOR (y 0) round; the channels in the floor run hot, and there is company
##   THE COLD STACK  (y 9 to 4.5)  the way down from the chimney tops, on the wing, round a great chimney
##   THE HOIST SHAFT (y -4 to 6.5) the way up from the undercroft, ledge by ledge
##   THE CRANE       (y 6.5) a broken gantry high over the Slag Race, which she has crossed on stones and walked
##                           under by then
## and the smaller works inside older rooms: the shelves over the Smith's Wall, the bellows of the firebox,
## the breathing boards of the Bellows Loft.

const T_YARD := "THE ASH YARD\n\nHot ash."
const T_HAMMERS := "THE HAMMERS\n\nStand clear when they shake."
const T_CHAIN := "THE LADLE CHAIN\n\nLow walls ahead."
const T_CAST := "THE CASTING FLOOR\n\nDARK: walk. ORANGE: get off. WHITE: burns."
const T_HOIST := "THE LIFT SHAFT\n\nOut of order."

const LADLES := 6
const LADLE_SPEED := 2.3
const LADLE_R := 1.3
const CHAIN_BOX := Rect2(82.5, -98.2, 12.7, 12.0)       # the loop the ladles travel, corner to corner
const CAST := Vector3(43.0, 0, -94.0)
const CAST_R := 13.0
const CAST_RING := 7.4       # the round channel
const HOT_EVERY := 6.4       # seconds from one pour to the next
const STACK := Vector3(-27.5, 0, -101.0)
const CRANE_Y := 6.5

var f: Forge
var loop_door: StaticBody3D
var loop_bar: Interactable
var _crane_said := false
var _crane_wait: Array = []      # the gantry's foes, there and still until she is up on it
var hammers: Array = []         # {body, shape, at, t, hurt}
var _cams: Node3D
var ladles: Array[AnimatableBody3D] = []
var _chain_t := 0.0
var _loop: PackedVector3Array = []
var _loop_len := 0.0
var _hot_mat: ShaderMaterial
var _hot_light: OmniLight3D
var cast_t := 0.0
var pump_board: AnimatableBody3D
var _pump_t := 9.0
var _air := 0.0
var heat := 0.0
var _coals: ShaderMaterial
var _coal_light: OmniLight3D
var boards: Array[AnimatableBody3D] = []
var _board_t := 0.0


func _init(forge: Forge) -> void:
	f = forge
	name = "Steps"


# ====================================================================== building helpers

## A room of any height, with doorways (4 m wide, 3.6 m high) at any height in its walls, under iron trusses.
## doors: {"n": [[x, y], ...], ...}. The caller lays the floor.
func tall_room(x0: float, x1: float, zs: float, zn: float, y0: float, h: float, doors: Dictionary, piers: bool = true) -> void:
	for side: String in ["n", "s", "e", "w"]:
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
			f._wall(start, c - 2.0, fixed, along_x, y0, h)
			var y: float = y0
			while i < cuts.size() and is_equal_approx(cuts[i][0], c):
				var sill: float = cuts[i][1]
				if sill > y + 0.05:
					f._wall(c - 2.0, c + 2.0, fixed, along_x, y, sill)
				y = sill + 3.6
				f._arch(Vector3(c, sill, fixed) if along_x else Vector3(fixed, sill, c), along_x)
				i += 1
			f._wall(c - 2.0, c + 2.0, fixed, along_x, y, h)
			start = c + 2.0
		f._wall(start, b, fixed, along_x, y0, h)
		if not piers:
			continue
		# flat piers up the walls, clear of the doors, and a course of stone round the top
		var from: float = x0 if along_x else zn
		var to: float = x1 if along_x else zs
		var inward: float = 1.0 if side == "s" or side == "e" else -1.0
		var face: float = fixed - inward * 0.62
		var n: int = maxi(2, int(round((to - from) / 5.0)))
		for k in n + 1:
			var at: float = clampf(lerpf(from, to, float(k) / n), from + 0.35, to - 0.35)
			if cuts.any(func(q: Array) -> bool: return absf(float(q[0]) - at) < 2.9):
				continue
			f._block(Vector3(0.7, h - y0 - 0.1, 0.34) if along_x else Vector3(0.34, h - y0 - 0.1, 0.7), Vector3(at, (y0 + h) * 0.5, face) if along_x else Vector3(face, (y0 + h) * 0.5, at), f._trim, false)
		f._block(Vector3(to - from, 0.45, 0.42) if along_x else Vector3(0.42, 0.45, to - from), Vector3((from + to) * 0.5, h - 0.5, face) if along_x else Vector3(face, h - 0.5, (from + to) * 0.5), f._trim, false)
	f._block(Vector3(x1 - x0 + 2.0, 0.4, zs - zn + 2.0), Vector3((x0 + x1) * 0.5, h + 0.2, (zs + zn) * 0.5), f._roof_mat, false)
	# trusses: a tie beam, two rafters and a post
	var long_x: bool = x1 - x0 > zs - zn
	var span: float = (zs - zn) if long_x else (x1 - x0)
	var run: float = (x1 - x0) if long_x else (zs - zn)
	var count: int = maxi(1, int(round(run / 5.5)))
	for k in count:
		var hold := Node3D.new()
		var along: float = (k + 0.5) / count
		hold.position = Vector3(lerpf(x0, x1, along), h - 1.9, (zs + zn) * 0.5) if long_x else Vector3((x0 + x1) * 0.5, h - 1.9, lerpf(zn, zs, along))
		hold.rotation.y = PI * 0.5 if long_x else 0.0
		f._root.add_child(hold)
		var half: float = span * 0.5
		f._part(hold, MeshKit.tube(PackedVector3Array([Vector3(-half, 0, 0), Vector3(half, 0, 0)]), [0.13, 0.13], 6, Vector3.UP), f._iron, Vector3.ZERO)
		for sx: float in [-1.0, 1.0]:
			f._part(hold, MeshKit.tube(PackedVector3Array([Vector3(sx * half, 0.05, 0), Vector3(0, 1.75, 0)]), [0.11, 0.11], 6, Vector3.UP), f._iron, Vector3.ZERO)
			f._part(hold, MeshKit.tube(PackedVector3Array([Vector3(sx * half * 0.5, 0, 0), Vector3(0, 1.7, 0)]), [0.06, 0.06], 6, Vector3.UP), f._iron, Vector3.ZERO)
		f._part(hold, MeshKit.tube(PackedVector3Array([Vector3(0, 0, 0), Vector3(0, 1.8, 0)]), [0.09, 0.09], 6, Vector3.RIGHT), f._iron, Vector3.ZERO)


## Cuts a corner off a square room: a wall set across it. sx, sz: which corner (+1 east / south).
func cut_corner(x: float, z: float, sx: float, sz: float, cut: float, h: float = Dungeon.H) -> void:
	var mid := Vector3(x - sx * cut * 0.5, h * 0.5 - 0.02, z - sz * cut * 0.5)
	var out := Vector3(sx, 0, sz).normalized()
	var yaw: float = atan2(out.x, out.z)
	var body: Node3D = f._block(Vector3(cut * sqrt(2.0) + 0.9, h - 0.04, 1.0), mid + out * 0.5, f.across(f._stone_dark, sx * sz))
	body.rotation.y = yaw
	# (what hung on the wall behind it would stick out through its edge)
	for c: Array in f._cloths:
		if c[0] == f._root and is_equal_approx(c[1], x) and (z - float(c[2])) * sz < cut + 0.6 and (z - float(c[2])) * sz > 0.0 and c[3] != null:
			(c[3] as Node).queue_free()
			(c[4] as Node).queue_free()
			c[3] = null
	f._block(Vector3(cut * sqrt(2.0) + 0.5, 0.5, 0.36), Vector3(mid.x, 0.25, mid.z) - out * 0.06, f._trim, false).rotation.y = yaw
	f._block(Vector3(cut * sqrt(2.0) + 0.5, 0.4, 0.4), Vector3(mid.x, h - 1.2, mid.z) - out * 0.06, f._trim, false).rotation.y = yaw


## A stone ledge: a slab with a worn edge, on a pier down to `foot`, or on brackets if foot is above its top.
func ledge(x0: float, x1: float, zs: float, zn: float, top: float, foot: float = 99.0) -> void:
	var c := Vector3((x0 + x1) * 0.5, top - 0.25, (zs + zn) * 0.5)
	f._block(Vector3(x1 - x0, 0.5, zs - zn), c, f._stone)
	f._block(Vector3(x1 - x0 + 0.16, 0.16, zs - zn + 0.16), c + Vector3(0, 0.06, 0), f._trim, false)
	if foot < top - 0.5:
		f._block(Vector3(x1 - x0 - 0.5, top - 0.5 - foot, zs - zn - 0.5), Vector3(c.x, (top - 0.5 + foot) * 0.5, c.z), f._stone_dark)


## A long roofed passage with a rib every few metres.
func passage(x0: float, x1: float, zs: float, zn: float, along_z: bool) -> void:
	f._hall(x0, x1, zs, zn, along_z)
	var run: float = (zs - zn) if along_z else (x1 - x0)
	var n: int = int(run / 3.6)
	for k in n:
		var t: float = (k + 0.5) / n
		var hold := Node3D.new()
		hold.position = Vector3((x0 + x1) * 0.5, 0, lerpf(zn, zs, t)) if along_z else Vector3(lerpf(x0, x1, t), 0, (zs + zn) * 0.5)
		hold.rotation.y = 0.0 if along_z else PI * 0.5
		f._root.add_child(hold)
		var rib := PackedVector3Array()
		var radii: Array = []
		rib.append(Vector3(-1.95, 0, 0))
		radii.append(0.24)
		for i in 9:
			var a: float = PI * i / 8.0
			rib.append(Vector3(-cos(a) * 1.92, 3.1 + sin(a) * 1.5, 0))
			radii.append(0.2)
		rib.append(Vector3(1.95, 0, 0))
		radii.append(0.24)
		f._part(hold, MeshKit.tube(rib, radii, 7, Vector3.BACK), f._trim, Vector3.ZERO)
		# a torch in every other bay, now on one wall and now on the other: it is a long way, and was a black one
		if k % 2 == 1:
			var u: float = float(k) / n
			var side: float = 1.0 if k % 4 == 1 else -1.0
			if along_z:
				f._torch(Vector3((x0 + x1) * 0.5 + side * ((x1 - x0) * 0.5 - 0.2), 3.0, lerpf(zn, zs, u)))
			else:
				f._torch(Vector3(lerpf(x0, x1, u), 3.0, (zs + zn) * 0.5 + side * ((zs - zn) * 0.5 - 0.2)))


func mover(size: Vector3) -> AnimatableBody3D:
	var b := AnimatableBody3D.new()
	b.sync_to_physics = false
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	cs.position.y = -size.y * 0.5
	b.add_child(cs)
	return b


func lamp(at: Vector3, energy: float, reach: float, col: Color = Color(1.0, 0.6, 0.3)) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = col
	l.light_energy = energy
	l.omni_range = reach
	l.position = at
	f._root.add_child(l)
	return l


## A heap of dead clinker she can stand on or behind.
func heap(at: Vector3, r: float, h: float, seed_: int) -> void:
	var body := StaticBody3D.new()
	body.position = at
	body.rotation.y = seed_ * 1.7
	var mesh: ArrayMesh = MeshKit.blob(seed_, 0.22, 1.7, 0.5)
	var soot := Mats.toon(Color(0.20, 0.17, 0.18), {"outline": 0.012, "grain": 0.55, "grain_scale": 3.4, "spec": 0.0, "color2": Color(0.11, 0.09, 0.10), "gradient": 1.0})
	f._part(body, mesh, soot, Vector3(0, h * 0.28, 0), Vector3(r, h * 0.74, r * 0.86))
	var ember_ := Mats.toon(Color(0.5, 0.16, 0.06), {"emission": Color(0.9, 0.22, 0.03), "outline": 0.0})
	for k in 6:
		var a: float = k * 1.05 + seed_
		f._part(body, MeshKit.blob(seed_ + k + 3, 0.3, 2.2), ember_ if k % 3 == 0 else soot, Vector3(cos(a) * r * 0.95, 0.1, sin(a) * r * 0.84), Vector3.ONE * (0.16 + 0.07 * (k % 3)))
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = r * 0.82
	cyl.height = h
	cs.shape = cyl
	cs.position.y = h * 0.5
	body.add_child(cs)
	f._root.add_child(body)


## A cold flue coming up through a floor and on through the roof: brick, banded, black with old smoke.
func stub(at: Vector3, h: float) -> void:
	var body := StaticBody3D.new()
	body.position = at
	var brick := Mats.toon(Color(0.36, 0.22, 0.19), {"outline": 0.0, "tile_size": 0.8, "grain": 0.4, "grain_scale": 2.4, "rim": 0.0, "color2": Color(0.12, 0.09, 0.10), "gradient": 1.0})
	f._part(body, MeshKit.column([[0.0, 1.55, 1.55], [0.3, 1.6, 1.6], [0.45, 1.3, 1.3], [h * 0.5, 1.2, 1.2], [h + 3.0, 1.08, 1.08]], 16), brick, Vector3.ZERO)
	for y: float in [1.3, h * 0.45, h * 0.8]:
		f._part(body, MeshKit.ring(1.27, 1.27, Vector2(0.06, 0.14), 24, 6), f._iron, Vector3(0, y, 0))
	# the soot door
	var way := Vector3(sin(at.x), 0, cos(at.x))
	var turn := Basis(Vector3.UP, atan2(way.x, way.z))
	f._part(body, MeshKit.round_box(Vector3(1.0, 1.2, 0.3), 0.05, 0.02, 3), f._trim, way * 1.2 + Vector3(0, 2.1, 0)).basis = turn
	f._part(body, MeshKit.round_box(Vector3(0.74, 0.94, 0.12), 0.05, 0.02, 4), f._iron, way * 1.36 + Vector3(0, 2.1, 0)).basis = turn
	for y: float in [1.82, 2.38]:
		f._part(body, MeshKit.round_box(Vector3(0.8, 0.09, 0.08), 0.02), ForgeProps.rust(), way * 1.42 + Vector3(0, y, 0)).basis = turn
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 1.32
	cyl.height = h
	cs.shape = cyl
	cs.position.y = h * 0.5
	body.add_child(cs)
	f._root.add_child(body)


# ====================================================================== the shelves over the Smith's Wall

## A wall of shelves across the room, from the south-west to the north-east: up on this side, down on that.
func build_shelves() -> void:
	var a := Vector3(-33.7, 0, -19.8)
	var b := Vector3(-26.4, 0, -42.2)
	var dir: Vector3 = (b - a).normalized()
	var east := Vector3(-dir.z, 0, dir.x)
	if east.x < 0.0:
		east = -east
	var yaw: float = atan2(east.x, east.z)
	var mid := Vector3(-29.4, 0, -33.0)              # (where the shelves are counted from)
	var half_way: Vector3 = (a + b) * 0.5
	var wood := Mats.toon(Color(0.34, 0.21, 0.13), {"outline": 0.012, "grain": 0.35, "grain_scale": 5.0})
	f._block(Vector3(a.distance_to(b), 4.4, 1.2), half_way + Vector3(0, 2.2, 0), f._stone_dark).rotation.y = yaw
	f._block(Vector3(a.distance_to(b), 0.22, 1.5), half_way + Vector3(0, 4.33, 0), f._trim, false).rotation.y = yaw
	# on the east face, planks deep enough to stand on
	for s: Array in [[-5.6, 1.5, 3.4], [-1.4, 3.0, 3.2], [3.4, 1.5, 3.2]]:
		var at: Vector3 = mid + dir * float(s[0]) + east * 1.35
		var top: float = s[1]
		var w: float = s[2]
		f._block(Vector3(w, 0.24, 1.6), at + Vector3(0, top - 0.12, 0), wood).rotation.y = yaw
		for sx: float in [-1.0, 1.0]:
			f._block(Vector3(0.2, top - 0.24, 0.2), at + dir * (sx * (w * 0.5 - 0.25)) + east * 0.5 + Vector3(0, (top - 0.24) * 0.5, 0), wood)
	# what she kept on them
	f._prop(ForgeProps.bellows(0.6), mid + dir * 4.4 + east * 1.2 + Vector3(0, 1.5, 0), yaw + 0.5)
	f._prop(ForgeProps.tub(Color(0.10, 0.09, 0.09), Color(0, 0, 0), 0.75), mid + dir * -6.7 + east * 1.25 + Vector3(0, 1.5, 0))
	f._prop(ForgeProps.anvil(0.7), mid + dir * -0.2 + east * 1.2 + Vector3(0, 3.0, 0), yaw + 0.3)
	lamp(mid + east * 2.4 + Vector3(0, 3.6, 0), 1.6, 8.0)
	for k: float in [-5.5, 5.0]:            # and two torches on the blind side of it
		var hold := Node3D.new()
		hold.position = mid + dir * k - east * 0.72 + Vector3(0, 3.0, 0)
		f._root.add_child(hold)
		var keep: Node3D = f._root
		f._root = hold
		f._torch(Vector3.ZERO)
		f._root = keep


# ====================================================================== the ash yard

func build_yard() -> void:
	f._block(Vector3(24, 1.0, 24), Vector3(-32, -0.5, -76), f._stone_dark)
	tall_room(-44, -20, -64, -88, 0.0, 12.0, {"s": [[-38.0, 0.0], [-22.3, 0.0]], "n": [[-23.0, 4.5]]})
	cut_corner(-44, -88, -1, -1, 6.0, 12.0)
	f._hall(-40, -36, -62, -64, true)
	f._hall(-24.3, -20.3, -60, -64, true)
	# the balcony under the way in from the Cold Stack
	ledge(-28, -20, -84.6, -88, 4.5)
	for x: float in [-27.4, -20.8]:
		f._block(Vector3(0.6, 4.0, 0.6), Vector3(x, 2.0, -85.2), f._trim)
	# heaps, high and low
	heap(Vector3(-36.6, 0, -71.4), 1.9, 1.5, 3)
	heap(Vector3(-30.8, 0, -77.2), 2.6, 1.7, 7)
	heap(Vector3(-37.4, 0, -80.6), 1.7, 1.1, 11)
	heap(Vector3(-25.6, 0, -69.4), 1.5, 1.0, 5)
	heap(Vector3(-22.6, 0, -78.4), 1.7, 1.3, 13)
	# and drifts of it against the walls, higher than she is
	heap(Vector3(-42.6, 0, -76.4), 2.4, 2.6, 17)
	heap(Vector3(-42.2, 0, -73.4), 1.7, 1.6, 19)
	heap(Vector3(-31.4, 0, -86.6), 2.2, 2.2, 23)
	heap(Vector3(-34.6, 0, -86.8), 1.6, 1.3, 29)
	f.dress_.hoop(Vector3(-32.0, 6.4, -74.6), 12.0, 1.8, 4.2, 20.0)
	f.dress_.chains(Vector3(-39.4, 0, -84.0), 12.0, 5.0, 1)
	f.dress_.wheel(Vector3(-20.1, 5.6, -68.6), -PI * 0.5, 1.6)
	f._plate(Vector3(-33.0, 0, -65.0), PI, T_YARD)
	for q: Array in [[Vector3(-43.4, 3.0, -69.0)], [Vector3(-43.4, 4.0, -79.4)], [Vector3(-20.6, 3.0, -73.0)], [Vector3(-33.6, 4.2, -87.4)], [Vector3(-28.3, 6.8, -87.4)], [Vector3(-20.6, 6.8, -84.0)]]:
		f._torch(q[0])
	f._gems([Vector3(-30.8, 1.8, -77.2), Vector3(-36.6, 1.6, -71.4)], 5)
	f.pots([Vector3(-42.4, 0, -65.0), Vector3(-21.0, 0, -86.9), Vector3(-21.9, 0, -87.1), Vector3(-25.6, 4.5, -87.2)])
	f.zone(-44, -20, -64, -88, Vector3(-38.0, 0.3, -65.4))
	f._pack("yard", -44, -20, -66.5, -88, [["c", Vector3(-33.0, 0.3, -81.0)], ["sinker", Vector3(-37.5, 0.05, -76.0)], ["s", Vector3(-22.0, 0.1, -73.6)]])
	f._say(-44, -20, -64, -68.5, "Flick: \"This is where they threw the old ash. Careful, some of it is still burning. And I think it's moving!\"")


# ====================================================================== the hammers

func build_hammers() -> void:
	f._block(Vector3(11.4, 1.0, 12), Vector3(-18.7, -0.5, -54), f._stone)
	tall_room(-24.4, -13, -48, -60, 0.0, 7.0, {"n": [[-22.3, 0.0]], "s": [[-16.0, 0.0]]}, false)
	# the works fill the inside of the bend, behind a wall too high to climb
	f._block(Vector3(0.5, 2.3, 7.0), Vector3(-19.2, 1.15, -56.6), f._stone_dark)
	f._block(Vector3(6.4, 2.3, 0.5), Vector3(-16.0, 1.15, -53.2), f._stone_dark)
	f._block(Vector3(0.7, 0.2, 7.1), Vector3(-19.2, 2.34, -56.6), f._trim, false)
	f._block(Vector3(6.5, 0.2, 0.7), Vector3(-16.0, 2.34, -53.2), f._trim, false)
	_cams = Node3D.new()
	_cams.position = Vector3(-16.4, 2.6, -56.6)
	f._root.add_child(_cams)
	f._part(_cams, MeshKit.column([[-3.2, 0.34, 0.34], [3.2, 0.34, 0.34]], 12), ForgeProps.rust(), Vector3.ZERO).rotation.x = PI * 0.5
	f._part(_cams, MeshKit.ring(1.7, 1.7, Vector2(0.16, 0.3), 26), f._iron, Vector3(0, 0, 0.9)).rotation.x = PI * 0.5
	for k in 6:
		f._part(_cams, MeshKit.round_box(Vector3(3.3, 0.16, 0.14), 0.04), f._iron, Vector3(0, 0, 0.9)).rotation.z = k * PI / 6.0
	for k in 3:
		f._part(_cams, MeshKit.round_box(Vector3(0.5, 1.9, 0.5), 0.08), ForgeProps.rust(), Vector3(0, 0, -2.2 + k * 0.9)).rotation.z = k * 1.1
	# the hammers: two over the first leg, one over the second
	_hammer(Vector3(-21.92, 0, -57.2), Vector3(4.6, 2.3, 1.7), 0.0)
	_hammer(Vector3(-21.92, 0, -53.6), Vector3(4.6, 2.3, 1.7), 1.25)
	_hammer(Vector3(-18.4, 0, -50.5), Vector3(1.7, 2.3, 4.7), 0.6)
	f._plate(Vector3(-19.9, 0, -59.3), -0.9, T_HAMMERS)
	for at: Vector3 in [Vector3(-23.75, 3.4, -55.4), Vector3(-21.0, 3.4, -48.65), Vector3(-13.65, 3.4, -50.4), Vector3(-13.65, 4.4, -56.6)]:
		f._torch(at)
	f.pots([Vector3(-13.7, 0, -52.2), Vector3(-13.7, 0, -48.8)])
	f.zone(-24.4, -19.4, -58.4, -60, Vector3(-22.3, 0.3, -59.4))
	f.zone(-17, -13, -48, -53, Vector3(-15.2, 0.3, -49.6))
	f._say(-24.4, -19.4, -58, -60, "Flick: \"Look at those hammers! They go up, they shake, and then they drop.\"")
	# out into the court, by a door barred on this side
	f._hall(-18, -14, -44, -48, true)
	loop_door = f.door_at(Vector3(-16.0, 0, -44.5), true, true)
	loop_bar = Interactable.new("Lift the bar", 2.2, open_loop)
	loop_bar.position = Vector3(-16.0, 1.0, -46.2)
	f._root.add_child(loop_bar)
	var it := Interactable.new("Try the door", 1.8, func() -> void:
		if not f.done("loop"):
			GameState.show_message("It won't open."))
	it.position = Vector3(-16.0, 1.0, -42.9)
	f._root.add_child(it)
	loop_door.set_meta("try", it)


func open_loop() -> void:
	if not loop_bar.enabled:
		return
	loop_bar.enabled = false
	(loop_door.get_meta("try") as Interactable).enabled = false
	f._move_door(loop_door, true)
	f.mark("loop")


func _hammer(at: Vector3, size: Vector3, phase: float) -> void:
	var b := mover(size)
	b.position = at + Vector3(0, 3.3 + size.y, 0)
	f._root.add_child(b)
	f._part(b, MeshKit.round_box(size, 0.12, 0.03, 5), f._iron, Vector3(0, -size.y * 0.5, 0))
	f._part(b, MeshKit.round_box(Vector3(size.x + 0.08, 0.34, size.z + 0.08), 0.06), ForgeProps.rust(), Vector3(0, -size.y + 0.42, 0))
	f._part(b, MeshKit.round_box(Vector3(size.x + 0.08, 0.2, size.z + 0.08), 0.06), f._gold, Vector3(0, -0.35, 0))
	f._part(b, MeshKit.column([[0.0, 0.2, 0.2], [5.0, 0.2, 0.2]], 10), ForgeProps.wood(), Vector3.ZERO)
	# the plate it falls on, polished by it
	f._block(Vector3(size.x, 0.1, size.z + 0.3) if size.x > size.z else Vector3(size.x + 0.3, 0.1, size.z), at + Vector3(0, 0.03, 0), Mats.toon(Color(0.46, 0.44, 0.45), {"outline": 0.01, "spec": 0.7, "grain": 0.2, "grain_scale": 4.0}), false)
	hammers.append({"body": b, "at": at, "size": size, "t": phase, "down": false, "shape": b.get_child(0)})


## Up for a second and a half, a shiver, down like a dropped house, a rest. She may pass while it is on its way up.
func _tick_hammers(delta: float, ember: EmberPlayer) -> void:
	const RISE := 1.3
	const HOLD := 1.0
	const SHIVER := 0.45
	const FALL := 0.13
	const REST := 0.4
	var near: bool = ember.global_position.distance_to(Vector3(-19, 0, -54)) < 26.0
	for h: Dictionary in hammers:
		var t: float = fposmod(float(h["t"]) + delta, RISE + HOLD + SHIVER + FALL + REST)
		h["t"] = t
		var lift: float
		var shake := 0.0
		var falling := false
		if t < RISE:
			lift = smoothstep(0.0, 1.0, t / RISE)
		elif t < RISE + HOLD:
			lift = 1.0
		elif t < RISE + HOLD + SHIVER:
			lift = 1.0
			shake = sin(t * 70.0) * 0.035
		elif t < RISE + HOLD + SHIVER + FALL:
			var k: float = (t - RISE - HOLD - SHIVER) / FALL
			lift = 1.0 - k * k
			falling = true
		else:
			lift = 0.0
		var at: Vector3 = h["at"]
		var size: Vector3 = h["size"]
		var b: AnimatableBody3D = h["body"]
		b.position = at + Vector3(shake, 0.09 + lift * 3.2 + size.y, 0)
		var p: Vector3 = ember.global_position - at
		var under: bool = absf(p.x) < size.x * 0.5 + 0.25 and absf(p.z) < size.z * 0.5 + 0.25 and p.y < 2.6
		# iron only when she is not inside it: she is struck, not wedged
		(h["shape"] as CollisionShape3D).disabled = under or lift > 0.6
		if falling and lift < 0.55 and under and float(ember.get("_ash")) <= 0.0:
			# out she goes, the way she came from the middle of it
			var from: Vector3 = at
			if absf(p.x if size.x < size.z else p.z) < 0.1:
				from += Vector3(0.5, 0, 0) if size.x < size.z else Vector3(0, 0, 0.5)
			ember.hurt(1, Vector3(from.x if size.x < size.z else ember.global_position.x, 0, from.z if size.x > size.z else ember.global_position.z), true)
		var down: bool = t >= RISE + HOLD + SHIVER + FALL
		if down and not bool(h["down"]) and near:
			Sfx.play("stone", -7.0, 0.62)
		h["down"] = down
	_cams.rotation.z += delta * 0.9


# ====================================================================== the firebox: she wants breath

func build_firebox() -> void:
	pump_board = mover(Vector3(2.7, 0.3, 2.2))
	pump_board.position = Vector3(64.0, 0.95, -82.5)
	f._root.add_child(pump_board)
	f._part(pump_board, MeshKit.round_box(Vector3(2.7, 0.18, 2.2), 0.05), ForgeProps.wood(), Vector3(0, -0.09, 0))
	for sx: float in [-1.0, 1.0]:
		f._part(pump_board, MeshKit.round_box(Vector3(0.14, 0.24, 2.24), 0.03), f._iron, Vector3(sx * 1.1, -0.1, 0))
	var base: Node3D = f._block(Vector3(2.6, 0.16, 2.1), Vector3(64.0, 0.08, -82.5), ForgeProps.wood(), false)
	var lung := f._part(base, MeshKit.blob(4, 0.08, 2.0), Mats.toon(Color(0.42, 0.24, 0.14), {"outline": 0.012, "grain": 0.3, "grain_scale": 4.0}), Vector3(0, 0.32, 0), Vector3(1.22, 0.42, 0.98))
	pump_board.set_meta("lung", lung)
	f._part(f._root, MeshKit.tube(PackedVector3Array([Vector3(64, 0.3, -83.4), Vector3(64, 0.3, -85.0), Vector3(64, 0.55, -86.2)]), [0.22, 0.17, 0.12], 10, Vector3.UP), f._iron, Vector3.ZERO)
	# the banked coals, under their own ash, in the pilot's bowl
	_coals = Mats.toon(Color(0.22, 0.12, 0.10), {"emission": Color(0.25, 0.04, 0.01), "outline": 0.0, "grain": 0.5, "grain_scale": 5.0})
	for k in 7:
		var a: float = k * 0.9
		f._part(f._root, MeshKit.blob(k + 2, 0.25, 2.0), _coals, Vector3(64.0 + cos(a) * 0.36 * float(k > 0), 1.62, -86.6 + sin(a) * 0.36 * float(k > 0)), Vector3.ONE * 0.24)
	_coal_light = lamp(Vector3(64.0, 2.4, -86.2), 0.5, 7.0, Color(1.0, 0.4, 0.12))
	f.pilot.remove_from_group("flare_target")


## One good jump on the board.
func pump() -> void:
	_pump_t = 0.0
	if f.furnace_lit:
		Sfx.play("flame", -12.0, 0.7)
		return
	heat = minf(heat + 1.0, 3.0)
	Sfx.play("flame", -9.0 + heat * 2.0, 0.6 + heat * 0.15)
	if heat > 2.2:
		f.pilot.lit = true
		f.pilot._flames.visible = true
		f.pilot._light.light_energy = 3.0
		f.pilot.kindled.emit()
	elif heat < 1.5:
		GameState.show_message("The board goes down, and air blows into the bowl. The ash behind the bars starts to glow, but then it fades again.")


func _tick_firebox(delta: float, ember: EmberPlayer) -> void:
	var p: Vector3 = ember.global_position
	_pump_t += delta
	var squash: float = 1.0 - smoothstep(0.0, 1.0, clampf((_pump_t - 0.12) / 0.5, 0.0, 1.0)) if _pump_t > 0.12 else _pump_t / 0.12
	pump_board.position.y = 0.95 - 0.42 * squash
	(pump_board.get_meta("lung") as Node3D).scale.y = 0.42 - 0.2 * squash
	var on: bool = absf(p.x - 64.0) < 1.6 and absf(p.z + 82.5) < 1.35 and p.y > 0.3 and p.y < 1.4
	if ember.is_on_floor():
		if on and _air > 0.16 and _pump_t > 0.3:
			pump()
		_air = 0.0
	else:
		_air += delta
	if not f.furnace_lit and GameState.message_text == "":
		heat = maxf(0.0, heat - delta * 0.22)
	var glow: float = 3.0 if f.furnace_lit else heat
	_coals.set_shader_parameter("emission", Color(0.25 + glow * 1.0, 0.04 + glow * 0.28, 0.01 + glow * 0.02))
	_coal_light.light_energy = 0.5 + glow * 1.2


# ====================================================================== the ladle chain

func build_chain() -> void:
	f._hall(84.5, 88.5, -75, -79, true)
	tall_room(76, 98, -79, -101, 0.0, 9.0, {"s": [[86.5, 0.0]], "w": [[-94.0, 0.0]]})
	f._pit(76, 98, -79, -101)
	f._block(Vector3(24, 5.0, 1.0), Vector3(87, -2.5, -78.5), f._stone_dark)
	f._block(Vector3(15.0, 5.0, 5.0), Vector3(90.5, -2.5, -81.5), f._stone)
	f._block(Vector3(15.2, 0.2, 0.3), Vector3(90.5, -0.12, -84.02), f._trim, false)
	f._block(Vector3(4.2, 5.0, 6.6), Vector3(78.1, -2.5, -94.9), f._stone)
	f._block(Vector3(0.3, 0.2, 6.7), Vector3(80.22, -0.12, -94.9), f._trim, false)
	f._slag(Vector3(87, -1.6, -90), Vector2(22, 22))
	# the wall the chain runs under
	for zc: float in [-100.4, -96.05]:
		f._block(Vector3(1.6, 2.9, 1.2 if zc < -98.0 else 1.1), Vector3(89.0, -0.35, zc), f._stone_dark)
	f._block(Vector3(1.6, 0.55, 5.5), Vector3(89.0, 1.03, -98.25), f._stone)
	f._block(Vector3(1.75, 0.16, 5.6), Vector3(89.0, 1.2, -98.25), f._trim, false)
	# the rail, and what hangs from it
	var b: Rect2 = CHAIN_BOX
	var r := 2.2
	for corner: Array in [[b.end.x - r, b.end.y - r, 0.0], [b.end.x - r, b.position.y + r, 1.0], [b.position.x + r, b.position.y + r, 2.0], [b.position.x + r, b.end.y - r, 3.0]]:
		for k in 7:
			# from the south ledge she is carried east, north, west and then south, past the way out
			var a: float = PI * 0.5 - (float(corner[2]) + k / 6.0) * PI * 0.5
			_loop.append(Vector3(float(corner[0]) + cos(a) * r, 0, float(corner[1]) + sin(a) * r))
	_loop.append(_loop[0])
	for i in _loop.size() - 1:
		_loop_len += _loop[i].distance_to(_loop[i + 1])
	var rail := PackedVector3Array()
	var radii: Array = []
	for q in _loop:
		rail.append(q + Vector3(0, 5.6, 0))
		radii.append(0.12)
	f._part(f._root, MeshKit.tube(rail, radii, 6, Vector3.UP), f._iron, Vector3.ZERO)
	for i: int in [3, 10, 17, 24]:
		f._part(f._root, MeshKit.column([[0.0, 0.07, 0.07], [3.0, 0.07, 0.07]], 6), f._iron, _loop[i] + Vector3(0, 5.6, 0))
	var crust := Mats.toon(Color(0.46, 0.36, 0.33), {"outline": 0.0, "grain": 0.6, "grain_scale": 3.0, "emission": Color(0.10, 0.03, 0.01)})
	for i in LADLES:
		var l := AnimatableBody3D.new()
		l.sync_to_physics = false
		var cs := CollisionShape3D.new()
		var cyl := CylinderShape3D.new()
		cyl.radius = LADLE_R
		cyl.height = 0.5
		cs.shape = cyl
		cs.position.y = -0.25
		l.add_child(cs)
		f._part(l, MeshKit.column([[-1.05, 0.5, 0.5], [-0.8, 0.95, 0.95], [-0.3, LADLE_R, LADLE_R], [-0.06, LADLE_R + 0.04, LADLE_R + 0.04], [-0.02, LADLE_R - 0.1, LADLE_R - 0.1]], 20), f._iron, Vector3.ZERO)
		# what is left in it has a skin on it thick enough to stand on
		f._part(l, MeshKit.column([[-0.06, LADLE_R - 0.12, LADLE_R - 0.12], [0.0, LADLE_R - 0.16, LADLE_R - 0.16]], 18), crust, Vector3.ZERO)
		f._part(l, MeshKit.ring(LADLE_R - 0.05, LADLE_R - 0.05, Vector2(0.07, 0.05), 24), f._gold, Vector3.ZERO)
		for k in 3:
			var a: float = k * TAU / 3.0 + 0.5
			f._part(l, MeshKit.tube(PackedVector3Array([Vector3(cos(a), 0, sin(a)) * (LADLE_R - 0.05), Vector3(0, 5.5, 0)]), [0.035, 0.035], 5, Vector3.RIGHT), f._iron, Vector3.ZERO)
		f._part(l, MeshKit.round_box(Vector3(0.4, 0.36, 0.4), 0.08), ForgeProps.rust(), Vector3(0, 5.55, 0))
		f._root.add_child(l)
		l.position = _at_loop(_loop_len * i / LADLES)
		ladles.append(l)
	f._plate(Vector3(83.8, 0, -80.2), PI, T_CHAIN)
	for at: Vector3 in [Vector3(92.0, 3.0, -79.62), Vector3(81.0, 3.0, -79.62), Vector3(97.4, 3.0, -87), Vector3(97.4, 3.0, -96), Vector3(76.62, 3.0, -89.4), Vector3(86.0, 3.0, -100.4)]:
		f._torch(at)
	f.pots([Vector3(97.0, 0, -80.0), Vector3(96.2, 0, -80.1), Vector3(76.8, 0, -97.3)])
	f.zone(83, 98, -79, -84, Vector3(86.5, 0.3, -81.0))
	f.zone(76, 80.2, -91.6, -98.2, Vector3(78.0, 0.3, -94.0))
	f._pack("chain", 83, 98, -79, -84, [["m", Vector3(90, 3.2, -91)]])
	f._say(83, 98, -79, -84, "Flick: \"Look at those big ladles! Can we ride on them?\"")


func _at_loop(d: float) -> Vector3:
	d = fposmod(d, _loop_len)
	for i in _loop.size() - 1:
		var s: float = _loop[i].distance_to(_loop[i + 1])
		if d <= s:
			return _loop[i].lerp(_loop[i + 1], d / s)
		d -= s
	return _loop[0]


# ====================================================================== the casting floor

func build_casting() -> void:
	passage(57, 75, -92, -96, false)
	var body := StaticBody3D.new()
	body.position = CAST
	f._part(body, MeshKit.column([[-1.0, CAST_R + 1.2, CAST_R + 1.2], [0.0, CAST_R + 1.2, CAST_R + 1.2]], 24), f._stone, Vector3.ZERO)
	var fc := CollisionShape3D.new()
	var disc := CylinderShape3D.new()
	disc.radius = CAST_R + 1.2
	disc.height = 1.0
	fc.shape = disc
	fc.position.y = -0.5
	body.add_child(fc)
	f._root.add_child(body)
	# twelve sides; the way in is east, the way on south
	var h := 9.6
	for k in 12:
		var a: float = k * TAU / 12.0
		var out := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-out.z, 0, out.x)
		var w: float = 2.0 * (CAST_R + 1.0) * tan(PI / 12.0)
		var at: Vector3 = CAST + out * (CAST_R + 0.5)
		if k == 0 or k == 3:
			var jamb: float = (w - 4.0) * 0.5
			for s: float in [-1.0, 1.0]:
				f._block(Vector3(1.0, h, jamb), at + side * (s * (2.0 + jamb * 0.5)) + Vector3(0, h * 0.5, 0), f._stone_dark).rotation.y = -a
			f._block(Vector3(1.0, h - 3.6, 4.0), at + Vector3(0, 3.6 + (h - 3.6) * 0.5, 0), f._stone_dark).rotation.y = -a
			f._arch(at, k == 3)
		else:
			f._block(Vector3(1.0, h, w), at + Vector3(0, h * 0.5, 0), f._stone_dark).rotation.y = -a
			f._block(Vector3(0.4, 0.5, w), CAST + out * (CAST_R - 0.1) + Vector3(0, 0.25, 0), f._trim, false).rotation.y = -a
			if k % 2 == 1 and k != 9:
				f._torch(CAST + out * (CAST_R - 0.55) + Vector3(0, 3.0, 0))
		f._block(Vector3(0.44, 0.45, w), CAST + out * (CAST_R - 0.1) + Vector3(0, h - 1.4, 0), f._trim, false).rotation.y = -a
		# a rib from every corner to the crown
		var c: float = a + PI / 12.0
		var foot: Vector3 = CAST + Vector3(cos(c), 0, sin(c)) * (CAST_R / cos(PI / 12.0) - 0.15)
		f._part(f._root, MeshKit.tube(PackedVector3Array([foot, foot + Vector3(0, h - 1.6, 0), foot.lerp(CAST, 0.3) + Vector3(0, h + 0.7, 0), foot.lerp(CAST, 0.7) + Vector3(0, h + 2.0, 0), CAST + Vector3(0, h + 2.3, 0)]), [0.42, 0.38, 0.34, 0.3, 0.34], 8, Vector3(-sin(c), 0, cos(c))), f._trim, Vector3.ZERO)
		f.eye_box(Vector3(0.86, h - 1.6, 0.86), foot + Vector3(0, (h - 1.6) * 0.5, 0), -c)
	f._block(Vector3(30, 0.4, 30), CAST + Vector3(0, h + 2.6, 0), f._roof_mat, false)
	# the channels: a cross and a ring, let into the floor
	_hot_mat = Mats.toon(Color(0.24, 0.12, 0.09), {"emission": Color(0.1, 0.02, 0.0), "outline": 0.0, "grain": 0.5, "grain_scale": 1.2, "kind": "char"})
	# (they stop at the ring on the two sides with doors in them)
	f._block(Vector3(19.0, 0.1, 1.1), CAST + Vector3(-1.9, -0.02, 0), _hot_mat, false)
	f._block(Vector3(1.1, 0.1, 11.2), CAST + Vector3(0, -0.02, -5.9), _hot_mat, false)
	f._block(Vector3(1.1, 0.1, 6.9), CAST + Vector3(0, -0.02, 3.9), _hot_mat, false)
	f._part(f._root, MeshKit.ring(CAST_RING, CAST_RING, Vector2(0.05, 0.55), 60), _hot_mat, CAST + Vector3(0, -0.012, 0))
	for k in 4:
		var a: float = k * PI * 0.5 + PI * 0.25
		var at: Vector3 = CAST + Vector3(cos(a), 0, sin(a)) * 4.2
		f._block(Vector3(1.9, 0.12, 1.2), at + Vector3(0, 0.0, 0), f._iron, false).rotation.y = -a
		var made: Node3D = ForgeProps.tool(["shoe", "hammer", "tongs", "shoe"][k])
		made.position = at + Vector3(0, 0.12, 0) + Vector3(sin(a), 0, -cos(a)) * 0.45
		made.rotation = Vector3(PI * 0.5, -a, 0)
		f._root.add_child(made)
		f.dress_.hoop(CAST + Vector3(cos(a), 0, sin(a)) * 7.0 + Vector3(0, 6.0, 0), h + 1.8, 1.1, 2.6, 13.0)
	# round the walls: beds of sand, what came out of them, and the hearths it was poured from
	for q: Array in [[1, 11.7, "hammer"], [5, 11.7, "tongs"], [8, 11.7, "shoe"], [10, 11.7, "hammer"]]:
		var a: float = float(q[0]) * TAU / 12.0
		f.dress_.mould(CAST + Vector3(cos(a), 0, sin(a)) * float(q[1]), -PI * 0.5 - a, q[2])
	for q: int in [4, 9]:
		var a: float = q * TAU / 12.0
		f.dress_.hearth(CAST + Vector3(cos(a), 0, sin(a)) * (CAST_R - 0.72), -PI * 0.5 - a, h - 1.7)
	f.dress_.ingots(CAST + Vector3(cos(PI * 1.18), 0, sin(PI * 1.18)) * 11.6, 0.8)
	_hot_light = lamp(CAST + Vector3(0, 1.4, 0), 0.6, 17.0, Color(1.0, 0.45, 0.12))
	f._plate(CAST + Vector3(11.2, 0, 3.6), -PI * 0.5 - 0.2, T_CAST)
	f.pots([CAST + Vector3(-11.4, 0, 3.2), CAST + Vector3(-11.7, 0, 2.2), CAST + Vector3(2.4, 0, -11.8)])
	f.zone(30, 56, -81, -107, CAST + Vector3(11.6, 0.3, 0))
	f._pack("casting", 30, 54, -81, -107, [["c", CAST + Vector3(-2.5, 0.3, 5)], ["c", CAST + Vector3(-4, 0.3, -4)], ["doorman", CAST + Vector3(3.5, 0.1, -6.5)], ["s", CAST + Vector3(-9.6, 0.1, 1.6)]])
	# south, and down the passage to the Striker's door
	f._hall(41, 45, -74, -81, true)
	f.zone(41, 45, -74.8, -79.4, Vector3(43.0, 0.3, -78.4))


## 0 cold, up to 1 as it warns, 2 when it burns.
func hot() -> float:
	if not f.furnace_lit:
		return 0.0
	var t: float = fposmod(cast_t, HOT_EVERY)
	if t < 3.6:
		return 0.0
	if t < 4.9:
		return (t - 3.6) / 1.3
	return 2.0


func _tick_casting(delta: float, ember: EmberPlayer) -> void:
	cast_t += delta
	var k: float = hot()
	var col := Color(0.1, 0.02, 0.0).lerp(Color(1.5, 0.42, 0.03), minf(k, 1.0))
	if k > 1.5:
		col = Color(2.7, 1.15, 0.22)
	_hot_mat.set_shader_parameter("emission", col)
	_hot_light.light_energy = 0.6 + k * 1.6
	if k > 1.5 and ember.is_on_floor() and on_channel(ember.global_position):
		ember.hurt(1, ember.global_position + Vector3(ember.velocity.x, 0, ember.velocity.z).normalized() * 0.4 + Vector3(0.05, 0, 0), true)


func on_channel(p: Vector3) -> bool:
	var q := Vector2(p.x - CAST.x, p.z - CAST.z)
	if absf(p.y) > 0.4 or q.length() > CAST_R - 1.5:
		return false
	return (absf(q.x) < 0.5 and q.y < CAST_RING) or (absf(q.y) < 0.5 and q.x < CAST_RING) or absf(q.length() - CAST_RING) < 0.5


# ====================================================================== the bellows loft: boards that breathe

func build_boards() -> void:
	# (built in the gallery section: y = Forge.UP)
	f._block(Vector3(16, 0.8, 2.8), Vector3(-79, -0.4, -47.4), f._stone)
	f._block(Vector3(16, 0.8, 2.2), Vector3(-79, -0.4, -56.9), f._stone)
	f._pit(-87, -71, -46, -58)
	f._block(Vector3(16, 4.4, 0.5), Vector3(-79, -2.6, -48.45), f._stone_dark)
	f._block(Vector3(16, 4.4, 0.5), Vector3(-79, -2.6, -56.1), f._stone_dark)
	for x: float in [-86.82, -71.18]:
		for z: float in [-50.0, -54.0]:
			f._block(Vector3(0.75, 4.2, 0.95), Vector3(x, -2.1, z), f._trim)
	var pool: Dictionary = f._slag(Vector3(-79, Forge.UP - 3.2, -52.3), Vector2(16, 7.6))
	pool["y"] = Forge.UP - 2.8
	for i in 3:
		var b := mover(Vector3(2.7, 0.3, 1.9))
		b.position = Vector3(-83.4 + i * 4.3, 0, -50.2 - i * 2.05)
		f._root.add_child(b)
		f._part(b, MeshKit.round_box(Vector3(2.7, 0.2, 1.9), 0.05), ForgeProps.wood(), Vector3(0, -0.1, 0))
		for sx: float in [-1.0, 1.0]:
			f._part(b, MeshKit.round_box(Vector3(0.16, 0.28, 1.96), 0.03), f._iron, Vector3(sx * 1.1, -0.12, 0))
		var leather := Mats.toon(Color(0.42, 0.24, 0.14), {"outline": 0.012, "grain": 0.3, "grain_scale": 4.0})
		var folds: Array = []
		for k in 4:
			folds.append(f._part(f._root, MeshKit.round_box(Vector3(2.4 - 0.2 * (k % 2), 0.9, 1.6 - 0.16 * (k % 2)), 0.3), leather, Vector3(b.position.x, 0, b.position.z)))
		b.set_meta("folds", folds)
		boards.append(b)


func _tick_boards(delta: float) -> void:
	if f.furnace_lit:
		_board_t += delta
	for i in boards.size():
		var b: AnimatableBody3D = boards[i]
		var y: float = -0.55 + 1.0 * sin(_board_t * 1.25 + i * 2.1)
		b.position.y = y
		var folds: Array = b.get_meta("folds")
		for k in folds.size():
			(folds[k] as Node3D).position.y = lerpf(-3.0, y - 0.66, float(k) / (folds.size() - 1))


# ====================================================================== the cold stack: down on the wing

func build_stack() -> void:
	# (built in floor coordinates: the way in is at y 9, the way out at y 4.5)
	var y := Forge.TOP
	for side: Array in [[-38.0, -35.0]]:
		var keep: Node3D = f._root
		f.begin_section(y)
		f._hall(side[0], side[1], -96, -100, false)
		f.begin_section(4.5)
		f._hall(-25, -21, -88, -92, true)
		f._root = keep
	tall_room(-35, -20.5, -92, -110, -5.0, 15.0, {"w": [[-98.0, y]], "s": [[-23.0, 4.5]]})
	f._block(Vector3(16.5, 1.0, 20), Vector3(-27.75, -5.4, -101), f._stone_dark)
	f._slag(Vector3(-27.75, -1.6, -101), Vector2(14.5, 18))
	# the great chimney, and the wall that ties it to the south side
	var stack := StaticBody3D.new()
	stack.position = STACK
	f._part(stack, MeshKit.column([[-4.0, 3.1, 3.1], [2.0, 2.95, 2.95], [2.2, 3.15, 3.15], [2.6, 3.15, 3.15], [2.8, 2.9, 2.9], [7.4, 2.8, 2.8], [7.6, 3.0, 3.0], [8.0, 3.0, 3.0], [8.2, 2.75, 2.75], [15.0, 2.6, 2.6]], 22), f._stone, Vector3.ZERO)
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 2.95
	cyl.height = 19.0
	cs.shape = cyl
	cs.position.y = 5.5
	stack.add_child(cs)
	f._root.add_child(stack)
	f._block(Vector3(1.3, 19.9, 7.0), Vector3(STACK.x, 5.0, -95.3), f._stone_dark)
	# where she comes in, a shelf half-way, and where she goes out
	ledge(-35, -31.6, -94, -102, y)
	ledge(-31.4, -24.2, -106.9, -110, 6.8)
	ledge(-25.4, -20.5, -92, -98, 4.5)
	for q: Array in [[Vector3(-34.0, 8.5, -101.0)], [Vector3(-28.0, 6.3, -109.0)], [Vector3(-22.0, 4.0, -97.0)]]:
		f._part(f._root, MeshKit.tube(PackedVector3Array([(q[0] as Vector3) + Vector3(0, -2.0, 0), q[0]]), [0.12, 0.5], 7, Vector3.RIGHT), f._trim, Vector3.ZERO)
	for at: Vector3 in [Vector3(-34.4, 12.0, -95.0), Vector3(-34.4, 12.0, -101.4), Vector3(-30.6, 9.8, -109.4), Vector3(-25.0, 9.8, -109.4), Vector3(-21.1, 7.6, -97.4), Vector3(-21.1, 7.6, -104.0)]:
		f._torch(at)
	f._gems([Vector3(-30.6, 6.9, -108.4), Vector3(-28.0, 6.9, -108.6), Vector3(-25.4, 6.9, -108.4)], 5)
	f.zone(-35, -31.5, -94, -102, Vector3(-33.4, y + 0.3, -98.0))
	f.zone(-31.4, -24.2, -106.8, -110, Vector3(-28.0, 7.1, -108.4))
	f.zone(-25.4, -20.5, -92, -98, Vector3(-23.0, 4.8, -94.0))
	f._say(-35, -31, -94, -102, "Flick: \"It's a long way down, and it's hot at the bottom. Is that a ledge, behind the chimney?\"")


# ====================================================================== the hoist shaft

func build_hoist() -> void:
	var y0 := Forge.LOW
	f.begin_section(y0)
	f._hall(90, 94, -19, -23, true)
	f._root = f
	f._block(Vector3(16, 1.0, 20), Vector3(91, y0 - 0.5, -32), f._stone_dark)
	tall_room(84, 98, -23, -41, y0, 13.0, {"s": [[92.0, y0]], "w": [[-28.0, CRANE_Y]]})
	# ledge after ledge, a metre and a half at a time, round the walls
	ledge(95, 98, -29, -34, -2.5, y0)
	ledge(94.6, 98, -36, -41, -1.0, y0)
	ledge(89.4, 92.6, -37.8, -41, 0.5)
	ledge(84, 87.4, -36.6, -41, 2.0, y0)
	ledge(84, 86.8, -30.6, -34.8, 3.5)
	ledge(88.6, 91.8, -29.2, -33.0, 5.0, y0)
	ledge(84, 87.0, -25.0, -30.4, CRANE_Y)
	# the hoist: a drum, a chain, a bucket that will never go anywhere again
	f._part(f._root, MeshKit.column([[-1.4, 0.5, 0.5], [1.4, 0.5, 0.5]], 14), ForgeProps.rust(), Vector3(94.4, 11.0, -27.0)).rotation.z = PI * 0.5
	var link: ArrayMesh = MeshKit.ring(0.13, 0.2, Vector2(0.04, 0.04), 10)
	for k in 30:
		f._part(f._root, link, f._iron, Vector3(94.4, 10.4 - k * 0.32, -27.0)).rotation = Vector3(PI * 0.5, 0, (k % 2) * PI * 0.5)
	f._prop(ForgeProps.tub(Color(0.07, 0.06, 0.07), Color(0, 0, 0), 1.6), Vector3(94.4, y0, -27.0), 0.3, Vector3(1.7, 1.2, 1.7))
	f._plate(Vector3(89.0, y0, -24.4), PI, T_HOIST)
	for at: Vector3 in [Vector3(87.0, y0 + 3.0, -23.62), Vector3(97.4, y0 + 3.4, -27.0), Vector3(97.4, 2.6, -36.0), Vector3(91.0, 3.6, -40.4), Vector3(84.62, 5.4, -36.0), Vector3(84.62, 9.4, -31.6), Vector3(91.0, 9.0, -23.62)]:
		f._torch(at)
	f._gems([Vector3(96.4, -0.9, -38.6), Vector3(85.4, 2.1, -39.4), Vector3(90.2, 5.1, -31.2)], 5)
	f.heart_pots([Vector3(85.0, y0, -24.0), Vector3(97.0, -1.0, -40.0)])
	f.pots([Vector3(88.8, y0, -39.9)])
	f.zone(84, 98, -23, -41, Vector3(92.0, y0 + 0.3, -24.6))
	f._pack("hoist", 84, 98, -26, -41, [["s", Vector3(88, y0 + 0.1, -34)], ["m", Vector3(91, 3.6, -35)], ["m", Vector3(90, 7.6, -30)]])
	f._say(84, 98, -23, -28, "Flick: \"We have to climb all the way up there. I'd carry you if I could, but I'm too small.\"")
	f.begin_section(CRANE_Y)
	passage(58, 83, -26, -30, false)
	f._root = f


# ====================================================================== the crane over the race

func build_crane() -> void:
	var y := CRANE_Y
	# two rails the length of the room, and what is left of the deck between them
	for z: float in [-26.7, -29.3]:
		f._part(f._root, MeshKit.tube(PackedVector3Array([Vector3(27.0, y - 0.55, z), Vector3(57.0, y - 0.55, z)]), [0.17, 0.17], 6, Vector3.UP), f._iron, Vector3.ZERO)
	for d: Array in [[53.0, 57.0], [46.6, 50.4], [40.4, 43.8], [34.4, 37.6]]:
		var x0: float = d[0]
		var x1: float = d[1]
		f._block(Vector3(x1 - x0, 0.4, 3.1), Vector3((x0 + x1) * 0.5, y - 0.2, -28.0), f._iron)
		for k in int((x1 - x0) / 0.55):
			f._block(Vector3(0.44, 0.1, 3.0), Vector3(x0 + 0.38 + k * 0.55, y + 0.015, -28.0), ForgeProps.wood(), false)
		for sz: float in [-1.0, 1.0]:
			f._part(f._root, MeshKit.tube(PackedVector3Array([Vector3((x0 + x1) * 0.5, y, -28.0 + sz * 1.5), Vector3((x0 + x1) * 0.5, 12.9, -28.0 + sz * 1.5)]), [0.06, 0.06], 5, Vector3.RIGHT), f._iron, Vector3.ZERO)
	# the west end: a landing over the ledge she first set out from
	ledge(27, 31.6, -25.0, -33.0, y)
	f._torch(Vector3(27.62, y + 2.6, -31.8))
	f._torch(Vector3(56.4, y + 2.8, -32.0))
	f.heart_pots([Vector3(27.9, y, -32.2), Vector3(28.8, y, -32.3)])
	f._gems([Vector3(48.5, y + 0.1, -28), Vector3(42.1, y + 0.1, -28), Vector3(36.0, y + 0.1, -28)], 5)


## The gantry's foes come only when she is up there. (The room below has its own.) And none before she stands on
## the second deck: the first leap is hers alone. No moth stoops at her in mid-jump, here or in the hoist shaft.
func _tick_crane(p: Vector3) -> void:
	var ember: EmberPlayer = get_tree().get_first_node_in_group("player")
	if ember and not ember.is_on_floor():
		for pack: String in ["crane", "hoist"]:
			for m: Variant in f.foes.get(pack, []):
				if is_instance_valid(m) and m is Moth:
					(m as Moth)._dive = 0.0
					(m as Moth)._wait = maxf((m as Moth)._wait, 0.7)
	if _crane_wait.is_empty() and not f.foes.has("crane") and absf(p.x - 42.0) < 50.0 and absf(p.z + 33.0) < 45.0 and p.y > -1.0:
		_crane_wait = [f._spawn("c", Vector3(29.0, CRANE_Y + 0.3, -30.4)), f._spawn("m", Vector3(43.0, CRANE_Y + 3.0, -31.0))]
		for e: Variant in _crane_wait:
			FoeKit.hold(e, true)
	if p.y < CRANE_Y - 0.6 or p.x < 27.0 or p.x > 57.0 or p.z > -24.0 or p.z < -42.0 or GameState.message_text != "":
		return
	if not _crane_said:
		_crane_said = true
		if not f.foes.has("crane"):
			GameState.show_message("Flick: \"That's the slag race down there! We went over it, and we went under it too.\"")
			return
	if not f.foes.has("crane") and p.x < 50.3 and ember and ember.is_on_floor():
		for e: Variant in _crane_wait:
			FoeKit.hold(e, false)
		f.foes["crane"] = _crane_wait.filter(func(e: Variant) -> bool: return is_instance_valid(e))
		_crane_wait = []


# ====================================================================== every step

func restore() -> void:
	if f.done("loop"):
		loop_bar.enabled = false
		(loop_door.get_meta("try") as Interactable).enabled = false
		f._set_door(loop_door, true)


func _physics_process(delta: float) -> void:
	var ember := get_tree().get_first_node_in_group("player") as EmberPlayer
	if ember == null or f == null:
		return
	# (while a message is up she is held still: so are the things that could hurt or drop her)
	if GameState.message_text != "":
		return
	_tick_hammers(delta, ember)
	_tick_firebox(delta, ember)
	_tick_boards(delta)
	_tick_casting(delta, ember)
	_tick_crane(ember.global_position)
	if f.furnace_lit:
		_chain_t += delta
		for i in ladles.size():
			ladles[i].position = _at_loop(_loop_len * i / LADLES + _chain_t * LADLE_SPEED)
