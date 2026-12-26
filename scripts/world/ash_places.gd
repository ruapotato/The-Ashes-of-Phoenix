class_name AshPlaces
extends Node3D
## Everything that stands in the Ashlands. It all stands on the firm ground: what of it can be seen depends on where the ash is.
## Lamp Row and its kiln, the painted hall, the tree with a boat in it, the stone hand, the dead wood, the glass, the clock, the
## lighthouse, the doors, the ribs, the viaduct, the chairs, and the Snag.

const L := preload("res://scripts/world/ash_land.gd")

var a: Ashlands
var kiln_door := Vector3.ZERO
var six := Vector3.ZERO                  # the doorstep of Number Six
var six_box: Interactable
var stove := Vector3.ZERO
var boat_deck := Vector3.ZERO
var tall_top := Vector3.ZERO
var upfall: Wind
var wardrobe: Broken
var wardrobe_cache: WorldCache
var chairs: Node3D
var chair_spots: Array = []              # [place, kind, how it leans]
var tree: StaticBody3D
var six_lamp: OmniLight3D
var _hands: Array[Node3D] = []
var _was_in := false
var _t := 0.0


func _init(area: Ashlands) -> void:
	a = area
	name = "Places"
	_gate()
	_lamp_row()
	_road()
	_hall()
	_boat()
	_hand()
	_wood()
	_glass()
	_clock()
	_lighthouse()
	_doors()
	_ribs()
	_viaduct()
	_chairs()
	_snag()


func height_at(x: float, z: float) -> float:
	return a.height_at(x, z)


func _tell(t: String) -> Callable:
	return func() -> void: a.say(t)


func _look(at: Vector3, prompt: String, text: Variant, reach: float = 2.6) -> Interactable:
	return WorldProps.plaque(self, at, prompt, text, reach)


# ---------------------------------------------------------------- the gate, from inside

func _gate() -> void:
	var out: Vector2 = L.GATE.normalized()
	var p: Vector2 = L.GATE + out * 5.6
	AshlandsGate.arch(self, Vector3(p.x, L.base(p.x, p.y), p.y), atan2(-out.x, -out.y), true)


# ---------------------------------------------------------------- Lamp Row

## Even numbers along the north side, odd along the south, as anybody could have told Ned.
const ROW: Array = [
	# x, z, faces south?, width, depth, height, number, wall, roof
	[14.6, -44.6, true, 7.2, 5.8, 5.0, 4, "plaster", "tiles"],
	[38.0, -44.2, true, 6.6, 5.6, 5.3, 6, "plaster_rose", "tiles_red"],
	[47.6, -50.2, true, 6.0, 5.4, 4.4, 8, "plaster_blue", "tiles"],
	[-14.0, -23.4, false, 6.4, 5.6, 4.9, 1, "plaster_blue", "tiles"],
	[-1.6, -22.4, false, 7.4, 6.0, 5.4, 3, "plaster", "tiles_red"],
	[11.0, -23.2, false, 6.2, 5.6, 4.6, 5, "plaster_rose", "tiles"],
	[23.4, -22.6, false, 7.0, 5.8, 5.2, 7, "plaster", "tiles"]]

func _lamp_row() -> void:
	var kp: Vector3 = L.firm(Vector2(-0.5, -49.4))
	AshKit.kiln(self, kp)
	kiln_door = kp + Vector3(0, 0.15, 5.9)
	a.spots["kiln"] = [kiln_door + Vector3(0, 0, 1.2), PI]
	a.way_to("glasshouse", kiln_door - Vector3(0, 0, 0.1), 0.95)
	_look(kp + Vector3(2.6, 1.5, 5.9), "Read the board", "WINDOWS. BOTTLES. EYES.\nVane & Daughter, Lamp Row.\n\nAnd under that, on a card in the window, in a hurry:\n\nBACK SOON.", 2.2)
	WorldProps.box(self_body(kp + Vector3(2.35, 1.6, 4.95)), Vector3(1.1, 0.75, 0.08), Vector3.ZERO, AshKit.mat("boards"), Vector3(0, 0.2, 0.05), false, 0.02)
	for e: Array in ROW:
		var south: bool = e[2]
		var p: Vector3 = L.firm(Vector2(e[0], e[1]))
		var n: int = e[6]
		var b := AshKit.house(self, p, 0.0 if south else PI, e[3], e[4], e[5], n * 1.7, e[7], e[8])
		var step: Vector3 = b.transform * (b.get_meta("door") as Vector3)
		AshKit.words(self, str(n), step + Vector3(0, 2.05, -0.68 if south else 0.68), 0.0 if south else PI, 0.34)
		a.spots["no%d" % n] = [step, PI if south else 0.0]
		if n == 6:
			six = step
	six_box = Interactable.new("Post the letter", 1.9, func() -> void: a.folk.post())
	six_box.position = six + Vector3(0, 0.8, -0.2)
	six_box.enabled = false
	add_child(six_box)
	_look(a.spots["no7"][0] + Vector3(-1.9, 1.0, 0), "Look in at the window", "A table laid for five. Somebody has dusted.", 1.6)
	_look(a.spots["no3"][0] + Vector3(2.0, 1.0, 0), "Look in at the window", "A birdcage, with its door tied open.\n---\nFlick: \"Good. That's how you do that.\"", 1.6)
	_look(a.spots["no8"][0] + Vector3(1.8, 1.0, 0), "Look in at the window", "Somebody looks back, exactly as close to the glass as you are.\n\nIt is only you.\n---\nFlick: \"Where was I, in that? ...I was sitting RIGHT here.\"", 1.6)
	# the lamps it was named for
	for q: Array in [[-10.5, -38.4, 0.07], [6.6, -38.8, -0.05], [22.6, -39.2, 0.11], [31.8, -38.9, 0.0], [44.0, -40.6, -0.09], [-8.0, -29.0, -0.12], [5.2, -28.6, 0.04], [17.2, -28.6, 0.16], [30.4, -28.4, -0.06]]:
		AshKit.lamp_post(self, L.firm(Vector2(q[0], q[1])), q[2])
	six_lamp = OmniLight3D.new()
	six_lamp.light_color = Color(1.0, 0.72, 0.36)
	six_lamp.light_energy = 2.6
	six_lamp.omni_range = 11.0
	six_lamp.position = L.firm(Vector2(31.8, -38.9)) + Vector3(0, 3.6, 0)
	add_child(six_lamp)
	var flame := WorldProps.part(self, MeshKit.column([[-0.17, 0.12, 0.12], [0.14, 0.17, 0.17]], 6), AshKit.mat("lamp"), L.firm(Vector2(31.8, -38.9)) + Vector3(0, 3.57, 0))
	six_lamp.set_meta("flame", flame)
	light_six(int(GameState.flags.get("al_letter", 0)) >= 2)
	# a cart, a pump, tubs: a street, stopped
	WorldProps.box(self_body(L.firm(Vector2(26.4, -34.6)), 0.5), Vector3(1.4, 0.12, 2.4), Vector3(0, 0.62, 0), AshKit.mat("boards"), Vector3(0.18, 0, 0.10))
	for w: Array in [[Vector2(25.7, -34.0), 0.0], [Vector2(27.3, -35.2), 0.3]]:
		WorldProps.part(self, AshKit.litter(3), AshKit.mat("boards"), L.firm(w[0]) + Vector3(0, 0.55, 0), Vector3.ONE, Vector3(0.1, 0.5, PI * 0.5 + float(w[1])))
	var pump := self_body(L.firm(Vector2(-4.4, -34.2)))
	WorldProps.part(pump, MeshKit.column([[-0.2, 0.42, 0.42], [0.22, 0.38, 0.38], [0.26, 0.20, 0.20], [1.35, 0.15, 0.15], [1.42, 0.20, 0.20], [1.62, 0.06, 0.06]], 12), AshKit.mat("iron"))
	WorldProps.part(pump, AshKit.tube(Vector3(0, 1.05, 0.1), Vector3(0, 0.82, 0.62), 0.06, 0.05, 7, Vector3(0, 0.08, 0)), AshKit.mat("iron"))
	WorldProps.part(pump, AshKit.tube(Vector3(0, 1.36, -0.05), Vector3(0.04, 0.72, -0.62), 0.03, 0.035, 6, Vector3(0, 0.10, -0.05)), AshKit.mat("iron"))
	WorldProps.cyl(pump, 0.36, 1.5)
	for t: Array in [[-10.6, -27.6, 0.5], [2.4, -26.8, 0.6], [15.6, -27.2, 0.45], [42.4, -40.2, 0.55]]:
		var tub := self_body(L.firm(Vector2(t[0], t[1])))
		WorldProps.part(tub, CanyonKit.lathe([[-0.1, 0.30], [0.0, 0.34], [0.55, 0.42], [0.55, 0.36], [0.40, 0.34], [0.38, 0.0]], 14), AshKit.mat("boards"), Vector3.ZERO, Vector3.ONE * float(t[2]) * 1.6)
		WorldProps.cyl(tub, float(t[2]) * 0.62, float(t[2]) * 0.85)


