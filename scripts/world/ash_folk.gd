class_name AshFolk
extends Node3D
## Who lives in the Ashlands. Dorcas, who has a doorstep and means to keep it; Ned, with one letter left; Ambrose, who counts.
## And somebody who is only ever a long way off, and is not there when she gets there.

const L := preload("res://scripts/world/ash_land.gd")
const PORCH := 1.55

var a: Ashlands
var home: StaticBody3D
var dorcas: Villager
var ned: Villager
var ambrose: Villager
var stove: Stove
var cup: Interactable
var grey: Node3D
var grey_n := 0
var marks: Array[Node3D] = []
var _grey_wait := 0.0
var _grey_down := -1.0
var _steam: CPUParticles3D


## Dorcas's stove. It stands at the foot of her steps, where the ash can get at it.
class Stove extends StaticBody3D:
	var lit := false
	var on_lit: Callable
	var buried: Callable
	var _fire: MeshInstance3D
	var _glow: OmniLight3D

	func _init() -> void:
		add_to_group("flare_target")
		set_meta("nobake", true)
		var iron: ShaderMaterial = AshKit.mat("iron")
		WorldProps.box(self, Vector3(0.95, 0.72, 0.70), Vector3(0, 0.60, 0), iron, Vector3.ZERO, true, 0.01)
		WorldProps.box(self, Vector3(1.06, 0.07, 0.80), Vector3(0, 0.99, 0), iron, Vector3.ZERO, false, 0.0)
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				WorldProps.part(self, AshKit.tube(Vector3(sx * 0.40, 0.28, sz * 0.27), Vector3(sx * 0.47, -0.05, sz * 0.32), 0.05, 0.035, 6), iron)
		WorldProps.box(self, Vector3(0.50, 0.34, 0.05), Vector3(-0.08, 0.60, 0.36), AshKit.mat("dark"), Vector3.ZERO, false, 0.0)
		_fire = WorldProps.box(self, Vector3(0.40, 0.24, 0.05), Vector3(-0.08, 0.59, 0.375), WorldProps._fire_mat("coals"), Vector3.ZERO, false, 0.0)
		for k in 4:
			WorldProps.box(self, Vector3(0.035, 0.32, 0.03), Vector3(-0.24 + k * 0.105, 0.60, 0.41), iron, Vector3.ZERO, false, 0.0)
		WorldProps.part(self, MeshKit.tube(PackedVector3Array([Vector3(0.28, 1.0, -0.18), Vector3(0.28, 1.9, -0.18), Vector3(0.34, 2.5, -0.20), Vector3(0.34, 3.0, -0.20)]), [0.085, 0.085, 0.085, 0.085], 9), iron)
		WorldProps.part(self, MeshKit.column([[0.0, 0.17, 0.17], [0.10, 0.05, 0.05]], 9), iron, Vector3(0.34, 3.08, -0.20))
		# the kettle: the one thing in the Ashlands that is properly polished
		var k2 := Vector3(-0.20, 1.03, 0.04)
		WorldProps.part(self, CanyonKit.lathe([[0.0, 0.0], [0.0, 0.17], [0.05, 0.205], [0.17, 0.19], [0.25, 0.11], [0.27, 0.10], [0.30, 0.03], [0.33, 0.035], [0.35, 0.0]], 16), WorldProps.mat("gold"), k2)
		WorldProps.part(self, AshKit.tube(k2 + Vector3(-0.15, 0.09, 0), k2 + Vector3(-0.33, 0.24, 0), 0.045, 0.024, 7, Vector3(-0.02, -0.02, 0)), WorldProps.mat("gold"))
		WorldProps.part(self, MeshKit.tube(MeshKit.bezier(k2 + Vector3(-0.13, 0.22, 0), k2 + Vector3(-0.12, 0.46, 0), k2 + Vector3(0.12, 0.46, 0), k2 + Vector3(0.13, 0.22, 0), 8), [0.014, 0.014, 0.016, 0.018, 0.018, 0.018, 0.016, 0.014, 0.014], 6), AshKit.mat("beam"))
		_glow = OmniLight3D.new()
		_glow.light_color = Color(1.0, 0.58, 0.25)
		_glow.light_energy = 1.7
		_glow.omni_range = 5.5
		_glow.position = Vector3(-0.1, 0.8, 1.0)
		add_child(_glow)
		burn(false)

	func burn(on: bool) -> void:
		lit = on
		_fire.visible = on
		_glow.visible = on

	func on_flare(at: Vector3) -> void:
		if lit or at.distance_to(global_position + Vector3(0, 0.7, 0)) > 2.8 or buried.call():
			return
		burn(true)
		Sfx.play("flame", -5.0)
		on_lit.call()


