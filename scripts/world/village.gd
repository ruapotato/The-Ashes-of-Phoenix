class_name Village
extends Outdoor
## Hearthvale - Ember's home. A ring of round thatched huts around the Roost, the great ember tree.
## North: the path to Northvale (the watchman wants you armed first).
## East: the gorge and its broken bridge - only wings will get you across to Sunreach Field.

const ROOST := Vector2(0, -10)
const POND := Vector2(21, 15)
const SHRINE := Vector2(-28, -22)
const HUTS: Array = [[-13.0, 10.0, 0.9, 1.0], [14.0, 5.0, -2.2, 1.15], [-19.0, -5.0, 1.3, 0.95], [17.0, -13.0, -1.2, 1.0], [-7.0, 25.0, 2.85, 1.1], [9.0, 24.0, -2.75, 0.9]]

var _plaster: ShaderMaterial
var _timber: ShaderMaterial
var _gold: ShaderMaterial
var _scattering := false
var leaves: MultiMesh          # the Roost's fallen leaves, each seated on the ground under it
var works: VillageBuild        # doors, roofs, the well, the pond, the courses, the north gate (village_build.gd)

## Set by whoever sends Ember back here, when the place she left has more than one way out.
static var arrival := ""


func _init() -> void:
	size = 190.0
	res = 120
	kill_y = -14.0
	setup(31)
	_plaster = Mats.toon(Color(0.93, 0.86, 0.72), {"outline": 0.02, "grain": 0.16, "grain_scale": 3.0, "shade_soft": 0.08})
	_timber = Mats.toon(Color(0.42, 0.27, 0.16), {"outline": 0.015, "grain": 0.35, "grain_scale": 6.0})
	_gold = Mats.toon(Color(1.0, 0.72, 0.2), {"spec": 0.8, "emission": Color(0.3, 0.15, 0.0), "outline": 0.012})
	build_terrain()
	build_grass(62.0, 8.0)
	scatter(74.0, 70, 26, 60)
	flowers(48.0, 600)
	add_to_group("swim_area")
	water_zones.append([POND, 7.3, VillageBuild.WATER_Y])
	water(Vector3(POND.x, VillageBuild.WATER_Y, POND.y), 7.3)
	for i in HUTS.size():
		_hut(i)
	_roost()
	_shrine()
	_bridge()
	_people()
	_details()
	# the north road ends at a gate, not at a line in the grass: see VillageBuild._gate
	works = VillageBuild.new(self)
	add_child(works)
	exit_to("field", 72.0, 0.0, 6.0)
	# daily life, errands, the old high span back over the gorge (scripts/world/world_village.gd)
	set_meta("world_from", get_child_count())
	if not GameState.bare:
		add_child(WorldVillage.new(self))
		add_child(HollowDoor.new(self))
		add_child(GorgeStair.new(self))
		add_child(AfterVillage.new(self))
	# MOUNT begin
	EarwigRanch.place_notice(self, 30.0, 4.2, PI)      # a notice on the bridge road, pointing riders at the ranch
	# MOUNT end


func spawn_for(prev: String) -> Array:
	var back: Array = works.spawn(prev)
	if not back.is_empty():
		return back
	match prev:
		"hollow":
			return [ground(0, VillageBuild.GATE_Z + 4.0) + Vector3(0, 0.3, 0), 0.0]      # just inside the gate, walking away from it
		"gorge":
			return GorgeStair.way_out(self)
		"afterhall":
			return AfterVillage.way_out(self)
		"thehollow":
			return [ground(6.4, -4.4) + Vector3(0, 0.3, 0), 0.85]      # beside the split root
		"field":
			return [ground(61.5, 0) + Vector3(0, 0.3, 0), -PI / 2.0]      # the far side of the gorge: the old high span leads home
	# a new day starts on the path outside her own door, looking across the plaza at the Roost
	return [ground(-8.0, 10.2) + Vector3(0, 0.3, 0), atan2(ROOST.x + 8.0, ROOST.y - 10.2)]


func height_at(x: float, z: float) -> float:
	var gorge: float = WorldChasm.cut(x, z)
	return land_at(x, z) if gorge <= 0.0 else lerpf(land_at(x, z), WorldChasm.FLOOR, gorge)


