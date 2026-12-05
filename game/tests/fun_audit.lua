-- Quantitative Game Fun Evaluator Harness (Novice, Human-Proxy @ 200ms, Optimal, SpamBot)
local S = game.state
local A = game.api

local cur_ep = nil
local MAX_STEPS = 750 -- 37.5s staged march + duel at 20 Hz (3x 250-step chunks -> 36 frames <= --max-frames 40)

local function begin_episode(persona, seed)
    S.selected_planet = 1
    S.career.active_crew = 2 -- C6P
    S.dropship_landed = true
    if not S.enemies or #S.enemies == 0 then
        A.build_planet_surface(S.solar.planets[1])
    end
    A.enter_stage("mech_cockpit")
    -- Deterministic Tier-1 solo benchmark loadout (never depends on gitignored game/saves/ on disk!)
    local bench_career = { heatsink_lvl = 1, upgrades = { heatsinks = 1, armor = 1, gyro = 1, nukes = 1 } }
    local pm = A.create_mech_state(2, false, 0.0, 38.0, 0.0, S.data, 1, bench_career, 1)
    pm.startup_stage = 3
    S.squad[2] = pm
    for i = 1, 5 do if i ~= 2 then S.squad[i].alive = false end end
    local e_specs = { { -16.0, -115.0, "SAUCER" }, { 16.0, -124.0, "SAUCER" }, { -20.0, -208.0, "DREAD" } }
    S.enemies = {}
    for i = 1, #e_specs do
        S.enemies[i] = A.create_mech_state(i, true, e_specs[i][1], e_specs[i][2], 180.0, S.data, 0, nil, 1, e_specs[i][3])
    end
    for _, b in ipairs(S.plasma_bolts or {}) do if b.ent then eng.scene.despawn(b.ent) end end
    for _, m in ipairs(S.mortars or {}) do
        if m.ent then eng.scene.despawn(m.ent) end
        if m.ring_ent then eng.scene.despawn(m.ring_ent) end
    end
    S.plasma_bolts, S.mortars, S.warheads = {}, {}, {}
    A.update_planet_streaming(0.0, 38.0)
    eng.math.seed(seed)
    return {
        persona = persona,
        pm = pm,
        b_heat = 1.0,
        tot_foes = #S.enemies,
        actions_used = { primary = 0, nuke = 0, turn = 0, throttle = 0, override = 0 },
        inputs_total = 0,
        inputs_accepted = 0,
        tensions = {},
        near_misses = 0,
        delay_q = {},
        won = false,
        done = false,
        f = 0,
    }
end

