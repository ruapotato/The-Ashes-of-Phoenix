class_name TheHollow
extends HollowLower
## The Hollow, under the Roost in Hearthvale - the eighth dungeon, and the last. Six levels, thirty rooms, going
## down round one great dark, with a light left on at the bottom of it.
##
##   y 40   Under the Roost, the First Ledge, the Hall, the Cloakroom, the Bars, the Attic, the Stair Head
##   y 30   the Turn, the Font, the Cold Forge, the Second Ledge, the Quiet Room
##   y 20   the Third Ledge, the Swept Room, the Nest, the Gate, the Likenesses, the Black Floor, the Candle
##   y 10   the Landing, the Long Glass, the Still Air, the Fourth Ledge, the Stair
##   y 0    the Foot, the Kin, the Warm Room, Hearthvale, Home
##   y -12  the Bottom of the Dark
##
## Every room is a memory of somewhere she has been, made out of ash by something that was only ever there as what was
## left over. Seven of them have a coal in them that has gone out. When all seven are lit the last web comes down.
##
## What is new here is not something she is given. It is that whatever she burns stays standing where she stood (see
## HollowKit.Leaving). It can be used, over and over; and it can be taken back, by putting out a hand. That is how this
## ends as well.
##
## One file to a stretch: hollow_kit <- _upper <- _middle <- _lower <- this. HollowOther and HollowKing are who is in it.

const BOTTOM := Vector3(0, Y6, -58)
const NEST_R := 19.6                      # from the light in the middle to the wall of the nest
const LEDGES: Array = [["ledge1", Y1], ["ledge2", Y2], ["ledge3", Y3], ["ledge4", Y4]]

var king: HollowKing
var king_state := 0              # 0 waiting, 1 fighting, 2 he has stopped, 3 it is over
var king_part := 1
var take_it: Interactable
var columns: Array = []          # [wind, what has to be done for it to blow]
var vents: Array[Wind] = []
var islands: Array[StaticBody3D] = []
var lamps5: Array[FireTarget] = []
var sleepers: Array[Remains] = []
var _flood: MeshInstance3D
var _flood_y := -0.6
var _bite := 0.0
var _heart_light: OmniLight3D
var _lost := 0.0
var _egg_lost := 0.0
var _fade_t := 0.0


func _init() -> void:
	dungeon_id = "thehollow"
	boss_flag = "hollow_king"
	set_meta("music", "thehollow")
	kill_y = -26.0
	add_to_group("swim_area")
	checkpoint = Vector3(0, Y1 + 0.3, -5.0)
	_set_up()
	_void = Node3D.new()
	_void.name = "Dark"
	add_child(_void)
	_plan_upper()
	_plan_middle()
	_plan_lower()
	_chamber("bottom", "The Bottom of the Dark", "ash", BOTTOM, NEST_R, NEST_R, 6.0, {"p": 2.0, "piers": 0, "crown": true})
	join("plaza", "bottom")
	_grow()
	_build_void()
	_build_upper()
	_build_middle()
	_build_lower()
	_build_bottom()
	_root = self


func _ready() -> void:
	super()
	_live = true
	GameState.set_objective("Find out who has been living under the Roost" if coals_lit() < 7 else "Go down to the bottom of the dark")


func spawn_for(_prev: String) -> Array:
	return [Vector3(0, Y1 + 0.1, -5.2), PI]


## Kept: doors, keys, chests, coals, how far down she has been, who has been met; and the part of the last fight she
## has got to. Not kept: her leaving, what is mended, stray fires, ordinary company.
func _restore() -> void:
	_restore_coals()
	_restore_upper()
	_restore_middle()
	_restore_lower()
	if done("ledge2") and web3 != null and not web3.gone:
		web3.part(true)
	for n in [2, 3, 4]:
		if done("king%d" % n):
			king_part = n
	if _boss_beaten():
		king_state = 3
		if king != null:
			king.queue_free()
			king = null
	_blow_columns()


