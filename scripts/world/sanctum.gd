class_name Sanctum
extends SanctumReturns
## The Sanctum - the first dungeon, and the house of the phoenix's life-cycle. Twenty-two rooms:
##
##                                      [15 Vault of Returning]  mural, hoard, way out
##                                                |
##                                      [14 The Pyre Crown]      BOSS: the Pyre Sentinel
##                                                | boss door
##  [13 Tally]-[13b Wheel]-[13a Shutters]=L3=[ 8 Gallery of Ages ]==[ 9 The Flue ]  walls of fire; the DAMPER
##   riddle 3   over the    mirrors               |                     (cools the fire under the Span)
##   boss key   wall        [ 7b Ember Niche]-[ 7 The Broken Span ]<--[ 6 Brute's Roost ]  MINI-BOSS, the PLUME
##                            ember shard          | pit bed (lower)          = L2
##  [11 Stair of Ash]------[10 Undercroft]---------+               [5e Coffer Court]  push   (under 5c)
##    | key 3 at the top, and a balcony                                       |
##  [ 3 Hall of Cinders ]--[ 2 Hall of the Cycle ]=L1=[5a Drowsing Stones] [5d Slag Run]  run!
##    key 1; purse on a perch   riddle 1 (hub)            |                   |
##  [ 4 Potter's Cellar ]  [ 1 Threshold ]            [5b Kiln Throat]-[5c Censer Walk]-[ 5 Three Birds ]
##                                                      a climb          (9 m up)        riddle 2, key 2
##
## North is -Z. The east wing (5a-5e) is in sanctum_steps.gd, the west wing (13a, 13b, 13) in sanctum_returns.gd, and
## what they are all built with in sanctum_kit.gd. The Cinders balcony stands at +3, rooms 5c and 5 at +9.

const RIDDLE := "THE HALL OF THE CYCLE\n\nBorn of what remains when fire dies,\nI sleep in a shell beneath the skies.\nOn golden wings I greet the sun,\nthen burn - and end where I'd begun.\n\nWake the four braziers in the order of my life."
const ORDER: Array[String] = ["ash", "egg", "wing", "flame"]
const BIRDS := "THE THREE BIRDS\n\nDawn, Noon and Dusk each have an urn. There is a key in one of them. The other two are full of cinders that will burn you.\n\nListen to all three birds before you choose.\nOnly one of them is telling the truth."
const SAYS := {
	"dawn": "The bird of DAWN says:\n\n\"The key sleeps in MY urn.\"",
	"noon": "The bird of NOON says:\n\n\"The key does not sleep in my urn.\"",
	"dusk": "The bird of DUSK says:\n\n\"The key does not sleep in Dawn's urn.\"",
}
const KEY_URN := "noon"
const MURAL := "A mural, older than the stone it is painted on. It shows a girl with bright red hair, standing where you are now, with one hand on this same chest.\n\nPeople have repainted it many times, but the girl always looks the same."
const MURAL_AGES := "This long mural shows the same red-haired girl. She walks into a fire, and in the next picture a small bird climbs out of the ashes.\n\nSome of the ash is left behind. There the painter has drawn a tall grey figure with no face. It has no name."
const SPAWN := Vector3(0, 0.1, 0.2)
const PERCH := 2.0          # too tall to jump to, even from a chest, a pot or a knock-back
const GATE_TIME := 12.0
const BOSS := "THE PYRE SENTINEL"

var _braziers: Dictionary = {}
var _progress: int = 0
var _door_riddle: StaticBody3D
var _door_cellar: StaticBody3D
var _door_niche: StaticBody3D
var _door_roost_exit: StaticBody3D
var _door_vault: StaticBody3D
var _lock1: StaticBody3D
var _lock2: StaticBody3D
var _lock3: StaticBody3D
var _boss_door: StaticBody3D
var _key1: Chest
var _key3: Chest                # at the head of the Stair of Ash
var _perch_chest: Chest         # up on the block in the Hall of Cinders: a treat for wings, not a key
var _plume_chest: Chest
var _shard_chest: Chest
var _chest: Interactable        # the plume chest's handle
var _trial_state: int = 0       # Hall of Cinders: 0 waiting, 1 fighting, 2 cleared
var _kiln_told := false         # she has been told what a kilnguard is
var _urns: Dictionary = {}      # id -> Interactable
var _urn_done := false
var _crystal: CrystalSwitch
var _gate: StaticBody3D
var _gate_t := 0.0
var _gate_open := false
var _gate_done := false
var _tick := 0.0
var _brute: Cinderling
var _brute_shed := false
var _sentinel: Warden
var _sentinel_shed := false
var _door_bed: StaticBody3D
var _door_under: StaticBody3D
var _under_first: Variant = null         # the undercroft's first kiln guard; when it is down the moth comes
var _under_moth := false
var _span_hot := true
var _span_lava: Node3D
var _span_glow: OmniLight3D
var _span_pit: Rect2
var _damper: Interactable
var _damper_chain: Node3D
var _balcony_warp: Interactable
var _balcony_seen := false
var _hushed := false
var _hearts_seen := 3


func _init() -> void:
	dungeon_id = "sanctum"
	boss_flag = "sanctum_boss"
	setup(99, Color(0.78, 0.63, 0.45), Color(0.55, 0.42, 0.33), Color(0.66, 0.50, 0.38), Color(0.60, 0.44, 0.24))
	banner_color = Color(0.78, 0.22, 0.06)
	kill_y = -6.0
	checkpoint = SPAWN + Vector3(0, 0.2, 0)
	_pip_on = Mats.toon(Color(1.0, 0.6, 0.15), {"emission": Color(2.6, 1.1, 0.15), "outline": 0.0})
	_pip_off = Mats.toon(Color(0.22, 0.17, 0.15), {"outline": 0.0})
	_lava = Mats.molten()

	_build_threshold()
	_build_hub()
	_build_cinders()
	_build_cellar()
	_build_east()
	_build_birds()
	_build_roost()
	_build_span()
	_build_niche()
	_build_undercroft()
	_build_stair()
	_build_gallery()
	_build_flue()
	_build_west()
	_build_crown()
	_build_vault()


func _ready() -> void:
	super()
	if not GameState.has_item("phoenix_plume"):
		GameState.set_objective("Solve the riddles of the Sanctum")


## What Flick says in here when he is asked: whatever is next to be done.
static func hint() -> String:
	var rec: Variant = GameState.flags.get("dng_sanctum")
	var did: Dictionary = rec if rec is Dictionary else {}
	var t := "There's one door left, and something big is behind it. When it hits the floor, fire spreads out, so jump over the fire. And break the pots first, in case there are hearts in them."
	if GameState.flag("sanctum_boss"):
		t = "We did it! Let's go north and out into the light. And open that chest on the way. I think there's a scarf in it."
	elif not did.has("r1"):
		t = "We have to light the four fires in the order of a phoenix's life. It said \"Born of what remains when fire dies\", so what is left after a fire? Start with that one. Then think about what a phoenix hatches from."
	elif not did.has("k1"):
		t = "Let's go west, through the door that just opened. There's a lot of ash in there, and I think some of it is alive. Keep your shield ready."
	elif not did.has("l1"):
		t = "We have a key! There's a locked door on the east side of the hall, the one with the four fires. Let's try it there."
	elif not did.has("urn"):
		t = "Go east, and climb up. Don't stand still on the stones, because they drop. When you get to the three birds, remember that only ONE of them is telling the truth. Pick a bird, pretend it's honest, and check if the other two would be lying."
	elif not did.has("run"):
		t = "We have to go down the steep passage. Something is going to roll after us, so run! There's a gap in the wall at the bottom. Jump in SIDEWAYS and you'll be safe."
	elif not did.has("coffer"):
		t = "That block can slide. Walk into it and keep pushing. If we get it under the shelf, we can climb up."
	elif not GameState.has_item("phoenix_plume"):
		t = "Climb over the shelf and open the locked door. There's something really big in there, but it's slow. Step aside when it swings, and then hit it."
	elif not did.has("damper"):
		t = "Go north, over the big gap, and then into the east room where fire comes out of the floor. Hit the crystal to open the gate, and run through when the fire stops."
	elif not did.has("k3"):
		t = "The fire under the broken bridge is out now. There's a door down there, in the side of the pit."
	elif not did.has("l3"):
		t = "The locked door is up north, on the west side of the hall with the long mural."
	elif not did.has("shutters"):
		t = "Turn the first mirror until the fire hits the second one. Then turn the second mirror until the fire hits the eye by the door."
	elif not did.has("tally"):
		t = "We have to count the things across the gap. Count only the bowls that are BURNING, only the birds with OPEN wings, and all of the eggs. Set the wheels to those numbers, and then pull the chain."
	elif not did.has("bk"):
		t = "There's a chest across the gap, by the nest. Take a run, jump, and glide over to it."
	return "Flick: \"%s\"" % t


func spawn_for(_prev: String) -> Array:
	return [SPAWN, PI]


## What she has done here for good is put back as she left it (see Dungeon: "progress that is kept").
## Kept: the three riddles, every sealed fight once won (the Brute and the Sentinel among them), keys,
## locks and chests, the damper (so the fire under the Span stays out and the pit door open), and the
## balcony statue. Not kept: the Flue's timed gate before the damper is hauled (it is a timer), half-lit
## braziers and half-turned wheels, and the ordinary moths and cinderlings that wake as she walks.
func _restore() -> void:
	if done("r1"):
		_progress = ORDER.size()
		for k: String in _braziers:
			_set_lit(k, true)
		_set_door(_door_riddle, true)
	if done("urn"):
		_urn_done = true
		for k: String in _urns:
			(_urns[k] as Interactable).enabled = false
	_restore_east()
	_restore_west()
	if done("damper"):
		_damper.enabled = false
		_damper_chain.position.y = -0.62
		_gate_done = true
		_gate_open = true
		_set_door(_gate, true)
		_cool_span(true)
	if done("balcony"):
		_balcony_seen = true
		_balcony_warp.enabled = true
	for f: Dictionary in _fights:
		var id: String = f["id"]
		if not (done("f_" + id) or (id == "crown" and _boss_beaten())):
			continue
		f["state"] = 2
		match id:
			"cinders":
				_trial_state = 2
				_reveal(_key1, true)
			"roost":
				_reveal(_plume_chest, true)
				_set_door(_door_roost_exit, true)
			"niche":
				_reveal(_shard_chest, true)
			"undercroft":
				_set_door(_door_under, true)
			"crown":
				_set_door(_door_vault, true)


