class_name WorldField
extends Node3D
## Everything that makes Sunreach Field a place to explore rather than a crossroads: the shape of the land
## (Kite Hill, the keep's mound, the Millbrook and its valley, the Rising Canyon, Nestwood's bank), the
## landmarks on the horizon, the farm, the errands and the hidden things. Field calls shape() from its
## height_at and adds one of these as a child named "WorldField".

const KITE := Vector2(-80, 70)
const NEEDLE := Vector2(-104, 70)
const KEEP := Vector2(-95, -95)
const FARM := Vector2(92, -44)
const KNOLL := Vector2(40, -80)
const CANYON_X := 85.0
const NEST := Vector2(150, 150)          # centre of the quarter-circle bank Nestwood stands on
const NEST_R := 62.0
const NEST_GATE := Vector2(106.2, 106.2)
const STREAM: Array[Vector2] = [Vector2(85, -112), Vector2(70, -70), Vector2(52, -30), Vector2(56, 0), Vector2(62, 30), Vector2(50, 60), Vector2(45, 78)]
const STREAM_LEN := 200.4
const BRIDGE := Vector2(56, 0)
const DOCK_END := Vector2(0, 79.2)

var f: Field
var rings: WorldRings
var jory: Villager
var fishing: WorldFishing
var nest_gate: WorldBramble
var chick: TruePhoenix
var moon_cache: WorldCache
var needle_top := Vector3.ZERO
var hill_top := Vector3.ZERO
var tufts: WorldTufts
var heron: WorldHeron
var thornbacks: Array[WorldThornback] = []
var _wind_told := 0.0
var _wind_fx: CPUParticles3D
var _smoke: Array[MeshInstance3D] = []
var _t := 0.0
var _nest_crowns: Array[Node3D] = []


# ---------------------------------------------------------------- the shape of the land

## [distance to the Millbrook, 0..1 how far along it] for a point.
static func stream_at(x: float, z: float) -> Vector2:
	var p := Vector2(x, z)
	var best: float = 1e9
	var best_t: float = 0.0
	var run: float = 0.0
	for i in STREAM.size() - 1:
		var a: Vector2 = STREAM[i]
		var b: Vector2 = STREAM[i + 1]
		var ab: Vector2 = b - a
		var u: float = clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
		var d: float = p.distance_to(a + ab * u)
		if d < best:
			best = d
			best_t = (run + ab.length() * u) / STREAM_LEN
		run += ab.length()
	return Vector2(best, best_t)


static func stream_bed(t: float) -> float:
	return lerpf(1.2, -1.0, t)


## Reshapes the field's base terrain. `h` is what Field.height_at worked out.
static func shape(x: float, z: float, h: float) -> float:
	if GameState.bare:
		return h
	# the Rising Canyon: a cleft through the northern mountains
	if z < -100.0 and absf(x - CANYON_X) < 20.0:
		var m: float = (1.0 - smoothstep(5.0, 12.0, absf(x - CANYON_X - sin(z * 0.08) * 3.0))) * smoothstep(-102.0, -112.0, z) * smoothstep(-160.0, -148.0, z)
		h = lerpf(h, 1.4 + (-110.0 - z) * 0.03, m)
	# the Millbrook's valley
	if x > 24.0 and x < 106.0 and z > -133.0 and z < 99.0:
		var s: Vector2 = stream_at(x, z)
		if s.x < 20.0:
			h = lerpf(h, stream_bed(s.y) + 0.9 * smoothstep(2.6, 7.5, s.x), 1.0 - smoothstep(9.0, 20.0, s.x))
	# Kite Hill, clean and round on a flat apron
	var kd: float = Vector2(x - KITE.x, z - KITE.y).length()
	if kd < 62.0:
		h = lerpf(h, 16.0 * exp(-kd * kd / 340.0) + 0.5, 1.0 - smoothstep(40.0, 62.0, kd))
	# the keep's mound
	var bd: float = Vector2(x - KEEP.x, z - KEEP.y).length()
	if bd < 32.0:
		h = lerpf(h, 9.0, 1.0 - smoothstep(15.0, 32.0, bd))
	# the farm's level ground, the moon-stones' knoll
	var fd: float = Vector2(x - FARM.x, z - FARM.y).length()
	if fd < 32.0:
		h = lerpf(h, 0.9, (1.0 - smoothstep(17.0, 32.0, fd)) * 0.9)
	var nd: float = Vector2(x - KNOLL.x, z - KNOLL.y).length()
	if nd < 16.0:
		h = lerpf(h, 4.5, 1.0 - smoothstep(4.0, 16.0, nd))
	# Nestwood stands on a steep bank; one worn ramp climbs it
	var wd: float = Vector2(x - NEST.x, z - NEST.y).length()
	if wd < NEST_R + 14.0 and x < 152.0 and z < 152.0:
		var ang: float = absf(angle_difference(atan2(z - NEST.y, x - NEST.x), -PI * 0.75))
		var ramp: float = 1.0 - smoothstep(0.08, 0.15, ang)
		var edge: float = lerpf(smoothstep(NEST_R, NEST_R - 4.5, wd), smoothstep(NEST_R + 12.0, NEST_R - 8.0, wd), ramp)
		h = lerpf(h, 7.5 + h * 0.2, edge)
	return h


## False where scattered trees, rocks and grass should keep clear of something built.
static func clear(x: float, z: float) -> bool:
	if GameState.bare:
		return true
	if Vector2(x - KEEP.x, z - KEEP.y).length() < 17.0 or Vector2(x - FARM.x, z - FARM.y).length() < 20.0:
		return false
	if Vector2(x - KITE.x, z - KITE.y).length() < 5.0 or Vector2(x - NEEDLE.x, z - NEEDLE.y).length() < 5.0 or Vector2(x - KNOLL.x, z - KNOLL.y).length() < 7.0:
		return false
	if x > 24.0 and x < 106.0 and z > -133.0 and z < 99.0 and stream_at(x, z).x < 5.2:
		return false
	if absf(x - CANYON_X) < 12.0 and z < -104.0:
		return false
	if Vector2(x - NEST_GATE.x, z - NEST_GATE.y).length() < 9.0:
		return false
	return true


func _init(field: Field) -> void:
	f = field
	name = "WorldField"
	_horizon()
	_millbrook()
	_kite_hill()
	_keep()
	_farm()
	_canyon()
	_nestwood()
	_wayside()
	_errands()
	_creatures()
	f.places = [[Vector2.ZERO, 16.0, "circle"], [Field.TOWER, 12.0, "herons_watch"], [Vector2(0, 76), 9.0, "mirrormere"], [Field.ISLE, 9.0, "mirrormere"],
		[KITE, 16.0, "kite_hill"], [KEEP, 26.0, "burnt_keep"], [FARM, 22.0, "mill"], [NEST_GATE, 16.0, "nestwood"], [Vector2(CANYON_X, -114), 13.0, "canyon"],
		[Vector2(0, Field.PASS_Z + 10.0), 14.0, "pyre_pass"], [Vector2(0, Field.PASS_Z - 10.0), 7.0, "mount_pyre"]]
	f.surface_zones.append([Vector2(0, 75), 5.5, "wood"])
	f.surface_zones.append([Vector2.ZERO, 3.0, "stone"])
	# Nestwood's giants are too far off to be seen swaying: they are merged with everything else that stands still
	for c in _nest_crowns:
		f._crowns.erase(c)
	WorldProps.cull_small_things(f)
	var split: int = f.get_meta("world_from", 0)
	WorldProps.merge_static(f, f._crowns, split)
	WorldProps.merge_static(f, f._crowns, 0, split).set_meta("base", true)
	f.exit_to("town", Field.TOWN_X - 4.2, 0.0, 3.2, "@day", "\"Gate's shut till sun-up,\" the guard calls down. \"Nobody in after dusk - there are things walking the field. Find a fire and wait for morning.\"")