func respawn_point() -> Array:
	var egg: PhoenixEgg = PhoenixEgg.out(get_tree())
	if egg != null:
		egg.take_back()
	refill_fights()
	if king_state == 1 and king != null:
		king.begin.call_deferred(king.phase)
		return [BOTTOM + Vector3(0, 0.3, 14.6), PI]
	return [checkpoint, PI]


func debug_complete() -> void:
	GameState.flags["hollow_king"] = true
	for w in SEVEN:
		mark("m_" + w)
	GameState.heal_full()
	GameState.set_objective("Go home")
	GameState.changed.emit()


# ====================================================================== the dark

func _build_void() -> void:
	_root = _void
	var g := RandomNumberGenerator.new()
	g.seed = 88
	# the great root of the Roost, that comes down one side of the dark and feels its way to the bottom
	var pts := MeshKit.bezier(Vector3(6.0, 88.0, -68.0), Vector3(16.0, 48.0, -75.0), Vector3(9.0, 14.0, -73.5), Vector3(16.0, -13.0, -73.0), 16)
	root(pts, 2.3, 0.9, "root", true)
	for k in 9:
		var u: float = 0.12 + k * 0.095
		var from: Vector3 = pts[int(u * 15.0)]
		var a: float = g.randf() * TAU
		var out := Vector3(cos(a), 0, sin(a))
		root(MeshKit.bezier(from, from + out * 2.6 + Vector3(0, 0.6, 0), from + out * 4.6 - Vector3(0, 3.0, 0), from + out * 5.0 - Vector3(0, 7.0 + g.randf() * 5.0, 0), 9), 0.55, 0.05, "root")
	# lesser roots, let down from the roof of it, all the way round
	for k in 40:
		var a: float = TAU * k / 40.0 + g.randf_range(-0.08, 0.08)
		if absf(sin(a * 2.0)) < 0.72:
			continue                 # (none in front of a ledge)
		var rr: float = g.randf_range(15.4, 19.5)
		var top := Vector3(EYE.x + cos(a) * rr, 88.0, EYE.y + sin(a) * rr)
		var ln: float = g.randf_range(42.0, 78.0)
		var s := Vector3(g.randf_range(-1.5, 1.5), 0, g.randf_range(-1.5, 1.5))
		root(MeshKit.bezier(top, top - Vector3(0, ln * 0.3, 0) + s, top - Vector3(0, ln * 0.7, 0) - s, top - Vector3(0, ln, 0) + s * 0.5, 10), g.randf_range(0.16, 0.5), 0.02, "root")
	for y: float in [34.0, 24.0, 12.0, 2.0]:
		var l := OmniLight3D.new()
		l.light_color = Color(0.42, 0.54, 0.90)
		l.light_energy = 1.6
		l.omni_range = 24.0
		l.position = Vector3(EYE.x, y, EYE.y)
		_void.add_child(l)
	# (what holds the warm water hangs down between two rooms: it is wrapped, like everything else)
	var pod := MeshInstance3D.new()
	var pp: Array = [[-7.6, 0.15, 0.15], [-6.8, 3.4, 1.4], [-5.6, 8.0, 3.2], [-4.7, 9.5, 3.9], [-2.6, 9.8, 4.0], [-0.92, 9.8, 4.0]]
	pod.mesh = _wrap_uv(MeshKit.column(pp, 26, true, false))
	pod.material_override = _wall_mat("ash")
	pod.position = Vector3(-18.0, Y5, -88.0)
	_void.add_child(pod)
	still(Vector3(EYE.x, 22, EYE.y), Vector3(15, 26, 15), 240)
	# where the dark breathes out: once she has been down, it will carry her up
	for e: Array in [[24.0, 45.0, "ledge3"], [14.0, 24.0, "ledge3"], [4.0, 14.0, "ledge4"], [-11.0, 4.0, "boss"]]:
		var w := Wind.new(Vector3(7.0, float(e[1]) - float(e[0]), 7.0), Vector3(0, 7.5, 0), Color(0.60, 0.74, 1.0))
		w.position = Vector3(EYE.x, (float(e[0]) + float(e[1])) * 0.5, EYE.y)
		w.on = false
		w.strength = 0.0
		add_child(w)
		columns.append([w, e[2]])
	_root = self


