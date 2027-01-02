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
## Riddles: the four watchers (compass; they are led to their places: shrine_watchers.gd), the keeper's round (four bells; the song is in the loft above, and the
## plaque in the crypt repeats it once she has read it), the two lamp halls (a mirror between two rooms), the
## three doors (a word riddle). One-way: over the weir's opening, off the span's bar, out of the mill's.
## The tide-stones raise and lower the water of the whole undercroft, and every raft with it.

const RIDDLE := "The heron wades to meet the rising sun.\nThe frog sings the sun down to its bed.\nThe fish goes where the river goes: south, to the sea.\nThe owl alone keeps watch on the star that never moves.\n\nEach one longs for its own vigil. The needle in the floor points north."
const LORE := "This mural shows the same girl, in old-fashioned clothes. She is kneeling by the water.\n\nA tall grey figure with no face stands behind her, where her shadow should be."
const ROUND := "THE KEEPER'S SONG\nHow to ring the bells below:\n\nIt starts with one drop, high and thin.\nThe drop becomes a brook, and the brook hums.\nThe brook becomes a river, and the river sings low.\nThe river becomes the mere, and the mere has the deepest voice of all.\nThen the one drop falls again.\n\nThat makes five strokes. The smaller the bell, the higher its voice."
const DOORS := "THREE DOORS, AND ONE OF THEM IS ME\n\nI wear your face, but never your name.\nI kneel wherever water lies tame.\nLift your left hand: I lift my right.\nI do not follow you through the night,\nI do not answer when you call -\nand break the stillness: I'm not there at all.\n\nName me, and walk through me."
const LAMP_EAST := "THE HALL OF THE LAMPS\n\nThe first keeper lit three of these five lamps, and they have burned ever since. You cannot change them."
const LAMP_WEST := "THE HALL OF THE REFLECTION\n\nWhat burns in the other hall burns here,\nthe way still water would show it."
const TIDE := "THE TIDE CISTERN\n\nHit a tide-stone, and the water rises or falls, here and in every room below.\n\nLow water shows what was hidden.\nHigh water lifts what can float."
# facing index: 0 south (+Z), 1 east (+X), 2 north (-Z), 3 west (-X)
const VIGIL := {"heron": 1, "frog": 3, "fish": 0, "owl": 2}
const WATER := -2.2          # the surface of the still pools
const LOW := -4.3            # floor of the undercroft
const TIDE_DROP := 4.3       # how far the tide falls
const GATE_TIME := 8.5       # how long the reed gallery's gate stays up: a clear run and three seconds over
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
var _low_packs: Array = []       # {key, rect, list, ready} - see _low_pack()
var _vestry_chest: Chest
# 12. the bells
var _bells: Array[ShrineBell] = []
var _bell_progress := 0
var _bell_fails := 0
var _crypt_plaque: Interactable
var deeps: ShrineDeeps              # the rooms between (shrine_deeps.gd)
var watch: ShrineWatchers           # what the four of them do once they are woken
var dress_: ShrineDress              # what stands about in the halls (shrine_dress.gd)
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
	surfaces = 2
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
	dress_ = ShrineDress.new(self)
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
	# those on the floor the tide uncovers
	_well_foes()
	deeps.wake_cells()
	deeps.wake_mill()
	deeps.build_span_bar()


## What Flick says when Ember asks: the next thing there is to do, going by what has been done.
static func hint() -> String:
	var rec: Variant = GameState.flags.get("dng_shrine")
	var d: Dictionary = rec if rec is Dictionary else {}
	if GameState.flag("warden_down"):
		return "Flick: \"He bowed to you! I think he was happy to see you.\""
	for step: Array in [
		["watchers", "Those four stone animals look like they're waiting for something."],
		["k_reed", "Did you see those reeds move? There isn't any wind in here."],
		["l_span", "Everything in here is so wet. I can hear water running out somewhere."],
		["k_bell", "Those four bells all sound different. The little one tickles my ears."],
		["l_pike", "There's a hole in the wall by the bells. I can hear dripping in there."],
		["pike", "Did you see those rings on the water? Something is down there."],
		["bk", "I keep thinking about that first room with the lamps."],
		["k_vestry", "Do you remember those three little wicks, down where the water runs out? They looked lonely."],
		["three", "There's a blue stone behind the bars in that well. I can't even get my beak through."],
		["l_long", "There's a locked door past those three dark ones. I wonder who has the key."],
		["bd", "That boat doesn't have any oars! How do you row it?"],
	]:
		if not bool(d.get(step[0], false)):
			return "Flick: \"%s\"" % step[1]
	return "Flick: \"He's so big, and he's all wet! Did you see his chest open?\""


func _ready() -> void:
	super()
	ShrineDress.out_of_sight(self)
	if not GameState.has_item("wand"):
		GameState.set_objective("Find what is waiting under Mirrormere")
		GameState.show_message("Flick: \"This water isn't like the lake. It's so still, and so dark. Please don't fall in, okay?\"")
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
			watch.settle(k, true)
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
func _shell(x0: float, x1: float, zs: float, zn: float, gaps: Dictionary = {}, floored: bool = true, pillars: bool = true, open: Array = [], h: float = H, lid: String = "flat") -> void:
	var rise: float = {"flat": 0.0, "beams": 0.0, "beams_z": 0.0, "ribs": 2.2, "dome": 2.6}[lid]
	_walls_up(x0, x1, zs, zn, gaps, open, floored, h + rise)
	var cx: float = (x0 + x1) * 0.5
	var cz: float = (zs + zn) * 0.5
	var w: float = x1 - x0
	var l: float = zs - zn
	match lid:
		"dome":
			deeps.dome(x0, x1, zs, zn, h, rise)
		"ribs":
			dress_.ribs(x0, x1, zs, zn, h, rise)
			_block(Vector3(w + 2.0, 0.4, l + 2.0), Vector3(cx, h + rise + 0.2, cz), _roof, false)
		_:
			_block(Vector3(w + 2.0, 0.4, l + 2.0), Vector3(cx, h + 0.2, cz), _roof, false)
			if lid != "flat":
				dress_.beams(x0, x1, zs, zn, h, lid == "beams")
	_block(Vector3(w, 0.45, 0.4), Vector3(cx, h - 0.5, zn + 0.2), _trim, false)
	_block(Vector3(w, 0.45, 0.4), Vector3(cx, h - 0.5, zs - 0.2), _trim, false)
	_block(Vector3(0.4, 0.45, l), Vector3(x0 + 0.2, h - 0.5, cz), _trim, false)
	_block(Vector3(0.4, 0.45, l), Vector3(x1 - 0.2, h - 0.5, cz), _trim, false)
	if pillars:
		for px: float in [x0 + 0.9, x1 - 0.9]:
			for pz: float in [zs - 0.9, zn + 0.9]:
				_pillar(Vector3(px, 0, pz))
	for side: String in ["n", "s", "e", "w"]:
		if open.has(side):
			continue
		var along_x: bool = side == "n" or side == "s"
		var cuts: Array = gaps.get(side, [])
		for g: float in cuts:
			match side:
				"n": _arch(Vector3(g, 0, zn - 0.5), true)
				"s": _arch(Vector3(g, 0, zs + 0.5), true)
				"e": _arch(Vector3(x1 + 0.5, 0, g), false)
				"w": _arch(Vector3(x0 - 0.5, 0, g), false)
		var span: float = w if along_x else l
		var from: float = x0 if along_x else zn
		var face: float = {"n": zn, "s": zs, "e": x1, "w": x0}[side]
		var inward: float = 1.0 if side == "n" or side == "w" else -1.0
		# the wall in bays, a pier between each and the next: a torch in one bay, a banner in the one after
		var bays: int = maxi(1, int(round(span / 5.8)))
		for i in bays:
			var at: float = from + span * (i + 0.5) / bays
			if _near_cut(cuts, at, 3.2):
				continue
			if (bays <= 2) or i % 2 == 0:
				_torch(Vector3(at, 3.3, face + inward * 0.3) if along_x else Vector3(face + inward * 0.3, 3.3, at))
			else:
				_banner(Vector3(at, 0, face + inward * 0.12) if along_x else Vector3(face + inward * 0.12, 0, at), along_x)
		if span > 15.0:
			for i in range(1, bays):
				var at: float = from + span * i / bays
				if not _near_cut(cuts, at, 2.9):
					_part(self, MeshKit.column([[0.0, 0.42, 0.42], [0.4, 0.42, 0.42], [0.55, 0.29, 0.29], [h - 1.1, 0.26, 0.26], [h - 0.75, 0.40, 0.40], [h - 0.5, 0.40, 0.40]], 10), _trim, Vector3(at, 0, face + inward * 0.12) if along_x else Vector3(face + inward * 0.12, 0, at))
					eye_box(Vector3(0.72, h - 0.5, 0.72), Vector3(at, (h - 0.5) * 0.5, face + inward * 0.12) if along_x else Vector3(face + inward * 0.12, (h - 0.5) * 0.5, at))
	_fill(Vector3(cx, h * 0.72, cz), maxf(w, l) * 0.85)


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
	# the columns are only looks and stand out from the wall: the camera, backed up against that wall, would hang
	# inside one and show nothing but its dark edge. It feels them; nobody else does.
	var eye := StaticBody3D.new()
	eye.collision_layer = FollowCamera.ONLY_CAMERA
	eye.collision_mask = 0
	for side_: float in [0.66, -0.66]:
		for sx: float in [-1.0, 1.0]:
			var cs := CollisionShape3D.new()
			var sh := BoxShape3D.new()
			sh.size = Vector3(0.72, 3.7, 0.72)
			cs.shape = sh
			cs.position = Vector3(sx * 2.25, 1.85, side_)
			eye.add_child(cs)
	holder.add_child(eye)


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
	if DungeonFoes.knows(kind):
		return DungeonFoes.make(kind, self, pos)[0]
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
			(e as EliteStilt).roam = 11.5
			(e as EliteStilt).leash = 20.0
		_:
			e = Cinderling.new()
	e.position = pos
	add_child(e)
	return e


