class_name WorldChasm
extends Node3D
## The gorge east of Hearthvale. The terrain is left open along it (Outdoor.terrain_hole) and this builds
## what is seen instead: a worn rim, walls of stepped and bulging strata that close toward the bottom, sheets
## of drifting mist that swallow the depths, a thin waterfall, roots, what is left of the bridge, swifts.
## The static functions are the shape of the cut; the village's height_at, growable and terrain use them.
## Beside the two bridges (z -5..11) the gorge keeps its old line and width, so the glides are unchanged.

const X0 := 49.5            # the gorge's line where the bridges cross it
const FLOOR := -24.0
const Z0 := -95.0
const Z1 := 95.0
const STEP := 1.1           # metres between columns of the wall mesh
const MIST_TOP := -10.0
const KILL := -13.0         # she is lost in the mist below this
const FALL_Z := -16.5       # where the waterfall comes over the east rim

static var _bands: Array[float] = []        # strata boundaries, top to bottom (absolute height)
static var _setback: Array[float] = []      # how far each stratum stands out from the wall
static var _tone: Array[Color] = []

var v: Village
var _mist: Array[ShaderMaterial] = []
var _floor_mat: StandardMaterial3D
var _fall_mat: ShaderMaterial
var _lit := -1.0
var _stuck := 0.0
var _birds: Array[Node3D] = []
var _t := 0.0


# ---------------------------------------------------------------- the shape of the cut

## 0 beside the bridges, 1 where the gorge is free to wander and widen.
static func loose(z: float) -> float:
	return smoothstep(11.0, 18.0, z) + 1.0 - smoothstep(-12.0, -5.0, z)


static func centre(z: float) -> float:
	return X0 + loose(z) * (1.8 * sin(z * 0.11 + 1.0) + 1.1 * sin(z * 0.047 + 2.0))


## Half-width of the cut on one side (side = -1 west, +1 east).
static func rim(z: float, side: float) -> float:
	return 5.6 + loose(z) * (1.0 + 0.9 * sin(z * 0.083 + side * 1.7) + 0.6 * sin(z * 0.21 + side * 0.6))


## 0 on solid land, 1 over the drop.
static func cut(x: float, z: float) -> float:
	if absf(x - X0) > 14.0:
		return 0.0
	var d: float = x - centre(z)
	var r: float = rim(z, 1.0 if d >= 0.0 else -1.0)
	return 1.0 - smoothstep(r - 1.4, r, absf(d))


## True within `margin` metres of the cut.
static func near(x: float, z: float, margin: float) -> bool:
	if absf(x - X0) > 14.0 + margin:
		return false
	var d: float = x - centre(z)
	return absf(d) < rim(z, 1.0 if d >= 0.0 else -1.0) + margin


## Where the rock actually ends on one side: the rim, worn ragged, with spurs standing out into the drop.
static func lip(z: float, side: float) -> float:
	var n: float = 0.5 * sin(z * 0.9 + side * 1.3) + 0.3 * sin(z * 2.3 + side * 4.1) + 0.2 * sin(z * 0.37 + side * 2.2)
	var spur: float = pow(maxf(0.0, sin(z * 0.173 + side * 0.9)), 8.0) * 0.9
	return rim(z, side) - 0.6 + 0.4 * n - spur


static func _strata() -> void:
	if not _bands.is_empty():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 4950
	var palette: Array[Color] = [Color(0.80, 0.68, 0.50), Color(0.62, 0.38, 0.26), Color(0.70, 0.55, 0.38), Color(0.44, 0.31, 0.25), Color(0.76, 0.57, 0.31), Color(0.52, 0.43, 0.42), Color(0.68, 0.46, 0.30)]
	var y := 36.0
	var last := -1
	while y > FLOOR - 6.0:
		_bands.append(y)
		_setback.append(rng.randf_range(0.0, 1.25))
		var pick: int = rng.randi() % palette.size()
		if pick == last:
			pick = (pick + 1) % palette.size()
		last = pick
		_tone.append(palette[pick])
		y -= rng.randf_range(1.3, 3.3)
	_bands.append(y)