func _blow_columns() -> void:
	for e: Array in columns:
		(e[0] as Wind).on = (_boss_beaten() if e[1] == "boss" else bool(done(e[1]))) and king_state != 1


func _tick_dark(ember: EmberPlayer, delta: float) -> void:
	var p: Vector3 = ember.global_position
	for e: Array in LEDGES:
		if here == e[0] and ember.is_on_floor() and not done(e[0]) and R(here).has(p):
			mark(e[0])
			if e[0] == "ledge2":
				web2.part(false)
				if web3 != null and not web3.gone:
					var far: Node3D = web3
					Reveal.show(self, far.global_position, func() -> void:
						if is_instance_valid(far) and not web3.gone:
							web3.part(false))
			_blow_columns()
			if e[0] == "ledge3":
				tell("A strong wind blows up through the dark behind you.\n---\nFlick: \"That wind goes all the way up! So we can get home that way.\"")
	if done("great"):
		_find_lost(ember, delta)
		return
	var limit: float = Y4 - 6.0 if done("ledge4") else (Y3 - 6.0 if done("ledge2") else Y1 - 8.0)
	if p.y < limit and p.y > -20.0 and room_at(p) == "" and flat_dist(p, Vector3(EYE.x, 0, EYE.y)) < 23.0 and not in_keep(p):
		_hand_back(ember)
		return
	_find_lost(ember, delta)


func _hand_back(ember: EmberPlayer) -> void:
	put_back(ember, checkpoint, false)
	Sfx.play("wisp", -6.0, 0.6)
	_fade_t = 0.8
	if once("handed"):
		tell("You fall, but something in the dark catches you and puts you back.\n---\nFlick: \"Did you feel that? It put us down really gently.\"")


## Between the rooms, on top of one, or gone out through a crack: nobody stays lost in here.
func _find_lost(ember: EmberPlayer, delta: float) -> void:
	var p: Vector3 = ember.global_position
	var in_dark: bool = flat_dist(p, Vector3(EYE.x, 0, EYE.y)) < (NEST_R + 2.5 if p.y < Y6 + 10.0 else 19.0) and p.y > Y6 - 2.0
	if ember.hatching or ember.frozen or in_keep(p) or here in ["warm", "plaza"] and p.y < 0.5 or in_dark and not ember.is_on_floor():
		_lost = 0.0
	else:
		_lost += delta
		if _lost > (5.0 if in_dark else 1.6):
			_lost = 0.0
			_hand_back(ember)
	var egg: PhoenixEgg = PhoenixEgg.out(get_tree())
	if egg == null or in_keep(egg.global_position) or egg.global_position.y > -1.0 and here == "warm":
		_egg_lost = 0.0
		return
	_egg_lost += delta
	if _egg_lost > 2.0:
		_egg_lost = 0.0
		egg.take_back("Flick: \"The egg fell into the dark, but now it's back in your bag.\"")


func _on_right(_wing_: String, at_once: bool) -> void:
	if _wing_ == "aerie" and not at_once:
		for gl: Gale in [gale_bridge, gale_lift, gale_top]:
			gl.for_good = true
			gl.wake(1.0)
	if _wing_ == "forge" and not at_once:
		for f in fires:
			f.stoke()
	if not _seven.is_empty():
		_show_seven()
	if coals_lit() == 7 and not at_once:
		GameState.set_objective("Go down to the bottom of the dark")


func _tick_great(ember: EmberPlayer) -> void:
	if done("great") or here != "plaza" or coals_lit() < 7:
		return
	if ember.global_position.distance_to(Vector3(0, Y5, GREAT_Z - 1.0)) < 5.5 and GameState.message_text == "":
		mark("great")
		great_it.enabled = false
		great.part(false)
		_blow_columns()
		Sfx.play("bell", -4.0, 0.6)
		tell("All seven coals are burning. The web in front of you falls apart.\n---\nThe bottom is not far away now.\n---\nFlick hides in your hair and holds on with both feet.\n\nFlick: \"When this is over,\" he says, \"can we go home? To our real home?\"")


