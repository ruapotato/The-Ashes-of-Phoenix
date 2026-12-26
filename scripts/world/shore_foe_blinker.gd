class_name ShoreFoeBlinker
extends FoeKit
## A blinker: a jelly as big as a hat box that comes and goes like a lamp somebody cannot make up their mind about.
## Alight, it stings. Dark, it is only wet. It drifts a slow ring of its own and has no interest in anyone; the thing
## is to count. (A burst of fire from a bank close by will put one out for good.)

const LIT := 1.9
const DIM := 2.3

var ring := 2.2
var beat := 0.0
var _bell: Node3D
var _skin2: StandardMaterial3D
var _arms: Array[Node3D] = []
var _light: OmniLight3D
var _told := false


func _init(p_ring: float = 2.2, tint: Color = Color(0.45, 0.80, 1.0)) -> void:
	super()
	ring = p_ring
	hp = 1
	collision_layer = 0
	collision_mask = 0
	stones = Vector2i(1, 2)
	heart_chance = 0.2
	_skin2 = StandardMaterial3D.new()
	_skin2.albedo_color = Color(tint, 0.42)
	_skin2.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_skin2.cull_mode = BaseMaterial3D.CULL_DISABLED
	_skin2.emission_enabled = true
	_skin2.emission = tint
	_skin2.rim_enabled = true
	_skin2.rim = 1.0
	_bell = pivot(body, Vector3.ZERO)
	part(_bell, WorldProps.mesh("blinker_bell", func() -> Mesh:
		return MeshKit.tube(PackedVector3Array([Vector3(0, 0.44, 0), Vector3(0, 0.40, 0), Vector3(0, 0.26, 0), Vector3(0, 0.06, 0), Vector3(0, -0.10, 0), Vector3(0, -0.12, 0), Vector3(0, -0.02, 0), Vector3(0, 0.16, 0)]), [0.03, 0.20, 0.40, 0.50, 0.47, 0.42, 0.36, 0.05], 20)), _skin2)
	var core := Mats.toon(tint.lightened(0.5), {"emission": tint * 1.2, "outline": 0.0})
	for k in 4:
		var a: float = TAU * k / 4.0
		part(_bell, WorldProps.ball(), core, Vector3(sin(a) * 0.12, 0.20, cos(a) * 0.12), Vector3(0.09, 0.05, 0.09))
	for k2 in 7:
		var a2: float = TAU * k2 / 7.0
		var arm: Node3D = pivot(_bell, Vector3(sin(a2) * 0.30, -0.06, cos(a2) * 0.30))
		var l: float = 0.9 + 0.5 * float(k2 % 3)
		part(arm, WorldProps.mesh("blinker_arm_%d" % (k2 % 3), func() -> Mesh:
			return MeshKit.tube(MeshKit.bezier(Vector3.ZERO, Vector3(0.10, -l * 0.3, 0), Vector3(-0.12, -l * 0.7, 0.05), Vector3(0.04, -l, 0), 9), [0.030, 0.028, 0.034, 0.026, 0.030, 0.022, 0.024, 0.016, 0.014, 0.006], 5)), _skin2)
		_arms.append(arm)
	_light = OmniLight3D.new()
	_light.light_color = tint
	_light.omni_range = 7.0
	add_child(_light)
	beat = rng.randf() * (LIT + DIM)


func lit() -> bool:
	return fposmod(beat, LIT + DIM) < LIT


func think(delta: float, ember: EmberPlayer, _to: Vector3, _dist: float) -> void:
	beat += delta
	global_position = home + Vector3(sin(t * 0.32) * ring, sin(t * 0.8) * 0.35, cos(t * 0.32) * ring)
	if lit() and ember.swimming and (ember.global_position + Vector3(0, 0.95, 0)).distance_to(global_position) < 1.15:
		if strike(ember, global_position) == "hit":
			Sfx.play("ring", -4.0, 1.9)
			if not GameState.flag("sh_stung"):
				GameState.flags["sh_stung"] = true
				GameState.show_message("Flick: \"OW. Okay. When it's lit, it's cross. When it's dark, it's jelly. Go when it's jelly.\"")


func pose(delta: float) -> void:
	var u: float = fposmod(beat, LIT + DIM)
	# it swells and flickers before it comes on, so the count can be seen
	var on: float = 1.0 if u < LIT else (0.35 * absf(sin(u * 16.0)) if u > LIT + DIM - 0.7 else 0.05)
	_skin2.emission_energy_multiplier = near_to(_skin2.emission_energy_multiplier, on * 1.15 + 0.10, 10.0, delta)
	_light.light_energy = near_to(_light.light_energy, on * 2.2, 8.0, delta)
	var sq: float = sin(t * 2.2)
	_bell.scale = Vector3(1.0 + sq * 0.09, 1.0 - sq * 0.13, 1.0 + sq * 0.09)
	for i in _arms.size():
		_arms[i].rotation = Vector3(sin(t * 1.4 + i) * 0.25, 0, cos(t * 1.1 + i * 1.7) * 0.25)


func die_pose(k: float) -> void:
	body.scale = Vector3.ONE * (1.0 + k * 0.6) * maxf(0.02, 1.0 - k * k)
	_light.light_energy = (1.0 - k) * 3.0