## How the strata dip and wander along the gorge.
static func _dip(z: float) -> float:
	return 0.045 * z + 0.9 * sin(z * 0.07)


## How far the wall stands in from the lip, `d` metres below it, in stratum `k`.
static func _inset(d: float, y: float, z: float, side: float, k: int) -> float:
	var ease: float = minf(1.0, d / 0.5)
	var bulge: float = 0.6 * sin(z * 0.13 + y * 0.11 + side * 2.0) * sin(z * 0.057 - y * 0.06 + 1.0) + 0.24 * sin(z * 0.9 + k * 1.3 + side) + 0.14 * sin(z * 2.1 + k * 2.7)
	return 0.05 * d + (_setback[k] + bulge + 0.2) * ease


# ---------------------------------------------------------------- building it

func _init(village: Village) -> void:
	v = village
	name = "WorldChasm"
	_strata()
	var rock: ShaderMaterial = Village.ground_mat(1.0)        # the same broken stone as the mountains it is cut into
	for side: float in [-1.0, 1.0]:
		var mesh: ArrayMesh = _wall(side)
		var body := StaticBody3D.new()
		body.set_meta("nobake", true)
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = rock
		body.add_child(mi)
		var cs := CollisionShape3D.new()
		cs.shape = mesh.create_trimesh_shape()
		body.add_child(cs)
		add_child(body)
	_build_mist()
	_remnants()
	_roots()
	_waterfall()
	_stacks()
	_swifts()


func _land(x: float, z: float) -> float:
	return v.land_at(x, z)


## The colour the terrain has here (see Outdoor.build_terrain), so the rim grows out of it without a seam.
func _ground_col(x: float, z: float) -> Color:
	var tones: Array[Color] = v.grass_tones()
	var c: Color = tones[0].lerp(tones[1], v.noise.get_noise_2d(x * 2.5 + 200.0, z * 2.5) * 0.5 + 0.5)
	var h: float = _land(x, z)
	c = c.lerp(Color(0.50, 0.42, 0.38), smoothstep(0.75, 1.3, absf(_land(x + 1.0, z) - h) + absf(_land(x, z + 1.0) - h)))
	return c.lerp(v.path_color(), v.path_at(x, z) * 0.9)


## Which stratum lies at height y in the column at z.
static func _band_at(y: float, z: float) -> int:
	var yy: float = y - _dip(z)
	for k in _bands.size() - 1:
		if yy > _bands[k + 1]:
			return k
	return _bands.size() - 2


## Distance from the centre line to the face of the wall at height y.
func wall_u(z: float, side: float, y: float) -> float:
	var lu: float = lip(z, side)
	var lip_y: float = _land(centre(z) + side * lu, z) - 0.12
	if y >= lip_y:
		return lu
	return maxf(0.5, lu - _inset(lip_y - y, y, z, side, _band_at(y, z)))


func wall_point(z: float, side: float, y: float, out: float = 0.0) -> Vector3:
	return Vector3(centre(z) + side * (wall_u(z, side, y) - out), y, z)


