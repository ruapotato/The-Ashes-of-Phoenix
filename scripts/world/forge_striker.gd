class_name ForgeStriker
extends Warden
## The Striker: the smith's iron helper. Built on the Warden (chase, rear up, slam, recover) with a
## shockwave on every slam - and whenever it gets back to its feet it coughs a fan of slag.
## It is iron: a sword rings off it, up or down. But as it rears up for a slam it opens the grate in its belly to draw
## on its fire, and the fire can be fed. A bolt in through the open grate and it chokes on it: the slam never comes,
## it sags on its knees with the grate hanging open and smoke out of every seam, and then it can be cut.

var _was := "chase"
var _far := 0.0                # how long she has stayed out of its reach
var body: StrikerBody          # everything there is to see of it
var choked := false            # on its knees because of a bolt: this once, the sword bites


func _init() -> void:
	super(Color(0.20, 0.17, 0.18), Color(1.0, 0.5, 0.1))
	shockwave = true
	hp = 9
	music_cue = "combat"
	add_to_group("flare_target")


func _build_look(_stone: Color) -> void:
	_bare_arms()
	body = StrikerBody.new()
	body.host = self
	add_child(body)


## Its grate is open, drawing on the fire: a bolt now goes in.
func grate_open() -> bool:
	return hp > 0 and _state == "windup" and _timer < 0.8


## Fire has landed somewhere: if it went in at the grate, it chokes.
func on_flare(at: Vector3) -> void:
	if not grate_open():
		return
	var d: Vector3 = at - global_position
	var up: float = d.y
	d.y = 0.0
	if up < 0.3 or up > 3.0 or d.length() > 2.2 or global_basis.z.dot(d.normalized()) < 0.25:
		return
	choked = true
	_state = "recover"
	_timer = 3.4
	Sfx.play("flame", 0.0, 0.45)
	Sfx.play("block", -2.0, 0.34)
	Sfx.play("hit", -3.0, 0.5)
	for k in 6:
		FoeKit.puff_in(get_parent(), global_position + Vector3(cos(k * 1.05) * 0.8, 1.0 + 0.3 * k, sin(k * 1.05) * 0.8), Color(0.3, 0.27, 0.27), 10, 2.4, 0.34)
	FoeKit.puff_in(get_parent(), global_position + global_basis.z * 0.9 + Vector3(0, 1.3, 0), Color(1.0, 0.55, 0.15), 30, 4.0, 0.16)


func take_hit(from: Node3D, dmg: int) -> void:
	if _hurt > 0.0 or hp <= 0:
		return
	if not choked or _state != "recover":
		_hurt = 0.25
		Sfx.play("block", -8.0, 0.6)
		return
	super(from, dmg)


## Its body stays behind and ends in its own way; there is nobody in it to be fought any more.
func _go_down(from: Node3D) -> void:
	var push: Vector3 = global_position - from.global_position if from != null else -global_basis.z
	body.reparent(get_parent(), true)
	body.perish(push)
	remove_from_group("enemy")
	collision_layer = 0
	queue_free()


func _physics_process(delta: float) -> void:
	if GameState.message_text != "":
		return
	super(delta)
	var her: Node3D = get_tree().get_first_node_in_group("player")
	if hp > 0 and _state == "chase" and her:
		# its floor is wide: when she keeps away from it, it breaks into a run, and coughs slag after her
		var way: Vector3 = (her.global_position - global_position) * Vector3(1, 0, 1)
		if way.length() > 5.5:
			velocity = way.normalized() * 2.2
			move_and_slide()
		_far = _far + delta if way.length() > 8.0 else 0.0
		if _far > 2.6:
			_far = 0.0
			_cough(her)
	else:
		_far = 0.0
	if _state != "recover":
		choked = false
	if hp > 0 and _was == "recover" and _state == "chase":
		var ember: Node3D = get_tree().get_first_node_in_group("player")
		if ember:
			_cough(ember)
	_was = _state


## Three gobs of slag in a fan.
func _cough(ember: Node3D) -> void:
	var aim: Vector3 = ember.global_position + Vector3(0, 0.9, 0) - (global_position + Vector3(0, 2.0, 0))
	for k: float in [-0.35, 0.0, 0.35]:
		var g := ForgeGob.new()
		g.dir = aim.normalized().rotated(Vector3.UP, k)
		g.owner_body = self
		g.speed = 8.0
		get_parent().add_child(g)
		g.global_position = global_position + Vector3(0, 2.0, 0) + g.dir * 1.3
	Sfx.play("flare", -10.0, 0.6)
