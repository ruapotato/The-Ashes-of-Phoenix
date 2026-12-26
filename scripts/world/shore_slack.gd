class_name ShoreSlack
extends Node3D
## What lives at the back of the sea cave, and has been holding its breath for eleven years: the thing that breathes
## the tide. It is very old, very shy, and about the size of a chapel. Somebody grey sat with it one evening and told
## it that the next time it breathed out, everybody would drown; and, to be on the safe side, sewed its mouth shut
## with three cords of cold ash.
##
## Nothing here is done TO it. She undoes the three cords:
##   1  made fast on the west ledge: the sword (or fire) will do
##   2  made fast to an iron ring on the bottom: dive, and pull the knot
##   3  made fast to the top of the pillar in the middle of the pool, higher than anyone can climb: fire, from the high
##      shelf - and it is the water that takes her up there
## It cannot help sipping, and letting a little go. When its cheeks swell the pool runs toward its mouth; then
## everything is blown back. Each cord undone lets out a third of the breath, and the pool changes its level. The loose
## cord ends have needles in them, and come looking for her: a grey ring shows where, and a needle that has stuck in
## rock can be broken with the sword.

signal cord_cut(n: int)
signal let_go

const SIP := 3.4
const HOLD := 2.4
const HUFF := 1.3

var hp := 3                              # cords left (main reads this, and music_cue, to choose the music)
var music_cue := ""
var state := "wait"                      # wait, fight, breathe, rest
var cycle := 0.0
var pull := 0.0                          # -1 (blowing) .. 1 (sipping)
var level := 0.0                         # where the pool is
var cords: Array = []                    # [holder, body or null, done]
var needles: Array = []
var room := Vector3.ZERO                 # the middle of the chamber, at the first water level (parent space)
var _t := 0.0
var _st := 0.0
var _face: Node3D
var _cheeks: Array[Node3D] = []
var _lids: Array[Node3D] = []
var _eyes: Array[Node3D] = []
var _jaw: Node3D
var _lip: Node3D
var _beard: Array[Node3D] = []
var _skin: ShaderMaterial
var _breath: CPUParticles3D
var _sup: CPUParticles3D
var _open := 0.0
var _puff := 0.6
var _blink := 2.0
var _hit_t := 0.0
var _hic := 0.0
var _root: Node3D


func _init(p_root: Node3D, p_room: Vector3) -> void:
	_root = p_root
	room = p_room
	name = "Slack"
	add_to_group("enemy")
	add_to_group("flare_target")
	_build()


