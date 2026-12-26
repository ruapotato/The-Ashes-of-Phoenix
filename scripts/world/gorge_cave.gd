class_name GorgeCave
extends Node3D
## The Stoneyard, behind the Wicket: where Harriet Trestle kept her stone, and where she shut the door on it.
##
## THE YARD is a ring of water that has not stopped going round for sixty years, with the last load of blocks still on its
## floats. Three winches free the great board at the far side: one on a shelf that can only be reached from a float, one up
## a drowned arch the current carries her past, one on a ledge that wants wings, from the end of the crane on the block pile.
## THE HALL is deep and round, and the middle of the bridge is in it. Something is wearing it (GorgeMiddle).
## HARRIET'S ROOM is over the hall, at the top of a stair that has gone, and holds the truth about the bridge.
##
## Bearings run from +x (the way in) round by +z (south). The quay goes round the south side, dry, from the Wicket to the
## hall: whatever she does or does not do in here, she can walk out.

const L := preload("res://scripts/world/gorge_land.gd")
const K := preload("res://scripts/world/gorge_kit.gd")
const C := preload("res://scripts/world/canyon_kit.gd")

const Z := 133.0
const EDGE_X := -38.0                    # further west than this she is in the rock
const YARD := Vector2(-68.0, 133.0)
const HALL := Vector2(-113.0, 133.0)
const QUAY := 0.42
const BED := -2.65
const YR := 15.0                         # the yard's ring runs from the pile (PR) to here
const PR := 8.4
const HR := 16.6
const FLOATS := 5
const ARCH := -PI * 0.76                 # the drowned one
const SHELF1 := -PI * 0.46
const SHELF3 := PI * 0.52
const DOOR_Y := 4.0

var g: Gorge
var board: AnimatableBody3D
var floats: Array[AnimatableBody3D] = []
var winches: Array[Node3D] = []
var winch_at: Array[Vector3] = []        # where one stands to turn each
var middle: GorgeMiddle
var pocket := Vector3.ZERO
var jib_end := Vector3.ZERO
var stands: Array[Vector3] = []
var room := Vector3.ZERO
var _spots: Array[Interactable] = []
var _waters: Array[ShaderMaterial] = []
var _t := 0.0


static func on(c: Vector2, bearing: float, r: float, y: float = 0.0) -> Vector3:
	return Vector3(c.x + cos(bearing) * r, y, c.y + sin(bearing) * r)


func _init(gorge: Gorge) -> void:
	g = gorge
	name = "GorgeCave"
	_passages()
	_yard()
	_pile()
	_floats()
	_board()
	_winches()
	_hall()
	_harriet()
	# and over all of it, seen by nothing but the sun: a lid
	var lid := BoxMesh.new()
	lid.size = Vector3(114.0, 26.0, 62.0)
	var hat := WorldProps.part(self, lid, K.mat("dark"), Vector3(-97.0, 5.0, Z))
	hat.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	middle = GorgeMiddle.new(g, self)
	g.add_child(middle)


# ---------------------------------------------------------------- where the water is

func holds(p: Vector3) -> bool:
	return p.x < EDGE_X and absf(p.z - Z) < 28.0 and p.y < 24.0


func water_level(p: Vector3) -> float:
	var q := Vector2(p.x, p.z)
	var ry: float = q.distance_to(YARD)
	if ry < YR + 0.05:
		return 0.0 if ry > PR - 0.3 else -INF
	if q.distance_to(HALL) < HR + 0.05:
		return 0.0
	# the arch and the pocket behind it
	var o := Vector2(cos(ARCH), sin(ARCH))
	var d: Vector2 = q - YARD
	if d.dot(o) > YR - 1.0 and absf(d.dot(o.orthogonal())) < 4.6:
		return 0.0 if d.dot(o) < YR + 12.4 else -INF
	# the two lanes: their water is on the north side
	if absf(p.z - Z) < 3.4 and p.z < Z + 0.95 and (p.x > YARD.x or p.x < YARD.x - 10.0):
		return 0.0
	return -INF


func current_at(p: Vector3) -> Vector3:
	var d := Vector2(p.x, p.z) - YARD
	var r: float = d.length()
	if r < YR + 0.3 and r > PR - 0.3:
		var k: float = smoothstep(PR - 0.2, PR + 1.6, r) * smoothstep(YR + 0.1, YR - 1.7, r)
		return Vector3(d.y, 0, -d.x) / r * 2.7 * k
	return Vector3.ZERO


func safe_ground(p: Vector3) -> bool:
	# not on a float, not on somebody's back
	if p.y < 0.2:
		return false
	var ry: float = Vector2(p.x, p.z).distance_to(YARD)
	return (ry > YR + 0.2 or ry < PR) and Vector2(p.x, p.z).distance_to(HALL) > HR + 0.2


# ---------------------------------------------------------------- the rock

## A length of canal cut through the rock between two rooms: water on the north side, a walk on the south.
func _lane(x0: float, x1: float, half: float, tall: float) -> void:
	var b := WorldProps.body(g, Vector3(0, 0, Z))
	b.set_meta("nobake", true)
	var sec: Array = [[Vector2(-half, BED), 0], [Vector2(0.9, BED), 0], [Vector2(0.9, QUAY - 0.05), 1], [Vector2(1.0, QUAY), 1], [Vector2(half, QUAY), 1]]
	for k in 15:
		var a: float = PI * (k + 0.0) / 14.0
		sec.append([Vector2(cos(a) * half, QUAY + 1.2 + sin(a) * (tall - 1.2)), 2])
	sec.append([Vector2(-half, BED), 2])
	var steps: int = maxi(3, int(absf(x1 - x0) / 1.6))
	var rock := KeepKit.Sheet.new()
	var stone := KeepKit.Sheet.new()
	for i in steps:
		var xa: float = lerpf(x0, x1, float(i) / steps)
		var xb: float = lerpf(x0, x1, float(i + 1) / steps)
		for j in sec.size() - 1:
			var p: Array = []
			for e: Array in [[xa, j], [xb, j], [xb, j + 1], [xa, j + 1]]:
				var q: Vector2 = sec[e[1]][0]
				var r: float = 0.30 * K.rnd(float(e[0]) * 1.7, q.y * 2.0, q.x * 2.0) if int(sec[e[1]][1]) == 2 and q.y > QUAY + 0.3 else 0.0
				p.append(Vector3(e[0], q.y + r, q.x * (1.0 + r * 0.2)))
			var mid: Vector3 = (p[0] + p[2]) * 0.5
			var n: Vector3 = Vector3.UP if absf((p[3] as Vector3).y - (p[0] as Vector3).y) < 0.02 else Vector3(0, 1.0 - mid.y, 0.0 - mid.z).normalized()
			if j == 1 or j == 2:
				n = Vector3(0, 0, -1)
			(stone if j >= 1 and j <= 3 else rock).quad(p[0], p[1], p[2], p[3], n, n, Vector2.ZERO, Vector2.ONE)
	KeepKit.stand(b, rock, K.mat("cave"))
	KeepKit.stand(b, stone, K.mat("quay"))
	K._cast_both(b)