## Those of a kind that come several together (twiglings, three to a coal) as well as the rest.
func _spawn_all(kind: String, pos: Vector3) -> Array:
	if DungeonFoes.knows(kind):
		return DungeonFoes.make(kind, self, pos)
	return [_spawn(kind, pos)]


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
	_plaque(Vector3(4.2, 0, -8.6), -0.5, "MIRRORMERE SHRINE\n\nLong ago, a girl left her fire here, so that she could find it again.")
	pots([Vector3(-2.7, 0, -9.0), Vector3(-3.6, 0, -9.2), Vector3(4.3, 0, 0.1), Vector3(-4.8, 0, 0.4)])
	_needle(Vector3(0, 0.02, -5.5))
	# the stair she came down: wet steps climbing into the light
	for k in 4:
		_block(Vector3(4.0, 0.3 + k * 0.3, 0.36), Vector3(0, (0.3 + k * 0.3) * 0.5, 0.8 + k * 0.35), _trim)
	_link(Vector3(0, 0, -10), Vector3(0, 0, -14))
	# the treasury: bars, and three wicks before them that only a burst can light together
	_link(Vector3(-10, 0, -4), Vector3(-6, 0, -4))
	_shell(-32, -10, 13, -9, {"e": [-4.0]}, true, false, [], 7.6, "beams_z")
	for q: Vector2 in [Vector2(-1, 1), Vector2(-1, -1), Vector2(1, 1)]:
		deeps.cut_corner(-32.0 if q.x < 0.0 else -10.0, 13.0 if q.y > 0.0 else -9.0, q.x, q.y, 3.4, 0.0, 7.6)
	_safe(-32, -10, 13, -9, Vector3(-13, 0.3, -4.0))
	_treasury_gate = _gate(Vector3(-6.5, 0, -4), false)
	deeps.build_wicks("treasury", Vector3(-3.2, 0, -4.0), _treasury_gate)
	_plaque(Vector3(-5.3, 0, -7.4), 0.5, ShrineDeeps.T_WICKS)
	_treasury_chest = _coin_chest("shrine_treasury", "This is the keepers' offering box. Inside are two ZENITH SUNSTONES, worth fifty each.", Vector3(-22, 0, -7.4), 0.0, 100)
	pots([Vector3(-26.8, 0, 12.2), Vector3(-25.9, 0, 12.3), Vector3(-11.0, 0, -8.0), Vector3(-31.2, 0, 1.2), Vector3(-10.9, 0, 7.6), Vector3(-31.1, 0, 2.2)])
	# what the keepers were given, and never spent
	var coin := Mats.toon(Color(1.0, 0.78, 0.25), {"spec": 1.0, "emission": Color(0.35, 0.2, 0.0), "outline": 0.008})
	for heap: Array in [[Vector3(-17.6, 0, -7.6), 0.9], [Vector3(-30.4, 0, -2.4), 1.2], [Vector3(-30.6, 0, 6.2), 1.0], [Vector3(-11.4, 0, 1.0), 0.8], [Vector3(-18.6, 0, 11.6), 1.3], [Vector3(-26.6, 0, -7.7), 0.8], [Vector3(-14.4, 0, 11.8), 0.7]]:
		var hp: Vector3 = heap[0]
		var hs: float = heap[1]
		_part(self, MeshKit.blob(int(hp.x * 7.0), 0.22, 2.4, 0.5), coin, hp, Vector3(hs, hs * 0.45, hs))
		for k in 7:
			_part(self, MeshKit.column([[0.0, 0.09, 0.09], [0.025, 0.09, 0.09]], 10), coin, hp + Vector3(_rng.randf_range(-1.1, 1.1) * hs, 0.01, _rng.randf_range(-1.1, 1.1) * hs))
	for bx: float in [-24.0, -20.0]:
		_block(Vector3(0.7, 0.6, 0.7), Vector3(bx, 0.3, -8.2), _trim)
		_part(self, MeshKit.column([[0.0, 0.10, 0.10], [0.25, 0.05, 0.05], [0.32, 0.22, 0.22], [0.42, 0.26, 0.26]], 12), _gold, Vector3(bx, 0.6, -8.2))
	# stone shelves for what was brought, and two keepers to count it
	dress_.roundel(Vector3(-21, 0, 2.0), 4.6)
	dress_.border(-32, -10, 13, -9, 1.6)
	for z: float in [-0.6, 5.0]:
		dress_.keeper(Vector3(-31.0, 0, z), PI / 2.0, 0.95)
	dress_.bench(Vector3(-22.0, 0, 12.5), 5.0, true)
	for k in 6:
		_part(self, MeshKit.column([[0.0, 0.12, 0.12], [0.18, 0.20, 0.20], [0.40, 0.11, 0.11], [0.46, 0.14, 0.14]], 10), _gold if k % 2 == 0 else _trim, Vector3(-24.0 + k * 0.8, 0.5, 12.5), Vector3.ONE * (0.85 + 0.12 * (k % 3)))
	dress_.bench(Vector3(-10.5, 0, 4.2), 3.4, false)
	dress_.hoop(Vector3(-21, 4.9, 2.0), 1.5, 7.3)
	# two of the offerings have been moved into
	_spawn("jar", Vector3(-17, 0.05, 3.0))
	_spawn("boot", Vector3(-25.0, 0.05, -1.5))


# ------------------------------------------------------------------ 3. the four watchers (the hub)

func _build_hub() -> void:
	_shell(-10, 10, -14, -34, {"s": [0.0], "n": [0.0], "e": [-24.0], "w": [-24.0]}, true, false, [], 7.8, "beams")
	for q: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
		deeps.cut_corner(10.0 * q.x, -14.0 if q.y > 0.0 else -34.0, q.x, q.y, 3.4, 0.0, 7.8)
	_safe(-10, 10, -14, -34, Vector3(0, 0.3, -16.0))
	_door_watch = door_at(Vector3(0, 0, -34.5), true, true)
	_door_west = door_at(Vector3(-10.5, 0, -24), false, true)
	var knock := Interactable.new("Try the door", 2.6, Callable())
	knock.position = Vector3(-9.0, 1.0, -24)
	add_child(knock)
	knock.action = func() -> void: GameState.show_message("It won't open.")
	_bar = knock
	_plaque(Vector3(0, 0, -18.0), 0.0, RIDDLE, "Read the tablet", true).get_parent().name = "Tablet"
	_compass(Vector3(0, 0.02, -24.0))
	watch = ShrineWatchers.new(self)
	add_child(watch)
	watch.build()
	_watcher("heron", Vector3(-5.5, 0, -20.0), 3)
	_watcher("frog", Vector3(5.5, 0, -20.0), 0)
	_watcher("fish", Vector3(-5.5, 0, -28.0), 2)
	_watcher("owl", Vector3(5.5, 0, -28.0), 1)
	_hub_statue = warp_statue(Vector3(7.6, 0, -16.2), PI, "Let the stone bird carry you to the Long Water", Vector3(26.5, 0.3, -155.6))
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
	var it := Interactable.new("Wake the %s" % id, 2.6, func() -> void: watch.wake(id))
	it.position = pos + Vector3(0, 1.4, 0)
	add_child(it)
	_watchers[id] = {"node": st, "home": st.position, "yaw": st.rotation.y, "shape": cs, "seated": false, "inter": it}


## All four are where the verse has them.
func watchers_done() -> void:
	mark("watchers")
	Reveal.show(self, _door_watch.global_position, func() -> void: _move_door(_door_watch, true))


func _lift_bar() -> void:
	if not _bar.enabled:
		return
	_bar.enabled = false
	_bar_lever.enabled = false
	_move_door(_door_west, true)
	mark("bar")


# ------------------------------------------------------------------ 4, 10. the hall of the lamp, and its reflection

## side = 1: the eastern hall, where three lamps have always burned. side = -1: the western, dark until she lights it.
func _build_lamp_hall(side: float) -> void:
	var east: bool = side > 0.0
	var xa: float = minf(14.0 * side, 36.0 * side)
	var xb: float = maxf(14.0 * side, 36.0 * side)
	var h := 8.6
	_shell(xa, xb, -13, -35, {("w" if east else "e"): [-24.0], "n": [20.0 * side], ("e" if east else "none"): [-22.4]}, false, false, ["e"] if east else [], h, "beams")
	if east:
		deeps.walls(14, 36, -13, -35, 0.0, h, {"e": [[-22.4, 2.9, 3.0]]}, ["e"], -2.6)
	_block(Vector3(8.0, 1.0, 22.0), Vector3(18.0 * side, -0.5, -24.0), _stone)
	_pool(minf(22.0 * side, 36.0 * side), maxf(22.0 * side, 36.0 * side), -13, -35)
	_safe(minf(14.0 * side, 22.0 * side), maxf(14.0 * side, 22.0 * side), -13, -35, Vector3(17.5 * side, 0.3, -26.5))
	_needle(Vector3(18.0 * side, 0.02, -19.5))
	for i in LAMPS.size():
		var spec: Array = LAMPS[i]
		var dx: float = spec[0]
		var z: float = spec[1]
		var pos := Vector3((22.0 + dx) * side, 0, z)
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
	pots([Vector3(14.9 * side, 0, -13.9), Vector3(15.9 * side, 0, -13.7), Vector3(14.8 * side, 0, -34.2)])
	# a kerb of brighter stone along the water, and a keeper at each end of the walk, turned to the lamps
	_block(Vector3(0.7, 0.012, 22.0), Vector3(21.6 * side, 0.006, -24.0), dress_.pale, false)
	_block(Vector3(0.24, 0.014, 22.0), Vector3(20.8 * side, 0.007, -24.0), dress_.pale, false)
	for z: float in [-18.2, -27.0]:
		dress_.keeper(Vector3(15.0 * side, 0, z), PI / 2.0 * side, 0.95)
	dress_.bench(Vector3(14.5 * side, 0, -32.0), 2.6, false)
	dress_.hoop(Vector3(18.0 * side, 5.4, -28.5), 1.3, h - 0.3, 1.5)
	if east:
		dress_.basin(Vector3(18.6, 0, -14.2), 0.9)
		# an eel in the lamps' pool spits at whoever walks the kerb; a shield turns it
		var eel := ShrineLurker.new()
		eel.position = Vector3(30.0, 0, -15.5)
		eel.spots = [Vector3(30.0, 0, -15.5), Vector3(34.6, 0, -24.0), Vector3(29.6, 0, -33.0)] as Array[Vector3]
		eel.wake_range = 14.0
		add_child(eel)
		_spawn("hark", Vector3(17.5, 0.1, -31.0))
		_link(Vector3(20, 0, -35), Vector3(20, 0, -39))
		_say_once("lamp_e", 14, 22, -15, -33, "Flick: \"Three lamps are lit, and two are dark. I wonder why.\"")
	else:
		# the reflection has a shadow in it with nobody to cast it
		_spawn("gloam", Vector3(-18.0, 0.1, -26.0))
		_spawn("moth", Vector3(-24, 3.0, -22))
		_link(Vector3(-20, 0, -35), Vector3(-20, 0, -39))
		_bar_lever = Interactable.new("Lift the bar from the door", 2.8, _lift_bar)
		_bar_lever.position = Vector3(-13.6, 1.0, -24)
		add_child(_bar_lever)
		_block(Vector3(0.3, 0.3, 4.4), Vector3(-11.1, 1.5, -24), _trim, false)
		_boss_chest = key_chest(Vector3(-18, 0, -14.8), 0.0, true, "bk")
		_hide_chest(_boss_chest)
		_say_once("lamp_w", -22, -14, -15, -33, "Flick: \"Haven't we been in here before?\"")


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
		if _lamp_fails == 1:
			GameState.show_message("Flick: \"Oh no, all of them? They were so pretty.\"")
		return
	for k in LAMPS_LIT:
		if not _lamps_west[k].lit:
			return
	_lamps_done = true
	mark("lamps")
	Reveal.show(self, _boss_chest.global_position + Vector3(0, 0.5, 0), func() -> void: _show_chest(_boss_chest))


