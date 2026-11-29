# Atomic Bubble-Steel Visual Style and J.E.N.S. Pocket Deck Mobile UI Specification

## Purpose
Defines the rounded retro-industrial "Atomic Bubble-Steel" 3D art style (unbaked `.obj` sculpted mech chassis, "The Rusty Reactor" Space Station Bar, curved 1st-person cockpit, shady single-source lighting, weapon beams, arcing Mini-Nukes) and the responsive context-morphing "J.E.N.S. Pocket Deck" mobile UI.

## Requirements

### Requirement: Sculpted Rounded CoreUnit and Corporate Mech Chassis
All five CoreUnit mechs (`XRAY`, `C6P`, `DRDOOM`, `BLOODMAKER`, `FOENX`) and hostile corporate mechs SHALL use distinct unbaked `.obj` curved 3D meshes (`game/assets/meshes/*.obj`) and UV trim-sheet textures (`game/assets/textures/*.png`) rather than plain cube primitives, preserving articulated leg stride, independent upper-torso twist, and visible callsigns.

#### Scenario: Each CoreUnit mercenary spawns a distinct rounded chassis silhouette
- **WHEN** the five CoreUnit mechs spawn in the Dropship bay or on a planetary drop zone
- **THEN** `XRAY`, `C6P`, `DRDOOM`, `BLOODMAKER`, and `FOENX` load distinct curved `.obj` meshes and callsign UV textures

### Requirement: Lived-In "Rusty Reactor" Space Station Bar and Curved Cockpit
The Space Station hub SHALL render as "The Rusty Reactor" bar featuring curved ribbed bulkhead arches, a wraparound mahogany-and-chrome bar counter, round swivel barstools, backlit colored glass bottles, diner booths, rotating ceiling fans, neon signs, and a round hazard-striped iris airlock, and the 1st-person Mech Cockpit SHALL feature a curved canopy frame, moving throttle lever, gauges, and hinged nuke switch.

#### Scenario: Entering the Station Bar and Mech Cockpit loads sculpted props and animated fixtures
- **WHEN** the player spawns in the Space Station Bar or enters the 1st-person Mech Cockpit
- **THEN** curved `.obj` bar furniture, rotating ceiling fans, neon signage, and the sculpted cockpit canopy/throttle/nuke console render cleanly within `check_conformity.py --strict`

### Requirement: Visible Weapon Beams and Ballistic Arcing Mini-Nuke Warheads
Primary weapons and `FOENX`'s Nano-Weld tool SHALL spawn visible 3D beam/tracer visuals, and firing a `J.E.N.S. Tactical Mini-Nuke` SHALL launch a visible finned warhead along a ballistic 3D arc that detonates on impact to fracture voxel structures and ignite blackbody fireballs.

#### Scenario: Launching a Mini-Nuke arcs a visible warhead to impact
- **WHEN** a player fires a J.E.N.S. Tactical Mini-Nuke toward a target point
- **THEN** a 3D warhead entity travels along a parabolic trajectory and triggers `detonate_mini_nuke` upon ground/target arrival

### Requirement: Shady Single-Source Noir Lighting Across Bar, Ships, and Planets
Indoor pockets (Space Station Bar, Jumpship, Dropship, Shuttle, and Mech Cockpit) SHALL disable daytime sky IBL and outdoor fog bleed, eliminate broad ceiling floodlights, and illuminate scenes exclusively through practical localized light sources (`point` and downward `spot` lights) such as behind-the-bar colorful neon tubes, glowing liquor shelves, and tight tabletop/gantry spotlights, while planetary biomes SHALL use moody angled directional sunlight and atmospheric depth contrast.

#### Scenario: Space Station Bar is lit exclusively by behind-the-bar neons and localized table spotlights
- **WHEN** the player spawns in "The Rusty Reactor" Space Station Bar
- **THEN** the station pocket uses a pitch-black indoor sky, dark smoky bar fog, colorful behind-the-bar neon lights, and downward tabletop spotlights with visible pendant fixtures rather than a bright global ceiling floodlight

### Requirement: Context-Adaptive "J.E.N.S. Pocket Deck" Mobile UI and Turning
The Web/Mobile player SHALL render a bakelite-and-phosphor touch deck across On-Foot, Flight, Startup, and Combat modes with WASM-safe turning (viewport swipe plus visible `LOOK` / `AIM` controls), 5-notch throttle rail, leg rudder, `ALIGN TORSO`, `1P/3P CAM`, 2-tap `NUKE`, `OVR`, `EVA`, fire-mode toggle, tactical radar, and tappable 8-zone own/enemy paper-dolls.

#### Scenario: Mobile touch inputs turn the camera, move on foot, and operate all mech combat controls
- **WHEN** automated headless Chrome UI tests drag the open viewport, drag `LOOK`/`WALK` pads, and operate combat deck controls (`THRTL`, `LEGS`, `AIM`, `ALIGN`, `OVR`, `1P/3P CAM`, 2-tap `NUKE`, paper-doll zones, and `EVA`)
- **THEN** the live simulation updates camera orientation, player position, torso twist, throttle, leg heading, override, nuke ammo, target lock, and stage transitions with zero control overlap or console errors

### Requirement: Touch Ergonomics, Safe-Area Insets, and Responsive Multi-Aspect Scaling
Interactive mobile touch targets SHALL meet a minimum `44×44 CSS px` hit area (or accessible tap padding), SHALL respect mobile notch and home-indicator safe areas (`env(safe-area-inset-*)`), and SHALL reflow cleanly across portrait, landscape, tablet, `4:3`, `16:9`, `21:9`, split-screen (`1P`/`2P`/`4P`), and live mid-session orientation changes.

#### Scenario: Rotating between portrait and landscape preserves state within safe-area insets
- **WHEN** a mobile viewport resizes or rotates between `390x844` and `844x390`
- **THEN** all Pocket Deck controls reflow without overlap, stay inside safe-area bounds, and preserve active combat state