func _build() -> void:
	_skin = Mats.toon(Color.WHITE, {"outline": 0.03, "rim": 0.35, "rim_color": Color(0.6, 0.9, 0.9), "shade_soft": 0.12, "emission": Color(0.015, 0.03, 0.035)})
	var hide_ := Color(0.34, 0.50, 0.56)
	var back := Color(0.22, 0.33, 0.42)
	var pale := Color(0.78, 0.78, 0.68)
	var rose := Color(0.86, 0.52, 0.48)
	_face = Node3D.new()
	add_child(_face)
	FoeKit.part(_face, FoeKit.shape("slack_head", func() -> Array:
		var b: Array = [FoeKit.lump(Vector3(0, 1.2, -4.6), Vector3(8.6, 6.6, 5.6), hide_, back, 0.07, 5), FoeKit.lump(Vector3(0, 4.6, -3.6), Vector3(5.6, 3.0, 4.0), back, back, 0.12, 8),
			FoeKit.lump(Vector3(0, -1.9, -1.9), Vector3(5.0, 1.9, 2.2), pale, pale, 0.04, 6)]
		var r := RandomNumberGenerator.new()
		r.seed = 4
		for i in 34:      # barnacles, and old scars, and somebody's anchor grown in
			var a: float = r.randf_range(-1.25, 1.25)
			var h: float = r.randf_range(0.15, 1.15)
			var d := Vector3(sin(a) * cos(h), sin(h), cos(a) * cos(h))
			var p: Vector3 = Vector3(0, 1.2, -4.6) + d * Vector3(8.5, 6.5, 5.5)
			var s: float = r.randf_range(0.16, 0.42)
			b.append(FoeKit.lump(p, Vector3(s, s * 0.7, s), Color(0.80, 0.76, 0.66), Color(0.5, 0.46, 0.42), 0.2, i))
			b.append(FoeKit.lump(p + d * s * 0.55, Vector3(s, s * 0.7, s) * 0.42, Color(0.18, 0.16, 0.18)))
		b.append(FoeKit.stick(Vector3(-3.2, 5.4, -1.0), Vector3(-5.0, 7.2, -0.6), 0.16, 0.12, Color(0.40, 0.26, 0.20)))
		b.append(FoeKit.stick(Vector3(-5.7, 6.4, -0.4), Vector3(-4.3, 7.7, -0.8), 0.09, 0.09, Color(0.40, 0.26, 0.20)))
		for sx: float in [-1.0, 1.0]:
			b.append(FoeKit.lump(Vector3(sx * 1.25, 1.55, 0.92), Vector3(0.75, 0.55, 0.45), hide_, back, 0.05, 11))
			b.append(FoeKit.lump(Vector3(sx * 1.25, 1.50, 1.26), Vector3(0.34, 0.24, 0.14), Color(0.10, 0.10, 0.13)))
			b.append(FoeKit.lump(Vector3(sx * 4.3, 3.5, 0.1), Vector3(1.75, 1.6, 1.25), hide_, back, 0.05, 12))
		return b, 0.30, 0.5), _skin)
	# the mouth: two long lips, and the dark between them
	_lip = FoeKit.pivot(_face, Vector3(0, -0.35, 1.0))
	FoeKit.part(_lip, FoeKit.shape("slack_lip_top", func() -> Array:
		var pts: PackedVector3Array = MeshKit.bezier(Vector3(-4.7, -0.15, -1.5), Vector3(-2.6, 0.75, 0.75), Vector3(2.6, 0.75, 0.75), Vector3(4.7, -0.15, -1.5), 18)
		return [FoeKit.bit(MeshKit.tube(pts, MeshKit.taper(19, Vector2(0.30, 0.30), Vector2(0.62, 0.62), 0.5, 0.30), 12), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, rose, rose)], 0.2), _skin)
	_jaw = FoeKit.pivot(_face, Vector3(0, -0.75, 1.0))
	FoeKit.part(_jaw, FoeKit.shape("slack_lip_low", func() -> Array:
		var pts: PackedVector3Array = MeshKit.bezier(Vector3(-4.6, 0.10, -1.5), Vector3(-2.6, -0.45, 0.85), Vector3(2.6, -0.45, 0.85), Vector3(4.6, 0.10, -1.5), 18)
		return [FoeKit.bit(MeshKit.tube(pts, MeshKit.taper(19, Vector2(0.30, 0.30), Vector2(0.74, 0.70), 0.5, 0.30), 12), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, rose, rose), FoeKit.lump(Vector3(0, -1.5, -0.6), Vector3(4.4, 1.6, 1.9), pale, pale, 0.04, 7)]), _skin)
	FoeKit.part(_face, WorldProps.ball(), ShoreKit.mat("black"), Vector3(0, -0.6, -0.1), Vector3(4.0, 1.75, 1.45))
	for sx2: float in [-1.0, 1.0]:
		var c: Node3D = FoeKit.pivot(_face, Vector3(sx2 * 4.9, -0.6, -0.9))
		FoeKit.part(c, FoeKit.shape("slack_cheek_%d" % int(sx2), func() -> Array:
			var b2: Array = [FoeKit.lump(Vector3.ZERO, Vector3(2.5, 2.3, 2.2), hide_.lightened(0.10), pale, 0.04, 14)]
			for k in 6:
				b2.append(FoeKit.lump(Vector3(sx2 * (0.4 + 0.3 * (k % 3)), 0.9 - k * 0.32, 1.9 - 0.12 * k), Vector3(0.26, 0.20, 0.12), rose.lerp(hide_, 0.4)))
			return b2, 0.25, 0.6), _skin)
		_cheeks.append(c)
		var e: Node3D = FoeKit.pivot(_face, Vector3(sx2 * 4.35, 3.75, 1.05))
		FoeKit.part(e, WorldProps.ball(), Mats.toon(Color(0.98, 0.90, 0.62), {"color2": Color(0.90, 0.62, 0.28), "gradient": 1.0, "emission": Color(0.35, 0.25, 0.08), "outline": 0.02, "spec": 1.0}), Vector3.ZERO, Vector3(1.0, 0.98, 0.62))
		FoeKit.part(e, WorldProps.ball(), Mats.toon(Color(0.05, 0.05, 0.08), {"outline": 0.0, "spec": 1.0}), Vector3(0, 0, 0.46), Vector3(0.52, 0.30, 0.22))
		FoeKit.part(e, WorldProps.ball(), Mats.toon(Color.WHITE, {"emission": Color(0.9, 0.9, 0.9), "outline": 0.0}), Vector3(0.22, 0.22, 0.60), Vector3(0.11, 0.11, 0.06))
		_eyes.append(e)
		var lid: Node3D = FoeKit.pivot(_face, Vector3(sx2 * 4.35, 3.75, 1.0))
		FoeKit.part(lid, FoeKit.shape("slack_lid", func() -> Array: return [FoeKit.bit(MeshKit.tube(PackedVector3Array([Vector3(0, 1.16, 0), Vector3(0, 1.02, 0), Vector3(0, 0.60, 0), Vector3(0, 0.04, 0), Vector3(0, 0.0, 0)]), [Vector2(0.10, 0.08), Vector2(0.62, 0.45), Vector2(1.05, 0.72), Vector2(1.14, 0.80), Vector2(1.08, 0.74)], 18), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, hide_, hide_)], 0.2), _skin)
		_lids.append(lid)
	# weed: eyebrows, and a beard
	var weed: ShaderMaterial = Mats.toon(Color(0.24, 0.34, 0.16), {"color2": Color(0.62, 0.62, 0.24), "gradient": 1.0, "outline": 0.01, "double_sided": true})
	for k2 in 15:
		var x: float = -4.2 + k2 * 0.6
		var b3: Node3D = FoeKit.pivot(_jaw, Vector3(x, -0.9 - 0.4 * cos(x * 0.33), 1.0 - x * x * 0.10))
		var l: float = 2.4 + 1.6 * absf(sin(k2 * 2.7))
		FoeKit.part(b3, MeshKit.tube(MeshKit.bezier(Vector3.ZERO, Vector3(0.25, -l * 0.3, 0.3), Vector3(-0.25, -l * 0.7, 0.1), Vector3(0.1, -l, 0.2), 8), MeshKit.taper(9, Vector2(0.16, 0.05), Vector2(0.30, 0.04), 0.45), 7), weed)
		_beard.append(b3)
	for sx3: float in [-1.0, 1.0]:
		for k3 in 6:
			var q := Vector3(sx3 * (3.2 + k3 * 0.48), 5.15 - absf(k3 - 2.0) * 0.10, 0.75 - k3 * 0.12)
			FoeKit.part(_face, MeshKit.tube(MeshKit.bezier(q, q + Vector3(sx3 * 0.2, 0.7, 0.3), q + Vector3(sx3 * 0.7, 0.7, 0.6), q + Vector3(sx3 * 0.95, 0.1, 0.6), 7), MeshKit.taper(8, Vector2(0.10, 0.04), Vector2(0.20, 0.05), 0.4), 7), weed)
	_breath = FoeKit.motes(Color(0.86, 0.98, 1.0, 0.8), 110, 13.0, 0.42, 1.5)
	_breath.direction = Vector3(0, 0.12, 1)
	_breath.spread = 24.0
	_breath.gravity = Vector3(0, 1.5, 0)
	_breath.emission_sphere_radius = 1.6
	_breath.position = Vector3(0, -0.4, 2.0)
	add_child(_breath)
	_sup = FoeKit.motes(Color(0.70, 0.92, 0.95, 0.6), 70, 5.5, 0.22, 1.7)
	_sup.direction = Vector3(0, 0.05, -1)
	_sup.spread = 14.0
	_sup.gravity = Vector3.ZERO
	_sup.emission_sphere_radius = 4.0
	_sup.position = Vector3(0, 0.2, 11.0)
	add_child(_sup)


