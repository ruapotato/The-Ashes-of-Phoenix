class_name BurntKeepKit
extends HeartwoodKit
## What the Burnt Keep is built from. It borrows the Heartwood's way of working (rooms are declared, then grown
## all at once, so that walls know where their doorways are) and changes what is grown: masonry instead of bark.
## A room here is a rounded, slumped oblong or a many-sided tower; its walls are coursed stone that sagged while it
## was soft, with what was on them before still hanging on in patches; shafts run up them into ribs, some broken.
## Some rooms have lost their roofs, and stand open to the smoke.
## Also here: broken things and how to make their pieces (stairs, spans, glass), and the furniture of a garrison.

## A room of the keep. `p` is how square it is (2 an oval, 5 nearly an oblong); `sides` makes a tower instead.
class Cell extends HeartwoodKit.Room:
	var p := 4.0
	var sides := 0
	var crown := false           # no roof: the walls end in a broken line against the sky
	var piers := 8
	var bare := Rect2()        # (x, z): no pillars where the wall runs through this
	var shoulder := 0.60       # how far up its height the walls stand straight, before they go over
	var sky := false             # the sky can be seen from in here

	func wob(a: float) -> float:
		var f: float
		if sides > 0:
			var s: float = TAU / sides
			f = lerpf(cos(s * 0.5) / cos(fposmod(a, s) - s * 0.5), 1.0, 0.3)
		else:
			f = pow(pow(absf(cos(a)), p) + pow(absf(sin(a)), p), -1.0 / p)
		return f * (1.0 + 0.016 * sin(3.0 * a + sd) + 0.012 * sin(7.0 * a + 1.7 * sd) + 0.008 * sin(13.0 * a + 2.1 * sd))


## The colours of each wing: what its walls were dressed with, what it is floored with, and its light.
const LOOKS := {
	"gate": {"dark": Color(0.13, 0.11, 0.12), "light": Color(0.52, 0.46, 0.42), "a": Color(0.4, 0.1, 0.1), "b": Color(0.8, 0.6, 0.3), "skin": 0, "top": 0.0, "left": 0.0, "ember": 1.0, "soot": 0.7, "melt": 1.0,
		"f_dark": Color(0.16, 0.14, 0.14), "f_light": Color(0.50, 0.45, 0.41), "inlay": Color(0.6, 0.5, 0.4), "laid": 0, "char": 0.7, "ash": 0.5, "f_ember": 0.7, "lamp": Color(1.0, 0.62, 0.34), "c1": Color(0.56, 0.10, 0.08), "c2": Color(0.86, 0.62, 0.22)},
	"ward": {"dark": Color(0.17, 0.16, 0.19), "light": Color(0.60, 0.56, 0.54), "a": Color(0.4, 0.1, 0.1), "b": Color(0.8, 0.6, 0.3), "skin": 0, "top": 0.0, "left": 0.0, "ember": 0.6, "soot": 0.65, "melt": 0.8,
		"f_dark": Color(0.20, 0.18, 0.19), "f_light": Color(0.56, 0.52, 0.49), "inlay": Color(0.6, 0.5, 0.4), "laid": 0, "char": 0.5, "ash": 0.9, "f_ember": 0.35, "lamp": Color(1.0, 0.70, 0.52), "c1": Color(0.56, 0.10, 0.08), "c2": Color(0.86, 0.62, 0.22)},
	"guard": {"dark": Color(0.20, 0.14, 0.10), "light": Color(0.60, 0.47, 0.34), "a": Color(0.74, 0.50, 0.24), "b": Color(0.52, 0.22, 0.10), "skin": 4, "top": 3.0, "left": 0.55, "ember": 0.4, "soot": 0.6, "melt": 0.3,
		"f_dark": Color(0.16, 0.10, 0.07), "f_light": Color(0.52, 0.35, 0.22), "inlay": Color(0.6, 0.5, 0.4), "laid": 2, "char": 0.7, "ash": 0.4, "f_ember": 0.4, "lamp": Color(1.0, 0.72, 0.40), "c1": Color(0.74, 0.48, 0.16), "c2": Color(0.36, 0.14, 0.08)},
	"kitchen": {"dark": Color(0.14, 0.15, 0.13), "light": Color(0.52, 0.52, 0.45), "a": Color(0.08, 0.42, 0.30), "b": Color(0.80, 0.84, 0.66), "skin": 1, "top": 3.6, "left": 0.9, "ember": 0.4, "soot": 0.45, "melt": 0.35,
		"f_dark": Color(0.30, 0.28, 0.22), "f_light": Color(0.74, 0.70, 0.56), "inlay": Color(0.12, 0.36, 0.27), "laid": 1, "char": 0.55, "ash": 0.35, "f_ember": 0.2, "lamp": Color(1.0, 0.82, 0.54), "c1": Color(0.12, 0.44, 0.32), "c2": Color(0.84, 0.82, 0.62)},
	"hall": {"dark": Color(0.16, 0.10, 0.10), "light": Color(0.52, 0.40, 0.36), "a": Color(0.62, 0.07, 0.06), "b": Color(0.92, 0.62, 0.20), "skin": 2, "top": 6.4, "left": 0.85, "ember": 0.6, "soot": 0.55, "melt": 0.3,
		"f_dark": Color(0.13, 0.07, 0.06), "f_light": Color(0.50, 0.27, 0.18), "inlay": Color(0.6, 0.5, 0.4), "laid": 2, "char": 0.8, "ash": 0.4, "f_ember": 0.5, "lamp": Color(1.0, 0.64, 0.38), "c1": Color(0.66, 0.08, 0.06), "c2": Color(0.92, 0.64, 0.22)},
	"cellar": {"dark": Color(0.07, 0.07, 0.09), "light": Color(0.30, 0.29, 0.30), "a": Color(0.34, 0.14, 0.09), "b": Color(0.56, 0.28, 0.16), "skin": 3, "top": 5.0, "left": 0.8, "ember": 0.9, "soot": 0.45, "melt": 0.6,
		"f_dark": Color(0.10, 0.10, 0.11), "f_light": Color(0.34, 0.33, 0.33), "inlay": Color(0.5, 0.4, 0.3), "laid": 0, "char": 0.4, "ash": 0.5, "f_ember": 0.7, "lamp": Color(1.0, 0.56, 0.28), "c1": Color(0.34, 0.20, 0.14), "c2": Color(0.6, 0.45, 0.3)},
	"cold": {"dark": Color(0.10, 0.12, 0.15), "light": Color(0.42, 0.47, 0.52), "a": Color(0.4, 0.4, 0.4), "b": Color(0.6, 0.6, 0.6), "skin": 0, "top": 0.0, "left": 0.0, "ember": 0.0, "soot": 0.35, "melt": 1.0,
		"f_dark": Color(0.16, 0.18, 0.21), "f_light": Color(0.50, 0.54, 0.58), "inlay": Color(0.5, 0.5, 0.5), "laid": 0, "char": 0.0, "ash": 1.0, "f_ember": 0.0, "lamp": Color(0.62, 0.78, 1.0), "c1": Color(0.4, 0.42, 0.46), "c2": Color(0.6, 0.62, 0.66)},
	"armoury": {"dark": Color(0.11, 0.13, 0.18), "light": Color(0.44, 0.47, 0.54), "a": Color(0.07, 0.17, 0.50), "b": Color(0.74, 0.80, 0.92), "skin": 2, "top": 4.4, "left": 0.9, "ember": 0.3, "soot": 0.4, "melt": 0.3,
		"f_dark": Color(0.13, 0.16, 0.22), "f_light": Color(0.42, 0.48, 0.58), "inlay": Color(0.70, 0.76, 0.86), "laid": 3, "char": 0.45, "ash": 0.35, "f_ember": 0.2, "lamp": Color(0.86, 0.88, 1.0), "c1": Color(0.10, 0.22, 0.62), "c2": Color(0.80, 0.84, 0.92)},
	"solar": {"dark": Color(0.17, 0.12, 0.17), "light": Color(0.54, 0.45, 0.50), "a": Color(0.36, 0.13, 0.34), "b": Color(0.86, 0.66, 0.42), "skin": 4, "top": 4.4, "left": 0.85, "ember": 0.3, "soot": 0.45, "melt": 0.25,
		"f_dark": Color(0.15, 0.09, 0.09), "f_light": Color(0.50, 0.33, 0.26), "inlay": Color(0.6, 0.5, 0.4), "laid": 2, "char": 0.5, "ash": 0.3, "f_ember": 0.2, "lamp": Color(1.0, 0.74, 0.52), "c1": Color(0.42, 0.16, 0.40), "c2": Color(0.88, 0.70, 0.44)},
	"chapel": {"dark": Color(0.24, 0.22, 0.27), "light": Color(0.76, 0.72, 0.72), "a": Color(0.22, 0.26, 0.52), "b": Color(0.88, 0.74, 0.40), "skin": 2, "top": 1.5, "left": 0.8, "ember": 0.2, "soot": 0.45, "melt": 0.35,
		"f_dark": Color(0.26, 0.23, 0.30), "f_light": Color(0.70, 0.66, 0.68), "inlay": Color(0.72, 0.52, 0.26), "laid": 4, "char": 0.45, "ash": 0.45, "f_ember": 0.15, "lamp": Color(0.90, 0.78, 1.0), "c1": Color(0.22, 0.24, 0.56), "c2": Color(0.90, 0.78, 0.46)},
	"gallery": {"dark": Color(0.14, 0.13, 0.10), "light": Color(0.50, 0.46, 0.38), "a": Color(0.32, 0.36, 0.12), "b": Color(0.82, 0.68, 0.30), "skin": 4, "top": 4.6, "left": 0.9, "ember": 0.35, "soot": 0.45, "melt": 0.2,
		"f_dark": Color(0.17, 0.11, 0.07), "f_light": Color(0.58, 0.40, 0.24), "inlay": Color(0.7, 0.5, 0.3), "laid": 2, "char": 0.55, "ash": 0.3, "f_ember": 0.25, "lamp": Color(1.0, 0.86, 0.58), "c1": Color(0.40, 0.44, 0.14), "c2": Color(0.86, 0.72, 0.34)},
	"tower": {"dark": Color(0.20, 0.21, 0.24), "light": Color(0.64, 0.62, 0.62), "a": Color(0.20, 0.46, 0.42), "b": Color(0.56, 0.74, 0.62), "skin": 1, "top": 1.3, "left": 0.55, "ember": 0.25, "soot": 0.45, "melt": 0.6,
		"f_dark": Color(0.21, 0.21, 0.23), "f_light": Color(0.58, 0.56, 0.55), "inlay": Color(0.6, 0.5, 0.4), "laid": 0, "char": 0.4, "ash": 0.7, "f_ember": 0.2, "lamp": Color(1.0, 0.74, 0.58), "c1": Color(0.20, 0.48, 0.44), "c2": Color(0.80, 0.66, 0.36)},
}

