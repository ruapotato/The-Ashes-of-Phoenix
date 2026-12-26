class_name Ashlands
extends Outdoor
## The Ashlands, past the last hill in the south-west of Sunreach Field: a grey desert where everything that ever burned has
## come to lie. Open once the Aerie's wind is loose again and has blown its gate clear (AshlandsGate).
##   ash_land.gd     the firm ground, and the rule the ash obeys: it goes to whatever is warmest
##   ash_fire.gd     the four road-fires (one burns at a time)       ash_kit.gd     what it is all built from
##   ash_places.gd   Lamp Row, the painted hall, the boat, the hand, the dead wood, the glass, the chairs, the Snag
##   ash_folk.gd     Dorcas, Ned and Ambrose, their errands, and somebody who is only ever seen from a long way off
##   ash_glasshouse.gd, ash_bake.gd, ash_order.gd   the small dungeon under the kiln in Lamp Row (area "glasshouse")
##   ashlands_gate.gd   the way in, out in the field
##
## Nothing in here is needed by the story. Kept in GameState.flags, all "al_...": arrived, fire (0 none, else 1..4), seen_f1..4
## (she has been shown what that fire does), egg_told, still_told, tea (1 asked, 2 done), letter (1 carrying, 2 posted,
## 3 told), amb (Ambrose met), tree (she has been in under the Snag: its drift is gone for good and the chairs have turned),
## out (the same, and she has come out again), watch0..2, s_* (sunstones) - and cache_al_*, freed_ashlands, q_hottea, q_letter.

const L := preload("res://scripts/world/ash_land.gd")
const SHIFT := 7.5                      # seconds for the ash to get where it is going

signal settled

var haze := 0.62
var spots: Dictionary = {}               # name -> [place, facing]
var fires: Array[AshFire] = []
var stuff: AshPlaces
var folk: AshFolk
var warm := Vector2.INF                  # what the ash is going to now
var warm_egg := false
var k := 1.0                             # how far it has got
var stale := false                       # the ash has to be asked again, though nothing got warmer
var firm_k := -1.0                       # what the collider was last told
var _was := PackedFloat32Array()
var _next := PackedFloat32Array()
var _moved := PackedInt32Array()         # the points of the grid that change
var _sum := PackedFloat32Array()         # ground and ash together, halved, for the collider
var _map: HeightMapShape3D
var _mat: ShaderMaterial
var _far_mat: ShaderMaterial
var _tex: Array[ImageTexture] = []
var _dome: MeshInstance3D
var _sky: ShaderMaterial
var _drift: CPUParticles3D
var _smoke: Array[CPUParticles3D] = []
var _egg_still := 0.0
var _egg_at := Vector3.INF
var _still := 0.0
var _heed := 0.0
var _going := false
var _showing := false
var _pull := Vector2(0.42, 0.91)
var _pull_want := Vector2(0.42, 0.91)
var _lap_at := 0
var _ways: Array = []
var stuff_late: Array[CPUParticles3D] = []     # (particles may not be started before they are in the tree)


func _init() -> void:
	_lap_at = Time.get_ticks_msec()
	L.ensure()
	L.great_gone = GameState.flag("al_tree")
	size = L.SIZE
	res = L.N - 1
	kill_y = -40.0
	setup(9130)
	set_meta("music", "grounds")
	lap("land")
	var f: int = clampi(int(GameState.flags.get("al_fire", 0)), 0, L.FIRES.size())
	if f > 0:
		warm = L.FIRES[f - 1]
	_next = L.heap(warm)
	_was = _next
	build_terrain()
	_far_country()
	lap("ground")
	for i in L.FIRES.size():
		var fire := AshFire.new(self, i)
		fire.position = L.firm(L.FIRES[i])
		fire.rotation.y = [2.4, -1.9, 0.6, 2.8][i]
		add_child(fire)
		fires.append(fire)
		fire.burn(f == i + 1, true)
	stuff = AshPlaces.new(self)
	add_child(stuff)
	lap("places")
	folk = AshFolk.new(self)
	add_child(folk)
	_strew()
	lap("litter")
	_foes()
	_finds()
	WorldProps.cull_small_things(self)
	for n: Node3D in [self, stuff, folk]:
		WorldProps.merge_static(n, [], 0, -1, 48.0)
	lap("merging")
	places = [[L.STREET, 30.0, "lamp_row"], [L.TREE, 30.0, "the_snag"], [L.HOME, 13.0, "dorcas"]]
	life = WorldLife.new(self, {"butterflies": 0, "fireflies": 0, "clouds": 0, "night_foes": [[Vector2(18, -112), "wisp"], [Vector2(-104, -16), "wisp"], [Vector2(-8, 104), "wisp"], [Vector2(122, 36), "moth"], [Vector2(-60, -92), "moth"]]})
	add_child(life)
	_air()
	var out: Vector2 = L.GATE + L.GATE.normalized() * 6.4
	exit_to("field", out.x, out.y, 3.4)
	lap("life")