# ---------------------------------------------------------------- the cords

static func ash() -> ShaderMaterial:
	return Mats.toon(Color(0.66, 0.67, 0.72), {"color2": Color(0.42, 0.43, 0.50), "gradient": 1.0, "emission": Color(0.05, 0.07, 0.12), "outline": 0.014, "rim": 0.8, "rim_color": Color(0.7, 0.8, 1.0)})


## One cord: sewn over and over through a third of the mouth, and away to where it is made fast (`peg`, parent space).
func cord(i: int, peg: Vector3, dive: bool) -> void:
	var h := Node3D.new()
	_root.add_child(h)
	var m: ShaderMaterial = ash()
	var x0: float = [-3.7, 1.0, -1.3][i]
	var line := PackedVector3Array()
	for k in 9:
		var x: float = x0 + k * 0.32
		var z: float = 1.95 - x * x * 0.105
		line.append(position + Vector3(x, 0.42 if k % 2 == 0 else -1.55, z + (0.22 if k % 2 == 0 else 0.30)))
	WorldProps.part(h, MeshKit.tube(line, ShoreKit.even(9, 0.13), 7), m)
	var from: Vector3 = line[8 if i == 1 else 0]
	WorldProps.part(h, MeshKit.tube(MeshKit.bezier(from, from.lerp(peg, 0.3) - Vector3(0, 0.8, 0), from.lerp(peg, 0.7) - Vector3(0, 0.8, 0), peg, 14), ShoreKit.even(15, 0.10), 7), m)
	var b := ShoreCord.new(self, i)
	b.position = peg
	_root.add_child(b)
	WorldProps.part(b, MeshKit.ring(0.34, 0.34, Vector2(0.07, 0.07), 18, 7), WorldProps.mat("iron"), Vector3(0, 0.30, 0), Vector3.ONE, Vector3(PI * 0.5, 0, 0))
	WorldProps.part(b, MeshKit.column([[-0.3, 0.16, 0.16], [0.02, 0.12, 0.12]], 8), WorldProps.mat("iron"))
	for k2 in 5:
		WorldProps.part(b, MeshKit.ring(0.20 + 0.03 * (k2 % 2), 0.17, Vector2(0.055, 0.055), 14, 6), m, Vector3(0.03 * sin(k2 * 2.0), 0.18 + k2 * 0.10, 0.02), Vector3.ONE, Vector3(0.4 * sin(k2 * 1.7), k2 * 1.1, 0.4))
	var glow := OmniLight3D.new()
	glow.light_color = Color(0.62, 0.74, 1.0)
	glow.light_energy = 1.6
	glow.omni_range = 6.0
	glow.position.y = 0.8
	b.add_child(glow)
	if dive:
		b.collision_layer = 0
		var it := Interactable.new("Pull the knot", 2.6, func() -> void: cut(i))
		it.position.y = 0.6
		it.set_meta("sunken", true)
		b.add_child(it)
	cords.append([h, b, false])


