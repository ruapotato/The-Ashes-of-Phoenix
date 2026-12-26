class_name Chapters
extends RefCounted
## Places to begin from the title screen, for anybody who would rather not play the first hours again: each one
## has everything she would have by then. Chapters are kept in a save of their own, so the real journey is safe.

const SAVE := "user://chapter.json"

static var real_save := ""          # where the real journey is kept while a chapter is being played

## [title, where it starts, the place she is taken to have come from, items she has gained since the entry before,
##  flags set since then, hearts in all, what to do, (the dungeon it is about, where that is not where it starts)]
const LIST: Array = [
	["The way north", "village", "", ["emberblade", "wingshield"], ["barrow_open", "barrow_hint", "seen_hearthvale", "seen_roost", "seen_hill_shrine"], 3, "Go north into Northvale and enter the Sanctum"],
	["The broken bridge", "village", "field", ["phoenix_plume"], ["sanctum_boss", "sanctum_cleared", "sanctum_plume", "seen_northvale", "seen_sanctum", "seen_gorge"], 4, "Cross the broken bridge east of Hearthvale - jump, then hold jump to glide"],
	["Mount Pyre", "field", "forge", ["wand"], ["warden_down", "pyre_open", "seen_field", "seen_circle", "seen_herons_watch", "seen_mirrormere", "seen_pyre_pass"], 5, "Climb Mount Pyre and relight the Forge"],
	["Nestwood", "field", "nestwood", ["ashform"], ["forge_boss", "forge_done", "earwig", "seen_mount_pyre", "seen_sunreach", "seen_nestwood"], 6, "Find a way into Nestwood, south-east of the field"],
	["The Heartwood  (dungeon 4)", "heartwood", "nestwood", [], ["burnt_nestwood_gate", "nest_known", "nw_met", "nw_lamp_0", "nw_lamp_1", "nw_lamp_2", "nw_lamp_3", "nw_lamp_4", "nw_road_down", "nw_low_road", "nw_thanked", "nw_door_open", "seen_highbough", "seen_mother_tree"], 6, "Find out what the Mother Tree is waiting for"],
	["The Burnt Keep's grounds", "field", "grounds", ["egg"], ["heartwood_boss", "heartwood_done", "nw_after", "seen_burnt_keep"], 7, "Find a way into the Burnt Keep"],
	["The Burnt Keep  (dungeon 5)", "keep", "grounds", [], ["kg_arrived", "kg_postern", "kg_boot", "kg_tam", "kg_brazier", "kg_door", "seen_keep_grounds", "seen_keep_inner"], 7, "Find out who is still keeping the gate"],
	["The Rising Canyon", "field", "canyon", ["rekindle"], ["keep_boss", "keep_done", "seen_canyon"], 8, "Find a way past the wind, into the Rising Canyon"],
	["The Aerie  (dungeon 6)", "aerie", "canyon", [], ["cn_mouth", "cn_met", "cn_reed", "cn_crown", "cn_door", "seen_canyon_camp", "seen_aerie_door"], 8, "Find out where the wind has gone"],
	["The Under-Stair  (dungeon 7)", "town", "field", ["updraft"], ["aerie_boss", "aerie_done"], 9, "Go to Sunreach, and see what is under the Dawnbell", "understair"],
	["The Hollow  (dungeon 8)", "village", "field", ["breath"], ["understair_boss", "understair_done"], 10, "Go home", "thehollow"],
]


static func offered(n: int, unbuilt: Array[String]) -> bool:
	var c: Array = LIST[n]
	return not str(c[1]) in unbuilt and (c.size() < 8 or not str(c[7]) in unbuilt)


## Puts GameState where chapter `n` begins. The caller then goes to LIST[n][1].
static func begin(n: int) -> void:
	GameState.new_game()
	for i in n + 1:
		var c: Array = LIST[i]
		for it: String in c[3]:
			GameState.items[it] = true
		for f: String in c[4]:
			GameState.flags[f] = true
		GameState.max_hearts = int(c[5])
	if n >= 6:
		GameState.flags["kg_watch"] = 4
	for r: Array in FieldLand.REGIONS:
		if n >= 3:
			GameState.flags["region_" + str(r[0])] = true
	GameState.hearts = GameState.max_hearts
	GameState.sunstones = 0 if n == 0 else 60 + n * 25
	GameState.set_time(9.0)
	GameState.set_objective(str(LIST[n][6]))
	GameState.changed.emit()
