class_name Sanctum
extends Dungeon
## The Sanctum - the first dungeon, and the house of the phoenix's life-cycle. Fifteen rooms on
## two levels (the upper floor at y = 0, the undercroft at y = -4.5):
##
##                          [15 Vault of Returning]   mural, hoard, way out
##                                    |
##                          [14 The Pyre Crown]       BOSS: the Pyre Sentinel
##                                    | boss door
##    [13 Tally Vault]=L3=[ 8 Gallery of Ages ]==[ 9 The Flue ]   timed gate, the DAMPER
##      riddle 3, boss key            |                              (cools the fire under the Span)
##    [ 7b Ember Niche]---[ 7 The Broken Span ]<--[ 6 Brute's Roost ]  MINI-BOSS, the Phoenix Plume
##      ember shard          | pit bed (lower)           | L2
##  [11 Stair]--[10 Undercroft]                          |
##    | up to a balcony                                  |
##    [ 3 Hall of Cinders]--[ 2 Hall of the Cycle ]=L1=[ 5 Three Birds ]  riddle 2, small key 2
##      key 1; key 3 on a perch   riddle 1 (hub)
##    [ 4 Potter's Cellar]  [ 1 Threshold ]
##
## North is -Z. Launch ledges stand at +1, the Cinders balcony at +3, the nest island at -1.5.

const RIDDLE := "THE HALL OF THE CYCLE\n\nBorn of what remains when fire dies,\nI sleep in a shell beneath the skies.\nOn golden wings I greet the sun,\nthen burn - and end where I'd begun.\n\nWake the four braziers in the order of my life."
const ORDER: Array[String] = ["ash", "egg", "wing", "flame"]
const BIRDS := "THE THREE WHO KEEP THE KEY\n\nDawn, Noon and Dusk each keep an urn. In one urn sleeps a key. In the others sleep cinders, and cinders bite.\n\nHear all three before you reach.\nOnly one of these birds tells the truth."
const SAYS := {
	"dawn": "The bird of DAWN is carved with its beak wide open, mid-boast:\n\n\"The key sleeps in MY urn.\"",
	"noon": "The bird of NOON looks straight ahead and says, very carefully:\n\n\"The key does not sleep in my urn.\"",
	"dusk": "The bird of DUSK has one eye on its neighbour:\n\n\"The key does not sleep in Dawn's urn.\"",
}
const KEY_URN := "noon"
const TALLY_TEXT := "THE TALLY OF RETURNS\n\nI have burned more times than I can count, so I taught the stone to count for me.\n\nLet FLAME show a mark for every brazier in the Hall of the Cycle.\nLet WING show a mark for every bird that lied to you.\nLet EGG show a mark for every egg in the nest across the gap.\n\nThen pull the chain. The house remembers those who guess."
const TALLY := {"flame": 4, "wing": 2, "egg": 3}
const MURAL := "A mural, older than the stone it is painted on. A girl with hair like a brushfire stands exactly where you are standing, one hand on this same chest.\n\nThe paint has been restored many times. The girl has not changed."
const MURAL_AGES := "A long mural, repainted by many hands. The same red-haired girl walks into a fire with her eyes open. In the next panel a small bird climbs out of the ash.\n\nBut not all of the ash. Where the rest of it fell the painter has left a tall grey shape with no face, and has not dared give it a name."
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
var _key3: Chest
var _boss_chest: Chest
var _plume_chest: Chest
var _shard_chest: Chest
var _chest: Interactable        # the plume chest's handle
var _trial_state: int = 0       # Hall of Cinders: 0 waiting, 1 fighting, 2 cleared
var _foes: Array = []           # whoever is alive in the sealed room she is fighting in
var _fights: Array = []         # sealed rooms: {id, rect, seal, spawn, win, state, foes}
var _triggers: Array = []       # [Rect2, Callable, fired]
var _revives: Array = []        # [Rect2, Vector3] - where she rises if she falls in battle there
var _revive := SPAWN
var _urns: Dictionary = {}      # id -> Interactable
var _urn_done := false
var _wheels: Dictionary = {}    # id -> {n, pips, inter}
var _tally_done := false
var _tally_misses := 0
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
var _pip_on: ShaderMaterial
var _pip_off: ShaderMaterial
var _lava: ShaderMaterial
var _door_bed: StaticBody3D
var _door_under: StaticBody3D
var _span_hot := true
var _span_lava: Node3D
var _span_glow: OmniLight3D
var _span_pit: Rect2
var _damper: Interactable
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
	_lava = Mats.toon(Color(1.0, 0.35, 0.05), {"emission": Color(2.2, 0.6, 0.08), "outline": 0.0, "rim": 0.0})

	_build_threshold()
	_build_hub()
	_build_cinders()
	_build_cellar()
	_build_birds()
	_build_roost()
	_build_span()
	_build_niche()
	_build_undercroft()
	_build_stair()
	_build_gallery()
	_build_flue()
	_build_tally()
	_build_crown()
	_build_vault()


func _ready() -> void:
	super()
	if not GameState.has_item("phoenix_plume"):
		GameState.set_objective("Solve the riddles of the Sanctum")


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
	if done("tally"):
		_tally_done = true
		for id: String in _wheels:
			_wheels[id]["n"] = int(TALLY[id])
			_show_wheel(id)
			(_wheels[id]["inter"] as Interactable).enabled = false
		_reveal(_boss_chest, true)
	if done("damper"):
		_damper.enabled = false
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
	_tablet(Vector3(3.6, 0, -6.5), -0.5, "Read the plaque", "THE SANCTUM OF RETURNING\n\nAsh, egg, wing, flame, and ash again. Whoever reads this has read it before.\n\nThree riddles keep this house. The first asks how a phoenix lives. The second asks who is lying. The third asks whether you were paying attention.")
	pots([Vector3(-4.6, 0, -8.4), Vector3(-3.8, 0, -8.8), Vector3(4.8, 0, -1.0), Vector3(-4.8, 0, 0.6)])
	_triggers.append([_rect(-6, 6, -2, -10), func() -> void:
		GameState.show_message("Flick: \"Warm in here. It's always warm in here. I mean - I'd IMAGINE it's always warm. Mind the riddles, Ember. This whole house is made of riddles.\""), false])


# ------------------------------------------------------------------ 2. the hall of the cycle (hub, riddle 1)

func _build_hub() -> void:
	banner_color = Color(0.80, 0.16, 0.05)
	chamber(-10, 10, -11, -31, {"s": [0.0], "n": [0.0], "w": [-21.0], "e": [-21.0]})
	_adorn(-10, 10, -11, -31, {"w": [-21.0], "e": [-21.0]})
	_lights(-10, 10, -11, -31)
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
	pots([Vector3(8.6, 0, -12.4), Vector3(-8.6, 0, -12.4), Vector3(8.6, 0, -29.6), Vector3(-8.4, 0, -29.4), Vector3(-7.8, 0, -29.8)])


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