## A cord is only to be undone in its turn (they are wound over one another).
func ready_for(i: int) -> bool:
	return state == "fight" and i == 3 - hp


func cut(i: int) -> void:
	if not ready_for(i) or bool(cords[i][2]):
		if state == "fight" and not bool(cords[i][2]):
			Sfx.play("block", -8.0, 1.4)
			GameState.toast("Another cord is wound over this one")
		return
	cords[i][2] = true
	hp -= 1
	Sfx.play("shatter", -2.0, 0.6)
	var b: Node3D = cords[i][1]
	FoeKit.puff_in(_root, b.position + _root.position + Vector3(0, 0.4, 0), Color(0.62, 0.62, 0.68), 40, 3.5, 0.24)
	var h: Node3D = cords[i][0]
	for c in h.get_children():
		if c is MeshInstance3D:
			create_tween().tween_property(c, "transparency", 1.0, 0.7)
	b.queue_free()
	get_tree().create_timer(0.8).timeout.connect(h.queue_free)
	_hic = 1.0
	cycle = SIP + HOLD                         # and out comes a third of it
	cord_cut.emit(3 - hp)
	if hp <= 0:
		state = "breathe"
		_st = 0.0
		music_cue = ""
		remove_from_group("enemy")
		for n: Node in needles:
			if is_instance_valid(n):
				(n as ShoreNeedle).crumble()
		needles.clear()
	else:
		var n2 := ShoreNeedle.new(self)
		n2.position = room + Vector3(hp * 5.0 - 7.0, 9.0, 2.0)
		_root.add_child(n2)
		needles.append(n2)


func begin() -> void:
	if state == "wait":
		state = "fight"
		cycle = 0.0
		music_cue = "boss"


## Fallen, or gone out and come back: the cords already undone stay undone, and it all goes on from there.
func at_rest() -> void:
	state = "rest"
	hp = 0
	music_cue = ""
	remove_from_group("enemy")
	for c: Array in cords:
		if is_instance_valid(c[0]):
			(c[0] as Node).queue_free()
		if is_instance_valid(c[1]):
			(c[1] as Node).queue_free()