# ====================================================================== the bottom

## What he needs of her, for whoever stops to read it: a copy left for him, ash to go through his cage, breath for the three.
const T_KING := "HIS HANDS ARE EMPTY. HE WILL HOLD\nWHAT SHE LEAVES BEHIND, AND NOT LET GO.\n\nHE GROWS A CAGE AROUND WHAT HE LOVES.\nIT KEEPS OUT EVERYTHING BUT ASH.\n\nTHREE ARE LYING DOWN. THEY ARE NOT GONE.\nTHEY ARE WAITING FOR SOMEBODY'S BREATH."

func _build_bottom() -> void:
	var r: Room = enter("bottom")
	r.back = BOTTOM + Vector3(0, 0.3, 14.6)
	# a nest, built by hand by something with very long hands, out of everything that ever burned
	var g := RandomNumberGenerator.new()
	g.seed = 61
	var burnt := Mats.toon(Color(0.050, 0.042, 0.046), {"color2": Color(0.17, 0.13, 0.125), "gradient": 1.0, "outline": 0.0, "grain": 0.6, "grain_scale": 2.4, "rim": 0.5, "rim_color": Color(1.0, 0.62, 0.36)})
	var list: Array = []
	for i in 170:
		var a: float = i * 2.399
		var y: float = -0.3 + 5.2 * fposmod(i * 0.377, 1.0)
		var rr: float = NEST_R - 1.8 + 1.1 * (y / 5.2) + g.randf_range(-0.4, 0.5)
		var ln: float = g.randf_range(0.30, 0.55)
		var tilt: float = g.randf_range(-1.6, 1.6)
		var pts := PackedVector3Array()
		for k in 6:
			var u: float = k / 5.0 - 0.5
			pts.append(Vector3(cos(a + u * ln * 2.0) * (rr + 0.5 * absf(u)), maxf(y + tilt * u, 0.06), sin(a + u * ln * 2.0) * (rr + 0.5 * absf(u))))
		var w: float = g.randf_range(0.10, 0.30)
		list.append([MeshKit.tube(pts, [w * 0.4, w, w * 1.05, w * 0.95, w * 0.7, w * 0.15], 6, Vector3.UP), Transform3D(Basis.IDENTITY, BOTTOM)])
	# and round the rim of it, points
	for i in 25:
		var a: float = TAU * i / 25.0
		var tall: float = 7.0 + 4.6 * absf(sin(i * 1.9))
		var o := Vector3(cos(a), 0, sin(a))
		if o.x < -0.6 or o.z < -0.6:
			tall = minf(tall, 7.4)              # (there are rooms over these)
		var side := Vector3(-sin(a), 0, cos(a)) * g.randf_range(-1.2, 1.2)
		var pts := MeshKit.bezier(o * (NEST_R - 0.5) + Vector3(0, -0.4, 0), o * (NEST_R + 1.1) + Vector3(0, tall * 0.35, 0) + side * 0.4, o * (NEST_R + 0.3) + Vector3(0, tall * 0.7, 0) + side, o * (NEST_R - 2.6 + g.randf() * 1.4) + Vector3(0, tall, 0) + side * 1.6, 9)
		var w: float = g.randf_range(0.34, 0.62)
		list.append([MeshKit.tube(pts, [w * 1.3, w * 1.1, w, w * 0.9, w * 0.8, w * 0.66, w * 0.5, w * 0.34, w * 0.18, 0.02], 7), Transform3D(Basis.IDENTITY, BOTTOM)])
		if i % 2 == 0:
			var from: Vector3 = pts[5]
			list.append([MeshKit.tube(PackedVector3Array([from, from + side.normalized() * 1.0 + Vector3(0, 1.0, 0), from + side.normalized() * 1.5 - o * 0.4 + Vector3(0, 2.6, 0)]), [w * 0.45, w * 0.3, 0.02], 6), Transform3D(Basis.IDENTITY, BOTTOM)])
	_part(_root, bunch(list), burnt, Vector3.ZERO)
	# it is as solid as it looks, and wide enough on top to come down on
	var rim_ := StaticBody3D.new()
	_root.add_child(rim_)
	for i in 48:
		var a: float = TAU * i / 48.0
		WorldProps.collider(rim_, Vector3(2.8, 4.9, 2.8), BOTTOM + Vector3(cos(a) * (NEST_R - 0.75), 2.35, sin(a) * (NEST_R - 0.75)), Vector3(0, -a, 0))
	# the light he left on
	var bed: Array = []
	for k in 16:
		var a: float = k * 2.4
		bed.append([MeshKit.tube(PackedVector3Array([Vector3(cos(a) * 0.35, 0.10, sin(a) * 0.35), Vector3(cos(a) * 0.75, 0.16, sin(a) * 0.75), Vector3(cos(a) * 1.15, 0.05, sin(a) * 1.15)]), [0.05, 0.06, 0.015], 5), Transform3D(Basis.IDENTITY, BOTTOM + Vector3(0, 0, 0.2))])
	_part(_root, bunch(bed), burnt, Vector3.ZERO)
	_part(_root, MeshKit.blob(3, 0.24, 1.4), Mats.toon(Color(1.0, 0.52, 0.16), {"emission": Color(3.0, 1.2, 0.22), "outline": 0.0}), BOTTOM + Vector3(0, 0.22, 0.2), Vector3(0.30, 0.24, 0.30))
	var pool_ := FoeKit.blot(Color(1.0, 0.52, 0.18, 0.40))
	(pool_.material_override as StandardMaterial3D).blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	pool_.top_level = false
	pool_.position = BOTTOM + Vector3(0, 0.05, 0.2)
	pool_.scale = Vector3.ONE * 3.4
	_root.add_child(pool_)
	_heart_light = OmniLight3D.new()
	_heart_light.light_color = Color(1.0, 0.62, 0.30)
	_heart_light.light_energy = 3.6
	_heart_light.omni_range = 25.0
	_heart_light.omni_attenuation = 0.9
	_heart_light.position = BOTTOM + Vector3(0, 2.4, 0.4)
	_root.add_child(_heart_light)
	for a: float in [0.6, 1.65, 2.7, 3.75, 4.8, 5.85]:
		var l := OmniLight3D.new()
		l.light_color = Color(0.60, 0.70, 1.0)
		l.light_energy = 1.7
		l.omni_range = 14.0
		l.position = BOTTOM + Vector3(cos(a) * 12.4, 5.0, sin(a) * 12.4)
		_root.add_child(l)
	still(BOTTOM + Vector3(0, 4, 0), Vector3(16, 4, 16), 140)
	_nest_floor(burnt)
	# ---- the cold that comes up, what stands above it, and where the dark breathes
	_flood = MeshInstance3D.new()
	_flood.mesh = MeshKit.column([[0.0, NEST_R - 0.3, NEST_R - 0.3], [0.02, NEST_R - 0.3, NEST_R - 0.3]], 56)
	_flood.material_override = ash_mat("flood", 0.9, 0.0, Color(0.50, 0.53, 0.62), Color(0.20, 0.22, 0.28))
	_flood.position = BOTTOM + Vector3(0, -0.6, 0)
	_flood.visible = false
	_root.add_child(_flood)
	for k in 7:
		var a: float = TAU * k / 7.0 + 0.94
		var b := StaticBody3D.new()
		b.position = BOTTOM + Vector3(cos(a) * 11.0, -1.5, sin(a) * 11.0)
		b.set_meta("at", b.position + Vector3(0, 1.5, 0))
		_root.add_child(b)
		var sticks: Array = []
		for i in 22:
			var c: float = i * 2.399
			var rr: float = 1.45 * sqrt(fposmod(i * 0.41, 1.0))
			var y: float = 0.18 + 0.62 * fposmod(i * 0.29, 1.0)
			var o := Vector3(cos(c) * rr * 0.5, y, sin(c) * rr * 0.5)
			var d := Vector3(cos(c + 1.4), 0, sin(c + 1.4)) * (1.7 - rr * 0.35)
			sticks.append([MeshKit.tube(PackedVector3Array([o - d, o + Vector3(0, 0.10, 0), o + d]), [0.05, 0.14, 0.03], 6, Vector3.UP), Transform3D.IDENTITY])
		_part(b, bunch(sticks), burnt, Vector3.ZERO)
		WorldProps.cyl(b, 1.6, 0.95)
		islands.append(b)
	for k in 3:
		var a: float = TAU * k / 3.0 + 0.30
		var w := Wind.new(Vector3(3.6, 15.0, 3.6), Vector3(0, 8.5, 0), Color(0.70, 0.84, 1.0))
		w.position = BOTTOM + Vector3(cos(a) * 7.0, 7.0, sin(a) * 7.0)
		w.pulse = Vector2(5.0, 2.5)
		w.phase = k * 2.5
		w.on = false
		w.strength = 0.0
		_root.add_child(w)
		vents.append(w)
	# ---- the last lights
	for k in 5:
		var a: float = TAU * k / 5.0 + PI * 0.5 + 0.63
		var t := FireTarget.new()
		t.position = BOTTOM + Vector3(cos(a) * 14.2, 0, sin(a) * 14.2)
		_root.add_child(t)
		t.visible = false
		(t.get_child(t.get_child_count() - 1) as CollisionShape3D).disabled = true
		lamps5.append(t)
	var stand: Array = []
	for a: float in [0.28, 0.35, 2.84, 2.91, 4.10, 5.35]:
		stand.append(BOTTOM + Vector3(cos(a) * 16.2, 0, sin(a) * 16.2))
	fight_pots("king", stand, func() -> int: return 2 if _boss_beaten() else king_state)
	carving(BOTTOM + Vector3(3.4, 0, 15.4), PI + 0.22, T_KING)
	king = HollowKing.new(self)
	king.home = BOTTOM
	king.position = BOTTOM + Vector3(0, 0.02, -2.2)
	king.lamps = lamps5
	add_child(king)
	king.phase_began.connect(_on_part)
	king.quiet_now.connect(_on_still)
	take_it = Interactable.new("Take him back", 2.9, _take_him_back)
	take_it.enabled = false
	take_it.position = Vector3(0, 1.0, 1.5)
	king.add_child(take_it)


