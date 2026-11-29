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
- **"Atomic Bubble-Steel" Shady Retro-Industrial 3D Style (`360p` Lens)**: Moody single-source practical lighting — **"The Rusty Reactor" Space Station Bar** is lit by colorful behind-the-bar neon tubes, backlit glowing bottles, and warm downward pendant spotlights over the Fixer's table and diner booths (curved mahogany & chrome bar counter, swivel barstools, rotating ceiling fans & iris airlock), **5 distinct sculpted rounded CoreUnit mech chassis** (`XRAY` knight, `C6P` siege egg with dorsal warheads, `DRDOOM` digitigrade sprinter, `BLOODMAKER` cryo-coil foundry walker, `FOENX` rescue capsule), curved 1st-person cockpit with moving throttle lever & hinged glass nuke cover, 3D weapon beams, and ballistic arcing Mini-Nukes!
- **Cross-Platform, "J.E.N.S. Pocket Deck" Mobile UI & Multiplayer**: Windows, Linux, macOS, Browser (Emscripten WebGL2), **Mobile Landscape & Portrait** (context-morphing 4-mode bakelite & phosphor-CRT touch deck with WASM-safe dual-stick turning and real-browser Chrome CDP UI tests), and **WebXR VR**, supporting **1–5P Online Co-op** (`ws://`/`wss://`), **1–4P Local Split-Screen**, and AI CoreUnit wingmen.
- **Unbaked Moddable Architecture**: Core engine in C11 (`engine/`), all Lua scripts (`game/scripts/main.lua`), `.obj` meshes (`game/assets/meshes/`), PNG trim textures (`game/assets/textures/`), locales (`game/locales/`), and mods (`mods/big_bada_boom/mod.lua`) live as plain files beside the binary.

---

## Controls

| Action | Desktop (KB + Mouse) | Mobile ("J.E.N.S. Pocket Deck") |
| :--- | :--- | :--- |
| Walk + Strafe / Mech Stepped Throttle & Leg Rudder | `W` `A` `S` `D` / Arrows | Analog `WALK` Gimbal / 5-Notch `THRTL` Rail + `◄ LEGS ►` |
| Look / Mech Upper-Torso Twist & Arms | `Mouse` (Click to lock, `ESC` unlock) | Swipe anywhere on 3D view, drag `LOOK` pad (On-Foot), or hold `◄ AIM ►` (Mech) |
| Fire Weapons | `Left Click` / `Enter` | Circular `FIRE` Trigger |
| J.E.N.S. Tactical Mini-Nuke / Thruster Boost | `Space` | 2-Tap Flip-Cover `☢ NUKE` / `AFTERBURNER` |
| Context Action / 3-Switch Mech Ignition | `E` | Dynamic Backlit Action Button / `1-2-3` Ignition Switches |
| Heat Override / Exit Mech (EVA) | `E` (when hot / stopped) | Independent `OVR` & `EVA` Buttons |
| Lock Enemy Limb (`HD/CT/LT/RT/LA/RA/LL/RL`) / Pilot | `Tab` | Tappable 8-Zone Phosphor Paper-Doll + `NEXT` / `PILOT ↻` |
| Align Torso to Legs / `1P/3P` Camera | `C` | `ALIGN TORSO` + Top Visor `1P/3P CAM` |
| Toggle Split-Screen (`1P / 2P / 4P`) | `V` / `1` `2` `4` | — |
| Co-op / WebXR VR / Screenshot / Video Rec / Help | `H` / `F1` / `F12` | Top Visor `⋯` Utility Drawer |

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