## The lie of the land with the gorge not yet cut into it (WorldChasm builds its rim on this).
func land_at(x: float, z: float) -> float:
	return BarrowMouth.cut(x, z, land_base(x, z))


## ...and with the barrow's passage not yet dug into the hill either (BarrowMouth lays its turf by this).
func land_base(x: float, z: float) -> float:
	var d: float = Vector2(x, z).length()
	var pond: float = Vector2(x - POND.x, z - POND.y).length()
	var h: float = noise.get_noise_2d(x, z) * 3.0 * smoothstep(22.0, 48.0, d) * smoothstep(7.6, 12.0, pond)      # level banks round the pond
	var north: float = (1.0 - smoothstep(5.0, 11.0, absf(x))) * smoothstep(0.0, -30.0, z)
	var east: float = (1.0 - smoothstep(7.0, 13.0, absf(z))) * smoothstep(0.0, 30.0, x)
	h += pow(smoothstep(52.0, 78.0, d), 1.5) * 26.0 * (1.0 - maxf(north, east))
	h *= 1.0 - maxf(north, east) * 0.8
	# the shrine hill, the pond bed, the rise to the bridge and the gorge beyond it
	h += 6.5 * exp(-maxf(0.0, Vector2(x - SHRINE.x, z - SHRINE.y).length_squared() - 15.0) / 84.0)      # level on top, for the shrine to stand on
	# the pond is a proper basin: a shelving bank, then deep enough in the middle to swim and dive
	h = lerpf(h, VillageBuild.POND_BED, 1.0 - smoothstep(2.2, 6.9, pond))
	h += 1.6 * smoothstep(28.0, 42.0, x) * (1.0 - smoothstep(44.0, 45.0, x)) * east
	return h


func path_at(x: float, z: float) -> float:
	var plaza: float = 1.0 - smoothstep(8.0, 11.0, Vector2(x, z - 2.0).length())
	# the north road straightens as it comes up to the gate
	var north: float = (1.0 - smoothstep(1.4, 2.8, absf(x + sin(z * 0.12) * 1.5 * smoothstep(-60.0, -46.0, z)))) * smoothstep(4.0, -4.0, z)
	var east: float = (1.0 - smoothstep(1.4, 2.8, absf(z + sin(x * 0.12) * 1.2))) * smoothstep(-2.0, 6.0, x) * (1.0 - smoothstep(43.0, 45.0, x) * (1.0 - smoothstep(54.0, 56.0, x)))
	var p: float = maxf(plaza, maxf(north, east))
	for hut: Array in HUTS:
		# a footpath from each door toward the plaza
		var door := Vector2(float(hut[0]) + sin(float(hut[2])) * 3.6, float(hut[1]) + cos(float(hut[2])) * 3.6)
		var a: Vector2 = door
		var b := Vector2(0, 2)
		var t: float = clampf((Vector2(x, z) - a).dot(b - a) / (b - a).length_squared(), 0.0, 1.0)
		p = maxf(p, 1.0 - smoothstep(0.7, 1.6, (Vector2(x, z) - (a + (b - a) * t)).length()))
	return p


## The ground is left open round the well shaft (VillageBuild paves over the gap).
func terrain_hole(x: float, z: float) -> bool:
	if WorldChasm.cut(x, z) > 0.0:
		return true          # the gorge has walls of its own (WorldChasm)
	return absf(x - VillageBuild.WELL.x) < 0.3 and absf(z - VillageBuild.WELL.y) < 0.3


## A ledge down the gorge is not somewhere to be put back on.
func safe_ground(p: Vector3) -> bool:
	return WorldChasm.cut(p.x, p.z) < 0.5 or p.y > land_at(p.x, p.z) - 1.5


func growable(x: float, z: float) -> bool:
	if Vector2(x - POND.x, z - POND.y).length() < 8.2 or Vector2(x - ROOST.x, z - ROOST.y).length() < 4.0:
		return false
	if WorldChasm.near(x, z, 1.0) or not BarrowMouth.clear(x, z) or Vector2(x - SHRINE.x, z - SHRINE.y).length() < 4.4:
		return false
	if _scattering and not VillageBuild.clear(x, z):
		return false          # trees, rocks and bushes keep off what is built (grass and flowers need not)
	for hut: Array in HUTS:
		if Vector2(x - float(hut[0]), z - float(hut[1])).length() < 3.6 * float(hut[3]) + 0.6:
			return false
	return WorldVillage.clear(x, z)


