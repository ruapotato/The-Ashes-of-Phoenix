class_name UnderStairKit
extends BurntKeepKit
## What the Under-Stair is built from. Rooms are declared, then grown together (as in the dungeons before it); what is
## grown is a city under a city: rubble, brick, knuckle-bones, old house-fronts, wet tile and earth, and over all of
## it lamp-niches by the hundred.
## Also here, and only here:
##   Lamp      a light her breath can put out (tap {breath} beside it), and fire can wake again
##   Draught   a grating where cold air comes up: standing in it, she has her breath back in a few seconds
##   Plate     a floor plate that knows who is standing on it: the dead, the living, or somebody heavy
##   laid      bones that a place has laid down for her to raise, as often as she likes
##   water     deep water, to swim and to fall in

const LOOK := {
	"street": {"dark": Color(0.22, 0.13, 0.10), "light": Color(0.86, 0.74, 0.52), "trim": Color(0.52, 0.62, 0.58), "moss": Color(0.20, 0.26, 0.14), "skin": 3, "damp": 0.45, "niches": 0.0, "low": 9.0,
		"f_dark": Color(0.17, 0.13, 0.13), "f_light": Color(0.56, 0.46, 0.40), "inlay": Color(0.66, 0.40, 0.26), "laid": 1, "f_damp": 0.4, "dust": 0.35, "lamp": Color(1.0, 0.74, 0.40), "c1": Color(0.70, 0.30, 0.18)},
	"house": {"dark": Color(0.26, 0.13, 0.10), "light": Color(0.80, 0.50, 0.38), "trim": Color(0.90, 0.78, 0.54), "moss": Color(0.20, 0.24, 0.16), "skin": 3, "damp": 0.2, "niches": 0.0, "low": 9.0,
		"f_dark": Color(0.18, 0.10, 0.07), "f_light": Color(0.58, 0.38, 0.22), "inlay": Color(0.6, 0.5, 0.4), "laid": 6, "f_damp": 0.1, "dust": 0.5, "lamp": Color(1.0, 0.80, 0.50), "c1": Color(0.30, 0.42, 0.52)},
	"well": {"dark": Color(0.10, 0.11, 0.17), "light": Color(0.42, 0.43, 0.54), "trim": Color(0.72, 0.62, 0.48), "moss": Color(0.12, 0.24, 0.22), "skin": 0, "damp": 0.4, "niches": 0.72, "low": 1.2,
		"f_dark": Color(0.13, 0.14, 0.20), "f_light": Color(0.44, 0.44, 0.54), "inlay": Color(0.76, 0.60, 0.36), "laid": 0, "f_damp": 0.3, "dust": 0.3, "lamp": Color(1.0, 0.76, 0.44), "c1": Color(0.24, 0.26, 0.46)},
	"bone": {"dark": Color(0.24, 0.25, 0.32), "light": Color(0.90, 0.89, 0.84), "trim": Color(0.76, 0.66, 0.50), "moss": Color(0.34, 0.42, 0.44), "skin": 2, "damp": 0.25, "niches": 0.14, "low": 2.5,
		"f_dark": Color(0.36, 0.37, 0.44), "f_light": Color(0.86, 0.85, 0.82), "inlay": Color(0.50, 0.56, 0.70), "laid": 2, "f_damp": 0.2, "dust": 0.4, "lamp": Color(0.66, 0.82, 1.0), "c1": Color(0.40, 0.50, 0.66)},
	"garden": {"dark": Color(0.13, 0.10, 0.17), "light": Color(0.46, 0.38, 0.44), "trim": Color(0.68, 0.62, 0.70), "moss": Color(0.28, 0.36, 0.42), "skin": 4, "damp": 0.4, "niches": 0.0, "low": 9.0,
		"f_dark": Color(0.13, 0.10, 0.13), "f_light": Color(0.36, 0.30, 0.32), "inlay": Color(0.62, 0.62, 0.74), "laid": 4, "f_damp": 0.7, "dust": 0.0, "lamp": Color(0.80, 0.76, 1.0), "c1": Color(0.5, 0.44, 0.7)},
	"brick": {"dark": Color(0.26, 0.07, 0.05), "light": Color(0.78, 0.32, 0.20), "trim": Color(0.92, 0.72, 0.42), "moss": Color(0.20, 0.18, 0.12), "skin": 1, "damp": 0.2, "niches": 0.10, "low": 3.4,
		"f_dark": Color(0.26, 0.10, 0.08), "f_light": Color(0.66, 0.34, 0.24), "inlay": Color(0.90, 0.70, 0.42), "laid": 3, "f_damp": 0.15, "dust": 0.3, "lamp": Color(1.0, 0.78, 0.44), "c1": Color(0.60, 0.14, 0.10)},
	"works": {"dark": Color(0.06, 0.07, 0.08), "light": Color(0.32, 0.33, 0.36), "trim": Color(0.86, 0.48, 0.22), "moss": Color(0.12, 0.30, 0.26), "skin": 1, "damp": 0.45, "niches": 0.0, "low": 9.0,
		"f_dark": Color(0.10, 0.11, 0.13), "f_light": Color(0.38, 0.37, 0.38), "inlay": Color(0.80, 0.46, 0.22), "laid": 3, "f_damp": 0.35, "dust": 0.35, "lamp": Color(1.0, 0.64, 0.32), "c1": Color(0.7, 0.36, 0.16)},
	"bier": {"dark": Color(0.13, 0.12, 0.17), "light": Color(0.50, 0.47, 0.54), "trim": Color(0.70, 0.60, 0.80), "moss": Color(0.18, 0.20, 0.26), "skin": 0, "damp": 0.2, "niches": 0.34, "low": 2.5,
		"f_dark": Color(0.17, 0.15, 0.21), "f_light": Color(0.50, 0.47, 0.54), "inlay": Color(0.66, 0.52, 0.76), "laid": 2, "f_damp": 0.1, "dust": 0.5, "lamp": Color(0.92, 0.78, 1.0), "c1": Color(0.36, 0.20, 0.46)},
	# (the Candle Walk: the bier-hall's stone, but no painted niches - its vault is long and low, and would draw them out into streaks)
	"walk": {"dark": Color(0.13, 0.12, 0.17), "light": Color(0.50, 0.47, 0.54), "trim": Color(0.70, 0.60, 0.80), "moss": Color(0.18, 0.20, 0.26), "skin": 0, "damp": 0.2, "niches": 0.0, "low": 9.0,
		"f_dark": Color(0.17, 0.15, 0.21), "f_light": Color(0.50, 0.47, 0.54), "inlay": Color(0.66, 0.52, 0.76), "laid": 2, "f_damp": 0.1, "dust": 0.5, "lamp": Color(0.92, 0.78, 1.0), "c1": Color(0.36, 0.20, 0.46)},
	"chapel": {"dark": Color(0.04, 0.16, 0.15), "light": Color(0.32, 0.62, 0.52), "trim": Color(0.94, 0.86, 0.62), "moss": Color(0.10, 0.34, 0.22), "skin": 5, "damp": 0.7, "niches": 0.20, "low": 2.6,
		"f_dark": Color(0.12, 0.24, 0.23), "f_light": Color(0.52, 0.68, 0.58), "inlay": Color(0.90, 0.86, 0.68), "laid": 5, "f_damp": 0.6, "dust": 0.0, "lamp": Color(0.62, 1.0, 0.72), "c1": Color(0.12, 0.44, 0.36)},
	"canal": {"dark": Color(0.04, 0.09, 0.10), "light": Color(0.22, 0.36, 0.34), "trim": Color(0.50, 0.62, 0.44), "moss": Color(0.10, 0.30, 0.16), "skin": 0, "damp": 0.9, "niches": 0.26, "low": 1.2,
		"f_dark": Color(0.08, 0.13, 0.13), "f_light": Color(0.32, 0.42, 0.38), "inlay": Color(0.5, 0.6, 0.4), "laid": 0, "f_damp": 0.8, "dust": 0.0, "lamp": Color(0.50, 1.0, 0.56), "c1": Color(0.14, 0.36, 0.26)},
	"sleep": {"dark": Color(0.04, 0.05, 0.15), "light": Color(0.22, 0.27, 0.52), "trim": Color(0.92, 0.74, 0.40), "moss": Color(0.12, 0.14, 0.34), "skin": 0, "damp": 0.2, "niches": 0.95, "low": 0.0,
		"f_dark": Color(0.07, 0.09, 0.20), "f_light": Color(0.30, 0.35, 0.56), "inlay": Color(0.92, 0.72, 0.38), "laid": 2, "f_damp": 0.0, "dust": 0.3, "lamp": Color(1.0, 0.78, 0.42), "c1": Color(0.10, 0.14, 0.40)},
	"root": {"dark": Color(0.12, 0.09, 0.07), "light": Color(0.42, 0.33, 0.24), "trim": Color(0.52, 0.52, 0.50), "moss": Color(0.18, 0.30, 0.16), "skin": 4, "damp": 0.5, "niches": 0.0, "low": 9.0,
		"f_dark": Color(0.13, 0.10, 0.08), "f_light": Color(0.38, 0.30, 0.22), "inlay": Color(0.5, 0.5, 0.48), "laid": 4, "f_damp": 0.6, "dust": 0.0, "lamp": Color(0.72, 0.92, 1.0), "c1": Color(0.3, 0.4, 0.3)},
}