func _init(area: Ashlands) -> void:
	a = area
	name = "Folk"
	_dorcas()
	_ned()
	_ambrose()
	_grey()


func height_at(x: float, z: float) -> float:
	return a.height_at(x, z)


func _tea() -> int:
	return int(GameState.flags.get("al_tea", 0))


func _letter() -> int:
	return int(GameState.flags.get("al_letter", 0))


# ---------------------------------------------------------------- Dorcas

func _dorcas() -> void:
	var p: Vector3 = L.firm(L.HOME)
	home = WorldProps.body(self, p, -1.265)
	var b := home
	# on legs, because of the ash
	for sx: float in [-1.0, 0.0, 1.0]:
		for sz: float in [-1.0, 0.0, 1.0]:
			WorldProps.part(b, AshKit.tube(Vector3(sx * 2.75, -0.8, sz * 2.25), Vector3(sx * 2.65, PORCH, sz * 2.15), 0.17, 0.14, 8), AshKit.mat("beam"))
	for sx2: float in [-1.0, 1.0]:
		WorldProps.part(b, AshKit.tube(Vector3(sx2 * 2.7, 0.0, -2.2), Vector3(sx2 * 2.7, PORCH - 0.1, 0.0), 0.07, 0.07, 6), AshKit.mat("beam"))
	WorldProps.box(b, Vector3(6.1, 0.20, 5.3), Vector3(0, PORCH - 0.10, 0), AshKit.mat("boards"), Vector3.ZERO, true, 0.02)
	WorldProps.collider(b, Vector3(5.6, 1.3, 4.4), Vector3(0, 0.6, -0.2))
	# the house: one room, a round-topped roof, a window with a light in it, and a door that is actually blue
	var blue: ShaderMaterial = Mats.toon(Color(0.22, 0.42, 0.56), {"outline": 0.012, "grain": 0.3, "grain_scale": 7.0})
	var wall: ShaderMaterial = AshKit.dust(Color(0.68, 0.56, 0.42), Color(0.47, 0.37, 0.29), 2, {"dust": 0.4, "scale": 0.8, "outline": 0.014})
	var hz := -0.85
	WorldProps.box(b, Vector3(4.8, 2.15, 3.2), Vector3(0, PORCH + 1.07, hz), wall, Vector3.ZERO, true, 0.02)
	var arch := PackedVector3Array([Vector3(-2.75, PORCH + 2.10, hz), Vector3(2.75, PORCH + 2.10, hz)])
	WorldProps.part(b, MeshKit.tube(arch, [Vector2(1.95, 1.18), Vector2(1.95, 1.18)], 28, Vector3(0, 0, 1)), AshKit.dust(Color(0.45, 0.31, 0.27), Color(0.31, 0.22, 0.20), 3, {"dust": 0.85, "outline": 0.02, "scale": 1.7}))
	for k in 6:
		var x: float = -2.5 + k * 1.0
		WorldProps.part(b, MeshKit.tube(_hoop(Vector3(x, PORCH + 2.12, hz), 1.99, 1.22), _fat(13, 0.045), 6, Vector3.RIGHT), AshKit.mat("beam"))
	var roofc := CollisionShape3D.new()
	var cy := CylinderShape3D.new()
	cy.radius = 1.5
	cy.height = 5.5
	roofc.shape = cy
	roofc.rotation.z = PI * 0.5
	roofc.position = Vector3(0, PORCH + 1.78, hz)
	b.add_child(roofc)
	var fz: float = hz + 1.62
	WorldProps.box(b, Vector3(0.95, 1.85, 0.08), Vector3(1.15, PORCH + 0.95, fz), blue, Vector3.ZERO, false, 0.01)
	for sx3: float in [-1.0, 1.0]:
		WorldProps.box(b, Vector3(0.12, 2.0, 0.16), Vector3(1.15 + sx3 * 0.55, PORCH + 1.0, fz), AshKit.mat("beam"), Vector3.ZERO, false)
	WorldProps.box(b, Vector3(1.36, 0.14, 0.18), Vector3(1.15, PORCH + 1.98, fz), AshKit.mat("beam"), Vector3.ZERO, false)
	WorldProps.part(b, WorldProps.ball(), WorldProps.mat("gold"), Vector3(1.48, PORCH + 0.95, fz + 0.08), Vector3.ONE * 0.05)
	WorldProps.part(b, MeshKit.column([[-0.05, 0.50, 0.50], [0.05, 0.50, 0.50]], 22), WorldProps.mat("glass"), Vector3(-0.85, PORCH + 1.18, fz), Vector3.ONE, Vector3(PI * 0.5, 0, 0))
	WorldProps.part(b, MeshKit.ring(0.52, 0.52, Vector2(0.075, 0.085), 24, 7), blue, Vector3(-0.85, PORCH + 1.18, fz + 0.02), Vector3.ONE, Vector3(PI * 0.5, 0, 0))
	for r: float in [0.0, PI * 0.5]:
		WorldProps.box(b, Vector3(1.0, 0.05, 0.05), Vector3(-0.85, PORCH + 1.18, fz + 0.06), blue, Vector3(0, 0, r), false, 0.0)
	# the one geranium
	var gp := Vector3(-0.85, PORCH + 0.60, fz + 0.26)
	WorldProps.box(b, Vector3(1.15, 0.07, 0.34), gp - Vector3(0, 0.05, 0), AshKit.mat("beam"), Vector3.ZERO, false, 0.0)
	WorldProps.part(b, MeshKit.column([[0.0, 0.10, 0.10], [0.17, 0.14, 0.14], [0.18, 0.16, 0.16], [0.22, 0.16, 0.16]], 12), AshKit.mat("clay"), gp)
	WorldProps.part(b, CanyonKit.plant("al_geranium", 14, 0.30, 0.035, 0.55), AshKit.mat("leaf"), gp + Vector3(0, 0.20, 0))
	for k2 in 7:
		var t: float = k2 * 2.4
		var o := Vector3(cos(t) * 0.13, 0.42 + 0.05 * sin(k2 * 3.0), sin(t) * 0.11)
		for j in 4:
			WorldProps.part(b, WorldProps.ball(), AshKit.mat("red"), gp + o + Vector3(cos(j * 1.57), 0.25 * (j % 2), sin(j * 1.57)) * 0.034, Vector3.ONE * 0.031)
	# rail, steps, broom, buckets, washing
	for x2: float in [-2.9, -1.7, -0.5, 0.45, 2.3, 2.95]:
		WorldProps.part(b, AshKit.tube(Vector3(x2, PORCH, 2.5), Vector3(x2, PORCH + 0.92, 2.5), 0.05, 0.045, 6), AshKit.mat("beam"))
	for e: Array in [[-2.95, 0.5], [2.25, 3.0]]:
		WorldProps.part(b, AshKit.tube(Vector3(e[0], PORCH + 0.92, 2.5), Vector3(e[1], PORCH + 0.92, 2.5), 0.05, 0.05, 6, Vector3(0, -0.03, 0)), AshKit.mat("beam"))
		WorldProps.collider(b, Vector3(float(e[1]) - float(e[0]), 1.0, 0.1), Vector3((float(e[0]) + float(e[1])) * 0.5, PORCH + 0.5, 2.5))
	for k3 in 5:
		var y: float = PORCH - 0.31 * (k3 + 1)
		WorldProps.box(b, Vector3(1.55, 0.13, 0.42), Vector3(1.38, y - 0.05, 2.82 + k3 * 0.36), AshKit.mat("boards"), Vector3.ZERO, false, 0.02)
	WorldProps.collider(b, Vector3(1.6, 0.12, 2.65), Vector3(1.38, PORCH * 0.5 - 0.06, 3.60), Vector3(0.70, 0, 0))
	for sx4: float in [-1.0, 1.0]:
		WorldProps.part(b, AshKit.tube(Vector3(1.38 + sx4 * 0.72, PORCH - 0.2, 2.65), Vector3(1.38 + sx4 * 0.72, -0.35, 4.75), 0.07, 0.07, 6), AshKit.mat("beam"))
	WorldProps.part(b, AshKit.tube(Vector3(-2.3, PORCH, 0.95), Vector3(-2.15, PORCH + 1.55, 0.82), 0.022, 0.020, 6), WorldProps.mat("pale_wood"))
	WorldProps.part(b, MeshKit.column([[0.0, 0.17, 0.07], [0.30, 0.10, 0.06], [0.36, 0.03, 0.03]], 10), WorldProps.mat("hay"), Vector3(-2.31, PORCH, 0.96))
	for q: Array in [[2.45, 1.4, 0.30], [2.62, 0.75, 0.25]]:
		WorldProps.part(b, CanyonKit.lathe([[0.0, 0.0], [0.0, float(q[2]) * 0.62], [float(q[2]) * 1.15, float(q[2]) * 0.86], [float(q[2]) * 1.15, float(q[2]) * 0.74], [float(q[2]) * 0.8, float(q[2]) * 0.70], [float(q[2]) * 0.78, 0.0]], 14), AshKit.mat("iron"), Vector3(q[0], PORCH, q[1]))
	dorcas = Villager.new({"robe": Color(0.72, 0.34, 0.20), "hair": Color(0.82, 0.80, 0.77), "apron": true, "scale": 1.02}, [_dorcas_says])
	dorcas.trader = "dorcas"
	dorcas.position = b.transform * Vector3(0.35, PORCH, 1.75)
	dorcas.rotation.y = b.rotation.y
	add_child(dorcas)
	a.spots["dorcas"] = [b.transform * Vector3(1.4, PORCH, 1.85), b.rotation.y - PI * 0.5]
	a.spots["steps"] = [L.firm(_flat(b.transform * Vector3(1.4, 0, 5.4))), b.rotation.y + PI]
	stove = Stove.new()
	var sp: Vector3 = L.firm(_flat(b.transform * Vector3(-1.5, 0, 4.7)))
	stove.position = sp
	stove.rotation.y = b.rotation.y
	stove.buried = func() -> bool: return a.ash_at(sp.x, sp.z) > 0.45
	stove.on_lit = _stove_lit
	add_child(stove)
	a.spots["stove"] = [L.firm(_flat(b.transform * Vector3(-1.6, 0, 6.4))), b.rotation.y + PI]
	_steam = FoeKit.motes(Color(0.92, 0.92, 0.92), 16, 0.9, 0.16, 1.2)
	_steam.emission_sphere_radius = 0.04
	_steam.gravity = Vector3(0, 0.5, 0)
	_steam.position = stove.transform * Vector3(-0.54, 1.30, 0.04)
	_steam.visibility_range_end = 40.0
	add_child(_steam)
	# a chair by it that is hers, and one that is not anybody's yet
	for c: Array in [[-3.0, 5.1, 0.9, 0], [-0.1, 5.5, -0.8, 1]]:
		var at: Vector3 = L.firm(_flat(b.transform * Vector3(c[0], 0, c[1])))
		var cb := WorldProps.body(self, at, b.rotation.y + float(c[2]))
		WorldProps.part(cb, AshKit.chair(c[3]), AshKit.dust(Color(0.52, 0.36, 0.24), Color(0.36, 0.24, 0.17), 2, {"dust": 0.25, "outline": 0.010}))
		WorldProps.collider(cb, Vector3(0.5, 0.95, 0.5), Vector3(0, 0.47, 0))
	cup = Interactable.new("Sit down for a cup of tea", 2.0, _sit)
	cup.position = stove.transform * Vector3(0.9, 0.9, 1.0)
	add_child(cup)
	if _tea() >= 2 or GameState.flag("al_stove"):
		stove.burn(true)
		a.stuff_late.append(_steam)
	cup.enabled = _tea() >= 2
	var l0 := L.firm(_flat(b.transform * Vector3(-3.4, 0, 1.6)))
	var l1 := L.firm(_flat(b.transform * Vector3(-7.6, 0, 0.4)))
	_washing(l0, l1)


