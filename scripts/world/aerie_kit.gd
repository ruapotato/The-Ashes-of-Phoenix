class_name AerieKit
extends BurntKeepKit
## What the Aerie is built from. It keeps the working method of the two dungeons before it (rooms are declared, then
## grown together, so that a wall knows where its doorways are) and grows something else: rock the wind has cut,
## fluted and twisting, banded like the canyon; round doorways in frames of bent poles and rope; windows with nothing in them but slats; ledges
## with no wall on one side at all, and a cliff under them.
## Also here: vents (a mouth in the floor, its slats, its column of air, and whatever may be sitting on it), streamers
## that show what the air is doing, broken cowls, kites, and the furniture of people who sewed for a living.

## A room of the Aerie. `gape`: the stretch of wall (two angles) that is not there. `wins`: windows, [angle, half
## width, foot, head] in metres. `twist`: how much the flutes of its walls lean over as they go up.
class Nook extends BurntKeepKit.Cell:
	var gape := Vector2.ZERO
	var wins: Array = []
	var twist := 0.10
	var under := 30.0            # how far down the rock goes under a ledge
	var under_lean := 0.20
	var flutes := 1.0

	func gapes(a: float) -> bool:
		return gape.y > gape.x and fposmod(a - gape.x, TAU) < gape.y - gape.x


const BLUE := Color(0.06, 0.40, 0.46)
const CREAM := Color(0.96, 0.88, 0.70)
const RUST := Color(0.80, 0.28, 0.13)
const GOLDEN := Color(0.94, 0.66, 0.20)
const GREY := Color(0.62, 0.61, 0.64)

## Each wing: its rock (dark, mid, light), what is put over the rock (skin, and three colours of it), its floor, its
## light, and the dye of its cloth.
const WING := {
	"canyon": {"dark": Color(0.44, 0.19, 0.12), "mid": Color(0.82, 0.42, 0.22), "light": Color(0.98, 0.74, 0.50), "a": BLUE, "b": CREAM, "c": RUST, "skin": 0, "top": 0.0, "left": 0.0, "dust": 0.0,
		"f_dark": Color(0.52, 0.26, 0.15), "f_light": Color(0.96, 0.68, 0.42), "i": BLUE, "i2": CREAM, "laid": 0, "lamp": Color(1.0, 0.88, 0.70), "c1": RUST, "c2": CREAM},
	"shaft": {"dark": Color(0.50, 0.28, 0.20), "mid": Color(0.90, 0.60, 0.40), "light": Color(1.0, 0.88, 0.70), "a": BLUE, "b": CREAM, "c": RUST, "skin": 0, "top": 0.0, "left": 0.0, "dust": 0.0,
		"f_dark": Color(0.56, 0.34, 0.22), "f_light": Color(0.98, 0.80, 0.58), "i": BLUE, "i2": RUST, "laid": 0, "lamp": Color(1.0, 0.90, 0.74), "c1": BLUE, "c2": CREAM},
	"roots": {"dark": Color(0.17, 0.12, 0.22), "mid": Color(0.42, 0.28, 0.40), "light": Color(0.80, 0.52, 0.46), "a": Color(0.24, 0.20, 0.38), "b": Color(0.96, 0.66, 0.42), "c": RUST, "skin": 1, "top": 3.0, "left": 0.75, "dust": 0.0,
		"f_dark": Color(0.22, 0.16, 0.26), "f_light": Color(0.70, 0.48, 0.46), "i": Color(0.30, 0.24, 0.46), "i2": Color(0.96, 0.68, 0.44), "laid": 0, "lamp": Color(1.0, 0.74, 0.50), "c1": Color(0.40, 0.24, 0.48), "c2": Color(0.96, 0.70, 0.44)},
	"lodge": {"dark": Color(0.46, 0.27, 0.18), "mid": Color(0.86, 0.60, 0.40), "light": Color(1.0, 0.86, 0.66), "a": Color(0.95, 0.84, 0.64), "b": BLUE, "c": RUST, "skin": 1, "top": 3.4, "left": 0.95, "dust": 0.0,
		"f_dark": Color(0.30, 0.17, 0.10), "f_light": Color(0.76, 0.52, 0.32), "i": RUST, "i2": CREAM, "laid": 4, "lamp": Color(1.0, 0.82, 0.54), "c1": BLUE, "c2": GOLDEN},
	"loft": {"dark": Color(0.48, 0.34, 0.26), "mid": Color(0.86, 0.68, 0.50), "light": Color(1.0, 0.90, 0.74), "a": Color(0.12, 0.54, 0.56), "b": Color(0.96, 0.90, 0.76), "c": Color(0.86, 0.34, 0.20), "skin": 2, "top": 5.4, "left": 1.25, "dust": 0.0,
		"f_dark": Color(0.34, 0.20, 0.12), "f_light": Color(0.84, 0.62, 0.40), "i": BLUE, "i2": CREAM, "laid": 1, "lamp": Color(1.0, 0.90, 0.70), "c1": Color(0.12, 0.54, 0.56), "c2": Color(0.96, 0.90, 0.76)},
	"night": {"dark": Color(0.20, 0.14, 0.24), "mid": Color(0.54, 0.36, 0.42), "light": Color(0.94, 0.74, 0.62), "a": Color(0.07, 0.10, 0.34), "b": Color(1.0, 0.84, 0.44), "c": RUST, "skin": 4, "top": 7.6, "left": 1.25, "dust": 0.0,
		"f_dark": Color(0.20, 0.13, 0.15), "f_light": Color(0.62, 0.42, 0.36), "i": Color(0.10, 0.14, 0.44), "i2": Color(1.0, 0.82, 0.44), "laid": 3, "lamp": Color(0.86, 0.84, 1.0), "c1": Color(0.10, 0.14, 0.46), "c2": Color(1.0, 0.82, 0.44)},
	"pipes": {"dark": Color(0.10, 0.19, 0.24), "mid": Color(0.22, 0.42, 0.46), "light": Color(0.62, 0.76, 0.70), "a": Color(0.06, 0.40, 0.42), "b": Color(0.66, 0.86, 0.74), "c": Color(0.94, 0.62, 0.34), "skin": 3, "top": 5.6, "left": 0.95, "dust": 0.0,
		"f_dark": Color(0.10, 0.18, 0.22), "f_light": Color(0.42, 0.56, 0.54), "i": Color(0.08, 0.38, 0.40), "i2": Color(0.80, 0.86, 0.70), "laid": 2, "lamp": Color(0.72, 0.96, 0.90), "c1": Color(0.08, 0.44, 0.44), "c2": Color(0.96, 0.70, 0.42)},
	"works": {"dark": Color(0.26, 0.16, 0.10), "mid": Color(0.62, 0.38, 0.18), "light": Color(0.96, 0.74, 0.40), "a": Color(0.34, 0.19, 0.10), "b": Color(0.70, 0.44, 0.22), "c": Color(0.98, 0.78, 0.34), "skin": 5, "top": 3.4, "left": 1.25, "dust": 0.0,
		"f_dark": Color(0.22, 0.13, 0.08), "f_light": Color(0.66, 0.44, 0.24), "i": BLUE, "i2": GOLDEN, "laid": 1, "lamp": Color(1.0, 0.78, 0.42), "c1": GOLDEN, "c2": Color(0.44, 0.18, 0.08)},
	"still": {"dark": Color(0.24, 0.23, 0.26), "mid": Color(0.46, 0.45, 0.48), "light": Color(0.72, 0.71, 0.74), "a": Color(0.50, 0.52, 0.56), "b": Color(0.74, 0.73, 0.72), "c": Color(0.44, 0.38, 0.38), "skin": 2, "top": 4.4, "left": 0.85, "dust": 0.9,
		"f_dark": Color(0.26, 0.25, 0.28), "f_light": Color(0.64, 0.63, 0.66), "i": Color(0.40, 0.42, 0.46), "i2": Color(0.7, 0.7, 0.7), "laid": 1, "lamp": Color(0.82, 0.86, 1.0), "c1": Color(0.46, 0.47, 0.51), "c2": Color(0.68, 0.67, 0.68)},
	"high": {"dark": Color(0.52, 0.34, 0.32), "mid": Color(0.92, 0.70, 0.56), "light": Color(1.0, 0.93, 0.82), "a": Color(0.95, 0.92, 0.84), "b": Color(0.20, 0.52, 0.66), "c": GOLDEN, "skin": 1, "top": 3.2, "left": 0.7, "dust": 0.0,
		"f_dark": Color(0.58, 0.42, 0.36), "f_light": Color(1.0, 0.86, 0.70), "i": Color(0.20, 0.50, 0.64), "i2": GOLDEN, "laid": 3, "lamp": Color(1.0, 0.94, 0.84), "c1": Color(0.20, 0.52, 0.66), "c2": Color(1.0, 0.94, 0.80)},
}

const SHAFTS: Array[String] = ["shaft0", "shaft1", "shaft2", "shaft3", "shaft4"]

var outside: Node3D                  # what is far off: the spires, and the sky
var _lit_up := false
var _whisked := 0
var _lip: Callable                    # while a doorway is framed: where the wall stands, so far across it


# ====================================================================== materials

func bark(wing: String) -> ShaderMaterial:
	return _mat("awall_" + wing, func() -> ShaderMaterial:
		var w: Dictionary = WING[wing]
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/aerie_wall.gdshader")
		for e: Array in [["dark", "dark"], ["mid_", "mid"], ["light_", "light"], ["skin_a", "a"], ["skin_b", "b"], ["skin_c", "c"], ["skin", "skin"], ["skin_top", "top"], ["skin_left", "left"], ["dust", "dust"]]:
			m.set_shader_parameter(e[0], w[e[1]])
		return m)


## The same rock with nothing over it. two = seen from both sides; haze = how far away it looks.
func rock(wing: String, two: bool = false, haze: float = 0.0) -> ShaderMaterial:
	return _mat("arock_%s_%s_%.2f" % [wing, two, haze], func() -> ShaderMaterial:
		var m: ShaderMaterial = bark(wing).duplicate()
		m.set_shader_parameter("skin", 0)
		m.set_shader_parameter("haze", haze)
		m.set_shader_parameter("haze_col", Color(0.94, 0.68, 0.50))
		if wing == "canyon":
			var day: float = GameState.daylight()
			m.set_shader_parameter("mist", 2.0 if haze > 0.0 else 1.0)
			m.set_shader_parameter("mist_col", Color(0.36, 0.40, 0.62).lerp(Color(1.0, 0.93, 0.87), day))
		if two or haze > 0.0:
			var sh := Shader.new()
			sh.code = (load("res://shaders/aerie_wall.gdshader") as Shader).code.replace("//RENDER_MODE", "render_mode %s;" % ("cull_disabled" + (", fog_disabled, depth_draw_always" if haze > 0.0 else "")))
			if haze > 0.0:
				sh.code = sh.code.replace("//FADE", "ALPHA = 1.0 - m;\n\t\t\tm = 0.0;")
			m.shader = sh
		return m)


func coat(wing: String) -> ShaderMaterial:
	return _mat("acoat_" + wing, func() -> ShaderMaterial:
		var m: ShaderMaterial = bark("canyon").duplicate()
		var sh := Shader.new()
		sh.code = (load("res://shaders/aerie_wall.gdshader") as Shader).code.replace("//RENDER_MODE", "render_mode cull_front;")
		m.shader = sh
		m.set_shader_parameter("out_", -1.0)
		m.set_shader_parameter("dust", WING[wing]["dust"])
		return m)


func rings(wing: String, heart: Vector2, _width: float = 0.42) -> ShaderMaterial:
	var w: Dictionary = WING[wing]
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/aerie_floor.gdshader")
	for e: Array in [["dark", "f_dark"], ["light_", "f_light"], ["inlay", "i"], ["inlay2", "i2"], ["laid", "laid"], ["dust", "dust"]]:
		m.set_shader_parameter(e[0], w[e[1]])
	m.set_shader_parameter("heart", heart)
	m.set_shader_parameter("turn", 0.0 if int(w["laid"]) in [1, 3] else fposmod(heart.x * 0.37 + heart.y * 0.11, 0.6) - 0.3)
	return m


func wood(wing: String = "shaft") -> ShaderMaterial:
	return _mat("acut_" + wing, func() -> ShaderMaterial:
		var w: Dictionary = WING[wing]
		return Mats.toon((w["mid"] as Color).lerp(w["dark"], 0.30), {"color2": (w["mid"] as Color).lerp(w["light"], 0.45), "gradient": 1.0, "outline": 0.012, "grain": 0.32, "grain_scale": 3.0, "shade_soft": 0.12}))


func pole() -> ShaderMaterial:
	return _mat("pole", func() -> ShaderMaterial: return Mats.toon(Color(0.44, 0.27, 0.15), {"color2": Color(0.62, 0.42, 0.24), "gradient": 1.0, "outline": 0.012, "grain": 0.35, "grain_scale": 6.0}))


func pole_grey() -> ShaderMaterial:
	return _mat("poleg", func() -> ShaderMaterial: return Mats.toon(Color(0.40, 0.38, 0.39), {"color2": Color(0.60, 0.59, 0.61), "gradient": 1.0, "outline": 0.012, "grain": 0.4, "grain_scale": 5.0}))


func rope() -> ShaderMaterial:
	return _mat("rope", func() -> ShaderMaterial: return Mats.toon(Color(0.80, 0.64, 0.40), {"color2": Color(0.92, 0.80, 0.56), "gradient": 1.0, "outline": 0.008, "grain": 0.5, "grain_scale": 16.0}))


