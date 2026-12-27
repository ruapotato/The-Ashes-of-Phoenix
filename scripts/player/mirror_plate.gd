class_name MirrorPlate
extends Node3D
## What the polished plate on her shield sends back. Something thrown at her, caught just as the shield comes up, is gone,
## and this flies to whoever threw it: a hard bright spark, always the same one, so it is plain what happened. It strikes as
## a tap of the sword would, and whoever is struck decides what that is worth: a foe that must first be opened, or burned,
## or got at through its bars, still must.

const SPEED := 17.0
const IN_TIME := 0.32          # seconds after raising the shield in which a thing goes back

var to: Node3D
var ember: EmberPlayer
var _life := 2.2
var _high := 0.9


## Asked by whatever has just been caught on her shield. True if it goes back.
static func turn(by: EmberPlayer, thrower: Variant, at: Vector3) -> bool:
	if by == null or not by.caught_in_time():
		return false
	flash(by)
	if not is_instance_valid(thrower) or not (thrower as Node).is_inside_tree() or not (thrower as Node).has_method("take_hit"):
		return true
	var m := MirrorPlate.new()
	m.to = thrower
	m.ember = by
	by.get_parent().add_child(m)
	m.global_position = at.lerp(by.global_position + Vector3(0, 1.0, 0) + by.global_basis.z * 0.6, 0.6)
	return true


static func flash(by: EmberPlayer) -> void:
	Sfx.play("ring", -5.0, 1.9)
	Sfx.play("block", -8.0, 1.6)
	GameState.rumble(0.2, 0.5, 0.12)
	FoeKit.puff_in(by.get_parent(), by.global_position + Vector3(0, 1.05, 0) + by.global_basis.z * 0.55, Color(1.0, 0.95, 0.75), 20, 4.5, 0.09)


func _init() -> void:
	add_to_group("mirror_shot")
	var hot := Mats.toon(Color(1.0, 0.97, 0.85), {"emission": Color(3.0, 2.7, 1.9), "outline": 0.0})
	WorldProps.part(self, MeshKit.gem(4, 0.5, 1.6, 1.6, 0.1), hot, Vector3.ZERO, Vector3(0.17, 0.17, 0.17), Vector3(PI / 2.0, 0, 0))
	WorldProps.part(self, MeshKit.tube(PackedVector3Array([Vector3.ZERO, Vector3(0, 0, -0.4), Vector3(0, 0, -1.1)]), [0.08, 0.045, 0.003], 6), Mats.flame(Color(1.0, 0.75, 0.3), Color(1.0, 1.0, 0.9), 2.2, 0.0))
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.92, 0.7)
	l.light_energy = 2.4
	l.omni_range = 5.0
	add_child(l)


func _ready() -> void:
	# the middle of whoever it is after, by the shape they stand in
	if to != null:
		for n in to.find_children("*", "CollisionShape3D", true, false):
			_high = clampf((n as CollisionShape3D).global_position.y - to.global_position.y, 0.3, 3.0)
			break


func _physics_process(delta: float) -> void:
	if GameState.message_text != "":
		return
	_life -= delta
	if _life <= 0.0 or not is_instance_valid(to) or not to.is_inside_tree():
		_end()
		return
	var aim: Vector3 = to.global_position + Vector3(0, _high, 0) - global_position
	var step: float = SPEED * delta
	if aim.length() > 0.05:
		look_at(global_position - aim, Vector3.UP if absf(aim.normalized().y) < 0.98 else Vector3.RIGHT)
	if aim.length() < 0.55 + step:
		to.call("take_hit", ember, 1)
		Sfx.play("hit", -6.0, 1.4)
		_end()
		return
	var q := PhysicsRayQueryParameters3D.create(global_position, global_position + aim.normalized() * step, 1)
	var skip: Array[RID] = []
	if is_instance_valid(ember):
		skip.append(ember.get_rid())
	q.exclude = skip
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty():
		if hit["collider"] == to:
			to.call("take_hit", ember, 1)
			Sfx.play("hit", -6.0, 1.4)
		_end()
		return
	global_position += aim.normalized() * step


func _end() -> void:
	FoeKit.puff_in(get_parent(), global_position, Color(1.0, 0.9, 0.6), 16, 3.5, 0.1)
	queue_free()
