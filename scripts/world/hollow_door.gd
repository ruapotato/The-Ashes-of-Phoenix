class_name HollowDoor
extends Node3D
## A root of the Roost that has split, once the Under-Stair is done, and what the village makes of it. To add it:
##     add_child(HollowDoor.new(self))        at the end of Village._init(), after WorldVillage
## It is nothing at all until GameState.flag("understair_done"). It stands on the south-east side of the tree, between
## two of its roots, clear of the paths, the fungus stair, the well and everybody's rounds.

const AT := Vector2(5.0, -5.6)               # where the split is
const YAW := 0.85                            # which way it opens

var v: Village
var door: Interactable
var people: Array[Villager] = []
var _light: OmniLight3D
var _t := 0.0


func _init(village: Village = null) -> void:
	v = village
	name = "HollowDoor"
	if v == null or not GameState.flag("understair_done"):
		return
	var base: Vector3 = v.ground(AT.x, AT.y)
	var bark := v._trunk_mat
	var hold := Node3D.new()
	hold.position = base
	hold.rotation.y = YAW
	add_child(hold)
	var dark := Mats.toon(Color(0.012, 0.012, 0.018), {"outline": 0.0, "rim": 0.0})
	var ash := Mats.toon(Color(0.44, 0.44, 0.47), {"outline": 0.0, "grain": 0.5, "grain_scale": 5.0, "double_sided": true})
	# the root it was, coming down off the trunk, and the way it has opened: two lips of it, and the dark between
	WorldProps.part(hold, MeshKit.tube(PackedVector3Array([Vector3(-0.1, 3.4, -3.3), Vector3(0, 2.75, -2.2), Vector3(0.05, 2.15, -1.1), Vector3(0, 1.98, -0.25), Vector3(0.02, 1.55, 0.35)]), [0.62, 0.72, 0.66, 0.42, 0.10], 12), bark)
	for sx: float in [-1.0, 1.0]:
		WorldProps.part(hold, MeshKit.tube(PackedVector3Array([Vector3(sx * 0.55, 2.35, -1.7), Vector3(sx * 0.92, 1.75, -0.7), Vector3(sx * 1.02, 0.95, 0.10), Vector3(sx * 1.10, 0.30, 0.75), Vector3(sx * 1.45, -0.25, 1.70)]), [0.55, 0.52, 0.46, 0.40, 0.16], 11), bark)
		WorldProps.part(hold, MeshKit.tube(PackedVector3Array([Vector3(sx * 1.05, 1.5, -1.4), Vector3(sx * 1.55, 0.75, -0.8), Vector3(sx * 2.10, 0.12, -0.2), Vector3(sx * 2.75, -0.30, 0.25)]), [0.46, 0.38, 0.27, 0.08], 10), bark)
		for k in 4:      # splinters along the lips of it
			var y: float = 0.45 + k * 0.38
			WorldProps.part(hold, MeshKit.tube(PackedVector3Array([Vector3(sx * 0.82, y, 0.22 - k * 0.22), Vector3(sx * 0.62, y + 0.05, 0.28 - k * 0.22), Vector3(sx * (0.40 + 0.06 * k), y - 0.05, 0.26 - k * 0.22)]), [0.10, 0.06, 0.006], 6), v._timber)
	WorldProps.part(hold, MeshKit.blob(4, 0.06, 1.2), dark, Vector3(0, 0.80, -0.62), Vector3(0.92, 1.18, 0.62))
	WorldProps.part(hold, MeshKit.blob(9, 0.20, 1.5, 0.6), ash, Vector3(0, 0.0, 0.42), Vector3(0.95, 0.13, 0.75))
	WorldProps.part(hold, MeshKit.blob(2, 0.24, 1.6, 0.6), ash, Vector3(0.5, 0.0, 1.35), Vector3(0.55, 0.06, 0.50))
	var body := v.solid(base)
	body.rotation.y = YAW
	WorldProps.collider(body, Vector3(1.0, 2.2, 2.4), Vector3(-1.15, 1.1, -0.6), Vector3(0, 0.12, 0))
	WorldProps.collider(body, Vector3(1.0, 2.2, 2.4), Vector3(1.15, 1.1, -0.6), Vector3(0, -0.12, 0))
	WorldProps.collider(body, Vector3(2.0, 2.4, 0.6), Vector3(0, 1.2, -0.95))
	_light = OmniLight3D.new()
	_light.light_color = Color(0.56, 0.66, 1.0)
	_light.light_energy = 1.1
	_light.omni_range = 4.5
	_light.position = Vector3(0, 0.9, 0.5)
	hold.add_child(_light)
	# ash that comes up out of it, slowly, on a morning with no wind
	var p: CPUParticles3D = FoeKit.motes(Color(0.72, 0.73, 0.80, 0.8), 26, 0.5, 0.06, 4.0)
	p.position = Vector3(0, 0.7, 0.1)
	p.gravity = Vector3(0, 0.16, 0)
	p.emission_sphere_radius = 0.5
	p.ready.connect(func() -> void: p.emitting = true)
	hold.add_child(p)
	door = Interactable.new("Go down into the split", 2.2, _go_down)
	door.position = Vector3(0, 0.9, 0.75)
	hold.add_child(door)
	_company(base)


