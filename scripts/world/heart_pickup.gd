class_name HeartPickup
extends Node3D
## A small heart, plump and shining, that restores one heart when Ember walks over it. Fades after a while.

var waits := false       # out of a heart pot: it lies there for a long time, and is not used up while she is whole
var _t := 0.0
var _mesh: MeshInstance3D


func _init() -> void:
	_mesh = MeshInstance3D.new()
	_mesh.mesh = WorldProps.mesh("heart", _shape)
	if _skin == null:
		_skin = Mats.toon(Color(0.88, 0.05, 0.07), {"color2": Color(1.0, 0.24, 0.17), "gradient": 1.0, "emission": Color(0.34, 0.012, 0.012), "spec": 1.0, "rim": 0.75, "rim_color": Color(1.0, 0.55, 0.42), "outline": 0.008, "outline_color": Color(0.25, 0.0, 0.03)})
		_shine = StandardMaterial3D.new()
		_shine.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_shine.albedo_color = Color(1.0, 0.90, 0.85)
	_mesh.material_override = _skin
	_mesh.position.y = 0.5
	add_child(_mesh)
	# a shine on one lobe, before and behind
	for sz: float in [1.0, -1.0]:
		var g: MeshInstance3D = WorldProps.part(_mesh, WorldProps.ball(), _shine, Vector3(-0.092 * sz, 0.082, 0.083 * sz), Vector3(0.030, 0.017, 0.010), Vector3(-0.45 * sz, -0.40, 0.6 * sz))
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static var _skin: ShaderMaterial
static var _shine: StandardMaterial3D

## Two lobes, a notch and a point, blown up like a cushion.
static func _shape() -> Mesh:
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	var round_ := 48
	var rows := 16
	for j in rows + 1:
		var f: float = PI * (float(j) / rows - 0.5)
		var out: float = pow(maxf(0.0, cos(f)), 0.72)
		for i in round_:
			var t: float = TAU * (i + 0.5) / round_
			var x: float = pow(absf(sin(t)), 2.6) * signf(sin(t))
			var y: float = (13.4 * cos(t) - 5.2 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t)) / 16.0
			# (it draws in toward the middle of its body, and is thinner toward the point)
			var p := Vector2(x, y - 0.10) * out + Vector2(0, 0.10)
			var deep: float = 0.60 * smoothstep(-1.5, 0.35, p.y)
			verts.append(Vector3(p.x * 0.20, p.y * 0.20, sin(f) * deep * 0.20))
			uvs.append(Vector2(float(i) / round_, clampf(0.5 + p.y * 0.5, 0.0, 1.0)))
	for j in rows:
		for i in round_:
			var a: int = j * round_ + i
			var b: int = j * round_ + (i + 1) % round_
			idx.append_array(PackedInt32Array([a, b, b + round_, a, b + round_, a + round_]))
	return MeshKit.build(verts, uvs, idx)


func _process(delta: float) -> void:
	_t += delta
	_mesh.rotation = Vector3(0, _t * 2.2, sin(_t * 2.0) * 0.07)
	_mesh.position.y = 0.5 + sin(_t * 2.8) * 0.06
	var nix: Node3D = get_tree().get_first_node_in_group("player")
	if nix and nix.global_position.distance_to(global_position) < 0.9 and not (waits and GameState.hearts >= GameState.max_hearts):
		if GameState.hearts < GameState.max_hearts:
			GameState.hearts += 1
		else:
			GameState.chips = 0
		GameState.changed.emit()
		Sfx.play("pickup", -8.0, 0.7)
		queue_free()
	elif _t > (90.0 if waits else 14.0):
		queue_free()
