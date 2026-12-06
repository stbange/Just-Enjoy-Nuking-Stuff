# Procedural Solar System, Infinite Planetary Frontiers, and Contracts Specification

## Purpose
Defines deterministic generation of 5 to 10 themed celestial bodies per solar system powered by `eng.gen.*`, unbounded streaming planetary worlds, active biome weather and shootable battlefield silos, Corporate Hot-Drop reinforcements, and six dynamic frontier contract types (`Fight`, `Patrol`, `Rescue`, `Assassinate`, `Convoy`, and `Defense`).

## Requirements

### Requirement: Deterministic 5 to 10 Planet Solar Systems Powered by eng.gen
Each solar system seed SHALL deterministically generate between `5` and `10` playable worlds using `eng.gen.star_system` and `eng.gen.seed_derive`, guaranteeing diverse themed archetypes including Desert Planet, Horror Moon, Water Planet, Neon Voxel Megacity, Volcanic Foundry, Glacial Tundra, Toxic Acid Swamp, and Cratered Scrapyard Moon.

#### Scenario: Seeded solar system always yields 5 to 10 distinct themed worlds
- **WHEN** the solar system generator runs for any integer system seed
- **THEN** it produces between 5 and 10 planets/moons with reproducible names (`eng.gen.name`), orbital distances, gravity, heat modifiers, and at least one Desert Planet, Horror Moon, and Water Planet

### Requirement: Unbounded Streaming Frontiers, Shootable Hazard Silos, and Active Planetary Weather
Every planetary drop zone SHALL render through `lowres_realism` `360p` PBR with an unbounded `3x3` sliding `240m` ground grid and `160m` coordinate-hashed frontier sectors, featuring shootable Cryo-Nitrogen (`-50` ally heat, `4.5s` enemy freeze) and Volatile Promethium silos plus biome-specific physics (`0.45G`/`0.55G` moon jump-jets, Desert crosswind drift, Glacial/Swamp `eng.sim.rain`, and Volcanic telegraphed magma vents).

#### Scenario: Shooting Cryo and Promethium silos and braving Volcanic magma vents alters combat thermodynamics
- **WHEN** a player ruptures a Cryo-Nitrogen Silo near an enemy and steps clear of a telegraphed Volcanic magma vent ring
- **THEN** nearby allies vent `-50` heat while the enemy freezes (`0.5x` speed, `+30%` brittle damage), and the magma vent erupts after `1.8s` without hitting airborne or evading mechs

### Requirement: Six Dynamic Frontier Contracts, Corporate Hot-Drops, and Failure/Retry Flows
Every planet SHALL separate the calm Drop Zone from the Recon Picket and Corporate Stronghold across six contract types: `Fight`, `Patrol`, `Rescue`, `Assassinate`, `Convoy` (intercepting 3 Bullion Crawlers before `-560m` escape), and `Defense` (protecting a Seismic Thumper Rig for `48s` across Hot-Drop waves). Losing the player mech, VIP, Thumper Rig, or Convoy SHALL trigger Contract Failure with Retry or Abort.

#### Scenario: Intercepting all Convoy Crawlers or defending the Seismic Thumper Rig unlocks extraction
- **WHEN** CoreUnit destroys all three Armored Bullion Crawlers before `-560m` in `Convoy` or defends the Seismic Thumper Rig until `0s` in `Defense`
- **THEN** mid-mission Corporate Assault Dropship hot-drops deploy hunter-killers on schedule and completing the objective transitions the contract to `EXTRACT`

#### Scenario: Convoy escape or Seismic Thumper destruction triggers Contract Failure and Retry flow
- **WHEN** an Armored Convoy Crawler crosses `-560m` or hostile fire reduces the Seismic Thumper Rig's HP to zero
- **THEN** the game transitions to the Contract Failure screen stating the cause and offering Retry Contract or Abort to Station

### Requirement: Multi-System Difficulty Scaling and Economy Balance Benchmarks
Enemy lance size, combined-arms chassis mix (`SAUCER`, `LOCUST`, `SHADOW`, `DREAD`, `OVERLORD`), armor multipliers, and C-Bill payouts SHALL scale progressively across planet threat tiers and solar-system jump count using mod-configurable parameters (`jens:init_data`), maintaining healthy Fun Audit skill gap and strategic choice entropy.

#### Scenario: Advancing to a higher solar system tier scales enemies and rewards
- **WHEN** CoreUnit jumps to Solar System tier `2` or higher after clearing contracts
- **THEN** generated contracts spawn tougher combined-arms enemy lances with proportionally increased gross C-Bill payouts

