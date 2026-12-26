class_name NestwoodVillage
extends RefCounted
## Highbough: the village in the crowns of the five great trees of the Great Hollow. One spiral stair climbs from the
## ground; rope bridges join the decks; a lookout stands over the last of them. Five night-lamps once showed the
## birds the way home. When all five burn again, the High Road - the bridge out over the wood to the
## Mother Tree - is let down.

const L := preload("res://scripts/world/nestwood_land.gd")
const TRUNK := 2.3
## The great trees: [where, height of the deck, its radius].
const DECKS: Array = [
	[Vector2(-15, 0), 6.0, 7.0],
	[Vector2(7, -14), 8.5, 7.4],
	[Vector2(23, 6), 11.0, 7.4],
	[Vector2(5, 26), 9.5, 6.8],
	[Vector2(-18, 25), 7.5, 7.2],
]
## The ground stair: the bearings (about the first tree) where it leaves the earth and where it meets the deck.
const STAIR_FOOT := 0.95
const STAIR_TOP := 5.15
## ...and the lookout's, winding the other way so it stays clear of both bridges.
const LOOK_FOOT := 1.75
const LOOK_TOP := -2.77
const LINKS: Array = [[0, 1], [1, 2], [2, 3], [3, 4]]
const LOOKOUT_Y := 16.0
const LOOKOUT_R := 3.9
const HIGH_ROAD: Array[Vector2] = [Vector2(23, 6), Vector2(51, 32), Vector2(66, 52)]
const HIGH_Y: Array[float] = [16.0, 18.0, 17.0]
const LAMPS: Array = ["the Stair Tree", "the lookout", "the islet", "the tall stump", "the root cellar"]
const LAMP_REWARD := 40

var n: Nestwood
var lamps: Array[FireTarget] = []
var road: Node3D                    # the High Road's planks
var road_shapes: Array[CollisionShape3D] = []
var folk: Array[Villager] = []
var _bark: ShaderMaterial
var _wood: ShaderMaterial
var _pale: ShaderMaterial
var _rope: ShaderMaterial


func _init(wood: Nestwood) -> void:
	n = wood
	_bark = Mats.toon(Color(0.36, 0.26, 0.18), {"color2": Color(0.46, 0.35, 0.24), "gradient": 1.0, "outline": 0.04, "grain": 0.6, "grain_scale": 1.1, "moss_amount": 0.7, "shade_soft": 0.07})
	_wood = WorldProps.mat("wood")
	_pale = WorldProps.mat("pale_wood")
	_rope = WorldProps.mat("rope")
	for i in DECKS.size():
		_giant(DECKS[i][0], 30.0 + (i * 7) % 5, i)
	_decks()
	_stair(DECKS[0][0], 0.0, 6.0, 7.0 + 0.95, STAIR_FOOT, STAIR_TOP, true)
	_stair(DECKS[2][0], 11.0, LOOKOUT_Y, LOOKOUT_R + 0.8, LOOK_FOOT, LOOK_TOP, false)
	for l: Array in LINKS:
		_link(int(l[0]), int(l[1]))
	_high_road()
	_huts()
	_lamps()
	_people()
	_below()


static func deck_y(i: int) -> float:
	return float(DECKS[i][1])


## A point on deck i, `r` metres from the trunk at the given bearing.
static func on_deck(i: int, bearing: float, r: float) -> Vector3:
	var c: Vector2 = DECKS[i][0]
	return Vector3(c.x + cos(bearing) * r, deck_y(i), c.y + sin(bearing) * r)


static func bearing(a: Vector2, b: Vector2) -> float:
	return atan2(b.y - a.y, b.x - a.x)


# ---------------------------------------------------------------- the great trees

