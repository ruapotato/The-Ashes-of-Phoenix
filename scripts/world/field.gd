class_name Field
extends Outdoor
## Sunreach Field - the wide country every road crosses. From the crossroads at the Sunstone Circle:
##   west  - the gorge and Hearthvale
##   east  - the walls of Sunreach
##   north - the pass to Mount Pyre
##   south - Mirrormere
## The far destinations are not open yet; each is blocked for a reason you can see.

const LAKE := Vector2(25, 118)
const TOWN_X := 128.0
const PASS_Z := -128.0
const ISLE := Vector2(18, 101)
const TOWER := Vector2(11, 64)

var _slide: Array[Node3D] = []
var _slide_wall: StaticBody3D


func _init() -> void:
	size = 340.0
	res = 150
	setup(57)
	build_terrain()
	build_grass(112.0, 4.5)
	scatter(150.0, 110, 70, 120)
	flowers(120.0, 1100)
	water(Vector3(LAKE.x, -0.6, LAKE.y), 44.0)
	_circle()
	_town()
	_mountain()
	_lake()
	_wayside()
	exit_to("village", -146.0, 0.0, 7.0)
	water_zones.append([LAKE, 44.0, -0.6])
	_watchtower()
	_island()
	add_to_group("flare_target")
	# the living world: landmarks, farm, errands, secrets, wildlife (scripts/world/world_field.gd)
	set_meta("world_from", get_child_count())      # everything after this index belongs to the living-world layer
	if not GameState.bare:
		add_child(WorldField.new(self))
	# MOUNT begin
	EarwigRanch.place(self)      # Tansy's paddock north of the west road: where Ember earns her earwig
	# MOUNT end


func _ready() -> void:
	if GameState.has_item("phoenix_plume") and not GameState.has_item("wand"):
		GameState.set_objective("Reach the island in Mirrormere, south of the Sunstone Circle")


func spawn_for(prev: String) -> Array:
	if prev == "forge":
		return [ground(0, PASS_Z + 6.0) + Vector3(0, 0.3, 0), 0.0]
	if prev == "shrine":
		return [ground(TOWER.x - 6.0, TOWER.y + 2.0) + Vector3(0, 0.3, 0), 0.0]
	if prev == "town":
		return [ground(TOWN_X - 11.0, 0) + Vector3(0, 0.3, 0), -PI / 2.0]
	return [ground(-134, 0) + Vector3(0, 0.3, 0), PI / 2.0]


func leaf_palette() -> Array[Color]:
	return [Color(0.34, 0.58, 0.22), Color(0.26, 0.50, 0.20), Color(0.52, 0.64, 0.22), Color(0.92, 0.50, 0.12), Color(0.80, 0.20, 0.10)]


func grass_tones() -> Array[Color]:
	return [Color(0.36, 0.56, 0.18), Color(0.56, 0.62, 0.22)]


func height_at(x: float, z: float) -> float:
	var d: float = Vector2(x, z).length()
	var h: float = noise.get_noise_2d(x * 0.6, z * 0.6) * 9.0 + noise.get_noise_2d(x * 2.0 + 90.0, z * 2.0) * 1.2
	# the roads run level
	var road: float = maxf(1.0 - smoothstep(4.0, 16.0, absf(z)), 1.0 - smoothstep(4.0, 16.0, absf(x)))
	h = lerpf(h, 0.3, road * 0.85)
	h = lerpf(h, 0.2, 1.0 - smoothstep(10.0, 24.0, d))
	var lake_d: float = Vector2(x - LAKE.x, z - LAKE.y).length()
	h -= 4.0 * (1.0 - smoothstep(30.0, 52.0, lake_d))
	if lake_d < 42.0:
		h = minf(h, lerpf(-3.0, -0.2, smoothstep(34.0, 42.0, lake_d)))      # no wading across
	h = lerpf(h, 1.3, 1.0 - smoothstep(6.5, 11.0, Vector2(x - ISLE.x, z - ISLE.y).length()))
	h = lerpf(h, 0.5, 1.0 - smoothstep(6.0, 12.0, Vector2(x - TOWER.x, z - TOWER.y).length()))
	# mountains to the north, hills ringing the rest
	# the northern ridge is a steep face, lowest where the Pyre Pass cuts into it - so Mount Pyre stands over the pass
	var cap: float = lerpf(13.0, 46.0, smoothstep(18.0, 95.0, absf(x)))
	var cut: float = lerpf(smoothstep(3.5, 9.0, absf(x)), 1.0, smoothstep(-142.5, -148.0, z))
	h += (cap * smoothstep(-112.0, -123.0, z) + 6.0 * smoothstep(-123.0, -170.0, z)) * cut
	h += pow(smoothstep(150.0, 172.0, maxf(absf(x), z)), 1.5) * 30.0 * (1.0 - (1.0 - smoothstep(5.0, 12.0, absf(z))) * stepf(x, 0.0))
	return WorldField.shape(x, z, h)