# ---------------------------------------------------------------- the horizon

func _horizon() -> void:
	# Mount Pyre: tall enough to stand over the pass, with a glowing crown and a plume that climbs
	var rock := Mats.toon(Color(0.36, 0.30, 0.32), {"color2": Color(0.20, 0.14, 0.16), "gradient": 0.9, "outline": 0.0, "grain": 0.35, "grain_scale": 0.12, "shade_soft": 0.15})
	var peak := Node3D.new()
	peak.position = Vector3(0, 0, -390)
	add_child(peak)
	WorldProps.part(peak, MeshKit.column([[0.0, 250.0, 190.0], [40.0, 165.0, 128.0], [95.0, 100.0, 80.0], [150.0, 56.0, 47.0], [186.0, 35.0, 31.0], [202.0, 28.0, 26.0]], 24, true, false), rock)
	var glow := Mats.toon(Color(1.0, 0.4, 0.05), {"emission": Color(5.0, 1.6, 0.2), "outline": 0.0})
	WorldProps.part(peak, MeshKit.column([[195.0, 28.5, 26.5], [201.0, 22.0, 20.0]], 20), glow)
	# lava veins down the near face
	for k in 3:
		var x0: float = (k - 1) * 13.0
		WorldProps.part(peak, MeshKit.tube(PackedVector3Array([Vector3(x0, 200, 25.5), Vector3(x0 * 1.6 + 4, 172, 36), Vector3(x0 * 2.3 - 5, 130, 58), Vector3(x0 * 3.0 + 3, 92, 83), Vector3(x0 * 3.4, 60, 108)]), [2.6, 2.4, 2.0, 1.4, 0.3], 5), glow)
	var smoke_mat := StandardMaterial3D.new()
	smoke_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smoke_mat.albedo_color = Color(0.30, 0.25, 0.27)
	smoke_mat.disable_fog = true
	for k in 8:
		var puff := WorldProps.part(peak, WorldProps.mesh("cloud", func() -> Mesh: return MeshKit.blob(301, 0.30, 1.4, 0.45)), smoke_mat)
		puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_smoke.append(puff)
	var crater := OmniLight3D.new()
	crater.light_color = Color(1.0, 0.45, 0.1)
	crater.light_energy = 6.0
	crater.omni_range = 120.0
	crater.position = Vector3(0, 215, 0)
	peak.add_child(crater)
	# far ranges all round, pale with distance, so the world goes on past the field
	var far := StandardMaterial3D.new()
	far.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	far.albedo_color = Color(0.50, 0.52, 0.66)
	far.vertex_color_use_as_albedo = false
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	for k in 22:
		var a: float = TAU * k / 22.0 + rng.randf_range(-0.08, 0.08)
		if absf(angle_difference(a, PI)) < 0.5:
			continue      # leave the north to Mount Pyre (a = PI points at -z here)
		var d: float = rng.randf_range(360.0, 430.0)
		var hgt: float = rng.randf_range(70.0, 150.0)
		var m := WorldProps.part(self, WorldProps.mesh("far_peak", func() -> Mesh: return MeshKit.column([[0.0, 1.0, 1.0], [0.45, 0.62, 0.62], [0.8, 0.26, 0.26], [1.0, 0.03, 0.03]], 7, false, true)), far, Vector3(sin(a) * d, -5.0, cos(a) * d), Vector3(hgt * rng.randf_range(0.9, 1.5), hgt, hgt * rng.randf_range(0.9, 1.5)), Vector3(0, rng.randf() * 3.0, 0))
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# the Roost, away west over the gorge: its crown glows above the hills from anywhere on the field
	var roost := Node3D.new()
	roost.position = Vector3(-262, 2, 0)
	add_child(roost)
	var trunk := MeshKit.bezier(Vector3.ZERO, Vector3(3, 22, 0), Vector3(-4, 40, 2), Vector3(1, 58, 0), 8)
	WorldProps.part(roost, MeshKit.tube(trunk, [11.0, 9.5, 8.0, 7.0, 6.0, 5.2, 4.6, 4.0, 3.4], 10), f._trunk_mat)
	var crown_mats: Array[ShaderMaterial] = []
	for c: Color in [Color(0.92, 0.36, 0.08), Color(0.80, 0.16, 0.08), Color(0.98, 0.62, 0.12)]:
		crown_mats.append(Mats.toon(c, {"color2": c.darkened(0.35), "gradient": 1.0, "outline": 0.0, "emission": c * 0.35, "rim": 0.35, "grain": 0.42, "grain_scale": 0.5}))
	for k in 12:
		var a2: float = rng.randf() * TAU
		var r: float = rng.randf_range(0.0, 30.0)
		var sc: float = rng.randf_range(13.0, 21.0)
		WorldProps.part(roost, f._canopy[k % f._canopy.size()], crown_mats[k % 3], Vector3(sin(a2) * r, 60.0 + rng.randf_range(-7.0, 12.0), cos(a2) * r), Vector3(sc, sc * 0.72, sc))
	var rl := OmniLight3D.new()
	rl.light_color = Color(1.0, 0.6, 0.25)
	rl.light_energy = 4.0
	rl.omni_range = 90.0
	rl.position = Vector3(0, 60, 20)
	roost.add_child(rl)


# ---------------------------------------------------------------- the Millbrook

