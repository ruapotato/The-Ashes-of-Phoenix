class_name HeartwoodKit
extends Dungeon
## What the Heartwood is built from. The other dungeons are laid out in boxes; this one is the inside of a
## living tree, so its rooms are round: each is a wobbling oval with a skin of bark that closes overhead,
## and a floor that shows the tree's rings. Rooms and the ways between them are declared first (_plan), then
## grown all at once (_grow), because a wall has to know where its doorways are.
## Also here: the sap (pools and channels with a level and a flow), room-by-room checkpoints, packs and
## remarks that know which floor she is on, and the furniture of the place.

const DEPTH := 0.8           # how deep a sap channel is cut into a floor
const SAP := -0.12           # the level of running sap, against the floor beside it
const DOOR_H := 3.6

class Room:
	var id: String
	var title: String
	var c: Vector3
	var rx: float
	var rz: float
	var h: float
	var wing: String
	var node: Node3D
	var tube := false            # open above: another storey of the same shaft stands on it
	var floored := true
	var walled := true
	var hull := false            # it can be seen from outside as well
	var sd := 0.0
	var low := 1.6               # how far below its floor still counts as being in it
	var back := Vector3.INF      # where a fall or a defeat puts her, if she was last on her feet in here
	var openings: Array = []     # {side, g, w, h}
	var holes: Array[PackedVector2Array] = []
	var beds: Array[PackedVector2Array] = []
	var next: Array[String] = []
	var near: Dictionary = {}

	func wob(a: float) -> float:
		return 1.0 + 0.035 * sin(3.0 * a + sd) + 0.025 * sin(5.0 * a + 1.7 * sd) + 0.018 * sin(7.0 * a + 2.1 * sd)

	func edge(a: float, grow: float = 0.0) -> Vector2:
		var f: float = wob(a)
		return Vector2(c.x + cos(a) * (rx * f + grow), c.z + sin(a) * (rz * f + grow))

	func has(p: Vector3, grow: float = 0.0) -> bool:
		if p.y < c.y - low or p.y >= c.y + h - (0.3 if tube else 0.0):
			return false
		var d := Vector2(p.x - c.x, p.z - c.z)
		var a: float = atan2(d.y / rz, d.x / rx)
		var f: float = wob(a)
		return pow(d.x / (rx * f + grow), 2.0) + pow(d.y / (rz * f + grow), 2.0) < 1.0

	## The angle at which the wall stands at coordinate v on one side ("n", "s": v is an x; "e", "w": a z).
	func angle_at(side: String, v: float) -> float:
		var along_x: bool = side == "n" or side == "s"
		var mid: float = {"e": 0.0, "s": PI * 0.5, "w": PI, "n": PI * 1.5}[side]
		# (the coordinate runs one way along each half of the wall: halve the interval until it fits)
		var lo: float = mid - PI * 0.5
		var hi: float = mid + PI * 0.5
		var rising: bool = (edge(hi).x if along_x else edge(hi).y) > (edge(lo).x if along_x else edge(lo).y)
		for i in 22:
			var m: float = (lo + hi) * 0.5
			var e: Vector2 = edge(m)
			if ((e.x if along_x else e.y) < v) == rising:
				lo = m
			else:
				hi = m
		return (lo + hi) * 0.5

	func wall_at(side: String, v: float) -> float:
		var e: Vector2 = edge(angle_at(side, v))
		return e.y if side == "n" or side == "s" else e.x


class Sap:
	var id: String
	var poly: PackedVector2Array
	var box: Rect2
	var y := 0.0
	var on_y := 0.0
	var off_y := 0.0
	var flow := Vector3.ZERO
	var mid := Vector2.ZERO
	var wet := false
	var mesh: MeshInstance3D
	var lamp: OmniLight3D

	func holds(p: Vector2) -> bool:
		return box.has_point(p) and Geometry2D.is_point_in_polygon(p, poly)


## The colours of each wing, so that a glance at the walls says where in the tree she is.
const WINGS := {
	"gallery": {"dark": Color(0.22, 0.13, 0.08), "light": Color(0.66, 0.46, 0.27), "f_dark": Color(0.36, 0.21, 0.11), "f_light": Color(0.80, 0.57, 0.33), "lamp": Color(1.0, 0.80, 0.48), "seep": 0.35, "moss": 0.35},
	"roots": {"dark": Color(0.06, 0.07, 0.10), "light": Color(0.26, 0.28, 0.31), "f_dark": Color(0.10, 0.10, 0.12), "f_light": Color(0.32, 0.31, 0.30), "lamp": Color(0.40, 0.86, 0.80), "seep": 0.0, "moss": 0.8},
	"sap": {"dark": Color(0.17, 0.09, 0.06), "light": Color(0.52, 0.32, 0.18), "f_dark": Color(0.25, 0.14, 0.08), "f_light": Color(0.62, 0.42, 0.24), "lamp": Color(1.0, 0.70, 0.36), "seep": 1.5, "moss": 0.0},
	"bough": {"dark": Color(0.36, 0.35, 0.38), "light": Color(0.68, 0.65, 0.61), "f_dark": Color(0.42, 0.39, 0.38), "f_light": Color(0.78, 0.73, 0.66), "lamp": Color(0.80, 0.86, 1.0), "seep": 0.0, "moss": 0.25},
	"crown": {"dark": Color(0.17, 0.15, 0.17), "light": Color(0.50, 0.46, 0.46), "f_dark": Color(0.24, 0.21, 0.21), "f_light": Color(0.58, 0.53, 0.50), "lamp": Color(1.0, 0.66, 0.44), "seep": 0.15, "moss": 0.0},
}

var rooms: Dictionary = {}           # id -> Room
var room_list: Array[Room] = []
var here := ""                       # the room she is in, or was last in
var saps: Array[Sap] = []
var foes: Dictionary = {}
var _halls: Array = []
var _packs: Array = []
var _says: Array = []
var _hushed := false
var _mats_made: Dictionary = {}
var _sky: MeshInstance3D
var _live := false                   # false while the place is being put back as she left it


# ====================================================================== materials

func bark(wing: String) -> ShaderMaterial:
	return _mat("bark_" + wing, func() -> ShaderMaterial:
		var w: Dictionary = WINGS[wing]
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/heartwood_bark.gdshader")
		m.set_shader_parameter("dark", w["dark"])
		m.set_shader_parameter("light_", w["light"])
		m.set_shader_parameter("seep_amount", w["seep"])
		m.set_shader_parameter("moss_amount", w["moss"])
		return m)


func rings(wing: String, heart: Vector2, width: float = 0.42) -> ShaderMaterial:
	var w: Dictionary = WINGS[wing]
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/heartwood_rings.gdshader")
	m.set_shader_parameter("dark", w["f_dark"])
	m.set_shader_parameter("light_", w["f_light"])
	m.set_shader_parameter("heart", heart)
	m.set_shader_parameter("ring_width", width)
	m.set_shader_parameter("moss_amount", float(w["moss"]) * 0.6)
	m.set_shader_parameter("wet", 0.6 if wing == "roots" else 0.0)
	return m


func _mat(id: String, make: Callable) -> ShaderMaterial:
	if not _mats_made.has(id):
		_mats_made[id] = make.call()
	return _mats_made[id]


## Wood for things that stand in the rooms, in the colour of the wing.
func wood(wing: String = "gallery") -> ShaderMaterial:
	return _mat("wood_" + wing, func() -> ShaderMaterial:
		var w: Dictionary = WINGS[wing]
		return Mats.toon((w["light"] as Color).lerp(w["dark"], 0.35), {"color2": (w["light"] as Color), "gradient": 0.6, "outline": 0.012, "grain": 0.24, "grain_scale": 5.5, "shade_soft": 0.12}))


## The same for the roots round a doorway and under a winding ramp: the camera can be squeezed in among those.
func mouth_wood(wing: String) -> ShaderMaterial:
	return _mat("mouth_" + wing, func() -> ShaderMaterial:
		return _no_near_line(wood(wing).duplicate()))


## Its outline is left out where the camera is right against it, or the inside of that would fill the screen.
static func _no_near_line(m: ShaderMaterial) -> ShaderMaterial:
	var ink: ShaderMaterial = (m.next_pass as ShaderMaterial).duplicate()
	ink.shader = load("res://shaders/outline_near.gdshader")
	m.next_pass = ink
	return m


func door_wood() -> ShaderMaterial:
	return _mat("door", func() -> ShaderMaterial: return Mats.toon(Color(0.40, 0.23, 0.13), {"color2": Color(0.56, 0.36, 0.20), "gradient": 1.0, "outline": 0.014, "grain": 0.5, "grain_scale": 4.0}))


func sign_wood() -> ShaderMaterial:
	return _mat("sign", func() -> ShaderMaterial: return Mats.toon(Color(0.72, 0.55, 0.34), {"outline": 0.012, "grain": 0.4, "grain_scale": 6.0, "emission": Color(0.10, 0.06, 0.02)}))


func paint(id: String, c: Color, opts: Dictionary = {}) -> ShaderMaterial:
	return _mat("p_" + id, func() -> ShaderMaterial: return Mats.toon(c, opts))


func glow_mat(id: String, c: Color, power: float = 1.6) -> ShaderMaterial:
	return _mat("g_" + id, func() -> ShaderMaterial: return Mats.toon(c, {"emission": Color(c.r * power, c.g * power, c.b * power), "outline": 0.0}))


# ====================================================================== declaring the plan