# ------------------------------------------------------------------ 5, 6. the reed gallery and the heron's nook

func _build_reeds() -> void:
	var h := 9.4
	_shell(18, 46, -39, -67, {"s": [20.0], "e": [-47.0]}, true, false, [], h, "beams_z")
	for q: Vector2 in [Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1)]:
		deeps.cut_corner(46.0 if q.x > 0.0 else 18.0, -39.0 if q.y > 0.0 else -67.0, q.x, q.y, 3.6, 0.0, h)
	_safe(18, 46, -39, -67, Vector3(22.0, 0.3, -43.0))
	_reed_door = door_at(Vector3(20, 0, -38.5), true, false)
	_reed_chest = key_chest(Vector3(32, 0, -55.0), 0.0, false, "k_reed")
	_hide_chest(_reed_chest)
	fight_pots("reeds", [Vector3(43.0, 0, -42.1), Vector3(45.2, 0, -43.8), Vector3(45.2, 0, -61.8), Vector3(18.8, 0, -44.0), Vector3(32.0, 0, -66.3), Vector3(18.8, 0, -53.2)], func() -> int: return _reed_state)
	# the keepers' garden: reeds higher than a man in stone troughs, right round the walls
	for t: Array in [[25.4, -66.4, 5.4, true], [38.6, -66.4, 5.4, true], [27.6, -39.6, 5.6, true], [36.4, -39.6, 6.4, true]]:
		dress_.reeds(Vector3(t[0], 0, t[1]), t[2], t[3], 3.0)
	for t: Array in [[45.4, -55.6, 7.4], [18.6, -48.6, 5.6]]:
		dress_.reeds(Vector3(t[0], 0, t[1]), t[2], false, 3.0)
	# a runnel from the troughs to a round of still water in the middle, a finger deep
	dress_.roundel(Vector3(32, 0, -53), 5.6, true)
	dress_.roundel(Vector3(32, 0.002, -53), 2.2)
	for s: float in [-1.0, 1.0]:
		_block(Vector3(0.9, 0.012, 7.4), Vector3(32, 0.006, -53 + s * 9.4), dress_.wet, false)
		_block(Vector3(7.4, 0.012, 0.9), Vector3(32 + s * 9.4, 0.006, -53), dress_.wet, false)
	dress_.basin(Vector3(42.4, 0, -64.4), 0.9)
	for at: Vector3 in [Vector3(25.6, 6.0, -53), Vector3(38.4, 6.0, -53)]:
		dress_.hoop(at, 1.7, h - 0.3, 2.0)
	# a crystal at one end, a gate at the other, and not long between its ring and the gate's fall
	_timed_gate = door_at(Vector3(46.5, 0, -47), false, true)
	_timed_switch = _switch(Vector3(19.4, 0, -59.0))
	# (and one on the far side, so the gate can never shut her in)
	for c: CrystalSwitch in [_timed_switch, _switch(Vector3(51.0, 0, -53.6))]:
		c.struck.connect(func() -> void:
			if _timed <= 0.0:
				_move_door(_timed_gate, true)
			_timed = GATE_TIME)
	_link(Vector3(46, 0, -47), Vector3(50, 0, -47))
	# the nook: a long glide, or two shorter ones by way of the pile
	_shell(50, 72, -39, -61, {"w": [-47.0], "s": [63.5]}, false, false, [], 8.0, "ribs")
	_block(Vector3(11.0, 1.0, 3.6), Vector3(66.5, -0.5, -40.8), _stone)
	_block(Vector3(11.0, 6.0, 3.6), Vector3(66.5, -4.0, -40.8), _stone_dark, false)
	_safe(61, 72, -39, -42.6, Vector3(63.5, 0.3, -40.4))
	_block(Vector3(4.0, 1.0, 22.0), Vector3(52, -0.5, -50), _stone)
	_block(Vector3(13.5, 1.0, 11.5), Vector3(65.25, -0.5, -55.25), _stone)
	_block(Vector3(13.5, 6.0, 11.5), Vector3(65.25, -4.0, -55.25), _stone_dark, false)
	_pool(54, 72, -39, -61)
	_pile(Vector3(58.3, 0, -46.0), 1.5)
	_safe(50, 54, -39, -61, Vector3(52, 0.3, -47))
	_safe(58.5, 72, -49.5, -61, Vector3(61, 0.3, -52.5))
	_nook_chest = _chest("", Vector3(70.2, 0, -55.0), -PI / 2.0, "shrine_shard")
	_nook_chest.opened.connect(func() -> void: GameState.add_shard())
	pots([Vector3(70.8, 0, -51.0), Vector3(71.0, 0, -59.6), Vector3(51.0, 0, -40.4)])
	# the heron it is named for, in stone, among its reeds
	dress_.reeds(Vector3(64.0, 0, -60.4), 7.0, true, 2.8)
	dress_.reeds(Vector3(71.4, 0, -58.0), 2.2, false, 2.4)
	dress_.roundel(Vector3(65.0, 0, -55.2), 3.0)
	_nook_heron(Vector3(65.0, 0, -58.6))
	dress_.fallen(Vector3(68.4, 0, -40.2), 1.45)
	# the heron's old nest, and something has moved into it
	_spawn("dropnest", Vector3(63.0, 0.05, -53.5))


## The reed gallery's company: there among the reeds, still, from before she could see in.
func _ready_reeds() -> void:
	for q: Array in [["cinderling", Vector3(24.5, 0.3, -52)], ["boot", Vector3(31, 0.05, -44.5)], ["moth", Vector3(28, 3.2, -47)], ["dropnest", Vector3(25.5, 0.05, -45.5)], ["stilt", Vector3(32.5, 0.1, -53)]]:
		var kind: String = q[0]
		var at: Vector3 = q[1]
		var f: Node3D = _spawn(kind, at)
		FoeKit.hold(f, true)
		_reed_foes.append(f)
	# it stands among the reeds like something made to stand there, till the small ones are nearly done
	(_reed_foes.back() as EliteStilt).hold_back(_reed_foes.slice(0, 4))


func _start_reeds() -> void:
	_reed_state = 1
	_move_door(_reed_door, false)
	if _reed_foes.is_empty():
		_ready_reeds()
	for f: Variant in _reed_foes:
		FoeKit.hold(f, false)


## Company on the floor the tide uncovers: put down (held still) as the water starts to go out, so that it is there
## as the floor comes up out of it, and let go when she walks in. Washed away when the tide comes back, unless met.
func _low_pack(key: String, x0: float, x1: float, zs: float, zn: float, list: Array) -> void:
	_low_packs.append({"key": key, "rect": Rect2(x0, zn, x1 - x0, zs - zn), "list": list, "ready": []})


