class_name Dungeon
extends Node3D
## Shared toolkit for dungeon interiors: chambers, doors, torches, pillars and architectural dressing.
## Chambers run along -Z. Call begin_section(y) to build the following rooms at a different floor height.

const H := 6.0

var mood := "dungeon"
var banner_color := Color(0.72, 0.10, 0.10)
var kill_y := -30.0            # falling below this returns Ember to `checkpoint`
var checkpoint := Vector3.ZERO
var _stone: ShaderMaterial
var _stone_dark: ShaderMaterial
var _trim: ShaderMaterial
var _gold: ShaderMaterial
var _flame_mat: ShaderMaterial
var surfaces := 0              # set before setup(): which stone of shaders/dungeon_stone.gdshader this dungeon is built of (0: the shared masonry)
var _ball: SphereMesh
var _rng := RandomNumberGenerator.new()
var _root: Node3D
var _zones: Array = []     # [Rect2 in xz, checkpoint] - standing in one makes it the place she returns to

# ---- what stays done (see "progress that is kept" below)
var dungeon_id := ""       # set first thing in _init(): names this dungeon's record, GameState.flags["dng_<id>"]
var boss_flag := ""        # the GameState flag that says this dungeon's boss is beaten
var _locks: Array = []     # {id, door, inter, boss} - every locked door that was given an id
var _kept: Array = []      # {id, chest, boss} - every chest that was given an id
var _key_ids: Array[String] = []    # everything that hands over a small key (chests and otherwise)
var _boss_key_id := ""
var _boss_lock_id := ""
var _restored := false
var _no_pots: Array = []            # places where dress() must not stand a pot: something else is there already
var _fight_pots: Array = []         # {id, spots, pots, root, state, was} - see fight_pots()


## stone / dark / trim are the three masonry colours of this dungeon.
func setup(seed_: int, stone: Color, dark: Color, trim: Color, moss: Color = Color(0.24, 0.36, 0.16)) -> void:
	_rng.seed = seed_
	_root = self
	_stone = stone_mat(stone, 0, moss)
	_trim = stone_mat(trim, 2, moss)
	_stone_dark = stone_mat(dark, 1, moss)
	_gold = Mats.toon(Color(1.0, 0.72, 0.2), {"spec": 0.8, "emission": Color(0.3, 0.15, 0.0), "outline": 0.012})
	_flame_mat = Mats.flame(Color(1.0, 0.25, 0.03), Color(1.0, 0.85, 0.3), 2.2, 0.0)
	_ball = SphereMesh.new()
	_ball.radius = 1.0
	_ball.height = 2.0
	_ball.radial_segments = 16
	_ball.rings = 8


## This dungeon's stone: part 0 the floors (and pillars and blocks), 1 the walls, 2 trim.
func stone_mat(c: Color, part: int, moss: Color = Color(0.24, 0.36, 0.16), moss_amount: float = -1.0) -> ShaderMaterial:
	var amount: float = moss_amount if moss_amount >= 0.0 else [0.0, 0.5, 0.4][part]
	if surfaces <= 0:
		var opts: Dictionary = {"outline": 0.012 if part == 2 else 0.0, "shade_soft": 0.06, "grain": [0.15, 0.16, 0.16][part], "grain_scale": [1.4, 1.4, 2.2][part], "moss": moss}
		if part != 2:
			opts["tile_size"] = 2.0 if part == 0 else 1.6
			opts["rim"] = 0.0
		if amount > 0.0:
			opts["moss_amount"] = amount
		return Mats.toon(c, opts)
	var m := ShaderMaterial.new()
	m.shader = _stone_shader(surfaces)
	m.set_shader_parameter("albedo", c)
	m.set_shader_parameter("part", part)
	m.set_shader_parameter("moss", moss)
	m.set_shader_parameter("moss_amount", amount)
	m.set_shader_parameter("detail", 0.0 if Settings.graphics == 0 else 1.0)
	if part == 2:
		var o := ShaderMaterial.new()
		o.shader = load("res://shaders/outline.gdshader")
		o.set_shader_parameter("width", 0.012)
		o.set_shader_parameter("color", Color(0.13, 0.04, 0.03))
		m.next_pass = o
	return m


static var _stone_shaders: Dictionary = {}


static func _stone_shader(style: int) -> Shader:
	if not _stone_shaders.has(style):
		var s := Shader.new()
		s.code = (load("res://shaders/dungeon_stone.gdshader") as Shader).code.replace("//STYLE", "#define STYLE %d" % style)
		_stone_shaders[style] = s
	return _stone_shaders[style]