# ---------------------------------------------------------------- buildings

## A round hut. What it looks like is whoever lives there: see VillageHomes. The roof is solid too (VillageBuild._huts).
func _hut(i: int) -> void:
	var h: Array = HUTS[i]
	var hut := solid(ground(h[0], h[1]) - Vector3(0, 0.15, 0))
	hut.name = "Hut%d" % i
	hut.rotation.y = h[2]
	hut.scale = Vector3.ONE * float(h[3])
	rng.randi()          # (one throw a hut, as there always was: what grows after them stays where it is)
	VillageHomes.build(self, i, hut)
	cylinder_collider(hut, 3.0, 3.0)


## The Roost: an ancient ember tree where the true phoenixes nest, and where the elder keeps watch.
func _roost() -> void:
	var base: Vector3 = ground(ROOST.x, ROOST.y)
	var tree_body := solid(base - Vector3(0, 0.3, 0))
	var pts := MeshKit.bezier(Vector3.ZERO, Vector3(0.6, 5, 0), Vector3(-1.0, 9, 0.6), Vector3(0.4, 14, 0), 10)
	var radii: Array = []
	for k in pts.size():
		radii.append(lerpf(2.6, 0.9, float(k) / (pts.size() - 1)) * (1.3 if k == 0 else 1.0))
	part(tree_body, MeshKit.tube(pts, radii, 14), _trunk_mat)
	for k in 7:
		var a: float = TAU * k / 7.0
		var root := MeshKit.bezier(Vector3(sin(a) * 1.8, 1.4, cos(a) * 1.8), Vector3(sin(a) * 3.0, 0.8, cos(a) * 3.0), Vector3(sin(a) * 4.2, 0.3, cos(a) * 4.2), Vector3(sin(a) * 5.6, -0.3, cos(a) * 5.6), 6)
		part(tree_body, MeshKit.tube(root, [0.7, 0.6, 0.5, 0.4, 0.3, 0.2, 0.1], 8), _trunk_mat)
	var ember_leaves: Array[ShaderMaterial] = [_leaf_mats[0], _leaf_mats[1], _leaf_mats[2]]
	for k in 16:
		var a: float = rng.randf() * TAU
		var r: float = rng.randf_range(0.0, 7.5)
		var sc: float = rng.randf_range(3.0, 5.2)
		part(tree_body, _canopy[k % _canopy.size()], ember_leaves[k % 3], Vector3(sin(a) * r, 13.5 + rng.randf_range(-2.0, 3.5), cos(a) * r), Vector3(sc, sc * 0.75, sc), Vector3(0, rng.randf() * TAU, 0))
		leaf_collider(tree_body, (tree_body.get_child(tree_body.get_child_count() - 1) as Node3D).position, sc)
	cylinder_collider(tree_body, 2.6, 10.0)
	# the nest: a woven ring with a glowing egg
	part(tree_body, MeshKit.ring(1.5, 1.5, Vector2(0.4, 0.3), 24), _timber, Vector3(0.4, 15.0, 0))
	part(tree_body, ball, Mats.toon(Color(1.0, 0.8, 0.4), {"emission": Color(2.4, 1.2, 0.3), "outline": 0.0}), Vector3(0.4, 15.4, 0), Vector3(0.6, 0.8, 0.6))
	var glow := OmniLight3D.new()
	glow.light_color = Color(1.0, 0.6, 0.25)
	glow.light_energy = 3.0
	glow.omni_range = 22.0
	glow.position = base + Vector3(0, 9, 3)
	add_child(glow)
	for k in 4:
		var a: float = TAU * k / 4.0 + 0.6
		var b := TruePhoenix.new()
		b.position = ground(ROOST.x + sin(a) * 7.0, ROOST.y + cos(a) * 7.0) + Vector3(0, 0.2, 0)
		add_child(b)