## The way the pool is running, for a swimmer at this place.
func current(p: Vector3) -> Vector3:
	if pull == 0.0:
		return Vector3.ZERO
	var to: Vector3 = global_position + Vector3(0, -0.5, 2.0) - p
	var d: float = to.length()
	to.y = 0.0
	return to.normalized() * pull * (2.7 if pull > 0.0 else 5.5) * clampf(1.25 - d / 34.0, 0.25, 1.0)


# ---------------------------------------------------------------- the frame

func _physics_process(delta: float) -> void:
	if GameState.message_text != "":
		return
	_t += delta
	_st += delta
	_hit_t = maxf(0.0, _hit_t - delta)
	_hic = maxf(0.0, _hic - delta * 0.7)
	var ember := get_tree().get_first_node_in_group("player") as EmberPlayer
	var want := 0.0
	match state:
		"fight":
			cycle += delta
			var span: float = SIP + HOLD + HUFF + 1.2
			var u: float = fposmod(cycle, span)
			pull = 0.0
			if u < SIP:
				pull = smoothstep(0.0, 0.6, u)
			elif u > SIP + HOLD and u < SIP + HOLD + HUFF:
				pull = -1.0
			if u - delta < SIP + HOLD and u >= SIP + HOLD:
				Sfx.play("splash", -4.0, 0.5)
			elif u - delta < 0.0:
				Sfx.play("wisp", -8.0, 0.4)
			# the pool: as it was; high once one cord is gone; and once two are gone, it cannot settle
			match 3 - hp:
				0:
					want = 0.0
				1:
					want = 3.2
				_:
					want = 1.6 - 1.75 * cos(TAU * cycle / 13.0)
			level = move_toward(level, want, delta * 1.7)
			if ember != null and _hit_t <= 0.0 and pull > 0.0 and ember.global_position.distance_to(global_position + Vector3(0, -1.6, 2.0)) < 3.4:
				_hit_t = 1.5
				ember.hurt(1, global_position)
				ember.velocity = Vector3(0, 1.0, 9.0)
				Sfx.play("splash", -3.0, 0.7)
		"breathe":
			# eleven years of it
			pull = -1.0 if _st < 5.0 else 0.0
			level = move_toward(level, -3.4 if _st < 6.0 else 0.0, delta * (1.9 if _st < 6.0 else 1.1))
			if ember != null and _st < 5.0:
				var cam := get_viewport().get_camera_3d()
				if cam != null:
					cam.h_offset = sin(_t * 37.0) * 0.05 * (1.0 - _st / 5.0)
					cam.v_offset = cos(_t * 31.0) * 0.05 * (1.0 - _st / 5.0)
			if fmod(_st, 0.7) < delta and _st < 5.0:
				Sfx.play("splash", -5.0 - _st, 0.35 + _st * 0.05)
			if _st > 9.5:
				var cam2 := get_viewport().get_camera_3d()
				if cam2 != null:
					cam2.h_offset = 0.0
					cam2.v_offset = 0.0
				state = "rest"
				let_go.emit()
		"rest":
			pull = 0.0
			level = move_toward(level, 0.25 * sin(_t * 0.5), delta * 0.4)
		_:
			pull = 0.0
	_pose(delta, ember)


