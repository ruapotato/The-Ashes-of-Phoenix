class_name CageBlows
extends RefCounted
## For the tests and the bots: she breaks the cage beside her with real swings of the sword.

## The cage within `reach` of her that still holds a bird, or null.
static func near(ember: EmberPlayer, reach: float = 3.0) -> CagedPhoenix:
	var best: CagedPhoenix = null
	for n in ember.get_tree().get_nodes_in_group("flare_target"):
		var c := n as CagedPhoenix
		if c != null and c.hp > 0 and c.global_position.distance_to(ember.global_position) < reach:
			reach = c.global_position.distance_to(ember.global_position)
			best = c
	return best


## Steps up to it, swings until it breaks, and waits for the shard. True when the bird is out.
static func smash(ember: EmberPlayer) -> bool:
	var tree: SceneTree = ember.get_tree()
	var c: CagedPhoenix = near(ember)
	if c == null:
		print("     no cage beside her at %s" % ember.global_position)
		return false
	var had: bool = GameState.has_item("emberblade")
	GameState.items["emberblade"] = true
	var to: Vector3 = c.global_position - ember.global_position
	to.y = 0.0
	if to.length() > 1.5 and c._barred(ember.global_position) == false:
		ember.global_position += to.normalized() * (to.length() - 1.5)
	for k in 8:
		if c.hp <= 0:
			break
		ember.rotation.y = atan2(to.x, to.z)
		Input.action_press("attack")
		await tree.physics_frame
		await tree.physics_frame
		Input.action_release("attack")
		for i in 32:
			await tree.physics_frame
	var broke: bool = c.hp <= 0
	for i in 700:
		if not is_instance_valid(c) or c._thanked:
			break
		await tree.process_frame
	if is_instance_valid(c) and is_instance_valid(c.shard) and c.shard.global_position.distance_to(ember.global_position) < 3.0:
		c.shard.take()         # (two steps away; test_things walks up to one)
	if not broke or not GameState.flag("freed_" + c.id):
		print("     cage: hp %d, out %.2f, thanked %s, paused %s, says '%s', her at %s, it at %s, facing %.2f" % [c.hp, c._out, c._thanked, tree.paused, GameState.message_text.left(30), ember.global_position, c.global_position, ember.rotation.y])
	if not had:
		GameState.items.erase("emberblade")
	return broke and GameState.flag("freed_" + c.id)
