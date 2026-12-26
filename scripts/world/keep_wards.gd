class_name KeepWards
extends RefCounted
## The Burnt Keep's walls and what stands in the middle of it: the curtain wall and its walks, the melted gate,
## the inner ward, the burnt oak, Jackdaw Tower, and the front of the great hall with its bronze door.

const L := preload("res://scripts/world/keep_land.gd")
const K := preload("res://scripts/world/keep_kit.gd")
const WALK := 8.0                    # the curtain's walk, above the outer ward
const HIGH_WALK := 12.0              # the inner wall's
const THICK := 3.0
const GATE_A := 1.454                # the great gate's bearing
const WEST_A := -1.62                # the west tower, where Perrin whistles
const WEST_Y := 7.2
const BELL_A := 2.42                 # the bell tower over the graveyard
const BELL_Y := 9.4
const POSTERN_A := -1.285            # the garden postern, in the inner wall
const JACK_Y := 15.0
const JACK_R := 4.4
const NEST_Y := 23.0
const NEST_R := 3.6
const OAK_STAIR_R := 4.9
const BALCONY := Vector3(13.0, 11.0, -59.6)
## Which stretches of the curtain still have a walk on them: [from, to, height, parapet].
const STRETCHES: Array = [
	[0.041, 1.392, WALK, 1.1],                    # south-east: from over the way in to the great gate
	[1.516, 2.095, WALK, 1.1],                    # east: from the gate to the break
	[2.225, 2.66, WALK, 1.0],                     # the bell tower's own piece
	[2.74, 4.44, 7.4, 0.0],                       # north and north-west: a shell nobody can walk
	[4.583, 4.7457, WEST_Y, 0.9],                 # the west tower's own piece
	[4.808, TAU - 0.041, WALK, 1.1],              # south-west: up from the stable yard
]
const HEAPS: Array = [[2.09, 2.23, 3.4], [2.655, 2.745, 3.2], [4.435, 4.59, 3.6], [4.742, 4.812, 2.6]]

var g: KeepGrounds
var inner_gate: AnimatableBody3D
var plate: EggPlate
var gate_up := false
var leaves: Array[Node3D] = []
var portal_body: StaticBody3D
var portal_light: OmniLight3D
var span: Broken
var portcullis: Broken
var jackdaws: Array = []                       # [node, wing, wing, radius, height, speed, phase]
var _t := 0.0


func _init(grounds: KeepGrounds) -> void:
	g = grounds
	_curtain()
	g.lap("curtain")
	_way_in()
	_great_gate()
	_west_tower()
	_bell_tower()
	g.lap("towers")
	_inner_wall()
	_inner_gate()
	g.lap("inner wall")
	_hall()
	g.lap("hall")
	_oak()
	_jackdaw()
	_court()
	g.lap("oak and tower")
	_barrier()


static func dir(a: float) -> Vector3:
	return Vector3(sin(a), 0, cos(a))


# ---------------------------------------------------------------- the curtain wall

## [foot, outward, height above the foot] of the curtain at a bearing, for a walk at height `y`.
func _curtain_at(y: float, sag: float = 1.0) -> Callable:
	return func(a: float) -> Array:
		var p: Vector2 = L.on_curtain(a)
		var inn: Vector2 = L.on_curtain(a, 2.4)
		var foot: float = minf(g.height_at(p.x, p.y), g.height_at(inn.x, inn.y)) - 0.9
		var even: float = smoothstep(0.04, 0.12, absf(angle_difference(a, 0.0))) * smoothstep(0.07, 0.14, absf(a - GATE_A))
		var top: float = y + (K.rnd(a * 40.0, 2.0) * 0.7 * even - 2.3 * (1.0 - smoothstep(0.0, 0.085, absf(a - 1.12))) - 1.7 * (1.0 - smoothstep(0.0, 0.07, absf(a - 5.42)))) * sag
		return [Vector3(p.x, foot, p.y), Vector3(sin(a), 0, cos(a)), top - foot]


func _curtain() -> void:
	for s: Array in STRETCHES:
		var b := WorldProps.body(g, Vector3.ZERO)
		var shell: bool = float(s[3]) <= 0.0
		var at: Callable = _curtain_at(s[2], 0.0 if absf(float(s[2]) - WEST_Y) < 0.01 or float(s[0]) == 2.225 else 1.0)
		if shell:
			at = func(a: float) -> Array:
				var e: Array = (_curtain_at(s[2]) as Callable).call(a)
				var jag: float = floorf(K.rnd(floorf(a * 62.0) * 9.0, 12.0) * 5.0) / 5.0
				e[2] = float(e[2]) + K.rnd(a * 60.0, 31.0) * 2.4 + jag * 2.6 + K.rnd(a * 520.0, 8.0) * 0.8 - 1.6 * (1.0 - smoothstep(0.0, 0.10, absf(a - 3.7)))
				return e
		K.stand(b, K.ring_wall(at, s[0], s[1], 104.0, THICK, s[3]), K.mat("wall"))
		# merlons, those that are left; and stone that ran down the inside of the wall where the fire stood against it
		var n: int = int((float(s[1]) - float(s[0])) * 104.0 / 2.5)
		for k in n:
			var a2: float = lerpf(s[0], s[1], (k + 0.5) / n)
			var e2: Array = at.call(a2)
			var top: Vector3 = (e2[0] as Vector3) + Vector3(0, e2[2], 0)
			if not shell and K.rnd(k * 13.0, float(s[0]) * 50.0) > -0.12:
				WorldProps.box(b, Vector3(1.25, 1.5 + K.rnd(k * 7.0, 3.0), 0.72), top + (e2[1] as Vector3) * 1.35 + Vector3(0, 0.85, 0), K.mat("block"), Vector3(K.rnd(k * 3.0) * 0.2, a2, K.rnd(k * 5.0) * 0.16), false, 0.09)
			if k % 3 == 1:
				K.run(b, top - (e2[1] as Vector3) * 1.68 + Vector3(0, 0.05, 0), -(e2[1] as Vector3), 1.6 + 2.6 * absf(K.rnd(k * 9.0, 8.0)) * 2.0, 0.3 + 0.28 * absf(K.rnd(k * 4.0)), k)
	for h: Array in HEAPS:
		var hb := WorldProps.body(g, Vector3.ZERO)
		var low := func(a: float) -> Array:
			var e: Array = (_curtain_at(h[2]) as Callable).call(a)
			e[2] = float(e[2]) + K.rnd(a * 160.0, 3.0) * 2.6
			return e
		K.stand(hb, K.ring_wall(low, h[0], h[1], 104.0, 3.4, 0.0), K.mat("wall_dark"))
		var m: Vector2 = L.on_curtain((float(h[0]) + float(h[1])) * 0.5, 4.0)
		K.heap(g, m.x, m.y, 2.4, 1.5)
	# three ways up: by the barracks, by the stables, and north of the great gate
	_wall_stair(0.60, 0.775)
	_wall_stair(5.27, 5.095)
	_wall_stair(1.72, 1.555)


## A stair up the inside of the curtain, from the ground at bearing a0 to the walk at a1.
func _wall_stair(a0: float, a1: float) -> void:
	var n := 30
	var pts := PackedVector3Array()
	for k in n + 7:                       # (the last few are a landing: the way off is sideways, on to the walk)
		var f: float = float(k) / n
		var a: float = lerpf(a0, a1, f)
		var q: Vector2 = L.on_curtain(a, THICK * 0.5 + lerpf(1.3, 0.9, smoothstep(0.8, 1.05, f)))
		pts.append(Vector3(q.x, 0, q.y))
	var top: Array = (_curtain_at(WALK) as Callable).call(a1)
	var y1: float = (top[0] as Vector3).y + float(top[2])
	var y0: float = g.height_at(pts[0].x, pts[0].z)
	var low := 99.0
	for k2 in pts.size():
		pts[k2].y = lerpf(y0, y1 + 0.02, minf(1.0, float(k2) / (n - 1)))
		low = minf(low, g.height_at(pts[k2].x, pts[k2].z))
	var b := WorldProps.body(g, Vector3.ZERO)
	K.steps(b, pts, 1.9, low - 0.8)
	g.stairs.append(pts)


## The arch she comes in by: the far end of the drain-house's passage.
func _way_in() -> void:
	var p: Vector2 = L.on_curtain(0.0)
	var foot: float = g.height_at(0, p.y - 2.0) - 0.9
	var b := WorldProps.body(g, Vector3(0, foot, p.y))
	var up: float = 0.9
	K.stand(b, K.panel(K.straight(9.4), 9.4, K.crest(WALK - foot, 0.05, 2.0), 3.4, [[4.7, 1.6, 0.0, up + 2.2, 1.2]], 0.12, 0.3), K.mat("wall"))
	for sx: float in [-1.0, 1.0]:
		WorldProps.part(b, MeshKit.column([[0.0, 1.5, 1.4], [1.6, 1.15, 1.1], [6.4, 0.95, 0.9], [7.2, 1.15, 1.1], [7.6, 0.7, 0.7]], 12), K.mat("wall"), Vector3(sx * 3.2, 0, -1.7))
		WorldProps.cyl(b, 1.05, 7.4, Vector3(sx * 3.2, 0, -1.7))
	WorldProps.part(b, MeshKit.round_box(Vector3(5.0, 6.0, 0.1), 0.02), K.mat("dark"), Vector3(0, 2.6, 1.95))
	WorldProps.collider(b, Vector3(4.0, 5.0, 0.6), Vector3(0, 2.5, 2.4))
	WorldProps.plaque(g, Vector3(2.6, foot + 2.4, p.y - 2.4), "Look at the little door", "A sally-port, low and plain, the kind of door a cook would use. The stone on both sides of it is black to the height of the arch.\n\nThe step is worn hollow on the way OUT. A lot of people left by this door, once, and all in the same evening.", 2.0)
	g.way_to("field", Vector3(0, foot + 0.9, p.y + 0.5), 1.5)


