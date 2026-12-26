class_name ForgeBoss
extends StaticBody3D
## THE LAST FIRE - the one flame the smith could not put out, so she shut it in a cage of iron.
##
## It never leaves the cage. It spits slag through the bars and calls cinders out of the floor, and
## then it draws breath (the floor glows - the tell) and floods the whole crucible with fire. Flesh
## cannot stand in that; ash can. When the breath is spent the heart hangs open for a few seconds -
## but it only feels a blow struck from INSIDE the cage, and only ash goes through the bars.
## Three good blows and it throws her out again.

signal died

const MAX_HP := 9
const CAGE := 3.0            # half-width of the cage; this node sits at its centre, on the floor

var hp: int = MAX_HP
var music_cue := "boss"
var half := Vector2(12, 12)  # half-size of the arena floor
var state := "sleep"
var floods := 0              # how many times it has breathed fire (for tests)
var _timer := 0.0
var _gob := 0.0
var _dealt := 0
var _hurt := 0.0
var _t := 0.0
var _hinted := false
var _told := false
var _adds: Array = []
var _core: Node3D
var _core_mat: ShaderMaterial
var _floor_mat: ShaderMaterial
var _floor: MeshInstance3D
var _fire: CPUParticles3D
var _light: OmniLight3D


func _init() -> void:
	add_to_group("enemy")
	_core_mat = Mats.toon(Color(1.0, 0.45, 0.08), {"emission": Color(2.4, 0.8, 0.1), "outline": 0.0, "grain": 0.5, "grain_scale": 2.0})
	_core = Node3D.new()
	_core.position.y = 1.4
	add_child(_core)
	var heart := MeshInstance3D.new()
	heart.mesh = MeshKit.blob(21, 0.22, 1.5)
	heart.material_override = _core_mat
	heart.scale = Vector3.ONE * 0.85
	_core.add_child(heart)
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	var m_eye := Mats.toon(Color(1.0, 0.95, 0.7), {"emission": Color(4.0, 3.0, 1.2), "outline": 0.0})
	for k in 4:
		var e := MeshInstance3D.new()
		e.mesh = ball
		e.material_override = m_eye
		e.position = Vector3(sin(k * PI / 2.0), 0.15, cos(k * PI / 2.0)) * 0.78
		e.scale = Vector3(0.16, 0.10, 0.16)
		_core.add_child(e)
	var fm := Mats.flame(Color(1.0, 0.25, 0.03), Color(1.0, 0.85, 0.3), 2.4, 0.0)
	for k in 6:
		var a: float = k * TAU / 6.0
		var tip := Vector3(sin(a) * 0.5, 1.5 + (k % 2) * 0.5, cos(a) * 0.5)
		var f := MeshInstance3D.new()
		f.mesh = MeshKit.tube(MeshKit.bezier(Vector3(sin(a), 0, cos(a)) * 0.4, Vector3(sin(a) * 0.9, 0.5, cos(a) * 0.9), tip * 0.8, tip, 7), MeshKit.taper(8, Vector2(0.28, 0.28), Vector2(0.32, 0.32), 0.25), 8)
		f.material_override = fm
		_core.add_child(f)
	# iron bands that hold it, and the crown it spits from
	var iron := ForgeProps.iron()
	for y: float in [0.25, 2.9]:
		var band := MeshInstance3D.new()
		band.mesh = MeshKit.ring(1.25, 1.25, Vector2(0.08, 0.12), 20)
		band.material_override = iron
		band.position.y = y
		add_child(band)
	var cs := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 0.85
	cs.shape = sph
	cs.position.y = 1.3
	add_child(cs)
	_light = OmniLight3D.new()
	_light.light_color = Color(1.0, 0.5, 0.15)
	_light.light_energy = 2.0
	_light.omni_range = 22.0
	_light.position.y = 3.0
	add_child(_light)