## A chamber of any shape and place. x0..x1 west to east, z_south > z_north.
## gaps: {"n": [x, ...], "s": [x, ...], "e": [z, ...], "w": [z, ...]} - a 4 m doorway centred on each.
## open: sides with no wall at all (for corridors).
func chamber(x0: float, x1: float, z_south: float, z_north: float, gaps: Dictionary = {}, open: Array = [], floored: bool = true) -> void:
	if floored:
		_block(Vector3(x1 - x0, 1.0, z_south - z_north), Vector3((x0 + x1) * 0.5, -0.5, (z_south + z_north) * 0.5), _stone)
	for side: String in ["n", "s", "e", "w"]:
		if open.has(side):
			continue
		var along_x: bool = side == "n" or side == "s"
		var fixed: float = {"n": z_north - 0.5, "s": z_south + 0.5, "e": x1 + 0.5, "w": x0 - 0.5}[side]
		var a: float = (x0 - 1.0) if along_x else z_north - 1.0
		var b: float = (x1 + 1.0) if along_x else z_south + 1.0
		var cuts: Array = gaps.get(side, []).duplicate()
		cuts.sort()
		var start: float = a
		for g: float in cuts:
			_wall(start, g - 2.0, fixed, along_x, 0.0, H)
			_wall(g - 2.0, g + 2.0, fixed, along_x, 3.6, H)
			var trim_pos := Vector3(g, 3.6, fixed) if along_x else Vector3(fixed, 3.6, g)
			_block(Vector3(4.4, 0.3, 1.2) if along_x else Vector3(1.2, 0.3, 4.4), trim_pos, _gold, false)
			start = g + 2.0
		_wall(start, b, fixed, along_x, 0.0, H)


func _wall(a: float, b: float, fixed: float, along_x: bool, y0: float, y1: float) -> void:
	if b - a < 0.05:
		return
	var mid: float = (a + b) * 0.5
	var size := Vector3(b - a, y1 - y0, 1.0) if along_x else Vector3(1.0, y1 - y0, b - a)
	_block(size, Vector3(mid, (y0 + y1) * 0.5, fixed) if along_x else Vector3(fixed, (y0 + y1) * 0.5, mid), _stone_dark)


## A sliding door in a doorway at `pos` (floor level). along_x = the wall it sits in runs east-west.
func door_at(pos: Vector3, along_x: bool, closed: bool) -> StaticBody3D:
	var d: StaticBody3D = _block(Vector3(4.0, 3.6, 0.6) if along_x else Vector3(0.6, 3.6, 4.0), pos + Vector3(0, 1.8 if closed else -2.2, 0), Mats.toon(Color(0.20, 0.12, 0.13), {"outline": 0.0}))
	var band := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(4.02, 0.25, 0.66) if along_x else Vector3(0.66, 0.25, 4.02)
	band.mesh = bm
	band.material_override = _gold
	band.position.y = 0.6
	d.add_child(band)
	d.set_meta("base_y", pos.y)
	return d


## A door that needs a small key (or, with boss = true, the boss key).
## With an `id` the lock is remembered: once opened it stays open on every later visit.
func locked_door(pos: Vector3, along_x: bool, boss: bool = false, id: String = "") -> StaticBody3D:
	var d := door_at(pos, along_x, true)
	# crossed chains and a padlock, on both faces (scripts/world/door_lock.gd): no other door in the game has them
	var chains := DoorLock.new(boss)
	chains.position = pos
	chains.rotation.y = 0.0 if along_x else PI * 0.5
	_root.add_child(chains)
	d.set_meta("lock", chains)
	chains.undone.connect(func() -> void: _move_door(d, true))
	var it := Interactable.new("Open the great door" if boss else "Unlock the door", 3.4, Callable())
	it.position = Vector3(0, -0.4, 0)
	d.add_child(it)
	it.action = func() -> void:
		if not it.enabled:
			return          # already open: it takes no second key
		if boss and not GameState.boss_key:
			chains.rattle()
			GameState.show_message("It won't open.")
		elif not boss and GameState.keys <= 0:
			chains.rattle()
			GameState.show_message("It won't open.")
		else:
			if boss:
				GameState.boss_key = false
			else:
				GameState.keys -= 1
			GameState.changed.emit()
			it.enabled = false
			var who: Node3D = get_tree().get_first_node_in_group("player")
			chains.undo(who.global_position if who else d.global_position)
			mark(id)
	if id != "":
		var entry := {"id": id, "door": d, "inter": it, "boss": boss}
		_locks.append(entry)
		if boss:
			_boss_lock_id = id
		if _restored:
			_restore_lock(entry)
	return d


## The chains on a locked door, or null on a door that has none (any more).
func chains_on(d: StaticBody3D) -> DoorLock:
	var c: Variant = d.get_meta("lock") if d.has_meta("lock") else null
	return c as DoorLock if is_instance_valid(c) and (c as DoorLock).locked else null


