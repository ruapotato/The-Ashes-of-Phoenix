class_name KeepDrain
extends Node3D
## A gutter that runs under a wall and into a closed vault, with a door beside it that is barred on the inside.
## Too low for Ember. Not too low for an egg: set it in the water, let it go through, burn, and hatch inside;
## the bar lifts from there and the door stays open for good.
##
## In Sunreach Field it is the way into the Burnt Keep. One line puts it there, against the curtain wall:
##     f.add_child(KeepDrain.at_keep(f))
## and Field.spawn_for("grounds") should return KeepDrain.way_out(self).
## The keep's washhouse (inside the grounds) is the same building with something else at the back of it.
##
## Local +Z looks away from the wall; the origin is on the ground, in the middle of the front.

const FLAG := "kg_postern"
const WIDE := 3.6                 # half the vault's width inside
const DEEP := 5.0
const HIGH := 3.5
const DOOR_X := 1.65
const DOOR_W := 1.25              # half the door's width
const DUCT_X := -2.0
const DUCT_W := 0.52              # half the gutter's width
const WATER := 0.30               # the water's level above the floor
const BED := -0.28
const FLOW := 1.35
const RIM := 0.44
const START := 5.4                # how far out the gutter begins
const FOOT := -3.7                # and where, inside, it ends
## Where it stands in the field: bearing and distance from the middle of the keep's mound.
const BEARING := 0.137
const OUT := 20.2

static var by_gate := false       # she went between the field and the grounds by the great gate, not by the door

var flag_id: String
var leads_on: bool                # an archway at the back goes on to the grounds
var door: AnimatableBody3D
var bar: Node3D
var _going := false
var _inter: Interactable
var _light: OmniLight3D


## The one that stands in the field.
static func at_keep(f: Node3D) -> KeepDrain:
	var d := KeepDrain.new(FLAG, true)
	var q: Vector2 = FieldLand.KEEP + Vector2(sin(BEARING), cos(BEARING)) * OUT
	d.position = Vector3(q.x, floor_y(f), q.y)
	d.rotation.y = BEARING
	return d


## The level of its floor, and of the terrace in front of it: the mound falls away steeply here.
static func floor_y(f: Node3D) -> float:
	return float(f.call("height_at", FieldLand.KEEP.x + sin(BEARING) * 13.0, FieldLand.KEEP.y + cos(BEARING) * 13.0)) + 0.36


## Where she stands when she comes back out of the grounds: [place, facing].
static func way_out(f: Node3D) -> Array:
	var a: float = BEARING
	var r: float = OUT + 3.4
	var side: float = DOOR_X
	if by_gate and GameState.flag("kg_gate"):
		by_gate = false
		a = TAU * 2.4 / 10.0 + 0.2          # the bearing of the great gate (WorldField._keep)
		r = 20.0
		side = 0.0
	var q: Vector2 = FieldLand.KEEP + Vector2(sin(a), cos(a)) * r + Vector2(cos(a), -sin(a)) * side
	return [Vector3(q.x, (floor_y(f) if side != 0.0 else float(f.call("height_at", q.x, q.y))) + 0.3, q.y), a]


