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
##  [11 Stair of Ash]------[10 Undercroft]--tunnel-+               [5e Coffer Court]  push   (under 5c)
##    | key 3 at the top, and a balcony                                       |
##  [ 3 Hall of Cinders ]--[ 2 Hall of the Cycle ]=L1=[5a Drowsing Stones] [5d Slag Run]  run!
##    key 1; purse on a perch   riddle 1 (hub)            |                   |
##  [ 4 Potter's Cellar ]  [ 1 Threshold ]            [5b Kiln Throat]-[5c Censer Walk]-[ 5 Three Birds ]
##                                                      a climb          (9 m up)        riddle 2, key 2
##
## North is -Z. The east wing (5a-5e) is in sanctum_steps.gd, the west wing (13a, 13b, 13) in sanctum_returns.gd, and
## what they are all built with in sanctum_kit.gd. The Cinders balcony stands at +3, rooms 5c and 5 at +9.
##
## The rooms with a fight in them are 28 m each way and the Crown 38. West of the middle, from the south: the cellar, the
## Hall of Cinders, the Ember Niche, the Shutters. The Undercroft (floor at -4.5) lies west of the niche, and the way to it
## from the bed of the Span runs UNDER the niche: whatever asks where she is there must ask how high she stands, too.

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
var _under_moth_foe: Variant = null      # the undercroft's moth, hanging still until that one is down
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
	_far_things(self)
	if not GameState.has_item("phoenix_plume"):
		GameState.set_objective("Solve the riddles of the Sanctum")


## What Flick says in here when he is asked: whatever is next to be done.
static func hint() -> String:
	var rec: Variant = GameState.flags.get("dng_sanctum")
	var did: Dictionary = rec if rec is Dictionary else {}
	var t := "There's one door left, and I can hear something big moving behind it."
	if GameState.flag("sanctum_boss"):
		t = "We did it! Is that daylight, up ahead?"
	elif not did.has("r1"):
		t = "It's a poem about a phoenix's whole life. I wonder which part comes first."
	elif not did.has("k1"):
		t = "There's so much ash in that room. Did some of it just move?"
	elif not did.has("l1"):
		t = "We have a key! I'm sure I saw a locked door somewhere."
	elif not did.has("urn"):
		t = "The birds up there are made of stone, but I think I can hear them talking."
	elif not did.has("run"):
		t = "I don't like how steep that passage is. Do you?"
	elif not did.has("coffer"):
		t = "There's a groove in the floor here. Something has been sliding along it."
	elif not GameState.has_item("phoenix_plume"):
		t = "Something is moving behind that locked door. It sounds heavy."
	elif not did.has("damper"):
		t = "Can you hear that big fire under the broken bridge? It never stops roaring."
	elif not did.has("k3"):
		t = "It's dark under the broken bridge now that the fire is out. I wonder what's down there."
	elif not did.has("l3"):
		t = "We have another key! Which door was it for?"
	elif not did.has("shutters"):
		t = "The fire bounces right off those mirrors. It's so pretty."
	elif not did.has("tally"):
		t = "Hungry, leaving, waiting. That sounds like me!"
	elif not did.has("bk"):
		t = "There's a chest over there, by the nest!"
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
	chamber(-8, 8, 2, -14, {}, ["n"])
	_adorn(-8, 8, 2, -14, {}, false, 7.0)
	for sx: float in [-1.0, 1.0]:
		_banner(Vector3(sx * 5.0, 6.2, -13.95), Vector3(0, 0, 1), Mats.toon(banner_color, {"color2": banner_color.darkened(0.45), "gradient": 1.0, "outline": 0.01, "grain": 0.25, "grain_scale": 6.0}), 1.2)
	_lights(-8, 8, 2, -14)
	_revives.append([_rect(-8, 8, 2, -14), SPAWN + Vector3(0, 0.2, 0)])
	var leave := Interactable.new("Leave the Sanctum", 2.6, func() -> void: get_tree().call_group("main", "goto", "hollow"))
	leave.position = Vector3(0, 1.0, 1.6)
	_root.add_child(leave)
	_block(Vector3(4.0, 4.0, 0.2), Vector3(0, 2.0, 1.93), Mats.toon(Color(0.9, 0.75, 0.5), {"emission": Color(1.2, 0.9, 0.5), "outline": 0.0}), false)
	for sx: float in [-1.0, 1.0]:
		_jar_recess(Vector3(sx * 5.2, 0, 1.98), PI)
	_carpet(Vector3(0, 0, -6.4), Vector3(2.6, 0.04, 13.0))
	_stone_bird(Vector3(-5.6, 0, -5.0), PI / 2.0, 3.8)
	_stone_bird(Vector3(5.6, 0, -5.0), -PI / 2.0, 3.8)
	_tablet(Vector3(4.4, 0, -10.0), -0.5, "Read the plaque", "THE SANCTUM OF RETURNING\n\nA house of three riddles.")
	pots([Vector3(-6.4, 0, -12.6), Vector3(-5.6, 0, -13.0), Vector3(6.8, 0, -0.4), Vector3(-6.8, 0, -0.6)])
	_triggers.append([_rect(-8, 8, -2, -14), func() -> void:
		GameState.show_message("Flick: \"It's nice and warm in here. Three riddles! I like riddles. I'm not very good at them, though.\""), false])


# ------------------------------------------------------------------ 2. the hall of the cycle (hub, riddle 1)

func _build_hub() -> void:
	banner_color = Color(0.80, 0.16, 0.05)
	chamber(-12, 12, -15, -39, {"s": [0.0], "n": [0.0], "w": [-27.0], "e": [-27.0]})
	_adorn(-12, 12, -15, -39, {"w": [-27.0], "e": [-27.0], "n": [0.0], "s": [0.0]}, false, 8.0)
	for q: Vector3 in [Vector3(-11.4, 3.0, -23.2), Vector3(11.4, 3.0, -23.2), Vector3(-11.4, 3.0, -30.8), Vector3(11.4, 3.0, -30.8)]:
		_torch(q)
	_crown_light(Vector3(0, 11.0, -27.3), 5.6, 1.6, 16.0, 2.4)
	_arch(Vector3(0, 0, -14.5), true)
	_arch(Vector3(0, 0, -39.5), true)
	_arch(Vector3(-12.5, 0, -27), false)
	_arch(Vector3(12.5, 0, -27), false)
	_revives.append([_rect(-12, 12, -15, -39), Vector3(0, 0.3, -17)])
	_door_riddle = door_at(Vector3(-12.5, 0, -27), false, true)
	_lock1 = locked_door(Vector3(12.5, 0, -27), false, false, "l1")
	for p: Vector3 in [Vector3(-7.4, 0, -19.0), Vector3(7.4, 0, -19.0), Vector3(-7.4, 0, -35.0), Vector3(7.4, 0, -35.0)]:
		_great_pillar(p, 8.0)
	_tablet(Vector3(0, 0, -19.6), 0.0, "Read the tablet", RIDDLE)
	_brazier("flame", Vector3(-6, 0, -23.6), 1.0)
	_brazier("egg", Vector3(6, 0, -23.6), -1.0)
	_brazier("wing", Vector3(-6, 0, -31.4), 1.0)
	_brazier("ash", Vector3(6, 0, -31.4), -1.0)
	# the ring of the cycle, inlaid in the floor
	_round_floor(Vector3(0, 0, -27.5), 4.0, 8)
	_cut_corners(-12, 12, -15, -39, 5.5, ["sw", "se", "nw", "ne"], 0.0, 11.78, 6.8)
	pots([Vector3(11.0, 0, -22.0), Vector3(-11.0, 0, -21.8), Vector3(11.0, 0, -32.2), Vector3(-11.0, 0, -32.4), Vector3(-10.9, 0, -31.5)])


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
			Reveal.show(self, _door_riddle.global_position, func() -> void: _move_door(_door_riddle, true))
			GameState.set_objective("Look around the Sanctum")
	else:
		for k: String in _braziers:
			_set_lit(k, false)
		_progress = 0
		GameState.show_message("All the fires go out. That was not the order of a phoenix's life.")


# ------------------------------------------------------------------ 3. hall of cinders (sealed fight, key 1)

