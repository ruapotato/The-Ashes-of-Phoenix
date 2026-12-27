class_name AshGlasshouse
extends Dungeon
## Vane & Daughter, under the kiln in Lamp Row: windows, bottles, eyes. Area "glasshouse". Nobody needs to come here.
## Its one idea is AshBake: ash cannot be dug, but fire makes glass of it, and glass lets light through, or breaks.
##
##   [5 the annealing hall]      the order that was never collected
##            | two locks
##   [3 samples] - [2 the kiln] - [4 the eyes]       daylight comes down the kiln on to a mirror; the shutters open for light
##            | ash
##   [1 the shop]                north is -z; the street is south
##
## Kept: dng_glasshouse {plug, west, east, pit, key_w, key_e, north, order, shard}, and flags al_dig_told, al_knock_told, al_eyes.

const KILN := Vector3(0, 0, -17.5)
const WEST := Vector3(-19.5, 0, -17.5)
const EAST := Vector3(19.5, 0, -17.5)
const NORTH := Vector3(0, 0, -39.5)
const DEEP := -6.0                      # the floor of the room under the samples

var plug: AshBake
var ports: Dictionary = {}              # "west" / "east" -> AshBake
var shutters: Dictionary = {}
var panels: Array[AshBake] = []
var pit: AshBake
var mirror: Node3D
var aim := 0                            # 0 south (where it was left), 1 west, 2 north, 3 east
var order: AshOrder
var north: StaticBody3D
var north_inter: Interactable
var sitter: Node3D
var shard: Node3D
var spots: Dictionary = {}
var _beam: MeshInstance3D
var _beam_mat: ShaderMaterial
var _eyes: MultiMesh
var _eye_at: Array = []                 # [place, does it look at the wall instead]
var _t := 0.0
var _out := false
var _turning := false
var _lamps_: Array = []
var _late: Array[CPUParticles3D] = []


func _init() -> void:
	dungeon_id = "glasshouse"
	set_meta("music", "sanctum")
	setup(515, Color(0.44, 0.40, 0.38), Color(0.30, 0.26, 0.26), Color(0.42, 0.38, 0.36))
	kill_y = -20.0
	checkpoint = Vector3(0, 0.3, 2.0)
	_shop()
	_kiln()
	_samples()
	_eyes_room()
	_hall()
	for r: Array in [[Vector3.ZERO, 5.0], [KILN, 9.0], [WEST, 6.5], [EAST, 6.5], [NORTH, 9.5]]:
		var c: Vector3 = r[0]
		zone(c.x - r[1], c.x + r[1], c.z + r[1], c.z - r[1], Vector3(c.x * 0.86, 0.3, c.z + (0.0 if absf(c.x) > 1.0 else (2.0 if c.z == 0.0 else 6.4))))
	WorldProps.merge_static(self, [], 0, -1, 30.0)


func spawn_for(_prev: String) -> Array:
	return [Vector3(0, 0.2, 2.3), PI]


func tell(t: String) -> void:
	for chunk: String in t.split("\n---\n"):
		if chunk.strip_edges() != "":
			GameState.show_message(chunk)


static func hint() -> String:
	return "Flick: \"We can't dig through the ash, it just comes back. But if you make it really hot, it turns into glass. And then you can smash it!\""


# ---------------------------------------------------------------- how rooms are made

func _mat(id: String) -> ShaderMaterial:
	return AshKit.mat(id)


## An oval room of brick with a domed roof. doors: bearings (0 south, going west) where the wall is left open.
func _oval(c: Vector3, rx: float, rz: float, h: float, doors: Array, wall: ShaderMaterial, floor_: ShaderMaterial, floor_hole: float = 0.0, oculus: float = 0.0) -> StaticBody3D:
	var b := WorldProps.body(self, c)
	b.set_meta("nobake", true)
	var sh := KeepKit.Sheet.new()
	var na := 72
	var rows: Array = []
	for k in 11:
		rows.append([h * 0.52 * k / 10.0, 1.0 - 0.02 * sin(k * 0.6)])
	for k2 in range(1, 9):
		var t: float = PI * 0.5 * k2 / 8.0
		rows.append([h * 0.52 + sin(t) * h * 0.48, maxf(cos(t), oculus / minf(rx, rz))])
	var at := func(i: int, j: int) -> Vector3:
		var a: float = TAU * i / na
		var y: float = rows[j][0]
		var wob: float = 1.0 + 0.012 * sin(a * 5.0 + y) + 0.010 * CanyonKit.rnd(cos(a) * 14.0 + c.x, y * 2.0, sin(a) * 14.0 + c.z)
		return Vector3(-sin(a) * rx, 0, cos(a) * rz) * float(rows[j][1]) * wob + Vector3(0, y, 0)
	for j in rows.size() - 1:
		for i in na:
			var am: float = TAU * (i + 0.5) / na
			var ym: float = (float(rows[j][0]) + float(rows[j + 1][0])) * 0.5
			if doors.any(func(d: float) -> bool: return absf(angle_difference(am, d)) * (rx if absf(sin(d)) < 0.5 else rz) < 1.85 and ym < 3.0):
				continue
			var a0: float = TAU * i / na
			var a1: float = TAU * (i + 1) / na
			var tilt: float = -0.9 * smoothstep(0.52, 1.0, ym / h)
			sh.quad(at.call(i, j), at.call((i + 1) % na, j), at.call((i + 1) % na, j + 1), at.call(i, j + 1), Vector3(sin(a0), tilt, -cos(a0)).normalized(), Vector3(sin(a1), tilt, -cos(a1)).normalized(), Vector2.ZERO, Vector2.ONE)
	var fl := KeepKit.Sheet.new()
	for i2 in na:
		var p0: Vector3 = at.call(i2, 0) * 1.03
		var p1: Vector3 = at.call((i2 + 1) % na, 0) * 1.03
		p0.y = 0.0
		p1.y = 0.0
		fl.quad(p0, p1, p1.normalized() * floor_hole, p0.normalized() * floor_hole, Vector3.UP, Vector3.UP, Vector2.ZERO, Vector2.ONE)
	b.add_child(sh.shape())
	b.add_child(fl.shape())
	WorldProps.part(b, AshKit.smooth(sh), wall)
	WorldProps.part(b, fl.mesh(), floor_)
	for d2: float in doors:                       # a stone arch in front of each opening
		var o := Vector3(-sin(d2) * rx, 0, cos(d2) * rz)
		var ac := Vector3(cos(d2), 0, sin(d2))
		var pts0 := PackedVector3Array()
		var fat0: Array = []
		for q in 19:
			var u: float = -cos(PI * q / 18.0)
			var v: float = pow(sin(PI * q / 18.0), 0.62)
			var bow: float = 1.0 - (sqrt(maxf(0.0, 1.0 - pow(u * 1.8 / (rx if absf(sin(d2)) < 0.5 else rz), 2.0))))
			pts0.append(o * (0.985 - bow) + ac * u * 1.80 + Vector3(0, v * 3.08 - 0.12 * (1.0 - v), 0))
			fat0.append(Vector2(0.22, 0.36))
		WorldProps.part(b, CanyonKit.weathered(MeshKit.tube(pts0, fat0, 9, o.normalized()), 0.03, c + o, 2.0), _mat("smooth"))
	# a course of stone round the foot, and iron hoops where the roof springs
	for e: Array in [[0.10, 0.13, 0.20, "smooth"], [h * 0.52, 0.09, 0.07, "iron"]]:
		var pts := PackedVector3Array()
		var fat: Array = []
		for i3 in na + 1:
			var am2: float = TAU * i3 / na
			var gap_: bool = float(e[0]) < 2.8 and doors.any(func(d: float) -> bool: return absf(angle_difference(am2, d)) * (rx if absf(sin(d)) < 0.5 else rz) < 1.75)
			if gap_ or i3 == na:
				if i3 == na and not gap_:
					pts.append((at.call(0, 0) as Vector3) * 0.985 + Vector3(0, e[0], 0))
					fat.append(Vector2(e[1], e[2]))
				if pts.size() > 1:
					WorldProps.part(b, MeshKit.tube(pts, fat, 6, Vector3(pts[0].x, 0, pts[0].z).normalized()), _mat(e[3]))
				pts = PackedVector3Array()
				fat = []
				continue
			pts.append((at.call(i3 % na, 0) as Vector3) * 0.985 + Vector3(0, e[0], 0))
			fat.append(Vector2(e[1], e[2]))
	return b