## A chest holding a small key (or the boss key). Returns it so it can be hidden until earned.
## With an `id` the chest is remembered: once emptied it stays open and empty, and its key is counted.
func key_chest(pos: Vector3, yaw: float, boss: bool = false, id: String = "") -> Chest:
	var c := Chest.new("", "You found the BOSS KEY!" if boss else "You found a SMALL KEY!")
	c.position = pos
	c.rotation.y = yaw
	_root.add_child(c)
	c.opened.connect(func() -> void:
		if boss:
			GameState.boss_key = true
		else:
			GameState.keys += 1
		GameState.changed.emit())
	if id != "":
		if boss:
			_boss_key_id = id
		else:
			key_source(id)
		keep_chest(c, id, boss)
	return c


func pots(spots: Array) -> void:
	for p: Vector3 in spots:
		_make_pot(p, _root)


## Pots with a heart in them for certain, where there is no fight to shut her in but she may well come in hurt.
func heart_pots(spots: Array) -> void:
	for p: Vector3 in spots:
		_make_pot(p, _root, true)


## One pot (a dungeon may paint its own).
func _make_pot(at: Vector3, parent: Node3D, heart: bool = false) -> Pot:
	var pot := Pot.new(heart)
	pot.position = at
	parent.add_child(pot)
	return pot


## The pots of a room whose doors shut on a fight. Each has a red heart glazed on it, and a heart in it, always;
## and they are whole again when the fight has to be begun again. `state` says how it stands: 0 not begun,
## 1 fighting, 2 (or more) won. Stand them against the walls, out of the way of whatever charges about in there.
func fight_pots(id: String, spots: Array, state: Callable) -> void:
	var list: Array = []
	for p: Vector3 in spots:
		list.append(_make_pot(p, _root, true))
	_fight_pots.append({"id": id, "spots": spots, "pots": list, "root": _root, "state": state, "was": 0,
		"clay": (list[0] as Node).get_child(0).get("material_override")})


## Every fight that is not won yet has its pots back. (Called as she rises from a fall: see respawn_point().)
func refill_fights() -> void:
	for f: Dictionary in _fight_pots:
		if int((f["state"] as Callable).call()) < 2:
			_refill(f)


func _refill(f: Dictionary) -> void:
	var list: Array = f["pots"]
	for i in list.size():
		if not is_instance_valid(list[i]) or (list[i] as Pot).broken:
			var pot: Pot = _make_pot(f["spots"][i], f["root"] as Node3D, true)
			(pot.get_child(0) as MeshInstance3D).material_override = f["clay"]
			list[i] = pot


func _tick_fight_pots() -> void:
	for f: Dictionary in _fight_pots:
		var now: int = (f["state"] as Callable).call()
		if now == 0 and int(f["was"]) == 1:
			_refill(f)
		f["was"] = now


## A phoenix statue that carries Ember to another spot in the dungeon (a shortcut, like a warp).
func warp_statue(pos: Vector3, yaw: float, prompt: String, to: Vector3) -> Interactable:
	var s := StaticBody3D.new()
	s.position = pos
	s.rotation.y = yaw
	_root.add_child(s)
	_part(s, MeshKit.column([[0.0, 0.6, 0.6], [0.3, 0.45, 0.45], [0.9, 0.35, 0.35]], 10), _trim, Vector3.ZERO)
	var bird := PhoenixModel.new()
	bird.position.y = 0.9
	bird.scale = Vector3.ONE * 1.2
	s.add_child(bird)
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.6
	cyl.height = 1.6
	cs.shape = cyl
	cs.position.y = 0.8
	s.add_child(cs)
	var it := Interactable.new(prompt, 2.6, func() -> void:
		var who: Node3D = get_tree().get_first_node_in_group("player")
		if who:
			who.global_position = to
			(who as CharacterBody3D).velocity = Vector3.ZERO
			Sfx.play("flame", -6.0, 1.4))
	it.position = Vector3(0, 1.0, 0.6)
	s.add_child(it)
	return it


func zone(x0: float, x1: float, z_south: float, z_north: float, at: Vector3) -> void:
	_zones.append([Rect2(x0, z_north, x1 - x0, z_south - z_north), at])


## Iron bars. They stop Ember and her enemies - but not ash, and not fire.
func _grate(pos: Vector3, size: Vector3) -> void:
	var g := StaticBody3D.new()
	g.position = pos
	g.collision_layer = 4      # layer 3: solid to bodies, ignored by Ember in ash form
	g.collision_mask = 0
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	g.add_child(cs)
	var iron := Mats.toon(Color(0.16, 0.14, 0.15), {"outline": 0.008, "spec": 0.6})
	var along_x: bool = size.x >= size.z
	var span: float = size.x if along_x else size.z
	var bars: int = int(span / 0.28)
	for i in bars + 1:
		var o: float = -span * 0.5 + span * i / bars
		_part(g, MeshKit.column([[-size.y * 0.5, 0.035, 0.035], [size.y * 0.5, 0.035, 0.035]], 6), iron, Vector3(o, 0, 0) if along_x else Vector3(0, 0, o))
	for y: float in [-size.y * 0.5 + 0.15, 0.0, size.y * 0.5 - 0.15]:
		var a := Vector3(-span * 0.5, y, 0) if along_x else Vector3(0, y, -span * 0.5)
		_part(g, MeshKit.tube(PackedVector3Array([a, -a + Vector3(0, 2.0 * y, 0)]), [0.05, 0.05], 6, Vector3.UP), iron, Vector3.ZERO)
	_root.add_child(g)


