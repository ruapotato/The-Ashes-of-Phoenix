class_name SunreachCity
extends Node3D
## Sunreach outside its old wall: the Steps, the Yards and the Wash (SunreachLand says where), put up by SunreachBuild
## and lived in by SunreachFolk. Town makes one and gives it its ground.
##
## Everything here is a child of this node, which stands at the origin and answers height_at like an area does.

const L := preload("res://scripts/world/sunreach_land.gd")
const B := preload("res://scripts/world/sunreach_build.gd")
const GATES: Array[int] = [3, 7, 11]                  # sides of the old wall that were opened: north, east, south
const DOORS := {"sr_star": "Go into the star house", "sr_inn": "Go into the Long Table", "sr_foundry": "Go into the bell foundry", "sr_dyer": "Go into the dye house"}
const TANK := Vector2(328.0, 90.0)                    # the water tower: bearing, r
const PIGEON := Vector2(302.0, 100.0)                 # the pigeon tower
const VATS: Array = [["a3282a", 98.0, 92.5], ["d9a531", 101.0, 95.5], ["3f6fa0", 104.5, 93.0], ["4f8a4a", 108.0, 96.5]]

var town: Outdoor
var folk: SunreachFolk
var run: SunreachRun
var tops: Dictionary = {}              # name -> body, for the houses that matter
var step_out: Dictionary = {}          # room id -> [where she comes out, yaw]
var bar_door: Node3D                   # the boathouse's own door, from inside
var _low: Node3D                      # what cannot be seen from inside the old wall
var _high: Node3D                     # and what can, over it or through a gate
var _plain: Array[Material] = []       # what a street is made of, seen from a long way off
var _stone: ShaderMaterial
var _hid := false
var high_bridge: Array[Vector3] = []   # the two ends of the boards over the stairs
var _look_t := 0.0


func _init(p_town: Outdoor) -> void:
	name = "City"
	town = p_town
	_outer_wall()
	_steps()
	_yards()
	_wash()
	_paving()
	_beyond()
	folk = SunreachFolk.new(self)
	run = SunreachRun.new(self)
	WorldProps.cull_small_things(self)
	for ch in get_children():
		if ch is Villager:
			WorldProps.cull_beyond(ch, 62.0)
	_find_low()
	_high = WorldProps.merge_static(self, [], 0, -1, 64.0)
	for id: String in ["hill", "quay", "trim", "step", "lime", "honey", "rose", "sky", "mint", "brick", "soot", "deck", "copper", "pane", "leaf"]:
		_plain.append(B.mat(id))
	_plain.append_array([_stone, Masonry.mat("slate"), WorldProps.mat("dark_wood"), WorldProps.mat("gold"), WorldProps.mat("wood")])
	add_child(folk)
	add_child(run)
	for z: Array in [[L.WASH, 58.0], [L.STEPS, 58.0]]:
		for a in range(int((z[0] as Vector2).x), int((z[0] as Vector2).y), 9):
			town.surface_zones.append([L.polar(a, 70.0), 7.0, "stone"])
	town.places.append_array([[L.polar(270.0, 74.0), 14.0, "sunreach_steps"], [L.polar(2.0, 74.0), 13.0, "sunreach_yards"], [L.polar(90.0, 72.0), 12.0, "sunreach_wash"]])


## The old wall hides most of the city from anybody standing inside it. What is lower than the line over the wall's top,
## and not to be seen through one of the three gates, goes under a node of its own that is put away while she is in there.
func _find_low() -> void:
	_low = Node3D.new()
	_low.name = "Low"
	var out: Array[Node3D] = []
	for n: Node3D in get_children():
		if not (n is WorldWash or n is Pot or n is MultiMeshInstance3D or n is StaticBody3D and n.get_script() == null):
			continue
		var box := AABB(n.position, Vector3.ZERO)
		if n is MultiMeshInstance3D:
			box = n.transform * (n as MultiMeshInstance3D).get_aabb()
		else:
			for m in n.find_children("*", "MeshInstance3D", true, false):
				var xf := Transform3D.IDENTITY
				var up: Node = m
				while up != self:
					xf = (up as Node3D).transform * xf
					up = up.get_parent()
				box = box.merge(xf * (m as MeshInstance3D).get_aabb())
		var in_view: bool = box.end.x > 0.0 and box.position.z < 9.0 and box.end.z > -9.0 or box.position.x < 9.0 and box.end.x > -9.0
		if box.end.y < 10.4 and not in_view:
			out.append(n)
	for n2 in out:
		remove_child(n2)
		_low.add_child(n2)
	add_child(_low)
	WorldProps.merge_static(_low, [], 0, -1, 64.0)


func height_at(x: float, z: float) -> float:
	return town.height_at(x, z)


func ground(a: float, r: float) -> Vector3:
	var p: Vector2 = L.polar(a, r)
	return Vector3(p.x, height_at(p.x, p.y), p.y)


## A body on the ground at a bearing, facing the fountain (turn adds to that).
func set_down(a: float, r: float, turn: float = 0.0) -> StaticBody3D:
	return B.body(self, ground(a, r), B.inward(L.polar(a, r)) + turn)


func home(id: String, a: float, r: float, turn: float, spec: Dictionary) -> StaticBody3D:
	if L.quarter(a) == "steps" and r < 90.0:
		# on the two lower terraces a house backs onto the wall behind it: nobody can fall down between the two
		r = L.edge(1 if r < 70.0 else (2 if r < 79.0 else 3), a) - L.THICK * 0.5 - float(spec.get("d", 5.0)) * 0.5 + 0.35
	var p: Vector2 = L.polar(a, r)
	var b: StaticBody3D = B.house(self, p, B.inward(p) + turn, spec)
	if id != "":
		tops[id] = b
	return b


## A way in at a house's door: into `room`, and out of it again onto the step.
func way_in(b: StaticBody3D, room: String) -> void:
	var d: Vector3 = b.get_meta("door")
	var it := Interactable.new(DOORS[room], 1.9, func() -> void:
		Sfx.play("stone", -12.0, 1.8)
		get_tree().call_group("main", "goto", room))
	it.position = d + Vector3(0, 1.0, 0.5)
	b.add_child(it)
	var out: Vector3 = b.transform * (d + Vector3(0, 0.35, 1.5))
	step_out[room] = [out, b.rotation.y]


# ---------------------------------------------------------------- the walls

## One side of the old wall with a gate knocked through it. `wall` is Town's, 1 m down; a to b is the side.
static func arch(wall: StaticBody3D, a: Vector2, b: Vector2, stone: Material) -> void:
	var far: float = a.distance_to(b)
	var mid: Vector2 = (a + b) * 0.5
	var yaw: float = atan2(b.x - a.x, b.y - a.y)
	var side: float = (far - 5.8) * 0.5
	var trim: ShaderMaterial = B.mat("trim")
	for s: float in [-1.0, 1.0]:
		var q: Vector2 = mid + (b - a).normalized() * s * (2.9 + side * 0.5)
		var size := Vector3(2.4, 10.5, side)
		B.bx(wall, size, Vector3(q.x, 5.25, q.y), stone, Vector3(0, yaw, 0), 0.05)
		WorldProps.collider(wall, size, Vector3(q.x, 5.25, q.y), Vector3(0, yaw, 0))
		for m in 2:
			var e: Vector2 = mid + (b - a).normalized() * s * (4.6 + m * 4.4)
			B.bx(wall, Vector3(2.7, 1.1, 2.2), Vector3(e.x, 11.0, e.y), stone, Vector3(0, yaw, 0), 0.05)
	var lintel := Vector3(2.4, 3.2, 6.2)
	B.bx(wall, lintel, Vector3(mid.x, 8.9, mid.y), stone, Vector3(0, yaw, 0), 0.05)
	WorldProps.collider(wall, lintel, Vector3(mid.x, 8.9, mid.y), Vector3(0, yaw, 0))
	var n := Node3D.new()                              # its z runs along the wall, its x through it
	n.position = Vector3(mid.x, 0, mid.y)
	n.rotation.y = yaw
	wall.add_child(n)
	var f := VillageHomes.Faces.new()
	var spring := 4.4
	var half := 2.95
	for k in 16:
		var t0: float = PI * k / 16.0
		var t1: float = PI * (k + 1) / 16.0
		var z0: float = -cos(t0) * half
		var z1: float = -cos(t1) * half
		var y0: float = spring + sin(t0) * half
		var y1: float = spring + sin(t1) * half
		for sx: float in [-1.0, 1.0]:
			f.poly([Vector3(sx * 1.2, y0, z0), Vector3(sx * 1.2, y1, z1), Vector3(sx * 1.2, 7.6, z1), Vector3(sx * 1.2, 7.6, z0)], Vector3(sx, 0, 0), Color.WHITE)
		f.poly([Vector3(-1.2, y0, z0), Vector3(1.2, y0, z0), Vector3(1.2, y1, z1), Vector3(-1.2, y1, z1)], Vector3(0, -sin((t0 + t1) * 0.5), cos((t0 + t1) * 0.5)), Color.WHITE)
	WorldProps.part(n, f.plain(), stone)
	for sx2: float in [-1.0, 1.0]:                     # a ring of cut stones on either face, a keystone, a sun over it
		for k2 in 15:
			var t: float = PI * (k2 + 0.5) / 15.0
			var big: float = 1.35 if k2 == 7 else 1.0
			B.bx(n, Vector3(0.36, 0.64 * big, 0.56), Vector3(sx2 * 1.22, spring + sin(t) * (half + 0.30), -cos(t) * (half + 0.30)), trim, Vector3(-(t - PI * 0.5), 0, 0), 0.012)
		for s2: float in [-1.0, 1.0]:
			for k3 in 5:
				B.bx(n, Vector3(0.34, 0.84, 0.72 if k3 % 2 == 0 else 0.5), Vector3(sx2 * 1.22, 1.35 + k3 * 0.88 - 0.6, s2 * (half + (0.36 if k3 % 2 == 0 else 0.25))), trim, Vector3.ZERO, 0.012)
		WorldProps.part(n, MeshKit.gem(8, 0.62, 0.22, 0.22, 0.06), WorldProps.mat("gold"), Vector3(sx2 * 1.28, 8.9, 0), Vector3.ONE, Vector3(0, 0, PI * 0.5))
		for k4 in 8:
			var q2: float = TAU * k4 / 8.0
			B.bx(n, Vector3(0.12, 0.5, 0.14), Vector3(sx2 * 1.24, 8.9 + cos(q2) * 0.98, sin(q2) * 0.98), WorldProps.mat("gold"), Vector3(q2, 0, 0), 0.0)


## How high the newer wall stands at a bearing.
static func wall_top(a: float) -> float:
	return L.LEVELS[3] + 3.4 if L.quarter(fposmod(a, 360.0)) == "steps" else 7.0


func _outer_wall() -> void:
	var stone := Mats.toon(Color(0.80, 0.72, 0.60), {"outline": 0.03, "tile_size": 1.6, "grain": 0.22, "grain_scale": 1.2, "moss_amount": 0.5, "shade_soft": 0.06})
	_stone = stone
	var trim: ShaderMaterial = B.mat("trim")
	var posts: Array = []
	var n := 32
	for k in n + 1:
		posts.append(232.0 + 256.0 * k / n)
	for k2 in n:
		var a0: float = posts[k2]
		var a1: float = posts[k2 + 1]
		_run_of_wall(L.polar(a0, L.OUT), L.polar(a1, L.OUT), minf(wall_top(a0 + 0.1), wall_top(a1 - 0.1)) if k2 != 9 else wall_top(a0 + 0.1), stone, trim)
	for k3 in n + 1:
		if k3 % 4 != 0 and k3 != 10:
			continue
		var p: Vector2 = L.polar(posts[k3], L.OUT + 0.4)
		var foot: float = minf(L.height(p.x * 0.97, p.y * 0.97), 0.0) - 1.0
		var tall: float = maxf(wall_top(float(posts[k3]) - 1.0), wall_top(float(posts[k3]) + 1.0)) - foot + 2.6
		var t := B.body(self, Vector3(p.x, foot, p.y), B.inward(p))
		Masonry.tower(t, Vector3.ZERO, 3.0, tall, 5.0, stone, trim, [[0.0, tall * 0.55], [0.0, tall * 0.8]], "lit", Color(0.52, 0.20, 0.13), Color(0.78, 0.36, 0.22))
	# and back to the old ring at either end
	for a: float in [L.WASH.y, L.STEPS.x]:
		for r: float in [57.0, 74.0, 91.0]:
			var y: float = 7.0 if a < 180.0 else L.height(L.polar(a + 1.5, r + 14.0).x, L.polar(a + 1.5, r + 14.0).y) + 3.4
			_run_of_wall(L.polar(a, r), L.polar(a, r + 17.0), maxf(y, 7.0), stone, trim)
	# nobody flies out over it: what looks like sky above the wall is shut (layer 3: she minds it, the camera does not)
	var lid := StaticBody3D.new()
	lid.collision_layer = 4 | EmberPlayer.WORLD_END
	lid.collision_mask = 0
	lid.set_meta("no_grab", true)
	add_child(lid)
	for k4 in n:
		_pane(lid, L.polar(posts[k4], L.OUT + 0.9), L.polar(posts[k4 + 1], L.OUT + 0.9))
	for a2: float in [L.WASH.y + 0.4, L.STEPS.x - 0.4]:
		_pane(lid, L.polar(a2, 56.0), L.polar(a2, L.OUT + 1.0))
	for k5 in 13:                                       # and over the old wall on the west side
		var b0: float = lerpf(L.WASH.y, L.STEPS.x, k5 / 13.0)
		_pane(lid, L.polar(b0, 57.6), L.polar(lerpf(L.WASH.y, L.STEPS.x, (k5 + 1) / 13.0), 57.6))


