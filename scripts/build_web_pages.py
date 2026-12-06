#!/usr/bin/env python3
"""Package Just Enjoy Nuking Stuff (J.E.N.S.) Web, Mobile 'Pocket Deck' & WebXR bundle for GitHub Pages."""

from __future__ import annotations

import argparse
import json
import os
import shutil
from pathlib import Path

SLUG = "just_enjoy_nuking_stuff"

PLAYER_HTML = """<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="utf-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1, maximum-scale=1, user-scalable=no, viewport-fit=cover" />
  <title>Just Enjoy Nuking Stuff (J.E.N.S.) — Play in Browser, Mobile &amp; WebXR</title>
  <style>
    :root {
      --bg:#0b0e13; --steel-hi:#343c49; --steel-lo:#1c2129; --steel-bdr:#525e72;
      --bakelite-hi:#312018; --bakelite-lo:#1b120e; --bakelite-bdr:#634434;
      --phos:#38f2b8; --amber:#ffb020; --danger:#ff4d42; --text:#eef3f8; --muted:#95a2b3;
      --hud-scale:1;
    }
    /* Colorblind high-contrast palette overrides */
    body.cb-deutan { --phos:#56c8ff; --amber:#ffd447; --danger:#ff6ec7; }
    body.cb-protan { --phos:#4fd6ff; --amber:#ffe066; --danger:#d980ff; }
    body.cb-tritan { --phos:#52f2c8; --amber:#ff9e5e; --danger:#ff4f7b; }
    body.reduced-motion *, body.reduced-motion *::before, body.reduced-motion *::after {
      transition:none !important; animation:none !important;
    }

    * { box-sizing:border-box; user-select:none; -webkit-user-select:none; -webkit-touch-callout:none; }
    :focus-visible { outline:2px solid var(--amber); outline-offset:2px; }
    html, body {
      margin:0; padding:0; width:100%; height:100vh; height:100dvh;
      background:var(--bg); color:var(--text);
      font-family:ui-monospace, SFMono-Regular, Menlo, Monaco, Consolas, monospace;
      overflow:hidden; touch-action:none;
    }
    body { display:flex; flex-direction:column; }

    /* Atomic Bubble-Steel tactile panel & button treatments */
    .steel-panel {
      background:linear-gradient(180deg, rgba(52,60,73,0.95) 0%, rgba(26,31,39,0.96) 100%);
      border:1px solid var(--steel-bdr);
      box-shadow:inset 0 1px 0 rgba(255,255,255,0.16), 0 4px 12px rgba(0,0,0,0.55);
    }
    .bakelite-panel {
      background:linear-gradient(180deg, rgba(49,32,24,0.95) 0%, rgba(25,16,12,0.97) 100%);
      border:1px solid var(--bakelite-bdr);
      box-shadow:inset 0 1px 0 rgba(255,215,185,0.12), 0 4px 12px rgba(0,0,0,0.6);
    }
    .phos-box {
      background:radial-gradient(circle at 50% 50%, rgba(16,42,35,0.95) 0%, rgba(7,19,16,0.97) 100%);
      border:1px solid #2d745e;
      box-shadow:inset 0 0 10px rgba(56,242,184,0.15);
    }
    .hazard-wrap {
      background:repeating-linear-gradient(-45deg, #f2b718, #f2b718 7px, #191c21 7px, #191c21 14px);
      padding:3px; border-radius:10px;
    }
    .deck-btn {
      font-family:inherit; font-weight:800; color:var(--text); cursor:pointer;
      border-radius:8px; border:1px solid var(--steel-bdr);
      background:linear-gradient(180deg, #323b49 0%, #1d232d 100%);
      box-shadow:inset 0 1px 0 rgba(255,255,255,0.22), 0 2px 0 #0b0e13;
      touch-action:none; padding:6px 8px; font-size:11px; line-height:1.1;
      transition:transform 0.05s ease, filter 0.08s ease;
    }
    .deck-btn:active, .deck-btn.held {
      transform:translateY(2px);
      box-shadow:inset 0 1px 0 rgba(255,255,255,0.1), 0 0 0 #0b0e13;
      filter:brightness(1.16);
    }
    .deck-btn.primary {
      background:linear-gradient(180deg, #42f5be 0%, #1ca87d 100%);
      color:#052117; border-color:#9effdf;
    }
    .deck-btn.warn-btn {
      background:linear-gradient(180deg, #ffc043 0%, #cc8314 100%);
      color:#211202; border-color:#ffe094;
    }
    .deck-btn.danger-btn {
      background:linear-gradient(180deg, #d93829 0%, #871c14 100%);
      color:#fff; border-color:#ff948a;
    }

    /* Slim Single-Row Top Visor Strip (never wraps on mobile portrait!) */
    #topbar {
      flex:0 0 auto; height:40px;
      padding:0 calc(8px + env(safe-area-inset-right, 0px)) 0 calc(8px + env(safe-area-inset-left, 0px));
      gap:5px; z-index:30;
      display:flex; align-items:center; justify-content:space-between;
      background:linear-gradient(180deg, #272e39 0%, #171c24 100%);
      border-bottom:1px solid #455064; font-size:12px;
    }
    .visor-left { display:flex; align-items:center; gap:5px; min-width:0; flex:1 1 auto; overflow:hidden; }
    #hud-pilot {
      background:var(--amber); color:#1c1104; font-weight:900; padding:2px 6px;
      border-radius:4px; font-size:11px; flex-shrink:0;
    }
    #hud-loc { color:var(--phos); font-weight:700; white-space:nowrap; overflow:hidden; text-overflow:ellipsis; }
    #hud-cbills { color:#ffd978; font-weight:700; white-space:nowrap; flex-shrink:0; }
    #save-badge {
      display:none; padding:1px 5px; border-radius:4px; font-size:9px; font-weight:900;
      background:#16382e; color:var(--phos); border:1px solid var(--phos); flex-shrink:0;
    }
    #save-badge.show { display:inline-block; }

    #visor-mech { display:none; align-items:center; gap:5px; flex-shrink:0; }
    #visor-mech.active { display:flex; }
    #compass-pill { padding:2px 6px; border-radius:4px; font-size:11px; color:var(--phos); white-space:nowrap; }
    #heat-pill { padding:2px 6px; border-radius:4px; display:flex; align-items:center; gap:4px; font-size:11px; color:var(--amber); }
    .heat-track { width:48px; height:8px; background:#141b19; border:1px solid #355047; border-radius:3px; overflow:hidden; }
    #heat-fill { height:100%; width:0%; background:var(--amber); transition:width 0.1s linear; }
    #arena-pill { display:none; padding:2px 6px; border-radius:4px; font-size:10px; font-weight:800; color:var(--amber); white-space:nowrap; }
    #arena-pill.show { display:inline-flex; align-items:center; gap:4px; }
    .ar-sec { font-size:10px; font-weight:800; color:var(--muted); letter-spacing:0.5px; margin-top:2px; }
    .ar-grid { display:grid; grid-template-columns:repeat(2, 1fr); gap:5px; }
    .ar-grid-5 { display:grid; grid-template-columns:repeat(5, 1fr); gap:4px; }
    .ar-grid-3 { display:grid; grid-template-columns:repeat(3, 1fr); gap:5px; }
    .deck-btn.sel { border-color:var(--phos); color:var(--phos); background:linear-gradient(180deg, #1b4d3e 0%, #102e25 100%); box-shadow:0 0 8px rgba(56,242,184,0.28); }

    .visor-right { display:flex; align-items:center; gap:4px; flex-shrink:0; }
    #btn-cam { color:#9be8ff; }
    #btn-touch.active { border-color:var(--phos); color:var(--phos); }
    #btn-pause { color:var(--amber); padding:6px 7px; }

    /* Collapsible Utility Drawer */
    #util-drawer {
      display:none; position:absolute; top:44px; right:calc(8px + env(safe-area-inset-right, 0px)); z-index:45;
      width:254px; padding:8px; border-radius:10px; gap:6px; flex-wrap:wrap;
    }
    #util-drawer.open { display:flex; }
    #util-drawer .deck-btn { flex:1 1 72px; text-align:center; padding:7px 5px; }
    #util-drawer .xr-ready { border-color:var(--phos); background:#13352c; color:var(--phos); }
    #util-drawer .rec-active { border-color:#ff5c6a; background:#3d151d; color:#ff8590; }
    .drawer-link {
      width:100%; text-align:center; color:var(--amber); font-size:11px;
      text-decoration:none; padding-top:4px; border-top:1px solid #3b4556; font-weight:700;
    }

    /* Main 3D Viewport & Clean Touch-Look Layer */
    #canvas-wrap { position:relative; flex:1 1 auto; min-height:0; width:100%; overflow:hidden; }
    canvas#canvas { width:100%; height:100%; display:block; outline:none; touch-action:none; }
    #look-zone { position:absolute; inset:0; z-index:12; display:none; touch-action:none; }

    /* Loading Progress Pill */
    #status {
      position:absolute; top:14px; left:50%; transform:translateX(-50%);
      background:rgba(12,17,24,0.94); border:1px solid #3b4b63; padding:8px 14px;
      border-radius:12px; font-size:12px; color:var(--phos); z-index:35;
      pointer-events:none; width:min(340px, 90%); text-align:center;
    }
    #load-track { margin-top:6px; width:100%; height:6px; background:#141b24; border-radius:3px; overflow:hidden; border:1px solid #2d4259; }
    #load-fill { height:100%; width:8%; background:linear-gradient(90deg, var(--phos), var(--amber)); transition:width 0.15s ease; }

    #lock-hint {
      position:absolute; top:10px; right:10px; background:rgba(12,17,24,0.85);
      border:1px solid rgba(56,242,184,0.55); padding:4px 10px; border-radius:14px;
      font-size:11px; color:var(--phos); z-index:22; pointer-events:none; display:none;
    }

    /* Objective Pill + 360 Radar + Own-Mech Armor Strip (always clean, never overlapping deck!) */
    #obj-banner {
      position:absolute; top:8px; left:calc(8px + env(safe-area-inset-left, 0px)); z-index:21;
      padding:3px 9px; border-radius:10px; font-size:10px; font-weight:800; color:var(--amber);
      max-width:210px; white-space:nowrap; overflow:hidden; text-overflow:ellipsis;
      pointer-events:none; display:none;
    }
    #obj-banner.show { display:block; }

    #tac-cluster {
      position:absolute; top:34px; left:calc(8px + env(safe-area-inset-left, 0px)); z-index:21;
      display:none; align-items:flex-start; gap:6px; pointer-events:none;
    }
    #tac-cluster.active { display:flex; }
    #radar-wrap { padding:4px; border-radius:50%; width:80px; height:80px; display:flex; align-items:center; justify-content:center; }
    #radar-cv { width:72px; height:72px; border-radius:50%; display:block; }
    #own-armor {
      padding:4px 6px; border-radius:8px; font-size:9px; line-height:1.25; color:var(--phos);
      display:grid; grid-template-columns:repeat(2, auto); gap:1px 7px;
    }
    .oa-tag { font-weight:800; white-space:nowrap; }
    .oa-tag.warn { color:var(--amber); }
    .oa-tag.crit, .oa-tag.dead { color:var(--danger); }

    /* Subtitles / Comms Banner (top-right in landscape to never touch #obj-banner, centered in portrait!) */
    #comms-banner {
      position:absolute; right:calc(8px + env(safe-area-inset-right, 0px)); top:8px; z-index:22;
      padding:4px 12px; border-radius:14px; font-size:11px; color:var(--phos);
      max-width:calc(100% - 236px); white-space:nowrap; overflow:hidden; text-overflow:ellipsis;
      pointer-events:none; opacity:0.95; display:none;
    }
    #comms-banner.show { display:block; }
    body.sub-sm #comms-banner { font-size:10px; }
    body.sub-lg #comms-banner { font-size:14px; padding:6px 14px; white-space:normal; text-align:center; }

    /* J.E.N.S. Pocket Deck Mobile Overlay */
    #touch-hud { position:absolute; inset:0; pointer-events:none; display:none; z-index:20; }
    #touch-hud.visible { display:block; }
    body.touch-on #look-zone { display:block; }

    #look-hint {
      position:absolute; left:50%; top:38px; transform:translateX(-50%);
      padding:3px 10px; border-radius:12px; font-size:10px; font-weight:800;
      color:#b8ffea; background:rgba(9,16,22,0.72); border:1px solid rgba(56,242,184,0.4);
      pointer-events:none; transition:opacity 0.35s ease; letter-spacing:0.4px;
    }
    #look-hint.hidden { opacity:0; }

    .deck-mode {
      position:absolute;
      left:calc(8px + env(safe-area-inset-left, 0px));
      right:calc(8px + env(safe-area-inset-right, 0px));
      bottom:calc(8px + env(safe-area-inset-bottom, 0px));
      display:none; align-items:flex-end; justify-content:space-between; gap:8px;
      pointer-events:none;
    }
    .deck-mode.active { display:flex; }
    body.left-handed .deck-mode { flex-direction:row-reverse; }
    body.left-handed .foot-right { align-items:flex-start; }
    body.left-handed .combat-left, body.left-handed .combat-right { flex-direction:row-reverse; }

    /* MODE 1: On-Foot Bar / Hangar / EVA */
    .gimbal-pad {
      pointer-events:auto; width:120px; height:120px; border-radius:50%; padding:8px;
      position:relative; display:flex; align-items:center; justify-content:center;
      touch-action:none; flex-shrink:0;
    }
    .walk-well {
      width:100%; height:100%; border-radius:50%; background:#11161d;
      border:2px solid #4b5668; position:relative; display:flex; align-items:center; justify-content:center;
    }
    .walk-lbl { position:absolute; font-size:9px; color:#778496; font-weight:800; pointer-events:none; }
    .wl-n { top:4px; } .wl-s { bottom:4px; } .wl-w { left:6px; } .wl-e { right:6px; }
    .gimbal-knob {
      width:44px; height:44px; border-radius:50%;
      background:radial-gradient(circle at 35% 30%, #ffd275 0%, #b87924 72%, #6e4410 100%);
      border:2px solid #ffe6a6; box-shadow:0 4px 10px rgba(0,0,0,0.65);
      display:flex; align-items:center; justify-content:center;
      font-size:10px; font-weight:900; color:#231303; pointer-events:none;
    }
    #look-knob {
      background:radial-gradient(circle at 35% 30%, #72ffda 0%, #1c9e79 72%, #0c4d3b 100%);
      border-color:#b8ffea; color:#042016;
    }
    .foot-right { pointer-events:none; display:flex; flex-direction:column; align-items:flex-end; gap:7px; }
    .foot-cluster {
      pointer-events:auto; padding:7px; border-radius:12px; width:178px;
      display:flex; flex-direction:column; gap:5px;
    }
    #btn-foot-pri {
      padding:10px 7px; font-size:11px; background:linear-gradient(180deg, #42f5be 0%, #1ca87d 100%);
      color:#052117; border-color:#9effdf; text-align:center;
    }
    #btn-foot-pri.idle {
      background:linear-gradient(180deg, #2b3340 0%, #1b2029 100%);
      color:#93a1b3; border-color:#495569;
    }
    .foot-sub-row { display:flex; gap:5px; }
    #btn-foot-crew {
      flex:1; background:linear-gradient(180deg, #ffc043 0%, #cc8314 100%);
      color:#211202; border-color:#ffe094; padding:7px 5px; font-size:10px;
    }
    #btn-foot-sub { flex:1; padding:7px 5px; color:#bfe8ff; display:none; font-size:10px; }

    /* MODE 2: Flight Helm */
    .yoke-box {
      pointer-events:auto; padding:7px; border-radius:12px; width:146px;
      display:flex; flex-direction:column; gap:5px;
    }
    .yoke-mid { display:grid; grid-template-columns:1fr 1fr; gap:5px; }
    .flight-right {
      pointer-events:auto; padding:7px; border-radius:12px; width:188px;
      display:flex; flex-direction:column; gap:5px;
    }
    #flight-tel {
      display:none; font-size:9px; font-weight:800; letter-spacing:0.4px; text-align:center;
      color:#72f8ff; background:rgba(4,16,24,0.85); border:1px solid rgba(66,245,255,0.45);
      border-radius:6px; padding:3px 4px; white-space:nowrap; overflow:hidden; text-overflow:ellipsis;
    }
    #btn-flight-fire {
      display:none; padding:9px 6px; background:linear-gradient(180deg, #ff5638 0%, #b82414 100%);
      color:#fff4ee; border-color:#ff9f85; font-size:11px; letter-spacing:0.6px;
    }
    .flight-row { display:grid; grid-template-columns:1fr 1fr; gap:5px; }
    #btn-afterburner {
      padding:9px 5px; background:linear-gradient(180deg, #ffb833 0%, #cc7a10 100%);
      color:#241302; border-color:#ffe099; font-size:10px;
    }
    #btn-dock {
      padding:9px 5px; background:linear-gradient(180deg, #42f5be 0%, #1ca87d 100%);
      color:#052117; border-color:#9effdf; font-size:10px;
    }

    /* MODE 3: 3-Switch Mech Startup Ignition Rack */
    #deck-startup { justify-content:center; }
    .ignition-rack {
      pointer-events:auto; padding:10px; border-radius:12px; width:min(410px, 100%);
      display:flex; flex-direction:column; gap:7px;
    }
    .ign-hdr { display:flex; justify-content:space-between; font-size:11px; font-weight:800; color:var(--amber); }
    .ign-grid { display:grid; grid-template-columns:repeat(3, 1fr); gap:7px; }
    .ign-sw {
      padding:10px 6px; display:flex; flex-direction:column; align-items:center; gap:5px; opacity:0.55;
    }
    .ign-sw.next { opacity:1; border-color:var(--amber); box-shadow:0 0 12px rgba(255,176,32,0.4); }
    .ign-sw.on { opacity:1; border-color:var(--phos); background:linear-gradient(180deg, #184236 0%, #0f2922 100%); }
    .led { width:10px; height:10px; border-radius:50%; background:#ff3b30; box-shadow:0 0 6px #ff3b30; }
    .ign-sw.on .led { background:var(--phos); box-shadow:0 0 8px var(--phos); }

    /* MODE 4: Live 14m Mech Combat Deck */
    .combat-left { pointer-events:auto; display:flex; align-items:flex-end; gap:6px; }
    #throttle-rail {
      padding:6px; border-radius:11px; width:62px; display:flex; flex-direction:column; gap:4px;
      touch-action:none;
    }
    .rail-lbl { font-size:9px; text-align:center; color:var(--muted); font-weight:800; }
    .th-btn { padding:6px 2px; font-size:10px; text-align:center; }
    .th-btn.active {
      background:linear-gradient(180deg, #ffc043 0%, #cf8412 100%);
      color:#1f1102; border-color:#ffe39e;
    }
    .th-btn[data-th="0"].active {
      background:linear-gradient(180deg, #42f5be 0%, #1ca87d 100%);
      color:#042016; border-color:#9effdf;
    }
    .rudder-col { display:flex; flex-direction:column; gap:5px; }
    .rudder-top { display:grid; grid-template-columns:1fr 1fr; gap:4px; }
    #btn-order { color:var(--amber); padding:5px 6px; font-size:10px; }
    #btn-jet { color:#72f8ff; border-color:#2f7d8f; padding:5px 6px; font-size:10px; }
    #btn-align { color:var(--phos); padding:6px 8px; font-size:10px; }
    .rudder-pair { padding:4px; border-radius:10px; display:grid; grid-template-columns:1fr 1fr; gap:4px; }
    .rudder-pair .deck-btn { padding:9px 7px; font-size:10px; }
    .torso-pair .deck-btn { color:var(--phos); border-color:#357d67; padding:7px 6px; font-size:9px; }

    .combat-right { pointer-events:auto; display:flex; align-items:flex-end; gap:6px; }
    .weapons-col { display:flex; flex-direction:column; align-items:flex-end; gap:5px; }
    .sys-row { display:flex; gap:4px; }
    .sys-row .deck-btn { padding:5px 6px; font-size:10px; }
    .tac-row { display:grid; grid-template-columns:1fr 1fr; gap:4px; width:104px; }
    .tac-row .deck-btn { padding:5px 4px; font-size:9px; text-align:center; white-space:nowrap; }
    #btn-coolant { color:#7cf6ff; border-color:#2e8191; background:linear-gradient(180deg, #163842 0%, #0d2229 100%); }
    #btn-coolant.empty { opacity:0.45; }
    #btn-warhead { color:#ffd978; border-color:#8f6a24; }
    #btn-warhead.emp { color:#7cf6ff; border-color:#3be4ff; background:linear-gradient(180deg, #14384a 0%, #0b202b 100%); }
    #btn-ov.latched {
      background:linear-gradient(180deg, #d93829 0%, #871c14 100%);
      border-color:#ff948a; color:#fff;
    }
    #btn-fmode { color:var(--amber); }
    #btn-fmode.chain { border-color:var(--phos); color:var(--phos); }
    #btn-cleave { color:#ffe08a; border-color:#d98a22; background:linear-gradient(180deg, #4f3110 0%, #2d1a07 100%); }
    #btn-eva { color:#9be8ff; }
    #btn-nuke {
      width:104px; padding:6px 6px; text-align:center;
      background:linear-gradient(180deg, #6e1b1b 0%, #3d0e0e 100%);
      border-color:#d95850; color:#ffe6a3;
    }
    #btn-nuke.armed {
      background:linear-gradient(180deg, #ff2e24 0%, #a8110a 100%);
      border-color:#fff0a6; color:#fff; box-shadow:0 0 14px rgba(255,60,48,0.75);
    }
    #btn-fire {
      width:104px; height:48px; border-radius:24px; font-size:13px; letter-spacing:1px;
      background:linear-gradient(180deg, #e04a2d 0%, #8f2310 100%);
      border:2px solid #ffa38f; color:#fff;
    }
    .pd-col { display:flex; flex-direction:column; align-items:stretch; gap:5px; }
    #hit-arc {
      display:none; position:absolute; left:50%; top:50%; width:156px; height:156px;
      border-radius:50%; border:4px solid transparent; border-top-color:rgba(255,72,56,0.92);
      filter:drop-shadow(0 0 8px rgba(255,60,48,0.85)); pointer-events:none; z-index:19;
    }
    #hit-arc.show { display:block; }
    body.reduced-motion #hit-arc { display:none !important; }

    /* Interactive 8-Zone Phosphor Paper-Doll */
    #paper-doll {
      padding:6px; border-radius:11px; width:108px;
      display:flex; flex-direction:column; align-items:center; gap:3px;
    }
    #paper-doll.jammed { border-color:#c66eff; box-shadow:inset 0 0 12px rgba(198,110,255,0.28); }
    #paper-doll.jammed #pd-tgt { color:#df9eff; }
    .pd-hdr {
      width:100%; display:flex; align-items:center; justify-content:space-between;
      font-size:9px; color:var(--phos); font-weight:800;
    }
    #btn-next-tgt {
      background:#16382e; color:var(--phos); border:1px solid #35876e;
      border-radius:4px; padding:1px 4px; font-size:9px; font-family:inherit; font-weight:800; cursor:pointer;
    }
    .pd-row { display:flex; gap:2px; justify-content:center; width:100%; }
    .z-btn {
      font-family:inherit; font-size:8px; font-weight:900; padding:4px 0;
      border-radius:3px; border:1px solid #2f7a63; background:#14382d; color:#b8ffea;
      cursor:pointer; text-align:center; touch-action:none;
    }
    .z-hd { width:34px; }
    .z-arm { width:18px; }
    .z-tor { width:20px; }
    .z-leg { width:28px; }
    .z-btn.warn { background:#4a3510; border-color:#c98a18; color:#ffe099; }
    .z-btn.crit { background:#4f1717; border-color:#d94136; color:#ffb3ad; }
    .z-btn.dead { background:#181214; border-color:#3d282c; color:#6e5055; text-decoration:line-through; }
    .z-btn.locked { outline:2px solid #ffd466; outline-offset:0; color:#fff; }

    /* Atomic Bubble-Steel Accessible Modal System */
    .modal-backdrop {
      display:none; position:fixed; inset:0; z-index:60;
      background:rgba(5,8,13,0.78); align-items:center; justify-content:center; padding:12px;
      touch-action:auto;
    }
    .modal-backdrop.open { display:flex; }
    .modal-card {
      width:min(460px, 96vw); max-height:88dvh; overflow-y:auto;
      border-radius:14px; padding:14px; display:flex; flex-direction:column; gap:10px;
      touch-action:pan-y;
    }
    .modal-hdr {
      display:flex; align-items:center; justify-content:space-between; gap:8px;
      border-bottom:1px solid var(--steel-bdr); padding-bottom:8px;
    }
    .modal-title { font-size:15px; font-weight:900; color:var(--amber); letter-spacing:0.6px; }
    .modal-sub { font-size:11px; color:var(--muted); line-height:1.4; }
    .modal-actions { display:flex; flex-wrap:wrap; gap:8px; }
    .modal-actions .deck-btn { flex:1 1 120px; min-height:40px; font-size:12px; }
    .tab-bar { display:flex; flex-wrap:wrap; gap:4px; }
    .tab-btn { flex:1 1 70px; font-size:10px; padding:6px 4px; }
    .tab-btn.active { border-color:var(--phos); color:var(--phos); background:#13352c; }
    .tab-pane { display:none; flex-direction:column; gap:8px; }
    .tab-pane.active { display:flex; }
    .set-row {
      display:flex; align-items:center; justify-content:space-between; gap:8px;
      padding:5px 8px; border-radius:8px; background:rgba(12,16,22,0.55); border:1px solid #2b3444;
      font-size:11px;
    }
    .set-row input[type="range"] { width:120px; accent-color:var(--phos); }
    .set-row input[type="text"] {
      flex:1; background:#0d1219; color:var(--text); border:1px solid var(--steel-bdr);
      border-radius:6px; padding:5px 7px; font-family:inherit; font-size:11px;
      user-select:text; -webkit-user-select:text;
    }
    .stat-grid { display:grid; grid-template-columns:1fr auto; gap:4px 10px; font-size:12px; padding:8px; border-radius:8px; }
    .badge-chip {
      display:inline-block; padding:3px 7px; border-radius:6px; font-size:10px; font-weight:800;
      background:#2c2210; color:var(--amber); border:1px solid #8a6420; margin:2px;
    }
    .comms-list {
      max-height:240px; overflow-y:auto; display:flex; flex-direction:column; gap:4px;
      padding:6px; border-radius:8px; font-size:11px; line-height:1.35;
    }
    .ver-foot { font-size:10px; color:var(--muted); text-align:center; padding-top:4px; border-top:1px solid #2b3444; }

    /* Portrait & Narrow Phone Compaction (zero wrapping, zero overlap, wide-open 3D view!) */
    @media (max-width: 640px) {
      #hud-cbills { display:none; }
      #compass-pill { display:none; }
      .heat-track { width:34px; }
      .gimbal-pad { width:104px; height:104px; padding:6px; }
      .gimbal-knob { width:38px; height:38px; font-size:9px; }
      .foot-cluster { width:156px; padding:6px; }
      #throttle-rail { width:50px; padding:4px; }
      .th-btn { padding:5px 1px; font-size:9px; }
      .rudder-pair .deck-btn { padding:8px 5px; font-size:9px; }
      #btn-order, #btn-jet, #btn-align { padding:5px 4px; font-size:8px; }
      .tac-row, #btn-nuke, #btn-fire { width:84px; }
      .tac-row .deck-btn { padding:4px 2px; font-size:8px; }
      #btn-fire { height:42px; font-size:12px; }
      #paper-doll { width:92px; padding:4px; }
      .z-arm { width:15px; } .z-tor { width:17px; } .z-leg { width:24px; }
      #comms-banner { left:50%; right:auto; transform:translateX(-50%); top:8px; font-size:10px; max-width:92%; }
      #obj-banner { top:32px; font-size:9px; max-width:65%; }
      #look-hint { top:54px; font-size:9px; }
      #tac-cluster { top:56px; }
      #radar-wrap { width:64px; height:64px; }
      #radar-cv { width:56px; height:56px; }
    }
    @media (max-height: 430px) {
      #tac-cluster { top:30px; }
      #radar-wrap { width:60px; height:60px; }
      #radar-cv { width:52px; height:52px; }
      #own-armor { font-size:8px; padding:3px 5px; }
    }
  </style>
</head>
<body>
  <div id="topbar">
    <div class="visor-left">
      <span id="hud-pilot">XRAY</span>
      <span id="hud-loc">THE RUSTY REACTOR</span>
      <span id="hud-cbills">45,000 C-B</span>
      <span id="save-badge" aria-live="polite">SAVING...</span>
    </div>

    <div id="visor-mech">
      <div id="arena-pill" class="phos-box">W1/5 &middot; 0 FOES</div>
      <div id="compass-pill" class="phos-box">TRSO <span id="lbl-torso">+0&deg;</span> | LEG <span id="lbl-leg">0&deg;</span></div>
      <div id="heat-pill" class="phos-box">
        <span id="lbl-heat-tag">HEAT</span>
        <div class="heat-track"><div id="heat-fill"></div></div>
        <span id="lbl-heat">0%</span>
      </div>
    </div>

    <div class="visor-right">
      <button id="btn-cam" class="deck-btn" title="Toggle 1st/3rd-Person Mech Camera (C)">1P CAM</button>
      <button id="btn-touch" class="deck-btn" title="Toggle J.E.N.S. Pocket Deck Touch UI">Deck</button>
      <button id="btn-pause" class="deck-btn" title="Pause / Menu (ESC)" aria-label="Pause Menu">&#9208;</button>
      <button id="btn-drawer" class="deck-btn" title="Settings, Co-op, VR, Capture &amp; Help" aria-label="Utilities">&ctdot;</button>
    </div>
  </div>

  <div id="util-drawer" class="steel-panel">
    <button id="btn-open-menu" class="deck-btn" data-i18n="menu_main">Main Menu</button>
    <button id="btn-arena" class="deck-btn warn-btn" data-i18n="menu_arena">CoreUnit Arena</button>
    <button id="btn-open-set" class="deck-btn" data-i18n="menu_settings">Settings</button>
    <button id="btn-coop" class="deck-btn" data-i18n="menu_coop">Co-op</button>
    <button id="btn-xr" class="deck-btn" disabled>VR...</button>
    <button id="btn-xr-rec" class="deck-btn" data-i18n="xr_recenter">Recenter</button>
    <button id="btn-comms" class="deck-btn" data-i18n="menu_comms">Comms</button>
    <button id="btn-help" class="deck-btn" data-i18n="menu_controls">Controls</button>
    <button id="btn-credits" class="deck-btn" data-i18n="menu_credits">Credits</button>
    <button id="btn-shot" class="deck-btn" title="Save PNG Screenshot (F12)">Shot</button>
    <button id="btn-rec" class="deck-btn" title="Record WebM Video + Audio">Rec</button>
    <button id="btn-fs" class="deck-btn" title="Fullscreen">Full</button>
    <a class="drawer-link" href="https://github.com/stbange/Just-Enjoy-Nuking-Stuff" target="_blank" rel="noopener">J.E.N.S. GitHub &nearr;</a>
  </div>

  <div id="canvas-wrap">
    <div id="status">
      <div id="status-txt">Loading J.E.N.S. Atomic Bubble-Steel assets...</div>
      <div id="load-track"><div id="load-fill"></div></div>
    </div>
    <div id="lock-hint">Click viewport to lock mouse &middot; ESC to pause</div>
    <div id="obj-banner" class="bakelite-panel"></div>
    <div id="tac-cluster">
      <div id="radar-wrap" class="phos-box"><canvas id="radar-cv" width="84" height="84"></canvas></div>
      <div id="own-armor" class="phos-box" aria-label="Own Mech Armor"></div>
    </div>
    <div id="comms-banner" class="phos-box" aria-live="polite"></div>
    <div id="hit-arc" aria-hidden="true"></div>
    <canvas id="canvas" oncontextmenu="event.preventDefault()" tabindex="-1"></canvas>
    <div id="look-zone"></div>

    <div id="touch-hud">
      <div id="look-hint">&ltrif; SWIPE VIEW OR DRAG LOOK PAD TO TURN &rtrif;</div>

      <!-- MODE 1: On-Foot Bar / Jumpship / Dropship / EVA (Dual-Stick WALK + LOOK) -->
      <div id="deck-foot" class="deck-mode active">
        <div id="walk-pad" class="gimbal-pad steel-panel">
          <div class="walk-well">
            <span class="walk-lbl wl-n">FWD</span>
            <span class="walk-lbl wl-s">BACK</span>
            <span class="walk-lbl wl-w">L</span>
            <span class="walk-lbl wl-e">R</span>
            <div id="walk-knob" class="gimbal-knob">WALK</div>
          </div>
        </div>
        <div class="foot-right">
          <div class="foot-cluster bakelite-panel">
            <button id="btn-foot-pri" class="deck-btn idle">WALK TO MARKER</button>
            <div class="foot-sub-row">
              <button id="btn-foot-crew" class="deck-btn">PILOT: XRAY &orarr;</button>
              <button id="btn-foot-sub" class="deck-btn">NEXT WORLD</button>
            </div>
          </div>
          <div id="look-pad" class="gimbal-pad steel-panel">
            <div class="walk-well">
              <span class="walk-lbl wl-n">&utrif;</span>
              <span class="walk-lbl wl-s">&dtrif;</span>
              <span class="walk-lbl wl-w">&ltrif;</span>
              <span class="walk-lbl wl-e">&rtrif;</span>
              <div id="look-knob" class="gimbal-knob">LOOK</div>
            </div>
          </div>
        </div>
      </div>

      <!-- MODE 2: Shuttle & Dropship Flight Helm -->
      <div id="deck-flight" class="deck-mode">
        <div class="yoke-box steel-panel">
          <button class="deck-btn" data-hold="up">&utrif; THRUST</button>
          <div class="yoke-mid">
            <button class="deck-btn" data-hold="left">&ltrif; PORT</button>
            <button class="deck-btn" data-hold="right">STBD &rtrif;</button>
          </div>
          <button class="deck-btn" data-hold="down">&dtrif; RETRO</button>
        </div>
        <div class="flight-right bakelite-panel">
          <div id="flight-tel">SHLD 100%</div>
          <button id="btn-flight-fire" class="deck-btn" data-hold="fire">FIRE CANNON</button>
          <div class="flight-row">
            <button id="btn-afterburner" class="deck-btn" data-hold="jump">BOOST</button>
            <button id="btn-dock" class="deck-btn">AUTO-DOCK</button>
          </div>
        </div>
      </div>

      <!-- MODE 3: 3-Switch Mech Startup Sequence -->
      <div id="deck-startup" class="deck-mode">
        <div class="ignition-rack bakelite-panel">
          <div class="ign-hdr">
            <span>MECH PRE-FLIGHT IGNITION</span>
            <span id="ign-status">0 / 3 ONLINE</span>
          </div>
          <div class="ign-grid">
            <button class="deck-btn ign-sw next" data-ign="1"><span class="led"></span><span>1. REACTOR</span></button>
            <button class="deck-btn ign-sw" data-ign="2"><span class="led"></span><span>2. GYRO</span></button>
            <button class="deck-btn ign-sw" data-ign="3"><span class="led"></span><span>3. WEAPONS</span></button>
          </div>
        </div>
      </div>

      <!-- MODE 4: 14m Mech Combat Deck -->
      <div id="deck-combat" class="deck-mode">
        <div class="combat-left">
          <div id="throttle-rail" class="steel-panel">
            <div class="rail-lbl">THRTL</div>
            <button class="deck-btn th-btn" data-th="3">100%</button>
            <button class="deck-btn th-btn" data-th="2">66%</button>
            <button class="deck-btn th-btn" data-th="1">33%</button>
            <button class="deck-btn th-btn active" data-th="0">STOP</button>
            <button class="deck-btn th-btn" data-th="-1">REV</button>
          </div>
          <div class="rudder-col">
            <div class="rudder-top">
              <button id="btn-order" class="deck-btn steel-panel" title="Cycle Squad Order (Q)">ORD: ESC</button>
              <button id="btn-jet" class="deck-btn steel-panel" data-hold="ui_jet" title="Jump-Jets (Shift / J)">JET 100%</button>
            </div>
            <button id="btn-align" class="deck-btn steel-panel">ALIGN TORSO</button>
            <div class="rudder-pair steel-panel">
              <button id="btn-leg-l" class="deck-btn" data-hold="left" title="Double-Tap to Vector Dash Port">&ltrif; LEGS</button>
              <button id="btn-leg-r" class="deck-btn" data-hold="right" title="Double-Tap to Vector Dash Starboard">LEGS &rtrif;</button>
            </div>
          </div>
        </div>

        <div class="combat-right">
          <div class="weapons-col">
            <div class="sys-row">
              <button id="btn-cleave" class="deck-btn" title="Heavy Metal Melee Cleave (F / Right-Click)">&#9876; CLV</button>
              <button id="btn-fmode" class="deck-btn" title="Toggle Alpha / Chain Fire">ALP</button>
              <button id="btn-ov" class="deck-btn">OVR: OFF</button>
              <button id="btn-eva" class="deck-btn">EVA</button>
            </div>
            <div class="tac-row">
              <button id="btn-coolant" class="deck-btn" title="Emergency Cryo-Coolant Flush (R / K)">&#10052; COOL 2</button>
              <button id="btn-warhead" class="deck-btn" title="Toggle Mk-IV Fission vs Mk-II EMP Warhead (G / L)">&#9762; FIS</button>
            </div>
            <div class="hazard-wrap">
              <button id="btn-nuke" class="deck-btn">
                <div id="nuke-arm-lbl">ARM LID</div>
                <div>&#9762; NUKE &times;<span id="nuke-cnt">2</span></div>
              </button>
            </div>
            <button id="btn-fire" class="deck-btn">FIRE</button>
          </div>

          <div class="pd-col">
            <div id="paper-doll" class="phos-box">
              <div class="pd-hdr">
                <span id="pd-tgt">CORP-1</span>
                <button id="btn-next-tgt" type="button">NEXT</button>
              </div>
              <div class="pd-row">
                <button class="z-btn z-hd" data-zone="HD">HD</button>
              </div>
              <div class="pd-row">
                <button class="z-btn z-arm" data-zone="LA">LA</button>
                <button class="z-btn z-tor" data-zone="LT">LT</button>
                <button class="z-btn z-tor locked" data-zone="CT">CT</button>
                <button class="z-btn z-tor" data-zone="RT">RT</button>
                <button class="z-btn z-arm" data-zone="RA">RA</button>
              </div>
              <div class="pd-row">
                <button class="z-btn z-leg" data-zone="LL">LL</button>
                <button class="z-btn z-leg" data-zone="RL">RL</button>
              </div>
            </div>
            <div class="rudder-pair torso-pair steel-panel">
              <button id="btn-torso-l" class="deck-btn" data-look-hold="l">&ltrif; AIM</button>
              <button id="btn-torso-r" class="deck-btn" data-look-hold="r">AIM &rtrif;</button>
            </div>
          </div>
        </div>
      </div>
    </div>
  </div>

  <!-- MODALS (Atomic Bubble-Steel, accessible role=dialog, keyboard focusable) -->
  <div id="modal-menu" class="modal-backdrop" role="dialog" aria-modal="true" aria-labelledby="ttl-menu">
    <div class="modal-card steel-panel">
      <div class="modal-hdr">
        <span id="ttl-menu" class="modal-title" data-i18n="title">JUST ENJOY NUKING STUFF (J.E.N.S.)</span>
        <button class="deck-btn modal-close" data-close="modal-menu">&times;</button>
      </div>
      <div class="modal-sub" data-i18n="menu_tagline">CoreUnit Mercenary Command &middot; Seamless 1st-Person Mech Action</div>
      <div class="modal-actions">
        <button id="mm-continue" class="deck-btn primary" data-i18n="menu_continue">Continue Career</button>
        <button id="mm-arena" class="deck-btn warn-btn" data-i18n="menu_arena">CoreUnit Arena</button>
        <button id="mm-new" class="deck-btn" data-i18n="menu_new_career">New Career</button>
        <button id="mm-slot" class="deck-btn">Slot <span id="mm-slot-num">1</span> / 3 &orarr;</button>
        <button id="mm-coop" class="deck-btn" data-i18n="menu_coop">Co-op Lobby</button>
        <button id="mm-settings" class="deck-btn" data-i18n="menu_settings">Settings</button>
        <button id="mm-controls" class="deck-btn" data-i18n="menu_controls">Controls &amp; Help</button>
        <button id="mm-credits" class="deck-btn" data-i18n="menu_credits">Credits</button>
      </div>
      <div class="ver-foot">J.E.N.S. v0.3.0 &middot; stbange/engine 0.2.0 &middot; MIT / CC BY 4.0</div>
    </div>
  </div>

  <div id="modal-pause" class="modal-backdrop" role="dialog" aria-modal="true" aria-labelledby="ttl-pause">
    <div class="modal-card steel-panel">
      <div class="modal-hdr">
        <span id="ttl-pause" class="modal-title" data-i18n="menu_paused">PAUSED</span>
        <button class="deck-btn modal-close" data-close="modal-pause">&times;</button>
      </div>
      <div class="modal-actions">
        <button id="pm-resume" class="deck-btn primary" data-i18n="menu_resume">Resume</button>
        <button id="pm-arena" class="deck-btn warn-btn" data-i18n="menu_arena">CoreUnit Arena</button>
        <button id="pm-arena-exit" class="deck-btn danger-btn" style="display:none;">Exit Arena</button>
        <button id="pm-settings" class="deck-btn" data-i18n="menu_settings">Settings</button>
        <button id="pm-controls" class="deck-btn" data-i18n="menu_controls">Controls &amp; Help</button>
        <button id="pm-comms" class="deck-btn" data-i18n="menu_comms">Comms Log</button>
        <button id="pm-retry" class="deck-btn warn-btn" data-i18n="menu_retry">Retry Contract</button>
        <button id="pm-abort" class="deck-btn danger-btn" data-i18n="menu_abort">Abort Contract</button>
        <button id="pm-main" class="deck-btn" data-i18n="menu_main">Main Menu</button>
      </div>
      <div class="ver-foot">J.E.N.S. v0.3.0 &middot; stbange/engine 0.2.0</div>
    </div>
  </div>

  <div id="modal-arena" class="modal-backdrop" role="dialog" aria-modal="true" aria-labelledby="ttl-arena">
    <div class="modal-card steel-panel">
      <div class="modal-hdr">
        <span id="ttl-arena" class="modal-title" data-i18n="arena_title">COREUNIT COMBAT ARENA</span>
        <button class="deck-btn modal-close" data-close="modal-arena">&times;</button>
      </div>
      <div id="arena-sub" class="modal-sub">5 escalating waves balanced across 840+ Bot-vs-Bot simulations. Career save is untouched.</div>
      <div class="ar-sec">ARENA MAP</div>
      <div class="ar-grid">
        <button class="deck-btn ar-map sel" data-ar-map="1">1. Cauldron (Volcanic)</button>
        <button class="deck-btn ar-map" data-ar-map="2">2. Cryo Bowl (Glacial)</button>
        <button class="deck-btn ar-map" data-ar-map="3">3. Neon Grid (City)</button>
        <button class="deck-btn ar-map" data-ar-map="4">4. Low-G Pit (0.52G)</button>
      </div>
      <div class="ar-sec">LEAD COREUNIT MECH</div>
      <div class="ar-grid-5">
        <button class="deck-btn ar-crew sel" data-ar-crew="1">XRAY</button>
        <button class="deck-btn ar-crew" data-ar-crew="2">C6P</button>
        <button class="deck-btn ar-crew" data-ar-crew="3">DRDOOM</button>
        <button class="deck-btn ar-crew" data-ar-crew="4">BLOOD</button>
        <button class="deck-btn ar-crew" data-ar-crew="5">FOENX</button>
      </div>
      <div class="ar-sec">SQUAD FORMAT &amp; PILOT MODE</div>
      <div class="ar-grid-3">
        <button class="deck-btn ar-size" data-ar-size="1">Solo (1)</button>
        <button class="deck-btn ar-size" data-ar-size="3">Lance (3)</button>
        <button class="deck-btn ar-size sel" data-ar-size="5">Full (5)</button>
      </div>
      <div class="ar-grid">
        <button id="ar-watch" class="deck-btn">PILOT: PLAYER</button>
        <button id="ar-skill" class="deck-btn">BOT AI: HUMAN</button>
      </div>
      <div class="modal-actions">
        <button id="ar-launch" class="deck-btn primary">DEPLOY ARENA</button>
        <button id="ar-exit" class="deck-btn danger-btn" style="display:none;">Exit Arena</button>
      </div>
    </div>
  </div>

  <div id="modal-arena-end" class="modal-backdrop" role="dialog" aria-modal="true" aria-labelledby="ttl-arena-end">
    <div class="modal-card bakelite-panel">
      <div class="modal-hdr">
        <span id="ttl-arena-end" class="modal-title">ARENA COMPLETE</span>
      </div>
      <div id="arena-end-grid" class="stat-grid phos-box"></div>
      <div class="modal-actions">
        <button id="ar-end-rematch" class="deck-btn primary">Rematch</button>
        <button id="ar-end-setup" class="deck-btn warn-btn">Arena Setup</button>
        <button id="ar-end-exit" class="deck-btn danger-btn">Return to Bar</button>
      </div>
    </div>
  </div>

  <div id="modal-settings" class="modal-backdrop" role="dialog" aria-modal="true" aria-labelledby="ttl-set">
    <div class="modal-card steel-panel">
      <div class="modal-hdr">
        <span id="ttl-set" class="modal-title" data-i18n="menu_settings">SETTINGS</span>
        <button class="deck-btn modal-close" data-close="modal-settings">&times;</button>
      </div>
      <div class="tab-bar">
        <button class="deck-btn tab-btn active" data-tab="tab-gfx" data-i18n="set_tab_gfx">Graphics</button>
        <button class="deck-btn tab-btn" data-tab="tab-aud" data-i18n="set_tab_aud">Audio</button>
        <button class="deck-btn tab-btn" data-tab="tab-ctl" data-i18n="set_tab_ctl">Controls</button>
        <button class="deck-btn tab-btn" data-tab="tab-gam" data-i18n="set_tab_gam">Gameplay</button>
        <button class="deck-btn tab-btn" data-tab="tab-acc" data-i18n="set_tab_acc">Access</button>
      </div>

      <div id="tab-gfx" class="tab-pane active">
        <div class="set-row"><span data-i18n="set_resolution">Pixel Resolution</span><button id="s-res" class="deck-btn">360p</button></div>
        <div class="set-row"><span data-i18n="set_brightness">Brightness</span><button id="s-bright" class="deck-btn">100%</button></div>
        <div class="set-row"><span data-i18n="set_fullscreen">Fullscreen</span><button id="s-fs" class="deck-btn">Toggle</button></div>
      </div>

      <div id="tab-aud" class="tab-pane">
        <div class="set-row"><span data-i18n="set_master">Master Volume</span><input id="s-vol-master" type="range" min="0" max="100" value="80" /></div>
        <div class="set-row"><span data-i18n="set_music">Music / Ambience</span><input id="s-vol-music" type="range" min="0" max="100" value="45" /></div>
        <div class="set-row"><span data-i18n="set_sfx">SFX Volume</span><input id="s-vol-sfx" type="range" min="0" max="100" value="85" /></div>
        <div class="set-row"><span data-i18n="set_voice">Bitchin' Jensy Voice</span><input id="s-vol-voice" type="range" min="0" max="100" value="90" /></div>
        <div class="set-row"><span data-i18n="set_mute">Mute All Audio</span><button id="s-mute" class="deck-btn">OFF</button></div>
      </div>

      <div id="tab-ctl" class="tab-pane">
        <div class="set-row"><span data-i18n="set_sens">Look Sensitivity</span><button id="s-sens" class="deck-btn">1.00x</button></div>
        <div class="set-row"><span data-i18n="set_invert_y">Invert Y Axis</span><button id="s-inv" class="deck-btn">OFF</button></div>
        <div class="set-row"><span data-i18n="set_haptics">Touch Haptics</span><button id="s-hap" class="deck-btn">ON</button></div>
        <div class="set-row"><span data-i18n="set_hold_fire">Fire Mode Input</span><button id="s-hfire" class="deck-btn">Hold</button></div>
        <div class="set-row"><span data-i18n="set_left_hand">Left-Handed Deck</span><button id="s-lhand" class="deck-btn">OFF</button></div>
      </div>

      <div id="tab-gam" class="tab-pane">
        <div class="set-row"><span data-i18n="set_language">Language / Sprache</span><button id="s-lang" class="deck-btn">EN</button></div>
        <div class="set-row"><span data-i18n="set_difficulty">Difficulty</span><button id="s-diff" class="deck-btn">Mercenary</button></div>
        <div class="set-row"><span data-i18n="set_guided">Objective Guidance</span><button id="s-guided" class="deck-btn">ON</button></div>
        <div class="set-row"><span data-i18n="set_slot">Active Career Slot</span><button id="s-slot" class="deck-btn">Slot 1</button></div>
        <div class="set-row">
          <span data-i18n="set_upgrades">Station Refit Tracks</span>
          <div style="display:flex;gap:4px;">
            <button id="s-up-arm" class="deck-btn">Armor</button>
            <button id="s-up-gyr" class="deck-btn">Gyro</button>
            <button id="s-up-nuk" class="deck-btn">Rack</button>
          </div>
        </div>
      </div>

      <div id="tab-acc" class="tab-pane">
        <div class="set-row"><span data-i18n="set_reduced_motion">Reduced Motion</span><button id="s-rm" class="deck-btn">OFF</button></div>
        <div class="set-row"><span data-i18n="set_colorblind">Colorblind Preset</span><button id="s-cb" class="deck-btn">None</button></div>
        <div class="set-row"><span data-i18n="set_sub_size">Subtitle Size</span><button id="s-sub" class="deck-btn">Medium</button></div>
        <div class="set-row"><span data-i18n="set_assist_heat">Assist: 50% Heat</span><button id="s-aheat" class="deck-btn">OFF</button></div>
        <div class="set-row"><span data-i18n="set_assist_dmg">Assist: -40% Damage</span><button id="s-admg" class="deck-btn">OFF</button></div>
      </div>

      <div class="modal-actions">
        <button id="s-reset" class="deck-btn danger-btn" data-i18n="set_reset">Reset Defaults</button>
        <button class="deck-btn primary modal-close" data-close="modal-settings" data-i18n="btn_done">Done</button>
      </div>
    </div>
  </div>

  <div id="modal-confirm" class="modal-backdrop" role="alertdialog" aria-modal="true" aria-labelledby="ttl-conf">
    <div class="modal-card bakelite-panel">
      <div class="modal-hdr"><span id="ttl-conf" class="modal-title" data-i18n="confirm_title">CONFIRM ACTION</span></div>
      <div id="conf-msg" class="modal-sub" data-i18n="confirm_new_career">Overwrite current career slot and start fresh at 45,000 C-Bills?</div>
      <div class="modal-actions">
        <button id="conf-cancel" class="deck-btn" data-i18n="btn_cancel">Cancel</button>
        <button id="conf-ok" class="deck-btn danger-btn" data-i18n="btn_confirm">Confirm</button>
      </div>
    </div>
  </div>

  <div id="modal-failed" class="modal-backdrop" role="alertdialog" aria-modal="true" aria-labelledby="ttl-fail">
    <div class="modal-card bakelite-panel">
      <div class="modal-hdr"><span id="ttl-fail" class="modal-title" data-i18n="fail_title">CONTRACT FAILED</span></div>
      <div id="fail-body" class="modal-sub"></div>
      <div class="modal-actions">
        <button id="fail-retry" class="deck-btn primary" data-i18n="menu_retry">Retry Contract</button>
        <button id="fail-abort" class="deck-btn danger-btn" data-i18n="menu_abort">Abort (-4,000 C-B)</button>
      </div>
    </div>
  </div>

  <div id="modal-debrief" class="modal-backdrop" role="dialog" aria-modal="true" aria-labelledby="ttl-deb">
    <div class="modal-card steel-panel">
      <div class="modal-hdr">
        <span id="ttl-deb" class="modal-title" data-i18n="debrief_title">MISSION DEBRIEF</span>
        <button class="deck-btn modal-close" data-close="modal-debrief">&times;</button>
      </div>
      <div id="deb-grid" class="stat-grid phos-box"></div>
      <div id="deb-medals"></div>
      <div class="modal-actions">
        <button class="deck-btn primary modal-close" data-close="modal-debrief" data-i18n="btn_continue">Continue</button>
      </div>
    </div>
  </div>

  <div id="modal-coop" class="modal-backdrop" role="dialog" aria-modal="true" aria-labelledby="ttl-coop">
    <div class="modal-card steel-panel">
      <div class="modal-hdr">
        <span id="ttl-coop" class="modal-title" data-i18n="coop_title">COREUNIT CO-OP LOBBY</span>
        <button class="deck-btn modal-close" data-close="modal-coop">&times;</button>
      </div>
      <div class="set-row">
        <input id="coop-url" type="text" placeholder="wss://your-server.example/ws" />
        <button id="coop-join" class="deck-btn primary" data-i18n="coop_join">Join</button>
      </div>
      <div class="modal-actions">
        <button id="coop-copy" class="deck-btn" data-i18n="coop_copy_invite">Copy Invite Link</button>
        <button id="coop-ready" class="deck-btn warn-btn" data-i18n="coop_ready">Toggle Ready</button>
        <button id="coop-qcomm" class="deck-btn" data-i18n="coop_quick_comm">Quick Callout</button>
      </div>
      <div id="coop-status" class="modal-sub"></div>
    </div>
  </div>

  <div id="modal-help" class="modal-backdrop" role="dialog" aria-modal="true" aria-labelledby="ttl-help">
    <div class="modal-card steel-panel">
      <div class="modal-hdr">
        <span id="ttl-help" class="modal-title" data-i18n="menu_controls">CONTROLS &amp; FIELD MANUAL</span>
        <button class="deck-btn modal-close" data-close="modal-help">&times;</button>
      </div>
      <div class="modal-sub" style="white-space:pre-line;" data-i18n="help_body">
KEYBOARD + MOUSE: WASD Move/Throttle/Legs · Mouse Aim/Torso · LMB Fire · Space Mini-Nuke/Boost · E Interact/Startup/EVA · Tab Crew/Target · C 1P/3P Cam · ESC Pause · F12 Shot
GAMEPAD: Left Stick Move/Legs · Right Stick Look/Torso · A Interact · RT Fire · LB/RB Target
TOUCH: Swipe Viewport or LOOK Pad to turn · WALK Pad / THRTL Rail / Paper-Doll / 2-Tap NUKE
WEBXR: Enter VR from drawer · Recenter aligns cockpit seat
      </div>
      <div class="modal-actions">
        <button class="deck-btn primary modal-close" data-close="modal-help" data-i18n="btn_done">Done</button>
      </div>
    </div>
  </div>

  <div id="modal-comms" class="modal-backdrop" role="dialog" aria-modal="true" aria-labelledby="ttl-comms">
    <div class="modal-card steel-panel">
      <div class="modal-hdr">
        <span id="ttl-comms" class="modal-title" data-i18n="menu_comms">BITCHIN' JENSY COMMS LOG</span>
        <button class="deck-btn modal-close" data-close="modal-comms">&times;</button>
      </div>
      <div id="comms-history" class="comms-list phos-box"></div>
      <div class="modal-actions">
        <button class="deck-btn primary modal-close" data-close="modal-comms" data-i18n="btn_done">Done</button>
      </div>
    </div>
  </div>

  <div id="modal-credits" class="modal-backdrop" role="dialog" aria-modal="true" aria-labelledby="ttl-cred">
    <div class="modal-card steel-panel">
      <div class="modal-hdr">
        <span id="ttl-cred" class="modal-title" data-i18n="menu_credits">CREDITS &amp; LICENSES</span>
        <button class="deck-btn modal-close" data-close="modal-credits">&times;</button>
      </div>
      <div class="modal-sub" style="white-space:pre-line;">
Just Enjoy Nuking Stuff (J.E.N.S.) v0.3.0
Built for Jens &amp; CoreUnit Mercenary Command (XRAY, C6P, DRDOOM, BLOODMAKER, FOENX).
Powered by stbange/engine v0.2.0 (C11, SDL3, OpenGL/WebGL2, Lua 5.1, WebXR).
Code License: MIT (LICENSE)
Art &amp; Assets License: CC BY 4.0 (LICENSE-ART.md)
      </div>
      <div class="modal-actions">
        <button class="deck-btn primary modal-close" data-close="modal-credits" data-i18n="btn_done">Done</button>
      </div>
    </div>
  </div>

  <div id="modal-err" class="modal-backdrop" role="alertdialog" aria-modal="true" aria-labelledby="ttl-err">
    <div class="modal-card bakelite-panel">
      <div class="modal-hdr"><span id="ttl-err" class="modal-title" data-i18n="err_title">REACTOR FAULT (RECOVERY)</span></div>
      <div id="err-body" class="modal-sub"></div>
      <div class="modal-actions">
        <button id="err-retry" class="deck-btn primary" data-i18n="err_retry">Retry</button>
        <button id="err-safe" class="deck-btn warn-btn" data-i18n="err_safe">Safe Mode (No Mods)</button>
        <button id="err-diag" class="deck-btn" data-i18n="err_diag">Download Diagnostic Log</button>
      </div>
    </div>
  </div>

  <script>
    // Tap WebAudio output into a MediaStreamDestination before SDL3 initializes AudioContext
    (function() {
      if (typeof AudioNode === 'undefined' || !AudioNode.prototype.connect) return;
      const origConnect = AudioNode.prototype.connect;
      AudioNode.prototype.connect = function(dest) {
        const res = origConnect.apply(this, arguments);
        try {
          if (dest && this.context && dest === this.context.destination && this.context.createMediaStreamDestination) {
            if (!this.context._engCapDest) {
              this.context._engCapDest = this.context.createMediaStreamDestination();
              window._engAudioDest = this.context._engCapDest;
            }
            if (this !== this.context._engCapDest) origConnect.call(this, this.context._engCapDest);
          }
        } catch (_) {}
        return res;
      };
    })();

    const params   = new URLSearchParams(location.search);
    const gameSlug = (params.get('game') || '__SLUG__').replace(/[^a-zA-Z0-9_-]/g, '');
    const modSlug  = params.get('nomods') === '1' ? '' : (params.get('mod') || '').replace(/[^a-zA-Z0-9_-]/g, '');
    const statusEl = document.getElementById('status');
    const statusTxt = document.getElementById('status-txt');
    const loadFill = document.getElementById('load-fill');
    const lockHintEl = document.getElementById('lock-hint');
    const touchHud = document.getElementById('touch-hud');
    const touchBtn = document.getElementById('btn-touch');
    const drawerEl = document.getElementById('util-drawer');

    // Ring buffer of engine/runtime logs for Diagnostic Log export
    const diagLog = [];
    function pushDiag(line) {
      diagLog.push(new Date().toISOString().slice(11, 19) + ' ' + line);
      if (diagLog.length > 200) diagLog.shift();
    }

    // Dynamic unbaked i18n dictionary loader (en fallback + live de switching)
    const LOCALES = { en: {}, de: {} };
    let webPrefs = {
      lang: 'en', volMaster: 80, volMusic: 45, volSfx: 85, volVoice: 90, muted: false,
      haptics: true, holdFire: false, leftHand: false, colorblind: 'none', subSize: 'md', guided: true,
    };
    try {
      const raw = localStorage.getItem('jens_web_prefs');
      if (raw) Object.assign(webPrefs, JSON.parse(raw));
    } catch (_) {}
    function saveWebPrefs() {
      try { localStorage.setItem('jens_web_prefs', JSON.stringify(webPrefs)); } catch (_) {}
    }
    function t(key, fallback) {
      const lang = webPrefs.lang === 'de' ? 'de' : 'en';
      return (LOCALES[lang] && LOCALES[lang][key]) || (LOCALES.en && LOCALES.en[key]) || fallback || key;
    }
    function fmtNum(n) {
      return Number(n || 0).toLocaleString(webPrefs.lang === 'de' ? 'de-DE' : 'en-US');
    }
    function applyWebLocalization() {
      document.documentElement.lang = webPrefs.lang === 'de' ? 'de' : 'en';
      document.querySelectorAll('[data-i18n]').forEach((el) => {
        const k = el.getAttribute('data-i18n');
        const v = t(k, '');
        if (v) el.textContent = v;
      });
      document.getElementById('s-lang').textContent = webPrefs.lang.toUpperCase();
      document.getElementById('s-cb').textContent = webPrefs.colorblind.toUpperCase();
      document.getElementById('s-sub').textContent = webPrefs.subSize.toUpperCase();
      document.getElementById('s-hap').textContent = webPrefs.haptics ? 'ON' : 'OFF';
      document.getElementById('s-hfire').textContent = webPrefs.holdFire ? 'Toggle' : 'Hold';
      document.getElementById('s-lhand').textContent = webPrefs.leftHand ? 'ON' : 'OFF';
      document.getElementById('s-guided').textContent = webPrefs.guided ? 'ON' : 'OFF';
      document.body.classList.remove('cb-deutan', 'cb-protan', 'cb-tritan', 'sub-sm', 'sub-md', 'sub-lg');
      if (webPrefs.colorblind !== 'none') document.body.classList.add('cb-' + webPrefs.colorblind);
      document.body.classList.add('sub-' + webPrefs.subSize);
      document.body.classList.toggle('left-handed', !!webPrefs.leftHand);
      if (window._jensState) {
        document.getElementById('hud-cbills').textContent = fmtNum(window._jensState.cbills) + ' C-B';
        const ob = document.getElementById('obj-banner');
        if (window._jensState.objKey) ob.textContent = t(window._jensState.objKey, window._jensState.objKey);
      }
    }
    async function loadLocaleFiles() {
      for (const lg of ['en', 'de']) {
        try {
          const r = await fetch('games/' + gameSlug + '/locales/' + lg + '.json');
          if (r.ok) LOCALES[lg] = await r.json();
        } catch (_) {}
      }
      applyWebLocalization();
    }

    // ElevenLabs Heavy Metal SFX, Cyber-Breakbeat Soundtrack, Voice-Ducking + Haptics Engine
    const JensAudio = (() => {
      const isHeadless = !!(navigator.webdriver || /HeadlessChrome/i.test(navigator.userAgent || ''));
      const AUDIO_BASE = 'games/__SLUG__/assets/audio/';
      const BGM_FILES = {
        bar: 'bgm_bar_clubbed.mp3',
        transit: 'bgm_transit_industrial.mp3',
        combat: 'bgm_combat_heavy.mp3',
        horror: 'bgm_horror_drone.mp3',
      };
      const SFX_FILES = {
        step: 'sfx_step.mp3',
        cannon: 'sfx_cannon.mp3',
        laser: 'sfx_laser.mp3',
        cleave: 'sfx_cleave.mp3',
        hit: 'sfx_hit.mp3',
        limb: 'sfx_limb.mp3',
        nuke_launch: 'sfx_nuke_launch.mp3',
        nuke: 'sfx_nuke_blast.mp3',
        boom: 'sfx_boom.mp3',
        startup: 'sfx_startup.mp3',
        alarm: 'sfx_alarm.mp3',
        chime: 'sfx_chime.mp3',
        radio: 'sfx_radio.mp3',
      };
      const JUKE_ORDER = ['combat', 'bar', 'transit'];
      let ctx = null, master = null, comp = null, bass = null, filt = null, musicG = null, sfxG = null, voiceG = null;
      let duckTimer = null, ducked = false, muffled = false, unlocked = false;
      let desiredBgm = 'bar', activeBgmKey = '', activeBgmSrc = null, activeBgmGain = null, jukeIdx = 0;
      const sfxBufs = {}, bgmBufs = {}, bgmLoads = {}, lastSfxAt = {};

      function decodeUrl(rel) {
        return fetch(AUDIO_BASE + rel).then((r) => {
          if (!r.ok) throw new Error('HTTP ' + r.status);
          return r.arrayBuffer();
        }).then((ab) => ctx.decodeAudioData(ab));
      }
      function loadBgm(key) {
        if (bgmBufs[key]) return Promise.resolve(bgmBufs[key]);
        if (!bgmLoads[key]) {
          bgmLoads[key] = decodeUrl(BGM_FILES[key]).then((b) => { bgmBufs[key] = b; return b; }).catch(() => null);
        }
        return bgmLoads[key];
      }
      function ensure() {
        if (isHeadless || !unlocked) return false;
        if (ctx) { if (ctx.state === 'suspended') ctx.resume().catch(() => {}); return true; }
        const AC = window.AudioContext || window.webkitAudioContext;
        if (!AC) return false;
        try {
          ctx = new AC();
          master = ctx.createGain();
          comp = ctx.createDynamicsCompressor();
          comp.threshold.value = -10; comp.knee.value = 12; comp.ratio.value = 6;
          comp.attack.value = 0.003; comp.release.value = 0.18;
          bass = ctx.createBiquadFilter();
          bass.type = 'lowshelf'; bass.frequency.value = 85; bass.gain.value = 4.5;
          filt = ctx.createBiquadFilter();
          filt.type = 'lowpass'; filt.frequency.value = muffled ? 3400 : 18000;
          musicG = ctx.createGain(); sfxG = ctx.createGain(); voiceG = ctx.createGain();
          musicG.connect(bass); sfxG.connect(bass); bass.connect(filt); filt.connect(comp);
          voiceG.connect(comp); comp.connect(master); master.connect(ctx.destination);
          syncGains();
          for (const [k, fn] of Object.entries(SFX_FILES)) {
            decodeUrl(fn).then((b) => { sfxBufs[k] = b; }).catch(() => {});
          }
          playBgm(desiredBgm);
          setTimeout(() => { for (const k of Object.keys(BGM_FILES)) loadBgm(k); }, 1200);
          return true;
        } catch (_) { return false; }
      }
      function syncGains() {
        if (!ctx) return;
        const m = webPrefs.muted ? 0 : (webPrefs.volMaster / 100);
        const musMul = ducked ? 0.20 : 0.58;
        master.gain.setTargetAtTime(m, ctx.currentTime, 0.03);
        musicG.gain.setTargetAtTime((webPrefs.volMusic / 100) * musMul, ctx.currentTime, 0.06);
        sfxG.gain.setTargetAtTime((webPrefs.volSfx / 100) * 1.05, ctx.currentTime, 0.03);
        voiceG.gain.setTargetAtTime(webPrefs.volVoice / 100, ctx.currentTime, 0.03);
      }
      function setMuffled(flag) {
        muffled = !!flag;
        if (ctx && filt) filt.frequency.setTargetAtTime(muffled ? 3400 : 18000, ctx.currentTime, 0.15);
      }
      function duck(ms = 2200) {
        ducked = true;
        syncGains();
        clearTimeout(duckTimer);
        duckTimer = setTimeout(() => { ducked = false; syncGains(); }, ms);
      }
      function playBgm(key) {
        if (!BGM_FILES[key]) return;
        desiredBgm = key;
        if (!ensure() || activeBgmKey === key) return;
        loadBgm(key).then((buf) => {
          if (!buf || !ctx || desiredBgm !== key || activeBgmKey === key) return;
          const now = ctx.currentTime;
          if (activeBgmSrc && activeBgmGain) {
            const oldSrc = activeBgmSrc, oldG = activeBgmGain;
            oldG.gain.setTargetAtTime(0.0001, now, 0.14);
            setTimeout(() => { try { oldSrc.stop(); oldSrc.disconnect(); oldG.disconnect(); } catch (_) {} }, 650);
          }
          const src = ctx.createBufferSource(), g = ctx.createGain();
          src.buffer = buf; src.loop = true;
          g.gain.setValueAtTime(0.0001, now);
          g.gain.setTargetAtTime(1.0, now, 0.18);
          src.connect(g); g.connect(musicG); src.start(now);
          activeBgmKey = key; activeBgmSrc = src; activeBgmGain = g;
        });
      }
      function tone(freq, dur, type = 'sawtooth', vol = 0.16, bus = 'sfx') {
        if (webPrefs.muted || !ensure()) return;
        const o = ctx.createOscillator(), g = ctx.createGain();
        o.type = type; o.frequency.setValueAtTime(freq, ctx.currentTime);
        o.frequency.exponentialRampToValueAtTime(Math.max(28, freq * 0.45), ctx.currentTime + dur);
        g.gain.setValueAtTime(vol, ctx.currentTime);
        g.gain.exponentialRampToValueAtTime(0.001, ctx.currentTime + dur);
        o.connect(g); g.connect(bus === 'voice' ? voiceG : sfxG);
        o.start(); o.stop(ctx.currentTime + dur + 0.02);
      }
      function playSfx(key, vol = 0.9, pitchSpread = 0.08, fbFreq = 180, fbDur = 0.15, bus = 'sfx') {
        if (webPrefs.muted || !ensure()) return;
        const nowMs = performance.now();
        if (nowMs - (lastSfxAt[key] || 0) < 35) return;
        lastSfxAt[key] = nowMs;
        const buf = sfxBufs[key];
        if (!buf) { tone(fbFreq, fbDur, 'sawtooth', Math.min(0.28, vol * 0.25), bus); return; }
        const src = ctx.createBufferSource(), g = ctx.createGain();
        src.buffer = buf;
        src.playbackRate.value = 1.0 + (Math.random() - 0.5) * pitchSpread;
        g.gain.value = vol;
        src.connect(g); g.connect(bus === 'voice' ? voiceG : sfxG);
        src.start();
      }
      function vib(pat) {
        if (!isHeadless && webPrefs.haptics && !document.body.classList.contains('reduced-motion') && navigator.vibrate) {
          try { navigator.vibrate(pat); } catch (_) {}
        }
      }
      function onEvent(ev, arg) {
        if (ev.startsWith('stage_')) {
          setMuffled(ev === 'stage_mech_cockpit');
          if (ev === 'stage_station') playBgm('bar');
          else if (ev === 'stage_mech_cockpit' || ev === 'stage_planet_eva') playBgm(arg === 'horror_moon' ? 'horror' : 'combat');
          else playBgm('transit');
          return;
        }
        if (isHeadless) return;
        if (ev === 'step' || ev === 'footstep') { playSfx('step', 0.88, 0.12, 65, 0.12); vib(14); }
        else if (ev === 'cannon') { playSfx('cannon', 0.96, 0.10, 150, 0.16); vib(26); }
        else if (ev === 'laser') { playSfx('laser', 0.86, 0.10, 520, 0.14); vib(20); }
        else if (ev === 'cleave') { playSfx('cleave', 1.0, 0.10, 210, 0.22); vib([30, 15, 35]); }
        else if (ev === 'hit') { playSfx('hit', 0.90, 0.12, 260, 0.14); vib(28); }
        else if (ev === 'limb') { playSfx('limb', 1.05, 0.06, 310, 0.24); duck(1800); vib([45, 20, 45]); }
        else if (ev === 'nuke_launch') { playSfx('nuke_launch', 1.0, 0.04, 140, 0.35); vib([35, 20, 50]); }
        else if (ev === 'nuke') { playSfx('nuke', 1.30, 0.03, 70, 0.85); duck(3200); vib([90, 30, 140, 35, 110]); }
        else if (ev === 'boom') { playSfx('boom', 1.05, 0.10, 95, 0.42); vib([60, 25, 80]); }
        else if (ev === 'startup') { playSfx('startup', 0.92, 0.04, 520, 0.18); vib(22); }
        else if (ev === 'alarm' || ev === 'heat' || ev === 'fail') { playSfx('alarm', 0.92, 0.03, 680, 0.22); duck(2000); vib([40, 25, 40]); }
        else if (ev === 'jukebox' || ev.startsWith('juke_')) {
          const req = parseInt(arg || ev.slice(5), 10);
          jukeIdx = (req >= 1 && req <= JUKE_ORDER.length) ? (req - 1) : ((jukeIdx + 1) % JUKE_ORDER.length);
          playBgm(JUKE_ORDER[jukeIdx]);
          playSfx('chime', 0.85, 0.04, 640, 0.12);
          vib(18);
        }
        else if (ev === 'chime' || ev === 'payout' || ev === 'ui') { playSfx('chime', 0.82, 0.06, 640, 0.11); vib(15); }
        else if (ev === 'voice' || ev === 'radio_crew') {
          duck(2400); playSfx('radio', 0.65, 0.04, 880, 0.06, 'voice');
          if (unlocked && !webPrefs.muted && webPrefs.volVoice > 0 && window.speechSynthesis && arg) {
            try {
              window.speechSynthesis.cancel();
              const u = new SpeechSynthesisUtterance(arg);
              u.rate = 1.08; u.volume = (webPrefs.volMaster / 100) * (webPrefs.volVoice / 100);
              u.lang = webPrefs.lang === 'de' ? 'de-DE' : 'en-US';
              window.speechSynthesis.speak(u);
            } catch (_) {}
          }
        }
      }
      const unlockAudio = () => {
        if (unlocked) return;
        unlocked = true;
        if (!isHeadless) setTimeout(() => ensure(), 0);
      };
      window.addEventListener('pointerdown', unlockAudio, { passive: true });
      window.addEventListener('keydown', unlockAudio, { passive: true });
      return { syncGains, setMuffled, onEvent, vib, BGM_FILES, SFX_FILES };
    })();

    let injectFn = null;
    let touchEnabled = (navigator.maxTouchPoints > 0) || /Mobi|Android|iPhone|iPad/i.test(navigator.userAgent) || params.get('touch') === '1';
    let currentStage = 'station';
    let nukeArmed = false;
    let nukeTimer = null;
    let fireLatched = false;
    let commsHistory = [];
    let lastDebriefKey = '';
    const lookHintEl = document.getElementById('look-hint');

    // 6-bit Web->Lua command queue over p3_up/down/left/right/act + ui_cmd_hi (1..63)
    const cmdQueue = [];
    let cmdBusy = false;
    function sendWebCmd(n) {
      if (!injectFn || n < 1 || n > 63) return;
      cmdQueue.push(n);
      if (!cmdBusy) pumpWebCmd();
    }
    function pumpWebCmd() {
      if (!injectFn || cmdQueue.length === 0) { cmdBusy = false; return; }
      cmdBusy = true;
      const n = cmdQueue.shift();
      injectFn('p3_up',     (n & 1)  ? 1 : 0);
      injectFn('p3_down',   (n & 2)  ? 1 : 0);
      injectFn('p3_left',   (n & 4)  ? 1 : 0);
      injectFn('p3_right',  (n & 8)  ? 1 : 0);
      injectFn('p3_act',    (n & 16) ? 1 : 0);
      injectFn('ui_cmd_hi', (n & 32) ? 1 : 0);
      setTimeout(() => requestAnimationFrame(() => {
        injectFn('p3_up', 0); injectFn('p3_down', 0); injectFn('p3_left', 0); injectFn('p3_right', 0); injectFn('p3_act', 0); injectFn('ui_cmd_hi', 0);
        setTimeout(() => requestAnimationFrame(() => pumpWebCmd()), 50);
      }), 75);
    }
    window._jensSendCmd = sendWebCmd;

    // Modal manager (accessible open/close + focus management)
    function openModal(id) {
      drawerEl.classList.remove('open');
      document.querySelectorAll('.modal-backdrop').forEach((m) => m.classList.remove('open'));
      const el = document.getElementById(id);
      if (el) {
        el.classList.add('open');
        const btn = el.querySelector('button, input');
        if (btn) btn.focus();
      }
      if (document.pointerLockElement) { try { document.exitPointerLock(); } catch (_) {} }
    }
    function closeAllModals() {
      document.querySelectorAll('.modal-backdrop').forEach((m) => m.classList.remove('open'));
      if (window._jensState && window._jensState.uiMode === 'paused') sendWebCmd(1);
    }
    document.querySelectorAll('.modal-close').forEach((b) => {
      b.onclick = () => {
        const id = b.getAttribute('data-close');
        document.getElementById(id)?.classList.remove('open');
        if (id === 'modal-pause' && window._jensState?.uiMode === 'paused') sendWebCmd(1);
      };
    });

    // Error Recovery helper
    function showRecoveryError(msg) {
      pushDiag('ERR: ' + msg);
      document.getElementById('err-body').textContent = String(msg || 'Unknown WebGL2 / WASM error');
      openModal('modal-err');
    }
    document.getElementById('err-retry').onclick = () => location.reload();
    document.getElementById('err-safe').onclick = () => {
      const u = new URL(location.href); u.searchParams.set('nomods', '1'); u.searchParams.delete('mod');
      location.href = u.toString();
    };
    document.getElementById('err-diag').onclick = () => {
      const txt = 'J.E.N.S. v0.3.0 Diagnostic Log\\nURL: ' + location.href + '\\nUA: ' + navigator.userAgent + '\\n\\n' + diagLog.join('\\n');
      downloadBlob(new Blob([txt], { type: 'text/plain' }), 'jens_diagnostic_' + mediaStamp() + '.txt');
    };
    window.addEventListener('error', (e) => pushDiag('JSERR: ' + (e.message || e)));
    window.addEventListener('unhandledrejection', (e) => pushDiag('PROMISE: ' + (e.reason?.message || e.reason)));
    document.getElementById('canvas').addEventListener('webglcontextlost', (e) => {
      e.preventDefault();
      showRecoveryError('WebGL2 graphics context was lost. Click Retry to restore the cockpit.');
    });

    // Unified WASM-safe look state combining Viewport Drag + LOOK Thumbstick + Mech AIM Buttons
    const lookSrc = {
      drag: { l: false, r: false, u: false, d: false, fast: false },
      pad:  { l: false, r: false, u: false, d: false, fast: false },
      btn:  { l: false, r: false, u: false, d: false, fast: false },
    };
    let dragDecayTimer = null;
    function flushLookActions() {
      if (!injectFn) return;
      const l = lookSrc.drag.l || lookSrc.pad.l || lookSrc.btn.l;
      const r = lookSrc.drag.r || lookSrc.pad.r || lookSrc.btn.r;
      const u = lookSrc.drag.u || lookSrc.pad.u || lookSrc.btn.u;
      const d = lookSrc.drag.d || lookSrc.pad.d || lookSrc.btn.d;
      const fast = lookSrc.drag.fast || lookSrc.pad.fast || lookSrc.btn.fast;
      injectFn('ui_look_l', l ? 1 : 0);
      injectFn('ui_look_r', r ? 1 : 0);
      injectFn('ui_look_u', u ? 1 : 0);
      injectFn('ui_look_d', d ? 1 : 0);
      injectFn('ui_look_fast', fast ? 1 : 0);
      if ((l || r || u || d) && lookHintEl) lookHintEl.classList.add('hidden');
    }
    let dragSeq = 0;
    function clearDragLook() {
      dragSeq++;
      lookSrc.drag.l = lookSrc.drag.r = lookSrc.drag.u = lookSrc.drag.d = lookSrc.drag.fast = false;
      if (dragDecayTimer) { clearTimeout(dragDecayTimer); dragDecayTimer = null; }
      flushLookActions();
    }
    function feedDragLook(dx, dy) {
      if (Math.abs(dx) < 0.5 && Math.abs(dy) < 0.5) return;
      const seq = ++dragSeq;
      lookSrc.drag.l = dx < -1.0;
      lookSrc.drag.r = dx > 1.0;
      lookSrc.drag.u = dy < -1.4;
      lookSrc.drag.d = dy > 1.4;
      lookSrc.drag.fast = (Math.abs(dx) > 7.0 || Math.abs(dy) > 7.0);
      flushLookActions();
      if (dragDecayTimer) { clearTimeout(dragDecayTimer); dragDecayTimer = null; }
      requestAnimationFrame(() => {
        if (dragSeq !== seq) return;
        dragDecayTimer = setTimeout(() => { if (dragSeq === seq) clearDragLook(); }, 110);
      });
    }

    function setTouchMode(on) {
      touchEnabled = !!on;
      touchHud.classList.toggle('visible', touchEnabled);
      touchBtn.classList.toggle('active', touchEnabled);
      document.body.classList.toggle('touch-on', touchEnabled);
      if (injectFn) injectFn('ui_deck_active', touchEnabled ? 1 : 0);
      if (touchEnabled) {
        if (window.Module && window.Module._eng_web_set_mouse_lock_state) {
          window.Module._eng_web_set_mouse_lock_state(1);
        }
        lockHintEl.style.display = 'none';
      }
    }
    setTouchMode(touchEnabled);

    touchBtn.onclick = () => setTouchMode(!touchEnabled);
    document.getElementById('btn-pause').onclick = () => {
      if (document.getElementById('modal-pause').classList.contains('open')) {
        closeAllModals();
      } else {
        if (window._jensState?.uiMode === 'playing') sendWebCmd(1);
        openModal('modal-pause');
      }
    };
    document.getElementById('btn-drawer').onclick = (e) => {
      e.stopPropagation();
      drawerEl.classList.toggle('open');
    };
    document.addEventListener('pointerdown', (e) => {
      if (drawerEl.classList.contains('open') && !drawerEl.contains(e.target) && e.target.id !== 'btn-drawer') {
        drawerEl.classList.remove('open');
      }
    });

    // Auto-pause single-player on browser tab switch / blur
    document.addEventListener('visibilitychange', () => {
      if (document.hidden && !params.get('server') && window._jensState?.uiMode === 'playing') {
        sendWebCmd(29);
      }
    });

    function setAct(act, down) { if (injectFn) injectFn(act, down ? 1 : 0); }
    const pulseSeq = {};
    function pulseAction(act) {
      if (!injectFn) return;
      const seq = (pulseSeq[act] || 0) + 1;
      pulseSeq[act] = seq;
      injectFn(act, 1);
      requestAnimationFrame(() => requestAnimationFrame(() => {
        if (pulseSeq[act] === seq) injectFn(act, 0);
      }));
    }

    // Draw 360-degree Phosphor Tactical Radar (260m scale + rim clamping + Boss 'X' & Salvage 'S')
    function drawRadar(csv) {
      const cv = document.getElementById('radar-cv');
      if (!cv) return;
      const g = cv.getContext('2d');
      const w = cv.width, h = cv.height, cx = w / 2, cy = h / 2, r = w * 0.45;
      g.clearRect(0, 0, w, h);
      const cs = getComputedStyle(document.body);
      const colPhos = cs.getPropertyValue('--phos').trim() || '#38f2b8';
      const colAmb  = cs.getPropertyValue('--amber').trim() || '#ffb020';
      const colDan  = cs.getPropertyValue('--danger').trim() || '#ff4d42';
      g.strokeStyle = 'rgba(56,242,184,0.28)'; g.lineWidth = 1;
      for (const frac of [0.35, 0.7, 1.0]) { g.beginPath(); g.arc(cx, cy, r * frac, 0, Math.PI * 2); g.stroke(); }
      g.beginPath(); g.moveTo(cx, cy); g.lineTo(cx - r * 0.45, cy - r * 0.88);
      g.moveTo(cx, cy); g.lineTo(cx + r * 0.45, cy - r * 0.88); g.stroke();
      // Player triangle at center
      g.fillStyle = '#fff'; g.beginPath(); g.moveTo(cx, cy - 4); g.lineTo(cx - 3, cy + 3); g.lineTo(cx + 3, cy + 3); g.closePath(); g.fill();
      if (!csv) return;
      for (const item of csv.split(';')) {
        const [kind, coords] = item.split(':');
        if (!coords) continue;
        const [bx, bz] = coords.split(',').map(Number);
        if (Number.isNaN(bx) || Number.isNaN(bz)) continue;
        const px = cx + bx * r, py = cy + bz * r;
        if (kind === 'X') {
          g.fillStyle = colAmb; g.strokeStyle = colDan; g.lineWidth = 1.4;
          g.beginPath(); g.moveTo(px, py - 4.4); g.lineTo(px + 4.4, py); g.lineTo(px, py + 4.4); g.lineTo(px - 4.4, py); g.closePath();
          g.fill(); g.stroke();
        } else if (kind === 'P' || kind === 'T') {
          g.fillStyle = '#58f6ff';
          g.fillRect(px - 2.6, py - 2.6, 5.2, 5.2);
        } else if (kind === 'C') {
          g.fillStyle = colAmb;
          g.beginPath(); g.moveTo(px, py - 3.4); g.lineTo(px + 3.4, py); g.lineTo(px, py + 3.4); g.lineTo(px - 3.4, py); g.closePath(); g.fill();
        } else {
          g.fillStyle = kind === 'E' ? colDan : (kind === 'A' ? colPhos : (kind === 'D' ? '#8fd3ff' : (kind === 'S' ? '#58f6ff' : colAmb)));
          g.beginPath(); g.arc(px, py, kind === 'D' ? 3.5 : 2.8, 0, Math.PI * 2); g.fill();
        }
      }
    }

    function renderOwnArmor(csv) {
      const box = document.getElementById('own-armor');
      if (!box || !csv) return;
      box.innerHTML = '';
      for (const pair of csv.split(',')) {
        const [zk, zv] = pair.split(':');
        if (!zk) continue;
        const sp = document.createElement('span');
        sp.className = 'oa-tag';
        if (zv === 'XX') { sp.classList.add('dead'); sp.textContent = zk + ':XX'; }
        else {
          const pct = parseInt(zv || '100', 10);
          if (pct < 25) sp.classList.add('crit');
          else if (pct < 65) sp.classList.add('warn');
          sp.textContent = zk + ':' + pct + '%';
        }
        box.appendChild(sp);
      }
    }

    // Parse live deduplicated @JENS_UI|, @JENS_UI2|, @JENS_UI3|, @JENS_RADAR|, @JENS_SFX| & @JENS_MSG| telemetry
    window._jensState = null;
    function syncPaperDollHeader() {
      const st = window._jensState || {};
      const pd = document.getElementById('paper-doll');
      const lbl = document.getElementById('pd-tgt');
      if (!pd || !lbl) return;
      pd.classList.toggle('jammed', !!st.ecmJammed);
      if (st.ecmJammed) {
        lbl.textContent = 'ECM JAM!';
      } else if (st.tgtCall && st.tgtCall !== 'NONE') {
        lbl.textContent = st.tgtCall + ((st.livePylons > 0) ? (' \u26e8' + st.livePylons) : '');
      } else {
        lbl.textContent = 'NO LOCK';
      }
    }

    function applyJensTelemetry(raw) {
      const f = raw.split('|');
      if (f.length < 20) return;
      const [
        stage, callsign, cbills, planet, phase,
        thrPct, legYaw, torsoYaw, heatStr, ovStr, shStr, waterStr,
        nukesStr, startupStr, extCamStr,
        tgtCall, tgtZone, tgtZonesCsv, actPri, actSub,
        yawStr, pitchStr, posCsv
      ] = f;
      const [pxStr, pzStr] = String(posCsv || '0,0').split(',');
      const prev = window._jensState || {};
      window._jensState = Object.assign(prev, {
        stage, callsign, cbills: parseInt(cbills || '0', 10), planet, phase,
        thrPct: parseInt(thrPct || '0', 10),
        legYaw: parseInt(legYaw || '0', 10),
        torsoYaw: parseInt(torsoYaw || '0', 10),
        heat: parseInt(heatStr || '0', 10),
        override: ovStr === '1', shutdown: shStr === '1', water: waterStr === '1',
        nukes: parseInt(nukesStr || '0', 10),
        startup: parseInt(startupStr || '0', 10),
        extCam: extCamStr === '1',
        tgtCall, tgtZone, actPri, actSub,
        yaw: parseInt(yawStr || '0', 10),
        pitch: parseInt(pitchStr || '0', 10),
        px: parseFloat(pxStr || '0'),
        pz: parseFloat(pzStr || '0'),
        nukeArmed,
      });

      currentStage = stage;
      document.getElementById('hud-pilot').textContent = callsign;
      document.getElementById('hud-cbills').textContent = fmtNum(cbills || 0) + ' C-B';

      const jx = parseFloat(pxStr || '0'), jz = parseFloat(pzStr || '0');
      const jsZone = (jz >= 24) ? 'shuttle_bay' : (jz <= -74) ? 'engine_room' : (jz <= -28) ? 'dropship_bay'
        : (jz <= 2) ? (jx < -15.2 ? (jz <= -16 ? 'cantina' : 'quarters') : 'mech_bay')
        : (jx < -11) ? (jz >= 10.8 ? 'observation' : 'quarters') : (jx > 11 ? 'leisure_pool' : 'bridge');
      const locMap = {
        station: t('phase_station', 'RUSTY REACTOR BAR'),
        shuttle_walk: t('phase_shuttle', 'SHUTTLE CABIN'),
        shuttle_fly: 'ORBITAL TRANSIT',
        jumpship: t('phase_jumpship', 'COREUNIT JUMPSHIP') + ' \u2014 ' + t('zone_js_' + jsZone, jsZone.toUpperCase()),
        dropship_walk: t('phase_dropship', 'UNION DROPSHIP'),
        dropship_fly: 'COMBAT HELL-DROP',
        mech_cockpit: planet,
        planet_eva: 'EVA: ' + planet
      };
      document.getElementById('hud-loc').textContent = locMap[stage] || planet;

      const inMech = (stage === 'mech_cockpit');
      const startup = parseInt(startupStr || '0', 10);
      document.getElementById('visor-mech').classList.toggle('active', inMech);
      document.getElementById('tac-cluster').classList.toggle('active', (inMech && startup >= 3) || stage === 'planet_eva');
      if (!inMech) document.getElementById('hit-arc')?.classList.remove('show');
      document.getElementById('btn-cam').textContent = (extCamStr === '1') ? '3P CAM' : '1P CAM';
      JensAudio.setMuffled(inMech && extCamStr !== '1');

      const ty = parseInt(torsoYaw || '0', 10);
      document.getElementById('lbl-torso').textContent = (ty >= 0 ? '+' : '') + ty + '\u00b0';
      document.getElementById('lbl-leg').textContent = parseInt(legYaw || '0', 10) + '\u00b0';

      const heat = Math.max(0, Math.min(120, parseInt(heatStr || '0', 10)));
      const hFill = document.getElementById('heat-fill');
      hFill.style.width = Math.min(100, heat) + '%';
      hFill.style.background = (shStr === '1' || heat >= 85) ? 'var(--danger)' : (waterStr === '1' ? 'var(--phos)' : 'var(--amber)');
      document.getElementById('lbl-heat').textContent = heat + '%';
      document.getElementById('lbl-heat-tag').textContent = (waterStr === '1') ? 'COOL' : (shStr === '1' ? 'SHUT' : 'HEAT');

      let modeId = 'deck-foot';
      if (stage === 'shuttle_fly' || stage === 'dropship_fly') modeId = 'deck-flight';
      else if (inMech && startup < 3) modeId = 'deck-startup';
      else if (inMech) modeId = 'deck-combat';
      document.querySelectorAll('.deck-mode').forEach((el) => el.classList.toggle('active', el.id === modeId));

      const priBtn = document.getElementById('btn-foot-pri');
      priBtn.textContent = actPri || (phase === 'NONE' ? 'WALK TO CONTACT' : 'WALK TO MARKER');
      priBtn.classList.toggle('idle', !actPri);
      const crewBtn = document.getElementById('btn-foot-crew');
      crewBtn.style.display = (stage === 'station') ? 'block' : 'none';
      crewBtn.textContent = 'PILOT: ' + callsign + ' \u21bb';
      const subBtn = document.getElementById('btn-foot-sub');
      const footSub = (modeId === 'deck-foot') ? actSub : '';
      subBtn.style.display = footSub ? 'block' : 'none';
      if (footSub) subBtn.textContent = footSub;

      if (modeId === 'deck-flight') {
        if (actPri) document.getElementById('btn-dock').textContent = actPri;
        document.getElementById('btn-flight-fire').style.display = 'block';
        const fTel = document.getElementById('flight-tel');
        fTel.style.display = actSub ? 'block' : 'none';
        if (actSub) fTel.textContent = actSub;
      }

      if (modeId === 'deck-startup') {
        document.getElementById('ign-status').textContent = startup + ' / 3 ONLINE';
        document.querySelectorAll('.ign-sw').forEach((sw) => {
          const idx = parseInt(sw.getAttribute('data-ign'), 10);
          sw.classList.toggle('on', idx <= startup);
          sw.classList.toggle('next', idx === startup + 1);
        });
      }

      const thrMap = { '100': '3', '66': '2', '33': '1', '0': '0', '-33': '-1' };
      const curStep = thrMap[thrPct] || '0';
      document.querySelectorAll('.th-btn').forEach((b) => b.classList.toggle('active', b.getAttribute('data-th') === curStep));

      const ordBtn = document.getElementById('btn-order');
      if (ordBtn && actSub && actSub.startsWith('ORD:')) {
        const oTag = actSub.slice(4);
        ordBtn.textContent = 'ORD: ' + oTag.slice(0, 3);
        ordBtn.classList.toggle('warn-btn', oTag === 'FOCUS');
        ordBtn.classList.toggle('primary', oTag === 'HOLD');
      }

      const ovBtn = document.getElementById('btn-ov');
      ovBtn.textContent = (ovStr === '1') ? 'OVR: ON!' : 'OVR: OFF';
      ovBtn.classList.toggle('latched', ovStr === '1');
      document.getElementById('btn-cleave').style.display = (callsign !== 'C6P') ? 'inline-block' : 'none';
      document.getElementById('btn-eva').textContent = (actPri === 'PARK IN DROPSHIP') ? 'PARK' : 'EVA';
      document.getElementById('nuke-cnt').textContent = nukesStr || '0';
      if (!nukeArmed) {
        document.getElementById('nuke-arm-lbl').textContent = (parseInt(nukesStr || '0', 10) > 0) ? 'ARM LID' : 'EMPTY';
      }

      syncPaperDollHeader();
      const zMap = {};
      if (tgtZonesCsv) {
        tgtZonesCsv.split(',').forEach((pair) => {
          const [zk, zv] = pair.split(':');
          if (zk) zMap[zk] = zv;
        });
      }
      document.querySelectorAll('#paper-doll .z-btn').forEach((zb) => {
        const zn = zb.getAttribute('data-zone');
        zb.classList.remove('warn', 'crit', 'dead', 'locked');
        if (zn === tgtZone && !(window._jensState && window._jensState.ecmJammed)) zb.classList.add('locked');
        const v = zMap[zn];
        if (v === 'XX') zb.classList.add('dead');
        else if (v !== undefined) {
          const pct = parseInt(v, 10);
          if (pct < 25) zb.classList.add('crit');
          else if (pct < 65) zb.classList.add('warn');
        }
      });
    }

    function applyJensTelemetry2(raw) {
      const f = raw.split('|');
      if (f.length < 6) return;
      const [ownZonesCsv, objKey, uiMode, fireMode, savingFlag, settingsCsv, debCsv, failReason, activeDev, commendCsv] = f;
      window._jensState = Object.assign(window._jensState || {}, {
        ownZonesCsv, objKey, uiMode, fireMode, saving: savingFlag === '1', failReason, activeDev, commendCsv: commendCsv || '',
      });
      renderOwnArmor(ownZonesCsv);
      const ob = document.getElementById('obj-banner');
      ob.textContent = t(objKey, objKey);
      ob.classList.toggle('show', !!webPrefs.guided && !!objKey);

      document.getElementById('save-badge').classList.toggle('show', savingFlag === '1');
      const fmBtn = document.getElementById('btn-fmode');
      fmBtn.textContent = (fireMode === 'chain') ? 'CHN' : 'ALP';
      fmBtn.classList.toggle('chain', fireMode === 'chain');

      if (settingsCsv) {
        const [lg, diff, ph, br, rm, inv, ts, ah, ad, mu, slot] = settingsCsv.split(',');
        if (lg && lg !== webPrefs.lang) { webPrefs.lang = lg; saveWebPrefs(); applyWebLocalization(); }
        document.getElementById('s-res').textContent = (ph || '360') + 'p';
        document.getElementById('s-bright').textContent = Math.round(parseFloat(br || '1') * 100) + '%';
        document.getElementById('s-diff').textContent = (diff || 'mercenary').toUpperCase();
        document.getElementById('s-rm').textContent = rm === '1' ? 'ON' : 'OFF';
        document.body.classList.toggle('reduced-motion', rm === '1');
        document.getElementById('s-inv').textContent = inv === '1' ? 'ON' : 'OFF';
        document.getElementById('s-sens').textContent = Number(ts || '1').toFixed(2) + 'x';
        document.getElementById('s-aheat').textContent = ah === '1' ? 'ON' : 'OFF';
        document.getElementById('s-admg').textContent = ad === '1' ? 'ON' : 'OFF';
        document.getElementById('s-mute').textContent = mu === '1' ? 'ON' : 'OFF';
        if (webPrefs.muted !== (mu === '1')) { webPrefs.muted = (mu === '1'); JensAudio.syncGains(); }
        document.getElementById('s-slot').textContent = 'Slot ' + (slot || '1');
        document.getElementById('mm-slot-num').textContent = slot || '1';
      }

      if (uiMode === 'failed') {
        const failMap = { vip: 'quips_fail_vip', convoy: 'quips_fail_convoy', defense: 'quips_fail_defense' };
        document.getElementById('fail-body').textContent = t(failMap[failReason] || 'quips_fail_mech');
        if (!document.getElementById('modal-failed').classList.contains('open')) openModal('modal-failed');
      } else if (document.getElementById('modal-failed').classList.contains('open')) {
        document.getElementById('modal-failed').classList.remove('open');
      }

      if (uiMode === 'arena_win' || uiMode === 'arena_fail') {
        const ar = (window._jensState && window._jensState.arena) || {};
        const won = (uiMode === 'arena_win');
        document.getElementById('ttl-arena-end').textContent = won
          ? t('arena_win_title', 'ARENA CHAMPION — ALL 5 WAVES CLEARED!')
          : t('arena_fail_title', 'ARENA ELIMINATED');
        const eg = document.getElementById('arena-end-grid');
        eg.innerHTML =
          `<span>Wave Reached</span><b>${ar.wave || 1} / ${ar.maxWaves || 5}</b>` +
          `<span>Arena Score</span><b style="color:var(--amber)">${fmtNum(ar.score || 0)}</b>` +
          `<span>Prize Purse</span><b style="color:var(--phos)">+${fmtNum(ar.prize || 0)} C-B</b>`;
        if (!document.getElementById('modal-arena-end').classList.contains('open')) openModal('modal-arena-end');
      } else if (document.getElementById('modal-arena-end').classList.contains('open')) {
        document.getElementById('modal-arena-end').classList.remove('open');
      }

      if (debCsv && debCsv !== lastDebriefKey) {
        lastDebriefKey = debCsv;
        const [gross, fine, net, kills, limbs, nukes, sysClr] = debCsv.split(',');
        const g = document.getElementById('deb-grid');
        g.innerHTML =
          `<span>${t('deb_gross', 'Gross Payout')}</span><b>${fmtNum(gross)} C-B</b>` +
          `<span>${t('deb_fine', 'Crater Fine')}</span><b style="color:var(--danger)">-${fmtNum(fine)} C-B</b>` +
          `<span>${t('deb_net', 'Net Payout')}</span><b style="color:var(--phos)">+${fmtNum(net)} C-B</b>` +
          `<span>${t('deb_stats', 'Kills / Limbs / Nukes')}</span><b>${kills} / ${limbs} / ${nukes}</b>` +
          (sysClr === '1' ? `<span style="color:var(--amber)">${t('deb_sys_clear', 'SYSTEM CLEARED!')}</span><b>&#9733;</b>` : '');
        const med = document.getElementById('deb-medals');
        med.innerHTML = (commendCsv || '').split(',').filter(Boolean).map((id) => `<span class="badge-chip">&#9733; ${id}</span>`).join('');
        openModal('modal-debrief');
      }
    }

    function syncArenaUi() {
      const ar = (window._jensState && window._jensState.arena) || {};
      const pill = document.getElementById('arena-pill');
      if (pill) {
        pill.classList.toggle('show', !!ar.active);
        if (ar.active) {
          const tag = ar.botWatch ? 'BOT ' : '';
          pill.textContent = `${tag}W${ar.wave}/${ar.maxWaves} \u00b7 ${ar.foes} FOES`;
        }
      }
      document.querySelectorAll('.ar-map').forEach((b) => b.classList.toggle('sel', parseInt(b.getAttribute('data-ar-map'), 10) === (ar.mapIdx || 1)));
      document.querySelectorAll('.ar-crew').forEach((b) => b.classList.toggle('sel', parseInt(b.getAttribute('data-ar-crew'), 10) === (ar.crewIdx || 1)));
      document.querySelectorAll('.ar-size').forEach((b) => b.classList.toggle('sel', parseInt(b.getAttribute('data-ar-size'), 10) === (ar.squadSize || 5)));
      const wBtn = document.getElementById('ar-watch');
      if (wBtn) {
        wBtn.textContent = ar.botWatch ? 'PILOT: BOT WATCH' : 'PILOT: PLAYER';
        wBtn.classList.toggle('sel', !!ar.botWatch);
      }
      const sBtn = document.getElementById('ar-skill');
      if (sBtn) sBtn.textContent = 'BOT AI: ' + String(ar.botSkill || 'human').toUpperCase();
      const exBtn = document.getElementById('ar-exit');
      if (exBtn) exBtn.style.display = ar.active ? 'inline-block' : 'none';
      const pmEx = document.getElementById('pm-arena-exit');
      if (pmEx) pmEx.style.display = ar.active ? 'inline-block' : 'none';
    }

    function applyJensTelemetry3(raw) {
      const f = raw.split('|');
      if (f.length < 6) return;
      const [jetStr, coolStr, nukeType, hitAngStr, ecmStr, pylStr, windStr, arenaCsv] = f;
      const jetFuel = parseInt(jetStr || '100', 10);
      const coolant = parseInt(coolStr || '0', 10);
      const ecmJammed = (ecmStr === '1');
      const livePylons = parseInt(pylStr || '0', 10);
      const windX = parseFloat(windStr || '0');
      let arena = (window._jensState && window._jensState.arena) || { active: false, mapIdx: 1, wave: 0, maxWaves: 5, foes: 0, squadSize: 5, botWatch: false, botSkill: 'human', score: 0, prize: 0, crewIdx: 1 };
      if (arenaCsv) {
        const a = arenaCsv.split(',');
        if (a.length >= 10) {
          arena = {
            active: a[0] === '1',
            mapIdx: parseInt(a[1] || '1', 10),
            wave: parseInt(a[2] || '0', 10),
            maxWaves: parseInt(a[3] || '5', 10),
            foes: parseInt(a[4] || '0', 10),
            squadSize: parseInt(a[5] || '5', 10),
            botWatch: a[6] === '1',
            botSkill: a[7] || 'human',
            score: parseInt(a[8] || '0', 10),
            prize: parseInt(a[9] || '0', 10),
            crewIdx: parseInt(a[10] || '1', 10),
          };
        }
      }
      window._jensState = Object.assign(window._jensState || {}, {
        jetFuel, coolant, nukeType: nukeType || 'fission', hitAng: hitAngStr, ecmJammed, livePylons, windX, arena,
      });
      const jetBtn = document.getElementById('btn-jet');
      if (jetBtn) jetBtn.textContent = 'JET ' + jetFuel + '%';
      const coolBtn = document.getElementById('btn-coolant');
      if (coolBtn) {
        coolBtn.textContent = '\u2744 COOL ' + coolant;
        coolBtn.classList.toggle('empty', coolant <= 0);
      }
      const whBtn = document.getElementById('btn-warhead');
      if (whBtn) {
        const isEmp = (nukeType === 'emp');
        whBtn.textContent = isEmp ? '\u26a1 EMP' : '\u2622 FIS';
        whBtn.classList.toggle('emp', isEmp);
      }
      const arc = document.getElementById('hit-arc');
      if (arc) {
        const showArc = (currentStage === 'mech_cockpit') && hitAngStr !== '' && hitAngStr !== undefined;
        arc.classList.toggle('show', showArc);
        if (showArc) arc.style.transform = `translate(-50%, -50%) rotate(${parseInt(hitAngStr, 10) || 0}deg)`;
      }
      syncPaperDollHeader();
      syncArenaUi();
    }

    function applyJensMsg(raw) {
      const banner = document.getElementById('comms-banner');
      const msg = String(raw || '').replace(/\\[[^\\]]+\\]\\s*/g, '').replace(/\\s*\\/\\s*$/, '').trim();
      banner.textContent = msg;
      banner.classList.toggle('show', msg.length > 0);
      if (msg && commsHistory[0] !== msg) {
        commsHistory.unshift(msg);
        if (commsHistory.length > 40) commsHistory.pop();
        const box = document.getElementById('comms-history');
        if (box) box.innerHTML = commsHistory.map((m) => `<div>&rsaquo; ${m.replace(/</g, '&lt;')}</div>`).join('');
      }
    }
    window._jensApplyTelemetry = applyJensTelemetry;

    function handleEngineLog(tStr, isErr) {
      const s = String(tStr || '');
      let idx = s.indexOf('@JENS_UI|');
      if (idx >= 0) { applyJensTelemetry(s.slice(idx + 9)); return; }
      idx = s.indexOf('@JENS_UI2|');
      if (idx >= 0) { applyJensTelemetry2(s.slice(idx + 10)); return; }
      idx = s.indexOf('@JENS_UI3|');
      if (idx >= 0) { applyJensTelemetry3(s.slice(idx + 10)); return; }
      idx = s.indexOf('@JENS_RADAR|');
      if (idx >= 0) { drawRadar(s.slice(idx + 12)); return; }
      idx = s.indexOf('@JENS_SFX|');
      if (idx >= 0) {
        const parts = s.slice(idx + 10).split('|');
        JensAudio.onEvent(parts[0] || '', parts[1] || '');
        return;
      }
      idx = s.indexOf('@JENS_MSG|');
      if (idx >= 0) { applyJensMsg(s.slice(idx + 10)); return; }
      pushDiag((isErr ? '[W] ' : '[I] ') + s);
      if (isErr) console.warn('[Engine]', s);
      else console.log('[Engine]', s);
    }

    function downloadBlob(blob, filename) {
      if (!blob) return;
      const url = URL.createObjectURL(blob);
      const a = document.createElement('a');
      a.href = url; a.download = filename;
      document.body.appendChild(a); a.click(); a.remove();
      setTimeout(() => URL.revokeObjectURL(url), 4000);
    }
    function mediaStamp() { return new Date().toISOString().replace(/[:.]/g, '-').slice(0, 19); }

    // Drawer & Modal button bindings
    document.getElementById('btn-open-menu').onclick = () => openModal('modal-menu');
    document.getElementById('btn-arena').onclick = () => { syncArenaUi(); openModal('modal-arena'); };
    document.getElementById('btn-open-set').onclick = () => openModal('modal-settings');
    document.getElementById('btn-comms').onclick = () => openModal('modal-comms');
    document.getElementById('btn-credits').onclick = () => openModal('modal-credits');
    document.getElementById('btn-help').onclick = () => openModal('modal-help');
    document.getElementById('btn-coop').onclick = () => {
      document.getElementById('coop-url').value = params.get('server') || 'wss://';
      openModal('modal-coop');
    };
    document.getElementById('btn-xr-rec').onclick = () => { drawerEl.classList.remove('open'); sendWebCmd(31); };
    document.getElementById('btn-fs').onclick = () => { drawerEl.classList.remove('open'); document.documentElement.requestFullscreen?.(); };
    document.getElementById('btn-cam').onclick = () => pulseAction(currentStage === 'mech_cockpit' ? 'ui_cam' : 'toggle_cam');

    // Main Menu & Pause Menu actions
    document.getElementById('mm-continue').onclick = () => closeAllModals();
    document.getElementById('mm-arena').onclick = () => { syncArenaUi(); openModal('modal-arena'); };
    document.getElementById('mm-new').onclick = () => openModal('modal-confirm');
    document.getElementById('conf-cancel').onclick = () => openModal('modal-menu');
    document.getElementById('conf-ok').onclick = () => { sendWebCmd(4); closeAllModals(); };
    document.getElementById('mm-slot').onclick = () => sendWebCmd(14);
    document.getElementById('mm-coop').onclick = () => openModal('modal-coop');
    document.getElementById('mm-settings').onclick = () => openModal('modal-settings');
    document.getElementById('mm-controls').onclick = () => openModal('modal-help');
    document.getElementById('mm-credits').onclick = () => openModal('modal-credits');

    document.getElementById('pm-resume').onclick = () => closeAllModals();
    document.getElementById('pm-arena').onclick = () => { syncArenaUi(); openModal('modal-arena'); };
    document.getElementById('pm-arena-exit').onclick = () => { sendWebCmd(37); closeAllModals(); };
    document.getElementById('pm-settings').onclick = () => openModal('modal-settings');
    document.getElementById('pm-controls').onclick = () => openModal('modal-help');
    document.getElementById('pm-comms').onclick = () => openModal('modal-comms');
    document.getElementById('pm-retry').onclick = () => { sendWebCmd(2); closeAllModals(); };
    document.getElementById('pm-abort').onclick = () => { sendWebCmd(3); closeAllModals(); };
    document.getElementById('pm-main').onclick = () => openModal('modal-menu');

    // CoreUnit Arena Setup & Result Modal actions (6-bit commands 32..50)
    document.querySelectorAll('.ar-map').forEach((b) => {
      b.onclick = () => sendWebCmd(37 + parseInt(b.getAttribute('data-ar-map'), 10));
    });
    document.querySelectorAll('.ar-crew').forEach((b) => {
      b.onclick = () => sendWebCmd(41 + parseInt(b.getAttribute('data-ar-crew'), 10));
    });
    document.querySelectorAll('.ar-size').forEach((b) => {
      b.onclick = () => {
        const sz = parseInt(b.getAttribute('data-ar-size'), 10);
        sendWebCmd(sz === 1 ? 47 : (sz === 3 ? 48 : 49));
      };
    });
    document.getElementById('ar-watch').onclick = () => sendWebCmd(36);
    document.getElementById('ar-skill').onclick = () => sendWebCmd(50);
    document.getElementById('ar-launch').onclick = () => {
      document.querySelectorAll('.modal-backdrop').forEach((m) => m.classList.remove('open'));
      sendWebCmd(32);
    };
    document.getElementById('ar-exit').onclick = () => {
      document.querySelectorAll('.modal-backdrop').forEach((m) => m.classList.remove('open'));
      sendWebCmd(37);
    };
    document.getElementById('ar-end-rematch').onclick = () => {
      document.querySelectorAll('.modal-backdrop').forEach((m) => m.classList.remove('open'));
      sendWebCmd(32);
    };
    document.getElementById('ar-end-setup').onclick = () => { syncArenaUi(); openModal('modal-arena'); };
    document.getElementById('ar-end-exit').onclick = () => {
      document.querySelectorAll('.modal-backdrop').forEach((m) => m.classList.remove('open'));
      sendWebCmd(37);
    };

    document.getElementById('fail-retry').onclick = () => { sendWebCmd(2); closeAllModals(); };
    document.getElementById('fail-abort').onclick = () => { sendWebCmd(3); closeAllModals(); };

    // Co-op Lobby actions
    document.getElementById('coop-join').onclick = () => {
      const url = document.getElementById('coop-url').value.trim();
      if (/^wss?:\\/\\//i.test(url)) {
        const next = new URL(location.href); next.searchParams.set('server', url);
        location.href = next.toString();
      } else {
        document.getElementById('coop-status').textContent = 'Enter a valid ws:// or wss:// server URL.';
      }
    };
    document.getElementById('coop-copy').onclick = async () => {
      const url = document.getElementById('coop-url').value.trim();
      const share = new URL(location.href);
      if (/^wss?:\\/\\//i.test(url)) share.searchParams.set('server', url);
      try { await navigator.clipboard.writeText(share.toString()); } catch (_) {}
      document.getElementById('coop-status').textContent = 'Invite link ready: ' + share.toString();
    };
    document.getElementById('coop-ready').onclick = () => sendWebCmd(25);
    document.getElementById('coop-qcomm').onclick = () => sendWebCmd(30);

    // Settings Tabs & Controls
    document.querySelectorAll('.tab-btn').forEach((tb) => {
      tb.onclick = () => {
        document.querySelectorAll('.tab-btn').forEach((b) => b.classList.toggle('active', b === tb));
        const tgt = tb.getAttribute('data-tab');
        document.querySelectorAll('.tab-pane').forEach((p) => p.classList.toggle('active', p.id === tgt));
      };
    });
    document.getElementById('s-res').onclick = () => sendWebCmd(11);
    document.getElementById('s-bright').onclick = () => sendWebCmd(12);
    document.getElementById('s-fs').onclick = () => document.documentElement.requestFullscreen?.();
    for (const [id, key] of [['s-vol-master', 'volMaster'], ['s-vol-music', 'volMusic'], ['s-vol-sfx', 'volSfx'], ['s-vol-voice', 'volVoice']]) {
      const el = document.getElementById(id);
      el.value = webPrefs[key];
      el.oninput = () => { webPrefs[key] = parseInt(el.value, 10); saveWebPrefs(); JensAudio.syncGains(); };
    }
    document.getElementById('s-mute').onclick = () => { webPrefs.muted = !webPrefs.muted; saveWebPrefs(); JensAudio.syncGains(); sendWebCmd(21); };
    document.getElementById('s-sens').onclick = () => sendWebCmd(13);
    document.getElementById('s-inv').onclick = () => sendWebCmd(10);
    document.getElementById('s-hap').onclick = () => { webPrefs.haptics = !webPrefs.haptics; saveWebPrefs(); applyWebLocalization(); };
    document.getElementById('s-hfire').onclick = () => { webPrefs.holdFire = !webPrefs.holdFire; saveWebPrefs(); applyWebLocalization(); };
    document.getElementById('s-lhand').onclick = () => { webPrefs.leftHand = !webPrefs.leftHand; saveWebPrefs(); applyWebLocalization(); };
    document.getElementById('s-lang').onclick = () => {
      webPrefs.lang = webPrefs.lang === 'en' ? 'de' : 'en';
      saveWebPrefs(); applyWebLocalization(); sendWebCmd(7);
    };
    document.getElementById('s-diff').onclick = () => sendWebCmd(8);
    document.getElementById('s-guided').onclick = () => { webPrefs.guided = !webPrefs.guided; saveWebPrefs(); applyWebLocalization(); sendWebCmd(26); };
    document.getElementById('s-slot').onclick = () => sendWebCmd(14);
    document.getElementById('s-up-arm').onclick = () => sendWebCmd(22);
    document.getElementById('s-up-gyr').onclick = () => sendWebCmd(23);
    document.getElementById('s-up-nuk').onclick = () => sendWebCmd(24);
    document.getElementById('s-rm').onclick = () => sendWebCmd(9);
    document.getElementById('s-cb').onclick = () => {
      const ord = ['none', 'deutan', 'protan', 'tritan'];
      webPrefs.colorblind = ord[(ord.indexOf(webPrefs.colorblind) + 1) % ord.length];
      saveWebPrefs(); applyWebLocalization();
    };
    document.getElementById('s-sub').onclick = () => {
      const ord = ['sm', 'md', 'lg'];
      webPrefs.subSize = ord[(ord.indexOf(webPrefs.subSize) + 1) % ord.length];
      saveWebPrefs(); applyWebLocalization();
    };
    document.getElementById('s-aheat').onclick = () => sendWebCmd(19);
    document.getElementById('s-admg').onclick = () => sendWebCmd(20);
    document.getElementById('s-reset').onclick = () => {
      Object.assign(webPrefs, { lang: 'en', volMaster: 80, volMusic: 45, volSfx: 85, volVoice: 90, muted: false, haptics: true, holdFire: false, leftHand: false, colorblind: 'none', subSize: 'md', guided: true });
      saveWebPrefs(); applyWebLocalization(); JensAudio.syncGains(); sendWebCmd(15);
    };

    const shotBtn = document.getElementById('btn-shot');
    window._engOnWebScreenshot = () => {
      Module.canvas.toBlob((blob) => {
        downloadBlob(blob, gameSlug + '_' + mediaStamp() + '.png');
        shotBtn.textContent = 'Saved';
        setTimeout(() => { shotBtn.textContent = 'Shot'; }, 900);
      }, 'image/png');
    };
    shotBtn.onclick = () => {
      if (Module._eng_web_request_screenshot) Module._eng_web_request_screenshot();
      else window._engOnWebScreenshot();
      drawerEl.classList.remove('open');
      Module.canvas.focus();
    };

    const recBtn = document.getElementById('btn-rec');
    let mediaRec = null, recChunks = [];
    recBtn.onclick = () => {
      if (mediaRec && mediaRec.state === 'recording') { mediaRec.stop(); Module.canvas.focus(); return; }
      if (typeof MediaRecorder === 'undefined' || !Module.canvas.captureStream) { recBtn.textContent = 'No Rec'; return; }
      try {
        const stream = Module.canvas.captureStream(60);
        if (window._engAudioDest && window._engAudioDest.stream) {
          for (const tr of window._engAudioDest.stream.getAudioTracks()) stream.addTrack(tr);
        }
        const mimes = ['video/webm;codecs=vp9,opus', 'video/webm;codecs=vp8,opus', 'video/webm;codecs=vp9', 'video/webm'];
        const mime = mimes.find((m) => MediaRecorder.isTypeSupported(m)) || '';
        recChunks = [];
        mediaRec = mime ? new MediaRecorder(stream, { mimeType: mime, videoBitsPerSecond: 6000000 }) : new MediaRecorder(stream);
        mediaRec.ondataavailable = (e) => { if (e.data && e.data.size > 0) recChunks.push(e.data); };
        mediaRec.onstop = () => {
          downloadBlob(new Blob(recChunks, { type: mime || 'video/webm' }), gameSlug + '_' + mediaStamp() + '.webm');
          recChunks = []; mediaRec = null;
          recBtn.textContent = 'Rec'; recBtn.classList.remove('rec-active');
        };
        mediaRec.start(250);
        recBtn.textContent = 'Stop';
        recBtn.classList.add('rec-active');
      } catch (e) { console.warn('[Capture]', e); }
      Module.canvas.focus();
    };

    window.addEventListener('keydown', (e) => {
      if (e.key === 'Tab') e.preventDefault();
      if (e.key === 'F12') { e.preventDefault(); shotBtn.click(); }
      if (e.key === 'Escape') {
        const anyOpen = document.querySelector('.modal-backdrop.open');
        if (anyOpen) closeAllModals();
        else openModal('modal-pause');
      }
      if ((e.key === 'F1' || e.key === '`' || e.key === '~') && document.pointerLockElement) {
        document.exitPointerLock?.();
      }
    });

    function refreshLockHint() {
      if (touchEnabled || document.querySelector('.modal-backdrop.open')) {
        Module._eng_web_set_mouse_lock_state?.(touchEnabled ? 1 : 0);
        lockHintEl.style.display = 'none';
        return;
      }
      const wants = !!Module._eng_web_wants_mouse_lock?.();
      const locked = (document.pointerLockElement === Module.canvas);
      if (locked && !wants) { try { document.exitPointerLock?.(); } catch (_) {} }
      Module._eng_web_set_mouse_lock_state?.(locked ? 1 : 0);
      lockHintEl.style.display = (wants && !locked) ? 'block' : 'none';
    }
    document.addEventListener('pointerlockchange', refreshLockHint);
    document.getElementById('canvas').addEventListener('click', () => {
      if (document.querySelector('.modal-backdrop.open')) return;
      Module.canvas.focus();
      if (!touchEnabled && Module._eng_web_wants_mouse_lock?.() && document.pointerLockElement !== Module.canvas) {
        try { Promise.resolve(Module.canvas.requestPointerLock?.()).catch(() => {}); } catch (_) {}
      }
    });

    function bindPocketDeck() {
      injectFn = Module.cwrap('eng_web_inject_action', null, ['string', 'number']);
      if (touchEnabled) setTouchMode(true);

      // 1. Clean Touch-Look Drag Zone (100% WASM-safe across iOS Safari, Android Chrome & Desktop!)
      const lookZone = document.getElementById('look-zone');
      let lookPid = null, lx = 0, ly = 0;
      lookZone.addEventListener('pointerdown', (e) => {
        e.preventDefault();
        lookPid = e.pointerId; lx = e.clientX; ly = e.clientY;
        try { lookZone.setPointerCapture(lookPid); } catch (_) {}
      });
      lookZone.addEventListener('pointermove', (e) => {
        if (e.pointerId !== lookPid) return;
        e.preventDefault();
        feedDragLook(e.clientX - lx, e.clientY - ly);
        lx = e.clientX; ly = e.clientY;
      });
      const endLook = (e) => { if (e.pointerId === lookPid) { lookPid = null; clearDragLook(); } };
      lookZone.addEventListener('pointerup', endLook);
      lookZone.addEventListener('pointercancel', endLook);

      // 2. Riveted Analog Walk + Strafe Gimbal (Left Thumb)
      const walkPad = document.getElementById('walk-pad');
      const walkKnob = document.getElementById('walk-knob');
      let walkPid = null, wcx = 0, wcy = 0;
      const updateWalk = (cx, cy) => {
        const dx = cx - wcx, dy = cy - wcy;
        const dist = Math.hypot(dx, dy), maxR = 28;
        const kx = dist > maxR ? (dx / dist) * maxR : dx;
        const ky = dist > maxR ? (dy / dist) * maxR : dy;
        walkKnob.style.transform = `translate(${kx.toFixed(1)}px, ${ky.toFixed(1)}px)`;
        setAct('up', dy < -10); setAct('down', dy > 10);
        setAct('left', dx < -10); setAct('right', dx > 10);
      };
      const stopWalk = (e) => {
        if (walkPid === null || (e && e.pointerId !== walkPid)) return;
        walkPid = null;
        walkKnob.style.transform = 'translate(0px, 0px)';
        setAct('up', false); setAct('down', false); setAct('left', false); setAct('right', false);
      };
      walkPad.addEventListener('pointerdown', (e) => {
        e.preventDefault();
        const r = walkPad.getBoundingClientRect();
        wcx = r.left + r.width * 0.5; wcy = r.top + r.height * 0.5;
        walkPid = e.pointerId;
        try { walkPad.setPointerCapture(walkPid); } catch (_) {}
        updateWalk(e.clientX, e.clientY);
      });
      walkPad.addEventListener('pointermove', (e) => { if (e.pointerId === walkPid) { e.preventDefault(); updateWalk(e.clientX, e.clientY); } });
      walkPad.addEventListener('pointerup', stopWalk);
      walkPad.addEventListener('pointercancel', stopWalk);

      // 2b. Riveted Analog LOOK / TURN Thumbstick (Right Thumb in Mode 1 On-Foot!)
      const lookPad = document.getElementById('look-pad');
      const lookKnob = document.getElementById('look-knob');
      let lpadPid = null, lpcx = 0, lpcy = 0;
      const updateLookPad = (cx, cy) => {
        const dx = cx - lpcx, dy = cy - lpcy;
        const dist = Math.hypot(dx, dy), maxR = 28;
        const kx = dist > maxR ? (dx / dist) * maxR : dx;
        const ky = dist > maxR ? (dy / dist) * maxR : dy;
        lookKnob.style.transform = `translate(${kx.toFixed(1)}px, ${ky.toFixed(1)}px)`;
        lookSrc.pad.l = dx < -9; lookSrc.pad.r = dx > 9;
        lookSrc.pad.u = dy < -11; lookSrc.pad.d = dy > 11;
        lookSrc.pad.fast = dist > 23;
        flushLookActions();
      };
      const stopLookPad = (e) => {
        if (lpadPid === null || (e && e.pointerId !== lpadPid)) return;
        lpadPid = null;
        lookKnob.style.transform = 'translate(0px, 0px)';
        lookSrc.pad.l = lookSrc.pad.r = lookSrc.pad.u = lookSrc.pad.d = lookSrc.pad.fast = false;
        flushLookActions();
      };
      lookPad.addEventListener('pointerdown', (e) => {
        e.preventDefault();
        const r = lookPad.getBoundingClientRect();
        lpcx = r.left + r.width * 0.5; lpcy = r.top + r.height * 0.5;
        lpadPid = e.pointerId;
        try { lookPad.setPointerCapture(lpadPid); } catch (_) {}
        updateLookPad(e.clientX, e.clientY);
      });
      lookPad.addEventListener('pointermove', (e) => { if (e.pointerId === lpadPid) { e.preventDefault(); updateLookPad(e.clientX, e.clientY); } });
      lookPad.addEventListener('pointerup', stopLookPad);
      lookPad.addEventListener('pointercancel', stopLookPad);

      // 3. Momentary Hold Controls
      document.querySelectorAll('[data-hold]').forEach((btn) => {
        const act = btn.getAttribute('data-hold');
        const dn = (e) => { e.preventDefault(); btn.classList.add('held'); setAct(act, true); };
        const up = (e) => { e.preventDefault(); btn.classList.remove('held'); setAct(act, false); };
        btn.addEventListener('pointerdown', dn); btn.addEventListener('pointerup', up);
        btn.addEventListener('pointercancel', up); btn.addEventListener('pointerleave', up);
      });
      document.querySelectorAll('[data-look-hold]').forEach((btn) => {
        const dir = btn.getAttribute('data-look-hold');
        const dn = (e) => { e.preventDefault(); btn.classList.add('held'); lookSrc.btn[dir] = true; flushLookActions(); };
        const up = (e) => { e.preventDefault(); btn.classList.remove('held'); lookSrc.btn[dir] = false; flushLookActions(); };
        btn.addEventListener('pointerdown', dn); btn.addEventListener('pointerup', up);
        btn.addEventListener('pointercancel', up); btn.addEventListener('pointerleave', up);
      });

      // 4. Context Buttons, Flight Dock & 3-Switch Startup Rack
      const tap = (el, fn) => el.addEventListener('pointerdown', (e) => { e.preventDefault(); fn(); });
      tap(document.getElementById('btn-foot-pri'), () => pulseAction('interact'));
      tap(document.getElementById('btn-foot-crew'), () => pulseAction('switch_crew'));
      tap(document.getElementById('btn-foot-sub'), () => pulseAction('jump'));
      tap(document.getElementById('btn-dock'), () => pulseAction('interact'));
      document.querySelectorAll('.ign-sw').forEach((sw) => tap(sw, () => pulseAction('interact')));

      // 5. 5-Notch Detented Steel Throttle Rail
      const rail = document.getElementById('throttle-rail');
      let railPid = null, lastThAct = '';
      const applyRailPoint = (clientY) => {
        for (const b of rail.querySelectorAll('.th-btn')) {
          const r = b.getBoundingClientRect();
          if (clientY >= r.top && clientY <= r.bottom) {
            const step = b.getAttribute('data-th');
            const act = 'ui_th_' + (step === '-1' ? 'm1' : step);
            if (act !== lastThAct) { lastThAct = act; pulseAction(act); }
            break;
          }
        }
      };
      rail.addEventListener('pointerdown', (e) => {
        e.preventDefault(); railPid = e.pointerId; lastThAct = '';
        try { rail.setPointerCapture(railPid); } catch (_) {}
        applyRailPoint(e.clientY);
      });
      rail.addEventListener('pointermove', (e) => { if (e.pointerId === railPid) { e.preventDefault(); applyRailPoint(e.clientY); } });
      const endRail = (e) => { if (e.pointerId === railPid) { railPid = null; lastThAct = ''; } };
      rail.addEventListener('pointerup', endRail); rail.addEventListener('pointercancel', endRail);

      // 6. Mech Squad Order, Align, Coolant, Warhead, Melee Cleave, Alpha/Chain Toggle, Override, EVA, Fire & 2-Tap Nuke
      tap(document.getElementById('btn-order'), () => pulseAction('ui_order'));
      tap(document.getElementById('btn-align'), () => pulseAction('ui_align'));
      tap(document.getElementById('btn-coolant'), () => pulseAction('ui_coolant'));
      tap(document.getElementById('btn-warhead'), () => pulseAction('ui_warhead'));
      tap(document.getElementById('btn-cleave'), () => sendWebCmd(28));
      tap(document.getElementById('btn-fmode'), () => sendWebCmd(6));
      tap(document.getElementById('btn-ov'), () => pulseAction('ui_override'));
      tap(document.getElementById('btn-eva'), () => pulseAction('ui_eva'));
      let lastLegTapL = 0, lastLegTapR = 0;
      document.getElementById('btn-leg-l').addEventListener('pointerdown', () => {
        const now = performance.now();
        if (now - lastLegTapL <= 280) pulseAction('ui_dash_l');
        lastLegTapL = now;
      });
      document.getElementById('btn-leg-r').addEventListener('pointerdown', () => {
        const now = performance.now();
        if (now - lastLegTapR <= 280) pulseAction('ui_dash_r');
        lastLegTapR = now;
      });
      window.addEventListener('keydown', (e) => {
        const inPlay = (currentStage === 'mech_cockpit' && window._jensState?.uiMode === 'playing');
        if (!inPlay) return;
        if (e.code === 'ShiftLeft' || e.code === 'ShiftRight') setAct('ui_jet', true);
        if (e.repeat) return;
        if (e.code === 'KeyF') sendWebCmd(28);
        else if (e.code === 'KeyQ') pulseAction('ui_order');
        else if (e.code === 'KeyR') pulseAction('ui_coolant');
        else if (e.code === 'KeyG') pulseAction('ui_warhead');
      });
      window.addEventListener('keyup', (e) => {
        if (e.code === 'ShiftLeft' || e.code === 'ShiftRight') setAct('ui_jet', false);
      });
      document.getElementById('canvas').addEventListener('mousedown', (e) => {
        if (e.button === 2 && currentStage === 'mech_cockpit' && window._jensState?.uiMode === 'playing') sendWebCmd(28);
      });

      const nukeBtn = document.getElementById('btn-nuke');
      const disarmNuke = () => {
        nukeArmed = false;
        if (window._jensState) window._jensState.nukeArmed = false;
        nukeBtn.classList.remove('armed');
        document.getElementById('nuke-arm-lbl').textContent = 'ARM LID';
        if (nukeTimer) { clearTimeout(nukeTimer); nukeTimer = null; }
      };
      tap(nukeBtn, () => {
        if (!nukeArmed) {
          nukeArmed = true;
          if (window._jensState) window._jensState.nukeArmed = true;
          nukeBtn.classList.add('armed');
          document.getElementById('nuke-arm-lbl').textContent = 'TAP TO NUKE!';
          if (nukeTimer) clearTimeout(nukeTimer);
          nukeTimer = setTimeout(disarmNuke, 4000);
        } else {
          disarmNuke();
          pulseAction('jump');
        }
      });

      const fireBtn = document.getElementById('btn-fire');
      let firePid = null, fx = 0, fy = 0;
      fireBtn.addEventListener('pointerdown', (e) => {
        e.preventDefault();
        if (webPrefs.holdFire) {
          fireLatched = !fireLatched;
          fireBtn.classList.toggle('held', fireLatched);
          setAct('fire', fireLatched);
          return;
        }
        firePid = e.pointerId; fx = e.clientX; fy = e.clientY;
        fireBtn.classList.add('held');
        try { fireBtn.setPointerCapture(firePid); } catch (_) {}
        setAct('fire', true);
      });
      fireBtn.addEventListener('pointermove', (e) => {
        if (e.pointerId !== firePid) return;
        e.preventDefault();
        feedDragLook(e.clientX - fx, e.clientY - fy);
        fx = e.clientX; fy = e.clientY;
      });
      const stopFire = (e) => {
        if (e.pointerId !== firePid) return;
        firePid = null;
        fireBtn.classList.remove('held');
        setAct('fire', false);
        clearDragLook();
      };
      fireBtn.addEventListener('pointerup', stopFire);
      fireBtn.addEventListener('pointercancel', stopFire);

      tap(document.getElementById('btn-next-tgt'), () => pulseAction('ui_next_tgt'));
      document.querySelectorAll('#paper-doll .z-btn').forEach((zb) => {
        const zn = zb.getAttribute('data-zone');
        tap(zb, () => pulseAction('ui_z_' + zn));
      });
    }

    function ensureDir(FS, filePath) {
      const parts = filePath.split('/').slice(0, -1);
      let cur = '';
      for (const p of parts) {
        if (!p) continue;
        cur += '/' + p;
        try { FS.mkdir(cur); } catch (_) {}
      }
    }

    async function preloadList(FS, files) {
      let done = 0;
      const total = Math.max(1, files.length);
      await Promise.all(files.map(async (rel) => {
        const res = await fetch(rel);
        if (!res.ok) throw new Error('HTTP ' + res.status + ' loading ' + rel);
        const buf = new Uint8Array(await res.arrayBuffer());
        const dst = '/' + rel;
        ensureDir(FS, dst);
        FS.writeFile(dst, buf);
        done++;
        const pct = Math.min(98, Math.round(15 + (done / total) * 82));
        loadFill.style.width = pct + '%';
        statusTxt.textContent = `Streaming unbaked J.E.N.S. assets (${done}/${total})...`;
      }));
    }

    var Module = {
      preRun: [],
      noInitialRun: true,
      canvas: document.getElementById('canvas'),
      print: (tStr) => handleEngineLog(tStr, false),
      printErr: (tStr) => handleEngineLog(tStr, true),
      onAbort: (what) => showRecoveryError('WebAssembly aborted: ' + what),
      monitorRunDependencies: (left) => {
        if (left > 0) loadFill.style.width = '12%';
      },
      onRuntimeInitialized: async function() {
        try {
          if (typeof WebGL2RenderingContext === 'undefined') {
            throw new Error('WebGL2 is not available in this browser or GPU driver.');
          }
          await loadLocaleFiles();
          try { Module.FS.mkdir('/saves'); Module.FS.mount(Module.IDBFS, {}, '/saves'); } catch (_) {}
          const mfRes = await fetch('manifests/' + gameSlug + '.json');
          if (!mfRes.ok) throw new Error('Missing game manifest manifests/' + gameSlug + '.json');
          const mf = await mfRes.json();
          await preloadList(Module.FS, mf.files);

          const rect = document.getElementById('canvas-wrap').getBoundingClientRect();
          const cw = Math.max(240, Math.round(rect.width || window.innerWidth || 1280));
          const ch = Math.max(200, Math.round(rect.height || (window.innerHeight - 40) || 720));
          const args = ['--repo-root', '/', '--game', '/games/' + gameSlug, '--width', String(cw), '--height', String(ch)];
          if (modSlug && mf.mod_files) {
            await preloadList(Module.FS, mf.mod_files);
            args.push('--mod', '/mods/' + modSlug);
          }
          const serverUrl = (params.get('server') || params.get('join') || '').trim();
          if (serverUrl && /^wss?:\\/\\/[^\\s]+$/i.test(serverUrl)) {
            args.push('--connect', serverUrl);
          }
          loadFill.style.width = '100%';
          statusEl.style.display = 'none';
          Module.callMain(args);
          Module.canvas.focus();
          bindPocketDeck();
          if (touchEnabled) Module._eng_web_toggle_help?.();
          initWebXR();
          refreshLockHint();
          setInterval(refreshLockHint, 350);
          if (params.get('deck_demo') === 'combat') {
            pulseAction('ui_demo_combat');
          } else if (params.get('menu') === '1') {
            openModal('modal-menu');
          }
        } catch (err) {
          statusEl.style.display = 'none';
          showRecoveryError(err.message || String(err));
          console.error(err);
        }
      }
    };

    async function initWebXR() {
      const btn = document.getElementById('btn-xr');
      if (!navigator.xr) { btn.textContent = 'No XR'; return; }
      const ok = await navigator.xr.isSessionSupported('immersive-vr').catch(() => false);
      if (!ok) { btn.textContent = 'No VR'; return; }
      btn.disabled = false;
      btn.textContent = 'Enter VR';
      btn.classList.add('xr-ready');

      let xrSession = null;
      const headPtr  = Module._malloc(7 * 4);
      const eyesPtr  = Module._malloc(64 * 4);
      const vpPtr    = Module._malloc(8 * 4);
      const handsPtr = Module._malloc(24 * 4);

      btn.onclick = async () => {
        if (xrSession) { await xrSession.end(); return; }
        const gl = Module.ctx || Module.canvas.getContext('webgl2');
        await gl.makeXRCompatible();
        xrSession = await navigator.xr.requestSession('immersive-vr', { optionalFeatures: ['local-floor'] });
        btn.textContent = 'Exit VR';
        const layer = new XRWebGLLayer(xrSession, gl);
        xrSession.updateRenderState({ baseLayer: layer });
        const refSpace = await xrSession.requestReferenceSpace('local-floor').catch(() => xrSession.requestReferenceSpace('local'));

        let fboId = 0;
        if (layer.framebuffer && Module.GL) {
          fboId = Module.GL.getNewId(Module.GL.framebuffers);
          Module.GL.framebuffers[fboId] = layer.framebuffer;
        }
        xrSession.addEventListener('end', () => {
          Module._eng_web_end_xr();
          xrSession = null;
          btn.textContent = 'Enter VR';
        });
        const onXRFrame = (_time, frame) => {
          if (!xrSession) return;
          xrSession.requestAnimationFrame(onXRFrame);
          const pose = frame.getViewerPose(refSpace);
          if (!pose) return;
          const p = pose.transform.position, o = pose.transform.orientation;
          Module.HEAPF32.set([p.x, p.y, p.z, o.x, o.y, o.z, o.w], headPtr >> 2);
          for (let e = 0; e < Math.min(2, pose.views.length); e++) {
            const v = pose.views[e];
            const vp = layer.getViewport(v);
            Module.HEAPF32.set(v.transform.inverse.matrix, (eyesPtr >> 2) + e * 32);
            Module.HEAPF32.set(v.projectionMatrix, (eyesPtr >> 2) + e * 32 + 16);
            Module.HEAP32.set([vp.x, vp.y, vp.width, vp.height], (vpPtr >> 2) + e * 4);
          }
          const hArr = new Float32Array(24);
          let hIdx = 0;
          for (const src of xrSession.inputSources) {
            if (hIdx >= 2) break;
            const space = src.gripSpace || src.targetRaySpace;
            const sp = space ? frame.getPose(space, refSpace) : null;
            if (sp) {
              const hp = sp.transform.position, ho = sp.transform.orientation;
              const gp = src.gamepad;
              const trig = gp && gp.buttons[0] ? gp.buttons[0].value : 0;
              const grip = gp && gp.buttons[1] ? gp.buttons[1].value : 0;
              const sx   = gp && gp.axes.length > 2 ? gp.axes[2] : 0;
              const sy   = gp && gp.axes.length > 3 ? gp.axes[3] : 0;
              hArr.set([hp.x, hp.y, hp.z, ho.x, ho.y, ho.z, ho.w, trig, grip, sx, sy, 1.0], hIdx * 12);
            }
            hIdx++;
          }
          Module.HEAPF32.set(hArr, handsPtr >> 2);
          Module._eng_web_submit_xr_frame(fboId, headPtr, eyesPtr, vpPtr, handsPtr);
        };
        xrSession.requestAnimationFrame(onXRFrame);
      };
    }
  </script>
  <script src="engine.js"></script>
</body>
</html>
"""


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


