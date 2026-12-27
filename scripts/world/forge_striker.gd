class_name ForgeStriker
extends Warden
## The Striker: the smith's iron helper. Built on the Warden (chase, rear up, slam, recover) with a
## shockwave on every slam - and whenever it gets back to its feet it coughs a fan of slag.

var _was := "chase"
var _far := 0.0                # how long she has stayed out of its reach
var body: StrikerBody          # everything there is to see of it


func _init() -> void:
	super(Color(0.20, 0.17, 0.18), Color(1.0, 0.5, 0.1))
	shockwave = true
	hp = 9
	music_cue = "combat"


func _build_look(_stone: Color) -> void:
	_bare_arms()
	body = StrikerBody.new()
	body.host = self
	add_child(body)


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