## Where she rises after falling in battle: outside the room she fell in, with its fight reset.
func respawn_point() -> Array:
	for f: Dictionary in _fights:
		if int(f["state"]) == 1:
			var foes: Array = f["foes"]
			for e: Variant in foes:
				if is_instance_valid(e):
					(e as Node).queue_free()
			f["foes"] = []
			f["state"] = 0
			var seal: Array = f["seal"]
			for d: StaticBody3D in seal:
				_move_door(d, true)
	_foes = []
	_brute = null
	_brute_shed = false
	_sentinel = null
	_sentinel_shed = false
	if _trial_state == 1:
		_trial_state = 0
	refill_fights()
	return [_revive, PI]


## Puts the world in the state of having finished this dungeon.
func debug_complete() -> void:
	GameState.give_item("phoenix_plume")
	if not GameState.flags.get("sanctum_boss", false):
		GameState.flags["sanctum_boss"] = true
		GameState.max_hearts += 1
	GameState.flags["sanctum_cleared"] = true
	GameState.heal_full()
	GameState.set_objective(GameState.NEXT_GOAL["phoenix_plume"])
	GameState.clear_all_messages()


# ------------------------------------------------------------------ 1. threshold

func _build_threshold() -> void:
	banner_color = Color(0.78, 0.22, 0.06)
	chamber(-6, 6, 2, -10, {}, ["n"])
	_adorn(-6, 6, 2, -10)
	_lights(-6, 6, 2, -10)
	_revives.append([_rect(-6, 6, 2, -10), SPAWN + Vector3(0, 0.2, 0)])
	var leave := Interactable.new("Leave the Sanctum", 2.6, func() -> void: get_tree().call_group("main", "goto", "hollow"))
	leave.position = Vector3(0, 1.0, 1.6)
	_root.add_child(leave)
	_block(Vector3(4.0, 4.0, 0.2), Vector3(0, 2.0, 1.93), Mats.toon(Color(0.9, 0.75, 0.5), {"emission": Color(1.2, 0.9, 0.5), "outline": 0.0}), false)
	_carpet(Vector3(0, 0, -4.5), Vector3(2.6, 0.04, 9.0))
	_stone_bird(Vector3(-4.3, 0, -3.2), PI / 2.0, 3.4)
	_stone_bird(Vector3(4.3, 0, -3.2), -PI / 2.0, 3.4)
	_tablet(Vector3(3.6, 0, -6.5), -0.5, "Read the plaque", "THE SANCTUM OF RETURNING\n\nThere are three riddles in this house.\nThe first asks how a phoenix lives.\nThe second asks who is lying.\nThe third asks you to look carefully and count.")
	pots([Vector3(-4.6, 0, -8.4), Vector3(-3.8, 0, -8.8), Vector3(4.8, 0, -1.0), Vector3(-4.8, 0, 0.6)])
	_triggers.append([_rect(-6, 6, -2, -10), func() -> void:
		GameState.show_message("Flick: \"It's nice and warm in here. The sign says there are three riddles, so let's read everything before we touch anything.\""), false])


# ------------------------------------------------------------------ 2. the hall of the cycle (hub, riddle 1)

func _build_hub() -> void:
	banner_color = Color(0.80, 0.16, 0.05)
	chamber(-10, 10, -11, -31, {"s": [0.0], "n": [0.0], "w": [-21.0], "e": [-21.0]})
	_adorn(-10, 10, -11, -31, {"w": [-21.0], "e": [-21.0]})
	for q: Vector3 in [Vector3(-9.4, 3.0, -17.4), Vector3(9.4, 3.0, -17.4), Vector3(-9.4, 3.0, -24.6), Vector3(9.4, 3.0, -24.6)]:
		_torch(q)
	_arch(Vector3(0, 0, -10.5), true)
	_arch(Vector3(0, 0, -31.5), true)
	_arch(Vector3(-10.5, 0, -21), false)
	_arch(Vector3(10.5, 0, -21), false)
	_revives.append([_rect(-10, 10, -11, -31), Vector3(0, 0.3, -13)])
	_door_riddle = door_at(Vector3(-10.5, 0, -21), false, true)
	_lock1 = locked_door(Vector3(10.5, 0, -21), false, false, "l1")
	for p: Vector3 in [Vector3(-7, 0, -14), Vector3(7, 0, -14), Vector3(-7, 0, -28), Vector3(7, 0, -28)]:
		_pillar(p)
	_tablet(Vector3(0, 0, -15.0), 0.0, "Read the tablet", RIDDLE)
	_brazier("flame", Vector3(-5, 0, -18), 1.0)
	_brazier("egg", Vector3(5, 0, -18), -1.0)
	_brazier("wing", Vector3(-5, 0, -25), 1.0)
	_brazier("ash", Vector3(5, 0, -25), -1.0)
	# the ring of the cycle, inlaid in the floor
	var inlay := Mats.toon(Color(1.0, 0.72, 0.2), {"spec": 0.8, "emission": Color(0.25, 0.12, 0.0), "outline": 0.0})
	_part(_root, MeshKit.ring(3.4, 3.4, Vector2(0.10, 0.02), 48), inlay, Vector3(0, 0.02, -21.5))
	_part(_root, MeshKit.ring(1.3, 1.3, Vector2(0.08, 0.02), 32), inlay, Vector3(0, 0.02, -21.5))
	for k in 8:
		var a: float = TAU * k / 8.0 + PI / 8.0
		_part(_root, MeshKit.tube(PackedVector3Array([Vector3(cos(a) * 1.4, 0.02, -21.5 + sin(a) * 1.4), Vector3(cos(a) * 3.3, 0.02, -21.5 + sin(a) * 3.3)]), [Vector2(0.10, 0.02), Vector2(0.02, 0.02)], 6, Vector3.UP), inlay, Vector3.ZERO)
	_cut_corners(-10, 10, -11, -31, 4.6)
	pots([Vector3(9.0, 0, -17.0), Vector3(-9.0, 0, -16.8), Vector3(9.0, 0, -25.2), Vector3(-9.0, 0, -25.4), Vector3(-8.9, 0, -24.5)])


## A brazier with a carved emblem beside it showing which stage of the cycle it stands for.
func _brazier(id: String, pos: Vector3, inward: float) -> void:
	var b := StaticBody3D.new()
	b.position = pos
	_root.add_child(b)
	_part(b, MeshKit.column([[0.0, 0.34, 0.34], [0.12, 0.20, 0.20], [0.9, 0.16, 0.16], [1.0, 0.46, 0.46], [1.25, 0.58, 0.58]], 12), _gold, Vector3.ZERO)
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.5
	cyl.height = 1.3
	cs.shape = cyl
	cs.position.y = 0.65
	b.add_child(cs)
	var fl: Node3D = _flames(b, 1.0)
	fl.position.y = 1.2
	fl.visible = false
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.55, 0.2)
	light.light_energy = 0.0
	light.omni_range = 10.0
	light.position.y = 2.0
	b.add_child(light)
	# emblem on a plinth, on the side facing the middle of the hall
	var plinth := _block(Vector3(0.8, 0.9, 0.8), pos + Vector3(inward * 1.5, 0.45, 0), _stone_dark)
	_emblem(plinth, id, Vector3(0, 0.45, 0))
	var inter := Interactable.new("Kindle the brazier of the %s" % id.to_upper(), 2.3, func() -> void: _kindle(id))
	inter.position = pos + Vector3(0, 1.0, 0)
	_root.add_child(inter)
	_braziers[id] = {"flames": fl, "light": light, "inter": inter, "lit": false}


func _set_lit(id: String, lit: bool) -> void:
	var b: Dictionary = _braziers[id]
	b["lit"] = lit
	(b["flames"] as Node3D).visible = lit
	(b["light"] as OmniLight3D).light_energy = 3.0 if lit else 0.0
	(b["inter"] as Interactable).enabled = not lit


func _kindle(id: String) -> void:
	if _progress >= ORDER.size():
		return
	if ORDER[_progress] == id:
		_set_lit(id, true)
		Sfx.play("flame", -4.0)
		_progress += 1
		if _progress == ORDER.size():
			mark("r1")
			_move_door(_door_riddle, true)
			GameState.show_message("All four fires are burning. In the west wall, a stone door sinks into the floor.")
			GameState.set_objective("Find the keys of the Sanctum")
	else:
		for k: String in _braziers:
			_set_lit(k, false)
		_progress = 0
		GameState.show_message("All the fires go out. That was not the order of a phoenix's life.")


# ------------------------------------------------------------------ 3. hall of cinders (sealed fight, key 1)

