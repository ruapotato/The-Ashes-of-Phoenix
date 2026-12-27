class_name HollowKing
extends CharacterBody3D
## THE HOLLOW KING. Every time she burned a little was left over, and it woke, and this is it. He does not want the
## world. He wants to be the one who gets up.
##
##   1  ON HIS FEET. He is ash: a blade goes through him. Fire bakes him hard, and what is hard can be struck. He sweeps
##      an arm (shield, or out of reach), and beats the floor (jump the ring).
##   2  THE COLD COMES UP. Grey drift covers the floor and he hangs over it, out of reach, dropping pieces of the roof.
##      The dark breathes out in three places. She rides it up, beats her wings, and cuts him down out of the air.
##   3  HE TAKES HOLD. His hand comes down where she is standing. If she is not there any more, but something she has left
##      is, he will not let go of it: he sits down behind a ring of twigs and holds it. Ash goes through twigs.
##   4  (last) THERE IS NOTHING MORE TO HIT. He comes after her with both hands out, putting out the lights. What she has
##      left behind, here, over the years, is lying round the floor; her breath will get it up, and it will go to him.
##      Three of them holding on to him are enough. He stops. The rest is not a fight.
## Dying puts her back at the edge of the floor, at the part she had got to.

signal phase_began(n: int)
signal quiet_now                    # there is nothing left to do but let him in

const MAX_HP := 18
const FLOORS: Array[int] = [12, 6, 0]
const EACH := 3
const ARENA := 12.4
const HIGH := 7.6
const CAGE := 2.7
const BIG := 1.28

var hp: int = MAX_HP
var music_cue := "boss"
var phase := 0
var state := "seat"
var home := Vector3.ZERO
var kit: HollowKit
var body: HollowKingBody
var lamps: Array[FireTarget] = []    # for the last part: lit things he puts out
var holders := 0
var bakes := 0                       # for tests
var falls := 0
var holds := 0
var snuffed := 0
var _t := 0.0
var _timer := 0.0
var _hurt := 0.0
var _heat := 0.0
var _crust := 0.0
var _dealt := 0
var _next := 0
var _hit := false
var _hints: Dictionary = {}
var _bump := 0
var _orbit := 0.0
var _spot := Vector3.ZERO
var _locked := false
var _held: Node3D = null
var _ring_r := -1.0
var _clod_t := 0.0
var _clods: Array = []
var _goal_lamp: FireTarget
var _chill := 0.0
var _misses := 0
var _heard: EmberPlayer
var _shape: CollisionShape3D
var _ring: MeshInstance3D
var _mark: MeshInstance3D
var _hand_mark: Node3D
var _cage: StaticBody3D
var _cage_up := 0.0
var _dust: CPUParticles3D
var _shed: CPUParticles3D
var _light: OmniLight3D