func lap(what: String) -> void:
	if OS.get_cmdline_user_args().has("laps"):
		print("       %-16s %d ms" % [what, Time.get_ticks_msec() - _lap_at])
		_lap_at = Time.get_ticks_msec()


func _ready() -> void:
	for p in stuff_late:
		p.emitting = true
	if not GameState.flag("al_arrived"):
		GameState.flags["al_arrived"] = true
		say("Grey, all the way to the edge, and then the edge goes up and is the sky.\n\nThere is no wind. The ash is moving anyway.\n---\nFlick: \"What burned?\"\n\nHe looks at it for a while.\n\nFlick: \"No, but what BURNED? There's too much. There isn't that much of anything.\"")


func say(t: String) -> void:
	for chunk: String in t.split("\n---\n"):
		if chunk.strip_edges() != "":
			GameState.show_message(chunk)


## An errand, whether or not the map has been told about it yet.
func errand(id: String, state: int, title: String) -> void:
	if GameState.QUESTS.has(id):
		GameState.set_quest(id, state)
		return
	GameState.flags["q_" + id] = state
	GameState.toast(("New errand: " if state == 1 else "Errand done: ") + title)
	if state == 2:
		Sfx.play("quest", -8.0)


func main_node() -> Node:
	for n in get_tree().get_nodes_in_group("main"):
		if "weather_dim" in n:
			return n
	return null


## What Flick says here when he is asked. (Nothing in the Ashlands has to be done, so mostly he wonders about things.)
static func hint() -> String:
	if GameState.flag("al_out"):
		return "Flick: \"North. All of them. ...Can we go home a bit, Ember? Just to look at it?\""
	if not range(1, 5).any(func(n: int) -> bool: return GameState.flag("al_seen_f%d" % n)):
		return "Flick: \"There's a sort of iron basket up on a post, by the gate. All laid, and nobody's lit it. I'd light it. I'd light it just to be RUDE to all this.\""
	if int(GameState.flags.get("al_letter", 0)) == 1:
		return "Flick: \"Number Six: north side, east end, under the ash. What you want is something warm, further east than that. And we know what's warm.\""
	if not GameState.flag("al_seen_f3"):
		return "Flick: \"It goes to the nearest warm thing. So if you want to see what's UNDER a hill, light something a little way off from it.\""
	if not GameState.flag("al_seen_f4"):
		return "Flick: \"There's a fourth fire, away down south past the boat. A hill's not only for getting things out from under, you know. You can stand on it.\""
	if not GameState.flag("al_egg_told"):
		return "Flick: \"That big heap by the tree never even looks up. It'd take something warmer than a fire. Two hands. Egg-shaped. I'm only SAYING.\""
	return "Flick: \"It'll follow the egg anywhere. Put the egg down in that big stone hand, and see what the tree looks like with its blanket off. ...Or don't. We could not.\""


# ---------------------------------------------------------------- the ground

func ash_at(x: float, z: float) -> float:
	if k >= 1.0:
		return L.read(_next, x, z)
	return lerpf(L.read(_was, x, z), L.read(_next, x, z), ease_(k))


func height_at(x: float, z: float) -> float:
	return L.base(x, z) + ash_at(x, z)


static func ease_(f: float) -> float:
	return f * f * (3.0 - 2.0 * f)


func path_at(x: float, z: float) -> float:
	return L.lie(x, z).r


func growable(_x: float, _z: float) -> bool:
	return false


func surface_at(p: Vector3) -> String:
	if p.y > height_at(p.x, p.z) + 0.25:
		return "stone"
	var c: Color = L.lie(p.x, p.z)
	return "stone" if (c.r > 0.5 or c.g > 0.5) and ash_at(p.x, p.z) < 0.2 else "dirt"


func _texture(g: PackedFloat32Array) -> ImageTexture:
	return ImageTexture.create_from_image(Image.create_from_data(L.N, L.N, false, Image.FORMAT_RF, g.to_byte_array()))