## A vaulted way from a to b (on their floors), wider at each end so as to meet the rooms.
func _way(a: Vector3, b2: Vector3, wide: float = 1.35, high: float = 2.75) -> void:
	var b := WorldProps.body(self, a)
	b.set_meta("nobake", true)
	var d: Vector3 = b2 - a
	var way: Vector3 = d.normalized()
	var across := Vector3(-way.z, 0, way.x)
	var sh := KeepKit.Sheet.new()
	var fl := KeepKit.Sheet.new()
	var was: Array = []
	var n: int = maxi(6, int(d.length() / 0.7))
	for s in n + 1:
		var f: float = float(s) / n
		var fl_: float = pow(absf(f * 2.0 - 1.0), 8.0)
		var w: float = wide + 0.75 * fl_
		var hh: float = high + 0.65 * fl_
		var row: Array = []
		for q in 17:
			var u: float = -cos(PI * q / 16.0)
			var v: float = pow(sin(PI * q / 16.0), 0.62)
			row.append([d * f + across * u * w + Vector3(0, v * hh - 0.15 * (1.0 - v), 0), (across * -u + Vector3(0, -v, 0)).normalized()])
		if s > 0:
			for q2 in 16:
				sh.quad(was[q2][0], row[q2][0], row[q2 + 1][0], was[q2 + 1][0], was[q2][1], row[q2][1], Vector2.ZERO, Vector2.ONE)
			fl.quad((was[0][0] as Vector3) * Vector3(1, 0, 1) + Vector3(0, 0.004, 0), (row[0][0] as Vector3) * Vector3(1, 0, 1) + Vector3(0, 0.004, 0), (row[16][0] as Vector3) * Vector3(1, 0, 1) + Vector3(0, 0.004, 0), (was[16][0] as Vector3) * Vector3(1, 0, 1) + Vector3(0, 0.004, 0), Vector3.UP, Vector3.UP, Vector2.ZERO, Vector2.ONE)
		was = row
	b.add_child(sh.shape())
	b.add_child(fl.shape())
	WorldProps.part(b, AshKit.smooth(sh), _mat("gh_brick"))
	WorldProps.part(b, fl.mesh(), _mat("gh_floor"))
	for e: float in [0.5]:                 # a rib of dressed stone at either end
		var pts := PackedVector3Array()
		var fat: Array = []
		for q3 in 15:
			var u2: float = -cos(PI * q3 / 14.0)
			var v2: float = pow(sin(PI * q3 / 14.0), 0.62)
			pts.append(d * e + across * u2 * (wide + 0.10) + Vector3(0, v2 * (high + 0.06) - 0.1 * (1.0 - v2), 0))
			fat.append(Vector2(0.20, 0.15))
		WorldProps.part(b, MeshKit.tube(pts, fat, 7, way), _mat("smooth"))


## A plug of ash the shape of a way.
func _plug_mesh(wide: float, high: float, deep_: float) -> ArrayMesh:
	var pts: Array = []
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	var n := 18
	for s in 5:
		var z: float = (s / 4.0 - 0.5) * deep_
		var shrink: float = 1.0 - 0.10 * pow(absf(s / 2.0 - 1.0), 3.0)
		for q in n + 1:
			var a: float = PI * q / n
			v.append(Vector3(-cos(a) * wide * shrink, pow(sin(a), 0.62) * high * shrink, z + 0.10 * sin(q * 1.7 + s) * absf(s / 2.0 - 1.0)))
			uv.append(Vector2(float(q) / n, s / 4.0))
	for s2 in 4:
		for q2 in n:
			var i: int = s2 * (n + 1) + q2
			idx.append_array(PackedInt32Array([i, i + n + 1, i + 1, i + 1, i + n + 1, i + n + 2]))
	for side: int in [0, 4]:
		var c: int = v.size()
		v.append(Vector3(0, high * 0.45, (side / 4.0 - 0.5) * deep_ * 1.35))
		uv.append(Vector2(0.5, 0.5))
		for q3 in n:
			var i2: int = side * (n + 1) + q3
			idx.append_array(PackedInt32Array([c, i2, i2 + 1] if side == 0 else [c, i2 + 1, i2]))
		var l: int = side * (n + 1)
		idx.append_array(PackedInt32Array([c, l + n, l] if side == 0 else [c, l, l + n]))
	pts.clear()
	return MeshKit.build(v, uv, idx)


func _box_shape(size: Vector3, at: Vector3) -> CollisionShape3D:
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	cs.position = at
	return cs


## A lamp in a bottle, hung on a chain.
func _bottle(p: Vector3, chain: float, col: Color, energy: float, reach: float) -> void:
	var hold := Node3D.new()
	hold.position = p
	add_child(hold)
	WorldProps.part(hold, MeshKit.tube(PackedVector3Array([Vector3(0, 0.62, 0), Vector3(0, 0.62 + chain, 0)]), [0.014, 0.014], 4), _mat("iron"))
	WorldProps.part(hold, CanyonKit.lathe([[0.0, 0.0], [0.0, 0.15], [0.05, 0.21], [0.28, 0.21], [0.42, 0.09], [0.58, 0.07], [0.62, 0.09], [0.62, 0.05]], 14), AshKit.glass(0.35, col.lerp(Color(0.6, 0.8, 0.75), 0.4))).set_meta("nobake", true)
	var m := Mats.toon(col, {"emission": Color(col.r * 2.2, col.g * 1.6, col.b * 1.3), "outline": 0.0})
	WorldProps.part(hold, MeshKit.column([[0.05, 0.03, 0.03], [0.14, 0.06, 0.06], [0.30, 0.01, 0.01]], 8), m)
	var l := OmniLight3D.new()
	l.light_color = col
	l.light_energy = energy
	l.omni_range = reach
	l.position.y = 0.1
	hold.add_child(l)
	_lamps_.append([l, energy, p.x * 3.0 + p.z])


## Shelves of bottles against a wall, facing +z of `yaw`.
func _shelves(p: Vector3, yaw: float, wide: float, seed_: float) -> void:
	var b := WorldProps.body(self, p, yaw)
	for sx: float in [-1.0, 1.0]:
		WorldProps.box(b, Vector3(0.09, 2.3, 0.42), Vector3(sx * wide * 0.5, 1.15, 0), _mat("beam"), Vector3.ZERO, false, 0.01)
	for k in 4:
		WorldProps.box(b, Vector3(wide, 0.06, 0.42), Vector3(0, 0.25 + k * 0.58, 0), _mat("boards"), Vector3.ZERO, false, 0.01)
	WorldProps.collider(b, Vector3(wide + 0.1, 2.3, 0.45), Vector3(0, 1.15, 0))
	var tints: Array[Color] = [Color(0.42, 0.66, 0.60), Color(0.62, 0.42, 0.20), Color(0.36, 0.50, 0.70), Color(0.55, 0.68, 0.40), Color(0.66, 0.30, 0.26)]
	for c in 5:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var any := false
		for k2 in 4:
			for j in int(wide / 0.27):
				var r: float = AshKit.hash1(seed_ + k2 * 17.0 + j * 3.0)
				if r < 0.18 or int(r * 50.0) % 5 != c:
					continue
				any = true
				var h: float = 0.24 + 0.20 * AshKit.hash1(r * 99.0)
				var w: float = 0.055 + 0.05 * AshKit.hash1(r * 55.0)
				st.append_from(CanyonKit.lathe([[0.0, 0.0], [0.0, w], [h * 0.55, w], [h * 0.74, w * 0.38], [h * 0.97, w * 0.34], [h, w * 0.48], [h, 0.0]], 10), 0, Transform3D(Basis.IDENTITY, Vector3(-wide * 0.5 + 0.18 + j * 0.27, 0.285 + k2 * 0.58, 0.02 * sin(j * 3.0))))
		if any:
			st.index()
			var mi := WorldProps.part(b, st.commit(), AshKit.glass(0.55, tints[c]))
			mi.set_meta("nobake", true)


# ---------------------------------------------------------------- 1. the shop