## Pictures nine by nine, for the shield, the window and the clock: the same picture wherever it turns up.
const SIGNS := {
	"tower": ["##.###.##", "#########", ".#######.", ".###.###.", ".#######.", ".#######.", ".###.###.", ".##...##.", "###...###"],
	"key": ["..####...", ".##..##..", ".##..##..", "..####...", "...##....", "...##....", "...#####.", "...##....", "...####.."],
	"bird": ["#.......#", "##..#..##", "###.#.###", ".#######.", "..#####..", "...###...", "..#.#.#..", ".#..#..#.", "....#...."],
	"flame": ["....#....", "...##....", "...###.#.", ".#.####..", ".######..", ".#######.", ".###.###.", "..##.##..", "...###..."],
	"candle": ["....#....", "...##....", "....#....", "...###...", "...###...", "...###...", "...###...", ".#######.", "..#####.."],
	"hound": [".........", "##.....#.", "###....#.", ".#######.", ".#######.", ".#######.", ".##...##.", ".#....#..", ".##...##."],
	"owl": [".#.....#.", ".#######.", ".#.###.#.", ".###.###.", ".#######.", "..#####..", "..#####..", "...###...", "..#...#.."],
	"moon": ["...####..", "..###....", ".###.....", ".###.....", ".###.....", ".###.....", "..###....", "..#####..", "....###.."],
	"cat": ["#...#....", "#####....", "#.#.#..#.", "#####...#", ".######.#", ".#######.", ".######..", ".##..##..", ".##..##.."],
	"cock": [".##......", "####...##", ".##...###", ".###.####", ".#######.", "..######.", "...####..", "....#....", "...###..."],
}
const COATS := {"tower": [Color(0.10, 0.22, 0.70), Color(0.94, 0.92, 0.86)], "key": [Color(0.62, 0.06, 0.08), Color(1.0, 0.78, 0.24)], "bird": [Color(1.0, 0.76, 0.22), Color(0.74, 0.08, 0.05)], "flame": [Color(0.10, 0.07, 0.10), Color(1.0, 0.46, 0.08)]}

var hide_seam := false          # (see _grow_wall; the Hollow turns it on)
var _said: Dictionary = {}
var _roofs: Node3D


# ====================================================================== materials

func bark(wing: String) -> ShaderMaterial:
	return _mat("wall_" + wing, func() -> ShaderMaterial:
		var w: Dictionary = LOOKS[wing]
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/burntkeep_wall.gdshader")
		for e: Array in [["dark", "dark"], ["light_", "light"], ["skin_a", "a"], ["skin_b", "b"], ["skin", "skin"], ["skin_top", "top"], ["skin_left", "left"], ["ember_amount", "ember"], ["soot", "soot"], ["melt", "melt"]]:
			m.set_shader_parameter(e[0], w[e[1]])
		return m)


## The same wall seen from outside, for towers that can be walked round.
func coat(wing: String) -> ShaderMaterial:
	return _mat("coat_" + wing, func() -> ShaderMaterial:
		var m: ShaderMaterial = bark(wing).duplicate()
		var sh := Shader.new()
		sh.code = (load("res://shaders/burntkeep_wall.gdshader") as Shader).code.replace("//RENDER_MODE", "render_mode cull_front;")
		m.shader = sh
		m.set_shader_parameter("out_", -1.0)
		m.set_shader_parameter("skin", 0)
		return m)


func rings(wing: String, heart: Vector2, _width: float = 0.42) -> ShaderMaterial:
	var w: Dictionary = LOOKS[wing]
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/burntkeep_floor.gdshader")
	for e: Array in [["dark", "f_dark"], ["light_", "f_light"], ["inlay", "inlay"], ["laid", "laid"], ["char_", "char"], ["ash", "ash"], ["ember_amount", "f_ember"]]:
		m.set_shader_parameter(e[0], w[e[1]])
	m.set_shader_parameter("heart", heart)
	m.set_shader_parameter("turn", 0.0 if int(w["laid"]) == 4 else fposmod(heart.x * 0.37 + heart.y * 0.11, 0.24) - 0.12)
	return m


## Cut stone for things that stand in the rooms, in the colour of the wing.
func wood(wing: String = "gate") -> ShaderMaterial:
	return _mat("cut_" + wing, func() -> ShaderMaterial:
		var w: Dictionary = LOOKS[wing]
		return Mats.toon((w["light"] as Color).lerp(w["dark"], 0.30), {"color2": (w["light"] as Color).lerp(w["dark"], 0.05), "gradient": 1.0, "outline": 0.012, "grain": 0.34, "grain_scale": 3.4, "shade_soft": 0.12}))


func stone(wing: String) -> ShaderMaterial:
	if wing != "guard":
		return wood(wing)
	return _mat("stone_guard", func() -> ShaderMaterial:          # (the one wing whose stone has the colour of planks, and was drawn as planks)
		var w: Dictionary = LOOKS[wing]
		return Mats.toon((w["light"] as Color).lerp(w["dark"], 0.30), {"color2": (w["light"] as Color).lerp(w["dark"], 0.05), "gradient": 1.0, "outline": 0.012, "grain": 0.34, "grain_scale": 3.4, "shade_soft": 0.12, "kind": "stone"}))


func char_wood() -> ShaderMaterial:
	return _mat("char", func() -> ShaderMaterial: return Mats.toon(Color(0.085, 0.065, 0.065), {"color2": Color(0.20, 0.14, 0.12), "gradient": 1.0, "outline": 0.012, "grain": 0.6, "grain_scale": 5.0, "rim": 0.5, "rim_color": Color(1.0, 0.5, 0.25)}))


func oak() -> ShaderMaterial:
	return _mat("oak", func() -> ShaderMaterial: return Mats.toon(Color(0.36, 0.21, 0.12), {"color2": Color(0.52, 0.33, 0.19), "gradient": 1.0, "outline": 0.012, "grain": 0.45, "grain_scale": 5.0}))


func door_wood() -> ShaderMaterial:
	return oak()


func iron() -> ShaderMaterial:
	return _mat("iron", func() -> ShaderMaterial: return Mats.toon(Color(0.23, 0.22, 0.25), {"outline": 0.012, "spec": 0.35, "grain": 0.25, "grain_scale": 6.0}))


func steel() -> ShaderMaterial:
	return _mat("steel", func() -> ShaderMaterial: return Mats.toon(Color(0.36, 0.40, 0.48), {"color2": Color(0.56, 0.61, 0.70), "gradient": 1.0, "outline": 0.013, "spec": 0.7}))


func brass() -> ShaderMaterial:
	return _mat("brass", func() -> ShaderMaterial: return Mats.toon(Color(0.66, 0.42, 0.14), {"color2": Color(0.92, 0.68, 0.28), "gradient": 1.0, "outline": 0.012, "spec": 0.9, "emission": Color(0.06, 0.03, 0.0)}))


func soot_mat() -> ShaderMaterial:
	return _mat("soot", func() -> ShaderMaterial: return Mats.toon(Color(0.035, 0.03, 0.035), {"outline": 0.0, "rim": 0.0, "grain": 0.5, "grain_scale": 3.0}))


func _soot(mode: int, strength: float) -> ShaderMaterial:
	return _mat("soot%d_%.2f" % [mode, strength], func() -> ShaderMaterial:
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/burntkeep_soot.gdshader")
		m.set_shader_parameter("mode", mode)
		m.set_shader_parameter("strength", strength)
		return m)


## A boot-print on a floor at `pos`, toe toward `yaw`. `burnt`: gone right through a carpet, instead of trodden in.
func boot_print(pos: Vector3, yaw: float, left: bool, size: float = 1.0, burnt: bool = false, strength: float = 0.8) -> void:
	var q := QuadMesh.new()
	q.size = Vector2(0.19, 0.40) * size
	var mi := _part(_root, q, _soot(2 if burnt else 1, strength), pos)
	mi.basis = Basis(Vector3.UP, yaw + PI) * Basis(Vector3.RIGHT, -PI * 0.5) * Basis(Vector3.BACK, 0.12 if left else -0.12)
	mi.set_instance_shader_parameter("seed_", fposmod(pos.x * 3.1 + pos.z * 1.7, 50.0))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## A cloud of soot on a wall, soft at its edges. The quad faces +Z of `parent`.
func soot_cloud(parent: Node3D, pos: Vector3, size: Vector2, seed_: float, yaw: float = 0.0) -> void:
	var q := QuadMesh.new()
	q.size = size
	var mi := _part(parent, q, _soot(0, 1.0), pos)
	mi.rotation.y = yaw
	mi.set_instance_shader_parameter("seed_", seed_)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func sign_wood() -> ShaderMaterial:
	return _mat("parch", func() -> ShaderMaterial: return Mats.toon(Color(0.84, 0.74, 0.54), {"outline": 0.010, "grain": 0.35, "grain_scale": 6.0, "emission": Color(0.12, 0.09, 0.04)}))


func glass(c: Color = Color.WHITE, glow: float = 1.0) -> ShaderMaterial:
	return _mat("glass_%s_%d" % [c.to_html(), int(glow * 100.0)], func() -> ShaderMaterial:
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/burntkeep_glass.gdshader")
		m.set_shader_parameter("tint", c)
		m.set_shader_parameter("glow", glow)
		return m)


## A material whose colour comes from the mesh itself.
func painted(id: String = "", opts: Dictionary = {}) -> ShaderMaterial:
	return _mat("painted" + id, func() -> ShaderMaterial:
		var o: Dictionary = {"outline": 0.0, "double_sided": true, "shade_soft": 0.12, "grain": 0.28, "grain_scale": 5.0}
		o.merge(opts, true)
		return Mats.toon(Color.WHITE, o))


# ====================================================================== growing the rooms

func _chamber(id: String, title: String, wing: String, c: Vector3, rx: float, rz: float, h: float, opts: Dictionary = {}) -> Room:
	var r := Cell.new()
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
	r.sky = opts.get("sky", r.crown)
	r.floored = opts.get("floored", true)
	r.low = float(opts.get("low", 0.3 if r.tube or not r.floored else 1.6))
	r.walled = opts.get("walled", true)
	r.hull = opts.get("hull", false)
	r.p = float(opts.get("p", 4.2))
	r.sides = int(opts.get("sides", 0))
	r.piers = int(opts.get("piers", 8))
	r.shoulder = float(opts.get("shoulder", 0.60))
	r.bare = opts.get("bare", Rect2())
	r.node = Node3D.new()
	r.node.name = "Room_" + id
	add_child(r.node)
	rooms[id] = r
	room_list.append(r)
	return r


func C(id: String) -> Cell:
	return rooms[id] as Cell


const ARCH_U: Array[float] = [-1.0, -0.985, -0.93, -0.78, -0.58, -0.36, -0.16, 0.0, 0.16, 0.36, 0.58, 0.78, 0.93, 0.985, 1.0]


## The height of a doorway's pointed arch at u (-1 to 1 across it), for a doorway h high.
static func arch(u: float, h: float) -> float:
	var t: float = 1.0 - absf(u)
	if t <= 0.0:
		return 0.0
	return h * (0.64 + 0.36 * pow(t, 0.62)) * pow(1.0 - pow(absf(u), 90.0), 0.5)


