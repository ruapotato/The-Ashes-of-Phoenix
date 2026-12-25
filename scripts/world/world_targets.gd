class_name WorldTargets
extends Node3D
## Barker Quill's shooting gallery: painted targets on swinging arms. Hit them all with the wand before the bell.
## Blows from closer than the rail do not count.

signal finished(won: bool)

class Target:
	extends StaticBody3D
	var game: WorldTargets
	var up := false
	var arm: Node3D
	var base := Vector3.ZERO
	var swing := 0.0

	func take_hit(from: Node3D, _dmg: int) -> void:
		game.hit(self, from)

var targets: Array[Target] = []
var running := false
var time_left := 0.0
var time_limit := 45.0
var score := 0
var min_range := 4.0
var _t := 0.0


## `spots`: positions local to this node; targets face local -Z (toward the shooter standing at negative z).
func _init(spots: Array[Vector3]) -> void:
	var face := Mats.toon(Color(0.95, 0.93, 0.86), {"outline": 0.012})
	var red := Mats.toon(Color(0.85, 0.18, 0.12), {"outline": 0.0, "emission": Color(0.3, 0.05, 0.0)})
	for i in spots.size():
		var t := Target.new()
		t.game = self
		t.base = spots[i]
		t.position = spots[i]
		t.swing = 0.0 if i % 3 == 0 else (0.8 + 0.25 * (i % 4))
		t.arm = Node3D.new()
		t.add_child(t.arm)
		WorldProps.part(t.arm, WorldProps.mesh("target_post", func() -> Mesh: return MeshKit.column([[-1.4, 0.04, 0.04], [0.0, 0.04, 0.04]], 5)), WorldProps.mat("wood"))
		WorldProps.part(t.arm, WorldProps.mesh("target_disc", func() -> Mesh: return MeshKit.column([[-0.04, 0.42, 0.42], [0.04, 0.42, 0.42]], 18)), face, Vector3.ZERO, Vector3.ONE, Vector3(PI / 2.0, 0, 0))
		WorldProps.part(t.arm, WorldProps.mesh("target_ring", func() -> Mesh: return MeshKit.ring(0.3, 0.3, Vector2(0.05, 0.02), 18, 4)), red, Vector3(0, 0, -0.05), Vector3.ONE, Vector3(PI / 2.0, 0, 0))
		WorldProps.part(t.arm, WorldProps.ball(), red, Vector3(0, 0, -0.05), Vector3(0.1, 0.1, 0.02))
		var cs := CollisionShape3D.new()
		var sh := SphereShape3D.new()
		sh.radius = 0.46
		cs.shape = sh
		t.add_child(cs)
		add_child(t)
		targets.append(t)
		_set_up(t, false)


func _set_up(t: Target, v: bool) -> void:
	t.up = v
	t.arm.rotation.x = 0.0 if v else -1.45
	(t.get_child(1) as CollisionShape3D).set_deferred("disabled", not v)


func start() -> void:
	running = true
	score = 0
	time_left = time_limit
	for t in targets:
		_set_up(t, true)
	Sfx.play("bell", -12.0, 1.6)


func hit(t: Target, from: Node3D) -> void:
	if not running or not t.up:
		return
	if from and from.global_position.distance_to(t.global_position) < min_range:
		GameState.toast("Behind the rail! Sparks only!")
		return
	_set_up(t, false)
	score += 1
	Sfx.play("pop", -6.0, 1.0 + score * 0.05)
	if score >= targets.size():
		stop(true)


func stop(won: bool) -> void:
	running = false
	GameState.set_banner("")
	for t in targets:
		_set_up(t, false)
	finished.emit(won)


func _physics_process(delta: float) -> void:
	_t += delta
	for i in targets.size():
		var t: Target = targets[i]
		if t.swing > 0.0:
			t.position = t.base + Vector3(sin(_t * t.swing + i) * 1.1, 0, 0)
	if not running:
		return
	if GameState.message_text == "":
		time_left -= delta
	GameState.set_banner("Sparks at the Fair   %d of %d   %.0f s" % [score, targets.size(), maxf(0.0, time_left)])
	if time_left <= 0.0:
		stop(false)
