class_name Village
extends Outdoor
## Hearthvale - Ember's home. A ring of round thatched huts around the Roost, the great ember tree.
## North: the path to Northvale (the watchman wants you armed first).
## East: the gorge and its broken bridge - only wings will get you across to Sunreach Field.

const ROOST := Vector2(0, -10)
const POND := Vector2(21, 15)
const SHRINE := Vector2(-28, -22)
const HUTS: Array = [[-13.0, 10.0, 0.9, 1.0], [14.0, 5.0, -2.2, 1.15], [-19.0, -5.0, 1.3, 0.95], [17.0, -13.0, -1.2, 1.0], [-7.0, 25.0, 0.4, 1.1], [9.0, 24.0, -0.5, 0.9]]

var _plaster: ShaderMaterial
var _timber: ShaderMaterial
var _gold: ShaderMaterial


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
	water(Vector3(POND.x, -0.35, POND.y), 7.5)
	for h: Array in HUTS:
		_hut(h[0], h[1], h[2], h[3])
	_roost()
	_shrine()
	_bridge()
	_people()
	_details()
	exit_to("hollow", 0.0, -56.0, 5.0, "emberblade", "\"Hold there, Ember!\" the watchman calls. \"Things with teeth have been crawling out of Northvale. Nobody goes north without a blade - there's an old one in the hill shrine, west of the Roost.\"")
	exit_to("field", 72.0, 0.0, 6.0)
	# daily life, errands, the old high span back over the gorge (scripts/world/world_village.gd)
	set_meta("world_from", get_child_count())
	if not GameState.bare:
		add_child(WorldVillage.new(self))
	# MOUNT begin
	EarwigRanch.place_notice(self, 30.0, 4.2, PI)      # a notice on the bridge road, pointing riders at the ranch
	# MOUNT end


func spawn_for(prev: String) -> Array:
	match prev:
		"hollow":
			return [ground(0, -47) + Vector3(0, 0.3, 0), 0.0]
		"field":
			return [ground(61.5, 0) + Vector3(0, 0.3, 0), -PI / 2.0]      # the far side of the gorge: the old high span leads home
	return [ground(-7.5, 15.5) + Vector3(0, 0.3, 0), 2.6]


func height_at(x: float, z: float) -> float:
	var d: float = Vector2(x, z).length()
	var h: float = noise.get_noise_2d(x, z) * 3.0 * smoothstep(22.0, 48.0, d)
	var north: float = (1.0 - smoothstep(5.0, 11.0, absf(x))) * smoothstep(0.0, -30.0, z)
	var east: float = (1.0 - smoothstep(7.0, 13.0, absf(z))) * smoothstep(0.0, 30.0, x)
	h += pow(smoothstep(52.0, 78.0, d), 1.5) * 26.0 * (1.0 - maxf(north, east))
	h *= 1.0 - maxf(north, east) * 0.8
	# the shrine hill, the pond bed, the rise to the bridge and the gorge beyond it
	h += 6.5 * exp(-Vector2(x - SHRINE.x, z - SHRINE.y).length_squared() / 84.0)
	h -= 1.8 * exp(-Vector2(x - POND.x, z - POND.y).length_squared() / 22.0)
	h += 1.6 * smoothstep(28.0, 42.0, x) * (1.0 - smoothstep(44.0, 45.0, x)) * east
	var gorge: float = 1.0 - smoothstep(4.2, 5.6, absf(x - 49.5))
	return lerpf(h, -24.0, gorge)


func path_at(x: float, z: float) -> float:
	var plaza: float = 1.0 - smoothstep(8.0, 11.0, Vector2(x, z - 2.0).length())
	var north: float = (1.0 - smoothstep(1.4, 2.8, absf(x + sin(z * 0.12) * 1.5))) * smoothstep(4.0, -4.0, z)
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


