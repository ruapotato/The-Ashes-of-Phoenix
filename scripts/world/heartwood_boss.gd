class_name HeartwoodBroodless
extends CharacterBody3D
## THE BROODLESS - a cuckoo made of ash. It was never given an egg of its own, so it pushed out everybody
## else's, and it has been sitting on seven stones ever since.
##
## No blade finds anything in its feathers but more ash. But it cannot see a real egg and leave it alone:
## put the phoenix egg down and it will come for it, swallow it, and settle over it, glowing. Burn up then,
## and Ember is hatched INSIDE it; it bursts open, and for a while there is something there to strike.
##
## First it sits, and will take the egg from anywhere. Hurt, it gets up: it hops after her and lands hard, and
## will not take an egg while she stands over it. Hurt again, it takes to the air: its wind rolls the egg about
## and it snatches it up in passing - and then she is hatched out of the sky.
## The egg can never be lost to it: if she does not come for it, it gives it back.

signal died

const MAX_HP := 12
const EACH := 4                # blows it feels at one opening
const FLOOR_R := 12.6
const SHY := 5.5               # on its feet, it will not go for the egg if she is nearer to it than this
const DIGEST := 8.0

var hp: int = MAX_HP
var music_cue := "boss"
var home := Vector3.ZERO
var state := "sleep"
var stage := 1                 # 1 sitting, 2 afoot, 3 aloft
var hatchings := 0             # for tests
var spat := 0
var _t := 0.0
var _timer := 0.0
var _hurt := 0.0
var _next := 0                 # which of its habits comes next
var _spot := Vector3.ZERO      # where the beak, or the bird, is going
var _from := Vector3.ZERO
var _egg: PhoenixEgg
var _wary := 0.0               # how long yet it will have nothing to do with eggs
var _eye_on := 0.0             # how long it has been looking at the egg
var _hints: Dictionary = {}
var _ring_r := -1.0
var _chicks: Array = []
var _fly_a := 0.0
var _hit_once := false
var _gust := 0.0
# what it is made of
var _body: Node3D
var _belly: MeshInstance3D
var _belly_mat: ShaderMaterial
var _wound: Node3D
var _ash: ShaderMaterial
var _pale: ShaderMaterial
var _wings: Array[Node3D] = []
var _tail: Node3D
var _neck: Array[MeshInstance3D] = []
var _head: Node3D
var _jaw: Node3D
var _eye: ShaderMaterial
var _legs: Array[Node3D] = []
var _head_at := Vector3.ZERO   # in the body's space
var _shape: CollisionShape3D
var _light: OmniLight3D
var _shadow: MeshInstance3D
var _ring: MeshInstance3D
var _dust: CPUParticles3D
var _fall: CPUParticles3D


