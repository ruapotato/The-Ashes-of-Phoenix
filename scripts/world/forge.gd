class_name Forge
extends Dungeon
## The Pyre Forge, inside Mount Pyre - the third dungeon. Four levels, thirty rooms.
## (The rooms marked * are built in forge_steps.gd: the climbing, riding, dodging and gliding between the locks.)
##
##   UNDERCROFT (y -4)   the bed of the Slag Race once drained -> Cinder Pit -> Fire Walk -> Clinker Vault (boss key)
##                       -> *Hoist Shaft, climbed from here to y 6.5
##   WORKING FLOOR (y 0) Cold Hearth, Anvil Court (hub), Smith's Wall, Smith's Rest, Slack Tub, *Ash Yard, *Hammers,
##                       Slag Race, Great Furnace, Firebox, Tempering Room, Coal Cellar, *Ladle Chain, *Casting Floor,
##                       Striker's Floor, Ash Vault, Barred Cell, Bellows Hall, Smith's Door, the Crucible (boss),
##                       the Smith's Last Room
##   GALLERIES (y 4.5)   Bellows Hall high ledge, Bellows Loft, Three Flues; the *Crane over the Race (y 6.5)
##   CHIMNEY TOPS (y 9)  Smoke Gallery, Winch Loft -> *Cold Stack, down to a balcony in the Ash Yard
##
## The way through, with the rooms between a key (k) and its lock (l):
##   hearth, court, over the wall, rest k1 | yard, hammers, (court,) race | l1 furnace, firebox, baths k2 |
##   ladle chain, casting floor | l2 Striker, ash vault, cell k3 | bellows hall, loft | l3 flues, gallery, winch k4 |
##   cold stack, yard again from above, the bed of the race | l4 pit, fire walk, clinker bk | hoist, crane | bd
##
## Riddles: the three braziers (wand), the anvil verse, the furnace wheels (counted on the racks in the same
## room), the three baths (an order worked out by elimination), the three flues (one plate in three tells the truth).
## Things that reach across rooms: the Great Furnace, once relit, heats the Tempering Room, turns the Ladle Chain
## and works every bellows in the mountain (the Drafts); the winch at the chimney tops drains the Slag Race.

const MURAL := "A third mural, scorched at the edges. The same girl, in the leather apron of a smith, standing in a furnace mouth. She is on fire.\n\nShe is smiling. The grey shape behind her is not."
const LOW := -4.0
const UP := 4.5
const TOP := 9.0
const COMBO: Array[int] = [4, 2, 5]
const DIAL_NAMES: Array[String] = ["HAMMER", "TONGS", "SHOE"]
const QUENCH: Array[String] = ["OIL", "BRINE", "WATER"]
const FLUES: Array[float] = [-61.0, -56.0, -51.0]

const T_HEARTH := "Stamped into an iron plate:\n\nNO HAND LIGHTS THIS FORGE. THE SMITH LIT IT FROM WHERE SHE STOOD."
const T_COURT := "THE ANVIL COURT\n\nWest: my wall, and my rest.\nEast: the race, the great furnace, the baths.\nNorth: no.\n\nUnder that, scratched in later with a nail: I MEAN IT."
const T_WALL := "THE SMITH'S WALL\n\nI built it to keep the heat out of my bed.\nUp the shelves, over the top, mind the drop. There are no shelves on the far side: I come home by the hammers."
const T_ANVIL := "Cut into the lintel, in a smith's square hand:\n\nI am struck ten thousand times and never once strike back.\nI have a horn that makes no sound, a face without an eye, a heel that never took a step.\nEvery blade this forge has made was born upon my back.\n\nLAY YOUR HAND ON WHAT I AM."
const T_SLATE := "The smith's slate. The chalk has gone grey:\n\nPut out the hearth. Put out the race. Put out the great furnace - hang the tools up first, you will want them again.\nThe last fire will not go out. I have shut it in iron instead.\nIf it wakes and I am not here: it only opens its heart when it has spent its breath. Be smoke when it breathes. Be inside the iron when it is done.\n\nThe handwriting is very like your own."
const T_RACE := "THE SLAG RACE\n\nThe stepping-stone sleeps until the bell-stone rings. She never once walked over to ring it."
const T_FURNACE := "THE GREAT FURNACE - riveted to the door:\n\nThree wheels: HAMMER, TONGS, SHOE.\nSet each to the number that HANGS on its rack, here in this room.\nI hang up what I mean to use again. What lies on the floor is finished, and I do not count it."
const T_PILOT := "Behind the bars, the furnace's pilot bowl, grey to the brim.\n\nBeaten into the bars: FED FROM HERE - THE BATHS, THE CHAIN, AND EVERY BELLOWS IN THE MOUNTAIN.\nI never put her out. I banked her, under her own ash. She does not want fire. She wants BREATH.\nJump on the board. Keep jumping."
const T_BATHS := "THE TEMPERING ROOM - three baths, and the order is the whole of the craft:\n\nWater on white-hot steel cracks it: never water first.\nBrine on white-hot steel pits it: never brine first.\nAnd brine will not follow water - it only washes off.\n\nQuench the blank three times, once in each."
const T_COAL := "COAL.\n\nThe door stays shut while the pilot is cold. Don't reach through the bars for it - you'll lose the hand.\nFire goes where hands can't."
const T_BELLOWS := "THE BELLOWS HALL\n\nThe smith never used the stair. There is no stair. She went up with the smoke."
const T_FLUES := "THREE FLUES.\n\nThe smith went out by one of them. The other two she let choke with soot.\nShe stamped a plate over each, and she was in a mood that day:\n\nONLY ONE OF THE THREE PLATES TELLS THE TRUTH."
const T_FLUE: Array[String] = [
	"Over the LEFT flue:\n\n\"The way out is the middle flue.\"",
	"Over the MIDDLE flue:\n\n\"The way out is not here.\"",
	"Over the RIGHT flue:\n\n\"The way out is not the left flue.\""]
const T_WINCH := "THE RACE GATE\n\nOne chain, straight down through the rock to the sluice. Wind it and the Slag Race runs dry. It will not fill again - there is nobody left to fill it."
const T_PIT := "Scratched at knee height, by something with claws:\n\nTHE SMITH SWEPT US DOWN HERE. WE KEPT WARM."
const T_DOOR := "On the wall beside the great door, in chalk gone grey:\n\nDo not open this. If you are me, and you have forgotten why - it is because of what you left burning."

const WING_HEART := Color(0.62, 0.10, 0.08)   # hearth, court, the smith's door, the crucible: red
const WING_WEST := Color(0.16, 0.30, 0.50)    # the smith's own rooms and the bellows: steel blue
const WING_EAST := Color(0.78, 0.44, 0.08)    # race, furnace, baths, striker: furnace amber
const WING_LOW := Color(0.30, 0.10, 0.34)     # the undercroft: clinker purple
const WING_UP := Color(0.20, 0.40, 0.24)      # the galleries: verdigris
const WING_TOP := Color(0.74, 0.72, 0.66)     # the chimney tops: ash white

var _slag_mat: ShaderMaterial
var _iron: ShaderMaterial
var _plate_mat: ShaderMaterial
var _roof_mat: ShaderMaterial
var _slag_at := -1000           # the physics frame of her last burn in it
var _pools: Array = []          # [{rect, on, mesh, light}] - slag that sends her back to the last ledge
var _packs: Array = []          # enemies that appear when she first walks into a room
var _says: Array = []           # Flick's remarks, by place
var _hushed := false
var steps: ForgeSteps           # the rooms between (forge_steps.gd)
var foes: Dictionary = {}       # pack name -> Array of the enemies it spawned

# 1. the cold hearth
var _targets: Array[FireTarget] = []
var _door_hearth: StaticBody3D
var _bridge: StaticBody3D
# the anvil verse
var _anvil_done := false
var _touch: Dictionary = {}     # id -> Interactable
var chest_key1: Chest
# the slag race
var bell: CrystalSwitch
var _step: StaticBody3D
var step_up := false
var race_dry := false
var _bed_lamps: Array[OmniLight3D] = []
# the great furnace
var dials: Array[int] = [0, 0, 0]
var dial_its: Array[Interactable] = []
var _dial_pips: Array = []
var lever: Interactable
var furnace_open := false
var _door_furnace: StaticBody3D
var pilot: FireTarget
var furnace_lit := false
var _wrong_tries := 0
var coal_pilot: FireTarget
var _door_coal: StaticBody3D
# the baths
var baths: Dictionary = {}      # name -> Interactable
var _dips: Array[String] = []
var tempered := false
# doors with locks
var lock1: StaticBody3D
var lock2: StaticBody3D
var lock3: StaticBody3D
var lock4: StaticBody3D
var boss_door: StaticBody3D
# the striker
var mini_state := 0             # 0 waiting, 1 fighting, 2 beaten
var striker: ForgeStriker
var _mini_in: StaticBody3D
var _mini_out: StaticBody3D
var _mini_pending := false
var chest_ash: Chest
# the cell
var chest_key3: Chest
# drafts
var drafts: Array[Draft] = []
var flue_blasts := 0
# the chimney tops
var chest_key4: Chest
var winch: Interactable
# the cinder pit
var pit_state := 0              # 0 waiting, 1 fighting, 2 cleared
var pit_wave := 0
var pit_foes: Array = []
var _pit_paused := false
var _pit_rest := 0.0
var _pit_in: StaticBody3D
var _pit_out: StaticBody3D
var _curtains: Array[float] = []
var chest_boss: Chest
# the crucible
var boss_state := 0
var boss: ForgeBoss
var _boss_in: StaticBody3D
var _boss_out: StaticBody3D
var _cage: Array[Node] = []
var exit_it: Interactable


func _init() -> void:
	dungeon_id = "forge"
	boss_flag = "forge_boss"
	setup(733, Color(0.40, 0.33, 0.33), Color(0.24, 0.20, 0.22), Color(0.33, 0.26, 0.26), Color(0.30, 0.14, 0.08))
	kill_y = -30.0          # slag is handled pool by pool (one of them can be drained)
	checkpoint = Vector3(0, 0.3, -2.0)
	_slag_mat = Mats.molten(Vector2(0.10, 0.16), 1.3)
	_iron = ForgeProps.iron()
	_plate_mat = Mats.toon(Color(0.22, 0.18, 0.18), {"outline": 0.01, "spec": 0.6})
	_roof_mat = Mats.toon(Color(0.10, 0.08, 0.11), {"outline": 0.0, "rim": 0.0})
	steps = ForgeSteps.new(self)
	add_child(steps)
	# each wing flies its own colour, so that a glance at the walls says where in the mountain she is
	banner_color = WING_HEART
	_build_hearth()
	_build_court()
	banner_color = WING_WEST
	_build_west()
	banner_color = WING_EAST
	_build_race()
	_build_furnace()
	_build_striker()
	_build_cell()
	banner_color = WING_WEST
	_build_bellows_hall()
	banner_color = WING_HEART
	_build_crucible()
	banner_color = WING_LOW
	begin_section(LOW)
	_build_undercroft()
	banner_color = WING_UP
	begin_section(UP)
	_build_galleries()
	banner_color = WING_TOP
	begin_section(TOP)
	_build_tops()
	_root = self
	steps.build_yard()
	steps.build_hammers()
	steps.build_firebox()
	steps.build_chain()
	steps.build_casting()
	steps.build_stack()
	steps.build_hoist()
	steps.build_crane()
	_root = self
	_build_signs()


## What Flick says when Ember asks: the next thing there is to do, going by what has been done.
static func hint() -> String:
	var rec: Variant = GameState.flags.get("dng_forge")
	var d: Dictionary = rec if rec is Dictionary else {}
	if GameState.flag("forge_boss"):
		return "Flick: \"It's out. Properly out, this time. The way out's up north, past her picture.\""
	for step: Array in [
		["hearth", "Three cold bowls, one of you, one wand. She never walked over there to light them, and neither do we."],
		["k1", "West, over the wall with the shelves. She left a riddle by her bed, and it wants a HAND on the answer. It's in the same room. It's got a horn and no voice."],
		["loop", "You can't go back over that wall. Out through her yard, and under the hammers. They shiver before they drop. Go as soon as one lifts."],
		["l1", "East from the big anvil, over the stones. If a stone's missing, ring that blue bell with a bolt. The lock's on the far bank."],
		["furnace_open", "Three wheels, three racks, all in the furnace room. Count what's hanging up. What's on the floor doesn't count, she said so."],
		["furnace_lit", "In behind the furnace door: jump on the board. And again, before it fades. And AGAIN."],
		["k2", "Three baths, east of the furnace. Cross out every order the verse says is wrong. There's only one left over, I checked. I had help."],
		["l2", "North out of the baths, and round on the ladles. Where they go under the wall, you go over it. Then mind the floor. It cooks."],
		["striker", "The iron fellow behind that lock: when his hammer comes down, jump. Then hit him while he's getting his breath."],
		["k3", "Bars don't mean much to you now, do they? There was a key behind some, right by the way we came in."],
		["l3", "Over the wall again and west: the hall with the slag and the sparks going UP. Be ash, and be over the sparks. Then hop across the bellows."],
		["race_dry", "One of the three plates tells the truth. ONE. So if two of them agree, they're both fibbing. Then up, and find what the chain's for."],
		["l4", "The race is dry! There's a quick way down behind the winch, if you like flying. Then down the ramp at the race, to the door in the bed of it."],
		["bk", "Under the race: fight whatever gets up, and go through the fire as ash. One breath for each curtain."],
	]:
		if not bool(d.get(step[0], false)):
			return "Flick: \"%s\"" % step[1]
	return "Flick: \"We've got the big key. Up the shaft past where you found it, over the crane, and it's the big door by the big anvil. ...I still don't like that door.\""