## What she is doing in the pictures of each dungeon (see shaders/mural.gdshader).
const MURAL_THING := {"sanctum": 1, "shrine": 2, "forge": 3, "heartwood": 4, "keep": 5, "aerie": 6, "understair": 7}

## A painted wall panel: the same red-haired girl, in another age. `shadow` adds the tall grey figure.
## The panel faces +Z before `yaw` is applied. `thing`: what she holds, if not what this dungeon's pictures show.
func mural(pos: Vector3, yaw: float, text: String, robe: Color, shadow: bool = false, thing: int = -1) -> void:
	var m := Node3D.new()
	m.position = pos
	m.rotation.y = yaw
	_root.add_child(m)
	_part(m, MeshKit.round_box(Vector3(2.96, 2.66, 0.14), 0.05), Mats.toon(Color(0.56, 0.50, 0.43), {"outline": 0.012, "grain": 0.4, "grain_scale": 4.0}), Vector3(0, 0, -0.02))
	var paint := ShaderMaterial.new()
	paint.shader = load("res://shaders/mural.gdshader")
	paint.set_shader_parameter("robe", robe)
	paint.set_shader_parameter("grey", shadow)
	paint.set_shader_parameter("thing", thing if thing >= 0 else int(MURAL_THING.get(dungeon_id, 0)))
	paint.set_shader_parameter("seed_", fposmod(pos.x * 1.3 + pos.z * 0.7, 40.0))
	var face := QuadMesh.new()
	face.size = Vector2(2.8, 2.5)
	_part(m, face, paint, Vector3(0, 0, 0.062)).set_meta("nobake", true)
	for sy: float in [-1.0, 1.0]:
		_part(m, MeshKit.round_box(Vector3(3.1, 0.13, 0.2), 0.04), _gold, Vector3(0, sy * 1.34, 0))
	var it := Interactable.new("Look at the mural", 2.6, func() -> void: GameState.show_message(text))
	it.position = Vector3(0, -0.3, 1.2)
	m.add_child(it)


## Everything built after this sits on a floor at height y.
func begin_section(y: float) -> void:
	_root = Node3D.new()
	_root.position.y = y
	add_child(_root)


func _ready() -> void:
	if dungeon_id != "":
		GameState.dungeon = dungeon_id
	for entry: Dictionary in _locks:
		_restore_lock(entry)
	for entry: Dictionary in _kept:
		_restore_chest(entry)
	_restored = true
	_restore()
	_count_keys()
	_watch_chests(self)
	DungeonFoes.warm(_foe_kinds(), self)
	GameState.changed.emit()


## The kinds of foe that wait in this dungeon's rooms and are only made as she comes near them (DungeonFoes.warm).
func _foe_kinds() -> Array:
	return []


# ------------------------------------------------------------------ progress that is kept
#
# Whatever she has achieved for good in a dungeon is written down as an id in a per-dungeon record,
# GameState.flags["dng_<dungeon_id>"], which is saved with the game. mark(id) writes one down (and saves);
# done(id) asks. Locked doors, key chests and other chests that are given an id restore themselves when
# the dungeon is entered; everything else a dungeon wants put back it puts back in its own _restore().
# Small keys in hand are never stored: they are counted afresh on every visit as the keys taken less the
# locks opened, so a key can never be held without a lock for it, nor a lock left without its key.

## True once `id` has been marked in this dungeon, on this visit or any earlier one.
func done(id: String) -> bool:
	var rec: Variant = GameState.flags.get("dng_" + dungeon_id)
	return rec is Dictionary and bool((rec as Dictionary).get(id, false))


## Writes `id` down as achieved for good, and saves the game (a milestone).
func mark(id: String) -> void:
	if id == "" or dungeon_id == "" or done(id):
		return
	var rec: Variant = GameState.flags.get("dng_" + dungeon_id)
	if not rec is Dictionary:
		rec = {}
		GameState.flags["dng_" + dungeon_id] = rec
	(rec as Dictionary)[id] = true
	save_progress()


## Saves the game from inside the dungeon. Loading that save puts her at this dungeon's entrance.
func save_progress() -> void:
	if dungeon_id == "" or not is_inside_tree():
		return
	GameState.dungeon = dungeon_id
	GameState.save_game()


## Forgets everything kept about a dungeon (a new game does this for all of them; tests use it).
static func forget(id: String) -> void:
	GameState.flags.erase("dng_" + id)


