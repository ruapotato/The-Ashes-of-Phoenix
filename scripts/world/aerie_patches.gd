class_name AeriePatches
extends CharacterBody3D
## OLD PATCHES - a practice kite, let up a hundred years ago and never wound in. More patch than kite by now. It has a
## painted face, a tail of bows, and a line that runs to a winch on the floor.
##
## It rides the wind off the loft's four vents, one blowing at a time.
##   It circles over her head, out of reach of a sword, and a sword only makes the cloth billow. Then its line hums and
##   its nose comes round (the tell), and it stoops: a raised shield or a step aside, and it climbs away again.
##   But it is still on its line, and the line is still on the winch. Each knock on the winch takes a turn of line in:
##   the drum clacks round, and the kite circles lower and closer. Three turns and it is hauled down on the floor,
##   tangled in its own line, and can be cut - until it tears free and the line runs out again. Left alone, the winch
##   slips back a turn now and then.
## Half gone, it stoops twice running, and drags its tail round the floor in between.

signal died

const MAX_HP := 9
const HIGH := 4.4
const RING := 7.8
const TURNS := 3               # knocks on the winch that bring it down
const SLIP := 6.0              # seconds before the winch, left alone, lets a turn go

var hp: int = MAX_HP
var music_cue := "combat"
var home := Vector3.ZERO
var vents: Array[AerieKit.Vent] = []
var state := "wake"            # wake, circle, aim, stoop, rise, haul, tangled, gone
var felled := 0                # for tests
var turned := 0
var stuck_n := 0
var _t := 0.0
var _timer := 1.8
var _a := -PI * 0.5
var _hurt := 0.0
var _dealt := 0
var _again := false
var _second := false
var _hit := false
var _dir := Vector3.DOWN
var _vent := 0
var _vent_t := 0.0
var _hinted := false
var _body: Node3D
var _skin: ShaderMaterial
var _wings: Array[Node3D] = []
var _tail: Array[Node3D] = []
var _trail: PackedVector3Array = PackedVector3Array()
var _line: MeshInstance3D
var _winch: Node3D
var _mark: MeshInstance3D
var _shade: MeshInstance3D            # where it is, for anyone looking at the floor
var _shape: CollisionShape3D
var _sweep := 0.0
var turns := 0                 # line taken in
var reeled := 0                # times it has been hauled down (for tests)
var _slip := 0.0
var _drum := 0.0               # how far the drum has still to go round
var _crank: Node3D


