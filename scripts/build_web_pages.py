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
    }
    * { box-sizing:border-box; user-select:none; -webkit-user-select:none; -webkit-touch-callout:none; }
    html, body {
      margin:0; padding:0; width:100%; height:100vh; height:100dvh;
      background:var(--bg); color:var(--text);
      font-family:ui-monospace, SFMono-Regular, Menlo, Monaco, Consolas, monospace;
      overflow:hidden; touch-action:none;
    }
    body { display:flex; flex-direction:column; }

    /* Atomic Bubble-Steel tactile panel & button treatments */
    .steel-panel {
      background:linear-gradient(180deg, rgba(52,60,73,0.94) 0%, rgba(26,31,39,0.95) 100%);
      border:1px solid var(--steel-bdr);
      box-shadow:inset 0 1px 0 rgba(255,255,255,0.16), 0 4px 12px rgba(0,0,0,0.55);
    }
    .bakelite-panel {
      background:linear-gradient(180deg, rgba(49,32,24,0.94) 0%, rgba(25,16,12,0.96) 100%);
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

    /* Slim Single-Row Top Visor Strip (never wraps on mobile portrait!) */
    #topbar {
      flex:0 0 auto; height:40px; padding:0 8px; gap:6px; z-index:30;
      display:flex; align-items:center; justify-content:space-between;
      background:linear-gradient(180deg, #272e39 0%, #171c24 100%);
      border-bottom:1px solid #455064; font-size:12px;
    }
    .visor-left { display:flex; align-items:center; gap:6px; min-width:0; flex:1 1 auto; overflow:hidden; }
    #hud-pilot {
      background:#ffb020; color:#1c1104; font-weight:900; padding:2px 6px;
      border-radius:4px; font-size:11px; flex-shrink:0;
    }
    #hud-loc { color:var(--phos); font-weight:700; white-space:nowrap; overflow:hidden; text-overflow:ellipsis; }
    #hud-cbills { color:#ffd978; font-weight:700; white-space:nowrap; flex-shrink:0; }

    #visor-mech { display:none; align-items:center; gap:6px; flex-shrink:0; }
    #visor-mech.active { display:flex; }
    #compass-pill { padding:2px 6px; border-radius:4px; font-size:11px; color:var(--phos); white-space:nowrap; }
    #heat-pill { padding:2px 6px; border-radius:4px; display:flex; align-items:center; gap:5px; font-size:11px; color:var(--amber); }
    .heat-track { width:52px; height:8px; background:#141b19; border:1px solid #355047; border-radius:3px; overflow:hidden; }
    #heat-fill { height:100%; width:0%; background:var(--amber); transition:width 0.1s linear; }

    .visor-right { display:flex; align-items:center; gap:5px; flex-shrink:0; }
    #btn-cam { color:#9be8ff; }
    #btn-touch.active { border-color:var(--phos); color:var(--phos); }

    /* Collapsible Utility Drawer */
    #util-drawer {
      display:none; position:absolute; top:44px; right:8px; z-index:45;
      width:236px; padding:8px; border-radius:10px; gap:6px; flex-wrap:wrap;
    }
    #util-drawer.open { display:flex; }
    #util-drawer .deck-btn { flex:1 1 66px; text-align:center; padding:7px 6px; }
    #util-drawer .xr-ready { border-color:var(--phos); background:#13352c; color:var(--phos); }
    #util-drawer .rec-active { border-color:#ff5c6a; background:#3d151d; color:#ff8590; }
    .drawer-link {
      width:100%; text-align:center; color:var(--amber); font-size:11px;
      text-decoration:none; padding-top:4px; border-top:1px solid #3b4556; font-weight:700;
    }

    /* Main 3D Viewport & Clean Touch-Look Layer */
    #canvas-wrap { position:relative; flex:1 1 auto; min-height:0; width:100%; overflow:hidden; }
    canvas#canvas { width:100%; height:100%; display:block; outline:none; touch-action:none; }
    #look-zone {
      position:absolute; inset:0; z-index:12; display:none; touch-action:none;
    }
    #status {
      position:absolute; top:12px; left:50%; transform:translateX(-50%);
      background:rgba(12,17,24,0.92); border:1px solid #3b4b63; padding:6px 14px;
      border-radius:18px; font-size:12px; color:var(--phos); z-index:25;
      pointer-events:none; max-width:92%; text-align:center;
    }
    #lock-hint {
      position:absolute; top:10px; right:10px; background:rgba(12,17,24,0.85);
      border:1px solid rgba(56,242,184,0.55); padding:4px 10px; border-radius:14px;
      font-size:11px; color:var(--phos); z-index:22; pointer-events:none; display:none;
    }

    /* J.E.N.S. Pocket Deck Mobile Overlay */
    #touch-hud { position:absolute; inset:0; pointer-events:none; display:none; z-index:20; }
    #touch-hud.visible { display:block; }
    #touch-hud.visible ~ #look-zone, body.touch-on #look-zone { display:block; }

    #comms-banner {
      position:absolute; left:50%; top:8px; transform:translateX(-50%);
      padding:4px 12px; border-radius:14px; font-size:11px; color:var(--phos);
      max-width:92%; white-space:nowrap; overflow:hidden; text-overflow:ellipsis;
      pointer-events:none; opacity:0.94; display:none;
    }
    #comms-banner.show { display:block; }
    #look-hint {
      position:absolute; left:50%; top:38px; transform:translateX(-50%);
      padding:3px 10px; border-radius:12px; font-size:10px; font-weight:800;
      color:#b8ffea; background:rgba(9,16,22,0.72); border:1px solid rgba(56,242,184,0.4);
      pointer-events:none; transition:opacity 0.35s ease; letter-spacing:0.4px;
    }
    #look-hint.hidden { opacity:0; }

    .deck-mode {
      position:absolute; left:8px; right:8px; bottom:8px;
      display:none; align-items:flex-end; justify-content:space-between; gap:8px;
      pointer-events:none;
    }
    .deck-mode.active { display:flex; }

    /* MODE 1: On-Foot Bar / Hangar / EVA (Dual-Stick WALK + LOOK & Context Actions) */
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
    .foot-right {
      pointer-events:none; display:flex; flex-direction:column; align-items:flex-end; gap:7px;
    }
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
      pointer-events:auto; padding:8px; border-radius:12px; width:172px;
      display:flex; flex-direction:column; gap:6px;
    }
    #btn-afterburner {
      padding:11px 8px; background:linear-gradient(180deg, #ffb833 0%, #cc7a10 100%);
      color:#241302; border-color:#ffe099; font-size:12px;
    }
    #btn-dock {
      padding:10px 8px; background:linear-gradient(180deg, #42f5be 0%, #1ca87d 100%);
      color:#052117; border-color:#9effdf; font-size:11px;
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
    #btn-align { color:var(--phos); padding:6px 8px; font-size:10px; }
    .rudder-pair { padding:4px; border-radius:10px; display:grid; grid-template-columns:1fr 1fr; gap:4px; }
    .rudder-pair .deck-btn { padding:9px 7px; font-size:10px; }
    .torso-pair .deck-btn { color:var(--phos); border-color:#357d67; padding:7px 6px; font-size:9px; }

    .combat-right { pointer-events:auto; display:flex; align-items:flex-end; gap:6px; }
    .weapons-col { display:flex; flex-direction:column; align-items:flex-end; gap:5px; }
    .sys-row { display:flex; gap:5px; }
    #btn-ov.latched {
      background:linear-gradient(180deg, #d93829 0%, #871c14 100%);
      border-color:#ff948a; color:#fff;
    }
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

    /* Interactive 8-Zone Phosphor Paper-Doll */
    #paper-doll {
      padding:6px; border-radius:11px; width:108px;
      display:flex; flex-direction:column; align-items:center; gap:3px;
    }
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

    /* Portrait & Narrow Phone Compaction (zero wrapping, zero overlap, wide-open 3D view!) */
    @media (max-width: 640px) {
      #hud-cbills { display:none; }
      #compass-pill { display:none; }
      .heat-track { width:36px; }
      .gimbal-pad { width:104px; height:104px; padding:6px; }
      .gimbal-knob { width:38px; height:38px; font-size:9px; }
      .foot-cluster { width:156px; padding:6px; }
      #throttle-rail { width:50px; padding:4px; }
      .th-btn { padding:5px 1px; font-size:9px; }
      .rudder-pair .deck-btn { padding:8px 5px; font-size:9px; }
      #btn-align { padding:6px 5px; font-size:9px; }
      #btn-nuke, #btn-fire { width:84px; }
      #btn-fire { height:42px; font-size:12px; }
      #paper-doll { width:92px; padding:4px; }
      .z-arm { width:15px; } .z-tor { width:17px; } .z-leg { width:24px; }
      #comms-banner { top:8px; font-size:10px; }
      #look-hint { top:34px; font-size:9px; }
    }
  </style>
</head>
<body>
  <div id="topbar">
    <div class="visor-left">
      <span id="hud-pilot">XRAY</span>
      <span id="hud-loc">THE RUSTY REACTOR</span>
      <span id="hud-cbills">45,000 C-B</span>
    </div>

    <div id="visor-mech">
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
      <button id="btn-drawer" class="deck-btn" title="Co-op, VR, Capture &amp; Help">&ctdot;</button>
    </div>
  </div>

  <div id="util-drawer" class="steel-panel">
    <button id="btn-coop" class="deck-btn" title="Join Co-op WebSocket Server">Co-op</button>
    <button id="btn-xr" class="deck-btn" disabled>VR...</button>
    <button id="btn-shot" class="deck-btn" title="Save PNG Screenshot (F12)">Shot</button>
    <button id="btn-rec" class="deck-btn" title="Record WebM Video + Audio">Rec</button>
    <button id="btn-help" class="deck-btn" title="Toggle Controls Help (H)">Help</button>
    <button id="btn-fs" class="deck-btn" title="Fullscreen">Full</button>
    <a class="drawer-link" href="https://github.com/stbange/Just-Enjoy-Nuking-Stuff" target="_blank" rel="noopener">J.E.N.S. GitHub &nearr;</a>
  </div>

  <div id="canvas-wrap">
    <div id="status">Loading J.E.N.S. Atomic Bubble-Steel assets...</div>
    <div id="lock-hint">Click viewport to lock mouse &middot; ESC to unlock</div>
    <canvas id="canvas" oncontextmenu="event.preventDefault()" tabindex="-1"></canvas>
    <div id="look-zone"></div>

    <div id="touch-hud">
      <div id="comms-banner" class="phos-box"></div>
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
          <button id="btn-afterburner" class="deck-btn" data-hold="jump">AFTERBURNER</button>
          <button id="btn-dock" class="deck-btn">AUTO-DOCK</button>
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
            <button id="btn-align" class="deck-btn steel-panel">ALIGN TORSO</button>
            <div class="rudder-pair steel-panel">
              <button id="btn-leg-l" class="deck-btn" data-hold="left">&ltrif; LEGS</button>
              <button id="btn-leg-r" class="deck-btn" data-hold="right">LEGS &rtrif;</button>
            </div>
          </div>
        </div>

        <div class="combat-right">
          <div class="weapons-col">
            <div class="sys-row">
              <button id="btn-ov" class="deck-btn">OVR: OFF</button>
              <button id="btn-eva" class="deck-btn">EVA</button>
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
    const modSlug  = (params.get('mod') || '').replace(/[^a-zA-Z0-9_-]/g, '');
    const statusEl = document.getElementById('status');
    const lockHintEl = document.getElementById('lock-hint');
    const touchHud = document.getElementById('touch-hud');
    const touchBtn = document.getElementById('btn-touch');
    const drawerEl = document.getElementById('util-drawer');

    let injectFn = null;
    let touchEnabled = (navigator.maxTouchPoints > 0) || /Mobi|Android|iPhone|iPad/i.test(navigator.userAgent) || params.get('touch') === '1';
    let currentStage = 'station';
    let nukeArmed = false;
    let nukeTimer = null;
    const lookHintEl = document.getElementById('look-hint');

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
    document.getElementById('btn-drawer').onclick = (e) => {
      e.stopPropagation();
      drawerEl.classList.toggle('open');
    };
    document.addEventListener('pointerdown', (e) => {
      if (drawerEl.classList.contains('open') && !drawerEl.contains(e.target) && e.target.id !== 'btn-drawer') {
        drawerEl.classList.remove('open');
      }
    });

    function setAct(act, down) {
      if (injectFn) injectFn(act, down ? 1 : 0);
    }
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

    // Parse live deduplicated @JENS_UI| & @JENS_MSG| telemetry from game/scripts/main.lua
    window._jensState = null;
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
      window._jensState = {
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
      };

      currentStage = stage;
      document.getElementById('hud-pilot').textContent = callsign;
      document.getElementById('hud-cbills').textContent = Number(cbills || 0).toLocaleString('en-US') + ' C-B';

      const locMap = {
        station: 'RUSTY REACTOR BAR', shuttle_walk: 'SHUTTLE CABIN', shuttle_fly: 'ORBITAL TRANSIT',
        jumpship: 'COREUNIT JUMPSHIP', dropship_walk: 'UNION DROPSHIP', dropship_fly: 'PLANET DROP',
        mech_cockpit: planet, planet_eva: 'EVA: ' + planet
      };
      document.getElementById('hud-loc').textContent = locMap[stage] || planet;

      const inMech = (stage === 'mech_cockpit');
      const startup = parseInt(startupStr || '0', 10);
      document.getElementById('visor-mech').classList.toggle('active', inMech);
      document.getElementById('btn-cam').textContent = (extCamStr === '1') ? '3P CAM' : '1P CAM';

      const ty = parseInt(torsoYaw || '0', 10);
      document.getElementById('lbl-torso').textContent = (ty >= 0 ? '+' : '') + ty + '\u00b0';
      document.getElementById('lbl-leg').textContent = parseInt(legYaw || '0', 10) + '\u00b0';

      const heat = Math.max(0, Math.min(120, parseInt(heatStr || '0', 10)));
      const hFill = document.getElementById('heat-fill');
      hFill.style.width = Math.min(100, heat) + '%';
      hFill.style.background = (shStr === '1' || heat >= 85) ? '#ff4d42' : (waterStr === '1' ? '#38f2b8' : '#ffb020');
      document.getElementById('lbl-heat').textContent = heat + '%';
      document.getElementById('lbl-heat-tag').textContent = (waterStr === '1') ? 'COOL' : (shStr === '1' ? 'SHUT' : 'HEAT');

      // Select active Pocket Deck mode (1: Foot, 2: Flight, 3: Startup, 4: Combat)
      let modeId = 'deck-foot';
      if (stage === 'shuttle_fly' || stage === 'dropship_fly') modeId = 'deck-flight';
      else if (inMech && startup < 3) modeId = 'deck-startup';
      else if (inMech) modeId = 'deck-combat';
      document.querySelectorAll('.deck-mode').forEach((el) => el.classList.toggle('active', el.id === modeId));

      // Mode 1: On-Foot context buttons
      const priBtn = document.getElementById('btn-foot-pri');
      priBtn.textContent = actPri || (phase === 'NONE' ? 'WALK TO CONTACT' : 'WALK TO MARKER');
      priBtn.classList.toggle('idle', !actPri);
      const crewBtn = document.getElementById('btn-foot-crew');
      crewBtn.style.display = (stage === 'station') ? 'block' : 'none';
      crewBtn.textContent = 'PILOT: ' + callsign + ' \u21bb';
      const subBtn = document.getElementById('btn-foot-sub');
      subBtn.style.display = actSub ? 'block' : 'none';
      if (actSub) subBtn.textContent = actSub;

      // Mode 2: Flight dock label
      if (modeId === 'deck-flight' && actPri) {
        document.getElementById('btn-dock').textContent = actPri;
      }

      // Mode 3: 3-Switch Ignition sequence
      if (modeId === 'deck-startup') {
        document.getElementById('ign-status').textContent = startup + ' / 3 ONLINE';
        document.querySelectorAll('.ign-sw').forEach((sw) => {
          const idx = parseInt(sw.getAttribute('data-ign'), 10);
          sw.classList.toggle('on', idx <= startup);
          sw.classList.toggle('next', idx === startup + 1);
        });
      }

      // Mode 4: Mech Combat throttle detents, Override, Nukes & 8-Zone Paper-Doll
      const thrMap = { '100': '3', '66': '2', '33': '1', '0': '0', '-33': '-1' };
      const curStep = thrMap[thrPct] || '0';
      document.querySelectorAll('.th-btn').forEach((b) => {
        b.classList.toggle('active', b.getAttribute('data-th') === curStep);
      });

      const ovBtn = document.getElementById('btn-ov');
      ovBtn.textContent = (ovStr === '1') ? 'OVR: ON!' : 'OVR: OFF';
      ovBtn.classList.toggle('latched', ovStr === '1');
      document.getElementById('btn-eva').textContent = (actPri === 'PARK IN DROPSHIP') ? 'PARK' : 'EVA';
      document.getElementById('nuke-cnt').textContent = nukesStr || '0';
      if (!nukeArmed) {
        document.getElementById('nuke-arm-lbl').textContent = (parseInt(nukesStr || '0', 10) > 0) ? 'ARM LID' : 'EMPTY';
      }

      document.getElementById('pd-tgt').textContent = (tgtCall && tgtCall !== 'NONE') ? tgtCall : 'NO LOCK';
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
        if (zn === tgtZone) zb.classList.add('locked');
        const v = zMap[zn];
        if (v === 'XX') zb.classList.add('dead');
        else if (v !== undefined) {
          const pct = parseInt(v, 10);
          if (pct < 25) zb.classList.add('crit');
          else if (pct < 65) zb.classList.add('warn');
        }
      });
    }
    function applyJensMsg(raw) {
      const banner = document.getElementById('comms-banner');
      const msg = String(raw || '').replace(/\\[[^\\]]+\\]\\s*/g, '').replace(/\\s*\\/\\s*$/, '').trim();
      banner.textContent = msg;
      banner.classList.toggle('show', msg.length > 0);
    }
    window._jensApplyTelemetry = applyJensTelemetry;

    function handleEngineLog(t, isErr) {
      const s = String(t || '');
      const idx = s.indexOf('@JENS_UI|');
      if (idx >= 0) {
        applyJensTelemetry(s.slice(idx + 9));
        return;
      }
      const mIdx = s.indexOf('@JENS_MSG|');
      if (mIdx >= 0) {
        applyJensMsg(s.slice(mIdx + 10));
        return;
      }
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
    function mediaStamp() {
      return new Date().toISOString().replace(/[:.]/g, '-').slice(0, 19);
    }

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
      if (mediaRec && mediaRec.state === 'recording') {
        mediaRec.stop();
        Module.canvas.focus();
        return;
      }
      if (typeof MediaRecorder === 'undefined' || !Module.canvas.captureStream) {
        recBtn.textContent = 'No Rec';
        return;
      }
      try {
        const stream = Module.canvas.captureStream(60);
        if (window._engAudioDest && window._engAudioDest.stream) {
          for (const t of window._engAudioDest.stream.getAudioTracks()) stream.addTrack(t);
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

    document.getElementById('btn-coop').onclick = () => {
      const cur = params.get('server') || 'wss://';
      const url = prompt('Enter CoreUnit Co-op WebSocket Server URL (ws:// or wss://):', cur);
      if (url && /^wss?:\\/\\//i.test(url.trim())) {
        const next = new URL(location.href);
        next.searchParams.set('server', url.trim());
        location.href = next.toString();
      }
    };
    document.getElementById('btn-help').onclick = () => { drawerEl.classList.remove('open'); Module._eng_web_toggle_help?.(); Module.canvas.focus(); };
    document.getElementById('btn-fs').onclick = () => { drawerEl.classList.remove('open'); document.documentElement.requestFullscreen?.(); };
    document.getElementById('btn-cam').onclick = () => pulseAction(currentStage === 'mech_cockpit' ? 'ui_cam' : 'toggle_cam');

    window.addEventListener('keydown', (e) => {
      if (e.key === 'Tab') e.preventDefault();
      if (e.key === 'F12') { e.preventDefault(); shotBtn.click(); }
      if ((e.key === 'F1' || e.key === '`' || e.key === '~') && document.pointerLockElement) {
        document.exitPointerLock?.();
      }
    });

    function refreshLockHint() {
      if (touchEnabled) {
        Module._eng_web_set_mouse_lock_state?.(1);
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
        lookPid = e.pointerId;
        lx = e.clientX; ly = e.clientY;
        try { lookZone.setPointerCapture(lookPid); } catch (_) {}
      });
      lookZone.addEventListener('pointermove', (e) => {
        if (e.pointerId !== lookPid) return;
        e.preventDefault();
        feedDragLook(e.clientX - lx, e.clientY - ly);
        lx = e.clientX; ly = e.clientY;
      });
      const endLook = (e) => {
        if (e.pointerId === lookPid) { lookPid = null; clearDragLook(); }
      };
      lookZone.addEventListener('pointerup', endLook);
      lookZone.addEventListener('pointercancel', endLook);

      // 2. Riveted Analog Walk + Strafe Gimbal (Left Thumb)
      const walkPad = document.getElementById('walk-pad');
      const walkKnob = document.getElementById('walk-knob');
      let walkPid = null, wcx = 0, wcy = 0;
      const updateWalk = (cx, cy) => {
        const dx = cx - wcx, dy = cy - wcy;
        const dist = Math.hypot(dx, dy);
        const maxR = 28;
        const kx = dist > maxR ? (dx / dist) * maxR : dx;
        const ky = dist > maxR ? (dy / dist) * maxR : dy;
        walkKnob.style.transform = `translate(${kx.toFixed(1)}px, ${ky.toFixed(1)}px)`;
        setAct('up', dy < -10);
        setAct('down', dy > 10);
        setAct('left', dx < -10);
        setAct('right', dx > 10);
      };
      const stopWalk = (e) => {
        if (walkPid === null || (e && e.pointerId !== walkPid)) return;
        walkPid = null;
        walkKnob.style.transform = 'translate(0px, 0px)';
        setAct('up', false); setAct('down', false);
        setAct('left', false); setAct('right', false);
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
        const dist = Math.hypot(dx, dy);
        const maxR = 28;
        const kx = dist > maxR ? (dx / dist) * maxR : dx;
        const ky = dist > maxR ? (dy / dist) * maxR : dy;
        lookKnob.style.transform = `translate(${kx.toFixed(1)}px, ${ky.toFixed(1)}px)`;
        lookSrc.pad.l = dx < -9;
        lookSrc.pad.r = dx > 9;
        lookSrc.pad.u = dy < -11;
        lookSrc.pad.d = dy > 11;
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

      // 3. Momentary Hold Controls (Flight yoke, Afterburner, Leg rudder & Mech AIM left/right)
      document.querySelectorAll('[data-hold]').forEach((btn) => {
        const act = btn.getAttribute('data-hold');
        const dn = (e) => { e.preventDefault(); btn.classList.add('held'); setAct(act, true); };
        const up = (e) => { e.preventDefault(); btn.classList.remove('held'); setAct(act, false); };
        btn.addEventListener('pointerdown', dn);
        btn.addEventListener('pointerup', up);
        btn.addEventListener('pointercancel', up);
        btn.addEventListener('pointerleave', up);
      });
      document.querySelectorAll('[data-look-hold]').forEach((btn) => {
        const dir = btn.getAttribute('data-look-hold');
        const dn = (e) => { e.preventDefault(); btn.classList.add('held'); lookSrc.btn[dir] = true; flushLookActions(); };
        const up = (e) => { e.preventDefault(); btn.classList.remove('held'); lookSrc.btn[dir] = false; flushLookActions(); };
        btn.addEventListener('pointerdown', dn);
        btn.addEventListener('pointerup', up);
        btn.addEventListener('pointercancel', up);
        btn.addEventListener('pointerleave', up);
      });

      // 4. Context Buttons, Flight Dock & 3-Switch Startup Rack
      const tap = (el, fn) => el.addEventListener('pointerdown', (e) => { e.preventDefault(); fn(); });
      tap(document.getElementById('btn-foot-pri'), () => pulseAction('interact'));
      tap(document.getElementById('btn-foot-crew'), () => pulseAction('switch_crew'));
      tap(document.getElementById('btn-foot-sub'), () => pulseAction('jump'));
      tap(document.getElementById('btn-dock'), () => pulseAction('interact'));
      document.querySelectorAll('.ign-sw').forEach((sw) => tap(sw, () => pulseAction('interact')));

      // 5. 5-Notch Detented Steel Throttle Rail (tap or vertical slide!)
      const rail = document.getElementById('throttle-rail');
      let railPid = null, lastThAct = '';
      const applyRailPoint = (clientY) => {
        const btns = Array.from(rail.querySelectorAll('.th-btn'));
        for (const b of btns) {
          const r = b.getBoundingClientRect();
          if (clientY >= r.top && clientY <= r.bottom) {
            const step = b.getAttribute('data-th');
            const act = 'ui_th_' + (step === '-1' ? 'm1' : step);
            if (act !== lastThAct) {
              lastThAct = act;
              pulseAction(act);
            }
            break;
          }
        }
      };
      rail.addEventListener('pointerdown', (e) => {
        e.preventDefault();
        railPid = e.pointerId; lastThAct = '';
        try { rail.setPointerCapture(railPid); } catch (_) {}
        applyRailPoint(e.clientY);
      });
      rail.addEventListener('pointermove', (e) => { if (e.pointerId === railPid) { e.preventDefault(); applyRailPoint(e.clientY); } });
      const endRail = (e) => { if (e.pointerId === railPid) { railPid = null; lastThAct = ''; } };
      rail.addEventListener('pointerup', endRail);
      rail.addEventListener('pointercancel', endRail);

      // 6. Mech Align, Independent Override, EVA, Fire (with aim-drag!), 2-Tap Nuke & 8-Zone Paper-Doll
      tap(document.getElementById('btn-align'), () => pulseAction('ui_align'));
      tap(document.getElementById('btn-ov'), () => pulseAction('ui_override'));
      tap(document.getElementById('btn-eva'), () => pulseAction('ui_eva'));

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
      await Promise.all(files.map(async (rel) => {
        const res = await fetch(rel);
        if (!res.ok) throw new Error('HTTP ' + res.status + ' loading ' + rel);
        const buf = new Uint8Array(await res.arrayBuffer());
        const dst = '/' + rel;
        ensureDir(FS, dst);
        FS.writeFile(dst, buf);
      }));
    }

    var Module = {
      preRun: [],
      noInitialRun: true,
      canvas: document.getElementById('canvas'),
      print: (t) => handleEngineLog(t, false),
      printErr: (t) => handleEngineLog(t, true),
      onRuntimeInitialized: async function() {
        try {
          try { Module.FS.mkdir('/saves'); Module.FS.mount(Module.IDBFS, {}, '/saves'); } catch (_) {}
          const mfRes = await fetch('manifests/' + gameSlug + '.json');
          if (!mfRes.ok) throw new Error('Missing game manifest manifests/' + gameSlug + '.json');
          const mf = await mfRes.json();
          statusEl.textContent = 'Streaming ' + mf.files.length + ' unbaked J.E.N.S. files...';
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
          statusEl.style.display = 'none';
          Module.callMain(args);
          Module.canvas.focus();
          bindPocketDeck();
          if (touchEnabled) Module._eng_web_toggle_help?.();
          initWebXR();
          refreshLockHint();
          setInterval(refreshLockHint, 350);
          if (params.get('deck_demo') === 'combat') {
            pulseAction('ui_demo_combat', 180);
          }
        } catch (err) {
          statusEl.style.display = 'block';
          statusEl.textContent = 'Load Error: ' + err.message;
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
    print(f"Packaged J.E.N.S. Web/Mobile/WebXR bundle in '{out_dir}' ({len(manifest['files'])} unbaked files).")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
