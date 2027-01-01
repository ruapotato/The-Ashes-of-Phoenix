class_name HollowLower
extends HollowMiddle
## The Hollow, the two lowest levels.
##   y 10  the Landing, the Long Glass (three pairs of feet: key 4), the Still Air (three winds that have stopped), the
##         Fourth Ledge, the Stair (longer when nobody is waiting)
##   y 0   the Foot, the Kin (a fight), the Warm Room (down and under), Hearthvale, Home, and the last ledge

const GLASS := Vector3(28, Y4, -86)
const GLASS_Z := -87.0
const P_ONE := Vector3(23.6, Y4, -81.0)
const P_TWO := Vector3(28.0, Y4, -78.8)
const P_HERS := Vector3(32.4, Y4, -93.0)
const AIR := Vector3(28, Y4, -31)
const PILLAR := Vector3(25.4, Y4 + 11.2, -30.4)
const LIFT := Vector3(34.4, Y4, -25.2)
const SPIN := Vector2(-28, -31)
const POOL := Rect2(-25.5, -90.0, 15.0, 4.0)
const KIN := Vector3(-35, Y5, -60)
const PLAZA := Vector3(0, Y5, -90)
const GREAT_Z := -77.6

const T_GLASS := "SHE COPIES ME WHEN I SHOW HER SOMETHING.\n\nShe cannot do the things I have never seen."
const T_AIR := "THERE WAS A WIND.\n\nI caught it, and now it does not move anymore."
const T_STAIR := "THE STAIRS ARE LONGER\nWHEN NOBODY IS WAITING FOR YOU."
const T_GREAT := "Seven cold coals are lying in a ring. Behind them, a thick web closes the way."

# the long glass
var echo: HollowEcho
var trio: Array[FootPlate] = []
var chest_k4: Chest
var lock_stair: StaticBody3D
var _k4_up := false
# the still air
var gale_bridge: Gale
var gale_lift: Gale
var gale_top: Gale
var knot_red: Knot
var knot_blue: Knot
# the stair
var loops := 0
var stair_free := false
var _mist: MeshInstance3D
var _said_loop := 0
var stair_marks: FootPlate
# the kin
var kin_in: StaticBody3D
var kin_out: StaticBody3D
var kin_wave := 0                # 0 waiting, 1 and 2 fighting, 3 over
var _kin: Array = []
# hearthvale
var great: Curtain
var great_it: Interactable
var _seven: Array[MeshInstance3D] = []
var hearth: FireTarget
var folk: Array[Interactable] = []


func _plan_lower() -> void:
	_chamber("landing", "The Landing", "ash", Vector3(28, Y4, -58), 7.6, 7.6, 10.0, {"p": 5.0, "piers": 0, "tube": true, "sd": 9.0})
	_chamber("glass", "The Long Glass", "mirror", GLASS, 12.0, 10.0, 8.0, {"p": 3.4, "piers": 6})
	_chamber("air", "The Still Air", "aerie", AIR, 11.0, 10.0, 16.6, {"p": 2.2, "piers": 0, "floored": false, "low": 1.0})
	_chamber("ledge4", "The Fourth Ledge", "ash", Vector3(0, Y4, -29), 12.0, 11.0, 9.0, {"p": 2.8, "sides": 5, "piers": 5})      # five-sided, like something in a hive
	_chamber("loop", "The Stair", "stair", Vector3(-28, Y4, -31), 8.4, 8.4, 8.4, {"p": 2.0, "piers": 0, "floored": false, "low": 1.0, "sd": 2.0})

	_chamber("foot", "The Foot", "stair", Vector3(-28, Y5, -31), 8.4, 8.4, 10.0, {"p": 2.0, "piers": 0, "tube": true, "sd": 2.0})
	_chamber("kin", "The Kin", "ash", KIN, 15.0, 14.5, 11.4, {"p": 2.6, "piers": 11})
	_chamber("warm", "The Warm Room", "ash", Vector3(-28, Y5, -87), 7.8, 7.6, 6.6, {"p": 2.4, "piers": 5, "low": 5.0})
	_chamber("plaza", "Hearthvale", "village", PLAZA, 15.0, 13.0, 15.0, {"p": 2.2, "piers": 0, "low": 5.0})
	_chamber("home", "Home", "home", Vector3(28, Y5, -89), 7.4, 7.0, 6.0, {"p": 2.1, "piers": 0})

	_way("landing", "n", "glass", 28.0)
	_way("landing", "s", "air", 28.0)
	_way("air", "w", "ledge4", -31.0)
	_way("ledge4", "w", "loop", -31.0)
	_way("foot", "n", "kin", -28.0)
	_way("kin", "n", "warm", -28.0)
	_way("plaza", "e", "home", -89.0)
	join("candle", "landing")
	join("loop", "foot")
	join("warm", "plaza")
	_gape("ledge4", "n", 0.0, 4.6, 6.0)
	_gape("plaza", "s", 0.0, 3.4, 5.4)
	_cut("warm", rect_poly(POOL.position.x, POOL.end.x, POOL.position.y, POOL.end.y), false)
	_cut("plaza", rect_poly(POOL.position.x, POOL.end.x, POOL.position.y, POOL.end.y), false)


func _build_lower() -> void:
	_landing()
	_glass_room()
	_still_air()
	_ledge4()
	_loop()
	_kin_room()
	_warm()
	_plaza()
	_home()


# ====================================================================== y 10

func _landing() -> void:
	var c := Vector2(28, -58)
	enter("landing")
	R("landing").back = Vector3(29.6, Y4 + 0.3, -62.3)          # (by the north door, clear of the stair: it used to be under the low end of it)
	var body := StaticBody3D.new()
	body.position = Vector3(c.x, 0, c.y)
	_root.add_child(body)
	steps_round(body, 3.0, 6.3, deg_to_rad(323.0), deg_to_rad(323.0 + 285.0), Y3, Y4 + 0.02, stone("ash"), 0.5, R("landing"))
	_newel(c, Y4, Y3, 3.0, deg_to_rad(323.0), deg_to_rad(608.0), Y3, Y4)
	_light(Vector3(c.x, Y4 + 3.4, c.y), Color(0.7, 0.8, 1.0), 2.4, 12.0)
	for a: float in [0.2, 2.6, 3.6]:
		pods(R("landing"), a, 1.7 if a == 2.6 else 2.4 + 1.6 * fmod(a, 1.3), int(a * 10.0))          # (that one is under the steps)
	sconce(R("landing"), PI, 4.6)
	sconce(R("landing"), 0.7, 5.2)
	pots([Vector3(33.4, Y4, -61.4), Vector3(33.8, Y4, -60.4)])
	_say("landing", "Flick: \"It's so cold down here. My feet are freezing.\"")