func build_terrain() -> void:
	_tex = [_texture(L._b), _texture(_was), _texture(_next)]
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://shaders/ashlands_ground.gdshader")
	_mat.set_shader_parameter("firm", _tex[0])
	_mat.set_shader_parameter("was", _tex[1])
	_mat.set_shader_parameter("next", _tex[2])
	var body := StaticBody3D.new()
	body.name = "Land"
	body.set_meta("nobake", true)
	_map = HeightMapShape3D.new()
	_map.map_width = L.N
	_map.map_depth = L.N
	_sum.resize(L.N * L.N)
	for i in L.N * L.N:
		_sum[i] = (L._b[i] + _next[i]) * 0.5
	_map.map_data = _sum
	var cs := CollisionShape3D.new()
	cs.shape = _map
	cs.scale = Vector3.ONE * L.CELL
	body.add_child(cs)
	var tile := 32
	for tj in (L.N - 1) / tile:
		for ti in (L.N - 1) / tile:
			var verts := PackedVector3Array()
			var norms := PackedVector3Array()
			var uvs := PackedVector2Array()
			var cols := PackedColorArray()
			var idx := PackedInt32Array()
			for j in tile + 1:
				for i2 in tile + 1:
					var gi: int = ti * tile + i2
					var gj: int = tj * tile + j
					verts.append(Vector3(gi * L.CELL - L.HALF, 0.0, gj * L.CELL - L.HALF))
					norms.append(Vector3.UP)
					uvs.append(Vector2(gi, gj))
					cols.append(L._c[gj * L.N + gi])
			for j2 in tile:
				for i3 in tile:
					var a: int = j2 * (tile + 1) + i3
					idx.append_array(PackedInt32Array([a, a + 1, a + tile + 1, a + 1, a + tile + 2, a + tile + 1]))
			var arr: Array = []
			arr.resize(Mesh.ARRAY_MAX)
			arr[Mesh.ARRAY_VERTEX] = verts
			arr[Mesh.ARRAY_NORMAL] = norms
			arr[Mesh.ARRAY_TEX_UV] = uvs
			arr[Mesh.ARRAY_COLOR] = cols
			arr[Mesh.ARRAY_INDEX] = idx
			var mesh := ArrayMesh.new()
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
			mesh.custom_aabb = AABB(verts[0] - Vector3(0, 8, 0), Vector3(tile * L.CELL, 48.0, tile * L.CELL))
			var mi := MeshInstance3D.new()
			mi.mesh = mesh
			mi.material_override = _mat
			body.add_child(mi)
	add_child(body)


## What is past the edge: more of it.
func _far_country() -> void:
	var cell := 16.0
	var half := 560.0
	var n: int = int(half * 2.0 / cell) + 1
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	for j in n:
		for i in n:
			var x: float = i * cell - half
			var z: float = j * cell - half
			var inside: bool = maxf(absf(x), absf(z)) < L.HALF - 1.0
			verts.append(Vector3(x, L.far(x, z) - (2.6 if inside else 0.0), z))
			uvs.append(Vector2(i, j))
			cols.append(Color(0, 0, 1, 0))
	for j2 in n - 1:
		for i2 in n - 1:
			var x0: float = i2 * cell - half
			var z0: float = j2 * cell - half
			if x0 > -L.HALF + 10.0 and x0 + cell < L.HALF - 10.0 and z0 > -L.HALF + 10.0 and z0 + cell < L.HALF - 10.0:
				continue
			var a: int = j2 * n + i2
			idx.append_array(PackedInt32Array([a, a + 1, a + n, a + 1, a + n + 1, a + n]))
	_far_mat = _mat.duplicate() as ShaderMaterial
	_far_mat.set_shader_parameter("moving_land", false)
	var mi := WorldProps.part(self, MeshKit.build(verts, uvs, idx, cols), _far_mat)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.name = "Far"


# ---------------------------------------------------------------- the ash moves

## A road-fire has been lit. The one that was burning goes out.
func light(i: int) -> void:
	GameState.flags["al_fire"] = i + 1
	for f in fires:
		if f.i != i and f.lit:
			f.burn(false)
	fires[i].burn(true)
	GameState.save_game()
	_call_ash()
	var key := "al_seen_f%d" % (i + 1)
	if not GameState.flag(key):
		var first: bool = not range(1, 5).any(func(n: int) -> bool: return GameState.flag("al_seen_f%d" % n))
		GameState.flags[key] = true
		_show(i, first)


## Puts every fire out (nobody has to do it by hand).
func douse() -> void:
	GameState.flags["al_fire"] = 0
	for f in fires:
		if f.lit:
			f.burn(false)
	_call_ash()


## The warmest thing there is: [where, is it the egg].
func warmest() -> Array:
	var egg: PhoenixEgg = PhoenixEgg.out(get_tree()) if is_inside_tree() else null
	if egg != null and _egg_still > 1.2:
		return [Vector2(_egg_at.x, _egg_at.z), true]
	var f: int = int(GameState.flags.get("al_fire", 0))
	return [L.FIRES[f - 1] if f > 0 else Vector2.INF, false]


## In under the Snag nothing comes down on her: the ash waits till she is out.
func sheltered(p: Vector3) -> bool:
	return Vector2(p.x, p.z).distance_to(L.TREE) < 14.0