func _build_cinders() -> void:
	banner_color = Color(0.34, 0.31, 0.32)
	chamber(-27, -11, -13, -29, {"s": [-19.0]}, ["e", "w"])
	# the west wall has a doorway three metres up that nothing on this floor can reach
	_wall(-30.0, -26.5, -27.5, false, 0.0, H)
	_wall(-26.5, -22.5, -27.5, false, 0.0, 3.0)
	_wall(-26.5, -22.5, -27.5, false, 5.2, H)
	_block(Vector3(1.2, 0.3, 4.4), Vector3(-27.5, 5.2, -24.5), _gold, false)
	_wall(-22.5, -12.0, -27.5, false, 0.0, H)
	_adorn(-27, -11, -13, -29, {"e": [-21.0], "w": [-24.5], "w_high": [-24.5]})
	_torch(Vector3(-26.4, 3.0, -17.0))
	_torch(Vector3(-11.6, 3.0, -15.2))
	_torch(Vector3(-11.6, 3.0, -26.8))
	_torch(Vector3(-26.4, 5.0, -27.6))
	_arch(Vector3(-19, 0, -12.5), true)
	_revives.append([_rect(-27, -11, -13, -29), Vector3(-8, 0.3, -21)])
	_door_cellar = door_at(Vector3(-19, 0, -12.5), true, false)
	for p: Vector3 in [Vector3(-23, 0, -15.5), Vector3(-15, 0, -26)]:
		_pillar(p)
	# the plinth stands well clear of the perch: nothing on this floor may serve as a step up to it.
	# (Plinths in rooms with a fight are flat inlays, not steps: a cinderling that hops into the side of
	# a step loses its stride and bounces on the spot.)
	_plinth(Vector3(-21, 0, -22.5), 3.0)
	_key1 = key_chest(Vector3(-21, 0.1, -22.5), PI / 2.0, false, "k1")
	_stash(_key1)
	# the balcony under that doorway, and across the hall a perch too tall to climb, with a purse on it. Both
	# can be seen from the first visit; neither can be reached until she comes back with wings. (There used to be
	# a second KEY up here. A room should hand over one: key 3 is now at the head of the Stair of Ash.)
	_floor(-27, -24, -22, -27, 3.0, 3.0, _trim)
	_block(Vector3(0.25, 0.12, 5.0), Vector3(-24.1, 3.02, -24.5), _gold, false)
	_floor(-18, -15, -16, -19, PERCH, PERCH, _trim)
	_block(Vector3(3.2, 0.12, 3.2), Vector3(-16.5, PERCH - 0.04, -17.5), _gold, false)
	_perch_chest = Chest.new("", "You find an old leather purse with 50 SUNSTONES in it.")
	_perch_chest.position = Vector3(-15.9, PERCH, -17.5)
	_perch_chest.rotation.y = -PI / 2.0
	_root.add_child(_perch_chest)
	_perch_chest.opened.connect(func() -> void: GameState.add_sunstones(50))
	keep_chest(_perch_chest, "perch")
	_balcony_warp = warp_statue(Vector3(-22.6, 0, -28.2), 0.0, "Ride the ember up to the balcony", Vector3(-25.5, 3.3, -24.5))
	_balcony_warp.enabled = false
	fight_pots("cinders", [Vector3(-25.6, 0, -14.4), Vector3(-12.6, 0, -27.4), Vector3(-25.8, 0, -18.6), Vector3(-13.0, 0, -14.4)], _how("cinders"))
	pots([Vector3(-25.6, 3.0, -22.6)])
	for a: Array in [[-13.2, -15.0, 1.5], [-16.5, -24.5, 1.1], [-24.0, -20.0, 0.9], [-19.5, -27.6, 1.3], [-13.0, -24.0, 0.8], [-21.5, -14.2, 1.2], [-17.0, -14.0, 0.7]]:
		_ash_heap(Vector3(float(a[0]), 0, float(a[1])), float(a[2]))
	var floor_: Rect2 = _rect(-27, -13.5, -13, -29)
	_add_fight("cinders", floor_, [_door_riddle, _door_cellar], func() -> Array:
		_trial_state = 1
		var small: Array = [_foe("cinderling", _spot(floor_, -0.26, 0.66, 0.3)), _foe("cinderling", _spot(floor_, -0.2, -0.66, 0.3)), _foe("moth", _spot(floor_, -0.25, 0.0, 3.4))]
		var urn: EliteKiln = _kiln(_spot(floor_, -0.2, 0.0, 0.1), _ring_in(floor_), true)
		urn.hold_back(small)
		return small + [urn],
	func() -> void:
		_trial_state = 2
		_reveal(_key1)
		GameState.show_message("That was the last cinder. The doors open again, and a chest has appeared in the middle of the hall.")
		GameState.show_message("Flick: \"Look, there's another chest up on that block. There's a doorway up there too, but no stairs. I guess we have to come back when we can get up there.\""))


# ------------------------------------------------------------------ 4. potter's cellar (optional)

func _build_cellar() -> void:
	banner_color = Color(0.50, 0.30, 0.14)
	chamber(-25, -13, -2, -12, {}, ["n"])
	_adorn(-25, -13, -2, -12)
	_lights(-25, -13, -2, -12)
	_revives.append([_rect(-25, -13, -2, -12), Vector3(-19, 0.3, -10)])
	var spots: Array = []
	for i in 4:
		spots.append(Vector3(-23.8 + i * 0.9, 0, -3.2))
		spots.append(Vector3(-14.2 - i * 0.9, 0, -3.4))
	spots.append(Vector3(-23.8, 0, -4.6))
	spots.append(Vector3(-14.2, 0, -4.6))
	pots(spots)
	var hoard := Chest.new("", "Under the broken pots you find a purse with 50 SUNSTONES in it.")
	hoard.position = Vector3(-19, 0, -3.4)
	hoard.rotation.y = PI
	_root.add_child(hoard)
	if GameState.flags.get("sanctum_purse", false):
		hoard.set_opened()
	hoard.opened.connect(func() -> void:
		GameState.flags["sanctum_purse"] = true
		GameState.add_sunstones(50))
	for p: Vector3 in [Vector3(-21.5, 0.1, -6.5), Vector3(-16.5, 0.1, -6.5), Vector3(-19, 0.1, -8.0)]:
		var s := Sunstone.new()
		s.value = 5
		s.position = p
		_root.add_child(s)
	_triggers.append([_rect(-25, -13, -3, -11), func() -> void: _foe("moth", Vector3(-19, 3.2, -5.0)), false])
	_shelf(Vector3(-24.6, 0, -7.0))
	_shelf(Vector3(-13.4, 0, -7.0))


# ------------------------------------------------------------------ 5. the three birds (riddle 2, key 2)

func _build_birds() -> void:
	_own_stone(Color(0.86, 0.76, 0.58), Color(0.76, 0.66, 0.52), Color(0.92, 0.82, 0.62))
	banner_color = Color(0.86, 0.62, 0.10)
	# round, and high up: the aviary at the top of the east wing
	_disc(AVIARY, 9.6, RAFTERS, 1.0, _stone)
	_round_wall(AVIARY, 9.0, RAFTERS - 1.0, RAFTERS + 6.4, [[90.0, RAFTERS, RAFTERS + 3.6], [0.0, RAFTERS, RAFTERS + 3.6]])
	_passage(37.5, 41.5, -39.5, -41.0, RAFTERS, false)
	var lid := Mats.toon(Color(0.13, 0.08, 0.07), {"outline": 0.0, "rim": 0.0})
	_part(_root, MeshKit.column([[6.3, 9.9, 9.9], [6.35, 9.9, 9.9], [9.6, 4.0, 4.0], [10.6, 0.5, 0.5]], 32), lid, AVIARY)
	for k in 8:
		var a: float = TAU * (k + 0.5) / 8.0
		var o := Vector3(cos(a), 0, sin(a))
		_part(_root, MeshKit.tube(PackedVector3Array([AVIARY + o * 8.9 + Vector3(0, 0, 0), AVIARY + o * 8.85 + Vector3(0, 5.4, 0), AVIARY + o * 7.0 + Vector3(0, 7.6, 0), AVIARY + o * 3.4 + Vector3(0, 9.5, 0), AVIARY + Vector3(0, 10.2, 0)]), [0.36, 0.28, 0.24, 0.20, 0.16], 9), _trim, Vector3.ZERO)
	for y: float in [0.22, 4.7]:
		_part(_root, MeshKit.ring(8.95, 8.95, Vector2(0.18, 0.20), 56), _trim, AVIARY + Vector3(0, y, 0))
	var inlay := Mats.toon(Color(1.0, 0.72, 0.2), {"spec": 0.8, "emission": Color(0.25, 0.12, 0.0), "outline": 0.0})
	_part(_root, MeshKit.ring(5.2, 5.2, Vector2(0.09, 0.02), 60), inlay, AVIARY + Vector3(0, 0.02, 0))
	for deg: float in [22.5, 67.5, 112.5, 157.5, 180.0]:
		var o := Vector3(cos(deg_to_rad(deg)), 0, sin(deg_to_rad(deg)))
		_torch(AVIARY + o * 8.3 + Vector3(0, 3.0, 0))
	_glow(AVIARY + Vector3(0, 6.6, 0), Color(1.0, 0.86, 0.62), 2.6, 13.0)
	_rise(_rect(30, 49, -40.2, -59), Vector3(39.5, RAFTERS + 0.3, -37.8), RAFTERS - 1.0, 20.0)
	key_source("urn")
	_tablet(AVIARY + Vector3(-1.8, 0, 3.0), 0.35, "Read the tablet", BIRDS)
	_bird("dawn", -30.0, Color(1.0, 0.55, 0.45), 3.5)
	_bird("noon", -90.0, Color(1.0, 0.85, 0.3), 4.6)
	_bird("dusk", -150.0, Color(0.65, 0.35, 0.85), 3.5)
	pots([AVIARY + Vector3(5.6, 0, 5.8), AVIARY + Vector3(-5.8, 0, 5.6), AVIARY + Vector3(-6.4, 0, 4.8), AVIARY + Vector3(-7.9, 0, 0.8)])
	_when(_rect(31, 48.4, -41.5, -58), func() -> void:
		GameState.show_message("Flick: \"Look, three stone birds. The sign says only one of them is telling the truth. Let's hear what each one says before we pick.\""), RAFTERS - 1.0, 20.0)
	_own_stone()


## A stone bird, its hour painted on the wall behind it and its urn in front, `deg` round the aviary (0 = east,
## -90 = north). They are laid out along local +X, outward from the middle.
func _bird(id: String, deg: float, sun: Color, sun_y: float) -> void:
	var title: String = id.to_upper()
	var hold := Node3D.new()
	hold.position = AVIARY
	hold.rotation.y = -deg_to_rad(deg)
	add_child(hold)
	var keep: Node3D = _root
	_root = hold
	_block(Vector3(1.9, 0.9, 1.9), Vector3(6.9, 0.45, 0), _stone_dark)
	_block(Vector3(2.1, 0.14, 2.1), Vector3(6.9, 0.9, 0), _gold, false)
	var bird := PhoenixModel.new()
	bird.position = Vector3(6.9, 0.95, 0)
	bird.rotation.y = -PI / 2.0
	bird.scale = Vector3.ONE * 5.0
	bird.process_mode = Node.PROCESS_MODE_DISABLED
	hold.add_child(bird)
	_petrify(bird, Mats.toon(Color(0.62, 0.52, 0.44), {"outline": 0.012, "grain": 0.2, "grain_scale": 3.0}))
	_glow(Vector3(6.1, 3.0, 0), sun, 2.2, 5.5)
	# its hour, painted on the wall behind it
	var m_sun := Mats.toon(sun, {"emission": sun * 1.8, "outline": 0.0})
	_part(hold, _ball, m_sun, Vector3(8.88, sun_y, 0), Vector3(0.10, 0.62, 0.62))
	if id == "noon":
		for k in 8:
			var a: float = TAU * k / 8.0
			_part(hold, MeshKit.tube(PackedVector3Array([Vector3(8.86, sun_y + sin(a) * 0.8, cos(a) * 0.8), Vector3(8.86, sun_y + sin(a) * 1.25, cos(a) * 1.25)]), [0.07, 0.02], 6), m_sun, Vector3.ZERO)
	else:
		_block(Vector3(0.3, 0.75, 2.1), Vector3(8.84, sun_y - 0.4, 0), _stone_dark, false)
		_block(Vector3(0.34, 0.1, 2.3), Vector3(8.84, sun_y, 0), _gold, false)
	var hear := Interactable.new("Listen to the bird of %s" % title, 2.4, func() -> void: GameState.show_message(SAYS[id]))
	hear.position = Vector3(5.6, 1.5, 0)
	hold.add_child(hear)
	# its urn
	var urn := StaticBody3D.new()
	urn.position = Vector3(3.4, 0, 0)
	hold.add_child(urn)
	_part(urn, MeshKit.column([[0.0, 0.26, 0.26], [0.1, 0.40, 0.40], [0.6, 0.55, 0.55], [1.05, 0.40, 0.40], [1.2, 0.24, 0.24], [1.32, 0.32, 0.32], [1.36, 0.28, 0.28]], 14), Mats.toon(sun.darkened(0.35), {"color2": Color(0.3, 0.2, 0.15), "gradient": 1.0, "outline": 0.012}), Vector3.ZERO)
	_part(urn, MeshKit.ring(0.42, 0.42, Vector2(0.04, 0.03), 20), _gold, Vector3(0, 1.0, 0))
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.55
	cyl.height = 1.36
	cs.shape = cyl
	cs.position.y = 0.68
	urn.add_child(cs)
	var reach := Interactable.new("Reach into the urn of %s" % title, 2.0, func() -> void: _reach(id))
	reach.position = Vector3(2.8, 1.0, 0)
	hold.add_child(reach)
	_urns[id] = reach
	_root = keep


