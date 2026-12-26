class_name Shrine
extends Dungeon
## The Mirrormere Shrine, under the island in Mirrormere - the second dungeon. Two levels: the dry upper
## halls (floor y = 0) and the undercroft (y = LOW), which lies under water until the tide is drawn down.
##
## (Rooms marked * are built in shrine_deeps.gd: the climbing, sinking, burning and riding between the locks.)
##
##                                    [18 Vault]
##                                    [17 Warden's Pool]
##                                    [16 The Long Water: a barge]
##    [14 Well of Rising]~~lift~~~~~~>[15 Hall of Three Doors]
##  [*Lily]=[12 Bell Crypt]~~lift~~~~>[13 Keeper's Loft]<--(high)--[*The Mill]
##  [Stair]       | (undercroft tunnel, l_span)                        |
##  [8 Sunken Span]=|[7 TIDE CISTERN]--(low)--[7b Vestry]=[*Drowned Cells]
##  [9 Pike's Pool]        |           [5 Reed Gallery]==[6 Heron's Nook]
##  [10 Hall of the   ]==[3 HUB: Four ]==[4 Hall of the]<--(high)--[*The Weir]
##  [   Reflection    ]  [  Watchers  ]  [    Lamp     ]
##        [2 Treasury]==[1 Drowned Stair]
##
## The way through, with the rooms between a key and its lock:
##   stair, watchers, lamp hall, reeds k_reed | nook, weir, (over the lamp hall,) cistern | l_span: crypt, loft,
##   bells k_bell | lily stair, span | l_pike: Old Pike (WAND), reflection bk, (back by the cistern,) vestry,
##   cells, mill k_vestry | (down through the loft,) well, three doors | l_long: long water | bd: Warden, vault
##
## Riddles: the four watchers (compass), the keeper's round (four bells; the song is in the loft above, and the
## plaque in the crypt repeats it once she has read it), the two lamp halls (a mirror between two rooms), the
## three doors (a word riddle). One-way: over the weir's opening, off the span's bar, out of the mill's.
## The tide-stones raise and lower the water of the whole undercroft, and every raft with it.

const RIDDLE := "The heron wades to meet the rising sun.\nThe frog sings the sun down to its bed.\nThe fish goes where the river goes: south, to the sea.\nThe owl alone keeps watch on the star that never moves.\n\nTurn the four watchers to their vigils. The needle in the floor points north."
const LORE := "Another mural. The same girl, in the dress of a kingdom the lake swallowed, kneeling at the water's edge.\n\nBehind her the painter has put something tall and grey, without a face, where her shadow ought to be."
const ROUND := "THE KEEPER'S ROUND\nHow the mere comes home, and how the bells below must tell it:\n\nIt begins as one drop, high and thin.\nThe drop becomes a brook, and the brook hums.\nThe brook becomes a river, and the river sings low.\nThe river becomes the mere, and the mere says one deep word.\nThen - for every tide remembers how it began - the one drop falls again.\n\nFive strokes. The smaller the bell, the higher its voice."
const DOORS := "THREE DOORS, AND ONE OF THEM IS ME\n\nI wear your face, but never your name.\nI kneel wherever water lies tame.\nLift your left hand: I lift my right.\nI do not follow you through the night,\nI do not answer when you call -\nand break the stillness: I'm not there at all.\n\nName me, and walk through me."
const LAMP_EAST := "THE HALL OF THE LAMP\n\nThree of these five the first keeper lit, and they have never been let go out. No other fire will take here.\n\nThe mere keeps a copy of everything it is shown. It keeps one of this."
const LAMP_WEST := "THE HALL OF THE REFLECTION\n\nTwo halls, and the mirror is the wall between them.\nWhat burns in the east must burn in the west - not as your two hands remember it, but as a mirror keeps it: near the walk stays near, far stays far, and north stays north. (The needle in each floor points north.)\n\nGive fire to the true lamps and to no others. The mere puts out a false flame, and every true one with it."
const TIDE := "THE TIDE CISTERN\n\nThe mere breathes in, and the mere breathes out. Strike a tide-stone and it breathes for you - here, and in every room below.\n\nWhat high water hides, low water gives.\nWhat low water leaves behind, high water carries up."
# facing index: 0 south (+Z), 1 east (+X), 2 north (-Z), 3 west (-X)
const VIGIL := {"heron": 1, "frog": 3, "fish": 0, "owl": 2}
const WATER := -2.2          # the surface of the still pools
const LOW := -4.3            # floor of the undercroft
const TIDE_DROP := 4.3       # how far the tide falls
# the five lamps of each lamp hall: [distance out from the walkway, z]. The halls mirror each other east-west.
const LAMPS: Array = [[4.0, -17.6], [10.0, -20.8], [6.0, -24.0], [11.0, -27.2], [3.5, -30.4]]
const LAMPS_LIT: Array[int] = [0, 1, 3]
const BELL_ORDER: Array[int] = [0, 1, 2, 3, 0]      # bells by size, smallest = 0

var _water: StandardMaterial3D
var _roof: ShaderMaterial
var _pools: Array = []              # [Rect2 in xz, y below which she has drowned]
var _tide_pools: Array = []         # the same, for water that moves with the tide
var _said: Dictionary = {}
var _once: Array = []               # [key, Rect2, text, low]
var _safe_zones: Array = []         # [Rect2 in xz, checkpoint, floor y] - only the floor she stands on counts
var _low_zones: Array = []          # [Rect2 in xz, checkpoint] on the undercroft floor: good only while the water is down
var _upper_cp := Vector3(0, 0.3, -2.0)
var _low_cp := Vector3.ZERO
var _cp_low := false
var _clock := 0.0
var _hurt_at := -99.0               # when she last lost a heart: water is forgiving right after a blow
var _hearts_seen := 0
var _reading := false

# 3. the watchers
var _watchers: Dictionary = {}
var _door_watch: StaticBody3D
var _door_west: StaticBody3D
var _bar: Interactable
var _bar_lever: Interactable
var _hub_statue: Interactable
# 4 / 10. the lamp halls
var _lamps_east: Array[ShrineLamp] = []
var _lamps_west: Array[ShrineLamp] = []
var _lamps_done := false
var _lamp_fails := 0
var _boss_chest: Chest
# 5. the reed gallery
var _reed_state := 0                # 0 waiting, 1 fighting, 2 cleared
var _reed_door: StaticBody3D
var _reed_shut := false             # still down after the fight: the way on is the timed gate, the nook and the weir
var _reed_foes: Array = []
var _reed_chest: Chest
var _timed_gate: StaticBody3D
var _timed_switch: CrystalSwitch
var _timed := 0.0
var _nook_chest: Chest
# 7. the tide
var _tide_root: Node3D
var _tide_high := true
var _tide_busy := false
var _tide_off := 0.0
var _rafts: Array[AnimatableBody3D] = []
var _tide_stones: Dictionary = {}
var _low_foes: Array = []
var _vestry_chest: Chest
# 12. the bells
var _bells: Array[ShrineBell] = []
var _bell_progress := 0
var _bell_fails := 0
var _crypt_plaque: Interactable
var deeps: ShrineDeeps              # the rooms between (shrine_deeps.gd)
var _turns := 0                     # quarter-turns given to the watchers
var _bells_done := false
var _bell_chest: Chest
# 8 / 9. span and pike
var _lock_span: StaticBody3D
var _lock_pike: StaticBody3D
var _pike_state := 0
var _pike: ShrineLurker
var _pike_door: StaticBody3D
var _pike_gate: Node3D
var _pike_switch: CrystalSwitch
var _wand_chest: Chest
# 1 / 2. treasury
var _treasury_gate: Node3D
var _treasury_chest: Chest
# 15. three doors
var _three: Dictionary = {}         # name -> {"door": StaticBody3D, "inter": Interactable}
var _three_done := false
var _three_moths: Array = []
# 16. the long water
var _lock_long: StaticBody3D
var _piles_up := false
var _lurkers: Array[ShrineLurker] = []
var _boss_door: StaticBody3D
# 17. the warden
var _fight := 0                     # 0 waiting, 1 fighting, 2 won
var _warden: ShrineWarden
var _door_pool_in: StaticBody3D
var _door_pool_out: StaticBody3D
var _exit: Interactable


func _init() -> void:
	dungeon_id = "shrine"
	boss_flag = "warden_down"
	setup(404, Color(0.44, 0.56, 0.58), Color(0.27, 0.36, 0.44), Color(0.36, 0.46, 0.50), Color(0.20, 0.42, 0.34))
	banner_color = Color(0.12, 0.40, 0.55)
	kill_y = -14.0
	checkpoint = Vector3(0, 0.3, -2.0)
	_water = StandardMaterial3D.new()
	_water.albedo_color = Color(0.10, 0.38, 0.48, 0.72)
	_water.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_water.emission_enabled = true
	_water.emission = Color(0.02, 0.14, 0.18)
	_water.roughness = 0.05
	_water.cull_mode = BaseMaterial3D.CULL_DISABLED
	_roof = Mats.toon(Color(0.07, 0.10, 0.13), {"outline": 0.0, "rim": 0.0})
	_tide_root = Node3D.new()
	add_child(_tide_root)
	deeps = ShrineDeeps.new(self)
	add_child(deeps)
	_build_entry()
	_build_hub()
	_build_lamp_hall(1.0)
	_build_lamp_hall(-1.0)
	_build_reeds()
	_build_cistern()
	_build_crypt()
	_build_loft()
	_build_well()
	_build_span()
	_build_pike()
	_build_three_doors()
	_build_long_water()
	_build_warden()
	deeps.build_weir()
	deeps.build_lilies()
	deeps.build_cells()
	deeps.build_mill()
	deeps.build_span_bar()


## What Flick says when Ember asks: the next thing there is to do, going by what has been done.
static func hint() -> String:
	var rec: Variant = GameState.flags.get("dng_shrine")
	var d: Dictionary = rec if rec is Dictionary else {}
	if GameState.flag("warden_down"):
		return "Flick: \"He bowed! You bowed! Everybody's friends. The light's up past where he stood.\""
	for step: Array in [
		["watchers", "Four statues that want to look the right way. The tablet says who looks where, and the big needle in the floor points NORTH."],
		["k_reed", "East, past the lamps. Look at the lamps on the way. Then there's something in the reeds, and it's not frogs."],
		["l_span", "There's a crystal in the reeds that opens a gate, and not for long. Through there, up the wet steps, and back over the lamps. Then north: let the water out, and there's a lock at the bottom."],
		["k_bell", "Smallest bell, highest voice. The song's written down upstairs, and there's a raft that goes up when the water does."],
		["l_pike", "There's a hole in the crypt wall, by the bells. Lilies! Stone ones. Don't stop on them. Then it's over the water by the piles."],
		["pike", "Watch for the rings on the water. That's where he comes up. Hit him while he's looking pleased with himself."],
		["bk", "The lamp room's got a twin, the other side of the watchers. Same flames, only like in a puddle. North's still north."],
		["k_vestry", "Remember the three little wicks, down where the water goes out? They need lighting all at ONCE. Hold the wand till it hums, and let go."],
		["three", "The well's past the bells. There's a blue stone behind bars, and bolts don't mind bars. Be on the raft FIRST. Then it's a riddle, and it's about somebody I know."],
		["l_long", "That lock past the three doors. The key's off the big wheel."],
		["bd", "The barge wants a fire in its bowl and you on its planks. And something in there wants US, so keep that shield up."],
	]:
		if not bool(d.get(step[0], false)):
			return "Flick: \"%s\"" % step[1]
	return "Flick: \"He opens up his chest when he's going to hit you. That's rude, AND it's where the fire goes.\""


func _ready() -> void:
	super()
	if not GameState.has_item("wand"):
		GameState.set_objective("Find what is waiting under Mirrormere")
		GameState.show_message("Flick: \"Down we go. Mind the water, Ember. That's not lake down there. It's dead still, and it doesn't hold you up - anything with a heartbeat goes straight to the bottom. So: NO swimming.\"")
	_hearts_seen = GameState.hearts
	if GameState.flags.get("warden_down", false):
		_fight = 2
		_hub_statue.enabled = true          # the way back to the vault stays open
		for d: StaticBody3D in [_boss_door, _door_pool_out]:
			d.position.y = -2.2
			for c in d.get_children():
				if c is Interactable:
					(c as Interactable).enabled = false


func spawn_for(_prev: String) -> Array:
	return [Vector3(0, 0.1, 0.2), PI]


