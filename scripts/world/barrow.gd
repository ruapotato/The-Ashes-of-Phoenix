class_name Barrow
extends Dungeon
## The barrow under Hearthvale's hill shrine, where the Emberblade was laid down. There is nothing in here
## that bites: Ember comes down the dry well with empty hands. Four rooms, north is -Z:
##
##   [4 The Blade's Rest]    the chest; a stone door out into the hillside (it opens for the blade)
##            | door: opens when the three watchers look into the fire
##   [3 The Three Watchers]  turn each stone bird to face the brazier; one stands up on a ledge
##            |
##   [2 The Cistern]         a drowned hall: hop the broken piers across (fall in and she is put back)
##            |
##   [1 The Well Bottom]     she lands here; the rope goes back up to the plaza

const WATER := -1.4
const BLADE_TEXT := "You took up the EMBERBLADE!\n\nThe old sword warms in your grip, as if it remembers fire. Swing it with {attack}.\n\nSwing in mid-air to bring it down twice as hard."
## [position, quarter-turns it starts at, quarter-turns that face the fire]. 0 = south (+Z), 1 = east, 2 = north, 3 = west.
const WATCHERS: Array = [[Vector3(-5.0, 0, -34.5), 3, 1], [Vector3(0.0, 0, -40.5), 2, 0], [Vector3(5.9, 1.8, -34.5), 0, 3]]

## Which way she came in: "well" (down the shaft) or "door" (the stone door in the hillside, once it is open).
static var arrival := "well"

var stones: Array = []          # [flag, value]
var watchers: Array = []        # {pivot, turn, want, gem, inter}
var way: StaticBody3D           # the door the watchers keep
var chest: Chest
var rope: Interactable
var slab: Interactable
var _dunked := false
var _fire: OmniLight3D
var _t := 0.0


func _init() -> void:
	dungeon_id = "barrow"
	set_meta("music", "sanctum")
	setup(77, Color(0.50, 0.53, 0.50), Color(0.33, 0.36, 0.36), Color(0.45, 0.43, 0.38))
	banner_color = Color(0.24, 0.34, 0.30)
	checkpoint = Vector3(0, 0.3, 1.0)
	_well_bottom()
	_cistern()
	_watchers_hall()
	_rest()
	_no_pots = [Vector3(-3.3, 0, -2.3), Vector3(5.9, 0, -31.3)]      # (the carving by the well, and the step up to a watcher)
	dress([[4.0, -4.0, 8.0], [-5.0, -29.0, 12.0], [-30.0, -44.0, 14.0], [-45.0, -55.0, 10.0]], [-4.5, -29.5, -44.5])


func spawn_for(_prev: String) -> Array:
	if arrival == "door" and GameState.flag("barrow_open"):
		return [Vector3(3.2, 0.2, -50.0), -PI / 2.0]
	return [Vector3(0.9, 2.6, 1.0), PI]


func _stone_here(value: int, pos: Vector3) -> void:
	var key: String = "bw_%d" % stones.size()
	stones.append([key, value])
	VillageBuild.kept_stone(self, key, value, pos)


func _tablet(pos: Vector3, yaw: float, prompt: String, text: String) -> void:
	var t := StaticBody3D.new()
	t.position = pos
	t.rotation.y = yaw
	add_child(t)
	_part(t, MeshKit.round_box(Vector3(1.3, 1.5, 0.3), 0.08, 0.03, 4), _trim, Vector3(0, 0.75, 0))
	_part(t, MeshKit.round_box(Vector3(1.0, 1.0, 0.06), 0.03), Mats.toon(Color(0.30, 0.30, 0.31), {"outline": 0.0}), Vector3(0, 0.85, 0.14))
	for k in 4:
		_part(t, MeshKit.round_box(Vector3(0.7 - (k % 2) * 0.15, 0.04, 0.02), 0.005), _gold, Vector3(0, 1.15 - k * 0.2, 0.175))
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(1.3, 1.5, 0.3)
	cs.shape = sh
	cs.position.y = 0.75
	t.add_child(cs)
	var it := Interactable.new(prompt, 2.3, func() -> void:
		for chunk: String in text.split("\n---\n"):
			GameState.show_message(chunk))
	it.position = Vector3(0, 1.0, 0.6)
	t.add_child(it)