func _ready() -> void:
	# the floor of the crucible, which glows before it burns
	_floor_mat = Mats.toon(Color(0.9, 0.3, 0.05), {"emission": Color(0, 0, 0), "outline": 0.0, "grain": 0.5, "grain_scale": 0.8})
	_floor = MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(half.x * 2.0, 0.04, half.y * 2.0)
	_floor.mesh = bm
	_floor.material_override = _floor_mat
	_floor.position.y = 0.03
	_floor.visible = false
	add_child(_floor)
	_fire = CPUParticles3D.new()
	_fire.amount = 240
	_fire.lifetime = 0.7
	_fire.emitting = false
	_fire.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_fire.emission_box_extents = Vector3(half.x, 0.1, half.y)
	_fire.direction = Vector3.UP
	_fire.spread = 12.0
	_fire.initial_velocity_min = 2.0
	_fire.initial_velocity_max = 4.5
	_fire.gravity = Vector3.ZERO
	_fire.scale_amount_min = 1.0
	_fire.scale_amount_max = 2.6
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1.0, 0.7, 0.25, 0.85))
	ramp.set_color(1, Color(1.0, 0.2, 0.02, 0.0))
	_fire.color_ramp = ramp
	var quad := QuadMesh.new()
	quad.size = Vector2(0.16, 0.5)
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	sm.vertex_color_use_as_albedo = true
	sm.albedo_color = Color(1.3, 0.6, 0.15)
	quad.material = sm
	_fire.mesh = quad
	_fire.position.y = 0.1
	add_child(_fire)


## Back to sleep with its strength restored: she fell, and the fight starts over.
func reset() -> void:
	state = "sleep"
	hp = MAX_HP
	_dealt = 0
	_timer = 0.0
	if _fire:
		_fire.emitting = false
		_floor.visible = false
	_light.light_energy = 2.0
	for a: Variant in _adds:
		if is_instance_valid(a):
			(a as Node).queue_free()
	_adds.clear()


func wake() -> void:
	state = "idle"
	_timer = 4.5
	_gob = 1.6


## Whether a point is inside the bars.
func caged(p: Vector3) -> bool:
	var l: Vector3 = p - global_position
	return absf(l.x) < CAGE and absf(l.z) < CAGE


func take_hit(from: Node3D, dmg: int) -> void:
	if hp <= 0 or state == "sleep" or _hurt > 0.0:
		return
	_hurt = 0.25
	if from == null or not caged(from.global_position):
		Sfx.play("block", -6.0, 0.7)
		if not _hinted:
			_hinted = true
			GameState.show_message("Flick: \"It's behind BARS, Ember. Fire goes through bars and it does not CARE about fire. You know what else goes through bars? ...No, not me. YOU.\"")
		return
	if state != "spent":
		Sfx.play("block", -6.0, 0.7)
		return
	hp -= dmg
	_dealt += dmg
	Sfx.play("hit", -3.0, 0.6)
	if hp <= 0:
		state = "dead"
		_fire.emitting = false
		_floor.visible = false
		for a: Variant in _adds:
			if is_instance_valid(a):
				(a as Node).queue_free()
		died.emit()
		var tw := create_tween()
		# the fire makes one last rush at the bars, gets nowhere, and goes down gulp by gulp
		tw.tween_property(_core, "scale", Vector3.ONE * 1.5, 0.25)
		tw.tween_callback(func() -> void:
			Sfx.play("flare", 0.0, 0.5)
			FoeKit.puff_in(get_parent(), _core.global_position, Color(1.0, 0.55, 0.15), 60, 7.0, 0.3))
		tw.tween_property(_core, "scale", Vector3(0.9, 1.7, 0.9), 0.18)
		tw.tween_property(_core, "scale", Vector3(1.2, 0.6, 1.2), 0.20)
		tw.tween_property(_core, "scale", Vector3(0.6, 1.1, 0.6), 0.20)
		tw.tween_property(_core, "scale", Vector3.ZERO, 0.9).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(_light, "light_energy", 0.0, 0.9)
		tw.tween_callback(queue_free)


func _expel(ember: Node3D, burn: bool) -> void:
	var l: Vector3 = ember.global_position - global_position
	var out := Vector3(signf(l.x) if l.x != 0.0 else 1.0, 0, 0) if absf(l.x) > absf(l.z) else Vector3(0, 0, signf(l.z) if l.z != 0.0 else 1.0)
	ember.global_position = global_position + out * (CAGE + 1.6) + Vector3(0, 0.3, 0)
	(ember as CharacterBody3D).velocity = out * 6.0 + Vector3(0, 3.0, 0)
	Sfx.play("flame", -4.0, 0.5)
	if burn and ember.has_method("hurt"):
		ember.hurt(1, global_position)