func _tick_low_packs(p: Vector3) -> void:
	if _tide_high:
		return
	for pk: Dictionary in _low_packs:
		if _said.has(pk["key"]):
			continue
		var ready: Array = pk["ready"]
		if ready.filter(func(f: Variant) -> bool: return is_instance_valid(f)).is_empty():
			ready.clear()
			for q: Array in pk["list"]:
				for f: Node3D in _spawn_all(q[0], (q[1] as Vector3) + Vector3(0, LOW, 0)):
					FoeKit.hold(f, true)
					ready.append(f)
					_low_foes.append(f)
		if p.y < -2.0 and (pk["rect"] as Rect2).has_point(Vector2(p.x, p.z)):
			_said[pk["key"]] = true
			for f: Variant in ready:
				FoeKit.hold(f, false)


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
				if f is FoeTwigling and (f as FoeTwigling).pack_ != null and is_instance_valid((f as FoeTwigling).pack_.coal):
					(f as FoeTwigling).pack_.coal.queue_free()      # and their coal goes out under the water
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
	var h := 9.0
	_shell(-9, 13, -38, -62, {"s": [0.0], "w": [-60.0]}, false, false, [], h, "ribs")
	_block(Vector3(22, 1.0, 4.0), Vector3(2, -0.5, -40), _stone)
	_block(Vector3(22, 1.0, 4.0), Vector3(2, -0.5, -60), _stone)
	_safe(-9, 13, -38, -42, Vector3(0, 0.3, -39.6))
	_safe(-9, 13, -58, -62, Vector3(0, 0.3, -60.3))
	# the basin: deep, with an arch under the north ledge and the vestry's mouth in the east side
	_block(Vector3(22, 1.0, 16), Vector3(2, -8.5, -50), _stone_dark)
	_wall(-10, 14, -41.5, true, -8, -1)
	_wall(-10, 0, -58.5, true, -8, -1)
	_wall(4, 14, -58.5, true, -8, -1)
	_wall(0, 4, -58.5, true, -8, LOW - 0.05)
	_wall(0, 4, -58.5, true, LOW + 3.2, -1)
	_wall(-58, -42, -9.5, false, -8, 0)
	_wall(-58, -51, 13.5, false, -8, 0)
	_wall(-45, -42, 13.5, false, -8, 0)
	_wall(-51, -45, 13.5, false, -8, LOW - 0.05)
	_wall(-51, -45, 13.5, false, -1.1, 0)
	_tide_water(-9, 13, -42, -58)
	_raft(1.0, -45.5)
	_raft(5.8, -50.0)
	_raft(11.3, -48.0)
	_raft(2.0, -55.5)
	_tide_stone("south", Vector3(10.5, 0, -40.0))
	_tide_stone("north", Vector3(9.5, 0, -60.8))
	_plaque(Vector3(-5.5, 0, -38.5), PI, TIDE)
	pots([Vector3(-8.0, 0, -38.8), Vector3(12.0, 0, -38.8), Vector3(12.0, 0, -61.0)])
	# a keeper as tall as the hall stands on the bottom of it, and the tide goes up and down him
	dress_.colossus(Vector3(-5.6, 0, -50.0), -8.0, 5.4, PI / 2.0)
	dress_.hoop(Vector3(5.0, 6.0, -50.0), 1.8, h + 2.0, 2.0)
	_spawn("moth", Vector3(0, 3.2, -50))
	var glow := OmniLight3D.new()
	glow.light_color = Color(0.2, 0.8, 0.9)
	glow.light_energy = 2.0
	glow.omni_range = 18.0
	glow.position = Vector3(2, -2.5, -50)
	add_child(glow)
	_say_once("tide", -9, 13, -38, -42, "Flick: \"See that blue stone? It hums when I get close to it.\"")
	# the drowned vestry, under the reed gallery: dry only at low water
	_block(Vector3(8, 1.0, 6), Vector3(17, LOW - 0.5, -48), _stone)
	_wall(14, 22, -51.5, true, LOW - 0.5, -1.1)
	_wall(14, 22, -44.5, true, LOW - 0.5, -1.1)
	_wall(-52, -50, 21.5, false, LOW - 0.5, -1.1)
	_wall(-46, -44, 21.5, false, LOW - 0.5, -1.1)
	_wall(-50, -46, 21.5, false, LOW - 0.5, LOW - 0.04)
	# a tall shaft where she comes in (it stands in the dead ground between the cistern and the gallery
	# above, so the camera has room), and a low alcove under the gallery for the chest
	_block(Vector3(5, 0.5, 8), Vector3(19.5, -0.85, -48), _stone_dark)
	_wall(14, 17, -51.5, true, -1.1, 2.2)
	_wall(14, 17, -44.5, true, -1.1, 2.2)
	_wall(-52, -44, 17.5, false, -1.1, 2.2)
	_block(Vector3(4.2, 0.5, 9), Vector3(15.5, 2.45, -48), _roof, false)      # (inside the walls on both sides: flush with their faces it showed as a black bar in the cistern and the gallery)
	_block(Vector3(0.5, 0.45, 6.0), Vector3(17.2, -1.3, -48), _trim, false)
	var glim := Mats.toon(Color(0.5, 0.9, 1.0), {"emission": Color(0.5, 1.5, 2.0), "outline": 0.0})
	for z: float in [-50.6, -45.4]:
		# drowned vestments: stone pegs along the walls, a cold light over each
		_block(Vector3(0.5, 2.4, 0.5), Vector3(16.0, LOW + 1.2, z), _trim)
		_part(self, MeshKit.gem(6, 0.5, 0.9, 0.9, 0.1), glim, Vector3(16.0, LOW + 2.75, z), Vector3(0.3, 0.4, 0.3))
	var shaft := OmniLight3D.new()
	shaft.light_color = Color(0.5, 0.9, 1.0)
	shaft.light_energy = 1.6
	shaft.omni_range = 8.0
	shaft.position = Vector3(15.5, 0.6, -48)
	add_child(shaft)
	_tide_water(13, 21, -45, -51)
	_low_safe(13, 21, -45, -51, Vector3(15.5, LOW + 0.3, -48.0))
	_low_safe(0, 4, -58, -66, Vector3(2.0, LOW + 0.3, -60.4))
	_low_safe(0, 4, -86, -92, Vector3(2.0, LOW + 0.3, -89.0))
	_tide_stone("vestry", Vector3(14.3, LOW, -45.9))
	_vestry_chest = key_chest(Vector3(67.0, 2.7, -86.4), 0.0, false, "k_vestry")      # (at the top of the mill)
	var keep: Node3D = _root
	var low := Node3D.new()
	low.position.y = LOW
	add_child(low)
	_root = low
	pots([Vector3(20.3, 0, -50.4), Vector3(13.8, 0, -50.3)])
	_root = keep
	var lamp := OmniLight3D.new()
	lamp.light_color = Color(0.4, 0.9, 1.0)
	lamp.light_energy = 2.2
	lamp.omni_range = 9.0
	lamp.position = Vector3(17.5, LOW + 2.2, -48)
	add_child(lamp)
	_say_once("vestry", 13, 21, -45, -51, "Flick: \"There are three little wicks here, but we don't have any fire.\"", true)
	# the undercroft passage north, under the ledge, and the lock in it
	_tunnel(2.0, -58.0, -66.0)
	_lock_span = locked_door(Vector3(2.0, LOW, -63.4), true, false, "l_span")
	_build_sluice()


# ------------------------------------------------------------------ 12, 13. the bell crypt and the keeper's loft

## A tall room of the undercroft: a sunken floor that floods, and a dry balcony along its east wall with a raft below it.
func _sunken_room(zs: float, zn: float, low_gaps: Dictionary, door_z: float, h: float = H, lid: String = "flat") -> void:
	_shell(-12, 14, zs, zn, {"e": [door_z]}, false, false, [], h, lid)
	_low_walls(-12, 14, zs, zn, low_gaps)
	var cz: float = (zs + zn) * 0.5
	var l: float = zs - zn
	_block(Vector3(26, 1.0, l), Vector3(1, LOW - 0.5, cz), _stone)
	_block(Vector3(4.0, -LOW, l), Vector3(12.0, LOW * 0.5, cz), _stone)
	_block(Vector3(0.5, 0.3, l), Vector3(10.1, 0.1, cz), _trim, false)
	_tide_water(-12, 10, zs, zn)
	_low_safe(-12, 10, zs, zn, Vector3(3.5, LOW + 0.3, zs - 3.0))
	var lift: AnimatableBody3D = _raft(8.3, door_z, LOW + 0.2)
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
		_part(self, MeshKit.tube(PackedVector3Array([Vector3(9.96, y, door_z - 0.55), Vector3(9.96, y + 0.35, door_z), Vector3(9.96, y, door_z + 0.55)]), [0.06, 0.07, 0.06], 6), bright, Vector3.ZERO)
	_safe(10, 14, zs, zn, Vector3(12.2, 0.3, door_z))
	_fill(Vector3(-1, LOW + 3.0, cz), 20.0, 1.3)
	# the drowned half of the walls: piers down to the floor, and the line the water leaves
	for z: float in [zs - l * 0.2, zs - l * 0.5, zs - l * 0.8]:
		if not _near_cut(low_gaps.get("w", []), z, 2.8):
			_part(self, MeshKit.column([[LOW, 0.55, 0.55], [LOW + 0.4, 0.40, 0.40], [-0.5, 0.32, 0.32], [-0.1, 0.45, 0.45]], 10), _trim, Vector3(-11.9, 0, z))
	_block(Vector3(22, 0.16, 0.12), Vector3(-1, -0.62, zn + 0.05), dress_.pale, false)
	_block(Vector3(22, 0.16, 0.12), Vector3(-1, -0.62, zs - 0.05), dress_.pale, false)
	_block(Vector3(0.12, 0.16, l), Vector3(-11.95, -0.62, cz), dress_.pale, false)


func _build_crypt() -> void:
	_sunken_room(-66, -86, {"s": [2.0], "n": [2.0], "w": [-83.5]}, -78.0, 8.2, "ribs")
	_tide_stone("crypt_low", Vector3(8.3, LOW, -81.3))
	_tide_stone("crypt_high", Vector3(12.5, 0, -84.6))
	# four bells along the west wall, not hung in order of size
	var sizes: Array[float] = [0.55, 0.75, 1.0, 1.3]
	var tones: Array[float] = [2.0, 1.5, 1.1, 0.72]
	var hung: Array[int] = [2, 0, 3, 1]          # south to north
	_bells.resize(4)
	for k in 4:
		var which: int = hung[k]
		var bell := ShrineBell.new(which, sizes[which], tones[which])
		bell.position = Vector3(-9.4, LOW, -69.0 - k * 3.5)
		add_child(bell)
		bell.rung.connect(_on_bell)
		_bells[which] = bell
	_crypt_plaque = _plaque(Vector3(5.6, LOW, -66.45), 0.0, "")
	(_crypt_plaque.get_parent() as Node3D).rotation.y = PI
	# once she has read the tablet, the plaque down here keeps it for her
	_crypt_plaque.action = _read_crypt
	_bell_chest = key_chest(Vector3(-1.5, LOW, -76.0), PI / 2.0, false, "k_bell")
	_hide_chest(_bell_chest)
	_tunnel(2.0, -86.0, -92.0)
	_link(Vector3(14, 0, -78), Vector3(18, 0, -78))
	_say_once("lift", 1, 11, -66, -84, "Flick: \"Why is there a raft in here? It's just lying on the floor.\"", true)
	# where the keepers knelt to listen: a round in the floor before the bells, two of them still at it, and what has fallen in
	var keep: Node3D = _root
	var low := Node3D.new()
	low.position.y = LOW
	add_child(low)
	_root = low
	dress_.roundel(Vector3(-1.5, 0, -76.0), 4.2)
	dress_.keeper(Vector3(-4.2, 0, -67.2), 0.0 + PI, 1.0)
	dress_.keeper(Vector3(-4.6, 0, -84.9), 0.0, 1.0)
	dress_.puddle(Vector3(4.2, 0, -71.4), 1.5)
	dress_.puddle(Vector3(-5.4, 0, -80.6), 1.1)
	dress_.rubble(Vector3(8.8, 0, -67.4), 1.1)
	pots([Vector3(9.2, 0, -69.4), Vector3(9.1, 0, -70.4), Vector3(-1.4, 0, -85.3)])
	_root = keep
	dress_.hoop(Vector3(-1.5, 4.6, -76.0), 1.6, 10.2, 2.4)


func _on_bell(which: int) -> void:
	if _bells_done:
		return
	if which == BELL_ORDER[_bell_progress]:
		_bell_progress += 1
		if _bell_progress == BELL_ORDER.size():
			_bells_done = true
			mark("bells")
			Reveal.show(self, _bell_chest.global_position + Vector3(0, 0.5, 0), func() -> void: _show_chest(_bell_chest))
		return
	var got: int = _bell_progress
	_bell_progress = 1 if which == BELL_ORDER[0] else 0
	_bell_fails += 1
	Sfx.play("hurt", -10.0, 0.5)
	GameState.show_message("The bells go quiet. That was not the right song.\n\n" + ["The first bell was wrong.", "The first bell was right, but the second was wrong.", "The first two bells were right, but the third was wrong.", "The first three bells were right, but the fourth was wrong.", "The first four bells were right, but the last one was wrong. The song ends the way it began."][got])
	if _bell_fails == 3:
		GameState.show_message("Flick: \"The little bell is so high that it tickles my ears! And the big one makes my feet shake.\"")


## The crypt's plaque. Before the loft it sends her there; after it, it saves her the climb.
func _read_crypt() -> void:
	if done("round_read"):
		GameState.show_message("THE BELL ROOM\n\nYou remember the tablet upstairs:\n\nThe one drop, high and thin. Then the brook, the river, and the mere, with the deepest voice. Then the one drop again.\n\nThat makes five strokes. The smaller the bell, the higher its voice.")
	else:
		GameState.show_message("THE BELL ROOM\n\nThese four bells have to be rung in the right order.\n\nThe keeper wrote the song on a tablet. It is upstairs, where it is dry.")