func clay(c: Color = Color(0.82, 0.48, 0.30)) -> ShaderMaterial:
	return _mat("clay" + c.to_html(), func() -> ShaderMaterial: return Mats.toon(c, {"color2": c.lerp(Color(1.0, 0.86, 0.68), 0.45), "gradient": 1.0, "outline": 0.012, "grain": 0.28, "grain_scale": 5.0, "spec": 0.25}))


func cloth(c: Color) -> ShaderMaterial:
	return _mat("acloth" + c.to_html(), func() -> ShaderMaterial: return Mats.toon(c, {"color2": c.lerp(Color(1.0, 0.95, 0.85), 0.25), "gradient": 1.0, "outline": 0.0, "double_sided": true, "grain": 0.22, "grain_scale": 8.0, "shade_soft": 0.25, "emission": c * 0.10}))


func lint() -> ShaderMaterial:
	return _mat("lint", func() -> ShaderMaterial: return Mats.toon(Color(0.36, 0.35, 0.39), {"color2": Color(0.66, 0.65, 0.68), "gradient": 1.0, "outline": 0.0, "grain": 0.45, "grain_scale": 7.0, "shade_soft": 0.35, "rim": 0.6, "rim_color": Color(0.95, 0.95, 1.0)}))


func _same2(v: Vector2, n: int) -> Array:
	var out: Array = []
	out.resize(n)
	out.fill(v)
	return out


## (Pale rock wants less light than burnt stone does.)
func _light(pos: Vector3, c: Color, energy: float, reach: float, parent: Node3D = null) -> OmniLight3D:
	return super(pos, c, energy * 0.50, reach, parent)


## A closed ring with no gap in it: its last stretch lies over its first.
func hoop(rad: float, y: float, thick: float, n: int = 32, segs: int = 8) -> ArrayMesh:
	return hoop2(rad, y, Vector2(thick, thick), n, segs)


func hoop2(rad: float, y: float, thick: Vector2, n: int = 32, segs: int = 8) -> ArrayMesh:
	return loop(rad, rad, thick, n, segs, y)


static func loop(rx: float, rz: float, thick: Vector2, n: int = 28, segs: int = 8, y: float = 0.0) -> ArrayMesh:
	var pts := PackedVector3Array()
	var radii: Array = []
	for i in n + 2:
		pts.append(Vector3(cos(TAU * i / n) * rx, y, sin(TAU * i / n) * rz))
		radii.append(thick)
	var arr: Array = MeshKit.tube(pts, radii, segs, Vector3.UP, false, false).surface_get_arrays(0)
	var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]          # (one colour all the way round: no place where it can be seen to begin)
	for i in uv.size():
		uv[i].y = 0.55
	arr[Mesh.ARRAY_TEX_UV] = uv
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return out


# ====================================================================== growing the rooms

func _chamber(id: String, title: String, wing: String, c: Vector3, rx: float, rz: float, h: float, opts: Dictionary = {}) -> Room:
	var r := Nook.new()
	r.id = id
	r.title = title
	r.wing = wing
	r.c = c
	r.rx = rx
	r.rz = rz
	r.h = h
	r.sd = float(opts.get("sd", room_list.size() * 1.37 + 0.4))
	r.tube = opts.get("tube", false)
	r.crown = opts.get("crown", false)
	r.gape = opts.get("gape", Vector2.ZERO)
	r.wins = opts.get("wins", [])
	r.sky = opts.get("sky", r.crown or r.gape != Vector2.ZERO or not r.wins.is_empty())
	r.floored = opts.get("floored", true)
	r.low = float(opts.get("low", 0.3 if r.tube or not r.floored else 1.6))
	r.walled = opts.get("walled", true)
	r.hull = opts.get("hull", false)
	r.p = float(opts.get("p", 2.5))
	r.sides = int(opts.get("sides", 0))
	r.piers = int(opts.get("piers", 7))
	r.bare = opts.get("bare", Rect2())
	r.twist = float(opts.get("twist", 0.10))
	r.flutes = float(opts.get("flutes", 1.0))
	r.under = float(opts.get("under", 30.0))
	r.under_lean = float(opts.get("under_lean", 0.20))
	r.node = Node3D.new()
	r.node.name = "Room_" + id
	add_child(r.node)
	rooms[id] = r
	room_list.append(r)
	return r


func nook(id: String) -> Nook:
	return rooms[id] as Nook


const ROUND_U: Array[float] = [-1.0, -0.985, -0.93, -0.82, -0.64, -0.42, -0.2, 0.0, 0.2, 0.42, 0.64, 0.82, 0.93, 0.985, 1.0]


## The height of a round-headed doorway at u (-1 to 1 across it), for a doorway h high.
static func round_(u: float, h: float) -> float:
	return h * pow(maxf(0.0, 1.0 - pow(absf(u), 3.4)), 0.42)


## How far (in metres of wall) one radian goes at angle a.
func _per_rad(r: Nook, a: float) -> float:
	return r.edge(a - 0.02).distance_to(r.edge(a + 0.02)) / 0.04


func _carve(r: Nook, a: float, y: float, noise: FastNoiseLite, e: Vector2) -> float:
	var n: float = roundf((r.rx + r.rz) * 0.62)
	var lean: float = a + y * r.twist * 0.5
	var flute: float = pow(0.5 + 0.5 * sin(lean * n + r.sd), 2.2)
	var fine: float = 0.5 + 0.5 * sin(lean * n * 2.0 + r.sd * 3.0 + sin(y * 0.9))
	var shelf: float = 0.5 + 0.5 * sin(y * 2.3 + noise.get_noise_2d(e.x * 0.7, e.y * 0.7) * 5.0)
	return r.flutes * (0.35 if int(WING[r.wing]["skin"]) >= 2 else 1.0) * (0.44 * flute + 0.10 * fine + 0.13 * shelf) + 0.20 * (noise.get_noise_3d(e.x * 1.1, y * 0.8, e.y * 1.1) + 0.35)


## The shade that lies in the hollows of a wall: light on the ribs, dark between them, and darker toward the floor.
func _hollow(d: float, y: float) -> Color:
	var k: float = lerpf(0.60, 1.06, smoothstep(0.02, 0.62, d)) * lerpf(0.74, 1.0, smoothstep(0.0, 1.3, y))
	return Color(k, k * 0.985, k * 0.97)


## Where a wall closes on itself, its first and last columns are given the same normals, so that the light runs on over.
static func _close_seam(mesh: ArrayMesh, last: int, n: int) -> ArrayMesh:
	var arr: Array = mesh.surface_get_arrays(0)
	var nr: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	for j in n:
		var v: Vector3 = (nr[j] + nr[last + j]).normalized()
		nr[j] = v
		nr[last + j] = v
	arr[Mesh.ARRAY_NORMAL] = nr
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return out


func _grow_wall(room: Room) -> void:
	var r := room as Nook
	var span_tone: float = 0.35 if int(WING[r.wing]["skin"]) >= 2 else 1.0
	var tints := PackedColorArray()
	var cols: Array = []            # [angle, foot of the wall there, does an opening run on to the next, head of it, sill (or -1)]
	var n: int = clampi(int((r.rx + r.rz) * PI / 0.60), 52, 150)
	for i in n:
		var a: float = TAU * i / n
		var e: Vector2 = r.edge(a)
		var free := not r.gapes(a)
		for o: Dictionary in r.openings:
			if _faces(r, o, e) and absf(_along(o, e) - float(o["g"])) < float(o["w"]) + 0.12:
				free = false
		for w: Array in r.wins:
			if absf(angle_difference(a, float(w[0]))) < float(w[1]) / _per_rad(r, float(w[0])) + 0.012:
				free = false
		if free:
			cols.append([a, 0.0, false, 0.0, -1.0])
	for o: Dictionary in r.openings:
		for k in ROUND_U.size():
			var a: float = fposmod(r.angle_at(o["side"], float(o["g"]) + ROUND_U[k] * float(o["w"])), TAU)
			cols.append([a, round_(ROUND_U[k], float(o["h"])), true, float(o["h"]), -1.0])
	for w: Array in r.wins:
		var half: float = float(w[1]) / _per_rad(r, float(w[0]))
		var mid_y: float = (float(w[2]) + float(w[3])) * 0.5
		var hh: float = (float(w[3]) - float(w[2])) * 0.5
		cols.append([fposmod(float(w[0]) - half - 0.0015, TAU), 0.0, false, 0.0, -1.0, mid_y])
		for k in 13:
			var u: float = -1.0 + k / 6.0
			var up: float = hh * pow(maxf(0.0, 1.0 - pow(absf(u), 2.6)), 0.5)
			cols.append([fposmod(float(w[0]) + u * half, TAU), mid_y + up, k < 12, float(w[3]), mid_y - up])
		cols.append([fposmod(float(w[0]) + half + 0.0015, TAU), 0.0, false, 0.0, -1.0, mid_y])
	if r.gape != Vector2.ZERO:
		cols.append([fposmod(r.gape.x, TAU), 0.0, false, 0.0, -1.0])
		cols.append([fposmod(r.gape.y, TAU), 0.0, false, 0.0, -1.0])
	cols.sort_custom(func(p: Array, q: Array) -> bool: return p[0] < q[0])
	var m: int = cols.size()
	for i in m:
		if float(cols[i][4]) >= 0.0:
			continue
		var ca: Vector2 = r.edge(cols[i][0])
		var cb: Vector2 = r.edge(cols[(i + 1) % m][0])
		cols[i][2] = false
		for o: Dictionary in r.openings:
			if _faces(r, o, ca) and _faces(r, o, cb) and absf(_along(o, ca) - float(o["g"])) <= float(o["w"]) + 0.03 and absf(_along(o, cb) - float(o["g"])) <= float(o["w"]) + 0.03:
				cols[i][2] = true
				cols[i][3] = float(o["h"])
	var out_doors: bool = r.gape != Vector2.ZERO
	var straight: bool = r.tube or r.crown or out_doors
	var low := 11
	var top: int = 2 if (r.crown or out_doors) else (1 if r.tube else 8)
	var hw: float = r.h if straight else r.h * 0.60
	var rows: int = low + top
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	var noise := FastNoiseLite.new()
	noise.seed = int(r.sd * 100.0)
	noise.frequency = 0.35
	var run := 0.0
	var mid := Vector2(r.c.x, r.c.z)
	var prev: Vector2 = r.edge(cols[0][0])
	var round_total := 0.0
	for i in m:
		round_total += r.edge(cols[i][0]).distance_to(r.edge(cols[(i + 1) % m][0]))
	var unit: float = [1.0, 3.8, 1.55, 0.46, 0.62, 0.36][int(WING[r.wing]["skin"])]
	var fit: float = roundf(round_total / unit) * unit / round_total       # a whole number of panels round the wall
	var at := func(e: Vector2, a: float, y: float, f: float, calm: float) -> Vector2:
		# (smooth beside a doorway, but not over the head of it)
		var c2: float = lerpf(smoothstep(0.0, 1.0, calm), 1.0, smoothstep(DOOR_H + 0.3, DOOR_H + 3.2, y)) if r.wins.is_empty() else calm
		var d: float = 0.04 + c2 * _carve(r, a, y, noise, e)
		return mid + (e - mid) * f + (mid - e).normalized() * d * f
	var sills: Array = []           # [col, verts from the floor to the sill]
	for i in m + 1:
		var col: Array = cols[i % m]
		var a: float = col[0]
		var e: Vector2 = r.edge(a)
		run += e.distance_to(prev) * fit
		prev = e
		var calm := 1.0
		for o: Dictionary in r.openings:
			if _faces(r, o, e):
				calm = minf(calm, clampf((absf(_along(o, e) - float(o["g"])) - float(o["w"])) / 2.4, 0.0, 1.0))
		for w: Array in r.wins:
			calm = minf(calm, clampf((absf(angle_difference(a, float(w[0]))) * _per_rad(r, float(w[0])) - float(w[1])) / 1.0, 0.12, 1.0))
		var ragged: float = 0.0
		if r.crown or out_doors:
			ragged = 1.6 * noise.get_noise_2d(e.x * 0.9 + 9.0, e.y * 0.9) + 0.6 * noise.get_noise_2d(e.x * 3.0, e.y * 3.0)
		for j in rows + 1:
			var y: float
			var f := 1.0
			if j <= low:
				y = lerpf(float(col[1]), hw + ragged, float(j) / low)
				if not straight:
					f = 1.0 + 0.035 * sin(PI * y / hw)      # it bellies out, like a jar
			elif r.crown or out_doors:
				y = hw + ragged + (0.5 if j == low + 1 else 0.3)
				f = 1.0 + (0.10 if j == low + 1 else 0.34)
			elif r.tube:
				y = hw
			else:
				var phi: float = PI * 0.5 * (j - low) / top
				f = maxf(cos(phi), 0.015)
				y = hw + (r.h - hw) * sin(phi)
			var q: Vector2 = at.call(e, a, y, f, calm)
			verts.append(Vector3(q.x, r.c.y + y, q.y))
			uvs.append(Vector2(run, y if j <= low else hw + (1.0 - f) * minf(r.rx, r.rz)))
			tints.append(_hollow(_carve(r, a, y, noise, e) / lerpf(1.0, span_tone, 0.6), y))
		if float(col[4]) >= 0.0 or col.size() > 5:
			var strip: Array = [i]
			for j in 6:
				var y: float = (float(col[4]) if float(col[4]) >= 0.0 else float(col[5])) * j / 5.0
				var q: Vector2 = at.call(e, a, y, 1.0 if straight else 1.0 + 0.035 * sin(PI * y / hw), calm)
				strip.append([Vector3(q.x, r.c.y + y, q.y), Vector2(run, y)])
			sills.append(strip)
	for i in m:
		if out_doors and r.gapes(cols[i][0] + 0.001) and r.gapes(float(cols[(i + 1) % m][0]) - 0.001):
			continue
		for j in rows:
			var p0: int = i * (rows + 1) + j
			var p1: int = p0 + rows + 1
			idx.append_array(PackedInt32Array([p0, p1, p0 + 1, p1, p1 + 1, p0 + 1]))
	for k in sills.size() - 1:
		var s0: Array = sills[k]
		var s1: Array = sills[k + 1]
		if int(s1[0]) != int(s0[0]) + 1:
			continue
		for j in 5:
			var b: int = verts.size()
			for v: Array in [s0[j + 1], s1[j + 1], s0[j + 2], s1[j + 2]]:
				verts.append(v[0])
				uvs.append(v[1])
				tints.append(Color(0.82, 0.81, 0.80))
			idx.append_array(PackedInt32Array([b, b + 1, b + 2, b + 1, b + 3, b + 2]))
	if r.crown or out_doors:
		_face_wall(verts, idx, mid, r.c.y)
	else:
		_face(verts, idx, Vector3(r.c.x, r.c.y + 1.0, r.c.z), true)
	var mi := MeshInstance3D.new()
	mi.mesh = _close_seam(MeshKit.build(verts, uvs, idx, tints), m * (rows + 1), rows + 1)
	mi.material_override = bark(r.wing) if not out_doors else rock(r.wing, true)
	r.node.add_child(mi)
	if r.hull:
		var skin_ := MeshInstance3D.new()
		skin_.mesh = mi.mesh
		skin_.material_override = coat(r.wing)
		skin_.scale = Vector3(1.07, 1.0, 1.07)
		skin_.position = Vector3(r.c.x, 0, r.c.z) * -0.07
		r.node.add_child(skin_)
	_wall_feel(r, cols, hw, verts, rows, low)
	var keep: Node3D = _root
	_root = r.node
	for w: Array in r.wins:
		_window_frame(r, w)
	_root = keep
	_shafts(r, hw)