signal breathed(at: Vector3)

var lamps: Array[Lamp] = []
var laid_out: Dictionary = {}        # name -> Remains
var waters: Array = []               # [polygon, level, bed]
var _hold_was := 0.0
var _full_was := false
var _wet_t := 0.0
var _great: Array[Lamp] = []


# ====================================================================== what is only found here

## A light that her breath will put out. A bolt of fire wakes it again.
class Lamp extends Node3D:
	signal out
	signal woke
	var lit := true
	var colour: Color
	var power: float
	var reach: float
	var near := 3.4               # how close her breath must be
	var locked := false           # neither breath nor fire changes it any more
	var _fire: Node3D
	var _l: OmniLight3D
	var _t := 0.0
	var _k := 1.0

	func _init(kind: String, c: Color, p_power: float, p_reach: float, flame: Material) -> void:
		colour = c
		power = p_power
		reach = p_reach
		add_to_group("flare_target")
		var fe := Mats.toon(Color(0.15, 0.14, 0.17), {"outline": 0.010, "spec": 0.4, "grain": 0.25, "grain_scale": 6.0})
		var y := 1.55
		var s := 0.42
		if kind == "great":
			y = 1.30
			s = 1.25
			near = 4.6
			var gilt := Mats.toon(Color(0.80, 0.56, 0.22), {"outline": 0.012, "spec": 0.8, "emission": Color(0.10, 0.06, 0.0)})
			WorldProps.part(self, MeshKit.column([[0.0, 0.95, 0.95], [0.16, 0.90, 0.90], [0.26, 0.50, 0.50], [0.7, 0.30, 0.30], [0.98, 0.62, 0.62], [1.16, 0.86, 0.86], [1.20, 0.80, 0.80], [1.05, 0.55, 0.55]], 20), gilt)
			for k in 6:
				var a: float = TAU * k / 6.0
				var o := Vector3(cos(a), 0, sin(a))
				WorldProps.part(self, MeshKit.tube(MeshKit.bezier(o * 0.82 + Vector3(0, 1.15, 0), o * 1.15 + Vector3(0, 1.9, 0), o * 0.95 + Vector3(0, 2.9, 0), o * 0.10 + Vector3(0, 3.15, 0), 9), [0.045, 0.045, 0.045, 0.045, 0.045, 0.04, 0.04, 0.035, 0.03, 0.03], 6), fe)
			for yy: float in [1.75, 2.45]:
				WorldProps.part(self, MeshKit.ring(1.0, 1.0, Vector2(0.03, 0.04), 30, 5), fe, Vector3(0, yy, 0), Vector3.ONE * (1.0 if yy < 2.0 else 0.96))
			WorldProps.part(self, MeshKit.gem(6, 0.5, 0.9, 0.9, 0.1), gilt, Vector3(0, 3.35, 0), Vector3(0.22, 0.36, 0.22))
			var b := StaticBody3D.new()
			add_child(b)
			WorldProps.cyl(b, 0.95, 3.0)
		elif kind == "wall":
			y = 0.08
			s = 0.36
			WorldProps.part(self, MeshKit.tube(PackedVector3Array([Vector3(0, -0.30, -0.45), Vector3(0, -0.34, -0.12), Vector3(0, -0.10, 0)]), [0.04, 0.04, 0.05], 6), fe)
			WorldProps.part(self, MeshKit.column([[-0.10, 0.05, 0.05], [0.0, 0.15, 0.15], [0.09, 0.19, 0.19], [0.05, 0.13, 0.13]], 10), fe)
		else:
			WorldProps.part(self, MeshKit.column([[0.0, 0.30, 0.30], [0.05, 0.28, 0.28], [0.10, 0.10, 0.10], [0.62, 0.045, 0.045], [0.70, 0.08, 0.08], [0.78, 0.045, 0.045], [1.34, 0.045, 0.045], [1.42, 0.16, 0.16], [1.52, 0.21, 0.21], [1.47, 0.15, 0.15]], 12), fe)
			WorldProps.part(self, MeshKit.column([[1.44, 0.10, 0.10], [1.58, 0.085, 0.085], [1.60, 0.02, 0.02]], 10), Mats.toon(Color(0.88, 0.82, 0.68), {"outline": 0.006}))
			var b2 := StaticBody3D.new()
			add_child(b2)
			WorldProps.cyl(b2, 0.16, 1.5)
		_fire = Node3D.new()
		_fire.position.y = y
		add_child(_fire)
		for k in 4:
			var lean: float = 0.05 * (k - 1.5)
			var f := WorldProps.part(_fire, MeshKit.tube(MeshKit.bezier(Vector3.ZERO, Vector3(0.10, 0.3, 0), Vector3(-0.06, 0.6, 0.04), Vector3(lean, 1.0 + 0.1 * k, 0), 7), MeshKit.taper(8, Vector2(0.16, 0.16), Vector2(0.22, 0.22), 0.25), 8), flame)
			f.rotation.y = k * 1.6
		_fire.scale = Vector3.ONE * s
		_fire.set_meta("s", s)
		_l = OmniLight3D.new()
		_l.light_color = c
		_l.omni_range = reach
		_l.light_energy = power
		_l.omni_attenuation = 1.1
		_l.position.y = y + 0.5 * s + (0.6 if kind != "great" else 1.0)
		_l.distance_fade_enabled = true
		_l.distance_fade_begin = 40.0
		_l.distance_fade_length = 10.0
		add_child(_l)

	func set_lit(v: bool, quiet: bool = false) -> void:
		if lit == v:
			return
		lit = v
		if quiet:
			_k = 1.0 if v else 0.0
			return
		Sfx.play("flame" if v else "wisp", -7.0, 1.2 if v else 1.5)
		(woke if v else out).emit()

	func on_flare(at: Vector3) -> void:
		if not lit and not locked and is_visible_in_tree() and at.distance_to(global_position + Vector3(0, 1.2, 0)) < 2.4:
			set_lit(true)

	func _process(delta: float) -> void:
		_t += delta
		_k = move_toward(_k, 1.0 if lit else 0.0, delta * 2.4)
		_fire.visible = _k > 0.02
		var s: float = float(_fire.get_meta("s")) * maxf(_k, 0.02)
		_fire.scale = Vector3(s * (1.0 + 0.05 * sin(_t * 9.0)), s * (1.0 + 0.10 * sin(_t * 7.0)), s)
		_l.light_energy = power * _k * (0.94 + 0.06 * sin(_t * 8.0) * sin(_t * 3.1))