func _pane(lid: StaticBody3D, a: Vector2, b: Vector2) -> void:
	var m: Vector2 = (a + b) * 0.5
	WorldProps.collider(lid, Vector3(1.0, 60.0, a.distance_to(b) + 0.6), Vector3(m.x, 39.6, m.y), Vector3(0, atan2(b.x - a.x, b.y - a.y), 0))


func _run_of_wall(a: Vector2, b: Vector2, top: float, stone: Material, trim: Material) -> void:
	var mid: Vector2 = (a + b) * 0.5
	var lows: Array = [-1.0]
	for q: Vector2 in [a, mid, b]:
		lows.append(L.height(q.x * 0.98, q.y * 0.98) - 1.0)
	var foot: float = lows.min()
	var w := B.body(self, Vector3(mid.x, 0, mid.y), atan2(b.x - a.x, b.y - a.y) + PI * 0.5)
	var far: float = a.distance_to(b)
	var size := Vector3(far + 0.6, top - foot, 2.6)
	B.bx(w, size, Vector3(0, foot + size.y * 0.5, 0), stone, Vector3.ZERO, 0.05)
	WorldProps.collider(w, size, Vector3(0, foot + size.y * 0.5, 0))
	for s: float in [-1.0, 1.0]:
		B.bx(w, Vector3(far + 0.4, 0.3, 0.5), Vector3(0, top - 0.7, s * 1.3), trim)
	var n: int = maxi(1, int(far / 3.4))
	for k in n:
		B.bx(w, Vector3(1.9, 1.1, 2.8), Vector3(((k + 0.5) / n - 0.5) * far, top + 0.5, 0), stone, Vector3.ZERO, 0.05)
		if k % 2 == 0:
			for s2: float in [-1.0, 1.0]:
				B.bx(w, Vector3(1.0, minf(top - foot - 1.6, 6.0), 0.9), Vector3((k / float(n) - 0.42) * far, foot + minf(top - foot - 1.6, 6.0) * 0.5, s2 * 1.35), stone, Vector3.ZERO, 0.05)


# ---------------------------------------------------------------- the Steps

func _flight(a_foot: float, a_head: float, r: float, y0: float, y1: float) -> void:
	# along the foot of a terrace's wall, its open side to the lane
	var p: Vector2 = L.polar(a_foot, r)
	var q: Vector2 = L.polar(a_head, r)
	B.stairs(self, p, q, y0, y1, 2.6, 2.0, -1 if a_head > a_foot else 1)


func _steps() -> void:
	var gaps: Array = []
	# [foot, head, r, from level, to level]: two to the first terrace either side of the gate, then criss-cross
	for f: Array in [[256.0, 262.4, 62.9, 0, 1], [284.0, 277.6, 62.9, 0, 1], [276.0, 281.6, 75.4, 1, 2], [248.0, 242.4, 75.4, 1, 2], [264.0, 259.0, 88.0, 2, 3], [292.0, 297.0, 88.0, 2, 3]]:
		var r: float = L.edge(int(f[4]), float(f[1])) - L.THICK * 0.5 - 1.42
		_flight(f[0], f[1], r, L.LEVELS[f[3]], L.LEVELS[f[4]])
		var on: float = float(f[1]) + signf(float(f[1]) - float(f[0])) * rad_to_deg(1.1 / r)
		gaps.append([L.polar(on, L.edge(int(f[4]), on) - L.THICK * 0.5 + 0.25), 1.75])
	for k in [1, 2, 3]:
		B.terrace_wall(self, B.arc(L.STEPS.x + 0.5, L.STEPS.y - 0.4, 5.6 / k + 2.6, func(a: float) -> float: return L.edge(k, a)), L.LEVELS[k] + 0.04, L.LEVELS[k - 1], 1.0, gaps, "hill", k * 3)
	# the cliff over the Yards
	for c: Array in [[66.6, 78.4, 1], [78.4, 91.0, 2], [91.0, 106.8, 3]]:
		var pts: Array = []
		for i in 4:
			pts.append(L.polar(L.STEPS.y, lerpf(c[0], c[1], i / 3.0)))
		B.terrace_wall(self, pts, L.LEVELS[c[2]] + 0.05, L.YARD_Y, 1.0, [], "hill", 20 + int(c[2]))
	var red := Color(0.52, 0.20, 0.13)
	var red2 := Color(0.80, 0.38, 0.24)
	var blue := Color(0.20, 0.30, 0.42)
	var blue2 := Color(0.34, 0.48, 0.60)
	# the first terrace: flat roofs she can step onto from the lane above
	home("t1a", 236.6, 73.8, 0.05, {"w": 5.6, "h": 5.0, "wall": "honey", "door": "7a3b2a", "seed": 3, "shut": "3f6f63", "boxes": true, "frame": "trim"})
	home("t1b", 252.4, 73.8, -0.06, {"w": 5.2, "h": 5.4, "wall": "lime", "door": "2f5f86", "seed": 1, "shut": "2f5f86", "vine": true, "chimney": 2})
	home("t1c", 257.8, 73.6, 0.04, {"w": 5.0, "h": 4.4, "wall": "rose", "door": "4f7a45", "seed": 4, "boxes": true, "garden": true})
	home("t1d", 263.4, 73.9, 0.0, {"w": 5.4, "h": 5.6, "d": 4.8, "wall": "lime", "roof": "ridge", "low": red, "high": red2, "door": "b0452e", "seed": 5, "shut": "b0452e", "pitch": 0.36})
	home("t1e", 269.4, 73.8, -0.04, {"w": 5.6, "h": 4.8, "wall": "sky", "door": "d2a23a", "seed": 2, "boxes": true, "awning": Color(0.86, 0.55, 0.20)})
	home("t1f", 287.0, 73.7, 0.06, {"w": 5.4, "h": 5.2, "wall": "lime", "door": "6b3f78", "seed": 7, "shut": "6b3f78", "vine": true, "chimney": 2})
	home("t1g", 292.8, 73.8, 0.0, {"w": 5.2, "h": 4.6, "wall": "honey", "door": "2f6f63", "seed": 6, "garden": true, "frame": "trim"})
	home("t1h", 299.0, 73.6, -0.05, {"w": 5.8, "h": 5.5, "d": 4.8, "wall": "rose", "roof": "gable", "low": blue, "high": blue2, "door": "35556e", "seed": 8, "chimney": 1})
	home("t1i", 304.9, 73.7, 0.03, {"w": 4.8, "h": 4.9, "wall": "mint", "door": "a0442c", "seed": 9, "boxes": true})
	# the second
	home("t2a", 236.4, 86.2, 0.0, {"w": 5.8, "h": 4.3, "wall": "lime", "door": "a0442c", "seed": 10, "garden": true, "vine": true})
	home("t2b", 241.4, 86.0, 0.05, {"w": 5.2, "h": 4.8, "wall": "sky", "door": "f0e6cf", "seed": 11, "shut": "f0e6cf", "chimney": 2})
	home("t2c", 246.2, 86.3, -0.05, {"w": 5.0, "h": 4.5, "wall": "honey", "door": "3a5f8a", "seed": 13, "boxes": true, "frame": "trim"})
	home("t2d", 251.2, 86.1, 0.0, {"w": 5.6, "h": 4.9, "d": 4.8, "wall": "lime", "door": "4f7a45", "seed": 14, "shut": "4f7a45", "garden": false, "frame": "trim", "chimney": 2})
	home("t2e", 268.6, 86.2, 0.04, {"w": 5.4, "h": 4.4, "wall": "mint", "door": "8a4a2a", "seed": 16, "garden": true, "boxes": true})
	home("t2f", 273.5, 86.0, -0.03, {"w": 5.2, "h": 5.2, "wall": "lime", "door": "b0452e", "seed": 15, "vine": true, "chimney": 2, "shut": "b0452e"})
	home("garden", 278.4, 86.2, 0.0, {"w": 5.6, "h": 4.6, "wall": "rose", "door": "2f6f63", "seed": 18, "garden": true, "awning": Color(0.36, 0.60, 0.36)})
	home("t2h", 283.6, 86.0, 0.05, {"w": 5.4, "h": 5.4, "d": 4.8, "wall": "honey", "roof": "ridge", "low": blue, "high": blue2, "door": "6b3f78", "seed": 17, "dormer": true})
	home("t2i", 288.2, 86.2, 0.0, {"w": 4.6, "h": 4.7, "wall": "lime", "door": "35556e", "seed": 19, "boxes": true, "chimney": 1})
	home("t2j", 304.2, 86.0, 0.0, {"w": 6.0, "h": 5.0, "wall": "sky", "door": "a0442c", "seed": 20, "garden": true, "chimney": 2})
	# boards from roof to roof, where the gaps are widest
	_span("t2e", "t2f")
	_span("t2d", "t2e", 1.5)          # the long one, high over the stairs
	_span("t1b", "t1c")
	# the top: the star house, gardens, the pigeon tower
	home("t3a", 237.0, 101.5, 0.0, {"w": 6.2, "h": 3.1, "wall": "honey", "roof": "ridge", "low": red, "high": red2, "door": "3f6f63", "seed": 21, "boxes": true, "pitch": 0.6})
	home("t3b", 243.0, 101.0, 0.06, {"w": 5.6, "h": 5.6, "wall": "lime", "roof": "gable", "low": blue, "high": blue2, "door": "7a3b2a", "seed": 22, "shut": "35556e", "vine": true})
	home("t3c", 248.6, 101.4, -0.05, {"w": 5.4, "h": 3.2, "wall": "rose", "door": "d2a23a", "seed": 24, "garden": true})
	home("t3d", 287.6, 101.6, 0.0, {"w": 6.4, "h": 5.4, "wall": "lime", "roof": "ridge", "low": red, "high": red2, "door": "2f5f86", "seed": 25, "shut": "2f5f86", "dormer": true, "vine": true})
	_star_house()
	_pigeon_tower()
	_lawn(262.0, 100.0, 5.0)
	_lawn(279.0, 99.0, 4.6)
	_lawn(295.0, 96.5, 3.2)
	_fig(262.5, 101.0, 1.7)
	_fig(279.6, 101.5, 1.3)
	_fig(295.5, 103.0, 1.2)
	_fig(272.4, 71.0, 0.9)
	_fig(291.5, 82.0, 0.8)
	_wall_fountain(270.0)
	for a: float in [255.0, 285.5, 304.8, 274.8]:
		var bp: Vector2 = L.polar(a, 94.4)
		WorldProps.bench(self, bp.x, bp.y, B.inward(bp))
	for l: Array in [[250.0, 60.0], [266.8, 58.8], [273.2, 58.8], [290.0, 60.0], [306.0, 60.4], [240.0, 60.4], [240.0, 68.8], [255.0, 68.6], [267.4, 68.6], [283.8, 68.4], [296.0, 68.6], [238.8, 81.3], [248.6, 81.2], [266.0, 81.2], [281.0, 81.0], [294.0, 81.2], [303.0, 81.2], [246.0, 94.0], [267.0, 93.8], [283.0, 94.0], [300.0, 94.0]]:
		# up on the terraces they stand along the parapet, out of the way
		var tier: int = 0 if l[1] < 66.0 else (1 if l[1] < 78.0 else (2 if l[1] < 90.0 else 3))
		var post := set_down(l[0], l[1] if tier == 0 else L.edge(tier, l[0]) - 0.75)
		post.position.y = L.LEVELS[tier]
		B.lamp(town, post, Vector3.ZERO, 2.5)
	for pt: Array in [[245.5, 68.9], [245.9, 69.3], [274.4, 71.4], [309.0, 71.5], [261.5, 81.4], [307.0, 82.0], [252.9, 101.5], [253.3, 102.2]]:
		_pot(pt[0], pt[1])
	for wl: Array in [[245.0, 98.0, 251.0, 98.2]]:
		WorldProps.laundry(self, L.polar(wl[0], wl[1]), L.polar(wl[2], wl[3]))
	for cr: Array in [[245.2, 74.0], [308.2, 73.0]]:
		var q: Vector2 = L.polar(cr[0], cr[1])
		WorldProps.crates(self, q.x, q.y, 3)
	_sign(266.0, 60.6, "THE STEPS\n\nThe stairs on both sides go up to the three terraces.\nThe star house is at the very top.\nPlease keep the stairs clear.")


## Boards laid from one flat roof to the next.
func _span(one: String, two: String, z: float = 0.6) -> void:
	var a: StaticBody3D = tops[one]
	var b: StaticBody3D = tops[two]
	var pa: Vector3 = a.transform * Vector3(0, float(a.get_meta("roof")) + 0.36, z)
	var pb: Vector3 = b.transform * Vector3(0, float(b.get_meta("roof")) + 0.36, z)
	var way: Vector3 = (pb - pa).normalized()
	var long: bool = pa.distance_to(pb) > 12.0
	if long:
		high_bridge = [pa, pb]
	B.planks(self, pa + way * 1.9, pb - way * 1.9, 1.3 if long else 0.9, long, long)
	get_child(-1).set_meta("roof", pa.y)


func _pot(a: float, r: float) -> void:
	var pot := Pot.new()
	pot.position = ground(a, r)
	add_child(pot)


func _sign(a: float, r: float, text: String) -> void:
	var s := set_down(a, r)
	WorldProps.part(s, MeshKit.column([[-0.2, 0.08, 0.08], [1.6, 0.055, 0.055]], 8), WorldProps.mat("wood"))
	B.bx(s, Vector3(1.25, 0.62, 0.08), Vector3(0, 1.4, 0.06), WorldProps.mat("pale_wood"), Vector3(0, 0, 0.03))
	for y: float in [1.55, 1.4, 1.25]:
		B.bx(s, Vector3(0.8 + 0.1 * sin(y * 9.0), 0.05, 0.02), Vector3(0, y, 0.11), WorldProps.mat("dark_wood"), Vector3(0, 0, 0.03), 0.0)
	WorldProps.cyl(s, 0.14, 1.7)
	WorldProps.plaque(s, Vector3(0, 1.0, 0.4), "Read the sign", text)


