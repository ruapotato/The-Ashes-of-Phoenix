class_name VillageBuild
extends Node3D
## The parts of Hearthvale that Ember goes into, climbs on, wades through and falls down: the doors of the
## huts and their roofs, the well and its shaft, the pond, the three courses (the perch run over the roofs,
## the jetty posts in the pond, the shelf-fungus climb up the Roost), the empty stone on the hill and the
## barrow door under it, the north gate and its watchman, and every sunstone lying about the village.
## Village adds one of these as a child named "Works".
##
## Sunstones here are picked up once: each has a flag in GameState.flags, so walking in and out of a house
## does not put them back.

const HOUSES := {0: "home", 1: "house_maren", 2: "house_pip", 3: "smithy", 5: "house_tolle"}
const OUT_OF_DOORS := 3.0
const DOOR_PROMPT := {"home": "Go into your house", "smithy": "Go into the smithy", "house_maren": "Go into Maren's house", "house_pip": "Go into Pip and Wren's house", "house_tolle": "Go into Old Tolle's house"}
## The well stands on a vertex of the terrain grid (size 190, 120 cells), so that the four cells round it
## can be left out of the ground mesh and the shaft is a real hole.
const WELL := Vector2(-95.0 + 58.0 * 190.0 / 120.0, -95.0 + 63.0 * 190.0 / 120.0)
const WELL_R := 0.82           # the shaft's inner radius
const WATER_Y := -0.3          # the pond's surface
const POND_BED := -3.1         # its bed in the middle: well over Ember's head
const GATE_Z := -64.0
const BARROW_DOOR := Vector2(-21.0, -15.0)
const SHIELD_PRICE := 50
const BIRD_LAYER := 128        # only true phoenixes collide with this: they float on the pond
const STACKS: Array = [[0, -2.0], [1, 1.9], [3, PI]]                             # [hut, bearing]: crates up to a roof
const PERCHES: Array = [[6.45, 0.9, 3.2], [8.60, -0.9, 3.45], [10.4, 0.7, 3.65]]   # [along, aside, height] from hut 0 to hut 4
const BOARD_TOP := 3.45        # the springboard on Ember's roof (above the ground), and how far out it reaches
const BOARD_END := 4.55
const PLAY := Vector2(-13.2, -0.9)                                               # where the children run about

static var _zones: Array = []

var v: Village
var _shut_door: Interactable
var gate: TrailGate
var mouth: BarrowMouth
var brandt: Villager
var stones: Array = []         # every sunstone of the village: [flag, value, position, tag]
var ripples := 0               # how many rings she has raised wading (tests)
var _gate_try: Interactable
var _well_y := 0.0
var _rings: Array[MeshInstance3D] = []
var _ring_age: Array[float] = []
var _ring_next := 0.0
var _check := 0.0
var _refused := 0.0
var _opening := false


func _init(village: Village) -> void:
	v = village
	name = "Works"
	v.child_entered_tree.connect(_on_child)


## All there is to do, in order (see Village.steps).
func steps() -> Array[Callable]:
	return [_huts, _well, _pond, _roost_climb, _perch_run, _shrine, _gate, _sunstones]


# ---------------------------------------------------------------- shared helpers

## A sunstone that is only ever found once. Returns null if she already has it.
static func kept_stone(parent: Node3D, key: String, value: int, at: Vector3) -> Sunstone:
	if GameState.flag(key):
		return null
	var s := Sunstone.new()
	s.value = value
	s.position = at
	s.body_entered.connect(func(b: Node3D) -> void:
		if b is EmberPlayer:
			GameState.flags[key] = true)
	parent.add_child(s)
	return s


## A lathe seen from the inside (or the outside): profile entries are [y, radius], top to bottom or bottom
## to top. UV.y runs 0 -> 1 along the profile.
static func shell(profile: Array, segs: int = 20, inward: bool = true) -> ArrayMesh:
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	var n: int = profile.size()
	var uv2 := PackedVector2Array()          # (its frame: up the slope, and round: MeshKit)
	var tan := PackedFloat32Array()
	var wide := 0.0
	var far := PackedFloat32Array([0.0])
	for i in n:
		wide = maxf(wide, float(profile[i][1]))
		if i > 0:
			far.append(far[i - 1] + Vector2(profile[i][0], profile[i][1]).distance_to(Vector2(profile[i - 1][0], profile[i - 1][1])))
	var mine: Vector2 = MeshKit._code(MeshKit.ROUND, segs, TAU * wide, far[n - 1])
	for i in n:
		var e: Array = profile[i]
		for j in segs + 1:
			var a: float = TAU * j / segs
			verts.append(Vector3(cos(a) * float(e[1]), float(e[0]), sin(a) * float(e[1])))
			uvs.append(Vector2(float(j) / segs, float(i) / (n - 1)))
			uv2.append(mine + MeshKit._in(far[i] / maxf(far[n - 1], 0.001), float(j) / segs))
			tan.append_array([-cos(a) * 0.7, 0.7, -sin(a) * 0.7, 1.0])
	for i in n - 1:
		for j in segs:
			var a0: int = i * (segs + 1) + j
			var b0: int = a0 + 1
			var c0: int = a0 + segs + 1
			var d0: int = c0 + 1
			# which way a face looks depends on whether the profile climbs or drops
			var up: bool = float((profile[i + 1] as Array)[0]) > float((profile[i] as Array)[0])
			if up != inward:
				idx.append_array(PackedInt32Array([a0, b0, c0, b0, d0, c0]))
			else:
				idx.append_array(PackedInt32Array([a0, c0, b0, b0, c0, d0]))
	return MeshKit.build(verts, uvs, idx, PackedColorArray(), uv2, tan)


