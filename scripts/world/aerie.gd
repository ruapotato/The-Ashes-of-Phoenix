class_name Aerie
extends AerieCrown
## The Aerie, high in the head wall of the Rising Canyon - the sixth dungeon. Five floors of it, twenty-nine rooms, round
## one shaft that goes all the way up.
##
##   y 36   the Masthead, the Cloud Ledge, the Spur, the Harp (boss), the Sail-maker's Loft (mural, way out)
##   y 24   the Windpipe, the Organ Room, the Gust Room, the Works, the Long Ledge, the Far Stack, the Bunk Loft, the Quiet Room
##   y 12   the Windpipe, the Whispering Floor, the Kite Room, the Sail Loft, the Drying Loft (mid-boss), the Rope Walk,
##          the Harness Room (UPDRAFT)
##   y 0    the Doorstep, the Windpipe, the Lodge, the Fledging Room
##   y -12  the Foot of the Windpipe, the Vent Hall, the Slats, the Flue Room, the Lungs
##
## The wind was kept here, by people who built themselves an instrument to live in. Something has lain down on it. The
## column in the Windpipe is the measure of how far she has got: nothing at all; then as far as the lofts (the Lungs);
## then as far as the pipes (the Works); then out at the top (the weather kite, and the lid).
##
## One file to a floor: aerie_kit <- _depths <- _lofts <- _pipes <- _crown <- this (the plan, and what happens each frame).
## aerie_lull is the small enemy, aerie_patches the mid-boss, aerie_hush the boss.


func _init() -> void:
	dungeon_id = "aerie"
	boss_flag = "aerie_boss"
	setup(6161, Color(0.80, 0.55, 0.38), Color(0.5, 0.3, 0.2), Color(0.72, 0.48, 0.32))
	set_meta("music", "sanctum")
	kill_y = -60.0
	checkpoint = Vector3(0, 0.3, 33.0)
	_plan()
	_grow()
	_make_sky()
	_build_spires()
	_build_windpipe()
	_build_doorstep()
	_build_lodge()
	_build_fledge()
	_build_vents()
	_build_slats()
	_build_flue()
	_build_lungs()
	_build_feather()
	_build_kites()
	_build_sailloft()
	_build_drying()
	_build_ropes()
	_build_harness()
	_build_shelf()
	_build_organ()
	_build_gust()
	_build_works()
	_build_ledge()
	_build_stack()
	_build_bunks()
	_build_quiet()
	_build_gauge()
	_build_mast()
	_build_cloud()
	_build_harp()
	_build_loft_end()
	_build_cliffs()
	_root = self


static func _deg(a: float, b: float) -> Vector2:
	return Vector2(deg_to_rad(a), deg_to_rad(b))


