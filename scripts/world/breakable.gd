class_name Breakable
extends StaticBody3D
## A small thing that gives way to the sword, so that she can go round a place smashing things: a barrel, a crate, a
## clay pot or jar or urn, a basket, a sack, a bucket, a stool, a shelf with what is on it, a sign. The first blow
## knocks chips off the sturdy ones and rocks them, the next brings them down in staves or planks; pots, baskets, sacks,
## buckets and stools go at the first. Now and then something was in it. Whoever builds it hangs the look and the
## collider on it as on any body; this only counts the blows and knows what the pieces are. It is whole again when the
## place is built anew (like pots and bushes), so nothing of it is saved.
## Not for anything she needs as a step, pushes, or that is part of a riddle: those stay plain bodies.

const BLOWS := 2
## kind -> [blows, what the pieces are like]
const KINDS: Dictionary = {
	"barrel": 2, "crate": 2, "shelf": 2, "sign": 2, "rack": 2,
	"pot": 1, "basket": 1, "sack": 1, "bucket": 1, "stool": 1,
}

var kind := "barrel"          # one of KINDS: what the pieces are
var extent := Vector3(0.8, 0.92, 0.8)    # how wide, tall and deep the whole thing is, its foot at the body's origin
var finds := true             # whether anything may be in it
var broken := false
var _hurt := 0


## A body to hang a breakable thing on, at `pos` in `parent`.
static func stand(parent: Node3D, pos: Vector3, yaw: float, p_kind: String, p_extent: Vector3) -> Breakable:
	var b := Breakable.new()
	b.kind = p_kind
	b.extent = p_extent
	b.position = pos
	b.rotation.y = yaw
	if p_kind in ["barrel", "crate", "shelf", "sign", "rack", "bucket", "stool"]:
		b.set_meta("wooden", true)
	b.add_to_group("breakable")
	parent.add_child(b)
	return b


## The same, with its look made by `make` (which hangs meshes on the body it is given) and a box for a collider
## the size of the whole; the meshes are merged so that it costs a draw or two.
static func made(parent: Node3D, pos: Vector3, yaw: float, p_kind: String, p_extent: Vector3, make: Callable) -> Breakable:
	var b := stand(parent, pos, yaw, p_kind, p_extent)
	make.call(b)
	WorldProps.collider(b, p_extent, Vector3(0, p_extent.y * 0.5, 0))
	WorldProps.bake(b)
	return b


func _ready() -> void:
	if get_child_count() > 2:
		WorldProps.bake.call_deferred(self)       # (what hangs on it, in a draw or two: it is never merged with the rest)


## What it is mostly made of, for the pieces: the material of its biggest part that is of one of `words`, else of its biggest.
func _stuff(words: Array = []) -> Material:
	var best: Material = null
	var best_v := -1.0
	var any: Material = null
	var any_v := -1.0
	for c in get_children():
		var mi := c as MeshInstance3D
		if mi == null or mi.mesh == null or mi.material_override == null:
			continue
		var v: float = (mi.transform * mi.mesh.get_aabb()).get_volume()
		if v > any_v:
			any_v = v
			any = mi.material_override
		if mi.material_override.has_meta("made_of") and words.has(str(mi.material_override.get_meta("made_of"))) and v > best_v:
			best_v = v
			best = mi.material_override
	if best != null:
		return best
	return any if any != null else WorldProps.mat("wood")


func _wood() -> Material:
	return _stuff(["wood", "paint", "bark", "char"])


func _blows() -> int:
	return int(KINDS.get(kind, BLOWS))


func _dust_col() -> Color:
	match kind:
		"pot":
			return Color(0.78, 0.62, 0.46)
		"sack", "basket":
			return Color(0.82, 0.74, 0.56)
	return Color(0.72, 0.60, 0.42)


func take_hit(from: Node3D, dmg: int) -> void:
	if broken:
		return
	_hurt += maxi(dmg, 1)
	var from_at: Vector3 = from.global_position if from != null and is_instance_valid(from) else global_position
	if _hurt < _blows():
		Sfx.play("thock", -6.0, randf_range(0.8, 0.95))
		var chip: Mesh = WorldProps.mesh("break_chip", func() -> Mesh: return MeshKit.round_box(Vector3(0.10, 0.02, 0.035), 0.004))
		var side: Vector3 = from_at - global_position
		side.y = 0.0
		side = side.normalized() * minf(extent.x, extent.z) * 0.45 if side.length() > 0.05 else Vector3.ZERO
		WorldBreak.burst(get_parent(), global_position + side + Vector3(0, extent.y * 0.6, 0), Basis.IDENTITY, [[chip, Vector3.ZERO], [chip, Vector3(0.1, 0.1, 0)], [chip, Vector3(-0.1, 0, 0.1)], [chip, Vector3(0, -0.1, -0.1)]], _wood(), global_position, Color(0.7, 0.55, 0.35), {"floor": -extent.y * 0.6, "dust": 0.3, "hold": 0.5})
		if kind == "shelf" or kind == "rack":       # what stands on it jumps
			for o: Node in _on_me():
				(o as Breakable)._rock(0.05)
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


