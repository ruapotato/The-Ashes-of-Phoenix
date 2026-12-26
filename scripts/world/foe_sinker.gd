class_name FoeSinker
extends FoeKit
## A sinker: a fat pale grub with most of its length in its jaws, lying at the bottom of the ash. When
## something walks overhead it starts the whole patch turning and running down to the middle, and waits
## there with its mouth open. She can run out of it, if she runs straight out and does not stop. Or she can
## let it have what it asks for: turned to ash herself, she goes down like any other mouthful, and it
## chokes on her, and throws itself up out of the ground on its back.
## (Before she has ash form: strike the jaws just after they have shut on nothing.)

const PIT := 5.2
const PULL := 3.7            # at its strongest, near the middle; she runs at 5.5
const BITE := 1.25

var _pit: Node3D
var _arms_: MeshInstance3D
var _rim: MeshInstance3D
var _bed: MeshInstance3D
var _grub: Node3D
var _segs: Array[Node3D] = []
var _jaws: Array[Node3D] = []
var _legs: Array[Node3D] = []
var _turning := 0.0          # how strongly the patch is moving, 0..1
var _bitten := false
var _depth := -1.5
var _over := 0.0
var _tries := 0
var _dust: CPUParticles3D
var _normal := Vector3.UP
var _grit := 0.0


