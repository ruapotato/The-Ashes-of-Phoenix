class_name HollowMiddle
extends HollowUpper
## The Hollow, y 20: the Third Ledge (reached across the dark), the Swept Room, the Nest (a balance: key 3), the Gate
## (that opens as she leaves it), the Likenesses, the Black Floor (the other one), and the Candle.

const NEST := Vector3(0, Y3, -31)
const PAN_A := Vector3(-4.4, Y3, -29.6)
const PAN_B := Vector3(4.4, Y3, -29.6)
const TOP_Y := 12.4
const GATE_Z := -83.0
const BLACK := Vector3(33.5, Y3, -88)

const T_NEST := "SHE HAD A NEST. SHE ALWAYS WENT BACK TO IT.\n\nI made this one twice as big, so that she might come here too."
const T_GATE := "IT OPENS WHEN YOU GO AWAY.\nIT ALWAYS OPENS WHEN YOU GO AWAY."
const T_NAMES: Array[String] = [
	"This is the girl with the wings. She is laughing.",
	"This is the girl by the pool. The grey figure stands a little closer to her than in the real painting.",
	"This is the smith. There is no fire in this picture, only an empty hole where it should be.",
	"This is the girl with the egg. He has painted her hands very carefully.",
	"This is the girl who held the gate. In this picture you see her from the other side.",
	"This is the girl with the sails. You can only see her feet, because he was looking up at her from below.",
	"This is the girl with the lamp, on the stairs. She has turned around, because she has seen him.",
	"This picture is new. The paint is still wet.\n\nIt is you, just as you look now. There is a long grey hand on your shoulder.\n---\nYou look at your shoulder.\n---\nFlick: \"There's nothing there, Ember. I looked. I keep looking.\""]

var pan_a: AnimatableBody3D
var pan_b: AnimatableBody3D
var _ropes: Array = []
var chest_k3: Chest
var gate: StaticBody3D
var gate_open := 0.0
var gate_it: Interactable
var holder: Node3D
var lock_black: StaticBody3D
var black_in: StaticBody3D
var black_out: StaticBody3D
var other: HollowOther
var other_state := 0             # 0 waiting, 1 fighting, 2 done
var web3: Curtain


func _plan_middle() -> void:
	_chamber("ledge3", "The Third Ledge", "ash", Vector3(-31, Y3, -58), 12.5, 11.5, 17.0, {"p": 2.0, "piers": 10})      # a chimney of a place
	_chamber("swept", "The Swept Room", "ash", Vector3(-29.5, Y3, -32), 12.5, 11.5, 10.0, {"p": 3.4, "piers": 9})
	_chamber("nest", "The Nest", "nest", NEST + Vector3(0, 0, 1.0), 12.5, 11.5, 18.4, {"p": 2.2, "piers": 0})
	_chamber("gate", "The Gate", "gate", Vector3(-28, Y3, -86.5), 10.0, 11.5, 8.6, {"p": 4.6, "piers": 0})
	_chamber("likeness", "The Likenesses", "gallery", Vector3(0, Y3, -88.5), 13.5, 11.0, 8.6, {"p": 3.6, "piers": 0})
	_chamber("black", "The Black Floor", "mirror", BLACK, 15.0, 15.0, 8.9, {"p": 2.0, "piers": 11, "shoulder": 0.70})
	_chamber("candle", "The Candle", "ash", Vector3(28, Y3, -58), 7.6, 7.6, 7.4, {"p": 5.0, "piers": 0, "floored": false, "low": 1.0, "sd": 9.0})
	_way("ledge3", "s", "swept", -29.0)
	_way("swept", "e", "nest", -31.0)
	_way("ledge3", "n", "gate", -29.0)
	_way("gate", "e", "likeness", -88.0)
	_way("likeness", "e", "black", -88.0)
	_way("black", "s", "candle", 28.0)
	_gape("ledge3", "e", -58.0, 4.6, 6.0)


func _build_middle() -> void:
	_ledge3()
	_swept()
	_nest_room()
	_gate_room()
	_likeness()
	_black()
	_candle()