func _lawn(a: float, r: float, rad: float) -> void:
	var at: Vector3 = ground(a, r)
	var edge_ := B.body(self, at)
	# a kerb of little stones, and grass inside it
	var n: int = int(TAU * rad / 0.62)
	for k in n:
		var q: float = TAU * k / n
		var rr: float = rad * (1.0 + 0.05 * sin(q * 3.0 + a))
		B.bx(edge_, Vector3(0.5, 0.26, 0.24), Vector3(cos(q) * rr, 0.02, sin(q) * rr), B.mat("trim"), Vector3(0, -q + PI * 0.5 + 0.1 * sin(k * 2.0), 0))
	WorldProps.part(edge_, MeshKit.column([[-0.1, rad, rad], [0.05, rad * 0.99, rad * 0.99], [0.07, rad * 0.9, rad * 0.9]], 26), Mats.toon(Color(0.40, 0.55, 0.20), {"color2": Color(0.32, 0.47, 0.16), "gradient": 1.0, "outline": 0.0, "rim": 0.0, "grain": 0.4, "grain_scale": 0.9}))
	var rng := RandomNumberGenerator.new()
	rng.seed = int(a * 10.0)
	var xf: Array[Transform3D] = []
	for i in int(rad * rad * 24.0):
		var q2: float = rng.randf() * TAU
		var d: float = sqrt(rng.randf()) * rad * 0.95
		xf.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.6, 1.2)), Vector3(cos(q2) * d, 0.05, sin(q2) * d)))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = MeshKit.grass_clump()
	mm.instance_count = xf.size()
	for i2 in xf.size():
		mm.set_instance_transform(i2, xf[i2])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = town._grass_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = at
	mi.visibility_range_end = 60.0
	mi.add_to_group("grass")
	Settings.thin(mi)
	add_child(mi)


## A broad old tree of the kind that likes walls: a crooked trunk and a wide crown.
func _fig(a: float, r: float, s: float) -> void:
	var t := set_down(a, r, a)
	var wood := Mats.toon(Color(0.46, 0.36, 0.28), {"kind": "wood", "outline": 0.02, "grain": 0.35, "grain_scale": 4.0})
	var top := Vector3(0.5, 2.7, 0.2) * s
	WorldProps.part(t, MeshKit.tube(MeshKit.bezier(Vector3(0, -0.5, 0), Vector3(-0.35, 1.0, 0.1) * s, Vector3(0.5, 1.6, -0.1) * s, top, 7), [0.42 * s, 0.34 * s, 0.29 * s, 0.26 * s, 0.24 * s, 0.22 * s, 0.2 * s, 0.17 * s], 9), wood)
	Outdoor.trunk_collider(t, top, 0.3 * s)
	var leaves: Array = []
	for k in 6:
		var q: float = TAU * k / 6.0 + a
		var out: Vector3 = Vector3(cos(q) * 1.45, 0.25 * sin(k * 2.2), sin(q) * 1.45) * s if k < 5 else Vector3(0, 0.7 * s, 0)
		WorldProps.part(t, MeshKit.tube(PackedVector3Array([top - Vector3(0, 0.3 * s, 0), top + out * 0.8]), [0.12 * s, 0.05 * s], 6), wood)
		leaves.append(top + out)
	for k2 in leaves.size():
		var rr: float = (1.15 + 0.2 * sin(k2 * 1.9)) * s
		WorldProps.part(t, Foliage.clump(140 + k2 % 3, Foliage.LOBED, 0.27, 190, 0.22, 1.5, 0.3), B.mat("leaf"), leaves[k2] + Vector3(0, 0.25 * s, 0), Vector3(rr, rr * 0.72, rr), Vector3(0, k2 * 1.1, 0))
		Outdoor.leaf_collider(t, leaves[k2], rr * 0.9)


## Water out of a lion's mouth into a basin, at the foot of the first wall where the gate lets her in.
func _wall_fountain(a: float) -> void:
	var r: float = L.edge(1, a) - L.THICK * 0.5
	var f := set_down(a, r, 0.0)
	f.position.y = 0.0
	B.bx(f, Vector3(3.6, 3.2, 0.5), Vector3(0, 1.5, 0.15), B.mat("trim"))
	for k in 9:
		var t: float = PI * k / 8.0
		B.bx(f, Vector3(0.42, 0.5, 0.62), Vector3(-cos(t) * 1.5, 2.0 + sin(t) * 1.1, 0.24), B.mat("hill"), Vector3(0, 0, -(t - PI * 0.5)))
	var basin := MeshKit.column([[0.0, 1.5, 0.9], [0.6, 1.55, 0.95], [0.72, 1.65, 1.05], [0.72, 1.4, 0.82], [0.5, 1.35, 0.78]], 24, true, false)
	WorldProps.part(f, basin, B.mat("trim"), Vector3(0, 0, 1.0))
	WorldProps.collider(f, Vector3(3.0, 0.75, 1.9), Vector3(0, 0.37, 1.0))
	WorldProps.part(f, MeshKit.blob(33, 0.22, 2.0), WorldProps.mat("gold"), Vector3(0, 2.0, 0.5), Vector3(0.34, 0.36, 0.26))
	var water := StandardMaterial3D.new()
	water.albedo_color = Color(0.45, 0.78, 0.90, 0.75)
	water.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	water.emission_enabled = true
	water.emission = Color(0.08, 0.22, 0.28)
	WorldProps.part(f, MeshKit.column([[0.0, 1.42, 0.84], [0.02, 1.42, 0.84]], 24), water, Vector3(0, 0.72, 1.0))
	WorldProps.part(f, MeshKit.tube(PackedVector3Array([Vector3(0, 1.92, 0.7), Vector3(0, 1.75, 0.95), Vector3(0, 1.3, 1.08), Vector3(0, 0.62, 1.12)]), [0.06, 0.06, 0.07, 0.1], 8), water)


func _star_house() -> void:
	var a := 271.0
	var s := set_down(a, 100.0)
	var white: ShaderMaterial = B.mat("lime")
	var trim: ShaderMaterial = B.mat("trim")
	WorldProps.part(s, MeshKit.column([[-1.0, 4.5, 4.5], [0.5, 4.4, 4.4], [0.7, 4.0, 4.0], [6.6, 3.8, 3.8], [6.8, 4.2, 4.2], [7.1, 4.2, 4.2]], 28), white)
	WorldProps.cyl(s, 4.1, 8.1, Vector3(0, -1.0, 0))
	for y: float in [0.62, 3.5, 6.95]:
		WorldProps.part(s, MeshKit.ring(4.06 if y < 6.0 else 4.24, 4.06 if y < 6.0 else 4.24, Vector2(0.12, 0.14), 32), trim, Vector3(0, y, 0))
	# the dome: ribs, a slit, and the glass looking out of it
	var dome: Array = []
	for k in 9:
		var t: float = PI * 0.5 * k / 8.0
		dome.append([7.1 + sin(t) * 3.6, cos(t) * 3.8 + 0.02, cos(t) * 3.8 + 0.02])
	WorldProps.part(s, MeshKit.column(dome, 28), B.mat("copper"))
	var ball := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 3.75
	ball.shape = sph
	ball.position.y = 7.0
	s.add_child(ball)
	for k2 in 12:
		var q: float = TAU * k2 / 12.0
		var rib := PackedVector3Array()
		var fat: Array = []
		for j in 8:
			var t2: float = PI * 0.5 * j / 7.5
			rib.append(Vector3(cos(q) * cos(t2) * 3.86, 7.1 + sin(t2) * 3.66, sin(q) * cos(t2) * 3.86))
			fat.append(0.07)
		WorldProps.part(s, MeshKit.tube(rib, fat, 5), WorldProps.mat("gold"))
	WorldProps.part(s, MeshKit.gem(6, 0.5, 1.2, 0.8, 0.1), WorldProps.mat("gold"), Vector3(0, 11.2, 0), Vector3.ONE * 0.6)
	var glass := Node3D.new()
	glass.position = Vector3(0, 8.6, 0)
	glass.rotation = Vector3(-0.75, 0.5, 0)
	s.add_child(glass)
	B.bx(glass, Vector3(1.5, 0.3, 2.6), Vector3(0, 0.1, 2.3), Masonry.mat("dark"))
	WorldProps.part(glass, MeshKit.column([[0.0, 0.42, 0.42], [2.2, 0.42, 0.42], [2.25, 0.55, 0.55], [4.6, 0.55, 0.55], [4.65, 0.64, 0.64], [5.0, 0.64, 0.64]], 18), WorldProps.mat("gold"), Vector3(0, 0, 1.0), Vector3.ONE, Vector3(PI * 0.5, 0, 0))
	WorldProps.part(glass, MeshKit.column([[0.0, 0.52, 0.52], [0.02, 0.5, 0.5]], 18), Masonry.mat("lit_blue"), Vector3(0, 0, 6.0), Vector3.ONE, Vector3(PI * 0.5, 0, 0))
	for k3 in 7:
		var q2: float = -1.9 + k3 * 0.63
		if absf(q2) < 0.3:
			continue
		var o := Vector3(sin(q2), 0, cos(q2))
		B.window(s, o * 3.95 + Vector3(0, 2.0, 0), 0.8, 1.2, trim, "", false, q2)
		B.window(s, o * 3.86 + Vector3(0, 5.0, 0), 0.6, 0.9, trim, "", false, q2)
	# a porch
	B.bx(s, Vector3(2.4, 3.2, 1.6), Vector3(0, 1.4, 4.2), white)
	WorldProps.collider(s, Vector3(2.4, 3.2, 1.6), Vector3(0, 1.4, 4.2))
	B.bx(s, Vector3(1.6, 0.14, 2.3), Vector3(-0.72, 3.3, 4.25), B.mat("copper"), Vector3(0, 0, 0.55))
	B.bx(s, Vector3(1.6, 0.14, 2.3), Vector3(0.72, 3.3, 4.25), B.mat("copper"), Vector3(0, 0, -0.55))
	B.door(s, Vector3(0, 0, 5.02), "28456b", trim)
	for sx: float in [-1.0, 1.0]:
		B.lamp(town, s, Vector3(sx * 1.0, 1.95, 5.5))
	s.set_meta("door", Vector3(0, 0, 5.02))
	way_in(s, "sr_star")
	Masonry.ivy(s, Vector3(-2.6, 0.2, 3.15), -0.69, 2.6, 5.0, 71, 220)
	WorldProps.plaque(s, Vector3(1.5, 1.2, 5.3), "Read the plate", "THE STAR HOUSE\n\nVisitors are welcome after sunset. Isolde works at night and sleeps in the day, so please be quiet.")


## Three stages, each a little higher than she can jump: she has to catch the edge and pull herself up.
func _pigeon_tower() -> void:
	var t := set_down(PIGEON.x, PIGEON.y)
	var stone: ShaderMaterial = B.mat("hill")
	var trim: ShaderMaterial = B.mat("trim")
	var y := -1.0
	for s: Array in [[5.4, 1.62], [3.9, 3.24], [2.7, 4.86]]:
		var w: float = s[0]
		var top: float = s[1]
		B.bx(t, Vector3(w, top - y, w), Vector3(0, (top + y) * 0.5, 0), stone, Vector3.ZERO, 0.04)
		WorldProps.collider(t, Vector3(w, top - y, w), Vector3(0, (top + y) * 0.5, 0))
		B.bx(t, Vector3(w + 0.14, 0.16, w + 0.14), Vector3(0, top - 0.09, 0), trim)
		for side in 4:
			var o := Basis(Vector3.UP, side * PI * 0.5)
			for k in int(w / 0.8):
				var x: float = ((k + 0.5) / int(w / 0.8) - 0.5) * (w - 0.5)
				WorldProps.part(t, WorldProps.mesh("sr_hole", func() -> Mesh: return MeshKit.column([[0.0, 0.17, 0.17], [0.03, 0.17, 0.17]], 10)), Masonry.mat("dark"), o * Vector3(x, top - 0.62, w * 0.5 + 0.015), Vector3.ONE, (o * Basis(Vector3.RIGHT, PI * 0.5)).get_euler())
				B.bx(t, Vector3(0.42, 0.07, 0.16), o * Vector3(x, top - 0.84, w * 0.5 + 0.06), trim, Vector3(0, side * PI * 0.5, 0))
		y = top - 0.3
	# four posts and a hat of copper over whoever is up there
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			B.bx(t, Vector3(0.16, 2.3, 0.16), Vector3(sx * 1.15, 5.95, sz * 1.15), WorldProps.mat("dark_wood"))
	WorldProps.part(t, MeshKit.column([[7.0, 2.25, 2.25], [7.25, 1.9, 1.9], [8.6, 0.12, 0.12]], 14), B.mat("copper"))
	WorldProps.part(t, MeshKit.gem(6, 0.5, 1.0, 0.8, 0.1), WorldProps.mat("gold"), Vector3(0, 8.8, 0), Vector3.ONE * 0.4)


# ---------------------------------------------------------------- the Yards