func _ready() -> void:
	super()
	if not GameState.has_item("ashform"):
		GameState.set_objective("Relight the Pyre Forge")
		GameState.show_message("Flick: \"Oh, it's WARM in here. Finally. Everything's cold, though - the fires, I mean. Somebody put this whole forge out on purpose.\"")


func spawn_for(_prev: String) -> Array:
	return [Vector3(0, 0.1, 0.2), PI]


## What she has done here for good is put back as she left it (see Dungeon: "progress that is kept").
## Kept: the three braziers and the walkway of the Cold Hearth, the anvil verse (its chest stays found),
## the bell-stone's stepping-stone, the furnace wheels and door, both pilots (so the Great Furnace stays
## lit: warm baths, working drafts, the coal cellar open), the tempered key, the Striker, the Cinder Pit,
## the winch (the Slag Race stays dry), keys, locks and chests. Ordinary packs come back, as do Flick's
## remarks; the bar of the hammers' door ("loop") stays lifted; a quench half done and wheels half turned do not survive.
func _restore() -> void:
	steps.restore()
	if done("hearth"):
		for t in _targets:
			_relight(t)
		_set_door(_door_hearth, true)
		_bridge.position.y = -0.25
	if done("anvil"):
		_anvil_done = true
		chest_key1 = key_chest(Vector3(-25.0, 0, -54.5), 0.0, false, "k1")
	if done("step"):
		step_up = true
		_step.position.y = 0.0
	if done("furnace_open"):
		furnace_open = true
		lever.enabled = false
		for i in 3:
			dials[i] = COMBO[i]
			_show_dial(i)
			dial_its[i].enabled = false
		_set_door(_door_furnace, true)
	if done("coal"):
		_relight(coal_pilot)
		_set_door(_door_coal, true)
	if done("furnace_lit"):
		_relight(pilot)
		_fire_up()
	if done("k2"):
		tempered = true
	if done("striker"):
		mini_state = 2
		_set_door(_mini_out, true)
	if done("pit"):
		pit_state = 2
		_set_door(_pit_out, true)
	if done("race_dry"):
		race_dry = true
		winch.prompt = "The winch is wound"
		for pool: Dictionary in _pools:
			if pool.get("name", "") == "race":
				pool["on"] = false
				(pool["mesh"] as Node3D).position.y = -4.6
				(pool["light"] as OmniLight3D).light_energy = 2.2
				(pool["light"] as OmniLight3D).position.y = -1.5
		for lamp in _bed_lamps:
			lamp.light_energy = 3.0


## Where she rises again if her hearts run out: the last safe ledge, not the front door.
func respawn_point() -> Array:
	refill_fights()
	return [checkpoint, PI]


## For route tests: the state of the world after this dungeon has been finished.
func debug_complete() -> void:
	GameState.give_item("ashform")
	if not GameState.flags.get("forge_boss", false):
		GameState.flags["forge_boss"] = true
		GameState.max_hearts += 1
	GameState.flags["forge_done"] = true
	GameState.heal_full()
	GameState.set_objective("Follow the smoke out of the mountain")
	GameState.changed.emit()


# ====================================================================== toolkit, local to the forge

## A full room: walls, doorway arches, vault and torches.
func _R(x0: float, x1: float, zs: float, zn: float, gaps: Dictionary = {}, floored: bool = true, vault: bool = true) -> void:
	chamber(x0, x1, zs, zn, gaps, [], floored)
	for g: float in gaps.get("n", []):
		_arch(Vector3(g, 0, zn - 0.5), true)
	for g: float in gaps.get("s", []):
		_arch(Vector3(g, 0, zs + 0.5), true)
	for g: float in gaps.get("e", []):
		_arch(Vector3(x1 + 0.5, 0, g), false)
	for g: float in gaps.get("w", []):
		_arch(Vector3(x0 - 0.5, 0, g), false)
	if vault:
		_vault(x0, x1, zs, zn, gaps)
	for side: String in ["e", "w"]:
		for frac: float in [0.25, 0.75]:
			var z: float = lerpf(zs, zn, frac)
			for g: float in gaps.get(side, []):
				if absf(g - z) < 3.0:
					z = g + (3.2 if z >= g else -3.2)
			_torch(Vector3(x1 - 0.62 if side == "e" else x0 + 0.62, 3.0, z))


## A short passage joining two rooms. along_z = it runs north-south.
func _hall(x0: float, x1: float, zs: float, zn: float, along_z: bool, roofed: bool = true) -> void:
	_block(Vector3(x1 - x0, 1.0, zs - zn), Vector3((x0 + x1) * 0.5, -0.5, (zs + zn) * 0.5), _stone_dark)
	if along_z:
		_wall(zn, zs, x0 - 0.5, false, 0.0, H)
		_wall(zn, zs, x1 + 0.5, false, 0.0, H)
	else:
		_wall(x0, x1, zs + 0.5, true, 0.0, H)
		_wall(x0, x1, zn - 0.5, true, 0.0, H)
	if roofed:
		_block(Vector3(x1 - x0 + 2.0, 0.4, zs - zn + 2.0), Vector3((x0 + x1) * 0.5, H + 0.2, (zs + zn) * 0.5), _roof_mat, false)


func _arch(c: Vector3, along_x: bool) -> void:
	var hold := Node3D.new()
	hold.position = c
	hold.rotation.y = 0.0 if along_x else PI / 2.0
	_root.add_child(hold)
	for side: float in [0.66, -0.66]:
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


## Vault ribs on buttresses, cornice and banners - like Dungeon.dress(), but it knows where the
## side doors are and keeps the buttresses out of them.
func _vault(x0: float, x1: float, zs: float, zn: float, gaps: Dictionary = {}) -> void:
	var w: float = x1 - x0
	var length: float = zs - zn
	var xc: float = (x0 + x1) * 0.5
	var zc: float = (zs + zn) * 0.5
	var half: float = w * 0.5
	var cloth := Mats.toon(banner_color, {"color2": banner_color.darkened(0.45), "gradient": 1.0, "outline": 0.01, "grain": 0.25, "grain_scale": 6.0})
	_block(Vector3(w + 2.0, 0.4, length + 2.0), Vector3(xc, H + 2.7, zc), _roof_mat, false)
	var bays: int = maxi(1, int(round(length / 4.5)))
	for i in bays + 1:
		var z: float = zs - length * i / bays
		if i == 0:
			z -= 0.45
		elif i == bays:
			z += 0.45
		var rib := PackedVector3Array()
		var radii: Array = []
		for k in 13:
			var a: float = PI * k / 12.0
			rib.append(Vector3(xc - cos(a) * half, H - 0.6 + sin(a) * 3.0, z))
			radii.append(0.26)
		_part(_root, MeshKit.tube(rib, radii, 8, Vector3.BACK), _trim, Vector3.ZERO)
		for sx: float in [-1.0, 1.0]:
			var x: float = xc + sx * (half - 0.18)
			var near := false
			for g: float in gaps.get("e" if sx > 0.0 else "w", []):
				if absf(g - z) < 2.9:
					near = true
			if near:
				_block(Vector3(0.75, 1.5, 0.95), Vector3(x, H - 1.35, z), _trim, false)
			else:
				_block(Vector3(0.75, H - 0.6, 0.95), Vector3(x, (H - 0.6) * 0.5, z), _trim)
				_block(Vector3(1.0, 0.45, 1.2), Vector3(x, 0.22, z), _trim, false)
			_block(Vector3(1.0, 0.35, 1.2), Vector3(x, H - 0.7, z), _trim, false)
	for sx: float in [-1.0, 1.0]:
		_block(Vector3(0.40, 0.4, length), Vector3(xc + sx * (half - 0.1), H - 1.2, zc), _trim, false)
	for i in bays:
		if i % 2 == 1 and bays > 2:
			continue
		var z: float = zs - length * (i + 0.5) / bays
		for sx: float in [-1.0, 1.0]:
			var skip := false
			for g: float in gaps.get("e" if sx > 0.0 else "w", []):
				if absf(g - z) < 2.6:
					skip = true
			if skip:
				continue
			var x: float = xc + sx * (half - 0.12)
			var pts := PackedVector3Array([Vector3(x, 4.7, z), Vector3(x - sx * 0.05, 3.6, z), Vector3(x - sx * 0.02, 2.5, z), Vector3(x - sx * 0.06, 1.9, z)])
			_part(_root, MeshKit.tube(pts, [Vector2(0.55, 0.02), Vector2(0.55, 0.02), Vector2(0.50, 0.02), Vector2(0.02, 0.01)], 8, Vector3.BACK), cloth, Vector3.ZERO)
			_part(_root, MeshKit.tube(PackedVector3Array([Vector3(x, 4.72, z - 0.7), Vector3(x, 4.72, z + 0.7)]), [0.045, 0.045], 8), _gold, Vector3.ZERO)


## Pots with a heart in them, always: before a long climb, a course over slag, or a great door.
func heart_pots(spots: Array) -> void:
	for p: Vector3 in spots:
		_make_pot(p, _root, true)


## An iron plate on a stone stand. Faces +Z before yaw.
func _plate(pos: Vector3, yaw: float, text: String, prompt: String = "Read the plate") -> Interactable:
	var n := Node3D.new()
	n.position = pos
	n.rotation.y = yaw
	_root.add_child(n)
	_part(n, MeshKit.round_box(Vector3(1.3, 1.1, 0.25), 0.05), _stone_dark, Vector3(0, 0.55, 0))
	_part(n, MeshKit.round_box(Vector3(1.0, 0.6, 0.06), 0.02), _plate_mat, Vector3(0, 0.7, 0.15))
	for k in 3:
		_part(n, MeshKit.round_box(Vector3(0.7 - k * 0.1, 0.05, 0.02), 0.01), _gold, Vector3(0, 0.86 - k * 0.15, 0.19))
	var it := Interactable.new(prompt, 2.2, func() -> void: GameState.show_message(text))
	it.position = Vector3(0, 1.0, 0.7)
	n.add_child(it)
	return it


func _grate_node(pos: Vector3, size: Vector3) -> Node:
	_grate(pos, size)
	return _root.get_child(_root.get_child_count() - 1)


## A pool of molten slag. Falling in sends Ember back to the last safe ledge.
func _slag(center: Vector3, extent: Vector2) -> Dictionary:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(extent.x, 0.2, extent.y)
	mi.mesh = bm
	mi.material_override = _slag_mat
	mi.position = center
	add_child(mi)
	var glow := OmniLight3D.new()
	glow.light_color = Color(1.0, 0.45, 0.12)
	glow.light_energy = 3.5
	glow.omni_range = maxf(extent.x, extent.y) * 0.9
	glow.position = center + Vector3(0, 1.5, 0)
	add_child(glow)
	var pool := {"rect": Rect2(center.x - extent.x * 0.5, center.z - extent.y * 0.5, extent.x, extent.y), "on": true, "mesh": mi, "light": glow}
	_pools.append(pool)
	return pool


## Walls and a bed under a room that has slag where its floor should be.
func _pit(x0: float, x1: float, zs: float, zn: float) -> void:
	_block(Vector3(x1 - x0 + 2.0, 1.0, zs - zn + 2.0), Vector3((x0 + x1) * 0.5, -5.5, (zs + zn) * 0.5), _stone_dark)
	_block(Vector3(x1 - x0 + 2.0, 5.0, 1.0), Vector3((x0 + x1) * 0.5, -2.5, zn - 0.5), _stone_dark)
	_block(Vector3(1.0, 5.0, zs - zn), Vector3(x0 - 0.5, -2.5, (zs + zn) * 0.5), _stone_dark)
	_block(Vector3(1.0, 5.0, zs - zn), Vector3(x1 + 0.5, -2.5, (zs + zn) * 0.5), _stone_dark)