# ---------------------------------------------------------------- the great gate

func _great_gate() -> void:
	var p: Vector2 = L.on_curtain(GATE_A)
	var gy: float = g.height_at(L.GATE.x, L.GATE.y)
	var foot: float = gy - 0.9
	# local +Z looks into the ward
	var yaw: float = GATE_A + PI
	var b := WorldProps.body(g, Vector3(p.x, foot, p.y), yaw)
	var h: float = 9.3
	K.stand(b, K.panel(K.straight(9.0), 9.0, K.crest(h, 0.35, 4.0), 3.4, [[4.5, 2.5, 0.0, 5.2, 1.9]], 0.12, 0.2), K.mat("wall_dark"))
	for sx: float in [-1.0, 1.0]:
		var t := WorldProps.body(g, Vector3(p.x, foot, p.y) + Basis(Vector3.UP, yaw) * Vector3(sx * 5.6, 0, 0.2), yaw)
		K.stand(t, K.panel(K.circle(2.7), TAU * 2.7, func(s: float) -> float:
			var a: float = s / 2.7                  # high on the moor side, a stump of it on the ward side, open to the walks
			var up: float = 1.0 - smoothstep(0.75, 1.05, absf(angle_difference(a, PI)))
			var stump: float = 1.0 - smoothstep(0.25, 0.5, absf(angle_difference(a, 0.0)))
			return 8.85 + (2.7 + sx * 0.6 + K.rnd(s * 4.0, 5.0 + sx) * 1.2) * up + (0.9 + K.rnd(s * 5.0, 9.0) * 0.8) * stump, 0.8, [], 0.16, 0.5), K.mat("wall_dark"))
		WorldProps.cyl(t, 2.6, 8.9)
		WorldProps.part(t, MeshKit.column([[8.7, 2.8, 2.8], [8.9, 2.75, 2.75]], 18), K.mat("flag"))
		for k in 6:
			K.run(t, dir(k * 0.52 - 1.3) * 3.05 + Vector3(0, h - 1.0 - (k % 3) * 1.3, 0), dir(k * 0.52 - 1.3), 2.8 + (k * 37 % 5) * 0.7, 0.42, k + int(sx * 9.0))
	# the portcullis, run like wax: it hangs in ropes and stands in puddles
	portcullis = Broken.new("kg_portcullis", true)
	portcullis.position = Vector3(p.x, foot + 0.9, p.y) + Basis(Vector3.UP, yaw) * Vector3(0, 0, 0.6)
	portcullis.rotation.y = yaw
	for k2 in 9:
		var x: float = -2.2 + k2 * 0.55
		var pts := PackedVector3Array()
		var radii: Array = []
		for m in 8:
			var f: float = m / 7.0
			pts.append(Vector3(x + sin(k2 * 1.7 + f * 4.0) * 0.30 * f, lerpf(6.6 - absf(x) * 0.7, -0.05, f), sin(k2 * 2.6 + f * 3.0) * 0.18 * f))
			radii.append(lerpf(0.11, 0.19, f) + (0.24 if m == 7 else 0.0) + (0.10 if m == 3 + k2 % 3 else 0.0))
		WorldProps.part(portcullis.ruin, MeshKit.tube(pts, radii, 8), K.mat("slag"))
		if k2 < 8:
			var y: float = 1.0 + (k2 * 53 % 9) * 0.45
			WorldProps.part(portcullis.ruin, MeshKit.tube(PackedVector3Array([Vector3(x + 0.05, y + 0.3, 0.02), Vector3(x + 0.27, y - 0.15, 0.1), Vector3(x + 0.5, y + 0.2, 0.02)]), [0.07, 0.12, 0.07], 6), K.mat("slag"))
		WorldProps.part(portcullis.whole, MeshKit.column([[0.0, 0.02, 0.02], [0.25, 0.07, 0.07], [6.6 - absf(x) * 0.7, 0.07, 0.07]], 6), WorldProps.mat("iron"), Vector3(x, 0, 0))
	for k3 in 6:
		WorldProps.box(portcullis.whole, Vector3(4.7, 0.12, 0.09), Vector3(0, 0.7 + k3 * 0.95, 0), WorldProps.mat("iron"), Vector3.ZERO, false, 0.0)
	WorldProps.collider(portcullis.ruin, Vector3(5.0, 7.0, 0.7), Vector3(0, 3.5, 0))
	WorldProps.collider(portcullis.whole, Vector3(5.0, 7.0, 0.4), Vector3(0, 3.5, 0))
	portcullis.centre = Vector3(0, 2.2, 0)
	portcullis.reach = 9.0
	g.add_child(portcullis)
	portcullis.mended.connect(_gate_mended)
	# beyond it, daylight and the moor road: seen, not walked
	WorldProps.collider(b, Vector3(5.4, 8.0, 0.5), Vector3(0, 4.0, -2.4))
	if GameState.flag("kg_gate"):
		_gate_open(false)
	WorldProps.plaque(g, Vector3(p.x, gy + 1.3, p.y) + Basis(Vector3.UP, yaw) * Vector3(0, 0, 2.3), "Look at the gate", func() -> String:
		if GameState.flag("kg_gate"):
			return "The portcullis hangs over your head in its slots, every bar straight, as if it had never been anything else."
		return "The inside of the great gate. The portcullis was DOWN when it melted: bars run together like candle-ends, a good hand thick at the foot. Through the gaps you can see the moor.\n---\nWhoever shut it did it from in here.", 2.6)
	# the windlass by the gate, and the clean place beside it
	var w := WorldProps.body(g, Vector3(p.x, gy, p.y) + Basis(Vector3.UP, yaw) * Vector3(5.0, 0, 3.6), yaw)
	var stone := K.panel(K.bowed(4.6, -0.35), 4.6, K.crest(4.0, 0.35, 8.0, [[4.2, 1.4, 1.2]]), 0.9, [], 0.06, 0.1)
	K.stand(w, stone, K.mat("scorched"))
	for sx2: float in [-1.0, 1.0]:
		WorldProps.box(w, Vector3(0.20, 1.35, 0.3), Vector3(1.35 + sx2 * 0.5, 0.67, 0.75), K.mat("char"))
	WorldProps.part(w, MeshKit.tube(PackedVector3Array([Vector3(0.72, 1.1, 0.75), Vector3(1.35, 1.07, 0.75), Vector3(1.98, 1.1, 0.75)]), [0.15, 0.18, 0.15], 10), K.mat("char"))
	WorldProps.part(w, MeshKit.ring(0.46, 0.46, Vector2(0.04, 0.04), 20, 6), K.mat("slag"), Vector3(0.70, 1.1, 0.75), Vector3.ONE, Vector3(0, 0, PI * 0.5))
	for k4 in 3:
		WorldProps.part(w, MeshKit.tube(PackedVector3Array([Vector3(0.70, 1.1 - cos(k4 * 1.05) * 0.46, 0.75 - sin(k4 * 1.05) * 0.46), Vector3(0.70, 1.1 + cos(k4 * 1.05) * 0.46, 0.75 + sin(k4 * 1.05) * 0.46)]), [0.03, 0.03], 5), K.mat("slag"))
	# her shape: the fire went round it. She stood at the wheel with her back to the yard, hair flying.
	_clean_shape(w)
	var here: Vector3 = w.position + Basis(Vector3.UP, yaw) * Vector3(0, 0, 1.55)
	here.y = g.height_at(here.x, here.z)
	g.spots["Gate"] = [here, yaw + PI]
	for sx3: float in [-1.0, 1.0]:
		var sole := _stain(w, 1, Vector2(0.21, 0.40), Vector3(sx3 * 0.14, g.height_at(here.x, here.z) - gy + 0.050, 1.55), Color(0.80, 0.74, 0.64), 1.0)
		sole.rotation.y = sx3 * 0.12
		sole.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_stain(w, 0, Vector2(4.6, 3.9), Vector3(0, g.height_at(here.x, here.z) - gy + 0.035, 1.45), Color(0.10, 0.09, 0.10), 0.95)
	WorldProps.plaque(w, Vector3(0.2, 1.3, 0.75), "Look at the wall", func() -> String:
		var t := "The wall behind the gate's windlass is black from end to end, and in the middle of the black there is a clean place, the shape of somebody standing. Arms out to the wheel. Hair every which way. The fire went round.\n---\nOn the flags under it, two clean boot-prints, side by side."
		if KeepWatch.step() >= KeepWatch.LAST:
			return t + "\n---\nThey are the size of yours. Lots of people have feet that size. Flick has said so twice."
		return t + "\n---\nFlick: \"Soldier's boots. Bit big for her, I'd say - see how they turned in at the heel?\"", 2.0)


## Something left on the flags: a cloud of soot (kind 0) or a boot-print with its toe toward the wall (kind 1).
func _stain(w: Node3D, kind: int, size: Vector2, at: Vector3, ink: Color, strength: float) -> MeshInstance3D:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/burntkeep_soot.gdshader")
	m.set_shader_parameter("mode", kind)
	m.set_shader_parameter("ink", ink)
	m.set_shader_parameter("strength", strength)
	m.render_priority = kind
	var q := PlaneMesh.new()
	q.size = size
	var mi := WorldProps.part(w, q, m, at)
	mi.set_meta("nobake", true)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## A pale silhouette on black stone, hardly thicker than paint.
