class_name HollowUpper
extends HollowKit
## The Hollow, the two highest levels.
##   y 40  Under the Roost, the First Ledge, the Hall (Sanctum, the wrong way up: key 1), the Cloakroom (one peg is
##         empty), the Bars (she has to be on both sides of them), the Attic (a shard), the head of the first stair
##   y 30  the Turn, the Font (Shrine: water, and nothing to hold it), the Cold Forge (three pairs of hands: key 2),
##         the Second Ledge, the Quiet Room (a shard)

const Y1 := 40.0
const Y2 := 30.0
const Y3 := 20.0
const Y4 := 10.0
const Y5 := 0.0
const Y6 := -12.0
const FONT := Vector2(-1.0, -91.5)          # where the water stands
const ALCOVE_X := 7.4                       # the wall with the hole in it
const HOLE_Y := 4.9
const FLUE := Vector3(31, Y2, -99.6)

const T_UNDER := "Someone has written on the underside of the root, where nobody could ever reach:\n\nI WAS HERE TOO"
const T_HALL := "These words are upside down, so you have to turn your head to read them:\n\nWHO IS BORN WITHOUT A MOTHER,\nAND IS HER OWN DAUGHTER?\n\nThere is no answer. It only says: ASK HER.\n---\nFlick: \"I don't think this one opens a door. I think he really wants to know.\"\n\nHe looks up at two cold lamps."
const T_CLOAK := "EVERYONE SHE EVER WAS.\n\nI have looked after them. One hook is still empty."
const T_BARS := "SOMEONE HAS TO STAND ON THIS SIDE.\nSOMEONE HAS TO STAND ON THE OTHER SIDE.\n\nIt was always me who had to stay there."
const T_FONT := "THERE WAS WATER.\n\nI remember that there was water. I do not remember what was around it."
const T_FORGE := "IT TAKES THREE TO KEEP IT BURNING.\n\nTwo stand on the bellows, and one goes up the middle."
const T_QUIET := "SHE COMES BACK.\nSHE COMES BACK.\nSHE COMES BACK.\nSHE COMES BACK.\n\nIt goes on like this, all the way up the wall and across the ceiling."

var exit_it: Interactable
# hall
var hang: Array[FireTarget] = []
var gallery: Node3D                # what the chest and the coal are on; it comes down when both lamps burn
var gallery_down := false
var _gallery_bars: Array[Node3D] = []
var chest_k1: Chest
var lock_cloak: StaticBody3D
# cloakroom
var peg: FootPlate
var cloak_door: StaticBody3D
# bars
var bar_plate: FootPlate
var bar_plate2: FootPlate          # its fellow, on the other side of the bars
var bar_door: StaticBody3D
# font
var b_font: Broken
var shutter: StaticBody3D
var shutter_plate: FootPlate
var font_door: StaticBody3D
var font_it: Interactable
# forge
var bellows: Array[FootPlate] = []
var fires: Array[Furnace] = []
var forge_draft: Draft
var chest_k2: Chest
var lock_ledge2: StaticBody3D
var smith: Remains
# the first and second ledges
var web2: Curtain


## A furnace that will not stay in by itself. It burns while somebody stands on its bellows, and a breath after.
class Furnace extends StaticBody3D:
	signal changed
	var lit := false
	var keep := false          # it has been put right, and never goes out again
	var plate: FootPlate
	var _t := 0.0
	var _left := 0.0
	var _flames: Node3D
	var _light: OmniLight3D
	var _bag: Node3D

	func _init(p_plate: FootPlate, brick: Material, fe: Material) -> void:
		plate = p_plate
		add_to_group("flare_target")
		WorldProps.part(self, MeshKit.column([[0.0, 1.35, 1.15], [0.5, 1.30, 1.10], [1.9, 1.12, 0.95], [2.8, 0.80, 0.70], [3.6, 0.52, 0.48], [6.4, 0.44, 0.42]], 12), brick)
		for y: float in [0.42, 2.2, 3.7]:
			var w: float = 1.36 if y < 1.0 else (1.10 if y < 3.0 else 0.56)
			WorldProps.part(self, MeshKit.ring(w, w * 0.86, Vector2(0.06, 0.09), 24, 6), fe, Vector3(0, y, 0))
		# its mouth
		var pts := PackedVector3Array()
		for k in 13:
			var a: float = PI * k / 12.0
			pts.append(Vector3(-cos(a) * 0.62, 0.95 + sin(a) * 0.62, 1.12 - 0.16 * sin(a)))
		pts.insert(0, Vector3(-0.62, 0.42, 1.14))
		pts.append(Vector3(0.62, 0.42, 1.14))
		var r: Array = []
		r.resize(15)
		r.fill(0.13)
		WorldProps.part(self, MeshKit.tube(pts, r, 8), fe)
		WorldProps.part(self, WorldProps.ball(), Mats.toon(Color(0.03, 0.025, 0.03), {"outline": 0.0, "rim": 0.0}), Vector3(0, 0.98, 0.98), Vector3(0.60, 0.60, 0.14))
		_flames = Node3D.new()
		_flames.position = Vector3(0, 0.5, 1.02)
		add_child(_flames)
		var fm := Mats.flame(Color(1.0, 0.26, 0.03), Color(1.0, 0.86, 0.34), 2.0, 0.0)
		for k in 6:
			var x: float = -0.42 + k * 0.168
			var tall: float = 0.62 + 0.24 * absf(sin(k * 2.1))
			var f := WorldProps.part(_flames, MeshKit.tube(MeshKit.bezier(Vector3.ZERO, Vector3(0.10, tall * 0.35, 0.05), Vector3(-0.08, tall * 0.7, 0.04), Vector3(0.03, tall, 0), 8), MeshKit.taper(9, Vector2(0.10, 0.07), Vector2(0.13, 0.08), 0.3), 8), fm, Vector3(x, 0, 0.03 * sin(k * 3.0)))
			f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_flames.visible = false
		_light = OmniLight3D.new()
		_light.light_color = Color(1.0, 0.55, 0.22)
		_light.light_energy = 0.0
		_light.omni_range = 9.0
		_light.position = Vector3(0, 1.3, 2.0)
		add_child(_light)
		# the bag of its bellows, that goes down when somebody is on the plate
		_bag = Node3D.new()
		_bag.position = Vector3(0, 0, 0)
		add_child(_bag)
		WorldProps.cyl(self, 1.15, 4.0)
		WorldProps.collider(self, Vector3(1.4, 1.6, 0.4), Vector3(0, 0.8, 1.0))

	func on_flare(at: Vector3) -> void:
		var mouth: Vector3 = to_global(Vector3(0, 1.0, 1.1))
		if lit or at.distance_to(mouth) > 1.9:
			return
		lit = true
		_left = 2.6
		Sfx.play("flame", -2.0, 0.8)
		changed.emit()

	func stoke(at_once: bool = false) -> void:
		keep = true
		lit = true
		if not at_once:
			changed.emit()

	func _process(delta: float) -> void:
		_t += delta
		_flames.visible = lit
		if not lit:
			_light.light_energy = move_toward(_light.light_energy, 0.0, delta * 6.0)
			return
		if plate.down or keep:
			_left = 2.6
		elif GameState.message_text == "":
			_left -= delta
		var k: float = clampf(_left / 2.6, 0.0, 1.0)
		_flames.scale = Vector3(1.0, 0.35 + 0.65 * k, 1.0)
		for i in _flames.get_child_count():
			(_flames.get_child(i) as Node3D).scale.y = 1.0 + 0.22 * sin(_t * (9.0 + i) + i * 2.0)
		_light.light_energy = 3.2 * k + 0.2 * sin(_t * 9.0)
		if _left <= 0.0:
			lit = false
			Sfx.play("rustle", -6.0, 0.6)
			changed.emit()


