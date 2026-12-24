# The Ashes of Phoenix

A Zelda-like 3D adventure built in Godot 4.8 where (nearly) everything — models, terrain, materials, UI — is generated from code.

- **Nix** — half-phoenix heroine (`scripts/gen/nix_model.gd`)
- **True phoenixes** — the wandering firebirds (`scripts/gen/phoenix_model.gd`)
- **Sunstones** — currency (`scripts/world/sunstone.gd`)
- **Emberfall Meadow** — starting area with the sealed Emberdeep Sanctum gate (`scripts/world/meadow.gd`)

## Run
    ./godot --path .            # play (WASD / left stick, mouse / right stick, Space to jump)
    ./godot --path . res://tools/shots.tscn -- nix|bird|sunstone|world   # render review images to screens/

The Godot binary (`Godot_v4.8-stable_linux.x86_64`, symlinked as `./godot`) is not tracked.
