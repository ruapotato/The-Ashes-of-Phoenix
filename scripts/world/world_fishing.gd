class_name WorldFishing
extends Node3D
## A fishing spot. With Old Tolle's rod: cast (E), wait for the bobber to duck under, and pull (E) while it is down.
## Too early scares the fish; too late and it is gone.

signal caught(size: float)

var state := "idle"            # idle, waiting, bite
var bobber_at := Vector3.ZERO  # local position of the float on the water
var _timer := 0.0
var _bobber: Node3D
var _line: MeshInstance3D
var _inter: Interactable
var _t := 0.0


func _init(p_bobber_at: Vector3) -> void:
	bobber_at = p_bobber_at
	_bobber = Node3D.new()
	_bobber.position = bobber_at
	_bobber.visible = false
	add_child(_bobber)
	WorldProps.part(_bobber, WorldProps.ball(), Mats.toon(Color(0.9, 0.2, 0.15), {"outline": 0.008}), Vector3(0, 0.05, 0), Vector3(0.09, 0.11, 0.09))
	WorldProps.part(_bobber, WorldProps.ball(), Mats.toon(Color(0.96, 0.95, 0.9), {"outline": 0.008}), Vector3(0, -0.02, 0), Vector3(0.085, 0.07, 0.085))
	_line = WorldProps.part(self, MeshKit.tube(PackedVector3Array([Vector3(0, 1.6, 0), (bobber_at + Vector3(0, 1.4, 0)) * 0.5, bobber_at]), [0.008, 0.008, 0.008], 4), WorldProps.mat("rope"))
	_line.visible = false
	_inter = Interactable.new("Cast a line", 2.4, use)
	_inter.position = Vector3(0, 1.0, 0)
	add_child(_inter)


## The one button: cast, or pull.
func use() -> void:
	match state:
		"idle":
			if not GameState.flag("has_rod"):
				GameState.show_message("The old dock. Something silver turns over, out in the deep water.\n\nYou would need a rod. Old Tolle in Hearthvale used to fish here.")
				return
			state = "waiting"
			_timer = randf_range(2.2, 5.0)
			_bobber.visible = true
			_line.visible = true
			_inter.prompt = "Pull!"
			Sfx.play("splash", -16.0, 1.6)
			GameState.set_banner("Fishing...  pull ({interact}) when the float goes under")
		"waiting":
			_reset()
			GameState.show_message("Too soon. Whatever was nosing at the hook is gone with a flick.")
		"bite":
			var size: float = snappedf(randf_range(0.8, 3.4) + (1.5 if GameState.is_night() else 0.0), 0.1)
			_reset()
			GameState.flags["fish"] = int(GameState.flags.get("fish", 0)) + 1
			GameState.flags["fish_best"] = maxf(float(GameState.flags.get("fish_best", 0.0)), size)
			Sfx.play("splash", -8.0, 0.9)
			Sfx.play("item", -10.0, 1.3)
			GameState.changed.emit()
			GameState.show_message("You caught a MIRRORMERE SILVERFIN - %.1f spans long!\n\nIt looks at you as if it knows you from somewhere." % size)
			caught.emit(size)


func _reset() -> void:
	state = "idle"
	_bobber.visible = false
	_line.visible = false
	_inter.prompt = "Cast a line"
	GameState.set_banner("")


func _process(delta: float) -> void:
	_t += delta
	if state == "idle":
		return
	var ember: Node3D = get_tree().get_first_node_in_group("player")
	if ember and ember.global_position.distance_to(global_position) > 4.5:
		_reset()
		return
	_bobber.position = bobber_at + Vector3(0, sin(_t * 2.0) * 0.02 - (0.16 if state == "bite" else 0.0), 0)
	_timer -= delta
	if state == "waiting" and _timer <= 0.0:
		state = "bite"
		_timer = 1.1
		Sfx.play("bite", -6.0)
		GameState.set_banner("!!  PULL  !!")
	elif state == "bite" and _timer <= 0.0:
		_reset()
		GameState.show_message("The float pops back up. It got away.")
