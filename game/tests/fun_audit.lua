-- Quantitative Game Fun Evaluator Harness (Novice, Human-Proxy @ 200ms, Optimal, SpamBot)
local S = game.state
local A = game.api

local cur_ep = nil
local MAX_STEPS = 480 -- 32.0s staged march + duel at 15 Hz (4x 120-step chunks x 8 eps = 32 frames <= --max-frames 40)
local surface_ready = false

local function begin_episode(persona, seed)
    S.selected_planet = 1
    S.career.active_crew = 2 -- C6P
    S.dropship_landed = true
    if not surface_ready then
        A.build_planet_surface(S.solar.planets[1])
        A.enter_stage("mech_cockpit")
        A.update_planet_streaming(0.0, 38.0)
        surface_ready = true
    end
    -- Deterministic Tier-1 solo benchmark loadout (never depends on gitignored game/saves/ on disk!)
    local bench_career = { heatsink_lvl = 2, upgrades = { heatsinks = 2, armor = 1, gyro = 1, nukes = 1 } }
    local pm = A.create_mech_state(2, false, 0.0, 38.0, 0.0, S.data, 2, bench_career, 1)
    pm.startup_stage = 3
    S.squad[2] = pm
    for i = 1, 5 do if i ~= 2 then S.squad[i].alive = false end end
    local e_specs = { { -16.0, -115.0, "SAUCER" }, { 16.0, -124.0, "LOCUST" }, { -20.0, -206.0, "DREAD" } }
    S.enemies = {}
    for i = 1, #e_specs do
        S.enemies[i] = A.create_mech_state(i, true, e_specs[i][1], e_specs[i][2], 180.0, S.data, 0, nil, 1, e_specs[i][3])
    end
    for _, b in ipairs(S.beams or {}) do if b.ent then eng.scene.despawn(b.ent) end end
    for _, b in ipairs(S.plasma_bolts or {}) do if b.ent then eng.scene.despawn(b.ent) end end
    for _, m in ipairs(S.mortars or {}) do
        if m.ent then eng.scene.despawn(m.ent) end
        if m.ring_ent then eng.scene.despawn(m.ring_ent) end
    end
    S.beams, S.plasma_bolts, S.mortars, S.warheads, S.molten_zones = {}, {}, {}, {}, {}
    S.wind_x = 0.0
    eng.math.seed(seed)
    return {
        persona = persona,
        pm = pm,
        b_heat = 1.0,
        tot_foes = #S.enemies,
        actions_used = { primary = 0, nuke = 0, turn = 0, throttle = 0, override = 0, jet = 0, coolant = 0 },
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
    local dt = 1.0 / 15.0
    local pm = ep.pm
    local persona = ep.persona
    local actions_used = ep.actions_used
    for _ = 1, chunk_steps do
        if ep.done or ep.f >= MAX_STEPS then ep.done = true; break end
        ep.f = ep.f + 1
        local f = ep.f
        local cmd = { pocket = S.pk.planet }
        local want_fire, want_nuke, want_override, want_cool = false, false, false, false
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
        local in_mortar = false
        for mi = 1, #(S.mortars or {}) do
            local mr = S.mortars[mi]
            if eng.math.dist3(pm.x, 0, pm.z, mr.tx, 0, mr.tz) <= mr.rad + 2.5 then in_mortar = true; break end
        end

        if persona == "novice" then
            if f % 5 == 0 then
                local r = eng.math.rand()
                if r < 0.25 then cmd.throttle_up = true; actions_used.throttle = actions_used.throttle + 1
                elseif r < 0.50 then cmd.leg_turn = (r < 0.37) and -1.0 or 1.0; actions_used.turn = actions_used.turn + 1
                elseif r < 0.75 then want_fire = true
                else cmd.throttle_down = true; actions_used.throttle = actions_used.throttle + 1 end
            end
        elseif persona == "spam" then
            -- Degenerate SpamBot: stands still on the LZ apron, only mashes primary fire without advancing or aiming torso
            want_fire = true
        elseif persona == "human" then
            -- 200ms (3-frame @ 15Hz) human reaction buffer + canyon march + oblique strafe, Jump-Jets, Coolant & Nukes!
            if f % 3 == 0 then
                local strafe_off = (dist <= 95.0) and (((math.floor(f / 28) % 2 == 0) and 38.0 or -38.0)) or 0.0
                local target_leg_dy = ((desired_yaw + strafe_off - pm.leg_yaw + 540.0) % 360.0) - 180.0
                local want_torso = ((desired_yaw - pm.leg_yaw + 540.0) % 360.0) - 180.0
                table.insert(ep.delay_q, {
                    turn = eng.math.clamp(-target_leg_dy / 26.0, -1, 1),
                    tdyaw = eng.math.clamp(want_torso - pm.torso_yaw, -11.0, 11.0),
                    jet = in_mortar and (pm.jet_fuel > 25.0),
                    fire = (dist <= 122.0 and pm.heat < 84.0 and (f % 45) < 36),
                    nuke = (pm.nukes > 0 and dist <= 84.0 and pm.heat < 74.0 and f % 18 == 0),
                    cool = (pm.coolant > 0 and pm.heat >= 76.0),
                    thr_up = (pm.throttle_step < 3 and (dist > 52.0 or pm.throttle_step < 2) and (f % 9 == 0)),
                    thr_dn = (pm.throttle_step >= 3 and dist <= 48.0 and (f % 12 == 0)),
                    ov = (pm.heat > 80.0),
                    discrete = (f % 6 == 0),
                })
            end
            local act = ep.delay_q[1]
            if act then
                if #ep.delay_q > 1 then table.remove(ep.delay_q, 1) end
                cmd.leg_turn = act.turn
                cmd.torso_dyaw = act.tdyaw
                cmd.jet = act.jet
                if act.discrete then
                    act.discrete = false
                    if act.jet then actions_used.jet = actions_used.jet + 1 end
                    if math.abs(act.turn) > 0.20 then actions_used.turn = actions_used.turn + 1 end
                    if act.thr_up then cmd.throttle_up = true; actions_used.throttle = actions_used.throttle + 1 end
                    if act.thr_dn then cmd.throttle_down = true; actions_used.throttle = actions_used.throttle + 1 end
                end
                want_fire = act.fire
                want_nuke = act.nuke
                want_cool = act.cool
                want_override = act.ov
            end
        elseif persona == "optimal" then
            -- Oracle bot: advances cleanly, Jump-Jets/sidesteps mortar rings, aims inside ±18° cone, Coolant + Nuke discipline!
            local dodge_off = in_mortar and 72.0 or ((dist <= 22.0 and tgt.archetype == "LOCUST") and 110.0 or 0.0)
            if in_mortar and pm.jet_fuel > 20.0 then cmd.jet = true; if f % 6 == 0 then actions_used.jet = actions_used.jet + 1 end end
            local ody = ((desired_yaw + dodge_off - pm.leg_yaw + 540.0) % 360.0) - 180.0
            cmd.leg_turn = eng.math.clamp(-ody / 20.0, -1, 1)
            local want_torso = ((desired_yaw - pm.leg_yaw + 540.0) % 360.0) - 180.0
            cmd.torso_dyaw = eng.math.clamp(want_torso - pm.torso_yaw, -15.0, 15.0)
            if f % 6 == 0 and math.abs(cmd.leg_turn) > 0.1 then actions_used.turn = actions_used.turn + 1 end
            if dist > 30.0 and pm.throttle_step < 3 then cmd.throttle_up = true; actions_used.throttle = actions_used.throttle + 1 end
            if dist < 20.0 and pm.throttle_step > 1 then cmd.throttle_down = true; actions_used.throttle = actions_used.throttle + 1 end
            want_cool = (pm.coolant > 0 and pm.heat >= 78.0)
            want_nuke = (dist <= 112.0 and pm.nukes > 0 and pm.nuke_cd <= 0.0 and pm.heat < 74.0)
            want_fire = (dist <= 124.0 and pm.fire_cd <= 0.0 and pm.heat < 88.0)
            if pm.heat > 92.0 then want_override = true end
        end

        if want_cool and A.use_coolant_flush(pm) then actions_used.coolant = actions_used.coolant + 1 end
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

        if f % 15 == 0 then
            local alive_e = 0
            for i = 1, #S.enemies do if S.enemies[i].alive then alive_e = alive_e + 1 end end
            local hp_frac = (pm.zones.CT.a + pm.zones.CT.i) / (pm.zones.CT.max_a + pm.zones.CT.max_i)
            ep.tensions[#ep.tensions + 1] = 0.4 * (alive_e / math.max(1, ep.tot_foes)) + 0.3 * (pm.heat / 100.0) + 0.3 * (1.0 - hp_frac)
        end
    end
end

local results = {}
local personas = { "novice", "human", "optimal", "spam" }
local N_EP = 2
local accum = {}
for _, p in ipairs(personas) do
    accum[p] = { sum_w = 0, wins = 0, nm = 0, tot_in = 0, acc_in = 0, acts = { primary = 0, nuke = 0, turn = 0, throttle = 0, override = 0, jet = 0, coolant = 0 }, tens = {} }
end

local ep_idx = 1

function playtest_frame(_)
    if not surface_ready then
        S.selected_planet = 1
        S.career.active_crew = 2
        S.dropship_landed = true
        A.build_planet_surface(S.solar.planets[1])
        A.enter_stage("mech_cockpit")
        A.update_planet_streaming(0.0, 38.0)
        surface_ready = true
        return
    end
    local total = #personas * N_EP
    if ep_idx <= total then
        if not cur_ep then
            local pi = math.floor((ep_idx - 1) / N_EP) + 1
            local rep = ((ep_idx - 1) % N_EP) + 1
            cur_ep = begin_episode(personas[pi], 1000 + rep * 37)
        end
        step_episode_chunk(cur_ep, 120)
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
