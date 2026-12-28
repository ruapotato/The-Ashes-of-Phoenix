class_name Breakable
extends StaticBody3D
## A barrel or a crate that gives way to the sword: the first blow knocks chips off it and rocks it, the second
## brings it down in staves or planks, and now and then something was in it. Whoever builds it hangs the look and
## the collider on it as on any body; this only counts the blows. It is whole again when the place is built anew
## (like pots and bushes), so nothing of it is saved.
## Not for anything she needs as a step, pushes, or that is part of a riddle: those stay plain bodies.

const BLOWS := 2

var kind := "barrel"          # "barrel" or "crate": what the pieces are
var extent := Vector3(0.8, 0.92, 0.8)    # how wide, tall and deep the whole thing is, its foot at the body's origin
var broken := false
var _hurt := 0


## A body to hang a barrel or crate on, at `pos` in `parent`.
static func stand(parent: Node3D, pos: Vector3, yaw: float, p_kind: String, p_extent: Vector3) -> Breakable:
	var b := Breakable.new()
	b.kind = p_kind
	b.extent = p_extent
	b.position = pos
	b.rotation.y = yaw
	b.set_meta("wooden", true)
	b.add_to_group("breakable")
	parent.add_child(b)
	return b


func _wood() -> Material:
	for c in get_children():
		if c is MeshInstance3D and (c as MeshInstance3D).material_override != null:
			return (c as MeshInstance3D).material_override
	return WorldProps.mat("wood")


func take_hit(from: Node3D, dmg: int) -> void:
	if broken:
		return
	_hurt += maxi(dmg, 1)
	var from_at: Vector3 = from.global_position if from != null and is_instance_valid(from) else global_position
	if _hurt < BLOWS:
		Sfx.play("thock", -6.0, randf_range(0.8, 0.95))
		var chip: Mesh = WorldProps.mesh("break_chip", func() -> Mesh: return MeshKit.round_box(Vector3(0.10, 0.02, 0.035), 0.004))
		var side: Vector3 = from_at - global_position
		side.y = 0.0
		side = side.normalized() * minf(extent.x, extent.z) * 0.45 if side.length() > 0.05 else Vector3.ZERO
		WorldBreak.burst(get_parent(), global_position + side + Vector3(0, extent.y * 0.6, 0), Basis.IDENTITY, [[chip, Vector3.ZERO], [chip, Vector3(0.1, 0.1, 0)], [chip, Vector3(-0.1, 0, 0.1)], [chip, Vector3(0, -0.1, -0.1)]], _wood(), global_position, Color(0.7, 0.55, 0.35), {"floor": -extent.y * 0.6, "dust": 0.3, "hold": 0.5})
		# it rocks away from the blow and comes back
		var yaw: float = rotation.y
		var lean := Vector3(-side.z, 0, side.x).normalized() * 0.09 if side != Vector3.ZERO else Vector3(0.09, 0, 0)
		lean = Basis(Vector3.UP, -yaw) * lean
		var tw := create_tween()
		tw.tween_property(self, "rotation", Vector3(-lean.x, yaw, -lean.z), 0.06)
		tw.tween_property(self, "rotation", Vector3(lean.x * 0.4, yaw, lean.z * 0.4), 0.09)
		tw.tween_property(self, "rotation", Vector3(0, yaw, 0), 0.08)
		return
	smash(from_at)


## Comes apart. Anything breakable that stood on it comes down with it.
func smash(from_at: Vector3, find: bool = true) -> void:
	if broken:
		return
	broken = true
	Sfx.play("thock", -2.0, 0.6)
	Sfx.play("shatter", -12.0, 0.55)
	GameState.rumble(0.25, 0.15, 0.10)
	var at: Vector3 = global_position
	var turn := Basis(Vector3.UP, global_rotation.y)
	var wood: Material = _wood()
	var bits: Array = []
	if kind == "barrel":
		var s: float = extent.y / 0.92
		var stave: Mesh = WorldProps.mesh("break_stave", func() -> Mesh: return MeshKit.round_box(Vector3(0.05, 0.86, 0.2), 0.015, 0.01, 3))
		var lid: Mesh = WorldProps.mesh("break_lid", func() -> Mesh: return MeshKit.column([[0.0, 0.30, 0.30], [0.035, 0.30, 0.30]], 9))
		for k in 9:
			var a: float = TAU * k / 9.0
			bits.append([stave, Vector3(cos(a) * 0.36, 0.46, sin(a) * 0.36)])
		bits.append([lid, Vector3(0.02, 0.9, 0.0)])
		bits.append([lid, Vector3(-0.03, 0.05, 0.02)])
		WorldBreak.burst(get_parent(), at, turn.scaled(Vector3.ONE * s), bits, wood, from_at, Color(0.72, 0.60, 0.42), {"speed": 2.4, "up": 3.0, "low": 0.04})
		var hoop: Mesh = WorldProps.mesh("break_hoop", func() -> Mesh: return MeshKit.tube(PackedVector3Array([Vector3(-0.38, 0, 0), Vector3(-0.27, 0, 0.27), Vector3(0, 0, 0.38), Vector3(0.27, 0, 0.27), Vector3(0.38, 0, 0)]), [0.02, 0.02, 0.02, 0.02, 0.02], 4))
		WorldBreak.burst(get_parent(), at, turn.scaled(Vector3.ONE * s), [[hoop, Vector3(0, 0.46, 0.05)], [hoop, Vector3(0, 0.3, -0.05)]], WorldProps.mat("iron"), from_at, Color.WHITE, {"speed": 1.6, "up": 2.4, "low": 0.03, "dust": 0.0})
	else:
		var n: int = clampi(int(round(extent.x * extent.y * extent.z * 14.0)) + 6, 8, 18)
		for k in n:
			var plank: Mesh = WorldProps.mesh("break_plank%d" % (k % 3), func() -> Mesh: return MeshKit.round_box(Vector3(0.34 + 0.14 * (k % 3), 0.035, 0.13), 0.012, 0.01, 5 + k % 3))
			bits.append([plank, Vector3(randf_range(-0.5, 0.5) * extent.x, randf_range(0.1, 1.0) * extent.y, randf_range(-0.5, 0.5) * extent.z)])
		WorldBreak.burst(get_parent(), at, turn, bits, wood, from_at, Color(0.72, 0.60, 0.42), {"speed": 2.4, "up": 3.0, "low": 0.03, "dust": 0.6 + 0.5 * extent.x})
	if find:
		var roll: float = randf()
		var drop: Node3D = null
		if roll < 0.08:
			drop = HeartPickup.new()
		elif roll < 0.30:
			var st := Sunstone.new()
			st.value = 5 if roll > 0.27 else 1
			drop = st
		if drop != null:
			get_parent().add_child(drop)
			drop.global_position = at
			var away: Vector3 = from_at - at
			away.y = 0.0
			away = away.normalized() if away.length() > 0.3 else Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized()
			WorldBreak.pop(drop, at + away * randf_range(0.2, 0.45) + Vector3(-away.z, 0, away.x) * randf_range(-0.4, 0.4), 0.9)
	# whatever was stacked on it has nothing under it now
	var reach: float = maxf(extent.x, extent.z) * 0.5 + 0.35
	for o: Node in get_tree().get_nodes_in_group("breakable"):
		var other := o as Breakable
		if other == null or other == self or other.broken or other.get_parent() != get_parent():
			continue
		var d: Vector3 = other.global_position - at
		if d.y > 0.2 and d.y < extent.y + 0.4 and Vector2(d.x, d.z).length() < reach:
			other.smash(from_at, false)
	queue_free()
