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
		a.say("The stove takes. The kettle ticks, and shifts about, and begins to sing.\n---\nDorcas, from the porch: \"Is that MY KETTLE?\"")
	GameState.save_game()


func _dorcas_says() -> String:
	if GameState.flag("al_out") and not GameState.flag("al_dorcas_after"):
		GameState.flags["al_dorcas_after"] = true
		a.say("Dorcas: \"You've been in under the tree. It's all right. It's in your face.\"\n---\nDorcas: \"I went as far as the door, once, when I was young and stupid. It was ajar. I thought: there's somebody in. So I said good afternoon, and came away.\"\n---\nDorcas: \"He's not there now? Well. Then somebody else has got him.\"\n\nShe looks at her clean step for a while.\n\nDorcas: \"Have a cup of tea.\"")
		return " "
	match _tea():
		0:
			GameState.flags["al_tea"] = 1
			a.errand("hottea", 1, "One Hot Cup")
			a.say("Dorcas: \"Visitors! Mind the step. There IS one. I swept it this morning.\"\n\nThere is a large hill of ash where the step would be.\n---\nDorcas: \"Thirty-one years. I came for the quiet. It's very good quiet. I wouldn't go back to the other kind.\"\n---\nDorcas: \"The one thing is, I can't have a hot cup of tea. The stove's down there. I light it, the kettle gets warm, and all that comes over to see. It goes to whatever's WARMEST, you know. It doesn't mean any harm. It just wants to be near.\"\n---\nDorcas: \"If there was something warmer, somewhere else. There were fires all along the road, once. You'd see the drifts going from one to the next, like cows.\"")
			return " "
		1:
			if GameState.flag("al_stove"):
				GameState.flags["al_tea"] = 2
				a.errand("hottea", 2, "One Hot Cup")
				GameState.add_sunstones(60)
				cup.enabled = true
				a.say("She drinks the whole of it, standing up, with her eyes shut. Nobody says anything.\n---\nDorcas: \"Thirty-one years. ...It wants sugar.\"\n---\nDorcas: \"Here. I find these when I sweep.\"\n\nShe gives you 60 SUNSTONES.\n---\nDorcas: \"There's always a cup now. You sit down whenever you're passing. Nobody's ever passing, so that's you.\"")
				GameState.save_game()
				return " "
			if a.ash_at(stove.position.x, stove.position.z) <= 0.45:
				return "Dorcas: \"There's my step! And my STOVE! Quick, before it thinks better of it. Have you got a light?\""
			return "Dorcas: \"The nearest road-fire's just up there, by the gate. It's laid. It's been laid since before I came. I never had the heart: if I lit it, it'd only go out, and then I'd know.\""
	if not GameState.flag("al_n1") and _letter() == 0:
		GameState.flags["al_n1"] = true
		return "Dorcas: \"There's a boy down in the Row with a letter. He's been there since Tuesday. I don't know which Tuesday.\""
	if not GameState.flag("al_n2") and not GameState.flag("al_out"):
		GameState.flags["al_n2"] = true
		a.say("Dorcas: \"That big drift at the Snag never goes to the fires. I used to think it was too heavy. Now I think it's found something it likes better than a fire. Or something's told it to stay.\"\n---\nDorcas: \"You'd want something warmer than a fire. I don't know what that would be. I've only got a kettle.\"")
		return " "
	return str(Villager.by_story([
		["flag:al_out", "Dorcas: \"It used to come and lie on my step of an evening, all that. Now it doesn't seem to know where to go.\""],
		["night", "Dorcas: \"There used to be more stars. I didn't like to say anything.\""],
		["", "Dorcas: \"If you ever see somebody standing on a dune, a long way off, and you think, he's tall: don't wave. I waved.\""]]).call())