func _wall_feel(room: Cell, cols: Array, hw: float, verts: PackedVector3Array, rows: int, low: int) -> void:
	var r := room as Nook
	var body := StaticBody3D.new()
	r.node.add_child(body)
	var m: int = cols.size()
	var open_top: bool = r.tube or r.crown or r.gape != Vector2.ZERO
	var tall: float = r.h + (5.0 if r.id in ["ledge", "cloud", "harp"] else 0.0) if open_top else hw + 1.6
	for i in m:
		var ca: Array = cols[i]
		if r.gapes(float(ca[0]) + 0.001) and r.gapes(float(cols[(i + 1) % m][0]) - 0.001):
			continue
		var pa: Vector2 = r.edge(ca[0])
		var pb: Vector2 = r.edge(cols[(i + 1) % m][0])
		var along: Vector2 = pb - pa
		if along.length() < 0.02:
			continue
		var nrm := Vector2(along.y, -along.x).normalized()
		if nrm.dot((pa + pb) * 0.5 - Vector2(r.c.x, r.c.z)) < 0.0:
			nrm = -nrm
		var y0: float = float(ca[3]) if bool(ca[2]) and float(ca[4]) < 0.0 else 0.0      # (a window stops her as the wall does)
		var at: Vector2 = (pa + pb) * 0.5 + nrm * 0.30
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = Vector3(along.length() + (0.0 if ca[2] else 0.25), tall - y0, 1.0)
		cs.shape = sh
		cs.position = Vector3(at.x, r.c.y + y0 + (tall - y0) * 0.5, at.y)
		cs.rotation.y = -along.angle()
		body.add_child(cs)
	if open_top:
		return
	var lid := CollisionShape3D.new()
	var ls := BoxShape3D.new()
	ls.size = Vector3(r.rx * 2.2, 0.4, r.rz * 2.2)
	lid.shape = ls
	lid.position = Vector3(r.c.x, r.c.y + r.h + 0.1, r.c.z)
	body.add_child(lid)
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


## A window: a bent-wood rim lashed with cord, and slats standing across it with the light between them.
func _window_frame(r: Nook, w: Array) -> void:
	var pts := PackedVector3Array()
	var mid_y: float = (float(w[2]) + float(w[3])) * 0.5
	var hh: float = (float(w[3]) - float(w[2])) * 0.5
	var per: float = _per_rad(r, float(w[0]))
	var spot := func(u: float, y: float, off: float) -> Vector3:
		var a: float = float(w[0]) + u * float(w[1]) / per
		var e: Vector2 = r.edge(a, -off)
		return Vector3(e.x, r.c.y + y, e.y)
	for k in 30:
		var a: float = TAU * k / 28.0
		var u: float = cos(a)
		pts.append(spot.call(u * 1.03, mid_y + signf(sin(a)) * hh * 1.04 * pow(maxf(0.0, 1.0 - pow(absf(u), 2.6)), 0.5), 0.12))
	_part(_root, MeshKit.tube(pts, _same(0.13, 30), 7, wall_spot(r, float(w[0]), 0.0, 0.0).basis.z, false, false), pole() if r.wing != "still" else pole_grey(), Vector3.ZERO)
	var n: int = maxi(2, int(float(w[1]) * 2.0 / 1.1))
	for k in n:
		var u: float = -1.0 + 2.0 * (k + 0.5) / n
		var up: float = hh * pow(maxf(0.0, 1.0 - pow(absf(u), 2.6)), 0.5)
		_part(_root, MeshKit.tube(PackedVector3Array([spot.call(u, mid_y - up, 0.0), spot.call(u, mid_y, 0.05), spot.call(u, mid_y + up, 0.0)]), [0.035, 0.03, 0.035], 5), pole(), Vector3.ZERO)


func _grow_floor(room: Room) -> void:
	var r := room as Nook
	var outline := PackedVector2Array()
	var noise := FastNoiseLite.new()
	noise.seed = int(r.sd * 77.0)
	noise.frequency = 0.22
	var rim := PackedVector2Array()
	for i in 96:
		var a: float = TAU * i / 96.0
		var g: bool = r.gapes(a)
		var e: Vector2 = r.edge(a, 0.55)
		if g:
			var e0: Vector2 = r.edge(a)
			e = r.edge(a, 0.55 + 1.8 * noise.get_noise_2d(e0.x * 2.0, e0.y * 2.0))
		outline.append(e)
	slab(_pieces(outline, r.holes), r.c.y, 1.0, rings(r.wing, Vector2(r.c.x, r.c.z)))
	if r.gape != Vector2.ZERO:
		var steps: int = int((r.gape.y - r.gape.x) / TAU * 96.0) + 6
		for i in steps + 1:
			var a: float = lerpf(r.gape.x - 0.12, r.gape.y + 0.12, float(i) / steps)
			var e0: Vector2 = r.edge(a)
			rim.append(r.edge(a, 0.50 + (1.8 * noise.get_noise_2d(e0.x * 2.0, e0.y * 2.0) if r.gapes(a) else 0.0)))
		cliff(rim, r.c.y - 0.06, r.c.y - r.under, Vector2(r.c.x, r.c.z), r.under_lean, r.wing)


## A face of rock hanging from a line on the ground: `path` in (x, z), from y0 down to y1 (or up). `lean`: how far it is
## drawn toward `mid` by the time it gets there, as a share of the distance.
func cliff(path: PackedVector2Array, y0: float, y1: float, mid: Vector2, lean: float, wing: String = "canyon", parent: Node3D = null, haze: float = 0.0, rough: float = 1.0) -> MeshInstance3D:
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	var tints := PackedColorArray()
	var noise := FastNoiseLite.new()
	noise.seed = int(absf(path[0].x) * 13.0) + int(y0)
	noise.frequency = 0.10
	var rows: int = clampi(int(absf(y1 - y0) / 1.6), 4, 34)
	var run := 0.0
	for i in path.size():
		if i > 0:
			run += path[i].distance_to(path[i - 1])
		var o: Vector2 = path[i] - mid
		for j in rows + 1:
			var k: float = float(j) / rows
			var y: float = lerpf(y0, y1, k)
			var shelf: float = 0.5 + 0.5 * sin(y * 1.1 + noise.get_noise_2d(path[i].x, path[i].y) * 4.0)
			var d: float = (noise.get_noise_3d(path[i].x * 1.6, y * 1.2, path[i].y * 1.6) * 2.6 - shelf * 1.1 + 0.4 * noise.get_noise_3d(path[i].x * 6.0, y * 5.0, path[i].y * 6.0)) * rough * smoothstep(0.0, 0.12, k)
			var q: Vector2 = path[i] - o * lean * k + o.normalized() * d
			verts.append(Vector3(q.x, y, q.y))
			uvs.append(Vector2(run, y))
			var sh_: float = lerpf(0.62, 1.05, smoothstep(-1.3, 0.8, d / maxf(rough, 0.1)))
			tints.append(Color(sh_, sh_, sh_))
	for i in path.size() - 1:
		for j in rows:
			var p0: int = i * (rows + 1) + j
			var p1: int = p0 + rows + 1
			idx.append_array(PackedInt32Array([p0, p1, p0 + 1, p1, p1 + 1, p0 + 1]))
	for i in range(0, idx.size(), 3):
		var c: Vector3 = (verts[idx[i]] + verts[idx[i + 1]] + verts[idx[i + 2]]) / 3.0
		var fn: Vector3 = (verts[idx[i + 2]] - verts[idx[i]]).cross(verts[idx[i + 1]] - verts[idx[i]])
		if fn.dot(Vector3(c.x - mid.x, 0, c.z - mid.y)) < 0.0:
			var t: int = idx[i + 1]
			idx[i + 1] = idx[i + 2]
			idx[i + 2] = t
	var mi := _part(parent if parent else _root, MeshKit.build(verts, uvs, idx, tints), rock(wing, true, haze), Vector3.ZERO)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## A long rock face along `path`, from y0 to y1. It looks to the side of the path given by `side` (1 or -1: which way
## to turn from the way the path runs), so it can go round corners and into clefts without coming apart.
func face(path: PackedVector2Array, y0: float, y1: float, side: float, rough: float = 1.6) -> MeshInstance3D:
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	var tints := PackedColorArray()
	var noise := FastNoiseLite.new()
	noise.seed = 41
	noise.frequency = 0.05
	var rows: int = clampi(int(absf(y1 - y0) / 1.5), 4, 60)
	var run := 0.0
	var outs := PackedVector2Array()
	for i in path.size():
		var t: Vector2 = path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]
		outs.append(Vector2(t.y, -t.x).normalized() * side)
	for i in path.size():
		if i > 0:
			run += path[i].distance_to(path[i - 1])
		for j in rows + 1:
			var k: float = float(j) / rows
			var y: float = lerpf(y0, y1, k)
			var shelf: float = 0.5 + 0.5 * sin(y * 0.7 + noise.get_noise_2d(path[i].x, path[i].y) * 4.0)
			var d: float = (noise.get_noise_3d(path[i].x, y * 0.9, path[i].y) * 3.2 - shelf * 0.8) * rough * smoothstep(0.0, 0.10, k)
			var q: Vector2 = path[i] + outs[i] * d
			verts.append(Vector3(q.x, y, q.y))
			uvs.append(Vector2(run, y))
			var sh_: float = lerpf(0.66, 1.05, smoothstep(-1.2, 0.8, d / maxf(rough, 0.1)))
			tints.append(Color(sh_, sh_, sh_))
	for i in path.size() - 1:
		var o: Vector2 = outs[i] + outs[i + 1]
		for j in rows:
			var p0: int = i * (rows + 1) + j
			var p1: int = p0 + rows + 1
			for tri: Array in [[p0, p1, p0 + 1], [p1, p1 + 1, p0 + 1]]:
				var fn: Vector3 = (verts[tri[2]] - verts[tri[0]]).cross(verts[tri[1]] - verts[tri[0]])
				if fn.dot(Vector3(o.x, 0, o.y)) < 0.0:
					idx.append_array(PackedInt32Array([tri[0], tri[2], tri[1]]))
				else:
					idx.append_array(PackedInt32Array([tri[0], tri[1], tri[2]]))
	var mi := _part(_root, MeshKit.build(verts, uvs, idx, tints), rock("canyon", true, 0.0), Vector3.ZERO)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## A hole in a floor with a floor of its own `deep` below, and rock sides.
func pit(id: String, poly: PackedVector2Array, deep: float) -> void:
	var r: Room = R(id)
	var mid := Vector2.ZERO
	for p in poly:
		mid += p / poly.size()
	var keep: Node3D = _root
	_root = r.node
	var grown: PackedVector2Array = Geometry2D.offset_polygon(poly, 0.7)[0]
	slab([grown], r.c.y - deep, 0.6, rings(r.wing, mid))
	var body := StaticBody3D.new()
	_root.add_child(body)
	var ring := PackedVector2Array()
	for i in poly.size():
		var a: Vector2 = poly[i]
		var b: Vector2 = poly[(i + 1) % poly.size()]
		var n: int = maxi(1, int(a.distance_to(b) / 0.8))
		for k in n:
			ring.append(a.lerp(b, float(k) / n))
		var d: Vector2 = b - a
		var nr := Vector2(d.y, -d.x).normalized()
		if nr.dot((a + b) * 0.5 - mid) < 0.0:
			nr = -nr
		var at: Vector2 = (a + b) * 0.5 + nr * 0.5
		var cs := WorldProps.collider(body, Vector3(d.length() + 0.4, deep, 1.0), Vector3(at.x, r.c.y - deep * 0.5 - 0.02, at.y))
		cs.rotation.y = -d.angle()
	ring.append(ring[0])
	cliff(ring, r.c.y - 0.05, r.c.y - deep, mid, 0.0, r.wing, null, 0.0, 0.12)
	_root = keep


