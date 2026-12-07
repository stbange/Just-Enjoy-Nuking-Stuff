-- Deterministic Bot-vs-Bot Arena Wave Balance Simulator (runs 840+ full 5-wave matches!)
-- Uses the real game/scripts/main.lua combat math, enemy AI, CoreUnit bot pilots,
-- plus faithful 3D AABB raycast cover and 2D circle-vs-AABB wall sliding against S.arena.obstacles.
local bit = require("bit")

local rng_state = 1234567
local function det_rand()
    local x = rng_state
    if x == 0 then x = 2463534242 end
    x = bit.bxor(x, bit.lshift(x, 13))
    x = bit.bxor(x, bit.rshift(x, 17))
    x = bit.bxor(x, bit.lshift(x, 5))
    rng_state = x
    return (bit.band(x, 0x7fffffff)) / 2147483648.0
end

local function ray_aabb(ox, oy, oz, dx, dy, dz, max_d, b)
    local tmin, tmax = 0.0, max_d
    local function slab(o, d, b0, b1)
        if math.abs(d) < 1e-6 then
            return o >= b0 and o <= b1
        end
        local inv = 1.0 / d
        local t0, t1 = (b0 - o) * inv, (b1 - o) * inv
        if t0 > t1 then t0, t1 = t1, t0 end
        if t0 > tmin then tmin = t0 end
        if t1 < tmax then tmax = t1 end
        return tmin <= tmax
    end
    if not slab(ox, dx, b.x0, b.x1) then return nil end
    if not slab(oy, dy, b.y0, b.y1) then return nil end
    if not slab(oz, dz, b.z0, b.z1) then return nil end
    if tmin >= 0.0 and tmin <= max_d then return tmin end
    return nil
end

local function slide_aabb(x, z, dx, dz, rad, obs)
    local nx, nz = x + dx, z + dz
    for i = 1, #(obs or {}) do
        local b = obs[i]
        local cx = math.max(b.x0, math.min(nx, b.x1))
        local cz = math.max(b.z0, math.min(nz, b.z1))
        local vx, vz = nx - cx, nz - cz
        local d2 = vx * vx + vz * vz
        if d2 < rad * rad then
            if d2 > 1e-6 then
                local d = math.sqrt(d2)
                local push = rad - d
                nx = nx + (vx / d) * push
                nz = nz + (vz / d) * push
            else
                local dl = math.abs(nx - b.x0)
                local dr = math.abs(b.x1 - nx)
                local dt = math.abs(nz - b.z0)
                local db = math.abs(b.z1 - nz)
                local m = math.min(dl, dr, dt, db)
                if m == dl then nx = b.x0 - rad
                elseif m == dr then nx = b.x1 + rad
                elseif m == dt then nz = b.z0 - rad
                else nz = b.z1 + rad end
            end
        end
    end
    return nx, nz
end