## A shelf of jars against a side wall, 2 m long (solid as one box; the jars are not worth breaking).
func _shelf(pos: Vector3) -> void:
	var wood := Mats.toon(Color(0.40, 0.24, 0.13), {"outline": 0.012, "grain": 0.35, "grain_scale": 7.0})
	var clay := Mats.toon(Color(0.70, 0.40, 0.24), {"color2": Color(0.45, 0.22, 0.14), "gradient": 1.0, "outline": 0.012})
	var jar: ArrayMesh = MeshKit.column([[0.0, 0.10, 0.10], [0.05, 0.16, 0.16], [0.22, 0.20, 0.20], [0.36, 0.13, 0.13], [0.42, 0.15, 0.15]], 10)
	var body := StaticBody3D.new()
	body.position = pos + Vector3(0, 1.2, 0)
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(0.7, 2.4, 2.1)
	cs.shape = sh
	body.add_child(cs)
	_root.add_child(body)
	for sz: float in [-1.0, 1.0]:
		_block(Vector3(0.66, 2.4, 0.1), pos + Vector3(0, 1.2, sz * 1.0), wood, false)
	for y: float in [0.7, 1.4, 2.1]:
		_block(Vector3(0.7, 0.08, 2.1), pos + Vector3(0, y, 0), wood, false)
		for k in 5:
			var sc: float = 0.8 + 0.35 * fmod(absf(pos.x) + k * 0.37 + y, 1.0)
			if (k + int(y * 4.0)) % 4 != 3:
				_part(_root, jar, clay, pos + Vector3(0, y + 0.04, -0.8 + k * 0.4), Vector3.ONE * sc)


func _reach(id: String) -> void:
	if _urn_done:
		return
	var it: Interactable = _urns[id]
	it.enabled = false
	if id == KEY_URN:
		_urn_done = true
		for k: String in _urns:
			(_urns[k] as Interactable).enabled = false
		give_key("urn")
		_move_door(_door_run, true)
		Sfx.play("pickup", -6.0, 0.8)
		GameState.show_message("You reach in and find a SMALL KEY!\n\nThe bird of Dusk was the one telling the truth. A hidden door opens in the east wall.")
	else:
		GameState.show_message("There is no key in this urn. A cinderling jumps out of it!\n\nTry again. Only ONE of the three birds is telling the truth.")
		_foe("cinderling", it.global_position + (AVIARY - it.global_position).normalized() * 1.4 * Vector3(1, 0, 1) - Vector3(0, 0.8, 0))


# ------------------------------------------------------------------ 6. the brute's roost (mini-boss, the plume)

func _build_roost() -> void:
	banner_color = Color(0.85, 0.36, 0.05)
	chamber(11, 27, -30, -46, {}, ["w", "e"])
	_wall(-36.0, -29.0, 27.5, false, 0.0, H)
	_wall(-47.0, -40.0, 27.5, false, 0.0, H)
	_wall(-40.0, -36.0, 27.5, false, 0.0, 1.95)
	_adorn(11, 27, -30, -46, {"w": [-35.0], "e": [-38.0], "e_high": [-38.0]})
	_cut_corners(11, 27, -30, -46, 2.6, ["sw"])
	_cut_corners(11, 27, -30, -46, 4.4, ["se", "ne", "nw"])
	for q: Vector3 in [Vector3(11.6, 3.0, -38.6), Vector3(26.4, 3.0, -35.3), Vector3(26.4, 3.0, -40.7), Vector3(17.0, 3.0, -30.6)]:
		_torch(q)
	# she comes in on a perch at the side of it, through the second lock, and has to jump down
	_floor(24.4, 27.6, -36.0, -40.0, 2.9, 2.9, _trim)
	_block(Vector3(0.2, 0.14, 4.0), Vector3(24.45, 2.87, -38.0), _gold, false)
	_lock2 = locked_door(Vector3(29.6, 2.9, -38.0), false, false, "l2")
	_rise(_rect(11, 27.4, -30, -46), Vector3(33.6, 3.2, -38.2))
	_plinth(Vector3(19, 0, -42.5), 5.0)
	_plume_chest = Chest.new("phoenix_plume", "You found the PHOENIX PLUME!\n\nIt is a feather that never stops burning. Hold JUMP while you are falling to open wings of fire and glide.")
	_plume_chest.position = Vector3(19, 0.1, -42.5)
	_root.add_child(_plume_chest)
	_chest = _plume_chest._inter
	_stash(_plume_chest)
	_sigil(Vector3(19, 3.6, -45.9))
	var twig := Mats.toon(Color(0.42, 0.26, 0.14), {"outline": 0.012, "grain": 0.4, "grain_scale": 8.0})
	_part(_root, MeshKit.ring(4.3, 4.3, Vector2(0.34, 0.12), 36), twig, Vector3(19, 0.08, -42.5))
	_part(_root, MeshKit.ring(4.0, 4.0, Vector2(0.24, 0.10), 30), twig, Vector3(19, 0.2, -42.5)).rotation.y = 0.5
	for k in 9:
		var a: float = TAU * k / 9.0 + 0.2
		_part(_root, MeshKit.tube(PackedVector3Array([Vector3.ZERO, Vector3(0.5, 0.02, 0.1)]), [Vector2(0.02, 0.01), Vector2(0.12, 0.012), Vector2(0.01, 0.01)], 6, Vector3.UP), _gold, Vector3(19 + cos(a) * 5.4, 0.03, -42.5 + sin(a) * 2.6)).rotation.y = a * 2.3
	for c: Vector3 in [Vector3(13.5, 0, -36.0), Vector3(24.5, 0, -36.0), Vector3(14.0, 0, -42.0), Vector3(24.0, 0, -42.0)]:
		_chain(c + Vector3(0, 8.4, 0), 3.4 + fmod(absf(c.x), 1.0) * 1.6)
	_plume_chest.opened.connect(func() -> void:
		GameState.flags["sanctum_plume"] = true
		GameState.show_message("Flick: \"You have wings! Hold jump when you're falling and you'll glide. I'm so happy, now we can fly together!\"")
		GameState.show_message("Flick: \"The west door is open now. Remember that huge gap out there? I bet you can glide across it.\"")
		GameState.set_objective("Glide across the Broken Span"))
	fight_pots("roost", [Vector3(12.0, 0, -39.4), Vector3(12.0, 0, -40.2), Vector3(20.4, 0, -31.0), Vector3(21.2, 0, -31.0), Vector3(15.8, 0, -31.0)], _how("roost"))
	_add_fight("roost", _rect(11.5, 27, -32.5, -46), [_lock2], func() -> Array:
		_brute = _foe("brute", Vector3(19, 0.6, -41.5)) as Cinderling
		_brute_shed = false
		GameState.show_message("The door slams shut. In the middle of the room, a pile of hot rock stands up.\n\nIt is a CINDER BRUTE. It is slow, so step aside when it swings, and then hit it.")
		return [_brute],
	func() -> void:
		_reveal(_plume_chest)
		_move_door(_door_roost_exit, true)
		GameState.show_message("The Cinder Brute falls apart. Both doors open, and something is burning on the platform."))


# ------------------------------------------------------------------ 7. the broken span (glide both ways)

