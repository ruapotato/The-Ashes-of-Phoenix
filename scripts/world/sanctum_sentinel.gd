class_name SanctumSentinel
extends Warden
## The Pyre Sentinel, keeper of the Sanctum's crown: a Warden of fired clay, that stood among four pyres of its own.
##
## Its fists can be caught on a shield or stepped away from, like any Warden's. But a moment after they land, fire runs
## out across the floor in a ring, and no shield turns that: she has to be in the air when it reaches her. Hurt past
## half, it sends a second ring hard on the heels of the first.
## Fired clay turns the sword, even while it is getting its breath back. What cracks it is fire: bring its fists down on
## one of its own pyres (stand behind one, and let it come) and the burning pitch in the bowl goes all over it. Then it
## kneels with its breast open and the heart showing, and no ring goes out - until it has had four good blows, or its
## breath back. A pyre takes two such blows before it falls.

const RING_SPEED := 8.0
const RING_DELAY := 0.25      # after the fists land, before the fire starts to run
const RING_GAP := 0.6         # between the first ring and the second, once it is enraged
const RING_START := 1.2
const HP := 14
const RING_END := 26.0       # the far corner of its hall: nobody stands out of reach of the fire
const HASTE := 2.0            # how much quicker than a Warden it walks while she is a long way off
const BLOWS := 4              # how many it takes in one opening before it gets back up
const OPEN_TIME := 4.2        # how long it kneels, cracked, with the heart showing
const PYRES := [Vector3(-6.0, 0, 5.0), Vector3(6.0, 0, 5.0), Vector3(-6.0, 0, -4.0), Vector3(6.0, 0, -4.0)]      # from where it stood

var _fires: Array = []        # {"wait", "r", "at", "mesh"}
var _last_state := "chase"
var _fire_mat: ShaderMaterial
var _tongue_mat: ShaderMaterial
var _ring_mesh: ArrayMesh
var _stung := 0
var body: SentinelBody        # everything there is to see of it
var pyres: Array[Pyre] = []
var _open := 0.0              # seconds left with the heart showing
var _burning: CPUParticles3D  # the pitch off its pyre, alight all over its shoulders


func _init() -> void:
	super(Color(0.66, 0.50, 0.36), Color(1.0, 0.50, 0.12))
	hp = HP
	music_cue = "boss"
	shockwave = false         # the Warden's own ring can be caught on a shield; this one's cannot
	_fire_mat = Mats.toon(Color(1.0, 0.5, 0.12), {"emission": Color(3.0, 1.3, 0.3), "outline": 0.0})
	_tongue_mat = Mats.flame(Color(1.0, 0.34, 0.04), Color(1.0, 0.90, 0.45), 2.2, 0.0)
	_tongue_mat.set_shader_parameter("fire", 1.6)
	_ring_mesh = MeshKit.ring(1.0, 1.0, Vector2(0.05, 0.20), 64)


func _build_look(_stone: Color) -> void:
	_bare_arms()
	body = SentinelBody.new()
	body.host = self
	add_child(body)


func _ready() -> void:
	_burning = FoeKit.motes(Color(1.0, 0.5, 0.1), 60, 2.2, 0.26, 0.8)
	_burning.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_burning.emission_box_extents = Vector3(1.0, 0.5, 0.7)
	_burning.position = Vector3(0, 2.6, 0)
	_burning.emitting = false
	add_child(_burning)
	# its pyres stand round where it stood, a part of its hall
	for off: Vector3 in PYRES:
		var p := Pyre.new()
		p.position = position + off
		get_parent().add_child.call_deferred(p)
		pyres.append(p)


func _exit_tree() -> void:
	for p: Pyre in pyres:
		if is_instance_valid(p) and not p.is_queued_for_deletion() and hp > 0:
			p.queue_free()


## Its breast is open: the sword can reach the heart.
func heart_open() -> bool:
	return _open > 0.0 and _state == "recover"


## The pyre its fists would come down on, if it struck now.
func pyre_under_fists() -> Pyre:
	var fist: Vector3 = global_position + global_basis.z * 2.1
	for p: Pyre in pyres:
		if is_instance_valid(p) and p.standing():
			var d: Vector3 = p.global_position - fist
			if Vector2(d.x, d.z).length() < 1.9:
				return p
	return null