## Cold air from somewhere else. It smells of grass.
class Draught extends Node3D:
	var _p: CPUParticles3D
	var _t := 0.0

	func _init(iron_: Material) -> void:
		add_to_group("draught")
		for k in 7:
			WorldProps.part(self, MeshKit.round_box(Vector3(0.07, 0.05, 1.5 * sqrt(1.0 - pow((k - 3) / 4.2, 2.0))), 0.015), iron_, Vector3((k - 3) * 0.19, 0.03, 0))
		WorldProps.part(self, MeshKit.ring(0.80, 0.80, Vector2(0.07, 0.05), 28, 6), iron_, Vector3(0, 0.03, 0))
		WorldProps.part(self, MeshKit.column([[0.0, 0.76, 0.76], [0.008, 0.76, 0.76], [0.009, 0.01, 0.01]], 24), Mats.toon(Color(0.01, 0.02, 0.04), {"outline": 0.0, "rim": 0.0}))
		_p = FoeKit.motes(Color(0.66, 0.86, 1.0, 0.7), 26, 1.5, 0.05, 1.8)
		_p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
		_p.emission_ring_axis = Vector3.UP
		_p.emission_ring_radius = 0.65
		_p.emission_ring_inner_radius = 0.0
		_p.emission_ring_height = 0.1
		_p.spread = 6.0
		_p.gravity = Vector3(0.1, 0.5, 0)
		_p.position.y = 0.05
		_p.ready.connect(func() -> void: _p.emitting = true)
		add_child(_p)
		var l := OmniLight3D.new()
		l.light_color = Color(0.55, 0.80, 1.0)
		l.light_energy = 0.8
		l.omni_range = 3.4
		l.position.y = 0.7
		add_child(l)

	func _physics_process(delta: float) -> void:
		var ember := get_tree().get_first_node_in_group("player") as EmberPlayer
		if ember == null or not GameState.has_item("breath") or GameState.message_text != "":
			return
		var d: Vector3 = ember.global_position - global_position
		if absf(d.y) < 0.8 and Vector2(d.x, d.z).length() < 1.15 and ember.breath_left < 1.0:
			var was: float = ember.breath_left
			ember.breath_left = minf(1.0, was + delta / 3.0)
			_t += delta
			if _t > 0.5:
				_t = 0.0
				Sfx.play("wisp", -16.0, 1.1 + ember.breath_left * 0.6)
			if ember.breath_left >= 1.0:
				Sfx.play("chirp", -12.0, 0.9)