func _rock(amount: float) -> void:
	var yaw: float = rotation.y
	var tw := create_tween()
	tw.tween_property(self, "rotation", Vector3(amount, yaw, -amount * 0.6), 0.05)
	tw.tween_property(self, "rotation", Vector3(0, yaw, 0), 0.10)


## The breakable things standing on this one (or on any board of it).
func _on_me() -> Array:
	var out: Array = []
	var at: Vector3 = global_position
	var reach: float = maxf(extent.x, extent.z) * 0.5 + 0.35
	var low: float = -0.05 if kind in ["shelf", "rack"] else 0.2
	var inv: Transform3D = global_transform.affine_inverse()
	for o: Node in get_tree().get_nodes_in_group("breakable"):
		var other := o as Breakable
		if other == null or other == self or other.broken or other.get_parent() != get_parent():
			continue
		var d: Vector3 = other.global_position - at
		if kind in ["shelf", "rack"]:
			var l: Vector3 = inv * other.global_position
			if l.y > low and l.y < extent.y + 0.2 and absf(l.x) < extent.x * 0.5 + 0.1 and absf(l.z) < extent.z * 0.5 + 0.15:
				out.append(other)
		elif d.y > low and d.y < extent.y + 0.4 and Vector2(d.x, d.z).length() < reach:
			out.append(other)
	return out