## The hill shrine. The Emberblade waits under it, in the barrow (scripts/world/barrow.gd).
func _shrine() -> void:
	var top: Vector3 = ground(SHRINE.x, SHRINE.y)
	var stone := Mats.toon(Color(0.66, 0.60, 0.55), {"outline": 0.02, "tile_size": 0.9, "grain": 0.25, "grain_scale": 1.8, "moss_amount": 1.0, "shade_soft": 0.06})
	var slab := Mats.toon(Color(0.62, 0.57, 0.52), {"outline": 0.012, "grain": 0.3, "grain_scale": 3.0})
	var s := solid(top - Vector3(0, 0.25, 0))
	# the floor, on two courses of footing that go down into the hill on every side
	part(s, MeshKit.column([[-2.4, 3.8, 3.8], [0.0, 3.5, 3.5], [0.35, 3.3, 3.3], [0.5, 3.2, 3.2]], 24), stone)
	part(s, MeshKit.column([[-3.0, 4.75, 4.75], [0.22, 4.45, 4.45], [0.34, 4.25, 4.25]], 24), stone)
	cylinder_collider(s, 3.3, 0.5)
	WorldProps.cyl(s, 4.35, 3.34, Vector3(0, -3.0, 0))
	for k in 6:
		var a: float = TAU * k / 6.0 + 0.5
		var hgt: float = [3.2, 3.2, 1.5, 3.2, 2.2, 3.2][k]
		var col := solid(top + Vector3(sin(a) * 2.7, 0.2, cos(a) * 2.7))
		part(col, MeshKit.column([[0.0, 0.34, 0.34], [0.2, 0.26, 0.26], [hgt - 0.2, 0.24, 0.24], [hgt, 0.32, 0.30]], 10), stone)
		cylinder_collider(col, 0.3, hgt)
	# what has slid off it lies half sunk in the turf: drums of the short pillars, and boulders the footing was set among
	var fallen := solid(Vector3.ZERO)
	for e: Array in [[2.9, 5.6, 1.35, 0.3], [2.2, 6.9, 0.9, 1.1], [4.4, 5.5, 1.0, 2.0]]:
		var q := Vector2(SHRINE.x + sin(e[0]) * float(e[1]), SHRINE.y + cos(e[0]) * float(e[1]))
		var at := Vector3(q.x, surface_y(q.x, q.y) - 0.28, q.y)
		part(fallen, MeshKit.column([[-float(e[2]) * 0.5, 0.25, 0.25], [float(e[2]) * 0.5, 0.24, 0.24]], 10), stone, at, Vector3.ONE, Vector3(PI * 0.5 + 0.12, e[3], 0))
	for k2 in 13:
		var a2: float = TAU * k2 / 13.0 + 0.25 * sin(k2 * 2.0)
		if absf(angle_difference(a2, atan2(4.5, -2.0))) < 0.45:
			continue                       # (the steps come up here)
		var r: float = 4.65 + 0.35 * absf(sin(k2 * 1.7))
		var p2 := Vector2(SHRINE.x + sin(a2) * r, SHRINE.y + cos(a2) * r)
		var big: float = 0.32 + 0.34 * absf(sin(k2 * 2.9))
		part(fallen, _rock_meshes[k2 % 4], _rock_mat, Vector3(p2.x, surface_y(p2.x, p2.y) - big * 0.12, p2.y), Vector3(big * 1.35, big, big * 1.1), Vector3(0, k2 * 1.3, 0))
	# the Emberblade is not up here: an empty plinth says where it went (VillageBuild._shrine, Barrow)
	# worn steps climbing the hill from the village side, each a deep block let into the slope
	var way: Array[Vector3] = shrine_steps()
	var tread := solid(Vector3.ZERO)
	for k3 in way.size():
		var p: Vector3 = way[k3]
		var next: Vector3 = way[mini(k3 + 1, way.size() - 1)] - way[maxi(k3 - 1, 0)]
		var y: float = surface_y(p.x, p.z)
		part(tread, MeshKit.round_box(Vector3(1.15 + 0.30 * absf(sin(k3 * 2.1)), 0.75, 0.62 + 0.12 * sin(k3 * 1.3)), 0.08, 0.06, k3 + 3), slab, Vector3(p.x, y - 0.30, p.z), Vector3.ONE, Vector3(0, atan2(next.x, next.z) + 0.16 * sin(k3 * 2.7), 0))