func _init(p_kit: HollowKit = null) -> void:
	kit = p_kit
	add_to_group("enemy")
	collision_mask = 1
	body = HollowKingBody.new()
	body.scale = Vector3.ONE * BIG
	add_child(body)
	_shape = CollisionShape3D.new()
	var cap := CylinderShape3D.new()      # (upright sides: a round foot would wedge itself under her)
	cap.radius = 0.55
	cap.height = 3.4
	_shape.shape = cap
	_shape.position.y = 1.7
	add_child(_shape)
	_light = OmniLight3D.new()
	_light.light_color = Color(0.66, 0.76, 1.0)
	_light.light_energy = 1.4
	_light.omni_range = 7.0
	_light.position = Vector3(0, 3.0, 1.8)
	add_child(_light)
	_dust = FoeKit.motes(Color(0.62, 0.62, 0.68), 70, 5.0, 0.34, 1.1)
	_dust.one_shot = true
	_dust.explosiveness = 0.9
	_dust.emission_sphere_radius = 1.0
	add_child(_dust)
	_shed = FoeKit.motes(Color(0.60, 0.61, 0.67, 0.7), 40, 0.5, 0.12, 2.4)
	_shed.position.y = 1.6
	_shed.emission_sphere_radius = 0.9
	_shed.ready.connect(func() -> void: _shed.emitting = true)
	add_child(_shed)
	_ring = MeshInstance3D.new()
	_ring.mesh = MeshKit.ring(1.0, 1.0, Vector2(0.10, 0.30), 56)
	_ring.material_override = HollowKit.ash_mat("wave", 4.0, 0.0, Color(0.80, 0.82, 0.90), Color(0.35, 0.37, 0.44))
	_ring.top_level = true
	_ring.visible = false
	add_child(_ring)
	_mark = FoeKit.blot(Color(0.55, 0.68, 1.0, 0.45))
	_mark.visible = false
	add_child(_mark)
	# the shadow of a hand, on the floor
	_hand_mark = Node3D.new()
	_hand_mark.top_level = true
	_hand_mark.visible = false
	add_child(_hand_mark)
	var pale_ := FoeKit.blot(Color(0.62, 0.74, 1.0, 0.55))      # (dark on a dark floor would not be seen)
	pale_.top_level = false
	pale_.position = Vector3(0, -0.02, 0.45)
	pale_.scale = Vector3(2.0, 1.0, 2.2)
	_hand_mark.add_child(pale_)
	var dark: StandardMaterial3D = FoeKit.blot(Color(0.01, 0.01, 0.03, 0.95)).material_override
	for e: Array in [[Vector3(0, 0, -0.1), Vector3(0.62, 1, 0.80), 0.0], [Vector3(-0.52, 0, 0.95), Vector3(0.17, 1, 0.66), -0.30], [Vector3(-0.18, 0, 1.18), Vector3(0.17, 1, 0.80), -0.08], [Vector3(0.18, 0, 1.18), Vector3(0.17, 1, 0.80), 0.08], [Vector3(0.52, 0, 0.98), Vector3(0.16, 1, 0.66), 0.30], [Vector3(-0.86, 0, 0.05), Vector3(0.17, 1, 0.55), -1.0]]:
		var q := MeshInstance3D.new()
		var pl := QuadMesh.new()
		pl.size = Vector2(2, 2)
		pl.orientation = PlaneMesh.FACE_Y
		q.mesh = pl
		q.material_override = dark
		q.position = e[0]
		q.scale = e[1]
		q.rotation.y = e[2]
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_hand_mark.add_child(q)
	# the ring of twigs
	_cage = StaticBody3D.new()
	_cage.collision_layer = 0
	_cage.collision_mask = 0
	_cage.top_level = true
	add_child(_cage)
	var twig := Mats.toon(Color(0.06, 0.05, 0.055), {"color2": Color(0.24, 0.18, 0.17), "gradient": 1.0, "outline": 0.012, "grain": 0.5, "grain_scale": 6.0})
	var list: Array = []
	for i in 24:
		var a: float = TAU * i / 24.0
		var o := Vector3(cos(a), 0, sin(a))
		var tall: float = 3.0 + 1.1 * absf(sin(i * 2.3))
		list.append([MeshKit.tube(PackedVector3Array([o * CAGE - Vector3(0, 0.3, 0), o * (CAGE + 0.16 * sin(i * 1.9)) + Vector3(0.06 * sin(i), tall * 0.4, 0), o * (CAGE - 0.1) + Vector3(0, tall * 0.75, 0.05 * cos(i)), o * (CAGE - 0.45) + Vector3(0, tall, 0)]), [0.11, 0.08, 0.055, 0.008], 6), Transform3D.IDENTITY])
	for y: float in [0.7, 1.9]:
		list.append([MeshKit.ring(CAGE, CAGE, Vector2(0.05, 0.05), 44, 5), Transform3D(Basis(Vector3.RIGHT, 0.04), Vector3(0, y, 0))])
	WorldProps.part(_cage, BurntKeepKit.bunch(list), twig)
	for i in 20:
		var a: float = TAU * i / 20.0
		WorldProps.collider(_cage, Vector3(0.16, 3.8, 0.95), Vector3(cos(a) * CAGE, 1.9, sin(a) * CAGE), Vector3(0, -a, 0))
	_cage.visible = false


func _ready() -> void:
	body.pose("seat")
	for i in 30:
		body.tick(0.1)


# ====================================================================== phases

## Begins (or, after a defeat, begins again) at a part of the fight.
func begin(n: int) -> void:
	phase = n
	hp = [MAX_HP, FLOORS[0], FLOORS[1], 9][n - 1]
	music_cue = "last" if n == 4 else "boss"
	_clear()
	collision_layer = 1
	global_position = home + Vector3(0, 0.02, -3.0)
	rotation = Vector3.ZERO
	match n:
		1, 3:
			_go("stand", 2.2)
		2:
			_go("rise", 2.4)
		4:
			_go("listen", 2.6)
			body.param("warm", 0.8)
	phase_began.emit(n)


