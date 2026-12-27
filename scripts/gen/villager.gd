class_name Villager
extends StaticBody3D
## A small, round townsperson built from a handful of shapes. Turns to face Ember and talks.
## look: robe, hair, skin (Colors), hat ("", "straw", "crest", "hood", "cap"), beard (bool), staff (bool),
##       apron (bool), basket (bool), scale (float)
## Give one a `routine` and it keeps hours: it walks to wherever the day says it should be.

var lines: Array
var _line := 0
var _body: Node3D
var _head: Node3D
var _t := 0.0
var _rest_yaw := 0.0
## [[hour, Vector2(x, z)], ...] in order of hour. The villager heads for the latest entry whose hour has passed.
var routine: Array = []
var indoors_at_night := false   # at night, once at the routine's spot, they go inside (vanish until morning)
var wander_radius := 0.0        # > 0: scampers about inside this circle around the routine spot (children at play)
var speed := 1.3
var walking := false
## Optional: asked before the ordinary lines every time. If it returns text, that is what is said (errands).
var lead: Callable
## Who this is in the long swap (scripts/world/trade.gd), "" until it has been looked up.
var trader := ""
var inside := false
var _inter: Interactable
var _shape: CollisionShape3D
var _wander_to := Vector2.ZERO
var _side := 1.0             # which way round things this one goes
var _round_t := 0.0          # how long it has been going round something
var _push_on := 0.0          # walking straight on regardless, for this much longer
var _wander_t := 0.0
var _stride := 0.0
var _idle := 0.0


## Builds a line that changes with the story. variants: [[condition, text], ...]; the first whose condition
## holds is spoken. Conditions: "" (always), "night", "day", an item id, "flag:<id>", "q:<quest>=<state>",
## any of them with "!" in front to negate, several joined with "&".
static func by_story(variants: Array) -> Callable:
	return func() -> String:
		for v: Array in variants:
			if holds(str(v[0])):
				return str(v[1])
		return ""


static func holds(cond: String) -> bool:
	for c: String in cond.split("&", false):
		var want := true
		if c.begins_with("!"):
			want = false
			c = c.substr(1)
		var ok: bool
		if c == "night":
			ok = GameState.is_night()
		elif c == "day":
			ok = not GameState.is_night()
		elif c.begins_with("flag:"):
			ok = GameState.flag(c.substr(5))
		elif c.begins_with("q:"):
			var kv: PackedStringArray = c.substr(2).split("=")
			ok = GameState.quest(kv[0]) == int(kv[1])
		else:
			ok = GameState.has_item(c)
		if ok != want:
			return false
	return true