func _giant(at: Vector2, tall: float, seed_: int) -> void:
	var b := WorldProps.body(n, n.ground(at.x, at.y) - Vector3(0, 0.6, 0), seed_ * 1.3)
	WorldProps.part(b, MeshKit.column([[0.0, 4.2, 4.0], [1.4, 3.0, 2.9], [4.0, TRUNK, TRUNK * 1.05], [14.0, TRUNK * 0.92, TRUNK * 0.96], [22.0, 1.75, 1.7], [tall, 0.8, 0.8]], 18), _bark)
	WorldProps.cyl(b, TRUNK, tall)
	for k in 8:
		var a: float = TAU * k / 8.0 + 0.2
		var o := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-sin(a), 0, cos(a)) * sin(k * 1.9 + seed_)
		var pts := MeshKit.bezier(o * 1.9 + Vector3(0, 3.0, 0), o * 3.2 + Vector3(0, 1.7, 0), o * 4.2 + side * 0.6 + Vector3(0, 0.9, 0), o * (5.6 + sin(k * 2.0) * 0.8) + side * 1.5 + Vector3(0, 0.2, 0), 6)
		WorldProps.part(b, MeshKit.tube(pts, [0.9, 0.85, 0.72, 0.6, 0.48, 0.34, 0.12], 8), _bark)
		Outdoor.limb_collider(b, pts[1], pts[5], 0.45)
	# boughs well above the roofs, and a crown that closes over the hollow
	var tints: Array[Color] = [Color(0.17, 0.40, 0.17), Color(0.25, 0.47, 0.17), Color(0.70, 0.40, 0.11)]
	for k2 in 7:
		var a2: float = k2 * 2.4 + seed_
		var o2 := Vector3(cos(a2), 0, sin(a2))
		var y: float = 20.5 + k2 * 1.3
		var pts2 := MeshKit.bezier(o2 * 1.0 + Vector3(0, y, 0), o2 * 4.0 + Vector3(0, y + 0.6, 0), o2 * 6.5 + Vector3(0, y + 2.5, 0), o2 * 9.0 + Vector3(0, y + 4.0, 0), 6)
		WorldProps.part(b, MeshKit.tube(pts2, [0.75, 0.68, 0.6, 0.5, 0.4, 0.3, 0.12], 7), _bark)
		var c: Color = tints[2 if (k2 + seed_) % 6 == 0 else k2 % 2]
		var leaf: ShaderMaterial = _leaf(c)
		var r: float = 4.2 + sin(k2 * 3.1 + seed_) * 0.8
		WorldProps.part(b, n._canopy[k2 % 5], leaf, pts2[6] + Vector3(0, 1.4, 0), Vector3(r, r * 0.66, r), Vector3(0, a2, 0))
		WorldProps.part(b, n._canopy[(k2 + 2) % 5], leaf, pts2[4] + Vector3(0, 2.4, 0), Vector3(r, r * 0.6, r) * 0.72, Vector3(0, a2 * 2.0, 0))
	WorldProps.part(b, n._canopy[seed_ % 5], _leaf(tints[1]), Vector3(0, tall + 0.6, 0), Vector3(6.0, 4.0, 6.0))
	# shelf fungus up the trunk
	for k3 in 6:
		var a3: float = k3 * 1.9 + seed_ * 0.8
		WorldProps.part(b, MeshKit.column([[0.0, 0.18, 0.18], [0.08, 0.48, 0.48], [0.14, 0.44, 0.44]], 12), n._bush_mats[2], Vector3(cos(a3) * 2.35, 1.8 + k3 * 0.55, sin(a3) * 2.35))


var _leaves: Dictionary = {}

func _leaf(c: Color) -> ShaderMaterial:
	if not _leaves.has(c):
		_leaves[c] = Mats.toon(c, {"color2": c.darkened(0.5), "gradient": 1.0, "outline": 0.05, "outline_color": c.darkened(0.8), "rim": 0.3, "shade_soft": 0.12, "grain": 0.5, "grain_scale": 1.1})
	return _leaves[c]


# ---------------------------------------------------------------- decks, stairs, bridges

func _decks() -> void:
	for i in DECKS.size():
		var c: Vector2 = DECKS[i][0]
		var gaps: Array = []
		for l: Array in LINKS:
			if int(l[0]) == i:
				gaps.append([bearing(c, DECKS[int(l[1])][0]), 0.24])
			elif int(l[1]) == i:
				gaps.append([bearing(c, DECKS[int(l[0])][0]), 0.24])
		if i == 0:
			gaps.append([STAIR_TOP - 0.10, 0.28])
		if i == 1:
			gaps.append([1.75, 0.2])             # the jumping-off plank over the hollow
		_deck(c, deck_y(i), DECKS[i][2], gaps)
	var top: Vector2 = DECKS[2][0]
	_deck(top, LOOKOUT_Y, LOOKOUT_R, [[LOOK_TOP + 0.05, 0.42], [bearing(HIGH_ROAD[0], HIGH_ROAD[1]), 0.36]])
	var plank := WorldProps.body(n, on_deck(1, 1.75, 8.2) - Vector3(0, 0.12, 0), -1.75)
	WorldProps.box(plank, Vector3(2.8, 0.14, 0.9), Vector3.ZERO, _pale)


