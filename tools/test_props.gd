extends Node
## Proof for the shared props, without booting the game: tree crowns can be stood on, bushes block or are
## cut down, a pot bursts into shards and still gives up what was in it, a chest opens and gives its item.
## Usage: ./godot --headless --path . res://tools/test_props.tscn -- play
## `-- play perf` instead times the physics step with the crown / bush / rock colliders on and off.

var passed := 0
var failed := 0
var land: Outdoor


## A stand-in for Ember: her capsule, her gravity, her floor angle.
class Dummy extends CharacterBody3D:
	var walk := Vector3.ZERO

	func _init() -> void:
		var cs := CollisionShape3D.new()
		var cap := CapsuleShape3D.new()
		cap.radius = 0.26
		cap.height = 1.7
		cs.shape = cap
		cs.position.y = 0.85
		add_child(cs)
		floor_snap_length = 0.3
		floor_max_angle = deg_to_rad(50.0)

	func _physics_process(delta: float) -> void:
		velocity.x = walk.x
		velocity.z = walk.z
		if is_on_floor():
			velocity.y = -0.5
		else:
			velocity.y = maxf(velocity.y - 21.0 * delta, walk.y if walk.y < 0.0 else -60.0)
		move_and_slide()


func check(what: String, ok: bool, detail: String = "") -> void:
	if ok:
		passed += 1
	else:
		failed += 1
	print("PASS  " if ok else "FAIL  ", what, ("   [" + detail + "]") if detail != "" else "")


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _dummy(at: Vector3) -> Dummy:
	var d := Dummy.new()
	add_child(d)
	d.global_position = at
	return d


func _ready() -> void:
	var ground := StaticBody3D.new()
	var gs := CollisionShape3D.new()
	var plane := WorldBoundaryShape3D.new()
	gs.shape = plane
	ground.add_child(gs)
	add_child(ground)
	land = Outdoor.new()
	land.setup(31)
	add_child(land)
	if OS.get_cmdline_user_args().has("perf"):
		await _perf()
		get_tree().quit()
		return
	await _trees()
	await _bushes()
	await _rocks_and_fences()
	await _pots()
	await _casks()
	await _chests()
	print("==== %d passed, %d failed" % [passed, failed])
	get_tree().quit(1 if failed > 0 else 0)


func _trees() -> void:
	print("---- trees")
	var shapes_before: int = 0
	for k in 6:
		land.tree(k * 14.0, 0.0, 0.8 + k * 0.14)
		var body: StaticBody3D = land.get_child(land.get_child_count() - 1)
		var crown: Node3D = land._crowns[land._crowns.size() - 1]
		var spheres := 0
		var top_y := -100.0
		var top_at := Vector3.ZERO
		for c in body.get_children():
			if c is CollisionShape3D and (c as CollisionShape3D).shape is SphereShape3D:
				spheres += 1
				var y: float = (c as CollisionShape3D).global_position.y + ((c as CollisionShape3D).shape as SphereShape3D).radius
				if y > top_y:
					top_y = y
					top_at = (c as CollisionShape3D).global_position
		shapes_before += spheres
		# dropped from above the highest clump of leaves
		var d := _dummy(Vector3(top_at.x, top_y + 3.0, top_at.z))
		await _frames(120)
		var rest: Vector3 = d.global_position
		await _frames(40)
		var still: bool = d.global_position.distance_to(rest) < 0.05 and d.is_on_floor()
		# what is drawn there: the top of the leaf meshes
		var leaf_top := -100.0
		for lf in crown.get_children():
			if lf is MeshInstance3D:
				var mi := lf as MeshInstance3D
				leaf_top = maxf(leaf_top, (mi.global_transform * mi.mesh.get_aabb()).end.y)
		check("tree %d (scale %.2f): a body dropped on the crown rests on it" % [k, 0.8 + k * 0.14], still and rest.y > crown.global_position.y and spheres == 5, "rests at y %.2f, crown pivot %.2f, leaves top out at %.2f, %d canopy spheres" % [rest.y, crown.global_position.y, leaf_top, spheres])
		check("tree %d: she stands on the leaves, not above or deep inside them" % k, rest.y < leaf_top + 0.15 and rest.y > leaf_top - 1.0, "feet %.2f, leaf top %.2f" % [rest.y, leaf_top])
		d.queue_free()
		# gliding in from the side at glide speed: she lands on it rather than passing through
		var g := _dummy(Vector3(top_at.x - 9.0, top_y + 2.6, top_at.z))
		g.walk = Vector3(5.5, -1.6, 0)
		var landed := false
		for i in 240:
			await get_tree().physics_frame
			if g.is_on_floor():
				landed = g.global_position.y > crown.global_position.y - 0.5
				break
		check("tree %d: a glide into the crown ends on the crown" % k, landed, "at %s" % g.global_position.snappedf(0.1))
		g.queue_free()
		# and beside the tree nothing invisible holds her up
		var m := _dummy(Vector3(top_at.x + 4.5 * (0.8 + k * 0.14), top_y + 1.0, top_at.z))
		await _frames(150)
		check("tree %d: dropped clear of the crown she reaches the ground" % k, m.global_position.y < 0.1, "y %.2f" % m.global_position.y)
		m.queue_free()
		# the trunk still stops her
		var w := _dummy(Vector3(k * 14.0 - 3.0, 0.1, 0.0))
		w.walk = Vector3(4.0, 0, 0)
		await _frames(90)
		check("tree %d: walking into the trunk stops her" % k, w.global_position.x < k * 14.0 + 0.2, "x %.2f (trunk at %.1f)" % [w.global_position.x, k * 14.0])
		w.queue_free()