func _pool(at: Vector3, prof: Array, segs: int = 56) -> void:
	var m := K.water({"still": 1.0, "day": 0.55, "shallow": Color(0.16, 0.44, 0.40), "middle": Color(0.05, 0.28, 0.30), "deep": Color(0.01, 0.10, 0.14)})
	_waters.append(m)
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	for i in prof.size():
		for j in segs:
			var a: float = TAU * j / segs
			v.append(at + Vector3(cos(a) * float(prof[i]), 0, sin(a) * float(prof[i])))
			uv.append(Vector2(v[v.size() - 1].x, v[v.size() - 1].z))
	for i2 in prof.size() - 1:
		for j2 in segs:
			var a0: int = i2 * segs + j2
			var b0: int = i2 * segs + (j2 + 1) % segs
			idx.append_array(PackedInt32Array([a0, b0, a0 + segs, b0, b0 + segs, a0 + segs]))
	var mi := WorldProps.part(self, MeshKit.build(v, uv, idx), m)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _sheet(x0: float, x1: float, z0: float, z1: float) -> void:
	var m := K.water({"still": 1.0, "day": 0.6, "shallow": Color(0.16, 0.44, 0.40), "middle": Color(0.05, 0.28, 0.30), "deep": Color(0.01, 0.10, 0.14)})
	_waters.append(m)
	var pm := PlaneMesh.new()
	pm.size = Vector2(absf(x1 - x0), absf(z1 - z0))
	var mi := WorldProps.part(self, pm, m, Vector3((x0 + x1) * 0.5, -0.01, (z0 + z1) * 0.5))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _passages() -> void:
	var f: Transform3D = L.frame("wicket")
	# (the gate's opening stands square to the wall; from there on the canal runs due west)
	_lane(f.origin.x - 0.8, YARD.x + YR + 2.6, 3.0, 5.0)
	_lane(YARD.x - YR - 2.6, HALL.x + HR + 2.4, 3.2, 5.6)
	for e: Array in [[YARD.x + YR + 3.0, 2.95, 5.0, -1.0], [YARD.x - YR - 3.0, 3.15, 5.6, 1.0], [HALL.x + HR + 2.9, 3.15, 5.6, -1.0]]:
		K.frame(WorldProps.body(g, Vector3(e[0], QUAY - 0.4, Z), PI * 0.5 * float(e[3])), Vector3.ZERO, e[1], float(e[2]) - 0.1, 0.62, "cave", Vector3(e[0], 0, Z))
	_sheet(f.origin.x - 0.4, YARD.x + YR - 0.1, Z - 3.2, Z + 1.0)
	_sheet(YARD.x - YR + 0.1, HALL.x + HR - 0.1, Z - 3.4, Z + 1.0)
	K.lamp(g, Vector3(f.origin.x - 6.0, 4.2, Z + 1.6), 1.1, true, 9.0)
	K.lamp(g, Vector3(YARD.x - YR - 5.0, 4.6, Z + 1.7), 1.2, true, 9.0)
	WorldProps.plaque(g, Vector3(f.origin.x - 8.5, 1.3, Z + 2.4), "Read the wall", "Cut in the wall of the canal, tall and plain:\n\nTHE STONEYARD. H. TRESTLE, BUILDER.\nEVERYTHING IN HERE GOES ROUND UNTIL IT IS WANTED.\n\nUnder it, lower down, in chalk that nobody has touched: Not wanted.", 2.2)


## Where on the ring the bed runs straight on into a lane: 1 there, 0 elsewhere.
func _in_lane(a: float, half: float, r: float) -> float:
	var z: float = sin(a) * r
	return 1.0 if z < 0.95 and z > -half else 0.0


func _yard() -> void:
	var at := Vector3(YARD.x, 0, YARD.y)
	var prof := func(a: float) -> PackedVector2Array:
		var south: float = smoothstep(0.03, 0.09, a) * smoothstep(PI - 0.03, PI - 0.09, a) if a < PI else 0.0
		var rq: float = lerpf(15.35, 18.7, south)
		var lane: float = maxf(_in_lane(a, 3.0, YR) if cos(a) > 0.0 else 0.0, _in_lane(a, 3.2, YR) if cos(a) < 0.0 else 0.0)
		var out := PackedVector2Array([Vector2(0, BED), Vector2(PR, BED), Vector2(YR - 0.4, BED - 0.25)])
		if lane > 0.5:
			out.append_array(PackedVector2Array([Vector2(YR, BED), Vector2(YR + 0.4, BED), Vector2(YR + 0.8, BED), Vector2(YR + 1.2, BED), Vector2(YR + 1.6, BED), Vector2(18.8, BED + 0.02)]))
			rq = 18.8
		else:
			# (on the north side it goes straight up: there is nothing to stand on there but the shelf)
			var qy: float = lerpf(1.1, QUAY, south)
			out.append_array(PackedVector2Array([Vector2(YR, BED - 0.27), Vector2(YR + 0.02, -2.0), Vector2(YR + 0.02, -1.3), Vector2(YR + 0.02, -0.6), Vector2(YR + 0.03, qy), Vector2(rq, qy + 0.01)]))
		out.append_array(PackedVector2Array([Vector2(rq + 0.12, 1.3), Vector2(rq + 0.42, 2.4), Vector2(rq + 0.62, 3.8), Vector2(rq + 0.45, 5.2), Vector2(rq + 0.1, 6.6), Vector2(rq - 1.0, 8.3), Vector2(rq - 3.2, 10.0), Vector2(rq - 6.6, 11.6), Vector2(rq - 10.5, 12.8), Vector2(1.6, 13.6)]))
		return out
	K.chamber(g, at, prof, [[0.0, 3.0, BED - 0.1, 7.6], [PI, 3.2, BED - 0.1, 8.2], [ARCH, 1.5, -2.95, 2.4, true]], "cave", 72, 0.5, 9)
	_pool(at, [PR - 0.3, 10.5, 13.0, YR + 0.05])
	# the quay has an edge of its own, of cut stone
	var rim := WorldProps.body(g, at)
	for k in 26:
		var a2: float = lerpf(0.10, PI - 0.10, (k + 0.5) / 26.0)
		WorldProps.part(rim, WorldProps.mesh("gg_coping%d" % (k % 3), func() -> Mesh: return MeshKit.round_box(Vector3(0.75, 0.30, 1.70), 0.05, 0.02, 50 + k % 3)), K.mat("block"), Vector3(cos(a2) * (YR + 0.30), QUAY - 0.10, sin(a2) * (YR + 0.30)), Vector3.ONE, Vector3(0, -a2, 0))
	# daylight, a long way up: there is a hole in the crown, with things growing round it
	var eye := WorldProps.part(self, MeshKit.column([[0.0, 1.75, 1.6], [0.3, 1.6, 1.5]], 24), Mats.toon(Color(0.8, 1.0, 0.9), {"emission": Color(1.0, 1.5, 1.25), "outline": 0.0}), at + Vector3(0, 13.45, 0))
	eye.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	C.light_shaft(g, at + Vector3(0, 13.4, 0), at + Vector3(-1.0, 1.0, 1.0), 1.5, 5.2, Color(0.72, 1.0, 0.82))
	var spot := SpotLight3D.new()
	spot.position = at + Vector3(0, 13.0, 0)
	spot.rotation.x = -PI * 0.5
	spot.light_color = Color(0.78, 1.0, 0.86)
	spot.light_energy = 6.0
	spot.spot_range = 20.0
	spot.spot_angle = 52.0
	spot.distance_fade_enabled = true
	spot.distance_fade_begin = 60.0
	g.add_child(spot)
	var hang: Array = []
	for k2 in 16:
		hang.append(Transform3D(Basis(Vector3.UP, k2 * 1.9).scaled(Vector3(1, 0.5 + 0.5 * absf(sin(k2 * 2.3)), 1)), at + Vector3(cos(k2 * TAU / 16.0) * 1.75, 13.5, sin(k2 * TAU / 16.0) * 1.7)))
	g.batch(K.vine(1, 5.5), K.mat("vine"), hang)
	for e: Array in [[-0.9, 3.2], [-2.0, 4.0], [1.1, 3.6], [2.3, 3.4]]:
		K.light(g, on(YARD, e[0], 13.0, e[1]), Color(0.40, 0.86, 0.86), 1.0, 10.0)
	_glow(YARD, 15.0, 5.5, 10.5, 130)