func _clear() -> void:
	_heat = 0.0
	_crust = 0.0
	_dealt = 0
	_next = 0
	_ring_r = -1.0
	_ring.visible = false
	_mark.visible = false
	_hand_mark.visible = false
	_locked = false
	_held = null
	holders = 0
	_goal_lamp = null
	_misses = 0
	_set_cage(false)
	velocity = Vector3.ZERO
	for c: Array in _clods:
		for n: Variant in [c[0], c[1]]:
			if is_instance_valid(n):
				(n as Node).queue_free()
	_clods.clear()


## Nobody to fight: he goes back and sits down by his coal.
func rest() -> void:
	_clear()
	phase = 0
	state = "seat"
	music_cue = ""
	global_position = home + Vector3(0, 0.02, -2.2)
	rotation = Vector3.ZERO
	body.param("crust", 0.0)


func _go(s: String, t: float) -> void:
	state = s
	_timer = t


func open_() -> bool:
	return state == "baked" or state == "fallen" or (state == "hold" and _held != null)


func _puff(at: Vector3, k: float) -> void:
	_dust.global_position = at
	_dust.scale_amount_max = 1.2 * k + 0.4
	_dust.restart()


func _say(id: String, text: String) -> void:
	if not _hints.has(id):
		_hints[id] = true
		kit.tell(text)


func take_hit(from: Node3D, dmg: int) -> void:
	if state in ["seat", "over", "still"] or phase == 0:
		return
	if from is Raised:
		if phase == 4:
			_held_by(from as Raised)
		return
	var ember := from as EmberPlayer
	var blade: bool = ember != null and (ember._attack >= 0.0 or ember.jump_attack != 0)
	if phase == 4:
		if blade and _hurt <= 0.0:
			_hurt = 0.5
			_puff(global_position + Vector3(0, 1.8, 0), 0.6)
			Sfx.play("rustle", -4.0, 0.7)
			_say("no", "Your sword goes right through him, and he does not even look at it.\n---\nFlick: \"Ember, stop. He isn't fighting you. Look at his hands.\"")
		return
	if _hurt > 0.0:
		return
	if state == "hover" or state == "drop":
		# anything that reaches him up there will bring him down
		_hurt = 0.3
		_fall()
		return
	if state in ["rise", "listen"]:
		return
	if not open_():
		_hurt = 0.2
		if not blade and phase == 1:
			_heat += float(dmg)
			body.param("hit", 0.7)
			Sfx.play("flame", -7.0, 0.8)
			if _heat >= 2.7:
				_bake()
			else:
				_say("fire", "The ash is hard and shiny where your fire touched him.\n---\nFlick: \"It works! Do that again!\"")
			return
		_puff(global_position + Vector3(0, 1.9, 0), 0.5)
		Sfx.play("rustle", -5.0, 0.8)
		_bump += 1
		if _bump >= 2:
			_say("ash", "Your sword goes right through him, and the cut closes again.\n---\nFlick: \"He's made of ash, so you can't cut him! But what if the ash gets really hot? Then it gets hard, like glass!\"" if phase == 1 else "The cut closes again behind your sword.")
		return
	_hurt = 0.24
	var least: int = FLOORS[phase - 1]
	var was: int = hp
	hp = maxi(hp - (dmg if blade else 1), maxi(least, hp - maxi(0, EACH - _dealt)))
	_dealt += was - hp
	body.param("hit", 1.0)
	Sfx.play("hit", -2.0, 0.6)
	Sfx.play("shatter", -10.0, 0.7)
	_puff(global_position + Vector3(0, 1.8, 0), 0.8)
	if hp <= least or _dealt >= EACH:
		_timer = minf(_timer, 0.35)


func _bake() -> void:
	bakes += 1
	_heat = 0.0
	_dealt = 0
	_mark.visible = false
	_go("baked", 5.2)
	Sfx.play("stone", -2.0, 1.3)
	Sfx.play("flare", -6.0, 0.6)
	_say("baked", "He stops moving. He has turned hard all over, and you can hear him crack.\n---\nFlick: \"Now! Hit him now!\"")


func _fall() -> void:
	falls += 1
	_dealt = 0
	_go("tumble", 3.0)
	velocity = Vector3(0, -2.0, 0)
	Sfx.play("shatter", -1.0, 0.5)
	_puff(global_position + Vector3(0, 1.8, 0), 1.4)