## One side of the gorge as a single sheet: five rows of rim, then four rows for every stratum down the wall
## (the face of the stratum, and the shelf between it and the next, with edges of their own so they stay crisp).
func _wall(side: float) -> ArrayMesh:
	var n_cols: int = int(round((Z1 - Z0) / STEP)) + 1
	var bands: int = _bands.size() - 1
	var n_rows: int = 5 + bands * 4
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	verts.resize(n_cols * n_rows)
	uvs.resize(n_cols * n_rows)
	cols.resize(n_cols * n_rows)
	var dirt := Color(0.50, 0.40, 0.28)
	var cap_rock := Color(0.72, 0.62, 0.48)
	var dust := Color(0.84, 0.76, 0.62)
	var haze := Color(0.60, 0.68, 0.76)
	var lift: Array[float] = [-0.14, 0.09, 0.07, 0.0, -0.12]
	for j in n_cols:
		var z: float = minf(Z0 + j * STEP, Z1)
		var c: float = centre(z)
		var r: float = rim(z, side)
		var lu: float = lip(z, side)
		var us: Array[float] = [r + 3.4, r + 2.7, lu + 0.7, lu + 0.22, lu]
		var lip_y: float = _land(c + side * lu, z) - 0.12
		var base: int = j * n_rows
		for i in 5:
			var x: float = c + side * us[i]
			verts[base + i] = Vector3(x, _land(x, z) + lift[i], z)
			uvs[base + i] = Vector2(z, us[i])
			var g: Color = _ground_col(x, z)
			var col: Color = g
			if i == 2:
				col = g.lerp(dirt, 0.5 + 0.3 * sin(z * 1.7 + side))
			elif i == 3:
				col = dirt.lerp(cap_rock, 0.6)
			elif i == 4:
				col = cap_rock
			cols[base + i] = col.srgb_to_linear()
			cols[base + i].a = 1.0 if i < 3 else 0.0
		var shift: float = _dip(z)
		for k in bands:
			var top: float = _bands[k] + shift
			var bot: float = _bands[k + 1] + shift
			var next_k: int = mini(k + 1, bands - 1)
			# rows: 0 top of the face, 1 its foot, 2 the shelf's outer edge (same place), 3 the shelf's inner
			# edge (where the next stratum's face begins)
			for e in 4:
				var kk: int = next_k if e == 3 else k
				var y: float = top - 0.05 if e == 0 else bot + 0.05
				if e == 3:
					y = bot - 0.05
				y = minf(lip_y, y)
				var d: float = lip_y - y
				var u: float = maxf(0.5, lu - _inset(d, y, z, side, kk))
				var at: int = base + 5 + k * 4 + e
				verts[at] = Vector3(c + side * u, y, z)
				uvs[at] = Vector2(z, y)
				# each stratum has its own colour, dust lies on the shelves, and the rock darkens and greys
				# into the haze with depth
				var tone: Color = _tone[kk]
				tone = tone.lerp(_tone[(kk + 3) % _tone.size()], 0.5 + 0.5 * sin(z * 0.045 + kk * 1.7)) if kk % 3 == 0 else tone
				if e >= 2:
					tone = tone.lerp(dust, 0.45)
				tone = tone.lerp(cap_rock, 0.6 * (1.0 - minf(1.0, d / 0.5)))
				tone = tone * lerpf(1.0, 0.7, smoothstep(2.0, 18.0, d))
				tone = tone.lerp(haze, smoothstep(MIST_TOP + 7.0, MIST_TOP - 6.0, y) * 0.8)
				cols[at] = tone.srgb_to_linear()
				cols[at].a = 0.0
	for j in n_cols - 1:
		for i in n_rows - 1:
			var a: int = j * n_rows + i
			var b: int = a + n_rows
			var quad: PackedInt32Array = PackedInt32Array([a, b, a + 1, a + 1, b, b + 1]) if side > 0.0 else PackedInt32Array([a, a + 1, b, a + 1, b + 1, b])
			for t in 2:
				var p0: Vector3 = verts[quad[t * 3]]
				var p1: Vector3 = verts[quad[t * 3 + 1]]
				var p2: Vector3 = verts[quad[t * 3 + 2]]
				if (p1 - p0).cross(p2 - p0).length_squared() > 1e-7:
					idx.append_array(PackedInt32Array([quad[t * 3], quad[t * 3 + 1], quad[t * 3 + 2]]))
	return MeshKit.build(verts, uvs, idx, cols)


