class_name PyreWater
extends Node3D
## The old water-way of Cinderford, and what it drives. Before there was steam there was water: out of the tarn, along a
## wooden launder on the Water Shelf, and over the great wheel, which works the lift. Nobody has used it for sixty years.
## Ember has to walk the water home: it goes where it is let, and she goes along with it.
##
##   the tarn's gate is frozen           -> fire                                     py_gate
##   the first divide lets it into the bath-house: turn the board                    py_board1
##   the second lets it down on somebody's washing: turn the board                   py_board2
##   three yards of launder are missing: Otho Peck has leeks in them                 py_trough 1 has it, 2 fitted
##   the spout, and the wheel itself, are iced up                                    py_ice0, 1, 2
##   the wheel goes round, and the lift with it                                      py_wheel
##
## Water that goes the wrong way does no harm. It can be put right at any time, in any order.

const L := preload("res://scripts/world/pyre_land.gd")
const K := preload("res://scripts/world/pyre_kit.gd")

const FLOOR: Array[Vector3] = [Vector3(-82.6, 46.36, -27.2), Vector3(-79.0, 46.33, -23.9), Vector3(-75.0, 46.30, -22.3), Vector3(-50, 46.14, -22.3), Vector3(-38, 46.05, -22.3), Vector3(-33.6, 46.02, -22.3), Vector3(-30.4, 46.0, -22.3), Vector3(-27.6, 45.97, -21.4), Vector3(-23.6, 45.92, -17.2), Vector3(-20.2, 45.88, -14.1), Vector3(-17.0, 45.84, -13.4)]
const HALF_W := 0.42
const DEEP := 0.32
const DIV1 := Vector3(-50, 46.14, -22.3)
const DIV2 := Vector3(-38, 46.05, -22.3)
const WHEEL := Vector3(-14.4, 40.85, -13.4)
const WHEEL_R := 4.2
const LIFT := Vector2(-4, -13.2)
const LIFT_LOW := 36.08
const LIFT_HIGH := 56.16
const RUN_SPEED := 6.5


## A length of water. It fills from its top when what feeds it is full, and drains from its top when that stops.
class Strip extends RefCounted:
	var name := ""
	var mat: ShaderMaterial
	var length := 1.0
	var head := -1.0
	var tail := -1.0
	var feed: Callable              # -> bool
	var splash: CPUParticles3D

	func full() -> bool:
		return head >= length and tail < 0.0

	func wet(s: float) -> bool:
		return s < head and s > tail

	func fill() -> void:
		head = length + 1.0
		tail = -1.0

	func tick(delta: float, rate: float) -> bool:
		var was: bool = full()
		if feed.call() and tail < 0.0:
			head = minf(length + 1.0, maxf(head, 0.0) + rate * delta)
		elif head >= 0.0:
			tail = maxf(tail, 0.0) + rate * delta
			if tail >= head:
				head = -1.0
				tail = -1.0
		mat.set_shader_parameter("head", head)
		mat.set_shader_parameter("tail", tail)
		if splash != null:
			PyreKit.wake(splash, head >= length - 0.4)
		return full() and not was


