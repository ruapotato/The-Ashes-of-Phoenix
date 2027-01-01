class_name ShieldBounce
extends Node
## What a blow caught on the shield does to whoever struck it: it is thrown back off the shield, reels a moment on its
## heels, and only then takes up where it was. While it reels its own mind is stopped (its physics is not run) and this
## carries it, through move_and_slide, so that walls stop it; and never over a brink: a blow on a shield sends nothing
## into a pit. Used by EmberPlayer.hurt() for every foe that strikes her in the "enemy" group, bar those below.

## Those that are not thrown: they do not move at all, are not on the ground to be pushed, or their fight is a dance of
## its own (the bosses, who are met with a firmer shove of Ember instead).
const STAYS := {
	"ForgeBoss": true, "ShrineLurker": true, "ShoreSlack": true, "UnderStair": true, "ForgeSpitter": true,
	"PyreMole": true, "FoeSinker": true, "FoeSitter": true, "FoeDropnest": true, "FoeSkimmer": true, "FoeHuffer": true,
	"ShoreFoeBlinker": true, "AshOrder": true, "BurntKeepHusk": true,
	"Warden": true, "HeartwoodBeetle": true, "HeartwoodBroodless": true, "AeriePatches": true, "AerieHush": true,
	"UnderStairChandler": true, "UnderStairBearers": true, "BurntKeepCaptain": true, "BurntKeepQuartermaster": true,
	"HollowKing": true, "HollowOther": true,
}
## Of those, the bosses: too big to be thrown, so Ember gives way further instead (the rest - a spitter, a bellows
## in the air - move her no more than any other blow on the shield would).
const BIG := {
	"Warden": true, "HeartwoodBeetle": true, "HeartwoodBroodless": true, "AeriePatches": true, "AerieHush": true,
	"UnderStairChandler": true, "UnderStairBearers": true, "BurntKeepCaptain": true, "BurntKeepQuartermaster": true,
	"HollowKing": true, "HollowOther": true,
}
## Those that fly: no weight pulls them down while they reel, and no brink matters.
const FLIES := {"Moth": true, "WorldWisp": true}
const TIME := 0.34           # seconds it reels
const SPEED := 9.0           # how fast it leaves the shield (about a metre in all)
const LEAN := 0.32           # how far it rocks back on its heels, radians

var host: CharacterBody3D
var _t := 0.0
var _dir := Vector3.ZERO
var _speed := 0.0
var _grounded := true
var _lean_node: Node3D
var _lean0 := 0.0
var _time := TIME
var _base_y := -INF          # the floor it stood over when the blow landed


## The foe that dealt a blow which came from `from` (as the caller gave it to hurt()): the one in the "enemy" group
## nearest that point, if it is near enough to Ember to have struck her with something it holds. Null for a thing thrown
## from across the room (the thrower is too far), for a trap, and for whatever never moves.
static func striker(ember: Node3D, from: Vector3) -> CharacterBody3D:
	var best: CharacterBody3D = null
	var best_d := 1.6
	for n: Node in ember.get_tree().get_nodes_in_group("enemy"):
		var b := n as CharacterBody3D
		if b == null or not b.is_inside_tree() or b.is_queued_for_deletion():
			continue
		var off: Vector3 = b.global_position - ember.global_position
		if Vector2(off.x, off.z).length() > 3.2 or absf(off.y) > 2.5:
			continue
		var d: float = Vector2(b.global_position.x - from.x, b.global_position.z - from.z).length()
		if d < best_d:
			best_d = d
			best = b
	return best


static func stays(b: Node) -> bool:
	return _is(b, STAYS)


static func big(b: Node) -> bool:
	return _is(b, BIG)


static func _is(b: Node, names: Dictionary) -> bool:
	var s: Script = b.get_script() as Script
	while s != null:
		if names.has(String(s.get_global_name())):
			return true
		s = s.get_base_script()
	return false


## Throws `b` back along `dir` (flat, away from Ember). `weight` > 1 for the heavy ones: they go less far and reel
## less long. Struck again while still reeling, it starts over.
static func throw(b: CharacterBody3D, dir: Vector3, weight: float = 1.0) -> ShieldBounce:
	dir.y = 0.0
	if dir.length() < 0.01:
		dir = -b.global_basis.z
	var old: ShieldBounce = b.get_node_or_null("ShieldBounce") as ShieldBounce
	if old != null:
		old._end()
		old.name = "ShieldBounceOld"
		old.queue_free()
	var sb := ShieldBounce.new()
	sb.name = "ShieldBounce"
	sb.host = b
	sb._dir = dir.normalized()
	sb._speed = SPEED / weight
	sb._time = TIME / sqrt(weight)
	sb._grounded = not FLIES.has(String((b.get_script() as Script).get_global_name())) if b.get_script() != null else true
	b.add_child(sb)
	return sb