func _init() -> void:
	add_to_group("enemy")
	collision_mask = 0
	_body = Node3D.new()
	add_child(_body)
	_skin = Mats.toon(Color.WHITE, {"outline": 0.0, "double_sided": true, "shade_soft": 0.25, "emission": Color(0.10, 0.08, 0.06)})
	# (it is made nose toward +z, belly down: a broad ray of a thing, sewn out of everybody's scraps)
	FoeKit.part(_body, FoeKit.shape("patches_body", func() -> Array:
		var cream := Color(0.94, 0.84, 0.62)
		var b: Array = [FoeKit.bit(MeshKit.tube(PackedVector3Array([Vector3(0, 0, 1.75), Vector3(0, 0.05, 1.3), Vector3(0, 0.12, 0.5), Vector3(0, 0.12, -0.4), Vector3(0, 0.04, -1.3), Vector3(0, 0, -1.7)]), [Vector2(0.05, 0.03), Vector2(0.42, 0.10), Vector2(0.80, 0.20), Vector2(0.72, 0.18), Vector2(0.28, 0.10), Vector2(0.05, 0.04)], 16), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, cream, cream.darkened(0.12))]
		var dyes: Array = [Color(0.78, 0.24, 0.15), Color(0.10, 0.48, 0.50), Color(0.94, 0.66, 0.20), Color(0.36, 0.22, 0.46), Color(0.24, 0.48, 0.26)]
		for under: float in [1.0, -1.0]:
			for i in 13:
				var x: float = 0.60 * sin(i * 2.3) * (1.0 - 0.35 * absf(i - 5.0) / 7.0)
				var z: float = 0.95 - i * 0.19
				var top: float = 0.30 - 0.13 * absf(x) - 0.08 * absf(z - 0.1) if under > 0.0 else -0.085 + 0.10 * absf(x) + 0.06 * absf(z - 0.1)
				b.append(FoeKit.bit(MeshKit.round_box(Vector3(0.50, 0.035, 0.44), 0.015), Vector3(x, top, z), Vector3.ONE, Vector3(0, i * 0.7, -x * 0.35 * under), dyes[(i + int(under)) % 5]))
				for j in 4:
					var a: float = i * 0.7 + j * PI * 0.5
					b.append(FoeKit.stick(Vector3(x + sin(a) * 0.19, top + 0.02 * under, z + cos(a) * 0.19), Vector3(x + sin(a) * 0.30, top + 0.01 * under, z + cos(a) * 0.30), 0.012, 0.012, Color(0.20, 0.12, 0.09), Vector3(0, 0.02 * under, 0), 4))
		return b, 0.2), _skin)
	var spar := Mats.toon(Color(0.44, 0.27, 0.15), {"color2": Color(0.62, 0.42, 0.24), "gradient": 1.0, "outline": 0.012})
	FoeKit.part(_body, MeshKit.tube(PackedVector3Array([Vector3(0, 0.02, 1.95), Vector3(0, 0.24, 0.4), Vector3(0, 0.05, -1.8)]), [0.05, 0.06, 0.04], 7), spar)
	for sx: float in [-1.0, 1.0]:
		var w: Node3D = FoeKit.pivot(_body, Vector3(sx * 0.45, 0.10, 0.1))
		FoeKit.part(w, FoeKit.shape("patches_wing_%d" % int(sx), func() -> Array:
			var dyes: Array = [Color(0.78, 0.24, 0.15), Color(0.94, 0.84, 0.62), Color(0.10, 0.48, 0.50), Color(0.94, 0.66, 0.20)]
			var b: Array = []
			for i in 5:            # gores of cloth, front to back, each its own colour, drawn in to the tip
				var z0: float = 1.05 - i * 0.50
				var tip := Vector3(sx * (2.15 - 0.12 * absf(i - 1.5)), 0.16, 0.25 - i * 0.16)
				b.append(FoeKit.bit(MeshKit.tube(PackedVector3Array([Vector3(0, 0, z0 - 0.25), Vector3(sx * 0.8, 0.14, z0 * 0.78 - 0.18), Vector3(sx * 1.5, 0.18, z0 * 0.42 - 0.02), tip]), [Vector2(0.27, 0.03), Vector2(0.24, 0.035), Vector2(0.17, 0.03), Vector2(0.06, 0.02)], 8, Vector3.BACK), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, dyes[(i + (1 if sx > 0.0 else 0)) % 4], (dyes[(i + (1 if sx > 0.0 else 0)) % 4] as Color).lightened(0.12)))
				b.append(FoeKit.stick(Vector3(sx * 0.1, 0.035, z0 - 0.5), Vector3(sx * 1.6, 0.20, z0 * 0.42 - 0.16), 0.014, 0.010, Color(0.24, 0.14, 0.10), Vector3(0, 0.08, 0), 4))
			return b, 0.18), _skin)
		FoeKit.part(w, MeshKit.tube(PackedVector3Array([Vector3(-sx * 0.3, 0.06, 0.85), Vector3(sx * 0.9, 0.24, 0.66), Vector3(sx * 2.2, 0.20, 0.10)]), [0.05, 0.045, 0.025], 7), spar)
		_wings.append(w)
	# its face, painted on the front of it by a child, and gone over since by somebody who meant well
	var white_ := Mats.toon(Color(1.0, 0.97, 0.88), {"outline": 0.0, "emission": Color(0.35, 0.33, 0.28)})
	var ink := Mats.toon(Color(0.14, 0.08, 0.10), {"outline": 0.0})
	for up: float in [1.0, -1.0]:        # (once on top, for the wind, and once underneath, for whoever is holding the string)
		var side := Node3D.new()
		side.position = Vector3(0, 0.0 if up > 0.0 else 0.10, 0)
		side.scale = Vector3(1, up, 1)
		_body.add_child(side)
		for sx: float in [-1.0, 1.0]:
			var o := Vector3(sx * 0.31, 0.215, 1.08)
			var e := FoeKit.part(side, MeshKit.column([[0.0, 0.25, 0.25], [0.025, 0.25, 0.25], [0.03, 0.2, 0.2]], 20), white_, o)
			e.rotation = Vector3(0.20, 0, -sx * 0.28)
			var q := FoeKit.part(side, MeshKit.column([[0.0, 0.12, 0.12], [0.02, 0.12, 0.12], [0.024, 0.1, 0.1]], 16), ink, o + Vector3(sx * 0.02, 0.030, 0.05))
			q.rotation = Vector3(0.20, 0, -sx * 0.28)
			var br := FoeKit.part(side, MeshKit.tube(PackedVector3Array([Vector3(-0.24, 0, 0), Vector3(0, 0.02, 0.05), Vector3(0.24, 0, 0)]), [0.025, 0.045, 0.02], 6), ink, o + Vector3(sx * 0.02, 0.05, -0.31))
			br.rotation = Vector3(0.1, -sx * 0.35, -sx * 0.28)
		FoeKit.part(side, MeshKit.tube(PackedVector3Array([Vector3(-0.26, 0.115, 1.42), Vector3(-0.10, 0.12, 1.55), Vector3(0.10, 0.12, 1.55), Vector3(0.26, 0.115, 1.42)]), [0.015, 0.028, 0.028, 0.015], 6), ink)
	for k in 7:             # the tail: bows on a string
		var n := Node3D.new()
		n.top_level = true
		add_child(n)
		_tail.append(n)
		var c: Color = [Color(0.78, 0.24, 0.15), Color(0.94, 0.66, 0.20), Color(0.10, 0.48, 0.50)][k % 3]
		var m := Mats.toon(c, {"outline": 0.0, "double_sided": true, "emission": c * 0.15})
		for sx: float in [-1.0, 1.0]:
			FoeKit.part(n, MeshKit.tube(PackedVector3Array([Vector3.ZERO, Vector3(sx * 0.16, 0.05, 0), Vector3(sx * 0.32, 0.0, 0)]), [Vector2(0.03, 0.03), Vector2(0.13, 0.03), Vector2(0.17, 0.02)], 8, Vector3.UP), m)
		FoeKit.part(n, WorldProps.ball(), m, Vector3.ZERO, Vector3.ONE * 0.06)
		FoeKit.part(n, MeshKit.tube(PackedVector3Array([Vector3.ZERO, Vector3(0, 0, 0.55)]), [0.014, 0.014], 4), ink)
	_shape = CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(3.4, 1.0, 3.2)
	_shape.shape = box
	_shape.position.y = 0.2
	add_child(_shape)
	_line = MeshInstance3D.new()
	_line.top_level = true
	_line.mesh = MeshKit.tube(PackedVector3Array([Vector3.ZERO, Vector3(0, 0, -1)]), [0.022, 0.022], 5)
	_line.material_override = Mats.toon(Color(0.90, 0.80, 0.58), {"outline": 0.0, "emission": Color(0.2, 0.17, 0.1)})
	add_child(_line)
	_winch = Node3D.new()
	_winch.top_level = true
	add_child(_winch)
	FoeKit.part(_winch, MeshKit.column([[-0.35, 0.34, 0.34], [-0.30, 0.34, 0.34], [-0.28, 0.17, 0.17], [0.28, 0.17, 0.17], [0.30, 0.34, 0.34], [0.35, 0.34, 0.34]], 16), spar, Vector3(0, 0.55, 0), Vector3.ONE, Vector3(0, 0, PI * 0.5))
	for sx: float in [-1.0, 1.0]:
		FoeKit.part(_winch, MeshKit.tube(PackedVector3Array([Vector3(sx * 0.42, 0, 0.35), Vector3(sx * 0.42, 0.58, 0), Vector3(sx * 0.42, 0, -0.35)]), [0.07, 0.06, 0.07], 6), spar)
	# the drum turns on its axle, with a crank on the end of it and a pawl that clacks
	_crank = FoeKit.pivot(_winch, Vector3(0, 0.55, 0))
	var iron := Mats.toon(Color(0.30, 0.30, 0.33), {"outline": 0.01, "spec": 0.5})
	FoeKit.part(_crank, MeshKit.tube(PackedVector3Array([Vector3(0.36, 0, 0), Vector3(0.60, 0, 0)]), [0.035, 0.035], 6), iron)
	FoeKit.part(_crank, MeshKit.tube(PackedVector3Array([Vector3(0.60, 0, 0), Vector3(0.60, 0, -0.34), Vector3(0.78, 0, -0.34)]), [0.03, 0.03, 0.04], 6), iron)
	for k in 6:          # spokes on the drum's cheeks, to be seen going round
		var a: float = TAU * k / 6.0
		FoeKit.part(_crank, MeshKit.tube(PackedVector3Array([Vector3(0.31, 0, 0), Vector3(0.31, sin(a) * 0.30, cos(a) * 0.30)]), [0.025, 0.02], 4), iron)
	var knock := Crank.new()
	knock.kite = self
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(1.5, 0.9, 0.9)
	cs.shape = bx
	cs.position.y = 0.5
	knock.add_child(cs)
	_winch.add_child(knock)
	_shade = AerieLull.shade_under(0.70)
	add_child(_shade)
	_mark = FoeKit.blot(Color(0.86, 0.14, 0.05, 0.9))
	(_mark.material_override as StandardMaterial3D).disable_fog = true
	_mark.visible = false
	add_child(_mark)