## A long room with bars down the middle, and somebody on the other side who does as she is shown.
func _glass_room() -> void:
	var r: Room = enter("glass")
	r.back = Vector3(28, Y4 + 0.3, -77.6)
	bars(Vector3(28, Y4 + 4.0, GLASS_Z), Vector3(25.0, 8.0, 0.12))
	for x: float in [-9.0, -4.5, 0.0, 4.5, 9.0]:
		_part(_root, MeshKit.tube(PackedVector3Array([Vector3(28 + x, Y4 - 0.05, GLASS_Z), Vector3(28.06 + x, Y4 + 3.0, GLASS_Z), Vector3(28 + x, Y4 + 7.9, GLASS_Z)]), [0.42, 0.22, 0.40], 9), stone("mirror"), Vector3.ZERO)
	for p: Vector3 in [P_ONE, P_TWO, P_HERS]:
		var fp := foot_plate(p, 0.0 if p == P_HERS else PI, 1.05)
		fp.changed.connect(func(_d: bool) -> void: _trio())
		trio.append(fp)
	echo = HollowEcho.new()
	echo.home = Vector3(28, Y4 + 0.02, -95.0)
	echo.position = echo.home
	add_child(echo)
	trio[2].other = echo
	# the lines between the marks, let into the floor, so that three can be seen to be one thing
	for e: Array in [[P_ONE, P_TWO], [P_TWO, P_HERS], [P_HERS, P_ONE]]:
		var a: Vector3 = e[0]
		var b: Vector3 = e[1]
		_part(_root, MeshKit.tube(PackedVector3Array([a.lerp(b, 0.12) + Vector3(0, 0.012, 0), a.lerp(b, 0.5) + Vector3(0, 0.012, 0), a.lerp(b, 0.88) + Vector3(0, 0.012, 0)]), [Vector2(0.05, 0.012), Vector2(0.05, 0.012), Vector2(0.05, 0.012)], 6, Vector3.RIGHT), stone("ash"), Vector3.ZERO)
	chest_k4 = key_chest(Vector3(19.6, Y4 - 1.6, -83.4), PI * 0.5, false, "k4")
	carving(Vector3(32.6, Y4, -79.4), PI + 0.5, T_GLASS)
	var it := Interactable.new("Hold up your hand", 1.6, func() -> void: tell("You hold up your hand, and the girl behind the glass holds up hers. She copies everything you do.\n---\nFlick: \"I think she's nice. She's just never been anywhere.\""))
	it.position = Vector3(28, Y4 + 1.0, GLASS_Z + 0.9)
	_root.add_child(it)
	_light(Vector3(28, Y4 + 5.6, -81.5), Color(0.82, 0.90, 1.0), 2.8, 13.0)
	_light(Vector3(28, Y4 + 5.6, -92.5), Color(0.82, 0.90, 1.0), 2.8, 13.0)
	still(Vector3(28, Y4 + 3, -86), Vector3(10, 3, 8), 50)
	dress_room("glass", 6, [Vector3(16, 0, -86.5), Vector3(40, 0, -86.5), Vector3(18, 0, -83)])
	pots([Vector3(36.0, Y4, -80.0)])


func _tick_glass(ember: EmberPlayer) -> void:
	var p: Vector3 = ember.global_position
	if here != "glass" or absf(p.y - Y4) > 5.0 or p.z > -77.0:       # (step back to the door, and it begins again)
		if echo.awake:
			echo.awake = false
			if not done("glass"):
				GameState.toast("Behind the bars she has gone back to the start as well")
			echo.global_position = echo.home
			echo.rotation.y = 0.0
		return
	if not echo.awake and p.z < -79.0 and p.z > GLASS_Z:
		echo.awake = true
		echo.global_position = Vector3(p.x, Y4 + 0.05, GLASS_Z * 2.0 - p.z)
		if once("echo"):
			tell("She is on the other side of the bars. When you take a step, she takes a step too.")


func _trio() -> void:
	if done("glass"):
		return
	for p in trio:
		if not p.down:
			return
	mark("glass")
	_raise_k4(false)
	tell("You are standing on all three plates at the same time.\n\nSomething comes up out of the floor by the west wall.\n---\nFlick: \"Now there are three of you! That's so strange, and so useful!\"")


func _raise_k4(at_once: bool) -> void:
	_k4_up = true
	chest_k4._inter.enabled = not chest_k4.taken
	if at_once:
		chest_k4.position.y = Y4
	else:
		Sfx.play("stone", -4.0, 0.7)
		create_tween().tween_property(chest_k4, "position:y", Y4, 1.6).set_trans(Tween.TRANS_SINE)