func _pack(name_: String, x0: float, x1: float, zs: float, zn: float, list: Array) -> void:
	_packs.append({"name": name_, "rect": Rect2(x0, zn, x1 - x0, zs - zn), "list": list, "done": false})


func _say(x0: float, x1: float, zs: float, zn: float, text: String, need: String = "") -> void:
	_says.append({"rect": Rect2(x0, zn, x1 - x0, zs - zn), "text": text, "done": false, "need": need})


func _spawn(kind: String, at: Vector3) -> Node3D:
	var e: Node3D
	match kind:
		"c":
			e = Cinderling.new()
		"b":
			var b := Cinderling.new()
			b.make_brute()
			# the forge's brutes are a little smaller than the stock one: its bite reached a full
			# metre past its own hide (2 m from its middle), which reads as being hit by nothing
			b.size = 2.0
			b.hp = 6
			e = b
		"temper":
			e = EliteTemper.new()
			(e as EliteTemper).roam = 5.6
		"m":
			e = Moth.new()
		_:
			e = ForgeSpitter.new()
	e.position = at
	add_child(e)
	return e


func _alive(list: Array) -> int:
	var n := 0
	for e: Variant in list:
		if FoeKit.on_its_feet(e):
			n += 1
	return n


func _gems(spots: Array, value: int) -> void:
	for p: Vector3 in spots:
		var s := Sunstone.new()
		s.value = value
		s.position = p
		_root.add_child(s)


func _prop(n: Node3D, pos: Vector3, yaw: float = 0.0, solid: Vector3 = Vector3.ZERO) -> Node3D:
	if solid == Vector3.ZERO:
		n.position = pos
		n.rotation.y = yaw
		_root.add_child(n)
		return n
	var body := StaticBody3D.new()
	body.position = pos
	body.rotation.y = yaw
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = solid
	cs.shape = sh
	cs.position.y = solid.y * 0.5
	body.add_child(cs)
	body.add_child(n)
	_root.add_child(body)
	return body


# ====================================================================== signs over the doors

## A smith's shop-sign over a doorway, showing what lies through it. `normal` points at the reader.
func _sign(door: Vector3, normal: Vector3, icon: String) -> void:
	var n := Node3D.new()
	n.position = door + normal * 1.12 + Vector3(0, 4.3, 0)
	n.rotation.y = atan2(normal.x, normal.z)
	add_child(n)
	_part(n, MeshKit.round_box(Vector3(1.5, 1.3, 0.10), 0.05), Mats.toon(Color(0.86, 0.78, 0.60), {"outline": 0.012, "grain": 0.3, "grain_scale": 5.0, "emission": Color(0.22, 0.17, 0.10)}), Vector3.ZERO)
	_part(n, MeshKit.round_box(Vector3(1.66, 0.10, 0.18), 0.03), _iron, Vector3(0, 0.70, 0))
	_part(n, MeshKit.round_box(Vector3(1.66, 0.10, 0.18), 0.03), _iron, Vector3(0, -0.70, 0))
	var pic := Node3D.new()
	pic.position = Vector3(0, -0.5, 0.10)
	n.add_child(pic)
	var hot := Mats.toon(Color(1.0, 0.5, 0.1), {"emission": Color(2.2, 0.8, 0.1), "outline": 0.0})
	var soot := Mats.toon(Color(0.08, 0.07, 0.08), {"outline": 0.01, "spec": 0.5})
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	match icon:
		"anvil":
			var a: Node3D = ForgeProps.anvil(0.85)
			a.scale.z = 0.2
			pic.add_child(a)
		"hammer", "tongs", "shoe":
			pic.add_child(ForgeProps.tool(icon))
		"striker":
			for sx: float in [-1.0, 1.0]:
				var h: Node3D = ForgeProps.hammer()
				h.position = Vector3(sx * 0.3, 0.02, 0)
				h.rotation.z = sx * 0.6
				pic.add_child(h)
		"bellows":
			var b: Node3D = ForgeProps.bellows(0.55)
			b.rotation = Vector3(0, PI / 2.0, 0)
			b.scale = Vector3(0.2, 0.55, 0.55)
			b.position = Vector3(0, 0.15, 0)
			pic.add_child(b)
		"tub":
			var t: Node3D = ForgeProps.tub(Color(0.08, 0.08, 0.10), Color(0, 0, 0), 0.8)
			t.scale.z = 0.2
			t.position.y = 0.15
			pic.add_child(t)
		"drop":
			_part(pic, MeshKit.gem(8, 0.5, 1.4, 0.6, 0.1), Mats.toon(Color(0.25, 0.55, 0.95), {"emission": Color(0.1, 0.3, 0.9), "outline": 0.01, "spec": 1.0}), Vector3(0, 0.45, 0), Vector3(0.7, 0.55, 0.15))
		"flame":
			var fl: Node3D = _flames(pic, 0.7)
			fl.position = Vector3(0, 0.08, 0.03)
			fl.scale = Vector3(0.7, 0.7, 0.2)
			_part(pic, MeshKit.column([[0.0, 0.10, 0.10], [0.12, 0.34, 0.34], [0.18, 0.38, 0.38]], 10), soot, Vector3(0, -0.02, 0), Vector3(1, 1, 0.2))
		"slag":
			_part(pic, MeshKit.round_box(Vector3(1.2, 0.34, 0.06), 0.03), hot, Vector3(0, 0.25, 0))
			for sx: float in [-0.3, 0.3]:
				_part(pic, MeshKit.column([[0.0, 0.16, 0.16], [0.26, 0.2, 0.2]], 10), soot, Vector3(sx, 0.36, 0.02), Vector3(1, 1, 0.3))
		"wheel":
			_part(pic, MeshKit.ring(0.38, 0.38, Vector2(0.06, 0.06), 20), _gold, Vector3(0, 0.5, 0.02)).rotation.x = PI / 2.0
			for k in 3:
				_part(pic, MeshKit.round_box(Vector3(0.74, 0.06, 0.05), 0.02), _gold, Vector3(0, 0.5, 0.02)).rotation.z = k * PI / 3.0
		"coal":
			for q: Vector3 in [Vector3(-0.25, 0.2, 0), Vector3(0.22, 0.22, 0), Vector3(0, 0.55, 0)]:
				_part(pic, MeshKit.blob(3, 0.3, 2.0), soot, q, Vector3(0.26, 0.24, 0.08))
		"ash":
			_part(pic, MeshKit.ring(0.36, 0.36, Vector2(0.05, 0.05), 20), _gold, Vector3(0, 0.5, 0.02)).rotation.x = PI / 2.0
			_part(pic, MeshKit.gem(6, 0.5, 0.9, 0.9, 0.08), hot, Vector3(0, 0.5, 0.02), Vector3(0.4, 0.4, 0.12))
		"bars":
			for k in 5:
				_part(pic, MeshKit.column([[0.0, 0.035, 0.035], [0.95, 0.035, 0.035]], 6), soot, Vector3(-0.4 + k * 0.2, 0.03, 0.02))
		"flue":
			for k in 3:
				_part(pic, MeshKit.round_box(Vector3(0.24, 0.8, 0.06), 0.03), soot, Vector3(-0.4 + k * 0.4, 0.45, 0))
				_part(pic, MeshKit.gem(4, 0.5, 1.2, 0.3, 0.05), hot, Vector3(-0.4 + k * 0.4, 0.95, 0.02), Vector3(0.14, 0.14, 0.05))
		"smoke":
			for q: Vector3 in [Vector3(-0.2, 0.2, 0.2), Vector3(0.12, 0.5, 0.26), Vector3(-0.05, 0.84, 0.18)]:
				_part(pic, ball, Mats.toon(Color(0.45, 0.44, 0.46), {"outline": 0.01}), Vector3(q.x, q.y, 0.02), Vector3(q.z, q.z, 0.06))
		"chain":
			for k in 4:
				_part(pic, MeshKit.ring(0.13, 0.17, Vector2(0.035, 0.035), 12), soot, Vector3(0, 0.14 + k * 0.24, 0.02)).rotation = Vector3(PI / 2.0, 0, (k % 2) * PI / 2.0)
		"eyes":
			_part(pic, MeshKit.blob(5, 0.25, 1.6), soot, Vector3(0, 0.42, 0), Vector3(0.5, 0.4, 0.08))
			for sx: float in [-0.17, 0.17]:
				_part(pic, ball, Mats.toon(Color(1.0, 0.8, 0.2), {"emission": Color(3.0, 1.4, 0.2), "outline": 0.0}), Vector3(sx, 0.48, 0.05), Vector3(0.09, 0.12, 0.03))
		"key":
			_part(pic, MeshKit.ring(0.16, 0.16, Vector2(0.045, 0.045), 14), _gold, Vector3(0, 0.78, 0.02)).rotation.x = PI / 2.0
			_part(pic, MeshKit.round_box(Vector3(0.09, 0.6, 0.06), 0.02), _gold, Vector3(0, 0.34, 0.02))
			_part(pic, MeshKit.round_box(Vector3(0.22, 0.08, 0.06), 0.02), _gold, Vector3(0.12, 0.16, 0.02))
		_:
			# the great door: a burning feather
			_part(pic, MeshKit.gem(6, 0.5, 1.6, 0.5, 0.1), Mats.toon(Color(1.0, 0.3, 0.1), {"emission": Color(2.2, 0.5, 0.1), "outline": 0.01}), Vector3(0, 0.4, 0.02), Vector3(0.5, 0.5, 0.12))


func _build_signs() -> void:
	var px := Vector3(1, 0, 0)
	var pz := Vector3(0, 0, 1)
	var list: Array = [
		# the working floor
		[Vector3(0, 0, -18.5), pz, "anvil"], [Vector3(0, 0, -21.5), -pz, "flame"], [Vector3(8.5, 0, -16), -px, "key"], [Vector3(11.5, 0, -16), px, "flame"],
		[Vector3(-13.5, 0, -33), px, "shoe"], [Vector3(-16.5, 0, -33), -px, "anvil"], [Vector3(13.5, 0, -33), -px, "slag"], [Vector3(16.5, 0, -33), px, "anvil"],
		[Vector3(-10, 0, -44.5), pz, "hammer"], [Vector3(-10, 0, -47.5), -pz, "anvil"], [Vector3(-16.3, 0, -59.5), pz, "coal"], [Vector3(-16.3, 0, -62.5), -pz, "hammer"],
		[Vector3(-30, 0, -59.5), pz, "coal"], [Vector3(-30, 0, -62.5), -pz, "tongs"], [Vector3(66.5, 0, -59.5), pz, "chain"], [Vector3(66.5, 0, -63.5), -pz, "drop"],
		[Vector3(55.5, 0, -79), px, "tub"], [Vector3(42.5, 0, -79), -px, "chain"], [Vector3(32, 0, -68.5), -pz, "striker"], [Vector3(-32.5, TOP, -88), -px, "smoke"],
		[Vector3(72, LOW, -18.5), pz, "chain"], [Vector3(72, LOW, -23.5), -pz, "key"],
		[Vector3(10, 0, -44.5), pz, "ash"], [Vector3(10, 0, -47.5), -pz, "anvil"], [Vector3(0, 0, -44.5), pz, "boss"],
		[Vector3(-25, 0, -42.5), pz, "tongs"], [Vector3(-25, 0, -45.5), -pz, "shoe"], [Vector3(-33.5, 0, -33), px, "bellows"], [Vector3(-36.5, 0, -33), -px, "shoe"],
		[Vector3(-33.5, 0, -53), px, "tub"], [Vector3(-36.5, 0, -53), -px, "tongs"],
		[Vector3(44, 0, -42.5), pz, "wheel"], [Vector3(44, 0, -45.5), -pz, "slag"], [Vector3(53, 0, -45.5), -pz, "coal"], [Vector3(53, 0, -44.5), pz, "wheel"],
		[Vector3(55.5, 0, -54), -px, "drop"], [Vector3(58.5, 0, -54), px, "wheel"],
		[Vector3(20.5, 0, -54), px, "ash"], [Vector3(17.5, 0, -54), -px, "striker"], [Vector3(47, 0, -62.5), pz, "flame"],
		[Vector3(0, 0, -47.5), -pz, "anvil"], [Vector3(0, 0, -60.5), pz, "boss"], [Vector3(0, 0, -88.5), pz, "smoke"],
		# the galleries and the chimney tops
		[Vector3(-56, UP, -42.5), pz, "bellows"], [Vector3(-56, UP, -58.5), pz, "flue"], [Vector3(-56, UP, -61.5), -pz, "bellows"],
		[Vector3(-47.5, TOP, -88), -px, "chain"], [Vector3(-44.5, TOP, -88), px, "smoke"],
		# the undercroft
		[Vector3(34, LOW, -20.5), pz, "slag"], [Vector3(42.5, LOW, -13), -px, "flame"], [Vector3(45.5, LOW, -13), px, "eyes"],
		[Vector3(62.5, LOW, -13), -px, "key"], [Vector3(65.5, LOW, -13), px, "flame"]]
	for sg: Array in list:
		_sign(sg[0], sg[1], sg[2])