func _init() -> void:
	super()
	hp = 4
	notice = PIT
	leash = 9.0
	stones = Vector2i(3, 5)
	five_chance = 0.6
	heart_chance = 0.4
	var ash := Color(0.66, 0.63, 0.62)
	var dim := Color(0.40, 0.37, 0.39)
	_pit = pivot(self, Vector3.ZERO)
	_arms_ = part(_pit, shape("sinker_swirl", func() -> Array:
		# long low drifts winding in to the middle, highest at the rim
		var b: Array = []
		for i in 11:
			var a0: float = TAU * i / 11.0
			var pts := PackedVector3Array()
			var radii: Array = []
			for j in 15:
				var k: float = j / 14.0
				var r: float = lerpf(1.0, 0.13, k)
				var a: float = a0 + k * 2.3
				pts.append(Vector3(sin(a) * r, 0.0, cos(a) * r))
				radii.append(Vector2(0.10 * smoothstep(-0.06, 0.32, k) * (1.0 - k * 0.6), 0.24 * smoothstep(-0.04, 0.4, k) * (1.0 - k * 0.75)) if j < 14 else Vector2(0.005, 0.01))
			b.append(bit(MeshKit.tube(pts, radii, 8, Vector3(cos(a0), 0, -sin(a0))), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, ash if i % 3 != 0 else ash.lightened(0.12), dim))
		return b, 0.35, 5.0), Mats.toon(Color.WHITE, {"outline": 0.0, "shade_soft": 0.3, "rim": 0.1}))
	_rim = blot(Color(0.16, 0.13, 0.16, 0.85))
	add_child(_rim)
	_bed = blot(Color(0.58, 0.55, 0.55, 0.95))
	add_child(_bed)
	_grub = pivot(body, Vector3(0, _depth, 0))
	var pale := Color(0.84, 0.78, 0.68)
	var fold := Color(0.56, 0.46, 0.44)
	var horn := Color(0.30, 0.18, 0.15)
	# from the head down: each ring hangs from the one before, so the whole length can writhe
	var at: Node3D = _grub
	for k in 5:
		var s: Node3D = pivot(at, Vector3(0, 0.86 if k == 0 else -0.30, 0))
		part(s, shape("sinker_ring_%d" % k, func() -> Array:
			var r: float = [0.36, 0.46, 0.50, 0.42, 0.28][k]
			var prof: Array = [[-0.22, r * 0.72, r * 0.68], [-0.13, r * 0.98, r * 0.94], [0.0, r * 1.05, r], [0.12, r * 0.95, r * 0.90], [0.20, r * 0.70, r * 0.66]]
			if k == 4:
				prof = [[-0.42, 0.02, 0.02], [-0.36, 0.12, 0.11]] + prof
			var b: Array = [bit(MeshKit.column(prof, 18), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, fold, pale)]
			for i in 9:     # bristles, and a row of dull spots down each side
				var a: float = TAU * i / 9.0
				b.append(stick(Vector3(sin(a) * r * 0.98, 0.02, cos(a) * r * 0.95), Vector3(sin(a) * (r + 0.17), 0.10, cos(a) * (r + 0.16)), 0.016, 0.003, horn, Vector3(0, 0.03, 0), 4))
			for sx: float in [1.0, -1.0]:
				b.append(lump(Vector3(sx * r * 0.93, 0.0, r * 0.42), Vector3(0.045, 0.045, 0.045), Color(0.80, 0.40, 0.20), horn))
			return b), skin)
		_segs.append(s)
		at = s
		if k == 0 or k == 1:
			for sx: float in [1.0, -1.0]:
				for z: int in ([1] if k == 0 else [1, -1]):
					var leg: Node3D = pivot(s, Vector3(sx * 0.32, 0.0, 0.16 * z))
					part(leg, shape("sinker_leg_%d" % int(sx), func() -> Array: return [stick(Vector3.ZERO, Vector3(sx * 0.32, 0.16, 0.05), 0.050, 0.036, fold, Vector3(0, 0.04, 0), 7, horn), stick(Vector3(sx * 0.32, 0.16, 0.05), Vector3(sx * 0.46, -0.16, 0.12), 0.034, 0.006, horn, Vector3(sx * 0.03, 0, 0), 6)]), skin)
					_legs.append(leg)
	var head: Node3D = pivot(_grub, Vector3(0, 1.10, 0))
	head.name = "Head"
	part(head, shape("sinker_head", func() -> Array:
		var b: Array = [lump(Vector3(0, 0.06, 0), Vector3(0.36, 0.20, 0.32), horn.lightened(0.22), horn, 0.07, 8), lump(Vector3(0, 0.20, 0), Vector3(0.17, 0.10, 0.17), Color(0.42, 0.10, 0.10), Color(0.2, 0.05, 0.06))]
		for i in 9:
			var a: float = TAU * i / 9.0
			b.append(stick(Vector3(sin(a) * 0.15, 0.20, cos(a) * 0.15), Vector3(sin(a) * 0.09, 0.33, cos(a) * 0.09), 0.026, 0.004, Color(0.92, 0.86, 0.70), Vector3(sin(a) * 0.03, 0, cos(a) * 0.03), 5))
		for sx: float in [1.0, -1.0]:
			b.append(stick(Vector3(sx * 0.14, 0.12, 0.24), Vector3(sx * 0.30, 0.52, 0.42), 0.014, 0.005, horn, Vector3(0, 0.08, 0.05), 4))
		return b), skin)
	var eye := Mats.toon(Color(1.0, 0.62, 0.25), {"emission": Color(1.5, 0.55, 0.1), "outline": 0.0})
	for sx: float in [1.0, -1.0]:
		for i in 3:
			part(head, WorldProps.ball(), eye, Vector3(sx * (0.20 + 0.055 * i), 0.15 - 0.04 * i, 0.235 - 0.075 * i), Vector3.ONE * (0.046 - 0.008 * i))
		var jaw: Node3D = pivot(head, Vector3(sx * 0.27, 0.12, 0.0))
		part(jaw, shape("sinker_jaw_%d" % int(sx), func() -> Array:
			var pts: PackedVector3Array = MeshKit.bezier(Vector3.ZERO, Vector3(sx * 0.58, 0.30, 0), Vector3(sx * 0.50, 0.92, 0), Vector3(-sx * 0.12, 1.16, 0), 11)
			var radii: Array = []
			for i in 12:
				radii.append(Vector2(lerpf(0.125, 0.014, pow(i / 11.0, 0.8)), lerpf(0.10, 0.014, pow(i / 11.0, 0.8))))
			var b: Array = [bit(MeshKit.tube(pts, radii, 10, Vector3.UP), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, horn, Color(0.70, 0.42, 0.22))]
			for i in [4, 6, 8]:
				b.append(stick(pts[i], pts[i] + Vector3(-sx * 0.21, 0.03, 0), 0.046, 0.005, Color(0.60, 0.36, 0.20), Vector3(0, 0.02, 0), 6, Color(0.92, 0.82, 0.62)))
			return b), skin)
		_jaws.append(jaw)
	_dust = motes(Color(0.66, 0.62, 0.62), 40, 1.2, 0.30, 0.9)
	_dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	_dust.emission_ring_axis = Vector3.UP
	_dust.emission_ring_radius = PIT * 0.95
	_dust.emission_ring_inner_radius = 0.8
	_dust.emission_ring_height = 0.1
	_dust.radial_accel_min = -6.0
	_dust.radial_accel_max = -3.0
	_dust.position.y = 0.15
	add_child(_dust)
	collider(capsule_shape(0.55, 1.5), Vector3(0, 0.75, 0))
	collision_layer = 0


