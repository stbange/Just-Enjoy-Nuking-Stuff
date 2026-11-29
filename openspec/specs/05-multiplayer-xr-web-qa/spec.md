# Multiplayer, WebXR, Mobile Touch, Moddability, and Automated QA Specification

## Purpose
Defines 1–5 player cross-platform online co-op, 1–4 player local split-screen, AI CoreUnit wingmen, WebXR cockpit support, automatic mobile touch controls, unbaked external assets/mods, >=95% unit test coverage, automated playtests, and main-branch GitHub Pages delivery.

## Requirements

### Requirement: 1 to 5 Player Cross-Platform Co-op, Split-Screen, and AI Wingmen
The game SHALL run in singleplayer, 1–4 player local split-screen (`eng.camera.set_split`), or 1–5 player cross-platform online co-op (`eng.mp.create_server` / `eng.mp.create_client` over binary WebSockets `ws://`/`wss://`) syncing system seed, crew callsigns, pocket IDs, mech leg/torso poses, limb health, and voxel nuke events. Any CoreUnit crew slot not occupied by a human player SHALL be piloted by a role-aware AI wingman.

#### Scenario: Authoritative loopback server synchronizes crew positions and AI wingmen
- **WHEN** a server and client connect via `eng.net.start_loopback()` (or `--server` and `--connect ws://...`)
- **THEN** the server assigns a CoreUnit character slot, broadcasts the shared system seed and authoritative state snapshots, and AI wingmen operate the remaining unfilled CoreUnit mechs

### Requirement: Unbaked External Game Folder, Mods, Dual Licensing, and Web/WebXR Delivery
All game Lua scripts, JSON locales, textures, sprites, and mods SHALL reside unbaked in `game/` and `mods/` beside the unmodified `engine/` C11 core, licensed MIT for code and CC BY 4.0 for art. The Web build SHALL deploy directly to GitHub Pages from `main` with `index.html` launching the fullscreen Web/WebXR player, automatic mobile touch controls, and a top-of-README link.

#### Scenario: External mod overlay modifies weapon tuning without C recompilation
- **WHEN** the engine launches with `--game game --mod mods/big_bada_boom`
- **THEN** `mod.lua` hooks `eng.mod.on("jens:init_data", ...)` and adjusts nuke/weapon parameters live with zero C rebuild

### Requirement: Strict Automated Testing, >= 95% Coverage, and Fun Evaluation Gate
Every commit on `main` SHALL pass `openspec validate --specs --strict`, `check_conformity.py --strict game`, `--headless --doctor --fuzz-seeds 5 --game game`, automated headless playtests covering the full seamless 1st-person loop and loopback multiplayer, `>= 95.0%` Lua line coverage across `game/scripts/*.lua`, and quantitative `game-fun-evaluator` checks.

#### Scenario: Automated test suite verifies coverage and full seamless loop
- **WHEN** CI runs unit tests, coverage analysis, and headless playtests on `game/`
- **THEN** Lua line coverage meets or exceeds `95.0%`, Spatial Doctor reports zero errors across fuzz seeds, and the automated playtest completes an end-to-end contract cycle
