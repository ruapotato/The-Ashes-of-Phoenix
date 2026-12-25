class_name VillageBuild
extends Node3D
## The parts of Hearthvale that Ember goes into, climbs on, wades through and falls down: the doors of the
## huts and their roofs, the well and its shaft, the pond, the three courses (the perch run over the roofs,
## the jetty posts in the pond, the shelf-fungus climb up the Roost), the empty plinth on the hill and the
## barrow door under it, the north gate and its watchman, and every sunstone lying about the village.
## Village adds one of these as a child named "Works".
##
## Sunstones here are picked up once: each has a flag in GameState.flags, so walking in and out of a house
## does not put them back.

const HOUSES := {0: "home", 1: "house_maren", 2: "house_pip", 3: "smithy", 5: "house_tolle"}
const DOOR_PROMPT := {"home": "Go into your house", "smithy": "Go into the smithy", "house_maren": "Go into Maren's house", "house_pip": "Go into Pip and Wren's house", "house_tolle": "Go into Old Tolle's house"}
## The well stands on a vertex of the terrain grid (size 190, 120 cells), so that the four cells round it
## can be left out of the ground mesh and the shaft is a real hole.
const WELL := Vector2(-95.0 + 58.0 * 190.0 / 120.0, -95.0 + 63.0 * 190.0 / 120.0)
const WELL_R := 0.82           # the shaft's inner radius
const WATER_Y := -0.3          # the pond's surface
const POND_BED := -1.45        # its bed in the middle: Ember wades there up to her shoulders
const GATE_Z := -64.0
const BARROW_DOOR := Vector2(-21.0, -15.0)
const SHIELD_PRICE := 50
const ROOF: Array = [[2.2, 3.75], [2.55, 3.55], [3.6, 2.4], [4.7, 1.2], [5.5, 0.35], [5.9, 0.05]]
const BIRD_LAYER := 128        # only true phoenixes collide with this: they float on the pond
const STACKS: Array = [[0, -2.0], [1, 1.9], [3, PI]]                             # [hut, bearing]: crates up to a roof
const PERCHES: Array = [[6.35, 0.9, 2.6], [8.55, -0.9, 2.85], [10.4, 0.7, 3.1]]   # [along, aside, height] from hut 0 to hut 4
const BOARD_TOP := 2.85        # the springboard on Ember's roof (above the ground), and how far out it reaches
const BOARD_END := 4.4
const PLAY := Vector2(-13.5, -1.0)                                               # where the children run about

static var _zones: Array = []

var v: Village
var gate: TrailGate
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


func _init(village: Village) -> void:
	v = village
	name = "Works"
	v.child_entered_tree.connect(_on_child)
	_huts()
	_well()
	_pond()
	_roost_climb()
	_perch_run()
	_shrine()
	_gate()
	_sunstones()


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
	for i in n:
		var e: Array = profile[i]
		for j in segs + 1:
			var a: float = TAU * j / segs
			verts.append(Vector3(cos(a) * float(e[1]), float(e[0]), sin(a) * float(e[1])))
			uvs.append(Vector2(float(j) / segs, float(i) / (n - 1)))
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
	return MeshKit.build(verts, uvs, idx)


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
			var p: Vector2 = d[0]
			return [v.ground(p.x, p.y) + Vector3(0, 0.3, 0), float(d[1])]
	if prev == "barrow":
		if Village.arrival == "barrow_door":
			var out: Vector2 = (BARROW_DOOR - Village.SHRINE).normalized()
			var q: Vector2 = BARROW_DOOR + out * 2.6
			return [v.ground(q.x, q.y) + Vector3(0, 0.3, 0), atan2(out.x, out.y)]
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
		_zones.append([BARROW_DOOR + (BARROW_DOOR - Village.SHRINE).normalized() * 1.5, 4.0])
		_zones.append([Vector2(0, GATE_Z), 11.0])
		_zones.append([PLAY, 5.2])
		_zones.append([WELL, 3.1])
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
		# the thatch: a cone she can run up, with eaves that are really there
		var roof := v.solid(base)
		var pts := PackedVector3Array()
		for ring: Array in ROOF:
			for k in 12:
				var a: float = TAU * k / 12.0
				pts.append(Vector3(sin(a) * float(ring[1]), float(ring[0]), cos(a) * float(ring[1])) * s)
		var cs := CollisionShape3D.new()
		var hull := ConvexPolygonShape3D.new()
		hull.points = pts
		cs.shape = hull
		roof.add_child(cs)
		WorldProps.collider(roof, Vector3(0.6, 1.4, 0.6) * s, Basis(Vector3.UP, yaw) * (Vector3(-1.5, 4.3, -0.8) * s), Vector3(0, yaw, 0))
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
	emblem.position = Vector3(0, 2.75, 3.1)
	emblem.rotation.x = -0.25
	emblem.scale = Vector3.ONE * 1.5
	holder.add_child(emblem)
	EmberModel.new().build_shield(emblem)
	var step: Array = doorstep(3)
	var sp: Vector2 = (step[0] as Vector2) + Vector2(cos(float(step[1])), -sin(float(step[1]))) * 2.0
	v.signpost(sp.x, sp.y, float(step[1]), "ORRA - SMITH\n\nShields. Mending. Forge-tea for what ails you.\n(Come IN. I don't sell through the window.)")
	# crates to climb: Ember's roof (the perch run starts there), Maren's, the smithy's
	for st: Array in STACKS:
		_stack(int(st[0]), float(st[1]))