## A chamber of red rock with a drop in the middle, and three winds lying about in it where they stopped. The red
## ribbon ties two: one that lies across the drop like a plank, and one that stands on end in the far corner. The blue
## one lies across the top, over the mouth of the other, and runs to the pillar.
func _still_air() -> void:
	var r: Room = enter("air")
	var c2 := Vector2(28, -31)
	r.back = Vector3(28, Y4 + 0.3, -38.6)
	slab([sector2(c2, 6.9, 12.0, 148.0, 334.0)], Y4, 1.2, rings("aerie", c2))
	slab([sector2(c2, 6.3, 12.0, 20.0, 74.0)], Y4, 1.2, rings("aerie", c2))
	for e: Array in [[148.0, 334.0, 6.9], [20.0, 74.0, 6.3]]:
		_crag(c2, e[2], e[0], e[1], Y4 - 1.1)
	# the drop
	var pit := _part(_root, MeshKit.tube(PackedVector3Array([Vector3(28, Y4 - 14, -31), Vector3(28, Y4 - 6, -31), Vector3(28, Y4 - 0.4, -31)]), [Vector2(9.0, 8.0), Vector2(11.2, 10.4), Vector2(11.6, 10.8)], 40, Vector3.RIGHT, false, false), tint("pit", Color(0.30, 0.13, 0.09), {"double_sided": true, "outline": 0.0, "grain": 0.5, "grain_scale": 0.8, "pale": 0.0}), Vector3.ZERO)
	pit.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_part(_root, MeshKit.column([[0.0, 9.4, 8.4], [0.02, 9.4, 8.4]], 40), soot_mat(), Vector3(28, Y4 - 13.6, -31))
	# the pillar
	var pil := StaticBody3D.new()
	pil.position = Vector3(PILLAR.x, 0, PILLAR.z)
	_root.add_child(pil)
	var prof: Array = []
	for k in 13:
		var y: float = Y4 - 13.0 + 24.2 * k / 12.0
		var w: float = 1.05 + 0.22 * sin(k * 1.9) + (0.65 if k == 12 else (0.3 if k == 11 else 0.0)) + 0.9 * exp(-(k as float))
		prof.append([y, w, w * 0.94])
	_part(pil, MeshKit.column(prof, 18), stone("aerie"), Vector3.ZERO)
	WorldProps.cyl(pil, 1.75, 0.8, Vector3(0, PILLAR.y - 0.8, 0))
	WorldProps.cyl(pil, 1.1, 23.0, Vector3(0, Y4 - 13.0, 0))
	coal("aerie", PILLAR + Vector3(-0.5, 0, 0), "All three winds start to blow at once, around and around the room.\n---\nFlick: \"The wind is back! Hold on tight!\"")
	# the winds
	gale_bridge = Gale.new(Vector3(35.9, Y4, -36.0), Vector3(36.0, Y4, -27.4), 2.2, 6.0, Color(0.90, 0.26, 0.14))
	gale_lift = Gale.new(LIFT + Vector3(0, 0.1, 0), LIFT + Vector3(0, 11.0, 0), 2.9, 8.5, Color(0.90, 0.26, 0.14))
	gale_top = Gale.new(LIFT + Vector3(0.9, 11.75, 0.5), PILLAR + Vector3(1.6, 0.55, 0.9), 3.0, 6.5, Color(0.16, 0.50, 0.86))
	for g: Gale in [gale_bridge, gale_lift, gale_top]:
		_root.add_child(g)
	knot_red = Knot.new(Color(0.90, 0.26, 0.14), oak())
	knot_red.position = Vector3(22.4, Y4, -38.4)
	knot_blue = Knot.new(Color(0.16, 0.50, 0.86), oak())
	knot_blue.position = Vector3(18.8, Y4, -26.9)
	_root.add_child(knot_red)
	_root.add_child(knot_blue)
	knot_red.undone.connect(func() -> void:
		gale_bridge.wake(14.0)
		gale_lift.wake(14.0)
		if once("red"):
			tell("The knot comes undone, and two winds start to blow.\n---\nFlick: \"It moved! But it's already getting weaker. We have to be quick.\""))
	knot_blue.undone.connect(func() -> void: gale_top.wake(18.0))
	carving(Vector3(32.0, Y4, -38.6), -0.3, T_AIR)
	# kites that were flying when it stopped
	for e: Array in [[24.0, 7.0, -36.0, 0.4], [31.5, 10.0, -35.0, 1.2], [22.0, 12.5, -27.0, 2.4]]:
		_kite(Vector3(e[0], Y4 + float(e[1]), e[2]), e[3])
	_light(AIR + Vector3(0, 6.0, 0), Color(1.0, 0.86, 0.66), 3.2, 17.0)
	_light(AIR + Vector3(-2, 13.4, 0), Color(0.86, 0.94, 1.0), 3.0, 14.0)
	still(AIR + Vector3(0, 7, 0), Vector3(8, 6, 7), 80)
	dress_room("air", 5, [Vector3(37, 0, -27), Vector3(37, 0, -36), Vector3(18, 0, -27)])
	_say("air", "Dust hangs in the air, and so do some kites. Nothing in here moves at all.\n---\nFlick: \"It's like somebody stopped the wind and kept it.\"")
	_pack("air", "air", [["c", Vector3(24, Y4 + 0.2, -38.4)], ["c", Vector3(20, Y4 + 0.2, -34.4)]])


## The raw underside of a shelf of rock.
func _crag(c: Vector2, r0: float, a0: float, a1: float, y: float) -> void:
	var list: Array = []
	var n: int = int((a1 - a0) / 9.0)
	for i in n:
		var a: float = deg_to_rad(lerpf(a0, a1, (i + 0.5) / n))
		var s: float = 0.8 + 0.5 * absf(sin(i * 2.3))
		list.append([MeshKit.blob(i % 6, 0.3, 1.3), Transform3D(Basis(Vector3.UP, -a).scaled(Vector3(1.6, 1.5 + s, 0.95)), Vector3(c.x + cos(a) * (r0 + 1.35), y - 1.75 - s, c.y + sin(a) * (r0 + 1.35)))])
	_part(_root, bunch(list), stone(_wing()), Vector3.ZERO)


func _kite(at: Vector3, yaw: float) -> void:
	var k := Node3D.new()
	k.position = at
	k.rotation = Vector3(-0.6, yaw, 0.2)
	_root.add_child(k)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var top := Vector3(0, 0.8, 0)
	var bot := Vector3(0, -1.1, 0)
	var l := Vector3(-0.7, 0.2, 0)
	var rr := Vector3(0.7, 0.2, 0)
	var mid := Vector3(0, 0.2, 0.16)
	for t: Array in [[top, mid, l], [top, rr, mid], [bot, l, mid], [bot, mid, rr]]:
		var nr: Vector3 = ((t[1] as Vector3) - t[0]).cross((t[2] as Vector3) - t[0]).normalized()
		for v: Vector3 in t:
			st.set_normal(nr)
			st.set_uv(Vector2(0, v.y))
			st.add_vertex(v)
	_part(k, st.commit(), tint("kite", Color(0.92, 0.56, 0.20), {"color2": Color(0.98, 0.88, 0.62), "double_sided": true, "outline": 0.0, "pale": 0.8}), Vector3.ZERO)
	_part(k, MeshKit.tube(PackedVector3Array([top, mid, bot]), [0.03, 0.035, 0.03], 5), oak(), Vector3.ZERO)
	_part(k, MeshKit.tube(PackedVector3Array([l, mid, rr]), [0.025, 0.03, 0.025], 5), oak(), Vector3.ZERO)
	var tail := PackedVector3Array()
	for i in 9:
		tail.append(bot + Vector3(0.10 * sin(i * 1.4), -0.05 * i, -0.45 * i))
	_part(k, MeshKit.tube(tail, _same(0.025, 9), 5), straw(), Vector3.ZERO)
	for i in range(1, 9, 2):
		_part(k, MeshKit.round_box(Vector3(0.34, 0.14, 0.03), 0.02), tint("bow", Color(0.16, 0.50, 0.80), {"pale": 0.4}), tail[i])


func _tick_air(ember: EmberPlayer) -> void:
	if here == "air" and ember.global_position.y < Y4 - 6.0 and ember.global_position.y > Y4 - 12.0 and flat_dist(ember.global_position, AIR) < 12.0:
		put_back(ember, R("air").back, false)
		Sfx.play("wisp", -8.0, 0.7)
		if once("air_fell"):
			tell("You fall, but something in the dark puts you back.")