func _grow_wall(room: Room) -> void:
	var r := room as Cell
	var cols: Array = []           # [angle, height the opening reaches here, whether the stretch after it is open]
	var n: int = clampi(int((r.rx + r.rz) * PI / 0.72), 44, 120)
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
		for k in ARCH_U.size():
			var a: float = fposmod(r.angle_at(o["side"], float(o["g"]) + ARCH_U[k] * float(o["w"])), TAU)
			cols.append([a, arch(ARCH_U[k], float(o["h"])), true])
	cols.sort_custom(func(p: Array, q: Array) -> bool: return p[0] < q[0])
	var m: int = cols.size()
	# a stretch is open when both its ends belong to one opening
	for i in m:
		var ca: Vector2 = r.edge(cols[i][0])
		var cb: Vector2 = r.edge(cols[(i + 1) % m][0])
		cols[i][2] = false
		for o: Dictionary in r.openings:
			if _faces(r, o, ca) and _faces(r, o, cb) and absf(_along(o, ca) - float(o["g"])) <= float(o["w"]) + 0.03 and absf(_along(o, cb) - float(o["g"])) <= float(o["w"]) + 0.03:
				cols[i][2] = true
				cols[i].resize(4)
				cols[i][3] = float(o["h"])
	# the two ends of the wall's skin never quite match: let them meet over a doorway, not in the middle of a bare wall
	if hide_seam and not r.crown:
		for i in m:
			if cols[i][2] and cols[(i + ARCH_U.size() / 2) % m][2]:
				var from: int = (i + ARCH_U.size() / 2) % m
				cols = cols.slice(from) + cols.slice(0, from)
				break
	var low := 8
	var straight: bool = r.tube or r.crown
	var top: int = 2 if r.crown else (1 if r.tube else 7)
	var hw: float = r.h if straight else r.h * r.shoulder
	var rows: int = low + top
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	var rng := FastNoiseLite.new()
	rng.seed = int(r.sd * 100.0)
	rng.frequency = 0.35
	var run := 0.0
	var mid := Vector2(r.c.x, r.c.z)
	var under_: float = _shaft_below(r)
	var prev: Vector2 = r.edge(cols[0][0])
	for i in m + 1:
		var col: Array = cols[i % m]
		var a: float = col[0]
		var e: Vector2 = r.edge(a)
		run += e.distance_to(prev)
		prev = e
		var inward := (mid - e).normalized()
		var calm := 1.0          # the wall is cut clean beside a doorway
		for o: Dictionary in r.openings:
			if _faces(r, o, e):
				calm = minf(calm, clampf((absf(_along(o, e) - float(o["g"])) - float(o["w"])) / 1.4, 0.0, 1.0))
		var ragged: float = 0.0
		if r.crown:
			# battlements where they still stand, and long bites where they do not
			var bite: float = rng.get_noise_2d(e.x * 0.55 + 9.0, e.y * 0.55)
			ragged = (0.9 if posmod(i % m, 5) < 3 else 0.0) - 0.5 + 0.25 * rng.get_noise_2d(e.x * 3.0, e.y * 3.0)
			if bite < 0.05:
				ragged = -0.6 + bite * 5.0 + 0.7 * rng.get_noise_2d(e.x * 4.0, e.y * 4.0)
		var over := 0.0          # metres of vault behind us, along its curve
		var last := Vector2.ZERO
		for j in rows + 1:
			var y: float
			var f := 1.0
			if j <= low:
				y = lerpf(float(col[1]), hw + ragged, float(j) / low)
				if not straight:
					f = 1.0 + 0.02 * sin(PI * y / hw)
			elif r.crown:
				y = hw + ragged - (0.0 if j == low + 1 else 0.7)
			elif r.tube:
				y = hw
			else:
				var phi: float = PI * 0.5 * (j - low) / top
				f = maxf(cos(phi), 0.015)
				y = hw + (r.h - hw) * sin(phi)
			# it ran, and settled in a skirt at its own foot
			var slump: float = maxf(0.0, rng.get_noise_2d(e.x * 2.0 + 40.0, e.y * 2.0) + 0.12)
			# (a storey that stands on the shaft below it has to go on where that left off)
			var lies: float = 0.0 if under_ > 0.0 else 1.35 * slump * exp(-y * 0.9)
			var d: float = 0.05 + calm * (lies + 0.22 * (rng.get_noise_3d(e.x * 1.5, (y + under_) * 1.1, e.y * 1.5) + 0.35))
			if r.crown and j > low:
				d = -1.1
			var q: Vector2 = mid + (e - mid) * f + inward * d * f
			verts.append(Vector3(q.x, r.c.y + y, q.y))
			var here_ := Vector2((1.0 - f) * minf(r.rx, r.rz), y)
			if j > low:
				over += here_.distance_to(last)
			last = here_
			uvs.append(Vector2(run, y if j <= low else hw + over))
	for i in m:
		for j in rows:
			var p0: int = i * (rows + 1) + j
			var p1: int = p0 + rows + 1
			idx.append_array(PackedInt32Array([p0, p1, p0 + 1, p1, p1 + 1, p0 + 1]))
	if r.crown:
		_face_wall(verts, idx, mid, r.c.y)
	else:
		_face(verts, idx, Vector3(r.c.x, r.c.y + 1.0, r.c.z), true)
	var mi := MeshInstance3D.new()
	mi.mesh = MeshKit.build(verts, uvs, idx)
	mi.material_override = bark(r.wing)
	r.node.add_child(mi)
	if r.hull:
		var skin_ := MeshInstance3D.new()
		skin_.mesh = mi.mesh
		skin_.material_override = coat(r.wing)
		skin_.scale = Vector3(1.06, 1.0, 1.06)
		skin_.position = Vector3(r.c.x, 0, r.c.z) * -0.06
		r.node.add_child(skin_)
	_wall_feel(r, cols, hw, verts, rows, low)
	_shafts(r, hw)


## How tall the shaft is that this room, having no floor of its own, is the next storey of (0: it is not one).
func _shaft_below(r: Cell) -> float:
	if r.floored or r.crown:
		return 0.0
	for q: Room in room_list:
		if q.tube and flat_dist(q.c, r.c) < 0.1 and absf(q.c.y + q.h - r.c.y) < 0.1:
			return q.h
	return 0.0


## Turns the faces of an open-topped wall: the upright ones look inward, the broken top looks up.
func _face_wall(verts: PackedVector3Array, idx: PackedInt32Array, mid: Vector2, _y: float) -> void:
	for i in range(0, idx.size(), 3):
		var a: Vector3 = verts[idx[i]]
		var b: Vector3 = verts[idx[i + 1]]
		var c: Vector3 = verts[idx[i + 2]]
		var fn: Vector3 = (c - a).cross(b - a)
		var o: Vector3 = (a + b + c) / 3.0
		var want := Vector3(mid.x - o.x, 0, mid.y - o.z).normalized() + Vector3.UP * 0.8
		if fn.dot(want) < 0.0:
			var t: int = idx[i + 1]
			idx[i + 1] = idx[i + 2]
			idx[i + 2] = t


## The wall she can feel: a slab behind each stretch, a lid, and a dome that only the camera knows of.
func _wall_feel(r: Cell, cols: Array, hw: float, verts: PackedVector3Array, rows: int, low: int) -> void:
	var body := StaticBody3D.new()
	r.node.add_child(body)
	var m: int = cols.size()
	for i0 in m:
		var ca: Array = cols[i0]
		var pa: Vector2 = r.edge(ca[0])
		var pb: Vector2 = r.edge(cols[(i0 + 1) % m][0])
		var y0: float = float(ca[3]) if ca[2] else 0.0
		var along: Vector2 = pb - pa
		if along.length() < 0.01:
			continue
		var nrm := Vector2(along.y, -along.x).normalized()
		if nrm.dot((pa + pb) * 0.5 - Vector2(r.c.x, r.c.z)) < 0.0:
			nrm = -nrm
		var at: Vector2 = (pa + pb) * 0.5 + nrm * 0.38
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		var tall: float = (r.h + (6.0 if r.crown else 0.0) if r.tube or r.crown else hw + 1.6) - y0
		if tall < 0.05:
			continue                      # a doorway as tall as the wall leaves nothing over it
		sh.size = Vector3(along.length() + (0.0 if ca[2] else 0.25), tall, 1.0)
		cs.shape = sh
		cs.position = Vector3(at.x, r.c.y + y0 + tall * 0.5, at.y)
		cs.rotation.y = -along.angle()
		body.add_child(cs)
	if r.tube or r.crown:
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


## Shafts of stone up the walls, that go over into the ribs of the vault. Some of them have come down.
func _shafts(r: Cell, hw: float) -> void:
	if r.piers <= 0:
		return
	var g := RandomNumberGenerator.new()
	g.seed = hash(r.id + "shaft")
	var body := StaticBody3D.new()
	r.node.add_child(body)
	var keep: Node3D = _root
	_root = r.node
	var mid := Vector2(r.c.x, r.c.z)
	for i in r.piers:
		var a: float = TAU * (i + 0.5) / r.piers + 0.05 * sin(i * 2.0 + r.sd)
		var e: Vector2 = r.edge(a)
		var ok := true
		for o: Dictionary in r.openings:
			if _faces(r, o, e) and absf(_along(o, e) - float(o["g"])) < float(o["w"]) + 1.0:
				ok = false
		if r.bare.has_point(e):
			ok = false                  # something on this wall has to be seen
		if not ok:
			continue
		var inn: Vector2 = (mid - e).normalized()
		var lean := Vector3(g.randf_range(-0.10, 0.10), 0, g.randf_range(-0.10, 0.10))
		var pts := PackedVector3Array()
		var rad: Array = []
		for k in 7:
			var y: float = hw * k / 6.0 - 0.05
			var foot: float = 0.42 * exp(-y * 1.7)
			pts.append(Vector3(e.x + inn.x * 0.16, r.c.y + y, e.y + inn.y * 0.16) + lean * sin(PI * k / 6.0) * 1.6)
			rad.append((0.27 + foot) * (1.0 + 0.10 * sin(y * 4.0 + i)) + (0.10 if k == 6 else 0.0))
		if r.crown:
			pts.resize(5)
			rad.resize(5)
			rad[4] = 0.16
		elif r.tube:
			for k in 3:       # a corbel, leaning in under the floor above
				pts.append(Vector3(e.x + inn.x * (0.35 + 0.45 * k), r.c.y + hw + 0.05 * k, e.y + inn.y * (0.35 + 0.45 * k)))
				rad.append(0.34 - 0.10 * k)
		else:
			var whole: bool = g.randf() > 0.30
			var far: int = 8 if whole else g.randi_range(2, 5)
			for k in range(1, far + 1):
				var phi: float = PI * 0.5 * k / 8.0
				var f: float = cos(phi) * (1.0 - 0.16 / maxf(r.rx, r.rz))
				pts.append(Vector3(mid.x + (e.x - mid.x) * f, r.c.y + hw + (r.h - hw) * sin(phi) - 0.06, mid.y + (e.y - mid.y) * f))
				rad.append(0.24 - 0.012 * k if k < far or whole else 0.13)
			if not whole:
				var under: Vector3 = pts[pts.size() - 1]
				heap(Vector3(lerpf(under.x, e.x, 0.25), r.c.y, lerpf(under.z, e.y, 0.25)), 0.75, 6, g.randi(), r.wing)
		_part(_root, MeshKit.tube(pts, rad, 8), stone(r.wing), Vector3.ZERO)
		var cs := CollisionShape3D.new()
		var cyl := CylinderShape3D.new()
		cyl.radius = 0.34
		cyl.height = hw * (0.6 if r.crown else 1.0)
		cs.shape = cyl
		cs.position = Vector3(e.x + inn.x * 0.12, r.c.y + cyl.height * 0.5, e.y + inn.y * 0.12)
		body.add_child(cs)
	_root = keep