## Sheets of mist stacked down the gorge, thin at the top and solid at the bottom.
func _build_mist() -> void:
	var sheet_v := PackedVector3Array()
	var sheet_uv := PackedVector2Array()
	var sheet_i := PackedInt32Array()
	var n: int = int((Z1 - Z0) / 5.0) + 1
	for j in n:
		var z: float = Z0 + j * 5.0
		for sx: float in [-10.0, 10.0]:
			sheet_v.append(Vector3(centre(z) + sx, 0, z))
			sheet_uv.append(Vector2(sx, z))
	for j in n - 1:
		sheet_i.append_array(PackedInt32Array([j * 2, j * 2 + 1, j * 2 + 2, j * 2 + 1, j * 2 + 3, j * 2 + 2]))
	var white := PackedColorArray()
	white.resize(sheet_v.size())
	white.fill(Color.WHITE)
	var sheet: ArrayMesh = MeshKit.build(sheet_v, sheet_uv, sheet_i, white)
	var shader: Shader = load("res://shaders/chasm_mist.gdshader")
	var levels: Array[float] = [MIST_TOP, MIST_TOP - 1.4, MIST_TOP - 2.8, MIST_TOP - 4.2, MIST_TOP - 5.8, MIST_TOP - 7.6, MIST_TOP - 9.6]
	var dens: Array[float] = [0.16, 0.24, 0.34, 0.46, 0.60, 0.78, 0.95]
	for k in levels.size():
		var m := ShaderMaterial.new()
		m.shader = shader
		m.set_shader_parameter("density", dens[k])
		m.set_shader_parameter("soft", 3.0 + k * 0.8)
		m.set_shader_parameter("drift", Vector2(0.012 + k * 0.004, 0.035 - k * 0.006))
		m.set_shader_parameter("scale", 0.16 - k * 0.012)
		m.render_priority = levels.size() - k
		_mist.append(m)
		var mi := MeshInstance3D.new()
		mi.mesh = sheet
		mi.material_override = m
		mi.position.y = levels[k]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
	# and under them all, nothing but mist
	_floor_mat = StandardMaterial3D.new()
	_floor_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var bottom := MeshInstance3D.new()
	bottom.mesh = sheet
	bottom.material_override = _floor_mat
	bottom.position.y = MIST_TOP - 11.5
	bottom.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(bottom)
	_light(1.0)


func _light(day: float) -> void:
	_lit = day
	var col: Color = Color(0.05, 0.07, 0.13).lerp(Color(0.72, 0.80, 0.90), day)
	# a warm cast while the sun is low
	col = col.lerp(Color(0.95, 0.72, 0.55), (1.0 - absf(day * 2.0 - 1.0)) * 0.35)
	for m in _mist:
		m.set_shader_parameter("color", col)
	_floor_mat.albedo_color = col * 0.92
	if _fall_mat:
		_fall_mat.set_shader_parameter("light", lerpf(0.22, 1.0, day))


# ---------------------------------------------------------------- details