func _yards() -> void:
	# the lip of the quarry: a cart ramp straight in from the gate, steps at either end
	var gaps: Array = [[L.polar(0.0, L.yard_edge(0.0) + 1.4), 2.6]]
	for f: Array in [[326.0, 320.6], [36.0, 41.4]]:
		var r: float = L.yard_edge(float(f[1])) + L.THICK * 0.5 + 1.42
		B.stairs(self, L.polar(f[0], r), L.polar(f[1], r), L.YARD_Y, 0.0, 2.6, 2.0, 1 if f[1] > f[0] else -1)
		var on: float = float(f[1]) + signf(float(f[1]) - float(f[0])) * rad_to_deg(1.1 / r)
		gaps.append([L.polar(on, L.yard_edge(on) + L.THICK * 0.5 - 0.25), 1.75])
	B.terrace_wall(self, B.arc(-49.6, 49.6, 6.0, func(a: float) -> float: return L.yard_edge(a)), 0.04, L.YARD_Y, -1.0, gaps, "quay", 5)
	_ramp()
	var pts: Array = []
	for i in 7:
		pts.append(L.polar(50.0, lerpf(68.0, 106.8, i / 6.0)))
	B.terrace_wall(self, pts, 0.05, L.YARD_Y, -1.0, [], "quay", 9)
	_foundry()
	_kiln()
	_water_tower()
	_crane()
	_cooper()
	var soot := Color(0.22, 0.20, 0.24)
	var soot2 := Color(0.36, 0.34, 0.38)
	var rust := Color(0.42, 0.18, 0.12)
	var rust2 := Color(0.64, 0.30, 0.20)
	home("y1", 316.0, 88.0, 0.5, {"w": 7.0, "d": 6.0, "h": 6.0, "wall": "brick", "roof": "gable", "low": soot, "high": soot2, "door": "6e2f22", "seed": 31, "hoist": true, "frame": "trim", "pitch": 0.5})
	home("y2", 316.5, 99.5, 0.3, {"w": 6.0, "d": 6.5, "h": 5.6, "wall": "soot", "roof": "ridge", "low": rust, "high": rust2, "door": "35556e", "seed": 32, "chimney": 2})
	home("y3", 342.5, 100.5, -0.1, {"w": 8.0, "d": 6.0, "h": 5.8, "wall": "brick", "roof": "gable", "low": rust, "high": rust2, "door": "3f5f3a", "seed": 34, "hoist": true, "pitch": 0.5, "frame": "trim"})
	home("y4", 34.5, 99.5, -0.3, {"w": 6.4, "d": 6.0, "h": 5.4, "wall": "brick", "roof": "ridge", "low": soot, "high": soot2, "door": "8a4a2a", "seed": 35, "dormer": true, "frame": "trim"})
	home("y5", 42.6, 92.0, -0.5, {"w": 5.6, "d": 5.6, "h": 6.2, "wall": "soot", "roof": "gable", "low": rust, "high": rust2, "door": "a0442c", "seed": 37, "chimney": 2, "pitch": 0.6})
	home("y6", 43.0, 102.0, -0.2, {"w": 6.0, "d": 5.6, "h": 3.4, "wall": "brick", "roof": "ridge", "low": rust, "high": rust2, "door": "2f5f86", "seed": 38})
	# timber, stone and sand lying about in heaps
	for t: Array in [[25.0, 82.0, 0.4], [28.0, 85.0, 0.7], [334.0, 100.0, 1.2]]:
		_timber(t[0], t[1], t[2])
	for s: Array in [[13.0, 101.0, 5], [331.0, 77.5, 4], [47.0, 82.0, 4]]:
		_blocks(s[0], s[1], s[2])
	for h: Array in [[8.0, 79.0, 1.5, "d8c08a"], [14.6, 82.0, 1.2, "8a8078"], [30.0, 92.5, 1.6, "4a4040"]]:
		var b := set_down(h[0], h[1])
		WorldProps.part(b, MeshKit.blob(51, 0.10, 1.6, 0.62), B.mat(str(h[3])), Vector3(0, 0.1, 0), Vector3(h[2], float(h[2]) * 0.62, h[2]))
		Outdoor.dome_collider(b, float(h[2]) * 0.95, float(h[2]) * 0.68)
	for l: Array in [[320.0, 64.0], [345.0, 63.4], [15.0, 63.4], [40.0, 64.0], [322.0, 82.0], [336.0, 92.0], [354.0, 86.4], [8.0, 88.0], [24.0, 77.0], [38.0, 86.0], [356.0, 72.0], [4.5, 72.0]]:
		B.lamp(town, set_down(l[0], l[1]), Vector3.ZERO, 2.6)
	for q: Array in [[322.0, 60.4], [350.0, 80.0], [30.0, 75.0], [12.0, 92.0]]:
		var p: Vector2 = L.polar(q[0], q[1])
		WorldProps.barrel(self, p.x, p.y)
		WorldProps.crates(self, p.x + 1.2, p.y + 0.3, 3)
	var cp: Vector2 = L.polar(347.0, 75.5)
	WorldProps.cart(self, cp.x, cp.y, 0.7)
	cp = L.polar(20.0, 63.0)
	WorldProps.cart(self, cp.x, cp.y, 2.0, false)
	for pt: Array in [[318.0, 74.5], [318.6, 75.2], [37.0, 95.0], [345.5, 95.0]]:
		_pot(pt[0], pt[1])
	_yard_walls()
	_shrubs()
	_fig(334.0, 61.8, 0.8)
	_fig(28.0, 62.0, 0.9)
	_sign(8.0, 60.5, "THE YARDS\n\nMind the carts on the ramp.\nBell foundry, glass kiln and cooperage are straight down.\nThe stairs at both ends are for people on foot.")


## Low brick walls that part one trade's ground from the next, stacks of brick, a potter's racks, a mason's shelter.
func _yard_walls() -> void:
	for w: Array in [[331.4, 86.0, 331.4, 104.6], [346.8, 93.0, 346.8, 104.6], [7.4, 90.5, 7.4, 104.6], [30.6, 88.0, 38.6, 88.4], [313.0, 82.0, 322.0, 82.6]]:
		var a: Vector2 = L.polar(w[0], w[1])
		var b: Vector2 = L.polar(w[2], w[3])
		var n: int = int(a.distance_to(b) / 2.4)
		var yaw: float = atan2(-(b.y - a.y), b.x - a.x)
		for k in n:
			var q: Vector2 = a.lerp(b, (k + 0.5) / n)
			var s := B.body(self, Vector3(q.x, height_at(q.x, q.y), q.y), yaw)
			var far: float = a.distance_to(b) / n
			B.bx(s, Vector3(far + 0.04, 2.1, 0.42), Vector3(0, 0.45, 0), B.mat("brick"), Vector3.ZERO, 0.03)
			B.bx(s, Vector3(far + 0.04, 0.14, 0.6), Vector3(0, 1.54, 0), B.mat("trim"))
			WorldProps.collider(s, Vector3(far + 0.1, 2.1, 0.5), Vector3(0, 0.55, 0))
			if k == 0 or k == n - 1:
				var x: float = far * 0.5 * (-1.0 if k == 0 else 1.0)
				B.bx(s, Vector3(0.7, 2.6, 0.7), Vector3(x, 0.7, 0), B.mat("brick"), Vector3.ZERO, 0.03)
				WorldProps.part(s, MeshKit.column([[1.98, 0.44, 0.44], [2.1, 0.46, 0.46], [2.5, 0.05, 0.05]], 4), B.mat("trim"), Vector3(x, 0, 0), Vector3.ONE, Vector3(0, PI * 0.25, 0))
	for p: Array in [[326.6, 96.5, 0.2], [325.0, 98.8, 0.5], [3.6, 95.0, 0.1], [46.0, 97.0, 0.4]]:       # bricks, dried and stacked
		var st := set_down(p[0], p[1], p[2])
		for y in 5:
			B.bx(st, Vector3(2.0 - 0.12 * y, 0.3, 1.0 - 0.06 * y), Vector3(0.03 * sin(y * 2.0), 0.15 + y * 0.3, 0), B.mat("brick"), Vector3(0, 0.03 * sin(y * 3.0), 0), 0.03)
		WorldProps.collider(st, Vector3(1.9, 1.5, 0.95), Vector3(0, 0.75, 0))
	# the mason's shelter: a cloth on poles over a bench and a half-cut lion
	var m := set_down(12.0, 86.0, 0.3)
	for sx: float in [-1.8, 1.8]:
		for sz: float in [-1.3, 1.3]:
			WorldProps.part(m, MeshKit.column([[-0.3, 0.09, 0.09], [2.7 if sz < 0.0 else 2.3, 0.07, 0.07]], 7), WorldProps.mat("wood"), Vector3(sx, 0, sz))
			WorldProps.cyl(m, 0.1, 2.4, Vector3(sx, 0, sz))
	WorldProps.part(m, MeshKit.tube(PackedVector3Array([Vector3(0, 2.78, -1.6), Vector3(0, 2.42, 0), Vector3(0, 2.3, 1.7)]), [Vector2(2.1, 0.03), Vector2(2.14, 0.03), Vector2(2.18, 0.03)], 8, Vector3.RIGHT), WorldProps.cloth(Color(0.78, 0.66, 0.44), Color(0.90, 0.84, 0.70)))
	B.bx(m, Vector3(1.5, 0.75, 0.9), Vector3(-0.3, 0.36, -0.3), B.mat("hill"), Vector3(0, 0.1, 0), 0.05)
	WorldProps.collider(m, Vector3(1.5, 0.75, 0.9), Vector3(-0.3, 0.36, -0.3))
	WorldProps.part(m, MeshKit.blob(33, 0.22, 2.0), B.mat("trim"), Vector3(-0.3, 1.1, -0.3), Vector3(0.42, 0.46, 0.36))
	WorldProps.part(m, MeshKit.blob(34, 0.3, 2.4), B.mat("trim"), Vector3(-0.3, 1.05, -0.45), Vector3(0.58, 0.56, 0.3))
	B.bx(m, Vector3(0.3, 0.14, 0.16), Vector3(0.95, 0.07, 0.4), WorldProps.mat("iron"))
	# potter's racks
	# (the sword breaks every jug by itself, and a rack with what is left on it in two blows)
	for r: Array in [[38.4, 76.0, 0.2], [34.0, 76.6, -0.1]]:
		var k2 := Breakable.stand(self, ground(r[0], r[1]), B.inward(L.polar(r[0], r[1])) + float(r[2]), "rack", Vector3(2.8, 1.4, 0.6))
		k2.finds = false
		for y2: float in [0.4, 1.05]:
			B.bx(k2, Vector3(2.8, 0.08, 0.6), Vector3(0, y2, 0), WorldProps.mat("pale_wood"))
			for i in 6:
				var sc: float = 1.0 + 0.2 * sin(i * 1.7)
				var jug := Breakable.stand(self, k2.transform * Vector3(-1.15 + i * 0.46, y2 + 0.04, 0.05 * sin(i * 2.0)), i * 1.9, "pot", Vector3(0.30, 0.34, 0.30) * sc)
				WorldProps.part(jug, WorldProps.mesh("jug", func() -> Mesh: return MeshKit.column([[0.0, 0.08, 0.08], [0.14, 0.15, 0.15], [0.26, 0.09, 0.09], [0.34, 0.11, 0.11]], 10)), B.mat("pot") if (i + int(y2)) % 3 > 0 else B.mat("3f6fa0"), Vector3.ZERO, Vector3.ONE * sc)
				WorldProps.cyl(jug, 0.14 * sc, 0.34 * sc)
		for sx2: float in [-1.3, 1.3]:
			B.bx(k2, Vector3(0.1, 1.4, 0.55), Vector3(sx2, 0.7, 0), WorldProps.mat("wood"))
		WorldProps.collider(k2, Vector3(2.8, 0.08, 0.6), Vector3(0, 0.4, 0))
		WorldProps.collider(k2, Vector3(2.8, 0.08, 0.6), Vector3(0, 1.05, 0))
		for sx3: float in [-1.3, 1.3]:
			WorldProps.collider(k2, Vector3(0.1, 1.4, 0.55), Vector3(sx3, 0.7, 0))


## Bushes and weeds wherever a wall meets the ground and nobody walks.
func _shrubs() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var a: float = 233.0
	while a < 487.0:
		a += rng.randf_range(2.6, 5.4)
		var q: String = L.quarter(fposmod(a, 360.0))
		if q == "wash" and absf(L.canal_off(fposmod(a, 360.0), 104.5)) < 8.0:
			continue
		_shrub(a, rng.randf_range(104.6, 105.6), rng.randf_range(0.45, 0.95), rng.randi())
	for b: float in [246.0, 251.0, 294.0, 301.0, 307.0, 314.0, 322.0, 331.0, 342.0, 349.0, 12.0, 19.0, 31.0, 38.0, 45.0, 106.0, 109.0, 121.6, 126.0, 54.0]:
		_shrub(b, 58.7, rng.randf_range(0.4, 0.8), rng.randi())
	for c: float in [314.0, 329.0, 340.0, 350.0, 9.0, 18.0, 27.0, 46.0]:
		_shrub(c, L.yard_edge(c) + 2.6, rng.randf_range(0.4, 0.75), rng.randi())


func _shrub(a: float, r: float, s: float, n: int) -> void:
	var b: StaticBody3D = Bush.new(B.mat("leaf"), 0.5 if s < 0.75 else 0.9)
	b.position = ground(a, r)
	b.rotation.y = B.inward(L.polar(a, r)) + float(n % 7)
	add_child(b)
	WorldProps.part(b, Foliage.clump(160 + n % 3, Foliage.BROAD, 0.30, 130, 0.32, 2.0, 0.5), B.mat("leaf"), Vector3(0, s * 0.3, 0), Vector3(s * 1.25, s * 0.95, s))
	if n % 2 == 0:
		WorldProps.part(b, Foliage.clump(160 + (n + 1) % 3, Foliage.BROAD, 0.30, 130, 0.32, 2.0, 0.5), B.mat("leaf"), Vector3(s * 1.0, s * 0.15, s * 0.3), Vector3(s * 0.7, s * 0.6, s * 0.65))
	for k in n % 4:
		WorldProps.part(b, B._bloom(), B.mat(["f2c23a", "f4efe2", "d8402c", "8a5cc0"][n % 4]), Vector3(sin(k * 2.0 + n) * s * 0.7, s * 1.0, cos(k * 2.0 + n) * s * 0.6), Vector3.ONE * 0.08)
	Outdoor.dome_collider(b, s * 1.0, s * 0.95)


