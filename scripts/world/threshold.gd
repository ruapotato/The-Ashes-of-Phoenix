class_name Threshold
extends Node3D
## Going in at the door of a dungeon: she turns to it, the doors swing and light comes out over the step, she
## walks in between them - and only then does the picture fade and the place change (main.goto).
##     Threshold.enter(self, "sanctum", {"at": sill, "way": Vector3(0, 0, -1), "leaves": [[leaf, 1.5], ...]})
## at       the middle of the doorway, on its floor (in the world)
## way      which way is in (level)
## leaves   [[Node3D, how far it turns about Y], ...]; none for a mouth that has no door
## shut     collision shapes that go when the doors open
## glow     the colour of the light inside; `power` how strong (0 = none)
## warm     [[ShaderMaterial, Color], ...]: their emission comes up to this as the doors open
## deep     how far in she walks; `stand` how far in front of the sill she starts from
## sounds   [[when, name, dB, pitch], ...] in place of the usual grinding
## While it plays she cannot be moved or hurt. If a message is up it waits for that to be read first; if she is
## riding, the doors open and the place changes without the walk. It cannot leave her stuck: whatever becomes of
## it, she is handed back when it goes (_exit_tree).

const OPEN := 1.15             # seconds the doors take
const GOES := 1.65             # when the fade begins (a mouth with no door: half a second sooner)
const PACE := 2.9

var target := ""
var _o: Dictionary = {}
var _ember: EmberPlayer
var _main: Node
var _at := Vector3.ZERO
var _way := Vector3.FORWARD
var _t := -1.0                 # since the doors began to move; -1 = waiting for a message to be read
var _waited := false
var _held := false             # she is ours
var _walks := false
var _placed := false           # she has reached the spot in front of the doors
var _gone := false             # goto has been asked for
var _refused := 0.0
var _from: Array[float] = []
var _lamp: OmniLight3D
var _spill: SpotLight3D
var _step := 0.0
var _said := 0


static func enter(area: Node3D, target_: String, o: Dictionary) -> Threshold:
	var tree: SceneTree = area.get_tree()
	var main_: Node = tree.get_first_node_in_group("main")
	var ember := tree.get_first_node_in_group("player") as EmberPlayer
	if main_ == null or ember == null or main_.get("_busy") == true or not tree.get_nodes_in_group("threshold").is_empty():
		return null
	var th := Threshold.new()
	th.target = target_
	th._o = o
	th._main = main_
	th._ember = ember
	th._at = o["at"]
	th._way = o["way"]
	th._way.y = 0.0
	th._way = th._way.normalized()
	th.add_to_group("threshold")
	area.add_child(th)
	return th


func _exit_tree() -> void:
	_hand_back()


func _hand_back() -> void:
	if _held and is_instance_valid(_ember):
		_ember.set_physics_process(true)
	_held = false


func _begin() -> void:
	_t = 0.0
	_held = true
	_ember.frozen = true
	_ember.velocity = Vector3.ZERO
	GameState.set_prompt("")
	_walks = not _ember.is_mounted()
	if _walks:
		_ember._end_moves()
		_ember.guarding = false
		_ember.set_physics_process(false)        # (she is walked from here: see _walk)
		_ember.model.visible = true
	for e: Array in _o.get("leaves", []):
		_from.append((e[0] as Node3D).rotation.y)
	for cs: CollisionShape3D in _o.get("shut", []):
		cs.set_deferred("disabled", true)
	for e: Array in _o.get("warm", []):
		var now: Variant = (e[0] as ShaderMaterial).get_shader_parameter("emission")
		if e.size() < 3:
			e.append(now if now is Color else Color.BLACK)
	var c: Color = _o.get("glow", Color(1.0, 0.66, 0.30))
	if float(_o.get("power", 1.0)) > 0.0:
		_lamp = OmniLight3D.new()
		_lamp.light_color = c
		_lamp.light_energy = 0.0
		_lamp.omni_range = 9.0
		add_child(_lamp)
		_lamp.global_position = _at + _way * 1.4 + Vector3(0, 2.2, 0)
		_spill = SpotLight3D.new()               # what falls out across the step
		_spill.light_color = c
		_spill.light_energy = 0.0
		_spill.spot_range = 15.0
		_spill.spot_angle = 38.0
		_spill.spot_attenuation = 0.7
		add_child(_spill)
		_spill.look_at_from_position(_at + _way * 1.9 + Vector3(0, 3.4, 0), _at - _way * 3.4, Vector3.UP)
		var dust: CPUParticles3D = FoeKit.motes(c.lerp(Color.WHITE, 0.3), 34, 1.7, 0.09, 1.5)
		dust.gravity = Vector3(0, 0.25, 0)
		dust.direction = -_way
		dust.spread = 32.0
		dust.emission_sphere_radius = 1.0
		add_child(dust)
		dust.global_position = _at + _way * 0.5 + Vector3(0, 1.3, 0)
		dust.emitting = true