## A plate that is particular. `wants`: "dead" (somebody she has raised), "living" (Ember herself), "heavy" (raised, and
## of a certain size), "egg".
class Plate extends EggPlate:
	var wants := "dead"
	var asleep := false

	func _init(p_radius: float, p_wants: String, stone_: Material) -> void:
		super(p_radius, p_wants == "egg")
		wants = p_wants
		(_dish.get_child(0) as MeshInstance3D).material_override = stone_
		var c: Color = {"dead": Color(0.30, 0.42, 0.62), "heavy": Color(0.24, 0.30, 0.44), "living": Color(0.66, 0.34, 0.20), "egg": Color(0.62, 0.48, 0.24)}[wants]
		_glow.set_shader_parameter("albedo", c)
		var m := Mats.toon(c, {"outline": 0.004})
		if wants == "dead" or wants == "heavy":
			add_to_group("stand_here")
			# two bare feet, in bone
			for sx: float in [-1.0, 1.0]:
				WorldProps.part(_dish, WorldProps.ball(), m, Vector3(sx * 0.13, 0.08, 0.02), Vector3(0.065, 0.014, 0.12))
				for k in 5:
					WorldProps.part(_dish, WorldProps.ball(), m, Vector3(sx * (0.075 + k * 0.030), 0.08, -0.16 + 0.012 * k * k * 0.5), Vector3(0.016, 0.012, 0.034))
			if wants == "heavy":
				WorldProps.part(_dish, MeshKit.ring(p_radius * 0.90, p_radius * 0.90, Vector2(0.05, 0.05), 28, 5), m, Vector3(0, 0.07, 0))
		elif wants == "living":
			for sx: float in [-1.0, 1.0]:
				WorldProps.part(_dish, MeshKit.shield_face(0.06, 0.07, 0.12, 0.012), m, Vector3(sx * 0.11, 0.075, 0), Vector3.ONE, Vector3(-PI * 0.5, 0, 0))

	func _physics_process(_delta: float) -> void:
		var now := false
		if asleep:
			return
		if wants == "egg":
			var egg: PhoenixEgg = PhoenixEgg.out(get_tree())
			now = egg != null and _feels(egg)
		elif wants == "living":
			var p := get_tree().get_first_node_in_group("player") as EmberPlayer
			now = p != null and p._ash <= 0.0 and p.is_on_floor() and _feels(p)
		else:
			for r in get_tree().get_nodes_in_group("raised"):
				if (r as Raised).is_on_floor() and _feels(r as Node3D) and (wants == "dead" or UnderStairKit.heavy(r as Raised)):
					now = true
		if now == down:
			return
		down = now
		Sfx.play("stone", -10.0, 1.6 if down else 1.3)
		_glow.set_shader_parameter("emission", (Color(0.25, 0.8, 1.9) if wants in ["dead", "heavy"] else Color(1.9, 0.8, 0.12)) if down else Color(0.05, 0.02, 0.0))
		create_tween().tween_property(_dish, "position:y", -0.055 if down else 0.0, 0.15)
		changed.emit(down)


static func heavy(r: Raised) -> bool:
	return r._tall > 2.2


func lamp(pos: Vector3, kind: String = "stand", c: Color = Color(1.0, 0.78, 0.44), power: float = 2.2, reach: float = 9.0) -> Lamp:
	var hot: Color = c.lerp(Color.WHITE, 0.45)
	var fm: ShaderMaterial = _mat("fire" + c.to_html(), func() -> ShaderMaterial: return Mats.flame(c.darkened(0.15), hot, 1.7, 0.0))
	var l := Lamp.new(kind, c, power, reach, fm)
	l.position = pos
	_root.add_child(l)
	lamps.append(l)
	return l


func draught(pos: Vector3) -> Draught:
	var d := Draught.new(iron())
	d.position = pos
	_root.add_child(d)
	return d


func plate(pos: Vector3, wants: String, radius: float = 0.95) -> Plate:
	var p := Plate.new(radius, wants, stone(_wing()))
	p.position = pos
	_root.add_child(p)
	return p


## Lays somebody down. (Not in a room's own node: whoever gets up may be led out of it.)
func lay_out(name_: String, who: Node3D, pos: Vector3, yaw: float = 0.0) -> Remains:
	var r := Remains.of(who)
	r.lasting = true
	r.position = pos
	r.rotation.y = yaw
	add_child(r)
	laid_out[name_] = r
	return r


## A long low niche in a wall for somebody to lie in: a stone shelf under an arch, and a dish for a light.
func bed_niche(r: Room, a: float) -> Vector3:
	var t: Transform3D = wall_spot(r, a, 0.55, 0.0)
	var hold := Node3D.new()
	hold.transform = t
	_root.add_child(hold)
	_part(hold, MeshKit.round_box(Vector3(2.3, 0.10, 1.2), 0.04, 0.03), stone(r.wing), Vector3(0, 0.05, 0.45))
	var pts := PackedVector3Array()
	for k in 13:
		var u: float = PI * k / 12.0
		pts.append(Vector3(-cos(u) * 1.25, 1.05 + sin(u) * 1.0, 0.10))
	pts.insert(0, Vector3(-1.25, 0, 0.10))
	pts.append(Vector3(1.25, 0, 0.10))
	_part(hold, MeshKit.tube(pts, _same(0.15, pts.size()), 7), stone(r.wing), Vector3.ZERO)
	return t * Vector3(0, 0.10, 0.55)


# ====================================================================== water

func pond(poly: PackedVector2Array, y: float, deep: float, flow: Vector2 = Vector2.ZERO, wing: String = "canal") -> MeshInstance3D:
	waters.append([poly, y, y - deep, flow])
	slab([Geometry2D.offset_polygon(poly, 0.3)[0]], y - deep, 0.4, rings(wing, Vector2.ZERO))
	var w: Dictionary = LOOK[wing]
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/understair_water.gdshader")
	m.set_shader_parameter("glint", w["lamp"])
	m.set_shader_parameter("shallow", (w["light"] as Color).lerp(Color(0.1, 0.4, 0.34), 0.5) * 0.7)
	m.set_shader_parameter("flow", flow)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in Geometry2D.triangulate_polygon(poly):
		st.set_normal(Vector3.UP)
		st.add_vertex(Vector3(poly[i].x, y, poly[i].y))
	var mi := _part(_root, st.commit(), m, Vector3.ZERO)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# its sides, down to the bed
	var body := StaticBody3D.new()
	_root.add_child(body)
	for i in poly.size():
		var a: Vector2 = poly[i]
		var b: Vector2 = poly[(i + 1) % poly.size()]
		var d: Vector2 = b - a
		if d.length() < 0.02:
			continue
		var n := Vector2(d.y, -d.x).normalized()
		if Geometry2D.is_point_in_polygon((a + b) * 0.5 + n * 0.1, poly):
			n = -n
		var at: Vector2 = (a + b) * 0.5 + n * 0.2
		var top: float = y - 0.45
		var size := Vector3(d.length() + 0.3, deep, 0.4)
		_part(body, _box(size), stone(wing), Vector3(at.x, top - deep * 0.5, at.y)).rotation.y = -d.angle()
		WorldProps.collider(body, size, Vector3(at.x, top - deep * 0.5, at.y), Vector3(0, -d.angle(), 0))
	return mi


func _same2(v: Vector2, n: int) -> Array:
	var out: Array = []
	out.resize(n)
	out.fill(v)
	return out


