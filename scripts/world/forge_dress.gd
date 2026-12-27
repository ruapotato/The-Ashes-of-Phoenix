class_name ForgeDress
extends RefCounted
## What fills the great rooms of the Pyre Forge without getting underfoot: hoop lamps on chains, wall hearths, iron let
## into the floors, clustered piers, stacks of ingots, moulds, wheels on the walls. (forge.gd and forge_steps.gd place it.)
## Everything stands on the floor of the section being built (f._root); `yaw` 0 faces +Z.

var f: Forge
var _dark: ShaderMaterial         # floor iron, dull
var _worn: ShaderMaterial         # floor iron, polished by feet
var _glow: ShaderMaterial
var _brick: ShaderMaterial
var _sand: ShaderMaterial


func _init(forge: Forge) -> void:
	f = forge
	_dark = Mats.toon(Color(0.20, 0.17, 0.18), {"outline": 0.0, "spec": 0.12, "grain": 0.3, "grain_scale": 2.6})
	_worn = Mats.toon(Color(0.40, 0.31, 0.27), {"outline": 0.0, "spec": 0.2, "grain": 0.3, "grain_scale": 3.0})
	_glow = Mats.toon(Color(1.0, 0.42, 0.08), {"emission": Color(1.9, 0.62, 0.08), "outline": 0.0, "grain": 0.6, "grain_scale": 3.0})
	_brick = Mats.toon(Color(0.42, 0.22, 0.17), {"outline": 0.01, "tile_size": 0.7, "grain": 0.3, "grain_scale": 3.0, "rim": 0.0})
	_sand = Mats.toon(Color(0.36, 0.27, 0.20), {"outline": 0.0, "grain": 0.6, "grain_scale": 4.0, "rim": 0.0})


func _solid(at: Vector3, yaw: float, size: Vector3) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.position = at
	b.rotation.y = yaw
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	cs.position.y = size.y * 0.5
	b.add_child(cs)
	f._root.add_child(b)
	return b


func light(at: Vector3, energy: float, reach: float, col: Color = Color(1.0, 0.6, 0.3)) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = col
	l.light_energy = energy
	l.omni_range = reach
	l.position = at
	l.add_to_group("flicker")
	f._root.add_child(l)
	return l


## An iron hoop with fire-cups round it, hung by three chains from `top`.
func hoop(at: Vector3, top: float, r: float = 1.3, energy: float = 3.4, reach: float = 17.0) -> void:
	var n := Node3D.new()
	n.position = at
	n.rotation.y = at.x * 1.3 + at.z
	f._root.add_child(n)
	f._part(n, MeshKit.ring(r, r, Vector2(0.07, 0.13), 30), f._iron, Vector3.ZERO)
	f._part(n, MeshKit.ring(r * 0.42, r * 0.42, Vector2(0.05, 0.08), 18), f._iron, Vector3.ZERO)
	for k in 6:
		var a: float = k * TAU / 6.0
		var out := Vector3(cos(a), 0, sin(a))
		if k % 2 == 0:
			f._part(n, MeshKit.tube(PackedVector3Array([out * r * 0.42, out * r]), [0.045, 0.045], 6, Vector3.UP), f._iron, Vector3.ZERO)
			f._part(n, MeshKit.tube(PackedVector3Array([out * r, out * r * 0.35 + Vector3(0, 1.5, 0), Vector3(0, 2.0, 0)]), [0.035, 0.035, 0.05], 5, Vector3(-out.z, 0, out.x)), f._iron, Vector3.ZERO)
		f._part(n, MeshKit.column([[-0.10, 0.06, 0.06], [0.06, 0.18, 0.18], [0.16, 0.22, 0.22]], 10), f._gold, out * r)
		f._flames(n, 0.42).position = out * r + Vector3(0, 0.12, 0)
	if top - at.y > 2.1:
		f._part(n, MeshKit.tube(PackedVector3Array([Vector3(0, 1.95, 0), Vector3(0, top - at.y, 0)]), [0.05, 0.05], 6, Vector3.RIGHT), f._iron, Vector3.ZERO)
	light(at + Vector3(0, -0.2, 0), energy, reach)


