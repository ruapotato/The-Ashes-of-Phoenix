class_name WorldMeadow
extends Node3D
## Northvale's extras: wildlife, things that come out at night, and the Hermit's Cairn - a ring of old
## stones sealed with thorn, for whoever comes back with fire.

const CAIRN := Vector2(-27, -9)

var m: Node3D
var bramble: WorldBramble
var cache: WorldCache
var life: WorldLife
var tufts: WorldTufts
var _seen := 0.0


func _init(meadow: Node3D) -> void:
	m = meadow
	name = "WorldMeadow"
	_cairn()
	_dressing()
	WorldProps.cull_small_things(m)
	WorldProps.merge_static(m, [], m.get_meta("world_from", 0))
	WorldProps.bake_area(m)
	var night: Array = [[Vector2(14, -26), "moth"], [Vector2(-16, -24), "moth"], [Vector2(-30, 6), "wisp"], [Vector2(28, 4), "wisp"]]
	life = WorldLife.new(m, {"butterflies": 20, "fireflies": 46, "clouds": 6, "flocks": [Vector2(10, 6), Vector2(-12, -2), Vector2(4, -22), Vector2(-24, 14)], "night_foes": night})
	m.add_child(life)


func _cairn() -> void:
	var stone := WorldProps.mat("old_stone")
	var base: Vector3 = WorldProps.gnd(m, CAIRN.x, CAIRN.y)
	var ring := WorldProps.body(m, base - Vector3(0, 1.0, 0))
	# eight slots round the ring; the one facing the trail (east) is the doorway
	for k in range(1, 8):
		var a: float = PI / 2.0 + TAU * k / 8.0
		var hgt: float = 4.6 + (k % 3) * 0.5
		WorldProps.part(ring, WorldProps.mesh("megalith_%d" % (k % 3), func() -> Mesh: return MeshKit.blob(60 + k % 3, 0.16, 1.5, 0.0)), stone, Vector3(sin(a) * 2.95, hgt * 0.5, cos(a) * 2.95), Vector3(1.45, hgt * 0.56, 0.62), Vector3(0.05 * (k % 2), a, 0.07 * ((k % 3) - 1)))
		WorldProps.collider(ring, Vector3(2.5, hgt, 1.0), Vector3(sin(a) * 2.9, hgt * 0.5, cos(a) * 2.9), Vector3(0, a, 0))
	for sz: float in [-1.0, 1.0]:
		WorldProps.part(ring, WorldProps.mesh("megalith_1", func() -> Mesh: return MeshKit.blob(61, 0.16, 1.5, 0.0)), stone, Vector3(3.05, 2.2, sz * 1.75), Vector3(0.6, 2.6, 0.7), Vector3(0, 0.3 * sz, 0.04 * sz))
		WorldProps.collider(ring, Vector3(0.9, 4.4, 1.1), Vector3(3.0, 2.2, sz * 1.8))
	WorldProps.part(ring, WorldProps.mesh("capstone", func() -> Mesh: return MeshKit.blob(64, 0.2, 1.2, 0.0)), stone, Vector3(0, 4.9, 0), Vector3(4.3, 0.75, 4.0), Vector3(0.03, 0.4, -0.05))
	WorldProps.collider(ring, Vector3(6.4, 0.8, 6.4), Vector3(0, 4.8, 0))
	WorldProps.part(ring, WorldProps.mesh("cairn_moss", func() -> Mesh: return MeshKit.blob(93, 0.3, 1.8, 0.5)), Mats.toon(Color(0.28, 0.46, 0.20), {"outline": 0.02, "grain": 0.4, "grain_scale": 2.6}), Vector3(0.4, 5.5, -0.5), Vector3(2.6, 0.5, 2.2))
	bramble = WorldBramble.new("cairn", 2.6, 3.0, 1.2)
	bramble.position = base + Vector3(2.9, -0.2, 0)
	bramble.rotation.y = PI / 2.0
	m.add_child(bramble)
	cache = WorldCache.new("grotto", true, 25, "This is the hermit's room. There is a stone bed and an old fireplace, and someone has left something here.")
	cache.position = base + Vector3(-1.0, 0.0, 0.0)
	cache.rotation.y = PI / 2.0
	m.add_child(cache)
	var glow := OmniLight3D.new()
	glow.light_color = Color(1.0, 0.7, 0.35)
	glow.light_energy = 1.0
	glow.omni_range = 4.5
	glow.position = base + Vector3(0, 1.8, 0)
	m.add_child(glow)
	WorldProps.plaque(m, base + Vector3(6.0, 1.0, 1.4), "Read the marker", "THE HERMIT'S CAIRN\n\n\"He grew these thorns across his own door. He said that only someone with fire should come in.\"\n\nThe thorns are thick and very dry.")
	WorldProps.standing_stone(m, CAIRN.x + 6.0, CAIRN.y + 1.9, 1.3, 0.08)


