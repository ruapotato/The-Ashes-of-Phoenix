class_name CanyonMouth
extends Node3D
## The way into the Rising Canyon, in the cleft at the north-east of Sunreach Field.
##
## The wind comes out of it harder than she can run, but it comes in breaths. Three old windbreaks stand across the way,
## all of them down: she can put one up with rekindle and hide behind it, look at the next, wait for the lull, and go -
## letting the one behind her fall. An egg set down behind the wall she is holding is a place to come back to when it
## throws her out. At the top is the wind-people's vane: turned, it sends the wind up over the cleft instead, for good.
##
## One line puts it in the field, after the merging (it moves):     f.add_child(CanyonMouth.new(f))
## Field.spawn_for("canyon") should return CanyonMouth.way_out(self), and the field's own push (WorldField._physics_process,
## and _wind_fx in _canyon) must go.
## GameState.flags: cn_mouth (the vane is turned), cn_mouth_told.

const K := preload("res://scripts/world/canyon_kit.gd")
const FLAG := "cn_mouth"
const X := 254.5
const SOUTH := -377.0                       # where the wind lets go of her
const NORTH := -398.4                       # above this it goes over her head
const DOOR := Vector2(254.0, -404.2)
const WALLS: Array = [Vector2(255.0, -380.0), Vector2(255.8, -388.0), Vector2(253.2, -395.4)]
const SHOVE := 14.0

var f: Node3D
var wind: CanyonGust
var walls: Array[Broken] = []
var vane: Node3D
var plum: Villager
var _socks: Array = []
var _told := 0.0
var _thrown := 0
var _going := false
var _inter: Interactable


## Where she stands when she comes back out of the canyon: [place, facing].
static func way_out(field: Node3D) -> Array:
	return [Vector3(254.0, float(field.call("height_at", 254.0, -400.2)) + 0.3, -400.2), 0.0]


func _init(field: Node3D) -> void:
	f = field
	name = "CanyonMouth"
	_rocks()
	_wind()
	for i in WALLS.size():
		_windbreak(i)
	_vane()
	_person()
	if GameState.flag(FLAG):
		_calm(true)


func height_at(x: float, z: float) -> float:
	return f.height_at(x, z)


func _on(x: float, z: float) -> Vector3:
	return Vector3(x, f.height_at(x, z), z)


# ---------------------------------------------------------------- what stands there

func _rocks() -> void:
	# the first of the canyon's own stone, and an arch worn through it at the top
	for e: Array in [[243.6, -379.0, 6.0, 1.7], [266.6, -380.0, 7.0, 1.9]]:
		# (sunk to the lowest ground anywhere round its foot: these slopes are steep)
		var foot: Vector3 = _on(e[0], e[1])
		var up: float = foot.y
		for a0 in 10:
			foot.y = minf(foot.y, f.height_at(float(e[0]) + cos(a0 * TAU / 10.0) * float(e[3]) * 1.9, float(e[1]) + sin(a0 * TAU / 10.0) * float(e[3]) * 1.9))
		foot.y -= 1.2
		K.stack(self, foot, float(e[2]) * 0.8 + up - foot.y, float(e[3]), [[0.0, 1.45], [0.15, 1.25], [0.32, 1.0], [0.45, 1.15], [0.6, 0.85], [0.8, 0.95], [0.9, 0.8], [1.0, 0.5]], "rock", 0.45)
	var d: Vector3 = _on(DOOR.x, DOOR.y)
	var b := WorldProps.body(self, d)
	var pts := PackedVector3Array()
	var radii: Array = []
	for k in 21:
		var a: float = PI * k / 20.0
		pts.append(Vector3(-cos(a) * 4.6, sin(a) * 8.2 - 2.4, 0.35 * sin(a * 3.0)))
		radii.append(Vector2(1.9 + 0.4 * cos(a * 2.0), 1.75 + 0.15 * sin(k * 1.9)))
	K.stand(b, K.weathered(MeshKit.tube(pts, radii, 16, Vector3(0, 0, 1)), 0.22, d), K.mat("rock"))
	K.stand(b, K.weathered(MeshKit.round_box(Vector3(8.4, 11.0, 1.2), 0.3, 0.1, 8), 0.2, d), K.mat("dark"), Vector3(0, 0.6, -2.6))
	# on the other side of it: evening, or what looks like it
	var glow := OmniLight3D.new()
	glow.light_color = Color(1.0, 0.62, 0.34)
	glow.light_energy = 1.4
	glow.omni_range = 6.0
	glow.position = d + Vector3(0, 1.8, -1.4)
	glow.distance_fade_enabled = true
	glow.distance_fade_begin = 70.0
	add_child(glow)
	var cloth := CanyonKit.Cloth.new()
	K.flags(b, cloth, Vector3(-3.6, 5.4, 1.95), Vector3(3.6, 5.6, 1.95), 0.9, 0.36, 0.7)
	K.hang(b, cloth, "cloth", 140.0)
	for q: Array in [[249.8, -384.5, 0.7], [260.6, -386.0, 0.9], [250.2, -376.6, 0.5], [264.0, -377.4, 0.8], [260.0, -389.6, 0.5], [249.0, -390.6, 0.5]]:
		K.boulder(self, _on(q[0], q[1]), q[2])
	for s: Array in [[247.6, -376.0, 0], [262.0, -379.6, 1]]:
		_socks.append(K.streamer(self, _on(s[0], s[1]), 3.6, K.DYES[s[2]], Vector3(0.1, 0.05, 1.0), 2.8))


