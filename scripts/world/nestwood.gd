class_name Nestwood
extends Outdoor
## Nestwood: the old forest where the true phoenixes nested before they stopped coming. Sunken lanes under
## enormous trees, three glades that turn strangers round, and Highbough, the village in the treetops
## (nestwood_village.gd), whose five night-lamps have gone out. The land itself is nestwood_land.gd.

const L := preload("res://scripts/world/nestwood_land.gd")
## Where the mist lies: id -> [where it is, which way a walker is heading there].
const MISTS := {
	"a_north": [Vector2(-42, -111.5), Vector2(1, -0.2)], "a_east": [Vector2(-40, -71), Vector2(1, 0.4)], "a_south": [Vector2(-97.6, -38), Vector2(-0.2, 1)],
	"b_back": [Vector2(-103, -8), Vector2(-0.4, -1)], "b_west": [Vector2(-128.5, 40), Vector2(-0.7, 0.9)], "b_south": [Vector2(-103, 62), Vector2(-0.4, 1)], "b_east": [Vector2(-62, 17.5), Vector2(1, -0.7)],
	"c_back": [Vector2(-12, -101), Vector2(-1, 0.6)], "c_east": [Vector2(62, -105), Vector2(1, 0.4)], "c_south": [Vector2(17, -68), Vector2(-0.5, 1)],
	"h_back": [Vector2(-59.6, -34), Vector2(-0.2, -1)],
}
const LOST: Array[String] = [
	"The mist thins - and you are walking back into the same glade.\n---\nFlick: \"We were just here. I recognise that mushroom. It recognises ME.\"",
	"The mist thins - and it is the same glade again.\n---\nFlick: \"Round we go. There was a verse on the post in the first glade. I bet it wasn't there for decoration.\"",
	"Same glade. Same light. Same mushroom.\n---\nFlick: \"First, second, last: one line of the verse for each glade, I think. Look at what's hanging, what's standing... and how we got in.\"",
]
const VERSE := "NESTWOOD\n\nThree times the wood will turn you round\nbefore it lets you by.\n---\nFIRST, leave by the nest that was not left in vain.\nSECOND, leave by the stone that somebody still sits beside.\nLAST, leave by the only way you know."

var haze := 3.2                     # main thickens the air by this much
var gloom := 0.62                   # ...and dims the light: the crowns close overhead
var village: NestwoodVillage
var _tree: Node3D                 # the Mother Tree, its door's two halves, and the dark behind them
var _tree_leaves: Array = []
var _tree_dark: ShaderMaterial
var turning := false
var _lost := 0
var _mist_mat: ShaderMaterial
var _shafts: Array[MeshInstance3D] = []
var _shaft_mat: ShaderMaterial
var _mother_said := false


func _init() -> void:
	L.ensure()
	size = L.SIZE
	res = L.RES
	setup(4077)
	set_meta("music", "northvale")
	GameState.flags["burnt_nestwood_gate"] = true      # once she has slipped through, the briar outside lets go for good
	build_terrain()
	_undergrowth()
	_rock_mat = Mats.toon(Color(0.33, 0.33, 0.29), {"color2": Color(0.24, 0.32, 0.18), "gradient": 1.0, "outline": 0.02, "rim": 0.15, "shade_soft": 0.06, "grain": 0.4, "grain_scale": 2.2, "moss_amount": 1.0})
	_banks()
	_trees()
	_glades()
	_cuttings()
	_pool()
	_mother_tree()
	village = NestwoodVillage.new(self)
	_shine()
	_finds()
	_foes()
	WorldProps.cull_small_things(self)
	WorldProps.merge_static(self, _crowns)
	if GameState.flag("heartwood_done"):
		# the true phoenixes have come home
		for q: Vector2 in [Vector2(66, 74), Vector2(74, 64), Vector2(92, 62), Vector2(-6, 18), Vector2(4, 13), Vector2(-24, 10)]:
			var b := TruePhoenix.new()
			b.position = ground(q.x, q.y) + Vector3(0, 0.2, 0)
			add_child(b)
	exit_to("field", L.DOOR.x, L.DOOR.y, 6.0)
	places = [[L.HOLLOW, 40.0, "highbough"], [L.MOTHER, 26.0, "mother_tree"]]
	surface_zones.append([L.MOTHER, 9.0, "wood"])
	life = WorldLife.new(self, {"butterflies": 16, "fireflies": 44, "clouds": 0, "flocks": [Vector2(-8, 34), Vector2(90, -24), Vector2(-86, -80)] + ([Vector2(70, 72), Vector2(98, 70), Vector2(-4, 14)] if GameState.flag("heartwood_done") else []),
		"fish": [L.POOL, 9.0, L.POOL_Y], "water": [[L.POOL, L.POOL_R]],
		"night_foes": [[Vector2(-18, 40), "moth"], [Vector2(96, -40), "wisp"], [Vector2(-34, 62), "wisp"], [Vector2(62, -8), "moth"]]})
	add_child(life)


func _ready() -> void:
	if GameState.flag("heartwood_done"):
		if not GameState.flag("nw_after"):
			GameState.flags["nw_after"] = true
			GameState.set_objective("Go back to Sunreach Field: the Burnt Keep, in the north-west")
			_say("Outside, there is a noise you have not heard in Nestwood before. It takes you a moment. It is birds.\n---\nFlick: \"They're back. Ember. They're BACK. They're arguing about who gets which nest. Oh, it's beautiful, listen to them, they're furious.\"")
	elif GameState.has_item("ashform") and not GameState.flag("nest_known"):
		GameState.set_objective("Find a way through Nestwood")


func height_at(x: float, z: float) -> float:
	return L.height(x, z)


func path_at(x: float, z: float) -> float:
	return L.path(x, z)


func growable(x: float, z: float) -> bool:
	return L.edge(x, z) < 2.0 and L.height(x, z) > -0.3 and Vector2(x, z).distance_to(L.MOTHER) > 11.0


func grass_tones() -> Array[Color]:
	return [Color(0.17, 0.30, 0.13), Color(0.27, 0.35, 0.13)]


func path_color() -> Color:
	return Color(0.40, 0.29, 0.19)


func bank_color(x: float, z: float) -> Color:
	# bare earth low down, moss creeping over it from above and wherever it likes
	var moss: float = smoothstep(-0.25, 0.3, noise.get_noise_2d(x * 5.0, z * 5.0) + (L.height(x, z) - 5.0) * 0.05)
	return Color(0.27, 0.20, 0.14).lerp(Color(0.20, 0.29, 0.12), moss)