func _build_loft() -> void:
	var h := 7.8
	_shell(18, 42, -71, -95, {"w": [-78.0], "e": [-82.0]}, true, false, ["e"], h, "beams")
	deeps.walls(18, 42, -71, -95, 0.0, h, {"e": [[-82.0, 2.7, 3.2]]}, ["e"])
	for q: Vector2 in [Vector2(-1, 1), Vector2(1, 1), Vector2(-1, -1)]:
		deeps.cut_corner(18.0 if q.x < 0.0 else 42.0, -71.0 if q.y > 0.0 else -95.0, q.x, q.y, 3.4, 0.0, h)
	_safe(18, 42, -71, -95, Vector3(21.0, 0.3, -78.0))
	_plaque(Vector3(38.6, 0, -88.6), -PI / 2.0, ROUND, "Read the keeper's tablet", true).action = func() -> void:
		mark("round_read")
		GameState.show_message(ROUND)
	# the keeper's things: shelves, a table, a great many pots
	var wood: ShaderMaterial = dress_.wood
	var scroll_cols: Array[Color] = [Color(0.86, 0.80, 0.62), Color(0.55, 0.20, 0.16), Color(0.20, 0.40, 0.52), Color(0.80, 0.66, 0.30)]
	for shelf: Array in [[26.4, -71.4], [33.6, -71.4], [26.4, -94.6], [33.6, -94.6]]:
		var sx0: float = shelf[0]
		var z: float = shelf[1]
		var out: float = 1.0 if z < -80.0 else -1.0          # which way the shelves face into the room
		_block(Vector3(5.2, 3.2, 0.25), Vector3(sx0, 1.6, z - out * 0.15), wood)
		for x: float in [-2.6, 0.0, 2.6]:
			_block(Vector3(0.14, 3.2, 0.7), Vector3(sx0 + x, 1.6, z + out * 0.2), wood, false)
		_block(Vector3(5.2, 0.9, 0.7), Vector3(sx0, 0.45, z + out * 0.2), wood)
		for y: float in [0.95, 1.75, 2.55, 3.2]:
			_block(Vector3(5.4, 0.1, 0.8), Vector3(sx0, y, z + out * 0.2), wood, false)
		eye_box(Vector3(5.4, 2.4, 0.8), Vector3(sx0, 2.1, z + out * 0.2))
		# the keeper's scrolls and jars
		for row in 3:
			for k in 11:
				if _rng.randf() < 0.25:
					continue
				var sx: float = sx0 - 2.3 + k * 0.46 + _rng.randf_range(-0.05, 0.05)
				var sy: float = 1.0 + row * 0.8
				var col: Color = scroll_cols[_rng.randi() % 4]
				if _rng.randf() < 0.7:
					_part(self, MeshKit.column([[0.0, 0.07, 0.07], [0.55, 0.07, 0.07]], 8), Mats.toon(col, {"outline": 0.008}), Vector3(sx, sy + 0.08, z + out * 0.0)).rotation.x = out * PI / 2.0
				else:               # (a jar: the sword breaks it)
					var jar := Breakable.stand(self, Vector3(sx, sy, z + out * 0.3), k * 1.7, "pot", Vector3(0.28, 0.34, 0.28))
					_part(jar, WorldProps.mesh("keeper_jar", func() -> Mesh: return MeshKit.column([[0.0, 0.09, 0.09], [0.16, 0.14, 0.14], [0.30, 0.08, 0.08], [0.34, 0.10, 0.10]], 8)), Mats.toon(col.darkened(0.2), {"kind": "pottery", "outline": 0.008}), Vector3.ZERO)
					WorldProps.cyl(jar, 0.13, 0.34)
	_loft_table(Vector3(38.4, 0, -92.4), 0.0)
	_part(self, MeshKit.round_box(Vector3(0.9, 0.03, 0.6), 0.01), Mats.toon(Color(0.86, 0.80, 0.62), {"outline": 0.006}), Vector3(38.2, 0.92, -92.4))
	_part(self, MeshKit.column([[0.0, 0.05, 0.05], [0.18, 0.04, 0.04], [0.2, 0.07, 0.07]], 8), _gold, Vector3(39.1, 0.9, -92.1))
	# where he slept: a cot against the west wall with a blanket of the shrine's blue, a stool, a rug
	_block(Vector3(1.5, 0.42, 3.0), Vector3(19.0, 0.21, -88.0), wood)
	_block(Vector3(1.36, 0.22, 2.8), Vector3(19.0, 0.50, -88.0), Mats.toon(Color(0.80, 0.76, 0.64), {"outline": 0.01}), false)
	_block(Vector3(1.46, 0.14, 1.9), Vector3(19.0, 0.58, -87.6), Mats.toon(banner_color, {"outline": 0.01, "grain": 0.3, "grain_scale": 6.0}), false)
	_block(Vector3(0.9, 0.2, 0.5), Vector3(19.0, 0.68, -89.1), Mats.toon(Color(0.88, 0.85, 0.76), {"outline": 0.01}), false)
	_block(Vector3(1.6, 1.0, 0.16), Vector3(19.0, 0.5, -89.55), wood, false)
	var stool := Breakable.stand(self, Vector3(20.6, 0, -89.2), 0.0, "stool", Vector3(0.52, 0.5, 0.52))
	_part(stool, MeshKit.column([[0.0, 0.20, 0.20], [0.44, 0.22, 0.22], [0.5, 0.26, 0.26]], 10), wood, Vector3.ZERO)
	WorldProps.cyl(stool, 0.22, 0.5)
	var rug := Mats.toon(Color(0.42, 0.14, 0.14), {"color2": Color(0.24, 0.08, 0.12), "gradient": 1.0, "outline": 0.0, "grain": 0.4, "grain_scale": 8.0})
	_part(self, MeshKit.column([[0.0, 3.2, 3.2], [0.014, 3.2, 3.2]], 40), rug, Vector3(30.0, 0, -83.0))
	_part(self, MeshKit.ring(3.05, 3.05, Vector2(0.012, 0.09), 44), _gold, Vector3(30.0, 0.014, -83.0))
	_part(self, MeshKit.ring(1.9, 1.9, Vector2(0.012, 0.05), 36), _gold, Vector3(30.0, 0.014, -83.0))
	dress_.border(18, 42, -71, -95, 1.7, 0.5)
	# his nets, hung up to dry between the beams, and floats of green glass
	var glass := Mats.toon(Color(0.24, 0.62, 0.50), {"outline": 0.01, "spec": 1.0, "emission": Color(0.02, 0.10, 0.08)})
	for k in 7:
		var a := Vector3(18.5, 5.4, -83.0 - k * 0.55)
		_part(self, MeshKit.tube(MeshKit.bezier(a, a + Vector3(0.3, -0.9, 0), a + Vector3(0.1, -1.9, -0.1), a + Vector3(0.25, -2.7 + 0.2 * (k % 2), 0.05), 6), [0.02, 0.02, 0.02, 0.02, 0.02, 0.02, 0.02], 5), wood, Vector3.ZERO)
	for y: float in [5.4, 4.8, 4.2, 3.6, 3.0]:
		_part(self, MeshKit.tube(PackedVector3Array([Vector3(18.62, y, -82.9), Vector3(18.74, y - 0.12, -84.65), Vector3(18.62, y, -86.4)]), [0.02, 0.02, 0.02], 5, Vector3.UP), wood, Vector3.ZERO)
	for k in 4:
		_part(self, _ball, glass, Vector3(18.75, 3.0 - 0.1 * (k % 2), -83.2 - k * 0.95), Vector3.ONE * 0.17)
	dress_.hoop(Vector3(30.0, 5.2, -83.0), 1.7, h - 0.3, 2.2)
	pots([Vector3(38.0, 0, -71.9), Vector3(37.2, 0, -71.8), Vector3(41.2, 0, -78.6), Vector3(36.7, 0, -94.2), Vector3(41.2, 0, -90.6), Vector3(22.6, 0, -71.8), Vector3(23.2, 0, -72.4), Vector3(22.4, 0, -94.0)])
	_coin_chest("shrine_purse", "You find an old purse with a DAWN SUNSTONE in it, worth twenty.", Vector3(40.8, 0, -76.0), -PI / 2.0, 20)
	_spawn("brute", Vector3(31, 0.9, -84.5))
	_spawn("kettle", Vector3(26.5, 0.05, -77.0))


# ------------------------------------------------------------------ 14. the well of rising

func _build_well() -> void:
	_sunken_room(-92, -116, {"s": [2.0]}, -104.0, 8.6, "dome")
	# the only tide-stone down here stands behind bars: nothing but fire will reach it
	# (the bars stand well clear of it: a sword swung through them must fall short)
	_tide_stone("well_low", Vector3(-11.0, LOW, -104.0))
	for z: float in [-106.5, -101.5]:
		_block(Vector3(3.7, 3.6, 1.0), Vector3(-10.15, LOW + 1.8, z), _stone_dark)
	_block(Vector3(3.7, 0.5, 6.0), Vector3(-10.15, LOW + 3.85, -104.0), _stone_dark)
	var keep: Node3D = _root
	var low := Node3D.new()
	low.position.y = LOW
	add_child(low)
	_root = low
	_grate(Vector3(-8.3, 1.8, -104.0), Vector3(0.3, 3.6, 4.0))
	var cell := OmniLight3D.new()
	cell.light_color = Color(0.4, 0.9, 1.0)
	cell.light_energy = 2.4
	cell.omni_range = 5.0
	cell.position = Vector3(-10.2, 2.6, -104.0)
	_root.add_child(cell)
	# (out of reach behind the bars, so it can be generous: a bolt that passes close still rings the stone)
	var catch := StaticBody3D.new()
	catch.position = Vector3(-11.0, 0.9, -104.0)
	var ccs := CollisionShape3D.new()
	var ccy := CylinderShape3D.new()
	ccy.radius = 1.0
	ccy.height = 1.8
	ccs.shape = ccy
	catch.add_child(ccs)
	_root.add_child(catch)
	pots([Vector3(-10.8, 0, -93.2), Vector3(-9.9, 0, -93.0), Vector3(-10.8, 0, -114.8), Vector3(8.6, 0, -114.8)])
	# rings in the floor, one inside the other, as if a drop had just fallen in the middle of it
	for r: float in [2.2, 4.4, 6.8]:
		_part(_root, MeshKit.ring(r, r, Vector2(0.015, 0.16), 56), dress_.pale, Vector3(-0.5, 0.01, -104.0))
	dress_.puddle(Vector3(-5.6, 0, -96.4), 1.3)
	dress_.puddle(Vector3(3.6, 0, -112.4), 1.6)
	dress_.fallen(Vector3(-7.6, 0, -114.6), PI * 0.5)
	dress_.rubble(Vector3(-11.0, 0, -109.0), 1.2)
	dress_.keeper(Vector3(8.8, 0, -93.2), PI, 0.95)
	_root = keep
	_tide_stone("well_high", Vector3(12.5, 0, -114.6))
	_plaque(Vector3(5.6, LOW, -92.45), PI, "THE RISING WELL\n\nThe keepers rode the water up to the next floor. The stone that calls the water is behind bars, and nobody can reach it by hand.")
	_link(Vector3(14, 0, -104), Vector3(18, 0, -104))


