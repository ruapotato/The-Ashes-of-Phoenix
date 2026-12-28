class_name AreaChart
extends Node
## A picture of one open-air area seen from above, drawn like a chart: ground, roads and water from the area's own functions,
## and everything solid that stands on it (roofs, walls, trees, boulders) from its colliders. North (-z) is up.
##
## It is made once per visit, in slices of a millisecond or so a frame, and then painted in one go on the graphics card
## (a SubViewport drawn a single time). Nothing about it runs afterwards.

## Colours for each area: [land, land in patches, rock, road, water, roofs, leaves].
const TINTS := {
	"": [Color(0.80, 0.77, 0.50), Color(0.69, 0.71, 0.42), Color(0.70, 0.60, 0.47), Color(0.93, 0.83, 0.62), Color(0.45, 0.64, 0.68), Color(0.76, 0.44, 0.26), Color(0.44, 0.54, 0.26)],
	"hollow": [Color(0.82, 0.74, 0.46), Color(0.74, 0.66, 0.38), Color(0.70, 0.58, 0.45), Color(0.93, 0.83, 0.62), Color(0.45, 0.64, 0.68), Color(0.62, 0.54, 0.46), Color(0.76, 0.46, 0.20)],
	"town": [Color(0.79, 0.74, 0.54), Color(0.72, 0.68, 0.46), Color(0.70, 0.60, 0.47), Color(0.91, 0.84, 0.70), Color(0.45, 0.64, 0.68), Color(0.76, 0.38, 0.26), Color(0.46, 0.56, 0.28)],
	"nestwood": [Color(0.55, 0.60, 0.36), Color(0.45, 0.52, 0.30), Color(0.52, 0.46, 0.33), Color(0.84, 0.75, 0.52), Color(0.40, 0.58, 0.56), Color(0.66, 0.46, 0.28), Color(0.33, 0.44, 0.22)],
	"grounds": [Color(0.70, 0.65, 0.54), Color(0.60, 0.56, 0.46), Color(0.56, 0.50, 0.44), Color(0.86, 0.79, 0.66), Color(0.42, 0.55, 0.57), Color(0.42, 0.36, 0.34), Color(0.42, 0.40, 0.28)],
	"canyon": [Color(0.85, 0.68, 0.46), Color(0.80, 0.60, 0.40), Color(0.74, 0.50, 0.36), Color(0.93, 0.82, 0.62), Color(0.42, 0.66, 0.68), Color(0.70, 0.36, 0.26), Color(0.52, 0.56, 0.28)],
	"pyre": [Color(0.70, 0.60, 0.50), Color(0.62, 0.52, 0.44), Color(0.54, 0.44, 0.38), Color(0.88, 0.78, 0.62), Color(0.46, 0.64, 0.70), Color(0.60, 0.32, 0.24), Color(0.46, 0.46, 0.28)],
	"shore": [Color(0.86, 0.80, 0.58), Color(0.74, 0.74, 0.48), Color(0.66, 0.62, 0.54), Color(0.95, 0.87, 0.68), Color(0.40, 0.62, 0.68), Color(0.42, 0.50, 0.58), Color(0.44, 0.52, 0.30)],
	"ashlands": [Color(0.76, 0.72, 0.66), Color(0.68, 0.64, 0.59), Color(0.58, 0.53, 0.49), Color(0.88, 0.82, 0.72), Color(0.45, 0.60, 0.64), Color(0.48, 0.40, 0.37), Color(0.44, 0.40, 0.36)],
	"gorge": [Color(0.70, 0.70, 0.50), Color(0.60, 0.62, 0.42), Color(0.55, 0.52, 0.47), Color(0.88, 0.80, 0.62), Color(0.40, 0.62, 0.66), Color(0.64, 0.44, 0.30), Color(0.40, 0.50, 0.28)],
}
const INK := Color(0.27, 0.16, 0.09)

## What was measured on an earlier visit this run: {area: [grid points a side, cell, heights, paths, waters]}.
static var _measured: Dictionary = {}

var area: Node3D
var id := ""
var span := 190.0                      # metres across
var cell := 1.3                        # metres between the points measured
var points := 0                        # points a side
var pixels := 768                      # of the finished picture
var ready_ := false
var folk: Array = []           # everybody who lives here
var trees := PackedVector2Array()
var solids: Array = []                 # [outline in metres, kind]: "roof", "stone", "deck", "trunk"
var spent_us := 0                      # what it cost altogether, and in its worst frame (tests read these)
var worst_us := 0
var _heights: Texture2D
var _paths: Texture2D
var _waters: Texture2D
var _h := PackedFloat32Array()
var _p := PackedFloat32Array()
var _w := PackedFloat32Array()
var _stage := 0
var _k := 0
var _stack: Array = []
var _view: SubViewport
var _ink: Ink
var _wait := 0
var _tree_bodies: Dictionary = {}