func path_at(x: float, z: float) -> float:
	var ew: float = (1.0 - smoothstep(2.0, 3.6, absf(z + sin(x * 0.05) * 1.5))) * stepf(absf(x), 150.0)
	var ns: float = (1.0 - smoothstep(1.8, 3.2, absf(x + sin(z * 0.05) * 1.5))) * stepf(-130.0, z) * stepf(z, 76.0)
	var ring: float = 1.0 - smoothstep(0.0, 1.5, absf(Vector2(x, z).length() - 11.0))
	return maxf(maxf(ew, ns), ring * 0.8)


func growable(x: float, z: float) -> bool:
	if Vector2(x - ISLE.x, z - ISLE.y).length() < 6.0:
		return true
	if Vector2(x - LAKE.x, z - LAKE.y).length() < 46.0 or Vector2(x, z).length() < 13.0 or Vector2(x - TOWER.x, z - TOWER.y).length() < 8.0:
		return false
	return x < TOWN_X - 6.0 and z > PASS_Z + 2.0 and WorldField.clear(x, z)


# ---------------------------------------------------------------- landmarks

## The Sunstone Circle at the crossroads: leaning standing stones around a great shard.
func _circle() -> void:
	var stone := Mats.toon(Color(0.60, 0.57, 0.58), {"outline": 0.025, "grain": 0.32, "grain_scale": 1.6, "moss_amount": 1.0, "shade_soft": 0.06})
	for k in 9:
		var a: float = TAU * k / 9.0
		var hgt: float = rng.randf_range(3.2, 5.6)
		var s := solid(ground(sin(a) * 11.0, cos(a) * 11.0) - Vector3(0, 0.4, 0))
		s.rotation = Vector3(rng.randf_range(-0.10, 0.10), a, rng.randf_range(-0.12, 0.12))
		block(s, Vector3(1.5, hgt, 0.9), Vector3(0, hgt * 0.5, 0), stone)
		if k % 3 == 0:
			block(s, Vector3(0.9, 0.5, 0.7), Vector3(rng.randf_range(-1.5, 1.5), 0.6, 1.4), stone, Vector3(0.3, 0.5, 0.2), false)
	var shard := solid(ground(0, 0))
	part(shard, MeshKit.gem(6, 0.5, 1.6, 0.5, 0.12), Mats.toon(Color(1.0, 0.72, 0.15), {"emission": Color(2.0, 1.0, 0.15), "spec": 1.0, "rim": 0.9, "outline": 0.03}), Vector3(0, 1.6, 0), Vector3(2.4, 2.4, 2.4))
	part(shard, MeshKit.column([[0.0, 2.2, 2.2], [0.4, 1.8, 1.8], [0.7, 1.2, 1.2]], 10), stone)
	cylinder_collider(shard, 1.4, 4.0)
	var glow := OmniLight3D.new()
	glow.light_color = Color(1.0, 0.75, 0.3)
	glow.light_energy = 4.0
	glow.omni_range = 26.0
	glow.position = Vector3(0, 5, 0)
	shard.add_child(glow)
	signpost(5.5, 5.5, 0.8, "THE SUNSTONE CIRCLE\n\nWEST - Hearthvale, over the gorge\nEAST - Sunreach, city of the dawn\nNORTH - Mount Pyre\nSOUTH - Mirrormere")
	for p: Vector2 in [Vector2(-18, 14), Vector2(20, -16), Vector2(16, 20)]:
		var c := Cinderling.new()
		c.position = ground(p.x, p.y) + Vector3(0, 0.3, 0)
		add_child(c)
	for k in 9:
		var a: float = TAU * k / 9.0 + 0.35
		sunstone(sin(a) * 6.0, cos(a) * 6.0, 5 if k % 3 == 0 else 1)


