#!/usr/bin/env node
/**
 * Real-Browser Interactive Mobile Touch UI Test Suite for J.E.N.S. Pocket Deck.
 * Uses Chrome DevTools Protocol (CDP) via Node 22 built-in WebSocket (zero npm deps)
 * against the live Emscripten WebGL2 + Lua build and asserts real Lua state transitions
 * via @JENS_UI| telemetry (real CDP touch swipes + Blink elementFromPoint hit-tested PointerEvents).
 */

import { spawn } from 'node:child_process';

const FATAL_MARKERS = [
  'TypeError:', 'ReferenceError:', 'SyntaxError:', 'RuntimeError:',
  'Aborted(', 'Load Error:', 'Boot failed',
  '[shader] Compile error', '[shader] Link error', '[render] hdr_fbo incomplete',
];

const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
const assert = (cond, msg) => { if (!cond) throw new Error('UI ASSERT FAILED: ' + msg); };

function parseArgs(argv) {
  const out = { chrome: '', baseUrl: '' };
  for (let i = 2; i < argv.length; i++) {
    if (argv[i] === '--chrome') out.chrome = argv[++i];
    else if (argv[i] === '--url') out.baseUrl = argv[++i];
  }
  if (!out.chrome || !out.baseUrl) {
    throw new Error('Usage: test_mobile_ui.mjs --chrome <path> --url <http://127.0.0.1:PORT>');
  }
  return out;
}

async function launchChrome(chromePath) {
  const proc = spawn(chromePath, [
    '--headless=new', '--no-sandbox', '--disable-dev-shm-usage',
    '--remote-debugging-port=0',
    '--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader',
    '--enable-webgl', '--ignore-gpu-blocklist',
    'about:blank',
  ], { stdio: ['ignore', 'ignore', 'pipe'], detached: true });

  const wsUrl = await new Promise((resolve, reject) => {
    let buf = '';
    const timer = setTimeout(() => reject(new Error('Chrome DevTools startup timeout')), 15000);
    proc.stderr.on('data', (chunk) => {
      buf += chunk.toString();
      const m = buf.match(/DevTools listening on (ws:\/\/[^\s]+)/);
      if (m) { clearTimeout(timer); resolve(m[1]); }
    });
    proc.on('exit', (code) => { clearTimeout(timer); reject(new Error('Chrome exited early: ' + code)); });
  });
  const port = new URL(wsUrl).port;
  const targets = await (await fetch(`http://127.0.0.1:${port}/json/list`)).json();
  const page = targets.find((t) => t.type === 'page');
  assert(page && page.webSocketDebuggerUrl, 'Found CDP page target');
  return { proc, pageWsUrl: page.webSocketDebuggerUrl };
}