func _init(p_flag: String = FLAG, p_leads_on: bool = true) -> void:
	flag_id = p_flag
	leads_on = p_leads_on
	name = "KeepDrain" if leads_on else "Washhouse"
	add_to_group("swim_area")
	var b := WorldProps.body(self, Vector3.ZERO)
	var wall: ShaderMaterial = KeepKit.mat("wall_dark" if leads_on else "wall")
	var t := 0.9
	# front: a door and a low arch; the other three sides, and a barrel of stone over them. Deep footings.
	var lift := 1.6
	var front: KeepKit.Sheet = KeepKit.panel(_line(Vector3(-WIDE - t, -lift, -t * 0.5), Vector3(WIDE + t, -lift, -t * 0.5)), WIDE * 2.0 + t * 2.0, KeepKit.crest(HIGH + 1.0 + lift, 0.28, 3.0), t,
		[[WIDE + t + DOOR_X, DOOR_W, lift + 0.02, lift + 1.9, 0.75], [WIDE + t + DUCT_X, DUCT_W, lift + BED, lift + WATER + 0.34, 0.22]], 0.08, 0.22)
	KeepKit.stand(b, front, wall)
	var back_holes: Array = [[WIDE + t + 0.4, 1.35, lift + 0.02, lift + 1.7, 0.95]] if leads_on else []
	KeepKit.stand(b, KeepKit.panel(_line(Vector3(-WIDE - t, -lift, -DEEP - t * 1.5), Vector3(WIDE + t, -lift, -DEEP - t * 1.5)), WIDE * 2.0 + t * 2.0, KeepKit.crest(HIGH + 0.8 + lift, 0.3, 5.0), t, back_holes, 0.08), wall)
	for sx: float in [-1.0, 1.0]:
		KeepKit.stand(b, KeepKit.panel(_line(Vector3(sx * (WIDE + t * 0.5), -lift, 0), Vector3(sx * (WIDE + t * 0.5), -lift, -DEEP - t * 2.0)), DEEP + t * 2.0, KeepKit.crest(HIGH * 0.72 + lift, 0.1, sx), t, [], 0.10, 0.2), wall)
		# a leaning buttress at each corner
		WorldProps.part(b, MeshKit.tube(PackedVector3Array([Vector3(sx * (WIDE + 0.7), -1.2, 1.0), Vector3(sx * (WIDE + 0.6), 1.2, 0.55), Vector3(sx * (WIDE + 0.4), 3.0, 0.1)]), [Vector2(0.75, 0.7), Vector2(0.6, 0.55), Vector2(0.4, 0.35)], 8), KeepKit.mat("block"))
		WorldProps.collider(b, Vector3(1.2, 3.4, 1.2), Vector3(sx * (WIDE + 0.65), 0.5, 0.45))
	var over: KeepKit.Sheet = _vault(t)
	KeepKit.stand(b, over, KeepKit.mat("wall_dark"))
	for k in 5:
		KeepKit.run(b, Vector3(-3.0 + k * 1.55, HIGH + 0.55 + sin(k * 2.0) * 0.3, 0.04), Vector3(0, 0, 1), 0.9 + 0.7 * absf(sin(k * 2.4)), 0.20 + 0.05 * (k % 3), k)
	# floor
	WorldProps.box(b, Vector3(WIDE + 0.6 - DUCT_X - DUCT_W, 1.6, DEEP + 1.2), Vector3((WIDE + 0.6 + DUCT_X + DUCT_W) * 0.5, -0.8, -DEEP * 0.5 - 0.2), KeepKit.mat("flag"), Vector3.ZERO, true, 0.02)
	WorldProps.box(b, Vector3(WIDE + DUCT_X - DUCT_W + 0.4, 1.6, DEEP + 1.2), Vector3((-WIDE - 0.4 + DUCT_X - DUCT_W) * 0.5, -0.8, -DEEP * 0.5 - 0.2), KeepKit.mat("flag"), Vector3.ZERO, true, 0.02)
	WorldProps.box(b, Vector3(DUCT_W * 2.0 + 0.1, 1.2, DEEP + FOOT + 0.8), Vector3(DUCT_X, -0.6, (FOOT - DEEP) * 0.5 - 0.4), KeepKit.mat("flag"), Vector3.ZERO, true, 0.02)
	WorldProps.box(b, Vector3(3.6, 0.5, 2.6), Vector3(DOOR_X, -0.22, 0.9), KeepKit.mat("flag"), Vector3(0.04, 0, 0), true, 0.06)
	if leads_on:
		_terrace(b)
	_gutter(b)
	_door(b)
	_inside(b)
	WorldProps.bake(b)
	WorldProps.bake(door)
	_clue()


static func _line(a: Vector3, c: Vector3) -> Callable:
	var d: Vector3 = (c - a).normalized()
	return func(s: float) -> Array: return [a + d * s, Vector3(-d.z, 0, d.x)]


## The barrel vault: an inner skin to look up at, an outer one to stand on.
func _vault(t: float) -> KeepKit.Sheet:
	var sh := KeepKit.Sheet.new()
	for skin in 2:
		var r: float = WIDE + (0.02 if skin == 0 else t * 0.8)
		var rise: float = HIGH - 1.9 + (0.0 if skin == 0 else 0.55)
		var prev: Array = []
		for k in 11:
			var a: float = PI * k / 10.0
			var p := Vector3(-cos(a) * r, 1.9 + sin(a) * rise, 0)
			var n := Vector3(-cos(a) / r, sin(a) / rise, 0).normalized() * (-1.0 if skin == 0 else 1.0)
			if k > 0:
				for j in 5:
					var z0: float = -t * 0.6 - (DEEP + t * 0.6) * j / 5.0
					var z1: float = -t * 0.6 - (DEEP + t * 0.6) * (j + 1) / 5.0
					var q: Vector3 = prev[0]
					sh.quad(Vector3(q.x, q.y, z0), Vector3(p.x, p.y, z0), Vector3(p.x, p.y, z1), Vector3(q.x, q.y, z1), prev[1], n, Vector2(k * 0.8, z0), Vector2(k * 0.8 + 0.8, z1))
			prev = [p, n]
	return sh