# ---------------------------------------------------------------------- ribs, by wing

func _shafts(r: Cell, hw: float) -> void:
	if r.piers <= 0 or (r as Nook).gape != Vector2.ZERO:
		return
	var body := StaticBody3D.new()
	r.node.add_child(body)
	var mid := Vector2(r.c.x, r.c.z)
	for i in r.piers:
		var a: float = TAU * (i + 0.5) / r.piers + 0.06 * sin(i * 2.0 + r.sd)
		var e: Vector2 = r.edge(a)
		var ok: bool = not r.bare.has_point(e)
		for o: Dictionary in r.openings:
			if _faces(r, o, e) and absf(_along(o, e) - float(o["g"])) < float(o["w"]) + 1.0:
				ok = false
		for w: Array in (r as Nook).wins:
			if absf(angle_difference(a, float(w[0]))) * _per_rad(r as Nook, float(w[0])) < float(w[1]) + 0.5:
				ok = false
		if not ok:
			continue
		var inn: Vector2 = (mid - e).normalized()
		var side := Vector3(-inn.y, 0, inn.x)
		var foot := Vector3(e.x + inn.x * 0.30, r.c.y, e.y + inn.y * 0.30)
		match r.wing:
			"pipes":
				# clay pipes standing in a rank, tallest in the middle, each with its mouth cut
				var list: Array = []
				var mouths: Array = []
				for k in 5:
					var tall: float = hw * [0.52, 0.74, 0.96, 0.80, 0.60][k] * (0.92 + 0.08 * sin(i * 3.0 + k))
					var at: Vector3 = foot + side * (k - 2) * 0.46
					list.append([MeshKit.column([[0.0, 0.12, 0.12], [0.5, 0.21, 0.21], [0.62, 0.24, 0.24], [0.70, 0.20, 0.20], [tall - 0.2, 0.19, 0.19], [tall, 0.25, 0.25], [tall - 0.02, 0.17, 0.17], [tall - 0.4, 0.15, 0.15]], 12), Transform3D(Basis.IDENTITY, at)])
					mouths.append([WorldProps.ball(), Transform3D(Basis(Vector3.UP, atan2(inn.x, inn.y)) * Basis.from_scale(Vector3(0.13, 0.10, 0.07)), at + Vector3(inn.x * 0.17, 1.0, inn.y * 0.17))])
				_part(r.node, bunch(list), clay(), Vector3.ZERO)
				_part(r.node, bunch(mouths), soot_mat(), Vector3.ZERO)
				var cs := WorldProps.collider(body, Vector3(2.3, hw * 0.9, 0.5), foot + Vector3(0, hw * 0.45, 0))
				cs.rotation.y = atan2(inn.x, inn.y)
			"works":
				# timber stanchions strapped with brass, and a bracket under the roof
				var tall: float = hw + 0.4
				_part(r.node, MeshKit.tube(PackedVector3Array([foot + Vector3(0, -0.05, 0), foot + Vector3(0, tall * 0.5, 0), foot + Vector3(inn.x * 0.25, tall, inn.y * 0.25)]), [Vector2(0.30, 0.24), Vector2(0.25, 0.20), Vector2(0.24, 0.20)], 4, side), pole(), Vector3.ZERO)
				_part(r.node, MeshKit.tube(PackedVector3Array([foot + Vector3(0, tall * 0.62, 0), foot + Vector3(inn.x * 0.9, tall * 0.86, inn.y * 0.9), foot + Vector3(inn.x * 1.7, tall + 0.5, inn.y * 1.7)]), [0.14, 0.13, 0.12], 4, side), pole(), Vector3.ZERO)
				for y: float in [0.5, tall * 0.5, tall * 0.78]:
					var band := _part(r.node, MeshKit.round_box(Vector3(0.62, 0.16, 0.50), 0.04), brass(), foot + Vector3(0, y, 0))
					band.rotation.y = atan2(inn.x, inn.y)
				WorldProps.cyl(body, 0.30, tall, foot)
			"loft", "still", "night", "lodge", "high":
				# the frames of a ship built upside down
				var pts := PackedVector3Array()
				var rad: Array = []
				var off: float = 0.42 if int(WING[r.wing]["skin"]) >= 2 else 0.86        # (clear of the flutes)
				for k in 6:
					var y: float = hw * k / 5.0
					pts.append(Vector3(e.x + inn.x * (off - 0.12 * sin(PI * k / 5.0)), r.c.y + y - 0.05, e.y + inn.y * (off - 0.12 * sin(PI * k / 5.0))))
					rad.append(Vector2(0.15, 0.24))
				if not r.tube and not r.crown:
					for k in range(1, 9):
						var phi: float = PI * 0.5 * k / 8.0
						var f: float = cos(phi) * (1.0 - off / maxf(r.rx, r.rz))
						pts.append(Vector3(mid.x + (e.x - mid.x) * f, r.c.y + hw + (r.h - hw) * sin(phi) - 0.14, mid.y + (e.y - mid.y) * f))
						rad.append(Vector2(0.14, 0.20 - 0.012 * k))
				_part(r.node, MeshKit.tube(pts, rad, 6, side), pole_grey() if r.wing == "still" else pole(), Vector3.ZERO)
				WorldProps.cyl(body, 0.24, hw, Vector3(e.x + inn.x * off, r.c.y, e.y + inn.y * off))
			_:
				# a buttress the wind left standing: a twist of rock, thin at the waist
				var pts := PackedVector3Array()
				var rad: Array = []
				for k in 9:
					var t: float = k / 8.0
					var y: float = hw * t
					var sw: float = sin(t * 4.0 + r.sd + i) * 0.34
					pts.append(foot + side * sw + Vector3(-inn.x * 0.1, y - 0.1, -inn.y * 0.1))
					rad.append(Vector2(0.30 + 0.75 * pow(absf(t - 0.45) * 1.7, 2.2), 0.34 + 0.30 * pow(absf(t - 0.45) * 1.7, 2.0)))
				_part(r.node, MeshKit.tube(pts, rad, 11, side), rock(r.wing), Vector3.ZERO)
				WorldProps.cyl(body, 0.36, hw, foot + Vector3(-inn.x * 0.1, 0, -inn.y * 0.1))


# ---------------------------------------------------------------------- ways and doorways

func _grow_way(hl: Dictionary) -> void:
	var ra: Room = R(hl["a"])
	var rb: Room = R(hl["b"])
	var side: String = hl["side"]
	var other: String = {"n": "s", "s": "n", "e": "w", "w": "e"}[side]
	var along_z: bool = side == "n" or side == "s"
	var g: float = hl["g"]
	var w: float = hl["w"]
	var h: float = hl["h"]
	var span_: Vector2 = way_span(hl)
	var s0: float = minf(span_.x, span_.y) - 0.35
	var s1: float = maxf(span_.x, span_.y) + 0.35
	var y: float = ra.c.y
	var at := func(across: float, up: float, s: float) -> Vector3: return Vector3(g + across, y + up, s) if along_z else Vector3(s, y + up, g + across)
	var body := StaticBody3D.new()
	_root.add_child(body)
	var mid: float = (s0 + s1) * 0.5
	var ln: float = s1 - s0
	var add := func(size: Vector3, pos: Vector3) -> void: WorldProps.collider(body, size if along_z else Vector3(size.z, size.y, size.x), pos)
	add.call(Vector3(w * 2.0 + 1.0, 0.8, ln), at.call(0.0, -0.402, mid))
	for sx: float in [-1.0, 1.0]:
		add.call(Vector3(1.0, h + 0.6, ln), at.call(sx * (w + 0.46), h * 0.5, mid))
	add.call(Vector3(w * 2.0 + 1.0, 0.6, ln), at.call(0.0, h + 0.36, mid))
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	var steps: int = maxi(3, int(ln / 0.5))
	var segs: int = ROUND_U.size() - 1
	var ends: Array[Vector2] = []
	for j in segs + 1:
		var v: float = g + ROUND_U[j] * w
		var e0: float = ra.wall_at(side, v)
		var e1: float = rb.wall_at(other, v)
		ends.append(Vector2(minf(e0, e1) - 0.02, maxf(e0, e1) + 0.02))
	for i in steps + 1:
		for j in segs + 1:
			var u: float = ROUND_U[j]
			var s: float = lerpf(ends[j].x, ends[j].y, float(i) / steps)
			var yy: float = round_(u, h + 0.05)
			var swell: float = 0.10 * sin(PI * i / steps) * (0.6 + 0.4 * sin(s * 2.6 + yy * 1.2))
			verts.append(at.call(u * (w + 0.02) * (1.0 + swell), yy * (1.0 + swell), s))
			uvs.append(Vector2(s, yy if absf(u) > 0.9 else h * 0.7 + (1.0 - absf(u)) * w))
	for i in steps:
		for j in segs:
			var p0: int = i * (segs + 1) + j
			var p1: int = p0 + segs + 1
			idx.append_array(PackedInt32Array([p0, p1, p0 + 1, p1, p1 + 1, p0 + 1]))
	for i in range(0, idx.size(), 3):
		var c: Vector3 = (verts[idx[i]] + verts[idx[i + 1]] + verts[idx[i + 2]]) / 3.0
		var eye: Vector3 = at.call(0.0, h * 0.4, c.z if along_z else c.x)
		var fn: Vector3 = (verts[idx[i + 2]] - verts[idx[i]]).cross(verts[idx[i + 1]] - verts[idx[i]])
		if fn.dot(eye - c) < 0.0:
			var t: int = idx[i + 1]
			idx[i + 1] = idx[i + 2]
			idx[i + 2] = t
	_part(_root, MeshKit.build(verts, uvs, idx), rock(ra.wing if ra.wing != "shaft" else rb.wing), Vector3.ZERO)
	var fl := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(w * 2.0 + 0.2, 0.1, ln) if along_z else Vector3(ln, 0.1, w * 2.0 + 0.2)
	fl.mesh = bm
	fl.material_override = rings(ra.wing, Vector2(ra.c.x, ra.c.z))
	fl.position = at.call(0.0, -0.053, mid)
	_root.add_child(fl)
	for e: Array in [[span_.x, ra, 1.0], [span_.y, rb, -1.0]]:
		var rr: Room = e[1]
		var into: float = -signf(span_.y - span_.x) * float(e[2])
		var keep: Node3D = _root
		_root = rr.node
		var own_side: String = side if float(e[2]) > 0.0 else other
		_lip = func(across: float) -> float: return rr.wall_at(own_side, g + across)
		_mouth(at, float(e[0]) + into * 0.16, into, w, h, 0.0, rr.wing, true)
		_root = keep


## The frame of a doorway: two poles steamed and bent into a hoop, wound about each other, lashed with rope.
func _mouth(at: Callable, _s: float, into: float, w: float, h: float, _foot: float, wing: String, _big: bool) -> void:
	var stick: Material = pole_grey() if wing == "still" else pole()
	for k in 2:
		var pts := PackedVector3Array()
		for i in 25:
			var u: float = -1.0 + i / 12.0
			var v: float = signf(u) * pow(absf(u), 0.72) if absf(u) > 0.0 else 0.0
			var wind_: float = float(i) * 0.9 + k * PI
			pts.append(at.call(v * (w + 0.16) + 0.09 * cos(wind_) * signf(v if v != 0.0 else 1.0), round_(v * 0.995, h + 0.10) + 0.10 + 0.07 * cos(wind_), _lip.call(v * w) + into * (0.26 + 0.11 * sin(wind_))))
		pts.insert(0, at.call(-w - 0.20 - 0.10 * k, -0.05, _lip.call(-w) + into * (0.30 + 0.10 * k)))
		pts.append(at.call(w + 0.20 + 0.10 * k, -0.05, _lip.call(w) + into * (0.30 + 0.10 * k)))
		_part(_root, MeshKit.tube(pts, _same(0.12, pts.size()), 7, (at.call(0.0, 0.0, 1.0) as Vector3) - (at.call(0.0, 0.0, 0.0) as Vector3)), stick, Vector3.ZERO)
	var binds: Array = []
	var right: Vector3 = (at.call(1.0, 0.0, 0.0) as Vector3) - (at.call(0.0, 0.0, 0.0) as Vector3)
	var fwd: Vector3 = right.cross(Vector3.UP).normalized()
	for u: float in [-0.99, -0.80, -0.34, 0.34, 0.80, 0.99]:
		var p: Vector3 = at.call(u * (w + 0.16), round_(u * 0.97, h + 0.10) * (0.55 if absf(u) > 0.9 else 1.0) + 0.10, _lip.call(u * w) + into * 0.26)
		for k in 3:
			binds.append([loop(0.22, 0.22, Vector2(0.035, 0.04), 12, 5), Transform3D(Basis(fwd, 0.0 if absf(u) > 0.9 else -signf(u) * (1.35 if absf(u) < 0.5 else 0.75)), p + Vector3(0, (k - 1) * 0.075, 0) if absf(u) > 0.9 else p + right * (k - 1) * 0.08)])
	_part(_root, bunch(binds), rope(), Vector3.ZERO)
	# a tuft of ribbon at the crown of it, in the colour of the wing
	for sx: float in [-1.0, 1.0]:
		streamer(at.call(sx * (w * 0.62), h * 0.98, _lip.call(sx * w * 0.62) + into * 0.5), 0.9, WING[wing]["c1"], WING[wing]["c2"], 0.12)


