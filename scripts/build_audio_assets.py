#!/usr/bin/env python3
"""Generate J.E.N.S. Heavy Metal SFX & Cyber-Breakbeat Soundtrack via ElevenLabs (CC BY 4.0)."""

from __future__ import annotations

import argparse
import os
from pathlib import Path

from dotenv import load_dotenv
from elevenlabs import ElevenLabs

ROOT = Path(__file__).resolve().parent.parent
AUDIO_DIR = ROOT / "game" / "assets" / "audio"

SFX_SPECS: list[tuple[str, float, float, str]] = [
    (
        "sfx_step.mp3",
        0.8,
        0.65,
        "Colossal 100-ton giant heavy-metal mech footstep stomp: massive chest-rattling sub-bass seismic ground thud, hydraulic piston hiss, and heavy cast-iron armor clank.",
    ),
    (
        "sfx_cannon.mp3",
        0.9,
        0.65,
        "Over-the-top giant mech rotary autocannon blast: thunderous sub-bass propellant boom, heavy metallic breech slam, and distorted industrial cannon punch.",
    ),
    (
        "sfx_laser.mp3",
        0.8,
        0.65,
        "Massive sci-fi mech heavy plasma laser beam shot: aggressive high-voltage capacitor crack, searing distorted synth-metal energy sizzle, and deep sub-bass recoil hum.",
    ),
    (
        "sfx_cleave.mp3",
        1.0,
        0.65,
        "Giant heavy-metal battlemech motorized chainsword cleave: roaring chainsaw blade rip, supersonic heavy steel sword whoosh, molten spark shower, and bassy metallic impact.",
    ),
    (
        "sfx_hit.mp3",
        0.7,
        0.65,
        "Heavy armor impact on a giant steel mech: explosive kinetic shell crunching thick iron plating, flying shrapnel sparks, and deep sub-bass hull thud.",
    ),
    (
        "sfx_limb.mp3",
        1.3,
        0.65,
        "Catastrophic giant mech limb sheared off: screeching torn structural steel, snapping hydraulic actuators, high-voltage arc-weld explosion, and heavy iron arm crashing.",
    ),
    (
        "sfx_nuke_launch.mp3",
        1.5,
        0.65,
        "Tactical mini-nuke missile tube launch: heavy pneumatic silo hatch pop, cheeky two-tone atomic warning chirp, and roaring solid-rocket booster whoosh with deep sub-bass rumble.",
    ),
    (
        "sfx_nuke_blast.mp3",
        4.0,
        0.70,
        "Absurdly massive over-the-top tactical mini-nuke detonation: blinding plasma crack followed by an earth-shattering sub-bass thermonuclear shockwave drop, roaring fireball inferno, and rumbling skyscraper debris.",
    ),
    (
        "sfx_boom.mp3",
        1.8,
        0.65,
        "Massive battlemech reactor explosion: huge punchy cinematic blast with tearing heavy metal shrapnel, secondary plasma pop, and deep sub-bass shockwave.",
    ),
    (
        "sfx_startup.mp3",
        1.3,
        0.65,
        "Heavy retro-industrial battlemech cockpit ignition switch: chunky bakelite breaker clunk, rising fusion turbine power-up whine, and warm analog synth chord.",
    ),
    (
        "sfx_alarm.mp3",
        1.1,
        0.70,
        "Urgent battlemech cockpit reactor overheat klaxon: gritty industrial warning horn with aggressive low brassy synth buzz and deep sub-bass pulse.",
    ),
    (
        "sfx_chime.mp3",
        0.8,
        0.65,
        "Heavy-metal mercenary terminal confirmation chime: crisp mechanical cash-latch clink fused with a punchy warm analog synth power-chord sting.",
    ),
    (
        "sfx_radio.mp3",
        0.5,
        0.75,
        "Tactical mech cockpit radio squelch: crisp military mic click, tiny burst of analog static, and two-tone cybernetic telemetry bleep.",
    ),
]