func _ready() -> void:
	_winch.global_position = home
	for n in _tail:
		n.global_position = global_position
	var ember := get_tree().get_first_node_in_group("player") as EmberPlayer
	if ember:
		add_collision_exception_with(ember)
		ember.add_collision_exception_with(self)
	_blow(0)


func open_() -> bool:
	return state == "tangled"


func take_hit(from: Node3D, dmg: int) -> void:
	if hp <= 0 or _hurt > 0.0 or state in ["wake", "gone"]:
		return
	_hurt = 0.26
	if not open_():
		Sfx.play("rustle", -6.0, 0.7)
		if not _hinted:
			_hinted = true
			GameState.show_message("Flick: \"The cloth just flaps away!\"")
		return
	_strike(dmg)
	_dealt += dmg
	if hp > 0 and _dealt >= 3:
		_timer = minf(_timer, 0.2)


## The winch has been knocked round: a turn of line comes in.
func wind_in() -> void:
	if hp <= 0 or state in ["wake", "gone", "tangled"]:
		return
	turns = mini(turns + 1, TURNS)
	_slip = SLIP
	_drum += 1.0
	Sfx.play("block", -5.0, 1.4)
	Sfx.play("step_wood", -4.0, 1.9)
	FoeKit.puff_in(get_parent(), _winch.global_position + Vector3(0.5, 0.6, 0), Color(0.85, 0.75, 0.55), 6, 1.6, 0.1)
	if turns >= TURNS:
		# hauled in the last of the way, whatever it was doing
		reeled += 1
		state = "haul"
		_timer = 0.9
		_hit = true
		_mark.visible = false
		Sfx.play("swing", -2.0, 0.45)