func _bushes() -> void:
	print("---- bushes")
	var before: int = land.get_child_count()
	for k in 60:
		land.bush(k * 6.0, 40.0)
	var small: Array[Bush] = []
	var big: Array[Bush] = []
	for i in range(before, land.get_child_count()):
		var b: Node = land.get_child(i)
		if b is Bush:
			(small if (b as Bush).hp == 1 else big).append(b as Bush)
	check("bushes come in both kinds: small ones that go at a blow, big ones that take more", small.size() > 10 and big.size() > 10, "%d small, %d big" % [small.size(), big.size()])
	# a big bush blocks
	var bb: Bush = big[0]
	var d := _dummy(bb.global_position + Vector3(-4.0, 0.1, 0))
	d.walk = Vector3(4.0, 0, 0)
	await _frames(120)
	check("a big bush is solid: walking into it she is stopped or pushed up over it, never through its middle", d.global_position.x < bb.global_position.x - 0.3 or d.global_position.y > 0.3, "at %s, bush at x %.1f" % [d.global_position.snappedf(0.1), bb.global_position.x])
	d.queue_free()
	# and it goes too, but not at once: each blow leaves less of it
	var need: int = bb.hp
	var wide: float = (bb.get_child(0) as MeshInstance3D).scale.x
	var blows := 0
	while not bb.cut and blows < 9:
		bb.take_hit(null, 1)
		blows += 1
		await _frames(20)
		if not bb.cut:
			var now: float = (bb.get_child(0) as MeshInstance3D).scale.x
			check("a big bush is thinner after blow %d" % blows, now < wide * 0.85, "%.2f from %.2f" % [now, wide])
			wide = now
	check("a big bush is down after two or three blows", blows == need and blows in [2, 3], "%d blows" % blows)
	# a small bush blocks until it is cut
	var sb: Bush = small[0]
	var d2 := _dummy(sb.global_position + Vector3(-3.0, 0.1, 0))
	d2.walk = Vector3(4.0, 0, 0)
	await _frames(100)
	var held: bool = d2.global_position.x < sb.global_position.x - 0.15 or d2.global_position.y > 0.25
	check("a small bush stands in the way while it is whole", held, "at %s, bush at x %.1f" % [d2.global_position.snappedf(0.1), sb.global_position.x])
	d2.queue_free()
	sb.take_hit(null, 1)
	await _frames(4)
	var leaves := 0
	for c in land.get_children():
		if c is WorldBreak:
			leaves += c.get_child_count()
	var d3 := _dummy(sb.global_position + Vector3(-3.0, 0.1, 0))
	d3.walk = Vector3(4.0, 0, 0)
	await _frames(100)
	check("one blow cuts it: leaves fly, and she walks straight through what is left", sb.cut and leaves >= 10 and d3.global_position.x > sb.global_position.x + 1.5 and d3.global_position.y < 0.2, "%d leaves, she is at x %.1f past a bush at %.1f" % [leaves, d3.global_position.x, sb.global_position.x])
	d3.queue_free()
	# fire cuts them too, and now and then one was hiding something
	small[1].on_flare(small[1].global_position + Vector3(1.0, 0.5, 0))
	check("fire close by burns a small bush down", small[1].cut)
	var drops_before: int = _drops()
	for i in range(2, small.size()):
		small[i].take_hit(null, 1)
	await _frames(40)
	var found: int = _drops() - drops_before
	check("cut bushes sometimes hide a sunstone or a heart (about one in three)", found >= 1 and found < small.size() - 2, "%d finds in %d bushes" % [found, small.size() - 2])
	await _frames(120)
	leaves = 0
	for c in land.get_children():
		if c is WorldBreak:
			leaves += 1
	check("the leaves are gone again two seconds later", leaves == 0)