func _sit() -> void:
	GameState.heal_full()
	var late: bool = GameState.is_night()
	GameState.set_time(7.5 if late else 19.6)
	Sfx.play("item", -10.0, 0.8)
	a.say("The tea is very strong, and it is hot all the way down. You talk about nothing in particular.\n\n%s Your hearts are whole." % ("When you look up it is getting light, as far as it does." if late else "When you look up it is evening, as far as it is."))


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
			a.say("Ned: \"You're not Number Six, are you? No. It'd be on you somewhere.\"\n---\nNed: \"One letter. It was in the bag when I got the bag, and it was in the bag when my gran had the bag. NUMBER SIX, LAMP ROW. I've done Three. I've done Four. I've found Five, and Seven, and I've walked up and down between them for DAYS.\"\n---\nFlick: \"It'll be on the other side of the road.\"\n\nThere is a long silence.\n\nNed: \"...The evens are on the other side of the road.\"\n---\nNed looks across the road, at about thirty feet of ash. Then he gives you the letter.")
			return " "
		1:
			return str(Villager.by_story([
				["flag:al_seen_f2", "Ned: \"It all WENT. That end of the street, up it got, and off. I'd go and look for you, only I've gone off the idea a bit.\"\n\n(Number Six is on the north side of Lamp Row, at the east end.)"],
				["", "Ned: \"My gran said the drifts go to the road-fires. The one for this end's down the south road, past the lamps. I haven't got a light. We're not allowed, with the post.\""]]).call())
		2:
			GameState.flags["al_letter"] = 3
			a.errand("letter", 2, "Number Six")
			a.say("Ned: \"Did you do it? Was there a box? Did it go IN?\"\n\nYou tell him all of it. He goes a bit pale at the part about the envelope.\n---\nNed: \"There's been somebody IN?\"\n---\nNed: \"Well - then that's delivered. That's properly delivered, that is. That's the whole round.\"\n\nHe turns the bag upside down, to see how it looks empty, and something falls out.")
			GameState.add_shard()
			GameState.save_game()
			return " "
	if not GameState.flag("al_reply"):
		GameState.flags["al_reply"] = true
		a.say("Ned: \"Oh. This came. I went to have a look at the box, just from the gate, and there was one coming OUT of it.\"\n---\nIt is an envelope, grey, quite soft. There is no name on it. Somebody has done a small drawing of some hair.\n\nInside there are two words.\n\nNOT LONG.\n---\nFlick: \"What was in the one we POSTED?\"")
		return " "
	return "Ned: \"I'm going to have a week off, and then I'm going to ask for a town.\""


## At the door of Number Six.
func post() -> void:
	if _letter() != 1:
		return
	GameState.flags["al_letter"] = 2
	a.stuff.six_box.enabled = false
	Sfx.play("block", -12.0, 1.5)
	a.stuff.light_six(true)
	a.say("The flap is stiff. The letter goes through, and you hear it land on the mat.\n---\nThen, inside, quite close to the door, somebody picks it up.\n---\nThere is the sound of an envelope being opened, carefully, with a thumb.\n---\nFlick: \"That house is FULL. It's full to the ceiling. I can see it through the letterbox.\"\n---\nBehind you, one of the street lamps comes on.")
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
			return "Ambrose: \"I only turned round to sharpen my pencil.\"\n\nHe is holding on to the table.\n\nAmbrose: \"Ninety-nine chairs. I never heard one of them SCRAPE.\""
		return "Ambrose: \"North. What does one watch, to the north? ...I'm going to put my own chair the other way. On principle.\""
	if not GameState.flag("al_amb"):
		GameState.flags["al_amb"] = true
		a.say("Ambrose: \"Don't sit on anything! It's all numbered.\"\n---\nAmbrose: \"I'm cataloguing. Everything that was ever burned blows here in the end, and somebody ought to write it down. I've done the spoons.\"\n---\nAmbrose: \"There were ninety-eight chairs on Monday. I counted them twice. I make it ninety-nine this morning.\"\n---\nFlick: \"Which one's new?\"\n\nAmbrose: \"I've been trying not to work that out.\"")
		return " "
	if randf() < 0.35:
		return "Ambrose: \"That stone hand is catalogued as HAND, STONE, LARGE. Purpose: holding something. I was rather pleased with that.\""
	return str(Villager.by_story([
		["flag:al_seen_f1&flag:al_seen_f2&flag:al_seen_f3&flag:al_seen_f4", "Ambrose: \"You've lit all four, and that great heap against the Snag has never so much as looked up. So it isn't FIRES it wants. There's something it thinks is warmer.\n\nThe people who painted the hall knew. I've only ever seen the top of the columns.\""],
		["", "Ambrose: \"There's a wall with pictures on it, out east of here, among the columns. It's under the ash. I had one good look when I was a student, and somebody had lit the south fire. A girl, taking something for a walk.\""]]).call())


# ---------------------------------------------------------------- the one who is not there

const WATCH: Array[Vector2] = [Vector2(-22, -78), Vector2(52, 44), Vector2(-112, 6)]
const MARKS: Array[String] = [
	"A ring of bare ground, a long stride across, where somebody stood.\n\nThe ash goes to everything else. It has gone round this.\n---\nFlick: \"It's cold. Feel it. It's like the bit of the bed where nobody's been.\"",
	"Another of them. The ash has drawn back from it on every side, and it has not come in again.\n---\nFlick: \"You can see the whole road from here. You can see everywhere we've BEEN.\"",
	"The third. There are two marks this time.\n\nOne is long, and deep at the heel. The other is beside it, and it is about as big as your own boot. It has been put down very neatly, several times over, as if somebody were practising."]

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
				a.say("Flick: \"There was somebody up there. On the ridge. He was looking at us.\"\n---\nFlick: \"He didn't walk off. He went DOWN.\"")
		elif d > 175.0:
			grey.visible = false
		return
	_grey_wait -= delta
	if _grey_wait <= 0.0 and d > 62.0 and d < 160.0 and not ember.frozen:
		grey.position = Vector3(p.x, a.height_at(p.x, p.y), p.y)
		grey.rotation.y = atan2(ember.global_position.x - p.x, ember.global_position.z - p.y)
		grey.visible = true
