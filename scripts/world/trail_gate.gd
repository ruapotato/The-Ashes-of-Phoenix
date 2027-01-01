class_name TrailGate
extends StaticBody3D
## The timber gate on the road between Hearthvale and Northvale. The SAME gate stands at both ends of that
## road, so that walking through it in one place and arriving in front of it in the other reads as one door:
## two stout posts on stone feet, a lintel with a gilt phoenix ring, a red pennant either side, a lamp on each
## post and a pair of plank leaves. Build it across the road (the leaves swing about the local Y axis).

const HALF := 3.2          # half the clear width between the posts
const POST_H := 4.6

var is_open := true
var _leaves: Array[Node3D] = []
var _bar: MeshInstance3D
var _shut: CollisionShape3D


func _init(open: bool = true) -> void:
	set_meta("nobake", true)        # the leaves swing: this body must not be merged into the scenery
	var timber := Mats.toon(Color(0.42, 0.27, 0.16), {"outline": 0.015, "grain": 0.35, "grain_scale": 6.0})
	var plank := Mats.toon(Color(0.55, 0.38, 0.22), {"outline": 0.012, "grain": 0.4, "grain_scale": 7.0})
	var stone := Mats.toon(Color(0.62, 0.57, 0.52), {"outline": 0.015, "grain": 0.3, "grain_scale": 2.5, "moss_amount": 0.8})
	var gold := Mats.toon(Color(1.0, 0.72, 0.2), {"spec": 0.8, "emission": Color(0.3, 0.15, 0.0), "outline": 0.012})
	var cloth := Mats.toon(Color(0.78, 0.12, 0.10), {"color2": Color(0.45, 0.05, 0.06), "gradient": 1.0, "outline": 0.01, "grain": 0.25, "grain_scale": 6.0, "double_sided": true})
	var glow := Mats.toon(Color(1.0, 0.6, 0.15), {"emission": Color(2.2, 1.0, 0.2), "outline": 0.006})
	for sx: float in [-1.0, 1.0]:
		var x: float = sx * (HALF + 0.3)
		_part(MeshKit.round_box(Vector3(1.1, 0.7, 1.1), 0.12, 0.05, 3), stone, Vector3(x, 0.2, 0))
		_part(MeshKit.column([[-0.6, 0.30, 0.30], [0.5, 0.27, 0.27], [POST_H - 0.25, 0.23, 0.23], [POST_H, 0.30, 0.30]], 10), timber, Vector3(x, 0, 0))
		_part(MeshKit.column([[0.0, 0.34, 0.34], [0.18, 0.34, 0.34], [0.55, 0.04, 0.04]], 4), timber, Vector3(x, POST_H, 0))
		var cs := CollisionShape3D.new()
		var cyl := CylinderShape3D.new()
		cyl.radius = 0.42
		cyl.height = POST_H + 1.0
		cs.shape = cyl
		cs.position = Vector3(x, POST_H * 0.5 - 0.5, 0)
		add_child(cs)
		# a pennant hanging from the lintel's end, and a lamp on a bracket inside the post
		_part(MeshKit.tube(PackedVector3Array([Vector3(0, 0, 0), Vector3(0, -0.8, 0.03), Vector3(0, -1.5, 0), Vector3(0, -1.95, 0.02)]), [Vector2(0.36, 0.015), Vector2(0.36, 0.015), Vector2(0.32, 0.015), Vector2(0.02, 0.01)], 6, Vector3.RIGHT), cloth, Vector3(sx * (HALF + 1.15), 4.0, 0))
		_part(MeshKit.tube(PackedVector3Array([Vector3(x, 3.2, 0), Vector3(x - sx * 0.35, 3.35, 0), Vector3(x - sx * 0.55, 3.2, 0)]), [0.04, 0.04, 0.035], 6), timber, Vector3.ZERO)
		var gem := _part(MeshKit.gem(6, 0.5, 0.9, 0.9, 0.2), glow, Vector3(x - sx * 0.55, 2.95, 0))
		gem.scale = Vector3.ONE * 0.24
		var lamp := OmniLight3D.new()
		lamp.light_color = Color(1.0, 0.68, 0.32)
		lamp.light_energy = 1.2
		lamp.omni_range = 7.0
		lamp.position = Vector3(x - sx * 0.55, 2.9, 0)
		add_child(lamp)
	# the lintel, its board and the phoenix ring
	_part(MeshKit.round_box(Vector3(HALF * 2.0 + 3.2, 0.42, 0.5), 0.1, 0.04, 5), timber, Vector3(0, 4.15, 0))
	_part(MeshKit.round_box(Vector3(2.6, 0.9, 0.16), 0.06, 0.02, 7), plank, Vector3(0, 4.85, 0))
	for sz: float in [-1.0, 1.0]:
		var ring := _part(MeshKit.ring(0.3, 0.3, Vector2(0.05, 0.04), 20), gold, Vector3(0, 4.85, sz * 0.1))
		ring.rotation.x = PI / 2.0
		var eye := _part(MeshKit.gem(6, 0.5, 0.9, 0.9, 0.08), glow, Vector3(0, 4.85, sz * 0.1))
		eye.scale = Vector3(0.3, 0.3, 0.12)
		for wing: float in [-1.0, 1.0]:
			for k in 3:
				var pts := MeshKit.bezier(Vector3(wing * 0.3, 0, 0), Vector3(wing * 0.55, 0.1 + k * 0.05, 0), Vector3(wing * 0.8, 0.3 - k * 0.1, 0), Vector3(wing * (1.1 - k * 0.08), 0.4 - k * 0.22, 0), 6)
				_part(MeshKit.tube(pts, MeshKit.taper(7, Vector2(0.02, 0.03), Vector2(0.025, 0.06), 0.5), 6, Vector3.BACK), gold, Vector3(0, 4.85, sz * 0.1))
	# the leaves: each hangs from its post and swings north (local -Z) when open
	for sx2: float in [-1.0, 1.0]:
		var hinge := Node3D.new()
		hinge.position = Vector3(sx2 * HALF, 0, 0)
		add_child(hinge)
		_leaves.append(hinge)
		var w: float = HALF - 0.04
		for k in 5:
			var px: float = -sx2 * (w * (k + 0.5) / 5.0)
			_part(MeshKit.round_box(Vector3(w / 5.0 - 0.03, 2.5 + (0.12 if k % 2 == 0 else 0.0), 0.11), 0.03, 0.015, k + 2), plank, Vector3(px, 1.4, 0), hinge)
		for y: float in [0.55, 2.25]:
			_part(MeshKit.round_box(Vector3(w, 0.2, 0.17), 0.03, 0.01, 9), timber, Vector3(-sx2 * w * 0.5, y, 0), hinge)
			_part(MeshKit.round_box(Vector3(0.5, 0.1, 0.19), 0.02), gold, Vector3(-sx2 * 0.28, y, 0), hinge)
		_part(MeshKit.tube(PackedVector3Array([Vector3(-sx2 * 0.1, 0.6, 0), Vector3(-sx2 * (w - 0.1), 2.2, 0)]), [Vector2(0.09, 0.07), Vector2(0.09, 0.07)], 6, Vector3.BACK), timber, Vector3.ZERO, hinge)
	# the bar that holds them shut
	_bar = _part(MeshKit.round_box(Vector3(HALF * 2.0 - 0.6, 0.22, 0.2), 0.05, 0.02, 4), timber, Vector3(0, 1.4, 0.16))
	_shut = CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(HALF * 2.0, 5.0, 0.5)
	_shut.shape = box
	_shut.position = Vector3(0, 2.0, 0)
	add_child(_shut)
	set_open(open, true)