## A house nobody is in: shutters over the windows, a bar across the door, and a knock that gets no answer.
func _shut_up(base: Vector3, yaw: float, s: float, door: Vector3) -> void:
	var holder := Node3D.new()
	holder.position = base
	holder.rotation.y = yaw
	holder.scale = Vector3.ONE * s
	v.add_child(holder)
	var wood: ShaderMaterial = WorldProps.mat("dark_wood")
	for a: float in [1.15, -1.15, 2.6]:
		var p := Vector3(sin(a) * 2.99, 1.45, cos(a) * 2.99)
		for half: float in [-1.0, 1.0]:
			WorldProps.part(holder, MeshKit.round_box(Vector3(0.4, 0.86, 0.07), 0.02, 0.01, 3), wood, p + Vector3(cos(a), 0, -sin(a)) * half * 0.21, Vector3.ONE, Vector3(0, a, 0))
		WorldProps.part(holder, MeshKit.round_box(Vector3(0.9, 0.08, 0.1), 0.02), WorldProps.mat("iron"), p + Vector3(sin(a), 0, cos(a)) * 0.03, Vector3.ONE, Vector3(0, a, 0))
	WorldProps.part(holder, MeshKit.round_box(Vector3(1.5, 0.2, 0.14), 0.04, 0.01, 5), WorldProps.mat("wood"), Vector3(0, 1.05, 3.08), Vector3.ONE, Vector3(0, 0, 0.06))
	for sx: float in [-0.72, 0.72]:
		WorldProps.part(holder, MeshKit.round_box(Vector3(0.12, 0.34, 0.16), 0.02), WorldProps.mat("iron"), Vector3(sx, 1.05, 3.06))
	WorldProps.part(holder, MeshKit.round_box(Vector3(0.2, 0.26, 0.12), 0.03), WorldProps.mat("iron"), Vector3(0.1, 0.86, 3.17))
	WorldProps.part(holder, MeshKit.round_box(Vector3(0.42, 0.3, 0.03), 0.01), Mats.toon(Color(0.20, 0.22, 0.26), {"outline": 0.008}), Vector3(-0.2, 1.55, 3.05), Vector3.ONE, Vector3(0, 0, -0.08))
	var it := Interactable.new("Knock", 2.0, func() -> void:
		Sfx.play("hit", -10.0, 0.6)
		if GameState.is_night():
			GameState.show_message("A long pause. Then Ysolde's voice, through the door:\n\n\"It is the MIDDLE of the NIGHT, Ember. Go to bed.\"")
		else:
			GameState.show_message("Nobody home. The door is barred and the shutters are closed.\n\nA slate hangs on a nail: \"OUT WITH THE BIRDS. Back at dusk. - Dalla & Ysolde\""))
	it.position = door
	v.add_child(it)


## Two crates and a third on top, hard against the eaves: the way up onto a roof.
func _stack(i: int, angle: float) -> void:
	var s: float = float((Village.HUTS[i] as Array)[3])
	var c: Vector2 = hut_centre(i)
	var dir := Vector2(sin(angle), cos(angle))
	var pb: Vector2 = c + dir * (3.75 * s + 0.62)
	var pa: Vector2 = c + dir * (3.75 * s + 1.8)
	var b := WorldProps.body(v, v.ground(pb.x, pb.y), angle + 0.15)
	WorldProps.box(b, Vector3(1.05, 1.0, 1.05), Vector3(0, 0.5, 0), WorldProps.mat("pale_wood"))
	WorldProps.box(b, Vector3(0.95, 0.9, 0.95), Vector3(0, 1.45, 0), WorldProps.mat("wood"), Vector3(0, 0.25, 0))
	var a := WorldProps.body(v, v.ground(pa.x, pa.y), angle - 0.3)
	WorldProps.box(a, Vector3(0.95, 0.95, 0.95), Vector3(0, 0.475, 0), WorldProps.mat("wood"))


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
	pcs.shape = paving.create_trimesh_shape()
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
			return "Dark, and a long way down. The rope still hangs where you left it."
		return "Dark, and a long way down - but not wet. There is no glint of water at the bottom, only a draught coming UP, cool and dry, as if from a larger room.\n\nThe rope looks sound.\n---\nFlick: \"You could climb onto the rim and just... hop in. I'm not saying do it. I'm saying I'd hold on.\"", 2.0)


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