## The floor of the nest: the prints of somebody who has walked round the same light for a very long time, what he has
## swept up against the wall, and the twigs that were left over.
func _nest_floor(burnt: Material) -> void:
	var r: Room = R("bottom")
	ash_floor(r, 14, 420)
	var g := RandomNumberGenerator.new()
	g.seed = 421
	for k in 46:                 # long, narrow and bare, and further apart than hers
		var a: float = TAU * k / 46.0
		boot_print(BOTTOM + Vector3(cos(a) * (6.4 + (0.26 if k % 2 == 0 else -0.26)), 0.018, sin(a) * (6.4 + (0.26 if k % 2 == 0 else -0.26))), -a, k % 2 == 0, 1.5, false, 0.8)
	var list: Array = []
	for i in 60:
		var a: float = g.randf() * TAU
		var rr: float = lerpf(9.0, NEST_R - 3.2, sqrt(g.randf()))
		var ln: float = g.randf_range(0.4, 1.3)
		var w: float = g.randf_range(0.02, 0.06)
		list.append([MeshKit.tube(PackedVector3Array([Vector3(-ln, 0.03, 0), Vector3(-ln * 0.2, 0.05, 0.08), Vector3(ln * 0.5, 0.04, 0), Vector3(ln, 0.09, -0.08)]), [w * 0.5, w, w * 0.8, 0.008], 5, Vector3.UP), Transform3D(Basis(Vector3.UP, g.randf() * TAU), BOTTOM + Vector3(cos(a) * rr, 0.0, sin(a) * rr))])
	# two rounds of them laid end to end, as a bird begins a nest, that he never built any higher
	for ring_: float in [4.4, 12.9]:
		var n: int = int(ring_ * 5.0)
		for i in n:
			var a: float = TAU * (i + g.randf_range(-0.3, 0.3)) / n
			var rr: float = ring_ + g.randf_range(-0.22, 0.22)
			var half: float = g.randf_range(0.8, 1.5) / rr
			var pts := PackedVector3Array()
			for k in 5:
				var b: float = a + half * (k / 2.0 - 1.0)
				pts.append(Vector3(cos(b) * (rr + 0.05 * k), 0.03 + 0.03 * (i % 3), sin(b) * (rr + 0.05 * k)))
			list.append([MeshKit.tube(pts, [0.02, 0.05, 0.06, 0.045, 0.008], 5, Vector3.UP), Transform3D(Basis.IDENTITY, BOTTOM)])
	_part(_root, bunch(list), burnt, Vector3.ZERO)