func _chamber(id: String, title: String, wing: String, c: Vector3, rx: float, rz: float, h: float, opts: Dictionary = {}) -> Room:
	var r := Room.new()
	r.id = id
	r.title = title
	r.wing = wing
	r.c = c
	r.rx = rx
	r.rz = rz
	r.h = h
	r.sd = float(opts.get("sd", room_list.size() * 1.37 + 0.4))
	r.tube = opts.get("tube", false)
	r.floored = opts.get("floored", true)
	r.low = float(opts.get("low", 0.3 if r.tube or not r.floored else 1.6))
	r.walled = opts.get("walled", true)
	r.hull = opts.get("hull", false)
	r.node = Node3D.new()
	r.node.name = "Room_" + id
	add_child(r.node)
	rooms[id] = r
	room_list.append(r)
	return r


func R(id: String) -> Room:
	return rooms[id]


## Builds what follows into a room, so that it is only drawn when she is near enough to see it.
func enter(id: String) -> Room:
	_root = R(id).node
	return R(id)


## A way between two rooms on one floor, running along an axis at coordinate g. kind: "hall" (4 m wide, one
## can walk it), "sap" (a channel under the wall, for nothing bigger than an egg) or "pipe" (a hollow twig).
func _way(a: String, side: String, b: String, g: float, kind: String = "hall", tall: float = -1.0) -> void:
	var w: float = {"hall": 2.0, "sap": 0.8, "pipe": 0.5}[kind]
	var h: float = {"hall": DOOR_H, "sap": 0.56, "pipe": 0.75}[kind] if tall < 0.0 else tall
	var other: String = {"n": "s", "s": "n", "e": "w", "w": "e"}[side]
	R(a).openings.append({"side": side, "g": g, "w": w, "h": h, "kind": kind})
	if b != "":
		R(b).openings.append({"side": other, "g": g, "w": w, "h": h, "kind": kind})
		join(a, b)
		_halls.append({"a": a, "b": b, "side": side, "g": g, "w": w, "h": h, "kind": kind})


func join(a: String, b: String) -> void:
	if not R(a).next.has(b):
		R(a).next.append(b)
		R(b).next.append(a)


static func rect_poly(x0: float, x1: float, z0: float, z1: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(minf(x0, x1), minf(z0, z1)), Vector2(maxf(x0, x1), minf(z0, z1)), Vector2(maxf(x0, x1), maxf(z0, z1)), Vector2(minf(x0, x1), maxf(z0, z1))])


static func disc_poly(c: Vector2, rad: float, n: int = 28) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in n:
		out.append(c + Vector2(cos(TAU * i / n), sin(TAU * i / n)) * rad)
	return out


## Cuts a channel (with a bed, DEPTH down) or, bed = false, a hole right through a room's floor.
func _cut(id: String, poly: PackedVector2Array, bed: bool = true) -> void:
	R(id).holes.append(poly)
	if bed:
		R(id).beds.append(poly)


# ====================================================================== growing it

func _grow() -> void:
	for r in room_list:
		_root = r.node
		if r.walled:
			_grow_wall(r)
		if r.floored:
			_grow_floor(r)
	for hl: Dictionary in _halls:
		_root = R(hl["a"]).node
		_grow_way(hl)
	for r in room_list:
		_find_near(r)
	_root = self


## Which rooms can be seen or soon reached from this one: two doorways away, no more.
func _find_near(r: Room) -> void:
	r.near = {r.id: true}
	for n1 in r.next:
		r.near[n1] = true
		for n2 in R(n1).next:
			r.near[n2] = true


func _grow_wall(r: Room) -> void:
	var cols: Array = []           # [angle, height the opening reaches here (0 = plain wall), nearness of an opening, inside]
	var n: int = clampi(int((r.rx + r.rz) * PI / 0.75), 44, 110)
	for i in n:
		var a: float = TAU * i / n
		var e: Vector2 = r.edge(a)
		var free := true
		for o: Dictionary in r.openings:
			if _faces(r, o, e) and absf(_along(o, e) - float(o["g"])) < float(o["w"]) + 0.12:
				free = false
		if free:
			cols.append([a, 0.0, false])
	for o: Dictionary in r.openings:
		for k in 11:
			var u: float = -1.0 + 0.2 * k
			var a: float = fposmod(r.angle_at(o["side"], float(o["g"]) + u * float(o["w"])), TAU)
			cols.append([a, float(o["h"]) * pow(maxf(0.0, 1.0 - pow(absf(u), 4.0)), 0.5), k < 10])
	cols.sort_custom(func(p: Array, q: Array) -> bool: return p[0] < q[0])
	var low := 7
	var top := 1 if r.tube else 7
	var hw: float = r.h if r.tube else r.h * 0.60
	var m: int = cols.size()
	var rows: int = low + top
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	var rng := FastNoiseLite.new()
	rng.seed = int(r.sd * 100.0)
	rng.frequency = 0.35
	# a room with no floor stands on the wall of the one below: its bark goes straight on from there, and a hand's
	# breadth down behind it - or the sky shows all round the seam
	var under := 0.0
	if not r.floored:
		for q in room_list:
			if q.tube and absf(q.c.y + q.h - r.c.y) < 0.1 and Vector2(q.c.x - r.c.x, q.c.z - r.c.z).length() < 0.1:
				under = q.h
	var run := 0.0
	var prev: Vector2 = r.edge(cols[0][0])
	for i in m + 1:
		var col: Array = cols[i % m]
		var a: float = col[0]
		var e: Vector2 = r.edge(a)
		run += e.distance_to(prev)
		prev = e
		var inward := (Vector2(r.c.x, r.c.z) - e).normalized()
		var calm := 1.0          # no roots across a doorway
		for o: Dictionary in r.openings:
			if _faces(r, o, e):
				calm = minf(calm, clampf((absf(_along(o, e) - float(o["g"])) - float(o["w"])) / 1.4, 0.0, 1.0))
		var ridge: float = pow(absf(sin(a * (r.rx + r.rz) * 0.42 + r.sd)), 5.0)
		for j in rows + 1:
			var y: float
			var f := 1.0
			if j <= low:
				y = lerpf(float(col[1]), hw, float(j) / low)
				if not r.tube:
					f = 1.0 + 0.03 * sin(PI * y / hw)
			elif r.tube:
				y = hw
			else:
				var phi: float = PI * 0.5 * (j - low) / top
				f = maxf(cos(phi), 0.015)
				y = hw + (r.h - hw) * sin(phi)
			var up: float = y + under
			if under > 0.0 and j == 0 and float(col[1]) == 0.0:
				y = -0.3
			var d: float = 0.06 + calm * (0.75 * ridge * exp(-up * 0.75) + 0.22 * ridge + 0.16 * (rng.get_noise_3d(e.x, up * 0.6, e.y) + 0.4))
			if y < 0.0:
				d = maxf(0.0, d - 0.12)
			var q: Vector2 = Vector2(r.c.x, r.c.z) + (e - Vector2(r.c.x, r.c.z)) * f + inward * d * f
			verts.append(Vector3(q.x, r.c.y + y, q.y))
			uvs.append(Vector2(run, y if j <= low else hw + (1.0 - f) * minf(r.rx, r.rz)))
	for i in m:
		for j in rows:
			var p0: int = i * (rows + 1) + j
			var p1: int = p0 + rows + 1
			idx.append_array(PackedInt32Array([p0, p1, p0 + 1, p1, p1 + 1, p0 + 1]))
	_face(verts, idx, Vector3(r.c.x, r.c.y + 1.0, r.c.z), true)
	var mi := MeshInstance3D.new()
	mi.mesh = MeshKit.build(verts, uvs, idx)
	mi.material_override = bark(r.wing)
	r.node.add_child(mi)
	if r.hull:
		var coat := MeshInstance3D.new()
		coat.mesh = mi.mesh
		coat.material_override = _mat("hull_" + r.wing, func() -> ShaderMaterial:
			var m2: ShaderMaterial = bark(r.wing).duplicate()
			var sh2 := Shader.new()
			sh2.code = (m2.shader as Shader).code.replace("shader_type spatial;", "shader_type spatial;\nrender_mode cull_front;").replace("vec3 b = bark(uvm);", "NORMAL = -NORMAL;\n\tvec3 b = bark(uvm);")
			var m3 := ShaderMaterial.new()
			m3.shader = sh2
			for k: String in ["dark", "light_", "seep_amount", "moss_amount"]:
				m3.set_shader_parameter(k, m2.get_shader_parameter(k))
			return m3)
		r.node.add_child(coat)
	# the wall she can feel: a slab behind each stretch of bark
	var body := StaticBody3D.new()
	r.node.add_child(body)
	var i0 := 0
	while i0 < m:
		var ca: Array = cols[i0]
		var cb: Array = cols[(i0 + 1) % m]
		var pa: Vector2 = r.edge(ca[0])
		var pb: Vector2 = r.edge(cb[0])
		var y0 := 0.0
		if ca[2]:
			for o: Dictionary in r.openings:
				if _faces(r, o, pa) and absf(_along(o, pa) - float(o["g"])) <= float(o["w"]) + 0.02:
					y0 = o["h"]
		var along: Vector2 = pb - pa
		if along.length() > 0.01:
			var out: Vector2 = ((pa + pb) * 0.5 - Vector2(r.c.x, r.c.z)).normalized()
			var nrm := Vector2(along.y, -along.x).normalized()
			if nrm.dot(out) < 0.0:
				nrm = -nrm
			var mid: Vector2 = (pa + pb) * 0.5 + nrm * 0.38
			var cs := CollisionShape3D.new()
			var sh := BoxShape3D.new()
			var tall: float = (r.h if r.tube else hw + 1.6) - y0
			sh.size = Vector3(along.length() + 0.25 * (0.0 if ca[2] else 1.0), tall, 1.0)
			cs.shape = sh
			cs.position = Vector3(mid.x, r.c.y + y0 + tall * 0.5, mid.y)
			cs.rotation.y = -along.angle()
			body.add_child(cs)
		i0 += 1
	if not r.tube:
		var lid := CollisionShape3D.new()
		var ls := BoxShape3D.new()
		ls.size = Vector3(r.rx * 2.2, 0.4, r.rz * 2.2)
		lid.shape = ls
		lid.position = Vector3(r.c.x, r.c.y + r.h + 0.1, r.c.z)
		body.add_child(lid)
		# the dome itself, for the camera alone: without it the eye can slip out through the bark overhead
		var dome := PackedVector3Array()
		for i in m:
			for j in range(low, rows):
				var p0: int = i * (rows + 1) + j
				var p1: int = p0 + rows + 1
				dome.append_array(PackedVector3Array([verts[p0], verts[p1], verts[p0 + 1], verts[p1], verts[p1 + 1], verts[p0 + 1]]))
		var ds := ConcavePolygonShape3D.new()
		ds.backface_collision = true
		ds.set_faces(dome)
		var dcs := CollisionShape3D.new()
		dcs.shape = ds
		var eye := StaticBody3D.new()
		eye.collision_layer = FollowCamera.ONLY_CAMERA
		eye.collision_mask = 0
		eye.add_child(dcs)
		r.node.add_child(eye)