func _ledge3() -> void:
	var r: Room = enter("ledge3")
	r.back = Vector3(-36.0, Y3 + 0.3, -58)
	lip("ledge3", "e", -58.0, 4.6, 4.4)
	web3 = curtain("ledge3", "e", -58.0, 4.6, 6.0)
	var it := Interactable.new("Look down", 2.4, func() -> void: tell("From here you can see that it is a nest. It is huge, and someone built it by hand, out of burnt wood.\n---\nThe light in the middle is a very small coal. Someone is sitting next to it."))
	it.position = Vector3(-15.8, Y3 + 1.0, -58)
	_root.add_child(it)
	_light(Vector3(-31, Y3 + 6.0, -58), Color(0.72, 0.82, 1.0), 3.0, 18.0)
	ash_floor(r, 7, 411)
	comb(Vector3(-24.4, Y3, -65.2), 10, 1.9, 437)
	comb(Vector3(-38.4, Y3, -56.0), 7, 1.1, 438)
	comb(Vector3(-23.6, Y3, -51.4), 5, 0.8, 439)
	_light(Vector3(-18.5, Y3 + 2.4, -58), Color(0.7, 0.8, 1.0), 1.4, 8.0)
	still(Vector3(-29, Y3 + 4, -58), Vector3(10, 4, 9), 80)
	dress_room("ledge3", 10, [Vector3(-18.5, 0, -58)])
	pots([Vector3(-39.2, Y3, -63.6), Vector3(-38.8, Y3, -51.8)])
	_say("ledge3", "Flick: \"There are seven little rooms hanging in the dark. The ones where we've been have a light on now!\"", func() -> bool: return coals_lit() > 0)
	_pack("ledge3", "ledge3", [["h", Vector3(-35, Y3 + 0.1, -53)], ["h", Vector3(-35, Y3 + 0.1, -63)]])


func _swept() -> void:
	var r: Room = enter("swept")
	var c := Vector3(-29.5, Y3, -32)
	r.back = c + Vector3(0.5, 0.3, -9.0)
	# heaps of ash, each swept into its own neat ring, and a broom
	for k in 9:
		var a: float = 0.42 + k * 0.66
		if k == 6:
			continue                 # (nothing in the way from the door)
		var p := c + Vector3(cos(a) * 8.2, 0, sin(a) * 7.4)
		_part(_root, MeshKit.blob(k, 0.22, 1.5, 0.55), stone("ash"), p + Vector3(0, 0.02, 0), Vector3(0.75, 0.42, 0.70))
		_part(_root, MeshKit.ring(1.05, 1.0, Vector2(0.07, 0.03), 28, 5), char_wood(), p + Vector3(0, 0.02, 0))
	var it := Interactable.new("Look at the heaps", 2.2, func() -> void: tell("Someone has swept the floor. There are neat little piles of ash, with a ring and a number around each one.\n\nThe last pile has no ring yet. It is about as much ash as you would leave behind.\n---\nFlick: \"Please walk around them, Ember. I think those are all you.\""))
	it.position = c + Vector3(1.0, 1.0, 5.4)
	_root.add_child(it)
	_part(_root, MeshKit.tube(PackedVector3Array([c + Vector3(1.4, 0.05, 7.4), c + Vector3(1.2, 0.09, 6.2), c + Vector3(1.0, 0.07, 5.4)]), [0.035, 0.035, 0.03], 7), oak(), Vector3.ZERO)
	_part(_root, MeshKit.tube(PackedVector3Array([c + Vector3(1.42, 0.10, 7.3), c + Vector3(1.52, 0.10, 8.0)]), [Vector2(0.10, 0.09), Vector2(0.30, 0.10)], 9), straw(), Vector3.ZERO)
	_light(c + Vector3(0, 5.4, 0), Color(0.72, 0.82, 1.0), 3.0, 18.0)
	for k in 5:                 # (and the strokes of the broom, round and round)
		inlay(c, 1.6 + k * 1.15, 0.05, "ash")
	dress_room("swept", 9)
	pots([c + Vector3(-10.0, 0, 2.0), c + Vector3(-10.4, 0, 0.8), c + Vector3(8.6, 0, 7.0)])
	_pack("swept", "swept", [["mourner", c + Vector3(-0.5, 0.1, 0.4)], ["g", c + Vector3(-5.4, 0.1, -3)]])