## What she has done here for good is put back as she left it (see Dungeon: "progress that is kept").
## Kept: the watchers, the bells, the mirrored lamps, the three doors, the fire on the barge of the Long
## Water, the Reed Gallery's sealed fight, the Old Pike, keys, locks and chests, every gate dropped by a
## crystal or by wicks (treasury, vestry, pike's pool), the bar lifted from the span's door, the bar lifted from the hub's west door, and the hub statue.
## NOT kept, on purpose: the tide. It comes back in at its high mark, as on a first visit - she always
## starts on the dry upper floor, every tide-stone is where it was, and nothing that is kept depends on
## the water being out, so high water can strand nobody. The Reed Gallery's timed gate is a timer and
## also starts shut (it has a crystal on each side). Ordinary cinderlings, moths and eels come back.
func _restore() -> void:
	deeps.restore()
	if done("treasury_gate"):
		_treasury_gate.position.y -= 4.0
	if done("watchers"):
		for k: String in _watchers:
			var w: Dictionary = _watchers[k]
			w["facing"] = int(VIGIL[k])
			w["turns"] = int(VIGIL[k])
			(w["node"] as Node3D).rotation.y = int(VIGIL[k]) * PI / 2.0
			(w["inter"] as Interactable).enabled = false
		_set_door(_door_watch, true)
	if done("bar"):
		_bar.enabled = false
		_bar_lever.enabled = false
		_set_door(_door_west, true)
	if done("lamps"):
		_lamps_done = true
		for k in LAMPS_LIT:
			_lamps_west[k].set_lit(true)
		_show_chest(_boss_chest, true)
	if done("f_reeds"):
		_reed_state = 2
		_show_chest(_reed_chest, true)
	if done("bells"):
		_bells_done = true
		_show_chest(_bell_chest, true)
	if done("pike_gate"):
		_pike_gate.position.y -= 4.0
	if done("three"):
		_three_done = true
		for k: String in _three:
			(_three[k]["inter"] as Interactable).enabled = false
		_set_door(_three["reflection"]["door"] as StaticBody3D, true)
	if done("piles"):
		_piles_up = true
	if done("hub_statue"):
		_hub_statue.enabled = true


## Where she rises if her last heart goes: the last safe ledge, so a sealed fight can never shut her out.
func respawn_point() -> Array:
	refill_fights()
	return [checkpoint, PI]


## Puts the game in the state of having finished this dungeon (for route tests).
func debug_complete() -> void:
	if not GameState.flags.get("warden_down", false):
		GameState.max_hearts += 1
	GameState.give_item("wand")
	GameState.flags["warden_down"] = true
	GameState.heal_full()


# ------------------------------------------------------------------ toolkit of this dungeon

## An upper-level room: walls, a flat dark roof, a cornice, arches on its doorways, torches, a soft fill light.
func _shell(x0: float, x1: float, zs: float, zn: float, gaps: Dictionary = {}, floored: bool = true, pillars: bool = true, open: Array = []) -> void:
	chamber(x0, x1, zs, zn, gaps, open, floored)
	var cx: float = (x0 + x1) * 0.5
	var cz: float = (zs + zn) * 0.5
	var w: float = x1 - x0
	var l: float = zs - zn
	_block(Vector3(w + 2.0, 0.4, l + 2.0), Vector3(cx, H + 0.2, cz), _roof, false)
	_block(Vector3(w, 0.45, 0.4), Vector3(cx, H - 0.5, zn + 0.2), _trim, false)
	_block(Vector3(w, 0.45, 0.4), Vector3(cx, H - 0.5, zs - 0.2), _trim, false)
	_block(Vector3(0.4, 0.45, l), Vector3(x0 + 0.2, H - 0.5, cz), _trim, false)
	_block(Vector3(0.4, 0.45, l), Vector3(x1 - 0.2, H - 0.5, cz), _trim, false)
	if pillars:
		for px: float in [x0 + 0.9, x1 - 0.9]:
			for pz: float in [zs - 0.9, zn + 0.9]:
				_pillar(Vector3(px, 0, pz))
	for side: String in ["n", "s", "e", "w"]:
		var along_x: bool = side == "n" or side == "s"
		var cuts: Array = gaps.get(side, [])
		for g: float in ([] if open.has(side) else cuts):
			match side:
				"n": _arch(Vector3(g, 0, zn - 0.5), true)
				"s": _arch(Vector3(g, 0, zs + 0.5), true)
				"e": _arch(Vector3(x1 + 0.5, 0, g), false)
				"w": _arch(Vector3(x0 - 0.5, 0, g), false)
		var mid: float = cx if along_x else cz
		var span: float = w if along_x else l
		for off: float in ([-span * 0.25, span * 0.25] if span > 15.0 else [0.0]):
			var at: float = mid + off
			var clear := true
			for g: float in cuts:
				if absf(g - at) < 3.2:
					clear = false
			if not clear:
				continue
			match side:
				"n": _torch(Vector3(at, 3.3, zn + 0.3))
				"s": _torch(Vector3(at, 3.3, zs - 0.3))
				"e": _torch(Vector3(x1 - 0.3, 3.3, at))
				"w": _torch(Vector3(x0 + 0.3, 3.3, at))
		# a banner between the torches
		var clear_mid := span > 15.0
		for g: float in cuts:
			if absf(g - mid) < 3.0:
				clear_mid = false
		if clear_mid:
			match side:
				"n": _banner(Vector3(mid, 0, zn + 0.12), true)
				"s": _banner(Vector3(mid, 0, zs - 0.12), true)
				"e": _banner(Vector3(x1 - 0.12, 0, mid), false)
				"w": _banner(Vector3(x0 + 0.12, 0, mid), false)
	_fill(Vector3(cx, 4.6, cz), maxf(w, l) * 0.85)


func _fill(at: Vector3, reach: float, energy: float = 1.5) -> void:
	var fill := OmniLight3D.new()
	fill.light_color = Color(0.55, 0.85, 0.95)
	fill.light_energy = energy
	fill.omni_range = reach
	fill.omni_attenuation = 0.6
	fill.position = at
	add_child(fill)


func _banner(at: Vector3, along_x: bool) -> void:
	var cloth := Mats.toon(banner_color, {"color2": banner_color.darkened(0.45), "gradient": 1.0, "outline": 0.01, "grain": 0.25, "grain_scale": 6.0})
	var pts := PackedVector3Array([at + Vector3(0, 4.9, 0), at + Vector3(0, 3.8, 0), at + Vector3(0, 2.8, 0), at + Vector3(0, 2.2, 0)])
	_part(self, MeshKit.tube(pts, [Vector2(0.6, 0.02), Vector2(0.6, 0.02), Vector2(0.55, 0.02), Vector2(0.02, 0.01)], 8, Vector3.RIGHT if along_x else Vector3.BACK), cloth, Vector3.ZERO)
	var d := Vector3(0.75, 0, 0) if along_x else Vector3(0, 0, 0.75)
	_part(self, MeshKit.tube(PackedVector3Array([at + Vector3(0, 4.92, 0) - d, at + Vector3(0, 4.92, 0) + d]), [0.045, 0.045], 8), _gold, Vector3.ZERO)
	_part(self, MeshKit.ring(0.22, 0.22, Vector2(0.03, 0.03), 16), _gold, at + Vector3(0, 3.9, 0)).rotation = Vector3(PI / 2.0, 0, 0) if along_x else Vector3(0, 0, PI / 2.0)


## Jamb columns and an arch on both faces of a doorway.
func _arch(pos: Vector3, along_x: bool) -> void:
	var holder := Node3D.new()
	holder.position = pos
	holder.rotation.y = 0.0 if along_x else PI / 2.0
	add_child(holder)
	for az: float in [0.66, -0.66]:
		for sx: float in [-1.0, 1.0]:
			_part(holder, MeshKit.column([[0.0, 0.34, 0.34], [0.25, 0.26, 0.26], [3.05, 0.24, 0.24], [3.3, 0.33, 0.33]], 10), _trim, Vector3(sx * 2.25, 0, az))
		var arch := PackedVector3Array()
		var radii: Array = []
		for k in 11:
			var a: float = PI * k / 10.0
			arch.append(Vector3(-cos(a) * 2.25, 3.3 + sin(a) * 1.15, az))
			radii.append(0.27)
		_part(holder, MeshKit.tube(arch, radii, 8, Vector3.BACK), _trim, Vector3.ZERO)
		_part(holder, MeshKit.gem(6, 0.5, 0.9, 0.9, 0.08), _gold, Vector3(0, 4.48, az), Vector3(0.5, 0.6, 0.3))


## A short passage joining two rooms. a and b are the edges of the two rooms' floors (same x or same z).
func _link(a: Vector3, b: Vector3) -> void:
	var mid: Vector3 = (a + b) * 0.5
	var len: float = a.distance_to(b)
	var along_x: bool = absf(a.x - b.x) > absf(a.z - b.z)
	_block(Vector3(len, 1.0, 4.0) if along_x else Vector3(4.0, 1.0, len), mid + Vector3(0, -0.5, 0), _stone_dark)
	if len > 2.05:
		for s: float in [-2.5, 2.5]:
			_block(Vector3(len - 2.0, H, 1.0) if along_x else Vector3(1.0, H, len - 2.0), mid + (Vector3(0, H * 0.5, s) if along_x else Vector3(s, H * 0.5, 0)), _stone_dark)
		_block(Vector3(len - 2.0, 0.4, 4.0) if along_x else Vector3(4.0, 0.4, len - 2.0), mid + Vector3(0, 3.9, 0), _roof, false)


## Still water filling a pit: a surface, a dark bed, and masonry sides down to it.
func _pool(x0: float, x1: float, zs: float, zn: float, surface: float = WATER) -> void:
	var cx: float = (x0 + x1) * 0.5
	var cz: float = (zs + zn) * 0.5
	_block(Vector3(x1 - x0, 0.1, zs - zn), Vector3(cx, surface, cz), _water, false)
	_block(Vector3(x1 - x0, 1.0, zs - zn), Vector3(cx, surface - 4.0, cz), _stone_dark, false)
	_wall(x0 - 1.0, x1 + 1.0, zn - 0.48, true, surface - 4.5, -0.04)
	_wall(x0 - 1.0, x1 + 1.0, zs + 0.48, true, surface - 4.5, -0.04)
	_wall(zn, zs, x0 - 0.48, false, surface - 4.5, -0.04)
	_wall(zn, zs, x1 + 0.48, false, surface - 4.5, -0.04)
	_pools.append([Rect2(x0, zn, x1 - x0, zs - zn), surface - 0.6])
	var glow := OmniLight3D.new()
	glow.light_color = Color(0.2, 0.8, 0.9)
	glow.light_energy = 1.2
	glow.omni_range = maxf(x1 - x0, zs - zn) * 0.7
	glow.position = Vector3(cx, surface + 1.0, cz)
	add_child(glow)


## A round stone pile standing out of the water; `top` is the middle of its walking surface.
func _pile(top: Vector3, r: float, ringed: bool = true) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = top
	_part(body, MeshKit.column([[-7.0, r * 0.72, r * 0.72], [-0.5, r * 0.83, r * 0.83], [-0.25, r * 1.05, r * 1.05], [0.0, r, r]], 14), _trim, Vector3.ZERO)
	if ringed:
		_part(body, MeshKit.ring(r * 0.82, r * 0.82, Vector2(0.08, 0.02), 24), _gold, Vector3(0, 0.02, 0))
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = r
	cyl.height = 7.0
	cs.shape = cyl
	cs.position.y = -3.5
	body.add_child(cs)
	add_child(body)
	return body


## Iron bars across a doorway that can be let down into the floor.
func _gate(pos: Vector3, along_x: bool) -> Node3D:
	_grate(pos + Vector3(0, 1.8, 0), Vector3(4.0, 3.6, 0.3) if along_x else Vector3(0.3, 3.6, 4.0))
	return _root.get_child(_root.get_child_count() - 1) as Node3D


func _drop_gate(g: Node3D) -> void:
	Sfx.play("stone", -6.0, 1.3)
	create_tween().tween_property(g, "position:y", g.position.y - 4.0, 1.0).set_trans(Tween.TRANS_SINE)


func _switch(pos: Vector3) -> CrystalSwitch:
	var c := CrystalSwitch.new()
	c.position = pos
	add_child(c)
	return c


## A standing slab with a bronze plate. yaw 0 = the plate faces +Z (south).
func _plaque(pos: Vector3, yaw: float, text: String, prompt: String = "Read the plaque", big: bool = false) -> Interactable:
	var holder := StaticBody3D.new()
	holder.position = pos
	holder.rotation.y = yaw
	add_child(holder)
	var size := Vector3(1.6, 2.0, 0.35) if big else Vector3(1.1, 1.3, 0.3)
	_part(holder, MeshKit.round_box(size, 0.06), _stone_dark, Vector3(0, size.y * 0.5, 0))
	for k in (3 if big else 2):
		_part(holder, MeshKit.round_box(Vector3(size.x * 0.75, 0.1, 0.05), 0.02), _gold, Vector3(0, size.y - 0.4 - k * 0.3, size.z * 0.5 + 0.01))
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	cs.position.y = size.y * 0.5
	holder.add_child(cs)
	var it := Interactable.new(prompt, 2.4, func() -> void: GameState.show_message(text))
	it.position = Vector3(0, 1.0, 0.7)
	holder.add_child(it)
	return it