## A round deck of planks about a trunk, braced from below, roped at the edge. gaps: [bearing, half-angle].
func _deck(c: Vector2, y: float, r: float, gaps: Array) -> void:
	var b := WorldProps.body(n, Vector3(c.x, y, c.y))
	var count: int = int(r * 6.4)
	var inner := 1.8
	var arc: float = TAU * r / count
	for k in count:
		var a: float = TAU * k / count
		var ln: float = r - inner + sin(k * 5.3) * 0.13
		# wedge-shaped boards, each a hair higher or lower than its neighbour
		var st := MeshKit.shaped_plank(ln, arc * inner / r * 0.97, arc * 0.95, 0.14)
		WorldProps.part(b, st, _pale if k % 5 == 0 else _wood, Vector3(cos(a) * inner, -0.09 + sin(k * 3.7) * 0.012, sin(a) * inner), Vector3.ONE, Vector3(0, -a, 0))
	WorldProps.part(b, MeshKit.ring(r * 0.93, r * 0.93, Vector2(0.13, 0.15), 40, 6), _bark, Vector3(0, -0.30, 0))
	WorldProps.part(b, MeshKit.ring(r * 0.55, r * 0.55, Vector2(0.12, 0.14), 30, 6), _bark, Vector3(0, -0.30, 0))
	WorldProps.cyl(b, r, 0.4, Vector3(0, -0.42, 0))
	for k2 in 8:
		var a2: float = TAU * k2 / 8.0 + 0.2
		var o := Vector3(cos(a2), 0, sin(a2))
		WorldProps.part(b, MeshKit.tube(MeshKit.bezier(o * 1.9 + Vector3(0, -minf(3.4, r * 0.6), 0), o * 2.4 + Vector3(0, -1.9, 0), o * r * 0.55 + Vector3(0, -1.0, 0), o * r * 0.92 + Vector3(0, -0.3, 0), 6), [0.26, 0.24, 0.22, 0.20, 0.18, 0.17, 0.15], 7), _bark)
	# posts and rope, left open where a bridge or a stair comes in
	var posts: int = maxi(9, int(r * 2.9))
	var open := func(a: float) -> bool:
		for g: Array in gaps:
			if absf(angle_difference(a, float(g[0]))) < float(g[1]):
				return true
		return false
	for k3 in posts:
		var a3: float = TAU * k3 / posts
		var a4: float = TAU * (k3 + 1) / posts
		if open.call(a3):
			continue
		var p := Vector3(cos(a3), 0, sin(a3)) * (r - 0.16)
		WorldProps.part(b, MeshKit.column([[-0.3, 0.075, 0.075], [0.95, 0.06, 0.06], [1.02, 0.085, 0.085], [1.08, 0.03, 0.03]], 7), _wood, p)
		if open.call(a4) or open.call((a3 + a4) * 0.5):
			continue
		var q := Vector3(cos(a4), 0, sin(a4)) * (r - 0.16)
		for h: float in [0.5, 0.92]:
			WorldProps.part(b, MeshKit.tube(PackedVector3Array([p + Vector3(0, h, 0), (p + q) * 0.5 + Vector3(0, h - 0.09, 0), q + Vector3(0, h, 0)]), [0.028, 0.028, 0.028], 5), _rope)
		WorldProps.collider(b, Vector3(p.distance_to(q), 0.95, 0.08), (p + q) * 0.5 + Vector3(0, 0.47, 0), Vector3(0, -(a3 + a4) * 0.5 + PI * 0.5, 0))


## A walkable strip through a run of points: `half` wide, both faces solid.
static func strip_shape(pts: PackedVector3Array, sides: PackedVector3Array, half: float) -> CollisionShape3D:
	var f := PackedVector3Array()
	for i in pts.size() - 1:
		var a: Vector3 = pts[i] - sides[i] * half
		var b: Vector3 = pts[i] + sides[i] * half
		var c: Vector3 = pts[i + 1] - sides[i + 1] * half
		var d: Vector3 = pts[i + 1] + sides[i + 1] * half
		f.append_array(PackedVector3Array([a, b, c, b, d, c]))
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(f)
	var cs := CollisionShape3D.new()
	cs.shape = shape
	return cs


