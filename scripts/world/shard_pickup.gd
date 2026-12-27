class_name ShardPickup
extends Node3D
## An ember shard lying where something left it: a splinter of glowing glass, turning a little above the ground. She has it
## when she walks up to it. Until then it stays (GameState.flags["left_<id>"] remembers it).

signal taken

var id := ""
var _t := 0.0
var _gem: MeshInstance3D
var _light: OmniLight3D
var _gone := false

static var _mat: ShaderMaterial


func _init(p_id: String) -> void:
	id = p_id
	if _mat == null:
		_mat = Mats.toon(Color(1.0, 0.46, 0.10), {"color2": Color(1.0, 0.86, 0.42), "gradient": 1.0, "emission": Color(1.5, 0.52, 0.08), "spec": 1.0, "rim": 0.8, "rim_color": Color(1.0, 0.85, 0.5), "outline": 0.008, "outline_color": Color(0.32, 0.05, 0.01)})
	_gem = MeshInstance3D.new()
	_gem.mesh = WorldProps.mesh("ember_shard", func() -> Mesh: return MeshKit.gem(5, 0.42, 0.75, 1.25, 0.10))
	_gem.material_override = _mat
	_gem.scale = Vector3(0.12, 0.17, 0.10)
	add_child(_gem)
	_light = OmniLight3D.new()
	_light.light_color = Color(1.0, 0.55, 0.18)
	_light.light_energy = 1.1
	_light.omni_range = 2.6
	_light.position.y = 0.5
	add_child(_light)


func _process(delta: float) -> void:
	if _gone:
		return
	_t += delta
	# it settles from where the bird's feet were
	var drop: float = clampf(_t / 0.6, 0.0, 1.0)
	_gem.position.y = lerpf(0.95, 0.48, drop * drop) + sin(_t * 2.4) * 0.05 * drop
	_gem.rotation = Vector3(0.16, _t * 1.5, 0.10)
	_light.light_energy = 1.1 + 0.25 * sin(_t * 5.0)
	var who := get_tree().get_first_node_in_group("player") as EmberPlayer
	if who != null and _t > 0.5 and not who.frozen and GameState.message_text == "" and who.global_position.distance_to(global_position) < 1.0:
		take()


func take() -> void:
	if _gone:
		return
	_gone = true
	GameState.flags.erase("left_" + id)
	Sfx.play("pickup", -6.0, 0.8)
	GameState.add_shard()
	taken.emit()
	queue_free()