func _flat(p: Vector3) -> Vector2:
	return Vector2(p.x, p.z)


func _hoop(c: Vector3, rz: float, ry: float) -> PackedVector3Array:
	var pts := PackedVector3Array()
	for k in 13:
		var t: float = PI * k / 12.0
		pts.append(c + Vector3(0, sin(t) * ry, cos(t) * rz))
	return pts


func _fat(n: int, r: float) -> Array:
	var out: Array = []
	for k in n:
		out.append(r)
	return out


## Her washing. It used to be all colours.
func _washing(p0: Vector3, p1: Vector3) -> void:
	for p: Vector3 in [p0, p1]:
		var b := WorldProps.body(self, p)
		WorldProps.part(b, AshKit.tube(Vector3(0, -0.4, 0), Vector3(0.04, 3.1, 0), 0.075, 0.055, 7), AshKit.mat("beam"))
		WorldProps.cyl(b, 0.10, 3.0)
	var top0: Vector3 = p0 + Vector3(0.04, 3.05, 0)
	var top1: Vector3 = p1 + Vector3(0.04, 3.05, 0)
	CanyonKit.rope(self, top0, top1, 0.32, 0.014)
	var cloth := CanyonKit.Cloth.new()
	var along: Vector3 = (top1 - top0).normalized()
	for k in 5:
		var f: float = 0.14 + 0.18 * k
		var c: Vector3 = top0.lerp(top1, f) - Vector3(0, sin(f * PI) * 0.32, 0)
		var w: float = [0.34, 0.22, 0.40, 0.18, 0.30][k]
		var h: float = [0.95, 0.70, 1.05, 0.62, 0.85][k]
		cloth.strip(c - along * w, c + along * w, c - along * w * 0.95 - Vector3(0, h, 0), c + along * w * 0.95 - Vector3(0, h, 0), [Color(0.62, 0.60, 0.60), Color(0.55, 0.55, 0.58), Color(0.67, 0.65, 0.63), Color(0.78, 0.22, 0.13), Color(0.58, 0.57, 0.57)][k], 5)
	CanyonKit.hang(self, cloth, "cloth", 120.0)