def build_player_html(_shell_path: Path | None = None) -> str:
    return PLAYER_HTML.replace("__SLUG__", SLUG)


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

    # 2. Direct fullscreen player + J.E.N.S. Pocket Deck Mobile UI at BOTH index.html and play.html
    player_html = build_player_html(engine_dir / "web" / "shell_play.html")
    (out_dir / "index.html").write_text(player_html, encoding="utf-8")
    (out_dir / "play.html").write_text(player_html, encoding="utf-8")
    (out_dir / ".nojekyll").write_text("", encoding="utf-8")

    # 3. Copy unbaked engine runtime files + unbaked game/ (including .obj & .png assets) and mods/
    shared_src = list_rel(engine_dir, "shaders") + list_rel(engine_dir, "lua/eng") + list_rel(engine_dir, "assets/shared")
    shared_files = copy_mapped(engine_dir, shared_src, out_dir)

    game_src = [f for f in list_rel(root, "game") if not f.startswith(("game/tests/", "game/saves/"))]
    game_files = copy_mapped(root, game_src, out_dir, remap_prefix=("game/", f"games/{SLUG}/"))
    vfs_game_files = [f for f in game_files if not f.endswith(".mp3")]

    mod_src = list_rel(root, "mods/big_bada_boom")
    mod_files = copy_mapped(root, mod_src, out_dir)

    meta = json.loads((root / "game" / "game.json").read_text(encoding="utf-8"))
    manifest = {
        "id": SLUG,
        "title": meta.get("title", "Just Enjoy Nuking Stuff (J.E.N.S.)"),
        "files": shared_files + vfs_game_files,
        "mod_files": mod_files,
    }
    (out_dir / "manifests" / f"{SLUG}.json").write_text(json.dumps(manifest, separators=(",", ":")), encoding="utf-8")
    print(f"Packaged J.E.N.S. Web/Mobile/WebXR bundle in '{out_dir}' ({len(manifest['files'])} unbaked files).")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