## A hearth built out from a wall: brick jambs, a low arch with coals behind it, a hood running up into the stone.
func hearth(at: Vector3, yaw: float, up: float, lit: bool = true) -> void:
	var b := _solid(at, yaw, Vector3(3.3, 2.7, 1.3))
	for sx: float in [-1.0, 1.0]:
		f._part(b, MeshKit.round_box(Vector3(0.75, 1.9, 1.3), 0.06, 0.03, 4), _brick, Vector3(sx * 1.27, 0.95, 0))
		f._part(b, MeshKit.round_box(Vector3(0.95, 0.26, 1.5), 0.05, 0.02, 6), f._trim, Vector3(sx * 1.27, 0.13, 0))
	f._part(b, MeshKit.round_box(Vector3(1.9, 0.55, 1.2), 0.05, 0.03, 9), _brick, Vector3(0, 0.27, -0.02))
	f._part(b, MeshKit.round_box(Vector3(1.9, 1.7, 0.2), 0.02), f._stone_dark, Vector3(0, 1.2, -0.52))
	var arch := PackedVector3Array()
	var radii: Array = []
	for k in 9:
		var a: float = PI * k / 8.0
		arch.append(Vector3(-cos(a) * 1.0, 1.5 + sin(a) * 0.55, 0.42))
		radii.append(0.21)
	f._part(b, MeshKit.tube(arch, radii, 7, Vector3.BACK), f._trim, Vector3.ZERO)
	f._part(b, MeshKit.round_box(Vector3(3.5, 0.5, 1.45), 0.06, 0.03, 12), _brick, Vector3(0, 2.25, 0))
	f._part(b, MeshKit.round_box(Vector3(3.7, 0.18, 1.6), 0.04, 0.02, 13), f._trim, Vector3(0, 2.56, 0))
	# the hood, narrowing as it climbs
	for k in 3:
		var y: float = 2.6 + (up - 2.6) * (k + 0.5) / 3.0
		f._part(b, MeshKit.round_box(Vector3(2.7 - k * 0.55, (up - 2.6) / 3.0 + 0.06, 1.15 - k * 0.15), 0.07, 0.03, 15 + k), _brick, Vector3(0, y, -0.06 - k * 0.075))
	for k in 6:
		f._part(b, MeshKit.blob(k + 2, 0.25, 2.0), _glow if lit and k % 3 != 1 else _dark, Vector3((k - 2.5) * 0.28, 0.62, 0.10 * (k % 2)), Vector3.ONE * (0.19 + 0.03 * (k % 3)))
	if lit:
		var fl: Node3D = f._flames(b, 0.75)
		fl.position = Vector3(0, 0.66, 0.02)
		var way := Vector3(sin(yaw), 0, cos(yaw))
		light(at + way * 1.5 + Vector3(0, 1.4, 0), 2.6, 10.0, Color(1.0, 0.48, 0.16))


## Iron let into a floor: two rings, spokes between them, and studs. All flat: nothing to trip on.
func inlay(c: Vector3, r: float, spokes: int = 8) -> void:
	f._part(f._root, MeshKit.ring(r, r, Vector2(0.20, 0.02), 56, 6), _worn, c + Vector3(0, 0.012, 0))
	f._part(f._root, MeshKit.ring(r * 0.55, r * 0.55, Vector2(0.14, 0.02), 40, 6), _worn, c + Vector3(0, 0.012, 0))
	var bar: ArrayMesh = MeshKit.round_box(Vector3(r * 0.45, 0.05, 0.22), 0.02)
	var stud: ArrayMesh = MeshKit.column([[0.0, 0.17, 0.17], [0.03, 0.12, 0.12]], 10)
	for k in spokes:
		var a: float = (k + 0.5) * TAU / spokes
		var out := Vector3(cos(a), 0, sin(a))
		f._part(f._root, bar, _dark, c + out * r * 0.775 + Vector3(0, 0.008, 0)).rotation.y = -a
		f._part(f._root, stud, f._gold, c + out * r + Vector3(0, 0.03, 0))