func _ledge4() -> void:
	var r: Room = enter("ledge4")
	r.back = Vector3(8.0, Y4 + 0.3, -31)
	lip("ledge4", "n", 0.0, 4.6, 4.2)
	var it := Interactable.new("Look down", 2.4, func() -> void: tell("The bottom is close now.\n\nSomeone tall and grey is sitting there. He is holding his hands over a small coal to warm them.\n---\nFlick: \"Is he cold?\""))
	it.position = Vector3(0, Y4 + 1.0, -43.2)
	_root.add_child(it)
	lock_stair = way_lock("ledge4", "loop", "l4", 0.45)
	_light(Vector3(0, Y4 + 5.4, -28.5), Color(0.70, 0.80, 1.0), 3.0, 18.0)
	ash_floor(r, 7, 415)
	comb(Vector3(7.2, Y4, -35.4), 9, 1.6, 440)
	comb(Vector3(-8.6, Y4, -27.4), 6, 1.0, 441)
	_light(Vector3(0, Y4 + 2.4, -41.5), Color(0.8, 0.76, 0.8), 1.4, 8.0)
	still(Vector3(0, Y4 + 3, -30), Vector3(10, 3, 10), 80)
	dress_room("ledge4", 10, [Vector3(0, 0, -40)])
	pots([Vector3(7.6, Y4, -22.6), Vector3(-7.6, Y4, -35.6), Vector3(-8.2, Y4, -34.6)])
	sigh(Vector3(-6.4, Y4 + 0.02, -23.6))
	_pack("ledge4", "ledge4", [["D", Vector3(-3, Y4 + 0.1, -32)], ["m", Vector3(2, Y4 + 3, -34)], ["m", Vector3(-3, Y4 + 3, -36)]])


## A stair of two turns that goes on for as long as she goes down it. If somebody is standing at the top, it is a stair.
func _loop() -> void:
	var r: Room = enter("loop")
	r.back = Vector3(-21.4, Y4 + 0.3, -31.8)
	for h in 2:
		slab([sector2(SPIN, 5.5, 9.0, h * 180.0, h * 180.0 + 180.0)], Y4, 0.8, rings("stair", SPIN))
	stair_marks = foot_plate(Vector3(SPIN.x + cos(-0.62) * 7.0, Y4, SPIN.y + sin(-0.62) * 7.0), -PI * 0.5 - 0.62)
	carving(Vector3(SPIN.x + cos(0.62) * 7.0, Y4, SPIN.y + sin(0.62) * 7.0), PI * 0.5 - 0.62 + PI, T_STAIR)
	_light(Vector3(-28, Y4 + 5.0, -31), Color(1.0, 0.80, 0.48), 2.6, 13.0)
	for a: float in [1.2, 2.3, 3.4, 4.6]:
		sconce(r, a, 2.4, 1.2, 6.0)
	enter("foot")
	R("foot").back = Vector3(-28, Y5 + 0.3, -37.5)             # (clear of the last steps)
	var body := StaticBody3D.new()
	body.position = Vector3(SPIN.x, 0, SPIN.y)
	_root.add_child(body)
	steps_round(body, 2.4, 5.42, 0.0, TAU * 2.0, Y4, Y5 + 0.02, stone("stair"), 0.5)
	_newel(SPIN, Y5, Y4, 2.4, 0.0, TAU * 2.0, Y4, Y5)
	# it stands free in the shaft, three metres from the wall: a rail on that side too, that can be felt
	var a_in := 0.6
	var a_out: float = TAU * 2.0 - 1.0
	var ya: float = lerpf(Y4, Y5, a_in / (TAU * 2.0))
	var yb: float = lerpf(Y4, Y5, a_out / (TAU * 2.0))
	_newel(SPIN, Y5, Y4, 5.22, a_in, a_out, ya, yb)
	var guard := StaticBody3D.new()
	guard.collision_layer = 4          # (bodies are stopped by it: not ash, and not the camera)
	guard.collision_mask = 0
	_root.add_child(guard)
	var n: int = int((a_out - a_in) / 0.2)
	for k in n:
		var u: float = (k + 0.5) / n
		var g: float = lerpf(a_in, a_out, u)
		WorldProps.collider(guard, Vector3(0.14, 1.3, 1.16), Vector3(SPIN.x + cos(g) * 5.33, lerpf(ya, yb, u) + 0.45, SPIN.y + sin(g) * 5.33), Vector3(0, -g, 0))
	# the wall of the shaft is the same at every turn
	for k in 8:
		for t in 2:
			var a: float = TAU * k / 8.0 + 0.3
			sconce(R("foot"), a, 2.6 + t * 5.0, 0.9, 5.0) if k % 2 == 0 else pods(R("foot"), a, 2.2 + t * 5.0, k)
	_mist = MeshInstance3D.new()
	_mist.mesh = MeshKit.column([[0.0, 7.9, 7.9], [0.05, 7.9, 7.9]], 40)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.030, 0.034, 0.048, 0.97)
	m.proximity_fade_enabled = true
	m.proximity_fade_distance = 1.6
	_mist.material_override = m
	_mist.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_mist)
	coal("stair", Vector3(-28, Y5, -31), "Little lights go on all the way up the shaft, one after another.")
	pots([Vector3(-34.0, Y5, -34.0), Vector3(-34.6, Y5, -32.8)])
	_say("loop", "The stairs go down and around, and you cannot see the bottom.\n---\nFlick: \"I'll count the steps!\"")
	_say("foot", "Flick: \"I counted all the steps, but I forgot the number.\"")


func _tick_loop(ember: EmberPlayer) -> void:
	_mist.visible = not stair_free and here in ["loop", "foot"] and not done("stair")
	var p: Vector3 = ember.global_position
	if _mist.visible:
		_mist.global_position = Vector3(SPIN.x, minf(p.y - 3.4, Y4 - 1.2), SPIN.y)
	if stair_free:
		return
	# is anybody up there?
	var wait_: Node3D = null
	if leaving != null and is_instance_valid(leaving):
		wait_ = leaving
	for n in get_tree().get_nodes_in_group("raised"):
		if (n as Raised).staying:
			wait_ = n as Node3D
	if wait_ != null and wait_.global_position.y > Y4 - 0.6 and wait_.global_position.y < Y4 + 4.0 and flat_dist(wait_.global_position, Vector3(SPIN.x, 0, SPIN.y)) < 9.0:
		stair_free = true
		mark("stair")
		Sfx.play("stone", -4.0, 0.5)
		if _live:
			tell("Somewhere below you, the stairs stop going around.\n---\nFlick: \"Look, I can see the bottom!\"" if wait_ == leaving else "Somewhere below you, the stairs stop going around.")
		return
	if p.y < Y5 + 1.4 and flat_dist(p, Vector3(SPIN.x, 0, SPIN.y)) < 7.6 and absf(p.x - SPIN.x) < 9.0:
		# one turn up, and nothing to show for it
		loops += 1
		ember.global_position.y += 5.0
		var main_: Node = get_tree().get_first_node_in_group("main")
		if main_ != null and main_.get("rig") is Node3D:
			(main_.get("rig") as Node3D).global_position.y += 5.0
		var egg: PhoenixEgg = PhoenixEgg.out(get_tree())
		if egg != null and egg.global_position.y < Y5 + 1.4 and flat_dist(egg.global_position, Vector3(SPIN.x, 0, SPIN.y)) < 7.6:
			egg.global_position.y += 5.0
		if loops == 2 and _said_loop < 1:
			_said_loop = 1
			tell("Flick: \"Four hundred and nine, four hundred and ten. Wait, that's my feather! I dropped it at step ninety. We're going around in circles!\"")
		elif loops == 5 and _said_loop < 2:
			_said_loop = 2
			tell("Flick: \"There's nobody at the top anymore. Nobody is waiting for us.\"")
		elif not ember.is_on_floor() and loops % 6 == 0:
			put_back(ember, R("loop").back, false)
			tell("You fall for a long time. Then something in the dark puts you back.")


