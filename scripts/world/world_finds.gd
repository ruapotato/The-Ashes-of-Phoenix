class_name WorldFinds
extends Node3D
## The things off the road in Sunreach Field: grottoes under rings of toadstools, murals nobody has looked at
## in an age, stashes on top of rocks you cannot climb, nests, a riddle, a wreck, a pedlar who is never where
## you left him. Each is small and made by hand, and each is recorded (flags["find_<id>"]) so the map can say
## how much of every region has been found.
##
## What each one NEEDS is listed in SITES: nothing, the Phoenix Plume (a glide), the wand (fire), ash form, or
## night. Several are in plain sight long before they can be had.

## [id, region, title, where, how much ground to keep clear of trees and grass, what it needs]
const SITES: Array = [
	["sisters", "crossways", "The Four Sisters", Vector2(84, 92), 9.0, ""],
	["camp", "crossways", "The Wayfarer's Fire", Vector2(-48, 148), 7.0, ""],
	["pedlar", "crossways", "Pell the Pedlar", Vector2(60, -14), 0.0, ""],
	["grotto_ring", "crossways", "The Toadstool Ring", Vector2(-84, -62), 6.0, ""],
	["lone_tree", "westmarch", "Lone Tree Hill", Vector2(-150, -120), 14.0, ""],
	["wayshrine", "westmarch", "The Traveller's Shrine", Vector2(-312, -14), 0.0, ""],
	["gorge_nest", "westmarch", "The Rim Nest", Vector2(-469, -150), 6.0, ""],
	["barrow", "kitedowns", "The Empty Barrow", Vector2(-345, 120), 10.0, "ashform"],
	["needle", "kitedowns", "The Needle", Vector2(-264, 210), 0.0, "phoenix_plume"],
	["kite_wreck", "kitedowns", "The Kite That Came Down", Vector2(-178, 262), 7.0, ""],
	["chapel", "keepmoor", "The Gate Chapel", Vector2(-222, -326), 11.0, ""],
	["grotto_moor", "keepmoor", "The Cold Hearths", Vector2(-372, -322), 6.0, "wand"],
	["finger", "keepmoor", "The Rimstone Finger", Vector2(-368, -214), 5.0, "phoenix_plume"],
	["moon", "cinder", "The Moon-Stones", Vector2(120, -240), 0.0, "night"],
	["tor", "cinder", "Cinder Tor", Vector2(-60, -236), 10.0, "wand"],
	["vent", "cinder", "The Breathing Stone", Vector2(64, -316), 7.0, "ashform"],
	["scar_cave", "vale", "The Painted Hollow", Vector2(294, -290), 8.0, ""],
	["chimney", "vale", "The Windscar Chimney", Vector2(308, -268), 5.0, "phoenix_plume"],
	["wheel", "vale", "The Drowned Wheel", Vector2(214, -266), 7.0, ""],
	["grotto_roots", "eaves", "Old Mossback's Den", Vector2(322, 196), 6.0, ""],
	["great_nest", "eaves", "The Great Nest", Vector2(364, 204), 10.0, ""],
	["sleepers", "eaves", "The Sleeping Stones", Vector2(326, 424), 10.0, ""],
	["wreck", "fen", "The Ferryman's Other Boat", Vector2(-96, 372), 7.0, ""],
	["stage", "fen", "The Reed Stage", Vector2(150, 464), 7.0, ""],
]

## What the wayfarer has heard: [the find it points at, the rumour].
const RUMOURS: Array = [
	["lone_tree", "\"There's one tree on the hill north of the west road, and nothing else will grow near it. A tinker told me his dog dug between its roots and came away with its nose singed.\""],
	["grotto_ring", "\"Toadstools in a ring, in the copse north-west of the Circle. My gran said never step in one. She didn't say why. I looked: the ground in the middle isn't ground.\""],
	["sisters", "\"The Four Sisters, south-east of the Circle. Stones with faces worn off. They want greeting in the right order, the carters say - the way the sun would do it.\""],
	["wreck", "\"The ferryman had two boats. One's at the dock. Ask yourself where the other went. I'd look west along the shore, in the reeds.\""],
	["chimney", "\"Up on the Windscar there's a stack of rock standing off from the cliff like a tooth. Something shines on top. You'd need to be a bird.\""],
	["vent", "\"There's a stone on the Cinder Slopes that breathes. Hot air, straight up, all day. Cinders go up it like sparks up a flue. Nothing heavier does.\""],
	["barrow", "\"Barrow Down, out west of Kite Hill. There's a door in it with bars, and nobody behind them. Something glints. No lock, either. Whatever goes in there doesn't use the door.\""],
	["great_nest", "\"Deep in the Eaves, east of the Nestwood path, there's a nest you could sleep six in. Empty. The woodcutters won't go near. Say it's still warm.\""],
	["grotto_moor", "\"Out past the Burnt Keep, right under the mountains, there's a hole with two cold hearths at the bottom of it. They've been cold since the keep burned. Funny, that.\""],
	["sleepers", "\"If you follow the shore east into the trees you come to a ring of stones lying down, like they're asleep. One's got a picture on it. I didn't like the picture.\""],
]

var f: Field
var chests: Dictionary = {}          # id -> the reward's node (a Chest, a cache, a marker)
var sites: Dictionary = {}           # id -> Vector3 where she stands to take it
var launch: Dictionary = {}          # id -> Vector3 where a glide to it starts
var pedlar: Villager
var wayfarer: Villager
var mossback: WorldThornback
var hearths: Array[FireTarget] = []
var tor_fire: FireTarget
var _sister_step := 0
var _sister_glow: Array[MeshInstance3D] = []
var _region := ""
var _tick := 0.0
var _rooms: Array[StaticBody3D] = []


# ---------------------------------------------------------------- the record

static func where(id: String) -> Vector2:
	for s: Array in SITES:
		if s[0] == id:
			return s[3]
	return Vector2.ZERO


static func site(id: String) -> Array:
	for s: Array in SITES:
		if s[0] == id:
			return s
	return []


## False where a find stands: nothing is scattered on top of it.
static func clear(x: float, z: float) -> bool:
	for s: Array in SITES:
		var p: Vector2 = s[3]
		var r: float = s[4]
		if r > 0.0 and absf(x - p.x) < r and absf(z - p.y) < r and Vector2(x - p.x, z - p.y).length() < r:
			return false
	return true


static func is_found(id: String) -> bool:
	if id == "needle" or id == "moon":
		return GameState.flag("cache_" + id)
	return GameState.flag("find_" + id)


## region id -> [found, total].
static func tally() -> Dictionary:
	var out: Dictionary = {}
	for s: Array in SITES:
		if not out.has(s[1]):
			out[s[1]] = [0, 0]
		out[s[1]][1] += 1
		if is_found(s[0]):
			out[s[1]][0] += 1
	return out


static func total_found() -> int:
	var n := 0
	for s: Array in SITES:
		if is_found(s[0]):
			n += 1
	return n


## Marks a discovery, once, and says how the region stands.
static func mark(id: String) -> void:
	if is_found(id):
		return
	GameState.flags["find_" + id] = true
	_announce(id)
	GameState.save_game()


static func _announce(id: String) -> void:
	var s: Array = site(id)
	if s.is_empty():
		return
	var t: Array = tally()[s[1]]
	GameState.toast("Found: %s   (%s %d of %d)" % [s[2], FieldLand.region_title(s[1]), t[0], t[1]])
	Sfx.play("item", -12.0, 1.5)


# ---------------------------------------------------------------- building

func _init(field: Field) -> void:
	f = field
	name = "Finds"
	_sisters()
	_camp()
	_pedlar()
	_grotto_ring()
	_lone_tree()
	_gorge_nest()
	_barrow()
	_kite_wreck()
	_chapel()
	_grotto_moor()
	_finger()
	_tor()
	_vent()
	_scar_cave()
	_chimney()
	_wheel()
	_grotto_roots()
	_great_nest()
	_sleepers()
	_wreck()
	_stage()
	_sunken()
	# nothing under the ground is drawn unless she is down there with it
	for room in _rooms:
		WorldProps.cull_beyond(room, 60.0)