func _hide_chest(c: Chest) -> void:
	c.visible = false
	c.collision_layer = 0
	c._inter.enabled = false


func _show_chest(c: Chest, quiet: bool = false) -> void:
	if c.visible:
		return
	c.visible = true
	c.collision_layer = 1
	c._inter.enabled = not c.taken
	if quiet:
		return
	Sfx.play("item", -8.0, 1.3)
	var y: float = c.position.y
	c.position.y = y + 2.5
	create_tween().tween_property(c, "position:y", y, 0.7).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


func _chest(text: String, pos: Vector3, yaw: float, item: String = "") -> Chest:
	var c := Chest.new(item, text)
	c.position = pos
	c.rotation.y = yaw
	add_child(c)
	return c


## A chest of sunstones that pays out once, however often she comes back down here.
func _coin_chest(flag: String, text: String, pos: Vector3, yaw: float, amount: int) -> Chest:
	var c := _chest(text, pos, yaw)
	if GameState.flags.get(flag, false):
		c.set_opened()
	c.opened.connect(func() -> void:
		GameState.flags[flag] = true
		GameState.add_sunstones(amount))
	return c


func _spawn(kind: String, pos: Vector3) -> Node3D:
	var e: Node3D
	match kind:
		"moth":
			e = Moth.new()
		"brute":
			var b := Cinderling.new()
			b.make_brute()
			e = b
		"stilt":
			e = EliteStilt.new()
			(e as EliteStilt).roam = 6.4
		_:
			e = Cinderling.new()
	e.position = pos
	add_child(e)
	return e


## A dry ledge she is returned to. Unlike Dungeon.zone it knows its height: the undercroft runs beneath
## the upper halls, and standing down there must not count as standing in the room overhead.
func _safe(x0: float, x1: float, zs: float, zn: float, at: Vector3) -> void:
	_safe_zones.append([Rect2(x0, zn, x1 - x0, zs - zn), at, at.y - 0.3])


func _low_safe(x0: float, x1: float, zs: float, zn: float, at: Vector3) -> void:
	_low_zones.append([Rect2(x0, zn, x1 - x0, zs - zn), at])


func _say_once(key: String, x0: float, x1: float, zs: float, zn: float, text: String, low: bool = false) -> void:
	_once.append([key, Rect2(x0, zn, x1 - x0, zs - zn), text, low])


func _needle(at: Vector3) -> void:
	var inlay := Mats.toon(Color(1.0, 0.72, 0.2), {"spec": 0.8, "emission": Color(0.25, 0.12, 0.0), "outline": 0.0})
	var needle := Mats.toon(Color(0.5, 0.9, 1.0), {"emission": Color(0.8, 1.8, 2.4), "outline": 0.0})
	_part(self, MeshKit.ring(1.0, 1.0, Vector2(0.07, 0.02), 28), inlay, at)
	_part(self, MeshKit.tube(PackedVector3Array([at + Vector3(0, 0.01, 0.8), at + Vector3(0, 0.01, -1.5)]), [Vector2(0.16, 0.025), Vector2(0.02, 0.02)], 6, Vector3.UP), needle, Vector3.ZERO)
	_part(self, MeshKit.gem(4, 0.5, 0.9, 0.9, 0.1), needle, at + Vector3(0, 0.08, -1.7), Vector3(0.25, 0.14, 0.4))


# ------------------------------------------------------------------ 1, 2. the drowned stair and its treasury

func _build_entry() -> void:
	_shell(-6, 6, 2, -10, {"n": [0.0], "w": [-4.0]})
	_safe(-6, 6, 2, -10, Vector3(0, 0.3, -2.0))
	var leave := Interactable.new("Climb back to the island", 2.6, func() -> void: get_tree().call_group("main", "goto", "field"))
	leave.position = Vector3(0, 1.0, 1.6)
	add_child(leave)
	_block(Vector3(4.0, 4.0, 0.3), Vector3(0, 2.0, 1.95), Mats.toon(Color(0.7, 0.9, 1.0), {"emission": Color(0.8, 1.2, 1.6), "outline": 0.0}), false)
	_plaque(Vector3(4.2, 0, -8.6), -0.5, "MIRRORMERE SHRINE\n\nFour keep watch. Four bells keep the tide. Two halls keep one flame. One warden keeps the rest.\n\nShe who went down into this water left her fire here, for whoever she would be next.")
	pots([Vector3(-2.7, 0, -9.0), Vector3(-3.6, 0, -9.2), Vector3(4.3, 0, 0.1), Vector3(-4.8, 0, 0.4)])
	_needle(Vector3(0, 0.02, -5.5))
	# the stair she came down: wet steps climbing into the light
	for k in 4:
		_block(Vector3(4.0, 0.3 + k * 0.3, 0.36), Vector3(0, (0.3 + k * 0.3) * 0.5, 0.8 + k * 0.35), _trim)
	_link(Vector3(0, 0, -10), Vector3(0, 0, -14))
	# the treasury: bars, and three wicks before them that only a burst can light together
	_link(Vector3(-10, 0, -4), Vector3(-6, 0, -4))
	_shell(-20, -10, 1, -9, {"e": [-4.0]}, true, false)
	for q: Vector2 in [Vector2(-1, 1), Vector2(-1, -1)]:
		deeps.cut_corner(-20, 1.0 if q.y > 0.0 else -9.0, q.x, q.y, 2.4)
	_safe(-20, -10, 1, -9, Vector3(-13, 0.3, -4.0))
	_treasury_gate = _gate(Vector3(-6.5, 0, -4), false)
	deeps.build_wicks("treasury", Vector3(-3.2, 0, -4.0), _treasury_gate)
	_plaque(Vector3(-5.3, 0, -7.4), 0.5, ShrineDeeps.T_WICKS)
	_treasury_chest = _coin_chest("shrine_treasury", "The keepers' offering-box. Inside: a ZENITH SUNSTONE, worth fifty.", Vector3(-15, 0, -7.6), 0.0, 50)
	pots([Vector3(-16.6, 0, 0.2), Vector3(-15.7, 0, 0.3), Vector3(-11.5, 0, -8.0), Vector3(-19.2, 0, -4.6), Vector3(-11.4, 0, -0.4)])
	# what the keepers were given, and never spent
	var coin := Mats.toon(Color(1.0, 0.78, 0.25), {"spec": 1.0, "emission": Color(0.35, 0.2, 0.0), "outline": 0.008})
	for heap: Array in [[Vector3(-12.6, 0, -6.4), 0.7], [Vector3(-18.9, 0, -2.4), 1.0], [Vector3(-19.0, 0, -6.2), 0.8], [Vector3(-11.3, 0, -2.0), 0.6]]:
		var hp: Vector3 = heap[0]
		var hs: float = heap[1]
		_part(self, MeshKit.blob(int(hp.x * 7.0), 0.22, 2.4, 0.5), coin, hp, Vector3(hs, hs * 0.45, hs))
		for k in 5:
			_part(self, MeshKit.column([[0.0, 0.09, 0.09], [0.025, 0.09, 0.09]], 10), coin, hp + Vector3(_rng.randf_range(-1.0, 1.0) * hs, 0.01, _rng.randf_range(-1.0, 1.0) * hs))
	for bx: float in [-16.7, -13.3]:
		_block(Vector3(0.7, 0.6, 0.7), Vector3(bx, 0.3, -8.3), _trim)
		_part(self, MeshKit.column([[0.0, 0.10, 0.10], [0.25, 0.05, 0.05], [0.32, 0.22, 0.22], [0.42, 0.26, 0.26]], 12), _gold, Vector3(bx, 0.6, -8.3))
	_spawn("cinderling", Vector3(-14, 0.3, -1.5))
	_spawn("cinderling", Vector3(-16.5, 0.3, -6.0))


# ------------------------------------------------------------------ 3. the four watchers (the hub)

func _build_hub() -> void:
	_shell(-10, 10, -14, -34, {"s": [0.0], "n": [0.0], "e": [-24.0], "w": [-24.0]}, true, false)
	for q: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
		deeps.cut_corner(10.0 * q.x, -14.0 if q.y > 0.0 else -34.0, q.x, q.y, 3.4)
	_safe(-10, 10, -14, -34, Vector3(0, 0.3, -16.0))
	_door_watch = door_at(Vector3(0, 0, -34.5), true, true)
	_door_west = door_at(Vector3(-10.5, 0, -24), false, true)
	var knock := Interactable.new("Try the door", 2.6, Callable())
	knock.position = Vector3(-9.0, 1.0, -24)
	add_child(knock)
	knock.action = func() -> void: GameState.show_message("It does not move. Something heavy is dropped across it on the far side.")
	_bar = knock
	_plaque(Vector3(0, 0, -18.0), 0.0, RIDDLE, "Read the tablet", true).get_parent().name = "Tablet"
	_compass(Vector3(0, 0.02, -24.0))
	_watcher("heron", Vector3(-5.5, 0, -20.0), 3)
	_watcher("frog", Vector3(5.5, 0, -20.0), 0)
	_watcher("fish", Vector3(-5.5, 0, -28.0), 2)
	_watcher("owl", Vector3(5.5, 0, -28.0), 1)
	_hub_statue = warp_statue(Vector3(7.6, 0, -16.2), PI, "Let the stone bird carry you to the Long Water", Vector3(17.5, 0.3, -121.0))
	_hub_statue.enabled = false
	_link(Vector3(10, 0, -24), Vector3(14, 0, -24))
	_link(Vector3(-14, 0, -24), Vector3(-10, 0, -24))
	_link(Vector3(0, 0, -34), Vector3(0, 0, -38))


func _compass(at: Vector3) -> void:
	var inlay := Mats.toon(Color(1.0, 0.72, 0.2), {"spec": 0.8, "emission": Color(0.25, 0.12, 0.0), "outline": 0.0})
	_part(self, MeshKit.ring(3.0, 3.0, Vector2(0.10, 0.02), 48), inlay, at)
	for k in 4:
		var a: float = TAU * k / 4.0
		_part(self, MeshKit.tube(PackedVector3Array([at + Vector3(cos(a) * 0.4, 0, sin(a) * 0.4), at + Vector3(cos(a) * 2.9, 0, sin(a) * 2.9)]), [Vector2(0.16, 0.02), Vector2(0.02, 0.02)], 6, Vector3.UP), inlay, Vector3.ZERO)
	# the north needle: long, bright, pointing at -Z
	var needle := Mats.toon(Color(0.5, 0.9, 1.0), {"emission": Color(0.8, 1.8, 2.4), "outline": 0.0})
	_part(self, MeshKit.tube(PackedVector3Array([at + Vector3(0, 0.01, 0.2), at + Vector3(0, 0.01, -4.2)]), [Vector2(0.28, 0.025), Vector2(0.02, 0.02)], 6, Vector3.UP), needle, Vector3.ZERO)
	_part(self, MeshKit.gem(4, 0.5, 0.9, 0.9, 0.1), needle, at + Vector3(0, 0.1, -4.6), Vector3(0.4, 0.2, 0.6))


