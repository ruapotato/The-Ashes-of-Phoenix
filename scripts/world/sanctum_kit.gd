class_name SanctumKit
extends Dungeon
## What the Sanctum's rooms are made of and run on: floors, slopes, pits, vaults, tablets; round and many-sided
## walls; the list of its fights, of what is said where, and of where she rises. The rooms themselves are in
## sanctum_steps.gd (the east wing), sanctum_returns.gd (the west wing) and sanctum.gd (all the rest).

var _foes: Array = []           # whoever is alive in the sealed room she is fighting in
var _fights: Array = []         # sealed rooms: {id, rect, seal, spawn, win, state, foes}
var _triggers: Array = []       # [Rect2, Callable, fired, (lowest y, highest y)]
var _revives: Array = []        # [Rect2, Vector3, (lowest y, highest y)] - where she rises if she falls in battle there
var _revive := Vector3(0, 0.1, 0.2)
var _pip_on: ShaderMaterial
var _pip_off: ShaderMaterial
var _lava: ShaderMaterial


## A low square of dark stone with a gold border, to set a chest on. No collision: it is walked over.
func _plinth(pos: Vector3, side: float) -> void:
	_block(Vector3(side, 0.1, side), pos + Vector3(0, 0.05, 0), _stone_dark, false)
	_block(Vector3(side + 0.24, 0.07, side + 0.24), pos + Vector3(0, 0.035, 0), _gold, false)


## A stone phoenix on a plinth: dressing, but solid.
func _stone_bird(pos: Vector3, yaw: float, scale_by: float) -> void:
	_block(Vector3(1.3, 0.8, 1.3), pos + Vector3(0, 0.4, 0), _stone_dark)
	_block(Vector3(1.45, 0.12, 1.45), pos + Vector3(0, 0.8, 0), _gold, false)
	var bird := PhoenixModel.new()
	bird.position = pos + Vector3(0, 0.84, 0)
	bird.rotation.y = yaw
	bird.scale = Vector3.ONE * scale_by
	bird.process_mode = Node.PROCESS_MODE_DISABLED
	_root.add_child(bird)
	_petrify(bird, Mats.toon(Color(0.62, 0.52, 0.44), {"outline": 0.012, "grain": 0.2, "grain_scale": 3.0}))


## A drift of cold ash on the floor (no collision).
func _ash_heap(pos: Vector3, r: float) -> void:
	var m_ash := Mats.toon(Color(0.52, 0.50, 0.50), {"color2": Color(0.30, 0.28, 0.29), "gradient": 1.0, "outline": 0.0, "grain": 0.35, "grain_scale": 7.0})
	_part(_root, MeshKit.blob(int(absf(pos.x * 7.0 + pos.z)), 0.25, 1.6, 0.4), m_ash, pos + Vector3(0, 0.01, 0), Vector3(r, r * 0.22, r * 0.8)).rotation.y = pos.x
	_part(_root, MeshKit.blob(int(absf(pos.z * 5.0)), 0.3, 2.0, 0.4), m_ash, pos + Vector3(r * 0.5, 0.01, r * 0.3), Vector3(r * 0.5, r * 0.14, r * 0.45))


## An iron chain hanging from the vault, a broken shackle at its end (no collision).
func _chain(top: Vector3, length: float) -> void:
	var iron := Mats.toon(Color(0.16, 0.14, 0.15), {"outline": 0.008, "spec": 0.6})
	var link: ArrayMesh = MeshKit.ring(0.07, 0.11, Vector2(0.025, 0.025), 10, 6)
	var n: int = int(length / 0.17)
	for i in n:
		var l := _part(_root, link, iron, top - Vector3(0, i * 0.17, 0))
		l.rotation = Vector3(PI / 2.0, (PI / 2.0) * (i % 2), 0)
	_part(_root, MeshKit.ring(0.2, 0.2, Vector2(0.04, 0.05), 14), iron, top - Vector3(0, n * 0.17 + 0.16, 0)).rotation.x = PI / 2.0