func _g(id: String, dx: float = 0.0, dz: float = 0.0) -> Vector3:
	var p: Vector2 = where(id)
	return f.ground(p.x + dx, p.y + dz)


func _give(id: String, shard: bool, stones: int) -> void:
	if is_found(id):
		return
	if stones > 0:
		GameState.add_sunstones(stones)
	mark(id)
	if shard:
		GameState.add_shard()
	GameState.save_game()


## A chest that remembers: it holds a shard and/or sunstones the first time, and stands open after.
func _chest(id: String, at: Vector3, yaw: float, text: String, shard: bool, stones: int, parent: Node3D = null) -> Chest:
	var c := Chest.new("", text)
	c.position = at
	c.rotation.y = yaw
	(parent if parent != null else f).add_child(c)
	if is_found(id):
		c.set_opened()
	c.opened.connect(func() -> void: _give(id, shard, stones))
	chests[id] = c
	sites[id] = at
	return c


## A loose reward in the open: a bright gem on a little cairn, taken by hand.
func _trove(id: String, at: Vector3, prompt: String, text: String, shard: bool, stones: int, parent: Node3D = null) -> Node3D:
	var n := Node3D.new()
	n.position = at
	(parent if parent != null else f).add_child(n)
	sites[id] = at
	chests[id] = n
	if is_found(id):
		return n
	var gem := WorldProps.part(n, MeshKit.gem(6, 0.5, 1.05, 1.05, 0.10), Mats.toon(Color(1.0, 0.55, 0.12), {"emission": Color(2.2, 0.9, 0.1), "spec": 1.0, "rim": 0.9, "outline": 0.008}), Vector3(0, 0.55, 0), Vector3.ONE * 0.3)
	var it := Interactable.new(prompt, 2.3, Callable())
	it.position = Vector3(0, 0.6, 0)
	it.action = func() -> void:
		it.enabled = false
		gem.visible = false
		for chunk: String in text.split("\n---\n"):
			GameState.show_message(chunk)
		_give(id, shard, stones)
	n.add_child(it)
	return n


## Something to read that counts as found once it has been read.
func _mural(id: String, parent: Node3D, pos: Vector3, prompt: String, text: String, stones: int = 0) -> void:
	WorldProps.plaque(parent, pos, prompt, func() -> String:
		_give.call_deferred(id, false, stones)
		return text, 2.8)
	sites[id] = parent.position + parent.basis * pos


# ---------------------------------------------------------------- grottoes

## A hole in the ground with a room under it, the old way. Returns the room (a body at its floor's middle);
## whatever is put in the room is the caller's business.
func _grotto(id: String, ring: String) -> StaticBody3D:
	var top: Vector3 = _g(id)
	var rock := Mats.toon(Color(0.30, 0.27, 0.27), {"color2": Color(0.20, 0.17, 0.19), "gradient": 1.0, "outline": 0.0, "grain": 0.4, "grain_scale": 1.2, "shade_soft": 0.1})
	# the way in: a dark mouth, ringed
	var mouth := WorldProps.body(f, top)
	var dark := StandardMaterial3D.new()
	dark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dark.albedo_color = Color(0.02, 0.015, 0.02)
	WorldProps.part(mouth, MeshKit.column([[0.0, 1.25, 1.25], [0.07, 1.15, 1.15]], 16), dark, Vector3(0, 0.02, 0))
	for k in 9:
		var a: float = TAU * k / 9.0 + 0.2
		if ring == "toadstools":
			var cap := Mats.toon(Color(0.86, 0.20, 0.14), {"color2": Color(0.96, 0.90, 0.80), "gradient": 0.35, "outline": 0.012})
			var s: float = 0.55 + 0.35 * absf(sin(k * 2.3))
			WorldProps.part(mouth, MeshKit.column([[0.0, 0.10, 0.10], [0.5, 0.07, 0.07]], 6), Mats.toon(Color(0.94, 0.90, 0.80), {"outline": 0.01}), Vector3(sin(a) * 1.9, 0, cos(a) * 1.9), Vector3.ONE * s)
			WorldProps.part(mouth, MeshKit.column([[0.42, 0.42, 0.42], [0.56, 0.34, 0.34], [0.70, 0.04, 0.04]], 10), cap, Vector3(sin(a) * 1.9, 0, cos(a) * 1.9), Vector3.ONE * s)
		elif ring == "roots":
			WorldProps.part(mouth, MeshKit.tube(MeshKit.bezier(Vector3(sin(a) * 3.0, -0.2, cos(a) * 3.0), Vector3(sin(a) * 2.4, 0.9, cos(a) * 2.4), Vector3(sin(a + 0.3) * 1.7, 0.7, cos(a + 0.3) * 1.7), Vector3(sin(a + 0.4) * 1.25, -0.1, cos(a + 0.4) * 1.25), 6), [0.22, 0.2, 0.17, 0.14, 0.12, 0.1, 0.08], 6), f._trunk_mat)
		else:
			WorldProps.part(mouth, f._rock_meshes[k % f._rock_meshes.size()], WorldProps.mat("burnt"), Vector3(sin(a) * 1.8, 0.1, cos(a) * 1.8), Vector3(0.45, 0.3 + 0.2 * absf(sin(k * 1.7)), 0.45), Vector3(0, k * 1.3, 0))
	# the room, well under the field
	var floor_at := Vector3(top.x, -30.0, top.z)
	var room := WorldProps.body(f, floor_at)
	room.set_meta("nobake", true)
	_rooms.append(room)
	WorldProps.box(room, Vector3(13.0, 1.0, 13.0), Vector3(0, -0.5, 0), rock, Vector3.ZERO, true, 0.12)
	WorldProps.box(room, Vector3(13.0, 1.0, 13.0), Vector3(0, 5.6, 0), rock, Vector3.ZERO, true, 0.12)
	for k in 4:
		var a2: float = k * PI / 2.0
		WorldProps.box(room, Vector3(13.0, 6.2, 1.0), Vector3(sin(a2) * 6.0, 2.6, cos(a2) * 6.0), rock, Vector3(0, a2, 0), true, 0.18)
	for k in 7:
		var a3: float = k * 0.9 + 0.3
		WorldProps.part(room, f._rock_meshes[k % f._rock_meshes.size()], rock, Vector3(sin(a3) * 5.2, 0.2, cos(a3) * 5.2), Vector3(1.0 + 0.5 * absf(sin(k * 2.0)), 0.8 + absf(cos(k * 1.3)), 1.0), Vector3(0, k * 1.1, 0))
		WorldProps.part(room, MeshKit.column([[0.0, 0.3, 0.3], [-1.2 - 0.6 * absf(sin(k * 3.0)), 0.02, 0.02]], 6), rock, Vector3(sin(a3 * 1.7) * 4.0, 5.1, cos(a3 * 1.7) * 4.0))
	var lamp := OmniLight3D.new()
	lamp.light_color = Color(1.0, 0.78, 0.5)
	lamp.light_energy = 1.3
	lamp.omni_range = 11.0
	lamp.position = Vector3(0, 3.6, 0)
	room.add_child(lamp)
	# the hole she came down by: a ragged patch of daylight in the roof, and the pool of it on the floor
	var day := StandardMaterial3D.new()
	day.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	day.albedo_color = Color(1.0, 0.93, 0.75)
	day.emission_enabled = true
	day.emission = Color(1.0, 0.9, 0.65)
	day.emission_energy_multiplier = 1.6
	var sky_hole := WorldProps.part(room, MeshKit.column([[0.0, 1.15, 0.95], [0.06, 1.05, 0.9]], 9), day, Vector3(0, 5.04, 4.0))
	sky_hole.set_meta("nobake", true)
	var pool := SpotLight3D.new()
	pool.light_color = Color(1.0, 0.92, 0.72)
	pool.light_energy = 5.0
	pool.spot_range = 7.0
	pool.spot_angle = 26.0
	pool.position = Vector3(0, 4.9, 4.0)
	pool.rotation.x = -PI / 2.0
	room.add_child(pool)
	var down := Interactable.new("Drop into the hole", 2.4, Callable())
	down.position = Vector3(0, 0.6, 0)
	down.action = func() -> void: _travel(floor_at + Vector3(0, 0.4, 4.0), PI, "It is not deep. It is dark, and then it is not.")
	mouth.add_child(down)
	var up := Interactable.new("Climb out", 2.2, Callable())
	up.position = Vector3(0, 1.0, 4.9)
	up.action = func() -> void: _travel(top + Vector3(0, 0.4, 2.6), 0.0, "")
	room.add_child(up)
	sites[id + "_mouth"] = top
	return room


