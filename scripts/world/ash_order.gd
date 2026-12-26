class_name AshOrder
extends FoeKit
## The order nobody collected: a figure seven feet high, made of loose ash, on a stand in the annealing hall. A sword goes
## through it as through smoke. A burst of fire turns it to glass where it stands, and glass can be broken - but it does not
## stay glass for long: it goes on crumbling back to ash from the inside. Three times it has to be broken. The first time it is
## as it was ordered. The second it has learned to go in at the floor and come up behind. The third time it has been altered.

signal finished

const REACH := 2.3
const SOFT := 4.6                    # how long it stays glass
const COME := 0.85                   # the warning before it strikes

var centre := Vector3.ZERO
var room := 6.5
var turn_ := 0                       # how often it has been broken
var glassy := false
var _tall: Node3D
var _small: Node3D
var _arm_r: Array[Node3D] = [null, null]
var _arm_l: Array[Node3D] = [null, null]
var _skin_ash: ShaderMaterial
var _skin_glass: ShaderMaterial
var _knocks := 0
var _hit_her := false
var _dust: CPUParticles3D
var _down := 0.0                     # 1: gone into the floor
var _told: Array[String] = []
var _shape: CollisionShape3D


func _init(p_centre: Vector3, p_room: float) -> void:
	super()
	centre = p_centre
	room = p_room
	hp = 3
	damage = 2
	stones = Vector2i(8, 12)
	five_chance = 1.0
	heart_chance = 0.0
	notice = 11.0
	leash = 30.0
	music_cue = "combat"
	add_to_group("flare_target")
	_skin_ash = AshKit.dust(Color(0.44, 0.43, 0.445), Color(0.25, 0.245, 0.265), 0, {"dust": 0.5, "scale": 2.4, "outline": 0.012})
	_skin_glass = AshKit.glass(0.62)
	_tall = _figure(false)
	_small = _figure(true)
	_small.visible = false
	_shape = CollisionShape3D.new()
	_shape.shape = FoeKit.capsule_shape(0.42, 2.3)
	_shape.position.y = 1.18
	add_child(_shape)
	_dust = FoeKit.motes(Color(0.66, 0.64, 0.64), 34, 0.9, 0.08, 1.3)
	_dust.position.y = 1.0
	_dust.emission_sphere_radius = 0.6
	add_child(_dust)


