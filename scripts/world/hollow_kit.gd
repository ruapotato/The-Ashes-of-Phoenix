class_name HollowKit
extends BurntKeepKit
## What the Hollow is built from: ash. It keeps the working method of the dungeons before it (rooms are declared, then
## grown together) and grows rooms that somebody has remembered without understanding them. Each hangs in the dark
## round the great root like a wasps' nest of grey paper. A room that is put right gets its colours back, from the
## coal in the middle of it outwards, and from outside it can be seen to have a light in it.
## Also here, and only here:
##   Leaving    when she burns up and is born out of the egg, what she burned is still standing where she stood. It
##              weighs what she weighs, and it stays till she takes it back, or leaves another
##   FootPlate  two boot-marks. Somebody has to stand in them: herself, her leaving, or the dead. An egg has no feet
##   Coal       the cold coal in the middle of a memory, in a nest. Fire wakes it
##   Sigh       a crack where the dark breathes out: standing in it, she has her Second Breath back in a few seconds
##   Gale       a wind that has stopped. Hard as glass while it is still; fire wakes it, for a while
##   Curtain    grey web over a way that nobody has come by yet
##   standing water, which needs nothing to hold it up

const LOOK := {
	"root": {"dark": Color(0.10, 0.07, 0.05), "light": Color(0.42, 0.31, 0.21), "a": Color(0.36, 0.24, 0.14), "b": Color(0.62, 0.42, 0.22), "skin": 4,
		"f_dark": Color(0.10, 0.07, 0.05), "f_light": Color(0.34, 0.25, 0.17), "inlay": Color(0.26, 0.28, 0.14), "laid": 4, "lamp": Color(1.0, 0.80, 0.52), "c1": Color(0.6, 0.3, 0.1)},
	"ash": {"dark": Color(0.13, 0.13, 0.15), "light": Color(0.52, 0.52, 0.54), "a": Color(0.4, 0.4, 0.42), "b": Color(0.5, 0.5, 0.5), "skin": 0,
		"f_dark": Color(0.13, 0.13, 0.15), "f_light": Color(0.50, 0.50, 0.52), "inlay": Color(0.4, 0.4, 0.42), "laid": 0, "lamp": Color(0.72, 0.80, 1.0), "c1": Color(0.4, 0.4, 0.44)},
	"hall": {"dark": Color(0.26, 0.16, 0.13), "light": Color(0.82, 0.66, 0.50), "a": Color(0.66, 0.08, 0.06), "b": Color(1.0, 0.74, 0.24), "skin": 1,
		"f_dark": Color(0.24, 0.15, 0.12), "f_light": Color(0.70, 0.54, 0.40), "inlay": Color(0.60, 0.10, 0.07), "laid": 1, "lamp": Color(1.0, 0.66, 0.34), "c1": Color(0.70, 0.08, 0.06)},
	"cloak": {"dark": Color(0.12, 0.08, 0.12), "light": Color(0.44, 0.36, 0.44), "a": Color(0.30, 0.10, 0.18), "b": Color(0.44, 0.24, 0.34), "skin": 9,
		"f_dark": Color(0.12, 0.08, 0.08), "f_light": Color(0.46, 0.32, 0.26), "inlay": Color(0.4, 0.3, 0.3), "laid": 2, "lamp": Color(1.0, 0.82, 0.70), "c1": Color(0.4, 0.2, 0.3)},
	"shrine": {"dark": Color(0.05, 0.16, 0.22), "light": Color(0.80, 0.86, 0.80), "a": Color(0.06, 0.34, 0.48), "b": Color(0.24, 0.68, 0.70), "skin": 2,
		"f_dark": Color(0.08, 0.22, 0.28), "f_light": Color(0.52, 0.76, 0.74), "inlay": Color(0.90, 0.82, 0.56), "laid": 3, "lamp": Color(0.62, 0.96, 1.0), "c1": Color(0.10, 0.44, 0.60)},
	"forge": {"dark": Color(0.12, 0.05, 0.04), "light": Color(0.44, 0.28, 0.22), "a": Color(0.46, 0.13, 0.07), "b": Color(0.74, 0.32, 0.16), "skin": 3,
		"f_dark": Color(0.10, 0.07, 0.07), "f_light": Color(0.38, 0.28, 0.25), "inlay": Color(0.6, 0.3, 0.1), "laid": 0, "lamp": Color(1.0, 0.50, 0.20), "c1": Color(0.7, 0.26, 0.10)},
	"nest": {"dark": Color(0.16, 0.10, 0.05), "light": Color(0.70, 0.50, 0.28), "a": Color(0.38, 0.40, 0.16), "b": Color(0.92, 0.70, 0.30), "skin": 4,
		"f_dark": Color(0.22, 0.14, 0.07), "f_light": Color(0.82, 0.62, 0.34), "inlay": Color(0.96, 0.82, 0.46), "laid": 6, "lamp": Color(1.0, 0.86, 0.50), "c1": Color(0.40, 0.50, 0.18)},
	"gate": {"dark": Color(0.15, 0.17, 0.22), "light": Color(0.56, 0.60, 0.68), "a": Color(0.16, 0.24, 0.50), "b": Color(0.82, 0.68, 0.34), "skin": 5,
		"f_dark": Color(0.17, 0.18, 0.22), "f_light": Color(0.54, 0.56, 0.60), "inlay": Color(0.6, 0.6, 0.6), "laid": 0, "lamp": Color(1.0, 0.78, 0.50), "c1": Color(0.16, 0.24, 0.56)},
	"gallery": {"dark": Color(0.14, 0.12, 0.13), "light": Color(0.50, 0.47, 0.47), "a": Color(0.36, 0.34, 0.36), "b": Color(0.5, 0.48, 0.46), "skin": 1,
		"f_dark": Color(0.13, 0.12, 0.13), "f_light": Color(0.48, 0.46, 0.46), "inlay": Color(0.24, 0.23, 0.25), "laid": 1, "lamp": Color(1.0, 0.86, 0.66), "c1": Color(0.5, 0.45, 0.4)},
	"mirror": {"dark": Color(0.05, 0.055, 0.07), "light": Color(0.36, 0.38, 0.43), "a": Color(0.3, 0.3, 0.36), "b": Color(0.5, 0.5, 0.6), "skin": 0,
		"f_dark": Color(0.01, 0.012, 0.018), "f_light": Color(0.12, 0.13, 0.16), "inlay": Color(0.3, 0.3, 0.36), "laid": 5, "lamp": Color(0.80, 0.88, 1.0), "c1": Color(0.3, 0.3, 0.4)},
	"aerie": {"dark": Color(0.40, 0.15, 0.09), "light": Color(0.94, 0.66, 0.42), "a": Color(0.96, 0.84, 0.62), "b": Color(0.14, 0.46, 0.66), "skin": 6,
		"f_dark": Color(0.36, 0.16, 0.10), "f_light": Color(0.88, 0.62, 0.42), "inlay": Color(0.96, 0.86, 0.66), "laid": 4, "lamp": Color(0.86, 0.94, 1.0), "c1": Color(0.92, 0.56, 0.20)},
	"stair": {"dark": Color(0.10, 0.08, 0.16), "light": Color(0.46, 0.42, 0.56), "a": Color(0.3, 0.2, 0.4), "b": Color(0.96, 0.76, 0.40), "skin": 7,
		"f_dark": Color(0.12, 0.10, 0.18), "f_light": Color(0.46, 0.42, 0.54), "inlay": Color(0.80, 0.62, 0.36), "laid": 3, "lamp": Color(1.0, 0.78, 0.42), "c1": Color(0.24, 0.20, 0.44)},
	"village": {"dark": Color(0.30, 0.20, 0.13), "light": Color(0.94, 0.86, 0.70), "a": Color(0.40, 0.25, 0.15), "b": Color(0.80, 0.62, 0.30), "skin": 0,
		"f_dark": Color(0.16, 0.24, 0.08), "f_light": Color(0.44, 0.54, 0.22), "inlay": Color(0.66, 0.50, 0.34), "laid": 4, "lamp": Color(1.0, 0.86, 0.62), "c1": Color(0.86, 0.36, 0.12)},
	"home": {"dark": Color(0.30, 0.20, 0.13), "light": Color(0.95, 0.84, 0.68), "a": Color(0.40, 0.25, 0.15), "b": Color(0.80, 0.62, 0.30), "skin": 8,
		"f_dark": Color(0.26, 0.15, 0.08), "f_light": Color(0.66, 0.46, 0.28), "inlay": Color(0.6, 0.5, 0.4), "laid": 2, "lamp": Color(1.0, 0.78, 0.48), "c1": Color(0.85, 0.36, 0.12)},
}
## The seven memories, in the order she made them. Each has a coal to be lit.
const SEVEN: Array[String] = ["hall", "shrine", "forge", "nest", "gate", "aerie", "stair"]
const ROBES: Array[Color] = [Color(0.72, 0.10, 0.10), Color(0.20, 0.45, 0.60), Color(0.42, 0.26, 0.16), Color(0.26, 0.46, 0.26), Color(0.52, 0.55, 0.62), Color(0.94, 0.72, 0.38), Color(0.22, 0.24, 0.42)]
const EYE := Vector2(0, -58)                 # the middle of the dark, and of everything
const GREY := Color(0.62, 0.70, 0.86)

signal took_back

var leaving: Leaving = null
var coals: Dictionary = {}                   # wing -> Coal
var waters: Array[Dictionary] = []           # {poly, top, bottom, flow, on, node}
var plates: Array[FootPlate] = []
var sighs: Array[Vector3] = []
var burns := 0                               # how often she has left something of herself in here (for tests)
var _tints: Dictionary = {}                  # wing -> [materials whose colour comes back]
var _lamps_of: Dictionary = {}               # wing -> [[light, its colour, its strength]]
var _void: Node3D                            # what is seen from the ledges: the shells, the root
var _shell_mats: Dictionary = {}             # wing -> [materials]
var _stood := Vector3.INF                    # where she was before she burned
var _stood_yaw := 0.0
var _heard: EmberPlayer
var _level_air := -99.0


# ====================================================================== what is only found here