local next_ent = 1
eng = {
    log = { info = function() end, warn = function() end, error = function(m) io.stderr:write("[ERR] " .. tostring(m) .. "\n") end },
    math = {
        seed = function(s) rng_state = (math.floor(s or 42) % 2147483647) + 1 end,
        rand = det_rand,
        range = function(a, b) return a + (b - a) * det_rand() end,
        clamp = function(x, a, b) return math.max(a, math.min(b, x)) end,
        dist3 = function(x1, y1, z1, x2, y2, z2)
            local dx, dy, dz = x2 - x1, y2 - y1, z2 - z1
            return math.sqrt(dx * dx + dy * dy + dz * dz)
        end,
    },
    input = {
        down = function() return false end, pressed = function() return false end,
        player_pressed = function() return false end, set_mouse_lock = function() return true end,
        mouse_delta = function() return 0, 0 end, gamepad_count = function() return 0 end,
        player_has_gamepad = function() return false end, player_move = function() return 0, 0 end,
        player_look = function() return 0, 0 end,
    },
    xr = { set_mode = function() end, is_active = function() return false end },
    scene = {
        spawn = function() next_ent = next_ent + 1; return next_ent end,
        despawn = function() return true end,
        set_pocket = function() end, get_pocket = function() return 0 end, set_parent = function() end,
        set_pos = function() end, get_pos = function() return 0, 0, 0 end,
        set_rot_deg = function() end, set_scale = function() end, set_mesh = function() end,
        register_pocket = (function()
            local m, n = { world = 0 }, 0
            return function(name) if not m[name] then n = n + 1; m[name] = n end; return m[name] end
        end)(),
    },
    camera = { set = function() end, look_at = function() end, set_split = function() end, look_at_view = function() end, fps_steer = function(y, p) return y, p, 0, 0 end },
    render = {
        set_pipeline = function() end, set_retro = function() end, set_sky_fx = function() end,
        set_parallax = function() end, set_water = function() end, water_height = function() return -10.0, false end,
        add_light = function() return 1 end, set_light = function() end, draw_sprite = function() end,
    },
    asset = {
        box = function() return 1 end, sphere = function() return 2 end, cylinder = function() return 3 end,
        load_texture = function() return 10 end, load_mesh = function() return 11 end, voxel_ascii = function() return 4, 1 end,
    },
    portal = { link = function() return 1 end, sync_kinematics = function() end },
    physics = {
        add_body = function() return 1 end, apply_impulse = function() return true end,
        blast = function() return 1 end, fracture_voxel = function() return { 1 } end,
        set_gravity = function() end, set_fluid = function() end, set_wind = function() end,
        slide_move = function(_, x, _, z, dx, dz, rad)
            local obs = game and game.state and game.state.arena and game.state.arena.obstacles
            return slide_aabb(x, z, dx, dz, rad or 2.2, obs)
        end,
        raycast = function(_, ox, oy, oz, dx, dy, dz, max_d)
            local obs = game and game.state and game.state.arena and game.state.arena.obstacles
            if not obs then return nil end
            local best_t = nil
            for i = 1, #obs do
                local t = ray_aabb(ox, oy, oz, dx, dy, dz, max_d, obs[i])
                if t and (not best_t or t < best_t) then best_t = t end
            end
            if best_t then
                return { distance = best_t, point = { ox + dx * best_t, oy + dy * best_t, oz + dz * best_t } }
            end
            return nil
        end,
    },
    procgen = { texture = function() return 5 end, planet = function() return 6 end, person = function() return {} end },
    particles = { create = function() return 1 end, set_pos = function() end, burst = function() return 0 end },
    audio = { synth = function() return 1 end, play = function() return 1 end },
    sim = {
        init = function() end, fill_box = function() end, build_mesh = function() return 7 end,
        set_temp = function() end, ignite = function() end, step = function() end,
        set_wind = function() end, rain = function() end,
    },
    gen = {
        star_system = function(o)
            local ps = {}
            for i = 1, 6 do ps[i] = { seed = (o.seed or 1) + i * 17, name = "P" .. i, kind = "desert", gravity_g = 1.0 } end
            return { name = "SimSys", planets = ps }
        end,
        seed_derive = function(s, _, i) return (s or 1) * 31 + (i or 1) end,
        seed_coord = function(s, _, x, y, z) return math.abs((s or 1) * 131 + (x or 0) * 17 + (y or 0) * 31 + (z or 0) * 53) end,
        planet = function() return { radius_km = 5200 } end,
        spawn_flora = function() return { entity = 99 } end,
    },
    fx = {
        material = function() return {} end, sky = function() end, water = function() end,
        spawn = function() return 1 end,
    },
    space = {
        create_pocket_building = function() return { exterior = 1, door_ext = 2, door_int = 3 } end,
        create_steerable_vehicle = function() return { entity = 1, win_ext = 2, win_int = 3 } end,
    },
    save = { write = function() return true end, read = function() return nil end },
    i18n = { set_lang = function() end, t = function(k) return tostring(k) end },
    ui = { label = function() end },
    mod = { emit = function() end },
    net = { is_server = function() return false end, launch_url = function() return nil end, send = function() end },
    time = { now = function() return 0.0 end },
}
eng.mp = dofile("engine/lua/eng/mp.lua")
eng.fun = dofile("engine/lua/eng/fun.lua")
game = { state = {}, api = {} }

dofile("game/scripts/main.lua")
init()

