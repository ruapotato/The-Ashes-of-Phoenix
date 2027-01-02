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


## There are walls between most of this house and her, but the renderer does not know that: small things a long way off are
## not drawn at all, and far lights go out. (The nearest of these distances is longer than the longest room, the Crown, is from wall to wall.)
func _far_things(n: Node) -> void:
	for c in n.get_children():
		if c is GeometryInstance3D and not c is CPUParticles3D and not c is MultiMeshInstance3D:
			var g := c as GeometryInstance3D
			var box: AABB = g.get_aabb()
			var size: float = (box.size * g.global_transform.basis.get_scale().abs()).length()
			if size < 0.8:
				g.visibility_range_end = 44.0
			elif size < 2.2:
				g.visibility_range_end = 52.0
			elif size < 6.0:
				g.visibility_range_end = 62.0
		elif c is OmniLight3D:
			var l := c as OmniLight3D
			l.distance_fade_enabled = true
			l.distance_fade_begin = 48.0
			l.distance_fade_length = 10.0
		_far_things(c)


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
	if r > 0.95:
		# a big one lies in soft folds, deepest where it was swept to, with crusts of it broken over the top
		for k in 5:
			var a: float = pos.x * 3.0 + TAU * k / 5.0
			var o := Vector3(cos(a), 0, sin(a) * 0.8) * r * (0.0 if k == 0 else 0.42)
			var by: float = r * (0.72 if k == 0 else 0.42 + 0.10 * absf(sin(k * 2.0 + pos.z)))
			_part(_root, WorldProps.ball(), m_ash, pos + o, Vector3(by, by * (0.26 if k == 0 else 0.20), by * 0.84)).rotation.y = a
		for k in 4:
			var a: float = pos.z + 1.7 * k
			_part(_root, MeshKit.blob(k + 11, 0.3, 1.8, 0.4), m_ash, pos + Vector3(cos(a), 0, sin(a) * 0.8) * r * 0.62 + Vector3(0, 0.02, 0), Vector3(0.26, 0.10, 0.20) * (0.6 + 0.3 * r)).rotation.y = a
		return
	_part(_root, MeshKit.blob(int(absf(pos.x * 7.0 + pos.z)), 0.25, 1.6, 0.4), m_ash, pos + Vector3(0, 0.01, 0), Vector3(r, r * 0.22, r * 0.8)).rotation.y = pos.x
	_part(_root, MeshKit.blob(int(absf(pos.z * 5.0)), 0.3, 2.0, 0.4), m_ash, pos + Vector3(r * 0.5, 0.01, r * 0.3), Vector3(r * 0.5, r * 0.14, r * 0.45))


## An iron chain hanging from the vault, a broken shackle at its end (no collision).
func _chain(top: Vector3, length: float) -> void:
	var iron := Mats.toon(Color(0.16, 0.14, 0.15), {"outline": 0.008, "spec": 0.6})
	var link: ArrayMesh = MeshKit.ring(0.07, 0.11, Vector2(0.025, 0.025), 10, 6)
	var n: int = int(length / 0.17)
	var st := SurfaceTool.new()        # (one mesh for the lot: there are a great many links in this house)
	for i in n:
		MeshKit.add(st, link, Transform3D(Basis.from_euler(Vector3(PI / 2.0, (PI / 2.0) * (i % 2), 0)), Vector3(0, -i * 0.17, 0)))
	_part(_root, st.commit(), iron, top)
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


## A room that shuts when she walks in, until what is in it is beaten. `ready` makes those who are in it: it is called
## (and they are held still, FoeKit.hold) while she is still a room or two away, so that they are there before she
## can see in; `spawn` is called as the doors shut, and returns them, let go (see wake()), with any others.
func _add_fight(id: String, rect: Rect2, seal: Array, spawn: Callable, win: Callable, ready: Callable = Callable()) -> void:
	_fights.append({"id": id, "rect": rect, "seal": seal, "spawn": spawn, "win": win, "state": 0, "foes": [], "ready": ready, "waiting": []})


## How far off (past the walls of its room) a fight's foes are already there.
const FIGHT_NEAR := 32.0