func light_six(on: bool) -> void:
	six_lamp.visible = on
	(six_lamp.get_meta("flame") as Node3D).visible = on


func self_body(p: Vector3, yaw: float = 0.0) -> StaticBody3D:
	return WorldProps.body(self, p, yaw)


## Lamp posts go on along the road, a long way after there is anybody to light them.
func _road() -> void:
	for q: Array in [[96, -109, 0.10], [79, -76, -0.22], [57, -58, 0.05], [-30, -42, 0.14], [-55, -30, -0.30], [-78, -28, 0.08], [77, 0, -0.10], [87, 27, 0.18], [70, 53, -0.06], [46, 80, 0.12], [-32, 52, 0.09], [-92, 6, -0.14]]:
		if L.open_ground(Vector2(q[0], q[1]), 0.0):
			AshKit.lamp_post(self, L.firm(Vector2(q[0], q[1])), q[2])
	# a stone where the roads part
	var p: Vector3 = L.firm(Vector2(56.5, -40.5))
	var b := self_body(p, 0.7)
	WorldProps.part(b, CanyonKit.weathered(MeshKit.column([[-0.4, 0.44, 0.30], [0.9, 0.40, 0.26], [1.35, 0.33, 0.21], [1.55, 0.16, 0.10]], 14), 0.05, p, 3.0), AshKit.mat("smooth"))
	WorldProps.cyl(b, 0.36, 1.5)
	_look(p + Vector3(0, 1.0, 0.4), "Read the milestone", "LAMP ROW, a step.\nTHE BOAT, south.\nTHE SNAG, west. (You can see it. You can always see it.)\n\nHOME, it says, and an arrow, and the arrow has been rubbed out and cut again so many times that there is a hole there instead.")


# ---------------------------------------------------------------- the painted hall

func _hall() -> void:
	var p: Vector3 = L.firm(L.HALL + Vector2(0, 5.0))
	var b := self_body(p, 0.0)
	# the wall is all one side of it; what is left faces north
	for e: Array in [[-7.3, 4.2, 4.3], [-2.6, 5.2, 5.0], [1.5, 3.0, 5.4], [7.2, 3.8, 4.5]]:
		WorldProps.box(b, Vector3(float(e[1]) + 0.1, float(e[2]) + 0.8, 0.95), Vector3(e[0], float(e[2]) * 0.5 - 0.4, 0), AshKit.mat("stone"), Vector3(0, 0, 0.012 * sin(float(e[0]))), true, 0.12)
		for k in 2:
			WorldProps.box(b, Vector3(0.9, 0.55, 0.8), Vector3(float(e[0]) + (k - 0.5) * float(e[1]) * 0.62, float(e[2]) + 0.18, 0.05), AshKit.mat("stone"), Vector3(0.05, 0.2 * k, 0.12 * (k - 0.5)), false, 0.12)
	# plaster, for painting on
	WorldProps.box(b, Vector3(3.5, 3.2, 0.12), Vector3(-7.2, 2.05, -0.50), AshKit.mat("smooth"), Vector3.ZERO, false, 0.02)
	WorldProps.box(b, Vector3(8.1, 2.15, 0.12), Vector3(-0.95, 2.0, -0.52), AshKit.mat("smooth"), Vector3.ZERO, false, 0.02)
	WorldProps.box(b, Vector3(3.5, 3.2, 0.12), Vector3(7.4, 2.05, -0.50), AshKit.mat("smooth"), Vector3.ZERO, false, 0.02)
	var face := func(x: float, size: Vector2, robe: Color, thing: int, grey: bool) -> void:
		var hold := Node3D.new()
		hold.position = p + Vector3(x, 2.05, -0.575)
		hold.rotation.y = PI
		hold.set_meta("nobake", true)
		add_child(hold)
		WorldProps.painting(hold, Vector3.ZERO, size, robe, thing, grey, 0.45)
	face.call(-7.2, Vector2(3.25, 2.95), Color(0.20, 0.42, 0.50), 4, false)
	face.call(7.4, Vector2(3.25, 2.95), Color(0.62, 0.50, 0.24), 7, true)
	var fm := ShaderMaterial.new()
	fm.shader = load("res://shaders/ashlands_frieze.gdshader")
	fm.set_shader_parameter("aspect", 7.9 / 1.95)
	var q := QuadMesh.new()
	q.size = Vector2(7.9, 1.95)
	var fr := WorldProps.part(self, q, fm, p + Vector3(-0.95, 2.0, -0.60), Vector3.ONE, Vector3(0, PI, 0))
	fr.set_meta("nobake", true)
	fr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_look(p + Vector3(-7.2, 1.2, -1.6), "Look at the painting", "The same girl. She is in blue, with a collar nobody has worn in four hundred years, and she is holding something in both hands, carefully, the way you hold a thing that is not finished.\n---\nFlick: \"She's got your nose.\"")
	_look(p + Vector3(-0.95, 1.2, -1.6), "Look at the long painting", "Three pictures in a row, and no words.\n\nA great bare tree with a hill against it. The girl walking away with something bright in her hands, and the hill getting up and coming after her. And the tree again, with no hill, and a door.\n---\nFlick: \"They're like GEESE. She's got geese made of hill.\"\n\nHe looks at the last one for longer.\n\nFlick: \"...What's bright, and fits in two hands?\"")
	_look(p + Vector3(7.4, 1.2, -1.6), "Look at the painting", "The girl, holding a lamp up on a stair. Somebody tall is standing behind her.\n\nHe has been painted by a different hand, afterwards, over the top of the flowers.\n---\nFlick: \"She doesn't know he's there.\"")
	# an alcove, with bars across it
	var n := p + Vector3(4.15, 0, 0)
	for sx: float in [-1.0, 1.0]:
		WorldProps.box(b, Vector3(0.55, 3.0, 1.25), Vector3(4.15 + sx * 1.15, 1.3, 0.1), AshKit.mat("stone"))
		WorldProps.box(b, Vector3(0.55, 3.0, 2.7), Vector3(4.15 + sx * 1.15, 1.3, 1.75), AshKit.mat("stone"))
	WorldProps.box(b, Vector3(3.2, 0.7, 3.6), Vector3(4.15, 3.05, 1.35), AshKit.mat("stone"), Vector3(0.03, 0, 0.01), true, 0.12)
	WorldProps.box(b, Vector3(2.6, 3.0, 0.5), Vector3(4.15, 1.3, 2.95), AshKit.mat("stone"))
	var bars := WorldBars.new(1.76, 2.7)
	bars.position = n + Vector3(0, -0.05, -0.35)
	add_child(bars)
	var c := WorldCache.new("al_hall", false, 45, "Behind the bars, where nobody could have got at it who was not already in there: the painter's box. The brushes have gone to dust. Somebody has paid him, and he has not come back for it.")
	c.position = n + Vector3(0, L.base(n.x, n.z + 1.7) - n.y, 1.7)
	c.rotation.y = PI
	add_child(c)
	a.spots["alcove"] = [n + Vector3(0, 0, 0.75), 0.0]
	a.spots["bars"] = [n + Vector3(0, 0, -1.6), 0.0]
	a.spots["frieze"] = [p + Vector3(-0.95, 0, -1.7), 0.0]
	# columns, in two rows, which always show where it is
	for e2: Array in [[-10.4, -3.4, 5.6], [-5.15, -4.9, 7.6], [5.75, -5.2, 3.0], [10.6, -3.6, 6.2], [-10.2, -9.6, 3.0], [-5.0, -10.4, 1.6], [5.6, -10.7, 7.9], [10.2, -9.3, 2.2]]:
		_column(L.firm(Vector2(p.x + float(e2[0]), p.z + float(e2[1]))), e2[2])