# ------------------------------------------------------------------ 1. the well bottom

func _well_bottom() -> void:
	chamber(-4, 4, 4, -4, {"n": [0.0]})
	_block(Vector3(4.0, 1.0, 1.0), Vector3(0, -0.5, -4.5), _stone)
	# daylight, a long way up, and the rope she can climb back
	var sky := Mats.toon(Color(0.80, 0.90, 1.0), {"emission": Color(2.2, 2.4, 2.6), "outline": 0.0, "rim": 0.0})
	_part(self, MeshKit.column([[8.42, 1.0, 1.0], [8.45, 1.0, 1.0]], 16), sky, Vector3(0, 0, 1.0))
	_part(self, VillageBuild.shell([[8.45, 1.0], [6.4, 1.15]], 16), _stone_dark, Vector3(0, 0, 1.0))
	_part(self, MeshKit.ring(1.2, 1.2, Vector2(0.2, 0.25), 20), _trim, Vector3(0, 6.4, 1.0))
	var shaft := SpotLight3D.new()
	shaft.position = Vector3(0, 8.0, 1.0)
	shaft.rotation.x = -PI / 2.0
	shaft.light_color = Color(0.85, 0.92, 1.0)
	shaft.light_energy = 6.0
	shaft.spot_range = 12.0
	shaft.spot_angle = 22.0
	add_child(shaft)
	_part(self, MeshKit.tube(PackedVector3Array([Vector3(0, 8.4, 1.0), Vector3(0.03, 4.0, 1.0), Vector3(0, 0.5, 1.0)]), [0.025, 0.025, 0.025], 5), WorldProps.mat("rope"), Vector3.ZERO)
	_part(self, MeshKit.ring(0.06, 0.06, Vector2(0.03, 0.03), 8), WorldProps.mat("rope"), Vector3(0, 0.5, 1.0))
	rope = Interactable.new("Climb the rope", 2.0, func() -> void:
		Village.arrival = "well"
		get_tree().call_group("main", "goto", "village"))
	rope.position = Vector3(0, 1.1, 1.0)
	add_child(rope)
	# a ring of damp on the floor where the water used to stand
	_part(self, MeshKit.column([[0.0, 1.9, 1.9], [0.02, 1.9, 1.9]], 20), Mats.toon(Color(0.24, 0.27, 0.27), {"outline": 0.0, "rim": 0.0, "spec": 0.6}), Vector3(0, 0, 1.0))
	_tablet(Vector3(-2.9, 0, -2.6), 0.7, "Read the carving", "CISTERN OF THE FIRST HEARTH\n\nWhen the well ran dry they did not dig another. They said the water had gone down to keep the blade company, and it would be rude to follow.\n---\nFlick: \"We followed. I'd like that noted. If anything down here is offended, it was her idea.\"")
	_torch(Vector3(-3.4, 3.0, -3.4))
	_torch(Vector3(3.4, 3.0, -3.4))
	_stone_here(1, Vector3(3.0, 0, 2.8))
	zone(-4, 4, 4, -4, Vector3(0, 0.3, 0.0))


# ------------------------------------------------------------------ 2. the cistern