## Glow-worms, hung about the upper walls of a room.
func _glow(c: Vector2, r: float, low: float, high: float, n: int) -> void:
	var xf: Array = []
	for k in n:
		var a: float = TAU * L.hash1(k * 1.7 + r)
		var y: float = lerpf(low, high, L.hash1(k * 2.9 + r))
		xf.append(Transform3D(Basis.from_scale(Vector3.ONE * (0.5 + 0.9 * L.hash1(k * 4.1))), on(c, a, r - (y - low) * 0.55, y)))
	g.batch(WorldProps.mesh("gg_worm", func() -> Mesh: return MeshKit.tube(PackedVector3Array([Vector3.ZERO, Vector3(0.01, -0.12, 0), Vector3(0, -0.24, 0.01)]), [0.012, 0.022, 0.016], 5)), K.mat("glow"), xf)


## A cut block, as they were left: a lewis hole in the top, a number on the end.
func _block(b: Node3D, size: Vector3, p: Vector3, yaw: float = 0.0, solid: bool = true) -> void:
	WorldProps.part(b, WorldProps.mesh("gg_ash%d_%d_%d" % [int(size.x * 20.0), int(size.y * 20.0), int(size.z * 20.0)], func() -> Mesh: return MeshKit.round_box(size, 0.06, 0.05, int(size.x * 31.0 + size.z * 7.0))), K.mat("block"), p, Vector3.ONE, Vector3(0, yaw, 0))
	if solid:
		WorldProps.collider(b, size, p, Vector3(0, yaw, 0))


## In the middle of the yard: the blocks nobody came back for, and the crane on top of them.
func _pile() -> void:
	var at := Vector3(YARD.x, 0, YARD.y)
	var b := WorldProps.body(g, at)
	# the island itself, faced with stone, to a hand above the water; then courses, each a jump up, winding round
	WorldProps.part(b, MeshKit.column([[BED - 0.2, PR, PR], [0.2, PR - 0.05, PR - 0.05], [0.40, PR - 0.2, PR - 0.2], [0.44, 6.0, 6.0]], 40), K.mat("quay"))
	WorldProps.cyl(b, PR - 0.12, 0.42 - BED + 0.2, Vector3(0, BED - 0.2, 0))
	var tops: Array = [[1.45, -2.0, 4.9], [2.5, -1.35, 4.4], [3.55, -0.68, 4.1], [4.6, 0.02, 3.8]]
	for i in tops.size():
		var e: Array = tops[i]
		var y: float = e[0]
		var o := Vector3(cos(float(e[1])), 0, sin(float(e[1]))) * float(e[2])
		var yaw: float = -float(e[1]) + 0.1 * sin(i * 3.0)
		var k := 0
		while y > 0.5:
			_block(b, Vector3(2.7 - 0.1 * (k % 2), 1.02, 2.5 + 0.12 * (k % 3)), Vector3(o.x, y - 0.51, o.z), yaw + 0.07 * sin(k * 2.0 + i))
			y -= 1.05
			k += 1
	var core := 0.42
	var c := 0
	while core < 5.4:
		_block(b, Vector3(4.6 - 0.1 * (c % 2), 1.02, 4.4), Vector3(0.1 * sin(c * 2.0), core + 0.51, 0), 0.12 * sin(c * 3.0))
		core += 1.05
		c += 1
	# the crane: a mast, a jib with a walk along it out to the south, a treadwheel, a hook with nothing on it
	var top := Vector3(0, 5.67, 0)
	K.pole(b, top + Vector3(-0.9, -0.4, -0.9), top + Vector3(-0.9, 4.6, -0.9), 0.20, "prop", true)
	K.pole(b, top + Vector3(-0.9, 1.0, -0.9), top + Vector3(-2.0, -0.1, -1.8), 0.11)
	K.pole(b, top + Vector3(-0.9, 1.0, -0.9), top + Vector3(-1.9, -0.1, 0.4), 0.11)
	var out := Vector3(cos(SHELF3), 0, sin(SHELF3))
	var side := Vector3(-out.z, 0, out.x)
	# (the walk comes up out of the top course, so that there is no edge to it)
	var rise := func(r: float) -> float: return -0.03 + (r - 1.2) / 6.5 * 0.72
	for s: float in [-0.45, 0.45]:
		K.pole(b, top + side * s + Vector3(0, float(rise.call(0.0)) - 0.21, 0), top + out * 7.6 + side * s + Vector3(0, float(rise.call(7.6)) - 0.21, 0), 0.13)
	for k2 in 15:
		var f: float = k2 / 14.0
		var q: Vector3 = top + out * lerpf(1.5, 7.5, f) + Vector3(0, float(rise.call(lerpf(1.5, 7.5, f))) - 0.03, 0)
		K.plank(b, q - side * 0.62, q + side * 0.62, 0.42, 0.06, "plank" if k2 % 3 else "grey_plank")
	var ja: Vector3 = top + out * 1.0 + Vector3(0, float(rise.call(1.0)) - 0.1, 0)
	var jb: Vector3 = top + out * 7.7 + Vector3(0, float(rise.call(7.7)) - 0.1, 0)
	var way: Vector3 = (jb - ja).normalized()
	var cs := WorldProps.collider(b, Vector3(1.3, 0.2, ja.distance_to(jb)), (ja + jb) * 0.5)
	cs.basis = Basis(Vector3.UP.cross(way).normalized(), way.cross(Vector3.UP.cross(way).normalized()), way)
	jib_end = at + jb - way * 0.5 + Vector3(0, 0.15, 0)
	C.rope(b, top + Vector3(-0.9, 4.5, -0.9), top + out * 7.4 + side * 0.45 + Vector3(0, 0.6, 0), 0.0, 0.035)
	C.rope(b, top + Vector3(-0.9, 4.5, -0.9), top + out * 3.6 - side * 0.45 + Vector3(0, 0.4, 0), 0.0, 0.03)
	WorldProps.part(b, MeshKit.tube(PackedVector3Array([top + out * 7.6 + Vector3(0, 0.5, 0), top + out * 7.6 + Vector3(0, -3.6, 0)]), [0.03, 0.03], 5), WorldProps.mat("rope"))
	WorldProps.part(b, MeshKit.tube(PackedVector3Array([Vector3(0, 0.25, 0), Vector3(0, 0, 0), Vector3(0.15, -0.16, 0), Vector3(0.0, -0.30, 0), Vector3(-0.15, -0.18, 0), Vector3(-0.13, -0.08, 0)]), [0.04, 0.05, 0.05, 0.05, 0.04, 0.015], 8), K.mat("rust"), top + out * 7.6 + Vector3(0, -3.8, 0))
	VillageBuild.kept_stone(g, "gg_s_pile", 5, at + top + Vector3(1.4, 0.05, -1.3))
	VillageBuild.kept_stone(g, "gg_s_yard", 5, on(YARD, -PI * 0.25, 11.5, BED - 0.1))