func growable(x: float, z: float) -> bool:
	if Vector2(x - POND.x, z - POND.y).length() < 8.2 or Vector2(x - ROOST.x, z - ROOST.y).length() < 4.0:
		return false
	if absf(x - 49.5) < 6.5:
		return false
	for hut: Array in HUTS:
		if Vector2(x - float(hut[0]), z - float(hut[1])).length() < 3.6 * float(hut[3]) + 0.6:
			return false
	return WorldVillage.clear(x, z)


# ---------------------------------------------------------------- buildings

## Round wattle hut with a deep conical thatch, a timber door and glowing round windows.
func _hut(x: float, z: float, yaw: float, s: float) -> void:
	var hut := solid(ground(x, z) - Vector3(0, 0.15, 0))
	hut.rotation.y = yaw
	hut.scale = Vector3.ONE * s
	part(hut, MeshKit.column([[0.0, 2.75, 2.75], [0.25, 2.9, 2.9], [1.3, 2.95, 2.95], [2.5, 2.75, 2.75]], 20), _plaster)
	var thatch_col: Color = [Color(0.80, 0.62, 0.28), Color(0.74, 0.50, 0.24), Color(0.68, 0.58, 0.32)][rng.randi() % 3]
	var thatch := Mats.toon(thatch_col, {"color2": thatch_col.darkened(0.35), "gradient": 1.0, "outline": 0.025, "grain": 0.45, "grain_scale": 5.0, "shade_soft": 0.1})
	part(hut, MeshKit.column([[2.2, 3.75, 3.75], [2.55, 3.55, 3.55], [3.6, 2.4, 2.4], [4.7, 1.2, 1.2], [5.5, 0.35, 0.35], [5.9, 0.05, 0.05]], 20), thatch)
	part(hut, MeshKit.ring(3.72, 3.72, Vector2(0.16, 0.14), 28), Mats.toon(thatch_col.darkened(0.3), {"outline": 0.02, "grain": 0.4, "grain_scale": 6.0}), Vector3(0, 2.25, 0))
	for k in 8:
		var a: float = TAU * k / 8.0 + 0.2
		part(hut, MeshKit.column([[0.0, 0.13, 0.13], [2.6, 0.11, 0.11]], 6), _timber, Vector3(sin(a) * 2.93, 0, cos(a) * 2.93))
	# door (faces local +Z) under a little porch roof
	block(hut, Vector3(1.05, 1.9, 0.18), Vector3(0, 0.95, 2.92), Mats.toon(Color(0.36, 0.20, 0.11), {"outline": 0.015, "grain": 0.35, "grain_scale": 7.0}), Vector3.ZERO, false)
	block(hut, Vector3(1.35, 0.16, 0.3), Vector3(0, 2.0, 2.95), _timber, Vector3.ZERO, false)
	part(hut, ball, _gold, Vector3(0.36, 0.95, 3.03), Vector3(0.05, 0.05, 0.05))
	block(hut, Vector3(1.5, 0.14, 0.7), Vector3(0, 0.07, 3.3), Mats.toon(Color(0.62, 0.57, 0.52), {"outline": 0.01, "grain": 0.3, "grain_scale": 3.0}), Vector3.ZERO, false)
	var glass := Mats.toon(Color(1.0, 0.82, 0.45), {"emission": Color(1.6, 1.0, 0.35), "outline": 0.0})
	for a: float in [1.15, -1.15, 2.6]:
		var p := Vector3(sin(a) * 2.9, 1.45, cos(a) * 2.9)
		part(hut, ball, glass, p, Vector3(0.34, 0.34, 0.10), Vector3(0, a, 0))
		part(hut, MeshKit.ring(0.36, 0.36, Vector2(0.05, 0.05), 16), _timber, p + Vector3(sin(a), 0, cos(a)) * 0.06, Vector3.ONE, Vector3(PI / 2.0, a, 0))
	# chimney
	block(hut, Vector3(0.6, 1.4, 0.6), Vector3(-1.5, 4.3, -0.8), Mats.toon(Color(0.60, 0.52, 0.47), {"outline": 0.015, "tile_size": 0.4, "grain": 0.2}), Vector3.ZERO, false)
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