func _travel(to: Vector3, yaw: float, text: String) -> void:
	var ember: CharacterBody3D = get_tree().get_first_node_in_group("player") as CharacterBody3D
	if ember == null:
		return
	if ember.has_method("is_mounted") and ember.call("is_mounted"):
		GameState.show_message("Pinch looks down the hole, and then at you, and does not move.")
		return
	Sfx.play("stone", -10.0, 1.3)
	ember.global_position = to
	ember.velocity = Vector3.ZERO
	ember.rotation.y = yaw
	if text != "":
		GameState.toast(text)


func _grotto_ring() -> void:
	var room := _grotto("grotto_ring", "toadstools")
	_chest("grotto_ring", Vector3(0, 0, -3.6), 0.0, "Somebody's savings, from before anybody now living was born: 50 SUNSTONES, and a note gone too soft to read.", false, 50, room)
	for k in 5:
		var pot := Pot.new()
		pot.position = Vector3(-3.9 + k * 0.62, 0, -4.4 + absf(k - 2) * 0.4)
		room.add_child(pot)
	sites["grotto_ring"] = room.position + Vector3(0, 0, -2.6)


## Two hearths that have been cold since the keep burned. Fire wakes them; the grate between lifts.
func _grotto_moor() -> void:
	var room := _grotto("grotto_moor", "burnt")
	var grate := WorldBars.new(4.0, 3.4)
	grate.position = Vector3(0, 0, -2.2)
	grate.collision_layer = 1
	room.add_child(grate)
	for sx: float in [-1.0, 1.0]:
		WorldProps.box(room, Vector3(3.6, 5.0, 0.8), Vector3(sx * 3.8, 2.5, -2.2), WorldProps.mat("burnt"), Vector3.ZERO, true, 0.1)
		var h := FireTarget.new()
		h.position = Vector3(sx * 3.4, 0, -0.6)
		room.add_child(h)
		hearths.append(h)
		h.kindled.connect(func() -> void:
			if hearths[0].lit and hearths[1].lit:
				Sfx.play("stone", -4.0, 0.8)
				GameState.toast("The grate remembers which way is up.")
				var tw := grate.create_tween()
				tw.tween_property(grate, "position:y", 4.6, 1.2)
				tw.tween_callback(grate.queue_free))
	WorldProps.plaque(room, Vector3(0, 1.2, -1.6), "Look through the grate", "Two iron hearths, stone cold, and a grate between them with no lock and no hinge.\n\nScratched on the lintel: LIT TOGETHER OR NOT AT ALL.", 2.0)
	_chest("grotto_moor", Vector3(0, 0, -4.4), 0.0, "A soldier's strongbox, and in it, wrapped in a scrap of the keep's own banner: an EMBER SHARD.", true, 0, room)
	if is_found("grotto_moor"):
		grate.queue_free()
		for h2 in hearths:
			_relight(h2)
	sites["grotto_moor"] = room.position + Vector3(0, 0, -3.3)


## Something very old and very large is asleep on the thing you want.
func _grotto_roots() -> void:
	var room := _grotto("grotto_roots", "roots")
	mossback = WorldThornback.new()
	mossback.position = Vector3(0.6, 0, -1.4)
	mossback.scale = Vector3.ONE * 1.6
	mossback.hp = 6
	room.add_child(mossback)
	var nest := WorldProps.part(room, WorldProps.mesh("big_nest", func() -> Mesh: return MeshKit.ring(1.0, 1.0, Vector2(0.34, 0.26), 16, 6)), WorldProps.mat("nest"), Vector3(0, 0.2, -4.2), Vector3.ONE * 1.5)
	nest.set_meta("nobake", true)
	_trove("grotto_roots", Vector3(0, 0.25, -4.2), "Take what is in the nest", "In a nest of roots and shed thorns, kept warm for longer than the wood has had a name: an EMBER SHARD.\n---\nFlick: \"It was SITTING on it. Like an egg. ...Do they think they're birds? Don't tell it I said that.\"", true, 0, room)
	sites["grotto_roots"] = room.position + Vector3(0, 0, -3.2)


## A fire she lit on an earlier visit is still burning.
func _relight(t: FireTarget) -> void:
	t.lit = true
	t._flames.visible = true
	t._light.light_energy = 3.0


# ---------------------------------------------------------------- the Crossways

## Four worn stones at the four quarters. Greet them as the sun does: east, south, west - and the north one, never.
func _sisters() -> void:
	var c: Vector3 = _g("sisters")
	var names: Array = ["DAWN", "NOON", "DUSK", "MIDNIGHT"]
	var dirs: Array = [Vector2(1, 0), Vector2(0, 1), Vector2(-1, 0), Vector2(0, -1)]      # east, south, west, north
	for k in 4:
		var d: Vector2 = dirs[k]
		var st := WorldProps.standing_stone(f, c.x + d.x * 5.0, c.z + d.y * 5.0, 2.7 + 0.3 * (k % 2), 0.06)
		var glow := WorldProps.part(st, WorldProps.ball(), Mats.toon(Color(1.0, 0.7, 0.2), {"emission": Color(2.4, 1.1, 0.15), "outline": 0.0}), Vector3(0, 2.2, 0), Vector3(0.16, 0.16, 0.16))
		glow.visible = false
		glow.set_meta("nobake", true)
		_sister_glow.append(glow)
		var it := Interactable.new("Lay a hand on the stone", 2.6, Callable())
		it.position = Vector3(0, 1.2, 0)
		it.action = _touch_sister.bind(k, str(names[k]))
		st.add_child(it)
	var slab := WorldProps.body(f, c - Vector3(0, 0.05, 0), 0.4)
	WorldProps.box(slab, Vector3(1.6, 0.3, 1.1), Vector3(0, 0.15, 0), WorldProps.mat("old_stone"), Vector3.ZERO, true, 0.08)
	WorldProps.plaque(slab, Vector3(0, 0.6, 0), "Read the slab", "FOUR SISTERS KEEP THIS GROUND.\nGREET THEM AS THE SUN DOES, AND LEAVE THE LAST ONE SLEEPING.\n\n(Each stone has a single word cut at its foot. The one to the north says MIDNIGHT.)", 2.2)
	sites["sisters"] = c + Vector3(0, 0, 1.6)
	if is_found("sisters"):
		for g in _sister_glow.slice(0, 3):
			g.visible = true


func _touch_sister(k: int, word: String) -> void:
	if is_found("sisters"):
		GameState.show_message("%s. The stone is warm, and stays warm." % word)
		return
	if k == _sister_step and k < 3:
		_sister_glow[k].visible = true
		_sister_step += 1
		Sfx.play("item", -10.0, 0.9 + k * 0.2)
		if _sister_step == 3:
			GameState.show_message("%s. All three stones are humming. The fourth has not noticed, and the slab between them has split along a line nobody cut.\n\nUnder it: an EMBER SHARD." % word)
			_give("sisters", true, 0)
		else:
			GameState.show_message("%s. Something in the stone turns over, like a sleeper who has heard their name." % word)
		return
	_sister_step = 0
	for g in _sister_glow:
		g.visible = false
	Sfx.play("stone", -10.0, 0.7)
	GameState.show_message("%s. The stone is cold. Whatever the others were doing, they have stopped." % word)