## The last load, still on its way round.
func _floats() -> void:
	for i in FLOATS:
		var r := AnimatableBody3D.new()
		r.sync_to_physics = true
		g.add_child(r)
		for k in 7:
			K.pole(r, Vector3(-1.35 + k * 0.45, 0.20, -1.5 + 0.35 * absf(k - 3.0) * 0.4), Vector3(-1.35 + k * 0.45, 0.20, 1.5 - 0.35 * absf(k - 3.0) * 0.4), 0.22, "trunk")
		for z: float in [-0.95, 0.95]:
			K.plank(r, Vector3(-1.55, 0.42, z), Vector3(1.55, 0.42, z), 0.30, 0.07)
		for k2 in 5:
			K.plank(r, Vector3(-0.98 + k2 * 0.49, 0.43, -0.80), Vector3(-0.98 + k2 * 0.49, 0.43, 0.80), 0.44, 0.06, "grey_plank" if k2 % 2 else "plank")
		WorldProps.collider(r, Vector3(3.1, 0.46, 2.9), Vector3(0, 0.23, 0))
		if i % 2 == 0:
			WorldProps.part(r, WorldProps.mesh("gg_load%d" % i, func() -> Mesh: return MeshKit.round_box(Vector3(0.95, 0.55, 0.8), 0.05, 0.04, 70 + i)), K.mat("block"), Vector3(-0.72, 0.72, 0.1), Vector3.ONE, Vector3(0, 0.2, 0))
			WorldProps.collider(r, Vector3(0.95, 0.55, 0.8), Vector3(-0.72, 0.72, 0.1), Vector3(0, 0.2, 0))
		WorldProps.bake(r)
		floats.append(r)
	_move_floats()


func float_bearing(i: int) -> float:
	return -(_t * 1.55 / 11.9 + TAU * i / FLOATS)


func _move_floats() -> void:
	for i in floats.size():
		var a: float = float_bearing(i)
		floats[i].transform = Transform3D(Basis(Vector3.UP, -a), on(YARD, a, 12.9, 0.02 * sin(_t * 1.3 + i * 2.0)))


# ---------------------------------------------------------------- the great board, and what lets it up

func _board() -> void:
	board = AnimatableBody3D.new()
	board.sync_to_physics = false
	board.position = Vector3(YARD.x - YR - 3.3, BED, Z)
	board.rotation.y = PI * 0.5
	g.add_child(board)
	for k in 9:
		WorldProps.part(board, WorldProps.mesh("gg_bord%d" % (k % 3), func() -> Mesh: return MeshKit.round_box(Vector3(6.9, 0.94, 0.30), 0.06, 0.06, 110 + k % 3)), K.mat("grey_plank" if k % 2 else "plank"), Vector3(0, 0.45 + k * 0.96, 0), Vector3.ONE, Vector3(0, 0, 0.006 * sin(k * 3.0)))
	for x: float in [-2.4, 0.0, 2.4]:
		WorldProps.box(board, Vector3(0.36, 8.6, 0.16), Vector3(x, 4.3, 0.22), K.mat("prop"), Vector3.ZERO, false, 0.04)
		for y: float in [1.4, 3.4, 5.4, 7.4]:
			WorldProps.part(board, WorldProps.ball(), K.mat("rust"), Vector3(x, y, 0.32), Vector3(0.09, 0.09, 0.06))
	WorldProps.collider(board, Vector3(6.9, 8.8, 0.5), Vector3(0, 4.3, 0.05))
	var n: int = turned()
	board.position.y = BED + (6.3 if GameState.flag("gg_board") else 0.12 * n)


func turned() -> int:
	var n := 0
	for i in 3:
		n += 1 if GameState.flag("gg_winch%d" % i) else 0
	return n


