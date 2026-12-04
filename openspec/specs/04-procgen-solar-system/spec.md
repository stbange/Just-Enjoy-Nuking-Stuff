# Procedural Solar System, Themed Planets, and Contracts Specification

## Purpose
Defines deterministic generation of 5 to 10 themed celestial bodies per solar system powered by `eng.gen.*`, low-res realism visuals (`360p` HDR PBR, Gerstner water, blackbody fire, fog, shadows), Fight/Patrol/Rescue contracts, explicit contract failure/retry flows, and multi-system difficulty scaling.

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

### Requirement: Fight, Patrol, and Rescue Contracts with Hard-Surface Props and Retry Flow
Every planet SHALL spawn an Octagonal Hot-LZ Blast Pad, destructible Corporate AA Flak Turrets, steel barricades, and Fight (eliminate enemy lance), Patrol (scan sculpted Patrol Uplink Towers), or Rescue (extract Armored VIP Escape Pod) objectives transitioning to `EXTRACT` on completion. Losing the player mech or Rescue VIP SHALL trigger Contract Failure with Retry or Abort to Station.

#### Scenario: Completing Fight, Patrol, or Rescue objectives unlocks Dropship extraction
- **WHEN** all enemy mechs are neutralized in Fight, all Patrol Uplink Towers are scanned in Patrol, or the Armored VIP Escape Pod is extracted in Rescue
- **THEN** the contract status transitions to `EXTRACT` with emerald Hot-LZ beacons guiding CoreUnit back up the Dropship ramp for liftoff and payout

#### Scenario: Player mech destruction or VIP loss triggers Contract Failure and Retry flow
- **WHEN** the player's mech loses `CT`/`HD`/both legs or enemy fire kills the Rescue VIP
- **THEN** the game transitions to the Contract Failure screen stating the cause and offering Retry Contract or Abort to Station

### Requirement: Multi-System Difficulty Scaling and Economy Balance Benchmarks
Enemy lance size, armor multipliers, aggression, and C-Bill payouts SHALL scale progressively across planet threat tiers and solar-system jump count using mod-configurable parameters (`jens:init_data`), keeping repair costs proportional to payouts and maintaining healthy Fun Audit balance.

#### Scenario: Advancing to a higher solar system tier scales enemies and rewards
- **WHEN** CoreUnit jumps to Solar System tier `2` or higher after clearing contracts
- **THEN** generated contracts spawn tougher enemy lances with proportionally increased gross C-Bill payouts
