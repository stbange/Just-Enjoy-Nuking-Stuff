# CoreUnit Crew, Parody Tone, and Mercenary Career Specification

## Purpose
Defines the five playable CoreUnit mercenary characters, visible mech callsigns, satirical J.E.N.S. cockpit humor, mission debriefs, persistent multi-slot career saves, expanded refit upgrades, statistics, and parody commendations.

## Requirements

### Requirement: Five Playable CoreUnit Characters with Visible Callsigns
The game SHALL provide all five CoreUnit characters as selectable player identities in singleplayer and multiplayer: Jack Ware (`XRAY`, Commander), Meza Jocke (`C6P`, Weapons Specialist), Dr Ben Hedges (`DRDOOM`, Pilot), Balduin Makau (`BLOODMAKER`, Engineering), and Steve Strach (`FOENX`, Medic). Each character's mech SHALL display a visible high-contrast callsign plate on its exterior chassis and gantry bay.

#### Scenario: Switching active crew character updates mech callsign and role loadout
- **WHEN** a player selects or cycles to `C6P` (Meza Jocke) or `FOENX` (Steve Strach)
- **THEN** the character's signature mech chassis, weapon loadout, role perk (extra Mini-Nukes for `C6P`, Nano-Weld repair for `FOENX`), and visible callsign stencil texture (`C6P` / `FOENX`) match the chosen mercenary

### Requirement: Parody Humor, Mission Debrief, and "Bitchin' Jensy" Cockpit OS
The game SHALL surface satirical briefings, transit banter, "Bitchin' Jensy" cockpit warnings (high heat, override, limb loss, Mini-Nuke launches), a structured post-contract Mission Debrief (gross pay, crater fines, net C-Bills, kills, limbs severed, time), and a System Cleared celebration when all contracts in a system are finished.

#### Scenario: Collateral damage triggers satirical Mission Debrief at payout
- **WHEN** CoreUnit completes a contract after nuking destructible city blocks and collects payout at the Space Station Contact
- **THEN** the Mission Debrief shows gross contract C-Bills, comedic "unscheduled crater creation" fines, net reward, and combat stats while advancing career progress

#### Scenario: Clearing all worlds in a solar system triggers a System Cleared celebration
- **WHEN** the final remaining contract in the current solar system is settled
- **THEN** the game displays a System Cleared celebration summary and highlights jumping to a new procedural solar system

### Requirement: Multi-Slot Versioned Career Saves and Corruption Recovery
The career system SHALL support at least 3 named save slots (plus Web JSON export/import) persisting C-Bills, contracts, system seed, mech state, upgrades, stats, and commendations via `eng.save.write`/`read`, SHALL autosave with a visible indicator on payout, refit, and system jump, SHALL store `save_version` with migration, and SHALL recover safely with a notice on corrupt data.

#### Scenario: Career persists across save slots and reloads accurately
- **WHEN** the player refits mechs, earns C-Bills in Slot 2, and reloads Slot 2
- **THEN** reloading restores exact C-Bills, limb armor, upgrades, nuke count, statistics, and active system seed

#### Scenario: Corrupted save slot recovers cleanly without crashing
- **WHEN** a save slot contains malformed payload data or an incompatible `save_version`
- **THEN** the game surfaces a non-fatal recovery notice and allows starting a fresh career or selecting another valid slot

### Requirement: Expanded Refit Upgrades, Career Statistics, and Parody Commendations
The Station/Jumpship Refit Bay SHALL offer C-Bill upgrades for heatsinks, armor plating, gyro stability, and Mini-Nuke rack capacity, and the career profile SHALL track lifetime statistics (contracts, kills, severed limbs, nukes launched, crater fines, systems cleared) and unlock satirical in-game Commendations.

#### Scenario: Purchasing upgrades and crossing combat milestones unlocks commendations
- **WHEN** the player buys an armor or nuke-rack upgrade and crosses a lifetime destruction milestone
- **THEN** the mech stats update immediately, a satirical commendation unlocks with a toast notification, and both persist in the career save
