class_name Medal
extends Node3D
## The eight medallions, one at the end of every dungeon: each its own shape, metal and picture. The same outline and
## picture serve for the thing itself (Medal.new(id), about a metre across at scale 1) and for the map (Medal.draw).
## Kept as GameState.flags["medal_<dungeon id>"].

const ORDER: Array[String] = ["sanctum", "shrine", "forge", "heartwood", "keep", "aerie", "understair", "thehollow"]

const NAMES := {
	"sanctum": "MEDALLION OF THE FIRST FIRE", "shrine": "MEDALLION OF STILL WATER", "forge": "MEDALLION OF THE HAMMER", "heartwood": "MEDALLION OF THE NEST",
	"keep": "MEDALLION OF THE HELD GATE", "aerie": "MEDALLION OF THE OPEN HAND", "understair": "MEDALLION OF THE LONG NIGHT", "thehollow": "MEDALLION OF THE TWO HALVES",
}

## What is written on the back of it, more or less; and what Flick has to say.
const SAYS := {
	"sanctum": ["You found the first of eight medallions. It is red gold, with a flame between two wings.\n\nIt has a ribbon on it, and the ribbon is already tied to fit you.", "Flick: \"The girl in the painting is wearing one just like that. She looks a lot like you, too.\""],
	"shrine": ["A silver medallion, very cold to the touch. It shows a drop falling into still water.\n\nYou can see your own face in it.", "Flick: \"It's freezing! Can you hold it for a bit? I want to look at the drop.\""],
	"forge": ["A heavy medallion of black iron and copper. It shows a hammer and a spark.\n\nA tiny bird is stamped on the edge. It must be the mark of the smith who made it.", "Flick: \"There's a bird like that on your shield, too. Did you ever notice?\""],
	"heartwood": ["A green bronze medallion in the shape of a leaf. It shows an egg in a nest.\n\nSomebody has scratched two words on the back: BACK SOON.", "Flick: \"That's what you always say when you go out.\""],
	"keep": ["A steel medallion in the shape of a shield. It shows two hands holding a gate shut.\n\nThe hands are worn smooth. The soldiers must have touched them for luck before they went home.", "Flick: \"All forty-one of them got home. I'm really glad.\""],
	"aerie": ["A pale gold medallion in the shape of a kite. It is so thin that it weighs almost nothing.\n\nIt shows an open hand, and a small bird flying away from it.", "Flick: \"That little bird looks like me! Look, it even has my tail.\""],
	"understair": ["A violet medallion in the shape of a bell. It shows a lamp under the moon and the stars.\n\nIf you hold it to your ear, it hums. You know the tune. You hum it yourself sometimes.", "Flick: \"Those footprints go right past it. He saw it and he didn't take it. Why would he leave it here?\""],
	"thehollow": ["The last of the eight medallions. One half is grey, and the other half is bright red.\n\nIt was broken once, and somebody mended it with gold.", ""],
}

## Which flag says that a dungeon is behind her (for saves from before there were medallions).
const OVER := {"sanctum": "sanctum_cleared", "shrine": "warden_down", "forge": "forge_done", "heartwood": "heartwood_done", "keep": "keep_done", "aerie": "aerie_done", "understair": "understair_done", "thehollow": "game_done"}

## The metals: rim, face, picture, and something to set it off.
const METAL := {
	"sanctum": [Color(0.98, 0.66, 0.16), Color(0.66, 0.16, 0.08), Color(1.0, 0.80, 0.30), Color(1.0, 0.45, 0.08)],
	"shrine": [Color(0.80, 0.88, 0.94), Color(0.12, 0.34, 0.52), Color(0.86, 0.95, 1.0), Color(0.30, 0.76, 0.90)],
	"forge": [Color(0.80, 0.43, 0.22), Color(0.15, 0.14, 0.16), Color(0.90, 0.54, 0.30), Color(1.0, 0.50, 0.10)],
	"heartwood": [Color(0.62, 0.72, 0.34), Color(0.13, 0.33, 0.20), Color(0.72, 0.52, 0.26), Color(0.98, 0.92, 0.76)],
	"keep": [Color(0.70, 0.73, 0.78), Color(0.27, 0.30, 0.37), Color(0.84, 0.86, 0.90), Color(0.78, 0.22, 0.14)],
	"aerie": [Color(0.98, 0.86, 0.54), Color(0.20, 0.55, 0.58), Color(1.0, 0.94, 0.78), Color(0.92, 0.44, 0.22)],
	"understair": [Color(0.66, 0.60, 0.80), Color(0.18, 0.12, 0.30), Color(0.84, 0.80, 0.94), Color(1.0, 0.80, 0.36)],
	"thehollow": [Color(0.96, 0.72, 0.26), Color(0.30, 0.31, 0.35), Color(0.92, 0.32, 0.08), Color(1.0, 0.84, 0.40), Color(0.60, 0.61, 0.66)],
}

