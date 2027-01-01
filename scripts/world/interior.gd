class_name Interior
extends Node3D
## The inside of a Hearthvale hut: one round room under the thatch, a hearth, and whoever lives there.
## main.goto(<id>) builds one; the door leads back to that hut's doorstep in the village.
##   home         Ember's own house: her bed (sleep to change the hour), her savings, Flick's nest
##   smithy       Smith Orra's shop: one menu (ShopMenu) from her or from anywhere along the counter
##   house_maren  Maren and Bram's kitchen
##   house_pip    Hesta's, where Pip and Wren sleep in a bunk
##   house_tolle  Old Tolle's, full of nets
## The door is in the south wall (+Z); angles below are measured from it, clockwise seen from above.

const IDS: Array[String] = ["home", "smithy", "house_maren", "house_pip", "house_tolle"]
const R := 4.6
const WALL := 2.95
const SHOP_PROMPT := "See what Orra sells"

var mood := "day"
var id := ""
var keeper: Villager             # whoever talks business here (Orra in the smithy)
var stones: Array = []           # [flag, value] of every sunstone kept here
var _fire: OmniLight3D
var _t := 0.0
var _shield_show: Node3D
var _sold_tag: Node3D
var _wood: ShaderMaterial
var _dark: ShaderMaterial
var _pale: ShaderMaterial
var _plaster: ShaderMaterial
var _stone: ShaderMaterial
var _iron: ShaderMaterial
var _gold: ShaderMaterial
var _n := 0


func _init(p_id: String) -> void:
	id = p_id
	set_meta("music", "village")
	_wood = WorldProps.mat("wood")
	_dark = WorldProps.mat("dark_wood")
	_pale = WorldProps.mat("pale_wood")
	_stone = WorldProps.mat("hearth_stone")
	_iron = WorldProps.mat("iron")
	_gold = WorldProps.mat("gold")
	var wall_col: Color = {"home": Color(0.95, 0.84, 0.68), "smithy": Color(0.72, 0.66, 0.60), "house_maren": Color(0.93, 0.88, 0.72), "house_pip": Color(0.80, 0.86, 0.80), "house_tolle": Color(0.74, 0.80, 0.84)}.get(id, Color(0.93, 0.86, 0.72))
	_plaster = Mats.toon(wall_col, {"kind": "plaster", "outline": 0.0, "grain": 0.16, "grain_scale": 3.0, "shade_soft": 0.12})
	_room()
	match id:
		"home":
			_home()
		"smithy":
			_smithy()
		"house_maren":
			_maren()
		"house_pip":
			_pip()
		"house_tolle":
			_tolle()


func spawn_for(_prev: String) -> Array:
	return [Vector3(0, 0.15, R - 1.4), PI]


func _process(delta: float) -> void:
	_t += delta
	if _fire:
		_fire.light_energy = 2.3 + sin(_t * 9.0) * 0.18 + sin(_t * 23.0) * 0.12


# ---------------------------------------------------------------- kit

## A point at angle a from the door, r from the middle of the room, y above the floor.
func at(a: float, r: float, y: float = 0.0) -> Vector3:
	return Vector3(sin(a) * r, y, cos(a) * r)


func body(pos: Vector3, yaw: float = 0.0) -> StaticBody3D:
	return WorldProps.body(self, pos, yaw)


func _stone_here(value: int, pos: Vector3) -> void:
	var key: String = "in_%s_%d" % [id, stones.size()]
	stones.append([key, value])
	VillageBuild.kept_stone(self, key, value, pos)