func _build_cinders() -> void:
	banner_color = Color(0.34, 0.31, 0.32)
	var tall := 10.0
	chamber(-41, -13, -13, -41, {"s": [-22.0]}, ["e", "w"])
	# (the hall of the cycle, whose wall this is on the east, is not as long)
	_wall(-42.0, -39.95, -12.5, false, 0.0, H)
	_wall(-14.05, -12.0, -12.5, false, 0.0, H)
	# the west wall has a doorway three metres up that nothing on this floor can reach
	_wall(-42.0, -26.5, -41.5, false, 0.0, H)
	_wall(-26.5, -22.5, -41.5, false, 0.0, 3.0)
	_wall(-26.5, -22.5, -41.5, false, 5.2, H)
	_block(Vector3(1.2, 0.3, 4.4), Vector3(-41.5, 5.2, -24.5), _gold, false)
	_wall(-22.5, -12.0, -41.5, false, 0.0, H)
	_adorn(-41, -13, -13, -41, {"e": [-27.0], "w": [-24.5], "w_high": [-24.5], "n": [], "s": [-22.0]}, false, tall)
	_cut_corners(-41, -13, -13, -41, 4.6, ["nw", "ne", "se"], 0.0, 14.45, tall - 1.2)
	for q: Vector3 in [Vector3(-40.4, 3.2, -18.2), Vector3(-40.4, 3.2, -31.4), Vector3(-13.6, 3.2, -21.6), Vector3(-13.6, 3.2, -32.4), Vector3(-30.6, 3.2, -13.6), Vector3(-22.4, 3.2, -40.4), Vector3(-31.6, 3.2, -40.4)]:
		_torch(q)
	_torch(Vector3(-40.4, 5.0, -27.6))
	_crown_light(Vector3(-22.0, 14.2, -27.0), 7.0, 1.6, 17.0, 2.3)
	_crown_light(Vector3(-32.0, 14.2, -30.5), 7.0, 1.6, 17.0, 2.3)
	_arch(Vector3(-22, 0, -12.5), true)
	_revives.append([_rect(-41, -13, -13, -41), Vector3(-9.5, 0.3, -27)])
	_door_cellar = door_at(Vector3(-22, 0, -12.5), true, false)
	for p: Vector3 in [Vector3(-19.2, 0, -19.6), Vector3(-19.2, 0, -34.4), Vector3(-34.8, 0, -34.4)]:
		_great_pillar(p, tall)
	# the floor of it: a border of dark stone, and the old hearth in the middle, raked out and gone cold round the edges
	_border(-41, -13, -13, -41, 2.0)
	_round_floor(Vector3(-27.5, 0, -28.0), 5.6, 12)
	for k in 14:
		var a: float = TAU * k / 14.0 + 0.2
		var far: float = 6.5 + 0.5 * sin(k * 2.7)
		_part(_root, MeshKit.blob(k + 30, 0.4, 1.9, 0.3), _lava if k % 3 == 0 else _stone_dark, Vector3(-27.5 + cos(a) * far, 0.02, -28.0 + sin(a) * far), Vector3(0.20, 0.10, 0.16) * (0.8 + 0.6 * absf(sin(k * 1.9))))
	# the plinth stands well clear of the perch: nothing on this floor may serve as a step up to it.
	# (Plinths in rooms with a fight are flat inlays, not steps: a cinderling that hops into the side of
	# a step loses its stride and bounces on the spot.)
	_plinth(Vector3(-27.5, 0, -28.0), 3.0)
	_key1 = key_chest(Vector3(-27.5, 0.1, -28.0), PI / 2.0, false, "k1")
	_stash(_key1)
	# the balcony under that doorway, and across the hall a perch too tall to climb, with a purse on it. Both
	# can be seen from the first visit; neither can be reached until she comes back with wings. (There used to be
	# a second KEY up here. A room should hand over one: key 3 is now at the head of the Stair of Ash.)
	_floor(-41, -38, -22, -27, 3.0, 3.0, _trim)
	_block(Vector3(0.25, 0.12, 5.0), Vector3(-38.1, 3.02, -24.5), _gold, false)
	_floor(-32, -29, -16, -19, PERCH, PERCH, _trim)
	_block(Vector3(3.2, 0.12, 3.2), Vector3(-30.5, PERCH - 0.04, -17.5), _gold, false)
	_perch_chest = Chest.new("", "You find an old leather purse with 50 SUNSTONES in it.")
	_perch_chest.position = Vector3(-29.9, PERCH, -17.5)
	_perch_chest.rotation.y = -PI / 2.0
	_root.add_child(_perch_chest)
	_perch_chest.opened.connect(func() -> void: GameState.add_sunstones(50))
	keep_chest(_perch_chest, "perch")
	_balcony_warp = warp_statue(Vector3(-34.0, 0, -40.0), 0.0, "Ride the ember up to the balcony", Vector3(-39.5, 3.3, -24.5))
	_balcony_warp.enabled = false
	_jar_recess(Vector3(-29.33, 0, -40.98), 0.0)
	fight_pots("cinders", [Vector3(-40.0, 0, -15.0), Vector3(-18.0, 0, -39.9), Vector3(-39.9, 0, -20.6), Vector3(-17.4, 0, -14.3)], _how("cinders"))
	pots([Vector3(-39.6, 3.0, -22.6), Vector3(-24.6, 0, -40.0)])
	for a: Array in [[-16.4, -17.0, 1.7], [-17.0, -37.4, 1.9], [-39.0, -29.4, 1.8], [-29.2, -39.6, 1.3], [-14.4, -30.6, 1.1], [-26.2, -14.2, 1.5], [-34.6, -14.4, 1.2], [-37.8, -37.6, 2.2], [-39.6, -33.0, 1.2], [-21.0, -36.0, 1.2], [-33.4, -36.0, 1.0], [-20.6, -18.2, 1.0]]:
		_ash_heap(Vector3(float(a[0]), 0, float(a[1])), float(a[2]))
	var floor_: Rect2 = _rect(-41, -15.5, -13, -41)
	_add_fight("cinders", floor_, [_door_riddle, _door_cellar], func() -> Array:
		_trial_state = 1
		return wake("cinders"),
	func() -> void:
		_trial_state = 2
		Reveal.show(self, _key1.global_position + Vector3(0, 0.5, 0), func() -> void: _reveal(_key1, true))
		GameState.show_message("Flick: \"Look, there's another chest up on that block. There's a doorway up there too, but no stairs.\""), func() -> Array:
		var small: Array = [_foe("cinderling", _spot(floor_, 0.10, 0.62, 0.3)), _foe("cinderling", _spot(floor_, 0.12, -0.62, 0.3)), _foe("moth", _spot(floor_, 0.12, 0.0, 3.4))]
		var urn: EliteKiln = _kiln(_spot(floor_, -0.12, 0.10, 0.1), _ring_in(floor_), true)
		urn.hold_back(small)
		return small + [urn])


# ------------------------------------------------------------------ 4. potter's cellar (optional)

func _build_cellar() -> void:
	banner_color = Color(0.50, 0.30, 0.14)
	chamber(-33, -12, 5, -12, {}, ["n"])
	_adorn(-33, -12, 5, -12, {"s": []})
	_lights(-33, -12, 5, -12)
	_revives.append([_rect(-33, -12, 5, -12), Vector3(-22, 0.3, -10)])
	var spots: Array = []
	for i in 4:
		spots.append(Vector3(-31.8 + i * 0.9, 0, 3.8))
		spots.append(Vector3(-13.2 - i * 0.9, 0, 3.6))
	spots.append(Vector3(-31.8, 0, 2.4))
	spots.append(Vector3(-13.2, 0, 2.4))
	pots(spots)
	var hoard := Chest.new("", "Under the broken pots you find a purse with 50 SUNSTONES in it.")
	hoard.position = Vector3(-22, 0, 3.6)
	hoard.rotation.y = PI
	_root.add_child(hoard)
	if GameState.flags.get("sanctum_purse", false):
		hoard.set_opened()
	hoard.opened.connect(func() -> void:
		GameState.flags["sanctum_purse"] = true
		GameState.add_sunstones(50))
	for p: Vector3 in [Vector3(-25.5, 0.1, -1.0), Vector3(-18.5, 0.1, -1.0), Vector3(-22, 0.1, -4.0)]:
		var s := Sunstone.new()
		s.value = 5
		s.position = p
		_root.add_child(s)
	_lurk(_rect(-33, -12, 4, -11), [["moth", Vector3(-22, 3.2, 0.0)]])
	# shelves of jars along both sides, and the potter's own things: a wheel, a trough of clay, a kiln long out
	for z: float in [-9.7, -5.3, -1.4]:
		_shelf(Vector3(-32.6, 0, z))
		_shelf(Vector3(-12.4, 0, z))
	_potter(Vector3(-28.6, 0, -6.6), Vector3(-15.6, 0, -7.0))
	_work_table(Vector3(-17.2, 0, -1.4), 0.12)
	_work_table(Vector3(-27.4, 0, 1.6), 1.45)
	_crown_light(Vector3(-22.0, 8.4, -3.6), 5.0, 1.2, 13.0, 2.2)


## A trestle table with what was being made on it when the work stopped. Solid.
func _work_table(pos: Vector3, yaw: float) -> void:
	var wood := Mats.toon(Color(0.40, 0.24, 0.13), {"outline": 0.012, "grain": 0.35, "grain_scale": 7.0})
	var clay := Mats.toon(Color(0.66, 0.40, 0.27), {"color2": Color(0.42, 0.24, 0.17), "gradient": 1.0, "outline": 0.012, "grain": 0.2})
	var b := StaticBody3D.new()
	b.position = pos
	b.rotation.y = yaw
	_root.add_child(b)
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(2.7, 0.95, 1.1)
	cs.shape = sh
	cs.position.y = 0.475
	b.add_child(cs)
	for k in 3:
		_part(b, MeshKit.round_box(Vector3(2.7, 0.08, 0.35), 0.025, 0.02, k + 2), wood, Vector3(0.04 * (k - 1), 0.88, (k - 1) * 0.37))
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			_part(b, MeshKit.tube(PackedVector3Array([Vector3(sx * 1.05, 0, sz * 0.46), Vector3(sx * 0.98, 0.86, sz * 0.20)]), [0.055, 0.05], 7), wood, Vector3.ZERO)
		_part(b, MeshKit.tube(PackedVector3Array([Vector3(sx * 1.02, 0.36, -0.34), Vector3(sx * 1.02, 0.36, 0.34)]), [0.035, 0.035], 6), wood, Vector3.ZERO)
	var bowl: ArrayMesh = MeshKit.column([[0.0, 0.10, 0.10], [0.04, 0.12, 0.12], [0.16, 0.24, 0.24], [0.18, 0.24, 0.24], [0.08, 0.10, 0.10]], 14)
	var jug: ArrayMesh = MeshKit.column([[0.0, 0.10, 0.10], [0.05, 0.15, 0.15], [0.22, 0.20, 0.20], [0.36, 0.11, 0.11], [0.46, 0.14, 0.14], [0.45, 0.10, 0.10]], 14)
	for k in 3:
		_part(b, bowl, clay, Vector3(-0.95, 0.92 + 0.07 * k, 0.12))
	_part(b, jug, clay, Vector3(-0.35, 0.92, -0.2))
	_part(b, jug, clay, Vector3(0.10, 0.92, 0.16), Vector3.ONE * 0.8)
	_part(b, jug, clay, Vector3(0.62, 1.07, -0.10), Vector3.ONE * 0.9).rotation = Vector3(0.3, 0.6, PI * 0.5)
	_part(b, MeshKit.blob(6, 0.25, 1.6, 0.3), clay, Vector3(1.0, 0.94, 0.2), Vector3(0.22, 0.16, 0.18))