func _tick_king(ember: EmberPlayer, delta: float) -> void:
	if king == null or not is_instance_valid(king) or king_state >= 2:
		return
	var p: Vector3 = ember.global_position
	var inside: bool = p.y < Y6 + 26.0 and flat_dist(p, BOTTOM) < NEST_R + 1.0 and not (ember.is_on_floor() and p.y > Y6 + 9.0 and flat_dist(p, BOTTOM) > NEST_R - 2.9)
	if king_state == 0 and p.y < Y6 + 1.5 and flat_dist(p, BOTTOM) < 15.4 and ember.is_on_floor() and GameState.message_text == "":
		king_state = 1
		var egg: PhoenixEgg = PhoenixEgg.out(get_tree())
		if egg != null:
			egg.take_back()
		_blow_columns()
		if king_part == 1:
			tell("He was waiting for you. He stands up, slowly. He is very big.\n---\n\"You came down,\" he says.\n\nIt is your own voice, but it sounds cold, and very far away.\n---\nTHE HOLLOW KING\nWhat was left behind\n---\n\"It is my turn,\" he says.")
		king.begin(king_part)
	elif king_state == 1:
		if not inside and not ember.hatching:
			king_state = 0
			king_part = king.phase
			king.rest()
			_arrange(0)
			_blow_columns()
			return
		_tick_flood(ember, delta)
		if king.phase == 4:
			for l in lamps5:
				if l.lit and flat_dist(l.global_position, p) < 3.4:
					ember.breath_left = minf(1.0, ember.breath_left + delta * 0.22)
		var held: bool = king.phase == 3 and king.open_()
		nudge(ember, delta, 5 if held else king.phase, [king.hp, king.bakes, king.falls, king.holders], "Flick: \"There are gaps between those branches. But only little ones.\"" if held else str({
			1: "Flick: \"Our fire leaves hard spots on him. The rest of him is so soft.\"",
			2: "Flick: \"The wind goes just as high up as he does.\"",
			3: "Flick: \"He only ever tries to grab you.\"",
			4: "Flick: \"Those three are just lying there. But they don't look dead to me.\""}.get(king.phase, "")))