local S = game.state
local A = game.api
S.settings.difficulty = "mercenary"
S.settings.assist_heat = false
S.settings.assist_dmg = false

local DT = 1.0 / 15.0
local MAX_SIM_T = 240.0 -- 240s max per 5-wave arena battle

local function run_match(map_idx, crew_idx, squad_size, bot_skill, seed, extra)
    extra = extra or {}
    S.t = 0.0
    A.build_arena_map({
        map_idx = map_idx,
        crew_idx = crew_idx,
        squad_size = squad_size,
        bot_watch = true,
        bot_skill = bot_skill,
        seed = seed,
        skip_vis = true,
        waves = extra.waves,
        role_doctrine = extra.role_doctrine,
    })
    local ar = S.arena
    local steps = math.floor((extra.max_t or MAX_SIM_T) / DT)
    local wave_losses = {}
    local last_w = ar.wave
    for _ = 1, steps do
        if ar.result then break end
        A.step_arena_sim(DT, true)
        if ar.wave > last_w then
            wave_losses[last_w] = ar.ally_losses or 0
            last_w = ar.wave
        end
    end
    wave_losses[ar.wave] = ar.ally_losses or 0
    local alive_allies = 0
    local ct_pct_sum = 0.0
    for i = 1, 5 do
        local m = S.squad[i]
        if m and m.alive then
            alive_allies = alive_allies + 1
            ct_pct_sum = ct_pct_sum + (m.zones.CT.a + m.zones.CT.i) / math.max(1.0, m.zones.CT.max_a + m.zones.CT.max_i)
        end
    end
    local rs = ar.role_stats or {}
    return {
        won = (ar.result == "win"),
        wave = ar.wave,
        max_waves = ar.max_waves,
        time = ar.time,
        score = ar.score,
        kills = ar.kills,
        losses = ar.ally_losses or (squad_size - alive_allies),
        alive = alive_allies,
        ct_pct = (alive_allies > 0) and (ct_pct_sum / alive_allies) or 0.0,
        wave_losses = wave_losses,
        death_order = ar.death_order or {},
        heals = rs.heals or 0,
        hp_healed = rs.hp_healed or 0,
        combos = rs.combos or 0,
        marks = rs.marks or 0,
        nukes_c6p = rs.nukes_c6p or 0,
        snipes = rs.snipes or 0,
        peels = rs.peels or 0,
        overheats = rs.overheats or 0,
    }
end

local maps = S.data.arena_maps
local crew_names = { "XRAY", "C6P", "DRDOOM", "BLOODMAKER", "FOENX" }

