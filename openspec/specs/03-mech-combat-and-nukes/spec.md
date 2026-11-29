# Classic MechWarrior Combat, Heat, Limb Targeting, and Voxel Nukes Specification

## Purpose
Defines the weighty yet action-oriented bipedal mech simulation: strictly decoupled leg heading and upper-torso twist, stepped throttle, reactor heat and override thermodynamics, 8-zone component targeting and limb severing, and J.E.N.S. Tactical Mini-Nuke voxel destruction.

## Requirements

### Requirement: Classic MechWarrior Decoupled Torso-Twist and Stepped Throttle
Every piloted mech SHALL strictly decouple lower-body leg heading (`left`/`right` turning) and stepped throttle (`-33%`, `0%`, `+33%`, `+66%`, `+100%` plus instant stop and center-torso alignment) from upper-torso yaw (`[-95 deg, +95 deg]`) and arm elevation (`[-40 deg, +45 deg]`), displaying separate torso reticle and leg-heading HUD brackets alongside bipedal gait bob and inertial deck sway.

#### Scenario: Independent torso firing while legs turn along a stepped throttle vector
- **WHEN** the pilot sets throttle to `+66%`, turns legs left, and aims the upper torso right at a hostile mech
- **THEN** the exterior leg hierarchy advances along `leg_yaw`, the torso hierarchy rotates independently by `torso_yaw_offset`, and weapon projectiles fire along the torso/arm aim vector

### Requirement: Reactor Heat, Planetary Thermodynamics, Water Cooling, and Override
Firing weapons SHALL add heat to the reactor while heatsinks dissipate heat scaled by planetary biome temperature and water submersion (`eng.render.water_height`). Reaching `100%` heat SHALL trigger a temporary emergency shutdown unless Heat Override is enabled, in which case excess heat above `100%` inflicts internal Center Torso scorch damage.

#### Scenario: Water cooling reduces heat faster and override prevents shutdown at thermal risk
- **WHEN** a hot mech stands in Gerstner ocean water versus desert terrain, or fires past `100%` heat with Override enabled
- **THEN** cooling rate increases significantly in water, and Override keeps weapons online past `100%` while applying Center Torso internal heat damage

### Requirement: Eight-Zone Component Targeting, Severed Limbs, and FOENX Nano-Weld
Every mech SHALL track armor and internal structure across eight hit zones (`HD`, `CT`, `LT`, `RT`, `LA`, `RA`, `LL`, `RL`). Targeted fire SHALL resolve hits into the struck zone: destroying an arm disables arm-mounted weapons and spawns a 6-DOF flaming debris limb, destroying one leg halves maximum speed, destroying `CT` or `HD` or both legs destroys the mech, and `FOENX`'s Nano-Weld beam SHALL repair allied armor.

#### Scenario: Destroying an enemy arm disables its arm weapon and spawns physical wreckage
- **WHEN** focused weapon fire reduces a hostile mech's `LA` armor and internal structure to zero
- **THEN** the hostile mech's left-arm weapon ceases firing, a tumbling 6-DOF wreckage body detaches, and the target paper-doll updates to show `LA` destroyed

### Requirement: J.E.N.S. Tactical Mini-Nuke and Destructible Voxel Fracture
Launching a `J.E.N.S. Tactical Mini-Nuke` SHALL consume limited ordnance, carve craters in destructible voxel structures via `eng.physics.fracture_voxel` (detaching ungrounded upper stories as 6-DOF rigid bodies), apply radial shockwave impulses via `eng.physics.blast`, spawn Planck blackbody fireballs and rising soot smoke, and record collateral C-Bill damage.

#### Scenario: Mini-Nuke fractures a voxel skyscraper and topples detached stories
- **WHEN** a player fires a J.E.N.S. Tactical Mini-Nuke into a procedural voxel building
- **THEN** ammo decrements by 1, the voxel mesh fractures in-place with tumbling 6-DOF debris chunks, blast shockwaves push nearby dynamic bodies, and collateral C-Bills increment