class CDP {
  constructor(ws) {
    this.ws = ws;
    this.id = 0;
    this.pending = new Map();
    this.errors = [];
    ws.addEventListener('message', (ev) => {
      const msg = JSON.parse(ev.data.toString());
      if (msg.id && this.pending.has(msg.id)) {
        const { resolve, reject } = this.pending.get(msg.id);
        this.pending.delete(msg.id);
        if (msg.error) reject(new Error(msg.error.message));
        else resolve(msg.result);
      } else if (msg.method === 'Runtime.consoleAPICalled') {
        const txt = (msg.params.args || []).map((a) => a.value ?? a.description ?? '').join(' ');
        if (FATAL_MARKERS.some((m) => txt.includes(m))) this.errors.push(txt);
      } else if (msg.method === 'Runtime.exceptionThrown') {
        const d = msg.params.exceptionDetails;
        this.errors.push(d?.exception?.description || d?.text || 'Uncaught exception');
      }
    });
  }
  static async connect(url) {
    const ws = new WebSocket(url);
    await new Promise((res, rej) => { ws.onopen = res; ws.onerror = rej; });
    const c = new CDP(ws);
    await c.send('Page.enable');
    await c.send('Runtime.enable');
    return c;
  }
  send(method, params = {}, timeoutMs = 20000) {
    const id = ++this.id;
    return new Promise((resolve, reject) => {
      const t = setTimeout(() => {
        if (this.pending.has(id)) {
          this.pending.delete(id);
          reject(new Error(`CDP timeout on ${method} (${timeoutMs}ms)`));
        }
      }, timeoutMs);
      this.pending.set(id, {
        resolve: (v) => { clearTimeout(t); resolve(v); },
        reject: (e) => { clearTimeout(t); reject(e); },
      });
      this.ws.send(JSON.stringify({ id, method, params }));
    });
  }
  async evalJS(expr, awaitPromise = false) {
    const res = await this.send('Runtime.evaluate', { expression: expr, returnByValue: true, awaitPromise });
    if (res.exceptionDetails) {
      throw new Error('JS eval failed: ' + (res.exceptionDetails.exception?.description || res.exceptionDetails.text));
    }
    return res.result?.value;
  }
  async setViewport(w, h, mobile = true) {
    await this.send('Emulation.setDeviceMetricsOverride', {
      width: w, height: h, deviceScaleFactor: 1, mobile,
    });
    await this.send('Emulation.setTouchEmulationEnabled', { enabled: mobile, maxTouchPoints: 5 });
  }
  async goto(url) {
    await this.send('Page.navigate', { url });
  }
  async waitFrames(n = 1) {
    for (let i = 0; i < n; i++) {
      await this.evalJS(`new Promise((r) => requestAnimationFrame(() => r(true)))`, true);
    }
  }
  async waitFor(fnExpr, timeoutMs = 25000, label = 'condition') {
    const t0 = Date.now();
    while (Date.now() - t0 < timeoutMs) {
      if (this.errors.length > 0) throw new Error('Console fatal error: ' + this.errors[0]);
      const ok = await this.evalJS(fnExpr);
      if (ok) return ok;
      await sleep(80);
    }
    throw new Error(`Timeout waiting for ${label} (${timeoutMs}ms)`);
  }
  async getRect(sel) {
    const r = await this.evalJS(`(() => {
      const el = document.querySelector(${JSON.stringify(sel)});
      if (!el) return null;
      const b = el.getBoundingClientRect();
      return { x: b.left, y: b.top, w: b.width, h: b.height, cx: b.left + b.width / 2, cy: b.top + b.height / 2 };
    })()`);
    assert(r && r.w > 0 && r.h > 0, `Visible element ${sel}`);
    return r;
  }
  // Real browser-level CDP touch swipe (verifies Blink touch->PointerEvent routing without SwiftShader stalls elsewhere)
  async cdpSwipe(x0, y0, x1, y1, steps = 2, stepMs = 30) {
    await this.send('Input.dispatchTouchEvent', { type: 'touchStart', touchPoints: [{ x: x0, y: y0, id: 1 }] });
    for (let i = 1; i <= steps; i++) {
      const t = i / steps;
      const x = x0 + (x1 - x0) * t;
      const y = y0 + (y1 - y0) * t;
      await this.send('Input.dispatchTouchEvent', { type: 'touchMove', touchPoints: [{ x, y, id: 1 }] });
      await sleep(stepMs);
    }
    await this.send('Input.dispatchTouchEvent', { type: 'touchEnd', touchPoints: [] });
    await this.waitFrames(1);
  }
  // Blink hit-tested PointerEvent tap (uses elementFromPoint so obscured/unclickable buttons fail immediately)
  async hitTap(x, y, holdFrames = 1, fireClick = false) {
    await this.evalJS(`(() => {
      const el = document.elementFromPoint(${x}, ${y});
      if (!el) throw new Error('elementFromPoint(${x},${y}) returned null');
      window._jensHitEl = el;
      el.dispatchEvent(new PointerEvent('pointerdown', { bubbles: true, cancelable: true, pointerId: 1, pointerType: 'touch', clientX: ${x}, clientY: ${y}, isPrimary: true }));
    })()`);
    await this.waitFrames(holdFrames);
    await this.evalJS(`(() => {
      const el = window._jensHitEl;
      el.dispatchEvent(new PointerEvent('pointerup', { bubbles: true, cancelable: true, pointerId: 1, pointerType: 'touch', clientX: ${x}, clientY: ${y}, isPrimary: true }));
      if (${fireClick}) el.click();
    })()`);
    if (fireClick) await this.waitFrames(1);
  }
  // Blink hit-tested PointerEvent drag (holds pointer on the real target element across N live rAF frames)
  async hitDrag(x0, y0, x1, y1, holdFrames = 2) {
    await this.evalJS(`(() => {
      const el = document.elementFromPoint(${x0}, ${y0});
      if (!el) throw new Error('elementFromPoint(${x0},${y0}) returned null');
      window._jensHitEl = el;
      el.dispatchEvent(new PointerEvent('pointerdown', { bubbles: true, cancelable: true, pointerId: 1, pointerType: 'touch', clientX: ${x0}, clientY: ${y0}, isPrimary: true }));
      el.dispatchEvent(new PointerEvent('pointermove', { bubbles: true, cancelable: true, pointerId: 1, pointerType: 'touch', clientX: ${x1}, clientY: ${y1}, isPrimary: true }));
    })()`);
    await this.waitFrames(holdFrames);
    await this.evalJS(`(() => {
      window._jensHitEl.dispatchEvent(new PointerEvent('pointerup', { bubbles: true, cancelable: true, pointerId: 1, pointerType: 'touch', clientX: ${x1}, clientY: ${y1}, isPrimary: true }));
    })()`);
  }
}