func _winches() -> void:
	# one: a shelf at the height of a jump from a float
	_shelf(YARD, SHELF1, 0.24, 13.75, 16.2, 1.42)
	# two: up the drowned arch, a pocket of air
	var o := Vector3(cos(ARCH), 0, sin(ARCH))
	var mouth: Vector3 = on(YARD, ARCH, YR + 0.1, -2.95)
	var x: Vector3 = Vector3.UP.cross(-o).normalized()
	K.tunnel(g, Transform3D(Basis(x, Vector3.UP, -o), mouth), PackedVector3Array([Vector3(0, 0, 0.6), Vector3(0, 0, -1.6), Vector3(0.2, -0.1, -4.6), Vector3(0, 0, -7.8)]), [[1.5, 2.35], [1.45, 2.2], [1.6, 2.4], [1.5, 2.35]], "cave", 0.0, 0.16, false)
	var lips := WorldProps.body(g, mouth, atan2(-o.x, -o.z))
	K.frame(lips, Vector3(0, 0, 0.1), 1.6, 2.35, 0.42, "cave", mouth)
	K.frame(lips, Vector3(0, 0, -7.4), 1.6, 2.35, 0.42, "cave", mouth)
	pocket = on(YARD, ARCH, YR + 11.3)
	var inward: float = fposmod(ARCH + PI, TAU)
	var prof := func(a: float) -> PackedVector2Array:
		# a shelf on the far side, water on the near one
		var far: float = smoothstep(0.35, -0.05, cos(a - inward))
		return PackedVector2Array([Vector2(0, -2.98), Vector2(0.6, -2.98), Vector2(1.1, -2.98), Vector2(lerpf(4.0, 1.15, far), lerpf(-2.97, -2.8, far)), Vector2(lerpf(4.0, 1.15, far), lerpf(-1.9, -1.6, far)), Vector2(lerpf(4.0, 1.2, far), lerpf(-1.2, -0.7, far)), Vector2(lerpf(4.0, 1.2, far), lerpf(-0.5, 0.40, far)), Vector2(4.05, lerpf(0.4, 0.42, far)), Vector2(4.2, 1.2), Vector2(4.3, 2.0), Vector2(3.9, 3.0), Vector2(2.6, 3.8), Vector2(0.0, 4.2)])
	K.chamber(g, pocket, prof, [[inward, 1.5, -3.05, 2.45, true]], "cave", 36, 0.26, 8)
	_pool(pocket, [0.1, 2.2, 4.15], 30)
	K.lamp(g, pocket + o * 2.6 + Vector3(0, 3.2, 0), 0.7, true, 7.0)
	# three: a ledge over the quay, out of reach of anything without wings
	_shelf(YARD, SHELF3, 0.26, 15.6, 20.0, 4.3)
	var at: Array = [on(YARD, SHELF1, 15.2, 1.42), pocket + o * 3.0 + Vector3(0, 0.42, 0), on(YARD, SHELF3, 17.6, 4.3)]
	var face: Array = [-SHELF1 - PI * 0.5, atan2(-o.x, -o.z), -SHELF3 - PI * 0.5]
	for i in 3:
		_winch(i, at[i], face[i])
	g.places.append([Vector2(pocket.x, pocket.z), 4.0, "stoneyard"])


## A shelf standing out of the wall of a round room, between two radii.
func _shelf(c: Vector2, bearing: float, half: float, r0: float, r1: float, y: float) -> void:
	var b := WorldProps.body(g, Vector3(c.x, 0, c.y))
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	var n := 14
	var rows: Array = [[r1, 0.0], [lerpf(r0, r1, 0.4), 0.0], [r0 + 0.2, 0.0], [r0, -0.12], [r0 + 0.05, -0.42], [r0 + 0.5, -0.8], [r1, -1.5]]
	for i in n + 1:
		var t: float = float(i) / n * 2.0 - 1.0
		var a: float = bearing + t * half
		var pull: float = 0.9 * pow(absf(t), 4.0)
		for e: Array in rows:
			var r: float = minf(r1, float(e[0]) + pull + 0.10 * K.rnd(a * 20.0, float(e[1]) * 3.0))
			v.append(Vector3(cos(a) * r, y + float(e[1]), sin(a) * r))
			uv.append(Vector2(0.5, 0.5))
		if i > 0:
			for k in rows.size() - 1:
				var q: int = (i - 1) * rows.size() + k
				idx.append_array(PackedInt32Array([q, q + rows.size(), q + 1, q + rows.size(), q + rows.size() + 1, q + 1]))
	for cap: Array in [[0, false], [n, true]]:
		var o: int = int(cap[0]) * rows.size()
		for k2 in range(1, rows.size() - 1):
			idx.append_array(PackedInt32Array([o, o + k2, o + k2 + 1] if cap[1] else [o, o + k2 + 1, o + k2]))
	var mesh: ArrayMesh = MeshKit.build(v, uv, idx)
	if (mesh.surface_get_arrays(0)[Mesh.ARRAY_NORMAL] as PackedVector3Array)[rows.size() * 6 + 1].y < 0.0:
		for t2 in range(0, idx.size(), 3):
			var s: int = idx[t2 + 1]
			idx[t2 + 1] = idx[t2 + 2]
			idx[t2 + 2] = s
		mesh = MeshKit.build(v, uv, idx)
	C.stand(b, mesh, K.mat("cave"))


func _winch(i: int, p: Vector3, yaw: float) -> void:
	var b := WorldProps.body(g, p, yaw)
	b.set_meta("nobake", true)
	for sx: float in [-0.62, 0.62]:
		K.pole(b, Vector3(sx, -0.1, -0.35), Vector3(sx * 0.92, 1.05, 0.0), 0.075)
		K.pole(b, Vector3(sx, -0.1, 0.35), Vector3(sx * 0.92, 1.05, 0.0), 0.075)
	WorldProps.collider(b, Vector3(1.35, 1.1, 0.7), Vector3(0, 0.55, 0))
	var drum := Node3D.new()
	drum.position = Vector3(0, 0.95, 0)
	b.add_child(drum)
	WorldProps.part(drum, MeshKit.tube(PackedVector3Array([Vector3(-0.72, 0, 0), Vector3(0.72, 0, 0)]), [0.13, 0.13], 12, Vector3.UP), K.mat("prop"))
	for k in 6:
		WorldProps.part(drum, MeshKit.ring(0.15, 0.15, Vector2(0.03, 0.03), 14, 5), WorldProps.mat("rope"), Vector3(-0.25 + k * 0.075, 0, 0), Vector3.ONE, Vector3(0, 0, PI * 0.5))
	for k2 in 4:
		var a: float = k2 * PI * 0.5
		for sx2: float in [-0.80, 0.80]:
			WorldProps.part(drum, MeshKit.tube(PackedVector3Array([Vector3(sx2, 0, 0), Vector3(sx2, cos(a) * 0.52, sin(a) * 0.52)]), [0.035, 0.028], 6), K.mat(["red", "cream", "blue"][i]))
	WorldProps.part(b, MeshKit.tube(PackedVector3Array([Vector3(0, 1.05, -0.1), Vector3(0.1, 3.2, -0.9)]), [0.025, 0.025], 5), WorldProps.mat("rope"))
	winches.append(drum)
	var it := Interactable.new("Turn the winch", 2.0, func() -> void: turn(i))
	it.position = Vector3(0, 1.0, 0.7)
	b.add_child(it)
	it.enabled = not GameState.flag("gg_winch%d" % i)
	_spots.append(it)
	winch_at.append(p + Basis(Vector3.UP, yaw) * Vector3(0, 0, 0.95))
	if not it.enabled:
		drum.rotation.x = 2.2