func leaf_palette() -> Array[Color]:
	return [Color(0.16, 0.38, 0.18), Color(0.22, 0.44, 0.17), Color(0.30, 0.48, 0.16), Color(0.72, 0.38, 0.10)]


func safe_ground(p: Vector3) -> bool:
	return L.edge(p.x, p.z) < 1.0 or p.y > L.height(p.x, p.z) + 2.0


func spawn_for(prev: String) -> Array:
	if prev == "heartwood":
		return [ground(L.MOTHER.x - 9.0, L.MOTHER.y - 9.0) + Vector3(0, 0.3, 0), -PI * 0.75]
	return [ground(-113.5, -117.0) + Vector3(0, 0.3, 0), PI * 0.25]


# ---------------------------------------------------------------- what grows

func _batch(mesh: Mesh, mat: Material, xf: Array, cols: PackedColorArray = PackedColorArray(), reach: float = 0.0, shadow: bool = true) -> void:
	if xf.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = not cols.is_empty()
	mm.mesh = mesh
	mm.instance_count = xf.size()
	var mid := Vector3.ZERO
	for t: Transform3D in xf:
		mid += t.origin
	mid /= xf.size()
	for i in xf.size():
		mm.set_instance_transform(i, Transform3D((xf[i] as Transform3D).basis, (xf[i] as Transform3D).origin - mid))
		if mm.use_colors:
			mm.set_instance_color(i, cols[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = mat
	mmi.position = mid
	if reach > 0.0:
		mmi.visibility_range_end = reach
	if not shadow:
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)


static func fern_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 8:
		var a: float = TAU * k / 8.0 + (k % 3) * 0.2
		var out := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-sin(a), 0, cos(a))
		var ln: float = 0.75 + (k % 3) * 0.16
		for s in 9:
			var f: float = (s + 0.6) / 9.6
			var at: Vector3 = out * ln * f + Vector3(0, sin(f * 2.5) * 0.52, 0)
			var wide: float = 0.24 * sin(clampf(f * 1.15 + 0.12, 0.0, 1.0) * PI)
			for sx: float in [-1.0, 1.0]:
				var tip: Vector3 = at + side * sx * wide + out * 0.09 - Vector3(0, 0.05, 0)
				for v: Array in [[at - out * 0.035, f], [at + out * 0.05, f], [tip, 1.0]]:
					st.set_normal((Vector3.UP + out * 0.25).normalized())
					st.set_uv(Vector2(0.5, float(v[1])))
					st.add_vertex(v[0])
	return st.commit()


static func mushroom_mesh() -> ArrayMesh:
	return MeshKit.column([[0.0, 0.10, 0.10], [0.28, 0.07, 0.07], [0.27, 0.27, 0.27], [0.36, 0.25, 0.25], [0.46, 0.14, 0.14], [0.49, 0.02, 0.02]], 12)


func _undergrowth() -> void:
	build_grass(132.0, 2.6)
	_grass_mat.set_shader_parameter("ground_color", Color(0.20, 0.32, 0.13))
	_grass_mat.set_shader_parameter("root_color", Color(0.08, 0.18, 0.07))
	_grass_mat.set_shader_parameter("tip_color", Color(0.36, 0.54, 0.20))
	_grass_mat.set_shader_parameter("dry_amount", 0.25)
	var fern_mat := ShaderMaterial.new()
	fern_mat.shader = load("res://shaders/fern.gdshader")
	var cap_mat := Mats.toon(Color(0.86, 0.72, 0.52), {"color2": Color(0.74, 0.26, 0.12), "gradient": 1.0, "grad_pow": 1.2, "outline": 0.008, "grain": 0.3, "grain_scale": 6.0})
	var fern: ArrayMesh = fern_mesh()
	var cap: ArrayMesh = mushroom_mesh()
	var cell := 37.5
	for cj in 8:
		for ci in 8:
			var ferns: Array = []
			var caps: Array = []
			for k in 330:
				var x: float = -L.HALF + (ci + rng.randf()) * cell
				var z: float = -L.HALF + (cj + rng.randf()) * cell
				var e: float = L.edge(x, z)
				if e < -1.6 or e > 11.0 or L.path(x, z) > 0.1 or L.height(x, z) < 0.0 - 0.3 or Vector2(x, z).distance_to(L.MOTHER) < 11.0:
					continue
				var s: float = rng.randf_range(0.8, 1.9)
				ferns.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s, s)), ground(x, z) - Vector3(0, 0.04, 0)))
				if k % 9 == 0:
					for m in 4:
						var mx: float = x + rng.randf_range(-0.9, 0.9)
						var mz: float = z + rng.randf_range(-0.9, 0.9)
						var ms: float = rng.randf_range(0.4, 1.3)
						caps.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(ms, ms, ms)), ground(mx, mz) - Vector3(0, 0.03, 0)))
			_batch(fern, fern_mat, ferns, PackedColorArray(), 75.0, false)
			_batch(cap, cap_mat, caps, PackedColorArray(), 50.0, false)