func _plan() -> void:
	# ---- the windpipe, floor on floor
	for k in 5:
		_chamber(SHAFTS[k], ["Foot of the Windpipe", "The Windpipe", "The Windpipe", "The Windpipe", "The Masthead"][k], "shaft" if k < 4 else "high", Vector3(0, D0 + 12.0 * k, 0), 11.0, 11.0, 12.0 if k < 4 else 13.0,
			{"tube": k < 4, "p": 2.0, "piers": 0 if k < 4 else 8, "sd": 1.0, "twist": 0.16, "low": 3.0 if k > 0 else 1.6, "wins": [] if k < 4 else [[deg_to_rad(35), 1.5, 1.0, 4.8], [deg_to_rad(63), 1.5, 1.0, 4.8], [deg_to_rad(90), 1.5, 1.0, 4.8], [deg_to_rad(117), 1.5, 1.0, 4.8], [deg_to_rad(145), 1.5, 1.0, 4.8], [PI, 1.5, 1.0, 4.8], [deg_to_rad(215), 1.5, 1.0, 4.8]]})
	# ---- y -12
	_chamber("vents", "Vent Hall", "roots", Vector3(28, D0, 1.8), 11.2, 10.8, 10.9, {"p": 2.6, "piers": 0})
	_chamber("slats", "The Slats", "roots", Vector3(30.4, D0, -27), 13.0, 8.6, 10.4, {"p": 3.2, "piers": 0})
	_chamber("flue", "Flue Room", "roots", Vector3(0, D0, -27), 9.4, 8.6, 10.6, {"p": 2.6, "piers": 0})
	_chamber("lungs", "The Lungs", "roots", Vector3(-29.6, D0, 0), 13.6, 11.6, 11.2, {"p": 2.2, "piers": 0, "twist": 0.3})
	# ---- y 0
	_chamber("doorstep", "The Doorstep", "canyon", Vector3(0, 0, 28), 14, 9.5, 10.6, {"p": 2.4, "gape": _deg(10, 170), "sd": 4.2})
	_chamber("lodge", "The Lodge", "lodge", Vector3(27, 0, 0), 8.6, 7.6, 7.6, {"p": 2.8, "piers": 8})
	_chamber("fledge", "Fledging Room", "loft", Vector3(0, 0, -27), 9.2, 9.0, 12.0, {"tube": true, "p": 2.0, "piers": 8, "sd": 2.0})
	# ---- y 12
	_chamber("feather", "The Whispering Floor", "loft", Vector3(-28, D2, 0), 11.2, 10.2, 10.6, {"p": 2.2, "piers": 9})
	_chamber("kites", "Kite Room", "night", Vector3(0, D2, 27), 10.6, 8.6, 10.6, {"p": 2.3, "piers": 9, "hull": true, "wins": [[deg_to_rad(38), 1.6, 0.9, 4.9], [deg_to_rad(64), 1.6, 0.9, 4.9], [deg_to_rad(90), 1.6, 0.9, 4.9], [deg_to_rad(116), 1.6, 0.9, 4.9], [deg_to_rad(142), 1.6, 0.9, 4.9]]})
	_chamber("sails", "Sail Loft", "loft", Vector3(25.8, D2, 1.0), 12.4, 11.4, 11.2, {"p": 2.8, "piers": 10})
	_chamber("dry", "Drying Loft", "loft", DRY, 14.4, 13.8, 18, {"p": 2.1, "piers": 12, "twist": 0.2})
	_chamber("ropes", "Rope Walk", "loft", Vector3(0, D2, -29), 8.4, 13.4, 12, {"tube": true, "p": 3.4, "piers": 8, "sd": 2.0})
	_chamber("harness", "Harness Room", "loft", Vector3(-27, D2, -37), 8.6, 7.6, 9.4, {"p": 2.4, "piers": 7})
	# ---- y 24
	_chamber("organ", "Organ Room", "pipes", ORG, 12, 10.2, 16, {"p": 2.5, "piers": 9})
	_chamber("gust", "Gust Room", "pipes", GUST, 11, 11, 17, {"p": 2.1, "piers": 8, "twist": 0.22})
	_chamber("works", "The Works", "works", Vector3(26.7, D3, 0), 13.3, 11.6, 10.9, {"p": 3.2, "piers": 8, "wins": [[deg_to_rad(-26), 1.3, 1.2, 4.4], [0.0, 1.3, 1.2, 4.4], [deg_to_rad(26), 1.3, 1.2, 4.4]]})
	_chamber("ledge", "The Long Ledge", "canyon", Vector3(0, D3, 29), 15, 9.5, 11, {"p": 2.4, "gape": _deg(8, 172), "sd": 3.1, "under": 2.4, "under_lean": 0.30})
	_chamber("stack", "The Far Stack", "canyon", STACK, 7.6, 7.0, 6, {"p": 2.0, "gape": _deg(64, 64 + 344), "sd": 5.0, "walled": false, "under": 75.0, "under_lean": -0.35})
	_chamber("bunks", "Bunk Loft", "still", Vector3(0, D3, -28), 9.0, 12.6, 10.6, {"p": 3.0, "piers": 9, "sd": 2.0})
	_chamber("quiet", "The Quiet Room", "still", Vector3(0, D3, -56), 10.6, 9.6, 10.6, {"p": 2.2, "piers": 9})
	# ---- y 36
	_chamber("cloud", "Cloud Ledge", "canyon", CLOUD, 11, 9, 10, {"p": 2.3, "gape": _deg(-80, 80), "sd": 6.0, "under": 9.0})
	_chamber("spur", "The Spur", "canyon", SPUR, 6.6, 6.6, 6, {"p": 2.0, "gape": _deg(4, 4 + 352), "sd": 7.0, "walled": false, "under": 85.0, "under_lean": -0.45})
	_chamber("harp", "The Harp", "high", HARP, 18.6, 18.4, 9.6, {"p": 2.0, "crown": true, "piers": 14, "sd": 8.0, "low": 3.0, "twist": 0.12})
	_chamber("loft", "The Sail-maker's Loft", "high", Vector3(0, D4, -62), 8.4, 8.0, 7.6, {"p": 2.4, "piers": 8})

	_way("shaft1", "s", "doorstep", 0.0)
	_way("shaft1", "e", "lodge", 0.0)
	_way("shaft1", "n", "fledge", 0.0)
	_way("shaft0", "e", "vents", 0.0)
	_way("shaft0", "w", "lungs", 0.0)
	_way("shaft0", "n", "flue", 0.0)
	_way("vents", "n", "slats", 34.0)
	_way("slats", "w", "flue", -27.0)
	_way("shaft2", "w", "feather", 0.0)
	_way("shaft2", "s", "kites", 0.0)
	_way("shaft2", "e", "sails", 0.0)
	_way("shaft2", "n", "ropes", 0.0)
	_way("sails", "n", "dry", 28.0)
	_way("dry", "w", "ropes", -37.0)
	_way("ropes", "w", "harness", -37.0)
	_way("shaft3", "w", "organ", 0.0)
	_way("organ", "n", "gust", -28.0)
	_way("shaft3", "e", "works", 0.0)
	_way("shaft3", "s", "ledge", 0.0)
	_way("shaft3", "n", "bunks", 0.0)
	_way("bunks", "n", "quiet", 0.0)
	_way("shaft4", "e", "cloud", 0.0)
	_way("shaft4", "n", "harp", 0.0)
	_way("harp", "n", "loft", 0.0)
	for e: Array in [["shaft0", "shaft1"], ["shaft1", "shaft2"], ["shaft2", "shaft3"], ["shaft3", "shaft4"], ["fledge", "ropes"], ["ropes", "bunks"], ["doorstep", "kites"], ["kites", "ledge"], ["ledge", "stack"], ["cloud", "spur"], ["doorstep", "ledge"]]:
		join(e[0], e[1])
	# what is cut out of the floors
	for k in range(1, 5):
		_cut(SHAFTS[k], disc_poly(Vector2.ZERO, HOLE, 48), false)
	_cut("shaft1", sector(Vector2.ZERO, 8.2, 11.8, 182, 235), false)
	_cut("slats", _slat_pit(), false)
	for d: float in BREATHS0:
		_cut("feather", disc_poly(_maw_at(d, 3.3), 1.25, 22), false)
	_cut("ropes", rect_poly(-12, 12, -20.8, -33.0), false)
	_cut("bunks", rect_poly(-12, 12, -20.6, -35.4), false)
	_cut("quiet", disc_poly(Vector2(0, -56), 5.6, 36), false)