const THICK := 0.055
static var _meshes: Dictionary = {}

var id: String
var turning := 0.0            # radians a second


func _init(id_: String) -> void:
	id = id_
	for e: Array in _parts(id):
		var mi := MeshInstance3D.new()
		mi.mesh = e[0]
		mi.material_override = e[1]
		add_child(mi)


func _process(delta: float) -> void:
	if turning != 0.0:
		rotate_object_local(Vector3.UP, turning * delta)


# ------------------------------------------------------------------ having them

static func has(id_: String) -> bool:
	return GameState.flag("medal_" + id_)


static func count() -> int:
	return ORDER.filter(func(d: String) -> bool: return has(d)).size()


## A save from before there were medallions has those of the dungeons she had finished. Once, and quietly.
static func catch_up() -> void:
	if GameState.flag("medals_begun"):
		return
	GameState.flags["medals_begun"] = true
	for d in ORDER:
		if GameState.flag(OVER[d]):
			GameState.flags["medal_" + d] = true


## She has it: it is hers, she holds it up, it is described, and Flick says something. `before` is said first.
static func give(id_: String, area: Node, before: String = "") -> void:
	if has(id_):
		return
	GameState.flags["medal_" + id_] = true
	Sfx.play("item", -4.0)
	Sfx.play("chirp", -12.0, 0.6)
	var held := Held.new(id_)
	area.add_child(held)
	if before != "":
		GameState.show_message(before)
	GameState.show_message("%s\n\n%s" % [NAMES[id_], SAYS[id_][0]])
	for part: String in str(SAYS[id_][1]).split("\n---\n", false):
		GameState.show_message(part)
	GameState.changed.emit()
	if area.has_method("save_progress"):
		area.call("save_progress")


## Holds the medallion up in her hand until the last word about it has been read.
class Held extends Node:
	var id: String
	const SIZE := 0.52
	var _msg := ""
	var _wait := 0
	var _sway := 0.0
	var _medal: Medal
	var _gem: MeshInstance3D
	var _gem_mesh: Mesh

	func _init(id_: String) -> void:
		id = id_

	func _ready() -> void:
		var ember := get_tree().get_first_node_in_group("player") as EmberPlayer
		if ember == null:
			queue_free()
			return
		# it stands where the "treasure" of the item pose would be, and goes and comes with it
		_gem = ember.model.anim.get("_prop_gem") as MeshInstance3D
		if _gem == null:
			queue_free()
			return
		_gem_mesh = _gem.mesh
		_gem.mesh = null
		_medal = Medal.new(id)
		_medal.top_level = true
		_gem.add_child(_medal)
		_process(0.0)

	## Over her hand, upright, its face to whoever she is showing it to; and as big as the pose has let it get.
	func _process(delta: float) -> void:
		var ember := get_tree().get_first_node_in_group("player") as EmberPlayer
		if ember == null or not is_instance_valid(_medal):
			return
		_sway += delta
		var big: float = SIZE * clampf(_gem.scale.x / 0.075, 0.01, 1.0) if _gem.visible else 0.01
		_medal.global_transform = Transform3D(Basis(Vector3.UP, ember.rotation.y + 0.45 * sin(_sway * 1.3)).scaled(Vector3.ONE * big), _gem.global_position + Vector3(0, SIZE * 0.42, 0))

	func _physics_process(_delta: float) -> void:
		var ember := get_tree().get_first_node_in_group("player") as EmberPlayer
		var m: String = GameState.message_text
		if m == "" or ember == null:
			queue_free()
			return
		if m != _msg:
			_msg = m
			_wait = 2
		_wait -= 1
		if _wait == 0 and not m.begins_with("Flick"):
			ember.model.held_item = "medal"
			ember.model.play("item")
			ember.set("_posed", true)

	func _exit_tree() -> void:
		if is_instance_valid(_medal):
			_medal.queue_free()
		if is_instance_valid(_gem) and _gem_mesh != null:
			_gem.mesh = _gem_mesh


