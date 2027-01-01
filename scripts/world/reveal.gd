class_name Reveal
extends Node
## Something a riddle has opened somewhere else: a chime, the camera goes over to look at it while it opens, and comes back
## to her; she stands still meanwhile. Nothing is said - the picture says it. Put it where the answer is given:
##     Reveal.show(self, door.global_position + Vector3(0, 1.5, 0), func() -> void: _move_door(door, true))
## What it opens is opened by `opens`, called when the camera is there to see it (at once, with no camera move, when the
## thing is close by and in plain view already; and at once if there is nobody to see it, as in a test without her).
## State that counts (flags, marks) is better set by the caller straight away, not in `opens`.

const GLIDE := 0.75          # seconds to get there, and about as long to come back
const HOLD := 1.9            # seconds watching it
const NEAR := 9.0            # closer than this, and on screen with nothing in the way: no need to go and look

static var busy := 0         # reveals under way (one waits for another)

var at := Vector3.ZERO
var opens := Callable()
var hold := HOLD
var eye := Vector3.INF
var _cam: Camera3D
var _ember: EmberPlayer
var _rig: FollowCamera
var _froze := false


## `at`: what to look at (its middle). `eye`: where to look from, if the room needs it said; otherwise it is chosen.
static func show(host: Node, p_at: Vector3, p_opens: Callable = Callable(), p_hold: float = HOLD, p_eye: Vector3 = Vector3.INF) -> void:
	if host == null or not host.is_inside_tree():
		Sfx.play("unlock", -5.0)
		if p_opens.is_valid():
			p_opens.call()
		return
	var r := Reveal.new()
	r.at = p_at
	r.opens = p_opens
	r.hold = p_hold
	r.eye = p_eye
	host.add_child(r)


func _ready() -> void:
	busy += 1
	_run()


func _exit_tree() -> void:
	busy -= 1
	_give_back()


func _run() -> void:
	_ember = get_tree().get_first_node_in_group("player") as EmberPlayer
	var main: Node = get_tree().get_first_node_in_group("main")
	_rig = main.get("rig") as FollowCamera if main != null else null
	if _ember == null or _rig == null or _rig.camera == null or _in_plain_view():
		Sfx.play("unlock", -5.0)
		_open()
		queue_free()
		return
	# one at a time; after whatever is being said (it is read first, then shown); and not in mid-air (she would hang
	# there), nor in the middle of being born from the egg
	var waited := 0.0
	while _older_running() or GameState.message_text != "" or ((not _ember.is_on_floor() or _ember.hatching or _ember.dying or _ember.frozen) and waited < 2.5):
		await get_tree().process_frame
		if GameState.message_text == "":
			waited += get_process_delta_time()
		if not is_instance_valid(_ember):
			_open()
			queue_free()
			return
	Sfx.play("unlock", -5.0)
	if _ember.dying or _ember.frozen:
		_open()
		queue_free()
		return
	_ember.frozen = true
	_froze = true
	_ember.velocity = Vector3.ZERO
	GameState.set_prompt("")
	var start: Transform3D = _rig.camera.global_transform
	_cam = Camera3D.new()
	_cam.fov = _rig.camera.fov
	_cam.near = _rig.camera.near
	_cam.far = _rig.camera.far
	_cam.top_level = true
	add_child(_cam)
	_cam.global_transform = start
	_cam.make_current()
	var from_: Vector3 = eye if eye != Vector3.INF else _choose_eye()
	var there := Transform3D(Basis.looking_at(at - from_, Vector3.UP), from_)
	await _glide(start, there, GLIDE)
	_open()
	await _wait(hold)
	if not is_instance_valid(_rig) or not is_instance_valid(_ember):
		queue_free()
		return
	await _glide(there, _rig.camera.global_transform, GLIDE * 0.8)
	queue_free()


func _older_running() -> bool:
	for c: Node in get_parent().get_children():
		if c == self:
			return false
		if c is Reveal:
			return true
	return false


func _open() -> void:
	if opens.is_valid():
		opens.call()
		opens = Callable()


func _give_back() -> void:
	if _cam != null and is_instance_valid(_cam) and is_instance_valid(_rig) and _rig.camera != null:
		_rig.camera.make_current()
	if _froze and is_instance_valid(_ember):
		_ember.frozen = false
		_froze = false
	_open()


func _glide(a: Transform3D, b: Transform3D, secs: float) -> void:
	var t := 0.0
	var qa := Quaternion(a.basis.orthonormalized())
	var qb := Quaternion(b.basis.orthonormalized())
	while t < secs:
		await get_tree().process_frame
		if not is_instance_valid(_cam):
			return
		t += get_process_delta_time()
		var k: float = smoothstep(0.0, 1.0, minf(t / secs, 1.0))
		_cam.global_transform = Transform3D(Basis(qa.slerp(qb, k)), a.origin.lerp(b.origin, k))


func _wait(secs: float) -> void:
	var t := 0.0
	while t < secs:
		await get_tree().process_frame
		t += get_process_delta_time()


## Close, in front of the camera, and nothing between: she can see it happen from where she is.
func _in_plain_view() -> bool:
	var cam: Camera3D = _rig.camera if _rig != null else null
	if cam == null or _ember == null:
		return false
	if _ember.global_position.distance_to(at) > NEAR or cam.is_position_behind(at):
		return false
	var vp: Rect2 = cam.get_viewport().get_visible_rect()
	var sp: Vector2 = cam.unproject_position(at)
	if not vp.grow(-vp.size.x * 0.1).has_point(sp):
		return false
	return _clear(cam.global_position, at)


func _clear(a: Vector3, b: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(a, b, 1, [_ember.get_rid()])
	var hit: Dictionary = _ember.get_world_3d().direct_space_state.intersect_ray(q)
	return hit.is_empty() or (hit["position"] as Vector3).distance_to(b) < 0.9


## A place to watch from: about seven metres off and a little above it, on her side of it if that is clear; else the
## clearest of a ring of others. Never in a wall: a ray from the thing out to the place stops short of anything in the way.
func _choose_eye() -> Vector3:
	var space := _ember.get_world_3d().direct_space_state
	var toward: Vector3 = _ember.global_position - at
	toward.y = 0.0
	if toward.length() < 0.1:
		toward = Vector3.BACK
	toward = toward.normalized()
	var best := Vector3.INF
	var best_room := -1.0
	for a: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.6, -1.6, PI]:
		var dir: Vector3 = toward.rotated(Vector3.UP, a)
		var want: Vector3 = at + dir * 7.0 + Vector3(0, 2.6, 0)
		var q := PhysicsRayQueryParameters3D.create(at, want, 1, [_ember.get_rid()])
		var hit: Dictionary = space.intersect_ray(q)
		var p: Vector3 = want
		if not hit.is_empty():
			p = at + ((hit["position"] as Vector3) - at) * 0.85
		var room: float = p.distance_to(at) - absf(a) * 0.6          # (her side of it is worth something)
		if room > best_room:
			best_room = room
			best = p
		if hit.is_empty() and a == 0.0:
			break
	if best.distance_to(at) < 2.0:
		best = at + toward * 2.0 + Vector3(0, 1.5, 0)
	return best