## Its body stays, and kneels; there is nobody in it to be fought any more.
func _go_down(from: Node3D) -> void:
	for p: Pyre in pyres:
		if is_instance_valid(p):
			p.sink()
	var push: Vector3 = global_position - from.global_position if from != null else -global_basis.z
	body.reparent(get_parent(), true)
	body.perish(push)
	remove_from_group("enemy")
	collision_layer = 0
	queue_free()


func enraged() -> bool:
	return hp * 2 <= HP


## Seconds until the nearest ring of fire reaches a point on the floor, or -1 if none is coming.
func fire_due(at: Vector3) -> float:
	var best := -1.0
	for f: Dictionary in _fires:
		var d: Vector3 = at - (f["at"] as Vector3)
		var flat: float = Vector2(d.x, d.z).length()
		var r: float = f["r"]
		if flat < r:
			continue
		var t: float = maxf(0.0, float(f["wait"])) + (flat - r) / RING_SPEED
		if best < 0.0 or t < best:
			best = t
	return best


func take_hit(from: Node3D, dmg: int) -> void:
	if _hurt > 0.0 or hp <= 0:
		return
	if not heart_open():
		# fired clay: the blade rings off it, and it does not so much as look round
		_hurt = 0.25
		Sfx.play("block", -8.0, 0.6)
		return
	var before: int = hp
	super(from, dmg)
	if hp < before and hp > 0:
		_stung += 1
		if _stung >= BLOWS:
			_timer = minf(_timer, 0.3)
			_open = minf(_open, 0.3)


func _light(wait: float) -> void:
	var mesh := MeshInstance3D.new()
	mesh.mesh = _ring_mesh
	mesh.material_override = _fire_mat
	mesh.top_level = true
	mesh.visible = false
	add_child(mesh)
	mesh.global_position = global_position + Vector3(0, 0.15, 0)
	var tongues: MultiMeshInstance3D = BossBody.crest(_tongue_mat, "tongue")
	tongues.visible = false
	mesh.add_child(tongues)
	tongues.global_position = global_position
	_fires.append({"wait": wait, "r": RING_START, "at": global_position, "mesh": mesh, "tongues": tongues})


func _physics_process(delta: float) -> void:
	super(delta)
	if _state == "chase" and hp > 0 and GameState.message_text == "":
		# a pyre in its way, and her behind it: it will not go round; it brings its fists down on it
		var her: Node3D = get_tree().get_first_node_in_group("player") as Node3D
		if her != null and Vector2(her.global_position.x - global_position.x, her.global_position.z - global_position.z).length() < 4.8 and pyre_under_fists() != null:
			_state = "windup"
			_timer = 0.9
	if _state == "recover":
		_open = maxf(0.0, _open - delta)
	elif _state != "slam":
		_open = 0.0
	if _state == "slam" and _last_state != "slam" and hp > 0:
		_stung = 0
		var p: Pyre = pyre_under_fists()
		if p != null:
			# down on its own pyre: the bowl bursts over it, the clay cracks, and the fire goes into it, not out
			p.crack(global_position)
			_open = OPEN_TIME
			Sfx.play("shatter", -2.0, 0.5)
			Sfx.play("flame", 0.0, 0.6)
			body.flash = 1.0
		else:
			_light(RING_DELAY)
			if enraged():
				_light(RING_DELAY + RING_GAP)
	if _state == "recover" and _last_state == "slam" and _open > 0.0:
		_timer = _open
	_burning.emitting = heart_open()
	_last_state = _state
	var ember: CharacterBody3D = get_tree().get_first_node_in_group("player") as CharacterBody3D
	if ember and _state == "chase" and hp > 0 and GameState.message_text == "":
		var far: float = Vector2(ember.global_position.x - global_position.x, ember.global_position.z - global_position.z).length()
		velocity = velocity * Vector3(1, 0, 1) * (HASTE / 2.4) * smoothstep(6.0, 11.0, far)
		move_and_slide()
	for f: Dictionary in _fires.duplicate():
		var mesh: MeshInstance3D = f["mesh"]
		if float(f["wait"]) > 0.0:
			f["wait"] = float(f["wait"]) - delta
			continue
		var before: float = f["r"]
		var r: float = before + RING_SPEED * delta
		f["r"] = r
		mesh.visible = true
		mesh.scale = Vector3(r, 1.0, r)
		(f["tongues"] as MultiMeshInstance3D).visible = true
		BossBody.run_crest(f["tongues"], r, RING_END)
		if ember:
			var d: Vector3 = ember.global_position - (f["at"] as Vector3)
			var flat: float = Vector2(d.x, d.z).length()
			if flat >= before and flat < r and ember.is_on_floor() and absf(d.y) < 1.5 and ember.has_method("hurt"):
				# fire underfoot: it comes from no side a shield could face
				ember.call("hurt", 1, ember.global_position)
		if r > RING_END:
			mesh.queue_free()
			_fires.erase(f)