func _millbrook() -> void:
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	var run: float = 0.0
	for i in STREAM.size() - 1:
		var a: Vector2 = STREAM[i]
		var b: Vector2 = STREAM[i + 1]
		var n: int = int(a.distance_to(b) / 3.0)
		for k in n + (1 if i == STREAM.size() - 2 else 0):
			var p: Vector2 = a.lerp(b, float(k) / n)
			var t: float = (run + a.distance_to(b) * k / n) / STREAM_LEN
			var side: Vector2 = (b - a).normalized().orthogonal() * 4.9
			var y: float = stream_bed(t) + 0.36
			verts.append(Vector3(p.x - side.x, y, p.y - side.y))
			verts.append(Vector3(p.x + side.x, y, p.y + side.y))
			uvs.append(Vector2(0, t * 40.0))
			uvs.append(Vector2(1, t * 40.0))
		run += a.distance_to(b)
	for i in verts.size() / 2 - 1:
		idx.append_array(PackedInt32Array([i * 2, i * 2 + 2, i * 2 + 1, i * 2 + 1, i * 2 + 2, i * 2 + 3]))
	var wm := StandardMaterial3D.new()
	wm.albedo_color = Color(0.25, 0.62, 0.78, 0.72)
	wm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wm.roughness = 0.08
	wm.metallic = 0.3
	wm.emission_enabled = true
	wm.emission = Color(0.05, 0.18, 0.25)
	wm.cull_mode = BaseMaterial3D.CULL_DISABLED
	var water := WorldProps.part(self, MeshKit.build(verts, uvs, idx), wm)
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# stones in the stream, reeds on the banks
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for k in 26:
		var t2: float = rng.randf_range(0.06, 0.97)
		var p2: Vector2 = _stream_point(t2) + Vector2(rng.randf_range(-3.6, 3.6), rng.randf_range(-3.6, 3.6))
		WorldProps.part(self, f._rock_meshes[k % f._rock_meshes.size()], f._rock_mat, Vector3(p2.x, f.height_at(p2.x, p2.y) + 0.05, p2.y), Vector3(rng.randf_range(0.3, 0.8), rng.randf_range(0.25, 0.5), rng.randf_range(0.3, 0.8)), Vector3(0, rng.randf() * TAU, 0))
	# the old bridge where the east road crosses: a humped stone span
	var stone := WorldProps.mat("stone")
	var body := StaticBody3D.new()
	add_child(body)
	var bv := PackedVector3Array()
	var bu := PackedVector2Array()
	var bi := PackedInt32Array()
	var x0: float = BRIDGE.x - 8.0
	var x1: float = BRIDGE.x + 8.0
	var yl: float = f.height_at(x0, 0.0)
	var yr: float = f.height_at(x1, 0.0)
	for k in 17:
		var u: float = k / 16.0
		var y2: float = lerpf(yl, yr, u) + sin(u * PI) * 0.75 - 0.06
		for sz: float in [-2.6, 2.6]:
			bv.append(Vector3(lerpf(x0, x1, u), y2, sz))
			bu.append(Vector2(sz, u * 8.0))
		if k % 2 == 0:
			for sz2: float in [-2.6, 2.6]:
				WorldProps.box(body, Vector3(1.9, 0.9, 0.5), Vector3(lerpf(x0, x1, u), y2 + 0.4, sz2), stone, Vector3(0, 0, cos(u * PI) * 0.14), true, 0.07)
	for k in 16:
		bi.append_array(PackedInt32Array([k * 2, k * 2 + 1, k * 2 + 2, k * 2 + 1, k * 2 + 3, k * 2 + 2]))
	var deck: ArrayMesh = MeshKit.build(bv, bu, bi)
	WorldProps.part(body, deck, Mats.toon(Color(0.60, 0.56, 0.52), {"outline": 0.0, "double_sided": true, "tile_size": 0.8, "grain": 0.25}))
	var dc := CollisionShape3D.new()
	dc.shape = deck.create_trimesh_shape()
	(dc.shape as ConcavePolygonShape3D).backface_collision = true
	body.add_child(dc)
	for sz3: float in [-2.5, 2.5]:
		var arch := PackedVector3Array()
		var radii: Array = []
		for k in 9:
			var a3: float = PI * k / 8.0
			arch.append(Vector3(BRIDGE.x - cos(a3) * 5.6, stream_bed(0.6) - 0.3 + sin(a3) * 1.7, sz3))
			radii.append(0.45)
		WorldProps.part(body, MeshKit.tube(arch, radii, 6, Vector3.BACK), stone)
	f.surface_zones.append([BRIDGE, 7.0, "stone"])
	f.signpost(BRIDGE.x - 10.5, 4.6, 0.4, "THE MILLBROOK\n\nDown from the Rising Canyon, past the mill, into Mirrormere.\nUpstream (north): Millbrook Farm.  Downstream (south): the lake's east shore.")


func _stream_point(t: float) -> Vector2:
	var want: float = t * STREAM_LEN
	for i in STREAM.size() - 1:
		var l: float = STREAM[i].distance_to(STREAM[i + 1])
		if want <= l:
			return STREAM[i].lerp(STREAM[i + 1], want / l)
		want -= l
	return STREAM[STREAM.size() - 1]


# ---------------------------------------------------------------- Kite Hill, the Needle, the run

func _kite_hill() -> void:
	hill_top = f.ground(KITE.x, KITE.y)
	# the Needle: a finger of rock nobody can climb, a long glide west of the summit
	var top_y: float = hill_top.y - 5.6
	var base_y: float = f.height_at(NEEDLE.x, NEEDLE.y) - 1.5
	var hgt: float = top_y - base_y
	var n := WorldProps.body(f, Vector3(NEEDLE.x, base_y, NEEDLE.y))
	WorldProps.part(n, MeshKit.column([[0.0, 3.6, 3.4], [hgt * 0.3, 2.5, 2.8], [hgt * 0.62, 2.9, 2.4], [hgt * 0.9, 2.5, 2.7], [hgt, 2.8, 2.8]], 11), f._rock_mat)
	WorldProps.cyl(n, 2.7, hgt)
	needle_top = Vector3(NEEDLE.x, top_y, NEEDLE.y)
	var cache := WorldCache.new("needle", true, 20, "On top of the Needle, under a cairn the wind has been building for years: kite tails, a child's shoe, and this.")
	cache.position = needle_top + Vector3(0.6, 0, -0.4)
	cache.rotation.y = 1.9
	f.add_child(cache)
	for k in 3:
		WorldProps.part(n, f._rock_meshes[k], f._rock_mat, Vector3(-1.2 + k * 0.5, hgt + 0.15, 1.0 - k * 0.3), Vector3.ONE * (0.5 - k * 0.1))
	# the run: hoops on kite strings, falling away east from the summit
	var pts: Array[Vector3] = []
	var dir := Vector2(0.94, 0.34)
	var side := Vector2(-dir.y, dir.x)
	for k in 6:
		var s: float = 8.0 + k * 7.0
		var p: Vector2 = KITE + dir * s + side * sin(s / 43.0 * PI * 1.4) * 5.0
		pts.append(Vector3(p.x, maxf(hill_top.y + 1.7 - 0.34 * maxf(0.0, s - 2.5), f.height_at(p.x, p.y) + 2.8), p.y))
	rings = WorldRings.new(pts, 20.0)
	f.add_child(rings)
	rings.finished.connect(_rings_done)
	jory = f.villager(KITE.x - 2.2, KITE.y + 1.6, 1.2, {"robe": Color(0.30, 0.55, 0.78), "hair": Color(0.92, 0.80, 0.40), "hat": "cap", "scale": 0.95}, [start_rings])
	WorldProps.pennant(f, KITE.x + 1.5, KITE.y - 2.4, Color(0.25, 0.5, 0.8), 7.0)
	WorldProps.pennant(f, KITE.x - 3.0, KITE.y - 1.0, Color(0.95, 0.75, 0.2), 5.5)
	f.signpost(KITE.x - 25.0, KITE.y - 21.0, 2.4, "KITE HILL\n\nThe wind always blows from the mountain. Kites go up here and are never seen again.\nJory runs hoops off the top for anyone with wings.")
	f.signpost(KITE.x - 3.4, KITE.y + 3.6, -1.0, "West of here stands the Needle.\n\nNo hand-holds. No path. The kite-flyers say it keeps what the wind brings it.")
	WorldProps.bench(f, KITE.x + 2.6, KITE.y + 2.4, 0.7)


