# Dungeon plans: rooms, rhythm, repeats and riddle faults

Part A is how the eight dungeons stand now (evening of 26 December). Part B is the survey made that morning, before
the rebuilding: keep it for the reasons, not for the facts. Nothing in part B was played, and its line numbers are old.

The brief: 2-3 real rooms between every lock and the next key or riddle; every room its own shape and idea; no two
puzzles in a dungeon with the same action; riddles understood in the room itself, with failures that say something
useful. Turning a statue, mirror or dial to face something belongs to the Sanctum alone.

Who has what: Sanctum, Heartwood, Aerie, Hollow - the dungeon-rooms agent. Forge, Shrine, Under-Stair, Keep - the
second builder. `scripts/world/dungeon.gd` is shared and belongs to the dungeon-rooms agent: ask for changes.

Shared things to build with (all in dungeon.gd unless named):
- `locked_door(pos, along_x, boss, id)` hangs the chains and padlock by itself. The door starts to move 0.8 s after
  the key goes in: tests must wait about 120 frames after unlocking.
- `fight_pots(id, spots, state)` for every room whose doors shut on a fight: 3 or more, against the walls. `state`
  returns 0 not begun, 1 fighting, 2 won. Call `refill_fights()` in respawn_point(). Plain `pots()` elsewhere.
- Add the fight's id to FIGHTS in tools/test_rooms.gd, which also checks that no pot stands in anything.
- Unreachable on purpose means 2.0 m or more, or meta "no_grab" on the body; a gap that needs wings, 6.5 m or more.

---

# PART A: THE DUNGEONS NOW

In a path, `k` is a key, `l` its lock, `bk` and `bd` the boss's key and door. The room maps are in the comment at the top of
each dungeon's main file. Every last room but the Hollow's holds a medallion (`scripts/world/medal.gd`, `tools/test_medals`):
in the great chest in the Sanctum and the Shrine, on an altar in the others. The Hollow's lies in the fallen crown in
the ending. The map screen shows all eight.

## 1. The Sanctum (22 rooms; `sanctum.gd`, `sanctum_steps.gd` east, `sanctum_returns.gd` west)

Threshold > Hall of the Cycle (riddle 1) > Hall of Cinders k1 > l1 > Drowsing Stones > Kiln Throat > Censer Walk > Three
Birds (riddle 2) k2 > Slag Run > Coffer Court > l2 > Brute's Roost, PLUME > Broken Span > Gallery of Ages > Flue, damper >
bed of the Span > Undercroft > Stair of Ash k3 > back over the hall > l3 > Shutters > Wheel > Tally (riddle 3) bk > bd >
Pyre Crown > Vault. Optional: Potter's Cellar, Ember Niche.

| Room | Shape | Idea |
|---|---|---|
| Drowsing Stones | an L over embers | stones that sink under her |
| Kiln Throat | round shaft, 18 m high | climb by ledges |
| Censer Walk | long low loft, slag on both sides | swinging fire bowls; round flags are safe; a fall starts the walk again |
| Three Birds | round, 9 m up | which bird is telling the truth |
| Slag Run | steep passage 5 m wide | a ball 4.7 m across; only the niche at the bottom is safe |
| Coffer Court | a Z, under the Censer Walk | push a block along its groove |
| Flue | hall with a grating floor | walls of fire that breathe, a timed gate |
| Undercroft | low, sealed | a kiln guard and a cinderling; a second guard and a moth come when the first guard falls |
| Shutters | cut corners | turn three mirrors |
| Wheel | tall, over embers | ride a great wheel over a wall |
| Tally | pit and island | count three things, all in the room; it says how many are right |

Left as it is: with wings, on the way home, she can sometimes glide past two of the fire bowls unhurt.

## 2. The Shrine (22 rooms; `shrine.gd`, `shrine_deeps.gd`, `shrine_watchers.gd`)

Drowned Stair > Four Watchers > Hall of the Lamp > Reed Gallery k_reed > Heron's Nook > Weir > Tide Cistern > l_span > Bell
Crypt > Loft > bells k_bell > Lily Stair > Sunken Span > l_pike > Old Pike, WAND > Reflection bk > Vestry > Drowned Cells >
Mill k_vestry > Well > Three Doors > l_long > Long Water > bd > Warden > Vault. Optional: Treasury (100 sunstones).

The four watchers are led to their places; they are no longer turned.

| Room | Shape | Idea |
|---|---|---|
| Four Watchers | octagon, compass in the floor | wake four stone animals and lead each to its place; heron slow, frog in hops, owl only unseen |
| Weir | tall, steps beside falling water | climb, then glide back over the lamp hall |
| Reed Gallery | cut corners, sealed | fight: a stilt, cinderlings, moths; the way in stays shut |
| Lily Stair | deep round pool | six stone lilies that sink under her |
| Drowned Cells | low, nine squat piers | an ordinary fight among the keepers' cots, at low water |
| Mill | tall, one wheel | ride the turning wheel up to the gallery |
| Vestry | small, a barred way at the back | light three wicks with one burst |
| Three Doors | cut corners, sealed | a stilt and a cinderling, then a word riddle |
| Long Water | long pool, two banks | a barge that goes with fire in its bowl and her aboard; two eels |

Short of the brief: only the Long Water lies between l_long and bd.

## 3. The Forge (30 rooms; `forge.gd`, `forge_steps.gd`, `forge_fit.gd`)

Hearth > Anvil Court > Smith's Wall > Rest k1 > Ash Yard > Hammers > Slag Race > l1 > Great Furnace > Firebox > Baths k2 >
Ladle Chain > Casting Floor > l2 > Striker > Ash Vault, ASH FORM > Cell k3 > Bellows Hall > Loft > l3 > Three Flues > Smoke
Gallery > Winch k4 > Cold Stack > bed of the Race > l4 > Cinder Pit > Fire Walk > Clinker bk > Hoist Shaft > Crane > bd >
Last Fire > Smith's Last Room.

Whoever falls off the Crane lands on the dry bed of the Race and walks out by its ramp (`test_forge` checks it).

| Room | Shape | Idea |
|---|---|---|
| Hammers | bent passage | three hammers as wide as the passage; they shiver before they fall |
| Great Furnace | square, racks on three walls | carry the tool that fits to its shadow, three times |
| Firebox | small, barred | pump a bellows board by jumping |
| Ladle Chain | long, over slag | ride the ladles, and hop the wall they pass under |
| Casting Floor | round, channels in the floor | cross while they are dark, among cinderlings |
| Bellows Loft | hall over slag | boards lifted by the bellows |
| Three Flues | three shafts | one plate in three tells the truth |
| Cold Stack | tall, round a great chimney | glide down round it |
| Fire Walk | corridor, 3 curtains of fire | go through as ash |
| Hoist Shaft | tall shaft | climb ledge to ledge |
| Crane | four decks high over the Race | leap from deck to deck; no moth bites her in mid-jump |

Slag puts her back standing and costs one heart; falling in again within 2.5 s costs nothing more.

## 4. The Heartwood (30 rooms; `heartwood*.gd`)

Path as in part B, except that the Store (optional) is entered as ash through bars.

- Year Room: the third clue is in the room. Pipes, pans and lift say what is wrong.
- The 1.75 m ledge under key 2 cannot be grabbed. Two sure heart pots in the Pool.
- Left as it is: egg-and-hatch in four places; Two Nests and Loft back to back.

## 5. The Burnt Keep (31 rooms; `burntkeep*.gd`, new ones in `burntkeep_halls.gd`)

Guardroom k1 > Kitchen > Undercroft > l_kitchen > Barrel Run > Root Cellar > Gaol k2 > Dig > Cinder Pit > l_drill >
Quartermaster, REKINDLE > Powder Store > Cold Cell k3 > Ward stair > Armoury > Chapel > l_gallery > Portraits > Minstrels k4 >
Bell Stair > Belfry > l_bell > Leads, the Round k5 > Weight Shaft > l_clock > Clock > Belfry (HOUR) > great door > the Captain
> Gate. The great door wants the garrison's ARMS, the HOUR and the WORD.

| Room | Shape | Idea |
|---|---|---|
| Barrel Run | one gangway over burning brandy | jump barrels as wide as the gangway; a fall starts it again |
| Root Cellar | round, bins | an ordinary fight, a climb for sunstones |
| Dig | pit 4.6 m deep | planks on props, none at the same height |
| Cinder Pit | nine sides | cinderlings and a huffer asleep in the ash; two sure heart pots |
| Weight Shaft | three floors, one hole | ride four clock weights up; she cannot hang from their rims |
| Armoury | round | four levers that each swap two pictures of the ARMS |
| Belfry | round | ring the iron hand once per watch: four strokes for the HOUR |

Short of the brief: only the Weight Shaft lies between k5 and l_clock.
The Quartermaster's thrown pieces count as coming from him, so a shield held towards him stops them (`_plates_move`).

## 6. The Aerie (29 rooms; `aerie*.gd`)

Path as in part B.

- Doorstep: a canvas covers the horn. She cuts two knots and burns the tarred cord of the third (nothing to turn).
- Flue Room: two windows at the top. She mends the east shutter, and the wind blows toward the chest.
- Sail Loft: she climbs two stacks of bales to the balcony. Huffers keep off the bales and the long table.
- Organ Room: no balcony, all three flutes on the floor.
- Left as it is: riding a wind to a balcony in other rooms; most locks one new room after their key.