## The figure, as ordered or as altered: a long coat, two arms that hang from the shoulder; and, altered, hair.
func _figure(small: bool) -> Node3D:
	var n := Node3D.new()
	body.add_child(n)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var h: float = 0.70 if small else 1.0
	var add := func(m: Mesh, at: Vector3 = Vector3.ZERO) -> void:
		st.append_from(m, 0, Transform3D(Basis.IDENTITY, at))
	if small:
		add.call(CanyonKit.weathered(MeshKit.column([[0.0, 0.34, 0.32], [0.10, 0.36, 0.34], [0.55, 0.22, 0.19], [0.80, 0.145, 0.115], [0.98, 0.155, 0.12], [1.16, 0.185, 0.125], [1.27, 0.15, 0.10], [1.32, 0.055, 0.055], [1.42, 0.05, 0.05]], 18), 0.02, Vector3(5, 0, 0), 3.0))
		add.call(MeshKit.column([[1.38, 0.05, 0.06], [1.45, 0.105, 0.115], [1.56, 0.120, 0.130], [1.66, 0.09, 0.10], [1.70, 0.02, 0.02]], 14))
		for k in 13:                                 # a great deal of hair
			var a: float = PI + (k - 6) * 0.42
			var o := Vector3(sin(a), 0, cos(a))
			add.call(MeshKit.tube(MeshKit.bezier(Vector3(0, 1.62, 0) + o * 0.05, Vector3(0, 1.66, 0) + o * 0.24, Vector3(0, 1.20, 0) + o * 0.34, Vector3(0, 0.84 + 0.10 * sin(k * 2.0), 0) + o * (0.30 + 0.05 * sin(k * 3.0)), 7), MeshKit.taper(8, Vector2(0.035, 0.035), Vector2(0.085, 0.060), 0.45), 6))
	else:
		add.call(CanyonKit.weathered(MeshKit.column([[0.0, 0.56, 0.46], [0.12, 0.58, 0.48], [0.9, 0.38, 0.31], [1.45, 0.27, 0.21], [1.80, 0.34, 0.22], [2.02, 0.31, 0.19], [2.12, 0.12, 0.11], [2.20, 0.09, 0.09]], 20), 0.035, Vector3.ZERO, 3.0))
		add.call(MeshKit.column([[2.16, 0.08, 0.09], [2.26, 0.13, 0.145], [2.42, 0.145, 0.165], [2.55, 0.11, 0.12], [2.61, 0.03, 0.03]], 14))
		for k2 in 6:
			var a2: float = TAU * k2 / 6.0 + 0.3
			var o2 := Vector3(cos(a2), 0, sin(a2))
			add.call(MeshKit.tube(PackedVector3Array([o2 * 0.11 + Vector3(0, 2.52, 0), o2 * 0.16 + Vector3(0, 2.68, 0), o2 * 0.19 + Vector3(0, 2.82 + 0.10 * (k2 % 2), 0)]), [0.032, 0.022, 0.004], 5))
	st.index()
	var mi := WorldProps.part(n, st.commit(), _skin_ash)
	mi.name = "Trunk"
	var i: int = 1 if small else 0
	for sx: float in [-1.0, 1.0]:
		var sh := Node3D.new()
		sh.position = Vector3(sx * (0.175 if small else 0.34), 1.22 if small else 1.94, 0)
		n.add_child(sh)
		WorldProps.part(sh, WorldProps.ball(), _skin_ash, Vector3(-sx * 0.02, 0.0, 0), Vector3(0.085, 0.08, 0.08) if small else Vector3(0.165, 0.15, 0.155))
		var l: float = 0.52 if small else 1.0
		WorldProps.part(sh, MeshKit.tube(PackedVector3Array([Vector3.ZERO, Vector3(sx * 0.07 * h, -l * 0.45, 0.02), Vector3(sx * 0.05 * h, -l * 0.86, 0.08), Vector3(sx * 0.04 * h, -l, 0.13)]), [0.062 if small else 0.115, 0.048 if small else 0.085, 0.036 if small else 0.062, 0.018], 9), _skin_ash)
		for k3 in 4:                                 # long fingers
			WorldProps.part(sh, MeshKit.tube(PackedVector3Array([Vector3(sx * 0.04 * h + (k3 - 1.5) * 0.030 * h, -l * 0.97, 0.12), Vector3(sx * 0.04 * h + (k3 - 1.5) * 0.042 * h, -l * 1.10, 0.17), Vector3(sx * 0.04 * h + (k3 - 1.5) * 0.045 * h, -l * 1.20, 0.17)]), [0.018 * h, 0.014 * h, 0.004], 5), _skin_ash)
		if sx > 0.0:
			_arm_r[i] = sh
		else:
			_arm_l[i] = sh
	return n


func _wear(m: ShaderMaterial) -> void:
	for f: Node3D in [_tall, _small]:
		for c in f.find_children("*", "MeshInstance3D", true, false):
			(c as MeshInstance3D).material_override = m


func _ready() -> void:
	super()
	_dust.emitting = true


func _shine() -> void:
	pass


# ---------------------------------------------------------------- fire, and what comes after

func on_flare(at: Vector3) -> void:
	if dying or glassy or state in ["still", "sunk", "broken"]:
		return
	var d: Vector3 = at - (global_position + Vector3(0, 1.0, 0))
	if d.length() > 4.7:
		return
	glassy = true
	_knocks = 0
	velocity = Vector3.ZERO
	_wear(_skin_glass)
	_dust.emitting = false
	_skin_glass.set_shader_parameter("heat", 1.0)
	_skin_glass.set_shader_parameter("cracked", 0.0)
	create_tween().tween_method(func(h: float) -> void: _skin_glass.set_shader_parameter("heat", h), 1.0, 0.0, 1.6)
	Sfx.play("ring", -6.0, 0.8)
	Sfx.play("flare", -8.0, 0.7)
	go("glass")
	_say("glass", "Flick: \"It's WINDOWS! He's WINDOWS! Hit him! Hit him with the coming-down one!\"")