func _faces(r: Room, o: Dictionary, e: Vector2) -> bool:
	match str(o["side"]):
		"n":
			return e.y < r.c.z
		"s":
			return e.y > r.c.z
		"e":
			return e.x > r.c.x
	return e.x < r.c.x


func _along(o: Dictionary, e: Vector2) -> float:
	return e.x if str(o["side"]) in ["n", "s"] else e.y


## Winds a mesh so that it is seen from (inward) or from away from (not inward) the point `eye`.
func _face(verts: PackedVector3Array, idx: PackedInt32Array, eye: Vector3, inward: bool) -> void:
	for i in range(0, idx.size(), 3):
		var a: Vector3 = verts[idx[i]]
		var b: Vector3 = verts[idx[i + 1]]
		var c: Vector3 = verts[idx[i + 2]]
		var fn: Vector3 = (c - a).cross(b - a)
		var to: Vector3 = eye - (a + b + c) / 3.0
		if (fn.dot(to) > 0.0) != inward:
			var t: int = idx[i + 1]
			idx[i + 1] = idx[i + 2]
			idx[i + 2] = t


func _grow_floor(r: Room) -> void:
	var outline := PackedVector2Array()
	for i in 72:
		outline.append(r.edge(TAU * i / 72.0, 0.55))
	slab(_pieces(outline, r.holes), r.c.y, 1.0, rings(r.wing, Vector2(r.c.x, r.c.z) + Vector2(sin(r.sd * 3.0), cos(r.sd * 5.0)) * 1.3, 0.34 + 0.10 * absf(sin(r.sd))))
	for bed in r.beds:
		var grown: Array[PackedVector2Array] = Geometry2D.offset_polygon(bed, 0.12)
		if not grown.is_empty():
			slab([grown[0]], r.c.y - DEPTH, 0.5, rings("sap" if r.wing != "roots" else "roots", Vector2(r.c.x, r.c.z), 0.8))


## A floor polygon less its holes, in pieces that have no hole left inside them.
func _pieces(outline: PackedVector2Array, holes: Array[PackedVector2Array]) -> Array:
	var out: Array = [outline]
	for hole in holes:
		var mid := Vector2.ZERO
		for p in hole:
			mid += p / hole.size()
		var next: Array = []
		for piece: PackedVector2Array in out:
			for half: PackedVector2Array in [rect_poly(-400, mid.x, -400, 400), rect_poly(mid.x, 400, -400, 400)]:
				for q in Geometry2D.intersect_polygons(piece, half):
					for z in Geometry2D.clip_polygons(q, hole):
						if absf(_area(z)) > 0.02:
							next.append(z)
		out = next
	return out


static func _area(p: PackedVector2Array) -> float:
	var s := 0.0
	for i in p.size():
		s += p[i].cross(p[(i + 1) % p.size()])
	return s * 0.5


## What a floor laid in `mat` shows to whoever stands under it (null: the same as on top).
func underside(mat: Material) -> Material:
	var m := mat as ShaderMaterial
	if m == null or m.get_shader_parameter("light_") == null:
		return null
	var laid: Variant = m.get_shader_parameter("laid")
	var how := 2                                          # (in the Heartwood the floors are the tree)
	if laid != null:
		how = _underneath(int(laid))
	var low: Color = m.get_shader_parameter("dark")
	var high: Color = m.get_shader_parameter("light_")
	return _mat("under_%s_%s_%d" % [low.to_html(false), high.to_html(false), how], func() -> ShaderMaterial:
		var u := ShaderMaterial.new()
		u.shader = load("res://shaders/underside.gdshader")
		u.set_shader_parameter("col_lo", low)
		u.set_shader_parameter("col_hi", high)
		u.set_shader_parameter("how", how)
		return u)


## 0 slabs on ribs of stone, 1 boards over joists, 2 grown wood, 3 rock: by the number of the floor's own pattern.
func _underneath(laid: int) -> int:
	return 1 if laid == 2 else 0


## Flat pieces of wood with their tops at height y: seen, and solid. Returns the body.
func slab(pieces: Array, y: float, thick: float, mat: Material, layer: int = 1) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = layer
	_root.add_child(body)
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var idx := PackedInt32Array()
	var below: Material = underside(mat)
	var under := PackedInt32Array()
	for piece: PackedVector2Array in pieces:
		for cv: PackedVector2Array in Geometry2D.decompose_polygon_in_convex(piece):
			var pts := PackedVector3Array()
			for p in cv:
				pts.append(Vector3(p.x, y, p.y))
				pts.append(Vector3(p.x, y - thick, p.y))
			var cs := CollisionShape3D.new()
			var sh := ConvexPolygonShape3D.new()
			sh.points = pts
			cs.shape = sh
			body.add_child(cs)
			var ccw: bool = _area(cv) > 0.0
			for up: bool in [true, false]:
				var base: int = verts.size()
				for p in cv:
					verts.append(Vector3(p.x, y if up else y - thick, p.y))
					norms.append(Vector3.UP if up else Vector3.DOWN)
				for i in range(1, cv.size() - 1):
					var tri := PackedInt32Array([base, base + i, base + i + 1] if ccw == up else [base, base + i + 1, base + i])
					if up or below == null:
						idx.append_array(tri)
					else:
						under.append_array(tri)
		var cw: bool = _area(piece) < 0.0
		for i in piece.size():
			var a: Vector2 = piece[i]
			var b: Vector2 = piece[(i + 1) % piece.size()]
			var d: Vector2 = b - a
			var nr := Vector2(d.y, -d.x).normalized() * (-1.0 if cw else 1.0)
			var base: int = verts.size()
			for v: Vector3 in [Vector3(a.x, y, a.y), Vector3(b.x, y, b.y), Vector3(b.x, y - thick, b.y), Vector3(a.x, y - thick, a.y)]:
				verts.append(v)
				norms.append(Vector3(nr.x, 0, nr.y))
			if cw:
				idx.append_array(PackedInt32Array([base, base + 1, base + 2, base, base + 2, base + 3]))
			else:
				idx.append_array(PackedInt32Array([base, base + 2, base + 1, base, base + 3, base + 2]))
	if verts.is_empty():
		return body
	if not under.is_empty():
		body.add_child(_flat_mesh(verts, norms, under, below))
	body.add_child(_flat_mesh(verts, norms, idx, mat))
	return body


static func _flat_mesh(verts: PackedVector3Array, norms: PackedVector3Array, idx: PackedInt32Array, mat: Material) -> MeshInstance3D:
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	return mi


## Where a way starts and ends, along its own axis.
func way_span(hl: Dictionary) -> Vector2:
	var other: String = {"n": "s", "s": "n", "e": "w", "w": "e"}[hl["side"]]
	return Vector2(R(hl["a"]).wall_at(hl["side"], hl["g"]), R(hl["b"]).wall_at(other, hl["g"]))