func stone(x: float, z: float, value: int = 1, lift: float = 0.0, tag: String = "ground") -> void:
	var key: String = "hv_%d_%d" % [roundi(x * 10.0), roundi(z * 10.0)]
	var at: Vector3 = v.ground(x, z) + Vector3(0, lift, 0)
	stones.append([key, value, at, tag])
	kept_stone(v, key, value, at)


static func hut_centre(i: int) -> Vector2:
	return Vector2(float((Village.HUTS[i] as Array)[0]), float((Village.HUTS[i] as Array)[1]))


## Where she stands when she comes out of hut i: [point on the ground (xz), yaw].
static func doorstep(i: int) -> Array:
	var h: Array = Village.HUTS[i]
	var yaw: float = h[2]
	return [hut_centre(i) + Vector2(sin(yaw), cos(yaw)) * (4.4 * float(h[3])), yaw]


## Where Ember arrives when she comes back from a house, from the barrow, or up the well rope.
func spawn(prev: String) -> Array:
	for i: int in HOUSES:
		if HOUSES[i] == prev:
			var d: Array = doorstep(i)
			# (a few steps out, clear of the porch, so that there is room behind her to look from)
			var p: Vector2 = (d[0] as Vector2) + Vector2(sin(float(d[1])), cos(float(d[1]))) * OUT_OF_DOORS
			return [v.ground(p.x, p.y) + Vector3(0, 0.3, 0), float(d[1])]
	if prev == "barrow":
		if Village.arrival == "barrow_door":
			Village.arrival = ""
			return mouth.expect()
		var away: Vector2 = (Vector2(0, 2) - WELL).normalized()
		var w: Vector2 = WELL + away * 3.4
		return [v.ground(w.x, w.y) + Vector3(0, 0.3, 0), atan2(away.x, away.y)]
	return []


## False where scattered trees, rocks and bushes must keep off something built here (or off the children).
static func clear(x: float, z: float) -> bool:
	if _zones.is_empty():
		for st: Array in STACKS:
			var i: int = st[0]
			_zones.append([hut_centre(i) + Vector2(sin(float(st[1])), cos(float(st[1]))) * (3.75 * float((Village.HUTS[i] as Array)[3]) + 1.2), 3.2])
		var u: Vector2 = (hut_centre(4) - hut_centre(0)).normalized()
		for k in 8:
			_zones.append([hut_centre(0).lerp(hut_centre(4), k / 7.0), 6.0])      # nothing overhangs the perch run
		_zones.append([Village.ROOST, 7.2])
		for a: float in [-6.0, -3.0, 0.0, 3.0, 6.0]:
			_zones.append([BarrowMouth.from(a, 0.0), 5.6])                              # the barrow, and the look of it from below
		_zones.append([Village.SHRINE, 6.0])
		for q: Vector3 in Village.shrine_steps():
			_zones.append([Vector2(q.x, q.z), 2.0])
		_zones.append([Vector2(0, GATE_Z), 11.0])
		_zones.append([PLAY, 5.2])
		_zones.append([WELL, 3.1])
		_zones.append([Vector2(1.5, 19.0), 5.0])                                    # the view down to the two far houses
		for i2 in Village.HUTS.size():
			_zones.append([hut_centre(i2), 6.6])                                    # nor does anything stand in front of a house
			for t: float in [0.2, 0.36, 0.52]:
				_zones.append([hut_centre(i2).lerp(Vector2(0, 2), t), 3.8])
	for zn: Array in _zones:
		if Vector2(x, z).distance_to(zn[0]) < float(zn[1]):
			return false
	return true


## False on the pond, in the well and under the huts and the Roost's trunk: where a fallen leaf could not lie.
static func clear_of_built(x: float, z: float) -> bool:
	var p := Vector2(x, z)
	if p.distance_to(Village.POND) < 7.4 or p.distance_to(WELL) < 3.0 or p.distance_to(Village.ROOST) < 2.7:
		return false
	for i in Village.HUTS.size():
		if p.distance_to(hut_centre(i)) < 3.1 * float((Village.HUTS[i] as Array)[3]):
			return false
	return true


func armed() -> bool:
	return GameState.has_item("emberblade") and GameState.has_item("wingshield")


func _perch(x: float, z: float, top: float, r: float = 0.6) -> void:
	var b := v.solid(v.ground(x, z))
	v.part(b, MeshKit.column([[-0.4, 0.16, 0.16], [top - 0.2, 0.11, 0.11]], 8), WorldProps.mat("wood"))
	v.part(b, MeshKit.column([[top - 0.34, 0.14, 0.14], [top - 0.14, r, r], [top, r * 0.97, r * 0.97]], 12), WorldProps.mat("pale_wood"))
	v.part(b, MeshKit.ring(r * 0.9, r * 0.9, Vector2(0.05, 0.07), 16), WorldProps.mat("nest"), Vector3(0, top - 0.02, 0))
	WorldProps.cyl(b, 0.14, top - 0.1)
	WorldProps.cyl(b, r, 0.16, Vector3(0, top - 0.16, 0))


# ---------------------------------------------------------------- the huts