## 7. The Under-Stair (31 rooms; `understair*.gd`, new ones in `understair_lofts.gd`)

Tallow's k1 > Dipping House > Back Court > l_well > Great Stair > lids k2 > Candle Walk > Rope Shaft > l_works > Moulding Room
> bells k3 > Quench > foot of the stair > l_bier > the Bearers > Cradle, SECOND BREATH > four lamps in any order, k4 among
them > l_stage > ferry > Far Bank > Wick > Root Room.

Wick's last stage: whoever she raised must stand by him, and she must breathe on his candle. Her breath counts whenever he
holds still.

| Room | Shape | Idea |
|---|---|---|
| Dipping House | hall, a vat wall to wall | three frames that dip one after the other |
| Back Court | yard between house fronts | an ordinary fight; opens the alley to the Landing |
| Candle Walk | long, low, narrow | go past two harks quietly |
| Rope Shaft | round, 9 m deep | jump and glide down |
| Great Stair, foot | round | a bell-pull on a ledge opens the chapel |
| Lantern Room | dark, painted wall | move a lantern by two levers until the shadow fits |

A lock whose key would be wasted there refuses it and says why (`not_before()` in `understair_kit.gd`).

## 8. The Hollow (30 rooms; `hollow*.gd`)

Path as in part B.

- Hall: the caged gallery comes down when both lamps burn. Bars: two plates at once, one on each side.
- The four ledges differ (second long and low, third a tall chimney, fourth five-sided). The Candle and Landing shaft is square.
- Still Air: whoever is blown off walks round by the shelf to the west door (`test_hollow` checks it).
- Left as it is: the numbered heaps in the Swept Room.

**On the shared kit** (Heartwood, Keep, Aerie, Under-Stair, Hollow): harks give up when she is more than 10.2 m from their
home. `no_huffers(at, radius)` keeps huffers out of places where a sword cannot reach them.