func _grow_way(hl: Dictionary) -> void:
	var ra: Room = R(hl["a"])
	var side: String = hl["side"]
	var along_z: bool = side == "n" or side == "s"
	var g: float = hl["g"]
	var w: float = hl["w"]
	var h: float = hl["h"]
	var kind: String = hl["kind"]
	var span: Vector2 = way_span(hl)
	# (an oval wall leaves the axis at an angle: start far enough in to close the corners)
	var s0: float = minf(span.x, span.y) - 0.35
	var s1: float = maxf(span.x, span.y) + 0.35
	var y: float = ra.c.y
	var at := func(across: float, up: float, s: float) -> Vector3: return Vector3(g + across, y + up, s) if along_z else Vector3(s, y + up, g + across)
	var foot: float = -DEPTH if kind == "sap" else 0.0
	var body := StaticBody3D.new()
	_root.add_child(body)
	var add := func(size: Vector3, pos: Vector3) -> void:
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = size if along_z else Vector3(size.z, size.y, size.x)
		cs.shape = sh
		cs.position = pos
		body.add_child(cs)
	var mid: float = (s0 + s1) * 0.5
	var ln: float = s1 - s0
	# its floor: where the oval wall slants away from a doorway the floor has to run on until it meets the room's
	var f0: float = s0
	var f1: float = s1
	if kind == "hall":
		var far_side: String = {"n": "s", "s": "n", "e": "w", "w": "e"}[side]
		for v: float in [g - w - 0.3, g, g + w + 0.3]:
			for e: float in [ra.wall_at(side, v), R(hl["b"]).wall_at(far_side, v)]:
				f0 = minf(f0, e - 0.3)
				f1 = maxf(f1, e + 0.3)
	var f_mid: float = (f0 + f1) * 0.5
	var f_ln: float = f1 - f0
	add.call(Vector3(w * 2.0 + 1.0, 0.8, f_ln), at.call(0.0, foot - 0.402, f_mid))
	for sx: float in [-1.0, 1.0]:
		add.call(Vector3(1.0, h - foot + 0.6, ln), at.call(sx * (w + 0.46), (h + foot) * 0.5, mid))
	add.call(Vector3(w * 2.0 + 1.0, 0.6, ln), at.call(0.0, h + 0.36, mid))
	# the tunnel itself: a skin of bark, arched like the doorways
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	var steps: int = maxi(2, int(ln / 0.7))
	var segs := 14
	var noise := FastNoiseLite.new()
	noise.seed = int(g * 13.0 + s0 * 7.0)
	noise.frequency = 0.5
	var other: String = {"n": "s", "s": "n", "e": "w", "w": "e"}[side]
	var ends: Array[Vector2] = []
	for j in segs + 1:
		var v: float = g + (-1.0 + 2.0 * j / segs) * w
		var e0: float = ra.wall_at(side, v)
		var e1: float = R(hl["b"]).wall_at(other, v)
		ends.append(Vector2(minf(e0, e1) - 0.02, maxf(e0, e1) + 0.02))
	for i in steps + 1:
		for j in segs + 1:
			var u: float = -1.0 + 2.0 * j / segs
			var s: float = lerpf(ends[j].x, ends[j].y, float(i) / steps)
			var yy: float = foot + (h - foot + 0.06) * pow(maxf(0.0, 1.0 - pow(absf(u), 4.0)), 0.5)
			var give: float = 0.10 * noise.get_noise_2d(s * 2.0, u * 3.0) if kind == "hall" else 0.0
			verts.append(at.call(u * (w + 0.02) * (1.0 + give), yy + give * (1.0 if yy > foot + 0.5 else 0.0), s))
			uvs.append(Vector2(s, u * (w + h)))
	for i in steps:
		for j in segs:
			var p0: int = i * (segs + 1) + j
			var p1: int = p0 + segs + 1
			idx.append_array(PackedInt32Array([p0, p1, p0 + 1, p1, p1 + 1, p0 + 1]))
	for i in range(0, idx.size(), 3):
		var c: Vector3 = (verts[idx[i]] + verts[idx[i + 1]] + verts[idx[i + 2]]) / 3.0
		var eye: Vector3 = at.call(0.0, (h + foot) * 0.4, c.z if along_z else c.x)
		var fn: Vector3 = (verts[idx[i + 2]] - verts[idx[i]]).cross(verts[idx[i + 1]] - verts[idx[i]])
		if fn.dot(eye - c) < 0.0:
			var t: int = idx[i + 1]
			idx[i + 1] = idx[i + 2]
			idx[i + 2] = t
	var mi := MeshInstance3D.new()
	mi.mesh = MeshKit.build(verts, uvs, idx)
	mi.material_override = bark(ra.wing)
	_root.add_child(mi)
	var fl := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(w * 2.0 + 0.9, 0.1, f_ln) if along_z else Vector3(f_ln, 0.1, w * 2.0 + 0.9)
	fl.mesh = bm
	fl.material_override = rings(ra.wing if kind != "sap" else "sap", Vector2(g + 9.0, mid) if along_z else Vector2(mid, g + 9.0), 0.5)
	fl.position = at.call(0.0, foot - 0.052, f_mid)
	_root.add_child(fl)
	# a root grown round each mouth
	for e: Array in [[span.x, ra, 1.0], [span.y, R(hl["b"]), -1.0]]:
		var rr: Room = e[1]
		var into: float = -signf(span.y - span.x) * float(e[2])
		var keep: Node3D = _root
		_root = rr.node
		_mouth(at, float(e[0]) + into * (0.12 if kind == "hall" else 0.06), into, w, h, foot, rr.wing, kind == "hall")
		_root = keep


func _mouth(at: Callable, s: float, into: float, w: float, h: float, foot: float, wing: String, big: bool) -> void:
	var fat: float = 0.30 if big else 0.10
	if big:
		for side: float in [-1.0, 1.0]:
			eye_box(Vector3(1.0, h + 0.5, 1.0), at.call(side * (w + 0.46), foot + (h + 0.5) * 0.5, s + into * 0.2))
			# (over her head the two sides lean in towards each other)
			eye_box(Vector3(1.0, h - foot - 1.3, 1.0), at.call(side * (w * 0.74 + 0.5), foot + 1.8 + (h - foot - 1.3) * 0.5, s + into * 0.2))
	for k in (3 if big else 1):
		var pts := PackedVector3Array()
		var rad: Array = []
		var n := 20
		for i in n + 1:
			var u: float = -1.0 + 2.0 * i / n
			var yy: float = (h - foot) * pow(maxf(0.0, 1.0 - pow(absf(u), 4.0)), 0.5)
			var wave: float = sin(u * (5.0 + k * 2.0) + k * 2.1 + w) * 0.12 * (1.0 if big else 0.2)
			pts.append(at.call(u * (w + 0.12 + 0.18 * k * (1.0 if big else 0.0)) , foot + yy + 0.10 + 0.16 * k + wave * (1.0 - absf(u)), s + into * (0.05 + 0.10 * k) + wave * 0.5 * into))
			rad.append(fat * (1.0 - 0.22 * k) * (1.0 + 0.35 * pow(absf(u), 6.0)))
		if big:           # the feet of the root run on into the room
			pts.insert(0, at.call(-w - 0.7 - 0.35 * k, foot - 0.05, s + into * (0.7 + 0.35 * k)))
			pts.append(at.call(w + 0.6 + 0.4 * k, foot - 0.05, s + into * (0.8 + 0.25 * k)))
			rad.insert(0, 0.08)
			rad.append(0.08)
		_part(_root, MeshKit.tube(pts, rad, 8, Vector3.UP), mouth_wood(wing), Vector3.ZERO)


# ====================================================================== sap

func sap(id: String, room: String, poly: PackedVector2Array, flow: Vector3 = Vector3.ZERO, lit: bool = true) -> Sap:
	var s := Sap.new()
	var r: Room = R(room)
	s.id = id
	s.poly = poly
	s.box = Rect2(poly[0], Vector2.ZERO)
	for p in poly:
		s.box = s.box.expand(p)
	s.mid = s.box.get_center()
	s.on_y = r.c.y + SAP
	s.off_y = r.c.y - DEPTH - 0.06
	s.y = s.off_y
	s.flow = flow
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/heartwood_sap.gdshader")
	mat.set_shader_parameter("flow", Vector2(flow.x, flow.z))
	s.mesh = MeshInstance3D.new()
	var verts := PackedVector3Array()
	var idx := PackedInt32Array()
	var norms := PackedVector3Array()
	for tri in Geometry2D.triangulate_polygon(poly):
		var p: Vector2 = poly[tri]
		idx.append(verts.size())
		verts.append(Vector3(p.x, 0, p.y))
		norms.append(Vector3.UP)
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	s.mesh.mesh = mesh
	s.mesh.material_override = mat
	s.mesh.position.y = s.y
	s.mesh.visible = false
	r.node.add_child(s.mesh)
	if lit:
		s.lamp = _light(Vector3(s.mid.x, s.on_y + 0.9, s.mid.y), Color(1.0, 0.66, 0.30), 0.0, clampf(maxf(s.box.size.x, s.box.size.y) * 0.9, 5.0, 9.0), r.node)
	saps.append(s)
	return s


func pool(id: String) -> Sap:
	for s in saps:
		if s.id == id:
			return s
	return null


## Lets sap into a pool, or lets it drain. at once = without watching it rise.
func set_sap(id: String, on: bool, at_once: bool = false) -> void:
	var s: Sap = pool(id)
	s.wet = on
	if at_once:
		s.y = s.on_y if on else s.off_y
		_show_sap(s)


func _show_sap(s: Sap) -> void:
	s.mesh.position.y = s.y
	s.mesh.visible = s.y > s.off_y + 0.05
	if s.lamp:
		s.lamp.light_energy = 1.7 * inverse_lerp(s.off_y, s.on_y, s.y)


## The level of the sap at a point (Ember and the egg both ask), or -INF where there is none.
func water_level(p: Vector3) -> float:
	var s: Sap = sap_at(p)
	return s.y if s != null else -INF


func current_at(p: Vector3) -> Vector3:
	var s: Sap = sap_at(p)
	if s == null or s.y < s.on_y - 0.15:
		return Vector3.ZERO
	var f: Vector3 = s.flow
	# the middle of a channel runs fastest, and what drifts out of it is drawn back in
	if absf(f.x) > 0.01 and absf(f.z) < 0.01:
		f.z = clampf((s.mid.y - p.z) * 1.2, -0.5, 0.5)
	elif absf(f.z) > 0.01 and absf(f.x) < 0.01:
		f.x = clampf((s.mid.x - p.x) * 1.2, -0.5, 0.5)
	return f


func sap_at(p: Vector3) -> Sap:
	for s in saps:
		if s.y > s.off_y + 0.05 and p.y < s.on_y + 1.0 and p.y > s.off_y - 0.6 and s.holds(Vector2(p.x, p.z)):
			return s
	return null


# ====================================================================== doors