## What is left of the bridge: struts under the stubs, a run of planks still hanging by its ropes,
## beams of the fallen middle jutting from the rock.
func _remnants() -> void:
	var timber: ShaderMaterial = v._timber
	var rope: ShaderMaterial = WorldProps.mat("rope")
	var west_y: float = v.height_at(43.0, 0.0) + 0.1
	var east_y: float = v.height_at(56.0, 0.0) + 0.1
	var hold := Node3D.new()
	add_child(hold)
	for sz: float in [-1.25, 1.25]:
		# the struts that still carry each stub
		var foot_w: Vector3 = wall_point(sz, -1.0, west_y - 2.6, -0.15)
		WorldProps.part(hold, MeshKit.tube(PackedVector3Array([foot_w, Vector3(45.3, west_y - 0.12, sz)]), [0.10, 0.085], 7), timber)
		var foot_e: Vector3 = wall_point(sz, 1.0, east_y - 2.4, -0.15)
		WorldProps.part(hold, MeshKit.tube(PackedVector3Array([foot_e, Vector3(53.2, east_y - 0.12, sz)]), [0.10, 0.085], 7), timber)
	# snapped beams of the old middle span, lower down
	for e: Array in [[-1.0, 2.2, -4.0, 1.9, 0.5], [-1.0, -1.9, -5.2, 1.3, -0.3], [1.0, 0.6, -3.6, 2.3, 0.4], [1.0, -2.4, -6.0, 1.5, 0.7]]:
		var side: float = e[0]
		var a: Vector3 = wall_point(e[1], side, e[2], -0.4)
		var b: Vector3 = a + Vector3(-side * float(e[3]), float(e[4]), 0.3)
		WorldProps.part(hold, MeshKit.tube(PackedVector3Array([a, b]), [0.11, 0.09], 6), timber)
	# east: three planks of the deck hang on by their ropes and turn in the wind
	var hang := WorldSway.new()
	hang.position = Vector3(52.95, east_y - 0.05, 0.0)
	hang.axis = Vector3(0, 0, 1)
	hang.amount = 0.045
	hang.rate = 0.8
	add_child(hang)
	for sz: float in [-1.3, 1.3]:
		WorldProps.part(hang, MeshKit.tube(PackedVector3Array([Vector3(0, 0, sz), Vector3(-0.05, -2.2, sz * 0.97), Vector3(-0.02, -4.6, sz * 0.94)]), [0.03, 0.03, 0.025], 5), rope)
	for k in 3:
		v.block(hang, Vector3(0.14, 0.62, 2.8), Vector3(-0.04, -1.1 - k * 1.25, 0.0), timber, Vector3(0.03 * (k - 1), 0.04 * (k - 1), 0.08 - k * 0.07), false)
	# west: one plank swings from a single rope where the deck gave way
	var swing := WorldSway.new()
	swing.position = Vector3(46.8, west_y + 0.15, 1.6)
	swing.axis = Vector3(1, 0, 0)
	swing.amount = 0.11
	swing.rate = 1.1
	add_child(swing)
	WorldProps.part(swing, MeshKit.tube(PackedVector3Array([Vector3.ZERO, Vector3(0, -1.9, 0)]), [0.03, 0.025], 5), rope)
	v.block(swing, Vector3(0.75, 0.14, 1.6), Vector3(0, -2.5, -0.15), timber, Vector3(1.25, 0.2, 0.1), false)
	var swing2 := WorldSway.new()
	swing2.position = Vector3(46.8, west_y + 0.15, -1.6)
	swing2.axis = Vector3(1, 0, 0)
	swing2.amount = 0.16
	swing2.rate = 1.5
	add_child(swing2)
	WorldProps.part(swing2, MeshKit.tube(PackedVector3Array([Vector3.ZERO, Vector3(0.02, -1.6, 0), Vector3(0, -3.1, 0)]), [0.03, 0.028, 0.02], 5), rope)
	# loose stones along both rims
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for k in 30:
		var side2: float = -1.0 if k % 2 == 0 else 1.0
		var z: float = rng.randf_range(-34.0, 36.0)
		var u: float = lip(z, side2) + rng.randf_range(0.5, 2.2)
		var x: float = centre(z) + side2 * u
		if v.path_at(x, z) > 0.3:
			continue
		var s: float = rng.randf_range(0.14, 0.34)
		WorldProps.part(hold, v._rock_meshes[k % v._rock_meshes.size()], v._rock_mat, Vector3(x, _land(x, z) + 0.02, z), Vector3(s, s * rng.randf_range(0.6, 0.9), s * rng.randf_range(0.8, 1.2)), Vector3(0, rng.randf() * TAU, 0))


## Tree roots that have found the edge and gone over it.
func _roots() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 311
	var hold := Node3D.new()
	add_child(hold)
	for e: Array in [[-1.0, -4.6], [-1.0, -7.8], [-1.0, 4.4], [-1.0, 12.6], [-1.0, 15.0], [1.0, -4.0], [1.0, -9.5], [1.0, 3.4], [1.0, 13.2], [-1.0, -14.0], [1.0, 19.0]]:
		var side: float = e[0]
		for strand in 2:
			var z: float = float(e[1]) + strand * rng.randf_range(0.3, 0.7)
			var lu: float = lip(z, side)
			var c: float = centre(z)
			var x0: float = c + side * (lu + rng.randf_range(0.8, 1.6))
			var top := Vector3(x0, _land(x0, z) + 0.02, z)
			var lip_at := Vector3(c + side * (lu - 0.05), _land(c + side * lu, z) - 0.08, z + rng.randf_range(-0.2, 0.2))
			var reach: float = rng.randf_range(0.9, 2.6)
			# it surfaces a little way back, lies along the ground to the edge, and goes over
			var half: float = c + side * (lu + 0.35)
			var pts := PackedVector3Array([top + Vector3(side * 0.4, -0.3, 0), top + Vector3(0, 0.01, 0), Vector3(half, _land(half, z) + 0.03, z), lip_at])
			# over the edge it hangs straight, swaying out a little, until the rock below takes it in again
			var steps: int = 6
			for q in steps:
				var f: float = float(q + 1) / steps
				pts.append(lip_at + Vector3(-side * (0.06 + 0.10 * sin(f * 2.4 + z)), -reach * f, sin(f * 3.0 + strand * 2.0 + z) * 0.10))
			var radii: Array = []
			for q in pts.size():
				radii.append(lerpf(0.05, 0.008, float(q) / (pts.size() - 1)) * (1.0 - strand * 0.35))
			WorldProps.part(hold, MeshKit.tube(pts, radii, 6), v._trunk_mat)


