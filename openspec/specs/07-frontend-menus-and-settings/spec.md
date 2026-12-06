# Front-End Menus, Settings, Waypoints, and In-Game Help Specification

## Purpose
Defines the player-facing shell: loading progress, Main and Pause menus, focus auto-pause, confirmation dialogs, persistent Graphics/Audio/Controls/Gameplay settings, 3D objective waypoints, contextual hints, device-aware prompts, and in-game Controls/Help reference.

## Requirements

### Requirement: Title Screen, Loading Progress, and Main Menu
The game SHALL display an asset/WASM loading progress indicator on Web startup, followed by a Main Menu offering Continue (when a career save exists), New Career, Save Slots, Co-op Join, Settings, Credits, and Quit (on native desktop platforms).

#### Scenario: First-time web player sees loading progress and starts a New Career
- **WHEN** a player opens the Web build with no saved career
- **THEN** a progress bar tracks unbaked asset downloads until boot finishes and presents the Main Menu with New Career, Co-op Join, Settings, and Credits

### Requirement: Pause Menu, Focus Auto-Pause, and Destructive Confirmations
The game SHALL pause single-player simulation via `Escape` or a Pause button to show Resume, Settings, Controls/Help, Comms Log, Restart Contract (on planet), Return to Main Menu, and Quit, SHALL auto-pause single-player play on tab switch, focus loss, or mobile backgrounding, and SHALL require confirmation before destructive actions (overwriting/deleting a save, abandoning a contract, or resetting defaults).

#### Scenario: Tab switch or mobile backgrounding auto-pauses single-player combat
- **WHEN** the player switches tabs or backgrounds the browser during single-player combat
- **THEN** game simulation freezes and returning displays the Pause Menu with Resume ready

#### Scenario: Destructive save overwrite prompts for confirmation
- **WHEN** the player chooses New Career on an occupied save slot
- **THEN** a confirmation modal asks for explicit Confirm or Cancel before clearing existing career data

### Requirement: Persistent Graphics, Audio, Controls, and Gameplay Settings
The game SHALL provide a persistent Settings menu (Apply, Cancel, Reset to Defaults, stored separately from career saves) configuring Graphics (pixel-height quality `240p`/`360p`/`480p`, noir brightness/gamma, fullscreen/window), Audio (Master/Music/SFX/Voice sliders + Mute), Controls (look sensitivity, Y-axis invert, haptics, Web keybinds / native presets), and Gameplay (difficulty `Action`/`Mercenary`/`Hardcore`, language `en`/`de`, HUD scale, head-bob).

#### Scenario: Modified settings apply immediately and persist across restart
- **WHEN** the player raises noir brightness, enables Y-axis invert, selects German (`de`), and clicks Apply
- **THEN** lighting, camera pitch, and UI language update immediately and remain restored on next launch

#### Scenario: Reset to Defaults restores factory settings
- **WHEN** the player confirms Reset to Defaults in Settings
- **THEN** all Graphics, Audio, Controls, and Gameplay options return to documented defaults

### Requirement: Objective Waypoints, Contextual Prompts, and In-Game Controls Reference
The game SHALL display a persistent current-objective banner and 3D world-space waypoint marker across all 6 pockets, SHALL show contextual first-time hints for new mechanics, SHALL match all on-screen control prompts to the active input device (`KB+M`, `Touch`, `Gamepad`, or `WebXR`), and SHALL provide an in-game Help / Controls Reference overlay (`H` / `F1` / Pause / Utility Drawer).

#### Scenario: Active input switch updates prompts while objective waypoint tracks the next door
- **WHEN** a player accepts a contract and switches between keyboard/mouse, touch, or gamepad
- **THEN** the objective tracker and 3D waypoint guide them to the Shuttle Airlock and prompts immediately match the active input device

### Requirement: CoreUnit Arena Setup Modal and Diegetic Arcade Entry Points
The Main Menu, Pause Menu, Utility Drawer, and diegetic CRT Arcade Combat Simulator cabinets in The Rusty Reactor Bar and Jumpship Leisure Lounge SHALL allow configuring and launching CoreUnit Arena Mode (map, lead CoreUnit Mech, squad size `1`/`3`/`5`, Player vs. Bot Watch mode, and bot skill tier) and exiting cleanly back to the Space Station.

#### Scenario: Player configures and launches CoreUnit Arena from the Web/Mobile setup modal
- **WHEN** a player opens the CoreUnit Arena modal, selects a map, squad size, and Bot Watch mode, and clicks Deploy Arena
- **THEN** the game transitions directly into the selected arena colosseum with live wave/foe telemetry on the top visor and returns cleanly to the station when Exit Arena is chosen

