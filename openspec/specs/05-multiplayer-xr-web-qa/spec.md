# Multiplayer, WebXR, Platform Resilience, Moddability, and Automated QA Specification

## Purpose
Defines 1–5 player cross-platform online co-op (with lobbies, reconnection, quick-comms, and mod checksums), 1–4 player local split-screen, gamepad/platform resilience, WebXR cockpit support, unbaked assets/mods, Credits/licensing, runtime error recovery, and automated QA gates.

## Requirements

### Requirement: 1 to 5 Player Co-op Lobbies, Reconnection, Quick-Comms, and AI Wingmen
The game SHALL support singleplayer, 1–4P split-screen (`eng.camera.set_split`), and 1–5P WebSocket co-op (`eng.mp`) with a pre-drop lobby for CoreUnit pilot picking, ready-up, and shareable `?server=` invites. The authoritative server SHALL verify protocol and mod checksums, rate-limit client actions, hand disconnected mechs to AI wingmen with reconnect handback, and relay quick-comms/chat with host mute/kick.

#### Scenario: Authoritative server handles pilot selection, disconnect AI takeover, and reconnect
- **WHEN** a client joins via loopback/WebSocket, picks a CoreUnit pilot, disconnects mid-combat, and reconnects with its slot token
- **THEN** an AI wingman seamlessly pilots the mech while disconnected, and reconnecting restores human control of the exact mech

#### Scenario: Incompatible mod checksum is rejected cleanly on handshake
- **WHEN** a client with mismatched mod tuning connects to an authoritative server
- **THEN** the server rejects the handshake with a clear version/mod mismatch notice

### Requirement: WebXR Cockpit Immersion, Controls, and Comfort
On WebXR-capable browsers, the Web player SHALL provide an Enter/Exit VR action rendering stereo 6-DOF cockpit views at seated eye height (`eng.xr.set_mode("cockpit")`), SHALL support head-tracked look, VR controller or gaze aim/fire/interact, and one-button seated recentering, and SHALL disable cockpit gait bob (with optional motion comfort vignette) while VR is active.

#### Scenario: Entering and recentering WebXR in a Mech cockpit
- **WHEN** a player activates Enter VR inside a Mech cockpit and triggers Recenter
- **THEN** stereo rendering aligns to seated pilot eye height, cockpit head-bob disables for comfort, and exiting VR cleanly restores flat-screen rendering

### Requirement: Full Gamepad Support, Live Input Switching, and Platform Resilience
The game SHALL support standard dual-stick gamepads (`eng.input.player_*`) across all gameplay pockets and menus without requiring a mouse, SHALL hot-switch seamlessly among KB+M, Gamepad, Touch, and WebXR, SHALL unlock WebAudio on first user gesture, SHALL auto-pause single-player on active gamepad disconnect, and SHALL show recovery UI on WebGL2 context loss.

#### Scenario: Disconnecting an active gamepad auto-pauses single-player play
- **WHEN** an active gamepad disconnects during single-player combat
- **THEN** the game pauses automatically with a notice and allows resuming via reconnected gamepad or keyboard/mouse

### Requirement: Unbaked External Assets, Mods, Credits, and Dual Licensing
All game Lua scripts, JSON locales, meshes, textures, and mods SHALL reside unbaked in `game/` and `mods/` beside unmodified `engine/`, licensed MIT for code and CC BY 4.0 for art. The running game SHALL include an in-game Credits & Licenses screen attributing authors, CC BY 4.0 art, and third-party dependencies (`stbange/engine`, SDL3, LuaJIT, Emscripten, ProggyClean), deployed to GitHub Pages from `main`.

#### Scenario: External mod hooks live data and Credits screen lists all attributions
- **WHEN** the game runs with `--mod mods/big_bada_boom` or the player opens Credits & Licenses
- **THEN** the mod adjusts weapon tuning with zero C rebuild and Credits displays MIT, CC BY 4.0, and third-party library notices

### Requirement: Runtime Performance Budgets, Error Recovery, and Build Version
The game SHALL target `>= 60 FPS` on desktop, `>= 30 FPS` on mid-range mobile WebGL2, and `>= 72 FPS` in WebXR within engine caps (`<= 16` lights, `<= 64` actions). Fatal or partial runtime errors (unsupported WebGL2, failed HTTP asset fetch, broken mod, WebSocket loss) SHALL display user-facing recovery UI (Retry, Safe Mode without mods, Diagnostic Log download), and game + `engine_version` SHALL be visible in menus.

#### Scenario: Broken mod or failed Web asset fetch surfaces recoverable error UI
- **WHEN** a mod raises a Lua error or a Web asset fails HTTP fetch
- **THEN** a clear error overlay names the failure and offers Retry, Safe Mode, or Diagnostic Log export

### Requirement: Strict Automated Testing, >= 95% Coverage, and Fun Evaluation Gate
Every commit on `main` SHALL pass `openspec validate --specs --strict`, `check_conformity.py --strict game`, `--headless --doctor --fuzz-seeds 5 --game game`, headless end-to-end and multiplayer playtests, `>= 95.0%` Lua line coverage across all `game/scripts/*.lua`, and quantitative `game-fun-evaluator` thresholds (`SkillGap >= 0.40`, `H_norm >= 0.40`, `fun_score >= 0.45`).

#### Scenario: Automated CI suite enforces coverage, doctor, playtests, and fun thresholds
- **WHEN** CI runs coverage, Spatial Doctor, playtests, and Fun Audit on `game/`
- **THEN** aggregate `game/scripts/*.lua` line coverage is `>= 95.0%`, Doctor reports zero errors, playtests pass, and Fun Audit meets all thresholds