func _strike(dmg: int) -> void:
	hp -= dmg
	Sfx.play("hit", -3.0, 0.8)
	FoeKit.puff_in(get_parent(), global_position + Vector3(0, 0.4, 0), Color(0.94, 0.84, 0.62), 18, 3.0, 0.2)
	if hp <= 0:
		hp = 0
		state = "gone"
		_timer = 2.6
		remove_from_group("enemy")
		_mark.visible = false
		for v in vents:
			v.set_open(false)
		died.emit()


func _blow(k: int) -> void:
	_vent = k
	_vent_t = 7.5
	for i in vents.size():
		vents[i].set_open(i == k)


func _physics_process(delta: float) -> void:
	_t += delta
	_hurt = maxf(0.0, _hurt - delta)
	var ember := get_tree().get_first_node_in_group("player") as EmberPlayer
	if state == "gone":
		_going(delta)
		return
	if ember == null or GameState.message_text != "":
		return
	_timer -= delta
	_vent_t -= delta
	if _vent_t <= 0.0:
		_blow((_vent + 1) % maxi(1, vents.size()))
	if turns > 0 and not state in ["haul", "tangled"]:
		_slip -= delta
		if _slip <= 0.0:
			turns -= 1
			_slip = SLIP
			_drum -= 1.0
			Sfx.play("step_wood", -8.0, 0.8)
	var spin: float = clampf(_drum, -1.0, 1.0) * 7.0 * delta
	_drum -= spin / 7.0 * (1.0 if absf(_drum) > 0.001 else 0.0)
	_crank.rotation.x += spin * 1.6
	var to: Vector3 = ember.global_position - global_position
	var half: bool = hp <= MAX_HP / 2
	var pitch := 0.0
	var roll := 0.0
	var beat := 0.12
	match state:
		"wake":
			global_position = global_position.move_toward(home + Vector3(cos(_a) * RING, HIGH, sin(_a) * RING), delta * 4.0)
			if _timer <= 0.0:
				state = "circle"
				_timer = 3.4
		"circle":
			_a += delta * (0.95 if not half else 1.2) * (1.0 + 0.25 * turns)
			var want: Vector3 = home + Vector3(cos(_a) * _ring(), _high() + 0.4 * sin(_t * 1.7), sin(_a) * _ring())
			_face(want - global_position, 5.0, delta)
			global_position = global_position.lerp(want, 1.0 - exp(-4.0 * delta))
			roll = -0.35
			if half:
				_sweep_tail(ember, delta)
			if _timer <= 0.0 and to.length() < 16.0:
				state = "aim"
				_timer = 0.95 if not half else 0.75
				Sfx.play("ring", -4.0, 0.5)
		"aim":
			_face(to, 9.0, delta)
			pitch = 0.55
			beat = 0.03
			global_position.y = move_toward(global_position.y, home.y + _high() + 0.9, delta * 1.6)
			# (it backs off from right over her head: straight down is a blow that no shield can be turned to)
			var flat := Vector3(to.x, 0, to.z)
			if flat.length() < 5.0:
				var away: Vector3 = -flat.normalized() if flat.length() > 0.4 else (home - global_position) * Vector3(1, 0, 1)
				var next: Vector3 = global_position + away.normalized() * 5.0 * delta
				if Vector2(next.x - home.x, next.z - home.z).length() < _ring() + 3.2:
					global_position = next
				else:
					global_position += (home - global_position).normalized() * Vector3(1, 0, 1) * 5.0 * delta
			_mark.visible = true
			_mark.global_position = Vector3(ember.global_position.x, home.y + 0.06, ember.global_position.z)
			_mark.scale = Vector3.ONE * lerpf(2.2, 1.2, clampf(1.0 - _timer, 0.0, 1.0))
			if _timer <= 0.0:
				state = "stoop"
				_timer = 1.6
				_hit = false
				var at: Vector3 = ember.global_position + Vector3(0, 0.7, 0)
				_dir = (at - global_position).normalized()
				Sfx.play("swing", 0.0, 0.5)
		"stoop":
			pitch = 0.75
			beat = 0.0
			global_position += _dir * 13.5 * delta
			if not _hit and global_position.distance_to(ember.global_position + Vector3(0, 0.7, 0)) < 1.55:
				var got: String = FoeKit.land_blow(ember, global_position - _dir, 1)
				_hit = got != ""                    # (through ash, or thin air, it goes straight on into the floor)
				if got == "blocked":
					turned += 1
					_pull_up()
			if state == "stoop" and (global_position.y <= home.y + 0.7 or _timer <= 0.0 or Vector2(global_position.x - home.x, global_position.z - home.z).length() > 12.8):
				# into the floor it does not go: the line holds it, and up it climbs
				if not _hit:
					stuck_n += 1
				_pull_up()
		"haul":
			# down the last of the line, to the floor by the winch
			pitch = 0.6
			beat = 0.3
			var down: Vector3 = home + (global_position - home) * Vector3(1, 0, 1)
			down = home + (down - home).limit_length(2.4) + Vector3(0, 0.3, 0)
			global_position = global_position.move_toward(down, delta * 9.0)
			if global_position.distance_to(down) < 0.2 or _timer <= 0.0:
				state = "tangled"
				_timer = 3.6
				_dealt = 0
				Sfx.play("stone", -4.0, 0.8)
				Sfx.play("rustle", -2.0, 0.6)
				FoeKit.puff_in(get_parent(), global_position, Color(0.94, 0.84, 0.62), 20, 2.6, 0.2)
		"tangled":
			pitch = -0.12
			roll = 0.10 * sin(_t * 7.0)
			beat = 0.1
			global_position.y = move_toward(global_position.y, home.y + 0.32, delta * 9.0)
			if _timer <= 0.0:
				# it tears loose, and the line runs out off the drum
				turns = 0
				_drum -= float(TURNS)
				Sfx.play("swing", -3.0, 0.5)
				_off()
		"rise":
			pitch = -0.4
			beat = 0.35
			var o: Vector3 = global_position - home
			_a = atan2(o.z, o.x)
			var want: Vector3 = home + Vector3(cos(_a) * _ring(), _high(), sin(_a) * _ring())
			global_position = global_position.move_toward(want, delta * 6.0)
			if global_position.distance_to(want) < 0.4 or _timer < -1.0:
				state = "circle"
				_timer = 0.4 if _again else (3.6 if not half else 2.6)
				_again = false
	_pose(delta, pitch, roll, beat)