## How deep the pond is over her feet (0 on dry land).
func wading_depth(p: Vector3) -> float:
	if Vector2(p.x - Village.POND.x, p.z - Village.POND.y).length() > 7.3:
		return 0.0
	return maxf(0.0, WATER_Y - p.y)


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
	WorldProps.plaque(body, top + Vector3(-sin(-5.85) * 0.9, 0.9, -cos(-5.85) * 0.9), "Look at the bark", "Cut into the bark at about the height of a child's hand, very old, half grown over:\n\nE WAS HERE\n\nand under it, in the same hand, much later and much deeper:\n\nE WAS HERE AGAIN\n---\nFlick: \"...Lots of names start with E. Loads. Don't look at me like that.\"", 1.8)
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
		WorldProps.part(board, MeshKit.tube(PackedVector3Array([Vector3(sx, -0.1, BOARD_END - 0.25), Vector3(sx, -1.0, 3.05)]), [0.05, 0.05], 6), WorldProps.mat("wood"))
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
		stone(c.x, c.y, int(r[1]), 5.9 * s - 0.15 - 0.25, str(r[2]))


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
	WorldProps.plaque(plinth, Vector3(0, 0.9, 0.9), "Read the plinth", func() -> String:
		if GameState.has_item("emberblade"):
			return "The slot in the plinth, the length of a sword. The blade it was cut for hangs at your side.\n\nIt fits. You checked."
		GameState.flags["barrow_hint"] = true
		GameState.set_objective("Find the way under the hill shrine: \"where the village drinks\"")
		return "A stone plinth, cut with a slot the length of a sword. The slot is empty, and by the moss in it, it has been for a very long time.\n\nUnder it, worn letters:\n\nTHE BLADE WAS NOT LEFT ON THE HILL, BUT UNDER IT.\nWHO WOULD TAKE IT UP MUST FIRST GO DOWN\nWHERE THE VILLAGE DRINKS.\n---\nFlick: \"'Where the village drinks.' That's not even a riddle. That's the WELL, in the plaza. ...You're going to jump in it, aren't you.\"", 2.4)
	# the barrow door, in the hill's flank below the steps. It opens from the inside.
	var out: Vector2 = (BARROW_DOOR - Village.SHRINE).normalized()
	var door := v.solid(v.ground(BARROW_DOOR.x, BARROW_DOOR.y))
	door.name = "BarrowDoor"
	door.set_meta("nobake", true)
	door.rotation.y = atan2(out.x, out.y)
	for sx: float in [-1.0, 1.0]:
		v.block(door, Vector3(0.75, 4.2, 1.1), Vector3(sx * 1.2, 0.5, 0.0), stone_m, Vector3(0, 0, sx * -0.05))
	v.block(door, Vector3(3.6, 0.6, 1.3), Vector3(0, 2.75, 0.0), stone_m, Vector3(0, 0, 0.03))
	v.block(door, Vector3(3.0, 1.6, 2.2), Vector3(0, -1.0, 1.4), stone_m)
	var opened: bool = GameState.flag("barrow_open")
	var slab := v.block(door, Vector3(1.7, 2.6, 0.35), Vector3(1.25 if opened else 0.0, 1.2, -0.25 if opened else 0.05), Mats.toon(Color(0.40, 0.37, 0.38), {"outline": 0.02, "grain": 0.3, "grain_scale": 2.0, "moss_amount": 0.6}))
	slab.name = "Slab"
	v.part(door, MeshKit.round_box(Vector3(1.7, 2.6, 0.1), 0.02), Mats.toon(Color(0.02, 0.02, 0.03), {"outline": 0.0, "rim": 0.0}), Vector3(0, 1.2, -0.5))
	WorldProps.collider(door, Vector3(1.7, 2.6, 0.4), Vector3(0, 1.2, -0.6))
	v.part(door, MeshKit.ring(0.22, 0.22, Vector2(0.035, 0.035), 16), v._gold, Vector3(0, 2.75, 0.67), Vector3.ONE, Vector3(PI / 2.0, 0, 0))
	WorldProps.plaque(door, Vector3(0, 1.1, 0.9), "Push the stone door", func() -> String:
		if GameState.flag("barrow_open"):
			Barrow.arrival = "door"
			get_tree().call_group("main", "goto", "barrow")
			return ""
		return "A slab of stone set into the hillside between two uprights. No handle, no hinge, no keyhole - only a thin slot at hip height, worn smooth.\n\nIt does not move. Whatever opens it, opens it from the other side.", 2.2)