func _ramp() -> void:
	var r0: float = L.yard_edge(0.0) + L.THICK * 0.5 - 0.1
	var far := 9.0
	var b := B.body(self, Vector3(r0, 0, 0), PI * 0.5)
	var hw := 2.1
	Masonry.hull(b, PackedVector3Array([Vector3(-hw, 0.04, 0.25), Vector3(hw, 0.04, 0.25), Vector3(-hw, 0.04, -0.4), Vector3(hw, 0.04, -0.4), Vector3(-hw, L.YARD_Y - 0.6, -0.4), Vector3(hw, L.YARD_Y - 0.6, -0.4), Vector3(-hw, L.YARD_Y - 0.04, far), Vector3(hw, L.YARD_Y - 0.04, far), Vector3(-hw, L.YARD_Y - 0.6, far), Vector3(hw, L.YARD_Y - 0.6, far)]), Vector3.ZERO)
	var slope: float = atan2(-L.YARD_Y, far)
	for k in 18:
		var f: float = (k + 0.5) / 18.0
		B.bx(b, Vector3(hw * 2.0, 0.9, far / 18.0 + 0.02), Vector3(0, lerpf(0.02, L.YARD_Y, f) - 0.44, far * f), B.mat("step"), Vector3(slope, 0, 0), 0.015)
	for sx: float in [-1.0, 1.0]:
		for k2 in 7:
			var f2: float = k2 / 6.0
			var y: float = lerpf(0.0, L.YARD_Y, f2)
			B.bx(b, Vector3(0.42, y - L.YARD_Y + 1.1, far / 6.0), Vector3(sx * (hw + 0.2), (y + L.YARD_Y) * 0.5 + 0.2, far * f2), B.mat("quay"))
			B.bx(b, Vector3(0.54, 0.14, far / 6.0 + 0.04), Vector3(sx * (hw + 0.2), y + 0.78, far * f2), B.mat("trim"))
			WorldProps.collider(b, Vector3(0.42, y - L.YARD_Y + 1.2, far / 6.0), Vector3(sx * (hw + 0.2), (y + L.YARD_Y) * 0.5 + 0.2, far * f2))


## The bell foundry: a long hall of brick, a stack higher than the walls, and what it has made standing about outside.
func _foundry() -> void:
	var b := home("foundry", 353.5, 97.5, 0.0, {"w": 11.0, "d": 8.0, "h": 6.4, "wall": "brick", "roof": "gable", "low": Color(0.22, 0.20, 0.24), "high": Color(0.36, 0.34, 0.38), "door": "4a2a1c", "door_x": 2.6, "seed": 40, "chimney": 0, "pitch": 0.42, "frame": "trim", "side": false})
	way_in(b, "sr_foundry")
	# the great doors where a bell comes out, a glow under them
	B.bx(b, Vector3(3.6, 3.6, 0.2), Vector3(-1.9, 1.8, 4.05), WorldProps.mat("dark_wood"))
	for x: float in [-3.4, -2.6, -1.9, -1.2, -0.4]:
		B.bx(b, Vector3(0.1, 3.4, 0.08), Vector3(x, 1.8, 4.18), WorldProps.mat("wood"))
	for y: float in [0.8, 2.8]:
		B.bx(b, Vector3(3.5, 0.16, 0.08), Vector3(-1.9, y, 4.2), WorldProps.mat("iron"))
	B.bx(b, Vector3(3.5, 0.1, 0.1), Vector3(-1.9, 0.06, 4.16), B.mat("pane"), Vector3.ZERO, 0.0)
	B.bx(b, Vector3(4.2, 0.4, 0.5), Vector3(-1.9, 3.8, 4.1), B.mat("trim"))
	var st := set_down(1.6, 103.4)
	WorldProps.part(st, MeshKit.column([[-1.0, 1.7, 1.7], [0.8, 1.6, 1.6], [1.0, 1.3, 1.3], [15.5, 0.85, 0.85], [15.7, 1.05, 1.05], [16.3, 1.05, 1.05], [16.4, 0.7, 0.7]], 16), B.mat("brick"))
	for y2: float in [4.0, 8.0, 12.0]:
		WorldProps.part(st, MeshKit.ring(1.34 - y2 * 0.031, 1.34 - y2 * 0.031, Vector2(0.06, 0.12), 18), WorldProps.mat("iron"), Vector3(0, y2, 0))
	WorldProps.cyl(st, 1.3, 16.3)
	PyreKit.smoke(st, Vector3(0, 16.6, 0), 2.4, Color(0.55, 0.50, 0.50, 0.34), 1.3, 10, 7.0)
	# bells: one hung to be tried, two on the ground
	var hang := set_down(359.0, 88.0, 0.3)
	for sx: float in [-1.0, 1.0]:
		B.bx(hang, Vector3(0.28, 3.4, 0.28), Vector3(sx * 1.5, 1.6, 0), WorldProps.mat("dark_wood"))
		WorldProps.collider(hang, Vector3(0.3, 3.4, 0.3), Vector3(sx * 1.5, 1.6, 0))
		B.bx(hang, Vector3(0.18, 1.5, 0.18), Vector3(sx * 1.15, 2.8, 0), WorldProps.mat("wood"), Vector3(0, 0, sx * 0.8))
	B.bx(hang, Vector3(3.8, 0.32, 0.36), Vector3(0, 3.35, 0), WorldProps.mat("dark_wood"))
	var bell := WorldSway.new()
	bell.position = Vector3(0, 3.2, 0)
	bell.amount = 0.04
	bell.rate = 0.8
	hang.add_child(bell)
	WorldProps.part(bell, _bell_mesh(), WorldProps.mat("gold"), Vector3.ZERO, Vector3.ONE * 0.95)
	WorldProps.part(bell, WorldProps.ball(), WorldProps.mat("iron"), Vector3(0, -1.5, 0), Vector3.ONE * 0.13)
	WorldProps.collider(hang, Vector3(1.3, 1.3, 1.3), Vector3(0, 2.4, 0))
	var ring := WorldProps.plaque(hang, Vector3(0, 1.4, 0.6), "Ring the bell", func() -> String:
		Sfx.play("bell", -8.0, 1.25)
		return "You push the new bell. It rings with a clear, bright sound.", 2.6)
	ring.name = "TryBell"
	for g: Array in [[349.0, 89.4, 0.9, 0.0], [347.6, 91.0, 0.62, 0.35]]:
		var s := set_down(g[0], g[1])
		var k: float = g[2]
		WorldProps.part(s, _bell_mesh(), Mats.toon(Color(0.56, 0.42, 0.22), {"outline": 0.014, "spec": 0.4, "grain": 0.3, "grain_scale": 3.0}), Vector3(0, 1.52 * k, 0), Vector3.ONE * k)
		WorldProps.cyl(s, 0.8 * k, 1.5 * k)


static func _bell_mesh() -> Mesh:
	return WorldProps.mesh("sr_bell", func() -> Mesh: return MeshKit.column([[-1.52, 0.92, 0.92], [-1.4, 0.88, 0.88], [-1.2, 0.72, 0.72], [-0.7, 0.55, 0.55], [-0.25, 0.46, 0.46], [-0.08, 0.3, 0.3], [0.0, 0.1, 0.1]], 22))


## The glass kiln: a bottle of brick four times her height, a fire in its mouth, shelves of coloured glass.
func _kiln() -> void:
	var k := set_down(20.0, 95.0)
	WorldProps.part(k, MeshKit.column([[-1.0, 4.0, 4.0], [0.6, 3.9, 3.9], [2.6, 4.1, 4.1], [4.6, 3.5, 3.5], [6.6, 2.2, 2.2], [8.4, 1.25, 1.25], [10.6, 0.95, 0.95], [10.8, 1.15, 1.15], [11.3, 1.15, 1.15], [11.35, 0.8, 0.8]], 26), B.mat("soot"))
	for y: float in [0.7, 2.6, 4.6, 8.4]:
		var r: float = {0.7: 3.95, 2.6: 4.14, 4.6: 3.54, 8.4: 1.3}[y]
		WorldProps.part(k, MeshKit.ring(r, r, Vector2(0.06, 0.14), 28), WorldProps.mat("iron"), Vector3(0, y, 0))
	WorldProps.cyl(k, 4.05, 5.2, Vector3(0, -1.0, 0))
	WorldProps.cyl(k, 2.0, 7.0, Vector3(0, 4.0, 0))
	for m: float in [-0.55, 0.55]:
		var n := Node3D.new()
		n.rotation.y = m
		k.add_child(n)
		for j in 9:
			var t: float = PI * j / 8.0
			B.bx(n, Vector3(0.34, 0.42, 0.5), Vector3(-cos(t) * 0.75, 0.9 + sin(t) * 0.62, 3.95), B.mat("trim"), Vector3(0, 0, -(t - PI * 0.5)))
		B.bx(n, Vector3(1.3, 1.3, 0.2), Vector3(0, 0.72, 3.98), Masonry.mat("dark"))
		WorldProps.part(n, MeshKit.blob(9, 0.3, 2.0, 0.4), B.mat("pane"), Vector3(0, 0.35, 4.0), Vector3(0.5, 0.22, 0.2))
	var glow := OmniLight3D.new()
	glow.light_color = Color(1.0, 0.55, 0.22)
	glow.light_energy = 1.6
	glow.omni_range = 7.0
	glow.position = Vector3(0, 1.2, 5.2)
	glow.distance_fade_enabled = true
	glow.distance_fade_begin = 50.0
	k.add_child(glow)
	PyreKit.smoke(k, Vector3(0, 11.5, 0), 1.6, Color(0.75, 0.72, 0.72, 0.28), 1.1, 8, 6.0)
	# the shelves
	var sh := set_down(10.6, 95.5, 0.25)
	for y2: float in [0.55, 1.15, 1.75]:
		B.bx(sh, Vector3(3.4, 0.08, 0.5), Vector3(0, y2, 0), WorldProps.mat("pale_wood"))
		for i in 7:
			var c: Color = [Color(0.3, 0.65, 0.85), Color(0.9, 0.35, 0.25), Color(0.4, 0.75, 0.4), Color(0.95, 0.75, 0.25), Color(0.65, 0.4, 0.8)][(i + int(y2 * 3.0)) % 5]
			WorldProps.part(sh, WorldProps.mesh("sr_flask%d" % (i % 3), func() -> Mesh: return MeshKit.column([[0.0, 0.09, 0.09], [0.12 + 0.05 * (i % 3), 0.14, 0.14], [0.26, 0.05, 0.05], [0.36, 0.07, 0.07]], 10)), _glass(c), Vector3(-1.4 + i * 0.46, y2 + 0.04, 0.02))
	for sx: float in [-1.65, 1.65]:
		B.bx(sh, Vector3(0.1, 2.2, 0.5), Vector3(sx, 1.05, 0), WorldProps.mat("wood"))
	WorldProps.collider(sh, Vector3(3.4, 2.1, 0.5), Vector3(0, 1.05, 0))


static var _glasses: Dictionary = {}
static func _glass(c: Color) -> ShaderMaterial:
	if not _glasses.has(c):
		_glasses[c] = Mats.toon(c, {"emission": c * 0.35, "spec": 1.0, "outline": 0.006})
	return _glasses[c]


## A tank on brick legs: from the edge of the Steps it is one good glide. A cage stands on its lid.
func _water_tower() -> void:
	var t := set_down(TANK.x, TANK.y)
	for k in 6:
		var q: float = TAU * k / 6.0
		var o := Vector3(cos(q), 0, sin(q))
		B.bx(t, Vector3(0.8, 6.0, 0.8), o * 1.9 + Vector3(0, 2.0, 0), B.mat("brick"), Vector3(0, -q, 0))
		B.bx(t, Vector3(0.9, 0.4, 1.9), (o + Vector3(cos(q + PI / 3.0), 0, sin(q + PI / 3.0))) * 0.95 + Vector3(0, 4.4, 0), B.mat("trim"), Vector3(0, -(q + PI / 6.0), 0))
	WorldProps.cyl(t, 2.35, 5.6, Vector3(0, -1.0, 0))
	WorldProps.part(t, MeshKit.column([[4.6, 2.5, 2.5], [4.8, 2.85, 2.85], [7.5, 2.75, 2.75], [7.6, 3.0, 3.0], [7.75, 3.0, 3.0]], 24), WorldProps.mat("wood"))
	for y: float in [5.2, 6.2, 7.1]:
		WorldProps.part(t, MeshKit.ring(2.88, 2.88, Vector2(0.05, 0.1), 26), WorldProps.mat("iron"), Vector3(0, y, 0))
	WorldProps.cyl(t, 2.95, 3.15, Vector3(0, 4.6, 0))
	WorldProps.part(t, MeshKit.tube(PackedVector3Array([Vector3(0, 4.7, 0), Vector3(0, 3.4, 0.6), Vector3(0, 2.4, 2.6), Vector3(0, 1.6, 2.7)]), [0.16, 0.16, 0.15, 0.17], 9), WorldProps.mat("iron"))
	var cage := CagedPhoenix.new("sr_tower")
	cage.position = ground(TANK.x, TANK.y) + Vector3(0, 7.75, 0)
	add_child(cage)