## Makes ready, still, the foes of every fight not yet begun that she is now near (called each frame).
func _ready_fights(p: Vector3) -> void:
	for f: Dictionary in _fights:
		if int(f["state"]) != 0 or not (f["waiting"] as Array).is_empty() or not (f["ready"] as Callable).is_valid():
			continue
		if (f["rect"] as Rect2).grow(FIGHT_NEAR).has_point(Vector2(p.x, p.z)):
			var was: Node3D = _root
			_root = self
			var list: Array = (f["ready"] as Callable).call()
			_root = was
			for e: Variant in list:
				FoeKit.hold(e, true)
			f["waiting"] = list


## The foes that were waiting in a fight's room, let go.
func wake(id: String) -> Array:
	var f: Dictionary = fight(id)
	var list: Array = (f["waiting"] as Array).filter(func(e: Variant) -> bool: return is_instance_valid(e))
	for e: Variant in list:
		FoeKit.hold(e, false)
	f["waiting"] = []
	return list


## Those in a room are there before she can see into it: made now and held still (FoeKit.hold), and let go the first
## time she stands in `rect`, when `then` (if given) happens too.
func _lurk(rect: Rect2, list: Array, then: Callable = Callable(), low: float = -99.0, high: float = 99.0) -> void:
	var was: Node3D = _root
	_root = self
	var foes: Array = []
	for e: Array in list:
		var f: Node3D = _foe(e[0], e[1])
		FoeKit.hold(f, true)
		foes.append(f)
	_root = was
	_when(rect, func() -> void:
		for f: Variant in foes:
			FoeKit.hold(f, false)
		if then.is_valid():
			then.call(), low, high)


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
	if DungeonFoes.knows(kind):
		return DungeonFoes.make(kind, _root, pos)[0]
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


## Those of a kind that come several together (twiglings, three to a coal).
func _several(kind: String, pos: Vector3) -> Array:
	if DungeonFoes.knows(kind):
		return DungeonFoes.make(kind, _root, pos)
	return [_foe(kind, pos)]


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
	# the columns are only looks and stand out from the wall: the camera, backed up against that wall, would hang
	# inside one and show nothing but its dark edge. It feels them; nobody else does.
	var eye := StaticBody3D.new()
	eye.collision_layer = FollowCamera.ONLY_CAMERA
	eye.collision_mask = 0
	for side_: float in faces:
		for sx: float in [-1.0, 1.0]:
			var cs := CollisionShape3D.new()
			var sh := BoxShape3D.new()
			sh.size = Vector3(0.72, 3.7, 0.72)
			cs.shape = sh
			cs.position = Vector3(sx * 2.25, 1.85, side_)
			eye.add_child(cs)
	hold.add_child(eye)


func _near(list: Array, v: float, within: float) -> bool:
	for d: float in list:
		if absf(d - v) < within:
			return true
	return false