static func open_air(a: Node3D) -> bool:
	return a is Outdoor or a is Meadow


func _init(p_area: Node3D, p_id: String) -> void:
	area = p_area
	id = p_id
	span = float(area.get("size")) if area is Outdoor else Meadow.SIZE
	points = clampi(int(span / 1.3), 90, 190)
	if area is Field:
		points = FieldLand.N
	cell = span / (points - 1)
	pixels = clampi(int(span * 4.0), 640, 1100)
	if area is Field:
		pixels = 2080


func picture() -> Texture2D:
	return _view.get_texture() if _view != null else null


## A place in the area, in the picture's uv.
func uv(p: Vector2) -> Vector2:
	return p / span + Vector2(0.5, 0.5)


## Gets on with it for about `budget` microseconds.
func work(budget: int) -> void:
	if ready_ or not is_instance_valid(area) or not area.is_inside_tree():
		return
	var t0: int = Time.get_ticks_usec()
	var until: int = t0 + budget
	match _stage:
		0:
			_begin()
		1:
			_measure(until)
		2:
			_gather(until)
		3:
			_paint()
		4:
			_wait += 1
			if _wait > 2:
				ready_ = true
				_ink.queue_free()
				_stack.clear()
	var took: int = Time.get_ticks_usec() - t0
	spent_us += took
	worst_us = maxi(worst_us, took)


func _tex(a: PackedFloat32Array, n: int) -> Texture2D:
	return ImageTexture.create_from_image(Image.create_from_data(n, n, false, Image.FORMAT_RF, a.to_byte_array()))


func _begin() -> void:
	_stage = 1
	if _measured.has(id):
		var kept: Array = _measured[id]
		_heights = kept[0]
		_paths = kept[1]
		_waters = kept[2]
		_stage = 2
	elif area is Field:
		# the field is already a grid
		_heights = _tex(FieldLand.H, points)
		_paths = _tex(FieldLand.PTH, points)
	else:
		_h.resize(points * points)
		_p.resize(points * points)
		_w.resize(points * points)
	_stack = [area]
	if "_crowns" in area:
		for crown: Variant in area.get("_crowns"):
			if is_instance_valid(crown):
				var c: Node3D = crown
				trees.append(Vector2(c.global_position.x, c.global_position.z))
				_tree_bodies[c.get_parent()] = true
	if area is Field and (area as Field).veg != null:
		trees.append_array((area as Field).veg.tree_xz)


func _measure(until: int) -> void:
	if area is Field:
		_field_water(until)
		return
	var n: int = points * points
	var out: Outdoor = area as Outdoor
	var glen: Meadow = area as Meadow
	while _k < n:
		var x: float = (_k % points) * cell - span * 0.5
		var z: float = (_k / points) * cell - span * 0.5
		if id == "gorge" and not GorgeLand.inside(x, z) and not (z > 120.0 and x < 0.0):
			_h[_k] = 60.0                    # solid rock: nothing to measure
			_w[_k] = -1.5
		elif out != null:
			var h: float = out.height_at(x, z)
			_h[_k] = h
			_p[_k] = out.path_at(x, z)
			var lv: float = out.water_level(Vector3(x, h + 0.05, z))
			_w[_k] = clampf(lv - h, -1.5, 8.0) if lv > -900.0 else -1.5
		else:
			_h[_k] = glen.height_at(x, z)
			_p[_k] = (1.0 - smoothstep(1.2, 2.8, absf(x - glen.path_x(z)))) * smoothstep(-38.0, -30.0, z)
			_w[_k] = -1.5
		_k += 1
		if _k % 12 == 0 and Time.get_ticks_usec() > until:
			return
	_heights = _tex(_h, points)
	_paths = _tex(_p, points)
	_waters = _tex(_w, points)
	if id != "ashlands":                # (there the hills get up and move)
		_measured[id] = [_heights, _paths, _waters]
	_stage = 2


# ---------------------------------------------------------------- what stands on it

func _gather(until: int) -> void:
	var n := 0
	while not _stack.is_empty():
		# (things come and go while this is spread over many frames: look before giving it a type)
		var next: Variant = _stack.pop_back()
		if not is_instance_valid(next):
			continue
		var node: Node = next
		n += 1
		if n % 8 == 0 and Time.get_ticks_usec() > until:
			_stack.append(node)
			return
		if node is Villager:
			folk.append(node as Node3D)
			continue
		if node is CharacterBody3D or node is Area3D or node is Control or _tree_bodies.has(node):
			continue
		if node is CollisionShape3D:
			_solid(node as CollisionShape3D)
			continue
		if node is Node3D and not (node as Node3D).visible and not node is StaticBody3D:
			continue
		_stack.append_array(node.get_children())
	_stage = 3


