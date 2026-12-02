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

- **100% Seamless First-Person Loop (Zero Shortcuts)**: Walk up to the Space Station Contact -> accept a contract -> board the **Orbital Shuttle** and fly across space to the **CoreUnit Jumpship** -> walk to the Bridge 3D Solar System Holomap and hyper-jump -> board the **Union Dropship**, pilot the fiery atmospheric drop -> climb the Mech Bay gantry into your 14m Mech -> run the 3-step startup (`Reactor -> Gyro -> Weapons`) -> fight / patrol / rescue (including on-foot EVA!) -> walk back onto the Dropship ramp and reverse every step back to the Space Station Contact to get paid (minus hilarious "unscheduled crater creation fees").
- **Classic MechWarrior Feel**: Decoupled **Leg Heading (`A/D`)**, **Stepped Throttle (`W/S`: `-33% / 0% / +33% / +66% / +100%`)**, independent **Upper-Torso Twist & Arm Pitch (`Mouse` / Touch Drag / WebXR)**, **8-Zone Limb Targeting (`HD/CT/LT/RT/LA/RA/LL/RL`)** with 6-DOF severed weapon arms, **Reactor Heat & Override** (3x cooling when standing knee-deep in **Gerstner Ocean Water**), and **J.E.N.S. Tactical Mini-Nukes** fracturing destructible 3D voxel cities with **Planck blackbody fireballs & soot smoke**.
- **Procedural 5–10 Planet Solar Systems (`eng.gen.*`)**: Every system seed generates 5–10 themed worlds including **Desert Planet**, **Horror Moon**, **Water Planet**, **Neon Voxel Megacity**, **Volcanic Foundry**, **Glacial Tundra**, **Acid Swamp**, and **Scrapyard Moon** with **Fight**, **Patrol**, and **Rescue** contracts.
- **Heavy Metal Hard-Surface Mechs, "The Rusty Reactor" Bar, 7 Bar Characters & Five Bespoke Cockpits (`360p` Lens)**: Moody single-source practical lighting — **"The Rusty Reactor" Space Station Bar** features dark riveted bulkhead ribs, exposed brass pipes, hanging chains, rotating exhaust fans, wet specular diamond-plate steel floors (`wetness = 0.34`), a 45° chamfered mahogany L-bar (`wetness = 0.48`) with glowing uranium-green reactor beer taps, backlit 3-tier glowing liquor shelves, mounted horned Corporate Mech skull trophy, open-front shady Fixer booth with rotating planet holo & contract slate, bolted oxblood-leather booths, Mech Refit Holo-Workbench, CRT arcade cabinet, spoked brass Iris Airlock, baked tangent-space normal maps (`bar_trim_n.png`, `bar_floor_n.png`, `npc_atlas_n.png`), and **7 articulated Heavy Metal characters** (`Bitchin' Jensy`, `Vex`, and all 5 CoreUnit pilots with active-pilot seat swapping, head tracking & idle actions) lit exclusively by colorful neon signs/tubes and localized pendant spotlights. All **5 CoreUnit mechs** feature faceted hard-surface multi-material `.obj` rigs (`armor`, bare metal, HDR emissive) with `256×256` weathered albedo & baked normal maps, oversized spinning rotary cannons, zero-heat melee swords, **5 bespoke 1st-person cockpits**, 3D weapon beams, and ballistic arcing Mini-Nukes!
- **Cross-Platform, "J.E.N.S. Pocket Deck" Mobile UI, Menus, Accessibility & Multiplayer**: Windows, Linux, macOS, Browser (Emscripten WebGL2), **Mobile Landscape & Portrait** (context-morphing 4-mode bakelite & phosphor-CRT touch deck with WASM-safe dual-stick turning, 360° Tactical Radar, Own-Mech 8-zone armor, Alpha/Chain fire toggle, `⚔ CLV` melee cleave, left-handed deck mirror, and real-browser Chrome CDP UI tests), **SDL3 Gamepad**, and **WebXR VR**. Includes full **Main/Pause/Settings/Debrief/Failure/Co-op Lobby/Comms Log/Credits** modals, **3 persistent career slots** (with corrupt-save recovery), **4 refit upgrade tracks** (`Heatsinks`, `Armor`, `Gyro`, `Nuke Rack`), **6 parody Commendations**, **Action / Mercenary / Hardcore** difficulties + assists, live **English / German (`EN`/`DE`)** localization, **Reduced Motion & Colorblind presets**, WebAudio + haptics, **1–5P Online Co-op** (`ws://`/`wss://`, mod checksum validation, quick-comms & AI disconnect takeover), and **1–4P Local Split-Screen**.
- **Unbaked Moddable Architecture**: Core engine in C11 (`engine/`), all Lua scripts (`game/scripts/main.lua`), `.obj` meshes (`game/assets/meshes/`), PNG trim textures (`game/assets/textures/`), locales (`game/locales/`), and mods (`mods/big_bada_boom/mod.lua`) live as plain files beside the binary.