func _column(p: Vector3, tall: float) -> void:
	var b := self_body(p - Vector3(0, 0.5, 0), p.x)
	b.rotation.z = 0.05 * sin(p.x * 2.0)
	var prof: Array = [[0.0, 0.86, 0.86], [0.55, 0.84, 0.84], [0.62, 0.70, 0.70], [0.80, 0.62, 0.62]]
	for k in int(tall / 0.95):
		var y: float = 0.95 + k * 0.95
		prof.append_array([[y, 0.56, 0.56], [y + 0.85, 0.55, 0.55], [y + 0.90, 0.50, 0.50]])
	var top: float = float(prof[prof.size() - 1][0])
	if tall > 7.0:
		prof.append_array([[top + 0.2, 0.62, 0.62], [top + 0.5, 0.86, 0.86], [top + 0.8, 0.90, 0.90]])
		top += 0.8
	else:
		prof.append([top + 0.25, 0.34, 0.20])
	AshKit.stand(b, CanyonKit.weathered(MeshKit.column(prof, 14), 0.06, p, 2.4), AshKit.mat("smooth"))


# ---------------------------------------------------------------- a boat, in a tree

func _boat() -> void:
	var p: Vector3 = L.firm(L.BOAT)
	var b := self_body(p, 0.0)
	b.set_meta("nobake", true)
	var trunk := MeshKit.bezier(Vector3(0, -1.0, 0), Vector3(0.4, 4.5, 0.2), Vector3(-0.5, 8.5, -0.2), Vector3(0, 12.0, 0), 10)
	WorldProps.part(b, CanyonKit.weathered(MeshKit.tube(trunk, [2.1, 1.55, 1.30, 1.20, 1.12, 1.05, 1.02, 1.0, 1.05, 1.15, 1.1], 14), 0.12, p, 1.6), AshKit.mat("char"))
	for k in 6:
		var t: float = TAU * k / 6.0 + 0.3
		var o := Vector3(cos(t), 0, sin(t))
		WorldProps.part(b, MeshKit.tube(PackedVector3Array([Vector3(0, 1.1, 0) + o * 1.1, o * 2.3 + Vector3(0, 0.2, 0), o * 4.2 - Vector3(0, 0.7, 0)]), [0.62, 0.40, 0.12], 8), AshKit.mat("char"))
	AshKit.post(b, Vector3(0, -2.0, 0), Vector3(0, 12.6, 0), 1.15)
	# four arms, and the hull sitting in them
	for e: Array in [[0.55, 5.6, 2.2], [2.5, 6.4, 1.6], [3.8, 5.8, 2.4], [5.6, 6.6, 1.4]]:
		var o2 := Vector3(cos(float(e[0])), 0, sin(float(e[0])))
		var pts := MeshKit.bezier(Vector3(0, 11.0, 0), o2 * 1.6 + Vector3(0, 11.9, 0), o2 * 3.4 + Vector3(0, 12.4 + float(e[2]), 0), o2 * 3.9 + Vector3(0, 12.6 + float(e[1]), 0), 9)
		WorldProps.part(b, CanyonKit.weathered(MeshKit.tube(pts, [0.85, 0.72, 0.62, 0.55, 0.48, 0.40, 0.32, 0.24, 0.15, 0.04], 9), 0.06, p, 2.0), AshKit.mat("char"))
		for k2 in 2:
			var at: Vector3 = pts[6 + k2 * 2]
			WorldProps.part(b, AshKit.tube(at, at + (o2.rotated(Vector3.UP, 0.9 - k2 * 1.8) * 1.4 + Vector3(0, 1.1, 0)), 0.14, 0.02, 6, Vector3(0, 0.15, 0)), AshKit.mat("char"))
	var hull := self_body(p + Vector3(0, 11.75, 0), 0.32)
	hull.rotation.z = 0.05
	hull.rotation.x = -0.04
	hull.set_meta("nobake", true)
	AshKit.boat(hull, 13.0, 4.6, 2.5)
	var dy := 2.0
	# a mast, broken; a deckhouse the size of a cupboard; a lantern; an anchor hanging down to where the sea is not
	WorldProps.part(hull, AshKit.tube(Vector3(0, 0.4, -1.4), Vector3(0.35, 7.4, -1.7), 0.17, 0.10, 9), AshKit.mat("beam"))
	WorldProps.part(hull, AshKit.tube(Vector3(-2.3, 4.7, -1.3), Vector3(2.5, 5.6, -1.7), 0.09, 0.07, 7, Vector3(0, 0.05, 0)), AshKit.mat("beam"))
	AshKit.post(hull, Vector3(0.05, 0.6, -1.4), Vector3(0.35, 7.6, -1.7), 0.18)
	WorldProps.box(hull, Vector3(1.9, 1.35, 1.7), Vector3(0, dy + 0.66, 2.2), AshKit.mat("boards"), Vector3.ZERO, false)
	WorldProps.box(hull, Vector3(2.2, 0.14, 2.0), Vector3(0, dy + 1.40, 2.2), AshKit.mat("beam"), Vector3(0.05, 0, 0), false)
	WorldProps.collider(hull, Vector3(2.2, 1.5, 2.0), Vector3(0, dy + 0.73, 2.2))
	WorldProps.box(hull, Vector3(0.62, 1.0, 0.08), Vector3(-0.3, dy + 0.52, 1.32), AshKit.mat("beam"), Vector3.ZERO, false)
	WorldProps.part(hull, MeshKit.column([[0.0, 0.10, 0.10], [0.05, 0.13, 0.13], [0.32, 0.14, 0.14], [0.40, 0.05, 0.05]], 8), AshKit.mat("brass"), Vector3(0.62, dy + 1.48, 1.6))
	for k3 in 5:
		WorldProps.part(hull, MeshKit.ring(0.26 - 0.02 * k3, 0.26 - 0.02 * k3, Vector2(0.035, 0.035), 16, 5), WorldProps.mat("rope"), Vector3(-1.0, dy + 0.05 + k3 * 0.06, 0.3))
	WorldProps.part(hull, AshKit.tube(Vector3(-0.5, 2.7, -5.6), Vector3(-0.7, -5.2, -5.9), 0.035, 0.035, 5), AshKit.mat("iron"))
	WorldProps.part(hull, AshKit.tube(Vector3(-0.7, -5.2, -5.9), Vector3(-0.7, -6.7, -5.9), 0.06, 0.07, 6), AshKit.mat("iron"))
	WorldProps.part(hull, MeshKit.tube(MeshKit.bezier(Vector3(-1.35, -6.1, -5.9), Vector3(-1.2, -6.95, -5.9), Vector3(-0.2, -6.95, -5.9), Vector3(-0.05, -6.1, -5.9), 8), [0.02, 0.06, 0.08, 0.09, 0.09, 0.09, 0.08, 0.06, 0.02], 6), AshKit.mat("iron"))
	# a scrap of sail, which was red
	var cloth := CanyonKit.Cloth.new()
	cloth.strip(Vector3(-2.1, 4.70, -1.30), Vector3(0.0, 5.08, -1.5), Vector3(-1.7, 2.9, -1.0), Vector3(-0.3, 3.4, -1.2), Color(0.60, 0.17, 0.12), 6, 0.1)
	CanyonKit.hang(hull, cloth, "cloth", 160.0)
	WorldProps.box(hull, Vector3(2.3, 0.52, 0.09), Vector3(0, 2.42, 6.55), AshKit.mat("beam"), Vector3(0, 0, 0.03), false, 0.02)
	AshKit.words(hull, "PATIENCE", Vector3(0, 2.42, 6.61), 0.0, 0.36)
	var c := WorldCache.new("al_boat", true, 0, "The ship's strong-box. The log is on top: forty pages of weather, and then one line.\n\nTHE SEA WENT OUT AND WE ARE WAITING FOR IT.")
	c.position = Vector3(0.2, dy + 0.02, -3.3)
	c.rotation.y = 0.0
	hull.add_child(c)
	boat_deck = hull.transform * Vector3(0.1, dy + 0.1, -0.2)
	a.spots["boat_cache"] = [hull.transform * Vector3(0.2, dy + 0.1, -2.1), PI]
	_look(p + Vector3(1.5, 1.2, 2.2), "Look up", "It is a boat. It is a real one, with a name on the back.\n\nIt is a long way up.\n---\nFlick: \"Somebody parked that.\"", 3.2)