func _well_foes() -> void:
	_low_pack("well_foes", -12, 14, -92.0, -116.0, [["brute", Vector3(-3, 0.9, -109)], ["lodger", Vector3(-6, 0.05, -98)]])


# ------------------------------------------------------------------ 8. the sunken span

func _build_span() -> void:
	var h := 8.6
	_shell(-46, -18, -71, -93, {"e": [-74.0], "s": [-42.0], "n": [-20.5]}, false, false, [], h, "beams")
	deeps.cut_corner(-46, -93, -1, -1, 5.0, 0.0, h)
	_block(Vector3(4.0, 1.0, 22.0), Vector3(-20, -0.5, -82), _stone)
	_block(Vector3(14.0, 1.0, 4.0), Vector3(-39, -0.5, -73), _stone)
	_pool(-46, -22, -71, -93)
	_wall(-81, -70, -31.5, false, -6.0, h)            # the pier that keeps the two ledges apart
	_pile(Vector3(-28.0, 0, -86.0), 1.5)
	_pile(Vector3(-35.5, 0, -86.5), 1.5)
	_pile(Vector3(-35.5, 0, -79.2), 1.5)
	_safe(-22, -18, -71, -93, Vector3(-20, 0.3, -76.0))
	_safe(-46, -32, -71, -75, Vector3(-37.0, 0.3, -73.0))
	_lock_pike = locked_door(Vector3(-42, 0, -70.5), true, false, "l_pike")
	_plaque(Vector3(-18.5, 0, -80.0), -PI / 2.0, "THE SUNKEN BRIDGE\n\nThis bridge is under water now.")
	pots([Vector3(-18.7, 0, -84.4), Vector3(-18.6, 0, -83.4), Vector3(-45.2, 0, -72.0), Vector3(-18.8, 0, -92.2)])
	_block(Vector3(0.7, 0.012, 22.0), Vector3(-21.6, 0.006, -82.0), dress_.pale, false)
	_block(Vector3(14.0, 0.012, 0.7), Vector3(-39.0, 0.006, -74.6), dress_.pale, false)
	# what the bridge stood on: two broken piers far out, and a run of its roadway lying on the bottom
	for q: Array in [[Vector3(-42.0, 0, -80.0), 2.6, 0.9], [Vector3(-42.6, 0, -87.0), 4.4, 0.8], [Vector3(-24.0, 0, -91.4), 3.2, 0.7]]:
		var at: Vector3 = q[0]
		var top: float = q[1]
		var r: float = q[2]
		_part(self, MeshKit.column([[-6.4, r * 1.3, r * 1.3], [-1.4, r * 1.1, r * 1.1], [-1.2, r * 1.3, r * 1.3], [-0.9, r, r], [top - 0.5, r * 0.92, r * 0.92], [top, r * 0.55, r * 0.35]], 12), _stone, at)
		_part(self, MeshKit.ring(r * 1.02, r * 1.02, Vector2(0.08, 0.08), 22), _gold, at + Vector3(0, -0.7, 0))
		dress_.solid(at + Vector3(0, -4, 0), r, top + 4.0)
	var slab: MeshInstance3D = _part(self, MeshKit.round_box(Vector3(3.2, 0.5, 5.6), 0.1, 0.08, 9), _stone, Vector3(-41.4, -3.0, -83.6))
	slab.rotation = Vector3(0.42, 0.2, 0.1)
	dress_.keeper(Vector3(-18.9, 0, -88.0), -PI / 2.0, 0.95)
	dress_.hoop(Vector3(-30.0, 5.6, -84.0), 1.6, h - 0.3, 2.2)
	_spawn("moth", Vector3(-29, 3.2, -82))
	_link(Vector3(-42, 0, -67), Vector3(-42, 0, -71))


# ------------------------------------------------------------------ 9. the pike's pool (the wand)

func _build_pike() -> void:
	var h := 9.2
	_shell(-46, -18, -39, -67, {"n": [-42.0], "s": [-20.0]}, false, false, [], h, "dome")
	_block(Vector3(28, 1.0, 7.0), Vector3(-32, -0.5, -63.5), _stone)
	_block(Vector3(28, 1.0, 7.0), Vector3(-32, -0.5, -42.5), _stone)
	_block(Vector3(7.0, 1.0, 14.0), Vector3(-42.5, -0.5, -53), _stone)
	_block(Vector3(7.0, 1.0, 14.0), Vector3(-21.5, -0.5, -53), _stone)
	_pool(-39, -25, -46, -60)
	_safe(-46, -18, -39, -67, Vector3(-38.5, 0.3, -63.5))
	_pike_door = door_at(Vector3(-42, 0, -67.5), true, false)
	_pike_gate = _gate(Vector3(-20, 0, -38.5), true)
	_pike_switch = _switch(Vector3(-20, 0, -30.0))
	_pike_switch.struck.connect(func() -> void:
		if _pike_gate.position.y > 0.0 and not done("pike_gate"):
			mark("pike_gate")
			Reveal.show(self, _pike_gate.global_position, func() -> void: _drop_gate(_pike_gate)))
	_wand_chest = _chest("You found the SUNSTONE WAND!\n\nTap {flare} to shoot a bolt of fire. Hold {flare} and let go to send out a ring of fire all around you.", Vector3(-32, 0, -64.6), 0.0, "wand")
	_wand_chest.opened.connect(func() -> void:
		GameState.show_message("Flick: \"A wand! That's so cool! Try it on something. But not on me, please.\"")
		GameState.show_message("Flick: \"I don't like the grey one in that painting. He's in all of them, and he never has a face.\"")
		GameState.set_objective("Look deeper into the shrine")
		GameState.show_message("Flick: \"There are bars across the way out, and a crystal behind them.\""))
	# the painting Flick does not like: on the wall over the chest
	mural(Vector3(-34.9, 1.9, -66.85), 0.0, "This mural shows a red-haired girl at the edge of a pool. She is holding out a wand, and the water moves away from her feet.\n\nA tall grey figure stands close behind her. It has no face.", Color(0.20, 0.45, 0.60), true)
	# the quay round the pool: a pale kerb, bollards down its sides where the keepers tied their boats, and the keepers
	for s: float in [-1.0, 1.0]:
		_block(Vector3(15.4, 0.012, 0.7), Vector3(-32, 0.006, -53 + s * 7.35), dress_.pale, false)
		_block(Vector3(0.7, 0.012, 14.0), Vector3(-32 + s * 7.35, 0.006, -53), dress_.pale, false)
	dress_.border(-46, -18, -39, -67, 1.7, 0.4)
	for q: Vector2 in [Vector2(-1, -0.5), Vector2(1, -0.5), Vector2(-1, 0.5), Vector2(1, 0.5)]:
		var at := Vector3(-32 + q.x * 7.55, 0, -53 + q.y * 7.0)
		_part(self, MeshKit.column([[0.0, 0.26, 0.26], [0.1, 0.18, 0.18], [0.55, 0.16, 0.16], [0.62, 0.27, 0.27], [0.74, 0.22, 0.22]], 12), _trim, at)
		_part(self, MeshKit.ring(0.21, 0.21, Vector2(0.05, 0.05), 16), _gold, at + Vector3(0, 0.40, 0))
		dress_.solid(at, 0.2, 0.74)
	for q: Array in [[Vector3(-45.1, 0, -48.0), PI / 2.0], [Vector3(-45.1, 0, -58.0), PI / 2.0], [Vector3(-18.9, 0, -48.0), -PI / 2.0], [Vector3(-18.9, 0, -58.0), -PI / 2.0]]:
		dress_.keeper(q[0], q[1], 1.0)
	dress_.fallen(Vector3(-41.6, 0, -40.0), PI * 0.5)
	dress_.bench(Vector3(-24.4, 0, -66.5), 4.0, true)
	dress_.basin(Vector3(-19.4, 0, -65.6), 0.95)
	dress_.hoop(Vector3(-32, 6.6, -53), 2.4, h + 2.2, 2.6)
	if GameState.has_item("wand") or done("pike"):
		# the Old Pike stays beaten (and if she left without opening its chest, the chest is still there)
		_pike_state = 2
	else:
		_hide_chest(_wand_chest)
		_pike = ShrineLurker.new(true)
		_pike.active = false
		_pike.wake_range = 30.0
		# eight places to come up, all round the rim: wherever she stands, one of them is near
		_pike.spots = [Vector3(-32, 0, -46.9), Vector3(-32, 0, -59.1), Vector3(-38.1, 0, -53), Vector3(-25.9, 0, -53), Vector3(-38.1, 0, -46.9), Vector3(-25.9, 0, -46.9), Vector3(-38.1, 0, -59.1), Vector3(-25.9, 0, -59.1)]
		_pike.position = Vector3(-32, 0, -59.1)
		add_child(_pike)
		_pike.died.connect(_on_pike_down)
	fight_pots("pike", [Vector3(-18.8, 0, -62.6), Vector3(-18.8, 0, -43.0), Vector3(-45.2, 0, -43.6), Vector3(-45.3, 0, -63.0), Vector3(-30.0, 0, -39.7)], func() -> int: return _pike_state)


func _on_pike_down() -> void:
	_pike_state = 2
	_move_door(_pike_door, true)
	mark("pike")
	Reveal.show(self, _wand_chest.global_position + Vector3(0, 0.5, 0), func() -> void: _show_chest(_wand_chest))


# ------------------------------------------------------------------ 15. the hall of three doors