## A pyre bowl that is always burning (solid).
func _fire_bowl(pos: Vector3) -> void:
	var b := StaticBody3D.new()
	b.position = pos
	_root.add_child(b)
	_part(b, MeshKit.column([[0.0, 0.40, 0.40], [0.14, 0.22, 0.22], [0.8, 0.18, 0.18], [0.95, 0.55, 0.55], [1.2, 0.70, 0.70]], 12), _gold, Vector3.ZERO)
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.6
	cyl.height = 1.3
	cs.shape = cyl
	cs.position.y = 0.65
	b.add_child(cs)
	_flames(b, 1.3).position.y = 1.1
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.5, 0.18)
	light.light_energy = 2.6
	light.omni_range = 9.0
	light.position.y = 2.0
	b.add_child(light)


func _petrify(n: Node, mat: Material) -> void:
	if n is MeshInstance3D:
		(n as MeshInstance3D).material_override = mat
	for c in n.get_children():
		_petrify(c, mat)


## The four signs of the cycle (ash, egg, wing, flame), carved small enough to sit on a plinth.
func _emblem(on: Node3D, id: String, top: Vector3) -> void:
	match id:
		"ash":
			var m_ash := Mats.toon(Color(0.55, 0.53, 0.52), {"outline": 0.01})
			_part(on, _ball, m_ash, top + Vector3(0, 0.05, 0), Vector3(0.30, 0.12, 0.30))
			_part(on, _ball, m_ash, top + Vector3(0.05, 0.14, 0.02), Vector3(0.18, 0.09, 0.18))
			_part(on, _ball, Mats.toon(Color(0.3, 0.28, 0.28), {"outline": 0.0}), top + Vector3(-0.12, 0.08, 0.1), Vector3(0.08, 0.05, 0.08))
		"egg":
			_part(on, _ball, Mats.toon(Color(0.98, 0.92, 0.80), {"outline": 0.012, "spec": 0.5}), top + Vector3(0, 0.30, 0), Vector3(0.22, 0.30, 0.22))
			_part(on, MeshKit.ring(0.21, 0.21, Vector2(0.025, 0.012), 20), _gold, top + Vector3(0, 0.26, 0))
		"wing":
			var m_feather := Mats.flame(Color(0.95, 0.35, 0.05), Color(1.0, 0.85, 0.3), 1.2, 0.006)
			for k in 5:
				var a: float = (k - 2) * 0.38
				var tip := Vector3(sin(a) * 0.38, 0.55 - absf(a) * 0.18, 0)
				_part(on, MeshKit.tube(MeshKit.bezier(Vector3.ZERO, tip * 0.3, tip * 0.7, tip, 6), MeshKit.taper(7, Vector2(0.02, 0.01), Vector2(0.07, 0.012), 0.5), 6, Vector3.BACK), m_feather, top)
		"flame":
			_flames(on, 0.42).position = top


func _add_fight(id: String, rect: Rect2, seal: Array, spawn: Callable, win: Callable) -> void:
	_fights.append({"id": id, "rect": rect, "seal": seal, "spawn": spawn, "win": win, "state": 0, "foes": []})


## How a fight stands, for its pots (0 not begun, 1 fighting, 2 won). A room with no fight left in it counts as won.
func _how(id: String) -> Callable:
	return func() -> int:
		var f: Dictionary = fight(id)
		return int(f["state"]) if not f.is_empty() else 2


func fight(id: String) -> Dictionary:
	for f: Dictionary in _fights:
		if f["id"] == id:
			return f
	return {}


func _foe(kind: String, pos: Vector3) -> Node3D:
	var e: Node3D
	match kind:
		"moth":
			e = Moth.new()
		"brute":
			var b := Cinderling.new()
			b.make_brute()
			e = b
		_:
			e = Cinderling.new()
	e.position = pos
	_root.add_child(e)
	return e