## A stair of split logs winding round a tree, from height y0 at bearing a0 to y1 at a1. It lands on the
## deck's edge. `ground`: its foot rests on the earth.
func _stair(c: Vector2, y0: float, y1: float, r: float, a0: float, a1: float, foot: bool) -> void:
	var b := WorldProps.body(n, Vector3(c.x, 0, c.y))
	var low: float = n.height_at(c.x + cos(a0) * r, c.y + sin(a0) * r) if foot else y0
	var steps: int = int(absf(a1 - a0) * r / 0.42)
	var pts := PackedVector3Array()
	var sides := PackedVector3Array()
	for k in steps + 1:
		var f: float = float(k) / steps
		var a: float = lerpf(a0, a1, f)
		var y: float = lerpf(low, y1, clampf(f * 1.10, 0.0, 1.0))
		var o := Vector3(cos(a), 0, sin(a))
		pts.append(o * r + Vector3(0, y, 0))
		sides.append(o)
		if k < steps:
			WorldProps.part(b, WorldProps.mesh("nw_step", func() -> Mesh: return MeshKit.round_box(Vector3(1.9, 0.13, 0.36), 0.05, 0.03, 7)), _pale if k % 6 == 0 else _wood, o * r + Vector3(0, y - 0.05, 0), Vector3.ONE, Vector3(0, -a, 0))
		if k % 6 == 0:
			var out: Vector3 = o * (r + 0.86) + Vector3(0, y, 0)
			WorldProps.part(b, MeshKit.column([[-0.35, 0.06, 0.06], [0.92, 0.05, 0.05], [1.0, 0.07, 0.07]], 6), _wood, out)
			if k > 0:
				var pa: float = lerpf(a0, a1, float(k - 6) / steps)
				var py: float = lerpf(low, y1, clampf(float(k - 6) / steps * 1.10, 0.0, 1.0))
				var was := Vector3(cos(pa) * (r + 0.86), py, sin(pa) * (r + 0.86))
				WorldProps.part(b, MeshKit.tube(PackedVector3Array([was + Vector3(0, 0.88, 0), (was + out) * 0.5 + Vector3(0, 0.80, 0), out + Vector3(0, 0.88, 0)]), [0.028, 0.028, 0.028], 5), _rope)
				var mid: Vector3 = (was + out) * 0.5
				if y > low + 1.2:
					WorldProps.collider(b, Vector3(0.08, 1.0, was.distance_to(out)), mid + Vector3(0, 0.5, 0), Vector3(0, -(a + pa) * 0.5, 0))
			if foot and y > low + 0.9:
				WorldProps.part(b, MeshKit.tube(PackedVector3Array([o * 2.0 + Vector3(0, y - 1.3, 0), o * (r - 0.6) + Vector3(0, y - 0.14, 0)]), [0.13, 0.10], 6), _bark)
	b.add_child(strip_shape(pts, sides, 0.95))
	# a rail across the far end: the way off is sideways, on to the deck
	var end: Vector3 = pts[steps]
	var eo: Vector3 = sides[steps]
	for h: float in [0.5, 0.92]:
		WorldProps.part(b, MeshKit.tube(PackedVector3Array([end - eo * 0.8 + Vector3(0, h, 0), end + Vector3(0, h - 0.05, 0), end + eo * 0.9 + Vector3(0, h, 0)]), [0.03, 0.03, 0.03], 5), _rope)
	for s: float in [-0.8, 0.9]:
		WorldProps.part(b, MeshKit.column([[-0.3, 0.07, 0.07], [1.0, 0.055, 0.055]], 7), _wood, end + eo * s)
	WorldProps.collider(b, Vector3(1.9, 1.0, 0.1), end + Vector3(0, 0.5, 0), Vector3(0, -a1, 0))


## A rope bridge between two deck edges.
func _bridge(a: Vector3, b: Vector3, sag: float) -> Array:
	var body := WorldProps.body(n, a)
	var span: Vector3 = b - a
	var flat := Vector3(span.x, 0, span.z)
	var side: Vector3 = flat.normalized().cross(Vector3.UP)
	var steps: int = int(flat.length() / 0.44)
	var pts := PackedVector3Array()
	var sides := PackedVector3Array()
	var rail_l := PackedVector3Array()
	var rail_r := PackedVector3Array()
	var fat: Array = []
	var yaw: float = atan2(flat.x, flat.z)
	var at := func(f: float) -> Vector3: return Vector3(span.x * f, span.y * smoothstep(0.03, 0.97, f), span.z * f) - Vector3(0, pow(sin(f * PI), 2.0) * sag, 0)
	for k in steps + 1:
		var f: float = float(k) / steps
		var p: Vector3 = at.call(f)
		pts.append(p)
		sides.append(side)
		var next: Vector3 = at.call(minf(1.0, f + 0.02))
		var prev: Vector3 = at.call(maxf(0.0, f - 0.02))
		var tilt: float = -atan2(next.y - prev.y, Vector2(next.x - prev.x, next.z - prev.z).length())
		if k < steps:
			WorldProps.part(body, WorldProps.mesh("nw_board%d" % (k % 3), func() -> Mesh: return MeshKit.round_box(Vector3(1.75 + (k % 3) * 0.08, 0.09, 0.34), 0.035, 0.03, 11 + k % 3)), _pale if k % 4 == 0 else _wood, p + Vector3(0, -0.05, 0), Vector3.ONE, Vector3(tilt, yaw, sin(k * 2.9) * 0.02))
		if k % 3 == 0 or k == steps:
			var lift: float = 0.92 - sin(f * PI) * 0.06
			rail_l.append(p - side * 0.92 + Vector3(0, lift, 0))
			rail_r.append(p + side * 0.92 + Vector3(0, lift, 0))
			fat.append(0.035)
			for s: float in [-1.0, 1.0]:
				WorldProps.part(body, MeshKit.tube(PackedVector3Array([p + side * s * 0.84, p + side * s * 0.92 + Vector3(0, lift, 0)]), [0.018, 0.018], 4), _rope)
	for rail: PackedVector3Array in [rail_l, rail_r]:
		WorldProps.part(body, MeshKit.tube(rail, fat, 6), _rope)
		for k2 in rail.size() - 1:
			var m: Vector3 = (rail[k2] + rail[k2 + 1]) * 0.5
			WorldProps.collider(body, Vector3(0.08, 1.0, rail[k2].distance_to(rail[k2 + 1])), m - Vector3(0, 0.45, 0), Vector3(-atan2(rail[k2 + 1].y - rail[k2].y, flat.length() / (rail.size() - 1)), yaw, 0))
	var floor_ := strip_shape(pts, sides, 0.95)
	body.add_child(floor_)
	return [body, floor_]