## Where the steps up the shrine hill lie: from the edge of its floor, round the barrow's shoulder, to the village.
static func shrine_steps() -> Array[Vector3]:
	var out: Array[Vector3] = []
	var pts: PackedVector3Array = MeshKit.bezier(Vector3(SHRINE.x + 4.1, 0, SHRINE.y - 1.9), Vector3(-19.5, 0, -26.0), Vector3(-14.5, 0, -19.5), Vector3(-9.6, 0, -13.2), 80)
	var gone := 0.0
	for k in range(1, pts.size()):
		gone += pts[k].distance_to(pts[k - 1])
		if gone >= 0.86:
			gone = 0.0
			out.append(pts[k])
	return out


## The old bridge over the gorge. The middle fell long ago.
func _bridge() -> void:
	var y: float = height_at(43.0, 0.0) + 0.1
	var west := solid(Vector3(0, y, 0))
	var far_y: float = height_at(56.0, 0.0) + 0.1
	var east := solid(Vector3(0, far_y, 0))
	for k in 9:
		block(west, Vector3(0.95, 0.16, 3.0), Vector3(37.0 + k * 1.02, 0, rng.randf_range(-0.05, 0.05)), _timber, Vector3(0, rng.randf_range(-0.03, 0.03), rng.randf_range(-0.02, 0.02)))
	for k in 4:
		block(east, Vector3(0.95, 0.16, 3.0), Vector3(53.4 + k * 1.02, 0, 0), _timber, Vector3(0, rng.randf_range(-0.04, 0.04), 0))
	# a couple of planks still dangle over the drop
	block(west, Vector3(0.95, 0.16, 3.0), Vector3(46.3, -0.5, 0.2), _timber, Vector3(0, 0.1, -0.5), false)
	for side: Array in [[west, [37.0, 41.0, 45.2]], [east, [53.4, 56.4]]]:
		for px: float in side[1]:
			for sz: float in [-1.6, 1.6]:
				part(side[0], MeshKit.column([[-0.6, 0.11, 0.11], [1.3, 0.09, 0.09]], 8), _timber, Vector3(px, 0, sz))
	for sz: float in [-1.6, 1.6]:
		part(west, MeshKit.tube(PackedVector3Array([Vector3(37.0, 1.2, sz), Vector3(39.0, 1.0, sz), Vector3(41.0, 1.2, sz), Vector3(43.1, 1.0, sz), Vector3(45.2, 1.2, sz), Vector3(46.8, 0.2, sz)]), [0.035, 0.035, 0.035, 0.035, 0.035, 0.03], 6), Mats.toon(Color(0.75, 0.62, 0.40), {"outline": 0.008}))
	# the gorge itself: rim, strata, mist, the waterfall, what hangs from the stubs (world_chasm.gd)
	add_child(WorldChasm.new(self))
	signpost(34.5, 3.4, -0.9, "EAST: Sunreach Field.\n\nThe bridge is broken. Please do NOT try to jump across.\n(Someone has added: \"unless you can fly.\")")