func _watcher(id: String, pos: Vector3, facing: int) -> void:
	_block(Vector3(1.5, 0.7, 1.5), pos + Vector3(0, 0.35, 0), _stone_dark)
	var st := StaticBody3D.new()
	st.position = pos + Vector3(0, 0.7, 0)
	st.rotation.y = facing * PI / 2.0
	add_child(st)
	var jade := Mats.toon(Color(0.42, 0.72, 0.62), {"outline": 0.02, "spec": 0.6, "rim": 0.6})
	var eye := Mats.toon(Color(1.0, 0.8, 0.3), {"emission": Color(1.6, 1.0, 0.2), "outline": 0.0})
	match id:
		"heron":
			_part(st, MeshKit.column([[0.0, 0.05, 0.05], [0.9, 0.05, 0.05]], 6), jade, Vector3(0.08, 0, 0))
			_part(st, MeshKit.column([[0.0, 0.05, 0.05], [0.9, 0.05, 0.05]], 6), jade, Vector3(-0.08, 0, 0))
			_part(st, _ball, jade, Vector3(0, 1.15, -0.05), Vector3(0.26, 0.34, 0.40))
			_part(st, MeshKit.tube(MeshKit.bezier(Vector3(0, 1.3, 0.2), Vector3(0, 1.7, 0.45), Vector3(0, 1.9, 0.1), Vector3(0, 2.15, 0.28), 8), [0.09, 0.07, 0.06, 0.06, 0.06, 0.06, 0.07, 0.09, 0.10], 8), jade, Vector3.ZERO)
			_part(st, MeshKit.tube(PackedVector3Array([Vector3(0, 2.15, 0.32), Vector3(0, 2.08, 0.95)]), [0.06, 0.01], 6), eye, Vector3.ZERO)
		"frog":
			_part(st, MeshKit.blob(21, 0.12, 1.2, 0.5), jade, Vector3(0, 0.42, 0), Vector3(0.62, 0.48, 0.66))
			for sx: float in [1.0, -1.0]:
				_part(st, _ball, jade, Vector3(sx * 0.26, 0.86, 0.34), Vector3(0.17, 0.17, 0.17))
				_part(st, _ball, eye, Vector3(sx * 0.26, 0.88, 0.47), Vector3(0.09, 0.09, 0.06))
				_part(st, _ball, jade, Vector3(sx * 0.52, 0.16, 0.30), Vector3(0.20, 0.12, 0.30))
		"fish":
			_part(st, MeshKit.column([[0.0, 0.22, 0.22], [0.5, 0.08, 0.08]], 8), jade, Vector3.ZERO)
			_part(st, _ball, jade, Vector3(0, 0.95, 0.05), Vector3(0.20, 0.36, 0.72))
			_part(st, MeshKit.tube(PackedVector3Array([Vector3(0, 0.95, -0.6), Vector3(0, 0.95, -1.1)]), [Vector2(0.03, 0.06), Vector2(0.03, 0.42)], 6, Vector3.RIGHT), jade, Vector3.ZERO)
			_part(st, MeshKit.tube(PackedVector3Array([Vector3(0, 1.25, 0.1), Vector3(0, 1.55, -0.25)]), [Vector2(0.03, 0.22), Vector2(0.02, 0.04)], 6, Vector3.RIGHT), jade, Vector3.ZERO)
			for sx: float in [1.0, -1.0]:
				_part(st, _ball, eye, Vector3(sx * 0.17, 1.02, 0.50), Vector3(0.06, 0.07, 0.07))
		"owl":
			_part(st, MeshKit.blob(31, 0.10, 1.2, 0.3), jade, Vector3(0, 0.62, 0), Vector3(0.46, 0.64, 0.42))
			_part(st, _ball, jade, Vector3(0, 1.32, 0.02), Vector3(0.38, 0.34, 0.34))
			for sx: float in [1.0, -1.0]:
				_part(st, _ball, eye, Vector3(sx * 0.16, 1.36, 0.30), Vector3(0.13, 0.13, 0.06))
				_part(st, MeshKit.column([[0.0, 0.08, 0.06], [0.26, 0.01, 0.01]], 6), jade, Vector3(sx * 0.24, 1.58, 0.0))
			_part(st, MeshKit.tube(PackedVector3Array([Vector3(0, 1.28, 0.33), Vector3(0, 1.18, 0.46)]), [0.05, 0.01], 6), eye, Vector3.ZERO)
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.6
	cyl.height = 1.6
	cs.shape = cyl
	cs.position.y = 0.8
	st.add_child(cs)
	var it := Interactable.new("Turn the %s" % id, 2.6, func() -> void: _turn(id))
	it.position = pos + Vector3(0, 1.4, 0)
	add_child(it)
	_watchers[id] = {"node": st, "facing": facing, "turns": facing, "inter": it}


func _turn(id: String) -> void:
	if _door_watch.position.y < 0.0:
		return
	var w: Dictionary = _watchers[id]
	w["facing"] = (int(w["facing"]) + 1) % 4
	w["turns"] = int(w["turns"]) + 1
	var node: Node3D = w["node"]
	# always toward the exact quarter-turn: a second press mid-turn must not leave it askew
	create_tween().tween_property(node, "rotation:y", int(w["turns"]) * PI / 2.0, 0.3).set_trans(Tween.TRANS_SINE)
	Sfx.play("stone", -10.0, 1.8)
	_turns += 1
	var content := 0
	for k: String in _watchers:
		if int(_watchers[k]["facing"]) == int(VIGIL[k]):
			content += 1
	if content < 4:
		# every so often she is told how many of them are satisfied
		if _turns % 5 == 0:
			GameState.show_message(["Stone settles on stone. Not one of the four seems easy where it stands.", "Stone settles on stone. ONE of the four has stopped fretting. The other three have not.", "Stone settles on stone. TWO of the four stand easy. Two do not.", "Stone settles on stone. THREE of the four stand easy. One does not."][content])
		return
	for k: String in _watchers:
		(_watchers[k]["inter"] as Interactable).enabled = false
	_move_door(_door_watch, true)
	mark("watchers")
	GameState.show_message("Each watcher finds its vigil. Somewhere below, water begins to move.")


func _lift_bar() -> void:
	if not _bar.enabled:
		return
	_bar.enabled = false
	_bar_lever.enabled = false
	_move_door(_door_west, true)
	mark("bar")
	GameState.show_message("You heave the bar out of its brackets. The door to the hall of the watchers grinds open: the long way round is now a short one.")


# ------------------------------------------------------------------ 4, 10. the hall of the lamp, and its reflection

## side = 1: the eastern hall, where three lamps have always burned. side = -1: the western, dark until she lights it.
func _build_lamp_hall(side: float) -> void:
	var east: bool = side > 0.0
	var xa: float = minf(14.0 * side, 32.0 * side)
	var xb: float = maxf(14.0 * side, 32.0 * side)
	_shell(xa, xb, -15, -33, {("w" if east else "e"): [-24.0], "n": [16.0 * side], ("e" if east else "none"): [-22.4]}, false, false, ["e"] if east else [])
	if east:
		deeps.walls(14, 32, -15, -33, 0.0, H, {"e": [[-22.4, 2.9, 3.0]]}, ["e"], -2.6)
	_block(Vector3(4.0, 1.0, 18.0), Vector3(16.0 * side, -0.5, -24.0), _stone)
	_pool(minf(18.0 * side, 32.0 * side), maxf(18.0 * side, 32.0 * side), -15, -33)
	_safe(minf(14.0 * side, 18.0 * side), maxf(14.0 * side, 18.0 * side), -15, -33, Vector3(16.0 * side, 0.3, -26.5))
	_needle(Vector3(16.0 * side, 0.02, -19.5))
	for i in LAMPS.size():
		var spec: Array = LAMPS[i]
		var dx: float = spec[0]
		var z: float = spec[1]
		var pos := Vector3((18.0 + dx) * side, 0, z)
		_pile(pos, 0.8, false)
		var lamp := ShrineLamp.new()
		lamp.position = pos
		add_child(lamp)
		if east:
			lamp.fixed = true
			lamp.set_lit(LAMPS_LIT.has(i))
			_lamps_east.append(lamp)
		else:
			lamp.kindled.connect(_on_lamp.bind(i))
			_lamps_west.append(lamp)
	_plaque(Vector3(14.45 * side, 0, -29.5), PI / 2.0 * side, LAMP_EAST if east else LAMP_WEST)
	pots([Vector3(15.0 * side, 0, -16.0), Vector3(15.9 * side, 0, -15.8), Vector3(15.0 * side, 0, -32.0)])
	if east:
		_spawn("cinderling", Vector3(16.5, 0.3, -17.5))
		_spawn("cinderling", Vector3(15.5, 0.3, -30.5))
		_link(Vector3(16, 0, -33), Vector3(16, 0, -37))
		_say_once("lamp_e", 14, 18, -17, -31, "Flick: \"Three lit, two dark. Somebody left those burning on purpose. Remember which - you always say you'll remember which.\"")
	else:
		_spawn("cinderling", Vector3(-16.5, 0.3, -18.5))
		_spawn("moth", Vector3(-20, 3.0, -22))
		_link(Vector3(-16, 0, -33), Vector3(-16, 0, -37))
		_bar_lever = Interactable.new("Lift the bar from the door", 2.8, _lift_bar)
		_bar_lever.position = Vector3(-13.6, 1.0, -24)
		add_child(_bar_lever)
		_block(Vector3(0.3, 0.3, 4.4), Vector3(-11.1, 1.5, -24), _trim, false)
		_boss_chest = key_chest(Vector3(-16, 0, -16.6), 0.0, true, "bk")
		_hide_chest(_boss_chest)
		_say_once("lamp_w", -18, -14, -17, -31, "Flick: \"Oh! It's the lamp room again. Only backwards. Like looking at it in a puddle.\"")


func _on_lamp(i: int) -> void:
	if _lamps_done:
		return
	if not LAMPS_LIT.has(i):
		_lamp_fails += 1
		var tw := create_tween()
		tw.tween_interval(0.7)
		tw.tween_callback(func() -> void:
			Sfx.play("stone", -6.0, 2.0)
			for l in _lamps_west:
				l.set_lit(false))
		GameState.show_message("The lamp catches - and the mere breathes out. Cold comes up off the water, and every flame in the hall goes dark.\n\nThat is not how the other hall burns.")
		if _lamp_fails == 1:
			GameState.show_message("Flick: \"I DID look, actually. Over there it was: the near one at the south end, the far one next to it, and the farthest one of all, up past the middle. The other two were dark.\"")
		if _lamp_fails == 2:
			GameState.show_message("Flick: \"South is still south in a mirror, Ember. North is still north. It's only the left and the right that swap.\"")
		return
	for k in LAMPS_LIT:
		if not _lamps_west[k].lit:
			return
	_lamps_done = true
	_show_chest(_boss_chest)
	mark("lamps")
	GameState.show_message("Three flames in the west, as in the east. For a moment the two halls are one hall, seen from both sides of the water.\n\nAt the end of the walk, something rises out of the floor.")


# ------------------------------------------------------------------ 5, 6. the reed gallery and the heron's nook

func _build_reeds() -> void:
	_shell(14, 32, -37, -53, {"s": [16.0], "e": [-45.0]}, true, false)
	for q: Vector2 in [Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1)]:
		deeps.cut_corner(32.0 if q.x > 0.0 else 14.0, -37.0 if q.y > 0.0 else -53.0, q.x, q.y, 2.2)
	_safe(14, 32, -37, -53, Vector3(18.0, 0.3, -41.0))
	_reed_door = door_at(Vector3(16, 0, -36.5), true, false)
	_reed_chest = key_chest(Vector3(23, 0, -46.0), 0.0, false, "k_reed")
	_hide_chest(_reed_chest)
	fight_pots("reeds", [Vector3(30.5, 0, -38.5), Vector3(29.6, 0, -38.3), Vector3(30.7, 0, -50.4), Vector3(15.6, 0, -39.4), Vector3(23.0, 0, -52.2)], func() -> int: return _reed_state)
	# reeds, standing in stone troughs along the walls
	var reed := Mats.toon(Color(0.30, 0.52, 0.30), {"color2": Color(0.62, 0.58, 0.30), "gradient": 1.0, "outline": 0.008})
	for spot: Vector3 in [Vector3(20, 0, -52.2), Vector3(26, 0, -52.2), Vector3(22, 0, -37.8), Vector3(27, 0, -37.8)]:
		_block(Vector3(3.0, 0.5, 0.9), spot + Vector3(0, 0.25, 0), _trim)
		for k in 9:
			var bx: float = -1.3 + k * 0.32
			var top := Vector3(bx + _rng.randf_range(-0.2, 0.2), _rng.randf_range(1.6, 2.6), _rng.randf_range(-0.15, 0.15))
			_part(self, MeshKit.tube(MeshKit.bezier(Vector3(bx, 0.4, 0), Vector3(bx, 1.0, 0), top * Vector3(1, 0.7, 1), top, 5), [0.035, 0.03, 0.03, 0.025, 0.02, 0.01], 5), reed, spot)
	# a crystal at one end, a gate at the other, and not long between its ring and the gate's fall
	_timed_gate = door_at(Vector3(32.5, 0, -45), false, true)
	_timed_switch = _switch(Vector3(16.6, 0, -50.4))
	_timed_switch.struck.connect(func() -> void:
		if _timed <= 0.0:
			_move_door(_timed_gate, true)
		_timed = 6.0)
	# and one on the far side, so the gate can never shut her in
	_switch(Vector3(37.0, 0, -51.6)).struck.connect(func() -> void:
		if _timed <= 0.0:
			_move_door(_timed_gate, true)
		_timed = 6.0)
	_link(Vector3(32, 0, -45), Vector3(36, 0, -45))
	# the nook: a long glide, or two shorter ones by way of the pile
	_shell(36, 52, -37, -53, {"w": [-45.0], "s": [49.5]}, false, false)
	_block(Vector3(5.0, 1.0, 3.6), Vector3(49.5, -0.5, -38.8), _stone)
	_block(Vector3(5.0, 6.0, 3.6), Vector3(49.5, -4.0, -38.8), _stone_dark, false)
	_safe(47, 52, -37, -40.6, Vector3(49.5, 0.3, -38.4))
	_block(Vector3(4.0, 1.0, 16.0), Vector3(38, -0.5, -45), _stone)
	_block(Vector3(7.5, 1.0, 5.5), Vector3(48.25, -0.5, -50.25), _stone)
	_block(Vector3(7.5, 6.0, 5.5), Vector3(48.25, -4.0, -50.25), _stone_dark, false)
	_pool(40, 52, -37, -53)
	_pile(Vector3(44.3, 0, -44.0), 1.5)
	_safe(36, 40, -37, -53, Vector3(38, 0.3, -45))
	_safe(44.5, 52, -47.5, -53, Vector3(47, 0.3, -50.5))
	_nook_chest = _chest("Inside, wrapped in a heron's feather gone grey with age: an EMBER SHARD.", Vector3(50.2, 0, -50.5), -PI / 2.0, "shrine_shard")
	_nook_chest.opened.connect(func() -> void: GameState.add_shard())
	pots([Vector3(50.6, 0, -48.4), Vector3(50.8, 0, -52.2), Vector3(37.0, 0, -38.4)])
	_spawn("moth", Vector3(44, 3.0, -46))