func _on_egg(what: String) -> void:
	if what != "hatched" or phase != 3 or not state in ["reach_up", "grab"]:
		return
	# he shuts his hand on what she has left
	if HollowGirl.flat(kit._stood - _spot).length() < 2.4 and kit.leaving != null and is_instance_valid(kit.leaving):
		_held = kit.leaving
		_locked = true
		_spot = kit.leaving.global_position


func _held_by(r: Raised) -> void:
	if holders >= 3 or not r.is_in_group("raised"):
		return
	holders += 1
	r.remove_from_group("raised")
	r.queue_free()
	var girl := HollowKit.Leaving.new(Callable())
	girl.it.queue_free()
	girl.remove_from_group("leaving")
	add_child(girl)
	var a: float = [2.5, -2.5, PI][holders - 1]
	girl.position = Vector3(sin(a) * 0.95, 0, cos(a) * 0.95)
	girl.rotation.y = a + PI
	girl.set_meta("holder", true)
	Sfx.play("wisp", -2.0, 0.6)
	_puff(global_position + Vector3(0, 1.0, 0), 0.6)
	match holders:
		1:
			_say("one", "She walks up to him, puts her arms around him, and holds him. He looks down at her.")
		2:
			_say("two", "He is getting slower.")
		3:
			_still()


func _still() -> void:
	_go("still", 9e9)
	_mark.visible = false
	hp = 1
	Sfx.play("stone", -4.0, 0.4)
	quiet_now.emit()


# ====================================================================== the fight