# ====================================================================== who can see what

func _find_near(r: Room) -> void:
	r.near = {r.id: true}
	for n1 in r.next:
		r.near[n1] = true
		for n2 in R(n1).next:
			r.near[n2] = true
	var tall: bool = r.id in SHAFTS
	for n1 in r.next:
		tall = tall or n1 in SHAFTS
	if tall:
		for s in SHAFTS:
			r.near[s] = true
			if r.id in SHAFTS:
				for n1 in R(s).next:
					r.near[n1] = true


func _show_rooms() -> void:
	if here == "":
		return
	var near: Dictionary = R(here).near
	var open := false
	for r in room_list:
		r.node.visible = near.has(r.id)
		open = open or (near.has(r.id) and (r as Nook).sky)
	if outside:
		outside.visible = open


func _make_sky() -> void:
	outside = Node3D.new()
	add_child(outside)
	_sky = MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = 340.0
	sph.height = 680.0
	sph.radial_segments = 48
	sph.rings = 24
	_sky.mesh = sph
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/aerie_sky.gdshader")
	var day: float = GameState.daylight()
	m.set_shader_parameter("top", Color(0.03, 0.06, 0.20).lerp(Color(0.13, 0.38, 0.76), day))
	m.set_shader_parameter("low", Color(0.26, 0.28, 0.48).lerp(Color(1.0, 0.82, 0.62), day))
	m.set_shader_parameter("rock", Color(0.20, 0.17, 0.32).lerp(Color(0.74, 0.35, 0.20), day))
	m.set_shader_parameter("cloud", Color(0.36, 0.40, 0.62).lerp(Color(1.0, 0.95, 0.90), day))
	m.set_shader_parameter("stars", 1.0 - day)
	m.render_priority = -100                    # (it is drawn first: the feet of the far rocks fade into it)
	_sky.material_override = m
	_sky.position = Vector3(0, 14, 0)
	_sky.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	outside.add_child(_sky)


## This place stands open to the day: more light than the other dungeons are given. (Everything touched here is set
## afresh whenever an area is entered: see main.gd, _apply_mood.)
func _daylight() -> void:
	var main_: Node = get_tree().get_first_node_in_group("main")
	if main_ == null or not main_.get("_env") is Environment:
		return
	var env: Environment = main_.get("_env")
	var day: float = GameState.daylight()
	env.ambient_light_color = Color(0.46, 0.52, 0.86).lerp(Color(0.86, 0.78, 0.80), day)
	env.ambient_light_energy = lerpf(0.36, 0.46, day)
	env.fog_light_color = Color(0.20, 0.22, 0.38).lerp(Color(0.96, 0.78, 0.64), day)
	env.fog_density = 0.0035
	env.background_color = Color(0.16, 0.10, 0.10)
	var sun: DirectionalLight3D = main_.get("_sun")
	if sun:
		sun.light_color = Color(0.62, 0.72, 1.0).lerp(Color(1.0, 0.92, 0.78), day)
		sun.light_energy = lerpf(0.26, 0.62, day)
		sun.rotation_degrees = Vector3(-52, -28, 0)


# ====================================================================== doors

## A door of sailcloth on battens, like the sail of a junk. It drops into the floor.
func door_at(pos: Vector3, along_x: bool, closed: bool) -> StaticBody3D:
	var d := StaticBody3D.new()
	d.position = pos + Vector3(0, 1.8 if closed else -2.2, 0)
	d.rotation.y = 0.0 if along_x else PI * 0.5
	WorldProps.collider(d, Vector3(4.0, 3.6, 0.5), Vector3.ZERO)
	var look: Dictionary = WING[_wing()]
	for k in 5:
		var y: float = -1.8 + 0.72 * k
		var c: Color = (look["c1"] as Color) if k % 2 == 0 else (look["c2"] as Color)
		var pts := PackedVector3Array()
		var rad: Array = []
		for j in 5:
			var t: float = j / 4.0
			pts.append(Vector3(0, y + 0.72 * t, 0))
			rad.append(Vector2(1.98, 0.07 + 0.12 * sin(PI * t)))
		_part(d, MeshKit.tube(pts, rad, 14, Vector3.RIGHT), cloth(c), Vector3.ZERO)
	var bat: Array = []
	for k in 6:
		bat.append([MeshKit.tube(PackedVector3Array([Vector3(-2.0, 0, 0), Vector3(0, 0.03 * sin(k * 2.0), 0), Vector3(2.0, 0, 0)]), [0.075, 0.09, 0.075], 7), Transform3D(Basis.IDENTITY, Vector3(0, clampf(-1.8 + 0.72 * k, -1.74, 1.74), 0))])
	for sx: float in [-1.0, 1.0]:
		bat.append([MeshKit.tube(PackedVector3Array([Vector3(sx * 1.9, -1.8, 0), Vector3(sx * 1.92, 0, 0), Vector3(sx * 1.9, 1.8, 0)]), _same(0.09, 3), 7), Transform3D.IDENTITY])
	_part(d, bunch(bat), pole(), Vector3.ZERO)
	d.set_meta("base_y", pos.y)
	_root.add_child(d)
	return d


## A great door that stands on a pin in the middle of its doorway and turns like a weathercock. turned = edge on.
func cock_door(pos: Vector3, along_x: bool, turned: bool, c1: Color = BLUE, c2: Color = CREAM) -> AnimatableBody3D:
	var d := AnimatableBody3D.new()
	d.sync_to_physics = false
	d.position = pos
	var base: float = 0.0 if along_x else PI * 0.5
	d.set_meta("shut", base)
	d.rotation.y = base + (PI * 0.5 if turned else 0.0)
	WorldProps.collider(d, Vector3(3.9, 3.5, 0.24), Vector3(0, 1.75, 0))
	# a disc of planks with the wind's face cut in it, and a fin of cloth to catch the draught
	var planks: Array = []
	var dark_: Array = []
	for k in 9:
		var x: float = -1.76 + k * 0.44
		var u: float = x / 1.98
		var tall: float = round_(u * 0.98, 3.5)
		(planks if k % 3 != 1 else dark_).append([MeshKit.round_box(Vector3(0.43, tall, 0.20), 0.04, 0.02, k), Transform3D(Basis.IDENTITY, Vector3(x, tall * 0.5, 0))])
	_part(d, bunch(planks), pole(), Vector3.ZERO)
	_part(d, bunch(dark_), oak(), Vector3.ZERO)
	var gilt: Array = []
	for sz: float in [-1.0, 1.0]:
		gilt.append([loop(0.92, 0.92, Vector2(0.05, 0.07), 34, 6), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 1.85, sz * 0.13))])
		for k in 3:
			var sp := PackedVector3Array()
			var rr: Array = []
			for i in 15:
				var a: float = k * TAU / 3.0 + i * 0.30
				var q: float = 0.08 + 0.80 * i / 14.0
				sp.append(Vector3(cos(a) * q, 1.85 + sin(a) * q, sz * 0.14))
				rr.append(0.02 + 0.045 * sin(PI * i / 14.0))
			gilt.append([MeshKit.tube(sp, rr, 6), Transform3D.IDENTITY])
	gilt.append([MeshKit.column([[-0.02, 0.17, 0.17], [0.1, 0.13, 0.13], [3.5, 0.10, 0.10], [3.62, 0.16, 0.16], [3.75, 0.04, 0.04]], 10), Transform3D.IDENTITY])
	_part(d, bunch(gilt), brass(), Vector3.ZERO)
	for sx: float in [-1.0, 1.0]:
		var fin := _part(d, poly_mesh(PackedVector2Array([Vector2(0.25, 0.3), Vector2(1.7, 0.45), Vector2(1.55, 1.7), Vector2(0.9, 2.6), Vector2(0.25, 3.0)] if sx > 0.0 else [Vector2(-0.25, 3.0), Vector2(-0.9, 2.6), Vector2(-1.55, 1.7), Vector2(-1.7, 0.45), Vector2(-0.25, 0.3)]), 0.16), cloth(c1 if sx > 0.0 else c2), Vector3(0, 0, sx * 0.14))
		fin.visible = false
	_root.add_child(d)
	return d