if _G.ARENA_SIM_STRESS then
    local t0 = os.clock()
    local total_runs = 0

    -- Build 12-Wave Full-Team Escalation Gauntlet (Standard W1..W5 + Super-Escalated W6..W12!)
    local stress_waves = {}
    for i = 1, #S.data.arena_waves do
        local w = S.data.arena_waves[i]
        local nw = {}
        for k, v in pairs(w) do nw[k] = v end
        if i == 5 then
            nw.resupply = { heal = 44.0, coolant = 2, nukes = 1, silos = true }
        end
        stress_waves[i] = nw
    end
    local super_defs = {
        { label = "W6: Executive Counter-Strike", squad = { "SHADOW", "SHADOW", "DREAD", "DREAD", "OVERLORD" }, reinforce_squad = { "LOCUST", "SHADOW", "DREAD", "DREAD" }, hp_scale = 1.18, dmg_scale = 1.18, pylons = 3, pylon_hp = 110, resupply = { heal = 42, coolant = 2, nukes = 1, silos = true } },
        { label = "W7: Twin-Overlord Hammer",     squad = { "SHADOW", "DREAD", "DREAD", "OVERLORD", "OVERLORD" }, reinforce_squad = { "LOCUST", "SHADOW", "DREAD", "DREAD" }, hp_scale = 1.32, dmg_scale = 1.30, pylons = 3, pylon_hp = 130, resupply = { heal = 42, coolant = 2, nukes = 1, silos = true } },
        { label = "W8: Apex Kill-Team (3 Boss)",  squad = { "LOCUST", "SHADOW", "DREAD", "OVERLORD", "OVERLORD" }, reinforce_squad = { "SHADOW", "SHADOW", "DREAD", "DREAD", "OVERLORD" }, hp_scale = 1.48, dmg_scale = 1.44, pylons = 3, pylon_hp = 150, resupply = { heal = 42, coolant = 2, nukes = 1, silos = true } },
        { label = "W9: Iron Curtain (4 Boss)",    squad = { "SHADOW", "SHADOW", "DREAD", "OVERLORD", "OVERLORD" }, reinforce_squad = { "LOCUST", "SHADOW", "DREAD", "DREAD", "OVERLORD", "OVERLORD" }, hp_scale = 1.68, dmg_scale = 1.62, pylons = 3, pylon_hp = 175, resupply = { heal = 42, coolant = 2, nukes = 1, silos = true } },
        { label = "W10: Boardroom Extinction",    squad = { "SHADOW", "DREAD", "OVERLORD", "OVERLORD", "OVERLORD" }, reinforce_squad = { "SHADOW", "DREAD", "DREAD", "OVERLORD", "OVERLORD", "OVERLORD" }, hp_scale = 1.92, dmg_scale = 1.82, pylons = 3, pylon_hp = 200, resupply = { heal = 42, coolant = 2, nukes = 1, silos = true } },
        { label = "W11: Omega Liquidation",       squad = { "SHADOW", "OVERLORD", "OVERLORD", "OVERLORD", "OVERLORD" }, reinforce_squad = { "SHADOW", "DREAD", "OVERLORD", "OVERLORD", "OVERLORD", "OVERLORD" }, hp_scale = 2.20, dmg_scale = 2.05, pylons = 3, pylon_hp = 230, resupply = { heal = 42, coolant = 2, nukes = 1, silos = true } },
        { label = "W12: Apocalypse (11 Bosses)",  squad = { "OVERLORD", "OVERLORD", "OVERLORD", "OVERLORD", "OVERLORD" }, reinforce_squad = { "OVERLORD", "OVERLORD", "OVERLORD", "OVERLORD", "OVERLORD", "OVERLORD" }, hp_scale = 2.55, dmg_scale = 2.35, pylons = 3, pylon_hp = 260, resupply = { heal = 0, coolant = 0, nukes = 0, silos = false } },
    }
    for i = 1, #super_defs do stress_waves[#stress_waves + 1] = super_defs[i] end

    -- [A] Role Doctrine Synergy Ablation (160 matches: 40/condition across all 4 maps x 2 skills on Standard W1..W5)
    print("\n================ FULL COREUNIT (ALL 5 MECHS) ROLE DOCTRINE & BREAKING-POINT REPORT ================")
    print("\n[A] ROLE DOCTRINE VERIFICATION & SYNERGY ABLATION (Standard 5-Wave Full Squad, 40 matches each)")
    for _, sk in ipairs({ "human", "ace" }) do
        for _, role_on in ipairs({ true, false }) do
            local n, wins, losses, heals, hp_h, combos, marks, nukes, snipes, peels, ovh = 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0
            local brk3 = 0
            for mi = 1, #maps do
                for rep = 1, 10 do
                    local r = run_match(mi, 1, 5, sk, 71000 + mi * 311 + rep * 29, { role_doctrine = role_on })
                    total_runs = total_runs + 1
                    n = n + 1
                    if r.won then wins = wins + 1 end
                    losses = losses + r.losses
                    if r.losses >= 3 then brk3 = brk3 + 1 end
                    heals = heals + r.heals; hp_h = hp_h + r.hp_healed
                    combos = combos + r.combos; marks = marks + r.marks
                    nukes = nukes + r.nukes_c6p; snipes = snipes + r.snipes
                    peels = peels + r.peels; ovh = ovh + r.overheats
                end
            end
            print(string.format("  %-5s | Roles=%-3s | Win=%5.1f%% | AvgDown=%.2f/5 | >=3Down=%5.1f%% | FOENX Heals=%.1f (+%.0f HP) | XRAY Combos=%.1f Marks=%.0f | BLOOD Peels=%.1f Ovh=%.1f | DRDOOM Snipes=%.1f | C6P Nukes=%.1f",
                sk, role_on and "ON" or "OFF", 100.0 * wins / n, losses / n, 100.0 * brk3 / n,
                heals / n, hp_h / n, combos / n, marks / n, peels / n, ovh / n, snipes / n, nukes / n))
        end
    end

    -- [B] 12-Wave Full-Team Breaking-Point Gauntlet (240 matches: 120 Human + 120 Ace across all 4 maps)
    print("\n[B] 12-WAVE ESCALATING GAUNTLET — FINDING FULL-TEAM BREAKING POINT (>=3 MECHS DOWN) (120 matches/skill)")
    for _, sk in ipairs({ "human", "ace" }) do
        local n = 0
        local w_clr, w_down_sum, w_brk3, w_wipe = {}, {}, {}, {}
        for wi = 1, #stress_waves do w_clr[wi], w_down_sum[wi], w_brk3[wi], w_wipe[wi] = 0, 0, 0, 0 end
        local death_cnt, death_rank_sum = {}, {}
        for ci = 1, 5 do death_cnt[crew_names[ci]] = 0; death_rank_sum[crew_names[ci]] = 0 end
        local brk_wave_sum, brk_n, wipe_wave_sum, wipe_n = 0, 0, 0, 0
        local heals_sum, hp_sum, combos_sum = 0, 0, 0

        for mi = 1, #maps do
            for rep = 1, 30 do
                local r = run_match(mi, 1, 5, sk, 81000 + mi * 503 + rep * 41, { waves = stress_waves, role_doctrine = true, max_t = 480.0 })
                total_runs = total_runs + 1
                n = n + 1
                heals_sum = heals_sum + r.heals; hp_sum = hp_sum + r.hp_healed; combos_sum = combos_sum + r.combos
                local max_clr = r.won and #stress_waves or (r.wave - 1)
                local first_brk = nil
                for wi = 1, #stress_waves do
                    local d_at = r.wave_losses[wi] or ((wi > r.wave) and 5 or r.losses)
                    if wi <= max_clr then w_clr[wi] = w_clr[wi] + 1 end
                    w_down_sum[wi] = w_down_sum[wi] + d_at
                    if d_at >= 3 then
                        w_brk3[wi] = w_brk3[wi] + 1
                        if not first_brk then first_brk = wi end
                    end
                    if d_at >= 5 then w_wipe[wi] = w_wipe[wi] + 1 end
                end
                if first_brk then brk_wave_sum = brk_wave_sum + first_brk; brk_n = brk_n + 1 end
                if not r.won then wipe_wave_sum = wipe_wave_sum + r.wave; wipe_n = wipe_n + 1 end
                for rank, cname in ipairs(r.death_order) do
                    if death_cnt[cname] ~= nil then
                        death_cnt[cname] = death_cnt[cname] + 1
                        death_rank_sum[cname] = death_rank_sum[cname] + rank
                    end
                end
            end
        end
        print(string.format("\n  --- COREUNIT FULL 5-MECH TEAM (%s, Role Doctrine ON, Avg Heals=%.1f / +%.0f HP, Combos=%.1f) ---",
            string.upper(sk), heals_sum / n, hp_sum / n, combos_sum / n))
        print("  Wave | Hostiles (Bosses) | Eff HPx / DMGx | Cleared% | AvgDown | P(>=3 Down) | P(5/5 Wipe)")
        for wi = 1, #stress_waves do
            local wd = stress_waves[wi]
            local tot_f = #wd.squad + #(wd.reinforce_squad or {})
            local n_boss = 0
            for _, a in ipairs(wd.squad) do if a == "OVERLORD" then n_boss = n_boss + 1 end end
            for _, a in ipairs(wd.reinforce_squad or {}) do if a == "OVERLORD" then n_boss = n_boss + 1 end end
            local sz5 = S.data.arena_size_scale[5]
            local mark = (w_brk3[wi] / n >= 0.50 and (wi == 1 or w_brk3[wi - 1] / n < 0.50)) and "  <== BREAKING POINT (>=50% @ 3+ DOWN)" or ""
            print(string.format("  W%-2d  | %2d foes (%d Boss)  |  %.2fx / %.2fx  |  %5.1f%%  |  %.2f/5 |    %5.1f%%   |   %5.1f%%%s",
                wi, tot_f, n_boss, wd.hp_scale * sz5.hp, wd.dmg_scale * sz5.dmg,
                100.0 * w_clr[wi] / n, w_down_sum[wi] / n, 100.0 * w_brk3[wi] / n, 100.0 * w_wipe[wi] / n, mark))
        end
        print(string.format("  >> Mean Breaking-Point Wave (>=3 Mechs Down): Wave %.2f (occurred in %.1f%% of runs) | Mean Full Wipe Wave: Wave %.2f",
            (brk_n > 0) and (brk_wave_sum / brk_n) or 0, 100.0 * brk_n / n, (wipe_n > 0) and (wipe_wave_sum / wipe_n) or 0))
        local ord_parts = {}
        for ci = 1, 5 do
            local cn = crew_names[ci]
            local avg_r = (death_cnt[cn] > 0) and (death_rank_sum[cn] / death_cnt[cn]) or 5.0
            ord_parts[ci] = string.format("%s(avg #%0.2f)", cn, avg_r)
        end
        print("  >> Mean Casualty Fall Order (1st..5th): " .. table.concat(ord_parts, " | "))
    end

    -- [C] Standalone Single-Wave Power Multiplier Sweep (Fresh 5-Mech Team, Zero Prior Attrition — 256 matches!)
    print("\n[C] FRESH SINGLE-WAVE POWER THRESHOLD (Zero Prior Attrition: 10-Foe Combined-Arms + 2 Overlords + 3 Pylons, 16 matches/tier/skill)")
    local tiers = { 1.00, 1.25, 1.50, 1.75, 2.00, 2.25, 2.50, 2.80 }
    for _, sk in ipairs({ "human", "ace" }) do
        print(string.format("  --- FRESH TEAM (%s) ---", string.upper(sk)))
        for _, mul in ipairs(tiers) do
            local single_w = { {
                label = "Single-Wave Stress " .. tostring(mul) .. "x",
                squad = { "LOCUST", "SHADOW", "DREAD", "OVERLORD", "OVERLORD" },
                reinforce_squad = { "LOCUST", "SHADOW", "DREAD", "DREAD", "OVERLORD" },
                hp_scale = mul, dmg_scale = mul, pylons = 3, pylon_hp = math.floor(95 * mul),
                resupply = { heal = 0, coolant = 0, nukes = 0, silos = false },
            } }
            local n, wins, down_sum, brk3, wipes, heals_s = 0, 0, 0, 0, 0, 0
            for mi = 1, #maps do
                for rep = 1, 4 do
                    local r = run_match(mi, 1, 5, sk, 91000 + math.floor(mul * 100) * 17 + mi * 97 + rep * 13, { waves = single_w, role_doctrine = true, max_t = 180.0 })
                    total_runs = total_runs + 1
                    n = n + 1
                    if r.won then wins = wins + 1 end
                    down_sum = down_sum + r.losses
                    if r.losses >= 3 then brk3 = brk3 + 1 end
                    if r.losses >= 5 then wipes = wipes + 1 end
                    heals_s = heals_s + r.heals
                end
            end
            local sz5 = S.data.arena_size_scale[5]
            print(string.format("  WaveMul=%4.2fx (Eff %.2fx HP / %.2fx DMG) | Win=%5.1f%% | AvgDown=%.2f/5 | P(>=3 Down)=%5.1f%% | Wipe=%5.1f%% | Heals=%.1f",
                mul, mul * sz5.hp, mul * sz5.dmg, 100.0 * wins / n, down_sum / n, 100.0 * brk3 / n, 100.0 * wipes / n, heals_s / n))
        end
    end
    print(string.format("\nCompleted %d full-team CoreUnit role & breaking-point simulations in %.2fs.", total_runs, os.clock() - t0))
    return