## A round grating in the floor with the dark under it, and wet stone about its rim.
func drain(c: Vector3, r: float) -> void:
	f._part(f._root, MeshKit.column([[0.0, r, r], [0.012, r * 0.98, r * 0.98]], 28), Mats.toon(Color(0.025, 0.02, 0.025), {"outline": 0.0, "rim": 0.0}), c)
	f._part(f._root, MeshKit.ring(r, r, Vector2(0.14, 0.035), 32, 6), _dark, c + Vector3(0, 0.015, 0))
	var n: int = int(r / 0.2)
	for k in range(-n, n + 1):
		var x: float = k * 0.2
		var half: float = sqrt(maxf(0.0, r * r - x * x))
		if half > 0.12:
			f._part(f._root, MeshKit.round_box(Vector3(0.07, 0.05, half * 2.0), 0.015), f._iron, c + Vector3(x, 0.02, 0))
	f._part(f._root, MeshKit.round_box(Vector3(r * 1.96, 0.05, 0.12), 0.015), f._iron, c + Vector3(0, 0.035, 0))


## A shallow gutter from a drain to wherever the wet comes from.
func gutter(drain_: Vector3, to: Vector3) -> void:
	var d: Vector3 = to - drain_
	var m: MeshInstance3D = f._part(f._root, MeshKit.round_box(Vector3(0.34, 0.03, d.length()), 0.01, 0.01, 6), Mats.toon(Color(0.10, 0.075, 0.08), {"outline": 0.0, "spec": 0.5, "grain": 0.4, "grain_scale": 3.0}), (drain_ + to) * 0.5 + Vector3(0, -0.004, 0))
	m.rotation.y = atan2(d.x, d.z)


## Soot trodden into a floor.
func soot(c: Vector3, r: float, seed_: int) -> void:
	var black := Mats.toon(Color(0.12, 0.09, 0.09), {"outline": 0.0, "rim": 0.0, "grain": 0.6, "grain_scale": 2.0})
	for k in 5:
		var a: float = seed_ * 1.3 + k * 1.4
		var at: Vector3 = c + Vector3(cos(a), 0, sin(a)) * r * (0.0 if k == 0 else 0.55)
		f._part(f._root, MeshKit.blob(seed_ + k, 0.4, 1.8), black, at, Vector3(r * (0.62 - k * 0.06), 0.012, r * (0.5 - k * 0.04))).rotation.y = a


## Worn iron plates in the floor, a ragged patch of them: w by d metres, some missing, no two rows alike.
func plates(c: Vector3, w: int, d: int, seed_: int, yaw: float = 0.0) -> void:
	var n := Node3D.new()
	n.position = c
	n.rotation.y = yaw
	f._root.add_child(n)
	var g := RandomNumberGenerator.new()
	g.seed = seed_
	var kinds: Array = [MeshKit.round_box(Vector3(1.42, 0.05, 1.42), 0.03, 0.01, 1), MeshKit.round_box(Vector3(2.92, 0.05, 1.42), 0.03, 0.01, 2)]
	for j in d:
		var x: int = 0
		while x < w:
			var wide: int = 1 if x + 1 < w and g.randf() < 0.4 else 0
			var edge: bool = x == 0 or x + wide >= w - 1 or j == 0 or j == d - 1
			if g.randf() > (0.42 if edge else 0.12):
				f._part(n, kinds[wide], _dark if g.randf() < 0.6 else _worn, Vector3((x + (wide + 1) * 0.5 - w * 0.5) * 1.5, 0.004 + 0.004 * g.randf(), (j + 0.5 - d * 0.5) * 1.5))
			x += 1 + wide