func _cistern() -> void:
	add_to_group("swim_area")
	chamber(-6, 6, -5, -29, {"n": [0.0]}, ["s"], false)
	for sx: float in [-1.0, 1.0]:
		_block(Vector3(2.0, H, 1.0), Vector3(sx * 6.0, H * 0.5, -4.5), _stone_dark)
		_block(Vector3(1.0, 5.0, 24.0), Vector3(sx * 6.5, -2.5, -17.0), _stone_dark)
	# the two ledges, and the drowned floor between them
	_block(Vector3(12.0, 5.0, 3.0), Vector3(0, -2.5, -6.5), _stone)
	_block(Vector3(12.0, 5.0, 3.0), Vector3(0, -2.5, -27.5), _stone)
	_block(Vector3(4.0, 1.0, 1.0), Vector3(0, -0.5, -29.5), _stone)
	_block(Vector3(12.0, 0.5, 18.0), Vector3(0, -5.25, -17.0), _stone_dark)
	var wm := StandardMaterial3D.new()
	wm.albedo_color = Color(0.05, 0.16, 0.18, 0.86)
	wm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wm.roughness = 0.06
	wm.metallic = 0.4
	wm.emission_enabled = true
	wm.emission = Color(0.01, 0.05, 0.06)
	var water := MeshInstance3D.new()
	var plane := BoxMesh.new()
	plane.size = Vector3(12.0, 0.04, 18.0)
	water.mesh = plane
	water.material_override = wm
	water.position = Vector3(0, WATER, -17.0)
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water)
	# steps out of the water, on the near side only
	_block(Vector3(2.2, 4.0, 1.8), Vector3(4.9, -3.0, -8.9), _stone)
	_block(Vector3(2.2, 4.0, 0.8), Vector3(4.9, -2.5, -8.4), _stone)
	# and something shining on the bottom
	VillageBuild.kept_stone(self, "bw_deep", 5, Vector3(-4.2, -5.0, -20.0))      # (named apart: the others are numbered in order)
	# what is left of the walkway: six piers, none at the height of the last
	var piers: Array = [Vector3(0.0, 0.0, -10.3), Vector3(-2.6, 0.3, -12.6), Vector3(-0.4, 0.6, -15.4), Vector3(2.6, 0.3, -17.6), Vector3(0.6, 0.0, -20.4), Vector3(-1.8, 0.4, -23.0)]
	for i in piers.size():
		var p: Vector3 = piers[i]
		_block(Vector3(1.9, 0.5, 1.9), Vector3(p.x, p.y - 0.25, p.z), _trim)
		_part(self, MeshKit.column([[-5.0, 0.75, 0.75], [p.y - 0.5, 0.62, 0.62]], 8), _stone_dark, Vector3(p.x, 0, p.z))
		if i == 1 or i == 4:
			_stone_here(1, Vector3(p.x, p.y, p.z))
	# off to one side, a pier nobody needs to reach
	_block(Vector3(1.2, 0.5, 1.2), Vector3(5.0, 0.65, -15.5), _trim)
	_part(self, MeshKit.column([[-5.0, 0.5, 0.5], [0.4, 0.42, 0.42]], 8), _stone_dark, Vector3(5.0, 0, -15.5))
	_stone_here(5, Vector3(5.0, 0.9, -15.5))
	for z: float in [-7.0, -17.0, -27.0]:
		_torch(Vector3(-5.4, 3.0, z))
		_torch(Vector3(5.4, 3.0, z))
	_tablet(Vector3(3.6, 0, -6.2), -0.5, "Read the tablet", "THE CISTERN\n\nThe walk was whole when the blade was carried in. It was broken behind the one who carried it, on purpose, pier by pier.\n\nWhat is left will hold someone light, who does not stop to think about it.")
	zone(-6, 6, -5, -8, Vector3(0, 0.3, -6.5))
	zone(-6, 6, -26, -29, Vector3(0, 0.3, -27.5))


# ------------------------------------------------------------------ 3. the three watchers