func turn_door(d: AnimatableBody3D, open: bool, at_once: bool = false) -> void:
	var want: float = float(d.get_meta("shut")) + (PI * 0.5 if open else 0.0)
	d.set_meta("turned", open)
	if at_once:
		d.rotation.y = want
		return
	Sfx.play("stone", -5.0, 1.3)
	Sfx.play("swing", -5.0, 0.4)
	create_tween().tween_property(d, "rotation:y", want + (TAU if open else 0.0), 2.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func way_lock(a: String, b: String, id: String, t: float = 0.5) -> StaticBody3D:
	var d: StaticBody3D = locked_door(way_point(a, b, t), way_ns(a, b), false, id)
	for sz: float in [-1.0, 1.0]:
		_part(d, MeshKit.round_box(Vector3(0.66, 0.80, 0.12), 0.05), brass(), Vector3(0, -0.35, sz * 0.24))
		_part(d, _ball, soot_mat(), Vector3(0, -0.28, sz * 0.31), Vector3(0.08, 0.08, 0.03))
		_part(d, MeshKit.round_box(Vector3(0.06, 0.2, 0.03), 0.01), soot_mat(), Vector3(0, -0.40, sz * 0.31))
		_part(d, MeshKit.tube(PackedVector3Array([Vector3(-1.9, 0.3, sz * 0.22), Vector3(-0.3, -0.25, sz * 0.27), Vector3(0.3, -0.25, sz * 0.27), Vector3(1.9, 0.3, sz * 0.22)]), _same(0.04, 4), 6), rope(), Vector3.ZERO)
	return d


# ====================================================================== the air

## A strip of cloth on whatever it is tied to. It shows what the air is doing where it hangs.
class Streamer extends MeshInstance3D:
	var _want := Vector3.ZERO
	var _now := Vector3.ZERO
	var _t := 0.0
	var forced := Vector3.INF          # for what is seen but not flown in: a set wind

	func _process(delta: float) -> void:
		if not is_visible_in_tree():
			return
		_t -= delta
		if _t <= 0.0:
			_t = 0.14 + randf() * 0.05
			var air: Vector3 = Wind.at(get_tree(), global_position) if forced == Vector3.INF else forced
			_want = global_basis.orthonormalized().inverse() * air.limit_length(8.0) / 8.0
			if _want.length() < 0.05:
				_want = Vector3.ZERO
		if _now != _want:
			_now = _now.move_toward(_want, delta * 1.6)
			set_instance_shader_parameter("blow", _now)


static var _strip: ArrayMesh


static func strip_mesh() -> ArrayMesh:
	if _strip == null:
		var verts := PackedVector3Array()
		var uvs := PackedVector2Array()
		var idx := PackedInt32Array()
		for i in 15:
			var v: float = i / 14.0
			var w: float = 0.5 * (1.0 - 0.45 * v)
			verts.append(Vector3(-w, -v, 0))
			verts.append(Vector3(w, -v, 0))
			uvs.append(Vector2(0, v))
			uvs.append(Vector2(1, v))
		for i in 14:
			var a: int = i * 2
			idx.append_array(PackedInt32Array([a, a + 1, a + 2, a + 1, a + 3, a + 2]))
		_strip = MeshKit.build(verts, uvs, idx)
	return _strip


func streamer(pos: Vector3, long: float = 1.4, c1: Color = RUST, c2: Color = CREAM, wide: float = 0.16, parent: Node3D = null) -> Streamer:
	var s := Streamer.new()
	s.mesh = strip_mesh()
	s.material_override = _mat("strm%s%s" % [c1.to_html(), c2.to_html()], func() -> ShaderMaterial:
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/aerie_streamer.gdshader")
		m.set_shader_parameter("colour", c1)
		m.set_shader_parameter("colour2", c2)
		m.set_shader_parameter("stripes", 3.0)
		return m)
	s.position = pos
	s.scale = Vector3(wide, 1, wide)
	s.extra_cull_margin = long + 1.0
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.set_instance_shader_parameter("long_", long)
	s.set_instance_shader_parameter("seed_", fposmod(pos.x * 3.1 + pos.z * 1.7, 9.0))
	s.scale = Vector3.ONE
	s.mesh = _wide_strip(wide)
	(parent if parent else _root).add_child(s)
	return s


static var _strips: Dictionary = {}


static func _wide_strip(w: float) -> ArrayMesh:
	var key: int = int(w * 100.0)
	if not _strips.has(key):
		var arr: Array = strip_mesh().surface_get_arrays(0)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		for i in v.size():
			v[i].x *= w
		arr[Mesh.ARRAY_VERTEX] = v
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		m.custom_aabb = AABB(Vector3(-1, -1.2, -1), Vector3(2, 2.4, 2))
		_strips[key] = m
	return _strips[key]


## A mouth in the floor that the wind comes out of: a rim of clay, slats that stand open or lie shut, and the column.
class Vent extends Node3D:
	var wind: Wind
	var slats: Array[Node3D] = []
	var open := false
	var sitters: Array = []             # whatever is sitting on it

	func blocked() -> bool:
		for s: Variant in sitters:
			if is_instance_valid(s) and not (s as Node).is_queued_for_deletion() and not bool((s as Node).get("dying")):
				return true
		return false

	func set_open(v: bool, at_once: bool = false) -> void:
		open = v
		for s in slats:
			if at_once or not is_inside_tree():
				s.rotation.x = -1.35 if v else 0.0
			else:
				create_tween().tween_property(s, "rotation:x", -1.35 if v else 0.0, 0.5).set_trans(Tween.TRANS_SINE)
		wind.on = v and not blocked()
		if at_once:
			wind.strength = 1.0 if wind.on else 0.0

	func _physics_process(_delta: float) -> void:
		var want: bool = open and not blocked()
		if wind.on != want:
			wind.on = want
			if want:
				Sfx.play("flare", -10.0, 0.7)


## h: how high the column stands over the vent.
func vent(pos: Vector3, rad: float, h: float, flow: float = 7.0, open: bool = true) -> Vent:
	var v := Vent.new()
	v.position = pos
	_root.add_child(v)
	var c: Color = Color(0.82, 0.48, 0.30) if _wing() != "pipes" else Color(0.90, 0.62, 0.38)
	_part(v, hoop(rad + 0.10, 0.10, 0.17), clay(c), Vector3.ZERO)
	_part(v, hoop(rad + 0.34, 0.02, 0.10, 32, 6), brass(), Vector3.ZERO)
	_part(v, MeshKit.column([[0.0, rad, rad], [0.02, rad, rad], [0.021, 0.01, 0.01]], 26), soot_mat(), Vector3.ZERO)
	var n: int = maxi(4, int(rad * 2.0 / 0.42))
	for k in n:
		var z: float = -rad + rad * 2.0 * (k + 0.5) / n
		var half: float = sqrt(maxf(0.05, rad * rad - z * z)) - 0.06
		var s := Node3D.new()
		s.position = Vector3(0, 0.07, z)
		v.add_child(s)
		_part(s, MeshKit.round_box(Vector3(half * 2.0, 0.05, 0.40), 0.02, 0.01, k), pole(), Vector3.ZERO)
		v.slats.append(s)
	v.wind = Wind.new(Vector3(rad * 1.9, h, rad * 1.9), Vector3(0, flow, 0))
	v.wind.position.y = h * 0.5
	v.add_child(v.wind)
	v.set_open(open, true)
	return v


func _circle(rad: float, y: float, n: int) -> PackedVector3Array:
	var pts := PackedVector3Array()
	for i in n + 1:
		pts.append(Vector3(cos(TAU * i / n) * rad, y, sin(TAU * i / n) * rad))
	return pts


## A stream of air from a to b, `wide` across: it carries her along, and very slightly up.
func stream(a: Vector3, b: Vector3, wide: float, speed: float, lift: float = 0.7) -> Wind:
	var d: Vector3 = b - a
	var w := Wind.new(Vector3(wide, wide * 0.9, d.length()), Vector3(0, lift, -speed))
	w.transform = Transform3D(Basis.looking_at(Vector3(d.x, 0, d.z).normalized() if absf(d.y) < 0.1 else d.normalized(), Vector3.UP), (a + b) * 0.5)
	_root.add_child(w)
	return w


## Dust that hangs where it is, and thin sheets of it: this is what still air looks like.
func still_air(at: Vector3, half: Vector3, n: int = 90, sheets: int = 4) -> void:
	var p: CPUParticles3D = FoeKit.motes(Color(0.80, 0.80, 0.84, 0.8), n, 0.02, 0.06, 14.0)
	p.position = at
	p.gravity = Vector3.ZERO
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = half
	p.preprocess = 14.0
	p.ready.connect(func() -> void: p.emitting = true)
	_root.add_child(p)
	for k in sheets:
		pall(at + Vector3(sin(k * 2.4) * half.x * 0.3, half.y * (-0.7 + 1.4 * (k + 0.5) / sheets), cos(k * 1.9) * half.z * 0.3), minf(half.x, half.z) * 1.5)


func pall(at: Vector3, rad: float, strength: float = 0.32) -> MeshInstance3D:
	var q := PlaneMesh.new()
	q.size = Vector2(rad * 2.0, rad * 2.0)
	var m := _mat("pall%.2f" % strength, func() -> ShaderMaterial:
		var s := ShaderMaterial.new()
		s.shader = load("res://shaders/aerie_pall.gdshader")
		s.set_shader_parameter("strength", strength)
		return s)
	var mi := _part(_root, q, m, at)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## A heap of old dust, soft-edged, with odds and ends in it.
func fluff(pos: Vector3, rad: float, seed_: int, parent: Node3D = null) -> void:
	var hold := Node3D.new()
	hold.position = pos
	(parent if parent else _root).add_child(hold)
	var g := RandomNumberGenerator.new()
	g.seed = seed_
	var list: Array = []
	for k in 7:
		var a: float = g.randf() * TAU
		var q: float = rad * 0.62 * sqrt(g.randf()) if k > 0 else 0.0
		var s: float = rad * g.randf_range(0.34, 0.62)
		list.append([MeshKit.blob(g.randi() % 40, 0.17, 1.7, 0.85), Transform3D(Basis(Vector3.UP, g.randf() * 6.0).scaled(Vector3(s * 1.25, s * 0.52, s * 1.1)), Vector3(cos(a) * q, 0.02, sin(a) * q))])
	_part(hold, bunch(list), lint(), Vector3.ZERO)
	var bits: Array = []
	for k in 5:
		var a: float = g.randf() * TAU
		bits.append([MeshKit.tube(MeshKit.bezier(Vector3(-0.2, 0, 0), Vector3(-0.05, 0.10, 0.04), Vector3(0.08, 0.12, 0.03), Vector3(0.26, 0.18, -0.03), 6), [Vector2(0.004, 0.006), Vector2(0.004, 0.03), Vector2(0.005, 0.05), Vector2(0.005, 0.05), Vector2(0.004, 0.035), Vector2(0.003, 0.02), Vector2(0.002, 0.003)], 5, Vector3.UP), Transform3D(Basis(Vector3.UP, a), Vector3(cos(a) * rad * 0.5, rad * 0.24, sin(a) * rad * 0.5))])
	_part(hold, bunch(bits), paint("quill", Color(0.82, 0.80, 0.80), {"outline": 0.0, "double_sided": true}), Vector3.ZERO)


# ====================================================================== cloth, kites, and things made of poles

## A flat many-sided piece of cloth, bellied out toward +z by `belly`. Points go round.
static func poly_mesh(pts: PackedVector2Array, belly: float = 0.0, rings_: int = 4) -> ArrayMesh:
	var mid := Vector2.ZERO
	for p in pts:
		mid += p / pts.size()
	var edge := PackedVector2Array()
	for i in pts.size():
		for k in 4:
			edge.append(pts[i].lerp(pts[(i + 1) % pts.size()], k / 4.0))
	var box := Rect2(pts[0], Vector2.ZERO)
	for p in pts:
		box = box.expand(p)
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	var n: int = edge.size()
	for j in rings_ + 1:
		var f: float = float(j) / rings_
		for e in edge:
			var q: Vector2 = mid.lerp(e, f)
			verts.append(Vector3(q.x, q.y, belly * (1.0 - f * f)))
			uvs.append(Vector2((q.x - box.position.x) / maxf(box.size.x, 0.01), (q.y - box.position.y) / maxf(box.size.y, 0.01)))
	for j in rings_:
		for i in n:
			var a: int = j * n + i
			var b: int = j * n + (i + 1) % n
			idx.append_array(PackedInt32Array([a, a + n, b, b, a + n, b + n]))
	for i in range(0, idx.size(), 3):
		if (verts[idx[i + 2]] - verts[idx[i]]).cross(verts[idx[i + 1]] - verts[idx[i]]).z < 0.0:
			var t: int = idx[i + 1]
			idx[i + 1] = idx[i + 2]
			idx[i + 2] = t
	return MeshKit.build(verts, uvs, idx)


const KITES := {
	"diamond": {"c": Color(0.86, 0.16, 0.12), "c2": Color(1.0, 0.82, 0.36), "pts": [[0.0, 1.0], [0.72, 0.28], [0.0, -1.0], [-0.72, 0.28]], "tails": 1},
	"moon": {"c": Color(0.96, 0.94, 0.86), "c2": Color(0.16, 0.22, 0.56), "pts": [[0.0, 0.92], [0.65, 0.65], [0.92, 0.0], [0.65, -0.65], [0.0, -0.92], [-0.65, -0.65], [-0.92, 0.0], [-0.65, 0.65]], "tails": 2},
	"delta": {"c": Color(0.08, 0.36, 0.78), "c2": Color(0.98, 0.92, 0.76), "pts": [[0.0, 0.80], [1.25, -0.62], [0.32, -0.40], [0.0, -0.75], [-0.32, -0.40], [-1.25, -0.62]], "tails": 3},
	"fish": {"c": Color(0.10, 0.60, 0.34), "c2": Color(1.0, 0.74, 0.24), "pts": [[0.0, 1.05], [0.52, 0.55], [0.55, 0.0], [0.16, -0.48], [0.62, -1.05], [0.0, -0.80], [-0.62, -1.05], [-0.16, -0.48], [-0.55, 0.0], [-0.52, 0.55]], "tails": 0},
	"box": {"c": Color(0.98, 0.60, 0.10), "c2": Color(0.50, 0.12, 0.36), "pts": [[-0.62, 0.95], [0.62, 0.95], [0.62, 0.32], [-0.62, 0.32]], "tails": 0},
}


## One of the five kites, about 2 m high at size 1, facing +z.
## `far`: it is a long way off, and the haze is not to dim it.
func kite(parent: Node3D, kind: String, size: float, tails: bool = true, stiff: bool = false, far: bool = false) -> Node3D:
	var k: Dictionary = KITES[kind]
	var hold := Node3D.new()
	hold.scale = Vector3.ONE * size
	parent.add_child(hold)
	var pts := PackedVector2Array()
	for q: Array in k["pts"]:
		pts.append(Vector2(q[0], q[1]))
	var glow_ := func(c: Color) -> Material: return _far_dye(c) if far else _mat("kite" + c.to_html(), func() -> ShaderMaterial: return Mats.toon(c, {"outline": 0.0, "double_sided": true, "shade_soft": 0.4, "emission": c * 0.35}))
	_part(hold, poly_mesh(pts, 0.0 if stiff else 0.12), glow_.call(k["c"]), Vector3.ZERO)
	if kind == "box":
		_part(hold, poly_mesh(PackedVector2Array([Vector2(-0.62, -0.32), Vector2(0.62, -0.32), Vector2(0.62, -0.95), Vector2(-0.62, -0.95)]), 0.0 if stiff else 0.12), glow_.call(k["c"]), Vector3.ZERO)
	# the mark on it, in its other colour
	var mark: PackedVector2Array = PackedVector2Array()
	match kind:
		"moon":
			for i in 11:
				var a: float = -1.35 + 2.7 * i / 10.0
				mark.append(Vector2(cos(a) * 0.62 - 0.12, sin(a) * 0.62))
			for i in 9:
				var a: float = 1.1 - 2.2 * i / 8.0
				mark.append(Vector2(cos(a) * 0.52 - 0.32 + 0.06, sin(a) * 0.52))
		"fish":
			mark = PackedVector2Array([Vector2(-0.44, 0.30), Vector2(0.44, 0.30), Vector2(0.46, 0.10), Vector2(-0.46, 0.10)])
		_:
			for q in pts:
				mark.append(q * 0.46 + (Vector2(0, 0.34) if kind == "box" else Vector2.ZERO))
	if kind == "moon":
		var arc := PackedVector3Array()
		var rad: Array = []
		for i in 13:
			var a: float = -1.5 + 3.0 * i / 12.0
			arc.append(Vector3(cos(a) * 0.42 - 0.06, sin(a) * 0.52, 0.10 if not stiff else 0.02))
			rad.append(Vector2(0.02 + 0.16 * sin(PI * i / 12.0), 0.02))
		_part(hold, MeshKit.tube(arc, rad, 6), glow_.call(k["c2"]), Vector3.ZERO)
	else:
		_part(hold, poly_mesh(mark, 0.0 if stiff else 0.05), glow_.call(k["c2"]), Vector3(0, 0, 0.09 if not stiff else 0.02))
	if not stiff:
		var spars: Array = []
		var top: Vector2 = pts[0]
		if kind == "box":
			for x: float in [-0.62, 0.62]:
				spars.append([MeshKit.tube(PackedVector3Array([Vector3(x, 1.1, 0), Vector3(x, -1.1, 0)]), [0.03, 0.03], 5), Transform3D.IDENTITY])
		else:
			spars.append([MeshKit.tube(PackedVector3Array([Vector3(0, top.y, -0.01), Vector3(0, -0.9, -0.01)]), [0.025, 0.025], 5), Transform3D.IDENTITY])
			spars.append([MeshKit.tube(PackedVector3Array([Vector3(-0.62, 0.2, -0.01), Vector3(0, 0.34, 0.02), Vector3(0.62, 0.2, -0.01)]), [0.02, 0.025, 0.02], 5), Transform3D.IDENTITY])
		_part(hold, bunch(spars), pole(), Vector3.ZERO)
	if tails:
		for i in int(k["tails"]):
			var x: float = (i - (int(k["tails"]) - 1) * 0.5) * (0.5 if kind != "delta" else 0.95)
			if stiff:
				var tl := PackedVector3Array()
				for j in 9:
					tl.append(Vector3(x + 0.10 * sin(j * 1.2), -0.8 - j * 0.14, 0.01))
				_part(hold, MeshKit.tube(tl, _same(0.03, 9), 4), glow_.call(k["c2"]), Vector3.ZERO)
			else:
				var s := streamer(Vector3(x, -0.72 if kind != "diamond" else -0.98, 0), 2.6 * size, k["c2"], k["c"], 0.12 * size, hold)
				s.scale = Vector3.ONE / size
				s.forced = Vector3(4.0, 0.6, 1.0)
	return hold


static var _dyes: Dictionary = {}


static func _far_dye(c: Color) -> StandardMaterial3D:
	if not _dyes.has(c):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.disable_fog = true
		m.albedo_color = c.darkened(0.06)
		_dyes[c] = m
	return _dyes[c]


## A panel of sailcloth hung from a yard by its top edge, w wide and h long. Faces +z.
func sail(parent: Node3D, pos: Vector3, w: float, h: float, c: Color, belly: float = 0.3, yaw: float = 0.0, yard: bool = true) -> Node3D:
	var hold := Node3D.new()
	hold.position = pos
	hold.rotation.y = yaw
	parent.add_child(hold)
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	var nx := 14
	var ny := 14
	for i in nx + 1:
		var u: float = float(i) / nx
		for j in ny + 1:
			var v: float = float(j) / ny
			var cut: float = 0.10 * h * sin(PI * u) * v           # the foot of it is cut in a curve
			verts.append(Vector3((u - 0.5) * w * (1.0 - 0.10 * sin(PI * v)), -v * h + cut, belly * sin(PI * v) * sin(PI * clampf(u, 0.05, 0.95)) + 0.03 * sin(u * 19.0 + v * 3.0)))
			uvs.append(Vector2(u, v))
			var seam: float = 0.72 if posmod(i, 4) == 0 else 1.0
			cols.append(Color(seam, seam, seam))
	for i in nx:
		for j in ny:
			var p0: int = i * (ny + 1) + j
			var p1: int = p0 + ny + 1
			idx.append_array(PackedInt32Array([p0, p1, p0 + 1, p1, p1 + 1, p0 + 1]))
	_part(hold, MeshKit.build(verts, uvs, idx, cols), cloth(c), Vector3.ZERO)
	if yard:
		_part(hold, MeshKit.tube(PackedVector3Array([Vector3(-w * 0.58, 0.02, 0), Vector3(0, 0.07, 0), Vector3(w * 0.58, 0.02, 0)]), [0.05, 0.08, 0.05], 7), pole(), Vector3.ZERO)
	return hold


## A work-table: boards on two trestles, with a cloth thrown over it. `size` as it stands.
func trestle(pos: Vector3, size: Vector3, yaw: float, c: Color) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.position = pos
	b.rotation.y = yaw
	_root.add_child(b)
	WorldProps.collider(b, size, Vector3(0, size.y * 0.5, 0))
	var l: Array = []
	var n: int = maxi(2, int(size.z / 0.36))
	for k in n:
		var w: float = size.z / n
		l.append([MeshKit.round_box(Vector3(size.x * (1.0 - 0.03 * absf(sin(k * 2.0))), 0.09, w * 0.95), 0.025, 0.02, k), Transform3D(Basis.IDENTITY, Vector3(0.02 * sin(k * 3.0), size.y - 0.05, -size.z * 0.5 + w * (k + 0.5)))])
	for sx: float in [-1.0, 1.0]:
		var x: float = sx * size.x * 0.34
		for sz: float in [-1.0, 1.0]:
			l.append([MeshKit.tube(PackedVector3Array([Vector3(x, size.y - 0.08, sz * size.z * 0.12), Vector3(x, 0.0, sz * size.z * 0.46)]), [0.05, 0.06], 6), Transform3D.IDENTITY])
		l.append([MeshKit.tube(PackedVector3Array([Vector3(x, size.y * 0.42, -size.z * 0.33), Vector3(x, size.y * 0.42, size.z * 0.33)]), [0.035, 0.035], 6), Transform3D.IDENTITY])
	l.append([MeshKit.tube(PackedVector3Array([Vector3(-size.x * 0.34, size.y * 0.42, 0), Vector3(size.x * 0.34, size.y * 0.42, 0)]), [0.035, 0.035], 6), Transform3D.IDENTITY])
	_part(b, bunch(l), pole(), Vector3.ZERO)
	# the cloth lies along the top and hangs down at one side
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	for i in 13:
		var u: float = i / 12.0
		for j in 9:
			var v: float = j / 8.0
			var z: float = -size.z * 0.42 + size.z * 1.0 * v
			var over: float = maxf(0.0, z - size.z * 0.5)
			var y: float = size.y + 0.015 + 0.012 * sin(u * 14.0 + v * 5.0)
			if j >= 7:
				z = size.z * 0.5 + 0.03 + 0.05 * sin(u * 17.0) * (j - 6)
				y = size.y - (j - 6) * 0.20 - 0.03 * sin(u * 9.0)
			verts.append(Vector3(-size.x * 0.40 + size.x * 0.66 * u + 0.05 * v + over * 0.0, y, z))
			uvs.append(Vector2(u, v))
	for i in 12:
		for j in 8:
			var p0: int = i * 9 + j
			idx.append_array(PackedInt32Array([p0, p0 + 9, p0 + 1, p0 + 9, p0 + 10, p0 + 1]))
	_part(b, MeshKit.build(verts, uvs, idx), cloth(c), Vector3.ZERO)
	# shears, and a ball of twine
	_part(b, _ball, rope(), Vector3(size.x * 0.38, size.y + 0.10, -size.z * 0.2), Vector3.ONE * 0.11)
	for q: float in [-0.14, 0.14]:
		_part(b, MeshKit.tube(PackedVector3Array([Vector3(size.x * 0.36, size.y + 0.03, size.z * 0.12), Vector3(size.x * 0.36 - 0.34, size.y + 0.03, size.z * 0.12 + q)]), [Vector2(0.03, 0.012), Vector2(0.008, 0.008)], 5), steel(), Vector3.ZERO)
		_part(b, loop(0.05, 0.05, Vector2(0.012, 0.012), 12, 4), steel(), Vector3(size.x * 0.36 + 0.08, size.y + 0.025, size.z * 0.12 - q * 0.45))
	return b


## A coil of rope lying on the floor.
func coil(pos: Vector3, rad: float = 0.42, turns: int = 5) -> void:
	var pts := PackedVector3Array()
	for i in turns * 14:
		var a: float = i * TAU / 14.0
		var lay_: float = float(i) / 14.0
		pts.append(Vector3(cos(a) * rad * (1.0 - 0.05 * sin(lay_ * 2.0)), 0.05 + lay_ * 0.075, sin(a) * rad * (1.0 - 0.04 * cos(lay_ * 3.0))))
	_part(_root, MeshKit.tube(pts, _same(0.055, pts.size()), 5, Vector3.UP), rope(), pos)


## A basket, round and woven, with rolled cloth standing in it.
func basket(pos: Vector3, s: float = 1.0, seed_: int = 1) -> void:
	var b := StaticBody3D.new()
	b.position = pos
	_root.add_child(b)
	_part(b, WorldProps.mesh("aerie_basket", func() -> Mesh:
		var l: Array = [[MeshKit.column([[0.0, 0.34, 0.34], [0.1, 0.40, 0.40], [0.62, 0.48, 0.48], [0.60, 0.42, 0.42], [0.12, 0.34, 0.34]], 18), Transform3D.IDENTITY]]
		for k in 8:
			var q: float = 0.40 + 0.010 * k
			l.append([loop(q, q, Vector2(0.030, 0.045), 22, 5), Transform3D(Basis(Vector3.UP, k * 0.7), Vector3(0, 0.05 + k * 0.078, 0))])
		return bunch(l)), rope(), Vector3.ZERO, Vector3.ONE * s)
	var look: Dictionary = WING[_wing()]
	for k in 4:
		var c: Color = [look["c1"], look["c2"], RUST, GOLDEN][(k + seed_) % 4]
		if _wing() == "still":
			c = look["c2"]
		var a: float = k * 1.7 + seed_
		_part(b, MeshKit.tube(PackedVector3Array([Vector3(cos(a) * 0.12, 0.12, sin(a) * 0.12) * s, Vector3(cos(a) * 0.22, 0.95 + 0.2 * sin(k * 2.0), sin(a) * 0.22) * s]), [0.11 * s, 0.12 * s], 9), cloth(c), Vector3.ZERO)
	WorldProps.cyl(b, 0.46 * s, 0.75 * s)


## A lantern of waxed cloth on a cord.
func lantern(pos: Vector3, c: Color, energy: float = 2.0, reach: float = 9.0, cord: float = 1.4) -> void:
	var hold := Node3D.new()
	hold.position = pos
	_root.add_child(hold)
	_part(hold, MeshKit.column([[-0.34, 0.10, 0.10], [-0.28, 0.20, 0.20], [0.0, 0.30, 0.30], [0.28, 0.20, 0.20], [0.34, 0.10, 0.10]], 8), glow_mat("lamp" + c.to_html(), c, 0.9), Vector3.ZERO)
	var ribs_: Array = []
	for k in 8:
		var a: float = TAU * k / 8.0
		var o := Vector3(cos(a), 0, sin(a))
		ribs_.append([MeshKit.tube(PackedVector3Array([o * 0.11 + Vector3(0, -0.36, 0), o * 0.22 + Vector3(0, -0.26, 0), o * 0.31, o * 0.22 + Vector3(0, 0.26, 0), o * 0.11 + Vector3(0, 0.36, 0)]), _same(0.014, 5), 4), Transform3D.IDENTITY])
	ribs_.append([MeshKit.tube(PackedVector3Array([Vector3(0, 0.34, 0), Vector3(0, 0.34 + cord, 0)]), [0.015, 0.015], 4), Transform3D.IDENTITY])
	_part(hold, bunch(ribs_), pole(), Vector3.ZERO)
	_light(pos + Vector3(0, -0.3, 0), c, energy, reach)


## A bracket on the wall with a lantern on it.
func sconce(r: Room, a: float, y: float, energy: float = 2.0, reach: float = 9.0) -> void:
	var t: Transform3D = wall_spot(r, a, 0.35, y)
	_part(_root, MeshKit.tube(PackedVector3Array([t * Vector3(0, 0.1, -0.4), t * Vector3(0, 0.55, 0.1), t * Vector3(0, 0.62, 0.62), t * Vector3(0, 0.45, 0.78)]), [0.07, 0.06, 0.05, 0.02], 6), pole() if r.wing != "still" else pole_grey(), Vector3.ZERO)
	if r.wing == "still":
		_part(_root, MeshKit.column([[-0.3, 0.08, 0.08], [0.0, 0.26, 0.26], [0.3, 0.08, 0.08]], 7), lint(), t * Vector3(0, 0.02, 0.76))
		_light(t * Vector3(0, 0.2, 1.2), WING["still"]["lamp"], energy * 0.6, reach)
	else:
		lantern(t * Vector3(0, 0.02, 0.76), WING[r.wing]["lamp"], energy, reach, 0.12)


## A weather-vane: an arrow with a tail of cloth, on a post. It is only ever as clever as the wind.
func vane(pos: Vector3, yaw: float, tall: float = 2.0, c: Color = RUST, s: float = 1.0) -> Node3D:
	var hold := Node3D.new()
	hold.position = pos
	_root.add_child(hold)
	_part(hold, MeshKit.column([[0.0, 0.16, 0.16], [0.12, 0.09, 0.09], [tall, 0.05, 0.05], [tall + 0.12, 0.09, 0.09], [tall + 0.2, 0.02, 0.02]], 9), brass(), Vector3.ZERO)
	var head := Node3D.new()
	head.position.y = tall
	head.rotation.y = yaw
	hold.add_child(head)
	_part(head, MeshKit.tube(PackedVector3Array([Vector3(0, 0, -0.75) * s, Vector3(0, 0, 0.8) * s]), [0.03, 0.03], 6), brass(), Vector3.ZERO)
	_part(head, MeshKit.gem(4, 0.16 * s, 0.36 * s, 0.05 * s, 0.02), brass(), Vector3(0, 0, 0.8) * s).rotation.x = PI * 0.5
	var fin := _part(head, poly_mesh(PackedVector2Array([Vector2(0.15, 0.0), Vector2(0.95, 0.42), Vector2(0.72, 0.0), Vector2(0.95, -0.42)]), 0.0), cloth(c), Vector3.ZERO, Vector3.ONE * s)
	fin.rotation.y = PI * 0.5
	return head


## A toothed wheel lying in its own xy plane.
func cog(rad: float, teeth: int, thick: float = 0.14) -> ArrayMesh:
	var key: String = "aerie_cog%d_%d" % [int(rad * 100.0), teeth]
	return WorldProps.mesh(key, func() -> Mesh:
		var l: Array = [[loop(rad * 0.84, rad * 0.84, Vector2(thick * 0.6, rad * 0.12), 40, 6), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO)]]
		for k in teeth:
			var a: float = TAU * k / teeth
			l.append([MeshKit.round_box(Vector3(rad * 0.20, PI * rad / teeth * 0.9, thick), 0.02), Transform3D(Basis(Vector3.BACK, a), Vector3(cos(a), sin(a), 0) * rad * 0.99)])
		for k in 5:
			var a: float = TAU * k / 5.0
			l.append([MeshKit.tube(PackedVector3Array([Vector3.ZERO, Vector3(cos(a), sin(a), 0) * rad * 0.80]), [rad * 0.09, rad * 0.06], 6), Transform3D.IDENTITY])
		l.append([MeshKit.column([[-thick, rad * 0.17, rad * 0.17], [thick, rad * 0.17, rad * 0.17]], 12), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO)])
		return bunch(l)) as ArrayMesh