## The old crane that lifted the wall's stones: a wheel men walked in, a mast and a jib, a block still on its rope.
func _crane() -> void:
	var c := set_down(338.0, 82.0, -0.5)
	var wood: ShaderMaterial = WorldProps.mat("wood")
	var dark: ShaderMaterial = WorldProps.mat("dark_wood")
	B.bx(c, Vector3(4.6, 0.5, 4.6), Vector3(0, 0.1, 0), B.mat("quay"))
	WorldProps.collider(c, Vector3(4.6, 0.5, 4.6), Vector3(0, 0.1, 0))
	WorldProps.part(c, MeshKit.column([[0.2, 0.36, 0.36], [8.6, 0.26, 0.26]], 10), dark)
	WorldProps.cyl(c, 0.38, 8.4)
	WorldProps.part(c, MeshKit.tube(PackedVector3Array([Vector3(0, 2.4, 0), Vector3(0, 9.8, 6.0)]), [0.26, 0.18], 8), wood)
	WorldProps.part(c, MeshKit.tube(PackedVector3Array([Vector3(0, 8.4, 0), Vector3(0, 9.8, 6.0)]), [0.05, 0.05], 6), WorldProps.mat("rope"))
	for sx: float in [-1.0, 1.0]:
		for k in 2:
			WorldProps.part(c, MeshKit.tube(PackedVector3Array([Vector3(sx * 2.0, 0.3, -2.0 + 4.0 * k), Vector3(0, 4.6, 0)]), [0.15, 0.13], 7), dark)
	WorldProps.part(c, MeshKit.tube(PackedVector3Array([Vector3(0, 9.8, 6.0), Vector3(0, 2.4, 6.0)]), [0.045, 0.045], 6), WorldProps.mat("rope"))
	B.bx(c, Vector3(1.5, 1.1, 1.2), Vector3(0, 1.85, 6.0), B.mat("hill"), Vector3(0, 0.3, 0.02), 0.05)
	WorldProps.collider(c, Vector3(1.5, 1.1, 1.2), Vector3(0, 1.85, 6.0), Vector3(0, 0.3, 0))
	# the treadwheel
	var w := Node3D.new()
	w.position = Vector3(0, 2.6, -1.9)
	w.rotation.x = PI * 0.5
	c.add_child(w)
	for s2: float in [-0.65, 0.65]:
		WorldProps.part(w, MeshKit.ring(2.05, 2.05, Vector2(0.14, 0.1), 30), wood, Vector3(0, s2, 0))
	for k2 in 20:
		var q: float = TAU * k2 / 20.0
		B.bx(w, Vector3(0.1, 1.4, 0.55), Vector3(cos(q) * 2.0, 0, sin(q) * 2.0), WorldProps.mat("pale_wood"), Vector3(0, -q, 0))
	for k3 in 4:
		B.bx(w, Vector3(4.0, 0.12, 0.14), Vector3(0, -0.65, 0), dark, Vector3(0, k3 * PI / 4.0, 0))
	WorldProps.collider(c, Vector3(4.0, 4.2, 1.5), Vector3(0, 2.6, -1.9))


## The cooperage: an open shed on posts, staves, hoops, and barrels in every state.
func _cooper() -> void:
	var s := set_down(28.5, 101.5, -0.1)
	var wood: ShaderMaterial = WorldProps.mat("wood")
	for x: float in [-3.8, 0.0, 3.8]:
		for z: float in [-2.2, 2.2]:
			WorldProps.part(s, MeshKit.column([[-0.4, 0.17, 0.17], [3.3, 0.14, 0.14]], 8), WorldProps.mat("dark_wood"), Vector3(x, 0, z))
			WorldProps.cyl(s, 0.18, 3.3, Vector3(x, 0, z))
	B.bx(s, Vector3(8.2, 2.9, 0.2), Vector3(0, 1.4, -2.3), WorldProps.mat("pale_wood"))
	WorldProps.collider(s, Vector3(8.2, 3.0, 0.24), Vector3(0, 1.5, -2.3))
	B._ridge_roof(s, 9.2, 3.1, 3.3, 1.5, WorldProps.mat("pale_wood"), 7.8, Color(0.46, 0.34, 0.22), Color(0.64, 0.50, 0.32), 44)
	B.bx(s, Vector3(2.6, 0.85, 0.9), Vector3(-1.9, 0.42, -1.3), wood)
	WorldProps.collider(s, Vector3(2.6, 0.85, 0.9), Vector3(-1.9, 0.42, -1.3))
	for k in 9:
		B.bx(s, Vector3(0.12, 1.5, 0.05), Vector3(1.2 + k * 0.17, 0.75, -2.05), WorldProps.mat("pale_wood"), Vector3(-0.16, 0, 0.03 * sin(k * 2.0)))
	for k2 in 4:
		WorldProps.part(s, MeshKit.ring(0.36 + k2 * 0.05, 0.36 + k2 * 0.05, Vector2(0.03, 0.05), 18), WorldProps.mat("iron"), Vector3(-0.2 + 0.03 * k2, 1.7 - k2 * 0.02, -2.12), Vector3.ONE, Vector3(PI * 0.5, 0, 0))
	for b: Array in [[24.6, 97.0], [24.0, 97.8], [24.9, 98.2], [32.6, 97.0], [33.2, 96.6]]:
		var p: Vector2 = L.polar(b[0], b[1])
		WorldProps.barrel(self, p.x, p.y)


func _timber(a: float, r: float, turn: float) -> void:
	var t := set_down(a, r, turn)
	for row in 3:
		for k in 4 - row:
			WorldProps.part(t, WorldProps.mesh("sr_log", func() -> Mesh: return MeshKit.column([[-2.2, 0.27, 0.27], [2.2, 0.25, 0.25]], 10)), WorldProps.mat("wood" if (row + k) % 2 == 0 else "pale_wood"), Vector3((k - (3 - row) * 0.5) * 0.54, 0.26 + row * 0.46, 0.08 * sin(k * 3.0 + row)), Vector3.ONE, Vector3(PI * 0.5, 0, 0))
	Masonry.hull(t, PackedVector3Array([Vector3(-1.1, 0, -2.2), Vector3(1.1, 0, -2.2), Vector3(-1.1, 0, 2.2), Vector3(1.1, 0, 2.2), Vector3(-0.5, 1.4, -2.2), Vector3(0.5, 1.4, -2.2), Vector3(-0.5, 1.4, 2.2), Vector3(0.5, 1.4, 2.2)]), Vector3.ZERO)


func _blocks(a: float, r: float, n: int) -> void:
	var t := set_down(a, r, a)
	for k in n:
		var size := Vector3(1.3 + 0.2 * sin(k * 2.0), 0.8, 0.95)
		var at := Vector3((k % 3 - 1) * 1.45, 0.38 + (0.8 if k > 2 else 0.0), 0.2 * sin(k * 1.7) + (0.0 if k < 3 else 0.1))
		B.bx(t, size, at, B.mat("hill"), Vector3(0, 0.12 * sin(k * 3.0), 0), 0.05)
		WorldProps.collider(t, size, at, Vector3(0, 0.12 * sin(k * 3.0), 0))


# ---------------------------------------------------------------- the Wash

func _quay_r(a: float, side: float) -> float:
	var rc: float = L.canal_r(a)
	var lean: float = (L.canal_r(a + 0.5) - L.canal_r(a - 0.5)) / (deg_to_rad(1.0) * rc)
	return rc + side * L.QUAY * sqrt(1.0 + lean * lean)


func _wash() -> void:
	# the quays, with a gap for the boathouse's slip
	for run_: Array in [[50.3, L.BOAT_A - 1.35, -1.0], [L.BOAT_A + 1.35, 127.6, -1.0], [50.3, 127.6, 1.0]]:
		var pts: Array = []
		for q: Vector2 in B.arc(run_[0], run_[1], 3.4, _quay_r.bind(float(run_[2]))):
			if q.length() < L.OUT + 1.0:
				pts.append(q)
		B.terrace_wall(self, pts, 0.04, L.BED_Y, float(run_[2]), [], "quay", 13, false)
	_water()
	B.hump_bridge(self, L.polar(89.0, 73.4), L.polar(89.0, 86.6), 0.0, 1.5, 3.2)
	B.planks(self, Vector3(L.polar(100.5, 73.8).x, 0.05, L.polar(100.5, 73.8).y), Vector3(L.polar(100.5, 87.0).x, 0.05, L.polar(100.5, 87.0).y), 1.8, true, true)
	B.planks(self, _on(76.0, _quay_r(76.0, -1.0) - 1.4, 0.05), _on(76.0, _quay_r(76.0, 1.0) + 1.4, 0.05), 1.8, true, true)
	_boathouse()
	_inn()
	var slate := Color(0.22, 0.27, 0.37)
	var slate2 := Color(0.36, 0.41, 0.52)
	var clay := Color(0.55, 0.22, 0.14)
	var clay2 := Color(0.82, 0.42, 0.26)
	# narrow canal houses, shoulder to shoulder, no two alike
	home("w1", 56.0, 63.6, PI, {"w": 5.0, "h": 8.2, "wall": "rose", "roof": "gable", "low": slate, "high": slate2, "door": "2f5f86", "seed": 51, "hoist": true, "frame": "trim", "boxes": true, "pitch": 0.8})
	home("w2", 61.2, 63.4, PI, {"w": 5.4, "h": 6.6, "wall": "lime", "roof": "gable", "low": clay, "high": clay2, "door": "a0442c", "seed": 52, "jetty": true, "pitch": 0.75})
	home("w3", 66.6, 63.6, PI, {"w": 5.0, "h": 7.6, "wall": "sky", "roof": "gable", "low": slate, "high": slate2, "door": "d2a23a", "seed": 53, "hoist": true, "frame": "trim", "pitch": 0.85})
	home("post", 98.6, 63.4, PI, {"w": 5.2, "h": 5.8, "wall": "honey", "roof": "gable", "low": clay, "high": clay2, "door": "b0452e", "seed": 54, "frame": "trim", "boxes": true, "pitch": 0.7})
	home("w5", 113.4, 63.6, PI, {"w": 5.4, "h": 7.8, "wall": "mint", "roof": "gable", "low": slate, "high": slate2, "door": "6b3f78", "seed": 55, "hoist": true, "frame": "trim", "pitch": 0.8})
	home("w6", 118.8, 63.4, PI, {"w": 5.2, "h": 6.4, "wall": "lime", "roof": "gable", "low": clay, "high": clay2, "door": "3a6b5c", "seed": 56, "jetty": true, "pitch": 0.75, "boxes": true})
	home("w7", 124.0, 63.8, PI, {"w": 4.6, "h": 5.6, "wall": "rose", "roof": "ridge", "low": slate, "high": slate2, "door": "35556e", "seed": 58, "dormer": true})
	# the far bank
	home("w8", 78.0, 95.4, 0.0, {"w": 6.0, "h": 6.0, "wall": "honey", "roof": "ridge", "low": clay, "high": clay2, "door": "2f5f86", "seed": 57, "dormer": true, "vine": true})
	home("w9", 83.4, 95.0, 0.05, {"w": 5.2, "h": 7.4, "wall": "lime", "roof": "gable", "low": slate, "high": slate2, "door": "a0442c", "seed": 59, "hoist": true, "pitch": 0.8, "shut": "3f6f63"})
	home("w10", 93.0, 95.4, 0.0, {"w": 5.6, "h": 6.2, "wall": "sky", "roof": "gable", "low": clay, "high": clay2, "door": "f0e6cf", "seed": 60, "jetty": true, "pitch": 0.7})
	_dye_yard()
	# the drying green: lines and lines of it
	_lawn(65.0, 76.5, 5.4)
	_lawn(57.5, 78.0, 5.0)
	WorldProps.laundry(self, L.polar(62.2, 73.0), L.polar(68.0, 73.0))
	WorldProps.laundry(self, L.polar(62.0, 76.4), L.polar(68.4, 76.4))
	WorldProps.laundry(self, L.polar(54.4, 75.4), L.polar(60.4, 75.4))
	WorldProps.laundry(self, L.polar(54.4, 80.0), L.polar(60.0, 80.4))
	WorldProps.laundry(self, L.polar(84.0, 101.0), L.polar(89.4, 101.0))
	_lawn(87.0, 102.0, 3.8)
	_fig(121.0, 72.5, 1.2)
	_fig(116.5, 72.0, 0.9)
	_fig(80.0, 104.0, 1.2)
	_fig(97.0, 104.6, 1.1)
	_fig(71.4, 70.0, 0.8)
	for l: Array in [[56.0, 70.0], [62.0, 69.6], [70.0, 73.0], [83.5, 72.6], [92.6, 72.4], [97.0, 72.0], [104.0, 71.8], [114.0, 74.6], [121.0, 78.0], [80.0, 89.0], [87.0, 88.4], [92.0, 88.4], [98.0, 88.8], [110.0, 92.0], [86.0, 60.2], [94.0, 60.2], [106.0, 60.2], [74.0, 60.2]]:
		B.lamp(town, set_down(l[0], l[1]), Vector3.ZERO, 2.4)
	for b: Array in [[85.6, 70.8], [94.6, 70.6], [119.0, 75.4], [90.8, 89.6]]:
		var p: Vector2 = L.polar(b[0], b[1])
		WorldProps.bench(self, p.x, p.y, B.inward(p) + PI)
	for q2: Array in [[59.0, 67.8], [102.5, 65.0], [110.5, 60.6], [81.0, 90.4], [96.4, 92.6]]:
		var p2: Vector2 = L.polar(q2[0], q2[1])
		WorldProps.barrel(self, p2.x, p2.y)
		WorldProps.barrel(self, p2.x + 0.85, p2.y + 0.25)
	for pt: Array in [[70.0, 61.6], [70.6, 61.2], [124.6, 69.5], [125.2, 70.2], [75.4, 97.0], [89.0, 97.6]]:
		_pot(pt[0], pt[1])
	_boat(72.0, 81.0, 0.2, "a0442c")
	_boat(94.6, 77.6, PI * 0.5, "2f5f86")
	_boat(116.0, 90.0, 0.6, "3f6f63")
	for k in 15:                                           # iron bollards along the water
		var a: float = 58.0 + k * 4.4
		if absf(a - 89.0) < 3.0 or absf(a - L.BOAT_A) < 6.0 or absf(a - 76.0) < 1.5 or absf(a - 100.5) < 1.5:
			continue
		var bo := set_down(a, _quay_r(a, -1.0) + 0.9)
		bo.position.y = 0.04
		WorldProps.part(bo, WorldProps.mesh("sr_bollard", func() -> Mesh: return MeshKit.column([[0.0, 0.2, 0.2], [0.1, 0.14, 0.14], [0.42, 0.13, 0.13], [0.5, 0.22, 0.22], [0.6, 0.16, 0.16]], 10)), WorldProps.mat("iron"))
		WorldProps.cyl(bo, 0.18, 0.6)
	_sign(94.5, 61.6, "THE WASH\n\nThe inn is the big house on the left, called the Long Table.\nThe dye yard is across the bridge.\nPlease do not wash dogs in the canal.")
	# the post house has a horn over its door and a box in its wall
	var ph: StaticBody3D = tops["post"]
	B.sign_board(ph, Vector3(-1.9, 3.4, 2.5), func(e: Node3D) -> void:
		B.bx(e, Vector3(0.56, 0.38, 0.03), Vector3.ZERO, B.mat("f4efe2"))
		for s: float in [-1.0, 1.0]:
			B.bx(e, Vector3(0.34, 0.03, 0.04), Vector3(s * 0.13, 0.07, 0.01), B.mat("b0452e"), Vector3(0, 0, s * 0.62))
		B.bx(e, Vector3(0.1, 0.1, 0.05), Vector3(0, -0.02, 0.02), B.mat("b0452e")))
	for z in range(54, 125, 2):                            # (no earwigs in the canal, and nowhere in it is ground to be put back on)
		town.water_zones.append([L.polar(z, L.canal_r(z)), 3.3, L.WATER_Y])
	town.add_to_group("swim_area")