## A potter's wheel with a pot still on it and a trough of dried clay beside it, and a round brick kiln with its mouth open.
func _potter(wheel: Vector3, kiln: Vector3) -> void:
	var wood := Mats.toon(Color(0.40, 0.24, 0.13), {"outline": 0.012, "grain": 0.35, "grain_scale": 7.0})
	var clay := Mats.toon(Color(0.66, 0.40, 0.27), {"color2": Color(0.42, 0.24, 0.17), "gradient": 1.0, "outline": 0.012, "grain": 0.2})
	var brick := Mats.toon(Color(0.52, 0.27, 0.19), {"outline": 0.012, "tile_size": 0.7, "grain": 0.35, "grain_scale": 4.0})
	var b := StaticBody3D.new()
	b.position = wheel
	_root.add_child(b)
	WorldProps.cyl(b, 0.62, 0.9)
	_part(b, MeshKit.column([[0.0, 0.62, 0.62], [0.10, 0.62, 0.62], [0.12, 0.10, 0.10], [0.70, 0.09, 0.09], [0.72, 0.44, 0.44], [0.80, 0.44, 0.44]], 20), wood, Vector3.ZERO)
	_part(b, MeshKit.column([[0.0, 0.13, 0.13], [0.10, 0.22, 0.22], [0.26, 0.26, 0.26], [0.40, 0.17, 0.17], [0.47, 0.21, 0.21], [0.45, 0.16, 0.16]], 16), clay, Vector3(0, 0.80, 0))
	_block(Vector3(0.50, 0.42, 0.50), wheel + Vector3(0.2, 0.21, 1.15), wood)
	_block(Vector3(1.7, 0.46, 0.85), wheel + Vector3(-1.7, 0.23, -0.4), wood)
	_part(_root, MeshKit.blob(9, 0.25, 1.6, 0.2), clay, wheel + Vector3(-1.7, 0.42, -0.4), Vector3(0.66, 0.20, 0.30))
	var k := StaticBody3D.new()
	k.position = kiln
	_root.add_child(k)
	WorldProps.cyl(k, 1.35, 2.6)
	_part(k, MeshKit.column([[0.0, 1.45, 1.45], [0.25, 1.36, 1.36], [1.2, 1.34, 1.34], [1.9, 1.10, 1.10], [2.4, 0.62, 0.62], [2.6, 0.42, 0.42], [3.1, 0.38, 0.38], [3.12, 0.28, 0.28]], 18), brick, Vector3.ZERO)
	for y: float in [0.62, 1.32]:
		_part(k, MeshKit.ring(1.33, 1.33, Vector2(0.06, 0.05), 30, 6), _trim, Vector3(0, y, 0))
	var mouth := Node3D.new()
	mouth.rotation.y = -PI * 0.5 - 0.3
	k.add_child(mouth)
	_part(mouth, MeshKit.tube(PackedVector3Array([Vector3(-0.48, 0.12, 1.30), Vector3(-0.46, 0.72, 1.32), Vector3(-0.26, 1.05, 1.32), Vector3(0, 1.16, 1.32), Vector3(0.26, 1.05, 1.32), Vector3(0.46, 0.72, 1.32), Vector3(0.48, 0.12, 1.30)]), [0.12, 0.12, 0.12, 0.12, 0.12, 0.12, 0.12], 7, Vector3.BACK), _trim, Vector3.ZERO)
	_part(mouth, _ball, Mats.toon(Color(0.09, 0.05, 0.05), {"outline": 0.0, "rim": 0.0}), Vector3(0, 0.55, 1.24), Vector3(0.44, 0.54, 0.16))


# ------------------------------------------------------------------ 5. the three birds (riddle 2, key 2)

func _build_birds() -> void:
	_own_stone(Color(0.86, 0.76, 0.58), Color(0.76, 0.66, 0.52), Color(0.92, 0.82, 0.62))
	banner_color = Color(0.86, 0.62, 0.10)
	# round, and high up: the aviary at the top of the east wing
	_disc(AVIARY, AVIARY_R + 0.6, RAFTERS, 1.0, _stone)
	_round_wall(AVIARY, AVIARY_R, RAFTERS - 1.0, RAFTERS + 7.6, [[90.0, RAFTERS, RAFTERS + 3.6], [0.0, RAFTERS, RAFTERS + 3.6]])
	_passage(56.5, 60.5, -49.5, -53.0, RAFTERS, false)
	var lid := Mats.toon(Color(0.13, 0.08, 0.07), {"outline": 0.0, "rim": 0.0})
	_part(_root, MeshKit.column([[7.5, 12.95, 12.95], [7.55, 12.95, 12.95], [11.9, 5.4, 5.4], [13.1, 0.6, 0.6]], 40, false, true), lid, AVIARY)
	_dome(AVIARY, AVIARY_R, 7.4, 12.7)
	for k in 12:
		var a: float = TAU * (k + 0.5) / 12.0
		var o := Vector3(cos(a), 0, sin(a))
		_part(_root, MeshKit.tube(PackedVector3Array([AVIARY + o * (AVIARY_R - 0.1), AVIARY + o * (AVIARY_R - 0.15) + Vector3(0, 6.4, 0), AVIARY + o * (AVIARY_R - 2.4) + Vector3(0, 9.0, 0), AVIARY + o * 4.6 + Vector3(0, 11.6, 0), AVIARY + Vector3(0, 12.6, 0)]), [0.36, 0.28, 0.24, 0.20, 0.16], 9), _trim, Vector3.ZERO)
	_part(_root, MeshKit.ring(AVIARY_R - 0.05, AVIARY_R - 0.05, Vector2(0.18, 0.20), 64), _trim, AVIARY + Vector3(0, 5.7, 0))
	# the course along the foot of the wall stops at the two doorways: it used to run across them, through her shins
	for e: Vector2 in [Vector2(12.0, 78.0), Vector2(102.0, 348.0)]:
		var arc := PackedVector3Array()
		var fat: Array = []
		var n: int = int((e.y - e.x) / 5.0)
		for i in n + 1:
			var a: float = deg_to_rad(lerpf(e.x, e.y, float(i) / n))
			arc.append(Vector3(cos(a), 0, sin(a)) * (AVIARY_R - 0.05))
			fat.append(Vector2(0.18, 0.20))
		_part(_root, MeshKit.tube(arc, fat, 8, Vector3.UP), _trim, AVIARY + Vector3(0, 0.22, 0))
	var inlay := Mats.toon(Color(1.0, 0.72, 0.2), {"spec": 0.8, "emission": Color(0.25, 0.12, 0.0), "outline": 0.0})
	_part(_root, MeshKit.ring(8.2, 8.2, Vector2(0.09, 0.02), 60), inlay, AVIARY + Vector3(0, 0.02, 0))
	_round_floor(AVIARY, 3.2, 12)
	for deg: float in [22.5, 60.0, 120.0, 157.5, 180.0, -60.0, -120.0]:
		var o := Vector3(cos(deg_to_rad(deg)), 0, sin(deg_to_rad(deg)))
		_torch(AVIARY + o * (AVIARY_R - 0.7) + Vector3(0, 3.0, 0))
	_glow(AVIARY + Vector3(0, 7.6, 0), Color(1.0, 0.86, 0.62), 3.0, 17.0)
	_rise(_rect(46, 71.4, -50.2, -77), Vector3(58.5, RAFTERS + 0.3, -47.8), RAFTERS - 1.0, 20.0)
	key_source("urn")
	_tablet(AVIARY + Vector3(-2.4, 0, 5.4), 0.35, "Read the tablet", BIRDS)
	_bird("dawn", -30.0, Color(1.0, 0.55, 0.45), 3.5)
	_bird("noon", -90.0, Color(1.0, 0.85, 0.3), 4.6)
	_bird("dusk", -150.0, Color(0.65, 0.35, 0.85), 3.5)
	pots([AVIARY + Vector3(7.6, 0, 7.8), AVIARY + Vector3(-7.8, 0, 7.6), AVIARY + Vector3(-8.5, 0, 6.8), AVIARY + Vector3(-10.9, 0, 0.9)])
	_when(_rect(47, 70.4, -52.7, -76.4), func() -> void:
		GameState.show_message("Flick: \"Three stone birds! They look very serious.\""), RAFTERS - 1.0, 20.0)
	_own_stone()


## A stone bird, its hour painted on the wall behind it and its urn in front, `deg` round the aviary (0 = east,
## -90 = north). They are laid out along local +X, outward from the middle.
func _bird(id: String, deg: float, sun: Color, sun_y: float) -> void:
	var title: String = id.to_upper()
	var hold := Node3D.new()
	hold.position = AVIARY
	hold.rotation.y = -deg_to_rad(deg)
	add_child(hold)
	var out: float = AVIARY_R - 9.0          # (how far the wall stands behind the place these were first drawn for)
	var keep: Node3D = _root
	_root = hold
	_block(Vector3(1.9, 0.9, 1.9), Vector3(6.9 + out, 0.45, 0), _stone_dark)
	_block(Vector3(2.1, 0.14, 2.1), Vector3(6.9 + out, 0.9, 0), _gold, false)
	var bird := PhoenixModel.new()
	bird.position = Vector3(6.9 + out, 0.95, 0)
	bird.rotation.y = -PI / 2.0
	bird.scale = Vector3.ONE * 5.0
	bird.process_mode = Node.PROCESS_MODE_DISABLED
	hold.add_child(bird)
	_petrify(bird, Mats.toon(Color(0.62, 0.52, 0.44), {"outline": 0.012, "grain": 0.2, "grain_scale": 3.0}))
	_glow(Vector3(6.1 + out, 3.0, 0), sun, 2.2, 5.5)
	# its hour, painted on the wall behind it
	var m_sun := Mats.toon(sun, {"emission": sun * 1.8, "outline": 0.0})
	_part(hold, _ball, m_sun, Vector3(8.88 + out, sun_y, 0), Vector3(0.10, 0.62, 0.62))
	if id == "noon":
		for k in 8:
			var a: float = TAU * k / 8.0
			_part(hold, MeshKit.tube(PackedVector3Array([Vector3(8.86 + out, sun_y + sin(a) * 0.8, cos(a) * 0.8), Vector3(8.86 + out, sun_y + sin(a) * 1.25, cos(a) * 1.25)]), [0.07, 0.02], 6), m_sun, Vector3.ZERO)
	else:
		_block(Vector3(0.3, 0.75, 2.1), Vector3(8.84 + out, sun_y - 0.4, 0), _stone_dark, false)
		_block(Vector3(0.34, 0.1, 2.3), Vector3(8.84 + out, sun_y, 0), _gold, false)
	var hear := Interactable.new("Listen to the bird of %s" % title, 2.4, func() -> void: GameState.show_message(SAYS[id]))
	hear.position = Vector3(5.6 + out, 1.5, 0)
	hold.add_child(hear)
	# its urn
	var urn := StaticBody3D.new()
	urn.position = Vector3(3.4 + out, 0, 0)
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
	reach.position = Vector3(2.8 + out, 1.0, 0)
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
		Sfx.play("pickup", -6.0, 0.8)
		GameState.show_message("You reach in and find a SMALL KEY!")
		Reveal.show(self, _door_run.global_position, func() -> void: _move_door(_door_run, true))
	else:
		GameState.show_message("There is no key in this urn. A cinderling jumps out of it!")
		_foe("cinderling", it.global_position + (AVIARY - it.global_position).normalized() * 1.4 * Vector3(1, 0, 1) - Vector3(0, 0.8, 0))


# ------------------------------------------------------------------ 6. the brute's roost (mini-boss, the plume)