## Comes apart. Anything breakable that stood on it comes down with it.
func smash(from_at: Vector3, find: bool = true) -> void:
	if broken:
		return
	broken = true
	GameState.rumble(0.25 if _blows() > 1 else 0.15, 0.15, 0.10)
	var at: Vector3 = global_position
	var turn := Basis(Vector3.UP, global_rotation.y)
	var wood: Material = _wood()
	var bits: Array = []
	var down: float = _floor_below() - at.y         # (off a shelf on a wall, the pieces go down to the floor)
	match kind:
		"barrel", "bucket":
			Sfx.play("thock", -2.0 if kind == "barrel" else -5.0, 0.6 if kind == "barrel" else 0.85)
			Sfx.play("shatter", -12.0, 0.55)
			var s: float = extent.y / 0.92
			var hs: float = maxf(extent.x, extent.z) / 0.8
			var stave: Mesh = WorldProps.mesh("break_stave", func() -> Mesh: return MeshKit.round_box(Vector3(0.05, 0.86, 0.2), 0.015, 0.01, 3))
			var lid: Mesh = WorldProps.mesh("break_lid", func() -> Mesh: return MeshKit.column([[0.0, 0.30, 0.30], [0.035, 0.30, 0.30]], 9))
			for k in 9:
				var a: float = TAU * k / 9.0
				bits.append([stave, Vector3(cos(a) * 0.36 * hs / s, 0.46, sin(a) * 0.36 * hs / s)])
			bits.append([lid, Vector3(0.02, 0.9, 0.0)])
			if kind == "barrel":
				bits.append([lid, Vector3(-0.03, 0.05, 0.02)])
			WorldBreak.burst(get_parent(), at, turn.scaled(Vector3(hs, s, hs)), bits, wood, from_at, _dust_col(), {"floor": down, "speed": 2.4, "up": 3.0, "low": 0.04, "dust": 1.0 if kind == "barrel" else 0.5})
			var hoop: Mesh = WorldProps.mesh("break_hoop", func() -> Mesh: return MeshKit.tube(PackedVector3Array([Vector3(-0.38, 0, 0), Vector3(-0.27, 0, 0.27), Vector3(0, 0, 0.38), Vector3(0.27, 0, 0.27), Vector3(0.38, 0, 0)]), [0.02, 0.02, 0.02, 0.02, 0.02], 4))
			WorldBreak.burst(get_parent(), at, turn.scaled(Vector3(hs, s, hs)), [[hoop, Vector3(0, 0.46, 0.05)], [hoop, Vector3(0, 0.3, -0.05)]], WorldProps.mat("iron"), from_at, Color.WHITE, {"floor": down, "speed": 1.6, "up": 2.4, "low": 0.03, "dust": 0.0})
		"pot":
			Sfx.play("shatter", -4.0, randf_range(0.92, 1.1) * clampf(0.84 / maxf(extent.y, 0.2), 0.7, 1.5))
			if Pot._shards.is_empty():
				Pot._build_shards()
			var clay: Material = _stuff(["pottery", "plaster", "stone", "earth", "paint", "metal"])
			var sc := Vector3(extent.x / 0.68, extent.y / 0.84, extent.z / 0.68)
			WorldBreak.burst(get_parent(), at, turn.scaled(sc), Pot._shards, clay, from_at, _dust_col(), {"floor": down, "dust": clampf(extent.y * 1.2, 0.3, 1.2)})
		"basket", "sack":
			Sfx.play("rustle" if kind == "basket" else "flump", -2.0, randf_range(0.75, 0.9))
			Sfx.play("thock", -12.0, 1.2)
			var stuff: Material = _stuff(["wicker", "straw", "thatch", "cloth", "rope", "net"])
			var n: int = 10 if kind == "basket" else 6
			for k in n:
				var m: Mesh
				if kind == "basket":
					m = WorldProps.mesh("break_wicker%d" % (k % 3), func() -> Mesh: return MeshKit.tube(PackedVector3Array([Vector3(-0.12 - 0.04 * (k % 3), 0, 0), Vector3(0, 0.02, 0.03), Vector3(0.12 + 0.04 * (k % 3), 0, 0)]), [0.012, 0.014, 0.012], 4))
				else:
					m = WorldProps.mesh("break_scrap%d" % (k % 2), func() -> Mesh: return MeshKit.round_box(Vector3(0.18 + 0.06 * (k % 2), 0.015, 0.14), 0.006))
				bits.append([m, Vector3(randf_range(-0.5, 0.5) * extent.x, randf_range(0.2, 1.0) * extent.y, randf_range(-0.5, 0.5) * extent.z)])
			WorldBreak.burst(get_parent(), at, turn, bits, stuff, from_at, _dust_col(), {"floor": down, "speed": 1.8, "up": 2.6, "low": 0.02, "dust": 0.7, "drag": 0.8})
		_:
			# boards: a crate, a shelf, a stool, a sign, a rack
			Sfx.play("thock", -2.0, 0.6 if _blows() > 1 else 0.75)
			Sfx.play("shatter", -12.0, 0.55)
			var n2: int = clampi(int(round(extent.x * extent.y * extent.z * 14.0)) + 6, 8 if kind == "crate" else 5, 18)
			var long: float = clampf(maxf(extent.x, extent.z) * 0.45, 0.25, 0.7)
			for k in n2:
				var plank: Mesh = WorldProps.mesh("break_plank%d_%d" % [k % 3, int(long * 10.0)], func() -> Mesh: return MeshKit.round_box(Vector3(long * (0.7 + 0.2 * (k % 3)), 0.035, 0.13), 0.012, 0.01, 5 + k % 3))
				bits.append([plank, Vector3(randf_range(-0.5, 0.5) * extent.x, randf_range(0.1, 1.0) * extent.y, randf_range(-0.5, 0.5) * extent.z)])
			WorldBreak.burst(get_parent(), at, turn, bits, wood, from_at, _dust_col(), {"floor": down, "speed": 2.4, "up": 3.0, "low": 0.03, "dust": 0.6 + 0.5 * extent.x})
	if find and finds:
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
			WorldBreak.pop(drop, at + Vector3(0, down, 0) + away * randf_range(0.2, 0.45) + Vector3(-away.z, 0, away.x) * randf_range(-0.4, 0.4), 0.9)
	# whatever was stacked on it has nothing under it now
	for o: Node in _on_me():
		(o as Breakable).smash(from_at, false)
	queue_free()


## How high the floor is under it (not counting anything else that breaks).
func _floor_below() -> float:
	if not is_inside_tree():
		return global_position.y
	var skip: Array[RID] = [get_rid()]
	for o: Node in get_tree().get_nodes_in_group("breakable"):
		if o is CollisionObject3D and (o as Node3D).global_position.distance_squared_to(global_position) < 9.0:
			skip.append((o as CollisionObject3D).get_rid())
	var from: Vector3 = global_position + Vector3(0, 0.05, 0)
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + Vector3(0, -6.0, 0), 1, skip))
	return global_position.y if hit.is_empty() else minf(global_position.y, (hit["position"] as Vector3).y)
