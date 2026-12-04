#!/usr/bin/env python3
"""Smoke-test packaged J.E.N.S. WebAssembly/WebGL2 + Mobile 'Pocket Deck' UI in headless Chrome."""

from __future__ import annotations

import argparse
import functools
import http.server
import os
import shutil
import subprocess
import sys
import tempfile
import threading

FATAL_MARKERS = (
    "TypeError:",
    "ReferenceError:",
    "SyntaxError:",
    "RuntimeError:",
    "Aborted(",
    "Load Error:",
    "Boot failed",
    "[shader] Compile error",
    "[shader] Link error",
    "[render] hdr_fbo incomplete",
)


def find_chrome() -> str | None:
    for name in ("google-chrome", "google-chrome-stable", "chromium", "chromium-browser"):
        p = shutil.which(name)
        if p:
            return p
    return None


def run_case(chrome: str, url: str, out_png: str, label: str, extra_args: tuple[str, ...] = (), budget_ms: int = 4500) -> bool:
    cmd = [
        chrome, "--headless=new", "--no-sandbox", "--disable-dev-shm-usage",
        "--use-gl=angle", "--use-angle=swiftshader", "--enable-unsafe-swiftshader",
        "--enable-webgl", "--ignore-gpu-blocklist",
        f"--virtual-time-budget={budget_ms}", "--enable-logging=stderr",
        *extra_args, f"--screenshot={out_png}", url,
    ]
    res = subprocess.run(cmd, capture_output=True, text=True, timeout=120)
    for ln in (res.stderr or "").splitlines():
        if "CONSOLE" in ln and any(m in ln for m in FATAL_MARKERS):
            print(f"[WEB FAIL] {label}: {ln}", file=sys.stderr)
            return False
    if not os.path.isfile(out_png) or os.path.getsize(out_png) < 8192:
        print(f"[WEB FAIL] {label}: missing or blank screenshot ({out_png})", file=sys.stderr)
        return False
    print(f"[WEB PASS] {label} rendered cleanly in headless Chrome ({os.path.getsize(out_png)} bytes)")
    return True


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("dist_dir", nargs="?", default="dist")
    ap.add_argument("--out-shots", default="")
    args = ap.parse_args()

    dist_dir = os.path.abspath(args.dist_dir)
    audio_reqs = [
        f"games/just_enjoy_nuking_stuff/assets/audio/{fn}"
        for fn in (
            "bgm_bar_clubbed.mp3", "bgm_transit_industrial.mp3", "bgm_combat_heavy.mp3", "bgm_horror_drone.mp3",
            "sfx_step.mp3", "sfx_cannon.mp3", "sfx_laser.mp3", "sfx_cleave.mp3", "sfx_hit.mp3", "sfx_limb.mp3",
            "sfx_nuke_launch.mp3", "sfx_nuke_blast.mp3", "sfx_boom.mp3", "sfx_startup.mp3", "sfx_alarm.mp3",
            "sfx_chime.mp3", "sfx_radio.mp3",
        )
    ]
    for req in ("index.html", "engine.js", "engine.wasm", "manifests/just_enjoy_nuking_stuff.json", *audio_reqs):
        p = os.path.join(dist_dir, req)
        if not os.path.isfile(p) or os.path.getsize(p) < 64:
            print(f"[WEB FAIL] missing or empty {p}", file=sys.stderr)
            return 1

    chrome = find_chrome()
    if not chrome:
        print("[SKIP] No Chrome/Chromium binary found for web smoke test")
        return 0

    handler = functools.partial(http.server.SimpleHTTPRequestHandler, directory=dist_dir)
    srv = http.server.ThreadingHTTPServer(("127.0.0.1", 0), handler)
    port = srv.server_address[1]
    threading.Thread(target=srv.serve_forever, daemon=True).start()

    try:
        with tempfile.TemporaryDirectory() as tmp:
            shot_dir = os.path.abspath(args.out_shots) if args.out_shots else tmp
            os.makedirs(shot_dir, exist_ok=True)
            cases = [("desktop-960x600", f"http://127.0.0.1:{port}/index.html", "web_desktop.png", ("--window-size=960,600",), 1800)]
            if args.out_shots:
                cases += [
                    ("mobile-combat-landscape", f"http://127.0.0.1:{port}/index.html?touch=1&deck_demo=combat", "08_mobile_combat_landscape.png", ("--window-size=844,390", "--force-device-scale-factor=2"), 3200),
                    ("mobile-bar-portrait", f"http://127.0.0.1:{port}/index.html?touch=1", "09_mobile_bar_portrait.png", ("--window-size=390,844", "--force-device-scale-factor=2"), 2200),
                ]
            for label, url, fn, extra, budget in cases:
                if not run_case(chrome, url, os.path.join(shot_dir, fn), label, extra, budget):
                    return 1

            node = shutil.which("node")
            ui_test = os.path.join(os.path.dirname(os.path.abspath(__file__)), "test_mobile_ui.mjs")
            if node and os.path.isfile(ui_test):
                res = subprocess.run([node, ui_test, "--chrome", chrome, "--url", f"http://127.0.0.1:{port}"], timeout=360)
                if res.returncode != 0:
                    return 1
    finally:
        srv.shutdown()

    return 0


if __name__ == "__main__":
    raise SystemExit(main())