func _grow_way(hl: Dictionary) -> void:
	var ra: Room = R(hl["a"])
	var rb: Room = R(hl["b"])
	var side: String = hl["side"]
	var other: String = {"n": "s", "s": "n", "e": "w", "w": "e"}[side]
	var along_z: bool = side == "n" or side == "s"
	var g: float = hl["g"]
	var w: float = hl["w"]
	var h: float = hl["h"]
	var span: Vector2 = way_span(hl)
	var s0: float = minf(span.x, span.y) - 0.35
	var s1: float = maxf(span.x, span.y) + 0.35
	var y: float = ra.c.y
	var at := func(across: float, up: float, s: float) -> Vector3: return Vector3(g + across, y + up, s) if along_z else Vector3(s, y + up, g + across)
	var body := StaticBody3D.new()
	_root.add_child(body)
	var mid: float = (s0 + s1) * 0.5
	var ln: float = s1 - s0
	var add := func(size: Vector3, pos: Vector3) -> void:
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = size if along_z else Vector3(size.z, size.y, size.x)
		cs.shape = sh
		cs.position = pos
		body.add_child(cs)
	add.call(Vector3(w * 2.0 + 1.0, 0.8, ln), at.call(0.0, -0.402, mid))
	for sx: float in [-1.0, 1.0]:
		add.call(Vector3(1.0, h + 0.6, ln), at.call(sx * (w + 0.46), h * 0.5, mid))
	add.call(Vector3(w * 2.0 + 1.0, 0.6, ln), at.call(0.0, h + 0.36, mid))
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	var steps: int = maxi(2, int(ln / 0.7))
	var segs: int = ARCH_U.size() - 1
	var noise := FastNoiseLite.new()
	noise.seed = int(g * 13.0 + s0 * 7.0)
	noise.frequency = 0.5
	var ends: Array[Vector2] = []
	for j in segs + 1:
		var v: float = g + ARCH_U[j] * w
		var e0: float = ra.wall_at(side, v)
		var e1: float = rb.wall_at(other, v)
		ends.append(Vector2(minf(e0, e1) - 0.02, maxf(e0, e1) + 0.02))
	for i in steps + 1:
		var along := 0.0
		for j in segs + 1:
			var u: float = ARCH_U[j]
			var s: float = lerpf(ends[j].x, ends[j].y, float(i) / steps)
			var yy: float = arch(u, h + 0.05)
			var give: float = 0.08 * noise.get_noise_2d(s * 2.0, u * 3.0)
			verts.append(at.call(u * (w + 0.02) * (1.0 + give), yy + give * (1.0 if yy > 0.5 else 0.0), s))
			along = yy if absf(u) > 0.9 else h * 0.7 + (1.0 - absf(u)) * w
			uvs.append(Vector2(s, along))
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
	_part(_root, MeshKit.build(verts, uvs, idx), bark(ra.wing if ra.wing != "ward" else rb.wing), Vector3.ZERO)
	var fl := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(w * 2.0 + 0.2, 0.1, ln) if along_z else Vector3(ln, 0.1, w * 2.0 + 0.2)
	fl.mesh = bm
	fl.material_override = rings(ra.wing, Vector2(ra.c.x, ra.c.z))
	fl.position = at.call(0.0, -0.053, mid)
	_root.add_child(fl)
	if ra.hull or rb.hull:          # it stands in the open: give it an outside
		for sx: float in [-1.0, 1.0]:
			_part(_root, MeshKit.round_box(Vector3(0.7, h + 1.0, ln + 0.6) if along_z else Vector3(ln + 0.6, h + 1.0, 0.7), 0.1, 0.05), stone("tower"), at.call(sx * (w + 0.55), h * 0.5, mid))
		_part(_root, MeshKit.round_box(Vector3(w * 2.0 + 1.9, 0.6, ln + 0.7) if along_z else Vector3(ln + 0.7, 0.6, w * 2.0 + 1.9), 0.12, 0.06), stone("tower"), at.call(0.0, h + 0.75, mid))
	for e: Array in [[span.x, ra, 1.0], [span.y, rb, -1.0]]:
		var rr: Room = e[1]
		var into: float = -signf(span.y - span.x) * float(e[2])
		var keep: Node3D = _root
		_root = rr.node
		_mouth(at, float(e[0]) + into * 0.10, into, w, h, 0.0, rr.wing, true)
		_root = keep


## A doorway's arch: wedge stones set round it, a few of them slipped.
func _mouth(at: Callable, s: float, into: float, w: float, h: float, _foot: float, wing: String, _big: bool) -> void:
	var list: Array = []
	var g := RandomNumberGenerator.new()
	g.seed = int(absf(s) * 31.0 + h)
	var path: Array[Vector2] = []
	for k in 41:
		var u: float = -1.0 + 0.05 * k
		path.append(Vector2(u * (w + 0.20), arch(u * 0.97, h) + (0.22 if absf(u) < 0.97 else 0.0)))
	path.push_front(Vector2(-w - 0.20, 0.0))
	path.append(Vector2(w + 0.20, 0.0))
	var total := 0.0
	for k in path.size() - 1:
		total += path[k].distance_to(path[k + 1])
	var n: int = int(total / 0.50)
	for i in n:
		var want: float = total * (i + 0.5) / n
		var k := 0
		while k < path.size() - 2 and want > path[k].distance_to(path[k + 1]):
			want -= path[k].distance_to(path[k + 1])
			k += 1
		var d: Vector2 = (path[k + 1] - path[k]).normalized()
		var q: Vector2 = path[k] + d * want
		var slip: float = g.randf_range(0.10, 0.24) if g.randf() < 0.14 else 0.0
		var big: bool = i % 2 == 0
		var size := Vector3(0.60, 0.56 if big else 0.42, 0.62 if big else 0.50)
		var pos: Vector3 = at.call(q.x, q.y - slip, s + into * (size.z * 0.28 + slip * 0.4))
		var right: Vector3 = at.call(1.0, 0.0, 0.0) - at.call(0.0, 0.0, 0.0)
		var axis: Vector3 = right * d.x + Vector3.UP * d.y
		var out: Vector3 = -right * d.y + Vector3.UP * d.x
		list.append([MeshKit.round_box(size, 0.07, 0.05, i % 5), Transform3D(Basis(axis, out, axis.cross(out)), pos)])
	_part(_root, bunch(list), stone(wing), Vector3.ZERO)


## Fuses [mesh, transform] pairs (and, third, a colour) into one mesh.
static func bunch(list: Array) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for e: Array in list:
		st.append_from(e[0], 0, e[1])
	return st.commit()


# ====================================================================== who can see what

func _show_rooms() -> void:
	if here == "":
		return
	var near: Dictionary = R(here).near
	for r in room_list:
		r.node.visible = near.has(r.id)
	if _sky:
		var open := false
		for id: String in near:
			open = open or C(id).sky
		_sky.visible = open
	if _roofs:
		_roofs.visible = R(here).c.y > 12.0


func _make_sky() -> void:
	_sky = MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = 170.0
	sph.height = 340.0
	sph.radial_segments = 48
	sph.rings = 24
	_sky.mesh = sph
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/burntkeep_sky.gdshader")
	var day: float = GameState.daylight()
	m.set_shader_parameter("top", Color(0.05, 0.06, 0.17).lerp(Color(0.24, 0.26, 0.42), day))
	m.set_shader_parameter("low", Color(0.62, 0.24, 0.16).lerp(Color(0.98, 0.56, 0.34), day))
	m.set_shader_parameter("moor", Color(0.05, 0.05, 0.08).lerp(Color(0.13, 0.12, 0.15), day))
	m.set_shader_parameter("stars", 1.0 - day * 0.85)
	_sky.material_override = m
	_sky.position = Vector3(0, 14, -40)
	_sky.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_sky)


# ====================================================================== doors

func door_at(pos: Vector3, along_x: bool, closed: bool) -> StaticBody3D:
	var d := StaticBody3D.new()
	d.position = pos + Vector3(0, 1.8 if closed else -2.2, 0)
	d.rotation.y = 0.0 if along_x else PI * 0.5
	WorldProps.collider(d, Vector3(4.0, 3.6, 0.6), Vector3.ZERO)
	var list: Array = []
	var dark_: Array = []
	for k in 8:
		var x: float = (k - 3.5) * 0.52
		var tall: float = 3.62 - 0.10 * absf(sin(k * 2.3))
		(list if k % 3 != 1 else dark_).append([MeshKit.round_box(Vector3(0.50, tall, 0.40), 0.05, 0.03, k), Transform3D(Basis(Vector3.BACK, 0.006 * sin(k * 3.0)), Vector3(x, tall * 0.5 - 1.8, 0))])
	_part(d, bunch(list), oak(), Vector3.ZERO)
	_part(d, bunch(dark_), char_wood(), Vector3.ZERO)
	var fe: Array = []
	for sz: float in [-1.0, 1.0]:
		for y: float in [-1.05, 0.15, 1.2]:
			fe.append([MeshKit.round_box(Vector3(4.0, 0.20, 0.09), 0.03, 0.025, int(y * 7.0)), Transform3D(Basis(Vector3.BACK, 0.012 * y), Vector3(0, y, sz * 0.23))])
			for k in 8:
				fe.append([WorldProps.ball(), Transform3D(Basis.from_scale(Vector3(0.055, 0.055, 0.04)), Vector3((k - 3.5) * 0.52, y, sz * 0.285))])
	_part(d, bunch(fe), iron(), Vector3.ZERO)
	d.set_meta("base_y", pos.y)
	_root.add_child(d)
	return d


## Iron bars across a doorway: they stop her, and the egg, but not ash.
func way_bars(a: String, b: String, t: float = 0.5, tall: float = DOOR_H) -> Node3D:
	var p: Vector3 = way_point(a, b, t) + Vector3(0, tall * 0.5, 0)
	return bars(p, Vector3(4.1, tall, 0.12) if way_ns(a, b) else Vector3(0.12, tall, 4.1))