# ====================================================================== y 0

## A round room where the last of them are.
func _kin_room() -> void:
	var r: Room = enter("kin")
	var c := KIN
	r.back = Vector3(-28, Y5 + 0.3, -41.6)
	kin_in = way_door("foot", "kin", false, 0.7)
	kin_out = way_door("kin", "warm", not done("kin"), 0.3)
	var who := lie_down(KeepEcho.shape({"spear": true, "helm": true}), 1.8, c + Vector3(-7.6, 0.03, 6.0))
	who.rotation.y = 0.8
	sigh(c + Vector3(9.4, 0.02, 4.6))
	_light(c + Vector3(0, 6.6, 0), Color(0.90, 0.82, 0.80), 3.6, 22.0)
	_light(c + Vector3(-8.4, 3.0, -7), Color(1.0, 0.70, 0.50), 1.8, 11.0)
	_light(c + Vector3(8.6, 3.0, -7), Color(0.80, 0.82, 1.0), 1.6, 11.0)
	_kin_seats(r)
	dress_room("kin", 11)
	still(c + Vector3(0, 4, 0), Vector3(12, 4, 12), 110)
	fight_pots("kin", [c + Vector3(11.6, 0, 1.4), c + Vector3(12.0, 0, 0.0), c + Vector3(-12.0, 0, -2.6), c + Vector3(-11.6, 0, 2.2)], func() -> int: return 2 if done("kin") else mini(kin_wave, 1))
	_say("kin", "It is warmer in here. That is strange, so far down.", func() -> bool: return done("kin"))


## What they have been sitting on, all along the wall: a low bench of pressed ash, worn into seats, with gaps in it.
func _kin_seats(r: Room) -> void:
	inlay(KIN, 5.4, 0.24, "ash")
	inlay(KIN, 9.6, 0.16, "ash")
	ash_floor(r, 9, 416)
	var body := StaticBody3D.new()
	_root.add_child(body)
	var list: Array = []
	for i in 24:
		var a: float = TAU * (i + 0.5) / 24.0
		var e: Vector2 = r.edge(a, -0.95)
		var ok: bool = i % 6 != 2
		for o: Dictionary in r.openings:
			if _faces(r, o, r.edge(a)) and absf(_along(o, r.edge(a)) - float(o["g"])) < float(o["w"]) + 2.2:
				ok = false
		for f: Dictionary in _fight_pots:
			for p: Vector3 in f["spots"]:
				ok = ok and Vector2(p.x, p.z).distance_to(e) > 2.0
		if not ok or Vector2(KIN.x - 7.6, KIN.z + 6.0).distance_to(e) < 3.2:
			continue
		var t: Transform3D = wall_spot(r, a, 0.95, 0.0)
		list.append([MeshKit.round_box(Vector3(2.5, 0.50 + 0.05 * sin(i * 2.0), 0.95), 0.14, 0.10, i % 6), t * Transform3D(Basis.IDENTITY, Vector3(0, 0.24, 0))])
		list.append([MeshKit.round_box(Vector3(0.34, 0.86 + 0.12 * sin(i * 3.1), 0.9), 0.12, 0.10, i % 5), t * Transform3D(Basis(Vector3.BACK, 0.06 * sin(i * 1.3)), Vector3(1.25, 0.40, 0))])
		var cs := WorldProps.collider(body, Vector3(2.5, 0.52, 0.95), t * Vector3(0, 0.25, 0))
		cs.basis = t.basis
	_part(_root, bunch(list), stone("ash"), Vector3.ZERO)


func _tick_kin(ember: EmberPlayer) -> void:
	if done("kin"):
		return
	var c := KIN
	var inside: bool = here == "kin" and flat_dist(ember.global_position, c) < 12.6 and absf(ember.global_position.y) < 6.0
	if kin_wave == 0 and _kin.is_empty() and here != "" and R(here).near.has("kin"):
		# they sit along the wall, as still as the stone, from before she can see in
		_wave_of(1, true)
		kin_wave = 0
	if kin_wave == 0 and inside and GameState.message_text == "":
		_move_door(kin_in, false)
		if alive(_kin) == 0:
			_wave_of(1, true)
		kin_wave = 1
		for e: Variant in _kin:
			FoeKit.hold(e, false)
		tell("Grey figures have been sitting along the wall. Now they stand up.\n---\nFlick: \"One of them over there doesn't look angry. I think he might help us.\"")
	elif kin_wave > 0 and kin_wave < 3:
		# (not `here`: beaten, she is put down in the way outside, which is no room at all, and the door stayed shut on her)
		if room_at(ember.global_position) != "kin" and not ember.hatching and flat_dist(ember.global_position, c) > 18.0:
			for e: Variant in _kin:
				if is_instance_valid(e):
					(e as Node).queue_free()
			_kin.clear()
			kin_wave = 0
			_move_door(kin_in, true)
		elif alive(_kin) == 0:
			if kin_wave == 1:
				_wave_of(2)
			else:
				kin_wave = 3
				mark("kin")
				_move_door(kin_in, true)
				_move_door(kin_out, true)
				spill([c + Vector3(-1, 0.1, 0), c + Vector3(1, 0.1, 0.4), c + Vector3(0, 0.1, -1)], 5)


## `waiting`: put down still (FoeKit.hold), before she comes in; otherwise they come up out of the floor.
func _wave_of(n: int, waiting: bool = false) -> void:
	kin_wave = n
	_kin.clear()
	var c := KIN
	var list: Array = [["c", Vector3(-8.4, 0.2, -5)], ["c", Vector3(8.4, 0.2, -5)], ["c", Vector3(0, 0.2, -10)], ["h", Vector3(5.6, 0.1, -8.4)]] if n == 1 else [["mourner", Vector3(0, 0.1, -5.4)], ["c", Vector3(-8.4, 0.2, -4)], ["m", Vector3(3, 3.0, -6)]]
	for e: Array in list:
		var got: Array = _spawn(e[0], c + (e[1] as Vector3))
		for f: Variant in got:
			if waiting:
				FoeKit.hold(f, true)
			else:
				FoeKit.puff_in(self, c + (e[1] as Vector3) + Vector3(0, 0.5, 0), Color(0.55, 0.52, 0.52), 18, 2.2)
		_kin.append_array(got)
	if not waiting:
		Sfx.play("wisp", -4.0, 0.6)