function assertNoOverlap(rects) {
  for (let i = 0; i < rects.length; i++) {
    for (let j = i + 1; j < rects.length; j++) {
      const a = rects[i], b = rects[j];
      const ox = Math.min(a.x + a.w, b.x + b.w) - Math.max(a.x, b.x);
      const oy = Math.min(a.y + a.h, b.y + b.h) - Math.max(a.y, b.y);
      assert(!(ox > 2 && oy > 2), `Controls overlap: ${a.name} and ${b.name} (${ox.toFixed(1)}x${oy.toFixed(1)}px)`);
    }
  }
}

async function runPortraitBarTests(cdp, baseUrl) {
  await cdp.setViewport(390, 844, true);
  await cdp.goto(`${baseUrl}/index.html?touch=1`);
  await cdp.waitFor(`window._jensState && window._jensState.stage === 'station'`, 25000, 'station boot');
  await cdp.waitFrames(1);

  // 1. Layout & zero-overlap checks in Portrait Mode 1
  const topR = await cdp.getRect('#topbar');
  assert(topR.h <= 46, `Portrait topbar single-row (${topR.h}px)`);
  const walkR = await cdp.getRect('#walk-pad');
  const lookR = await cdp.getRect('#look-pad');
  const footR = await cdp.getRect('.foot-cluster');
  assertNoOverlap([
    { ...walkR, name: '#walk-pad' },
    { ...lookR, name: '#look-pad' },
    { ...footR, name: '.foot-cluster' },
  ]);

  // 2. Real Chrome CDP touch swipe on open 3D viewport -> turns camera right + pitches up, auto-hides hint
  const s0 = await cdp.evalJS('window._jensState');
  await cdp.cdpSwipe(130, 320, 290, 210, 2, 30);
  const s1 = await cdp.evalJS('window._jensState');
  assert(s1.yaw <= s0.yaw - 4, `Viewport drag turned right (yaw ${s0.yaw} -> ${s1.yaw})`);
  assert(s1.pitch >= s0.pitch + 2, `Viewport drag pitched up (pitch ${s0.pitch} -> ${s1.pitch})`);
  const hintHidden = await cdp.evalJS(`document.getElementById('look-hint').classList.contains('hidden')`);
  assert(hintHidden, 'Look hint auto-hid after first turn');

  // 3. Dedicated LOOK pad drag left -> turns camera left
  await cdp.hitDrag(lookR.cx, lookR.cy, lookR.cx - 32, lookR.cy, 2);
  const s2 = await cdp.evalJS('window._jensState');
  assert(s2.yaw >= s1.yaw + 4, `LOOK pad turned left (yaw ${s1.yaw} -> ${s2.yaw})`);

  // 4. WALK pad drag forward -> moves player across the bar floor
  await cdp.hitDrag(walkR.cx, walkR.cy, walkR.cx, walkR.cy - 32, 2);
  const s3 = await cdp.evalJS('window._jensState');
  const moved = Math.hypot(s3.px - s2.px, s3.pz - s2.pz);
  assert(moved >= 0.15, `WALK pad moved player (${moved.toFixed(2)}m)`);

  // 5. PILOT button cycles CoreUnit mercenary
  const crewR = await cdp.getRect('#btn-foot-crew');
  await cdp.hitTap(crewR.cx, crewR.cy, 1, false);
  const s4 = await cdp.evalJS('window._jensState');
  assert(s4.callsign !== s3.callsign, `PILOT button switched crew (${s3.callsign} -> ${s4.callsign})`);

  // 6. Utility Drawer + Credits modal (MIT & CC BY 4.0)
  const drwBtn = await cdp.getRect('#btn-drawer');
  await cdp.hitTap(drwBtn.cx, drwBtn.cy, 0, true);
  assert(await cdp.evalJS(`document.getElementById('util-drawer').classList.contains('open')`), 'Drawer opened');
  const credBtn = await cdp.getRect('#btn-credits');
  await cdp.hitTap(credBtn.cx, credBtn.cy, 0, true);
  const credTxt = await cdp.evalJS(`document.getElementById('modal-credits').textContent`);
  assert(credTxt.includes('MIT') && credTxt.includes('CC BY 4.0'), 'Credits modal shows MIT & CC BY 4.0');
  await cdp.evalJS(`document.querySelector('#modal-credits .modal-close').click()`);

  // 7. Pause -> Settings -> German (de) zero-overlap, Left-Handed Deck & Colorblind preset -> Reset -> Resume
  const pauseBtn = await cdp.getRect('#btn-pause');
  await cdp.hitTap(pauseBtn.cx, pauseBtn.cy, 0, true);
  await cdp.waitFor(`window._jensState.uiMode === 'paused'`, 6000, 'Lua paused via 5-bit web cmd');
  await cdp.evalJS(`document.getElementById('pm-settings').click()`);
  await cdp.evalJS(`document.querySelector('.tab-btn[data-tab="tab-gam"]').click()`);
  await cdp.evalJS(`document.getElementById('s-lang').click()`);
  await cdp.waitFor(`document.documentElement.lang === 'de'`, 4000, 'German i18n active');
  const deTitle = await cdp.evalJS(`document.getElementById('ttl-set').textContent`);
  assert(deTitle.toUpperCase().includes('OPTIONEN'), 'German localized Settings header: ' + deTitle);
  await cdp.evalJS(`document.querySelector('.tab-btn[data-tab="tab-ctl"]').click(); document.getElementById('s-lhand').click()`);
  assert(await cdp.evalJS(`document.body.classList.contains('left-handed')`), 'Left-handed deck active');
  await cdp.evalJS(`document.querySelector('.tab-btn[data-tab="tab-acc"]').click(); document.getElementById('s-cb').click()`);
  assert(await cdp.evalJS(`document.body.classList.contains('cb-deutan')`), 'Colorblind deutan preset active');
  // Close settings + verify zero overlap in German + Left-Handed portrait!
  await cdp.evalJS(`document.querySelector('#modal-settings .modal-close').click()`);
  assertNoOverlap([
    { ...(await cdp.getRect('#walk-pad')), name: '#walk-pad(DE)' },
    { ...(await cdp.getRect('#look-pad')), name: '#look-pad(DE)' },
    { ...(await cdp.getRect('.foot-cluster')), name: '.foot-cluster(DE)' },
  ]);
  // Reset back to English & Resume gameplay
  await cdp.evalJS(`document.getElementById('s-reset').click()`);
  await cdp.waitFor(`document.documentElement.lang === 'en'`, 4000, 'Reset back to English');
  await cdp.evalJS(`document.getElementById('pm-resume').click()`);
  await cdp.waitFor(`window._jensState.uiMode === 'playing'`, 6000, 'Lua resumed');

  // 8. CoreUnit Arena Setup Modal (6-bit ui_cmd_hi bus) -> Select Map 3 + Lance 3 + Bot Watch -> Deploy -> Verify Wave Telemetry -> Exit Arena!
  await cdp.hitTap(drwBtn.cx, drwBtn.cy, 0, true);
  const arBtn = await cdp.getRect('#btn-arena');
  await cdp.hitTap(arBtn.cx, arBtn.cy, 0, true);
  assert(await cdp.evalJS(`document.getElementById('modal-arena').classList.contains('open')`), 'Arena setup modal opened');
  await cdp.evalJS(`document.querySelector('.ar-map[data-ar-map="3"]').click()`);
  await cdp.evalJS(`document.querySelector('.ar-size[data-ar-size="3"]').click()`);
  await cdp.evalJS(`document.getElementById('ar-watch').click()`);
  await cdp.evalJS(`document.getElementById('ar-launch').click()`);
  await cdp.waitFor(`window._jensState.arena && window._jensState.arena.active && window._jensState.stage === 'mech_cockpit'`, 12000, 'Arena Mode launched via 6-bit cmd 32');
  const arState = await cdp.evalJS('window._jensState.arena');
  assert(arState.mapIdx === 3 && arState.squadSize === 3 && arState.botWatch === true && arState.wave === 1 && arState.foes >= 4,
    'Arena state matches selected Map 3 / Lance 3 / Bot Watch / Wave 1: ' + JSON.stringify(arState));
  const arTopR = await cdp.getRect('#topbar');
  assert(arTopR.h <= 46, `Arena portrait topbar single-row (${arTopR.h}px)`);
  const arPillTxt = await cdp.evalJS(`document.getElementById('arena-pill').textContent`);
  assert(arPillTxt.includes('W1/5'), 'Arena pill shows W1/5: ' + arPillTxt);
  await cdp.evalJS(`window._jensSendCmd(37)`);
  await cdp.waitFor(`window._jensState.stage === 'station' && (!window._jensState.arena || !window._jensState.arena.active)`, 10000, 'Exit Arena returned cleanly to station');

  console.log(`[UI PASS] Mobile Portrait Bar + CoreUnit Arena (390x844): drag-turn (${s0.yaw}->${s1.yaw}deg), LOOK-pad (${s1.yaw}->${s2.yaw}deg), WALK (${moved.toFixed(1)}m), PILOT (${s3.callsign}->${s4.callsign}), Pause/Settings/DE/LeftHand/Colorblind/Credits, Arena(Map3/Lance3/BotWatch/W1->Exit)`);
}