# ====================================================================== 1. the cold hearth

func _build_hearth() -> void:
	_R(-8, 8, 2, -18, {"n": [0.0], "e": [-16.0]}, false)
	_pit(-8, 8, 2, -18)
	_block(Vector3(16, 5.0, 8.0), Vector3(0, -2.5, -2.0), _stone)
	_block(Vector3(16, 5.0, 4.0), Vector3(0, -2.5, -16.0), _stone)
	_slag(Vector3(0, -1.6, -10.0), Vector2(16, 8))
	_door_hearth = door_at(Vector3(0, 0, -18.5), true, true)
	for p: Vector3 in [Vector3(-5.5, 0, -16.4), Vector3(4.6, 0, -15.2), Vector3(-4.2, 0, -10.0)]:
		if p.z > -13.0:
			var isle := StaticBody3D.new()
			isle.position = p
			_part(isle, MeshKit.column([[-3.0, 1.0, 1.0], [-0.3, 1.2, 1.2], [0.0, 1.1, 1.1]], 12), _trim, Vector3.ZERO)
			add_child(isle)
		var t := FireTarget.new()
		t.position = p
		add_child(t)
		t.kindled.connect(_on_kindled)
		_targets.append(t)
	_bridge = _block(Vector3(3.0, 0.5, 8.4), Vector3(0, -3.2, -10.0), _trim) as StaticBody3D
	_plate(Vector3(3.0, 0, -5.2), 0.0, T_HEARTH)
	pots([Vector3(-6.8, 0, 0.6), Vector3(-6.0, 0, 1.0), Vector3(6.6, 0, 0.8), Vector3(-6.9, 0, -5.0)])
	# short reach: a thumb still dismissing Flick's greeting at the spawn point must not walk her out
	var leave := Interactable.new("Go back down the pass", 1.3, func() -> void: get_tree().call_group("main", "goto", "pyre"))
	leave.position = Vector3(0, 1.0, 1.7)
	add_child(leave)
	_block(Vector3(4.0, 4.0, 0.3), Vector3(0, 2.0, 2.2), Mats.toon(Color(0.9, 0.75, 0.5), {"emission": Color(1.2, 0.9, 0.5), "outline": 0.0}), false)
	zone(-8, 8, 2, -6, Vector3(0, 0.3, -2.0))
	zone(-8, 8, -14, -18, Vector3(0, 0.3, -16.0))
	_hall(-2, 2, -18, -22, true)
	# the way east, to the cell: she sees the key there long before she can have it
	_hall(8, 12, -14, -18, false)


func _on_kindled() -> void:
	for t in _targets:
		if not t.lit:
			return
	mark("hearth")
	_move_door(_door_hearth, true)
	create_tween().tween_property(_bridge, "position:y", -0.25, 1.4).set_trans(Tween.TRANS_SINE)
	GameState.show_message("Three fires. The slag shivers, and a walkway of black iron climbs out of it.")


# ====================================================================== 2. the anvil court (hub)

func _build_court() -> void:
	_R(-13, 13, -22, -44, {"s": [0.0], "n": [-10.0, 0.0, 10.0], "w": [-33.0], "e": [-33.0]})
	_block(Vector3(5.0, 0.3, 4.0), Vector3(0, 0.15, -33.0), _stone_dark)
	_prop(ForgeProps.anvil(2.4), Vector3(0, 0.3, -33.0), 0.0, Vector3(3.0, 2.3, 1.6))
	var great := Interactable.new("Lay a hand on the great anvil", 2.4, func() -> void:
		GameState.show_message("It hums under your palm, very low, and that is all. It is too big to have been anybody's favourite.\n\nThe one the smith talked to will be nearer her bed."))
	great.position = Vector3(0, 1.0, -31.6)
	add_child(great)
	for p: Vector3 in [Vector3(-7, 0, -27), Vector3(7, 0, -27), Vector3(-7, 0, -39), Vector3(7, 0, -39)]:
		_pillar(p)
	_plate(Vector3(-3.4, 0, -25.0), 0.0, T_COURT)
	_plate(Vector3(3.6, 0, -42.6), 0.0, T_DOOR, "Read the chalk")
	pots([Vector3(-11.6, 0, -23.4), Vector3(-10.8, 0, -23.2), Vector3(11.6, 0, -23.4), Vector3(-5.6, 0, -42.9), Vector3(5.2, 0, -42.8)])
	boss_door = locked_door(Vector3(0, 0, -44.5), true, true, "bd")
	if GameState.flags.get("forge_boss", false):
		# the Last Fire is out: the great door stands open for anyone coming back to look
		boss_door.position.y = -2.2
		for ch in boss_door.get_children():
			if ch is Interactable:
				(ch as Interactable).enabled = false
	key_source("k1")
	key_source("k2")
	zone(-13, 13, -22, -44, Vector3(0, 0.3, -25.0))
	_pack("court", -13, 13, -24, -44, [["c", Vector3(-5, 0.3, -36)], ["c", Vector3(5, 0.3, -36)], ["c", Vector3(0, 0.3, -40)], ["s", Vector3(-9, 0.1, -41)]])
	_say(-13, 13, -22, -30, "Flick: \"Big anvil. Bigger door. I don't like the door. Last time we - never mind. West looks friendly. Let's go west.\"")
	# west to the smith's wall, east to the race, the barred way from the ash vault
	_hall(-17, -13, -31, -35, false)
	_hall(13, 17, -31, -35, false)
	_hall(8, 12, -44, -48, true)
	_grate(Vector3(10.0, 1.8, -46.0), Vector3(4.0, 3.6, 0.3))


# ====================================================================== 3-5. the west wing

func _build_west() -> void:
	# the smith's wall
	_R(-33, -17, -24, -42, {"e": [-33.0], "w": [-33.0], "n": [-25.0]})
	steps.build_shelves()
	_plate(Vector3(-18.2, 0, -36.6), -PI / 2.0, T_WALL)
	pots([Vector3(-31.6, 0, -40.6), Vector3(-30.7, 0, -40.9), Vector3(-18.4, 0, -25.4), Vector3(-31.8, 0, -37.6)])
	zone(-20, -17, -24, -42, Vector3(-18.6, 0.3, -33.0))
	zone(-33, -27, -24, -42, Vector3(-30.0, 0.3, -34.0))
	_pack("wall", -33, -25.4, -24, -42, [["c", Vector3(-27, 0.3, -30)], ["c", Vector3(-24, 0.3, -37)], ["s", Vector3(-31, 0.1, -39.5)], ["m", Vector3(-25, 3.0, -33)]])
	_say(-21, -17, -24, -42, "Flick: \"Who builds a wall INSIDE a room? ...Those shelves look strong. Jump, catch the edge, pull. You're good at that.\"")
	_hall(-27, -23, -42, -46, true)
	# west, into the bellows hall
	_hall(-37, -33, -31, -35, false)

	# the smith's rest
	_R(-33, -20, -46, -60, {"s": [-25.0], "w": [-53.0], "n": [-30.0]})
	_plate(Vector3(-25.0, 0, -51.5), 0.0, T_ANVIL, "Read the verse")
	_plate(Vector3(-21.2, 0, -47.8), -PI / 2.0, T_SLATE, "Read the slate")
	var things: Array = [["hammer", Vector3(-26.4, 0, -58.4)], ["bellows", Vector3(-23.4, 0, -58.4)], ["anvil", Vector3(-21.5, 0, -55.2)], ["trough", Vector3(-21.5, 0, -51.6)]]
	for th: Array in things:
		var id: String = th[0]
		var at: Vector3 = th[1]
		_block(Vector3(1.8, 0.4, 1.8), at + Vector3(0, 0.2, 0), _stone_dark)
		var model: Node3D
		match id:
			"hammer":
				model = ForgeProps.hammer()
				model.scale = Vector3.ONE * 1.5
			"bellows":
				model = ForgeProps.bellows(0.8)
			"anvil":
				model = ForgeProps.anvil(1.0)
			_:
				model = ForgeProps.tub(Color(0.15, 0.3, 0.5), Color(0.0, 0.1, 0.3), 0.9)
		_prop(model, at + Vector3(0, 0.4, 0), 0.0 if at.z < -57.0 else -PI * 0.5, Vector3(1.0, 1.0, 0.8))
		var it := Interactable.new("Lay a hand on the " + id, 2.0, func() -> void: _lay_hand(id))
		it.position = at + (Vector3(0, 1.0, 1.0) if at.z < -57.0 else Vector3(-1.0, 1.0, 0))
		add_child(it)
		_touch[id] = it
	# a cot, and an apron on a hook
	_block(Vector3(1.1, 0.5, 2.2), Vector3(-31.8, 0.25, -48.6), Mats.toon(Color(0.45, 0.30, 0.2), {"outline": 0.012}))
	_part(self, MeshKit.round_box(Vector3(0.9, 1.2, 0.08), 0.04), Mats.toon(Color(0.42, 0.26, 0.16), {"outline": 0.012, "grain": 0.3}), Vector3(-32.9, 2.0, -48.4)).rotation.y = PI / 2.0
	pots([Vector3(-32.0, 0, -56.6), Vector3(-28.0, 0, -46.9), Vector3(-31.9, 0, -50.5)])
	zone(-33, -20, -46, -60, Vector3(-25.0, 0.3, -48.0))
	_say(-33, -20, -47, -54, "Flick: \"There's an apron on that hook. Smith's apron. ...It'd fit you. I'm not saying anything. I'm just saying it would fit you.\"")

	# the slack tub: through a hatch in the wall, a metre and a half up - an edge to be caught
	_hall(-37, -33, -51, -55, false)
	_block(Vector3(1.3, 1.5, 3.96), Vector3(-33.6, 0.75, -53.0), _stone)
	_block(Vector3(1.5, 0.16, 4.0), Vector3(-33.6, 1.44, -53.0), _trim, false)
	_R(-46, -37, -48, -58, {"e": [-53.0]})
	_prop(ForgeProps.tub(Color(0.08, 0.08, 0.10), Color(0, 0, 0), 2.2), Vector3(-43.0, 0, -55.0), 0.0, Vector3(2.4, 1.7, 2.4))
	var shard := Chest.new("forge_shard", "Inside, wrapped in a smith's glove: an EMBER SHARD.")
	shard.position = Vector3(-43.5, 0, -50.5)
	shard.rotation.y = PI / 2.0
	add_child(shard)
	shard.opened.connect(func() -> void: GameState.add_shard())
	pots([Vector3(-38.4, 0, -49.3), Vector3(-39.3, 0, -49.2), Vector3(-38.3, 0, -56.8)])
	zone(-46, -37, -48, -58, Vector3(-39.0, 0.3, -53.0))
	_pack("tub", -46, -38, -48, -58, [["c", Vector3(-42, 0.3, -52)], ["c", Vector3(-41, 0.3, -56)]])