func _watchers_hall() -> void:
	chamber(-7, 7, -30, -44, {"n": [0.0]}, ["s"])
	_block(Vector3(4.0, 1.0, 1.0), Vector3(0, -0.5, -44.5), _stone)
	# the fire they are meant to be watching
	var bowl := StaticBody3D.new()
	bowl.position = Vector3(0, 0, -34.5)
	add_child(bowl)
	_part(bowl, MeshKit.column([[0.0, 0.7, 0.7], [0.25, 0.5, 0.5], [0.8, 0.3, 0.3], [0.95, 0.75, 0.75], [1.15, 0.85, 0.85]], 12), _trim, Vector3.ZERO)
	_part(bowl, MeshKit.ring(0.85, 0.85, Vector2(0.05, 0.05), 20), _gold, Vector3(0, 1.15, 0))
	_flames(bowl, 0.9).position.y = 1.1
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.8
	cyl.height = 1.2
	cs.shape = cyl
	cs.position.y = 0.6
	bowl.add_child(cs)
	_fire = OmniLight3D.new()
	_fire.light_color = Color(1.0, 0.6, 0.28)
	_fire.light_energy = 4.0
	_fire.omni_range = 14.0
	_fire.position = Vector3(0, 2.2, -34.5)
	add_child(_fire)
	# the ledge the third watcher stands on, and the block that is the way up
	_block(Vector3(3.5, 1.8, 4.0), Vector3(5.25, 0.9, -34.5), _stone)
	_block(Vector3(1.6, 0.9, 1.6), Vector3(5.6, 0.45, -31.4), _trim)
	_stone_here(1, Vector3(4.2, 1.8, -36.0))
	for w: Array in WATCHERS:
		_watcher(w[0], int(w[1]), int(w[2]))
	way = door_at(Vector3(0, 0, -44.5), true, true)
	_tablet(Vector3(-2.8, 0, -31.3), 0.35, "Read the tablet", "THREE KEEP WATCH OVER THE WAY.\n\nWhen all three look into the fire, the way stands open.\n\n(One of them has been looking at the wall for a very long time.)")
	_torch(Vector3(-6.4, 3.0, -42.5))
	_torch(Vector3(6.4, 3.0, -42.5))
	zone(-7, 7, -30, -44, Vector3(0, 0.3, -31.5))


func _watcher(pos: Vector3, turn: int, want: int) -> void:
	var s := StaticBody3D.new()
	s.position = pos
	add_child(s)
	_part(s, MeshKit.column([[0.0, 0.7, 0.7], [0.2, 0.6, 0.6], [0.55, 0.52, 0.52]], 8), _stone_dark, Vector3.ZERO)
	var pivot := Node3D.new()
	pivot.position.y = 0.55
	pivot.rotation.y = turn * PI / 2.0
	s.add_child(pivot)
	var bird := PhoenixModel.new()
	bird.scale = Vector3.ONE * 1.9
	pivot.add_child(bird)
	_petrify(bird)
	# a gem in its breast that wakes when it is looking the right way
	var gem_mat := Mats.toon(Color(0.35, 0.20, 0.12), {"emission": Color(0, 0, 0), "outline": 0.006})
	var gem := _part(pivot, MeshKit.gem(6, 0.5, 0.9, 0.9, 0.1), gem_mat, Vector3(0, 0.62, 0.42), Vector3(0.16, 0.16, 0.08))
	gem.set_meta("lit", false)
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.62
	cyl.height = 1.7
	cs.shape = cyl
	cs.position.y = 0.85
	s.add_child(cs)
	var entry := {"pivot": pivot, "turn": turn, "want": want, "gem": gem_mat}
	var index: int = watchers.size()
	var it := Interactable.new("Turn the watcher", 2.4, func() -> void: turn_watcher(index))
	it.position = Vector3(0, 1.0, 0)
	s.add_child(it)
	entry["inter"] = it
	watchers.append(entry)
	_light_gem(entry)


## Turns every part of a model to carved stone.
func _petrify(n: Node) -> void:
	if n is MeshInstance3D:
		(n as MeshInstance3D).material_override = _trim
	for c in n.get_children():
		_petrify(c)