## A pier of four shafts bound with iron, holding a torch on each of two faces; h: up to the vault.
func pier(at: Vector3, h: float, torches: bool = true) -> void:
	var b := StaticBody3D.new()
	b.position = at
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.78
	cyl.height = h
	cs.shape = cyl
	cs.position.y = h * 0.5
	b.add_child(cs)
	f._root.add_child(b)
	f._part(b, MeshKit.column([[0.0, 1.0, 1.0], [0.16, 1.02, 1.02], [0.24, 0.86, 0.86], [0.46, 0.80, 0.80], [0.55, 0.62, 0.62]], 8), f._trim, Vector3.ZERO)
	f._part(b, MeshKit.column([[0.5, 0.50, 0.50], [h - 0.6, 0.46, 0.46]], 12), f._stone, Vector3.ZERO)
	for k in 4:
		var a: float = PI * 0.25 + k * PI * 0.5
		f._part(b, MeshKit.column([[0.45, 0.25, 0.25], [h - 0.55, 0.22, 0.22]], 9), f._stone, Vector3(cos(a), 0, sin(a)) * 0.45)
	f._part(b, MeshKit.column([[h - 1.0, 0.64, 0.64], [h - 0.6, 0.72, 0.72], [h - 0.35, 1.0, 1.0], [h, 1.08, 1.08]], 8), f._trim, Vector3.ZERO)
	for y: float in [1.5, h * 0.62]:
		f._part(b, MeshKit.ring(0.72, 0.72, Vector2(0.05, 0.13), 20, 6), f._iron, Vector3(0, y, 0))
	if torches:
		for sx: float in [-1.0, 1.0]:
			f._part(b, MeshKit.tube(PackedVector3Array([Vector3(sx * 0.66, 2.5, 0), Vector3(sx * 0.95, 2.62, 0), Vector3(sx * 0.95, 2.86, 0)]), [0.05, 0.05, 0.05], 6, Vector3.BACK), f._iron, Vector3.ZERO)
			f._part(b, MeshKit.column([[0.0, 0.08, 0.08], [0.14, 0.19, 0.19], [0.22, 0.2, 0.2]], 9), f._gold, Vector3(sx * 0.95, 2.8, 0))
			f._flames(b, 0.45).position = Vector3(sx * 0.95, 2.98, 0)
		light(at + Vector3(0, 3.7, 0), 2.6, 11.0)


## Bars of cold iron, stacked crosswise: knee to waist high, and good to stand behind.
func ingots(at: Vector3, yaw: float, rows: int = 3) -> void:
	var b := _solid(at, yaw, Vector3(1.7, 0.16 + rows * 0.24, 1.2))
	f._part(b, MeshKit.round_box(Vector3(1.8, 0.14, 1.3), 0.03, 0.02, 3), ForgeProps.wood(), Vector3(0, 0.07, 0))
	var bar: ArrayMesh = MeshKit.round_box(Vector3(0.30, 0.21, 1.14), 0.05, 0.02, 5)
	for j in rows:
		var cross: bool = j % 2 == 1
		var n: int = 3 if cross else 5
		for k in n:
			if j == rows - 1 and k == n - 1:
				continue
			var m: MeshInstance3D = f._part(b, bar, ForgeProps.rust() if (k * 3 + j * 5) % 7 == 0 else f._iron, Vector3(0, 0.25 + j * 0.24, (k - 1) * 0.38) if cross else Vector3((k - 2) * 0.33, 0.25 + j * 0.24, 0), Vector3(1, 1, 1.4 if cross else 1.0))
			m.rotation.y = (PI * 0.5 if cross else 0.0) + 0.04 * ((k + j) % 3 - 1)


## A casting bed: a frame of planks with sand rammed in it, and the shape of something pressed in the sand.
func mould(at: Vector3, yaw: float, kind: String = "shoe") -> void:
	var b := _solid(at, yaw, Vector3(2.1, 0.5, 1.5))
	for sz: float in [-1.0, 1.0]:
		f._part(b, MeshKit.round_box(Vector3(2.2, 0.5, 0.14), 0.03, 0.02, 3), ForgeProps.wood(), Vector3(0, 0.25, sz * 0.72))
	for sx: float in [-1.0, 1.0]:
		f._part(b, MeshKit.round_box(Vector3(0.14, 0.44, 1.4), 0.03, 0.02, 4), ForgeProps.wood(), Vector3(sx * 0.98, 0.22, 0))
		f._part(b, MeshKit.round_box(Vector3(0.10, 0.54, 1.62), 0.02), f._iron, Vector3(sx * 0.6, 0.23, 0))
	f._part(b, MeshKit.round_box(Vector3(1.9, 0.42, 1.36), 0.08, 0.05, 7), _sand, Vector3(0, 0.22, 0))
	var made: Node3D = ForgeProps.tool(kind)
	made.position = Vector3(0, 0.44, 0.45)
	made.rotation = Vector3(-PI * 0.5, 0, 0)
	b.add_child(made)


