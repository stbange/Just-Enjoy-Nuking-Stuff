# Seamless First-Person Multi-Vehicle Pocket Loop Specification

## Purpose
Defines the zero-shortcut first-person physical loop connecting Space Station, Orbital Shuttle, CoreUnit Jumpship, Atmospheric Dropship, Giant Mech Cockpits, and Procedural Planet Surfaces, plus cold-open onboarding and Comms Log.

## Requirements

### Requirement: Zero-Shortcut Physical First-Person Progression
The player SHALL embody the mercenary character at `1.0 unit = 1 meter` throughout the entire contract loop without cutscene teleports: walking across Space Station, Shuttle, Jumpship, Dropship, Mech Cockpit, and Planet Surface pockets, then physically returning through every vehicle to the Space Station Contact to collect payment.

#### Scenario: Complete outbound and return contract transit through every pocket
- **WHEN** the player accepts a contract at the Space Station Contact and executes every physical boarding, flight, startup, planetary drop, extraction, and return leg
- **THEN** the player camera and character seamlessly traverse `station -> shuttle -> jumpship -> dropship -> mech_cockpit -> planet` and return `planet -> mech_cockpit -> dropship -> jumpship -> shuttle -> station` to receive C-Bills

### Requirement: Steerable Walkable Vehicles with Live Windshield Portals and Punchy Arcade Transit
The Shuttle, Dropship, and 14m Mechs SHALL use `eng.space` pocket spaces with live stencil window portals, passable boarding hatches, solid interior walls (`eng.physics.slide_move`), and punchy 12–30 second manual arcade flight legs across both the Orbital Gauntlet and the Atmospheric Combat Hell-Drop (lateral banking, point-defense cannons, shootable mines/flak, shields with zero soft-lock, and Auto-Dock/Touchdown).

#### Scenario: Boarding a moving vehicle and piloting through windshield portals
- **WHEN** the player walks through a Shuttle or Dropship hatch into its interior pocket, sits at the bridge helm, and steers across orbital or atmospheric transit
- **THEN** the exterior hull moves and banks in world space, the live stencil windshield shows exterior setpieces, and reaching the dock or landing zone allows exiting on foot with zero physics clipping

#### Scenario: Orbital gauntlet supports twin nose cannons, Slingshot Gates, shields, and Auto-Dock
- **WHEN** the pilot flies the 3-Act Orbital Gauntlet (`Station <-> Jumpship`) using thrusters, banking, nose cannons, or Auto-Dock
- **THEN** threading Slingshot Gates grants overdrive and C-Bills, blasting crimson mines awards salvage bounties, unblasted hazards reduce shields (triggering a C-Bill paint-scratch deductible at 0% with zero soft-lock), and final approach engages magnetic tractor capture into the hangar

#### Scenario: Atmospheric Hell-Drop supports lateral jinking, flak point-defense, and Hot-LZ extraction
- **WHEN** the pilot flies the Union Dropship during planetary descent or extraction (`dropship_fly`)
- **THEN** the pilot jinks around rising Corporate AA flak airbursts, blasts flak shells with nose cannons for C-Bill hazard pay, earns a Feather-Touch bonus on clean touchdown onto the Octagonal Hot-LZ Pad, and enjoys silenced flak lanes on ascent if ground AA batteries were destroyed

### Requirement: Full-Hull 9-Room CoreUnit Jumpship Carrier and Monumental 3-Section Dropship
The CoreUnit Jumpship SHALL embed nine connected hull compartments (Bow Shuttle Hangar, Observation Deck, Command Bridge, five Pilot Quarters, Ship Cantina, Leisure Lounge & Hydro-Pool, 18m Heavy Mech Bay, 38m Dropship Hangar, and Stern K-F Engine Room) with an open 16m Mech-Transit Blast Gate leading onto the 36m Union Dropship's ramp, while the Dropship interior SHALL fit all five full-scale 14m mechs, an Aft Fusion Engine Room, and an elevated Upper Re-Entry Bridge.

#### Scenario: Walking the carrier hull links Mech Bay directly into the colossal Dropship
- **WHEN** the player traverses the Jumpship spine from Bow Shuttle Hangar through Bridge, 18m Heavy Mech Bay, open 16m Mech-Transit Blast Gate, and Colossal Dropship Hangar into the Union Dropship
- **THEN** clustered visual streaming and 9-zone lighting stay within engine entity and light caps while displaying all five 14m mechs, Pilot Quarters, Cantina, Hydro-Pool, Observation Deck, K-F Engine Room, and the Dropship's 3 sections

### Requirement: On-Foot EVA and Mech Startup Sequence
Inside the Dropship Mech Bay, the player SHALL climb the gantry to enter a Mech cockpit, trigger the sequential 3-beat startup (`Reactor`, `Gyro`, `Weapons/HUD`) before leg throttle engages, and MAY shut down and exit the Mech on foot during planetary Rescue/EVA operations or bay recovery.

#### Scenario: Pilot powers up mech before walking down Dropship ramp
- **WHEN** the player enters an unpowered Mech cockpit and attempts to walk before completing the 3-beat startup
- **THEN** leg throttle remains locked until startup completes, after which the mech smoothly walks down the lowered Dropship ramp onto the planet surface

#### Scenario: Pilot exits mech for on-foot EVA and re-boards safely
- **WHEN** the pilot stops the mech and activates EVA exit on a planetary surface
- **THEN** the player spawns beside the mech on foot, can interact with rescue objectives, and can re-board the cockpit seamlessly

### Requirement: Cold-Open Premise, Skippable Guided First Contract, and Comms Log
Starting a New Career SHALL present a brief skippable cold-open briefing establishing CoreUnit's mercenary premise at "The Rusty Reactor", SHALL offer an optional skippable and replayable Guided First Contract checklist across vehicle boarding and mech controls, and SHALL record briefings, banter, and cockpit alerts in a scrollable in-game Comms Log.

#### Scenario: Player skips onboarding and reviews banter in the Comms Log
- **WHEN** a player skips the cold-open / guided checklist and opens the Comms Log during play
- **THEN** they enter free play immediately and can scroll through recent timestamped crew banter and cockpit alerts