## The nest hangs from the roof with a perch at the other end of the rope. What is heavy goes down, and what is light
## goes up. She weighs exactly what she weighs.
func _nest_room() -> void:
	var r: Room = enter("nest")
	r.back = Vector3(-9.6, Y3 + 0.3, -31)
	pan_a = mover(PAN_A + Vector3(0, 0.9, 0), 2.1, 0.3)
	_part(pan_a, _nest_mesh(), straw(), Vector3(0, -0.28, 0), Vector3(2.35, 1.15, 2.35))
	pan_b = mover(PAN_B + Vector3(0, 0.3, 0), 1.35, 0.3)
	_part(pan_b, MeshKit.column([[-0.30, 0.9, 0.9], [-0.24, 1.32, 1.32], [-0.05, 1.38, 1.38], [0.0, 1.30, 1.30]], 20), stone("nest"), Vector3.ZERO)
	for k in 5:
		var a: float = k * 1.257
		_part(pan_b, MeshKit.tube(PackedVector3Array([Vector3(cos(a) * 1.3, -0.15, sin(a) * 1.3), Vector3(cos(a) * 1.75, -0.02, sin(a) * 1.75), Vector3(cos(a + 0.2) * 2.05, 0.22, sin(a + 0.2) * 2.05)]), [0.10, 0.07, 0.02], 7), stone("nest"), Vector3.ZERO)
	# the ropes, up over a bough in the roof
	var beam_y: float = Y3 + 15.2
	for e: Array in [[pan_a, PAN_A, 1.9], [pan_b, PAN_B, 1.2]]:
		for k in 3:
			var a: float = TAU * k / 3.0 + 0.5
			var rope := MeshInstance3D.new()
			rope.mesh = MeshKit.column([[0.0, 0.035, 0.035], [1.0, 0.035, 0.035]], 6)
			rope.material_override = straw()
			_root.add_child(rope)
			_ropes.append([rope, e[0], Vector3(cos(a), 0, sin(a)) * float(e[2]), Vector3((e[1] as Vector3).x, beam_y, (e[1] as Vector3).z)])
	root(PackedVector3Array([Vector3(-12.6, Y3 + 12.4, -30.4), Vector3(-5, beam_y + 0.2, -29.6), Vector3(0, beam_y + 0.5, -29.4), Vector3(5, beam_y + 0.2, -29.6), Vector3(12.4, Y3 + 12.6, -30.0)]), 0.55, 0.42, "nest")
	for p: Vector3 in [PAN_A, PAN_B]:
		_part(_root, MeshKit.ring(0.52, 0.52, Vector2(0.10, 0.10), 20, 7), straw(), Vector3(p.x, beam_y + 0.25, p.z)).rotation.z = PI * 0.5
	# the high shelf, and everybody who is not on it
	slab([sector2(Vector2(0, -31), 4.7, 13.0, 48.0, 132.0)], Y3 + TOP_Y, 0.9, rings("nest", Vector2(0, -31)))
	for a: float in [0.98, 1.57, 2.16]:
		var e: Vector2 = r.edge(a, 0.5)
		root(PackedVector3Array([Vector3(e.x, Y3 + 7.0, e.y), Vector3(e.x * 0.92, Y3 + 10.6, lerpf(-31, e.y, 0.90)), Vector3(e.x * 0.7, Y3 + TOP_Y - 0.7, lerpf(-31, e.y, 0.66))]), 0.6, 0.35, "nest")
	chest_k3 = key_chest(Vector3(-2.6, Y3 + TOP_Y, -24.6), PI - 0.3, false, "k3")
	coal("nest", Vector3(2.4, Y3 + TOP_Y, -24.8), "The straw turns gold. There are still no birds in the nest, but now there is room for some.\n---\nFlick, quietly: \"Hello?\"\n---\nNobody answers, but he looks glad that he asked.")
	for k in 9:         # perches, with nobody on them
		var a: float = 0.4 + k * 0.66
		var y: float = 3.4 + 1.25 * fmod(k * 2.0, 7.0)
		var t: Transform3D = wall_spot(r, a, 0.1, y)
		if y > r.h * 0.58:
			continue
		_part(_root, MeshKit.tube(PackedVector3Array([t * Vector3(0, 0, -0.2), t * Vector3(0.1, 0.12, 0.8), t * Vector3(-0.1, 0.05, 1.7)]), [0.16, 0.10, 0.03], 7), stone("nest"), Vector3.ZERO)
		if k % 2 == 0:
			nest(t * Vector3(0, 0.12, 0.9), 0.42)
	carving(Vector3(-2.2, Y3, -39.4), 0.1, T_NEST)
	sigh(Vector3(8.4, Y3 + 0.02, -36.4))
	_light(Vector3(0, Y3 + 5.0, -31), Color(1.0, 0.84, 0.52), 3.2, 19.0)
	ash_floor(r, 6, 412)
	for e: Array in [[-8.6, -24.0, 0.8], [9.4, -26.0, 0.65], [-9.4, -36.4, 0.6]]:
		nest(Vector3(e[0], Y3 + 0.02, e[1]), e[2])
	_light(Vector3(0, Y3 + 11.4, -30), Color(1.0, 0.84, 0.52), 2.6, 14.0)
	_light(Vector3(0, Y3 + TOP_Y + 2.0, -25.4), Color(1.0, 0.86, 0.56), 1.8, 7.0)
	beam(Vector3(1.0, Y3 + 16.6, -28), Vector3(0, Y3 + 0.2, -32), 0.9, 2.8, Color(0.8, 0.86, 1.0), 0.07)
	still(Vector3(0, Y3 + 6, -30), Vector3(10, 6, 9), 110)
	litter(r, 40, 5, Color(0.66, 0.66, 0.70))
	dress_room("nest", 7)
	_say("nest", "Flick: \"It's a nest! It's a really, really big one. But where is everybody?\"")
	_pack("nest", "nest", [["t", Vector3(1, Y3 + 0.1, -36)]])