func _init(look: Dictionary = {}, p_lines: Array = []) -> void:
	lines = p_lines
	_t = randf() * 10.0
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	ball.radial_segments = 18
	ball.rings = 9
	var robe: Color = look.get("robe", Color(0.30, 0.50, 0.65))
	var skin: Color = look.get("skin", Color(0.98, 0.76, 0.62))
	var hair: Color = look.get("hair", Color(0.45, 0.25, 0.12))
	var m_robe := Mats.toon(robe, {"color2": robe.darkened(0.3), "gradient": 1.0, "outline": 0.012})
	var m_skin := Mats.toon(skin, {"outline": 0.01, "shade_soft": 0.4})
	var m_hair := Mats.toon(hair, {"outline": 0.012})
	var m_dark := Mats.toon(Color(0.12, 0.06, 0.06), {"outline": 0.0})
	var m_gold := Mats.toon(Color(1.0, 0.72, 0.2), {"spec": 0.8, "outline": 0.008})
	_body = Node3D.new()
	_body.scale = Vector3.ONE * float(look.get("scale", 1.0))
	add_child(_body)
	_p(_body, MeshKit.column([[0.0, 0.26, 0.22], [0.06, 0.33, 0.28], [0.55, 0.25, 0.21], [0.88, 0.18, 0.15], [0.98, 0.09, 0.09]], 16), m_robe)
	_p(_body, MeshKit.ring(0.235, 0.20, Vector2(0.03, 0.02), 20), m_gold, Vector3(0, 0.62, 0))
	for sx: float in [1.0, -1.0]:
		_p(_body, MeshKit.tube(PackedVector3Array([Vector3(sx * 0.17, 0.90, 0), Vector3(sx * 0.27, 0.72, 0.03), Vector3(sx * 0.25, 0.52, 0.10)]), [0.07, 0.06, 0.05], 8), m_robe)
		_p(_body, ball, m_skin, Vector3(sx * 0.25, 0.49, 0.11), Vector3(0.055, 0.06, 0.055))
		_p(_body, ball, m_dark, Vector3(sx * 0.12, 0.03, 0.08), Vector3(0.09, 0.05, 0.13))
	_head = Node3D.new()
	_head.position = Vector3(0, 1.16, 0)
	_body.add_child(_head)
	_p(_head, ball, m_skin, Vector3.ZERO, Vector3(0.20, 0.19, 0.19))
	_p(_head, MeshKit.blob(int(hair.r * 100.0), 0.14, 1.6), m_hair, Vector3(0, 0.05, -0.03), Vector3(0.215, 0.19, 0.21))
	for sx: float in [1.0, -1.0]:
		_p(_head, ball, m_dark, Vector3(sx * 0.075, 0.0, 0.172), Vector3(0.026, 0.036, 0.016))
		_p(_head, ball, Mats.toon(Color.WHITE, {"outline": 0.0, "emission": Color(0.5, 0.5, 0.5)}), Vector3(sx * 0.082, 0.012, 0.186), Vector3(0.008, 0.008, 0.005))
		_p(_head, ball, Mats.toon(Color(1.0, 0.6, 0.55), {"outline": 0.0, "rim": 0.0}), Vector3(sx * 0.12, -0.05, 0.14), Vector3(0.035, 0.022, 0.02))
	_p(_head, ball, m_skin, Vector3(0, -0.03, 0.19), Vector3(0.022, 0.02, 0.02))
	if look.get("beard", false):
		_p(_head, MeshKit.blob(3, 0.18, 1.8), Mats.toon(Color(0.95, 0.94, 0.90), {"outline": 0.012}), Vector3(0, -0.20, 0.10), Vector3(0.15, 0.24, 0.11))
	if look.get("apron", false):
		_p(_body, MeshKit.column([[0.10, 0.20, 0.10], [0.50, 0.17, 0.09], [0.78, 0.11, 0.07]], 10), Mats.toon(Color(0.93, 0.90, 0.82), {"outline": 0.008}), Vector3(0, 0, 0.17))
	if look.get("basket", false):
		_p(_body, MeshKit.column([[0.0, 0.10, 0.10], [0.16, 0.14, 0.14]], 10), Mats.toon(Color(0.70, 0.52, 0.28), {"outline": 0.01, "grain": 0.4, "grain_scale": 16.0}), Vector3(0.30, 0.36, 0.14))
		_p(_body, ball, Mats.toon(Color(0.85, 0.25, 0.15), {"outline": 0.006}), Vector3(0.30, 0.53, 0.14), Vector3(0.09, 0.05, 0.09))
	match look.get("hat", ""):
		"hood":
			_p(_head, MeshKit.blob(11, 0.08, 1.2), m_robe, Vector3(0, 0.04, -0.045), Vector3(0.245, 0.235, 0.235))
		"cap":
			_p(_head, MeshKit.column([[0.09, 0.215, 0.215], [0.17, 0.19, 0.19], [0.24, 0.08, 0.08]], 14), m_robe)
			_p(_head, MeshKit.column([[0.09, 0.13, 0.10], [0.105, 0.12, 0.09]], 10), m_robe, Vector3(0, 0, 0.19))
		"straw":
			_p(_head, MeshKit.column([[0.10, 0.36, 0.36], [0.14, 0.20, 0.20], [0.30, 0.03, 0.03]], 16), Mats.toon(Color(0.86, 0.72, 0.40), {"outline": 0.012, "grain": 0.3, "grain_scale": 14.0}))
		"crest":
			var m_f := Mats.flame(Color(0.9, 0.2, 0.04), Color(1.0, 0.8, 0.25), 1.2, 0.006)
			for k in 5:
				var a: float = (k - 2) * 0.32
				var tip := Vector3(sin(a) * 0.30, 0.42 - absf(a) * 0.12, -0.10)
				_p(_head, MeshKit.tube(MeshKit.bezier(Vector3(0, 0.12, 0), tip * 0.4 + Vector3(0, 0.12, 0), tip * 0.8, tip, 6), MeshKit.taper(7, Vector2(0.02, 0.01), Vector2(0.06, 0.012), 0.5), 6, Vector3.BACK), m_f)
	if look.get("staff", false):
		_p(_body, MeshKit.column([[0.0, 0.03, 0.03], [1.65, 0.025, 0.025]], 8), Mats.toon(Color(0.42, 0.27, 0.16), {"outline": 0.01}), Vector3(-0.30, 0, 0.14))
		_p(_body, MeshKit.gem(6, 0.5, 0.9, 0.9, 0.15), Mats.toon(Color(1.0, 0.6, 0.15), {"emission": Color(2.0, 0.8, 0.1), "outline": 0.006}), Vector3(-0.30, 1.75, 0.14), Vector3(0.14, 0.14, 0.14))
	if not GameState.bare:
		WorldProps.bake(_body)      # ~25 parts become one mesh per material; the head stays its own pivot
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.36
	cyl.height = 1.4
	cs.shape = cyl
	cs.position.y = 0.7
	add_child(cs)
	_shape = cs
	if not lines.is_empty():
		var it := Interactable.new("Talk", 2.4, _talk)
		it.position = Vector3(0, 1.0, 0)
		add_child(it)
		_inter = it