## The sunken lanes' sides: roots that come down out of the wood and hold them up, and boulders.
func _banks() -> void:
	var bark := Mats.toon(Color(0.26, 0.19, 0.14), {"color2": Color(0.40, 0.31, 0.22), "gradient": 1.0, "outline": 0.012, "grain": 0.5, "grain_scale": 3.0, "moss_amount": 0.6, "shade_soft": 0.08})
	var cells: Dictionary = {}
	var made := 0
	for t in 9000:
		if made >= 330:
			break
		var p := Vector2(rng.randf_range(-138.0, 138.0), rng.randf_range(-138.0, 138.0))
		var e: float = L.edge(p.x, p.y)
		if e < 4.6 or e > 6.4:
			continue
		made += 1
		var pts := PackedVector3Array()
		var wander: float = rng.randf_range(-0.7, 0.7)
		var fat: float = rng.randf_range(0.16, 0.42)
		for k in 9:
			pts.append(ground(p.x, p.y) + Vector3(0, fat * 0.12, 0))
			var g := Vector2(L.edge(p.x + 1.5, p.y) - L.edge(p.x - 1.5, p.y), L.edge(p.x, p.y + 1.5) - L.edge(p.x, p.y - 1.5))
			if g.length() < 0.01 or L.edge(p.x, p.y) < -1.0:
				break
			wander = clampf(wander + rng.randf_range(-0.55, 0.55), -1.0, 1.0)
			p -= g.normalized().rotated(wander) * 0.95
		if pts.size() < 4:
			continue
		var radii: Array = []
		for k2 in pts.size():
			radii.append(fat * (1.0 - 0.86 * k2 / (pts.size() - 1.0)))
		var key := Vector2i(int(floor(pts[0].x / 50.0)), int(floor(pts[0].z / 50.0)))
		if not cells.has(key):
			var fresh := SurfaceTool.new()
			fresh.begin(Mesh.PRIMITIVE_TRIANGLES)
			cells[key] = fresh
		(cells[key] as SurfaceTool).append_from(MeshKit.tube(pts, radii, 6), 0, Transform3D.IDENTITY)
	for key2: Vector2i in cells:
		part(self, (cells[key2] as SurfaceTool).commit(), bark)
	var stones := 0
	for t2 in 6000:
		if stones >= 150:
			break
		var x: float = rng.randf_range(-138.0, 138.0)
		var z: float = rng.randf_range(-138.0, 138.0)
		var e2: float = L.edge(x, z)
		if e2 < 0.9 or e2 > 5.0 or L.height(x, z) < -0.3 or L.path(x, z) > 0.02:
			continue
		stones += 1
		rock(x, z, rng.randf_range(0.35, 1.25))


## True where the treetop roads run: no crown may grow through them.
func _open_sky(p: Vector2) -> bool:
	for k in NestwoodVillage.HIGH_ROAD.size() - 1:
		if p.distance_to(Geometry2D.get_closest_point_to_segment(p, NestwoodVillage.HIGH_ROAD[k], NestwoodVillage.HIGH_ROAD[k + 1])) < 10.5:
			return true
	return false


func _trees() -> void:
	var lumps: Array[ArrayMesh] = []
	for i in 4:
		lumps.append(WorldVeg._blob(140 + i, 12, 6, 0.20, 0.45))
	var crowns: Array[ArrayMesh] = []
	for v in 3:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for k in 7:
			var r: float = rng.randf_range(0.42, 0.68)
			var a: float = k * 2.4 + v
			var at := Vector3(cos(a), 0, sin(a)) * (0.0 if k == 0 else rng.randf_range(0.45, 0.75)) + Vector3(0, 0.34 if k == 0 else rng.randf_range(-0.16, 0.2), 0)
			st.append_from(lumps[rng.randi() % 4], 0, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(r, r * 0.66, r)), at))
		crowns.append(st.commit())
	# a trunk with roots that grip the bank and a few bare boughs under the crown
	var ts := SurfaceTool.new()
	ts.begin(Mesh.PRIMITIVE_TRIANGLES)
	ts.append_from(MeshKit.tube(MeshKit.bezier(Vector3(0, -0.06, 0), Vector3(0.3, 0.35, 0), Vector3(-0.3, 0.7, 0.2), Vector3(0, 1.0, 0), 6), [1.35, 0.95, 0.82, 0.74, 0.66, 0.56, 0.42], 8), 0, Transform3D.IDENTITY)
	for k in 5:
		var a2: float = TAU * k / 5.0 + 0.3
		var o := Vector3(cos(a2), 0, sin(a2))
		ts.append_from(MeshKit.tube(PackedVector3Array([o * 0.6 + Vector3(0, 0.11, 0), o * 1.5 + Vector3(0, 0.045, 0), o * 2.7 + Vector3(0, -0.04, 0)]), [Vector2(0.45, 0.03), Vector2(0.34, 0.025), Vector2(0.1, 0.01)], 6), 0, Transform3D.IDENTITY)
	var trunk: ArrayMesh = ts.commit()
	var bark := Mats.toon(Color(0.27, 0.20, 0.15), {"color2": Color(0.36, 0.28, 0.20), "gradient": 1.0, "outline": 0.03, "grain": 0.55, "grain_scale": 1.6, "moss_amount": 0.9, "shade_soft": 0.08})
	var leaf := Mats.toon(Color.WHITE, {"color2": Color(0.50, 0.54, 0.50), "gradient": 1.0, "outline": 0.05, "outline_color": Color(0.03, 0.08, 0.04), "rim": 0.25, "shade_soft": 0.12, "grain": 0.5, "grain_scale": 1.1})
	var step := 9.6
	var per := 5
	var cells: int = int(ceil(L.SIZE / (step * per)))
	for cj in cells:
		for ci in cells:
			var trunks: Array = []
			var tops: Array = [[], [], []]
			var tints: Array = [[], [], []]
			var body := StaticBody3D.new()
			body.set_meta("nobake", true)
			add_child(body)
			for b in per:
				for a3 in per:
					var x: float = -L.HALF + (ci * per + a3 + rng.randf_range(0.12, 0.88)) * step
					var z: float = -L.HALF + (cj * per + b + rng.randf_range(0.12, 0.88)) * step
					if absf(x) > L.HALF - 1.0 or absf(z) > L.HALF - 1.0 or L.edge(x, z) < 3.2 or _open_sky(Vector2(x, z)):
						continue
					var tall: float = rng.randf_range(12.0, 20.0)
					var rad: float = tall * rng.randf_range(0.036, 0.050)
					var at := ground(x, z) - Vector3(0, 0.3, 0)
					var yaw := Basis(Vector3.UP, rng.randf() * TAU)
					trunks.append(Transform3D(yaw * Basis.from_scale(Vector3(rad, tall, rad)), at))
					var w: float = rng.randf_range(6.2, 8.4)
					var v2: int = rng.randi() % 3
					(tops[v2] as Array).append(Transform3D(yaw * Basis.from_scale(Vector3(w, w * 0.8, w)), at + Vector3(0, tall, 0)))
					var pal: Array[Color] = leaf_palette()
					(tints[v2] as Array).append(pal[3 if rng.randf() < 0.07 else rng.randi() % 3].darkened(rng.randf() * 0.2).srgb_to_linear())
					var cs := CollisionShape3D.new()
					var cy := CylinderShape3D.new()
					cy.radius = rad
					cy.height = tall
					cs.shape = cy
					cs.position = at + Vector3(0, tall * 0.5, 0)
					body.add_child(cs)
			_batch(trunk, bark, trunks)
			for v3 in 3:
				_batch(crowns[v3], leaf, tops[v3], PackedColorArray(tints[v3]))