const BOOK := "This is the shop's order book. These are the last pages:\n---\nMRS PELLOW, NO. 3. One glass for a lamp. Paid.\n\nTHE LIGHTHOUSE. Eleven round windows. Paid with fish.\n\nMR OAKES. One brown glass eye. Collected. He was so happy that he cried.\n---\nNO NAME. One figure made of glass, seven feet tall.\n\nHe brought his own ash for it.\n\nNOT COLLECTED.\n---\nThe same man came back. He says that it looks very much like him, but it is not what he wants anymore.\n\nHe wants us to make it SMALLER."

func _shop() -> void:
	_oval(Vector3.ZERO, 5.6, 4.6, 4.6, [0.0, PI], _mat("gh_plaster"), _mat("gh_boards"))
	_way(Vector3(0, 0, 4.62), Vector3(0, 0, 7.8))
	_way(Vector3(0, 0, -4.62), Vector3(0, 0, -8.88))
	# the street door: daylight round the edges of it
	WorldProps.box(WorldProps.body(self, Vector3(0, 0, 7.5)), Vector3(3.4, 3.8, 0.3), Vector3(0, 1.6, 0), Mats.toon(Color(0.62, 0.61, 0.60), {"emission": Color(0.62, 0.60, 0.58), "outline": 0.0, "rim": 0.0}), Vector3.ZERO, true, 0.0)
	var day := OmniLight3D.new()
	day.light_color = Color(0.86, 0.88, 0.95)
	day.light_energy = 1.8
	day.omni_range = 7.0
	day.position = Vector3(0, 1.7, 5.9)
	add_child(day)
	var b := WorldProps.body(self, Vector3(1.9, 0, -0.9), -0.35)
	WorldProps.box(b, Vector3(3.0, 0.95, 0.75), Vector3(0, 0.47, 0), _mat("boards"), Vector3.ZERO, true, 0.02)
	WorldProps.box(b, Vector3(3.2, 0.08, 0.92), Vector3(0, 0.98, 0), _mat("beam"), Vector3.ZERO, false, 0.01)
	WorldProps.box(b, Vector3(0.62, 0.07, 0.44), Vector3(0.55, 1.05, 0.06), WorldProps.cloth(Color(0.36, 0.16, 0.13)), Vector3(0, 0.2, 0), false, 0.0)
	for sx: float in [-1.0, 1.0]:
		WorldProps.box(b, Vector3(0.28, 0.03, 0.40), Vector3(0.55 + sx * 0.145, 1.10, 0.06 - sx * 0.03), CanyonKit.mat("white"), Vector3(0, 0.2, sx * 0.05), false, 0.0)
	WorldProps.part(b, CanyonKit.lathe([[0.0, 0.0], [0.0, 0.09], [0.02, 0.10], [0.10, 0.06], [0.12, 0.02], [0.14, 0.0]], 12), _mat("brass"), Vector3(-0.35, 1.02, 0.18))
	WorldProps.part(b, WorldProps.ball(), AshKit.glass(0.5, Color(0.5, 0.65, 0.8)), Vector3(-1.05, 1.16, 0.0), Vector3.ONE * 0.14).set_meta("nobake", true)
	WorldProps.plaque(self, b.transform * Vector3(0.55, 1.1, 0.75), "Read the order book", BOOK, 1.9)
	WorldProps.plaque(self, b.transform * Vector3(-0.75, 1.1, 0.75), "Ring the bell", func() -> String:
		Sfx.play("ring", -4.0, 1.5)
		return "You ring the little bell.\n---\nSomewhere under the floor, someone pushes back a chair." if not done("order") else "You ring the little bell.\n\nNobody comes.", 1.7)
	_shelves(Vector3(-4.55, 0, 0.3), PI * 0.5, 2.7, 3.0)
	_shelves(Vector3(4.75, 0, 0.9), -PI * 0.5, 2.4, 11.0)
	_shelves(Vector3(-2.9, 0, -3.35), 0.55, 1.9, 23.0)
	# panes stacked against the wall, and the notice
	for k in 5:
		var pane := WorldProps.box(WorldProps.body(self, Vector3(-3.6 + k * 0.10, 0.75, 2.55 + k * 0.07), 2.55), Vector3(1.05, 1.45, 0.035), Vector3.ZERO, AshKit.glass(0.34), Vector3(-0.16, 0, 0), k == 4, 0.0)
		pane.set_meta("nobake", true)
	var nb := WorldProps.body(self, Vector3(2.95, 1.85, -3.72), -0.62)
	WorldProps.box(nb, Vector3(1.0, 0.75, 0.06), Vector3.ZERO, _mat("boards"), Vector3(0, 0, 0.03), false, 0.01)
	WorldProps.box(nb, Vector3(0.82, 0.58, 0.02), Vector3(0, 0, 0.04), CanyonKit.mat("white"), Vector3(0, 0, 0.03), false, 0.0)
	for k2 in 4:
		WorldProps.box(nb, Vector3(0.62 - 0.12 * (k2 % 2), 0.035, 0.01), Vector3(-0.02, 0.18 - k2 * 0.12, 0.055), _mat("dark"), Vector3(0, 0, 0.03), false, 0.0)
	WorldProps.plaque(self, Vector3(2.55, 1.2, -3.0), "Read the notice", "RULES OF THE GLASSHOUSE\n\n1. Do not dig in the ash. It just comes back.\n2. BAKE it with one big burst of fire. It turns into glass.\n3. Light can shine through the glass.\n4. If the glass is in your way, BREAK it. Jump, and hit it from above.\n5. Please sweep up afterward.", 1.9)
	_bottle(Vector3(-1.6, 2.7, 0.9), 1.6, Color(1.0, 0.74, 0.42), 2.6, 9.0)
	_bottle(Vector3(3.3, 2.7, -1.9), 1.0, Color(0.70, 0.90, 0.85), 1.5, 7.0)
	plug = AshBake.new("plug", _plug_mesh(1.38, 2.78, 1.7), _box_shape(Vector3(2.9, 3.0, 1.5), Vector3(0, 1.5, 0)), Vector3(0, 1.2, 0))
	plug.position = Vector3(0, -0.02, -6.6)
	add_child(plug)
	plug.changed.connect(func(s: int) -> void:
		if s == AshBake.GLASS and not GameState.flag("al_bake_told"):
			GameState.flags["al_bake_told"] = true
			tell("The ash turns red, then white, and then it is clear like a window.\n---\nFlick: \"You made glass!\"")
		elif s == AshBake.OPEN:
			mark("plug"))
	spots["plug"] = Vector3(0, 0.2, -4.7)
	pots([Vector3(3.6, 0, 2.5), Vector3(4.1, 0, 1.9 + 0.9)])


# ---------------------------------------------------------------- 2. the kiln

