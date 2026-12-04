# Audio Soundscape, Voice-Over, Mixing, and Haptic Feedback Specification

## Purpose
Defines situational heavy-metal and cyber-breakbeat music, 3-track Jukebox switching, spatial 3D sound effects, pocket ambience, "Bitchin' Jensy" and CoreUnit VHF radio-squelch voice alerts, dynamic mixing/ducking, and optional haptic feedback across Desktop, Web, Mobile, and WebXR.

## Requirements

### Requirement: Situational Heavy-Metal Soundtrack, Jukebox Tracks, 3D Spatial SFX, and Pocket Ambience
The game SHALL play pocket-appropriate music and ambience (clubbed bar groove in "The Rusty Reactor", industrial transit pulse on Jumpship/Orbital decks with 3 switchable Leisure Jukebox tracks, dread drone on Horror Moons, and heavy combat riffs during planetary drops) alongside 3D spatialized and WebAudio SFX for bipedal mech footsteps, 3-beat startup cues, weapon fire, melee cleaves, armor hits, limb severing, heat alarms, and J.E.N.S. Mini-Nuke blasts.

#### Scenario: Entering different pockets transitions music groove and plays 3D combat SFX
- **WHEN** the player spins the Jumpship Jukebox and later drops into planetary Mech combat firing cannons and a Mini-Nuke
- **THEN** the Jukebox switches the active track and transitions into heavy combat music while mech footsteps, cannon fire, limb loss, and Mini-Nuke detonations play spatialized SFX

### Requirement: "Bitchin' Jensy" & Crew Radio-Squelch Audio, Dynamic Ducking, and Haptic Feedback
The game SHALL pair "Bitchin' Jensy" cockpit alerts and CoreUnit crew radio transmissions with VHF radio-squelch clicks, formant comms pips, or speech synthesis, SHALL duck background music during voice/alert playback and apply cockpit interior filtering, and SHALL trigger optional haptic feedback (when supported and enabled in Settings) on mech stomps, incoming damage, limb loss, and Mini-Nuke blasts.

#### Scenario: Overheat alert and squad order callout duck background music and emit radio/haptic cues
- **WHEN** reactor heat exceeds `85%` or the player cycles Squad Orders while music and haptics are enabled
- **THEN** the radio-squelch callout and heat alert play over ducked music (`>= 6 dB` attenuation) and trigger haptic pulses on supported devices