async function runLandscapeCombatTests(cdp, baseUrl) {
  await cdp.setViewport(844, 390, true);
  await cdp.goto(`${baseUrl}/index.html?touch=1&deck_demo=combat`);
  await cdp.waitFor(`window._jensState && window._jensState.stage === 'mech_cockpit' && window._jensState.startup === 3`, 25000, 'combat boot');

  // 1. Layout & zero-overlap checks in Landscape Mode 4 (including 360 Radar, Own-Mech Armor, Jets, Coolant, Warhead & Alpha/Chain toggle!)
  const topR = await cdp.getRect('#topbar');
  assert(topR.h <= 46, `Landscape topbar single-row (${topR.h}px)`);
  const ids = ['#obj-banner', '#comms-banner', '#tac-cluster', '#throttle-rail', '#btn-order', '#btn-jet', '#btn-align', '#btn-leg-l', '#btn-fmode', '#btn-ov', '#btn-eva', '#btn-coolant', '#btn-warhead', '#btn-nuke', '#btn-fire', '#paper-doll', '#btn-torso-l'];
  const rects = [];
  for (const id of ids) rects.push({ ...(await cdp.getRect(id)), name: id });
  assertNoOverlap(rects);
  const ownTxt = await cdp.evalJS(`document.getElementById('own-armor').textContent`);
  assert(ownTxt.includes('CT:') && ownTxt.includes('HD:'), 'Own-mech 8-zone armor visible: ' + ownTxt);

  // 1b. Alpha/Chain Fire mode, Squad Order, Jump-Jets & Warhead (FIS <-> EMP) toggles
  const fmR = await cdp.getRect('#btn-fmode');
  await cdp.hitTap(fmR.cx, fmR.cy, 1, false);
  await cdp.waitFor(`window._jensState.fireMode === 'chain'`, 6000, 'ALPHA -> CHAIN fire mode toggle');
  const ordR = await cdp.getRect('#btn-order');
  await cdp.hitTap(ordR.cx, ordR.cy, 1, false);
  await cdp.waitFor(`window._jensState.actSub === 'ORD:FOCUS'`, 6000, 'Squad order ESCORT -> FOCUS toggle');
  const whR = await cdp.getRect('#btn-warhead');
  await cdp.hitTap(whR.cx, whR.cy, 1, false);
  await cdp.waitFor(`window._jensState.nukeType === 'emp'`, 6000, 'FIS -> EMP warhead toggle');
  await cdp.waitFrames(2);
  await cdp.hitTap(whR.cx, whR.cy, 1, false);
  await cdp.waitFor(`window._jensState.nukeType === 'fission'`, 6000, 'EMP -> FIS warhead toggle');
  const jetR = await cdp.getRect('#btn-jet');
  await cdp.hitTap(jetR.cx, jetR.cy, 3, false);
  await cdp.waitFor(`window._jensState.jetFuel < 100`, 6000, 'Jump-Jet button burns thruster fuel');

  // 2. Real Chrome CDP touch swipe on cockpit viewport -> twists upper torso right
  const c0 = await cdp.evalJS('window._jensState');
  await cdp.cdpSwipe(300, 180, 480, 180, 2, 30);
  const c1 = await cdp.evalJS('window._jensState');
  assert(c1.torsoYaw <= c0.torsoYaw - 4, `Viewport swipe twisted torso (${c0.torsoYaw} -> ${c1.torsoYaw})`);

  // 3. Dedicated ◄ AIM button -> twists upper torso left
  const aimL = await cdp.getRect('#btn-torso-l');
  await cdp.hitTap(aimL.cx, aimL.cy, 2, false);
  const c2 = await cdp.evalJS('window._jensState');
  assert(c2.torsoYaw >= c1.torsoYaw + 3, `AIM button twisted torso left (${c1.torsoYaw} -> ${c2.torsoYaw})`);

  // 4. ALIGN TORSO -> snaps torso yaw to 0
  const alignR = await cdp.getRect('#btn-align');
  await cdp.hitTap(alignR.cx, alignR.cy, 1, false);
  const c3 = await cdp.evalJS('window._jensState');
  assert(Math.abs(c3.torsoYaw) <= 1, `ALIGN TORSO centered torso (${c3.torsoYaw})`);

  // 5. 5-notch THRTL rail detents
  for (const [stepV, exp] of [['3', 100], ['-1', -33], ['2', 66]]) {
    const r = await cdp.getRect(`.th-btn[data-th="${stepV}"]`);
    await cdp.hitTap(r.cx, r.cy, 1, false);
    const st = await cdp.evalJS('window._jensState');
    assert(st.thrPct === exp, `Throttle detent ${stepV} set ${exp}% (got ${st.thrPct}%)`);
  }

  // 6. LEGS rudder rotates decoupled leg heading
  const legBefore = (await cdp.evalJS('window._jensState')).legYaw;
  const legR = await cdp.getRect('#btn-leg-r');
  await cdp.hitTap(legR.cx, legR.cy, 2, false);
  const legAfter = (await cdp.evalJS('window._jensState')).legYaw;
  assert(Math.abs(legAfter - legBefore) >= 2, `LEGS rudder rotated heading (${legBefore} -> ${legAfter})`);

  // 7. 8-zone enemy Paper-Doll + NEXT target cycle
  for (const zn of ['HD', 'LA', 'RA']) {
    const zr = await cdp.getRect(`#paper-doll .z-btn[data-zone="${zn}"]`);
    await cdp.hitTap(zr.cx, zr.cy, 1, false);
    const st = await cdp.evalJS('window._jensState');
    assert(st.tgtZone === zn, `Paper-doll locked zone ${zn} (got ${st.tgtZone})`);
  }
  const tgt0 = (await cdp.evalJS('window._jensState')).tgtCall;
  const nxtR = await cdp.getRect('#btn-next-tgt');
  await cdp.hitTap(nxtR.cx, nxtR.cy, 1, false);
  const tgt1 = (await cdp.evalJS('window._jensState')).tgtCall;
  assert(tgt1 !== tgt0, `NEXT button cycled enemy target (${tgt0} -> ${tgt1})`);

  // 8. Independent OVR toggle + 1P/3P CAM toggle
  const ovR = await cdp.getRect('#btn-ov');
  await cdp.hitTap(ovR.cx, ovR.cy, 1, false);
  assert((await cdp.evalJS('window._jensState')).override === true, 'OVR latched ON');
  const camR = await cdp.getRect('#btn-cam');
  await cdp.hitTap(camR.cx, camR.cy, 0, true);
  assert((await cdp.evalJS('window._jensState')).extCam === true, '1P/3P CAM switched to 3P');
  await cdp.waitFrames(2);
  await cdp.hitTap(camR.cx, camR.cy, 0, true);
  assert((await cdp.evalJS('window._jensState')).extCam === false, '1P/3P CAM switched back to 1P');

  // 9. 2-tap hazard-guarded NUKE (tap 1 arms without firing, tap 2 fires & decrements ammo)
  const nukesBefore = (await cdp.evalJS('window._jensState')).nukes;
  const nukeR = await cdp.getRect('#btn-nuke');
  await cdp.hitTap(nukeR.cx, nukeR.cy, 1, false);
  const midNuke = await cdp.evalJS('window._jensState');
  assert(midNuke.nukeArmed === true && midNuke.nukes === nukesBefore, 'Tap 1 armed nuke lid without firing');
  await cdp.hitTap(nukeR.cx, nukeR.cy, 1, false);
  const afterNuke = await cdp.evalJS('window._jensState');
  assert(afterNuke.nukeArmed === false && afterNuke.nukes === nukesBefore - 1, `Tap 2 launched Mini-Nuke (${nukesBefore} -> ${afterNuke.nukes})`);

  // 10. FIRE button simultaneous aim-drag twists torso while firing
  const fBefore = await cdp.evalJS('window._jensState');
  const fireR = await cdp.getRect('#btn-fire');
  await cdp.hitDrag(fireR.cx, fireR.cy, fireR.cx + 42, fireR.cy, 2);
  const fAfter = await cdp.evalJS('window._jensState');
  assert(fAfter.torsoYaw !== fBefore.torsoYaw, `FIRE aim-drag shifted torso (${fBefore.torsoYaw} -> ${fAfter.torsoYaw})`);

  // 11. Dedicated EVA exits Mech and morphs deck back to Mode 1 On-Foot
  const evaR = await cdp.getRect('#btn-eva');
  await cdp.hitTap(evaR.cx, evaR.cy, 1, false);
  await cdp.waitFor(`window._jensState.stage === 'planet_eva' && document.getElementById('deck-foot').classList.contains('active')`, 10000, 'EVA morph to Mode 1');

  console.log(`[UI PASS] Mobile Landscape Combat (844x390): Radar+OwnArmor, ALPHA->CHAIN, swipe-torso, AIM, ALIGN, 5-notch THRTL, LEGS, Paper-Doll+NEXT, OVR, 1P/3P CAM, 2-tap NUKE (${nukesBefore}->${afterNuke.nukes}), FIRE aim-drag, EVA->Mode1`);
}

async function main() {
  const args = parseArgs(process.argv);
  const { proc, pageWsUrl } = await launchChrome(args.chrome);
  try {
    const cdp = await CDP.connect(pageWsUrl);
    await runPortraitBarTests(cdp, args.baseUrl);
    await runLandscapeCombatTests(cdp, args.baseUrl);
    assert(cdp.errors.length === 0, 'Zero console errors: ' + cdp.errors.join('; '));
    cdp.ws.close();
  } finally {
    try { process.kill(-proc.pid, 'SIGKILL'); } catch (_) { try { proc.kill('SIGKILL'); } catch (__) {} }
  }
  process.exit(0);
}

main().catch((err) => {
  console.error('[UI FAIL]', err.message || err);
  process.exit(1);
});