func _kiln() -> void:
	_oval(KILN, 8.6, 8.6, 13.0, [0.0, PI * 0.5, PI, -PI * 0.5], _mat("gh_brick"), _mat("gh_floor"), 0.0, 1.5)
	_way(KILN + Vector3(-8.62, 0, 0), WEST + Vector3(6.42, 0, 0))
	_way(KILN + Vector3(8.62, 0, 0), EAST + Vector3(-6.42, 0, 0))
	_way(KILN + Vector3(0, 0, -8.62), NORTH + Vector3(0, 0, 9.02))
	# day, a long way up
	var sky := WorldProps.part(self, MeshKit.column([[0.0, 1.9, 1.9], [0.05, 1.9, 1.9]], 20), Mats.toon(Color(0.9, 0.9, 0.92), {"emission": Color(2.4, 2.4, 2.5), "outline": 0.0, "rim": 0.0}), KILN + Vector3(0, 13.1, 0))
	sky.set_meta("nobake", true)
	CanyonKit.light_shaft(self, KILN + Vector3(0, 13.0, 0), KILN + Vector3(0, 1.6, 0), 1.3, 0.75, Color(0.92, 0.94, 1.0))
	var sun := SpotLight3D.new()
	sun.position = KILN + Vector3(0, 12.5, 0)
	sun.rotation.x = -PI * 0.5
	sun.light_color = Color(0.90, 0.94, 1.0)
	sun.light_energy = 9.0
	sun.spot_range = 15.0
	sun.spot_angle = 17.0
	sun.shadow_enabled = true
	add_child(sun)
	# the mirror, on a stand, on a ring that is marked where it has been turned to most
	var b := WorldProps.body(self, KILN)
	WorldProps.part(b, MeshKit.column([[0.0, 1.25, 1.25], [0.14, 1.20, 1.20], [0.18, 1.0, 1.0]], 28), _mat("smooth"))
	WorldProps.part(b, MeshKit.ring(1.05, 1.05, Vector2(0.035, 0.03), 32, 6), _mat("brass"), Vector3(0, 0.19, 0))
	for k in 4:
		WorldProps.part(b, MeshKit.gem(4, 0.5, 0.2, 0.2, 0.1), _mat("brass"), Vector3(sin(k * PI * 0.5) * 1.05, 0.20, cos(k * PI * 0.5) * 1.05), Vector3.ONE * 0.16)
	WorldProps.part(b, MeshKit.column([[0.18, 0.26, 0.26], [0.30, 0.13, 0.13], [0.95, 0.09, 0.09], [1.02, 0.14, 0.14]], 12), _mat("iron"))
	WorldProps.cyl(b, 1.2, 0.18)
	WorldProps.cyl(b, 0.5, 1.9)
	mirror = Node3D.new()
	mirror.position = KILN + Vector3(0, 1.62, 0)
	mirror.set_meta("nobake", true)
	add_child(mirror)
	WorldProps.part(mirror, MeshKit.tube(MeshKit.bezier(Vector3(-0.74, 0, 0), Vector3(-0.72, -0.85, 0), Vector3(0.72, -0.85, 0), Vector3(0.74, 0, 0), 12), _even(13, 0.045), 6), _mat("iron"))
	var tilt := Node3D.new()
	tilt.rotation.x = -PI * 0.25
	mirror.add_child(tilt)
	WorldProps.part(tilt, MeshKit.ring(0.66, 0.66, Vector2(0.07, 0.06), 30, 7), _mat("brass"), Vector3.ZERO, Vector3.ONE, Vector3(PI * 0.5, 0, 0))
	WorldProps.part(tilt, MeshKit.column([[-0.03, 0.64, 0.64], [0.03, 0.64, 0.64]], 30), Mats.toon(Color(0.80, 0.86, 0.90), {"emission": Color(0.75, 0.80, 0.88), "outline": 0.0, "spec": 1.0}), Vector3.ZERO, Vector3.ONE, Vector3(PI * 0.5, 0, 0))
	_beam_mat = ShaderMaterial.new()
	_beam_mat.shader = load("res://shaders/canyon_shaft.gdshader")
	_beam_mat.set_shader_parameter("tint", Color(0.95, 0.96, 1.0))
	_beam = WorldProps.part(self, MeshKit.tube(PackedVector3Array([Vector3.ZERO, Vector3(0, 0, 1)]), [0.42, 0.42], 16, Vector3.RIGHT, false, false), _beam_mat, KILN + Vector3(0, 1.62, 0))
	_beam.set_meta("nobake", true)
	_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var it := Interactable.new("Turn the mirror", 2.6, turn)
	it.position = KILN + Vector3(0, 1.1, 0)
	add_child(it)
	spots["mirror"] = KILN + Vector3(0.9, 0.2, 1.7)
	# two shutters that open for light, and the round window beside each that has silted up
	for e: Array in [["west", Vector3(-8.5, 0, -17.5), 1.0], ["east", Vector3(8.5, 0, -17.5), -1.0]]:
		_shutter(e[0], e[1], e[2])
	# the furnace, cold; pipes, a bench, a trough
	var fb := WorldProps.body(self, KILN + Vector3(-4.7, 0, 4.7), -PI * 0.25 + PI)
	WorldProps.part(fb, CanyonKit.weathered(CanyonKit.lathe([[0.0, 1.55], [0.9, 1.50], [1.7, 1.15], [2.2, 0.62], [2.5, 0.50], [3.6, 0.42]], 22), 0.05, fb.position, 2.0), _mat("gh_brick"))
	WorldProps.part(fb, MeshKit.ring(0.40, 0.40, Vector2(0.12, 0.16), 20, 7), _mat("smooth"), Vector3(0, 0.98, 1.42), Vector3.ONE, Vector3(PI * 0.5, 0, 0))
	WorldProps.part(fb, MeshKit.column([[-0.04, 0.38, 0.38], [0.04, 0.38, 0.38]], 18), _mat("dark"), Vector3(0, 0.98, 1.45), Vector3.ONE, Vector3(PI * 0.5, 0, 0))
	WorldProps.cyl(fb, 1.5, 2.2)
	for k2 in 5:
		WorldProps.part(self, AshKit.tube(KILN + Vector3(5.6 + 0.18 * k2, 0.02, 5.0 - 0.2 * k2), KILN + Vector3(5.95 + 0.10 * k2, 2.0, 5.55 - 0.18 * k2), 0.022, 0.022, 5), _mat("iron"))
	var bench := WorldProps.body(self, KILN + Vector3(5.0, 0, -4.4), 0.75)
	WorldProps.box(bench, Vector3(2.2, 0.10, 0.8), Vector3(0, 0.80, 0), _mat("boards"), Vector3.ZERO, false, 0.01)
	WorldProps.collider(bench, Vector3(2.2, 0.85, 0.8), Vector3(0, 0.42, 0))
	for sx: float in [-1.0, 1.0]:
		WorldProps.box(bench, Vector3(0.12, 0.78, 0.7), Vector3(sx * 0.95, 0.39, 0), _mat("beam"), Vector3.ZERO, false, 0.01)
	for k3 in 4:
		WorldProps.part(bench, WorldProps.ball(), AshKit.glass(0.5, [Color(0.5, 0.7, 0.65), Color(0.7, 0.5, 0.25), Color(0.4, 0.55, 0.75), Color(0.6, 0.7, 0.4)][k3]), Vector3(-0.75 + k3 * 0.48, 0.99, 0.05 * sin(k3 * 3.0)), Vector3.ONE * (0.10 + 0.025 * k3)).set_meta("nobake", true)
	WorldProps.plaque(self, KILN + Vector3(2.3, 1.2, 0.6), "Look at the mirror", "This is a big mirror on a stand that turns. Daylight comes down from above, and the mirror sends it across the room.\n\nThere is a round hole next to each of the side doors. Both of them are full of ash.", 1.5)
	_bottle(KILN + Vector3(-5.6, 3.0, -3.4), 5.0, Color(1.0, 0.66, 0.36), 2.4, 10.0)
	_bottle(KILN + Vector3(5.4, 3.2, 3.2), 5.0, Color(1.0, 0.70, 0.40), 2.0, 10.0)
	pots([KILN + Vector3(-3.0, 0, 6.9), KILN + Vector3(6.9, 0, -2.6), KILN + Vector3(-6.9, 0, -2.8)])
	# the far door, and its two locks
	north = StaticBody3D.new()
	north.position = Vector3(0, 0, -27.4)
	north.set_meta("nobake", true)
	add_child(north)
	WorldProps.box(north, Vector3(2.9, 2.9, 0.30), Vector3(0, 1.45, 0), _mat("boards"), Vector3.ZERO, true, 0.01)
	for y: float in [0.5, 1.45, 2.4]:
		WorldProps.box(north, Vector3(2.95, 0.16, 0.40), Vector3(0, y, 0), _mat("iron"), Vector3.ZERO, false, 0.0)
	for sx2: float in [-1.0, 1.0]:
		WorldProps.box(north, Vector3(0.36, 0.42, 0.20), Vector3(sx2 * 0.42, 1.45, 0.27), _mat("brass"), Vector3.ZERO, false, 0.02)
		WorldProps.part(north, MeshKit.tube(MeshKit.bezier(Vector3(sx2 * 0.42 - 0.12, 1.62, 0.27), Vector3(sx2 * 0.42 - 0.12, 1.95, 0.27), Vector3(sx2 * 0.42 + 0.12, 1.95, 0.27), Vector3(sx2 * 0.42 + 0.12, 1.62, 0.27), 8), _even(9, 0.032), 6), _mat("iron"))
		WorldProps.box(north, Vector3(0.05, 0.12, 0.02), Vector3(sx2 * 0.42, 1.42, 0.38), _mat("dark"), Vector3.ZERO, false, 0.0)
	north_inter = Interactable.new("Try the two locks", 2.6, _try_north)
	north_inter.position = Vector3(0, 1.1, 0.9)
	north.add_child(north_inter)
	spots["north"] = Vector3(0, 0.2, -25.8)