func _huts() -> void:
	for i in Village.HUTS.size():
		var h: Array = Village.HUTS[i]
		var c: Vector2 = hut_centre(i)
		var yaw: float = h[2]
		var s: float = h[3]
		var base: Vector3 = v.ground(c.x, c.y) - Vector3(0, 0.15, 0)
		# the roof: something she can run up, with eaves that are really there (VillageHomes draws it from the same shape)
		var roof := v.solid(base)
		roof.rotation.y = yaw
		for pts: PackedVector3Array in VillageHomes.hulls(i):
			for k in pts.size():
				pts[k] *= s
			var cs := CollisionShape3D.new()
			var hull := ConvexPolygonShape3D.new()
			hull.points = pts
			cs.shape = hull
			roof.add_child(cs)
		if VillageHomes.CHIMNEYS.has(i):
			var ch: Array = VillageHomes.CHIMNEYS[i]
			WorldProps.collider(roof, (ch[1] as Vector3) * s, (ch[0] as Vector3) * s)
		var out := Vector3(sin(yaw), 0, cos(yaw))
		var door: Vector3 = base + out * 3.3 * s + Vector3(0, 1.15, 0)
		if HOUSES.has(i):
			var id: String = HOUSES[i]
			var it := Interactable.new(DOOR_PROMPT[id], 2.0, func() -> void:
				Sfx.play("stone", -12.0, 1.8)
				get_tree().call_group("main", "goto", id))
			it.position = door
			v.add_child(it)
		else:
			_shut_up(base, yaw, s, door)
	# the smith's sign: a shield over the door
	var sm: Array = Village.HUTS[3]
	var holder := Node3D.new()
	holder.position = v.ground(float(sm[0]), float(sm[1])) - Vector3(0, 0.15, 0)
	holder.rotation.y = float(sm[2])
	v.add_child(holder)
	var emblem := Node3D.new()
	emblem.position = Vector3(0, 3.26, 4.16)
	emblem.rotation.x = -0.25
	emblem.scale = Vector3.ONE * 1.5
	holder.add_child(emblem)
	var em := EmberModel.new()
	em.build_shield(emblem)
	em.free()                      # (a whole girl was left lying about, out of the tree, at every arrival)
	var step: Array = doorstep(3)
	var sp: Vector2 = (step[0] as Vector2) + Vector2(cos(float(step[1])), -sin(float(step[1]))) * 2.0
	v.signpost(sp.x, sp.y, float(step[1]), "ORRA - SMITH\n\nShields, repairs and hot forge-tea.")
	# crates to climb: Ember's roof (the perch run starts there), Maren's, the smithy's
	for st: Array in STACKS:
		_stack(int(st[0]), float(st[1]))


## A house nobody is in: shutters over the windows, a bar across the door, and by day a note on it.
func _shut_up(base: Vector3, yaw: float, s: float, door: Vector3) -> void:
	var holder := Node3D.new()
	holder.position = base
	holder.rotation.y = yaw
	holder.scale = Vector3.ONE * s
	v.add_child(holder)
	var wood: ShaderMaterial = WorldProps.mat("dark_wood")
	for a: float in [1.15, -1.15, 2.6]:
		var p := Vector3(sin(a) * 2.99, 1.62, cos(a) * 2.99)
		for half: float in [-1.0, 1.0]:
			WorldProps.part(holder, MeshKit.round_box(Vector3(0.44, 0.94, 0.07), 0.02, 0.01, 3), wood, p + Vector3(cos(a), 0, -sin(a)) * half * 0.23, Vector3.ONE, Vector3(0, a, 0))
		WorldProps.part(holder, MeshKit.round_box(Vector3(0.98, 0.08, 0.1), 0.02), WorldProps.mat("iron"), p + Vector3(sin(a), 0, cos(a)) * 0.03, Vector3.ONE, Vector3(0, a, 0))
	WorldProps.part(holder, MeshKit.round_box(Vector3(1.5, 0.2, 0.14), 0.04, 0.01, 5), WorldProps.mat("wood"), Vector3(0, 1.18, 3.08), Vector3.ONE, Vector3(0, 0, 0.06))
	for sx: float in [-0.72, 0.72]:
		WorldProps.part(holder, MeshKit.round_box(Vector3(0.12, 0.34, 0.16), 0.02), WorldProps.mat("iron"), Vector3(sx, 1.18, 3.06))
	WorldProps.part(holder, MeshKit.round_box(Vector3(0.2, 0.26, 0.12), 0.03), WorldProps.mat("iron"), Vector3(0.1, 0.99, 3.17))
	WorldProps.part(holder, MeshKit.round_box(Vector3(0.42, 0.3, 0.03), 0.01), Mats.toon(Color(0.20, 0.22, 0.26), {"outline": 0.008}), Vector3(-0.2, 1.68, 3.05), Vector3.ONE, Vector3(0, 0, -0.08))
	var it := Interactable.new("Knock" if GameState.is_night() else "Read the note", 2.0)
	_shut_door = it
	GameState.night_changed.connect(_on_night)
	it.action = func() -> void:
		if GameState.is_night():
			Sfx.play("hit", -10.0, 0.6)
			GameState.show_message("After a while you hear Ysolde's voice through the door.\n\n\"Ember, it's the middle of the night. Please go to bed.\"")
		else:
			GameState.show_message("We are out with the birds. Back this evening.\n\n- Dalla and Ysolde")
	it.position = door
	v.add_child(it)