func _build_three_doors() -> void:
	var h := 9.0
	_shell(18, 46, -99, -127, {"w": [-104.0], "n": [25.0, 32.0, 39.0]}, true, false, [], h, "ribs")
	deeps.cut_corner(18.0, -99.0, -1.0, 1.0, 3.0, 0.0, h)
	deeps.cut_corner(46.0, -99.0, 1.0, 1.0, 5.0, 0.0, h)
	_safe(18, 46, -99, -127, Vector3(20.5, 0.3, -104.0))
	_plaque(Vector3(32, 0, -117.4), 0.0, DOORS, "Read the tablet", true)
	_door3("shadow", 25.0)
	_door3("echo", 32.0)
	_door3("reflection", 39.0)
	# a strip of still water runs to each door: one dull, one ringed, and one as clear as glass
	for x: float in [25.0, 32.0, 39.0]:
		_block(Vector3(3.4, 0.012, 6.6), Vector3(x, 0.006, -122.6), dress_.pale, false)
		_block(Vector3(2.4, 0.016, 5.8), Vector3(x, 0.008, -122.6), dress_.wet, false)
	dress_.roundel(Vector3(32, 0, -109.5), 6.2)
	# whatever stands on the one side stands on the other as well, the wrong way about
	for s: float in [-1.0, 1.0]:
		dress_.keeper(Vector3(32 + s * 3.5, 0, -126.0), 0.0, 1.05)
		dress_.pier(Vector3(32 + s * 12.4, 0, -122.6), h, 0.42)
		dress_.basin(Vector3(32 + s * 12.4, 0, -118.6), 0.95)
		dress_.bench(Vector3(32 + s * 13.5, 0, -112.4), 4.6, false)
		dress_.hoop(Vector3(32 + s * 6.8, 6.0, -111.0), 1.7, h + 1.0, 2.2)
	pots([Vector3(39.4, 0, -99.8), Vector3(38.5, 0, -99.7), Vector3(18.9, 0, -108.2), Vector3(18.9, 0, -125.6), Vector3(45.1, 0, -125.6), Vector3(29.0, 0, -99.7)])
	_spawn("stilt", Vector3(32, 0.1, -109.5))
	_spawn("cinderling", Vector3(27, 0.3, -106))
	_link(Vector3(39, 0, -127), Vector3(39, 0, -131))


func _door3(id: String, x: float) -> void:
	var d := door_at(Vector3(x, 0, -127.5), true, true)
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
	it.position = Vector3(x, 1.0, -126.4)
	add_child(it)
	_three[id] = {"door": d, "inter": it}


func _choose_door(id: String) -> void:
	if _three_done:
		return
	if id == "reflection":
		_three_done = true
		for k: String in _three:
			(_three[k]["inter"] as Interactable).enabled = false
		var door: StaticBody3D = _three[id]["door"]
		mark("three")
		GameState.show_message("You reach out, and another hand reaches out of the dark stone to meet yours. It is your reflection.")
		Reveal.show(self, door.global_position, func() -> void: _move_door(door, true))
		return
	var ember: Node3D = get_tree().get_first_node_in_group("player")
	if ember:
		ember.global_position = Vector3(20.5, 0.3, -104.0)
		(ember as CharacterBody3D).velocity = Vector3.ZERO
	Sfx.play("flame", -6.0, 0.6)
	var live: int = 0
	for m: Variant in _three_moths:
		if is_instance_valid(m):
			live += 1
	if live < 3:
		_three_moths.append(_spawn("moth", Vector3(32, 3.4, -115)))
	if id == "shadow":
		GameState.show_message("This is the wrong door. You step into the dark, and you come out where you started.\n\nA shadow follows you, and something drops from the ceiling.")
	else:
		GameState.show_message("This is the wrong door. You hear your own footsteps, and you come out where you started.\n\nAn echo answers, and something drops from the ceiling.")


# ------------------------------------------------------------------ 16. the long water

func _build_long_water() -> void:
	var h := 11.0
	_shell(21, 43, -131, -159, {"s": [39.0], "n": [32.0]}, false, false, [], h, "beams")
	_block(Vector3(22, 1.0, 6.0), Vector3(32, -0.5, -134), _stone)
	_block(Vector3(22, 1.0, 6.0), Vector3(32, -0.5, -156), _stone)
	_pool(21, 43, -137, -153)
	_safe(21, 43, -131, -137, Vector3(37.0, 0.3, -134.0))
	_safe(21, 43, -153, -159, Vector3(28.5, 0.3, -156.0))
	_lock_long = locked_door(Vector3(39, 0, -131.5), true, false, "l_long")
	_plaque(Vector3(33.0, 0, -131.6), PI, "THE LONG WATER\n\nThis boat has no oars. It only moves while a fire is burning in its bowl.")
	deeps.build_barge()
	# two drowned keepers, up to the chest in it, holding up what is left of the roof
	for at: Vector3 in [Vector3(33.4, -2.4, -140.2), Vector3(34.6, -2.4, -150.2)]:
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
		# what they hold up: a length of the old roof-beam, and the pier that still stands on it
		_part(self, MeshKit.round_box(Vector3(3.6, 0.62, 0.96), 0.08, 0.06, int(at.z)), _stone_dark, at + Vector3(0, 8.16, 0))
		var up: float = h + 2.4
		_part(self, MeshKit.column([[8.45, 0.85, 0.44], [8.7, 0.85, 0.44], [8.85, 0.58, 0.36], [up - 1.6, 0.56, 0.36], [up - 0.7, 0.95, 0.46], [up, 1.5, 0.48]], 12), _trim, at)
	for p: Vector3 in [Vector3(40.8, 0, -143.2), Vector3(28.2, 0, -149.6)]:
		var eel := ShrineLurker.new()
		eel.position = p
		add_child(eel)
		_lurkers.append(eel)
	_boss_door = locked_door(Vector3(32, 0, -159.5), true, true, "bd")
	warp_statue(Vector3(22.8, 0, -156.6), PI / 2.0, "Let the stone bird carry you back to the watchers", Vector3(6.0, 0.3, -17.5))
	# hearts, always, on both banks: before the crossing, and before the great door
	for q: Vector3 in [Vector3(36.6, 0, -158.0), Vector3(35.6, 0, -158.2), Vector3(22.2, 0, -132.2), Vector3(23.2, 0, -132.0)]:
		_make_pot(q, _root, true)
	pots([Vector3(28.0, 0, -158.0)])
	# the two quays
	for z: float in [-136.6, -153.4]:
		_block(Vector3(22.0, 0.012, 0.7), Vector3(32, 0.006, z), dress_.pale, false)
	dress_.roundel(Vector3(32, 0, -156.0), 1.9)
	dress_.keeper(Vector3(29.4, 0, -132.2), PI, 1.0)
	dress_.bench(Vector3(26.2, 0, -131.5), 3.2, true)
	dress_.keeper(Vector3(42.1, 0, -156.4), -PI / 2.0, 1.0)
	dress_.reeds(Vector3(40.0, 0, -158.4), 3.6, true, 2.6)
	dress_.reeds(Vector3(25.2, 0, -158.4), 3.6, true, 2.6)
	for z: float in [-140.0, -150.0]:
		dress_.hoop(Vector3(26.6, 5.6, z), 1.4, h - 0.3, 2.0)
	_link(Vector3(32, 0, -159), Vector3(32, 0, -163))


## The barge has set her down on the far side (its fire stays in from now on).
func reach_far_bank() -> void:
	if not _piles_up:
		_piles_up = true
		mark("piles")


# ------------------------------------------------------------------ 17, 18. the warden's pool and the vault

func _build_warden() -> void:
	StillwaterBody.new().free()          # (carved while the place is being built, so that nothing stutters when it wakes)
	var h := 12.0
	_shell(14, 50, -163, -199, {"s": [32.0], "n": [32.0]}, true, false, [], h, "dome")
	for q: Vector2 in [Vector2(-1, 1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, -1)]:
		deeps.cut_corner(14.0 if q.x < 0.0 else 50.0, -163.0 if q.y > 0.0 else -199.0, q.x, q.y, 7.0, 0.0, h)
	_safe(14, 50, -163, -199, Vector3(32.0, 0.3, -166.5))
	_door_pool_in = door_at(Vector3(32, 0, -162.5), true, false)
	_door_pool_out = door_at(Vector3(32, 0, -199.5), true, true)
	# a shallow round pool inlaid in the floor: only a finger deep, and the warden stands in the middle of it
	var c := Vector3(32, 0, -181)
	var shallows := Mats.toon(Color(0.16, 0.44, 0.52), {"emission": Color(0.03, 0.16, 0.2), "outline": 0.0, "spec": 0.3})
	_part(self, MeshKit.column([[0.0, 11.0, 11.0], [0.03, 11.0, 11.0]], 56), shallows, c)
	_part(self, MeshKit.ring(11.0, 11.0, Vector2(0.18, 0.05), 64), _gold, c + Vector3(0, 0.03, 0))
	for r: float in [4.6, 7.8]:
		_part(self, MeshKit.ring(r, r, Vector2(0.012, 0.09), 56), dress_.pale, c + Vector3(0, 0.03, 0))
	_needle(c + Vector3(0, 0.05, 0))
	_part(self, MeshKit.ring(14.6, 14.6, Vector2(0.012, 0.34), 72), dress_.pale, c)
	for k in 8:
		# four piers to dodge round, and eight pale paths in the floor that run in to the pool between them
		var a: float = k * TAU / 8.0
		var out := Vector3(cos(a), 0, sin(a))
		_part(self, MeshKit.tube(PackedVector3Array([c + out * 11.3 + Vector3(0, 0.006, 0), c + out * 14.3 + Vector3(0, 0.006, 0)]), [Vector2(0.008, 0.5), Vector2(0.008, 0.2)], 6, Vector3.UP), dress_.pale, Vector3.ZERO)
	for p: Vector3 in [Vector3(21, 0, -170), Vector3(43, 0, -170), Vector3(21, 0, -192), Vector3(43, 0, -192)]:
		dress_.pier(p, h + 0.6, 0.62)
	# the keepers who made it, twice as large as life, look on from the walls
	for s: float in [-1.0, 1.0]:
		for z: float in [-174.6, -187.4]:
			dress_.keeper(Vector3(32 + s * 16.9, 0, z), -s * PI / 2.0, 1.6)
		dress_.keeper(Vector3(32 + s * 7.0, 0, -197.9), 0.0, 1.6)
		dress_.basin(Vector3(32 + s * 7.0, 0, -164.4), 1.05)
		dress_.hoop(c + Vector3(s * 8.0, 7.4, 0), 2.1, h + 1.6, 2.6)
	fight_pots("warden", [Vector3(15.0, 0, -180), Vector3(15.0, 0, -182), Vector3(49.0, 0, -180), Vector3(49.0, 0, -182), Vector3(28.2, 0, -198.0), Vector3(35.8, 0, -198.0)], func() -> int: return _fight)
	_link(Vector3(32, 0, -199), Vector3(32, 0, -203))
	# the vault
	_shell(26, 38, -203, -215, {"s": [32.0]})
	_safe(26, 38, -203, -215, Vector3(32.0, 0.3, -206.0))
	mural(Vector3(26.15, 1.9, -209.0), PI / 2.0, LORE, Color(0.20, 0.45, 0.60), true)
	_sigil(Vector3(32, 3.6, -214.9))
	_block(Vector3(5, 0.4, 5), Vector3(32, 0.2, -211), _stone_dark)
	Medal.catch_up()
	_coin_chest("shrine_vault", "There is something in the chest, wrapped in a wet cloth.", Vector3(32, 0.4, -211.5), 0.0, 0).opened.connect(func() -> void: Medal.give("shrine", self))
	_exit = Interactable.new("Step into the light", 2.6, func() -> void: get_tree().call_group("main", "goto", "field"))
	_exit.position = Vector3(36.6, 1.0, -212.0)
	add_child(_exit)
	_block(Vector3(0.3, 3.6, 2.4), Vector3(37.85, 1.8, -212.0), Mats.toon(Color(0.7, 0.9, 1.0), {"emission": Color(0.8, 1.2, 1.6), "outline": 0.0}), false)