func _start_reeds() -> void:
	_reed_state = 1
	_move_door(_reed_door, false)
	for q: Array in [["cinderling", Vector3(20, 0.3, -48)], ["cinderling", Vector3(27, 0.3, -42)], ["moth", Vector3(22, 3.2, -44)], ["moth", Vector3(27, 3.2, -47)], ["stilt", Vector3(24.4, 0.1, -45)]]:
		var kind: String = q[0]
		var at: Vector3 = q[1]
		_reed_foes.append(_spawn(kind, at))
	# it stands among the reeds like something made to stand there, till the small ones are nearly done
	(_reed_foes.back() as EliteStilt).hold_back(_reed_foes.slice(0, 4))


# ------------------------------------------------------------------ 7. the tide cistern, the vestry, and the tide itself

## `rest` = the lowest its deck will go (rafts over a floor settle on it when the water leaves).
func _raft(x: float, z: float, rest: float = -99.0) -> AnimatableBody3D:
	var raft := AnimatableBody3D.new()
	raft.set_meta("rest", rest - 0.25)
	raft.position = Vector3(x, -0.45, z)
	var wood := Mats.toon(Color(0.42, 0.30, 0.18), {"outline": 0.012, "grain": 0.4, "grain_scale": 5.0})
	_part(raft, MeshKit.round_box(Vector3(3.0, 0.5, 3.0), 0.08), wood, Vector3.ZERO)
	for k in 2:
		_part(raft, MeshKit.round_box(Vector3(3.1, 0.12, 0.3), 0.04), _gold, Vector3(0, 0.22, -1.0 + k * 2.0))
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(3.0, 0.5, 3.0)
	cs.shape = sh
	raft.add_child(cs)
	add_child(raft)
	_rafts.append(raft)
	return raft


func _tide_stone(id: String, pos: Vector3) -> void:
	var c := _switch(pos)
	_part(c, MeshKit.ring(0.55, 0.55, Vector2(0.06, 0.05), 20), Mats.toon(Color(0.4, 0.8, 1.0), {"emission": Color(0.4, 1.2, 1.8), "outline": 0.0}), Vector3(0, 0.05, 0))
	c.struck.connect(_toggle_tide)
	_tide_stones[id] = c


## Water that rises and falls with the tide (drawn at its high mark).
func _tide_water(x0: float, x1: float, zs: float, zn: float) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(x1 - x0, 0.1, zs - zn)
	mi.mesh = bm
	mi.material_override = _water
	mi.position = Vector3((x0 + x1) * 0.5, -0.6, (zs + zn) * 0.5)
	_tide_root.add_child(mi)
	_tide_pools.append(Rect2(x0, zn, x1 - x0, zs - zn))


func _toggle_tide() -> void:
	if _tide_busy:
		return
	_tide_busy = true
	_tide_high = not _tide_high
	Sfx.play("stone", -4.0, 0.6)
	var tw := create_tween()
	tw.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tw.tween_interval(1.0)
	tw.tween_method(_set_tide, _tide_off, 0.0 if _tide_high else -TIDE_DROP, 6.0).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func() -> void: _tide_busy = false)
	if _tide_high:
		for f: Variant in _low_foes:
			if is_instance_valid(f):
				(f as Node).queue_free()
		_low_foes.clear()


func _set_tide(off: float) -> void:
	_tide_off = off
	_tide_root.position.y = off
	for r in _rafts:
		r.position.y = maxf(-0.45 + off, float(r.get_meta("rest")))


## Walls of a sunken room, from below its floor up to the upper floor line, with low doorways.
func _low_walls(x0: float, x1: float, zs: float, zn: float, gaps: Dictionary) -> void:
	for side: String in ["n", "s", "e", "w"]:
		var along_x: bool = side == "n" or side == "s"
		var fixed: float = {"n": zn - 0.5, "s": zs + 0.5, "e": x1 + 0.5, "w": x0 - 0.5}[side]
		var a: float = (x0 - 1.0) if along_x else zn - 1.0
		var b: float = (x1 + 1.0) if along_x else zs + 1.0
		var cuts: Array = gaps.get(side, []).duplicate()
		cuts.sort()
		var start: float = a
		for g: float in cuts:
			_wall(start, g - 2.0, fixed, along_x, LOW - 1.0, 0.0)
			_wall(g - 2.0, g + 2.0, fixed, along_x, LOW + 3.2, 0.0)
			start = g + 2.0
		_wall(start, b, fixed, along_x, LOW - 1.0, 0.0)


## A flooded passage of the undercroft running north-south from z = za to z = zb.
func _tunnel(xc: float, za: float, zb: float) -> void:
	var len: float = za - zb
	var mid: float = (za + zb) * 0.5
	_block(Vector3(4.0, 1.0, len), Vector3(xc, LOW - 0.5, mid), _stone_dark)
	for s: float in [-2.5, 2.5]:
		_block(Vector3(1.0, 4.2, len - 2.0), Vector3(xc + s, LOW + 1.6, mid), _stone_dark)
	_block(Vector3(6.0, 0.5, len - 2.0), Vector3(xc, LOW + 3.45, mid), _stone_dark)
	_tide_water(xc - 2.0, xc + 2.0, za, zb)
	var glow := OmniLight3D.new()
	glow.light_color = Color(0.3, 0.9, 1.0)
	glow.light_energy = 1.6
	glow.omni_range = 7.0
	glow.position = Vector3(xc, LOW + 2.4, mid)
	add_child(glow)


func _build_cistern() -> void:
	_shell(-9, 9, -38, -62, {"s": [0.0], "w": [-60.0]}, false, false)
	_block(Vector3(18, 1.0, 4.0), Vector3(0, -0.5, -40), _stone)
	_block(Vector3(18, 1.0, 4.0), Vector3(0, -0.5, -60), _stone)
	_safe(-9, 9, -38, -42, Vector3(0, 0.3, -39.6))
	_safe(-9, 9, -58, -62, Vector3(-4, 0.3, -60.3))
	# the basin: deep, with an arch under the north ledge and the vestry's mouth in the east side
	_block(Vector3(18, 1.0, 16), Vector3(0, -8.5, -50), _stone_dark)
	_wall(-10, 10, -41.5, true, -8, -1)
	_wall(-10, -4, -58.5, true, -8, -1)
	_wall(0, 10, -58.5, true, -8, -1)
	_wall(-4, 0, -58.5, true, -8, LOW - 0.05)
	_wall(-4, 0, -58.5, true, LOW + 3.2, -1)
	_wall(-58, -42, -9.5, false, -8, 0)
	_wall(-58, -51, 9.5, false, -8, 0)
	_wall(-45, -42, 9.5, false, -8, 0)
	_wall(-51, -45, 9.5, false, -8, LOW - 0.05)
	_wall(-51, -45, 9.5, false, -1.1, 0)
	_tide_water(-9, 9, -42, -58)
	_raft(-3.0, -45.5)
	_raft(1.8, -50.0)
	_raft(7.3, -48.0)
	_raft(-2.0, -55.5)
	_tide_stone("south", Vector3(6.5, 0, -40.0))
	_tide_stone("north", Vector3(5.5, 0, -60.8))
	_plaque(Vector3(-5.5, 0, -38.5), PI, TIDE)
	pots([Vector3(-8.0, 0, -38.8), Vector3(8.0, 0, -38.8), Vector3(8.0, 0, -61.0)])
	_spawn("moth", Vector3(-4, 3.2, -50))
	var glow := OmniLight3D.new()
	glow.light_color = Color(0.2, 0.8, 0.9)
	glow.light_energy = 2.0
	glow.omni_range = 16.0
	glow.position = Vector3(0, -2.5, -50)
	add_child(glow)
	_say_once("tide", -9, 9, -38, -42, "Flick: \"See that blue stone? It makes the whole pool go up and down. Don't ask how I know. ...I pecked it once. A long time ago. Possibly several long times ago.\"")
	# the drowned vestry, under the reed gallery: dry only at low water
	_block(Vector3(8, 1.0, 6), Vector3(13, LOW - 0.5, -48), _stone)
	_wall(10, 18, -51.5, true, LOW - 0.5, -1.1)
	_wall(10, 18, -44.5, true, LOW - 0.5, -1.1)
	_wall(-52, -50, 17.5, false, LOW - 0.5, -1.1)
	_wall(-46, -44, 17.5, false, LOW - 0.5, -1.1)
	_wall(-50, -46, 17.5, false, LOW - 0.5, LOW - 0.04)
	# a tall shaft where she comes in (it stands in the dead ground between the cistern and the gallery
	# above, so the camera has room), and a low alcove under the gallery for the chest
	_block(Vector3(5, 0.5, 8), Vector3(15.5, -0.85, -48), _stone_dark)
	_wall(10, 13, -51.5, true, -1.1, 2.2)
	_wall(10, 13, -44.5, true, -1.1, 2.2)
	_wall(-52, -44, 13.5, false, -1.1, 2.2)
	_block(Vector3(5, 0.5, 9), Vector3(11.5, 2.45, -48), _roof, false)
	_block(Vector3(0.5, 0.45, 6.0), Vector3(13.2, -1.3, -48), _trim, false)
	var glim := Mats.toon(Color(0.5, 0.9, 1.0), {"emission": Color(0.5, 1.5, 2.0), "outline": 0.0})
	for z: float in [-50.6, -45.4]:
		# drowned vestments: stone pegs along the walls, a cold light over each
		_block(Vector3(0.5, 2.4, 0.5), Vector3(12.0, LOW + 1.2, z), _trim)
		_part(self, MeshKit.gem(6, 0.5, 0.9, 0.9, 0.1), glim, Vector3(12.0, LOW + 2.75, z), Vector3(0.3, 0.4, 0.3))
	var shaft := OmniLight3D.new()
	shaft.light_color = Color(0.5, 0.9, 1.0)
	shaft.light_energy = 1.6
	shaft.omni_range = 8.0
	shaft.position = Vector3(11.5, 0.6, -48)
	add_child(shaft)
	_tide_water(9, 17, -45, -51)
	_low_safe(9, 17, -45, -51, Vector3(11.5, LOW + 0.3, -48.0))
	_low_safe(-4, 0, -58, -66, Vector3(-2.0, LOW + 0.3, -60.4))
	_low_safe(-4, 0, -80, -84, Vector3(-2.0, LOW + 0.3, -82.0))
	_tide_stone("vestry", Vector3(10.3, LOW, -45.9))
	_vestry_chest = key_chest(Vector3(51.0, 2.7, -73.6), 0.0, false, "k_vestry")      # (at the top of the mill)
	var keep: Node3D = _root
	var low := Node3D.new()
	low.position.y = LOW
	add_child(low)
	_root = low
	pots([Vector3(16.3, 0, -50.4), Vector3(9.8, 0, -50.3)])
	_root = keep
	var lamp := OmniLight3D.new()
	lamp.light_color = Color(0.4, 0.9, 1.0)
	lamp.light_energy = 2.2
	lamp.omni_range = 9.0
	lamp.position = Vector3(13.5, LOW + 2.2, -48)
	add_child(lamp)
	_link(Vector3(-13, 0, -60), Vector3(-9, 0, -60))
	_say_once("vestry", 9, 17, -45, -51, "Flick: \"Three little wicks and a lot of iron. If only SOMEBODY had something that went whoosh. ...I'm sure it'll come up.\"", true)
	# the undercroft passage north, under the ledge, and the lock in it
	_tunnel(-2.0, -58.0, -66.0)
	_lock_span = locked_door(Vector3(-2.0, LOW, -63.4), true, false, "l_span")


# ------------------------------------------------------------------ 12, 13. the bell crypt and the keeper's loft