func _plan_upper() -> void:
	_chamber("under", "Under the Roost", "root", Vector3(0, Y1, -8), 7.0, 7.5, 7.4, {"p": 2.2, "piers": 0})
	_chamber("ledge1", "The First Ledge", "ash", Vector3(0, Y1, -29), 12.0, 11.0, 10.6, {"p": 2.8, "piers": 9})
	_chamber("hall", "The Hall", "hall", Vector3(29, Y1, -31), 13.0, 12.0, 14.4, {"p": 4.6, "piers": 0})
	_chamber("cloak", "The Cloakroom", "cloak", Vector3(-27, Y1, -31), 11.0, 10.5, 8.2, {"p": 3.0, "piers": 0})
	_chamber("bars", "The Bars", "ash", Vector3(-30, Y1, -57), 12.0, 12.5, 9.6, {"p": 3.4, "piers": 9})
	_chamber("head1", "The Stair Head", "ash", Vector3(-27, Y1, -83), 7.6, 7.6, 8.2, {"p": 2.0, "piers": 0, "floored": false, "low": 1.0, "sd": 4.0})
	_chamber("attic", "The Attic", "ash", Vector3(31, Y1, -57.5), 11.5, 11.5, 8.6, {"p": 2.6, "piers": 7})

	_chamber("turn", "The Turn", "ash", Vector3(-27, Y2, -83), 7.6, 7.6, 10.0, {"p": 2.0, "piers": 0, "tube": true, "sd": 4.0})
	_chamber("shrine", "The Font", "shrine", Vector3(0, Y2, -89), 14.0, 13.0, 10.6, {"p": 3.2, "piers": 0})
	_chamber("forge", "The Cold Forge", "forge", Vector3(31, Y2, -90), 12.5, 14.0, 15.6, {"p": 3.6, "piers": 8, "bare": Rect2(22, -106, 18, 7)})
	_chamber("ledge2", "The Second Ledge", "ash", Vector3(31, Y2, -58), 12.5, 10.0, 8.2, {"p": 4.6, "piers": 8, "shoulder": 0.68})      # long, and low
	_chamber("quiet", "The Quiet Room", "ash", Vector3(31, Y2, -33.5), 11.5, 11.0, 8.6, {"p": 2.4, "piers": 7})

	_way("under", "n", "ledge1", 0.0)
	_way("ledge1", "e", "hall", -31.0)
	_way("ledge1", "w", "cloak", -31.0)
	_way("hall", "n", "attic", 29.0)
	_way("cloak", "n", "bars", -27.0)
	_way("bars", "n", "head1", -27.0)
	_way("turn", "e", "shrine", -84.0)
	_way("shrine", "e", "forge", -89.0)
	_way("forge", "s", "ledge2", 31.0)
	_way("ledge2", "s", "quiet", 31.0)
	join("head1", "turn")
	_gape("ledge1", "n", 0.0, 4.6, 6.0)
	_gape("ledge2", "w", -58.0, 4.6, 6.0)


func _build_upper() -> void:
	_under()
	_ledge1()
	_hall()
	_cloak()
	_bars_()
	_attic()
	_head_stair()
	_font()
	_forge()
	_ledge2()
	_quiet()


# ====================================================================== y 40

func _under() -> void:
	var r: Room = enter("under")
	r.back = Vector3(0, Y1 + 0.3, -5.0)
	# the split she came in by, with a morning still in it
	var t: Transform3D = wall_spot(r, PI * 0.5, 0.5, 0.0)
	var glow := _part(_root, MeshKit.shield_face(0.85, 0.7, 2.6, 0.02), glow_mat("day", Color(1.0, 0.90, 0.68), 1.4), t * Vector3(0, 3.0, 0.12))
	glow.basis = t.basis
	for sx: float in [-1.0, 1.0]:
		for k in 3:
			root(PackedVector3Array([t * Vector3(sx * (1.0 + k * 0.4), -0.1, 0.7 + k * 0.4), t * Vector3(sx * (0.95 + k * 0.2), 1.6, 0.35), t * Vector3(sx * (0.5 + k * 0.25), 3.3, 0.25), t * Vector3(-sx * 0.2, 4.2 + k * 0.3, 0.4)]), 0.34 - k * 0.06, 0.12, "root")
	beam(t * Vector3(0, 2.4, 0.3), Vector3(0.4, Y1 + 0.1, -7.0), 0.7, 1.9, Color(1.0, 0.86, 0.62), 0.20)
	_light(t * Vector3(0, 2.2, 1.6), Color(1.0, 0.86, 0.62), 3.0, 11.0)
	_light(Vector3(0, Y1 + 4.0, -11), Color(1.0, 0.74, 0.46), 1.4, 9.0)
	exit_it = Interactable.new("Climb out into Hearthvale", 2.2, func() -> void: get_tree().call_group("main", "goto", "village"))
	exit_it.position = t * Vector3(0, 1.0, 1.0)
	_root.add_child(exit_it)
	# the roots of the great tree go over and down, all the same way
	var g := RandomNumberGenerator.new()
	g.seed = 5
	for k in 11:
		var a: float = -2.6 + k * 0.52
		var e: Vector2 = r.edge(a, -0.2)
		var top := Vector3(e.x * 0.75, Y1 + 6.4, lerpf(-8, e.y, 0.75))
		var foot := Vector3(e.x * 0.5, Y1 - 0.05, -14.6 - g.randf() * 1.0)
		if absf(e.x) < 2.6:
			continue                 # (nothing across the way through)
		if absf(foot.x) < 2.9:
			foot.x = signf(foot.x + 0.01) * (2.9 + g.randf())
		root(MeshKit.bezier(top, Vector3(e.x * 1.02, Y1 + 4.0, e.y), Vector3(e.x * 0.98, Y1 + 0.7, e.y - 0.5), foot, 9), g.randf_range(0.26, 0.5), 0.10, "root")
	hanging(r, 12, 2.2, 3)
	litter(r, 20, 9, Color(0.86, 0.32, 0.10))
	var it := Interactable.new("Look at the root", 1.9, func() -> void: tell(T_UNDER))
	it.position = Vector3(-2.7, Y1 + 1.2, -13.6)
	_root.add_child(it)
	for k in 4:      # the scratches themselves
		_part(_root, MeshKit.tube(PackedVector3Array([Vector3(-3.15 + k * 0.16, Y1 + 1.5, -13.9), Vector3(-3.12 + k * 0.16, Y1 + 1.2, -13.86)]), [0.018, 0.012], 5), soot_mat(), Vector3.ZERO)
	pots([Vector3(4.6, Y1, -5.6), Vector3(5.2, Y1, -7.0)])
	_say("under", "There is a big room under your tree, and nobody ever told you about it.\n---\nFlick: \"We sleep right above this! I always wondered where the cold air came from.\"")