func _clean_shape(w: Node3D) -> void:
	var clean: ShaderMaterial = K.mat("clean")
	var z := 0.20
	var flat := func(pts: Array, wide: Array) -> void:
		var line := PackedVector3Array()
		var r: Array = []
		for i in pts.size():
			line.append(Vector3((pts[i] as Vector2).x, (pts[i] as Vector2).y, z))
			r.append(Vector2(float(wide[i]), 0.02))
		var mi := WorldProps.part(w, MeshKit.tube(line, r, 8, Vector3.RIGHT), clean)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for sx: float in [-1.0, 1.0]:
		flat.call([Vector2(sx * 0.15, 0.02), Vector2(sx * 0.14, 0.5), Vector2(sx * 0.09, 0.95)], [0.10, 0.085, 0.11])
	# both arms out to the wheel
	flat.call([Vector2(0.14, 1.42), Vector2(0.36, 1.30), Vector2(0.62, 1.30)], [0.075, 0.06, 0.05])
	flat.call([Vector2(-0.12, 1.42), Vector2(0.10, 1.18), Vector2(0.60, 1.08)], [0.075, 0.06, 0.05])
	flat.call([Vector2(0, 0.62), Vector2(0, 1.02), Vector2(0, 1.38), Vector2(0, 1.52)], [0.29, 0.19, 0.23, 0.07])
	# her head, and a great deal of hair, blowing back from the gate
	for h: Array in [[Vector2(0.02, 1.68), Vector2(0.14, 0.16)], [Vector2(-0.05, 1.70), Vector2(0.20, 0.21)], [Vector2(-0.16, 1.62), Vector2(0.18, 0.20)]]:
		var lump := WorldProps.part(w, WorldProps.ball(), clean, Vector3((h[0] as Vector2).x, (h[0] as Vector2).y, z), Vector3((h[1] as Vector2).x, (h[1] as Vector2).y, 0.02))
		lump.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for k in 8:
		var a: float = lerpf(0.15, -0.95, k / 7.0)
		var from := Vector2(-0.10, 1.80 - k * 0.055)
		var o := Vector2(-cos(a), sin(a))
		var up := Vector2(0.0, 1.0)
		var ln: float = 0.42 + 0.14 * absf(sin(k * 1.9))
		flat.call([from, from + o * ln * 0.45 + up * 0.05, from + o * ln * 0.8 - up * 0.02, from + o * ln + up * (0.05 + 0.03 * sin(k * 2.0))], [0.10, 0.075, 0.045, 0.006])


func _gate_mended(on: bool) -> void:
	if not on or GameState.flag("kg_gate"):
		return
	GameState.flags["kg_gate"] = true
	g.say("The bars remember which way is up. They pull themselves out of the puddle one at a time, ringing, and stand in a row like people caught slouching.\n---\nAnd then, because it was only ever waiting to be asked by the right pair of hands, the whole thing goes rattling up into the dark.\n---\nFlick: \"You just un-shut it. ...I don't know why I said it like that. You just OPENED it.\"")
	_gate_open(true)
	GameState.save_game()


func _gate_open(slowly: bool) -> void:
	if not slowly:
		portcullis.on = true
	portcullis.whole.position.y = 0.0
	if slowly:
		var tw := g.create_tween()
		tw.tween_interval(0.6)
		tw.tween_callback(func() -> void: Sfx.play("stone", -4.0, 0.7))
		tw.tween_property(portcullis.whole, "position:y", 5.6, 2.2).set_trans(Tween.TRANS_SINE)
	else:
		portcullis.whole.position.y = 5.6
	var p: Vector2 = L.on_curtain(GATE_A, 0.3)
	g.gate_exit(Vector3(p.x, g.height_at(L.GATE.x, L.GATE.y), p.y), 1.5)


# ---------------------------------------------------------------- towers on the curtain

func _round_tower(a: float, floor_y: float, r: float, inward: float, crest_: Callable, material: String = "wall") -> Array:
	var p: Vector2 = L.on_curtain(a, inward)
	var foot: float = g.height_at(p.x, p.y) - 1.4
	var b := WorldProps.body(g, Vector3(p.x, foot, p.y), a)
	K.stand(b, K.panel(K.circle(r), TAU * r, func(s: float) -> float: return maxf(0.2, floor_y - foot + float(crest_.call(s / r))), 0.7, [], 0.14, 0.7), K.mat(material))
	WorldProps.cyl(b, r - 0.1, floor_y - foot)
	WorldProps.part(b, MeshKit.column([[floor_y - foot - 0.3, r - 0.1, r - 0.1], [floor_y - foot, r - 0.12, r - 0.12]], 26), K.mat("flag"))
	return [b, foot]


## Where the whistler stands. (Bearings on a tower are its own: 0 looks out over the moor, PI into the ward.)
func _west_tower() -> void:
	var made: Array = _round_tower(WEST_A, WEST_Y + 0.05, 4.7, 0.3, func(a: float) -> float:
		var out: float = absf(angle_difference(a, 0.0))
		return (1.15 + K.rnd(a * 9.0, 4.0) * 1.1) if out < 1.25 else -0.02)
	var b: StaticBody3D = made[0]
	var y: float = WEST_Y + 0.05 - float(made[1])
	K.stool(b, Vector3(1.9, y, -0.6))
	WorldProps.part(b, MeshKit.column([[0.0, 0.10, 0.10], [0.10, 0.17, 0.17], [0.09, 0.14, 0.14]], 12), K.mat("rust"), Vector3(1.9, y + 0.48, -0.6))
	K.beam(b, Vector3(-3.6, y + 0.1, -1.2), Vector3(-1.6, y + 0.3, -3.7), 0.2)
	for k in 3:
		K.beam(b, Vector3(-3.4 + k * 0.6, y, 1.9 + k * 0.4), Vector3(-3.0 + k * 0.7, y + 2.6 - k * 0.5, 2.7), 0.12, false)
	# a ladder of a stair down again: rubble on the ward side, for whoever would rather not jump
	var c: Vector2 = L.on_curtain(WEST_A, 6.6)
	K.heap(g, c.x, c.y, 2.6, 2.0)
	var at: Vector3 = b.position + b.basis * Vector3(0.6, 0, 2.4)
	at.y = WEST_Y + 0.05
	g.spots["Perrin"] = [at, WEST_A]
	g.west = b.position + Vector3(0, y, 0)


func _bell_tower() -> void:
	var made: Array = _round_tower(BELL_A, BELL_Y, 4.3, -0.2, func(a: float) -> float:
		var inn: float = absf(angle_difference(a, PI))
		return -0.02 if inn > 0.9 and inn < 2.0 else 1.1 + K.rnd(a * 11.0, 14.0) * 1.2, "wall_dark")
	var b: StaticBody3D = made[0]
	var y: float = BELL_Y - float(made[1])
	# steps up to it from the walk on both sides
	for s: float in [-1.0, 1.0]:
		var pts := PackedVector3Array()
		for k in 9:
			var q: Vector2 = L.on_curtain(BELL_A + s * lerpf(0.082, 0.034, k / 8.0), 0.2)
			pts.append(Vector3(q.x, lerpf(WALK + 0.03, BELL_Y + 0.02, minf(1.0, k / 5.0)), q.y))
		var st := WorldProps.body(g, Vector3.ZERO)
		K.steps(st, pts, 3.0, WALK - 0.4)
	# four posts and a cracked bell on the floor between them
	for k2 in 4:
		var o: Vector3 = dir(PI * 0.25 + k2 * PI * 0.5) * 2.6
		K.beam(b, o + Vector3(0, y - 0.2, 0), o * 0.92 + Vector3(0, y + 4.6 - k2 * 0.9, 0), 0.2)
	WorldProps.part(b, MeshKit.column([[0.0, 0.95, 0.95], [0.12, 0.90, 0.90], [0.5, 0.62, 0.62], [0.95, 0.50, 0.50], [1.15, 0.2, 0.2], [1.2, 0.05, 0.05]], 20), K.mat("bronze"), Vector3(0.5, y + 0.05, 0.3), Vector3.ONE, Vector3(0.32, 0, 0.18))
	WorldProps.cyl(b, 0.8, 1.1, Vector3(0.5, y, 0.3))
	WorldProps.plaque(b, Vector3(0.5, y + 1.0, 0.3), "Look at the bell", "The watch bell, where it came down. The mouth of it has slumped shut, like somebody who has decided not to say.", 1.8)
	var c := WorldCache.new("kg_bell", true, 0, "Behind the bell, where the ringer kept his dinner.")
	c.position = b.position + b.basis * Vector3(-2.1, y, 0.2)
	c.rotation.y = BELL_A + PI - 0.6
	g.add_child(c)
	g.bell = b.position + Vector3(0, y, 0)
	# the missing piece of the wall-walk
	var a0 := 2.088
	var a1 := 2.232
	var mid: Vector2 = L.on_curtain((a0 + a1) * 0.5)
	span = Broken.new("kg_span")
	span.position = Vector3(mid.x, WALK, mid.y)
	var pts2 := PackedVector3Array()
	var sides := PackedVector3Array()
	var n := 9
	for k3 in n + 1:
		var a: float = lerpf(a0, a1, float(k3) / n)
		var e: Array = (_curtain_at(WALK, 0.0) as Callable).call(a)
		var q2: Vector3 = (e[0] as Vector3)
		q2.y = WALK + sin(float(k3) / n * PI) * 0.5
		pts2.append(q2 - span.position)
		sides.append(e[1])
		if k3 < n:
			var am: float = lerpf(a0, a1, (k3 + 0.5) / n)
			var cm: Vector2 = L.on_curtain(am)
			var fy: float = WALK + sin((k3 + 0.5) / n * PI) * 0.5
			WorldProps.box(span.whole, Vector3(1.72, 0.9, 2.5), Vector3(cm.x, fy - 0.45, cm.y) - span.position, K.mat("block"), Vector3(0, am, 0), false, 0.05)
			WorldProps.box(span.whole, Vector3(1.6, 0.9 + (k3 % 2) * 0.7, 0.5), Vector3(cm.x, fy + 0.4 + (k3 % 2) * 0.3, cm.y) + dir(am) * 1.4 - span.position, K.mat("block"), Vector3(0, am, 0), false, 0.06)
	span.whole.add_child(NestwoodVillage.strip_shape(pts2, sides, 1.3))
	for k4 in 7:
		var am2: float = lerpf(a0, a1, (k4 + 0.5) / 7.0)
		var gm: Vector2 = L.on_curtain(am2, 3.0 + (k4 % 3))
		WorldProps.box(span.ruin, Vector3(1.4, 0.8, 1.2), Vector3(gm.x, g.height_at(gm.x, gm.y) + 0.25, gm.y) - span.position, K.mat("block"), Vector3(k4 * 0.7, k4 * 1.3, k4 * 0.4), false, 0.12)
	span.centre = Vector3(0, 0.3, 0)
	span.reach = 15.0
	g.add_child(span)
	var edge: Vector2 = L.on_curtain(2.06, 0.9)
	WorldProps.plaque(g, Vector3(edge.x, WALK + 1.0, edge.y), "Look along the wall", func() -> String:
		if span.on:
			return "The walk runs on to the bell tower, every stone of it back where some mason left it."
		return "Fourteen paces of wall-walk, gone. The bell tower on the other side looks at you over the gap. You could glide it if it were lower. It is not lower.\n---\nFlick: \"All the bits are down there in the grass. Every one. It's just - in the wrong order.\"", 2.2)