func _drops() -> int:
	var n := 0
	for c in land.get_children():
		if c is Sunstone or c is HeartPickup:
			n += 1
	return n


func _rocks_and_fences() -> void:
	print("---- rocks, fences, signs")
	for k in 5:
		var s: float = 0.6 + k * 0.4
		check("rock (size %.1f): there is one" % s, land.rock(k * 10.0, 80.0, s))
		var body: StaticBody3D = land.get_child(land.get_child_count() - 1)
		var mi: MeshInstance3D = body.get_child(0)
		# the highest corner of it, and how high the stone that is drawn stands just there
		var peak := Vector3(0, -99, 0)
		for p: Vector3 in mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			var w: Vector3 = mi.global_transform * p
			peak = w if w.y > peak.y else peak
		var mesh_top: float = peak.y
		var d := _dummy(Vector3(peak.x, mesh_top + 2.0, peak.z))
		await _frames(110)
		check("rock (size %.1f): she stands on the stone that is drawn, not on air above it" % s, d.is_on_floor() and d.global_position.y < mesh_top + 0.06 and d.global_position.y > mesh_top - 0.12 - 0.30 * s, "feet %.2f, stone top %.2f" % [d.global_position.y, mesh_top])
		d.queue_free()
	WorldProps.fence(land, [Vector2(-10, 100), Vector2(10, 100)])
	var w := _dummy(Vector3(0.5, 0.1, 97.0))
	w.walk = Vector3(0, 0, 4.0)
	await _frames(100)
	check("a rail fence stops her", w.global_position.z < 100.0, "z %.2f" % w.global_position.z)
	w.global_position = Vector3(0.5, 1.5, 100.0)
	w.walk = Vector3.ZERO
	await _frames(60)
	check("she can stand on the top rail (so a jump clears it)", w.is_on_floor() and w.global_position.y > 0.8 and w.global_position.y < 1.15, "y %.2f" % w.global_position.y)
	w.queue_free()
	WorldProps.crates(land, 30.0, 100.0, 2)
	var c2 := _dummy(Vector3(30.05, 4.0, 100.05))
	await _frames(100)
	check("stacked crates: she lands on the top crate, not inside it", c2.is_on_floor() and c2.global_position.y > 1.1, "y %.2f" % c2.global_position.y)
	c2.queue_free()


func _pots() -> void:
	print("---- pots")
	var holder := Node3D.new()
	add_child(holder)
	var from := Node3D.new()
	from.position = Vector3(0, 0, 1.5)
	holder.add_child(from)
	var pot := Pot.new()
	holder.add_child(pot)
	pot.take_hit(from, 1)
	await _frames(2)
	var burst: WorldBreak = null
	for c in holder.get_children():
		if c is WorldBreak:
			burst = c
	var pieces: int = 0 if burst == null else burst._bits.size()
	check("a broken pot bursts into shards", burst != null and pieces >= 8 and not is_instance_valid(pot), "%d shards" % pieces)
	var spread := 0.0
	var high := 0.0
	if burst != null:
		await _frames(12)
		for b in burst._bits:
			spread = maxf(spread, Vector2(b.position.x, b.position.z).length())
			high = maxf(high, b.position.y)
		check("the shards fly out and up", spread > 0.45 and high > 0.5, "furthest %.2f m out, highest %.2f m" % [spread, high])
		await _frames(50)
		var settled := 0
		var under := 0
		for i in burst._bits.size():
			if burst._vel[i] == Vector3.ZERO:
				settled += 1
			if burst._bits[i].position.y < -0.05:
				under += 1
		check("they bounce and settle on the floor, none through it", settled >= pieces - 2 and under == 0, "%d of %d at rest, %d under the floor" % [settled, pieces, under])
		await _frames(80)
		check("then they are cleared away", not is_instance_valid(burst))
	# contents: over many pots, hearts and sunstones still come out, and land near the pot
	var hearts := 0
	var stones := 0
	for k in 40:
		var p := Pot.new()
		p.position = Vector3(k * 3.0, 0, -30.0)
		holder.add_child(p)
		p.take_hit(from, 1)
	await _frames(45)
	var far := 0.0
	var low := 0.0
	for c in holder.get_children():
		if (c is HeartPickup or c is Sunstone) and (c as Node3D).position.z < -20.0:
			hearts += 1 if c is HeartPickup else 0
			stones += 1 if c is Sunstone else 0
			var n3 := c as Node3D
			var home := Vector3(round(n3.position.x / 3.0) * 3.0, 0, -30.0)
			far = maxf(far, Vector2(n3.position.x - home.x, n3.position.z - home.z).length())
			low = minf(low, n3.position.y)
	check("forty pots: hearts and sunstones still come out (about 45% and 40%)", hearts >= 8 and stones >= 6 and hearts + stones < 40, "%d hearts, %d sunstones" % [hearts, stones])
	check("what was inside hops out and lands beside the pot, on the floor", far < 0.9 and far > 0.2 and low > -0.01, "furthest %.2f m from its pot, lowest y %.2f" % [far, low])
	holder.queue_free()