**Who is in the rooms** (playtest 11: "more varied, like Zelda"). Every dungeon has a cast of its own, fitted to its look and
its new tool; cinderlings and moths are the light filler, and most rooms hold at least one foe that is not beaten by simply
hitting it. All of them are made by `DungeonFoes` (`scripts/world/dungeon_foes.gd`); how each is beaten is `tools/foe_play.gd`
(the walks and `test_fights` share it; `tools/foe_duels.tscn` plays it against each kind).
- Sanctum (sword, shield): doormen (Coffer Court, Gallery of Ages), huffers (the far shore of the Drowsing Stones, the
  Shutters), a hark (the near shore; one in the Undercroft), lodgers in jars (Potter's Cellar, Coffer Court), a dropnest over
  the far side of the Span, twiglings in the Ember Niche.
- Shrine (wand; its water is not for swimming, so no skimmers): an eel in the east lamp hall's pool, a gloam in the Hall of
  the Reflection, dropnests (Heron's Nook, Reed Gallery), lodgers (Treasury, Weir, Reed Gallery, Loft, Well), harks in the
  Drowned Cells and the lamp hall, twiglings at the Mill.
- Forge (ash form): spitters, twiglings (Anvil Court, Coal Cellar), a huffer (Smith's Wall), sinkers (Ash Yard, Cinder Pit,
  Smoke Gallery), a doorman (Casting Floor), a lodger (Slack Tub). No huffers over the slag of the Bellows Hall or the flues:
  out of reach there.
- Heartwood (egg): dropnests (Feather Walk, Lamp Cell, Amber Hall), harks (Blind Roots, Cistern, the High Ring, Whistling
  Hollow, Two Nests), a huffer (Whistling Hollow), twiglings. No dropnests on the walks round a shaft: the way out from under
  one is into it. No huffer in the Amber Hall: the Year Room, where the egg is laid on one ring of many, is next door.
- Keep (Rekindle): doormen, gloams, harks in the cellars and halls, huffers on the leads and in the ward, a sinker in the
  Cinder Pit, lodgers in a boot (Guardroom) and a kettle (Kitchen). None on the wall walk: at the end of the bridge it blew
  her nine metres down into the ward.
- Aerie (Updraft): huffers at the edges, lulls, dropnests, twiglings in the Works.
- Under-Stair (Second Breath): gloams and harks in the dark, doormen (Back Court, Well, Works), a sinker at the foot of the
  Rope Shaft, lodgers, twiglings in Tallow's.
- Hollow: a mix of the hardest, all of ash: doormen with huffers and a sinker on the ledges, harks, gloams, a dropnest.

---

# PART B: THE SURVEY OF THAT MORNING

# THE SANCTUM (as it was, 15 rooms)

Sizes x by z. All boxes, walls 6 m, vault to 8.7 m.

| # | Room | Footprint | Levels | One idea | Verb | Path |
|---|---|---|---|---|---|---|
| 1 | Threshold | 12x12 | flat | arrive | none | CP |
| 2 | Hall of the Cycle (hub) | 20x20, 4 pillars | flat | light 4 braziers in order | order | CP |
| 3 | Hall of Cinders | 16x16 | 0; balcony 3; perch 2 | sealed fight (k1); perch later | fight | CP |
| 4 | Potter's Cellar | 12x10 | flat | pots, purse | loot | opt |
| 5 | Three Birds | 16x16 | flat | who is lying (k2) | logic | CP |
| 6 | Brute's Roost | 16x16 | flat | mini-boss, PLUME | fight | CP |
| 7 | Broken Span | 20x24, 7 m pit | 0; ledges 1; bed -4.5 | glide | glide | CP |
| 7b | Ember Niche | 11x9 | flat | sealed fight, shard | fight | opt |
| 8 | Gallery of Ages (hub 2) | 20x16, 4 pillars | flat | foes, boss door | fight | CP |
| 9 | The Flue | 18x16, 7 m pit | 0; ledge 1 | crystal, glide, timed gate, damper | glide, timing | CP |
| 10 | Undercroft | 15x14 | -4.5 | sealed fight | fight | CP |
| 11 | Stair of Ash | 4x22 | -4.5 to 3 | climb (k3 at its head) | climb | CP |
| 13 | Tally Vault | 20x16, 8 m pit | 0; island -1.5 | count things seen elsewhere (bk) | count, glide | CP |
| 14 | Pyre Crown | 20x22 | flat | the Sentinel | boss | CP |
| 15 | Vault of Returning | 12x12 | flat | mural, way out | none | CP |

**Path:** Threshold > Hub (r1) > Cinders **k1** > Hub > **l1** > Birds **k2** > **l2** > Roost, **PLUME** > Span > Gallery >
Flue, damper > Span bed > Undercroft > Stair **k3** > Cinders balcony > Hub > Span > Gallery > **l3** > Tally **bk** > **bd** > Sentinel > Vault.

**Key to lock / lock to next key (new rooms):** k1 0 / 1. k2 0 (same room) / 6. k3 0, after a long walk back / 1. bk 0.

**Repeats:** nearly every room is a 16-20 m box; glide over a gap three times (Span, Flue, Tally); sealed fight four times.

**Riddle faults:** Tally needs counts from far rooms, its wall of scratches means nothing, a wrong pull only says "not
the count" and resets the wheels. Cycle: no far memory; a wrong brazier says so and starts again. Birds: all in the
room; a wrong urn says why.

---

# SURVEY: Pacing survey: Shrine, Forge, Heartwood

Read from the code as of 10:33 today. shrine.gd and dungeon.gd were saved minutes earlier, so line numbers may drift. Nothing was run.

**Conventions**
- Sizes are x × z in metres.
- "New" rooms means rooms entered for the first time, in the order the walk script uses.
- Foe codes: c cinderling, b brute, m moth, s spitter, t twigling pack.
- CP = on the critical path, OPT = optional.

**Her reach, from the constants in `ember_player.gd:5-26` (arithmetic, not playtested)**
- Jump apex is about 1.23–1.29 m.
- She catches an edge up to 0.55 m above her feet, so about 1.75–1.8 m from the ground.
- A level glide lands at about 6.6 m, or about 8.5 m if she catches the far edge.
- No body in the game sets `no_grab`.

**The three things to act on first**
1. **Feather Walk (Heartwood):** the k2 ledge top is exactly 1.75 m, so the climb and glide can be skipped.
2. **Forge:** four of its five keys open a lock with 0 or 1 new rooms in between, and two of those are 0. The fifth (k3) also has only 1.
3. **Heartwood:** four of its five small keys open a lock with no new critical-path room in between.

---

## 1. SHRINE

### A. Rooms
All upper rooms are boxes with a flat 6.0 m ceiling. The header has no room 11.

| # | Room | Footprint | Floors | Ceiling | One idea | Verb | Foes | Path |
|---|---|---|---|---|---|---|---|---|
| 1 | Drowned Stair | 12×12 | 0 | 6 | Entry | none | – | CP |
| 2 | Treasury | 10×10 | 0 | 6 | Bolt a crystal through bars | shoot | 2c | OPT (wand) |
| 3 | Four Watchers (hub) | 20×20 | 0 | 6 | Turn 4 statues to compass points | orient | – | CP |
| 4 | Hall of the Lamp | 18×18, 4 m walk + pool | 0 / water −2.2 | 6 | See which 3 of 5 lamps burn | observe | 2c | CP |
| 5 | Reed Gallery | 18×16 | 0 | 6 | Sealed fight; also a 6 s gate to room 6 | fight | 3c 2m | CP |
| 6 | Heron's Nook | 16×16, ledges in pool | 0 / −2.2 | 6 | Timed gate, then glide | timing, glide | m | OPT (shard) |
| 7 | Tide Cistern | 18×24, 2 ledges + basin | 0 / rafts −0.2 or −4.5 / bed −8 | 6 (14 from bed) | Drop the tide, hop rafts | water level | m | CP |
| 7b | Drowned Vestry | 8×6 | −4.3 | 3.2 alcove, about 6.5 shaft | Chest at low water; raft-lift back up | water level | – | CP |
| 12 | Bell Crypt | 18×14 + 4 m balcony | −4.3 / 0 | 10.3 | Ring 4 bells in order; raft-lift | order, water level | – | CP |
| 13 | Keeper's Loft | 18×17 | 0 | 6 | Read the bell song | read, fight | b m | CP |
| 14 | Well of Rising | 18×14 + 4 m balcony | −4.3 / 0 | 10.3 | Bolt a tide-stone behind bars, ride the raft | shoot, water level | b c | CP |
| 8 | Sunken Span | 21×18, L of ledges round a pier | 0 / −2.2 | 6 | Glide pile to pile | glide | m | CP |
| 9 | Pike's Pool | 18×16 ring round a 10×8 pool | 0 / −2.2 | 6 | Mini-boss, wand | fight | Old Pike | CP |
| 10 | Hall of the Reflection | 18×18, mirror of 4 | 0 / −2.2 | 6 | Light the mirror-image lamps | light, mirror | c m | CP |
| 15 | Three Doors | 18×16 | 0 | 6 | Word riddle, choose a door | choose | b c | CP |
| 16 | The Long Water | 18×24, 2 ledges + pool | 0 / −2.2 | 6 | Light 2 fires, stones rise | shoot, glide | 2 eels | CP |
| 17 | Warden's Pool | 22×22 | 0 | 6 | Boss | fight | boss | CP |
| 18 | Vault | 12×12 | 0 (0.4 dais) | 6 | Mural, exit | none | – | CP |

### B. Critical path
Stair > hub (watchers) > lamp hall (look) > reeds (sealed fight) > **KEY k_reed** > [nook] > hub > cistern (tide down) > vestry **KEY k_vestry** > crypt (look) > well (dead end without wand) > crypt raft-lift > loft (song) > crypt (bells) **KEY k_bell** > cistern raft-lift > **LOCK l_span** > span > **LOCK l_pike** > Old Pike, **WAND** > pike gate > reflection (lamps) **BOSS KEY bk** > lift bar > hub > [treasury] > cistern > crypt > well (bolt, lift) > three doors > **LOCK l_long** > long water > **BOSS LOCK bd** > Warden > vault.

Small keys are interchangeable. `l_span` can be opened straight after `k_reed` by crossing the rafts at high tide.

### C. Key and lock spacing
| Key | New rooms, key to lock | Lock to next key |
|---|---|---|
| k_reed → l_span | 5 (7, 7b, 12, 14, 13); shortest legal route **1** | Next key already held (all 3 come before the first lock) |
| k_vestry → l_pike | 4 (12, 14, 13, 8); shortest **1** | 2 to bk (9, 10) |
| k_bell → l_long | 4 (8, 9, 10, 15) | No key after it; 1 room to bd |
| bk → bd | 2 (15, 16), +1 with treasury | – |

- **Under 2:** `l_span` → `l_pike` has 1 new room, and `l_long` → `bd` has 1.

### D. Repeats
- **Same shape and size:** rooms 4, 5, 6, 9, 10, 13 and 15 are all boxes of 16–18 × 16–18 with the same 6 m flat roof.
- **Twins:** 12 and 14 come from one builder (`shrine.gd:973`). 4 and 10 are deliberate mirrors. 7 and 16 are both 18×24 pools with a ledge at each end.
- **Raft-lift ×3:** crypt, vestry/cistern, well.
- **Hop across water ×4:** nook, cistern, span, long water.
- **Bolt a distant target ×5, nearly back to back after the wand:** pike gate, lamps, treasury, well, long water.

### E. Riddle faults
| Riddle | Far memory? | False clue? | Failure |
|---|---|---|---|
| Watchers | No; tablet and needle are in the room | None found | **Silent.** Turning gives only a stone sound, no count of correct ones (`shrine.gd:640-643`) |
| Bells | **Yes.** The song is in the loft; the crypt plaque only says it was taken "upstairs" (`:1018`) | None | First miss: "That is not the round." (`:1041`). Misses 2, 3 and 5+ are **sound only** (`:1039-1043`) |
| Lamps | **Yes.** The pattern is in room 4; the plaque restates the rule, not the pattern (`:27`) | None | Good: "That is not how the other hall burns." (`:720`), hint on the 2nd miss (`:722`) |
| Three doors | No | None | Good: "A shadow follows." / "An echo answers." plus a moth (`:1266-1268`) |
| Long Water fires | No | None | Lighting one fire says nothing (`:1317-1319`); minor |

- Minor decoration: the needle on the boss-room floor (`:1341`) belongs to no riddle.

### F. Gaps and low blocks
| Where | Width (m) | Line |
|---|---|---|
| Nook: ledge to island / island to pile / pile to ledge | 4.5 / 4.5 / 4.5 | `:765-769` |
| Span: ledge to pile 1 / 1 to 2 / 2 to 3 / 3 to ledge | 4.5 / 4.5 / 4.3 / 2.7 | `:1141-1147` |
| Cistern raft hops | 1.0–2.6 | `:905-908` |
| Long Water: ledge to stone / stone to stone / stone to ledge | 4.5 / 4.5 / 4.0 | `:1302` |
| Long Water, stones still down: ledge to fire pile / pile to far ledge | 6.1 / 8.1 | `:1282` |

- **Low blocks:** none found under 2.0 m. Balconies stand 4.3 m above the undercroft floor.
- **Possible skip 1 (untested):** the 6.1 / 8.1 m pair is within calculated reach, but the pile has only about 0.3 m of standing room round its brazier.
- **Possible skip 2 (untested):** strike the crypt tide-stone, then run about 16 m to the well raft before the water closes (about 3.2 s). By arithmetic this just works and would skip the wand gate.

---

## 2. FORGE

### A. Rooms
All are boxes with 6 m walls and a vault to about 8.7 m, except where noted. The header's count of 24 rooms is right.

| # | Room | Footprint | Floor | One idea | Verb | Foes | Path |
|---|---|---|---|---|---|---|---|
| 1 | Cold Hearth | 16×20, 8 m slag band | 0 / slag −1.6 | Light 3 braziers | shoot | – | CP |
| 2 | Anvil Court (hub) | 26×22 | 0 | Hub | fight | 3c s | CP |
| 3 | Smith's Wall | 16×18 | 0 | Count hung tools | count | 2c s m | CP |
| 4 | Smith's Rest | 16×14 | 0 | Touch the answer to a verse | choose | – (2c on a miss) | CP |
| 5 | Slack Tub | 9×10 | 0 | Ash through bars, shard | ash | 2c | OPT |
| 6 | Slag Race | 30×18, 2 banks + channel | 0 / bed −4 | Ring bell, cross stones; later drained | shoot, glide | 2m s | CP |
| 7 | Great Furnace | 16×16 | 0 | Set 3 wheels | count | b 2c | CP |
| 8 | Firebox | 10×8 | 0 | Bolt the pilot through bars | shoot | – | CP |
| 9 | Coal Cellar | 10×12 | 0 | Bolt a pilot, loot | shoot | 2m | OPT |
| 10 | Tempering Room | 12×12 | 0 | Quench in the right order | order | – (c on a miss) | CP |
| 11 | Striker's Floor | 16×16, 4 pillars | 0 | Mini-boss | fight | Striker | CP |
| 12 | Ash Vault | 9×12 | 0 | Ash form | item, ash | – | CP |
| 13 | Barred Cell | 12×12, split by bars | 0 | Ash in; ambush outside the bars | ash, fight | s, then b 2c | CP |
| 14 | Bellows Hall | 22×18, 2 ledges; ceiling 12 | 0 / 4.5 / slag −1.6 | Ride the draft as ash | ash, rise | 2m s | CP |
| 15 | Bellows Loft | 16×12 | 4.5 | Pack | fight | 2c s | CP |
| 16 | Three Flues | 16×14 + 3 shafts (10.5) | 4.5 → 9 | One plate tells the truth | logic, ash | b 2m | CP |
| 17 | Smoke Gallery | 16×12 | 9 | Pack | fight | 2s 2c m | CP |
| 18 | Winch Loft | 12×12 | 9 | Key, drain the race | lever | – | CP |
| 19 | Cinder Pit | 16×14, 4 pillars | −4 | Three sealed waves | fight | 4c / 2s 2m / b 3c | CP |
| 20 | Fire Walk | 16×8 | −4 | Ash through 3 curtains | ash, timing | – | CP |
| 21 | Clinker Vault | 12×12 | −4 | Boss key, warp | none | – | CP |
| 22 | Smith's Door | 10×12 | 0 | Heart pots | none | – | CP |
| 23 | Crucible | 24×24 | 0 | Boss | fight | boss | CP |
| 24 | Last Room | 16×12 | 0 | Mural, exit | none | – | CP |

### B. Critical path
Hearth > court > wall > rest (verse) **KEY k1** > court > **LOCK l1** > race (bell) > furnace > back to the wall to count > wheels > firebox (pilot) > [coal] > tempering **KEY k2** > furnace > **LOCK l2** > Striker > ash vault, **ASH FORM** > court > hearth > cell **KEY k3** > [tub] > wall > bellows hall > **LOCK l3** > loft > flues > smoke > winch loft **KEY k4**, race drained > warp to court > race bed > **LOCK l4** > pit > fire walk > clinker **BOSS KEY bk** > warp to court > **BOSS LOCK bd** > door > Last Fire > last room.

### C. Key and lock spacing
| Key | New rooms, key to lock | Lock to next key (incl. key room) |
|---|---|---|
| k1 → l1 | **0** | 4 (race, furnace, firebox, tempering) |
| k2 → l2 | **0**; the lock is in the room next door | 3 (striker, ash vault, cell) |
| k3 → l3 | **1** (bellows hall; 2 with tub) | 4 (loft, flues, smoke, winch) |
| k4 → l4 | **0** (1 if the drained race bed counts) | 3 (pit, fire walk, clinker) |
| bk → bd | **0** | – |

- **Every key is under 2.** Two warps drop her back at the hub with the key already in hand.

### D. Repeats
- **Same shape and size:** wall, rest, furnace, striker, loft, flues, smoke, pit and last room are all 16 m wide and 12–18 m deep. Striker and pit also share the four-pillar layout.
- **12×12 boxes:** tempering, cell, winch, clinker.
- **Bolt a target ×4:** hearth (3 braziers), race bell, coal pilot, firebox pilot.
- **Ash through a barrier ×7, mostly back to back:** ash vault, hearth bars, cell bars, wall bars, tub, then the draft and flues, then the fire walk.
- **Plain pack fights:** loft, then flues, then smoke gallery, three in a row.

### E. Riddle faults
| Riddle | Far memory? | False clue? | Failure |
|---|---|---|---|
| Braziers | No | None | Nothing to fail |
| Anvil verse | No | **Yes.** The hub's giant anvil fits the verse and does nothing (`forge.gd:644`) | Fair: "That was not what the verse meant." (`:789`) |
| Furnace wheels | **Yes.** Counts are on the wall, 3 rooms back. The plate names the place (`:33`), and Flick reminds her once (`:1027`) | Fallen tools are fair decoys, explained at `:33` | "Something inside the furnace turns over, and coughs." (`:1025`); never says which wheel. The rack text also gives no number (`:772`) |
| Three baths | No | None | "Read the verse again." (`:1085`); does not say which step failed |
| Three flues | No | None | Good: "Not that one." (`:1444`), costs a heart |

- I checked the logic of the baths (oil, brine, water) and the flues (left). Each has exactly one answer.

### F. Gaps and low blocks
| Where | Width (m) | Line |
|---|---|---|
| Hearth slag, straight across | 8.0 | `:598-600` |
| Hearth by way of the brazier island | 2.9 / 2.9 | `:602-606` |
| Race: bank to stone 1 / 1 to 2 / 2 to far bank | 2.7 / 2.6 / 3.9 | `:816` |
| Race with stone 2 sunk | 10.7 (out of reach) | `:816` |
| Bellows Hall: ledge to high ledge, 4.5 m up | 12.0 (ash + draft) | `:1181-1183` |

- **Low blocks:** none found under 2.0 m. Bars are 3.6 m and sit on a layer she cannot catch.
- The hearth can be crossed before the braziers are lit, but the north door and the east bars stay shut, so nothing is skipped.

---

## 3. HEARTWOOD

### A. Rooms
Rooms are wobbly ovals; sizes are full diameters. The header says 30 rooms. The code declares 34 chambers, which I count as 29 distinct rooms.

| Room | Footprint | Floor | Ceiling | One idea | Verb | Foes | Path |
|---|---|---|---|---|---|---|---|
| Threshold | 14×13 | 0 | 6.6 | Burn the plug | burn | – | CP |
| The Shaft (hub) | 26×26 ring, 15 m hole | 0 | 9, open | Hub | none | t | CP |
| Nursery | 20×18 | 0 | 7.2 | Find the lying mother | logic | – (2m on a miss) | CP |
| Forester's Room | 12×10.4 | 0 | 6.3 | Ash in, read the diary | ash, read | – | OPT (holds a Year Room clue) |
| Choir | 20×20 | 0 | 7.2 | Sing back, then upside down | music | – (m on a miss) | CP |
| Feather Walk | 26×11.6 | 0 / 3.3 / 1.75 | 6.8 | Climb a root, glide | climb, glide | 3 dropnests | CP |
| The Pool | 26×26 | −9 | 9, open | Lower hub, lift | none | – | CP |
| Root Stair | 14×14, 2 storeys | −9 → −18 | 7.2 + 9 | Spiral descent | descend | 2m | CP |
| Blind Roots | 22×16 | −18 | 6.8 | Sneak behind the shield | stealth | 2 harks | CP |
| Cistern | 22×22, round pool | −18 | 7.4 | Later floats the egg out | egg, water | 2c 2m | CP |
| Deathwatch Court | 23×23, 4 roots | −18 | 7.0 | Make it charge something solid | use-a-foe | mid-boss | CP |
| First Nest | 15×14 | −18 | 6.8 | Get the egg, egg on a plate | weight | – | CP |
| Taproot | 14×14 | −18 | 6.8 | Tap 1 | lever | 3c | CP |
| Lamp Cell | 16×14 | −18 | 6.4 | Hatch to light 4 lamps | egg, light | 2m | CP |
| Sluice Room | 20×18 | −9 | 7.2 | 3 levers, 3 gates | logic, water | t | CP |
| Amber Hall | 18×16 | −9 | 7.2 | Stand on a plate while the egg floats by | weight, egg | 2c 2m | CP |
| Weigh Room | 16×16 | −9 | 7.2 | Find the light egg in 3 swings | weigh | – (2c on a miss) | CP |
| Year Room | 20×20 | −9 | 7.4 | Lay the egg in the right ring; tap 2 | count | – (2m on a miss) | CP |
| Store | 14×13 | −9 | 6.6 | Float the egg in, shard | egg, water | – | OPT |
| High Ring | 26×26 ring, 19 m hole | 9 | 7.9 | Let the stairs out | lever | 2m c | CP |
| Windgate | 21×11, 2.4 m walkway | 9 | 6.6 | Cross between gusts | timing | – | CP |
| Hanging Nests | about 30×27, open air | 9–9.7 | open | Hop swaying nests | glide | – | CP |
| Far Perch | 9 m disc, open air | 5 | open | One-way glide, egg home | glide, egg | – | CP |
| Whistling Hollow | 18×16 | 9 | 6.8 | Pick the pipe that breathes in | egg, wind | huffer 2c | CP |
| Two Nests | 20×17 + 4 m pit + cell | 9 / 5 | 7.6 | Hatch out to beat a 6 s door; tap 3 | egg, timing | 2c | CP |
| Counterweight Loft | 16×16 + well, landing | 9 → 18 | 9 + 7.4 | Egg up, she goes down | weight, egg | t | CP |
| Crown Stair | 12.4×8 | 18 | 6.4 | Egg in the great door | egg | – | CP |
| The Great Nest | 29×29, 5 m rim | 18 | open | Boss | fight | boss | CP |
| The Empty Nest | 14×13 | 18 | 6.8 | Mural, exit | none | – | CP |

### B. Critical path
Threshold (burn) > Shaft > Nursery **KEY k1** > [Forester] > **LOCK l_choir** > Choir (opens the south knot) > Feather Walk **KEY k2** > Pool > **LOCK l_stair** > Root Stair > Blind Roots > Cistern > Deathwatch > First Nest, **EGG** > Taproot, **TAP 1** > Cistern > Lamp Cell **KEY k3** > back up > **LOCK l_sluice** > Sluice > Amber > Weigh Room **KEY k4** > Amber > **LOCK l_years** > Year Room, **TAP 2** > [Store] > Sluice again > lift > High Ring > Windgate > Hanging Nests > Far Perch **KEY k5** > back > **LOCK l_whistle** > Whistling Hollow > Two Nests, **TAP 3** > Loft > Crown Stair, **GREAT DOOR** (egg + tap 3, no key) > Broodless > Empty Nest.

### C. Key and lock spacing
| Key | New rooms, key to lock | Lock to next key (incl. key room) |
|---|---|---|
| k1 → l_choir | **0** (1 with Forester) | 2 (choir, walk) |
| k2 → l_stair | **1** (Pool) | 7 (stair, blind, cistern, court, nest, taproot, lamp cell) |
| k3 → l_sluice | **0**, after a long climb back | 3 (sluice, amber, weigh) |
| k4 → l_years | **0**; one room back | 5 (years, high ring, windgate, hanging, perch), 6 with Store |
| k5 → l_whistle | **0**, after re-crossing the nests and wind | No more keys; 4 new rooms to the great door |

- **Every key is under 2**, but the stretches from lock to key are long and mixed.

### D. Repeats
- **Same shape and size:** the main cluster is ovals of 16–22 × 14–22 with 6.4–7.4 m ceilings: nursery, choir, blind, cistern, lamp cell, sluice, amber, weigh, years and whistle. The three shaft rings are one shape by design.
- **"Lay the egg, let it travel, hatch" ×5:** Lamp Cell, Amber → Weigh, Store, lift, Whistling pipe. The Store and the lift are back to back.
- **"Leave the egg, go, hatch home" ×3:** Far Perch, Two Nests, Loft. The last two are back to back.
- **Egg or boots on a plate ×3:** First Nest, Amber, Two Nests.
- **"Turn the tap" ×3**, and **"lift the bar" on a door ×5** (walk, weigh, store, two nests, loft).

### E. Riddle faults
| Riddle | Far memory? | False clue? | Failure |
|---|---|---|---|
| Five mothers | No; can be re-heard | None | Good: "That was not the stranger's. Hear them again." (`heartwood_galleries.gd:241`) |
| Choir | No | None | Good: "She answered him upside down." (`:384-385`) |
| Sluices | No | None | Water and boards show the state. No text once the sap runs (`heartwood_sapworks.gd:222-224`) |
| Lift | No; sign in the room | None | **Silent** if the egg is in the bowl but the sluices are wrong (`:139`, `:149`) |
| Nine eggs | No | None | Good; each swing and wrong knock is explained (`:481`, `:516`) |
| Year Room | **Yes.** Year III needs the diary in the optional, ash-barred Forester's Room, a level up. The carving only says "The forester wrote that one down." (`:22`) | None | Names the year she chose, then "does not agree" and resets (`:622`) |
| Pipes | No | None | Wrong pipe just blows the egg back; **no text** (`heartwood_boughs.gd:342-352`) |
| Two Nests | No | None | Door shuts with a ticking warning; no text (`:444-445`) |
| Counterweight | No | None | Wrong pan: **nothing happens, no text** (`:527-543`) |

- The mothers' riddle has exactly one answer (the third).
- Near-false clues: 16 unreachable dressing nests hang among the real platforms (`heartwood_boughs.gd:238-244`), and only one of the three amber blocks can be examined (`heartwood_sapworks.gd:315-320`).

### F. Gaps and low blocks
| Where | Width (m) | Line |
|---|---|---|
| Feather Walk: root top (3.3) to ledge (1.75) | 8.2 | `heartwood_galleries.gd:432-436` |
| Windgate gap | 3.6 | `heartwood.gd:153` |
| Lip to nest 1 / 1 to 2 / 2 to 3 | about 3.1 / 3.1 / 2.9 | `heartwood_boughs.gd:215, 226` |
| Nest 3 to stub / stub to north nest | about 2.9 / 2.3 | `:229-231` |
| North nest to Far Perch, 4.7 m down | about 11.7 | `:231, 262` |

- **DEFECT, low block:** the Feather Walk ledge holding the k2 chest is **1.75 m** high, exactly at her new catch limit (`heartwood_galleries.gd:436-437`). She can jump and pull up from the floor, skipping the root climb and the glide. Raise it above about 2.0 m, or set `no_grab` on it.
- **Could not determine:** whether the egg can be laid in the 0.4–0.8 m of open stream between the hollow log and the Amber Hall's west wall (`heartwood_sapworks.gd:278-306`). If it can, the plate and grating are skipped.

---

## Verdicts

**Shrine:** The rhythm is mild, because three keys are gathered before the first lock and the tide ties the rooms together, though the last lock and the boss lock are only one room apart. The ideas are varied, but the rooms are not: about seven are the same 18 m flat-roofed box, and after the wand it leans on "shoot the far thing".

**Forge:** This has the worst "room, key, room, key" rhythm of the three, with every key at 0 or 1 new rooms from its lock and two warps that hand her straight back to the hub. The first half has varied riddles, but the second half is mostly ash through bars and pack fights in 16 m boxes.

**Heartwood:** Its keys are also spent almost at once (four of five with no new critical-path room between), but the long, mixed stretches between locks, plus taps and the egg door, hide it far better than the Forge does. It is the most varied in shape, height and verb, and its main risk is the egg-travel trick being used about eight times, twice back to back.

---

# SURVEY: Pacing and variety survey: Burnt Keep, Aerie, Under-Stair, Hollow

I read the code only and ran nothing. The tree was being edited while I read, so line numbers may drift.

**How to read this**
- Footprint is 2·rx × 2·rz, before a wobble of up to about 8% (`heartwood_kit.gd:36`).
- Shape comes from exponent `p`: up to 2.4 is **round**, 2.5–3.4 is **squircle**, 3.5 and over is **box**. `sides` gives an N-gon. No room is L-shaped or any other concave plan. Internal walls, pits and cages are the only relief.
- H is ceiling height. In "Foes", – means none.
- CP is on the walked critical path, opt is optional.
- File prefixes: BK = `burntkeep_*`, AE = `aerie_*`, US = `understair_*`, HO = `hollow_*`. All are in `scripts/world/`.
- Small keys are one counter (`dungeon.gd:117-125`). Any key opens any small lock; the ids only matter for saving.
- **Movement limits I derived** from `ember_player.gd:5-29`: glide is 5.5 m/s forward and 1.6 m/s down, about 3.4 m per metre lost. A flat gap from a running jump is about 6 m to land, or about 8 m to catch the edge. Three wingbeats from the floor lift her feet about 9.1 m, plus 0.55 m of catch.

---

## 1. BURNT KEEP (26 rooms)

### A. Rooms

| # | Room | Size, shape | Levels | H | One idea | Verb | Foes | Path |
|---|---|---|---|---|---|---|---|---|
| 1 | Gatehouse | 15×13 box | flat | 7 | arrive, read orders | read | – | CP |
| 2 | Inner Ward | 26×26 12-gon | 0; landing 4.5; stair to 9 | open | hub; mend one stair half, then the other | mend/swap, climb | yes, twice | CP |
| 3 | Guardroom | 20×17 box | flat | 7 | put 5 objects back on their soot shadows (k1) | match | yes | CP |
| 4 | Kitchen | 21×18 box | flat; trap to cellar | 7.4 | egg down the dumb waiter; later the hearth and chimney | egg, fire | yes | CP |
| 5 | Bakehouse | 16×13 squircle | flat | 6.4 | slate clue, shard | read | – | opt (clue) |
| 6 | Red Hall | 27×18 box | dais 0.28 | 9, open | mend the right one of 7 chairs and sit (WORD) | deduce | yes | CP |
| 7 | Gate Court | 29×29 14-gon | flat | 8 crown | boss | fight | boss | CP |
| 8 | The Gate | 16×15 squircle | flat | 7.4 | mural, exit | read | – | CP |
| 9 | Undercroft | 21×18 box | crates 1.05 / 2.1 / 3.1; stair 9 | 9 | climb crates to a crank past blind foes | climb | yes | CP |
| 10 | Gaol | 19×16 box | flat | 6.4 | ash through bars, egg on plate (k2) | ash+egg | yes | CP |
| 11 | Drill Cellar | 24×22 10-gon | flat | 7.5 | Quartermaster; later a mended weight holds a door | fight, weight | mid-boss | CP |
| 12 | Strongroom | 19×16 box | stair 9 | 8 | REKINDLE; mend the stair | item | – | CP |
| 13 | Powder Store | 19×18 box | flat | 7 | mend a screen against the fire jet; leave the plug broken | mend/shield | yes | CP |
| 14 | Cold Cell | 17×17 round | flat | 7 | burst cage (k3), lore | mood | after k3 | CP |
| 15 | Wall-walk | 26×26 ring | ring at 9, hole 19 across | open | mend the 19.6 m bridge | mend | yes | CP |
| 16 | Armoury | 21×18 box | flat; flue | 7.6 | two sentries; then set the coat of arms (ARMS) | weight, dials | yes | CP |
| 17 | Captain's Room | 16×14 squircle | flat | 7 | damper, daybook | lever | – | CP |
| 18 | Chapel | 16×18 squircle | flat | 8.2 | mend the window, read the arms mirrored | light/mirror | yes | CP |
| 19 | Bell Stair | 13×13 octagon | 9 to 18, corbel at 4.6 | 9 | two stair halves with a jump between | mend/swap, climb | – | CP |
| 20 | Portrait Gallery | 21×14 box | flat | 7.4 | mend 3 portraits, seating clue | mend, read | yes | CP as walked |
| 21 | Minstrels' Gallery | 27×18 box | two shelves, 10.8 m void | 7.5 | jump via the mended chandelier (k4) | mend, jump | yes | CP as walked |
| 22 | Battlements | 34.8 ring | 3 arcs, 2 gaps | open | drop the Round off a mended span | timing, use-a-foe | the Round | CP |
| 23 | Leads | 16×20 box | flat | open | drawbridge lever, view | link | yes | CP |
| 24 | Belfry | 13×13 octagon | flat with hole | 8.4 | set the dial, strike the bell (HOUR) | deduce | – | CP |
| 25 | Clock Room | 17×16 10-gon | flat | 8.2 | mend the clock, read the time | mend, read | yes | CP |
| 26 | Beacon | 17×16 10-gon | flat | 8.2 | ride the chimney up; watch-hand | ash ride | – | CP |

### B. Critical path (`walk_burntkeep.gd:575-583`)
- **Below:** wicket → Guardroom shadows → **k1** → **l_kitchen** → dumb waiter → Undercroft → Gaol → **k2** → **l_drill** → Quartermaster → **REKINDLE** → Powder Store → Cold Cell → **k3** → ward stair.
- **Middle:** Armoury sentries → damper → Chapel window → **ARMS** → bridge → **l_gallery** → Portraits → chandelier → **k4** → Red Hall → **WORD** → hearth and flue twice → Beacon → **watch-hand**.
- **Above:** **l_bell** → Bell Stair → Leads → the Round → **k5** (falls to the ward floor) → climb again → **l_clock** → Clock → Belfry → **HOUR** → great door → **Captain** → Gate.
- **Skip:** spend k3 on l_bell and k5 on l_clock, and l_gallery, the Portrait Gallery, the Minstrels' Gallery and k4 are never needed. The chair can be brute-forced.

### C. Keys
"Lock → next key" counts rooms behind the lock, including the key's own room.

| Key | Key → its lock | Lock → next key |
|---|---|---|
| k1 | **0** | 4 (3 without Bakehouse) |
| k2 | **0** (lock is in the same room) | 4 |
| k3 | 4 as walked, **1** minimum | 2 |
| k4 | 2 as walked, **0** minimum | 4 |
| k5 | **0**, after a full re-climb of both stairs | no more keys |

### D. Repeats
- **Same plan stacked:**
  - Kitchen, Undercroft and Armoury are all 21×18 box.
  - Ward and Wall-walk are the same 26 m drum.
  - Bell Stair and Belfry are the same octagon.
  - Clock and Beacon are the same 10-gon.
- **Same size class:** Guardroom, Gaol, Strongroom and Powder Store are all 19–20 × 16–18 box.
- **Same action:**
  - The two-halves stair trick appears twice (Ward, Bell Stair), and both are climbed again for k5.
  - Egg past a barrier comes twice nearly back to back (dumb waiter, Gaol), then again in the Armoury.
  - ARMS and HOUR are both "read it elsewhere, set a dial here".
  - "Mend it and read it" is used for window, portraits and clock.

### E. Riddles

| Riddle | (1) Far memory, no reminder | (2) False clue | (3) Failure |
|---|---|---|---|
| Soot shadows | no | no | one line, once, then silent (`BK ward:372`) |
| Two sentries | no, sign in place | no | silent (`BK upper:217-226`) |
| ARMS | **partly**: Chapel is two rooms off; the burnt banner gives only 1 of 4 quarters (`BK upper:204`) | **yes**: tower/bird/key cloths hang everywhere (`ward:161, 611`), and tower and key signs sit over the great door (`ward:197`) | **silent**, except for the exact mirror image (`upper:292-297`) |
| WORD | **yes**: slate in the Bakehouse and portrait upstairs, neither repeated at the table (`ward:15-16`, `upper:486`) | the "sixth bird" in the Chapel goes nowhere (`upper:430`) | good: names the owner, costs a heart (`ward:660-665`) |
| HOUR | **yes, worst case**: order in ward (`ward:13`), rota in Guardroom (`:14`), clock in Clock Room, dial in Belfry. The plate at the dial omits the "two watches after" rule (`towers:13`) | no | vague: "not that watch's turn" (`towers:387`) |
| Hearth/damper | no | no | good (`ward:481`) |

### F. Gaps and low blocks

| Gap | Width | Note |
|---|---|---|
| Battlement gaps, both | 10.65 m mid-ring, **9.5 m at the inner edge** (`towers:100-106, 119, 147`) | bridged, not glided; about 1.5 m beyond her catch limit |
| Wall-walk void / broken arcs | 19 m / 9.5 m inner (`burntkeep.gd:120-122`) | bridge |
| Minstrels' void | 10.8 m; 3.3 and 3.4 m each side of the chandelier (`upper:586-587, 619`) | jumps |

- No required glide across a gap. The only flight is the 18 m drop for k5.
- I found no gating block under 2.0 m. The Undercroft crates (`cellars:87-89`) are meant to be climbed.

---

## 2. AERIE (29 rooms)

### A. Rooms

| # | Room | Size, shape | Levels | H | One idea | Verb | Foes | Path |
|---|---|---|---|---|---|---|---|---|
| 1–4 | Windpipe ×4 (y −12, 0, 12, 24) | 22×22 round, 12.4 m hole | 12 m apart; stair −12 to 0; shelf at 18.4 | 12 each | ride the column; later 4 shutters | glide, count | – | CP |
| 5 | Masthead | 22×22 round | flat, lid | 13 | hub, lock 5 | link | – | CP |
| 6 | Doorstep | 28×19 round, open side | flat | 10.6 | turn the cowl into the wind | aim | – | CP |
| 7 | Lodge | 17×15 squircle | flat | 7.6 | weather-kite rule, 40 sunstones | read | – | opt (clue) |
| 8 | Fledging Room | 18×18 round | shelf 7.3 | 12 | shard, later, by wingbeats | climb | yes | opt |
| 9 | Vent Hall | 22×18 squircle | balconies 4.8, 6.2 | 10.7 | switch one wind between two vents | wind | 1 lull | CP |
| 10 | Slats | 21×17 squircle | pit 4 deep | 9.8 | ash across the right crosswind lane | ash, read wind | yes | CP |
| 11 | Flue Room | 19×17 squircle | ledge 5.15 | 10.6 | egg up the chimney, set the vane (k1) | egg, aim | yes | CP |
| 12 | Lungs | 24×20 round | flat | 10.7 | clear 3 lulls, open the valve | fight | 3 lulls | CP |
| 13 | Whispering Floor | 22×20 round | gallery 2.9, balcony 5.4 | 10.6 | which hole breathes out (k2) | read wind | – | CP |
| 14 | Kite Room | 21×17 round | flat | 10.6 | match 5 kites to 5 rocks (k3) | match | – | CP |
| 15 | Sail Loft | 23×18 squircle | balcony 4.2 | 10.6 | sail against ballast | weight | yes | CP |
| 16 | Drying Loft | 26×25 round | flat | 17 | Old Patches | fight | mid-boss | CP |
| 17 | Rope Walk | 17×27 squircle | 12.2 m void | 12 | first crossing with UPDRAFT | glide | – | CP |
| 18 | Harness Room | 17×15 round | dais 0.3 | 9.4 | UPDRAFT | item | – | CP |
| 19 | Organ Room | 24×20 squircle | balcony 9 | 16 | three flutes, set the chord | logic | – | CP |
| 20 | Gust Room | 22×22 round | pipes 4 and 7.2; balconies 4.6, 10.4 | 17 | three pulsing winds in turn (k4) | timing | yes | CP |
| 21 | Works | 24×19 squircle | flat | 10.8 | trace a drive back to its wheel | logic | yes | CP |
| 22 | Long Ledge | 30×19 round, open side | flat | 11 | look, then launch | glide | – | CP |
| 23 | Far Stack | 15×14 round | y 31 | open | golden line | item | – | CP |
| 24 | Bunk Loft | 18×25 squircle | 14.8 m void | 10.6 | over one curtain, under the next, no wind | glide | lulls | CP |
| 25 | Quiet Room | 21×19 round | 11.2 m hole; top 7.9 | 10.6 | mend a mast, beat up to the kite | mend, climb | 2 lulls | CP |
| 26 | Cloud Ledge | 22×18 round, open side | flat | 10 | mend the outward cowl | mend, glide | – | CP |
| 27 | Spur | 13×13 round | y 38 | open | swap to the homeward cowl (k5) | mend, glide | – | CP |
| 28 | Harp | 35×35 round | ledge 8.9 | 9 crown | the Hush | fight | boss | CP |
| 29 | Sail-maker's Loft | 17×16 round | flat | 7.6 | mural, exit | read | – | CP |

### B. Critical path (`walk_aerie.gd:693-701`)
- **Low:** cowl → Vent Hall → Slats → Flue → **k1** → **l_lungs** → valve.
- **Lofts:** ride up → Whispering Floor → **k2** → Kite Room → **k3** → **l_sails** → ballast and wedge → **l_dry** → Old Patches → Harness Room, **UPDRAFT** → Rope Walk.
- **Pipes:** shelf → Organ → Gust → **k4** → **l_works** → far vents → Far Stack, golden line → Bunk Loft → Quiet Room, weather kite → four shutters → hook → Flick pulls the pin → lid.
- **Top:** Cloud Ledge → Spur → **k5** → **l_harp** → **the Hush** → exit.

### C. Keys

| Key | Key → its lock | Lock → next key |
|---|---|---|
| k1 | **0** | 3 |
| k2 | **1** (Kite Room), **0** if she goes straight there | 7 to k4 |
| k3 | **1** (Sail Loft) | 6 |
| k4 | **0** | 8 |
| k5 | **0** | no more keys |

### D. Repeats
- **Shape:** five identical 22 m shafts. Vent Hall, Lungs, Whispering Floor, Sail Loft, Organ, Gust and Works are all 22–24 × 18–22 round or squircle. Doorstep and Long Ledge are the same open ledge.
- **Same action:** "ride a column to a high balcony with a lever or chest" appears in Vent Hall, Whispering Floor, Sail Loft, Organ and Gust. **Organ → Gust is back to back.**
- Clearing lulls off vents: Vent Hall, then Lungs, then the boss. Aiming a cowl or vane: Doorstep, then Flue.

### E. Riddles

| Riddle | (1) Far memory | (2) False clue | (3) Failure |
|---|---|---|---|
| Cowl | no | no | one wrong way speaks once; the other two are **silent** (`AE depths:317-319`) |
| Flue vane | no | no | egg slides back; the board explains (`depths:641`) |
| Whispering Floor | no | no | "Wrong one.", once (`lofts:152`) |
| Kites | no, chart in the room | no | **silent**, no partial feedback (`lofts:264-272`) |
| Sail Loft | no | no | good (`lofts:467`) |
| Organ | no | no | good: the ball shows the note |
| Works | no | no | good: every wrong wheel does something (`pipes:483-500`) |
| Four shutters | rule is in the Lodge but **repeated at the post** (`pipes:795`) | no | good: gives the count |
| Fledging perches | not a riddle | **yes**: perches carry numbering dots and coloured streamers that mean nothing (`depths:416-418`) | – |

### F. Gaps

| Gap | Width |
|---|---|
| Rope Walk | 12.2 m (`aerie.gd:135`) |
| Bunk Loft | 14.8 m (`aerie.gd:136`), curtains at `pipes:634` |
| Windpipe hole | 12.4 m (`depths:8`) |
| Quiet Room hole | 11.2 m; about 4.2 m rim to crow's nest (`aerie.gd:137`, `pipes:677`) |
| Long Ledge → chimney 1 → chimney 2 → Far Stack | about 20, 25.3 and 26.8 m to centres; last hop about 19 m to the rim (`pipes:10-12`) |
| Cloud Ledge ↔ Spur | about 38 m rim to rim, both ways (`aerie_crown.gd:7-8, 49, 67`) |
| Gust Room pipe 1 → 2 → 3 | 8.9 and 8.4 m to centres (`pipes:251`) |
| Vent Hall, Sail Loft and Organ columns to their balconies | about 4–8 m |
| Whispering Floor first hop | about 11 m |

The last two rows are estimates that ignore wall wobble.

No gating block under 2.0 m found. **Wingbeat bypasses, by arithmetic only, not tested:**
- **Quiet Room:** the kite platform is 7.9 m up and nearly touches the rim (`pipes:680-688`). Three beats from the floor clear it, so the mast is not needed.
- **Gust Room:** beat up to the 4.6 m balcony, rest, then beat across to 10.4 m (`pipes:277-278`). The pulse timing can be skipped.
- **Organ Room:** the 9.0 m balcony (`pipes:73`) is within three beats plus a catch, so flute 1 is not needed as a lift.

---

## 3. UNDER-STAIR (27 rooms)

### A. Rooms

| # | Room | Size, shape | Levels | H | One idea | Verb | Foes | Path |
|---|---|---|---|---|---|---|---|---|
| 1–4 | Great Stair ×4 (y −9, 0, 9, 18) | 24×24 round, 12.4 m hole | 9 m apart | 9 (8.6 top) | hub; mend the lowest flight | link | y 9 and y −9 | CP |
| 5 | Landing | 11×13 squircle | flat | 7 | arrive | read | – | CP |
| 6 | Old Street | 17×24 squircle | flat | 8.6 | roofed-over street | mood | yes | CP |
| 7 | Parlour | 14×13 box | flat | 6.2 | family tree in wool | read | – | opt (clue) |
| 8 | Tallow's | 15×14 box | loft 4.2 | 8.4 | wings up, ash through bars (k1) | climb, ash | yes | CP |
| 9 | Family Niches | 20×17 box | flat | 7.4 | knock on the right lid (k2); dead man opens the narrow door | deduce, dead | – | CP |
| 10 | Eggshell Room | 19×17 box | pit 2.6 deep | 7.2 | lead a weightless child over a thin floor (k4) | dead, guide | yes | CP |
| 11 | Quiet Hall | 20×18 squircle | two pan holes, 9 m | 7.6 | heavy dead man lowers one pan, lamp rises | weight | – | CP |
| 12 | Night Garden | 22×19 round | pond | 7.8 | one creeper wants dark, one light | light | yes | CP |
| 13 | Lantern Room | 20×18 box | flat | 7.4 | place a lantern so shadows fill three hands | light | yes | CP |
| 14 | Arbour | 14×14 round | flat | 6.6 | great lamp (garden) | breath | – | CP |
| 15 | Bell-works | 23×20 box | breakable floor | 7.6 | three echo circles, strike where they cross (k3) | triangulate | yes | CP as walked |
| 16 | Moulding Room | 19×17 squircle | kiln 4.6 | 7.6 | shard on the kiln | climb | – | opt |
| 17 | Bearers' Court | 24×24 10-gon | flat | 7.8 | the Bearers | fight | mid-boss | CP |
| 18 | Cradle | 13×13 round | flat | 6.4 | SECOND BREATH; dead man holds the door | item, dead | – | CP |
| 19 | Drowned Chapel | 21×20 box | causeway, water 2.6 deep | 7.8 | put four dead in order | order, dead | – | CP |
| 20 | Vestry | 17×16 box | flat | 5.7 | living, dead and egg on three plates | weight, dead | – | CP |
| 21 | Scale House | 20×18 squircle | under Quiet Hall | 9 | hook the chain | lever | yes | CP |
| 22 | Quench | 23×20 box | pool | 9 | where a wrong slab drops her | penalty | – | opt |
| 23 | Ferry Stage | 18×17 squircle | flat | 7.4 | approach | link | yes | CP |
| 24 | Dark Water | 17×30 box | canal 3.2 deep | 7.4 | raise the ferryman and ride | use the dead | – | CP |
| 25 | Far Bank | 17×16 round | flat | 7.6 | great lamp | breath | yes | CP |
| 26 | Long Sleep | 30×30 round | flat | 13 | Wick, the chandler | fight | boss | CP |
| 27 | Root Room | 18×17 round | flat | 8 | mural, map, exit | read | – | CP |

### B. Critical path (`walk_understair.gd:684-691`)
- **Start:** Parlour sampler → Tallow's → **k1** → **l_well** → lids → **k2** → **l_works** → bells → **k3** → **l_bier** → the Bearers → Cradle, **SECOND BREATH**.
- **Lamps 1 and 2:** chapel door → order of going → Vestry → **chapel lamp** → narrow door → Scale House hook → Quiet Hall → **niches lamp**.
- **Lamps 3 and 4:** Eggshell Room → **k4** → Garden → Lantern Room → Arbour → **garden lamp** → **l_stage** → ferry → Far Bank → **far bank lamp**.
- **End:** great door → **Wick** → Root Room.
- **Skip:** spend k2 on l_bier (same landing as l_works) and k4 on l_stage. The Bell-works, l_works and k3 are never needed.
- The Quench can be missed, because the well is open from top to bottom.

### C. Keys

| Key | Key → its lock | Lock → next key |
|---|---|---|
| k1 | **0** | 3 |
| k2 | **1** (the landing at y 0) | **1** (k3 is inside the locked room) |
| k3 | **0** (Quench, stair foot and Moulding Room if she wanders) | 7 as walked, 3 minimum |
| k4 | 3–4 as walked, **1** or less minimum | no more keys |

### D. Repeats
- **Shape:** Family Niches, Eggshell, Quiet Hall, Lantern Room, Scale House and Moulding Room are all about 19–20 × 17–18. Bell-works, Quench and Chapel are all 21–23 × 20 box. There are four identical stair floors.
- **Same action:** "raise a dead man, lead him to a plate, tell him to stay" runs **six times in a row**: Cradle, chapel door, procession (four bodies), Vestry, narrow door, Quiet Hall. The Eggshell Room is a close variant. This is the largest repeat in the four dungeons.
- The four great lamps are blown out the same way, which is the dungeon's theme.

### E. Riddles

| Riddle | (1) Far memory | (2) False clue | (3) Failure |
|---|---|---|---|
| Lids | **yes**: tree is a floor up in the Parlour. The ledger points to it but does not repeat it (`US niches:20`) | no | good: every lid answers, with a hint every third miss (`niches:149`) |
| Bells | no | no | wrong slab drops her in the Quench; only comment is "WET!", once (`works:240`) |
| Narrow door | no | no | **silent** if she stands on the plate herself (`niches:118-123`) |
| Pans | no, the stone says where the hook is | no | good (`niches:342`) |
| Order of going | no, rules in the room | reverse problem: the Old Street painting shows the **exact answer** (`streets:17, 269`) | good: the wrong ones step out (`works:526`) |
| Vestry | no | no | silent, but the plates show what they want |
| Creepers | no | no | visible, no text |
| Lantern | no | no | **silent** if the lantern is right but the wall lamp is still lit (`niches:668`) |

### F. Gaps and low blocks
- No gap is crossed by gliding. The stairwell is 12.4 m across (`streets:11`) but is only dropped through. The canal is 20 m, by boat or swimming (`deeps:100`).
- No gating block under 2.0 m found. Tallow's loft is 4.2 m (`streets:372`) and the kiln 4.6 m (`works:268`).
- Rails of 0.95–1.0 m (`streets:44`, `niches:205`) were always jumpable. Jumping one is the way into the Scale House.

---

## 4. THE HOLLOW (30 rooms)

### A. Rooms

| # | Room | Size, shape | Levels | H | One idea | Verb | Foes | Path |
|---|---|---|---|---|---|---|---|---|
| 1 | Under the Roost | 14×15 round | flat | 7.4 | arrive | read | – | CP |
| 2 | First Ledge | 19×18 squircle | lip | 8.8 | look down | view | yes | CP |
| 3 | The Hall | 20×18 box | gallery 5.2 | 12.4 | light two hung lamps, ash up the draught (k1, coal) | fire, ash | yes | CP |
| 4 | Cloakroom | 18×17 squircle | flat | 6.6 | leave herself on the empty peg | leaving | – | CP |
| 5 | The Bars | 19×19 squircle | flat | 7.4 | be on both sides of the bars | leaving, ash | yes | CP |
| 6 | Stair Head | 15×15 round | 10 m stair | 8.2 | way down | link | – | CP |
| 7 | Attic | 15×15 squircle | flat | 6 | shard | search | yes | opt |
| 8 | The Turn | 15×15 round | stair foot | 10 | way down | link | – | CP |
| 9 | The Font | 22×20 squircle | hole at 4.9 | 8.8 | float the egg through the wall on standing water (coal) | water, egg | yes | CP |
| 10 | Cold Forge | 20×20 box | loft 5 | 13.6 | three bodies: two bellows and a fire (k2, coal) | weight, fire | yes | CP |
| 11 | Second Ledge | 19×19 squircle | lip | 8.6 | launch across the dark | glide | yes | CP |
| 12 | Quiet Room | 16×15 round | flat | 6.4 | shard | search | yes | opt |
| 13 | Third Ledge | 19×19 squircle | lip | 8.6 | landing | view | yes | CP |
| 14 | Swept Room | 18×16 squircle | flat | 7.2 | numbered ash heaps | mood | yes | CP |
| 15 | The Nest | 20×19 round | perch to 7.2, shelf 12.4 | 17 | weigh herself against herself (k3, coal) | weight, climb | yes | CP |
| 16 | The Gate | 16×20 box | flat | 7.6 | gate opens only as she walks away (coal) | egg, distance | – | CP |
| 17 | Likenesses | 23×15 box | flat | 7.4 | eight copied murals | read | yes | CP |
| 18 | Black Floor | 24×24 round | flat | 8.6 | the Other One | fight | mid-boss | CP |
| 19 | The Candle | 15×15 round | 10 m stair | 7.4 | full heal | rest | – | CP |
| 20 | The Landing | 15×15 round | stair foot | 10 | way down | link | – | CP |
| 21 | Long Glass | 24×20 squircle | flat | 8 | three marks with a mirrored double (k4) | mirror, leaving | – | CP |
| 22 | Still Air | 22×20 round | drop; pillar 11.2 | 16.6 | wake three stopped winds in time (coal) | wind, timing | yes | CP |
| 23 | Fourth Ledge | 18×18 squircle | lip | 8.4 | look down | view | yes | CP |
| 24 | The Stair | 17×17 round | 10 m stair | 8.4 | endless until someone waits at the top | leaving | – | CP |
| 25 | The Foot | 17×17 round | stair foot | 10 | coal | fire | – | CP |
| 26 | The Kin | 22×21 squircle | flat | 8.2 | two waves; one can be raised | fight | 2 waves | CP |
| 27 | Warm Room | 16×15 round | pool 4.5 deep | 6.6 | swim under the wall | swim | – | CP |
| 28 | Hearthvale | 30×26 round | flat, lip | 15 | wrong village; ring of seven | listen, count | – | CP |
| 29 | Home | 15×14 round | flat | 6 | light her own hearth | fire | – | opt (not one of the seven, `HO kit:48`) |
| 30 | Bottom of the Dark | 31×31 round | flood, 5 islands | 5 crown | the Hollow King, 4 parts | fight | boss | CP |

### B. Critical path (`walk_hollow.gd:703-712`)
- **y 40:** Hall → **k1** + coal → **l1** → Cloakroom → Bars.
- **y 30:** Font + coal → Forge → **k2** + coal → **l2** → glide across the dark.
- **y 20:** Swept Room → Nest → **k3** + coal → Gate + coal → Likenesses → **l3** → the Other One → Candle.
- **y 10:** Long Glass → **k4** → Still Air + coal → **l4** → endless Stair.
- **y 0 and below:** Foot coal → the Kin → Warm Room → Hearthvale, seven coals open the web → **Hollow King**.
- No new item. The new tool is the ash double she leaves when she hatches.

### C. Keys

| Key | Key → its lock | Lock → next key |
|---|---|---|
| k1 | **0** | 6 |
| k2 | **0** (lock is in the same room) | 4 (5 with Quiet Room) |
| k3 | 2 | 4 |
| k4 | 2 | no more keys (7 rooms follow) |

### D. Repeats
- **Shape:** four near-identical 18–19 m squircle ledges. Four identical 15×15 round stair rooms (Stair Head, Turn, Candle, Landing). Stair and Foot also match.
- **Same action:** **Hall and Forge share the same second half**: two fires → updraft → ash through bars → chest and coal on a caged loft.
- **Cloakroom → Bars is back to back**: leave a double on one plate to hold one door.
- The double is used in seven rooms (Cloakroom, Bars, Forge, Nest, Gate, Glass, Stair). The last five each change the question.

### E. Riddles

| Riddle | (1) Far memory | (2) False clue | (3) Failure |
|---|---|---|---|
| Hall | no | **yes**: "What is born with no mother… ASK HER" is posed as a riddle but has no answer to give (`HO upper:21, 298`) | – |
| Cloakroom | no | seven coloured dresses, count only | good (`upper:403`) |
| Bars, Font | no | no | silent, but visible |
| Forge | no | no | **silent**: fires die 2.6 s after a bellows is left (`upper:132-144`) |
| Nest | no | no | partial, once (`middle:191`) |
| Swept Room | not a riddle | **yes**: numbered rings, one unfinished (`middle:95`) | – |
| Gate | no | no | the line says it (`middle:234`) |
| Likenesses | not a riddle | **yes**: eight pictures before a locked door look like an ordering puzzle (`middle:15-23`) | – |
| Long Glass | no | no | **silent**; stepping back to the door resets it, but no text says so (`lower:153`) |
| Still Air | no | no | red knot speaks once; blue knot is silent (`lower:227-232`) |
| Stair | no | no | good: hint on the fifth loop (`lower:386`) |
| Ring of seven | no | no | good: gives the count left (`lower:549`) |

### F. Gaps

| Gap | Width |
|---|---|
| Second → Third Ledge | about 27.6 m lip to lip, 10 m down (`upper:740`, `middle:71`). Needs about 8 m of height, so roughly 2–3 m spare without wingbeats |
| Still Air, lift → pillar | 10.4 m to centre, about 8.6 m to the rim (`lower:14-15, 218`) |
| Still Air, floor breaks | 5.4 m and about 8 m at the inner edge (`lower:194-195`). The first can be glided, so the wind bridge is not strictly needed |
| Nest, perch → shelf | about 3–6 m across and 5.2 m up (`middle:132, 176`) |
| Hearthvale → Bottom | 12 m drop, no real width |

- No gating block under 2.0 m found. The Forge furnace mouth is a 1.6 m block she can now catch (`upper:109`), but the next top is 4.0 m, so it leads nowhere.
- **Possible bypass, by arithmetic only, not tested:** cage bars top out at about 8.7 m in the Hall (`upper:293`) and 8.65 m in the Forge (`upper:663`). Three beats reach about 9.1 m. If the ceiling allows it, she can fly over both and skip both fire puzzles.

---

## Not determined
- Whether any arithmetic bypass works in play; ceiling collision was not checked.
- Collision heights of `heap()` rubble and `dress_room()` props. Section F covers declared blocks, crates, decks, balconies and rails only.
- Exact room widths after wobble.

## Verdicts
- **Burnt Keep:** The "room, key, room, key" rhythm is strong: k1, k2 and k5 open a door she has already seen with no new room between, and k5 adds a full re-climb. Its puzzles are varied, but many rooms are the same 20 m box, and the HOUR riddle leans on far memory.
- **Aerie:** Every key opens a lock with at most one new room between, but 6–8 rooms separate the later locks from the next key, so the rhythm is noticeable rather than constant. Its puzzles are the most mechanical and mostly give good feedback, but five rooms end in "ride the wind to a balcony" and the room shapes barely differ.
- **Under-Stair:** The key rhythm is worst in the first third (k1, k2 and k3 have 0–1 rooms on nearly every side), then disappears as the four lamps take over. Its ideas are the most distinct on paper, but six straight uses of "lead a dead man to a plate" flatten the middle.
- **The Hollow:** It has the weakest key rhythm of the four: only k1 and k2 are immediate, and the seven coals carry the structure. It is varied in ideas and mood, with three faults: the Hall and Forge share an ending, Cloakroom and Bars are twins, and the ledges and stair rooms are copies.
