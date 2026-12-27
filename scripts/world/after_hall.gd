class_name AfterHall
extends Node3D
## The Ring under the Roost: a round hollow among the roots, with the tree's own rings for a floor. A small door in the
## north side of the trunk leads down to it, once the game has been finished (AfterVillage). Eight medallions stand
## round the wall, in the order she won them; a hand on one of them, and she is back in that fight (Rematch). The bowl
## in the middle is all eight, one after another.

const R := 9.2
const HIGH := 6.4
const MIDDLE := Vector3(0, 0, -0.6)

const TOLD := "Flick: \"Look, it's all eight medallions! They're the same as yours.\"\n---\nThe wall is warm. When you put your hand near one of the medallions, you can hear the fight it came from, very quietly.\n---\nFlick: \"I think they remember! If you touch one, you could do that fight again. It wouldn't be real, so nobody gets hurt. Do you want to?\""
const BOARD := "THE RING\n\nTouch a medallion to fight that battle again. It is only a memory, so you cannot lose anything in it.\nTo stop early, open the pause menu.\n\nLight the bowl in the middle to fight all eight in a row."
const WON: Array[String] = [
	"Flick: \"You did it again! And I wasn't scared at all this time. Well, maybe a little.\"",
	"Flick: \"That was even better than the first time!\"",
	"Flick: \"You make it look so easy now.\"",
]
const FASTER := "Flick: \"That's your fastest one yet!\""
const LOST: Array[String] = [
	"Flick: \"It's okay, that one didn't count. Do you want to try again?\"",
	"Flick: \"We're back! Are you all right? You didn't lose anything, I checked.\"",
]
const ALL_WON := "Flick: \"All eight of them! In a ROW! Ember, I don't think anybody has ever done that before!\"\n---\nThe fire in the bowl turns gold. It does not go out again."
const ALL_LOST := "Flick: \"All eight in a row is really hard. But you got further than I would have!\""

var mood := "dungeon"          # (no sky, no clock, and a fight's music if there were one)
var banner_color := Color(0.72, 0.30, 0.10)
var spots := {}                # id -> Interactable
var bowl: Interactable
var _times := {}               # id -> Label3D
var _bark: ShaderMaterial
var _pale: ShaderMaterial
var _flames: Array[Node3D] = []
var _fire: OmniLight3D
var _t := 0.0
static var _said := 0


func _init() -> void:
	set_meta("music", "title")
	_bark = Mats.toon(Color(0.36, 0.21, 0.13), {"color2": Color(0.20, 0.11, 0.09), "gradient": 0.7, "outline": 0.02, "grain": 0.45, "grain_scale": 2.2, "shade_soft": 0.10})
	_pale = Mats.toon(Color(0.70, 0.50, 0.31), {"outline": 0.0, "grain": 0.30, "grain_scale": 5.0, "shade_soft": 0.12})
	_floor()
	_wall()
	_stands()
	_bowl()
	_way_out()


func spawn_for(_prev: String) -> Array:
	if Rematch.on():                 # out of a memory, in front of the one it was
		var id: String = "" if Rematch.now.fights > 1 or Rematch.now.beaten.is_empty() and Rematch.now.line.is_empty() else (str(Rematch.now.line[0]) if not Rematch.now.line.is_empty() else str(Rematch.now.beaten[-1]))
		if id != "":
			var a: float = _angle(Medal.ORDER.find(id))
			return [_at(a, R - 4.0, 0.1), a]
		return [MIDDLE + Vector3(0, 0.1, 2.6), PI]
	return [Vector3(0, 0.1, R - 1.7), PI]


func _ready() -> void:
	if not GameState.flag("mem_told"):
		GameState.flags["mem_told"] = true
		for page: String in TOLD.split("\n---\n"):
			GameState.show_message(page)


## Seen from the door (+Z), clockwise.
func _at(a: float, r: float, y: float = 0.0) -> Vector3:
	return Vector3(sin(a) * r, y, cos(a) * r)