func _ready() -> void:
	host.set_physics_process(false)
	process_physics_priority = host.process_physics_priority
	# what rocks back: the posed body of a FoeKit, the lump of a cinderling, or else the first thing it is drawn with
	var posed: Variant = host.get("body")
	if posed is Node3D:
		_lean_node = posed
	elif host.get("brute") is Node3D:
		_lean_node = host.get("brute")
	elif host.get("_body") is Node3D:
		_lean_node = host.get("_body")
	if _lean_node != null:
		_lean0 = _lean_node.rotation.x
	var under: Dictionary = _floor_hit(Vector3.ZERO)
	_base_y = (under["position"] as Vector3).y if not under.is_empty() else host.global_position.y
	# it begins clear of her: whatever overlap there was is undone at once, along the floor
	var ember: Node3D = get_tree().get_first_node_in_group("player") as Node3D
	if ember != null:
		var off: Vector3 = host.global_position - ember.global_position
		off.y = 0.0
		var need: float = _radius() + 0.45
		if off.length() < need and _floor_ahead(_dir * (need - off.length())):
			host.move_and_collide(_dir * (need - off.length()))
	host.velocity = _dir * _speed + Vector3(0, minf(host.velocity.y, 0.0), 0)


func _physics_process(delta: float) -> void:
	if not is_instance_valid(host):
		queue_free()
		return
	if GameState.message_text != "":
		return
	var gone: Variant = host.get("dying")
	if (gone is bool and gone) or (host.get("hp") is int and int(host.get("hp")) <= 0):
		_end()
		queue_free()
		return
	_t += delta
	var k: float = clampf(_t / _time, 0.0, 1.0)
	var flat: Vector3 = _dir * _speed * (1.0 - k) * (1.0 - k)
	if _grounded and not _floor_ahead(flat.normalized() * (0.35 + _radius()) if flat.length() > 0.01 else Vector3.ZERO):
		flat = Vector3.ZERO            # the brink: no further
		_speed = 0.0
	var ring: Variant = host.get("roam")
	var home: Variant = host.get("home")
	if ring is float and home is Vector3 and home != Vector3.INF and flat.length() > 0.01:
		# one of the great ones, that keeps to its own ring of floor: not thrown out of it
		var off: Vector3 = host.global_position + flat * get_physics_process_delta_time() - (home as Vector3)
		off.y = 0.0
		if off.length() > float(ring) - 0.2 and off.dot(flat) > 0.0:
			flat = Vector3.ZERO
			_speed = 0.0
	var vy: float = host.velocity.y
	if _grounded:
		vy = -0.5 if host.is_on_floor() else vy - 20.0 * delta
	else:
		vy = move_toward(vy, 0.0, 12.0 * delta)
	host.velocity = Vector3(flat.x, vy, flat.z)
	host.move_and_slide()
	if _lean_node != null and is_instance_valid(_lean_node):
		# back on its heels, and forward again
		_lean_node.rotation.x = _lean0 - LEAN * sin(minf(k * 1.25, 1.0) * PI)
	if _t >= _time:
		_end()
		queue_free()


func _end() -> void:
	if not is_instance_valid(host):
		return
	if _lean_node != null and is_instance_valid(_lean_node):
		_lean_node.rotation.x = _lean0
	host.velocity = Vector3(0, host.velocity.y, 0)
	host.set_physics_process(true)


func _exit_tree() -> void:
	_end()


func _radius() -> float:
	for c: Node in host.get_children():
		var cs := c as CollisionShape3D
		if cs == null or cs.shape == null:
			continue
		if cs.shape is SphereShape3D:
			return (cs.shape as SphereShape3D).radius
		if cs.shape is CapsuleShape3D:
			return (cs.shape as CapsuleShape3D).radius
		if cs.shape is CylinderShape3D:
			return (cs.shape as CylinderShape3D).radius
		if cs.shape is BoxShape3D:
			var s: Vector3 = (cs.shape as BoxShape3D).size
			return maxf(s.x, s.z) * 0.5
	return 0.4


## Whether there is floor to stand on a little way along `step`, not much below the floor it was on.
func _floor_ahead(step: Vector3) -> bool:
	var hit: Dictionary = _floor_hit(step)
	if hit.is_empty() or (hit["position"] as Vector3).y < _base_y - 0.9:
		return false
	# deep water is no floor either
	var ember := get_tree().get_first_node_in_group("player")
	return ember == null or not ember.has_method("water_here") or float(ember.call("water_here", hit["position"])) < (hit["position"] as Vector3).y + 0.45


## The floor under a point `step` from it (a fellow's back or Ember's head is no floor), down to four metres.
func _floor_hit(step: Vector3) -> Dictionary:
	var p: Vector3 = host.global_position + Vector3(step.x, 0, step.z)
	var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, 0.6, 0), p - Vector3(0, 4.0, 0), 1)
	var skip: Array[RID] = [host.get_rid()]
	var ember := get_tree().get_first_node_in_group("player") as CollisionObject3D
	if ember != null:
		skip.append(ember.get_rid())
	for i in 4:
		q.exclude = skip
		var hit: Dictionary = host.get_world_3d().direct_space_state.intersect_ray(q)
		if hit.is_empty() or not hit["collider"] is CharacterBody3D:
			return hit
		skip.append((hit["collider"] as CollisionObject3D).get_rid())
	return {}