# ---------------------------------------------------------------- the hand

func _hand() -> void:
	var p: Vector3 = L.firm(L.HAND)
	var b := self_body(p, 0.75)
	b.set_meta("nobake", true)
	AshKit.stand(b, AshKit.hand(), AshKit.mat("smooth"))
	a.spots["palm"] = [b.transform * Vector3(-0.05, 1.05, -0.2), 0.75 + PI]
	a.spots["wrist"] = [b.transform * Vector3(0.0, 0.9, 5.4), 0.75 + PI]
	_look(b.transform * Vector3(-0.6, 1.4, 3.4), "Look at the stone hand", func() -> String:
		var t := "A hand, palm up, as big as a hay-cart, and nothing else: no arm, no anybody.\n\nThe middle of the palm is worn into a hollow. It is about so long, and about so wide, and it is quite smooth."
		return t + "\n---\nFlick: \"That's egg-shaped. I know egg-shaped.\"", 3.0)


# ---------------------------------------------------------------- the dead wood

func _wood() -> void:
	var c: Vector2 = L.WOOD
	var made: Array = [[], [], [], []]
	var trees := StaticBody3D.new()
	trees.set_meta("nobake", true)
	add_child(trees)
	var placed: Array[Vector2] = []
	for i in 420:
		var t: float = i * 2.399
		var r: float = 4.0 + 44.0 * sqrt(i / 420.0)
		var p: Vector2 = c + Vector2(cos(t) * 1.15, sin(t) * 0.8) * r + Vector2(AshKit.hash1(i * 3.0) - 0.5, AshKit.hash1(i * 5.0) - 0.5) * 5.0
		if not L.open_ground(p, 0.0) or L.steep(p.x, p.y) > 1.2 or p.distance_to(L.TALL + Vector2(6, 6)) < 5.5:
			continue
		if placed.any(func(q: Vector2) -> bool: return q.distance_to(p) < 3.9):
			continue
		placed.append(p)
		var tall: float = (4.5 + 7.5 * pow(AshKit.hash1(i * 7.0), 1.4)) * (1.0 - 0.35 * r / 48.0)
		var g: Vector3 = L.firm(p)
		(made[i % 4] as Array).append(Transform3D(Basis(Vector3.UP, i * 1.7) * Basis.from_euler(Vector3(0.07 * sin(i * 2.0), 0, 0.09 * cos(i * 3.0))) * Basis.from_scale(Vector3.ONE * tall), g - Vector3(0, 0.1, 0)))
		var cs := CollisionShape3D.new()
		var cy := CylinderShape3D.new()
		cy.radius = tall * 0.036
		cy.height = tall * 0.8
		cs.shape = cy
		cs.position = g + Vector3(0, tall * 0.4, 0)
		trees.add_child(cs)
	for v in 4:
		a.batch(AshKit.dead_tree(v), AshKit.mat("char_small"), made[v], 0.0, true)
	# the tallest of them, which has no branches, and a flat top, and somebody on it
	var tp: Vector3 = L.firm(L.TALL)
	var b := self_body(tp, 0.4)
	var pts := PackedVector3Array()
	var fat: Array = []
	for k in 15:
		var f: float = k / 14.0
		pts.append(Vector3(0.7 * sin(f * 3.0), -1.0 + 20.0 * f, 0.5 * sin(f * 4.0)))
		fat.append(1.55 + 1.5 * exp(-f * 9.0) + 0.28 * smoothstep(0.80, 1.0, f))
	AshKit.stand(b, CanyonKit.weathered(MeshKit.tube(pts, fat, 18), 0.16, tp, 1.4), AshKit.mat("char"))
	for k2 in 6:
		var t2: float = TAU * k2 / 6.0
		var o := Vector3(cos(t2), 0, sin(t2))
		WorldProps.part(b, MeshKit.tube(PackedVector3Array([o * 1.6 + Vector3(0, 1.6, 0), o * 3.0 + Vector3(0, 0.3, 0), o * 5.0 - Vector3(0, 0.8, 0)]), [0.75, 0.45, 0.14], 8), AshKit.mat("char"))
	for k3 in 13:
		var t3: float = TAU * (k3 + 0.6 * AshKit.hash1(k3 * 5.0)) / 13.0
		var o3 := Vector3(cos(t3), 0, sin(t3))
		var top3: Vector3 = b.basis * (pts[14] + o3 * 1.95)
		WorldProps.part(b, MeshKit.tube(PackedVector3Array([pts[14] + o3 * 1.62 - Vector3(0, 0.9, 0), pts[14] + o3 * 1.72 + Vector3(0, 0.05, 0), pts[14] + o3 * (1.72 + 0.12 * sin(k3 * 2.0)) + Vector3(0, 0.15 + 1.1 * pow(AshKit.hash1(k3 * 3.0), 2.5), 0)]), [0.40, 0.30, 0.04], 6), AshKit.mat("char"))
		if k3 == 0:
			tall_top = tp + b.basis * pts[14] + Vector3(top3.x * 0.0, 0, 0)
	var cage := CagedPhoenix.new("ashlands")
	cage.position = tall_top + Vector3(0, 0.02, 0)
	add_child(cage)
	a.spots["cage"] = [tall_top, 0.0]
	# where the ash goes up
	var up: Vector3 = L.firm(L.TALL + Vector2(6.0, 6.0))
	upfall = Wind.new(Vector3(4.6, 15.0, 4.6), Vector3(0, 5.6, 0), Color(0.80, 0.78, 0.77))
	upfall.position = up + Vector3(0, 7.2, 0)
	add_child(upfall)
	AshKit.column(self, up - Vector3(0, 0.8, 0), 2.2, 1.6, 18.0, -0.7, 0.30, Color(0.70, 0.69, 0.69))
	var lift := FoeKit.motes(Color(0.30, 0.29, 0.30), 70, 5.0, 0.10, 3.0)
	lift.gravity = Vector3(0, 0.6, 0)
	lift.spread = 8.0
	lift.damping_min = 0.0
	lift.damping_max = 0.0
	lift.emission_sphere_radius = 1.9
	lift.position = up
	lift.visibility_range_end = 110.0
	add_child(lift)
	a.stuff_late.append(lift)
	a.spots["upfall"] = [up, 0.0]
	for e: Array in [[Vector2(-18, -134), 1.0, 11.0], [Vector2(-70, -106), 0.8, 9.0], [Vector2(-4, -116), 0.7, 8.0]]:
		AshKit.column(self, L.firm(e[0]) - Vector3(0, 0.5, 0), float(e[1]) * 1.3, e[1], e[2], -0.6, 0.26, Color(0.70, 0.69, 0.69))
	_look(up + Vector3(2.9, 1.0, 1.4), "Look at the ash", "It is coming down off the branches, slowly, all over the wood. Here it is going up: out of the ground, past your face, and away, as if it had left something behind up there.\n---\nFlick: \"We could go with it. If your arms were out.\"", 2.6)


# ---------------------------------------------------------------- where lightning struck