end

local function new_bucket()
    return { n = 0, wins = 0, wave_sum = 0, time_sum = 0, alive_sum = 0, ct_sum = 0, cleared = { 0, 0, 0, 0, 0 } }
end

local function record(b, r)
    b.n = b.n + 1
    if r.won then b.wins = b.wins + 1 end
    b.wave_sum = b.wave_sum + r.wave
    b.time_sum = b.time_sum + r.time
    b.alive_sum = b.alive_sum + r.alive
    b.ct_sum = b.ct_sum + r.ct_pct
    local max_clr = r.won and 5 or (r.wave - 1)
    for w = 1, max_clr do b.cleared[w] = b.cleared[w] + 1 end
end

local skills = { "novice", "human", "ace" }
local sizes = { 1, 3, 5 }

local by_skill = {}
local by_skill_size = {}
local by_map_h, by_map_a = {}, {}
local by_chassis_h, by_chassis_a = {}, {}
local by_size_h_waves = {}

for _, sk in ipairs(skills) do
    by_skill[sk] = new_bucket()
    by_skill_size[sk] = {}
    for _, sz in ipairs(sizes) do by_skill_size[sk][sz] = new_bucket() end
end
for mi = 1, #maps do by_map_h[mi] = new_bucket(); by_map_a[mi] = new_bucket() end
for ci = 1, 5 do by_chassis_h[ci] = new_bucket(); by_chassis_a[ci] = new_bucket() end
for _, sz in ipairs(sizes) do by_size_h_waves[sz] = new_bucket() end