## Herself, in ash, where she burned.
class Leaving extends Node3D:
	var it: Interactable
	var going := false
	var mesh: MeshInstance3D
	static var shape: ArrayMesh
	static var ash: ShaderMaterial

	func _init(take: Callable) -> void:
		add_to_group("leaving")
		mesh = MeshInstance3D.new()
		mesh.mesh = HollowKit.her_shape()
		mesh.material_override = HollowKit.ash_mat("her", 9.0, 0.10)
		add_child(mesh)
		mesh.set_instance_shader_parameter("hold", 0.0)
		mesh.set_instance_shader_parameter("warm", 1.0)
		it = Interactable.new("Take it back", 1.9, take)
		it.position.y = 1.0
		add_child(it)
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.62, 0.32)
		l.light_energy = 0.7
		l.omni_range = 3.4
		l.position = Vector3(0, 1.1, 0.5)
		add_child(l)

	func _ready() -> void:
		create_tween().tween_method(func(k: float) -> void: mesh.set_instance_shader_parameter("hold", k), 0.35, 1.0, 0.7)

	## Gone: into her (back = true), or only gone.
	func go(to: Vector3, back: bool) -> void:
		if going:
			return
		going = true
		remove_from_group("leaving")
		it.enabled = false
		var tw := create_tween()
		tw.tween_method(func(k: float) -> void: mesh.set_instance_shader_parameter("hold", k), 1.0, 0.0, 0.8)
		if back:
			tw.parallel().tween_property(self, "global_position", to, 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_callback(queue_free)


## Two boot-marks in a round stone.
class FootPlate extends Node3D:
	signal changed(down: bool)
	var down := false
	var radius: float
	var by := ""                    # "her", "leaving", "dead", "other"
	var other: Node3D = null        # somebody else whose feet count here
	var _dish: Node3D
	var _marks: ShaderMaterial

	func _init(p_radius: float, mat: Material) -> void:
		radius = p_radius
		add_to_group("foot_plate")
		_dish = Node3D.new()
		add_child(_dish)
		WorldProps.part(_dish, MeshKit.column([[0.0, radius * 1.02, radius * 1.02], [0.09, radius, radius], [0.10, radius * 0.86, radius * 0.86], [0.085, radius * 0.82, radius * 0.82], [0.085, 0.01, 0.01]], 26), mat)
		_marks = Mats.toon(Color(0.10, 0.10, 0.12), {"outline": 0.0, "rim": 0.0, "emission": Color(0.02, 0.02, 0.03)})
		for sx: float in [-1.0, 1.0]:
			var foot := Node3D.new()
			foot.position = Vector3(sx * 0.16, 0.088, 0.02)
			foot.rotation.y = sx * 0.14
			_dish.add_child(foot)
			WorldProps.part(foot, WorldProps.ball(), _marks, Vector3(0, 0, 0.09), Vector3(0.095, 0.012, 0.16))
			WorldProps.part(foot, WorldProps.ball(), _marks, Vector3(0, 0, -0.15), Vector3(0.075, 0.012, 0.085))
		for k in 10:
			var a: float = TAU * k / 10.0
			WorldProps.part(_dish, WorldProps.ball(), _marks, Vector3(cos(a), 0, sin(a)) * radius * 0.92 + Vector3(0, 0.095, 0), Vector3(0.035, 0.014, 0.035))

	func feels(n: Node3D) -> bool:
		var d: Vector3 = n.global_position - global_position
		return Vector2(d.x, d.z).length() < radius and d.y > -0.4 and d.y < 0.5

	func _physics_process(_delta: float) -> void:
		var who := ""
		for l in get_tree().get_nodes_in_group("leaving"):
			if feels(l as Node3D):
				who = "leaving"
		if who == "":
			for r in get_tree().get_nodes_in_group("raised"):
				if (r as Raised).is_on_floor() and feels(r as Node3D):
					who = "dead"
		if who == "" and other != null and is_instance_valid(other) and feels(other):
			who = "other"
		if who == "":
			var p := get_tree().get_first_node_in_group("player") as EmberPlayer
			if p != null and p._ash <= 0.0 and not p.hatching and p.is_on_floor() and feels(p):
				who = "her"
		by = who
		if (who != "") == down:
			return
		down = who != ""
		Sfx.play("stone", -10.0, 1.4 if down else 1.15)
		_marks.set_shader_parameter("emission", Color(2.0, 0.85, 0.18) if down else Color(0.02, 0.02, 0.03))
		create_tween().tween_property(_dish, "position:y", -0.06 if down else 0.0, 0.15)
		changed.emit(down)


## A coal gone cold in the middle of a memory. A bolt, a burst or a hatching wakes it, and then it stays awake.
class Coal extends StaticBody3D:
	signal kindled
	var lit := false
	var _coal: MeshInstance3D
	var _cold: Material
	var _hot: Material
	var _light: OmniLight3D
	var _flames: Node3D
	var _t := 0.0

	func _init(stand: Material, straw: Material, nest_mesh: Mesh, egg_mesh: Mesh) -> void:
		add_to_group("flare_target")
		_part(MeshKit.tube(PackedVector3Array([Vector3(0, 0, 0), Vector3(0.05, 0.4, 0.02), Vector3(-0.04, 0.8, 0), Vector3(0, 1.0, 0)]), [0.34, 0.17, 0.15, 0.34], 9), stand, Vector3.ZERO)
		for k in 5:
			var a: float = TAU * k / 5.0
			_part(MeshKit.tube(PackedVector3Array([Vector3(cos(a) * 0.12, 0.78, sin(a) * 0.12), Vector3(cos(a) * 0.40, 0.98, sin(a) * 0.40), Vector3(cos(a) * 0.52, 1.22, sin(a) * 0.52), Vector3(cos(a) * 0.40, 1.42, sin(a) * 0.40)]), [0.075, 0.06, 0.045, 0.02], 7), stand, Vector3.ZERO)
		_part(nest_mesh, straw, Vector3(0, 1.0, 0)).scale = Vector3.ONE * 0.44
		_cold = Mats.toon(Color(0.20, 0.205, 0.23), {"outline": 0.010, "grain": 0.5, "grain_scale": 9.0, "rim": 0.5, "rim_color": Color(0.7, 0.8, 1.0)})
		_hot = Mats.toon(Color(1.0, 0.56, 0.18), {"emission": Color(2.2, 0.85, 0.16), "outline": 0.0, "grain": 0.5, "grain_scale": 9.0})
		_coal = _part(egg_mesh, _cold, Vector3(0, 1.04, 0))
		_coal.scale = Vector3.ONE * 0.44
		_flames = Node3D.new()
		_flames.position.y = 1.26
		_flames.visible = false
		add_child(_flames)
		var fm := Mats.flame(Color(1.0, 0.28, 0.03), Color(1.0, 0.86, 0.34), 1.9, 0.0)
		for k in 6:
			var a: float = TAU * k / 6.0
			var tall: float = 0.62 + 0.26 * float(k % 3)
			var f := MeshInstance3D.new()
			f.mesh = MeshKit.tube(MeshKit.bezier(Vector3.ZERO, Vector3(0.12, tall * 0.35, 0.03), Vector3(-0.09, tall * 0.7, 0), Vector3(0.05, tall, 0.02), 8), MeshKit.taper(9, Vector2(0.10, 0.07), Vector2(0.13, 0.09), 0.3), 8)
			f.material_override = fm
			f.position = Vector3(cos(a) * 0.13, 0, sin(a) * 0.13)
			f.rotation.y = a * 1.7
			f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_flames.add_child(f)
		_light = OmniLight3D.new()
		_light.light_color = Color(1.0, 0.64, 0.30)
		_light.light_energy = 0.0
		_light.omni_range = 11.0
		_light.position.y = 2.1
		add_child(_light)
		WorldProps.cyl(self, 0.42, 1.5)

	func _part(m: Mesh, mat: Material, pos: Vector3) -> MeshInstance3D:
		return WorldProps.part(self, m, mat, pos)

	func on_flare(at: Vector3) -> void:
		if lit or at.distance_to(global_position + Vector3(0, 1.0, 0)) > 2.1:
			return
		wake(false)
		kindled.emit()

	func wake(quietly: bool) -> void:
		lit = true
		_coal.material_override = _hot
		_flames.visible = true
		if not quietly:
			Sfx.play("flame", -2.0, 0.9)
			Sfx.play("bell", -9.0, 0.8)

	func _process(delta: float) -> void:
		if not lit:
			return
		_t += delta
		_light.light_energy = minf(2.8, _light.light_energy + delta * 2.0) + sin(_t * 8.0) * 0.12
		for k in _flames.get_child_count():
			var f := _flames.get_child(k) as Node3D
			f.scale.y = 1.0 + 0.16 * sin(_t * (7.0 + k) + k * 2.0)
			f.rotation.z = 0.08 * sin(_t * (4.0 + k) + k)


## A wind that stopped. It runs from a to b. While it is still it can be stood on (or bumped into); awake, it is Wind.
class Gale extends Node3D:
	signal woke
	signal stopped
	var a: Vector3
	var b: Vector3
	var wide: float
	var speed: float
	var awake := false
	var for_good := false
	var left := 0.0
	var _mat_: ShaderMaterial
	var _body: StaticBody3D
	var _wind: Wind
	var _k := 0.0

	func _init(p_a: Vector3, p_b: Vector3, p_wide: float, p_speed: float, ribbon: Color) -> void:
		a = p_a
		b = p_b
		wide = p_wide
		speed = p_speed
		_mat_ = ShaderMaterial.new()
		_mat_.shader = load("res://shaders/hollow_gale.gdshader")
		_mat_.set_shader_parameter("ribbon", ribbon)
		var d: Vector3 = b - a
		var n: int = maxi(8, int(d.length() / 0.7))
		_body = StaticBody3D.new()
		add_child(_body)
		var up: bool = absf(d.normalized().y) > 0.8
		for s in (3 if up else 2):
			var pts := PackedVector3Array()
			var rad: Array = []
			for i in n + 1:
				var u: float = float(i) / n
				var c: Vector3 = a.lerp(b, u)
				var sw: float = u * 5.0 + s * 2.1
				var side: Vector3 = d.normalized().cross(Vector3.UP if not up else Vector3.RIGHT).normalized()
				var o: Vector3 = (side * cos(sw) + (d.normalized().cross(side)) * sin(sw)) * (0.16 if up else 0.05) * wide
				pts.append(c + (o if up else side * sin(sw) * 0.10 * wide - Vector3(0, 0.02 + 0.09 * s, 0)))
				var taper: float = 1.0 - 0.35 * pow(absf(u * 2.0 - 1.0), 6.0)
				rad.append((Vector2(wide * 0.34, wide * 0.34) if up else Vector2(0.12, wide * 0.5)) * taper * (1.0 - 0.14 * s))
			var mi := WorldProps.part(_body, MeshKit.tube(pts, rad, 20, Vector3.UP if not up else Vector3.RIGHT), _mat_)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.set_meta("nobake", true)
		if up:
			WorldProps.cyl(_body, wide * 0.42, d.length(), a)
		else:
			var cs := WorldProps.collider(_body, Vector3(wide * 0.92, 0.24, d.length()), (a + b) * 0.5 - Vector3(0, 0.12, 0))
			cs.basis = Basis.looking_at(d.normalized(), Vector3.UP)
		var size := Vector3(wide, d.length() + 2.4, wide) if up else Vector3(wide * 1.1, 4.2, d.length())
		_wind = Wind.new(size, Vector3(0, speed, 0) if up else Vector3(0, 1.2, -speed))
		_wind.position = (a + b) * 0.5 + (Vector3(0, 0.6, 0) if up else Vector3(0, 0.9, 0))
		if not up:
			_wind.basis = Basis.looking_at(d.normalized(), Vector3.UP)
		_wind.on = false
		_wind.strength = 0.0
		add_child(_wind)

	func wake(seconds: float) -> void:
		left = maxf(left, seconds)
		if awake:
			return
		awake = true
		_body.collision_layer = 0
		_wind.on = true
		Sfx.play("swing", -2.0, 0.35)
		woke.emit()

	func _physics_process(delta: float) -> void:
		_k = move_toward(_k, 1.0 if awake else 0.0, delta * 1.6)
		_mat_.set_shader_parameter("awake", _k)
		if not awake or for_good or GameState.message_text != "":
			return
		left -= delta
		if left <= 0.0:
			awake = false
			_wind.on = false
			_body.collision_layer = 1
			Sfx.play("block", -8.0, 0.55)
			stopped.emit()


## What a stopped wind is tied by: a knot of ribbon on a pole. Fire undoes it, for a while.
class Knot extends StaticBody3D:
	signal undone
	var _cd := 0.0
	var _ball: Node3D
	var _t := 0.0

	func _init(c: Color, pole: Material) -> void:
		add_to_group("flare_target")
		WorldProps.part(self, MeshKit.tube(PackedVector3Array([Vector3.ZERO, Vector3(0.03, 0.8, 0), Vector3(-0.02, 1.9, 0)]), [0.10, 0.06, 0.04], 7), pole)
		_ball = Node3D.new()
		_ball.position.y = 1.25
		add_child(_ball)
		var m := Mats.toon(c, {"color2": c.lightened(0.4), "gradient": 1.0, "outline": 0.012, "emission": c * 0.35, "double_sided": true})
		for k in 5:
			var r := WorldProps.part(_ball, MeshKit.ring(0.30, 0.30, Vector2(0.03, 0.10), 20, 6), m)
			r.rotation = Vector3(k * 0.7, k * 1.3, k * 0.4)
		for k in 4:
			var a: float = k * 1.6
			WorldProps.part(_ball, MeshKit.tube(PackedVector3Array([Vector3.ZERO, Vector3(cos(a) * 0.4, 0.06, sin(a) * 0.4), Vector3(cos(a) * 0.8, -0.12 - 0.05 * k, sin(a) * 0.8), Vector3(cos(a) * 1.15, 0.02, sin(a) * 1.15)]), [Vector2(0.015, 0.05), Vector2(0.012, 0.07), Vector2(0.012, 0.07), Vector2(0.01, 0.02)], 6, Vector3.UP), m)
		WorldProps.cyl(self, 0.60, 1.9)

	func on_flare(at: Vector3) -> void:
		if _cd <= 0.0 and at.distance_to(global_position + Vector3(0, 1.1, 0)) < 2.6:
			_cd = 0.6
			Sfx.play("flame", -5.0, 1.3)
			undone.emit()

	func _process(delta: float) -> void:
		_t += delta
		_cd = maxf(0.0, _cd - delta)
		_ball.rotation.y += delta * (6.0 if _cd > 0.0 else 0.0)


# ====================================================================== her shape, and other people's

## Ember as she stands when nobody is looking at her, in one piece.
static func her_shape() -> ArrayMesh:
	if Leaving.shape == null:
		var m := EmberModel.new()
		m.sword.visible = false
		m.shield.visible = false
		m.set_grip(false, false)
		for i in 40:
			m.animate(1.0 / 60.0, 0.0)
		m.flick.visible = false
		Leaving.shape = one_mesh(m)
		m.free()
	return Leaving.shape


static func one_mesh(n: Node3D) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_gather_into(n, Transform3D.IDENTITY, st)
	return st.commit()


static func _gather_into(n: Node, xf: Transform3D, st: SurfaceTool) -> void:
	for c in n.get_children():
		if not c is Node3D or (c as Node3D).top_level or not (c as Node3D).visible or c is CPUParticles3D or c is Light3D:
			continue
		var x: Transform3D = xf * (c as Node3D).transform
		if absf(x.basis.determinant()) < 1e-9:
			continue
		if c is MeshInstance3D and (c as MeshInstance3D).mesh != null:
			for s in (c as MeshInstance3D).mesh.get_surface_count():
				WorldProps.append(st, (c as MeshInstance3D).mesh, s, x)
		_gather_into(c, x, st)


static var _ash_mats: Dictionary = {}


static func ash_mat(id: String, scale_: float = 7.0, feet: float = 0.0, pale: Color = Color(0.60, 0.605, 0.63), dark: Color = Color(0.17, 0.175, 0.20)) -> ShaderMaterial:
	if not _ash_mats.has(id):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/hollow_ash.gdshader")
		m.set_shader_parameter("scale_", scale_)
		m.set_shader_parameter("feet", feet)
		m.set_shader_parameter("pale", pale)
		m.set_shader_parameter("dark", dark)
		_ash_mats[id] = m
	return _ash_mats[id]


## Turns something that is already made to ash.
static func make_ash(n: Node, mat: Material) -> void:
	for c in n.get_children():
		if c is MeshInstance3D:
			(c as MeshInstance3D).material_override = mat
		if c is Light3D:
			(c as Light3D).light_color = GREY
			(c as Light3D).light_energy *= 0.6
		make_ash(c, mat)


## Somebody from the village, as they look from under the floor. See KeepEcho.shape for `look`.
func grey_person(pos: Vector3, yaw: float, look: Dictionary, line: String, prompt: String = "Listen") -> Interactable:
	var n := StaticBody3D.new()
	n.position = pos
	n.rotation.y = yaw
	_root.add_child(n)
	var mi := _part(n, KeepEcho.shape(look), ash_mat("folk", 6.0, 0.16), Vector3.ZERO, Vector3.ONE * float(look.get("scale", 1.0)))
	mi.set_instance_shader_parameter("warm", 0.0)
	WorldProps.cyl(n, 0.34, 1.6)
	if line == "":
		return null
	var it := Interactable.new(prompt, 2.3, func() -> void: tell(line))
	it.position = Vector3(0, 1.0, 0)
	n.add_child(it)
	return it


# ====================================================================== materials

func _set_up() -> void:
	hide_seam = true
	setup(808, Color(0.42, 0.42, 0.44), Color(0.24, 0.24, 0.27), Color(0.46, 0.46, 0.49))
	_gold = _tint_for("ash", "gilt", Color(0.62, 0.60, 0.56), {"spec": 0.5, "pale": 0.9})
	_flame_mat = Mats.flame(Color(1.0, 0.30, 0.05), Color(1.0, 0.85, 0.36), 1.9, 0.0)


func _tint_for(wing: String, id: String, c: Color, opts: Dictionary = {}) -> ShaderMaterial:
	return _mat("t_%s_%s" % [id, wing], func() -> ShaderMaterial:
		var m := ShaderMaterial.new()
		m.shader = _thing_shader(bool(opts.get("double_sided", false)))
		m.set_shader_parameter("albedo", c)
		m.set_shader_parameter("albedo2", opts.get("color2", c))
		for k: String in ["emission", "spec", "grain", "grain_scale", "pale"]:
			if opts.has(k):
				m.set_shader_parameter(k, opts[k])
		var w: float = float(opts.get("outline", 0.011))
		if w > 0.0:
			var o := ShaderMaterial.new()
			o.shader = load("res://shaders/outline.gdshader")
			o.set_shader_parameter("width", w)
			o.set_shader_parameter("color", Color(0.055, 0.05, 0.06))
			m.next_pass = o
		_enrol(wing, m)
		return m)


static var _thing2: Shader


static func _thing_shader(two: bool) -> Shader:
	var base: Shader = load("res://shaders/hollow_thing.gdshader")
	if not two:
		return base
	if _thing2 == null:
		_thing2 = Shader.new()
		_thing2.code = base.code.replace("//RENDER_MODE", "render_mode cull_disabled;")
	return _thing2


## A material whose colour comes back with its wing's.
func _enrol(wing: String, m: ShaderMaterial) -> void:
	if not _tints.has(wing):
		_tints[wing] = []
	(_tints[wing] as Array).append(m)
	if wing == "root":
		m.set_shader_parameter("spread", 400.0)


func tint(id: String, c: Color, opts: Dictionary = {}) -> ShaderMaterial:
	return _tint_for(_wing(), id, c, opts)


func bark(wing: String) -> ShaderMaterial:
	return _mat("hwall_" + wing, func() -> ShaderMaterial:
		var m := _wall_mat(wing)
		_enrol(wing, m)
		return m)


func _wall_mat(wing: String) -> ShaderMaterial:
	var w: Dictionary = LOOK[wing]
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/hollow_wall.gdshader")
	for e: Array in [["dark_", "dark"], ["light_", "light"], ["skin_a", "a"], ["skin_b", "b"], ["skin", "skin"]]:
		m.set_shader_parameter(e[0], w[e[1]])
	return m


static var _out_shader: Shader


func coat(wing: String) -> ShaderMaterial:
	if _out_shader == null:
		_out_shader = Shader.new()
		_out_shader.code = (load("res://shaders/hollow_wall.gdshader") as Shader).code.replace("//RENDER_MODE", "render_mode cull_front;")
	var m := ShaderMaterial.new()
	m.shader = _out_shader
	m.set_shader_parameter("out_", -1.0)
	if not _shell_mats.has(wing):
		_shell_mats[wing] = []
	(_shell_mats[wing] as Array).append(m)
	return m


func rings(wing: String, heart: Vector2, _width: float = 0.42) -> ShaderMaterial:
	var w: Dictionary = LOOK[wing]
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/hollow_floor.gdshader")
	for e: Array in [["dark", "f_dark"], ["light_", "f_light"], ["inlay", "inlay"], ["laid", "laid"]]:
		m.set_shader_parameter(e[0], w[e[1]])
	m.set_shader_parameter("heart", heart)
	_enrol(wing, m)
	return m


## Seen from below, every floor of it is only ash-caked stone.
func underside(_floor: Material) -> Material:
	var w: Dictionary = LOOK["ash"]
	return _mat("under_ash", func() -> ShaderMaterial:
		var u := ShaderMaterial.new()
		u.shader = load("res://shaders/underside.gdshader")
		u.set_shader_parameter("col_lo", w["dark"])
		u.set_shader_parameter("col_hi", w["light"])
		u.set_shader_parameter("how", 3)
		return u)


func wood(wing: String = "ash") -> ShaderMaterial:
	var w: Dictionary = LOOK[wing]
	return _tint_for(wing, "cut", (w["light"] as Color).lerp(w["dark"], 0.35), {"color2": (w["light"] as Color).lerp(w["dark"], 0.08), "grain_scale": 3.2, "pale": 0.55})


func stone(wing: String) -> ShaderMaterial:
	return wood(wing)


func oak() -> ShaderMaterial:
	return tint("oak", Color(0.40, 0.24, 0.14), {"color2": Color(0.56, 0.36, 0.21), "pale": 0.35, "grain": 0.45, "grain_scale": 5.0})


func char_wood() -> ShaderMaterial:
	return tint("char", Color(0.10, 0.075, 0.075), {"color2": Color(0.20, 0.15, 0.13), "pale": 0.05, "grain": 0.6, "grain_scale": 5.0})


func iron() -> ShaderMaterial:
	return tint("iron", Color(0.22, 0.21, 0.24), {"pale": 0.10, "spec": 0.35, "grain": 0.25, "grain_scale": 6.0})


func steel() -> ShaderMaterial:
	return tint("steel", Color(0.40, 0.44, 0.52), {"color2": Color(0.62, 0.67, 0.76), "pale": 0.8, "spec": 0.7, "grain": 0.1})


func brass() -> ShaderMaterial:
	return tint("brass", Color(0.70, 0.44, 0.14), {"color2": Color(0.96, 0.72, 0.30), "pale": 0.7, "spec": 0.9, "grain": 0.1, "emission": Color(0.06, 0.03, 0.0)})


func sign_wood() -> ShaderMaterial:
	return tint("parch", Color(0.84, 0.74, 0.54), {"pale": 0.95, "grain_scale": 6.0})


func straw() -> ShaderMaterial:
	return tint("straw", Color(0.66, 0.48, 0.26), {"color2": Color(0.44, 0.30, 0.16), "pale": 0.4, "grain": 0.5, "grain_scale": 8.0})


func paint(id: String, c: Color, opts: Dictionary = {}) -> ShaderMaterial:
	return tint("p" + id, c, opts)


func painted(id: String = "", opts: Dictionary = {}) -> ShaderMaterial:
	var o: Dictionary = {"outline": 0.0, "double_sided": true, "grain": 0.28, "grain_scale": 5.0, "pale": 0.35}
	o.merge(opts, true)
	return tint("painted" + id, Color.WHITE, o)


## Lights in here are cold until the room they are in is put right.
func _light(pos: Vector3, c: Color, energy: float, reach: float, parent: Node3D = null) -> OmniLight3D:
	var l: OmniLight3D = super(pos, c, energy, reach, parent)
	var w: String = _wing()
	if not _lamps_of.has(w):
		_lamps_of[w] = []
	(_lamps_of[w] as Array).append([l, c, energy])
	if w != "root":
		l.light_color = GREY.lerp(c, 0.12)
		l.light_energy = energy * 0.80
	return l


func _wing() -> String:
	for r in room_list:
		if r.node == _root:
			return r.wing
	return "ash"


# ====================================================================== putting a room right

func right(wing: String) -> bool:
	return done("m_" + wing)


func coals_lit() -> int:
	var n := 0
	for w in SEVEN:
		if right(w):
			n += 1
	return n


## The colours come back, from `at` outwards.
func put_right(wing: String, at: Vector3, at_once: bool = false) -> void:
	mark("m_" + wing)
	for m: ShaderMaterial in _tints.get(wing, []):
		m.set_shader_parameter("heart_at", at)
		if at_once:
			m.set_shader_parameter("spread", 400.0)
	if at_once:
		_lamps_warm(wing, 1.0)
		_shell_glow(wing, 1.0)
	else:
		var tw := create_tween()
		tw.tween_method(func(k: float) -> void:
			for m: ShaderMaterial in _tints.get(wing, []):
				m.set_shader_parameter("spread", k), 0.0, 48.0, 5.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		tw.parallel().tween_method(func(k: float) -> void:
			_lamps_warm(wing, k)
			_shell_glow(wing, k), 0.0, 1.0, 3.5)
		tw.tween_callback(func() -> void:
			for m: ShaderMaterial in _tints.get(wing, []):
				m.set_shader_parameter("spread", 400.0))
	_on_right(wing, at_once)


func _on_right(_wing_: String, _at_once: bool) -> void:
	pass


func _lamps_warm(wing: String, k: float) -> void:
	for e: Array in _lamps_of.get(wing, []):
		var l: OmniLight3D = e[0]
		if is_instance_valid(l):
			l.light_color = GREY.lerp(e[1], lerpf(0.12, 1.0, k))
			l.light_energy = float(e[2]) * lerpf(0.80, 1.05, k)


func _shell_glow(wing: String, k: float) -> void:
	for m: ShaderMaterial in _shell_mats.get(wing, []):
		m.set_shader_parameter("glow", k)


## The coal of a memory, standing at `pos` in the current room.
func coal(wing: String, pos: Vector3, said: String = "") -> Coal:
	var e := egg_shape(self, Vector3.ZERO, 1.0, soot_mat())       # (only for its mesh)
	var egg_m: Mesh = e.mesh
	e.free()
	var c := Coal.new(char_wood(), straw(), _nest_mesh(), egg_m)
	c.position = pos
	_root.add_child(c)
	coals[wing] = c
	c.kindled.connect(func() -> void:
		put_right(wing, pos + Vector3(0, 1.0, 0))
		if said != "":
			get_tree().create_timer(3.4).timeout.connect(func() -> void:
				if is_inside_tree():
					tell(said)))
	var it := Interactable.new("Look at the coal", 1.7, func() -> void:
		if c.lit:
			tell("The coal is burning. It gives off a lot of warmth for something so small.")
		else:
			tell("A cold coal is lying in a little nest of twigs. Someone has been looking after it.\n---\nFlick: \"Do you think it would burn again?\""))
	it.position.y = 1.0
	c.add_child(it)
	c.kindled.connect(func() -> void: it.enabled = false)
	return c


func _restore_coals() -> void:
	for w: String in coals:
		if right(w):
			(coals[w] as Coal).wake(true)
			put_right(w, (coals[w] as Coal).position, true)


# ====================================================================== rooms

func _chamber(id: String, title: String, wing: String, c: Vector3, rx: float, rz: float, h: float, opts: Dictionary = {}) -> Room:
	if not opts.has("piers"):
		opts["piers"] = 7
	return super(id, title, wing, c, rx, rz, h, opts)


## An opening on to the dark, `w` metres to each side of g and h high. The room is marked as looking out on it.
func _gape(id: String, side: String, g: float, w: float, h: float) -> void:
	R(id).openings.append({"side": side, "g": g, "w": w, "h": h, "kind": "gape"})
	C(id).sky = true


func _grow_wall(room: Room) -> void:
	super(room)
	if _void == null or room.wing == "root" or (room as Cell).crown:
		return
	# the same skin from outside, for whoever is looking across the dark
	var mi: MeshInstance3D = null
	for c in room.node.get_children():
		if c is MeshInstance3D:
			mi = c
			break
	var m := coat(room.wing)
	var out := MeshInstance3D.new()
	out.mesh = mi.mesh
	out.material_override = m
	out.scale = Vector3(1.06, 1.0, 1.06)
	out.position = Vector3(room.c.x, 0, room.c.z) * -0.06
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_void.add_child(out)
	# it is closed underneath in a drawn-out point, the way a hornet does it
	var under := MeshInstance3D.new()
	var prof: Array = [[0.78, room.rx * 1.045, room.rz * 1.045], [0.0, room.rx * 1.05, room.rz * 1.05], [-0.8, room.rx * 0.98, room.rz * 0.98], [-1.7, room.rx * 0.72, room.rz * 0.72], [-2.3, room.rx * 0.40, room.rz * 0.40], [-3.0, room.rx * 0.16, room.rz * 0.16], [-4.2, 0.10, 0.10]]
	if not room.floored:
		return                   # (another storey of the same shaft hangs under it)
	if not room.holes.is_empty():
		_stalks(room)            # (there is water going down through this one: it cannot be closed off)
		return
	# ...but never so far down that it comes through somebody else's roof
	var room_for := 4.2
	for q in room_list:
		if q != room and q.c.y < room.c.y - 1.0 and flat_dist(q.c, room.c) < q.rx + room.rx:
			room_for = minf(room_for, room.c.y - 1.1 - (q.c.y + q.h))
	for e: Array in prof:
		if float(e[0]) < 0.0:
			e[0] = float(e[0]) * clampf(room_for / 4.2, 0.03, 1.0)
	prof.reverse()
	under.mesh = _wrap_uv(MeshKit.column(prof, 26))
	var um: ShaderMaterial = _wall_mat("ash")
	if not _shell_mats.has(room.wing):
		_shell_mats[room.wing] = []
	(_shell_mats[room.wing] as Array).append(um)
	under.material_override = um
	under.position = room.c - Vector3(0, 0.9, 0)
	_void.add_child(under)


## The underside of a floor with a hole in it: drawn-out points of ash, everywhere but where the hole is.
func _stalks(room: Room) -> void:
	var list: Array = []
	for i in 46:
		var a: float = i * 2.399
		var f: float = sqrt((i + 0.5) / 46.0) * 0.96
		var p := Vector2(room.c.x + cos(a) * room.rx * f, room.c.z + sin(a) * room.rz * f)
		var clear := true
		for h in room.holes:
			var box := Rect2(h[0], Vector2.ZERO)
			for q in h:
				box = box.expand(q)
			clear = clear and not box.grow(1.9).has_point(p)
		if not clear:
			continue
		var w: float = room.rx * 0.19 * (1.15 - 0.4 * f)
		var ln: float = (3.6 - 2.2 * f) * (0.8 + 0.4 * absf(sin(i * 1.7)))
		list.append([MeshKit.column([[-ln, 0.03, 0.03], [-ln * 0.55, w * 0.24, w * 0.24], [-ln * 0.2, w * 0.7, w * 0.7], [0.0, w * 1.35, w * 1.35]], 9), Transform3D(Basis.IDENTITY, Vector3(p.x, room.c.y - 0.86, p.y))])
	var mi := MeshInstance3D.new()
	mi.mesh = bunch(list)
	mi.material_override = stone("ash")
	_void.add_child(mi)


## Now that she can fly, a roof has to be a roof for her as well as for the camera.
func _wall_feel(r: Cell, cols: Array, hw: float, verts: PackedVector3Array, rows: int, low: int) -> void:
	super(r, cols, hw, verts, rows, low)
	for c in r.node.get_children():
		if c is StaticBody3D and (c as StaticBody3D).collision_layer == FollowCamera.ONLY_CAMERA:
			(c as StaticBody3D).collision_layer = FollowCamera.ONLY_CAMERA | 1


## Gives a turned shape the wall's kind of UV: metres round, and metres up.
static func _wrap_uv(m: ArrayMesh) -> ArrayMesh:
	var arr: Array = m.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	for i in v.size():
		uv[i] = Vector2(uv[i].x * 40.0, v[i].y)
	arr[Mesh.ARRAY_TEX_UV] = uv
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return out


## Rooms two doors away can be seen; and whoever stands at the brink of the dark can see across it.
func _find_near(r: Room) -> void:
	super(r)
	if (r as Cell).sky:
		for q in room_list:
			if (q as Cell).sky:
				r.near[q.id] = true


func _show_rooms() -> void:
	if here == "":
		return
	var near: Dictionary = R(here).near
	var open := false
	for r in room_list:
		r.node.visible = near.has(r.id)
		open = open or (near.has(r.id) and (r as Cell).sky)
	if _void:
		_void.visible = open


## The floor of a gape runs on a little way over the drop. dir is the way out.
func lip(id: String, side: String, g: float, w: float, deep: float) -> void:
	var r: Room = R(id)
	var at: float = r.wall_at(side, g)
	var out: float = {"n": -1.0, "s": 1.0, "e": 1.0, "w": -1.0}[side]
	var ns: bool = side == "n" or side == "s"
	var poly := PackedVector2Array()
	var n := 14
	for i in n + 1:
		var u: float = -1.0 + 2.0 * i / n
		var o: float = deep * pow(1.0 - pow(absf(u), 2.6), 0.6) + 0.22 * sin(i * 2.7)
		poly.append(Vector2(g + u * w, at + out * (0.3 + o)) if ns else Vector2(at + out * (0.3 + o), g + u * w))
	poly.append(Vector2(g + w, at - out * 1.4) if ns else Vector2(at - out * 1.4, g + w))
	poly.append(Vector2(g - w, at - out * 1.4) if ns else Vector2(at - out * 1.4, g - w))
	slab([poly], r.c.y - 0.004, 0.8, rings(r.wing, Vector2(r.c.x, r.c.z)))
	# a rolled edge of ash about the opening
	var pts := PackedVector3Array()
	for k in 31:
		var u: float = -1.0 + 2.0 * k / 30.0
		var y: float = arch(u * 0.995, float(_gape_h(r, side)))
		pts.append(Vector3(g + u * (w + 0.16), r.c.y + y, r.wall_at(side, g + u * w * 0.99)) if ns else Vector3(r.wall_at(side, g + u * w * 0.99), r.c.y + y, g + u * (w + 0.16)))
	for j in 2:
		var q := PackedVector3Array()
		var rad: Array = []
		for k in pts.size():
			q.append(pts[k] + Vector3(0, 0.10 * j, 0) + (Vector3(0, 0, out) if ns else Vector3(out, 0, 0)) * (0.35 * j - 0.1) + Vector3(sin(k * 1.9), cos(k * 1.3), sin(k * 0.9)) * 0.07)
			rad.append(0.36 - 0.12 * j + 0.05 * sin(k * 2.3 + j))
		_part(_root, MeshKit.tube(q, rad, 9, Vector3.UP), stone(r.wing), Vector3.ZERO)


func _gape_h(r: Room, side: String) -> float:
	for o: Dictionary in r.openings:
		if o["kind"] == "gape" and o["side"] == side:
			return o["h"]
	return 5.0


## A band let into the floor of a memory, in the colour of that memory.
func inlay(c: Vector3, rad: float, wide: float, wing: String) -> void:
	var w: Dictionary = LOOK[wing]
	var m: ShaderMaterial = _tint_for(wing, "inlay", (w["f_light"] as Color).lerp(w["inlay"], 0.5), {"outline": 0.0, "pale": 0.8, "grain": 0.6, "grain_scale": 3.0})
	_part(_root, MeshKit.ring(rad, rad, Vector2(wide * 0.5, 0.014), 72, 4), m, c + Vector3(0, 0.004, 0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## The floor of a big room, not left bare: ash drifted up against the walls, and here and there a hand-width of
## the pressed paper the place is made of, come off the roof in curls.
func ash_floor(r: Room, n: int, seed_: int) -> void:
	var g := RandomNumberGenerator.new()
	g.seed = seed_
	var drifts: Array = []
	var curls: Array = []
	for i in n:
		var a: float = TAU * (i + g.randf_range(0.1, 0.9)) / n
		var e: Vector2 = r.edge(a)
		var ok := true
		for o: Dictionary in r.openings:
			if _faces(r, o, e) and absf(_along(o, e) - float(o["g"])) < float(o["w"]) + 2.2:
				ok = false
		if not ok:
			continue
		var t: Transform3D = wall_spot(r, a, 0.45, 0.0)
		for k in 3:
			var s: float = g.randf_range(0.8, 1.7)
			drifts.append([MeshKit.blob(g.randi() % 6, 0.14, 1.3, 0.5), t * Transform3D(Basis.from_scale(Vector3(s * 1.3, 0.20 + 0.16 * s, s * 0.7)), Vector3((k - 1) * 1.3 + g.randf_range(-0.4, 0.4), -0.02, g.randf_range(0.0, 0.5)))])
		for k in 4:
			var p := t * Vector3(g.randf_range(-2.2, 2.2), 0.05, g.randf_range(1.0, 3.4))
			var turn: float = g.randf() * TAU
			var long: float = g.randf_range(0.25, 0.6)
			curls.append([MeshKit.tube(PackedVector3Array([Vector3(-long, 0.02, 0), Vector3(-long * 0.3, 0.0, 0.03), Vector3(long * 0.5, 0.02, 0), Vector3(long, 0.16, -0.03)]), [Vector2(0.10, 0.012), Vector2(0.17, 0.014), Vector2(0.15, 0.014), Vector2(0.05, 0.01)], 6, Vector3.UP), Transform3D(Basis(Vector3.UP, turn), p)])
	if drifts.is_empty():
		return
	_part(_root, bunch(drifts), stone(r.wing), Vector3.ZERO)
	_part(_root, bunch(curls), stone("ash"), Vector3.ZERO).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## A comb he began on the floor and gave up: six-sided cells standing in a clump, tall in the middle, some of them
## stopped with ash. Low enough to see over at its edges, and in the way.
func comb(pos: Vector3, cells: int, tall: float, seed_: int) -> void:
	var g := RandomNumberGenerator.new()
	g.seed = seed_
	var b := StaticBody3D.new()
	b.position = pos
	b.rotation.y = g.randf() * TAU
	_root.add_child(b)
	var list: Array = []
	var spots: Array[Vector2] = []
	for q in range(-3, 4):
		for s in range(-3, 4):
			spots.append(Vector2(q * 0.76 + s * 0.38, s * 0.66))
	spots.sort_custom(func(m: Vector2, n: Vector2) -> bool: return m.length() < n.length())
	var lean := Vector2(g.randf_range(-0.5, 0.5), g.randf_range(-0.5, 0.5))
	for i in mini(cells, spots.size()):
		var p: Vector2 = spots[i]
		var h: float = maxf(0.22, tall * (1.0 - 0.24 * (p + lean).length()) * g.randf_range(0.72, 1.1))
		var stopped: bool = g.randf() < 0.35
		var prof: Array = [[-0.05, 0.47, 0.47], [h * 0.5, 0.43, 0.43], [h - 0.04, 0.45, 0.45], [h, 0.41, 0.41], [h - 0.03, 0.32, 0.32]]
		prof.append_array([[h + 0.02, 0.16, 0.16], [h + 0.05, 0.01, 0.01]] if stopped else [[h - 0.20, 0.27, 0.27], [h - 0.22, 0.01, 0.01]])
		list.append([MeshKit.column(prof, 6), Transform3D(Basis(Vector3.UP, PI / 6.0), Vector3(p.x, 0, p.y))])
		WorldProps.cyl(b, 0.40, h, Vector3(p.x, 0, p.y))
	_part(b, bunch(list), stone(_wing()), Vector3.ZERO)


## Things that came down through the cracks and were set in rows on the floor, smallest first.
func keepsakes(c: Vector3, seed_: int) -> void:
	var g := RandomNumberGenerator.new()
	g.seed = seed_
	for row in 3:
		for k in 7:
			var a: float = -0.5 + k * 0.17 + PI * 0.5 * row
			var at: Vector3 = c + Vector3(cos(a) * (5.6 + row * 0.5), 0.0, sin(a) * (5.6 + row * 0.5))
			var s: float = 0.6 + 0.16 * k
			match (k + row) % 4:
				0:
					_part(_root, MeshKit.ring(0.16 * s, 0.16 * s, Vector2(0.04, 0.03) * s, 14, 5), brass(), at + Vector3(0, 0.03, 0))
				1:
					_part(_root, MeshKit.column([[0.0, 0.12, 0.12], [0.22, 0.09, 0.09], [0.24, 0.02, 0.02]], 9), steel(), at, Vector3.ONE * s)
				2:
					_part(_root, MeshKit.blob(k, 0.1, 1.2), paint("trinket%d" % (k % 4), [Color(0.8, 0.2, 0.1), Color(0.9, 0.7, 0.2), Color(0.3, 0.5, 0.7), Color(0.8, 0.8, 0.75)][k % 4]), at + Vector3(0, 0.09 * s, 0), Vector3.ONE * 0.11 * s)
				_:
					_part(_root, MeshKit.tube(PackedVector3Array([Vector3(-0.22, 0.03, 0), Vector3(0.05, 0.03, 0.02), Vector3(0.24, 0.04, 0)]), [Vector2(0.015, 0.012), Vector2(0.02, 0.012), Vector2(0.075, 0.02)], 7, Vector3.UP), steel(), at, Vector3.ONE * s).rotation.y = g.randf() * 0.6 - 0.3


# ====================================================================== doors, and webs

## A door of pressed ash: ribs, and in every rib the marks of the long fingers that pressed it.
func door_at(pos: Vector3, along_x: bool, closed: bool) -> StaticBody3D:
	var d := StaticBody3D.new()
	d.position = pos + Vector3(0, 1.8 if closed else -2.2, 0)
	d.rotation.y = 0.0 if along_x else PI * 0.5
	WorldProps.collider(d, Vector3(4.0, 3.6, 0.6), Vector3.ZERO)
	var list: Array = []
	for k in 9:
		var x: float = (k - 4) * 0.455
		var tall: float = 3.62 - 0.14 * absf(sin(k * 2.1))
		var pts := PackedVector3Array()
		var rad: Array = []
		for j in 9:
			var y: float = -1.8 + tall * j / 8.0
			pts.append(Vector3(x + 0.05 * sin(j * 1.3 + k), y, 0.03 * sin(j * 2.1 + k * 1.7)))
			rad.append(Vector2(0.255 + 0.02 * sin(j * 2.0 + k), 0.22 + 0.035 * sin(j * 3.1 + k * 0.7)))
		list.append([MeshKit.tube(pts, rad, 9), Transform3D.IDENTITY])
	_part(d, bunch(list), stone(_wing()), Vector3.ZERO)
	var marks: Array = []
	for sz: float in [-1.0, 1.0]:
		for h in 2:
			for f in 4:
				var a: Vector3 = Vector3(-0.8 + h * 1.5 + f * 0.17, 0.55 - 0.05 * absf(f - 1.5) - h * 0.7, sz * 0.245)
				marks.append([MeshKit.tube(PackedVector3Array([a, a + Vector3(0.03 * (f - 1.5), -0.34, 0.0), a + Vector3(0.05 * (f - 1.5), -0.72, -sz * 0.02)]), [0.035, 0.045, 0.03], 5), Transform3D.IDENTITY])
	_part(d, bunch(marks), char_wood(), Vector3.ZERO)
	d.set_meta("base_y", pos.y)
	_root.add_child(d)
	return d


## A web of ash across an opening. part(false) lets it blow away.
class Curtain extends StaticBody3D:
	var gone := false
	var _mi: MeshInstance3D

	func _init(w: float, h: float) -> void:
		WorldProps.collider(self, Vector3(w * 2.0, h, 0.3), Vector3(0, h * 0.5, 0))
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for k in 15:
			var u: float = -1.0 + 2.0 * k / 14.0
			var top: float = BurntKeepKit.arch(u * 0.97, h) + 0.1
			var pts := PackedVector3Array()
			var rad: Array = []
			for j in 9:
				var v: float = j / 8.0
				pts.append(Vector3(u * w * (1.0 - 0.10 * sin(v * PI)) + 0.12 * sin(j * 1.7 + k * 2.0), top * v, 0.22 * sin(v * 3.0 + k * 1.3)))
				rad.append(Vector2(0.08 + w * 0.085 * (0.5 + 0.5 * absf(sin(j * 1.1 + k))), 0.035))
			st.append_from(MeshKit.tube(pts, rad, 7), 0, Transform3D.IDENTITY)
		for j in 6:
			var pts2 := PackedVector3Array()
			for k in 13:
				var u: float = -1.0 + 2.0 * k / 12.0
				var y: float = h * (0.12 + 0.145 * j) - 0.35 * (1.0 - u * u) + 0.1 * sin(k * 1.3 + j)
				pts2.append(Vector3(u * w, minf(y, BurntKeepKit.arch(u * 0.97, h) + 0.1), 0.08 * sin(k + j)))
			var r2: Array = []
			r2.resize(13)
			r2.fill(Vector2(0.05, 0.12))
			st.append_from(MeshKit.tube(pts2, r2, 6), 0, Transform3D.IDENTITY)
		_mi = MeshInstance3D.new()
		_mi.mesh = st.commit()
		_mi.material_override = HollowKit.ash_mat("web", 3.0, 0.0, Color(0.46, 0.465, 0.49), Color(0.12, 0.125, 0.145))
		add_child(_mi)

	func part(at_once: bool) -> void:
		if gone:
			return
		gone = true
		collision_layer = 0
		if at_once:
			queue_free()
			return
		Sfx.play("rustle", -2.0, 0.5)
		var tw := create_tween()
		tw.tween_method(func(k: float) -> void: _mi.set_instance_shader_parameter("hold", k), 1.0, 0.0, 1.6)
		tw.tween_callback(queue_free)


func curtain(id: String, side: String, g: float, w: float, h: float) -> Curtain:
	var c := Curtain.new(w + 0.3, h)
	var at: float = R(id).wall_at(side, g)
	var ns: bool = side == "n" or side == "s"
	c.position = Vector3(g, R(id).c.y, at) if ns else Vector3(at, R(id).c.y, g)
	c.rotation.y = 0.0 if ns else PI * 0.5
	_root.add_child(c)
	return c


# ====================================================================== furniture

func nest(pos: Vector3, rad: float, eggs: Array = [], parent: Node3D = null) -> Node3D:
	var n: Node3D = super(pos, rad, eggs, parent)
	(n.get_child(0) as MeshInstance3D).material_override = straw()
	return n


func foot_plate(pos: Vector3, yaw: float = 0.0, radius: float = 0.85) -> FootPlate:
	var p := FootPlate.new(radius, stone(_wing()))
	p.position = pos
	p.rotation.y = yaw
	_root.add_child(p)
	plates.append(p)
	return p


func sigh(pos: Vector3) -> void:
	sighs.append(pos)
	var list: Array = []
	for k in 7:
		var a: float = TAU * k / 7.0
		list.append([MeshKit.tube(PackedVector3Array([Vector3(cos(a) * 0.55, 0.0, sin(a) * 0.55), Vector3(cos(a + 0.4) * 0.85, 0.10, sin(a + 0.4) * 0.85), Vector3(cos(a + 0.9) * 0.62, 0.02, sin(a + 0.9) * 0.62)]), [0.10, 0.13, 0.05], 6), Transform3D.IDENTITY])
	_part(_root, bunch(list), stone(_wing()), pos)
	_part(_root, WorldProps.ball(), soot_mat(), pos, Vector3(0.62, 0.02, 0.62))
	var p: CPUParticles3D = FoeKit.motes(Color(0.55, 0.82, 1.0), 26, 2.0, 0.09, 1.8)
	p.position = pos + Vector3(0, 0.1, 0)
	p.gravity = Vector3(0, 0.8, 0)
	p.spread = 12.0
	p.emission_sphere_radius = 0.45
	p.ready.connect(func() -> void: p.emitting = true)
	_root.add_child(p)
	var l := OmniLight3D.new()
	l.light_color = Color(0.5, 0.78, 1.0)
	l.light_energy = 1.1
	l.omni_range = 4.0
	l.position = pos + Vector3(0, 0.8, 0)
	_root.add_child(l)


## Somebody laid down in ash, to be got up as often as she likes. (Not in a room's own node: they may be led out of it.)
func lie_down(who: ArrayMesh, tall: float, pos: Vector3) -> Remains:
	var r := Remains.new([[who, Transform3D.IDENTITY]])
	r.tall = tall
	r.lasting = true
	r.position = pos
	add_child(r)
	return r


## A lamp with no fire in it: a bead of cold glass in a claw. It goes warm when the room does.
func sconce(r: Room, a: float, y: float, energy: float = 2.0, reach: float = 9.0) -> void:
	var hold := Node3D.new()
	hold.transform = wall_spot(r, a, 0.45, y)
	_root.add_child(hold)
	var list: Array = []
	for k in 4:
		var b: float = TAU * k / 4.0 + 0.4
		list.append([MeshKit.tube(PackedVector3Array([Vector3(0, -0.40, -0.45), Vector3(cos(b) * 0.10, -0.26, -0.05 + sin(b) * 0.10), Vector3(cos(b) * 0.24, -0.02, 0.10 + sin(b) * 0.24), Vector3(cos(b) * 0.17, 0.22, 0.10 + sin(b) * 0.17)]), [0.05, 0.045, 0.035, 0.012], 6), Transform3D.IDENTITY])
	_part(hold, bunch(list), iron(), Vector3.ZERO)
	var c: Color = LOOK[r.wing]["lamp"]
	_part(hold, _ball, _bead(r.wing, c), Vector3(0, 0.02, 0.10), Vector3(0.15, 0.18, 0.15))
	_light(hold.transform * Vector3(0, 0.3, 0.8), c, energy, reach)


func _bead(wing: String, c: Color) -> ShaderMaterial:
	return _mat("bead_" + wing, func() -> ShaderMaterial:
		var m := ShaderMaterial.new()
		var sh := Shader.new()
		sh.code = "shader_type spatial;\nrender_mode unshaded;\nuniform vec3 c : source_color;\nuniform vec3 heart_at = vec3(0.0);\nuniform float spread = -10.0;\nvarying vec3 wp;\nvoid vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }\nvoid fragment() { float l = smoothstep(0.0, 4.5, spread - distance(wp, heart_at)); float f = pow(clamp(dot(NORMAL, VIEW), 0.0, 1.0), 0.7); ALBEDO = mix(vec3(0.42, 0.50, 0.66), c * 1.7, l) * (0.35 + 0.75 * f); }"
		m.shader = sh
		m.set_shader_parameter("c", c)
		_enrol(wing, m)
		return m)


## Cells of grey paper, in a bunch, hung on a wall: he had not decided what was to go here.
func pods(r: Room, a: float, y: float, seed_: int) -> void:
	var g := RandomNumberGenerator.new()
	g.seed = seed_
	var hold := Node3D.new()
	hold.transform = wall_spot(r, a, 0.10, y)
	_root.add_child(hold)
	var list: Array = []
	var holes_: Array = []
	for i in 9:
		var q := Vector2(((i % 3) - 1) * 0.42 + 0.21 * float(int(i / 3.0) % 2), (int(i / 3.0) - 1) * 0.36)
		var s: float = g.randf_range(0.19, 0.26)
		var long: float = g.randf_range(0.25, 0.55)
		list.append([MeshKit.column([[0.0, s * 1.05, s * 1.05], [long * 0.6, s, s], [long, s * 0.86, s * 0.86], [long * 0.96, s * 0.66, s * 0.66], [long * 0.5, s * 0.5, s * 0.5]], 7, true, false), Transform3D(Basis(Vector3.RIGHT, PI * 0.5 + g.randf_range(-0.12, 0.20)), Vector3(q.x, q.y, 0))])
		holes_.append([WorldProps.ball(), Transform3D(Basis.from_scale(Vector3(s * 0.6, s * 0.6, 0.05)), Vector3(q.x, q.y, long * 0.62))])
	_part(hold, bunch(list), stone(r.wing), Vector3.ZERO)
	_part(hold, bunch(holes_), soot_mat(), Vector3.ZERO)


## Long flakes of it peeling off a roof.
func flakes(r: Room, n: int, long: float, seed_: int) -> void:
	var g := RandomNumberGenerator.new()
	g.seed = seed_
	var list: Array = []
	for i in n:
		var a: float = g.randf() * TAU
		var f: float = g.randf_range(0.35, 0.86)
		var e: Vector2 = Vector2(r.c.x, r.c.z).lerp(r.edge(a), f)
		var hw: float = r.h * 0.6
		var top: float = r.c.y + (r.h if r.tube else hw + (r.h - hw) * sqrt(maxf(0.0, 1.0 - f * f))) + 0.15
		var ln: float = minf(long * g.randf_range(0.4, 1.2), top - r.c.y - 2.8)
		if ln < 0.3:
			continue
		var w: float = g.randf_range(0.14, 0.40)
		var tw: float = g.randf() * TAU
		var sway := Vector3(cos(tw), 0, sin(tw)) * g.randf_range(0.1, 0.5)
		list.append([MeshKit.tube(PackedVector3Array([Vector3.ZERO, Vector3(0, -ln * 0.35, 0) + sway * 0.4, Vector3(0, -ln * 0.75, 0) + sway, Vector3(0, -ln, 0) + sway * 0.3]), [Vector2(w, 0.05), Vector2(w * 0.85, 0.035), Vector2(w * 0.5, 0.03), Vector2(0.02, 0.01)], 7, Vector3(sin(tw), 0, -cos(tw))), Transform3D(Basis.IDENTITY, Vector3(e.x, top, e.y))])
	if not list.is_empty():
		_part(_root, bunch(list), stone(r.wing), Vector3.ZERO)


## Words pressed into a leaf of ash standing on its edge. Faces +Z before yaw.
func carving(pos: Vector3, yaw: float, text: Variant, prompt: String = "Read what is pressed into it", reach: float = 2.2) -> Interactable:
	var n := StaticBody3D.new()
	n.position = pos
	n.rotation.y = yaw
	_root.add_child(n)
	var pts := PackedVector3Array()
	var rad: Array = []
	for j in 8:
		var v: float = j / 7.0
		pts.append(Vector3(0.05 * sin(v * 5.0), 1.62 * v - 0.03, -0.22 * v * v))
		rad.append(Vector2(0.52 * (1.0 - 0.42 * pow(v, 4.0)) + 0.03 * sin(j * 2.0), 0.10 - 0.05 * v))
	_part(n, MeshKit.tube(pts, rad, 12, Vector3.RIGHT), stone(_wing()), Vector3.ZERO)
	_part(n, MeshKit.blob(5, 0.3, 1.4, 0.5), stone(_wing()), Vector3(0.1, 0.02, 0.05), Vector3(0.62, 0.18, 0.34))
	var list: Array = []
	for k in 5:
		var y: float = 1.26 - k * 0.17
		var z: float = -0.22 * pow(y / 1.62, 2.0) + 0.10 - 0.05 * y / 1.62
		var wide: float = 0.30 - 0.05 * absf(sin(k * 2.0))
		var line := PackedVector3Array()
		for i in 8:
			var u: float = -1.0 + 2.0 * i / 7.0
			line.append(Vector3(u * wide, y + 0.018 * sin(i * 2.6 + k), z - 0.055 * u * u + 0.004))
		list.append([MeshKit.tube(line, _same(0.016, 8), 5, Vector3.UP), Transform3D.IDENTITY])
	_part(n, bunch(list), soot_mat(), Vector3.ZERO)
	WorldProps.collider(n, Vector3(1.0, 1.6, 0.35), Vector3(0, 0.8, -0.05))
	var it := Interactable.new(prompt, reach, func() -> void: tell(text.call() if text is Callable else str(text)))
	it.position = Vector3(0, 1.0, 0.6)
	n.add_child(it)
	return it


func _make_pot(at: Vector3, parent: Node3D, heart: bool = false) -> Pot:
	var pot: Pot = super(at, parent, heart)
	(pot.get_child(0) as MeshInstance3D).material_override = tint("pot", Color(0.70, 0.40, 0.24), {"color2": Color(0.45, 0.22, 0.14), "pale": 0.6})
	return pot


## The end of a beam, a run of steps, half a chair: things he got part of the way into, standing out of a wall.
## The dark inside an arch: its outline at depth `front`; or the sides of it, that run back to `back`, into the wall.
static func _dark_of(pts: PackedVector3Array, front: float, back: float, sides: bool) -> ArrayMesh:
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	for p in pts:
		for q: Vector3 in [Vector3(p.x, p.y, front), Vector3(p.x, p.y, back), Vector3(p.x, -0.1, front)]:
			v.append(q)
			uv.append(Vector2(q.x, q.y))
	for i in pts.size() - 1:
		var a: int = i * 3
		var b: int = a + 3
		for t: Array in ([[a, a + 1, b], [b, a + 1, b + 1]] if sides else [[a, b, a + 2], [b, b + 2, a + 2]]):
			idx.append_array(PackedInt32Array([t[0], t[1], t[2]]))
			if not sides:
				idx.append_array(PackedInt32Array([t[0], t[2], t[1]]))      # (the dark is dark from both sides)
	return MeshKit.build(v, uv, idx)


func half_things(r: Room, a: float, g: RandomNumberGenerator) -> void:
	var t: Transform3D = wall_spot(r, a, 0.0, 0.0)
	var hold := Node3D.new()
	hold.transform = t
	_root.add_child(hold)
	var list: Array = []
	match g.randi() % 4:
		0:      # half a chair
			list.append([MeshKit.round_box(Vector3(0.8, 0.12, 0.9), 0.05, 0.05), Transform3D(Basis(Vector3.BACK, 0.12), Vector3(0, 0.62, 0.35))])
			for sx: float in [-0.32, 0.32]:
				list.append([MeshKit.column([[0.0, 0.05, 0.05], [0.6, 0.06, 0.06]], 7), Transform3D(Basis.IDENTITY, Vector3(sx, 0, 0.7))])
			list.append([MeshKit.round_box(Vector3(0.8, 1.1, 0.12), 0.05, 0.06), Transform3D(Basis(Vector3.BACK, 0.12), Vector3(-0.05, 1.2, 0.0))])
		1:      # a stair to nowhere
			for k in 4:
				list.append([MeshKit.round_box(Vector3(1.5 - k * 0.12, 0.34, 0.5), 0.07, 0.05, k), Transform3D(Basis(Vector3.UP, 0.05 * k), Vector3(0.05 * k, 0.17 + k * 0.33, 1.25 - k * 0.36))])
		2:      # a doorway with nothing behind it
			var pts := PackedVector3Array()
			for k in 15:
				pts.append(Vector3(ARCH_U[k] * 0.85, 2.5 * (0.62 + 0.38 * pow(1.0 - absf(ARCH_U[k]), 0.62)), 0.42))
			pts.insert(0, Vector3(-0.85, -0.1, 0.42))
			pts.append(Vector3(0.85, -0.1, 0.42))
			list.append([MeshKit.tube(pts, _same(0.22, pts.size()), 8), Transform3D.IDENTITY])
			_part(hold, _dark_of(pts, 0.36, -0.3, false), soot_mat(), Vector3.ZERO)
			_part(hold, _dark_of(pts, 0.36, -0.3, true), stone(r.wing), Vector3.ZERO)
		_:      # shelves, with the shape of things on them and no things
			for y: float in [0.8, 1.5, 2.2]:
				list.append([MeshKit.round_box(Vector3(1.7 - y * 0.15, 0.10, 0.5), 0.04, 0.04, int(y * 3.0)), Transform3D(Basis(Vector3.BACK, 0.05 * sin(y * 7.0)), Vector3(0, y, 0.22))])
				for k in 4:
					list.append([MeshKit.blob(k, 0.2, 1.3, 0.4), Transform3D(Basis.from_scale(Vector3(0.12, g.randf_range(0.10, 0.22), 0.12)), Vector3(-0.5 + k * 0.34, y + 0.10, 0.24))])
	_part(hold, bunch(list), stone(r.wing), Vector3.ZERO)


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
			if _faces(r, o, e) and absf(_along(o, e) - float(o["g"])) < float(o["w"]) + 1.3:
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
				sconce(r, a, g.randf_range(2.3, 2.8))
			1:
				half_things(r, a, g)
			_:
				if r.wing in ["ash", "gallery", "mirror"] or g.randf() < 0.4:
					pods(r, a, g.randf_range(1.2, 3.2), g.randi())
				else:
					hanging_cloth(r, a, 3.9, g.randf_range(1.3, 1.9), g.randf_range(2.2, 2.9), "", LOOK[r.wing]["c1"], (LOOK[r.wing]["b"] as Color))
		spots += 1
	flakes(r, int(n * 1.2), 1.7, hash(id) % 9999)


func hanging_cloth(r: Room, a: float, y: float, w: float, h: float, charge: String = "", c1: Color = Color(-1, 0, 0), c2: Color = Color(-1, 0, 0)) -> Node3D:
	var hold := Node3D.new()
	hold.transform = wall_spot(r, a, 0.42, y)
	_root.add_child(hold)
	_part(hold, rag_mesh(w, h, c1 if c1.r >= 0.0 else LOOK[r.wing]["c1"], c2 if c2.r >= 0.0 else LOOK[r.wing]["b"], int(a * 100.0) + int(r.sd * 10.0), charge), painted("cloth", {"grain": 0.0}), Vector3.ZERO)
	_part(hold, MeshKit.tube(PackedVector3Array([Vector3(-w * 0.56, 0.03, 0), Vector3(w * 0.56, 0.0, 0)]), [0.05, 0.05], 7), iron(), Vector3.ZERO)
	return hold


## Ash that hangs in the air and hardly moves.
func still(at: Vector3, half: Vector3, n: int = 60) -> void:
	var p: CPUParticles3D = FoeKit.motes(Color(0.70, 0.72, 0.80, 0.7), n, 0.10, 0.05, 9.0)
	p.position = at
	p.gravity = Vector3(0, -0.03, 0)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = half
	p.preprocess = 9.0
	p.ready.connect(func() -> void: p.emitting = true)
	_root.add_child(p)


# ====================================================================== water that stands

## A body of water from bottom to top with nothing round it. (`sides`: false for water that has a bed and banks.)
func stand_water(id: String, poly: PackedVector2Array, bottom: float, top: float, flow: Vector3 = Vector3.ZERO, on: bool = true, sides: bool = true) -> void:
	var m: ShaderMaterial = _mat("hwater_%s_%d" % [_wing(), int(flow.length() * 10.0)], func() -> ShaderMaterial:
		var w := ShaderMaterial.new()
		w.shader = load("res://shaders/hollow_water.gdshader")
		w.set_shader_parameter("flow", Vector2(flow.x, flow.z))
		_enrol(_wing(), w)
		return w)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for y: float in ([top, bottom] if sides else [top]):
		for i in Geometry2D.triangulate_polygon(poly):
			st.set_normal(Vector3.UP if y == top else Vector3.DOWN)
			st.add_vertex(Vector3(poly[i].x, y, poly[i].y))
	if sides:
		var rows: int = maxi(2, int((top - bottom) / 0.5))
		for i in poly.size():
			var a: Vector2 = poly[i]
			var b: Vector2 = poly[(i + 1) % poly.size()]
			var n := Vector2((b - a).y, -(b - a).x).normalized()
			if Geometry2D.is_point_in_polygon((a + b) * 0.5 + n * 0.05, poly):
				n = -n
			for j in rows:
				var y0: float = lerpf(bottom, top, float(j) / rows)
				var y1: float = lerpf(bottom, top, float(j + 1) / rows)
				for v: Vector3 in [Vector3(a.x, y0, a.y), Vector3(b.x, y0, b.y), Vector3(b.x, y1, b.y), Vector3(a.x, y0, a.y), Vector3(b.x, y1, b.y), Vector3(a.x, y1, a.y)]:
					st.set_normal(Vector3(n.x, 0, n.y))
					st.add_vertex(v)
	var mi := _part(_root, st.commit(), m, Vector3.ZERO)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visible = on
	waters.append({"id": id, "poly": poly, "top": top, "bottom": bottom, "flow": flow, "on": on, "node": mi})


func set_water(id: String, on: bool) -> void:
	for w in waters:
		if w["id"] == id:
			w["on"] = on
			(w["node"] as Node3D).visible = on


func _water_at(p: Vector3) -> Dictionary:
	var best: Dictionary = {}
	for w in waters:
		if w["on"] and p.y < float(w["top"]) + 0.6 and p.y > float(w["bottom"]) - 0.7 and Geometry2D.is_point_in_polygon(Vector2(p.x, p.z), w["poly"]):
			if best.is_empty() or float(w["top"]) > float(best["top"]):
				best = w
	return best


func water_level(p: Vector3) -> float:
	var w: Dictionary = _water_at(p)
	return float(w["top"]) if not w.is_empty() else -INF


func current_at(p: Vector3) -> Vector3:
	var w: Dictionary = _water_at(p)
	return w["flow"] if not w.is_empty() else Vector3.ZERO


# ====================================================================== who is about

## Everybody down here is ash.
func _spawn(kind: String, at: Vector3) -> Array:
	var list: Array = super(kind, at)
	if kind != "g":
		for e: Variant in list:
			if e is FoeElite:
				(e as FoeElite).skin.set_shader_parameter("albedo", Color(0.66, 0.71, 0.84))      # as it is remembered; its own light stays
				continue
			make_ash(e as Node, ash_mat("foe", 6.0))
	return list


# ====================================================================== every frame

## What she leaves when she burns: listened for here, wherever in the Hollow it happens.
func _tick_leaving(ember: EmberPlayer) -> void:
	if _heard != ember:
		_heard = ember
		if not ember.egg_moved.is_connected(_on_egg):
			ember.egg_moved.connect(_on_egg)
	if not ember.hatching:
		_stood = ember.global_position
		_stood_yaw = ember.rotation.y


func _on_egg(what: String) -> void:
	if what == "hatched" and _stood != Vector3.INF and is_inside_tree():
		leave_her(_stood, _stood_yaw)


func leave_her(at: Vector3, yaw: float) -> void:
	var q := PhysicsRayQueryParameters3D.create(at + Vector3(0, 0.5, 0), at - Vector3(0, 7.0, 0), 1)
	if player() != null:
		q.exclude = [player().get_rid()]
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(q)
	if leaving != null and is_instance_valid(leaving):
		leaving.go(Vector3.ZERO, false)
		leaving = null
	if hit.is_empty():
		return                   # there is nothing under it to stand on: it goes down into the dark by itself
	burns += 1
	leaving = Leaving.new(take_back)
	add_child(leaving)
	leaving.global_position = hit["position"]
	leaving.rotation.y = yaw
	if not GameState.flag("hollow_leaving"):
		GameState.flags["hollow_leaving"] = true
		get_tree().create_timer(0.9).timeout.connect(func() -> void:
			if is_inside_tree():
				tell("You left a copy of yourself behind, made of ash.\n---\nFlick: \"You're here, but you're also over there! Ember, there are two of you!\""))


func take_back() -> void:
	if leaving == null or not is_instance_valid(leaving) or player() == null:
		return
	leaving.go(player().global_position, true)
	leaving = null
	Sfx.play("wisp", -6.0, 0.8)
	Sfx.play("flame", -12.0, 1.4)
	GameState.rumble(0.2, 0.1, 0.3)
	if once("took_back"):
		tell("You touch it, and the ash goes back into you. It is cold for a moment, and then it is not.")
	took_back.emit()


func _tick_things(ember: EmberPlayer, delta: float) -> void:
	for s in sighs:
		if ember.global_position.distance_to(s) < 1.7 and GameState.has_item("breath"):
			ember.breath_left = minf(1.0, ember.breath_left + delta * 0.30)
	# somebody told to wait beside a foot-plate steps into the marks
	for n in get_tree().get_nodes_in_group("raised"):
		var r := n as Raised
		if not r.staying:
			continue
		for p in plates:
			var d: Vector3 = p.global_position - r.global_position
			if absf(d.y) < 1.0 and Vector2(d.x, d.z).length() < 3.8 and Vector2(d.x, d.z).length() > 0.25 and (not p.down or p.by == "dead"):
				r.global_position += Vector3(d.x, 0, d.z).normalized() * delta * 2.4
				break
	# colder, the further down; and then, at the very bottom, not
	if absf(ember.global_position.y - _level_air) > 0.5:
		_level_air = ember.global_position.y
		_air(_level_air)


func _air(y: float) -> void:
	var main_: Node = get_tree().get_first_node_in_group("main")
	if main_ == null or not main_.get("_env") is Environment:
		return
	var env: Environment = main_.get("_env")
	var cold: float = 1.0 - clampf((y - 8.0) / 34.0, 0.0, 1.0)
	var warm: float = 1.0 - smoothstep(-9.0, 3.0, y)
	env.ambient_light_color = Color(0.52, 0.52, 0.60).lerp(Color(0.40, 0.50, 0.74), cold).lerp(Color(0.62, 0.48, 0.44), warm)
	env.ambient_light_energy = lerpf(0.42, 0.36, cold)
	env.fog_light_color = Color(0.085, 0.085, 0.10).lerp(Color(0.045, 0.06, 0.10), cold).lerp(Color(0.12, 0.06, 0.04), warm)
	env.fog_density = 0.0085
	env.background_color = Color(0.016, 0.018, 0.026)