func start_rings() -> String:
	if rings.running:
		return "Jory: \"Go! GO! Jump off the east side and hold your wings open!\""
	if not GameState.has_item("phoenix_plume"):
		return "Jory: \"You need wings for this. Actual wings.\""
	if GameState.quest("rings") == 0:
		GameState.set_quest("rings", 1)
	rings.start()
	return "Jory: \"Six hoops, twenty breaths! Jump east off the top, hold JUMP to glide, steer through every one in order. The glowing hoop's next. GO!\""


func _rings_done(won: bool) -> void:
	if not won:
		GameState.show_message("Jory: \"Sand's out! You got %d. Let go of JUMP to drop faster, hold it to float. Talk to me and go again - it's free, I just like watching.\"" % rings.next)
		return
	if GameState.quest("rings") != 2:
		GameState.set_quest("rings", 2)
		GameState.show_message("Jory: \"ALL SIX! In %.1f! I found this in a kite that came back down by itself. Kites don't DO that. You'd better have it.\"" % rings.best)
		GameState.add_shard()
	else:
		GameState.add_sunstones(10)
		GameState.show_message("Jory: \"All six again - %.1f! Ten sunstones. I'm going to need a harder hill.\"" % rings.best)
	GameState.save_game()


# ---------------------------------------------------------------- the Burnt Keep

func _keep() -> void:
	var c: Vector3 = f.ground(KEEP.x, KEEP.y)
	var burnt := WorldProps.mat("burnt")
	# the great tower, snapped off; a lesser one leaning; the hall between them, roofless
	for t: Array in [[Vector2(-4.0, -5.0), 3.6, 19.0, 0.03], [Vector2(6.5, -2.0), 2.8, 12.0, -0.09], [Vector2(-7.0, 5.0), 2.4, 8.0, 0.05], [Vector2(6.0, 7.0), 2.6, 15.0, 0.02]]:
		var o: Vector2 = t[0]
		var rad: float = t[1]
		var hgt: float = t[2]
		var tw := WorldProps.body(f, c + Vector3(o.x, -0.6, o.y))
		tw.rotation.z = t[3]
		WorldProps.part(tw, MeshKit.column([[0.0, rad * 1.2, rad * 1.2], [1.2, rad, rad], [hgt - 1.5, rad * 0.94, rad * 0.94], [hgt - 1.0, rad * 1.12, rad * 1.12], [hgt, rad * 1.1, rad * 0.7]], 12), burnt)
		for k in 3:
			WorldProps.box(tw, Vector3(rad * 0.7, 1.6 + k * 0.9, 0.7), Vector3(cos(k * 2.2) * rad * 0.85, hgt + 0.6 + k * 0.3, sin(k * 2.2) * rad * 0.85), burnt, Vector3(0, -k * 2.2, 0.1 * k), false, 0.12)
		WorldProps.cyl(tw, rad, hgt)
		if hgt > 14.0:
			# one window still glows after dark, though nobody lives here
			WorldProps.part(tw, WorldProps.ball(), Mats.toon(Color(1.0, 0.45, 0.1), {"emission": Color(1.6, 0.5, 0.05), "outline": 0.0}), Vector3(sin(2.3) * rad * 0.95, hgt * 0.7, cos(2.3) * rad * 0.95), Vector3(0.35, 0.6, 0.35))
	var hall := WorldProps.body(f, c + Vector3(0.5, -0.5, 1.0), 0.3)
	WorldProps.box(hall, Vector3(9.0, 7.0, 7.0), Vector3(0, 3.5, 0), burnt, Vector3.ZERO, true, 0.12)
	for k in 5:
		WorldProps.box(hall, Vector3(1.4, 1.5 + (k % 3) * 1.1, 1.0), Vector3(-3.6 + k * 1.8, 7.6 + (k % 3) * 0.5, (-3.0 if k % 2 == 0 else 3.0)), burnt, Vector3(0, 0, (k - 2) * 0.05), false, 0.12)
	for k in 4:
		WorldProps.part(hall, MeshKit.tube(PackedVector3Array([Vector3(-3.0 + k * 2.0, 7.0, -3.4), Vector3(-2.6 + k * 2.0, 8.4 - k * 0.4, 0.0), Vector3(-3.2 + k * 2.1, 6.2 + (k % 2) * 1.5, 2.6)]), [0.2, 0.18, 0.12], 5), WorldProps.mat("dark_wood"))
	# the curtain wall, mostly down; the gate faces the road, its portcullis run like wax
	for k in 10:
		var a: float = TAU * k / 10.0 + 0.2
		var b: float = TAU * (k + 0.8) / 10.0 + 0.2
		if k == 2:
			continue
		WorldProps.ruin_wall(f, KEEP + Vector2(sin(a), cos(a)) * 13.5, KEEP + Vector2(sin(b), cos(b)) * 13.5, 5.0 if k % 3 != 1 else 2.6, "burnt", 1.2)
	var ga: float = TAU * 2.4 / 10.0 + 0.2
	var gp: Vector2 = KEEP + Vector2(sin(ga), cos(ga)) * 13.5
	var gate := WorldProps.body(f, f.ground(gp.x, gp.y) - Vector3(0, 0.4, 0), ga)
	for sx: float in [-1.0, 1.0]:
		WorldProps.box(gate, Vector3(2.2, 7.5, 2.4), Vector3(sx * 3.0, 3.75, 0), burnt, Vector3.ZERO, true, 0.1)
	WorldProps.box(gate, Vector3(8.2, 1.8, 2.4), Vector3(0, 7.6, 0), burnt, Vector3.ZERO, true, 0.1)
	var slag := Mats.toon(Color(0.16, 0.14, 0.15), {"color2": Color(0.45, 0.20, 0.08), "gradient": 1.0, "outline": 0.012, "spec": 0.7, "emission": Color(0.10, 0.03, 0.0)})
	for k in 7:
		var bx: float = -1.8 + k * 0.6
		WorldProps.part(gate, MeshKit.tube(PackedVector3Array([Vector3(bx, 6.8, 0.2), Vector3(bx + sin(k * 1.7) * 0.25, 4.0, 0.3), Vector3(bx + sin(k * 2.9) * 0.4, 1.6, 0.25 + 0.1 * (k % 2)), Vector3(bx + sin(k * 0.7) * 0.5, 0.2, 0.6)]), [0.10, 0.12, 0.16, 0.34], 6), slag)
	WorldProps.collider(gate, Vector3(4.0, 7.0, 0.8), Vector3(0, 3.5, 0.3))
	WorldProps.plaque(gate, Vector3(0, 1.3, 1.6), "Look at the gate", "The portcullis did not fall. It RAN - iron bars slumped like candle wax, fused to the stone and to each other.\n\nNo key opens this. No fire, either; fire is what did it. It would have to be un-burnt.\n---\nFlick: \"Whatever happened here, it happened all at once. And look - nothing's grown back. Not one weed. It's like the place is still holding its breath.\"", 3.0)
	f.signpost(gp.x + sin(ga) * 7.0 + 3.0, gp.y + cos(ga) * 7.0, ga, "THE BURNT KEEP\n\nHeld the west road for six hundred years. Burned in one night, from the inside, with the gates shut.\nNobody has been in since. Nobody has been able to.")
	# the postern: a barred sally-port in the back of the mound. A bird is caged in the dark behind it.
	var pa: float = ga + PI + 0.5
	var pp: Vector2 = KEEP + Vector2(sin(pa), cos(pa)) * 15.5
	var post := WorldProps.body(f, f.ground(pp.x, pp.y) - Vector3(0, 0.3, 0), pa)
	WorldProps.box(post, Vector3(4.6, 3.6, 0.7), Vector3(0, 1.8, -2.2), burnt)
	for sx2: float in [-1.0, 1.0]:
		WorldProps.box(post, Vector3(0.7, 3.6, 4.4), Vector3(sx2 * 1.95, 1.8, 0), burnt)
		WorldProps.box(post, Vector3(0.9, 3.6, 0.7), Vector3(sx2 * 1.5, 1.8, 2.0), burnt)
	WorldProps.box(post, Vector3(5.0, 0.7, 5.0), Vector3(0, 3.8, 0), burnt)
	var bars := WorldBars.new(2.1, 3.0)
	bars.position = Vector3(0, 0.0, 2.0)
	post.add_child(bars)
	var cage := CagedPhoenix.new("keep")
	cage.position = Vector3(0, 0.3, -0.8)
	post.add_child(cage)
	var glow := OmniLight3D.new()
	glow.light_color = Color(1.0, 0.6, 0.3)
	glow.light_energy = 1.2
	glow.omni_range = 4.0
	glow.position = Vector3(0, 1.6, -0.4)
	post.add_child(glow)
	f.signpost(pp.x + sin(pa) * 4.5 + cos(pa) * 2.6, pp.y + cos(pa) * 4.5 - sin(pa) * 2.6, pa, "Sally-port. Barred from within.\n\n(Something behind the bars is cheeping.)")