func _solid(cs: CollisionShape3D) -> void:
	if cs.shape == null or cs.disabled or not cs.get_parent() is StaticBody3D:
		return
	if ((cs.get_parent() as StaticBody3D).collision_layer & 5) == 0:
		return                       # (a floor only birds can feel is not a thing on the map)
	var t: Transform3D = cs.global_transform
	var pts := PackedVector3Array()
	var s: Shape3D = cs.shape
	if s is BoxShape3D:
		var e: Vector3 = (s as BoxShape3D).size * 0.5
		for i in 8:
			pts.append(t * Vector3(e.x if i & 1 else -e.x, e.y if i & 2 else -e.y, e.z if i & 4 else -e.z))
	elif s is CylinderShape3D or s is CapsuleShape3D:
		var r: float = s.get("radius")
		var hh: float = float(s.get("height")) * 0.5
		for i in 10:
			var a: float = TAU * i / 10.0
			pts.append(t * Vector3(cos(a) * r, hh, sin(a) * r))
			pts.append(t * Vector3(cos(a) * r, -hh, sin(a) * r))
	elif s is SphereShape3D:
		# (boulders and bushes are the cap of a big ball sunk in the ground)
		var c: Vector3 = t.origin
		var r2: float = (s as SphereShape3D).radius
		var g: float = area.call("height_at", c.x, c.z)
		var sunk: float = maxf(0.0, g - c.y)
		if sunk >= r2 or c.y - r2 > g + 2.5:
			return
		r2 = sqrt(r2 * r2 - sunk * sunk)
		for i in 10:
			var a: float = TAU * i / 10.0
			var rr: float = r2 * (1.0 + 0.10 * sin(a * 3.0 + c.x))
			pts.append(Vector3(c.x + cos(a) * rr, c.y + (s as SphereShape3D).radius, c.z + sin(a) * rr))
			pts.append(Vector3(c.x + cos(a) * rr, g, c.z + sin(a) * rr))
	elif s is ConvexPolygonShape3D:
		for p: Vector3 in (s as ConvexPolygonShape3D).points:
			pts.append(t * p)
	elif s is ConcavePolygonShape3D:
		var faces: PackedVector3Array = (s as ConcavePolygonShape3D).get_faces()
		if faces.size() > 6000 or faces.is_empty():
			return
		for i in range(0, faces.size(), maxi(1, faces.size() / 240)):
			pts.append(t * faces[i])
	else:
		return
	var lo := Vector3(INF, INF, INF)
	var hi := -lo
	var flat := PackedVector2Array()
	for p: Vector3 in pts:
		lo = lo.min(p)
		hi = hi.max(p)
		flat.append(Vector2(p.x, p.z))
	var wide: Vector3 = hi - lo
	var most: float = maxf(wide.x, wide.z)
	if most < 0.55 or most > (16.0 if s is ConcavePolygonShape3D else 60.0) or flat.size() < 3:
		return
	var ground: float = area.call("height_at", (lo.x + hi.x) * 0.5, (lo.z + hi.z) * 0.5)
	if hi.y < ground + 0.55:
		return
	var kind := "stone"
	if lo.y > ground + 1.6 and wide.y < 2.0:
		if lo.y > ground + 9.0 and id != "gorge" and id != "village":
			return
		kind = "deck"
	elif lo.y > ground + 6.0:
		return
	elif s is CylinderShape3D:
		kind = "trunk" if most < 9.0 else "roof"
	elif minf(wide.x, wide.z) > 2.6 and hi.y > ground + 1.8 and not s is SphereShape3D:
		kind = "roof"
	var hull: PackedVector2Array = Geometry2D.convex_hull(flat)
	if hull.size() < 4:
		return
	hull.remove_at(hull.size() - 1)
	solids.append([hull, kind])


# ---------------------------------------------------------------- painting

func _paint() -> void:
	var tint: Array = TINTS.get(id, TINTS[""])
	_view = SubViewport.new()
	_view.size = Vector2i(pixels, pixels)
	_view.disable_3d = true
	_view.transparent_bg = false
	_view.msaa_2d = Viewport.MSAA_4X
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE
	_view.render_target_clear_mode = SubViewport.CLEAR_MODE_ONCE
	var back := ColorRect.new()
	back.size = Vector2(pixels, pixels)
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/chart_ground.gdshader")
	m.set_shader_parameter("heights", _heights)
	m.set_shader_parameter("paths", _paths)
	m.set_shader_parameter("waters", _waters)
	m.set_shader_parameter("grid", Vector2(points, points))
	m.set_shader_parameter("cell", cell)
	m.set_shader_parameter("px_m", pixels / span)
	m.set_shader_parameter("contour", 2.0 if span < 200.0 else 4.0)
	m.set_shader_parameter("high", 40.0 if id == "gorge" else 1000.0)
	m.set_shader_parameter("low", -6.0 if id == "village" else -1000.0)
	for i in 5:
		m.set_shader_parameter(["land", "land2", "rock", "road", "water"][i], Vector3(tint[i].r, tint[i].g, tint[i].b))
	back.material = m
	_view.add_child(back)
	_ink = Ink.new()
	_ink.chart = self
	_ink.roof = tint[5]
	_ink.leaf = tint[6]
	_view.add_child(_ink)
	add_child(_view)
	_stage = 4