func _pose(delta: float, ember: EmberPlayer) -> void:
	var done: int = 3 - hp
	var puff := 0.62
	var open := 0.0
	var lid := 0.18                              # 0 wide open .. 1 shut
	match state:
		"fight":
			puff = 0.62 + (0.38 * maxf(pull, 0.0)) - done * 0.10
			if pull < 0.0:
				puff = 0.30
				open = 0.12 + done * 0.22
			elif pull == 0.0 and fposmod(cycle, SIP + HOLD + HUFF + 1.2) < SIP + HOLD:
				puff = 0.95 + sin(_t * 26.0) * 0.02
			lid = 0.02 if pull != 0.0 else 0.22
		"breathe":
			puff = 0.05 if _st < 5.0 else 0.0
			open = 1.0 if _st < 5.0 else 0.15
			lid = 0.55 if _st < 5.0 else 0.85
		"rest":
			puff = 0.10 + 0.10 * sin(_t * 0.5)
			open = 0.10
			lid = 1.0
	_puff = lerpf(_puff, puff, 1.0 - exp(-5.0 * delta))
	_open = lerpf(_open, open, 1.0 - exp(-7.0 * delta))
	for i in 2:
		_cheeks[i].scale = Vector3.ONE * (0.72 + 0.52 * _puff)
	_jaw.position.y = -0.75 - _open * 1.5
	_lip.position.y = -0.35 + _open * 0.35
	_lip.scale = Vector3(1.0 - 0.25 * _open, 1, 1.0 + 0.10 * _open)
	_jaw.scale = Vector3(1.0 - 0.25 * _open, 1, 1.0 + 0.10 * _open)
	_blink -= delta
	if _blink < 0.0:
		_blink = randf_range(2.0, 5.0)
	var shut: float = maxf(lid, 1.0 if _blink < 0.16 else 0.0)
	for l in _lids:
		l.rotation.x = lerp_angle(l.rotation.x, lerpf(-1.05, 1.15, shut), 1.0 - exp(-18.0 * delta))
		l.scale.y = lerpf(0.75, 1.0, shut)
	for e0 in _eyes:
		e0.scale = Vector3.ONE * lerpf(1.0, 0.74, shut * shut)      # (drawn in, behind the lid)
	if ember != null:
		for e in _eyes:
			var to: Vector3 = (_face.global_transform.affine_inverse() * (ember.global_position + Vector3(0, 1, 0))) - e.position
			e.rotation = Vector3(clampf(-atan2(to.y, maxf(1.0, to.z)), -0.3, 0.45), clampf(atan2(to.x, maxf(1.0, to.z)), -0.5, 0.5), 0)
	for k in _beard.size():
		_beard[k].rotation = Vector3(sin(_t * 1.1 + k * 0.7) * 0.14 - pull * 0.5, 0, sin(_t * 0.8 + k) * 0.12)
	_face.position = Vector3(0, sin(_t * 0.7) * 0.10 + _hic * absf(sin(_t * 9.0)) * 0.4, _puff * 0.2)
	_breath.emitting = pull < 0.0
	_sup.emitting = pull > 0.2


# ---------------------------------------------------------------- the place a cord is made fast

class ShoreCord:
	extends StaticBody3D
	var slack: ShoreSlack
	var n: int

	func _init(p_slack: ShoreSlack, p_n: int) -> void:
		slack = p_slack
		n = p_n
		add_to_group("flare_target")
		var cs := CollisionShape3D.new()
		var cyl := CylinderShape3D.new()
		cyl.radius = 0.45
		cyl.height = 1.3
		cs.shape = cyl
		cs.position.y = 0.55
		add_child(cs)

	func take_hit(_from: Node3D, _dmg: int) -> void:
		if collision_layer != 0:
			slack.cut(n)

	func on_flare(at: Vector3) -> void:
		if collision_layer != 0 and at.distance_to(global_position + Vector3(0, 0.5, 0)) < 1.5:
			slack.cut(n)