# ====================================================================== broken things

## Starts a broken thing: fill .whole and .ruin, then it is in the world. (Its ground is `pos`.)
func broken(id: String, pos: Vector3, yaw: float = 0.0, keeps: bool = false) -> Broken:
	var b := Broken.new(id, keeps)
	b.position = pos
	b.rotation.y = yaw
	_root.add_child(b)
	return b


func piece(b: Broken, mesh: Mesh, mat: Material, pos: Vector3, rot: Vector3 = Vector3.ZERO, scl: Vector3 = Vector3.ONE) -> MeshInstance3D:
	return WorldProps.part(b.whole, mesh, mat, pos, scl, rot)


## Mended for good, and no longer her one hold.
func keep_it(b: Broken) -> void:
	if b.on and Broken.held == b:
		Broken.held = null
	b.keeps = true
	if not b.on:
		b.set_whole(true)


## A solid lump with eight corners (four of one end, then the same four of the other), flat-shaded, its origin at
## its middle. Returns [mesh, middle].
static func lump8(ps: PackedVector3Array) -> Array:
	var mid := Vector3.ZERO
	for p in ps:
		mid += p / 8.0
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for f: Array in [[0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7], [0, 3, 2, 1], [4, 5, 6, 7]]:
		var nr: Vector3 = (ps[f[2]] - ps[f[0]]).cross(ps[f[1]] - ps[f[0]]).normalized()
		var flip: bool = nr.dot((ps[f[0]] + ps[f[2]]) * 0.5 - mid) < 0.0
		for t: int in ([0, 2, 1, 0, 3, 2] if flip else [0, 1, 2, 0, 2, 3]):
			st.set_normal(-nr if flip else nr)
			st.set_uv(Vector2(0.5, 0.5 + (ps[f[t]].y - mid.y)))
			st.add_vertex(ps[f[t]] - mid)
	return [st.commit(), mid]


static func hull_of(ps: PackedVector3Array) -> CollisionShape3D:
	var cs := CollisionShape3D.new()
	var sh := ConvexPolygonShape3D.new()
	sh.points = ps
	cs.shape = sh
	return cs


## A winding stair about the body's own axis: steps to look at, a smooth way up to walk on.
## With `into`, the steps go out as far as the wall of that room, whatever way it bends.
func steps_round(body: Node3D, r0: float, r1: float, a0: float, a1: float, y0: float, y1: float, mat: Material, thick: float = 0.42, into: Room = null) -> void:
	var n: int = maxi(4, int(absf(y1 - y0) / 0.32))
	for i in n:
		var ps := PackedVector3Array()
		var walk := PackedVector3Array()
		var top: float = lerpf(y0, y1, float(i + 1) / n)
		for k in 2:
			var a: float = lerpf(a0, a1, (float(i) + k * 1.02) / n)
			var o := Vector3(cos(a), 0, sin(a))
			var nib: float = 0.10 * sin(i * 2.7)
			if into != null:
				r1 = into.edge(a, 0.15).distance_to(Vector2(into.c.x, into.c.z))
			for q: Vector2 in [Vector2(r0 + nib, 0.0), Vector2(r1, 0.0), Vector2(r1 - 0.05, -thick), Vector2(r0 + nib + 0.25, -thick)]:
				ps.append(o * q.x + Vector3(0, top + q.y - 0.02, 0))
			var wy: float = lerpf(y0, y1, float(i + k) / n) + 0.06
			for q: Vector2 in [Vector2(r0, 0.0), Vector2(r1, 0.0), Vector2(r1, -thick), Vector2(r0, -thick)]:
				walk.append(o * q.x + Vector3(0, wy + q.y, 0))
		var l: Array = lump8(ps)
		WorldProps.part(body, l[0], mat, l[1])
		body.add_child(hull_of(walk))


## A straight stair from a to b (in the body's space), `wide` across.
func steps_straight(body: Node3D, a: Vector3, b: Vector3, wide: float, mat: Material, thick: float = 0.42) -> void:
	var n: int = maxi(4, int(absf(b.y - a.y) / 0.34))
	var flat_ := Vector3(b.x - a.x, 0, b.z - a.z)
	var side: Vector3 = flat_.normalized().cross(Vector3.UP) * wide * 0.5
	for i in n:
		var ps := PackedVector3Array()
		var top: float = lerpf(a.y, b.y, float(i + 1) / n)
		for k in 2:
			var o: Vector3 = Vector3(a.x, 0, a.z) + flat_ * ((float(i) + k * 1.02) / n)
			var nib: Vector3 = side * 0.05 * sin(i * 2.7 + k)
			ps.append_array(PackedVector3Array([o - side + nib + Vector3(0, top, 0), o + side + nib + Vector3(0, top, 0), o + side * 0.94 + Vector3(0, top - thick, 0), o - side * 0.94 + Vector3(0, top - thick, 0)]))
		var l: Array = lump8(ps)
		WorldProps.part(body, l[0], mat, l[1])
	var up := Vector3(0, 0.05, 0)
	var dn := Vector3(0, thick, 0)
	body.add_child(hull_of(PackedVector3Array([a - side + up, a + side + up, a + side - dn, a - side - dn, b - side + up, b + side + up, b + side - dn, b - side - dn])))


## A span of slabs along the body's x, `long` from end to end, its top at y = 0, arched beneath.
func span(b: Broken, long: float, wide: float, mat: Material, rail: bool = true) -> void:
	var n: int = maxi(5, int(long / 1.0))
	for i in n:
		var x0: float = -long * 0.5 + long * i / n
		var x1: float = -long * 0.5 + long * (i + 1.02) / n
		var ps := PackedVector3Array()
		for x: float in [x0, x1]:
			var deep: float = 0.42 + 1.1 * pow(absf(x) / (long * 0.5), 2.0)
			var w: float = wide * 0.5 * (1.0 + 0.04 * sin(i * 2.1))
			ps.append_array(PackedVector3Array([Vector3(x, 0, -w), Vector3(x, 0, w), Vector3(x, -deep, w * 0.8), Vector3(x, -deep, -w * 0.8)]))
		var l: Array = lump8(ps)
		piece(b, l[0], mat, l[1])
	if rail:
		for i in range(0, n, 2):
			for sz: float in [-1.0, 1.0]:
				piece(b, MeshKit.round_box(Vector3(0.5, 0.42, 0.24), 0.05, 0.05, i), mat, Vector3(-long * 0.5 + long * (i + 0.5) / n, 0.2, sz * (wide * 0.5 - 0.10)))
	WorldProps.collider(b.whole, Vector3(long, 0.4, wide), Vector3(0, -0.2, 0))


## Gold run into the cracks of what stays mended, so that it can be told from what does not.
func gild(b: Broken, pts: Array) -> void:
	for line: PackedVector3Array in pts:
		piece(b, MeshKit.tube(line, _same(0.035, line.size()), 5), _gold, Vector3.ZERO)


# ====================================================================== pictures in small squares

## A picture made of tiles: `paint_` is asked for the colour at column x, row y (from the top left), and gives a
## clear colour for a hole. The mesh faces +z, w x h metres about its middle.
static func mosaic(nx: int, ny: int, cell: float, paint_: Callable, from: Vector2i = Vector2i.ZERO, to: Vector2i = Vector2i(-1, -1), gap: float = 0.08) -> ArrayMesh:
	if to.x < 0:
		to = Vector2i(nx, ny)
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	var off := Vector2((from.x + to.x) * 0.5, (from.y + to.y) * 0.5)
	for y in range(from.y, to.y):
		for x in range(from.x, to.x):
			var c: Color = paint_.call(x, y)
			if c.a < 0.5:
				continue
			var b: int = verts.size()
			var k: float = 0.5 - gap * 0.5
			for q: Vector2 in [Vector2(-k, -k), Vector2(k, -k), Vector2(k, k), Vector2(-k, k)]:
				verts.append(Vector3((x + 0.5 + q.x - off.x) * cell, -(y + 0.5 + q.y - off.y) * cell, 0))
				norms.append(Vector3.BACK)
				cols.append(c)
				uvs.append(q + Vector2(0.5, 0.5))
			idx.append_array(PackedInt32Array([b, b + 1, b + 2, b, b + 2, b + 3]))
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	if verts.is_empty():
		verts = PackedVector3Array([Vector3.ZERO, Vector3.ZERO, Vector3.ZERO])
		norms = PackedVector3Array([Vector3.BACK, Vector3.BACK, Vector3.BACK])
		cols = PackedColorArray([Color.BLACK, Color.BLACK, Color.BLACK])
		uvs = PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
		idx = PackedInt32Array([0, 1, 2])
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_COLOR] = cols
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return mesh


static func dot(sign_: String, x: int, y: int) -> bool:
	if x < 0 or y < 0 or x > 8 or y > 8:
		return false
	return (SIGNS[sign_][y] as String)[x] == "#"


## One sign as a small tiled plate, eleven tiles across with its border.
static func sign_mesh(sign_: String, size: float, back: Color, front: Color) -> ArrayMesh:
	return mosaic(11, 11, size / 11.0, func(x: int, y: int) -> Color: return front if dot(sign_, x - 1, y - 1) else back * (0.9 + 0.2 * absf(sin(x * 3.1 + y * 7.7))))


# ====================================================================== furniture

## Fallen stone in a heap, with now and then the end of a beam in it. solid = it is in the way.
func heap(pos: Vector3, rad: float, n: int, seed_: int, wing: String, solid: bool = false, parent: Node3D = null) -> Node3D:
	var g := RandomNumberGenerator.new()
	g.seed = seed_
	var list: Array = []
	for i in n:
		var a: float = g.randf() * TAU
		var f: float = sqrt(g.randf())
		var s: float = g.randf_range(0.22, 0.52) * (1.15 - 0.5 * f)
		var y: float = (1.0 - f) * rad * 0.42
		var bs := Basis.from_euler(Vector3(g.randf_range(-0.6, 0.6), g.randf() * TAU, g.randf_range(-0.6, 0.6)))
		if i % 3 == 0:
			list.append([MeshKit.blob(g.randi() % 6, 0.24, 1.5, 0.3), Transform3D(bs.scaled(Vector3(s * 1.1, s * 0.8, s)), Vector3(cos(a) * f * rad, y + s * 0.3, sin(a) * f * rad))])
		else:
			list.append([MeshKit.round_box(Vector3(s * 1.9, s * 1.1, s * 1.2), 0.06, 0.05, i), Transform3D(bs, Vector3(cos(a) * f * rad, y + s * 0.35, sin(a) * f * rad))])
	var hold := Node3D.new()
	hold.position = pos
	(parent if parent else _root).add_child(hold)
	_part(hold, bunch(list), stone(wing), Vector3.ZERO)
	if solid:
		var body := StaticBody3D.new()
		hold.add_child(body)
		WorldProps.cyl(body, rad * 0.8, rad * 0.75)
	return hold