func _build_roost() -> void:
	banner_color = Color(0.85, 0.36, 0.05)
	var tall := 11.0
	chamber(13, 41, -40, -68, {}, ["w", "e"])
	_wall(-46.0, -39.0, 41.5, false, 0.0, H)
	_wall(-69.0, -50.0, 41.5, false, 0.0, H)
	_wall(-50.0, -46.0, 41.5, false, 0.0, 1.95)
	_adorn(13, 41, -40, -68, {"w": [-46.0], "e": [-48.0], "e_high": [-48.0], "n": [27.0], "s": []}, false, tall)
	_cut_corners(13, 41, -40, -68, 3.0, ["sw"], 0.0, 15.45, tall - 1.2)
	_cut_corners(13, 41, -40, -68, 5.0, ["se"], 0.0, 15.45, tall - 1.2)
	_cut_corners(13, 41, -40, -68, 7.5, ["ne", "nw"], 0.0, 15.45, tall - 1.2)
	for q: Vector3 in [Vector3(13.6, 3.2, -51.6), Vector3(40.4, 3.2, -45.3), Vector3(40.4, 3.2, -52.0), Vector3(24.0, 3.2, -40.6), Vector3(33.0, 3.2, -40.6), Vector3(13.6, 3.2, -58.2), Vector3(40.4, 3.2, -58.2)]:
		_torch(q)
	_crown_light(Vector3(21.0, 15.2, -50.0), 7.4, 1.7, 17.0, 2.4)
	_crown_light(Vector3(33.0, 15.2, -56.0), 7.4, 1.7, 17.0, 2.4)
	# she comes in on a perch at the side of it, through the second lock, and has to jump down
	_floor(38.4, 41.6, -46.0, -50.0, 2.9, 2.9, _trim)
	_block(Vector3(0.2, 0.14, 4.0), Vector3(38.45, 2.87, -48.0), _gold, false)
	_lock2 = locked_door(Vector3(43.6, 2.9, -48.0), false, false, "l2")
	_rise(_rect(13, 41.4, -40, -68), Vector3(49.0, 3.2, -48.2))
	var nest := Vector3(27, 0, -61.0)
	_plinth(nest, 5.0)
	_plume_chest = Chest.new("phoenix_plume", "You found the PHOENIX PLUME!\n\nIt is a feather that never stops burning. Hold {jump} while you are falling to open wings of fire and glide.")
	_plume_chest.position = nest + Vector3(0, 0.1, 0)
	_root.add_child(_plume_chest)
	_chest = _plume_chest._inter
	_stash(_plume_chest)
	_sigil(Vector3(27, 4.4, -67.9))
	# the nest: branches as thick as her arm, trodden flat, and what has been dropped round it. (Flat enough to walk over.)
	var twig := Mats.toon(Color(0.42, 0.26, 0.14), {"outline": 0.012, "grain": 0.4, "grain_scale": 8.0})
	for e: Array in [[5.4, 0.10, 0.62, 0.04, 0.0], [5.3, 0.12, 0.34, 0.12, 0.5]]:
		_part(_root, MeshKit.ring(float(e[0]), float(e[0]), Vector2(float(e[1]), float(e[2])), 40), twig, nest + Vector3(0, float(e[3]), 0)).rotation.y = float(e[4])
	var sticks := SurfaceTool.new()
	for k in 130:
		var a: float = k * 2.399
		var o := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-o.z, 0, o.x) * (1.0 if k % 3 else -1.0)
		var far: float = 4.75 + 0.42 * (k % 5) * 0.75
		var long: float = 0.8 + 0.7 * absf(sin(k * 1.7))
		var up: float = 0.08 + 0.05 * (k % 4)
		MeshKit.add(sticks, MeshKit.tube(PackedVector3Array([o * (far - 0.25) - side * long + Vector3(0, up * 0.6, 0), o * far + Vector3(0, up + 0.05, 0), o * (far + 0.3 * sin(k * 2.9)) + side * long + Vector3(0, up + 0.10 * (k % 3), 0)]), [0.035, 0.055, 0.02], 5))
	_part(_root, sticks.commit(), twig, nest)
	for k in 16:
		var a: float = TAU * k / 16.0 + 0.2
		var far: float = 7.4 + 2.2 * absf(sin(k * 2.3))
		_part(_root, MeshKit.tube(PackedVector3Array([Vector3.ZERO, Vector3(0.6, 0.02, 0.1)]), [Vector2(0.01, 0.02), Vector2(0.012, 0.13), Vector2(0.01, 0.01)], 6, Vector3.UP), _gold, nest + Vector3(cos(a) * far, 0.03, clampf(sin(a) * far, -5.4, 9.0))).rotation.y = a * 2.3
	_border(13, 41, -40, -68, 2.2)
	for x: float in [20.0, 29.33]:
		_jar_recess(Vector3(x, 0, -40.02), PI)
	# (both taller than she can climb, even from the fallen drum beside them: up there the Brute could not come at her)
	_stump(Vector3(17.8, 0, -61.4), 3.2, 0.4)
	_stump(Vector3(36.4, 0, -61.6), 2.9, 2.4, 2)
	_great_pillar(Vector3(18.4, 0, -53.4), tall)
	for c: Vector3 in [Vector3(20.5, 0, -47.0), Vector3(33.5, 0, -47.0), Vector3(21.0, 0, -59.0), Vector3(33.0, 0, -61.0)]:
		_chain(c + Vector3(0, 13.4, 0), 6.4 + fmod(absf(c.x), 1.0) * 1.6)
	_plume_chest.opened.connect(func() -> void:
		GameState.flags["sanctum_plume"] = true
		GameState.show_message("Flick: \"You have wings! Now we can fly together!\"")
		GameState.show_message("Flick: \"Come on, I want to see you fly!\"")
		GameState.set_objective("See what's across the Broken Span"))
	fight_pots("roost", [Vector3(14.0, 0, -49.6), Vector3(14.0, 0, -56.0), Vector3(24.6, 0, -41.0), Vector3(33.4, 0, -41.0), Vector3(40.0, 0, -54.0)], _how("roost"))
	_add_fight("roost", _rect(13.5, 41, -42.5, -68), [_lock2], func() -> Array:
		wake("roost")
		_brute_shed = false
		GameState.show_message("The door slams shut. In the middle of the room, a pile of hot rock stands up.\n\nIt is a CINDER BRUTE. It is slow, but it is very strong.")
		return [_brute],
	func() -> void:
		Reveal.show(self, _plume_chest.global_position + Vector3(0, 0.5, 0), func() -> void:
			_reveal(_plume_chest, true)
			_move_door(_door_roost_exit, true)), func() -> Array:
		_brute = _foe("brute", Vector3(27, 0.6, -59.0)) as Cinderling
		_brute.sight = 40.0
		return [_brute])


# ------------------------------------------------------------------ 7. the broken span (glide both ways)