func turn(i: int) -> void:
	if GameState.flag("gg_winch%d" % i):
		return
	GameState.flags["gg_winch%d" % i] = true
	_spots[i].enabled = false
	Sfx.play("stone", -5.0, 1.3)
	create_tween().tween_property(winches[i], "rotation:x", 2.2 + TAU, 1.6).set_trans(Tween.TRANS_SINE)
	var n: int = turned()
	var tw := create_tween()
	tw.tween_interval(0.9)
	if n < 3:
		tw.tween_callback(func() -> void: Sfx.play("block", -3.0, 0.5))
		tw.tween_property(board, "position:y", BED + 0.12 * n, 0.25)
		g.say(["The winch goes round as if it had been oiled yesterday. Across the yard the great board shrugs, and one of its three chains goes slack.",
			"Another chain lets go. The board drops a hand's breadth, thinks better of it, and hangs there on the last one."][n - 1] + ("\n---\nFlick: \"One! Two to go. ...Did you hear that? Behind it. Something BREATHED.\"" if n == 1 else ""))
	else:
		GameState.flags["gg_board"] = true
		tw.tween_callback(func() -> void: Sfx.play("stone", -1.0, 0.45))
		tw.tween_property(board, "position:y", BED + 6.3, 2.4).set_trans(Tween.TRANS_QUAD)
		g.say("The last chain runs. All the way across the yard the great board goes up into the roof, streaming, and the water on this side goes to see what is on that one.\n---\nSomething, on that one, breathes out.\n---\nFlick: \"I'd like it noted that I did say.\"")
	GameState.save_game()


# ---------------------------------------------------------------- the hall

func _hall() -> void:
	var at := Vector3(HALL.x, 0, HALL.y)
	var prof := func(a: float) -> PackedVector2Array:
		var lane: bool = cos(a) > 0.0 and _in_lane(a, 3.2, HR) > 0.5
		var out := PackedVector2Array([Vector2(0, -6.0), Vector2(8.0, -5.8), Vector2(HR - 1.4, -4.8 if not lane else BED)])
		if lane:
			out.append_array(PackedVector2Array([Vector2(HR, BED), Vector2(HR + 0.4, BED), Vector2(20.3, BED + 0.02)]))
		else:
			out.append_array(PackedVector2Array([Vector2(HR, -4.0), Vector2(HR + 0.02, QUAY), Vector2(20.0, QUAY + 0.01)]))
		out.append_array(PackedVector2Array([Vector2(20.2, 1.4), Vector2(20.6, 2.8), Vector2(20.7, 4.4), Vector2(20.4, 6.2), Vector2(19.8, 8.0), Vector2(18.2, 10.2), Vector2(15.4, 12.2), Vector2(11.0, 13.8), Vector2(5.0, 14.8), Vector2(0.0, 15.0)]))
		return out
	K.chamber(g, at, prof, [[0.0, 3.2, BED - 0.1, 8.2], [PI, 1.55, DOOR_Y - 0.45, 3.6]], "cave", 80, 0.55, 6)
	_pool(at, [0.1, 6.0, 12.0, HR + 0.05])
	var rim := WorldProps.body(g, at)
	for k in 56:
		var a2: float = 0.12 + (TAU - 0.36) * (k + 0.5) / 56.0
		WorldProps.part(rim, WorldProps.mesh("gg_coping%d" % (k % 3), func() -> Mesh: return MeshKit.round_box(Vector3(0.75, 0.30, 1.70), 0.05, 0.02, 50 + k % 3)), K.mat("block"), Vector3(cos(a2) * (HR + 0.30), QUAY - 0.10, sin(a2) * (HR + 0.30)), Vector3.ONE, Vector3(0, -a2, 0))
	# three stacks at the water's edge, to be up on: a step, a step, and a top that stands out over the pool
	for a3: float in [PI * 0.42, -PI * 0.42, PI * 0.80]:
		var o := Vector3(cos(a3), 0, sin(a3))
		var t := Vector3(-o.z, 0, o.x)
		var b := WorldProps.body(g, at)
		# (kept to the edge: there is room to walk by behind them. They stand on footings that go down into the water)
		_block(b, Vector3(1.9, 1.05, 2.3), o * 17.25 + t * 3.1 + Vector3(0, QUAY + 0.50, 0), -a3)
		_block(b, Vector3(2.0, 1.05, 2.3), o * 17.25 + t * 1.0 + Vector3(0, QUAY + 0.50, 0), -a3 + 0.03)
		_block(b, Vector3(1.9, 1.05, 2.1), o * 17.25 + t * 0.95 + Vector3(0, QUAY + 1.55, 0), -a3 - 0.03)
		for h in 3:
			_block(b, Vector3(3.6 if h == 2 else 2.0, 1.02, 2.4), o * (16.5 if h == 2 else 17.25) - t * 1.4 + Vector3(0, QUAY + 0.51 + h * 1.04, 0), -a3 + 0.02 * h)
		_block(b, Vector3(1.6, 3.4, 5.6), o * 16.95 + t * 0.7 + Vector3(0, QUAY - 1.75, 0), -a3)
		stands.append(on(HALL, a3, 15.6, QUAY + 3.12) - t * 1.4)
	for e: Array in [[0.5, 4.0], [2.2, 5.0], [-2.2, 5.0], [-0.8, 4.0]]:
		K.light(g, on(HALL, e[0], 14.5, e[1]), Color(0.36, 0.80, 0.88), 1.25, 12.0)
	K.light(g, at + Vector3(0, 9.0, 0), Color(0.55, 0.88, 0.80), 1.5, 17.0)
	_glow(HALL, 19.4, 5.0, 12.5, 220)
	for a4: float in [PI * 0.20, -PI * 0.22, PI * 0.62, -PI * 0.68]:
		var s: Vector3 = on(HALL, a4, 17.4, QUAY)
		var sb := WorldProps.body(g, s, -a4)
		_block(sb, Vector3(1.2, 0.8, 1.6), Vector3(0, 0.38, 0), 0.1)
		if a4 > 0.0:
			_block(sb, Vector3(1.0, 0.7, 1.1), Vector3(0.05, 1.12, 0.1), 0.4)
	# the stair that was
	var st := WorldProps.body(g, on(HALL, PI, 19.3, 0.0), 0.0)
	for k2 in 3:
		_block(st, Vector3(0.9, 0.34, 1.0), Vector3(-0.1, QUAY + 0.15 + k2 * 0.36, 2.6 + (2 - k2) * 0.7), 0.0)
	_block(st, Vector3(3.0, 0.36, 2.6), Vector3(0.75, DOOR_Y - 0.21, 0.0), 0.0)
	for z2: float in [-0.8, 0.8]:
		K.pole(st, Vector3(1.7, DOOR_Y - 0.4, z2), Vector3(-0.6, DOOR_Y - 2.2, z2), 0.13)
	VillageBuild.kept_stone(g, "gg_s_hall1", 20, on(HALL, 0.9, 6.0, -5.9))
	VillageBuild.kept_stone(g, "gg_s_hall2", 5, on(HALL, -PI * 0.68, 17.6, QUAY + 0.02))


