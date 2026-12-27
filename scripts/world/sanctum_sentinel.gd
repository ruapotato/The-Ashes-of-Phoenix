class_name SanctumSentinel
extends Warden
## The Pyre Sentinel, keeper of the Sanctum's crown: a Warden of fired clay.
##
## Its fists can be caught on a shield or stepped away from, like any Warden's. But a moment after they
## land, fire runs out across the floor in a ring, and no shield turns that: she has to be in the air
## when it reaches her. Hurt past half, it sends a second ring hard on the heels of the first.
## It only feels the sword while it is getting its breath back after a slam - and after three good
## blows it has had enough of that, and gets up early.

const RING_SPEED := 8.0
const RING_DELAY := 0.25      # after the fists land, before the fire starts to run
const RING_GAP := 0.6         # between the first ring and the second, once it is enraged
const RING_START := 1.2
const HP := 14
const RING_END := 26.0       # the far corner of its hall: nobody stands out of reach of the fire
const HASTE := 2.0            # how much quicker than a Warden it walks while she is a long way off
const BLOWS := 3              # how many it takes in one recovery before it gets back up

var _fires: Array = []        # {"wait", "r", "at", "mesh"}
var _last_state := "chase"
var _fire_mat: ShaderMaterial
var _tongue_mat: ShaderMaterial
var _ring_mesh: ArrayMesh
var _stung := 0
var body: SentinelBody        # everything there is to see of it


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


## Its body stays, and kneels; there is nobody in it to be fought any more.
func _go_down(from: Node3D) -> void:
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
	var before: int = hp
	super(from, dmg)
	if hp < before and hp > 0:
		_stung += 1
		if _stung >= BLOWS:
			_timer = minf(_timer, 0.3)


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
	if _state == "slam" and _last_state != "slam" and hp > 0:
		_stung = 0
		_light(RING_DELAY)
		if enraged():
			_light(RING_DELAY + RING_GAP)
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