## A wall rack. `hung` tools hang on their pegs; `fallen` lie on the floor under empty pegs.
func _rack(pos: Vector3, yaw: float, kind: String, hung: int, fallen: int, wide: float = 4.6) -> void:
	var n := Node3D.new()
	n.position = pos
	n.rotation.y = yaw
	add_child(n)
	var pegs: int = hung + fallen
	_part(n, MeshKit.round_box(Vector3(wide, 1.9, 0.12), 0.04), Mats.toon(Color(0.30, 0.19, 0.12), {"outline": 0.012, "grain": 0.35, "grain_scale": 5.0}), Vector3(0, 2.2, 0.06))
	_part(n, MeshKit.round_box(Vector3(wide + 0.2, 0.12, 0.2), 0.03), _iron, Vector3(0, 3.2, 0.08))
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(kind)
	# which pegs are empty: spread through the row, never the same pattern twice
	var empty: Array[int] = []
	while empty.size() < fallen:
		var k: int = rng.randi_range(0, pegs - 1)
		if not empty.has(k):
			empty.append(k)
	for i in pegs:
		var x: float = -wide * 0.5 + wide * (i + 0.5) / pegs
		_part(n, MeshKit.column([[0.0, 0.035, 0.035], [0.22, 0.035, 0.035]], 6), _iron, Vector3(x, 2.85, 0.1)).rotation.x = PI / 2.0
		var t: Node3D = ForgeProps.tool(kind)
		t.scale = Vector3.ONE * (1.0 if kind == "shoe" else 1.25)
		if empty.has(i):
			t.position = Vector3(x + rng.randf_range(-0.3, 0.3), 0.12, rng.randf_range(0.9, 1.7))
			t.rotation = Vector3(PI / 2.0, rng.randf_range(-1.2, 1.2), 0)
		else:
			t.position = Vector3(x, 1.55, 0.26)
		n.add_child(t)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.75, 0.5)
	light.light_energy = 2.4
	light.omni_range = 7.0
	light.position = Vector3(0, 2.6, 2.4)
	n.add_child(light)
	var names: Dictionary = {"hammer": "hammers", "tongs": "tongs", "shoe": "horseshoes"}
	var what: String = names[kind]
	var it := Interactable.new("Look at the rack", 2.2, func() -> void: GameState.show_message("A rack for %s. Some still hang where the smith left them. Some pegs are bare, and what hung there lies on the floor, finished with." % what))
	it.position = Vector3(0, 1.0, 1.0)
	n.add_child(it)


func _lay_hand(id: String) -> void:
	if _anvil_done:
		GameState.show_message("Cold iron. It has said what it had to say.")
		return
	if id == "anvil":
		_anvil_done = true
		Sfx.play("block", -4.0, 0.5)
		chest_key1 = key_chest(Vector3(-25.0, 0, -54.5), 0.0, false, "k1")
		_watch_chests(self)
		mark("anvil")
		GameState.show_message("The anvil rings under your palm - one clear note, as if it had been struck. Something heavy drops out of the dark behind the verse.\n\nA chest.")
	else:
		GameState.show_message("Nothing answers. Then, from the corners, something does.\n\nThat was not what the verse meant.")
		if _alive(foes.get("rest", [])) < 3:
			var list: Array = foes.get("rest", [])
			list.append(_spawn("c", Vector3(-31, 0.3, -48.6)))
			list.append(_spawn("c", Vector3(-23, 0.3, -48.6)))
			foes["rest"] = list


# ====================================================================== 6. the slag race

func _build_race() -> void:
	# (as high as a church: a broken crane runs across it far above, see forge_steps.gd)
	steps.tall_room(17, 47, -24, -42, 0.0, 13.0, {"w": [[-33.0, 0.0]], "n": [[44.0, 0.0]], "e": [[-28.0, ForgeSteps.CRANE_Y]]})
	for at: Vector3 in [Vector3(17.62, 3.0, -28.5), Vector3(17.62, 3.0, -37.5), Vector3(46.38, 3.0, -28.5), Vector3(46.38, 3.0, -37.5), Vector3(30.0, 4.6, -41.38)]:
		_torch(at)
	lock1 = locked_door(Vector3(44.0, 0, -42.5), true, false, "l1")
	_block(Vector3(4, 5.0, 18), Vector3(19, -2.5, -33), _stone)
	_block(Vector3(8, 5.0, 18), Vector3(43, -2.5, -33), _stone)
	# the bed of the race, four metres down, and the walls of its channel
	_block(Vector3(18, 1.0, 18), Vector3(30, -4.5, -33), _stone_dark)
	_block(Vector3(18, 5.0, 1.0), Vector3(30, -2.5, -42.5), _stone_dark)
	_block(Vector3(11, 5.0, 1.0), Vector3(26.5, -2.5, -23.5), _stone_dark)
	_block(Vector3(3, 5.0, 1.0), Vector3(37.5, -2.5, -23.5), _stone_dark)
	_block(Vector3(4, 0.4, 1.0), Vector3(34, -0.2, -23.5), _stone_dark)
	var race: Dictionary = _slag(Vector3(30, -1.6, -33), Vector2(18, 18))
	race["name"] = "race"
	# a ramp from the west ledge down to the bed: it runs under the slag until the race is drained
	var ramp := _block(Vector3(11.31, 0.5, 3.0), Vector3(26.157, -2.332, -25.5), _trim)
	ramp.rotation.z = -atan(0.4)
	# stepping-stones wide enough that a plain jump AND a held glide both land on them; the last
	# hop, to the far ledge, is the long one - a glide makes it easily, a plain jump only from the very edge
	for top: Array in [[Vector3(26.0, 0, -33.0), false, 2.3], [Vector3(33.0, 0, -33.0), true, 2.1]]:
		var body := StaticBody3D.new()
		var sunk: bool = top[1]
		body.position = (top[0] as Vector3) + Vector3(0, -3.2 if sunk else 0.0, 0)
		var r: float = top[2]
		_part(body, MeshKit.column([[-4.0, r * 0.75, r * 0.75], [-0.5, r * 0.85, r * 0.85], [-0.25, r * 1.05, r * 1.05], [0.0, r, r]], 16), _trim, Vector3.ZERO)
		_part(body, MeshKit.ring(r * 0.82, r * 0.82, Vector2(0.08, 0.02), 28), _gold, Vector3(0, 0.02, 0))
		var cs := CollisionShape3D.new()
		var cyl := CylinderShape3D.new()
		cyl.radius = r
		cyl.height = 4.0
		cs.shape = cyl
		cs.position.y = -2.0
		body.add_child(cs)
		add_child(body)
		if sunk:
			_step = body
	# the bell-stone on its own pier, with a slab behind it to catch the bolt
	var pier := StaticBody3D.new()
	pier.position = Vector3(36.4, 0, -39.4)
	_part(pier, MeshKit.column([[-4.0, 0.9, 0.9], [-0.25, 1.1, 1.1], [0.0, 1.0, 1.0]], 12), _trim, Vector3.ZERO)
	add_child(pier)
	_block(Vector3(0.4, 2.8, 2.6), Vector3(37.4, 1.0, -39.4), _stone_dark)
	bell = CrystalSwitch.new()
	bell.position = Vector3(36.3, 0, -39.4)
	add_child(bell)
	bell.struck.connect(_on_bell)
	_plate(Vector3(20.3, 0, -29.6), -PI / 2.0, T_RACE)
	# two torches low on the south wall, just clear of the slag: they mark the door in the bed long
	# before she can reach it, and light the bed once the race is dry
	for x: float in [31.2, 36.8]:
		_torch(Vector3(x, -1.0, -24.15))
	for q: Vector3 in [Vector3(25.0, -2.0, -37.0), Vector3(35.5, -2.0, -30.0), Vector3(30.0, -2.0, -26.5)]:
		var lamp := OmniLight3D.new()
		lamp.light_color = Color(1.0, 0.6, 0.3)
		lamp.light_energy = 0.0
		lamp.omni_range = 13.0
		lamp.position = q
		add_child(lamp)
		_bed_lamps.append(lamp)
	pots([Vector3(17.7, 0, -25.0), Vector3(17.8, 0, -41.0), Vector3(46.0, 0, -25.2), Vector3(45.2, 0, -25.0), Vector3(46.2, 0, -40.8)])
	zone(17, 21, -24, -42, Vector3(19.0, 0.3, -33.0))
	zone(39, 47, -24, -42, Vector3(42.0, 0.3, -33.0))
	_pack("race", 17, 47, -24, -42, [["m", Vector3(28, 3.2, -30)], ["m", Vector3(33, 3.2, -36)], ["s", Vector3(44.5, 0.1, -27.5)]])
	_hall(42, 46, -42, -46, true)


func _on_bell() -> void:
	if step_up:
		return
	step_up = true
	mark("step")
	create_tween().tween_property(_step, "position:y", 0.0, 1.2).set_trans(Tween.TRANS_SINE)
	GameState.show_message("The bell-stone rings, and something under the slag answers it. A second stepping-stone shoulders up out of the race.")


func _drain() -> void:
	if race_dry:
		GameState.show_message("The chain is wound right down. The race is dry.")
		return
	race_dry = true
	mark("race_dry")
	winch.prompt = "The winch is wound"
	for pool: Dictionary in _pools:
		if pool.get("name", "") == "race":
			pool["on"] = false
			var tw := create_tween().set_parallel()
			tw.tween_property(pool["mesh"], "position:y", -4.6, 3.0)
			tw.tween_property(pool["light"], "light_energy", 2.2, 3.0)
			tw.tween_property(pool["light"], "position:y", -1.5, 3.0)
			for lamp in _bed_lamps:
				tw.tween_property(lamp, "light_energy", 3.0, 3.0)
	Sfx.play("stone", -2.0, 0.6)
	GameState.show_message("The winch turns like it was oiled yesterday. Far below, iron shrieks, and a long hot breath goes out of the mountain.\n\nThe SLAG RACE is running dry.")
	GameState.show_message("Flick: \"East side. The room with the stepping-stones. There was a ramp going down INTO the slag, remember? And I think that door behind the winch is the quick way down. Quick for birds.\"")


# ====================================================================== 7-10. the great furnace

func _build_furnace() -> void:
	_R(39, 55, -46, -62, {"s": [44.0, 53.0], "n": [47.0], "e": [-54.0]})
	# the furnace front: three wheels, a lever, a door
	_block(Vector3(6.4, 1.2, 0.3), Vector3(47.0, 5.2, -61.8), _plate_mat, false)
	for i in 3:
		_dial(i, Vector3(40.4 + i * 1.5, 0, -60.9))
	var lv := Node3D.new()
	lv.position = Vector3(50.6, 0, -61.0)
	add_child(lv)
	_part(lv, MeshKit.round_box(Vector3(0.6, 1.0, 0.5), 0.05), _iron, Vector3(0, 0.5, 0))
	_part(lv, MeshKit.column([[0.0, 0.05, 0.05], [0.9, 0.05, 0.05]], 6), _gold, Vector3(0, 1.0, 0)).rotation.x = 0.6
	lever = Interactable.new("Pull the furnace lever", 1.6, _pull_lever)
	lever.position = Vector3(0, 1.0, 0.6)
	lv.add_child(lever)
	_plate(Vector3(52.6, 0, -60.6), 0.0, T_FURNACE)
	# the three racks whose tools the wheels ask after, on three walls of this same room
	_rack(Vector3(39.72, 0, -55.2), PI / 2.0, "hammer", 4, 2)
	_rack(Vector3(54.28, 0, -49.0), -PI / 2.0, "tongs", 2, 2)
	_rack(Vector3(48.5, 0, -46.05), PI, "shoe", 5, 1, 3.7)
	_door_furnace = door_at(Vector3(47.0, 0, -62.5), true, true)
	# the coal cellar's pilot, behind bars in the corner
	coal_pilot = FireTarget.new()
	coal_pilot.position = Vector3(40.4, 0, -47.4)
	add_child(coal_pilot)
	_grate(Vector3(41.8, 1.8, -47.4), Vector3(0.3, 3.6, 2.8))
	_grate(Vector3(40.4, 1.8, -48.8), Vector3(2.8, 3.6, 0.3))
	_door_coal = door_at(Vector3(53.0, 0, -45.5), true, true)
	coal_pilot.kindled.connect(func() -> void:
		mark("coal")
		_move_door(_door_coal, true)
		GameState.show_message("The pilot catches behind its bars. In the south wall a door slides down into the floor."))
	_plate(Vector3(42.9, 0, -49.6), PI / 2.0, T_COAL)
	pots([Vector3(54.2, 0, -59.4), Vector3(39.9, 0, -51.4), Vector3(54.2, 0, -57.2)])
	zone(39, 55, -46, -62, Vector3(44.0, 0.3, -48.0))
	_pack("furnace", 39, 55, -48, -62, [["temper", Vector3(47, 0.1, -55)], ["c", Vector3(42, 0.3, -58)], ["c", Vector3(52, 0.3, -57)]])
	_hall(45, 49, -62, -64, true)

	# the firebox
	_R(42, 52, -64, -72, {"s": [47.0]})
	_grate(Vector3(47.0, 1.8, -69.0), Vector3(10.0, 3.6, 0.3))
	_block(Vector3(10.0, H - 3.6, 0.5), Vector3(47.0, 3.6 + (H - 3.6) * 0.5, -69.0), _stone_dark)
	pilot = FireTarget.new()
	pilot.position = Vector3(47.0, 0, -70.6)
	pilot.scale = Vector3.ONE * 1.3
	add_child(pilot)
	pilot.kindled.connect(_on_furnace_lit)
	_plate(Vector3(43.6, 0, -67.6), 0.0, T_PILOT)
	pots([Vector3(51.0, 0, -65.2), Vector3(50.2, 0, -65.0)])

	# the coal cellar (optional)
	_hall(51, 55, -44, -46, true)
	_R(51, 61, -32, -44, {"n": [53.0]})
	for k in 5:
		_block(Vector3(1.6, 0.9 + (k % 2) * 0.5, 1.6), Vector3(59.6, 0.45 + (k % 2) * 0.25, -33.4 - k * 2.1), Mats.toon(Color(0.07, 0.06, 0.07), {"outline": 0.01, "spec": 0.5}))
	_gems([Vector3(54, 0, -36), Vector3(56, 0, -34.5), Vector3(57, 0, -38), Vector3(53, 0, -40.5)], 5)
	_gems([Vector3(56.5, 0, -41.5)], 20)
	pots([Vector3(52.2, 0, -33.2), Vector3(53.1, 0, -33.0), Vector3(52.3, 0, -34.2)])
	zone(51, 61, -32, -44, Vector3(53.0, 0.3, -42.0))
	_pack("coal", 51, 61, -32, -43, [["m", Vector3(55, 3.0, -37)], ["m", Vector3(57, 3.0, -40)]])

	# the tempering room
	_hall(55, 59, -52, -56, false)
	_R(59, 71, -48, -60, {"w": [-54.0], "n": [66.5]})
	steps.cut_corner(59, -48, -1, 1, 2.0)
	_plate(Vector3(63.0, 0, -49.0), PI, T_BATHS, "Read the verse")
	var liquids: Dictionary = {"OIL": [Color(0.05, 0.04, 0.03), Color(0, 0, 0)], "WATER": [Color(0.2, 0.45, 0.8), Color(0.0, 0.15, 0.5)], "BRINE": [Color(0.92, 0.92, 0.86), Color(0.3, 0.3, 0.25)]}
	var order: Array[String] = ["WATER", "OIL", "BRINE"]
	for i in 3:
		var id: String = order[i]
		var at := Vector3(69.2, 0, -50.5 - i * 3.5)
		var liq: Array = liquids[id]
		_prop(ForgeProps.tub(liq[0], liq[1], 1.5), at, 0.0, Vector3(1.6, 1.2, 1.6))
		_part(self, MeshKit.round_box(Vector3(0.06, 0.5, 1.3), 0.02), _plate_mat, at + Vector3(1.7, 2.3, 0))
		var it := Interactable.new("Quench the blank in the " + id, 2.1, func() -> void: _dip(id))
		it.position = at + Vector3(-1.2, 1.0, 0)
		add_child(it)
		baths[id] = it
	# the rack of blanks
	_block(Vector3(2.4, 0.9, 0.8), Vector3(62.2, 0.45, -58.9), _stone_dark)
	for k in 4:
		_part(self, MeshKit.round_box(Vector3(0.12, 0.05, 0.6), 0.01), ForgeProps.steel(), Vector3(61.4 + k * 0.5, 0.93, -58.9))
	pots([Vector3(60.1, 0, -58.9), Vector3(60.2, 0, -58.0)])
	zone(59, 71, -48, -60, Vector3(61.0, 0.3, -54.0))