# ---------------------------------------------------------------- Millbrook Farm

func _farm() -> void:
	# the windmill: a fat round tower with a turning cap of four cloth sails
	var mill := WorldProps.body(f, f.ground(FARM.x, FARM.y - 6.0) - Vector3(0, 0.3, 0))
	WorldProps.part(mill, MeshKit.column([[0.0, 3.6, 3.6], [1.0, 3.3, 3.3], [9.0, 2.3, 2.3], [9.6, 2.6, 2.6]], 14), WorldProps.mat("plaster"))
	WorldProps.part(mill, MeshKit.column([[9.5, 2.9, 2.9], [10.6, 2.2, 2.2], [12.4, 0.2, 0.2]], 14), WorldProps.mat("thatch"))
	WorldProps.part(mill, MeshKit.ring(3.45, 3.45, Vector2(0.16, 0.2), 20), WorldProps.mat("dark_wood"), Vector3(0, 1.0, 0))
	WorldProps.box(mill, Vector3(1.1, 2.0, 0.2), Vector3(0, 1.2, 3.35), WorldProps.mat("wood"), Vector3.ZERO, false)
	for wy: float in [4.0, 7.0]:
		WorldProps.part(mill, WorldProps.ball(), WorldProps.mat("glass"), Vector3(sin(0.6) * (3.0 - wy * 0.1), wy, cos(0.6) * (3.0 - wy * 0.1)), Vector3(0.32, 0.4, 0.12), Vector3(0, 0.6, 0))
	WorldProps.cyl(mill, 3.4, 9.5)
	var hub := WorldSway.new()
	hub.position = Vector3(-2.9, 9.6, 0)
	hub.axis = Vector3(1, 0, 0)
	hub.amount = 0.0
	hub.spin = 0.5
	mill.add_child(hub)
	WorldProps.part(hub, MeshKit.column([[-0.5, 0.25, 0.25], [0.6, 0.2, 0.2]], 8), WorldProps.mat("dark_wood"), Vector3.ZERO, Vector3.ONE, Vector3(0, 0, PI / 2.0))
	for k in 4:
		var arm := Node3D.new()
		arm.rotation.x = k * PI / 2.0
		hub.add_child(arm)
		WorldProps.part(arm, MeshKit.column([[0.0, 0.09, 0.09], [7.2, 0.05, 0.05]], 5), WorldProps.mat("dark_wood"), Vector3(-0.3, 0, 0))
		WorldProps.part(arm, MeshKit.tube(PackedVector3Array([Vector3(-0.3, 1.2, 0.9), Vector3(-0.38, 4.0, 0.95), Vector3(-0.3, 7.0, 0.8)]), [Vector2(0.02, 0.8), Vector2(0.02, 0.85), Vector2(0.02, 0.6)], 6, Vector3.RIGHT), WorldProps.cloth(Color(0.93, 0.88, 0.74)))
	# farmhouse, barn, a fenced plot with stooks and a scarecrow
	WorldProps.house(f, FARM.x + 9.0, FARM.y + 5.0, -1.9, 7.0, 5.2, 1, "thatch", "plaster")
	WorldProps.house(f, FARM.x - 10.0, FARM.y + 9.0, 0.9, 6.0, 7.5, 1, "tile_red", "plaster_rose")
	var plot: Array = [Vector2(FARM.x - 6.0, FARM.y - 17.0), Vector2(FARM.x + 12.0, FARM.y - 16.0), Vector2(FARM.x + 15.0, FARM.y - 4.0), Vector2(FARM.x + 8.5, FARM.y - 1.5)]
	WorldProps.fence(f, plot)
	WorldProps.fence(f, [Vector2(FARM.x - 6.0, FARM.y - 17.0), Vector2(FARM.x - 5.5, FARM.y - 11.0)])
	for p: Vector2 in [Vector2(6, -13), Vector2(10, -9), Vector2(3, -9.5), Vector2(-2, 14), Vector2(-14, 2)]:
		WorldProps.haystack(f, FARM.x + p.x, FARM.y + p.y, 0.9 + absf(sin(p.x)) * 0.3)
	WorldProps.scarecrow(f, FARM.x + 7.0, FARM.y - 6.0, -2.0)
	WorldProps.cart(f, FARM.x + 3.0, FARM.y + 9.0, 0.5)
	WorldProps.barrel(f, FARM.x + 4.6, FARM.y - 3.2)
	WorldProps.crates(f, FARM.x - 4.2, FARM.y - 2.6, 3)
	WorldProps.laundry(f, Vector2(FARM.x + 14.0, FARM.y + 9.0), Vector2(FARM.x + 15.5, FARM.y + 15.0))
	f.lantern(FARM.x + 1.5, FARM.y + 0.5)
	f.lantern(FARM.x + 6.0, FARM.y + 8.0)
	for k in 3:
		var bird := TruePhoenix.new()
		bird.position = f.ground(FARM.x + 2.0 + k * 1.8, FARM.y + 3.0 - k) + Vector3(0, 0.2, 0)
		f.add_child(bird)
	var hobb := f.villager(FARM.x + 2.0, FARM.y - 1.0, 0.4, {"robe": Color(0.60, 0.50, 0.30), "hair": Color(0.70, 0.68, 0.64), "hat": "straw", "apron": true, "scale": 1.05}, [
		Villager.by_story([
			["night", "Miller Hobb: \"I bar the door at dusk and I don't look at the keep. That one window lights by itself. Has done since my grandfather's day.\""],
			["flag:pyre_open", "Miller Hobb: \"The pass is open? Then that's why the brook's running warm. Flour'll be half-baked before it's out of the sack.\""],
			["", "Miller Hobb: \"Millbrook Farm. The brook turns nothing - the wind does the work - but the name was here before the mill was. Most names round here are older than the things.\""]]),
		"Miller Hobb: \"The birds? They turned up on their own. True phoenixes don't belong to anybody. They just decide whose roof they like. ...Don't hit them. I mean it. They keep count.\"",
		Villager.by_story([["wand", "Miller Hobb: \"There's a ring of old stones on the knoll west of here. My gran said one of them has a lid, and it only lifts by moonlight. Never tried. I sleep nights.\""], ["", "Miller Hobb: \"Cut the long grass if you like - saves me the scythe. Folk drop all sorts in it.\""]]),
	])
	hobb.routine = [[0.0, Vector2(FARM.x + 8.0, FARM.y + 1.5)], [6.0, Vector2(FARM.x + 2.0, FARM.y - 1.0)], [10.0, Vector2(FARM.x + 4.0, FARM.y - 8.0)], [14.0, Vector2(FARM.x - 1.0, FARM.y - 2.8)], [17.0, Vector2(FARM.x + 2.0, FARM.y + 2.0)], [20.0, Vector2(FARM.x + 8.0, FARM.y + 1.5)]]
	hobb.indoors_at_night = true
	f.signpost(FARM.x - 16.0, FARM.y + 20.0, 2.4, "MILLBROOK FARM\n\nFlour, apples, eggs (the ordinary kind).\nPlease do not chase the true phoenixes.")
	# the moon-stones on the knoll
	for k in 5:
		var a: float = TAU * k / 5.0 + 0.3
		WorldProps.standing_stone(f, KNOLL.x + sin(a) * 4.2, KNOLL.y + cos(a) * 4.2, 2.4 + (k % 3) * 0.7, 0.16)
	moon_cache = WorldCache.new("moon", true, 25, "The lid lifts as if it weighed nothing. Inside the stone is silver with moonlight that has no business being in there.")
	moon_cache.position = f.ground(KNOLL.x, KNOLL.y)
	moon_cache.rotation.y = 0.5
	f.add_child(moon_cache)
	if moon_cache._inter:
		moon_cache._inter.action = func() -> void:
			if GameState.daylight() > 0.3:
				GameState.show_message("A stone coffer, warm from the sun. The lid will not shift a hair.\n\nScratched across it in a child's hand, very old:\n\"I OPEN FOR THE OTHER LIGHT.\"")
			else:
				moon_cache.open()