func _wind() -> void:
	# (the ground hangs well below a straight line between the two: the box has to reach down to it)
	var a: Vector3 = _on(X, SOUTH) + Vector3(0, 1.4, 0)
	var c: Vector3 = _on(X, NORTH) + Vector3(0, 1.4, 0)
	var d: Vector3 = c - a
	wind = CanyonGust.new(Vector3(27.0, 13.0, d.length()), Vector3(0, 0, 15.0), Color(1.0, 0.94, 0.84))
	wind.transform = Transform3D(Basis.looking_at(d.normalized(), Vector3.UP), (a + c) * 0.5)
	wind.shoves = SHOVE
	wind.pulse = Vector2(3.4, 3.2)
	wind.lee.append(sheltered)
	add_child(wind)


## Behind a wall that is standing, or behind the first big stone, where everybody has always got stuck.
func sheltered(p: Vector3) -> bool:
	for i in walls.size():
		if walls[i].on:
			var q: Vector3 = walls[i].position
			if absf(p.x - q.x) < 2.0 and p.z > q.z - 0.4 and p.z < q.z + 3.2:
				return true
	return false


## A crescent of dry stone, its back to the wind. What is left of it is its lowest course.
func _windbreak(i: int) -> void:
	var at: Vector2 = WALLS[i]
	var p: Vector3 = _on(at.x, at.y)
	var b := Broken.new("cn_break%d" % i)
	b.position = p
	b.centre = Vector3(0, 1.0, 0.2)
	b.reach = 10.5
	for row in 5:
		var count: int = 7 - (row % 2)
		for k in count:
			var a: float = (k - (count - 1) * 0.5) * 0.235
			var x: float = sin(a) * 2.55
			var z: float = (1.0 - cos(a)) * 2.55
			var low: float = f.height_at(p.x + x, p.z + z) - p.y
			var size := Vector3(0.66 - 0.05 * absf(sin(k * 3.0 + row)), 0.46, 0.60 - row * 0.05)
			var m: Mesh = WorldProps.mesh("cn_drystone%d" % ((k * 3 + row * 5) % 6), func() -> Mesh: return K.weathered(MeshKit.round_box(size, 0.09, 0.07, 80 + (k * 3 + row * 5) % 6), 0.05, Vector3(k, row, 0), 3.0))
			WorldProps.part(b.whole, m, K.mat("loose"), Vector3(x, low + 0.10 + row * 0.41, z), Vector3.ONE, Vector3(0.03 * sin(k * 2.0), a + 0.05 * sin(row * 3.0 + k), 0.03 * sin(k + row * 2.0)))
			if row == 0:
				WorldProps.part(b.ruin, m, K.mat("loose"), Vector3(x, low + 0.02, z), Vector3.ONE, Vector3(0.05 * sin(k * 2.0), a + 0.1 * sin(k * 5.0), 0.06 * sin(k * 3.0)))
			elif (k + row) % 3 == 0:
				var o := Vector3(x * 1.1 + sin(k * 4.0 + row) * 0.6, 0, 0.9 + 0.45 * row + 0.3 * sin(k * 2.7))
				o.y = f.height_at(p.x + o.x, p.z + o.z) - p.y + 0.13
				WorldProps.part(b.ruin, m, K.mat("loose"), o, Vector3.ONE * 0.95, Vector3(0.2 * sin(k * 2.0), k * 1.3 + row, 0.25 * cos(k * 3.0)))
	for k2 in 5:
		var a2: float = (k2 - 2) * 0.30
		var low2: float = f.height_at(p.x + sin(a2) * 2.55, p.z + (1.0 - cos(a2)) * 2.55) - p.y
		WorldProps.collider(b.whole, Vector3(0.80, 2.5, 0.55), Vector3(sin(a2) * 2.55, low2 + 0.75, (1.0 - cos(a2)) * 2.55), Vector3(0, a2, 0))
	# (what is left of it is ankle-high, and does not stop anybody)
	add_child(b)
	walls.append(b)
	# (the one she is hiding behind is never the one she means: it falls by itself when she mends the next)
	b.mended.connect(func(on: bool) -> void: b.enabled = not on)
	if i == 0:
		WorldProps.plaque(self, p + Vector3(1.2, 0.9, 3.4), "Look at the fallen stones", func() -> String:
			var t := "A low crescent of stones, and a great many more lying about below it. There was a wall here, as high as your chin, with its back to the wind. There is another one like it further up, and another after that.\n\nCut in the biggest stone: STOP. BREATHE WHEN IT BREATHES. GO."
			if GameState.has_item("rekindle"):
				return t + "\n---\nFlick: \"You could put that back up. Only one at a time, though, so: hide, look at the NEXT one, wait for the wind to stop for breath, mend, RUN.\"\n---\n({rekindle}, looking at the stones. And {egg}, set down behind a wall that is standing, is somewhere to come back to.)"
			return t + "\n---\nFlick: \"It'd be a very nice wall. If it was a wall.\"", 2.2)