func _go_down() -> void:
	if not GameState.flag("hollow_met"):
		GameState.flags["hollow_met"] = true
		for s: String in ["Cold air comes up out of the split in the tree. It smells of old fires.\n\nAll the phoenixes have moved to the far side of the tree.", "Flick: \"It's under our tree, Ember. It was here the whole time, and we never knew.\"\n\nHe holds on tight to your hair.\n\nFlick: \"Let's go now, quickly, before I get too scared.\""]:
			GameState.show_message(s)
		return
	var hold := door.get_parent() as Node3D
	Threshold.enter(self, "thehollow", {"at": hold.to_global(Vector3(0, 0.1, 0.5)), "way": -hold.global_basis.z, "glow": Color(0.62, 0.70, 1.0), "power": 0.5, "deep": 1.0, "stand": 0.9, "sounds": [[0.0, "wisp", -7.0, 0.4], [0.3, "rustle", -10.0, 0.5]]})


## Who has come to look, and is not standing too close.
func _company(base: Vector3) -> void:
	var done := GameState.flag("game_done")
	var list: Array = [
		[Vector2(9.0, -1.0), {"robe": Color(0.34, 0.58, 0.38), "hair": Color(0.85, 0.55, 0.20), "apron": true, "basket": true}, "Bram: \"The chicks have gone quiet. They're all sitting in a row and looking at the floor. Maren is with them.\"" if not done else "Bram: \"The chicks started to cheep again at first light, all of them at once! It was the best sound I've ever heard.\""],
		[Vector2(10.4, -3.0), {"robe": Color(0.52, 0.44, 0.60), "hair": Color(0.70, 0.66, 0.62), "hat": "hood"}, "Granny Hesta: \"The tree has split along that old scar. My gran always told me that it would open one day. She said we should be kind when it did.\"" if not done else "Granny Hesta: \"I looked up at the sky this morning. I haven't done that for years, and I don't know why.\""]]
	(list[0] as Array)[1] = {"robe": Color(0.52, 0.40, 0.26), "hair": Color(0.60, 0.58, 0.55), "beard": true, "apron": true, "scale": 1.08}      # Bram, as he is at home (Interior)
	for e: Array in list:
		var at: Vector2 = e[0]
		var w := Villager.new(e[1], str(e[2]).split("\n---\n") as Array)
		w.position = v.ground(at.x, at.y)
		w.rotation.y = atan2(base.x - at.x, base.z - at.y)
		if done:
			w.set_meta("after_own", true)      # (what they say here is about this, and already new: see AfterWords)
		add_child(w)
		people.append(w)
	# the Elder has the rest of it. (He stands where he always stands: only what he says first is new.)
	for c in v.get_children():
		if c is Villager and Vector2((c as Villager).position.x, (c as Villager).position.z + 4.0).length() < 0.7:
			var cael := c as Villager
			var before: Callable = cael.lead
			cael.lead = func() -> String:
				if GameState.flag("game_done"):
					return "Elder Cael: \"I saw it, Ember. I've been getting up early every day for sixty years, just in case I might see it again.\"\n\nHe looks at your hair for a while.\n\n\"Well,\" he says, and he smiles. \"You must be hungry. Come and have some breakfast.\""
				if not GameState.flag("hollow_cael"):
					GameState.flags["hollow_cael"] = true
					GameState.show_message("Elder Cael: \"It went in the night. There was no wind. I heard one loud crack, and after that everything was quiet. Even the birds.\"")
					return "Elder Cael: \"I put my ear to the split. There is somebody down there, Ember. I don't think he's angry. I think he's very lonely.\""
				return before.call() if before.is_valid() and str(before.call()) != "" else "Elder Cael: \"I should have told you much more, and much sooner. I was afraid that you would go down there. And now you have to.\"\n\nHe buttons up your coat, and his hands are shaking.\n\n\"Please come back up,\" he says."


func _process(delta: float) -> void:
	_t += delta
	if _light:
		_light.light_energy = 1.1 + 0.35 * sin(_t * 0.9)
	# the birds keep to the other side of the tree
	if door != null and not GameState.flag("game_done") and int(_t * 4.0) != int((_t - delta) * 4.0):
		for b in get_tree().get_nodes_in_group("phoenix"):
			var n := b as TruePhoenix
			if n != null and n.global_position.distance_to(door.global_position) < 6.0:
				n._dir = HollowGirl.flat(n.global_position - door.global_position).normalized()
				n._timer = 1.0
