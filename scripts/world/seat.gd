class_name Seat
extends Interactable
## A bench she can sit on. Hung on the bench's body at its middle, the bench's local +z its front: the button sits her
## down on the nearer free half, facing out, and any move (or jump, or a blow) gets her up again. While she sits she
## can still talk to whoever is in reach (someone sitting beside her). Somebody who is already there (`Villager.seat_on`)
## keeps their half: give it in `taken`.

const HIGH := 0.465             # the seat's top (WorldProps.bench)
const OUT := 0.33               # how far in front of the seat's middle her feet are (the pose puts her hips back over it)

var halves: Array[float] = [-0.42, 0.42]      # where along the bench one sits
var taken: Array[float] = []:     # (the button is at the free half, so that it is not hers: she is asked first when she is nearer)
	set(v):
		taken = v
		if taken.is_empty():                 # (beside somebody, it is asked for by being nearer; else anything else in reach comes first)
			set_meta("least", true)
		elif has_meta("least"):
			remove_meta("least")
		var free: Array[float] = halves.filter(func(h: float) -> bool: return not taken.has(h))
		position.x = 0.0 if free.is_empty() else free.reduce(func(a: float, h: float) -> float: return a + h, 0.0) / free.size()

var _ember: EmberPlayer
var _on := -1.0                 # how long she has been sitting; < 0 when she is not
var _up := -1.0                 # how long since she began to get up
var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _yaw := 0.0
var _wait := 0.0


func _init() -> void:
	super("Sit", 1.6, _sit)
	set_meta("least", true)           # (a villager standing by a bench is talked to first: EmberPlayer._nearest_interactable)
	position = Vector3(0, 0.5, 0)
	set_physics_process(false)


func _sit() -> void:
	var p := get_tree().get_first_node_in_group("player") as EmberPlayer
	var bench := get_parent() as Node3D
	if p == null or bench == null or p.frozen:
		return
	var here: Vector3 = bench.to_local(p.global_position)
	var best := INF
	var x := 0.0
	for h: float in halves:
		if taken.has(h):
			continue
		if absf(h - here.x) < best:
			best = absf(h - here.x)
			x = h
	if best == INF:
		return
	_ember = p
	_from = p.global_position
	_to = bench.to_global(Vector3(x, 0, OUT))
	_to.y = bench.global_position.y
	_yaw = bench.global_rotation.y
	p.frozen = true
	p.velocity = Vector3.ZERO
	p.model.play("sit")
	GameState.set_prompt("")
	enabled = false
	_on = 0.0
	_up = -1.0
	_wait = 0.4
	set_physics_process(true)


func _physics_process(delta: float) -> void:
	if _on < 0.0:
		set_physics_process(false)
		return
	if not is_instance_valid(_ember):
		_done()
		return
	_on += delta
	_wait = maxf(0.0, _wait - delta)
	if _up >= 0.0:
		_up += delta
		if _up > 0.5:
			_ember.frozen = false
			_done()
		return
	var u: float = smoothstep(0.0, 0.32, _on)
	_ember.global_position = _from.lerp(_to, u)
	_ember.rotation.y = lerp_angle(_ember.rotation.y, _yaw, 1.0 - exp(-14.0 * delta))
	# a page on the screen waits for the button, as it does when she stands
	if GameState.message_text != "":
		GameState.set_prompt("")
		if _wait <= 0.0 and (Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("attack") or Input.is_action_just_pressed("jump")):
			GameState.clear_message()
			_wait = 0.2
		return
	var near: Interactable = _ember._nearest_interactable()
	GameState.set_prompt(near.prompt if near != null else "")
	if _wait > 0.0:
		return
	if near != null and Input.is_action_just_pressed("interact"):
		_wait = 0.25
		near.action.call()
		return
	var moved: bool = Input.get_vector("move_left", "move_right", "move_forward", "move_back").length() > 0.3
	for a: String in ["jump", "attack", "block", "ash", "flare", "interact"]:
		if InputMap.has_action(a) and Input.is_action_just_pressed(a):
			moved = true
	if moved:
		stand()


## Gets her up (she walks off when it is done).
func stand() -> void:
	if _on < 0.0 or _up >= 0.0:
		return
	_up = 0.0
	GameState.set_prompt("")
	if is_instance_valid(_ember):
		_ember.model.release()


func sitting() -> bool:
	return _on >= 0.0


func _done() -> void:
	_on = -1.0
	_up = -1.0
	enabled = true
	set_physics_process(false)


func _exit_tree() -> void:
	# (the place is going: if she was sitting, she is let go, unless a change of place has hold of her anyway)
	if _on >= 0.0 and is_instance_valid(_ember):
		var main: Node = get_tree().get_first_node_in_group("main") if is_inside_tree() else null
		if main == null or not bool(main.get("_busy")):
			_ember.frozen = false
		_ember.model.anim.drop_act()
	_on = -1.0