## A tall room of the undercroft: a sunken floor that floods, and a dry balcony along its east wall with a raft below it.
func _sunken_room(zs: float, zn: float, low_gaps: Dictionary, door_z: float) -> void:
	_shell(-9, 9, zs, zn, {"e": [door_z]}, false, false)
	_low_walls(-9, 9, zs, zn, low_gaps)
	var cz: float = (zs + zn) * 0.5
	var l: float = zs - zn
	_block(Vector3(18, 1.0, l), Vector3(0, LOW - 0.5, cz), _stone)
	_block(Vector3(4.0, -LOW, l), Vector3(7.0, LOW * 0.5, cz), _stone)
	_block(Vector3(0.5, 0.3, l), Vector3(5.1, 0.1, cz), _trim, false)
	_tide_water(-9, 5, zs, zn)
	_low_safe(-9, 5, zs, zn, Vector3(-0.5, LOW + 0.3, zs - 3.0))
	var lift: AnimatableBody3D = _raft(3.3, door_z, LOW + 0.2)
	# so that it reads as a lift: a lantern post on the raft, and a ladder of bright chevrons up the
	# balcony wall behind it, pointing at the door it rises to
	var bright := Mats.toon(Color(0.5, 0.9, 1.0), {"emission": Color(0.7, 1.7, 2.3), "outline": 0.0})
	_part(lift, MeshKit.column([[0.25, 0.09, 0.09], [1.5, 0.06, 0.06]], 8), _trim, Vector3(1.2, 0, -1.2))
	_part(lift, MeshKit.gem(6, 0.5, 0.9, 0.9, 0.1), bright, Vector3(1.2, 1.7, -1.2), Vector3(0.22, 0.3, 0.22))
	var lantern := OmniLight3D.new()
	lantern.light_color = Color(0.5, 0.9, 1.0)
	lantern.light_energy = 1.4
	lantern.omni_range = 5.0
	lantern.position = Vector3(1.2, 1.8, -1.2)
	lift.add_child(lantern)
	for k in 5:
		var y: float = LOW + 0.9 + k * 0.75
		_part(self, MeshKit.tube(PackedVector3Array([Vector3(4.96, y, door_z - 0.55), Vector3(4.96, y + 0.35, door_z), Vector3(4.96, y, door_z + 0.55)]), [0.06, 0.07, 0.06], 6), bright, Vector3.ZERO)
	_safe(5, 9, zs, zn, Vector3(7.2, 0.3, door_z))
	_fill(Vector3(-2, LOW + 2.5, cz), 14.0, 1.3)


func _build_crypt() -> void:
	_sunken_room(-66, -80, {"s": [-2.0], "n": [-2.0], "w": [-77.9]}, -70.0)
	_tide_stone("crypt_low", Vector3(3.3, LOW, -73.3))
	_tide_stone("crypt_high", Vector3(7.5, 0, -78.6))
	# four bells along the west wall, not hung in order of size
	var sizes: Array[float] = [0.55, 0.75, 1.0, 1.3]
	var tones: Array[float] = [2.0, 1.5, 1.1, 0.72]
	var hung: Array[int] = [2, 0, 3, 1]          # south to north
	_bells.resize(4)
	for k in 4:
		var which: int = hung[k]
		var bell := ShrineBell.new(which, sizes[which], tones[which])
		bell.position = Vector3(-6.6, LOW, -67.9 - k * 2.5)
		add_child(bell)
		bell.rung.connect(_on_bell)
		_bells[which] = bell
	_crypt_plaque = _plaque(Vector3(1.6, LOW, -66.45), 0.0, "")
	(_crypt_plaque.get_parent() as Node3D).rotation.y = PI
	# once she has read the tablet, the plaque down here keeps it for her
	_crypt_plaque.action = _read_crypt
	_bell_chest = key_chest(Vector3(-1.5, LOW, -73.0), PI / 2.0, false, "k_bell")
	_hide_chest(_bell_chest)
	_tunnel(-2.0, -80.0, -84.0)
	_link(Vector3(9, 0, -70), Vector3(14, 0, -70))
	_say_once("lift", -4, 6, -66, -76, "Flick: \"There's a raft sat on the floor over there, under that door halfway up the wall. Rafts float, Ember. All it wants is water under it - and you on top.\"", true)


func _on_bell(which: int) -> void:
	if _bells_done:
		return
	if which == BELL_ORDER[_bell_progress]:
		_bell_progress += 1
		if _bell_progress == BELL_ORDER.size():
			_bells_done = true
			_show_chest(_bell_chest)
			mark("bells")
			GameState.show_message("Drop, brook, river, mere - and the drop again. The last note hangs in the wet air a long time.\n\nIn the middle of the crypt floor, a chest stands where there was none.")
		return
	var got: int = _bell_progress
	_bell_progress = 1 if which == BELL_ORDER[0] else 0
	_bell_fails += 1
	Sfx.play("hurt", -10.0, 0.5)
	GameState.show_message("The bells shiver and fall silent. That is not the round.\n\n" + ["It does not begin there. It begins as the smallest thing there is.", "The first stroke was right. The second was not.", "Two strokes were right. The third was not.", "Three strokes were right. The fourth was not.", "Four strokes were right, and the last was not. Every tide remembers how it began."][got])
	if _bell_fails == 3:
		GameState.show_message("Flick: \"Smallest bell, highest voice. And it goes little, bigger, bigger, BIGGEST - then the little one again. I don't know why I know that.\"")


## The crypt's plaque. Before the loft it sends her there; after it, it saves her the climb.
func _read_crypt() -> void:
	if done("round_read"):
		GameState.show_message("THE BELL CRYPT\n\nYou remember the tablet upstairs:\n\nThe one drop, high and thin. The brook. The river. The mere, one deep word. Then the one drop again.\n\nFive strokes. The smaller the bell, the higher its voice.")
	else:
		GameState.show_message("THE BELL CRYPT\n\nFour bells called the tide home, and there was one right way to ring them.\n\nThe keeper wrote the round on a tablet and carried it upstairs, out of the wet.")


func _build_loft() -> void:
	_shell(14, 32, -58, -75, {"w": [-70.0], "e": [-71.0]}, true, false, ["e"])
	deeps.walls(14, 32, -58, -75, 0.0, H, {"e": [[-71.0, 2.7, 3.2]]}, ["e"])
	for q: Vector2 in [Vector2(-1, 1), Vector2(1, 1)]:
		deeps.cut_corner(14.0 if q.x < 0.0 else 32.0, -58.0, q.x, q.y, 3.0)
	_safe(14, 32, -58, -75, Vector3(17.0, 0.3, -70.0))
	_plaque(Vector3(29.0, 0, -66.5), -PI / 2.0, ROUND, "Read the keeper's tablet", true).action = func() -> void:
		mark("round_read")
		GameState.show_message(ROUND)
	# the keeper's things: shelves, a table, a great many pots
	var wood := Mats.toon(Color(0.36, 0.26, 0.17), {"outline": 0.012, "grain": 0.4, "grain_scale": 6.0})
	var scroll_cols: Array[Color] = [Color(0.86, 0.80, 0.62), Color(0.55, 0.20, 0.16), Color(0.20, 0.40, 0.52), Color(0.80, 0.66, 0.30)]
	for z: float in [-58.4, -74.6]:
		var out: float = 1.0 if z < -66.0 else -1.0          # which way the shelves face into the room
		_block(Vector3(5.2, 3.2, 0.25), Vector3(24, 1.6, z - out * 0.15), wood)
		for x: float in [21.4, 24.0, 26.6]:
			_block(Vector3(0.14, 3.2, 0.7), Vector3(x, 1.6, z + out * 0.2), wood, false)
		_block(Vector3(5.2, 0.9, 0.7), Vector3(24, 0.45, z + out * 0.2), wood)
		for y: float in [0.95, 1.75, 2.55, 3.2]:
			_block(Vector3(5.4, 0.1, 0.8), Vector3(24, y, z + out * 0.2), wood, false)
		# the keeper's scrolls and jars
		for row in 3:
			for k in 11:
				if _rng.randf() < 0.25:
					continue
				var sx: float = 21.7 + k * 0.46 + _rng.randf_range(-0.05, 0.05)
				var sy: float = 1.0 + row * 0.8
				var col: Color = scroll_cols[_rng.randi() % 4]
				if _rng.randf() < 0.7:
					_part(self, MeshKit.column([[0.0, 0.07, 0.07], [0.55, 0.07, 0.07]], 8), Mats.toon(col, {"outline": 0.008}), Vector3(sx, sy + 0.08, z + out * 0.0)).rotation.x = out * PI / 2.0
				else:
					_part(self, MeshKit.column([[0.0, 0.09, 0.09], [0.16, 0.14, 0.14], [0.30, 0.08, 0.08], [0.34, 0.10, 0.10]], 8), Mats.toon(col.darkened(0.2), {"outline": 0.008}), Vector3(sx, sy, z + out * 0.3))
	_block(Vector3(2.4, 0.12, 1.4), Vector3(27.5, 0.84, -70.5), wood)
	for lx: float in [26.5, 28.5]:
		for lz: float in [-71.0, -70.0]:
			_block(Vector3(0.14, 0.8, 0.14), Vector3(lx, 0.4, lz), wood, false)
	var legs := StaticBody3D.new()                      # the table is solid, whatever its legs look like
	legs.position = Vector3(27.5, 0.4, -70.5)
	var lcs := CollisionShape3D.new()
	var lsh := BoxShape3D.new()
	lsh.size = Vector3(2.4, 0.8, 1.4)
	lcs.shape = lsh
	legs.add_child(lcs)
	add_child(legs)
	_part(self, MeshKit.round_box(Vector3(0.9, 0.03, 0.6), 0.01), Mats.toon(Color(0.86, 0.80, 0.62), {"outline": 0.006}), Vector3(27.3, 0.92, -70.5))
	_part(self, MeshKit.column([[0.0, 0.05, 0.05], [0.18, 0.04, 0.04], [0.2, 0.07, 0.07]], 8), _gold, Vector3(28.2, 0.9, -70.2))
	pots([Vector3(27.9, 0, -58.9), Vector3(28.6, 0, -59.6), Vector3(31.2, 0, -63.8), Vector3(29.6, 0, -74.2), Vector3(28.6, 0, -74.3), Vector3(18.0, 0, -59.6), Vector3(19.0, 0, -59.4)])
	_coin_chest("shrine_purse", "A purse the keeper never came back for: a DAWN SUNSTONE, worth twenty.", Vector3(30.8, 0, -62.4), -PI / 2.0, 20)
	_spawn("brute", Vector3(24, 0.9, -66.5))
	_spawn("moth", Vector3(20, 3.2, -62))


# ------------------------------------------------------------------ 14. the well of rising

func _build_well() -> void:
	_sunken_room(-84, -98, {"s": [-2.0]}, -91.0)
	# the only tide-stone down here stands behind bars: nothing but fire will reach it
	# (the bars stand well clear of it: a sword swung through them must fall short)
	_tide_stone("well_low", Vector3(-8.0, LOW, -91.0))
	for z: float in [-93.5, -88.5]:
		_block(Vector3(3.7, 3.6, 1.0), Vector3(-7.15, LOW + 1.8, z), _stone_dark)
	_block(Vector3(3.7, 0.5, 6.0), Vector3(-7.15, LOW + 3.85, -91.0), _stone_dark)
	var keep: Node3D = _root
	var low := Node3D.new()
	low.position.y = LOW
	add_child(low)
	_root = low
	_grate(Vector3(-5.3, 1.8, -91.0), Vector3(0.3, 3.6, 4.0))
	var cell := OmniLight3D.new()
	cell.light_color = Color(0.4, 0.9, 1.0)
	cell.light_energy = 2.4
	cell.omni_range = 5.0
	cell.position = Vector3(-7.2, 2.6, -91.0)
	_root.add_child(cell)
	# (out of reach behind the bars, so it can be generous: a bolt that passes close still rings the stone)
	var catch := StaticBody3D.new()
	catch.position = Vector3(-8.0, 0.9, -91.0)
	var ccs := CollisionShape3D.new()
	var ccy := CylinderShape3D.new()
	ccy.radius = 1.0
	ccy.height = 1.8
	ccs.shape = ccy
	catch.add_child(ccs)
	_root.add_child(catch)
	pots([Vector3(-7.8, 0, -85.2), Vector3(-6.9, 0, -85.0), Vector3(-7.8, 0, -96.8), Vector3(3.6, 0, -96.8)])
	_root = keep
	_tide_stone("well_high", Vector3(7.5, 0, -96.6))
	_plaque(Vector3(1.6, LOW, -84.45), PI, "THE WELL OF RISING\n\nThe keepers went up by water. The stone that calls the water they shut behind iron, so that no hand could reach it.\n\nThey did not use their hands.")
	_link(Vector3(9, 0, -91), Vector3(14, 0, -91))