## The first of them on the left as she comes in, the last on the right.
func _angle(i: int) -> float:
	return -(0.62 + (TAU - 1.24) * i / 7.0)


## How thick a root is along its way: from `a` at the foot to `b` at the tip.
static func thin(pts: PackedVector3Array, a: float, b: float) -> Array:
	var out: Array = []
	for i in pts.size():
		out.append(lerpf(a, b, float(i) / (pts.size() - 1)))
	return out


# ------------------------------------------------------------------ the place

func _floor() -> void:
	var b := WorldProps.body(self, Vector3.ZERO)
	WorldProps.part(b, MeshKit.column([[-0.4, R + 1.4, R + 1.4], [0.0, R + 1.4, R + 1.4]], 56), _pale)
	WorldProps.cyl(b, R + 1.4, 0.4, Vector3(0, -0.4, 0))
	# the rings of the tree, not quite round and not quite even: one for every year of it
	var line := Mats.toon(Color(0.47, 0.29, 0.17), {"outline": 0.0, "rim": 0.0})
	var dark := Mats.toon(Color(0.30, 0.16, 0.10), {"outline": 0.0, "rim": 0.0})
	var g := RandomNumberGenerator.new()
	g.seed = 41
	var r := 0.5
	var k := 0
	while r < R - 0.2:
		var pts := PackedVector3Array()
		var rad: Array = []
		var burnt: bool = k % 7 == 5       # some years there was a fire
		for j in 65:
			var a: float = TAU * j / 64.0
			pts.append(MIDDLE * (1.0 - r / R) + Vector3(sin(a), 0, cos(a)) * r * (1.0 + 0.022 * sin(a * 3.0 + 0.6) + 0.012 * sin(a * 7.0 + r)) + Vector3(0, 0.004, 0))
			rad.append(Vector2(0.075 if burnt else 0.028 + 0.012 * sin(a * 2.0 + k), 0.008))
		WorldProps.part(b, MeshKit.tube(pts, rad, 5, Vector3.UP, false, false), dark if burnt else line).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		r += g.randf_range(0.24, 0.46)
		k += 1


const WALL: Array = [[-0.2, R + 0.95], [1.6, R + 1.15], [3.6, R + 0.9], [HIGH, R * 0.72], [HIGH + 1.9, R * 0.36], [HIGH + 2.5, 0.05]]


## How far out the wall is at this height.
func _wall_r(y: float) -> float:
	for i in WALL.size() - 1:
		if y <= float(WALL[i + 1][0]):
			return lerpf(WALL[i][1], WALL[i + 1][1], clampf((y - float(WALL[i][0])) / (float(WALL[i + 1][0]) - float(WALL[i][0])), 0.0, 1.0))
	return 0.05


