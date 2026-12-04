# Classic MechWarrior Combat, Heat, Limb Targeting, and Voxel Nukes Specification

## Purpose
Defines the weighty yet tactical bipedal mech simulation: decoupled leg heading and upper-torso twist, stepped throttle, long-range 360-degree tactical radar, squad orders, weapon groups, reactor heat thermodynamics, 8-zone limb targeting, maneuvering enemy AI with visible dodgeable plasma and mortar salvoes, and J.E.N.S. 3D Mushroom-Cloud Tactical Mini-Nuke voxel destruction.

## Requirements

### Requirement: Classic MechWarrior Decoupled Torso-Twist, Stepped Throttle, Tactical Radar, and Squad Orders
Every piloted mech SHALL decouple lower-body leg heading (`left`/`right`) and stepped throttle (`-33%..+100%`, instant stop, center-torso) from upper-torso yaw (`[-95 deg, +95 deg]`) and arm pitch, displaying torso/leg compass brackets, an own-mech 8-zone armor diagram, a `260m` rim-clamped 360-degree tactical radar (enemies, bosses, allies, salvage, LZ), and cycleable Squad Orders (`ESCORT`, `FOCUS`, `HOLD`).

#### Scenario: Independent torso firing and squad order cycling while legs turn along a stepped throttle vector
- **WHEN** the pilot sets throttle to `+66%`, turns legs left, aims the upper torso right at a hostile mech, and cycles Squad Order to `FOCUS`
- **THEN** the exterior leg hierarchy advances along `leg_yaw`, the torso rotates independently by `torso_yaw`, wingmen focus the locked target zone, and the own-mech armor diagram and rim-clamped 360-degree radar update live

### Requirement: Mech Weapon Groups and Alpha-Strike / Chain-Fire Modes
Every CoreUnit mech SHALL expose two weapon groups (Group 1 Arms and Group 2 Torso/Utility) with toggleable Alpha-Strike (high burst damage and heat) versus Chain-Fire (staggered lower heat) fire modes, inspectable in the Dropship Mech Bay and toggleable mid-combat.

#### Scenario: Switching from Alpha-Strike to Chain-Fire lowers per-shot heat spikes
- **WHEN** the pilot toggles from Alpha-Strike to Chain-Fire and fires at an enemy mech
- **THEN** weapons cycle sequentially with lower heat gain per discharge than Alpha-Strike while updating the active fire-mode indicator

### Requirement: Heavy Metal Melee Sword, Chainsword, and Plasma Halberd Cleave
Blade-equipped CoreUnit mechs (`XRAY` Plasma Claymore, `DRDOOM` Raptor Plasma Blades, `BLOODMAKER` Motorized Chain-Greatsword, and `FOENX` Plasma Halberd) SHALL support a zero-heat close-range melee cleave attack that sweeps the glowing weapon arm visibly across the 1st-person cockpit view, spawns a glowing cleave arc, and inflicts heavy armor-shredding limb damage.

#### Scenario: Close-range melee cleave severs armor with zero heat gain
- **WHEN** a blade-equipped CoreUnit mech executes a melee cleave against an enemy within melee range
- **THEN** the weapon arm animates a forward slash visible from the cockpit, the target's locked zone takes heavy cleave damage, and player reactor heat does not increase

### Requirement: Maneuvering Enemy AI, Thermal Discipline, Traveling Plasma Bolts, and Mortar Danger Rings
Hostile Corporate mechs (`SAUCER`, `DREAD`, and `OVERLORD`) SHALL maneuver continuously via circle-strafing and angled weaving with independent upper-torso tracking, hold primary fire at or above `80%` heat to prevent thermal self-shutdown, fire visible `64 m/s` 3D plasma bolts with velocity lead, and launch arcing siege mortars telegraphing a `2.0s` pulsing `8.0m` ground danger ring.

#### Scenario: Evasive perpendicular maneuvering dodges enemy plasma bolts and telegraphed mortar rings
- **WHEN** a `SAUCER` Striker fires traveling plasma bolts and a `DREAD` Brawler launches an arcing mortar painting an `8.0m` red ground ring at the player's position
- **THEN** the enemy mechs continue circle-strafing without thermal self-shutdown, and throttling out of the bolt trajectory and `8.0m` danger ring before impact avoids damage and records combat near-misses

### Requirement: Reactor Heat, Planetary Thermodynamics, Water Cooling, and Override
Firing weapons SHALL add heat while heatsinks dissipate heat scaled by biome temperature and water submersion (`eng.render.water_height`), increasing cooling by at least `3x` when knee-deep in water. Reaching `100%` heat SHALL trigger emergency shutdown unless Heat Override is enabled, in which case excess heat above `100%` inflicts internal Center Torso scorch damage.

#### Scenario: Water cooling triples dissipation and override trades internal damage for uptime
- **WHEN** a hot mech stands in Gerstner ocean water versus desert terrain, or fires past `100%` heat with Override enabled
- **THEN** cooling rate increases by at least `3x` in water, and Override keeps weapons online past `100%` while applying Center Torso internal scorch damage

### Requirement: Eight-Zone Component Targeting, Severed Limbs, and FOENX Nano-Weld
Every mech SHALL track armor and internal structure across eight hit zones (`HD`, `CT`, `LT`, `RT`, `LA`, `RA`, `LL`, `RL`). Destroying an arm disables arm weapons and spawns 6-DOF flaming debris, destroying one leg halves max speed, destroying `CT`, `HD`, or both legs destroys the mech, and `FOENX`'s Nano-Weld beam SHALL repair allied armor.

#### Scenario: Destroying an enemy arm disables its arm weapon and spawns physical wreckage
- **WHEN** focused weapon fire reduces a hostile mech's `LA` armor and internal structure to zero
- **THEN** the hostile mech's left-arm weapon ceases firing, a tumbling 6-DOF wreckage body detaches, and the target paper-doll shows `LA` destroyed

#### Scenario: Destroying one leg halves speed and FOENX Nano-Weld restores allied armor
- **WHEN** a mech loses `LL` while allied `FOENX` fires Nano-Weld on a damaged wingman
- **THEN** the legged mech's maximum speed drops by `50%` and the allied mech's armor recovers

### Requirement: J.E.N.S. Tactical Mini-Nuke, 3D Mushroom Cloud, and Destructible Voxel Fracture
Launching a `J.E.N.S. Tactical Mini-Nuke` SHALL consume limited ordnance, carve craters in multi-shape destructible voxel structures via `eng.physics.fracture_voxel` (detaching ungrounded upper stories as 6-DOF rigid bodies), apply radial shockwave impulses via `eng.physics.blast`, animate a multi-stage 3D rising incandescent mushroom stem, rolling fireball cap, supersonic ground shockwave ring, and scorched molten slag crater, and record collateral C-Bill damage.

#### Scenario: Mini-Nuke raises a 3D mushroom cloud and fractures a voxel skyscraper
- **WHEN** a player fires a J.E.N.S. Tactical Mini-Nuke into a procedural voxel building
- **THEN** ammo decrements by 1, a 3D mushroom stem, cap, shockwave ring, and molten crater spawn at ground zero, the voxel mesh fractures in-place with tumbling 6-DOF debris chunks, and collateral C-Bills increment
