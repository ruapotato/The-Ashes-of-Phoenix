# Voice references and casting

Each `.flac` here is the sample a character's voice is cloned from by `tools/voice/generate.py` (Zonos, running on this
machine). Who has which voice, and how they speak, is `tools/voice/cast.json`; this page says where the samples came from.

**No real person's voice is used.** Every sample is an *invented* voice: Zonos, given no speaker to copy, makes one up by
chance (`tools/voice/voice_search.py`). They were chosen by measured pitch (F: sounds like a woman or a child, M: like a
man, then the median pitch in Hz) and by how well Whisper understood them - not by ear, so recast freely.

- `ASHnnn_*.flac`: made for this game on 2026-12-26 with
  `voice_search.py OUT "Good morning. The bridge is down, the kettle is on, and somebody has left a very large egg on the doorstep. I should sit down, if I were you." 144`
  (`nnn` is the number in that search).
- `INVnn_*.flac`: invented the same way in early December 2026 for another project by the same author, and brought over.
- All are 16 kHz mono, cut to ten seconds and a half. `.gdignore` keeps Godot from importing them.

To give somebody another voice, put a sample here (ten seconds of clean speech; a real person's only with their consent),
name it in `cast.json`, and run `tools/voice/run.sh`: only what that person says is made again.

| Speaker | Who | Sample | Delivery (emotion, rate, pitch range) | Effect |
|---|---|---|---|---|
| `narrator` | The storyteller: narration, signs, inscriptions, letters | `INV16_F215.flac` | warm, 13, 45 | - |
| `flick` | Flick, a fledgling phoenix who lives in Ember's hair: small, quick, bright, cheeky | `INV24_F286.flac` | happy, 15, 75 | `rubberband=pitch=1.12` |
| `king` | The Hollow King, the ash of her that did not come back: her own kind of voice, low, slow and burnt out | `INV20_F188.flac` | sad, 10.5, 18 | `rubberband=pitch=0.70,aecho=0.8:0.6:55\|90:0.28\|0.16,lowpass=f=5200` |
| `captain` | The Captain of the Gate, an empty suit of armour: huge, hollow, official | `INV137_M110.flac` | neutral, 11, 18 | `rubberband=pitch=0.9,aecho=0.85:0.7:17\|29:0.25\|0.15` |
| `wick` | Wick, the chandler, nine hundred years tired | `INV43_M126.flac` | sad, 11, 25 | `rubberband=pitch=0.95,aecho=0.8:0.5:60:0.15` |
| `lid` | The dead of the Under-Stair: dry, polite, half asleep | `ASH065_F186.flac` | bored, 11.5, 28 | `aecho=0.8:0.6:45:0.22` |
| `mother` | The wooden mothers in the Heartwood: broody, sharp | `ASH054_F210.flac` | neutral, 13, 45 | - |
| `cael` | Elder Cael: old, slow, kind | `INV109_M117.flac` | warm, 11.5, 30 | - |
| `orra` | Smith Orra: strong, dry, short with everybody | `ASH038_F195.flac` | neutral, 13.5, 40 | - |
| `maren` | Maren, who keeps chicks: motherly | `ASH026_F195.flac` | warm, 13.5, 50 | - |
| `pip` | Pip, a boy who throws stones at phoenixes | `ASH040_F276.flac` | excited, 14.5, 75 | `rubberband=pitch=1.07` |
| `wren` | Wren, a girl who is ALWAYS the phoenix | `INV143_F313.flac` | excited, 14.5, 75 | `rubberband=pitch=1.04` |
| `tolle` | Old Tolle, fisherman: very old, very dry | `ASH059_M111.flac` | bored, 11.5, 25 | - |
| `brandt` | Watchman Brandt: steady, official, fond of her | `ASH000_M133.flac` | neutral, 13, 38 | - |
| `dalla` | Henkeeper Dalla: quick and cheerful | `INV28_F233.flac` | happy, 14, 60 | - |
| `ysolde` | Ysolde of Hearthvale: a calm neighbour | `ASH033_F195.flac` | warm, 13.5, 40 | - |
| `iseult` | Granny Iseult: the oldest woman in the village | `ASH034_F195.flac` | warm, 11.5, 32 | `rubberband=pitch=0.96` |
| `bram` | Bram, a father who has not slept | `ASH066_M148.flac` | warm, 13, 35 | - |
| `hesta` | Hesta, who has just got them all to sleep | `ASH011_F200.flac` | neutral, 13.5, 42 | - |
| `tansy` | Rancher Tansy: broad, warm, sure of herself | `ASH048_F210.flac` | warm, 13.5, 55 | - |
| `voss` | Peddler Voss: hearty | `ASH001_M167.flac` | happy, 13.5, 60 | - |
| `guard` | The gate guard: bored, on duty | `ASH050_M146.flac` | bored, 13, 32 | - |
| `jory` | Jory, who flies kites: young, breathless | `INV05_M162.flac` | excited, 14.5, 75 | `rubberband=pitch=1.06` |
| `miller` | Miller Hobb: slow and solid | `ASH075_M131.flac` | neutral, 12.5, 35 | - |
| `idris` | Caravaner Idris: forty years on the road | `ASH009_M136.flac` | warm, 12, 32 | - |
| `ansel` | Wayfarer Ansel, who collects rumours | `INV44_M147.flac` | warm, 12.5, 45 | - |
| `pell` | Pell the pedlar: soft-spoken, patient | `ASH014_M167.flac` | curious, 13, 45 | - |
| `vessa` | Vessa, stallholder: brisk, teasing | `ASH035_F205.flac` | happy, 14, 60 | - |
| `quill` | Barker Quill, of the shooting gallery: loud, a showman | `INV108_M140.flac` | excited, 14, 85 | - |
| `harrow` | Bellwarden Harrow: old, grave, listening | `INV137_M110.flac` | neutral, 11.5, 28 | - |
| `oda` | Oda the baker: tired and kind | `ASH080_F222.flac` | warm, 13, 40 | - |
| `brill` | Brill the fishmonger: blunt | `ASH020_M136.flac` | neutral, 13.5, 45 | - |
| `fruiterer` | Fruiterer Pell: brisk | `ASH028_M170.flac` | neutral, 13.5, 45 | - |
| `lune` | Draper Lune: quiet, precise, knows more than she says | `ASH006_F222.flac` | curious, 12.5, 35 | - |
| `hask` | Potter Hask: resigned | `ASH070_M140.flac` | bored, 13, 38 | - |
| `anwen` | Marketgoer Anwen: chatty | `INV04_F208.flac` | happy, 14, 60 | - |
| `carter` | Carter Bram: a heavy man, plain | `ASH095_M129.flac` | neutral, 12.5, 32 | - |
| `tibb` | Tibb, a boy in the square | `INV27_F255.flac` | excited, 14, 75 | `rubberband=pitch=1.12` |
| `sorrel` | Sorrel, a girl in the square | `INV09_F290.flac` | excited, 14, 75 | `rubberband=pitch=1.05` |
| `dorrit` | Dorrit Trestle: old, straight, forgives nobody yet | `ASH024_F210.flac` | neutral, 12.5, 35 | - |
| `clem` | Clem Trestle: sorry about the bridge for sixty years | `ASH093_M136.flac` | sad, 12.5, 45 | - |
| `bea` | Bea Trestle, about nine, builds boats | `INV22_F283.flac` | excited, 14.5, 80 | `rubberband=pitch=1.06` |
| `ambrose` | Ambrose, painter: gentle, wandering | `ASH032_M140.flac` | curious, 12, 40 | - |
| `dorcas` | Dorcas, who has swept the step for thirty-one years | `ASH082_F200.flac` | neutral, 12, 32 | - |
| `ned` | Ned the postman: young, anxious to get it right | `ASH090_M163.flac` | warm, 13.5, 42 | - |
| `gil` | Gil, who sells kites: quick, wry | `ASH053_M163.flac` | neutral, 14, 50 | - |
| `hettie` | Hettie, of the wind camp: easy, musical | `ASH047_F210.flac` | warm, 13, 48 | - |
| `nance` | Nance, sailmaker: brisk | `ASH005_F190.flac` | neutral, 13.5, 42 | - |
| `barney` | Barney Tull, who measures the wind: precise, thrilled | `INV35_M149.flac` | curious, 13.5, 60 | - |
| `sukie` | Sukie, a small girl with a kite | `ASH012_F267.flac` | excited, 14.5, 80 | `rubberband=pitch=1.12` |
| `fenn` | Old Fenn: ancient, remembers a girl who flew | `ASH002_M125.flac` | warm, 11.5, 32 | `rubberband=pitch=0.96` |
| `plum` | Surveyor Plum: harassed | `ASH025_M157.flac` | neutral, 13.5, 45 | - |
| `dunstan` | Dunstan of the night watch, who is always cold | `INV32_M140.flac` | sad, 12.5, 38 | - |
| `perrin` | Perrin of the night watch: his feet hurt | `ASH044_M163.flac` | bored, 13.5, 42 | - |
| `bess` | Bess Hollis of the night watch: fond of jackdaws | `ASH074_F205.flac` | warm, 13.5, 45 | - |
| `tam` | Tam Cobb of the night watch: cheerful | `ASH003_M157.flac` | happy, 13.5, 55 | - |
| `marl` | Cook Marl: large and warm | `ASH076_F229.flac` | warm, 13.5, 50 | - |
| `nan` | Nan Rudge, laundress, with hens | `ASH019_F210.flac` | neutral, 13, 45 | - |
| `wat` | Wat, stable lad: whispering to a horse | `ASH037_M168.flac` | warm, 12.5, 38 | `rubberband=pitch=1.06` |
| `ives` | Ives the gardener: peevish | `ASH064_M148.flac` | neutral, 13, 45 | - |
| `odo` | Brother Odo: round, mild, worldly | `ASH061_M140.flac` | warm, 12.5, 42 | - |
| `lottie` | Lottie, counting to a hundred | `INV07_F269.flac` | happy, 14, 75 | `rubberband=pitch=1.12` |
| `jem` | Jem, hiding | `INV101_F258.flac` | excited, 14, 70 | `rubberband=pitch=1.14` |
| `agnes` | Agnes Dole, who keeps the graves: chatty, unshockable | `ASH072_F222.flac` | warm, 13, 48 | - |
| `nestwarden` | Nestwarden Ysolde: old, sharp, formal | `ASH051_F229.flac` | neutral, 12.5, 35 | - |
| `hob` | Hob, cook of Highbough: jolly | `ASH030_M167.flac` | happy, 13.5, 60 | - |
| `linnet` | Linnet, a girl of the treetops | `ASH010_F242.flac` | excited, 14.5, 80 | `rubberband=pitch=1.14` |
| `corrie` | Corrie, of the treetops: young, wondering | `ASH041_F235.flac` | curious, 13.5, 55 | - |
| `dilly` | Dilly Farrow, of the baths: loud and jolly | `ASH036_F205.flac` | happy, 14, 70 | - |
| `enoch` | Old Enoch, miner: gravel and jokes | `INV131_M136.flac` | warm, 12, 38 | `rubberband=pitch=0.94` |
| `marta` | Marta Gudge, engineer: impatient, exact | `ASH089_F210.flac` | neutral, 14, 48 | - |
| `otho` | Otho Peck, who grows leeks: proud | `ASH052_M138.flac` | happy, 12.5, 48 | - |
| `cuthbert` | Cuthbert Rowe, shopkeeper: gloomy, exact | `ASH069_M160.flac` | bored, 13, 38 | - |
| `winnow` | Mrs Winnow, of the inn: comfortable | `ASH023_F222.flac` | warm, 12.5, 42 | - |
| `rhoda` | Rhoda, washerwoman: outraged | `ASH027_F229.flac` | surprise, 14, 65 | - |
| `silas` | Silas Grice, lamplighter: old and careful | `INV19_M161.flac` | neutral, 12, 35 | `rubberband=pitch=0.93` |
| `perkin` | Perkin, a small boy without a coat | `ASH063_F242.flac` | excited, 14.5, 85 | `rubberband=pitch=1.18` |
| `eben` | Eben, who shut himself in for eleven years: old, dry, gentle | `ASH075_M131.flac` | warm, 12, 38 | `rubberband=pitch=0.95` |
| `corm` | Corm, old sailor | `ASH013_M146.flac` | warm, 12, 38 | `rubberband=pitch=0.95` |
| `dob` | Dob, a big young fisherman | `ASH056_M148.flac` | happy, 13.5, 55 | - |
| `tuck` | Tuck, a boy who knows boats | `ASH045_F242.flac` | excited, 14.5, 80 | `rubberband=pitch=1.16` |
| `nell` | Nell, who can hold her breath for fifty | `INV14_F241.flac` | happy, 14, 75 | `rubberband=pitch=1.18` |
| `ishbel` | Ishbel, headwoman of Slackwater: plain, weighty | `ASH086_F210.flac` | neutral, 12.5, 38 | - |
| `merrin` | Merrin, chandler: shrewd | `ASH007_F200.flac` | neutral, 13.5, 42 | - |
| `halden` | Halden, lighthouse keeper | `ASH042_M167.flac` | warm, 12.5, 38 | `rubberband=pitch=0.96` |
| `moll` | Moll, ferrywoman: goes round in circles, minds a little | `ASH039_F200.flac` | warm, 13.5, 50 | - |
| `hessie` | Hessie, of the inn called the Dry Bed | `ASH046_F210.flac` | happy, 13.5, 55 | - |