func _call_ash() -> void:
	var w: Array = warmest()
	var at: Vector2 = w[0]
	if at == warm and w[1] == warm_egg and not stale:
		return
	var ember: Node3D = get_tree().get_first_node_in_group("player")
	if ember != null and sheltered(ember.global_position):
		return                             # (asked again every frame until it can)
	stale = false
	var to: PackedFloat32Array = L.heap(at, w[1])
	if k < 1.0:
		var e: float = ease_(k)
		for i in _moved:
			_was[i] = lerpf(_was[i], _next[i], e)
	else:
		_was = _next
	var old: Vector2 = warm
	var old_egg: bool = warm_egg
	warm = at
	warm_egg = w[1]
	_next = to
	_moved.clear()
	for i2 in L.N * L.N:
		if absf(_next[i2] - _was[i2]) > 0.004:
			_moved.append(i2)
	k = 0.0
	firm_k = 0.0
	(_tex[1] as ImageTexture).update(Image.create_from_data(L.N, L.N, false, Image.FORMAT_RF, _was.to_byte_array()))
	(_tex[2] as ImageTexture).update(Image.create_from_data(L.N, L.N, false, Image.FORMAT_RF, _next.to_byte_array()))
	_mat.set_shader_parameter("k", 0.0)
	# smoke off the crests of the ones that are going anywhere, nearest first
	var going: Array = []
	for d in L.DUNES.size():
		var a: Vector2 = L.dune_at(d, old, old_egg)
		var b: Vector2 = L.dune_at(d, warm, warm_egg)
		if a.distance_to(b) > 2.0:
			going.append([a, b])
	var me: Vector2 = Vector2(ember.global_position.x, ember.global_position.z) if ember != null else Vector2.ZERO
	going.sort_custom(func(p: Array, q: Array) -> bool: return (p[0] as Vector2).distance_to(me) < (q[0] as Vector2).distance_to(me))
	for s in _smoke.size():
		_smoke[s].emitting = s < going.size()
		if s < going.size():
			_smoke[s].set_meta("way", going[s])
	if not going.is_empty():
		_pull_want = ((going[0][1] as Vector2) - (going[0][0] as Vector2)).normalized()
		Sfx.play("wisp", -10.0, 0.35)
		Sfx.play("rustle", -6.0, 0.4)


func _slide(delta: float) -> void:
	if k >= 1.0:
		return
	k = minf(1.0, k + delta / SHIFT)
	var e: float = ease_(k)
	_mat.set_shader_parameter("k", e)
	_mat.set_shader_parameter("stir", sin(k * PI))
	if k >= 1.0 or k - firm_k > 0.016:
		firm_k = k
		for i in _moved:
			_sum[i] = (L._b[i] + lerpf(_was[i], _next[i], e)) * 0.5
		_map.map_data = _sum
	for s in _smoke:
		if s.emitting and s.has_meta("way"):
			var w: Array = s.get_meta("way")
			var c: Vector2 = (w[0] as Vector2).lerp(w[1], e)
			s.global_position = Vector3(c.x, height_at(c.x, c.y) + 0.4, c.y)
			if k > 0.93:
				s.emitting = false
	# whatever is standing on it goes up with it
	for g: String in ["player", "egg", "enemy", "earwig", "al_floats"]:
		for n in get_tree().get_nodes_in_group(g):
			var b := n as Node3D
			if b == null or not (g == "player" or is_ancestor_of(b)):
				continue
			var p: Vector3 = b.global_position
			if g == "player" and (b as EmberPlayer).is_mounted():
				continue
			var y: float = height_at(p.x, p.z)
			if p.y < y - 0.01 and (g == "al_floats" or p.y > y - 3.0):
				b.global_position.y = y
				if b is CharacterBody3D:
					(b as CharacterBody3D).velocity.y = maxf(0.0, (b as CharacterBody3D).velocity.y)
			elif g == "al_floats":
				b.global_position.y = y
	if k >= 1.0:
		_was = _next
		settled.emit()