## The wind-people's vane, at the top, out of the blow.
func _vane() -> void:
	var p: Vector3 = _on(256.6, -401.4)
	var b := WorldProps.body(self, p)
	K.stand(b, K.weathered(MeshKit.column([[-1.4, 0.75, 0.75], [0.0, 0.62, 0.62], [0.5, 0.48, 0.48], [0.95, 0.42, 0.42], [1.02, 0.50, 0.50], [1.12, 0.46, 0.46]], 16), 0.05, p, 2.0), K.mat("carved"))
	for k in 3:
		WorldProps.part(b, MeshKit.ring(0.475 - k * 0.012, 0.475 - k * 0.012, Vector2(0.03, 0.03), 18, 5), K.mat(["blue", "red", "blue"][k]), Vector3(0, 0.42 + k * 0.13, 0))
	vane = Node3D.new()
	vane.position = p + Vector3(0, 1.1, 0)
	add_child(vane)
	WorldProps.part(vane, MeshKit.tube(PackedVector3Array([Vector3.ZERO, Vector3(0, 1.0, 0), Vector3(0, 2.2, 0)]), [0.10, 0.08, 0.05], 8), K.mat("bronze"))
	var blade := PackedVector3Array()
	var wide: Array = []
	for q in 9:
		var t: float = q / 8.0
		blade.append(Vector3(0, 1.55 + 0.25 * sin(t * PI), lerpf(-1.1, 1.5, t)))
		wide.append(Vector2(0.03, lerpf(0.10, 0.62, pow(t, 0.7)) * (1.0 if q < 8 else 0.5)))
	WorldProps.part(vane, MeshKit.tube(blade, wide, 8), K.mat("bronze"))
	for q2 in 4:
		WorldProps.part(vane, MeshKit.tube(PackedVector3Array([Vector3(0.0, 1.66, 0.1 + q2 * 0.36), Vector3(0.0, 2.05 + q2 * 0.06, 0.34 + q2 * 0.36)]), [Vector2(0.055, 0.03), Vector2(0.045, 0.015)], 5), K.mat("blue"))
	WorldProps.bake(vane)
	_inter = Interactable.new("Turn the vane", 2.2, turn)
	_inter.position = p + Vector3(0, 1.1, 0.5)
	add_child(_inter)


func turn() -> void:
	if GameState.flag(FLAG):
		return
	GameState.flags[FLAG] = true
	_calm(false)
	Sfx.play("stone", -5.0, 0.9)
	for t: String in ["It has not been turned in a long time, and says so. Then it goes round all at once, and the wind that was coming down the cleft lifts its feet, goes over your head, and does not come back.", "Down at the bottom somebody shouts, \"HELLO?\"", "Flick: \"That's IT? There was a HANDLE?\""]:
		GameState.show_message(t)
	GameState.save_game()


func _calm(at_once: bool) -> void:
	_inter.enabled = false
	wind.on = false
	if at_once:
		vane.rotation.y = 1.9
		wind.strength = 0.0
	else:
		create_tween().tween_property(vane, "rotation:y", 1.9, 1.1).set_trans(Tween.TRANS_BACK)