func _build_span() -> void:
	banner_color = Color(0.55, 0.10, 0.08)
	var tall := 10.0
	chamber(-12, 12, -40, -75, {"w": [-64.0], "e": [-46.0], "n": [0.0]}, ["s"], false)
	_adorn(-12, 12, -40, -75, {"w": [-64.0], "e": [-46.0], "n": [0.0], "s": [0.0]}, true, tall)
	_arch(Vector3(12.5, 0, -46), false)
	_arch(Vector3(-12.5, 0, -64), false)
	_arch(Vector3(0, 0, -75.5), true)
	_floor(-12, 12, -40, -52, 0.0, 8.0)
	_floor(-12, 12, -59, -75, 0.0, 8.0)
	# the fire under the span: deadly until the damper in the Flue starves it. Under the fire, a floor
	# and a door in the west wall of the pit.
	_span_pit = _rect(-12, 12, -52, -59)
	_floor(-13, 13, -52, -59, -4.5, 1.0, _stone_dark)
	_span_lava = _block(Vector3(24, 0.2, 7), Vector3(0, -3.9, -55.5), _lava, false)
	_span_glow = OmniLight3D.new()
	_span_glow.light_color = Color(1.0, 0.45, 0.12)
	_span_glow.light_energy = 4.0
	_span_glow.omni_range = 18.0
	_span_glow.position = Vector3(0, -2.0, -55.5)
	_root.add_child(_span_glow)
	_block(Vector3(1, 8, 7), Vector3(12.5, -4, -55.5), _stone_dark)
	_wall(-59.0, -57.5, -12.5, false, -8.0, 0.0)
	_wall(-53.5, -52.0, -12.5, false, -8.0, 0.0)
	_wall(-57.5, -53.5, -12.5, false, -0.9, 0.0)
	_block(Vector3(1.2, 0.3, 4.4), Vector3(-12.5, -0.9, -55.5), _gold, false)
	_door_bed = door_at(Vector3(-12.5, -4.5, -55.5), false, true)
	# what is left of the bridge: a charred stump on each rim, its posts still standing
	var char_ := Mats.toon(Color(0.14, 0.11, 0.10), {"outline": 0.01, "grain": 0.4, "grain_scale": 6.0})
	for sz: float in [-1.0, 1.0]:
		var rim: float = -55.5 + sz * 3.5
		_block(Vector3(1.8, 0.4, 0.9), Vector3(0, -0.2, rim - sz * 0.45), char_)
		for k in 4:
			_part(_root, MeshKit.blob(k + 60, 0.4, 1.8, 0.0), char_, Vector3(-0.66 + k * 0.44, -0.25, rim - sz * (0.95 + 0.12 * (k % 2))), Vector3(0.28, 0.22, 0.30))
		for sx: float in [-1.0, 1.0]:
			_part(_root, MeshKit.column([[0.0, 0.16, 0.16], [1.0 + 0.3 * sx * sz, 0.12, 0.12], [1.25 + 0.3 * sx * sz, 0.04, 0.07]], 8), char_, Vector3(sx * 0.75, 0, rim + sz * 0.25))
	for c: Vector3 in [Vector3(-7.4, 0, -55.5), Vector3(7.6, 0, -54.0), Vector3(1.5, 0, -57.0)]:
		_chain(c + Vector3(0, 13.4, 0), 9.0 + fmod(absf(c.x), 2.0))
	warp_statue(Vector3(8.5, -4.5, -58.1), 0.0, "Ride the ember up to the span", Vector3(0, 0.3, -44.0))
	for z: float in [-41.8, -49.0, -61.4, -73.2]:
		_torch(Vector3(-11.4, 3.2, z))
		_torch(Vector3(11.4, 3.2, z))
	_crown_light(Vector3(0, 13.6, -67.5), 6.6, 1.6, 15.0, 2.6)
	_crown_light(Vector3(0, 13.6, -45.6), 6.6, 1.4, 13.0, 2.2)
	# two that once looked at one another down the length of the bridge, each side
	for sx: float in [-1.0, 1.0]:
		_stone_bird(Vector3(sx * 9.6, 0, -49.6), PI, 3.6)
		_stone_bird(Vector3(sx * 9.6, 0, -61.6), 0.0, 3.6)
		_great_pillar(Vector3(sx * 6.4, 0, -70.6), tall)
	# going north: launch from the raised western ledge. Coming back: from the eastern one.
	_launch(-5, -1, -49, -52, Vector3(-3, 0, -46.25), Vector3(-3, 1, -49), Vector3(0, 0, -1))
	_launch(1, 5, -59, -62, Vector3(3, 0, -64.75), Vector3(3, 1, -62), Vector3(0, 0, 1))
	_door_roost_exit = door_at(Vector3(12.5, 0, -46), false, true)
	_tablet(Vector3(3.0, 0, -50.9), 0.0, "Read the plaque", "THE BROKEN SPAN\n\nThere was a bridge here. She burned it herself, so that nobody without wings could follow her.")
	zone(-12, 12, -40, -52, Vector3(0, 0.3, -44.0))
	zone(-12, 12, -59, -75, Vector3(0, 0.3, -69.0))
	_revives.append([_rect(-12, 12, -40, -52), Vector3(0, 0.3, -44.0)])
	_revives.append([_rect(-12, 12, -59, -75), Vector3(0, 0.3, -69.0)])
	pots([Vector3(-10.6, 0, -41.2), Vector3(10.6, 0, -73.6), Vector3(9.8, 0, -73.9), Vector3(-10.8, 0, -60.2)])
	_triggers.append([_rect(-12, 12, -43, -52), func() -> void:
		if not GameState.has_item("phoenix_plume"):
			GameState.show_message("Flick: \"That's a really long way across, and a really long way down. You can't jump that far.\""), false])
	_lurk(_rect(-12, 12, -59, -75), [["moth", Vector3(-4, 3.4, -68)]])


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
	var tall := 9.0
	_own_stone(Color(0.60, 0.42, 0.38), Color(0.42, 0.24, 0.26), Color(0.62, 0.42, 0.38))
	# (its end walls stop inside the Span's wall, and that wall is faced with this room's stone: the Span is built of another)
	chamber(-41, -13, -43, -71, {}, ["e", "n", "s"])
	_wall(-42.0, -12.5, -42.5, true, 0.0, H)
	_wall(-42.0, -12.5, -71.5, true, 0.0, H)
	_reface(-13.0, -1.0, -43, -71, [-64.0])
	_adorn(-41, -13, -43, -71, {"e": [-64.0], "n": [], "s": []}, false, tall)
	_cut_corners(-41, -13, -43, -71, 8.2, ["sw", "se", "nw"], 0.0, 13.45, tall - 1.2)
	_cut_corners(-41, -13, -43, -71, 3.4, ["ne"], 0.0, 13.45, tall - 1.2)
	for q: Vector3 in [Vector3(-40.4, 3.2, -53.0), Vector3(-40.4, 3.2, -61.0), Vector3(-27.0, 3.2, -43.6), Vector3(-22.6, 3.2, -70.4), Vector3(-31.6, 3.2, -70.4), Vector3(-13.6, 3.2, -54.6)]:
		_torch(q)
	_revives.append([_rect(-41, -13, -43, -71), Vector3(-9.5, 0.3, -64), -2.0, 99.0])
	_door_niche = door_at(Vector3(-12.5, 0, -64), false, false)
	# a round floor under a round of eight pillars, and the shard's own bed of coals at the far side
	var mid := Vector3(-27, 0, -57)
	_round_floor(mid, 6.4, 16)
	for k in 8:
		var a: float = deg_to_rad(22.5 + 45.0 * k)
		var at: Vector3 = mid + Vector3(cos(a), 0, sin(a)) * 10.6
		if k == 0:
			continue                    # (that one stood in the way in)
		if k == 2 or k == 5:
			_stump(at, 1.5 + 0.35 * k, a, 0)
		else:
			_great_pillar(at, tall)
	_plinth(Vector3(-37.6, 0, -57.0), 2.4)
	_shard_chest = Chest.new("sanctum_shard", "Wrapped in a piece of burnt red cloth, you find an EMBER SHARD.")
	_shard_chest.position = Vector3(-37.6, 0.1, -57.0)
	_shard_chest.rotation.y = PI / 2.0
	_root.add_child(_shard_chest)
	_shard_chest.opened.connect(func() -> void: GameState.add_shard())
	fight_pots("niche", [Vector3(-39.8, 0, -52.6), Vector3(-39.8, 0, -61.6), Vector3(-26.0, 0, -44.2), Vector3(-14.2, 0, -58.0)], _how("niche"))
	var coal := Mats.toon(Color(1.0, 0.32, 0.08), {"emission": Color(1.8, 0.45, 0.06), "outline": 0.006, "spec": 0.8})
	for c: Array in [[-40.2, -57.0, 1.7], [-40.3, -55.6, 1.1], [-40.3, -58.5, 1.25], [-39.4, -54.6, 0.7], [-39.5, -59.6, 0.6], [-22.0, -70.4, 1.3], [-23.4, -70.5, 0.8], [-20.9, -70.3, 0.6], [-31.4, -43.7, 1.2], [-32.6, -43.8, 0.75], [-30.4, -43.6, 0.6], [-14.0, -50.9, 0.9], [-13.8, -52.0, 0.6]]:
		_part(_root, MeshKit.gem(5, 0.5, 1.6, 0.3, 0.1), coal, Vector3(float(c[0]), 0.1, float(c[1])), Vector3.ONE * float(c[2])).rotation = Vector3(0.2 * float(c[2]), float(c[0]), 0.25)
	for q: Vector3 in [Vector3(-38.6, 2.2, -57.0), Vector3(-22.0, 1.8, -69.0), Vector3(-31.4, 1.8, -45.0)]:
		_glow(q, Color(1.0, 0.25, 0.12), 2.5, 9.0)
	_crown_light(mid + Vector3(0, 13.0, 0), 6.6, 1.9, 18.0, 3.6)
	_own_stone()
	if not GameState.has_item("sanctum_shard"):
		_stash(_shard_chest)
		var floor_: Rect2 = _rect(-41, -15.5, -43, -71)
		_add_fight("niche", floor_, [_door_niche], func() -> Array:
			return wake("niche"),
		func() -> void:
			Reveal.show(self, _shard_chest.global_position + Vector3(0, 0.5, 0), func() -> void: _reveal(_shard_chest, true)),
		func() -> Array:
			return [_kiln(_spot(floor_, -0.05, 0.05, 0.1), _ring_in(floor_)), _foe("cinderling", _spot(floor_, 0.0, -0.55, 0.3)), _foe("moth", _spot(floor_, 0.20, -0.30, 3.2))])


# ------------------------------------------------------------------ 10. the undercroft (lower level)