func _breakables() -> Array:
	var out: Array = []
	for c in land.get_children():
		if c is Breakable and not (c as Breakable).broken:
			out.append(c)
	return out


## Barrels and crates: the first blow only rocks them, the second breaks them, and they stop her until then.
func _casks() -> void:
	print("---- barrels and crates")
	var from := Node3D.new()
	add_child(from)
	from.global_position = Vector3(60, 0, 341.5)
	WorldProps.barrel(land, 60.0, 340.0)
	var barrel: Breakable = _breakables().back()
	var w := _dummy(Vector3(60.0, 0.1, 337.0))
	w.walk = Vector3(0, 0, 4.0)
	await _frames(100)
	check("a barrel stops her", w.global_position.z < 340.0, "z %.2f" % w.global_position.z)
	barrel.take_hit(from, 1)
	await _frames(20)
	check("one blow knocks chips off a barrel and leaves it standing", is_instance_valid(barrel) and not barrel.broken and absf(barrel.rotation.x) + absf(barrel.rotation.z) < 0.12)
	barrel.take_hit(from, 1)
	await _frames(3)
	var bursts := 0
	var bits := 0
	for c in land.get_children():
		if c is WorldBreak:
			bursts += 1
			bits += (c as WorldBreak)._bits.size()
	check("the second breaks it into staves and hoops", not is_instance_valid(barrel) and bits >= 12, "%d pieces" % bits)
	await _frames(100)
	check("and she can walk where it stood", w.global_position.z > 341.0, "z %.2f" % w.global_position.z)
	w.queue_free()
	WorldProps.crates(land, 70.0, 340.0, 3)
	var crate: Breakable = _breakables().back()
	crate.take_hit(from, 1)
	crate.take_hit(from, 1)
	await _frames(3)
	check("a stack of crates breaks in two blows", not is_instance_valid(crate))
	# a crate standing on another comes down with it
	var low := Breakable.stand(land, Vector3(80, 0, 340), 0.3, "crate", Vector3.ONE)
	WorldProps.collider(low, Vector3.ONE, Vector3(0, 0.5, 0))
	var high := Breakable.stand(land, Vector3(80.2, 1.0, 340.1), 0.7, "crate", Vector3.ONE * 0.7)
	var apart := Breakable.stand(land, Vector3(83.0, 0, 340), 0.0, "crate", Vector3.ONE)
	low.take_hit(from, 2)
	await _frames(3)
	check("a crate that stood on a broken one comes down with it, one beside it stands", not is_instance_valid(low) and not is_instance_valid(high) and is_instance_valid(apart))
	apart.queue_free()
	var before: int = _drops()
	for k in 60:
		WorldProps.barrel(land, 100.0 + k * 3.0, 340.0)
	for b: Breakable in _breakables():
		b.take_hit(from, 2)
	await _frames(45)
	var found: int = _drops() - before
	check("sixty barrels: now and then something was in one (about three in ten)", found >= 6 and found <= 34, "%d finds" % found)
	await _frames(120)
	var left := 0
	for c in land.get_children():
		if c is WorldBreak:
			left += 1
	check("the pieces are cleared away", left == 0, "%d left" % left)
	from.queue_free()