## Architecture for a room anywhere: a dark vault on stone ribs, buttresses (never across a side
## doorway, and none over a pit), cornice, base course, banners. side_doors: {"e": [z..], "w": [z..]}.
## `tall`: where the vault springs from (a big room wants a high one). side_doors may name the end walls too, "n" and
## "s": [x..] - an end that is named (an empty list will do) is dressed like the sides (see _end_wall).
func _adorn(x0: float, x1: float, z_south: float, z_north: float, side_doors: Dictionary = {}, pit: bool = false, tall: float = H) -> void:
	var roof := Mats.toon(Color(0.13, 0.08, 0.07), {"outline": 0.0, "rim": 0.0})
	var cloth := Mats.toon(banner_color, {"color2": banner_color.darkened(0.45), "gradient": 1.0, "outline": 0.01, "grain": 0.25, "grain_scale": 6.0})
	var w: float = x1 - x0
	var length: float = z_south - z_north
	var xc: float = (x0 + x1) * 0.5
	var zc: float = (z_south + z_north) * 0.5
	var half: float = w * 0.5
	var rise: float = _rise_of(w, tall)
	var top: float = tall - 0.3 + rise
	var fat: float = 1.0 if w < 23.0 else 1.5
	_block(Vector3(w + 2.0, 0.4, length + 2.0), Vector3(xc, top, zc), roof, false)
	# the walls run on up to the vault, so no black shows between wall-top and roof
	# (a hand's breadth proud of the wall, and thin: the room next door may be of other stone, and two faces must
	# never lie in one plane)
	for sx: float in [-1.0, 1.0]:
		_block(Vector3(0.46, top - H + 0.2, length + 0.9), Vector3(xc + sx * (half + 0.20), (H + top) * 0.5 - 0.09, zc), _stone_dark, false)
	for sz: float in [-1.0, 1.0]:
		_block(Vector3(w + 0.8, top - H + 0.22, 0.46), Vector3(xc, (H + top) * 0.5 - 0.09, zc + sz * (length * 0.5 + 0.20)), _stone_dark, false)
	var bays: int = int(round(length / (4.0 if tall <= H else 4.6)))
	for i in bays + 1:
		var z: float = z_south - length * i / bays
		if i == 0:
			z -= 0.45
		elif i == bays:
			z += 0.45
		var rib := PackedVector3Array()
		for k in 13:
			var a: float = PI * k / 12.0
			rib.append(Vector3(xc - cos(a) * half, tall - 0.6 + sin(a) * rise, z))
		_part(_root, MeshKit.tube(rib, [0.30, 0.28, 0.27, 0.26, 0.25, 0.25, 0.25, 0.25, 0.25, 0.26, 0.27, 0.28, 0.30].map(func(r: float) -> float: return r * fat), 8, Vector3.BACK), _trim, Vector3.ZERO)
		for sx: float in [-1.0, 1.0]:
			var x: float = xc + sx * (half - 0.18)
			var doors: Array = side_doors.get("w" if sx < 0.0 else "e", [])
			if not _near(side_doors.get("w_high" if sx < 0.0 else "e_high", []), z, 2.4):
				_block(Vector3(1.0, 0.35, 1.2), Vector3(x, tall - 0.7, z), _trim, false)
			if pit or _near(doors, z, 2.75):
				continue
			_block(Vector3(0.75, tall - 0.6, 0.95), Vector3(x, (tall - 0.6) * 0.5, z), _trim)
			_block(Vector3(1.0, 0.45, 1.2), Vector3(x, 0.22, z), _trim, false)
	for sx: float in [-1.0, 1.0]:
		var doors: Array = side_doors.get("w" if sx < 0.0 else "e", [])
		# the cornice breaks where a doorway stands high in the wall
		var high: Array = side_doors.get("w_high" if sx < 0.0 else "e_high", [])
		if high.is_empty():
			_block(Vector3(0.40, 0.4, length), Vector3(xc + sx * (half - 0.1), tall - 1.2, zc), _trim, false)
		for i in bays:
			var z: float = z_south - length * (i + 0.5) / bays
			var bay: float = length / bays
			if not high.is_empty() and not _near(high, z, bay * 0.5 + 1.9):
				_block(Vector3(0.40, 0.4, bay), Vector3(xc + sx * (half - 0.1), tall - 1.2, z), _trim, false)
			if _near(doors, z, bay * 0.5 + 2.0):
				continue
			if not pit:
				_block(Vector3(0.36, 0.5, bay), Vector3(xc + sx * (half - 0.1), 0.25, z), _trim, false)
			if i == 0 or i == bays - 1 or (i % 2 == 0 and bays > 4):
				continue
			if _near(side_doors.get("bare", []), z, 1.5):
				continue                    # (something else is on the wall there: a picture, a way out)
			var x: float = xc + sx * (half - 0.12)
			_banner(Vector3(x, tall - 1.3, z), Vector3(-sx, 0, 0), cloth, 1.0 if tall <= H else 1.35)
	for side: String in ["n", "s"]:
		if side_doors.has(side):
			_end_wall(xc, z_north if side == "n" else z_south, w, 1.0 if side == "n" else -1.0, side_doors[side], cloth, tall, pit)


## How far the vault over a room `w` across rises from where it springs.
static func _rise_of(w: float, tall: float) -> float:
	return 3.0 if tall <= H else maxf(3.0, w * 0.17)