func _init() -> void:
	add_to_group("enemy")
	collision_mask = 0
	_ash = Mats.toon(Color(0.40, 0.39, 0.42), {"color2": Color(0.62, 0.60, 0.62), "gradient": 1.0, "outline": 0.022, "shade_soft": 0.1, "rim": 0.7, "rim_color": Color(1.0, 0.72, 0.52)})
	_pale = Mats.toon(Color(0.58, 0.56, 0.58), {"color2": Color(0.80, 0.76, 0.74), "gradient": 1.0, "outline": 0.018, "shade_soft": 0.1})
	_belly_mat = Mats.toon(Color(0.50, 0.47, 0.48), {"emission": Color(0, 0, 0), "outline": 0.0, "shade_soft": 0.12})
	_body = Node3D.new()
	add_child(_body)
	WorldProps.part(_body, MeshKit.tube(PackedVector3Array([Vector3(0, 1.9, 2.0), Vector3(0, 1.8, 1.2), Vector3(0, 1.7, 0.0), Vector3(0, 1.8, -1.3), Vector3(0, 2.1, -2.4), Vector3(0, 2.3, -3.0)]), [Vector2(1.0, 0.95), Vector2(1.95, 1.65), Vector2(2.35, 1.80), Vector2(2.05, 1.55), Vector2(1.15, 0.9), Vector2(0.5, 0.35)], 22), _ash)
	_belly = WorldProps.part(_body, WorldProps.ball(), _belly_mat, Vector3(0, 1.15, 0.75), Vector3(1.75, 1.25, 1.75))
	WorldProps.part(_body, _coat(), _ash)
	WorldProps.part(_body, _bib(), _pale)
	# where she comes out of it: a ragged hole in the breast with fire in the bottom, there only while it is open
	_wound = Node3D.new()
	_wound.position = Vector3(0, 1.75, 2.55)
	_wound.rotation.x = -0.35
	_wound.scale = Vector3.ONE * 0.01
	_body.add_child(_wound)
	WorldProps.part(_wound, MeshKit.blob(8, 0.22, 1.6), Mats.toon(Color(1.0, 0.55, 0.14), {"emission": Color(2.4, 0.95, 0.16), "outline": 0.0}), Vector3(0, 0, -0.05), Vector3(0.95, 0.80, 0.32))
	for k in 13:
		var a: float = TAU * k / 13.0
		var o := Vector3(cos(a) * 1.0, sin(a) * 0.84, 0.05)
		WorldProps.part(_wound, MeshKit.tube(MeshKit.bezier(o * 0.88, o * 1.05 + Vector3(0, 0, 0.35), o * 1.35 + Vector3(0, 0, 0.5), o * (1.6 + 0.25 * sin(k * 2.0)) + Vector3(0, 0, 0.3), 6), MeshKit.taper(7, Vector2(0.10, 0.03), Vector2(0.21, 0.035), 0.4), 6, Vector3(-sin(a), cos(a), 0)), _pale)
	for sx: float in [1.0, -1.0]:
		var w := Node3D.new()
		w.position = Vector3(sx * 1.7, 2.6, 0.7)
		_body.add_child(w)
		_wings.append(w)
		WorldProps.part(w, _wing(sx), _ash)
		var leg := Node3D.new()
		leg.position = Vector3(sx * 0.95, 1.0, 0.1)
		_body.add_child(leg)
		_legs.append(leg)
		var claw := Mats.toon(Color(0.26, 0.23, 0.25), {"outline": 0.014})
		WorldProps.part(leg, MeshKit.tube(PackedVector3Array([Vector3.ZERO, Vector3(0, -0.5, 0.25), Vector3(0, -1.0, 0.0)]), [0.34, 0.20, 0.14], 8), claw)
		for k in 4:
			var a: float = [-0.6, 0.0, 0.6, PI][k]
			WorldProps.part(leg, MeshKit.tube(PackedVector3Array([Vector3(0, -0.95, 0), Vector3(sin(a) * 0.45, -0.86, cos(a) * 0.45), Vector3(sin(a) * 0.95, -1.02, cos(a) * 0.95)]), [0.13, 0.11, 0.02], 6), claw)
	_tail = Node3D.new()
	_tail.position = Vector3(0, 2.2, -2.6)
	_body.add_child(_tail)
	WorldProps.part(_tail, _fan(), _ash)
	for i in 8:
		_neck.append(WorldProps.part(_body, WorldProps.ball(), _ash if i % 2 == 0 else _pale))
	_head = Node3D.new()
	_body.add_child(_head)
	WorldProps.part(_head, MeshKit.blob(3, 0.10, 1.2), _ash, Vector3(0, 0.05, -0.05), Vector3(0.68, 0.62, 0.80))
	for k in 9:         # a crest that has seen better days
		var a: float = (k - 4) * 0.22
		WorldProps.part(_head, MeshKit.tube(MeshKit.bezier(Vector3(sin(a) * 0.3, 0.45, -0.2), Vector3(sin(a) * 0.6, 0.85, -0.45), Vector3(sin(a) * 0.9, 1.0, -0.9), Vector3(sin(a) * 1.3, 0.85 + 0.25 * cos(k * 2.0), -1.35), 6), MeshKit.taper(7, Vector2(0.05, 0.03), Vector2(0.13, 0.03), 0.4), 6), _pale)
	var horn := Mats.toon(Color(0.22, 0.20, 0.22), {"outline": 0.016, "spec": 0.6})
	WorldProps.part(_head, MeshKit.tube(MeshKit.bezier(Vector3(0, 0.12, 0.45), Vector3(0, 0.20, 0.95), Vector3(0, 0.10, 1.40), Vector3(0, -0.28, 1.62), 8), [Vector2(0.36, 0.28), Vector2(0.33, 0.26), Vector2(0.28, 0.22), Vector2(0.23, 0.19), Vector2(0.18, 0.15), Vector2(0.13, 0.12), Vector2(0.09, 0.08), Vector2(0.05, 0.05), Vector2(0.01, 0.01)], 10), horn)
	_jaw = Node3D.new()
	_jaw.position = Vector3(0, -0.12, 0.35)
	_head.add_child(_jaw)
	WorldProps.part(_jaw, MeshKit.tube(PackedVector3Array([Vector3(0, 0, 0), Vector3(0, -0.06, 0.5), Vector3(0, -0.02, 1.0)]), [Vector2(0.30, 0.13), Vector2(0.22, 0.10), Vector2(0.02, 0.02)], 9), horn)
	_eye = Mats.toon(Color(0.90, 0.72, 0.52), {"emission": Color(1.1, 0.55, 0.22), "outline": 0.0})
	for sx: float in [1.0, -1.0]:
		WorldProps.part(_head, WorldProps.ball(), Mats.toon(Color(0.12, 0.10, 0.12), {"outline": 0.0}), Vector3(sx * 0.50, 0.18, 0.30), Vector3(0.17, 0.21, 0.19))
		WorldProps.part(_head, WorldProps.ball(), _eye, Vector3(sx * 0.58, 0.16, 0.37), Vector3(0.10, 0.12, 0.11))
		WorldProps.part(_head, MeshKit.tube(PackedVector3Array([Vector3(sx * 0.28, 0.42, 0.50), Vector3(sx * 0.62, 0.42, 0.32), Vector3(sx * 0.74, 0.16, 0.06)]), [0.05, 0.08, 0.03], 6), _pale)       # brows that slope the sad way
	_shape = CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 2.25
	_shape.shape = sph
	_shape.position = Vector3(0, 1.9, 0)
	add_child(_shape)
	_light = OmniLight3D.new()
	_light.light_color = Color(1.0, 0.58, 0.22)
	_light.light_energy = 0.0
	_light.omni_range = 13.0
	_light.position = Vector3(0, 1.6, 1.4)
	_body.add_child(_light)
	_shadow = MeshInstance3D.new()
	var quad := PlaneMesh.new()
	quad.size = Vector2(2, 2)
	_shadow.mesh = quad
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var gr := Gradient.new()
	gr.set_color(0, Color(0.05, 0.01, 0.02, 0.75))
	gr.add_point(0.62, Color(0.10, 0.02, 0.02, 0.55))
	gr.add_point(0.80, Color(1.0, 0.35, 0.10, 0.85))
	gr.add_point(0.90, Color(1.0, 0.35, 0.10, 0.0))
	gr.set_color(gr.get_point_count() - 1, Color(0, 0, 0, 0))
	var tex := GradientTexture2D.new()
	tex.gradient = gr
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 128
	tex.height = 128
	sm.albedo_texture = tex
	_shadow.material_override = sm
	_shadow.top_level = true
	_shadow.visible = false
	add_child(_shadow)
	_ring = MeshInstance3D.new()
	_ring.mesh = MeshKit.ring(1.0, 1.0, Vector2(0.05, 0.16), 44)
	_ring.material_override = Mats.toon(Color(0.9, 0.8, 0.76), {"emission": Color(0.9, 0.6, 0.45), "outline": 0.0})
	_ring.top_level = true
	_ring.visible = false
	add_child(_ring)
	_dust = FoeKit.motes(Color(0.62, 0.60, 0.62), 70, 6.0, 0.30, 1.0)
	_dust.one_shot = true
	_dust.explosiveness = 0.95
	_dust.emission_sphere_radius = 1.4
	add_child(_dust)
	_fall = FoeKit.motes(Color(0.58, 0.56, 0.58, 0.8), 40, 0.5, 0.12, 2.2)
	_fall.emission_sphere_radius = 2.6
	_fall.position.y = 2.6
	add_child(_fall)
	_head_at = Vector3(0, 3.0, 2.0)