func _dial(i: int, pos: Vector3) -> void:
	var n := Node3D.new()
	n.position = pos
	add_child(n)
	_part(n, MeshKit.round_box(Vector3(0.9, 1.0, 0.6), 0.05), _iron, Vector3(0, 0.5, 0))
	_part(n, MeshKit.ring(0.3, 0.3, Vector2(0.05, 0.05), 16), _gold, Vector3(0, 0.6, 0.34)).rotation.x = PI / 2.0
	_part(n, MeshKit.round_box(Vector3(1.15, 2.3, 0.1), 0.03), Mats.toon(Color(0.30, 0.19, 0.12), {"outline": 0.012}), Vector3(0, 2.2, -0.35))
	var icon: Node3D = ForgeProps.tool(["hammer", "tongs", "shoe"][i])
	icon.position = Vector3(0, 2.1, -0.22)
	n.add_child(icon)
	var pips: Array[MeshInstance3D] = []
	for k in 7:
		pips.append(_part(n, MeshKit.gem(6, 0.5, 0.9, 0.9, 0.1), _iron, Vector3(-0.42 + k * 0.14, 1.45, -0.26), Vector3(0.12, 0.12, 0.08)))
	_dial_pips.append(pips)
	var it := Interactable.new("Turn the %s wheel (it stands at 0)" % DIAL_NAMES[i], 1.5, func() -> void: _turn(i))
	it.position = Vector3(0, 1.0, 0.6)
	n.add_child(it)
	dial_its.append(it)


func _turn(i: int) -> void:
	if furnace_open:
		return
	dials[i] = (dials[i] + 1) % 8
	_show_dial(i)
	Sfx.play("block", -12.0, 1.2 + dials[i] * 0.08)


func _show_dial(i: int) -> void:
	dial_its[i].prompt = "Turn the %s wheel (it stands at %d)" % [DIAL_NAMES[i], dials[i]]
	var lit := Mats.toon(Color(1.0, 0.6, 0.15), {"emission": Color(2.4, 1.0, 0.1), "outline": 0.0})
	var pips: Array = _dial_pips[i]
	for k in 7:
		(pips[k] as MeshInstance3D).material_override = lit if k < dials[i] else _iron


func _pull_lever() -> void:
	if furnace_open:
		return
	if dials == COMBO:
		furnace_open = true
		lever.enabled = false
		for it in dial_its:
			it.enabled = false
		_move_door(_door_furnace, true)
		mark("furnace_open")
		GameState.show_message("Four. Two. Five. Three bolts draw back, one after another, and the furnace door sinks into the floor.")
		return
	_wrong_tries += 1
	Sfx.play("block", -4.0, 0.5)
	var right := 0
	var off := -1
	for i in 3:
		if dials[i] == COMBO[i]:
			right += 1
		elif off < 0:
			off = i
	GameState.show_message(["The lever drops. Behind the door three bolts sit where they are.", "The lever drops. Behind the door ONE bolt draws back, waits for the other two, and falls to again.", "The lever drops. Behind the door TWO bolts draw back, wait for the third, and fall to again."][right] + " Something inside the furnace turns over, and coughs.")
	if _wrong_tries == 1:
		GameState.show_message("Flick: \"Wheels with pictures. Hammer, tongs, shoe. And racks with hammers, tongs and shoes. In the same room. I'm only a bird, but.\"")
	elif _wrong_tries >= 2:
		GameState.show_message("Flick: \"The %s one didn't budge. Count what's HANGING on that rack. Not what's on the floor.\"" % ["hammer", "tongs", "shoe"][off])
	var list: Array = foes.get("cough", [])
	if _alive(list) < 3:
		list.append(_spawn("c", Vector3(46, 0.3, -59.5)))
		list.append(_spawn("c", Vector3(48, 0.3, -59.5)))
		foes["cough"] = list


func _on_furnace_lit() -> void:
	_fire_up()
	mark("furnace_lit")
	GameState.show_message("The pilot catches, and the Great Furnace takes one enormous breath.\n\nThe walls tick as they warm. Somewhere to the east, water begins to steam. And far off through the rock, slow and huge, bellows start to work.")
	GameState.show_message("Flick: \"Hear that? Bellows. Hot air going up somewhere. Lovely. Useless, unless you were very, VERY light. ...Why did I say that?\"")


## The Great Furnace is burning: the baths will take a temper, and every bellows in the mountain works.
func _fire_up() -> void:
	furnace_lit = true
	_add_draft(Vector3(-47.0, 3.5, -33.0), Vector3(8.0, 9.0, 12.0))
	for c: float in FLUES:
		_add_draft(Vector3(c, UP + 3.0, -79.0), Vector3(3.8, 6.0, 3.8))
	var glow := OmniLight3D.new()
	glow.light_color = Color(1.0, 0.5, 0.15)
	glow.light_energy = 5.0
	glow.omni_range = 16.0
	glow.position = Vector3(47.0, 2.5, -70.0)
	add_child(glow)


func _add_draft(at: Vector3, size: Vector3) -> void:
	var d := Draft.new(size, Vector3(0, 30, 0))
	d.position = at
	add_child(d)
	drafts.append(d)


func _dip(id: String) -> void:
	if tempered:
		GameState.show_message("The bath steams gently. You have what you came for.")
		return
	if not furnace_lit:
		GameState.show_message("The blanks on the rack are cold and the baths are skinned over with dust. Nothing here will take a temper until the Great Furnace is burning.")
		return
	if _dips.has(id):
		GameState.show_message("Once in each. It has been in that one.")
		return
	_dips.append(id)
	Sfx.play("flame", -6.0, 1.6)
	if _dips.size() < 3:
		GameState.show_message("You take the glowing blank in the tongs and put it down into the %s. It screams, and steam goes up." % id.to_lower())
		return
	if _dips == QUENCH:
		tempered = true
		give_key("k2")
		Sfx.play("item", -4.0)
		GameState.show_message("Oil, then brine, then water. The steel sings all the way down the scale and goes quiet.\n\nWhat you lift out of the last bath is not a blade. It is a SMALL KEY, and it is still warm.")
	else:
		var why := "The WATER went first, on white-hot steel: it cracked."
		if _dips[0] == "BRINE":
			why = "The BRINE went first, on white-hot steel: it pitted, and split along the pits."
		elif _dips[0] == "OIL":
			why = "The oil was right. But the BRINE went on after the WATER, and only washed off."
		_dips.clear()
		GameState.show_message("There is a sound like a small bone breaking. The blank comes out of the bath in two pieces.\n\n" + why + "\n\nThere are more on the rack.")
		var list: Array = foes.get("baths", [])
		if _alive(list) < 2:
			list.append(_spawn("c", Vector3(62, 0.3, -57)))
			foes["baths"] = list


# ====================================================================== 11-12. the striker, and the ash vault

func _build_striker() -> void:
	_R(21, 37, -46, -62, {"n": [32.0], "w": [-54.0]})
	lock2 = locked_door(Vector3(32.0, 0, -68.5), true, false, "l2")
	_mini_in = door_at(Vector3(32.0, 0, -62.5), true, false)
	_mini_out = door_at(Vector3(20.5, 0, -54.0), false, true)
	for p: Vector3 in [Vector3(24, 0, -49), Vector3(34, 0, -49), Vector3(24, 0, -59), Vector3(34, 0, -59)]:
		_pillar(p)
	fight_pots("striker", [Vector3(22.2, 0, -47.2), Vector3(35.8, 0, -47.2), Vector3(22.2, 0, -60.8), Vector3(35.8, 0, -60.8)], func() -> int: return mini_state)
	_hall(17, 21, -52, -56, false)
	# the ash vault
	_R(8, 17, -48, -60, {"e": [-54.0], "s": [10.0]})
	_block(Vector3(3.6, 0.3, 3.6), Vector3(12.5, 0.15, -55.5), _stone_dark)
	chest_ash = Chest.new("ashform", "You remember ASH FORM.\n\nPress {ash} to let go of your shape and drift as ash for a breath. Nothing can strike what is already burnt. Bars cannot hold it. And rising air will carry it.")
	chest_ash.position = Vector3(12.5, 0.3, -55.5)
	add_child(chest_ash)
	chest_ash.opened.connect(func() -> void:
		GameState.show_message("Flick: \"WHOA. Warn me next time! I was IN that hair. ...It's fine. I'm fine. I came back too. Apparently I do that.\"")
		GameState.show_message("Flick: \"Those bars to the south - that's the big anvil room through there. Walk at them. As ash, I mean. Not as you. As you it just hurts.\""))
	_sigil(Vector3(12.5, 3.6, -59.9))
	zone(8, 17, -48, -60, Vector3(13.0, 0.3, -52.0))


func _tick_striker(p: Vector3) -> void:
	var inside: bool = p.x > 20.0 and p.x < 37.5 and p.z < -46.0 and p.z > -62.9
	match mini_state:
		0:
			if inside and p.z > -60.2 and GameState.message_text == "":
				mini_state = 1
				_mini_pending = true
				_move_door(_mini_in, false)
				GameState.show_message("The iron figure by the far wall was not a statue.\n\nTHE STRIKER\nthe smith's helper, still waiting to be told to stop")
				GameState.show_message("Flick: \"It hits the floor and the floor hits YOU. Jump the ring! Then hit it while it's getting its breath back!\"")
		1:
			if _mini_pending and GameState.message_text == "":
				_mini_pending = false
				striker = ForgeStriker.new()
				striker.position = Vector3(24.5, 0.2, -54.0)
				add_child(striker)
				striker.died.connect(_on_striker_died)
			elif not inside and not _mini_pending:
				# she fell and rose again somewhere else: the fight starts over
				mini_state = 0
				if is_instance_valid(striker):
					striker.queue_free()
				_move_door(_mini_in, true)