func _build_span() -> void:
	banner_color = Color(0.55, 0.10, 0.08)
	chamber(-10, 10, -32, -56, {"w": [-51.0], "e": [-35.0], "n": [0.0]}, ["s"], false)
	_adorn(-10, 10, -32, -56, {"w": [-51.0], "e": [-35.0]}, true)
	_arch(Vector3(10.5, 0, -35), false)
	_arch(Vector3(-10.5, 0, -51), false)
	_arch(Vector3(0, 0, -56.5), true)
	_floor(-10, 10, -32, -39, 0.0, 8.0)
	_floor(-10, 10, -46, -56, 0.0, 8.0)
	# the fire under the span: deadly until the damper in the Flue starves it. Under the fire, a floor
	# and a door in the west wall of the pit.
	_span_pit = _rect(-10, 10, -39, -46)
	_floor(-11, 11, -39, -46, -4.5, 1.0, _stone_dark)
	_span_lava = _block(Vector3(20, 0.2, 7), Vector3(0, -3.9, -42.5), _lava, false)
	_span_glow = OmniLight3D.new()
	_span_glow.light_color = Color(1.0, 0.45, 0.12)
	_span_glow.light_energy = 4.0
	_span_glow.omni_range = 16.0
	_span_glow.position = Vector3(0, -2.0, -42.5)
	_root.add_child(_span_glow)
	_block(Vector3(1, 8, 7), Vector3(10.5, -4, -42.5), _stone_dark)
	_wall(-46.0, -44.5, -10.5, false, -8.0, 0.0)
	_wall(-40.5, -39.0, -10.5, false, -8.0, 0.0)
	_wall(-44.5, -40.5, -10.5, false, -0.9, 0.0)
	_block(Vector3(1.2, 0.3, 4.4), Vector3(-10.5, -0.9, -42.5), _gold, false)
	_door_bed = door_at(Vector3(-10.5, -4.5, -42.5), false, true)
	# what is left of the bridge: a charred stump on each rim, its posts still standing
	var char_ := Mats.toon(Color(0.14, 0.11, 0.10), {"outline": 0.01, "grain": 0.4, "grain_scale": 6.0})
	for sz: float in [-1.0, 1.0]:
		var rim: float = -42.5 + sz * 3.5
		_block(Vector3(1.8, 0.4, 0.9), Vector3(0, -0.2, rim - sz * 0.45), char_)
		for k in 4:
			_part(_root, MeshKit.blob(k + 60, 0.4, 1.8, 0.0), char_, Vector3(-0.66 + k * 0.44, -0.25, rim - sz * (0.95 + 0.12 * (k % 2))), Vector3(0.28, 0.22, 0.30))
		for sx: float in [-1.0, 1.0]:
			_part(_root, MeshKit.column([[0.0, 0.16, 0.16], [1.0 + 0.3 * sx * sz, 0.12, 0.12], [1.25 + 0.3 * sx * sz, 0.04, 0.07]], 8), char_, Vector3(sx * 0.75, 0, rim + sz * 0.25))
	for c: Vector3 in [Vector3(-6.0, 0, -42.5), Vector3(6.0, 0, -41.0), Vector3(1.5, 0, -44.0)]:
		_chain(c + Vector3(0, 8.4, 0), 4.5 + fmod(absf(c.x), 2.0))
	warp_statue(Vector3(6.5, -4.5, -45.1), 0.0, "Ride the ember up to the span", Vector3(0, 0.3, -34.5))
	for z: float in [-33.6, -54.4]:
		_torch(Vector3(-9.4, 3.0, z))
		_torch(Vector3(9.4, 3.0, z))
	# going north: launch from the raised western ledge. Coming back: from the eastern one.
	_launch(-5, -1, -36, -39, Vector3(-3, 0, -33.25), Vector3(-3, 1, -36), Vector3(0, 0, -1))
	_launch(1, 5, -46, -49, Vector3(3, 0, -51.75), Vector3(3, 1, -49), Vector3(0, 0, 1))
	_door_roost_exit = door_at(Vector3(10.5, 0, -35), false, true)
	_tablet(Vector3(3.0, 0, -37.9), 0.0, "Read the plaque", "THE BROKEN SPAN\n\nThere was a bridge here. She burned it herself, so that nobody without wings could follow her.\n\nClimb up, jump, and glide across.")
	zone(-10, 10, -32, -39, Vector3(0, 0.3, -34.5))
	zone(-10, 10, -46, -56, Vector3(0, 0.3, -53.0))
	_revives.append([_rect(-10, 10, -32, -39), Vector3(0, 0.3, -34.5)])
	_revives.append([_rect(-10, 10, -46, -56), Vector3(0, 0.3, -53.0)])
	pots([Vector3(-8.6, 0, -33.2), Vector3(8.6, 0, -54.6), Vector3(7.8, 0, -54.9), Vector3(-8.6, 0, -47.4)])
	_triggers.append([_rect(-10, 10, -33, -39), func() -> void:
		if not GameState.has_item("phoenix_plume"):
			GameState.show_message("Flick: \"That's a really long way across, and a really long way down. You can't jump that far. Let's come back when we have a way to fly.\""), false])
	_triggers.append([_rect(-10, 10, -46, -56), func() -> void: _foe("moth", Vector3(-5, 3.4, -53)), false])


## A raised ledge at a pit's edge with a ramp up to it, and a gold feather pointing the way to leap.
func _launch(x0: float, x1: float, z_s: float, z_n: float, foot: Vector3, top: Vector3, leap: Vector3) -> void:
	# (a hand in from the floor's own edges, and sunk into it: faces that lie exactly on one another flicker)
	_floor(x0 + 0.05, x1 - 0.05, z_s - 0.05, z_n + 0.05, 1.0, 1.3, _trim)
	_ramp(foot, top, (absf(x1 - x0) if absf(top.z - foot.z) > absf(top.x - foot.x) else absf(z_s - z_n)) - 0.24)
	var c := Vector3((x0 + x1) * 0.5, 1.03, (z_s + z_n) * 0.5)
	_part(_root, MeshKit.tube(PackedVector3Array([c - leap * 1.1, c + leap * 1.2]), [Vector2(0.02, 0.10), Vector2(0.02, 0.45), Vector2(0.02, 0.02)], 6, Vector3.UP), _gold, Vector3.ZERO)


# ------------------------------------------------------------------ 11. the ember niche (optional, shard)

func _build_niche() -> void:
	banner_color = Color(0.60, 0.08, 0.16)
	chamber(-22, -11, -46, -55, {}, ["e"])
	_adorn(-22, -11, -46, -55, {"e": [-51.0]})
	_torch(Vector3(-21.4, 3.0, -48.0))
	_torch(Vector3(-21.4, 3.0, -53.0))
	_revives.append([_rect(-22, -11, -46, -55), Vector3(-8, 0.3, -51)])
	_door_niche = door_at(Vector3(-10.5, 0, -51), false, false)
	_plinth(Vector3(-19.5, 0, -50.5), 2.4)
	_shard_chest = Chest.new("sanctum_shard", "Wrapped in a piece of burnt red cloth, you find an EMBER SHARD.")
	_shard_chest.position = Vector3(-19.5, 0.1, -50.5)
	_shard_chest.rotation.y = PI / 2.0
	_root.add_child(_shard_chest)
	_shard_chest.opened.connect(func() -> void: GameState.add_shard())
	fight_pots("niche", [Vector3(-20.6, 0, -47.2), Vector3(-20.6, 0, -53.8), Vector3(-12.6, 0, -47.2)], _how("niche"))
	var coal := Mats.toon(Color(1.0, 0.32, 0.08), {"emission": Color(1.8, 0.45, 0.06), "outline": 0.006, "spec": 0.8})
	for c: Array in [[-21.2, -50.5, 1.0], [-21.3, -49.3, 0.6], [-21.3, -51.6, 0.7], [-16.0, -54.5, 0.8], [-17.0, -54.6, 0.5], [-15.5, -46.5, 0.7], [-16.6, -46.4, 0.45]]:
		_part(_root, MeshKit.gem(5, 0.5, 1.6, 0.3, 0.1), coal, Vector3(float(c[0]), 0.1, float(c[1])), Vector3.ONE * float(c[2])).rotation = Vector3(0.2 * float(c[2]), float(c[0]), 0.25)
	var warm := OmniLight3D.new()
	warm.light_color = Color(1.0, 0.25, 0.12)
	warm.light_energy = 2.5
	warm.omni_range = 9.0
	warm.position = Vector3(-19.5, 2.2, -50.5)
	_root.add_child(warm)
	if not GameState.has_item("sanctum_shard"):
		_stash(_shard_chest)
		var floor_: Rect2 = _rect(-22, -13.5, -46, -55)
		_add_fight("niche", floor_, [_door_niche], func() -> Array:
			return [_kiln(_spot(floor_, -0.1, 0.0, 0.1), _ring_in(floor_)), _foe("cinderling", _spot(floor_, -0.5, -0.55, 0.3)), _foe("moth", _spot(floor_, 0.0, 0.4, 3.2))],
		func() -> void:
			_reveal(_shard_chest))


# ------------------------------------------------------------------ 10. the undercroft (lower level)

func _build_undercroft() -> void:
	banner_color = Color(0.30, 0.32, 0.40)
	begin_section(-4.5)
	chamber(-27, -12, -31, -45, {"e": [-42.5], "w": [-43.0]})
	_adorn(-27, -12, -31, -45, {"e": [-42.5], "w": [-43.0]})
	_torch(Vector3(-26.4, 3.0, -33.2))
	_torch(Vector3(-12.6, 3.0, -33.2))
	_torch(Vector3(-19.5, 3.0, -31.6))
	_torch(Vector3(-19.5, 3.0, -44.4))
	_arch(Vector3(-11.5, 0, -42.5), false, [-0.66])
	_arch(Vector3(-27.5, 0, -43.0), false, [0.66])
	_door_under = door_at(Vector3(-27.5, 0, -43.0), false, true)
	for p: Vector3 in [Vector3(-23, 0, -35), Vector3(-16, 0, -35)]:
		_pillar(p)
	# the broken seal: a ring of iron in the floor, burst outward
	var iron := Mats.toon(Color(0.16, 0.14, 0.15), {"outline": 0.008, "spec": 0.6})
	_part(_root, MeshKit.ring(2.6, 2.6, Vector2(0.16, 0.05), 40), iron, Vector3(-19.5, 0.03, -37.0))
	for k in 7:
		var a: float = TAU * k / 7.0 + 0.3
		_part(_root, MeshKit.blob(k + 40, 0.3, 1.5, 0.4), iron, Vector3(-19.5 + cos(a) * 3.6, 0.05, -37.0 + sin(a) * 3.2), Vector3(0.35, 0.12, 0.22)).rotation.y = a
	_part(_root, _ball, Mats.toon(Color(0.42, 0.42, 0.45), {"outline": 0.0}), Vector3(-19.5, 0.02, -37.0), Vector3(2.2, 0.03, 2.2))
	_tablet(Vector3(-19.5, 0, -33.0), 0.0, "Read the tablet", "THE UNDERCROFT\n\nEach time she burned, some of the ash was left over. It was swept down here and locked in, under the fire.\n\nThe iron seal in the floor is broken. It was broken from the inside, and all of the ash is gone.")
	fight_pots("undercroft", [Vector3(-25.6, 0, -32.4), Vector3(-13.4, 0, -32.4), Vector3(-25.6, 0, -39.0), Vector3(-13.4, 0, -44.0), Vector3(-14.2, 0, -44.2)], _how("undercroft"))
	for c: Vector3 in [Vector3(-22.3, 0, -35.2), Vector3(-16.7, 0, -35.2), Vector3(-22.3, 0, -38.8), Vector3(-16.7, 0, -38.8)]:
		_chain(c + Vector3(0, 8.4, 0), 5.6 + fmod(absf(c.x + c.z), 1.0) * 1.2)
	var cold := OmniLight3D.new()
	cold.light_color = Color(0.55, 0.65, 1.0)
	cold.light_energy = 2.4
	cold.omni_range = 11.0
	cold.position = Vector3(-19.5, 2.6, -37.0)
	_root.add_child(cold)
	for a: Array in [[-25.5, -42.5, 1.2], [-13.6, -36.0, 0.9], [-21.0, -44.0, 0.8]]:
		_ash_heap(Vector3(float(a[0]), 0, float(a[1])), float(a[2]))
	for p: Vector3 in [Vector3(-24.5, 0.1, -36.5), Vector3(-14.5, 0.1, -38.0)]:
		var s := Sunstone.new()
		s.value = 5
		s.position = p
		_root.add_child(s)
	_root = self
	_revives.append([_rect(-27, -12, -31, -45), Vector3(-8, -4.2, -42.5)])
	var floor_: Rect2 = _rect(-27, -14.5, -31, -45)
	_add_fight("undercroft", floor_, [_door_bed], func() -> Array:
		GameState.show_message("Flick: \"I don't like it down here. It smells like you, but cold. And I don't think we're alone. Get your shield up.\"")
		# one of them comes at once, with company; the other sees how that goes
		# (and the moth keeps out of it until the first has fallen: with three hearts, one thing at a time. See _process)
		_under_first = _kiln(_spot(floor_, -0.15, 0.1, -4.4), _ring_in(floor_))
		_under_moth = false
		var first: Array = [_under_first, _foe("cinderling", _spot(floor_, -0.5, -0.4, -4.2))]
		var second: EliteKiln = _kiln(_spot(floor_, 0.2, 0.55, -4.4), _ring_in(floor_))
		second.hold_back([_under_first, _under_first])        # (it gets up when one or none of these is left: so, when that one falls)
		return first + [second],
	func() -> void:
		_move_door(_door_under, true)
		GameState.set_objective("Climb the Stair of Ash"))


