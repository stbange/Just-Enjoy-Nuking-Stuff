# CoreUnit Crew, Parody Tone, and Mercenary Career Specification

## Purpose
Defines the five playable CoreUnit mercenary characters, visible mech callsigns, satirical J.E.N.S. cockpit humor, and persistent mercenary career economy (C-Bills, mech repairs, upgrades, nuke restocking, and solar-system progression).

## Requirements

### Requirement: Five Playable CoreUnit Characters with Visible Callsigns
The game SHALL provide all five CoreUnit characters as selectable player identities in singleplayer and multiplayer: Jack Ware (`XRAY`, Commander), Meza Jocke (`C6P`, Weapons Specialist), Dr Ben Hedges (`DRDOOM`, Pilot), Balduin Makau (`BLOODMAKER`, Engineering), and Steve Strach (`FOENX`, Medic). Each character's mech SHALL display a visible high-contrast callsign plate on its exterior chassis and gantry bay.

#### Scenario: Switching active crew character updates mech callsign and role loadout
- **WHEN** a player selects or cycles to `C6P` (Meza Jocke) or `FOENX` (Steve Strach)
- **THEN** the character's signature mech chassis, weapon loadout, role perk (e.g., extra Mini-Nukes for `C6P`, Nano-Weld repair for `FOENX`), and visible callsign stencil texture (`C6P` / `FOENX`) match the chosen mercenary

### Requirement: Parody Humor and "Bitchin' Jensy" Cockpit OS
The game SHALL surface tongue-in-cheek corporate mercenary briefings, crew banter during vehicle transits, collateral-damage invoice deductions at payout, and satirical cockpit warnings ("Bitchin' Jensy") on high heat, heat override, limb loss, and J.E.N.S. Mini-Nuke launches.

#### Scenario: Collateral damage triggers satirical payout breakdown
- **WHEN** CoreUnit completes a contract after nuking destructible city blocks and returns to the Space Station Contact
- **THEN** payout calculates gross contract C-Bills minus a comedic "unscheduled crater creation" deduction while still rewarding net career progress and displaying a parody receipt

### Requirement: Persistent Mercenary Career and External Save State
The career system SHALL persist C-Bills, completed contracts, system seed, mech limb damage/repairs, heatsink upgrades, and J.E.N.S. Tactical Mini-Nuke inventory via `eng.save.write` / `eng.save.read`, and SHALL allow advancing to a newly generated solar system once contracts are cleared.

#### Scenario: Career persists repairs, restocking, and system jump across save/reload
- **WHEN** the player spends C-Bills at the Station or Jumpship to repair damaged limbs, buy heatsinks, restock Mini-Nukes, and saves the career
- **THEN** reloading restores the exact C-Bill balance, armor values, nuke count, and active solar system seed