# ---------------------------------------------------------------- the glades that turn strangers round

func _glades() -> void:
	var post := L.GLADE_A + Vector2(4.6, 1.6)
	signpost(post.x, post.y, -PI * 0.75, VERSE)
	# the first glade: a leaning arch over each way out, and a nest in each arch. One was hatched from.
	_arch(Vector2(-73.5, -94.5), Vector2(1, -0.95), "One egg, whole, and cold as a pebble. It has been cold a very long time.", 1)
	_arch(Vector2(-70.5, -81.4), Vector2(1, 0.18), "Twigs, a cobweb, and the spider, who would like you to leave.", 0)
	_arch(Vector2(-88.6, -69.5), Vector2(-0.35, 1), "Bits of shell, broken from the INSIDE, and one scrap of down as bright as a coal. Somebody got out of this one.", 2)
	# the second glade: a stone beside each way out. By one of them, somebody has been sitting.
	_seat(Vector2(-110.5, 21.5), "The stone is cold, and furred all over with moss. Nobody has touched it in years.", false)
	_seat(Vector2(-91.0, 33.8), "The moss is worn away in the shape of somebody sitting. A stub of candle, an apple core. The stone is still a little warm.", true)
	_seat(Vector2(-81.5, 19.0), "Cold. A snail has got halfway up it and lost interest.", false)
	# the third has nothing in it at all but a ring of mushrooms
	var cap: ArrayMesh = mushroom_mesh()
	var pale := Mats.toon(Color(0.86, 0.84, 0.74), {"color2": Color(0.62, 0.72, 0.70), "gradient": 1.0, "emission": Color(0.05, 0.10, 0.09), "outline": 0.01})
	var ring := WorldProps.body(self, Vector3.ZERO)
	for k in 26:
		var a: float = TAU * k / 26.0
		var q: Vector2 = L.GLADE_C + Vector2(cos(a), sin(a)) * (5.4 + sin(k * 2.7) * 0.3)
		part(ring, cap, pale, ground(q.x, q.y), Vector3.ONE * (0.8 + (k % 4) * 0.22), Vector3(0, a, 0.08))
	WorldProps.plaque(self, ground(L.GLADE_C.x, L.GLADE_C.y) + Vector3(0, 0.8, 0), "Look about", "Mushrooms in a ring. No nests here, and no stones. Two lanes go on into the mist, and there is the one you came in by.\n---\nFlick: \"Nothing to look AT. I don't like it. It's being clever.\"", 2.6)
	_mist_mat = ShaderMaterial.new()
	_mist_mat.shader = load("res://shaders/wood_mist.gdshader")
	for id: String in MISTS:
		var at: Vector2 = MISTS[id][0]
		var dir: Vector2 = (MISTS[id][1] as Vector2).normalized()
		for k2 in 5:
			var quad := QuadMesh.new()
			quad.size = Vector2(17.0, 8.5)
			var q2: Vector2 = at + dir * (k2 * 1.5 - 2.0)
			var mi := part(self, quad, _mist_mat, ground(q2.x, q2.y) + Vector3(0, 3.0, 0), Vector3.ONE, Vector3(0, atan2(-dir.x, -dir.y), 0))
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Two saplings that have grown together over a lane, with an old nest in the crook. inside: 0 bare, 1 an egg, 2 shells.
func _arch(p: Vector2, dir: Vector2, text: String, inside: int) -> void:
	var b := WorldProps.body(self, ground(p.x, p.y), atan2(dir.x, dir.y))
	var bark := WorldProps.mat("dark_wood")
	for sx: float in [-1.0, 1.0]:
		var pts := MeshKit.bezier(Vector3(sx * 2.9, -0.6, 0), Vector3(sx * 3.4, 1.9, 0.1), Vector3(sx * 1.6, 3.3, 0), Vector3(-sx * 0.7, 3.0 + sx * 0.12, 0.05 * sx), 10)
		part(b, MeshKit.tube(pts, [0.24, 0.19, 0.17, 0.16, 0.15, 0.14, 0.13, 0.11, 0.09, 0.06, 0.03], 8), bark)
		WorldProps.cyl(b, 0.2, 2.4, Vector3(sx * 3.0, 0, 0))
		for k in 5:
			part(b, _bush_meshes[k % 3], _bush_mats[k % 2], pts[4 + k] + Vector3(0, 0.22, (k % 2) * 0.2 - 0.1), Vector3.ONE * (0.42 - k * 0.03))
	var nest := Vector3(0.9, 2.05, 0.0)
	part(b, MeshKit.tube(PackedVector3Array([Vector3(0.9, 3.0, 0), Vector3(0.95, 2.6, 0.1), nest]), [0.03, 0.025, 0.02], 5), bark)
	part(b, MeshKit.column([[-0.16, 0.12, 0.12], [-0.05, 0.36, 0.36], [0.08, 0.42, 0.42]], 14, true, false), WorldProps.mat("nest"), nest)
	part(b, MeshKit.ring(0.40, 0.40, Vector2(0.10, 0.08), 16, 6), WorldProps.mat("nest"), nest + Vector3(0, 0.08, 0))
	if inside == 1:
		part(b, ball, Mats.toon(Color(0.62, 0.64, 0.66), {"outline": 0.01, "grain": 0.3}), nest + Vector3(0, 0.12, 0), Vector3(0.16, 0.21, 0.16), Vector3(0, 0, 0.3))
	elif inside == 2:
		var shell := Mats.toon(Color(1.0, 0.86, 0.62), {"color2": Color(1.0, 0.60, 0.28), "gradient": 1.0, "outline": 0.01, "double_sided": true, "emission": Color(0.16, 0.07, 0.01)})
		for k2 in 3:
			part(b, MeshKit.column([[0.0, 0.03, 0.03], [0.05, 0.11, 0.11], [0.15 + k2 * 0.02, 0.15, 0.15]], 9, true, false), shell, nest + Vector3(cos(k2 * 2.1) * 0.2, 0.10, sin(k2 * 2.1) * 0.2), Vector3.ONE, Vector3(0.7 * sin(k2 * 2.0), k2, 0.8 * cos(k2 * 1.4)))
	WorldProps.plaque(b, Vector3(0.9, 1.3, 0), "Look in the nest", text, 2.4)