## Put back what is specific to this dungeon. Called from _ready(), after locks and chests are restored.
func _restore() -> void:
	pass


## Names something other than a key chest that hands over a small key (it must mark(id) when it does).
func key_source(id: String) -> void:
	if not _key_ids.has(id):
		_key_ids.append(id)


## Hands over a small key from a source named with key_source().
func give_key(id: String) -> void:
	GameState.keys += 1
	GameState.changed.emit()
	mark(id)


## Remembers a chest: opening it marks `id`, and a chest whose id is marked stands open and empty.
func keep_chest(c: Chest, id: String, boss: bool = false) -> void:
	var entry := {"id": id, "chest": c, "boss": boss}
	_kept.append(entry)
	c.opened.connect(func() -> void: mark(id))
	if _restored:
		_restore_chest(entry)


func _boss_beaten() -> bool:
	return boss_flag != "" and GameState.flag(boss_flag)


func _restore_lock(entry: Dictionary) -> void:
	# once the boss is beaten the great door stands open, whatever else is known
	if done(str(entry["id"])) or (bool(entry["boss"]) and _boss_beaten()):
		_set_door(entry["door"] as StaticBody3D, true)
		(entry["inter"] as Interactable).enabled = false
		var chains: DoorLock = chains_on(entry["door"] as StaticBody3D)
		if chains != null:
			chains.vanish()


func _restore_chest(entry: Dictionary) -> void:
	# ...and the key to it is spent: its chest is empty
	if done(str(entry["id"])) or (bool(entry["boss"]) and _boss_beaten()):
		(entry["chest"] as Chest).set_opened()


## Small keys in hand = keys taken - locks opened. The boss key is held from its chest to its door.
func _count_keys() -> void:
	var held := 0
	for k in _key_ids:
		if done(k):
			held += 1
	for entry: Dictionary in _locks:
		if not bool(entry["boss"]) and done(str(entry["id"])):
			held -= 1
	GameState.keys = maxi(held, 0)
	GameState.boss_key = _boss_key_id != "" and done(_boss_key_id) and not done(_boss_lock_id) and not _boss_beaten()


## How many small keys are still to be had here, and how many locks are still shut (they must match
## once the keys in hand are counted in: tests check this).
func keys_left() -> int:
	var n := 0
	for k in _key_ids:
		if not done(k):
			n += 1
	return n


func locks_left() -> int:
	var n := 0
	for entry: Dictionary in _locks:
		if not bool(entry["boss"]) and not done(str(entry["id"])):
			n += 1
	return n


## Every chest opened in here is a milestone: the game is saved after it has paid out.
func _watch_chests(n: Node) -> void:
	for c in n.get_children():
		if c is Chest:
			if not (c as Chest).opened.is_connected(save_progress):
				(c as Chest).opened.connect(save_progress)
		else:
			_watch_chests(c)


## Puts a door where it belongs at once, without sound or slide.
func _set_door(d: StaticBody3D, open: bool) -> void:
	d.position.y = float(d.get_meta("base_y", 0.0)) + (-2.2 if open else 1.8)


## A fire target that was lit on an earlier visit burns again, silently.
## A fight that will not go her way. When she has fallen twice in it, or a minute and a half goes by in which nothing changes
## (`key`: whatever a blow that counts would change), Flick says the one thing he has noticed: what is to be seen, never
## what to do. Once for each `part` of a fight. Call it every frame while the fight is on.
const NUDGE_FALLS := 2
const NUDGE_DRY := 90.0
var _nudge_falls := 0
var _nudge_down := false
var _nudge_dry := 0.0
var _nudge_part := -1
var _nudge_key: Variant = null
var _nudged := {}

func nudge(ember: EmberPlayer, delta: float, part: int, key: Variant, seen: String) -> void:
	if ember.dying != _nudge_down:
		_nudge_down = ember.dying
		if _nudge_down:
			_nudge_falls += 1
	if ember.dying or GameState.message_text != "":
		return
	if part != _nudge_part or key != _nudge_key:
		_nudge_part = part
		_nudge_key = key
		_nudge_dry = 0.0
	_nudge_dry += delta
	if _nudged.has(part) or _nudge_dry < (6.0 if _nudge_falls >= NUDGE_FALLS else NUDGE_DRY):
		return
	_nudged[part] = true
	_nudge_falls = 0
	GameState.show_message(seen)


func _relight(t: FireTarget) -> void:
	t.lit = true
	t._flames.visible = true
	t._light.light_energy = 3.0


