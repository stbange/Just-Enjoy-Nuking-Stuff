# Classic MechWarrior Combat, Heat, Limb Targeting, and Voxel Nukes Specification

## Purpose
Defines the weighty tactical bipedal mech simulation: decoupled leg heading and upper-torso twist, jump-jets and lateral vector dashes, reticle-cone gunnery with raycast cover, directional shield-siding and rear backstabs, bespoke chassis weapon signatures, cryo-coolant flushes, combined-arms Corporate specialists (`SAUCER`, `LOCUST`, `SHADOW`, `DREAD`, `OVERLORD`), and toggleable Fission vs. Clean EMP Tactical Mini-Nukes.

## Requirements

### Requirement: Classic MechWarrior Decoupled Torso-Twist, Jump-Jets, Lateral Dash, Radar, and Squad Orders
Every piloted mech SHALL decouple leg heading (`left`/`right`), stepped throttle (`-33%..+100%`), vertical Jump-Jets (scaled by planetary gravity), and lateral vector dashes from upper-torso yaw (`[-95 deg, +95 deg]`) and arm pitch, displaying a `260m` (`140m` in storm fog) rim-clamped 360-degree radar, directional hit arcs, and Squad Orders (`ESCORT` mortar PD, `FOCUS` wingman combo, `HOLD`).

#### Scenario: Independent torso aiming, jump-jet mortar clearance, and wingman focus combo
- **WHEN** the pilot throttles forward, activates Jump-Jets over an incoming mortar ring, twists torso onto a hostile mech, and cycles Squad Order to `FOCUS`
- **THEN** vertical thrusters lift the mech clear of ground splash, wingmen trigger their signature `FOCUS` combo on the locked target, and the 360-degree radar updates live

### Requirement: Reticle-Cone Gunnery, Raycast Cover, Bespoke Chassis Signatures, and Alpha/Chain Modes
Primary fire SHALL require keeping targets within a forward reticle cone (`±18 deg`, `±32 deg` on Action/Assist) and clear of `eng.physics.raycast` terrain/voxel cover (chipping voxel cover on impact while `DRDOOM` railguns pierce light cover), supporting Alpha/Chain modes and bespoke signatures (`XRAY` mark, `C6P` rotary spool, `DRDOOM` railgun, `BLOODMAKER` heat-flamer, `FOENX` mend).

#### Scenario: Voxel cover blocks standard cannon fire while DRDOOM railgun pierces cover
- **WHEN** `C6P` fires at an enemy occluded by a voxel skyscraper versus `DRDOOM` firing its heavy railgun within the reticle cone
- **THEN** `C6P`'s burst chips a `1.5m` divot into the voxel cover without hitting the enemy, whereas `DRDOOM`'s railgun pierces light cover and damages the locked zone

### Requirement: Heavy Metal Melee Cleave, Directional Shield-Siding, and Rear-Armor Backstabs
Blade-equipped mechs SHALL execute zero-heat close-range melee cleaves. Incoming hits across `45..120 deg` flank arcs SHALL route `CT`/`HD` fire onto intact outer `LT`/`RT` side-torsos at `0.85x` damage (`0.55x` on `FOENX` port shield), while rear-arc hits (`> 120 deg`) SHALL deal `1.6x` backstab damage.

#### Scenario: Torso-twisting absorbs incoming fire on a shield side while rear flanking deals 1.6x damage
- **WHEN** `FOENX` twists its port `LT` shield into incoming fire, and a pilot flanks behind an enemy (`> 120 deg`) to fire
- **THEN** incoming `CT` damage routes onto `FOENX`'s `LT` at `0.55x` multiplier, and the rear-arc shot inflicts `1.6x` backstab damage

### Requirement: Combined-Arms Specialists, ECM Jamming, Boss Shield Pylons, and Mortar Skeet-Shooting
Hostile lances SHALL field `SAUCER` Strikers, `LOCUST` Twin-Blade Berserkers, `SHADOW` ECM Snipers (`92 m/s` sniper bolts plus a `95m` ECM dome scrambled outside `35m` ECCM range), `DREAD` Brawlers, and multi-phase `OVERLORD` Bosses (`80%` DR while Shield Pylons stand, plus `< 45%` CT 3-mortar fan and Hot-Drop reinforcements). Arcing mortars SHALL be shootable mid-air.