func _on_striker_died() -> void:
	mini_state = 2
	mark("striker")
	_move_door(_mini_in, true)
	_move_door(_mini_out, true)
	GameState.show_message("The Striker folds down onto its knees, slowly, like a tool being put away. A door grinds open to the west.")


# ====================================================================== 13. the barred cell

func _build_cell() -> void:
	_R(12, 24, -8, -20, {"w": [-16.0]})
	_grate(Vector3(18.5, 1.8, -14.0), Vector3(0.3, 3.6, 12.0))
	_block(Vector3(0.5, H - 3.6, 12.0), Vector3(18.5, 3.6 + (H - 3.6) * 0.5, -14.0), _stone_dark)
	chest_key3 = key_chest(Vector3(22.0, 0, -14.0), -PI / 2.0, false, "k3")
	chest_key3.opened.connect(func() -> void:
		var list: Array = [_spawn("b", Vector3(15.0, 0.4, -11.0)), _spawn("c", Vector3(14.0, 0.3, -17.5)), _spawn("c", Vector3(16.5, 0.3, -14.0))]
		foes["cell"] = list
		GameState.show_message("Flick: \"Um. Ember. The other side of the bars just filled up. Good thing bars don't mean much to you any more!\""))
	pots([Vector3(23.0, 0, -9.2), Vector3(22.2, 0, -9.0), Vector3(23.0, 0, -18.8), Vector3(13.2, 0, -9.2)])
	zone(12, 18, -8, -20, Vector3(14.0, 0.3, -16.0))
	_pack("cellguard", 12.5, 18, -8, -20, [["s", Vector3(16.8, 0.1, -9.6)]])


# ====================================================================== 14. the bellows hall

func _build_bellows_hall() -> void:
	chamber(-59, -37, -24, -42, {"e": [-33.0]}, ["n"], false)
	_arch(Vector3(-36.5, 0, -33.0), false)
	# this hall is twice the height of the others: nobody drifts out over the top
	_wall(-60, -58, -42.5, true, 0.0, 12.0)
	_wall(-58, -54, -42.5, true, 0.0, UP)
	_wall(-58, -54, -42.5, true, UP + 3.6, 12.0)
	_wall(-54, -36, -42.5, true, 0.0, 12.0)
	_wall(-60, -36, -23.5, true, H, 12.0)
	_wall(-43, -23, -59.5, false, H, 12.0)
	_wall(-43, -23, -36.5, false, H, 12.0)
	_block(Vector3(24, 0.4, 20), Vector3(-48, 12.2, -33), _roof_mat, false)
	_pit(-59, -37, -24, -42)
	_block(Vector3(4, 5.0, 18), Vector3(-39, -2.5, -33), _stone)
	_block(Vector3(6, 9.5, 18), Vector3(-56, -0.25, -33), _stone)
	_slag(Vector3(-47, -1.6, -33), Vector2(12, 18))
	# the bellows that will work again when the furnace does
	for z: float in [-26.5, -39.5]:
		_prop(ForgeProps.bellows(1.6), Vector3(-38.6, 0, z), PI / 2.0, Vector3(2.0, 1.8, 2.2))
	_part(self, MeshKit.ring(3.4, 4.6, Vector2(0.16, 0.16), 24), _iron, Vector3(-47, -1.45, -33))
	_plate(Vector3(-38.0, 0, -30.0), -PI / 2.0, T_BELLOWS)
	for z: float in [-27.0, -39.0]:
		_torch(Vector3(-37.62, 3.0, z))
		_torch(Vector3(-58.38, UP + 3.0, z))
	zone(-41, -37, -24, -42, Vector3(-39.0, 0.3, -35.5))
	zone(-59, -53, -24, -42, Vector3(-56.0, UP + 0.3, -36.0))
	_pack("bellows", -41, -37, -24, -42, [["m", Vector3(-45, 3.5, -29)], ["m", Vector3(-46, 3.5, -37)], ["s", Vector3(-56.5, UP + 0.1, -27.0)]])
	_say(-41, -37, -24, -42, "Flick: \"Too far to glide, too high to jump, and no stairs. But look at the sparks going up over the slag. Something's blowing. Be light, Ember.\"", "ashform")


# ====================================================================== the smith's door, the crucible, the last room

func _build_crucible() -> void:
	_hall(-2, 2, -44, -48, true)
	_R(-5, 5, -48, -60, {"s": [0.0], "n": [0.0]})
	# (Flick promises hearts in these, and she comes to them from the climb and the crane: every one has one)
	heart_pots([Vector3(-4.0, 0, -49.0), Vector3(4.0, 0, -49.0), Vector3(-4.0, 0, -59.0), Vector3(4.0, 0, -59.0)])
	for sx: float in [-1.0, 1.0]:
		_prop(ForgeProps.anvil(1.3), Vector3(sx * 3.6, 0, -54.0), PI / 2.0, Vector3(1.0, 1.3, 1.6))
	zone(-5, 5, -48, -60, Vector3(0, 0.3, -52.0))
	_say(-5, 5, -48, -60, "Flick: \"This is the part where I say be careful and you aren't. Break the pots first. There are always hearts in the pots before a door like that.\"")
	_hall(-2, 2, -60, -64, true)
	_R(-12, 12, -64, -88, {"s": [0.0], "n": [0.0]})
	_boss_in = door_at(Vector3(0, 0, -63.5), true, false)
	_boss_out = door_at(Vector3(0, 0, -88.5), true, not GameState.flags.get("forge_boss", false))
	fight_pots("boss", [Vector3(-10.8, 0, -65.4), Vector3(-9.9, 0, -65.2), Vector3(10.8, 0, -65.4), Vector3(-10.8, 0, -86.6), Vector3(10.8, 0, -86.6)], func() -> int: return 2 if _boss_beaten() else boss_state)
	# the cage
	var c := Vector3(0, 0, -76.0)
	_block(Vector3(6.6, 0.1, 6.6), c + Vector3(0, 0.03, 0), _plate_mat, false)
	if not GameState.flags.get("forge_boss", false):
		for side: Array in [[Vector3(0, 1.8, 3.0), Vector3(6.0, 3.6, 0.3)], [Vector3(0, 1.8, -3.0), Vector3(6.0, 3.6, 0.3)], [Vector3(3.0, 1.8, 0), Vector3(0.3, 3.6, 6.0)], [Vector3(-3.0, 1.8, 0), Vector3(0.3, 3.6, 6.0)]]:
			_cage.append(_grate_node(c + (side[0] as Vector3), side[1]))
		_cage.append(_block(Vector3(6.6, 0.4, 6.6), c + Vector3(0, 3.8, 0), _iron))
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				_cage.append(_block(Vector3(0.5, 3.6, 0.5), c + Vector3(sx * 3.0, 1.8, sz * 3.0), _iron))
		boss = ForgeBoss.new()
		boss.position = c
		boss.half = Vector2(12, 12)
		add_child(boss)
		boss.died.connect(_on_boss_died)
	_hall(-2, 2, -88, -92, true)
	_R(-8, 8, -92, -104, {"s": [0.0]})
	mural(Vector3(0, 2.1, -103.9), 0.0, MURAL, Color(0.42, 0.26, 0.16), true)
	exit_it = Interactable.new("Follow the smoke out", 2.6, func() -> void:
		GameState.flags["forge_done"] = true
		get_tree().call_group("main", "goto", "pyre"))
	exit_it.position = Vector3(6.4, 1.0, -98.0)
	add_child(exit_it)
	_block(Vector3(0.3, 3.6, 2.4), Vector3(7.85, 1.8, -98.0), Mats.toon(Color(1.0, 0.8, 0.5), {"emission": Color(1.6, 1.0, 0.4), "outline": 0.0}), false)
	_prop(ForgeProps.anvil(1.2), Vector3(-4.5, 0, -100.0), 0.4, Vector3(1.4, 1.2, 0.9))
	pots([Vector3(-7.0, 0, -93.0), Vector3(7.0, 0, -93.2)])
	zone(-8, 8, -92, -104, Vector3(0, 0.3, -94.0))


func _tick_boss(p: Vector3) -> void:
	if boss == null or not is_instance_valid(boss):
		return
	var inside: bool = absf(p.x) < 12.0 and p.z < -62.9 and p.z > -89.0
	if boss_state == 0 and inside and p.z < -66.5 and GameState.message_text == "":
		boss_state = 1
		_move_door(_boss_in, false)
		boss.wake()
		GameState.show_message("In a cage of black iron in the middle of the floor, something that was only embers a moment ago opens like an eye.\n\nTHE LAST FIRE\nwhat the smith could not put out")
		GameState.show_message("Flick: \"Oh. OH. THAT'S why somebody put the forge out. Ember - we lit it again. That was us. We did that.\"")
	elif boss_state == 1 and not inside:
		boss_state = 0
		boss.reset()
		_move_door(_boss_in, true)


func _on_boss_died() -> void:
	boss_state = 2
	for n in _cage:
		if is_instance_valid(n):
			n.queue_free()
	_move_door(_boss_in, true)
	_move_door(_boss_out, true)
	if not GameState.flags.get("forge_boss", false):
		GameState.flags["forge_boss"] = true
		GameState.max_hearts += 1
	GameState.heal_full()
	GameState.set_objective("Follow the smoke out of the mountain")
	GameState.show_message("The Last Fire goes out the way a held breath goes out. The bars ring once, and fall.\n\nWhere it burned there is a single warm coal. It sinks into your chest as if it had been waiting for you.\n\nYou gained a HEART. The way north is open.")
	GameState.show_message("Flick: \"You always do get it in the end. I mean - well done! First time! Very impressive!\"")
	save_progress()


# ====================================================================== the undercroft (built at y = LOW)

func _build_undercroft() -> void:
	# the tunnel out of the bed of the race, and its lock
	_hall(32, 36, -20, -24, true, false)
	lock4 = locked_door(Vector3(34.0, 0, -23.5), true, false, "l4")
	# the cinder pit
	_R(26, 42, -6, -20, {"n": [34.0], "e": [-13.0]})
	_pit_in = door_at(Vector3(34.0, 0, -20.5), true, false)
	_pit_out = door_at(Vector3(42.5, 0, -13.0), false, true)
	for q: Vector2 in [Vector2(-1, 1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, -1)]:
		steps.cut_corner(26.0 if q.x < 0.0 else 42.0, -6.0 if q.y > 0.0 else -20.0, q.x, q.y, 2.6)
	_plate(Vector3(27.2, 0, -9.2), PI / 2.0, T_PIT, "Read the scratches")
	fight_pots("pit", [Vector3(30.4, 0, -6.9), Vector3(31.3, 0, -7.0), Vector3(38.0, 0, -6.9), Vector3(38.2, 0, -19.1)], func() -> int: return pit_state)
	_hall(42, 46, -11, -15, false)
	# the fire walk
	_R(46, 62, -9, -17, {"w": [-13.0], "e": [-13.0]})
	for x: float in [50.5, 54.0, 57.5]:
		_curtain(x)
	_hall(62, 66, -11, -15, false)
	# the clinker vault
	_R(66, 78, -7, -19, {"w": [-13.0], "n": [72.0]})
	steps.cut_corner(78, -7, 1, 1, 3.0)
	steps.cut_corner(66, -7, -1, 1, 3.0)
	_block(Vector3(4.0, 0.3, 4.0), Vector3(74.0, 0.15, -13.0), _stone_dark)
	chest_boss = key_chest(Vector3(74.0, 0.3, -13.0), -PI / 2.0, true, "bk")
	_gems([Vector3(70, 0, -17), Vector3(72, 0, -9), Vector3(76, 0, -17)], 5)
	pots([Vector3(71.4, 0, -8.0), Vector3(72.3, 0, -7.9), Vector3(77.0, 0, -17.8)])
	zone(26, 42, -6, -20, Vector3(34.0, LOW + 0.3, -22.0))
	zone(46, 49.5, -9, -17, Vector3(47.5, LOW + 0.3, -13.0))
	zone(66, 78, -7, -19, Vector3(68.0, LOW + 0.3, -13.0))


## Between waves: a heart for her trouble, and a moment to take it. True when the next wave may come.
func _pit_breath() -> bool:
	if pit_wave == 0:
		return true
	if not _pit_paused:
		_pit_paused = true
		_pit_rest = 2.4
		if pit_wave < 3:
			var h := HeartPickup.new()
			add_child(h)
			h.global_position = Vector3(34.0, LOW, -13.0)
	_pit_rest -= get_process_delta_time()
	if _pit_rest > 0.0:
		return false
	_pit_paused = false
	return true