func _process(_delta: float) -> void:
	_tick_fight_pots()
	var ember: Node3D = get_tree().get_first_node_in_group("player")
	if ember and (ember as CharacterBody3D).is_on_floor():
		for zn: Array in _zones:
			if (zn[0] as Rect2).has_point(Vector2(ember.global_position.x, ember.global_position.z)):
				checkpoint = zn[1]
	if ember and ember.global_position.y < kill_y:
		ember.global_position = checkpoint
		(ember as CharacterBody3D).velocity = Vector3.ZERO
		if ember.has_method("fall_hurt"):
			ember.fall_hurt()


# ------------------------------------------------------------------ construction

func _block(size: Vector3, pos: Vector3, mat: Material, collide: bool = true) -> Node3D:
	var mi := MeshInstance3D.new()
	if maxf(size.x, maxf(size.y, size.z)) <= 6.0:
		# (a thing as thin as a film of water keeps its face flat: roughened, it dips through what it lies on)
		var thin: float = minf(size.x, minf(size.y, size.z))
		mi.mesh = MeshKit.round_box(size, 0.07, 0.03 if thin > 0.07 else 0.0, int(size.x * 11.0 + size.z * 5.0 + pos.z))
	else:
		var bm := BoxMesh.new()
		bm.size = size
		mi.mesh = bm
	mi.material_override = mat
	if not collide:
		mi.position = pos
		_root.add_child(mi)
		return mi
	var body := StaticBody3D.new()
	body.position = pos
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	body.add_child(cs)
	body.add_child(mi)
	_root.add_child(body)
	return body


## Something for the camera alone to feel: for posts and shelves on a wall that are only looks. Backed up into one, it would
## show nothing but the inside of its dark edge.
func eye_box(size: Vector3, at: Vector3, yaw: float = 0.0) -> void:
	var eye := StaticBody3D.new()
	eye.collision_layer = FollowCamera.ONLY_CAMERA
	eye.collision_mask = 0
	eye.position = at
	eye.rotation.y = yaw
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	eye.add_child(cs)
	_root.add_child(eye)


## The stone for a wall set across a corner. `way`: the product of the corner's two sides (+1 where the wall runs along x = -z):
## there the moss pattern, which is laid along x + z, would be drawn out into long streaks.
func across(mat: ShaderMaterial, way: float) -> ShaderMaterial:
	if way < 0.0:
		return mat
	if not mat.has_meta("turned"):
		var t := mat.duplicate() as ShaderMaterial
		t.set_shader_parameter("moss_turn", 1.0)
		mat.set_meta("turned", t)
	return mat.get_meta("turned")


## A chamber from z_front (toward the entrance) to z_back. Gaps are 4 m doorways.
func _room(z_front: float, z_back: float, width: float, gap_front: bool, gap_back: bool, corridor: bool = false, floored: bool = true) -> void:
	var length: float = z_front - z_back
	var zc: float = (z_front + z_back) * 0.5
	if floored:
		_block(Vector3(width, 1.0, length), Vector3(0, -0.5, zc), _stone_dark if corridor else _stone)
	for sx: float in [-1.0, 1.0]:
		_block(Vector3(1.0, H, length), Vector3(sx * (width * 0.5 + 0.5), H * 0.5, zc), _stone_dark)
	if corridor:
		return
	for end: Array in [[z_front + 0.5, gap_front], [z_back - 0.5, gap_back]]:
		var z: float = end[0]
		if end[1]:
			var seg: float = (width - 4.0) * 0.5
			for sx: float in [-1.0, 1.0]:
				_block(Vector3(seg + 1.0, H, 1.0), Vector3(sx * (2.0 + (seg + 1.0) * 0.5), H * 0.5, z), _stone_dark)
			_block(Vector3(4.0, H - 3.6, 1.0), Vector3(0, 3.6 + (H - 3.6) * 0.5, z), _stone_dark)
			_block(Vector3(4.4, 0.3, 1.2), Vector3(0, 3.6, z), _gold, false)
		else:
			_block(Vector3(width + 2.0, H, 1.0), Vector3(0, H * 0.5, z), _stone_dark)


func _door(z: float, closed: bool) -> StaticBody3D:
	var d: StaticBody3D = _block(Vector3(4.0, 3.6, 0.6), Vector3(0, 1.8 if closed else -2.2, z), Mats.toon(Color(0.20, 0.12, 0.13), {"outline": 0.0}))
	var band := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(4.02, 0.25, 0.66)
	band.mesh = bm
	band.material_override = _gold
	band.position.y = 0.6
	d.add_child(band)
	return d


func _move_door(d: StaticBody3D, open: bool) -> void:
	var base: float = d.get_meta("base_y", 0.0)
	Sfx.play("stone", -6.0)
	create_tween().tween_property(d, "position:y", base + (-2.2 if open else 1.8), 0.9).set_trans(Tween.TRANS_SINE)