func _on_warden_down() -> void:
	_fight = 2
	_move_door(_door_pool_in, true)
	_move_door(_door_pool_out, true)
	GameState.max_hearts += 1
	GameState.heal_full()
	GameState.flags["warden_down"] = true
	GameState.set_objective(str(GameState.NEXT_GOAL["wand"]))
	GameState.found("You got a new HEART!")
	GameState.show_message("Flick: \"You did it! I think it was just doing its job.\"")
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
	# (the drowned cells lie right under it)
	if _reed_state == 0 and _reed_foes.is_empty() and _in(p, -10.0, 75.0, -10.0, -95.0) and p.y > -0.5:
		_ready_reeds()
	if _reed_state == 0 and _in(p, 19.0, 45.0, -41.5, -66.0) and p.y > -0.5:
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
			mark("f_reeds")
			Reveal.show(self, _reed_chest.global_position + Vector3(0, 0.5, 0), func() -> void: _show_chest(_reed_chest))
			GameState.show_message("Flick: \"We can't go back that way.\"")
	elif _reed_shut and _in(p, 14.0, 22.0, -13.0, -35.0) and p.y > -0.5:
		# round by the weir and over the lamps: the way she first came is a way again
		_reed_shut = false
		_move_door(_reed_door, true)
	if _timed > 0.0:
		_timed -= delta
		if _timed <= 0.0 and not _in(p, 45.5, 50.5, -45.0, -49.0):
			_move_door(_timed_gate, false)
		elif _timed <= 0.0:
			_timed = 0.5
	# the old pike wakes when she walks out along its pool
	if _pike_state == 0 and _in(p, -45.5, -18.5, -40.0, -65.5) and p.y > -0.5:
		_pike_state = 1
		_move_door(_pike_door, false)
		_pike.active = true
	# the well has company the first time the water is down
	_tick_low_packs(p)
	# the far statue wakes its twin in the hub
	if not _hub_statue.enabled and _in(p, 21, 43, -153, -159):
		_hub_statue.enabled = true
		mark("hub_statue")
	# the warden
	if _fight == 1 and _warden != null and is_instance_valid(_warden) and _warden.hp > 0 and ember is EmberPlayer:
		nudge(ember as EmberPlayer, delta, 0, _warden.hp, "Flick: \"There's a light in its chest! But it only opens for a moment.\"")
	if _fight == 0 and _warden == null and _in(p, -20, 85, -125.0, -230.0):
		# it stands in its pool from the first, a statue with its eyes shut
		_warden = ShrineWarden.new()
		_warden.position = Vector3(32, 0.1, -184.0)
		_warden.rotation.y = 0.0
		add_child(_warden)
		_warden.died.connect(_on_warden_down)
		FoeKit.hold(_warden, true)
	if _fight == 0 and _in(p, 14, 50, -165.5, -199) :
		_fight = 1
		_move_door(_door_pool_in, false)
		FoeKit.hold(_warden, false)


func _near_cut(cuts: Array, at: float, room: float) -> bool:
	return cuts.any(func(g: float) -> bool: return absf(g - at) < room)


## Dungeon.chamber(), but as high as the hall wants to be.
func _walls_up(x0: float, x1: float, zs: float, zn: float, gaps: Dictionary, open: Array, floored: bool, h: float) -> void:
	if floored:
		_block(Vector3(x1 - x0, 1.0, zs - zn), Vector3((x0 + x1) * 0.5, -0.5, (zs + zn) * 0.5), _stone)
	for side: String in ["n", "s", "e", "w"]:
		if open.has(side):
			continue
		var along_x: bool = side == "n" or side == "s"
		var fixed: float = {"n": zn - 0.5, "s": zs + 0.5, "e": x1 + 0.5, "w": x0 - 0.5}[side]
		var cuts: Array = gaps.get(side, []).duplicate()
		cuts.sort()
		var start: float = (x0 - 1.0) if along_x else zn - 1.0
		for g: float in cuts:
			_wall(start, g - 2.0, fixed, along_x, 0.0, h)
			_wall(g - 2.0, g + 2.0, fixed, along_x, 3.6, h)
			_block(Vector3(4.4, 0.3, 1.2) if along_x else Vector3(1.2, 0.3, 4.4), Vector3(g, 3.6, fixed) if along_x else Vector3(fixed, 3.6, g), _gold, false)
			start = g + 2.0
		_wall(start, (x1 + 1.0) if along_x else zs + 1.0, fixed, along_x, 0.0, h)


## A heron of green stone, three metres high, standing on one leg.
func _nook_heron(at: Vector3) -> void:
	var jade := Mats.toon(Color(0.42, 0.72, 0.62), {"outline": 0.02, "spec": 0.6, "rim": 0.6})
	_block(Vector3(1.5, 0.45, 1.5), at + Vector3(0, 0.225, 0), _stone_dark)
	_part(self, MeshKit.column([[0.45, 0.09, 0.09], [1.6, 0.07, 0.07]], 8), jade, at)
	_part(self, MeshKit.tube(PackedVector3Array([at + Vector3(0.16, 1.7, 0), at + Vector3(0.24, 1.15, 0.22), at + Vector3(0.12, 1.12, -0.12)]), [0.07, 0.05, 0.04], 7), jade, Vector3.ZERO)
	_part(self, _ball, jade, at + Vector3(0, 1.95, -0.08), Vector3(0.40, 0.46, 0.66)).rotation.x = -0.35
	_part(self, MeshKit.tube(MeshKit.bezier(at + Vector3(0, 2.15, 0.35), at + Vector3(0, 2.7, 0.75), at + Vector3(0, 2.9, 0.05), at + Vector3(0, 3.35, 0.35), 9), [0.16, 0.13, 0.10, 0.09, 0.09, 0.09, 0.09, 0.10, 0.12, 0.13], 9), jade, Vector3.ZERO)
	_part(self, MeshKit.tube(PackedVector3Array([at + Vector3(0, 3.36, 0.40), at + Vector3(0, 3.22, 1.25)]), [0.09, 0.012], 7), _gold, Vector3.ZERO)
	_part(self, MeshKit.tube(PackedVector3Array([at + Vector3(0, 2.0, -0.5), at + Vector3(0, 1.55, -1.05)]), [Vector2(0.24, 0.12), Vector2(0.05, 0.03)], 8, Vector3.RIGHT), jade, Vector3.ZERO)
	dress_.solid(at + Vector3(0, 0.45, 0), 0.5, 2.6)


## The way from the cistern's west door to the Sunken Span: round the outside of the bell crypt.
func _build_sluice() -> void:
	var h := 5.2
	_block(Vector3(8.0, 1.0, 4.0), Vector3(-13.0, -0.5, -60.0), _stone_dark)
	_block(Vector3(4.0, 1.0, 10.0), Vector3(-15.0, -0.5, -67.0), _stone_dark)
	_block(Vector3(5.0, 1.0, 4.0), Vector3(-15.5, -0.5, -74.0), _stone_dark)
	_wall(-17, -10, -57.5, true, 0.0, h)
	_wall(-65, -62, -12.5, false, 0.0, h)
	_wall(-12, -10, -62.5, true, 0.0, h)
	_wall(-70, -68, -17.5, false, 0.0, h)
	_wall(-17, -13, -76.5, true, 0.0, h)
	_block(Vector3(4.9, 0.4, 20.0), Vector3(-15.05, h + 0.2, -67.0), _roof, false)        # (short of the face of the Pike's wall)
	_block(Vector3(3.2, 0.4, 5.6), Vector3(-11.0, h + 0.2, -60.0), _roof, false)
	_block(Vector3(0.6, 0.012, 13.0), Vector3(-15.0, 0.006, -66.5), dress_.wet, false)          # the runnel down the middle of it
	_block(Vector3(5.0, 0.012, 0.6), Vector3(-12.7, 0.006, -60.0), dress_.wet, false)
	for z: float in [-63.4, -67.0, -70.6]:
		for s: float in [-1.0, 1.0]:
			_part(self, MeshKit.tube(MeshKit.bezier(Vector3(-15 + s * 1.95, 0.0, z), Vector3(-15 + s * 1.95, 3.4, z), Vector3(-15 + s * 1.5, 4.7, z), Vector3(-15, 4.8, z), 9), [0.26, 0.22, 0.2, 0.2, 0.2, 0.2, 0.2, 0.2, 0.2, 0.2], 7, Vector3.BACK), _trim, Vector3.ZERO)
		_part(self, MeshKit.gem(6, 0.5, 0.9, 0.9, 0.1), _gold, Vector3(-15, 4.6, z), Vector3(0.4, 0.45, 0.4))
	_torch(Vector3(-15.0, 3.2, -57.7))
	_torch(Vector3(-13.3, 3.2, -68.8))
	_torch(Vector3(-15.0, 3.2, -76.3))
	pots([Vector3(-16.4, 0, -58.8), Vector3(-16.3, 0, -59.8), Vector3(-13.6, 0, -75.4)])
	dress_.puddle(Vector3(-15.6, 0, -74.2), 0.9)


## The keeper's table. It is solid, whatever its legs look like.
func _loft_table(at: Vector3, yaw: float) -> void:
	var t := StaticBody3D.new()
	t.position = at
	t.rotation.y = yaw
	_part(t, MeshKit.round_box(Vector3(2.4, 0.12, 1.4), 0.04), dress_.wood, Vector3(0, 0.84, 0))
	for lx: float in [-1.0, 1.0]:
		for lz: float in [-0.5, 0.5]:
			_part(t, MeshKit.round_box(Vector3(0.14, 0.8, 0.14), 0.03), dress_.wood, Vector3(lx, 0.4, lz))
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.4, 0.9, 1.4)
	cs.shape = box
	cs.position.y = 0.45
	t.add_child(cs)
	add_child(t)