func _link(i: int, j: int) -> void:
	var a: float = bearing(DECKS[i][0], DECKS[j][0])
	_bridge(on_deck(i, a, float(DECKS[i][2]) - 0.4), on_deck(j, a + PI, float(DECKS[j][2]) - 0.4), 0.9)


func _high_road() -> void:
	var ends: Array = [LOOKOUT_R, 4.2, 4.6]
	for k in [1, 2]:
		_giant_far(HIGH_ROAD[k], HIGH_Y[k])
		var gaps: Array = [[bearing(HIGH_ROAD[k], HIGH_ROAD[k - 1]), 0.36]]
		gaps.append([bearing(HIGH_ROAD[k], HIGH_ROAD[2] if k == 1 else L.MOTHER), 0.5 if k == 2 else 0.36])
		_deck(HIGH_ROAD[k], HIGH_Y[k], float(ends[k]), gaps)
	road = Node3D.new()
	n.add_child(road)
	for k2 in 2:
		var a: float = bearing(HIGH_ROAD[k2], HIGH_ROAD[k2 + 1])
		var dir := Vector3(cos(a), 0, sin(a))
		var p := Vector3(HIGH_ROAD[k2].x, HIGH_Y[k2], HIGH_ROAD[k2].y) + dir * (float(ends[k2]) - 0.4)
		var q := Vector3(HIGH_ROAD[k2 + 1].x, HIGH_Y[k2 + 1], HIGH_ROAD[k2 + 1].y) - dir * (float(ends[k2 + 1]) - 0.4)
		var made: Array = _bridge(p, q, 1.6 if k2 == 0 else 0.6)
		if k2 == 0:
			var body: StaticBody3D = made[0]
			body.set_meta("nobake", true)
			WorldProps.bake(body)
			body.reparent(road, false)
			for c in body.get_children():
				if c is CollisionShape3D:
					road_shapes.append(c as CollisionShape3D)
	var sign_at := on_deck(2, 0.0, 0.0)
	var post: Vector3 = Vector3(sign_at.x, LOOKOUT_Y, sign_at.z) + Vector3(cos(bearing(HIGH_ROAD[0], HIGH_ROAD[1]) + 0.55), 0, sin(bearing(HIGH_ROAD[0], HIGH_ROAD[1]) + 0.55)) * 3.2
	WorldProps.plaque(n, post + Vector3(0, 1.0, 0), "Look along the High Road", func() -> String:
		if GameState.flag("nw_road_down"):
			return "The High Road, planks and all, running out over the tops of the trees to where one bare crown stands higher than the rest."
		return "The bridge has been hauled in and lashed up. Beyond the gap, a long way out over the leaves, stands one enormous bare tree.\n---\nA tag on the knot, in a careful hand: \"NOT UNTIL ALL FIVE LAMPS ARE LIT. - Y.\"", 1.8)
	_set_road(GameState.flag("nw_road_down"))


func _set_road(down: bool) -> void:
	road.visible = down
	for s in road_shapes:
		s.set_deferred("disabled", not down)


## The two trees out in the wood that carry the High Road.
func _giant_far(at: Vector2, y: float) -> void:
	var foot: Vector3 = n.ground(at.x, at.y) - Vector3(0, 0.8, 0)
	var b := WorldProps.body(n, foot, at.x)
	var tall: float = y + 13.0 - foot.y
	WorldProps.part(b, MeshKit.column([[0.0, 2.8, 2.6], [1.5, 1.7, 1.6], [tall * 0.6, 1.3, 1.3], [tall, 0.4, 0.4]], 14), _bark)
	WorldProps.cyl(b, 1.4, tall)
	for k in 5:
		var a: float = k * 2.5 + at.y
		var o := Vector3(cos(a), 0, sin(a))
		var top: float = y - foot.y + 7.0 + k * 1.3
		var pts := MeshKit.bezier(o * 0.5 + Vector3(0, top, 0), o * 2.0 + Vector3(0, top + 0.4, 0), o * 3.6 + Vector3(0, top + 1.4, 0), o * 5.0 + Vector3(0, top + 2.6, 0), 5)
		WorldProps.part(b, MeshKit.tube(pts, [0.42, 0.38, 0.32, 0.26, 0.18, 0.06], 6), _bark)
		WorldProps.part(b, n._canopy[k], _leaf(Color(0.22, 0.45, 0.17)), pts[5] + Vector3(0, 0.8, 0), Vector3(3.2, 2.0, 3.2))


# ---------------------------------------------------------------- huts, lamps, people

