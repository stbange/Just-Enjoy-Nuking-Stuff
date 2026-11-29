# Audio Soundscape, Voice-Over, Mixing, and Haptic Feedback Specification

## Purpose
Defines situational music, spatial 3D sound effects, pocket ambience, "Bitchin' Jensy" voice/radio alerts, dynamic mixing/ducking, and optional haptic feedback across Desktop, Web, Mobile, and WebXR.

## Requirements

### Requirement: Situational Music, 3D Spatial SFX, and Pocket Ambience
The game SHALL play pocket-appropriate music and ambience (shady noir lounge pulse in "The Rusty Reactor", cabin hum in Shuttle/Jumpship/Dropship, combat rhythm on planets, eerie drone on Horror Moon) alongside 3D spatialized SFX (`eng.audio.play`) for bipedal mech footsteps, 3-beat startup cues, weapon fire, armor hits, limb severing, heat alarms, and J.E.N.S. Mini-Nuke blasts.

#### Scenario: Entering different pockets transitions ambience and plays 3D combat SFX
- **WHEN** the player leaves "The Rusty Reactor" for the Shuttle and later fires weapons or a Mini-Nuke on a planet
- **THEN** bar ambience crossfades to ship hum and mech footsteps, cannon fire, limb loss, and Mini-Nuke detonations play spatialized SFX

### Requirement: "Bitchin' Jensy" Voice Audio, Dynamic Ducking, and Haptic Feedback
The game SHALL pair "Bitchin' Jensy" cockpit alerts and key banter with voiced or synthesized radio-bleep audio, SHALL duck background music during voice/alert playback and apply cockpit interior muffling, and SHALL trigger optional haptic feedback (when supported and enabled in Settings) on mech stomps, incoming damage, limb loss, and Mini-Nuke blasts.

#### Scenario: Overheat alert ducks background music and emits haptic warning pulse
- **WHEN** reactor heat exceeds `85%` while music and haptics are enabled
- **THEN** the heat alert plays over ducked music (`>= 6 dB` attenuation) and triggers a brief haptic pulse on supported devices