func _p(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3 = Vector3.ZERO, scl: Vector3 = Vector3.ONE) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.scale = scl
	parent.add_child(mi)


func _ready() -> void:
	_rest_yaw = rotation.y
	Trade.dress(self)
	# arrive already where the hour says (nobody should be caught walking home at noon)
	if not routine.is_empty():
		var at: Vector2 = spot_at(GameState.time_of_day)
		position.x = at.x
		position.z = at.y
		var host: Node = get_parent()
		if host and host.has_method("height_at"):
			position.y = host.height_at(at.x, at.y)
		_wander_to = at


## What the button says when she stands by this one ("Talk", unless there is more to it: a shop).
func prompt(words: String) -> void:
	if _inter:
		_inter.prompt = words


func talk() -> void:
	_talk()


func _talk() -> void:
	if Trade.meet(self):
		return
	if lead.is_valid():
		var first: String = lead.call()
		if first != "":
			if first.strip_edges() != "":       # " " = the errand has already said its piece
				GameState.show_message(first)
			return
	var entry: Variant = lines[_line]
	_line = mini(_line + 1, lines.size() - 1)
	# a line may be plain text, or a Callable that returns the text (so it can react to progress)
	var text: String = AfterWords.instead(self, entry.call() if entry is Callable else str(entry))
	if text != "":
		GameState.show_message(text)


## Where the routine says this villager should be at the given hour.
func spot_at(hour: float) -> Vector2:
	var e: Array = routine[routine.size() - 1]
	for r: Array in routine:
		if float(r[0]) <= hour:
			e = r
	return e[1]


func _set_inside(v: bool) -> void:
	if inside == v:
		return
	inside = v
	visible = not v
	_shape.disabled = v
	if _inter:
		_inter.enabled = not v


## The way to go to get past whatever stands in the way: a stall, a cart, somebody else. Keeps to one side until it is
## past. After ten seconds of that it gives up and walks straight on, so nobody is ever late for good.
func _round_things(dir: Vector2, far: float, delta: float) -> Vector2:
	_push_on = maxf(0.0, _push_on - delta)
	if _push_on > 0.0:
		return dir
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var from: Vector3 = global_position + Vector3(0, 0.6, 0)
	var turns: Array[float] = [0.0, 0.45, 0.9, 1.35, 1.8, 2.3, -0.45, -0.9, -1.35, -1.8]
	for t: float in turns:
		var way: Vector2 = dir.rotated(t * _side)
		var ahead := Vector3(way.x, 0, way.y)
		var free := true
		for off: float in [-0.3, 0.3]:             # (as wide as she is, not a line)
			var o: Vector3 = from + Vector3(-way.y, 0, way.x) * off
			var q := PhysicsRayQueryParameters3D.create(o, o + ahead * minf(1.0, far + 0.3), 1, [get_rid()])
			var hit: Dictionary = space.intersect_ray(q)
			if not hit.is_empty() and absf((hit["normal"] as Vector3).y) < 0.5 and not hit["collider"] is EmberPlayer:
				free = false
				break
		if free:
			if t == 0.0:
				_round_t = maxf(0.0, _round_t - delta)
			else:
				_round_t += delta
				if t < 0.0:
					_side = -_side
				if wander_radius > 0.0 and _round_t > 1.0:
					_wander_t = 0.0                # (a child at play simply runs somewhere else)
			if _round_t > 10.0:
				_round_t = 0.0
				_push_on = 3.0
			return way
	_push_on = 1.0
	return dir