## In the field the ground drops away from the wall, so there is a flagged terrace to stand on, with steps at each end.
func _terrace(b: StaticBody3D) -> void:
	WorldProps.box(b, Vector3(10.4, 5.6, 6.2), Vector3(0, -2.82, 3.0), KeepKit.mat("flag"), Vector3.ZERO, true, 0.03)
	KeepKit.stand(b, KeepKit.panel(_line(Vector3(-5.4, -6.0, 6.1), Vector3(5.4, -6.0, 6.1)), 10.8, KeepKit.crest(6.55, 0.22, 7.0, [[2.0, 1.6, 0.5], [8.6, 1.2, 0.4]]), 0.6, [], 0.10, 0.5), KeepKit.mat("wall"))
	for sx: float in [-1.0, 1.0]:
		var pts := PackedVector3Array()
		for k in 22:
			pts.append(Vector3(sx * (13.5 - k * 0.45), minf(0.02, -4.5 + k * 0.25), 1.7))
		KeepKit.steps(b, pts, 3.0, -5.6, "flag")
		KeepKit.stand(b, KeepKit.panel(_line(Vector3(sx * 5.3, -6.0, 3.3), Vector3(sx * 5.3, -6.0, 6.3)), 3.0, KeepKit.crest(6.5, 0.2, 3.0 + sx), 0.6, [], 0.08, 0.4), KeepKit.mat("wall"))


## The gutter: a stone trough proud of the ground outside, running in through the arch, brim full.
func _gutter(b: StaticBody3D) -> void:
	var stone: ShaderMaterial = KeepKit.mat("block")
	for sx: float in [-1.0, 1.0]:
		for k in 5:
			var z: float = START - 1.0 - k * 1.08 + 0.5
			WorldProps.box(b, Vector3(0.24, RIM + 1.5, 1.14), Vector3(DUCT_X + sx * (DUCT_W + 0.12), (RIM - 1.5) * 0.5 + sin(k * 2.3 + sx) * 0.03, z), stone, Vector3(0, sin(k * 3.1 + sx) * 0.03, 0), true, 0.05)
		for k2 in 3:
			WorldProps.box(b, Vector3(0.20, RIM + 0.4, 1.0), Vector3(DUCT_X + sx * (DUCT_W + 0.10), (RIM - 0.4) * 0.5 - 0.1, -1.4 - k2 * 0.92), stone, Vector3.ZERO, true, 0.04)
	WorldProps.box(b, Vector3(DUCT_W * 2.0 + 0.5, 0.4, START - FOOT + 0.4), Vector3(DUCT_X, BED - 0.2, (START + FOOT) * 0.5), stone, Vector3.ZERO, true, 0.03)
	WorldProps.box(b, Vector3(DUCT_W * 2.0 + 0.5, RIM + 0.3, 0.3), Vector3(DUCT_X, (RIM - 0.3) * 0.5, FOOT - 0.1), stone, Vector3.ZERO, true, 0.04)
	# at the head of it, a spout in an old mossy stone
	var head := Vector3(DUCT_X, 0, START + 0.35)
	WorldProps.part(b, MeshKit.tube(PackedVector3Array([head + Vector3(0, -1.6, 0), head + Vector3(0.05, 0.6, 0), head + Vector3(-0.04, 1.35, -0.03), head + Vector3(0, 1.62, 0)]), [Vector2(0.95, 0.5), Vector2(0.82, 0.42), Vector2(0.62, 0.34), Vector2(0.2, 0.14)], 10), KeepKit.mat("wall_pale"))
	WorldProps.collider(b, Vector3(1.6, 3.0, 0.7), head)
	WorldProps.part(b, MeshKit.tube(PackedVector3Array([head + Vector3(0, 0.95, -0.2), head + Vector3(0, 0.93, -0.62)]), [0.12, 0.10], 9), KeepKit.mat("rust"))
	var wet := StandardMaterial3D.new()
	wet.albedo_color = Color(0.34, 0.56, 0.62, 0.72)
	wet.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wet.roughness = 0.08
	wet.metallic = 0.3
	wet.emission_enabled = true
	wet.emission = Color(0.04, 0.10, 0.12)
	WorldProps.part(b, MeshKit.tube(PackedVector3Array([head + Vector3(0, 0.95, -0.55), head + Vector3(0, 0.80, -0.78), head + Vector3(0, WATER, -0.86)]), [0.07, 0.065, 0.10], 8), wet)
	var sheet := PlaneMesh.new()
	sheet.size = Vector2(DUCT_W * 2.0 + 0.04, START - FOOT)
	var top := WorldProps.part(b, sheet, wet, Vector3(DUCT_X, WATER, (START + FOOT) * 0.5))
	top.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# flecks of foam that show which way it goes
	var fleck := CPUParticles3D.new()
	fleck.amount = 16
	fleck.lifetime = (START - 0.8) / FLOW
	fleck.preprocess = fleck.lifetime
	fleck.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	fleck.emission_box_extents = Vector3(DUCT_W * 0.8, 0.0, 0.1)
	fleck.direction = Vector3(0, 0, -1)
	fleck.spread = 0.0
	fleck.gravity = Vector3.ZERO
	fleck.initial_velocity_min = FLOW * 0.85
	fleck.initial_velocity_max = FLOW * 1.05
	var dot := SphereMesh.new()
	dot.radius = 0.035
	dot.height = 0.03
	dot.radial_segments = 6
	dot.rings = 3
	dot.material = Mats.toon(Color(0.86, 0.92, 0.92), {"outline": 0.0, "emission": Color(0.12, 0.14, 0.14)})
	fleck.mesh = dot
	fleck.position = Vector3(DUCT_X, WATER + 0.01, START - 0.5)
	fleck.visibility_range_end = 40.0
	add_child(fleck)


