# Atomic Bubble-Steel Visual Style and J.E.N.S. Pocket Deck Mobile UI Specification

## Purpose
Defines the rounded retro-industrial "Atomic Bubble-Steel" 3D art style (unbaked `.obj` sculpted mech chassis, "The Rusty Reactor" Space Station Bar, curved 1st-person cockpit, visible weapon beams, and arcing Mini-Nukes) and the context-morphing "J.E.N.S. Pocket Deck" mobile UI.

## Requirements

### Requirement: Sculpted Rounded CoreUnit and Corporate Mech Chassis
All five CoreUnit mechs (`XRAY`, `C6P`, `DRDOOM`, `BLOODMAKER`, `FOENX`) and hostile corporate mechs SHALL use distinct unbaked `.obj` curved 3D meshes (`game/assets/meshes/*.obj`) and UV trim-sheet textures (`game/assets/textures/*.png`) rather than plain cube primitives, preserving articulated leg stride, independent upper-torso twist, and visible callsigns.

#### Scenario: Each CoreUnit mercenary spawns a distinct rounded chassis silhouette
- **WHEN** the five CoreUnit mechs spawn in the Dropship bay or on a planetary drop zone
- **THEN** `XRAY` (command knight), `C6P` (siege egg with dorsal warheads), `DRDOOM` (digitigrade bubble-canopy sprinter), `BLOODMAKER` (roll-cage cryo-coil foundry walker), and `FOENX` (capsule rescue walker) load distinct curved `.obj` meshes and callsign UV textures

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

### Requirement: Context-Adaptive "J.E.N.S. Pocket Deck" Mobile UI with Full Control Parity
The Web/Mobile player SHALL render a bakelite-and-phosphor touch deck morphing across On-Foot, Flight, Mech Startup, and Mech Combat modes in Landscape and Portrait, providing a 5-notch detented throttle rail (`-33%` to `100%` plus `STOP`), leg rudder, `ALIGN TORSO`, `1P/3P CAM`, 2-tap flip-cover `J.E.N.S. NUKE`, independent `OVERRIDE` and `EVA` buttons, tappable 8-zone limb paper-doll, and a zero-misfire touch-look layer.

#### Scenario: Mobile UI actions drive throttle detents, torso alignment, override, and limb lock
- **WHEN** the mobile deck injects `ui_th_0`, `ui_align`, `ui_override`, `ui_eva`, or `ui_z_RA` into the running game
- **THEN** the mech zeroes throttle, snaps torso yaw to `0`, toggles Heat Override independently of EVA, and locks target zone `RA` while emitting updated `@JENS_UI|` telemetry