func _stash(c: Chest) -> void:
	c.visible = false
	c.collision_layer = 0
	c._inter.enabled = false


func _reveal(c: Chest, quiet: bool = false) -> void:
	c.visible = true
	c.collision_layer = 1
	c._inter.enabled = not c.taken and not (c.item != "" and GameState.has_item(c.item))
	if not quiet:
		Sfx.play("item", -10.0, 1.3)


func _rect(x0: float, x1: float, z_south: float, z_north: float) -> Rect2:
	return Rect2(x0, z_north, x1 - x0, z_south - z_north)


## A slab of floor whose top is at `top`.
func _floor(x0: float, x1: float, z_south: float, z_north: float, top: float = 0.0, depth: float = 1.0, mat: Material = null) -> void:
	_block(Vector3(x1 - x0, depth, z_south - z_north), Vector3((x0 + x1) * 0.5, top - depth * 0.5, (z_south + z_north) * 0.5), mat if mat else _stone)


## A walkable slope from `foot` to `top` (both on its upper surface, at the middle of its width).
func _ramp(foot: Vector3, top: Vector3, width: float) -> void:
	var d: Vector3 = top - foot
	var zdir: Vector3 = d.normalized()
	var flat: Vector3 = Vector3(d.x, 0, d.z).normalized()
	var xdir: Vector3 = Vector3.UP.cross(flat).normalized()
	var ydir: Vector3 = zdir.cross(xdir).normalized()
	var body := StaticBody3D.new()
	body.transform = Transform3D(Basis(xdir, ydir, zdir), (foot + top) * 0.5 - ydir * 0.5)
	var size := Vector3(width, 1.0, d.length())
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	body.add_child(cs)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = _trim
	body.add_child(mi)
	for sx: float in [-1.0, 1.0]:
		_part(body, MeshKit.round_box(Vector3(0.14, 0.1, size.z), 0.03), _gold, Vector3(sx * (width * 0.5 - 0.12), 0.5, 0))
	_root.add_child(body)


## A fire pit: a bed of embers far below, and stone lining under the named walls.
func _pit(x0: float, x1: float, z_south: float, z_north: float, liners: Array) -> void:
	var w: float = x1 - x0
	var l: float = z_south - z_north
	var c := Vector3((x0 + x1) * 0.5, 0, (z_south + z_north) * 0.5)
	_block(Vector3(w, 0.2, l), c + Vector3(0, -7.0, 0), _lava, false)
	for k in 14:
		var s: float = _rng.randf_range(0.5, 1.3)
		_part(_root, MeshKit.blob(k + 3, 0.3, 1.4, 0.4), _stone_dark, c + Vector3(_rng.randf_range(-w, w) * 0.45, -6.95, _rng.randf_range(-l, l) * 0.45), Vector3(s, s * 0.5, s))
	var glow := OmniLight3D.new()
	glow.light_color = Color(1.0, 0.45, 0.12)
	glow.light_energy = 4.0
	glow.omni_range = 16.0
	glow.position = c + Vector3(0, -3.0, 0)
	_root.add_child(glow)
	for side: String in liners:
		match side:
			"n":
				_block(Vector3(w, 8, 1), Vector3(c.x, -4, z_north - 0.5), _stone_dark)
			"s":
				_block(Vector3(w, 8, 1), Vector3(c.x, -4, z_south + 0.5), _stone_dark)
			"e":
				_block(Vector3(1, 8, l), Vector3(x1 + 0.5, -4, c.z), _stone_dark)
			"w":
				_block(Vector3(1, 8, l), Vector3(x0 - 0.5, -4, c.z), _stone_dark)