## A pool, as warm as a bath; and the only way on is under the wall.
func _warm() -> void:
	var r: Room = enter("warm")
	r.back = Vector3(-30.0, Y5 + 0.3, -84.0)
	var x0: float = POOL.position.x
	var x1: float = POOL.end.x
	var z0: float = POOL.position.y
	var z1: float = POOL.end.y
	var deep := 4.5
	stand_water("bath", rect_poly(x0, x1, z0, z1), Y5 - deep, Y5 - 0.25, Vector3.ZERO, true, false)
	slab([rect_poly(x0 - 0.4, x1 + 0.4, z0 - 0.4, z1 + 0.4)], Y5 - deep, 0.4, rings("ash", Vector2(-20, -88)))
	for e: Array in [[(x0 + x1) * 0.5, z0 - 0.3, x1 - x0 + 1.2, 0.6], [(x0 + x1) * 0.5, z1 + 0.3, x1 - x0 + 1.2, 0.6]]:
		_bank(Vector3(e[0], Y5 - 0.95 - (deep - 0.9) * 0.5, e[1]), Vector3(e[2], deep - 0.9, e[3]))
	for x: float in [x0 - 0.3, x1 + 0.3]:
		_bank(Vector3(x, Y5 - 0.95 - (deep - 0.9) * 0.5, (z0 + z1) * 0.5), Vector3(0.6, deep - 0.9, z1 - z0 + 1.2))
	# what is over it, between the one room and the other
	var over := StaticBody3D.new()
	_root.add_child(over)
	var a: float = R("warm").wall_at("e", -88.0) + 0.1
	var b: float = R("plaza").wall_at("w", -88.0) - 0.1
	WorldProps.collider(over, Vector3(b - a, 1.9, z1 - z0 + 1.4), Vector3((a + b) * 0.5, Y5 - 0.85, (z0 + z1) * 0.5))
	var list: Array = []
	for k in 7:
		var x: float = lerpf(a, b, (k + 0.5) / 7.0)
		list.append([MeshKit.tube(PackedVector3Array([Vector3(x, Y5 - 0.9, z0 - 0.6), Vector3(x, Y5 - 0.8, (z0 + z1) * 0.5), Vector3(x, Y5 - 0.9, z1 + 0.6)]), [Vector2(1.0, 0.62), Vector2(0.86, 0.62), Vector2(1.0, 0.62)], 9, Vector3.UP), Transform3D.IDENTITY])
	_part(over, bunch(list), stone("ash"), Vector3.ZERO)
	# lights in the water, to show which way
	for e: Array in [[-23.6, -2.6], [-17.6, -3.2], [-12.4, -2.4]]:
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.72, 0.42)
		l.light_energy = 2.4
		l.omni_range = 5.5
		l.position = Vector3(e[0], Y5 + float(e[1]), -88)
		_root.add_child(l)
		for k in 3:
			_part(_root, MeshKit.blob(k, 0.3, 1.5), glow_mat("ember", Color(1.0, 0.44, 0.12), 1.3), Vector3(float(e[0]) + 0.5 * k - 0.4, Y5 - deep + 0.05, -88.8 + 0.7 * k), Vector3.ONE * 0.16)
	_light(Vector3(-29, Y5 + 3.8, -87), Color(1.0, 0.74, 0.50), 2.2, 11.0)
	var it := Interactable.new("Put your hand in", 2.0, func() -> void: tell("The water is as warm as a bath. It goes under the wall, and there is a light on the other side.\n---\nFlick: \"I'm holding my breath! Go, go, go!\""))
	it.position = Vector3(x0 - 0.9, Y5 + 0.9, -88.0)
	_root.add_child(it)
	dress_room("warm", 4, [Vector3(-21, 0, -88)])
	pots([Vector3(-33.6, Y5, -83.8), Vector3(-34.2, Y5, -85.0), Vector3(-33.0, Y5, -90.6)])


func _bank(at: Vector3, size: Vector3) -> void:
	var b := StaticBody3D.new()
	b.position = at
	_root.add_child(b)
	WorldProps.collider(b, size, Vector3.ZERO)
	var bm := BoxMesh.new()
	bm.size = size
	_part(b, bm, stone("ash"), Vector3.ZERO)