# ---------------------------------------------------------------- the Rising Canyon

func _canyon() -> void:
	for sx: float in [-1.0, 1.0]:
		var horn := WorldProps.body(f, f.ground(CANYON_X + sx * 13.0, -111.0) - Vector3(0, 2.0, 0))
		WorldProps.part(horn, MeshKit.column([[0.0, 6.0, 5.0], [8.0, 4.2, 4.6], [17.0, 3.0, 2.6], [24.0, 1.6, 1.8], [28.0, 0.3, 0.3]], 9), f._rock_mat, Vector3.ZERO, Vector3.ONE, Vector3(0, sx, sx * 0.08))
		WorldProps.cyl(horn, 4.4, 14.0)
	_wind_fx = CPUParticles3D.new()
	_wind_fx.amount = 90
	_wind_fx.lifetime = 2.2
	_wind_fx.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_wind_fx.emission_box_extents = Vector3(7.0, 4.0, 2.0)
	_wind_fx.direction = Vector3(0, 0.05, 1)
	_wind_fx.spread = 6.0
	_wind_fx.initial_velocity_min = 14.0
	_wind_fx.initial_velocity_max = 20.0
	_wind_fx.gravity = Vector3.ZERO
	var streak := QuadMesh.new()
	streak.size = Vector2(0.03, 1.6)
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.albedo_color = Color(1, 1, 1, 0.35)
	sm.cull_mode = BaseMaterial3D.CULL_DISABLED
	streak.material = sm
	_wind_fx.mesh = streak
	_wind_fx.particle_flag_align_y = true
	_wind_fx.position = Vector3(CANYON_X, f.height_at(CANYON_X, -140.0) + 4.0, -142.0)
	_wind_fx.visibility_aabb = AABB(Vector3(-20, -10, -10), Vector3(40, 30, 70))
	add_child(_wind_fx)
	f.signpost(CANYON_X - 9.0, -103.0, 0.2, "THE RISING CANYON\n\nThe wind in there only goes one way: OUT, and up.\nCarts, mules and three surveyors have been returned to this sign. Do not be the fourth.")
	for k in 5:
		WorldProps.pennant(f, CANYON_X - 7.0 + k * 3.5, -116.0 - (k % 2) * 3.0, Color(0.9, 0.9, 0.85), 3.0 + (k % 3))
	var cage := CagedPhoenix.new("canyon")
	cage.position = f.ground(CANYON_X + 5.5, -112.5)
	f.add_child(cage)


# ---------------------------------------------------------------- Nestwood's edge

func _nestwood() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 808
	var placed := 0
	var tries := 0
	while placed < 26 and tries < 600:
		tries += 1
		var x: float = rng.randf_range(92.0, 150.0)
		var z: float = rng.randf_range(92.0, 150.0)
		var d: float = Vector2(x - NEST.x, z - NEST.y).length()
		if d > NEST_R - 6.0 or Vector2(x - NEST_GATE.x, z - NEST_GATE.y).length() < 7.0:
			continue
		placed += 1
		var s: float = rng.randf_range(2.4, 3.4)
		f.tree(x, z, s, placed % 3)
		# an old nest in the crook of every crown, empty
		var crown: Node3D = f._crowns[f._crowns.size() - 1]
		_nest_crowns.append(crown)
		WorldProps.part(crown, WorldProps.mesh("big_nest", func() -> Mesh: return MeshKit.ring(1.0, 1.0, Vector2(0.34, 0.26), 16, 6)), WorldProps.mat("nest"), Vector3(rng.randf_range(-1.0, 1.0), 2.6 * s, rng.randf_range(-1.0, 1.0)), Vector3.ONE * s * 0.55)
	# the ramp up into the wood is choked with ash-grey briar that grows back as fast as it burns
	var dir: Vector2 = (NEST - NEST_GATE).normalized()
	var gate_at: Vector2 = NEST_GATE + dir * 2.0
	nest_gate = WorldBramble.new("nestwood_gate", 15.0, 4.5, 2.4)
	nest_gate.regrow = true
	nest_gate.position = f.ground(gate_at.x, gate_at.y)
	nest_gate.rotation.y = atan2(dir.x, dir.y)
	f.add_child(nest_gate)
	nest_gate.burned.connect(func() -> void:
		GameState.show_message("The briar goes up like paper - and is back before the smoke has cleared, thicker than before.\n---\nFlick: \"It's not a hedge. It's a door, and it's shut. ...Something in there has to want us first. I think it wants an egg.\""))
	for sx: float in [-1.0, 1.0]:
		var side := Vector2(-dir.y, dir.x) * sx * 8.5
		f.rock(gate_at.x + side.x, gate_at.y + side.y, 3.0)
	f.signpost(NEST_GATE.x - 7.0, NEST_GATE.y - 4.0, -2.4, "NESTWOOD\n\nWhere the true phoenixes nested, before they stopped.\nThe way is grown shut. It was not cut shut; it grew.")
	var cage := CagedPhoenix.new("nestwood")
	cage.position = f.ground(90.0, 118.0)
	f.add_child(cage)
	for p: Vector2 in [Vector2(87.5, 116.0), Vector2(92.2, 120.6), Vector2(104.0, 93.0)]:
		_thornback(p)