# ------------------------------------------------------------------ where it waits for her

## A low altar with the medallion standing over it. `at` is on the floor; `yaw` 0 faces south. Returns the handle.
static func altar(area: Node3D, root: Node3D, id_: String, at: Vector3, yaw: float, stone: Material, trim: Material) -> Interactable:
	var b := StaticBody3D.new()
	b.name = "MedalAltar"
	b.position = at
	b.rotation.y = yaw
	root.add_child(b)
	for e: Array in [[MeshKit.column([[-0.05, 0.86, 0.86], [0.10, 0.84, 0.84], [0.14, 0.62, 0.62], [0.20, 0.52, 0.52], [0.70, 0.40, 0.40], [0.80, 0.50, 0.50], [0.86, 0.66, 0.66], [0.98, 0.68, 0.68], [1.0, 0.60, 0.60]], 8), stone, 0.0],
			[MeshKit.ring(0.69, 0.69, Vector2(0.035, 0.045), 32), trim, 0.92], [MeshKit.ring(0.52, 0.52, Vector2(0.05, 0.05), 28), trim, 0.20], [MeshKit.ring(0.34, 0.34, Vector2(0.03, 0.015), 28), trim, 1.0]]:
		var mi := MeshInstance3D.new()
		mi.mesh = e[0]
		mi.material_override = e[1]
		mi.position.y = e[2]
		b.add_child(mi)
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.62
	cyl.height = 1.0
	cs.shape = cyl
	cs.position.y = 0.5
	b.add_child(cs)
	b.set_meta("no_grab", true)
	var m := Medal.new(id_)
	m.name = "Medal"
	m.position.y = 1.62
	m.scale = Vector3.ONE * 0.95
	m.turning = 0.7
	b.add_child(m)
	var light := OmniLight3D.new()
	light.light_color = (METAL[id_][0] as Color).lerp(Color(1.0, 0.8, 0.5), 0.5)
	light.light_energy = 1.8
	light.omni_range = 4.5
	light.position = Vector3(0, 2.3, 0.9)
	b.add_child(light)
	var motes: CPUParticles3D = FoeKit.motes(Color(METAL[id_][0], 0.7), 14, 0.5, 0.05, 2.0)
	motes.gravity = Vector3(0, 0.12, 0)
	motes.emission_sphere_radius = 0.7
	motes.position.y = 1.5
	b.add_child(motes)
	motes.ready.connect(func() -> void: motes.emitting = true)
	var it := Interactable.new("Take the medallion", 2.3, func() -> void: pass)
	it.position = Vector3(0, 1.0, 0.8)
	b.add_child(it)
	var empty := func() -> void:
		it.enabled = false
		m.queue_free()
		motes.queue_free()
		light.light_energy = 0.7
	it.action = func() -> void:
		empty.call()
		give(id_, area)
	catch_up()
	if has(id_):
		empty.call()
	return it


# ------------------------------------------------------------------ what they look like (radius 1/2, y up)