func _process(delta: float) -> void:
	_t += delta
	var ember: Node3D = get_tree().get_first_node_in_group("player")
	var dist: float = ember.global_position.distance_to(global_position) if ember else 1000.0
	# far-off villagers who have nowhere to be are left standing (they are checked again every half second)
	if dist > 60.0 and not walking:
		_idle -= delta
		if _idle > 0.0:
			return
		_idle = 0.5
	var near: bool = dist < 5.5
	walking = false
	if not routine.is_empty():
		var goal: Vector2 = spot_at(GameState.time_of_day)
		var night: bool = GameState.is_night()
		if wander_radius > 0.0 and not night:
			_wander_t -= delta
			if _wander_t <= 0.0:
				_wander_t = randf_range(0.8, 2.2)
				var a: float = randf() * TAU
				_wander_to = goal + Vector2(sin(a), cos(a)) * randf_range(0.3, 1.0) * wander_radius
				if dist < 45.0:
					var ball := SphereShape3D.new()
					ball.radius = 0.4
					var look := PhysicsShapeQueryParameters3D.new()
					look.shape = ball
					look.transform = Transform3D(Basis.IDENTITY, Vector3(_wander_to.x, global_position.y + 0.9, _wander_to.y))
					look.collision_mask = 1
					look.exclude = [get_rid()]
					if not get_world_3d().direct_space_state.intersect_shape(look, 1).is_empty():
						_wander_to = Vector2(position.x, position.z)
						_wander_t = 0.1
			goal = _wander_to
		var here := Vector2(position.x, position.z)
		var to: Vector2 = goal - here
		if inside and not (indoors_at_night and night):
			_set_inside(false)
		if to.length() > 0.25 and not inside:
			var chatting: bool = near and ember.global_position.distance_to(global_position) < 2.4 and wander_radius <= 0.0
			if not chatting:
				walking = true
				var pace: float = speed * (2.3 if wander_radius > 0.0 else 1.0)
				var dir: Vector2 = to.normalized()
				if dist < 45.0:
					dir = _round_things(dir, to.length(), delta)
				var step: Vector2 = dir * minf(pace * delta, to.length())
				position.x += step.x
				position.z += step.y
				var host: Node = get_parent()
				if host and host.has_method("height_at"):
					position.y = host.height_at(position.x, position.z)
				_rest_yaw = atan2(dir.x, dir.y)
				_stride += delta * pace * 5.0
		elif indoors_at_night and night and wander_radius <= 0.0:
			_set_inside(true)
		elif indoors_at_night and night and to.length() <= 0.25:
			_set_inside(true)
	if walking:
		_body.position.y = absf(sin(_stride)) * 0.05
		_body.rotation.z = sin(_stride) * 0.06
		_head.rotation.z = 0.0
		rotation.y = lerp_angle(rotation.y, _rest_yaw, 1.0 - exp(-8.0 * delta))
		return
	_body.rotation.z = lerpf(_body.rotation.z, 0.0, 1.0 - exp(-8.0 * delta))
	_body.position.y = sin(_t * 2.2) * 0.012
	_head.rotation.z = sin(_t * 0.9) * 0.05
	var want: float = _rest_yaw
	if near:
		var to3: Vector3 = ember.global_position - global_position
		want = atan2(to3.x, to3.z)
	rotation.y = lerp_angle(rotation.y, want, 1.0 - exp(-5.0 * delta))