## One of its four pyres: a tall clay column with a bowl of burning pitch on top. Two blows from its fists bring it down.
class Pyre extends StaticBody3D:
	var cracks := 0
	var _col: Node3D
	var _bowl: Node3D
	var _fire: Node3D
	var _light: OmniLight3D
	var _lines: Array[MeshInstance3D] = []
	var _drip: CPUParticles3D
	var _fall := -1.0
	var _fall_way := Vector3.BACK
	var _sink := -1.0
	var _shape: CollisionShape3D

	func _init() -> void:
		var clay := Mats.toon(Color(0.58, 0.33, 0.22), {"outline": 0.02, "shade_soft": 0.06})
		var dark := Mats.toon(Color(0.30, 0.17, 0.13), {"outline": 0.02})
		var gilt := Mats.toon(Color(0.90, 0.64, 0.24), {"spec": 0.7, "outline": 0.01})
		var soot := Mats.toon(Color(0.10, 0.08, 0.08), {"outline": 0.0})
		_col = Node3D.new()
		add_child(_col)
		var shaft: Mesh = WorldProps.mesh("pyre_shaft", func() -> Mesh: return MeshKit.column([[0.0, 0.62, 0.62], [0.16, 0.66, 0.66], [0.30, 0.52, 0.52], [0.5, 0.44, 0.44], [2.2, 0.38, 0.38], [3.2, 0.40, 0.40], [3.4, 0.50, 0.50], [3.55, 0.46, 0.46]], 16))
		WorldProps.part(_col, shaft, clay)
		for y: float in [0.42, 1.25, 2.05, 2.9]:
			WorldProps.part(_col, WorldProps.mesh("pyre_band", func() -> Mesh: return MeshKit.ring(0.43, 0.43, Vector2(0.03, 0.06), 20, 6)), gilt if y < 0.5 or y > 2.8 else dark, Vector3(0, y, 0), Vector3(1.0 - (y - 0.42) * 0.03, 1, 1.0 - (y - 0.42) * 0.03))
		# the cracks its fists put in it: there all along, shown when they come
		var g := RandomNumberGenerator.new()
		g.seed = 71
		for i in 10:
			var a: float = g.randf() * TAU
			var y0: float = g.randf_range(0.5, 3.0)
			var line := WorldProps.part(_col, MeshKit.tube(PackedVector3Array([Vector3(sin(a) * 0.43, y0, cos(a) * 0.43), Vector3(sin(a + 0.25) * 0.42, y0 + 0.35, cos(a + 0.25) * 0.42), Vector3(sin(a + 0.1) * 0.41, y0 + 0.7, cos(a + 0.1) * 0.41)]), [0.03, 0.036, 0.015], 4), soot)
			line.visible = false
			_lines.append(line)
		_bowl = Node3D.new()
		_bowl.position.y = 3.5
		_col.add_child(_bowl)
		WorldProps.part(_bowl, WorldProps.mesh("pyre_bowl", func() -> Mesh: return MeshKit.column([[0.0, 0.30, 0.30], [0.10, 0.62, 0.62], [0.32, 0.86, 0.86], [0.40, 0.90, 0.90], [0.36, 0.78, 0.78]], 20)), gilt)
		WorldProps.part(_bowl, WorldProps.mesh("pyre_pitch", func() -> Mesh: return MeshKit.column([[0.0, 0.76, 0.76], [0.02, 0.0, 0.0]], 18)), soot, Vector3(0, 0.30, 0))
		_fire = Node3D.new()
		_fire.position.y = 0.3
		_bowl.add_child(_fire)
		var fm := Mats.flame(Color(1.0, 0.30, 0.04), Color(1.0, 0.86, 0.35), 2.2, 0.0)
		for k in 7:
			var a: float = TAU * k / 7.0
			var r: float = 0.18 + 0.32 * (k % 2)
			WorldProps.part(_fire, WorldProps.mesh("pyre_flame%d" % (k % 3), func() -> Mesh:
				return MeshKit.tube(MeshKit.bezier(Vector3.ZERO, Vector3(0.1, 0.35, 0), Vector3(-0.12, 0.7, 0.06), Vector3(0.05, 1.05 + 0.2 * (k % 3), 0), 7), MeshKit.taper(8, Vector2(0.16, 0.16), Vector2(0.2, 0.2), 0.3), 7)), fm, Vector3(sin(a) * r, 0, cos(a) * r), Vector3.ONE * (1.0 - 0.15 * (k % 2)), Vector3(0, a, 0))
		_light = OmniLight3D.new()
		_light.light_color = Color(1.0, 0.5, 0.18)
		_light.light_energy = 2.2
		_light.omni_range = 7.0
		_light.position.y = 4.4
		add_child(_light)
		_drip = FoeKit.motes(Color(1.0, 0.5, 0.1), 30, 1.2, 0.14, 1.0)
		_drip.position.y = 3.3
		_drip.emitting = false
		_col.add_child(_drip)
		_shape = CollisionShape3D.new()
		var cyl := CylinderShape3D.new()
		cyl.radius = 0.62
		cyl.height = 3.6
		_shape.shape = cyl
		_shape.position.y = 1.8
		add_child(_shape)
		add_to_group("sentinel_pyre")

	func standing() -> bool:
		return _fall < 0.0 and _sink < 0.0

	## Its fists come down on it: the first time it cracks and the bowl tips, the second it falls.
	func crack(from: Vector3) -> void:
		cracks += 1
		var away: Vector3 = global_position - from
		away.y = 0.0
		_fall_way = away.normalized() if away.length() > 0.05 else Vector3.BACK
		for i in _lines.size():
			_lines[i].visible = i < cracks * 5
		FoeKit.puff_in(get_parent(), global_position + Vector3(0, 3.9, 0), Color(1.0, 0.55, 0.12), 40, 5.0, 0.2)
		FoeKit.puff_in(get_parent(), global_position + Vector3(0, 1.0, 0), Color(0.62, 0.45, 0.36), 24, 3.0, 0.24)
		_drip.emitting = true
		if cracks >= 2:
			_fall = 0.0
			Sfx.play("stone", 0.0, 0.7)
		else:
			_bowl.rotation = Vector3(-0.35 * _fall_way.z, 0, 0.35 * _fall_way.x)
			_light.light_energy = 1.2

	func sink() -> void:
		if _sink < 0.0:
			_sink = 0.0

	func _physics_process(delta: float) -> void:
		if _fall >= 0.0:
			_fall += delta
			var k: float = smoothstep(0.0, 0.8, _fall)
			var side: Vector3 = Vector3.UP.cross(_fall_way).normalized()
			_col.basis = Basis(side, -k * 1.45) if side.length() > 0.1 else Basis.IDENTITY
			_fire.visible = _fall < 0.5
			_light.light_energy = maxf(0.0, 1.2 - _fall * 2.0)
			if _fall - delta < 0.8 and _fall >= 0.8:
				_shape.disabled = true
				Sfx.play("stone", -2.0, 0.5)
				FoeKit.puff_in(get_parent(), global_position + _fall_way * 2.0 + Vector3(0, 0.3, 0), Color(0.6, 0.5, 0.42), 36, 3.6, 0.3)
			if _fall > 0.8:
				_drip.emitting = false
				_col.position.y = -minf(1.2, (_fall - 2.0) * 0.6) if _fall > 2.0 else 0.0
			if _fall > 4.2:
				queue_free()
		elif _sink >= 0.0:
			_sink += delta
			_shape.disabled = true
			position.y -= delta * 1.6
			if fmod(_sink, 0.15) < delta:
				FoeKit.puff_in(get_parent(), global_position + Vector3(0, 0.2 + _sink * 1.6, 0), Color(0.55, 0.5, 0.46), 8, 2.0, 0.3)
			if _sink > 2.6:
				queue_free()
		else:
			_fire.scale = Vector3.ONE * (1.0 + 0.06 * sin(Time.get_ticks_msec() * 0.011 + position.x))