## A door of split logs bound with root, in place of the forge-iron slab of the shared kit.
func door_at(pos: Vector3, along_x: bool, closed: bool) -> StaticBody3D:
	var d := StaticBody3D.new()
	d.position = pos + Vector3(0, 1.8 if closed else -2.2, 0)
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(4.0, 3.6, 0.6)
	cs.shape = sh
	d.add_child(cs)
	d.rotation.y = 0.0 if along_x else PI * 0.5
	var log_ := door_wood()
	var bind := _mat("bind", func() -> ShaderMaterial: return Mats.toon(Color(0.22, 0.14, 0.09), {"outline": 0.012, "grain": 0.4, "grain_scale": 6.0}))
	for k in 7:
		var x: float = (k - 3) * 0.56
		var tall: float = 1.78 - 0.10 * absf(sin(k * 2.3))
		_part(d, MeshKit.column([[-1.8, 0.27, 0.22], [-0.6, 0.30, 0.25], [0.7, 0.28, 0.23], [tall, 0.26, 0.21]], 9), log_, Vector3(x, 0, 0)).rotation.y = k * 0.7
	for sz: float in [-1.0, 1.0]:
		for y: float in [-1.0, 0.95]:
			var pts := PackedVector3Array()
			for i in 13:
				var x: float = -2.0 + 4.0 * i / 12.0
				pts.append(Vector3(x, y + sin(i * 1.3 + y) * 0.07, sz * (0.27 + 0.05 * absf(cos(x * 5.6)))))
			_part(d, MeshKit.tube(pts, _same(0.085, 13), 7, Vector3.UP), bind, Vector3.ZERO)
		_part(d, MeshKit.ring(0.40, 0.40, Vector2(0.07, 0.07), 20), _gold, Vector3(0, 0, sz * 0.34)).rotation.x = PI * 0.5
	d.set_meta("base_y", pos.y)
	_root.add_child(d)
	return d


## A door in the way between two rooms, `t` of the way along it.
func way_door(a: String, b: String, closed: bool, t: float = 0.5) -> StaticBody3D:
	return door_at(way_point(a, b, t), way_ns(a, b), closed)


func way_lock(a: String, b: String, id: String, t: float = 0.5) -> StaticBody3D:
	return locked_door(way_point(a, b, t), way_ns(a, b), false, id)


func _way_of(a: String, b: String) -> Dictionary:
	for hl: Dictionary in _halls:
		if hl["kind"] == "hall" and ((hl["a"] == a and hl["b"] == b) or (hl["a"] == b and hl["b"] == a)):
			return hl
	push_error("no way between %s and %s" % [a, b])
	return {}


func way_ns(a: String, b: String) -> bool:
	return str(_way_of(a, b)["side"]) in ["n", "s"]


## A spot in the way between two rooms, counted from room a (0) to room b (1).
func way_point(a: String, b: String, t: float) -> Vector3:
	var hl: Dictionary = _way_of(a, b)
	var span: Vector2 = way_span(hl)
	var s: float = lerpf(span.x, span.y, t if hl["a"] == a else 1.0 - t)
	return Vector3(hl["g"], R(a).c.y, s) if way_ns(a, b) else Vector3(s, R(a).c.y, hl["g"])


func bars(pos: Vector3, size: Vector3) -> Node3D:
	_grate(pos, size)
	return _root.get_child(_root.get_child_count() - 1) as Node3D


func is_open(d: StaticBody3D) -> bool:
	return d.position.y < float(d.get_meta("base_y", 0.0)) - 1.6


# ====================================================================== furniture

func _same(v: float, n: int) -> Array:
	var out: Array = []
	out.resize(n)
	out.fill(v)
	return out


func _light(pos: Vector3, c: Color, energy: float, reach: float, parent: Node3D = null) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = c
	l.light_energy = energy
	l.omni_range = reach
	l.omni_attenuation = 1.2
	l.position = pos
	l.distance_fade_enabled = true
	l.distance_fade_begin = 38.0
	l.distance_fade_length = 10.0
	(parent if parent else _root).add_child(l)
	return l


## The direction into the room from the wall at angle a, and the point of the wall there.
func wall_spot(r: Room, a: float, off: float, y: float) -> Transform3D:
	var e: Vector2 = r.edge(a, -off)
	var inn: Vector2 = (Vector2(r.c.x, r.c.z) - e).normalized()
	return Transform3D(Basis(Vector3.UP, atan2(inn.x, inn.y)), Vector3(e.x, r.c.y + y, e.y))


## Shelf fungus growing out of a wall in a rising bunch; some of it shines.
func shelves(r: Room, a: float, y: float, n: int, size: float, c: Color, shine: float = 0.0) -> void:
	var hold := Node3D.new()
	hold.transform = wall_spot(r, a, 0.12, y)
	_root.add_child(hold)
	var m := _mat("fung_%s_%d" % [c.to_html(), int(shine * 10.0)], func() -> ShaderMaterial: return _no_near_line(Mats.toon(c, {"color2": c.lightened(0.5), "gradient": 1.0, "emission": Color(c.r, c.g, c.b) * shine, "outline": 0.01, "grain": 0.3, "grain_scale": 7.0})))
	for i in n:
		var s: float = size * (1.0 - 0.13 * i) * (0.85 + 0.3 * absf(sin(i * 2.7 + a)))
		var mi := _part(hold, _fungus_mesh(), m, Vector3(sin(i * 2.1 + a) * size * 0.75, i * size * 0.52, 0.0), Vector3(s, s, s))
		mi.rotation = Vector3(0.10 * sin(i + a), 0.3 * sin(i * 1.7), 0.12 * cos(i * 2.2))
	if shine > 0.0:
		_light(hold.transform * Vector3(0, size * 0.6, size * 1.3), c.lightened(0.2), 1.1 + shine, 7.5)


static var _fung: ArrayMesh


static func _fungus_mesh() -> ArrayMesh:
	if _fung == null:
		var verts := PackedVector3Array()
		var uvs := PackedVector2Array()
		var idx := PackedInt32Array()
		var prof: Array = [[0.0, 0.10], [0.45, 0.13], [0.80, 0.07], [1.0, 0.0], [0.86, -0.07], [0.45, -0.14], [0.0, -0.26]]
		for i in 13:
			var a: float = PI * i / 12.0
			var wob: float = 1.0 + 0.07 * sin(a * 5.0)
			for p: Array in prof:
				verts.append(Vector3(cos(a) * float(p[0]) * wob, float(p[1]) + 0.02 * sin(a * 7.0) * float(p[0]), sin(a) * float(p[0]) * 0.85 * wob))
				uvs.append(Vector2(float(i) / 12.0, float(p[0])))
		for i in 12:
			for j in prof.size() - 1:
				var p0: int = i * prof.size() + j
				var p1: int = p0 + prof.size()
				idx.append_array(PackedInt32Array([p0, p1, p0 + 1, p1, p1 + 1, p0 + 1]))
		for i in range(0, idx.size(), 3):
			var c: Vector3 = (verts[idx[i]] + verts[idx[i + 1]] + verts[idx[i + 2]]) / 3.0
			var fn: Vector3 = (verts[idx[i + 2]] - verts[idx[i]]).cross(verts[idx[i + 1]] - verts[idx[i]])
			if fn.dot(c - Vector3(0, -0.04, 0.2)) < 0.0:
				var t: int = idx[i + 1]
				idx[i + 1] = idx[i + 2]
				idx[i + 2] = t
		_fung = MeshKit.build(verts, uvs, idx)
	return _fung


## A root (or a branch) through the given points. solid = she can bump into it, or walk on it.
func root(pts: PackedVector3Array, r0: float, r1: float, wing: String, solid: bool = false) -> MeshInstance3D:
	var rad: Array = []
	for i in pts.size():
		rad.append(lerpf(r0, r1, float(i) / (pts.size() - 1)) * (1.0 + 0.12 * sin(i * 2.4)))
	var mi := _part(_root, MeshKit.tube(pts, rad, 9), wood(wing), Vector3.ZERO)
	if solid:
		var body := StaticBody3D.new()
		_root.add_child(body)
		for i in pts.size() - 1:
			var cs := CollisionShape3D.new()
			var cap := CapsuleShape3D.new()
			var d: Vector3 = pts[i + 1] - pts[i]
			cap.radius = (float(rad[i]) + float(rad[i + 1])) * 0.48
			cap.height = d.length() + cap.radius * 1.6
			cs.shape = cap
			cs.position = (pts[i] + pts[i + 1]) * 0.5
			var up: Vector3 = d.normalized()
			var side: Vector3 = up.cross(Vector3.FORWARD if absf(up.z) < 0.9 else Vector3.RIGHT).normalized()
			cs.basis = Basis(side, up, side.cross(up))
			body.add_child(cs)
	return mi


## Roots hanging out of the roof.
func hanging(r: Room, n: int, long: float, seed_: int) -> void:
	var g := RandomNumberGenerator.new()
	g.seed = seed_
	for i in n:
		var a: float = g.randf() * TAU
		var f: float = g.randf_range(0.35, 0.86)
		var p := Vector2(r.c.x + cos(a) * r.rx * f, r.c.z + sin(a) * r.rz * f)
		var hw: float = r.h * 0.6
		var top: float = r.c.y + hw + (r.h - hw) * sqrt(maxf(0.0, 1.0 - f * f)) + 0.2
		var ln: float = minf(long * g.randf_range(0.5, 1.2), top - r.c.y - 2.6)
		var sway := Vector3(g.randf_range(-0.5, 0.5), 0, g.randf_range(-0.5, 0.5))
		root(MeshKit.bezier(Vector3(p.x, top, p.y), Vector3(p.x, top - ln * 0.3, p.y) + sway, Vector3(p.x, top - ln * 0.7, p.y) - sway, Vector3(p.x, top - ln, p.y) + sway * 0.6, 7), g.randf_range(0.07, 0.17), 0.015, r.wing)


func nest_straw() -> ShaderMaterial:
	return _mat("straw", func() -> ShaderMaterial: return Mats.toon(Color(0.60, 0.43, 0.23), {"color2": Color(0.40, 0.27, 0.15), "gradient": 1.0, "outline": 0.012, "grain": 0.5, "grain_scale": 8.0, "kind": "straw"}))