func _build_undercroft() -> void:
	banner_color = Color(0.30, 0.32, 0.40)
	# the way in, under the niche: what was swept down here was swept along this
	var tunnel := Vector2(-12.0, -42.0)
	_floor(tunnel.y, tunnel.x, -53.5, -57.5, -4.515, 1.0, _stone_dark)
	for z: float in [-53.0, -58.0]:
		_wall(tunnel.y, tunnel.x - 1.0, z, true, -5.5, -0.9)
	_block(Vector3(2.6, 0.9, 6.0), Vector3(-41.6, -0.52, -55.5), _stone_dark)
	_block(Vector3(28.0, 0.08, 4.0), Vector3(-27.0, -1.04, -55.5), _stone_dark, false)
	for k in 8:
		var x: float = -14.6 - 3.6 * k
		var rib := PackedVector3Array()
		for i in 11:
			var a: float = PI * i / 10.0
			rib.append(Vector3(x, -2.6 + sin(a) * 1.42, -55.5 - cos(a) * 1.86))
		_part(_root, MeshKit.tube(rib, [0.17, 0.17, 0.17, 0.17, 0.17, 0.17, 0.17, 0.17, 0.17, 0.17, 0.17], 7, Vector3.RIGHT), _trim, Vector3.ZERO)
		for sz: float in [-1.0, 1.0]:
			_part(_root, MeshKit.column([[-4.5, 0.26, 0.26], [-4.2, 0.18, 0.18], [-2.55, 0.17, 0.17]], 9), _trim, Vector3(x, 0, -55.5 + sz * 1.86))
		if k % 3 == 1:
			# (the last one hangs before the end of the tunnel, not in the doorway under its lintel)
			_torch(Vector3(x - 1.8 if k < 7 else x + 1.8, -2.5, -53.75 if k == 4 else -57.25))
		if k % 2 == 0:
			_ash_heap(Vector3(x + 0.9, -4.5, -55.5 + (1.3 if k % 4 == 0 else -1.3)), 0.7 + 0.1 * (k % 3))
	begin_section(-4.5)
	_own_stone(Color(0.50, 0.49, 0.54), Color(0.36, 0.35, 0.43), Color(0.56, 0.53, 0.55))
	var tall := 9.0
	chamber(-71, -43, -46, -73, {"e": [-55.5], "s": [-49.5]})
	_adorn(-71, -43, -46, -73, {"e": [-55.5], "s": [-49.5], "n": []}, false, tall)
	_cut_corners(-71, -43, -46, -73, 5.0, ["sw", "nw", "ne"], 0.0, 13.45, tall - 1.2)
	for q: Vector3 in [Vector3(-70.4, 3.0, -59.5), Vector3(-43.6, 3.0, -50.2), Vector3(-43.6, 3.0, -64.0), Vector3(-59.6, 3.0, -46.6), Vector3(-57.0, 3.0, -72.4)]:
		_torch(q)
	_arch(Vector3(-42.5, 0, -55.5), false, [-0.66])
	_arch(Vector3(-49.5, 0, -45.5), true, [-0.66])
	_door_under = door_at(Vector3(-49.5, 0, -45.5), true, true)
	for p: Vector3 in [Vector3(-64.0, 0, -52.4), Vector3(-64.0, 0, -66.6), Vector3(-50.0, 0, -66.6)]:
		_great_pillar(p, tall)
	_stump(Vector3(-50.6, 0, -51.4), 1.9, 2.0, 0)
	# the broken seal: a ring of iron in the floor, burst outward
	var seal := Vector3(-57.0, 0, -59.5)
	var iron := Mats.toon(Color(0.16, 0.14, 0.15), {"outline": 0.008, "spec": 0.6})
	for e: Array in [[5.0, 0.06, 0.26], [3.4, 0.05, 0.14]]:
		_part(_root, MeshKit.ring(float(e[0]), float(e[0]), Vector2(float(e[1]), float(e[2])), 52), iron, seal + Vector3(0, 0.03, 0))
	for k in 8:
		var a: float = TAU * k / 8.0
		var o := Vector3(cos(a), 0, sin(a))
		if k == 2 or k == 3:
			continue                     # (these bars are the ones that went)
		_part(_root, MeshKit.tube(PackedVector3Array([seal + o * 3.4 + Vector3(0, 0.03, 0), seal + o * 5.0 + Vector3(0, 0.03, 0)]), [0.07, 0.07], 6), iron, Vector3.ZERO)
	for k in 15:
		var a: float = TAU * k / 15.0 + 0.3
		var far: float = 6.0 + 1.7 * absf(sin(k * 2.1))
		_part(_root, MeshKit.blob(k + 40, 0.3, 1.5, 0.4), iron, seal + Vector3(cos(a) * far, 0.05, sin(a) * far), Vector3(0.35, 0.12, 0.22) * (0.7 + 0.5 * absf(sin(k * 1.3)))).rotation.y = a
	_part(_root, _ball, Mats.toon(Color(0.42, 0.42, 0.45), {"outline": 0.0}), seal + Vector3(0, 0.02, 0), Vector3(3.3, 0.03, 3.3))
	_tablet(Vector3(-57.0, 0, -48.4), 0.0, "Read the tablet", "THE UNDERCROFT\n\nThe ash from the great fire was swept down here and locked in.\n\nThe iron seal in the floor is broken. It was broken from the inside, and all of the ash is gone.")
	fight_pots("undercroft", [Vector3(-69.8, 0, -53.0), Vector3(-44.2, 0, -48.0), Vector3(-69.8, 0, -66.6), Vector3(-44.2, 0, -65.6), Vector3(-44.4, 0, -66.5)], _how("undercroft"))
	for c: Vector3 in [Vector3(-61.0, 0, -56.0), Vector3(-53.2, 0, -56.4), Vector3(-61.4, 0, -63.4), Vector3(-52.8, 0, -63.0)]:
		_chain(c + Vector3(0, 12.6, 0), 8.6 + fmod(absf(c.x + c.z), 1.0) * 1.4)
	for q: Vector3 in [Vector3(-57.0, 3.4, -59.5), Vector3(-66.0, 3.0, -59.5), Vector3(-48.6, 3.0, -58.5)]:
		_glow(q, Color(0.55, 0.65, 1.0), 2.6 if q.x == -57.0 else 1.6, 15.0 if q.x == -57.0 else 10.0)
	for a: Array in [[-68.6, -70.0, 2.4], [-44.8, -61.6, 1.3], [-57.6, -71.6, 1.6], [-69.4, -60.0, 1.5], [-66.8, -48.8, 1.9], [-48.0, -70.6, 1.5], [-46.4, -69.4, 1.0], [-61.4, -47.2, 1.0]]:
		_ash_heap(Vector3(float(a[0]), 0, float(a[1])), float(a[2]))
	for p: Vector3 in [Vector3(-66.5, 0.1, -56.5), Vector3(-47.5, 0.1, -62.0)]:
		var s := Sunstone.new()
		s.value = 5
		s.position = p
		_root.add_child(s)
	_root = self
	_own_stone()
	_revives.append([_rect(-71, -43, -46, -73), Vector3(-9.5, -4.2, -55.5), -99.0, -2.0])
	_revives.append([_rect(-43, -13, -53, -58), Vector3(-9.5, -4.2, -55.5), -99.0, -2.0])
	var floor_: Rect2 = _rect(-71, -45.5, -46, -73)
	_add_fight("undercroft", floor_, [_door_bed], func() -> Array:
		GameState.show_message("Flick: \"I don't like it down here. It's so cold. And I don't think we're alone.\"")
		_under_moth = false
		var all: Array = wake("undercroft")
		# (the moth is there, hanging still under the vault, and keeps out of it until the first has fallen: see _process)
		if is_instance_valid(_under_moth_foe):
			all.erase(_under_moth_foe)
			FoeKit.hold(_under_moth_foe, true)
		return all,
	func() -> void:
		Reveal.show(self, _door_under.global_position, func() -> void: _move_door(_door_under, true))
		GameState.set_objective("See where the stairs go"),
	func() -> Array:
		# one of them comes at once, with company; the other sees how that goes
		# (with three hearts, one thing at a time)
		_under_first = _kiln(_spot(floor_, -0.05, 0.1, -4.4), _ring_in(floor_))
		var first: Array = [_under_first, _foe("cinderling", _spot(floor_, -0.2, -0.45, -4.2))]
		var second: EliteKiln = _kiln(_spot(floor_, -0.45, 0.45, -4.4), _ring_in(floor_))
		second.hold_back([_under_first, _under_first])        # (it gets up when one or none of these is left: so, when that one falls)
		_under_moth_foe = _foe("moth", _spot(floor_, 0.1, 0.0, -1.1))
		return first + [second, _under_moth_foe])


# ------------------------------------------------------------------ 11. the stair of ash (lower level up to the balcony)

func _build_stair() -> void:
	# (its foot is a landing that runs along the undercroft's south wall, to the door in that)
	_block(Vector3(1, 14.5, 19.0), Vector3(-47.5, 1.75, -31.0), _stone_dark)
	_block(Vector3(1, 14.5, 6.0), Vector3(-52.5, 1.75, -43.0), _stone_dark)
	_block(Vector3(6.0, 14.5, 1), Vector3(-50.0, 1.75, -40.5), _stone_dark)
	_wall(-53.0, -42.0, -45.5, true, 1.4, 9.0)
	_block(Vector3(6, 14.5, 1), Vector3(-45, 1.75, -22.0), _stone_dark)
	_wall(-26.5, -22.5, -42.5, false, -5.5, 3.0)
	_wall(-26.5, -22.5, -42.5, false, 5.2, 9.0)
	_wall(-46.0, -26.5, -42.5, false, -5.5, 9.0)
	_floor(-47, -43, -26.5, -45, -4.5, 1.0, _stone_dark)
	_floor(-52, -47, -41, -45, -4.5, 1.0, _stone_dark)
	_floor(-47, -43, -22.5, -26.5, 3.0, 8.0)
	_ramp(Vector3(-45, -4.5, -41.2), Vector3(-45, 3.0, -26.5), 4.0)
	# treads and an ash-grey runner on the slope, so it reads as a stair and not as a wall
	var foot := Vector3(-45.0, -4.5, -41.2)
	var head := Vector3(-45.0, 3.0, -26.5)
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
	_carpet(Vector3(-47.5, -4.5, -43.0), Vector3(8.4, 0.04, 1.5))
	_block(Vector3(12, 0.4, 24.5), Vector3(-47.6, 9.2, -33.75), Mats.toon(Color(0.13, 0.08, 0.07), {"outline": 0.0, "rim": 0.0}), false)
	_torch(Vector3(-46.4, -1.5, -43.0))
	_torch(Vector3(-46.4, 2.0, -35.0))
	_torch(Vector3(-46.4, 5.8, -24.5))
	_torch(Vector3(-43.6, 0.5, -38.0))
	_revives.append([_rect(-52, -43, -22.5, -45), Vector3(-45.0, -4.2, -43.0)])
	# small key 3, at the head of the stair: in front of her all the way up
	_block(Vector3(1.7, 0.1, 1.3), Vector3(-45.0, 3.05, -23.2), _stone_dark, false)
	_block(Vector3(1.9, 0.07, 1.5), Vector3(-45.0, 3.035, -23.2), _gold, false)
	_key3 = key_chest(Vector3(-45.0, 3.1, -23.2), PI, false, "k3")
	_key3.opened.connect(func() -> void: GameState.set_objective("Find the door that this key opens"))
	_triggers.append([_rect(-47, -43, -22.5, -30), func() -> void:
		GameState.show_message("Flick: \"I know this place! We saw this doorway from below, in the hall with the cinders.\""), false])


# ------------------------------------------------------------------ 8. the gallery of ages (second hub)

func _build_gallery() -> void:
	banner_color = Color(0.46, 0.14, 0.42)
	var tall := 9.0
	chamber(-12, 12, -76, -100, {"w": [-88.0], "e": [-88.0], "n": [0.0]}, ["s"])
	_adorn(-12, 12, -76, -100, {"w": [-88.0], "e": [-88.0], "n": [0.0], "s": [0.0]}, false, tall)
	for z: float in [-78.4, -83.6, -92.4, -97.6]:
		_torch(Vector3(-11.4, 3.2, z))
		_torch(Vector3(11.4, 3.2, z))
	_crown_light(Vector3(0, 12.6, -82.0), 6.4, 1.5, 15.0, 2.6)
	_crown_light(Vector3(0, 12.6, -94.0), 6.4, 1.5, 15.0, 2.6)
	_arch(Vector3(-12.5, 0, -88), false)
	_arch(Vector3(12.5, 0, -88), false)
	_arch(Vector3(0, 0, -100.5), true)
	_revives.append([_rect(-12, 12, -76, -100), Vector3(0, 0.3, -78)])
	_lock3 = locked_door(Vector3(-12.5, 0, -88), false, false, "l3")
	_boss_door = locked_door(Vector3(0, 0, -100.5), true, true, "bd")
	for z: float in [-79.6, -84.0, -92.0, -96.4]:
		_great_pillar(Vector3(-6.2, 0, z), tall)
		_great_pillar(Vector3(6.2, 0, z), tall)
	_carpet(Vector3(0, 0, -88.0), Vector3(3.0, 0.04, 23.0))
	mural(Vector3(9.5, 2.1, -99.85), 0.0, MURAL_AGES, Color(0.85, 0.45, 0.10), true)
	_stone_bird(Vector3(-3.6, 0, -98.6), 0.0, 3.6)
	_stone_bird(Vector3(3.6, 0, -98.6), 0.0, 3.6)
	pots([Vector3(-10.6, 0, -77.4), Vector3(10.6, 0, -77.4), Vector3(-10.6, 0, -98.6), Vector3(-9.8, 0, -98.9), Vector3(11.0, 0, -94.6)])
	_lurk(_rect(-12, 12, -77.5, -100), [["cinderling", Vector3(-8.6, 0.3, -96)], ["cinderling", Vector3(8.6, 0.3, -94)], ["moth", Vector3(0, 3.6, -92)]], func() -> void:
		GameState.show_message("Flick: \"That big door has a lock shaped like a feather! I've never seen a key like that.\""))


