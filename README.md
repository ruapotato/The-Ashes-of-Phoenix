# The Ashes of Phoenix

A Zelda-like 3D adventure built in Godot 4.8 where (nearly) everything — models, terrain, materials, UI — is generated from code.

- **Ember** — half-phoenix heroine (`scripts/gen/ember_model.gd`)
- **True phoenixes** — the wandering firebirds (`scripts/gen/phoenix_model.gd`)
- **Sunstones** — currency (`scripts/world/sunstone.gd`)
- **Hearthvale Meadow** — starting area with the sealed Emberdeep Sanctum gate (`scripts/world/meadow.gd`)

## Run
    ./godot --path .            # play
    ./godot --path . res://tools/shots.tscn -- <mode>   # render review images to screens/

Controls: WASD / left stick to move, mouse / right stick for the camera, Space to jump (hold while
falling to glide once you have the Phoenix Plume), left click / J to swing the sword, right click / K to
raise the shield, Q to release a Flare once you have the Heartflame, E to use.

Review modes: `ember`, `emberback`, `emberzoom`, `emberanim` (frames for a clip), `bird`, `sunstone`, `world`,
and `play` - a scripted playthrough of the first dungeon that drives the real game objects.

## The world (each area is a script in `scripts/world/`, built on `outdoor.gd`)
- **Hearthvale** (`village.gd`) - home. Huts around the Roost, villagers, the hill shrine with the Emberblade.
- **The Ashen Hollow** (`meadow.gd`) - north of the village; the gate of the first dungeon.
- **Sunreach Field** (`field.gd`) - the hub, across the gorge east of the village (needs the Phoenix Plume).
  Roads lead to Sunreach, Mount Pyre and Mirrormere; all three are visibly blocked for now.

## Story so far
The First Phoenix did not die; it divided into three embers - under the water, under the mountain, under the
bell. While they are cold the Hollow King walks and fire turns to cinder. Ember, half phoenix, is waking them.

## Dungeons (`scripts/world/`, built on `dungeon.gd`)
- **Emberdeep Sanctum** (`sanctum.gd`) - brazier riddle, sealed trial room. Reward: the Phoenix Plume (glide).
- **Stillwater Shrine** (`shrine.gd`) - compass riddle of four statues, a flooded span crossed by gliding,
  the Stillwater Warden (boss, `warden.gd`). Rewards: a heart, and the Heartflame (Flare, press Q).

## Route
Hearthvale -> hill shrine (sword) -> smith (shield) -> Ashen Hollow -> Sanctum -> glide the gorge -> Sunreach
Field -> Heron's Watch -> glide to the island -> Stillwater Shrine -> Flare the rockslide -> the Pyre Pass (next).

Progress saves automatically when you arrive outdoors. F9 starts a new game.

The Godot binary (`Godot_v4.8-stable_linux.x86_64`, symlinked as `./godot`) is not tracked.