func _well_foes() -> void:
	_low_foes.append(_spawn("brute", Vector3(-3, LOW + 0.9, -93)))
	_low_foes.append(_spawn("cinderling", Vector3(-5, LOW + 0.3, -87)))


# ------------------------------------------------------------------ 8. the sunken span

func _build_span() -> void:
	_shell(-34, -13, -57, -75, {"e": [-60.0], "s": [-30.0], "n": [-15.5]}, false, false)
	deeps.cut_corner(-34, -75, -1, -1, 4.0)
	_block(Vector3(4.0, 1.0, 18.0), Vector3(-15, -0.5, -66), _stone)
	_block(Vector3(7.0, 1.0, 4.0), Vector3(-30.5, -0.5, -59), _stone)
	_pool(-34, -17, -57, -75)
	_wall(-67, -56, -26.5, false, -6.0, H)            # the pier that keeps the two ledges apart
	_pile(Vector3(-23.0, 0, -72.0), 1.5)
	_pile(Vector3(-30.5, 0, -72.5), 1.5)
	_pile(Vector3(-30.5, 0, -65.2), 1.5)
	_safe(-17, -13, -57, -75, Vector3(-15, 0.3, -62.0))
	_safe(-34, -27, -57, -61, Vector3(-31.5, 0.3, -59.0))
	_lock_pike = locked_door(Vector3(-30, 0, -56.5), true, false, "l_pike")
	_plaque(Vector3(-13.5, 0, -66.0), -PI / 2.0, "THE SUNKEN SPAN\n\nThe bridge drowned when she did. Whoever carries one of her feathers needs no bridge.")
	pots([Vector3(-13.7, 0, -70.4), Vector3(-13.6, 0, -69.4), Vector3(-33.0, 0, -58.0)])
	_spawn("moth", Vector3(-24, 3.2, -68))
	_link(Vector3(-30, 0, -53), Vector3(-30, 0, -57))


# ------------------------------------------------------------------ 9. the pike's pool (the wand)

func _build_pike() -> void:
	_shell(-32, -14, -37, -53, {"n": [-30.0], "s": [-16.0]}, false, false)
	_block(Vector3(18, 1.0, 4.0), Vector3(-23, -0.5, -51), _stone)
	_block(Vector3(18, 1.0, 4.0), Vector3(-23, -0.5, -39), _stone)
	_block(Vector3(4.0, 1.0, 8.0), Vector3(-30, -0.5, -45), _stone)
	_block(Vector3(4.0, 1.0, 8.0), Vector3(-16, -0.5, -45), _stone)
	_pool(-28, -18, -41, -49)
	_safe(-32, -14, -37, -53, Vector3(-27.0, 0.3, -51.0))
	_pike_door = door_at(Vector3(-30, 0, -53.5), true, false)
	_pike_gate = _gate(Vector3(-16, 0, -36.5), true)
	_pike_switch = _switch(Vector3(-16, 0, -30.0))
	_pike_switch.struck.connect(func() -> void:
		if _pike_gate.position.y > 0.0:
			_drop_gate(_pike_gate)
			mark("pike_gate"))
	_wand_chest = _chest("You took up the SUNSTONE WAND!\n\nIt fits your hand as if it had been waiting. TAP Q (or B) to throw a bolt of fire. HOLD Q and let go to release a ring of flame all around you.", Vector3(-23, 0, -51.2), 0.0, "wand")
	_wand_chest.opened.connect(func() -> void:
		GameState.show_message("Flick: \"A wand! You used to be SO good with - I mean. You look like someone who'd be good with a wand.\"")
		GameState.show_message("Flick: \"...I don't like the grey one in that painting. I never like the grey one.\"")
		GameState.set_objective("Carry the wand's fire deeper into the shrine")
		GameState.show_message("Flick: \"Bars on the way out. And a crystal past the bars. Fire goes through bars, Ember. Just saying.\""))
	# the painting Flick does not like: on the wall over the chest
	mural(Vector3(-25.3, 1.9, -52.85), 0.0, "A mural, flaking with damp. A red-haired girl stands at the edge of a pool with a wand held out over it, and the water has drawn back from her feet.\n\nSomeone has painted a tall grey shape close behind her. It has no face.", Color(0.20, 0.45, 0.60), true)
	if GameState.has_item("wand") or done("pike"):
		# the Old Pike stays beaten (and if she left without opening its chest, the chest is still there)
		_pike_state = 2
	else:
		_hide_chest(_wand_chest)
		_pike = ShrineLurker.new(true)
		_pike.active = false
		_pike.spots = [Vector3(-23, 0, -41.9), Vector3(-23, 0, -48.1), Vector3(-27.1, 0, -45), Vector3(-18.9, 0, -45)]
		_pike.position = Vector3(-23, 0, -48.1)
		add_child(_pike)
		_pike.died.connect(_on_pike_down)
	fight_pots("pike", [Vector3(-15.0, 0, -52.0), Vector3(-15.2, 0, -38.2), Vector3(-31.0, 0, -38.2), Vector3(-30.2, 0, -38.0)], func() -> int: return _pike_state)


func _on_pike_down() -> void:
	_pike_state = 2
	_move_door(_pike_door, true)
	_show_chest(_wand_chest)
	mark("pike")
	GameState.show_message("The Old Pike rolls over, pale belly up, and the pool takes it back.\n\nOn the north walk a chest has risen out of the stone.")


# ------------------------------------------------------------------ 15. the hall of three doors

func _build_three_doors() -> void:
	_shell(14, 32, -80, -96, {"w": [-91.0], "n": [18.0, 23.0, 28.0]}, true, false)
	for q: Vector2 in [Vector2(-1, 1), Vector2(1, 1)]:
		deeps.cut_corner(14.0 if q.x < 0.0 else 32.0, -80.0, q.x, q.y, 3.0)
	_safe(14, 32, -80, -96, Vector3(16.5, 0.3, -91.0))
	_plaque(Vector3(23, 0, -87.0), 0.0, DOORS, "Read the tablet", true)
	_door3("shadow", 18.0)
	_door3("echo", 23.0)
	_door3("reflection", 28.0)
	pots([Vector3(28.2, 0, -80.8), Vector3(27.3, 0, -80.8), Vector3(14.9, 0, -84.2), Vector3(15.3, 0, -94.6)])
	_spawn("stilt", Vector3(24, 0.1, -86.5))
	_spawn("cinderling", Vector3(20, 0.3, -83))
	_link(Vector3(28, 0, -96), Vector3(28, 0, -100))


func _door3(id: String, x: float) -> void:
	var d := door_at(Vector3(x, 0, -96.5), true, true)
	# its emblem, carved large on the face of the door
	var at := Vector3(0, 0.75, 0.34)
	var grey := Mats.toon(Color(0.55, 0.55, 0.60), {"outline": 0.0})
	var bright := Mats.toon(Color(0.6, 0.9, 1.0), {"emission": Color(0.6, 1.4, 1.8), "outline": 0.0})
	match id:
		"shadow":
			_part(d, MeshKit.column([[-0.8, 0.40, 0.40], [0.35, 0.26, 0.26], [0.72, 0.16, 0.16]], 10), grey, at, Vector3(1, 1, 0.08))
			_part(d, MeshKit.column([[0.0, 0.9, 0.9], [0.03, 0.9, 0.9]], 20), grey, at + Vector3(0.5, -0.82, 0), Vector3(1, 1, 0.08))
		"echo":
			for r: float in [0.25, 0.52, 0.80]:
				_part(d, MeshKit.ring(r, r, Vector2(0.04, 0.04), 24), _gold, at).rotation.x = PI / 2.0
		"reflection":
			_part(d, MeshKit.gem(6, 0.5, 0.9, 0.9, 0.1), _gold, at + Vector3(0, 0.45, 0), Vector3(0.6, 0.42, 0.1))
			_part(d, MeshKit.gem(6, 0.5, 0.9, 0.9, 0.1), bright, at + Vector3(0, -0.45, 0), Vector3(0.6, 0.42, 0.1))
			_part(d, MeshKit.round_box(Vector3(1.8, 0.06, 0.06), 0.02), bright, at)
	var it := Interactable.new("Step through the door of the %s" % id.to_upper(), 2.8, func() -> void: _choose_door(id))
	it.position = Vector3(x, 1.0, -95.4)
	add_child(it)
	_three[id] = {"door": d, "inter": it}


func _choose_door(id: String) -> void:
	if _three_done:
		return
	if id == "reflection":
		_three_done = true
		for k: String in _three:
			(_three[k]["inter"] as Interactable).enabled = false
		_move_door(_three[id]["door"], true)
		mark("three")
		GameState.show_message("You put out your hand, and a hand comes up out of the dark stone to meet it. Left to right. The door sinks away between you.")
		return
	var ember: Node3D = get_tree().get_first_node_in_group("player")
	if ember:
		ember.global_position = Vector3(16.5, 0.3, -91.0)
		(ember as CharacterBody3D).velocity = Vector3.ZERO
	Sfx.play("flame", -6.0, 0.6)
	var live: int = 0
	for m: Variant in _three_moths:
		if is_instance_valid(m):
			live += 1
	if live < 3:
		_three_moths.append(_spawn("moth", Vector3(23, 3.4, -90)))
	if id == "shadow":
		GameState.show_message("The door is not a door. You step into the dark of it, and the dark sets you down where you came in.\n\nA shadow follows. And something has shaken loose from the ceiling.")
	else:
		GameState.show_message("The door is not a door. Your own footsteps come back at you out of it, and you are standing where you came in.\n\nAn echo answers. And something has shaken loose from the ceiling.")


# ------------------------------------------------------------------ 16. the long water

func _build_long_water() -> void:
	_shell(14, 32, -100, -124, {"s": [28.0], "n": [23.0]}, false, false)
	_block(Vector3(18, 1.0, 4.0), Vector3(23, -0.5, -102), _stone)
	_block(Vector3(18, 1.0, 4.0), Vector3(23, -0.5, -122), _stone)
	_pool(14, 32, -104, -120)
	_safe(14, 32, -100, -104, Vector3(26.0, 0.3, -102.0))
	_safe(14, 32, -120, -124, Vector3(19.5, 0.3, -122.0))
	_lock_long = locked_door(Vector3(28, 0, -100.5), true, false, "l_long")
	_plaque(Vector3(22.0, 0, -100.5), PI, "THE LONG WATER\n\nThe keepers crossed dry-shod. They put a fire in the bowl of the barge, and stood on it, and it took them over.\n\nMind what else comes up.")
	deeps.build_barge()
	# two drowned keepers, up to the chest in it, holding up what is left of the roof
	for at: Vector3 in [Vector3(22.4, -2.4, -107.2), Vector3(23.6, -2.4, -117.2)]:
		_part(self, MeshKit.column([[-4.0, 0.9, 0.9], [0.0, 0.8, 0.8], [1.4, 0.62, 0.62], [2.6, 0.5, 0.5], [3.1, 0.72, 0.72], [3.6, 0.6, 0.6], [4.0, 0.24, 0.24]], 14), _trim, at)
		_part(self, _ball, _trim, at + Vector3(0, 4.4, 0), Vector3(0.44, 0.54, 0.46))
		# a hood thrown over the head, open to the near bank, and a face worn almost smooth
		_part(self, MeshKit.column([[3.45, 0.66, 0.56], [3.9, 0.52, 0.46], [4.4, 0.54, 0.50], [4.8, 0.42, 0.40], [5.08, 0.10, 0.10]], 14), _stone_dark, at + Vector3(0, 0, -0.17))
		_part(self, MeshKit.round_box(Vector3(0.11, 0.26, 0.14), 0.05), _trim, at + Vector3(0, 4.36, 0.42))
		_part(self, MeshKit.round_box(Vector3(0.40, 0.08, 0.16), 0.04), _trim, at + Vector3(0, 4.53, 0.345))
		_part(self, MeshKit.column([[2.45, 0.56, 0.56], [2.62, 0.60, 0.60], [2.78, 0.60, 0.60]], 14), _gold, at)
		for sx: float in [-1.0, 1.0]:
			_part(self, MeshKit.tube(MeshKit.bezier(at + Vector3(sx * 0.6, 3.4, 0), at + Vector3(sx * 1.3, 4.2, 0), at + Vector3(sx * 1.2, 6.0, 0), at + Vector3(sx * 0.9, 7.7, 0), 8), [0.26, 0.24, 0.22, 0.20, 0.18, 0.16, 0.15, 0.14, 0.13], 10), _trim, Vector3.ZERO)
			# the sleeve has slid down to the elbow; the hand is bent back flat under the load
			_part(self, MeshKit.tube(MeshKit.bezier(at + Vector3(sx * 0.62, 3.3, 0), at + Vector3(sx * 1.1, 3.9, 0), at + Vector3(sx * 1.2, 4.6, 0), at + Vector3(sx * 1.2, 5.3, 0), 6), [0.34, 0.33, 0.32, 0.33, 0.36, 0.40, 0.44], 10), _stone_dark, Vector3.ZERO)
			_part(self, MeshKit.round_box(Vector3(0.46, 0.18, 0.44), 0.07), _trim, at + Vector3(sx * 0.9, 7.78, 0.02))
			for k in 4:
				_part(self, MeshKit.tube(PackedVector3Array([at + Vector3(sx * 0.9 - 0.17 + k * 0.113, 7.78, 0.18), at + Vector3(sx * 0.9 - 0.18 + k * 0.12, 7.82, 0.42), at + Vector3(sx * 0.9 - 0.19 + k * 0.127, 7.92, 0.60)]), [0.065, 0.058, 0.045], 6), _trim, Vector3.ZERO)
			_part(self, MeshKit.tube(PackedVector3Array([at + Vector3(sx * 0.70, 7.76, 0.0), at + Vector3(sx * 0.56, 7.80, 0.16)]), [0.07, 0.05], 6), _trim, Vector3.ZERO)
		# what they hold up: a length of the old roof-beam
		_part(self, MeshKit.round_box(Vector3(3.6, 0.62, 0.96), 0.08, 0.06, int(at.z)), _stone_dark, at + Vector3(0, 8.16, 0))
	for p: Vector3 in [Vector3(29.8, 0, -110.2), Vector3(17.2, 0, -116.6)]:
		var eel := ShrineLurker.new()
		eel.position = p
		add_child(eel)
		_lurkers.append(eel)
	_boss_door = locked_door(Vector3(23, 0, -124.5), true, true, "bd")
	warp_statue(Vector3(15.6, 0, -122.4), PI / 2.0, "Let the stone bird carry you back to the watchers", Vector3(6.0, 0.3, -17.5))
	# hearts, always, on both banks: before the crossing, and before the great door
	for q: Vector3 in [Vector3(27.6, 0, -123.0), Vector3(26.6, 0, -123.2), Vector3(15.2, 0, -101.2), Vector3(16.2, 0, -101.0)]:
		_make_pot(q, _root, true)
	pots([Vector3(19.0, 0, -123.0)])
	_link(Vector3(23, 0, -124), Vector3(23, 0, -128))