func _on_night(night: bool) -> void:
	_shut_door.prompt = "Knock" if night else "Read the note"


## Three piles of crates against the eaves, one, two and three high: the way up onto a roof, a knee-high hop at a time.
func _stack(i: int, angle: float) -> void:
	var c: float = crate_size(i)
	var tops: Array[Vector3] = crate_tops(i, angle)
	for n in 3:
		var g := Vector3(tops[n].x, v.height_at(tops[n].x, tops[n].z), tops[n].z)
		var b := WorldProps.body(v, g, angle + [-0.3, 0.15, 0.05][n])
		for k in n + 1:
			var wide: float = [1.0, 0.95, 0.92][k]
			WorldProps.box(b, Vector3(wide, c, wide), Vector3(0.02 * k, c * (k + 0.5), 0), WorldProps.mat("pale_wood" if (k + n) % 2 == 0 else "wood"), Vector3(0, [0.0, 0.25, -0.12][k], 0))


## A third of the way up to the eaves of hut i, less a hand.
static func crate_size(i: int) -> float:
	return (VillageHomes.EAVE * float((Village.HUTS[i] as Array)[3]) - 0.20) / 3.0


## The middle of the top of each pile, the lowest first.
func crate_tops(i: int, angle: float) -> Array[Vector3]:
	var dir := Vector2(sin(angle), cos(angle))
	var side := Vector2(dir.y, -dir.x)
	var rim: float = 3.75 * float((Village.HUTS[i] as Array)[3])
	var out: Array[Vector3] = []
	for n in 3:
		var p: Vector2 = hut_centre(i) + dir * (rim + [1.72, 1.66, 0.58][n]) + side * [1.10, 0.0, 0.0][n]
		out.append(Vector3(p.x, v.height_at(p.x, p.y) + crate_size(i) * (n + 1), p.y))
	return out


# ---------------------------------------------------------------- the well

func _well() -> void:
	var g: Vector3 = v.ground(WELL.x, WELL.y)
	_well_y = g.y
	var stone_m := Mats.toon(Color(0.62, 0.57, 0.52), {"outline": 0.015, "tile_size": 0.5, "grain": 0.25, "grain_scale": 2.5, "moss_amount": 0.8})
	var timber: ShaderMaterial = WorldProps.mat("wood")
	var well := v.solid(g)
	well.name = "Well"
	# the paved surround: it closes the gap left in the ground round the shaft
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	var rings: Array = [[WELL_R, 0.08], [1.4, 0.08], [2.3, 0.08], [2.9, -0.3]]
	for i in rings.size():
		for j in 25:
			var a: float = TAU * j / 24.0
			verts.append(Vector3(cos(a) * float(rings[i][0]), float(rings[i][1]), sin(a) * float(rings[i][0])))
			uvs.append(Vector2(j / 24.0, i / 3.0))
	for i in rings.size() - 1:
		for j in 24:
			var a0: int = i * 25 + j
			idx.append_array(PackedInt32Array([a0, a0 + 25, a0 + 1, a0 + 1, a0 + 25, a0 + 26]))
	var paving: ArrayMesh = MeshKit.build(verts, uvs, idx)
	v.part(well, paving, stone_m)
	var pcs := CollisionShape3D.new()
	pcs.shape = MeshKit.trimesh(paving)
	(pcs.shape as ConcavePolygonShape3D).backface_collision = true
	well.add_child(pcs)
	# the wall: its outside, the flat rim on top, and the shaft going down into the dark
	v.part(well, MeshKit.column([[0.0, 1.24, 1.24], [0.72, 1.18, 1.18], [0.86, 1.27, 1.27]], 18, false, false), stone_m)
	v.part(well, MeshKit.ring(1.045, 1.045, Vector2(0.06, 0.225), 24), stone_m, Vector3(0, 0.84, 0))
	var dark := Mats.toon(Color(0.42, 0.39, 0.37), {"color2": Color(0.0, 0.0, 0.0), "gradient": 1.0, "grad_pow": 0.45, "outline": 0.0, "rim": 0.0, "tile_size": 0.5})
	v.part(well, shell([[0.88, WELL_R], [-9.0, WELL_R]], 18), dark).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var black := StandardMaterial3D.new()
	black.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	black.albedo_color = Color(0, 0, 0)
	v.part(well, MeshKit.column([[-9.05, 0.9, 0.9], [-9.0, 0.9, 0.9]], 18), black)
	for k in 12:
		var a: float = TAU * k / 12.0
		WorldProps.collider(well, Vector3(0.58, 10.0, 0.45), Vector3(sin(a) * 1.045, -4.14, cos(a) * 1.045), Vector3(0, a, 0))
	# posts, windlass and a little roof, high enough to climb in under
	for sx: float in [-1.05, 1.05]:
		v.part(well, MeshKit.column([[0.8, 0.08, 0.08], [3.3, 0.065, 0.065]], 6), timber, Vector3(sx, 0, 0))
		WorldProps.cyl(well, 0.09, 2.5, Vector3(sx, 0.86, 0))
	v.part(well, MeshKit.tube(PackedVector3Array([Vector3(-1.3, 2.7, 0), Vector3(1.45, 2.7, 0)]), [0.07, 0.07], 8), timber)
	v.part(well, MeshKit.tube(PackedVector3Array([Vector3(1.45, 2.7, 0), Vector3(1.45, 2.4, 0.0), Vector3(1.7, 2.4, 0)]), [0.03, 0.03, 0.03], 6), WorldProps.mat("iron"))
	v.part(well, MeshKit.ring(0.11, 0.11, Vector2(0.14, 0.03), 12), WorldProps.mat("rope"), Vector3(0.2, 2.7, 0), Vector3.ONE, Vector3(0, 0, PI / 2.0))
	v.part(well, MeshKit.tube(PackedVector3Array([Vector3(0.2, 2.62, 0.1), Vector3(0.2, -8.5, 0.1)]), [0.022, 0.022], 5), WorldProps.mat("rope")).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	v.part(well, MeshKit.column([[3.2, 1.55, 1.2], [3.8, 0.12, 0.12]], 4), WorldProps.mat("thatch"))
	WorldProps.collider(well, Vector3(2.2, 0.5, 1.7), Vector3(0, 3.42, 0))
	# the bucket, left on the paving
	v.part(well, MeshKit.column([[0.08, 0.17, 0.17], [0.42, 0.22, 0.22]], 10), timber, Vector3(1.75, 0, 0.9))
	v.part(well, MeshKit.ring(0.2, 0.2, Vector2(0.02, 0.012), 12), WorldProps.mat("iron"), Vector3(1.75, 0.3, 0.9))
	WorldProps.cyl(well, 0.22, 0.42, Vector3(1.75, 0.08, 0.9))
	var look: Vector2 = (Vector2(0, 2) - WELL).normalized()
	WorldProps.plaque(well, Vector3(look.x * 1.5, 1.0, look.y * 1.5), "Look down the well", func() -> String:
		if GameState.has_item("emberblade"):
			return "It's dark, and a long way down. The rope is still hanging where you left it."
		return "It's dark, and a long way down. There is no water at the bottom, but you can feel cool air coming up.\n\nThe rope looks strong enough to hold you.", 2.0)


