class_name SunreachRun
extends Node3D
## Nettie's bet: seven red ribbons tied to seven chimneys on the Steps, and all of them to be fetched without once
## touching the street. She may jump, hang, climb and glide; there is no clock. Begins with the first roof she lands on.

const CHIMNEYS: Array[String] = ["t2b", "t2c", "t2e", "t2f", "t1e", "t1c", "t1b"]

signal over(won: bool)

var running := false
var on_roof := false                # has stood on a roof since it began
var got := 0
var ribbons: Array[Node3D] = []
var _t := 0.0


func _init(city: SunreachCity) -> void:
	name = "Run"
	for id in CHIMNEYS:
		var b: StaticBody3D = city.tops[id]
		var top: Vector3 = b.get_meta("chimney")
		var r := Node3D.new()
		r.position = b.transform * (top - Vector3(0, 0.95, 0))
		r.rotation.y = b.rotation.y
		r.visible = false
		WorldProps.part(r, MeshKit.ring(0.56, 0.52, Vector2(0.05, 0.12), 20), SunreachBuild.mat("d8402c"))
		for s: float in [-1.0, 1.0]:
			var tail := MeshKit.bezier(Vector3(0, 0, 0.5), Vector3(s * 0.2, 0.05, 0.75), Vector3(s * 0.35, -0.3, 0.8), Vector3(s * 0.45, -0.7, 0.72), 8)
			WorldProps.part(r, MeshKit.tube(tail, MeshKit.taper(9, Vector2(0.09, 0.012), Vector2(0.13, 0.012), 0.4, 0.05), 6), SunreachBuild.mat("d8402c"))
			WorldProps.part(r, MeshKit.ring(0.16, 0.10, Vector2(0.05, 0.03), 12), SunreachBuild.mat("d8402c"), Vector3(s * 0.17, 0.05, 0.6), Vector3.ONE, Vector3(PI * 0.5, 0, s * 0.4))
		add_child(r)
		ribbons.append(r)


func start() -> void:
	running = true
	on_roof = false
	got = 0
	for r in ribbons:
		r.visible = true
	_say()


func stop(won: bool) -> void:
	running = false
	for r in ribbons:
		r.visible = false
	GameState.set_banner("")
	over.emit(won)


func _say() -> void:
	GameState.set_banner("Ribbons: %d of %d" % [got, ribbons.size()])


## The street, or a roof? "" while she is in the air.
func _under(ember: EmberPlayer) -> String:
	if not ember.is_on_floor():
		return ""
	var q := PhysicsRayQueryParameters3D.create(ember.global_position + Vector3(0, 0.4, 0), ember.global_position - Vector3(0, 0.6, 0), 1, [ember.get_rid()])
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty():
		return ""
	return "roof" if (hit["collider"] as Object).has_meta("roof") else "street"


func _physics_process(delta: float) -> void:
	if not running:
		return
	_t += delta
	var ember := get_tree().get_first_node_in_group("player") as EmberPlayer
	if ember == null:
		return
	for r in ribbons:
		r.rotation.z = 0.03 * sin(_t * 3.0 + r.position.x)
		if r.visible and r.global_position.distance_to(ember.global_position + Vector3(0, 0.8, 0)) < 1.7:
			r.visible = false
			got += 1
			Sfx.play("wisp", -8.0, 1.0 + got * 0.08)
			_say()
			if got == ribbons.size():
				stop(true)
				return
	match _under(ember):
		"roof":
			on_roof = true
		"street":
			if on_roof or got > 0:
				stop(false)
	if ember.global_position.length() < 50.0:            # she has gone off to do something else
		stop(false)