## A traveller with a fire, who has heard about every secret in the field and found none of them.
func _camp() -> void:
	var c: Vector3 = _g("camp")
	WorldProps.campfire(f, c.x, c.z)
	var tent := WorldProps.body(f, f.ground(c.x - 3.2, c.z - 1.6), 0.9)
	WorldProps.part(tent, MeshKit.column([[0.0, 1.7, 1.5], [2.0, 0.06, 0.06]], 6), WorldProps.cloth(Color(0.42, 0.52, 0.40)))
	WorldProps.cyl(tent, 1.3, 1.6)
	WorldProps.bench(f, c.x + 1.9, c.z + 1.2, -1.0)
	wayfarer = f.villager(c.x + 1.4, c.z - 1.2, -2.2, {"robe": Color(0.36, 0.44, 0.30), "hair": Color(0.55, 0.50, 0.46), "hat": "hood", "scale": 1.02}, [rumour, rumour, rumour])
	sites["camp"] = c + Vector3(1.4, 0, 0.4)


## The next thing she has not found yet, as hearsay.
func rumour() -> String:
	mark.call_deferred("camp")
	var start: int = int(GameState.flags.get("rumour_at", 0))
	for k in RUMOURS.size():
		var r: Array = RUMOURS[(start + k) % RUMOURS.size()]
		if not is_found(r[0]):
			GameState.flags["rumour_at"] = (start + k + 1) % RUMOURS.size()
			return "Wayfarer Ansel: " + str(r[1])
	return "Wayfarer Ansel: \"You've been everywhere I've heard of, and I've heard of everywhere. Sit down. You tell ME one.\""


## Pell walks the roads with a pack taller than he is. One thing in it is worth having.
func _pedlar() -> void:
	var p: Vector2 = where("pedlar")
	pedlar = f.villager(p.x, p.y, 0.0, {"robe": Color(0.70, 0.46, 0.20), "hair": Color(0.20, 0.16, 0.14), "hat": "straw", "scale": 0.96}, [_pell])
	if not GameState.flag("pell_sold"):
		pedlar.prompt("See what Pell sells")
	var stops: Array = [f.on_road("east", 50.0, 3.0), f.on_road("east", 150.0, -3.0), f.on_road("south", 90.0, 3.0), f.on_road("west", 420.0, -3.0), f.on_road("north", 70.0, 3.0)]
	pedlar.routine = [[0.0, stops[0]], [6.0, stops[1]], [9.0, stops[0]], [11.0, stops[2]], [14.0, stops[3]], [16.5, stops[4]], [19.0, stops[0]]]
	WorldProps.part(pedlar, MeshKit.round_box(Vector3(0.5, 0.7, 0.3), 0.08), WorldProps.cloth(Color(0.44, 0.30, 0.20)), Vector3(0, 1.15, -0.28))
	WorldProps.part(pedlar, MeshKit.column([[0.0, 0.07, 0.07], [0.5, 0.07, 0.07]], 6), WorldProps.cloth(Color(0.62, 0.22, 0.18)), Vector3(0, 1.5, -0.28), Vector3.ONE, Vector3(0, 0, PI / 2.0))


func _pell() -> String:
	mark.call_deferred("pedlar")
	if GameState.flag("pell_sold"):
		return "Pell: \"Nothing left you'd want, miss. Pins, ribbon, a cure for warts that isn't. ...That shard was the best thing I ever carried and I never knew what it was for.\""
	ShopMenu.open_shop(self, {"title": "PELL THE PEDLAR", "greet": "Pell: \"Pell. Pins, ribbon, needful things. And ONE thing that isn't needful at all.\"",
		"wares": [{"id": "shard", "name": "Something warm", "price": 120, "pic": ShopPics.warm_stone, "closes": true, "what": "Wrapped in a cloth, and too warm to hold for long.",
			"sold": func() -> bool: return GameState.flag("pell_sold"),
			"poor": func() -> String: return "Pell: \"Found it in the ash below the pass, still warm. A hundred and twenty sunstones. You've %d. Come back heavier.\"" % GameState.sunstones,
			"buy": func() -> String:
				GameState.flags["pell_sold"] = true
				pedlar.prompt("Talk")
				return "Pell: \"Done! A hundred and twenty, and I'll throw in the cloth it's wrapped in.\"\n\nHe counts the stones twice, and hands the thing over as if it were hot. It is.",
			"then": GameState.add_shard}]})
	return ""


# ---------------------------------------------------------------- Gorge March

func _lone_tree() -> void:
	var p: Vector2 = where("lone_tree")
	f.tree(p.x, p.y, 3.2, 3)
	for k in 5:
		var a: float = TAU * k / 5.0 + 0.4
		WorldProps.part(WorldProps.body(f, f.ground(p.x + sin(a) * 2.2, p.y + cos(a) * 2.2)), MeshKit.tube(MeshKit.bezier(Vector3.ZERO + Vector3(-sin(a), 0.1, -cos(a)) * 1.4, Vector3(0, 0.5, 0), Vector3(sin(a), 0.3, cos(a)) * 1.2, Vector3(sin(a), -0.2, cos(a)) * 2.6, 6), [0.32, 0.28, 0.22, 0.17, 0.12, 0.08, 0.04], 6), f._trunk_mat)
	_trove("lone_tree", f.ground(p.x + 1.7, p.y + 2.3) - Vector3(0, 0.25, 0), "Dig between the roots", "The earth between the roots is loose, and warm a hand's depth down. Somebody buried this here and planted the tree on top so they would know the place again.\n\nAn EMBER SHARD.\n---\nFlick: \"That tree is four hundred years old if it's a day. Whoever planted it was planning to be gone a while.\"", true, 0)
	f.signpost(p.x - 9.0, p.y + 16.0, 2.6, "Nothing else has ever grown on this hill.\nThe tree does not seem to mind.")


func _gorge_nest() -> void:
	var c: Vector3 = _g("gorge_nest")
	var shelf := WorldProps.body(f, c - Vector3(0, 0.4, 0), 0.6)
	WorldProps.part(shelf, f._rock_meshes[1], f._rock_mat, Vector3(0, 0.1, 0), Vector3(3.4, 0.9, 2.8))
	WorldProps.collider(shelf, Vector3(5.0, 1.0, 4.2), Vector3(0, 0.3, 0))
	var nest := WorldProps.part(shelf, WorldProps.mesh("big_nest", func() -> Mesh: return MeshKit.ring(1.0, 1.0, Vector2(0.34, 0.26), 16, 6)), WorldProps.mat("nest"), Vector3(0, 0.95, 0), Vector3.ONE * 1.1)
	nest.set_meta("nobake", true)
	for k in 3:
		WorldProps.part(shelf, WorldProps.ball(), Mats.toon(Color(0.96, 0.92, 0.84), {"outline": 0.006}), Vector3(-0.3 + k * 0.3, 1.0, 0.2 - (k % 2) * 0.3), Vector3(0.16, 0.10, 0.13), Vector3(0.4 * k, k, 0))
	_trove("gorge_nest", c + Vector3(0, 0.7, 0.2), "Look in the nest", "A true phoenix's nest, long cold, facing west over the gorge toward the Roost. Shell, down - and thirty SUNSTONES, which no bird put there.\n---\nFlick: \"They nest where they can see home. All of us do. ...That's my aunt's shell, I think. She was speckled.\"", false, 30)


# ---------------------------------------------------------------- Kite Downs

