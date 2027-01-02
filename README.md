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

The game opens on `start.tscn` (`scripts/ui/start.gd`): the title and a turning mark, while the rest is compiled on another core. Whatever that
file and the autoloads name by its class has to be compiled before the first picture, so they name no place and no person (`GameState._hint_of`);
`main.gd` names places by file only (`AREA_FILE`) and reads them behind the title (`_read_ahead`). `tools/start_time.tscn` measures the start,
`tools/load_times.tscn` every change of place.
Four things lie ready made, and are made anew (slower, but right) if their source has changed since: `assets/smooth_parts` (after changing
`ember_model.gd` or `sdf_mesher.gd` run `tools/bake_smooth.tscn`), `assets/folk_parts.res`, `assets/grass_lots.bin` (after changing the ground
of a place with grass run `tools/bake_grass.tscn`), and `assets/foe_parts.res`, the shapes of the ordinary foes (after changing one of
`FoeKit.PACKED`, `mesh_kit.gd` or `foe_kit.gd` among them, run `tools/bake_foes.tscn`).
While a place is made, read meshes through `MeshKit.arrays / add / trimesh`, not from the mesh: that would fetch them back from the graphics card.
`./godot --path . res://tools/shots.tscn -- <mode>` renders review images to `screens/`.

## Controls
Keyboard and mouse or a controller; the on-screen button names follow whichever you touched last
(Xbox, PlayStation and Nintendo names are recognised). Controllers can be plugged in while playing.

| | Keyboard / mouse | Controller |
|---|---|---|
| Move | WASD / arrows | left stick |
| Camera | mouse | right stick |
| Jump, hold to glide | Space | A |
| Sword (in mid-air: jump strike, double damage) | left click / J / F | X or right trigger |
| Shield, and turn the camera the way she faces (spur, when riding) | right click / K / Shift | LB |
| Hop aside / flip back / leap forward | Jump with the shield up, walking that way | same |
| Swim: dive / rise | hold the shield button / hold Jump (walk in, no button needed to swim) | same |
| Wand (tap = bolt, hold = burst) | Q | B |
| Ash form | C / middle click | RB |
| Phoenix egg: put it down, burn up and hatch there (hold: call it back) | X | D-pad right |
| Rekindle: mend one broken thing | R | D-pad left |
| Second Breath: heal (hold: raise a fallen foe) | V | click the left stick |
| Use / talk | E / Enter | Y |
| Ask Flick | T | D-pad up |
| Whistle for Pinch | H | D-pad down |
| Pause menu (resume, map, controls, options, save, quit) | Esc | Start |
| Map and errands | Tab (Esc closes) | Back (B closes) |
| Fullscreen on / off | F11 or Alt+Enter | Options |
| Drink from a flask | G | click the right stick |
| Music on / off | M | (volume in Options) |

Review modes: `ember`, `emberback`, `emberzoom`, `emberanim` (frames for a clip), `bird`, `sunstone`, `world`,
and `play` - a scripted playthrough of the first dungeon that drives the real game objects.

## The world (each area is a script in `scripts/world/`, built on `outdoor.gd`)
- **Hearthvale** (`village.gd`) - home. Huts you can walk into (`interior.gd`) around the Roost, villagers, the smithy, the well and the barrow under the hill shrine (`barrow.gd`) where the Emberblade lies, three sunstone courses (`village_build.gd`). Each of the six is dressed as whoever lives in it (`village_homes.gd`: roofs are drawn and made solid from one shape). The barrow's mouth in the shrine hill (`barrow_mouth.gd`) is a way out only.
  The valley floor, its river and the mountains round it are one grid (`village_land.gd`); the water, fall, footbridge and stepping
  stones are `village_river.gd`, the range behind, its pines and crags `village_peaks.gd`.
  Once the game is finished: garlands, flowers and candles, new things to say everywhere (`after_words.gd`), and a small door in
  the back of the Roost (`after_village.gd`) down to the Ring (`after_hall.gd`), where the eight bosses can be fought again
  (`after_rematch.gd`: the journey is put away first and put back after). With every cage open the birds come home to the Roost.