## A brook comes over the east rim and falls into the mist, stepping down the strata.
func _waterfall() -> void:
	var side := 1.0
	var z: float = FALL_Z
	var lu: float = lip(z, side)
	var c: float = centre(z)
	var lip_y: float = _land(c + side * lu, z) - 0.12
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	var path: Array[Vector3] = [Vector3(c + side * (lu + 1.6), _land(c + side * (lu + 1.6), z) + 0.12, z), Vector3(c + side * (lu + 0.5), _land(c + side * (lu + 0.5), z) + 0.11, z), Vector3(c + side * (lu - 0.1), lip_y + 0.22, z)]
	var y: float = lip_y - 0.3
	var u: float = lu - 0.3
	while y > MIST_TOP - 10.0:
		# water does not run back under an overhang: it keeps the line of whatever stood out furthest above
		u = minf(u - 0.03, wall_u(z, side, y) - 0.25)
		path.append(Vector3(c + side * u, y, z))
		y -= 0.7
	for k in path.size():
		var w: float = lerpf(0.45, 0.8, minf(1.0, k / 8.0))
		for sz: float in [-1.0, 1.0]:
			verts.append(path[k] + Vector3(0, 0, sz * w))
			uvs.append(Vector2(sz * 0.5 + 0.5, float(k) / (path.size() - 1)))
	for k in path.size() - 1:
		idx.append_array(PackedInt32Array([k * 2, k * 2 + 1, k * 2 + 2, k * 2 + 1, k * 2 + 3, k * 2 + 2]))
	_fall_mat = ShaderMaterial.new()
	_fall_mat.shader = load("res://shaders/chasm_fall.gdshader")
	var mi := MeshInstance3D.new()
	mi.mesh = MeshKit.build(verts, uvs, idx)
	mi.material_override = _fall_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	# the spring it comes from: a wet hollow among stones, a few steps back from the edge
	var sx: float = c + side * (lu + 1.9)
	var hold := Node3D.new()
	add_child(hold)
	var wet := StandardMaterial3D.new()
	wet.albedo_color = Color(0.25, 0.62, 0.78, 0.8)
	wet.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wet.roughness = 0.08
	wet.metallic = 0.3
	WorldProps.part(hold, MeshKit.column([[0.0, 0.8, 0.6], [0.02, 0.78, 0.58]], 12), wet, Vector3(sx, _land(sx, z) + 0.1, z)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for k in 6:
		var a: float = 0.6 + k * 0.85
		var s: float = 0.22 + 0.1 * sin(k * 2.3)
		var px: float = sx + cos(a) * 0.95
		var pz: float = z + sin(a) * 0.75
		if cos(a) * side < -0.75:
			continue          # the gap the water leaves by
		WorldProps.part(hold, v._rock_meshes[k % v._rock_meshes.size()], v._rock_mat, Vector3(px, _land(px, pz) + 0.04, pz), Vector3(s, s * 0.8, s), Vector3(0, k * 1.1, 0))


## Two stacks of rock the river left standing in the middle of the gorge.
func _stacks() -> void:
	var stone := Mats.toon(Color(0.60, 0.49, 0.37), {"color2": Color(0.44, 0.38, 0.36), "gradient": 1.0, "outline": 0.0, "grain": 0.32, "grain_scale": 1.1, "shade_soft": 0.12, "moss_amount": 0.45})
	for e: Array in [[-27.0, -0.6, -4.2, 1.0], [31.0, 0.8, -6.0, 0.85], [-52.0, 0.3, -2.5, 1.2]]:
		var z: float = e[0]
		var top: float = e[2]
		var s: float = e[3]
		var b := StaticBody3D.new()
		b.set_meta("nobake", true)
		b.position = Vector3(centre(z) + float(e[1]), 0, z)
		b.rotation.y = z
		add_child(b)
		# widest at the foot; the top is a harder cap that overhangs the neck under it
		WorldProps.part(b, MeshKit.column([[top, 0.5 * s, 0.4 * s], [top - 0.25, 1.25 * s, 1.0 * s], [top - 1.1, 1.35 * s, 1.15 * s], [top - 1.7, 0.85 * s, 0.8 * s], [top - 4.5, 1.3 * s, 1.1 * s], [top - 9.0, 1.7 * s, 1.5 * s], [FLOOR, 2.6 * s, 2.3 * s]], 9), stone)
		var cs := CollisionShape3D.new()
		var cyl := CylinderShape3D.new()
		cyl.radius = 1.1 * s
		cyl.height = top - FLOOR
		cs.shape = cyl
		cs.position.y = (top + FLOOR) * 0.5
		b.add_child(cs)


## Swifts hunting up and down the gorge below the rim.
func _swifts() -> void:
	var wing := MeshKit.build(PackedVector3Array([Vector3(0, 0, 0.16), Vector3(0.42, 0.03, -0.10), Vector3(0.10, 0, -0.03), Vector3(0, 0, -0.14), Vector3(-0.10, 0, -0.03), Vector3(-0.42, 0.03, -0.10)]),
		PackedVector2Array([Vector2(0.5, 0), Vector2(1, 1), Vector2(0.6, 0.7), Vector2(0.5, 1), Vector2(0.4, 0.7), Vector2(0, 1)]), PackedInt32Array([0, 1, 2, 0, 2, 3, 0, 3, 4, 0, 4, 5]))
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.10, 0.10, 0.13)
	dark.cull_mode = BaseMaterial3D.CULL_DISABLED
	dark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for k in 5:
		var b := MeshInstance3D.new()
		b.mesh = wing
		b.material_override = dark
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		b.visibility_range_end = 70.0
		add_child(b)
		_birds.append(b)