# ---------------------------------------------------------------- the inner wall and its gate

func _inner_at(a: float) -> Array:
	var p: Vector2 = L.on_inner(a)
	var out: Vector2 = L.on_inner(a, -2.6)
	var foot: float = minf(g.height_at(p.x, p.y), g.height_at(out.x, out.y)) - 0.9
	var even: float = smoothstep(0.11, 0.30, absf(angle_difference(a, 0.0))) * smoothstep(0.06, 0.20, absf(angle_difference(a, POSTERN_A)))      # level where it meets a gate
	var top: float = HIGH_WALK + K.rnd(a * 24.0, 60.0) * 0.8 * even - 1.9 * (1.0 - smoothstep(0.0, 0.16, absf(a - 1.62)))
	return [Vector3(p.x, foot, p.y), Vector3(sin(a), 0, cos(a)), top - foot]


func _inner_wall() -> void:
	var pa: float = TAU + POSTERN_A
	for s: Array in [[0.108, 2.62], [2.62, 3.72], [3.72, pa - 0.060], [pa + 0.060, TAU - 0.108]]:
		var b := WorldProps.body(g, Vector3.ZERO)
		var hidden: bool = float(s[0]) == 2.62            # behind the hall nobody walks
		K.stand(b, K.ring_wall(_inner_at, s[0], s[1], 45.0, THICK, 0.0 if hidden else 1.0), K.mat("wall"))
		var n: int = int((float(s[1]) - float(s[0])) * 45.0 / 2.6)
		for k in n:
			var a: float = lerpf(s[0], s[1], (k + 0.5) / n)
			var e: Array = _inner_at(a)
			var top: Vector3 = (e[0] as Vector3) + Vector3(0, e[2], 0)
			if K.rnd(k * 13.0, float(s[0]) * 31.0) > -0.10:
				WorldProps.box(b, Vector3(1.2, 1.4 + K.rnd(k * 7.0, 9.0), 0.7), top + (e[1] as Vector3) * 1.35 + Vector3(0, 0.8, 0), K.mat("block"), Vector3(K.rnd(k * 3.0) * 0.2, a, K.rnd(k * 5.0) * 0.16), false, 0.09)
			if k % 3 == 0:
				var side: float = 1.0 if k % 2 == 0 else -1.0
				K.run(b, top + (e[1] as Vector3) * 1.72 * side + Vector3(0, -0.2, 0), (e[1] as Vector3) * side, 2.0 + 3.0 * absf(K.rnd(k * 9.0, 28.0)) * 2.0, 0.34 + 0.25 * absf(K.rnd(k * 4.0, 5.0)), k)
	# up on to it, from inside
	var pts := PackedVector3Array()
	var n2 := 26
	for k2 in n2 + 6:
		var a2: float = lerpf(0.66, 0.98, float(k2) / n2)
		var q: Vector2 = L.on_inner(a2, THICK * 0.5 + lerpf(1.3, 0.9, smoothstep(0.8, 1.05, float(k2) / n2)))
		pts.append(Vector3(q.x, 0, q.y))
	var e3: Array = _inner_at(0.98)
	var y0: float = g.height_at(pts[0].x, pts[0].z)
	for k3 in pts.size():
		pts[k3].y = lerpf(y0, (e3[0] as Vector3).y + float(e3[2]) + 0.02, minf(1.0, float(k3) / (n2 - 1)))
	var sb := WorldProps.body(g, Vector3.ZERO)
	K.steps(sb, pts, 1.9, L.TERRACE - 0.8)
	g.stairs.append(pts)
	_postern(pa)


## The little door from the inner ward down into the garden, bolted on this side.
func _postern(a: float) -> void:
	var p: Vector2 = L.on_inner(a)
	var y: float = g.height_at(p.x, p.y)
	var b := WorldProps.body(g, Vector3(p.x, y - 1.4, p.y), a)
	var e: Array = _inner_at(a)
	var tall: float = (e[0] as Vector3).y + float(e[2]) - y + 1.4
	K.stand(b, K.panel(K.straight(6.2), 6.2, K.crest(tall, 0.05, 1.0), 3.2, [[3.1, 1.25, 1.0, 3.7, 0.9]], 0.10, 0.1), K.mat("wall"))
	var door := AnimatableBody3D.new()
	door.sync_to_physics = false
	door.position = b.position + b.basis * Vector3(-1.2, 1.35, -0.9)
	door.rotation.y = a
	g.add_child(door)
	WorldProps.box(door, Vector3(2.4, 3.2, 0.16), Vector3(1.2, 1.5, 0), K.mat("char"))
	for hy: float in [0.6, 2.3]:
		WorldProps.box(door, Vector3(2.2, 0.14, 0.06), Vector3(1.2, hy, -0.10), K.mat("rust"), Vector3.ZERO, false)
	var inside: Vector3 = b.position + b.basis * Vector3(0, 2.4, -1.7)
	var it := Interactable.new("Draw the bolts", 2.2)
	it.position = inside
	g.add_child(it)
	it.action = func() -> void:
		GameState.flags["kg_garden_door"] = true
		it.enabled = false
		Sfx.play("stone", -6.0, 1.4)
		g.create_tween().tween_property(door, "rotation:y", a - 1.55, 0.9).set_trans(Tween.TRANS_SINE)
		g.say("Two bolts and a stiff hinge, and you are looking down into the garden.")
		GameState.save_game()
	var outer := WorldProps.plaque(g, b.position + b.basis * Vector3(0, 2.4, 1.6), "Try the little door", func() -> String:
		return "It stands open, on to the inner ward." if GameState.flag("kg_garden_door") else "Bolted, on the inner side. Top and bottom.", 1.9)
	if GameState.flag("kg_garden_door"):
		door.rotation.y = a - 1.55
		it.enabled = false
		outer.enabled = false


