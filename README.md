# The Ashes of Phoenix

A Zelda-like 3D adventure built in Godot 4.8 where (nearly) everything — models, terrain, materials, UI — is generated from code.

- **Nix** — half-phoenix heroine (`scripts/gen/nix_model.gd`)
- **True phoenixes** — the wandering firebirds (`scripts/gen/phoenix_model.gd`)
- **Sunstones** — currency (`scripts/world/sunstone.gd`)
- **Emberfall Meadow** — starting area with the sealed Emberdeep Sanctum gate (`scripts/world/meadow.gd`)

## Run
    ./godot --path .            # play
    ./godot --path . res://tools/shots.tscn -- <mode>   # render review images to screens/

Controls: WASD / left stick to move, mouse / right stick for the camera, Space to jump (hold while
falling to glide once you have the Phoenix Plume), left click / J to swing the sword, E to use.

Review modes: `nix`, `nixback`, `nixzoom`, `nixanim` (frames for a clip), `bird`, `sunstone`, `world`,
and `play` - a scripted playthrough of the first dungeon that drives the real game objects.

## The world (each area is a script in `scripts/world/`, built on `outdoor.gd`)
- **Emberfall** (`village.gd`) - home. Huts around the Roost, villagers, the hill shrine with the Emberblade.
- **The Ashen Hollow** (`meadow.gd`) - north of the village; the gate of the first dungeon.
- **Sunreach Field** (`field.gd`) - the hub, across the gorge east of the village (needs the Phoenix Plume).
  Roads lead to Sunreach, Mount Pyre and Mirrormere; all three are visibly blocked for now.

## The first dungeon: Emberdeep Sanctum (`scripts/world/sanctum.gd`)
1. Hall of the Cycle - a riddle; kindle four braziers in the order of a phoenix's life.
2. Hall of Cinders - doors seal until every cinderling is put out.
3. Vault of the Plume - the Phoenix Plume, which lets Nix glide on wings of flame.

The Godot binary (`Godot_v4.8-stable_linux.x86_64`, symlinked as `./godot`) is not tracked.