func _thornback(p: Vector2) -> void:
	var t := WorldThornback.new()
	t.position = f.ground(p.x, p.y)
	t.rotation.y = p.x
	f.add_child(t)
	thornbacks.append(t)


# ---------------------------------------------------------------- along the roads

func _wayside() -> void:
	# milestones, ruins and standing stones: the field was a country once
	for k in 6:
		WorldProps.standing_stone(f, [-100.0, -42.0, 34.0, 84.0, 4.2, -4.2][k], [4.6, -4.6, 4.8, -4.8, -52.0, 40.0][k], 1.1, 0.05, "stone")
	WorldProps.ruin_wall(f, Vector2(-36, 26), Vector2(-27, 33), 3.4)
	WorldProps.ruin_wall(f, Vector2(-36, 26), Vector2(-41, 35), 2.6)
	WorldProps.ruin_column(f, -30.0, 28.0, 3.6)
	WorldProps.ruin_column(f, -33.5, 34.0, 1.8)
	WorldProps.ruin_wall(f, Vector2(30, -34), Vector2(22, -40), 2.8)
	WorldProps.ruin_column(f, 26.0, -31.0, 2.9)
	for k in 4:
		var a: float = TAU * k / 4.0 + 0.5
		WorldProps.standing_stone(f, -52.0 + sin(a) * 3.5, -62.0 + cos(a) * 3.5, 2.6 + k * 0.5, 0.2)
	# the wayshrine on the west road: a painted niche, and somebody still leaves flowers
	var sh := WorldProps.body(f, f.ground(-104.0, -7.5), 0.25)
	WorldProps.box(sh, Vector3(2.2, 2.6, 0.7), Vector3(0, 1.3, 0), WorldProps.mat("old_stone"), Vector3.ZERO, true, 0.08)
	WorldProps.part(sh, WorldProps.roof_mesh(2.8, 0.75, 0.6), WorldProps.mat("tile_red"), Vector3(0, 2.6, 0))
	WorldProps.box(sh, Vector3(1.3, 1.5, 0.06), Vector3(0, 1.5, 0.36), Mats.toon(Color(0.70, 0.58, 0.42), {"color2": Color(0.82, 0.30, 0.14), "gradient": 1.0, "outline": 0.01, "grain": 0.5, "grain_scale": 6.0}), Vector3.ZERO, false)
	for k in 3:
		WorldProps.part(sh, WorldProps.ball(), Mats.toon([Color(1.0, 0.85, 0.25), Color(0.98, 0.96, 0.92), Color(1.0, 0.45, 0.2)][k], {"outline": 0.004}), Vector3(-0.4 + k * 0.4, 0.12, 0.6), Vector3(0.09, 0.06, 0.09))
	WorldProps.plaque(sh, Vector3(0, 1.3, 0.8), "Look at the painting", "A traveller on the road, painted on the plaster in colours that have outlasted the roof twice over. Wide straw hat, a staff, boots of a cut nobody has made in three hundred years.\n\nUnder the hat: red hair, down to her belt.\n---\nSomeone has left fresh flowers. Someone always has, the peddlers say. Nobody has ever seen who.", 2.4)
	# carts, a caravan camp outside the gate for those who missed the day
	WorldProps.cart(f, 96.0, 6.2, 1.7)
	WorldProps.cart(f, -18.0, -5.8, -1.4, false)
	WorldProps.campfire(f, Field.TOWN_X - 18.0, 13.0)
	for k in 2:
		var tent := WorldProps.body(f, f.ground(Field.TOWN_X - 21.5 + k * 7.5, 16.5 + k * 1.5), 0.4 + k * 0.9)
		WorldProps.part(tent, MeshKit.column([[0.0, 1.7, 1.5], [2.0, 0.06, 0.06]], 6), WorldProps.cloth([Color(0.82, 0.70, 0.48), Color(0.66, 0.42, 0.36)][k]))
		WorldProps.cyl(tent, 1.3, 1.6)
	WorldProps.crates(f, Field.TOWN_X - 14.0, 15.0, 3)
	WorldProps.barrel(f, Field.TOWN_X - 23.0, 11.5)
	WorldProps.haystack(f, Field.TOWN_X - 24.0, -14.0, 1.1)
	WorldProps.haystack(f, Field.TOWN_X - 28.0, -17.0, 0.9)
	WorldProps.fence(f, [Vector2(Field.TOWN_X - 34.0, -8.0), Vector2(Field.TOWN_X - 34.0, -22.0), Vector2(Field.TOWN_X - 18.0, -24.0)])
	WorldProps.fence(f, [Vector2(-128.0, 7.0), Vector2(-112.0, 8.0)])
	WorldProps.fence(f, [Vector2(-128.0, -7.0), Vector2(-114.0, -8.5)])
	var caravaner := f.villager(Field.TOWN_X - 19.5, 11.2, 2.4, {"robe": Color(0.50, 0.30, 0.45), "hair": Color(0.15, 0.12, 0.12), "hat": "hood"}, [
		Villager.by_story([
			["night", "Caravaner Idris: \"Missed the gate? Sit. Fire's free. Keep your back to it and your eyes on the dark - the pale lights don't like being looked at.\""],
			["", "Caravaner Idris: \"Wicket's open till dusk. After that it's the fire and the stars and whatever comes hopping out of the grass.\""]]),
		"Caravaner Idris: \"I've walked this road forty years. The keep's window, the lights on the field, the bell that stopped - it's all one thing, if you ask me. Something's waking up and it isn't in a good mood.\"",
		"Caravaner Idris: \"There was a girl used to walk this road when my mother was young. Red hair. Never took a lift. Mother said she'd seen her again, forty years on, and she hadn't aged a day. ...Mother drank, mind.\"",
	])
	caravaner.routine = [[0.0, Vector2(Field.TOWN_X - 19.5, 11.2)], [8.0, Vector2(Field.TOWN_X - 14.0, 12.8)], [17.0, Vector2(Field.TOWN_X - 19.5, 11.2)]]
	# the wicket in the great gate
	var wk := WorldProps.body(f, f.ground(Field.TOWN_X - 1.5, 0.0))
	WorldProps.box(wk, Vector3(0.5, 2.6, 1.7), Vector3(0, 1.3, 0), Mats.toon(Color(0.04, 0.03, 0.03), {"outline": 0.0, "emission": Color(0.35, 0.2, 0.08)}), Vector3.ZERO, false, 0.0)
	WorldProps.box(wk, Vector3(0.12, 2.5, 1.5), Vector3(-0.6, 1.3, -1.5), WorldProps.mat("wood"), Vector3(0, 0.9, 0), false)
	f.lamp_light(wk, Vector3(-1.2, 3.2, 0), null, 10.0)
	# cuttable tufts in drifts off the roads, pots by the camp and the dock
	var spots: Array = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 4141
	for c: Vector2 in [Vector2(-60, 20), Vector2(-30, -22), Vector2(22, 24), Vector2(40, -20), Vector2(78, 22), Vector2(-96, 30), Vector2(-18, 52), Vector2(FARM.x + 2.0, FARM.y - 10.0), Vector2(100, 60), Vector2(-62, -40)]:
		for k in 8:
			var q: Vector2 = c + Vector2(rng.randf_range(-5.0, 5.0), rng.randf_range(-5.0, 5.0))
			if f.path_at(q.x, q.y) < 0.2 and f.height_at(q.x, q.y) > -0.2:
				spots.append(q)
	tufts = WorldTufts.new(f, spots)
	f.add_child(tufts)
	for p: Vector2 in [Vector2(Field.TOWN_X - 16.0, 17.2), Vector2(Field.TOWN_X - 15.0, 17.8), Vector2(-3.4, 70.0), Vector2(-4.0, 70.9), Vector2(-62.8, 9.4), Vector2(FARM.x - 5.6, FARM.y + 2.0), Vector2(FARM.x - 6.4, FARM.y + 2.6)]:
		var pot := Pot.new()
		pot.position = f.ground(p.x, p.y)
		f.add_child(pot)