# ---------------------------------------------------------------- feathers

## One long feather from a to b, fused into st.
func _quill(st: SurfaceTool, a: Vector3, b: Vector3, w: float, lift: Vector3, hint: Vector3) -> void:
	st.append_from(MeshKit.tube(MeshKit.bezier(a, a.lerp(b, 0.3) + lift, a.lerp(b, 0.7) + lift, b, 5), MeshKit.taper(6, Vector2(w * 0.4, 0.03), Vector2(w, 0.035), 0.55), 6, hint), 0, Transform3D.IDENTITY)


func _coat() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var g := RandomNumberGenerator.new()
	g.seed = 9
	for row in 7:
		var z: float = 1.5 - row * 0.62
		var rad: Vector2 = [Vector2(1.75, 1.5), Vector2(2.1, 1.7), Vector2(2.35, 1.8), Vector2(2.3, 1.75), Vector2(2.0, 1.5), Vector2(1.6, 1.2), Vector2(1.1, 0.85)][row]
		for k in 13:
			var a: float = lerpf(-0.45, PI + 0.45, (k + 0.5 * (row % 2)) / 12.5)
			var o := Vector3(cos(a) * rad.x, 1.75 + sin(a) * rad.y, z)
			var out := Vector3(cos(a), sin(a), 0)
			_quill(st, o * Vector3(1, 1, 1) - out * 0.12, o + out * g.randf_range(0.10, 0.34) + Vector3(0, -0.22, -g.randf_range(0.95, 1.35)), g.randf_range(0.24, 0.36), out * 0.16, Vector3(-sin(a), cos(a), 0))
	return st.commit()


func _bib() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in 3:
		for k in 9:
			var a: float = lerpf(-1.25, 1.25, (k + 0.5 * (row % 2)) / 8.5)
			var o := Vector3(sin(a) * (1.5 + row * 0.15), 2.7 - row * 0.45, cos(a) * (1.3 + row * 0.2) + 0.7)
			_quill(st, o, o + Vector3(sin(a) * 0.5, -0.95, cos(a) * 0.42), 0.24, Vector3(sin(a), 0, cos(a)) * 0.18, Vector3(cos(a), 0, -sin(a)))
	return st.commit()