func _physics_process(delta: float) -> void:
	if not is_instance_valid(_ember) or not is_instance_valid(_main):
		queue_free()
		return
	if _t < 0.0:
		if GameState.message_text != "":
			_waited = true
			return
		# (she may have walked away since: but only if there was something to read first)
		if _main.get("_busy") == true or _ember.frozen or (_waited and _ember.global_position.distance_to(_at) > 9.0):
			queue_free()             # she has gone somewhere else meanwhile
			return
		_begin()
	_t += delta
	var leaves: Array = _o.get("leaves", [])
	var goes: float = GOES if not leaves.is_empty() or _o.has("during") else GOES - 0.5
	var u: float = clampf(_t / OPEN, 0.0, 1.0)
	var swing: float = 1.0 - pow(1.0 - smoothstep(0.0, 1.0, u), 1.6)      # heavy: slow to start, and it comes to rest
	for i in leaves.size():
		(leaves[i][0] as Node3D).rotation.y = _from[i] + float(leaves[i][1]) * swing
	if _o.has("during"):
		(_o["during"] as Callable).call(swing)
	for e: Array in _o.get("warm", []):
		(e[0] as ShaderMaterial).set_shader_parameter("emission", (e[2] as Color).lerp(e[1] as Color, swing))
	if _lamp != null:
		var p: float = float(_o.get("power", 1.0)) * smoothstep(0.05, 0.9, _t)
		_lamp.light_energy = 4.5 * p
		_spill.light_energy = 9.0 * p
	var sounds: Array = _o.get("sounds", [[0.0, "block", -12.0, 0.5], [0.04, "stone", -3.0, 0.72], [0.55, "stone", -7.0, 0.9], [0.35, "flare", -14.0, 0.7]])
	for i in sounds.size():
		var s: Array = sounds[i]
		if _said & (1 << i) == 0 and _t >= float(s[0]):
			_said |= 1 << i
			Sfx.play(str(s[1]), float(s[2]), float(s[3]))
	if _walks:
		_walk(delta, goes)
	_look(delta)
	if _t >= goes and not _gone:
		_gone = true
		_main.call("goto", target)
	elif _gone and not _main.get("_busy") == true:
		# the way is not open after all: give her back where she stands
		_refused += delta
		if _refused > 0.1:
			_hand_back()
			_ember.frozen = false
			for i in leaves.size():
				(leaves[i][0] as Node3D).rotation.y = _from[i]
			for cs: CollisionShape3D in _o.get("shut", []):
				cs.set_deferred("disabled", false)
			queue_free()


## First to the middle, in front of the doors; then, as they part, in.
func _walk(delta: float, goes: float) -> void:
	var stand: Vector3 = _at - _way * float(_o.get("stand", 1.5))
	var goal: Vector3 = stand
	var to: Vector3 = goal - _ember.global_position
	to.y = 0.0
	if to.length() < 0.15 or to.dot(_way) < -0.05 and absf(to.dot(_way.cross(Vector3.UP))) < 0.25 or _t > goes * 0.55:
		_placed = true
	if _placed:
		goal = _at + _way * float(_o.get("deep", 1.9))
		to = goal - _ember.global_position
		to.y = 0.0
	var wait: bool = _placed and _t < goes * 0.42          # she lets the doors go first
	var want: float = 0.0 if wait or to.length() < 0.12 else PACE
	var dir: Vector3 = to.normalized() if want > 0.0 else Vector3.ZERO
	var v := Vector3(_ember.velocity.x, 0, _ember.velocity.z).move_toward(dir * want, 16.0 * delta)
	_ember.velocity = Vector3(v.x, maxf(_ember.velocity.y - 22.0 * delta, -12.0) if not _ember.is_on_floor() else -1.0, v.z)
	_ember.move_and_slide()
	var face: Vector3 = dir if want > 0.0 and not _placed and to.length() > 0.4 else _way
	_ember.rotation.y = lerp_angle(_ember.rotation.y, atan2(face.x, face.z), 1.0 - exp(-9.0 * delta))
	var speed: float = Vector2(_ember.velocity.x, _ember.velocity.z).length()
	_ember.model.animate(delta, speed, not _ember.is_on_floor(), _ember.velocity.y)
	_step += speed * delta
	if _step > 1.15:
		_step = 0.0
		Sfx.play("step_stone", -19.0, randf_range(0.9, 1.1))


## The camera comes round behind her, a little to one side, so that the doors are what is seen.
func _look(delta: float) -> void:
	var rig := _main.get("rig") as FollowCamera
	if rig == null:
		return
	var k: float = 1.0 - exp(-3.6 * delta)
	rig.yaw = lerp_angle(rig.yaw, atan2(_way.x, _way.z) + PI + float(_o.get("aside", 0.30)), k)
	rig.pitch = lerpf(rig.pitch, float(_o.get("tilt", -0.06)), k)