MUSIC_SPECS: list[tuple[str, int, str]] = [
    (
        "bgm_bar_clubbed.mp3",
        60000,
        "Late-90s cyberpunk noir lounge instrumental at 88 BPM. Opens with dramatic minor-key legato orchestral string ensemble cellos and violins playing a haunting descending theme over sparse moody acoustic piano chords and arpeggios, then drops into a filthy, heavily compressed crunchy vinyl trip-hop breakbeat drum groove with massive punchy kick, crisp snapping snare, and deep rattling analog sub-bass. Cool, smoky, swaggering underground mercenary bar atmosphere with dark metallic undertones.",
    ),
    (
        "bgm_transit_industrial.mp3",
        45000,
        "Dark late-90s sci-fi industrial cyberpunk spacecraft transit instrumental at 118 BPM. Throbbing distorted analog sub-bass pulse, rhythmic heavy metallic hydraulic percussion, ominous low brass swells, squelchy 303 acid synth sequence, and crisp driving breakbeat hi-hats evoking a colossal iron warship charging its hyper-drive before an orbital mech drop. Heavy, mechanical, tense, cinematic.",
    ),
    (
        "bgm_combat_heavy.mp3",
        60000,
        "Explosive late-90s cyber-industrial heavy metal big-beat action soundtrack instrumental at 132 BPM. Downtuned chugging distorted baritone heavy-metal electric guitar riffs locked to a slamming, over-the-top compressed breakbeat drum groove, snarling resonant acid synth basslines, massive sub-bass drops, dramatic brass stabs, and swaggering giant-mech warfare energy. Massive, bass-heavy, badass, tongue-in-cheek blockbuster action.",
    ),
    (
        "bgm_horror_drone.mp3",
        45000,
        "Dark biomechanical sci-fi industrial doom-metal horror instrumental at 94 BPM. Cavernous sub-bass earthquake drones, dissonant metallic brass clusters, eerie echoing industrial sonar scrapes, crushing slow low-tuned heavy metal guitar chugs, and tense glitching tribal machine percussion on a haunted alien moon. Oppressive, massive, cinematic.",
    ),
]


def write_stream(chunks, dst: Path) -> int:
    tmp = dst.with_suffix(dst.suffix + ".part")
    total = 0
    with open(tmp, "wb") as f:
        for chunk in chunks:
            if chunk:
                f.write(chunk)
                total += len(chunk)
    if total < 256:
        tmp.unlink(missing_ok=True)
        raise RuntimeError(f"Generated empty/truncated audio for {dst.name} ({total} bytes)")
    tmp.replace(dst)
    return total


def main() -> int:
    load_dotenv(ROOT / ".env")
    if not os.environ.get("ELEVENLABS_API_KEY"):
        raise SystemExit("ELEVENLABS_API_KEY is not set in environment or .env")

    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--force", action="store_true", help="Regenerate files even if already present")
    ap.add_argument("--only", default="", help="Substring filter on output filename")
    args = ap.parse_args()

    AUDIO_DIR.mkdir(parents=True, exist_ok=True)
    client = ElevenLabs()

    for filename, dur_s, influence, prompt in SFX_SPECS:
        if args.only and args.only not in filename:
            continue
        dst = AUDIO_DIR / filename
        if dst.is_file() and dst.stat().st_size > 256 and not args.force:
            print(f"[SKIP] {filename} ({dst.stat().st_size} bytes)")
            continue
        print(f"[SFX] Generating {filename} ({dur_s:.1f}s)...", flush=True)
        audio = client.text_to_sound_effects.convert(
            text=prompt,
            model_id="eleven_text_to_sound_v3",
            duration_seconds=dur_s,
            prompt_influence=influence,
            output_format="mp3_44100_128",
        )
        sz = write_stream(audio, dst)
        print(f"  -> saved {dst.relative_to(ROOT)} ({sz} bytes)", flush=True)

    for filename, dur_ms, prompt in MUSIC_SPECS:
        if args.only and args.only not in filename:
            continue
        dst = AUDIO_DIR / filename
        if dst.is_file() and dst.stat().st_size > 256 and not args.force:
            print(f"[SKIP] {filename} ({dst.stat().st_size} bytes)")
            continue
        print(f"[MUSIC] Composing {filename} ({dur_ms // 1000}s)...", flush=True)
        audio = client.music.compose(
            prompt=prompt,
            music_length_ms=dur_ms,
            model_id="music_v2_5",
            force_instrumental=True,
            output_format="mp3_44100_128",
        )
        sz = write_stream(audio, dst)
        print(f"  -> saved {dst.relative_to(ROOT)} ({sz} bytes)", flush=True)

    return 0


if __name__ == "__main__":
    raise SystemExit(main())
