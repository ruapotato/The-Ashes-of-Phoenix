class_name FenceRun
extends StaticBody3D
## A run of post-and-rail fence. Two blows of the sword bring a length of it down (WorldProps.fence builds it section by
## section). A pen that keeps birds in (`firm`) only shakes. It is all one mesh, made anew when a piece of it goes.

const BLOWS := 2

var firm := false
var _parts: Array = []            # one per section: {mid, len, yaw, pieces: [[mesh, transform]], shape, hurt, down}
var _look := MeshInstance3D.new()
var _mat: Material


func _init(mat: Material, p_firm: bool) -> void:
	_mat = mat
	firm = p_firm
	_look.material_override = mat
	add_child(_look)
	set_meta("nobake", true)
	set_meta("wooden", true)


func section(a: Vector3, b: Vector3, pieces: Array, shape: CollisionShape3D) -> void:
	_parts.append({"mid": (a + b) * 0.5, "len": a.distance_to(b), "yaw": atan2(b.x - a.x, b.z - a.z), "pieces": pieces, "shape": shape, "hurt": 0, "down": false})


func rebuild() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var any := false
	for p: Dictionary in _parts:
		if p["down"]:
			continue
		for e: Array in p["pieces"]:
			st.append_from(e[0], 0, e[1])
			any = true
	_look.mesh = st.commit() if any else null


## The section the blow landed on: the nearest to a point a little way in front of whoever struck it.
func _nearest(at: Vector3, reach: float) -> Dictionary:
	var best: Dictionary = {}
	for p: Dictionary in _parts:
		if p["down"]:
			continue
		var along := Vector3(sin(p["yaw"]), 0, cos(p["yaw"]))
		var d: Vector3 = at - (p["mid"] as Vector3)
		d -= along * clampf(d.dot(along), -float(p["len"]) * 0.5, float(p["len"]) * 0.5)
		d.y = 0.0
		if d.length() < reach:
			reach = d.length()
			best = p
	return best


func take_hit(from: Node3D, dmg: int) -> void:
	if from == null or not is_instance_valid(from):
		return
	var way: Vector3 = from.global_basis.z
	var p: Dictionary = _nearest(from.global_position + way * 0.9, 1.7)
	if p.is_empty():
		return
	p["hurt"] = int(p["hurt"]) + dmg
	Sfx.play("thock", -7.0, randf_range(0.9, 1.1))
	var mid: Vector3 = p["mid"]
	if firm or int(p["hurt"]) < BLOWS:
		WorldBreak.burst(get_parent(), mid + Vector3(0, 0.7, 0), Basis.IDENTITY, [[_chip(), Vector3.ZERO], [_chip(), Vector3(0.1, 0.1, 0)], [_chip(), Vector3(-0.1, 0, 0.1)]], _mat, from.global_position, Color(0.7, 0.55, 0.35), {"floor": -0.7, "dust": 0.3, "hold": 0.5})
		return
	p["down"] = true
	(p["shape"] as CollisionShape3D).set_deferred("disabled", true)
	Sfx.play("thock", -3.0, 0.62)
	Sfx.play("rustle", -9.0, 0.7)
	GameState.rumble(0.25, 0.15, 0.10)
	var bits: Array = []
	for k in 9:
		bits.append([_plank(k % 3), Vector3(randf_range(-0.1, 0.1), randf_range(0.2, 1.0), (k / 8.0 - 0.5) * float(p["len"]) * 0.9)])
	WorldBreak.burst(get_parent(), mid, Basis(Vector3.UP, p["yaw"]), bits, _mat, from.global_position, Color(0.72, 0.60, 0.42), {"speed": 2.2, "up": 2.8, "low": 0.05})
	rebuild()


static func _chip() -> Mesh:
	return WorldProps.mesh("fence_chip", func() -> Mesh: return MeshKit.round_box(Vector3(0.09, 0.02, 0.03), 0.004))


static func _plank(k: int) -> Mesh:
	return WorldProps.mesh("fence_bit%d" % k, func() -> Mesh: return MeshKit.tube(PackedVector3Array([Vector3(0, 0, -0.16 - 0.09 * k), Vector3(0.01, 0.01, 0.0), Vector3(0, 0, 0.16 + 0.09 * k)]), [0.03, 0.045, 0.025], 5))