# ---------------------------------------------------------------- the pond

func _pond() -> void:
	var c: Vector2 = Village.POND
	var wood: ShaderMaterial = WorldProps.mat("dark_wood")
	# the old jetty: three posts still stand, each a little taller than the last
	for t: Array in [[Vector2(0.8, 5.0), 0.3], [Vector2(-0.6, 2.9), 0.55], [Vector2(1.5, 1.0), 0.8]]:
		var p: Vector2 = c + (t[0] as Vector2)
		var top: float = WATER_Y + float(t[1])
		var b := v.solid(Vector3(p.x, 0, p.y))
		v.part(b, MeshKit.column([[POND_BED - 0.6, 0.52, 0.52], [top - 0.08, 0.47, 0.47], [top, 0.43, 0.43]], 10), wood)
		v.part(b, MeshKit.ring(0.48, 0.48, Vector2(0.05, 0.02), 14), WorldProps.mat("rope"), Vector3(0, top - 0.22, 0))
		WorldProps.cyl(b, 0.47, top - POND_BED + 0.6, Vector3(0, POND_BED - 0.6, 0))
	# the rock in the middle, too tall to climb out of the water onto
	var isle: Vector2 = c + Vector2(-0.4, -1.6)
	var top_y: float = WATER_Y + 1.05
	var rock := v.solid(Vector3(isle.x, 0, isle.y))
	v.part(rock, MeshKit.column([[POND_BED - 0.4, 2.0, 1.9], [WATER_Y - 0.1, 1.75, 1.6], [top_y - 0.25, 1.5, 1.42], [top_y, 1.25, 1.2]], 9), v._rock_mat)
	WorldProps.cyl(rock, 1.3, top_y - POND_BED + 0.4, Vector3(0, POND_BED - 0.4, 0))
	for k in 5:
		var a: float = k * 1.9
		v.part(rock, v._bush_meshes[k % 3], v._bush_mats[0], Vector3(sin(a) * 1.25, WATER_Y + 0.5, cos(a) * 1.2), Vector3(0.22, 0.3, 0.22))
	stone(isle.x, isle.y, 20, top_y - v.height_at(isle.x, isle.y), "course_pond")
	stone(c.x + 2.9, c.y + 2.6, 5, 0.0, "pond")
	# true phoenixes paddle: a floor only they can feel, just under the surface
	var float_body := StaticBody3D.new()
	float_body.collision_layer = BIRD_LAYER
	float_body.collision_mask = 0
	float_body.position = Vector3(c.x, WATER_Y - 0.3, c.y)
	v.add_child(float_body)
	WorldProps.cyl(float_body, 7.3, 0.2)
	# rings on the water where she wades
	var ring_mesh: ArrayMesh = MeshKit.ring(1.0, 1.0, Vector2(0.01, 0.06), 28)
	for k in 6:
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color = Color(0.9, 0.97, 1.0, 0.0)
		var mi := MeshInstance3D.new()
		mi.mesh = ring_mesh
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visible = false
		add_child(mi)
		_rings.append(mi)
		_ring_age.append(9.0)


func _on_child(n: Node) -> void:
	if n is TruePhoenix:
		n.ready.connect(func() -> void: (n as TruePhoenix).collision_mask |= BIRD_LAYER, CONNECT_ONE_SHOT)


## How deep the pond, or the river, is over her feet (0 on dry land).
func wading_depth(p: Vector3) -> float:
	return maxf(0.0, v.water_level(p) - p.y)


# ---------------------------------------------------------------- the Roost climb and the perch run