## The four signs of the cycle (ash, egg, wing, flame), carved small enough to sit on a plinth.
func _emblem(on: Node3D, id: String, top: Vector3) -> void:
	match id:
		"ash":
			var m_ash := Mats.toon(Color(0.55, 0.53, 0.52), {"outline": 0.01})
			_part(on, _ball, m_ash, top + Vector3(0, 0.05, 0), Vector3(0.30, 0.12, 0.30))
			_part(on, _ball, m_ash, top + Vector3(0.05, 0.14, 0.02), Vector3(0.18, 0.09, 0.18))
			_part(on, _ball, Mats.toon(Color(0.3, 0.28, 0.28), {"outline": 0.0}), top + Vector3(-0.12, 0.08, 0.1), Vector3(0.08, 0.05, 0.08))
		"egg":
			_part(on, _ball, Mats.toon(Color(0.98, 0.92, 0.80), {"outline": 0.012, "spec": 0.5}), top + Vector3(0, 0.30, 0), Vector3(0.22, 0.30, 0.22))
			_part(on, MeshKit.ring(0.21, 0.21, Vector2(0.025, 0.012), 20), _gold, top + Vector3(0, 0.26, 0))
		"wing":
			var m_feather := Mats.flame(Color(0.95, 0.35, 0.05), Color(1.0, 0.85, 0.3), 1.2, 0.006)
			for k in 5:
				var a: float = (k - 2) * 0.38
				var tip := Vector3(sin(a) * 0.38, 0.55 - absf(a) * 0.18, 0)
				_part(on, MeshKit.tube(MeshKit.bezier(Vector3.ZERO, tip * 0.3, tip * 0.7, tip, 6), MeshKit.taper(7, Vector2(0.02, 0.01), Vector2(0.07, 0.012), 0.5), 6, Vector3.BACK), m_feather, top)
		"flame":
			_flames(on, 0.42).position = top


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
			GameState.show_message("The four flames burn as one. Stone grinds, and the door in the west wall sinks into the floor.")
			GameState.set_objective("Find the keys of the Sanctum")
	else:
		for k: String in _braziers:
			_set_lit(k, false)
		_progress = 0
		GameState.show_message("The flame gutters and every brazier goes dark. That was not the order of a phoenix's life.")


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
	# the balcony under that doorway, and across the hall a perch too tall to climb: small key 3.
	# Both can be seen from the first visit; neither can be reached until she comes back with wings.
	_floor(-27, -24, -22, -27, 3.0, 3.0, _trim)
	_block(Vector3(0.25, 0.12, 5.0), Vector3(-24.1, 3.02, -24.5), _gold, false)
	_floor(-18, -15, -16, -19, PERCH, PERCH, _trim)
	_block(Vector3(3.2, 0.12, 3.2), Vector3(-16.5, PERCH - 0.04, -17.5), _gold, false)
	_key3 = key_chest(Vector3(-15.9, PERCH, -17.5), -PI / 2.0, false, "k3")
	_balcony_warp = warp_statue(Vector3(-22.6, 0, -28.2), 0.0, "Ride the ember up to the balcony", Vector3(-25.5, 3.3, -24.5))
	_balcony_warp.enabled = false
	pots([Vector3(-25.6, 0, -14.4), Vector3(-12.6, 0, -27.4), Vector3(-25.8, 0, -17.2), Vector3(-25.6, 3.0, -22.6)])
	for a: Array in [[-13.2, -15.0, 1.5], [-16.5, -24.5, 1.1], [-24.0, -20.0, 0.9], [-19.5, -27.6, 1.3], [-13.0, -24.0, 0.8], [-21.5, -14.2, 1.2], [-17.0, -14.0, 0.7]]:
		_ash_heap(Vector3(float(a[0]), 0, float(a[1])), float(a[2]))
	_add_fight("cinders", _rect(-27, -13.5, -13, -29), [_door_riddle, _door_cellar], func() -> Array:
		_trial_state = 1
		return [_foe("cinderling", Vector3(-24, 0.3, -17)), _foe("cinderling", Vector3(-22, 0.3, -27)), _foe("cinderling", Vector3(-18, 0.3, -27)), _foe("moth", Vector3(-22, 3.4, -21))],
	func() -> void:
		_trial_state = 2
		_reveal(_key1)
		GameState.show_message("The last cinder goes out. The doors grind open, and on the dais in the middle of the hall a chest is sitting as if it had always been there.")
		GameState.show_message("Flick: \"There's another chest up on that block. And a doorway halfway up the wall with no stairs to it. Who builds like this? ...Someone with wings, that's who.\""))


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
	var hoard := Chest.new("", "Under a layer of potsherds: a purse of 20 SUNSTONES. Somebody hid this from themselves.")
	hoard.position = Vector3(-19, 0, -3.4)
	hoard.rotation.y = PI
	_root.add_child(hoard)
	if GameState.flags.get("sanctum_purse", false):
		hoard.set_opened()
	hoard.opened.connect(func() -> void:
		GameState.flags["sanctum_purse"] = true
		GameState.add_sunstones(20))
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
	banner_color = Color(0.86, 0.62, 0.10)
	chamber(11, 27, -13, -29, {"n": [19.0]}, ["w"])
	_adorn(11, 27, -13, -29, {"w": [-21.0]})
	_lights(11, 27, -13, -29)
	_arch(Vector3(19, 0, -29.5), true)
	_revives.append([_rect(11, 27, -13, -29), Vector3(13, 0.3, -21)])
	_lock2 = locked_door(Vector3(19, 0, -29.5), true, false, "l2")
	key_source("urn")
	_tablet(Vector3(16.5, 0, -21), -PI / 2.0, "Read the tablet", BIRDS)
	_bird("dawn", -26.0, Color(1.0, 0.55, 0.45), 3.5)
	_bird("noon", -21.0, Color(1.0, 0.85, 0.3), 4.6)
	_bird("dusk", -16.0, Color(0.65, 0.35, 0.85), 3.5)
	pots([Vector3(12.6, 0, -14.6), Vector3(12.4, 0, -27.6), Vector3(13.3, 0, -27.9), Vector3(25.6, 0, -13.9)])
	_triggers.append([_rect(12, 27, -13, -29), func() -> void:
		GameState.show_message("Flick: \"Three stone birds. I don't trust any of them. Birds lie, Ember. Not me. Other birds.\""), false])


