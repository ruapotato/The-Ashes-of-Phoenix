class_name WorldTufts
extends Node3D
## Tall tufts of grass that can be cut with the sword (or burnt with a burst). Now and then something was
## hiding in one: a sunstone, a heart. All the tufts of an area are one MultiMesh.

var area: Node3D
var spots: Array[Vector3] = []
var alive: Array[bool] = []
var cut_count := 0
var _mm: MultiMesh
var _scales: Array[float] = []


func _init(p_area: Node3D, at: Array) -> void:
	area = p_area
	add_to_group("flare_target")
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.mesh = WorldProps.mesh("tuft", func() -> Mesh: return MeshKit.grass_clump(16, 3, 1.0, 0.22, 77))
	_mm.instance_count = at.size()
	for i in at.size():
		var p: Vector2 = at[i]
		var g := Vector3(p.x, area.height_at(p.x, p.y), p.y)
		spots.append(g)
		alive.append(true)
		_scales.append(rng.randf_range(0.85, 1.25))
		_mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * _scales[i]), g))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = _mm
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/grass.gdshader")
	m.set_shader_parameter("tip_color", Color(0.70, 0.84, 0.30))
	m.set_shader_parameter("root_color", Color(0.16, 0.36, 0.10))
	m.set_shader_parameter("fade_start", 70.0)
	m.set_shader_parameter("fade_end", 90.0)
	m.set_shader_parameter("wind_strength", 0.12)
	mmi.material_override = m
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.extra_cull_margin = 16000.0
	add_child(mmi)


func _physics_process(_delta: float) -> void:
	var ember: Node3D = get_tree().get_first_node_in_group("player")
	if ember == null:
		return
	# the blade is live through the middle of the swing (see EmberPlayer)
	var swing: Variant = ember.get("_attack")
	if swing == null or float(swing) < 0.09 or float(swing) > 0.30:
		return
	cut_near(ember.global_position + ember.global_basis.z * 0.95, 1.25)


func on_flare(at: Vector3) -> void:
	cut_near(at, 3.0)


func cut_near(at: Vector3, reach: float) -> void:
	for i in spots.size():
		if alive[i] and Vector2(spots[i].x - at.x, spots[i].z - at.z).length() < reach and absf(spots[i].y - at.y) < 2.5:
			_cut(i)


func _cut(i: int) -> void:
	alive[i] = false
	cut_count += 1
	_mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(_scales[i], 0.12, _scales[i])), spots[i]))
	Sfx.play("swing", -14.0, 2.2)
	var roll: float = randf()
	if roll < 0.10:
		var h := HeartPickup.new()
		area.add_child(h)
		h.global_position = spots[i]
	elif roll < 0.42:
		var s := Sunstone.new()
		s.value = 5 if roll > 0.38 else 1
		area.add_child(s)
		s.global_position = spots[i]