## The west wall of Sunreach: round towers, a great arched gate, shut.
func _town() -> void:
	var stone := Mats.toon(Color(0.80, 0.72, 0.60), {"outline": 0.03, "tile_size": 1.6, "grain": 0.22, "grain_scale": 1.2, "moss_amount": 0.5, "shade_soft": 0.06})
	var roof := Mats.toon(Color(0.70, 0.22, 0.16), {"color2": Color(0.45, 0.10, 0.10), "gradient": 1.0, "outline": 0.03, "grain": 0.35, "grain_scale": 3.0})
	var wood := Mats.toon(Color(0.40, 0.25, 0.15), {"outline": 0.02, "grain": 0.35, "grain_scale": 5.0})
	var gold := Mats.toon(Color(1.0, 0.72, 0.2), {"spec": 0.8, "emission": Color(0.3, 0.15, 0.0), "outline": 0.015})
	var base_y: float = height_at(TOWN_X, 0.0) - 1.0
	var wall := solid(Vector3(TOWN_X, base_y, 0))
	for seg: Array in [[-62.0, -7.0], [7.0, 62.0]]:
		var z0: float = seg[0]
		var z1: float = seg[1]
		var n: int = int((z1 - z0) / 5.5)
		for k in n:
			block(wall, Vector3(3.0, 11.0, 5.6), Vector3(0, 5.5, z0 + (k + 0.5) * (z1 - z0) / n), stone)
			if k % 2 == 0:
				block(wall, Vector3(3.4, 1.2, 2.2), Vector3(0, 11.5, z0 + (k + 0.5) * (z1 - z0) / n), stone, Vector3.ZERO, false)
	for z: float in [-62.0, -34.0, -9.5, 9.5, 34.0, 62.0]:
		var tall: float = 19.0 if absf(z) < 10.0 else 15.0
		var t := solid(Vector3(TOWN_X, base_y, z))
		part(t, MeshKit.column([[0.0, 4.2, 4.2], [1.0, 3.7, 3.7], [tall - 1.2, 3.5, 3.5], [tall - 0.6, 4.2, 4.2], [tall, 4.2, 4.2]], 16), stone)
		part(t, MeshKit.column([[tall, 4.7, 4.7], [tall + 2.5, 2.8, 2.8], [tall + 6.5, 0.2, 0.2]], 16), roof)
		part(t, MeshKit.gem(6, 0.5, 1.0, 1.0, 0.1), gold, Vector3(0, tall + 7.2, 0), Vector3(0.7, 0.7, 0.7))
		cylinder_collider(t, 3.9, tall)
	# the gate: an arch between the two tall towers with heavy doors
	var arch := PackedVector3Array()
	var radii: Array = []
	for k in 13:
		var a: float = PI * k / 12.0
		arch.append(Vector3(-0.4, 7.0 + sin(a) * 4.2, -cos(a) * 5.6))
		radii.append(0.9)
	part(wall, MeshKit.tube(arch, radii, 10, Vector3.RIGHT), stone)
	block(wall, Vector3(3.0, 6.0, 12.0), Vector3(0, 14.0, 0), stone)
	block(wall, Vector3(0.7, 10.0, 11.4), Vector3(-0.6, 5.0, 0), wood)
	for z: float in [-3.0, 3.0]:
		for y: float in [2.5, 6.5]:
			block(wall, Vector3(0.9, 0.5, 5.0), Vector3(-0.7, y, z), gold, Vector3.ZERO, false)
	part(wall, MeshKit.gem(6, 0.5, 0.9, 0.9, 0.08), Mats.toon(Color(1.0, 0.5, 0.1), {"emission": Color(2.4, 0.9, 0.1), "outline": 0.0}), Vector3(-1.6, 13.0, 0), Vector3(0.6, 2.0, 2.0))
	# rooftops peeking over the wall
	for k in 9:
		var z: float = rng.randf_range(-55.0, 55.0)
		var hgt: float = rng.randf_range(12.0, 20.0)
		var rad: float = rng.randf_range(2.5, 4.5)
		part(wall, MeshKit.column([[hgt - 6.0, rad, rad], [hgt, rad, rad]], 10), stone, Vector3(rng.randf_range(10.0, 28.0), 0, z))
		part(wall, MeshKit.column([[hgt, rad + 0.5, rad + 0.5], [hgt + rad * 1.6, 0.1, 0.1]], 10), roof, Vector3(0, 0, 0)).position = Vector3(wall.get_child(wall.get_child_count() - 2).position.x, 0, z)
	villager(TOWN_X - 6.5, 4.0, -PI / 2.0, {"robe": Color(0.75, 0.20, 0.16), "hair": Color(0.2, 0.15, 0.12), "hat": "straw", "scale": 1.1}, [
		Villager.by_story([
			["night", "Gate Guard: \"Shut till sun-up. Ash-storm season: nothing with wings or scales or - \" he squints at your hair \" - or whatever you are comes in after dusk.\""],
			["", "Gate Guard: \"The great gates stay barred - ash-storm season - but the wicket's open till dusk. Go on through. Mind the Bellwarden; he's in a mood. The Dawnbell hasn't rung in weeks.\""]]),
		"Gate Guard: \"If you're caught out here at night, the caravaners keep a fire by the wall. Stay near it.\"",
	])
	signpost(TOWN_X - 9.0, -5.0, -PI / 2.0, "SUNREACH - City of the Dawn.\nGreat gates closed by order of the Bellwarden.\nThe wicket is open from sun-up to dusk.")