func _wall() -> void:
	var b := WorldProps.body(self, Vector3.ZERO)
	var earth := Mats.toon(Color(0.40, 0.25, 0.17), {"color2": Color(0.26, 0.15, 0.12), "gradient": 1.0, "outline": 0.0, "rim": 0.0, "grain": 0.5, "grain_scale": 1.6, "double_sided": true, "emission": Color(0.055, 0.026, 0.014)})
	WorldProps.part(b, VillageBuild.shell(WALL, 48), earth).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var n := 24
	for k in n:
		var a: float = TAU * k / n
		WorldProps.collider(b, Vector3(2.0 * (R + 0.6) * tan(PI / n) + 0.2, 9.0, 1.0), _at(a, R + 0.75, 4.0), Vector3(0, a, 0))
	# roots: great ones between the medallions, up the wall and together over the bowl; small ones anywhere
	var g := RandomNumberGenerator.new()
	g.seed = 12
	var great: Array = []
	for i in 9:
		var a: float = _angle(0) + 0.44 - (TAU - 1.24) / 7.0 * i if i > 0 else 0.30
		if i == 8:
			a = -0.30
		var w: float = g.randf_range(-0.12, 0.12)
		var pts := MeshKit.bezier(_at(a, R - 0.35, -0.5), _at(a + w, R + 0.35, 2.6), _at(a - w * 2.0, R * 0.80, 6.2), _at(a + 0.5, 0.9, HIGH + 1.9), 16)
		var rad: Array = []
		for j in pts.size():
			var u: float = float(j) / (pts.size() - 1)
			rad.append(lerpf(0.62, 0.20, u) * (1.35 if j == 0 else 1.0) * (1.0 + 0.10 * sin(j * 2.3 + i)))
		WorldProps.part(b, MeshKit.tube(pts, rad, 10), _bark)
		great.append([pts, rad])
		WorldProps.collider(b, Vector3(1.0, 3.0, 0.9), _at(a, R - 0.1, 1.5), Vector3(0, a, 0))
		# its foot, feeling its way out over the floor
		for sx: float in [-1.0, 1.0]:
			var out := MeshKit.bezier(_at(a, R - 0.3, 0.55), _at(a + sx * 0.05, R - 0.9, 0.35), _at(a + sx * 0.11, R - 1.3, 0.08), _at(a + sx * 0.17, R - 1.8 - g.randf() * 0.5, -0.12), 8)
			WorldProps.part(b, MeshKit.tube(out, thin(out, 0.32, 0.03), 7), _bark)
	# the wall itself is roots, close together, old ones and young ones
	var strand: Array[ShaderMaterial] = []
	for c: Color in [Color(0.44, 0.27, 0.17), Color(0.36, 0.21, 0.14), Color(0.50, 0.33, 0.21)]:
		strand.append(Mats.toon(c, {"color2": c.darkened(0.4), "gradient": 0.5, "outline": 0.0, "rim": 0.12, "grain": 0.45, "grain_scale": 2.6, "emission": c * 0.07}))
	for k in 62:
		var a4: float = TAU * k / 62.0 + g.randf_range(-0.03, 0.03)
		if absf(wrapf(a4, -PI, PI)) < 0.11:
			continue
		var pts3 := PackedVector3Array()
		var rad3: Array = []
		var lean: float = g.randf_range(-0.16, 0.16)
		var ph: float = g.randf() * TAU
		var fat: float = g.randf_range(0.20, 0.38)
		for j in 13:
			var y2: float = -0.3 + (HIGH + 1.9) * j / 12.0
			pts3.append(_at(a4 + lean * y2 / HIGH + 0.05 * sin(y2 * 1.1 + ph), _wall_r(y2) - fat * 0.25, y2))
			rad3.append(fat * lerpf(1.15, 0.45, j / 12.0) * (1.0 + 0.12 * sin(y2 * 2.7 + ph)))
		WorldProps.part(b, MeshKit.tube(pts3, rad3, 7), strand[k % 3]).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# and the thin ones that hang from it
	for k in 26:
		var a2: float = g.randf() * TAU
		var p0: Vector3 = _at(a2, 0.0, 0.0)
		var y0: float = g.randf_range(5.6, 7.9)
		var ln: float = g.randf_range(0.7, 2.2)
		p0 = _at(a2, _wall_r(y0) - 0.1, y0)
		var pts2 := MeshKit.bezier(p0, p0 - Vector3(0, ln * 0.4, 0), p0 + _at(a2 + 1.4, 0.16, -ln * 0.7), p0 + _at(a2 + 2.4, 0.12, -ln), 7)
		WorldProps.part(b, MeshKit.tube(pts2, thin(pts2, 0.07, 0.006), 5), _bark).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# shelf fungus with a light of its own, the same as grows up the trunk
	var glow := Mats.toon(Color(1.0, 0.72, 0.34), {"emission": Color(0.9, 0.42, 0.10), "outline": 0.01})
	for e: Array in great:
		var gp: PackedVector3Array = e[0]
		var gr: Array = e[1]
		var turn: float = g.randf_range(-0.7, 0.7)
		for k in 4:
			var q: int = 2 + k if k < 3 else 6
			var into: Vector3 = Vector3(-gp[q].x, 0, -gp[q].z).normalized().rotated(Vector3.UP, turn + (0.55 if k % 2 == 0 else -0.55))
			var s: float = g.randf_range(0.20, 0.36)
			WorldProps.part(b, MeshKit.column([[-0.75, 0.10, 0.10], [-0.42, 0.42, 0.42], [-0.14, 0.92, 0.92], [0.0, 1.0, 1.0], [0.08, 0.7, 0.7]], 12), glow, gp[q] + into * (float(gr[q]) * 0.92 + s * 0.35), Vector3(s, s * 0.8, s)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for k in 3:
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.70, 0.42)
		l.light_energy = 1.7
		l.omni_range = 11.0
		l.position = _at(TAU * k / 3.0 + 0.5, R * 0.50, 4.2)
		add_child(l)
	var motes: CPUParticles3D = FoeKit.motes(Color(1.0, 0.74, 0.36, 0.7), 34, 0.25, 0.045, 6.0)
	motes.gravity = Vector3(0, 0.05, 0)
	motes.emission_sphere_radius = 6.5
	motes.position.y = 2.6
	motes.ready.connect(func() -> void: motes.emitting = true)
	add_child(motes)


