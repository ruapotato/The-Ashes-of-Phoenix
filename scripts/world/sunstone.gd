class_name Sunstone
extends Area3D
## Sunstones: the currency of the realm. Shards of solidified sunlight.

const TIERS := {
	1: [Color(1.0, 0.72, 0.12), 0.20],   # amber
	5: [Color(1.0, 0.30, 0.10), 0.24],   # ember
	20: [Color(1.0, 0.95, 0.70), 0.28],  # dawn
	50: [Color(0.55, 0.85, 1.0), 0.34],  # zenith
}

@export var value: int = 1
var _gem: MeshInstance3D
var _halo: MeshInstance3D
var _t := 0.0
var _taken := false


func _ready() -> void:
	_t = randf() * TAU
	var tier: Array = TIERS.get(value, TIERS[1])
	var col: Color = tier[0]
	var size: float = tier[1]
	_gem = MeshInstance3D.new()
	_gem.mesh = MeshKit.gem(6, 0.5, 1.05, 1.05, 0.10)
	_gem.material_override = Mats.toon(col, {"emission": Color(col.r * 1.4, col.g * 1.4, col.b * 1.4), "spec": 1.0, "rim": 0.9, "rim_color": Color(1, 1, 0.9), "outline": 0.008, "outline_color": col.darkened(0.6)})
	_gem.scale = Vector3.ONE * size
	_gem.position.y = 0.55
	add_child(_gem)
	# sun-ray halo: flat spikes around the gem
	_halo = MeshInstance3D.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 8:
		var a: float = TAU * i / 8.0
		var d := Vector3(cos(a), sin(a), 0)
		var side := Vector3(-d.y, d.x, 0) * 0.09
		var r1: float = 0.72
		var r2: float = 1.25 if i % 2 == 0 else 1.0
		for v: Vector3 in [d * r1 + side, d * r1 - side, d * r2]:
			st.set_normal(Vector3.BACK)
			st.add_vertex(v)
	_halo.mesh = st.commit()
	var hm := StandardMaterial3D.new()
	hm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hm.albedo_color = Color(col.r, col.g, col.b, 1.0)
	hm.emission_enabled = true
	hm.emission = col
	hm.emission_energy_multiplier = 1.2
	hm.cull_mode = BaseMaterial3D.CULL_DISABLED
	hm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	hm.billboard_keep_scale = true
	_halo.material_override = hm
	_halo.scale = Vector3.ONE * size * 1.1
	_halo.position.y = 0.55
	add_child(_halo)
	var cs := CollisionShape3D.new()
	var sh := SphereShape3D.new()
	sh.radius = 0.55
	cs.shape = sh
	cs.position.y = 0.55
	add_child(cs)
	body_entered.connect(_on_body)


func _process(delta: float) -> void:
	_t += delta
	_gem.rotation.y = _t * 2.2
	_gem.position.y = 0.55 + sin(_t * 2.5) * 0.06
	_halo.position.y = _gem.position.y
	_halo.rotation.z = -_t * 0.6


func _on_body(b: Node3D) -> void:
	if _taken or not b is AmberPlayer:
		return
	_taken = true
	GameState.add_sunstones(value)
	Sfx.play("pickup", -10.0, 1.0 + minf(value, 20) * 0.01)
	var tw := create_tween().set_parallel()
	tw.tween_property(_gem, "position:y", 1.9, 0.35).set_ease(Tween.EASE_OUT)
	tw.tween_property(_gem, "scale", Vector3.ZERO, 0.35).set_ease(Tween.EASE_IN)
	tw.tween_property(_halo, "scale", Vector3.ZERO, 0.2)
	tw.chain().tween_callback(queue_free)