#### Scenario: Closing inside 35m burns through SHADOW ECM and destroying Shield Pylons exposes OVERLORD
- **WHEN** a player closes inside `35m` of a `SHADOW` Sniper and destroys or EMP-overloads all `OVERLORD` Shield Pylons
- **THEN** Paper-Doll component lock restores inside `35m` ECCM range and `OVERLORD`'s `80%` shield damage reduction drops to zero

### Requirement: Reactor Thermodynamics, Water/Rain Cooling, Forced Enemy Shutdowns, and Cryo-Coolant Flush
Weapons and molten slag zones SHALL add reactor heat while heatsinks cool `3x` faster in water and `1.2x` in storm rain. Reaching `100%` heat SHALL trigger `3.2s` thermal shutdown on both player (unless Override is active) and cooked enemies (`1.35x` `HD`/melee execution bonus), while Emergency Cryo-Coolant Flush (`[R]`) SHALL vent `55%` heat and clear shutdown.

#### Scenario: Slag-flamer forces enemy reactor shutdown and Cryo-Coolant Flush clears player overheat
- **WHEN** `BLOODMAKER` heats an enemy mech to `100%` and the player triggers Cryo-Coolant Flush while overheated
- **THEN** the enemy slumps offline for `3.2s` taking `1.35x` `HD` execution damage, and the player's heat drops by `55%` with shutdown cleared

### Requirement: Eight-Zone Component Crits, Side-Torso Cascade, Legging Stagger, and Precision Salvage
Every mech SHALL track `HD`, `CT`, `LT`, `RT`, `LA`, `RA`, `LL`, and `RL`. Destroying `LT`/`RT` SHALL cascade-sever `LA`/`RA` and spike `+12` heat, destroying a leg SHALL halve speed and trigger a `1.25s` stagger, and killing an enemy via `HD` headcap or double-legging (`LL`+`RL`) with intact `CT` SHALL drop a golden Precision Salvage Crate (`+2,500 C-B`, `+25` armor, `+1` Mini-Nuke).

#### Scenario: Headcapping an enemy leaves CT intact and spawns a Precision Salvage Crate
- **WHEN** focused fire destroys an enemy mech's `HD` cockpit while `CT` internal structure remains above zero
- **THEN** the enemy mech falls and spawns a golden Precision Salvage Crate that grants `+2,500 C-Bills`, `+25` armor repair, and `+1` Mini-Nuke on pickup

### Requirement: Toggleable Mk-IV Fission vs. Mk-II Clean EMP Tactical Mini-Nukes and Molten Craters
Players SHALL toggle Mini-Nukes (`[G]`) between **Mk-IV Fission** (fracturing voxel buildings via `eng.physics.fracture_voxel`, raising a 3D mushroom cloud, leaving a `12s` `+26 heat/s` molten slag crater, and accruing collateral C-Bill fines) and **Mk-II Clean EMP** (`$0` collateral fine, zero voxel destruction, overloading Shield Pylons, and stunning enemy reactors for `4.5s`).

#### Scenario: Mk-II Clean EMP disables Shield Pylons and stuns enemies with zero collateral C-Bill fine
- **WHEN** a player toggles warhead mode to `EMP` and detonates a Mini-Nuke amid voxel buildings, Shield Pylons, and hostile mechs
- **THEN** Shield Pylons overload, hostile mechs enter `4.5s` reactor shutdown, voxel buildings take zero fracture damage, and `$0` collateral fine is added

### Requirement: CoreUnit Arena Mode, Multi-Wave Escalation, and Empirical Bot-vs-Bot Balance
The game SHALL provide a standalone CoreUnit Arena Mode with 4 tactical arena maps, selectable lead CoreUnit chassis, squad sizes (`1`, `3`, `5`), Player or AI Bot Watch (`novice`/`human`/`ace`), and 5 escalating combined-arms waves (capped at `<= 5` concurrent enemy rigs) ending in an `OVERLORD` + Shield Pylon finale while preserving career state on exit. Wave balance SHALL pass deterministic multi-hundred-match Bot-vs-Bot simulation assertions.

#### Scenario: CoreUnit Arena runs 5 escalating waves with Bot Watch and exits cleanly without disturbing career progress
- **WHEN** a player launches CoreUnit Arena on any of the 4 arena maps in Solo, Lance, or Full Squad format (as Player or Bot Watch) and completes or exits the Arena
- **THEN** all 5 waves escalate through combined-arms specialists, resupply breathers, and the Wave 5 `OVERLORD` + Shield Pylons finale within the visual entity cap, and exiting Arena returns cleanly to the Space Station with career planet and contract state preserved