local total_runs = 0
local t0 = os.clock()

-- Matrix A: 3 skills x 3 squad sizes x 4 maps x 10 seeds = 360 full 5-wave Arena simulations!
for _, sk in ipairs(skills) do
    for _, sz in ipairs(sizes) do
        for mi = 1, #maps do
            for rep = 1, 10 do
                local crew_idx = ((rep - 1 + mi) % 5) + 1
                local seed = 10000 + mi * 701 + sz * 131 + rep * 37
                local r = run_match(mi, crew_idx, sz, sk, seed)
                total_runs = total_runs + 1
                record(by_skill[sk], r)
                record(by_skill_size[sk][sz], r)
                if sk == "human" then record(by_map_h[mi], r); record(by_size_h_waves[sz], r) end
                if sk == "ace" then record(by_map_a[mi], r) end
            end
        end
    end
end

-- Matrix B: Solo Per-Chassis Balance Sweep: 5 CoreUnit Mechs x 4 maps x 12 seeds x 2 skills (human & ace) = 480 simulations!
for ci = 1, 5 do
    for mi = 1, #maps do
        for rep = 1, 12 do
            local seed = 50000 + ci * 1009 + mi * 211 + rep * 43
            local rh = run_match(mi, ci, 1, "human", seed)
            total_runs = total_runs + 1
            record(by_chassis_h[ci], rh)
            local ra = run_match(mi, ci, 1, "ace", seed)
            total_runs = total_runs + 1
            record(by_chassis_a[ci], ra)
        end
    end