func _process(delta: float) -> void:
	_t += delta
	var day: float = GameState.daylight()
	if absf(day - _lit) > 0.01:
		_light(day)
	# each swift flies a long loop up one side of the gorge and back down the other
	for k in _birds.size():
		var b: Node3D = _birds[k]
		var ph: float = _t * (0.42 + k * 0.05) + k * 1.9
		var z: float = 2.0 + sin(ph) * (14.0 + k * 3.0) + k * 2.0 - 4.0
		var at := Vector3(centre(z) + cos(ph) * 2.6, -3.2 - k * 0.8 + sin(ph * 2.0 + k) * 1.1, z)
		var ahead: Vector3 = at - b.position
		b.position = at
		if ahead.length_squared() > 1e-6:
			b.basis = Basis.looking_at(-ahead.normalized(), Vector3.UP).rotated(ahead.normalized(), cos(ph) * 0.5)
		b.scale = Vector3(1.0, 1.0 + sin(_t * 17.0 + k) * 2.0, 1.0)
		b.visible = day > 0.3


## Falling into the gorge loses her in the mist, and she wakes on the last safe ground. So does coming to
## rest on a ledge part-way down, from which there is no way up.
func _physics_process(delta: float) -> void:
	var ember: CharacterBody3D = get_tree().get_first_node_in_group("player") as CharacterBody3D
	if ember == null:
		return
	var p: Vector3 = ember.global_position
	if cut(p.x, p.z) < 0.5:
		_stuck = 0.0
		return
	if p.y < KILL:
		_stuck = 0.0
		get_tree().call_group("main", "fell")
	elif ember.is_on_floor() and p.y < _land(p.x, p.z) - 1.5:      # (deeper than she can jump)
		_stuck += delta
		if _stuck > 0.6:
			_stuck = 0.0
			get_tree().call_group("main", "fell")
	else:
		_stuck = 0.0