## A curtain of fire across the Fire Walk: solid to flesh, nothing to ash.
func _curtain(x: float) -> void:
	_curtains.append(x)
	var g := StaticBody3D.new()
	g.position = Vector3(x, 1.8, -13.0)
	g.collision_layer = 4
	g.collision_mask = 0
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(0.5, 3.6, 8.0)
	cs.shape = sh
	g.add_child(cs)
	_root.add_child(g)
	_block(Vector3(0.9, 0.08, 8.0), Vector3(x, 0.04, -13.0), _iron, false)
	_block(Vector3(0.9, H - 3.6, 8.0), Vector3(x, 3.6 + (H - 3.6) * 0.5, -13.0), _stone_dark)
	for k in 9:
		var f: Node3D = _flames(_root, 1.9)
		f.position = Vector3(x, 0.05, -9.5 - k * 0.875)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.5, 0.15)
	light.light_energy = 2.5
	light.omni_range = 7.0
	light.position = Vector3(x, 2.0, -13.0)
	_root.add_child(light)


func _tick_pit(ember: Node3D, p: Vector3) -> void:
	var low: bool = p.y < -1.5
	var inside: bool = low and p.x > 26.0 and p.x < 42.4 and p.z < -6.0 and p.z > -20.9
	if pit_state == 0 and inside and p.z > -18.6 and GameState.message_text == "":
		pit_state = 1
		pit_wave = 0
		_pit_paused = false
		_move_door(_pit_in, false)
		GameState.show_message("The door drops shut behind you. All round the pit, the clinker begins to open its eyes.")
	elif pit_state == 1:
		if not inside:
			pit_state = 0
			for e: Variant in pit_foes:
				if is_instance_valid(e):
					(e as Node).queue_free()
			pit_foes.clear()
			_move_door(_pit_in, true)
		elif _alive(pit_foes) == 0 and GameState.message_text == "" and _pit_breath():
			pit_wave += 1
			pit_foes.clear()
			var y: float = LOW
			match pit_wave:
				1:
					for q: Vector3 in [Vector3(28, 0.3, -8), Vector3(40, 0.3, -8), Vector3(28, 0.3, -18), Vector3(40, 0.3, -18)]:
						pit_foes.append(_spawn("c", q + Vector3(0, y, 0)))
				2:
					for q: Vector3 in [Vector3(27.5, 0.1, -13), Vector3(40.5, 0.1, -13)]:
						pit_foes.append(_spawn("s", q + Vector3(0, y, 0)))
					for q: Vector3 in [Vector3(34, 3.0, -9), Vector3(34, 3.0, -17)]:
						pit_foes.append(_spawn("m", q + Vector3(0, y, 0)))
				3:
					# the one who has been keeping them warm, and what is left of them
					pit_foes.append(_spawn("temper", Vector3(34, 0.1 + y, -12.5)))
					for q: Vector3 in [Vector3(28, 0.3, -13), Vector3(40, 0.3, -13)]:
						pit_foes.append(_spawn("c", q + Vector3(0, y, 0)))
				_:
					pit_state = 2
					mark("pit")
					_move_door(_pit_in, true)
					_move_door(_pit_out, true)
					GameState.show_message("The last of them goes dark. In the east wall, a door that has not moved since the race was filled drags itself open.")
	# the fire walk burns anyone who leans on it in the flesh
	if low and p.z < -9.0 and p.z > -17.0 and float(ember.get("_ash")) <= 0.0:
		for x: float in _curtains:
			if absf(p.x - x) < 0.95 and ember.has_method("hurt"):
				ember.hurt(1, Vector3(x, p.y, p.z))


# ====================================================================== the galleries (built at y = UP)

func _build_galleries() -> void:
	_hall(-58, -54, -42, -46, true)
	lock3 = locked_door(Vector3(-56.0, 0, -58.5), true, false, "l3")
	pots([Vector3(-58.2, 0, -25.0), Vector3(-57.4, 0, -25.2), Vector3(-54.0, 0, -41.0)])
	# the bellows loft
	_R(-64, -48, -46, -58, {"s": [-56.0], "n": [-56.0]}, false)
	steps.build_boards()
	pots([Vector3(-49.2, 0, -57.0), Vector3(-50.1, 0, -57.2)])
	heart_pots([Vector3(-62.8, 0, -46.9), Vector3(-61.9, 0, -46.8)])
	_hall(-58, -54, -58, -62, true)
	# the three flues
	_R(-64, -48, -62, -76, {"s": [-56.0], "n": [-61.0, -56.0, -51.0]})
	_plate(Vector3(-56.0, 0, -67.0), 0.0, T_FLUES)
	for i in 3:
		var c: float = FLUES[i]
		_block(Vector3(4.0, 1.0, 5.0), Vector3(c, -0.5, -78.5), _stone_dark)
		_wall(c - 2.0, c + 2.0, -76.5, true, H, 10.5)
		_block(Vector3(2.2, 0.9, 0.12), Vector3(c, 5.1, -75.95), _plate_mat, false)
		var text: String = T_FLUE[i]
		var it := Interactable.new("Read the plate over the %s flue" % ["left", "middle", "right"][i], 2.0, func() -> void: GameState.show_message(text))
		it.position = Vector3(c, 1.0, -74.6)
		_root.add_child(it)
		_part(_root, MeshKit.ring(1.5, 1.5, Vector2(0.12, 0.12), 20), _iron, Vector3(c, 0.06, -79.0))
	for x: float in [-63.5, -58.5, -53.5, -48.5]:
		_wall(-81, -77, x, false, 0.0, 10.5)
	_wall(-64, -48, -81.5, true, 0.0, TOP - UP)
	zone(-64, -48, -46, -48.8, Vector3(-56.0, UP + 0.3, -47.2))
	zone(-64, -48, -55.8, -58, Vector3(-56.0, UP + 0.3, -57.0))
	zone(-64, -48, -62, -76, Vector3(-56.0, UP + 0.3, -64.0))
	_pack("loft", -64, -48, -46, -58, [["s", Vector3(-62.5, UP + 0.1, -57.0)]])
	_say(-64, -48, -46, -49, "Flick: \"The bellows are the FLOOR. Look at them breathe. Wait for one to come up, and go with it.\"")
	_pack("flues", -64, -48, -63.5, -76, [["b", Vector3(-56, UP + 0.4, -72)], ["m", Vector3(-60, UP + 3.0, -70)], ["m", Vector3(-52, UP + 3.0, -70)]])


func _tick_flues(ember: Node3D, p: Vector3) -> void:
	if p.z > -77.0 or p.z < -81.0 or p.y < UP + 3.2 or p.y > TOP + 8.0:
		return
	for i in [1, 2]:
		if absf(p.x - FLUES[i]) < 2.0:
			flue_blasts += 1
			ember.global_position = Vector3(-56.0, UP + 0.3, -70.0)
			(ember as CharacterBody3D).velocity = Vector3.ZERO
			if GameState.hearts > 1:
				GameState.damage(1)
			Sfx.play("stone", -2.0, 0.5)
			GameState.show_message("Half-way up, the flue is choked solid. A year of soot lets go all at once and throws you back down into the room.\n\nNot that one.")


# ====================================================================== the chimney tops (built at y = TOP)

func _build_tops() -> void:
	_R(-64, -48, -82, -94, {"s": [-61.0], "e": [-88.0]})
	steps.cut_corner(-48, -82, 1, 1, 2.4)
	steps.cut_corner(-48, -94, 1, -1, 2.4)
	steps.cut_corner(-64, -94, -1, -1, 2.4)
	pots([Vector3(-52.6, 0, -82.9), Vector3(-53.5, 0, -83.0), Vector3(-57.5, 0, -93.1)])
	_hall(-48, -44, -86, -90, false)
	_R(-44, -32, -82, -94, {"w": [-88.0], "e": [-88.0]})
	# the winch
	var w := Node3D.new()
	w.position = Vector3(-35.0, 0, -91.4)
	_root.add_child(w)
	_part(w, MeshKit.round_box(Vector3(1.6, 0.5, 2.6), 0.06), _stone_dark, Vector3(0, 0.25, 0))
	for sz: float in [-1.0, 1.0]:
		_part(w, MeshKit.round_box(Vector3(0.4, 1.6, 0.3), 0.05), _iron, Vector3(0, 1.2, sz * 1.0))
	_part(w, MeshKit.column([[-1.0, 0.45, 0.45], [1.0, 0.45, 0.45]], 12), ForgeProps.rust(), Vector3(0, 1.5, 0)).rotation.x = PI / 2.0
	_part(w, MeshKit.ring(0.8, 0.8, Vector2(0.06, 0.06), 20), _gold, Vector3(0, 1.5, -1.3)).rotation.x = PI / 2.0
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(1.6, 2.2, 2.6)
	cs.shape = sh
	cs.position.y = 1.1
	body.add_child(cs)
	w.add_child(body)
	winch = Interactable.new("Wind the winch", 2.4, _drain)
	winch.position = Vector3(-1.3, 1.0, 0)
	w.add_child(winch)
	_plate(Vector3(-38.6, 0, -92.6), 0.0, T_WINCH)
	chest_key4 = key_chest(Vector3(-38.0, 0, -83.4), PI, false, "k4")
	pots([Vector3(-33.2, 0, -83.2), Vector3(-34.0, 0, -83.0), Vector3(-42.9, 0, -92.8)])
	zone(-64, -48, -82, -94, Vector3(-61.0, TOP + 0.3, -84.5))
	zone(-44, -32, -82, -94, Vector3(-42.0, TOP + 0.3, -88.0))
	_pack("gallery", -64, -48, -84, -94, [["s", Vector3(-50.5, TOP + 0.1, -92.0)], ["s", Vector3(-62.0, TOP + 0.1, -92.5)], ["temper", Vector3(-56, TOP + 0.1, -88)], ["m", Vector3(-54, TOP + 3.0, -88)]])
	_say(-44, -32, -82, -94, "Flick: \"Top of the mountain, nearly. You can smell outside from here. ...That's a very big winch for someone who worked alone.\"")


# ====================================================================== every frame

func _process(delta: float) -> void:
	super(delta)
	var ember: Node3D = get_tree().get_first_node_in_group("player")
	if ember == null:
		return
	var p: Vector3 = ember.global_position
	var xz := Vector2(p.x, p.z)
	# while a message is up the game holds for Ember - so it holds for what is hunting her too
	var talking: bool = GameState.message_text != ""
	if talking or _hushed:
		_hushed = talking
		for e in get_tree().get_nodes_in_group("enemy"):
			if e is Cinderling or e is Moth or e is ForgeSpitter:
				(e as Node).set_physics_process(not talking)
	# slag
	if p.y < UP - 2.0:
		for pool: Dictionary in _pools:
			if pool["on"] and p.y < float(pool.get("y", -1.2)) and (pool["rect"] as Rect2).has_point(xz):
				ember.global_position = checkpoint
				# one mistake, one heart: whoever still holds the stick and walks straight back in is only put back
				var now: int = Engine.get_physics_frames()
				if now - _slag_at > 150 and ember.has_method("hurt"):
					_slag_at = now
					ember.hurt(1, ember.global_position)
				# (standing: the hop of the blow would carry her, wings out, off the ledge again)
				(ember as CharacterBody3D).velocity = Vector3.ZERO
				return
	# cinder that hops into live slag goes back into it: down there nothing could reach it, and a
	# room would never count as cleared
	for e in get_tree().get_nodes_in_group("enemy"):
		if e is Cinderling and (e as Node).get_parent() == self and not (e as Node).is_queued_for_deletion() and (e as Node3D).global_position.y < -1.6:
			var q: Vector3 = (e as Node3D).global_position
			for pool: Dictionary in _pools:
				if pool["on"] and (pool["rect"] as Rect2).has_point(Vector2(q.x, q.z)):
					Sfx.play("flame", -12.0, 0.7)
					(e as Cinderling).died.emit()
					(e as Node).queue_free()
					break
	if GameState.message_text == "":
		for s: Dictionary in _says:
			if not s["done"] and (s["rect"] as Rect2).has_point(xz) and (s["need"] == "" or GameState.has_item(s["need"])):
				s["done"] = true
				GameState.show_message(s["text"])
				break
	if GameState.message_text == "":
		for pk: Dictionary in _packs:
			if not pk["done"] and (pk["rect"] as Rect2).has_point(xz):
				pk["done"] = true
				var list: Array = []
				for e: Array in pk["list"]:
					list.append(_spawn(e[0], e[1]))
				foes[pk["name"]] = list
	_tick_striker(p)
	_tick_pit(ember, p)
	_tick_flues(ember, p)
	_tick_boss(p)