func _light_gem(w: Dictionary) -> void:
	var on: bool = int(w["turn"]) % 4 == int(w["want"])
	(w["gem"] as ShaderMaterial).set_shader_parameter("albedo", Color(1.0, 0.55, 0.1) if on else Color(0.35, 0.20, 0.12))
	(w["gem"] as ShaderMaterial).set_shader_parameter("emission", Color(2.4, 0.9, 0.1) if on else Color(0, 0, 0))


## A quarter turn, clockwise seen from above. Solving it opens the way for good.
func turn_watcher(i: int) -> void:
	if i < 0 or i >= watchers.size() or done("watchers"):
		return
	var w: Dictionary = watchers[i]
	w["turn"] = int(w["turn"]) + 1
	Sfx.play("stone", -8.0, 1.5)
	var pivot: Node3D = w["pivot"]
	create_tween().tween_property(pivot, "rotation:y", int(w["turn"]) * PI / 2.0, 0.45).set_trans(Tween.TRANS_SINE)
	_light_gem(w)
	if watching() == watchers.size():
		for e: Dictionary in watchers:
			(e["inter"] as Interactable).enabled = false
		_move_door(way, true)
		mark("watchers")
		GameState.show_message("All three stone birds look into the fire, and the fire looks back.\n\nSomewhere ahead, stone slides on stone.")


## How many of the watchers are looking into the fire.
func watching() -> int:
	var n := 0
	for w: Dictionary in watchers:
		if int(w["turn"]) % 4 == int(w["want"]):
			n += 1
	return n


func _restore() -> void:
	if done("watchers"):
		for w: Dictionary in watchers:
			w["turn"] = w["want"]
			(w["pivot"] as Node3D).rotation.y = int(w["want"]) * PI / 2.0
			(w["inter"] as Interactable).enabled = false
			_light_gem(w)
		way.position.y = float(way.get_meta("base_y", 0.0)) - 2.2


# ------------------------------------------------------------------ 4. the blade's rest