## The head wall itself, seen from the ledges and from out over the canyon.
func _build_cliffs() -> void:
	enter("doorstep")
	var west := PackedVector2Array()
	for i in 46:              # (it runs on until the haze has it)
		var u: float = i / 21.0
		west.append(Vector2(-13.2 - 62.0 * u - 26.0 * maxf(0.0, u - 1.0), 27.4 + 10.0 * minf(u, 1.0) * u + 3.0 * sin(u * 9.0) * minf(1.0, 1.6 - u * 0.4)))
	cliff(west, 62.0, -46.0, Vector2(-60.0, -400.0), 0.0, "canyon", null, 0.0, 2.0)
	_build_corner()
	enter("ledge")
	var brow := PackedVector2Array()
	for i in 17:
		var a: float = deg_to_rad(lerpf(178, 362, i / 16.0))
		brow.append(R("ledge").edge(a, 0.6))
	cliff(brow, D3 + 10.4, D3 + 40.0, Vector2(0, 20), -0.10, "canyon", null, 0.0, 1.0)
	enter("cloud")
	var brow2 := PackedVector2Array()
	for i in 17:
		brow2.append(R("cloud").edge(deg_to_rad(lerpf(76, 284, i / 16.0)), 0.6))
	cliff(brow2, D4 + 9.4, D4 + 32.0, Vector2(20, 0), -0.10, "canyon", null, 0.0, 1.0)
	# (below the ledge the rock stands out in front of the rooms that are in there: the works, the sail loft, the vents)
	var under: PackedVector2Array = _bent([Vector2(34.0, -13.6), Vector2(38.4, -12.0), Vector2(40.6, -7.0), Vector2(40.9, 0.0), Vector2(40.6, 7.0), Vector2(39.4, 11.5), Vector2(36.5, 14.6), Vector2(31.0, 15.4)])
	var shelf := under.duplicate()
	shelf.append_array(PackedVector2Array([Vector2(26.0, 12.0), Vector2(26.0, -12.0)]))
	slab([shelf], D4 - 1.05, 0.3, rings("canyon", Vector2.ZERO), 0)          # (only to be seen: whoever steps down there falls)
	cliff(under, D4 - 1.0, -46.0, Vector2(CLOUD.x, 0), -0.10, "canyon", null, 0.0, 1.4)


