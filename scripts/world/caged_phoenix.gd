class_name CagedPhoenix
extends StaticBody3D
## A true phoenix trapped in a cinder-forged cage. Freeing it earns an ember shard - and Flick's thanks.

const THANKS: Array[String] = [
	"Flick: \"You saved my friend! That's Bramble. Thank you, thank you, thank you!\"",
	"Flick: \"That's another one of my friends! They'll be so happy at the Roost. Thanks, Ember!\"",
	"Flick: \"Thanks for saving my friends, Ember. You always help us.\"",
	"Flick: \"That's four of my friends now! You're really good at this. I hope we find the rest.\"",
]

const ALL_FREE := "Flick: \"Ember, that was the last cage! They're all free now! Let's go home to Hearthvale. I bet everybody is there already!\""

var id: String
var _bars: Array[Node3D] = []
var _bird: PhoenixModel
var _inter: Interactable
var _t := 0.0
var _far := false
var _look := 0.0


func _init(p_id: String) -> void:
	id = p_id
	if GameState.flags.get("freed_" + id, false):
		return
	var iron := Mats.toon(Color(0.20, 0.17, 0.18), {"outline": 0.01, "spec": 0.6, "emission": Color(0.12, 0.03, 0.0)})
	var base := MeshInstance3D.new()
	base.mesh = MeshKit.column([[0.0, 0.75, 0.75], [0.12, 0.70, 0.70]], 14)
	base.material_override = iron
	add_child(base)
	for k in 10:
		var a: float = TAU * k / 10.0
		var pivot := Node3D.new()
		add_child(pivot)
		var bar := MeshInstance3D.new()
		bar.mesh = MeshKit.tube(MeshKit.bezier(Vector3(sin(a) * 0.66, 0.1, cos(a) * 0.66), Vector3(sin(a) * 0.70, 0.7, cos(a) * 0.70), Vector3(sin(a) * 0.55, 1.2, cos(a) * 0.55), Vector3(0, 1.45, 0), 8), [0.03, 0.028, 0.028, 0.026, 0.026, 0.024, 0.024, 0.022, 0.03], 6)
		bar.material_override = iron
		pivot.add_child(bar)
		_bars.append(pivot)
	_bird = PhoenixModel.new()
	_bird.scale = Vector3.ONE * 0.9
	_bird.position.y = 0.12
	add_child(_bird)
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.75
	cyl.height = 1.5
	cs.shape = cyl
	cs.position.y = 0.75
	add_child(cs)
	_inter = Interactable.new("Break the cage open", 2.6, _free)
	_inter.position.y = 0.9
	add_child(_inter)


func _process(delta: float) -> void:
	if _bird and is_instance_valid(_bird):
		_t += delta
		# only fret when Ember is near enough to see it
		_look -= delta
		if _look <= 0.0:
			_look = 0.6
			var who: Node3D = get_tree().get_first_node_in_group("player")
			_far = who != null and _inter.enabled and who.global_position.distance_to(global_position) > 45.0
		if _far:
			return
		_bird.animate(delta, 0.6 if sin(_t * 3.0) > 0.4 else 0.0, 0.3 if _inter.enabled else 1.0)
		if _inter.enabled:
			_bird.rotation.y += delta * (1.5 if sin(_t * 1.3) > 0.0 else -1.5)


func _free() -> void:
	_inter.enabled = false
	GameState.flags["freed_" + id] = true
	Sfx.play("block", -6.0, 0.8)
	for b in _bars:
		create_tween().tween_property(b, "scale", Vector3(1.6, 0.02, 1.6), 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	var tw := create_tween()
	tw.tween_interval(0.4)
	tw.tween_property(_bird, "position", Vector3(1.5, 9.0, -3.0), 1.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(_bird, "scale", Vector3.ONE * 0.2, 1.6)
	tw.tween_callback(_bird.queue_free)
	var count: int = 0
	for k: String in GameState.flags:
		if k.begins_with("freed_"):
			count += 1
	GameState.show_message("The cage breaks open and falls to ash. The phoenix looks at you for a moment, then flies up into the sky.")
	GameState.show_message(THANKS[count - 1] if count <= THANKS.size() else (ALL_FREE if count == GameState.CAGES else THANKS[1 + count % 2]))
	GameState.add_shard()