## A lump of ice with something stuck in it. Fire sees to it.
class Ice extends StaticBody3D:
	signal melted
	var gone := false

	func _init(size: float, seed_: int) -> void:
		add_to_group("flare_target")
		for k in 7:
			var a: float = k * 2.4 + seed_
			var o := Vector3(cos(a), 0, sin(a)) * size * 0.42 * sqrt(k / 7.0)
			var tall: float = size * (1.15 - 0.09 * k)
			WorldProps.part(self, WorldProps.mesh("py_ice%d" % (k % 3), func() -> Mesh: return MeshKit.gem(5 + k % 3, 0.5, 1.0, 0.7, 0.35)), PyreKit.mat("ice"), o + Vector3(0, size * 0.32, 0), Vector3(size * 0.62, tall * 0.62, size * 0.62), Vector3(sin(a) * 0.5, a, cos(a) * 0.5))
		var cs := CollisionShape3D.new()
		var sh := SphereShape3D.new()
		sh.radius = size * 0.62
		cs.shape = sh
		cs.position.y = size * 0.35
		add_child(cs)

	func on_flare(at: Vector3) -> void:
		if gone or at.distance_to(global_position + Vector3(0, 0.4, 0)) > 2.6:
			return
		gone = true
		remove_from_group("flare_target")
		Sfx.play("shatter", -6.0, 1.3)
		Sfx.play("splash", -10.0, 1.4)
		FoeKit.puff_in(get_parent(), global_position + Vector3(0, 0.5, 0), Color(0.86, 0.94, 1.0), 26, 2.4, 0.30)
		collision_layer = 0
		var tw := create_tween()
		tw.tween_property(self, "scale", Vector3(1.2, 0.02, 1.2), 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_callback(queue_free)
		melted.emit()


var g: MountPyre
var strips: Dictionary = {}              # name -> Strip
var boards: Array[Node3D] = []
var ices: Array = []
var missing: Node3D                      # the three yards of launder, when they are back in place
var _missing_shapes: Array[CollisionShape3D] = []
var wheel: Node3D
var drum: Node3D
var sheave: Node3D
var turning := 0.0                       # how fast the wheel is going round, 0..1
var car: AnimatableBody3D
var car_y := LIFT_LOW
var car_to := LIFT_LOW
var lift_ride: Interactable
var lift_calls: Array[Interactable] = []
var _fit: Interactable
var _gate_plate: Node3D
var _rope: MeshInstance3D
var _said: Dictionary = {}
var _creak := 0.0
var _pts := PackedVector3Array()
var _at: Array[float] = []               # metres along the launder at each point
var _counter: Node3D


func _init(area: MountPyre) -> void:
	g = area
	name = "Water"
	var s := 0.0
	for i in FLOOR.size():
		if i > 0:
			s += FLOOR[i].distance_to(FLOOR[i - 1])
		_pts.append(FLOOR[i])
		_at.append(s)
	_tarn()
	_launder()
	_divides()
	_wheel()
	_lift()
	_waters()
	if running():
		for n: String in ["m1", "m2", "m3", "m4", "over"]:
			(strips[n] as Strip).fill()
		turning = 1.0


static func running() -> bool:
	return GameState.flag("py_wheel") or MountPyre.is_warm()


static func board(k: int) -> bool:
	return int(GameState.flags.get("py_board%d" % k, 0)) == 1 or running()


static func fitted() -> bool:
	return int(GameState.flags.get("py_trough", 0)) == 2 or running()


func iced() -> int:
	var n := 0
	for i in 3:
		if not GameState.flag("py_ice%d" % i):
			n += 1
	return 0 if running() else n


## What is the matter now, in words.
func goal() -> String:
	if not GameState.flag("py_gate"):
		return "Free the tarn's gate: up the goat path, west of Cinderford"
	if not board(1) or not board(2):
		return "Walk the water home along the shelf: it goes where it is let"
	if int(GameState.flags.get("py_trough", 0)) == 0 and not fitted():
		return "Find the missing length of launder. It was borrowed by somebody called O.P."
	if not fitted():
		return "Fit the length of launder back on the Water Shelf"
	if iced() > 0:
		return "Melt the ice off the spout and the great wheel"
	return "See whether the lift goes"


func _part(parent: Node3D, m: Mesh, id: String, pos: Vector3 = Vector3.ZERO, scl: Vector3 = Vector3.ONE, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	return WorldProps.part(parent, m, K.mat(id), pos, scl, rot)


# ---------------------------------------------------------------- the tarn

func _tarn() -> void:
	g.pool(L.TARN, L.TARN_R + 0.6, L.TARN_Y, Color(0.16, 0.40, 0.48, 0.80))
	var b := WorldProps.body(self, Vector3.ZERO)
	# rushes and stones round its edge; ice still lying on it while the mountain is cold
	for k in 26:
		var a: float = TAU * k / 26.0
		var r: float = L.TARN_R + 0.9 + 0.5 * sin(k * 2.3)
		var p := L.ground(L.TARN.x + cos(a) * r, L.TARN.y + sin(a) * r)
		if absf(angle_difference(a, 0.72)) < 0.30:
			continue
		if k % 3 != 0:
			_part(b, K._stone_mesh(k), "rock", p + Vector3(0, 0.05, 0), Vector3.ONE * (0.26 + 0.22 * K.rnd(k)), Vector3(k, a, 0.2))
	var reeds: Array = []
	for k2 in 34:
		var a2: float = 1.9 + 3.0 * K.rnd(k2 * 3.0)
		var r2: float = L.TARN_R - 0.5 + 1.5 * K.rnd(k2 * 7.0)
		var s: float = 0.7 + 0.6 * K.rnd(k2)
		reeds.append(Transform3D(Basis(Vector3.UP, k2).scaled(Vector3(s, s, s)), L.ground(L.TARN.x + cos(a2) * r2, L.TARN.y + sin(a2) * r2) - Vector3(0, 0.05, 0)))
	g.batch(CanyonKit.plant("reed", 11, 1.35, 0.022, 0.24), CanyonKit.mat("fern"), reeds, 90.0)
	if not g.warm:
		for k3 in 9:
			var a3: float = k3 * 2.4 + 0.5
			var r3: float = 2.4 + 0.62 * k3
			var q := Vector3(L.TARN.x + cos(a3) * r3, L.TARN_Y + 0.02, L.TARN.y + sin(a3) * r3)
			_part(b, WorldProps.mesh("py_floe%d" % (k3 % 3), func() -> Mesh: return MeshKit.round_box(Vector3(2.2, 0.10, 1.7), 0.05, 0.25, 20 + k3 % 3)), "ice", q, Vector3.ONE * (0.55 + 0.4 * K.rnd(k3)), Vector3(0, a3, 0))
	# the gate: two posts, a plate between them, a wheel to wind it by
	var gp: Vector3 = FLOOR[0]
	var gate := WorldProps.body(self, gp, atan2(FLOOR[1].x - gp.x, FLOOR[1].z - gp.z))
	for sx: float in [-1.0, 1.0]:
		K.baulk(gate, Vector3(sx * 0.68, -1.4, 0), Vector3(sx * 0.68, 1.75, 0.001), 0.24, 0.24, "timber", true)
	K.beam(gate, Vector3(-0.95, 1.72, 0), Vector3(0.95, 1.72, 0), 0.13)
	_part(gate, MeshKit.tube(PackedVector3Array([Vector3(0, 0.4, 0), Vector3(0, 2.25, 0)]), [0.035, 0.035], 6), "iron")
	_part(gate, MeshKit.ring(0.34, 0.34, Vector2(0.035, 0.035), 18, 6), "red_paint", Vector3(0, 2.12, 0))
	for k4 in 4:
		K.beam(gate, Vector3(0, 2.12, 0), Vector3(cos(k4 * PI * 0.5) * 0.33, 2.12, sin(k4 * PI * 0.5) * 0.33), 0.02, "iron")
	_gate_plate = Node3D.new()
	_gate_plate.set_meta("nobake", true)
	gate.add_child(_gate_plate)
	WorldProps.box(_gate_plate, Vector3(1.12, 0.95, 0.09), Vector3(0, 0.36, 0), K.mat("iron"), Vector3.ZERO, false, 0.02)
	_gate_plate.position.y = 0.92 if GameState.flag("py_gate") or running() else 0.0
	g.spots["gate"] = [L.ground(-79.8, -28.6) + Vector3(0, 0.1, 0), 0.0]
	if not GameState.flag("py_gate") and not running():
		var ice := Ice.new(1.35, 1)
		ice.position = gp + Vector3(0.35, -0.15, 0.45)
		add_child(ice)
		ices.append(ice)
		ice.melted.connect(_gate_free)
		WorldProps.plaque(self, gp + Vector3(0.6, 0.9, 0.4), "Try the wheel", func() -> String:
			if GameState.flag("py_gate"):
				return "It turns with one finger now."
			return "It does not budge. The whole gate is one lump of ice, wheel and all. Behind it the tarn is leaning on it, quite patiently.\n---\nFlick: \"You know what ice hates? Go on. Guess. You're HOLDING it.\"", 2.0)
	WorldProps.plaque(self, L.ground(-77.2, -19.3) + Vector3(0, 0.9, 0), "Read the board", "THE WATER SHELF\n\nTarn to wheel, 74 yards. By order: NO SAILING OF BOATS, HATS, OR BROTHERS.\n---\nUnder that, smaller: \"Water has no sense. It goes where it is let. A BOARD SHUTS THE WAY IT STANDS IN.\"", 1.9)
	_notice(L.ground(-77.2, -18.9), 0.1)


func _notice(p: Vector3, yaw: float) -> void:
	var b := WorldProps.body(self, p, yaw)
	for sx: float in [-0.42, 0.42]:
		K.beam(b, Vector3(sx, -0.3, 0), Vector3(sx, 1.35, 0), 0.05)
	WorldProps.box(b, Vector3(1.15, 0.66, 0.06), Vector3(0, 1.0, 0.03), K.mat("grey_timber"), Vector3(-0.05, 0, 0.03), true, 0.03)
	for k in 4:
		WorldProps.box(b, Vector3(0.82 - (k % 3) * 0.14, 0.035, 0.012), Vector3(-0.02, 1.2 - k * 0.13, 0.066), K.mat("chalk"), Vector3(-0.05, 0, 0.03), false, 0.0)


func _gate_free() -> void:
	GameState.flags["py_gate"] = true
	create_tween().tween_property(_gate_plate, "position:y", 0.92, 1.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Sfx.play("stone", -6.0, 1.2)
	g.say("The ice lets go all at once, the gate jumps up, and sixty years of water that had been told to wait stops waiting.\n---\nFlick: \"It's OFF! After it! Not IN it - oh, fine, whatever you like, just keep up!\"")
	g.goal()
	GameState.save_game()


# ---------------------------------------------------------------- the launder

## One length of trough from a to b, open at the top. Returns its colliders.
func _trough(b: StaticBody3D, p: Vector3, q: Vector3, gap_side: bool = false, material: String = "grey_timber") -> Array[CollisionShape3D]:
	var d: Vector3 = q - p
	var yaw: float = atan2(d.x, d.z)
	var ln: float = d.length()
	var pitch: float = -atan2(d.y, Vector2(d.x, d.z).length())
	var rot := Vector3(pitch, yaw, 0)
	var side := Vector3(cos(yaw), 0, -sin(yaw))
	var mid: Vector3 = (p + q) * 0.5
	var out: Array[CollisionShape3D] = []
	WorldProps.box(b, Vector3(1.0, 0.07, ln + 0.05), mid - Vector3(0, 0.035, 0), K.mat(material), rot, false, 0.02)
	out.append(WorldProps.collider(b, Vector3(1.0, 0.12, ln + 0.05), mid - Vector3(0, 0.06, 0), rot))
	for sx: float in [-1.0, 1.0]:
		if gap_side and side.z * sx > 0.5:
			continue                        # the way out, at a divide (its south side)
		for k in 2:
			WorldProps.box(b, Vector3(0.065, 0.25, ln + 0.05 + 0.1 * k), mid + side * sx * (HALF_W + 0.045 + 0.012 * k) + Vector3(0, 0.125 + 0.25 * k, 0), K.mat(material if k == 0 else "timber"), rot, false, 0.02)
		out.append(WorldProps.collider(b, Vector3(0.10, 0.62, ln + 0.05), mid + side * sx * (HALF_W + 0.055) + Vector3(0, 0.22, 0), rot))
	return out


func _launder() -> void:
	var b := WorldProps.body(self, Vector3.ZERO)
	for i in _pts.size() - 1:
		if i == 5:
			continue                                    # the missing three yards
		var p: Vector3 = _pts[i]
		var q: Vector3 = _pts[i + 1]
		var cuts: Array[float] = [0.0]
		var ln: float = p.distance_to(q)
		var n: int = maxi(1, int(round(ln / 4.0)))
		for k in n:
			cuts.append(float(k + 1) / n)
		for k2 in n:
			var a: Vector3 = p.lerp(q, cuts[k2])
			var c: Vector3 = p.lerp(q, cuts[k2 + 1])
			# at a divide the first metre and a half has no south side
			if k2 == 0 and (i == 3 or i == 4):
				var e: Vector3 = a + (c - a).normalized() * 1.3
				_trough(b, a, e, true)
				_trough(b, e, c)
			else:
				_trough(b, a, c)
			_trestle(b, a, atan2(q.x - p.x, q.z - p.z))
	_trestle(b, _pts[5], PI * 0.5)
	_trestle(b, _pts[10] - Vector3(0.25, 0, 0), PI * 0.5)
	# what is missing, where it was
	missing = Node3D.new()
	add_child(missing)
	var mb := WorldProps.body(missing, Vector3.ZERO)
	mb.set_meta("nobake", true)
	_missing_shapes = _trough(mb, _pts[5], _pts[6], false, "new_timber")
	WorldProps.bake(mb)
	# and a chalk mark on the end that is left
	var note := WorldProps.body(self, _pts[5] + Vector3(-0.35, 0.28, 0.56))
	WorldProps.box(note, Vector3(0.5, 0.26, 0.02), Vector3.ZERO, K.mat("chalk"), Vector3(0, 0, 0.08), false, 0.0)
	WorldProps.plaque(self, _pts[5] + Vector3(-0.6, 0.3, 1.2), "Read the note", func() -> String:
		if fitted():
			return "\"BORROWED. BACK SOON. - O.P.\"\n\nIt is back."
		return "Three yards of launder have been taken out, very neatly, and there is a note pinned to the end:\n\n\"BORROWED. BACK SOON. - O.P.\"\n---\nThe ink has gone brown.", 1.6)
	_fit = Interactable.new("Look at the gap", 2.3, _fit_it)
	_fit.position = (_pts[5] + _pts[6]) * 0.5 + Vector3(0, 0.2, 1.1)
	add_child(_fit)
	g.spots["gap"] = [L.ground(-32.0, -20.4) + Vector3(0, 0.1, 0), PI]
	_show_missing()
	# up in the air over the town, tall trestles
	g.spots["shelf_end"] = [L.ground(-26.5, -19.4) + Vector3(0, 0.1, 0), 1.2]


## Legs down to whatever is under it.
func _trestle(b: StaticBody3D, p: Vector3, yaw: float) -> void:
	var side := Vector3(cos(yaw), 0, -sin(yaw))
	var low: float = L.height(p.x, p.z)
	var tall: float = p.y - low
	K.baulk(b, p - side * 0.75 - Vector3(0, 0.16, 0), p + side * 0.75 - Vector3(0, 0.16, 0), 0.18, 0.18)
	if tall < 0.45:
		return
	var splay: float = 0.10 + tall * 0.09
	for sx: float in [-1.0, 1.0]:
		var foot: Vector3 = p + side * sx * (0.5 + splay)
		foot.y = L.height(foot.x, foot.z) - 0.4
		var head: Vector3 = p + side * sx * 0.5 - Vector3(0, 0.2, 0)
		K.beam(b, foot, head, 0.09 if tall < 3.0 else 0.14, "timber", tall > 3.0)
	if tall > 3.0:
		var n: int = int(tall / 3.0)
		for k in n:
			var f0: float = float(k) / n
			var f1: float = float(k + 1) / n
			var w0: float = 0.5 + splay * (1.0 - f0)
			var w1: float = 0.5 + splay * (1.0 - f1)
			var y0: float = low + (tall - 0.2) * f0
			var y1: float = low + (tall - 0.2) * f1
			K.beam(b, Vector3(p.x, y0, p.z) - side * w0, Vector3(p.x, y1, p.z) + side * w1, 0.06)
			K.beam(b, Vector3(p.x, y0, p.z) + side * w0, Vector3(p.x, y1, p.z) - side * w1, 0.06)


func _show_missing() -> void:
	missing.visible = fitted()
	for s in _missing_shapes:
		s.set_deferred("disabled", not fitted())
	_fit.enabled = not fitted()
	_fit.prompt = "Fit the length of launder" if int(GameState.flags.get("py_trough", 0)) == 1 else "Look at the gap"


func has_trough() -> void:
	GameState.flags["py_trough"] = 1
	_show_missing()
	g.goal()
	GameState.save_game()


func _fit_it() -> void:
	if int(GameState.flags.get("py_trough", 0)) != 1:
		g.say("Three yards of nothing, where there ought to be three yards of launder. %s\n---\nFlick: \"You could stand there and hold your arms out. No? It was just an idea.\"" % ("Water is pouring out of the end of it and away over the edge." if (strips["m3"] as Strip).full() else "Whatever comes along here will go straight over the edge."))
		return
	GameState.flags["py_trough"] = 2
	Sfx.play("block", -5.0, 0.7)
	_show_missing()
	missing.scale = Vector3(1, 1, 1)
	g.say("It drops into its old place with a clunk, as if it had been away for the week-end. There is still a leek in it.")
	g.goal()
	GameState.save_game()


# ---------------------------------------------------------------- the two divides

func _divides() -> void:
	for k in 2:
		var at: Vector3 = [DIV1, DIV2][k]
		var b := WorldProps.body(self, Vector3.ZERO)
		# a stone gutter, sunk in the path, from under the opening to the edge, with a flat stone to cross by
		var z0: float = at.z + 0.7
		var z1: float = _edge(at.x + 0.65)
		for sx: float in [-1.0, 1.0]:
			for i in 7:
				var z: float = lerpf(z0, z1, (i + 0.5) / 7.0)
				WorldProps.box(b, Vector3(0.26, 0.24, (z1 - z0) / 7.0 * 0.95), Vector3(at.x + 0.65 + sx * 0.52, L.height(at.x + 0.65, z) + 0.01, z), K.mat("block"), Vector3(0, K.rnd(i + sx) * 0.1, 0), false, 0.05)
		# the box the board stands in, its post, and which way is which
		K.baulk(b, at + Vector3(-0.08, -0.7, 0.62), at + Vector3(-0.08, 1.15, 0.621), 0.16, 0.16)
		K.baulk(b, at + Vector3(1.38, -0.7, 0.62), at + Vector3(1.38, 0.75, 0.621), 0.14, 0.14)
		var bd := Node3D.new()
		bd.position = at + Vector3(0.0, 0.0, HALF_W + 0.06)
		add_child(bd)
		WorldProps.box(bd, Vector3(1.28, 0.62, 0.07), Vector3(0.66, 0.31, 0), K.mat("red_paint"), Vector3.ZERO, false, 0.02)
		WorldProps.box(bd, Vector3(0.07, 1.0, 0.09), Vector3(0.1, 0.55, 0), K.mat("iron"), Vector3.ZERO, false, 0.01)
		K.beam(bd, Vector3(0.1, 1.02, 0), Vector3(0.85, 1.05, 0), 0.03, "iron")
		var solid := StaticBody3D.new()
		solid.collision_layer = 1
		bd.add_child(solid)
		WorldProps.collider(solid, Vector3(1.0, 0.55, 0.08), Vector3(0.62, 0.3, 0))
		bd.rotation.y = _board_yaw(k + 1)
		boards.append(bd)
		WorldProps.bake(bd)
		var it := Interactable.new("Turn the board", 1.9, _turn_board.bind(k + 1))
		it.position = at + Vector3(0.35, 0.35, 1.15)
		add_child(it)
		g.spots["board%d" % (k + 1)] = [Vector3(at.x + 0.1, L.height(at.x, -20.3) + 0.1, -20.3), PI]
		var plate := WorldProps.body(self, at + Vector3(-0.08, 1.02, 0.72))
		WorldProps.box(plate, Vector3(0.72, 0.34, 0.04), Vector3.ZERO, K.mat("grey_timber"), Vector3(0, 0, 0.05), false, 0.02)
		for q in 2:
			WorldProps.box(plate, Vector3(0.5 - q * 0.12, 0.04, 0.012), Vector3(0, 0.06 - q * 0.12, 0.026), K.mat("chalk"), Vector3(0, 0, 0.05), false, 0.0)


## Where the shelf breaks off, at this x.
static func _edge(x: float) -> float:
	var z := -20.0
	while z < -13.0 and L.height(x, z) > L.SHELF_Y - 0.5:
		z += 0.2
	return z - 0.1


## Which way a board stands: along the launder's south side (that way out is shut), or across it.
func _board_yaw(k: int) -> float:
	return 0.0 if board(k) else 0.62


func _turn_board(k: int) -> void:
	if running():
		g.say("The board is where it ought to be, and it has the look of something that would like to be left there.")
		return
	var key: String = "py_board%d" % k
	GameState.flags[key] = 1 - int(GameState.flags.get(key, 0))
	Sfx.play("stone", -8.0, 1.7)
	create_tween().tween_property(boards[k - 1], "rotation:y", _board_yaw(k), 0.35).set_trans(Tween.TRANS_BACK)
	GameState.toast("The way down to the %s is shut" % ["baths", "yard"][k - 1] if board(k) else "The way on to the wheel is shut")
	g.goal()
	GameState.save_game()


# ---------------------------------------------------------------- the water itself

func _strip(id: String, pts: PackedVector3Array, wide: float, feed: Callable, falling: bool = false, across: Vector3 = Vector3.ZERO) -> Strip:
	var s := Strip.new()
	s.name = id
	s.mat = ShaderMaterial.new()
	s.mat.shader = load("res://shaders/pyre_water.gdshader")
	s.mat.set_shader_parameter("falling", 1.0 if falling else 0.0)
	s.feed = feed
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	var run := 0.0
	for i in pts.size():
		if i > 0:
			run += pts[i].distance_to(pts[i - 1])
		var d: Vector3 = pts[mini(i + 1, pts.size() - 1)] - pts[maxi(0, i - 1)]
		d.y = 0.0
		if d.length() < 0.01:
			d = Vector3(0, 0, 1)
		d = d.normalized()
		var side: Vector3 = across if across != Vector3.ZERO else Vector3(-d.z, 0, d.x)
		for k in 3:
			var u: float = k / 2.0
			verts.append(pts[i] + side * (u - 0.5) * wide * 2.0 + (d * 0.10 * (1.0 - absf(u - 0.5) * 2.0) if falling and across == Vector3.ZERO else Vector3.ZERO))
			uvs.append(Vector2(run, u))
		if i > 0:
			for k2 in 2:
				var a: int = (i - 1) * 3 + k2
				idx.append_array(PackedInt32Array([a, a + 1, a + 3, a + 1, a + 4, a + 3]))
	s.length = run
	var mi := WorldProps.part(self, MeshKit.build(verts, uvs, idx), s.mat)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("nobake", true)
	s.mat.set_shader_parameter("head", -1.0)
	strips[id] = s
	return s


func _spray(at: Vector3, big: float = 1.0) -> CPUParticles3D:
	var p: CPUParticles3D = K.motes(Color(0.88, 0.95, 1.0), int(26 * big), 2.6 * big, 0.26 * big, 0.8)
	p.gravity = Vector3(0, -6.0, 0)
	p.position = at
	add_child(p)
	return p


func _waters() -> void:
	var up := Vector3(0, DEEP, 0)
	var piece := func(a: int, b: int) -> PackedVector3Array:
		var out := PackedVector3Array()
		for i in range(a, b + 1):
			out.append(_pts[i] + up)
		return out
	var first: PackedVector3Array = piece.call(0, 3)
	first.insert(0, Vector3(L.TARN.x + 5.2, L.TARN_Y + 0.02, L.TARN.y + 4.6))
	_strip("m1", first, HALF_W, func() -> bool: return GameState.flag("py_gate") or running())
	_strip("m2", piece.call(3, 4), HALF_W, func() -> bool: return board(1) and strips["m1"].full())
	_strip("m3", piece.call(4, 5), HALF_W, func() -> bool: return board(2) and strips["m2"].full())
	_strip("m4", piece.call(5, 10), HALF_W, func() -> bool: return fitted() and strips["m3"].full())
	# the ways it goes when it is let
	for k in 2:
		var at: Vector3 = [DIV1, DIV2][k]
		var x: float = at.x + 0.65
		var ez: float = _edge(x)
		var pts := PackedVector3Array([at + Vector3(0.65, DEEP, 0.1), at + Vector3(0.65, DEEP - 0.04, 0.55), Vector3(x, L.height(x, at.z + 1.0) + 0.12, at.z + 1.0)])
		for i in 4:
			var z: float = lerpf(at.z + 1.2, ez, (i + 1) / 4.0)
			pts.append(Vector3(x, L.height(x, z) + 0.12, z))
		_over_edge(pts, x, ez)
		if k == 0:
			for zz: float in [-11.0, -8.0, -5.5, -3.4]:
				pts.append(Vector3(lerpf(x, L.BATH.x, 0.0), L.height(x, zz) + 0.07, zz))
		else:
			pts.append(Vector3(x, L.height(x, -9.8) + 0.06, -9.8))
			pts.append(Vector3(x + 0.6, L.height(x, -7.0) + 0.05, -7.0))
		var s: Strip = _strip("side%d" % (k + 1), pts, 0.44, (func() -> bool: return not board(1) and strips["m1"].full()) if k == 0 else (func() -> bool: return not board(2) and strips["m2"].full()), true)
		if k == 1:
			s.mat.set_shader_parameter("ends", s.length)
		s.splash = _spray(Vector3(x, L.TOWN_Y + 0.3, _foot(x)), 1.3)
	var gx: float = _pts[5].x + 0.5
	var gz: float = _edge(gx)
	var fall := PackedVector3Array([_pts[5] + up + Vector3(-0.1, 0, 0), _pts[5] + up + Vector3(0.35, -0.05, 0.05), Vector3(gx, 45.55, -21.6), Vector3(gx, L.height(gx, -19.5) + 0.08, -19.5), Vector3(gx, L.height(gx, gz) + 0.08, gz)])
	_over_edge(fall, gx, gz)
	fall.append(Vector3(gx, L.height(gx, -10.0) + 0.06, -10.0))
	var sg: Strip = _strip("spill", fall, 0.46, func() -> bool: return not fitted() and strips["m3"].full(), true)
	sg.mat.set_shader_parameter("ends", sg.length)
	sg.splash = _spray(Vector3(gx, L.TOWN_Y + 0.3, _foot(gx)), 1.2)
	# off the spout, round with the wheel, and away down the tail-race to the edge of the terrace
	var over := PackedVector3Array([_pts[10] + up, _pts[10] + up + Vector3(0.22, -0.03, 0), _pts[10] + up + Vector3(0.42, -0.30, 0), _pts[10] + up + Vector3(0.52, -0.80, 0)])
	for i6 in 11:
		var a6: float = lerpf(1.85, 4.45, i6 / 10.0)
		over.append(WHEEL + Vector3(cos(a6), sin(a6), 0) * (WHEEL_R + 0.10 + 0.10 * sin(i6 * 2.0)))
	var so: Strip = _strip("over", over, 0.5, func() -> bool: return strips["m4"].full() and (running() or GameState.flag("py_ice0")), true, Vector3(0, 0, 1))
	so.splash = _spray(WHEEL + Vector3(-2.4, -4.0, 0.2), 1.5)


static func _foot(x: float) -> float:
	var z: float = _edge(x)
	while z < -8.0 and L.height(x, z) > L.TOWN_Y + 0.6:
		z += 0.2
	return z + 0.5


func _over_edge(pts: PackedVector3Array, x: float, z: float) -> void:
	var foot: float = maxf(_foot(x), z + 1.6)
	var top: float = L.height(x, z) + 0.10
	for i in 5:
		var f: float = (i + 1) / 5.0
		pts.append(Vector3(x, lerpf(top, L.TOWN_Y + 0.12, f * f), lerpf(z, foot, sqrt(f))))


## Metres along the launder at p, and how far to the side: [segment, metres, aside], or [] if p is not in it.
func _in_trough(p: Vector3) -> Array:
	if p.x < -84.0 or p.x > -16.6 or p.z > -12.4 or p.z < -28.5 or p.y < 45.6 or p.y > 48.2:
		return []
	for i in _pts.size() - 1:
		if i == 5 and not fitted():
			continue
		var a := Vector2(_pts[i].x, _pts[i].z)
		var ab := Vector2(_pts[i + 1].x, _pts[i + 1].z) - a
		var t: float = (Vector2(p.x, p.z) - a).dot(ab) / ab.length_squared()
		if t < -0.02 or t > 1.02:
			continue
		var off: Vector2 = Vector2(p.x, p.z) - (a + ab * t)
		if off.length() < HALF_W + 0.04 and p.y > lerpf(_pts[i].y, _pts[i + 1].y, t) - 0.25:
			return [i, t, off]
	return []


func _wet_at(i: int) -> bool:
	return (strips["m1" if i < 3 else ("m2" if i == 3 else ("m3" if i == 4 else "m4"))] as Strip).full()


func trough_level(p: Vector3) -> float:
	var e: Array = _in_trough(p)
	if e.is_empty() or not _wet_at(e[0]):
		return -INF
	return lerpf(_pts[e[0]].y, _pts[int(e[0]) + 1].y, clampf(e[1], 0.0, 1.0)) + DEEP


## It runs along the launder, and keeps to the middle of it.
func trough_flow(p: Vector3) -> Vector3:
	var e: Array = _in_trough(p)
	if e.is_empty() or not _wet_at(e[0]):
		return Vector3.ZERO
	var d: Vector3 = (_pts[int(e[0]) + 1] - _pts[e[0]]).normalized() * 2.4
	var off: Vector2 = e[2]
	return Vector3(d.x - off.x * 4.0, 0, d.z - off.y * 4.0)


# ---------------------------------------------------------------- the great wheel

func _wheel() -> void:
	var pit := WorldProps.body(self, Vector3.ZERO)
	# two piers of masonry for the axle to lie on, and the race the water leaves by
	for sz: float in [-1.0, 1.0]:
		var w := StaticBody3D.new()
		w.position = Vector3(WHEEL.x, 35.6, WHEEL.z + sz * 1.45)
		add_child(w)
		var top := func(s: float) -> float: return 1.6 + 3.45 * smoothstep(0.0, 1.9, s) * smoothstep(5.0, 3.1, s)
		KeepKit.stand(w, KeepKit.panel(KeepKit.straight(5.0), 5.0, top, 0.62, [[2.5, 0.75, 0.0, 1.7, 0.6]], 0.08, 0.15), K.mat("wall_warm"))
		_part(pit, MeshKit.round_box(Vector3(0.7, 0.34, 0.76), 0.06, 0.02, 4), "iron", Vector3(WHEEL.x, WHEEL.y - 0.18, WHEEL.z + sz * 1.45))
	# the race runs out under a grid to the terrace's edge
	for i in 9:
		var x: float = WHEEL.x + 2.0 + i * 0.0
		var z: float = WHEEL.z + 1.9 + i * 0.95
		for sx: float in [-1.0, 1.0]:
			WorldProps.box(pit, Vector3(0.28, 0.26, 0.9), Vector3(WHEEL.x - 3.6 + sx * 0.55, L.height(WHEEL.x - 3.6, z) + 0.03, z), K.mat("block"), Vector3(0, K.rnd(i * 3.0 + sx) * 0.08, 0), false, 0.05)
	wheel = Node3D.new()
	wheel.position = WHEEL
	add_child(wheel)
	var wb := wheel
	for sz2: float in [-0.62, 0.62]:
		_part(wb, MeshKit.ring(WHEEL_R - 0.22, WHEEL_R - 0.22, Vector2(0.22, 0.07), 44, 6), "red_paint", Vector3(0, 0, sz2), Vector3.ONE, Vector3(PI * 0.5, 0, 0))
		_part(wb, MeshKit.ring(WHEEL_R * 0.52, WHEEL_R * 0.52, Vector2(0.09, 0.06), 30, 6), "iron", Vector3(0, 0, sz2), Vector3.ONE, Vector3(PI * 0.5, 0, 0))
		for k in 8:
			var a: float = TAU * k / 8.0
			var o := Vector3(cos(a), sin(a), 0)
			var t := Vector3(-sin(a), cos(a), 0)
			K.beam(wb, o * 0.3 + t * 0.22 + Vector3(0, 0, sz2), o * (WHEEL_R - 0.35) + t * 0.05 + Vector3(0, 0, sz2), 0.085, "timber")
		_part(wb, MeshKit.column([[-0.12, 0.42, 0.42], [-0.08, 0.5, 0.5], [0.08, 0.5, 0.5], [0.12, 0.42, 0.42]], 16), "iron", Vector3(0, 0, sz2), Vector3.ONE, Vector3(PI * 0.5, 0, 0))
	for k2 in 24:
		var a2: float = TAU * k2 / 24.0
		var o2 := Vector3(cos(a2), sin(a2), 0)
		WorldProps.box(wb, Vector3(0.06, 0.62, 1.24), o2 * (WHEEL_R - 0.24), K.mat("grey_timber" if k2 % 5 else "new_timber"), Vector3(0, 0, a2 + PI * 0.5 + 0.62), false, 0.02)
		WorldProps.box(wb, Vector3(0.05, 0.52, 1.24), o2.rotated(Vector3.BACK, 0.12) * (WHEEL_R - 0.45), K.mat("timber"), Vector3(0, 0, a2 + 0.12), false, 0.02)
	_part(wb, MeshKit.column([[-1.9, 0.19, 0.19], [3.1, 0.19, 0.19]], 12), "iron", Vector3.ZERO, Vector3.ONE, Vector3(PI * 0.5, 0, 0))
	WorldProps.bake(wheel)
	# (she cannot walk through it: it is as good as a wall)
	var body := WorldProps.body(self, WHEEL)
	var cs := CollisionShape3D.new()
	var cy := CylinderShape3D.new()
	cy.radius = WHEEL_R
	cy.height = 1.5
	cs.shape = cy
	cs.rotation.x = PI * 0.5
	body.add_child(cs)
	# the drum on the same axle, and the rope that goes up from it
	drum = Node3D.new()
	drum.position = WHEEL + Vector3(0, 0, 2.35)
	add_child(drum)
	_part(drum, MeshKit.column([[-0.55, 0.95, 0.95], [-0.50, 0.95, 0.95], [-0.48, 0.62, 0.62], [0.48, 0.62, 0.62], [0.50, 0.95, 0.95], [0.55, 0.95, 0.95]], 20), "timber", Vector3.ZERO, Vector3.ONE, Vector3(PI * 0.5, 0, 0))
	for k3 in 6:
		_part(drum, MeshKit.ring(0.65, 0.65, Vector2(0.035, 0.035), 20, 5), "iron", Vector3(0, 0, -0.35 + k3 * 0.14), Vector3.ONE, Vector3(PI * 0.5, 0, 0))
	WorldProps.bake(drum)
	var stand := WorldProps.body(self, Vector3(WHEEL.x, 36.0, WHEEL.z + 3.15))
	for sx2: float in [-1.0, 1.0]:
		K.beam(stand, Vector3(sx2 * 1.5, -0.4, 0.2), Vector3(sx2 * 0.12, 4.75, 0), 0.16, "timber", true)
	K.beam(stand, Vector3(-0.85, 2.3, 0.1), Vector3(0.85, 2.3, 0.1), 0.10)
	if not running():
		var where: Array = [_pts[10] + Vector3(-0.25, 0.0, 0), Vector3(WHEEL.x - 3.0, 36.1, WHEEL.z + 0.95), Vector3(WHEEL.x + 3.3, 36.1, WHEEL.z + 0.85)]
		for i2 in 3:
			if GameState.flag("py_ice%d" % i2):
				continue
			var ice := Ice.new(1.6 if i2 == 0 else 1.75, i2 + 3)
			ice.position = where[i2]
			add_child(ice)
			ices.append(ice)
			ice.melted.connect(_ice_gone.bind(i2))
		for k4 in 13:                       # rime and icicles on the wheel itself
			var a4: float = TAU * k4 / 13.0 + 0.2
			var p4 := WHEEL + Vector3(cos(a4) * (WHEEL_R - 0.1), sin(a4) * (WHEEL_R - 0.1), 0.62 if k4 % 2 == 0 else -0.62)
			var ic := _part(self, WorldProps.mesh("py_icicle", func() -> Mesh: return MeshKit.column([[-1.0, 0.004, 0.004], [-0.5, 0.05, 0.05], [0.0, 0.12, 0.12], [0.08, 0.06, 0.06]], 7)), "ice", p4, Vector3.ONE * (0.6 + 0.8 * K.rnd(k4)))
			ic.add_to_group("py_icicles")
			ic.set_meta("nobake", true)
	g.spots["wheel"] = [L.ground(WHEEL.x - 3.2, WHEEL.z + 4.4), PI]
	WorldProps.plaque(self, Vector3(WHEEL.x + 2.9, 37.0, WHEEL.z + 3.6), "Look at the great wheel", func() -> String:
		if running():
			return "Four fathoms of oak and iron, going round as if it had never thought of doing anything else. It is louder than you expected. Everybody in the square is shouting, and nobody minds."
		return "A water-wheel as tall as a house. There is ice in every bucket, and a robin's nest in the hub, not used.\n\nCut into the pier: SHE TURNS FOR ANYBODY. FEED HER.", 2.4)


func _ice_gone(i: int) -> void:
	GameState.flags["py_ice%d" % i] = true
	if iced() == 0:
		for n in get_tree().get_nodes_in_group("py_icicles"):
			create_tween().tween_property(n, "scale", Vector3.ONE * 0.01, 1.0 + randf())
	g.goal()
	GameState.save_game()


# ---------------------------------------------------------------- the lift

func _lift() -> void:
	var b := WorldProps.body(self, Vector3(LIFT.x, 0, LIFT.y))
	var top := 62.6
	# four legs, crossed, and a wheel in the roof of it
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var foot := Vector3(sx * 1.95, L.height(LIFT.x + sx * 1.95, LIFT.y + sz * 1.75) - 0.6, sz * 1.75)
			K.baulk(b, foot, Vector3(sx * 1.72, top, sz * 1.5 + 0.001), 0.26, 0.26, "timber")
			WorldProps.collider(b, Vector3(0.3, 22.0, 0.3), Vector3(sx * 1.92, 46.0, sz * 1.72))
		var rows := 6
		for k in rows:
			var y0: float = 38.8 + k * 3.95
			var y1: float = y0 + 3.95
			K.baulk(b, Vector3(sx * 1.85, y0, -1.68), Vector3(sx * 1.85, y0, 1.68), 0.13, 0.16)
			K.beam(b, Vector3(sx * 1.85, y0, -1.66), Vector3(sx * 1.80, y1, 1.62), 0.065)
			K.beam(b, Vector3(sx * 1.85, y0, 1.66), Vector3(sx * 1.80, y1, -1.62), 0.065)
	for y: float in [40.6, 46.4, 52.2]:
		K.baulk(b, Vector3(-1.85, y, 1.66), Vector3(1.85, y, 1.66), 0.16, 0.13)
	K.baulk(b, Vector3(-1.85, 59.6, 1.6), Vector3(1.85, 59.6, 1.6), 0.18, 0.2)
	K.baulk(b, Vector3(-1.85, 59.6, -1.6), Vector3(1.85, 59.6, -1.6), 0.18, 0.2)
	# a little hipped roof over the sheave
	_part(b, WorldProps.roof_mesh(4.7, 2.5, 1.7), "slate_red", Vector3(0, top - 0.1, 0))
	K.baulk(b, Vector3(-1.9, top - 0.9, 0.18), Vector3(1.9, top - 0.9, 0.18), 0.16, 0.24)
	sheave = Node3D.new()
	sheave.position = Vector3(LIFT.x - 0.1, top - 0.9, LIFT.y - 0.25)
	add_child(sheave)
	_part(sheave, MeshKit.ring(0.72, 0.72, Vector2(0.07, 0.07), 22, 6), "iron", Vector3.ZERO, Vector3.ONE, Vector3(PI * 0.5, 0, 0))
	for k2 in 5:
		var a: float = TAU * k2 / 5.0
		K.beam(sheave, Vector3.ZERO, Vector3(cos(a), sin(a), 0) * 0.7, 0.035, "iron")
	WorldProps.bake(sheave)
	K.rope(self, WHEEL + Vector3(0.1, 0.63, 2.3), Vector3(LIFT.x - 0.8, top - 0.75, LIFT.y - 0.25), 0.5, 0.03)
	# the car
	car_y = LIFT_LOW
	car = AnimatableBody3D.new()
	car.sync_to_physics = false
	car.position = Vector3(LIFT.x, car_y, LIFT.y)
	car.set_meta("nobake", true)
	add_child(car)
	K.planking(car, Vector3(0, 0, -1.45), Vector3(0, 0, 1.45), 2.9, "grey_timber", false)
	WorldProps.collider(car, Vector3(3.0, 0.22, 2.95), Vector3(0, -0.11, 0))
	for sx2: float in [-1.0, 1.0]:
		K.baulk(car, Vector3(sx2 * 1.42, -0.14, -1.45), Vector3(sx2 * 1.42, -0.14, 1.45), 0.14, 0.18)
		for sz2: float in [-1.0, 1.0]:
			K.beam(car, Vector3(sx2 * 1.42, 0, sz2 * 1.38), Vector3(sx2 * 1.38, 2.5, sz2 * 1.30), 0.05, "iron")
		for y2: float in [0.5, 1.0]:
			K.beam(car, Vector3(sx2 * 1.41, y2, -1.38), Vector3(sx2 * 1.41, y2, 1.38), 0.035, "iron")
		WorldProps.collider(car, Vector3(0.1, 1.1, 2.8), Vector3(sx2 * 1.42, 0.55, 0))
		K.beam(car, Vector3(sx2 * 1.38, 2.5, 1.3), Vector3(sx2 * 1.38, 2.5, -1.3), 0.05, "iron")
		K.beam(car, Vector3(sx2 * 1.38, 2.5, 0), Vector3(0, 3.1, 0), 0.05, "iron")
	_part(car, MeshKit.column([[0.0, 0.05, 0.05], [0.9, 0.045, 0.045], [0.94, 0.08, 0.08], [1.02, 0.02, 0.02]], 8), "brass", Vector3(1.05, 0, -0.1), Vector3.ONE, Vector3(0, 0, -0.18))
	WorldProps.bake(car)
	_rope = K.rope(self, Vector3.ZERO, Vector3(0, 1, 0), 0.0, 0.03)
	_rope.set_meta("nobake", true)
	lift_ride = Interactable.new("Work the lever", 1.7, _go)
	lift_ride.position = Vector3(0.7, 0.9, -0.1)
	car.add_child(lift_ride)
	# a sill to walk on over
	var sill := WorldProps.body(self, Vector3.ZERO)
	var zs: float = LIFT.y + 1.55
	K.planking(sill, Vector3(LIFT.x, L.height(LIFT.x, zs + 1.1) + 0.01, zs + 1.1), Vector3(LIFT.x, LIFT_LOW - 0.005, zs), 2.8, "timber")
	# the stage at the top, out to the edge of the Step
	var deck := WorldProps.body(self, Vector3.ZERO)
	K.planking(deck, Vector3(LIFT.x, LIFT_HIGH, LIFT.y - 1.5), Vector3(LIFT.x, LIFT_HIGH, -21.6), 3.1)
	for sx3: float in [-1.0, 1.0]:
		for z: float in [-15.4, -17.6, -19.8]:
			var low: float = L.height(LIFT.x + sx3 * 1.5, z)
			K.beam(deck, Vector3(LIFT.x + sx3 * 1.5, LIFT_HIGH - 0.1, z), Vector3(LIFT.x + sx3 * 1.5, LIFT_HIGH + 1.0, z), 0.06)
			if low < LIFT_HIGH - 0.5:
				K.beam(deck, Vector3(LIFT.x + sx3 * 1.45, LIFT_HIGH - 0.2, z), Vector3(LIFT.x + sx3 * 1.45, maxf(low - 0.4, LIFT_HIGH - 4.0), minf(z - 1.0, -17.5)), 0.11)
		K.beam(deck, Vector3(LIFT.x + sx3 * 1.5, LIFT_HIGH + 0.95, -15.4), Vector3(LIFT.x + sx3 * 1.5, LIFT_HIGH + 0.95, -19.8), 0.045)
		K.beam(deck, Vector3(LIFT.x + sx3 * 1.5, LIFT_HIGH + 0.5, -15.4), Vector3(LIFT.x + sx3 * 1.5, LIFT_HIGH + 0.5, -19.8), 0.04)
		WorldProps.collider(deck, Vector3(0.1, 1.0, 4.6), Vector3(LIFT.x + sx3 * 1.5, LIFT_HIGH + 0.5, -17.6))
	for e: Array in [[Vector3(LIFT.x + 2.5, 0, LIFT.y + 2.6), LIFT_LOW], [Vector3(LIFT.x + 2.6, 0, -22.4), LIFT_HIGH]]:
		var p: Vector3 = e[0]
		p.y = L.height(p.x, p.z)
		var post := WorldProps.body(self, p)
		K.beam(post, Vector3(0, -0.3, 0), Vector3(0, 1.9, 0), 0.07)
		K.beam(post, Vector3(0, 1.85, 0), Vector3(0.45, 1.85, 0), 0.04)
		_part(post, WorldProps.mesh("py_bell", func() -> Mesh: return CanyonKit.lathe([[0.02, 0.03], [0.0, 0.10], [-0.16, 0.13], [-0.26, 0.20], [-0.26, 0.17], [-0.10, 0.09]], 14)), "brass", Vector3(0.38, 1.78, 0))
		K.beam(post, Vector3(0.38, 1.55, 0), Vector3(0.38, 1.0, 0), 0.012, "rope")
		var call_ := Interactable.new("Ring for the lift", 1.8, _call.bind(float(e[1])))
		call_.position = Vector3(0.2, 1.1, 0.2)
		post.add_child(call_)
		lift_calls.append(call_)
	g.spots["lift"] = [Vector3(LIFT.x, LIFT_LOW + 0.1, LIFT.y + 0.3), PI]
	g.spots["lift_foot"] = [Vector3(LIFT.x + 0.4, L.TOWN_Y + 0.2, LIFT.y + 3.4), PI]
	g.spots["lift_top"] = [Vector3(LIFT.x, LIFT_HIGH + 0.1, -20.6), PI]


func _go() -> void:
	if not running():
		g.say("You pull the lever. Somewhere over your head a rope thinks about it.\n---\nIt goes on hanging there.")
		return
	if absf(car_y - car_to) > 0.01:
		return
	Sfx.play("stone", -7.0, 1.3)
	car_to = LIFT_HIGH if car_y < 46.0 else LIFT_LOW


func _call(y: float) -> void:
	Sfx.play("ring", -6.0, 1.0)
	if not running():
		g.say("The bell is in excellent order. It is the only part of the lift that is.")
	elif absf(car_to - y) > 0.1:
		car_to = y
	else:
		GameState.toast("The lift is here")


func _start_wheel() -> void:
	GameState.flags["py_wheel"] = true
	Sfx.play("bell", -4.0, 0.7)
	g.say("The water comes off the spout, hits the first bucket, and nothing happens. It fills the second. The third.\n---\nThen the whole wheel groans, like somebody getting out of a chair, and leans, and GOES.\n---\nAll over the square, doors are opening.\n---\nFlick: \"We did that! You and me and a leek! Quick, the lift, before anybody makes a speech!\"")
	GameState.set_objective("Ride the lift, and take the high road to the Forge's door")
	GameState.save_game()


func _physics_process(delta: float) -> void:
	# the car
	if absf(car_y - car_to) > 0.001:
		var ember := get_tree().get_first_node_in_group("player") as EmberPlayer
		var aboard: bool = ember != null and absf(ember.global_position.x - LIFT.x) < 1.45 and absf(ember.global_position.z - LIFT.y) < 1.5 and absf(ember.global_position.y - car_y) < 0.6
		if ember != null and car_to < car_y and not aboard and absf(ember.global_position.x - LIFT.x) < 1.8 and absf(ember.global_position.z - LIFT.y) < 1.9 and car_y - ember.global_position.y < 2.6 and ember.global_position.y < car_y:
			return                              # she is standing under it: it waits
		var left: float = absf(car_y - car_to)
		var gone: float = absf(car_y - (LIFT_LOW if car_to > 46.0 else LIFT_HIGH))
		var rate: float = 3.2 * clampf(minf(left, gone) * 0.7 + 0.18, 0.12, 1.0)
		var was: float = car_y
		car_y = move_toward(car_y, car_to, rate * delta)
		car.position.y = car_y
		if aboard and ember.velocity.y <= 0.1:
			ember.global_position.y += car_y - was
		sheave.rotation.z += (car_y - was) / 0.72
		if absf(car_y - car_to) < 0.001:
			Sfx.play("block", -9.0, 0.6)


func _process(delta: float) -> void:
	var day: float = GameState.daylight()
	for id: String in strips:
		var s: Strip = strips[id]
		s.mat.set_shader_parameter("day", day)
		if s.tick(delta, RUN_SPEED if id != "side1" and id != "side2" else 8.0):
			_arrived(id)
	var go: bool = running() and (strips["over"] as Strip).head > 4.0
	if not running() and iced() == 0 and (strips["over"] as Strip).full() and GameState.message_text == "":
		_start_wheel()
	turning = move_toward(turning, 1.0 if go else 0.0, delta * 0.22)
	wheel.rotation.z += turning * delta * 0.55
	drum.rotation.z = wheel.rotation.z
	_rope.position = Vector3(LIFT.x, car_y + 3.05, LIFT.y)
	_rope.scale = Vector3(1, maxf(0.1, 61.0 - car_y - 3.05), 1)
	var ember := get_tree().get_first_node_in_group("player") as Node3D
	if ember != null and turning > 0.3:
		_creak -= delta
		if _creak <= 0.0:
			_creak = 2.6
			var d: float = ember.global_position.distance_to(WHEEL)
			if d < 34.0:
				Sfx.play("splash", -20.0 - d * 0.3, 0.55)
				Sfx.play("stone", -27.0 - d * 0.3, 0.45)


## The first time water gets anywhere, somebody has something to say about it.
func _arrived(id: String) -> void:
	if running() or _said.has(id):
		return
	_said[id] = true
	match id:
		"side1":
			g.say("It takes the first way out it comes to: off the shelf, down the cliff, and in at the back of the bath-house.\n---\nFrom below, quite distinctly: \"DILLY! IT'S GONE COLD! IT'S GONE COLDER!\"\n---\nFlick: \"Wrong way. There's a red board there. Turn it?\"")
		"side2":
			g.say("The water finds the next way out, and goes over the edge like a dog that has seen another dog.\n---\nFrom below: \"MY SHEETS!\"")
		"spill":
			g.say("...and then there are three yards with no launder in them at all, and the water walks straight off the end, and over the edge.\n---\nFlick: \"There's a bit missing. There's a note, look. Somebody left a NOTE.\"")
		"m4":
			if not GameState.flag("py_ice0"):
				g.say("All the way! It runs along the high part, over the yard, right to the spout - and stops. The spout is a plug of ice, and so is half the wheel.\n---\nFlick: \"So close. You can walk along inside it, if you like. I'll shut my eyes.\"")