- **Northvale** (`meadow.gd`) - north of the village; the gate of the first dungeon. Its mountains are made as Hearthvale's are (`meadow_land.gd`; the range behind, pines and crags `meadow_peaks.gd`). The Sanctum's front (`sanctum_front.gd`) is set into a mountain of its own; the lake temple and the town mausoleum are `dungeon_fronts.gd`, and all three are built with `masonry.gd`.
- **Sunreach Field** (`field.gd`) - the hub, across the gorge east of the village (needs the Phoenix Plume).
  A kilometre across (about two and a half minutes by road on foot, half that on Pinch), in eight regions:
  the Crossways, Gorge March, Kite Downs, Keepmoor, the Cinder Slopes, Millbrook Vale, the Eaves of Nestwood and
  Mereshore. The ground, roads and regions are `field_land.gd` (one grid, built on every core, that the mesh, the
  colliders and `height_at` all read); trees by the thousand and grass that follows Ember are `world_veg.gd`;
  everything past the edge - Mount Pyre, the Roost, Sunreach's towers, the far ranges - is `world_horizon.gd`.
  Twenty-four discoveries off the roads are `world_finds.gd`; the map shows found / total for each region, and
  regions stay clouded until she walks into them.
- **The Gorge Floor** (`gorge.gd`, `gorge_*.gd`) - under the broken bridge, down a stair from Hearthvale or the field. A river that carries her one way,
  a song that is the key to a gate, and the family who are sorry about the bridge. `tools/test_gorge.tscn` plays it.
- **The Ashlands** (`ashlands.gd`, `ash_*.gd`) - past a gate in the south-west of the field, once the Aerie's wind is loose. A grey desert where the ash
  goes to whatever is warmest: light a road-fire and the hills get up and move. Under Lamp Row is the glasshouse (area `glasshouse`).
  `tools/test_ashlands.tscn` plays it.
- **The Far Shore** (`shore.gd`, `shore_*.gd`) - across Mirrormere by ferry, once she has the wand: the village of Slackwater, a boat of her own to sail,
  a drowned road, and the sea cave (area `seacave`), where the tide has been stuck for eleven years. `tools/test_shore.tscn` plays it.
- **Mount Pyre** (`pyre.gd`, `pyre_*.gd`) - between the field and the Forge: the mining town of Cinderford, a stream to be walked home until it turns
  the old wheel and the lift runs, and the mine Number Two (area `mine`), where blue air burns. `tools/test_pyre.tscn` plays it.
- **The Rising Canyon** (`canyon.gd`, `canyon_*.gd`) - north-east of the field, past a wind that throws people out. Sixty metres deep; a camp of
  kite-flyers, and one wind that leaves by the first open mouth it finds. `tools/test_canyon.tscn` plays it.
- **The Burnt Keep's grounds** (`keep_grounds.gd`, `keep_*.gd`) - inside the melted gate, in the north-west of the field; the egg
  goes in first, down a drain under the wall. Wards, a dead garden, a graveyard, and a night watch of ash that was never
  relieved: relieve it, post by post, and the great door opens. `tools/test_keep_grounds.tscn` plays it.
- **Nestwood** (`nestwood.gd`) - south-east of the field, through a briar gate that only ash can pass the first time.
  A dim old forest, 300 m across, of sunken lanes under giant trees: three glades that turn strangers round until they
  read them right, **Highbough**, the village in the treetops (`nestwood_village.gd`: five night-lamps to light, then the
  High Road out over the crowns), the Still Pool, the Cuttings, and the Mother Tree, which is the fourth dungeon (`heartwood*.gd`).
  The land is `nestwood_land.gd`; `tools/test_nestwood.tscn` plays it.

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
| start | Hearthvale | Emberblade (down the well, in the barrow), Wingshield (50 sunstones at the smithy); the north gate wants both | built |
| 1 | Northvale - the Sanctum | Phoenix Plume: glide | built: 22 rooms, 3 riddles, target 30-40 min (`sanctum.gd`, `sanctum_steps.gd`, `sanctum_returns.gd`, `sanctum_kit.gd`) |
| 2 | Mirrormere - the Shrine | Sunstone Wand: fire (tap = bolt, hold = burst) | built: 22 rooms (new ones in `shrine_deeps.gd`), tide, 4 riddles, target 30-40 min |
| 3 | Mount Pyre - the Pyre Forge | Ash form: crumble to ash, pass through bars and blows, ride hot air | built: 30 rooms, 4 levels, 5 riddles, target 40-50 min (`forge.gd`; the rooms between the locks are `forge_steps.gd`) |
| 4 | Nestwood - the Heartwood, inside the Mother Tree | Phoenix egg: set it down, burn up, hatch where it lies | built: 30 rooms, 5 levels, 7 riddles, target 45-75 min |
| 5 | The Burnt Keep, north-west in the field | Rekindle: make one broken thing at a time what it was | built: 31 rooms (new ones in `burntkeep_halls.gd`), 4 levels, 9 riddles, target 45-75 min |
| 6 | The Aerie, at the head of the Rising Canyon | Updraft: rise while gliding | built: 29 rooms, 5 levels, 11 riddles, target 45-75 min (`tools/test_aerie.tscn`, `tools/walk_aerie.tscn`) |
| 7 | The Under-Stair, the catacombs beneath Sunreach | Second Breath: heal herself, or raise a fallen foe to fight for her | built: 31 rooms (new ones in `understair_lofts.gd`), 4 levels, 10 riddles, target 45-75 min (`tools/test_understair.tscn`, `tools/walk_understair.tscn`) |
| 8 | The Hollow, under the Roost | The Hollow King; the ending | built: 30 rooms, 6 levels, target ~60 min (`tools/test_hollow.tscn`, `tools/walk_hollow.tscn`) |