## Hearthvale, from underneath. He never saw it. He has heard it, through the roots, for a very long time.
func _plaza() -> void:
	var r: Room = enter("plaza")
	r.back = Vector3(-8.4, Y5 + 0.3, -86.0)
	# the tree
	var t0 := Vector3(0, Y5, -93.0)
	var body := StaticBody3D.new()
	body.position = t0
	_root.add_child(body)
	WorldProps.cyl(body, 1.7, 14.0)
	_part(body, MeshKit.tube(MeshKit.bezier(Vector3(0, -0.2, 0), Vector3(0.4, 4, 0), Vector3(-0.7, 8, 0.4), Vector3(0.3, 14.6, 0), 11), [2.2, 1.75, 1.55, 1.42, 1.32, 1.24, 1.18, 1.14, 1.14, 1.2, 1.4, 1.8], 16), stone("village"), Vector3.ZERO)
	for k in 7:
		var a: float = TAU * k / 7.0 + 0.2
		root(PackedVector3Array([t0 + Vector3(cos(a) * 1.3, 1.5, sin(a) * 1.3), t0 + Vector3(cos(a) * 2.4, 0.6, sin(a) * 2.4), t0 + Vector3(cos(a) * 3.6, 0.12, sin(a) * 3.6), t0 + Vector3(cos(a) * 4.6, -0.2, sin(a) * 4.6)]), 0.6, 0.12, "village")
	var leaf := tint("leaf", Color(0.92, 0.36, 0.08), {"color2": Color(0.98, 0.64, 0.14), "pale": 0.45, "grain": 0.45, "grain_scale": 1.8})
	for k in 11:
		var a: float = k * 2.4
		var rr: float = 1.6 + 0.42 * k
		_part(_root, MeshKit.blob(40 + k % 5, 0.17, 1.0, 0.35), leaf, t0 + Vector3(cos(a) * rr, 11.2 + 0.8 * sin(k * 1.7), sin(a) * rr), Vector3(2.4, 1.7, 2.4))
	# the huts, as well as he could make out from the footsteps: all doors, and no windows
	for e: Array in [[-8.6, -98.0, 0.55, 1.0], [8.8, -98.2, -0.6, 0.95], [-10.6, -83.4, 2.0, 0.85], [9.6, -82.0, -2.2, 0.9]]:
		_hut(Vector3(e[0], Y5, e[1]), e[2], e[3])
	# the people. He has their voices, more or less
	var lines: Array = [
		[Vector3(-3.4, 0, -88.4), 0.5, {"robe": true, "hood": true, "spear": true}, "You cannot understand the old man with the stick. It is only a mumble, like a voice heard through a floor. But one word is clear: \"Ember.\""],
		[Vector3(4.2, 0, -87.0), -0.7, {"robe": true, "bun": true, "apron": true, "ladle": true}, "The woman mumbles something about bread. She is smiling, but she is not looking at you. Then she says \"Ember,\" quite clearly."],
		[Vector3(-6.4, 0, -91.6), 1.4, {"scale": 0.72}, "\"Ember! Ember!\" someone shouts.\n\nIt is a child made of ash. It is running, but it does not get anywhere."],
		[Vector3(6.8, 0, -92.0), -1.6, {"apron": true, "right": Vector3(-0.36, 1.2, 0.2)}, "This one only makes a knocking sound, like a hammer behind a wall.\n---\nFlick: \"That's Orra! That's what her hammer sounds like from down here.\""],
		[Vector3(1.8, 0, -83.4), 2.7, {"robe": true, "cap": true, "sit": false}, "\"She's asleep,\" this one says, quite clearly. \"Let her sleep.\"\n---\nThen it says the same thing again. He must have heard that very often."]]
	for e: Array in lines:
		folk.append(grey_person((e[0] as Vector3) + Vector3(0, Y5, 0), e[1], e[2], e[3]))
	# the ring of seven, and the web in it
	lip("plaza", "s", 0.0, 3.4, 4.6)
	great = curtain("plaza", "s", 0.0, 3.4, 5.4)
	var cold := Mats.toon(Color(0.20, 0.205, 0.23), {"outline": 0.010, "grain": 0.5, "grain_scale": 9.0})
	for i in 7:
		var u: float = -0.92 + i * 0.3067
		var y: float = arch(u * 0.97, 5.4) + 0.75
		var at := Vector3(u * 3.9, Y5 + maxf(y, 1.7), r.wall_at("s", u * 3.4) - 0.75)
		_part(_root, _nest_mesh(), straw(), at - Vector3(0, 0.14, 0), Vector3.ONE * 0.40)
		_seven.append(egg_shape(_root, at - Vector3(0, 0.10, 0), 0.42, cold))
		if i % 3 != 1:
			_part(_root, MeshKit.tube(PackedVector3Array([at + Vector3(0, -0.12, 0.65), at + Vector3(0, -0.22, 0.2), at + Vector3(0, -0.12, 0)]), [0.12, 0.09, 0.08], 6), stone("village"), Vector3.ZERO)
	great_it = Interactable.new("Look at the ring", 2.6, func() -> void:
		var n: int = 7 - coals_lit()
		tell(T_GREAT + "\n---\nFlick: \"%s\"" % ("%s still cold." % ["One's", "Two are", "Three are", "Four are", "Five are", "Six are", "All of them are"][clampi(n - 1, 0, 6)])))
	great_it.position = Vector3(0, Y5 + 1.0, GREAT_Z - 1.6)
	_root.add_child(great_it)
	_light(Vector3(-5, Y5 + 6.0, -87), Color(1.0, 0.86, 0.60), 3.2, 16.0)
	_light(Vector3(7, Y5 + 5.0, -93), Color(1.0, 0.86, 0.60), 2.8, 14.0)
	_light(Vector3(0, Y5 + 9.0, -88), Color(1.0, 0.80, 0.52), 2.4, 14.0)
	still(PLAZA + Vector3(0, 4, 0), Vector3(12, 4, 10), 80)
	litter(r, 24, 12, Color(0.62, 0.62, 0.66))
	flakes(r, 14, 3.0, 55)
	pots([Vector3(-11.4, Y5, -95.0), Vector3(11.8, Y5, -94.0), Vector3(12.4, Y5, -92.8)])
	spill([Vector3(9.6, Y5 + 0.1, -101.0), Vector3(-9.0, Y5 + 0.1, -101.2)], 10)
	_say("plaza", "There are huts here, with a big tree in the middle, and people standing around.\n---\nIt is Hearthvale. But everything is a little bit wrong, as if someone had built it who had never seen it, and only heard it.")


func _hut(at: Vector3, yaw: float, s: float) -> void:
	var b := StaticBody3D.new()
	b.position = at
	b.rotation.y = yaw
	b.scale = Vector3.ONE * s
	_root.add_child(b)
	_part(b, MeshKit.column([[-0.1, 2.0, 2.0], [0.25, 2.12, 2.12], [1.3, 2.10, 2.10], [2.3, 1.95, 1.95]], 20), tint("plaster", Color(0.93, 0.86, 0.72), {"pale": 0.95, "outline": 0.014}), Vector3.ZERO)
	_part(b, MeshKit.column([[2.0, 2.85, 2.85], [2.3, 2.70, 2.70], [3.2, 1.8, 1.8], [4.1, 0.9, 0.9], [4.8, 0.05, 0.05]], 20), tint("thatch", Color(0.80, 0.62, 0.28), {"color2": Color(0.56, 0.40, 0.18), "pale": 0.4, "grain": 0.5, "grain_scale": 5.0}), Vector3.ZERO)
	_part(b, MeshKit.ring(2.82, 2.82, Vector2(0.13, 0.12), 28), straw(), Vector3(0, 2.05, 0))
	for k in 5:       # doors, all the way round
		var a: float = TAU * k / 5.0
		var d := Node3D.new()
		d.position = Vector3(sin(a) * 2.02, 0, cos(a) * 2.02)
		d.rotation.y = a
		b.add_child(d)
		_part(d, MeshKit.round_box(Vector3(0.86, 1.62, 0.20), 0.05, 0.04, k), oak(), Vector3(0, 0.81, 0.05))
		_part(d, MeshKit.round_box(Vector3(1.10, 0.14, 0.28), 0.04, 0.04, k), char_wood(), Vector3(0, 1.70, 0.05))
		_part(d, _ball, brass(), Vector3(0.28 if k % 2 == 0 else -0.28, 0.82, 0.18), Vector3.ONE * 0.05)
	WorldProps.cyl(b, 2.2, 3.0)