func _bird(id: String, z: float, sun: Color, sun_y: float) -> void:
	var title: String = id.to_upper()
	_block(Vector3(1.9, 0.9, 1.9), Vector3(25.0, 0.45, z), _stone_dark)
	_block(Vector3(2.1, 0.14, 2.1), Vector3(25.0, 0.9, z), _gold, false)
	var bird := PhoenixModel.new()
	bird.position = Vector3(25.0, 0.95, z)
	bird.rotation.y = -PI / 2.0
	bird.scale = Vector3.ONE * 5.0
	bird.process_mode = Node.PROCESS_MODE_DISABLED
	_root.add_child(bird)
	_petrify(bird, Mats.toon(Color(0.62, 0.52, 0.44), {"outline": 0.012, "grain": 0.2, "grain_scale": 3.0}))
	var hue := OmniLight3D.new()
	hue.light_color = sun
	hue.light_energy = 2.2
	hue.omni_range = 5.5
	hue.position = Vector3(24.2, 3.0, z)
	_root.add_child(hue)
	# its hour, painted on the wall behind it
	var m_sun := Mats.toon(sun, {"emission": sun * 1.8, "outline": 0.0})
	_part(_root, _ball, m_sun, Vector3(26.95, sun_y, z), Vector3(0.06, 0.62, 0.62))
	if id == "noon":
		for k in 8:
			var a: float = TAU * k / 8.0
			_part(_root, MeshKit.tube(PackedVector3Array([Vector3(26.93, sun_y + sin(a) * 0.8, z + cos(a) * 0.8), Vector3(26.93, sun_y + sin(a) * 1.25, z + cos(a) * 1.25)]), [0.07, 0.02], 6), m_sun, Vector3.ZERO)
	else:
		_block(Vector3(0.3, 0.75, 2.2), Vector3(26.9, sun_y - 0.4, z), _stone_dark, false)
		_block(Vector3(0.34, 0.1, 2.4), Vector3(26.9, sun_y, z), _gold, false)
	var hear := Interactable.new("Listen to the bird of %s" % title, 2.4, func() -> void: GameState.show_message(SAYS[id]))
	hear.position = Vector3(23.7, 1.5, z)
	_root.add_child(hear)
	# its urn
	var urn := StaticBody3D.new()
	urn.position = Vector3(21.2, 0, z)
	_root.add_child(urn)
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
	reach.position = Vector3(20.6, 1.0, z)
	_root.add_child(reach)
	_urns[id] = reach


## A low square of dark stone with a gold border, to set a chest on. No collision: it is walked over.
func _plinth(pos: Vector3, side: float) -> void:
	_block(Vector3(side, 0.1, side), pos + Vector3(0, 0.05, 0), _stone_dark, false)
	_block(Vector3(side + 0.24, 0.07, side + 0.24), pos + Vector3(0, 0.035, 0), _gold, false)


## A stone phoenix on a plinth: dressing, but solid.
func _stone_bird(pos: Vector3, yaw: float, scale_by: float) -> void:
	_block(Vector3(1.3, 0.8, 1.3), pos + Vector3(0, 0.4, 0), _stone_dark)
	_block(Vector3(1.45, 0.12, 1.45), pos + Vector3(0, 0.8, 0), _gold, false)
	var bird := PhoenixModel.new()
	bird.position = pos + Vector3(0, 0.84, 0)
	bird.rotation.y = yaw
	bird.scale = Vector3.ONE * scale_by
	bird.process_mode = Node.PROCESS_MODE_DISABLED
	_root.add_child(bird)
	_petrify(bird, Mats.toon(Color(0.62, 0.52, 0.44), {"outline": 0.012, "grain": 0.2, "grain_scale": 3.0}))


## A drift of cold ash on the floor (no collision).
func _ash_heap(pos: Vector3, r: float) -> void:
	var m_ash := Mats.toon(Color(0.52, 0.50, 0.50), {"color2": Color(0.30, 0.28, 0.29), "gradient": 1.0, "outline": 0.0, "grain": 0.35, "grain_scale": 7.0})
	_part(_root, MeshKit.blob(int(absf(pos.x * 7.0 + pos.z)), 0.25, 1.6, 0.4), m_ash, pos + Vector3(0, 0.01, 0), Vector3(r, r * 0.22, r * 0.8)).rotation.y = pos.x
	_part(_root, MeshKit.blob(int(absf(pos.z * 5.0)), 0.3, 2.0, 0.4), m_ash, pos + Vector3(r * 0.5, 0.01, r * 0.3), Vector3(r * 0.5, r * 0.14, r * 0.45))


## An iron chain hanging from the vault, a broken shackle at its end (no collision).
func _chain(top: Vector3, length: float) -> void:
	var iron := Mats.toon(Color(0.16, 0.14, 0.15), {"outline": 0.008, "spec": 0.6})
	var link: ArrayMesh = MeshKit.ring(0.07, 0.11, Vector2(0.025, 0.025), 10, 6)
	var n: int = int(length / 0.17)
	for i in n:
		var l := _part(_root, link, iron, top - Vector3(0, i * 0.17, 0))
		l.rotation = Vector3(PI / 2.0, (PI / 2.0) * (i % 2), 0)
	_part(_root, MeshKit.ring(0.2, 0.2, Vector2(0.04, 0.05), 14), iron, top - Vector3(0, n * 0.17 + 0.16, 0)).rotation.x = PI / 2.0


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


## A pyre bowl that is always burning (solid).
func _fire_bowl(pos: Vector3) -> void:
	var b := StaticBody3D.new()
	b.position = pos
	_root.add_child(b)
	_part(b, MeshKit.column([[0.0, 0.40, 0.40], [0.14, 0.22, 0.22], [0.8, 0.18, 0.18], [0.95, 0.55, 0.55], [1.2, 0.70, 0.70]], 12), _gold, Vector3.ZERO)
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.6
	cyl.height = 1.3
	cs.shape = cyl
	cs.position.y = 0.65
	b.add_child(cs)
	_flames(b, 1.3).position.y = 1.1
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.5, 0.18)
	light.light_energy = 2.6
	light.omni_range = 9.0
	light.position.y = 2.0
	b.add_child(light)


func _petrify(n: Node, mat: Material) -> void:
	if n is MeshInstance3D:
		(n as MeshInstance3D).material_override = mat
	for c in n.get_children():
		_petrify(c, mat)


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
		GameState.show_message("Your fingers close on cold metal. Noon was the liar that gave itself away.\n\nYou found a SMALL KEY.")
	else:
		GameState.show_message("Not a key. Something hot and furious, and it bites.\n\nThink again. Only ONE of the three birds is telling the truth.")
		_foe("cinderling", it.position + Vector3(-1.6, 0.2, 0))


# ------------------------------------------------------------------ 6. the brute's roost (mini-boss, the plume)