# ---------------------------------------------------------------- the north gate

func _gate() -> void:
	gate = TrailGate.new(armed())
	gate.position = v.ground(0.0, GATE_Z)
	v.add_child(gate)
	for sx: float in [-1.0, 1.0]:
		TrailGate.palisade(v, Vector3(sx * 4.0, 0, GATE_Z), Vector3(sx * 9.5, 0, GATE_Z - 1.5), Callable(v, "height_at"))
	v.signpost(4.3, GATE_Z + 6.5, 0.3, "NORTH, through the gate: Northvale and the Sanctum.\nSOUTH: Hearthvale.\n\n(Nailed underneath: \"BLADE AND SHIELD, or you stay home. - Brandt\")")
	v.lantern(-4.3, GATE_Z + 7.5)
	brandt = v.villager(2.2, GATE_Z + 2.6, 0.0, {"robe": Color(0.30, 0.36, 0.52), "hair": Color(0.25, 0.16, 0.10), "hat": "straw"}, [brandt_says])
	brandt.name = "Brandt"
	_gate_try = Interactable.new("Try the gate", 2.2, func() -> void: GameState.show_message(brandt_says()))
	_gate_try.position = Vector3(-0.9, 1.3, 0.7)
	_gate_try.enabled = not armed()
	gate.add_child(_gate_try)


func brandt_says() -> String:
	if armed():
		return "Watchman Brandt: \"Blade, shield, and the look of someone who means to use both. The gate's open. Mind the cinderlings - two good knocks puts one out.\""
	if GameState.has_item("emberblade"):
		return "Watchman Brandt: \"That's never the old blade! ...Well. A blade's half of it, Ember. The things in Northvale hit BACK. Orra has a shield hanging in the smithy - come back with it on your arm and I'll lift the bar.\""
	if GameState.has_item("wingshield"):
		return "Watchman Brandt: \"A shield and nothing to swing. You'd last a good long while and get nowhere. There's an old blade kept at the hill shrine, west of the Roost - so they say.\""
	return "\"Hold there, Ember!\" the watchman calls. \"Things with teeth have been crawling out of Northvale. Nobody goes north without a blade AND a shield. There's an old blade kept at the hill shrine, west of the Roost, and Orra sells shields at the smithy.\""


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
	if depth > 0.08 and depth < 1.9 and _ring_next <= 0.0:
		_ring_next = 0.28 if speed > 0.5 else 1.1
		var k: int = ripples % _rings.size()
		ripples += 1
		_ring_age[k] = 0.0
		_rings[k].global_position = Vector3(p.x, WATER_Y + 0.02, p.z)
		if speed > 0.5 and ripples % 3 == 0:
			Sfx.play("splash", -20.0, randf_range(1.3, 1.6))
	# the gate opens for a blade and a shield, and for nothing less
	_check -= delta
	if _check <= 0.0:
		_check = 0.25
		var want: bool = armed()
		if want != gate.is_open:
			gate.set_open(want)
		_gate_try.enabled = not want
	_refused = maxf(0.0, _refused - delta)
	if p.z < GATE_Z - 2.4 and absf(p.x) < 9.0:
		if armed():
			get_tree().call_group("main", "goto", "hollow")
		else:
			if _refused <= 0.0:
				_refused = 3.0
				GameState.show_message(brandt_says())
			e.global_position = v.ground(0.0, GATE_Z + 3.0) + Vector3(0, 0.3, 0)
			e.velocity = Vector3.ZERO


## A washing line that stops her: the cloth hangs too low to duck and too high to jump.
static func clothesline(area: Node3D, a: Vector2, b: Vector2) -> void:
	WorldProps.laundry(area, a, b)
	var ga: Vector3 = WorldProps.gnd(area, a.x, a.y)
	var gb: Vector3 = WorldProps.gnd(area, b.x, b.y)
	var body := WorldProps.body(area, (ga + gb) * 0.5, atan2(gb.x - ga.x, gb.z - ga.z))
	body.name = "Clothesline"
	WorldProps.collider(body, Vector3(0.14, 1.4, a.distance_to(b)), Vector3(0, 1.45, 0))