## A long cloth with a gold bar over it and a gold stone on it, hanging from `top` on a wall that faces `out`.
func _banner(top: Vector3, out: Vector3, cloth: Material, by: float = 1.0) -> void:
	var along := Vector3(out.z, 0, -out.x)
	var pts := PackedVector3Array([top, top + out * 0.05 - Vector3(0, 1.1 * by, 0), top + out * 0.02 - Vector3(0, 2.2 * by, 0), top + out * 0.06 - Vector3(0, 2.8 * by, 0)])
	var wide: float = 0.55 * by
	var flat: Vector3 = Vector3.BACK if absf(out.x) > 0.5 else Vector3.RIGHT
	_part(_root, MeshKit.tube(pts, [Vector2(wide, 0.02), Vector2(wide, 0.02), Vector2(wide * 0.9, 0.02), Vector2(0.02, 0.01)], 8, flat), cloth, Vector3.ZERO)
	_part(_root, MeshKit.tube(PackedVector3Array([top + Vector3(0, 0.02, 0) - along * 0.7 * by, top + Vector3(0, 0.02, 0) + along * 0.7 * by]), [0.045, 0.045], 8), _gold, Vector3.ZERO)
	var gem := Vector3(0.05, 0.34 * by, 0.34 * by) if absf(out.x) > 0.5 else Vector3(0.34 * by, 0.34 * by, 0.05)
	_part(_root, MeshKit.gem(6, 0.5, 0.9, 0.9, 0.08), _gold, top + out * 0.06 - Vector3(0, 1.0 * by, 0), gem)


## The end wall of a room, dressed: half-pillars with an arch from each to the next under the cornice, a course of
## stone along the foot, and cloths in every other bay. `inward` is +1 if the room lies south of it. doors: [x..].
func _end_wall(xc: float, z: float, w: float, inward: float, doors: Array, cloth: Material, tall: float, pit: bool = false) -> void:
	var bays: int = maxi(3, int(round(w / 4.7)))
	var bay: float = w / bays
	for i in range(1, bays):
		var x: float = xc - w * 0.5 + bay * i
		if pit or _near(doors, x, 2.8):       # (nothing to stand on: a bracket carries the arches)
			_part(_root, MeshKit.shaped_column([[-0.62, 0.05, 0.05, 0.0], [-0.40, 0.18, 0.16, 0.0], [-0.12, 0.34, 0.30, 0.0], [0.0, 0.44, 0.36, 0.0], [0.12, 0.44, 0.36, 0.0]], 14), _trim, Vector3(x, tall - 2.83, z + inward * 0.10))
			continue
		if not pit:
			_block(Vector3(0.95, tall - 1.4, 0.60), Vector3(x, (tall - 1.4) * 0.5, z + inward * 0.14), _trim)
			_block(Vector3(1.2, 0.45, 0.86), Vector3(x, 0.22, z + inward * 0.14), _trim, false)
		_block(Vector3(1.2, 0.30, 0.90), Vector3(x, tall - 1.52, z + inward * 0.15), _trim, false)
	_block(Vector3(w, 0.4, 0.44), Vector3(xc, tall - 1.18, z + inward * 0.1), _trim, false)
	for i in bays:
		var x: float = xc - w * 0.5 + bay * (i + 0.5)
		var arch := PackedVector3Array()
		for k in 9:
			var a: float = PI * k / 8.0
			arch.append(Vector3(x - cos(a) * (bay * 0.5 - 0.12), tall - 2.75 + sin(a) * 1.05, z + inward * 0.12))
		_part(_root, MeshKit.tube(arch, [0.17, 0.15, 0.14, 0.14, 0.14, 0.14, 0.14, 0.15, 0.17], 7, Vector3.BACK), _trim, Vector3.ZERO)
		if _near(doors, x, bay * 0.5 + 2.0):
			continue
		if not pit:
			_block(Vector3(bay, 0.5, 0.36), Vector3(x, 0.25, z + inward * 0.1), _trim, false)
		if i % 2 == 1:
			_banner(Vector3(x, tall - 2.3, z + inward * 0.12), Vector3(0, 0, inward), cloth, 1.2)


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
	_stone = stone_mat(floor_, 0, Color(0.24, 0.36, 0.16), 0.2)
	_stone_dark = stone_mat(walls, 1, Color(0.24, 0.36, 0.16), 0.3)
	_trim = stone_mat(trim, 2, Color(0.24, 0.36, 0.16), 0.2)


