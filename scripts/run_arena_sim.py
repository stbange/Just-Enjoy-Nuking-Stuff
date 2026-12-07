#!/usr/bin/env python3
"""Compile & run a fast JIT-enabled LuaJIT runner executing 840+ bot-vs-bot Arena balance simulations."""

from __future__ import annotations

import argparse
import subprocess
import sys
from pathlib import Path

RUNNER_C = r"""
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <lua.h>
#include <lauxlib.h>
#include <lualib.h>

int main(int argc, char **argv) {
    if (argc < 2) {
        fprintf(stderr, "Usage: %s <script.lua> [--assert]\n", argv[0]);
        return 2;
    }
    lua_State *L = luaL_newstate();
    luaL_openlibs(L);
    for (int i = 2; i < argc; i++) {
        if (strcmp(argv[i], "--assert") == 0) {
            lua_pushboolean(L, 1);
            lua_setglobal(L, "ARENA_SIM_ASSERT");
        } else if (strcmp(argv[i], "--stress") == 0) {
            lua_pushboolean(L, 1);
            lua_setglobal(L, "ARENA_SIM_STRESS");
        }
    }
    if (luaL_dofile(L, argv[1]) != 0) {
        fprintf(stderr, "[ARENA SIM FAIL] %s\n", lua_tostring(L, -1));
        lua_close(L);
        return 1;
    }
    lua_close(L);
    return 0;
}
"""


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--assert", dest="do_assert", action="store_true", help="Enforce statistical balance assertions")
    ap.add_argument("--stress", dest="do_stress", action="store_true", help="Run Full-Team 5-CoreUnit Role & Breaking-Point stress simulations")
    args = ap.parse_args()

    root = Path(__file__).resolve().parent.parent
    build_dir = root / "build-cov"
    build_dir.mkdir(exist_ok=True)
    src = build_dir / "arena_sim_runner.c"
    runner = build_dir / "arena_sim_runner"
    src.write_text(RUNNER_C, encoding="utf-8")

    cflags = subprocess.check_output(["pkg-config", "--cflags", "--libs", "luajit"], text=True).split()
    subprocess.run(["gcc", "-O2", str(src), "-o", str(runner)] + cflags + ["-lm"], check=True)

    cmd = [str(runner), str(root / "game" / "tests" / "arena_sim.lua")]
    if args.do_assert:
        cmd.append("--assert")
    if args.do_stress:
        cmd.append("--stress")
    return subprocess.run(cmd, cwd=str(root)).returncode


if __name__ == "__main__":
    raise SystemExit(main())