The last room of every dungeon holds a medallion (`scripts/world/medal.gd`); the Hollow's comes in the ending. The map screen
shows the set of eight.

Progress saves automatically when you arrive outdoors; Continue and New Game are on the title screen.
Options (fullscreen, volumes, camera) are kept in `user://settings.cfg`, apart from the save. The save before
the last is kept beside it (`save.json.bak`) and used if the newest is broken. A save holds no spot, only the name of the
place (she comes back at its way in), and a number (`GameState.SAVE_VERSION`); whatever its age it is checked and put right as
it is read (`_mend_save`), so rooms can be moved without stranding anybody.
Graphics (`scripts/ui/settings.gd`, `GRAPHICS`): Low is for a laptop without a graphics card - one slice of sun shadow, no
shadows from leaves, far things drawn less far, thin grass, a smaller picture; about half the triangles of High. The first
start guesses from the kind of chip and then watches the frame time on the title screen, stepping down while it is under
40 a second; once the player has picked a step it is never touched. Tools and tests take `g=0` / `g=1` to look at Low / Medium.
`tools/fps.tscn` measures, `tools/tri_census.tscn -- play <area>` says who owns the triangles, `tools/shots_ui.tscn` takes
every menu and screen at the window's size, `tools/test_systems.tscn` loads into every place, changes place at bad moments
and counts what is left behind. With `-- debug`, F9 starts a fresh game; `-- windowed` and `-- nograb` leave the window and the pointer alone for one run.

The Godot binary (`Godot_v4.8-stable_linux.x86_64`, symlinked as `./godot`) is not tracked.

