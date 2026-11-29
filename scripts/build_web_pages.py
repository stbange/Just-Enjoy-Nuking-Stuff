#!/usr/bin/env python3
"""Package Just Enjoy Nuking Stuff (J.E.N.S.) unbaked Web & WebXR bundle for GitHub Pages."""

from __future__ import annotations

import argparse
import json
import os
import shutil
from pathlib import Path

SLUG = "just_enjoy_nuking_stuff"


def list_rel(base: Path, sub: str) -> list[str]:
    p = base / sub
    if not p.is_dir():
        return []
    out: list[str] = []
    for root, _, files in os.walk(p):
        for fn in sorted(files):
            if fn.endswith((".engsave", ".engrep", ".pyc")) or fn == ".DS_Store":
                continue
            full = Path(root) / fn
            out.append(full.relative_to(base).as_posix())
    return out


def copy_mapped(src_root: Path, rel_files: list[str], out_dir: Path, remap_prefix: tuple[str, str] | None = None) -> list[str]:
    mapped: list[str] = []
    for rel in rel_files:
        dst_rel = rel
        if remap_prefix and rel.startswith(remap_prefix[0]):
            dst_rel = remap_prefix[1] + rel[len(remap_prefix[0]):]
        dst = out_dir / dst_rel
        dst.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(src_root / rel, dst)
        mapped.append(dst_rel)
    return mapped


def build_player_html(shell_path: Path) -> str:
    html = shell_path.read_text(encoding="utf-8")
    html = html.replace("<title>Engine — Web &amp; WebXR Player</title>", "<title>Just Enjoy Nuking Stuff (J.E.N.S.) — Play in Browser &amp; WebXR</title>")
    html = html.replace('<a href="index.html">&larr; Games</a>', '<a href="https://github.com/stbange/Just-Enjoy-Nuking-Stuff" target="_blank" rel="noopener">J.E.N.S. GitHub</a>')
    html = html.replace(
        '<button id="btn-shot" class="btn" title="Save PNG Screenshot (F12)">Shot</button>',
        '<button id="btn-coop" class="btn" title="Join Co-op WebSocket Server (ws:// or wss://)">Co-op</button>\n      <button id="btn-shot" class="btn" title="Save PNG Screenshot (F12)">Shot</button>',
    )
    html = html.replace(
        '<button class="ap-jump" data-act="jump">JUMP</button>',
        '<button class="ap-jump" data-act="jump">NUKE</button>',
    )
    html = html.replace(
        '<button class="ap-use" data-act="interact">USE</button>',
        '<button class="ap-use" data-act="interact">USE</button>\n        <button style="left:6px;top:0;width:54px;height:42px;font-size:11px;" data-act="switch_crew">TGT</button>',
    )
    html = html.replace("'001_catacomb_blitz'", f"'{SLUG}'")
    coop_js = (
        "document.getElementById('btn-coop').onclick = () => {\n"
        "      const cur = params.get('server') || 'wss://';\n"
        "      const url = prompt('Enter CoreUnit Co-op WebSocket Server URL (ws:// or wss://):', cur);\n"
        "      if (url && /^wss?:\\/\\//i.test(url.trim())) {\n"
        "        const next = new URL(location.href);\n"
        "        next.searchParams.set('server', url.trim());\n"
        "        location.href = next.toString();\n"
        "      }\n"
        "    };\n    "
    )
    html = html.replace("document.getElementById('btn-help').onclick", coop_js + "document.getElementById('btn-help').onclick")
    return html


def main() -> int:
    root = Path(__file__).resolve().parent.parent
    ap = argparse.ArgumentParser()
    ap.add_argument("--wasm-dir", default=str(root / "build-web"))
    ap.add_argument("--out-dir", default=str(root / "dist"))
    args = ap.parse_args()

    wasm_dir = Path(args.wasm_dir).resolve()
    out_dir = Path(args.out_dir).resolve()
    engine_dir = root / "engine"

    if out_dir.exists():
        shutil.rmtree(out_dir)
    (out_dir / "manifests").mkdir(parents=True, exist_ok=True)

    # 1. Copy compiled Emscripten engine runtime
    for fn in ("engine.js", "engine.wasm", "engine.data"):
        src = wasm_dir / fn
        if src.is_file():
            shutil.copy2(src, out_dir / fn)

    # 2. Direct fullscreen player at BOTH index.html and play.html
    player_html = build_player_html(engine_dir / "web" / "shell_play.html")
    (out_dir / "index.html").write_text(player_html, encoding="utf-8")
    (out_dir / "play.html").write_text(player_html, encoding="utf-8")
    (out_dir / ".nojekyll").write_text("", encoding="utf-8")

    # 3. Copy unbaked engine runtime files + unbaked game/ and mods/
    shared_src = list_rel(engine_dir, "shaders") + list_rel(engine_dir, "lua/eng") + list_rel(engine_dir, "assets/shared")
    shared_files = copy_mapped(engine_dir, shared_src, out_dir)

    game_src = [f for f in list_rel(root, "game") if not f.startswith(("game/tests/", "game/saves/"))]
    game_files = copy_mapped(root, game_src, out_dir, remap_prefix=("game/", f"games/{SLUG}/"))

    mod_src = list_rel(root, "mods/big_bada_boom")
    mod_files = copy_mapped(root, mod_src, out_dir)

    meta = json.loads((root / "game" / "game.json").read_text(encoding="utf-8"))
    manifest = {
        "id": SLUG,
        "title": meta.get("title", "Just Enjoy Nuking Stuff (J.E.N.S.)"),
        "files": shared_files + game_files,
        "mod_files": mod_files,
    }
    (out_dir / "manifests" / f"{SLUG}.json").write_text(json.dumps(manifest, separators=(",", ":")), encoding="utf-8")
    print(f"Packaged J.E.N.S. Web/WebXR bundle in '{out_dir}' ({len(manifest['files'])} unbaked files).")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
