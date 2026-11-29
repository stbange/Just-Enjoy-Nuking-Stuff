# Procedural Solar System, Themed Planets, and Contracts Specification

## Purpose
Defines deterministic generation of 5 to 10 themed celestial bodies per solar system powered by `eng.gen.*` (`star_system`, `planet`, `planet_chunk`, `history`, `species`, `flora_mesh`), low-res realism visuals (`360p` HDR PBR, Gerstner water, blackbody fire, fog, shadows), destructible voxel settlements, and Fight/Patrol/Rescue contracts.

## Requirements

### Requirement: Deterministic 5 to 10 Planet Solar Systems Powered by eng.gen
Each solar system seed SHALL deterministically generate between `5` and `10` playable worlds using `eng.gen.star_system` and `eng.gen.seed_derive`, guaranteeing diverse themed archetypes including Desert Planet, Horror Moon, Water Planet, Neon Voxel Megacity, Volcanic Foundry, Glacial Tundra, Toxic Acid Swamp, and Cratered Scrapyard Moon.

#### Scenario: Seeded solar system always yields 5 to 10 distinct themed worlds
- **WHEN** the solar system generator runs for any integer system seed
- **THEN** it produces between 5 and 10 planets/moons with reproducible names (`eng.gen.name`), orbital distances, gravity, heat modifiers, and at least one Desert Planet, Horror Moon, and Water Planet

### Requirement: Low-Res Realism Visual Lens with Biome-Specific Atmosphere and Physics
Every planetary drop zone SHALL render through `stbange/engine`'s `lowres_realism` `360p` lens with PBR lighting, soft shadows, biome skyboxes (`eng.fx.sky`), height/volumetric fog, procedural terrain chunks (`eng.gen.planet` + `eng.gen.planet_chunk`), destructible ASCII voxel structures (`eng.asset.voxel_ascii`), procedural flora/creatures (`eng.gen.spawn_flora`), Planck blackbody fire/smoke (`eng.fx.spawn`), and physical Gerstner water (`eng.fx.water`) on oceanic/swamp planets.

#### Scenario: Water planet enables Gerstner ocean and Horror Moon enables dense eerie fog
- **WHEN** CoreUnit drops onto a Water Planet versus a Horror Moon
- **THEN** the Water Planet enables Gerstner wave water and buoyancy cooling while the Horror Moon configures low-visibility eerie fog, dark skybox stars, and derelict flickering lights

### Requirement: Fight, Patrol, and Rescue Mercenary Contracts
Every planet SHALL offer deterministic procedural contracts across three mission archetypes: Fight (eliminate enemy lance/boss), Patrol (traverse and scan sequential city/landscape waypoints while repelling ambushes), and Rescue (reach a besieged beacon/VIP, clear threats, and extract the VIP via mech or on-foot EVA back to the Dropship).

#### Scenario: Completing Fight, Patrol, and Rescue objectives unlocks Dropship extraction
- **WHEN** all enemy mechs are neutralized in Fight, all patrol beacons are scanned in Patrol, or the rescued VIP is extracted in Rescue
- **THEN** the contract status transitions to `EXTRACT`, guiding CoreUnit back up the Dropship ramp for liftoff and payout