## The living world
- Heads (`scripts/gen/face_mesh.gd`, Ember's as well): one skin from crown to neck, shaped by numbers; `KINDS` holds the faces there are (man, youth, broad, lean, rugged, woman, round, long, strong, fine, the old, children). Run the bake below after changing it.
- Day and night (12-minute day), weather, villagers with routines, wildlife, phoenix flocks (three blows and they all come).
- The townspeople (`scripts/gen/villager.gd`): `folk_looks.gd` says what each one looks like (a list of the named ones, chance for the rest), `folk_mesh.gd` makes the pieces (heads, hair, coats, skirts, hats, hands), one small skeleton moves them. A person is one mesh and one draw. The pieces come ready made in `assets/folk_parts.res`: after changing either file run `./godot --headless --path . res://tools/bake_folk.tscn`, or they are made anew at every start.
- Sunreach (open by day; with the post badge, always): inside the old wall the market, shops, notice board, the Dawnbell and a shooting gallery (`town.gd`).
  Outside it, on three sides (`sunreach_*.gd`: `land` is the ground, `build` the houses, `city` where everything stands): the **Steps**, three terraces of
  houses whose roofs can be walked, with the star house on top; the **Yards**, an old quarry full of workshops; the **Wash**, with a canal, an inn and a dye yard.
  Four houses to go into (`sunreach_rooms.gd`), two errands (`sunreach_folk.gd`), a dare over the roofs (`sunreach_run.gd`), and a telescope that by night
  shows where something is still hidden (`sunreach_sky.gd`: a new cage or cache anywhere needs a line there). `tools/test_sunreach.tscn` plays it.
- Leaves (`scripts/gen/foliage.gd`, `shaders/leaves.gdshader`): every crown, bush and pine is a few hundred small blades on a dark mass, each with its own
  ink edge. Loose rocks (`scripts/gen/stones.gd`): thirteen kinds; `Stones.lay`, `seat` and `bed` turn them to the slope and sink them in it.
- Every bush can be cut (`bush.gd`), big ones in two or three blows. Ordinary trees can be felled in six to eight (`wood_tree.gd`; `grove.gd` for the ones
  drawn as instances; `axe.gd` is the fall). `Outdoor.tree(..., false)` makes one that only takes the bite; `timber.gd` is for wood that never gives.
- Errands, hidden caches, caged phoenixes (all counted on the map screen), night enemies (wisps, thornbacks).
- Pinch, a giant earwig, is Ember's mount: earn her at Tansy's ranch north of the west road in Sunreach Field.
- Riding: shield button spurs, attack = pincers, use or jump dismounts.
- Music is recorded (see `assets/music/README.md`); fight music cuts in near mini-bosses and bosses.
- The camera (`scripts/player/follow_camera.gd`) keeps its distance: with a wall behind it, it climbs or swings round, and her way does not swing with it.
- People (`scripts/gen/villager.gd`, `folk_*.gd`): one skinned mesh each, from pieces baked into `assets/folk_parts.res` (`tools/bake_folk.tscn` after changing them).
- What is said gives nothing away: see "Let her find it out" in `tools/writing_guide.md`.
- Voices: every page of the text box can be read out loud (`scripts/voice.gd`; Options has a switch and a volume). A page
  finds its recording, `voice/<id>.ogg`, by its own words, so text can be changed freely: it is silent until
  `tools/voice/run.sh` has been run again (then `--import`). `tools/voice/extract.py` finds the text, `cast.json` has the
  cast, `overrides.json` what cannot be worked out from the source, `weak.txt` the pages that failed the clarity check.
  `-- voicelog` writes every page shown without a recording to `user://voice_missing.txt`.

- Everything sold is sold through one menu (`scripts/ui/shop_menu.gd`; pictures in `shop_pics.gd`): Orra, Vessa and Oda, Gil, Cuthbert, Merrin, Pell.
- The long swap (`trade.gd`, its things in `trade_pics.gd`): Granny Iseult's scarf, swapped ten times round the whole world, ends with Orra mending the
  Emberblade (twice the damage). Three flasks (`scripts/player/flask.gd`: Orra, Merrin, Hettie) carry tea for later; the mirror plate (`mirror_plate.gd`,
  Cuthbert) sends thrown things back when the shield goes up just in time. `tools/test_trade.tscn -- play [chain|flask|mirror|blade]` tests all of it.
- Washing lines (`world_wash.gd`) are walked under by the posts, and through in the middle: the cloth lies over her and swings.

## Tests (all take `-- play`, which also stops them touching the save)
- `tools/test_burntkeep.tscn -- play [ground|cellars|upper|roofs|boss|broken|keep]` - dungeon five; `walk_burntkeep` plays it through.
- `tools/test_heartwood.tscn -- play [before|works|boughs|boss|keep]` - dungeon four, in five parts that can run side by side; `walk_heartwood` plays it through.
- `tools/test_sanctum|test_shrine|test_forge.tscn` - each dungeon's critical path, room by room.
- `./godot --headless --fixed-fps 60 --path . res://tools/test_rooms.tscn -- play [sanctum ...]` - what every dungeon's rooms owe her: chains on locked doors (`scripts/world/door_lock.gd`), heart pots in every sealed fight.
- `./godot --headless --fixed-fps 60 --path . res://tools/test_entrances.tscn -- play [sanctum ...]` - going in at each dungeon's door (`scripts/world/threshold.gd`); `shots` and a window render `screens/enter_*.png`.
- `./godot --headless --fixed-fps 60 --path . res://tools/test_medals.tscn -- play` - the medallions: found, held up, kept, given to old saves; `shots` and a window render `screens/medal_*.png`.
- `./godot --headless --fixed-fps 60 --path . res://tools/test_monkey.tscn -- play area=field secs=240 seed=1 [early] [hop] [rush]` - a player who does anything at all,
  at random: watches for script errors, falling out of the world, dead controls and places she cannot leave. `hop` drops her into rooms all over a dungeon,
  `rush` tears her from place to place in the middle of everything. Run many seeds side by side.
- `tools/test_deadwood.tscn -- play` - the dead trees of Mount Pyre, the Ashlands and the Keep's grounds stand in her way and come down in three to five blows.
- `tools/drop_grid.tscn -- play area=pyre box=-126,-126,126,126 step=6` sets her down on a grid and prints a map of where she falls out, hangs or cannot move;
  `tools/eye_sheet.tscn -- play out=/dir grid=area:x0,z0,x1,z1,step | at=area:x,z,yaw | exit=area<prev` (window) photographs a place from five metres behind her, or an arrival through the game's own camera.
- `tools/test_save.tscn`, `test_wedge.tscn`, `test_sound.tscn` (all `-- play`) - damaged save files; being caught between steep walls; sounds that fade.
- `tools/dungeon_plans.md` - every dungeon as it is now (path, ideas, what was left), and the survey made before the rebuilding.
- `tools/walk_sanctum|walk_shrine|walk_forge.tscn` - a bot plays the whole dungeon with real inputs, no teleporting (`--fixed-fps 60`). `walk_sanctum -- play extras` does what players really do there: die in every room, fall into every pit, give every wrong answer, leave and come back.
- `tools/test_hearthvale.tscn -- play` - the opening hour: house doors, the shop, the sunstone budget, the three courses, the well and barrow, the pond, the north gate (`tools/shots_hearthvale.tscn -- play` renders `screens/hv_*.png`).
- `tools/test_after.tscn -- play [sanctum ... thehollow row quit door birds words]` - after the ending: every rematch won, lost, given up and quit, with the whole of GameState compared; the birds; what people say.
- `./godot --resolution 400x440 --disable-vsync --path . res://tools/face_board.tscn -- play board <name> ember Maren 5 ... [dim] [blink=1] [jaw=1]` - faces from three sides on one sheet; `close` for one large, `crowd 30` for the cost of thirty people.
- `tools/shots_folk.tscn -- play [row 0 6 | face 1 2 3 | turn 4 | in village 0 1]` - the townspeople beside Ember, in a row, close to, from all sides, or where they live. `./godot --headless --path . res://tools/scale_table.tscn -- play` prints how tall doors, eaves, tables, fences and people are beside what is right for her height.
- `tools/test_world.tscn -- world`, `tools/test_earwig.tscn -- play game`, `tools/test_anim.tscn -- all`, `tools/shots.tscn -- play` (the overall route).
- `tools/test_field.tscn -- world [reach|finds|times|life|map|fps|shots]` - the big field: everything can be walked to, every discovery can be made (with real inputs), crossing times, frame rates, review pictures (`-- laps` times the build).
- `./godot --headless --fixed-fps 60 -s tools/test_input.gd -- play` - controller and keyboard bindings, button names, music files.
- `./godot --headless --fixed-fps 60 --path . res://tools/test_props.tscn -- play` - the shared props without booting the game: tree crowns can be stood on, bushes block or are cut, pots shatter, chests open (`-- play perf` times the colliders). `tools/shots_props.tscn -- play [chest|pot|colliders|chasm]` renders them for review.
- `./godot --headless --fixed-fps 60 --path . res://tools/test_things.tscn -- play [cage plants birds ash clouds]` - what she touches: cages break under blows (`caged_phoenix.gd`, `cage_wreck.gd`), plants to cut stand in every green area (`world_tufts.gd`), calm birds can be picked up (`true_phoenix.gd`), foes go to ash in one burst, clouds stay out of the shadow map. `tools/shots_things.tscn` takes the pictures.
- `./godot --headless --fixed-fps 60 -s tools/test_menu.gd -- menutest` - title screen, opening, pause menu, options, pointer rules
  (not `play`: it tests the real start-up, with the save and settings pointed at scratch files). Add `shots windowed nograb`
  without `--headless` to render `screens/menu_*.png`.
- `./godot --headless --fixed-fps 60 -s tools/test_text.gd -- play [list]` - the words fit: every page of the text box (with keyboard, Xbox, PlayStation and Nintendo button names), every tip and every toast, measured against what `hud.gd` draws.
- `./godot --headless --fixed-fps 60 -s tools/test_voice.gd -- play` - the voices: every recording loads and matches a page, the player stops when it should.
- `./godot --headless --fixed-fps 60 -s tools/test_combat.gd -- play` - jump strike, shield hops, the sword on low things and slopes.
- `./godot --headless --fixed-fps 60 --path . res://tools/test_foes.tscn -- play` - the wandering enemies (`scripts/world/foe_*.gd`), each against its counter, and where they are placed (`placed`); name parts to run only those.
  The signature elites, one to a dungeon (`foe_elite.gd`, `elite_*.gd`), and how everything dies (`foe_death.gd`) are parts too: `kiln stilt temper
  mantis firedog vane sexton mourner`, `elites`, `deaths`; in a window, `eshots` and `dshots` photograph them, and `estrip` photographs the moment
  each is beaten its own way (see `tools/elite_play.gd`, the one idea the bots share of how each elite and slam boss is beaten).
  `tools/shots_bosses.tscn` does the same for the Pyre Sentinel and the Striker in their own rooms.
- Who waits in the dungeons' rooms: each dungeon has a cast of its own (`tools/dungeon_plans.md`, "Who is in the rooms"), all made
  by `scripts/world/dungeon_foes.gd`. `tools/foe_play.gd` is how the bots beat each kind; `tools/foe_duels.tscn -- play [kind ...]`
  plays it against every kind; `tools/shots_cast.tscn -- play [room ...]` (window) photographs rooms before and after she walks in.
- `./godot --headless --fixed-fps 60 --path . res://tools/test_fights.tscn -- play [dungeon] [room]` - how hard each designed fight is: a careful
  bot and one that only swings play it in its own room; prints seconds and hearts lost.
- `./godot --headless --fixed-fps 60 --path . res://tools/test_chapters.tscn -- play` - every entry of the title screen's Chapters page (`scripts/ui/chapters.gd`): begin anywhere, with what she would have by then, in a save of its own.
- `./godot --headless --fixed-fps 60 --path . res://tools/test_rest.tscn -- play [area ...]` - feels under every pot, chest, cage, person and foe in all seventeen places: nothing may float, sink or stand in a wall.
- `./godot --headless --fixed-fps 60 --path . res://tools/test_drop.tscn -- play area=village [step=8] [reach=70] [top=80]` - sets her down on a grid of points and says where she falls through the ground or cannot walk away.
- `./godot --headless --path . res://tools/check_ground.tscn -- play bare [village hollow town field]` - looks for daylight under things that stand on slopes, and under every laid rock in ten areas (`rocks` for only those). `tools/shots_round.tscn -- play sanctum shrine ...` walks a camera round a dungeon's entrance.
- `./godot --fixed-fps 60 --disable-vsync --path . res://tools/peek.tscn -- play area=keep eye=x,y,z,tx,ty,tz` - a free camera, for close looks (`screens/peek_*.png`); `see=x,z,distance,bearing` looks at a spot from eye height. `tools/fps.tscn -- play [area ...]` times the frames.
- `./godot --fixed-fps 60 --disable-vsync --path . res://tools/shots_mats.tscn -- play board|rooms|cost [name ...] [night] [out=word]` - what things are made of: every shared material on a cube, a plank, a wall and a post; the rooms and places; what they cost to draw.
  A material says what it is with `"kind"` in `Mats.toon` (`Mats.KINDS`, drawn in `shaders/surface.gdshaderinc`); boxes and tubes carry the way they run in their UV2 (`mesh_kit.gd`).
- `./godot --headless --fixed-fps 60 --path . res://tools/test_breath.tscn -- play` - the Second Breath: healing, and raising the fallen (`scripts/player/remains.gd`, `raised.gd`).
- `./godot --headless --fixed-fps 60 --path . res://tools/test_wind.tscn -- play` - wind (`scripts/world/wind.gd`) and the updraft: columns, streams, gusts, wingbeats, the egg on the wind.
- `./godot --headless --fixed-fps 60 --path . res://tools/test_rekindle.tscn -- play` - rekindling (`scripts/world/broken.gd`): one broken thing held whole at a time.
- `./godot --headless --fixed-fps 60 --path . res://tools/test_egg.tscn -- play` - the phoenix egg: setting it down, burning to it, plates, water, bars, lifts.
- `./godot --headless --fixed-fps 60 --path . res://tools/test_swim.tscn -- play` - swimming, diving, breath and climbing out, in the pond, the cistern and Mirrormere (name `pond`, `cistern`, `lake` or `shrine` to run only that; `shots` renders it).

## Licence
GPL-3.0 - see `LICENSE`. Code, generated art and the music (the author's own, from The Legend of Tux and Rhabdos) are all under it.

The voices were made with [Zonos](https://github.com/Zyphra/Zonos) v0.1 by Zyphra (Apache-2.0), run locally. They are invented
voices: no real person's was used (`tools/voice/refs/README.md`).
