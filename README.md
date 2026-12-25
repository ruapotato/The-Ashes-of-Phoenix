# The Ashes of Phoenix

A Zelda-like 3D adventure built in Godot 4.8 where (nearly) everything — models, terrain, materials, UI — is generated from code.

- **Ember** — the heroine (`scripts/gen/ember_model.gd`)
- **True phoenixes** — the wandering firebirds (`scripts/gen/phoenix_model.gd`)
- **Sunstones** — currency (`scripts/world/sunstone.gd`)
- **Hearthvale Meadow** — starting area with the sealed Emberdeep Sanctum gate (`scripts/world/meadow.gd`)

## Run
Needs Godot 4.8 (standard build). On a fresh clone:

    git clone https://github.com/ruapotato/The-Ashes-of-Phoenix.git
    cd The-Ashes-of-Phoenix
    ln -s /path/to/Godot_v4.8-stable_linux.x86_64 godot    # or put `godot` 4.8 on your PATH and use that
    ./godot --headless --path . --import                    # once: imports the music
    ./godot --path .                                        # play

The first launch builds the character meshes and caches them, so it takes a little longer.
`./godot --path . res://tools/shots.tscn -- <mode>` renders review images to `screens/`.

## Controls
Keyboard and mouse or a controller; the on-screen button names follow whichever you touched last
(Xbox, PlayStation and Nintendo names are recognised). Controllers can be plugged in while playing.

| | Keyboard / mouse | Controller |
|---|---|---|
| Move | WASD / arrows | left stick |
| Camera | mouse | right stick |
| Jump, hold to glide | Space | A |
| Sword | left click / J / F | X or right trigger |
| Shield (spur, when riding) | right click / K / Shift | RB or left trigger |
| Wand (tap = bolt, hold = burst) | Q | B |
| Ash form | C / middle click | LB |
| Use / talk | E / Enter | Y |
| Ask Flick | T | D-pad up |
| Whistle for Pinch | H | D-pad down |
| Map and pause | Tab (Esc closes) | Start or Back (B closes) |
| Music on / off | M | click the right stick |
| New game | F9 | - |

Review modes: `ember`, `emberback`, `emberzoom`, `emberanim` (frames for a clip), `bird`, `sunstone`, `world`,
and `play` - a scripted playthrough of the first dungeon that drives the real game objects.

## The world (each area is a script in `scripts/world/`, built on `outdoor.gd`)
- **Hearthvale** (`village.gd`) - home. Huts around the Roost, villagers, the hill shrine with the Emberblade.
- **Northvale** (`meadow.gd`) - north of the village; the gate of the first dungeon.
- **Sunreach Field** (`field.gd`) - the hub, across the gorge east of the village (needs the Phoenix Plume).
  Roads lead to Sunreach, Mount Pyre and Mirrormere; all three are visibly blocked for now.

## Story
Ember is the Phoenix. She has burned and been reborn many times and does not remember. The things she left
behind the last time are waiting in old dungeons, each with a mural of the same red-haired girl in the dress
of another age. Under the great tree in her own village, the Hollow King - the ash of her that did not come
back - has been hiding all along. The game ends with her becoming the Phoenix again.

Flick, a fledgling true phoenix, lives in her hair, gives hints (T), and thanks her whenever she frees one
of his caged friends. Each freed bird gives an ember shard; four shards make a heart.

## The plan (decided with the user)
| # | Place | Reward | Status |
|---|---|---|---|
| start | Hearthvale | Emberblade (hill shrine), Wingshield (smith) | built |
| 1 | Northvale - the Sanctum | Phoenix Plume: glide | built: 15 rooms, 3 riddles, target 20-30 min |
| 2 | Mirrormere - the Shrine | Sunstone Wand: fire (tap = bolt, hold = burst) | built: 18 rooms, tide, 4 riddles, target 30-40 min |
| 3 | Mount Pyre - the Pyre Forge | Ash form: crumble to ash, pass through bars and blows, ride hot air | built: 24 rooms, 4 levels, 5 riddles, target 40-50 min |
| 4 | Nestwood, a forest of abandoned nests | Phoenix egg: set it down, burn up, re-form at the egg | next |
| 5 | a burnt-out keep across the field | Rekindle: restore something broken to what it was | planned |
| 6 | a canyon of rising air beyond Mount Pyre | Updraft: rise while gliding | planned |
| 7 | the catacombs under Sunreach | Wand: heal herself, or raise a fallen foe to fight for her | planned |
| 8 | The Hollow, under the Roost | The Hollow King; the ending | planned |

Progress saves automatically when you arrive outdoors. F9 starts a new game.

The Godot binary (`Godot_v4.8-stable_linux.x86_64`, symlinked as `./godot`) is not tracked.

## The living world
- Day and night (12-minute day), weather, villagers with routines, wildlife, phoenix flocks (three blows and they all come).
- Sunreach town (open by day): market, shops, notice board, the Dawnbell, a shooting gallery.
- Seven errands, four hidden caches, eight caged phoenixes, night enemies (wisps, thornbacks).
- Pinch, a giant earwig, is Ember's mount: earn her at Tansy's ranch north of the west road in Sunreach Field.
- Riding: shield button spurs, attack = pincers, use or jump dismounts.
- Music is recorded (see `assets/music/README.md`); fight music cuts in near mini-bosses and bosses.

## Tests (all take `-- play`, which also stops them touching the save)
- `tools/test_sanctum|test_shrine|test_forge.tscn` - each dungeon's critical path, room by room.
- `tools/walk_sanctum|walk_shrine|walk_forge.tscn` - a bot plays the whole dungeon with real inputs, no teleporting (`--fixed-fps 60`).
- `tools/test_world.tscn -- world`, `tools/test_earwig.tscn -- play game`, `tools/test_anim.tscn -- all`, `tools/shots.tscn -- play` (the overall route).
- `./godot --headless --fixed-fps 60 -s tools/test_input.gd -- play` - controller and keyboard bindings, button names, music files.

## Licence
GPL-3.0 - see `LICENSE`. Code, generated art and the music (the author's own, from The Legend of Tux and Rhabdos) are all under it.