func _physics_process(delta: float) -> void:
	_t += delta
	var ember := get_tree().get_first_node_in_group("player") as EmberPlayer
	if ember != null and _heard != ember:
		_heard = ember
		ember.egg_moved.connect(func(w: String) -> void: _on_egg.call_deferred(w))
	_hurt = maxf(0.0, _hurt - delta)
	if _hurt <= 0.08:
		body.param("hit", 0.0)
	if phase == 0 or state == "over":
		body.pose("seat" if phase == 0 else "still")
		body.pace = 0.0
		body.tick(delta, 3.0)
		return
	if ember == null or GameState.message_text != "":
		body.tick(delta)
		return
	_timer -= delta
	var to: Vector3 = HollowGirl.flat(ember.global_position - global_position)
	var go := Vector3.ZERO
	var up := -9.0
	var rate := 7.0
	_heat = maxf(0.0, _heat - delta * 0.06)
	match state:
		# ---------------- one, and between things
		"stand":
			body.pose("stand")
			_turn(to, 3.0, delta)
			if to.length() > 2.8:
				go = to.normalized() * (1.9 if phase == 1 else 2.4)
			if _timer <= 0.0:
				_choose(to)
		"sweep_up":
			body.pose("sweep_up")
			_turn(to, 3.2, delta)
			_show_mark(global_position + global_basis.z * 1.3, 3.6, 1.0 - _timer / 0.95)
			if _timer <= 0.0:
				_hit = false
				Sfx.play("swing", 0.0, 0.32)
				_go("sweep", 0.8)
		"sweep":
			body.pose("sweep")
			rate = 16.0
			if not _hit and _timer < 0.66 and _timer > 0.30:
				if to.length() < 4.4 and global_basis.z.dot(to.normalized()) > -0.05 and ember.global_position.y < global_position.y + 1.7:
					_hit = true
					ember.hurt(1, global_position)
			if _timer <= 0.0:
				_mark.visible = false
				_go("stand", 1.5)
		"slam_up":
			body.pose("slam_up")
			_turn(to, 2.0, delta)
			if _timer <= 0.0:
				_go("slam", 1.1)
				_ring_r = 1.2
				Sfx.play("stone", 1.0, 0.45)
				_puff(global_position + global_basis.z * 1.6 + Vector3(0, 0.3, 0), 1.6)
				GameState.rumble(0.4, 0.6, 0.35)
		"slam":
			body.pose("slam")
			rate = 18.0
			if _timer < 0.3 and phase == 1 and _next % 4 == 0 and _ring_r < 0.0:
				_ring_r = 1.2
			if _timer <= 0.0:
				_go("stand", 1.3)
		"baked":
			body.pose("baked")
			rate = 3.0
			if _timer < 1.2:
				body.position = Vector3(sin(_t * 70.0), 0, cos(_t * 57.0)) * 0.03
			if _timer <= 0.0:
				body.position = Vector3.ZERO
				_after(ember, to, "stand")
		# ---------------- two
		"rise":
			body.pose("slam_up" if _timer > 1.4 else "hover")
			up = 0.0 if _timer > 1.4 else 4.2
			if _timer <= 0.0 or global_position.y > home.y + HIGH:
				_orbit = atan2(global_position.z - home.z, global_position.x - home.x)
				_go("hover", 3.0)
		"hover":
			body.pose("hover")
			_orbit += delta * 0.30
			var goal := home + Vector3(cos(_orbit) * 4.0, HIGH + sin(_t * 0.9) * 0.4, sin(_orbit) * 4.0)
			var d: Vector3 = goal - global_position
			go = HollowGirl.flat(d).limit_length(2.2)
			up = clampf(d.y * 2.0, -3.0, 3.0)
			_turn(to, 2.0, delta)
			if to.length() < 1.3 and ember.is_on_floor() and ember.global_position.y > global_position.y + 2.4:
				_fall()              # (she has come down on his head)
				return
			if _timer <= 0.0:
				_go("drop", 0.9)
		"drop":
			body.pose("drop")
			up = 0.0
			_turn(to, 3.0, delta)
			if _timer <= 0.0:
				_next += 1
				_clod(ember.global_position)
				if _next % 3 == 0:
					for k in 3:
						var a: float = _t + k * 2.09
						_clod(home + Vector3(cos(a), 0, sin(a)) * 7.0)
				_go("hover", 2.3)
		"tumble":
			body.pose("fallen")
			up = velocity.y - 24.0 * delta
			if is_on_floor() or _timer <= 0.0:
				_go("fallen", 5.4)
				Sfx.play("stone", 2.0, 0.4)
				_puff(global_position + Vector3(0, 0.4, 0), 2.0)
				GameState.rumble(0.5, 0.8, 0.4)
				_say("fell", "Flick: \"He's coming down! Get him, get him!\"")
		"fallen":
			body.pose("fallen")
			if _timer <= 0.0:
				_after(ember, to, "rise")
		# ---------------- three
		"reach_up":
			body.pose("reach_up")
			if not _locked:
				_spot = ember.global_position
				_spot.y = home.y
				if _timer < 0.55:
					_locked = true
			_turn(_spot - global_position, 5.0, delta)
			_hand_mark.visible = true
			_hand_mark.global_position = _spot + Vector3(0, 0.06, 0)
			_hand_mark.rotation.y = rotation.y + PI
			_hand_mark.scale = Vector3.ONE * lerpf(0.35, 1.0, clampf(1.0 - _timer / 1.5, 0.0, 1.0))
			if _timer <= 0.0:
				_go("grab", 0.7)
				_hit = false
				Sfx.play("swing", 1.0, 0.26)
		"grab":
			body.pose("grab")
			rate = 16.0
			var d: Vector3 = HollowGirl.flat(_spot - global_position)
			go = d.normalized() * minf(d.length() * 5.0, 16.0) if d.length() > 1.9 else Vector3.ZERO
			if _timer < 0.42 and not _hit:
				_hit = true
				_hand_mark.visible = false
				_puff(_spot + Vector3(0, 0.6, 0), 0.9)
				if _held != null and is_instance_valid(_held):
					pass
				elif HollowGirl.flat(ember.global_position - _spot).length() < 1.45 and ember.global_position.y < home.y + 1.8:
					ember.hurt(1, global_position)
				else:
					_misses += 1
					if _misses == 2:
						_say("miss", "He opens his hand and looks into it. There is nobody there.\n---\nFlick: \"He just wants to hold on to you. You could leave one of you for him, as ash.\"")
			if _timer <= 0.0:
				if _held != null and is_instance_valid(_held):
					_take_hold()
				else:
					_held = null
					_locked = false
					_go("stand", 1.4)
		"hold":
			body.pose("hold")
			if _held == null or not is_instance_valid(_held):
				_held = null
				_timer = 0.0
			if _timer <= 0.0:
				_set_cage(false)
				if _held is HollowKit.Leaving and is_instance_valid(_held):
					(_held as HollowKit.Leaving).go(global_position + Vector3(0, 1.5, 0), true)
					kit.leaving = null
				_held = null
				_locked = false
				_after(ember, to, "stand")
		# ---------------- four
		"listen":
			body.pose("stand")
			_turn(to, 2.0, delta)
			if _timer <= 0.0:
				_go("want", 5.0)
		"want":
			body.pose("want")
			_turn(to, 2.6, delta)
			_chill -= delta
			go = global_basis.z * [2.7, 2.1, 1.4, 0.0][mini(holders, 3)]
			if to.length() < 1.5 and absf(ember.global_position.y - global_position.y) < 2.2 and _chill <= 0.0 and ember._ash <= 0.0:
				_chill = 2.6
				ember.hurt(1, global_position)
				_say("cold", "He takes hold of your arm. His hand is so cold that it burns.\n\nHe lets go at once, and looks at his hand.")
				_go("sorry", 1.7)
			elif _timer <= 0.0:
				_goal_lamp = _lit_lamp()
				_go("to_lamp" if _goal_lamp != null else "want", 5.0)
		"sorry":
			body.pose("hold")
			go = -to.normalized() * 0.8
			if _timer <= 0.0:
				_go("want", 5.0)
		"to_lamp":
			body.pose("stand")
			if _goal_lamp == null or not _goal_lamp.lit:
				_go("want", 4.0)
			else:
				var d: Vector3 = HollowGirl.flat(_goal_lamp.global_position - global_position)
				_turn(d, 4.0, delta)
				go = d.normalized() * [3.6, 2.8, 1.9, 0.0][mini(holders, 3)] if d.length() > 1.9 else Vector3.ZERO
				if d.length() <= 1.95 or _timer <= 0.0:
					_go("snuff", 1.5)
		"snuff":
			body.pose("snuff")
			if _timer <= 0.0:
				if _goal_lamp != null and _goal_lamp.lit and HollowGirl.flat(_goal_lamp.global_position - global_position).length() < 2.6:
					put_out(_goal_lamp)
					snuffed += 1
				_go("want", 7.5)
		"still":
			body.pose("still")
			rate = 1.6
	var o: Vector3 = HollowGirl.flat(global_position + go * 0.08 - home)
	if o.length() > ARENA and go.dot(o) > 0.0:
		go -= o.normalized() * go.dot(o.normalized())
	velocity = Vector3(move_toward(velocity.x, go.x, 26.0 * delta), up, move_toward(velocity.z, go.z, 26.0 * delta))
	if state != "still":
		move_and_slide()
	body.pace = lerpf(body.pace, minf(HollowGirl.flat(velocity).length() / 3.0, 1.6), 1.0 - exp(-5.0 * delta))
	body.tick(delta, rate)
	_crust = move_toward(_crust, 1.0 if state == "baked" else clampf(_heat / 3.0, 0.0, 0.7), delta * (5.0 if state == "baked" else 1.4))
	body.param("crust", _crust)
	_wave(ember, delta)
	_fall_clods(ember, delta)
	_move_cage(delta)