# ------------------------------------------------------------------ 9. the flue (timed gate, key 3)

func _build_flue() -> void:
	banner_color = Color(0.20, 0.30, 0.42)
	var tall := 8.0
	chamber(13, 41, -80, -96, {}, ["w"], false)
	_adorn(13, 41, -80, -96, {"w": [-88.0], "n": [32.5, 38.5], "s": [32.5]}, true, tall)
	_floor(13, 29, -80, -96, 0.0, 1.0)
	_floor(36, 41, -80, -96, 0.0, 1.0)
	_grid_floor()
	for z: float in [-82.0, -94.0]:
		_torch(Vector3(40.4, 3.0, z))
	_crown_light(Vector3(21.0, 11.8, -88.0), 5.6, 1.5, 14.0, 2.6)
	_border(13, 29, -80, -96, 1.6)
	# spare gratings stood against the wall, and the winding gear that nobody has turned for a long time
	_winch(Vector3(17.0, 0, -94.4))
	_stump(Vector3(25.4, 0, -82.0), 1.2, 3.6, 0)
	_torch(Vector3(13.6, 3.0, -82.5))
	_torch(Vector3(13.6, 3.0, -93.5))
	zone(13, 29, -80, -96, Vector3(15.0, 0.3, -88.0))
	zone(36, 41, -80, -96, Vector3(38.5, 0.3, -84.0))
	_revives.append([_rect(13, 41, -80, -96), Vector3(9.5, 0.3, -88)])
	_crystal = CrystalSwitch.new()
	_crystal.position = Vector3(24.6, 0, -94.2)
	_root.add_child(_crystal)
	_crystal.struck.connect(_on_crystal)
	_tablet(Vector3(14.0, 0, -84.5), PI / 2.0, "Read the plaque", "THE FLUE\n\nThe fire under the Broken Span breathes through here.")
	# the far ledge: a gated alcove behind bars, and a statue to carry her back
	_wall(36.0, 36.5, -90.0, true, 0.0, tall)
	_wall(40.5, 41.0, -90.0, true, 0.0, tall)
	_wall(36.5, 40.5, -90.0, true, 3.6, tall)
	_gate = door_at(Vector3(38.5, 0, -90.0), true, true)
	_grate(Vector3(36.15, 1.8, -93.25), Vector3(0.2, 3.6, 5.5))
	# the damper chain
	var iron := Mats.toon(Color(0.16, 0.14, 0.15), {"outline": 0.008, "spec": 0.6})
	_part(_root, MeshKit.round_box(Vector3(1.6, 2.2, 0.2), 0.05), iron, Vector3(38.5, 3.6, -95.85))
	# the chain runs down out of a slot over the plate and ends in a ring at the height of her raised hands;
	# hauled, it comes down as one piece (_haul)
	_damper_chain = Node3D.new()
	_damper_chain.position = Vector3(38.5, 0, -95.42)
	_root.add_child(_damper_chain)
	var link: ArrayMesh = MeshKit.ring(0.055, 0.085, Vector2(0.017, 0.017), 10)
	for k in 34:
		_part(_damper_chain, link, iron, Vector3(0, 2.32 + k * 0.125, 0)).rotation = Vector3(PI / 2.0, 0, 0) if k % 2 == 0 else Vector3(PI / 2.0, PI / 2.0, 0)
	_part(_damper_chain, MeshKit.ring(0.17, 0.17, Vector2(0.032, 0.032), 20), _gold, Vector3(0, 2.06, 0)).rotation.x = PI / 2.0
	_block(Vector3(0.7, 0.5, 0.5), Vector3(38.5, 5.55, -95.6), _trim, false)
	_part(_root, MeshKit.gem(6, 0.5, 0.9, 0.9, 0.08), _pip_on, Vector3(38.5, 4.0, -95.7), Vector3(0.5, 0.5, 0.2))
	_damper = Interactable.new("Haul down the damper chain", 2.4, _pull_damper)
	_damper.position = Vector3(38.5, 1.2, -95.0)
	_damper.name = "Damper"
	_root.add_child(_damper)
	_part(_root, MeshKit.column([[7.4, 4.4, 4.4], [7.7, 4.2, 4.2], [9.6, 1.6, 1.6], [12.4, 1.4, 1.4]], 4), iron, Vector3(32.5, 0, -88.0)).rotation.y = PI / 4.0
	_part(_root, MeshKit.ring(4.25, 4.25, Vector2(0.14, 0.14), 4), _gold, Vector3(32.5, 7.55, -88.0)).rotation.y = PI / 4.0
	for px: float in [30.2, 31.6, 33.4, 34.8]:
		for pz: float in [-80.35, -95.65]:
			_part(_root, MeshKit.column([[-7.0, 0.28, 0.28], [11.0, 0.28, 0.28]], 10), iron, Vector3(px, 0, pz))
			for py: float in [-1.0, 2.2, 5.0]:
				_part(_root, MeshKit.ring(0.34, 0.34, Vector2(0.06, 0.08), 12), _gold, Vector3(px, py, pz))
	pots([Vector3(14.4, 0, -81.2), Vector3(37.0, 0, -81.2), Vector3(40.2, 0, -95.2), Vector3(36.9, 0, -95.2)])
	# the moth nests on the near side: it is met on solid ground, not in the middle of the timed glide
	_lurk(_rect(13, 29, -80, -96), [["moth", Vector3(21.0, 3.4, -88.6)]])


## A windlass on two posts, its chain gone up into the wall. (Solid.)
func _winch(pos: Vector3) -> void:
	var iron := Mats.toon(Color(0.20, 0.17, 0.18), {"outline": 0.012, "spec": 0.6, "grain": 0.3})
	var wood := Mats.toon(Color(0.34, 0.21, 0.13), {"outline": 0.012, "grain": 0.35, "grain_scale": 7.0})
	var b := StaticBody3D.new()
	b.position = pos
	_root.add_child(b)
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(2.7, 1.8, 1.0)
	cs.shape = sh
	cs.position.y = 0.9
	b.add_child(cs)
	for sx: float in [-1.0, 1.0]:
		_part(b, MeshKit.round_box(Vector3(0.26, 1.75, 0.34), 0.05, 0.03), wood, Vector3(sx * 1.1, 0.87, 0))
		_part(b, MeshKit.round_box(Vector3(0.34, 0.20, 1.10), 0.05, 0.03), wood, Vector3(sx * 1.1, 0.10, 0))
		_part(b, MeshKit.ring(0.46, 0.46, Vector2(0.05, 0.05), 20, 6), iron, Vector3(sx * 0.90, 1.30, 0)).rotation.z = PI * 0.5
	_part(b, MeshKit.column([[-1.35, 0.07, 0.07], [-0.86, 0.07, 0.07], [-0.85, 0.27, 0.27], [0.85, 0.27, 0.27], [0.86, 0.07, 0.07], [1.35, 0.07, 0.07]], 14), wood, Vector3(0, 1.30, 0)).rotation.z = PI * 0.5
	for k in 9:
		_part(b, MeshKit.ring(0.30, 0.30, Vector2(0.035, 0.05), 18, 5), iron, Vector3(-0.60 + k * 0.15, 1.30, 0)).rotation.z = PI * 0.5
	_part(b, MeshKit.tube(PackedVector3Array([Vector3(0.2, 1.52, -0.22), Vector3(0.2, 4.2, -1.35)]), [0.04, 0.04], 6), iron, Vector3.ZERO)
	_part(b, MeshKit.tube(PackedVector3Array([Vector3(1.32, 1.30, 0), Vector3(1.42, 1.30, 0), Vector3(1.42, 0.86, 0.12), Vector3(1.72, 0.84, 0.12)]), [0.05, 0.05, 0.045, 0.05], 7), iron, Vector3.ZERO)


const ROWS: Array[float] = [30.3, 32.5, 34.7]      # where the flue breathes out (x)
const BREATH := 3.3                                # seconds from one breath to the next
const BLAZE := 1.35                                # ...of which it burns this long

var _jets: Array = []                              # [the fires of a row, its light]
var _breath_t := 0.0


## An iron grating over the flue, and three rows of slots in it that the great fire breathes out of.
func _grid_floor() -> void:
	var iron := Mats.toon(Color(0.19, 0.16, 0.17), {"outline": 0.008, "spec": 0.6, "grain": 0.35, "grain_scale": 5.0})
	_block(Vector3(7.0, 1.0, 16.0), Vector3(32.5, -0.56, -88.0), Mats.toon(Color(0.12, 0.08, 0.08), {"outline": 0.0, "rim": 0.0}))
	_block(Vector3(7.0, 0.06, 16.0), Vector3(32.5, -0.05, -88.0), _lava, false)
	for k in 25:
		_block(Vector3(6.96, 0.09, 0.30), Vector3(32.5, -0.035, -80.35 - k * 0.6375), iron, false)
	for x: float in [29.1, 31.4, 33.6, 35.9]:
		_block(Vector3(0.62, 0.10, 15.9), Vector3(x, -0.02, -88.0), iron, false)
	for x: float in ROWS:
		var fires: Array = []
		for sx: float in [-0.42, 0.42]:
			_block(Vector3(0.12, 0.12, 15.9), Vector3(x + sx, 0.0, -88.0), _gold, false)
		for k in 11:
			var f: Node3D = _flames(_root, 1.0)
			f.position = Vector3(x, -0.05, -81.0 - 1.4 * k)
			f.scale = Vector3.ONE * 0.12
			fires.append(f)
		var l := _glow(Vector3(x, 1.4, -88.0), Color(1.0, 0.5, 0.18), 0.6, 9.0)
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
		if _span_hot and t < delta and absf(ember.global_position.x - 32.5) < 20.0 and ember.global_position.z < -79.0 and ember.global_position.z > -97.0 and ember.global_position.x > 12.0:
			Sfx.play("flame", -9.0, 0.7)
		var p: Vector3 = ember.global_position
		if h > 0.55 and absf(p.x - ROWS[i]) < 0.62 and p.y < 2.3 and p.y > -0.5 and p.z < -80.0 and p.z > -96.0:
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
	GameState.show_message("Flick: \"That was the fire under the bridge! It's out now.\"")
	GameState.set_objective("The big fire is out. See what has changed")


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
	tw.tween_property(ember, "global_position", Vector3(38.5, ember.global_position.y, -95.12), 0.25)
	tw.parallel().tween_property(ember, "rotation:y", ember.rotation.y + angle_difference(ember.rotation.y, PI), 0.25)
	await tw.finished
	ember.model.play("haul")
	var eye := Camera3D.new()
	eye.fov = 52.0
	add_child(eye)
	eye.look_at_from_position(Vector3(36.95, 1.7, -92.2), Vector3(38.5, 1.75, -95.3))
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
	eye.look_at_from_position(Vector3(5.2, 1.3, -55.9), Vector3(-12.5, -3.3, -55.5))
	await get_tree().create_timer(0.35).timeout
	Sfx.play("unlock", -5.0)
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
		if at.x > 35.5 and at.z < -88.6:
			_gate_t = 0.3
		else:
			_gate_open = false
			_move_door(_gate, false)