func _box(size: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = size
	return b


func water_level(p: Vector3) -> float:
	for w: Array in waters:
		if p.y < float(w[1]) + 0.6 and p.y > float(w[2]) - 1.0 and Geometry2D.is_point_in_polygon(Vector2(p.x, p.z), w[0]):
			return w[1]
	return -INF


func current_at(p: Vector3) -> Vector3:
	for w: Array in waters:
		if p.y < float(w[1]) + 0.6 and p.y > float(w[2]) - 1.0 and Geometry2D.is_point_in_polygon(Vector2(p.x, p.z), w[0]):
			return Vector3((w[3] as Vector2).x, 0, (w[3] as Vector2).y)
	return Vector3.ZERO


# ====================================================================== breath

## Tapped, the Second Breath heals her - and it is still a breath. Whatever is burning close by goes out.
func _tick_breath(ember: EmberPlayer) -> void:
	var held: bool = Input.is_action_pressed("breath")
	if _hold_was <= 0.0 and ember._breath_hold > 0.0 and ally() != null and ally().staying and ally().global_position.distance_to(ember.global_position) > 9.0:
		# somebody told to stay a long way off is let go, if there is somebody else here to ask
		for n in get_tree().get_nodes_in_group("remains"):
			if (n as Remains).can_rise() and (n as Remains).global_position.distance_to(ember.global_position) < 5.5:
				ally().let_go()
				break
	if _hold_was > 0.0 and ember._breath_hold <= 0.0 and not held:
		if _full_was:
			var any := false
			for l in lamps:
				if is_instance_valid(l) and l.lit and not l.locked and l.is_visible_in_tree() and _near_lamp(ember, l):
					any = true
					l.set_lit(false)
			if any:
				ember.breath_left = 0.0
				_puff(ember)
			breathed.emit(ember.global_position)
	_hold_was = ember._breath_hold
	_full_was = ember.breath_left >= 1.0


func _near_lamp(ember: EmberPlayer, l: Lamp) -> bool:
	var d: Vector3 = l.global_position - ember.global_position
	return absf(d.y) < 3.0 and Vector2(d.x, d.z).length() < l.near


func _puff(ember: EmberPlayer) -> void:
	var p: CPUParticles3D = FoeKit.motes(Color(0.75, 0.92, 1.0), 40, 6.0, 0.10, 0.8)
	p.one_shot = true
	p.direction = Vector3(0, 0.15, 1)
	p.spread = 24.0
	p.gravity = Vector3.ZERO
	p.position = Vector3(0, 1.3, 0.4)
	ember.add_child(p)
	p.restart()
	get_tree().create_timer(2.0).timeout.connect(p.queue_free)


## Whoever she has raised is ash: it does not drown, and it is never left behind at the bottom of anything.
func _tick_raised(ember: EmberPlayer, delta: float) -> void:
	var r: Raised = ember.raised
	if r == null or not is_instance_valid(r) or not r.is_in_group("raised"):
		_wet_t = 0.0
		return
	# told to stay near a plate that wants somebody, it sees what is meant, and goes and stands on it
	if r.staying and r.is_physics_processing() and GameState.message_text == "":
		var best: Node3D = null
		var bd := 2.6
		for p in get_tree().get_nodes_in_group("stand_here"):
			var d: Vector3 = (p as Node3D).global_position - r.global_position
			if absf(d.y) < 0.9 and Vector2(d.x, d.z).length() < bd:
				bd = Vector2(d.x, d.z).length()
				best = p
		if best != null and bd > 0.25:
			var to: Vector3 = (best.global_position - r.global_position) * Vector3(1, 0, 1)
			r.move_and_collide(to.normalized() * minf(delta * 2.8, bd))
	var level: float = water_level(r.global_position + Vector3(0, 0.3, 0))
	if (level > r.global_position.y + 0.5 or r.global_position.y < ember.global_position.y - 2.2 and not r.staying) and ember.is_on_floor() and r.is_physics_processing():
		_wet_t += delta
		if _wet_t > 0.7:
			_wet_t = 0.0
			r.global_position = ember.global_position - ember.global_basis.z * 0.7 + Vector3(0, 0.2, 0)
			r.velocity = Vector3.ZERO
			Sfx.play("wisp", -12.0, 1.3)
	else:
		_wet_t = 0.0


## What they got up for is done: they may lie down again.
## A locked door that will not take a key before its time, and says why.
func not_before(d: StaticBody3D, ready_: Callable, why: String) -> void:
	for c in d.get_children():
		if c is Interactable:
			var it := c as Interactable
			var turn: Callable = it.action
			it.action = func() -> void:
				if it.enabled and not ready_.call():
					var ch: DoorLock = chains_on(d)
					if ch != null:
						ch.rattle()
					tell(why)
				else:
					turn.call()


func thank() -> void:
	if ally() != null:
		ally().let_go()


func ally() -> Raised:
	var ember: EmberPlayer = player()
	if ember == null or ember.raised == null or not is_instance_valid(ember.raised) or not ember.raised.is_in_group("raised"):
		return null
	return ember.raised


# ====================================================================== materials

func bark(wing: String) -> ShaderMaterial:
	return _mat("uwall_" + wing, func() -> ShaderMaterial:
		var w: Dictionary = LOOK[wing]
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/understair_wall.gdshader")
		for e: Array in [["dark", "dark"], ["light_", "light"], ["trim", "trim"], ["moss", "moss"], ["skin", "skin"], ["damp", "damp"], ["niches", "niches"], ["niche_low", "low"], ["lamp", "lamp"]]:
			m.set_shader_parameter(e[0], w[e[1]])
		return m)


func rings(wing: String, heart: Vector2, _width: float = 0.42) -> ShaderMaterial:
	var w: Dictionary = LOOK[wing]
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/understair_floor.gdshader")
	for e: Array in [["dark", "f_dark"], ["light_", "f_light"], ["inlay", "inlay"], ["moss", "moss"], ["laid", "laid"], ["damp", "f_damp"], ["dust", "dust"]]:
		m.set_shader_parameter(e[0], w[e[1]])
	m.set_shader_parameter("heart", heart)
	m.set_shader_parameter("turn", 0.0 if int(w["laid"]) == 2 else fposmod(heart.x * 0.37 + heart.y * 0.11, 0.24) - 0.12)
	return m


func _underneath(laid: int) -> int:
	return 1 if laid == 6 else (3 if laid == 4 else 0)


func wood(wing: String = "well") -> ShaderMaterial:
	return _mat("ucut_" + wing, func() -> ShaderMaterial:
		var w: Dictionary = LOOK[wing]
		var a: Color = (w["f_light"] as Color).lerp(w["f_dark"], 0.35)
		return Mats.toon(a, {"color2": (w["f_light"] as Color).lerp(w["trim"], 0.25), "gradient": 1.0, "outline": 0.012, "grain": 0.32, "grain_scale": 3.4, "shade_soft": 0.12}))


## Dressed stone and brickwork. Said outright, because brick is the colour of planks, and by its colour alone it was drawn as planks.
func stone(wing: String) -> ShaderMaterial:
	return _mat("ustone_" + wing, func() -> ShaderMaterial:
		var w: Dictionary = LOOK[wing]
		var a: Color = (w["f_light"] as Color).lerp(w["f_dark"], 0.35)
		var o := {"color2": (w["f_light"] as Color).lerp(w["trim"], 0.25), "gradient": 1.0, "outline": 0.012, "grain": 0.32, "grain_scale": 3.4, "shade_soft": 0.12, "kind": "stone"}
		if wing == "brick":
			o.merge({"kind": "masonry", "unit": 0.30, "color2": (w["f_light"] as Color).lerp(w["trim"], 0.12)}, true)
		return Mats.toon(a, o))


func wax() -> ShaderMaterial:
	return _mat("wax", func() -> ShaderMaterial: return Mats.toon(Color(0.74, 0.62, 0.42), {"color2": Color(0.95, 0.88, 0.70), "gradient": 1.0, "outline": 0.010, "spec": 0.35, "shade_soft": 0.25, "emission": Color(0.05, 0.035, 0.015)}))


func soft(c: Color, glow: float = 0.0) -> ShaderMaterial:
	return _mat("soft%s_%d" % [c.to_html(), int(glow * 100.0)], func() -> ShaderMaterial: return Mats.toon(c, {"color2": c.lightened(0.2), "gradient": 1.0, "outline": 0.008, "grain": 0.25, "grain_scale": 6.0, "shade_soft": 0.15, "double_sided": true, "emission": c * glow}))


## The coursing does not meet itself where it comes round to the east: a pilaster stands there, and goes up into the vault.
func _grow_wall(room: Room) -> void:
	super(room)
	var r := room as Cell
	var e: Vector2 = r.edge(0.0)
	for o: Dictionary in r.openings:
		if str(o["side"]) == "e" and absf(e.y - float(o["g"])) < float(o["w"]) + 0.6:
			return
	var hw: float = r.h if r.tube else r.h * 0.60
	var pts := PackedVector3Array([Vector3(e.x - 0.12, r.c.y - 0.05, e.y), Vector3(e.x - 0.14, r.c.y + 0.4, e.y), Vector3(e.x - 0.14, r.c.y + hw * 0.5, e.y), Vector3(e.x - 0.14, r.c.y + hw, e.y)])
	var rad: Array = [0.52, 0.34, 0.28, 0.30]
	if not r.tube:
		for k in range(1, 9):
			var phi: float = PI * 0.5 * k / 8.0
			var f: float = cos(phi) * (1.0 - 0.16 / maxf(r.rx, r.rz))
			pts.append(Vector3(r.c.x + (e.x - r.c.x) * f, r.c.y + hw + (r.h - hw) * sin(phi) - 0.06, r.c.z + (e.y - r.c.z) * f))
			rad.append(0.27 - 0.012 * k)
	_part(r.node, MeshKit.tube(pts, rad, 8), stone(r.wing), Vector3.ZERO)


# ====================================================================== furniture

func _part(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3, scl: Vector3 = Vector3.ONE, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi: MeshInstance3D = super(parent, mesh, mat, pos, scl)
	if rot != Vector3.ZERO:
		mi.rotation = rot
	return mi


func _light(pos: Vector3, c: Color, energy: float, reach: float, parent: Node3D = null) -> OmniLight3D:
	return super(pos, c, energy * 0.78, reach, parent)


## Only what is next door is drawn; the great stair, which looks into everything, looks no further than its own doors.
func _find_near(r: Room) -> void:
	r.near = {r.id: true}
	for n1 in r.next:
		r.near[n1] = true
		if not n1.begins_with("well") or r.id.begins_with("well"):
			for n2 in R(n1).next:
				if n2.begins_with("well") or not r.id.begins_with("well"):
					r.near[n2] = true


## A flat shape cut out of a plate, facing both ways.
func _plate_mesh(poly: PackedVector2Array, thick: float) -> ArrayMesh:
	var a := PackedVector3Array()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tri: PackedInt32Array = Geometry2D.triangulate_polygon(poly)
	for side: float in [1.0, -1.0]:
		for i in range(0, tri.size(), 3):
			var p: Array = [poly[tri[i]], poly[tri[i + 1]], poly[tri[i + 2]]]
			var ccw: bool = ((p[1] as Vector2) - (p[0] as Vector2)).cross((p[2] as Vector2) - (p[0] as Vector2)) > 0.0
			if ccw == (side > 0.0):
				p.reverse()
			for q: Vector2 in p:
				st.set_normal(Vector3(0, 0, side))
				st.set_uv(Vector2(0.5, 0.5))
				st.add_vertex(Vector3(q.x, q.y, side * thick * 0.5))
	for i in poly.size():
		var p: Vector2 = poly[i]
		var q: Vector2 = poly[(i + 1) % poly.size()]
		var n := Vector3((q - p).y, -(q - p).x, 0).normalized()
		a = PackedVector3Array([Vector3(p.x, p.y, thick * 0.5), Vector3(q.x, q.y, thick * 0.5), Vector3(q.x, q.y, -thick * 0.5), Vector3(p.x, p.y, -thick * 0.5)])
		var out_: bool = n.dot(Vector3((p + q).x, (p + q).y, 0)) > 0.0
		for t: int in ([0, 2, 1, 0, 3, 2] if out_ else [0, 1, 2, 0, 2, 3]):
			st.set_normal(n if out_ else -n)
			st.set_uv(Vector2(0.5, 0.5))
			st.add_vertex(a[t])
	return st.commit()


## The outline of an arch: w wide, straight to `shoulder`, and h high.
static func arch_poly(w: float, shoulder: float, h: float) -> PackedVector2Array:
	var out := PackedVector2Array([Vector2(-w * 0.5, 0), Vector2(w * 0.5, 0)])
	for k in 13:
		var a: float = PI * k / 12.0
		out.append(Vector2(cos(a) * w * 0.5, shoulder + sin(a) * (h - shoulder)))
	return out


## Daylight in an arched doorway, with stones round it. `t` stands on the sill, looking out of the wall.
func lit_arch(t: Transform3D, w: float, h: float, c: Color, wing: String) -> void:
	var hold := Node3D.new()
	hold.transform = t
	_root.add_child(hold)
	_part(hold, _plate_mesh(arch_poly(w, h * 0.6, h), 0.06), glow_mat("day" + c.to_html(), c, 0.9), Vector3.ZERO)
	var list: Array = []
	for k in 13:
		var a: float = PI * k / 12.0
		list.append([MeshKit.round_box(Vector3(0.46, w * 0.20, 0.42), 0.06, 0.05, k % 5), Transform3D(Basis(Vector3.BACK, a), Vector3(cos(a) * (w * 0.5 + 0.18), h * 0.6 + sin(a) * (h * 0.4 + 0.18), 0.12))])
	for sx: float in [-1.0, 1.0]:
		for y in int(h * 0.6 / 0.42) + 1:
			list.append([MeshKit.round_box(Vector3(0.48, 0.40, 0.44), 0.06, 0.05, y), Transform3D(Basis.IDENTITY, Vector3(sx * (w * 0.5 + 0.20), 0.2 + y * 0.42, 0.12))])
	_part(hold, bunch(list), stone(wing), Vector3.ZERO)


## A lantern on a bracket.
func sconce(r: Room, a: float, y: float, energy: float = 1.8, reach: float = 8.0) -> void:
	var hold := Node3D.new()
	hold.transform = wall_spot(r, a, 0.45, y)
	_root.add_child(hold)
	var c: Color = LOOK[r.wing]["lamp"]
	_part(hold, MeshKit.tube(MeshKit.bezier(Vector3(0, -0.2, -0.5), Vector3(0, 0.35, -0.35), Vector3(0, 0.55, 0.0), Vector3(0, 0.36, 0.14), 7), _same(0.032, 8), 6), iron(), Vector3.ZERO)
	_part(hold, MeshKit.column([[-0.22, 0.05, 0.05], [-0.18, 0.13, 0.13], [-0.14, 0.13, 0.13]], 6), iron(), Vector3(0, 0, 0.14))
	_part(hold, MeshKit.column([[0.16, 0.17, 0.17], [0.20, 0.16, 0.16], [0.32, 0.03, 0.03]], 6), iron(), Vector3(0, 0, 0.14))
	_part(hold, MeshKit.column([[-0.14, 0.10, 0.10], [0.16, 0.13, 0.13]], 6, false, false), glow_mat("pane" + r.wing, c, 0.85), Vector3(0, 0, 0.14))
	for k in 6:
		var o := Vector3(cos(TAU * k / 6.0), 0, sin(TAU * k / 6.0))
		_part(hold, MeshKit.tube(PackedVector3Array([o * 0.112 + Vector3(0, -0.15, 0.14), o * 0.142 + Vector3(0, 0.17, 0.14)]), [0.012, 0.012], 4), iron(), Vector3.ZERO)
	_light(hold.transform * Vector3(0, 0.3, 0.9), c, energy, reach)


## A stone tablet leaning on its own foot, with a border and what is left of some lettering.
func carving(pos: Vector3, yaw: float, text: Variant, prompt: String = "Read the stone", reach: float = 2.2) -> Interactable:
	var n := StaticBody3D.new()
	n.position = pos
	n.rotation.y = yaw
	_root.add_child(n)
	var s: ShaderMaterial = stone(_wing())
	_part(n, MeshKit.round_box(Vector3(1.10, 0.22, 0.52), 0.05, 0.05, int(pos.x)), s, Vector3(0, 0.11, 0))
	var face := Node3D.new()
	face.position = Vector3(0, 0.18, 0.04)
	face.rotation.x = -0.12
	n.add_child(face)
	_part(face, _plate_mesh(arch_poly(0.90, 1.0, 1.26), 0.15), s, Vector3.ZERO)
	var edge := PackedVector3Array([Vector3(-0.44, 0.02, 0)])
	for k in 13:
		var a: float = PI - PI * k / 12.0
		edge.append(Vector3(cos(a) * 0.44, 1.0 + sin(a) * 0.25, 0))
	edge.append(Vector3(0.44, 0.02, 0))
	_part(face, MeshKit.tube(edge, _same2(Vector2(0.055, 0.10), edge.size()), 7, Vector3.BACK), s, Vector3.ZERO)
	_part(face, MeshKit.round_box(Vector3(0.72, 0.80, 0.03), 0.02, 0.01), sign_wood(), Vector3(0, 0.52, 0.065))
	for k in 5:
		_part(face, MeshKit.round_box(Vector3(0.52 - 0.14 * absf(sin(k * 2.0)), 0.026, 0.012), 0.006), soot_mat(), Vector3(-0.02, 0.80 - k * 0.13, 0.085))
	WorldProps.collider(n, Vector3(0.95, 1.3, 0.4), Vector3(0, 0.65, 0))
	var it := Interactable.new(prompt, reach, func() -> void: tell(text.call() if text is Callable else str(text)))
	it.position = Vector3(0, 1.0, 0.6)
	n.add_child(it)
	return it


func candles(pos: Vector3, n: int, seed_: int, wing: String = "well", light_: bool = true) -> void:
	var g := RandomNumberGenerator.new()
	g.seed = seed_
	var list: Array = []
	var fires: Array = []
	for i in n:
		var a: float = i * 2.4
		var rad: float = 0.13 * sqrt(float(i))
		var h: float = g.randf_range(0.12, 0.42)
		var p := Vector3(cos(a) * rad, 0, sin(a) * rad)
		list.append([MeshKit.column([[0.0, 0.10, 0.10], [0.03, 0.06, 0.06], [h, 0.05, 0.05], [h + 0.01, 0.03, 0.03]], 8), Transform3D(Basis.IDENTITY, p)])
		fires.append([MeshKit.tube(PackedVector3Array([Vector3.ZERO, Vector3(0.004, 0.05, 0), Vector3(0, 0.13, 0)]), [0.014, 0.024, 0.002], 6), Transform3D(Basis.IDENTITY, p + Vector3(0, h, 0))])
	_part(_root, bunch(list), wax(), pos)
	var c: Color = LOOK[wing]["lamp"]
	_part(_root, bunch(fires), glow_mat("wick" + wing, c.lerp(Color.WHITE, 0.4), 1.6), pos)
	if light_:
		_light(pos + Vector3(0, 0.9, 0), c, 1.2, 5.0)


## A stone box with a lid, for one.
func tomb(pos: Vector3, yaw: float, wing: String, carved: String = "", solid: bool = true) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.position = pos
	b.rotation.y = yaw
	_root.add_child(b)
	var s: ShaderMaterial = stone(wing)
	_part(b, MeshKit.round_box(Vector3(2.3, 0.18, 1.15), 0.05, 0.03), s, Vector3(0, 0.09, 0))
	_part(b, MeshKit.round_box(Vector3(2.0, 0.62, 0.86), 0.05, 0.03), s, Vector3(0, 0.45, 0))
	_part(b, MeshKit.round_box(Vector3(2.25, 0.16, 1.08), 0.05, 0.03, 4), s, Vector3(0, 0.82, 0))
	for sx: float in [-0.66, 0.0, 0.66]:
		for sz: float in [-1.0, 1.0]:
			_part(b, MeshKit.shield_face(0.20, 0.18, 0.18, 0.02), soft(LOOK[wing]["trim"]), Vector3(sx, 0.45, sz * 0.435), Vector3.ONE, Vector3(0, 0.0 if sz > 0.0 else PI, 0))
	if carved != "":
		var f := UnderStairFolk.new(carved, 0.9)
		f.rotation = Vector3(-PI * 0.5, PI * 0.5, 0)
		f.position = Vector3(0.85, 0.96, 0)
		f.scale = Vector3(1, 1, 0.7)
		b.add_child(f)
	if solid:
		WorldProps.collider(b, Vector3(2.2, 0.92, 1.05), Vector3(0, 0.46, 0))
	return b


## A gravestone or two, a heap, a bunch of bones: what lies about.
func bones(pos: Vector3, seed_: int, n: int = 7) -> void:
	var g := RandomNumberGenerator.new()
	g.seed = seed_
	var list: Array = []
	for i in n:
		var ln: float = g.randf_range(0.22, 0.46)
		var bone: ArrayMesh = MeshKit.tube(PackedVector3Array([Vector3(-ln * 0.5, 0, 0), Vector3(-ln * 0.42, 0, 0), Vector3(0, 0.01, 0), Vector3(ln * 0.42, 0, 0), Vector3(ln * 0.5, 0, 0)]), [0.030, 0.045, 0.022, 0.045, 0.030], 7)
		list.append([bone, Transform3D(Basis.from_euler(Vector3(g.randf_range(-0.2, 0.2), g.randf() * TAU, g.randf_range(-0.2, 0.2))), Vector3(g.randf_range(-0.5, 0.5), 0.04 + 0.05 * (i % 3), g.randf_range(-0.5, 0.5)))])
	_part(_root, bunch(list), soft(Color(0.80, 0.77, 0.70)), pos)


## Roots come through a roof or a wall.
func roots_in(r: Room, n: int, long: float, seed_: int) -> void:
	hanging(r, n, long, seed_)


func hanging_cloth(r: Room, a: float, y: float, w: float, h: float, _charge: String = "", c1: Color = Color(-1, 0, 0), _c2: Color = Color(-1, 0, 0)) -> Node3D:
	var hold := Node3D.new()
	hold.transform = wall_spot(r, a, 0.42, y)
	_root.add_child(hold)
	var c: Color = c1 if c1.r >= 0.0 else LOOK[r.wing]["c1"]
	_part(hold, rag_mesh(w, h, c, LOOK[r.wing]["trim"], int(a * 100.0) + int(r.sd * 10.0)), painted("cloth", {"grain": 0.0}), Vector3.ZERO)
	_part(hold, MeshKit.tube(PackedVector3Array([Vector3(-w * 0.56, 0.03, 0), Vector3(w * 0.56, 0.0, 0)]), [0.05, 0.05], 7), brass(), Vector3.ZERO)
	return hold


## A loculus: one lid in a wall, with an epitaph on it.
func lid(parent: Node3D, pos: Vector3, wing: String, seed_: int, size: Vector2 = Vector2(1.15, 0.72)) -> MeshInstance3D:
	_part(parent, _box(Vector3(size.x + 0.02, size.y + 0.02, 0.05)), soot_mat(), pos + Vector3(0, 0, -0.06))
	var m := _part(parent, MeshKit.round_box(Vector3(size.x, size.y, 0.12), 0.035, 0.02, seed_), stone(wing), pos)
	_part(m, MeshKit.round_box(Vector3(size.x * 0.76, size.y * 0.52, 0.02), 0.01, 0.01), sign_wood(), Vector3(0, 0.02, 0.065))
	for k in 3:
		_part(m, MeshKit.round_box(Vector3(size.x * (0.55 - 0.10 * absf(sin(seed_ + k * 2.0))), 0.022, 0.012), 0.005), soot_mat(), Vector3(0, 0.12 - k * 0.09, 0.08))
	return m


func dress_room(id: String, n: int, avoid: Array = []) -> void:
	var r: Room = enter(id)
	var g := RandomNumberGenerator.new()
	g.seed = hash(id)
	for i in n:
		var a := 0.0
		var good := false
		for tries in 12:
			a = TAU * (i + g.randf_range(0.15, 0.85)) / n
			var e: Vector2 = r.edge(a)
			good = true
			for o: Dictionary in r.openings:
				if _faces(r, o, e) and absf(_along(o, e) - float(o["g"])) < float(o["w"]) + 1.3:
					good = false
			for v: Vector3 in avoid:
				if Vector2(v.x, v.z).distance_to(e) < 2.4:
					good = false
			if good:
				break
		if not good:
			continue
		var t: Transform3D = wall_spot(r, a, 0.9, 0.0)
		match i % 4:
			0, 2:
				sconce(r, a, g.randf_range(2.4, 2.8))
			1:
				match r.wing:
					"garden", "root":
						root(MeshKit.bezier(t * Vector3(0, 3.6, -0.9), t * Vector3(0.4, 2.4, 0.1), t * Vector3(-0.5, 1.0, 0.0), t * Vector3(0.5, -0.1, 0.7), 8), 0.20, 0.05, r.wing)
					"bone", "bier", "sleep", "well":
						candles(t.origin, g.randi_range(5, 9), g.randi(), r.wing, false)
						bones(t * Vector3(0.7, 0, 0.1), g.randi())
					_:
						hanging_cloth(r, a, 3.9, g.randf_range(1.3, 1.9), g.randf_range(2.2, 2.9))
			_:
				if r.wing in ["street", "house", "works", "brick"]:
					barrel(t.origin, g.randf_range(0.8, 1.0))
				else:
					heap(t.origin, 0.8, 7, g.randi(), r.wing)


# ====================================================================== who is about

func _spawn(kind: String, at: Vector3) -> Array:
	return super(kind, at)


## These halls are wide: the great ones keep to nearly the whole of the floor, and see her from the far end of it.
func _great_one(kind: String, at: Vector3) -> FoeElite:
	var e: FoeElite = super(kind, at)
	var id: String = room_at(at)
	if id != "":
		var r: Room = R(id)
		e.roam = maxf(e.roam, minf(minf(r.rx, r.rz) - 1.5 - Vector2(at.x - r.c.x, at.z - r.c.z).length(), 12.0))
		e.leash = maxf(e.leash, 18.0)
	return e
