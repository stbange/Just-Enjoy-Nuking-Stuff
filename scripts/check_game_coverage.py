#!/usr/bin/env python3
"""Compile & run LuaJIT unit tests and enforce >= 95.0% line coverage on game/scripts/*.lua."""

from __future__ import annotations

import os
import subprocess
import sys
from pathlib import Path

THRESHOLD = 95.0


def main() -> int:
    root = Path(__file__).resolve().parent.parent
    build_dir = root / "build-cov"
    build_dir.mkdir(exist_ok=True)
    runner = build_dir / "lua_cov_runner"
    info_path = build_dir / "game_lua_coverage.info"

    cflags = subprocess.check_output(["pkg-config", "--cflags", "--libs", "luajit"], text=True).split()
    cmd_cc = ["gcc", "-O2", "-Wall", "-Wextra", str(root / "scripts" / "lua_cov_runner.c"), "-o", str(runner)] + cflags + ["-lm"]
    subprocess.run(cmd_cc, check=True)

    subprocess.run(
        [str(runner), "game/scripts/main.lua", str(root / "game" / "tests" / "unit_suite.lua"), str(info_path)],
        cwd=str(root),
        check=True,
    )

    total = 0
    hit = 0
    missed: list[int] = []
    for raw in info_path.read_text(encoding="utf-8").splitlines():
        if raw.startswith("DA:"):
            ln_s, cnt_s = raw[3:].split(",")[:2]
            total += 1
            if int(cnt_s) > 0:
                hit += 1
            else:
                missed.append(int(ln_s))

    pct = (100.0 * hit / total) if total else 0.0
    status = "PASS" if pct >= THRESHOLD else "FAIL"
    print(f"\n=== Game Lua Line Coverage (game/scripts/main.lua) ===")
    print(f"[{status}] {pct:.2f}% ({hit}/{total}) — required >= {THRESHOLD:.1f}%")
    if missed:
        print(f"  Uncovered lines ({len(missed)}): {missed[:30]}")
    return 0 if pct >= THRESHOLD else 1


if __name__ == "__main__":
    raise SystemExit(main())