func _stove_lit() -> void:
	GameState.flags["al_stove"] = true
	_steam.emitting = true
	if _tea() == 1:
		a.say("The stove is burning, and the kettle starts to sing.\n---\nDorcas calls from the porch: \"Is that MY KETTLE?\"")
	GameState.save_game()


func _dorcas_says() -> String:
	if GameState.flag("al_out") and not GameState.flag("al_dorcas_after"):
		GameState.flags["al_dorcas_after"] = true
		a.say("Dorcas: \"You've been in under that tree, haven't you? I can see it in your face.\"\n---\nDorcas: \"I went as far as the door once, when I was young. I thought that somebody was in there. So I said good afternoon, and I left again.\"\n---\nDorcas: \"He's not there anymore? Oh dear. Then somebody else has got him now.\"\n\nShe looks at the ground for a while.\n\nDorcas: \"Come and have a cup of tea.\"")
		return " "
	match _tea():
		0:
			GameState.flags["al_tea"] = 1
			a.errand("hottea", 1, "One Hot Cup")
			a.say("Dorcas: \"Visitors! How nice! Mind the step, I only swept it this morning.\"\n\nThere is a huge pile of ash where the step should be.\n---\nDorcas: \"I've lived here for thirty-one years. I like the quiet.\"\n---\nDorcas: \"I only wish I could have a hot cup of tea. My stove is under all that ash. When I light a fire, the ash comes, because it always goes to the WARMEST thing it can find. It doesn't mean any harm.\"\n---\nDorcas: \"If only there was something warmer somewhere else! There used to be fires all along the road. The ash would go to those instead.\"")
			return " "
		1:
			if GameState.flag("al_stove"):
				GameState.flags["al_tea"] = 2
				a.errand("hottea", 2, "One Hot Cup")
				GameState.add_sunstones(60)
				cup.enabled = true
				a.say("She closes her eyes and drinks the whole cup.\n---\nDorcas: \"I've waited thirty-one years for this. It wants sugar, though.\"\n---\nDorcas: \"Here, these are for you. I find them when I sweep.\"\n\nShe gives you 60 SUNSTONES.\n---\nDorcas: \"Come back for tea whenever you like. I don't get many visitors.\"")
				GameState.save_game()
				return " "
			if a.ash_at(stove.position.x, stove.position.z) <= 0.45:
				return "Dorcas: \"There's my step! And my stove! Quick, before the ash comes back. Have you got a light?\""
			return "Dorcas: \"The nearest road fire is just up there, by the gate. The wood is all ready. Could you light it for me?\""
	if not GameState.flag("al_n1") and _letter() == 0:
		GameState.flags["al_n1"] = true
		return "Dorcas: \"There's a boy down in Lamp Row with a letter. He can't find the right house, the poor thing. Maybe you can help him.\""
	if not GameState.flag("al_n2") and not GameState.flag("al_out"):
		GameState.flags["al_n2"] = true
		a.say("Dorcas: \"That big pile of ash by the tree never goes to the fires. I think it has found something it likes better.\"\n---\nDorcas: \"You'd need something even warmer than a fire to move it. I don't know what that could be.\"")
		return " "
	if GameState.flag("game_done"):
		return str(AfterWords.lines_for("Dorcas", "ashlands")[0])
	return str(Villager.by_story([
		["flag:al_out", "Dorcas: \"All that ash used to lie on my step in the evening. Now it doesn't seem to know where to go.\""],
		["night", "Dorcas: \"I think there used to be more stars in the sky. Do you remember that, too?\""],
		["", "Dorcas: \"Sometimes a tall man stands on the hills, a long way off. If you see him, don't wave. I waved at him once, and I wish I hadn't.\""]]).call())