func _flames(parent: Node3D, scale_by: float) -> Node3D:
	var n := Node3D.new()
	for k in 4:
		var tip := Vector3(_rng.randf_range(-0.15, 0.15), 0.9 + _rng.randf() * 0.5, _rng.randf_range(-0.15, 0.15))
		var f := MeshInstance3D.new()
		f.mesh = MeshKit.tube(MeshKit.bezier(Vector3.ZERO, Vector3(0.15, 0.3, 0), Vector3(-0.1, 0.6, 0.05), tip, 7), MeshKit.taper(8, Vector2(0.2, 0.2), Vector2(0.24, 0.24), 0.25), 8)
		f.material_override = _flame_mat
		f.rotation.y = k * 1.6
		f.position = Vector3(cos(k * 1.6), 0, sin(k * 1.6)) * 0.09        # (one inside another, their skins would fight)
		f.scale = Vector3.ONE * (1.0 - 0.09 * k)
		n.add_child(f)
	n.scale = Vector3.ONE * scale_by
	parent.add_child(n)
	return n


func _torch(pos: Vector3) -> void:
	var t := Node3D.new()
	t.position = pos
	_root.add_child(t)
	var cup := MeshInstance3D.new()
	cup.mesh = MeshKit.column([[-0.25, 0.05, 0.05], [0.0, 0.16, 0.16], [0.08, 0.20, 0.20]], 8)
	cup.material_override = _gold
	t.add_child(cup)
	_flames(t, 0.45).position.y = 0.05
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.6, 0.3)
	light.light_energy = 3.2
	light.omni_range = 12.0
	light.position.y = 0.5
	light.add_to_group("flicker")
	t.add_child(light)


func _pillar(pos: Vector3) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	var mi := MeshInstance3D.new()
	mi.mesh = MeshKit.column([[0.0, 0.62, 0.62], [0.35, 0.50, 0.50], [H - 0.5, 0.44, 0.44], [H, 0.62, 0.62]], 10)
	mi.material_override = _stone
	body.add_child(mi)
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.5
	cyl.height = H
	cs.shape = cyl
	cs.position.y = H * 0.5
	body.add_child(cs)
	_root.add_child(body)