## Mount Pyre smoulders to the north; a rockslide has buried the pass.
func _mountain() -> void:
	var rock_mat := Mats.toon(Color(0.36, 0.30, 0.32), {"color2": Color(0.20, 0.14, 0.16), "gradient": 0.9, "outline": 0.0, "grain": 0.35, "grain_scale": 0.12, "shade_soft": 0.15})
	# (the mountain itself is raised by WorldField._horizon, tall enough to stand over the pass)
	if not GameState.flags.get("pyre_open", false):
		for k in 18:
			var x: float = rng.randf_range(-9.0, 9.0)
			var z: float = PASS_Z + rng.randf_range(-6.0, 4.0)
			var sc: float = rng.randf_range(1.6, 4.0)
			var r := MeshInstance3D.new()
			r.mesh = _rock_meshes[rng.randi() % _rock_meshes.size()]
			r.material_override = _rock_mat
			r.scale = Vector3(sc, sc * rng.randf_range(0.7, 1.1), sc)
			r.position = ground(x, z) + Vector3(0, sc * 0.3 + rng.randf_range(0.0, 2.5), 0)
			r.rotation = Vector3(rng.randf(), rng.randf() * TAU, rng.randf())
			add_child(r)
			_slide.append(r)
		_slide_wall = solid(ground(0, PASS_Z) + Vector3(0, 4.0, 0))
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = Vector3(26.0, 14.0, 9.0)
		cs.shape = sh
		_slide_wall.add_child(cs)
	# the mouth of the pass, beyond the slide
	var cave := solid(ground(0, PASS_Z - 13.0))
	var arch := PackedVector3Array()
	var radii: Array = []
	for k in 13:
		var a: float = PI * k / 12.0
		arch.append(Vector3(-cos(a) * 4.5, sin(a) * 6.0, 0))
		radii.append(1.3)
	part(cave, MeshKit.tube(arch, radii, 8, Vector3.BACK), _rock_mat)
	block(cave, Vector3(8.0, 7.0, 0.6), Vector3(0, 3.0, -0.8), Mats.toon(Color(0.05, 0.03, 0.04), {"outline": 0.0, "rim": 0.0, "emission": Color(0.25, 0.06, 0.0)}), Vector3.ZERO, true)
	var onward := Interactable.new("Enter the Pyre Pass", 4.0, func() -> void: get_tree().call_group("main", "goto", "forge"))
	onward.position = Vector3(0, 1.5, 1.5)
	cave.add_child(onward)
	signpost(11.0, PASS_Z + 11.0, 0.3, "NORTH: the Pyre Pass.\n\nBuried. The mountain shook the night the gate in Northvale lit.\nNo hands will clear this - it wants fire hotter than any forge.")