## How far out, and how high, the line lets it fly now.
func _ring() -> float:
	return lerpf(RING, 3.2, float(turns) / TURNS)


func _high() -> float:
	return lerpf(HIGH, 2.3, float(turns) / TURNS)


func _pull_up() -> void:
	state = "rise"
	_timer = 1.2
	_mark.visible = false
	# half gone, it comes again straight after, once
	_again = hp <= MAX_HP / 2 and not _second
	_second = _again


## A knock of the sword on the winch.
class Crank extends StaticBody3D:
	var kite: AeriePatches

	func take_hit(_from: Node3D, _dmg: int) -> void:
		if kite != null and is_instance_valid(kite):
			kite.wind_in()


func _off() -> void:
	state = "rise"
	_timer = 1.2
	Sfx.play("rustle", -2.0, 0.6)


## Half gone, it trails its bows round the floor, and they sting. They can be jumped.
func _sweep_tail(ember: EmberPlayer, _delta: float) -> void:
	_sweep = 1.0
	var end: Vector3 = _tail[6].global_position
	for k in [4, 5, 6]:
		var d: Vector3 = _tail[k].global_position - ember.global_position
		if Vector2(d.x, d.z).length() < 0.7 and d.y < 0.9 and d.y > -0.4 and ember.is_on_floor():
			ember.hurt(1, end)