# ------------------------------------------------------------------ 11. the stair of ash (lower level up to the balcony)

func _build_stair() -> void:
	_block(Vector3(1, 14.5, 24.5), Vector3(-33.5, 1.75, -33.75), _stone_dark)
	_block(Vector3(6, 14.5, 1), Vector3(-31, 1.75, -45.5), _stone_dark)
	_block(Vector3(6, 14.5, 1), Vector3(-31, 1.75, -22.0), _stone_dark)
	_wall(-26.5, -22.5, -28.5, false, -5.5, 3.0)
	_wall(-26.5, -22.5, -28.5, false, 5.2, 9.0)
	_wall(-41.0, -26.5, -28.5, false, -5.5, 9.0)
	_wall(-45.0, -41.0, -28.5, false, -0.9, 9.0)
	_floor(-33, -29, -26.5, -45, -4.5, 1.0, _stone_dark)
	_floor(-33, -29, -22.5, -26.5, 3.0, 8.0)
	_floor(-29, -27, -41, -45, -4.5, 1.0, _stone_dark)
	_ramp(Vector3(-31, -4.5, -41.2), Vector3(-31, 3.0, -26.5), 4.0)
	# treads and an ash-grey runner on the slope, so it reads as a stair and not as a wall
	var foot := Vector3(-31, -4.5, -41.2)
	var head := Vector3(-31, 3.0, -26.5)
	var n_steps := 50
	var rise: float = (head.y - foot.y) / n_steps
	var run: float = (head.z - foot.z) / n_steps
	var tread: ArrayMesh = MeshKit.round_box(Vector3(3.6, rise, run), 0.03)
	var runner: ArrayMesh = MeshKit.round_box(Vector3(1.5, rise, run), 0.03)
	var m_runner := Mats.toon(Color(0.56, 0.54, 0.55), {"color2": Color(0.36, 0.34, 0.36), "gradient": 1.0, "outline": 0.0, "grain": 0.3, "grain_scale": 6.0})
	for i in n_steps:
		var mid: Vector3 = foot.lerp(head, (i + 0.5) / n_steps)
		_part(_root, tread, _stone if i % 2 == 0 else _trim, mid + Vector3(0, -rise * 0.25, 0))
		_part(_root, runner, m_runner, mid + Vector3(0, -rise * 0.25 + 0.012, 0))
	_carpet(Vector3(-31, -4.5, -43.2), Vector3(1.5, 0.04, 3.4))
	_block(Vector3(6, 0.4, 24.5), Vector3(-31, 9.2, -33.75), Mats.toon(Color(0.13, 0.08, 0.07), {"outline": 0.0, "rim": 0.0}), false)
	_torch(Vector3(-32.4, -1.5, -43.0))
	_torch(Vector3(-32.4, 2.0, -35.0))
	_torch(Vector3(-32.4, 5.8, -24.5))
	_torch(Vector3(-29.6, 0.5, -38.0))
	_revives.append([_rect(-33, -29, -22.5, -45), Vector3(-31, -4.2, -43)])
	# small key 3, at the head of the stair: in front of her all the way up
	_block(Vector3(1.7, 0.1, 1.3), Vector3(-31, 3.05, -23.2), _stone_dark, false)
	_block(Vector3(1.9, 0.07, 1.5), Vector3(-31, 3.035, -23.2), _gold, false)
	_key3 = key_chest(Vector3(-31, 3.1, -23.2), PI, false, "k3")
	_key3.opened.connect(func() -> void: GameState.set_objective("Take the key to the west door of the Gallery of Ages"))
	_triggers.append([_rect(-33, -29, -22.5, -30), func() -> void:
		GameState.show_message("Flick: \"I know this place! We saw this doorway from below, in the hall with the cinders. Now you can glide from here to that chest on the tall block.\""), false])


# ------------------------------------------------------------------ 8. the gallery of ages (second hub)

func _build_gallery() -> void:
	banner_color = Color(0.46, 0.14, 0.42)
	chamber(-10, 10, -57, -73, {"w": [-65.0], "e": [-65.0], "n": [0.0]}, ["s"])
	_adorn(-10, 10, -57, -73, {"w": [-65.0], "e": [-65.0]})
	_lights(-10, 10, -57, -73)
	_arch(Vector3(-10.5, 0, -65), false)
	_arch(Vector3(10.5, 0, -65), false)
	_arch(Vector3(0, 0, -73.5), true)
	_revives.append([_rect(-10, 10, -57, -73), Vector3(0, 0.3, -59)])
	_lock3 = locked_door(Vector3(-10.5, 0, -65), false, false, "l3")
	_boss_door = locked_door(Vector3(0, 0, -73.5), true, true, "bd")
	for p: Vector3 in [Vector3(-5, 0, -61), Vector3(5, 0, -61), Vector3(-5, 0, -69), Vector3(5, 0, -69)]:
		_pillar(p)
	_carpet(Vector3(0, 0, -65.0), Vector3(2.6, 0.04, 15.0))
	mural(Vector3(6.0, 1.9, -72.85), 0.0, MURAL_AGES, Color(0.85, 0.45, 0.10), true)
	_stone_bird(Vector3(-3.3, 0, -71.7), 0.0, 3.4)
	_stone_bird(Vector3(3.3, 0, -71.7), 0.0, 3.4)
	pots([Vector3(-8.6, 0, -58.4), Vector3(8.6, 0, -58.4), Vector3(-8.6, 0, -71.6), Vector3(-7.8, 0, -71.9), Vector3(8.6, 0, -69.6)])
	_triggers.append([_rect(-10, 10, -58.5, -73), func() -> void:
		_foe("cinderling", Vector3(-6, 0.3, -70))
		_foe("cinderling", Vector3(6, 0.3, -70))
		_foe("moth", Vector3(0, 3.6, -68))
		GameState.show_message("Flick: \"That big door has a lock shaped like a feather, so it needs a special key. The west door is locked too, but the east one is open. Let's go east.\""), false])


# ------------------------------------------------------------------ 9. the flue (timed gate, key 3)

func _build_flue() -> void:
	banner_color = Color(0.20, 0.30, 0.42)
	chamber(11, 29, -57, -73, {}, ["w"], false)
	_adorn(11, 29, -57, -73, {"w": [-65.0]}, true)
	_floor(11, 17, -57, -73, 0.0, 1.0)
	_floor(24, 29, -57, -73, 0.0, 1.0)
	_grid_floor()
	for z: float in [-59.0, -71.0]:
		_torch(Vector3(28.4, 3.0, z))
	_torch(Vector3(11.6, 3.0, -59.5))
	_torch(Vector3(11.6, 3.0, -70.5))
	zone(11, 17, -57, -73, Vector3(13, 0.3, -65))
	zone(24, 29, -57, -73, Vector3(26.5, 0.3, -61))
	_revives.append([_rect(11, 29, -57, -73), Vector3(8, 0.3, -65)])
	_crystal = CrystalSwitch.new()
	_crystal.position = Vector3(12.6, 0, -71.2)
	_root.add_child(_crystal)
	_crystal.struck.connect(_on_crystal)
	_tablet(Vector3(12.0, 0, -61.5), PI / 2.0, "Read the plaque", "THE FLUE\n\nBehind the gate at the far end is a chain. Pull it down, and the big fire under the Broken Span will go out.\n\nHit the crystal to open the gate. It will only stay open for a short time. Fire comes up out of the floor in three rows, one after another, so run when it stops.")
	# the far ledge: a gated alcove behind bars, and a statue to carry her back
	_wall(24.0, 24.5, -67.0, true, 0.0, H)
	_wall(28.5, 29.0, -67.0, true, 0.0, H)
	_wall(24.5, 28.5, -67.0, true, 3.6, H)
	_gate = door_at(Vector3(26.5, 0, -67.0), true, true)
	_grate(Vector3(24.15, 1.8, -70.25), Vector3(0.2, 3.6, 5.5))
	# the damper chain
	var iron := Mats.toon(Color(0.16, 0.14, 0.15), {"outline": 0.008, "spec": 0.6})
	_part(_root, MeshKit.round_box(Vector3(1.6, 2.2, 0.2), 0.05), iron, Vector3(26.5, 3.6, -72.85))
	# the chain runs down out of a slot over the plate and ends in a ring at the height of her raised hands;
	# hauled, it comes down as one piece (_haul)
	_damper_chain = Node3D.new()
	_damper_chain.position = Vector3(26.5, 0, -72.42)
	_root.add_child(_damper_chain)
	var link: ArrayMesh = MeshKit.ring(0.055, 0.085, Vector2(0.017, 0.017), 10)
	for k in 34:
		_part(_damper_chain, link, iron, Vector3(0, 2.32 + k * 0.125, 0)).rotation = Vector3(PI / 2.0, 0, 0) if k % 2 == 0 else Vector3(PI / 2.0, PI / 2.0, 0)
	_part(_damper_chain, MeshKit.ring(0.17, 0.17, Vector2(0.032, 0.032), 20), _gold, Vector3(0, 2.06, 0)).rotation.x = PI / 2.0
	_block(Vector3(0.7, 0.5, 0.5), Vector3(26.5, 5.55, -72.6), _trim, false)
	_part(_root, MeshKit.gem(6, 0.5, 0.9, 0.9, 0.08), _pip_on, Vector3(26.5, 4.0, -72.7), Vector3(0.5, 0.5, 0.2))
	_damper = Interactable.new("Haul down the damper chain", 2.4, _pull_damper)
	_damper.position = Vector3(26.5, 1.2, -72.0)
	_damper.name = "Damper"
	_root.add_child(_damper)
	_part(_root, MeshKit.column([[5.6, 4.4, 4.4], [5.9, 4.2, 4.2], [7.6, 1.6, 1.6], [8.7, 1.4, 1.4]], 4), iron, Vector3(20.5, 0, -65.0)).rotation.y = PI / 4.0
	_part(_root, MeshKit.ring(4.25, 4.25, Vector2(0.14, 0.14), 4), _gold, Vector3(20.5, 5.75, -65.0)).rotation.y = PI / 4.0
	for px: float in [18.2, 19.6, 21.4, 22.8]:
		for pz: float in [-57.35, -72.65]:
			_part(_root, MeshKit.column([[-7.0, 0.28, 0.28], [8.6, 0.28, 0.28]], 10), iron, Vector3(px, 0, pz))
			for py: float in [-1.0, 2.2, 5.0]:
				_part(_root, MeshKit.ring(0.34, 0.34, Vector2(0.06, 0.08), 12), _gold, Vector3(px, py, pz))
	pots([Vector3(12.4, 0, -58.2), Vector3(25.0, 0, -58.2), Vector3(28.2, 0, -72.2), Vector3(24.9, 0, -72.2)])
	# the moth nests on the near side: it is met on solid ground, not in the middle of the timed glide
	_triggers.append([_rect(11, 17, -57, -73), func() -> void: _foe("moth", Vector3(13.5, 3.4, -68.0)), false])