func _choose(to: Vector3) -> void:
	_next += 1
	if phase == 3:
		_locked = false
		_held = null
		if _next % 3 == 2:
			_go("slam_up", 1.0)
		else:
			_go("reach_up", 1.75)
		return
	if _next % 2 == 0 or to.length() > 5.0:
		_go("slam_up", 1.05)
	else:
		_go("sweep_up", 0.95)


## An opening is over. Is this part of it?
func _after(ember: EmberPlayer, to: Vector3, next: String) -> void:
	var spent: bool = hp <= FLOORS[phase - 1]
	if to.length() < 4.2:
		ember.velocity = (to.normalized() if to.length() > 0.2 else global_basis.z) * 8.0 + Vector3(0, 3.0, 0)
	_puff(global_position + Vector3(0, 1.4, 0), 1.6)
	Sfx.play("rustle", 0.0, 0.5)
	if spent:
		begin(phase + 1)
	else:
		_go(next, 2.0)


func _take_hold() -> void:
	holds += 1
	_dealt = 0
	var at: Vector3 = _held.global_position
	var d: Vector3 = HollowGirl.flat(at - global_position)
	if d.length() > 0.1:
		rotation.y = atan2(d.x, d.z)
	global_position = Vector3(at.x, home.y + 0.02, at.z) - global_basis.z * 0.95
	var o: Vector3 = HollowGirl.flat(global_position - home)
	if o.length() > ARENA - 1.0:
		global_position -= o.normalized() * (o.length() - ARENA + 1.0)
	velocity = Vector3.ZERO
	_go("hold", 9.0)
	_set_cage(true)
	_cage.global_position = Vector3(global_position.x, home.y - 4.4, global_position.z)
	Sfx.play("stone", -1.0, 0.7)
	_say("held", "He is holding her now. He sits down on the floor with her, and branches grow up around the two of them.\n---\nFlick: \"Look how careful he is with her.\"\n---\nFlick: \"But he's behind bars now. You could go through as ash.\"")


