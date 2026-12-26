class_name Remains
extends Node3D
## What is left where a foe fell: a heap of ash with a little cold light in it, for a while. With the Second
## Breath Ember can raise it, and it will fight for her until it is spent.
##
## Dungeons can lay one down that never fades:
##   var r := Remains.of(FoeDoorman.new())     (the foe is only looked at, then freed)
##   r.lasting = true; r.position = ...; add it to the room

const FADE := 45.0

var figure: Array = []          # [mesh, transform] - the shape of whoever it was, feet at the origin
var tall := 1.2
var flies := false
var lasting := false            # laid down by the place, not by a fight: stays, and can be raised again and again
var raised_now: Raised = null
var _t := 0.0
var _glow: OmniLight3D
var _heap: Node3D
var _over: FoeDeath = null       # its own body, still coming down: the ash is not ash until that is done
var _asked := false


## Takes the likeness of a foe (standing in the world or not) without keeping hold of it.
static func likeness(foe: Node3D) -> Array:
	var out: Array = []
	_gather(foe, Transform3D.IDENTITY, out)
	return out


static func _gather(n: Node, xf: Transform3D, out: Array) -> void:
	for c in n.get_children():
		if not c is Node3D or (c as Node3D).top_level or not (c as Node3D).visible:
			continue
		var x: Transform3D = xf * (c as Node3D).transform
		if c is MeshInstance3D and (c as MeshInstance3D).mesh != null and out.size() < 90:
			out.append([(c as MeshInstance3D).mesh, x])
		if not (c is CPUParticles3D or c is Light3D):
			_gather(c, x, out)


static func of(foe: Node3D) -> Remains:
	var r := Remains.new(likeness(foe))
	r.flies = foe is Moth or foe is WorldWisp
	foe.free()
	return r


func _init(p_figure: Array = []) -> void:
	figure = p_figure
	add_to_group("remains")
	var top := 0.4
	for e: Array in figure:
		top = maxf(top, ((e[1] as Transform3D) * (e[0] as Mesh).get_aabb()).end.y)
	tall = clampf(top, 0.5, 3.2)
	_heap = Node3D.new()
	add_child(_heap)
	var ash: ShaderMaterial = _mat()
	for k in 6:
		var a: float = k * 2.4
		var r: float = 0.0 if k == 0 else 0.22 + 0.03 * k
		var s: float = 0.30 if k == 0 else 0.10 + 0.04 * (k % 3)
		WorldProps.part(_heap, WorldProps.mesh("ash_heap%d" % (k % 3), func() -> Mesh: return MeshKit.blob(31 + k % 3, 0.34, 1.7, 0.55)), ash, Vector3(cos(a) * r, 0.01, sin(a) * r), Vector3(s * 1.3, s * 0.5, s * 1.2), Vector3(0, a, 0))
	_glow = OmniLight3D.new()
	_glow.light_color = Color(0.45, 0.72, 1.0)
	_glow.light_energy = 0.7
	_glow.omni_range = 2.6
	_glow.position.y = 0.5
	add_child(_glow)


static var _ash: ShaderMaterial

static func _mat() -> ShaderMaterial:
	if _ash == null:
		_ash = ShaderMaterial.new()
		_ash.shader = load("res://shaders/raised_ash.gdshader")
	return _ash


func can_rise() -> bool:
	return is_inside_tree() and not still_falling() and (raised_now == null or not is_instance_valid(raised_now)) and is_visible_in_tree()


## Whoever it was has not finished falling. (Looked for once, when it has been put in its place.)
func still_falling() -> bool:
	if not _asked and is_inside_tree() and not lasting:
		_asked = true
		var near := 2.6
		for n in get_tree().get_nodes_in_group("falling"):
			var d := n as FoeDeath
			if d != null and not d.has_meta("claimed") and d.global_position.distance_to(global_position) < near:
				near = d.global_position.distance_to(global_position)
				_over = d
		if _over != null:
			_over.set_meta("claimed", true)
	return is_instance_valid(_over) and not _over.is_queued_for_deletion()


func _process(delta: float) -> void:
	if still_falling():
		_heap.visible = false
		_glow.light_energy = 0.0
		if _over.lies() != Vector3.INF:
			global_position = _over.lies()
		return
	_t += delta
	var up: bool = not can_rise()
	_heap.visible = not up
	_glow.light_energy = 0.0 if up else 0.55 + 0.25 * sin(_t * 2.2)
	if not lasting:
		_heap.scale = Vector3.ONE * clampf((FADE - _t) / 4.0, 0.01, 1.0)
		if _t > FADE:
			queue_free()


## Gets it up. It is added beside this node, and returned.
func raise() -> Raised:
	var r := Raised.new(self)
	r.position = position
	get_parent().add_child(r)
	raised_now = r
	if not lasting:
		_t = FADE - 0.1             # its ash is on its feet: there is no heap any more
	return r