func _glass() -> void:
	var c: Vector2 = L.GLASS
	var xf: Array = [[], [], [], []]
	for i in 34:
		var t: float = i * 2.4
		var r: float = 6.5 + 15.0 * sqrt(i / 34.0)
		var p: Vector2 = c + Vector2(cos(t), sin(t)) * r
		var s: float = 0.7 + 3.4 * pow(AshKit.hash1(i * 3.0), 2.2)
		(xf[i % 4] as Array).append(Transform3D(Basis(Vector3.UP, i) * Basis.from_euler(Vector3(0.16 * sin(i * 3.0), 0, 0.16 * cos(i * 2.0))) * Basis.from_scale(Vector3(s, s * 1.1, s)), L.firm(p)))
	var gm: ShaderMaterial = AshKit.glass(0.62, Color(0.60, 0.78, 0.74))
	for v in 4:
		a.batch(AshKit.fulgurite(v), gm, xf[v], 170.0, true)
	for e: Array in [[Vector2(-8.5, 4.0), 7.4, 1], [Vector2(8.0, -6.5), 5.8, 2], [Vector2(2.5, 10.5), 4.9, 3]]:       # the great ones can be walked into
		var q: Vector3 = L.firm(c + (e[0] as Vector2))
		var b := self_body(q, float(e[1]))
		b.set_meta("nobake", true)
		var tall: float = e[1]
		WorldProps.part(b, AshKit.fulgurite(e[2]), gm, Vector3.ZERO, Vector3(tall * 0.85, tall, tall * 0.85))
		WorldProps.cyl(b, tall * 0.05 + 0.1, tall * 0.9)
	_look(L.firm(c + Vector2(6.0, 5.0)) + Vector3(0, 1.0, 0), "Look at the ground", "It has run, and set. There are bubbles in it, and in one of the bubbles there is a beetle, looking surprised.\n---\nFlick: \"Lightning did that. You get ash hot enough and quick enough, and it's WINDOWS.\"", 2.8)
	# a wardrobe. What was in it the day it broke is in it whenever it is whole
	var wp: Vector3 = L.firm(c)
	wardrobe = Broken.new("al_wardrobe")
	wardrobe.position = wp
	wardrobe.rotation.y = 1.1
	wardrobe.centre = Vector3(0, 1.2, 0)
	wardrobe.reach = 9.0
	var wood: ShaderMaterial = AshKit.dust(Color(0.46, 0.27, 0.19), Color(0.30, 0.17, 0.13), 2, {"dust": 0.35, "scale": 0.7, "outline": 0.012})
	var w := wardrobe.whole
	WorldProps.box(w, Vector3(2.0, 0.24, 1.0), Vector3(0, 0.14, 0), wood, Vector3.ZERO, false, 0.01)
	WorldProps.box(w, Vector3(1.9, 2.3, 0.07), Vector3(0, 1.38, -0.44), wood, Vector3.ZERO, false, 0.0)
	for sx: float in [-1.0, 1.0]:
		WorldProps.box(w, Vector3(0.08, 2.3, 0.92), Vector3(sx * 0.92, 1.38, 0), wood, Vector3.ZERO, false, 0.0)
		WorldProps.box(w, Vector3(0.92, 2.14, 0.06), Vector3(sx * 1.30, 1.36, 0.72), wood, Vector3(0, -sx * 1.05, 0), false, 0.0)
		WorldProps.box(w, Vector3(0.58, 1.5, 0.07), Vector3(sx * 1.31, 1.45, 0.735), AshKit.mat("pane"), Vector3(0, -sx * 1.05, 0), false, 0.0)
		WorldProps.part(w, WorldProps.ball(), wood, Vector3(sx * 0.82, 0.02, 0.36), Vector3(0.10, 0.10, 0.10))
	WorldProps.box(w, Vector3(2.12, 0.16, 1.08), Vector3(0, 2.60, 0), wood, Vector3.ZERO, false, 0.01)
	WorldProps.part(w, MeshKit.tube(MeshKit.bezier(Vector3(-0.95, 2.72, 0.46), Vector3(-0.4, 2.78, 0.46), Vector3(-0.35, 3.10, 0.46), Vector3(0, 3.10, 0.46), 8), [0.05, 0.06, 0.07, 0.07, 0.07, 0.07, 0.07, 0.07, 0.07], 7), wood)
	WorldProps.part(w, MeshKit.tube(MeshKit.bezier(Vector3(0.95, 2.72, 0.46), Vector3(0.4, 2.78, 0.46), Vector3(0.35, 3.10, 0.46), Vector3(0, 3.10, 0.46), 8), [0.05, 0.06, 0.07, 0.07, 0.07, 0.07, 0.07, 0.07, 0.07], 7), wood)
	WorldProps.part(w, MeshKit.tube(PackedVector3Array([Vector3(-0.9, 2.25, 0), Vector3(0.9, 2.25, 0)]), [0.025, 0.025], 6), AshKit.mat("brass"))
	for k in 3:                                       # three coats, one of them small
		var y: float = [2.2, 2.2, 2.2][k]
		var h: float = [1.0, 1.1, 0.6][k]
		WorldProps.part(w, MeshKit.column([[0.0, 0.23, 0.10], [h * 0.75, 0.17, 0.08], [h, 0.05, 0.05]], 10), WorldProps.cloth([Color(0.25, 0.32, 0.44), Color(0.52, 0.18, 0.13), Color(0.75, 0.62, 0.30)][k]), Vector3(-0.60 + k * 0.52, y - h, -0.22))
	WorldProps.collider(w, Vector3(2.0, 0.26, 1.0), Vector3(0, 0.13, 0))
	WorldProps.collider(w, Vector3(1.9, 2.5, 0.10), Vector3(0, 1.3, -0.44))
	for sx2: float in [-1.0, 1.0]:
		WorldProps.collider(w, Vector3(0.10, 2.5, 0.92), Vector3(sx2 * 0.92, 1.3, 0))
	for k2 in 9:
		WorldProps.box(wardrobe.ruin, Vector3(0.5 + 0.5 * AshKit.hash1(k2), 0.06, 0.16 + 0.2 * AshKit.hash1(k2 * 3.0)), Vector3(1.3 * (AshKit.hash1(k2 * 5.0) - 0.5) * 2.0, 0.07 + 0.02 * k2, 1.0 * (AshKit.hash1(k2 * 7.0) - 0.5) * 2.0), wood, Vector3(0.10 * sin(k2 * 2.0), k2 * 1.3, 0.08 * cos(k2 * 3.0)), false, 0.0)
	add_child(wardrobe)
	wardrobe_cache = WorldCache.new("al_glass", false, 60, "Under the coats, at the back, in a hat-box, where somebody put it so as not to have to think about it.")
	wardrobe_cache.position = wp + wardrobe.basis * Vector3(0.25, 0.26, 0.0)
	wardrobe_cache.rotation.y = 1.1
	wardrobe_cache.scale = Vector3.ONE * 0.8
	add_child(wardrobe_cache)
	wardrobe.mended.connect(func(on: bool) -> void: _wardrobe(on))
	_wardrobe(false)
	_look(wp + wardrobe.basis * Vector3(-1.6, 0.7, 1.5), "Look at the bits of wood", func() -> String:
		if wardrobe.on:
			return "It is a very good wardrobe."
		return "Lightning came down on a wardrobe. It had been standing out here by itself, for whatever reason a wardrobe does.\n---\nFlick: \"If it was a wardrobe again, would it still have things in it?\"", 1.9)
	a.spots["wardrobe"] = [wp + wardrobe.basis * Vector3(0.1, 0.1, 2.0), 1.1 + PI]


func _wardrobe(on: bool) -> void:
	wardrobe_cache.visible = on
	wardrobe_cache.collision_layer = 1 if on else 0
	if wardrobe_cache._inter != null:
		wardrobe_cache._inter.enabled = on and not GameState.flag("cache_al_glass")


# ---------------------------------------------------------------- things from other days