func _part(mesh: Mesh, mat: Material, pos: Vector3, parent: Node3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	(parent if parent else self).add_child(mi)
	return mi


func set_open(open: bool, instant: bool = false) -> void:
	is_open = open
	_shut.set_deferred("disabled", open)
	if instant:
		_bar.visible = not open
	for i in 2:
		var want: float = ((1.0 if i == 0 else -1.0) * 1.75) if open else 0.0
		if instant or not is_inside_tree():
			_leaves[i].rotation.y = want
		else:
			create_tween().tween_property(_leaves[i], "rotation:y", want, 1.1).set_trans(Tween.TRANS_SINE)
	if not instant and is_inside_tree():
		Sfx.play("stone", -8.0, 1.3)


## Somebody lifts the bar off and stands it against the post; the leaves are free then (set_open).
func unbar() -> void:
	Sfx.play("step_wood", -2.0, 0.6)
	var tw := create_tween()
	tw.tween_property(_bar, "position", Vector3(0, 1.85, 0.34), 0.5).set_trans(Tween.TRANS_SINE)
	tw.tween_property(_bar, "position", Vector3(HALF + 1.0, 2.62, 0.62), 0.8).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(_bar, "rotation:z", PI * 0.5 - 0.09, 0.8).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func() -> void: Sfx.play("step_wood", -3.0, 0.5))