## The first time each fire is lit she is shown what comes of it.
func _show(i: int, first: bool) -> void:
	if not is_inside_tree() or _showing:
		return
	var ember := get_tree().get_first_node_in_group("player") as EmberPlayer
	if ember == null or ember.is_mounted():
		return
	_showing = true
	ember.frozen = true
	var d: int = [0, 2, 1, 3][i]
	var a: Vector2 = L.DUNES[d][0]
	var b: Vector2 = L.dune_at(d, L.FIRES[i])
	var way: Vector2 = (b - a).normalized()
	var side := Vector2(-way.y, way.x)
	if (a + side * 30.0).length() > (a - side * 30.0).length():
		side = -side
	var mid: Vector2 = a.lerp(b, 0.45)
	var eye: Vector2 = mid + side * 37.0 - way * 6.0
	var cam := Camera3D.new()
	cam.fov = 58.0
	cam.far = 600.0
	add_child(cam)
	await get_tree().create_timer(0.7).timeout
	if not is_inside_tree():
		return
	cam.look_at_from_position(Vector3(eye.x, L.base(eye.x, eye.y) + 17.0, eye.y), Vector3(mid.x, L.base(mid.x, mid.y) + 2.0, mid.y))
	cam.make_current()
	for t in 330:
		await get_tree().physics_frame
		if not is_inside_tree():
			return
		cam.global_position += Vector3(way.x, 0.02, way.y) * 0.012
	var main: Node = main_node()
	if main != null:
		((main.get("rig") as FollowCamera).camera).make_current()
	cam.queue_free()
	ember.frozen = false
	_showing = false
	if first:
		say("Flick: \"It went TOWARD it. The whole hill. It got up, and it went toward the fire, like - like cats.\"\n---\nFlick: \"So it isn't on top of where it was any more. ...What was it on top OF?\"")
	else:
		say(["Flick: \"And off it goes. Somebody over there's got their doorstep back.\"", "Flick: \"There! That's half a street that was under that.\"", "Flick: \"That end of the street now. There's a DOOR in that big bottle thing.\"", "Flick: \"It's gone and piled up against the BOAT, look. You could nearly walk up it.\""][i])


# ---------------------------------------------------------------- light and air

func _air() -> void:
	_dome = MeshInstance3D.new()
	var ball_ := SphereMesh.new()
	ball_.radius = 545.0
	ball_.height = 1090.0
	ball_.radial_segments = 48
	ball_.rings = 24
	_dome.mesh = ball_
	_sky = ShaderMaterial.new()
	_sky.shader = load("res://shaders/ashlands_sky.gdshader")
	_sky.render_priority = -120             # (it counts as see-through, and is nearest of all: behind everything, please)
	_dome.material_override = _sky
	_dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_dome.extra_cull_margin = 9000.0
	add_child(_dome)
	# flakes in the air about her: most come down, some have changed their minds
	_drift = CPUParticles3D.new()
	_drift.amount = 190
	_drift.lifetime = 6.5
	_drift.preprocess = 6.0
	_drift.local_coords = false
	_drift.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_drift.emission_box_extents = Vector3(17, 5, 17)
	_drift.direction = Vector3(0.3, 0.2, 0.1)
	_drift.spread = 180.0
	_drift.initial_velocity_min = 0.15
	_drift.initial_velocity_max = 0.7
	_drift.gravity = Vector3(0.04, 0.03, 0.05)
	_drift.scale_amount_min = 0.4
	_drift.scale_amount_max = 1.5
	var fade := Gradient.new()
	fade.set_color(0, Color(0.85, 0.83, 0.82, 0.0))
	fade.add_point(0.25, Color(0.86, 0.84, 0.82, 0.75))
	fade.add_point(0.7, Color(0.55, 0.54, 0.55, 0.6))
	fade.set_color(3, Color(0.5, 0.5, 0.5, 0.0))
	_drift.color_ramp = fade
	var q := QuadMesh.new()
	q.size = Vector2(0.055, 0.055)
	q.material = FoeKit._soft_dot()
	_drift.mesh = q
	add_child(_drift)
	for s in 4:
		var p := CPUParticles3D.new()
		p.amount = 46
		p.lifetime = 2.6
		p.local_coords = false
		p.emitting = false
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		p.emission_box_extents = Vector3(9, 0.6, 9)
		p.direction = Vector3(0, 0.5, 1)
		p.spread = 30.0
		p.initial_velocity_min = 1.0
		p.initial_velocity_max = 3.2
		p.gravity = Vector3(0, 0.2, 0)
		p.scale_amount_min = 0.6
		p.scale_amount_max = 1.6
		var g := Gradient.new()
		g.set_color(0, Color(0.72, 0.70, 0.69, 0.0))
		g.add_point(0.3, Color(0.74, 0.72, 0.71, 0.26))
		g.set_color(2, Color(0.70, 0.69, 0.69, 0.0))
		p.color_ramp = g
		var q2 := QuadMesh.new()
		q2.size = Vector2(4.2, 4.2)
		q2.material = FoeKit._soft_dot()
		p.mesh = q2
		add_child(p)
		_smoke.append(p)