func _seat(p: Vector2, text: String, used: bool) -> void:
	var b := WorldProps.body(self, ground(p.x, p.y), p.x)
	var stone := Mats.toon(Color(0.60, 0.56, 0.50) if used else Color(0.44, 0.48, 0.42), {"outline": 0.02, "grain": 0.35, "grain_scale": 2.0, "moss_amount": 0.0 if used else 1.0})
	part(b, _rock_meshes[1], stone, Vector3(0, 0.3, 0), Vector3(1.0, 0.62, 0.85))
	WorldProps.cyl(b, 0.8, 0.8)
	if used:
		part(b, MeshKit.column([[0.0, 0.06, 0.06], [0.13, 0.055, 0.055]], 8), Mats.toon(Color(0.95, 0.90, 0.76), {"outline": 0.006}), Vector3(0.95, 0.05, 0.5))
		part(b, ball, Mats.toon(Color(0.72, 0.52, 0.22), {"outline": 0.006}), Vector3(1.05, 0.1, 0.15), Vector3(0.05, 0.08, 0.05))
		part(b, MeshKit.round_box(Vector3(0.9, 0.05, 0.6), 0.02, 0.05), WorldProps.cloth(Color(0.60, 0.24, 0.18)), Vector3(0.05, 0.86, 0), Vector3.ONE, Vector3(0, 0.3, 0.05))
	else:
		for k in 4:
			part(b, _bush_meshes[k % 3], _bush_mats[0], Vector3(cos(k * 1.8) * 0.5, 0.62, sin(k * 1.8) * 0.4), Vector3(0.36, 0.16, 0.36))
	WorldProps.plaque(b, Vector3(0, 0.8, 0), "Put a hand on the stone", text, 2.4)


## What each mist does: [where she comes out, which way she faces there, moved on?]
func leads_to(id: String) -> Array:
	var known: bool = GameState.flag("nest_known")
	match id:
		"a_south":
			return [Vector2(-98.5, 2.0), L.GLADE_B, true]
		"a_east" when known:
			return [Vector2(-57.0, -21.5), L.HOLLOW, true]
		"b_south":
			return [Vector2(-3.0, -107.0), L.GLADE_C, true]
		"b_back":
			return [L.GLADE_A + Vector2(-1.0, 5.0), L.GLADE_A, true]
		"c_back":
			return [Vector2(-57.0, -21.5), L.HOLLOW, true]
		"h_back":
			return [Vector2(-66.0, -81.0), L.GLADE_A, true]
	var glade: Vector2 = {"a": L.GLADE_A, "b": L.GLADE_B, "c": L.GLADE_C}[id[0]]
	return [glade + Vector2(1.5, 1.5), glade + Vector2(4.0, -6.0), false]


func _turn(id: String, ember: EmberPlayer) -> void:
	turning = true
	var to: Array = leads_to(id)
	var main: Node = get_tree().get_first_node_in_group("main")
	ember.frozen = true
	await create_tween().tween_property(main.hud, "fade", 1.0, 0.4).finished
	var at: Vector2 = to[0]
	var face: Vector2 = (to[1] as Vector2) - at
	var spot: Vector3 = ground(at.x, at.y) + Vector3(0, 0.3, 0)
	if ember.mount != null and is_instance_valid(ember.mount):
		ember.mount.global_position = spot
		ember.mount.rotation.y = atan2(face.x, face.y)
	ember.global_position = spot
	ember.velocity = Vector3.ZERO
	ember.rotation.y = atan2(face.x, face.y)
	main.rig.global_position = spot + Vector3(0, 1.35, 0)
	main.rig.yaw = ember.rotation.y + PI
	await get_tree().physics_frame
	ember.frozen = false
	if not bool(to[2]):
		_say(LOST[mini(_lost, LOST.size() - 1)])
		_lost += 1
	elif id == "c_back" and not GameState.flag("nest_known"):
		GameState.flags["nest_known"] = true
		_say("The mist thins, and there are LIGHTS in it: windows, high up, higher than windows ought to be.\n---\nFlick: \"The only way we knew was the way we came. Ha! That's either very wise or very annoying.\"\n---\nFlick: \"I think the wood knows us now. From the first glade, the lane past the spider's nest should bring us straight here.\"")
		GameState.set_objective("Climb to Highbough and find someone who knows the wood")
		GameState.save_game()
	await create_tween().tween_property(main.hud, "fade", 0.0, 0.5).finished
	turning = false


func _say(t: String) -> void:
	for chunk: String in t.split("\n---\n"):
		GameState.show_message(chunk)


func _process(delta: float) -> void:
	super._process(delta)
	var day: float = GameState.daylight()
	_shaft_mat.set_shader_parameter("strength", 0.20 * day)
	for s in _shafts:
		s.visible = day > 0.05
	var ember := get_tree().get_first_node_in_group("player") as EmberPlayer
	if ember == null or turning or ember.frozen:
		return
	var p := Vector2(ember.global_position.x, ember.global_position.z)
	for id: String in MISTS:
		if p.distance_to(MISTS[id][0]) < 4.4 and ember.global_position.y < height_at(p.x, p.y) + 3.0 and L.edge(p.x, p.y) < 3.0:
			_turn(id, ember)
			return


# ---------------------------------------------------------------- the Cuttings, the Still Pool, the Mother Tree