local function step_episode_chunk(ep, chunk_steps)
    local dt = 1.0 / 20.0
    local pm = ep.pm
    local persona = ep.persona
    local actions_used = ep.actions_used
    for _ = 1, chunk_steps do
        if ep.done or ep.f >= MAX_STEPS then ep.done = true; break end
        ep.f = ep.f + 1
        local f = ep.f
        local cmd = { pocket = S.pk.planet }
        local want_fire, want_nuke, want_override = false, false, false
        local tgt, best_d = nil, 1e9
        for i = 1, #S.enemies do
            local em = S.enemies[i]
            if em.alive then
                local d = eng.math.dist3(pm.x, 0, pm.z, em.x, 0, em.z)
                if d < best_d then best_d = d; tgt = em end
            end
        end
        if not tgt then ep.won = true; ep.done = true; break end
        if not pm.alive then ep.done = true; break end

        local dist = best_d
        local desired_yaw = math.atan2(-(tgt.x - pm.x), -(tgt.z - pm.z)) * (180.0 / math.pi)
        local dy = ((desired_yaw - pm.leg_yaw + 540.0) % 360.0) - 180.0

        if persona == "novice" then
            if f % 6 == 0 then
                local r = eng.math.rand()
                if r < 0.25 then cmd.throttle_up = true; actions_used.throttle = actions_used.throttle + 1
                elseif r < 0.50 then cmd.leg_turn = (r < 0.37) and -1.0 or 1.0; actions_used.turn = actions_used.turn + 1
                elseif r < 0.75 then want_fire = true
                else cmd.throttle_down = true; actions_used.throttle = actions_used.throttle + 1 end
            end
        elseif persona == "spam" then
            -- Degenerate SpamBot: stands still on the LZ apron, only mashes primary fire without advancing or managing heat
            want_fire = true
        elseif persona == "human" then
            -- 200ms (4-frame @ 20Hz) human reaction buffer + canyon march + oblique strafe, throttle modulation & heat/nuke cadence
            if f % 4 == 0 then
                local strafe_off = (dist <= 95.0) and (((math.floor(f / 36) % 2 == 0) and 40.0 or -40.0)) or 0.0
                local target_leg_dy = ((desired_yaw + strafe_off - pm.leg_yaw + 540.0) % 360.0) - 180.0
                local want_torso = ((desired_yaw - pm.leg_yaw + 540.0) % 360.0) - 180.0
                table.insert(ep.delay_q, {
                    turn = eng.math.clamp(-target_leg_dy / 28.0, -1, 1),
                    tdyaw = eng.math.clamp(want_torso - pm.torso_yaw, -8.0, 8.0),
                    fire = (dist <= 122.0 and pm.heat < 82.0 and (f % 60) < 48),
                    nuke = (pm.nukes > 0 and dist <= 82.0 and pm.heat < 74.0 and f % 24 == 0),
                    thr_up = (pm.throttle_step < 3 and (dist > 52.0 or pm.throttle_step < 2) and (f % 12 == 0)),
                    thr_dn = (pm.throttle_step >= 3 and dist <= 48.0 and (f % 16 == 0)),
                    ov = (pm.heat > 78.0),
                    discrete = (f % 8 == 0),
                })
            end
            local act = ep.delay_q[1]
            if act then
                if #ep.delay_q > 1 then table.remove(ep.delay_q, 1) end
                cmd.leg_turn = act.turn
                cmd.torso_dyaw = act.tdyaw
                if act.discrete then
                    act.discrete = false
                    if math.abs(act.turn) > 0.20 then actions_used.turn = actions_used.turn + 1 end
                    if act.thr_up then cmd.throttle_up = true; actions_used.throttle = actions_used.throttle + 1 end
                    if act.thr_dn then cmd.throttle_down = true; actions_used.throttle = actions_used.throttle + 1 end
                end
                want_fire = act.fire
                want_nuke = act.nuke
                want_override = act.ov
            end
        elseif persona == "optimal" then
            -- Oracle bot: advances cleanly, sidesteps mortar danger rings, optimal nuke + CT focus + heat discipline
            local dodge_off = 0.0
            for mi = 1, #(S.mortars or {}) do
                local mr = S.mortars[mi]
                if eng.math.dist3(pm.x, 0, pm.z, mr.tx, 0, mr.tz) <= mr.rad + 2.5 then dodge_off = 72.0; break end
            end
            local ody = ((desired_yaw + dodge_off - pm.leg_yaw + 540.0) % 360.0) - 180.0
            cmd.leg_turn = eng.math.clamp(-ody / 22.0, -1, 1)
            local want_torso = ((desired_yaw - pm.leg_yaw + 540.0) % 360.0) - 180.0
            cmd.torso_dyaw = eng.math.clamp(want_torso - pm.torso_yaw, -10.0, 10.0)
            if f % 8 == 0 and math.abs(cmd.leg_turn) > 0.1 then actions_used.turn = actions_used.turn + 1 end
            if dist > 30.0 and pm.throttle_step < 3 then cmd.throttle_up = true; actions_used.throttle = actions_used.throttle + 1 end
            if dist < 20.0 and pm.throttle_step > 1 then cmd.throttle_down = true; actions_used.throttle = actions_used.throttle + 1 end
            want_nuke = (dist <= 112.0 and pm.nukes > 0 and pm.nuke_cd <= 0.0 and pm.heat < 74.0)
            want_fire = (dist <= 124.0 and pm.fire_cd <= 0.0 and pm.heat < 88.0)
            if pm.heat > 92.0 then want_override = true end
        end

        if want_override and not pm.override then pm.override = true; actions_used.override = actions_used.override + 1 end
        local before_nm = S.fun.near_misses
        A.step_mech_sim(pm, dt, cmd, ep.b_heat, false)
        A.step_projectiles(dt)
        if want_nuke then
            ep.inputs_total = ep.inputs_total + 1
            if A.fire_mech_nuke(pm, tgt.x, tgt.z, S.pk.planet, true) then
                ep.inputs_accepted = ep.inputs_accepted + 1
                actions_used.nuke = actions_used.nuke + 1
            end
        end
        if want_fire then
            ep.inputs_total = ep.inputs_total + 1
            local zone = (persona == "optimal" or tgt.zones.LA.lost) and "CT" or ((f % 3 == 0) and "LA" or "CT")
            if A.fire_mech_primary(pm, tgt, zone, S.pk.planet) then
                ep.inputs_accepted = ep.inputs_accepted + 1
                actions_used.primary = actions_used.primary + 1
            end
        end

        for i = 1, #S.enemies do
            local em = S.enemies[i]
            if em.alive then A.step_enemy_mech(em, pm, dt, ep.b_heat, S.pk.planet, true) end
        end
        ep.near_misses = ep.near_misses + (S.fun.near_misses - before_nm)

        if f % 20 == 0 then
            local alive_e = 0
            for i = 1, #S.enemies do if S.enemies[i].alive then alive_e = alive_e + 1 end end
            local hp_frac = (pm.zones.CT.a + pm.zones.CT.i) / (pm.zones.CT.max_a + pm.zones.CT.max_i)
            ep.tensions[#ep.tensions + 1] = 0.4 * (alive_e / math.max(1, ep.tot_foes)) + 0.3 * (pm.heat / 100.0) + 0.3 * (1.0 - hp_frac)
        end
    end
end

local results = {}
local personas = { "novice", "human", "optimal", "spam" }
local N_EP = 3
local accum = {}
for _, p in ipairs(personas) do
    accum[p] = { sum_w = 0, wins = 0, nm = 0, tot_in = 0, acc_in = 0, acts = { primary = 0, nuke = 0, turn = 0, throttle = 0, override = 0 }, tens = {} }
end

local ep_idx = 1

function playtest_frame(_)
    local total = #personas * N_EP
    if ep_idx <= total then
        if not cur_ep then
            local pi = math.floor((ep_idx - 1) / N_EP) + 1
            local rep = ((ep_idx - 1) % N_EP) + 1
            cur_ep = begin_episode(personas[pi], 1000 + rep * 37)
        end
        step_episode_chunk(cur_ep, 250)
        if cur_ep.done or cur_ep.f >= MAX_STEPS then
            local alive_e = 0
            for i = 1, #S.enemies do if S.enemies[i].alive then alive_e = alive_e + 1 end end
            local progress = cur_ep.won and 1.0 or ((cur_ep.tot_foes - alive_e) / math.max(1, cur_ep.tot_foes)) * 0.65
            local ac = accum[cur_ep.persona]
            ac.sum_w = ac.sum_w + progress
            if cur_ep.won then ac.wins = ac.wins + 1 end
            ac.nm = ac.nm + cur_ep.near_misses
            ac.tot_in = ac.tot_in + cur_ep.inputs_total
            ac.acc_in = ac.acc_in + cur_ep.inputs_accepted
            for k, v in pairs(cur_ep.actions_used) do ac.acts[k] = ac.acts[k] + v end
            for i = 1, #cur_ep.tensions do ac.tens[#ac.tens + 1] = cur_ep.tensions[i] end
            cur_ep = nil
            ep_idx = ep_idx + 1
        end
    else
        for _, p in ipairs(personas) do
            local ac = accum[p]
            results[p] = { w = ac.sum_w / N_EP, wins = ac.wins / N_EP, nm = ac.nm / N_EP, acc = (ac.tot_in > 0) and (ac.acc_in / ac.tot_in) or 1.0, acts = ac.acts, tens = ac.tens }
        end
        S.playtest_done = true
    end
end

function playtest_verify()
    local r_n, r_h, r_o, r_s = results.novice, results.human, results.optimal, results.spam
    local skill_gap = r_o.w - r_n.w
    -- Strategic entropy across human voluntary combat tools
    local tot_a = 0
    for _, v in pairs(r_h.acts) do tot_a = tot_a + v end
    local H, K = 0.0, 0
    for _, v in pairs(r_h.acts) do
        if v > 0 then K = K + 1; local p = v / tot_a; H = H - p * math.log(p) end
    end
    local h_norm = (K > 1) and (H / math.log(K)) or 0.0
    -- Tension CV
    local mu = 0.0
    for i = 1, #r_h.tens do mu = mu + r_h.tens[i] end
    mu = mu / math.max(1, #r_h.tens)
    local var = 0.0
    for i = 1, #r_h.tens do var = var + (r_h.tens[i] - mu) ^ 2 end
    local cv = (mu > 0.001) and (math.sqrt(var / math.max(1, #r_h.tens)) / mu) or 0.0

    eng.log.info(string.format("FUN_AUDIT | Novice=%.2f Human=%.2f Optimal=%.2f Spam=%.2f | SkillGap=%.2f | H_norm=%.2f | TensionCV=%.2f | NearMiss=%.1f/ep",
        r_n.w, r_h.w, r_o.w, r_s.w, skill_gap, h_norm, cv, r_h.nm))
    eng.test.assert_true(eng, r_o.w >= 0.75, "Optimal bot must win reliably (>=0.75), got " .. tostring(r_o.w))
    eng.test.assert_true(eng, r_n.w <= 0.45, "Novice random bot must not trivialize combat (<=0.45), got " .. tostring(r_n.w))
    eng.test.assert_true(eng, r_s.w <= 0.35, "Stationary SpamBot must fail against staged range & maneuvering foes (<=0.35), got " .. tostring(r_s.w))
    eng.test.assert_true(eng, skill_gap >= 0.50, "Clear skill gap required (>=0.50), got " .. tostring(skill_gap))
    eng.test.assert_true(eng, h_norm >= 0.55, "Meaningful choice entropy required (>=0.55), got " .. tostring(h_norm))
    eng.test.assert_true(eng, r_h.nm > 0.0, "Traveling plasma bolts & mortar rings must produce dodge near-misses (>0), got " .. tostring(r_h.nm))
end