## The hill shrine where the Emberblade waits.
func _shrine() -> void:
	var top: Vector3 = ground(SHRINE.x, SHRINE.y)
	var stone := Mats.toon(Color(0.66, 0.60, 0.55), {"outline": 0.02, "tile_size": 0.9, "grain": 0.25, "grain_scale": 1.8, "moss_amount": 1.0, "shade_soft": 0.06})
	var s := solid(top - Vector3(0, 0.25, 0))
	part(s, MeshKit.column([[0.0, 3.4, 3.4], [0.35, 3.2, 3.2], [0.5, 3.1, 3.1]], 20), stone)
	cylinder_collider(s, 3.2, 0.5)
	for k in 6:
		var a: float = TAU * k / 6.0 + 0.5
		var hgt: float = [3.2, 3.2, 1.5, 3.2, 2.2, 3.2][k]
		var col := solid(top + Vector3(sin(a) * 2.7, 0.2, cos(a) * 2.7))
		part(col, MeshKit.column([[0.0, 0.34, 0.34], [0.2, 0.26, 0.26], [hgt - 0.2, 0.24, 0.24], [hgt, 0.32, 0.30]], 10), stone)
		cylinder_collider(col, 0.3, hgt)
	var chest := Chest.new("emberblade", "You took up the EMBERBLADE!\n\nThe shrine's old sword warms in your grip, as if it remembers fire. Swing it with left click or J.")
	chest.position = top + Vector3(0, 0.25, 0)
	chest.rotation.y = atan2(-SHRINE.x, -SHRINE.y)
	add_child(chest)
	# worn steps climbing the hill from the village side
	var slab := Mats.toon(Color(0.62, 0.57, 0.52), {"outline": 0.012, "grain": 0.3, "grain_scale": 3.0})
	for k in 14:
		var t: float = k / 13.0
		var p := Vector2(SHRINE.x, SHRINE.y).lerp(Vector2(-10, -12), 0.18 + t * 0.82)
		part(self, MeshKit.round_box(Vector3(rng.randf_range(0.8, 1.2), 0.16, rng.randf_range(0.6, 0.9)), 0.07, 0.04, k), slab, ground(p.x, p.y) + Vector3(0, 0.03, 0), Vector3.ONE, Vector3(0, rng.randf_range(-0.5, 0.5), 0))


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
	signpost(34.5, 3.4, -0.9, "EAST: Sunreach Field.\n\nBridge out. Do NOT attempt to jump it.\n(Someone has scratched underneath: \"unless you can fly.\")")