# ---------------------------------------------------------------- Harriet's room

func _harriet() -> void:
	var o: Vector3 = on(HALL, PI, 19.9, DOOR_Y)
	var f := Transform3D(Basis(Vector3(0, 0, -1), Vector3.UP, Vector3(1, 0, 0)), o)
	K.tunnel(g, f, PackedVector3Array([Vector3(0, 0, 0.3), Vector3(0, 0, -1.6), Vector3(0, 0.01, -3.2), Vector3(0, 0.01, -5.4), Vector3(0, 0.01, -8.4), Vector3(0, 0.01, -10.2)]), [[1.12, 2.45], [1.1, 2.35], [2.6, 3.2], [3.7, 3.7], [3.6, 3.6], [2.6, 3.0]], "cave", 0.62, 0.18, true, "cave")
	room = f * Vector3(0, 0.1, -4.2)
	var b := WorldProps.body(g, f.origin, f.basis.get_euler().y)
	K.lamp(g, f * Vector3(0.6, 3.1, -5.6), 0.7, true, 9.0)
	# her bench, tidy
	WorldProps.box(b, Vector3(2.5, 0.10, 0.9), Vector3(-1.7, 0.84, -8.6), K.mat("plank"), Vector3.ZERO, false, 0.02)
	for x: float in [-2.75, -0.65]:
		WorldProps.box(b, Vector3(0.12, 0.82, 0.7), Vector3(x, 0.41, -8.6), K.mat("prop"), Vector3.ZERO, false, 0.02)
	WorldProps.collider(b, Vector3(2.5, 0.9, 0.9), Vector3(-1.7, 0.45, -8.6))
	# a stool, a bed made up as tight as a drum, a rug, a shelf of rolled plans, her hat
	KeepKit.stool(b, Vector3(-1.7, 0.0, -7.6), K.mat("plank"))
	WorldProps.box(b, Vector3(1.0, 0.30, 2.1), Vector3(-2.75, 0.34, -5.2), K.mat("prop"), Vector3.ZERO, true, 0.03)
	WorldProps.part(b, MeshKit.round_box(Vector3(1.04, 0.16, 2.0), 0.07, 0.03, 5), WorldProps.cloth(Color(0.52, 0.24, 0.20)), Vector3(-2.75, 0.55, -5.15))
	WorldProps.part(b, MeshKit.round_box(Vector3(0.80, 0.17, 0.42), 0.08, 0.03, 6), WorldProps.cloth(Color(0.84, 0.80, 0.70)), Vector3(-2.75, 0.69, -6.0))
	for r in 5:
		WorldProps.part(b, MeshKit.column([[0.0, 1.55 - r * 0.29, 1.05 - r * 0.20], [0.012 + r * 0.004, 1.54 - r * 0.29, 1.04 - r * 0.20]], 26), WorldProps.cloth([Color(0.50, 0.20, 0.16), Color(0.80, 0.70, 0.48), Color(0.22, 0.34, 0.40), Color(0.80, 0.70, 0.48), Color(0.50, 0.20, 0.16)][r]), Vector3(-0.35, 0.012, -4.6))
	K.plank(b, Vector3(1.0, 2.1, -9.35), Vector3(2.6, 2.1, -9.0), 0.36, 0.05)
	for r2 in 7:
		var rp := Vector3(1.12 + r2 * 0.20, 2.19 + 0.02 * (r2 % 2), -9.33 + r2 * 0.045)
		WorldProps.part(b, MeshKit.tube(PackedVector3Array([rp - Vector3(0, 0, 0.17), rp + Vector3(0, 0, 0.18)]), [0.055, 0.055], 8), K.mat("cream"))
	# two axes on two pegs, one good
	for k in 2:
		var p := Vector3(-0.9 + k * 0.7, 2.05, -9.65)
		WorldProps.part(b, MeshKit.tube(PackedVector3Array([p, p + Vector3(0.02, -0.4, 0.02), p + Vector3(-0.02, -0.95, 0.05)]), [0.028, 0.024, 0.034], 7), K.mat("plank"))
		WorldProps.part(b, WorldProps.mesh("gg_axe", func() -> Mesh: return MeshKit.tube(PackedVector3Array([Vector3(-0.08, 0, 0), Vector3(0.02, 0, 0), Vector3(0.14, 0.0, 0), Vector3(0.22, 0.01, 0)]), [Vector2(0.05, 0.035), Vector2(0.055, 0.035), Vector2(0.085, 0.016), Vector2(0.13, 0.003)], 8, Vector3.UP)), K.mat("bronze" if k == 0 else "rust"), p + Vector3(0.0, -0.06, 0))
		K.pole(b, p + Vector3(0, -0.16, -0.25), p + Vector3(0, -0.14, 0.06), 0.02)
	# six boards of the deck, laid out on trestles like somebody ill
	var bed := Vector3(1.55, 0.0, -6.4)
	for z: float in [-1.0, 1.0]:
		WorldProps.box(b, Vector3(1.9, 0.12, 0.14), bed + Vector3(0, 0.56, z), K.mat("prop"), Vector3.ZERO, false, 0.02)
		for x2: float in [-0.75, 0.75]:
			K.pole(b, bed + Vector3(x2 * 1.12, -0.02, z), bed + Vector3(x2, 0.56, z), 0.05)
	for k2 in 6:
		K.plank(b, bed + Vector3(-0.90 + k2 * 0.36, 0.66, -1.45 + 0.05 * sin(k2 * 3.0)), bed + Vector3(-0.90 + k2 * 0.36, 0.66, 1.40 if k2 % 2 else 1.44), 0.34, 0.08, "grey_plank")
	WorldProps.collider(b, Vector3(2.2, 0.7, 2.9), bed + Vector3(0, 0.35, 0))
	var ash := Mats.toon(Color(0.62, 0.62, 0.64), {"outline": 0.0, "grain": 0.4, "grain_scale": 9.0, "rim": 0.0})
	for k3 in 4:                         # long narrow feet, and a long stride
		var q: Vector3 = bed + Vector3(-0.15 + 0.32 * (k3 % 2), 0.705, 1.12 - k3 * 0.70)
		WorldProps.part(b, WorldProps.mesh("gg_print", func() -> Mesh: return MeshKit.tube(PackedVector3Array([Vector3(0, 0, 0.17), Vector3(0, 0, 0.09), Vector3(0, 0, -0.02), Vector3(0, 0, -0.13), Vector3(0, 0, -0.19)]), [Vector2(0.03, 0.005), Vector2(0.052, 0.007), Vector2(0.034, 0.006), Vector2(0.058, 0.007), Vector2(0.03, 0.004)], 10)), ash, q, Vector3.ONE, Vector3(0, 0.08 * (1 - 2 * (k3 % 2)), 0))
	var pic := WorldProps.painting(g, f * Vector3(3.30, 1.75, -7.6), Vector2(1.9, 1.7), Color(0.30, 0.38, 0.52), 5, true, 0.35)
	pic.basis = f.basis * Basis(Vector3.UP, -PI * 0.5 - 0.10)
	var back := WorldProps.body(g, f * Vector3(3.42, 0.01, -7.6), f.basis.get_euler().y - PI * 0.5 - 0.10)
	for sx: float in [-0.85, 0.85]:
		K.pole(back, Vector3(sx * 1.1, 0.0, 0.10), Vector3(sx, 2.75, -0.02), 0.045)
	WorldProps.part(back, MeshKit.round_box(Vector3(2.05, 1.85, 0.08), 0.03, 0.02, 3), K.mat("plank"), Vector3(0, 1.75, 0.03))
	WorldProps.plaque(g, f * Vector3(2.5, 1.1, -7.6), "Look at the picture", "House paint, on boards, by somebody who was better at bridges. A girl with red hair has both hands flat against a gate, and is pushing it shut. Behind her stands something tall and grey that she has not turned round to look at, because she knows it is there.\n---\nFlick: \"She's got your - \"\n\nFlick stops.\n\nFlick: \"She's got lovely HAIR, hasn't she.\"", 2.0)
	WorldProps.plaque(g, f * Vector3(0.35, 0.9, -6.4), "Look at the boards", "Six planks off a bridge, sound as the day they were laid. Down the middle of them goes a line of footprints, long and narrow, in ash that has set as hard as slate.\n\nThey go as far as the end of the boards, where the wood is cut across, clean, in twenty strokes. They do not come back.\n---\nFlick: \"So it fell in. ...It DID fall in. Didn't it? Ember?\"", 1.7)
	WorldProps.plaque(g, f * Vector3(-1.7, 1.0, -7.8), "Read the tally", _tally, 1.8)
	WorldProps.part(b, MeshKit.round_box(Vector3(0.62, 0.86, 0.04), 0.02, 0.01, 9), K.mat("cream"), Vector3(-1.9, 1.30, -8.85), Vector3.ONE, Vector3(-0.18, 0.05, 0))
	for k4 in 7:
		WorldProps.part(b, WorldProps.mesh("gg_letters%d" % (k4 % 3), func() -> Mesh: return MeshKit.round_box(Vector3([0.16, 0.10, 0.21][k4 % 3], 0.035, 0.01), 0.004)), K.mat("dark"), Vector3(-1.95 + 0.04 * (k4 % 2), 1.60 - k4 * 0.095, -8.815 - 0.0175 * (6 - k4)), Vector3(1.8, 0.6, 1.0), Vector3(-0.18, 0.05, 0))
	if not GameState.flag("gg_builder_shard"):
		var glim := Node3D.new()
		glim.position = f * Vector3(-1.0, 0.98, -8.5)
		glim.set_meta("nobake", true)
		g.add_child(glim)
		WorldProps.part(glim, MeshKit.gem(6, 0.5, 1.0, 0.8, 0.12), Mats.toon(Color(1.0, 0.55, 0.12), {"emission": Color(1.8, 0.7, 0.08), "outline": 0.006}), Vector3.ZERO, Vector3.ONE * 0.16)
		K.light(glim, Vector3(0, 0.2, 0), Color(1.0, 0.55, 0.2), 0.8, 2.5)
		var it := Interactable.new("Pick up the paperweight", 1.6, Callable())
		it.position = f * Vector3(-0.75, 0.95, -7.7)
		it.action = func() -> void:
			GameState.flags["gg_builder_shard"] = true
			it.enabled = false
			glim.queue_free()
			GameState.show_message("She had been using it to keep her papers flat. It has left a warm ring on every page.")
			GameState.add_shard()
			GameState.save_game()
		g.add_child(it)


