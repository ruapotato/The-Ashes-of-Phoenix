class_name Grove
extends Timber
## The trees of one patch of country that are drawn as instances (WorldVeg, Pyre): one body, and a line for every tree, so that
## a blow finds the one she is standing at. A felled tree is its instances hidden and Axe's falling copy in their place.

class Stem:
	var foot: Transform3D                 # where it stands, turned as it is turned
	var line: PackedVector3Array          # the middle of the trunk, in metres from the foot
	var thick: Array = []
	var drawn: Array = []                 # [MultiMesh, index] of everything drawn for it, at every distance
	var top: Array = []                   # [mesh, Transform3D in the world]: what the falling copy is crowned with
	var leaf: ShaderMaterial              # null: a dead tree
	var shapes: Array[CollisionShape3D] = []
	var sway: Array = []                  # its line in WorldVeg's wind
	var hp := 7
	var whole := 7
	var down := false
	var notch: Node3D

	func girth() -> float:
		return float(thick[mini(1, thick.size() - 1)])


var trees: Array[Stem] = []
var solid := false                        # these hold the edge of the world, or a lane: they only take the bite


func _init() -> void:
	set_meta("nobake", true)
	add_to_group("flare_target")


func add(foot: Transform3D, line: PackedVector3Array, thick: Array, leaf: ShaderMaterial, hp: int) -> Stem:
	var t := Stem.new()
	t.foot = foot
	t.line = line
	t.thick = thick
	t.leaf = leaf
	t.hp = hp
	t.whole = hp
	trees.append(t)
	return t


## The standing tree nearest a line from `at` along `way`: within reach of a blade, or as far as a bolt flies.
func _met(at: Vector3, way: Vector3) -> Stem:
	var best: Stem = null
	var best_d := 1e9
	for t in trees:
		if t.down:
			continue
		var d: Vector3 = t.foot.origin - at
		if d.y > 3.5 or d.y < -12.0:
			continue
		var ahead: float = clampf(d.x * way.x + d.z * way.z, 0.0, 45.0)
		var off: float = Vector2(d.x - way.x * ahead, d.z - way.z * ahead).length() - t.girth()
		if off < 1.3 and ahead + off * 2.0 < best_d:
			best = t
			best_d = ahead + off * 2.0
	return best


func take_hit(from: Node3D, dmg: int) -> void:
	if from == null or not is_instance_valid(from):
		return
	if solid:
		super.take_hit(from, dmg)
		return
	var way: Vector3 = from.global_basis.z
	way.y = 0.0
	var t: Stem = _met(from.global_position, way.normalized())
	if t != null:
		chop(t, from.global_position, dmg)


func on_flare(at: Vector3) -> void:
	if solid or at.distance_squared_to(global_position) > 40000.0:
		return
	for t in trees:
		var d: Vector3 = at - t.foot.origin
		if not t.down and Vector2(d.x, d.z).length() < 2.6 + t.girth() and d.y > -1.5 and d.y < 5.0:
			chop(t, at + Vector3(d.x, 0, d.z).normalized(), 2)


func chop(t: Stem, from: Vector3, dmg: int) -> void:
	t.hp -= dmg
	t.notch = Axe.bite(get_parent(), t.foot.origin + Vector3(0, 0.15, 0), Axe.thick_at(t.line, t.thick, 0.8), from, 1.0 - float(maxi(t.hp, 0)) / t.whole, t.notch)
	if t.leaf != null:
		Axe.shed(get_parent(), t.foot * t.line[t.line.size() - 1], 1.1 * t.girth() / 0.3, t.foot.origin.y, t.leaf, 6)
	if t.hp > 0:
		if t.sway.size() > 2:
			var rest: Transform3D = t.sway[2]
			var push: Vector3 = (t.foot.origin - from).normalized() * 0.10
			create_tween().tween_method(func(u: float) -> void:
				if not t.down:
					t.sway[2] = Transform3D(rest.basis, rest.origin + push * sin(u * 22.0) * (1.0 - u)), 0.0, 1.0, 0.45)
		return
	t.down = true
	for cs in t.shapes:
		cs.set_deferred("disabled", true)
	var gone := Transform3D(Basis.from_scale(Vector3.ZERO), t.foot.origin)
	if t.sway.size() > 2:
		t.sway[2] = gone
	for e: Array in t.drawn:
		if e[0] != null:
			(e[0] as MultiMesh).set_instance_transform(int(e[1]), gone)
	var tops: Array = []
	for e2: Array in t.top:
		var mi := MeshInstance3D.new()
		mi.mesh = e2[0]
		mi.material_override = t.leaf if t.leaf != null else e2[2]
		get_parent().add_child(mi)
		mi.global_transform = e2[1]
		tops.append(mi)
	Axe.fell(get_parent(), t.foot, t.line, t.thick, tops, t.leaf, from, self, t.notch)
	var s := StaticBody3D.new()
	s.add_to_group("stump")
	get_parent().add_child(s)
	s.global_transform = t.foot
	Axe.stump(s, t.line, t.thick)