## A barrow with a barred door and nobody inside. What is on the shelf can be seen from the day she arrives;
## only ash can go and get it.
func _barrow() -> void:
	var p: Vector2 = where("barrow")
	var c: Vector3 = f.ground(p.x, p.y)
	var stone := WorldProps.mat("old_stone")
	var b := WorldProps.body(f, c - Vector3(0, 0.3, 0), 0.5)
	b.set_meta("nobake", true)
	for sx: float in [-1.0, 1.0]:
		WorldProps.box(b, Vector3(0.9, 3.0, 5.2), Vector3(sx * 1.75, 1.5, 0), stone, Vector3.ZERO, true, 0.12)
	WorldProps.box(b, Vector3(4.4, 3.0, 0.9), Vector3(0, 1.5, -2.6), stone, Vector3.ZERO, true, 0.12)
	WorldProps.box(b, Vector3(5.2, 0.8, 6.0), Vector3(0, 3.3, -0.1), stone, Vector3(0.03, 0, 0.02), true, 0.14)
	WorldProps.part(b, WorldProps.mesh("far_crown_turf", func() -> Mesh: return MeshKit.blob(52, 0.12, 1.0, 0.6)), Mats.toon(Color(0.52, 0.60, 0.24), {"outline": 0.0, "grain": 0.3}), Vector3(0, 2.7, -0.3), Vector3(4.4, 1.3, 5.0))
	var bars := WorldBars.new(2.6, 2.8)
	bars.position = Vector3(0, 0.2, 2.5)
	b.add_child(bars)
	var glint := OmniLight3D.new()
	glint.light_color = Color(1.0, 0.6, 0.25)
	glint.light_energy = 1.0
	glint.omni_range = 3.5
	glint.position = Vector3(0, 1.3, -1.2)
	b.add_child(glint)
	WorldProps.box(b, Vector3(2.2, 0.9, 0.8), Vector3(0, 0.45, -1.7), stone, Vector3.ZERO, true, 0.08)
	_trove("barrow", Vector3(0, 0.95, -1.6), "Take it from the shelf", "A stone shelf where a body would lie, and no body: a folded coat gone to threads, a crown too small for a grown head - and on the coat, an EMBER SHARD.", true, 0, b)
	sites["barrow"] = c + b.basis * Vector3(0, 0, -0.6)
	sites["barrow_door"] = c + b.basis * Vector3(0, 0, 3.6)
	WorldProps.plaque(b, Vector3(1.75, 1.3, 2.9), "Read the door-post", "Cut deep, by somebody who meant it to last:\n\nNOBODY LIES HERE. WE RAISED THIS FOR WHAT WAS LEFT WHEN THE FIRE WENT UP.\nWE THOUGHT THE ASH WOULD COME BACK FOR ITS THINGS.\nIT DID NOT COME BACK.\n---\nFlick: \"The bars aren't to keep anybody out. Look - they're set from the inside. ...I don't like it here, Ember.\"", 2.2)


func _kite_wreck() -> void:
	var p: Vector2 = where("kite_wreck")
	f.tree(p.x, p.y, 1.5, 2)
	var c: Vector3 = f.ground(p.x, p.y)
	var k := WorldProps.body(f, c + Vector3(0.8, 3.6, 0.6), 0.7)
	k.set_meta("nobake", true)
	var cloth := WorldProps.cloth(Color(0.80, 0.20, 0.12), Color(0.95, 0.75, 0.2))
	WorldProps.part(k, MeshKit.tube(PackedVector3Array([Vector3(0, 1.6, 0), Vector3(0.1, 0.4, 0.3), Vector3(0, -1.3, 0.1)]), [Vector2(0.05, 0.02), Vector2(1.3, 0.02), Vector2(0.05, 0.02)], 6, Vector3.RIGHT), cloth, Vector3.ZERO, Vector3.ONE, Vector3(0.5, 0, 0.3))
	WorldProps.part(k, MeshKit.tube(PackedVector3Array([Vector3(0, -1.3, 0.1), Vector3(0.6, -2.4, 0.3), Vector3(0.3, -3.3, 0.6), Vector3(0.9, -3.7, 0.9)]), [0.03, 0.03, 0.025, 0.02], 5), WorldProps.mat("rope"), Vector3.ZERO, Vector3.ONE, Vector3(0.5, 0, 0.3))
	_trove("kite_wreck", f.ground(p.x + 1.8, p.y + 1.6), "Untie the satchel", "The biggest kite Kite Hill ever lost, wrapped twice round a thorn tree a long walk downwind. A child's satchel is tied to the tail: a lunch gone to dust, a letter - \"if you find this it WORKED and I am RIGHT and Jory owes me his hat\" - and 30 SUNSTONES of pocket money, saved a long time.", false, 30)


# ---------------------------------------------------------------- Keepmoor

## What is left of the keep's chapel, a bowshot from the walls: one wall, and a painting on it.
func _chapel() -> void:
	var p: Vector2 = where("chapel")
	WorldProps.ruin_wall(f, p + Vector2(-5.5, -3.0), p + Vector2(5.5, -3.0), 5.4, "burnt", 1.0)
	WorldProps.ruin_wall(f, p + Vector2(-5.5, -3.0), p + Vector2(-6.0, 5.0), 3.2, "burnt", 0.9)
	WorldProps.ruin_wall(f, p + Vector2(5.5, -3.0), p + Vector2(6.5, 3.0), 2.4, "burnt", 0.9)
	for k in 4:
		WorldProps.ruin_column(f, p.x - 3.6 + (k % 2) * 7.2, p.y + 0.5 + (k / 2) * 3.6, 1.2 + (k * 37 % 5) * 0.7, "burnt")
	var c: Vector3 = f.ground(p.x - 2.0, p.y - 3.0)
	var wall := WorldProps.body(f, c, 0.0)
	wall.set_meta("nobake", true)
	WorldProps.box(wall, Vector3(3.6, 3.0, 0.08), Vector3(0, 2.1, 0.56), Mats.toon(Color(0.78, 0.68, 0.52), {"color2": Color(0.62, 0.26, 0.14), "gradient": 1.0, "outline": 0.01, "grain": 0.5, "grain_scale": 5.0}), Vector3.ZERO, false)
	WorldProps.part(wall, WorldProps.ball(), Mats.toon(Color(0.86, 0.24, 0.10), {"outline": 0.0}), Vector3(0.2, 2.9, 0.6), Vector3(0.22, 0.42, 0.03))
	WorldProps.part(wall, WorldProps.ball(), Mats.toon(Color(0.60, 0.62, 0.66), {"outline": 0.0, "spec": 0.4}), Vector3(0.2, 2.3, 0.6), Vector3(0.20, 0.42, 0.03))
	_mural("chapel", wall, Vector3(0, 1.3, 1.3), "Look at the painting", "The chapel's east wall still stands, and the plaster on it has outlasted the roof. A garrison on its knees in a courtyard. In the gateway, where a painter would put a saint, stands a girl in a soldier's mail a size too big, red hair loose down her back, one hand on the gate as if she means to shut it herself.\n\nBelow, in letters a hand high:\nSHE KEPT THE GATE. WE NEVER LEARNED WHO KEEPS HER.\n---\nThe fire that took the keep ran over this wall and left the painting alone. You can see where it went round.\n---\nFlick: \"...She's got your chin. I'm only saying. Lots of people have chins.\"", 15)


