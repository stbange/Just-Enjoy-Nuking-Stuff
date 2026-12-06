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

local function run_match(map_idx, crew_idx, squad_size, bot_skill, seed)
    S.t = 0.0
    A.build_arena_map({
        map_idx = map_idx,
        crew_idx = crew_idx,
        squad_size = squad_size,
        bot_watch = true,
        bot_skill = bot_skill,
        seed = seed,
        skip_vis = true,
    })
    local ar = S.arena
    local steps = math.floor(MAX_SIM_T / DT)
    for _ = 1, steps do
        if ar.result then break end
        A.step_arena_sim(DT, true)
    end
    local alive_allies = 0
    local ct_pct_sum = 0.0
    for i = 1, 5 do
        local m = S.squad[i]
        if m and m.alive then
            alive_allies = alive_allies + 1
            ct_pct_sum = ct_pct_sum + (m.zones.CT.a + m.zones.CT.i) / math.max(1.0, m.zones.CT.max_a + m.zones.CT.max_i)
        end
    end
    return {
        won = (ar.result == "win"),
        wave = ar.wave,
        time = ar.time,
        score = ar.score,
        kills = ar.kills,
        alive = alive_allies,
        ct_pct = (alive_allies > 0) and (ct_pct_sum / alive_allies) or 0.0,
    }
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
local maps = S.data.arena_maps
local crew_names = { "XRAY", "C6P", "DRDOOM", "BLOODMAKER", "FOENX" }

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