## Little round huts of bent boughs and thatch, a lit window in each, a coloured cloth over each door.
func _huts() -> void:
	var walls: Array[String] = ["plaster", "plaster_rose", "plaster", "plaster_blue"]
	var k := 0
	for e: Array in [[1, -1.9, 1.75], [1, 0.75 + PI * 1.5, 1.5], [2, -0.45, 1.9], [3, 0.6, 1.7], [4, 2.5, 1.85], [4, 3.9, 1.5]]:
		var i: int = e[0]
		var a: float = e[1]
		var r: float = e[2]
		var at: Vector3 = on_deck(i, a, float(DECKS[i][2]) - r + 0.25)
		var b := WorldProps.body(n, at, -a - PI * 0.5 + 0.9)
		WorldProps.part(b, MeshKit.column([[0.0, r, r], [0.9, r * 1.05, r * 1.05], [1.9, r * 0.96, r * 0.96]], 18), WorldProps.mat(walls[k % 4]))
		for w in 9:
			var wa: float = TAU * w / 9.0
			WorldProps.part(b, MeshKit.tube(PackedVector3Array([Vector3(cos(wa) * r * 1.02, -0.05, sin(wa) * r * 1.02), Vector3(cos(wa + 0.1) * r * 1.08, 1.0, sin(wa + 0.1) * r * 1.08), Vector3(cos(wa) * r * 0.98, 2.0, sin(wa) * r * 0.98)]), [0.08, 0.07, 0.06], 6), _bark)
		WorldProps.part(b, MeshKit.column([[1.72, r * 1.42, r * 1.42], [1.95, r * 1.30, r * 1.30], [2.7, r * 0.78, r * 0.78], [3.4, r * 0.28, r * 0.28], [3.75, 0.05, 0.05]], 18), WorldProps.mat("thatch"))
		WorldProps.part(b, WorldProps.ball(), WorldProps.mat("dark_wood"), Vector3(0, 0.85, r * 0.96), Vector3(0.52, 0.98, 0.16))
		WorldProps.part(b, MeshKit.round_box(Vector3(1.1, 0.42, 0.06), 0.03, 0.08, k), WorldProps.cloth([Color(0.72, 0.26, 0.16), Color(0.26, 0.46, 0.54), Color(0.80, 0.60, 0.20)][k % 3]), Vector3(0, 1.62, r * 1.06), Vector3.ONE, Vector3(0.12, 0, 0))
		for wx: float in [0.95, -1.0]:
			var ang: float = wx
			WorldProps.part(b, WorldProps.ball(), WorldProps.mat("glass"), Vector3(sin(ang) * r * 1.0, 1.15, cos(ang) * r * 1.0), Vector3(0.24, 0.24, 0.12), Vector3(0, ang, 0))
			WorldProps.part(b, MeshKit.ring(0.26, 0.26, Vector2(0.05, 0.05), 14, 6), _wood, Vector3(sin(ang) * r * 1.05, 1.15, cos(ang) * r * 1.05), Vector3.ONE, Vector3(PI * 0.5, ang, 0))
		WorldProps.cyl(b, r, 2.6)
		n.lamp_light(b, Vector3(0, 1.5, r + 0.7), null, 7.0)
		k += 1
	# strings of little lights and washing between the trees
	for l: Array in LINKS:
		var a0: Vector3 = on_deck(int(l[0]), bearing(DECKS[int(l[0])][0], DECKS[int(l[1])][0]) + 0.34, float(DECKS[int(l[0])][2]) - 0.2) + Vector3(0, 2.6, 0)
		var a1: Vector3 = on_deck(int(l[1]), bearing(DECKS[int(l[1])][0], DECKS[int(l[0])][0]) - 0.34, float(DECKS[int(l[1])][2]) - 0.2) + Vector3(0, 2.6, 0)
		var b2 := WorldProps.body(n, a0)
		for e2: Array in [[Vector3.ZERO, 0], [a1 - a0, 1]]:
			WorldProps.part(b2, MeshKit.column([[-2.7, 0.07, 0.07], [0.05, 0.05, 0.05]], 6), _wood, e2[0])
		var line := PackedVector3Array()
		var fat: Array = []
		for q in 13:
			var f: float = q / 12.0
			line.append((a1 - a0) * f - Vector3(0, sin(f * PI) * 0.8, 0))
			fat.append(0.018)
			if q % 2 == 1:
				WorldProps.part(b2, WorldProps.ball(), WorldProps.mat("glass"), line[q] - Vector3(0, 0.14, 0), Vector3(0.10, 0.13, 0.10))
		WorldProps.part(b2, MeshKit.tube(line, fat, 4), _rope)


func lit_count() -> int:
	var c := 0
	for i in LAMPS.size():
		c += 1 if GameState.flag("nw_lamp_%d" % i) else 0
	return c