func _door(_b: StaticBody3D) -> void:
	door = AnimatableBody3D.new()
	door.sync_to_physics = false
	door.position = Vector3(DOOR_X - DOOR_W, 0, -0.5)
	add_child(door)
	for k in 5:
		var w: float = DOOR_W * 2.0 / 5.0
		WorldProps.box(door, Vector3(w - 0.02, 2.35 + sin((k + 0.5) / 5.0 * PI) * 0.36, 0.13), Vector3(w * (k + 0.5), 1.2 + sin((k + 0.5) / 5.0 * PI) * 0.18, 0), KeepKit.mat("char"), Vector3(0, 0, sin(k * 2.0) * 0.006), false, 0.02)
	for y: float in [0.55, 1.85]:
		WorldProps.box(door, Vector3(DOOR_W * 1.9, 0.14, 0.05), Vector3(DOOR_W, y, 0.09), KeepKit.mat("rust"), Vector3.ZERO, false)
	WorldProps.part(door, MeshKit.ring(0.13, 0.13, Vector2(0.025, 0.025), 14, 6), KeepKit.mat("rust"), Vector3(DOOR_W * 1.7, 1.15, 0.12), Vector3.ONE, Vector3(PI * 0.5, 0, 0))
	WorldProps.collider(door, Vector3(DOOR_W * 2.0, 2.7, 0.16), Vector3(DOOR_W, 1.35, 0))
	bar = Node3D.new()
	bar.position = Vector3(DOOR_X, 1.2, -0.78)
	add_child(bar)
	WorldProps.box(bar, Vector3(DOOR_W * 2.0 + 0.9, 0.2, 0.16), Vector3.ZERO, KeepKit.mat("char"), Vector3.ZERO, false)
	var look := WorldProps.plaque(self, Vector3(DOOR_X, 1.2, 0.9), "Try the door", "Oak a hand thick, and it does not so much as rattle: there is a bar across it, on the other side.", 1.7)
	_inter = Interactable.new("Lift the bar", 2.2, open)
	_inter.position = Vector3(DOOR_X, 1.2, -1.3)
	add_child(_inter)
	if GameState.flag(flag_id):
		look.enabled = false
		_inter.enabled = false
		bar.position = Vector3(WIDE - 0.4, 0.95, -1.9)
		bar.rotation = Vector3(0, 0.1, 1.35)
		door.rotation.y = -1.62
	look.set_meta("try", true)


func _inside(b: StaticBody3D) -> void:
	_light = OmniLight3D.new()
	_light.light_color = Color(1.0, 0.68, 0.40)
	_light.light_energy = 1.5
	_light.omni_range = 7.5
	_light.position = Vector3(0.6, 2.4, -3.0)
	_light.distance_fade_enabled = true
	_light.distance_fade_begin = 50.0
	add_child(_light)
	KeepKit.bucket(b, Vector3(3.0, 0, -1.7))
	KeepKit.bucket(b, Vector3(-3.1, 0, -4.2), 1.5)
	if leads_on:
		# beyond the arch: dark, and daylight at the end of it
		WorldProps.part(b, MeshKit.round_box(Vector3(4.4, 4.6, 0.1), 0.02), KeepKit.mat("dark"), Vector3(0.4, 1.6, -DEEP - 1.98))
		WorldProps.box(b, Vector3(3.0, 0.6, 1.6), Vector3(0.4, -0.3, -DEEP - 1.3), KeepKit.mat("flag"), Vector3.ZERO, true, 0.01)
		WorldProps.collider(b, Vector3(3.4, 3.4, 0.4), Vector3(0.4, 1.6, -DEEP - 2.15))