## A nest of real sticks. `eggs` colours lie in it.
func nest(pos: Vector3, rad: float, eggs: Array = [], parent: Node3D = null) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	(parent if parent else _root).add_child(n)
	_part(n, _nest_mesh(), nest_straw(), Vector3.ZERO, Vector3.ONE * rad)
	for i in eggs.size():
		var a: float = TAU * i / maxf(eggs.size(), 1.0) + 0.6
		var off: float = 0.0 if eggs.size() == 1 else rad * 0.34
		egg_shape(n, Vector3(cos(a) * off, rad * 0.12, sin(a) * off), rad * 0.34, eggs[i])
	return n


static var _nest_m: ArrayMesh


static func _nest_mesh() -> ArrayMesh:
	if _nest_m == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var g := RandomNumberGenerator.new()
		g.seed = 41
		MeshKit.add(st, MeshKit.column([[0.0, 0.55, 0.55], [0.10, 0.80, 0.80], [0.16, 0.72, 0.72], [0.10, 0.4, 0.4]], 18))
		for i in 46:
			var a: float = i * 2.399
			var y: float = 0.06 + 0.34 * fposmod(i * 0.37, 1.0)
			var rr: float = 0.78 + 0.22 * (y / 0.4) + g.randf_range(-0.05, 0.05)
			var pts := PackedVector3Array()
			var ln: float = g.randf_range(0.5, 0.95)
			var tilt: float = g.randf_range(-0.14, 0.14)
			for k in 5:
				var u: float = (k / 4.0 - 0.5) * ln
				pts.append(Vector3(cos(a + u) * rr * (1.0 + absf(u) * 0.16), y + tilt * u * 2.0, sin(a + u) * rr * (1.0 + absf(u) * 0.16)))
			MeshKit.add(st, MeshKit.tube(pts, [0.014, 0.034, 0.036, 0.030, 0.010], 5, Vector3.UP))
		_nest_m = st.commit()
	return _nest_m


static var _egg_m: ArrayMesh


## The plain shape of an egg, `size` tall, standing on `pos`.
func egg_shape(parent: Node3D, pos: Vector3, size: float, mat_: Variant) -> MeshInstance3D:
	if _egg_m == null:
		_egg_m = MeshKit.column([[0.0, 0.06, 0.06], [0.05, 0.22, 0.22], [0.2, 0.355, 0.355], [0.4, 0.40, 0.40], [0.62, 0.35, 0.35], [0.83, 0.22, 0.22], [0.96, 0.08, 0.08], [1.0, 0.01, 0.01]], 16)
	var m: Material = mat_ if mat_ is Material else paint("egg" + (mat_ as Color).to_html(), mat_, {"outline": 0.01, "grain": 0.35, "grain_scale": 14.0, "spec": 0.3})
	return _part(parent, _egg_m, m, pos, Vector3.ONE * size)


## The shared plate is old outdoor stone, which grows moss by height above the sea: down here it would be green.
func dull(p: EggPlate) -> void:
	(p._dish.get_child(0) as MeshInstance3D).material_override = paint("plate", Color(0.62, 0.55, 0.46), {"outline": 0.012, "grain": 0.35, "grain_scale": 4.0})


## Words cut into a slab of bark on a stump. Faces +Z before yaw.
func carving(pos: Vector3, yaw: float, text: Variant, prompt: String = "Read the carving", reach: float = 2.2) -> Interactable:
	var n := StaticBody3D.new()
	n.position = pos
	n.rotation.y = yaw
	_root.add_child(n)
	var w := sign_wood()
	var b := _mat("signbark", func() -> ShaderMaterial: return Mats.toon(Color(0.27, 0.17, 0.11), {"outline": 0.014, "grain": 0.5, "grain_scale": 4.0}))
	_part(n, MeshKit.column([[0.0, 0.44, 0.40], [0.12, 0.31, 0.28], [0.62, 0.27, 0.24], [0.74, 0.30, 0.27]], 11), b, Vector3.ZERO)
	var face := Node3D.new()
	face.position = Vector3(0, 1.02, 0.06)
	face.rotation.x = -0.42
	n.add_child(face)
	_part(face, MeshKit.blob(9, 0.10, 1.2), b, Vector3(0, 0, -0.05), Vector3(0.68, 0.47, 0.09))
	_part(face, MeshKit.blob(9, 0.10, 1.2), w, Vector3(0, 0, 0.0), Vector3(0.60, 0.40, 0.075))
	for k in 3:
		_part(face, MeshKit.round_box(Vector3(0.74 - k * 0.14, 0.035, 0.02), 0.01, 0.01, k), b, Vector3(sin(k * 3.0) * 0.05, 0.16 - k * 0.15, 0.075)).rotation.z = 0.03 * sin(k * 5.0)
	WorldProps.collider(n, Vector3(0.7, 1.2, 0.6), Vector3(0, 0.6, 0))
	var it := Interactable.new(prompt, reach, func() -> void: tell(text.call() if text is Callable else str(text)))
	it.position = Vector3(0, 1.0, 0.6)
	n.add_child(it)
	return it


## One message, or several parted by "---".
func tell(text: String) -> void:
	for part_ in text.split("\n---\n"):
		GameState.show_message(part_)


## A shaft of light from a crack: runs from `a` to `b`.
func beam(a: Vector3, b: Vector3, r0: float, r1: float, c: Color, strength: float = 0.14) -> void:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/wood_shaft.gdshader")
	m.set_shader_parameter("tint", c)
	m.set_shader_parameter("strength", strength)
	var mi := _part(_root, MeshKit.tube(PackedVector3Array([b, b.lerp(a, 0.5), a]), [r1, (r0 + r1) * 0.5, r0], 12, Vector3.RIGHT, false, false), m, Vector3.ZERO)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Feathers, twigs and leaf litter on a floor.
func litter(r: Room, n: int, seed_: int, c: Color = Color(0.86, 0.80, 0.70)) -> void:
	var g := RandomNumberGenerator.new()
	g.seed = seed_
	var feather: Mesh = WorldProps.mesh("hw_feather", func() -> Mesh: return MeshKit.tube(MeshKit.bezier(Vector3(-0.2, 0, 0), Vector3(-0.05, 0.05, 0.04), Vector3(0.08, 0.05, 0.03), Vector3(0.22, 0.01, -0.03), 6), [Vector2(0.004, 0.006), Vector2(0.004, 0.03), Vector2(0.005, 0.05), Vector2(0.005, 0.05), Vector2(0.004, 0.035), Vector2(0.003, 0.02), Vector2(0.002, 0.003)], 5, Vector3.UP))
	var twig: Mesh = WorldProps.mesh("hw_twig", func() -> Mesh: return MeshKit.tube(PackedVector3Array([Vector3(-0.35, 0, 0), Vector3(-0.1, 0.04, 0.05), Vector3(0.15, 0.02, 0.0), Vector3(0.4, 0.03, 0.08)]), [0.02, 0.024, 0.018, 0.006], 5))
	var fm := paint("feather" + c.to_html(), c, {"outline": 0.0, "double_sided": true})
	for i in n:
		var a: float = g.randf() * TAU
		var e: Vector2 = r.edge(a)
		var p: Vector2 = Vector2(r.c.x, r.c.z).lerp(e, sqrt(g.randf_range(0.05, 0.85)))
		var on_hole := false
		for hole in r.holes:
			on_hole = on_hole or Geometry2D.is_point_in_polygon(p, hole)
		if on_hole:
			continue
		var is_f: bool = i % 3 != 0
		_part(_root, feather if is_f else twig, fm if is_f else wood(r.wing), Vector3(p.x, r.c.y + 0.03, p.y), Vector3.ONE * g.randf_range(0.7, 1.3)).rotation.y = g.randf() * TAU


## Knobbly wall furniture, chosen by wing: call once per room after its own things are in place.
func dress_room(id: String, n: int, avoid: Array = []) -> void:
	var r: Room = enter(id)
	var g := RandomNumberGenerator.new()
	g.seed = hash(id)
	var lamp: Color = WINGS[r.wing]["lamp"]
	var spots := 0
	var tries := 0
	while spots < n and tries < n * 12:
		tries += 1
		var a: float = TAU * (spots + g.randf_range(0.15, 0.85)) / n
		var e: Vector2 = r.edge(a)
		var ok := true
		for o: Dictionary in r.openings:
			if _faces(r, o, e) and absf(_along(o, e) - float(o["g"])) < float(o["w"]) + 1.3:
				ok = false
		for v: Vector3 in avoid:
			if Vector2(v.x, v.z).distance_to(e) < 2.2:
				ok = false
		if not ok:
			if tries % 12 == 11:
				spots += 1
			continue
		var shine: bool = spots % 2 == 0
		match r.wing:
			"roots":
				shelves(r, a, g.randf_range(0.7, 2.2), g.randi_range(2, 4), g.randf_range(0.30, 0.55), Color(0.30, 0.78, 0.72) if shine else Color(0.42, 0.40, 0.46), 0.8 if shine else 0.0)
			"sap":
				if shine:
					weep(r, a, g.randf_range(2.2, 3.4))
				else:
					shelves(r, a, g.randf_range(0.8, 2.0), g.randi_range(2, 4), g.randf_range(0.3, 0.5), Color(0.72, 0.34, 0.16))
			"bough":
				shelves(r, a, g.randf_range(0.8, 2.4), g.randi_range(2, 5), g.randf_range(0.28, 0.48), Color(0.82, 0.80, 0.74) if shine else Color(0.55, 0.52, 0.52), 0.35 if shine else 0.0)
			"crown":
				weep(r, a, 2.4)
			_:
				if shine:
					glowknot(r, a, g.randf_range(2.6, 3.4), lamp)
				else:
					shelves(r, a, g.randf_range(0.8, 2.2), g.randi_range(3, 5), g.randf_range(0.32, 0.55), Color(0.86, 0.56, 0.30))
		spots += 1