func settle() -> void:
	var ember: EmberPlayer = who()
	if ember:
		add_collision_exception_with(ember)
	var hit: Dictionary = floor_at(global_position, 2.0, 3.0)
	if not hit.is_empty():
		global_position = hit["position"]
		home = global_position
		_normal = hit["normal"]
		var side: Vector3 = _normal.cross(Vector3.FORWARD).normalized()
		_pit.global_basis = Basis(side, _normal, side.cross(_normal))
		lay(_rim, hit, 0.8, 0.07)
		lay(_bed, hit, 1.0, 0.04)
	_dress()


func armour(_from: Node3D, dmg: int) -> int:
	return dmg


func felt(from: Node3D, _dmg: int) -> void:
	Sfx.play("hit", -4.0, 0.55)
	puff(global_position + Vector3(0, 0.9, 0), Color(0.72, 0.68, 0.64), 10, 3.0, 0.14)
	turn(from.global_position - global_position, 9.0, 0.1)


func _show(yes: bool) -> void:
	collision_layer = 1 if yes else 0


func think(delta: float, ember: EmberPlayer, to: Vector3, dist: float) -> void:
	var level: bool = ember.global_position.y - global_position.y < 2.2 and ember.global_position.y - global_position.y > -1.5
	var pull := 0.0
	match state:
		"idle":
			_show(false)
			if dist < PIT * 0.8 and level and ember.is_on_floor():
				go("stir")
				_tries = 0
				Sfx.play("stone", -9.0, 0.7)
		"stir":        # the tell: the ash begins to run before it begins to pull
			pull = 0.0
			if st > 0.8:
				go("drag")
		"drag":
			pull = 1.0
			_grit -= delta
			if _grit <= 0.0:
				_grit = 0.8
				Sfx.play("stone", -14.0, 1.3)
			turn(to, 4.0, delta)
			if level and dist < BITE + 0.15 and ember._ash > 0.0:
				_swallow(ember)
			elif level and dist < BITE and ember._ash <= 0.0:
				go("snap")
				_bitten = false
			elif st > 5.0 or dist > PIT * 1.35:
				go("settle")
		"snap":
			pull = 0.35
			_show(true)
			if level and dist < BITE and ember._ash > 0.0 and not _bitten:
				_swallow(ember)
			elif st > 0.42 and not _bitten:
				_bitten = true
				Sfx.play("block", -3.0, 0.6)
				if dist < BITE + 0.25 and level:
					strike(ember, global_position)
				go("stuck")
		"stuck":       # jaws locked on a mouthful of nothing much
			if st > 1.7:
				_show(false)
				_tries += 1
				go("drag" if dist < PIT and _tries < 3 else "settle")
		"choke":
			_show(false)
			if st > 0.9:
				go("belly")
				_show(true)
				Sfx.play("splash", -4.0, 0.5)
				puff(global_position + Vector3(0, 0.4, 0), Color(0.62, 0.58, 0.58), 40, 6.0, 0.35)
		"belly":
			if st > 4.2 and _hurt <= 0.0:
				_show(false)
				go("settle")
		"settle":
			_show(false)
			if st > 2.0:
				go("idle")
	_turning = move_toward(_turning, (0.5 if state == "stir" else (1.0 if pull > 0.0 else 0.0)), delta * 1.4)
	if pull > 0.0 and dist < PIT and dist > 0.25 and level and not ember.frozen and not ember.is_mounted():
		var hold: float = pull * PULL * lerpf(1.0, 0.55, dist / PIT) * (1.0 if ember.is_on_floor() else 0.35)
		if ember._ash > 0.0:
			hold *= 0.5
		var in_: Vector3 = -to.normalized()
		carry(ember, (in_ + in_.cross(Vector3.UP) * -0.25) * minf(hold * delta, dist))
	_dust.emitting = _turning > 0.3