func _physics_process(delta: float) -> void:
	_t += delta
	_hurt = maxf(0.0, _hurt - delta)
	if state == "dead":
		return
	_core.rotation.y = _t * (0.6 if state != "spent" else 0.15)
	_core.position.y = 1.4 + sin(_t * 2.0) * 0.08 - (0.5 if state == "spent" else 0.0)
	var glow := Color(2.4, 0.8, 0.1)
	if _hurt > 0.0:
		glow = Color(4.0, 4.0, 4.0)
	elif state == "spent":
		glow = Color(0.5, 1.2, 2.6)      # burnt blue: it is open
	elif state == "sleep":
		glow = Color(0.5, 0.15, 0.02)
	_core_mat.set_shader_parameter("emission", glow)
	var ember: Node3D = get_tree().get_first_node_in_group("player")
	if ember == null or state == "sleep" or GameState.message_text != "":
		return
	var ashen: bool = float(ember.get("_ash")) > 0.0
	var inside: bool = caged(ember.global_position)
	_timer -= delta
	match state:
		"idle":
			if inside and not ashen:
				_expel(ember, true)
			_gob -= delta
			if _gob <= 0.0:
				_gob = 1.5 if hp > 6 else 1.2
				_spit(ember, hp <= 3)
			if _timer <= 0.0:
				state = "inhale"
				_timer = 2.0
				_floor.visible = true
				Sfx.play("flare", -2.0, 0.45)
				if hp <= 6:
					_summon()
				if not _told:
					_told = true
					GameState.show_message("The Last Fire draws breath, and every bellows in the mountain draws with it. The floor of the crucible begins to glow.")
		"inhale":
			var k: float = 1.0 - _timer / 2.0
			_floor_mat.set_shader_parameter("emission", Color(0.55, 0.12, 0.01) * k * k)
			_light.light_energy = 2.0 + 2.5 * k
			if _timer <= 0.0:
				state = "flood"
				_timer = 1.1
				floods += 1
				_fire.emitting = true
				Sfx.play("flare", 0.0, 0.7)
		"flood":
			# bright enough to read as fire, dim enough that she can still see herself and the cage
			_floor_mat.set_shader_parameter("emission", Color(0.8, 0.2, 0.02) * (0.85 + 0.15 * sin(_t * 30.0)))
			var l: Vector3 = ember.global_position - global_position
			if not inside and absf(l.x) < half.x + 1.0 and absf(l.z) < half.y + 1.0 and ember.has_method("hurt"):
				ember.hurt(1, global_position)      # hurt() itself spares her if she is ash
			if _timer <= 0.0:
				state = "spent"
				_timer = 5.0
				_dealt = 0
				_fire.emitting = false
				_floor.visible = false
				_light.light_energy = 2.0
		"spent":
			if _dealt >= 3 or _timer <= 0.0:
				if inside:
					_expel(ember, false)
				state = "idle"
				_timer = 5.0 if hp > 3 else 4.0
				_gob = 1.2


func _spit(ember: Node3D, fan: bool) -> void:
	var from: Vector3 = global_position + Vector3(0, 2.6, 0)
	var aim: Vector3 = (ember.global_position + Vector3(0, 0.9, 0) - from).normalized()
	for k: float in ([-0.3, 0.0, 0.3] if fan else [0.0]):
		var g := ForgeGob.new()
		g.dir = aim.rotated(Vector3.UP, k)
		g.owner_body = self
		g.speed = 10.0
		get_parent().add_child(g)
		g.global_position = from + g.dir * 1.2
	Sfx.play("flare", -10.0, 0.8)


func _summon() -> void:
	var alive := 0
	for a: Variant in _adds:
		if is_instance_valid(a):
			alive += 1
	for sx: float in [-1.0, 1.0]:
		if alive >= 3:
			return
		var c := Cinderling.new()
		c.position = position + Vector3(sx * (half.x - 2.0), 0.3, (half.y - 2.0) * (1.0 if randf() < 0.5 else -1.0))
		get_parent().add_child(c)
		_adds.append(c)
		alive += 1