## A drop-gate of oak and iron, too thick for ash to find a way through. It hangs on a plate in the ward below.
func _inner_gate() -> void:
	var p: Vector2 = L.on_inner(0.0)
	var y: float = g.height_at(0, p.y)
	var b := WorldProps.body(g, Vector3(0, y - 1.4, p.y))
	K.stand(b, K.panel(K.straight(9.6), 9.6, K.crest(HIGH_WALK - y + 1.4, 0.05, 6.0), 3.4, [[4.8, 1.9, 0.0, 4.6, 1.5]], 0.12, 0.2), K.mat("wall"))
	for sx: float in [-1.0, 1.0]:
		var foot: float = g.height_at(sx * 5.4, p.y + 1.6) - 1.0
		var t := WorldProps.body(g, Vector3(sx * 5.2, foot, p.y + 0.9))
		K.stand(t, K.panel(K.circle(2.5), TAU * 2.5, func(s: float) -> float:
			var up: float = 1.0 - smoothstep(0.8, 1.2, absf(angle_difference(s / 2.5, 0.0)))
			return HIGH_WALK - foot - 0.04 + (2.4 + K.rnd(s * 4.0, 9.0 + sx) * 1.4) * up, 0.8, [[0.9, 0.28, 6.2, 7.3, 0.3]], 0.14, 0.5), K.mat("wall"))
		WorldProps.cyl(t, 2.4, HIGH_WALK - foot)
		WorldProps.part(t, MeshKit.column([[HIGH_WALK - foot - 0.2, 2.5, 2.5], [HIGH_WALK - foot, 2.45, 2.45]], 18), K.mat("flag"))
		for k in 3:
			K.run(t, dir(k * 1.1 - 0.4) * 2.85 + Vector3(0, HIGH_WALK - foot - k, 0), dir(k * 1.1 - 0.4), 3.0 + k, 0.4, k + 40)
	inner_gate = AnimatableBody3D.new()
	inner_gate.sync_to_physics = false
	inner_gate.position = Vector3(0, y - 0.15, p.y + 0.2)
	g.add_child(inner_gate)
	for k2 in 7:
		WorldProps.box(inner_gate, Vector3(0.58, 5.2, 0.24), Vector3(-1.8 + k2 * 0.6, 2.6, 0), K.mat("char"), Vector3(0, 0, sin(k2 * 2.0) * 0.006), false, 0.03)
	for hy: float in [0.7, 2.2, 3.7]:
		WorldProps.box(inner_gate, Vector3(4.2, 0.2, 0.09), Vector3(0, hy, 0.15), K.mat("rust"), Vector3.ZERO, false)
	WorldProps.collider(inner_gate, Vector3(4.4, 5.3, 0.34), Vector3(0, 2.65, 0))
	# the plate, and the chain that goes up over the gate from it
	var at := Vector2(-12.5, 23.0)
	plate = EggPlate.new(1.0)
	plate.position = Vector3(at.x, g.height_at(at.x, at.y) + 0.03, at.y)
	g.add_child(plate)
	plate.changed.connect(_plate_moved)
	var post := WorldProps.body(g, WorldProps.gnd(g, at.x - 1.9, at.y - 1.0), 0.6)
	WorldProps.box(post, Vector3(0.5, 3.4, 0.5), Vector3(0, 1.4, 0), K.mat("block"), Vector3(0.04, 0, -0.05))
	WorldProps.part(post, MeshKit.ring(0.34, 0.34, Vector2(0.07, 0.07), 16, 6), K.mat("rust"), Vector3(0, 3.0, 0.2), Vector3.ONE, Vector3(0, 0.5, PI * 0.5))
	var from: Vector3 = post.position + Vector3(0, 3.0, 0)
	var to := Vector3(-3.0, y + 6.4, p.y + 2.0)
	for k3 in 72:
		var f: float = k3 / 71.0
		WorldProps.part(post, WorldProps.mesh("keep_link", func() -> Mesh: return MeshKit.ring(0.10, 0.2, Vector2(0.032, 0.032), 10, 5)), K.mat("rust"), post.basis.inverse() * (from.lerp(to, f) - Vector3(0, sin(f * PI) * 1.1, 0) - post.position), Vector3(1, 1, 1.25), Vector3(0.2, atan2(to.x - from.x, to.z - from.z) - 0.6, (k3 % 2) * PI * 0.5))
	WorldProps.plaque(post, Vector3(0.5, 1.4, 0.6), "Read the post", func() -> String:
		var t := "Chalked on the post, under a hundred years of soot, in capitals:\n\nSOMEBODY STANDS HERE OR IT COMES DOWN. NOT YOU, PERRIN."
		return t if GameState.flag("kg_inner") else t + "\n---\nFlick: \"So one of us stands on the plate and the other goes through the gate. I weigh as much as a biscuit. ...What? Why are you looking at your bag?\"", 2.0)
	# inside: the pawl that holds it up for good
	var w := WorldProps.body(g, Vector3(-4.6, g.height_at(-4.6, p.y - 4.2), p.y - 4.2), 0.5)
	for sx2: float in [-1.0, 1.0]:
		WorldProps.box(w, Vector3(0.2, 1.5, 0.3), Vector3(sx2 * 0.7, 0.75, 0), K.mat("char"))
	WorldProps.part(w, MeshKit.tube(PackedVector3Array([Vector3(-0.9, 1.15, 0), Vector3(0.9, 1.15, 0)]), [0.2, 0.2], 10), K.mat("char"))
	WorldProps.part(w, MeshKit.ring(0.55, 0.55, Vector2(0.05, 0.05), 18, 6), K.mat("rust"), Vector3(0.95, 1.15, 0), Vector3.ONE, Vector3(0, 0, PI * 0.5))
	var pawl := Interactable.new("Drop the pawl", 2.2)
	pawl.position = Vector3(0, 1.1, 0.2)
	w.add_child(pawl)
	pawl.action = func() -> void:
		GameState.flags["kg_inner"] = true
		pawl.enabled = false
		Sfx.play("block", -5.0, 0.7)
		_move_gate(true)
		g.say("The pawl drops into the wheel with a clank that goes all the way round the ward and comes back. The gate will stay up now, whoever stands wherever they like.")
		GameState.save_game()
	if GameState.flag("kg_inner"):
		pawl.enabled = false
		inner_gate.position.y += 4.6
		gate_up = true
	g.spots["plate"] = [plate.position, 0.0]


func _plate_moved(down: bool) -> void:
	if not GameState.flag("kg_inner"):
		_move_gate(down)


func _move_gate(up: bool) -> void:
	if gate_up == up:
		return
	gate_up = up
	var y: float = g.height_at(0, L.on_inner(0.0).y) - 0.15
	Sfx.play("stone", -5.0, 0.9 if up else 1.2)
	var tw := g.create_tween()
	tw.tween_property(inner_gate, "position:y", y + (4.6 if up else 0.0), 1.1 if up else 0.7).set_trans(Tween.TRANS_SINE)


# ---------------------------------------------------------------- the great hall

func _hall() -> void:
	var y: float = L.TERRACE
	var z0: float = L.DOOR.y - 1.0
	portal_body = WorldProps.body(g, Vector3(0, y - 1.0, z0))
	var wide := 40.0
	var top := func(s: float) -> float:
		var x: float = s - wide * 0.5
		var gable: float = 7.5 * maxf(0.0, 1.0 - absf(x) / 8.5)
		var fallen: float = 5.0 * smoothstep(9.0, 16.0, x) + 2.5 * smoothstep(-13.0, -18.0, x)
		return 13.4 + gable - fallen + K.rnd(s * 3.2, 77.0) * 1.7 + floorf(K.rnd(floorf(s / 1.2) * 7.0, 3.0) * 3.0) * 0.5
	var holes: Array = [[20.0, 2.6, 0.0, 6.2, 2.4]]
	for x2: float in [-15.2, -9.6, 9.6, 15.2]:
		holes.append([20.0 + x2, 1.15, 3.6, 7.4 if absf(x2) < 12.0 else 6.4, 1.9])
	holes.append([20.0, 1.7, 11.2, 13.4, 2.6])
	K.stand(portal_body, K.panel(K.bowed(wide, 1.4), wide, top, 1.8, holes.slice(0, 5), 0.12, 0.35), K.mat("wall_dark"))
	# (the rose over the door is a ring laid against the gable, not a hole: the hall behind it is shut)
	var rose := Vector3(0, 13.2, 2.45)
	WorldProps.part(portal_body, MeshKit.ring(2.3, 2.3, Vector2(0.34, 0.34), 36, 8), K.mat("block"), rose, Vector3.ONE, Vector3(PI * 0.5, 0, 0))
	WorldProps.part(portal_body, MeshKit.column([[0.0, 2.1, 2.1], [0.05, 2.1, 2.1]], 30), K.mat("dark"), rose - Vector3(0, 0, 0.05), Vector3.ONE, Vector3(PI * 0.5, 0, 0))
	for k in 8:
		var a: float = TAU * k / 8.0
		WorldProps.part(portal_body, MeshKit.tube(PackedVector3Array([rose, rose + Vector3(cos(a), sin(a), 0) * 2.2]), [0.10, 0.13], 6), K.mat("block"))
	# buttresses with a lean on them, and the shoulders of the portal
	for x3: float in [-18.6, -12.4, -6.4, 6.4, 12.4, 18.6]:
		var zf: float = 1.4 * (1.0 - pow(x3 / 20.0, 2.0)) + 1.2
		var h: float = 9.6 - absf(x3) * 0.12 - (3.0 if x3 > 15.0 else 0.0)
		WorldProps.part(portal_body, MeshKit.tube(PackedVector3Array([Vector3(x3, 0, zf + 0.9), Vector3(x3, 1.8, zf + 0.65), Vector3(x3 + 0.1, h * 0.7, zf + 0.2), Vector3(x3, h, zf - 0.4)]), [Vector2(1.05, 1.25), Vector2(0.85, 1.0), Vector2(0.75, 0.8), Vector2(0.45, 0.4)], 8), K.mat("block"))
		WorldProps.collider(portal_body, Vector3(1.6, 6.0, 1.8), Vector3(x3, 3.0, zf + 0.55))
	for k2 in 4:
		var r: float = 2.75 + k2 * 0.33
		var arch := PackedVector3Array([Vector3(-r, 0.2, 2.2 + k2 * 0.24)])
		var fat: Array = [0.24]
		for m in 13:
			var u: float = -1.0 + m / 6.0
			arch.append(Vector3(u * r, 6.2 + (2.4 + k2 * 0.33) * (1.0 - pow(absf(u), 1.8)), 2.2 + k2 * 0.24))
			fat.append(0.24)
		arch.append(Vector3(r, 0.2, 2.2 + k2 * 0.24))
		fat.append(0.24)
		WorldProps.part(portal_body, MeshKit.tube(arch, fat, 8, Vector3.BACK), K.mat("bronze" if k2 == 3 else "block"))
	for sx: float in [-1.0, 1.0]:
		WorldProps.collider(portal_body, Vector3(1.5, 7.0, 1.4), Vector3(sx * 3.4, 3.5, 2.5))
		for k3 in 5:
			K.run(portal_body, Vector3(sx * (4.4 + k3 * 2.9), 9.2 + sin(k3 * 2.0 + sx) * 1.6 - k3 * 0.5, 2.3 - k3 * 0.24), Vector3(0, 0, 1), 2.6 + 2.0 * absf(sin(k3 * 3.0 + sx)), 0.42, k3 + 60)
	# the mass of the hall behind: walls going back into the ring wall, a roof that came down and set
	var back := WorldProps.body(g, Vector3(0, y - 1.0, z0 - 11.0))
	for sx2: float in [-1.0, 1.0]:
		K.stand(back, K.panel(KeepDrain._line(Vector3(sx2 * 19.0, 0, 11.0), Vector3(sx2 * 17.6, 0, -10.6)), 21.6, K.crest(9.4, 0.5, sx2 * 3.0, [[8.0, 3.0, 1.4]]), 1.5, [], 0.14, 0.3), K.mat("wall_dark"))
	WorldProps.collider(back, Vector3(36.5, 9.6, 18.6), Vector3(0, 4.8, -0.4))
	var roof := WorldProps.mesh("keep_roof", func() -> Mesh: return MeshKit.blob(77, 0.16, 1.4, 0.8))
	WorldProps.part(back, roof, K.mat("glaze"), Vector3(-2, 8.6, -1.0), Vector3(19.0, 2.6, 9.6))
	WorldProps.collider(back, Vector3(22.0, 2.0, 11.0), Vector3(-2, 9.8, -1.0))
	for k4 in 9:
		K.beam(back, Vector3(-15.0 + k4 * 3.7, 9.0, 8.6 - (k4 % 3)), Vector3(-13.5 + k4 * 3.5, 10.4 + (k4 * 29 % 7) * 0.6, -4.0 + (k4 % 4) * 2.0), 0.3, false)
	for x4: float in [-15.2, -9.6, 9.6, 15.2]:
		WorldProps.part(portal_body, MeshKit.round_box(Vector3(3.0, 7.0, 0.1), 0.02, 0.0), K.mat("dark"), Vector3(x4, 6.4, -0.75))
		WorldProps.collider(portal_body, Vector3(3.0, 7.5, 0.3), Vector3(x4, 6.4, -0.6))
	_doors(y, z0)
	_balcony()