# ---------------------------------------------------------------- errands

func _errands() -> void:
	# Voss and his parcel: Field's own Voss speaks give_parcel() as his first and last line
	# fishing off the end of the old dock
	var water_y: float = -0.6
	var dock_y: float = f.height_at(DOCK_END.x, DOCK_END.y)
	fishing = WorldFishing.new(Vector3(3.0, water_y - dock_y + 0.02, 9.5))
	fishing.position = Vector3(DOCK_END.x, dock_y, DOCK_END.y)
	f.add_child(fishing)
	# the lost chick, cheeping at the foot of Nestwood's bank
	if GameState.quest("chick") == 1 and not GameState.flag("chick_carried"):
		spawn_chick()
	GameState.quest_changed.connect(_on_quest)


func _on_quest(id: String) -> void:
	if id == "chick" and GameState.quest("chick") == 1 and chick == null and is_inside_tree():
		spawn_chick()


func spawn_chick() -> void:
	chick = TruePhoenix.new()
	chick.chick = true
	chick.roam = 3.0
	chick.position = f.ground(97.0, 97.0) + Vector3(0, 0.2, 0)
	f.add_child(chick)
	var it := Interactable.new("Scoop up the chick", 2.2, take_chick)
	it.position = Vector3(0, 0.3, 0)
	chick.add_child(it)


func take_chick() -> void:
	if chick == null:
		return
	chick.queue_free()
	chick = null
	GameState.flags["chick_carried"] = true
	Sfx.play("chirp", -6.0, 1.4)
	GameState.changed.emit()
	GameState.show_message("You scoop up the CHICK. It is the size of an apple, furious, and immediately asleep in the crook of your arm.")
	GameState.show_message("Flick: \"That's Maren's littlest. She walked all this way to see the old nests. ...They do that. Even the ones who've never been. Take her home, Ember.\"")


## Voss's errand line (called from Field's own Voss as his first line).
func give_parcel() -> String:
	match GameState.quest("parcel"):
		0:
			GameState.set_quest("parcel", 1)
			GameState.flags["has_parcel"] = true
			GameState.changed.emit()
			return "Peddler Voss: \"You're headed east? Then do a man a kindness. This parcel's for my sister Vessa - she keeps a stall in Sunreach market, by the fountain. The wicket's open in daylight.\"\n\nYou took VOSS'S PARCEL. It is soft, and oddly shaped."
		1:
			return "Peddler Voss: \"Vessa. Sunreach market. The stall with the red awning nearest the bell tower. Don't sit on the parcel.\""
	return "Peddler Voss: \"She LIKED it? Ha! I knew she would. It's a very good hat.\""


# ---------------------------------------------------------------- creatures

func _creatures() -> void:
	heron = WorldHeron.new()
	heron.position = Vector3(Field.TOWER.x - 2.5, f.height_at(Field.TOWER.x, Field.TOWER.y) + 13.1, Field.TOWER.y - 1.4)
	heron.centre = Vector3(Field.LAKE.x - 8.0, 0, Field.LAKE.y - 20.0)
	f.add_child(heron)
	for p: Vector2 in [Vector2(-44, 44), Vector2(48, 70), Vector2(-70, -62), Vector2(66, -92)]:
		_thornback(p)
	var night: Array = []
	for p2: Vector2 in [Vector2(-30, 14), Vector2(26, -12), Vector2(-64, -18), Vector2(70, 16), Vector2(KEEP.x + 14.0, KEEP.y + 16.0), Vector2(KEEP.x + 20.0, KEEP.y + 6.0), Vector2(-12, 44), Vector2(100, 84)]:
		night.append([p2, "wisp"])
	for p3: Vector2 in [Vector2(-90, 12), Vector2(44, 12), Vector2(12, -60), Vector2(-20, -90)]:
		night.append([p3, "moth"])
	for p4: Vector2 in [Vector2(-76, -8), Vector2(74, -9), Vector2(8, 34)]:
		night.append([p4, "cinder"])
	f.life = WorldLife.new(f, {
		"butterflies": 24, "fireflies": 50, "clouds": 9,
		"flocks": [Vector2(-112, 12), Vector2(-40, -10), Vector2(18, 12), Vector2(-8, 58), Vector2(60, -14), Vector2(FARM.x - 3.0, FARM.y + 4.0), Vector2(-66, 52), Vector2(104, 30), Vector2(-20, -70)],
		"fish": [Field.LAKE, 44.0, -0.6],
		"water": [[Field.LAKE, 44.0], [STREAM[1], 3.0], [STREAM[2], 3.0], [STREAM[3], 3.0], [STREAM[4], 3.0], [STREAM[5], 3.0]],
		"ash": [Vector2(0, -150), 0.0, 58.0],
		"night_foes": night,
	})
	f.add_child(f.life)
	for c in f.get_children():
		if c is Cinderling:
			(c as Cinderling).died.connect(GameState.note_kill.bind("cinderling"))


func _process(delta: float) -> void:
	_t += delta
	# Mount Pyre's plume: puffs climb, swell and drift east, one after another
	for i in _smoke.size():
		var u: float = fposmod(_t * 0.035 + float(i) / _smoke.size(), 1.0)
		var sc: float = 16.0 + u * 60.0
		_smoke[i].position = Vector3(u * u * 90.0 + sin(i * 2.4) * 6.0, 206.0 + u * 130.0, sin(i * 1.3) * 8.0)
		_smoke[i].scale = Vector3(sc, sc * 0.62, sc) * minf(1.0, minf(u * 8.0, (1.0 - u) * 5.0))


func _physics_process(delta: float) -> void:
	# the canyon's wind: the further in, the harder it throws her back
	var ember: Node3D = get_tree().get_first_node_in_group("player")
	if ember == null:
		return
	_wind_told = maxf(0.0, _wind_told - delta)
	var p: Vector3 = ember.global_position
	if absf(p.x - CANYON_X) < 14.0 and p.z < -118.0:
		var push: float = smoothstep(-118.0, -128.0, p.z) * 11.0
		ember.global_position.z += push * delta
		if push > 5.0 and _wind_told <= 0.0:
			_wind_told = 25.0
			Sfx.play("wisp", -8.0, 0.6)
			GameState.show_message("The wind out of the canyon picks Ember up by the coat and sets her down where she started.\n---\nFlick: \"It's going UP in there. All of it. You'd need to be lighter than you are, and I'd need to be braver than I am.\"")
