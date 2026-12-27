class_name SunreachSky
extends RefCounted
## What Isolde's telescope shows after dark: a light over something hidden that has not been found yet. Only over places
## Ember has already been to. [the flag its finding sets, the place's flag, what she sees]

const LIGHTS: Array = [
	["freed_village", "seen_hearthvale", "You see a small light over Hearthvale, on the west side of the village near the fence."],
	["freed_northvale", "seen_northvale", "You see a small light in Northvale, a little east of the path to the Sanctum."],
	["freed_field_west", "seen_field", "You see a small light in Sunreach Field, north of the west road and not far from the gorge."],
	["freed_field_east", "seen_field", "You see a small light in Sunreach Field, southeast of the road that leads to this city."],
	["freed_keep", "seen_burnt_keep", "You see a small light at the Burnt Keep, behind some iron bars. Only ash could get through them."],
	["freed_canyon", "seen_canyon", "You see a small light near the mouth of the Rising Canyon."],
	["freed_nestwood", "seen_nestwood", "You see a small light at the edge of Nestwood, close to the thorn gate."],
	["freed_town_roof", "seen_sunreach", "You see a small light right here in Sunreach. It is on the flat roof next to the Dawnbell."],
	["freed_sr_tower", "seen_sunreach", "You see a small light down in the Yards. It is on top of the old water tower."],
	["freed_keep_balcony", "seen_keep_grounds", "You see a small light inside the Keep's grounds, high up on a stone balcony."],
	["freed_pyre_crater", "seen_mount_pyre", "You see a small light at the very top of Mount Pyre, down inside the crater."],
	["freed_canyon_gallery", "seen_canyon", "You see a small light in the wall of the Rising Canyon, a long way above the river."],
	["freed_ashlands", "seen_ashlands", "You see a small light far away in the Ashlands."],
	["freed_nestwood_deep", "seen_nestwood", "You see a small light under the trees of Nestwood. It seems to be shining up through water."],
	["freed_gg_culvert", "seen_gorge_floor", "You see a small light at the bottom of the gorge, behind the bars of an old drain."],
	["freed_sh_kettle", "seen_far_shore", "You see a small light on the far shore of the lake, up on one of the rocks."],
	["cache_needle", "seen_kite_hill", "You see a small light on top of the Needle, the tall rock west of Kite Hill."],
	["cache_moon", "seen_field", "You see a small light in Sunreach Field, in the middle of some white stones. They only seem to wake up at night."],
	["cache_grotto", "seen_northvale", "You see a small light in Northvale, behind a wall of thorns. A fire would clear them."],
	["cache_crypt", "seen_sunreach", "You see a small light under the Dawnbell, behind the bars of the Under-Stair. Only ash could get in there."],
	["cache_sr_boat", "seen_sunreach", "You see a small light on the canal, inside the old boathouse. The doors are shut, but the water goes in underneath."],
	["cache_kg_wash", "seen_keep_grounds", "You see a small light in the Keep's grounds, inside the washhouse."],
	["cache_kg_crypt", "seen_keep_grounds", "You see a small light under the graveyard of the Burnt Keep."],
	["cache_kg_bell", "seen_keep_grounds", "You see a small light in the Keep's grounds, behind a cracked bell."],
	["cache_kg_walk", "seen_keep_grounds", "You see a small light on top of the Keep's wall, above the garden door."],
	["cache_nw_rafters", "seen_highbough", "You see a small light up in the treetops, behind one of the huts in Highbough."],
	["cache_nw_mother", "seen_nestwood", "You see a small light deep in Nestwood, behind a painted stone."],
	["cache_py_lookout", "seen_mount_pyre", "You see a small light on Mount Pyre, under a bench at the lookout."],
	["cache_py_tank", "seen_mount_pyre", "You see a small light on Mount Pyre, near the old water tank."],
	["cache_cn_slot", "seen_canyon", "You see a small light in the Rising Canyon, at the back of a very narrow crack in the rock."],
	["cache_cn_candle", "seen_canyon", "You see a small light in the Rising Canyon, on top of a thin tower of rock."],
	["cache_al_hall", "seen_ashlands", "You see a small light in the Ashlands, behind the bars of a painted hall."],
	["cache_al_boat", "seen_ashlands", "You see a small light in the Ashlands, in an old ship that is lying in the sand."],
	["cache_al_glass", "seen_lamp_row", "You see a small light under Lamp Row, at the back of a wardrobe full of coats."],
	["cache_sh_larder", "seen_far_shore", "You see a small light on the far shore, inside the sea cave. Somebody keeps food there."],
	["cache_sh_oil", "seen_far_shore", "You see a small light on the far shore, where they keep the oil for the lamp."],
	["cache_sh_prudence", "seen_far_shore", "You see a small light on the lake near the far shore, on the roof of a sunken ship."],
	["cache_gg_garden", "seen_gorge_floor", "You see a small light at the bottom of the gorge, in the middle of some flowers."],
	["cache_gg_veil", "seen_gorge_floor", "You see a small light at the bottom of the gorge, behind a waterfall."],
	["cache_gg_briar", "seen_gorge_floor", "You see a small light at the bottom of the gorge, with thorns all around it."],
]


## Everything still hidden in the places she knows.
static func left() -> Array:
	return LIGHTS.filter(func(e: Array) -> bool: return GameState.flag(str(e[1])) and not GameState.flag(str(e[0])))


## One look through the glass. It goes on to the next light each time.
static func look() -> String:
	var l: Array = left()
	if l.is_empty():
		return "You look through the telescope. The stars are very bright, but there are no small lights tonight. You have found everything in the places you know."
	var n: int = int(GameState.flags.get("sr_star_n", 0))
	GameState.flags["sr_star_n"] = n + 1
	return str(l[n % l.size()][2])