func _people() -> void:
	villager(0.0, -4.0, 0.0, {"robe": Color(0.62, 0.12, 0.10), "hair": Color(0.9, 0.9, 0.86), "beard": true, "staff": true, "hat": "crest", "scale": 1.15}, [
		func() -> String:
			if GameState.flags.get("pyre_open", false):
				return "Elder Cael: \"Two paintings now, and the same girl in both. You want me to tell you who she is. I won't. Some things you have to remember, not be told. Go up the mountain, child.\""
			if GameState.has_item("wand"):
				return "Elder Cael: \"A wand of sunstone. ...Yes. Of course it was there. Hearthvale has not felt this warm in sixty years - and something under our feet has noticed. Be quick.\""
			if GameState.has_item("phoenix_plume"):
				return "Elder Cael: \"So the Sanctum opened for you. It has only ever opened for one person. Cross the gorge, Ember. Out past Sunreach Field there are other doors, and they have been waiting a long time.\""
			if GameState.has_item("emberblade"):
				return "Elder Cael: \"The blade suits you. It always - it suits you. Go north into Northvale. The Sanctum gate has not glowed since before I was hatch- ...born. It will ask you a riddle about phoenixes. Think on how one lives.\""
			GameState.set_objective("Find the Emberblade in the hill shrine, west of the Roost")
			return "Elder Cael: \"Ember. The true phoenixes will not sleep, and the old gate in Northvale is burning again. Something is calling you. You will need a blade first - the hill shrine, west of here, has kept one a long time.\"",
	])
	villager(3.0, -44.0, 0.2, {"robe": Color(0.30, 0.36, 0.52), "hair": Color(0.25, 0.16, 0.10), "hat": "straw"}, [
		func() -> String:
			return "Watchman Brandt: \"Blade or no blade, watch for the cinderlings. Two good knocks puts one out.\"" if GameState.has_item("emberblade") else "Watchman Brandt: \"No one goes north unarmed. Try the hill shrine.\"",
	])
	# Orra's smithy: a stall beside the plaza where the Wingshield hangs
	var stall := solid(ground(9.5, -6.5))
	stall.rotation.y = -0.9
	block(stall, Vector3(2.4, 0.9, 1.0), Vector3(0, 0.45, 0), _timber)
	for sx: float in [-1.15, 1.15]:
		part(stall, MeshKit.column([[0.0, 0.07, 0.07], [2.5, 0.06, 0.06]], 6), _timber, Vector3(sx, 0, -0.45))
	part(stall, MeshKit.tube(PackedVector3Array([Vector3(0, 2.5, -0.55), Vector3(0, 2.2, 0.9)]), [Vector2(1.45, 0.03), Vector2(1.45, 0.03)], 8, Vector3.RIGHT), Mats.toon(Color(0.72, 0.10, 0.10), {"color2": Color(0.95, 0.85, 0.6), "gradient": 1.0, "outline": 0.012}))
	var display := Node3D.new()
	display.position = Vector3(0.55, 1.28, 0.1)
	display.rotation = Vector3(-0.35, 0, 0)
	display.scale = Vector3.ONE * 0.9
	stall.add_child(display)
	EmberModel.new().build_shield(display)
	part(stall, MeshKit.round_box(Vector3(0.5, 0.3, 0.3), 0.05), Mats.toon(Color(0.25, 0.24, 0.27), {"outline": 0.012, "spec": 0.6}), Vector3(-0.6, 1.05, 0.0))
	villager(8.0, -8.0, -0.9 + PI, {"robe": Color(0.30, 0.22, 0.20), "hair": Color(0.85, 0.35, 0.10), "scale": 1.05}, [
		func() -> String:
			if GameState.has_item("wingshield"):
				return "Smith Orra: \"Hold BLOCK to put it between you and whatever's biting. It only stops what's in front of you, mind.\""
			if GameState.spend_sunstones(15):
				GameState.give_item("wingshield")
				return "You bought the WINGSHIELD for 15 sunstones!\n\nHold right click, K or the right bumper to raise it. Blows from the front are turned aside."
			return "Smith Orra: \"That shield on the stall? Phoenix-wing pattern, my own work. Fifteen sunstones and it's yours. You've got %d.\"" % GameState.sunstones,
	])
	villager(15.5, 10.5, -1.6, {"robe": Color(0.34, 0.58, 0.38), "hair": Color(0.85, 0.55, 0.20)}, [
		"Maren: \"Mind the phoenixes, dear. They never forget a face - or a boot.\"",
		"Maren: \"My gran said the Roost was a sapling when the first ash fell. Trees and phoenixes, they both take their time.\"",
	])
	villager(-16.0, -1.0, 1.5, {"robe": Color(0.70, 0.52, 0.22), "hair": Color(0.15, 0.10, 0.10), "scale": 0.8}, [
		"Pip: \"I threw a rock at a phoenix ONCE. They all came. ALL of them.\"",
		"Pip: \"Is it true you're half bird? Can you lay an egg?\"",
	])
	villager(24.0, 6.0, 2.6, {"robe": Color(0.42, 0.30, 0.55), "hair": Color(0.55, 0.50, 0.48), "hat": "straw"}, [
		"Old Tolle: \"Used to fish in Mirrormere, out past the field. Then the bridge went. Now I fish in a puddle.\"",
		"Old Tolle: \"The fish here are very small. I respect them.\"",
	])
	villager(-10.0, 22.0, 0.6, {"robe": Color(0.78, 0.36, 0.42), "hair": Color(0.30, 0.18, 0.30)}, [
		"Ysolde: \"Your hair's been brighter lately, Ember. Everyone's noticed. It's like you're catching.\"",
	])