func _people() -> void:
	villager(0.0, -4.0, 0.0, {"robe": Color(0.62, 0.12, 0.10), "hair": Color(0.9, 0.9, 0.86), "beard": true, "staff": true, "hat": "crest", "scale": 1.15}, [
		func() -> String:
			if GameState.flags.get("pyre_open", false):
				return "Elder Cael: \"So now you've seen two paintings, and the same girl is in both of them. I think I know who she is, but you need to remember that for yourself. The next place to look is up the mountain, at Mount Pyre.\""
			if GameState.has_item("wand"):
				return "Elder Cael: \"You found the Sunstone Wand. I hoped you would. The village feels warmer already, but I think something under the tree has noticed it too. Please be quick, and be careful.\""
			if GameState.has_item("phoenix_plume"):
				return "Elder Cael: \"The Sanctum opened for you. In all my life, it has never opened for anyone else. Now you can glide across the gorge to Sunreach Field. There are more places like it out there, and I think they're waiting for you.\""
			if GameState.has_item("emberblade"):
				return "Elder Cael: \"That sword looks right on you. Now get a shield from Orra, then go north to the Sanctum. It will ask you a riddle about phoenixes, so think about how a phoenix lives and dies.\""
			if not GameState.flag("barrow_hint"):
				GameState.set_objective("Climb to the hill shrine, west of the Roost, and learn where the old blade is kept")
			return "Elder Cael: \"Good morning, Ember. The phoenixes couldn't sleep last night, and the old gate in Northvale is glowing again. I think someone needs to go and look, and I think it has to be you.\"\n\nElder Cael: \"Go up to the hill shrine first, west of here. It will tell you where to find the old sword. You'll need a shield too, and Orra sells one. If you're short of sunstones, look around the village, up high and down low.\"",
	])
	# the watchman keeps the north gate (VillageBuild._gate); Smith Orra keeps shop indoors (Interior, "smithy")
	villager(15.5, 10.5, -1.6, {"robe": Color(0.34, 0.58, 0.38), "hair": Color(0.85, 0.55, 0.20)}, [
		"Maren: \"Please don't hurt the phoenixes, dear. If you hit one too often, the whole flock will come after you.\"",
		"Maren: \"My gran told me the Roost was only a little tree when she was young. Now look at it! You can climb a long way up it these days.\"",
	])
	villager(-16.0, -1.0, 1.5, {"robe": Color(0.70, 0.52, 0.22), "hair": Color(0.15, 0.10, 0.10), "scale": 0.8}, [
		"Pip: \"I threw a rock at a phoenix once, and then all of them chased me! I'm never doing that again.\"",
		"Pip: \"Is it true that you can talk to birds? Can you teach me?\"",
	])
	villager(24.0, 6.0, 2.6, {"robe": Color(0.42, 0.30, 0.55), "hair": Color(0.55, 0.50, 0.48), "hat": "straw"}, [
		"Old Tolle: \"I used to fish in Mirrormere, the big lake past the field. Then the bridge broke, and I can't get there anymore. So now I fish here in the pond.\"",
		"Old Tolle: \"The fish in this pond are tiny. I still come out every day, though. It's peaceful.\"",
	])
	villager(-10.0, 22.0, 0.6, {"robe": Color(0.78, 0.36, 0.42), "hair": Color(0.30, 0.18, 0.30)}, [
		"Ysolde: \"Your hair looks brighter lately, Ember. Everyone has noticed. Are you feeling all right?\"",
	])


func _details() -> void:
	for p: Vector2 in [Vector2(6, 9), Vector2(-7, 8), Vector2(7, -3), Vector2(-7, -3), Vector2(0, 13), Vector2(3, -30), Vector2(26, 2.5), Vector2(-16.0, -15.6)]:
		lantern(p.x, p.y)
	signpost(3.6, -18.0, 0.3, "NORTH: the gate to Northvale and the Sanctum.\nWEST: the hill shrine.\nEAST: the gorge.")
	signpost(-11.7, 14.7, 2.4, "Ember's house.\n(Someone has painted underneath: \"Birds, please stay off the roof.\")")
	# fences
	var rail := Mats.toon(Color(0.52, 0.36, 0.22), {"outline": 0.01, "grain": 0.35, "grain_scale": 7.0})
	for run: Array in [[Vector2(4, -22), Vector2(4, -62)], [Vector2(-4, -22), Vector2(-4, -62)], [Vector2(12, 14), Vector2(12, 20)], [Vector2(-20, 6), Vector2(-26, 14)]]:
		var a: Vector2 = run[0]
		var b: Vector2 = run[1]
		var n: int = int(a.distance_to(b) / 2.2)
		var prev := Vector3.ZERO
		for k in n + 1:
			var q: Vector2 = a.lerp(b, float(k) / n)
			var g: Vector3 = ground(q.x, q.y)
			part(self, MeshKit.column([[-0.2, 0.08, 0.08], [1.0, 0.07, 0.07]], 6), rail, g)
			if k > 0:
				for hgt: float in [0.45, 0.85]:
					part(self, MeshKit.tube(PackedVector3Array([prev + Vector3(0, hgt, 0), g + Vector3(0, hgt + rng.randf_range(-0.04, 0.04), 0)]), [0.045, 0.045], 6), rail)
				WorldProps.collider(solid((prev + g) * 0.5), Vector3(0.14, 1.15, prev.distance_to(g) + 0.1), Vector3(0, 0.4, 0), Vector3(0, atan2(g.x - prev.x, g.z - prev.z), 0))
			prev = g
	# barrels by the huts (the well in the plaza is VillageBuild._well)
	var barrel := MeshKit.column([[0.0, 0.30, 0.30], [0.4, 0.38, 0.38], [0.8, 0.30, 0.30]], 12)
	for p: Vector2 in [Vector2(-9.8, 7.6), Vector2(-9.0, 7.0), Vector2(17.6, 8.2), Vector2(-15.5, -8.5), Vector2(20.4, -15.6), Vector2(21.1, -14.9), Vector2(12.6, 27.4)]:
		var b := solid(ground(p.x, p.y))
		part(b, barrel, _timber)
		part(b, MeshKit.ring(0.37, 0.37, Vector2(0.025, 0.02), 16), _gold, Vector3(0, 0.4, 0))
		cylinder_collider(b, 0.36, 0.8)
	var cage := CagedPhoenix.new("village")
	cage.position = ground(-34.0, 8.0)
	add_child(cage)
	signpost(-29.0, 9.5, 1.2, "Someone has scratched a message into the post:\n\nTHEY CAME IN THE NIGHT AND TOOK THE BIRDS THAT COULDN'T FLY AWAY.")