func _ledge1() -> void:
	var r: Room = enter("ledge1")
	r.back = Vector3(0, Y1 + 0.3, -22.0)
	lip("ledge1", "n", 0.0, 4.6, 4.2)
	lock_cloak = way_lock("ledge1", "cloak", "l1", 0.45)
	var it := Interactable.new("Look down", 2.4, func() -> void: tell("Far below you there is a ring of black spikes. A small light is burning in the middle of it.\n---\nFlick: \"Somebody left a light on down there.\"\n\nHe thinks about it.\n\nFlick: \"Who would live down there?\""))
	it.position = Vector3(0, Y1 + 1.0, -43.2)
	_root.add_child(it)
	_light(Vector3(0, Y1 + 6.0, -28.5), Color(0.8, 0.86, 1.0), 3.0, 18.0)
	ash_floor(r, 7, 401)
	comb(Vector3(-7.4, Y1, -25.0), 9, 1.5, 431)
	comb(Vector3(7.8, Y1, -36.4), 6, 1.0, 432)
	_light(Vector3(0, Y1 + 2.4, -41.5), Color(0.7, 0.8, 1.0), 1.4, 8.0)
	still(Vector3(0, Y1 + 3.5, -30), Vector3(10, 3.5, 10), 80)
	dress_room("ledge1", 10, [Vector3(0, 0, -40)])
	pots([Vector3(8.6, Y1, -21.8), Vector3(9.4, Y1, -23.0), Vector3(-9.0, Y1, -35.4)])
	_say("ledge1", "These walls are not made of stone. They are made of ash, and you can still see the marks of the hands that built them.\n---\nFlick: \"Somebody built all of these rooms!\"")
	_pack("ledge1", "ledge1", [["c", Vector3(-5.5, Y1 + 0.2, -32)], ["c", Vector3(5.5, Y1 + 0.2, -35)]])


## The Sanctum's hall, remembered the wrong way up: columns, statues and banners grow down out of the roof, the
## torches burn downward, and the chest is where a chest would be if you were standing on the ceiling.
func _hall() -> void:
	var r: Room = enter("hall")
	var c := Vector3(29, Y1, -31)
	r.back = c + Vector3(-10.0, 0.3, 0)
	for e: Array in [[-7.4, -6.8], [-1.0, -8.4], [5.6, -7.4], [-7.4, 6.8], [-1.0, 8.4], [5.6, 7.4]]:
		var top := Vector3(c.x + e[0], Y1 + _roof_at(r, e[0], e[1]) + 0.2, c.z + e[1])
		var ln: float = 7.4 if absf(e[0]) > 1.0 else 7.0
		_part(_root, MeshKit.column([[-ln, 0.62, 0.62], [-ln + 0.35, 0.50, 0.50], [-ln + 0.5, 0.40, 0.40], [-0.8, 0.44, 0.44], [-0.3, 0.70, 0.70], [0.0, 0.86, 0.86]], 12), stone("hall"), top)
		_part(_root, MeshKit.column([[0.0, 0.02, 0.02], [0.5, 0.30, 0.30], [0.7, 0.24, 0.24]], 9), stone("hall"), top - Vector3(0, ln + 0.68, 0))
	# a proud bird on its plinth, head down, looking surprised
	for e: Array in [[-3.8, -4.0, 0.4], [-3.8, 4.4, 2.4]]:
		var y: float = _roof_at(r, e[0], e[1])
		var up := Node3D.new()
		up.position = Vector3(c.x + e[0], Y1 + y + 0.1, c.z + e[1])
		up.rotation = Vector3(PI, e[2], 0)
		_root.add_child(up)
		_part(up, MeshKit.column([[0.0, 0.8, 0.8], [0.4, 0.6, 0.6], [2.2, 0.42, 0.42], [2.4, 0.6, 0.6]], 11), stone("hall"), Vector3.ZERO)
		var bird := PhoenixModel.new()
		bird.position.y = 2.4
		bird.scale = Vector3.ONE * 2.6
		bird.animate(0.1, 0.0, 0.35)
		up.add_child(bird)
		_paint_bird(bird, Color(0.86, 0.58, 0.22))
	# banners that hang up
	for a: float in [0.62, 2.1, 2.55, 3.75, 4.2, 5.3]:
		var hold := hanging_cloth(r, a, 0.5, 1.7, 3.0, "bird", Color(0.70, 0.08, 0.06), Color(1.0, 0.74, 0.24))
		hold.rotate_object_local(Vector3.BACK, PI)
	# two braziers that hang by their feet
	for z: float in [-35.2, -26.8]:
		var t := FireTarget.new()
		t.position = Vector3(35.8, Y1 + 2.30, z)
		t.rotation.x = PI
		_root.add_child(t)
		_part(_root, MeshKit.tube(PackedVector3Array([Vector3(35.8, Y1 + 2.2, z), Vector3(35.85, Y1 + 4.4, z), Vector3(35.8, Y1 + _roof_at(r, 6.8, z + 31.0) + 0.2, z)]), [0.10, 0.06, 0.09], 7), iron(), Vector3.ZERO)
		t.kindled.connect(_hall_warm)
		hang.append(t)
	# the gallery the chest is on (it thinks it is a floor), and bars down the front of it
	# When both lamps are lit the room remembers which way is down, and all of that comes to the floor.
	var y5: float = Y1 + 5.2
	var room_: Node3D = _root
	gallery = Node3D.new()
	room_.add_child(gallery)
	_root = gallery
	slab([PackedVector2Array([Vector2(38.0, -36.8), Vector2(43.6, -36.8), Vector2(43.6, -25.2), Vector2(38.0, -25.2)])], y5, 0.9, rings("hall", Vector2(29, -31)))
	for e: Array in [[Vector3(38.2, y5 + 1.7, -31.0), Vector3(0.12, 3.6, 11.8)], [Vector3(40.7, y5 + 1.7, -36.7), Vector3(5.2, 3.6, 0.12)], [Vector3(40.7, y5 + 1.7, -25.3), Vector3(5.2, 3.6, 0.12)]]:
		_gallery_bars.append(bars(e[0], e[1]))
	for z: float in [-35.4, -31.0, -26.6]:          # (what holds it up goes down with it, through the floor)
		_gallery_bars.append(_part(_root, MeshKit.tube(PackedVector3Array([Vector3(42.0, Y1 + 2.6, z), Vector3(40.6, Y1 + 3.6, z), Vector3(38.5, y5 - 0.8, z)]), [0.42, 0.34, 0.30], 8), stone("hall"), Vector3.ZERO))
	chest_k1 = key_chest(Vector3(40.6, y5, -33.4), -PI * 0.5, false, "k1")
	coal("hall", Vector3(40.0, y5, -28.4), "The color comes back to the room. It is still upside down, but it does not feel so sad anymore.\n---\nFlick: \"It's red! It was red all along, under the grey! Let's do another one!\"")
	_root = room_
	carving(Vector3(22.6, Y1, -38.0), 0.35, T_HALL)
	_light(Vector3(28, Y1 + 5.8, -31), Color(1.0, 0.70, 0.42), 3.6, 20.0)
	_light(Vector3(21.5, Y1 + 3.6, -24.5), Color(1.0, 0.70, 0.42), 1.8, 11.0)
	ash_floor(r, 6, 402)
	for a: float in [1.25, 1.9, 4.45]:
		sconce(r, a, 2.6, 1.6, 9.0)
	_light(Vector3(40.0, y5 + 2.0, -31), Color(1.0, 0.72, 0.42), 2.0, 8.0)
	still(Vector3(29, Y1 + 4, -31), Vector3(11, 4, 10), 80)
	_say("hall", "You know this room. You have been in one just like it, but this one is upside down.\n---\nFlick: \"He put the floor on the ceiling!\"")
	_pack("hall", "hall", [["kiln", Vector3(28.4, Y1 + 0.1, -31)], ["m", Vector3(30, Y1 + 3.0, -27)], ["c", Vector3(27, Y1 + 0.2, -37)]])


## Greys a bird, or gives a statue of one the colour it had.
func _paint_bird(bird: PhoenixModel, c: Color) -> void:
	for m in bird.find_children("*", "MeshInstance3D", true, false):
		(m as MeshInstance3D).material_override = tint("bird", c, {"color2": c.lightened(0.3), "pale": 0.75})


func _roof_at(r: Room, dx: float, dz: float) -> float:
	var hw: float = r.h * (r as Cell).shoulder
	var f: float = clampf(sqrt(pow(dx / r.rx, 2.0) + pow(dz / r.rz, 2.0)), 0.0, 1.0)
	return hw + (r.h - hw) * sqrt(maxf(0.0, 1.0 - f * f))