## Is there somebody in the nest?
func _heavy(ember: EmberPlayer) -> bool:
	var on_it := func(n: Node3D) -> bool:
		var d: Vector3 = n.global_position - pan_a.global_position
		return Vector2(d.x, d.z).length() < 2.1 and d.y > -0.5 and d.y < 0.9
	if leaving != null and is_instance_valid(leaving) and on_it.call(leaving):
		return true
	for n in get_tree().get_nodes_in_group("raised"):
		if on_it.call(n as Node3D):
			return true
	return ember._ash <= 0.0 and on_it.call(ember) and (ember.is_on_floor() or ember.hatching)


func _tick_nest(ember: EmberPlayer, delta: float) -> void:
	var down: bool = _heavy(ember)
	var ya: float = Y3 + (0.20 if down else 0.90)
	var yb: float = Y3 + (7.2 if down else 0.30)
	pan_a.position.y = move_toward(pan_a.position.y, ya, delta * 0.7)
	var was: float = pan_b.position.y
	pan_b.position.y = move_toward(was, yb, delta * (2.0 if down else 1.5))
	if leaving != null and is_instance_valid(leaving):
		var d: Vector3 = leaving.global_position - pan_a.global_position
		if Vector2(d.x, d.z).length() < 2.1 and absf(d.y) < 0.9:
			leaving.global_position.y = pan_a.global_position.y
	for e: Array in _ropes:
		var from: Vector3 = (e[1] as Node3D).position + (e[2] as Vector3)
		var to: Vector3 = e[3]
		var d: Vector3 = to - from
		var up: Vector3 = d.normalized()
		var side: Vector3 = up.cross(Vector3.FORWARD).normalized()
		(e[0] as Node3D).transform = Transform3D(Basis(side, up * d.length(), side.cross(up)), from)
	if down and pan_b.position.y > Y3 + 7.1 and once("balance") and _live:
		tell("Flick: \"The other you weighs just as much as you do, so it goes up and down like a seesaw!\"" if leaving != null and is_instance_valid(leaving) else "The nest goes down and the perch goes up, but there is nobody on the perch.")