## Words painted on a scrap of sail, laced into a frame on two legs.
func carving(pos: Vector3, yaw: float, text: Variant, prompt: String = "Read the board", reach: float = 2.2) -> Interactable:
	var n := StaticBody3D.new()
	n.position = pos
	n.rotation.y = yaw
	_root.add_child(n)
	var gray: bool = _wing() == "still"
	var frame: Array = []
	for sx: float in [-1.0, 1.0]:
		frame.append([MeshKit.tube(PackedVector3Array([Vector3(sx * 0.66, 0, 0.12), Vector3(sx * 0.55, 0.8, 0), Vector3(sx * 0.50, 1.78, -0.20)]), [0.05, 0.05, 0.035], 6), Transform3D.IDENTITY])
		frame.append([MeshKit.tube(PackedVector3Array([Vector3(sx * 0.42, 0, -0.50), Vector3(sx * 0.50, 1.55, -0.16)]), [0.04, 0.03], 6), Transform3D.IDENTITY])
	for y: float in [0.80, 1.62]:
		frame.append([MeshKit.tube(PackedVector3Array([Vector3(-0.68, y, 0.02 - 0.20 * (y - 0.7)), Vector3(0.68, y + 0.02, 0.02 - 0.20 * (y - 0.7))]), [0.04, 0.04], 6), Transform3D.IDENTITY])
	_part(n, bunch(frame), pole_grey() if gray else pole(), Vector3.ZERO)
	var face := Node3D.new()
	face.position = Vector3(0, 1.21, -0.05)
	face.rotation.x = -0.20
	n.add_child(face)
	_part(face, poly_mesh(PackedVector2Array([Vector2(-0.46, 0.33), Vector2(0.0, 0.30), Vector2(0.46, 0.34), Vector2(0.44, 0.0), Vector2(0.47, -0.34), Vector2(0.0, -0.31), Vector2(-0.46, -0.33), Vector2(-0.44, 0.0)]), 0.03), paint("page%s" % gray, Color(0.95, 0.88, 0.70) if not gray else Color(0.70, 0.69, 0.70), {"outline": 0.0, "double_sided": true, "grain": 0.25, "grain_scale": 8.0, "emission": Color(0.12, 0.10, 0.06)}), Vector3.ZERO)
	var ink: Array = []
	for k in 5:
		ink.append([MeshKit.round_box(Vector3(0.60 - 0.18 * absf(sin(k * 2.0)), 0.026, 0.012), 0.008), Transform3D(Basis.IDENTITY, Vector3(-0.03 - 0.05 * absf(sin(k * 2.0)), 0.21 - k * 0.10, 0.04))])
	_part(face, bunch(ink), soot_mat(), Vector3.ZERO)
	var lace: Array = []
	for k in 5:
		for sy: float in [-1.0, 1.0]:
			lace.append([MeshKit.tube(PackedVector3Array([Vector3(-0.40 + k * 0.20, sy * 0.30, 0.02), Vector3(-0.36 + k * 0.20, sy * 0.42, 0.03)]), [0.012, 0.012], 4), Transform3D.IDENTITY])
	_part(face, bunch(lace), rope(), Vector3.ZERO)
	WorldProps.collider(n, Vector3(1.2, 1.7, 0.4), Vector3(0, 0.85, -0.12))
	var it := Interactable.new(prompt, reach, func() -> void: tell(text.call() if text is Callable else str(text)))
	it.position = Vector3(0, 1.0, 0.7)
	n.add_child(it)
	return it


