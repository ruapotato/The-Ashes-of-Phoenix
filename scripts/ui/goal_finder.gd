class_name GoalFinder
extends RefCounted
## Knows where the story is going: which area holds the next step, where in it, and which way out of the area Ember
## is in leads there. The small map and the big one both ask it; Flick's hints (GameState.hint) follow the same order.
## Nothing is marked before she has found it herself: see known().
##
## Every area is laid out with north at -z, so a place's Vector2(x, z) can be put straight on a north-up map.

const NOWHERE := Vector2(INF, INF)

## Every way out of an area: {area: {area it leads to: where}}.
const LINKS := {
	"village": {"hollow": Vector2(0, -64), "field": Vector2(66, 0), "gorge": Vector2(32, -5.6), "afterhall": Vector2(0, -14.4), "barrow": Vector2(-3.2, 4.7), "smithy": Vector2(13.5, -11.7), "home": Vector2(-10.4, 12.1),
		"house_maren": Vector2(10.4, 3.0), "house_pip": Vector2(-15.8, -4.2), "house_tolle": Vector2(7.6, 26.7), "thehollow": Vector2(5.0, -5.6)},
	"hollow": {"village": Vector2(0, 72), "sanctum": Vector2(0, -36)},
	"field": {"village": Vector2(-462, 0), "town": Vector2(380, 0), "shrine": Vector2(18, 387), "pyre": Vector2(0, -388), "nestwood": Vector2(390, 390), "grounds": Vector2(-282, -262),
		"canyon": Vector2(255, -372), "ashlands": Vector2(-471, 300), "shore": Vector2(3.7, 368.6), "gorge": Vector2(-444.4, 19.2)},
	"town": {"field": Vector2(-63, 0), "understair": Vector2(-15, -30), "sr_star": Vector2(1.6, -94.4), "sr_foundry": Vector2(93.0, -8.0), "sr_inn": Vector2(12.8, 66.0), "sr_dyer": Vector2(-26.1, 95.5)},
	"nestwood": {"field": Vector2(-127, -127), "heartwood": Vector2(76, 76)},
	"grounds": {"field": Vector2(0, 107), "keep": Vector2(0, -61)},
	"canyon": {"field": Vector2(4, 141), "aerie": Vector2(0, -138)},
	"pyre": {"field": Vector2(8, 125), "forge": Vector2(0, -106), "mine": Vector2(-30, 34.5)},
	"shore": {"field": Vector2(0, -132), "seacave": Vector2(10, 88)},
	"ashlands": {"field": Vector2(112, -118), "glasshouse": Vector2(-8, -42)},
	"gorge": {"village": Vector2(-20, 33), "field": Vector2(22, 63)},
	"afterhall": {"village": Vector2(0, 9)},
	"home": {"village": Vector2(0, 4.6)}, "smithy": {"village": Vector2(0, 4.6)}, "house_maren": {"village": Vector2(0, 4.6)}, "house_pip": {"village": Vector2(0, 4.6)}, "house_tolle": {"village": Vector2(0, 4.6)},
	"sr_star": {"town": Vector2(0, 4.2)}, "sr_foundry": {"town": Vector2(0, 4.5)}, "sr_inn": {"town": Vector2(0, 3.7)}, "sr_dyer": {"town": Vector2(0, 3.1)},
}
## Doors and roads she has to find for herself: they are only marked once she has been there (known()).
const QUIET := ["shrine", "pyre", "nestwood", "canyon", "shore", "forge", "barrow", "afterhall", "thehollow", "gorge", "glasshouse", "mine", "seacave", "understair", "ashlands", "aerie", "heartwood", "keep", "grounds"]

## The eight dungeons: [area, name on the map, where it stands on the world map, the flag that says it is done].
const DUNGEONS: Array = [
	["sanctum", "The Sanctum", Vector2(-250, -153), "sanctum_cleared"],
	["shrine", "Mirrormere Shrine", Vector2(6, 129), "warden_down"],
	["forge", "The Forge", Vector2(0, -188), "forge_done"],
	["heartwood", "The Heartwood", Vector2(163, 163), "heartwood_done"],
	["keep", "The Burnt Keep", Vector2(-95, -101), "keep_done"],
	["aerie", "The Aerie", Vector2(85, -147), "aerie_done"],
	["understair", "The Under-Stair", Vector2(171, -24), "understair_done"],
	["thehollow", "The Hollow", Vector2(-245, -6), "game_done"],
]