func _dressing() -> void:
	WorldProps.fence(m, [Vector2(-3.4, 19.5), Vector2(-4.0, 9.0)])
	WorldProps.fence(m, [Vector2(3.4, 19.5), Vector2(4.2, 11.0)])
	for k in 5:
		var a: float = TAU * k / 5.0
		WorldProps.standing_stone(m, 24.0 + sin(a) * 3.6, -20.0 + cos(a) * 3.6, 2.0 + (k % 3) * 0.8, 0.18)
	WorldProps.ruin_wall(m, Vector2(-14, 8), Vector2(-20, 13), 2.6)
	WorldProps.ruin_column(m, -15.0, 12.5, 2.2)
	WorldProps.campfire(m, 8.5, 9.5)
	WorldProps.bench(m, 10.4, 10.2, -1.2)
	var spots: Array = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 31
	for c: Vector2 in [Vector2(12, -4), Vector2(-10, 8), Vector2(18, -22), Vector2(-20, -24), Vector2(22, 12), Vector2(-34, 4)]:
		for k in 6:
			var q: Vector2 = c + Vector2(rng.randf_range(-3.5, 3.5), rng.randf_range(-3.5, 3.5))
			if absf(q.x) > 4.5:
				spots.append(q)
	# and on both sides of the road up the valley
	var z := Meadow.GATE_Z - 9.0
	while z > -26.0:
		var side: float = 1.0 if rng.randf() < 0.5 else -1.0
		var mid := Vector2(m.path_x(z) + side * rng.randf_range(2.7, 3.4), z)
		for k in rng.randi_range(3, 5):
			var q: Vector2 = mid + Vector2(side * rng.randf_range(0.0, 1.8), k * 0.85 - 1.6)
			if absf(q.x - m.path_x(q.y)) > 2.5 and (absf(q.x - m.path_x(q.y)) < 4.2 or m._clear_of_landmarks(q.x, q.y)) and Vector2(q.x, q.y + 34.0).length() > 13.0:
				spots.append(q)
		z -= rng.randf_range(3.2, 6.0)
	tufts = WorldTufts.new(m, spots)
	m.add_child(tufts)
	for p: Vector2 in [Vector2(8.3, -30.0), Vector2(9.0, -30.8), Vector2(-8.4, -30.4), Vector2(-22.0, -6.4)]:
		var pot := Pot.new()
		pot.position = WorldProps.gnd(m, p.x, p.y)
		m.add_child(pot)
	var t := WorldThornback.new()
	t.position = WorldProps.gnd(m, -33.0, -15.0)
	m.add_child(t)


func _process(delta: float) -> void:
	_seen -= delta
	if _seen > 0.0:
		return
	_seen = 0.5
	var ember: Node3D = get_tree().get_first_node_in_group("player")
	if ember and Vector2(ember.global_position.x, ember.global_position.z + 34.0).length() < 12.0:
		GameState.discover("sanctum")