## A burnt beam from a to b.
func timber(a: Vector3, b: Vector3, thick: float = 0.34, solid: bool = false, parent: Node3D = null) -> MeshInstance3D:
	var d: Vector3 = b - a
	var up: Vector3 = d.normalized()
	var side: Vector3 = up.cross(Vector3.FORWARD if absf(up.z) < 0.9 else Vector3.RIGHT).normalized()
	var bs := Basis(side, up, side.cross(up))
	var pts := PackedVector3Array()
	var rad: Array = []
	for i in 6:
		pts.append(Vector3(sin(i * 2.0 + a.x) * 0.04, d.length() * i / 5.0, cos(i * 1.7) * 0.04))
		rad.append(thick * 0.62 * (0.86 + 0.18 * absf(sin(i * 1.9 + a.z))) * (0.45 if i == 5 else 1.0))
	var host: Node3D = parent if parent else _root
	var mi := _part(host, MeshKit.tube(pts, rad, 5, Vector3.RIGHT), char_wood(), a)
	mi.basis = bs
	if solid:
		var body := StaticBody3D.new()
		host.add_child(body)
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = Vector3(thick, d.length(), thick)
		cs.shape = sh
		cs.transform = Transform3D(bs, (a + b) * 0.5)
		body.add_child(cs)
	return mi


## A hanging that the fire got the bottom of. Faces +z, hung from its top edge.
static func rag_mesh(w: float, h: float, c1: Color, c2: Color, seed_: int, charge: String = "") -> ArrayMesh:
	var g := FastNoiseLite.new()
	g.seed = seed_
	g.frequency = 0.9
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	var nx := 18
	var ny := 22
	for i in nx + 1:
		var u: float = float(i) / nx
		var long: float = h * clampf(0.72 + 0.65 * g.get_noise_2d(u * w * 1.4, 3.0) + 0.16 * absf(sin(u * 23.0 + seed_)), 0.25, 1.0)
		for j in ny + 1:
			var v: float = float(j) / ny
			var y: float = -v * long
			verts.append(Vector3((u - 0.5) * w + 0.03 * sin(v * 5.0 + u * 9.0), y, 0.07 * sin(u * 11.0 + seed_) * (0.3 + v) + 0.05 * sin(v * 7.0 + u * 4.0)))
			uvs.append(Vector2(u, v))
			var vv: float = -y / h
			var edge: bool = u < 0.09 or u > 0.91 or vv < 0.05
			var c: Color = c2 if edge else c1
			if charge != "" and not edge and vv > 0.10 and vv < 0.10 + 0.72 * w / h:
				if dot(charge, int((u - 0.14) / 0.08), int((vv - 0.14) * h / (w * 0.08))):
					c = c2
			var burn: float = smoothstep(long * 0.62, long, -y + 0.22 * g.get_noise_2d(u * 9.0, y * 5.0))
			cols.append(c.lerp(Color(0.05, 0.03, 0.03), burn))
	for i in nx:
		for j in ny:
			var p0: int = i * (ny + 1) + j
			var p1: int = p0 + ny + 1
			idx.append_array(PackedInt32Array([p0, p1, p0 + 1, p1, p1 + 1, p0 + 1]))
	return MeshKit.build(verts, uvs, idx, cols)


func hanging_cloth(r: Room, a: float, y: float, w: float, h: float, charge: String = "", c1: Color = Color(-1, 0, 0), c2: Color = Color(-1, 0, 0)) -> Node3D:
	var look: Dictionary = LOOKS[r.wing]
	var hold := Node3D.new()
	hold.transform = wall_spot(r, a, 0.42, y)
	_root.add_child(hold)
	_part(hold, rag_mesh(w, h, c1 if c1.r >= 0.0 else look["c1"], c2 if c2.r >= 0.0 else look["c2"], int(a * 100.0) + int(r.sd * 10.0), charge), painted("cloth", {"grain": 0.0}), Vector3.ZERO)
	_part(hold, MeshKit.tube(PackedVector3Array([Vector3(-w * 0.56, 0.03, 0), Vector3(w * 0.56, 0.0, 0)]), [0.05, 0.05], 7), brass(), Vector3.ZERO)
	return hold


## A fire-basket on the wall that is still, against all sense, warm.
func sconce(r: Room, a: float, y: float, energy: float = 2.0, reach: float = 9.0) -> void:
	var hold := Node3D.new()
	hold.transform = wall_spot(r, a, 0.45, y)
	_root.add_child(hold)
	_part(hold, MeshKit.tube(PackedVector3Array([Vector3(0, -0.35, -0.5), Vector3(0, -0.32, -0.1), Vector3(0, -0.12, 0.08)]), [0.05, 0.05, 0.07], 6), iron(), Vector3.ZERO)
	_part(hold, MeshKit.column([[-0.16, 0.10, 0.10], [0.0, 0.20, 0.20], [0.14, 0.25, 0.25], [0.10, 0.19, 0.19]], 9), iron(), Vector3.ZERO)
	var c: Color = LOOKS[r.wing]["lamp"]
	if r.wing == "cold":
		_part(hold, _ball, glow_mat("rime", Color(0.5, 0.66, 0.9), 0.9), Vector3(0, 0.12, 0), Vector3(0.16, 0.09, 0.16))
	else:
		_flames(hold, 0.42).position.y = 0.10
	_light(hold.transform * Vector3(0, 0.6, 0.7), c, energy, reach)


## A bowl of coals on three legs.
func brazier(pos: Vector3, energy: float = 2.2, reach: float = 9.0, c: Color = Color(1.0, 0.58, 0.28)) -> void:
	var b := StaticBody3D.new()
	b.position = pos
	_root.add_child(b)
	_part(b, MeshKit.column([[0.62, 0.12, 0.12], [0.72, 0.34, 0.34], [0.92, 0.46, 0.46], [0.95, 0.42, 0.42], [0.80, 0.30, 0.30]], 12), iron(), Vector3.ZERO)
	for k in 3:
		var a: float = k * TAU / 3.0 + pos.x
		_part(b, MeshKit.tube(PackedVector3Array([Vector3(cos(a) * 0.28, 0.76, sin(a) * 0.28), Vector3(cos(a) * 0.2, 0.4, sin(a) * 0.2), Vector3(cos(a) * 0.42, 0.0, sin(a) * 0.42)]), [0.05, 0.04, 0.05], 5), iron(), Vector3.ZERO)
	for k in 6:
		var a: float = k * 1.1
		_part(b, MeshKit.blob(k, 0.3, 1.5), glow_mat("coal", Color(1.0, 0.36, 0.08), 1.5) if k % 2 == 0 else soot_mat(), Vector3(cos(a) * 0.2, 0.93, sin(a) * 0.2), Vector3.ONE * 0.14)
	WorldProps.cyl(b, 0.4, 1.0)
	_light(pos + Vector3(0, 1.7, 0), c, energy, reach)


## A pointed window full of coloured panes, with the evening behind it.
func window(r: Room, a: float, y: float, w: float, h: float, tints: Array, lit: float = 1.6) -> void:
	var hold := Node3D.new()
	hold.transform = wall_spot(r, a, 0.30, y)
	_root.add_child(hold)
	var cell := 0.17
	var nx: int = int(w / cell)
	var ny: int = int(h / cell)
	var g := RandomNumberGenerator.new()
	g.seed = int(a * 77.0) + int(r.c.x)
	var in_arch := func(x: int, yy: int, pad: float) -> bool:
		var u: float = absf((x + 0.5) / nx * 2.0 - 1.0)
		var up: float = 1.0 - (yy + 0.5) / ny
		return up < (0.62 + 0.38 * pow(maxf(0.0, 1.0 - u), 0.62)) - pad
	_part(hold, mosaic(nx + 2, ny + 1, cell, func(x: int, yy: int) -> Color: return Color(0.02, 0.015, 0.02) if in_arch.call(clampi(x - 1, 0, nx - 1), maxi(yy - 1, 0), 0.0) else Color(0, 0, 0, 0), Vector2i.ZERO, Vector2i(-1, -1), -0.02), painted("lead", {"grain": 0.0}), Vector3(0, 0.05, -0.03))
	_part(hold, mosaic(nx, ny, cell, func(x: int, yy: int) -> Color:
		if not in_arch.call(x, yy, 0.03) or g.randf() < 0.07:
			return Color(0, 0, 0, 0)
		var ring: int = int(Vector2((x + 0.5) / nx - 0.5, ((yy + 0.5) / ny - 0.45) * h / w).length() * 9.0)
		return (tints[(ring + (x + yy) % 2) % tints.size()] as Color) * g.randf_range(0.6, 1.1)), glass(Color.WHITE, 1.25), Vector3.ZERO)
	var c: Color = (tints[0] as Color).lerp(Color(1, 0.9, 0.8), 0.35)
	_light(hold.transform * Vector3(0, 0, 1.3), c, lit, 8.0)
	beam(hold.transform * Vector3(0, h * 0.2, 0.1), hold.transform * Vector3(0.4, -y - 0.0, 3.4), w * 0.35, w * 0.8, c, 0.13)


## The mark a thing leaves on a sooty wall when it was in the way of the fire.
func soot_shadow(r: Room, a: float, y: float, shapes: Array, size: Vector2 = Vector2(1.6, 1.8)) -> Node3D:
	var hold := Node3D.new()
	hold.transform = wall_spot(r, a, 0.30, y)
	_root.add_child(hold)
	soot_cloud(hold, Vector3(0, 0, 0.01), size * 1.35, a * 10.0)
	var pale := paint("pale", Color(0.66, 0.60, 0.54), {"outline": 0.0, "rim": 0.0, "grain": 0.3, "grain_scale": 5.0})
	for e: Array in shapes:
		_part(hold, e[0], pale, Vector3((e[1] as Vector3).x, (e[1] as Vector3).y, 0.045), (e[2] as Vector3) * Vector3(1, 1, 0.02))
	return hold


## A barrel. One standing on its end breaks under two blows of the sword (Breakable); one on its side does not.
func barrel(pos: Vector3, s: float = 1.0, lying: bool = false) -> void:
	var b: StaticBody3D
	if lying:
		b = StaticBody3D.new()
		b.position = pos
		_root.add_child(b)
	else:
		b = Breakable.stand(_root, pos, 0.0, "barrel", Vector3(0.9, 1.1, 0.9) * s)
	var hold := Node3D.new()
	b.add_child(hold)
	if lying:
		hold.rotation = Vector3(0, pos.x, PI * 0.5)
		hold.position = Vector3(0, 0.44 * s, 0)
	_part(hold, MeshKit.column([[0.0, 0.34, 0.34], [0.3, 0.43, 0.43], [0.55, 0.45, 0.45], [0.8, 0.43, 0.43], [1.1, 0.34, 0.34], [1.08, 0.30, 0.30], [1.04, 0.01, 0.01]], 14), oak() if int(pos.x * 3.0) % 2 == 0 else char_wood(), Vector3(0, -0.55 * s if lying else 0.0, 0), Vector3.ONE * s)
	for y: float in [0.22, 0.86]:
		_part(hold, MeshKit.ring(0.42 * s, 0.42 * s, Vector2(0.025, 0.05) * s, 16, 5), iron(), Vector3(0, y * s - (0.55 * s if lying else 0.0), 0))
	WorldProps.cyl(b, 0.42 * s, 0.9 * s if lying else 1.08 * s)