func _details() -> void:
	for p: Vector2 in [Vector2(6, 9), Vector2(-7, 8), Vector2(7, -3), Vector2(-7, -3), Vector2(0, 13), Vector2(3, -30), Vector2(26, 2.5), Vector2(-18, -14)]:
		lantern(p.x, p.y)
	signpost(3.6, -18.0, 0.3, "NORTH: Northvale and the Sanctum.\nWEST: the hill shrine.\nEAST: the gorge.")
	signpost(-8.5, 14.5, 2.4, "Ember's house.\n(Hand-painted underneath: \"NO BIRDS ON THE ROOF. This means you.\")")
	# fences
	var rail := Mats.toon(Color(0.52, 0.36, 0.22), {"outline": 0.01, "grain": 0.35, "grain_scale": 7.0})
	for run: Array in [[Vector2(4, -22), Vector2(4, -42)], [Vector2(-4, -22), Vector2(-4, -42)], [Vector2(12, 14), Vector2(12, 20)], [Vector2(-20, 6), Vector2(-26, 14)]]:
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
			prev = g
	# a well in the plaza, barrels and crates by the huts
	var stone := Mats.toon(Color(0.62, 0.57, 0.52), {"outline": 0.015, "tile_size": 0.5, "grain": 0.25, "grain_scale": 2.5, "moss_amount": 0.8})
	var well := solid(ground(-3.5, 4.0))
	part(well, MeshKit.column([[0.0, 1.0, 1.0], [0.75, 0.95, 0.95], [0.85, 1.05, 1.05]], 16), stone)
	for sx: float in [-0.85, 0.85]:
		part(well, MeshKit.column([[0.8, 0.07, 0.07], [2.2, 0.06, 0.06]], 6), _timber, Vector3(sx, 0, 0))
	part(well, MeshKit.column([[2.1, 1.2, 0.9], [2.6, 0.1, 0.1]], 4), Mats.toon(Color(0.74, 0.50, 0.24), {"outline": 0.02, "grain": 0.45, "grain_scale": 5.0}))
	cylinder_collider(well, 1.0, 0.9)
	var barrel := MeshKit.column([[0.0, 0.30, 0.30], [0.4, 0.38, 0.38], [0.8, 0.30, 0.30]], 12)
	for p: Vector2 in [Vector2(-9.8, 7.6), Vector2(-9.0, 7.0), Vector2(17.6, 8.2), Vector2(-15.5, -8.5), Vector2(20.2, -10.5), Vector2(20.9, -11.3), Vector2(11.6, 20.6)]:
		var b := solid(ground(p.x, p.y))
		part(b, barrel, _timber)
		part(b, MeshKit.ring(0.37, 0.37, Vector2(0.025, 0.02), 16), _gold, Vector3(0, 0.4, 0))
		cylinder_collider(b, 0.36, 0.8)
	var cage := CagedPhoenix.new("village")
	cage.position = ground(-34.0, 8.0)
	add_child(cage)
	signpost(-29.0, 9.5, 1.2, "Somebody has scratched into the post:\n\nTHEY CAME IN THE NIGHT AND TOOK THE BIRDS THAT WOULDN'T FLY.")
	for p: Vector2 in [Vector2(4, 4), Vector2(-5, -2), Vector2(9, 15), Vector2(-14, 18), Vector2(22, -4), Vector2(-24, -10), Vector2(-30, -19), Vector2(-26, -25), Vector2(30, 20), Vector2(12, -24), Vector2(-12, -30), Vector2(40, -1)]:
		sunstone(p.x, p.y, 5 if p.x < -24.0 else 1)