func _cuttings() -> void:
	var bark := Mats.toon(Color(0.33, 0.27, 0.22), {"outline": 0.025, "grain": 0.5, "grain_scale": 2.0, "moss_amount": 0.7})
	var cut := Mats.toon(Color(0.72, 0.58, 0.38), {"outline": 0.0, "grain": 0.4, "grain_scale": 5.0})
	for e: Array in [[-9.0, -8.0, 1.9, 1.3], [4.0, -13.0, 2.3, 1.0], [12.0, -3.0, 1.7, 1.6], [7.0, 11.0, 2.0, 1.1], [-8.0, 11.0, 1.5, 0.9], [-1.0, 1.0, 2.6, 6.8]]:
		var q: Vector2 = L.CUTTINGS + Vector2(e[0], e[1])
		var r: float = e[2]
		var h: float = e[3]
		var b := WorldProps.body(self, ground(q.x, q.y) - Vector3(0, 0.3, 0), r * 3.0)
		part(b, MeshKit.column([[0.0, r * 1.5, r * 1.4], [0.5, r * 1.08, r * 1.05], [h + 0.2, r * 0.96, r], [h + 0.3, r * 0.93, r * 0.96]], 16), bark)
		part(b, MeshKit.column([[0.0, r * 0.86, r * 0.89], [0.04, r * 0.84, r * 0.87]], 16), cut, Vector3(0, h + 0.29, 0))
		for k in 3:
			part(b, MeshKit.ring(r * (0.22 + k * 0.2), r * (0.23 + k * 0.2), Vector2(0.025, 0.012), 20, 4), bark, Vector3(0, h + 0.335, 0))
		for k2 in 6:
			var a: float = TAU * k2 / 6.0 + r
			var o := Vector3(cos(a), 0, sin(a))
			part(b, MeshKit.tube(PackedVector3Array([o * r * 0.8 + Vector3(0, 0.7, 0), o * r * 1.5 + Vector3(0, 0.38, 0), o * r * 2.2 + Vector3(0, 0.05, 0)]), [0.38, 0.28, 0.08], 7), bark)
		WorldProps.cyl(b, r * 0.96, h + 0.33)
	var log_ := WorldProps.body(self, ground(L.CUTTINGS.x - 1.0, L.CUTTINGS.y - 9.0) + Vector3(0, 0.75, 0), 0.5)
	part(log_, MeshKit.tube(PackedVector3Array([Vector3(-5, 0, 0), Vector3(0, 0.1, 0.1), Vector3(5, 0, 0)]), [0.95, 0.9, 0.8], 12), bark)
	WorldProps.collider(log_, Vector3(10, 1.5, 1.5), Vector3.ZERO)
	WorldProps.plaque(self, ground(L.CUTTINGS.x - 10.0, L.CUTTINGS.y + 3.0) + Vector3(0, 1, 0), "Read the axe-post", "An axe, driven into a post so long ago that the post has grown round it. Under it, cut deep:\n---\nWE TOOK SEVEN. THE BIRDS LEFT AFTER THE SEVENTH. WE ARE SORRY AND WE LIVE UPSTAIRS NOW.", 2.6)
	var post := WorldProps.body(self, ground(L.CUTTINGS.x - 10.0, L.CUTTINGS.y + 3.0))
	part(post, MeshKit.column([[-0.2, 0.2, 0.2], [1.25, 0.17, 0.17]], 9), bark)
	part(post, MeshKit.tube(PackedVector3Array([Vector3(0.1, 1.15, 0), Vector3(0.6, 1.4, 0), Vector3(1.0, 1.5, 0.05)]), [0.035, 0.03, 0.035], 6), WorldProps.mat("pale_wood"))
	part(post, MeshKit.round_box(Vector3(0.3, 0.36, 0.06), 0.03, 0.03), WorldProps.mat("iron"), Vector3(0.1, 1.12, 0))
	WorldProps.cyl(post, 0.2, 1.3)


func _pool() -> void:
	water(Vector3(L.POOL.x, L.POOL_Y, L.POOL.y), L.POOL_R + 1.0)
	water_zones.append([L.POOL, L.POOL_R + 1.0, L.POOL_Y])
	var pad := Mats.toon(Color(0.22, 0.44, 0.20), {"outline": 0.01, "grain": 0.3})
	var b := WorldProps.body(self, Vector3(L.POOL.x, L.POOL_Y + 0.02, L.POOL.y))
	for k in 22:
		var a: float = k * 2.4
		var r: float = 7.0 + fmod(k * 3.7, 6.0)
		part(b, MeshKit.column([[0.0, 0.5, 0.5], [0.03, 0.46, 0.46]], 10), pad, Vector3(cos(a) * r, 0, sin(a) * r), Vector3.ONE * (0.6 + fmod(k * 0.37, 0.7)))