# ------------------------------------------------------------------ 12. the pyre crown (boss)

func _build_crown() -> void:
	banner_color = Color(0.86, 0.50, 0.08)
	SentinelBody.new().free()          # (carved while the place is being built, so that nothing stutters when it wakes)
	var tall := 12.0
	var mid := Vector3(0, 0, -120.0)
	chamber(-19, 19, -101, -139, {"n": [0.0]}, ["s"])
	# (the gallery, whose wall this is on the south, is not as wide)
	_wall(-20.0, -12.95, -100.5, true, 0.0, H)
	_wall(12.95, 20.0, -100.5, true, 0.0, H)
	_adorn(-19, 19, -101, -139, {"n": [0.0], "s": [0.0]}, false, tall)
	_cut_corners(-19, 19, -101, -139, 10.0, ["sw", "se", "nw", "ne"], 0.0, 18.15, tall - 1.2)
	_arch(Vector3(0, 0, -139.5), true)
	_revives.append([_rect(-19, 19, -101, -139), Vector3(0, 0.3, -97.0)])
	_door_vault = door_at(Vector3(0, 0, -139.5), true, true)
	for c: Vector3 in [Vector3(-11.4, 0, -108.6), Vector3(11.4, 0, -108.6), Vector3(-11.4, 0, -131.4), Vector3(11.4, 0, -131.4)]:
		_fire_bowl(c)
	_sigil(Vector3(-4.6, 4.6, -138.9))
	_sigil(Vector3(4.6, 4.6, -138.9))
	for z: float in [-112.0, -120.0, -128.0]:
		_torch(Vector3(-18.4, 3.4, z))
		_torch(Vector3(18.4, 3.4, z))
	# four great fires on wheels over it, and its floor: a sun, with the ring it has always walked round
	for q: Vector3 in [Vector3(-8.0, 0, -112.0), Vector3(8.0, 0, -112.0), Vector3(-8.0, 0, -128.0), Vector3(8.0, 0, -128.0)]:
		_crown_light(q + Vector3(0, 17.4, 0), 8.8, 2.0, 20.0, 2.6)
	_round_floor(mid, 7.0, 16)
	var inlay := Mats.toon(Color(1.0, 0.72, 0.2), {"spec": 0.8, "emission": Color(0.25, 0.12, 0.0), "outline": 0.0})
	_part(_root, MeshKit.ring(13.0, 13.0, Vector2(0.012, 0.60), 72, 6), _stone_dark, mid + Vector3(0, 0.012, 0))
	for r: float in [12.35, 13.65]:
		_part(_root, MeshKit.ring(r, r, Vector2(0.02, 0.10), 72, 6), inlay, mid + Vector3(0, 0.02, 0))
	for k in 16:
		var a: float = TAU * (k + 0.5) / 16.0
		var o := Vector3(cos(a), 0, sin(a))
		_part(_root, MeshKit.tube(PackedVector3Array([mid + o * 7.4 + Vector3(0, 0.02, 0), mid + o * 9.0 + Vector3(0, 0.02, 0), mid + o * 11.8 + Vector3(0, 0.02, 0)]), [Vector2(0.015, 0.03), Vector2(0.015, 0.30), Vector2(0.015, 0.02)], 6, Vector3.UP), inlay if k % 2 == 0 else _stone_dark, Vector3.ZERO)
	# those who stood here before it: stone birds in the side walls, looking on
	for sx: float in [-1.0, 1.0]:
		for z: float in [-117.6, -122.4]:
			_bird_recess(Vector3(sx * 18.98, 0, z), -sx * PI * 0.5)
	fight_pots("crown", [Vector3(-17.9, 0, -112.4), Vector3(17.9, 0, -112.4), Vector3(-17.9, 0, -127.6), Vector3(17.9, 0, -127.6), Vector3(-17.9, 0, -120.0), Vector3(17.9, 0, -120.0)], _how("crown"))
	_add_fight("crown", _rect(-19, 19, -104.5, -139), [_boss_door], func() -> Array:
		wake("crown")
		_sentinel_shed = false
		GameState.show_message("The big door slams shut. At the other end of the hall, a stone pillar turns to look at you.\n\n%s. It has guarded this room for as long as anyone can remember." % BOSS)
		GameState.show_message("Flick: \"It's so big! And there's fire coming out of the floor! Look out, Ember!\"")
		return [_sentinel],
	_on_boss_down, func() -> Array:
		# it stands at the far end of its hall, a pillar among pillars, until she walks in
		_sentinel = SanctumSentinel.new()
		_sentinel.position = Vector3(0, 0.1, -124.0)
		_root.add_child(_sentinel)
		return [_sentinel])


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
	chamber(-8, 8, -140, -156, {}, ["s"])
	_adorn(-8, 8, -140, -156, {"n": [0.0], "bare": [-148.0]}, false, 7.0)
	_lights(-8, 8, -140, -156)
	_revives.append([_rect(-8, 8, -140, -156), Vector3(0.0, 0.3, -142.0)])
	_block(Vector3(5, 0.4, 5), Vector3(0.0, 0.2, -149.5), _stone_dark)
	var hoard := Chest.new("sanctum_hoard", "This is the chest from the painting. Inside is a red scarf that smells of smoke. It is just your size.\n\nThere is something heavy under the scarf.")
	hoard.position = Vector3(0.0, 0.4, -149.5)
	_root.add_child(hoard)
	Medal.catch_up()
	hoard.opened.connect(func() -> void: Medal.give("sanctum", self))
	_sigil(Vector3(0.0, 3.8, -155.9))
	_carpet(Vector3(0.0, 0, -143.6), Vector3(2.6, 0.04, 6.6))
	var m_coin := Mats.toon(Color(1.0, 0.78, 0.22), {"spec": 0.9, "emission": Color(0.35, 0.2, 0.0), "outline": 0.008})
	for hp: Array in [[-6.0, -153.8, 1.7], [6.0, -153.9, 1.5], [-6.4, -150.6, 0.9], [4.2, -154.6, 1.0], [-3.8, -154.8, 0.8], [6.6, -151.2, 0.7]]:
		var at := Vector3(float(hp[0]), 0, float(hp[1]))
		var sc: float = hp[2]
		_part(_root, MeshKit.blob(int(sc * 50.0), 0.22, 2.4, 0.3), m_coin, at, Vector3(sc, sc * 0.45, sc))
		for k in 4:
			var g := Mats.toon([Color(1.0, 0.3, 0.1), Color(0.55, 0.85, 1.0), Color(1.0, 0.95, 0.7), Color(0.9, 0.2, 0.5)][k], {"emission": Color(0.5, 0.3, 0.2), "spec": 1.0, "outline": 0.006})
			_part(_root, MeshKit.gem(6, 0.5, 0.9, 0.9, 0.1), g, at + Vector3(cos(k * 1.7) * sc * 0.6, sc * 0.36, sin(k * 1.7) * sc * 0.6), Vector3.ONE * 0.2)
	mural(Vector3(7.85, 1.9, -148.0), -PI / 2.0, MURAL, Color(0.72, 0.10, 0.10))
	var out := Interactable.new("Step into the light", 2.6, func() -> void: get_tree().call_group("main", "goto", "hollow"))
	out.position = Vector3(-6.6, 1.0, -148.0)
	out.name = "VaultExit"
	_root.add_child(out)
	_block(Vector3(0.2, 3.6, 2.6), Vector3(-7.93, 1.8, -148.0), Mats.toon(Color(0.9, 0.75, 0.5), {"emission": Color(1.3, 1.0, 0.55), "outline": 0.0}), false)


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
	_ready_fights(p)
	for f: Dictionary in _fights:
		var state: int = f["state"]
		# (the way to the undercroft runs under the niche: a room is only entered on its own floor)
		if state == 0 and (f["rect"] as Rect2).has_point(at) and (p.y < -3.0) == (f["id"] == "undercroft"):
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
					spot.x = clampf(spot.x, 15.4, 37.4)        # never inside a wall: nothing is under the walls
					spot.z = clampf(spot.z, -65.6, -42.4)
					alive.append(_foe("cinderling", spot))
			if f["id"] == "undercroft" and not _under_moth and not alive.is_empty() and not FoeKit.on_its_feet(_under_first):
				_under_moth = true
				if FoeKit.on_its_feet(_under_moth_foe):
					FoeKit.hold(_under_moth_foe, false)
					alive.append(_under_moth_foe)
				else:
					alive.append(_foe("moth", _spot(f["rect"], 0.1, 0.0, -1.1)))
			if f["id"] == "crown" and not _sentinel_shed and is_instance_valid(_sentinel) and _sentinel.hp > 0 and _sentinel.hp * 2 <= SanctumSentinel.HP:
				# hurt past half, it calls two cinders out of the pyre bowls behind it
				_sentinel_shed = true
				for sx: float in [-9.8, 9.8]:
					var out_of: Vector3 = Vector3(sx, 0.4, -130.0 if p.z > -120.0 else -110.0)
					alive.append(_foe("cinderling", out_of))
					FoeKit.puff_in(self, out_of + Vector3(0, 0.6, 0), Color(1.0, 0.5, 0.15), 22, 2.6, 0.24)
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
	if not _balcony_seen and p.y > 2.6 and p.x < -38.0 and p.x > -41.0 and p.z < -22.0 and p.z > -27.0 and ember.is_on_floor():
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
	k.notice = ring * 2.0
	k.leash = ring * 2.0
	_root.add_child(k)
	if first:
		k.woke.connect(func() -> void:
			if _kiln_told:
				GameState.toast("Hold {block} to keep the shield up")
			else:
				_kiln_told = true
				GameState.show_message("One of the urns stands up!\n\nIt is a KILNGUARD, a guard made of hard clay. Your sword cannot cut it.")
				GameState.show_message("Flick: \"Your sword just bounces off! It's like hitting a pot with the lid on.\"\n\n(Hold {block} to keep the shield up. To turn it, let go and hold it again.)"))
	return k