## A toothed wheel on a wall, with the shaft it turned on.
func wheel(at: Vector3, yaw: float, r: float) -> void:
	var n := Node3D.new()
	n.position = at
	n.rotation.y = yaw
	f._root.add_child(n)
	f._part(n, MeshKit.ring(r, r, Vector2(0.15, 0.13), 34, 6), ForgeProps.rust(), Vector3(0, 0, 0.2)).rotation.x = PI * 0.5
	f._part(n, MeshKit.column([[-0.15, 0.3, 0.3], [0.42, 0.26, 0.26]], 14), f._iron, Vector3.ZERO).rotation.x = PI * 0.5
	var arm: ArrayMesh = MeshKit.round_box(Vector3(r * 2.0 - 0.1, 0.16, 0.12), 0.03)
	for k in 3:
		f._part(n, arm, ForgeProps.rust(), Vector3(0, 0, 0.2)).rotation.z = k * PI / 3.0 + 0.2
	var tooth: ArrayMesh = MeshKit.round_box(Vector3(0.24, 0.26, 0.22), 0.04)
	var teeth: int = int(r * 11.0)
	for k in teeth:
		var a: float = k * TAU / teeth
		f._part(n, tooth, ForgeProps.rust(), Vector3(cos(a) * (r + 0.2), sin(a) * (r + 0.2), 0.2)).rotation.z = a


## Chains hanging in the dark over a room, hooks on the ends of some.
func chains(at: Vector3, top: float, low: float, seed_: int = 1) -> void:
	var link: ArrayMesh = MeshKit.ring(0.10, 0.16, Vector2(0.032, 0.032), 9, 5)
	var n: int = int((top - low) / 0.27)
	for k in n:
		f._part(f._root, link, f._iron, Vector3(at.x, top - k * 0.27, at.z)).rotation = Vector3(PI * 0.5, 0, (k % 2) * PI * 0.5)
	if seed_ % 2 == 1:
		f._part(f._root, MeshKit.tube(PackedVector3Array([Vector3(0, 0.1, 0), Vector3(0, -0.2, 0), Vector3(0.18, -0.42, 0), Vector3(0.36, -0.22, 0), Vector3(0.34, -0.08, 0)]), [0.06, 0.06, 0.07, 0.05, 0.02], 7, Vector3.BACK), f._iron, Vector3(at.x, top - n * 0.27, at.z))


## A workbench along a wall with a vice and scraps on it.
func bench(at: Vector3, yaw: float) -> void:
	var b := _solid(at, yaw, Vector3(3.0, 1.0, 1.0))
	f._part(b, MeshKit.round_box(Vector3(3.1, 0.16, 1.1), 0.04, 0.03, 8), ForgeProps.wood(), Vector3(0, 0.92, 0))
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			f._part(b, MeshKit.round_box(Vector3(0.2, 0.86, 0.2), 0.03, 0.02, 2), ForgeProps.wood(), Vector3(sx * 1.35, 0.43, sz * 0.36))
	f._part(b, MeshKit.round_box(Vector3(2.7, 0.10, 0.8), 0.03, 0.02, 9), ForgeProps.wood(), Vector3(0, 0.28, 0))
	f._part(b, MeshKit.round_box(Vector3(0.34, 0.26, 0.42), 0.05), f._iron, Vector3(-0.95, 1.13, 0.2))
	var h: Node3D = ForgeProps.hammer()
	h.position = Vector3(0.1, 1.12, -0.1)
	h.rotation = Vector3(PI * 0.5, 0.9, 0)
	b.add_child(h)
	f._part(b, MeshKit.column([[0.0, 0.17, 0.17], [0.34, 0.2, 0.2]], 10), ForgeProps.rust(), Vector3(1.05, 1.0, -0.15))
	f._part(b, MeshKit.blob(4, 0.3, 2.0, 0.4), f._iron, Vector3(-0.35, 0.44, 0.05), Vector3(0.3, 0.2, 0.22))