## A standing stone tablet. yaw 0 = its face looks south (+Z).
func _tablet(pos: Vector3, yaw: float, prompt: String, text: String) -> void:
	var t := _block(Vector3(1.6, 2.0, 0.35), pos + Vector3(0, 1.0, 0), _stone_dark)
	t.rotation.y = yaw
	for y: float in [0.55, 0.25, -0.05]:
		_part(t, MeshKit.round_box(Vector3(1.3 if y > 0.0 else 1.0, 0.12, 0.05), 0.02), _gold, Vector3(0, y, 0.19))
	var read := Interactable.new(prompt, 2.4, func() -> void: GameState.show_message(text))
	read.position = Vector3(0, 0.0, 0.7)
	t.add_child(read)


func _carpet(pos: Vector3, size: Vector3) -> void:
	var cloth := Mats.toon(banner_color, {"color2": banner_color.darkened(0.5), "gradient": 1.0, "outline": 0.0})
	var inlay := Mats.toon(Color(1.0, 0.72, 0.2), {"spec": 0.8, "emission": Color(0.25, 0.12, 0.0), "outline": 0.0})
	_block(size, pos + Vector3(0, 0.02, 0), cloth, false)
	_block(size + Vector3(0.3, -0.01, 0.3), pos + Vector3(0, 0.012, 0), inlay, false)


## Torches high on the side walls near each end of a room.
func _lights(x0: float, x1: float, z_south: float, z_north: float) -> void:
	for z: float in [z_south - 2.2, z_north + 2.2]:
		_torch(Vector3(x0 + 0.6, 3.0, z))
		_torch(Vector3(x1 - 0.6, 3.0, z))


## The doorway at `pos`: a floor sill through the wall, and an arch on jamb columns on both faces.
## `faces` picks which side(s) of the wall get the arch - one only, where the far side is a thick wall.
func _arch(pos: Vector3, along_x: bool, faces: Array = [0.66, -0.66]) -> void:
	_block(Vector3(4.0, 1.0, 1.0) if along_x else Vector3(1.0, 1.0, 4.0), pos + Vector3(0, -0.5, 0), _stone_dark)
	var hold := Node3D.new()
	hold.position = pos
	hold.rotation.y = 0.0 if along_x else PI / 2.0
	_root.add_child(hold)
	for side: float in faces:
		for sx: float in [-1.0, 1.0]:
			_part(hold, MeshKit.column([[0.0, 0.34, 0.34], [0.25, 0.26, 0.26], [3.05, 0.24, 0.24], [3.3, 0.33, 0.33]], 10), _trim, Vector3(sx * 2.25, 0, side))
		var arch := PackedVector3Array()
		var radii: Array = []
		for k in 11:
			var a: float = PI * k / 10.0
			arch.append(Vector3(-cos(a) * 2.25, 3.3 + sin(a) * 1.15, side))
			radii.append(0.27)
		_part(hold, MeshKit.tube(arch, radii, 8, Vector3.BACK), _trim, Vector3.ZERO)
		_part(hold, MeshKit.gem(6, 0.5, 0.9, 0.9, 0.08), _gold, Vector3(0, 4.48, side), Vector3(0.5, 0.6, 0.3))


func _near(list: Array, v: float, within: float) -> bool:
	for d: float in list:
		if absf(d - v) < within:
			return true
	return false