static func _even(n: int, r: float) -> Array:
	var out: Array = []
	for k in n:
		out.append(r)
	return out


func _shutter(id: String, at: Vector3, side: float) -> void:
	# it stands a little way down the passage; the round window is through the wall beside the opening
	var d := StaticBody3D.new()
	d.position = at + Vector3(-side * 1.9, 0, 0)
	d.set_meta("nobake", true)
	d.set_meta("base_y", 0.0)
	add_child(d)
	for k in 7:
		WorldProps.box(d, Vector3(0.16, 0.40, 2.75), Vector3(0, 0.21 + k * 0.405, 0), _mat("iron"), Vector3(0, 0, 0.10 * (1 if k % 2 == 0 else -1)), false, 0.01)
	d.add_child(_box_shape(Vector3(0.3, 2.9, 2.9), Vector3(0, 1.45, 0)))
	shutters[id] = d
	var b := WorldProps.body(self, at + Vector3(-side * 0.95, 1.62, 0))
	# (the window is set in the lintel's own frame, standing in the middle of the way: a brass collar on two legs)
	var disc: Mesh = MeshKit.column([[-0.10, 0.50, 0.50], [0.10, 0.50, 0.50]], 26)
	var spun := SurfaceTool.new()
	spun.begin(Mesh.PRIMITIVE_TRIANGLES)
	spun.append_from(disc, 0, Transform3D(Basis(Vector3(0, 0, 1), PI * 0.5), Vector3.ZERO))
	WorldProps.part(b, MeshKit.ring(0.56, 0.56, Vector2(0.09, 0.15), 30, 8), _mat("brass"), Vector3.ZERO, Vector3.ONE, Vector3(0, 0, PI * 0.5))
	for sz: float in [-1.0, 1.0]:
		WorldProps.part(b, AshKit.tube(Vector3(0, 0, sz * 0.58), Vector3(0, -1.62, sz * 0.95), 0.06, 0.08, 7), _mat("iron"))
		WorldProps.part(b, AshKit.tube(Vector3(0, 0.1, sz * 0.58), Vector3(0, 0.55, sz * 1.42), 0.05, 0.05, 7), _mat("iron"))
	WorldProps.collider(b, Vector3(0.22, 2.2, 0.35), Vector3(0, -0.5, 0.95))
	WorldProps.collider(b, Vector3(0.22, 2.2, 0.35), Vector3(0, -0.5, -0.95))
	WorldProps.collider(b, Vector3(0.22, 1.1, 1.9), Vector3(0, -1.10, 0))
	WorldProps.collider(b, Vector3(0.22, 1.3, 2.4), Vector3(0, 1.15, 0))
	var p := AshBake.new(id, spun.commit(), _box_shape(Vector3(0.24, 1.0, 1.0), Vector3.ZERO))
	p.runs = true
	p.hear = 3.9
	p.position = b.position
	add_child(p)
	p.changed.connect(func(_s: int) -> void: _light())
	ports[id] = p
	d.set_meta("frame", b)
	spots["port_" + id] = at + Vector3(side * 1.5, 0.2, 0)


## The shutter goes up into the roof, and the little window goes with it.
func _open_shutter(id: String, now: bool = false) -> void:
	var d: StaticBody3D = shutters[id]
	var all: Array = [d, d.get_meta("frame"), ports[id]]
	if not now:
		Sfx.play("stone", -5.0, 1.2)
	for n: StaticBody3D in all:
		if now:
			n.position.y += 3.1
			n.collision_layer = 0
			n.visible = false
			continue
		var tw := create_tween()
		tw.tween_interval(0.7)
		tw.tween_property(n, "position:y", n.position.y + 3.1, 1.6).set_trans(Tween.TRANS_SINE)
		tw.tween_callback(func() -> void:
			n.collision_layer = 0
			n.visible = false)


func turn() -> void:
	if _turning:
		return
	_turning = true
	aim = (aim + 1) % 4
	Sfx.play("stone", -10.0, 1.7)
	var tw := create_tween()
	tw.tween_property(mirror, "rotation:y", mirror.rotation.y - PI * 0.5, 0.55).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func() -> void:
		_turning = false
		_light())


## Where the light gets to.
func _light() -> void:
	var id: String = ["", "west", "", "east"][aim]
	if id == "" or done(id) or (ports[id] as AshBake).state != AshBake.GLASS:
		return
	mark(id)
	(ports[id] as AshBake).runs = true
	_open_shutter(id)
	tell("The light shines through the new glass and into the hole on the other side. The door opens.\n---\nFlick: \"That door opens when the sun shines on it! That's so clever!\"")


func _reach() -> float:
	match aim:
		1, 3:
			var id: String = "west" if aim == 1 else "east"
			var p: AshBake = ports[id]
			return 9.35 if p.state == AshBake.ASH else (10.4 if not done(id) else 21.0)
		2:
			return 9.6 if not done("north") else 24.0
	return 9.6


# ---------------------------------------------------------------- 3. the samples

