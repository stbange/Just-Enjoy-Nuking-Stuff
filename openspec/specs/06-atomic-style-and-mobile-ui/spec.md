# Atomic Bubble-Steel Visual Style and J.E.N.S. Pocket Deck Mobile UI Specification

## Purpose
Defines the rounded retro-industrial "Atomic Bubble-Steel" 3D art style (unbaked `.obj` sculpted mech chassis, "The Rusty Reactor" Space Station Bar, curved 1st-person cockpit, shady single-source lighting, weapon beams, arcing Mini-Nukes) and the responsive context-morphing "J.E.N.S. Pocket Deck" mobile UI.

## Requirements

### Requirement: Heavy Metal Hard-Surface CoreUnit and Corporate Mech Chassis
All five CoreUnit mechs (`XRAY`, `C6P`, `DRDOOM`, `BLOODMAKER`, `FOENX`) and Corporate archetypes (`SAUCER`, `LOCUST`, `SHADOW`, `DREAD`, `OVERLORD`) SHALL use distinct unbaked faceted hard-surface `.obj` multi-material meshes (`armor`, `metal`, `glow`), oversized cannons and glowing blades/chainswords/halberds, and `256×256` weathered albedo plus tangent-space normal maps (`normal_tex`).

#### Scenario: Each CoreUnit mercenary and Corporate specialist spawns a distinct hard-surface chassis
- **WHEN** CoreUnit and Corporate mechs spawn in the Dropship bay or on a planetary drop zone
- **THEN** `XRAY`..`FOENX` and `SAUCER`..`OVERLORD` load distinct multi-material hard-surface `.obj` rigs, `256×256` albedo and normal maps, and bespoke glowing weapons

### Requirement: Lived-In "Rusty Reactor" Bar, Seven Heavy Metal Characters, and Five Bespoke Cockpits
The Space Station hub SHALL render as "The Rusty Reactor" Heavy Metal noir dive bar with faceted bulkheads, wet steel floor, chamfered L-bar with uranium-green reactor taps, backlit bottles, mech skull trophy, oxblood booths, Refit Holo-Workbench, arcade, Iris Airlock, baked normal maps, and seven articulated characters (`Bitchin' Jensy`, `Vex`, and the five CoreUnit pilots), while each CoreUnit mech SHALL provide a bespoke hard-surface 1st-person cockpit.

#### Scenario: Entering the Rusty Reactor bar renders all Heavy Metal props and swaps active-pilot seats
- **WHEN** the player spawns in `station` and cycles active CoreUnit pilots or target planets
- **THEN** the bar displays the chamfered wet L-bar, reactor taps, mounted mech skull trophy, Refit Holo-Workbench, animated `Bitchin' Jensy`, `Vex`, and the four non-active CoreUnit pilots in seated/working poses while updating Vex's holographic planet and hiding the active pilot's bar seat

#### Scenario: Entering each CoreUnit mech swaps in its bespoke hard-surface cockpit and props
- **WHEN** the player boards `XRAY`, `C6P`, `DRDOOM`, `BLOODMAKER`, or `FOENX` in `mech_cockpit`
- **THEN** the cockpit activates that chassis's faceted canopy mask, personal props, animated ignition/nuke indicators, per-chassis lighting, and visible exterior weapon silhouette within `check_conformity.py --strict`

### Requirement: Heavy Metal Orbital Shuttle, Jumpship, and Union Dropship Vessels
The Orbital Shuttle, 9-room full-hull CoreUnit Jumpship, and monumental 3-section Union Dropship SHALL render with faceted multi-material `.obj` geometry, baked normal maps (`ship_trim_n.png`), wet steel decks, 3-pane windshields, neon wayfinding signs, Pilot Quarters, Cantina, glowing turquoise Hydro-Pool, 16m Mech-Transit Blast Gate, spinning K-F Engine rings, Aft Dropship Fusion Engine, and 9-zone single-source chiaroscuro lighting within the 16-light and 512-visual caps.