func _say(id: String, t: String) -> void:
	if not _told.has(id):
		_told.append(id)
		GameState.show_message(t)


func armour(_from: Node3D, dmg: int) -> int:
	if not glassy:
		_say("smoke", "The sword goes in at one side and comes out at the other, and the hole it made runs shut.\n\nFlick: \"It's only ASH. You can't cut ash. You know what you CAN do to it, though.\"")
		return 0
	_knocks += dmg if dmg >= 2 else 1
	_skin_glass.set_shader_parameter("cracked", minf(1.0, 0.34 * _knocks))
	return 1 if dmg >= 2 or _knocks >= 4 else 0


func turned(_from: Node3D) -> void:
	if glassy:
		Sfx.play("ring", -10.0, 1.7 + 0.15 * _knocks)
	else:
		puff(global_position + Vector3(0, 1.3, 0), Color(0.55, 0.54, 0.55), 10, 1.4)
		Sfx.play("rustle", -7.0, 0.7)


func felt(_from: Node3D, _dmg: int) -> void:
	Sfx.play("shatter", -2.0, 0.8)
	for k in 3:
		puff(global_position + Vector3(0, 0.5 + 0.7 * k, 0), Color(0.74, 0.90, 0.86), 22, 4.0, 0.11)
	glassy = false
	turn_ += 1
	_wear(_skin_ash)
	body.visible = false
	if hp > 0:
		go("broken")


func die() -> void:
	dying = true
	_dead_t = 0.0
	remove_from_group("enemy")
	remove_from_group("flare_target")
	collision_layer = 0
	music_cue = ""
	drop(global_position)
	finished.emit()


func die_pose(_k: float) -> void:
	body.visible = false


# ---------------------------------------------------------------- what it does