## The hour still turns here, but not much comes of it: no blue, no gold.
func _grade() -> void:
	var main: Node = main_node()
	if main == null:
		return
	var day: float = GameState.daylight()
	main.set("weather_dim", 0.0)
	var env: Environment = main.get("_env")
	var sun: DirectionalLight3D = main.get("_sun")
	env.fog_light_color = Color(0.085, 0.092, 0.120).lerp(Color(0.60, 0.575, 0.56), day)
	env.ambient_light_color = Color(0.40, 0.45, 0.62).lerp(Color(0.70, 0.70, 0.75), day)
	env.ambient_light_energy = lerpf(0.42, 0.52, day)
	sun.light_color = Color(0.70, 0.78, 1.0).lerp(Color(1.0, 0.955, 0.90), day)
	for m: ShaderMaterial in AshKit.falls.values():
		m.set_shader_parameter("lit", lerpf(0.13, 1.0, day))
	(main.get("_stars") as Node3D).visible = false
	life._rain.visible = false
	var toward: Vector3 = sun.global_basis.z
	_sky.set_shader_parameter("day", day)
	_sky.set_shader_parameter("sun", Vector2(atan2(toward.z, toward.x), toward.y / maxf(0.1, Vector2(toward.x, toward.z).length())))
	var cam: Camera3D = get_viewport().get_camera_3d()
	if cam != null:
		_dome.global_position = cam.global_position
		var to: Vector2 = L.TREE - Vector2(cam.global_position.x, cam.global_position.z)
		_sky.set_shader_parameter("snag", to if to.length() > 1.0 else Vector2(0, 1))


# ---------------------------------------------------------------- the frame

func _process(delta: float) -> void:
	super._process(delta)
	_grade()
	var ember := get_tree().get_first_node_in_group("player") as EmberPlayer
	if ember == null:
		return
	_drift.global_position = ember.global_position + Vector3(0, 3.5, 0)
	_pull = _pull.lerp(_pull_want, 1.0 - exp(-0.8 * delta))
	for m: ShaderMaterial in [_mat, _far_mat]:
		m.set_shader_parameter("pull", _pull)
		m.set_shader_parameter("day", GameState.daylight())
	# it notices her too, if she stays anywhere long enough
	var quiet: bool = ember.velocity.length() < 0.4 and ember.is_on_floor() and not ember.is_mounted()
	_still = _still + delta if quiet else 0.0
	var on_ash: bool = height_at(ember.global_position.x, ember.global_position.z) > ember.global_position.y - 0.3
	_heed = move_toward(_heed, 1.0 if _still > 3.5 and on_ash and PhoenixEgg.out(get_tree()) == null else 0.0, delta * (0.35 if _still > 0.0 else 1.6))
	_mat.set_shader_parameter("her", ember.global_position)
	_mat.set_shader_parameter("listening", _heed)
	if _heed > 0.95 and not GameState.flag("al_still_told") and GameState.message_text == "" and not _showing:
		GameState.flags["al_still_told"] = true
		say("Flick, not moving at all: \"Ember. Don't jump. Look at the ground.\"\n---\nFlick: \"It's all pointing at US.\"")
	for e: Array in _ways:
		var off: Vector3 = ember.global_position - (e[0] as Vector3)
		if Vector2(off.x, off.z).length() < float(e[1]) and absf(off.y) < 2.5 and not ember.frozen:
			get_tree().call_group("main", "goto", e[2])
			return
	if not _going and not ember.frozen and Vector2(ember.global_position.x, ember.global_position.z).length() > L.EDGE and Vector2(ember.global_position.x, ember.global_position.z).distance_to(L.GATE) > 11.0:
		_walk_round(ember)


func _physics_process(delta: float) -> void:
	var egg: PhoenixEgg = PhoenixEgg.out(get_tree())
	if egg == null:
		_egg_still = 0.0
		_egg_at = Vector3.INF
	else:
		var p: Vector3 = egg.global_position
		if _egg_at == Vector3.INF or Vector2(p.x - _egg_at.x, p.z - _egg_at.z).length() > 2.0:
			_egg_at = p
			_egg_still = 0.0
		_egg_still += delta
		if _egg_still > 3.0 and warm_egg and not GameState.flag("al_egg_told") and GameState.message_text == "" and k > 0.12:
			GameState.flags["al_egg_told"] = true
			say("Flick: \"It's not going to the fires. It's going to the EGG.\"\n---\nFlick: \"I suppose that's the warmest thing there is. Apart from you.\"\n\nHe thinks about that, and gets further into your hair.")
	_call_ash()
	_slide(delta)