## Both lamps burning: the gallery, which has been hanging on to the ceiling, lets itself down.
func _hall_warm() -> void:
	if not (hang[0].lit and hang[1].lit) or gallery_down:
		return
	gallery_down = true
	mark("hall_fire")
	var low: float = -5.2 + 0.02
	if not _live:
		gallery.position.y = low
		for b in _gallery_bars:
			b.queue_free()
		_gallery_bars.clear()
		return
	var ember: EmberPlayer = player()
	if ember != null and here == "hall" and ember.global_position.x > 37.2 and ember.global_position.y < Y1 + 4.4:
		ember.global_position.x = 36.4             # (not on top of her)
	Sfx.play("stone", -2.0, 0.5)
	var tw := create_tween()
	tw.tween_interval(0.5)
	tw.tween_property(gallery, "position:y", low, 3.0).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func() -> void:
		Sfx.play("hit", -2.0, 0.4)
		for b in _gallery_bars:
			b.queue_free()
		_gallery_bars.clear())
	tell("Both lamps are burning, and the room remembers which way is down.\n\nHigh up on the far wall, a piece of the floor starts to move toward you.\n---\nFlick: \"The floor is coming down!\"")


## A long rail of dresses, and a peg with nothing on it.
func _cloak() -> void:
	var r: Room = enter("cloak")
	var c := Vector3(-27, Y1, -31)
	r.back = c + Vector3(8.2, 0.3, 0)
	peg = foot_plate(c + Vector3(4.7, 0, 4.7), PI)
	peg.changed.connect(_on_peg)
	for i in 8:
		var a: float = deg_to_rad(208.0 - i * 26.0)
		var at := Vector3(c.x + cos(a) * 6.65, Y1, c.z + sin(a) * 6.65)
		if i == 7:
			at = peg.position
		var yaw: float = atan2(c.x - at.x, c.z - at.z)
		var hook := Node3D.new()
		hook.position = at
		hook.rotation.y = yaw
		_root.add_child(hook)
		_part(hook, MeshKit.tube(PackedVector3Array([Vector3(0, _roof_at(r, at.x - c.x, at.z - c.z) + 0.1, -0.1), Vector3(0.03, 3.4, 0), Vector3(0, 2.35, 0), Vector3(0, 2.12, 0.07), Vector3(0, 2.05, 0.18), Vector3(0, 2.16, 0.26)]), [0.05, 0.035, 0.035, 0.035, 0.03, 0.015], 6), iron(), Vector3.ZERO)
		if i < 7:
			_dress(hook, ROBES[i], i)
	cloak_door = way_door("cloak", "bars", true, 0.35)
	carving(c + Vector3(-2.4, 0, -7.0), 0.25, T_CLOAK)
	_light(c + Vector3(0, 5.0, 0), Color(1.0, 0.86, 0.74), 2.8, 16.0)
	_light(peg.position + Vector3(0, 3.0, 0), Color(0.8, 0.88, 1.0), 2.0, 5.0)
	still(c + Vector3(0, 2.6, 0), Vector3(9, 2.4, 9), 56)
	for a: float in [0.6, 2.5, 3.6, 5.7]:
		sconce(r, a, 2.5)
	ash_floor(r, 7, 403)
	pods(r, 5.0, 2.4, 8)
	flakes(r, 14, 1.8, 77)
	_say("cloak", "Seven old dresses are hanging on seven hooks. They are all just your size.\n---\nFlick: \"They would all fit you. How does he know your size?\"")


## A dress with nobody in it.
func _dress(parent: Node3D, c: Color, i: int) -> void:
	var m := tint("dress%d" % i, c, {"color2": c.lightened(0.25), "double_sided": true, "pale": 0.55, "grain_scale": 7.0})
	var trim := tint("trim%d" % i, Color(0.96, 0.74, 0.28), {"pale": 0.85})
	var hold := Node3D.new()
	hold.position = Vector3(0, 0.62, 0.14)
	hold.rotation.z = 0.05 * sin(i * 2.0)
	parent.add_child(hold)
	var pts := PackedVector3Array()
	var rad: Array = []
	var prof: Array = [[0.0, 0.40, 0.20], [0.14, 0.385, 0.20], [0.45, 0.27, 0.15], [0.70, 0.17, 0.10], [0.80, 0.155, 0.09], [1.05, 0.20, 0.10], [1.26, 0.195, 0.085], [1.36, 0.09, 0.05], [1.40, 0.075, 0.045]]
	for e: Array in prof:
		pts.append(Vector3(0.015 * sin(float(e[0]) * 4.0 + i), e[0], 0))
		rad.append(Vector2(e[1], e[2]))
	_part(hold, MeshKit.tube(pts, rad, 20, Vector3.RIGHT, false, false), m, Vector3.ZERO)
	for k in 9:       # folds
		var x: float = -0.32 + k * 0.08
		_part(hold, MeshKit.tube(PackedVector3Array([Vector3(x * 0.36, 0.72, 0.105), Vector3(x * 0.75, 0.35, 0.165), Vector3(x * 1.08, 0.02, 0.20 * sqrt(maxf(0.05, 1.0 - pow(x / 0.42, 2.0))))]), [0.008, 0.017, 0.022], 5), m, Vector3.ZERO)
	for sx: float in [-1.0, 1.0]:
		_part(hold, MeshKit.tube(PackedVector3Array([Vector3(sx * 0.17, 1.25, 0), Vector3(sx * 0.29, 1.02, 0.04), Vector3(sx * 0.32, 0.74, 0.06), Vector3(sx * 0.33, 0.60, 0.07)]), [Vector2(0.07, 0.06), Vector2(0.062, 0.045), Vector2(0.07, 0.04), Vector2(0.08, 0.035)], 10), m, Vector3.ZERO)
	_part(hold, MeshKit.ring(0.165, 0.10, Vector2(0.02, 0.035), 20, 6), trim, Vector3(0, 0.78, 0))
	_part(hold, MeshKit.ring(0.40, 0.205, Vector2(0.018, 0.04), 26, 6), trim, Vector3(0, 0.05, 0))
	_part(hold, MeshKit.tube(PackedVector3Array([Vector3(-0.17, 1.30, 0), Vector3(0, 1.44, 0.0), Vector3(0.17, 1.30, 0)]), [0.018, 0.022, 0.018], 6), iron(), Vector3.ZERO)
	_part(hold, MeshKit.tube(PackedVector3Array([Vector3(0, 1.44, 0), Vector3(0, 1.50, 0)]), [0.014, 0.014], 5), iron(), Vector3.ZERO)


func _on_peg(down: bool) -> void:
	if done("cloak"):
		return
	_move_door(cloak_door, down)
	if not down:
		return
	if peg.by in ["leaving", "dead"]:
		mark("cloak")
		if _live and peg.by == "leaving":
			get_tree().create_timer(4.4 if burns <= 1 else 1.0).timeout.connect(func() -> void:
				if is_inside_tree():
					tell("Now there are eight. The door stays open.\n---\nFlick: \"It thinks that's another dress. I don't like that, but at least it worked.\""))
	elif once("peg_her"):
		tell("The door opens, but only while you stand there.\n---\nFlick: \"Somebody has to stay here to keep it open. But we both want to go through!\"")