func _samples() -> void:
	_oval(WEST, 6.4, 5.6, 5.6, [-PI * 0.5], _mat("gh_plaster_blue"), _mat("gh_floor"), 2.3)
	# sheets of glass hung up to be looked at
	for e: Array in [[-3.6, -2.7, 0.4, Color(0.50, 0.70, 0.64)], [-4.4, 1.2, 1.3, Color(0.70, 0.48, 0.24)], [-1.6, 3.7, 2.6, Color(0.42, 0.55, 0.74)], [1.8, -3.9, -0.4, Color(0.60, 0.70, 0.42)], [-1.5, -4.2, 0.1, Color(0.72, 0.36, 0.32)]]:
		var p: Vector3 = WEST + Vector3(e[0], 1.75, e[1])
		var b := WorldProps.body(self, p, e[2])
		WorldProps.box(b, Vector3(1.25, 1.75, 0.05), Vector3.ZERO, AshKit.glass(0.38, e[3]), Vector3.ZERO, true, 0.0).set_meta("nobake", true)
		for sx: float in [-1.0, 1.0]:
			WorldProps.part(b, MeshKit.tube(PackedVector3Array([Vector3(sx * 0.5, 0.86, 0), Vector3(sx * 0.42, 3.1, 0)]), [0.012, 0.012], 4), _mat("iron"))
	# the pit: ash, level with the floor
	WorldProps.part(self, MeshKit.ring(2.36, 2.36, Vector2(0.16, 0.11), 44, 7), _mat("smooth"), WEST + Vector3(0, 0.02, 0))
	var cs := CollisionShape3D.new()
	var cy := CylinderShape3D.new()
	cy.radius = 2.32
	cy.height = 0.26
	cs.shape = cy
	cs.position.y = -0.11
	pit = AshBake.new("pit", MeshKit.column([[-0.24, 2.30, 2.30], [-0.02, 2.32, 2.32], [0.015, 2.20, 2.20]], 40), cs, Vector3(0, 0.1, 0))
	pit.hear = 3.8
	pit._mat.set_shader_parameter("clear_", 0.05)
	pit._mat.set_shader_parameter("tint", Color(0.30, 0.42, 0.42))
	pit.position = WEST
	add_child(pit)
	pit.changed.connect(func(s: int) -> void:
		if s == AshBake.GLASS:
			sitter.visible = true
			get_tree().create_timer(2.2).timeout.connect(func() -> void:
				if pit.state == AshBake.GLASS:
					tell("Now you can see through the floor. There is a room underneath, with a chair in it. Someone very tall is sitting there.\n\nHe is looking up at you.\n---\nFlick: \"Don't break it! Please, please don't break it!\"\n---\nFlick: \"Oh. But there's a chest down there.\""))
		elif s == AshBake.OPEN:
			sitter.visible = false
			mark("pit")
			get_tree().create_timer(1.6).timeout.connect(func() -> void: tell("The chair is empty.\n---\nFlick: \"But he was just here! We both saw him!\"")))
	WorldProps.plaque(self, WEST + Vector3(3.0, 0.9, 1.4), "Look at the floor", func() -> String:
		return ["There is a big round hole in the floor, filled with ash. Someone has written in it with a finger: PLEASE DO NOT.", "The floor is clear like water now.", "There is a round hole with broken glass around it. Cold air comes up out of it."][pit.state], 1.8)
	spots["pit"] = WEST + Vector3(3.0, 0.2, 0)
	# and what is under it
	var u := WEST + Vector3(0, DEEP, 0)
	var lb := WorldProps.body(self, u)
	lb.set_meta("nobake", true)
	var sh := KeepKit.Sheet.new()
	var na := 48
	var prof: Array = [[0.0, 4.8], [1.5, 4.9], [2.8, 4.7], [3.9, 4.0], [4.7, 3.2], [5.2, 2.75], [5.6, 2.55], [5.92, 2.50]]
	for j in prof.size() - 1:
		for i in na:
			var a0: float = TAU * i / na
			var a1: float = TAU * (i + 1) / na
			var q := func(a: float, k: int) -> Vector3: return Vector3(cos(a), 0, sin(a)) * float(prof[k][1]) * (1.0 + 0.015 * sin(a * 7.0 + k)) + Vector3(0, prof[k][0], 0)
			sh.quad(q.call(a0, j), q.call(a1, j), q.call(a1, j + 1), q.call(a0, j + 1), Vector3(-cos(a0), -0.2 * j, -sin(a0)).normalized(), Vector3(-cos(a1), -0.2 * j, -sin(a1)).normalized(), Vector2.ZERO, Vector2.ONE)
	lb.add_child(sh.shape())
	WorldProps.part(lb, AshKit.smooth(sh), _mat("gh_brick"))
	WorldProps.part(lb, MeshKit.column([[-0.3, 5.1, 5.1], [0.0, 5.1, 5.1]], 40), _mat("gh_floor"))
	WorldProps.cyl(lb, 5.1, 0.4, Vector3(0, -0.4, 0))
	var chair := WorldProps.body(self, u + Vector3(-1.4, 0, 0), PI * 0.5)
	WorldProps.part(chair, AshKit.chair(4), _mat("beam"), Vector3.ZERO, Vector3.ONE * 1.5)
	WorldProps.collider(chair, Vector3(0.95, 1.0, 0.95), Vector3(0, 0.5, 0))
	sitter = Node3D.new()
	sitter.position = chair.position
	sitter.rotation.y = PI * 0.5
	sitter.visible = false
	sitter.set_meta("nobake", true)
	add_child(sitter)
	_sitter(sitter)
	var cold := OmniLight3D.new()
	cold.light_color = Color(0.62, 0.78, 1.0)
	cold.light_energy = 6.0
	cold.omni_range = 9.0
	cold.position = u + Vector3(1.6, 3.6, 1.4)
	add_child(cold)
	var chest := key_chest(u + Vector3(0.4, 0, -3.2), 0.0, false, "key_w")
	chest.name = "ChestW"
	WorldProps.plaque(self, u + Vector3(-1.4, 1.2, 0) + Vector3(1.1, 0, 0.7), "Look at the chair", "The seat is icy cold.\n\nThere are two long footprints in the ash in front of it, where somebody stood up.", 1.6)
	# the draught that comes up through the hole will carry wings
	var w := Wind.new(Vector3(3.4, 7.4, 3.4), Vector3(0, 5.2, 0), Color(0.78, 0.84, 0.95))
	w.position = u + Vector3(0.6, 3.9, 0.0)
	add_child(w)
	w.on = false
	w.strength = 0.0
	pit.set_meta("wind", w)
	spots["under"] = u + Vector3(0.6, 0.2, 0.4)
	spots["chest_w"] = u + Vector3(0.4, 0.2, -1.9)
	_bottle(WEST + Vector3(-2.8, 2.9, 0.2), 1.9, Color(0.72, 0.88, 1.0), 2.2, 9.0)
	_bottle(WEST + Vector3(3.4, 2.7, -2.4), 2.0, Color(1.0, 0.72, 0.42), 1.7, 8.0)


## He sits the way he sat under the Snag.
func _sitter(n: Node3D) -> void:
	var m: ShaderMaterial = _mat("grey_one")
	WorldProps.part(n, CanyonKit.weathered(MeshKit.column([[0.72, 0.40, 0.30], [1.2, 0.33, 0.26], [1.75, 0.40, 0.26], [1.95, 0.30, 0.20], [2.05, 0.11, 0.11], [2.14, 0.10, 0.10]], 16), 0.03, Vector3.ZERO, 3.0), m, Vector3(0, 0, -0.12))
	var hd := Node3D.new()
	hd.position = Vector3(0, 2.18, -0.10)
	n.add_child(hd)
	n.set_meta("head", hd)
	WorldProps.part(hd, MeshKit.column([[-0.10, 0.09, 0.10], [0.05, 0.155, 0.17], [0.22, 0.17, 0.19], [0.36, 0.12, 0.14], [0.42, 0.03, 0.03]], 14), m)
	for sx: float in [-1.0, 1.0]:
		WorldProps.part(hd, WorldProps.ball(), _mat("dark"), Vector3(sx * 0.065, 0.16, 0.155), Vector3(0.030, 0.042, 0.03))
	for k in 6:
		var a: float = TAU * k / 6.0 + 0.3
		var o := Vector3(cos(a), 0, sin(a))
		WorldProps.part(hd, MeshKit.tube(PackedVector3Array([o * 0.13 + Vector3(0, 0.32, 0), o * 0.18 + Vector3(0, 0.50, 0), o * 0.22 + Vector3(0, 0.66 + 0.12 * (k % 2), 0)]), [0.036, 0.024, 0.005], 5), m)
	for sx2: float in [-1.0, 1.0]:
		WorldProps.part(n, MeshKit.tube(PackedVector3Array([Vector3(sx2 * 0.18, 0.86, 0.0), Vector3(sx2 * 0.24, 0.90, 0.55), Vector3(sx2 * 0.26, 0.55, 0.78), Vector3(sx2 * 0.27, 0.05, 0.80)]), [0.20, 0.17, 0.14, 0.11], 9), m)
		WorldProps.part(n, MeshKit.round_box(Vector3(0.20, 0.10, 0.42), 0.05), m, Vector3(sx2 * 0.27, 0.05, 0.92))
		WorldProps.part(n, MeshKit.tube(PackedVector3Array([Vector3(sx2 * 0.38, 1.80, -0.10), Vector3(sx2 * 0.50, 1.42, -0.02), Vector3(sx2 * 0.50, 1.24, 0.12), Vector3(sx2 * 0.48, 1.24, 0.62)]), [0.13, 0.105, 0.10, 0.05], 8), m)


# ---------------------------------------------------------------- 4. the eyes

const PANELS: Array = [[-2.45, "noses"], [-0.75, "stones"], [0.62, "key"], [2.35, "nobody"]]

