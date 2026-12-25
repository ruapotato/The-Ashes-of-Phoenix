class_name WorldHerding
extends Node3D
## Dalla's game: the loose true phoenixes must be shooed back into the pen. They run from Ember, so walk
## around behind them. Striking one is a very bad idea.

signal finished(won: bool)

var area: Node3D
var pen := Vector2.ZERO
var pen_radius := 3.6
var spawn_at: Array = []         # Vector2 spots where the loose birds start
var birds: Array[TruePhoenix] = []
var running := false
var time_left := 0.0
var time_limit := 75.0
var penned := 0


func _init(p_area: Node3D, p_pen: Vector2, p_radius: float, p_spawn: Array) -> void:
	area = p_area
	pen = p_pen
	pen_radius = p_radius
	spawn_at = p_spawn


func start() -> void:
	_clear()
	running = true
	time_left = time_limit
	for p: Vector2 in spawn_at:
		var b := TruePhoenix.new()
		b.herd = true
		b.position = Vector3(p.x, area.height_at(p.x, p.y) + 0.3, p.y)
		area.add_child(b)
		birds.append(b)
	Sfx.play("cluck", -8.0)


func _clear() -> void:
	for b in birds:
		if is_instance_valid(b):
			b.queue_free()
	birds.clear()


## A bird that gets well inside the pen settles there (it stops shying and stays put).
func count_penned() -> int:
	var n := 0
	for b in birds:
		if not is_instance_valid(b):
			continue
		if b.herd and Vector2(b.global_position.x - pen.x, b.global_position.z - pen.y).length() < pen_radius - 0.9:
			b.herd = false
			b.roam = 1.2
			b._home = Vector3(pen.x, b.global_position.y, pen.y)
			Sfx.play("cluck", -12.0, 1.3)
		if not b.herd:
			n += 1
	return n


func stop(won: bool) -> void:
	running = false
	GameState.set_banner("")
	if won:
		# they stay in the pen, content
		birds.clear()
	else:
		_clear()
	finished.emit(won)


func _physics_process(delta: float) -> void:
	if not running:
		return
	if GameState.message_text == "":
		time_left -= delta
	penned = count_penned()
	GameState.set_banner("Birds in the pen   %d of %d   %.0f s" % [penned, birds.size(), maxf(0.0, time_left)])
	if penned >= birds.size():
		stop(true)
	elif time_left <= 0.0:
		stop(false)