func _lamps() -> void:
	var stump: Vector2 = L.CUTTINGS + Vector2(-1.0, 1.0)
	var spots: Array[Vector3] = [
		on_deck(0, 0.35, 5.6),
		Vector3(DECKS[2][0].x, LOOKOUT_Y, DECKS[2][0].y) + Vector3(cos(-1.3), 0, sin(-1.3)) * 3.0,
		n.ground(L.ISLET.x, L.ISLET.y),
		Vector3(stump.x, n.ground(stump.x, stump.y).y + 6.8, stump.y),
		n.ground(-3.0, 37.5),
	]
	for i in spots.size():
		var lamp := FireTarget.new()
		lamp.position = spots[i]
		n.add_child(lamp)
		lamps.append(lamp)
		if GameState.flag("nw_lamp_%d" % i):
			lamp.lit = true
			lamp._flames.visible = true
			lamp._light.light_energy = 3.0
		lamp.kindled.connect(_kindled.bind(i))
	# the fifth stands in a cellar under a root: a low cave of roots with one way in
	var cave := WorldProps.body(n, spots[4])
	for k in 9:
		var a: float = PI * 0.12 + PI * 0.76 * k / 8.0 + PI * 0.0
		var o := Vector3(cos(a), 0, sin(a))
		WorldProps.part(cave, MeshKit.tube(MeshKit.bezier(o * 3.0 + Vector3(0, -0.4, 0), o * 3.1 + Vector3(0, 1.7, 0), o * 1.8 + Vector3(0, 2.9, 0), Vector3(0, 3.0, -0.6), 6), [0.42, 0.38, 0.34, 0.32, 0.28, 0.24, 0.18], 7), _bark)
		WorldProps.collider(cave, Vector3(0.7, 3.0, 0.9), o * 3.0 + Vector3(0, 1.2, 0), Vector3(0, -a, 0))


func _kindled(i: int) -> void:
	GameState.flags["nw_lamp_%d" % i] = true
	var c: int = lit_count()
	GameState.toast("Night-lamps: %d of 5" % c)
	if c == 1:
		n._say("The old lamp coughs, spits out a beetle, and burns.\n---\nFlick: \"That's one of the lamps they used to light for us! For the BIRDS, I mean. So we could find our way in at night. There'll be others.\"")
	elif c == LAMPS.size():
		Sfx.play("quest", -6.0)
		n._say("All five. High in the crowns of the hollow somebody starts to cheer, and then somebody else, and then a rope goes singing through a pulley.\n---\nFlick: \"They're letting something down. Up at the lookout!\"")
		GameState.flags["nw_road_down"] = true
		GameState.set_objective("Take the High Road from Highbough's lookout to the Mother Tree")
		_set_road(true)
	GameState.save_game()


func _person(i: int, a: float, r: float, look: Dictionary, lines: Array) -> Villager:
	var v := Villager.new(look, lines)
	v.position = on_deck(i, a, r)
	v.rotation.y = atan2(cos(a), sin(a))
	n.add_child(v)
	folk.append(v)
	return v


func _people() -> void:
	var keeper := _person(2, 3.15, 5.0, {"robe": Color(0.26, 0.40, 0.28), "hair": Color(0.80, 0.80, 0.78), "staff": true, "hat": "hood"}, [
		"Nestwarden Ysolde: \"My grandmother lit those lamps every night of her life. My mother lit them until there was nothing left to see by them. I swept the nests. Somebody has to sweep the nests.\""])
	keeper.lead = _ysolde
	_person(1, 3.5, 5.4, {"robe": Color(0.62, 0.36, 0.20), "hair": Color(0.32, 0.18, 0.10), "apron": true}, [
		Villager.by_story([
			["flag:nw_road_down", "Hob: \"You can see the lamps from my window. All five! I've burnt two dinners looking at them.\""],
			["night", "Hob: \"Mind the edge in the dark. We lose more spoons that way.\""],
			["", "Hob: \"Welcome to Highbough! Soup's on. Don't ask what's in it, it's mushrooms. Everything is mushrooms. The CHAIRS are mostly mushrooms.\""]]),
		"Hob: \"We used to live on the ground, you know. Then we cut down one tree too many, and the birds went, and nobody much liked looking at the stumps. So: up.\""])
	_person(3, -2.0, 5.0, {"robe": Color(0.34, 0.44, 0.58), "hair": Color(0.70, 0.62, 0.50), "beard": true, "hat": "straw"}, [
		Villager.by_story([
			["flag:nw_lamp_3", "Old Fenn: \"You lit the one on the tall stump! That was the seventh tree, that was. My grandfather's axe. ...Good. It ought to have a light on it.\""],
			["", "Old Fenn: \"One of the lamps is out in the Cuttings, on the tall stump. No stair to it. You'd want a good arm - or a bit of fire you could THROW.\""]]),
		"Old Fenn: \"Another's on the islet in the Still Pool. There was a boat. There is still a boat, technically. It's under the islet.\""])
	_person(4, -0.9, 4.9, {"robe": Color(0.80, 0.46, 0.22), "hair": Color(0.22, 0.12, 0.08), "scale": 0.72, "hat": "cap"}, [
		"Linnet: \"I know where a lamp is! It's in the root cellar! Right down on the ground at the south end where nobody looks because it's where the cheese went bad!\"",
		"Linnet: \"I've never seen a true phoenix. Gran says they glow. Does yours glow? Is it asleep? Can I hold it? Is it REAL?\"\n\nFlick: \"...I like this one.\""])
	_person(0, 2.6, 4.9, {"robe": Color(0.48, 0.34, 0.46), "hair": Color(0.60, 0.28, 0.12), "basket": true}, [
		Villager.by_story([
			["flag:nw_lamp_0", "Corrie: \"It hasn't burned since I was small. Look at it! Look at your FACE, all lit up. You look like the painting.\""],
			["", "Corrie: \"You came through the mist? On your own feet? Nobody does that. We don't even do that, we've a rope and a basket round the back.\""]]),
		"Corrie: \"There's a plank on Hob's deck the children jump off. The brave ones have kites. If you've got something better than a kite, it's a lovely way down.\""])