func _eyes_room() -> void:
	_oval(EAST, 6.4, 5.6, 5.2, [PI * 0.5], _mat("gh_plaster_rose"), _mat("gh_floor"))
	# four cupboards let into the wall, all of them stopped up. Bearings from south, going west (so east is minus)
	for i in PANELS.size():
		var a: float = float(PANELS[i][0]) - PI * 0.5 + (0.0 if i != 0 else 0.0)
		var way := Vector3(-sin(a), 0, cos(a))
		var p: Vector3 = EAST + Vector3(way.x * 5.75, 0, way.z * 4.95)
		var yaw: float = atan2(-way.x, -way.z)
		var b := WorldProps.body(self, p, yaw)
		for sx: float in [-1.0, 1.0]:
			WorldProps.box(b, Vector3(0.28, 2.3, 0.95), Vector3(sx * 0.80, 1.15, 0.14), _mat("beam"), Vector3.ZERO, true, 0.01)
		WorldProps.box(b, Vector3(1.95, 0.24, 1.05), Vector3(0, 2.38, 0.14), _mat("beam"), Vector3.ZERO, true, 0.01)
		WorldProps.box(b, Vector3(1.5, 2.3, 0.08), Vector3(0, 1.15, -0.30), _mat("dark"), Vector3.ZERO, true, 0.0)
		var bk := AshBake.new("panel%d" % i, MeshKit.round_box(Vector3(1.36, 2.24, 0.34), 0.05, 0.06, 7 + i), _box_shape(Vector3(1.36, 2.24, 0.34), Vector3.ZERO))
		bk.position = b.transform * Vector3(0, 1.13, 0.42)
		bk.rotation.y = yaw
		add_child(bk)
		panels.append(bk)
		spots["panel%d" % i] = b.transform * Vector3(0, 0.2, 1.9)
		match str(PANELS[i][1]):
			"noses":
				for k in 9:
					WorldProps.part(b, MeshKit.tube(PackedVector3Array([Vector3(0, 0.09, 0), Vector3(0, 0.0, 0.07), Vector3(0, -0.05, 0.03)]), [0.018, 0.034, 0.012], 7), _mat("bone"), Vector3(-0.45 + (k % 3) * 0.45, 0.8 + (k / 3) * 0.5, -0.20))
				bk.changed.connect(func(s: int) -> void:
					if s == AshBake.OPEN:
						tell("There are nine glass noses here, on hooks.\n---\nFlick: \"Why would anybody need nine noses?\""))
			"stones":
				bk.changed.connect(func(s: int) -> void:
					if s == AshBake.OPEN and not GameState.flag("al_s_eyes"):
						GameState.flags["al_s_eyes"] = true
						GameState.add_sunstones(25)
						Sfx.play("pickup", -6.0)
						tell("You find a jar with the word HOLIDAYS on it. There are 25 SUNSTONES inside."))
			"key":
				var c := key_chest(b.transform * Vector3(0, 0.0, -0.01), yaw, false, "key_e")
				c.name = "ChestE"
				c.scale = Vector3.ONE * 0.72
				c._inter.enabled = false              # (not through the ash)
				c.visible = false
				set_meta("chest_e", c)
				spots["chest_e"] = b.transform * Vector3(0, 0.2, 1.35)
				bk.changed.connect(func(s: int) -> void:
					c.visible = s != AshBake.ASH
					if s == AshBake.OPEN:
						c._inter.enabled = not c.taken
						mark("east_key"))
			"nobody":
				bk.changed.connect(func(s: int) -> void:
					if s == AshBake.OPEN:
						var g := FoeGloam.new(true)
						g.position = b.transform * Vector3(0, 0.05, 1.2)
						add_child(g)
						tell("There is only a shadow in this one.\n---\nThen the shadow climbs down.")
						Sfx.play("wisp", -8.0, 0.6))
	# and shelf on shelf of eyes
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var paint := func(m: Mesh, xf: Transform3D, col: Color) -> void:
		var arr: Array = m.surface_get_arrays(0)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		for i2: int in arr[Mesh.ARRAY_INDEX]:
			st.set_color(col)
			st.set_normal((xf.basis * n[i2]).normalized())
			st.add_vertex(xf * v[i2])
	paint.call(WorldProps.ball(), Transform3D(Basis.from_scale(Vector3.ONE * 0.115), Vector3.ZERO), Color(0.93, 0.92, 0.88))
	paint.call(WorldProps.ball(), Transform3D(Basis.from_scale(Vector3(0.066, 0.066, 0.030)), Vector3(0, 0, 0.094)), Color(0.28, 0.44, 0.42))
	paint.call(WorldProps.ball(), Transform3D(Basis.from_scale(Vector3(0.032, 0.032, 0.020)), Vector3(0, 0, 0.114)), Color(0.02, 0.02, 0.03))
	var em := StandardMaterial3D.new()
	em.vertex_color_use_as_albedo = true
	em.vertex_color_is_srgb = true
	em.roughness = 0.12
	em.metallic_specular = 0.8
	var key_at: Vector3 = spots["panel2"]
	for s in 3:                                 # three tall racks between the cupboards
		var a2: float = [-1.62, -0.06, 1.50][s] - PI * 0.5
		var way2 := Vector3(-sin(a2), 0, cos(a2))
		var p2: Vector3 = EAST + Vector3(way2.x * 5.95, 0, way2.z * 5.15)
		var b2 := WorldProps.body(self, p2, atan2(-way2.x, -way2.z))
		for sx2: float in [-1.0, 1.0]:
			WorldProps.box(b2, Vector3(0.08, 2.7, 0.36), Vector3(sx2 * 1.0, 1.35, 0.1), _mat("beam"), Vector3.ZERO, false, 0.0)
		WorldProps.collider(b2, Vector3(2.1, 2.7, 0.4), Vector3(0, 1.35, 0.1))
		for r in 5:
			WorldProps.box(b2, Vector3(1.96, 0.05, 0.34), Vector3(0, 0.55 + r * 0.46, 0.1), _mat("boards"), Vector3.ZERO, false, 0.0)
			for k2 in 6:
				if AshKit.hash1(s * 31.0 + r * 7.0 + k2) < 0.10:
					continue
				_eye_at.append([b2.transform * Vector3(-0.80 + k2 * 0.32, 0.69 + r * 0.46, 0.14), s == 1 and r == 2])
	spots["odd_row"] = EAST + Vector3(2.4, 0.2, 0.2)
	_eyes = MultiMesh.new()
	_eyes.transform_format = MultiMesh.TRANSFORM_3D
	_eyes.mesh = st.commit()
	_eyes.instance_count = _eye_at.size()
	for i3 in _eye_at.size():
		_eyes.set_instance_transform(i3, Transform3D(Basis.IDENTITY, _eye_at[i3][0]))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = _eyes
	mmi.material_override = em
	add_child(mmi)
	set_meta("key_at", key_at + Vector3(0, 0.9, 0))
	WorldProps.plaque(self, EAST + Vector3(3.6, 1.2, 0.3), "Look at the eyes", "There are rows of glass eyes here, in every color. All of them turn to look at you.\n---\nBut one row in the middle does not look at you. All six of those eyes are looking along the wall, at the same place.\n---\nFlick: \"What are those ones looking at?\"", 1.9)
	var tb := WorldProps.body(self, EAST + Vector3(-0.4, 0, 0))
	WorldProps.box(tb, Vector3(1.7, 0.09, 1.0), Vector3(0, 0.80, 0), _mat("boards"), Vector3.ZERO, false, 0.01)
	WorldProps.collider(tb, Vector3(1.7, 0.85, 1.0), Vector3(0, 0.42, 0))
	for sx3: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			WorldProps.box(tb, Vector3(0.09, 0.78, 0.09), Vector3(sx3 * 0.74, 0.39, sz * 0.40), _mat("beam"), Vector3.ZERO, false, 0.0)
	for k3 in 6:
		WorldProps.part(tb, WorldProps.ball(), Mats.toon(Color(0.90, 0.89, 0.85), {"outline": 0.004, "spec": 0.8}), Vector3(-0.6 + 0.22 * k3, 0.93, 0.2 * sin(k3 * 2.0)), Vector3.ONE * 0.085)
	_bottle(EAST + Vector3(0.6, 2.8, 0.3), 1.8, Color(1.0, 0.80, 0.56), 2.8, 10.0)


# ---------------------------------------------------------------- 5. the annealing hall

