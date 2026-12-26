class_name RoomsChart
extends RefCounted
## The rooms she has seen, for places with no open ground to draw: dungeons, cellars, the insides of huts.
##
## Nothing has to be told to it. From where she stands it feels its way outward a metre at a time - a short ray sideways for a
## wall, a short ray down for a floor - and marks what it reaches. A shut door stops it, so a room is only drawn once she could
## have looked into it. A few rays a tick; what has been seen is kept with the save.

const SIZE := 512                  # squares (metres) a side, the middle one at the area's origin
const HALF := 256
const STOREY := 6.0
const REACH := 17.0                # how far she sees
const RAYS := 44                   # squares looked at in one tick, at most

var levels: Dictionary = {}        # storey -> PackedByteArray (255 floor)
var texs: Dictionary = {}          # storey -> ImageTexture
var _dirty: Dictionary = {}
var _edge: Array = []              # squares to look out from: [x, z, height of the floor]
var _done: Dictionary = {}         # squares looked out from since she last moved on
var _from := Vector3(INF, 0, 0)
var _put := 0.0
var _blank: ImageTexture
var count := 0


static func storey(y: float) -> int:
	return floori((y + 2.0) / STOREY)


func _init() -> void:
	var img := Image.create(4, 4, false, Image.FORMAT_L8)
	_blank = ImageTexture.create_from_image(img)


func has_seen(x: float, z: float, y: float) -> bool:
	var lv: int = storey(y)
	var ix: int = floori(x) + HALF
	var iz: int = floori(z) + HALF
	if not levels.has(lv) or ix < 0 or iz < 0 or ix >= SIZE or iz >= SIZE:
		return false
	return (levels[lv] as PackedByteArray)[iz * SIZE + ix] > 0


## One physics tick's worth of looking.
func look(space: PhysicsDirectSpaceState3D, her: Vector3, skip: Array[RID]) -> void:
	if her.distance_squared_to(_from) > 4.0:
		# she has moved: start again from where she is (what is already drawn stays drawn)
		var q := PhysicsRayQueryParameters3D.create(her + Vector3(0, 0.9, 0), her - Vector3(0, 2.2, 0), 1, skip)
		var hit: Dictionary = space.intersect_ray(q)
		if hit.is_empty():
			return
		_from = her
		_edge = [[floori(her.x), floori(her.z), (hit["position"] as Vector3).y]]
		_done = {Vector2i(floori(her.x), floori(her.z)): true}
		_mark(floori(her.x), floori(her.z), (hit["position"] as Vector3).y)
	var n := 0
	var side := PhysicsRayQueryParameters3D.new()
	side.collision_mask = 1
	side.exclude = skip
	var down := PhysicsRayQueryParameters3D.new()
	down.collision_mask = 1
	down.exclude = skip
	while n < RAYS and not _edge.is_empty():
		var c: Array = _edge.pop_front()
		var a := Vector3(float(c[0]) + 0.5, float(c[2]) + 0.95, float(c[1]) + 0.5)
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var k := Vector2i(int(c[0]) + d.x, int(c[1]) + d.y)
			if _done.has(k):
				continue
			var b := Vector3(k.x + 0.5, a.y, k.y + 0.5)
			if Vector2(b.x - her.x, b.z - her.z).length_squared() > REACH * REACH:
				continue
			n += 1
			side.from = a
			side.to = b
			var wall: Dictionary = space.intersect_ray(side)
			if not wall.is_empty() and not wall["collider"] is CharacterBody3D:
				continue
			_done[k] = true
			down.from = b + Vector3(0, 0.55, 0)
			down.to = b - Vector3(0, 3.2, 0)
			var floor_: Dictionary = space.intersect_ray(down)
			if floor_.is_empty():
				continue
			var y: float = (floor_["position"] as Vector3).y
			_mark(k.x, k.y, y)
			_edge.append([k.x, k.y, y])


func _mark(x: int, z: int, y: float) -> void:
	var ix: int = x + HALF
	var iz: int = z + HALF
	if ix < 0 or iz < 0 or ix >= SIZE or iz >= SIZE:
		return
	var lv: int = storey(y)
	if not levels.has(lv):
		var fresh := PackedByteArray()
		fresh.resize(SIZE * SIZE)
		levels[lv] = fresh
	if (levels[lv] as PackedByteArray)[iz * SIZE + ix] == 0:
		levels[lv][iz * SIZE + ix] = 255
		_dirty[lv] = true
		count += 1


## Puts what is new into the pictures, a few times a second.
func refresh(delta: float) -> void:
	_put -= delta
	if _put > 0.0 or _dirty.is_empty():
		return
	_put = 0.2
	for lv: int in _dirty:
		var img := Image.create_from_data(SIZE, SIZE, false, Image.FORMAT_L8, levels[lv])
		if texs.has(lv):
			(texs[lv] as ImageTexture).update(img)
		else:
			texs[lv] = ImageTexture.create_from_image(img)
	_dirty.clear()


func picture(lv: int) -> ImageTexture:
	return texs.get(lv, _blank)


## Small enough to go in the save: each storey squeezed, as text.
func pack() -> Dictionary:
	var out := {}
	for lv: int in levels:
		out[str(lv)] = Marshalls.raw_to_base64((levels[lv] as PackedByteArray).compress(FileAccess.COMPRESSION_DEFLATE))
	return out


func unpack(d: Dictionary) -> void:
	for k: String in d:
		var raw: PackedByteArray = Marshalls.base64_to_raw(str(d[k])).decompress(SIZE * SIZE, FileAccess.COMPRESSION_DEFLATE)
		if raw.size() != SIZE * SIZE:
			continue
		levels[int(k)] = raw
		_dirty[int(k)] = true
		count += SIZE * SIZE - raw.count(0)