func _rest() -> void:
	chamber(-5, 5, -45, -55, {}, ["s"])
	_block(Vector3(4.4, 0.4, 4.4), Vector3(0, 0.2, -50.5), _trim)
	_block(Vector3(5.6, 0.2, 5.6), Vector3(0, 0.1, -50.5), _stone_dark)
	chest = Chest.new("emberblade", BLADE_TEXT)
	chest.position = Vector3(0, 0.4, -50.8)
	add_child(chest)
	chest.opened.connect(_blade_taken)
	_sigil(Vector3(0, 3.6, -54.4))
	var glow := OmniLight3D.new()
	glow.light_color = Color(1.0, 0.75, 0.45)
	glow.light_energy = 2.5
	glow.omni_range = 9.0
	glow.position = Vector3(0, 3.0, -50.0)
	add_child(glow)
	# the carving behind the chest
	_part(self, MeshKit.round_box(Vector3(2.6, 1.6, 0.12), 0.05, 0.02, 6), _trim, Vector3(0, 1.5, -54.42))
	_part(self, MeshKit.column([[-0.6, 0.26, 0.26], [0.05, 0.14, 0.14], [0.3, 0.1, 0.1]], 8), _stone_dark, Vector3(-0.3, 1.5, -54.34), Vector3(1, 1, 0.08))
	_part(self, _ball, _stone_dark, Vector3(-0.3, 1.95, -54.34), Vector3(0.13, 0.14, 0.02))
	_part(self, MeshKit.blob(8, 0.25, 1.6), Mats.toon(Color(0.86, 0.22, 0.05), {"outline": 0.0, "emission": Color(0.5, 0.1, 0.0)}), Vector3(-0.33, 1.97, -54.345), Vector3(0.2, 0.26, 0.015))
	_part(self, MeshKit.round_box(Vector3(0.9, 0.06, 0.03), 0.01), _gold, Vector3(0.45, 1.25, -54.34))
	_part(self, MeshKit.round_box(Vector3(0.9, 0.4, 0.03), 0.02), _stone_dark, Vector3(0.5, 1.0, -54.35))
	var look := Interactable.new("Look at the carving", 2.4, func() -> void:
		GameState.show_message("Cut into the wall behind the chest: a figure laying a sword down into a stone box.\n\nThe face is gone - not broken, worn, by hands, generations of them, all reaching up to the same place. Only the hair was ever painted, and it has been painted again and again.\n\nIt is red.")
		GameState.show_message("Flick: \"...Lots of people have red hair. Loads. Open the box, Ember.\""))
	look.position = Vector3(1.9, 1.2, -53.6)
	add_child(look)
	# the way out: a slab in the east wall that answers to the blade
	_block(Vector3(0.3, 2.8, 2.0), Vector3(4.9, 1.4, -50.0), Mats.toon(Color(0.40, 0.37, 0.38), {"outline": 0.02, "grain": 0.3, "grain_scale": 2.0}))
	for sz: float in [-1.2, 1.2]:
		_block(Vector3(0.5, 3.2, 0.5), Vector3(4.8, 1.6, -50.0 + sz), _trim)
	_block(Vector3(0.5, 0.5, 3.0), Vector3(4.8, 3.3, -50.0), _trim)
	_part(self, MeshKit.round_box(Vector3(0.06, 0.5, 0.06), 0.01), Mats.toon(Color(0.05, 0.04, 0.05), {"outline": 0.0}), Vector3(4.73, 1.1, -50.0))
	slab = Interactable.new("Push the stone door", 2.4, func() -> void:
		if not GameState.has_item("emberblade"):
			GameState.show_message("A slab of stone in a frame of stone. No handle - only a slot at hip height, the width of a blade, worn bright along its edges.\n\nYou have nothing to put in it.")
			return
		GameState.flags["barrow_open"] = true
		Village.arrival = "barrow_door"
		Sfx.play("stone", -6.0)
		get_tree().call_group("main", "goto", "village"))
	slab.position = Vector3(4.3, 1.1, -50.0)
	add_child(slab)
	pots([Vector3(-4.0, 0, -48.8), Vector3(-3.9, 0, -51.3), Vector3(4.0, 0, -48.8), Vector3(3.9, 0, -51.3)])
	_stone_here(1, Vector3(-3.0, 0, -50.5))
	_stone_here(1, Vector3(2.6, 0, -47.0))
	_torch(Vector3(-4.4, 3.0, -46.5))
	_torch(Vector3(-4.4, 3.0, -53.5))
	zone(-5, 5, -45, -55, Vector3(0, 0.3, -46.5))


func _blade_taken() -> void:
	GameState.flags["barrow_open"] = true
	if not GameState.has_item("wingshield"):
		GameState.set_objective("Buy the Wingshield from Smith Orra (%d sunstones), then go north" % VillageBuild.SHIELD_PRICE)
	GameState.show_message("Flick: \"It FITS you. Of course it fits you. ...Try it on those pots, go on. Then the slab in the wall has a slot in it about the width of that blade, and I am not climbing a rope.\"")
	mark("blade")


func water_level(p: Vector3) -> float:
	return WATER if absf(p.x) < 6.0 and p.z < -8.0 and p.z > -26.0 else -INF


func _process(delta: float) -> void:
	_t += delta
	if _fire:
		_fire.light_energy = 4.0 + sin(_t * 8.0) * 0.3 + sin(_t * 21.0) * 0.2
	var ember: Node3D = get_tree().get_first_node_in_group("player")
	# the cistern: a miss is a swim back to the steps by the way in
	if ember and ember.global_position.y < WATER - 0.5 and ember.global_position.z < -7.5 and ember.global_position.z > -26.5:
		if not _dunked:
			_dunked = true
			GameState.show_message("Flick: \"HISS. That's us, that noise. There are steps back by the way we came in. Next time run at it, jump late, don't stop on the piers.\"\n\n(Dive with {block}, rise with {jump}.)")
	super._process(delta)