# ---------------------------------------------------------------- what grows, and what has fallen

func scatter(extent: float, trees: int, rocks: int, bushes: int) -> void:
	_scattering = true
	super.scatter(extent, trees, rocks, bushes)
	_scattering = false


## The height of the ground as it is drawn and walked on: the terrain mesh is flat between its grid points,
## so on a slope it lies a little under (or over) what height_at says.
func surface_y(x: float, z: float) -> float:
	var fx: float = clampf((x / size + 0.5) * res, 0.0, res - 0.001)
	var fz: float = clampf((z / size + 0.5) * res, 0.0, res - 0.001)
	var i: int = int(floor(fx))
	var j: int = int(floor(fz))
	var u: float = fx - i
	var w: float = fz - j
	var x0: float = (float(i) / res - 0.5) * size
	var x1: float = (float(i + 1) / res - 0.5) * size
	var z0: float = (float(j) / res - 0.5) * size
	var z1: float = (float(j + 1) / res - 0.5) * size
	if u + w <= 1.0:
		var h00: float = height_at(x0, z0)
		return h00 + u * (height_at(x1, z0) - h00) + w * (height_at(x0, z1) - h00)
	var h11: float = height_at(x1, z1)
	return h11 + (1.0 - u) * (height_at(x0, z1) - h11) + (1.0 - w) * (height_at(x1, z0) - h11)