## Bars from wall to wall, a plate on the near side, and a door on the far one that wants somebody on the plate.
func _bars_() -> void:
	var r: Room = enter("bars")
	var c := Vector3(-30, Y1, -57)
	r.back = c + Vector3(3.0, 0.3, 9.6)
	bars(c + Vector3(0, 4.8, 0.4), Vector3(25.0, 9.6, 0.12))
	for x: float in [-9.0, -4.5, 0.0, 4.5, 9.0]:
		_part(_root, MeshKit.column([[0.0, 0.5, 0.5], [0.3, 0.32, 0.32], [7.0, 0.26, 0.26], [9.4, 0.5, 0.5]], 9), stone("ash"), c + Vector3(x, 0, 0.4))
	bar_plate = foot_plate(c + Vector3(5.4, 0, 6.2), PI)
	bar_door = way_door("bars", "head1", true, 0.4)
	# two plates, one on each side, and both at once. (It used to be one plate and one door, which is what the
	# Cloakroom next door has just asked.)
	bar_plate2 = foot_plate(c + Vector3(-5.4, 0, -6.4), 0.0)
	for p: FootPlate in [bar_plate, bar_plate2]:
		p.changed.connect(func(down: bool) -> void:
			if done("bars") or not down:
				return
			if bar_plate.down and bar_plate2.down:
				mark("bars")
				_move_door(bar_door, true)
				tell("One of you is standing on each side of the bars. The far door opens and stays open.\n---\nFlick: \"I waved at the other you, and she waved back!\"")
			elif once("one_plate"):
				Sfx.play("stone", -9.0, 1.3)
				tell("The far door shakes, but it does not open.\n---\nFlick: \"There's another plate like this one, on the OTHER side of the bars.\""))
	carving(c + Vector3(-5.8, 0, 6.6), PI - 0.4, T_BARS)
	_light(c + Vector3(0, 5.4, 6.4), Color(0.8, 0.86, 1.0), 2.8, 15.0)
	_light(c + Vector3(0, 5.4, -6.4), Color(0.8, 0.86, 1.0), 2.8, 15.0)
	ash_floor(r, 8, 404)
	dress_room("bars", 10, [Vector3(-42, 0, -56.6), Vector3(-18, 0, -56.6)])
	pots([c + Vector3(8.6, 0, 7.8), c + Vector3(-8.8, 0, -7.4)])
	_say("bars", "Flick: \"The plate is on this side, and the door is way over there. How can we do both?\"")
	_pack("bars", "bars", [["c", c + Vector3(-4, 0.2, 4.0)], ["h", c + Vector3(5, 0.1, -6.0)]])


func _attic() -> void:
	var r: Room = enter("attic")
	var c := Vector3(31, Y1, -57.5)
	r.back = c + Vector3(-2.0, 0.3, 8.4)
	var shard := Chest.new("hollow_shard", "There is a smaller chest inside the chest. He made it himself. Inside that one, you find an EMBER SHARD.")
	_at_wall(shard, r, 226.0, 0.75)
	_root.add_child(shard)
	shard.opened.connect(func() -> void: GameState.add_shard())
	# a heap of things that fell out of people's pockets, sorted
	var it := Interactable.new("Look at the shelf", 2.2, func() -> void: tell("These are things that fell through the cracks in Hearthvale: a thimble, eleven buttons, a spoon, and one of Pip's marbles.\n\nSomeone has cleaned all of them.\n---\nFlick: \"Look, that's my other bootlace!\""))
	_root.add_child(it)
	var hold := Node3D.new()
	_at_wall(hold, r, 316.0, 0.55)
	_root.add_child(hold)
	it.position = hold.transform * Vector3(0, 1.0, 1.2)
	for y: float in [0.7, 1.35]:
		_part(hold, MeshKit.round_box(Vector3(2.4, 0.10, 0.5), 0.04, 0.04, int(y * 3.0)), stone("ash"), Vector3(0, y, 0))
		for k in 9:
			_part(hold, [MeshKit.ring(0.05, 0.05, Vector2(0.02, 0.03), 10, 5), MeshKit.gem(5, 0.07, 0.05, 0.05, 0.03), MeshKit.column([[0.0, 0.06, 0.06], [0.12, 0.045, 0.045]], 8)][k % 3], paint("trinket%d" % (k % 4), [Color(0.8, 0.2, 0.1), Color(0.9, 0.7, 0.2), Color(0.3, 0.5, 0.7), Color(0.8, 0.8, 0.75)][k % 4]) if k % 3 != 0 else brass(), Vector3(-1.0 + k * 0.25, y + 0.09, 0.05))
	for sx: float in [-1.1, 1.1]:
		_part(hold, MeshKit.column([[0.0, 0.07, 0.07], [1.5, 0.06, 0.06]], 7), stone("ash"), Vector3(sx, 0, -0.1))
	_light(c + Vector3(0, 4.8, 0), Color(0.8, 0.86, 1.0), 2.8, 16.0)
	ash_floor(r, 7, 405)
	comb(c + Vector3(-8.0, 0, 3.4), 7, 1.3, 436)
	keepsakes(c, 406)
	dress_room("attic", 8, [hold.position, shard.position])
	spill([c + Vector3(1.2, 0.1, -8.4), c + Vector3(1.8, 0.1, -8.2)], 5)
	_pack("attic", "attic", [["m", c + Vector3(3, 3.0, -3)], ["m", c + Vector3(-3, 3.0, -1)]])


## Stands a thing with its back to the wall of a room, `deg` round from the east and `off` metres out from the stones, facing in.
func _at_wall(n: Node3D, r: Room, deg: float, off: float) -> void:
	var t: Transform3D = wall_spot(r, deg_to_rad(deg), off, 0.0)
	n.position = t.origin
	n.rotation.y = t.basis.get_euler().y


## A winding stair of ash, down one level.
func _head_stair() -> void:
	var c := Vector2(-27, -83)
	enter("head1").back = Vector3(-27, Y1 + 0.3, -77.6)
	slab([sector2(c, 0.0, 8.0, 50.0, 130.0)], Y1, 0.8, rings("ash", c))
	var body := StaticBody3D.new()
	body.position = Vector3(c.x, 0, c.y)
	enter("turn")
	R("turn").back = Vector3(-22.6, Y2 + 0.3, -83)
	_root.add_child(body)
	steps_round(body, 3.0, 6.3, deg_to_rad(52.0), deg_to_rad(-300.0), Y1, Y2 + 0.02, stone("ash"), 0.5, R("turn"))
	_newel(c, Y2, Y1 + 3.0, 3.0, deg_to_rad(52.0), deg_to_rad(-300.0), Y1, Y2)
	_light(Vector3(c.x, Y1 + 4.4, c.y), Color(0.8, 0.86, 1.0), 2.2, 12.0, R("head1").node)
	_light(Vector3(c.x, Y2 + 3.4, c.y), Color(0.7, 0.8, 1.0), 2.4, 12.0)
	for a: float in [0.9, 2.4, 3.9, 5.4]:
		pods(R("turn"), a, 2.0 + 1.2 * fmod(a, 1.7), int(a * 10.0))
	sconce(R("turn"), 3.2, 4.8)
	sconce(R("turn"), 1.6, 3.0)
	flakes(R("head1"), 8, 1.6, 21)
	_say("turn", "It is colder down here, and your voice does not echo at all.")


## A rail along the inside of a winding stair, so that the eye has something to follow down.
func _newel(c: Vector2, _y0: float, _y1: float, r: float, a0: float, a1: float, ya: float, yb: float) -> void:
	var pts := PackedVector3Array()
	var n: int = int(absf(a1 - a0) / 0.22)
	var list: Array = []
	for i in n + 1:
		var u: float = float(i) / n
		var a: float = lerpf(a0, a1, u)
		var p := Vector3(c.x + cos(a) * (r + 0.05), lerpf(ya, yb, u) + 0.95, c.y + sin(a) * (r + 0.05))
		pts.append(p + Vector3(0, 0.05 * sin(i * 2.0), 0))
		if i % 3 == 0:
			list.append([MeshKit.tube(PackedVector3Array([p - Vector3(0, 1.0, 0), p - Vector3(0, 0.5, 0) + Vector3(0.04 * sin(i), 0, 0.04 * cos(i)), p]), [0.09, 0.055, 0.07], 6), Transform3D.IDENTITY])
	_part(_root, bunch(list), stone(_wing()), Vector3.ZERO)
	_part(_root, MeshKit.tube(pts, _same(0.10, pts.size()), 7, Vector3.UP), stone(_wing()), Vector3.ZERO)