func _roost_climb() -> void:
	var base: Vector3 = v.ground(Village.ROOST.x, Village.ROOST.y)
	var fungus := Mats.toon(Color(0.95, 0.60, 0.25), {"color2": Color(1.0, 0.92, 0.72), "gradient": 1.0, "outline": 0.02, "grain": 0.3, "grain_scale": 4.0})
	var body := v.solid(base)
	var top := Vector3.ZERO
	for k in 6:
		var a: float = -1.6 - k * 0.85
		var hgt: float = 0.85 * (k + 1)
		var r: float = 0.85 if k < 5 else 1.25
		var at := Vector3(sin(a) * 3.3, hgt, cos(a) * 3.3)
		v.part(body, MeshKit.column([[-0.32, r * 0.4, r * 0.4], [-0.1, r, r], [0.0, r * 0.95, r * 0.95]], 12), fungus, at)
		v.part(body, MeshKit.tube(PackedVector3Array([Vector3(sin(a) * 1.0, hgt - 0.7, cos(a) * 1.0), at + Vector3(0, -0.26, 0)]), [0.5, 0.32], 8), v._trunk_mat)
		WorldProps.cyl(body, r, 0.26, at - Vector3(0, 0.26, 0))
		top = at
	stone(Village.ROOST.x + top.x, Village.ROOST.y + top.z, 20, top.y, "course_roost")
	WorldProps.plaque(body, top + Vector3(-sin(-5.85) * 0.9, 0.9, -cos(-5.85) * 0.9), "Look at the bark", "There are lines cut into the bark, one above the other. People here have measured their children against the tree for a very long time.", 1.8)
	# an old bird-table out from the fourth shelf
	var side: float = -1.6 - 3.0 * 0.85
	var px: float = Village.ROOST.x + sin(side) * 5.9
	var pz: float = Village.ROOST.y + cos(side) * 5.9
	_perch(px, pz, 3.75)
	stone(px, pz, 5, 3.75, "roost")


func _perch_run() -> void:
	var c0: Vector2 = hut_centre(0)
	var c4: Vector2 = hut_centre(4)
	var u: Vector2 = (c4 - c0).normalized()
	var n := Vector2(-u.y, u.x)
	# a springboard out over Ember's eaves: thatch is too steep to take a run-up on
	var yaw: float = atan2(u.x, u.y)
	var board := WorldProps.body(v, v.ground(c0.x, c0.y) + Vector3(0, BOARD_TOP, 0), yaw)
	WorldProps.box(board, Vector3(1.25, 0.12, 1.7), Vector3(0, -0.06, BOARD_END - 0.85), WorldProps.mat("pale_wood"))
	for sx: float in [-0.5, 0.5]:
		WorldProps.part(board, MeshKit.tube(PackedVector3Array([Vector3(sx, -0.1, BOARD_END - 0.25), Vector3(sx, -1.0, 3.10)]), [0.05, 0.05], 6), WorldProps.mat("wood"))
		WorldProps.box(board, Vector3(0.1, 0.1, 1.7), Vector3(sx, -0.16, BOARD_END - 0.85), WorldProps.mat("wood"), Vector3.ZERO, false)
	var k := 0
	for e: Array in PERCHES:
		var p: Vector2 = c0 + u * float(e[0]) + n * float(e[1])
		_perch(p.x, p.y, float(e[2]), 0.58)
		if k == 1:
			stone(p.x, p.y, 1, float(e[2]), "course_roofs")
		k += 1
	# the roofs themselves
	for r: Array in [[0, 5, "roofs"], [1, 5, "roofs"], [3, 5, "roofs"], [4, 20, "course_roofs"]]:
		var i: int = r[0]
		var s: float = float((Village.HUTS[i] as Array)[3])
		var c: Vector2 = hut_centre(i)
		stone(c.x, c.y, int(r[1]), VillageHomes.crown(i) * s - 0.15 - (0.0 if i in VillageHomes.FLAT_TOP else 0.25), str(r[2]))


# ---------------------------------------------------------------- the hill shrine and the door under it

func _shrine() -> void:
	var top: Vector3 = v.ground(Village.SHRINE.x, Village.SHRINE.y)
	var stone_m := Mats.toon(Color(0.66, 0.60, 0.55), {"outline": 0.02, "tile_size": 0.9, "grain": 0.25, "grain_scale": 1.8, "moss_amount": 1.0, "shade_soft": 0.06})
	var face: float = atan2(-Village.SHRINE.x, -Village.SHRINE.y)
	var plinth := v.solid(top + Vector3(0, 0.25, 0))
	plinth.rotation.y = face
	v.block(plinth, Vector3(1.9, 0.5, 0.9), Vector3(0, 0.25, 0), stone_m)
	v.block(plinth, Vector3(1.5, 0.45, 0.6), Vector3(0, 0.72, 0), stone_m)
	v.part(plinth, MeshKit.round_box(Vector3(1.15, 0.03, 0.09), 0.01), Mats.toon(Color(0.05, 0.04, 0.05), {"outline": 0.0}), Vector3(0, 0.95, 0))
	v.part(plinth, MeshKit.ring(0.16, 0.16, Vector2(0.03, 0.03), 16), v._gold, Vector3(0, 0.72, 0.31), Vector3.ONE, Vector3(PI / 2.0, 0, 0))
	WorldProps.plaque(plinth, Vector3(0, 0.9, 0.9), "Read the stone", func() -> String:
		if GameState.has_item("emberblade"):
			return "This is the slot where the sword used to be kept. Your blade fits it perfectly."
		GameState.flags["barrow_hint"] = true
		return "The stone has a slot in it, as long as a sword. It is empty, and moss has grown inside.\n\nThe letters underneath say:\n\nTHE BLADE WAS NOT LEFT ON THE HILL, BUT UNDER IT.\nWHOEVER WANTS IT MUST FIRST GO DOWN\nWHERE THE VILLAGE DRINKS.", 2.4)
	# the barrow's mouth, in the hill's flank below the steps: a way out, and only out
	mouth = BarrowMouth.new(v)
	v.add_child(mouth)