## The face of a tower clock, leaning, sunk to its middle. It is going. It is going backwards.
const CLOCK_YAW := 1.30

func _clock() -> void:
	var p: Vector3 = L.firm(L.CLOCK)
	var b := self_body(p + Vector3(0, 1.2, 0), CLOCK_YAW)
	b.rotation.x = -0.34
	b.rotation.z = 0.16
	WorldProps.part(b, MeshKit.column([[-0.35, 4.3, 4.3], [0.10, 4.3, 4.3], [0.22, 4.15, 4.15]], 40), AshKit.mat("smooth"), Vector3.ZERO, Vector3.ONE, Vector3(PI * 0.5, 0, 0))
	for e: Array in [[4.22, 0.17], [3.05, 0.06], [0.42, 0.10]]:
		WorldProps.part(b, MeshKit.ring(e[0], e[0], Vector2(e[1], e[1]), 44, 6), AshKit.mat("brass"), Vector3(0, 0, 0.22), Vector3.ONE, Vector3(PI * 0.5, 0, 0))
	for k in 12:
		var t: float = TAU * k / 12.0
		WorldProps.box(b, Vector3(0.20 if k % 3 else 0.34, 0.80, 0.09), Vector3(sin(t) * 3.6, cos(t) * 3.6, 0.25), AshKit.mat("dark"), Vector3(0, 0, -t), false, 0.0)
	for k2 in 24:
		WorldProps.collider(b, Vector3(1.16, 0.4, 0.62), Vector3(sin(TAU * k2 / 24.0) * 4.1, cos(TAU * k2 / 24.0) * 4.1, -0.05), Vector3(0, 0, -TAU * k2 / 24.0))
	WorldProps.collider(b, Vector3(6.2, 6.2, 0.55), Vector3(0, 0, -0.06))
	WorldProps.collider(b, Vector3(7.8, 3.4, 0.55), Vector3(0, 0, -0.06))
	WorldProps.collider(b, Vector3(3.4, 7.8, 0.55), Vector3(0, 0, -0.06))
	for e2: Array in [[2.0, 0.17], [3.1, 0.10]]:
		var h := Node3D.new()
		h.position = b.position + b.basis * Vector3(0, 0, 0.34)
		h.basis = b.basis
		h.set_meta("nobake", true)
		add_child(h)
		WorldProps.part(h, MeshKit.tube(PackedVector3Array([Vector3(0, -0.6, 0), Vector3(0, 0.2, 0), Vector3(0, float(e2[0]) * 0.72, 0), Vector3(0, e2[0], 0)]), [Vector2(float(e2[1]), 0.04), Vector2(float(e2[1]) * 0.7, 0.04), Vector2(float(e2[1]) * 1.5, 0.04), Vector2(0.01, 0.02)], 6), AshKit.mat("iron"))
		h.set_meta("home", b.basis)
		_hands.append(h)
	_look(p + Vector3(-1.8, 1.2, 4.0).rotated(Vector3.UP, CLOCK_YAW), "Look at the clock", "It has no tower, no works and nothing behind it. It is keeping very good time.\n\nIt is just keeping it the other way.\n---\nFlick: \"What happens when it gets to the start?\"", 3.4)


func _lighthouse() -> void:
	var p: Vector3 = L.firm(L.LIGHT)
	var b := self_body(p - Vector3(0, 1.2, 0), 0.6)
	b.rotation.z = 0.13
	b.rotation.x = -0.06
	AshKit.stand(b, MeshKit.column([[-2.0, 3.2, 3.2], [4.6, 2.65, 2.65], [4.7, 3.5, 3.5], [5.0, 3.5, 3.5], [5.05, 2.3, 2.3]], 24), AshKit.dust(Color(0.62, 0.59, 0.57), Color(0.49, 0.455, 0.44), 1, {"scale": 1.7}))
	WorldProps.part(b, MeshKit.column([[1.9, 2.945, 2.945], [3.5, 2.80, 2.80]], 24, false, false), AshKit.dust(Color(0.50, 0.24, 0.20), Color(0.38, 0.19, 0.17), 1, {"scale": 1.7, "outline": 0.0}))
	for k in 16:                                      # the gallery rail
		var t: float = TAU * k / 16.0
		if k in [3, 4, 11]:
			continue
		WorldProps.part(b, AshKit.tube(Vector3(cos(t) * 3.35, 4.9, sin(t) * 3.35), Vector3(cos(t) * 3.38, 5.95, sin(t) * 3.38), 0.035, 0.035, 5), AshKit.mat("iron"))
		if not (k + 1) % 16 in [3, 4, 11]:
			var t2: float = TAU * (k + 1) / 16.0
			WorldProps.part(b, AshKit.tube(Vector3(cos(t) * 3.38, 5.93, sin(t) * 3.38), Vector3(cos(t2) * 3.38, 5.93, sin(t2) * 3.38), 0.035, 0.035, 5), AshKit.mat("iron"))
	for k2 in 8:                                      # the lamp-room
		var t3: float = TAU * k2 / 8.0
		WorldProps.part(b, AshKit.tube(Vector3(cos(t3) * 1.75, 5.0, sin(t3) * 1.75), Vector3(cos(t3) * 1.70, 7.6, sin(t3) * 1.70), 0.07, 0.07, 6), AshKit.mat("iron"))
	WorldProps.part(b, MeshKit.column([[5.0, 1.66, 1.66], [7.5, 1.62, 1.62]], 8, false, false), AshKit.glass(0.30)).set_meta("nobake", true)
	WorldProps.part(b, MeshKit.column([[7.5, 2.1, 2.1], [7.7, 2.0, 2.0], [8.7, 0.9, 0.9], [9.2, 0.25, 0.25], [9.3, 0.32, 0.32], [9.6, 0.02, 0.02]], 16), AshKit.mat("iron"))
	WorldProps.part(b, CanyonKit.lathe([[5.1, 0.30], [5.9, 0.22], [6.0, 0.55], [6.25, 0.70], [6.5, 0.72], [6.75, 0.62], [7.0, 0.30], [7.02, 0.0]], 16), AshKit.mat("brass"))
	var room := MeshKit.column([[4.9, 1.75, 1.75], [7.45, 1.75, 1.75], [7.7, 2.0, 2.0], [8.7, 0.9, 0.9], [9.3, 0.2, 0.2]], 16)
	AshKit.stand(b, room, AshKit.mat("iron")).visible = false
	VillageBuild.kept_stone(self, "al_s_light", 20, b.transform * Vector3(-2.6, 5.05, 1.0))
	a.spots["gallery"] = [b.transform * Vector3(-2.6, 5.1, 0.6), 0.0]
	_look(p + Vector3(-3.6, 1.0, 1.4), "Look at the wall", "There is a high-water mark cut in it, with a date. It is over your head.\n---\nFlick: \"There's a boat in a tree and a lighthouse up to its neck. So where's the SEA?\"", 2.8)


## Somebody saved the doors.
func _doors() -> void:
	var c: Vector2 = L.DOORS
	var tints: Array[Color] = [Color(0.36, 0.44, 0.50), Color(0.52, 0.24, 0.18), Color(0.38, 0.42, 0.32), Color(0.50, 0.44, 0.34), Color(0.30, 0.28, 0.36), Color(0.56, 0.50, 0.44), Color(0.42, 0.30, 0.24)]
	for k in 11:
		var f: float = k / 10.0 - 0.5
		var p := c + Vector2(f * 21.0, 5.0 * f * f * 4.0 - 2.0 + 1.0 * sin(k * 3.0)).rotated(0.7)
		AshKit.door(self, L.firm(p), 0.7 * -1.0 + 0.25 * sin(k * 2.0), 0.95 + 0.25 * AshKit.hash1(k), 1.95 + 0.6 * AshKit.hash1(k * 3.0), tints[k % 7], k % 4 == 1, [0.0, 0.0, 0.5, 0.0, 1.2, 0.0, 0.0, 0.25, 0.0, 0.8, 0.0][k])
	_look(L.firm(c + Vector2(-1.0, 3.4)) + Vector3(0, 1.2, 0), "Look at the doors", "Eleven doors, in their frames, all from different houses. Somebody carried them out and stood them up here, one by one, and left the houses.\n---\nFlick: \"One of them's moving.\"", 3.4)