## A wall that belongs to the room next door, faced with this room's own stone: a skin a hand thick on the wall that runs
## north-south at `x`, from z_south to z_north, as high as the house's walls. `into` is +1 if this room lies east of it.
## doors: [z..] - a doorway in it stays open.
func _reface(x: float, into: float, z_south: float, z_north: float, doors: Array = []) -> void:
	var at: float = x + into * 0.045
	var cuts: Array = doors.duplicate()
	cuts.sort()
	var start: float = z_north
	for g: float in cuts:
		if g - 2.0 - start > 0.05:
			_block(Vector3(0.09, H, g - 2.0 - start), Vector3(at, H * 0.5, (start + g - 2.0) * 0.5), _stone_dark, false)
		_block(Vector3(0.09, H - 3.75, 4.0), Vector3(at, (H + 3.75) * 0.5, g), _stone_dark, false)
		start = g + 2.0
	if z_south - start > 0.05:
		_block(Vector3(0.09, H, z_south - start), Vector3(at, H * 0.5, (start + z_south) * 0.5), _stone_dark, false)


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
func _cut_corners(x0: float, x1: float, z_south: float, z_north: float, cut: float, only: Array = ["sw", "se", "nw", "ne"], low: float = 0.0, high: float = H + 2.7, cornice: float = 4.8) -> void:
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
		# (its ends stop inside the walls it meets: a whole metre longer, and a sliver of it shows in the room next door)
		_block(Vector3(long + 0.7, high - low, 1.0), mid + out * 0.5 + Vector3(0, (low + high) * 0.5, 0), across(_stone_dark, sx * sz)).rotation.y = yaw
		_block(Vector3(long - 0.1, 0.5, 0.36), mid + out * 0.06 + Vector3(0, low + 0.25, 0), _trim, false).rotation.y = yaw
		_block(Vector3(long - 0.1, 0.4, 0.40), mid + out * 0.06 + Vector3(0, low + cornice, 0), _trim, false).rotation.y = yaw
		if long > 6.4:
			_corner_dress(mid + Vector3(0, low, 0), atan2(-out.x, -out.z), long, cornice)
		for e: Vector3 in [a, b]:
			_part(_root, MeshKit.column([[0.0, 0.40, 0.40], [0.4, 0.30, 0.30], [high - low - 0.5, 0.26, 0.26], [high - low, 0.40, 0.40]], 10), _trim, e + Vector3(0, low, 0))
			eye_box(Vector3(0.62, high - low, 0.62), e + Vector3(0, (low + high) * 0.5, 0), yaw)


## The slanting wall of a cut corner, when it is a long one: an arch on two half-pillars, a cloth in it, and a fire each side.
func _corner_dress(foot: Vector3, yaw: float, long: float, cornice: float) -> void:
	var was: Node3D = _root
	var cloth := Mats.toon(banner_color, {"color2": banner_color.darkened(0.45), "gradient": 1.0, "outline": 0.01, "grain": 0.25, "grain_scale": 6.0})
	_root = Node3D.new()
	_root.position = foot
	_root.rotation.y = yaw
	was.add_child(_root)
	var half: float = minf(long * 0.5 - 1.7, 2.9)
	var spring: float = cornice - 0.35 - half * 0.62
	for sx: float in [-1.0, 1.0]:
		_block(Vector3(0.80, spring, 0.60), Vector3(sx * half, spring * 0.5, 0.12), _trim)
		_block(Vector3(1.05, 0.45, 0.86), Vector3(sx * half, 0.22, 0.12), _trim, false)
		_block(Vector3(1.05, 0.28, 0.84), Vector3(sx * half, spring, 0.12), _trim, false)
	var arch := PackedVector3Array()
	for k in 13:
		var a: float = PI * k / 12.0
		arch.append(Vector3(-cos(a) * half, spring + 0.10 + sin(a) * half * 0.62, 0.16))
	_part(_root, MeshKit.tube(arch, [0.26, 0.26, 0.24, 0.24, 0.24, 0.24, 0.24, 0.24, 0.24, 0.24, 0.24, 0.26, 0.26], 8, Vector3.BACK), _trim, Vector3.ZERO)
	_part(_root, MeshKit.gem(6, 0.5, 0.9, 0.9, 0.08), _gold, Vector3(0, spring + 0.10 + half * 0.62, 0.42), Vector3(0.6, 0.75, 0.3))
	_banner(Vector3(0, spring + half * 0.42, 0.10), Vector3(0, 0, 1), cloth, minf(1.7, spring / 3.6))
	_root = was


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
	# in a wide room two of those pieces are more than a doorway: the rest of the hole is walled up at both its sides
	if wide > 2.9:
		for h: Array in holes:
			var a: float = deg_to_rad(float(h[0]))
			var out := Vector3(cos(a), 0, sin(a))
			for sz: float in [-1.0, 1.0]:
				var side := Vector3(-out.z, 0, out.x) * sz * (2.05 + (wide - 1.5) * 0.5)
				_block(Vector3(wide - 1.5, float(h[2]) - float(h[1]), 1.1), Vector3(c.x, (float(h[1]) + float(h[2])) * 0.5, c.z) + out * (r + 0.56) + side, mat if mat else _stone_dark).rotation.y = PI * 0.5 - a