func _chests() -> void:
	print("---- chests")
	GameState.clear_all_messages()
	var chest := Chest.new("test_trinket", "You found a TEST TRINKET.")
	add_child(chest)
	var got := [0]
	chest.opened.connect(func() -> void: got[0] += 1)
	check("a new chest is shut and can be opened", not chest.taken and chest._inter.enabled and chest._inter.prompt == "Open the chest" and is_zero_approx(chest._lid.rotation.x))
	chest._inter.action.call()
	await _frames(60)
	check("opening it gives the item, says so, and emits `opened` once", GameState.has_item("test_trinket") and got[0] == 1 and chest.taken and not chest._inter.enabled and GameState.message_text.contains("TEST TRINKET"), "item %s, opened x%d, message '%s'" % [GameState.has_item("test_trinket"), got[0], GameState.message_text.left(24)])
	check("the lid swings back on its hinge", absf(chest._lid.rotation.x - Chest.OPEN_ANGLE) < 0.05, "lid at %.2f rad" % chest._lid.rotation.x)
	chest.open()
	check("it cannot be opened twice", got[0] == 1)
	# the model: a hollow box (nothing fills the inside) with a dark lining
	var inside := 0
	var dark := 0
	for c in chest.get_children():
		if c is MeshInstance3D:
			var mi := c as MeshInstance3D
			var box: AABB = mi.transform * mi.mesh.get_aabb()
			if mi.material_override is StandardMaterial3D:
				dark += 1
			elif box.has_point(Vector3(0, 0.3, 0)):
				inside += 1
	check("the box is hollow: no part of the model passes through the middle of it, and it has a dark lining", inside == 0 and dark == 1, "%d solid parts through the middle, %d lining" % [inside, dark])
	var again := Chest.new("test_trinket", "x")
	add_child(again)
	check("a chest whose item she already has stands open and empty", again.taken and not again._inter.enabled and absf(again._lid.rotation.x - Chest.OPEN_ANGLE) < 0.01)
	var plain := Chest.new("", "A purse.")
	add_child(plain)
	plain.set_opened()
	check("set_opened shows a chest as left open on an earlier visit", plain.taken and not plain._inter.enabled)
	GameState.clear_all_messages()


## What the new colliders cost: the scatter the field had when this was written (110 trees + 26 Nestwood giants,
## 70 rocks, 120 bushes) with a body running through it, timed with every canopy and bush shape switched
## off and on, turn and turn about.
func _perf() -> void:
	seed(5)
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	for k in 110:
		land.tree(rng.randf_range(-150, 150), rng.randf_range(-150, 150), rng.randf_range(0.8, 1.5))
	for k in 26:
		land.tree(rng.randf_range(92, 150), rng.randf_range(92, 150), rng.randf_range(2.4, 3.4))
	for k in 70:
		land.rock(rng.randf_range(-150, 150), rng.randf_range(-150, 150), rng.randf_range(0.4, 1.8))
	for k in 120:
		land.bush(rng.randf_range(-150, 150), rng.randf_range(-150, 150))
	var extra: Array[CollisionShape3D] = []
	var total := 0
	for b in land.get_children():
		if not (b is StaticBody3D):
			continue
		var is_tree: bool = b.get_child_count() > 6
		for c in b.get_children():
			if c is CollisionShape3D:
				total += 1
				# what was not there before: the canopy spheres, and every bush collider
				if (is_tree and (c as CollisionShape3D).shape is SphereShape3D) or (not is_tree and b.get_child(0) is MeshInstance3D and ((b.get_child(0) as MeshInstance3D).mesh in land._bush_meshes)):
					extra.append(c)
	var runner := _dummy(Vector3(-140, 0.1, -140))
	runner.walk = Vector3(5.5, 0, 5.5).normalized() * 5.5
	await _frames(30)
	var samples: Array = [[], []]
	for round_i in 60:
		for mode in 2:
			for c in extra:
				c.disabled = mode == 0
			runner.global_position = Vector3(-140 + (round_i % 10) * 4.0, 0.1, -140 + (round_i % 10) * 9.0)
			await _frames(3)
			for i in 30:
				await get_tree().physics_frame
				(samples[mode] as Array).append(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0)
	var med: Array[float] = [0.0, 0.0]
	for mode in 2:
		(samples[mode] as Array).sort()
		med[mode] = (samples[mode] as Array)[(samples[mode] as Array).size() / 2]
	print("PERF  %d collision shapes in all, %d of them new (canopies and bushes)" % [total, extra.size()])
	print("PERF  physics step (median of %d frames each) with the new colliders OFF: %.4f ms   ON: %.4f ms   (difference %+.4f ms a frame)" % [(samples[0] as Array).size(), med[0], med[1], med[1] - med[0]])