#### Scenario: Walking and flying across Shuttle, Jumpship, and Dropship uses Heavy Metal cabins and shady single-source lighting
- **WHEN** the player boards the Orbital Shuttle, explores the 9-room CoreUnit Jumpship, and enters the monumental 3-section Union Dropship for planetary descent
- **THEN** each vessel renders its multi-material Heavy Metal exterior and interior architecture with animated controls, clustered visual streaming, clear playtest lanes, and localized single-source lighting using reclaimed vehicle light handles

### Requirement: Visible Weapon Beams and Ballistic Arcing Mini-Nuke Warheads
Primary weapons and `FOENX`'s Nano-Weld tool SHALL spawn visible 3D beam/tracer visuals, and firing a `J.E.N.S. Tactical Mini-Nuke` SHALL launch a visible finned warhead along a ballistic 3D arc that detonates on impact to fracture voxel structures (Fission) or trigger an electromagnetic shockwave (Clean EMP).

#### Scenario: Launching a Mini-Nuke arcs a visible warhead to impact
- **WHEN** a player fires a J.E.N.S. Tactical Mini-Nuke toward a target point
- **THEN** a 3D warhead entity travels along a parabolic trajectory and triggers `detonate_mini_nuke` upon ground/target arrival

### Requirement: Shady Single-Source Noir Lighting Across Bar, Ships, and Planets
Indoor pockets (Space Station Bar, Jumpship, Dropship, Shuttle, and Mech Cockpit) SHALL disable daytime sky IBL and outdoor fog bleed, eliminate broad ceiling floodlights, and illuminate scenes exclusively through practical localized light sources (`point` and downward `spot` lights) such as behind-the-bar colorful neon tubes, glowing liquor shelves, and tight tabletop/gantry spotlights, while planetary biomes SHALL use moody angled directional sunlight and atmospheric depth contrast.

#### Scenario: Space Station Bar is lit exclusively by behind-the-bar neons and localized table spotlights
- **WHEN** the player spawns in "The Rusty Reactor" Space Station Bar
- **THEN** the station pocket uses a pitch-black indoor sky, dark smoky bar fog, colorful behind-the-bar neon lights, and downward tabletop spotlights with visible pendant fixtures rather than a bright global ceiling floodlight

### Requirement: Context-Adaptive "J.E.N.S. Pocket Deck" Mobile UI and Turning
The Web/Mobile player SHALL render a bakelite-and-phosphor touch deck across On-Foot, Flight/Drop, Startup, and Combat modes with WASM-safe turning, 5-notch throttle rail, `JET` jump-jet button, double-tap leg vector dash, `ALIGN TORSO`, `1P/3P CAM`, `COOL` cryo-flush, `FIS`/`EMP` warhead toggle, 2-tap `NUKE`, `OVR`, `EVA`, directional visor hit-arc, radar (`X`/`P`/`C`/`T`/`S` blips), and `ECM JAM` paper-doll states.

#### Scenario: Mobile touch inputs operate Jump-Jets, Warhead toggle, and all Mech combat controls with zero overlap
- **WHEN** automated headless Chrome UI tests drag the open viewport, drag `LOOK`/`WALK` pads, and tap `THRTL`, `JET`, `LEGS`, `AIM`, `ALIGN`, `FIS`/`EMP`, `OVR`, `1P/3P CAM`, 2-tap `NUKE`, paper-doll zones, and `EVA`
- **THEN** the live simulation updates jump-jet fuel, warhead mode, camera/torso angles, throttle, override, nuke ammo, target lock, and stage transitions with zero control overlap or console errors

### Requirement: Touch Ergonomics, Safe-Area Insets, and Responsive Multi-Aspect Scaling
Interactive mobile touch targets SHALL meet a minimum `44×44 CSS px` hit area (or accessible tap padding), SHALL respect mobile notch and home-indicator safe areas (`env(safe-area-inset-*)`), and SHALL reflow cleanly across portrait, landscape, tablet, `4:3`, `16:9`, `21:9`, split-screen (`1P`/`2P`/`4P`), and live mid-session orientation changes.

#### Scenario: Rotating between portrait and landscape preserves state within safe-area insets
- **WHEN** a mobile viewport resizes or rotates between `390x844` and `844x390`
- **THEN** all Pocket Deck controls reflow without overlap, stay inside safe-area bounds, and preserve active combat state
