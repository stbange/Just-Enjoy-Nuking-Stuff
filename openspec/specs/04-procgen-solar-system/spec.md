# Procedural Solar System, Infinite Planetary Frontiers, and Contracts Specification

## Purpose
Defines deterministic generation of 5 to 10 themed celestial bodies per solar system powered by `eng.gen.*`, unbounded cutoff-free streaming planetary worlds (`3x3` sliding ground grid, `4.2 km` mountain horizon skirt, and coordinate-hashed frontier sectors), staged approach pacing, Fight/Patrol/Rescue/Assassinate contracts, explicit contract failure/retry flows, and multi-system difficulty scaling.

## Requirements

### Requirement: Deterministic 5 to 10 Planet Solar Systems Powered by eng.gen
Each solar system seed SHALL deterministically generate between `5` and `10` playable worlds using `eng.gen.star_system` and `eng.gen.seed_derive`, guaranteeing diverse themed archetypes including Desert Planet, Horror Moon, Water Planet, Neon Voxel Megacity, Volcanic Foundry, Glacial Tundra, Toxic Acid Swamp, and Cratered Scrapyard Moon.

#### Scenario: Seeded solar system always yields 5 to 10 distinct themed worlds
- **WHEN** the solar system generator runs for any integer system seed
- **THEN** it produces between 5 and 10 planets/moons with reproducible names (`eng.gen.name`), orbital distances, gravity, heat modifiers, and at least one Desert Planet, Horror Moon, and Water Planet

### Requirement: Unbounded Streaming Planetary Frontiers and Low-Res Realism Visual Lens
Every planetary drop zone SHALL render through `stbange/engine`'s `lowres_realism` `360p` lens with PBR lighting, soft shadows, biome skyboxes, parallax horizons, volumetric fog, Gerstner water on oceanic worlds, and an unbounded streaming terrain system (`3x3` sliding `240m` UV-tiled ground grid, `4.2 km` mountain horizon skirt, and coordinate-hashed `160m` frontier sectors with mesas, biome landmarks, and salvage pods) without map-edge clamps or GPU mesh leaks.

#### Scenario: Travelling kilometers into the planetary frontier streams sectors seamlessly with zero cutoff
- **WHEN** a player pilots a Mech or walks on foot across multiple `160m` sectors in any direction beyond the Stronghold
- **THEN** the `3x3` ground floor and `4.2 km` horizon skirt snap seamlessly beneath the player, coordinate-seeded mesas, biome landmarks, and salvage pods stream in and despawn cleanly behind them, and active visual/mesh counts remain bounded

### Requirement: Staged Approach Pacing and Fight, Patrol, Rescue, and Assassinate Contracts
Every planet SHALL separate the calm Sector `(0, 0)` Hot-LZ Drop Zone from the Sector `(0, -1)` Forward Recon Picket and Sector `(0, -2)` 6-blueprint Corporate Stronghold, supporting Fight, Patrol, Rescue, and Assassinate (`1.28x` Corporate `OVERLORD` Boss) contracts transitioning to `EXTRACT` on completion. Losing the player mech or Rescue VIP SHALL trigger Contract Failure with Retry or Abort to Station.

#### Scenario: Calm Drop Zone startup followed by completing Fight, Patrol, Rescue, or Assassinate unlocks extraction
- **WHEN** CoreUnit powers up on the calm Drop Zone, advances across the canyon approach, and neutralizes all hostiles in Fight, scans all Patrol Uplink Towers in Patrol, extracts the VIP Pod in Rescue, or destroys the Corporate `OVERLORD` Boss in Assassinate
- **THEN** no enemy fire occurs before advancing into aggro range, and completing the objective transitions the contract to `EXTRACT` with emerald Hot-LZ beacons guiding CoreUnit back up the Dropship ramp

#### Scenario: Player mech destruction or VIP loss triggers Contract Failure and Retry flow
- **WHEN** the player's mech loses `CT`/`HD`/both legs or enemy fire kills the Rescue VIP
- **THEN** the game transitions to the Contract Failure screen stating the cause and offering Retry Contract or Abort to Station

### Requirement: Multi-System Difficulty Scaling and Economy Balance Benchmarks
Enemy lance size, chassis mix (`SAUCER`, `DREAD`, `OVERLORD`), armor multipliers, aggression, and C-Bill payouts SHALL scale progressively across planet threat tiers and solar-system jump count using mod-configurable parameters (`jens:init_data`), keeping repair costs proportional to payouts and maintaining healthy Fun Audit balance.

#### Scenario: Advancing to a higher solar system tier scales enemies and rewards
- **WHEN** CoreUnit jumps to Solar System tier `2` or higher after clearing contracts
- **THEN** generated contracts spawn tougher enemy lances with proportionally increased gross C-Bill payouts