---

## Controls

| Action | Desktop (KB + Mouse / Gamepad) | Mobile ("J.E.N.S. Pocket Deck") |
| :--- | :--- | :--- |
| Walk + Strafe / Mech Stepped Throttle & Leg Rudder | `W` `A` `S` `D` / Left Stick | Analog `WALK` Gimbal / 5-Notch `THRTL` Rail + `◄ LEGS ►` |
| Look / Mech Upper-Torso Twist & Arms | `Mouse` / Right Stick | Swipe anywhere on 3D view, drag `LOOK` pad (On-Foot), or hold `◄ AIM ►` (Mech) |
| Fire Weapons (Alpha / Chain Mode) | `Left Click` / `Enter` / `RT` | Circular `FIRE` Trigger + `ALP/CHN` Toggle |
| Heavy Metal Melee Cleave (0 Heat, Sword Mechs) | `Right Click` / `F` (Web) / `U` (Native) | `⚔ CLV` Button |
| J.E.N.S. Tactical Mini-Nuke / Thruster Boost | `Space` | 2-Tap Flip-Cover `☢ NUKE` / `AFTERBURNER` |
| Context Action / 3-Switch Mech Ignition | `E` / Gamepad `A` | Dynamic Backlit Action Button / `1-2-3` Ignition Switches |
| Heat Override / Exit Mech (EVA) | `E` (when hot / stopped) | Independent `OVR` & `EVA` Buttons |
| Lock Enemy Limb (`HD/CT/LT/RT/LA/RA/LL/RL`) / Pilot | `Tab` / `LB`/`RB` | Tappable 8-Zone Phosphor Paper-Doll + `NEXT` / `PILOT ↻` |
| Align Torso to Legs / `1P/3P` Camera | `C` | `ALIGN TORSO` + Top Visor `1P/3P CAM` |
| Pause / Settings / Language (`EN`/`DE`) / Credits | `ESC` | Top Visor `⏸` Pause + `⋯` Utility Drawer |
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

### Quality Gates (OpenSpec, Conformity, >=95% Coverage & Automated Playtests)

```bash
openspec validate --specs --strict
python3 engine/.agents/skills/engine-conformity-check/scripts/check_conformity.py --strict game
python3 scripts/check_game_coverage.py
./engine/build/engine --repo-root engine --headless --doctor --fuzz-seeds 5 --game game
./engine/build/engine --repo-root engine --headless --game game --test tests/playtest.lua --seed 42 --max-frames 1800
./engine/build/engine --repo-root engine --headless --game game --test tests/mp_playtest.lua --seed 42 --max-frames 200
./engine/build/engine --repo-root engine --headless --game game --test tests/fun_audit.lua --seed 42 --max-frames 40
```

---

## Licenses

- **Code** (C, Lua, Build/Test Scripts, HTML/JS): **MIT License** — see [LICENSE](LICENSE).
- **Art, Textures, Sprites, Writing & Localization**: **CC BY 4.0** — see [LICENSE-ART.md](LICENSE-ART.md) and [game/assets/ATTRIBUTION.md](game/assets/ATTRIBUTION.md).