## Her own house. He never saw that either; but it has a floor, and he has been under it.
func _home() -> void:
	var r: Room = enter("home")
	var c := Vector3(28, Y5, -89)
	r.back = c + Vector3(-4.8, 0.3, 0)
	_bed(c + Vector3(3.6, 0, -2.6), -PI * 0.5 - 0.35, Color(0.85, 0.36, 0.12), true)
	_bed(c + Vector3(4.0, 0, 1.3), -PI * 0.5 + 0.12, Color(0.45, 0.46, 0.50), false)
	var i1 := Interactable.new("Look at the bed", 1.7, func() -> void: tell("This is a copy of your bed. It even squeaks in the same place."))
	i1.position = c + Vector3(1.7, 0.8, -2.2)
	_root.add_child(i1)
	var i2 := Interactable.new("Look at the other bed", 1.7, func() -> void: tell("There is a second bed next to it, and it is made up very neatly.\n\nNobody has ever slept in it.\n---\nFlick does not say anything."))
	i2.position = c + Vector3(1.9, 0.8, 1.5)
	_root.add_child(i2)
	# the hearth: the last cold one
	var hold := Node3D.new()
	hold.position = c + Vector3(-0.6, 0, -5.5)
	_root.add_child(hold)
	for sx: float in [-1.0, 1.0]:
		_part(hold, MeshKit.round_box(Vector3(0.6, 1.5, 0.9), 0.08, 0.06), stone("ash"), Vector3(sx * 1.15, 0.75, -0.2))
	_part(hold, MeshKit.round_box(Vector3(3.2, 0.34, 1.1), 0.08, 0.06), stone("ash"), Vector3(0, 1.62, -0.2))
	_part(hold, MeshKit.column([[0.0, 1.3, 0.5], [1.4, 0.7, 0.4], [3.4, 0.55, 0.36]], 10), stone("ash"), Vector3(0, 1.7, -0.45))
	WorldProps.collider(WorldProps.body(_root as Node3D, hold.position), Vector3(3.2, 3.0, 0.9), Vector3(0, 1.5, -0.75))
	hearth = FireTarget.new()
	hearth.position = c + Vector3(-0.6, -0.55, -5.1)
	_root.add_child(hearth)
	hearth.kindled.connect(func() -> void:
		var at: Vector3 = hearth.position + Vector3(0, 1.0, 0)
		put_right("home", at)
		put_right("village", at)
		get_tree().create_timer(3.6).timeout.connect(func() -> void:
			if is_inside_tree():
				tell("It is your house. It looks exactly like your house.\n---\nFlick: \"He even made my nest.\"")))
	var i3 := Interactable.new("Look at the nest on the bedpost", 1.5, func() -> void: tell("There is a tiny nest on the bedpost, made of grey thread, a bootlace, and a page of your diary.\n---\nFlick: \"It looks just like mine,\" he says, very quietly."))
	i3.position = c + Vector3(4.7, 1.2, -4.0)
	_root.add_child(i3)
	# a table with two places laid
	var tb := StaticBody3D.new()
	tb.position = c + Vector3(-2.8, 0, 3.2)
	_root.add_child(tb)
	_part(tb, MeshKit.column([[0.70, 0.82, 0.82], [0.80, 0.86, 0.86]], 22), oak(), Vector3.ZERO)
	_part(tb, MeshKit.column([[0.0, 0.34, 0.34], [0.08, 0.14, 0.14], [0.72, 0.12, 0.12]], 10), oak(), Vector3.ZERO)
	WorldProps.cyl(tb, 0.8, 0.8)
	for sx: float in [-0.45, 0.45]:
		_part(tb, MeshKit.column([[0.0, 0.08, 0.08], [0.02, 0.19, 0.19], [0.05, 0.21, 0.21], [0.03, 0.12, 0.12]], 16), stone("home"), Vector3(sx, 0.80, 0))
		var stool := StaticBody3D.new()
		stool.position = tb.position + Vector3(sx * 2.6, 0, 0)
		_root.add_child(stool)
		_part(stool, MeshKit.column([[0.38, 0.26, 0.26], [0.46, 0.28, 0.28]], 14), oak(), Vector3.ZERO)
		for k in 3:
			var a: float = k * 2.09
			_part(stool, MeshKit.tube(PackedVector3Array([Vector3(cos(a) * 0.15, 0.40, sin(a) * 0.15), Vector3(cos(a) * 0.24, 0.0, sin(a) * 0.24)]), [0.035, 0.03], 6), oak(), Vector3.ZERO)
		WorldProps.cyl(stool, 0.27, 0.46)
	_light(c + Vector3(0, 3.6, 0), Color(1.0, 0.78, 0.50), 2.6, 11.0)
	_light(c + Vector3(-0.6, 1.4, -4.0), Color(1.0, 0.66, 0.36), 1.4, 6.0)
	flakes(r, 5, 0.8, 71)
	_say("home", "All the doors in this village are only painted on. This one is real.")


func _bed(at: Vector3, yaw: float, blanket: Color, slept: bool) -> void:
	var b := StaticBody3D.new()
	b.position = at
	b.rotation.y = yaw
	_root.add_child(b)
	_part(b, MeshKit.round_box(Vector3(1.24, 0.22, 2.3), 0.05, 0.03), oak(), Vector3(0, 0.34, 0))
	for sx: float in [-0.56, 0.56]:
		for sz: float in [-1.08, 1.08]:
			_part(b, MeshKit.column([[0.0, 0.06, 0.06], [0.95 if sz < 0.0 else 0.62, 0.055, 0.055], [1.0 if sz < 0.0 else 0.66, 0.075, 0.075], [1.06 if sz < 0.0 else 0.72, 0.03, 0.03]], 9), oak(), Vector3(sx, 0, sz))
	_part(b, MeshKit.round_box(Vector3(1.2, 0.5, 0.08), 0.03, 0.03), oak(), Vector3(0, 0.70, -1.08))
	_part(b, MeshKit.round_box(Vector3(1.12, 0.22, 2.10), 0.09, 0.03), tint("sheet", Color(0.94, 0.92, 0.86), {"pale": 1.0}), Vector3(0, 0.53, 0))
	_part(b, MeshKit.blob(6, 0.08, 1.2, 0.3), tint("sheet", Color(0.94, 0.92, 0.86), {"pale": 1.0}), Vector3(0, 0.66, -0.78), Vector3(0.40, 0.13, 0.24))
	_part(b, MeshKit.round_box(Vector3(1.22, 0.16, 1.45), 0.07, 0.10 if slept else 0.01, 4), tint("blanket%d" % int(slept), blanket, {"color2": blanket.lightened(0.15), "pale": 0.5}), Vector3(0, 0.62, 0.34))
	_part(b, MeshKit.round_box(Vector3(1.24, 0.07, 0.28), 0.03, 0.02), tint("sheet", Color(0.94, 0.92, 0.86), {"pale": 1.0}), Vector3(0, 0.70, -0.40)).rotation.y = 0.0 if not slept else 0.12
	if slept:
		_part(b, _nest_mesh(), straw(), Vector3(-0.56, 1.02, -1.08), Vector3.ONE * 0.16)
	WorldProps.collider(b, Vector3(1.3, 0.75, 2.3), Vector3(0, 0.37, 0))


func _show_seven() -> void:
	var hot := _mat("seven_hot", func() -> ShaderMaterial: return Mats.toon(Color(1.0, 0.56, 0.18), {"emission": Color(2.0, 0.78, 0.15), "outline": 0.0, "grain": 0.5, "grain_scale": 9.0}))
	for i in 7:
		if right(SEVEN[i]):
			_seven[i].material_override = hot


func _restore_lower() -> void:
	if done("glass"):
		_raise_k4(true)
	else:
		chest_k4._inter.enabled = false
	if right("aerie"):
		for g: Gale in [gale_bridge, gale_lift, gale_top]:
			g.for_good = true
			g.wake(1.0)
	if done("stair"):
		stair_free = true
	if done("kin"):
		kin_wave = 3
		_set_door(kin_out, true)
	if right("home"):
		_relight(hearth)
		put_right("home", hearth.position, true)
		put_right("village", hearth.position, true)
	if done("great"):
		great.part(true)
		great_it.enabled = false
	_show_seven()