## A lever: an oar in a rowlock. Returns [interactable, arm].
func lever(pos: Vector3, yaw: float, prompt: String, action: Callable, reach: float = 2.0) -> Array:
	var n := StaticBody3D.new()
	n.position = pos
	n.rotation.y = yaw
	_root.add_child(n)
	_part(n, MeshKit.column([[0.0, 0.34, 0.30], [0.10, 0.30, 0.26], [0.22, 0.20, 0.17], [0.56, 0.15, 0.13], [0.66, 0.20, 0.16]], 9), wood(_wing()), Vector3.ZERO)
	for sx: float in [-1.0, 1.0]:
		_part(n, MeshKit.tube(PackedVector3Array([Vector3(sx * 0.10, 0.60, 0), Vector3(sx * 0.17, 0.74, 0), Vector3(sx * 0.13, 0.90, 0)]), [0.05, 0.04, 0.03], 6), brass(), Vector3.ZERO)
	var arm := Node3D.new()
	arm.position.y = 0.76
	arm.rotation.x = -0.5
	n.add_child(arm)
	_part(arm, MeshKit.tube(PackedVector3Array([Vector3(0, -0.07, 0), Vector3(0, 0.30, 0), Vector3(0, 0.80, 0)]), [0.05, 0.045, 0.035], 7), pole(), Vector3.ZERO)
	_part(arm, MeshKit.column([[0.58, 0.05, 0.05], [0.62, 0.065, 0.065], [0.84, 0.06, 0.06], [0.88, 0.02, 0.02]], 9), rope(), Vector3.ZERO)
	WorldProps.collider(n, Vector3(0.5, 1.1, 0.5), Vector3(0, 0.55, 0))
	var it := Interactable.new(prompt, reach, action)
	it.position = Vector3(0, 1.0, 0.5)
	n.add_child(it)
	return [it, arm]


## (The shared mural says all it has to say in one breath: this one can turn a page.)
func mural(pos: Vector3, yaw: float, text: String, robe: Color, shadow: bool = false, thing: int = -1) -> void:
	super(pos, yaw, "", robe, shadow, thing)
	for c in _root.get_child(_root.get_child_count() - 1).get_children():
		if c is Interactable:
			(c as Interactable).action = func() -> void: tell(text)


func _wing() -> String:
	for r in room_list:
		if r.node == _root:
			return r.wing
	return "shaft"


func dull(p: EggPlate) -> void:
	(p._dish.get_child(0) as MeshInstance3D).material_override = clay()


## A shelf of rock sticking out of a wall: a wedge of floor between two angles about c, from r0 out to r1, its top at y.
func shelf(c: Vector2, r0: float, r1: float, a0: float, a1: float, y: float, wing: String, deep: float = 1.4) -> StaticBody3D:
	var poly := PackedVector2Array()
	var n: int = maxi(3, int(absf(a1 - a0) * r1 / 0.8))
	for i in n + 1:
		var a: float = lerpf(a0, a1, float(i) / n)
		poly.append(c + Vector2(cos(a), sin(a)) * r1)
	for i in n + 1:
		var a: float = lerpf(a1, a0, float(i) / n)
		var bite: float = 0.22 * sin(a * 11.0) + 0.5 * pow(absf(float(i) / n - 0.5) * 2.0, 4.0)
		poly.append(c + Vector2(cos(a), sin(a)) * (r0 + bite))
	return ledge_of(poly, y, wing, deep, c)


## A ledge of any plan, with rock hanging under it. `mid`: what it leans away from (its wall is on the far side).
func ledge_of(poly: PackedVector2Array, y: float, wing: String, deep: float = 1.4, mid: Vector2 = Vector2.INF) -> StaticBody3D:
	var b: StaticBody3D = slab([poly], y, 0.5, rings(wing, poly[0]))
	var own := Vector2.ZERO
	for p in poly:
		own += p / poly.size()
	var toward: Vector2 = own if mid == Vector2.INF else own + (own - mid).normalized() * 1.2
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	var n: int = poly.size()
	var run := 0.0
	for i in n + 1:
		var p: Vector2 = poly[i % n]
		if i > 0:
			run += p.distance_to(poly[i - 1])
		for j in 4:
			var k: float = j / 3.0
			var q: Vector2 = p.lerp(toward, 0.72 * k * k + 0.05 * sin(run * 2.0) * k)
			verts.append(Vector3(q.x, y - 0.48 - deep * k + 0.14 * sin(run * 1.7 + j) * k, q.y))
			uvs.append(Vector2(run, -deep * k))
	for i in n:
		for j in 3:
			var p0: int = i * 4 + j
			var p1: int = p0 + 4
			idx.append_array(PackedInt32Array([p0, p1, p0 + 1, p1, p1 + 1, p0 + 1]))
	var top: int = verts.size()
	verts.append(Vector3(toward.x, y - 0.5 - deep, toward.y))
	uvs.append(Vector2(0, -deep))
	for i in n:
		idx.append_array(PackedInt32Array([i * 4 + 3, (i + 1) * 4 + 3, top]))
	_part(b, MeshKit.build(verts, uvs, idx), rock(wing, true), Vector3.ZERO)
	return b


## Hanging things and standing things along a room's walls. Call once a room has its own things in it.
func dress_room(id: String, n: int, avoid: Array = []) -> void:
	var r: Room = enter(id)
	var g := RandomNumberGenerator.new()
	g.seed = hash(id)
	var look: Dictionary = WING[r.wing]
	var spots := 0
	var tries := 0
	while spots < n and tries < n * 14:
		tries += 1
		var a: float = TAU * (spots + g.randf_range(0.15, 0.85)) / n
		var e: Vector2 = r.edge(a)
		var ok: bool = not (r as Nook).gapes(a)
		for o: Dictionary in r.openings:
			if _faces(r, o, e) and absf(_along(o, e) - float(o["g"])) < float(o["w"]) + 1.5:
				ok = false
		for w: Array in (r as Nook).wins:
			if absf(angle_difference(a, float(w[0]))) * _per_rad(r as Nook, float(w[0])) < float(w[1]) + 0.8:
				ok = false
		for hole in r.holes:
			if Geometry2D.is_point_in_polygon(r.edge(a, -1.0), hole):
				ok = false
		for v: Vector3 in avoid:
			if Vector2(v.x, v.z).distance_to(e) < 2.6:
				ok = false
		if not ok:
			if tries % 14 == 13:
				spots += 1
			continue
		var t: Transform3D = wall_spot(r, a, 0.55, 0.0)
		match spots % 4:
			0:
				sconce(r, a, g.randf_range(2.3, 2.8))
			1:
				if r.wing == "still":
					fluff(t * Vector3(0, 0, 0.5), g.randf_range(0.8, 1.2), g.randi())
				else:
					basket(t * Vector3(0, 0, 0.35), g.randf_range(0.85, 1.1), g.randi() % 4)
					coil(t * Vector3(0.95, 0, 0.45))
			2:
				if r.wing in ["pipes", "roots"]:
					_jars(t, g)
				else:
					var s: Node3D = sail(_root, t * Vector3(0, 4.3, -0.1), g.randf_range(1.6, 2.3), g.randf_range(2.4, 3.1), look["c1"] if g.randf() < 0.6 else look["c2"], 0.14)
					s.rotation.y = t.basis.get_euler().y
			_:
				if r.wing in ["works", "roots"]:
					coil(t * Vector3(-0.2, 0, 0.4), 0.5, 7)
					_part(_root, cog(0.62, 14), brass(), t * Vector3(0.55, 0.66, 0.05)).basis = t.basis * Basis(Vector3.RIGHT, -0.22)
				else:
					_spars(t, g, r.wing == "still")
		spots += 1


## Poles and oars leaning in a corner.
func _spars(t: Transform3D, g: RandomNumberGenerator, gray: bool) -> void:
	var l: Array = []
	for k in 4:
		var x: float = -0.6 + k * 0.38
		var tall: float = g.randf_range(2.4, 3.6)
		l.append([MeshKit.tube(PackedVector3Array([t * Vector3(x, 0.0, 0.75), t * Vector3(x + 0.05, tall * 0.5, 0.36), t * Vector3(x + g.randf_range(-0.2, 0.2), tall, 0.0)]), [0.055, 0.06, 0.035], 6), Transform3D.IDENTITY])
	_part(_root, bunch(l), pole_grey() if gray else pole(), Vector3.ZERO)


## Clay jars and short pipes, standing about.
func _jars(t: Transform3D, g: RandomNumberGenerator) -> void:
	for k in 3:
		var s: float = g.randf_range(0.55, 1.0)
		var b := StaticBody3D.new()
		b.position = t * Vector3(-0.8 + k * 0.8, 0, 0.35 + 0.2 * (k % 2))
		_root.add_child(b)
		_part(b, MeshKit.column([[0.0, 0.22, 0.22], [0.08, 0.32, 0.32], [0.45, 0.46, 0.46], [0.85, 0.34, 0.34], [1.05, 0.17, 0.17], [1.20, 0.24, 0.24], [1.18, 0.15, 0.15], [0.95, 0.12, 0.12]], 16), clay() if k != 1 else clay(Color(0.52, 0.30, 0.34)), Vector3.ZERO, Vector3.ONE * s)
		WorldProps.cyl(b, 0.42 * s, 1.1 * s)


# ====================================================================== who is about, and falling

func _spawn(kind: String, at: Vector3) -> Array:
	if kind == "L":
		var l := AerieLull.new()
		l.position = at
		add_child(l)
		return [l]
	return super(kind, at)


## Takes her back to where she last stood in this room, as if the wind had thought better of it.
func whisk(ember: EmberPlayer, text: String = "") -> void:
	_whisked += 1
	put_back(ember, checkpoint, false)
	Sfx.play("flare", -8.0, 1.3)
	FoeKit.puff_in(self, checkpoint + Vector3(0, 0.6, 0), Color(0.95, 0.90, 0.82), 26, 3.2, 0.22)
	if text != "" and once("whisk" + here):
		tell(text)


func in_aerie(p: Vector3) -> bool:
	return in_keep(p)