## A round vault over a round room, seen from inside: from the wall (`r` off, at height y0) in to a flat stone in the middle.
func _dome(c: Vector3, r: float, y0: float, y1: float) -> void:
	var rows: Array = [Vector2(r + 0.35, y0), Vector2(r * 0.80, lerpf(y0, y1, 0.55)), Vector2(r * 0.46, lerpf(y0, y1, 0.90)), Vector2(r * 0.16, y1)]
	for i in rows.size() - 1:
		var a: Vector2 = rows[i]
		var b: Vector2 = rows[i + 1]
		var tilt: float = atan2(b.y - a.y, a.x - b.x)
		for k in 24:
			var t: float = deg_to_rad(7.5 + 15.0 * k)
			var hold := Node3D.new()
			hold.position = c + Vector3(cos(t) * (a.x + b.x) * 0.5, (a.y + b.y) * 0.5 + 0.15, sin(t) * (a.x + b.x) * 0.5)
			hold.rotation = Vector3(0, PI * 0.5 - t, 0)
			_root.add_child(hold)
			var slab := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(2.0 * a.x * tan(deg_to_rad(7.5)) + 0.06, 0.3, a.distance_to(b) + 0.12)
			slab.mesh = bm
			slab.material_override = _stone_dark
			slab.rotation.x = tilt
			hold.add_child(slab)
	_part(_root, MeshKit.column([[0.0, r * 0.2, r * 0.2], [0.4, r * 0.2, r * 0.2]], 24), _trim, c + Vector3(0, y1 - 0.05, 0))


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


## A wheel of iron with fires on its rim, hung from the vault on one long chain (`top` is where that starts): what lights the
## middle of a room too wide for torches.
func _crown_light(top: Vector3, y: float, r: float = 1.5, reach: float = 17.0, energy: float = 3.4) -> void:
	var iron := Mats.toon(Color(0.16, 0.14, 0.15), {"outline": 0.008, "spec": 0.6})
	var hold := Node3D.new()
	hold.position = Vector3(top.x, y, top.z)
	_root.add_child(hold)
	var n: int = int((top.y - y - 1.5) / 0.20)
	var link: ArrayMesh = MeshKit.ring(0.09, 0.14, Vector2(0.03, 0.03), 8, 5)
	var st := SurfaceTool.new()
	for i in n:
		MeshKit.add(st, link, Transform3D(Basis.from_euler(Vector3(PI / 2.0, (PI / 2.0) * (i % 2), 0)), Vector3(0, 1.6 + i * 0.20, 0)))
	_part(hold, st.commit(), iron, Vector3.ZERO)
	_part(hold, MeshKit.ring(r, r, Vector2(0.09, 0.11), 30, 6), iron, Vector3.ZERO)
	_part(hold, MeshKit.ring(r, r, Vector2(0.11, 0.03), 30, 6), _gold, Vector3(0, 0.12, 0))
	_part(hold, MeshKit.ring(0.22, 0.22, Vector2(0.05, 0.06), 12, 6), _gold, Vector3(0, 1.5, 0))
	for k in 4:
		var a: float = TAU * k / 4.0
		var o := Vector3(cos(a), 0, sin(a))
		_part(hold, MeshKit.tube(PackedVector3Array([o * r, o * r * 0.55 + Vector3(0, 0.75, 0), o * 0.2 + Vector3(0, 1.5, 0)]), [0.045, 0.035, 0.035], 6), iron, Vector3.ZERO)
	for k in 6:
		var a: float = TAU * k / 6.0 + 0.4
		var o := Vector3(cos(a) * r, 0.10, sin(a) * r)
		_part(hold, MeshKit.column([[-0.12, 0.05, 0.05], [0.0, 0.15, 0.15], [0.10, 0.19, 0.19]], 8), _gold, o)
		_flames(hold, 0.42).position = o + Vector3(0, 0.05, 0)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.66, 0.36)
	l.light_energy = energy
	l.omni_range = reach
	l.position.y = -0.7
	l.add_to_group("flicker")
	hold.add_child(l)