func _sit() -> void:
	GameState.heal_full()
	var filled: bool = Flask.empties() > 0
	Flask.fill(3)
	var late: bool = GameState.is_night()
	GameState.set_time(7.5 if late else 19.6)
	Sfx.play("item", -10.0, 0.8)
	a.say("The tea is strong and very hot. You sit and talk for a while.\n\n%s All your hearts are full again." % ("When you look up, it is morning." if late else "When you look up, it is evening."))
	if filled:
		GameState.show_message("Dorcas has filled your flask, too.")


# ---------------------------------------------------------------- Ned

func _ned() -> void:
	var p := Vector2(53.0, -30.5)
	ned = Villager.new({"robe": Color(0.22, 0.30, 0.46), "hair": Color(0.72, 0.50, 0.26), "hat": "cap", "basket": false, "scale": 0.96}, [_ned_says])
	ned.position = Vector3(p.x, a.height_at(p.x, p.y), p.y)
	ned.rotation.y = 0.9
	ned.add_to_group("al_floats")
	add_child(ned)
	a.spots["ned"] = [L.firm(p), 0.9]
	# his bicycle, and a sack with nothing in it
	var b := WorldProps.body(self, L.firm(Vector2(55.4, -32.4)), 0.4)
	b.rotation.z = 0.20
	for z: float in [-0.56, 0.56]:
		WorldProps.part(b, MeshKit.ring(0.36, 0.36, Vector2(0.028, 0.028), 24, 6), AshKit.mat("iron"), Vector3(0, 0.37, z), Vector3.ONE, Vector3(0, 0, PI * 0.5))
		for k in 8:
			var t: float = TAU * k / 8.0
			WorldProps.part(b, MeshKit.tube(PackedVector3Array([Vector3(0, 0.37, z), Vector3(0, 0.37 + sin(t) * 0.35, z + cos(t) * 0.35)]), [0.006, 0.006], 4), AshKit.mat("iron"))
	var red := AshKit.dust(Color(0.62, 0.20, 0.14), Color(0.42, 0.13, 0.10), 0, {"dust": 0.35, "outline": 0.008})
	for e: Array in [[Vector3(0, 0.37, -0.56), Vector3(0, 0.36, -0.06)], [Vector3(0, 0.37, -0.56), Vector3(0, 0.80, -0.22)], [Vector3(0, 0.36, -0.06), Vector3(0, 0.88, -0.26)], [Vector3(0, 0.36, -0.06), Vector3(0, 0.80, 0.36)], [Vector3(0, 0.80, -0.22), Vector3(0, 0.84, 0.36)], [Vector3(0, 0.37, 0.56), Vector3(0, 1.0, 0.33)]]:
		WorldProps.part(b, MeshKit.tube(PackedVector3Array([e[0], e[1]]), [0.022, 0.022], 6), red)
	WorldProps.part(b, AshKit.tube(Vector3(-0.27, 1.02, 0.24), Vector3(0.27, 1.02, 0.24), 0.018, 0.018, 6, Vector3(0, 0.02, 0.10)), AshKit.mat("iron"))
	WorldProps.part(b, MeshKit.round_box(Vector3(0.15, 0.06, 0.27), 0.03), AshKit.mat("beam"), Vector3(0, 0.91, -0.28))
	WorldProps.part(b, MeshKit.round_box(Vector3(0.34, 0.24, 0.26), 0.04, 0.02), AshKit.mat("boards"), Vector3(0, 0.98, 0.62))
	WorldProps.collider(b, Vector3(0.3, 1.0, 1.7), Vector3(0, 0.5, 0))