func _doors(y: float, z0: float) -> void:
	var head := func(s: float) -> float: return 6.1 + 2.3 * (1.0 - pow(clampf(absf(1.0 - s / 2.55), 0.0, 1.0), 1.8))
	for sx: float in [-1.0, 1.0]:
		var leaf := Node3D.new()
		leaf.position = Vector3(sx * 2.58, y + 0.03, z0 + 1.3)
		g.add_child(leaf)
		leaves.append(leaf)
		var bd := AnimatableBody3D.new()
		bd.sync_to_physics = false
		leaf.add_child(bd)
		# drawn from the hinge to the middle, whichever side it hangs on
		var line := func(s: float) -> Array: return [Vector3(-sx * s, 0, 0), Vector3(0, 0, 1)]
		K.stand(bd, K.panel(line, 2.55, func(s: float) -> float: return head.call(s), 0.34, [], 0.01), K.mat("bronze"), false)
		WorldProps.collider(bd, Vector3(2.58, 8.2, 0.34), Vector3(-sx * 1.28, 4.1, 0))
		for k in 5:
			WorldProps.box(bd, Vector3(2.4, 0.16, 0.10), Vector3(-sx * 1.27, 0.7 + k * 1.35, 0.2), K.mat("bronze"), Vector3.ZERO, false)
			for m in 3:
				WorldProps.part(bd, WorldProps.ball(), WorldProps.mat("gold") if (k + m) % 4 == 0 else K.mat("bronze"), Vector3(-sx * (0.45 + m * 0.8), 0.7 + k * 1.35, 0.26), Vector3(0.10, 0.10, 0.07))
		WorldProps.part(bd, MeshKit.ring(0.34, 0.34, Vector2(0.05, 0.05), 20, 6), K.mat("rust"), Vector3(-sx * 2.1, 1.9, 0.32), Vector3.ONE, Vector3(PI * 0.5 - 0.1, 0, 0))
		for k2 in 3:
			K.run(bd, Vector3(-sx * (0.5 + k2 * 0.75), 5.9 - k2 * 0.7, 0.2), Vector3(0, 0, 1), 1.6 + k2 * 0.5, 0.16, k2 + 5, "bronze")
	var dark := WorldProps.body(g, Vector3(0, y, z0))
	for k3 in 3:
		WorldProps.box(dark, Vector3(5.4, 9.0, 0.06), Vector3(0, 4.4, -0.65 - k3 * 0.1), K.mat("dark"), Vector3.ZERO, false, 0.0)
	WorldProps.collider(dark, Vector3(5.6, 9.0, 0.4), Vector3(0, 4.5, -0.9))
	portal_light = OmniLight3D.new()
	portal_light.light_color = Color(1.0, 0.52, 0.22)
	portal_light.light_energy = 0.0
	portal_light.omni_range = 13.0
	portal_light.position = Vector3(0, y + 3.0, z0 + 0.4)
	g.add_child(portal_light)
	if GameState.flag("kg_door"):
		_leaves_open(1.0)
		portal_light.light_energy = 2.2
		g.hall_open()


func _leaves_open(k: float) -> void:
	leaves[0].rotation.y = 1.38 * k
	leaves[1].rotation.y = -1.38 * k


## The moment: nothing, then dust from the hinges, then two storeys of bronze thinking better of it.
func open_doors() -> void:
	if GameState.flag("kg_door"):
		return
	GameState.flags["kg_door"] = true
	var ember := g.get_tree().get_first_node_in_group("player") as EmberPlayer
	var main: Node = g._main()
	if ember != null:
		ember.frozen = true
		ember.velocity = Vector3.ZERO
	var rig: FollowCamera = main.get("rig") as FollowCamera if main != null else null
	var at := Vector3(0, L.TERRACE, L.DOOR.y - 1.0)
	if rig != null and ember != null:
		var d: Vector3 = at - ember.global_position
		var yaw: float = rig.yaw + angle_difference(rig.yaw, atan2(-d.x, -d.z))
		var look := g.create_tween().set_parallel()
		look.tween_property(rig, "yaw", yaw, 1.0).set_trans(Tween.TRANS_SINE)
		look.tween_property(rig, "pitch", 0.16, 1.0).set_trans(Tween.TRANS_SINE)
	await g.get_tree().create_timer(0.9).timeout
	Sfx.play("stone", -1.0, 0.5)
	for sx: float in [-1.0, 1.0]:
		var p: CPUParticles3D = FoeKit.motes(Color(0.70, 0.66, 0.64), 60, 1.4, 0.34, 2.6)
		p.position = at + Vector3(sx * 2.4, 4.0, 1.8)
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		p.emission_box_extents = Vector3(0.3, 4.0, 0.3)
		p.one_shot = true
		g.add_child(p)
		p.restart()
		g.get_tree().create_timer(6.0).timeout.connect(p.queue_free)
	await g.get_tree().create_timer(0.7).timeout
	var tw := g.create_tween()
	tw.tween_method(_leaves_open, 0.0, 0.06, 0.5).set_trans(Tween.TRANS_BACK)
	tw.tween_interval(0.5)
	tw.tween_callback(func() -> void: Sfx.play("stone", 0.0, 0.42))
	tw.tween_method(_leaves_open, 0.06, 1.0, 3.2).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(portal_light, "light_energy", 2.2, 3.0)
	await tw.finished
	Sfx.play("block", -3.0, 0.4)
	if ember != null and is_instance_valid(ember):
		ember.frozen = false
	g.say("The great door stands open. The air that comes out of it is a hundred years old, and warm.\n---\nFlick: \"Somebody left a fire on.\"")
	g.hall_open()
	g.goal()
	GameState.save_game()


## A stone balcony on the hall's front, too high to reach from anywhere but the top of the oak.
func _balcony() -> void:
	var b := WorldProps.body(g, BALCONY)
	WorldProps.part(b, MeshKit.tube(PackedVector3Array([Vector3(-3.4, -0.25, 0), Vector3(0, -0.25, 0.1), Vector3(3.4, -0.25, 0)]), [Vector2(1.5, 0.25), Vector2(1.75, 0.25), Vector2(1.4, 0.25)], 10, Vector3.BACK), K.mat("block"))
	WorldProps.collider(b, Vector3(6.9, 0.5, 3.1), Vector3(0, -0.25, 0))
	for sx: float in [-1.0, 0.0, 1.0]:
		WorldProps.part(b, MeshKit.tube(PackedVector3Array([Vector3(sx * 2.6, -0.4, 0.9), Vector3(sx * 2.6, -1.0, 0.1), Vector3(sx * 2.6, -2.2, -0.9)]), [0.32, 0.36, 0.24], 8), K.mat("block"))
	for k in 6:
		if k == 2:
			continue
		WorldProps.box(b, Vector3(0.5, 0.75 + (k % 3) * 0.16, 0.36), Vector3(-3.0 + k * 1.2, 0.36, 1.35), K.mat("block"), Vector3(0, 0, K.rnd(k * 9.0) * 0.3))
	var cage := CagedPhoenix.new("keep_balcony")
	cage.position = BALCONY + Vector3(-1.4, 0, -0.1)
	g.add_child(cage)