## An arched recess against a wall, `yaw` 0 looking south: dark inside, two slim columns before it. What stands in it is
## put there by whoever builds it.
func _recess(pos: Vector3, yaw: float, tall: float = 4.2, wide: float = 2.6) -> Node3D:
	var hold := Node3D.new()
	hold.position = pos
	hold.rotation.y = yaw
	_root.add_child(hold)
	var dark := Mats.toon(Color(0.17, 0.11, 0.10), {"outline": 0.0, "grain": 0.3, "rim": 0.0})
	var h: float = wide * 0.5
	var spring: float = tall - h
	_part(hold, MeshKit.round_box(Vector3(wide - 0.1, spring, 0.10), 0.03), dark, Vector3(0, spring * 0.5, 0.07))
	_part(hold, MeshKit.column([[-0.05, h - 0.06, h - 0.06], [0.05, h - 0.06, h - 0.06]], 28), dark, Vector3(0, spring, 0.066)).rotation.x = PI * 0.5
	for sx: float in [-1.0, 1.0]:
		_part(hold, MeshKit.column([[0.0, 0.26, 0.26], [0.22, 0.17, 0.17], [spring - 0.22, 0.15, 0.15], [spring, 0.25, 0.25]], 10), _trim, Vector3(sx * h, 0, 0.26))
	var arch := PackedVector3Array()
	for k in 11:
		var a: float = PI * k / 10.0
		arch.append(Vector3(-cos(a) * h, spring + sin(a) * h, 0.24))
	_part(hold, MeshKit.tube(arch, [0.17, 0.17, 0.17, 0.17, 0.17, 0.17, 0.17, 0.17, 0.17, 0.17, 0.17], 8, Vector3.BACK), _trim, Vector3.ZERO)
	_part(hold, MeshKit.gem(6, 0.5, 0.9, 0.9, 0.08), _gold, Vector3(0, tall, 0.34), Vector3(0.40, 0.50, 0.24))
	return hold


## A stone phoenix standing in a recess.
func _bird_recess(pos: Vector3, yaw: float) -> void:
	_recess(pos, yaw)
	_stone_bird(pos + Vector3(sin(yaw), 0, cos(yaw)) * 0.85, yaw, 3.4)


## A pair of big old jars in a recess. The sword breaks them (Breakable).
func _jar_recess(pos: Vector3, yaw: float) -> void:
	var hold: Node3D = _recess(pos, yaw)
	var clay := Mats.toon(Color(0.52, 0.31, 0.21), {"kind": "pottery", "color2": Color(0.30, 0.17, 0.12), "gradient": 1.0, "outline": 0.012, "grain": 0.3, "grain_scale": 4.0})
	var jar: ArrayMesh = WorldProps.mesh("recess_jar", func() -> Mesh: return MeshKit.column([[0.0, 0.18, 0.18], [0.08, 0.26, 0.26], [0.55, 0.42, 0.42], [0.95, 0.30, 0.30], [1.12, 0.17, 0.17], [1.24, 0.24, 0.24], [1.27, 0.19, 0.19]], 14))
	for e: Array in [[Vector3(-0.52, 0, 0.62), 1.0], [Vector3(0.46, 0, 0.58), 1.18]]:
		var sc: float = e[1]
		var j := Breakable.stand(hold, e[0], float(e[1]) * 2.0, "pot", Vector3(0.84, 1.27, 0.84) * sc)
		_part(j, jar, clay, Vector3.ZERO, Vector3.ONE * sc)
		WorldProps.cyl(j, 0.40 * sc, 1.27 * sc)