func _clue() -> void:
	WorldProps.plaque(self, Vector3(DUCT_X, 0.9, 1.7), "Look at the gutter", func() -> String:
		var t := "Water, running out of an old stone and straight in under the wall, as if the place were thirsty. Cut over the arch, by some mason with time on his hands:\n\nTOO LOW FOR A MAN. TOO LOW FOR A DOG. THE DUCKS MANAGE."
		if GameState.flag(flag_id):
			return t
		t += "\n---\nThe arch is a forearm high. But there is room on the far side: a floor, and something that might be the back of a door."
		if GameState.has_item("egg"):
			return t + "\n---\nFlick: \"So it'd have to be something small. That floats. That doesn't mind getting its feet wet, because it hasn't GOT any feet. ...Ember. What's in your bag?\"\n---\n({egg}: set the egg down, in the water. Stand back and let it go. {egg} again: be where it is.)"
		return t + "\n---\nFlick: \"You could get an arm in. Then you'd be a girl with her arm in a drain. We need something that goes in there WITHOUT us, and I can't think what.\"", 2.3)
	if not leads_on:
		return
	KeepKit.drift(self, 4.9, 1.6, 1.5, 0.35, 0.4)


## (KeepKit asks whatever it builds in how high the ground is: here it is flat.)
func height_at(_x: float, _z: float) -> float:
	return 0.0


func open() -> void:
	if GameState.flag(flag_id):
		return
	GameState.flags[flag_id] = true
	_inter.enabled = false
	for c in get_children():
		if c.has_meta("try"):
			(c as Interactable).enabled = false
	Sfx.play("stone", -6.0, 1.3)
	var tw := create_tween()
	tw.tween_property(bar, "position:y", 1.7, 0.35)
	tw.tween_property(bar, "position", Vector3(WIDE - 0.4, 0.95, -1.9), 0.3)
	tw.parallel().tween_property(bar, "rotation", Vector3(0, 0.1, 1.35), 0.3)
	tw.tween_callback(func() -> void: Sfx.play("block", -8.0, 0.6))
	tw.tween_property(door, "rotation:y", -1.62, 0.9).set_trans(Tween.TRANS_SINE)
	GameState.show_message("The bar comes up out of its brackets as if it had been waiting for somebody to ask. The door swings out by itself, and there is the rest of the world.\n\nIt will stay open now.")
	GameState.save_game()


# ---------------------------------------------------------------- water, and the way through

func water_level(p: Vector3) -> float:
	var q: Vector3 = to_local(p)
	if absf(q.x - DUCT_X) < DUCT_W + 0.06 and q.z < START and q.z > FOOT and q.y > BED - 0.6 and q.y < 2.2:
		return global_position.y + WATER
	return -INF


func current_at(p: Vector3) -> Vector3:
	var q: Vector3 = to_local(p)
	if water_level(p) == -INF or q.z < FOOT + 0.45:
		return Vector3.ZERO
	return global_basis * Vector3(clampf((DUCT_X - q.x) * 1.5, -0.5, 0.5), 0, -FLOW)


func _physics_process(_delta: float) -> void:
	# an egg set down on the rim is as good as in: it rolls
	var egg: PhoenixEgg = PhoenixEgg.out(get_tree())
	if egg != null and not egg.afloat:
		var e: Vector3 = to_local(egg.global_position)
		var off: float = e.x - DUCT_X
		if absf(off) < DUCT_W + 0.45 and absf(off) > 0.1 and e.z < START and e.z > FOOT and e.y > RIM - 0.12 and e.y < RIM + 0.8:
			egg.drift = global_basis * Vector3(-signf(off) * 1.4, 0, 0)
	if not leads_on or _going:
		return
	var ember := get_tree().get_first_node_in_group("player") as EmberPlayer
	if ember == null or ember.frozen:
		return
	var q: Vector3 = to_local(ember.global_position)
	if q.z < -DEEP - 0.75 and q.z > -DEEP - 2.2 and absf(q.x - 0.4) < 1.5 and q.y > -0.5 and q.y < 2.5:
		_going = true
		by_gate = false
		get_tree().call_group("main", "goto", "grounds")