func _on_part(n: int) -> void:
	if n > 1:
		mark("king%d" % n)
		GameState.heal_full()
	king_part = n
	_arrange(n)
	match n:
		2:
			if once("part2"):
				tell("He looks at the cracks in his hands. Then he rises into the air like smoke, and the floor turns to ice.\n---\nFlick: \"The cold is coming up! And look, there's wind over there, and over there!\"")
		3:
			if once("part3"):
				tell("The cold sinks back into the floor.\n\n\"You always go,\" he says. \"And I am always what is left.\"\n---\n\"Stay.\"")
		4:
			var ember: EmberPlayer = player()
			if ember != null:
				ember.breath_left = 1.0
			if once("part4"):
				tell("He is not angry anymore. He only walks toward you, with both hands out.\n---\nThere are five small lights around the edge of the floor. And there are three piles of ash. They look like you.\n---\nFlick: \"They ARE you, Ember. They're the ones he kept.\"")


## Sets the floor for a part of the fight.
func _arrange(n: int) -> void:
	for w in vents:
		w.on = n == 2
	for b in islands:
		var at: Vector3 = b.get_meta("at")
		create_tween().tween_property(b, "position:y", at.y if n == 2 else at.y - 1.6, 1.2).set_trans(Tween.TRANS_SINE)
	for l in lamps5:
		l.visible = n == 4
		(l.get_child(l.get_child_count() - 1) as CollisionShape3D).disabled = n != 4
		if n == 4:
			_relight(l)
		else:
			l.lit = false
			l._flames.visible = false
			l._light.light_energy = 0.0
	for s in sleepers:
		if is_instance_valid(s):
			s.queue_free()
	sleepers.clear()
	for h in king.get_children():
		if h.has_meta("holder"):
			h.queue_free()
	if n == 4:
		for k in 3:
			var a: float = TAU * k / 3.0 + PI * 0.5
			var rm := lie_down(her_shape(), 1.7, BOTTOM + Vector3(cos(a) * 8.6, 0.03, sin(a) * 8.6))
			sleepers.append(rm)
	create_tween().tween_property(_heart_light, "light_energy", [3.6, 3.6, 2.8, 3.2, 2.2][n], 1.5)