## A finger of rock a glide below the Rimstone's top, with a zenith stone on it that shows for a mile.
func _finger() -> void:
	var p: Vector2 = where("finger")
	var from: Vector3 = f.ground(-388.0, -214.0)
	launch["finger"] = from
	var top_y: float = from.y - 6.4
	var base_y: float = f.height_at(p.x, p.y) - 1.5
	var hgt: float = top_y - base_y
	var n := WorldProps.body(f, Vector3(p.x, base_y, p.y))
	WorldProps.part(n, MeshKit.column([[0.0, 3.2, 3.0], [hgt * 0.35, 2.2, 2.5], [hgt * 0.7, 2.6, 2.1], [hgt, 2.5, 2.5]], 10), f._rock_mat)
	WorldProps.cyl(n, 2.4, hgt)
	var s := Sunstone.new()
	s.value = 50
	s.position = Vector3(p.x - 0.9, top_y, p.y + 0.6)
	f.add_child(s)
	_trove("finger", Vector3(p.x + 0.7, top_y, p.y - 0.4), "Lift the capstone", "Under a flat stone on top of the Finger, where only the wind has been: 40 SUNSTONES and a feather longer than your arm, still bright.\n---\nFlick: \"That's a flight feather. A BIG one. Nothing that size has flown here since - well. Since.\"", false, 40)
	f.signpost(from.x + 3.0, from.y * 0.0 + from.z + 4.0, 0.4, "THE RIMSTONE\n\nEast of this top stands the Finger. It is closer than it looks, and lower.")


# ---------------------------------------------------------------- the Cinder Slopes

## A beacon nobody has lit since the mountain last woke. Fire wakes it; what the last keeper left is under it.
func _tor() -> void:
	var p: Vector2 = where("tor")
	var c: Vector3 = f.ground(p.x, p.y)
	var glass := Mats.toon(Color(0.07, 0.06, 0.09), {"color2": Color(0.30, 0.10, 0.06), "gradient": 1.0, "outline": 0.02, "spec": 0.9, "rim": 0.6})
	for k in 7:
		var a: float = TAU * k / 7.0
		var st := WorldProps.body(f, f.ground(p.x + sin(a) * 5.5, p.y + cos(a) * 5.5) - Vector3(0, 0.3, 0), a)
		st.rotation.x = 0.12 * sin(k * 2.0)
		WorldProps.part(st, MeshKit.gem(5, 0.5, 2.6 + (k % 3) * 0.8, 0.5, 0.2), glass, Vector3(0, 0.4, 0), Vector3(1.3, 1.0, 0.9))
		WorldProps.cyl(st, 0.55, 2.4)
	tor_fire = FireTarget.new()
	tor_fire.position = c
	f.add_child(tor_fire)
	var slab := WorldProps.body(f, f.ground(p.x + 2.4, p.y + 1.8) - Vector3(0, 0.2, 0), -0.7)
	WorldProps.box(slab, Vector3(1.5, 2.0, 0.3), Vector3(0, 1.0, 0), glass, Vector3(-0.12, 0, 0), true, 0.05)
	WorldProps.plaque(slab, Vector3(0, 1.1, 0.6), "Read the black slab", "A slab of the same black glass as the ring, set upright and written on with something hot:\n\nHERE THE FIRE WENT UP, AND WE COUNTED WHAT CAME DOWN.\nIT WAS SHORT.\n\nLower, in another hand, much later:\nlight the beacon if you find the rest of it", 2.2)
	var hold := _trove("tor", f.ground(p.x - 1.6, p.y + 1.2), "Open the keeper's box", "An iron box that was under the beacon's foot until the heat of it split the stone: 40 SUNSTONES, a tinderbox worn smooth, and a tally of nights with nothing to report. It runs to eleven thousand.", false, 40)
	if not is_found("tor"):
		hold.visible = false
		hold.process_mode = Node.PROCESS_MODE_DISABLED
		tor_fire.kindled.connect(func() -> void:
			hold.visible = true
			hold.process_mode = Node.PROCESS_MODE_INHERIT
			GameState.toast("The beacon on Cinder Tor is lit. Something under it has cracked open."))
	else:
		_relight(tor_fire)


## A split boulder breathing hot air straight up past a pillar. Flesh feels a warm draught. Ash goes up it.
func _vent() -> void:
	var p: Vector2 = where("vent")
	var c: Vector3 = f.ground(p.x, p.y)
	var hgt: float = 5.6
	var col := WorldProps.body(f, c - Vector3(0, 1.0, 0))
	WorldProps.part(col, MeshKit.column([[0.0, 2.6, 2.4], [hgt * 0.4, 1.9, 2.1], [hgt * 0.8, 2.2, 1.9], [hgt + 1.0, 2.3, 2.3]], 7), WorldProps.mat("burnt"))
	WorldProps.cyl(col, 2.1, hgt + 1.0)
	var vent_at: Vector3 = f.ground(p.x + 3.7, p.y)
	var lip := WorldProps.body(f, vent_at - Vector3(0, 0.2, 0))
	for k in 6:
		var a: float = TAU * k / 6.0
		WorldProps.part(lip, f._rock_meshes[k % f._rock_meshes.size()], WorldProps.mat("burnt"), Vector3(sin(a) * 1.5, 0.15, cos(a) * 1.5), Vector3(0.6, 0.4, 0.5), Vector3(0, k, 0))
	WorldProps.part(lip, MeshKit.column([[0.0, 1.1, 1.1], [0.08, 1.0, 1.0]], 12), Mats.toon(Color(1.0, 0.35, 0.05), {"emission": Color(2.6, 0.7, 0.08), "outline": 0.0}), Vector3(0, 0.12, 0))
	var top_y: float = c.y + hgt
	var d := Draft.new(Vector3(3.0, top_y - vent_at.y + 1.4, 3.0), Vector3(0, 30, 0))
	d.position = Vector3(vent_at.x, (vent_at.y + top_y + 1.4) * 0.5, vent_at.z)
	f.add_child(d)
	_trove("vent", Vector3(p.x, top_y, p.y), "Take it", "On top of the pillar, in a hollow the hot wind has polished: an EMBER SHARD, turning slowly in the updraught as if it had been waiting to be picked like fruit.", true, 0)
	sites["vent_foot"] = vent_at
	f.signpost(vent_at.x + 3.0, vent_at.z + 3.5, 0.5, "THE BREATHING STONE\n\nIt blows all day and all night, straight up. Hats, seeds and cinders have been seen to go up it.\nNothing heavier has.")


# ---------------------------------------------------------------- Millbrook Vale

## A fallen slab against the foot of the Windscar, and under it, paintings older than the roads.
func _scar_cave() -> void:
	var p: Vector2 = where("scar_cave")
	var c: Vector3 = f.ground(p.x, p.y)
	var yaw: float = -PI * 0.25          # the mouth looks south-west, away from the cliff
	var cave := WorldProps.body(f, c - Vector3(0, 0.3, 0), yaw)
	cave.set_meta("nobake", true)
	var tawny := Mats.toon(Color(0.66, 0.52, 0.38), {"color2": Color(0.46, 0.34, 0.26), "gradient": 1.0, "outline": 0.02, "grain": 0.4, "grain_scale": 1.4})
	for sx: float in [-1.0, 1.0]:
		WorldProps.box(cave, Vector3(1.6, 3.4, 6.0), Vector3(sx * 2.6, 1.6, -1.0), tawny, Vector3(0, 0, sx * 0.14), true, 0.2)
	WorldProps.box(cave, Vector3(6.6, 3.6, 1.6), Vector3(0, 1.7, -4.2), tawny, Vector3(0.1, 0, 0), true, 0.2)
	WorldProps.box(cave, Vector3(7.6, 1.2, 7.4), Vector3(0, 3.7, -1.2), tawny, Vector3(0.10, 0.1, 0.03), true, 0.22)
	var ochre := Mats.toon(Color(0.72, 0.30, 0.12), {"outline": 0.0})
	for k in 3:
		WorldProps.part(cave, WorldProps.ball(), ochre, Vector3(-1.4 + k * 1.4, 1.9, -3.36), Vector3(0.5, 0.36, 0.02))
		WorldProps.part(cave, WorldProps.ball(), Mats.toon(Color(0.84, 0.18, 0.08), {"outline": 0.0}), Vector3(-1.4 + k * 1.4, 2.05 - k * 0.12, -3.34), Vector3(0.07, 0.12 - k * 0.02, 0.02))
	var lamp := OmniLight3D.new()
	lamp.light_color = Color(1.0, 0.7, 0.4)
	lamp.light_energy = 0.8
	lamp.omni_range = 5.0
	lamp.position = Vector3(0, 2.0, -1.6)
	cave.add_child(lamp)
	_mural("scar_cave", cave, Vector3(0, 1.3, -2.5), "Look at the back wall", "Ochre and soot, put on with fingers, by people who had no word for 'road'.\n\nFirst: a ring of tall figures, and in the middle a small one with a red smear for hair.\nSecond: the ring is empty, and something with wings hangs over it.\nThird: the small one is back in the middle - and smaller.\n\nThe third has been painted over and over, one on top of another, as if somebody kept coming back to check.\n---\nFlick: \"Somebody watched it happen more than once. That's what that is. ...How long do people live, Ember? Roughly?\"", 25)
	for k in 3:
		var pot := Pot.new()
		pot.position = c + cave.basis * Vector3(1.4 - k * 0.7, 0, -2.6 + absf(k - 1) * 0.3)
		pot.position.y = f.height_at(pot.position.x, pot.position.z)
		f.add_child(pot)