## A knot in the wood with a coal-warm light in the bottom of it.
func glowknot(r: Room, a: float, y: float, c: Color, energy: float = 1.9) -> void:
	var hold := Node3D.new()
	hold.transform = wall_spot(r, a, 0.10, y)
	_root.add_child(hold)
	for k in 3:
		_part(hold, MeshKit.ring(0.52 - k * 0.13, 0.66 - k * 0.16, Vector2(0.10 - k * 0.02, 0.13 - k * 0.02), 20, 6), wood(r.wing), Vector3(0.02 * k, 0, 0.05 - k * 0.03)).rotation.x = PI * 0.5
	_part(hold, _ball, glow_mat("knot" + c.to_html(), c, 1.5), Vector3(0, 0, -0.02), Vector3(0.24, 0.32, 0.06))
	_light(hold.transform * Vector3(0, 0, 1.2), c, energy, 9.0)


## Sap weeping down a wall into a bead of amber.
func weep(r: Room, a: float, y: float) -> void:
	var hold := Node3D.new()
	hold.transform = wall_spot(r, a, 0.16, 0.0)
	_root.add_child(hold)
	var m := _mat("amber", func() -> ShaderMaterial: return Mats.toon(Color(1.0, 0.58, 0.14), {"color2": Color(1.0, 0.76, 0.30), "gradient": 1.0, "emission": Color(1.1, 0.42, 0.05), "outline": 0.0, "spec": 1.0, "rim": 0.8}))
	for k in 3:
		var x: float = (k - 1) * 0.24
		var ln: float = y * (0.55 + 0.2 * k)
		_part(hold, MeshKit.tube(PackedVector3Array([Vector3(x * 0.4, y + 0.3, 0.0), Vector3(x, y, 0.08), Vector3(x * 1.2, y - ln * 0.5, 0.05), Vector3(x * 1.1, y - ln * 0.94, 0.09), Vector3(x * 1.1, y - ln, 0.10)]), [0.02, 0.08, 0.05, 0.12, 0.03], 8), m, Vector3.ZERO)
	_light(hold.transform * Vector3(0, y * 0.75, 0.9), Color(1.0, 0.68, 0.34), 1.7, 8.0)


## A lever: a bent root with a worn grip. The node returned turns about x when it is pulled.
func lever(pos: Vector3, yaw: float, prompt: String, action: Callable, reach: float = 2.0) -> Array:
	var n := StaticBody3D.new()
	n.position = pos
	n.rotation.y = yaw
	_root.add_child(n)
	_part(n, MeshKit.column([[0.0, 0.42, 0.42], [0.2, 0.30, 0.30], [0.55, 0.26, 0.26], [0.7, 0.34, 0.30]], 11), wood(_wing()), Vector3.ZERO)
	var arm := Node3D.new()
	arm.position.y = 0.62
	arm.rotation.x = -0.5
	n.add_child(arm)
	_part(arm, MeshKit.tube(PackedVector3Array([Vector3.ZERO, Vector3(0.05, 0.4, 0), Vector3(-0.03, 0.8, 0), Vector3(0.02, 1.05, 0)]), [0.09, 0.07, 0.06, 0.055], 8), door_wood(), Vector3.ZERO)
	_part(arm, _ball, _gold, Vector3(0.02, 1.1, 0), Vector3(0.12, 0.12, 0.12))
	WorldProps.collider(n, Vector3(0.6, 1.0, 0.6), Vector3(0, 0.5, 0))
	var it := Interactable.new(prompt, reach, action)
	it.position = Vector3(0, 1.0, 0.5)
	n.add_child(it)
	return [it, arm]


func _wing() -> String:
	for r in room_list:
		if r.node == _root:
			return r.wing
	return "gallery"


func throw_arm(arm: Node3D, over: bool) -> void:
	Sfx.play("block", -9.0, 0.7)
	create_tween().tween_property(arm, "rotation:x", 0.55 if over else -0.5, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## A place where the bird-builders cut their mark: what lies through a doorway, in gold leaf over the arch.
func mark_over(room: String, side: String, g: float, make: Callable) -> void:
	var r: Room = R(room)
	var a: float = r.angle_at(side, g)
	var hold := Node3D.new()
	hold.transform = wall_spot(r, a, 0.45, 4.35)
	r.node.add_child(hold)
	_part(hold, MeshKit.blob(12, 0.08, 1.1), sign_wood(), Vector3.ZERO, Vector3(0.72, 0.50, 0.08))
	make.call(hold)


# ====================================================================== who is about, and what is said

## Who is in a room. They are there before she can see them: put down, still, as soon as the room can be seen (from
## the next one), and let go when she comes in. `when` (if given) must hold as well before they stir; unless `early`,
## it must hold before they are there at all (a room that fills after something has happened elsewhere).
func _pack(name_: String, room: String, list: Array, when: Callable = Callable(), early: bool = false) -> void:
	_packs.append({"name": name_, "room": room, "list": list, "when": when, "early": early or not when.is_valid(), "done": false, "ready": []})


func _foe_kinds() -> Array:
	var out: Array = []
	for pk: Dictionary in _packs:
		for e: Array in pk["list"]:
			if not out.has(e[0]):
				out.append(e[0])
	return out


## One that comes in answer to something done (a wrong answer): up out of the floor in a burst of ash.
func _rise(kind: String, at: Vector3) -> Array:
	var got: Array = _spawn(kind, at)
	FoeKit.puff_in(self, at + Vector3(0, 0.4, 0), Color(0.5, 0.47, 0.46), 18, 2.2, 0.24)
	return got


## Puts down, still, those of every room that can now be seen; and hides again those still waiting in a room that
## cannot (they are not in its node: once let go they follow her anywhere).
func _ready_packs() -> void:
	if here == "":
		return
	var near: Dictionary = R(here).near
	for pk: Dictionary in _packs:
		if pk["done"]:
			continue
		var waiting: Array = pk["ready"]
		if waiting.is_empty() and near.has(pk["room"]) and (pk["early"] or (pk["when"] as Callable).call()):
			for e: Array in pk["list"]:
				waiting.append_array(_spawn(e[0], e[1]))
			for f: Variant in waiting:
				FoeKit.hold(f, true)
		for f: Variant in waiting:
			if is_instance_valid(f):
				(f as Node3D).visible = near.has(pk["room"])


func _say(room: String, text: String, when: Callable = Callable()) -> void:
	_says.append({"room": room, "text": text, "when": when, "done": false})


## A layer that only huffers feel: where they could float up onto something, out of a sword's reach.
const NO_HUFFERS := 1 << 10


## An upright drum of air no huffer goes into. She, the egg and the camera do not notice it.
func no_huffers(at: Vector3, radius: float, tall: float = 6.0) -> void:
	var b := StaticBody3D.new()
	b.collision_layer = NO_HUFFERS
	b.collision_mask = 0
	b.position = at + Vector3(0, tall * 0.5, 0)
	var sh := CylinderShape3D.new()
	sh.radius = radius
	sh.height = tall
	var cs := CollisionShape3D.new()
	cs.shape = sh
	b.add_child(cs)
	_root.add_child(b)


func _spawn(kind: String, at: Vector3) -> Array:
	var e: Node3D
	match kind:
		"c":
			e = Cinderling.new()
		"b":
			var b := Cinderling.new()
			b.make_brute()
			b.size = 2.0
			b.hp = 6
			e = b
		"m":
			e = Moth.new()
		"d":
			e = FoeDropnest.new(5.5)
		"h":
			e = FoeHark.new()
			(e as FoeHark).leash = 10.2          # its own room, and not the next one (its usual 26 m is for open country)
		"u":
			e = FoeHuffer.new()
			(e as FoeHuffer).collision_mask |= NO_HUFFERS
		"t":
			return FoeTwigling.pack(self, at, 3)
		"kiln", "stilt", "temper", "mantis", "firedog", "vane", "sexton", "mourner":
			e = _great_one(kind, at)
		_:
			var made: Array = DungeonFoes.make(kind, self, at)
			for x: Variant in made:
				if x is FoeHuffer:
					(x as FoeHuffer).collision_mask |= NO_HUFFERS
			return made
	e.position = at
	add_child(e)
	return [e]


## One of the signature elites, one to a dungeon. The ring it keeps to is the room it is put in, clear of the walls.
func _great_one(kind: String, at: Vector3) -> FoeElite:
	var e: FoeElite
	match kind:
		"kiln": e = EliteKiln.new()
		"stilt": e = EliteStilt.new()
		"temper": e = EliteTemper.new()
		"mantis": e = EliteMantis.new()
		"firedog": e = EliteFiredog.new()
		"vane": e = EliteVane.new()
		"sexton": e = EliteSexton.new()
		_: e = EliteMourner.new()
	var id: String = room_at(at)
	if id != "":
		var r: Room = R(id)
		e.roam = clampf(minf(r.rx, r.rz) - 1.5 - Vector2(at.x - r.c.x, at.z - r.c.z).length(), 3.2, 9.0)
	return e


## For a pack that is a second wave: it comes when no more than `left` of the first are still up.
func once_down(name_: String, left: int = 0) -> Callable:
	return func() -> bool: return foes.has(name_) and alive(foes[name_]) <= left


func alive(list: Array) -> int:
	var n := 0
	for e: Variant in list:
		if is_instance_valid(e) and not (e as Node).is_queued_for_deletion() and (e as Node).is_in_group("enemy"):
			n += 1
	return n


func gone(name_: String) -> void:
	for e: Variant in foes.get(name_, []):
		if is_instance_valid(e):
			(e as Node).queue_free()
	foes.erase(name_)


func spill(spots: Array, value: int) -> void:
	for p: Vector3 in spots:
		var s := Sunstone.new()
		s.value = value
		s.position = p
		_root.add_child(s)


## Which room a point is in ("" between rooms).
func room_at(p: Vector3) -> String:
	for r in room_list:
		if r.has(p, 0.4):
			return r.id
	return ""


func player() -> EmberPlayer:
	return get_tree().get_first_node_in_group("player") as EmberPlayer


## Puts her somewhere at once (thrown back, or fallen).
func put_back(ember: EmberPlayer, at: Vector3, hurts: bool) -> void:
	ember.global_position = at
	ember.velocity = Vector3.ZERO
	if hurts and GameState.hearts > 1:
		ember._invuln = 0.0
		ember.hurt(1, at + ember.global_basis.z, true)
		ember.velocity = Vector3.ZERO


## She has burned up to an egg that was still under a wall, in a channel or a hollow twig: there is no room in
## there to stand, or to turn round. Whatever was carrying the egg has her out at the end it was going to.
func _out_from_under(ember: EmberPlayer) -> void:
	var p: Vector3 = ember.global_position
	if ember.hatching or ember._ash > 0.0 or room_at(p) != "":
		return
	for hl: Dictionary in _halls:
		if hl["kind"] == "hall":
			continue
		var ra: Room = R(hl["a"])
		var ns: bool = str(hl["side"]) in ["n", "s"]
		var span: Vector2 = way_span(hl)
		var s: float = p.z if ns else p.x
		if s < minf(span.x, span.y) - 0.5 or s > maxf(span.x, span.y) + 0.5 or absf((p.x if ns else p.z) - float(hl["g"])) > float(hl["w"]) + 0.4 or p.y < ra.c.y - 1.6 or p.y > ra.c.y + 0.9:
			continue
		# span.x is the end in room a, span.y the end in room b
		var flow: Vector3 = current_at(p)
		var along: float = flow.z if ns else flow.x
		var to_b: bool = absf(s - span.y) < absf(s - span.x)
		if absf(along) > 0.1:
			to_b = signf(along) == signf(span.y - span.x)
		_set_out(ember, hl, to_b)
		return


## Stands her on the floor beside the mouth of a way, in room b (or a) of it.
func _set_out(ember: EmberPlayer, hl: Dictionary, to_b: bool) -> void:
	var ra: Room = R(hl["a"])
	var ns: bool = str(hl["side"]) in ["n", "s"]
	var span: Vector2 = way_span(hl)
	var g: float = hl["g"]
	var end: float = span.y if to_b else span.x
	var into: float = signf(span.y - span.x) * (1.0 if to_b else -1.0)
	var space: PhysicsDirectSpaceState3D = ember.get_world_3d().direct_space_state
	var cap := CapsuleShape3D.new()
	cap.radius = 0.3
	cap.height = 1.5
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = cap
	q.collision_mask = 5
	var skip: Array[RID] = [ember.get_rid()]
	q.exclude = skip
	for inset: float in [1.4, 2.2, 3.0, 4.0]:
		for side_: float in [1.0, -1.0]:
			var o: float = g + side_ * (float(hl["w"]) + 0.9)
			var at := Vector3(o, ra.c.y, end + into * inset) if ns else Vector3(end + into * inset, ra.c.y, o)
			var down: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3(0, 0.8, 0), at - Vector3(0, 0.5, 0), 1, skip))
			q.transform = Transform3D(Basis.IDENTITY, at + Vector3(0, 0.95, 0))
			if down.is_empty() or (down["position"] as Vector3).y < ra.c.y - 0.2 or not space.intersect_shape(q, 1).is_empty():
				continue
			put_back(ember, at + Vector3(0, 0.05, 0), false)
			get_tree().call_group("flare_target", "on_flare", at + Vector3(0, 0.8, 0))
			return