func _hall() -> void:
	_oval(NORTH, 9.6, 9.0, 8.2, [0.0], _mat("gh_brick"), _mat("gh_floor"))
	# ovens all round, where things were left to cool slowly; one still has a glow in it
	for k in 7:
		var a: float = PI + (k - 3) * 0.62
		var way := Vector3(-sin(a), 0, cos(a))
		var p: Vector3 = NORTH + Vector3(way.x * 9.1, 0, way.z * 8.5)
		var b := WorldProps.body(self, p, atan2(-way.x, -way.z))
		var pts := PackedVector3Array()
		var fat: Array = []
		for q in 13:
			var t: float = PI * q / 12.0
			pts.append(Vector3(-cos(t) * 1.05, 0.95 + sin(t) * 1.05, 0.1))
			fat.append(Vector2(0.22, 0.30))
		WorldProps.part(b, MeshKit.tube(pts, fat, 8, Vector3(0, 0, 1)), _mat("smooth"))
		WorldProps.box(b, Vector3(2.5, 0.95, 0.70), Vector3(0, 0.46, 0.1), _mat("gh_brick"), Vector3.ZERO, true, 0.03)
		WorldProps.box(b, Vector3(1.95, 1.1, 0.12), Vector3(0, 1.42, -0.02), _mat("dark"), Vector3.ZERO, true, 0.0)
		if k % 2 == 1:
			WorldProps.part(b, WorldProps.mesh("fire_coals", func() -> Mesh: return MeshKit.blob(12, 0.35, 2.4, 0.5)), WorldProps._fire_mat("coals"), Vector3(0, 0.98, 0.12), Vector3(0.62, 0.10, 0.20))
			var l := OmniLight3D.new()
			l.light_color = Color(1.0, 0.50, 0.22)
			l.light_energy = 1.9
			l.omni_range = 7.0
			l.position = b.transform * Vector3(0, 1.4, 1.1)
			add_child(l)
			_lamps_.append([l, 1.9, k * 2.0])
		else:
			for j in 3:
				WorldProps.part(b, CanyonKit.lathe([[0.0, 0.0], [0.0, 0.10], [0.24, 0.14], [0.40, 0.06], [0.52, 0.07], [0.52, 0.0]], 12), AshKit.glass(0.5, [Color(0.5, 0.7, 0.65), Color(0.66, 0.46, 0.24), Color(0.42, 0.55, 0.75)][j]), Vector3(-0.5 + j * 0.5, 0.95, 0.22)).set_meta("nobake", true)
	# his desk, by the way in, and what he wrote last
	var dk := WorldProps.body(self, NORTH + Vector3(5.6, 0, 5.4), -2.35)
	WorldProps.box(dk, Vector3(1.7, 0.09, 0.85), Vector3(0, 0.82, 0), _mat("beam"), Vector3.ZERO, false, 0.01)
	WorldProps.box(dk, Vector3(1.5, 0.78, 0.65), Vector3(0, 0.40, -0.05), _mat("boards"), Vector3.ZERO, true, 0.01)
	WorldProps.box(dk, Vector3(0.44, 0.02, 0.32), Vector3(-0.1, 0.88, 0.05), CanyonKit.mat("white"), Vector3(0, 0.15, 0), false, 0.0)
	WorldProps.plaque(self, dk.transform * Vector3(0, 1.0, 0.9), "Read the last order", "NO NAME. One figure, changed.\n\nNow he wants it to be five foot four. He sent us the measurements, but he did not say who they belong to.\n---\nHe also sent one hair, so that we get the color right. I have never seen such red hair.\n---\nI asked him who it was supposed to be. He said: \"Nobody, yet.\"\n\nI have sent my daughter away to her aunt, so that she is safe.", 2.0)
	_bottle(NORTH + Vector3(-4.5, 4.4, 2.6), 3.0, Color(0.74, 0.88, 1.0), 2.4, 11.0)
	_bottle(NORTH + Vector3(4.8, 4.4, -2.2), 3.0, Color(1.0, 0.76, 0.50), 2.2, 11.0)
	pots([NORTH + Vector3(-7.2, 0, 3.4), NORTH + Vector3(-7.6, 0, 2.6), NORTH + Vector3(7.7, 0, 1.6), NORTH + Vector3(1.9, 0, 7.7)])
	order = AshOrder.new(NORTH, 6.6)
	order.position = NORTH + Vector3(0, 0, -3.6)
	add_child(order)
	order.finished.connect(_beaten)
	shard = Node3D.new()
	shard.position = NORTH + Vector3(0, 0, -1.0)
	shard.visible = false
	add_child(shard)
	WorldProps.part(shard, MeshKit.gem(6, 0.5, 0.9, 0.9, 0.12), Mats.toon(Color(1.0, 0.5, 0.12), {"emission": Color(2.4, 0.9, 0.12), "outline": 0.006}), Vector3(0, 0.62, 0), Vector3.ONE * 0.26)
	var gl := OmniLight3D.new()
	gl.light_color = Color(1.0, 0.6, 0.25)
	gl.light_energy = 2.0
	gl.omni_range = 6.0
	gl.position.y = 0.9
	shard.add_child(gl)
	var it := Interactable.new("Pick it up", 2.2, _take_shard)
	it.position.y = 0.6
	it.enabled = false
	shard.add_child(it)
	shard.set_meta("inter", it)


func _beaten() -> void:
	mark("order")
	shard.visible = true
	(shard.get_meta("inter") as Interactable).enabled = true
	tell("The glass figure breaks into a thousand pieces.\n\nIt was empty, except for one small, warm thing in the middle.\n---\nFlick: \"He had one of your shards in there! I mean, one of those warm things.\"\n\nHe looks confused.\n\nFlick: \"Why did I say it was yours?\"")


func _take_shard() -> void:
	if done("shard"):
		return
	mark("shard")
	shard.visible = false
	(shard.get_meta("inter") as Interactable).enabled = false
	GameState.add_shard()
	GameState.save_game()


func _try_north() -> void:
	if done("north"):
		return
	if GameState.keys <= 0:
		tell("There are two locks on this door, and they are both on the inside of the shop.\n---\nFlick: \"So they wanted to keep somebody in, not out.\"")
	elif GameState.keys == 1:
		tell("Your key opens one of the locks. The other one needs a key of its own.")
	else:
		GameState.keys -= 2
		GameState.changed.emit()
		mark("north")
		Sfx.play("block", -5.0, 0.8)
		_open_north(false)


func _open_north(now: bool) -> void:
	north_inter.enabled = false
	if now:
		north.position.y = 3.1
		north.collision_layer = 0
		return
	Sfx.play("stone", -5.0)
	var tw := create_tween()
	tw.tween_property(north, "position:y", 3.1, 1.3).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func() -> void: north.collision_layer = 0)


# ---------------------------------------------------------------- what is kept

func _count_keys() -> void:
	GameState.keys = maxi(0, (1 if done("key_w") else 0) + (1 if done("key_e") else 0) - (2 if done("north") else 0))
	GameState.boss_key = false


func _restore() -> void:
	if done("plug"):
		plug.become(AshBake.OPEN, true)
	for id: String in ["west", "east"]:
		if done(id):
			(ports[id] as AshBake).become(AshBake.GLASS, true)
			_open_shutter(id, true)
	if done("pit"):
		pit.become(AshBake.OPEN, true)
	if done("east_key"):
		panels[2].become(AshBake.OPEN, true)
		var c: Chest = get_meta("chest_e")
		c.visible = true
		c._inter.enabled = not c.taken
	if GameState.flag("al_s_eyes"):
		panels[1].become(AshBake.OPEN, true)
	if done("north"):
		_open_north(true)
	if done("order"):
		order.queue_free()
		if not done("shard"):
			shard.visible = true
			(shard.get_meta("inter") as Interactable).enabled = true


func respawn_point() -> Array:
	return [checkpoint, PI]


## Everything done, for tests and chapters.
func debug_complete() -> void:
	for id: String in ["plug", "west", "east", "pit", "key_w", "key_e", "east_key", "north", "order", "shard"]:
		mark(id)


func _process(delta: float) -> void:
	super._process(delta)
	_t += delta
	for l: Array in _lamps_:
		(l[0] as OmniLight3D).light_energy = float(l[1]) * (1.0 + 0.06 * sin(_t * 7.0 + float(l[2])) + 0.04 * sin(_t * 17.0 + float(l[2])))
	var want: float = _reach()
	_beam.visible = not _turning
	_beam.transform = Transform3D(mirror.basis * Basis.from_scale(Vector3(1, 1, want)), mirror.position)
	var w: Wind = pit.get_meta("wind")
	w.on = pit.state == AshBake.OPEN
	var ember := get_tree().get_first_node_in_group("player") as EmberPlayer
	if ember == null:
		return
	var p: Vector3 = ember.global_position
	if not _out and p.z > 6.1 and absf(p.x) < 2.0 and p.y > -1.0 and not ember.frozen:
		_out = true
		get_tree().call_group("main", "goto", "ashlands")
	if sitter.visible:
		var hd: Node3D = sitter.get_meta("head")
		var to: Vector3 = (p + Vector3(0, 1.4, 0)) - hd.global_position
		hd.look_at(hd.global_position - to, Vector3.UP if absf(to.normalized().y) < 0.98 else Vector3.RIGHT)
	if p.distance_to(EAST) < 9.0:
		var key_at: Vector3 = get_meta("key_at")
		for i in _eye_at.size():
			var at: Vector3 = _eye_at[i][0]
			var look: Vector3 = (key_at if _eye_at[i][1] else p + Vector3(0, 1.45, 0)) - at
			var was: Basis = _eyes.get_instance_transform(i).basis
			var now := Basis.looking_at(-look.normalized(), Vector3.UP)
			_eyes.set_instance_transform(i, Transform3D(was.orthonormalized().slerp(now, 1.0 - exp(-7.0 * delta)), at))