func _build_roost() -> void:
	banner_color = Color(0.85, 0.36, 0.05)
	chamber(11, 27, -30, -46, {}, ["s", "w"])
	_adorn(11, 27, -30, -46, {"w": [-35.0]})
	_lights(11, 27, -30, -46)
	_revives.append([_rect(11, 27, -30, -46), Vector3(19, 0.3, -26.5)])
	_plinth(Vector3(19, 0, -42.5), 5.0)
	_plume_chest = Chest.new("phoenix_plume", "You found the PHOENIX PLUME!\n\nA single feather that never stops burning. Hold JUMP while falling to spread wings of flame and glide.")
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
		GameState.show_message("Flick: \"Wings! Well - borrowed ones. Hold jump when you're falling and try not to scream. You never scream. I mean you never WOULD.\"")
		GameState.show_message("Flick: \"The west door's open. There was a very large hole out that way. I'm just mentioning it.\"")
		GameState.set_objective("Glide across the Broken Span"))
	pots([Vector3(12.6, 0, -31.4), Vector3(25.6, 0, -31.4), Vector3(25.4, 0, -44.6), Vector3(12.5, 0, -44.5), Vector3(13.4, 0, -44.8), Vector3(24.6, 0, -44.9)])
	_add_fight("roost", _rect(11.5, 27, -32.5, -46), [_lock2], func() -> Array:
		_brute = _foe("brute", Vector3(19, 0.6, -41.5)) as Cinderling
		_brute_shed = false
		GameState.show_message("The door drops shut. In the middle of the roost a heap of slag unfolds, and keeps unfolding.\n\nA CINDER BRUTE. It is slow to land. Step aside, then strike.")
		return [_brute],
	func() -> void:
		_reveal(_plume_chest)
		_move_door(_door_roost_exit, true)
		GameState.show_message("The Brute comes apart into warm gravel. Both doors open - and something on the dais is burning without being consumed."))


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
	_tablet(Vector3(3.0, 0, -37.9), 0.0, "Read the plaque", "THE BROKEN SPAN\n\nThere was a bridge. She burned it herself, the last time, so that nothing without wings could follow her in.\n\nClimb. Leap. Hold on to the air.")
	zone(-10, 10, -32, -39, Vector3(0, 0.3, -34.5))
	zone(-10, 10, -46, -56, Vector3(0, 0.3, -53.0))
	_revives.append([_rect(-10, 10, -32, -39), Vector3(0, 0.3, -34.5)])
	_revives.append([_rect(-10, 10, -46, -56), Vector3(0, 0.3, -53.0)])
	pots([Vector3(-8.6, 0, -33.2), Vector3(8.6, 0, -54.6), Vector3(7.8, 0, -54.9), Vector3(-8.6, 0, -47.4)])
	_triggers.append([_rect(-10, 10, -33, -39), func() -> void:
		if not GameState.has_item("phoenix_plume"):
			GameState.show_message("Flick: \"That's a long way down, and a long way across. You can't jump that. You've TRIED to jump - I mean. You look like someone who'd try. Don't.\""), false])
	_triggers.append([_rect(-10, 10, -46, -56), func() -> void: _foe("moth", Vector3(-5, 3.4, -53)), false])


## A raised ledge at a pit's edge with a ramp up to it, and a gold feather pointing the way to leap.
func _launch(x0: float, x1: float, z_s: float, z_n: float, foot: Vector3, top: Vector3, leap: Vector3) -> void:
	_floor(x0, x1, z_s, z_n, 1.0, 1.0, _trim)
	_ramp(foot, top, absf(x1 - x0) if absf(top.z - foot.z) > absf(top.x - foot.x) else absf(z_s - z_n))
	var c := Vector3((x0 + x1) * 0.5, 1.03, (z_s + z_n) * 0.5)
	_part(_root, MeshKit.tube(PackedVector3Array([c - leap * 1.1, c + leap * 1.2]), [Vector2(0.10, 0.02), Vector2(0.45, 0.02), Vector2(0.02, 0.02)], 6, Vector3.UP), _gold, Vector3.ZERO)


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
	_shard_chest = Chest.new("sanctum_shard", "Wrapped in a scrap of singed red cloth: an EMBER SHARD.")
	_shard_chest.position = Vector3(-19.5, 0.1, -50.5)
	_shard_chest.rotation.y = PI / 2.0
	_root.add_child(_shard_chest)
	_shard_chest.opened.connect(func() -> void: GameState.add_shard())
	pots([Vector3(-20.6, 0, -47.2), Vector3(-20.6, 0, -53.8), Vector3(-12.6, 0, -47.2)])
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
		_add_fight("niche", _rect(-22, -13.5, -46, -55), [_door_niche], func() -> Array:
			return [_foe("cinderling", Vector3(-20, 0.3, -48)), _foe("cinderling", Vector3(-20, 0.3, -53)), _foe("moth", Vector3(-18, 3.2, -50.5))],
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
	_tablet(Vector3(-19.5, 0, -33.0), 0.0, "Read the tablet", "THE UNDERCROFT\n\nEach time she burned, most of her rose. What would not rise was swept down here, and the fire above was lit to keep it in.\n\nThe iron seal in this floor is broken. It was broken from the inside. The room is swept clean.")
	pots([Vector3(-25.6, 0, -32.4), Vector3(-13.4, 0, -32.4), Vector3(-25.6, 0, -39.0), Vector3(-13.4, 0, -44.0), Vector3(-14.2, 0, -44.2)])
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
	_add_fight("undercroft", _rect(-27, -14.5, -31, -45), [_door_bed], func() -> Array:
		GameState.show_message("Flick: \"I don't like it down here. It smells like you. Like you, but cold. ...And we're not alone.\"")
		return [_foe("cinderling", Vector3(-24, -4.2, -34)), _foe("cinderling", Vector3(-24, -4.2, -40)), _foe("cinderling", Vector3(-19, -4.2, -33)), _foe("moth", Vector3(-21, -1.2, -37)), _foe("moth", Vector3(-17, -1.0, -39))],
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
	_triggers.append([_rect(-33, -29, -22.5, -30), func() -> void:
		GameState.show_message("Flick: \"I know this doorway. We saw it from underneath, hours ago, in the hall with the cinders. That chest on the tall block - it's a glide from here. A good one.\""), false])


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
	# the feather-lock stands only a hand proud of the door: the camera backs up against this door when
	# it shuts behind her, and must not end up inside the jewel
	for c in _boss_door.get_children():
		if c is MeshInstance3D and (c as MeshInstance3D).scale.x > 1.5:
			(c as MeshInstance3D).scale = Vector3(1.6, 1.6, 0.84)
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
		GameState.show_message("Flick: \"Big door, feather-shaped lock. West is locked, east is not. I'm only saying what I can see. I have definitely never been here before.\""), false])


# ------------------------------------------------------------------ 9. the flue (timed gate, key 3)