func _tick_flood(ember: EmberPlayer, delta: float) -> void:
	var up: bool = king.phase == 2 and not king.state in ["tumble", "fallen"]
	_flood_y = move_toward(_flood_y, 0.42 if up else -0.6, delta * (0.5 if up else 1.4))
	_flood.position.y = BOTTOM.y + _flood_y
	_flood.visible = _flood_y > -0.1
	if _flood_y > 0.3 and ember.is_on_floor() and ember.global_position.y < Y6 + 0.35 and ember._ash <= 0.0 and GameState.message_text == "":
		_bite += delta
		var v := Vector2(ember.velocity.x, ember.velocity.z).limit_length(3.6)
		ember.velocity.x = v.x
		ember.velocity.z = v.y
		if _bite > 2.2:
			_bite = 0.6
			ember.hurt(1, ember.global_position + ember.global_basis.z, true)
	else:
		_bite = maxf(0.0, _bite - delta * 2.0)


func _on_still() -> void:
	king_state = 2
	take_it.enabled = true
	GameState.heal_full()
	tell("He stops.\n\nThree of you are holding on to him. He looks at them, one after another. Then he holds out his empty hands to you.\n---\nFlick holds on to your ear.\n\n\"I'm here,\" he says. \"Whatever happens, I'm here.\"")


func _take_him_back() -> void:
	if king_state != 2:
		return
	king_state = 3
	take_it.enabled = false
	var main_: Node = get_tree().get_first_node_in_group("main")
	if main_ == null:
		return
	var e := HollowEnding.new()
	e.main = main_
	e.hollow = self
	main_.add_child(e)
	e.play()


# ====================================================================== every frame

func _process(delta: float) -> void:
	super(delta)
	var ember: EmberPlayer = player()
	if ember == null or king_state == 3 and not _boss_beaten():
		return
	_tick_leaving(ember)
	_tick_kit(ember)
	_tick_things(ember, delta)
	_tick_dark(ember, delta)
	_tick_gate(ember, delta)
	_tick_black(ember)
	_tick_glass(ember)
	_tick_air(ember)
	_tick_loop(ember)
	_tick_kin(ember)
	_tick_great(ember)
	_tick_king(ember, delta)


func _physics_process(delta: float) -> void:
	var ember: EmberPlayer = player()
	if ember != null:
		_tick_nest(ember, delta)
		_tick_font()