## A plain solid box of planks (a crate, a counter, a step), its foot at pos. A small square one of plain planks is
## a packing crate, and the sword breaks it (Breakable); benches, counters, shelves and big boxes stand.
func crate(pos: Vector3, size: Vector3, yaw: float = 0.0, mat: Material = null) -> StaticBody3D:
	var b: StaticBody3D
	if mat == null and size.x == size.y and size.x == size.z and size.x <= 1.15:
		b = Breakable.stand(_root, pos, yaw, "crate", size)
	else:
		b = StaticBody3D.new()
		b.position = pos
		b.rotation.y = yaw
		_root.add_child(b)
	_part(b, MeshKit.round_box(size, 0.06, 0.04, int(pos.x * 7.0)), mat if mat else oak(), Vector3(0, size.y * 0.5, 0))
	if mat == null:
		for sy: float in [0.12, 0.88]:
			_part(b, MeshKit.round_box(Vector3(size.x + 0.06, 0.12, size.z + 0.06), 0.03, 0.02), char_wood(), Vector3(0, size.y * sy, 0))
	WorldProps.collider(b, size, Vector3(0, size.y * 0.5, 0))
	return b


## Words on a board or a plate, on a post. Faces +Z before yaw.
func carving(pos: Vector3, yaw: float, text: Variant, prompt: String = "Read the notice", reach: float = 2.2) -> Interactable:
	var n := StaticBody3D.new()
	n.position = pos
	n.rotation.y = yaw
	_root.add_child(n)
	_part(n, MeshKit.column([[0.0, 0.30, 0.26], [0.10, 0.16, 0.14], [0.8, 0.11, 0.10], [1.0, 0.14, 0.12]], 7), iron(), Vector3.ZERO)
	var face := Node3D.new()
	face.position = Vector3(0, 1.12, 0.05)
	face.rotation.x = -0.45
	n.add_child(face)
	_part(face, MeshKit.round_box(Vector3(1.02, 0.72, 0.08), 0.03, 0.03, int(pos.x)), oak(), Vector3.ZERO)
	_part(face, MeshKit.round_box(Vector3(0.80, 0.54, 0.03), 0.02, 0.05, 3), sign_wood(), Vector3(0.01, 0.0, 0.05))
	for k in 4:
		_part(face, MeshKit.round_box(Vector3(0.56 - 0.12 * absf(sin(k * 2.0)), 0.028, 0.012), 0.008), soot_mat(), Vector3(-0.03, 0.17 - k * 0.11, 0.072))
	for q: Vector2 in [Vector2(-0.42, 0.28), Vector2(0.42, 0.28)]:
		_part(face, _ball, brass(), Vector3(q.x, q.y, 0.06), Vector3(0.035, 0.035, 0.02))
	WorldProps.collider(n, Vector3(0.7, 1.3, 0.5), Vector3(0, 0.65, 0))
	var it := Interactable.new(prompt, reach, func() -> void: tell(text.call() if text is Callable else str(text)))
	it.position = Vector3(0, 1.0, 0.6)
	n.add_child(it)
	return it


## A crank handle on an iron stand. Returns [interactable, arm].
func lever(pos: Vector3, yaw: float, prompt: String, action: Callable, reach: float = 2.0) -> Array:
	var n := StaticBody3D.new()
	n.position = pos
	n.rotation.y = yaw
	_root.add_child(n)
	_part(n, MeshKit.round_box(Vector3(0.66, 0.24, 0.5), 0.06, 0.05), stone(_wing()), Vector3(0, 0.12, 0))
	for sx: float in [-1.0, 1.0]:
		_part(n, MeshKit.round_box(Vector3(0.10, 0.62, 0.30), 0.03), iron(), Vector3(sx * 0.17, 0.45, 0))
	var arm := Node3D.new()
	arm.position.y = 0.62
	arm.rotation.x = -0.5
	n.add_child(arm)
	_part(arm, MeshKit.tube(PackedVector3Array([Vector3(0, -0.12, 0), Vector3(0, 0.5, 0), Vector3(0, 0.96, 0)]), [0.06, 0.05, 0.045], 7), iron(), Vector3.ZERO)
	_part(arm, MeshKit.column([[0.70, 0.05, 0.05], [0.76, 0.075, 0.075], [1.02, 0.07, 0.07], [1.08, 0.03, 0.03]], 9), oak(), Vector3.ZERO)
	WorldProps.collider(n, Vector3(0.6, 1.0, 0.5), Vector3(0, 0.5, 0))
	var it := Interactable.new(prompt, reach, action)
	it.position = Vector3(0, 1.0, 0.5)
	n.add_child(it)
	return [it, arm]


func _wing() -> String:
	for r in room_list:
		if r.node == _root:
			return r.wing
	return "gate"


func dull(p: EggPlate) -> void:
	(p._dish.get_child(0) as MeshInstance3D).material_override = paint("plate", Color(0.52, 0.48, 0.48), {"outline": 0.012, "grain": 0.35, "grain_scale": 4.0})


## Ash that never stops coming down, in a place with no roof.
func ashfall(at: Vector3, half: Vector3, n: int = 90) -> void:
	var p: CPUParticles3D = FoeKit.motes(Color(0.74, 0.70, 0.70, 0.75), n, 0.5, 0.07, 7.0)
	p.position = at
	p.direction = Vector3.DOWN
	p.gravity = Vector3(0.12, -0.32, 0.06)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = half
	p.damping_min = 0.1
	p.damping_max = 0.3
	p.preprocess = 7.0
	p.ready.connect(func() -> void: p.emitting = true)
	_root.add_child(p)


## A cartwheel of iron hung on chains, with candles stuck round it. `hook` is on the vault; the wheel is `drop` below it.
func hang_lamp(hook: Vector3, drop: float, rad: float, c: Color, energy: float, reach: float) -> void:
	var hold := Node3D.new()
	hold.position = hook - Vector3(0, drop, 0)
	_root.add_child(hold)
	var fe: Array = [[MeshKit.ring(rad, rad, Vector2(0.07, 0.10), 34, 6), Transform3D.IDENTITY], [MeshKit.ring(rad * 0.28, rad * 0.28, Vector2(0.05, 0.07), 18, 5), Transform3D.IDENTITY]]
	var wax: Array = []
	var fire: Array = []
	for k in 4:
		fe.append([MeshKit.round_box(Vector3(rad * 0.74, 0.08, 0.07), 0.02), Transform3D(Basis(Vector3.UP, k * PI * 0.5), Basis(Vector3.UP, k * PI * 0.5) * Vector3(rad * 0.63, 0, 0))])
	for k in 3:
		var a: float = k * TAU / 3.0 + 0.3
		fe.append([MeshKit.tube(PackedVector3Array([Vector3(cos(a) * rad, 0.05, sin(a) * rad), Vector3(cos(a) * rad * 0.14, minf(1.5, drop * 0.6), sin(a) * rad * 0.14)]), [0.03, 0.03], 5), Transform3D.IDENTITY])
	fe.append([MeshKit.tube(PackedVector3Array([Vector3(0, minf(1.5, drop * 0.6) - 0.05, 0), Vector3(0, drop + 0.2, 0)]), [0.05, 0.05], 6), Transform3D.IDENTITY])
	for k in 7:
		var a: float = k * TAU / 7.0
		var tall: float = 0.16 + 0.12 * absf(sin(k * 2.7 + hook.x))
		var at := Vector3(cos(a) * rad, 0.08, sin(a) * rad)
		wax.append([MeshKit.column([[0.0, 0.11, 0.11], [0.04, 0.07, 0.07], [tall, 0.055, 0.055]], 8), Transform3D(Basis.IDENTITY, at)])
		if k != 2:
			fire.append([MeshKit.tube(PackedVector3Array([Vector3.ZERO, Vector3(0.01, 0.10, 0), Vector3(0, 0.24, 0)]), [0.03, 0.055, 0.004], 6), Transform3D(Basis.IDENTITY, at + Vector3(0, tall, 0))])
	_part(hold, bunch(fe), iron(), Vector3.ZERO)
	_part(hold, bunch(wax), paint("wax", Color(0.92, 0.84, 0.66), {"outline": 0.008}), Vector3.ZERO)
	_part(hold, bunch(fire), _flame_mat, Vector3.ZERO).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_light(Vector3(0, -0.5, 0), c, energy, reach, hold)