## Ash, and the wrong sort.
func _swallow(ember: EmberPlayer) -> void:
	go("choke")
	Sfx.play("cluck", -2.0, 0.3)
	var away: Vector3 = ember.global_position - global_position
	away.y = 0.0
	if away.length() < 0.1:
		away = Vector3.BACK
	ember.velocity = away.normalized() * 6.0 + Vector3(0, 3.5, 0)


func _dress() -> void:
	var s: float = maxf(0.001, _turning)
	_pit.visible = _turning > 0.02
	_pit.scale = Vector3(PIT * (0.55 + 0.45 * s), s * 0.55, PIT * (0.55 + 0.45 * s))
	_rim.visible = true
	_bed.visible = _turning > 0.02
	_bed.scale = Vector3.ONE * PIT * (0.7 + 0.5 * s)


func pose(delta: float) -> void:
	_arms_.rotation.y -= delta * 2.6 * _turning
	_dress()
	_rim.scale = Vector3.ONE * (0.8 + 0.7 * _turning)
	var deep := -1.75
	var open := 0.35
	var tip := 0.0            # 1: over on its back
	var quick := 9.0
	var wrig := 0.04
	match state:
		"stir":
			deep = -1.35
			open = 0.10
		"drag":
			deep = -0.95 + 0.05 * sin(t * 5.0)
			open = 0.62 + 0.10 * sin(t * 7.0)
			wrig = 0.08
		"snap":
			var k: float = st / 0.42
			deep = -0.55
			open = 1.05 if k < 0.8 else -0.18
			quick = 14.0 if k < 0.8 else 50.0
		"stuck":
			deep = -0.62
			open = -0.20
			wrig = 0.16
		"choke":
			deep = -0.8 + sin(t * 33.0) * 0.08
			open = 0.5 + sin(t * 25.0) * 0.45
			wrig = 0.25
		"belly":
			tip = 1.0
			deep = 0.30
			open = 0.45 + 0.25 * sin(t * 6.0)
			wrig = 0.20
		"settle":
			deep = -2.3
	_over = near_to(_over, tip, 7.0, delta)
	_depth = near_to(_depth, deep, quick, delta)
	var hop: float = sin(clampf(st / 0.45, 0.0, 1.0) * PI) * 1.1 if state == "belly" else 0.0
	_grub.position = Vector3(0, _depth + hop, _over * 0.65)
	_grub.rotation = Vector3(-_over * (PI * 0.5 + 0.10), 0, sin(t * 11.0) * wrig * 0.4)
	_grub.visible = _depth > -1.7
	if _hurt > 0.0:
		wrig += 0.35
	for i in _segs.size():
		_segs[i].rotation.z = sin(t * 8.0 - i * 0.9) * wrig
		_segs[i].rotation.x = cos(t * 6.0 - i * 0.8) * wrig * 0.5 + _over * -0.10
	for i in _legs.size():
		_legs[i].rotation.z = sin(t * (17.0 if state == "belly" else 6.0) + i * 2.0) * (0.55 if state == "belly" else 0.15)
	for i in 2:
		var sx: float = 1.0 if i == 0 else -1.0
		_jaws[i].rotation.z = near_to(_jaws[i].rotation.z, -sx * open, quick * 1.6, delta)


func die() -> void:
	_dust.emitting = false
	_rim.visible = false
	_bed.visible = false
	puff(global_position + Vector3(0, 0.3, 0), Color(0.66, 0.62, 0.62), 40, 4.0, 0.4)
	super()


func die_pose(k: float) -> void:
	_pit.visible = false
	_grub.position.y = lerpf(_grub.position.y, -1.9, k * 0.18)
	_grub.rotation.z += 0.05
	for i in _segs.size():
		_segs[i].rotation.z = sin(k * 40.0 - i) * 0.3 * (1.0 - k)