## A gate that somebody is holding from the other side. It will not have her near it. It lifts as she goes away.
func _gate_room() -> void:
	var r: Room = enter("gate")
	var c := Vector3(-28, Y3, -86.5)
	r.back = Vector3(-28.6, Y3 + 0.3, -77.4)
	for e: Array in [[-39.0, -30.0, 0.0, 8.8], [-26.0, -17.0, 0.0, 8.8], [-30.0, -26.0, 3.6, 8.8]]:
		var w: float = float(e[1]) - float(e[0])
		var b := _slab_wall(Vector3((float(e[0]) + float(e[1])) * 0.5, Y3 + (float(e[2]) + float(e[3])) * 0.5, GATE_Z), Vector3(0.9, float(e[3]) - float(e[2]), w))
		b.rotation.y = PI * 0.5
	gate = StaticBody3D.new()
	gate.position = Vector3(-28, Y3 + 1.8, GATE_Z)
	_root.add_child(gate)
	WorldProps.collider(gate, Vector3(4.0, 3.6, 0.5), Vector3.ZERO)
	var list: Array = []
	for k in 8:
		list.append([MeshKit.round_box(Vector3(0.49, 3.6, 0.32), 0.05, 0.05, k), Transform3D(Basis.IDENTITY, Vector3((k - 3.5) * 0.505, 0, 0))])
	_part(gate, bunch(list), oak(), Vector3.ZERO)
	var fe: Array = []
	for y: float in [-1.2, 0.1, 1.35]:
		fe.append([MeshKit.round_box(Vector3(4.0, 0.22, 0.42), 0.04, 0.03, 2), Transform3D(Basis.IDENTITY, Vector3(0, y, 0))])
	_part(gate, bunch(fe), iron(), Vector3.ZERO)
	for sx: float in [-1.0, 1.0]:      # what is holding it: ten fingers, under the bottom edge
		for f in 5:
			_part(gate, MeshKit.tube(PackedVector3Array([Vector3(sx * 0.7 + (f - 2) * 0.12, -1.30, 0.20), Vector3(sx * 0.7 + (f - 2) * 0.12, -1.58, 0.30), Vector3(sx * 0.7 + (f - 2) * 0.12, -1.78, 0.22)]), [0.045, 0.05, 0.035], 6), ash_mat("web", 3.0, 0.0, Color(0.46, 0.465, 0.49), Color(0.12, 0.125, 0.145)), Vector3.ZERO)
	# and who it is
	holder = Node3D.new()
	holder.position = Vector3(-28, Y3, GATE_Z - 1.15)
	_root.add_child(holder)
	var girl := _part(holder, KeepEcho.shape({"left": Vector3(0.34, 1.35, 0.52), "right": Vector3(-0.34, 1.15, 0.55), "lean": 0.35, "robe": true}), ash_mat("girl", 6.0, 0.0), Vector3.ZERO)
	girl.set_instance_shader_parameter("warm", 0.25)
	gate_it = Interactable.new("Tell her she can stop now", 2.0, _let_gate_go)
	gate_it.position = Vector3(-28, Y3 + 1.0, GATE_Z - 1.6)
	_root.add_child(gate_it)
	coal("gate", Vector3(-33.0, Y3, -92.4), "The stone turns blue again. This gate was never closed to keep anyone in.")
	carving(Vector3(-23.8, Y3, -79.6), -0.5, T_GATE)
	_light(Vector3(-28, Y3 + 5.0, -78.6), Color(1.0, 0.80, 0.56), 2.4, 12.0)
	_light(Vector3(-28, Y3 + 5.0, -91), Color(1.0, 0.80, 0.56), 2.8, 14.0)
	ash_floor(r, 6, 413)
	dress_room("gate", 9, [Vector3(-38, 0, -83), Vector3(-18, 0, -83)])
	pots([Vector3(-36.0, Y3, -87.4), Vector3(-20.8, Y3, -78.8)])
	_say("gate", "The gate is open, and you can see through to the other side.\n\nWhen you take a step toward it, it comes down a little.\n---\nFlick: \"It was open a second ago!\"", func() -> bool: return not done("gate"))


func _tick_gate(ember: EmberPlayer, delta: float) -> void:
	if done("gate"):
		return
	var d: float = 99.0
	if absf(ember.global_position.y - Y3) < 6.0:
		d = flat_dist(ember.global_position, Vector3(-28, 0, GATE_Z))
	var want: float = smoothstep(4.0, 11.5, d)
	# (it comes down slowly, as a heavy thing would, and goes up quicker than you would like)
	gate_open = move_toward(gate_open, want, delta * (0.42 if want < gate_open else 0.9))
	gate.position.y = Y3 + 1.8 + 3.55 * gate_open


func _let_gate_go() -> void:
	if done("gate"):
		return
	mark("gate")
	gate_it.enabled = false
	Sfx.play("stone", -3.0, 0.6)
	create_tween().tween_property(gate, "position:y", Y3 + 1.8 + 3.55, 1.2)
	var girl := holder.get_child(0) as MeshInstance3D
	var tw := create_tween()
	tw.tween_method(func(k: float) -> void: girl.set_instance_shader_parameter("hold", k), 1.0, 0.0, 1.8)
	tw.tween_callback(holder.queue_free)
	tell("She does not turn around. After a while she lets go of the gate with one hand, and nothing happens. Then she lets go with the other.\n---\nShe takes a long breath, and then she is gone.")