func _ned_says() -> String:
	match _letter():
		0:
			GameState.flags["al_letter"] = 1
			a.errand("letter", 1, "Number Six")
			a.say("Ned: \"Excuse me, do you live at Number Six? No, I didn't think so.\"\n---\nNed: \"I have one letter left, and it's for NUMBER SIX, LAMP ROW. I found Three and Four, and I found Five and Seven. But I've been looking for Six for days!\"\n---\nFlick: \"Isn't it on the other side of the road?\"\n\nNed does not say anything for a while.\n\nNed: \"Oh. The evens are on the other side of the road.\"\n---\nNed looks at the other side of the road, which is deep under ash. Then he gives you the letter.")
			return " "
		1:
			return str(Villager.by_story([
				["flag:al_seen_f2", "Ned: \"All the ash on that side just got up and left! You could go and look for the house now. I'm a bit scared of it.\"\n\n(Number Six is on the north side of Lamp Row, at the east end.)"],
				["", "Ned: \"My gran told me that the ash goes to the road fires. The one for that end is down the south road, past the lamps. But I don't have anything to light it with.\""]]).call())
		2:
			GameState.flags["al_letter"] = 3
			a.errand("letter", 2, "Number Six")
			a.say("Ned: \"Did you find it? Did you put the letter in the box?\"\n\nYou tell him what happened, and he turns pale.\n---\nNed: \"Somebody is living in there?\"\n---\nNed: \"Well, at least it's delivered. That was the very last one. Thank you!\"\n\nHe turns his bag upside down, and something falls out.")
			GameState.add_shard()
			GameState.save_game()
			return " "
	if not GameState.flag("al_reply"):
		GameState.flags["al_reply"] = true
		a.say("Ned: \"Something strange happened. I went back to look at the letterbox at Number Six, and there was a letter coming OUT of it.\"\n---\nThe envelope is soft and grey. There is no name on it, only a small drawing of someone with long hair.\n\nThere are two words inside:\n\nNOT LONG.\n---\nFlick: \"Not long until what? I don't like this, Ember.\"")
		return " "
	if GameState.flag("game_done"):
		return str(AfterWords.lines_for("Ned", "ashlands")[0])
	return "Ned: \"I'm going to take a week off. And then I'll ask for a nice town to work in, with people in it.\""


