# Just Enjoy Nuking Stuff (`J.E.N.S.`)

**[▶ PLAY NOW IN BROWSER & WebXR (GitHub Pages)](https://stbange.github.io/Just-Enjoy-Nuking-Stuff/)**

> *"When diplomacy, precision strikes, and warning shots fail — press the glowing red **J.E.N.S.** button."*  
> Built for **Jens** — a tongue-in-cheek, action-forward *MechWarrior* parody powered by [`stbange/engine`](https://github.com/stbange/engine) (C11 + SDL3 + OpenGL 3.3 / WebGL2 + external Lua 5.1).

---

## CoreUnit — 5 Playable Mercenaries (With Visible Mech Callsigns)

| Mercenary | Callsign (On Mech) | Role | Signature Chassis & Perk |
| :--- | :--- | :--- | :--- |
| **Jack Ware** | **`XRAY`** | Commander | **JM-80 Overlord** — Tactical Uplink (+15% squad limb focus damage) |
| **Meza Jocke** | **`C6P`** | Weapons Specialist | **JM-95 DakkaPrime** — Extra **J.E.N.S. Tactical Mini-Nuke** tubes (4 per drop) |
| **Dr Ben Hedges** | **`DRDOOM`** | Pilot | **JM-55 WraithJet** — High speed/agility & faster orbital/drop transits |
| **Balduin Makau** | **`BLOODMAKER`** | Engineering | **JM-85 ForgeCrusher** — Overclocked double cryo-heatsinks |
| **Steve Strach** | **`FOENX`** | Medic | **JM-65 Patchwork** — **Nano-Weld Repair Beam** welding allied mech limbs mid-battle |

## Key Features

- **100% Seamless First-Person Loop, 3-Act Orbital Gauntlet, Atmospheric Combat Hell-Drop & Truly Infinite Planetary Frontiers (Zero Shortcuts)**: Walk up to the Space Station Contact -> accept a contract -> board the **Orbital Shuttle** and tear through the **232m 3-Act Heavy Metal Orbital Gauntlet** (banking through **5 glowing Slingshot Boost Gates**, blasting **Spiked Crimson Corporate Proximity Mines** & scrap asteroids with twin nose point-defense autocannons for C-Bill salvage bounties, weaving past **Derelict Dreadnought hull ribs** & patrolling **Armored Industrial Freighters**, and locking into the **Jumpship's twin Magnetic Tractor Pylons** beneath the spinning K-F Hyper-Drive Ring and ringed gas giant — or tapping `[E] AUTO-DOCK`) -> explore all **9 compartments of the 142m CoreUnit Jumpship** (Bow Shuttle Hangar, Panoramic Observation Room, Forward Command Bridge & 3D Brass Orrery, 5 Personalized Private Pilot Quarters, `"MERC-MUNCH"` Ship Cantina, Starboard Leisure Lounge & Electric-Turquoise Industrial Hydro-Pool, Midship `18m` Heavy Mech Bay connected straight through an open **`16m × 14m` Mech-Transit Blast Gate** into the `38m` Dropship Docking Silo, and Stern Main K-F Hyper-Drive Engine Room — complete with **off-duty CoreUnit crewmates** and an interactive **3-Track Leisure Jukebox**) -> hyper-jump -> walk up the `10m` ramp into the **3-Section `34×20×36m` Union Dropship** (all 5 full-scale `14m` Mechs, Aft Fusion Engine Room, and walk-up `y = 3.0m` Upper Re-Entry Command Bridge), pilot the **Atmospheric Combat Hell-Drop** (`y = 54m -> 0m`, tearing through storm cloud-break rings & incandescent plasma bow-shock ribbons while banking & blasting rising **Corporate AA Flak Airbursts** for `+350 C-Bills` and touching down on the **30m Octagonal Hot-LZ Blast Pad** for a `+1,000 C-Bill` Feather-Touch bonus) -> climb into your cold-parked `14m` Mech in the **calm Drop Zone (`z = +46m`)** -> run the 3-step startup (`Reactor -> Gyro -> Weapons`) -> march across an **unbounded, cutoff-free streaming world** (`720m × 720m` sliding UV floor + `4.2 km` mountain horizon skirt + infinite `160m × 160m` coordinate-hashed frontier sectors with canyon mesas, biome mega-landmarks & `+1,500 C-Bill` Frontier Salvage Pods) through the **Forward Corporate Recon Picket (`z = -118m`)** into the **Corporate Stronghold (`z = -142m..-250m`)** -> walk back onto the Dropship ramp, blast out of the Hot-LZ, and reverse every step back to the Space Station Contact to get paid (minus hilarious "unscheduled crater creation fees").
- **Tactical Maneuvering Mech Combat, Jump-Jets, Combined-Arms Specialists & Dual-Warhead 3D Nukes**: Decoupled **Leg Heading (`A/D`)**, **Stepped Throttle (`W/S`)**, **Vertical Jump-Jets (`Shift` / `J`, scaled by planetary `gravity_g`)**, **Lateral Vector Dash (`Double-Tap A/D`)**, independent **Upper-Torso Twist & Arm Pitch (`Mouse` / Touch Drag / WebXR)**, **Reticle-Cone Gunnery (`±18°`) & `eng.physics.raycast` Cover** (canyon mesas & skyscrapers block beams while chipping `1.5m` voxel divots; `DRDOOM` railguns pierce light cover), **Directional Shield-Siding (`45°..120°` -> `LT`/`RT` at `0.85x`, `FOENX` port bulwark `0.55x`) & `1.6x` Rear-Armor Backstabs (`> 120°`)**, **5 Bespoke CoreUnit Weapon Signatures** (`XRAY` `+25%` target mark, `C6P` spooling rotary dakka, `DRDOOM` railgun, `BLOODMAKER` reactor-cooking slag-flamer forcing `3.2s` enemy thermal shutdowns, `FOENX` self-mend), **8-Zone Component Crits** (`LT->LA`/`RT->RA` side-torso cascade, `1.25s` legging stagger, and **Golden Precision Salvage Crates** on `HD` headcaps or double-legging), **Emergency Cryo-Coolant Flush (`[R]` / `❄ COOL`, `-55%` heat)**, **Mid-Air Mortar Skeet-Shooting (`+150 C-B`)**, and **Squad Orders (`[Q]` `ESCORT` auto-PD / `FOCUS` signature wingman combo / `HOLD`)**. Hostile Corporate lances field **`SAUCER` Strikers**, **`LOCUST` Twin-Blade Berserkers**, **`SHADOW` ECM Snipers** (`92 m/s` violet sniper bolts + `95m` ECM Jamming Dome countered inside `35m` ECCM range), **`DREAD` Mortar Brawlers**, **Hot-Drop Assault Reinforcements**, and **Multi-Phase `1.28x` `OVERLORD` Bosses** (`80%` DR **Shield Generator Pylons** + `< 45%` CT 3-mortar fan). Toggle **`[G]`** between **Mk-IV Fission Mini-Nukes** (`3.2s` 3D Mushroom Cloud, `12s` `+26 heat/s` molten slag craters & voxel skyscraper fracture) and **Mk-II Clean EMP Warheads** (`$0` collateral fine, Pylon overload & `4.5s` reactor stun).
- **Procedural 5–10 Planet Solar Systems, Active Weather, Shootable Hazard Silos & 6 Contract Types (`eng.gen.*`)**: Every system seed generates 5–10 themed worlds (**Desert Planet** crosswinds drifting mortars/nukes, **Horror Moon** `0.45G` jump-jet flight, **Water Planet** `3x` Gerstner ocean cooling, **Neon Voxel Megacity**, **Volcanic Foundry** telegraphed magma vents, **Glacial Tundra** & **Acid Swamp** `eng.sim.rain` storms, and **Scrapyard Moon** `0.55G`) with **Shootable Cryo-Nitrogen & Volatile Promethium Silos**, **4 Biome Mega-Landmarks**, and **6 Frontier Contract Types**: **Fight**, **Patrol**, **Rescue**, **Assassinate (`OVERLORD` Boss)**, **Convoy Intercept** (`3` Armored Bullion Crawlers), and **Seismic Thumper Defense** (`48s` multi-wave holdout).
- **Heavy Metal Hard-Surface Mechs, "The Rusty Reactor" Bar, 9-Room Full-Hull Jumpship, 3-Section Dropship, Streaming Planetary Battlefields & ElevenLabs Heavy Metal Audio (`360p` Lens)**: Moody single-source practical lighting across every indoor pocket — **"The Rusty Reactor" Space Station Bar** (chamfered wet mahogany L-bar with uranium-green reactor taps, backlit bottles, mech skull trophy, open-front Fixer booth, bolted oxblood booths, Refit Holo-Workbench, CRT arcade, spoked brass Iris Airlock, baked normal maps & **7 articulated Heavy Metal characters**), **Heavy Metal CoreUnit Spacecraft & Orbital Highway** (**Orbital Shuttle** "Iron Dart" chiseled assault ferry & 3-pane mullioned flight deck; **CoreUnit Jumpship** ribbed battleship exterior + **9-room walkable interior** with off-duty CoreUnit crewmates; **Union Spheroid Dropship** monumental `34×20×36m` 3-section interior), **Infinite Heavy Metal Planetary Battlefields** (**4.2 km Mountain Horizon Skirt**, **Canyon Mesas & Ridges**, **4 Biome Mega-Landmarks**, **6 Multi-Shape Voxel Stronghold Blueprints**, **Boss Shield Pylons**, **Cryo/Promethium Silos**, **Armored Convoy Crawlers**, **Seismic Thumper Rigs**, **Precision Salvage Crates**, and multi-material **Corporate `SAUCER`, `LOCUST`, `SHADOW`, `DREAD` & `1.28x` `OVERLORD` Boss Mechs**), plus **5 CoreUnit Heavy Metal mechs**, **5 bespoke 1st-person cockpits**, and **ElevenLabs Heavy Metal SFX & Cyber-Breakbeat Soundtrack**!
- **CoreUnit Combat Arena Mode (4 Tactical Maps, 5 Escalating Waves & Bot-vs-Bot Balanced)**: Deploy any CoreUnit Mech (`XRAY`, `C6P`, `DRDOOM`, `BLOODMAKER`, `FOENX`) in **Solo (1)**, **Lance (3)**, or **Full CoreUnit (5)** format as **Player Pilot** or **AI Bot Watch** (`novice` / `human` / `ace`) from the Main/Pause Menu, Utility Drawer, or diegetic **CRT Arcade Simulator** cabinets in The Rusty Reactor Bar & Jumpship Hydro-Pool Lounge (career save untouched). Battle across **4 distinct Arena Colosseums** — **Solaris Foundry Cauldron** (volcanic heat + magma vents), **Glacial Reactor Colosseum** (high cooling + archways), **Megacity Kill-Box** (destructible voxel towers), and **Scrapyard Moon Pit** (`0.52G` low-gravity + crosswinds) — through **5 empirically balanced waves** (`SAUCER`, `LOCUST`, `SHADOW`, `DREAD`, mid-wave reinforcements, resupply breathers, and the Wave 5 `OVERLORD` + Shield Pylons finale), tuned across **840-match deterministic Bot-vs-Bot simulations** (`scripts/run_arena_sim.py --assert`).
- **Cross-Platform, "J.E.N.S. Pocket Deck" Mobile UI, Menus, Accessibility & Multiplayer**: Windows, Linux, macOS, Browser (Emscripten WebGL2), **Mobile Landscape & Portrait** (context-morphing 4-mode bakelite & phosphor-CRT touch deck with WASM-safe dual-stick turning, `JET` Jump-Jet hold, double-tap `LEGS` vector dash, `❄ COOL` cryo-flush, `☢ FIS / ⚡ EMP` warhead toggle, directional cockpit visor hit-arc, `ECM JAM` paper-doll states, `260m` rim-clamped 360° Tactical Radar with `'X'`/`'P'`/`'C'`/`'T'`/`'S'` blips, `ORD` Squad Order toggle, Own-Mech 8-zone armor, Alpha/Chain toggle, `⚔ CLV` melee cleave, left-handed deck mirror, and real-browser Chrome CDP UI tests), **SDL3 Gamepad**, and **WebXR VR**. Includes full **Main/Pause/Arena/Settings/Debrief/Failure/Co-op Lobby/Comms Log/Credits** modals, **3 persistent career slots**, **4 refit upgrade tracks**, **6 parody Commendations**, **Action / Mercenary / Hardcore** difficulties + assists, live **English / German (`EN`/`DE`)** localization, **Reduced Motion & Colorblind presets**, **1–5P Online Co-op**, and **1–4P Local Split-Screen**.
- **Unbaked Moddable Architecture**: Core engine in C11 (`engine/`), all Lua scripts (`game/scripts/main.lua`), `.obj` meshes (`game/assets/meshes/`), PNG trim textures (`game/assets/textures/`), locales (`game/locales/`), and mods (`mods/big_bada_boom/mod.lua`) live as plain files beside the binary.

---

## Controls

| Action | Desktop (KB + Mouse / Gamepad) | Mobile ("J.E.N.S. Pocket Deck") |
| :--- | :--- | :--- |
| Walk + Strafe / Shuttle & Dropship Bank / Mech Throttle & Legs | `W` `A` `S` `D` / Left Stick | Analog `WALK` Gimbal / Flight Yoke / 5-Notch `THRTL` + `◄ LEGS ►` |
| Mech Jump-Jets / Lateral Vector Thruster Dash | `Shift` (Web) / `J` (Native) · Double-Tap `A`/`D` | Hold `JET` Button · Double-Tap `◄ LEGS ►` |
| Look / Mech Upper-Torso Twist & Arms | `Mouse` / Right Stick | Swipe anywhere on 3D view, drag `LOOK` pad (On-Foot), or hold `◄ AIM ►` (Mech) |
| Fire Weapons (Mech Alpha/Chain, Shuttle & Dropship Nose Cannons) | `Left Click` / `Enter` / `RT` | Circular `FIRE` Trigger / `FIRE CANNON` (Flight) + `ALP/CHN` Toggle |
| Heavy Metal Melee Cleave (0 Heat, Sword Mechs) | `Right Click` / `F` (Web) / `U` (Native) | `⚔ CLV` Button |
| J.E.N.S. Tactical Mini-Nuke / Toggle `FIS` vs `EMP` Warhead | `Space` (Launch) · `G` / `L` (Toggle `FIS`/`EMP`) | 2-Tap Flip-Cover `☢ NUKE` · `☢ FIS / ⚡ EMP` Button |
| Emergency Cryo-Coolant Flush (`-55%` Heat, Clears Shutdown) | `R` / `K` | `❄ COOL` Button |
| Squad Tactical Order (`ESCORT` PD / `FOCUS` Combo / `HOLD`) | `Q` / `I` | `ORD: ESC / FOC / HLD` Button |
| Context Action / Auto-Dock / Touchdown / 3-Switch Ignition / Jukebox / CRT Arena | `E` / Gamepad `A` | Dynamic Backlit Action / `AUTO-DOCK` / `1-2-3` Ignition Switches |
| Heat Override / Exit Mech (EVA) | `E` (when hot / stopped) | Independent `OVR` & `EVA` Buttons |
| Lock Enemy Limb (`HD/CT/LT/RT/LA/RA/LL/RL`) / Pilot | `Tab` / `LB`/`RB` | Tappable 8-Zone Phosphor Paper-Doll + `NEXT` / `PILOT ↻` |
| Align Torso to Legs / `1P/3P` Camera | `C` | `ALIGN TORSO` + Top Visor `1P/3P CAM` |
| Pause / CoreUnit Arena / Settings / Language (`EN`/`DE`) / Credits | `ESC` | Top Visor `⏸` Pause + `⋯` Utility Drawer |
| Toggle Split-Screen (`1P / 2P / 4P`) | `V` / `1` `2` `4` | — |
| Co-op Lobby / WebXR VR / Screenshot / Video Rec / Help | `H` / `F1` / `F12` | Top Visor `⋯` Utility Drawer |

---

## Build, Play & Test Locally

```bash
git clone --recursive https://github.com/stbange/Just-Enjoy-Nuking-Stuff.git
cd Just-Enjoy-Nuking-Stuff

# 1. Build unmodified C11 core engine
cmake -S engine -B engine/build -DCMAKE_BUILD_TYPE=Release
cmake --build engine/build -j

# 2. Play locally (or with the example external mod)
./engine/build/engine --repo-root engine --game game
./engine/build/engine --repo-root engine --game game --mod mods/big_bada_boom

# 3. Host / join 1-5P cross-platform WebSocket co-op (Desktop + Browser together!)
./engine/build/engine --repo-root engine --server --game game --port 7777
./engine/build/engine --repo-root engine --game game --connect ws://127.0.0.1:7777
```

### Quality Gates (OpenSpec, Conformity, >=95% Coverage, 840-Sim Arena Balance & Playtests)

```bash
openspec validate --specs --strict
python3 engine/.agents/skills/engine-conformity-check/scripts/check_conformity.py --strict game
python3 scripts/check_game_coverage.py
python3 scripts/run_arena_sim.py --assert
./engine/build/engine --repo-root engine --headless --doctor --fuzz-seeds 5 --game game
./engine/build/engine --repo-root engine --headless --game game --test tests/arena_playtest.lua --seed 42 --max-frames 900
./engine/build/engine --repo-root engine --headless --game game --test tests/playtest.lua --seed 42 --max-frames 1800
./engine/build/engine --repo-root engine --headless --game game --test tests/mp_playtest.lua --seed 42 --max-frames 200
./engine/build/engine --repo-root engine --headless --game game --test tests/fun_audit.lua --seed 42 --max-frames 40
```

---

## Licenses

- **Code** (C, Lua, Build/Test Scripts, HTML/JS): **MIT License** — see [LICENSE](LICENSE).
- **Art, Textures, Sprites, Writing & Localization**: **CC BY 4.0** — see [LICENSE-ART.md](LICENSE-ART.md) and [game/assets/ATTRIBUTION.md](game/assets/ATTRIBUTION.md).