## What the inner ward was for: a walk of columns down each side of the way to the hall, benches, a mounting
## block, a row of straw men for the guard to practise on. Most of it has fallen on the rest of it.
func _court() -> void:
	for k in 10:
		var side: float = -1.0 if k % 2 == 0 else 1.0
		var row: int = k / 2
		var x: float = side * (10.5 + 0.35 * row)
		var z: float = -57.5 + row * 5.0
		if Vector2(x, z).distance_to(L.OAK) < 9.0 or Vector2(x, z).distance_to(L.JACKDAW) < 7.0:
			continue
		var h: float = [5.6, 3.1, 1.3, 4.6, 5.4, 0.8, 5.7, 2.2, 3.9, 5.2][k]
		var b := WorldProps.body(g, WorldProps.gnd(g, x, z) - Vector3(0, 0.15, 0), k * 1.3)
		b.rotation.z = K.rnd(k * 17.0, 3.0) * 0.12
		WorldProps.part(b, MeshKit.round_box(Vector3(1.5, 0.5, 1.5), 0.08, 0.06, k), K.mat("block"), Vector3(0, 0.2, 0))
		WorldProps.part(b, MeshKit.column([[0.4, 0.62, 0.62], [0.6, 0.48, 0.48], [h * 0.6, 0.45, 0.46], [h - 0.1, 0.40, 0.42], [h + 0.25, 0.22, 0.34], [h + 0.32, 0.05, 0.1]], 12), K.mat("block"))
		if h > 5.0:
			WorldProps.part(b, MeshKit.column([[h - 0.2, 0.42, 0.42], [h + 0.25, 0.72, 0.72], [h + 0.5, 0.74, 0.70]], 12), K.mat("block"))
		else:
			for m in 3:
				var o: Vector3 = dir(k * 2.1 + m * 0.34) * (1.9 + m * 1.15)
				WorldProps.part(b, MeshKit.tube(PackedVector3Array([o - dir(k * 2.1 + 0.3) * 0.5, o + dir(k * 2.1 + 0.3) * 0.5]), [0.44, 0.42], 11), K.mat("block"), Vector3(0, 0.45, 0))
				WorldProps.collider(b, Vector3(0.9, 0.8, 0.9), o + Vector3(0, 0.45, 0))
		K.run(b, dir(k * 0.9) * 0.46 + Vector3(0, h - 0.3, 0), dir(k * 0.9), minf(h - 0.6, 1.7), 0.17, k + 7)
		WorldProps.cyl(b, 0.52, h)
	for k2 in 4:
		var a: float = 1.35 + k2 * 0.12
		var q: Vector2 = L.on_inner(a, 9.0)
		var d := WorldProps.body(g, WorldProps.gnd(g, q.x, q.y), a + PI)
		d.rotation.x = [0.0, 0.18, -0.10, 1.35][k2]
		WorldProps.part(d, MeshKit.column([[-0.3, 0.07, 0.07], [1.9, 0.06, 0.06]], 7), K.mat("char"))
		WorldProps.part(d, MeshKit.tube(PackedVector3Array([Vector3(-0.75, 1.45, 0), Vector3(0, 1.42, 0), Vector3(0.75, 1.47, 0)]), [0.05, 0.055, 0.04], 6), K.mat("char"))
		WorldProps.part(d, MeshKit.blob(k2 + 3, 0.16, 1.8), K.mat("ash" if k2 % 2 else "hedge"), Vector3(0, 1.15, 0), Vector3(0.28, 0.44, 0.24))
		WorldProps.part(d, MeshKit.blob(k2 + 9, 0.12, 1.8), K.mat("hedge"), Vector3(0, 1.85, 0), Vector3(0.17, 0.2, 0.17))
		if k2 < 3:
			WorldProps.cyl(d, 0.28, 1.8)
	WorldProps.plaque(g, WorldProps.gnd(g, L.on_inner(1.47, 10.6).x, L.on_inner(1.47, 10.6).y) + Vector3(0, 1.0, 0), "Look at the straw men", "Straw men, for sword practice. One has a paper pinned to it that has somehow not burned: \"THIS ONE IS THE SERGEANT.\" It has had a great deal more practice than the others.", 2.6)
	for h2: Array in [[-31.0, -52.0, 2.6, 1.5], [33.0, -58.0, 2.3, 1.3], [13.0, -9.0, 1.8, 1.0], [-17.0, -7.0, 2.0, 1.2], [-36.0, -40.0, 1.6, 0.9], [27.0, -30.0, 1.4, 0.8]]:
		K.heap(g, h2[0], h2[1], h2[2], h2[3])
	for k3 in 12:
		var a2: float = k3 * 2.399
		var p: Vector2 = L.INNER + Vector2(sin(a2), cos(a2)) * (22.0 + fposmod(k3 * 5.3, 18.0))
		if p.y > -60.0 and p.distance_to(L.OAK) > 8.0 and p.distance_to(L.JACKDAW) > 7.0:
			K.drift(g, p.x, p.y, 1.8 + fposmod(k3 * 0.7, 1.6), 0.4, a2)
	var fallen := WorldProps.body(g, WorldProps.gnd(g, 25.0, -20.0), 0.8)
	K.beam(fallen, Vector3(-4.5, 0.3, 0), Vector3(3.5, 1.6, 0.6), 0.34)
	K.beam(fallen, Vector3(-1.5, 0.2, -2.0), Vector3(1.8, 0.9, 2.6), 0.26)


# ---------------------------------------------------------------- the burnt oak

func _oak() -> void:
	var c: Vector3 = WorldProps.gnd(g, L.OAK.x, L.OAK.y)
	var b := WorldProps.body(g, c - Vector3(0, 0.8, 0))
	var oak: ShaderMaterial = K.mat("oak")
	# two trunks grown into one, with a slow twist
	for k in 2:
		var pts := PackedVector3Array()
		var radii: Array = []
		for m in 14:
			var f: float = m / 13.0
			var a: float = k * PI + f * 2.6
			pts.append(Vector3(cos(a), 0, sin(a)) * lerpf(1.25, 0.55, f) + Vector3(0, f * (29.0 + k * 3.0), 0))
			radii.append(lerpf(2.2, 0.55, pow(f, 0.8)) + 1.1 * maxf(0.0, 1.0 - f * 9.0) + sin(f * 23.0 + k) * 0.08)
		WorldProps.part(b, MeshKit.tube(pts, radii, 13), oak)
	WorldProps.cyl(b, 3.0, 9.0)
	WorldProps.cyl(b, 2.4, 20.0)
	WorldProps.cyl(b, 1.5, 31.0)
	for k2 in 9:
		var a2: float = TAU * k2 / 9.0 + 0.3
		var o := Vector3(cos(a2), 0, sin(a2))
		var side := Vector3(-sin(a2), 0, cos(a2)) * sin(k2 * 2.3) * 1.2
		var ln: float = 6.6 + sin(k2 * 1.7) * 1.4
		var root := MeshKit.bezier(o * 2.0 + Vector3(0, 3.4, 0), o * 3.4 + Vector3(0, 2.0, 0), o * 4.6 + side + Vector3(0, 1.3, 0), o * ln + side * 1.6 + Vector3(0, 0.45, 0), 7)
		WorldProps.part(b, MeshKit.tube(root, [1.0, 0.95, 0.82, 0.68, 0.52, 0.38, 0.24, 0.08], 8), oak)
	# bare boughs, all of them above the nest, some snapped short
	for k3 in 13:
		var a3: float = k3 * 2.4 + 0.5
		var o3 := Vector3(cos(a3), 0, sin(a3))
		var up: float = 20.6 + k3 * 0.85
		var far: float = (10.5 - k3 * 0.35) * (0.45 if k3 % 4 == 2 else 1.0)
		var bough := MeshKit.bezier(o3 * 0.6 + Vector3(0, up, 0), o3 * far * 0.4 + Vector3(0, up + 0.6 + (k3 % 3), 0), o3 * far * 0.7 + Vector3(0, up + 3.4, 0), o3 * far + Vector3(0, up + 4.0 + (k3 % 2) * 2.2, 0), 7)
		if k3 < 4:
			bough = MeshKit.bezier(o3 * 0.6 + Vector3(0, up + 3.6, 0), o3 * far * 0.4 + Vector3(0, up + 5.0, 0), o3 * far * 0.7 + Vector3(0, up + 6.4, 0), o3 * far + Vector3(0, up + 6.0, 0), 7)
		WorldProps.part(b, MeshKit.tube(bough, [0.72, 0.62, 0.53, 0.44, 0.35, 0.26, 0.17, 0.05], 7), oak)
		for t in 3:
			var from: Vector3 = bough[3 + t]
			var tw := Vector3(cos(a3 + 1.1 * (t - 1)), 0.7 + t * 0.2, sin(a3 + 1.1 * (t - 1)))
			WorldProps.part(b, MeshKit.tube(PackedVector3Array([from, from + tw * 1.2, from + tw * 2.1 + Vector3(0, 0.6, 0)]), [0.17, 0.10, 0.02], 5), oak)
	if g.peace:
		# the first leaves it has had since
		for k6 in 9:
			var a6: float = k6 * 2.4 + 0.5
			var far6: float = 10.0 - k6 * 0.35
			for m6 in 3:
				WorldProps.part(b, g._canopy[(k6 + m6) % 5], K.mat("green"), Vector3(cos(a6), 0, sin(a6)) * (far6 - m6 * 1.7) + Vector3(0, 25.6 + k6 * 0.85 - m6 * 0.9, 0), Vector3(1.0, 0.7, 1.0) * (0.95 - m6 * 0.2))
	# the look-out's stair, wound round it: planks on pegs, with two places where there are only pegs
	var y0: float = c.y
	var a0 := 1.2
	var turn := 8.1
	var stair := WorldProps.body(g, Vector3(c.x, 0, c.z))
	for fl: Array in [[0.0, 0.40], [0.445, 0.74], [0.785, 1.0]]:
		var pts2 := PackedVector3Array()
		var n: int = int((float(fl[1]) - float(fl[0])) * turn * OAK_STAIR_R / 0.5)
		for k4 in n + 1:
			var f2: float = lerpf(fl[0], fl[1], float(k4) / n)
			var a4: float = a0 + f2 * turn
			pts2.append(Vector3(cos(a4) * OAK_STAIR_R, lerpf(y0, NEST_Y, minf(1.0, f2 * 1.03)), sin(a4) * OAK_STAIR_R))
			if k4 % 4 == 2:
				WorldProps.part(stair, MeshKit.tube(PackedVector3Array([Vector3(cos(a4) * 1.6, pts2[k4].y - 0.9, sin(a4) * 1.6), Vector3(cos(a4) * 5.5, pts2[k4].y - 0.2, sin(a4) * 5.5)]), [0.15, 0.10], 6), K.mat("char"))
		K.steps(stair, pts2, 1.8, 999.0, "char")
		g.stairs.append(_shift(pts2, Vector3(c.x, 0, c.z)))
	var nest := WorldProps.body(g, Vector3(c.x, NEST_Y, c.z))
	for k5 in 22:
		var a5: float = TAU * k5 / 22.0
		if k5 % 9 == 4:
			continue
		WorldProps.part(nest, MeshKit.shaped_plank(NEST_R + 0.4 + sin(k5 * 5.0) * 0.4, 0.30, 1.15, 0.13), K.mat("char"), Vector3(cos(a5) * 0.8, -0.08 + sin(k5 * 3.0) * 0.015, sin(a5) * 0.8), Vector3.ONE, Vector3(0, -a5, 0))
	WorldProps.cyl(nest, NEST_R + 0.9, 0.3, Vector3(0, -0.32, 0))
	g.surface_zones.append([L.OAK, 6.4, "wood"])
	WorldProps.plaque(nest, Vector3(cos(4.2) * 2.6, 1.0, sin(4.2) * 2.6), "Look about", "The look-out's platform. From up here the keep is a thing you could draw: the hall to the north, the graves and the chapel to the north-east, the great gate due east, the stables down in the south-west, and the garden in the west like a dropped plate.\n---\nClose by to the west, over the broken tower, there are jackdaws going round and round. REAL ones. Something on top of the tower keeps throwing them crusts.\n---\nFlick: \"It's a glide and a half. But it's downhill. I like downhill.\"", 2.4)
	g.nest = Vector3(c.x, NEST_Y, c.z)