## The Flare burns the rockslide away and opens the road to Mount Pyre.
func on_flare(at: Vector3) -> void:
	if _slide.is_empty() or at.distance_to(ground(0, PASS_Z)) > 17.0:
		return
	GameState.flags["pyre_open"] = true
	GameState.save_game()
	Sfx.play("stone", -2.0, 0.7)
	for r in _slide:
		var tw := create_tween()
		tw.tween_interval(randf() * 0.5)
		tw.tween_property(r, "scale", Vector3.ZERO, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		tw.tween_callback(r.queue_free)
	_slide.clear()
	_slide_wall.queue_free()
	GameState.set_objective("Enter the Pyre Pass")
	GameState.show_message("The stone does not melt. It remembers being fire, and lets go.\n\nThe Pyre Pass is open.")


## Heron's Watch: an old lookout on the north shore. A ramp winds to the top - and from the top,
## the island is one long glide away.
func _watchtower() -> void:
	var stone := Mats.toon(Color(0.72, 0.68, 0.60), {"outline": 0.03, "tile_size": 1.2, "grain": 0.22, "grain_scale": 1.4, "moss_amount": 0.9, "shade_soft": 0.06})
	var base: Vector3 = ground(TOWER.x, TOWER.y) - Vector3(0, 0.4, 0)
	var height: float = 13.5
	var t := solid(base)
	part(t, MeshKit.column([[0.0, 3.6, 3.6], [1.0, 3.25, 3.25], [height - 0.6, 3.2, 3.2], [height, 3.5, 3.5]], 20), stone)
	cylinder_collider(t, 3.2, height)
	# helical ramp
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	var steps: int = 96
	var turns: float = 2.6
	for i in steps + 1:
		var f: float = float(i) / steps
		var a: float = PI * 0.5 + turns * TAU * f
		var y: float = 0.5 + (height - 0.5) * f
		verts.append(Vector3(cos(a) * 3.1, y, sin(a) * 3.1))
		verts.append(Vector3(cos(a) * 5.6, y, sin(a) * 5.6))
		uvs.append(Vector2(0, f))
		uvs.append(Vector2(1, f))
	for i in steps:
		for tri: Array in [[i * 2, i * 2 + 1, i * 2 + 2], [i * 2 + 1, i * 2 + 3, i * 2 + 2]]:
			var fn: Vector3 = (verts[tri[2]] - verts[tri[0]]).cross(verts[tri[1]] - verts[tri[0]])
			idx.append_array(PackedInt32Array(tri if fn.y > 0.0 else [tri[0], tri[2], tri[1]]))
	var ramp: ArrayMesh = MeshKit.build(verts, uvs, idx)
	var ramp_mat := Mats.toon(Color(0.62, 0.58, 0.52), {"outline": 0.0, "double_sided": true, "tile_size": 0.9, "grain": 0.2})
	part(t, ramp, ramp_mat)
	var rc := CollisionShape3D.new()
	rc.shape = ramp.create_trimesh_shape()
	(rc.shape as ConcavePolygonShape3D).backface_collision = true
	t.add_child(rc)
	var wood := Mats.toon(Color(0.42, 0.27, 0.16), {"outline": 0.012, "grain": 0.35, "grain_scale": 6.0})
	for i in range(0, steps + 1, 6):
		var f: float = float(i) / steps
		var a: float = PI * 0.5 + turns * TAU * f
		part(t, MeshKit.column([[-1.2, 0.09, 0.09], [1.0, 0.07, 0.07]], 6), wood, Vector3(cos(a) * 5.5, 0.5 + (height - 0.5) * f, sin(a) * 5.5))
	# the top: a beacon, and a plank pointing at the island
	part(t, MeshKit.column([[height, 0.5, 0.5], [height + 0.9, 0.35, 0.35], [height + 1.1, 0.8, 0.8]], 10), stone)
	for k in 3:
		part(t, MeshKit.tube(MeshKit.bezier(Vector3.ZERO, Vector3(0.15, 0.4, 0), Vector3(-0.1, 0.8, 0), Vector3(0, 1.3, 0), 6), MeshKit.taper(7, Vector2(0.25, 0.25), Vector2(0.3, 0.3), 0.3), 6), Mats.flame(Color(1.0, 0.25, 0.03), Color(1.0, 0.85, 0.3), 2.2, 0.0), Vector3(0, height + 1.1, 0), Vector3.ONE, Vector3(0, k * 2.1, 0))
	var toward: Vector2 = (ISLE - TOWER).normalized()
	block(t, Vector3(1.6, 0.18, 4.6), Vector3(toward.x * 4.4, height - 0.05, toward.y * 4.4), wood, Vector3(0, atan2(toward.x, toward.y), 0))
	signpost(TOWER.x - 7.5, TOWER.y - 1.0, 0.6, "HERON'S WATCH\n\nThe ferryman kept his lamp here, and watched the island.\nIt is further than it looks. It always was.")


## The island and the door down into the Mirrormere Shrine.
func _island() -> void:
	var stone := Mats.toon(Color(0.44, 0.56, 0.58), {"outline": 0.03, "tile_size": 1.1, "grain": 0.22, "grain_scale": 1.4, "moss_amount": 1.0, "moss": Color(0.20, 0.42, 0.34), "shade_soft": 0.06})
	var door := solid(ground(ISLE.x, ISLE.y + 2.0))
	door.rotation.y = PI
	for sx: float in [-1.0, 1.0]:
		block(door, Vector3(1.2, 4.0, 1.4), Vector3(sx * 2.0, 2.0, 0), stone)
	block(door, Vector3(5.6, 1.1, 1.6), Vector3(0, 4.4, 0), stone)
	block(door, Vector3(2.8, 3.8, 0.5), Vector3(0, 1.9, 0.1), Mats.toon(Color(0.05, 0.12, 0.16), {"outline": 0.0, "emission": Color(0.05, 0.25, 0.35)}))
	part(door, MeshKit.gem(6, 0.5, 0.9, 0.9, 0.08), Mats.toon(Color(0.4, 0.85, 1.0), {"emission": Color(0.6, 1.8, 2.6), "outline": 0.0}), Vector3(0, 4.45, -0.85), Vector3(0.7, 0.7, 0.3))
	var enter := Interactable.new("Descend into the Mirrormere Shrine", 3.0, func() -> void: get_tree().call_group("main", "goto", "shrine"))
	enter.position = Vector3(0, 1.4, -1.2)
	door.add_child(enter)
	for k in 5:
		var a: float = TAU * k / 5.0 + 0.4
		tree(ISLE.x + sin(a) * 5.5, ISLE.y + cos(a) * 5.5, 0.9, 0)
	for k in 6:
		var a: float = TAU * k / 6.0
		sunstone(ISLE.x + sin(a) * 3.2, ISLE.y - 2.0 + cos(a) * 3.2, 5)


## Mirrormere: a drowned dock and a boat that has seen better days.
func _lake() -> void:
	var wood := Mats.toon(Color(0.46, 0.32, 0.20), {"outline": 0.015, "grain": 0.35, "grain_scale": 6.0})
	var dock := solid(Vector3(0, -0.2, 0))
	for k in 10:
		block(dock, Vector3(2.4, 0.14, 0.9), Vector3(rng.randf_range(-0.08, 0.08), 0.0 - maxf(0.0, k - 6.0) * 0.16, 70.5 + k * 0.95), wood, Vector3(rng.randf_range(-0.04, 0.04), rng.randf_range(-0.05, 0.05), 0.0))
	for z: float in [71.0, 75.0, 79.0]:
		for sx: float in [-1.2, 1.2]:
			part(dock, MeshKit.column([[-3.0, 0.12, 0.12], [1.0, 0.10, 0.10]], 8), wood, Vector3(sx, 0, z))
	var boat := Node3D.new()
	boat.position = Vector3(6.0, -0.55, 84.0)
	boat.rotation = Vector3(0.1, 0.7, 0.35)
	add_child(boat)
	part(boat, MeshKit.shaped_column([[-2.2, 0.05, 0.3, 0.02], [-1.6, 0.7, 0.5, 0.1], [0.0, 0.95, 0.6, 0.1], [1.6, 0.7, 0.5, 0.1], [2.3, 0.05, 0.35, 0.02]], 14), wood, Vector3.ZERO, Vector3.ONE, Vector3(PI / 2.0, 0, 0))
	signpost(-3.0, 68.5, 0.0, "MIRRORMERE\n\nThe ferryman has not come since the water went still.\nThey say something under it is holding its breath.")
	for k in 8:
		var a: float = TAU * k / 8.0
		tree(LAKE.x + sin(a) * 49.0, LAKE.y + cos(a) * 49.0, 1.3, 1)


func _wayside() -> void:
	villager(-58.0, 5.0, -1.2, {"robe": Color(0.25, 0.45, 0.50), "hair": Color(0.80, 0.30, 0.12), "hat": "straw"}, [
		func() -> String: return (get_node("WorldField") as WorldField).give_parcel(),
		"Peddler Voss: \"Flew the gorge, did you? Ha! Then the old stories about Hearthvale are true.\"",
		"Peddler Voss: \"If it's the island you want - there's a watchtower on Mirrormere's north shore. Heron's Watch. The ferryman used to stand up top and stare at that island for hours. Never said why.\"",
		"Peddler Voss: \"Odd thing. Every old door in this country has the same girl painted on it. Red hair. My grandmother said HER grandmother saw her once. Same girl.\"",
		func() -> String: return (get_node("WorldField") as WorldField).give_parcel(),
	])
	var wood := Mats.toon(Color(0.46, 0.32, 0.20), {"outline": 0.015, "grain": 0.35, "grain_scale": 6.0})
	var camp := solid(ground(-60.0, 7.5))
	part(camp, MeshKit.column([[0.0, 1.5, 1.5], [1.9, 0.05, 0.05]], 6), Mats.toon(Color(0.82, 0.70, 0.48), {"outline": 0.02, "grain": 0.3, "grain_scale": 5.0}))
	part(camp, MeshKit.column([[0.0, 0.5, 0.5], [0.12, 0.4, 0.4]], 10), _rock_mat, Vector3(2.6, 0, -0.8))
	for k in 3:
		part(camp, MeshKit.tube(MeshKit.bezier(Vector3.ZERO, Vector3(0.1, 0.3, 0), Vector3(-0.1, 0.55, 0), Vector3(0, 0.8, 0), 6), MeshKit.taper(7, Vector2(0.14, 0.14), Vector2(0.17, 0.17), 0.3), 6), Mats.flame(Color(1.0, 0.25, 0.03), Color(1.0, 0.85, 0.3), 2.2, 0.0), Vector3(2.6, 0.1, -0.8), Vector3.ONE, Vector3(0, k * 2.1, 0))
	cylinder_collider(camp, 1.3, 1.6)
	block(camp, Vector3(0.7, 0.5, 0.5), Vector3(-2.0, 0.25, 0.6), wood)
	signpost(-128.0, 4.0, PI / 2.0, "SUNREACH FIELD\n\nWest: the gorge, and Hearthvale beyond it.\nKeep to the road. The cinderlings do not.")
	for c: Array in [["field_west", Vector2(-74, -34)], ["field_east", Vector2(62, 44)]]:
		var q: Vector2 = c[1]
		var cage := CagedPhoenix.new(c[0])
		cage.position = ground(q.x, q.y)
		add_child(cage)
		for k in 2:
			var guard := Cinderling.new()
			guard.position = ground(q.x + 2.5 - k * 5.0, q.y + 2.0) + Vector3(0, 0.3, 0)
			add_child(guard)
	for k in 14:
		lantern(-120.0 + k * 18.0, 4.6 if k % 2 == 0 else -4.6)
	for p: Vector2 in [Vector2(-90, -30), Vector2(-70, 40), Vector2(-40, -55), Vector2(45, -40), Vector2(70, 30), Vector2(60, -70), Vector2(-20, 60), Vector2(95, -10)]:
		var c := Cinderling.new()
		c.position = ground(p.x, p.y) + Vector3(0, 0.3, 0)
		add_child(c)
	for k in 5:
		var b := TruePhoenix.new()
		b.position = ground(rng.randf_range(-100.0, 80.0), rng.randf_range(-60.0, 50.0)) + Vector3(0, 0.2, 0)
		add_child(b)
	for k in 60:
		var x: float = rng.randf_range(-130.0, 110.0)
		var z: float = rng.randf_range(-110.0, 70.0)
		if growable(x, z):
			var roll: float = rng.randf()
			sunstone(x, z, 20 if roll > 0.94 else (5 if roll > 0.7 else 1))