# ---------------------------------------------------------------- the north gate

func _gate() -> void:
	gate = TrailGate.new(gate_open())
	gate.position = v.ground(0.0, GATE_Z)
	v.add_child(gate)
	for sx: float in [-1.0, 1.0]:
		TrailGate.palisade(v, Vector3(sx * 4.0, 0, GATE_Z), Vector3(sx * 9.5, 0, GATE_Z - 1.5), Callable(v, "height_at"))
	v.signpost(4.3, GATE_Z + 6.5, 0.3, "NORTH, through the gate: Northvale and the Sanctum.\nSOUTH: Hearthvale.")
	v.lantern(-4.3, GATE_Z + 7.5)
	brandt = v.villager(2.2, GATE_Z + 2.6, 0.0, {"robe": Color(0.30, 0.36, 0.52), "hair": Color(0.25, 0.16, 0.10), "hat": "straw"}, [_brandt_talk])
	brandt.name = "Brandt"
	_gate_try = Interactable.new("Try the gate", 2.2, func() -> void: GameState.show_message(_gate_says()))
	_gate_try.position = Vector3(-0.9, 1.3, 0.7)
	_gate_try.enabled = not gate_open()
	gate.add_child(_gate_try)


## Once Brandt has opened it, it stays open. (Whoever has been through it in an older save has had it opened.)
func gate_open() -> bool:
	return GameState.flag("gate_opened") or (armed() and (GameState.flag("seen_northvale") or GameState.has_item("phoenix_plume")))


## Talking to him. Once she has a blade and a shield he says so, and when she has heard him out he opens the gate.
func _brandt_talk() -> String:
	var said: String = brandt_says()
	if armed() and not gate.is_open and not _opening:
		var e: EmberPlayer = get_tree().get_first_node_in_group("player") as EmberPlayer
		if e != null:
			_opening = true
			_open_the_gate.call_deferred(e)
	return said


## The gate itself, tried by hand (or pushed against): shut is shut. What he says about it, until she has what he asked
## for; after that he is the one to talk to.
func _gate_says() -> String:
	return "It won't open." if armed() and not gate.is_open else brandt_says()


## She has come back with a blade and a shield, and told him so. He lifts the bar off, and the leaves swing back.
func _open_the_gate(e: EmberPlayer) -> void:
	if e.is_mounted() or e.dying:
		_opening = false
		return
	_opening = true
	while GameState.message_text != "":
		await get_tree().process_frame
		if not is_inside_tree():
			return
	e.frozen = true
	e.velocity = Vector3.ZERO
	GameState.set_prompt("")
	var main: Node = get_tree().get_first_node_in_group("main")
	var rig: FollowCamera = main.get("rig") if main != null else null
	var g: Vector3 = gate.global_position
	# she stands back out of his way
	var mark: Vector3 = v.ground(-1.7, GATE_Z + 6.2) + Vector3(0, 0.05, 0)
	if e.global_position.distance_to(g) < 7.5 or absf(e.global_position.x) > 3.0:
		e.global_position = mark
	e.rotation.y = atan2(g.x - e.global_position.x, g.z - e.global_position.z)
	var cam := Camera3D.new()
	cam.fov = 50.0
	add_child(cam)
	var from: Vector3 = v.ground(-3.0, GATE_Z + 10.5) + Vector3(0, 2.3, 0)
	cam.look_at_from_position(from, g + Vector3(0.5, 1.75, 0), Vector3.UP)
	cam.make_current()
	create_tween().tween_property(cam, "position", cam.position + Vector3(0.9, -0.25, -1.9), 7.0).set_trans(Tween.TRANS_SINE)
	# he walks to the middle of it...
	var home := Vector2(brandt.position.x, brandt.position.z)
	var was: Array = brandt.routine
	var yaw: float = brandt.rotation.y
	brandt.routine = [[0.0, Vector2(0.4, GATE_Z + 1.15)]]
	brandt._wander_to = Vector2(0.4, GATE_Z + 1.15)
	await _wait(2.2)
	brandt._rest_yaw = PI
	brandt.minds = false
	await _wait(0.5)
	# ...the bar goes up and aside...
	gate.unbar()
	await _wait(1.5)
	brandt.minds = true
	brandt.routine = [[0.0, home]]
	await _wait(1.0)
	# ...and the road is open
	gate.set_open(true)
	Sfx.play("quest", -9.0)
	GameState.flags["gate_opened"] = true
	_gate_try.enabled = false
	await _wait(2.3)
	brandt.routine = was
	brandt._rest_yaw = yaw
	cam.queue_free()
	if rig != null:
		rig.yaw = PI + e.rotation.y
		rig.settle()
		rig.camera.make_current()
	e.frozen = false
	_opening = false
	GameState.save_game()


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, false).timeout