# ------------------------------------------------------------------ the eight, and the bowl

func _stands() -> void:
	var gold := WorldProps.mat("gold")
	for i in Medal.ORDER.size():
		var id: String = Medal.ORDER[i]
		var a: float = _angle(i)
		var b := WorldProps.body(self, _at(a, R - 1.75), a + PI)
		b.name = "Stand_" + id
		b.set_meta("no_grab", true)
		# a knee of root that has grown up out of the floor to hold it
		WorldProps.part(b, MeshKit.column([[-0.1, 0.78, 0.70], [0.10, 0.62, 0.56], [0.42, 0.36, 0.33], [0.74, 0.34, 0.31], [0.92, 0.50, 0.46], [1.0, 0.52, 0.48]], 11), _bark)
		for k in 5:
			var q: float = TAU * k / 5.0 + 0.3 * i
			var d := Vector3(sin(q), 0, cos(q))
			WorldProps.part(b, MeshKit.tube(PackedVector3Array([d * 0.30 + Vector3(0, 0.55, 0), d * 0.52 + Vector3(0, 0.22, 0), d * 0.86 + Vector3(0, 0.02, 0), d * 1.1 - Vector3(0, 0.1, 0)]), [0.16, 0.14, 0.10, 0.03], 7), _bark)
		WorldProps.part(b, MeshKit.ring(0.50, 0.46, Vector2(0.035, 0.03), 28), gold, Vector3(0, 0.99, 0))
		WorldProps.cyl(b, 0.52, 1.0)
		var m := Medal.new(id)
		m.name = "Medal"
		m.position = Vector3(0, 1.66, 0)
		m.scale = Vector3.ONE * 0.98
		m.turning = 0.45 if i % 2 == 0 else -0.45
		b.add_child(m)
		var col: Color = (Medal.METAL[id][0] as Color).lerp(Color(1.0, 0.8, 0.5), 0.4)
		var l := OmniLight3D.new()
		l.light_color = col
		l.light_energy = 1.5
		l.omni_range = 3.6
		l.position = Vector3(0, 2.4, 0.9)
		b.add_child(l)
		var lab := Label3D.new()
		lab.text = ""
		lab.font_size = 64
		lab.pixel_size = 0.0030
		lab.outline_size = 14
		lab.modulate = Color(1.0, 0.90, 0.66)
		lab.outline_modulate = Color(0.16, 0.07, 0.04)
		lab.position = Vector3(0, 0.62, 0.42)
		b.add_child(lab)
		_times[id] = lab
		var it := Interactable.new("Remember %s" % str(Rematch.WHO[id]).replace("The ", "the "), 2.2, func() -> void: _touch([id]))
		it.position = Vector3(0, 1.0, 0.8)
		b.add_child(it)
		spots[id] = it
	_write_times()