## Straight on, for as long as anybody likes, comes back to where it began.
func _walk_round(ember: EmberPlayer) -> void:
	_going = true
	ember.frozen = true
	var main: Node = main_node()
	await create_tween().tween_property(main.get("hud"), "fade", 1.0, 0.45).finished
	if not is_inside_tree():
		return
	var p := Vector2(ember.global_position.x, ember.global_position.z).normalized() * (L.EDGE - 13.0)
	var at := Vector3(p.x, height_at(p.x, p.y) + 0.4, p.y)
	var yaw: float = atan2(-p.x, -p.y)
	if ember.is_mounted():
		ember.mount.global_position = at
		ember.mount.rotation.y = yaw
	else:
		ember.global_position = at
	ember.velocity = Vector3.ZERO
	ember.rotation.y = yaw
	(main.get("rig") as FollowCamera).yaw = yaw + PI
	(main.get("rig") as FollowCamera).global_position = at + Vector3(0, 1.35, 0)
	await get_tree().physics_frame
	ember.frozen = false
	var n: int = int(GameState.flags.get("al_round", 0))
	GameState.flags["al_round"] = n + 1
	say(["You walk straight on for an hour, keeping the big tree behind you. Then it is in front of you.\n---\nFlick: \"We didn't turn round. I was WATCHING. We did not turn round.\"", "Flick: \"And there's the tree again. It's always the tree. I'm starting to take it personally.\"", "Flick: \"Tree.\""][mini(n, 2)])
	await create_tween().tween_property(main.get("hud"), "fade", 0.0, 0.5).finished
	_going = false


func spawn_for(prev: String) -> Array:
	if prev == "glasshouse" and spots.has("kiln"):
		var s: Array = spots["kiln"]
		var q: Vector3 = (s[0] as Vector3) + Vector3(0, 0, 3.6)
		return [Vector3(q.x, height_at(q.x, q.z) + 0.3, q.z), 0.0]
	return [Vector3(L.GATE.x, height_at(L.GATE.x, L.GATE.y) + 0.3, L.GATE.y), atan2(-L.GATE.x, -L.GATE.y)]


## Leads on to another area, for good or (if it can be buried) for as long as it is clear.
func way_to(target: String, at: Vector3, radius: float) -> void:
	_ways.append([at, radius, target])


func safe_ground(p: Vector3) -> bool:
	return Vector2(p.x, p.z).length() < L.EDGE - 5.0 and k >= 1.0


func respawn_point() -> Array:
	var r: Array = super.respawn_point()
	var p: Vector3 = r[0]
	p.y = maxf(p.y, height_at(p.x, p.z) + 0.3)      # (the ground may have come up since)
	return [p, r[1]]


# ---------------------------------------------------------------- what lies about

func batch(mesh: Mesh, material: Material, xf: Array, reach: float = 0.0, shadows: bool = false) -> void:
	var cells: Dictionary = {}
	for t: Transform3D in xf:
		var key := Vector2i(int(floor(t.origin.x / 56.0)), int(floor(t.origin.z / 56.0)))
		if not cells.has(key):
			cells[key] = []
		(cells[key] as Array).append(t)
	for key2: Vector2i in cells:
		var list: Array = cells[key2]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = list.size()
		var mid: Vector3 = (list[0] as Transform3D).origin
		for i in list.size():
			var t2: Transform3D = list[i]
			mm.set_instance_transform(i, Transform3D(t2.basis, t2.origin - mid))
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = material
		mmi.position = mid
		if reach > 0.0:
			mmi.visibility_range_end = reach
		if not shadows:
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mmi)