## A band of paler stone let into the floor, round `c`.
func inlay(c: Vector3, rad: float, wide: float, wing: String) -> void:
	var w: Dictionary = LOOKS[wing]
	var m: ShaderMaterial = paint("inlay_" + wing, (w["f_light"] as Color).lerp(w["f_dark"], 0.15), {"outline": 0.0, "rim": 0.0, "grain": 0.6, "grain_scale": 3.0})
	_part(_root, MeshKit.ring(rad, rad, Vector2(wide * 0.5, 0.014), 72, 4), m, c + Vector3(0, 0.004, 0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## What has come off the walls and lies along the foot of them: low drifts of stone, none of it in the way.
func skirts(r: Room, n: int, seed_: int, avoid: Array = []) -> void:
	var g := RandomNumberGenerator.new()
	g.seed = seed_
	var list: Array = []
	for i in n:
		var a: float = TAU * (i + g.randf_range(0.1, 0.9)) / n
		var e: Vector2 = r.edge(a)
		var ok := true
		for o: Dictionary in r.openings:
			if _faces(r, o, e) and absf(_along(o, e) - float(o["g"])) < float(o["w"]) + 1.6:
				ok = false
		for v: Vector3 in avoid:
			ok = ok and Vector2(v.x, v.z).distance_to(e) > 2.6
		if not ok:
			continue
		var t: Transform3D = wall_spot(r, a, 0.3, 0.0)
		for k in g.randi_range(4, 8):
			var far: float = g.randf() * g.randf()
			var s: float = g.randf_range(0.16, 0.42) * (1.15 - 0.6 * far)
			var at: Vector3 = t * Vector3(g.randf_range(-1.7, 1.7) * (1.0 - far * 0.4), s * 0.30, 0.1 + far * 1.5)
			var bs := Basis.from_euler(Vector3(g.randf_range(-0.5, 0.5), g.randf() * TAU, g.randf_range(-0.5, 0.5)))
			list.append([MeshKit.round_box(Vector3(s * 1.8, s, s * 1.2), 0.06, 0.06, k) if k % 3 != 0 else MeshKit.blob(k, 0.24, 1.5, 0.3), Transform3D(bs if k % 3 != 0 else bs.scaled(Vector3(s, s * 0.7, s)), at)])
	if not list.is_empty():
		_part(_root, bunch(list), stone(r.wing), Vector3.ZERO)


## A blind arch against a wall: a moulding, a dark back to it, and something standing in it ("armour", "urn" or "").
func blind_arch(r: Room, a: float, what: String = "", tall: float = 3.5, wide: float = 1.15) -> void:
	var hold := Node3D.new()
	hold.transform = wall_spot(r, a, 0.42, 0.0)
	_root.add_child(hold)
	var pts := PackedVector3Array([Vector3(-wide, 0, 0)])
	var back := PackedVector3Array()
	for k in ARCH_U.size():
		pts.append(Vector3(ARCH_U[k] * wide, maxf(0.05, arch(ARCH_U[k] * 0.985, tall)), 0))
	pts.append(Vector3(wide, 0, 0))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in pts.size() - 1:
		for v: Vector3 in [Vector3(0, 0.6, 0), pts[k], pts[k + 1]]:
			st.set_normal(Vector3.BACK)
			st.set_uv(Vector2(v.x, v.y))
			st.add_vertex(v)
			back.append(v)
	_part(hold, st.commit(), paint("recess", Color(0.05, 0.045, 0.05), {"outline": 0.0, "rim": 0.0, "double_sided": true, "grain": 0.5, "grain_scale": 3.0}), Vector3(0, 0, -0.06))
	_part(hold, MeshKit.tube(pts, _same(0.19, pts.size()), 7, Vector3.BACK), stone(r.wing), Vector3.ZERO)
	_part(hold, MeshKit.round_box(Vector3(wide * 2.0 + 0.7, 0.30, 0.95), 0.07, 0.06, int(a * 9.0)), stone(r.wing), Vector3(0, 0.13, 0.22))
	match what:
		"armour":
			for e: Array in BurntKeepArmour.pieces():
				WorldProps.part(hold, e[1], steel(), (e[3] as Vector3) + (BurntKeepArmour.PIVOTS.get(e[0], Vector3.ZERO) as Vector3) + Vector3(0, 0.28, 0.24), e[5], e[4])
		"urn":
			_part(hold, MeshKit.column([[0.0, 0.20, 0.20], [0.08, 0.13, 0.13], [0.35, 0.36, 0.36], [0.75, 0.42, 0.42], [1.05, 0.22, 0.22], [1.2, 0.26, 0.26], [1.16, 0.18, 0.18]], 14), iron() if int(a * 7.0) % 2 == 0 else brass(), Vector3(0, 0.28, 0.14), Vector3.ONE * 0.85)
	if what != "":
		var body := StaticBody3D.new()
		hold.add_child(body)
		WorldProps.collider(body, Vector3(wide * 1.7, 2.2, 0.9), Vector3(0, 1.1, 0.15))


## Sparks drifting up out of a hot place.
func sparks(at: Vector3, half: Vector3, n: int = 26) -> void:
	var p: CPUParticles3D = FoeKit.motes(Color(1.0, 0.52, 0.18), n, 0.9, 0.05, 3.0)
	p.position = at
	p.gravity = Vector3(0, 0.5, 0)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = half
	p.preprocess = 3.0
	p.ready.connect(func() -> void: p.emitting = true)
	_root.add_child(p)


## Stone that ran off the roof and set: long drips under a vault.
func drips(r: Room, n: int, long: float, seed_: int) -> void:
	var g := RandomNumberGenerator.new()
	g.seed = seed_
	var list: Array = []
	for i in n:
		var a: float = g.randf() * TAU
		var f: float = g.randf_range(0.45, 0.90)
		var e: Vector2 = Vector2(r.c.x, r.c.z).lerp(r.edge(a), f)
		var hw: float = r.h * (r as Cell).shoulder
		var top: float = r.c.y + hw + (r.h - hw) * sqrt(maxf(0.0, 1.0 - f * f)) + 0.15
		var ln: float = minf(long * g.randf_range(0.4, 1.2), top - r.c.y - 2.7)
		var w: float = g.randf_range(0.10, 0.24)
		list.append([MeshKit.tube(PackedVector3Array([Vector3.ZERO, Vector3(0.03, -ln * 0.4, 0), Vector3(-0.02, -ln * 0.8, 0.02), Vector3(0, -ln, 0)]), [w * 1.7, w * 0.8, w * 0.42, 0.015], 7), Transform3D(Basis.IDENTITY, Vector3(e.x, top, e.y))])
	_part(_root, bunch(list), stone(r.wing), Vector3.ZERO)


## Wall things, by wing. Call once for a room, after its own things are in place.
func dress_room(id: String, n: int, avoid: Array = []) -> void:
	var r: Room = enter(id)
	var g := RandomNumberGenerator.new()
	g.seed = hash(id)
	var spots := 0
	var tries := 0
	while spots < n and tries < n * 14:
		tries += 1
		var a: float = TAU * (spots + g.randf_range(0.15, 0.85)) / n
		var e: Vector2 = r.edge(a)
		var ok := true
		for o: Dictionary in r.openings:
			if _faces(r, o, e) and absf(_along(o, e) - float(o["g"])) < float(o["w"]) + 1.5:
				ok = false
		for v: Vector3 in avoid:
			if Vector2(v.x, v.z).distance_to(e) < 2.4:
				ok = false
		if not ok:
			if tries % 14 == 13:
				spots += 1
			continue
		match spots % 3:
			0:
				sconce(r, a, g.randf_range(2.3, 2.7))
			1:
				if r.wing in ["cellar", "cold"]:
					_leaning(r, a, g)
				else:
					hanging_cloth(r, a, 4.0, g.randf_range(1.5, 2.1), g.randf_range(2.6, 3.1), ["", "", "", ""][g.randi() % 4])
			_:
				match r.wing:
					"kitchen":
						_pans(r, a, g)
					"armoury":
						_rack(r, a, g)
					"cellar", "cold", "gate", "ward", "tower":
						_leaning(r, a, g)
					_:
						if g.randf() < 0.5:
							_leaning(r, a, g)
						else:
							hanging_cloth(r, a, 3.9, 1.3, 2.4)
		spots += 1


## Two or three burnt beams fallen against a wall, and what came down with them.
func _leaning(r: Room, a: float, g: RandomNumberGenerator) -> void:
	var t: Transform3D = wall_spot(r, a, 0.3, 0.0)
	for k in g.randi_range(2, 3):
		timber(t * Vector3(g.randf_range(-0.9, 0.9), 0.0, g.randf_range(0.9, 1.6)), t * Vector3(g.randf_range(-0.9, 0.9), g.randf_range(2.2, 3.6), 0.0), g.randf_range(0.22, 0.36))
	heap(t * Vector3(0, 0, 0.6), 0.8, 7, g.randi(), r.wing)


func _pans(r: Room, a: float, g: RandomNumberGenerator) -> void:
	var hold := Node3D.new()
	hold.transform = wall_spot(r, a, 0.35, 2.7)
	_root.add_child(hold)
	_part(hold, MeshKit.tube(PackedVector3Array([Vector3(-1.2, 0, 0), Vector3(1.2, -0.06, 0)]), [0.045, 0.045], 6), iron(), Vector3.ZERO)
	var copper := paint("copper", Color(0.72, 0.32, 0.16), {"color2": Color(0.94, 0.56, 0.32), "gradient": 1.0, "outline": 0.012, "spec": 0.9})
	for k in 4:
		var s: float = g.randf_range(0.20, 0.34)
		var x: float = -0.9 + k * 0.6
		_part(hold, MeshKit.column([[0.0, 0.2, 0.2], [0.02, 0.95, 0.95], [0.42, 1.0, 1.0], [0.45, 1.05, 1.05], [0.40, 0.9, 0.9], [0.06, 0.85, 0.85]], 14), copper if k % 3 != 2 else iron(), Vector3(x, -0.62 - s * 0.4, 0.05), Vector3.ONE * s).rotation.x = PI * 0.5
		_part(hold, MeshKit.tube(PackedVector3Array([Vector3(x, -0.02, 0.05), Vector3(x, -0.62, 0.07)]), [0.028, 0.035], 5), iron(), Vector3.ZERO)


func _rack(r: Room, a: float, g: RandomNumberGenerator) -> void:
	var hold := Node3D.new()
	hold.transform = wall_spot(r, a, 0.42, 0.0)
	_root.add_child(hold)
	for y: float in [0.6, 1.9]:
		_part(hold, MeshKit.round_box(Vector3(2.4, 0.14, 0.18), 0.03, 0.03), oak(), Vector3(0, y, 0))
	for k in 5:
		var x: float = -0.95 + k * 0.47
		if g.randf() < 0.2:
			continue
		var tip: float = g.randf_range(2.5, 2.9)
		_part(hold, MeshKit.tube(PackedVector3Array([Vector3(x, 0.02, 0.22), Vector3(x + 0.02, 1.3, 0.14), Vector3(x + (0.10 if k % 2 == 0 else 0.0), tip, 0.10)]), [0.035, 0.035, 0.03], 6), oak() if k % 2 == 0 else char_wood(), Vector3.ZERO)
		_part(hold, MeshKit.tube(PackedVector3Array([Vector3(x + 0.1, tip - 0.05, 0.10), Vector3(x + 0.1, tip + 0.25, 0.10), Vector3(x + (0.1 if k != 3 else 0.35), tip + (0.62 if k != 3 else 0.5), 0.10)]), [Vector2(0.03, 0.02), Vector2(0.10, 0.02), Vector2(0.005, 0.005)], 6), steel(), Vector3.ZERO)


# ====================================================================== who is about

func _spawn(kind: String, at: Vector3) -> Array:
	var e: Node3D
	match kind:
		"D":
			e = FoeDoorman.new()
		"g":
			e = FoeGloam.new(true)
		_:
			return super(kind, at)
	e.position = at
	add_child(e)
	return [e]


func once(id: String) -> bool:
	if _said.has(id):
		return false
	_said[id] = true
	return true


func flat_dist(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## Whether a point is in some room, or in a way between two.
func in_keep(p: Vector3) -> bool:
	if room_at(p) != "":
		return true
	for hl: Dictionary in _halls:
		var sp: Vector2 = way_span(hl)
		var ns: bool = str(hl["side"]) in ["n", "s"]
		var s: float = p.z if ns else p.x
		var o: float = p.x if ns else p.z
		if s > minf(sp.x, sp.y) - 1.0 and s < maxf(sp.x, sp.y) + 1.0 and absf(o - float(hl["g"])) < float(hl["w"]) + 0.6 and absf(p.y - R(hl["a"]).c.y - 0.5) < 2.5:
			return true
	return false


func seen(b: Broken) -> bool:
	return b != null and is_instance_valid(b) and b.on and not b.busy


func _physics_process(_delta: float) -> void:
	pass


## A strike-able thing (a bell): tells when a sword finds it.
class Struck extends StaticBody3D:
	signal struck
	var _cd := 0.0

	func take_hit(_from: Node3D, _dmg: int) -> void:
		if _cd <= 0.0:
			_cd = 0.6
			struck.emit()

	func _process(delta: float) -> void:
		_cd = maxf(0.0, _cd - delta)