## East of the ledge the wall turns a corner and goes north, with Cloud Ledge let into it. Above Cloud Ledge the face
## stands back and below it stands out, in front of the rooms that are in there. (Seen from both sides of the corner,
## so it belongs to no one room.)
func _build_corner() -> void:
	_root = self
	var south: Array = [Vector2(41.0, 33.2), Vector2(35.0, 32.6), Vector2(28.0, 29.8), Vector2(20.0, 29.6), Vector2(13.2, 27.4)]
	var far_up: Array = []
	var far_low: Array = []
	for i in range(9, 0, -1):
		far_up.append(Vector2(33.0 + 4.0 * i + 2.4 * sin(i * 2.1), -14.0 - 15.0 * i))
		far_low.append(Vector2(44.0 + 3.6 * i + 2.0 * sin(i * 1.8), -14.0 - 15.0 * i))
	var pairs: Array = [
		[_bent([Vector2(27.5, 8.4), Vector2(30.0, 8.9), Vector2(31.6, 10.8), Vector2(32.6, 15.0), Vector2(35.4, 21.0), Vector2(39.0, 26.0), Vector2(42.0, 30.4)] + south),
			_bent([Vector2(32.0, 15.4), Vector2(37.0, 15.6), Vector2(42.4, 16.4), Vector2(44.2, 19.6), Vector2(45.8, 23.4), Vector2(46.2, 27.4), Vector2(44.8, 31.2)] + south), 1.0],
		[_bent(far_up + [Vector2(32.4, -14.0), Vector2(31.4, -10.6), Vector2(30.0, -8.9), Vector2(27.5, -8.4)]),
			_bent(far_low + [Vector2(45.0, -19.0), Vector2(43.4, -15.4), Vector2(41.2, -13.2), Vector2(38.0, -12.4)]), 1.0]]
	face(_bent([Vector2(14.6, 28.4), Vector2(12.6, 25.6), Vector2(9.0, 24.4)]), D3 - 0.8, 10.6, -1.0, 0.5)     # (behind the Kite Room's shell)
	for p: Array in pairs:
		var up: PackedVector2Array = p[0]
		var low: PackedVector2Array = p[1]
		face(up, D4 - 1.0, 68.0, -float(p[2]))
		face(low, D4 - 1.0, -46.0, -float(p[2]))
		var top := low.duplicate()
		for i in range(up.size() - 1, -1, -1):
			if up[i].distance_to(low[0]) > 0.05 and up[i].distance_to(low[low.size() - 1]) > 0.05:
				top.append(up[i])
		for part: PackedVector2Array in Geometry2D.merge_polygons(top, PackedVector2Array()):
			slab([part], D4 - 1.0, 0.4, rings("canyon", Vector2.ZERO), 0)


## A smooth path through some points, in short even steps.
func _bent(points: Array) -> PackedVector2Array:
	var c := Curve2D.new()
	for i in points.size():
		var before: Vector2 = points[maxi(i - 1, 0)]
		var after: Vector2 = points[mini(i + 1, points.size() - 1)]
		var t: Vector2 = (after - before) / 6.0
		c.add_point(points[i], -t, t)
	return c.tessellate_even_length(6, 1.8)


func _ready() -> void:
	super()
	_live = true
	# the rock under the cloud ledge is part of the view from everywhere that looks along the face of the cliff
	for id: String in ["ledge", "stack", "doorstep", "kites"]:
		R(id).near["cloud"] = true
	# a streak of wind that goes by right in front of the camera looks like a plank: near ones thin out to nothing
	for n: Node in find_children("*", "Node3D", true, false):
		if n is Wind and is_instance_valid((n as Wind)._streaks):
			var m := ((n as Wind)._streaks.mesh as QuadMesh).material as StandardMaterial3D
			m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
			m.distance_fade_min_distance = 2.0
			m.distance_fade_max_distance = 6.0
	if not done("wind"):
		GameState.set_objective("Find out where the wind has gone")


func spawn_for(_prev: String) -> Array:
	return [Vector3(0, 0.1, 34.2), PI]


## Kept: every door, gate, valve and key, the kites, the chord, the far vents, the weather kite and the lid. Not kept: what
## she was holding whole, which wheels were turning, which covers were off, how the flap and the shutters stood.
func _restore() -> void:
	_restore_depths()
	_restore_lofts()
	_restore_pipes()


func respawn_point() -> Array:
	var egg: PhoenixEgg = PhoenixEgg.out(get_tree())
	if egg != null and (boss_state == 1 or dry_state == 1):
		egg.take_back()
	refill_fights()
	return [checkpoint, PI]


func debug_complete() -> void:
	GameState.give_item("updraft")
	if not GameState.flag("aerie_boss"):
		GameState.flags["aerie_boss"] = true
		GameState.max_hearts += 1
	GameState.flags["aerie_done"] = true
	GameState.heal_full()
	GameState.set_objective("Go back down into the canyon")
	GameState.changed.emit()


# ====================================================================== every frame

func _process(delta: float) -> void:
	if not _lit_up:
		_lit_up = true
		_daylight()
	super(delta)
	var ember: EmberPlayer = player()
	if ember == null:
		return
	_tick_kit(ember)
	_tick_flue(ember)
	_tick_feather(ember)
	_tick_sails(delta)
	_tick_dry(ember)
	_tick_works(delta)
	_tick_weather(delta)
	_tick_open(ember)
	_tick_harp(ember, delta)


func _physics_process(_delta: float) -> void:
	pass