func _build_flue() -> void:
	banner_color = Color(0.20, 0.30, 0.42)
	chamber(11, 29, -57, -73, {}, ["w"], false)
	_adorn(11, 29, -57, -73, {"w": [-65.0]}, true)
	_floor(11, 17, -57, -73, 0.0, 8.0)
	_floor(24, 29, -57, -73, 0.0, 8.0)
	_pit(17, 24, -57, -73, ["n", "s"])
	for z: float in [-59.0, -71.0]:
		_torch(Vector3(28.4, 3.0, z))
	_torch(Vector3(11.6, 3.0, -59.5))
	_torch(Vector3(11.6, 3.0, -70.5))
	_launch(14, 17, -57, -61, Vector3(15.5, 0, -63.75), Vector3(15.5, 1, -61), Vector3(1, 0, 0))
	zone(11, 17, -57, -73, Vector3(13, 0.3, -65))
	zone(24, 29, -57, -73, Vector3(26.5, 0.3, -61))
	_revives.append([_rect(11, 29, -57, -73), Vector3(8, 0.3, -65)])
	_crystal = CrystalSwitch.new()
	_crystal.position = Vector3(12.6, 0, -71.2)
	_root.add_child(_crystal)
	_crystal.struck.connect(_on_crystal)
	_tablet(Vector3(12.0, 0, -61.5), PI / 2.0, "Read the plaque", "THE FLUE\n\nBehind the far gate hangs the DAMPER. Haul it down and the great fire under the Span starves.\n\nStrike the crystal and the gate opens - for a dozen heartbeats, no more. The floor is not coming back. Use the ledge.")
	# the far ledge: a gated alcove behind bars, and a statue to carry her back
	_wall(24.0, 24.5, -67.0, true, 0.0, H)
	_wall(28.5, 29.0, -67.0, true, 0.0, H)
	_wall(24.5, 28.5, -67.0, true, 3.6, H)
	_gate = door_at(Vector3(26.5, 0, -67.0), true, true)
	_grate(Vector3(24.15, 1.8, -70.25), Vector3(0.2, 3.6, 5.5))
	# the damper chain
	var iron := Mats.toon(Color(0.16, 0.14, 0.15), {"outline": 0.008, "spec": 0.6})
	_part(_root, MeshKit.round_box(Vector3(1.6, 2.2, 0.2), 0.05), iron, Vector3(26.5, 3.6, -72.85))
	_part(_root, MeshKit.tube(PackedVector3Array([Vector3(26.5, 4.4, -72.5), Vector3(26.5, 1.6, -72.5)]), [0.06, 0.06], 6), iron, Vector3.ZERO)
	_part(_root, MeshKit.ring(0.22, 0.22, Vector2(0.05, 0.05), 16), _gold, Vector3(26.5, 1.4, -72.5)).rotation.x = PI / 2.0
	_part(_root, MeshKit.gem(6, 0.5, 0.9, 0.9, 0.08), _pip_on, Vector3(26.5, 4.0, -72.7), Vector3(0.5, 0.5, 0.2))
	_damper = Interactable.new("Haul down the damper chain", 2.4, _pull_damper)
	_damper.position = Vector3(26.5, 1.2, -72.0)
	_damper.name = "Damper"
	_root.add_child(_damper)
	warp_statue(Vector3(27.6, 0, -58.4), PI, "Ride the ember back across", Vector3(13, 0.3, -65))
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


func _pull_damper() -> void:
	if not _span_hot:
		return
	_damper.enabled = false
	_gate_done = true
	if not _gate_open:
		_gate_open = true
		_move_door(_gate, true)
	_cool_span()
	mark("damper")
	GameState.show_message("The chain comes down an arm's length and locks. Deep in the walls a great iron throat closes.\n\nSomewhere to the south, a roar you had stopped noticing goes quiet.")
	GameState.show_message("Flick: \"That was the fire under the bridge. It's out. And there was a door down there, in the pit wall, under the flames. ...Why do I know that? Don't answer that.\"")
	GameState.set_objective("Climb down into the pit under the Broken Span")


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


# ------------------------------------------------------------------ 10. the tally vault (riddle 3, boss key)

func _build_tally() -> void:
	banner_color = Color(0.12, 0.42, 0.40)
	chamber(-31, -11, -57, -73, {}, ["e"], false)
	_adorn(-31, -11, -57, -73, {"e": [-65.0]}, true)
	_floor(-17, -11, -57, -73, 0.0, 8.0)
	_floor(-31, -25, -57, -73, -1.5, 6.5)
	_pit(-25, -17, -57, -73, [])
	_block(Vector3(16, 8, 1), Vector3(-24, -4, -73.5), _stone_dark)
	_block(Vector3(16, 8, 1), Vector3(-24, -4, -56.5), _stone_dark)
	_block(Vector3(1, 8, 18), Vector3(-31.5, -4, -65), _stone_dark)
	_torch(Vector3(-11.6, 3.0, -59.0))
	_torch(Vector3(-11.6, 3.0, -71.0))
	_torch(Vector3(-30.4, 1.8, -60.0))
	_torch(Vector3(-30.4, 1.8, -70.0))
	zone(-17, -11, -57, -73, Vector3(-13, 0.3, -65))
	zone(-31, -25, -57, -73, Vector3(-28, -1.2, -61))
	_revives.append([_rect(-31, -11, -57, -73), Vector3(-13, 0.3, -65)])
	_tablet(Vector3(-11.7, 0, -60.5), -PI / 2.0, "Read the tablet", TALLY_TEXT)
	_wheel("flame", Vector3(-16.0, 0, -71.6))
	_wheel("wing", Vector3(-14.0, 0, -71.6))
	_wheel("egg", Vector3(-12.0, 0, -71.6))
	# the chain that asks the wheels
	_part(_root, MeshKit.tube(PackedVector3Array([Vector3(-14.5, 4.2, -57.3), Vector3(-14.5, 1.5, -57.3)]), [0.04, 0.04], 6), _gold, Vector3.ZERO)
	_part(_root, MeshKit.ring(0.16, 0.16, Vector2(0.04, 0.04), 16), _gold, Vector3(-14.5, 1.35, -57.3)).rotation.x = PI / 2.0
	_block(Vector3(0.5, 0.3, 0.3), Vector3(-14.5, 4.3, -57.15), _trim, false)
	var pull := Interactable.new("Pull the chain", 2.2, _pull_chain)
	pull.position = Vector3(-14.5, 1.2, -57.8)
	pull.name = "TallyChain"
	_root.add_child(pull)
	# across the gap, a hand lower: the nest
	var twig := Mats.toon(Color(0.42, 0.26, 0.14), {"outline": 0.012, "grain": 0.4, "grain_scale": 8.0})
	var nest := Vector3(-28.0, -1.5, -67.5)
	_part(_root, MeshKit.ring(1.15, 1.15, Vector2(0.26, 0.20), 20), twig, nest + Vector3(0, 0.16, 0))
	_part(_root, MeshKit.ring(0.95, 0.95, Vector2(0.20, 0.16), 18), twig, nest + Vector3(0, 0.36, 0)).rotation.y = 0.4
	var shell := Mats.toon(Color(1.0, 0.93, 0.78), {"emission": Color(0.55, 0.40, 0.22), "spec": 0.5, "outline": 0.014})
	for k in int(TALLY["egg"]):
		# side by side as seen from the ledge, so none hides behind another
		_part(_root, _ball, shell, nest + Vector3(0.15 * absf(k - 1.0), 0.66, (k - 1.0) * 0.66), Vector3(0.30, 0.44, 0.30))
	var glow := OmniLight3D.new()
	glow.light_color = Color(1.0, 0.8, 0.5)
	glow.light_energy = 3.0
	glow.omni_range = 8.0
	glow.position = nest + Vector3(0, 2.6, 0)
	_root.add_child(glow)
	var nest_body := StaticBody3D.new()
	nest_body.position = nest + Vector3(0, 0.4, 0)
	var ncs := CollisionShape3D.new()
	var ncyl := CylinderShape3D.new()
	ncyl.radius = 1.3
	ncyl.height = 0.8
	ncs.shape = ncyl
	nest_body.add_child(ncs)
	_root.add_child(nest_body)
	_boss_chest = key_chest(Vector3(-28.0, -1.5, -63.0), PI / 2.0, true, "bk")
	_stash(_boss_chest)
	_boss_chest.opened.connect(func() -> void:
		GameState.set_objective("Open the great door in the Gallery of Ages")
		GameState.show_message("Flick: \"Feather-shaped. Told you. ...I mean, the DOOR told you. The statue will carry us back up.\""))
	warp_statue(Vector3(-28.0, -1.5, -58.6), PI, "Ride the ember back to the ledge", Vector3(-13, 0.3, -65))
	# more times than she can count: fives, scratched into the wall above the wheels
	var scratch: ArrayMesh = MeshKit.round_box(Vector3(0.06, 0.5, 0.05), 0.02)
	var m_scratch := Mats.toon(Color(0.24, 0.17, 0.14), {"outline": 0.0})
	for row in 3:
		for g in 7:
			var gx: float = -16.6 + g * 0.82
			var gy: float = 2.5 + row * 0.75
			if row == 2 and g > 3:
				continue
			for m in 4:
				_part(_root, scratch, m_scratch, Vector3(gx + m * 0.13, gy, -72.96)).rotation.z = 0.06 * ((m + g) % 3 - 1)
			_part(_root, scratch, m_scratch, Vector3(gx + 0.2, gy, -72.95), Vector3(1.0, 1.5, 1.0)).rotation.z = 1.05
	pots([Vector3(-12.2, 0, -58.0), Vector3(-29.8, -1.5, -72.0), Vector3(-26.0, -1.5, -72.0), Vector3(-30.0, -1.5, -61.0)])
	_triggers.append([_rect(-17, -11, -57, -73), func() -> void:
		GameState.show_message("Flick: \"Counting. Oh good. I can count. One, two, lots.\""), false])