func _flames(parent: Node3D, pos: Vector3, s: float) -> void:
	var mat: ShaderMaterial = Mats.flame(Color(1.0, 0.25, 0.03), Color(1.0, 0.85, 0.3), 2.2, 0.0)
	for k in 4:
		var tip := Vector3(sin(k * 2.1) * 0.12, 0.8 + (k % 3) * 0.2, cos(k * 1.7) * 0.12)
		var f := WorldProps.part(parent, MeshKit.tube(MeshKit.bezier(Vector3.ZERO, Vector3(0.15, 0.3, 0), Vector3(-0.1, 0.6, 0.05), tip, 7), MeshKit.taper(8, Vector2(0.2, 0.2), Vector2(0.24, 0.24), 0.25), 8), mat, pos + Vector3(cos(k * 1.6), 0, sin(k * 1.6)) * 0.09 * s, Vector3.ONE * s * (1.0 - 0.09 * k), Vector3(0, k * 1.6, 0))
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## The shell: plank floor, a ring of plastered wall panels between timber posts, the underside of the
## thatch on its rafters, two round windows and the door.
func _room() -> void:
	var floor_mat := Mats.toon(Color(0.52, 0.36, 0.22), {"kind": "wood", "unit": 0.27, "outline": 0.0})
	var shell_body := body(Vector3.ZERO)
	WorldProps.part(shell_body, MeshKit.column([[-0.3, R + 0.5, R + 0.5], [0.0, R + 0.5, R + 0.5]], 28), floor_mat)
	WorldProps.cyl(shell_body, R + 0.5, 0.3, Vector3(0, -0.3, 0))
	var n := 16
	var width: float = 2.0 * (R + 0.25) * tan(PI / n) + 0.12
	for k in n:
		var a: float = TAU * k / n
		var panel := WorldProps.part(shell_body, MeshKit.round_box(Vector3(width, WALL + 0.4, 0.5), 0.03, 0.0, 2), _plaster, at(a, R + 0.25, WALL * 0.5), Vector3.ONE, Vector3(0, a, 0))
		panel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		WorldProps.collider(shell_body, Vector3(width, WALL + 3.0, 0.5), at(a, R + 0.25, WALL * 0.5 + 1.2), Vector3(0, a, 0))
		WorldProps.part(shell_body, MeshKit.column([[0.0, 0.12, 0.12], [WALL, 0.10, 0.10]], 6), _wood, at(a + PI / n, R - 0.02))
	WorldProps.part(shell_body, MeshKit.ring(R - 0.04, R - 0.04, Vector2(0.13, 0.13), 32), _wood, Vector3(0, WALL, 0))
	WorldProps.part(shell_body, MeshKit.ring(R - 0.02, R - 0.02, Vector2(0.14, 0.06), 32), _dark, Vector3(0, 0.12, 0))
	var thatch := Mats.toon(Color(0.50, 0.38, 0.19), {"kind": "thatch", "unit": 0.55, "color2": Color(0.20, 0.14, 0.08), "gradient": 1.0, "outline": 0.0, "rim": 0.0, "grain": 0.5, "grain_scale": 6.0})
	var cone := WorldProps.part(shell_body, VillageBuild.shell([[WALL - 0.05, R + 0.4], [WALL + 1.1, R * 0.7], [WALL + 2.3, R * 0.32], [WALL + 3.1, 0.05]], 24), thatch)
	cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for k in 8:
		var a: float = TAU * (k + 0.5) / 8.0
		WorldProps.part(shell_body, MeshKit.tube(PackedVector3Array([at(a, R - 0.05, WALL), at(a, R * 0.5, WALL + 1.6), at(a, 0.08, WALL + 2.95)]), [0.09, 0.08, 0.07], 6), _wood)
	# nothing of the sun or the moon comes in through the thatch
	var lid := WorldProps.part(self, MeshKit.column([[-0.4, R + 1.3, R + 1.3], [WALL + 3.6, R + 1.3, R + 1.3]], 16), _dark)
	lid.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	lid.set_meta("nobake", true)
	# the door
	var door := body(at(0.0, R, 0.0))
	WorldProps.part(door, MeshKit.round_box(Vector3(1.15, 2.16, 0.14), 0.04, 0.01, 3), Mats.toon(Color(0.36, 0.20, 0.11), {"outline": 0.012, "grain": 0.35, "grain_scale": 7.0}), Vector3(0, 1.08, -0.05))
	for sx: float in [-0.66, 0.66]:
		WorldProps.part(door, MeshKit.round_box(Vector3(0.16, 2.32, 0.2), 0.03), _wood, Vector3(sx, 1.16, -0.06))
	WorldProps.part(door, MeshKit.round_box(Vector3(1.5, 0.18, 0.22), 0.03), _wood, Vector3(0, 2.32, -0.06))
	WorldProps.part(door, WorldProps.ball(), _gold, Vector3(-0.38, 1.0, -0.15), Vector3.ONE * 0.05)
	WorldProps.part(door, MeshKit.round_box(Vector3(1.3, 0.04, 0.8), 0.01), Mats.toon(Color(0.55, 0.42, 0.30), {"kind": "wicker", "outline": 0.0, "grain": 0.4, "grain_scale": 9.0}), Vector3(0, 0.02, -0.6))
	var out := Interactable.new("Go outside", 1.9, func() -> void:
		Sfx.play("stone", -12.0, 1.8)
		get_tree().call_group("main", "goto", "village"))
	out.position = Vector3(0, 1.1, -0.45)
	door.add_child(out)
	# windows: daylight, or the dark
	var night: bool = GameState.is_night()
	var glass := Mats.toon(Color(0.10, 0.14, 0.30) if night else Color(0.95, 0.95, 0.85), {"emission": Color(0.05, 0.08, 0.22) if night else Color(1.5, 1.4, 1.1), "outline": 0.0, "rim": 0.0})
	for a: float in [1.18, -1.18]:
		var p: Vector3 = at(a, R - 0.02, 1.64)
		WorldProps.part(shell_body, WorldProps.ball(), glass, p, Vector3(0.36, 0.36, 0.05), Vector3(0, a, 0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		WorldProps.part(shell_body, MeshKit.ring(0.38, 0.38, Vector2(0.05, 0.05), 16), _wood, p - at(a, 0.04), Vector3.ONE, Vector3(PI / 2.0, a, 0))
		WorldProps.part(shell_body, MeshKit.round_box(Vector3(0.74, 0.04, 0.05), 0.01), _wood, p - at(a, 0.06), Vector3.ONE, Vector3(0, a, 0))
		WorldProps.part(shell_body, MeshKit.round_box(Vector3(0.04, 0.74, 0.05), 0.01), _wood, p - at(a, 0.06), Vector3.ONE, Vector3(0, a, 0))
		if not night:
			var day := OmniLight3D.new()
			day.light_color = Color(1.0, 0.96, 0.86)
			day.light_energy = 0.7
			day.omni_range = 5.0
			day.position = at(a, R - 0.8, 1.6)
			add_child(day)
	# a lamp hanging from the crown of the roof
	var gem_mat := Mats.toon(Color(1.0, 0.6, 0.15), {"emission": Color(2.4, 1.1, 0.25), "outline": 0.006})
	WorldProps.part(self, MeshKit.tube(PackedVector3Array([Vector3(0, WALL + 3.0, 0), Vector3(0, WALL + 0.75, 0)]), [0.012, 0.012], 4), _iron)
	WorldProps.part(self, MeshKit.gem(6, 0.5, 0.9, 0.9, 0.2), gem_mat, Vector3(0, WALL + 0.55, 0), Vector3.ONE * 0.26)
	var lamp := OmniLight3D.new()
	lamp.light_color = Color(1.0, 0.72, 0.4)
	lamp.light_energy = 1.3
	lamp.omni_range = 8.0
	lamp.position = Vector3(0, WALL + 0.3, 0)
	add_child(lamp)


## A stone fireplace against the wall at angle a, with a fire in it. `wide` makes it a forge.
func _hearth(a: float, wide: float = 1.0) -> StaticBody3D:
	var h := body(at(a, R - 0.55), a + PI)
	WorldProps.box(h, Vector3(2.0 * wide, 0.14, 1.5), Vector3(0, 0.07, 0.35), _stone, Vector3.ZERO, false)
	for sx: float in [-1.0, 1.0]:
		WorldProps.box(h, Vector3(0.4, 1.25, 0.8), Vector3(sx * (0.8 * wide), 0.62, 0), _stone, Vector3.ZERO, false)
	WorldProps.box(h, Vector3(2.2 * wide, 0.24, 1.0), Vector3(0, 1.36, 0.02), _stone, Vector3.ZERO, false)
	WorldProps.box(h, Vector3(1.3 * wide, WALL + 1.6, 0.6), Vector3(0, 1.4 + (WALL + 1.6) * 0.5, -0.12), _stone, Vector3.ZERO, false)
	WorldProps.box(h, Vector3(1.6 * wide, 1.3, 0.12), Vector3(0, 0.65, -0.36), Mats.toon(Color(0.10, 0.08, 0.08), {"outline": 0.0, "rim": 0.0}), Vector3.ZERO, false, 0.0)
	WorldProps.collider(h, Vector3(2.2 * wide, 1.5, 0.95), Vector3(0, 0.75, 0.0))
	for k in 3:
		WorldProps.part(h, MeshKit.column([[-0.4, 0.09, 0.09], [0.4, 0.08, 0.08]], 6), _dark, Vector3(-0.2 + k * 0.2, 0.2 + (k % 2) * 0.12, 0.05), Vector3.ONE, Vector3(0.2 * k, 0.5 * k, PI / 2.0))
	_flames(h, Vector3(0, 0.22, 0.05), 0.6)
	_fire = OmniLight3D.new()
	_fire.light_color = Color(1.0, 0.58, 0.25)
	_fire.light_energy = 2.3
	_fire.omni_range = 9.0
	_fire.position = Vector3(0, 0.9, 0.9)
	h.add_child(_fire)
	return h


func _rug(pos: Vector3, rx: float, rz: float, col: Color, yaw: float = 0.0) -> void:
	var m := Mats.toon(col, {"kind": "rug", "outline": 0.0, "grain": 0.5, "grain_scale": 12.0, "rim": 0.0})
	var hold := Node3D.new()
	hold.position = pos
	hold.rotation.y = yaw
	add_child(hold)
	WorldProps.part(hold, MeshKit.column([[0.0, rx, rz], [0.025, rx, rz]], 24), m)
	WorldProps.part(hold, MeshKit.column([[0.0, rx * 0.72, rz * 0.72], [0.032, rx * 0.72, rz * 0.72]], 24), Mats.toon(col.lightened(0.35), {"kind": "rug", "outline": 0.0, "grain": 0.5, "grain_scale": 12.0, "rim": 0.0}))
	WorldProps.part(hold, MeshKit.column([[0.0, rx * 0.4, rz * 0.4], [0.038, rx * 0.4, rz * 0.4]], 24), m)


func _bed(pos: Vector3, yaw: float, blanket: Color, lump: bool = false) -> StaticBody3D:
	var b := body(pos, yaw)
	WorldProps.box(b, Vector3(1.1, 0.34, 2.1), Vector3(0, 0.2, 0), _wood, Vector3.ZERO, false)
	WorldProps.box(b, Vector3(1.0, 0.18, 2.0), Vector3(0, 0.44, 0), WorldProps.cloth(Color(0.93, 0.90, 0.82)), Vector3.ZERO, false, 0.0)
	WorldProps.box(b, Vector3(1.06, 0.12, 1.3), Vector3(0, 0.52, 0.34), WorldProps.cloth(blanket), Vector3.ZERO, false, 0.0)
	WorldProps.box(b, Vector3(0.6, 0.14, 0.36), Vector3(0, 0.58, -0.76), WorldProps.cloth(Color(0.96, 0.95, 0.90)), Vector3.ZERO, false, 0.0)
	WorldProps.box(b, Vector3(1.14, 0.95, 0.1), Vector3(0, 0.5, -1.06), _dark, Vector3.ZERO, false)
	WorldProps.box(b, Vector3(1.14, 0.5, 0.1), Vector3(0, 0.3, 1.06), _dark, Vector3.ZERO, false)
	if lump:
		WorldProps.part(b, WorldProps.mesh("sack", func() -> Mesh: return MeshKit.blob(5, 0.16, 1.6, 0.4)), WorldProps.cloth(blanket), Vector3(0, 0.56, 0.2), Vector3(0.42, 0.3, 0.8))
	WorldProps.collider(b, Vector3(1.1, 0.6, 2.1), Vector3(0, 0.3, 0))
	return b


func _table(pos: Vector3, r: float = 0.75) -> StaticBody3D:
	var t := body(pos - Vector3(0, 0.07, 0))          # (its top is 0.75 from the floor; what stands on it is placed from 0.82)
	WorldProps.part(t, MeshKit.column([[0.75, r, r], [0.82, r, r]], 16), _pale)
	WorldProps.part(t, MeshKit.column([[0.07, 0.26, 0.26], [0.13, 0.1, 0.1], [0.75, 0.08, 0.08]], 8), _wood)
	WorldProps.cyl(t, r, 0.82)
	return t


func _stool(pos: Vector3) -> void:
	var s := Breakable.stand(self, pos, randf() * TAU, "stool", Vector3(0.44, 0.44, 0.44))
	WorldProps.part(s, MeshKit.column([[0.0, 0.2, 0.2], [0.38, 0.17, 0.17], [0.44, 0.22, 0.22]], 8), _wood)
	WorldProps.cyl(s, 0.2, 0.44)


## A shelf on the wall at angle a with a row of things on it. things: "book", "jar", "pot". The sword breaks each jar and
## pot by itself, and the shelf and all that is on it in two blows.
func _shelf(a: float, y: float, things: Array) -> void:
	var pos: Vector3 = at(a, R - 0.24, y)
	var s := Breakable.stand(self, pos, a + PI, "shelf", Vector3(1.7, 0.36, 0.34))
	s.position.y -= 0.03                                     # (its foot is the underside of the board)
	WorldProps.part(s, MeshKit.round_box(Vector3(1.7, 0.06, 0.34), 0.02), _wood, Vector3(0, 0.03, 0))
	for sx: float in [-0.7, 0.7]:
		WorldProps.part(s, MeshKit.round_box(Vector3(0.06, 0.3, 0.3), 0.02), _dark, Vector3(sx, -0.13, 0))
	WorldProps.collider(s, Vector3(1.7, 0.06, 0.34), Vector3(0, 0.03, 0))
	var jar_m: ShaderMaterial = Mats.toon(Color(0.55, 0.70, 0.72), {"kind": "pottery", "outline": 0.006, "spec": 0.5})
	var pot_m: ShaderMaterial = Mats.toon(Color(0.70, 0.40, 0.24), {"kind": "pottery", "color2": Color(0.45, 0.22, 0.14), "gradient": 1.0, "outline": 0.008})
	var x: float = -0.7
	var k := 0
	var turn := Basis(Vector3.UP, a + PI)
	for thing: String in things:
		k += 1
		match thing:
			"book":
				var col: Color = [Color(0.62, 0.16, 0.14), Color(0.20, 0.36, 0.52), Color(0.30, 0.48, 0.26), Color(0.70, 0.55, 0.22)][k % 4]
				WorldProps.part(s, MeshKit.round_box(Vector3(0.09, 0.3 + (k % 3) * 0.04, 0.22), 0.01), Mats.toon(col, {"kind": "leather", "outline": 0.006}), Vector3(x, 0.22, 0), Vector3.ONE, Vector3(0, 0, 0.1 if k % 4 == 0 else 0.0))
				x += 0.11
			"jar", "pot":
				var jar: bool = thing == "jar"
				var w: float = 0.09 if jar else 0.12
				var p := Breakable.stand(self, pos + turn * Vector3(x + (0.07 if jar else 0.1), 0.03, 0), a + PI + k, "pot", Vector3(w * 2.0, 0.23 if jar else 0.24, w * 2.0))
				var prof: Array = [[0.0, 0.07, 0.07], [0.14, 0.09, 0.09], [0.2, 0.05, 0.05], [0.23, 0.06, 0.06]] if jar else [[0.0, 0.06, 0.06], [0.1, 0.12, 0.12], [0.2, 0.08, 0.08], [0.24, 0.1, 0.1]]
				WorldProps.part(p, WorldProps.mesh("shelf_" + thing, func() -> Mesh: return MeshKit.column(prof, 8)), jar_m if jar else pot_m)
				WorldProps.cyl(p, w, 0.24)
				x += 0.24 if jar else 0.3


## A barrel, which the sword breaks (the ones that close off a counter as well: behind it is only Orra).
func _barrel(pos: Vector3, _firm: bool = false) -> void:
	var b: StaticBody3D = Breakable.stand(self, pos, 0.0, "barrel", Vector3(0.8, 0.92, 0.8))
	WorldProps.part(b, WorldProps.mesh("tall_barrel", func() -> Mesh: return MeshKit.column([[0.0, 0.33, 0.33], [0.46, 0.41, 0.41], [0.92, 0.33, 0.33]], 12)), _wood)
	WorldProps.part(b, WorldProps.mesh("tall_barrel_hoop", func() -> Mesh: return MeshKit.ring(0.40, 0.40, Vector2(0.025, 0.02), 16)), _iron, Vector3(0, 0.46, 0))
	WorldProps.cyl(b, 0.39, 0.92)


func _pots(spots: Array) -> void:
	for p: Vector3 in spots:
		var pot := Pot.new()
		pot.position = p
		add_child(pot)


func _person(pos: Vector3, yaw: float, look: Dictionary, lines: Array) -> Villager:
	var p := Villager.new(look, lines)
	p.position = pos
	p.rotation.y = yaw
	add_child(p)
	return p


# ---------------------------------------------------------------- Ember's house

func _home() -> void:
	_hearth(PI)
	_rug(Vector3(0, 0, -0.4), 1.9, 1.5, Color(0.72, 0.16, 0.10))
	# her bed, with Flick's nest on the post
	var bed := _bed(at(-2.2, 3.1), -2.2 + PI / 2.0, Color(0.85, 0.36, 0.12))
	WorldProps.part(bed, MeshKit.ring(0.16, 0.16, Vector2(0.05, 0.05), 12), WorldProps.mat("nest"), Vector3(0.5, 1.02, -1.06))
	WorldProps.part(bed, MeshKit.gem(6, 0.5, 0.9, 0.9, 0.1), Mats.toon(Color(1.0, 0.5, 0.1), {"emission": Color(0.8, 0.3, 0.05), "outline": 0.004}), Vector3(0.5, 1.04, -1.06), Vector3.ONE * 0.05)
	WorldProps.plaque(bed, Vector3(0.75, 0.8, 0.1), "Sleep", func() -> String:
		GameState.heal_full()
		if GameState.is_night() or GameState.time_of_day < 6.0:
			GameState.set_time(6.5)
			return "You sleep until the phoenixes wake you up.\n\nIt is morning, and all your hearts are full again."
		GameState.set_time(20.2)
		return "You lie down for a minute, and fall asleep.\n\nIt is evening now, and all your hearts are full again.\n---\nFlick: \"You were asleep for ages! I didn't want to wake you.\"", 1.9)
	WorldProps.plaque(bed, Vector3(0.5, 1.0, -1.3), "Look at the nest", "There is a tiny nest on the bedpost, about the size of a teacup. It is made of your hair, a bootlace, and a page of your diary.\n---\nFlick: \"That's my bed! I made it myself. Sorry about the bootlace.\"", 1.5)
	# table, diary, shelves
	var table := _table(at(1.9, 2.7))
	WorldProps.part(table, MeshKit.round_box(Vector3(0.34, 0.05, 0.26), 0.01), Mats.toon(Color(0.62, 0.16, 0.14), {"kind": "leather", "outline": 0.006}), Vector3(0.1, 0.845, 0.05), Vector3.ONE, Vector3(0, 0.4, 0))
	WorldProps.part(table, MeshKit.column([[0.82, 0.05, 0.05], [0.94, 0.04, 0.04]], 8), Mats.toon(Color(0.95, 0.92, 0.80), {"kind": "pottery", "outline": 0.006}), Vector3(-0.3, 0, -0.2))
	_stool(at(1.9, 1.6))
	WorldProps.plaque(table, Vector3(-0.5, 0.9, 0.0), "Read your diary", "Most of the pages are lists.\n\nTHINGS FLICK HAS EATEN THAT WERE NOT FOOD.\nPEOPLE WHO SAID MY HAIR LOOKS BRIGHTER.\n\nThe last page says:\n\n\"I dreamed about the fire again last night. I wasn't scared of it. I think I was the one who lit it.\"", 1.9)
	_shelf(1.05, 1.5, ["book", "book", "book", "jar", "book", "book", "pot"])
	_shelf(-1.0, 1.5, ["pot", "jar", "jar", "book", "book"])
	# the savings chest by the hearth
	var chest := Chest.new("", "This is where you keep the money you have earned by helping people.\n\nYou take out 10 SUNSTONES.")
	chest.position = at(2.65, 3.35)
	chest.rotation.y = 2.65 + PI
	add_child(chest)
	stones.append(["home_savings", 10])
	if GameState.flag("home_savings"):
		chest.set_opened()
	chest.opened.connect(func() -> void:
		GameState.flags["home_savings"] = true
		GameState.add_sunstones(10))
	_barrel(at(-0.75, 3.8))
	_pots([at(-0.5, 3.7), at(0.62, 3.75)])
	WorldProps.plaque(self, at(0.62, 3.2, 1.0), "Look at the hook by the door", func() -> String:
		if GameState.has_item("emberblade") and GameState.has_item("wingshield"):
			return "There are two hooks here, one for a sword and one for a shield.\n\nNow you have both."
		return "There are two iron hooks on the post, just as high as your shoulder. One looks right for a sword, and the other for a shield.\n\nYou have never owned either of them, and you don't know who put the hooks here.", 1.6)
	WorldProps.part(self, MeshKit.round_box(Vector3(0.06, 0.06, 0.2), 0.01), _iron, at(0.62, R - 0.12, 1.6), Vector3.ONE, Vector3(0, 0.62, 0))
	WorldProps.part(self, MeshKit.round_box(Vector3(0.06, 0.06, 0.2), 0.01), _iron, at(0.72, R - 0.12, 1.6), Vector3.ONE, Vector3(0, 0.72, 0))


# ---------------------------------------------------------------- the smithy

func _smithy() -> void:
	var forge := _hearth(PI, 1.35)
	# bellows and a quench trough by the forge, the anvil on its block
	WorldProps.part(forge, WorldProps.mesh("sack", func() -> Mesh: return MeshKit.blob(5, 0.16, 1.6, 0.4)), Mats.toon(Color(0.40, 0.24, 0.16), {"kind": "leather", "outline": 0.012, "grain": 0.3, "grain_scale": 6.0}), Vector3(1.9, 0.5, 0.2), Vector3(0.45, 0.4, 0.7))
	var anvil := body(Vector3(-1.5, 0, -2.3), 0.4)
	WorldProps.box(anvil, Vector3(0.6, 0.5, 0.6), Vector3(0, 0.25, 0), _dark)
	WorldProps.part(anvil, MeshKit.round_box(Vector3(0.3, 0.2, 0.75), 0.04), _iron, Vector3(0, 0.6, 0))
	WorldProps.part(anvil, MeshKit.column([[0.0, 0.14, 0.14], [0.4, 0.02, 0.02]], 8), _iron, Vector3(0, 0.62, 0.38), Vector3.ONE, Vector3(PI / 2.0, 0, 0))
	WorldProps.part(anvil, MeshKit.round_box(Vector3(0.24, 0.12, 0.3), 0.03), _iron, Vector3(0, 0.46, 0))
	# the counter runs across the room; Orra works behind it
	var counter := body(Vector3(0, 0, -0.6))
	WorldProps.box(counter, Vector3(5.2, 0.9, 0.7), Vector3(0, 0.45, 0), _wood)
	WorldProps.box(counter, Vector3(5.4, 0.1, 0.9), Vector3(0, 0.95, 0), _pale, Vector3.ZERO, false)
	for sx: float in [-3.5, 3.5]:
		_barrel(Vector3(sx, 0, -0.6), true)
	_barrel(Vector3(-4.1, 0, -0.2), true)
	_barrel(Vector3(4.1, 0, -0.2), true)
	# on the counter: the Wingshield on its stand, a slate of prices, a kettle of forge-tea
	var stand := Node3D.new()
	stand.position = Vector3(1.2, 1.0, 0.0)
	counter.add_child(stand)
	WorldProps.part(stand, MeshKit.round_box(Vector3(0.6, 0.06, 0.4), 0.02), _dark)
	WorldProps.part(stand, MeshKit.tube(PackedVector3Array([Vector3(0, 0, -0.12), Vector3(0, 0.75, -0.2)]), [0.03, 0.025], 6), _dark)
	_shield_show = Node3D.new()
	_shield_show.position = Vector3(0, 0.5, 0.0)
	_shield_show.rotation.x = -0.3
	_shield_show.scale = Vector3.ONE * 1.15
	stand.add_child(_shield_show)
	var em := EmberModel.new()
	em.build_shield(_shield_show)
	em.free()
	_sold_tag = Node3D.new()
	_sold_tag.position = Vector3(0, 0.55, -0.12)
	_sold_tag.rotation = Vector3(-0.3, 0, 0.12)
	stand.add_child(_sold_tag)
	WorldProps.part(_sold_tag, MeshKit.round_box(Vector3(0.42, 0.2, 0.02), 0.01), Mats.toon(Color(0.80, 0.14, 0.10), {"outline": 0.008}))
	WorldProps.part(_sold_tag, MeshKit.round_box(Vector3(0.3, 0.035, 0.03), 0.005), Mats.toon(Color(0.98, 0.95, 0.85), {"outline": 0.0}))
	_show_stock()
	var slate := WorldProps.part(counter, MeshKit.round_box(Vector3(0.5, 0.4, 0.04), 0.01), Mats.toon(Color(0.20, 0.22, 0.26), {"outline": 0.008}), Vector3(-1.3, 1.2, 0.1), Vector3.ONE, Vector3(-0.25, 0, 0))
	for k in 3:
		WorldProps.part(slate, MeshKit.round_box(Vector3(0.34 - k * 0.06, 0.02, 0.01), 0.004), Mats.toon(Color(0.92, 0.92, 0.88), {"outline": 0.0}), Vector3(-0.02, 0.1 - k * 0.1, 0.024))
	# one prompt, all along the front of the counter: what she sells is all in the one menu
	for x: float in [-1.8, 0.0, 1.8]:
		var ask := Interactable.new(SHOP_PROMPT, 2.6, orra_shop)
		ask.position = Vector3(x, 0.5, 0.8)
		counter.add_child(ask)
	# griddle cakes under a cloth, and a bag of feed
	var cakes := Node3D.new()
	cakes.position = Vector3(-0.72, 1.0, 0.1)
	cakes.scale = Vector3.ONE * 0.62
	counter.add_child(cakes)
	ShopPics.griddle_cakes(cakes)
	var bag := Node3D.new()
	bag.position = Vector3(2.05, 1.0, -0.02)
	bag.scale = Vector3.ONE * 0.85
	counter.add_child(bag)
	ShopPics.feed(bag)
	WorldProps.part(counter, MeshKit.column([[1.0, 0.13, 0.13], [1.14, 0.16, 0.16], [1.24, 0.07, 0.07]], 10), _iron, Vector3(-0.3, 0, 0.05))
	WorldProps.part(counter, MeshKit.column([[1.0, 0.05, 0.05], [1.09, 0.06, 0.06]], 8), Mats.toon(Color(0.90, 0.86, 0.78), {"kind": "pottery", "outline": 0.006}), Vector3(0.05, 0, 0.2))
	# wares on the walls: tongs and hammers behind her, horseshoes and scythe blades out front
	for k in 5:
		var a: float = PI + (k - 2) * 0.33 + (0.52 if k > 1 else -0.52)
		var hung := Node3D.new()
		hung.position = at(a, R - 0.16, 1.75)
		hung.rotation.y = a + PI
		add_child(hung)
		WorldProps.part(hung, MeshKit.column([[-0.45, 0.022, 0.022], [0.3, 0.02, 0.02]], 6), _wood)
		WorldProps.part(hung, MeshKit.round_box(Vector3(0.24, 0.12, 0.1) if k % 2 == 0 else Vector3(0.07, 0.3, 0.05), 0.02), _iron, Vector3(0, 0.34, 0))
	for k in 4:
		var a2: float = 1.75 + k * 0.2
		var shoe := WorldProps.part(self, MeshKit.ring(0.13, 0.15, Vector2(0.025, 0.035), 12), _iron, at(a2, R - 0.06, 1.3 + (k % 2) * 0.3), Vector3.ONE, Vector3(PI / 2.0, a2, 0))
		shoe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var rack := body(at(-1.9, R - 0.5), -1.9 + PI)
	WorldProps.box(rack, Vector3(1.5, 0.12, 0.4), Vector3(0, 0.06, 0), _dark, Vector3.ZERO, false)
	WorldProps.box(rack, Vector3(1.5, 0.08, 0.1), Vector3(0, 1.3, -0.1), _dark, Vector3.ZERO, false)
	for k in 4:
		WorldProps.part(rack, MeshKit.round_box(Vector3(0.08, 1.35, 0.02), 0.008), Mats.toon(Color(0.66, 0.68, 0.72), {"kind": "metal", "outline": 0.008, "spec": 0.7}), Vector3(-0.5 + k * 0.33, 0.75, 0.0), Vector3.ONE, Vector3(-0.08, 0, 0))
		WorldProps.part(rack, MeshKit.round_box(Vector3(0.12, 0.2, 0.05), 0.01), _wood, Vector3(-0.5 + k * 0.33, 0.14, 0.02))
	WorldProps.collider(rack, Vector3(1.5, 1.4, 0.45), Vector3(0, 0.7, 0))
	WorldProps.plaque(rack, Vector3(0, 1.0, 0.7), "Look at the rack", "The rack is full of farm tools.\n\nThere is a note on it: \"Sorry, I do not make swords. There is only one sword in Hearthvale, and it is older than this smithy. - Orra\"", 1.7)
	_rug(Vector3(0, 0, 1.9), 1.7, 1.2, Color(0.30, 0.26, 0.30))
	_pots([at(0.75, 3.9), at(-0.72, 3.9)])
	keeper = _person(Vector3(0.2, 0, -1.6), 0.0, {"robe": Color(0.30, 0.22, 0.20), "hair": Color(0.85, 0.35, 0.10), "scale": 1.05, "apron": true}, [func() -> String:
		orra_shop()
		return ""])
	keeper.name = "Orra"
	keeper.prompt(SHOP_PROMPT)


func _show_stock() -> void:
	var sold: bool = GameState.has_item("wingshield")
	_shield_show.visible = not sold
	_sold_tag.visible = sold


const FLASK_PRICE := 30
const FLASK_GOT := "You got a FLASK!\n\nIt is full of Orra's forge-tea. Press {drink} to drink it when you are hurt. It gives you back four hearts.\n---\nSmith Orra: \"When it's empty, bring it back here. Anybody who sells tea can fill it for you.\""


## What she says as the shop opens.
func orra_greets() -> String:
	if not GameState.has_item("wingshield"):
		return "Smith Orra: \"Hello, Ember! Are you here for the Wingshield? I made it myself, and it's the only one I have. It costs %d sunstones.\"" % VillageBuild.SHIELD_PRICE
	if not GameState.whole():
		return "Smith Orra: \"You look hurt, Ember. A cup of forge-tea will fix that. It's five sunstones. If that's too much, you can rest by my fire for free.\""
	if GameState.flag("game_done"):
		return str(AfterWords.lines_for("Smith Orra", "smithy")[0])
	return "Smith Orra: \"That shield looks good on you! If you get hurt out there, come back and have some forge-tea.\""


## Talking to Orra, or using her counter from either end.
func orra_shop() -> void:
	if Trade.deal("orra", self):
		return
	var well := func() -> String:
		return "Smith Orra: \"You're not hurt, so you don't need that right now. Keep your money.\"" if GameState.whole() else ""
	var wares: Array = [
		{"id": "wingshield", "name": "Wingshield", "price": VillageBuild.SHIELD_PRICE, "pic": ShopPics.shield, "closes": true,
			"what": "Hold {block} to raise it. It blocks attacks from the front.",
			"sold": func() -> bool: return GameState.has_item("wingshield"),
			"gone": "Smith Orra: \"I've SOLD that one, to you! I can't make another until spring.\"",
			"poor": func() -> String: return "Smith Orra: \"The shield is %d sunstones. Come back when you have enough.\"" % VillageBuild.SHIELD_PRICE,
			"buy": _sell_shield},
		{"id": "tea", "name": "Forge-tea", "price": 5, "pic": ShopPics.forge_tea, "no": well,
			"what": "Fills up all your hearts. You drink it here.",
			"poor": func() -> String: return "Smith Orra: \"The tea is five sunstones, and you have %d. You can rest by my fire instead. That's free.\"" % GameState.sunstones,
			"buy": func() -> String:
				GameState.heal_full()
				return "Orra pours you a cup of hot forge-tea. It tastes like honey. All your hearts are full again."},
		{"id": "cake", "name": "Griddle cake", "price": 2, "pic": ShopPics.griddle_cakes, "no": well,
			"what": "A hot cake from the forge. Fills up one heart.",
			"poor": "Smith Orra: \"A cake is two sunstones, and you don't have enough. Come back when you do.\"",
			"buy": func() -> String:
				for q in 4:
					GameState.mend()
				return "The cake is hot and a little burnt, but it tastes good. You got one heart back."},
		{"id": "feed", "name": "Phoenix feed", "price": 3, "pic": ShopPics.feed,
			"what": "If you have hit any phoenixes, this makes them forgive you.",
			"no": func() -> String: return "Smith Orra: \"You haven't hit any of the birds, have you? Then you don't need this. They already like you.\"" if TruePhoenix.strikes == 0 else "",
			"poor": "Smith Orra: \"A bag of feed is three sunstones, and you don't have enough. Try to be nice to the birds until then.\"",
			"buy": func() -> String:
				TruePhoenix.strikes = 0
				return "You scatter some feed on the doorstep. The phoenixes are not angry with you anymore."},
	]
	if GameState.has_item("wingshield"):          # (first things first: nobody should be short of a shield for the sake of tea)
		wares.append({"id": "flask", "name": "Flask", "price": FLASK_PRICE, "pic": ShopPics.flask, "closes": true,
			"what": "Take some hot tea with you. Press {drink} to drink it when you are hurt.",
			"sold": func() -> bool: return Flask.has("orra"),
			"gone": "Smith Orra: \"You've got my only flask already. When it's empty, bring it back and I'll fill it for you.\"",
			"poor": func() -> String: return "Smith Orra: \"The flask is %d sunstones. It keeps tea hot all day long.\"" % FLASK_PRICE,
			"buy": func() -> String:
				Flask.gain("orra")
				GameState.save_game()
				HeldUp.show_it(self, ShopPics.flask, "You got a FLASK!")
				return FLASK_GOT})
	ShopMenu.open_shop(self, {"title": "ORRA - SMITH", "greet": orra_greets(), "wares": wares})


func _sell_shield() -> String:
	GameState.give_item("wingshield")
	GameState.set_objective(GameState.arms_goal())
	_show_stock()
	GameState.save_game()
	return "You bought the WINGSHIELD for %d sunstones!\n\nHold {block} to raise it. It blocks attacks from the front.\n\nWhile you hold it up, press {jump} to hop to the side or flip backward." % VillageBuild.SHIELD_PRICE


# ---------------------------------------------------------------- Maren and Bram

func _maren() -> void:
	var h := _hearth(PI)
	# the stew pot on its hook
	WorldProps.part(h, MeshKit.column([[0.0, 0.2, 0.2], [0.12, 0.3, 0.3], [0.36, 0.28, 0.28]], 10), _iron, Vector3(0, 0.62, 0.1))
	WorldProps.part(h, MeshKit.tube(PackedVector3Array([Vector3(0, 1.0, 0.1), Vector3(0, 1.3, 0.1)]), [0.015, 0.015], 4), _iron)
	_rug(Vector3(0.2, 0, 0.6), 1.6, 1.6, Color(0.30, 0.50, 0.30))
	var table := _table(Vector3(-0.4, 0, -0.5), 1.15)
	for k in 3:
		WorldProps.part(table, WorldProps.mesh("sack", func() -> Mesh: return MeshKit.blob(5, 0.16, 1.6, 0.4)), Mats.toon(Color(0.80, 0.56, 0.28), {"color2": Color(0.60, 0.36, 0.16), "gradient": 1.0, "outline": 0.008}), Vector3(-0.4 + k * 0.4, 0.9, 0.2 - (k % 2) * 0.45), Vector3(0.2, 0.12, 0.14), Vector3(0, k * 0.9, 0))
	WorldProps.part(table, MeshKit.column([[0.82, 0.16, 0.16], [0.9, 0.22, 0.22]], 10), Mats.toon(Color(0.70, 0.40, 0.24), {"kind": "pottery", "outline": 0.008}), Vector3(0.55, 0, 0.3))
	for a: float in [0.6, 2.4, 4.3]:
		_stool(Vector3(-0.4 + sin(a) * 1.75, 0, -0.5 + cos(a) * 1.75))
	# herbs drying from the rafters
	# (each a bunch of sprigs tied by the stalks, head down on a string from the thatch)
	var string := WorldProps.mesh("herb_string", func() -> Mesh: return MeshKit.tube(PackedVector3Array([Vector3(0, 0.30, 0), Vector3(0.01, 0.8, 0), Vector3(0, 1.3, 0)]), [0.007, 0.006, 0.006], 5))
	var stalks := WorldProps.mesh("herb_stalks", func() -> Mesh: return MeshKit.column([[0.0, 0.050, 0.050], [0.10, 0.022, 0.022], [0.26, 0.030, 0.030], [0.32, 0.036, 0.036]], 7))
	for k in 6:
		var a2: float = 0.4 + k * 1.0
		var hang := Node3D.new()
		hang.position = at(a2, 2.6, WALL + 0.22)
		hang.rotation.y = k * 1.7
		add_child(hang)
		var green: bool = k % 2 == 0
		var sprigs := WorldProps.part(hang, Foliage.clump(70 + k % 3, Foliage.BROAD, 0.30, 46, 0.30, 1.8, 0.55), Foliage.mat(Color(0.36, 0.50, 0.22) if green else Color(0.60, 0.42, 0.58), {"flutter": 0.0}), Vector3(0, -0.02, 0), Vector3(0.17, 0.30, 0.17), Vector3(PI, 0, 0))
		sprigs.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		WorldProps.part(hang, stalks, Mats.toon(Color(0.42, 0.44, 0.24) if green else Color(0.44, 0.38, 0.30), {"outline": 0.006}), Vector3(0, 0.02, 0))
		WorldProps.part(hang, string, _dark)
	_shelf(1.0, 1.5, ["pot", "jar", "pot", "jar", "jar"])
	_shelf(-1.05, 1.5, ["jar", "pot", "pot", "book"])
	_bed(at(2.25, 3.15), 2.25 - PI / 2.0, Color(0.36, 0.56, 0.40), GameState.is_night())
	for p: Vector3 in [at(-2.3, 3.7), at(-2.05, 3.8), at(-2.5, 3.2)]:
		_barrel(p)
	# the chick basket by the fire, and one chick that will not stay in it
	var basket := body(at(-2.75, 2.5))
	WorldProps.part(basket, MeshKit.column([[0.0, 0.3, 0.3], [0.22, 0.4, 0.4]], 12, true, false), WorldProps.mat("nest"))
	WorldProps.cyl(basket, 0.4, 0.22)
	WorldProps.plaque(basket, Vector3(0, 0.6, 0), "Look in the basket", "Five little chicks are asleep in the basket. There is an empty place for a sixth one, and it is still warm.", 1.6)
	var chick := TruePhoenix.new()
	chick.chick = true
	chick.roam = 1.6
	chick.position = at(-1.3, 2.0, 0.2)
	add_child(chick)
	_pots([at(0.62, 3.8), at(-0.6, 3.8)])
	_stone_here(1, at(-2.3, 2.75))
	_stone_here(1, at(0.95, 3.7))
	_person(Vector3(1.4, 0, -1.9), -0.6, {"robe": Color(0.52, 0.40, 0.26), "hair": Color(0.60, 0.58, 0.55), "beard": true, "apron": true, "scale": 1.08}, [
		Villager.by_story([["night", "Bram: \"Shh, everyone is asleep. Could you walk quietly, please? The floor creaks.\""],
			["emberblade", "Bram: \"So there really are rooms under the well! My grandfather always said so, and nobody believed him.\""],
			["", "Bram: \"Hello, Ember! The bread isn't ready yet, sorry. Maren is outside, looking for the smallest chick again.\""]]),
	])


# ---------------------------------------------------------------- Hesta, Pip and Wren

func _pip() -> void:
	_hearth(PI)
	_rug(Vector3(0, 0, 0.3), 2.0, 1.4, Color(0.25, 0.42, 0.62))
	var night: bool = GameState.is_night()
	# the bunk: Wren has the top one (it was a whole thing)
	var low := _bed(at(2.2, 3.2), 2.2 - PI / 2.0, Color(0.70, 0.52, 0.22), night)
	for sx: float in [-0.5, 0.5]:
		for sz: float in [-1.0, 1.0]:
			WorldProps.part(low, MeshKit.column([[0.0, 0.06, 0.06], [2.1, 0.05, 0.05]], 6), _wood, Vector3(sx, 0, sz))
	WorldProps.box(low, Vector3(1.1, 0.14, 2.1), Vector3(0, 1.43, 0), _wood)
	WorldProps.box(low, Vector3(1.0, 0.14, 1.9), Vector3(0, 1.56, 0), WorldProps.cloth(Color(0.50, 0.70, 0.55)), Vector3.ZERO, false, 0.0)
	if night:
		WorldProps.part(low, WorldProps.mesh("sack", func() -> Mesh: return MeshKit.blob(5, 0.16, 1.6, 0.4)), WorldProps.cloth(Color(0.50, 0.70, 0.55)), Vector3(0, 1.7, 0.2), Vector3(0.38, 0.26, 0.7))
	# the toy chest is the way up
	var toys := body(at(2.2, 3.2) + Vector3(sin(2.2 - PI / 2.0), 0, cos(2.2 - PI / 2.0)) * 1.65, 2.2 - PI / 2.0)
	WorldProps.box(toys, Vector3(0.9, 0.7, 0.8), Vector3(0, 0.35, 0), _pale)
	WorldProps.part(toys, MeshKit.round_box(Vector3(0.94, 0.06, 0.84), 0.02), _dark, Vector3(0, 0.71, 0))
	if not night:
		_stone_here(1, at(2.2, 3.2) + Vector3(0, 1.64, 0))
	else:
		stones.append(["in_%s_%d" % [id, stones.size()], 1])
	for k in 5:
		WorldProps.part(self, MeshKit.round_box(Vector3(0.16, 0.16, 0.16), 0.02, 0.0, k), Mats.toon([Color(0.85, 0.25, 0.20), Color(0.25, 0.45, 0.80), Color(0.95, 0.80, 0.25)][k % 3], {"kind": "paint", "outline": 0.008}), Vector3(-0.6 + k * 0.33, 0.11 + (0.16 if k == 2 else 0.0), 0.9 - (k % 2) * 0.3 + (0.15 if k == 2 else 0.0)), Vector3.ONE, Vector3(0, k * 0.5, 0))
	var table := _table(at(-2.0, 2.7), 0.7)
	WorldProps.part(table, MeshKit.round_box(Vector3(0.4, 0.02, 0.3), 0.005), Mats.toon(Color(0.20, 0.22, 0.26), {"outline": 0.006}), Vector3(0, 0.83, 0), Vector3.ONE, Vector3(0, 0.5, 0))
	_stool(at(-2.0, 1.75))
	_stool(at(-1.55, 2.9))
	_shelf(-1.0, 1.5, ["book", "book", "jar", "pot", "book"])
	# drawings pinned to the wall
	for k in 4:
		var a: float = 0.68 + (k % 2) * 0.16
		var up: float = 1.24 + (k / 2) * 0.46
		WorldProps.part(self, MeshKit.round_box(Vector3(0.32, 0.4, 0.01), 0.004), Mats.toon(Color(0.93, 0.90, 0.80), {"outline": 0.004}), at(a, R - 0.03, up), Vector3.ONE, Vector3(0, a + PI, (k - 1.5) * 0.05)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var leaf := WorldProps.story(self, at(a, R - 0.042, up), Vector2(0.29, 0.37), 6, 3, Color(0.95, 0.92, 0.82), 0.0, k == 3)
		leaf.rotation = Vector3(0, a + PI, (k - 1.5) * 0.05)
		(leaf.material_override as ShaderMaterial).set_shader_parameter("seed_", k * 7.0)
	WorldProps.plaque(self, at(0.76, R - 0.7, 1.2), "Look at the drawings", "There are four drawings of the Roost on the wall. In each one, a small red figure is standing at the top of the tree with its arms out.\n\nIn the newest one there is also a tall grey figure at the bottom. Someone has tried to rub it out.", 1.8)
	_pots([at(-0.62, 3.8), at(0.62, 3.8)])
	_person(Vector3(-0.9, 0, -1.9), 0.4, {"robe": Color(0.55, 0.35, 0.50), "hair": Color(0.20, 0.13, 0.12), "apron": true}, [
		Villager.by_story([["night", "Hesta: \"Both of the children are finally asleep. Please be very quiet, Ember.\""], ["", "Hesta: \"If you see Pip on a roof, please tell him to come down. He says the birds leave sunstones up there.\""]]),
	])


# ---------------------------------------------------------------- Old Tolle

func _tolle() -> void:
	_hearth(PI)
	_rug(Vector3(0, 0, 0.2), 1.5, 1.5, Color(0.42, 0.30, 0.55))
	_bed(at(-2.2, 3.15), -2.2 + PI / 2.0, Color(0.42, 0.30, 0.55), false)
	# nets from the rafters, rods on the wall, floats in a row
	var net_mat := Mats.toon(Color(0.62, 0.56, 0.42), {"kind": "net", "outline": 0.0, "grain": 0.6, "grain_scale": 14.0, "double_sided": true})
	for k in 3:
		# each hangs in a swag from two pegs under the wall plate, gathered at the pegs and let out in the belly
		var a: float = 1.5 + k * 0.56
		var line := PackedVector3Array()
		var wide: Array = []
		for i in 11:
			var t: float = i / 10.0
			var sag: float = sin(PI * t)
			line.append(at(a + 0.5 * t, R - 0.30 - 0.30 * sag, WALL - 0.42 - (0.50 + 0.08 * (k % 2)) * sag))
			wide.append(Vector2(0.14 + 0.34 * sag, 0.03 + 0.04 * sag))
		var net := WorldProps.part(self, MeshKit.tube(line, wide, 6, Vector3.UP), net_mat)
		net.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for end: float in [0.0, 0.5]:
			WorldProps.part(self, MeshKit.column([[0.0, 0.022, 0.022], [0.34, 0.016, 0.016]], 6), _dark, at(a + end, R - 0.02, WALL - 0.30), Vector3.ONE, Vector3(-1.25, a + end + PI, 0))
	for k in 3:
		var a2: float = -1.55 - k * 0.11
		WorldProps.part(self, MeshKit.column([[0.0, 0.022, 0.022], [2.3, 0.008, 0.008]], 5), _pale, at(a2, R - 0.12, 0.3), Vector3.ONE, Vector3(0, 0, 0.0))
	for k in 5:
		WorldProps.part(self, WorldProps.ball(), Mats.toon(Color(0.85, 0.25, 0.15) if k % 2 == 0 else Color(0.95, 0.95, 0.90), {"outline": 0.006}), at(0.9 + k * 0.1, R - 0.3, 1.58), Vector3.ONE * 0.06)
	_shelf(1.1, 1.5, ["jar", "jar", "book"])
	# the one that did not get away (it is not large)
	var plank := WorldProps.part(self, MeshKit.round_box(Vector3(0.7, 0.3, 0.04), 0.02), _dark, at(-0.95, R - 0.05, 1.7), Vector3.ONE, Vector3(0, -0.95 + PI, 0))
	plank.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	WorldProps.part(self, WorldProps.ball(), Mats.toon(Color(0.62, 0.70, 0.74), {"outline": 0.006, "spec": 0.6}), at(-0.95, R - 0.1, 1.7), Vector3(0.09, 0.035, 0.02), Vector3(0, -0.95 + PI, 0))
	WorldProps.plaque(self, at(-0.95, R - 0.8, 1.2), "Look at the trophy", "A very small fish is mounted on a wooden board. The label says: \"Caught in Hearthvale pond by Tolle.\"", 1.7)
	# his table and the log he keeps
	var table := _table(at(0.2, 1.3), 0.7)
	WorldProps.part(table, MeshKit.round_box(Vector3(0.4, 0.07, 0.3), 0.01), Mats.toon(Color(0.20, 0.36, 0.52), {"kind": "leather", "outline": 0.006}), Vector3(0, 0.86, 0), Vector3.ONE, Vector3(0, -0.3, 0))
	_stool(at(0.2, 0.3))
	WorldProps.plaque(table, Vector3(0, 0.95, 0.6), "Read Tolle's log", "Tolle has written in this book every day for forty years. On most days he wrote: \"Nothing today.\"\n\nOne page has a folded corner:\n\n\"Three of the old jetty posts are still standing in the pond. When I was a boy, I used to jump across them to the rock in the middle. The birds always left a sunstone there.\n\nI can't do it anymore. My knees are too bad.\"", 1.8)
	# a tin tub, boots, a creel
	var tub := body(at(2.5, 2.9))
	WorldProps.part(tub, MeshKit.column([[0.0, 0.5, 0.5], [0.45, 0.62, 0.62]], 14, true, false), Mats.toon(Color(0.62, 0.64, 0.66), {"kind": "metal", "outline": 0.01, "spec": 0.5}))
	WorldProps.cyl(tub, 0.6, 0.45)
	WorldProps.part(self, MeshKit.column([[0.0, 0.2, 0.16], [0.3, 0.24, 0.18]], 10), WorldProps.mat("nest"), at(-0.7, 3.8))
	_pots([at(0.62, 3.8), at(0.95, 3.6)])
	_stone_here(5, at(2.95, 3.75))
	if GameState.is_night():
		_person(Vector3(-0.3, 0, -2.0), 0.2, {"robe": Color(0.42, 0.30, 0.55), "hair": Color(0.55, 0.50, 0.48)}, [
			"Old Tolle: \"Oh, hello, Ember. I must have fallen asleep. Watch out for the nets on the floor.\"",
		])
	else:
		WorldProps.plaque(self, at(PI, 2.9, 1.0), "Feel the kettle", "The kettle is still warm.", 1.6)