func _ysolde() -> String:
	if GameState.flag("heartwood_done") and GameState.flag("nw_thanked"):
		return "Nestwarden Ysolde: \"Forty years I swept those nests, and this morning one of them SHOUTED at me for being in it.\"\n\nShe has been crying, and would like it known that it was the dust."
	if GameState.flag("nw_road_down"):
		if not GameState.flag("nw_thanked"):
			GameState.flags["nw_thanked"] = true
			n._say("Nestwarden Ysolde: \"Five. I counted them twice. I'd forgotten the hollow was so BIG.\"\n---\nNestwarden Ysolde: \"The High Road's down. It goes to the Mother Tree. We've no business there and never had; the road was for whoever lit the lamps. Take this. My mother kept it for somebody, and died cross that they were late.\"")
			GameState.add_shard()
			GameState.add_sunstones(LAMP_REWARD)
			GameState.save_game()
			return " "
		return "Nestwarden Ysolde: \"The Mother Tree's door has a hollow in it. An egg sits there, or used to. I've swept every nest in this wood for forty years and I have never found an egg that fits.\""
	if not GameState.flag("nw_met"):
		GameState.flags["nw_met"] = true
		GameState.set_objective("Light Highbough's five night-lamps with the wand")
		n._say("Nestwarden Ysolde: \"A bird in your hair and soot on your boots. Hm. The wood let you by, did it?\"\n---\nNestwarden Ysolde: \"There were five night-lamps, to show the true phoenixes the way home. They went out all in one night, before I was born, and they won't take a spark from anybody. We've tried. We've tried LAMP OIL.\"\n---\nNestwarden Ysolde: \"The road to the Mother Tree stays up until they're lit. That's the rule. One's below by the stair, one's over our heads. The others will tell you about theirs; they're each quite proud of them.\"")
		return " "
	return "Nestwarden Ysolde: \"%d of five. The Stair Tree, the lookout, the islet in the Still Pool, the tall stump in the Cuttings, and the old root cellar.\"" % lit_count()


# ---------------------------------------------------------------- the floor of the hollow

func _below() -> void:
	n.signpost(-31.0, 0.5, -PI * 0.5, "HIGHBOUGH: up. The stair is round the back of the first tree.\n\nSOUTH: the Still Pool.\nEAST: the Cuttings.\nSOUTH-EAST: grown shut.")
	WorldProps.campfire(n, -2.0, 7.0)
	WorldProps.bench(n, -4.5, 9.0, 2.2)
	WorldProps.bench(n, 1.0, 9.2, -2.4)
	WorldProps.crates(n, 9.0, 8.0, 3)
	WorldProps.barrel(n, 11.0, 9.5)
	for e: Array in [[-22.0, 12.0], [14.0, 18.0], [-6.0, -16.0], [30.0, -8.0]]:
		n.lantern(e[0], e[1])
	# old nests the wood has let fall, swept and mended and set in a row
	var row := WorldProps.body(n, Vector3.ZERO)
	for k in 6:
		var p: Vector3 = n.ground(-10.0 + k * 1.5, 16.0 + sin(k * 1.4) * 0.4)
		WorldProps.part(row, MeshKit.ring(0.42, 0.42, Vector2(0.14, 0.12), 14, 6), WorldProps.mat("nest"), p + Vector3(0, 0.12, 0))
	WorldProps.plaque(n, n.ground(-6.5, 16.0) + Vector3(0, 0.6, 0), "Look at the nests", "Six fallen nests, set in a row, mended with new twigs. Each has a paper tag with a date on it. The dates go back forty years. None of them has ever been slept in.", 2.6)
	var shard := WorldCache.new("nw_rafters", false, 30, "Wedged behind the hut, wrapped in a tea towel: somebody's savings. The note says FOR WHOEVER THE BIRDS COME BACK FOR.")
	shard.position = on_deck(3, 1.45, 5.6)
	shard.rotation.y = -1.45 - PI * 0.5
	n.add_child(shard)