## A stack of rock standing off the Windscar's edge like a tooth: one glide out from the cliff-top.
func _chimney() -> void:
	var p: Vector2 = where("chimney")
	var out := Vector2(0.7071, -0.7071)              # from the stack, straight in over the cliff
	var tawny := Mats.toon(Color(0.66, 0.52, 0.38), {"color2": Color(0.46, 0.34, 0.26), "gradient": 1.0, "outline": 0.02, "grain": 0.4, "grain_scale": 1.4})
	# a slab of the cliff's own stone juts from the lip: the place to jump from
	var lip: Vector2 = p + out * 24.0
	var high: float = f.height_at(lip.x, lip.y)
	var mid: Vector2 = p + out * 19.0
	var slab := WorldProps.body(f, Vector3(mid.x, high - 0.3, mid.y), atan2(out.x, out.y))
	WorldProps.box(slab, Vector3(3.4, 0.7, 9.0), Vector3(0, 0, 0), tawny, Vector3.ZERO, true, 0.14)
	var from := Vector3(p.x + out.x * 16.2, high + 0.06, p.y + out.y * 16.2)
	launch["chimney"] = from
	var top_y: float = from.y - 5.8
	var base_y: float = f.height_at(p.x, p.y) - 1.5
	var hgt: float = top_y - base_y
	var n := WorldProps.body(f, Vector3(p.x, base_y, p.y))
	WorldProps.part(n, MeshKit.column([[0.0, 3.4, 3.0], [hgt * 0.3, 2.4, 2.7], [hgt * 0.65, 2.8, 2.3], [hgt * 0.9, 2.4, 2.6], [hgt, 2.7, 2.7]], 9), tawny)
	WorldProps.cyl(n, 2.6, hgt)
	var nest := WorldProps.part(n, WorldProps.mesh("big_nest", func() -> Mesh: return MeshKit.ring(1.0, 1.0, Vector2(0.34, 0.26), 16, 6)), WorldProps.mat("nest"), Vector3(0, hgt + 0.15, 0), Vector3.ONE * 1.3)
	nest.set_meta("nobake", true)
	_trove("chimney", Vector3(p.x, top_y + 0.2, p.y), "Reach into the nest", "A nest on top of the Chimney, built of kite-sticks and somebody's washing line. In the cup of it, warm as a hand: an EMBER SHARD.\n---\nFlick: \"They build where nothing can climb. It's not that we don't trust you. It's that we don't trust anybody.\"", true, 0)
	WorldProps.pennant(f, lip.x + 2.6, lip.y + 2.6, Color(0.9, 0.9, 0.85), 4.0)


## The wheel the Millbrook is named for, where the brook comes out of the hills: older than the windmill by an age.
func _wheel() -> void:
	var p: Vector2 = where("wheel")
	var c: Vector3 = f.ground(p.x, p.y)
	var w := WorldProps.body(f, c + Vector3(0, 1.0, 0), 1.2)
	w.set_meta("nobake", true)
	var wood := WorldProps.mat("dark_wood")
	WorldProps.part(w, MeshKit.ring(2.6, 2.6, Vector2(0.16, 0.5), 20, 6), wood, Vector3.ZERO, Vector3.ONE, Vector3(PI / 2.0 + 0.35, 0, 0.1))
	for k in 6:
		WorldProps.part(w, MeshKit.column([[-2.5, 0.07, 0.07], [2.5, 0.07, 0.07]], 5), wood, Vector3.ZERO, Vector3.ONE, Vector3(0.35, 0, k * PI / 6.0 + 0.1))
	WorldProps.collider(w, Vector3(5.0, 3.0, 1.0), Vector3(0, 0.4, 0), Vector3(0.35, 0, 0))
	WorldProps.ruin_wall(f, p + Vector2(3.0, -3.0), p + Vector2(7.5, 1.0), 2.6)
	WorldProps.ruin_wall(f, p + Vector2(3.0, -3.0), p + Vector2(0.5, -7.0), 1.8)
	_trove("wheel", f.ground(p.x + 4.2, p.y - 0.6), "Lift the hearthstone", "The first mill on the Millbrook, down to its wheel and one corner. Under the hearthstone, where a miller would keep it: 30 SUNSTONES, and a mill-mark - a bird, rising - that is the same mark Hobb stamps on his sacks today without knowing why.", false, 30)


# ---------------------------------------------------------------- the Eaves

func _great_nest() -> void:
	var p: Vector2 = where("great_nest")
	var c: Vector3 = f.ground(p.x, p.y)
	var b := WorldProps.body(f, c - Vector3(0, 0.2, 0))
	b.set_meta("nobake", true)
	var nest_mesh: Mesh = WorldProps.mesh("big_nest", func() -> Mesh: return MeshKit.ring(1.0, 1.0, Vector2(0.34, 0.26), 16, 6))
	WorldProps.part(b, nest_mesh, WorldProps.mat("nest"), Vector3(0, 0.5, 0), Vector3(4.6, 2.2, 4.6))
	WorldProps.part(b, nest_mesh, WorldProps.mat("nest"), Vector3(0, 1.0, 0), Vector3(4.0, 1.6, 4.0), Vector3(0, 0.7, 0))
	WorldProps.part(b, MeshKit.column([[0.0, 3.4, 3.4], [0.5, 3.2, 3.2]], 14), WorldProps.mat("hay"), Vector3(0, 0.1, 0))
	WorldProps.cyl(b, 3.3, 0.6)
	for k in 5:
		var a: float = TAU * k / 5.0
		WorldProps.collider(b, Vector3(2.6, 1.4, 0.9), Vector3(sin(a + 0.6) * 4.2, 0.7, cos(a + 0.6) * 4.2), Vector3(0, a + 0.6, 0))
	var warm := OmniLight3D.new()
	warm.light_color = Color(1.0, 0.6, 0.25)
	warm.light_energy = 1.4
	warm.omni_range = 7.0
	warm.position = Vector3(0, 1.6, 0)
	b.add_child(warm)
	_trove("great_nest", c + Vector3(0, 0.7, 0), "Feel in the lining", "A nest the width of a threshing floor, woven from whole saplings. Nothing has sat in it for longer than the trees round it have been growing - and the lining is warm.\n\nPressed into it, the shape of something curled up asleep. Not a bird. Smaller. With knees.\n\nUnder the down: an EMBER SHARD.\n---\nFlick, very quietly: \"We don't build them that big for eggs.\"", true, 0)
	sites["great_nest"] = c + Vector3(4.4, 0, 0)
	sites["great_nest_way"] = c + Vector3(4.4, 0, 0)