func _person() -> void:
	plum = Villager.new({"robe": Color(0.36, 0.40, 0.50), "hair": Color(0.45, 0.36, 0.24), "hat": "straw", "staff": false, "scale": 1.02}, [
		Villager.by_story([
			["flag:cn_mouth", "Surveyor Plum: \"You turned it OFF? There was a thing you could TURN?\"\n\nHe looks at his notebook. It is a thick notebook.\n\nSurveyor Plum: \"I'm going to put that I suspected.\""],
			["rekindle", "Surveyor Plum: \"I'm the third surveyor. The other two went home. It breathes, you know: out, two, three, and then there's a bit where it doesn't. I can get as far as those stones in the bit. Then there's nothing to get behind.\n\nThere used to be. You can see where the walls were. If somebody could just stand them up again.\""],
			["", "Surveyor Plum: \"I'm the third surveyor. The other two went home. Eleven times, I've been blown out of there. Twelve if you count the hat.\n\nThere were walls once, to hide behind. You can see the stones. You'd have to be able to un-fall them.\""]]),
		Villager.by_story([
			["flag:cn_mouth", "Surveyor Plum: \"After you. No, really. After you. I've got attached to this rock.\""],
			["", "Surveyor Plum: \"What I'd do is leave something of mine behind the wall, so I'd have a reason to go back up. That's as far as I've got with that idea.\""]])])
	plum.position = _on(247.4, -362.4)
	plum.rotation.y = 0.7
	add_child(plum)
	# his table: a board on a stone, instruments, and a hat with a string on it
	var t: Vector3 = _on(243.6, -357.6)
	var b := WorldProps.body(self, t, 0.6)
	for sx: float in [-0.55, 0.55]:
		WorldProps.part(b, MeshKit.tube(PackedVector3Array([Vector3(sx * 1.25, -0.25, 0.32), Vector3(sx, 0.78, 0)]), [0.045, 0.04], 6), WorldProps.mat("dark_wood"))
		WorldProps.part(b, MeshKit.tube(PackedVector3Array([Vector3(sx * 1.25, -0.25, -0.32), Vector3(sx, 0.78, 0)]), [0.045, 0.04], 6), WorldProps.mat("dark_wood"))
	WorldProps.box(b, Vector3(1.5, 0.07, 0.75), Vector3(0, 0.81, 0), WorldProps.mat("pale_wood"), Vector3.ZERO, false, 0.02)
	WorldProps.collider(b, Vector3(1.5, 0.95, 0.75), Vector3(0, 0.4, 0))
	WorldProps.part(b, MeshKit.round_box(Vector3(0.62, 0.02, 0.44), 0.01), K.mat("white"), Vector3(-0.2, 0.86, 0.02), Vector3.ONE, Vector3(0, 0.15, 0))
	WorldProps.part(b, WorldProps.mesh("cn_glass", func() -> Mesh: return MeshKit.tube(PackedVector3Array([Vector3(-0.22, 0, 0), Vector3(-0.02, 0, 0), Vector3(-0.01, 0, 0), Vector3(0.2, 0, 0)]), [0.055, 0.05, 0.04, 0.035], 10)), K.mat("bronze"), Vector3(0.45, 0.90, 0.05), Vector3.ONE, Vector3(0, 0.7, 0))
	for k in 2:
		WorldProps.part(b, MeshKit.round_box(Vector3(0.30, 0.07, 0.22), 0.015), WorldProps.cloth([Color(0.50, 0.22, 0.16), Color(0.24, 0.34, 0.36)][k]), Vector3(0.12, 0.88 + k * 0.07, -0.20), Vector3.ONE, Vector3(0, 0.3 - k * 0.5, 0))


# ---------------------------------------------------------------- the wind, and the way through

func _physics_process(delta: float) -> void:
	for s: Array in _socks:
		(s[1] as ShaderMaterial).set_shader_parameter("blow", maxf(0.25, wind.strength))
	var ember := get_tree().get_first_node_in_group("player") as EmberPlayer
	if ember == null or ember.frozen:
		return
	_told = maxf(0.0, _told - delta)
	var p: Vector3 = ember.global_position
	if not _going and Vector2(p.x - DOOR.x, p.z - DOOR.y).length() < 2.2 and p.y < f.height_at(DOOR.x, DOOR.y) + 5.0:
		_going = true
		GameState.flags[FLAG] = true          # whoever has got this far once need not do it twice
		get_tree().call_group("main", "goto", "canyon")
		return
	if GameState.message_text != "" or not wind.blowing() or not wind.contains(p + Vector3(0, 0.8, 0)):
		return
	if p.z > SOUTH - 3.5 and _told <= 0.0:
		_thrown += 1
		_told = 40.0
		Sfx.play("wisp", -8.0, 0.6)
		if GameState.has_item("rekindle"):
			if not GameState.flag("cn_mouth_told"):
				GameState.flags["cn_mouth_told"] = true
				GameState.show_message("The wind picks Ember up by the coat and puts her down again where she started. Then, for about as long as it takes to say so, it stops for breath.")
				GameState.show_message("Flick: \"It comes and goes! We could go when it GOES. If there was anything to hide behind when it comes. ...What are all those stones?\"")
		elif _thrown < 3:
			GameState.show_message("The wind out of the canyon picks Ember up by the coat and sets her down where she started.")
			GameState.show_message("Flick: \"It's going UP in there. All of it. There were walls here, to get behind. There aren't now. We'd need to be able to un-break things.\"")