## Something very large lay down here. She can walk through it.
func _ribs() -> void:
	var c: Vector3 = L.firm(L.WHALE)
	var b := self_body(c, 0.5)
	var spine := PackedVector3Array()
	var fat: Array = []
	for k in 15:
		var f: float = k / 14.0
		var tall: float = 5.6 * sin(clampf(f * 0.86 + 0.14, 0.0, 1.0) * PI) + 0.7
		var z: float = lerpf(-11.0, 12.0, f)
		spine.append(Vector3(0.5 * sin(f * 4.0), tall + 0.15, z))
		fat.append(Vector2(0.40, 0.52) * (1.0 - 0.55 * f))
		if k > 0 and k < 12:
			for sx: float in [-1.0, 1.0]:
				if (k == 4 and sx > 0.0) or (k == 9 and sx < 0.0):
					continue
				var wide: float = 0.62 * tall + 0.6
				var g: Vector2 = Vector2(sx * wide, z).rotated(-0.5)
				var low: float = L.base(c.x + g.x, c.z + g.y) - c.y
				var r := WorldProps.part(b, AshKit.rib(tall - low, wide * 0.92), AshKit.mat("bone"), Vector3(sx * wide, low, z), Vector3(sx, 1, 1))
				r.rotation.y = 0.0
				if sx < 0.0:                       # (turned round, not turned inside out)
					r.scale = Vector3.ONE
					r.rotation.y = PI
				AshKit.post(b, Vector3(sx * (wide + 0.1), low - 0.6, z), Vector3(sx * (wide + 0.35), low + (tall - low) * 0.7, z), 0.24)
	for k2 in 14:
		WorldProps.part(b, CanyonKit.weathered(MeshKit.round_box(Vector3(0.95, 0.72, 0.95) * (1.0 - 0.035 * k2), 0.2, 0.08, k2), 0.05, Vector3(k2, 0, 0), 2.0), AshKit.mat("bone"), (spine[k2] + spine[k2 + 1]) * 0.5)
		WorldProps.part(b, AshKit.tube((spine[k2] + spine[k2 + 1]) * 0.5, (spine[k2] + spine[k2 + 1]) * 0.5 + Vector3(0, 1.0 - 0.05 * k2, 0.25), 0.16, 0.05, 6), AshKit.mat("bone"))
	# the skull, chin down
	var hd := Vector3(0.0, 0.2, -14.2)
	var gs: Vector2 = Vector2(hd.x, hd.z).rotated(-0.5)
	hd.y = L.base(c.x + gs.x, c.z + gs.y) - c.y
	AshKit.stand(b, CanyonKit.weathered(MeshKit.tube(PackedVector3Array([hd + Vector3(0, 1.0, 2.0), hd + Vector3(0, 1.15, 1.0), hd + Vector3(0, 1.0, -0.6), hd + Vector3(0, 0.7, -2.4), hd + Vector3(0, 0.35, -4.4), hd + Vector3(0, 0.1, -5.6)]), [Vector2(0.7, 0.6), Vector2(1.65, 1.15), Vector2(1.7, 1.05), Vector2(1.1, 0.75), Vector2(0.6, 0.42), Vector2(0.15, 0.14)], 16), 0.10, c, 1.4), AshKit.mat("bone"))
	for sx2: float in [-1.0, 1.0]:
		WorldProps.part(b, MeshKit.blob(6, 0.10, 1.4), AshKit.mat("dark"), hd + Vector3(sx2 * 1.46, 1.18, -0.1), Vector3(0.24, 0.36, 0.42))
	_look(c + Vector3(hd.x + 2.4, hd.y + 1.0, hd.z + 1.0).rotated(Vector3.UP, 0.5), "Look at the bones", "It swam here. That is the only way it can have come.\n---\nFlick: \"Hello. ...I'm just being polite.\"", 3.4)


func _viaduct() -> void:
	var from := Vector2(-150, -14)
	var to := Vector2(-106, 26)
	var way: Vector2 = (to - from).normalized()
	var yaw: float = atan2(way.x, way.y)
	var n := 6
	for k in n + 1:
		var q: Vector2 = from.lerp(to, float(k) / n)
		var p: Vector3 = L.firm(q)
		var tall: float = 11.0 - p.y
		var b := self_body(p - Vector3(0, 1.0, 0), yaw)
		if k == 4:
			tall *= 0.45
		WorldProps.box(b, Vector3(3.6, tall + 1.0, 2.2), Vector3(0, (tall + 1.0) * 0.5, 0), AshKit.mat("stone"), Vector3(0.012 * sin(k * 3.0), 0, 0.02 * sin(k * 2.0)), true, 0.14)
		WorldProps.box(b, Vector3(4.2, 0.5, 2.8), Vector3(0, tall + 0.85, 0), AshKit.mat("stone"), Vector3.ZERO, false, 0.08)
		if k < n and k != 3 and k != 4:
			var span: float = from.distance_to(to) / n
			var pts := PackedVector3Array()
			var fat: Array = []
			for j in 13:
				var t: float = PI * j / 12.0
				pts.append(Vector3(0, 12.2 - p.y + sin(t) * 2.2, span * 0.5 - cos(t) * (span * 0.5 - 0.7)))
				fat.append(Vector2(1.75, 0.42))
			WorldProps.part(b, MeshKit.tube(pts, fat, 8, Vector3.RIGHT), AshKit.mat("stone"))
			WorldProps.box(b, Vector3(3.5, 1.5, span + 0.2), Vector3(0, 15.4 - p.y, span * 0.5), AshKit.mat("stone"), Vector3.ZERO, true, 0.12)
			for sx: float in [-1.0, 1.0]:
				for j2 in 4:
					if AshKit.hash1(k * 7.0 + j2 + sx) > 0.25:
						WorldProps.box(b, Vector3(0.5, 0.9, span * 0.22), Vector3(sx * 1.55, 16.5 - p.y, span * (0.14 + 0.24 * j2)), AshKit.mat("stone"), Vector3.ZERO, false, 0.10)
				for j3 in 2:                       # the stone between the arch and the road
					WorldProps.box(b, Vector3(0.5, 2.2, 1.3), Vector3(sx * 1.4, 13.9 - p.y, span * (0.10 + 0.80 * j3)), AshKit.mat("stone"), Vector3.ZERO, false, 0.12)


# ---------------------------------------------------------------- the chairs

## They came from everywhere, and they were all set out to face the tree. Afterwards they face the other way.
func _chairs() -> void:
	var i := 0
	for row in 9:
		var r: float = 41.0 + row * 2.45
		for k in 22:
			var t: float = -1.62 + k * 0.052 + 0.012 * sin(row * 5.0 + k * 3.0)
			var p: Vector2 = L.TREE + Vector2(cos(t), sin(t)) * (r + 0.4 * sin(k * 2.0 + row))
			i += 1
			if AshKit.hash1(i * 3.0) < 0.06 or L.lie(p.x, p.y).r > 0.5 or p.distance_to(L.HAND) < 8.0 or p.distance_to(Vector2(-62.0, 37.2)) < 3.6 or L.steep(p.x, p.y) > 0.9:
				continue
			if chair_spots.size() < 99:
				chair_spots.append([L.firm(p), i % 5 if i % 11 else 4, 0.06 * sin(i * 2.0)])
	set_chairs()
	var mid: Vector3 = chair_spots[10][0]
	_look(mid + Vector3(0, 1.0, -1.6), "Look at the chairs", func() -> String:
		if GameState.flag("al_out"):
			return "They have all been turned round. It was done without a sound, and without a mark in the ash.\n\nThey are facing north. There is nothing to the north but the hills, and the gorge, and Hearthvale."
		return "Kitchen chairs. Stools. A thing with lions on it. No two of them are from the same house, and some of them are not from the same thousand years.\n\nThey have been set out in rows, facing the tree.\n---\nFlick: \"What are they WATCHING?\"", 3.2)