func _on(a: float, r: float, y: float) -> Vector3:
	var p: Vector2 = L.polar(a, r)
	return Vector3(p.x, y, p.y)


static var _wet: StandardMaterial3D
func _water() -> void:
	if _wet == null:
		_wet = StandardMaterial3D.new()
		_wet.albedo_color = Color(0.16, 0.46, 0.52, 0.80)
		_wet.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_wet.roughness = 0.08
		_wet.metallic = 0.3
		_wet.emission_enabled = true
		_wet.emission = Color(0.03, 0.13, 0.16)
		_wet.cull_mode = BaseMaterial3D.CULL_DISABLED
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	var n := 0
	for k in 53:
		var a: float = lerpf(50.4, 127.6, k / 52.0)
		var r0: float = minf(_quay_r(a, -0.82), L.OUT)
		var r1: float = minf(_quay_r(a, 0.82), L.OUT)
		for j in 2:
			v.append(_on(a, r0 if j == 0 else r1, L.WATER_Y))
			uv.append(Vector2(j, k * 0.3))
		if k > 0:
			idx.append_array(PackedInt32Array([n - 2, n - 1, n, n - 1, n + 1, n]))
		n += 2
	var f := WorldProps.part(self, MeshKit.build(v, uv, idx), _wet)
	f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	f.name = "Canal"
	var b := PlaneMesh.new()
	b.size = Vector2(L.SLIP.x * 2.0, 8.2)
	var at: Vector2 = L.polar(L.BOAT_A, L.BOAT_R + 0.5)
	var s := WorldProps.part(self, b, _wet, Vector3(at.x, L.WATER_Y + 0.004, at.y), Vector3.ONE, Vector3(0, B.inward(at), 0))
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## A barge tied up: a hull, a cabin, a lamp. She can stand on it.
func _boat(a: float, r: float, turn: float, dye: String) -> void:
	var p: Vector2 = L.polar(a, r)
	var b := B.body(self, Vector3(p.x, L.WATER_Y, p.y), B.inward(p) + PI * 0.5 + turn - (PI * 0.5 if turn > 1.0 else 0.0))
	var f := VillageHomes.Faces.new()
	var wood := Color(0.36, 0.24, 0.16)
	var side := func(t: float, u: float, s: float) -> Vector3:
		var w: float = 0.92 * pow(maxf(0.0, 1.0 - pow(absf(t), 3.0)), 0.6) + 0.04
		return Vector3(s * w * lerpf(0.66, 1.0, u), lerpf(-0.45, 0.42 + 0.22 * t * t, u), t * 2.7)
	for i in 12:
		var t0: float = -1.0 + i / 6.0
		var t1: float = t0 + 1.0 / 6.0
		for s: float in [-1.0, 1.0]:
			f.poly([side.call(t0, 0.0, s), side.call(t1, 0.0, s), side.call(t1, 0.6, s), side.call(t0, 0.6, s)], Vector3(s, 0, 0), wood)
			f.poly([side.call(t0, 0.6, s), side.call(t1, 0.6, s), side.call(t1, 1.0, s), side.call(t0, 1.0, s)], Vector3(s, 0, 0), Color(dye))
		f.poly([side.call(t0, 0.55, -1.0), side.call(t1, 0.55, -1.0), side.call(t1, 0.55, 1.0), side.call(t0, 0.55, 1.0)], Vector3.UP, Color(0.60, 0.46, 0.30))
	WorldProps.part(b, f.mesh(), VillageHomes.mat("board"))
	WorldProps.collider(b, Vector3(1.6, 0.7, 4.4), Vector3(0, -0.22, 0))
	B.bx(b, Vector3(1.2, 0.8, 1.7), Vector3(0, 0.45, -0.7), B.mat("f0e6cf"))
	WorldProps.part(b, MeshKit.tube(PackedVector3Array([Vector3(0, 0.88, -1.65), Vector3(0, 0.93, -0.7), Vector3(0, 0.88, 0.25)]), [Vector2(0.72, 0.09), Vector2(0.74, 0.1), Vector2(0.72, 0.09)], 10), B.mat(dye))
	WorldProps.collider(b, Vector3(1.3, 0.9, 1.8), Vector3(0, 0.5, -0.7))
	for sx: float in [-1.0, 1.0]:
		B.window(b, Vector3(sx * 0.61, 0.5, -0.7), 0.4, 0.3, WorldProps.mat("dark_wood"), "", false, sx * PI * 0.5)
	B.planter(b, Vector3(0, 0.1, 1.3), Vector3(0.8, 0.28, 0.36), int(a), 0.35)


## The old boathouse. Its door is barred on the inside and its water gate stops half a metre under the water.
func _boathouse() -> void:
	var p: Vector2 = L.polar(L.BOAT_A, L.BOAT_R)
	var b := B.body(self, Vector3(p.x, 0, p.y), B.inward(p) + PI)          # +z is the canal
	var stone: ShaderMaterial = B.mat("quay")
	var trim: ShaderMaterial = B.mat("trim")
	var bed: float = L.BED_Y
	# the floor: two banks and a back, and the slip's own bed
	for s: Array in [[Vector3(3.4, 3.9, 11.4), Vector3(3.4, bed * 0.5 - 0.05, -1.4)], [Vector3(3.4, 3.9, 11.4), Vector3(-3.4, bed * 0.5 - 0.05, -1.4)], [Vector3(3.6, 3.9, 3.6), Vector3(0, bed * 0.5 - 0.05, -5.3)]]:
		B.bx(b, s[0], s[1], stone, Vector3.ZERO, 0.02)
		WorldProps.collider(b, s[0], s[1])
	B.bx(b, Vector3(9.0, 0.5, 13.0), Vector3(0, bed - 0.2, 2.4), B.mat("soil"), Vector3.ZERO, 0.0)
	WorldProps.collider(b, Vector3(9.0, 0.5, 13.0), Vector3(0, bed - 0.2, 2.4))
	# walls
	var high := 4.0
	for w: Array in [[Vector3(0.5, high, 9.6), Vector3(3.9, high * 0.5, -0.4)], [Vector3(0.5, high, 9.6), Vector3(-3.9, high * 0.5, -0.4)], [Vector3(8.3, high, 0.5), Vector3(0, high * 0.5, -5.0)], [Vector3(2.4, high, 0.5), Vector3(2.9, high * 0.5, 4.3)], [Vector3(2.4, high, 0.5), Vector3(-2.9, high * 0.5, 4.3)], [Vector3(3.4, 0.9, 0.5), Vector3(0, high - 0.45, 4.3)]]:
		B.bx(b, w[0], w[1], stone, Vector3.ZERO, 0.04)
		WorldProps.collider(b, w[0], w[1])
	# the water gate, down to a little under the surface
	B.bx(b, Vector3(3.4, 4.5, 0.16), Vector3(0, 0.85, 4.35), WorldProps.mat("dark_wood"))
	WorldProps.collider(b, Vector3(3.4, 4.5, 0.2), Vector3(0, 0.85, 4.35))
	for x: float in [-1.4, -0.7, 0.0, 0.7, 1.4]:
		B.bx(b, Vector3(0.12, 4.4, 0.1), Vector3(x, 0.85, 4.46), WorldProps.mat("wood"))
	for y: float in [0.3, 2.3]:
		B.bx(b, Vector3(3.3, 0.18, 0.1), Vector3(0, y, 4.5), WorldProps.mat("iron"))
	Masonry.gable(b, Vector3(0, high, 4.55), 8.3, 3.0, 9.8, stone, trim, Color(0.22, 0.27, 0.37), Color(0.36, 0.41, 0.52), true)
	for sx: float in [-1.0, 1.0]:
		for z: float in [-2.6, 1.4]:
			B.window(b, Vector3(sx * 4.16, 2.5, z), 0.8, 0.8, trim, "", false, sx * PI * 0.5)
			B.bx(b, Vector3(0.06, 0.8, 0.8), Vector3(sx * 3.63, 2.5, z), B.mat("pane"), Vector3.ZERO, 0.0)
	# the door in the back wall, and what is in here
	var on_land: Vector3 = Vector3(1.9, 0.04, -5.28)
	var d := Node3D.new()
	d.position = on_land
	d.rotation.y = PI
	b.add_child(d)
	B.door(d, Vector3.ZERO, "5a4632", trim)
	bar_door = Node3D.new()
	b.add_child(bar_door)
	var inside := Interactable.new("Go out through the door", 1.7, func() -> void:
		GameState.flags["sr_boat_open"] = true
		_through(b.to_global(Vector3(1.9, 0.3, -6.7)), b.global_rotation.y + PI))
	inside.position = Vector3(1.9, 1.0, -4.4)
	bar_door.add_child(inside)
	B.bx(b, Vector3(1.1, 1.95, 0.1), Vector3(1.9, 1.0, -4.72), WorldProps.mat("wood"))
	B.bx(b, Vector3(1.5, 0.16, 0.14), Vector3(1.9, 1.15, -4.64), WorldProps.mat("iron"))
	var outside := Interactable.new("Try the door", 1.8, func() -> void:
		if GameState.flag("sr_boat_open"):
			_through(b.to_global(Vector3(1.9, 0.3, -3.7)), b.global_rotation.y)
		else:
			GameState.show_message("It won't open."))
	outside.position = Vector3(1.9, 1.0, -5.9)
	b.add_child(outside)
	var cache := WorldCache.new("sr_boat", true, 40, "Behind the ropes you find a box with a boatman's savings in it. It has been here for a very long time.")
	cache.position = b.transform * Vector3(-2.75, 0.02, -3.4)
	cache.rotation.y = b.rotation.y + PI * 0.5
	add_child(cache)
	for k in 3:
		WorldProps.part(b, MeshKit.ring(0.36, 0.36, Vector2(0.06, 0.05), 16), WorldProps.mat("rope"), Vector3(2.9, 0.08 + k * 0.1, 0.8))
	for k2 in 4:
		WorldProps.part(b, MeshKit.tube(PackedVector3Array([Vector3(3.55, 0.05, 1.8 + k2 * 0.24), Vector3(3.62, 2.9, 1.7 + k2 * 0.24)]), [0.04, 0.035], 6), WorldProps.mat("pale_wood"))
	var lamp := OmniLight3D.new()
	lamp.light_color = Color(0.7, 0.85, 1.0)
	lamp.light_energy = 1.0
	lamp.omni_range = 8.0
	lamp.position = Vector3(0, 2.8, -1.0)
	b.add_child(lamp)


## Through a door in one step of the dark.
func _through(to: Vector3, yaw: float) -> void:
	var m: Node = get_tree().get_first_node_in_group("main")
	var em: EmberPlayer = m.player
	if em.frozen:
		return
	em.frozen = true
	Sfx.play("stone", -10.0, 1.4)
	await create_tween().tween_property(m.hud, "fade", 1.0, 0.2).finished
	em.global_position = to
	em.velocity = Vector3.ZERO
	em.rotation.y = yaw
	m.rig.yaw = yaw + PI
	await get_tree().physics_frame
	em.frozen = false
	create_tween().tween_property(m.hud, "fade", 0.0, 0.25)