func _part(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3, scl: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.scale = scl
	parent.add_child(mi)
	return mi


# ------------------------------------------------------------------ architecture and dressing

## Gives chambers their architecture: vault ribs on buttresses, base course and cornice, banners,
## pots and rubble. rooms: [z_front, z_back, width] each. doors: z of every doorway wall.
func dress(rooms: Array, doors: Array) -> void:
	var roof := Mats.toon(Color(0.10, 0.08, 0.11), {"outline": 0.0, "rim": 0.0})
	var cloth := Mats.toon(banner_color, {"color2": banner_color.darkened(0.45), "gradient": 1.0, "outline": 0.01, "grain": 0.25, "grain_scale": 6.0})
	var rubble: Array[ArrayMesh] = [MeshKit.blob(5, 0.25, 1.4, 0.5), MeshKit.blob(6, 0.25, 1.4, 0.5)]

	for r: Array in rooms:
		var keep_root: Node3D = _root
		var holder := Node3D.new()
		holder.position.x = float(r[3]) if r.size() > 3 else 0.0
		keep_root.add_child(holder)
		_root = holder
		var zf: float = r[0]
		var zb: float = r[1]
		var w: float = r[2]
		var length: float = zf - zb
		var zc: float = (zf + zb) * 0.5
		var half: float = w * 0.5
		# dark vault overhead, carried on stone ribs that spring from wall buttresses
		_block(Vector3(w + 2.0, 0.4, length + 2.0), Vector3(0, H + 2.7, zc), roof, false)
		var bays: int = int(round(length / 4.0))
		for i in bays + 1:
			var z: float = zf - length * i / bays
			var inset: float = 0.45 if (i == 0 or i == bays) else 0.0
			z += inset if i == bays else -inset
			var rib := PackedVector3Array()
			for k in 13:
				var a: float = PI * k / 12.0
				rib.append(Vector3(-cos(a) * half, H - 0.6 + sin(a) * 3.0, z))
			_part(_root, MeshKit.tube(rib, [0.30, 0.28, 0.27, 0.26, 0.25, 0.25, 0.25, 0.25, 0.25, 0.26, 0.27, 0.28, 0.30], 8, Vector3.BACK), _trim, Vector3.ZERO)
			for sx: float in [-1.0, 1.0]:
				var x: float = sx * (half - 0.18)
				_block(Vector3(0.75, H - 0.6, 0.95), Vector3(x, (H - 0.6) * 0.5, z), _trim)
				_block(Vector3(1.0, 0.45, 1.2), Vector3(x, 0.22, z), _trim, false)
				_block(Vector3(1.0, 0.35, 1.2), Vector3(x, H - 0.7, z), _trim, false)
		# base course and cornice along the side walls
		for sx: float in [-1.0, 1.0]:
			_block(Vector3(0.36, 0.5, length), Vector3(sx * (half - 0.1), 0.25, zc), _trim, false)
			_block(Vector3(0.40, 0.4, length), Vector3(sx * (half - 0.1), H - 1.2, zc), _trim, false)
		# banners hang in the bays between buttresses
		for i in bays:
			var z: float = zf - length * (i + 0.5) / bays
			if i % 2 == 1 and bays > 3:
				continue
			for sx: float in [-1.0, 1.0]:
				var x: float = sx * (half - 0.12)
				var pts := PackedVector3Array([Vector3(x, 4.7, z), Vector3(x - sx * 0.05, 3.6, z), Vector3(x - sx * 0.02, 2.5, z), Vector3(x - sx * 0.06, 1.9, z)])
				_part(_root, MeshKit.tube(pts, [Vector2(0.55, 0.02), Vector2(0.55, 0.02), Vector2(0.50, 0.02), Vector2(0.02, 0.01)], 8, Vector3.BACK), cloth, Vector3.ZERO)
				_part(_root, MeshKit.tube(PackedVector3Array([Vector3(x, 4.72, z - 0.7), Vector3(x, 4.72, z + 0.7)]), [0.045, 0.045], 8), _gold, Vector3.ZERO)
				_part(_root, MeshKit.gem(6, 0.5, 0.9, 0.9, 0.08), _gold, Vector3(x - sx * 0.06, 3.7, z), Vector3(0.05, 0.34, 0.34))
		# pots and rubble gathered in the corners
		for sx: float in [-1.0, 1.0]:
			for sz: float in [1.0, -1.0]:
				var corner := Vector3(sx * (half - 1.3), 0, zc + sz * (length * 0.5 - 1.4))
				# (real pots, every one: a pot that will not break is a lie)
				var stood: Array[Vector3] = []
				for k in _rng.randi_range(2, 4):
					var p: Vector3 = corner + Vector3(_rng.randf_range(-0.7, 0.7), 0, _rng.randf_range(-0.7, 0.7))
					var clear_: bool = _no_pots.all(func(q: Vector3) -> bool: return Vector2(q.x - p.x - holder.position.x, q.z - p.z).length() > 0.7)
					if clear_ and stood.all(func(q: Vector3) -> bool: return q.distance_to(p) > 0.72):
						stood.append(p)
						_make_pot(p, _root)
				for k in 3:
					var p: Vector3 = corner + Vector3(_rng.randf_range(-1.6, 1.6) - sx * 0.8, 0.05, _rng.randf_range(-1.6, 1.6) - sz * 0.8)
					var sc: float = _rng.randf_range(0.12, 0.34)
					_part(_root, rubble[_rng.randi() % 2], _trim, p, Vector3(sc * 1.3, sc * 0.8, sc)).rotation.y = _rng.randf() * TAU

		_root = keep_root

	# every doorway gets a proper arch with jamb columns
	for dz: Variant in doors:
		var z: float = dz.y if dz is Vector2 else float(dz)
		var keep2: Node3D = _root
		var hold2 := Node3D.new()
		hold2.position.x = dz.x if dz is Vector2 else 0.0
		keep2.add_child(hold2)
		_root = hold2
		for side: float in [0.66, -0.66]:
			var az: float = z + side
			for sx: float in [-1.0, 1.0]:
				_part(_root, MeshKit.column([[0.0, 0.34, 0.34], [0.25, 0.26, 0.26], [3.05, 0.24, 0.24], [3.3, 0.33, 0.33]], 10), _trim, Vector3(sx * 2.25, 0, az))
			var arch := PackedVector3Array()
			var radii: Array = []
			for k in 11:
				var a: float = PI * k / 10.0
				arch.append(Vector3(-cos(a) * 2.25, 3.3 + sin(a) * 1.15, az))
				radii.append(0.27)
			_part(_root, MeshKit.tube(arch, radii, 8, Vector3.BACK), _trim, Vector3.ZERO)
			_part(_root, MeshKit.gem(6, 0.5, 0.9, 0.9, 0.08), _gold, Vector3(0, 4.48, az), Vector3(0.5, 0.6, 0.3))
		_root = keep2


func _sigil(pos: Vector3) -> void:
	var ring := MeshInstance3D.new()
	ring.mesh = MeshKit.ring(0.95, 0.95, Vector2(0.09, 0.09), 32)
	ring.material_override = _gold
	ring.position = pos
	ring.rotation.x = PI / 2.0
	_root.add_child(ring)
	_part(_root, MeshKit.gem(6, 0.5, 0.9, 0.9, 0.08), Mats.toon(Color(1.0, 0.5, 0.1), {"emission": Color(2.4, 0.9, 0.1), "outline": 0.0}), pos, Vector3(1.0, 1.0, 0.4))
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.6, 0.25)
	light.light_energy = 3.0
	light.omni_range = 10.0
	light.position = pos + Vector3(0, 0, 1.0)
	_root.add_child(light)