func _sleepers() -> void:
	var p: Vector2 = where("sleepers")
	for k in 6:
		var a: float = TAU * k / 6.0 + 0.3
		var st := WorldProps.standing_stone(f, p.x + sin(a) * 5.6, p.y + cos(a) * 5.6, 2.6 + (k % 3) * 0.4, 0.05)
		st.rotation.x = PI / 2.0 - 0.12       # lying down, the lot of them
		st.rotation.y = a
		st.position.y += 0.7
	var tall := WorldProps.standing_stone(f, p.x, p.y - 1.0, 3.4, 0.03)
	tall.rotation.y = 0.0
	WorldProps.part(tall, WorldProps.ball(), Mats.toon(Color(0.74, 0.30, 0.12), {"outline": 0.0, "grain": 0.6, "grain_scale": 12.0}), Vector3(0, 2.1, 0.5), Vector3(0.34, 0.22, 0.03))
	_mural("sleepers", tall, Vector3(0, 1.4, 1.4), "Look at the carving", "Cut into the one stone still standing, worn nearly flat: a nest as wide as a house, and a girl asleep in it, curled round an egg the way a bird would be. Her hair is picked out in rust-red lichen. Nothing else on the stone has lichen on it.\n\nUnder it, in letters older than the ones anybody uses now:\nWAKE HER GENTLY. SHE WILL NOT KNOW YOU.\n---\nFlick says nothing at all, which is not like him.", 20)


# ---------------------------------------------------------------- Mereshore

func _wreck() -> void:
	var p: Vector2 = where("wreck")
	var c: Vector3 = f.ground(p.x, p.y)
	var wood := Mats.toon(Color(0.40, 0.30, 0.22), {"outline": 0.015, "grain": 0.35, "grain_scale": 6.0, "moss_amount": 0.7})
	var boat := WorldProps.body(f, Vector3(c.x, maxf(c.y, -0.5) + 0.25, c.z), 0.9)
	boat.set_meta("nobake", true)
	WorldProps.part(boat, MeshKit.shaped_column([[-2.2, 0.05, 0.3, 0.02], [-1.6, 0.7, 0.5, 0.1], [0.0, 0.95, 0.6, 0.1], [1.6, 0.7, 0.5, 0.1], [2.3, 0.05, 0.35, 0.02]], 14), wood, Vector3.ZERO, Vector3.ONE, Vector3(PI / 2.0, 0, 0.5))
	WorldProps.collider(boat, Vector3(1.8, 0.7, 4.2), Vector3(0, 0.1, 0))
	WorldProps.part(boat, MeshKit.column([[0.0, 0.05, 0.05], [3.0, 0.04, 0.04]], 6), wood, Vector3(0.3, 0, 1.0), Vector3.ONE, Vector3(0.9, 0.3, 0))
	_trove("wreck", Vector3(c.x + 1.6, maxf(c.y, -0.45), c.z + 0.6), "Open the ferryman's tin", "The ferryman had two boats. This one he rowed into the reeds himself and left.\n\nUnder the thwart, a tin with his takings - 35 SUNSTONES - and his day-book. The last page:\n\n\"Took the red-haired girl over to the island again. She paid with the same coin as last time. My grandfather had one like it in a drawer and said HIS grandfather was given it for a crossing. I am not taking her over a third time. I am not sure I took her back.\"", false, 35)


## Under the bay: the ferryman's other boat, lying at the bottom of the deep, and a trail of sunstones down to it.
func _sunken() -> void:
	var c: Vector2 = FieldLand.DEEP
	var bed: Vector3 = f.ground(c.x, c.y)
	var wood := Mats.toon(Color(0.30, 0.27, 0.22), {"outline": 0.015, "grain": 0.35, "grain_scale": 6.0, "moss_amount": 1.0, "moss": Color(0.16, 0.38, 0.30)})
	var boat := WorldProps.body(f, bed + Vector3(0, 0.45, 0), 0.7)
	boat.set_meta("nobake", true)
	WorldProps.part(boat, MeshKit.shaped_column([[-2.6, 0.05, 0.3, 0.02], [-1.8, 0.8, 0.55, 0.1], [0.0, 1.1, 0.7, 0.1], [1.8, 0.8, 0.55, 0.1], [2.7, 0.05, 0.4, 0.02]], 14), wood, Vector3.ZERO, Vector3.ONE, Vector3(PI / 2.0, 0, 0.35))
	WorldProps.collider(boat, Vector3(1.9, 0.8, 4.8), Vector3.ZERO)
	var box := _trove("sunken", bed + Vector3(2.0, 0.1, 1.4), "Open the drowned strongbox", "A strongbox, lashed shut. It was never locked: the rope is on the outside, tied by somebody who wanted it to stay down.\n\nInside: 50 SUNSTONES, and a ferryman's token - the same face on both sides. A girl's.\n---\nFlick: \"Glub. ...I said, she's got your NOSE.\"", false, 50)
	for n in box.get_children():
		if n is Interactable:
			n.set_meta("sunken", true)
	for k in 6:
		var a: float = 2.6 + k * 0.75
		var r: float = 19.0 - k * 2.6
		f.sunstone(c.x + sin(a) * r, c.y + cos(a) * r, 5)


## An old fishing stage on stilts over the open mere, a long way round from the dock. The big ones are out here.
func _stage() -> void:
	var p: Vector2 = where("stage")
	var wood := Mats.toon(Color(0.46, 0.32, 0.20), {"outline": 0.015, "grain": 0.35, "grain_scale": 6.0})
	var shore: Vector3 = f.ground(p.x, p.y - 6.0)
	var deck_y: float = maxf(shore.y, 0.1) + 0.15
	var st := WorldProps.body(f, Vector3(p.x, deck_y, p.y))
	st.set_meta("nobake", true)
	for k in 14:
		WorldProps.box(st, Vector3(2.4, 0.14, 0.9), Vector3(sin(k * 3.0) * 0.06, 0.0, -6.0 + k * 0.95), wood, Vector3(0, sin(k * 1.7) * 0.04, 0), false)
	WorldProps.collider(st, Vector3(2.4, 0.3, 13.4), Vector3(0, -0.08, 0.2))
	for z: float in [-5.0, -1.0, 3.0, 6.6]:
		for sx: float in [-1.2, 1.2]:
			WorldProps.part(st, MeshKit.column([[-5.0, 0.12, 0.12], [1.1, 0.10, 0.10]], 8), wood, Vector3(sx, 0, z))
	WorldProps.part(st, MeshKit.column([[0.0, 0.05, 0.05], [2.2, 0.04, 0.04]], 6), wood, Vector3(1.0, 0, 6.4))
	var fish := WorldFishing.new(Vector3(-1.5, FieldLand.WATER_Y - deck_y + 0.02, 9.0))
	fish.position = Vector3(p.x, deck_y, p.y + 6.6)
	f.add_child(fish)
	fish.caught.connect(func(_size: float) -> void: _give("stage", false, 25))
	chests["stage"] = fish
	sites["stage"] = fish.position
	f.signpost(p.x - 2.6, p.y - 8.0, 0.2, "THE REED STAGE\n\nThe ferryman fished here when he wanted to be let alone.\nThe silverfin run bigger off the end of it. Bring a rod.")
	f.surface_zones.append([Vector2(p.x, p.y), 7.5, "wood"])


# ---------------------------------------------------------------- regions, as she walks into them

func _process(delta: float) -> void:
	_tick -= delta
	if _tick > 0.0:
		return
	_tick = 0.6
	var ember: Node3D = get_tree().get_first_node_in_group("player")
	if ember == null or ember.global_position.y < -12.0:
		return
	var id: String = FieldLand.region_id(ember.global_position.x, ember.global_position.z)
	if id != _region:
		_region = id
		if not GameState.flag("region_" + id):
			GameState.flags["region_" + id] = true
			if GameState.toast_text == "" or not GameState.toast_text.begins_with("Found"):
				GameState.toast(FieldLand.region_title(id))