## He has never been outside himself: he knows that it is dangerous, not what is there. Nobody speaks of a blade and a shield
## before he has (flag "told_arms"), and he does not know where to get either.
func brandt_says() -> String:
	if gate_open():
		return "Watchman Brandt: \"The gate's open. Please be careful out there.\""
	if armed():
		return "Watchman Brandt: \"A blade and a shield! All right, I'll open the gate for you. Please be careful out there.\""
	if not GameState.flag("told_arms"):
		GameState.flags["told_arms"] = true
		if not GameState.has_item("emberblade") and not GameState.has_item("wingshield"):
			GameState.show_message.call_deferred("Flick: \"It looks like we might need a blade and a shield.\"")
	GameState.set_objective(GameState.arms_goal())
	if GameState.has_item("emberblade"):
		return "Watchman Brandt: \"That's a fine blade, but it's dangerous out there. I can't let you out without a shield.\""
	if GameState.has_item("wingshield"):
		return "Watchman Brandt: \"That's a good shield, but it's dangerous out there. I can't let you out without a blade.\""
	return "Watchman Brandt: \"I can't let you out, Ember. It's dangerous out there. You'd need a blade and a shield.\""


# ---------------------------------------------------------------- sunstones

func _sunstones() -> void:
	# lying about in plain sight
	for p: Vector2 in [Vector2(4, 4), Vector2(-5, -2), Vector2(9, 15), Vector2(-2.5, 14.5), Vector2(22, -4), Vector2(12, -24), Vector2(-12, -30), Vector2(-1.5, -24), Vector2(1.5, -40), Vector2(31, 23.5), Vector2(28, -10.5), Vector2(-25.4, 0.2), Vector2(-32, 6), Vector2(36, 1)]:
		stone(p.x, p.y, 1)
	# tucked behind the huts (not the two beside Dalla's pen: loose birds get shooed across that ground)
	stone(5.5, 30.5, 1, 0.0, "behind")
	stone(-22.5, -9.0, 1, 0.0, "behind")
	for i: int in [1, 2, 3, 5]:
		var yaw: float = float((Village.HUTS[i] as Array)[2])
		var q: Vector2 = hut_centre(i) - Vector2(sin(yaw), cos(yaw)) * (3.0 * float((Village.HUTS[i] as Array)[3]) + 1.3)
		stone(q.x, q.y, 1, 0.0, "behind")
	# worth a walk: the hilltop, the far foot of the hill, the last sound plank of the bridge
	stone(Village.SHRINE.x - 1.3, Village.SHRINE.y - 1.7, 5, 0.3, "hill")
	stone(-37.0, -27.5, 5, 0.0, "hill")
	stone(44.4, 0.0, 5, v.height_at(43.0, 0.0) + 0.25 - v.height_at(44.4, 0.0), "bridge")
	# over the gorge: for later, when she has wings
	stone(60.0, -5.0, 1, 0.0, "far")


# ---------------------------------------------------------------- every frame

func _physics_process(delta: float) -> void:
	var e: CharacterBody3D = get_tree().get_first_node_in_group("player")
	if e == null or e.get("frozen"):
		return
	var p: Vector3 = e.global_position
	# down the well
	if p.y < _well_y - 5.0 and Vector2(p.x - WELL.x, p.z - WELL.y).length() < 1.3:
		Barrow.arrival = "well"
		get_tree().call_group("main", "goto", "barrow")
		return
	# wading: the deeper she is, the slower she goes, and she leaves rings behind her
	var depth: float = wading_depth(p)
	var speed: float = Vector2(e.velocity.x, e.velocity.z).length()
	if depth > 0.2 and e.is_on_floor():
		var drag: float = clampf((depth - 0.2) / 0.8, 0.0, 1.0) * 0.5
		e.global_position -= Vector3(e.velocity.x, 0, e.velocity.z) * delta * drag
	for i in _rings.size():
		if _ring_age[i] < 1.4:
			_ring_age[i] += delta
			var t: float = _ring_age[i] / 1.4
			_rings[i].scale = Vector3.ONE * lerpf(0.35, 1.9, t)
			(_rings[i].material_override as StandardMaterial3D).albedo_color.a = 0.65 * (1.0 - t)
			_rings[i].visible = t < 1.0
	_ring_next -= delta
	if depth > 0.08 and not e.swimming and _ring_next <= 0.0:
		_ring_next = 0.28 if speed > 0.5 else 1.1
		var k: int = ripples % _rings.size()
		ripples += 1
		_ring_age[k] = 0.0
		_rings[k].global_position = Vector3(p.x, v.water_level(p) + 0.03, p.z)
		if speed > 0.5 and ripples % 3 == 0:
			Sfx.play("splash", -20.0, randf_range(1.3, 1.6))
	# the gate opens for a blade and a shield, and for nothing less (and only when she has told him: _brandt_talk)
	_check -= delta
	if _check <= 0.0:
		_check = 0.25
		_gate_try.enabled = not gate.is_open
	_refused = maxf(0.0, _refused - delta)
	if p.z < GATE_Z - 2.4 and absf(p.x) < 9.0:
		if gate.is_open:
			get_tree().call_group("main", "goto", "hollow")
		else:
			if _refused <= 0.0:
				_refused = 3.0
				GameState.show_message(_gate_says())
			e.global_position = v.ground(0.0, GATE_Z + 3.0) + Vector3(0, 0.3, 0)
			e.velocity = Vector3.ZERO
