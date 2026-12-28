class_name GrassLots
extends RefCounted
## How the dice lie at the start of each patch of grass (Outdoor.build_grass), so that all the patches can be sown at once.
## Where the ground has been changed since, these no longer fit: the grass is then sown one patch after another, which is
## slower the first time in a run and just as right. `tools/bake_grass.tscn` writes them anew (assets/grass_lots.bin).

const FILE := "res://assets/grass_lots.bin"
static var _lots: Dictionary = {}
static var _read := false


static func starts(key: String) -> PackedInt64Array:
	if not _read:
		_read = true
		var f := FileAccess.open(FILE, FileAccess.READ)
		if f != null:
			var got: Variant = f.get_var()
			if got is Dictionary:
				_lots.merge(got)
	return _lots.get(key, PackedInt64Array())


static func keep(key: String, now: PackedInt64Array) -> void:
	_lots[key] = now


static func save() -> void:
	var f := FileAccess.open(FILE, FileAccess.WRITE)
	f.store_var(_lots)