func set_chairs() -> void:
	if chairs != null:
		chairs.queue_free()
	chairs = StaticBody3D.new()
	chairs.set_meta("nobake", true)
	add_child(chairs)
	var away: bool = GameState.flag("al_out")
	var kinds: Array = [[], [], [], [], []]
	for n in chair_spots.size():
		var e: Array = chair_spots[n]
		var p: Vector3 = e[0]
		var to := Vector2(L.TREE.x - p.x, L.TREE.y - p.z) if not away else Vector2(-0.24, -0.97)
		var yaw: float = atan2(to.x, to.y) + (0.05 if away else 0.16) * sin(n * 2.7)
		(kinds[e[1]] as Array).append(Transform3D(Basis(Vector3.UP, yaw) * Basis.from_euler(Vector3(e[2], 0, float(e[2]) * 0.7)), p + Vector3(0, 0.05, 0)))
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = Vector3(0.5, 0.55 if int(e[1]) == 3 else 0.95, 0.5)
		cs.shape = sh
		cs.position = p + Vector3(0, sh.size.y * 0.5, 0)
		cs.rotation.y = yaw
		chairs.add_child(cs)
	for k in 5:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = AshKit.chair(k)
		mm.instance_count = (kinds[k] as Array).size()
		for j in mm.instance_count:
			mm.set_instance_transform(j, kinds[k][j])
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = AshKit.mat(["boards", "beam", "brick", "beam", "boards"][k]) if k != 2 else AshKit.dust(Color(0.44, 0.36, 0.42), Color(0.30, 0.25, 0.29), 0, {"outline": 0.01})
		mmi.visibility_range_end = 130.0
		chairs.add_child(mmi)


# ---------------------------------------------------------------- the Snag

func _snag() -> void:
	var p: Vector3 = L.firm(L.TREE)
	var way: Vector2 = (L.DOOR - L.TREE).normalized()
	tree = AshKit.snag(self, p, atan2(way.y, way.x))
	# what is inside: a room no bigger than a kitchen, and a bank of ash against the back of it
	var seat := self_body(p + Vector3(-way.x * 2.2, 0.0, -way.y * 2.2), atan2(way.x, way.y))
	seat.set_meta("nobake", true)
	AshKit.stand(seat, AshKit.seats(), AshKit.mat("packed"))
	for k0 in 5:                                   # the five points, pressed into it over the head
		var t0: float = (k0 - 2) * 0.40
		var low := Vector3(-0.75 + sin(t0) * 0.26, 2.98 - 0.03 * absf(k0 - 2.0), 0)
		var tip := Vector3(-0.75 + sin(t0) * 0.80, 3.52 + 0.16 * ((k0 + 1) % 2) - 0.13 * absf(k0 - 2.0), 0)
		var pts0 := PackedVector3Array()
		for q0 in 4:
			var at0: Vector3 = low.lerp(tip, q0 / 3.0)
			at0.z = -0.9 + 1.75 * sqrt(maxf(0.0, 1.0 - pow((at0.y - 0.6) / 3.75, 2.0) - pow((at0.x + 0.75) / 2.35, 2.0)))
			pts0.append(at0)
		WorldProps.part(seat, MeshKit.tube(pts0, [0.085, 0.075, 0.055, 0.012], 7), AshKit.mat("dark"))
	a.spots["snag_door"] = [p + Vector3(way.x, 0, way.y) * 13.0, atan2(-way.x, -way.y)]
	a.spots["snag_in"] = [p + Vector3(way.x, 0, way.y) * 2.2, atan2(-way.x, -way.y)]
	var cold := OmniLight3D.new()
	cold.light_color = Color(0.62, 0.76, 1.0)
	cold.light_energy = 2.6
	cold.omni_range = 9.5
	cold.position = p + Vector3(way.x * 1.2 + way.y * 2.0, 5.0, way.y * 1.2 - way.x * 2.0)
	cold.shadow_enabled = true
	add_child(cold)
	var breath := FoeKit.motes(Color(0.72, 0.78, 0.88), 26, 0.35, 0.05, 4.0)
	breath.gravity = Vector3(0, 0.05, 0)
	breath.emission_sphere_radius = 2.4
	breath.position = p + Vector3(way.x * 1.0, 1.6, way.y * 1.0)
	breath.visibility_range_end = 40.0
	add_child(breath)
	a.stuff_late.append(breath)
	_look(p + Vector3(-way.x * 0.2 - way.y * 0.9, 1.1, -way.y * 0.2 + way.x * 0.9) , "Look at the bank of ash", _seen, 2.1)
	_look(p + Vector3(-way.x * 0.1 + way.y * 1.5, 0.9, -way.y * 0.1 - way.x * 1.5), "Look at the smaller one", func() -> String:
		GameState.flags["al_small"] = true
		return "This one is new. The edges are quite sharp.\n\nIt is about your size. Nobody has ever sat in it.\n---\nThere is a hair laid along the arm of it, very straight, as a tailor might lay a thread to match the colour. It is as long as your arm, and it is red.\n---\nFlick: \"We're going. We're going NOW, please.\"", 1.7)
	for k in 5:                                    # the ash goes up off the top of it, always
		var t: float = k * 1.3
		AshKit.column(self, p + Vector3(cos(t) * 9.0, 30.0 + 5.0 * k, sin(t) * 9.0), 1.6, 3.2, 34.0, -0.55, 0.34)
	_look(p + Vector3(way.x, 0, way.y) * 13.5 + Vector3(0, 1.2, 0) + Vector3(-way.y, 0, way.x) * 4.0, "Look up at the tree", "It is dead. It has been dead for so long that there is nothing left in it to fall down.\n\nIt is exactly as big as the Roost.\n---\nFlick: \"Lots of trees are that big.\"\n---\nFlick: \"...I can't think of any others.\"", 4.5)


## The bank of ash under the Snag: the thing all the rest of it is about.
func _seen() -> String:
	var first: bool = not GameState.flag("al_tree")
	if first:
		GameState.flags["al_tree"] = true
		L.great_gone = true
		a.stale = true
		GameState.save_game()
	return "Somebody has sat here. The ash has packed round him while he did it, the way snow does, and kept the shape: the back, the long arms laid along the arms, the heels. Five points, over the head.\n\nHe was very tall, and he sat very still, for longer than it takes a tree to die.\n---\nYou hold your hand over it. It is as cold as the inside of a bell.\n\nHe is not here now." + ("\n---\nFlick, in a very small voice: \"There's another one next to it.\"" if first or not GameState.flag("al_small") else "")


func _process(delta: float) -> void:
	_t += delta
	for i in _hands.size():
		_hands[i].basis = (_hands[i].get_meta("home") as Basis) * Basis(Vector3(0, 0, 1), _t * [0.02, 0.24][i] + i * 2.0)
	var ember := get_tree().get_first_node_in_group("player") as EmberPlayer
	if ember == null:
		return
	six_box.enabled = int(GameState.flags.get("al_letter", 0)) == 1 and a.ash_at(six.x, six.z) < 0.7
	var off: float = Vector2(ember.global_position.x, ember.global_position.z).distance_to(L.TREE)
	if off < 6.0:
		if not _was_in:
			_was_in = true
			if not GameState.flag("al_tree"):
				a.say("It is not dark. There is a light in here with nothing giving it.\n\nIt is the first place in all this country where the ash is not moving.")
	elif off > 15.5:
		_was_in = false
		if GameState.flag("al_tree") and not GameState.flag("al_out") and GameState.message_text == "" and not ember.frozen:
			GameState.flags["al_out"] = true
			set_chairs()
			a.douse()
			GameState.save_game()
			a.say("Every fire on the road has gone out. There is no wind.\n---\nFlick: \"Ember. The chairs.\"\n---\nThey have all been turned round. They are facing north, over the hills: every one of them, right down to the little stool at the end.\n---\nFlick: \"What's north? There's nothing north. There's only -\"\n\nHe stops.\n\nFlick: \"There's only home.\"")