func _wing(sx: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.append_from(MeshKit.tube(PackedVector3Array([Vector3(0, 0, 0), Vector3(sx * 1.1, 0.25, 0.15), Vector3(sx * 2.4, 0.1, -0.1), Vector3(sx * 3.6, -0.1, -0.6)]), [Vector2(0.45, 0.35), Vector2(0.38, 0.26), Vector2(0.28, 0.18), Vector2(0.10, 0.06)], 9), 0, Transform3D.IDENTITY)
	for k in 13:
		var u: float = k / 12.0
		var root_ := Vector3(sx * (0.2 + 3.3 * u), 0.12 - 0.2 * u, 0.05 - 0.55 * u * u)
		var tip: Vector3 = root_ + Vector3(sx * (0.15 + 1.9 * u * u), -0.25, -(1.7 + 0.9 * sin(u * PI)) * (1.0 if k % 4 != 3 else 0.72))       # some of them are missing
		_quill(st, root_, tip, 0.27, Vector3(0, 0.10, 0), Vector3(1, 0, 0))
		if k < 11:
			_quill(st, root_ + Vector3(0, 0.10, 0.12), root_.lerp(tip, 0.55) + Vector3(0, 0.12, 0), 0.25, Vector3(0, 0.10, 0), Vector3(1, 0, 0))
	return st.commit()


func _fan() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 9:
		var a: float = (k - 4) * 0.17
		_quill(st, Vector3(sin(a) * 0.3, 0, 0), Vector3(sin(a) * 3.2, 0.35 - absf(a) * 0.5, -cos(a) * (3.0 - 0.4 * (k % 2))), 0.32, Vector3(0, 0.12, 0), Vector3(1, 0, 0))
	return st.commit()


# ---------------------------------------------------------------- waking, resting, being struck

func wake() -> void:
	state = "idle"
	_timer = 2.2
	_wary = 7.0


func reset() -> void:
	_let_go()
	hp = MAX_HP
	stage = 1
	state = "sleep"
	_next = 0
	_ring_r = -1.0
	_ring.visible = false
	_shadow.visible = false
	_hit_once = false
	_wary = 0.0
	global_position = home
	rotation = Vector3.ZERO
	for c: Variant in _chicks:
		if is_instance_valid(c):
			(c as Node).queue_free()
	_chicks.clear()


## Whatever happens to it, the egg goes back to her.
func _let_go() -> void:
	if is_instance_valid(_egg) and not _egg.is_queued_for_deletion():
		_egg.take_back()
	_egg = null


func fed() -> bool:
	return state == "fed"


func take_hit(from: Node3D, dmg: int) -> void:
	if hp <= 0 or state == "sleep" or _hurt > 0.0 or state == "fed":
		return
	_hurt = 0.24
	if state != "open":
		Sfx.play("rustle", -4.0, 0.6)
		_puff(global_position + Vector3(0, 1.4, 0) if from == null else from.global_position.lerp(global_position, 0.5) + Vector3(0, 1.0, 0), 0.5)
		if not _hints.has("hide"):
			_hints["hide"] = true
			GameState.show_message("The blade goes in up to the hilt and comes out with nothing on it but grey.")
			GameState.show_message("Flick: \"It's ash ALL THE WAY IN. You can't cut it from out here! It'd have to be from... Ember. What does a cuckoo always, ALWAYS want?\"")
		return
	var floor_: int = (3 - stage) * EACH          # it is only ever opened for one stage at a time
	hp = maxi(hp - dmg, floor_)
	Sfx.play("hit", -2.0, 0.6)
	_puff(global_position + Vector3(0, 1.6, 0) + global_basis.z * 1.4, 0.8)
	if hp <= 0:
		_die()
	elif hp <= floor_:
		_timer = minf(_timer, 0.25)


func _die() -> void:
	state = "dead"
	_timer = 3.4
	remove_from_group("enemy")
	_shadow.visible = false
	_ring.visible = false
	for c: Variant in _chicks:
		if is_instance_valid(c):
			(c as Node).queue_free()
	died.emit()


func _puff(at: Vector3, k: float) -> void:
	_dust.global_position = at
	_dust.scale_amount_max = 1.6 * k + 0.4
	_dust.restart()


## She has burned up and been born: the egg it swallowed is a girl with a sword.
func _burst(ember: EmberPlayer) -> void:
	hatchings += 1
	_egg = null
	state = "open"
	_timer = 5.5
	_hurt = 0.0
	_shadow.visible = false
	Sfx.play("shatter", -2.0, 0.5)
	Sfx.play("flare", 0.0, 0.6)
	_puff(global_position + Vector3(0, 1.8, 0), 2.2)
	if stage == 3:
		global_position = Vector3(home.x, global_position.y, home.z)
	var out: Vector3 = global_basis.z
	out.y = 0.0
	out = out.normalized()
	var at: Vector3 = global_position + out * 3.9
	at.y = home.y + (2.4 if stage == 3 else 0.4)
	ember.global_position = at
	ember.rotation.y = atan2(-out.x, -out.z)
	ember.velocity = out * 2.0 + Vector3(0, 3.0, 0)
	ember._invuln = 1.2
	for c: Variant in _chicks:
		if is_instance_valid(c):
			(c as Node).queue_free()
	_chicks.clear()
	if not _hints.has("open"):
		_hints["open"] = true
		GameState.show_message("Flick: \"NOW! It's open! Hit the bit that's ON FIRE!\"")


# ---------------------------------------------------------------- the fight

func _physics_process(delta: float) -> void:
	_t += delta
	var ember: EmberPlayer = get_tree().get_first_node_in_group("player") as EmberPlayer
	if state == "dead":
		_dying(delta)
		return
	if ember == null or (GameState.message_text != "" and state != "sleep"):
		_pose(delta, ember)
		return
	_hurt = maxf(0.0, _hurt - delta)
	_timer -= delta
	if state != "sleep":
		_wary = maxf(0.0, _wary - delta)
	var to: Vector3 = ember.global_position - global_position
	to.y = 0.0
	var egg: PhoenixEgg = PhoenixEgg.out(get_tree())
	if state != "fed" and state != "sleep" and egg != null and not ember.hatching:
		_covet(egg, ember, delta)
	else:
		_eye_on = 0.0
	match state:
		"idle":
			_turn(to, 1.6 if stage == 1 else 2.6, delta)
			if stage < 3:
				global_position.y = home.y
			else:
				_soar(delta, egg)
			if _timer <= 0.0:
				_choose(ember, to)
		"peck_up":
			_turn(to, 2.4, delta)
			if _timer > 0.35:
				_spot = _clamp_spot(ember.global_position, 8.4)
			_mark(_spot, 1.5, 1.0 - _timer / 0.95)
			if _timer <= 0.0:
				state = "peck"
				_timer = 0.9
				_hit_once = false
				Sfx.play("swing", -2.0, 0.5)
		"peck":
			if not _hit_once and _timer < 0.78:
				_hit_once = true
				Sfx.play("hit", 0.0, 0.4)
				_puff(_spot + Vector3(0, 0.2, 0), 0.8)
				var d: Vector3 = ember.global_position - _spot
				if Vector2(d.x, d.z).length() < 1.45 and d.y < 1.8:
					ember.hurt(1, _spot - to.normalized() * 0.6)
			if _timer <= 0.0:
				_rest(1.5)
		"beat_up":
			_turn(to, 1.2, delta)
			if _timer <= 0.0:
				state = "beat"
				_timer = 1.3
				_hit_once = false
				Sfx.play("wisp", -2.0, 0.35)
				Sfx.play("swing", 0.0, 0.35)
		"beat":
			# a wind outward from it: a raised shield holds her ground
			_gust = 1.0
			if to.length() < 13.0:
				FoeKit.carry(ember, to.normalized() * delta * (2.0 if ember.guarding else 6.5))
			if egg != null and egg != _egg:
				var e: Vector3 = egg.global_position - global_position
				e.y = 0.0
				if egg.global_position.distance_to(home) < 11.0:
					egg.drift += e.normalized() * 4.0
			if not _hit_once and to.length() < 4.6 and ember.global_position.y < global_position.y + 2.0:
				_hit_once = true
				ember.hurt(1, global_position)
			if _timer <= 0.0:
				_rest(1.6)
		"hop_up":
			_turn(to, 3.0, delta)
			if _timer > 0.25:
				_spot = _clamp_spot(ember.global_position, 99.0)
			_mark(_spot, 2.6, 1.0 - _timer / 0.9)
			if _timer <= 0.0:
				state = "hop"
				_timer = 0.62
				_from = global_position
				Sfx.play("swing", 0.0, 0.4)
		"hop":
			var u: float = clampf(1.0 - _timer / 0.62, 0.0, 1.0)
			global_position = _from.lerp(_spot, u) + Vector3(0, sin(u * PI) * 3.6, 0)
			_mark(_spot, 2.6, 1.0)
			if _timer <= 0.0:
				global_position = Vector3(_spot.x, home.y, _spot.z)
				Sfx.play("stone", 0.0, 0.6)
				_puff(global_position + Vector3(0, 0.3, 0), 1.4)
				_ring_r = 2.0
				if to.length() < 2.7:
					ember.hurt(1, global_position)
				_rest(1.7)
		"snatch":
			# down goes the head, and up comes the egg
			if egg == null:
				_rest(0.8)
			else:
				_spot = egg.global_position
				var e: Vector3 = _spot - global_position
				e.y = 0.0
				_turn(e, 5.0, delta)
				if stage == 2 and e.length() > 4.2:
					global_position += e.normalized() * delta * 7.0
				if _timer <= 0.0:
					_swallow(egg)
		"stoop_up":
			_soar(delta, egg)
			if egg == null or _wary > 0.0:
				_spot = _clamp_spot(ember.global_position, 99.0)
			else:
				_spot = _clamp_spot(egg.global_position, 99.0)
			_mark(_spot, 2.0, 1.0 - _timer / 1.1)
			if _timer <= 0.0:
				state = "stoop"
				_timer = 1.15
				_from = global_position
				_hit_once = false
				Sfx.play("swing", 0.0, 0.32)
		"stoop":
			# a long shallow swoop through the spot and up the other side
			var u: float = clampf(1.0 - _timer / 1.15, 0.0, 1.0)
			var far: Vector3 = _spot + (_spot - _from) * Vector3(1, 0, 1) * 0.7
			far = home + ((far - home) * Vector3(1, 0, 1)).limit_length(11.5) + Vector3(0, 7.0, 0)
			var low := Vector3(_spot.x, home.y + 0.2, _spot.z)
			var was: Vector3 = global_position
			global_position = _from.bezier_interpolate(low + (_from - low) * 0.25, low + (far - low) * 0.12, far, u)
			_turn((global_position - was) * Vector3(1, 0, 1), 9.0, delta)
			if egg != null and _wary <= 0.0 and egg.global_position.distance_to(global_position) < 3.4 and u > 0.25:
				_swallow(egg)
			elif not _hit_once and ember.global_position.distance_to(global_position + Vector3(0, 0.8, 0)) < 2.5:
				_hit_once = true
				ember.hurt(1, global_position)
			if state == "stoop" and _timer <= 0.0:
				_fly_a = atan2(global_position.z - home.z, global_position.x - home.x)
				_rest(2.0)
		"fed":
			if stage == 3:
				_soar(delta, null)
			else:
				_turn(to, 0.8, delta)
			if not is_instance_valid(_egg) or _egg.is_queued_for_deletion():
				if ember.hatching:
					pass                       # she is on her way: the next thing it knows will be her
				else:
					_egg = null            # she called it home out of its very throat
					_rest(1.2)
			else:
				_egg.global_position = _belly.global_position - Vector3(0, 0.25, 0)
				if ember.hatching:
					_timer = maxf(_timer, 0.6)
				elif _timer <= 0.0:
					spat += 1
					_egg.take_back("It hunches, and coughs, and the egg is on the floor again; and then, because it is that sort of egg, it is in your bag.\n\nIt was only ever going to stay down there for so long.")
					_egg = null
					_rest(1.4)
		"open":
			if stage == 3:
				global_position.y = move_toward(global_position.y, home.y, delta * 13.0)
			if _timer <= 0.0:
				_close(ember)
	if state != "peck_up" and state != "hop_up" and state != "hop" and state != "stoop_up" and state != "stoop":
		_shadow.visible = false
	_wave(ember, delta)
	_pose(delta, ember)


func _rest(seconds: float) -> void:
	state = "idle"
	_timer = seconds * (1.0 if stage == 1 else 0.85)


## It has been hurt as much as one opening allows (or she was too slow): it pulls itself shut.
func _close(ember: EmberPlayer) -> void:
	var done_: bool = hp <= (3 - stage) * EACH
	if done_ and stage < 3:
		stage += 1
		_next = 0
		_puff(global_position + Vector3(0, 1.8, 0), 1.6)
		Sfx.play("wisp", 0.0, 0.3)
		if stage == 2:
			GameState.show_message("It gets up.\n\nIt had not occurred to you that it COULD get up. The stones it was sitting on roll together in the hollow, and it looks down at them, and then at you.")
			GameState.show_message("Flick: \"It's got wise! It won't touch the egg if you're standing over it. Put it down and be somewhere ELSE!\"")
		else:
			_fly_a = PI * 0.5
			GameState.show_message("What it has for wings opens, and opens, and goes on opening, and the whole nest fills with a wind that smells of cold hearths. It goes UP.")
			GameState.show_message("Flick: \"Oh that's not FAIR. ...It'll still come down for an egg, though. It can't help it. Poor thing. Poor horrible thing.\"")
	elif not done_:
		GameState.show_message("The hole in it heaps itself shut, grey on grey. It is thinner than it was.")
	var push: Vector3 = ember.global_position - global_position
	push.y = 0.0
	if push.length() < 5.0:
		ember.velocity = push.normalized() * 8.0 + Vector3(0, 3.0, 0)
	_wary = 11.0 if done_ else 6.0          # once bitten
	_rest(1.8)


func _choose(ember: EmberPlayer, to: Vector3) -> void:
	_next += 1
	match stage:
		1:
			if _next % 3 == 0 or to.length() < 3.6:
				state = "beat_up"
				_timer = 1.0
			elif to.length() < 9.5:
				state = "peck_up"
				_timer = 0.95
			else:
				state = "beat_up"
				_timer = 1.0
		2:
			if _next % 4 == 3:
				state = "beat_up"
				_timer = 0.9
				_hatch_chicks(ember)
			elif _next % 2 == 1 or to.length() > 8.0:
				state = "hop_up"
				_timer = 0.9
			else:
				state = "peck_up"
				_timer = 0.95
		_:
			if _next % 3 == 2:
				state = "beat_up"
				_timer = 1.0
			else:
				state = "stoop_up"
				_timer = 1.1


func _hatch_chicks(_ember: EmberPlayer) -> void:
	var n := 0
	for c: Variant in _chicks:
		if is_instance_valid(c) and not (c as Node).is_queued_for_deletion():
			n += 1
	for sx: float in [-1.0, 1.0]:
		if n >= 2:
			return
		var c := Cinderling.new()
		get_parent().add_child(c)
		c.global_position = global_position + global_basis.x * sx * 3.2 + Vector3(0, 0.3, 0)
		_chicks.append(c)
		n += 1


## It has seen an egg that is not its own. Once it has looked at it long enough, it goes for it.
func _covet(egg: PhoenixEgg, ember: EmberPlayer, delta: float) -> void:
	if egg.global_position.y < home.y - 2.0 or Vector2(egg.global_position.x - home.x, egg.global_position.z - home.z).length() > 15.0:
		return
	if _wary > 0.0:
		if not _hints.has("wary") and state == "idle" and hp < MAX_HP:
			_hints["wary"] = true
			GameState.show_message("It looks at the egg. It looks at you. It puts its head on one side, and does nothing about it.\n\nIt has just been bitten by one of those. It will need a little while to forget.")
		return
	if stage == 3 or not state in ["idle", "peck_up", "beat_up"]:
		return                       # in the air it takes the egg on the wing (see stoop)
	var d: Vector3 = egg.global_position - global_position
	d.y = 0.0
	if stage == 2 and ember.global_position.distance_to(egg.global_position) < SHY:
		_eye_on = maxf(0.0, _eye_on - delta)
		if not _hints.has("shy") and ember.global_position.distance_to(egg.global_position) > 1.6 and state == "idle":
			_hints["shy"] = true
		return
	_eye_on += delta
	if _eye_on > (0.8 if stage == 1 else 0.6):
		_eye_on = 0.0
		state = "snatch"
		_shadow.visible = false
		_timer = 0.55 if d.length() < 9.0 else 0.8
		Sfx.play("cluck", -2.0, 0.35)


func _swallow(egg: PhoenixEgg) -> void:
	_egg = egg
	egg.set_meta("swallowed", true)
	egg.set_physics_process(false)
	egg.collision_layer = 0
	egg.collision_mask = 0
	state = "fed"
	_timer = DIGEST
	Sfx.play("bite", 0.0, 0.5)
	var ember: EmberPlayer = get_tree().get_first_node_in_group("player") as EmberPlayer
	if ember and not ember.egg_moved.is_connected(_on_egg):
		ember.egg_moved.connect(_on_egg)
	if not _hints.has("ate"):
		_hints["ate"] = true
		GameState.show_message("It swallows the egg. You can see it go down. It shuffles, and settles, and for the first time since you came in it looks almost comfortable.\n\nThere is a light in its middle, about the size of a fist.")
		GameState.show_message("Flick: \"It ATE it. It ate your - oh. Oh! Ember! It ate your WAY IN! {egg}! {egg}!\"")


func _on_egg(what: String) -> void:
	if what == "hatched" and state == "fed":
		_burst(get_tree().get_first_node_in_group("player") as EmberPlayer)


# ---------------------------------------------------------------- how it moves

func _clamp_spot(p: Vector3, reach: float) -> Vector3:
	var d: Vector3 = p - global_position
	d.y = 0.0
	var q: Vector3 = global_position + d.limit_length(reach)
	var o: Vector3 = q - home
	o.y = 0.0
	return home + o.limit_length(FLOOR_R - 1.5)


func _turn(to: Vector3, rate: float, delta: float) -> void:
	if to.length() > 0.1:
		rotation.y = rotate_toward(rotation.y, atan2(to.x, to.z), rate * delta)


## Round and round over the nest. Its wind rolls the egg along beneath it.
func _soar(delta: float, egg: PhoenixEgg) -> void:
	_fly_a += delta * 0.75
	var want: Vector3 = home + Vector3(cos(_fly_a) * 8.0, 6.4 + sin(_t * 1.3) * 0.5, sin(_fly_a) * 8.0)
	global_position = global_position.lerp(want, 1.0 - exp(-2.2 * delta))
	_turn(Vector3(-sin(_fly_a), 0, cos(_fly_a)), 3.0, delta)
	if egg != null and egg != _egg:
		var o: Vector3 = egg.global_position - home
		o.y = 0.0
		var swirl := Vector3(-o.z, 0, o.x).normalized() * 1.7 if o.length() > 0.5 else Vector3(1, 0, 0)
		egg.drift += swirl - o * (0.25 if o.length() > 8.0 else 0.0)


func _mark(at: Vector3, rad: float, k: float) -> void:
	_shadow.visible = true
	_shadow.global_position = Vector3(at.x, home.y + 0.10, at.z)
	_shadow.global_basis = Basis.from_scale(Vector3.ONE * rad * lerpf(1.7, 1.15, clampf(k, 0.0, 1.0)))


func _wave(ember: EmberPlayer, delta: float) -> void:
	if _ring_r < 0.0:
		return
	var before: float = _ring_r
	_ring_r += 10.0 * delta
	_ring.visible = true
	_ring.global_position = Vector3(global_position.x, home.y + 0.14, global_position.z)
	_ring.scale = Vector3(_ring_r, 1.0, _ring_r)
	var d: Vector3 = ember.global_position - global_position
	d.y = 0.0
	if d.length() >= before and d.length() < _ring_r and ember.is_on_floor():
		ember.hurt(1, global_position)
	if _ring_r > 13.0:
		_ring_r = -1.0
		_ring.visible = false


func _pose(delta: float, ember: EmberPlayer) -> void:
	var k: float = 1.0 - exp(-9.0 * delta)
	var sit := 1.0 if stage == 1 or state == "sleep" else 0.0
	var lift: float = -0.55 * sit + sin(_t * 1.1) * 0.06
	var spread := 0.10 + 0.04 * sin(_t * 1.1)      # wings: 0 folded, 1 wide
	var flap := 0.0
	var want := Vector3(0, 3.7 + sin(_t * 1.1) * 0.10, 2.5)
	var gape := 0.05
	var glow := 0.0
	var lean := 0.0
	var fast := 6.0
	match state:
		"sleep":
			want = Vector3(1.0, 2.3 + sin(_t * 0.8) * 0.05, 1.9)
		"idle":
			if _eye_on > 0.0 and PhoenixEgg.out(get_tree()) != null:
				want = to_local(PhoenixEgg.out(get_tree()).global_position).limit_length(4.0) * 0.4 + Vector3(0, 3.2, 1.6)
		"peck_up":
			want = Vector3(0, 5.6, 0.9)
			gape = 0.35
		"peck", "snatch":
			var l: Vector3 = to_local(_spot + Vector3(0, 0.55, 0))
			want = l - (l - Vector3(0, 1.4, 1.0)).normalized() * 1.1 if state == "snatch" or _timer > 0.35 else Vector3(0, 3.6, 2.5)
			fast = 17.0
			gape = 0.6 if state == "snatch" else 0.1
		"beat_up":
			spread = 1.0
			flap = 0.75
			lift += 0.5
			want = Vector3(0, 4.6, 1.8)
		"beat":
			spread = 1.0
			flap = sin(_t * 15.0) * 0.55
			want = Vector3(0, 3.6, 2.7)
			gape = 0.7
		"hop_up":
			lift = -0.8
			spread = 0.4
		"hop":
			spread = 1.0
			flap = 0.35
		"stoop_up":
			gape = 0.4
		"stoop":
			spread = 0.85
			flap = 0.3
			want = Vector3(0, 0.9, 3.4)
			lean = 0.2
		"fed":
			glow = 0.75 + 0.25 * sin(_t * 5.0)
			want = Vector3(0.5, 2.9, 2.1)
			lift -= 0.1
		"open":
			glow = 1.8 + 0.4 * sin(_t * 9.0)
			lift = -0.95
			spread = 0.75
			flap = -0.35 + 0.05 * sin(_t * 8.0)
			want = Vector3(2.3, 1.0, 2.5)
			gape = 0.5
	if stage == 3 and state in ["idle", "stoop_up", "fed"]:
		spread = 1.0
		flap = sin(_t * 5.2) * 0.50
	if _hurt > 0.0 and state == "open":
		lift += sin(_t * 70.0) * 0.08
		glow = 3.2
	_body.position.y = lerpf(_body.position.y, lift, k)
	_body.rotation.x = lerpf(_body.rotation.x, lean, k)
	_wound.scale = _wound.scale.lerp(Vector3.ONE * ((1.0 + 0.06 * sin(_t * 9.0)) if state == "open" else 0.01), 1.0 - exp(-12.0 * delta))
	for i in 2:
		var sx: float = 1.0 if i == 0 else -1.0
		_wings[i].rotation.y = lerpf(_wings[i].rotation.y, sx * lerpf(1.18, 0.0, spread), k)
		_wings[i].rotation.z = lerpf(_wings[i].rotation.z, sx * (flap + lerpf(-0.42, 0.10, spread)), 1.0 - exp(-14.0 * delta))
		_legs[i].visible = stage > 1 and state != "sleep"
		_legs[i].rotation.x = lerpf(_legs[i].rotation.x, 0.9 if stage == 3 and state != "open" else 0.0, k)
	_tail.rotation.x = 0.12 * sin(_t * 1.1) + (0.4 if state == "beat_up" else 0.0)
	_head_at = _head_at.lerp(want, 1.0 - exp(-fast * delta))
	_head.position = _head_at
	var look: Vector3 = Vector3(0, -0.35, 1)
	if state in ["peck", "snatch"]:
		look = Vector3(0, -1.6, 1)
	elif state != "open" and state != "sleep" and ember != null:
		look = (to_local(ember.global_position + Vector3(0, 1, 0)) - _head_at).normalized()
		look.z = maxf(look.z, 0.35)
	var goal := Basis.looking_at(-look.normalized(), Vector3.UP)
	_head.basis = _head.basis.orthonormalized().slerp(goal.orthonormalized(), 1.0 - exp(-8.0 * delta))
	_jaw.rotation.x = lerpf(_jaw.rotation.x, gape, 1.0 - exp(-14.0 * delta))
	var root_ := Vector3(0, 2.3, 1.7)
	for i in _neck.size():
		var u: float = (i + 0.3) / _neck.size()
		var bow: Vector3 = root_.lerp(_head_at, 0.5) + Vector3(0, 0.75, 0.2)
		_neck[i].position = root_.lerp(bow, u).lerp(bow.lerp(_head_at, u), u)
		var w: float = lerpf(1.02, 0.52, u)
		_neck[i].scale = Vector3(w, w * 0.95, w)
	_belly_mat.set_shader_parameter("emission", Color(1.5, 0.56, 0.10) * glow)
	_light.light_energy = lerpf(_light.light_energy, 2.4 * glow, k)
	var blink: float = 0.05 if fmod(_t, 4.1) < 0.14 or state == "sleep" else 1.0
	_eye.set_shader_parameter("emission", Color(1.1, 0.55, 0.22) * blink * (1.8 if _eye_on > 0.0 else 1.0))


func _dying(delta: float) -> void:
	_timer -= delta
	var u: float = clampf(_timer / 3.4, 0.0, 1.0)
	global_position.y = move_toward(global_position.y, home.y, delta * 6.0)
	global_position = global_position.lerp(home, 1.0 - exp(-2.0 * delta))
	_head_at = _head_at.lerp(Vector3(1.5, 1.7, 1.0), 1.0 - exp(-2.0 * delta))
	_head.position = _head_at
	for i in 2:
		_wings[i].rotation.y = lerpf(_wings[i].rotation.y, (1.0 if i == 0 else -1.0) * 1.2, 1.0 - exp(-2.0 * delta))
	_body.position.y = lerpf(_body.position.y, -0.9, 1.0 - exp(-2.0 * delta))
	_belly_mat.set_shader_parameter("emission", Color(1.5, 0.56, 0.10) * u * 0.6)
	_light.light_energy = u
	if u < 0.45:
		_body.scale = Vector3(1.0 + (0.45 - u) * 0.5, maxf(0.03, u / 0.45), 1.0 + (0.45 - u) * 0.5)
	if _timer <= 0.0:
		_puff(global_position + Vector3(0, 0.4, 0), 1.6)
		_body.visible = false
		_shape.disabled = true
		set_physics_process(false)
		get_tree().create_timer(2.5).timeout.connect(queue_free)