func _tally() -> String:
	if not GameState.flag("gg_truth"):
		GameState.flags["gg_truth"] = true
		GameState.save_game.call_deferred()
	return "TALLY OF THE LOW BRIDGE.\nPlanks, 412: sound. Props, 40: sound. Bolts: sound. Builder: sound.\n---\nFirst frost. Something has come over from the field side these three nights, as far as the middle, and stood. It is tall. Where it has stood, the boards are grey.\n\nTonight Sunreach bell stopped, and it did not stop at the middle.\n---\nThere was a girl on the bridge with red hair that I never saw before. She said, have you two axes. I took the west side and she took the east. Twenty strokes each. She said sorry to the bridge first.\n---\nShe went over to the far side before the last one. I said, you'll be on the wrong side of it. She said, no, this is the right side.\n\nThen she nodded, and I cut it.\n---\nIt did not fall. I CUT it. It was good work and it didn't want to go. They will say it fell, and I shall let them, because if I say why, somebody will go and look.\n\nI am sorry about the bridge.\n- H. Trestle\n---\nFlick does not say anything at all for a while.\n\nFlick: \"...Dorrit thinks it just FELL. They all do. Somebody ought to tell her.\""


# ---------------------------------------------------------------- every frame

func _physics_process(delta: float) -> void:
	var ember := get_tree().get_first_node_in_group("player") as EmberPlayer
	if ember == null or not holds(ember.global_position):
		return
	_t += delta
	_move_floats()
