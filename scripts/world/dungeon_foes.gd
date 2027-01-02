class_name DungeonFoes
extends RefCounted
## The foes a dungeon's rooms may hold besides cinderlings and moths, made in one place so that every dungeon's list
## of who is in a room can name them the same way (SanctumKit._foe, Shrine._spawn, Forge._spawn, HeartwoodKit._spawn).
## Each asks something of its own: go round it, creep up on it, take the shield to it, stand where it cannot reach.
##   var list: Array = DungeonFoes.make("doorman", parent, at)       # [] if the kind is not one of these
## Twiglings come three to a coal, so what comes back is always a list.

## How far a hark will follow her from its home indoors: its own room, and not the next (its 26 m is for open country).
const HARK_LEASH := 10.2


static func knows(kind: String) -> bool:
	return kind in ["doorman", "huffer", "hark", "gloam", "sinker", "skimmer", "blinker", "lodger", "jar", "kettle", "boot",
		"dropnest", "twigs", "spitter", "thornback"]


static func make(kind: String, parent: Node3D, at: Vector3) -> Array:
	var e: Node3D
	match kind:
		"doorman":
			e = FoeDoorman.new()
		"huffer":
			e = FoeHuffer.new()
		"hark":
			var h := FoeHark.new()
			h.leash = HARK_LEASH
			e = h
		"gloam":
			e = FoeGloam.new(true)
		"sinker":
			e = FoeSinker.new()
		"skimmer":
			var s := FoeSkimmer.new()
			s.roam = 5.0
			e = s
		"blinker":
			e = ShoreFoeBlinker.new(1.8)
		"lodger":
			e = ShoreFoeLodger.new(0)
		"boot":
			e = ShoreFoeLodger.new(1)
		"kettle":
			e = ShoreFoeLodger.new(2)
		"jar":
			e = ShoreFoeLodger.new(3)
		"dropnest":
			e = FoeDropnest.new(5.5)
		"twigs":
			var out: Array = []
			out.append_array(FoeTwigling.pack(parent, at, 3))
			return out
		"spitter":
			e = ForgeSpitter.new()
		"thornback":
			e = WorldThornback.new()
		_:
			return []
	e.position = at
	parent.add_child(e)
	return [e]


## The short names the shared kit's and the Forge's lists use.
const SHORT := {"D": "doorman", "u": "huffer", "h": "hark", "g": "gloam", "d": "dropnest", "t": "twigs", "s": "spitter"}

static var _warmed: Dictionary = {}


## Puts each kind of foe through the making once, out of sight, as the place is built, so that its shapes are cut
## before the first of them is met: a room that fills as she comes near must not stop the game while a huffer is
## sewn together (70 ms, the first time). What has been made once this run costs nothing more.
static func warm(kinds: Array, parent: Node3D) -> void:
	for k0: String in kinds:
		var k: String = SHORT.get(k0, k0)
		if _warmed.has(k) or not knows(k):
			continue
		_warmed[k] = true
		for e: Variant in make(k, parent, Vector3(0, -500, 0)):
			if e is FoeTwigling and (e as FoeTwigling).pack_ != null and is_instance_valid((e as FoeTwigling).pack_.coal):
				(e as FoeTwigling).pack_.coal.queue_free()
			(e as Node).queue_free()