func _face(to: Vector3, rate: float, delta: float) -> void:
	if Vector2(to.x, to.z).length() > 0.05:
		rotation.y = rotate_toward(rotation.y, atan2(to.x, to.z), rate * delta)


func _pose(delta: float, pitch: float, roll: float, beat: float) -> void:
	var k: float = 1.0 - exp(-9.0 * delta)
	_body.rotation.x = lerpf(_body.rotation.x, pitch, k)
	_body.rotation.z = lerpf(_body.rotation.z, roll, k)
	for i in 2:
		var sx: float = -1.0 if i == 0 else 1.0
		var fold: float = 0.35 if state == "stoop" else (-0.16 if open_() else 0.12)
		_wings[i].rotation.z = lerpf(_wings[i].rotation.z, sx * (fold + beat * sin(_t * (5.0 if beat < 0.3 else 14.0))), k * 1.2)
	_skin.set_shader_parameter("emission", Color(0.8, 0.55, 0.4) if _hurt > 0.12 and open_() else Color(0.10, 0.08, 0.06))
	_string(delta)
	_shade.global_position = Vector3(global_position.x, home.y + 0.04, global_position.z)
	_shade.scale = Vector3(2.0, 1.0, 1.7) * _body.scale.x


## The tail follows where it has been; the line runs from its belly to the winch.
func _string(delta: float) -> void:
	var at: Vector3 = _body.global_transform * Vector3(0, 0, -1.75)
	for i in _tail.size():
		var n: Node3D = _tail[i]
		var d: Vector3 = n.global_position - at
		d.y -= (1.6 + _sweep * 2.6) * delta
		if d.length() < 0.01:
			d = Vector3(0, -1, -0.2)
		var p: Vector3 = at + d.normalized() * 0.62
		p.y = maxf(p.y, home.y + 0.14)
		n.global_position = p
		if (at - p).length() > 0.02 and absf((at - p).normalized().y) < 0.98:
			n.look_at(p - (at - p), Vector3.UP)
		at = p
	_sweep = maxf(0.0, _sweep - delta)
	var a: Vector3 = _winch.global_position + Vector3(0, 0.7, 0)
	var b: Vector3 = global_position + Vector3(0, -0.02, 0)
	var ln: float = a.distance_to(b)
	if ln > 0.2 and absf((b - a).normalized().y) < 0.99:
		_line.look_at_from_position(a, b, Vector3.UP)
		_line.scale = Vector3(1, 1, ln)
	_winch.rotation.y = lerp_angle(_winch.rotation.y, atan2(b.x - a.x, b.z - a.z), 1.0 - exp(-6.0 * delta))


## It lets itself be wound in: settles, and folds up small.
func _going(delta: float) -> void:
	_timer -= delta
	var want: Vector3 = home + Vector3(0.0, 0.30, 3.4)
	global_position = global_position.move_toward(Vector3(want.x, maxf(global_position.y, want.y), want.z), delta * 3.0)
	global_position.y = move_toward(global_position.y, want.y, delta * 2.0)
	_pose(delta, 0.0, 0.0, 0.0)
	var k: float = clampf(1.0 - _timer / 1.6, 0.0, 1.0)
	for i in 2:
		_wings[i].rotation.z = (-1.0 if i == 0 else 1.0) * lerpf(0.0, 2.7, k)
	_body.scale = Vector3.ONE * lerpf(1.0, 0.72, k)
	if _timer < -0.6:
		_line.visible = false
		set_physics_process(false)
		collision_layer = 0