## A counting wheel: six pips on its face, one to six of them lit. Using it turns it on by one.
func _wheel(id: String, pos: Vector3) -> void:
	var drum := _block(Vector3(1.0, 1.3, 0.9), pos + Vector3(0, 0.65, 0), _stone_dark)
	_emblem(drum, id, Vector3(0, 0.65, 0))
	_part(drum, MeshKit.round_box(Vector3(0.9, 0.3, 0.06), 0.02), _trim, Vector3(0, 0.25, 0.46))
	var pips: Array = []
	for i in 6:
		pips.append(_part(drum, MeshKit.gem(4, 0.5, 0.5, 0.5, 0.1), _pip_off, Vector3(-0.35 + i * 0.14, 0.25, 0.5), Vector3(0.11, 0.2, 0.06)))
	var it := Interactable.new("", 2.0, func() -> void: _turn_wheel(id))
	it.position = pos + Vector3(0, 1.0, 0.7)
	_root.add_child(it)
	_wheels[id] = {"n": 1, "pips": pips, "inter": it}
	_show_wheel(id)


func _show_wheel(id: String) -> void:
	var w: Dictionary = _wheels[id]
	var n: int = w["n"]
	var pips: Array = w["pips"]
	for i in pips.size():
		(pips[i] as MeshInstance3D).material_override = _pip_on if i < n else _pip_off
	(w["inter"] as Interactable).prompt = "Turn the wheel of %s (it shows %d)" % [id.to_upper(), n]


func _turn_wheel(id: String) -> void:
	if _tally_done:
		return
	var w: Dictionary = _wheels[id]
	w["n"] = int(w["n"]) % 6 + 1
	Sfx.play("stone", -12.0, 2.2)
	_show_wheel(id)


func _pull_chain() -> void:
	if _tally_done:
		return
	var right := true
	for id: String in TALLY:
		if int(_wheels[id]["n"]) != int(TALLY[id]):
			right = false
	if right:
		_tally_done = true
		for id: String in _wheels:
			(_wheels[id]["inter"] as Interactable).enabled = false
		_reveal(_boss_chest)
		mark("tally")
		GameState.show_message("Four fires. Two liars. Three eggs. The wheels lock with a sound like a held breath let go.\n\nAcross the gap, beside the nest, something heavy settles onto the stone.")
		GameState.show_message("Flick: \"It's lower than us. So it's further than it looks, and that's FINE, because you've got wings. Run, jump, hold on.\"")
	else:
		_tally_misses += 1
		for id: String in _wheels:
			_wheels[id]["n"] = 1
			_show_wheel(id)
		Sfx.play("block", -4.0, 0.5)
		GameState.show_message("The chain goes slack. All three wheels spin back to a single mark, and something in the rafters wakes up.\n\nThat was not the count.")
		if get_tree().get_nodes_in_group("enemy").size() < 3:
			_foe("moth", Vector3(-14, 3.6, -65))


# ------------------------------------------------------------------ 12. the pyre crown (boss)