## The place on the map whose finding means that she knows where an area is.
const FOUND := {"hollow": "northvale", "sanctum": "sanctum", "field": "field", "shrine": "mirrormere", "pyre": "mount_pyre", "forge": "forge_door", "nestwood": "nestwood", "heartwood": "mother_tree",
	"grounds": "burnt_keep", "keep": "keep_inner", "canyon": "canyon", "aerie": "aerie_door", "town": "sunreach", "shore": "far_shore", "ashlands": "ashlands"}


## Whether she has found a place herself (or, for home, has always known it): only then may a map mark it.
static func known(area: String) -> bool:
	return area == "village" or area == "thehollow" and GameState.flag("hollow_met") or Minimap.been(area) or FOUND.has(area) and GameState.flag("seen_" + str(FOUND[area]))


## The next step of the story: [area it is in, where there (NOWHERE = somewhere in that area; she has to look)].
## Empty when nothing wants doing, or when she has not found the place yet: the maps then show no flame at all.
static func step() -> Array:
	var s: Array = _next()
	if s.is_empty() or not known(s[0]):
		return []
	return s


static func _next() -> Array:
	var g := GameState
	if not g.has_item("phoenix_plume"):
		# in the village she looks around for herself: nothing there is ever marked
		return ["sanctum", NOWHERE] if g.has_item("emberblade") and g.has_item("wingshield") else []
	if not g.has_item("wand"):
		return ["shrine", NOWHERE]
	if not g.flag("pyre_open"):
		return ["field", Vector2(0, FieldLand.PASS_Z)] if g.flag("seen_pyre_pass") else []
	if not g.has_item("ashform"):
		return ["forge", NOWHERE] if g.flag("py_wheel") else ["pyre", NOWHERE]
	if not g.flag("heartwood_done"):
		return ["heartwood", NOWHERE] if g.flag("nw_road_down") else ["nestwood", NOWHERE]
	if not g.flag("keep_done"):
		return ["keep", NOWHERE] if int(g.flags.get("kg_watch", 0)) >= 4 else ["grounds", NOWHERE]
	if g.flag("game_done"):
		return []
	if g.flag("understair_done"):
		return ["thehollow", NOWHERE] if g.flag("hollow_met") else ["village", NOWHERE]
	if g.flag("aerie_done"):
		return ["understair", NOWHERE] if Minimap.been("understair") else ["town", NOWHERE]
	return ["aerie", NOWHERE] if g.flag("cn_door") else ["canyon", NOWHERE]


## The first area to pass through on the shortest way from one area to another ("" if there is none).
static func next_area(from: String, to: String) -> String:
	if from == to or not LINKS.has(from):
		return ""
	var came := {from: ""}
	var line: Array[String] = [from]
	while not line.is_empty():
		var here: String = line.pop_front()
		for there: String in (LINKS.get(here, {}) as Dictionary):
			if came.has(there) or (there == "gorge" and to != "gorge"):
				continue
			came[there] = here
			if there == to:
				while str(came[there]) != from:
					there = str(came[there])
				return there
			line.append(there)
	return ""


## Where in this area to head for the next step of the story, or NOWHERE.
static func heading(area: String) -> Vector2:
	var s: Array = step()
	if s.is_empty():
		return NOWHERE
	if s[0] == area:
		return s[1]
	var hop: String = next_area(area, str(s[0]))
	return LINKS[area][hop] if hop != "" else NOWHERE


## The next step of the story on the world map, or NOWHERE. `frames` is main.MAP_FRAME.
static func on_world(frames: Dictionary) -> Vector2:
	var s: Array = step()
	if s.is_empty():
		return NOWHERE
	for d: Array in DUNGEONS:
		if d[0] == s[0]:
			return d[2]
	if not frames.has(s[0]):
		return NOWHERE
	var fr: Array = frames[s[0]]
	return (fr[0] as Vector2) + ((s[1] as Vector2) * float(fr[1]) if s[1] != NOWHERE else Vector2.ZERO)


## North on the chart of the inside of a hut: the rooms are built square, the huts stand every which way.
static func turn_of(area: String) -> float:
	for i: int in VillageBuild.HOUSES:
		if VillageBuild.HOUSES[i] == area:
			return -float(Village.HUTS[i][2])
	return 0.0