## The needle on a loose end. It hangs over her, marks the place with a ring of frost, and comes straight down. In deep
## water it is spent before it reaches her; in rock it sticks, and can be broken for a while.
class ShoreNeedle:
	extends StaticBody3D
	var slack: ShoreSlack
	var state := "hang"
	var st := 0.0
	var mark: MeshInstance3D
	var aim := Vector3.ZERO
	var floor_y := 0.0
	var gone := 0.0
	var _body: Node3D
	var _hit := false

	func _init(p_slack: ShoreSlack) -> void:
		slack = p_slack
		add_to_group("enemy")
		collision_mask = 0
		_body = Node3D.new()
		add_child(_body)
		var m: ShaderMaterial = ShoreSlack.ash()
		WorldProps.part(_body, MeshKit.tube(PackedVector3Array([Vector3(0, 0, 0), Vector3(0, 0.5, 0), Vector3(0, 1.9, 0), Vector3(0, 2.3, 0)]), [0.01, 0.07, 0.10, 0.05], 8), m)
		WorldProps.part(_body, MeshKit.ring(0.17, 0.10, Vector2(0.045, 0.045), 14, 6), m, Vector3(0, 2.42, 0), Vector3(1, 1, 2.0), Vector3(0, 0, PI * 0.5))
		WorldProps.part(_body, MeshKit.tube(MeshKit.bezier(Vector3(0, 2.5, 0), Vector3(0.5, 4.0, 0.2), Vector3(-0.6, 6.0, -0.2), Vector3(0.2, 9.0, 0), 12), ShoreKit.even(13, 0.06), 6), m)
		var cs := CollisionShape3D.new()
		var cap := CapsuleShape3D.new()
		cap.radius = 0.35
		cap.height = 2.0
		cs.shape = cap
		cs.position.y = 1.1
		add_child(cs)
		mark = FoeKit.blot(Color(0.72, 0.84, 1.0, 0.75))
		mark.visible = false
		add_child(mark)

	func take_hit(_from: Node3D, _dmg: int) -> void:
		if state == "stuck":
			gone = 9.0
			go("gone")
			mark.visible = false
			visible = false
			collision_layer = 0
			Sfx.play("shatter", -6.0, 1.3)
			FoeKit.puff_in(get_parent(), global_position + Vector3(0, 1.0, 0), Color(0.62, 0.62, 0.68), 26, 2.4, 0.2)
		else:
			Sfx.play("block", -9.0, 1.7)

	func go(s: String) -> void:
		state = s
		st = 0.0

	func crumble() -> void:
		FoeKit.puff_in(get_parent(), global_position + Vector3(0, 1.0, 0), Color(0.62, 0.62, 0.68), 30, 2.4, 0.2)
		queue_free()

	func _physics_process(delta: float) -> void:
		if GameState.message_text != "" or slack.state != "fight":
			return
		st += delta
		var ember := get_tree().get_first_node_in_group("player") as EmberPlayer
		if ember == null:
			return
		var top: float = maxf(ember.global_position.y, slack.level) + 5.5
		match state:
			"gone":
				if st > gone:
					visible = true
					collision_layer = 1
					global_position = slack.global_position + Vector3(0, 9, 4)
					go("hang")
			"hang":
				var over: Vector3 = ember.global_position + Vector3(sin(st * 1.7) * 1.2, 0, cos(st * 1.3) * 1.2)
				over.y = top
				global_position = global_position.lerp(over, 1.0 - exp(-2.2 * delta))
				_body.rotation = Vector3(sin(st * 2.0) * 0.15, st, 0)
				if st > 3.0 + float(slack.needles.find(self)) * 1.4:
					aim = ember.global_position + Vector3(ember.velocity.x, 0, ember.velocity.z) * 0.35
					var q := PhysicsRayQueryParameters3D.create(Vector3(aim.x, top, aim.z), Vector3(aim.x, -9.0, aim.z), 1, [get_rid(), ember.get_rid()])
					var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(q)
					floor_y = (hit["position"] as Vector3).y if not hit.is_empty() else -8.0
					mark.visible = true
					_hit = false
					Sfx.play("ring", -10.0, 2.2)
					go("mark")
			"mark":
				global_position = global_position.lerp(Vector3(aim.x, top, aim.z), 1.0 - exp(-9.0 * delta))
				_body.rotation = Vector3.ZERO
				mark.global_transform = Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * lerpf(1.5, 0.75, minf(1.0, st / 0.85))), Vector3(aim.x, maxf(floor_y, slack.level) + 0.07, aim.z))
				if st > 0.95:
					Sfx.play("swing", -6.0, 1.7)
					go("stab")
			"stab":
				global_position.y -= 26.0 * delta
				var low: float = maxf(floor_y, slack.level - 1.7)
				if not _hit and Vector2(ember.global_position.x - global_position.x, ember.global_position.z - global_position.z).length() < 0.75 and global_position.y < ember.global_position.y + 1.7 and global_position.y > ember.global_position.y - 1.0:
					_hit = true
					ember.hurt(1, global_position + Vector3(0.1, 0, 0.1))
				if global_position.y <= low:
					global_position.y = low - (0.25 if low == floor_y else 0.0)
					mark.visible = false
					if low == floor_y:
						Sfx.play("stone", -5.0, 1.8)
						go("stuck")
					else:
						Sfx.play("splash", -9.0, 1.5)
						go("lift")
			"stuck":
				_body.rotation.z = sin(st * 24.0) * 0.07 * maxf(0.0, 1.0 - st)
				if st > 2.1:
					go("lift")
			"lift":
				global_position.y += 6.0 * delta
				if global_position.y > top - 1.0 or st > 1.6:
					go("hang")