## Small things on the firm ground, that the ash goes over and comes off again.
func _strew() -> void:
	var stones: Array = [[], [], []]
	var stalks: Array = []
	var odd: Array = [[], [], []]
	for i in 2600:
		var a: float = rng.randf() * TAU
		var r: float = sqrt(rng.randf()) * (L.EDGE + 6.0)
		var p := Vector2(cos(a), sin(a)) * r
		if L.steep(p.x, p.y) > 1.1 or p.distance_to(L.TREE) < 12.0:
			continue
		var g: Vector3 = L.firm(p)
		var lie: Color = L.lie(p.x, p.y)
		var roll: float = rng.randf()
		if roll < 0.42:
			if lie.r > 0.6:
				continue
			var s: float = 0.07 + 0.34 * pow(rng.randf(), 3.0)
			(stones[i % 3] as Array).append(Transform3D(Basis.from_euler(Vector3(rng.randf() * 0.6, rng.randf() * TAU, rng.randf() * 0.6)) * Basis.from_scale(Vector3.ONE * s), g + Vector3(0, s * 0.18, 0)))
		elif roll < 0.86:
			if lie.r > 0.3 or lie.g > 0.3 or L.rnd(p.x, p.y, 2.2) < 0.02:
				continue
			var s2: float = rng.randf_range(0.55, 1.25)
			stalks.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3(s2, s2 * rng.randf_range(0.8, 1.3), s2)), g - Vector3(0, 0.03, 0)))
		elif roll < 0.905 and L.open_ground(p, 0.5):
			var kind: int = i % 3
			var tilt: Vector3 = [Vector3(rng.randf_range(0.2, 1.2), rng.randf() * TAU, 0), Vector3(0, rng.randf() * TAU, rng.randf_range(-0.1, 0.1)), Vector3(rng.randf_range(0.2, 1.4), rng.randf() * TAU, 0.3)][kind]
			(odd[kind] as Array).append(Transform3D(Basis.from_euler(tilt) * Basis.from_scale(Vector3.ONE * rng.randf_range(0.7, 1.1)), g + Vector3(0, [0.12, 0.0, 0.05][kind], 0)))
	for v in 3:
		batch(AshKit.litter(v), AshKit.mat("smooth"), stones[v], 85.0)
		batch(AshKit.litter(3 + v), AshKit.mat(["boards", "boards", "brick"][v]), odd[v], 80.0)
	var dry := Mats.toon(Color(0.42, 0.40, 0.385), {"color2": Color(0.70, 0.67, 0.62), "gradient": 1.0, "outline": 0.0, "double_sided": true, "shade_soft": 0.3})
	batch(CanyonKit.plant("al_stalk", 11, 0.62, 0.009, 0.42), dry, stalks, 60.0)
	# great stones, standing where they always stood
	for i2 in 46:
		var a2: float = i2 * 2.4
		var r2: float = 22.0 + 146.0 * AshKit.hash1(i2 * 3.0)
		var p2 := Vector2(cos(a2), sin(a2)) * r2
		if not L.open_ground(p2, 3.0) or L.steep(p2.x, p2.y) > 0.8:
			continue
		var s3: float = 0.7 + 1.9 * pow(AshKit.hash1(i2 * 7.0), 2.0)
		var b := WorldProps.body(self, L.firm(p2) - Vector3(0, s3 * 0.25, 0), a2)
		WorldProps.part(b, AshKit.litter(i2 % 3), AshKit.mat("smooth"), Vector3(0, s3 * 0.45, 0), Vector3(1.0, 1.25, 1.0) * s3)
		WorldProps.collider(b, Vector3(1.75, 1.35, 1.35) * s3, Vector3(0, s3 * 0.42, 0))


## Trouble keeps to the open: off the road, off the doors, off every place she is likely to land.
func _foes() -> void:
	var put := func(n: Node3D, x: float, z: float, yaw: float = 0.0) -> void:
		n.position = Vector3(x, height_at(x, z) + 0.06, z)
		n.rotation.y = yaw
		add_child(n)
	for s: Vector2 in [Vector2(56, 18), Vector2(-34, 6), Vector2(-104, -108), Vector2(-44, 112), Vector2(74, 128), Vector2(-138, 74)]:
		put.call(FoeSinker.new(), s.x, s.y)
	for c: Vector2 in [Vector2(70, -132), Vector2(128, -34), Vector2(-24, -72), Vector2(14, 22), Vector2(-96, -52), Vector2(98, 112)]:
		var foe := Cinderling.new()
		foe.died.connect(GameState.note_kill.bind("cinderling"))
		put.call(foe, c.x, c.y)
	put.call(FoeDoorman.new(), L.DOORS.x + 2.5, L.DOORS.y + 1.0, 1.2)
	put.call(FoeHuffer.new(), -8.0, 86.0)
	put.call(FoeHuffer.new(), 152.0, -20.0)
	for g: Vector2 in [Vector2(40, 34), Vector2(-60, 24), Vector2(-112, 60), Vector2(66, -48), Vector2(0, -60)]:
		put.call(FoeGloam.new(), g.x, g.y)
	FoeTwigling.pack(self, Vector3(-20.0, height_at(-20.0, -108.0) + 0.1, -108.0), 3)
	for m: Vector2 in [Vector2(-44, -104), Vector2(-66, -114)]:
		var moth := Moth.new()
		moth.position = Vector3(m.x, height_at(m.x, m.y) + 3.4, m.y)
		add_child(moth)


## Loose sunstones, on the firm ground: some are only there when the ash is somewhere else.
func _finds() -> void:
	for e: Array in [[84, -112, 1], [66, -84, 1], [18, -34, 5], [30, -33, 1], [44, -35, 1], [4, -35, 1], [-8, -33, 5], [96, -65, 5], [101, 68, 20], [-14, 40, 5], [24, 62, 5], [24, 54, 1], [-36, -112, 1], [-30, -130, 5], [-118, -36, 5], [-130, -52, 1],
			[-128, 22, 20], [136, 14, 20], [4, -84, 5], [-14, 142, 20], [-96, -78, 20], [-90, -8, 1], [-60, 66, 1], [48, 126, 1], [150, 40, 5], [-150, -10, 5]]:
		VillageBuild.kept_stone(self, "al_s_%d_%d" % [int(e[0]), int(e[1])], int(e[2]), L.firm(Vector2(e[0], e[1])))