const ROWS: Array[float] = [18.3, 20.5, 22.7]      # where the flue breathes out (x)
const BREATH := 3.3                                # seconds from one breath to the next
const BLAZE := 1.35                                # ...of which it burns this long

var _jets: Array = []                              # [the fires of a row, its light]
var _breath_t := 0.0


## An iron grating over the flue, and three rows of slots in it that the great fire breathes out of.
func _grid_floor() -> void:
	var iron := Mats.toon(Color(0.19, 0.16, 0.17), {"outline": 0.008, "spec": 0.6, "grain": 0.35, "grain_scale": 5.0})
	_block(Vector3(7.0, 1.0, 16.0), Vector3(20.5, -0.56, -65.0), Mats.toon(Color(0.12, 0.08, 0.08), {"outline": 0.0, "rim": 0.0}))
	_block(Vector3(7.0, 0.06, 16.0), Vector3(20.5, -0.05, -65.0), _lava, false)
	for k in 25:
		_block(Vector3(6.96, 0.09, 0.30), Vector3(20.5, -0.035, -57.35 - k * 0.6375), iron, false)
	for x: float in [17.1, 19.4, 21.6, 23.9]:
		_block(Vector3(0.62, 0.10, 15.9), Vector3(x, -0.02, -65.0), iron, false)
	for x: float in ROWS:
		var fires: Array = []
		for sx: float in [-0.42, 0.42]:
			_block(Vector3(0.12, 0.12, 15.9), Vector3(x + sx, 0.0, -65.0), _gold, false)
		for k in 11:
			var f: Node3D = _flames(_root, 1.0)
			f.position = Vector3(x, -0.05, -58.0 - 1.4 * k)
			f.scale = Vector3.ONE * 0.12
			fires.append(f)
		var l := _glow(Vector3(x, 1.4, -65.0), Color(1.0, 0.5, 0.18), 0.6, 9.0)
		_jets.append([fires, l])


## The three rows breathe in turn, west to east, so that somebody who follows the first of them in can cross.
func _breathe(delta: float, ember: CharacterBody3D) -> void:
	_breath_t += delta
	for i in ROWS.size():
		var fires: Array = _jets[i][0]
		var t: float = fposmod(_breath_t - 0.42 * i, BREATH)
		var h := 0.0
		if _span_hot:
			h = smoothstep(0.0, 0.18, t) * (1.0 - smoothstep(BLAZE - 0.15, BLAZE + 0.12, t))
			if h == 0.0 and t > BREATH - 0.45:
				h = 0.16                       # it draws itself up first, for whoever is watching
		for k in fires.size():
			(fires[k] as Node3D).scale = Vector3(0.55 + 0.6 * h, 0.10 + 1.75 * h * (1.0 + 0.12 * sin(_breath_t * 17.0 + k * 2.0)), 0.55 + 0.6 * h)
			(fires[k] as Node3D).visible = _span_hot
		(_jets[i][1] as OmniLight3D).light_energy = (0.5 + 3.4 * h) if _span_hot else 0.0
		if _span_hot and t < delta and absf(ember.global_position.x - 20.5) < 10.0 and ember.global_position.z < -56.0 and ember.global_position.x > 10.0:
			Sfx.play("flame", -9.0, 0.7)
		var p: Vector3 = ember.global_position
		if h > 0.55 and absf(p.x - ROWS[i]) < 0.62 and p.y < 2.3 and p.y > -0.5 and p.z < -57.0 and p.z > -73.0:
			ember.call("hurt", 1, Vector3(ROWS[i] + 0.4, p.y, p.z))


func _pull_damper() -> void:
	if not _span_hot:
		return
	_span_hot = false
	_damper.enabled = false
	_gate_done = true
	if not _gate_open:
		_gate_open = true
		_move_door(_gate, true)
	mark("damper")
	await _haul()
	if not is_inside_tree():
		return
	GameState.show_message("The chain clicks into place, and a heavy iron door closes inside the wall.\n\nFar away to the south, the roar of the big fire stops.")
	GameState.show_message("Flick: \"That was the fire under the bridge! It's out now. I think there's a door down there, in the wall of the pit. Let's go and look.\"")
	GameState.set_objective("Climb down into the pit under the Broken Span")