## Architecture for a room anywhere: a dark vault on stone ribs, buttresses (never across a side
## doorway, and none over a pit), cornice, base course, banners. side_doors: {"e": [z..], "w": [z..]}.
func _adorn(x0: float, x1: float, z_south: float, z_north: float, side_doors: Dictionary = {}, pit: bool = false) -> void:
	var roof := Mats.toon(Color(0.13, 0.08, 0.07), {"outline": 0.0, "rim": 0.0})
	var cloth := Mats.toon(banner_color, {"color2": banner_color.darkened(0.45), "gradient": 1.0, "outline": 0.01, "grain": 0.25, "grain_scale": 6.0})
	var w: float = x1 - x0
	var length: float = z_south - z_north
	var xc: float = (x0 + x1) * 0.5
	var zc: float = (z_south + z_north) * 0.5
	var half: float = w * 0.5
	_block(Vector3(w + 2.0, 0.4, length + 2.0), Vector3(xc, H + 2.7, zc), roof, false)
	# the walls run on up to the vault, so no black shows between wall-top and roof
	# (a hand's breadth proud of the wall, and thin: the room next door may be of other stone, and two faces must
	# never lie in one plane)
	for sx: float in [-1.0, 1.0]:
		_block(Vector3(0.46, 2.7, length + 0.9), Vector3(xc + sx * (half + 0.20), H + 1.36, zc), _stone_dark, false)
	for sz: float in [-1.0, 1.0]:
		_block(Vector3(w + 0.8, 2.7, 0.46), Vector3(xc, H + 1.37, zc + sz * (length * 0.5 + 0.20)), _stone_dark, false)
	var bays: int = int(round(length / 4.0))
	for i in bays + 1:
		var z: float = z_south - length * i / bays
		if i == 0:
			z -= 0.45
		elif i == bays:
			z += 0.45
		var rib := PackedVector3Array()
		for k in 13:
			var a: float = PI * k / 12.0
			rib.append(Vector3(xc - cos(a) * half, H - 0.6 + sin(a) * 3.0, z))
		_part(_root, MeshKit.tube(rib, [0.30, 0.28, 0.27, 0.26, 0.25, 0.25, 0.25, 0.25, 0.25, 0.26, 0.27, 0.28, 0.30], 8, Vector3.BACK), _trim, Vector3.ZERO)
		for sx: float in [-1.0, 1.0]:
			var x: float = xc + sx * (half - 0.18)
			var doors: Array = side_doors.get("w" if sx < 0.0 else "e", [])
			if not _near(side_doors.get("w_high" if sx < 0.0 else "e_high", []), z, 2.4):
				_block(Vector3(1.0, 0.35, 1.2), Vector3(x, H - 0.7, z), _trim, false)
			if pit or _near(doors, z, 2.75):
				continue
			_block(Vector3(0.75, H - 0.6, 0.95), Vector3(x, (H - 0.6) * 0.5, z), _trim)
			_block(Vector3(1.0, 0.45, 1.2), Vector3(x, 0.22, z), _trim, false)
	for sx: float in [-1.0, 1.0]:
		var doors: Array = side_doors.get("w" if sx < 0.0 else "e", [])
		# the cornice breaks where a doorway stands high in the wall
		var high: Array = side_doors.get("w_high" if sx < 0.0 else "e_high", [])
		if high.is_empty():
			_block(Vector3(0.40, 0.4, length), Vector3(xc + sx * (half - 0.1), H - 1.2, zc), _trim, false)
		for i in bays:
			var z: float = z_south - length * (i + 0.5) / bays
			var bay: float = length / bays
			if not high.is_empty() and not _near(high, z, bay * 0.5 + 1.9):
				_block(Vector3(0.40, 0.4, bay), Vector3(xc + sx * (half - 0.1), H - 1.2, z), _trim, false)
			if _near(doors, z, bay * 0.5 + 2.0):
				continue
			if not pit:
				_block(Vector3(0.36, 0.5, bay), Vector3(xc + sx * (half - 0.1), 0.25, z), _trim, false)
			if i == 0 or i == bays - 1 or (i % 2 == 0 and bays > 4):
				continue
			var x: float = xc + sx * (half - 0.12)
			var pts := PackedVector3Array([Vector3(x, 4.7, z), Vector3(x - sx * 0.05, 3.6, z), Vector3(x - sx * 0.02, 2.5, z), Vector3(x - sx * 0.06, 1.9, z)])
			_part(_root, MeshKit.tube(pts, [Vector2(0.55, 0.02), Vector2(0.55, 0.02), Vector2(0.50, 0.02), Vector2(0.02, 0.01)], 8, Vector3.BACK), cloth, Vector3.ZERO)
			_part(_root, MeshKit.tube(PackedVector3Array([Vector3(x, 4.72, z - 0.7), Vector3(x, 4.72, z + 0.7)]), [0.045, 0.045], 8), _gold, Vector3.ZERO)
			_part(_root, MeshKit.gem(6, 0.5, 0.9, 0.9, 0.08), _gold, Vector3(x - sx * 0.06, 3.7, z), Vector3(0.05, 0.34, 0.34))