static func _shift(pts: PackedVector3Array, by: Vector3) -> PackedVector3Array:
	var out := PackedVector3Array()
	for p in pts:
		out.append(p + by)
	return out


# ---------------------------------------------------------------- Jackdaw Tower

func _jackdaw() -> void:
	var foot: float = g.height_at(L.JACKDAW.x, L.JACKDAW.y) - 1.2
	var b := WorldProps.body(g, Vector3(L.JACKDAW.x, foot, L.JACKDAW.y))
	var top := func(s: float) -> float:
		var a: float = s / JACK_R                                     # 0 south, PI/2 east
		var west: float = 1.0 - smoothstep(0.5, 1.5, absf(angle_difference(a, -1.9)))
		return JACK_Y - foot + west * 5.2 + K.rnd(s * 4.0, 50.0) * 1.6 * west + 0.08 + floorf(K.rnd(floorf(s / 0.9) * 8.0, 2.0) * 3.0) * 0.4 * west
	K.stand(b, K.panel(K.circle(JACK_R), TAU * JACK_R, top, 0.8, [[JACK_R * 1.1, 0.85, 1.2, 3.1, 0.7], [JACK_R * 0.2, 0.26, 6.6, 7.9, 0.3], [JACK_R * 2.6, 0.26, 8.4, 9.7, 0.3], [JACK_R * 4.6, 0.7, JACK_Y - foot + 1.0, JACK_Y - foot + 2.4, 0.7]], 0.16, 0.6), K.mat("wall"))
	WorldProps.cyl(b, JACK_R - 0.5, JACK_Y - foot)
	WorldProps.part(b, MeshKit.column([[2.0, JACK_R - 0.5, JACK_R - 0.5], [5.4, JACK_R - 0.5, JACK_R - 0.5]], 18), K.mat("dark"))
	WorldProps.part(b, MeshKit.column([[JACK_Y - foot - 0.3, JACK_R - 0.1, JACK_R - 0.1], [JACK_Y - foot, JACK_R - 0.1, JACK_R - 0.1]], 24), K.mat("flag"))
	for k in 6:
		K.run(b, dir(k * 1.05) * (JACK_R + 0.42) + Vector3(0, JACK_Y - foot - 0.4 - (k % 3) * 1.6, 0), dir(k * 1.05), 2.6 + (k * 31 % 5) * 0.8, 0.4, k + 80)
	var y: float = JACK_Y - foot
	K.beam(b, Vector3(-3.4, y + 0.1, -1.0), Vector3(-0.6, y + 3.8, -2.4), 0.2, false)
	K.stool(b, Vector3(-1.8, y, 1.5))
	# nests in the broken side
	for k2 in 4:
		var a2: float = -1.9 + (k2 - 1.5) * 0.45
		WorldProps.part(b, MeshKit.ring(0.34, 0.34, Vector2(0.13, 0.10), 14, 6), WorldProps.mat("nest"), dir(a2) * (JACK_R - 0.75) + Vector3(0, y + 0.1, 0))
	g.spots["Bess"] = [Vector3(L.JACKDAW.x - 1.2, JACK_Y, L.JACKDAW.y + 0.2), 1.4]
	# crusts at the foot, and the stair that is not there any more
	var q := Vector2(L.JACKDAW.x + sin(1.1) * 6.0, L.JACKDAW.y + cos(1.1) * 6.0)
	K.heap(g, q.x - 1.0, q.y - 2.6, 1.8, 1.0)
	WorldProps.plaque(g, WorldProps.gnd(g, q.x, q.y) + Vector3(0, 1.0, 0), "Look up at the tower", "There was a stair in here. It is all at the bottom now.\n---\nJackdaws go round the top, quarrelling, and now and then one drops down to peck at the flags by your feet, where there is nothing at all. Somebody up there is feeding them. Somebody up there has been feeding them for a hundred years.\n---\nFlick: \"No way up. So, a way DOWN, from something taller. I'll let you look round and guess.\"", 2.6)
	var crumbs := WorldProps.body(g, WorldProps.gnd(g, q.x, q.y))
	for k3 in 9:
		WorldProps.part(crumbs, WorldProps.ball(), WorldProps.mat("hay"), Vector3(K.rnd(k3 * 9.0) * 3.0, 0.05, K.rnd(k3 * 9.0, 9.0) * 3.0), Vector3(0.07, 0.04, 0.05), Vector3(0, k3, 0))
	for k4 in 9:
		_bird(k4)


func _bird(k: int) -> void:
	var n := Node3D.new()
	g.add_child(n)
	var coat := Mats.toon(Color(0.09, 0.09, 0.13), {"color2": Color(0.34, 0.34, 0.42), "gradient": 1.0, "outline": 0.0, "double_sided": true})
	WorldProps.part(n, WorldProps.mesh("keep_daw", func() -> Mesh: return MeshKit.tube(PackedVector3Array([Vector3(0, 0, -0.34), Vector3(0, 0, -0.1), Vector3(0, 0.02, 0.12), Vector3(0, 0.05, 0.25), Vector3(0, 0.03, 0.38)]), [Vector2(0.09, 0.012), Vector2(0.09, 0.08), Vector2(0.10, 0.10), Vector2(0.075, 0.075), Vector2(0.01, 0.01)], 8)), coat)
	var wings: Array = []
	for sx: float in [-1.0, 1.0]:
		var w := Node3D.new()
		n.add_child(w)
		WorldProps.part(w, WorldProps.mesh("keep_daw_wing%d" % int(sx), func() -> Mesh: return MeshKit.tube(PackedVector3Array([Vector3(sx * 0.05, 0.03, 0.02), Vector3(sx * 0.3, 0.05, 0.04), Vector3(sx * 0.62, 0.02, -0.12)]), [Vector2(0.14, 0.012), Vector2(0.13, 0.010), Vector2(0.03, 0.006)], 6, Vector3.BACK)), coat)
		wings.append(w)
	WorldProps.cull_beyond(n, 120.0)
	jackdaws.append([n, wings[0], wings[1], 4.6 + (k * 17 % 7) * 0.9, JACK_Y + 2.6 + (k * 23 % 9) * 0.55, 0.62 + (k % 3) * 0.13, k * 2.1])


func tick(delta: float, ember: Vector3) -> void:
	_t += delta
	if ember.distance_to(Vector3(L.JACKDAW.x, JACK_Y, L.JACKDAW.y)) > 120.0:
		return
	for d: Array in jackdaws:
		var n: Node3D = d[0]
		var a: float = _t * float(d[5]) + float(d[6])
		var r: float = float(d[3]) + sin(_t * 0.7 + float(d[6])) * 1.2
		var at := Vector3(L.JACKDAW.x + cos(a) * r, float(d[4]) + sin(_t * 0.9 + float(d[6]) * 3.0) * 0.8, L.JACKDAW.y + sin(a) * r)
		n.position = at
		n.rotation = Vector3(0, -a, -0.35)
		var flap: float = sin(_t * 11.0 + float(d[6])) * (0.75 if fmod(_t * 0.6 + float(d[6]), 2.0) < 1.2 else 0.12)
		(d[1] as Node3D).rotation.z = flap
		(d[2] as Node3D).rotation.z = -flap


# ---------------------------------------------------------------- the edge of the place

## How far out she can get at a bearing: the outer face of the wall, or round the outside of a tower.
static func edge_r(a: float) -> float:
	var r: float = L.curtain_r(a) + 1.45
	for t: Array in [[WEST_A, 4.7 - 0.3 - 0.35], [BELL_A, 4.3 + 0.2 - 0.35]]:
		var off: float = absf(angle_difference(a, float(t[0]))) * 104.0
		var tr: float = float(t[1])
		if off < tr:
			r = maxf(r, L.curtain_r(float(t[0])) + sqrt(tr * tr - off * off))
	return r


## Nothing goes over the wall: above it the air is as good as stone (to her, not to the camera).
func _barrier() -> void:
	var f := PackedVector3Array()
	var n := 360
	for k in n:
		var a: float = TAU * k / n
		var b: float = TAU * (k + 1) / n
		var p: Vector3 = dir(a) * edge_r(a)
		var q: Vector3 = dir(b) * edge_r(b)
		if absf(angle_difference(a, 0.0)) < 0.03:
			p.y = 5.5
			q.y = 5.5
		var up := Vector3(0, 60, 0)
		f.append_array(PackedVector3Array([p, q, q + up, p, q + up, p + up]))
	var s := ConcavePolygonShape3D.new()
	s.backface_collision = true
	s.set_faces(f)
	var cs := CollisionShape3D.new()
	cs.shape = s
	var body := StaticBody3D.new()
	body.collision_layer = 4
	body.collision_mask = 0
	body.set_meta("nobake", true)
	body.add_child(cs)
	g.add_child(body)