## She takes the ring in both hands and hangs her weight on it; the chain comes down, the throat over the pit
## shuts, and we are shown what that did: far off, the fire under the Span sinks and dies and a door opens in its bed.
func _haul() -> void:
	var ember := get_tree().get_first_node_in_group("player") as EmberPlayer
	var home: Camera3D = get_viewport().get_camera_3d()
	if ember == null or home == null:
		_cool_span()
		return
	ember.frozen = true
	var tw := create_tween()
	tw.tween_property(ember, "global_position", Vector3(26.5, ember.global_position.y, -72.12), 0.25)
	tw.parallel().tween_property(ember, "rotation:y", ember.rotation.y + angle_difference(ember.rotation.y, PI), 0.25)
	await tw.finished
	ember.model.play("haul")
	var eye := Camera3D.new()
	eye.fov = 52.0
	add_child(eye)
	eye.look_at_from_position(Vector3(24.95, 1.7, -69.2), Vector3(26.5, 1.75, -72.3))
	eye.make_current()
	await get_tree().create_timer(0.62).timeout
	Sfx.play("block", -5.0, 0.55)
	var pull := create_tween()
	pull.tween_property(_damper_chain, "position:y", -0.62, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await pull.finished
	Sfx.play("stone", -2.0, 0.6)
	Sfx.play("block", -4.0, 0.4)
	await get_tree().create_timer(0.75).timeout
	# the Span
	eye.look_at_from_position(Vector3(5.2, 1.3, -42.9), Vector3(-10.5, -3.3, -42.5))
	await get_tree().create_timer(0.35).timeout
	Sfx.play("flame", -2.0, 0.5)
	var out := create_tween().set_parallel()
	out.tween_property(_span_lava, "position:y", -4.75, 1.3).set_trans(Tween.TRANS_SINE)
	out.tween_property(_span_glow, "light_energy", 1.2, 1.3)
	out.tween_property(_span_glow, "light_color", Color(0.9, 0.6, 0.45), 1.3)
	await out.finished
	_move_door(_door_bed, true)
	await get_tree().create_timer(1.35).timeout
	_cool_span(true)
	if is_instance_valid(home):
		home.make_current()
	eye.queue_free()
	ember.frozen = false


## The fire under the Broken Span goes out: its bed can be walked, and the door in the pit wall opens.
func _cool_span(quiet: bool = false) -> void:
	_span_hot = false
	_span_lava.visible = false
	_span_glow.light_energy = 1.2
	_span_glow.light_color = Color(0.9, 0.6, 0.45)
	if quiet:
		_set_door(_door_bed, true)
	else:
		_move_door(_door_bed, true)


func _on_crystal() -> void:
	if _gate_done:
		return
	_gate_t = GATE_TIME
	_tick = 0.0
	if not _gate_open:
		_gate_open = true
		_move_door(_gate, true)


func _run_gate(delta: float, at: Vector3) -> void:
	if _gate_done or _gate_t <= 0.0:
		return
	_gate_t -= delta
	_tick -= delta
	if _tick <= 0.0:
		_tick = 1.0 if _gate_t > 3.0 else 0.5
		Sfx.play("block", -16.0, 2.6 if _gate_t > 3.0 else 3.2)
	if _gate_t <= 0.0:
		# never shut on top of her, and never shut her in
		if at.x > 23.5 and at.z < -65.6:
			_gate_t = 0.3
		else:
			_gate_open = false
			_move_door(_gate, false)


# ------------------------------------------------------------------ 12. the pyre crown (boss)

func _build_crown() -> void:
	banner_color = Color(0.86, 0.50, 0.08)
	SentinelBody.new().free()          # (carved while the place is being built, so that nothing stutters when it wakes)
	chamber(-10, 10, -74, -96, {"n": [0.0]}, ["s"])
	_adorn(-10, 10, -74, -96)
	_cut_corners(-10, 10, -74, -96, 5.6)
	_torch(Vector3(-9.4, 3.0, -85))
	_torch(Vector3(9.4, 3.0, -85))
	_arch(Vector3(0, 0, -96.5), true)
	_revives.append([_rect(-10, 10, -74, -96), Vector3(0, 0.3, -70.5)])
	_door_vault = door_at(Vector3(0, 0, -96.5), true, true)
	for c: Vector3 in [Vector3(-6.4, 0, -78.2), Vector3(6.4, 0, -78.2), Vector3(-6.4, 0, -92.0), Vector3(6.4, 0, -92.0)]:
		_fire_bowl(c)
	_sigil(Vector3(-3.4, 3.4, -95.9))
	_sigil(Vector3(3.4, 3.4, -95.9))
	for z: float in [-81.0, -89.0]:
		_torch(Vector3(-9.4, 3.0, z))
		_torch(Vector3(9.4, 3.0, z))
	var inlay := Mats.toon(Color(1.0, 0.72, 0.2), {"spec": 0.8, "emission": Color(0.25, 0.12, 0.0), "outline": 0.0})
	_part(_root, MeshKit.ring(7.0, 7.0, Vector2(0.12, 0.02), 64), inlay, Vector3(0, 0.02, -85))
	_part(_root, MeshKit.ring(3.0, 3.0, Vector2(0.10, 0.02), 40), inlay, Vector3(0, 0.02, -85))
	fight_pots("crown", [Vector3(-9.0, 0, -82.6), Vector3(9.0, 0, -82.6), Vector3(-9.0, 0, -87.4), Vector3(9.0, 0, -87.4), Vector3(-9.0, 0, -86.6), Vector3(9.0, 0, -83.4)], _how("crown"))
	_add_fight("crown", _rect(-10, 10, -77.5, -96), [_boss_door], func() -> Array:
		_sentinel = SanctumSentinel.new()
		_sentinel_shed = false
		_sentinel.position = Vector3(0, 0.1, -92.0)
		_root.add_child(_sentinel)
		GameState.show_message("The big door slams shut. At the other end of the hall, a stone pillar turns to look at you.\n\n%s. It has guarded this room for as long as anyone can remember." % BOSS)
		GameState.show_message("Flick: \"Your shield can block its fists, but not the fire! When it hits the floor, fire comes at us, so jump over it. Then hit it while it's getting back up!\"")
		return [_sentinel],
	_on_boss_down)


func _on_boss_down() -> void:
	_move_door(_door_vault, true)
	if not GameState.flags.get("sanctum_boss", false):
		GameState.flags["sanctum_boss"] = true
		GameState.max_hearts += 1
	GameState.heal_full()
	GameState.flags["sanctum_cleared"] = true
	GameState.set_objective(GameState.NEXT_GOAL["phoenix_plume"])
	GameState.show_message("The Sentinel kneels down in front of you, as if it knows you. Then its light goes out.\n\nYou gained a HEART. The way north is open.")
	GameState.show_message("Flick: \"You did it, Ember! It was so big, and you beat it! I only closed my eyes once.\"")
	save_progress()


# ------------------------------------------------------------------ 13. the vault of returning

func _build_vault() -> void:
	banner_color = Color(0.72, 0.10, 0.10)
	chamber(-6, 6, -97, -109, {}, ["s"])
	_adorn(-6, 6, -97, -109)
	_lights(-6, 6, -97, -109)
	_revives.append([_rect(-6, 6, -97, -109), Vector3(0, 0.3, -99)])
	_block(Vector3(5, 0.4, 5), Vector3(0, 0.2, -104.5), _stone_dark)
	var hoard := Chest.new("sanctum_hoard", "This is the chest from the painting. Inside is a red scarf that smells of smoke. It is just your size.\n\nThere is something heavy under the scarf.")
	hoard.position = Vector3(0, 0.4, -104.5)
	_root.add_child(hoard)
	Medal.catch_up()
	hoard.opened.connect(func() -> void: Medal.give("sanctum", self))
	_sigil(Vector3(0, 3.6, -108.9))
	_carpet(Vector3(0, 0, -99.6), Vector3(2.6, 0.04, 4.8))
	var m_coin := Mats.toon(Color(1.0, 0.78, 0.22), {"spec": 0.9, "emission": Color(0.35, 0.2, 0.0), "outline": 0.008})
	for hp: Array in [[-4.4, -107.3, 1.3], [4.4, -107.3, 1.1], [-4.8, -105.0, 0.7], [3.6, -108.0, 0.8]]:
		var at := Vector3(float(hp[0]), 0, float(hp[1]))
		var sc: float = hp[2]
		_part(_root, MeshKit.blob(int(sc * 50.0), 0.22, 2.4, 0.3), m_coin, at, Vector3(sc, sc * 0.45, sc))
		for k in 4:
			var g := Mats.toon([Color(1.0, 0.3, 0.1), Color(0.55, 0.85, 1.0), Color(1.0, 0.95, 0.7), Color(0.9, 0.2, 0.5)][k], {"emission": Color(0.5, 0.3, 0.2), "spec": 1.0, "outline": 0.006})
			_part(_root, MeshKit.gem(6, 0.5, 0.9, 0.9, 0.1), g, at + Vector3(cos(k * 1.7) * sc * 0.6, sc * 0.36, sin(k * 1.7) * sc * 0.6), Vector3.ONE * 0.2)
	mural(Vector3(5.85, 1.9, -102.0), -PI / 2.0, MURAL, Color(0.72, 0.10, 0.10))
	var out := Interactable.new("Step into the light", 2.6, func() -> void: get_tree().call_group("main", "goto", "hollow"))
	out.position = Vector3(-4.6, 1.0, -102.0)
	out.name = "VaultExit"
	_root.add_child(out)
	_block(Vector3(0.2, 3.6, 2.6), Vector3(-5.93, 1.8, -102.0), Mats.toon(Color(0.9, 0.75, 0.5), {"emission": Color(1.3, 1.0, 0.55), "outline": 0.0}), false)


# ------------------------------------------------------------------ running the place

func _process(delta: float) -> void:
	super(delta)
	var ember: CharacterBody3D = get_tree().get_first_node_in_group("player") as CharacterBody3D
	if ember == null:
		return
	var p: Vector3 = ember.global_position
	var at := Vector2(p.x, p.z)
	# nothing bites, and no clock runs, while she is reading: a message holds her still
	var reading: bool = GameState.message_text != ""
	if reading or _hushed:
		for e: Node in get_tree().get_nodes_in_group("enemy"):
			if is_ancestor_of(e):
				(e as CollisionObject3D).disable_mode = CollisionObject3D.DISABLE_MODE_KEEP_ACTIVE
				e.process_mode = Node.PROCESS_MODE_DISABLED if reading else Node.PROCESS_MODE_INHERIT
	_hushed = reading
	if ember.is_on_floor():
		for r: Array in _revives:
			if in_zone(r, 2, p):
				_revive = r[1]
	for t: Array in _triggers:
		if not t[2] and p.y > -3.0 and in_zone(t, 3, p):
			t[2] = true
			(t[1] as Callable).call()
	for f: Dictionary in _fights:
		var state: int = f["state"]
		if state == 0 and (f["rect"] as Rect2).has_point(at):
			f["state"] = 1
			var seal: Array = f["seal"]
			for d: StaticBody3D in seal:
				_move_door(d, false)
			f["foes"] = (f["spawn"] as Callable).call()
			_foes = f["foes"]
		elif state == 1:
			# a foe that has somehow left the world is gone: a sealed room must never wait on it
			for e: Variant in f["foes"]:
				if is_instance_valid(e) and (e as Node3D).global_position.y < kill_y - 4.0:
					(e as Node).queue_free()
			var alive: Array = (f["foes"] as Array).filter(func(e: Variant) -> bool: return FoeKit.on_its_feet(e))
			f["foes"] = alive
			_foes = alive
			if f["id"] == "roost" and is_instance_valid(_brute) and GameState.hearts < _hearts_seen and p.distance_to(_brute.global_position) < 2.8:
				# its bite reaches a long way past its body. Having bitten, it rocks back off her and
				# takes a breath, so that one mistake costs one heart and not three in a row.
				var off: Vector3 = _brute.global_position - p
				off.y = 0.0
				_brute.velocity = off.normalized() * 5.0 + Vector3(0, 4.0, 0)
				_brute._hop = 1.3
			if f["id"] == "roost" and not _brute_shed and is_instance_valid(_brute) and _brute.hp <= 3:
				# hurt, it sheds two cinders of itself
				_brute_shed = true
				for sx: float in [-1.5, 1.5]:
					var spot: Vector3 = _brute.global_position + Vector3(sx, 0.3, 1.0)
					spot.x = clampf(spot.x, 13.4, 23.6)        # never inside a wall: nothing is under the walls
					spot.z = clampf(spot.z, -43.6, -32.4)
					alive.append(_foe("cinderling", spot))
			if f["id"] == "undercroft" and not _under_moth and not alive.is_empty() and not FoeKit.on_its_feet(_under_first):
				_under_moth = true
				alive.append(_foe("moth", _spot(f["rect"], 0.3, 0.0, -1.1)))
			if f["id"] == "crown" and not _sentinel_shed and is_instance_valid(_sentinel) and _sentinel.hp > 0 and _sentinel.hp * 2 <= SanctumSentinel.HP:
				# hurt past half, it calls two cinders out of the pyre bowls behind it
				_sentinel_shed = true
				for sx: float in [-7.0, 7.0]:
					alive.append(_foe("cinderling", Vector3(sx, 0.4, -92.0 if p.z > -85.0 else -79.0)))
			if alive.is_empty():
				f["state"] = 2
				var seal2: Array = f["seal"]
				for d: StaticBody3D in seal2:
					_move_door(d, true)
				(f["win"] as Callable).call()
				mark("f_" + str(f["id"]))
	_hearts_seen = GameState.hearts
	if not reading:
		_run_gate(delta, p)
		_breathe(delta, ember)
	_tick_east()
	_tick_west(delta)
	# the fire under the Span, while it burns
	if _span_hot and p.y < -3.0 and _span_pit.has_point(at):
		ember.global_position = checkpoint
		ember.velocity = Vector3.ZERO
		if ember.has_method("hurt"):
			ember.call("hurt", 1, ember.global_position)
	if not _balcony_seen and p.y > 2.6 and p.x < -24.0 and p.x > -27.0 and p.z < -22.0 and p.z > -27.0 and ember.is_on_floor():
		_balcony_seen = true
		_balcony_warp.enabled = true
		mark("balcony")


## A place on the floor of a fight, by how far it is from the middle of it towards the walls (-1 to 1, west to east and
## north to south): the fight goes along when its rect is moved.
func _spot(r: Rect2, u: float, v: float, y: float) -> Vector3:
	return Vector3(r.get_center().x + u * r.size.x * 0.5, y, r.get_center().y + v * r.size.y * 0.5)


## How far round the middle of it one of the great ones may walk: clear of the walls, and the pots along them.
func _ring_in(r: Rect2) -> float:
	return maxf(3.0, minf(r.size.x, r.size.y) * 0.5 - 1.5)


## A kilnguard, facing the way she comes in (east), with `ring` metres of floor to call its own. The very first sits
## there like any other urn until the cinders are down to one, and Flick says what there is to say about it.
func _kiln(pos: Vector3, ring: float, first: bool = false) -> EliteKiln:
	var k := EliteKiln.new()
	k.position = pos
	k.rotation.y = PI * 0.5
	k.roam = ring
	_root.add_child(k)
	if first:
		k.woke.connect(func() -> void:
			if _kiln_told:
				GameState.toast("Hold {block} and let it hit the shield")
			else:
				_kiln_told = true
				GameState.show_message("One of the urns stands up!\n\nIt is a KILNGUARD, a guard made of hard clay. Your sword cannot cut it.")
				GameState.show_message("Flick: \"Your sword just bounces off! Hold up your shield and let it hit that. Then its lid opens, and you can hit it!\"\n\n(Hold {block} to keep the shield up. To turn it, let go and hold it again.)"))
	return k