## The barge has set her down on the far side (its fire stays in from now on).
func reach_far_bank() -> void:
	if not _piles_up:
		_piles_up = true
		mark("piles")


# ------------------------------------------------------------------ 17, 18. the warden's pool and the vault

func _build_warden() -> void:
	_shell(12, 34, -128, -150, {"s": [23.0], "n": [23.0]}, true, false)
	for q: Vector2 in [Vector2(-1, 1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, -1)]:
		deeps.cut_corner(12.0 if q.x < 0.0 else 34.0, -128.0 if q.y > 0.0 else -150.0, q.x, q.y, 4.4)
	_safe(12, 34, -128, -150, Vector3(23.0, 0.3, -131.0))
	_door_pool_in = door_at(Vector3(23, 0, -127.5), true, false)
	_door_pool_out = door_at(Vector3(23, 0, -150.5), true, true)
	# a shallow round pool inlaid in the floor: only a finger deep, and the warden stands in the middle of it
	var shallows := Mats.toon(Color(0.16, 0.44, 0.52), {"emission": Color(0.03, 0.16, 0.2), "outline": 0.0, "spec": 1.0})
	_part(self, MeshKit.column([[0.0, 7.0, 7.0], [0.03, 7.0, 7.0]], 40), shallows, Vector3(23, 0.0, -139))
	_part(self, MeshKit.ring(7.0, 7.0, Vector2(0.16, 0.05), 48), _gold, Vector3(23, 0.03, -139))
	_needle(Vector3(23, 0.05, -139))
	for p: Vector3 in [Vector3(16, 0, -133), Vector3(30, 0, -133), Vector3(16, 0, -145), Vector3(30, 0, -145)]:
		_pillar(p)
	fight_pots("warden", [Vector3(13.4, 0, -138), Vector3(13.4, 0, -140), Vector3(32.6, 0, -138), Vector3(32.6, 0, -140), Vector3(20, 0, -148.8), Vector3(26, 0, -148.8)], func() -> int: return _fight)
	_link(Vector3(23, 0, -150), Vector3(23, 0, -154))
	# the vault
	_shell(17, 29, -154, -166, {"s": [23.0]})
	_safe(17, 29, -154, -166, Vector3(23.0, 0.3, -157.0))
	mural(Vector3(17.15, 1.9, -157.2), PI / 2.0, LORE, Color(0.20, 0.45, 0.60), true)
	_sigil(Vector3(23, 3.6, -165.9))
	_block(Vector3(5, 0.4, 5), Vector3(23, 0.2, -162), _stone_dark)
	_coin_chest("shrine_vault", "Under the sigil, a keeper's last offering: a ZENITH SUNSTONE, worth fifty.", Vector3(23, 0.4, -162.5), 0.0, 50)
	_exit = Interactable.new("Step into the light", 2.6, func() -> void: get_tree().call_group("main", "goto", "field"))
	_exit.position = Vector3(27.6, 1.0, -163.0)
	add_child(_exit)
	_block(Vector3(0.3, 3.6, 2.4), Vector3(28.85, 1.8, -163.0), Mats.toon(Color(0.7, 0.9, 1.0), {"emission": Color(0.8, 1.2, 1.6), "outline": 0.0}), false)


func _on_warden_down() -> void:
	_fight = 2
	_move_door(_door_pool_in, true)
	_move_door(_door_pool_out, true)
	GameState.max_hearts += 1
	GameState.heal_full()
	GameState.flags["warden_down"] = true
	GameState.set_objective(str(GameState.NEXT_GOAL["wand"]))
	GameState.show_message("The fire in the Warden's chest goes out for the last time. It bows, and comes apart like a held breath let go.\n\nIts stillness passes into you. You gained a HEART.")
	GameState.show_message("Flick: \"You always do that. Bow back, I mean. Every time.\"")
	save_progress()


# ------------------------------------------------------------------ every frame

func _in(p: Vector3, x0: float, x1: float, zs: float, zn: float) -> bool:
	return p.x > x0 and p.x < x1 and p.z < zs and p.z > zn


func _dunk(ember: Node3D) -> void:
	ember.global_position = checkpoint
	(ember as CharacterBody3D).velocity = Vector3.ZERO
	# knocked into the water by a bite or a spit: the blow already cost its heart, the wetting is free
	if _clock - _hurt_at > 5.0 and ember.has_method("hurt"):
		ember.hurt(1, ember.global_position)
	Sfx.play("stone", -10.0, 2.4)


## Cinder does not swim either: anything of fire that ends up under water goes out.
func _quench_foes() -> void:
	var tide_y: float = -0.6 + _tide_off - 0.3
	for n in get_tree().get_nodes_in_group("enemy"):
		if not (n is Cinderling or n is Moth) or (n as Node).is_queued_for_deletion() or (n as Node).get_parent() != self:
			continue
		var q: Vector3 = (n as Node3D).global_position
		var flat := Vector2(q.x, q.z)
		var wet := false
		for pool: Array in _pools:
			if q.y < float(pool[1]) + 0.2 and (pool[0] as Rect2).has_point(flat):
				wet = true
		if not wet and q.y < tide_y:
			for r: Rect2 in _tide_pools:
				if r.has_point(flat):
					wet = true
		if wet:
			Sfx.play("flame", -12.0, 2.2)
			(n as Node).queue_free()


## While a message is on screen she cannot move, so nothing that bites may move either.
func _hold_breath(reading: bool) -> void:
	for group: String in ["enemy", "shrine_glob"]:
		for n in get_tree().get_nodes_in_group(group):
			if (n as Node).get_parent() == self and not n is ShrineLurker and not n is Warden:
				(n as Node).process_mode = Node.PROCESS_MODE_DISABLED if reading else Node.PROCESS_MODE_INHERIT


func _process(delta: float) -> void:
	super(delta)
	var ember: Node3D = get_tree().get_first_node_in_group("player")
	if ember == null:
		return
	var p: Vector3 = ember.global_position
	var flat := Vector2(p.x, p.z)
	_clock += delta
	if GameState.hearts < _hearts_seen:
		_hurt_at = _clock
	_hearts_seen = GameState.hearts
	var reading: bool = GameState.message_text != ""
	if reading or _reading:
		_hold_breath(reading)
	_reading = reading
	_quench_foes()
	# the last dry ledge she stood on, at her own height
	if (ember as CharacterBody3D).is_on_floor():
		for zn: Array in _safe_zones:
			if absf(p.y - float(zn[2])) < 0.9 and (zn[0] as Rect2).has_point(flat):
				_upper_cp = zn[1]
				_cp_low = false
		# down in the undercroft, with the water out, she comes back to the undercroft
		if not _tide_high and not _tide_busy and absf(p.y - LOW) < 0.6:
			for zn: Array in _low_zones:
				if (zn[0] as Rect2).has_point(flat):
					_low_cp = zn[1]
					_cp_low = true
	checkpoint = _low_cp if (_cp_low and not _tide_high) else _upper_cp
	# water
	for pool: Array in _pools:
		if p.y < float(pool[1]) and (pool[0] as Rect2).has_point(flat):
			_dunk(ember)
			return
	var tide_kill: float = -0.6 + _tide_off - 0.7
	if p.y < tide_kill:
		for r: Rect2 in _tide_pools:
			if r.has_point(flat):
				_dunk(ember)
				return
	# things Flick says the first time she stands somewhere
	if GameState.message_text == "":
		for o: Array in _once:
			var key: String = o[0]
			var low: bool = o[3]
			if not _said.has(key) and (p.y < -3.0) == low and (low or p.y > -0.5) and (o[1] as Rect2).has_point(flat):
				_said[key] = true
				GameState.show_message(str(o[2]))
	# the reed gallery seals until it is cleared
	if _reed_state == 0 and _in(p, 15.0, 31.0, -39.5, -52.0):
		_start_reeds()
	elif _reed_state == 1:
		var left: int = 0
		for f: Variant in _reed_foes:
			if is_instance_valid(f):
				if (f as Node3D).global_position.y < -6.0:
					(f as Node).queue_free()
				else:
					left += 1
		if left == 0:
			_reed_state = 2
			_reed_shut = true
			_show_chest(_reed_chest)
			mark("f_reeds")
			GameState.show_message("The reeds stop moving. A chest comes up through the floor.\n\nThe door you came in by stays down.")
			GameState.show_message("Flick: \"Not that way, then. There's a gate in the far wall. And a crystal, right over at THIS end. Somebody thought that was funny.\"")
	elif _reed_shut and _in(p, 14.0, 18.0, -15.0, -33.0) and p.y > -0.5:
		# round by the weir and over the lamps: the way she first came is a way again
		_reed_shut = false
		_move_door(_reed_door, true)
	if _timed > 0.0:
		_timed -= delta
		if _timed <= 0.0 and not _in(p, 31.5, 36.5, -43.0, -47.0):
			_move_door(_timed_gate, false)
		elif _timed <= 0.0:
			_timed = 0.5
	# the old pike wakes when she walks out along its pool
	if _pike_state == 0 and _in(p, -31.5, -14.5, -38.0, -51.5) and p.y > -0.5:
		_pike_state = 1
		_move_door(_pike_door, false)
		_pike.active = true
		GameState.show_message("The door drops shut behind you. Under the pool something long and pale turns over.\n\nThe OLD PIKE. Watch the water: rings of ripples show where it will rise. Its neck is in reach of a blade only while it is up.")
	# the well has company the first time the water is down
	if not _said.has("well_foes") and not _tide_high and p.y < -2.0 and _in(p, -9, 9, -80.0, -98.0):
		_said["well_foes"] = true
		_well_foes()
	# the far statue wakes its twin in the hub
	if not _hub_statue.enabled and _in(p, 14, 32, -120, -124):
		_hub_statue.enabled = true
		mark("hub_statue")
	# the warden
	if _fight == 0 and _in(p, 12, 34, -130.0, -150) :
		_fight = 1
		_move_door(_door_pool_in, false)
		_warden = ShrineWarden.new()
		_warden.position = Vector3(23, 0.1, -142.0)
		_warden.rotation.y = 0.0
		add_child(_warden)
		_warden.died.connect(_on_warden_down)
		GameState.show_message("The pool shudders. Something that has stood guard since the first ash fell opens two cold blue eyes.\n\nThe STILLWATER WARDEN. Wet stone turns blade and fire alike - but when it rears to strike, its chest splits open on the cold light inside. Put fire IN it, and then your sword will bite.\n\nAnd when its fists come down, the pool comes after them. Be off the floor.")