end

local elapsed = os.clock() - t0
print(string.format("\n================ COREUNIT ARENA BALANCE REPORT (%d SIMULATIONS in %.2fs) ================", total_runs, elapsed))

print("\n[1] SKILL DISCRIMINATION (Matrix A: 120 matches per skill across all maps & squad sizes)")
for _, sk in ipairs(skills) do
    local b = by_skill[sk]
    print(string.format("  %-7s | Win=%5.1f%% | AvgWave=%.2f/5 | AvgTime=%5.1fs | AvgAlive=%.2f | AvgCT=%.0f%%",
        sk, 100.0 * b.wins / b.n, b.wave_sum / b.n, b.time_sum / b.n, b.alive_sum / b.n, 100.0 * b.ct_sum / b.n))
end
local gap = (by_skill.ace.wins / by_skill.ace.n) - (by_skill.novice.wins / by_skill.novice.n)
print(string.format("  >> Skill Gap (Ace - Novice): %+5.1f%%", gap * 100.0))

print("\n[2] SQUAD FORMAT BALANCE (Solo 1 vs Lance 3 vs Full CoreUnit 5 — Win% across skills)")
for _, sz in ipairs(sizes) do
    local bn, bh, ba = by_skill_size.novice[sz], by_skill_size.human[sz], by_skill_size.ace[sz]
    print(string.format("  Size=%d  | Novice=%5.1f%% | Human=%5.1f%% (AvgW=%.2f, Alive=%.2f, CT=%.0f%%) | Ace=%5.1f%%",
        sz, 100.0 * bn.wins / bn.n, 100.0 * bh.wins / bh.n, bh.wave_sum / bh.n, bh.alive_sum / bh.n, 100.0 * bh.ct_sum / bh.n, 100.0 * ba.wins / ba.n))