# ------------------------------------------------------------------ rooms that are not boxes

var _house: Array = []          # the stones the house is mostly built of, while a room is using others

## The rooms built from here on are of other stone (floor, walls, trim); `_own_stone()` with nothing puts it back.
func _own_stone(floor_: Color = Color.BLACK, walls: Color = Color.BLACK, trim: Color = Color.BLACK) -> void:
	if _house.is_empty():
		_house = [_stone, _stone_dark, _trim]
	if floor_ == Color.BLACK:
		_stone = _house[0]
		_stone_dark = _house[1]
		_trim = _house[2]
		return
	_stone = Mats.toon(floor_, {"outline": 0.0, "shade_soft": 0.06, "tile_size": 1.5, "rim": 0.0, "grain": 0.18, "grain_scale": 1.8, "moss_amount": 0.2})
	_stone_dark = Mats.toon(walls, {"outline": 0.0, "shade_soft": 0.06, "tile_size": 1.2, "rim": 0.0, "grain": 0.22, "grain_scale": 1.7, "moss_amount": 0.3})
	_trim = Mats.toon(trim, {"outline": 0.012, "shade_soft": 0.06, "grain": 0.2, "grain_scale": 2.4, "moss_amount": 0.2})


## Is this spot in the zone `z` (a Rect2 first; its lowest and highest y at `i`, if it has them)? Rooms here stand
## on top of one another.
static func in_zone(z: Array, i: int, p: Vector3) -> bool:
	if not (z[0] as Rect2).has_point(Vector2(p.x, p.z)):
		return false
	return z.size() <= i + 1 or (p.y >= float(z[i]) and p.y <= float(z[i + 1]))


## Where she rises if she falls in this part of the house, between two heights.
func _rise(rect: Rect2, at: Vector3, low: float = -99.0, high: float = 99.0) -> void:
	_revives.append([rect, at, low, high])


## Something that happens the first time she stands here.
func _when(rect: Rect2, what: Callable, low: float = -3.0, high: float = 99.0) -> void:
	_triggers.append([rect, what, false, low, high])


## Cuts the four corners off a box of a room, so that it is eight-sided: `cut` metres along each wall. `only` picks
## corners by name ("sw", "se", "nw", "ne"; south is +Z).
func _cut_corners(x0: float, x1: float, z_south: float, z_north: float, cut: float, only: Array = ["sw", "se", "nw", "ne"], low: float = 0.0, high: float = H + 2.7) -> void:
	for c: String in only:
		var sx: float = -1.0 if c[1] == "w" else 1.0
		var sz: float = 1.0 if c[0] == "s" else -1.0
		var corner := Vector3(x0 if sx < 0.0 else x1, 0, z_south if sz > 0.0 else z_north)
		var a: Vector3 = corner - Vector3(sx * cut, 0, 0)
		var b: Vector3 = corner - Vector3(0, 0, sz * cut)
		var out := Vector3(sx, 0, sz).normalized()
		var long: float = a.distance_to(b)
		var yaw: float = atan2(-(b - a).z, (b - a).x)
		var mid: Vector3 = (a + b) * 0.5
		_block(Vector3(long + 1.0, high - low, 1.0), mid + out * 0.5 + Vector3(0, (low + high) * 0.5, 0), _stone_dark).rotation.y = yaw
		_block(Vector3(long - 0.1, 0.5, 0.36), mid + out * 0.06 + Vector3(0, low + 0.25, 0), _trim, false).rotation.y = yaw
		_block(Vector3(long - 0.1, 0.4, 0.40), mid + out * 0.06 + Vector3(0, low + 4.8, 0), _trim, false).rotation.y = yaw
		for e: Vector3 in [a, b]:
			_part(_root, MeshKit.column([[0.0, 0.40, 0.40], [0.4, 0.30, 0.30], [high - low - 0.5, 0.26, 0.26], [high - low, 0.40, 0.40]], 10), _trim, e + Vector3(0, low, 0))


