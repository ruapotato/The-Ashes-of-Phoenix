class_name AshFire
extends StaticBody3D
## One of the four road-fires of the Ashlands: an iron basket on a stone foot. Fire lights it (a bolt, a burst, the egg
## hatching). Only one burns at a time: the ash goes to the new one, and the old one has nothing to say about it.

var i := 0
var lit := false
var _flames: Node3D
var _light: OmniLight3D
var _sparks: CPUParticles3D
var _t := 0.0
var _land: Node3D


func _init(land: Node3D, index: int) -> void:
	_land = land
	i = index
	name = "Fire%d" % i
	add_to_group("flare_target")
	set_meta("nobake", true)
	var foot: Mesh = CanyonKit.weathered(MeshKit.column([[-0.8, 1.25, 1.25], [0.12, 1.15, 1.15], [0.22, 0.95, 0.95], [0.50, 0.90, 0.90], [0.60, 0.62, 0.62], [1.55, 0.50, 0.50], [1.70, 0.70, 0.70], [1.86, 0.66, 0.66]], 14), 0.06, Vector3(i * 9.0, 0, 0), 2.0)
	WorldProps.part(self, foot, AshKit.mat("smooth"))
	# as many notches as it is along the road
	for k in i + 1:
		WorldProps.box(self, Vector3(0.09, 0.42, 0.10), Vector3((k - i * 0.5) * 0.17, 1.12, 0.54), AshKit.mat("dark"), Vector3.ZERO, false, 0.0)
	for k2 in 9:
		var a: float = TAU * k2 / 9.0
		var o := Vector3(cos(a), 0, sin(a))
		WorldProps.part(self, MeshKit.tube(PackedVector3Array([o * 0.26 + Vector3(0, 1.84, 0), o * 0.52 + Vector3(0, 2.08, 0), o * 0.60 + Vector3(0, 2.46, 0), o * 0.70 + Vector3(0, 2.66, 0)]), [0.035, 0.032, 0.030, 0.014], 5), AshKit.mat("iron"))
	for e: Array in [[2.10, 0.525], [2.42, 0.595]]:
		WorldProps.part(self, MeshKit.ring(e[1], e[1], Vector2(0.030, 0.035), 20, 5), AshKit.mat("iron"), Vector3(0, e[0], 0))
	for k3 in 6:                                          # what is laid ready in it
		var a2: float = k3 * 1.05
		WorldProps.part(self, MeshKit.tube(PackedVector3Array([Vector3(cos(a2), 0, sin(a2)) * 0.42 + Vector3(0, 2.00 + 0.05 * k3, 0), Vector3(cos(a2 + 2.6), 0, sin(a2 + 2.6)) * 0.42 + Vector3(0, 2.12 + 0.06 * k3, 0)]), [0.075, 0.06], 7), AshKit.mat("char_small"))
	WorldProps.bake(self)
	WorldProps.cyl(self, 1.1, 1.0, Vector3(0, -0.8, 0))
	WorldProps.cyl(self, 0.62, 2.5)
	_flames = Node3D.new()
	_flames.position.y = 2.12
	_flames.visible = false
	add_child(_flames)
	for k4 in 9:
		var a3: float = k4 * 2.4
		var tall: float = [1.55, 1.05, 1.25, 0.8, 0.95, 0.7, 0.62, 0.86, 0.55][k4]
		var from := Vector3(cos(a3), 0, sin(a3)) * (0.0 if k4 == 0 else 0.14 + 0.03 * k4)
		var lean := Vector3(cos(a3), 0, sin(a3)) * 0.16
		var tongue := WorldProps.part(_flames, MeshKit.tube(MeshKit.bezier(from, from + lean + Vector3(0, tall * 0.35, 0), from - lean * 0.7 + Vector3(0, tall * 0.7, 0), from * 0.3 + Vector3(0, tall, 0), 7), MeshKit.taper(8, Vector2(0.10, 0.10), Vector2(0.19, 0.19) * (0.6 + tall * 0.4), 0.3), 8), WorldProps._fire_mat("flame"))
		tongue.set_meta("nobake", true)
		tongue.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tongue.set_instance_shader_parameter("fire_phase", k4 * 1.9 + i)
	_light = OmniLight3D.new()
	_light.light_color = Color(1.0, 0.56, 0.22)
	_light.light_energy = 0.0
	_light.omni_range = 19.0
	_light.position.y = 3.3
	add_child(_light)
	_sparks = FoeKit.motes(Color(1.0, 0.55, 0.16), 22, 2.6, 0.07, 1.8)
	_sparks.position.y = 2.7
	_sparks.gravity = Vector3(0, 0.8, 0)
	add_child(_sparks)
	WorldProps.plaque(self, Vector3(0, 1.2, 0.9), "Look at the road-fire", func() -> String:
		if lit:
			return "It is burning well. Every flake of ash for a long way round has turned its thin edge toward it, the way grass turns to the sun."
		return "An iron basket, laid ready, on a foot of stone. %s cut in it, for travellers coming along the road in the dark.\n\nIt has been out for a long time. It only wants fire." % ["One notch is", "Two notches are", "Three notches are", "Four notches are"][i], 2.6)


func on_flare(at: Vector3) -> void:
	if not lit and at.distance_to(global_position + Vector3(0, 1.7, 0)) < 3.4:
		_land.call("light", i)


func burn(on: bool, quiet: bool = false) -> void:
	lit = on
	_flames.visible = on
	if is_inside_tree():
		_sparks.emitting = on
	if on and not quiet:
		_flames.scale = Vector3.ONE * 0.1
		create_tween().tween_property(_flames, "scale", Vector3.ONE, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		Sfx.play("flare", -3.0, 0.8)


func _ready() -> void:
	_sparks.emitting = lit


func _process(delta: float) -> void:
	_t += delta
	var want: float = (4.2 + 0.7 * sin(_t * 9.0) + 0.5 * sin(_t * 23.0)) if lit else 0.0
	_light.light_energy = lerpf(_light.light_energy, want, 1.0 - exp(-10.0 * delta))
	_light.visible = _light.light_energy > 0.02
