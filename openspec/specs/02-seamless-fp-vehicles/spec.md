# Seamless First-Person Multi-Vehicle Pocket Loop Specification

## Purpose
Defines the zero-shortcut first-person physical loop connecting Space Station, Orbital Shuttle, CoreUnit Jumpship, Atmospheric Dropship, Giant Mech Cockpits, and Procedural Planet Surfaces using isolated engine pocket spaces and moving stencil portals.

## Requirements

### Requirement: Zero-Shortcut Physical First-Person Progression
The player SHALL embody the mercenary character at `1.0 unit = 1 meter` throughout the entire contract loop without cutscene teleports: walking across Space Station, Shuttle, Jumpship, Dropship, Mech Cockpit, and Planet Surface pockets, then physically returning through every vehicle to the Space Station Contact to collect payment.

#### Scenario: Complete outbound and return contract transit through every pocket
- **WHEN** the player accepts a contract at the Space Station Contact and executes every physical boarding, flight, startup, planetary drop, extraction, and return leg
- **THEN** the player camera and character seamlessly traverse `station -> shuttle -> jumpship -> dropship -> mech_cockpit -> planet` and return `planet -> mech_cockpit -> dropship -> jumpship -> shuttle -> station` to receive C-Bills

### Requirement: Steerable Walkable Vehicles with Live Windshield Portals and Punchy Arcade Transit
The Shuttle, Dropship, and 14m Mechs SHALL use `eng.space` pocket spaces with live stencil window portals, passable boarding hatches, solid interior walls (`eng.physics.slide_move`), and punchy 15–30 second manual flight legs featuring orbital/atmospheric hazards and crew comedy banter.

#### Scenario: Boarding a moving vehicle and piloting through windshield portals
- **WHEN** the player walks through a Shuttle or Dropship hatch into its interior pocket, sits at the bridge helm, and steers across orbital or atmospheric transit
- **THEN** the exterior hull moves in world space, the live stencil windshield shows exterior station/planet geometry, and reaching the dock or landing zone allows exiting on foot with zero physics clipping

### Requirement: On-Foot EVA and Mech Startup Sequence
Inside the Dropship Mech Bay, the player SHALL climb the gantry to enter a Mech cockpit, trigger the sequential 3-beat startup (`Reactor`, `Gyro`, `Weapons/HUD`) before leg throttle engages, and MAY shut down and exit the Mech on foot during planetary Rescue/EVA operations or bay recovery.

#### Scenario: Pilot powers up mech before walking down Dropship ramp
- **WHEN** the player enters an unpowered Mech cockpit and attempts to walk before completing the 3-beat startup
- **THEN** leg throttle remains locked until startup completes, after which the mech smoothly walks down the lowered Dropship ramp onto the planet surface