## The Mother Tree: the oldest thing in the wood, dead at the top and still warm at the root. The way in is shut.
func _mother_tree() -> void:
	var bark := Mats.toon(Color(0.47, 0.41, 0.35), {"color2": Color(0.68, 0.62, 0.54), "gradient": 1.0, "outline": 0.05, "grain": 0.6, "grain_scale": 0.9, "moss_amount": 0.6, "shade_soft": 0.07})
	var dark := Mats.toon(Color(0.10, 0.06, 0.05), {"outline": 0.0, "rim": 0.0})
	var gold := WorldProps.mat("gold")
	var nest := WorldProps.mat("nest")
	var face: float = atan2(-1.0, -1.0)
	var t := WorldProps.body(self, ground(L.MOTHER.x, L.MOTHER.y) - Vector3(0, 0.8, 0), face)
	part(t, MeshKit.column([[0.0, 8.6, 8.4], [2.0, 7.2, 7.0], [6.0, 5.9, 6.1], [14.0, 5.2, 5.0], [24.0, 4.6, 4.8], [34.0, 3.4, 3.2], [40.0, 1.5, 1.7]], 26), bark)
	WorldProps.cyl(t, 6.2, 40.0)
	for k in 13:
		var a: float = TAU * k / 13.0 + 0.24
		if absf(angle_difference(a, PI * 0.5)) < 0.36:
			continue                                   # the door stands between two roots
		var o := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-sin(a), 0, cos(a)) * sin(k * 2.3) * 1.6
		var ln: float = 11.5 + sin(k * 1.7) * 2.2
		var pts := MeshKit.bezier(o * 4.8 + Vector3(0, 5.2, 0), o * 7.4 + Vector3(0, 3.4, 0), o * 9.0 + side + Vector3(0, 1.9, 0), o * ln + side * 1.6 + Vector3(0, 0.3, 0), 8)
		part(t, MeshKit.tube(pts, [1.7, 1.6, 1.45, 1.3, 1.1, 0.95, 0.75, 0.55, 0.25], 9), bark)
		Outdoor.limb_collider(t, pts[2], pts[7], 0.95)
	for k2 in 11:
		var a2: float = k2 * 2.4
		var o2 := Vector3(cos(a2), 0, sin(a2))
		var y: float = 19.0 + k2 * 1.8
		var bough := MeshKit.bezier(o2 * 3.0 + Vector3(0, y, 0), o2 * 8.0 + Vector3(0, y + 1.5, 0), o2 * 11.0 + Vector3(0, y + 5.0, 0), o2 * (15.0 - k2 * 0.4) + Vector3(0, y + 4.0 + (k2 % 3) * 2.0, 0), 8)
		part(t, MeshKit.tube(bough, [1.3, 1.15, 1.0, 0.85, 0.7, 0.55, 0.42, 0.28, 0.08], 8), bark)
		var perch: Vector3 = bough[5]
		part(t, WorldProps.mesh("big_nest", func() -> Mesh: return MeshKit.ring(1.0, 1.0, Vector2(0.34, 0.26), 16, 6)), nest, perch + Vector3(0, 0.8, 0), Vector3(1.8, 1.9, 1.8))
	# the door: a tall pointed hollow, a ring of gold set round an egg-shaped nothing
	# (the trunk swells toward its foot, so the way in stands out from it like a hood: arch behind arch)
	for deep in 4:
		var arch := PackedVector3Array()
		var radii: Array = []
		for k3 in 17:
			var a3: float = PI * k3 / 16.0
			arch.append(Vector3(-cos(a3) * (2.35 + 0.10 * deep), 0.35 + sin(a3) * (5.75 + 0.10 * deep), 8.10 - 0.62 * deep + 0.08 * sin(k3 * 2.0 + deep)))
			radii.append(0.50 + 0.06 * sin(k3 * 1.7 + deep * 2.0))
		part(t, MeshKit.tube(arch, radii, 9, Vector3.BACK), bark)
	part(t, ball, dark, Vector3(0, 0.35, 7.82), Vector3(2.3, 5.7, 0.10))
	for sx: float in [-1.0, 1.0]:
		_tree_leaves.append([_tree_leaf(t, sx, gold), sx * 1.30])
	_tree_dark = dark
	_tree = t
	var door := Interactable.new("Go into the Mother Tree", 3.0, _enter_tree_door)
	door.position = Vector3(0, 1.7, 8.9)
	t.add_child(door)
	# a flat stone, and the girl on it
	var slab := WorldProps.body(self, ground(L.MOTHER.x - 15.5, L.MOTHER.y - 5.0), face + 0.35)
	WorldProps.box(slab, Vector3(2.6, 3.2, 0.5), Vector3(0, 1.4, 0), WorldProps.mat("old_stone"))
	WorldProps.painting(slab, Vector3(0, 1.62, 0.262), Vector2(2.35, 2.35), Color(0.24, 0.42, 0.24), 4, false, 0.8)
	WorldProps.plaque(slab, Vector3(0, 1.4, 0.6), "Look at the painted stone", "A girl in a green forester's smock, red hair standing up like fire, setting an egg down in a nest as carefully as you would set down a full cup.\n---\nFlick: \"...She looks like she's done it before.\"", 2.6)


## One half of the tree's own door: staves of heartwood, cut to the arch, with half of the gold that goes round the
## egg-shaped hollow. The two halves open outward, the way a bud does.
func _tree_leaf(t: Node3D, sx: float, gold: Material) -> Node3D:
	var hinge := Node3D.new()
	hinge.set_meta("nobake", true)
	hinge.position = Vector3(sx * 2.05, 0, 8.12)
	t.add_child(hinge)
	var heart := Mats.toon(Color(0.52, 0.33, 0.19), {"color2": Color(0.30, 0.17, 0.10), "gradient": 1.0, "outline": 0.014, "grain": 0.6, "grain_scale": 3.0})
	var pale := Mats.toon(Color(0.66, 0.45, 0.26), {"color2": Color(0.38, 0.22, 0.13), "gradient": 1.0, "outline": 0.012, "grain": 0.6, "grain_scale": 3.4})
	for k in 5:
		var x: float = 0.21 + k * 0.405
		var from_mid: float = 2.05 - x
		var top: float = 0.55 + 5.25 * sqrt(maxf(0.0, 1.0 - pow(from_mid / 2.3, 2.0)))
		var pts := PackedVector3Array([Vector3(-sx * x, 0.3, 0), Vector3(-sx * x, lerpf(0.3, top, 0.35), 0.04 * sin(k * 2.0)), Vector3(-sx * x, lerpf(0.3, top, 0.7), 0.03 * sin(k * 3.0)), Vector3(-sx * (x + 0.04), top, -0.16)])
		part(hinge, MeshKit.tube(pts, [Vector2(0.215, 0.13), Vector2(0.222, 0.15), Vector2(0.215, 0.14), Vector2(0.16, 0.09)], 9, Vector3.RIGHT), heart if k % 2 == 0 else pale)
	# half of the hollow, and the gold round it, on the edge where they meet
	for ring: Array in [[0.78, 1.05, 0.10], [1.15, 1.45, 0.05]]:
		var pts := PackedVector3Array()
		var fat: Array = []
		for i in 15:
			var a: float = -PI * 0.5 + PI * i / 14.0
			pts.append(Vector3(-sx * (2.03 - cos(a) * float(ring[0])), 3.0 + sin(a) * float(ring[1]), 0.21))
			fat.append(ring[2])
		part(hinge, MeshKit.tube(pts, fat, 8, Vector3.BACK), gold)
	var hollow := Mats.toon(Color(0.07, 0.04, 0.03), {"outline": 0.0, "rim": 0.0})
	var bowl := part(hinge, MeshKit.shaped_column([[-0.98, 0.10, 0.03, 0.0], [-0.6, 0.30, 0.03, 0.0], [0.0, 0.36, 0.03, 0.0], [0.6, 0.27, 0.03, 0.0], [0.98, 0.08, 0.03, 0.0]], 14), hollow, Vector3(-sx * 1.68, 3.0, 0.20))
	bowl.scale.z = 1.0
	for i in 5:
		var a: float = -PI * 0.5 + PI * (i + 0.5) / 5.0
		part(hinge, MeshKit.tube(PackedVector3Array([Vector3(-sx * (2.03 - cos(a) * 1.22), 3.0 + sin(a) * 1.55, 0.18), Vector3(-sx * (2.03 - cos(a) * 1.85), 3.0 + sin(a) * 2.35, 0.14)]), [0.06, 0.015], 5), gold)
	return hinge