func _write_times() -> void:
	for id: String in _times:
		var s: float = Rematch.best(id)
		(_times[id] as Label3D).text = Rematch.told(s) if s > 0.0 else ""


func _bowl() -> void:
	var stone := WorldProps.mat("old_stone")
	var b := WorldProps.body(self, MIDDLE)
	b.name = "Bowl"
	b.set_meta("no_grab", true)
	WorldProps.part(b, MeshKit.column([[0.0, 0.92, 0.92], [0.12, 0.88, 0.88], [0.18, 0.46, 0.46], [0.44, 0.36, 0.36], [0.58, 0.62, 0.62], [0.80, 1.02, 1.02], [0.90, 1.06, 1.06], [0.91, 0.94, 0.94]], 26), stone)
	WorldProps.part(b, MeshKit.ring(1.06, 1.06, Vector2(0.045, 0.05), 40), WorldProps.mat("gold"), Vector3(0, 0.86, 0))
	WorldProps.cyl(b, 1.0, 0.9)
	WorldProps.part(b, MeshKit.blob(4, 0.22, 2.0, 0.5), Mats.toon(Color(0.16, 0.11, 0.11), {"outline": 0.0, "grain": 0.6, "grain_scale": 9.0}), Vector3(0, 0.80, 0), Vector3(0.86, 0.16, 0.86))
	var gold: bool = Rematch.best("all") > 0.0
	var mat: ShaderMaterial = Mats.flame(Color(1.0, 0.62, 0.05) if gold else Color(1.0, 0.25, 0.03), Color(1.0, 0.97, 0.62) if gold else Color(1.0, 0.80, 0.28), 2.4, 0.0)
	for k in 7 if gold else 3:
		var a: float = k * 2.4
		var hold := Node3D.new()
		hold.position = Vector3(cos(a) * 0.32 * minf(1.0, k), 0.84, sin(a) * 0.32 * minf(1.0, k))
		b.add_child(hold)
		var hi: float = (1.35 if gold else 0.85) * (1.0 if k == 0 else 0.62)
		var tongue := MeshKit.bezier(Vector3.ZERO, Vector3(0.16, 0.35, 0) * hi, Vector3(-0.12, 0.7, 0.06) * hi, Vector3(0.03, 1.15, 0) * hi, 8)
		var f := WorldProps.part(hold, MeshKit.tube(tongue, MeshKit.taper(tongue.size(), Vector2(0.20, 0.20) * hi, Vector2(0.27, 0.27) * hi, 0.25), 9), mat)
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_flames.append(hold)
	_fire = OmniLight3D.new()
	_fire.light_color = Color(1.0, 0.80, 0.42) if gold else Color(1.0, 0.56, 0.26)
	_fire.light_energy = 3.2 if gold else 2.0
	_fire.omni_range = 11.0 if gold else 8.0
	_fire.position = Vector3(0, 2.0, 0)
	b.add_child(_fire)
	bowl = Interactable.new("Light the bowl: all eight in a row", 2.4, func() -> void: _touch(Medal.ORDER))
	bowl.position = Vector3(0, 1.0, 0.9)
	b.add_child(bowl)