## Hearthvale's flowers stand on stems that reach the ground (a bare rosette at grass height reads as a leaf
## hung in the air), and the leaves the Roost has dropped lie flat, each on the ground under it.
func flowers(extent: float, per_colour: int = 700) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 6:
		var a0: float = TAU * k / 6.0
		var a1: float = TAU * (k + 0.5) / 6.0
		var a2: float = TAU * (k + 1.0) / 6.0
		for v: Vector3 in [Vector3(0, 0.26, 0), Vector3(cos(a0) * 0.04, 0.26, sin(a0) * 0.04), Vector3(cos(a1) * 0.09, 0.285, sin(a1) * 0.09),
				Vector3(0, 0.26, 0), Vector3(cos(a1) * 0.09, 0.285, sin(a1) * 0.09), Vector3(cos(a2) * 0.04, 0.26, sin(a2) * 0.04)]:
			st.set_normal(Vector3.UP)
			st.add_vertex(v)
	var head: ArrayMesh = st.commit()
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 3:
		var b0: float = TAU * k / 3.0
		var b1: float = TAU * (k + 1.0) / 3.0
		var n := Vector3(cos((b0 + b1) * 0.5), 0, sin((b0 + b1) * 0.5))
		for v: Vector3 in [Vector3(cos(b0) * 0.012, -0.05, sin(b0) * 0.012), Vector3(cos(b1) * 0.012, -0.05, sin(b1) * 0.012), Vector3(cos(b1) * 0.008, 0.265, sin(b1) * 0.008),
				Vector3(cos(b0) * 0.012, -0.05, sin(b0) * 0.012), Vector3(cos(b1) * 0.008, 0.265, sin(b1) * 0.008), Vector3(cos(b0) * 0.008, 0.265, sin(b0) * 0.008)]:
			st.set_normal(n)
			st.add_vertex(v)
	# two small leaves at the foot of the stem
	for sx: float in [-1.0, 1.0]:
		for v: Vector3 in [Vector3(0, 0.05, 0), Vector3(sx * 0.07, 0.11, 0.025), Vector3(sx * 0.07, 0.10, -0.025)]:
			st.set_normal(Vector3.UP)
			st.add_vertex(v)
	var stem: ArrayMesh = st.commit()
	var all: Array[Transform3D] = []
	for col: Color in [Color(1.0, 0.85, 0.25), Color(1.0, 0.45, 0.20), Color(0.98, 0.96, 0.92), Color(0.75, 0.45, 0.95)]:
		var xf: Array[Transform3D] = []
		var cx: float = 0.0
		var cz: float = 0.0
		for i in per_colour:
			if i % 14 == 0:
				cx = rng.randf_range(-extent, extent)
				cz = rng.randf_range(-extent, extent)
			else:
				cx += rng.randf_range(-1.6, 1.6)
				cz += rng.randf_range(-1.6, 1.6)
			if not growable(cx, cz) or path_at(cx, cz) > 0.3:
				continue
			var sc: float = rng.randf_range(0.8, 1.5)
			xf.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(sc, sc, sc)), Vector3(cx, surface_y(cx, cz), cz)))
		all.append_array(xf)
		var fm := StandardMaterial3D.new()
		fm.albedo_color = col
		fm.cull_mode = BaseMaterial3D.CULL_DISABLED
		fm.emission_enabled = true
		fm.emission = col * 0.25
		_strewn(head, xf, fm).name = "Flowers"
	var green := StandardMaterial3D.new()
	green.albedo_color = Color(0.30, 0.52, 0.18)
	green.cull_mode = BaseMaterial3D.CULL_DISABLED
	_strewn(stem, all, green).name = "FlowerStems"
	# the Roost's leaves: a lobed blade lying on the ground, tipped to the slope it lies on
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rim: Array[Vector3] = []
	for k in 10:
		var a: float = TAU * k / 10.0
		var r: float = (0.15 if k % 2 == 0 else 0.065) * (1.25 if k == 0 else 1.0)
		rim.append(Vector3(sin(a) * r * 0.8, 0.0, cos(a) * r))
	for k in 10:
		for v: Vector3 in [Vector3.ZERO, rim[k], rim[(k + 1) % 10]]:
			st.set_normal(Vector3.UP)
			st.add_vertex(v)
	var leaf: ArrayMesh = st.commit()
	var lr := RandomNumberGenerator.new()
	lr.seed = 913
	var lx: Array[Transform3D] = []
	var lc: Array[Color] = []
	while lx.size() < 260:
		var a2: float = lr.randf() * TAU
		var d: float = 2.7 + pow(lr.randf(), 1.6) * 9.5
		var x: float = ROOST.x + sin(a2) * d
		var z: float = ROOST.y + cos(a2) * d
		var yaw: float = lr.randf() * TAU
		var sc2: float = lr.randf_range(0.8, 1.5)
		var tint: Color = [Color(0.92, 0.36, 0.08), Color(0.80, 0.16, 0.08), Color(0.98, 0.62, 0.12)][lr.randi() % 3]
		if not VillageBuild.clear_of_built(x, z):
			continue
		var y: float = surface_y(x, z)
		var up := Vector3(surface_y(x - 0.3, z) - surface_y(x + 0.3, z), 0.6, surface_y(x, z - 0.3) - surface_y(x, z + 0.3)).normalized()
		var side: Vector3 = up.cross(Vector3(sin(yaw), 0, cos(yaw))).normalized()
		lx.append(Transform3D(Basis(side, up, side.cross(up)).scaled(Vector3(sc2, sc2, sc2)), Vector3(x, y + 0.02, z)))
		lc.append(tint)
	var lm := StandardMaterial3D.new()
	lm.vertex_color_use_as_albedo = true
	lm.cull_mode = BaseMaterial3D.CULL_DISABLED
	lm.roughness = 0.9
	var lmi: MultiMeshInstance3D = _strewn(leaf, lx, lm, lc)
	lmi.name = "RoostLeaves"
	leaves = lmi.multimesh


func _strewn(mesh: Mesh, xf: Array[Transform3D], mat: Material, colours: Array[Color] = []) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = not colours.is_empty()
	mm.mesh = mesh
	mm.instance_count = xf.size()
	for i in xf.size():
		mm.set_instance_transform(i, xf[i])
		if not colours.is_empty():
			mm.set_instance_color(i, colours[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)
	return mmi