static func _v(l: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in range(0, l.size(), 2):
		out.append(Vector2(l[i], l[i + 1]))
	return out


static func _oval(c: Vector2, rx: float, ry: float, n: int = 28, from: float = 0.0, to: float = TAU) -> PackedVector2Array:
	var out := PackedVector2Array()
	var whole: bool = is_equal_approx(to - from, TAU)
	for i in n + (0 if whole else 1):
		var a: float = lerpf(from, to, float(i) / n)
		out.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	return out


## A smooth line through these points.
static func _soft(p: PackedVector2Array, closed: bool, steps: int = 6) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n: int = p.size()
	for i in (n if closed else n - 1):
		var a: Vector2 = p[(i - 1 + n) % n] if closed or i > 0 else p[0]
		var b: Vector2 = p[i]
		var c: Vector2 = p[(i + 1) % n]
		var d: Vector2 = p[(i + 2) % n] if closed or i + 2 < n else p[n - 1]
		for k in steps:
			out.append(b.cubic_interpolate(c, a, d, float(k) / steps))
	if not closed:
		out.append(p[n - 1])
	return out


static func _flip(p: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for v in p:
		out.append(Vector2(-v.x, v.y))
	return out


static func outline(id_: String) -> PackedVector2Array:
	var out := PackedVector2Array()
	match id_:
		"sanctum":        # a sun: sixteen soft rays
			for i in 96:
				var a: float = TAU * i / 96.0
				out.append(Vector2(sin(a), cos(a)) * (0.445 + 0.055 * pow(absf(cos(a * 8.0)), 1.6)))
		"shrine":         # a water-lily, looked at from above
			for i in 96:
				var a: float = TAU * i / 96.0
				out.append(Vector2(sin(a), cos(a)) * (0.40 + 0.10 * pow(absf(cos(a * 4.0)), 0.7)))
		"forge":          # six sides, and a notch in the middle of each
			for i in 6:
				var a: float = TAU * i / 6.0
				var p := Vector2(sin(a), cos(a)) * 0.50
				var q := Vector2(sin(a + TAU / 6.0), cos(a + TAU / 6.0)) * 0.50
				var inn: Vector2 = -(p + q).normalized() * 0.045
				out.append_array(PackedVector2Array([p, p.lerp(q, 0.36), p.lerp(q, 0.42) + inn, p.lerp(q, 0.58) + inn, p.lerp(q, 0.64)]))
		"heartwood":      # a broad leaf
			out = _soft(_v([0.0, 0.55, 0.17, 0.40, 0.37, 0.20, 0.42, -0.06, 0.30, -0.32, 0.10, -0.45, 0.0, -0.56, -0.10, -0.45, -0.30, -0.32, -0.42, -0.06, -0.37, 0.20, -0.17, 0.40]), true)
		"keep":           # a shield
			out = _soft(_v([0.0, 0.46, 0.22, 0.42, 0.42, 0.46, 0.43, 0.12, 0.34, -0.20, 0.17, -0.42, 0.0, -0.53, -0.17, -0.42, -0.34, -0.20, -0.43, 0.12, -0.42, 0.46, -0.22, 0.42]), true)
		"aerie":          # a kite
			out = _soft(_v([0.0, 0.54, 0.13, 0.36, 0.30, 0.22, 0.45, 0.12, 0.30, -0.12, 0.13, -0.36, 0.0, -0.56, -0.13, -0.36, -0.30, -0.12, -0.45, 0.12, -0.30, 0.22, -0.13, 0.36]), true, 5)
		"understair":     # a bell
			out = _soft(_v([0.0, 0.52, 0.13, 0.46, 0.25, 0.30, 0.29, 0.05, 0.33, -0.18, 0.45, -0.34, 0.40, -0.42, 0.16, -0.43, 0.10, -0.52, 0.0, -0.55, -0.10, -0.52, -0.16, -0.43, -0.40, -0.42, -0.45, -0.34, -0.33, -0.18, -0.29, 0.05, -0.25, 0.30, -0.13, 0.46]), true)
		_:                # a plain round, that was once broken
			out = _oval(Vector2.ZERO, 0.49, 0.49, 72)
	return out


## The picture on it: ["fill", points, colour] and ["line", points, width, colour]. Colours are those of METAL.
static func picture(id_: String) -> Array:
	var out: Array = []
	match id_:
		"sanctum":
			var flame: PackedVector2Array = _soft(_v([0.02, 0.33, 0.11, 0.14, 0.13, -0.02, 0.08, -0.16, 0.0, -0.20, -0.08, -0.16, -0.12, -0.03, -0.07, 0.09, -0.03, 0.18]), true)
			out.append(["fill", flame, 3])
			out.append(["fill", _soft(_v([0.01, 0.13, 0.06, 0.0, 0.04, -0.12, 0.0, -0.15, -0.045, -0.11, -0.045, 0.0]), true), 2])
			for k in 4:
				var w: PackedVector2Array = _soft(_v([0.14, -0.17 + k * 0.05, 0.23 + 0.01 * k, -0.15 + k * 0.085, 0.33 - 0.015 * k, -0.06 + k * 0.105]), false)
				out.append(["line", w, 0.040, 2])
				out.append(["line", _flip(w), 0.040, 2])
			out.append(["line", _soft(_v([-0.17, -0.27, 0.0, -0.31, 0.17, -0.27]), false), 0.035, 2])
		"shrine":
			out.append(["fill", _soft(_v([0.0, 0.31, 0.07, 0.17, 0.115, 0.06, 0.07, -0.04, 0.0, -0.07, -0.07, -0.04, -0.115, 0.06, -0.07, 0.17]), true), 2])
			out.append(["fill", _oval(Vector2(-0.035, 0.05), 0.022, 0.045), 3])
			for k in 3:
				var w: float = 0.12 + 0.075 * k
				out.append(["line", _oval(Vector2(0, -0.16), w, w * 0.42, 22, PI + 0.25, TAU - 0.25), 0.030, 3 if k == 1 else 2])
		"forge":
			var turn := Transform2D(-0.62, Vector2(-0.02, -0.02))
			out.append(["fill", turn * _v([-0.032, -0.30, 0.032, -0.30, 0.026, 0.10, -0.026, 0.10]), 2])
			out.append(["fill", turn * _v([-0.17, 0.09, 0.13, 0.09, 0.20, 0.13, 0.20, 0.21, 0.13, 0.25, -0.17, 0.25]), 0])
			var star := PackedVector2Array()
			for i in 8:
				var a: float = TAU * i / 8.0
				star.append(Vector2(-0.19, -0.13) + Vector2(sin(a), cos(a)) * (0.12 if i % 2 == 0 else 0.038))
			out.append(["fill", star, 3])
			out.append(["line", _v([-0.27, -0.27, -0.06, -0.27]), 0.03, 2])
		"heartwood":
			out.append(["fill", _soft(_v([0.0, 0.24, 0.09, 0.13, 0.12, 0.0, 0.07, -0.11, 0.0, -0.13, -0.07, -0.11, -0.12, 0.0, -0.09, 0.13]), true), 3])
			for k in 4:
				var w: float = 0.27 - 0.025 * k
				out.append(["line", _oval(Vector2(0.012 * (k % 2), -0.03 - 0.05 * k), w, 0.12, 18, PI + 0.12, TAU - 0.12), 0.032, 2 if k % 2 == 0 else 0])
			out.append(["line", _soft(_v([0.0, 0.29, 0.015, 0.36, 0.0, 0.44]), false), 0.02, 0])
		"keep":
			out.append(["line", _v([-0.19, -0.22, -0.19, 0.12, -0.13, 0.23, 0.0, 0.28, 0.13, 0.23, 0.19, 0.12, 0.19, -0.22]), 0.050, 2])
			for k in 3:
				out.append(["line", _v([-0.095 + 0.095 * k, -0.22, -0.095 + 0.095 * k, 0.21 + (0.035 if k == 1 else 0.0)]), 0.020, 0])
			out.append(["line", _v([-0.17, -0.12, 0.17, -0.12]), 0.024, 0])
			for sx: float in [-1.0, 1.0]:
				var c := Vector2(sx * 0.085, 0.02)
				out.append(["fill", _oval(c, 0.045, 0.052, 18), 3])
				for f in 4:
					var a: float = PI * 0.5 + (f - 1.5) * 0.30 - sx * 0.10
					out.append(["line", PackedVector2Array([c + Vector2(cos(a), sin(a)) * 0.04, c + Vector2(cos(a), sin(a)) * 0.115]), 0.020, 3])
				out.append(["line", PackedVector2Array([c + Vector2(-sx * 0.03, 0.0), c + Vector2(-sx * 0.080, 0.035)]), 0.020, 3])
		"aerie":
			var bird: PackedVector2Array = _soft(_v([-0.24, 0.23, -0.10, 0.20, 0.0, 0.12, 0.10, 0.20, 0.24, 0.23, 0.12, 0.11, 0.035, 0.03, 0.06, -0.05, 0.0, -0.01, -0.06, -0.05, -0.035, 0.03, -0.12, 0.11]), true, 5)
			out.append(["fill", bird, 3])
			out.append(["fill", _soft(_v([-0.07, -0.33, 0.07, -0.33, 0.085, -0.22, 0.05, -0.17, -0.05, -0.17, -0.085, -0.22]), true), 2])
			for f in 4:
				var a: float = PI * 0.5 + (f - 1.5) * 0.34
				out.append(["line", PackedVector2Array([Vector2(0, -0.22) + Vector2(cos(a) * 0.06, sin(a) * 0.05), Vector2(0, -0.22) + Vector2(cos(a), sin(a)) * 0.155]), 0.030, 2])
			out.append(["line", _v([0.06, -0.26, 0.135, -0.19]), 0.030, 2])
		"understair":
			out.append(["fill", _soft(_v([-0.09, -0.27, 0.09, -0.27, 0.12, -0.18, 0.09, -0.06, 0.0, -0.03, -0.09, -0.06, -0.12, -0.18]), true), 3])
			out.append(["line", _v([-0.13, -0.29, 0.13, -0.29]), 0.035, 2])
			out.append(["line", _oval(Vector2(0, -0.04), 0.07, 0.08, 14, 0.0, PI), 0.024, 2])
			out.append(["fill", _soft(_v([0.02, 0.37, 0.10, 0.31, 0.12, 0.21, 0.06, 0.12, -0.03, 0.11, 0.03, 0.17, 0.05, 0.24, 0.04, 0.31]), true), 2])
			for s: Vector3 in [Vector3(-0.09, 0.28, 0.030), Vector3(-0.15, 0.13, 0.022), Vector3(-0.19, -0.02, 0.026), Vector3(0.18, 0.02, 0.026), Vector3(-0.05, 0.40, 0.016), Vector3(0.22, -0.15, 0.018), Vector3(-0.23, -0.18, 0.018)]:
				out.append(["fill", PackedVector2Array([Vector2(s.x, s.y + s.z), Vector2(s.x + s.z * 0.6, s.y), Vector2(s.x, s.y - s.z), Vector2(s.x - s.z * 0.6, s.y)]), 2])
		_:
			# one half of it is fire. The join runs down the middle, not at all straight, and is gold
			var seam: PackedVector2Array = _v([0.03, 0.44, -0.05, 0.29, 0.06, 0.13, -0.07, -0.02, 0.05, -0.17, -0.04, -0.30, 0.02, -0.44])
			var half: PackedVector2Array = seam.duplicate()
			half.append_array(_oval(Vector2.ZERO, 0.44, 0.44, 26, -PI * 0.5 + 0.10, PI * 0.5 - 0.10))
			out.append(["fill", half, 2])
			for k in 3:
				out.append(["line", _soft(_v([0.13 + 0.09 * k, -0.24 + 0.05 * k, 0.19 + 0.07 * k, -0.08, 0.12 + 0.09 * k, 0.06, 0.18 + 0.055 * k, 0.22 - 0.045 * k]), false), 0.030, 3])
			for k in 3:        # ...and the other half the same fire, when it has gone out
				out.append(["line", _flip(_soft(_v([0.13 + 0.09 * k, -0.24 + 0.05 * k, 0.19 + 0.07 * k, -0.08, 0.12 + 0.09 * k, 0.06, 0.18 + 0.055 * k, 0.22 - 0.045 * k]), false)), 0.026, 4])
			for q: Vector3 in [Vector3(-0.12, 0.33, 0.022), Vector3(-0.22, 0.31, 0.016), Vector3(-0.09, -0.33, 0.018), Vector3(-0.30, 0.24, 0.012)]:
				out.append(["fill", _oval(Vector2(q.x, q.y), q.z, q.z * 0.8, 10), 4])
			out.append(["line", seam, 0.034, 3])
	return out


## A thick plate of this outline, its front edge a little rounded off.
static func _plate(p: PackedVector2Array, z0: float, z1: float, soft: float) -> ArrayMesh:
	var tris: PackedInt32Array = Geometry2D.triangulate_polygon(p)
	var c := Vector2.ZERO
	for v in p:
		c += v / p.size()
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	var small := PackedVector2Array()
	for v in p:
		small.append(v - (v - c).normalized() * soft)
	for v in small:
		verts.append(Vector3(v.x, v.y, z1))
		uvs.append(v)
	for i in range(0, tris.size(), 3):
		Chest._tri(idx, verts, tris[i], tris[i + 1], tris[i + 2], Vector3.BACK)
	var n: int = p.size()
	for row: Array in [[small, z1, p, z1 - soft], [p, z1 - soft, p, z0]]:
		for i in n:
			var j: int = (i + 1) % n
			var a: Vector2 = row[0][i]
			var b: Vector2 = row[0][j]
			var a2: Vector2 = row[2][i]
			var b2: Vector2 = row[2][j]
			var base: int = verts.size()
			for q: Vector3 in [Vector3(a.x, a.y, row[1]), Vector3(b.x, b.y, row[1]), Vector3(a2.x, a2.y, row[3]), Vector3(b2.x, b2.y, row[3])]:
				verts.append(q)
				uvs.append(Vector2(q.x, q.y))
			var edge: Vector2 = b2 - a2
			var out := Vector3(edge.y, -edge.x, 0.0).normalized()
			if out.dot(Vector3(a2.x - c.x, a2.y - c.y, 0)) < 0.0:
				out = -out
			Chest._tri(idx, verts, base, base + 1, base + 2, out + Vector3(0, 0, 0.3))
			Chest._tri(idx, verts, base + 1, base + 3, base + 2, out + Vector3(0, 0, 0.3))
	return MeshKit.build(verts, uvs, idx)


static func _parts(id_: String) -> Array:
	if _meshes.has(id_):
		return _meshes[id_]
	var cols: Array = METAL[id_]
	var mats: Array = []
	for k in cols.size():
		var c: Color = cols[k]
		var o := {"outline": 0.006 if k == 0 else 0.0, "rim": 0.5}
		if k != 1 and k != 4:
			o["spec"] = 0.9
			o["emission"] = c * (0.35 if k == 3 else 0.16)
		mats.append(Mats.toon(c, o))
	var out: Array = []
	var line: PackedVector2Array = outline(id_)
	out.append([_plate(line, -THICK * 0.5, THICK * 0.5, 0.012), mats[1]])
	var rim := PackedVector3Array()
	for v in line:
		rim.append(Vector3(v.x, v.y, 0))
	rim.append(rim[0])
	var fat: Array = []
	for i in rim.size():
		fat.append(Vector2(0.036, 0.050))
	out.append([MeshKit.tube(rim, fat, 8, Vector3.BACK, false, false), mats[0]])
	# a loop to hang it by
	var top := 0.0
	for v in line:
		if absf(v.x) < 0.06:
			top = maxf(top, v.y)
	var loop := PackedVector3Array()
	var thin: Array = []
	for i in 21:
		var a: float = TAU * i / 20.0
		loop.append(Vector3(sin(a) * 0.055, top + 0.075 + cos(a) * 0.055, 0))
		thin.append(0.018)
	out.append([MeshKit.tube(loop, thin, 7, Vector3.BACK, false, false), mats[0]])
	# the picture, on the one side and on the other
	var z := 0.0
	for e: Array in picture(id_):
		z += 0.0007                                        # (no two pieces of it in one plane)
		for back: bool in [false, true]:
			var mesh: ArrayMesh
			if e[0] == "fill":
				var p: PackedVector2Array = e[1]
				if Geometry2D.triangulate_polygon(p).is_empty():
					continue
				mesh = _plate(p, THICK * 0.4, THICK * 0.5 + 0.020 + z, 0.007)
			else:
				var pts := PackedVector3Array()
				var r: Array = []
				var l: PackedVector2Array = e[1]
				for i in l.size():
					pts.append(Vector3(l[i].x, l[i].y, THICK * 0.5 + 0.008 + z))
					r.append(Vector2(float(e[2]) * 0.5, 0.018))
				mesh = MeshKit.tube(pts, r, 7, Vector3.BACK)
			if back:
				mesh = _turned(mesh)
			out.append([mesh, mats[int(e[e.size() - 1])]])
	_meshes[id_] = out
	return out


static func _turned(m: ArrayMesh) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.append_from(m, 0, Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO))
	return st.commit()


# ------------------------------------------------------------------ on the map

## The medallion drawn flat, `r` its radius. Not hers yet: only the place for it.
static func draw(on: CanvasItem, c: Vector2, r: float, id_: String, got: bool) -> void:
	var k: float = r * 2.0
	var line := PackedVector2Array()
	for v in outline(id_):
		line.append(c + Vector2(v.x, -v.y) * k)
	var ring: PackedVector2Array = line.duplicate()
	ring.append(line[0])
	if not got:
		on.draw_colored_polygon(line, Color(0.0, 0.0, 0.0, 0.28))
		on.draw_polyline(ring, Color(0.62, 0.48, 0.30, 0.55), 1.2, true)
		return
	var cols: Array = METAL[id_]
	on.draw_colored_polygon(line, cols[1])
	for e: Array in picture(id_):
		var p := PackedVector2Array()
		for v: Vector2 in e[1]:
			p.append(c + Vector2(v.x, -v.y) * k)
		if e[0] == "fill":
			if not Geometry2D.triangulate_polygon(p).is_empty():
				on.draw_colored_polygon(p, cols[int(e[2])])
		else:
			on.draw_polyline(p, cols[int(e[3])], maxf(1.0, float(e[2]) * k), true)
	on.draw_polyline(ring, cols[0], maxf(1.6, k * 0.055), true)