func _set_cage(on: bool) -> void:
	_cage_up = 1.0 if on else 0.0
	_cage.collision_layer = 4 if on else 0


func _move_cage(delta: float) -> void:
	_cage.global_position.y = move_toward(_cage.global_position.y, home.y if _cage_up > 0.0 else home.y - 4.6, delta * 12.0)
	_cage.visible = _cage.global_position.y > home.y - 4.3


func _turn(to: Vector3, rate: float, delta: float) -> void:
	if Vector2(to.x, to.z).length() > 0.1:
		rotation.y = rotate_toward(rotation.y, atan2(to.x, to.z), rate * delta)


func _show_mark(at: Vector3, rad: float, k: float) -> void:
	_mark.visible = true
	_mark.global_position = Vector3(at.x, home.y + 0.07, at.z)
	_mark.scale = Vector3.ONE * rad * lerpf(0.5, 1.0, clampf(k, 0.0, 1.0))


func _wave(ember: EmberPlayer, delta: float) -> void:
	if _ring_r < 0.0:
		return
	var before: float = _ring_r
	_ring_r += 8.2 * delta
	_ring.visible = true
	_ring.global_position = Vector3(global_position.x, home.y + 0.16, global_position.z)
	_ring.scale = Vector3(_ring_r, 1.0, _ring_r)
	var d: Vector3 = HollowGirl.flat(ember.global_position - _ring.global_position)
	if d.length() >= before and d.length() < _ring_r and ember.global_position.y < home.y + 0.45:
		ember.hurt(1, global_position)
	if _ring_r > 17.0:
		_ring_r = -1.0
		_ring.visible = false


## A piece of the roof, on its way to where she was.
func _clod(at: Vector3) -> void:
	var floor_y: float = home.y
	var m := FoeKit.blot(Color(0.03, 0.03, 0.06, 0.8))
	get_parent().add_child(m)
	m.global_position = Vector3(at.x, floor_y + 0.55, at.z)
	m.scale = Vector3.ONE * 0.3
	var b := MeshInstance3D.new()
	b.mesh = MeshKit.blob(_clods.size() % 6, 0.32, 1.4)
	b.material_override = HollowKit.ash_mat("clod", 3.0, 0.0)
	b.scale = Vector3.ONE * 0.75
	get_parent().add_child(b)
	b.global_position = Vector3(at.x, floor_y + 15.0, at.z)
	_clods.append([b, m, 1.35, at])
	Sfx.play("rustle", -6.0, 0.6)


func _fall_clods(ember: EmberPlayer, delta: float) -> void:
	for c: Array in _clods.duplicate():
		c[2] = float(c[2]) - delta
		var u: float = clampf(1.0 - float(c[2]) / 1.35, 0.0, 1.0)
		var b := c[0] as MeshInstance3D
		var at: Vector3 = c[3]
		b.global_position.y = home.y + 0.6 + 14.4 * (1.0 - u * u)
		b.rotation.x += delta * 4.0
		(c[1] as Node3D).scale = Vector3.ONE * lerpf(0.4, 1.7, u)
		if float(c[2]) <= 0.0:
			if HollowGirl.flat(ember.global_position - at).length() < 1.6 and ember.global_position.y < home.y + 3.0:
				ember.hurt(1, at)
			_puff(Vector3(at.x, home.y + 0.7, at.z), 1.1)
			Sfx.play("stone", -5.0, 0.8)
			b.queue_free()
			(c[1] as Node).queue_free()
			_clods.erase(c)


# ====================================================================== lamps

func _lit_lamp() -> FireTarget:
	var best: FireTarget = null
	var bd := 1e9
	for l in lamps:
		if l.lit and HollowGirl.flat(l.global_position - global_position).length() < bd:
			bd = HollowGirl.flat(l.global_position - global_position).length()
			best = l
	return best


static func put_out(l: FireTarget) -> void:
	l.lit = false
	l._flames.visible = false
	l._light.light_energy = 0.0
	Sfx.play("wisp", -4.0, 0.5)