## The Long Table: the inn, and the table it is named for, out on the quay.
func _inn() -> void:
	var b := home("inn", 79.0, 64.0, PI, {"w": 10.0, "d": 5.8, "h": 6.2, "wall": "lime", "roof": "ridge", "low": Color(0.52, 0.20, 0.13), "high": Color(0.80, 0.38, 0.24), "door": "3a6b5c", "door_x": 0.0, "seed": 50, "jetty": true, "chimney": 3, "boxes": true, "dormer": true, "pitch": 0.6})
	way_in(b, "sr_inn")
	B.sign_board(b, Vector3(1.5, 3.5, 3.2), func(e: Node3D) -> void:
		WorldProps.part(e, MeshKit.column([[-0.2, 0.15, 0.03], [0.16, 0.17, 0.03]], 12), WorldProps.mat("gold"))
		WorldProps.part(e, MeshKit.ring(0.1, 0.13, Vector2(0.03, 0.03), 12), WorldProps.mat("gold"), Vector3(0.2, 0.0, 0), Vector3.ONE, Vector3(PI * 0.5, 0, 0))
		WorldProps.part(e, MeshKit.blob(6, 0.2, 2.0), B.mat("f4efe2"), Vector3(0, 0.2, 0), Vector3(0.19, 0.08, 0.05)))
	for sx: float in [-1.0, 1.0]:
		B.lamp(town, b, Vector3(sx * 1.15, 1.95, 3.5))
	var t := set_down(80.0, 71.2, PI * 0.5 + PI * 0.5)
	t.name = "LongTable"
	B.bx(t, Vector3(7.0, 0.12, 1.1), Vector3(0, 0.8, 0), WorldProps.mat("pale_wood"))
	for x: float in [-3.0, 0.0, 3.0]:
		B.bx(t, Vector3(0.14, 0.76, 0.9), Vector3(x, 0.38, 0), WorldProps.mat("wood"))
	for z: float in [-1.0, 1.0]:
		B.bx(t, Vector3(6.6, 0.09, 0.36), Vector3(0, 0.44, z * 1.05), WorldProps.mat("wood"))
		for x2: float in [-2.8, 2.8]:
			B.bx(t, Vector3(0.1, 0.4, 0.3), Vector3(x2, 0.2, z * 1.05), WorldProps.mat("dark_wood"))
	WorldProps.collider(t, Vector3(7.0, 0.86, 1.1), Vector3(0, 0.43, 0))
	WorldProps.collider(t, Vector3(6.6, 0.48, 2.5), Vector3(0, 0.24, 0))
	for k in 6:
		WorldProps.part(t, MeshKit.column([[0.86, 0.06, 0.06], [0.98, 0.07, 0.07]], 8), B.mat("pot"), Vector3(-2.7 + k * 1.05, 0, 0.3 * (1 if k % 2 == 0 else -1)))
	WorldProps.part(t, MeshKit.blob(8, 0.12, 1.6, 0.4), B.mat("c98d45"), Vector3(0.2, 0.93, 0), Vector3(0.32, 0.14, 0.2))
	for sx2: float in [-1.0, 1.0]:
		B.lamp(town, t, Vector3(sx2 * 4.2, 0, 0), 2.4)
	WorldProps.part(t, MeshKit.tube(PackedVector3Array([Vector3(-4.2, 2.7, 0), Vector3(0, 2.3, 0), Vector3(4.2, 2.7, 0)]), [0.015, 0.015, 0.015], 4), WorldProps.mat("rope"))
	for k2 in 8:
		var u: float = (k2 + 0.5) / 4.0 - 1.0
		WorldProps.part(t, WorldProps.mesh("bunting", func() -> Mesh: return MeshKit.column([[-0.4, 0.01, 0.01], [0.0, 0.01, 0.22]], 4)), WorldProps.cloth([Color(0.85, 0.25, 0.2), Color(0.95, 0.8, 0.3), Color(0.25, 0.5, 0.8)][k2 % 3]), Vector3(u * 4.2, 2.3 + 0.4 * u * u, 0), Vector3.ONE, Vector3(0, PI * 0.5, 0))


var red_cloth: Node3D

## Four vats in the ground, frames of long cloths, and the dye house.
func _dye_yard() -> void:
	var b := home("dyer", 106.0, 102.0, 0.1, {"w": 6.4, "d": 5.4, "h": 5.6, "wall": "rose", "roof": "ridge", "low": Color(0.52, 0.20, 0.13), "high": Color(0.80, 0.38, 0.24), "door": "a3282a", "seed": 63, "shut": "a3282a", "chimney": 2, "vine": true})
	way_in(b, "sr_dyer")
	for v: Array in VATS:
		var t := set_down(v[1], v[2])
		WorldProps.part(t, MeshKit.column([[-0.2, 1.25, 1.25], [0.62, 1.2, 1.2], [0.72, 1.32, 1.32], [0.72, 1.05, 1.05], [0.5, 1.0, 1.0]], 20, true, false), B.mat("quay"))
		var c := Color(str(v[0]))
		WorldProps.part(t, MeshKit.column([[0.60, 1.08, 1.08], [0.735, 1.08, 1.08]], 20), Mats.toon(c, {"emission": c * 0.16, "spec": 0.7, "outline": 0.0, "rim": 0.0}))
		WorldProps.cyl(t, 1.25, 0.72)
		WorldProps.part(t, MeshKit.tube(PackedVector3Array([Vector3(0.3, 0.4, 0.2), Vector3(0.95, 1.5, 0.5)]), [0.035, 0.03], 6), WorldProps.mat("pale_wood"))
		# spills of the same colour round the foot
		for k in 3:
			var q: float = k * 2.2 + float(v[1])
			WorldProps.part(t, MeshKit.column([[0.0, 0.3, 0.22], [0.012, 0.28, 0.2]], 9), Mats.toon(c, {"outline": 0.0, "rim": 0.0}), Vector3(cos(q) * 1.55, 0.005, sin(q) * 1.55), Vector3.ONE, Vector3(0, q, 0))
	# the frames: cloth hung from high rails, long enough to walk between
	var k2 := 0
	for f: Array in [[98.6, 99.2, "3f6fa0", "7fb0c8"], [101.8, 101.6, "d9a531", "f0d890"], [111.6, 98.6, "4f8a4a", "a8c878"], [113.6, 102.0, "6b3f78", "b890c4"]]:
		_drying(f[0], f[1], Color(str(f[2])), Color(str(f[3])), k2)
		k2 += 1
	red_cloth = Node3D.new()
	red_cloth.name = "RedCloth"
	add_child(red_cloth)
	var rail: StaticBody3D = set_down(103.6, 90.0)
	for sx: float in [-1.7, 1.7]:
		B.bx(rail, Vector3(0.16, 3.4, 0.16), Vector3(sx, 1.6, 0), WorldProps.mat("dark_wood"))
		WorldProps.collider(rail, Vector3(0.18, 3.4, 0.18), Vector3(sx, 1.6, 0))
	B.bx(rail, Vector3(3.9, 0.14, 0.14), Vector3(0, 3.25, 0), WorldProps.mat("wood"))
	red_cloth.transform = rail.transform
	_sheet(red_cloth, Color(0.78, 0.10, 0.07), Color(0.95, 0.30, 0.12), 2.9, 2.7)


func _drying(a: float, r: float, c: Color, c2: Color, n: int) -> void:
	var f := set_down(a, r, 0.2 * sin(n * 2.0))
	for sx: float in [-1.7, 1.7]:
		B.bx(f, Vector3(0.16, 3.4, 0.16), Vector3(sx, 1.6, 0), WorldProps.mat("dark_wood"))
		WorldProps.collider(f, Vector3(0.18, 3.4, 0.18), Vector3(sx, 1.6, 0))
	B.bx(f, Vector3(3.9, 0.14, 0.14), Vector3(0, 3.25, 0), WorldProps.mat("wood"))
	_sheet(f, c, c2, 2.8, 2.5 + 0.2 * sin(n * 1.3))


## One long cloth over a rail, in folds.
static func _sheet(p: Node3D, c: Color, c2: Color, wide: float, long: float) -> void:
	var f := VillageHomes.Faces.new()
	var cols := 14
	var at := func(i: int, j: int) -> Vector3:
		var u: float = float(i) / cols - 0.5
		var w: float = j / 5.0
		return Vector3(u * wide * (1.0 - 0.05 * sin(w * PI)), 3.34 - w * long + 0.05 * sin(i * 1.9) * w, 0.10 * sin(i * 1.35) * (0.35 + 0.65 * w) + 0.04)
	for i in cols:
		for j in 5:
			var col: Color = c.lerp(c2, clampf(j / 5.0 + 0.10 * sin(i * 2.1), 0.0, 1.0) * 0.55).darkened(0.10 * absf(sin(i * 1.35)))
			f.poly([at.call(i, j), at.call(i + 1, j), at.call(i + 1, j + 1), at.call(i, j + 1)], Vector3.BACK, col)
	WorldProps.part(p, f.mesh(), Masonry.mat("ivy"))


## Loose old paving let into the streets: thick where people walk, thinning out toward the walls. One draw a quarter.
func _paving() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 404
	var slab := MeshKit.round_box(Vector3(0.86, 0.10, 0.62), 0.04, 0.05, 9)
	for part_: Array in [[232.5, 309.5, Color(0.80, 0.71, 0.58), 1.05], [310.5, 409.5, Color(0.56, 0.50, 0.46), 1.5], [50.5, 127.5, Color(0.66, 0.65, 0.61), 1.0]]:
		var xf: Array[Transform3D] = []
		var r := 58.6
		while r < 105.0:
			var a: float = float(part_[0]) + rng.randf()
			while a < float(part_[1]):
				a += rad_to_deg(rng.randf_range(0.95, 1.5) * float(part_[3]) / r)
				var rr: float = r + rng.randf_range(-0.22, 0.22)
				var b: float = fposmod(a, 360.0)
				var p: Vector2 = L.polar(b, rr)
				if town.noise.get_noise_2d(p.x * 2.4 + 80.0, p.y * 2.4) < (0.10 if float(part_[3]) > 1.2 else -0.10) + rng.randf_range(-0.08, 0.08):
					continue
				if L.quarter(b) == "wash" and (absf(L.canal_off(b, rr)) < L.QUAY + 2.0 or L.hole(p.x, p.y)):
					continue
				var y: float = height_at(p.x, p.y)
				if absf(height_at(p.x * 1.028, p.y * 1.028) - y) > 0.5 or absf(height_at(p.x * 0.972, p.y * 0.972) - y) > 0.5:
					continue
				var s: float = rng.randf_range(0.7, 1.2)
				xf.append(Transform3D(Basis(Vector3.UP, B.inward(p) + rng.randf_range(-0.35, 0.35)).scaled(Vector3(s, 1.0, s * rng.randf_range(0.8, 1.1))), Vector3(p.x, y - 0.012, p.y)))
			r += 0.92 * float(part_[3])
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = slab
		mm.instance_count = xf.size()
		for i in xf.size():
			mm.set_instance_transform(i, xf[i])
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = Mats.toon(part_[2], {"outline": 0.0, "rim": 0.1, "grain": 0.36, "grain_scale": 1.7, "shade_soft": 0.08})
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)


# ---------------------------------------------------------------- outside

## What is seen over the wall: the hill falling away, and the plain with its fields, woods and far blue hills.
func _beyond() -> void:
	var noise := FastNoiseLite.new()
	noise.seed = 12
	noise.frequency = 0.004
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var col := PackedColorArray()
	var idx := PackedInt32Array()
	var rings: Array[float] = [122.0, 132.0, 150.0, 180.0, 220.0, 270.0, 330.0, 400.0, 480.0, 570.0]
	var n := 72
	for k in rings.size():
		for i in n + 1:
			var a: float = TAU * i / n
			var r: float = rings[k]
			var x: float = cos(a) * r
			var z: float = sin(a) * r
			var far: float = smoothstep(330.0, 570.0, r)
			var y: float = -15.4 + noise.get_noise_2d(x, z) * 16.0 * smoothstep(125.0, 260.0, r) + far * (34.0 + 46.0 * absf(noise.get_noise_2d(cos(a) * 900.0, sin(a) * 900.0)))
			# the west is where the road comes in: high ground, as it has always been
			var west: float = smoothstep(L.WASH.y + 4.0, L.WASH.y + 26.0, rad_to_deg(fposmod(a, TAU))) * (1.0 - smoothstep(L.STEPS.x - 26.0, L.STEPS.x - 4.0, rad_to_deg(fposmod(a, TAU))))
			y = lerpf(y, 15.0 - smoothstep(140.0, 260.0, r) * 24.0 + far * 40.0 + noise.get_noise_2d(x, z) * 8.0, west)
			if x < 0.0 and absf(z) < 16.0:
				y = minf(y, -0.4)
			v.append(Vector3(x, y, z))
			uv.append(Vector2(i, k))
			var patch: float = noise.get_noise_2d(x * 4.0 + 90.0, z * 4.0)
			var c := Color(0.46, 0.56, 0.24).lerp(Color(0.80, 0.70, 0.34), smoothstep(-0.1, 0.2, patch)).lerp(Color(0.24, 0.40, 0.20), smoothstep(0.12, 0.3, noise.get_noise_2d(x * 3.0, z * 3.0 + 400.0)))
			c = c.lerp(Color(0.48, 0.58, 0.72), far * 0.85)
			col.append(c.srgb_to_linear())
	for k2 in rings.size() - 1:
		for i2 in n:
			var q: int = k2 * (n + 1) + i2
			idx.append_array(PackedInt32Array([q, q + 1, q + n + 1, q + 1, q + n + 2, q + n + 1]))
	var m := MeshInstance3D.new()
	m.name = "Plain"
	m.mesh = MeshKit.build(v, uv, idx, col)
	m.material_override = Mats.toon(Color.WHITE, {"outline": 0.0, "rim": 0.0, "shade_soft": 0.35, "grain": 0.2, "grain_scale": 0.12, "double_sided": true})
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)


func _process(delta: float) -> void:
	_look_t -= delta
	if _look_t <= 0.0:
		_look_t = 0.2
		var cam: Camera3D = get_viewport().get_camera_3d()
		if cam:
			var e: Vector3 = cam.global_position
			var hide_: bool = Vector2(e.x, e.z).length() < 52.0 and e.y < 6.5
			if hide_ != _hid:
				_hid = hide_
				_low.visible = not hide_
				for m: MeshInstance3D in _high.get_children():      # (nor can the shadows of the rest reach her, nor can she tell a door's colour)
					m.visible = not hide_ or _plain.has(m.material_override)
					m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if hide_ else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var ember: Node3D = get_tree().get_first_node_in_group("player")
	if ember == null:
		return
	var p := Vector2(ember.global_position.x, ember.global_position.z)
	if p.length() > L.OUT + 6.0 and p.x > -40.0:
		get_tree().call_group("main", "fell")