end

print("\n[3] WAVE-BY-WAVE CLEAR CURVE (Human-Proxy Bot across 40 matches per Squad Size)")
for _, sz in ipairs(sizes) do
    local b = by_size_h_waves[sz]
    print(string.format("  Size=%d  | W1=%5.1f%% -> W2=%5.1f%% -> W3=%5.1f%% -> W4=%5.1f%% -> W5(WIN)=%5.1f%%",
        sz,
        100.0 * b.cleared[1] / b.n, 100.0 * b.cleared[2] / b.n,
        100.0 * b.cleared[3] / b.n, 100.0 * b.cleared[4] / b.n, 100.0 * b.cleared[5] / b.n))
end

print("\n[4] ARENA MAP PARITY (Human vs Ace Win% across 30 matches/map)")
for mi = 1, #maps do
    local bh, ba = by_map_h[mi], by_map_a[mi]
    print(string.format("  %-26s | Human=%5.1f%% (AvgW=%.2f, T=%4.1fs) | Ace=%5.1f%%",
        maps[mi].name, 100.0 * bh.wins / bh.n, bh.wave_sum / bh.n, bh.time_sum / bh.n, 100.0 * ba.wins / ba.n))
end

print("\n[5] SOLO COREUNIT CHASSIS BALANCE (Matrix B: 48 matches/chassis/skill across all 4 maps)")
for ci = 1, 5 do
    local bh, ba = by_chassis_h[ci], by_chassis_a[ci]
    print(string.format("  %-11s | Human=%5.1f%% (AvgW=%.2f, W3=%4.0f%%, W4=%4.0f%%) | Ace=%5.1f%% (AvgW=%.2f)",
        crew_names[ci],
        100.0 * bh.wins / bh.n, bh.wave_sum / bh.n, 100.0 * bh.cleared[3] / bh.n, 100.0 * bh.cleared[4] / bh.n,
        100.0 * ba.wins / ba.n, ba.wave_sum / ba.n))
end

-- Balance assertions when invoked with --assert (checked after tuning!)
if _G.ARENA_SIM_ASSERT then
    local w_nov = by_skill.novice.wins / by_skill.novice.n
    local w_hum = by_skill.human.wins / by_skill.human.n
    local w_ace = by_skill.ace.wins / by_skill.ace.n
    assert(w_nov <= 0.25, "Novice win rate too high: " .. tostring(w_nov))
    assert(w_hum >= 0.45 and w_hum <= 0.80, "Human win rate outside [0.45, 0.80]: " .. tostring(w_hum))
    assert(w_ace >= 0.80, "Ace win rate too low (<0.80): " .. tostring(w_ace))
    assert(gap >= 0.60, "Skill gap too narrow (<0.60): " .. tostring(gap))
    for _, sz in ipairs(sizes) do
        local wh = by_skill_size.human[sz].wins / by_skill_size.human[sz].n
        local wa = by_skill_size.ace[sz].wins / by_skill_size.ace[sz].n
        assert(wh >= 0.35 and wh <= 0.85, "Squad size " .. sz .. " human win rate imbalanced: " .. tostring(wh))
        assert(wa >= 0.72, "Squad size " .. sz .. " ace win rate too low: " .. tostring(wa))
    end
    for mi = 1, #maps do
        local wh = by_map_h[mi].wins / by_map_h[mi].n
        assert(wh >= 0.35 and wh <= 0.85, "Map " .. maps[mi].id .. " human win rate imbalanced: " .. tostring(wh))
    end
    for ci = 1, 5 do
        local wa = by_chassis_a[ci].wins / by_chassis_a[ci].n
        assert(wa >= 0.60, "Solo chassis " .. crew_names[ci] .. " ace win rate too low: " .. tostring(wa))
    end
    print("\n[ARENA BALANCE ASSERTIONS: PASS]")
end
