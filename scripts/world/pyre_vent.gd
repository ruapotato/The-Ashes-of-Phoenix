class_name PyreVent
extends Node3D
## A vent by the road: a crust with a throat in it. It mutters and brightens (that is the warning), roars for a second,
## and then has to get its breath back. The ring of black stones is as far as it reaches.

const TELL := 1.15
const ROAR := 0.95
const REACH := 1.55
const TALL := 4.2

var rest := 2.4
var phase := 0.0
var state := "rest"
var _t := 0.0
var _throat: ShaderMaterial
var _jet: Node3D
var _sparks: CPUParticles3D
var _light: OmniLight3D
var _pebbles: Array[MeshInstance3D] = []
var _steam: CPUParticles3D
var _done := false


func _init(p_rest: float = 2.4, p_phase: float = 0.0) -> void:
	rest = p_rest
	phase = p_phase
	_t = phase
	add_to_group("py_vent")
	_throat = Mats.toon(Color(1.0, 0.42, 0.08), {"emission": Color(0.5, 0.12, 0.01), "outline": 0.0, "grain": 0.6, "grain_scale": 3.0})
	WorldProps.part(self, WorldProps.mesh("py_vent", func() -> Mesh: return CanyonKit.weathered(CanyonKit.lathe([[-0.35, 1.35], [0.04, 1.12], [0.30, 0.74], [0.42, 0.52], [0.38, 0.40], [0.10, 0.34], [-0.3, 0.30]], 15), 0.12, Vector3(3, 0, 1), 3.0)), PyreKit.mat("rock_red"))
	WorldProps.part(self, MeshKit.column([[0.0, 0.42, 0.42], [0.14, 0.38, 0.38]], 12), _throat)
	for k in 13:
		var a: float = TAU * k / 13.0
		WorldProps.part(self, PyreKit._stone_mesh(k), PyreKit.mat("coals_black"), Vector3(cos(a) * (REACH + 0.22), 0.0, sin(a) * (REACH + 0.22)), Vector3.ONE * (0.13 + 0.06 * PyreKit.rnd(k * 3.0)), Vector3(k, a, 0.3))
	WorldProps.bake(self)
	for k2 in 5:
		_pebbles.append(WorldProps.part(self, PyreKit._stone_mesh(k2), PyreKit.mat("rock_plain"), Vector3(cos(k2 * 1.3) * 0.6, 0.38, sin(k2 * 1.3) * 0.6), Vector3.ONE * 0.075))
	_jet = Node3D.new()
	_jet.position.y = 0.3
	_jet.visible = false
	add_child(_jet)
	# many thin tongues, each its own height and lean, round a hot core; sparks go up with them
	for k3 in 13:
		var a3: float = k3 * 2.4
		var out_: float = 0.05 + 0.27 * sqrt(k3 / 13.0)
		var o := Vector3(cos(a3), 0, sin(a3)) * out_
		var tall: float = TALL * (1.0 - 0.62 * sqrt(k3 / 13.0)) * (0.86 + 0.28 * PyreKit.rnd(k3 * 5.0))
		var sway := Vector3(sin(k3 * 1.7), 0, cos(k3 * 2.3)) * 0.22
		var f := WorldProps.part(_jet, MeshKit.tube(MeshKit.bezier(o * 0.6, o * 1.5 + sway * 0.4 + Vector3(0, tall * 0.3, 0), o * 1.1 - sway * 0.7 + Vector3(0, tall * 0.68, 0), o * 1.7 + sway + Vector3(0, tall, 0), 9), MeshKit.taper(10, Vector2(0.07, 0.07), Vector2(0.17, 0.17) * (1.0 if k3 > 2 else 1.35), 0.22), 7), WorldProps._fire_mat("flame"))
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		f.set_instance_shader_parameter("fire_phase", k3 * 1.7)
	_sparks = PyreKit.motes(Color(1.0, 0.62, 0.22), 40, 7.5, 0.09, 0.8)
	_sparks.spread = 13.0
	_sparks.gravity = Vector3(0, -4.0, 0)
	_sparks.position.y = 0.6
	add_child(_sparks)
	_light = OmniLight3D.new()
	_light.light_color = Color(1.0, 0.5, 0.2)
	_light.light_energy = 0.0
	_light.omni_range = 8.0
	_light.position.y = 1.4
	add_child(_light)
	_steam = PyreKit.motes(Color(0.50, 0.46, 0.46), 22, 3.2, 0.42, 1.1)
	_steam.position.y = 0.6
	_steam.spread = 16.0
	add_child(_steam)


## Seconds until it next roars (0 while it does).
func until() -> float:
	match state:
		"tell":
			return TELL - _t
		"roar":
			return 0.0
	return rest - _t + TELL