func _way_out() -> void:
	# the stair she came down by, going up between two roots
	var b := WorldProps.body(self, Vector3(0, 0, R + 0.1))
	for k in 5:
		WorldProps.part(b, MeshKit.round_box(Vector3(1.9 - k * 0.06, 0.30, 0.62), 0.07, 0.03, k + 2), _pale, Vector3(0, 0.02 + k * 0.24, -0.62 + k * 0.32))
	WorldProps.collider(b, Vector3(1.9, 1.4, 1.6), Vector3(0, 0.62, 0.55))
	WorldProps.part(b, WorldProps.ball(), Mats.toon(Color(0.9, 0.80, 0.55), {"emission": Color(1.5, 1.15, 0.6), "outline": 0.0, "rim": 0.0}), Vector3(0, 2.05, 0.78), Vector3(0.92, 1.25, 0.08)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for sx: float in [-1.0, 1.0]:
		var arch := MeshKit.bezier(Vector3(sx * 1.25, -0.3, -0.2), Vector3(sx * 1.35, 1.6, 0.0), Vector3(sx * 0.95, 3.1, 0.25), Vector3(-sx * 0.15, 3.45, 0.4), 12)
		WorldProps.part(b, MeshKit.tube(arch, thin(arch, 0.34, 0.16), 9), _bark)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.92, 0.72)
	l.light_energy = 1.6
	l.omni_range = 5.0
	l.position = Vector3(0, 2.2, 0.0)
	b.add_child(l)
	var up := Interactable.new("Go back up", 2.0, func() -> void: get_tree().call_group("main", "goto", "village"))
	up.position = Vector3(0, 1.0, -0.8)
	b.add_child(up)
	# a board by the door, in Pip's hand by the look of it
	var post := WorldProps.body(self, _at(0.40, R - 1.7), 0.40 + PI)
	WorldProps.part(post, MeshKit.column([[-0.1, 0.07, 0.07], [1.1, 0.055, 0.055]], 7), WorldProps.mat("wood"))
	WorldProps.box(post, Vector3(0.95, 0.62, 0.07), Vector3(0, 1.12, 0.05), WorldProps.mat("pale_wood"), Vector3(-0.12, 0, 0.03))
	for k in 4:
		WorldProps.box(post, Vector3(0.66 - (k % 2) * 0.16, 0.035, 0.012), Vector3(-0.03, 1.31 - k * 0.12, 0.10 - k * 0.0), WorldProps.mat("dark_wood"), Vector3(-0.12, 0, 0.03), false, 0.0)
	WorldProps.plaque(post, Vector3(0, 1.0, 0.5), "Read the board", BOARD)


func _touch(ids: Array) -> void:
	for id: String in spots:
		(spots[id] as Interactable).enabled = false
	bowl.enabled = false
	Sfx.play("item", -10.0, 0.7)
	Sfx.play("flame", -10.0, 0.7)
	Rematch.begin(get_tree().get_first_node_in_group("main"), ids)


## She is back. `r` knows how it went.
func welcome(r: Rematch) -> void:
	_write_times()
	_said += 1
	match r.result:
		"won":
			Sfx.play("chirp", -8.0, 1.0)
			if r.fights > 1:
				for page: String in ALL_WON.split("\n---\n"):
					GameState.show_message(page)
				GameState.toast("All eight   %s     Best   %s" % [Rematch.told(r.total), Rematch.told(Rematch.best("all"))])
			else:
				var id: String = r.beaten[0]
				GameState.show_message(FASTER if r.again and id in r._better else WON[_said % WON.size()])
				GameState.toast("%s   %s     Best   %s" % [Rematch.WHO[id], Rematch.told(r.total), Rematch.told(Rematch.best(id))])
		"lost":
			GameState.show_message(LOST[_said % LOST.size()] if r.fights == 1 else ALL_LOST)


func _process(delta: float) -> void:
	_t += delta
	for k in _flames.size():
		_flames[k].scale = Vector3(1.0 + 0.08 * sin(_t * 7.0 + k), 1.0 + 0.14 * sin(_t * 9.0 + k * 1.9), 1.0 + 0.08 * sin(_t * 6.0 + k * 2.2))
		_flames[k].rotation.y += delta * 0.5
	_fire.light_energy = (3.2 if _flames.size() > 3 else 2.0) + 0.25 * sin(_t * 8.0) + 0.12 * sin(_t * 19.0)