## What is left of a pillar: a stump `h` high with a jagged top, and a drum or two of it lying by. Solid.
func _stump(pos: Vector3, h: float, yaw: float, drums: int = 1) -> void:
	var b := StaticBody3D.new()
	b.position = pos
	b.rotation.y = yaw
	_root.add_child(b)
	_part(b, MeshKit.column([[0.0, 0.80, 0.80], [0.30, 0.76, 0.76], [0.38, 0.60, 0.60], [h, 0.56, 0.56]], 11), _stone, Vector3.ZERO)
	_part(b, MeshKit.blob(int(absf(pos.x) * 3.0) + 2, 0.45, 2.2, 0.0), _stone, Vector3(0.04, h - 0.04, 0), Vector3(0.52, 0.30, 0.50))
	WorldProps.cyl(b, 0.64, h + 0.2)
	for k in drums:
		var d := StaticBody3D.new()
		d.position = Vector3(1.75 + 0.2 * k, 0.55, -0.9 + 1.75 * k)
		d.rotation = Vector3(0, 0.5 - 0.9 * k, 0)
		b.add_child(d)
		_part(d, MeshKit.column([[-0.62, 0.52, 0.52], [-0.5, 0.57, 0.57], [0.5, 0.57, 0.57], [0.62, 0.50, 0.52]], 11), _stone if k == 0 else _trim, Vector3.ZERO).rotation.x = PI * 0.5
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = Vector3(1.05, 1.1, 1.24)
		cs.shape = sh
		d.add_child(cs)


## A pillar that holds up a high vault: twice as thick as the others, on a square foot, with a gold band.
func _great_pillar(pos: Vector3, tall: float) -> void:
	var b := StaticBody3D.new()
	b.position = pos
	_root.add_child(b)
	_part(b, MeshKit.round_box(Vector3(1.9, 0.36, 1.9), 0.07, 0.03, 3), _trim, Vector3(0, 0.18, 0))
	_part(b, MeshKit.column([[0.34, 0.92, 0.92], [0.60, 0.80, 0.80], [0.70, 0.68, 0.68], [tall - 1.2, 0.60, 0.60], [tall - 1.0, 0.74, 0.74], [tall - 0.4, 1.10, 1.10], [tall, 1.14, 1.14]], 14), _stone, Vector3.ZERO)
	for y: float in [0.95, tall - 1.35]:
		_part(b, MeshKit.ring(0.67, 0.67, Vector2(0.06, 0.09), 22, 6), _gold, Vector3(0, y, 0))
	WorldProps.cyl(b, 0.86, tall)


## A band of dark stone with a gold line inside it, let into the floor all round a room, `inset` from its walls. Flat.
func _border(x0: float, x1: float, z_south: float, z_north: float, inset: float) -> void:
	var a := Vector2(x0 + inset, z_north + inset)
	var b := Vector2(x1 - inset, z_south - inset)
	for e: Array in [[0.0, 0.70, 0.024, _stone_dark], [0.55, 0.10, 0.034, _gold]]:
		var o: float = e[0]
		var t: float = e[1]
		var h: float = e[2]
		for z: float in [a.y + o, b.y - o]:
			_block(Vector3(b.x - a.x - 2.0 * o + t, h, t), Vector3((a.x + b.x) * 0.5, h * 0.5, z), e[3], false)
		for x: float in [a.x + o, b.x - o]:
			_block(Vector3(t, h, b.y - a.y - 2.0 * o - t), Vector3(x, h * 0.5, (a.y + b.y) * 0.5), e[3], false)


## A round of dark flags in the middle of a floor, ringed with gold and crossed by `spokes` thin gold rays. Flat.
func _round_floor(c: Vector3, r: float, spokes: int, mat: Material = null) -> void:
	var inlay := Mats.toon(Color(1.0, 0.72, 0.2), {"spec": 0.8, "emission": Color(0.25, 0.12, 0.0), "outline": 0.0})
	_part(_root, MeshKit.column([[0.0, r, r], [0.018, r, r]], 64), mat if mat else _stone_dark, c)
	for e: float in [1.0, 0.94, 0.42]:
		_part(_root, MeshKit.ring(r * e, r * e, Vector2(0.02, 0.10 if e != 0.94 else 0.05), 64, 6), inlay, c + Vector3(0, 0.02, 0))
	for k in spokes:
		var a: float = TAU * k / spokes
		var o := Vector3(cos(a), 0, sin(a))
		_part(_root, MeshKit.tube(PackedVector3Array([c + o * r * 0.44 + Vector3(0, 0.02, 0), c + o * r * 0.7 + Vector3(0, 0.02, 0), c + o * r * 0.93 + Vector3(0, 0.02, 0)]), [Vector2(0.015, 0.03), Vector2(0.015, 0.14), Vector2(0.015, 0.02)], 6, Vector3.UP), inlay, Vector3.ZERO)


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