func _physics_process(delta: float) -> void:
	var ember := get_tree().get_first_node_in_group("player") as EmberPlayer
	if ember == null or GameState.message_text != "":
		return
	_t += delta
	var d: Vector3 = ember.global_position - global_position
	var near: bool = d.length() < 34.0
	match state:
		"rest":
			_throat.set_shader_parameter("emission", Color(0.5, 0.12, 0.01))
			if _t >= rest:
				state = "tell"
				_t = 0.0
				if near:
					Sfx.play("wisp", -14.0 - d.length() * 0.5, 0.45)
		"tell":
			var k: float = _t / TELL
			_throat.set_shader_parameter("emission", Color(0.5, 0.12, 0.01).lerp(Color(4.2, 1.7, 0.35), k * k))
			_light.light_energy = 2.2 * k
			PyreKit.wake(_steam, true)
			for i in _pebbles.size():
				_pebbles[i].position.y = 0.38 + absf(sin(_t * 19.0 + i * 1.9)) * 0.22 * k
			if _t >= TELL:
				state = "roar"
				_t = 0.0
				_jet.visible = true
				PyreKit.wake(_sparks, true)
				if near:
					Sfx.play("flare", -9.0 - d.length() * 0.45, 0.6)
		"roar":
			var g: float = minf(1.0, _t / 0.10) * minf(1.0, (ROAR - _t) / 0.22)
			_jet.scale = Vector3(0.7 + 0.5 * g, maxf(0.02, g), 0.7 + 0.5 * g)
			_jet.rotation.y += delta * 3.0
			_light.light_energy = 5.0 * g
			if g > 0.5 and Vector2(d.x, d.z).length() < REACH and d.y > -1.0 and d.y < TALL:
				ember.hurt(1, global_position)
			if _t >= ROAR:
				state = "rest"
				_t = 0.0
				_jet.visible = false
				PyreKit.wake(_sparks, false)
				_light.light_energy = 0.0
				PyreKit.wake(_steam, false)
				for p in _pebbles:
					p.position.y = 0.38


## Rocks coming down over the road, one after another. Pebbles and dust run down first, and a shadow grows where the big one
## is going to land; then it lands there, and bounces away over the edge.
class Falls extends Node3D:
	const WARN := 1.25
	const DROP := 0.62
	const AWAY := 1.0

	var top := Vector3.ZERO              # where it starts, where it lands, where it goes (all in the world)
	var land := Vector3.ZERO
	var off := Vector3.ZERO
	var rest := 2.6
	var state := "rest"
	var ponks := 0
	var _t := 0.0
	var _rock: MeshInstance3D
	var _shadow: MeshInstance3D
	var _grit: CPUParticles3D

	func _init(p_top: Vector3, p_land: Vector3, p_off: Vector3, p_rest: float, p_phase: float) -> void:
		top = p_top
		land = p_land
		off = p_off
		rest = p_rest
		_t = p_phase
		add_to_group("py_falls")
		_rock = WorldProps.part(self, PyreKit._stone_mesh(int(absf(land.x))), PyreKit.mat("rock_red"), top, Vector3.ONE * 0.82)
		_rock.visible = false
		_shadow = FoeKit.blot(Color(0.02, 0.01, 0.02, 0.62))
		add_child(_shadow)
		_shadow.visible = false
		_grit = PyreKit.motes(Color(0.46, 0.38, 0.35), 34, 1.2, 0.16, 1.5)
		_grit.gravity = Vector3(0, -7.5, 0)
		_grit.emission_sphere_radius = 0.7
		_grit.position = top.lerp(land, 0.12)
		add_child(_grit)

	func _ready() -> void:
		var n := Vector3.UP
		var q := PhysicsRayQueryParameters3D.create(land + Vector3(0, 1.5, 0), land - Vector3(0, 2.0, 0), 1)
		await get_tree().physics_frame
		var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(q)
		if not hit.is_empty():
			n = hit["normal"]
			land = hit["position"]
		FoeKit.lay(_shadow, {"position": land, "normal": n}, 0.1, 0.07)

	func _physics_process(delta: float) -> void:
		var ember := get_tree().get_first_node_in_group("player") as EmberPlayer
		if ember == null or GameState.message_text != "":
			return
		_t += delta
		var d: Vector3 = ember.global_position - land
		var far: float = d.length()
		match state:
			"rest":
				if _t >= rest:
					state = "warn"
					_t = 0.0
					PyreKit.wake(_grit, true)
					_shadow.visible = true
					if far < 32.0:
						Sfx.play("rustle", -9.0 - far * 0.4, 0.6)
			"warn":
				_size_shadow(lerpf(0.25, 1.35, _t / WARN))
				if _t >= WARN:
					state = "drop"
					_t = 0.0
					_rock.visible = true
			"drop":
				var k: float = _t / DROP
				_rock.global_position = Vector3(lerpf(top.x, land.x, k), lerpf(top.y, land.y + 0.5, k * k), lerpf(top.z, land.z, k))
				_rock.rotation += Vector3(7.0, 3.0, 1.0) * delta
				if k >= 1.0:
					state = "away"
					_t = 0.0
					PyreKit.wake(_grit, false)
					_shadow.visible = false
					FoeKit.puff_in(self, land + Vector3(0, 0.3, 0), Color(0.50, 0.44, 0.42), 20, 3.0, 0.42)
					if far < 32.0:
						Sfx.play("stone", -6.0 - far * 0.5, 0.75)
					_strike(ember, d, 1.75)
			"away":
				var k2: float = _t / AWAY
				var p: Vector3 = land.lerp(off, k2) + Vector3(0, 0.5 + sin(minf(1.0, k2 * 1.4) * PI) * 1.5, 0)
				_rock.global_position = p
				_rock.rotation += Vector3(9.0, 2.0, 0.0) * delta
				if k2 < 0.5:
					_strike(ember, ember.global_position + Vector3(0, 0.6, 0) - p, 1.05)
				if k2 >= 1.0:
					state = "rest"
					_t = 0.0
					_rock.visible = false

	func _size_shadow(r: float) -> void:
		var b: Basis = _shadow.global_basis.orthonormalized()
		_shadow.global_basis = b.scaled_local(Vector3.ONE * r)

	func _strike(ember: EmberPlayer, d: Vector3, r: float) -> void:
		if d.length() > r or ember._invuln > 0.0:
			return
		if GameState.flag("py_hat"):
			ponks += 1
			ember._invuln = 0.6
			Sfx.play("block", -5.0, 1.8)
			GameState.toast("Ponk.")
			return
		ember.hurt(1, land)