## At the door of Number Six.
func post() -> void:
	if _letter() != 1:
		return
	GameState.flags["al_letter"] = 2
	a.stuff.six_box.enabled = false
	Sfx.play("block", -12.0, 1.5)
	a.stuff.light_six(true)
	a.say("You push the letter through the slot in the door, and you hear it fall on the floor.\n---\nThen somebody inside picks it up.\n---\nYou hear someone open the envelope, very slowly.\n---\nFlick: \"But that house is full of ash, right up to the ceiling. I can see it through the letterbox!\"\n---\nBehind you, a street lamp goes on.")
	GameState.save_game()


# ---------------------------------------------------------------- Ambrose

func _ambrose() -> void:
	var p := Vector2(-61.0, 36.5)
	ambrose = Villager.new({"robe": Color(0.34, 0.42, 0.32), "hair": Color(0.60, 0.57, 0.52), "hat": "straw", "beard": true, "staff": false, "scale": 1.05}, [_ambrose_says])
	ambrose.position = Vector3(p.x, a.height_at(p.x, p.y), p.y)
	ambrose.rotation.y = 0.6
	ambrose.add_to_group("al_floats")
	add_child(ambrose)
	a.spots["ambrose"] = [L.firm(p), 0.6]
	var b := WorldProps.body(self, L.firm(p + Vector2(-2.6, 1.8)), 0.5)
	WorldProps.box(b, Vector3(1.5, 0.07, 0.8), Vector3(0, 0.80, 0), AshKit.mat("boards"), Vector3.ZERO, false, 0.01)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			WorldProps.part(b, AshKit.tube(Vector3(sx * 0.66, -0.2, sz * 0.32), Vector3(sx * 0.62, 0.79, sz * 0.30), 0.035, 0.035, 6), AshKit.mat("beam"))
	WorldProps.collider(b, Vector3(1.5, 0.95, 0.8), Vector3(0, 0.42, 0))
	for k in 5:
		WorldProps.box(b, Vector3(0.30, 0.06, 0.22), Vector3(-0.45 + 0.02 * k, 0.87 + k * 0.062, 0.05), WorldProps.cloth([Color(0.42, 0.20, 0.16), Color(0.24, 0.32, 0.38), Color(0.52, 0.46, 0.30), Color(0.28, 0.36, 0.26), Color(0.42, 0.34, 0.40)][k]), Vector3(0, 0.2 * sin(k * 2.0), 0), false, 0.0)
	WorldProps.box(b, Vector3(0.42, 0.012, 0.30), Vector3(0.20, 0.845, 0.04), CanyonKit.mat("white"), Vector3(0, 0.25, 0), false, 0.0)
	WorldProps.part(b, MeshKit.column([[0.0, 0.05, 0.05], [0.07, 0.045, 0.045], [0.09, 0.025, 0.025]], 9), AshKit.mat("pane"), Vector3(0.52, 0.835, -0.16))
	for k2 in 7:                                   # labels, on strings
		WorldProps.box(b, Vector3(0.10, 0.012, 0.06), Vector3(0.05 + 0.07 * k2, 0.845, 0.27 + 0.02 * sin(k2 * 3.0)), CanyonKit.mat("white"), Vector3(0, k2 * 0.9, 0), false, 0.0)