## The door has no handle and wants none: it knows a lit lamp when it sees one.
func _enter_tree_door() -> void:
	if village.lit_count() < NestwoodVillage.LAMPS.size():
		_say("Under the bark, very slow: warm. Not warm. Warm.\n---\nIn the middle of the door is a hollow the size and shape of an egg, with nothing in it. The wood does not move.\n---\nFlick: \"It's holding its breath. All those lamps in Highbough used to mean 'come in, somebody's home'. How many are lit?\"")
		return
	if not GameState.flag("nw_door_open"):
		GameState.flags["nw_door_open"] = true
		_say("Far behind you, over the tops of the trees, five lamps are burning. Under your hand the wood lets go of a breath it has been holding for a hundred years.\n---\nThe door opens. The egg-shaped hollow in it goes past, empty, as if it were looking at you.")
	Threshold.enter(self, "heartwood", {"at": _tree.to_global(Vector3(0, 0.8, 8.0)), "way": -_tree.global_basis.z, "leaves": _tree_leaves, "warm": [[_tree_dark, Color(0.95, 0.52, 0.14)]], "glow": Color(1.0, 0.76, 0.38), "deep": 0.5, "stand": 2.2,
		"sounds": [[0.0, "step_wood", -4.0, 0.35], [0.1, "stone", -9.0, 0.55], [0.35, "step_wood", -7.0, 0.42], [0.6, "rustle", -8.0, 0.5], [0.7, "wisp", -14.0, 0.6]]})


# ---------------------------------------------------------------- what else lives here

## Trouble keeps out of the glades that have to be read, off the village's green, and clear of every place
## the mist sets her down.
func _foes() -> void:
	for p: Vector2 in [Vector2(-103, -103), Vector2(61, -8), Vector2(-33, 63), Vector2(-52, 74), Vector2(88, -44), Vector2(98, 100)]:
		var d := FoeDropnest.new()
		d.position = ground(p.x, p.y) + Vector3(0, 0.1, 0)
		add_child(d)
	for q: Vector2 in [Vector2(103, -26), Vector2(68, 98)]:
		FoeTwigling.pack(self, ground(q.x, q.y) + Vector3(0, 0.1, 0), 3)
	var s := FoeSitter.new()
	s.position = ground(103, 72) + Vector3(0, 0.1, 0)
	s.rotation.y = -PI * 0.5
	add_child(s)
	var k := FoeSkimmer.new()
	k.position = Vector3(L.POOL.x - 5.0, L.POOL_Y, L.POOL.y - 5.0)
	add_child(k)
	var g := FoeGloam.new()                  # by day it is only a shadow
	g.position = ground(90, -20) + Vector3(0, 0.1, 0)
	add_child(g)


# ---------------------------------------------------------------- light through the crowns, and things to find

func _shine() -> void:
	_shaft_mat = ShaderMaterial.new()
	_shaft_mat.shader = load("res://shaders/wood_shaft.gdshader")
	for e: Array in [[-86.0, -86.0], [-81.0, -80.0], [-104.0, -103.0], [-95.0, 22.0], [-100.0, 15.0], [18.0, -103.0], [24.0, -108.0], [-6.0, 12.0], [12.0, 2.0], [6.0, 32.0], [-26.0, 6.0], [30.0, 24.0], [-48.0, 92.0], [92.0, -28.0], [100.0, -38.0], [70.0, 70.0], [76.0, 62.0], [60.0, -8.0]]:
		var r: float = rng.randf_range(0.7, 1.9)
		var beam := MeshKit.tube(PackedVector3Array([Vector3(0, 0, 0), Vector3(3.2, 9, 2.0), Vector3(6.4, 18, 4.0)]), [r * 1.5, r * 1.15, r * 0.8], 12, Vector3.RIGHT, false, false)
		var mi := part(self, beam, _shaft_mat, ground(e[0], e[1]) - Vector3(0, 0.4, 0))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_shafts.append(mi)


func _finds() -> void:
	for e: Array in [[-104.0, -101.0, 1], [-90.0, -88.0, 1], [-120.0, 30.0, 5], [-70.0, 24.0, 1], [54.0, -110.0, 5], [22.0, -84.0, 1], [-48.0, -13.0, 1], [-28.0, 56.0, 1], [54.0, -5.0, 1], [104.0, -22.0, 5], [94.0, 98.0, 5], [58.0, 64.0, 1], [-14.0, 30.0, 1], [20.0, -14.0, 1]]:
		VillageBuild.kept_stone(self, "nw_s%d" % int(float(e[0]) * 7.0 + float(e[1])), int(e[2]), ground(e[0], e[1]))
	# on the bed of the pool
	VillageBuild.kept_stone(self, "nw_deep", 20, ground(L.POOL.x - 3.0, L.POOL.y - 2.0))
	var cage := CagedPhoenix.new("nestwood_deep")
	cage.position = ground(L.CUTTINGS.x + 13.0, L.CUTTINGS.y - 10.0)
	add_child(cage)
	var c1 := WorldCache.new("nw_mother", true, 0, "Tucked behind the painted stone, where only somebody looking for a story would look.")
	c1.position = ground(L.MOTHER.x - 18.0, L.MOTHER.y - 7.5)
	c1.rotation.y = -2.4
	add_child(c1)
	# the ground road to the Mother Tree is grown shut: it burns, but by then she has seen where it goes
	var hedge := WorldBramble.new("nestwood_low_road", 13.0, 4.5, 2.2)
	hedge.regrow = not GameState.flag("nw_low_road")
	hedge.position = ground(L.HEDGE.x, L.HEDGE.y)
	hedge.rotation.y = PI * 0.25
	add_child(hedge)
	hedge.burned.connect(func() -> void:
		if hedge.regrow:
			_say("It burns, and it is back before the smoke has gone.\n---\nFlick: \"Same trick as the front door. Whatever's down there wants us to come the way the birds came. Over the top.\""))
	var free := Area3D.new()
	var cs := CollisionShape3D.new()
	var sh := SphereShape3D.new()
	sh.radius = 26.0
	cs.shape = sh
	free.add_child(cs)
	free.position = ground(L.MOTHER.x, L.MOTHER.y)
	free.body_entered.connect(func(b: Node3D) -> void:
		if b is EmberPlayer and not GameState.flag("nw_low_road"):
			GameState.flags["nw_low_road"] = true
			hedge.regrow = false
			hedge.burnt = false
			_say("Flick: \"Oh. Oh, that's a TREE. ...The thorns on the low road just sighed, did you hear? I think they'd burn properly now.\"")
			GameState.set_objective("Go into the Mother Tree"))
	add_child(free)