## The wall of a round room: straight pieces round `c`, `r` metres off, from y0 to y1. holes: [[degrees, from, to], ...]
## in metres of height - each is 4 m wide, its middle on a multiple of 15 degrees (0 = east, 90 = south).
func _round_wall(c: Vector3, r: float, y0: float, y1: float, holes: Array = [], mat: Material = null) -> void:
	var wide: float = 2.0 * (r + 1.0) * tan(deg_to_rad(7.5)) + 0.04
	for k in 24:
		var a: float = deg_to_rad(7.5 + 15.0 * k)
		var out := Vector3(cos(a), 0, sin(a))
		var solid: Array = [Vector2(y0, y1)]
		for h: Array in holes:
			if absf(angle_difference(a, deg_to_rad(float(h[0])))) > deg_to_rad(8.0):
				continue
			var left: Array = []
			for s: Vector2 in solid:
				if float(h[1]) > s.x + 0.01:
					left.append(Vector2(s.x, minf(s.y, float(h[1]))))
				if float(h[2]) < s.y - 0.01:
					left.append(Vector2(maxf(s.x, float(h[2])), s.y))
			solid = left
		for s: Vector2 in solid:
			_block(Vector3(wide, s.y - s.x, 1.0), Vector3(c.x, (s.x + s.y) * 0.5, c.z) + out * (r + 0.5), mat if mat else _stone_dark).rotation.y = PI * 0.5 - a


## A disc to stand on, its top at `top`.
func _disc(c: Vector3, r: float, top: float, depth: float, mat: Material) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.position = Vector3(c.x, top, c.z)
	_part(b, MeshKit.column([[-depth, r, r], [0.0, r, r]], 48), mat, Vector3.ZERO)
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = r
	cyl.height = depth
	cs.shape = cyl
	cs.position.y = -depth * 0.5
	b.add_child(cs)
	_root.add_child(b)
	return b


## A short way between two rooms, `wide` across, its floor at height y: floor, sides and lintel stones.
func _passage(x0: float, x1: float, z_south: float, z_north: float, y: float, along_x: bool, deep: float = 1.0) -> void:
	_floor(x0, x1, z_south, z_north, y - 0.015, deep, _stone_dark)      # (a hair under the floors it joins)
	var zc: float = (z_south + z_north) * 0.5
	var xc: float = (x0 + x1) * 0.5
	if along_x:
		for z: float in [z_south + 0.5, z_north - 0.5]:
			_block(Vector3(x1 - x0, 4.6 + deep, 1.0), Vector3(xc, y + 2.3 - deep * 0.5, z), _stone_dark)
	else:
		for x: float in [x0 - 0.5, x1 + 0.5]:
			_block(Vector3(1.0, 4.6 + deep, z_south - z_north), Vector3(x, y + 2.3 - deep * 0.5, zc), _stone_dark)
	_block(Vector3(x1 - x0 + (0.0 if along_x else 2.0), 1.0, z_south - z_north + (2.0 if along_x else 0.0)), Vector3(xc, y + 4.12, zc), _stone_dark)


func _glow(at: Vector3, c: Color, energy: float, reach: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = c
	l.light_energy = energy
	l.omni_range = reach
	l.position = at
	_root.add_child(l)
	return l


func _kept_player() -> EmberPlayer:
	return get_tree().get_first_node_in_group("player") as EmberPlayer