## The field's water stands at one level everywhere, but the Millbrook runs higher: it is stamped along its course.
func _field_water(until: int) -> void:
	var n: int = points
	if _w.is_empty():
		_w.resize(n * n)
	while _k < n * n:
		_w[_k] = FieldLand.WATER_Y - FieldLand.H[_k]
		_k += 1
		if _k % 64 == 0 and Time.get_ticks_usec() > until:
			return
	while _k < n * n + 700:
		var p: Vector2 = FieldLand.stream_point((_k - n * n) / 699.0)
		_k += 1
		var cx: int = int((p.x + FieldLand.HALF) / cell)
		var cz: int = int((p.y + FieldLand.HALF) / cell)
		for iz in range(maxi(0, cz - 2), mini(n, cz + 4)):
			for ix in range(maxi(0, cx - 2), mini(n, cx + 4)):
				var d: float = Vector2(ix * cell - FieldLand.HALF, iz * cell - FieldLand.HALF).distance_to(p)
				_w[iz * n + ix] = maxf(_w[iz * n + ix], (4.2 - d) * 0.5)
		if Time.get_ticks_usec() > until:
			return
	_waters = _tex(_w, n)
	_measured[id] = [_heights, _paths, _waters]
	_stage = 2


class Ink extends Node2D:
	var chart: AreaChart
	var roof := Color.WHITE
	var leaf := Color.WHITE

	func _draw() -> void:
		var k: float = chart.pixels / chart.span
		var o := Vector2(chart.pixels, chart.pixels) * 0.5
		var fills := {"stone": Color(0.62, 0.57, 0.50), "roof": roof, "deck": Color(0.80, 0.64, 0.42), "trunk": Color(0.52, 0.38, 0.26)}
		var line: float = 1.5 if chart.span < 500.0 else 1.1
		for kind: String in ["stone", "deck", "trunk", "roof"]:
			var polys: Array[PackedVector2Array] = []
			for s: Array in chart.solids:
				if s[1] == kind:
					var q := PackedVector2Array()
					for p: Vector2 in s[0]:
						q.append(o + p * k)
					polys.append(q)
			# all the outlines first and all the fills after: what overlaps runs together into one shape
			for q: PackedVector2Array in polys:
				var ring := q.duplicate()
				ring.append(q[0])
				ring.append(q[1])
				draw_polyline(ring, INK, line * 2.0)
			for q: PackedVector2Array in polys:
				if absf(_area(q)) > 0.5:
					draw_colored_polygon(q, fills[kind])
			if kind == "roof":
				for q: PackedVector2Array in polys:
					# the sunny side of each roof, and its ridge
					var c := Vector2.ZERO
					for p: Vector2 in q:
						c += p / q.size()
					for i in q.size():
						var a: Vector2 = q[i]
						var b: Vector2 = q[(i + 1) % q.size()]
						var away: Vector2 = ((a + b) * 0.5 - c).normalized()
						if away.dot(Vector2(-0.7, -0.7)) > 0.35 and absf((a - c).cross(b - c)) > 1.0:
							draw_colored_polygon(PackedVector2Array([c, a, b]), (fills[kind] as Color).lightened(0.16))
		# trees, each its own size and its own green
		var r0: float = 1.9 * k if chart.span < 500.0 else 2.6 * k
		for i in chart.trees.size():
			var p: Vector2 = o + chart.trees[i] * k
			var r: float = r0 * (0.80 + 0.45 * fposmod(sin(i * 12.99) * 437.5, 1.0))
			var col: Color = leaf.lightened(0.16 * fposmod(sin(i * 78.2) * 137.5, 1.0)).lerp(Color(0.80, 0.50, 0.20), 0.5 if i % 7 == 0 else 0.0)
			draw_circle(p, r + line, INK)
			draw_circle(p, r, col)
			draw_circle(p + Vector2(-r, -r) * 0.28, r * 0.50, col.lightened(0.16))

	func _area(q: PackedVector2Array) -> float:
		var a := 0.0
		for i in q.size():
			a += q[i].cross(q[(i + 1) % q.size()])
		return a * 0.5
