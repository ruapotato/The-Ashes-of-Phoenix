class_name WorldWash
extends WorldSway
## One thing pegged on a washing line: a sheet, a shirt, a pair of trousers, a sock. It rocks in the wind like
## anything on a WorldSway, and when Ember walks into it it lies over her head and shoulders, slides off her as she
## goes through, and swings. Nothing on a line has a collider: only the posts do.
## The node hangs at the rope with its local z along the line; the cloth falls down local -y.

const HEAD := Vector2(1.44, 0.27)      # [height above her feet, radius] of what a cloth can lie on
const CHEST := Vector2(1.02, 0.29)

var width := 0.6
var drop := 0.8
var lean := 0.0          # how far out from the line it hangs just now (radians, + is local +x)
var brushed := 0         # how many times she has gone through it (tests)
var _speed := 0.0
var _side := 0.0         # which way she is pushing it
var _who: Node3D


func _process(delta: float) -> void:
	_t += delta
	_check -= delta
	if _check <= 0.0 or _who == null or not is_instance_valid(_who):
		_check = 0.7
		_who = get_tree().get_first_node_in_group("player")
		_far = _who == null or _who.global_position.distance_to(global_position) > 80.0
	if _far:
		return
	var wind: float = (sin(_t * rate) + sin(_t * rate * 2.3 + 1.0) * 0.4) * amount
	var push: float = _push()
	if _side == 0.0:
		_speed += ((wind - lean) * 26.0 - _speed * 2.4) * minf(delta, 0.05)
		lean = clampf(lean + _speed * minf(delta, 0.05), -1.9, 1.9)
	else:
		var was: float = lean
		lean = lerpf(lean, push, 1.0 - exp(-30.0 * delta))
		_speed = clampf((lean - was) / maxf(delta, 0.001), -5.0, 5.0)
	basis = _base * Basis(axis, lean)


## The angle at which it lies against her, if she is touching it; sets which side she is pushing it to.
func _push() -> float:
	var parent: Node3D = get_parent()
	var to: Vector3 = _base.inverse() * (parent.global_transform.affine_inverse() * _who.global_position - position)
	if absf(to.z) > width * 0.5 + 0.22 or absf(to.x) > drop + 0.4 or to.y > -0.4 or to.y < -3.2:
		_side = 0.0
		return 0.0
	var side: float = _side
	if side == 0.0:
		if absf(to.x) < 0.02:
			return 0.0
		side = -signf(to.x)
	var best := 0.0
	var touching := false
	for ball: Vector2 in [HEAD, CHEST]:
		var d := Vector2(to.x, to.y + ball.x)                  # from the peg to the middle of her head
		var far: float = maxf(d.length(), ball.y + 0.01)
		if d.y > 0.05 or sqrt(far * far - ball.y * ball.y) > drop:
			continue                                          # over the line, or hanging clear of her
		var a: float = atan2(d.x, -d.y) + side * asin(ball.y / far)
		if a * side > 0.02:
			touching = true
			best = maxf(best, minf(a * side, 1.8))
	if touching and _side == 0.0:
		brushed += 1
		GameState.sfx("play", ["rustle", -18.0, 0.8])
	_side = side if touching else 0.0
	return best * side


# ---------------------------------------------------------------- what hangs on it

## A thing of cloth `w` along the line and `h` down it. kind: "sheet", "shirt", "trousers", "sock", "towel".
static func cloth_mesh(kind: String, w: float, h: float, seed_: int = 0) -> ArrayMesh:
	# strips: [z0, z1, top, bottom] as parts of the width and drop, each woven as its own small grid
	var strips: Array = [[-0.5, 0.5, 0.0, 1.0]]
	match kind:
		"shirt":
			strips = [[-0.31, 0.31, 0.0, 1.0], [-0.52, -0.31, 0.02, 0.50], [0.31, 0.52, 0.02, 0.50]]
		"trousers":
			strips = [[-0.34, 0.34, 0.0, 0.34], [-0.36, -0.03, 0.34, 1.0], [0.03, 0.36, 0.34, 1.0]]
		"sock":
			strips = [[-0.30, 0.14, 0.0, 0.78], [-0.30, 0.50, 0.78, 1.0]]
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	for s: Array in strips:
		var nz: int = maxi(2, int(ceil((float(s[1]) - float(s[0])) * w / 0.07)))
		var ny: int = maxi(3, int(ceil((float(s[3]) - float(s[2])) * h / 0.10)))
		var from: int = v.size()
		for j in ny + 1:
			var fy: float = lerpf(s[2], s[3], float(j) / ny)
			for i in nz + 1:
				var fz: float = lerpf(s[0], s[1], float(i) / nz)
				# folds run down from the pegs and open out toward the hem; the hem dips between them
				var fold: float = sin(fz * 15.0 + seed_ * 1.7) * 0.022 + sin(fz * 7.0 + fy * 3.0 + seed_) * 0.030
				var droop: float = (0.25 - fz * fz) * 0.07 * (1.0 - fy * 0.4) + (0.012 * sin(fz * 21.0 + seed_) if j == ny else 0.0)
				v.append(Vector3(fold * (0.25 + fy), -fy * h - droop, fz * w * (1.0 - 0.06 * sin(fy * PI))))
				uv.append(Vector2(fz + 0.5, fy))
		for j2 in ny:
			for i2 in nz:
				var a: int = from + j2 * (nz + 1) + i2
				idx.append_array(PackedInt32Array([a, a + 1, a + nz + 1, a + 1, a + nz + 2, a + nz + 1]))
	return MeshKit.build(v, uv, idx)


## Hangs one thing at p on the line. Returns it.
static func hang(area: Node3D, p: Vector3, yaw: float, kind: String, w: float, h: float, col: Color, n: int) -> WorldWash:
	var f := WorldWash.new()
	f.position = p
	f.rotation.y = yaw
	f.amount = 0.10
	f.rate = 1.5 + 0.13 * n
	f.width = w
	f.drop = h
	area.add_child(f)
	WorldProps.part(f, cloth_mesh(kind, w, h, n), WorldProps.cloth(col, col.darkened(0.22)))
	var peg: Mesh = WorldProps.mesh("wash_peg", func() -> Mesh: return MeshKit.round_box(Vector3(0.035, 0.09, 0.022), 0.008))
	for sz: float in [-0.5, 0.5]:
		var pz: float = sz * w * (0.60 if kind in ["shirt", "trousers", "sock"] else 0.92)
		WorldProps.part(f, peg, WorldProps.mat("pale_wood"), Vector3(0, -0.012, pz), Vector3.ONE, Vector3(0, 0, 0.08 * sz))
	return f