func _tick_kit(ember: EmberPlayer) -> void:
	_out_from_under(ember)
	var p: Vector3 = ember.global_position
	var now: String = room_at(p)
	if now != "" and now != here:
		here = now
		_show_rooms()
		_ready_packs()
	elif Engine.get_process_frames() % 30 == 0:
		_ready_packs()           # (a room that fills once something is done elsewhere, while she stands next door)
	if now != "" and ember.is_on_floor() and R(now).back != Vector3.INF:
		checkpoint = R(now).back
	var delta: float = get_process_delta_time()
	for s in saps:
		var want: float = s.on_y if s.wet else s.off_y
		if s.y != want:
			s.y = move_toward(s.y, want, delta * 0.45)
			_show_sap(s)
	# while a message is up the game holds for Ember - so it holds for what is hunting her too
	var talking: bool = GameState.message_text != ""
	if talking or _hushed:
		_hushed = talking
		for e in get_tree().get_nodes_in_group("enemy"):
			if e is Cinderling or e is Moth:
				e.set_physics_process(not talking)
	if talking or now == "":
		return
	for s: Dictionary in _says:
		if not s["done"] and s["room"] == now and (not (s["when"] as Callable).is_valid() or (s["when"] as Callable).call()):
			if R(now).has(p, -1.2):
				s["done"] = true
				tell(s["text"])
				return
	for pk: Dictionary in _packs:
		if not pk["done"] and pk["room"] == now and R(now).has(p, -1.4) and (not (pk["when"] as Callable).is_valid() or (pk["when"] as Callable).call()):
			pk["done"] = true
			var list: Array = pk["ready"]
			if list.is_empty():
				# it filled while she stood in it: they come up out of the floor in a burst of ash
				for e: Array in pk["list"]:
					list.append_array(_spawn(e[0], e[1]))
				for f: Variant in list:
					if f is Node3D:
						FoeKit.puff_in(self, (f as Node3D).global_position + Vector3(0, 0.5, 0), Color(0.5, 0.47, 0.46), 18, 2.2)
			for f: Variant in list:
				if is_instance_valid(f):
					(f as Node3D).visible = true
					FoeKit.hold(f, false)
			list = list.filter(func(f: Variant) -> bool: return is_instance_valid(f))
			foes[pk["name"]] = list


func _show_rooms() -> void:
	if here == "":
		return
	var near: Dictionary = R(here).near
	for r in room_list:
		r.node.visible = near.has(r.id)
	if _sky:
		_sky.visible = R(here).c.y > 3.0


func _physics_process(_delta: float) -> void:
	# sap is thick: she wades in it, she does not run
	var ember: EmberPlayer = player()
	if ember and ember._ash <= 0.0 and ember.is_on_floor():
		var s: Sap = sap_at(ember.global_position)
		if s != null and ember.global_position.y < s.y - 0.3:
			var v := Vector2(ember.velocity.x, ember.velocity.z).limit_length(3.4)
			ember.velocity.x = v.x
			ember.velocity.z = v.y


# ====================================================================== ramps and lifts

## A ramp winding round `c` between two radii, from angle a0 at height y0 to a1 at y1, in its own body: each
## stretch is a solid wedge. The last tenth is level, so that it meets the floor it leads to.
func winding(c: Vector2, r0: float, r1: float, a0: float, a1: float, y0: float, y1: float, wing: String, parts: Array = []) -> void:
	var n: int = maxi(8, int(absf(a1 - a0) / 0.16))
	var mat := rings(wing, c + Vector2(20, 7), 0.5)
	for i in n:
		var ps := PackedVector3Array()
		for k in 2:
			var u: float = float(i + k) / n
			var a: float = lerpf(a0, a1, u)
			var y: float = lerpf(y0, y1, minf(u / 0.92, 1.0))
			var o := Vector2(cos(a), sin(a))
			var bite: float = 0.22 * sin(a * 9.0)
			for q: Array in [[r0 + bite, 0.0], [r1, 0.0], [r1 - 0.1, -0.5], [r0 + bite + 0.5, -0.42]]:
				ps.append(Vector3(c.x + o.x * float(q[0]), y + float(q[1]), c.y + o.y * float(q[0])))
		var body := StaticBody3D.new()
		_root.add_child(body)
		var cs := CollisionShape3D.new()
		var sh := ConvexPolygonShape3D.new()
		sh.points = ps
		cs.shape = sh
		body.add_child(cs)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var mid := Vector3.ZERO
		for p in ps:
			mid += p / 8.0
		for f: Array in [[0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7], [0, 3, 2, 1], [4, 5, 6, 7]]:
			var nr: Vector3 = (ps[f[2]] - ps[f[0]]).cross(ps[f[1]] - ps[f[0]]).normalized()
			var flip: bool = nr.dot((ps[f[0]] + ps[f[2]]) * 0.5 - mid) < 0.0
			for t: int in ([0, 2, 1, 0, 3, 2] if flip else [0, 1, 2, 0, 2, 3]):
				st.set_normal(-nr if flip else nr)
				st.set_uv(Vector2(0.5, 0.5))
				st.add_vertex(ps[f[t]])
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		mi.material_override = mat
		body.add_child(mi)
		parts.append(body)
	# a root runs along under its outer edge, and is what holds it up
	if parts.size() > 0:
		var pts := PackedVector3Array()
		for i in n + 1:
			var u: float = float(i) / n
			var a: float = lerpf(a0, a1, u)
			pts.append(Vector3(c.x + cos(a) * (r0 + 0.35), lerpf(y0, y1, minf(u / 0.92, 1.0)) - 0.42 + 0.06 * sin(a * 6.0), c.y + sin(a) * (r0 + 0.35)))
		var rail := _part(_root, MeshKit.tube(pts, _same(0.24, n + 1), 8, Vector3.UP), mouth_wood(wing), Vector3.ZERO)
		parts.append(rail)


## Something that moves and carries what stands on it.
func mover(pos: Vector3, rad: float, thick: float = 0.3) -> AnimatableBody3D:
	var b := AnimatableBody3D.new()
	b.sync_to_physics = false
	b.position = pos
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = rad
	cyl.height = thick
	cs.shape = cyl
	cs.position.y = -thick * 0.5
	b.add_child(cs)
	_root.add_child(b)
	return b