## A row of pointed stakes from a to b (points on the ground), with a wall of collision behind them.
static func palisade(area: Node3D, a: Vector3, b: Vector3, height_at: Callable) -> void:
	var timber := Mats.toon(Color(0.46, 0.31, 0.19), {"outline": 0.014, "grain": 0.4, "grain_scale": 6.0})
	var body := StaticBody3D.new()
	area.add_child(body)
	var n: int = maxi(2, int(a.distance_to(b) / 0.5))
	var stake: ArrayMesh = MeshKit.column([[-1.7, 0.21, 0.21], [2.5, 0.19, 0.19], [3.0, 0.03, 0.03]], 7)
	for k in n + 1:
		var p: Vector3 = a.lerp(b, float(k) / n)
		p.y = float(height_at.call(p.x, p.z))
		var mi := MeshInstance3D.new()
		mi.mesh = stake
		mi.material_override = timber
		mi.position = p + Vector3(0, ((k * 7) % 5) * 0.07, 0)
		mi.rotation.y = k * 1.3
		body.add_child(mi)
	var lo: float = minf(float(height_at.call(a.x, a.z)), float(height_at.call(b.x, b.z)))
	var hi: float = maxf(float(height_at.call(a.x, a.z)), float(height_at.call(b.x, b.z)))
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(0.5, hi - lo + 5.0, Vector2(a.x - b.x, a.z - b.z).length() + 0.4)
	cs.shape = sh
	cs.position = Vector3((a.x + b.x) * 0.5, (lo + hi) * 0.5 + 1.5, (a.z + b.z) * 0.5)
	cs.rotation.y = atan2(b.x - a.x, b.z - a.z)
	body.add_child(cs)


## A signpost for areas that are not built on Outdoor.
static func signpost(area: Node3D, pos: Vector3, yaw: float, text: String) -> void:
	var wood := Mats.toon(Color(0.50, 0.32, 0.18), {"outline": 0.012, "grain": 0.35, "grain_scale": 6.0})
	var s := Breakable.stand(area, pos, yaw, "sign", Vector3(0.95, 1.5, 0.2))          # (cut down, it is back the next time)
	s.finds = false
	var post := MeshInstance3D.new()
	post.mesh = MeshKit.column([[0.0, 0.07, 0.07], [1.5, 0.055, 0.055]], 8)
	post.material_override = wood
	s.add_child(post)
	var board := MeshInstance3D.new()
	board.mesh = MeshKit.round_box(Vector3(0.95, 0.42, 0.07), 0.02, 0.01, 3)
	board.material_override = Mats.toon(Color(0.72, 0.55, 0.32), {"outline": 0.012, "grain": 0.3, "grain_scale": 8.0})
	board.position = Vector3(0, 1.25, 0.06)
	s.add_child(board)
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.12
	cyl.height = 1.5
	cs.shape = cyl
	cs.position.y = 0.75
	s.add_child(cs)
	var it := Interactable.new("Read the sign", 2.2, func() -> void: GameState.show_message(text))
	it.position = Vector3(0, 1.0, 0.3)
	s.add_child(it)