func _build_crown() -> void:
	banner_color = Color(0.86, 0.50, 0.08)
	chamber(-10, 10, -74, -96, {"n": [0.0]}, ["s"])
	_adorn(-10, 10, -74, -96)
	_lights(-10, 10, -74, -96)
	_torch(Vector3(-9.4, 3.0, -85))
	_torch(Vector3(9.4, 3.0, -85))
	_arch(Vector3(0, 0, -96.5), true)
	_revives.append([_rect(-10, 10, -74, -96), Vector3(0, 0.3, -70.5)])
	_door_vault = door_at(Vector3(0, 0, -96.5), true, true)
	for c: Vector3 in [Vector3(-8.3, 0, -77.8), Vector3(8.3, 0, -77.8), Vector3(-8.3, 0, -93.2), Vector3(8.3, 0, -93.2)]:
		_fire_bowl(c)
	_sigil(Vector3(-5.5, 3.4, -95.9))
	_sigil(Vector3(5.5, 3.4, -95.9))
	var inlay := Mats.toon(Color(1.0, 0.72, 0.2), {"spec": 0.8, "emission": Color(0.25, 0.12, 0.0), "outline": 0.0})
	_part(_root, MeshKit.ring(7.0, 7.0, Vector2(0.12, 0.02), 64), inlay, Vector3(0, 0.02, -85))
	_part(_root, MeshKit.ring(3.0, 3.0, Vector2(0.10, 0.02), 40), inlay, Vector3(0, 0.02, -85))
	pots([Vector3(-8.8, 0, -75.2), Vector3(8.8, 0, -75.2), Vector3(-8.8, 0, -94.8), Vector3(8.8, 0, -94.8), Vector3(-8.0, 0, -75.0), Vector3(8.0, 0, -94.9)])
	_add_fight("crown", _rect(-10, 10, -77.5, -96), [_boss_door], func() -> Array:
		_sentinel = SanctumSentinel.new()
		_sentinel_shed = false
		_sentinel.position = Vector3(0, 0.1, -92.0)
		_root.add_child(_sentinel)
		GameState.show_message("The great door falls shut. At the far end of the hall a pillar turns its head.\n\n%s. It has kept this room since the first ash cooled, and it does not know you any more." % BOSS)
		GameState.show_message("Flick: \"Your shield will turn its fists - but when they come down, fire runs out across the floor, and a shield's no good against THAT. Be in the AIR when it reaches you! Then hit it while it's getting its breath back!\"")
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
	GameState.show_message("The Sentinel kneels, as if it has finally recognised someone, and goes out like a lamp.\n\nIts warmth passes into you. You gained a HEART. The way north is open.")
	GameState.show_message("Flick: \"You did it! Again! ...For the first time. Obviously. For the very first time.\"")
	save_progress()


# ------------------------------------------------------------------ 13. the vault of returning

func _build_vault() -> void:
	banner_color = Color(0.72, 0.10, 0.10)
	chamber(-6, 6, -97, -109, {}, ["s"])
	_adorn(-6, 6, -97, -109)
	_lights(-6, 6, -97, -109)
	_revives.append([_rect(-6, 6, -97, -109), Vector3(0, 0.3, -99)])
	_block(Vector3(5, 0.4, 5), Vector3(0, 0.2, -104.5), _stone_dark)
	var hoard := Chest.new("sanctum_hoard", "The chest in the painting. Inside, under a folded red scarf that smells of smoke: 50 SUNSTONES.\n\nThe scarf is exactly your size.")
	hoard.position = Vector3(0, 0.4, -104.5)
	_root.add_child(hoard)
	hoard.opened.connect(func() -> void:
		GameState.add_sunstones(50)
		GameState.show_message("Flick: \"Don't look at me. I didn't put it there. ...That girl in the painting has your nose, by the way.\""))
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
			if (r[0] as Rect2).has_point(at):
				_revive = r[1]
	for t: Array in _triggers:
		if not t[2] and (t[0] as Rect2).has_point(at) and p.y > -3.0:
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
			var alive: Array = (f["foes"] as Array).filter(func(e: Variant) -> bool: return is_instance_valid(e) and not (e as Node).is_queued_for_deletion())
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
					spot.x = clampf(spot.x, 12.4, 25.6)        # never inside a wall: nothing is under the walls
					spot.z = clampf(spot.z, -44.6, -31.4)
					alive.append(_foe("cinderling", spot))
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


func _add_fight(id: String, rect: Rect2, seal: Array, spawn: Callable, win: Callable) -> void:
	_fights.append({"id": id, "rect": rect, "seal": seal, "spawn": spawn, "win": win, "state": 0, "foes": []})


func fight(id: String) -> Dictionary:
	for f: Dictionary in _fights:
		if f["id"] == id:
			return f
	return {}


func _foe(kind: String, pos: Vector3) -> Node3D:
	var e: Node3D
	match kind:
		"moth":
			e = Moth.new()
		"brute":
			var b := Cinderling.new()
			b.make_brute()
			e = b
		_:
			e = Cinderling.new()
	e.position = pos
	_root.add_child(e)
	return e


func _stash(c: Chest) -> void:
	c.visible = false
	c.collision_layer = 0
	c._inter.enabled = false


func _reveal(c: Chest, quiet: bool = false) -> void:
	c.visible = true
	c.collision_layer = 1
	c._inter.enabled = not c.taken and not (c.item != "" and GameState.has_item(c.item))
	if not quiet:
		Sfx.play("item", -10.0, 1.3)


# ------------------------------------------------------------------ construction, local to this dungeon

func _rect(x0: float, x1: float, z_south: float, z_north: float) -> Rect2:
	return Rect2(x0, z_north, x1 - x0, z_south - z_north)


## A slab of floor whose top is at `top`.
func _floor(x0: float, x1: float, z_south: float, z_north: float, top: float = 0.0, depth: float = 1.0, mat: Material = null) -> void:
	_block(Vector3(x1 - x0, depth, z_south - z_north), Vector3((x0 + x1) * 0.5, top - depth * 0.5, (z_south + z_north) * 0.5), mat if mat else _stone)


## A walkable slope from `foot` to `top` (both on its upper surface, at the middle of its width).
func _ramp(foot: Vector3, top: Vector3, width: float) -> void:
	var d: Vector3 = top - foot
	var zdir: Vector3 = d.normalized()
	var flat: Vector3 = Vector3(d.x, 0, d.z).normalized()
	var xdir: Vector3 = Vector3.UP.cross(flat).normalized()
	var ydir: Vector3 = zdir.cross(xdir).normalized()
	var body := StaticBody3D.new()
	body.transform = Transform3D(Basis(xdir, ydir, zdir), (foot + top) * 0.5 - ydir * 0.5)
	var size := Vector3(width, 1.0, d.length())
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	body.add_child(cs)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = _trim
	body.add_child(mi)
	for sx: float in [-1.0, 1.0]:
		_part(body, MeshKit.round_box(Vector3(0.14, 0.1, size.z), 0.03), _gold, Vector3(sx * (width * 0.5 - 0.12), 0.5, 0))
	_root.add_child(body)


## A fire pit: a bed of embers far below, and stone lining under the named walls.
func _pit(x0: float, x1: float, z_south: float, z_north: float, liners: Array) -> void:
	var w: float = x1 - x0
	var l: float = z_south - z_north
	var c := Vector3((x0 + x1) * 0.5, 0, (z_south + z_north) * 0.5)
	_block(Vector3(w, 0.2, l), c + Vector3(0, -7.0, 0), _lava, false)
	for k in 14:
		var s: float = _rng.randf_range(0.5, 1.3)
		_part(_root, MeshKit.blob(k + 3, 0.3, 1.4, 0.4), _stone_dark, c + Vector3(_rng.randf_range(-w, w) * 0.45, -6.95, _rng.randf_range(-l, l) * 0.45), Vector3(s, s * 0.5, s))
	var glow := OmniLight3D.new()
	glow.light_color = Color(1.0, 0.45, 0.12)
	glow.light_energy = 4.0
	glow.omni_range = 16.0
	glow.position = c + Vector3(0, -3.0, 0)
	_root.add_child(glow)
	for side: String in liners:
		match side:
			"n":
				_block(Vector3(w, 8, 1), Vector3(c.x, -4, z_north - 0.5), _stone_dark)
			"s":
				_block(Vector3(w, 8, 1), Vector3(c.x, -4, z_south + 0.5), _stone_dark)
			"e":
				_block(Vector3(1, 8, l), Vector3(x1 + 0.5, -4, c.z), _stone_dark)
			"w":
				_block(Vector3(1, 8, l), Vector3(x0 - 0.5, -4, c.z), _stone_dark)


## A standing stone tablet. yaw 0 = its face looks south (+Z).
func _tablet(pos: Vector3, yaw: float, prompt: String, text: String) -> void:
	var t := _block(Vector3(1.6, 2.0, 0.35), pos + Vector3(0, 1.0, 0), _stone_dark)
	t.rotation.y = yaw
	for y: float in [0.55, 0.25, -0.05]:
		_part(t, MeshKit.round_box(Vector3(1.3 if y > 0.0 else 1.0, 0.12, 0.05), 0.02), _gold, Vector3(0, y, 0.19))
	var read := Interactable.new(prompt, 2.4, func() -> void: GameState.show_message(text))
	read.position = Vector3(0, 0.0, 0.7)
	t.add_child(read)


func _carpet(pos: Vector3, size: Vector3) -> void:
	var cloth := Mats.toon(banner_color, {"color2": banner_color.darkened(0.5), "gradient": 1.0, "outline": 0.0})
	var inlay := Mats.toon(Color(1.0, 0.72, 0.2), {"spec": 0.8, "emission": Color(0.25, 0.12, 0.0), "outline": 0.0})
	_block(size, pos + Vector3(0, 0.02, 0), cloth, false)
	_block(size + Vector3(0.3, -0.01, 0.3), pos + Vector3(0, 0.012, 0), inlay, false)


## Torches high on the side walls near each end of a room.
func _lights(x0: float, x1: float, z_south: float, z_north: float) -> void:
	for z: float in [z_south - 2.2, z_north + 2.2]:
		_torch(Vector3(x0 + 0.6, 3.0, z))
		_torch(Vector3(x1 - 0.6, 3.0, z))


## The doorway at `pos`: a floor sill through the wall, and an arch on jamb columns on both faces.
## `faces` picks which side(s) of the wall get the arch - one only, where the far side is a thick wall.
func _arch(pos: Vector3, along_x: bool, faces: Array = [0.66, -0.66]) -> void:
	_block(Vector3(4.0, 1.0, 1.0) if along_x else Vector3(1.0, 1.0, 4.0), pos + Vector3(0, -0.5, 0), _stone_dark)
	var hold := Node3D.new()
	hold.position = pos
	hold.rotation.y = 0.0 if along_x else PI / 2.0
	_root.add_child(hold)
	for side: float in faces:
		for sx: float in [-1.0, 1.0]:
			_part(hold, MeshKit.column([[0.0, 0.34, 0.34], [0.25, 0.26, 0.26], [3.05, 0.24, 0.24], [3.3, 0.33, 0.33]], 10), _trim, Vector3(sx * 2.25, 0, side))
		var arch := PackedVector3Array()
		var radii: Array = []
		for k in 11:
			var a: float = PI * k / 10.0
			arch.append(Vector3(-cos(a) * 2.25, 3.3 + sin(a) * 1.15, side))
			radii.append(0.27)
		_part(hold, MeshKit.tube(arch, radii, 8, Vector3.BACK), _trim, Vector3.ZERO)
		_part(hold, MeshKit.gem(6, 0.5, 0.9, 0.9, 0.08), _gold, Vector3(0, 4.48, side), Vector3(0.5, 0.6, 0.3))


func _near(list: Array, v: float, within: float) -> bool:
	for d: float in list:
		if absf(d - v) < within:
			return true
	return false


## Architecture for a room anywhere: a dark vault on stone ribs, buttresses (never across a side
## doorway, and none over a pit), cornice, base course, banners. side_doors: {"e": [z..], "w": [z..]}.
func _adorn(x0: float, x1: float, z_south: float, z_north: float, side_doors: Dictionary = {}, pit: bool = false) -> void:
	var roof := Mats.toon(Color(0.13, 0.08, 0.07), {"outline": 0.0, "rim": 0.0})
	var cloth := Mats.toon(banner_color, {"color2": banner_color.darkened(0.45), "gradient": 1.0, "outline": 0.01, "grain": 0.25, "grain_scale": 6.0})
	var w: float = x1 - x0
	var length: float = z_south - z_north
	var xc: float = (x0 + x1) * 0.5
	var zc: float = (z_south + z_north) * 0.5
	var half: float = w * 0.5
	_block(Vector3(w + 2.0, 0.4, length + 2.0), Vector3(xc, H + 2.7, zc), roof, false)
	# the walls run on up to the vault, so no black shows between wall-top and roof
	for sx: float in [-1.0, 1.0]:
		_block(Vector3(1.0, 2.7, length + 2.0), Vector3(xc + sx * (half + 0.5), H + 1.35, zc), _stone_dark, false)
	for z: float in [z_south + 0.5, z_north - 0.5]:
		_block(Vector3(w, 2.7, 1.0), Vector3(xc, H + 1.35, z), _stone_dark, false)
	var bays: int = int(round(length / 4.0))
	for i in bays + 1:
		var z: float = z_south - length * i / bays
		if i == 0:
			z -= 0.45
		elif i == bays:
			z += 0.45
		var rib := PackedVector3Array()
		for k in 13:
			var a: float = PI * k / 12.0
			rib.append(Vector3(xc - cos(a) * half, H - 0.6 + sin(a) * 3.0, z))
		_part(_root, MeshKit.tube(rib, [0.30, 0.28, 0.27, 0.26, 0.25, 0.25, 0.25, 0.25, 0.25, 0.26, 0.27, 0.28, 0.30], 8, Vector3.BACK), _trim, Vector3.ZERO)
		for sx: float in [-1.0, 1.0]:
			var x: float = xc + sx * (half - 0.18)
			var doors: Array = side_doors.get("w" if sx < 0.0 else "e", [])
			if not _near(side_doors.get("w_high" if sx < 0.0 else "e_high", []), z, 2.4):
				_block(Vector3(1.0, 0.35, 1.2), Vector3(x, H - 0.7, z), _trim, false)
			if pit or _near(doors, z, 2.75):
				continue
			_block(Vector3(0.75, H - 0.6, 0.95), Vector3(x, (H - 0.6) * 0.5, z), _trim)
			_block(Vector3(1.0, 0.45, 1.2), Vector3(x, 0.22, z), _trim, false)
	for sx: float in [-1.0, 1.0]:
		var doors: Array = side_doors.get("w" if sx < 0.0 else "e", [])
		# the cornice breaks where a doorway stands high in the wall
		var high: Array = side_doors.get("w_high" if sx < 0.0 else "e_high", [])
		if high.is_empty():
			_block(Vector3(0.40, 0.4, length), Vector3(xc + sx * (half - 0.1), H - 1.2, zc), _trim, false)
		for i in bays:
			var z: float = z_south - length * (i + 0.5) / bays
			var bay: float = length / bays
			if not high.is_empty() and not _near(high, z, bay * 0.5 + 1.9):
				_block(Vector3(0.40, 0.4, bay), Vector3(xc + sx * (half - 0.1), H - 1.2, z), _trim, false)
			if _near(doors, z, bay * 0.5 + 2.0):
				continue
			if not pit:
				_block(Vector3(0.36, 0.5, bay), Vector3(xc + sx * (half - 0.1), 0.25, z), _trim, false)
			if i == 0 or i == bays - 1 or (i % 2 == 0 and bays > 4):
				continue
			var x: float = xc + sx * (half - 0.12)
			var pts := PackedVector3Array([Vector3(x, 4.7, z), Vector3(x - sx * 0.05, 3.6, z), Vector3(x - sx * 0.02, 2.5, z), Vector3(x - sx * 0.06, 1.9, z)])
			_part(_root, MeshKit.tube(pts, [Vector2(0.55, 0.02), Vector2(0.55, 0.02), Vector2(0.50, 0.02), Vector2(0.02, 0.01)], 8, Vector3.BACK), cloth, Vector3.ZERO)
			_part(_root, MeshKit.tube(PackedVector3Array([Vector3(x, 4.72, z - 0.7), Vector3(x, 4.72, z + 0.7)]), [0.045, 0.045], 8), _gold, Vector3.ZERO)
			_part(_root, MeshKit.gem(6, 0.5, 0.9, 0.9, 0.08), _gold, Vector3(x - sx * 0.06, 3.7, z), Vector3(0.05, 0.34, 0.34))