func think(delta: float, ember: EmberPlayer, to: Vector3, dist: float) -> void:
	var off: Vector3 = ember.global_position - centre
	var inside: bool = Vector2(off.x, off.z).length() < room + 2.4 and absf(off.y) < 4.0
	match state:
		"idle":
			stand(delta)
			if inside and dist < notice:
				go("wake")
				GameState.show_message("On a stand at the far end of the hall there is a figure, seven feet high, under a sheet of dust. There is a label on its wrist.\n\nNOT COLLECTED.\n\nIt turns its head.")
		"wake":
			stand(delta)
			if st > 0.9:
				go("walk")
		"walk":
			var quick: float = [2.0, 2.5, 3.9][mini(turn_, 2)]
			if not inside:
				walk_home(1.8, delta)
			else:
				turn(to, 3.6 if turn_ < 2 else 6.0, delta)
				walk(to if dist > REACH * 0.7 else Vector3.ZERO, quick, delta, 9.0)
				if dist < REACH * (1.0 if turn_ < 2 else 0.72) and in_front(to, 0.75):
					go("raise")
				elif turn_ == 1 and st > 4.2 and dist > 3.2:
					go("sunk")
					Sfx.play("wisp", -8.0, 0.5)
		"raise":
			turn(to, 1.6, delta)
			stand(delta)
			_hit_her = false
			if st > (COME if turn_ < 2 else 0.52):
				go("strike")
				Sfx.play("swing", -6.0, 0.55)
		"strike":
			walk(global_basis.z, 3.4 if st < 0.18 else 0.0, delta, 30.0)
			if not _hit_her and st < 0.24 and dist < REACH + 0.35 and in_front(to, 0.45):
				if strike(ember, global_position) != "":
					_hit_her = true
			if st > 0.95:
				go("walk")
		"glass":
			velocity.x = 0.0
			velocity.z = 0.0
			if st > SOFT - 1.1:
				_skin_glass.set_shader_parameter("clear_", 0.62 + 0.3 * absf(sin(st * 11.0)))
			if st > SOFT:
				glassy = false
				_skin_glass.set_shader_parameter("clear_", 0.62)
				_wear(_skin_ash)
				_dust.emitting = true
				puff(global_position + Vector3(0, 1.2, 0), Color(0.62, 0.60, 0.60), 26, 2.2)
				Sfx.play("rustle", -5.0, 0.6)
				go("walk")
		"sunk":                                      # in at the floor here, and out of it behind her
			velocity.x = 0.0
			velocity.z = 0.0
			_down = move_toward(_down, 1.0, delta * 2.0)
			if st > 1.7:
				var back: Vector3 = ember.global_position - ember.global_basis.z * 2.6
				back = _within(back)
				global_position = Vector3(back.x, centre.y + 0.05, back.z)
				reset_physics_interpolation()
				rotation.y = atan2(ember.global_position.x - back.x, ember.global_position.z - back.z)
				puff(global_position + Vector3(0, 0.2, 0), Color(0.55, 0.54, 0.55), 24, 2.4)
				go("rise")
		"rise":
			velocity.x = 0.0
			velocity.z = 0.0
			_down = move_toward(_down, 0.0, delta * 1.6)
			if _down <= 0.0:
				go("raise" if dist < REACH else "walk")
		"broken":
			velocity.x = 0.0
			velocity.z = 0.0
			if st > 2.0 and not body.visible:
				if turn_ == 1:
					_say("two", "The pieces go grey, and soft, and begin to run together across the floor.\n---\nFlick: \"It's just going to do it AGAIN.\"")
				else:
					_tall.visible = false
					_small.visible = true
					_shape.shape = FoeKit.capsule_shape(0.32, 1.6)
					_shape.position.y = 0.82
					_say("three", "The ash runs together a third time. It does not go up as far as it did.\n---\nIt stops at about your height. It puts up a hand, carefully, and feels where its hair is.\n---\nFlick: \"That's not funny. That isn't FUNNY.\"")
				var at: Vector3 = _within(centre + (centre - ember.global_position).normalized() * 3.6)
				global_position = Vector3(at.x, centre.y + 0.05, at.z)
				reset_physics_interpolation()
				body.visible = true
				_down = 1.0
				_dust.emitting = true
				go("rise")
	if state in ["sunk", "rise", "broken"]:
		return                                       # (there is nothing of it for the floor to hold up)
	fall(delta)


func _within(p: Vector3) -> Vector3:
	var o := Vector2(p.x - centre.x, p.z - centre.z)
	if o.length() > room:
		o = o.normalized() * room
	return Vector3(centre.x + o.x, p.y, centre.z + o.y)


func pose(delta: float) -> void:
	body.position.y = -2.9 * _down
	_shape.disabled = _down > 0.6 or state == "broken"
	var i: int = 1 if _small.visible else 0
	var n: Node3D = _small if i == 1 else _tall
	var lift := 0.0
	var lean := 0.0
	match state:
		"walk":
			lift = 0.16 * sin(t * 2.6)
			lean = 0.06
		"raise":
			var f: float = smoothstep(0.0, 1.0, clampf(st / (COME if turn_ < 2 else 0.52), 0.0, 1.0))
			lift = -2.5 * f
			lean = -0.16 * f
		"strike":
			lift = lerpf(-2.5, 0.75, smoothstep(0.0, 0.16, st)) if st < 0.5 else lerpf(0.75, 0.0, smoothstep(0.5, 0.95, st))
			lean = 0.34 * smoothstep(0.0, 0.16, st) * (1.0 - smoothstep(0.55, 0.95, st))
		"glass":
			return
	n.rotation.x = near_to(n.rotation.x, lean, 14.0, delta)
	n.rotation.z = 0.025 * sin(t * 1.7) if state == "walk" else 0.0
	_arm_r[i].rotation.x = near_to(_arm_r[i].rotation.x, lift, 22.0, delta)
	_arm_l[i].rotation.x = near_to(_arm_l[i].rotation.x, -lift * 0.5 if state == "walk" else (lift * 0.35 if state == "raise" else 0.0), 12.0, delta)