static func sector2(c: Vector2, r0: float, r1: float, a0: float, a1: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n: int = maxi(3, int(absf(a1 - a0) / 6.0))
	for i in n + 1:
		var a: float = deg_to_rad(lerpf(a0, a1, float(i) / n))
		out.append(c + Vector2(cos(a), sin(a)) * r1)
	if r0 < 0.05:
		out.append(c)
		return out
	for i in n + 1:
		var a: float = deg_to_rad(lerpf(a1, a0, float(i) / n))
		out.append(c + Vector2(cos(a), sin(a)) * r0)
	return out


# ====================================================================== y 30

## The drowned shrine. Whole, the font has its water: a pillar of it, standing on the floor, and a stream that goes off
## from the top of the pillar through the air and out by a hole in the wall. She is too big for the hole. The hole has a
## lid, and the lid wants somebody on the plate.
func _font() -> void:
	var r: Room = enter("shrine")
	var c := Vector3(0, Y2, -89)
	r.back = Vector3(-11.0, Y2 + 0.3, -84.4)
	# the wall, and the hole in it
	var hz: float = FONT.y
	var leaf := _slab_wall(Vector3(ALCOVE_X, Y2 + 1.8, -82.6), Vector3(0.74, 3.6, 3.2))
	leaf.set_meta("leaf", true)
	for e: Array in [[-75.4, -81.0, 0.0, 10.8], [-81.0, -84.2, 3.6, 10.8], [-84.2, hz + 0.55, 0.0, 10.8], [hz - 0.55, -103.0, 0.0, 10.8], [hz + 0.55, hz - 0.55, 0.0, HOLE_Y - 0.35], [hz + 0.55, hz - 0.55, HOLE_Y + 0.92, 10.8]]:
		_slab_wall(Vector3(ALCOVE_X, Y2 + (float(e[2]) + float(e[3])) * 0.5, (float(e[0]) + float(e[1])) * 0.5), Vector3(0.8, float(e[3]) - float(e[2]), float(e[0]) - float(e[1])))
	_part(_root, MeshKit.ring(0.80, 0.86, Vector2(0.16, 0.16), 24, 7), brass(), Vector3(ALCOVE_X - 0.44, Y2 + HOLE_Y + 0.13, hz)).rotation.z = PI * 0.5
	shutter = StaticBody3D.new()
	shutter.position = Vector3(ALCOVE_X - 0.62, Y2 + HOLE_Y + 0.13, hz)
	_root.add_child(shutter)
	WorldProps.collider(shutter, Vector3(0.16, 1.6, 1.4), Vector3.ZERO)
	_part(shutter, MeshKit.column([[-0.07, 0.72, 0.72], [0.0, 0.78, 0.78], [0.07, 0.72, 0.72]], 20), brass(), Vector3.ZERO).rotation.z = PI * 0.5
	for k in 6:
		_part(shutter, MeshKit.tube(PackedVector3Array([Vector3(-0.09, 0, 0), Vector3(-0.09, sin(k * 1.047) * 0.66, cos(k * 1.047) * 0.66)]), [0.05, 0.03], 6), iron(), Vector3.ZERO)
	shutter_plate = foot_plate(Vector3(-6.6, Y2, -95.6), -PI * 0.5)
	shutter_plate.changed.connect(func(down: bool) -> void: _slide_shutter(down, false))
	# the water: a pillar, and a stream
	stand_water("pillar", disc_poly(FONT, 1.35, 22), Y2, Y2 + 5.3, Vector3.ZERO, false)
	stand_water("stream", rect_poly(FONT.x + 0.9, ALCOVE_X + 1.0, hz - 0.62, hz + 0.62), Y2 + 4.3, Y2 + 5.3, Vector3(1.7, 0, 0), false)
	# the font, in bits: a bowl on a foot, that the pillar stands in when it is whole
	b_font = broken("font", Vector3(FONT.x, Y2, FONT.y))
	b_font.centre = Vector3(0, 0.6, 0)
	b_font.reach = 13.0
	for k in 14:
		var a: float = TAU * k / 14.0
		var o := Vector3(cos(a), 0, sin(a))
		piece(b_font, MeshKit.tube(PackedVector3Array([o * 1.42 + Vector3(0, -0.02, 0), o * 1.60 + Vector3(0, 0.12, 0), o * 1.52 + Vector3(0, 0.26, 0)]), [Vector2(0.38, 0.10), Vector2(0.40, 0.13), Vector2(0.37, 0.08)], 7, o.cross(Vector3.UP)), stone("shrine") if k % 3 != 0 else brass(), Vector3.ZERO)
	for k in 7:
		var a: float = k * 0.9
		_part(b_font.ruin, MeshKit.blob(k, 0.3, 1.4, 0.4), stone("shrine"), Vector3(cos(a) * (0.6 + 0.12 * k), 0.06, sin(a) * (0.6 + 0.12 * k)), Vector3(0.32, 0.18, 0.22))
	b_font.mended.connect(func(on: bool) -> void:
		set_water("pillar", on)
		set_water("stream", on)
		Sfx.play("splash", -2.0, 0.6)
		if on and once("font"):
			tell("The water comes back. It stands in the air, as if there were a glass around it.\n---\nFlick: \"Water can't do that! But I'm not going to complain.\""))
	# the alcove
	font_door = way_door("shrine", "forge", true, 0.35)
	coal("shrine", Vector3(10.8, Y2, -86.2), "The walls turn blue, one tile at a time. Far away you can hear water running.")
	font_it = lever(Vector3(11.0, Y2, -95.0), -PI * 0.5 - 0.3, "Pull the chain", func() -> void:
		if done("font"):
			tell("Both ways are open.")
			return
		mark("font")
		_open_font(false))[0]
	# a way back through the wall, shut from this side
	carving(Vector3(-6.0, Y2, -79.4), PI + 0.5, T_FONT)
	_light(Vector3(-3, Y2 + 6.4, -88), Color(0.66, 0.96, 1.0), 3.4, 19.0)
	_light(Vector3(10.6, Y2 + 4.4, -89), Color(0.66, 0.96, 1.0), 2.4, 12.0)
	inlay(Vector3(FONT.x, Y2, FONT.y), 3.4, 0.22, "shrine")
	inlay(Vector3(FONT.x, Y2, FONT.y), 6.2, 0.16, "shrine")
	ash_floor(r, 6, 407)
	still(Vector3(-3, Y2 + 3.6, -89), Vector3(10, 3.6, 11), 80)
	dress_room("shrine", 11, [Vector3(7.4, 0, -76.6), Vector3(7.4, 0, -101.6), Vector3(12.6, 0, -95)])
	pots([Vector3(-11.4, Y2, -94.6), Vector3(10.4, Y2, -80.0)])
	_say("shrine", "This looks like the shrine under the lake, but there is no water in it.")
	_pack("shrine", "shrine", [["m", Vector3(-3, Y2 + 3, -84)], ["stilt", Vector3(2.0, Y2 + 0.1, -86.0)]], func() -> bool: return player().global_position.x < ALCOVE_X)


## At its top the pillar leans over into the stream; and the stream keeps to its own middle.
func current_at(p: Vector3) -> Vector3:
	var w: Dictionary = _water_at(p)
	if w.is_empty():
		return Vector3.ZERO
	if w["id"] == "pillar" and p.y > float(w["top"]) - 1.6:
		return Vector3(1.6, 0, clampf((FONT.y - p.z) * 1.6, -1.2, 1.2))
	if w["id"] == "stream":
		return (w["flow"] as Vector3) + Vector3(0, 0, clampf((FONT.y - p.z) * 1.6, -0.8, 0.8))
	return w["flow"]


## An egg set down against the rim of the font, and not quite in it, is drawn in: she will have meant it.
func _tick_font() -> void:
	if not b_font.on:
		return
	var egg: PhoenixEgg = PhoenixEgg.out(get_tree())
	if egg == null or egg.global_position.y > Y2 + 1.0 or egg.global_position.y < Y2 - 1.0:
		return
	var d := Vector3(FONT.x - egg.global_position.x, 0, FONT.y - egg.global_position.z)
	if d.length() < 2.5 and d.length() > 0.9:
		egg.drift = d.normalized() * 1.3


func _slab_wall(at: Vector3, size: Vector3) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.position = at
	_root.add_child(b)
	WorldProps.collider(b, size, Vector3.ZERO)
	# leaves of ash standing side by side, not a slab
	var list: Array = []
	var long: float = size.z
	var n: int = maxi(1, int(long / 0.75))
	for k in n:
		var z: float = -long * 0.5 + long * (k + 0.5) / n
		var pts := PackedVector3Array()
		var rad: Array = []
		var m: int = maxi(2, int(size.y / 0.9))
		for j in m + 1:
			pts.append(Vector3(0.05 * sin(j * 1.4 + k * 2.0), -size.y * 0.5 + size.y * j / m, z + 0.03 * sin(j * 2.2 + k)))
			rad.append(Vector2(size.x * (0.52 + 0.06 * sin(j * 1.9 + k)), long / n * 0.60))
		list.append([MeshKit.tube(pts, rad, 9), Transform3D.IDENTITY])
	_part(b, bunch(list), stone(_wing()), Vector3.ZERO)
	return b


func _slide_shutter(open: bool, at_once: bool) -> void:
	var y: float = Y2 + HOLE_Y + 0.13 + (1.75 if open else 0.0)
	if at_once:
		shutter.position.y = y
	else:
		Sfx.play("stone", -7.0, 1.3)
		create_tween().tween_property(shutter, "position:y", y, 0.5).set_trans(Tween.TRANS_SINE)


func _open_font(at_once: bool) -> void:
	if at_once:
		_set_door(font_door, true)
	else:
		_move_door(font_door, true)
		tell("The wall behind you folds up, and a door opens in front of you.")
	# one leaf of the wall comes out, for good
	for n in R("shrine").node.get_children():
		if n is StaticBody3D and n.has_meta("leaf"):
			n.queue_free()


## Three furnaces' worth of cold. Two hearths, each with a bellows that has to be stood on, and a flue over the middle.
func _forge() -> void:
	var r: Room = enter("forge")
	var c := Vector3(31, Y2, -90)
	r.back = Vector3(21.6, Y2 + 0.3, -89)
	for sx: float in [-1.0, 1.0]:
		var p := foot_plate(Vector3(c.x + sx * 6.2, Y2, -94.4), PI, 1.05)
		bellows.append(p)
		var f := Furnace.new(p, stone("forge"), iron())
		f.position = Vector3(c.x + sx * 5.6, Y2, -100.0)
		f.rotation.y = -sx * 0.30
		_root.add_child(f)
		fires.append(f)
		f.changed.connect(_forge_heat)
		_bellows(p, f, sx)
	# the loft over the flue
	var y5: float = Y2 + 5.0
	slab([PackedVector2Array([Vector2(27.4, -105.0), Vector2(34.6, -105.0), Vector2(34.6, -101.2), Vector2(27.4, -101.2)])], y5, 0.8, rings("forge", Vector2(31, -90)))
	bars(Vector3(31, y5 + 1.8, -101.3), Vector3(7.4, 3.7, 0.12))
	bars(Vector3(27.5, y5 + 1.8, -103.2), Vector3(0.12, 3.7, 3.8))
	bars(Vector3(34.5, y5 + 1.8, -103.2), Vector3(0.12, 3.7, 3.8))
	for x: float in [27.9, 34.1]:
		_part(_root, MeshKit.tube(PackedVector3Array([Vector3(x, Y2 - 0.1, -102.4), Vector3(x, Y2 + 2.4, -102.3), Vector3(x, y5 - 0.7, -101.9)]), [0.55, 0.42, 0.5], 9), stone("forge"), Vector3.ZERO)
		WorldProps.cyl(WorldProps.body(_root as Node3D, Vector3(x, Y2, -102.4)), 0.45, 4.4)
	_part(_root, MeshKit.ring(1.75, 1.75, Vector2(0.18, 0.12), 30, 7), iron(), Vector3(FLUE.x, Y2 + 0.07, FLUE.z))
	for k in 7:
		_part(_root, MeshKit.tube(PackedVector3Array([Vector3(FLUE.x - 1.6 + k * 0.53, Y2 + 0.06, FLUE.z - 1.72 * sqrt(1.0 - pow((k - 3) / 3.4, 2.0))), Vector3(FLUE.x - 1.6 + k * 0.53, Y2 + 0.06, FLUE.z + 1.72 * sqrt(1.0 - pow((k - 3) / 3.4, 2.0)))]), [0.05, 0.05], 5), iron(), Vector3.ZERO)
	_part(_root, _ball, soot_mat(), Vector3(FLUE.x, Y2, FLUE.z), Vector3(1.7, 0.02, 1.7))
	chest_k2 = key_chest(Vector3(29.0, y5, -103.4), 0.3, false, "k2")
	coal("forge", Vector3(33.0, y5, -103.4), "Both fireplaces are burning, and this time they keep on burning.\n---\nFlick: \"Now it looks like a real forge!\"")
	# somebody to be the third
	smith = lie_down(KeepEcho.shape({"apron": true, "cap": true, "left": Vector3(0.3, 0.9, 0.2), "right": Vector3(-0.3, 0.8, 0.25)}), 1.7, Vector3(22.6, Y2 + 0.03, -83.4))
	sigh(Vector3(38.2, Y2 + 0.02, -81.6))
	carving(Vector3(26.4, Y2, -79.4), PI - 0.3, T_FORGE)
	# anvils, and what was being made
	for e: Array in [[36.6, -88.2, 0.5], [25.6, -91.0, 2.2]]:
		_anvil(Vector3(e[0], Y2, e[1]), e[2])
	lock_ledge2 = way_lock("forge", "ledge2", "l2", 0.3)
	_light(c + Vector3(0, 8.4, 3.0), Color(1.0, 0.58, 0.30), 3.6, 23.0)
	_light(Vector3(31, y5 + 2.2, -103), Color(1.0, 0.60, 0.32), 1.8, 7.0)
	ash_floor(r, 8, 408)
	for e: Array in [[22.4, -94.6, 0.3], [40.6, -90.6, -0.2]]:
		crate(Vector3(e[0], Y2, e[1]), Vector3(1.3, 0.8, 1.9), e[2], char_wood())
	dress_room("forge", 10, [Vector3(31, 0, -104), Vector3(25, 0, -102), Vector3(37, 0, -102), Vector3(20, 0, -83)])
	pots([Vector3(41.0, Y2, -86.0), Vector3(41.4, Y2, -87.4)])
	_say("forge", "There are two cold fireplaces here. Someone has swept up the ash of a smith and left it by the wall.\n---\nFlick: \"He keeps everything so tidy.\"")
	_pack("forge", "forge", [["c", Vector3(28, Y2 + 0.2, -82)], ["temper", Vector3(31.6, Y2 + 0.1, -87)]])


func _bellows(p: FootPlate, f: Furnace, sx: float) -> void:
	# a leather lung between the plate and the hearth, with a pipe out of the end of it
	var hold := Node3D.new()
	hold.position = p.position.lerp(f.position, 0.42) + Vector3(-sx * 1.35, 0, 0)
	hold.rotation.y = atan2(f.position.x - hold.position.x, f.position.z - hold.position.z)
	_root.add_child(hold)
	var lung := Node3D.new()
	hold.add_child(lung)
	var pts := PackedVector3Array()
	var rad: Array = []
	for k in 9:
		pts.append(Vector3(0, 0.42, -0.8 + k * 0.19))
		rad.append(Vector2(0.42, 0.40) * (1.0 - 0.055 * k) * (1.0 if k % 2 == 0 else 0.82))
	_part(lung, MeshKit.tube(pts, rad, 14, Vector3.RIGHT), paint("hide", Color(0.44, 0.24, 0.14), {"pale": 0.45}), Vector3.ZERO)
	_part(hold, MeshKit.tube(PackedVector3Array([Vector3(0, 0.42, 0.65), Vector3(0, 0.44, 1.2), Vector3(sx * 0.3, 0.52, 1.9)]), [0.16, 0.10, 0.09], 8), iron(), Vector3.ZERO)
	p.changed.connect(func(down: bool) -> void:
		create_tween().tween_property(lung, "scale:y", 0.45 if down else 1.0, 0.3))


func _anvil(at: Vector3, yaw: float) -> void:
	var b := StaticBody3D.new()
	b.position = at
	b.rotation.y = yaw
	_root.add_child(b)
	_part(b, MeshKit.column([[0.0, 0.44, 0.44], [0.5, 0.36, 0.36]], 10), oak(), Vector3.ZERO)
	_part(b, MeshKit.round_box(Vector3(0.36, 0.20, 0.62), 0.05, 0.03), iron(), Vector3(0, 0.60, 0))
	_part(b, MeshKit.round_box(Vector3(0.42, 0.20, 0.86), 0.05, 0.03), iron(), Vector3(0, 0.80, 0))
	_part(b, MeshKit.column([[0.0, 0.17, 0.10], [0.45, 0.02, 0.02]], 9), iron(), Vector3(0, 0.82, 0.40)).rotation.x = PI * 0.5
	WorldProps.collider(b, Vector3(0.7, 0.9, 1.0), Vector3(0, 0.45, 0))


var _was_lit: Array[bool] = [false, false]


func _forge_heat() -> void:
	var on: bool = fires[0].lit and fires[1].lit
	# a hearth that dies when its bellows stops says so, the first time
	for i in 2:
		if _live and _was_lit[i] and not fires[i].lit and not on and once("hearth_out"):
			tell("The fire goes out again. It only burns while someone stands on the bellows.\n---\nFlick: \"We need THREE people! I'm too light, so I don't count.\"")
		_was_lit[i] = fires[i].lit
	if on and forge_draft == null:
		var keep_: Node3D = _root
		enter("forge")
		forge_draft = Draft.new(Vector3(3.6, 8.2, 3.2), Vector3(0, 26, 0))
		forge_draft.position = Vector3(FLUE.x, Y2 + 4.1, FLUE.z)
		_root.add_child(forge_draft)
		_root = keep_
		Sfx.play("flare", -4.0, 0.6)
	elif not on and forge_draft != null:
		forge_draft.queue_free()
		forge_draft = null


func _ledge2() -> void:
	var r: Room = enter("ledge2")
	r.back = Vector3(36.0, Y2 + 0.3, -58)
	lip("ledge2", "w", -58.0, 4.6, 4.4)
	web2 = curtain("ledge2", "w", -58.0, 4.6, 6.0)
	var it := Interactable.new("Look down", 2.4, func() -> void: tell("You are closer now. The black spikes are burnt branches.\n---\nFlick: \"It looks like a crown.\"\n---\nThere is another ledge like this one on the other side of the dark, one floor down."))
	it.position = Vector3(15.8, Y2 + 1.0, -58)
	_root.add_child(it)
	_light(Vector3(31, Y2 + 5.4, -58), Color(0.8, 0.86, 1.0), 3.0, 18.0)
	ash_floor(r, 8, 409)
	comb(Vector3(24.6, Y2, -51.6), 8, 1.2, 433)
	comb(Vector3(38.6, Y2, -61.4), 11, 1.8, 434)
	comb(Vector3(27.0, Y2, -65.4), 4, 0.8, 435)
	_light(Vector3(18.5, Y2 + 2.4, -58), Color(0.7, 0.8, 1.0), 1.4, 8.0)
	still(Vector3(29, Y2 + 3, -58), Vector3(11, 3, 9), 80)
	dress_room("ledge2", 10, [Vector3(18.5, 0, -58)])
	pots([Vector3(40.8, Y2, -64.8), Vector3(39.8, Y2, -65.4)])
	_pack("ledge2", "ledge2", [["D", Vector3(30, Y2 + 0.1, -57)], ["c", Vector3(34, Y2 + 0.2, -52)]])


func _quiet() -> void:
	var r: Room = enter("quiet")
	var c := Vector3(31, Y2, -33.5)
	r.back = c + Vector3(0, 0.3, -8.4)
	var shard := Chest.new("hollow_shard2", "You find an EMBER SHARD on a piece of cloth.\n\nHe has folded the cloth just the way you do.")
	_at_wall(shard, r, 20.0, 0.75)
	_root.add_child(shard)
	shard.opened.connect(func() -> void: GameState.add_shard())
	carving(c + Vector3(-7.2, 0, 7.2), PI - 0.8, T_QUIET, "Read the wall")          # (at the wall it is about)
	var list: Array = []
	for k in 46:       # the lines of it, going up the wall
		var a: float = deg_to_rad(60.0 + (k % 9) * 14.0)
		var y: float = 1.8 + int(k / 9.0) * 0.42
		var t: Transform3D = wall_spot(r, a, 0.18, y)
		list.append([MeshKit.tube(PackedVector3Array([Vector3(-0.62, 0.02, 0), Vector3(-0.2, -0.02, 0.02), Vector3(0.25, 0.03, 0.02), Vector3(0.6, 0, 0)]), [0.02, 0.028, 0.024, 0.014], 5, Vector3.UP), t])
	_part(_root, bunch(list), soot_mat(), Vector3.ZERO)
	_light(c + Vector3(0, 4.8, 0), Color(0.8, 0.86, 1.0), 2.8, 16.0)
	inlay(c, 3.0, 0.14, "ash")
	inlay(c, 4.6, 0.14, "ash")
	inlay(c, 6.2, 0.14, "ash")
	ash_floor(r, 6, 410)
	dress_room("quiet", 7, [shard.position, c + Vector3(-7.6, 0, 7.6), c + Vector3(0, 0, 10.6)])
	spill([c + Vector3(-1, 0.1, 8.0), c + Vector3(0.2, 0.1, 8.4)], 5)
	_pack("quiet", "quiet", [["g", c + Vector3(-3.4, 0.1, 1.6)], ["g", c + Vector3(4.4, 0.1, -1)]])


func _restore_upper() -> void:
	if done("hall_fire"):
		for t in hang:
			_relight(t)
		_hall_warm()
	if done("cloak"):
		_set_door(cloak_door, true)
	if done("bars"):
		_set_door(bar_door, true)
	if done("font"):
		_open_font(true)
	if right("forge"):
		for f in fires:
			f.stoke(true)
		_forge_heat()
	if done("ledge2"):
		web2.part(true)