func _ambrose_says() -> String:
	if GameState.flag("al_out"):
		if not GameState.flag("al_amb2"):
			GameState.flags["al_amb2"] = true
			return "Ambrose: \"I only turned around to sharpen my pencil!\"\n\nHe is holding on to his table.\n\nAmbrose: \"Then all the chairs had moved. All ninety-nine of them, and I didn't hear a sound.\""
		return "Ambrose: \"All the chairs are facing north now. What is there to see in the north? I don't like it at all.\""
	if not GameState.flag("al_amb"):
		GameState.flags["al_amb"] = true
		a.say("Ambrose: \"Please don't sit on anything! I've put a number on every single thing here.\"\n---\nAmbrose: \"Things that were burned end up here, and I'm writing a list of them. I've finished the spoons already.\"\n---\nAmbrose: \"There were ninety-eight chairs on Monday. I counted them twice. This morning there were ninety-nine.\"\n---\nFlick: \"Which one is new?\"\n\nAmbrose: \"I'd rather not know.\"")
		return " "
	if randf() < 0.35:
		return "Ambrose: \"Have you seen that giant stone hand? I think it was made to hold something. Something round, about this big.\""
	return str(Villager.by_story([
		["flag:al_seen_f1&flag:al_seen_f2&flag:al_seen_f3&flag:al_seen_f4", "Ambrose: \"You've lit all four fires, but that big pile of ash by the tree still doesn't move. So it doesn't want a fire. There must be something it thinks is even warmer.\n\nThe people who painted the old hall knew what it was. But the hall is under the ash, and I've only seen the tops of the columns.\""],
		["", "Ambrose: \"There's a wall with old paintings on it, east of here, between the columns. It's under the ash now. I saw it once, when somebody had lit the south fire. It shows a girl, and a hill that follows her.\""]]).call())


# ---------------------------------------------------------------- the one who is not there

const WATCH: Array[Vector2] = [Vector2(-22, -78), Vector2(52, 44), Vector2(-112, 6)]
const MARKS: Array[String] = [
	"There is a ring here without any ash. Somebody stood in the middle of it.\n\nAsh covers everything in this place, but it has gone round this.\n---\nFlick: \"It's really cold here. Can you feel it?\"",
	"There is another ring without any ash.\n---\nFlick: \"You can see the whole road from here. He was watching us, Ember.\"",
	"This is the third ring, and there are two footprints in it this time.\n\nOne is long and deep. The other one is as small as your own boot. It has been made again and again, as if somebody had been practicing."]

func _grey() -> void:
	grey = Node3D.new()
	add_child(grey)
	var mi := WorldProps.part(grey, AshKit.grey_one(), AshKit.mat("grey_one"))
	mi.set_meta("nobake", true)
	grey.visible = false
	for i in WATCH.size():
		if GameState.flag("al_watch%d" % i):
			_mark(i)
	while grey_n < WATCH.size() and GameState.flag("al_watch%d" % grey_n):
		grey_n += 1


func _mark(i: int) -> void:
	var p: Vector2 = WATCH[i]
	var m := Node3D.new()
	m.add_to_group("al_floats")
	add_child(m)
	m.position = Vector3(p.x, a.height_at(p.x, p.y), p.y)
	# (the mark itself is drawn into the ground, so that it lies on whatever is there: see the ground's shader)
	var at := PackedVector3Array()
	for k in WATCH.size():
		at.append(Vector3(WATCH[k].x, WATCH[k].y, 1.0 if k <= i and (k == i or GameState.flag("al_watch%d" % k)) else 0.0))
	a._mat.set_shader_parameter("marks", at)
	WorldProps.plaque(m, Vector3(0, 0.8, 0), "Look at the ground", MARKS[i], 2.4)
	marks.append(m)


func _process(delta: float) -> void:
	_steam.visible = stove.lit
	var ember := get_tree().get_first_node_in_group("player") as EmberPlayer
	if ember == null or grey_n >= WATCH.size():
		return
	var p: Vector2 = WATCH[grey_n]
	var d: float = Vector2(ember.global_position.x, ember.global_position.z).distance_to(p)
	if _grey_down >= 0.0:
		_grey_down += delta
		grey.position.y -= delta * 2.4
		if _grey_down > 1.6:
			_grey_down = -1.0
			grey.visible = false
			GameState.flags["al_watch%d" % grey_n] = true
			_mark(grey_n)
			grey_n += 1
			_grey_wait = 25.0
		return
	if grey.visible:
		grey.position.y = a.height_at(p.x, p.y)
		grey.rotation.y = lerp_angle(grey.rotation.y, atan2(ember.global_position.x - p.x, ember.global_position.z - p.y), 1.0 - exp(-0.8 * delta))
		if d < 38.0:
			_grey_down = 0.0                       # he goes down into it the way anybody else goes down a stair
			Sfx.play("wisp", -14.0, 0.4)
			if not GameState.flag("al_grey_told"):
				GameState.flags["al_grey_told"] = true
				a.say("Flick: \"There was somebody up there on the hill, and he was looking at us!\"\n---\nFlick: \"He didn't walk away. He just went DOWN, into the ground.\"")
		elif d > 175.0:
			grey.visible = false
		return
	_grey_wait -= delta
	if _grey_wait <= 0.0 and d > 62.0 and d < 160.0 and not ember.frozen:
		grey.position = Vector3(p.x, a.height_at(p.x, p.y), p.y)
		grey.rotation.y = atan2(ember.global_position.x - p.x, ember.global_position.z - p.y)
		grey.visible = true