func _likeness() -> void:
	var r: Room = enter("likeness")
	var c := Vector3(0, Y3, -88.5)
	r.back = c + Vector3(-11.0, 0.3, 0.5)
	# seven along the north wall and round the ends of it, and one by itself on the south
	for i in 8:
		var a: float = deg_to_rad(208.0 + i * 21.0) if i < 7 else deg_to_rad(90.0)
		var t: Transform3D = wall_spot(r, a, 0.42, 2.1)
		mural(t.origin, t.basis.get_euler().y, T_NAMES[i], ROBES[i] if i < 7 else Color(0.74, 0.11, 0.10), i % 2 == 1 or i > 3, [1, 2, 3, 4, 5, 6, 7, 0][i])
		var m := _root.get_child(_root.get_child_count() - 1) as Node3D
		for q in m.get_children():
			if q.has_meta("nobake"):
				((q as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("age", 0.0 if i == 7 else 0.75)
			if q is Interactable:
				(q as Interactable).reach = 1.8
		_light(t * Vector3(0, 1.8, 1.6), Color(1.0, 0.88, 0.70), 1.4, 4.8)
	_light(c + Vector3(0, 5.6, 0), Color(1.0, 0.88, 0.70), 2.8, 18.0)
	ash_floor(r, 6, 414)
	for e: Array in [[-3.2, 0.0], [3.2, 0.0]]:         # somewhere to sit and look at them
		crate(c + Vector3(e[0], 0, 1.4), Vector3(2.4, 0.46, 0.8), float(e[0]) * 0.03, stone("ash"))
	still(c + Vector3(0, 3, 0), Vector3(11, 2.6, 9), 60)
	flakes(r, 15, 1.6, 14)
	lock_black = way_lock("likeness", "black", "l3", 0.35)
	_say("likeness", "There are paintings on all the walls. You have seen them before, in other places. Someone copied them from memory, with hands that were not very steady.\n---\nFlick: \"He painted you so many times. I think he misses you.\"")
	_pack("likeness", "likeness", [["g", c + Vector3(5, 0.1, 3.5)], ["g", c + Vector3(-1.5, 0.1, 5.0)]])


## A floor like still water at night, and somebody standing in the middle of it.
func _black() -> void:
	var r: Room = enter("black")
	r.back = Vector3(16.4, Y3 + 0.3, -88.0)
	black_in = way_door("likeness", "black", false, 0.85)
	black_out = way_door("black", "candle", not done("other"), 0.3)
	# tall leaves of black glass round the wall, that give back only half of what stands in front of them
	for k in 12:
		var a: float = 0.26 + k * 0.5236
		var e: Vector2 = r.edge(a)
		var ok := true
		for o: Dictionary in r.openings:
			if _faces(r, o, e) and absf(_along(o, e) - float(o["g"])) < 3.6:
				ok = false
		if not ok:
			continue
		var t: Transform3D = wall_spot(r, a, 0.8, 0.0)
		var hold := Node3D.new()
		hold.transform = t
		_root.add_child(hold)
		_part(hold, MeshKit.shield_face(0.95, 0.7, 2.7, 0.03), paint("glass", Color(0.03, 0.035, 0.05), {"spec": 1.0, "pale": 0.0, "grain": 0.1, "outline": 0.0}), Vector3(0, 0.66, 0)).rotation.z = PI
		_part(hold, MeshKit.shield_rim(0.98, 0.74, 2.75, 0.03, 0.10), stone("mirror"), Vector3(0, 0.66, 0)).rotation.z = PI
	for k in 6:
		_part(_root, MeshKit.ring(2.2 + k * 2.2, 2.2 + k * 2.2, Vector2(0.03, 0.012), 64, 4), stone("mirror"), BLACK + Vector3(0, 0.012, 0))
	_light(BLACK + Vector3(0, 6.6, 0), Color(0.82, 0.90, 1.0), 4.4, 23.0)
	_light(BLACK + Vector3(-9, 3.4, 6.5), Color(0.62, 0.74, 1.0), 2.2, 13.0)
	_light(BLACK + Vector3(9, 3.4, -6.5), Color(0.62, 0.74, 1.0), 2.2, 13.0)
	still(BLACK + Vector3(0, 3, 0), Vector3(13, 3, 13), 100)
	flakes(r, 20, 1.8, 90)
	var stand: Array = []
	for a: float in [0.74, 2.31, 3.88, 5.45]:
		var at: Vector2 = r.edge(a, -1.3)
		stand.append(Vector3(at.x, Y3, at.y))
	fight_pots("other", stand, func() -> int: return 2 if done("other") else other_state)
	if not done("other"):
		other = HollowOther.new()
		other.home = BLACK
		other.position = BLACK + Vector3(0, 0.02, 0)
		other.rotation.y = PI * 0.5
		add_child(other)
		other.died.connect(_on_other_done)


func _tick_black(ember: EmberPlayer) -> void:
	if other == null or not is_instance_valid(other) or other_state >= 2:
		return
	# (the wall is as much as 15 m from the middle and the shut door 15.7: at 14.2 the fight began again whenever her back touched the wall)
	var inside: bool = here == "black" and flat_dist(ember.global_position, BLACK) < 16.2 and absf(ember.global_position.y - Y3) < 6.0
	if other_state == 0 and inside and flat_dist(ember.global_position, BLACK) < 11.0 and GameState.message_text == "":
		other_state = 1
		_move_door(black_in, false)
		var egg: PhoenixEgg = PhoenixEgg.out(get_tree())
		if egg != null:
			egg.take_back()
		other.wake()
		tell("She looks just like you, but her hair is not burning, and her sword is grey. She was waiting here with her back to the door.\n---\nTHE OTHER ONE\nShe knows everything you knew when you first picked up a sword.\n---\nFlick: \"She doesn't have anybody like me.\"")
	elif other_state == 1 and not inside and not ember.hatching:
		other_state = 0
		other.reset()
		_move_door(black_in, true)


func _on_other_done() -> void:
	other_state = 2
	mark("other")
	_move_door(black_in, true)
	_move_door(black_out, true)
	GameState.heal_full()
	tell("She lowers her sword and looks at it, as if she does not know why she has it.\n\nThen she looks at you for a long time, and sinks through the floor like ash.\n---\nFlick: \"I'm glad that's over. I didn't like it when you had to hit her.\"")


func _candle() -> void:
	var r: Room = enter("candle")
	var c := Vector2(28, -58)
	r.back = Vector3(28, Y3 + 0.3, -63.4)
	slab([sector2(c, 0.0, 11.0, 215.0, 325.0)], Y3, 0.8, rings("ash", c))
	# one real candle, on a real saucer. It has been burning for some time
	var at := Vector3(24.4, Y3, -61.6)
	_part(_root, MeshKit.blob(3, 0.2, 1.3, 0.5), stone("ash"), at, Vector3(0.6, 0.55, 0.6))
	var wax := Mats.toon(Color(0.96, 0.90, 0.76), {"outline": 0.008, "emission": Color(0.16, 0.10, 0.04)})
	_part(_root, MeshKit.column([[0.0, 0.10, 0.10], [0.02, 0.15, 0.15], [0.05, 0.16, 0.16], [0.04, 0.05, 0.05], [0.20, 0.045, 0.045], [0.22, 0.03, 0.03]], 12), wax, at + Vector3(0, 0.46, 0))
	_flames(_root, 0.13).position = at + Vector3(0, 0.68, 0)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.70, 0.36)
	l.light_energy = 2.2
	l.omni_range = 8.0
	l.position = at + Vector3(0, 1.4, 0.3)
	_root.add_child(l)
	var it := Interactable.new("Look at the candle", 2.0, func() -> void:
		GameState.heal_full()
		tell("This is an old candle, on a saucer from your own kitchen. You had been looking for that saucer.\n\nSomeone has sat here for a long time. You sit down for a moment, too.\n---\nAll your hearts are full again.\n---\nFlick: \"He was sitting right under our house, all alone. He could have knocked. We would have let him in.\""))
	it.position = at + Vector3(0.3, 1.0, 0.5)
	_root.add_child(it)
	flakes(r, 7, 1.2, 61)
	pots([Vector3(31.8, Y3, -62.4), Vector3(32.4, Y3, -61.4)])
	_say("candle", "This is a very small room with a candle in it.")


func _restore_middle() -> void:
	if done("gate"):
		gate.position.y = Y3 + 1.8 + 3.55
		holder.queue_free()
		gate_it.enabled = false
	if done("other"):
		other_state = 2
		_set_door(black_out, true)
		if other != null:
			other.queue_free()
			other = null
	if done("ledge3"):
		web3.part(true)
