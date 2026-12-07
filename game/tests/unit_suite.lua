-- Comprehensive Deterministic Unit Test Suite for Just Enjoy Nuking Stuff (game/scripts/main.lua)
-- Exercises every API function, biome, mech zone, heat/override/water law, career save, seamless stage, AI, MP & HUD.

-- 1. Build lightweight faithful eng.* test double (loading real engine/lua/eng/mp.lua & fun.lua!)
local bit = require("bit")
local saved_slots = {}
local pressed_map = {}
local down_map = {}
local mouse_dx, mouse_dy = 0.0, 0.0
local is_srv_flag = false
local launch_url_val = nil
local water_enabled = false
local water_lvl = -0.25
local next_ent = 1
local pos_map = {}
local mod_hooks = {}
local srv_events = {}
local cli_events = {}
local ui_labels = {}
local sprites_drawn = 0

local function reset_inputs()
    pressed_map, down_map = {}, {}
    mouse_dx, mouse_dy = 0.0, 0.0
end

local rng_state = 1234567
local function det_rand()
    rng_state = (rng_state * 1103515245 + 12345) % 2147483648
    return rng_state / 2147483648.0
end

local locale_tbl = {
    title = "JUST ENJOY NUKING STUFF (J.E.N.S.)",
    phase_station = "SPACE STATION CANTINA", phase_shuttle = "ORBITAL SHUTTLE",
    phase_jumpship = "COREUNIT JUMPSHIP", phase_dropship = "UNION DROPSHIP",
    phase_mech = "MECH COCKPIT", phase_planet_eva = "PLANET SURFACE (EVA)",
    quips_boot = "boot", quips_contract = "contract", quips_shuttle = "shuttle",
    quips_jump = "jump", quips_drop = "drop",
    quips_startup_1 = "s1", quips_startup_2 = "s2", quips_startup_3 = "s3",
    quips_heat_warn = "hot", quips_shutdown = "shut", quips_override = "ov",
    quips_nuke = "nuke", quips_limb_lost = "limb", quips_weld = "weld",
    quips_extract = "ext", quips_payout = "pay", quips_repair = "rep",
}

local gp_count, gp_mx, gp_my, gp_lx, gp_ly, xr_active_flag = 0, 0.0, 0.0, 0.0, 0.0, false
local cur_lang = "en"
local kicked_ids = {}
local telemetry_logs = {}
local sfx_logs = {}
eng = {
    log = {
        info = function(msg)
            if type(msg) == "string" and (msg:find("@JENS_UI|", 1, true) or msg:find("@JENS_UI2|", 1, true) or msg:find("@JENS_UI3|", 1, true) or msg:find("@JENS_RADAR|", 1, true)) then
                telemetry_logs[#telemetry_logs + 1] = msg
            elseif type(msg) == "string" and msg:find("@JENS_SFX|", 1, true) then
                sfx_logs[#sfx_logs + 1] = msg
            end
        end,
        warn = function() end, error = function() end,
    },
    math = {
        seed = function(s) rng_state = (s or 42) % 2147483647 + 1 end,
        rand = det_rand,
        range = function(a, b) return a + (b - a) * det_rand() end,
        clamp = function(x, a, b) return math.max(a, math.min(b, x)) end,
        dist3 = function(x1, y1, z1, x2, y2, z2)
            local dx, dy, dz = x2 - x1, y2 - y1, z2 - z1
            return math.sqrt(dx * dx + dy * dy + dz * dz)
        end,
    },
    input = {
        down = function(a) return down_map[a] == true end,
        pressed = function(a) return pressed_map[a] == true end,
        player_pressed = function(p, a) return pressed_map["p" .. p .. "_" .. a] == true end,
        set_mouse_lock = function() return true end,
        mouse_delta = function() return mouse_dx, mouse_dy end,
        gamepad_count = function() return gp_count end,
        player_has_gamepad = function() return gp_count > 0 end,
        player_move = function() return gp_mx, gp_my end,
        player_look = function() return gp_lx, gp_ly end,
    },
    xr = { set_mode = function() end, is_active = function() return xr_active_flag end },
    scene = {
        spawn = function() next_ent = next_ent + 1; pos_map[next_ent] = { 0, 0, 0 }; return next_ent end,
        despawn = function(e)
            if e and _G._u_vis and _G._u_vis[e] then _G._u_vis[e] = nil; _G._u_vis_n = _G._u_vis_n - 1 end
            return true
        end,
        set_pocket = function() end,
        get_pocket = function() return 0 end,
        set_parent = function() end,
        set_pos = function(e, x, y, z) pos_map[e] = { x, y, z } end,
        get_pos = function(e) local p = pos_map[e] or { 0, 0, 0 }; return p[1], p[2], p[3] end,
        set_rot_deg = function() end,
        set_scale = function() end,
        set_mesh = function(e)
            _G._u_vis = _G._u_vis or {}
            _G._u_vis_n = _G._u_vis_n or 0
            _G._u_peak_vis = _G._u_peak_vis or 0
            if e and not _G._u_vis[e] then
                _G._u_vis[e] = true
                _G._u_vis_n = _G._u_vis_n + 1
                if _G._u_peak_vis > 0 and _G._u_vis_n > _G._u_peak_vis then _G._u_peak_vis = _G._u_vis_n
                elseif _G._u_peak_vis == 0 then _G._u_peak_vis = _G._u_vis_n end
            end
        end,
        register_pocket = (function()
            local map, n = { world = 0 }, 0
            return function(name)
                if not map[name] then n = n + 1; map[name] = n end
                return map[name]
            end
        end)(),
    },
    camera = {
        set = function() end, look_at = function() end,
        set_split = function() end, look_at_view = function() end,
        fps_steer = function(yaw, pitch, speed, dt)
            local rad = yaw * (math.pi / 180.0)
            local iy = (down_map.up and 1 or 0) - (down_map.down and 1 or 0)
            return yaw, pitch, -math.sin(rad) * iy * speed * dt, -math.cos(rad) * iy * speed * dt
        end,
    },
    render = {
        set_pipeline = function() end,
        set_retro = function() end,
        set_sky_fx = function() end,
        set_parallax = function() end,
        set_water = function(opts) water_enabled = (opts ~= false); if type(opts) == "table" and opts.level then water_lvl = opts.level end end,
        water_height = function() return water_lvl, water_enabled end,
        add_light = function() light_count = (light_count or 0) + 1; return (light_count <= 16) and light_count or 0 end,
        set_light = function() end,
        draw_sprite = function() sprites_drawn = sprites_drawn + 1 end,
    },
    asset = {
        box = function() return 1 end, sphere = function() return 2 end, cylinder = function() return 3 end,
        load_texture = function() return 10 end,
        load_mesh = function() return 11 end,
        voxel_ascii = function() return 4, 1 end,
    },
    portal = { link = function() return 1 end, sync_kinematics = function() end },
    physics = {
        add_body = function() return 1 end,
        apply_impulse = function() return true end,
        blast = function() return 1 end,
        fracture_voxel = function() _G._u_vox_chips = (_G._u_vox_chips or 0) + 1; return { 1 } end,
        slide_move = function(_, x, _, z, dx, dz) return x + dx, z + dz end,
        set_gravity = function() end,
        set_fluid = function() end,
        set_wind = function() end,
        raycast = function() return _G._u_ray_hit end,
    },
    procgen = {
        texture = function() return 5 end,
        planet = function() return 6 end,
        person = function() return {} end,
    },
    particles = { create = function() return 1 end, set_pos = function() end, burst = function() return 10 end },
    audio = { synth = function() return 1 end, play = function() return 1 end },
    sim = {
        init = function() return true end, fill_box = function() end, set_temp = function() return true end,
        ignite = function() return true end, step = function() end, build_mesh = function() return 7 end,
        set_wind = function() end, rain = function() _G._u_rain_steps = (_G._u_rain_steps or 0) + 1 end,
    },
    save = {
        write = function(slot, data) saved_slots[slot] = data; return true end,
        read = function(slot) return saved_slots[slot] end,
    },
    i18n = { t = function(k) return locale_tbl[k] or k end, set_lang = function(l) cur_lang = l end },
    mod = {
        on = function(ev, fn) mod_hooks[ev] = mod_hooks[ev] or {}; mod_hooks[ev][#mod_hooks[ev] + 1] = fn end,
        emit = function(ev, payload) for _, fn in ipairs(mod_hooks[ev] or {}) do fn(payload) end end,
    },
    net = {
        is_server = function() return is_srv_flag end,
        launch_url = function() return launch_url_val end,
        connect = function() return true end,
        is_connected = function() return true end,
        send = function() return true end,
        send_to = function() return true end,
        broadcast = function() return true end,
        kick = function(cid) kicked_ids[#kicked_ids + 1] = cid; return true end,
        poll_event = function(role)
            local q = (role == "server") and srv_events or cli_events
            if #q == 0 then return nil end
            return table.remove(q, 1)
        end,
    },
    ui = { label = function(x, y, txt) ui_labels[#ui_labels + 1] = { x = x, y = y, txt = txt } end },
    fx = {
        sky = function() end,
        water = function(_, _, opts) water_enabled = true; water_lvl = (opts and opts.level) or 0.0 end,
        spawn = function() return 1 end,
        material = function() return { color = { 1, 0.3, 0.1, 1 } } end,
    },
    space = {
        create_steerable_vehicle = function(eng_root, ent, cfg)
            local pid = eng_root.scene.register_pocket(cfg.pocket)
            eng_root.render.add_light({ type = "point", pocket = pid })
            local ped = eng_root.scene.spawn(cfg.pocket .. "_station_helm")
            local v = {
                entity = ent, pocket_id = pid,
                stations = { { name = "helm", ent = ped } },
                pos_x = 0, pos_z = 78.0, yaw_deg = 0, speed = 0, throttle = 0, turn = 0,
                set_helm_input = function(self, t, r) self.throttle = t; self.turn = r end,
                step = function(self, dt)
                    local dir = (math.abs(self.yaw_deg) > 90) and 1.0 or -1.0
                    self.pos_z = self.pos_z + dir * self.throttle * 12.0 * dt
                end,
            }
            return v
        end,
    },
    gen = {
        seed_derive = function(p, _, i) return (p * 31 + (i or 1) * 17) % 100000 end,
        seed_coord = function(p, _, x, y, z) return math.abs((p * 31 + (x or 0) * 7385 + (y or 0) * 1934 + (z or 0) * 8349) % 1000000) end,
        name = function(s) return "World-" .. tostring(s % 997) end,
        star_system = function(opts)
            local sd = (type(opts) == "table" and opts.seed) or 42
            local kinds = { "desert", "gas_giant", "ocean", "terrestrial", "lava", "ice", "ice_giant", "rocky_barren", "unknown_kind" }
            local n = (sd == 9999) and 3 or (5 + (sd % 5))
            local pls = {}
            for i = 1, n do
                pls[i] = {
                    seed = sd + i * 13, name = "Plan-" .. tostring((sd + i) % 97),
                    kind = kinds[((i - 1) % #kinds) + 1], orbit_au = 0.5 + i * 0.4,
                    moons = (i == 2) and { { name = "Phobos-" .. tostring(sd % 10), seed = sd + 77 } } or {},
                }
            end
            return { seed = sd, name = "Sys-" .. tostring(sd % 97), stars = { { color = { 1, 0.9, 0.8 } } }, planets = pls }
        end,
        planet = function(opts) return { id = 1, seed = opts.seed or 42 } end,
        chunk_streamer = function(_, _, _)
            local st = { loaded = { ["0:0"] = { entity = eng.scene.spawn("ch") } } }
            function st:update() return 1 end
            function st:clear() self.loaded = {} end
            return st
        end,
        spawn_flora = function() return { entity = eng.scene.spawn("fl") } end,
    },
}

eng.mp = dofile("engine/lua/eng/mp.lua")
eng.fun = dofile("engine/lua/eng/fun.lua")

game = { state = {} }
dofile(__cov_target or "game/scripts/main.lua")
dofile("mods/big_bada_boom/mod.lua")

local S = game.state
local A = game.api

-- 2. Pure Data & Solar System Unit Tests
local d = A.default_data()
assert(#d.crew == 5, "5 CoreUnit crew")
assert(d.crew[1].callsign == "XRAY" and d.crew[2].callsign == "C6P" and d.crew[3].callsign == "DRDOOM" and d.crew[4].callsign == "BLOODMAKER" and d.crew[5].callsign == "FOENX")
for _, sd in ipairs({ 42, 101, 4242, 9999 }) do
    local sol = A.generate_solar_system(sd, d)
    assert(#sol.planets >= 5 and #sol.planets <= 10, "5..10 planets for seed " .. sd)
    assert(sol.planets[1].biome_id == "desert" and sol.planets[2].biome_id == "horror_moon" and sol.planets[3].biome_id == "water" and sol.planets[4].biome_id == "megacity")
end

-- 3. Persistent Career Unit Tests (save/load, empty/invalid, payout fines, refit & upgrades)
saved_slots = {}
local c0 = A.load_career(4242)
assert(c0.cbills == 45000 and c0.system_seed == 4242)
saved_slots["jens_career"] = "junk=s:1"
assert(A.load_career(77).cbills == 45000)
local net, fine = A.settle_payout(c0, 35000, 50000)
assert(fine == 14000 and net == 21000 and c0.cbills == 66000)
assert(A.save_career(c0))
local c1 = A.load_career(4242)
assert(c1.cbills == 66000 and c1.contracts_done == 1)
c1.cbills = 2000
local ok_poor = A.service_repair_and_restock(c1, {}, d)
assert(not ok_poor)
c1.cbills = 40000
local ok_rich = A.service_repair_and_restock(c1, { A.create_mech_state(1, false, 0, 0, 0, d, 0) }, d)
assert(ok_rich and c1.heatsink_lvl == 1)

-- 4. Mech Simulation Unit Tests (leg loss, arm loss, heat, water cooling, shutdown, override, healing)
local m = A.create_mech_state(1, false, 0, 0, 179.0, d, 0)
m.startup_stage = 0
assert(not A.step_mech_sim(m, 0.1, { throttle_up = true }, 1.0, false), "locked before startup")
m.startup_stage = 3
assert(A.mech_speed_mult(m) == 1.0 and A.mech_weapons_online(m) == 2)
A.step_mech_sim(m, 0.2, { throttle_up = true, leg_turn = -1.0, torso_dyaw = 45.0, arm_dpitch = 15.0 }, 1.0, false)
assert(m.leg_yaw < 0.0, "yaw wrapped past +180")
m.leg_yaw = -179.0
A.step_mech_sim(m, 0.2, { throttle_down = true, full_stop = true, leg_turn = 1.0, center_torso = true }, 1.0, false)
assert(m.leg_yaw > 0.0, "yaw wrapped past -180")
m.torso_yaw = 1.0
A.step_mech_sim(m, 0.1, { center_torso = true }, 1.0, false)
assert(m.torso_yaw == 0.0)
-- Thermal shutdown without override
m.heat = 105.0; m.override = false
assert(not A.step_mech_sim(m, 0.1, {}, 0.1, false) and m.shutdown_t > 0.0)
assert(not A.step_mech_sim(m, 0.1, {}, 0.1, false))
-- Override scorch + water cooling
m.shutdown_t = 0.0; m.override = true; m.heat = 110.0
local ct0 = m.zones.CT.i
A.step_mech_sim(m, 0.5, {}, 0.1, true)
assert(m.zones.CT.i < ct0 and m.in_water)
-- Limb damage, leg speed penalty, arm weapon disable, heal & death
local lost_ll = A.apply_zone_damage(m, "LL", 200.0)
assert(lost_ll and A.mech_speed_mult(m) == 0.5)
assert(A.apply_zone_damage(m, "LA", 200.0) and A.mech_weapons_online(m) == 1)
assert(A.apply_zone_damage(m, "LA", 10.0) == false, "destroyed zone redirects to CT")
local healed_z = A.heal_weakest_zone(m, 20.0)
assert(healed_z ~= nil)
local _, killed = A.apply_zone_damage(m, "RL", 200.0)
assert(killed and not m.alive and A.mech_speed_mult(m) == 0.0)
assert(not A.step_mech_sim(m, 0.1, {}, 1.0, false))
assert(A.apply_zone_damage(m, "CT", 10.0) == false)
assert(A.heal_weakest_zone(m, 10.0) == nil)
-- Full health heal returns nil
local m_full = A.create_mech_state(5, false, 0, 0, 0, d, 0)
assert(A.heal_weakest_zone(m_full, 10.0) == nil)

-- 5. Full Lifecycle, All 8 Biomes, Seamless Loop, AI, Combat, Split-Screen & HUD Coverage
is_srv_flag = true
init()
srv_events[#srv_events + 1] = { type = "connect", client_id = 1 }
srv_events[#srv_events + 1] = { type = "message", client_id = 1, data = eng.mp.pack({ x = 2, y = 1.6, z = 3, yaw = 10, pk = 1 }) }
update(0.06) -- covers dedicated server on_join & on_input!

is_srv_flag = false
launch_url_val = "ws://127.0.0.1:7777"
saved_slots = {}
_G._u_vis, _G._u_vis_n, _G._u_peak_vis = {}, 0, 0
init()
cli_events[#cli_events + 1] = { type = "message", data = eng.mp.pack({ t = "welcome", id = 2, seed = 4242 }) }
update(0.06) -- covers client on_welcome!

-- Cover all 8 biomes (including volcanic lava + water island + horror_moon + megacity)
for i = 1, #S.solar.planets do A.build_planet_surface(S.solar.planets[i]) end
local volc_pl = { idx = 9, seed = 555, name = "Volcan", biome_id = "volcanic", biome = S.data.biomes.volcanic, contract = { id = 9, kind = "patrol", title = "P", payout = 30000 } }
A.build_planet_surface(volc_pl)
local res_pl = { idx = 10, seed = 556, name = "Rescue", biome_id = "water", biome = S.data.biomes.water, contract = { id = 10, kind = "rescue", title = "R", payout = 30000 } }
A.build_planet_surface(res_pl)

-- Exercise split-screen toggles
for _, act in ipairs({ "toggle_split", "split_1", "split_2", "split_4", "split_1" }) do
    reset_inputs(); pressed_map[act] = true; update(0.016)
end

-- Exercise Station: Tab crew switch, Contact next planet + accept, Repair + New System, Airlock
A.enter_stage("station")
reset_inputs(); pressed_map.switch_crew = true; update(0.016)
S.px, S.pz = 0.0, -5.0
reset_inputs(); pressed_map.jump = true; update(0.016)
reset_inputs(); pressed_map.interact = true; update(0.016)
S.px, S.pz = -7.0, -4.0
reset_inputs(); pressed_map.interact = true; update(0.016)
reset_inputs(); pressed_map.jump = true; update(0.016)
S.px, S.pz = 9.0, 0.0
reset_inputs(); pressed_map.interact = true; update(0.016)
assert(S.stage == "shuttle_walk")
draw()

-- Exercise Shuttle Walk -> Fly -> Dock -> Disembark
S.px, S.pz = 0.0, -3.2; reset_inputs(); pressed_map.interact = true; update(0.016)
assert(S.stage == "shuttle_fly")
reset_inputs(); down_map.up = true; down_map.jump = true; down_map.right = true; update(0.5); draw()
reset_inputs(); down_map.down = true; down_map.left = true; pressed_map.interact = true; S.stage_t = 1.0; update(0.016)
assert(S.stage == "shuttle_walk" and S.shuttle_dock == "jumpship")
S.px, S.pz = 0.0, 3.6; reset_inputs(); pressed_map.interact = true; update(0.016)
assert(S.stage == "jumpship")

-- Exercise Jumpship: Cycle Planet, Hyper-Jump, Engineering, Shuttle Dock, Dropship Dock
S.px, S.pz = -7.2, 13.0
reset_inputs(); pressed_map.switch_crew = true; update(0.016)
reset_inputs(); pressed_map.interact = true; update(0.016)
assert(S.jumpship_at_planet)
S.px, S.pz = 9.2, -1.6; reset_inputs(); pressed_map.interact = true; update(0.016)
S.px, S.pz = 0.0, 33.0; reset_inputs(); pressed_map.interact = true; update(0.016)
assert(S.stage == "shuttle_walk")
A.enter_stage("jumpship")
S.px, S.pz = 0.0, -34.0; reset_inputs(); pressed_map.interact = true; update(0.016)
assert(S.stage == "dropship_walk")

-- Exercise Dropship Walk: Gantry guard before landing, Return to Jumpship, Upper Bridge Drop, Gantry Climb!
S.dropship_landed = false
S.px, S.pz = S.gantry_spots[1].x, S.gantry_spots[1].z; reset_inputs(); pressed_map.interact = true; update(0.016)
S.px, S.pz = 0.0, 14.5; reset_inputs(); pressed_map.interact = true; update(0.016); assert(S.stage == "jumpship")
A.enter_stage("dropship_walk")
S.px, S.pz = 0.0, -14.6; reset_inputs(); pressed_map.interact = true; update(0.016); assert(S.stage == "dropship_fly")
reset_inputs(); down_map.jump = true; update(0.5); draw()
reset_inputs(); pressed_map.interact = true; S.stage_t = 1.0; update(0.016)
assert(S.stage == "dropship_walk" and S.dropship_landed)
S.px, S.pz = S.gantry_spots[2].x, S.gantry_spots[2].z; reset_inputs(); pressed_map.interact = true; update(0.016)
assert(S.stage == "mech_cockpit")

-- Exercise Mech Cockpit: 3-step startup, combat, heat warn, shutdown, override, arm sever, nuke, FOENX heal, split-screen, ext_cam, EVA, Extract!
local pm = S.squad[S.career.active_crew]
assert(not A.fire_mech_primary(pm, S.enemies[1], "CT", S.pk.planet))
assert(not A.fire_mech_nuke(pm, 0, 0, S.pk.planet))
for _ = 1, 3 do reset_inputs(); pressed_map.interact = true; update(0.016) end
assert(pm.startup_stage == 3)
-- Armless guard & out-of-range guard
pm.zones.LA.lost, pm.zones.RA.lost = true, true
assert(not A.fire_mech_primary(pm, S.enemies[1], "CT", S.pk.planet))
pm.zones.LA.lost, pm.zones.RA.lost = false, false
S.enemies[1].x = 400.0
assert(A.fire_mech_primary(pm, S.enemies[1], "CT", S.pk.planet))
pm.fire_cd = 0.0
assert(A.fire_mech_primary(pm, nil, "CT", S.pk.planet))
pm.fire_cd = 0.0
S.enemies[1].x, S.enemies[1].z = 0.0, 10.0
-- Active combat loop: primary fire (including arm sever + kill), Mini-Nuke on voxel tower, AI wingmen + FOENX heal + hostile telegraph, ext_cam, split_2, draw!
S.enemies[1].zones.LA.a = 0; S.enemies[1].zones.LA.i = 5
assert(A.fire_mech_primary(pm, S.enemies[1], "LA", S.pk.planet))
pm.fire_cd = 0.0
S.enemies[1].zones.CT.a = 0; S.enemies[1].zones.CT.i = 5
assert(A.fire_mech_primary(pm, S.enemies[1], "CT", S.pk.planet))
pm.fire_cd = 0.0
A.detonate_mini_nuke(S.voxels[1].x, S.voxels[1].z, S.pk.planet)
pm.zones.CT.a = 10
pm.torso_yaw = 20.0
S.split_count = 2
reset_inputs(); pressed_map.up = true; pressed_map.toggle_cam = true; pressed_map.switch_crew = true; pressed_map.fire = true; pressed_map.jump = true; update(0.50); draw()
pm.torso_yaw = 0.0
reset_inputs(); pressed_map.toggle_cam = true; update(0.016); draw() -- ext_cam = true
S.ext_cam = false
-- Heat warning, shutdown & override toggle
pm.heat = 86.0; reset_inputs(); update(0.016); draw()
pm.heat = 102.0; pm.override = false; reset_inputs(); update(0.016); draw()
reset_inputs(); pressed_map.interact = true; update(0.016); assert(pm.override)
-- Medic self-heal branch when no target alive
S.career.active_crew = 5; S.squad[5].startup_stage = 3; S.squad[5].zones.CT.a = 20
for i = 1, #S.enemies do S.enemies[i].alive = false end
reset_inputs(); pressed_map.fire = true; update(0.016)
-- EVA exit & reboard + Dropship ramp exit
S.career.active_crew = 2; pm = S.squad[2]
pm.heat = 10.0; pm.shutdown_t = 0.0; pm.throttle_step = 0
S.contract_phase = "ACTIVE"
reset_inputs(); pressed_map.interact = true; update(0.016); assert(S.stage == "planet_eva")
draw()
S.px, S.pz = 0.0, 44.0; reset_inputs(); pressed_map.interact = true; update(0.016); assert(S.stage == "dropship_walk")
A.enter_stage("planet_eva")
S.px, S.pz = pm.x, pm.z; reset_inputs(); pressed_map.interact = true; update(0.016); assert(S.stage == "mech_cockpit")
-- Park mech at ramp when EXTRACT
S.contract_phase = "EXTRACT"; pm.x, pm.z = 0.0, 44.0; pm.heat = 5.0
reset_inputs(); pressed_map.interact = true; update(0.016); assert(S.stage == "dropship_walk")
-- Dropship ascent -> READY_PAYOUT -> Station payout!
A.enter_stage("dropship_fly"); S.dropship_landed = true; S.stage_t = 1.0
reset_inputs(); pressed_map.interact = true; update(0.016)
assert(S.contract_phase == "READY_PAYOUT")
A.enter_stage("station"); S.px, S.pz = 0.0, -5.0
reset_inputs(); pressed_map.interact = true; update(0.016)
assert(S.contract_phase == "NONE" and S.career.contracts_done >= 1)

-- Patrol & Rescue contract completion branches
S.solar.planets[1].contract.kind = "patrol"; S.selected_planet = 1
A.build_planet_surface(S.solar.planets[1]); A.enter_stage("mech_cockpit")
pm = S.squad[S.career.active_crew]; pm.startup_stage = 3
for i = 1, #S.beacons do pm.x, pm.z = S.beacons[i].x, S.beacons[i].z; update(0.016) end
assert(S.contract_phase == "EXTRACT")

S.solar.planets[1].contract.kind = "rescue"; S.selected_planet = 1
A.build_planet_surface(S.solar.planets[1]); A.enter_stage("mech_cockpit")
pm = S.squad[S.career.active_crew]; pm.startup_stage = 3
draw() -- draws VIP sprite
pm.x, pm.z = S.vip.x, S.vip.z; update(0.016)
assert(S.contract_phase == "EXTRACT")

-- 6. Phase 2: J.E.N.S. Pocket Deck Mobile Controls, WASM Turning, Arcing Warheads, 3D Beams & @JENS_UI Telemetry
A.enter_stage("station"); S.px, S.pz = 0.0, -5.2
local c0, y0, p0 = S.career.active_crew, S.yaw, S.pitch
reset_inputs(); down_map.switch_crew = true; update(0.016)
assert(S.career.active_crew == (c0 % 5) + 1, "WASM down-only rising edge triggered once")
update(0.016)
assert(S.career.active_crew == (c0 % 5) + 1, "WASM held action did not re-trigger on 2nd frame")
reset_inputs(); down_map.ui_look_r = true; down_map.ui_look_u = true; down_map.ui_look_fast = true; update(0.10)
assert(S.yaw < y0 - 15.0 and S.pitch > p0 + 10.0, "mobile look_r + look_u + look_fast turned camera right and pitched up")
local y1 = S.yaw
reset_inputs(); down_map.ui_look_l = true; down_map.ui_look_d = true; update(0.10)
assert(S.yaw > y1 + 8.0, "mobile look_l turned camera back left")
A.enter_stage("jumpship"); S.px, S.pz = -7.2, 13.0
reset_inputs(); pressed_map.jump = true; update(0.016)

-- Quick-drop demo_combat + full mobile combat deck controls
reset_inputs(); pressed_map.ui_demo_combat = true; update(0.016)
assert(S.stage == "mech_cockpit" and #S.warheads >= 1 and #S.beams >= 1, "demo_combat spawned warhead & beam")
pm = S.squad[S.career.active_crew]
for _, th_act in ipairs({ "ui_th_m1", "ui_th_1", "ui_th_2", "ui_th_3", "ui_th_0" }) do
    reset_inputs(); pressed_map[th_act] = true; update(0.016)
end
assert(pm.throttle_step == 0, "ui_th_0 zeroed throttle")
local ty0 = pm.torso_yaw
reset_inputs(); down_map.ui_look_r = true; update(0.10)
assert(pm.torso_yaw < ty0 - 5.0, "mobile look_r twisted mech torso")
pm.torso_yaw = 32.0
reset_inputs()
pressed_map.ui_align = true; pressed_map.ui_cam = true; pressed_map.ui_override = true
pressed_map.ui_next_tgt = true; pressed_map.ui_z_RA = true
update(0.016)
assert(pm.torso_yaw == 0.0 and S.ext_cam and pm.override and S.target_zone_idx == 6, "mobile align/cam/override/zone_RA")
-- Step arcing Mini-Nuke warhead mid-flight and through impact detonation
local nukes_before = S.nukes_detonated
pm.nuke_cd = 0.0; pm.nukes = 2
reset_inputs(); pressed_map.jump = true; down_map.ui_deck_active = true; update(0.20); draw()
reset_inputs(); update(0.30)
assert(S.nukes_detonated > nukes_before, "ballistic arcing Mini-Nuke warhead detonated on arrival")
pm.nuke_cd = 0.0
assert(A.fire_mech_nuke(pm, 0.0, -10.0, S.pk.planet, true), "instant nuke mode")
-- Mobile EVA button
reset_inputs(); pressed_map.ui_eva = true; update(0.016)
assert(S.stage == "planet_eva", "ui_eva exited mech")

assert(#telemetry_logs >= 8, "emitted deduplicated @JENS_UI| telemetry packets")
assert(#ui_labels > 0 and sprites_drawn > 0, "HUD labels & billboard sprites exercised")

-- 7. Phase 3: Settings, Multi-Slot Saves, Upgrades, Commendations, Failure/Retry, Lobby, Objectives, Radar, Gamepad & Web Commands
assert(A.format_num(1234567, "en") == "1,234,567" and A.format_num(1234567, "de") == "1.234.567" and A.format_num(-4500, "en") == "-4,500")
-- Settings persistence, live apply, and reset
local cfg0 = A.default_settings()
cfg0.lang = "de"; cfg0.difficulty = "hardcore"; cfg0.pixel_height = 480; cfg0.brightness = 1.25
cfg0.reduced_motion = true; cfg0.invert_y = true; cfg0.assist_heat = true; cfg0.assist_dmg = true; cfg0.muted = true
assert(A.save_settings(cfg0))
local cfg1 = A.load_settings()
assert(cfg1.lang == "de" and cfg1.difficulty == "hardcore" and cfg1.pixel_height == 480 and cfg1.reduced_motion and cfg1.muted)
S.settings = cfg1; A.apply_settings_live(); assert(cur_lang == "de")
local cfg_rst = A.reset_settings()
assert(cfg_rst.lang == "en" and cfg_rst.difficulty == "mercenary" and not cfg_rst.muted)

-- Multi-slot saves, legacy slot-1 migration, corrupt recovery, export/import, refit upgrade tracks & commendations
saved_slots = { jens_career = "cbills=n:77000;contracts_done=n:2;heatsink_lvl=n:1;system_seed=n:5555;active_crew=n:3" }
local mig, mig_corrupt = A.load_career(4242, 1)
assert(mig.cbills == 77000 and mig.slot == 1 and not mig_corrupt, "migrated legacy jens_career into slot 1")
saved_slots["jens_slot_2"] = "corrupt!!!no_equals"
local rec, was_corrupt = A.load_career(4242, 2)
assert(was_corrupt and rec.cbills == 45000 and rec.slot == 2, "corrupt slot recovered cleanly")
local exp_str = A.export_career(mig)
local imp_c = A.import_career(exp_str, 3)
assert(imp_c and imp_c.cbills == 77000 and imp_c.slot == 3, "export/import round-trip succeeded")
assert(A.import_career("bad_blob", 3) == nil and A.import_career(123, 3) == nil)
local slots_info = A.list_save_slots()
assert(#slots_info == 3 and slots_info[3].exists and slots_info[3].cbills == 77000)

-- All 4 refit upgrade tracks + commendations + system cleared
saved_slots = {}; local up_c = A.load_career(4242, 1); up_c.cbills = 90000
local sq = { A.create_mech_state(1, false, 0, 0, 0, d, 0, up_c) }
for _, tr in ipairs({ "armor", "gyro", "nuke_rack", "full" }) do
    local ok_u = A.service_repair_and_restock(up_c, sq, d, tr)
    assert(ok_u, "upgrade track " .. tr .. " succeeded")
end
assert(up_c.armor_lvl == 1 and up_c.gyro_lvl == 1 and up_c.nuke_rack_lvl == 1 and up_c.heatsink_lvl == 1)
-- Test insufficient-funds guard on each upgrade track too
local poor_c = A.load_career(4242, 2); poor_c.cbills = 100
for _, tr in ipairs({ "armor", "gyro", "nuke_rack", "full" }) do
    assert(not A.service_repair_and_restock(poor_c, sq, d, tr))
end
up_c.contracts_done = 5; up_c.nukes_launched = 3; up_c.limbs_severed = 1; up_c.total_collateral = 20000; up_c.systems_cleared = 1
A.check_commendations(up_c)
assert(up_c.commendations:find("first_payday", 1, true) and up_c.commendations:find("nuke_happy", 1, true) and up_c.commendations:find("system_clear", 1, true))

-- Chain fire mode, difficulty & assist modifiers
S.settings.difficulty = "action"; S.settings.assist_heat = true; S.settings.assist_dmg = true
A.enter_stage("mech_cockpit")
pm = S.squad[S.career.active_crew]; pm.startup_stage = 3; pm.fire_mode = "chain"; pm.fire_cd = 0; pm.heat = 0
S.enemies[1].alive = true; S.enemies[1].x, S.enemies[1].z = pm.x, pm.z - 25.0
assert(A.fire_mech_primary(pm, S.enemies[1], "CT", S.pk.planet), "chain fire shot 1")
pm.fire_cd = 0
assert(A.fire_mech_primary(pm, S.enemies[1], "CT", S.pk.planet), "chain fire shot 2")
pm.fire_mode = "alpha"
S.settings.difficulty = "mercenary"; S.settings.assist_heat = false; S.settings.assist_dmg = false

-- Contract Failure (mech & VIP), Retry, Abort, and System Cleared Debrief
S.contract_phase = "ACTIVE"
pm.alive = false
update(0.016)
assert(S.ui_mode == "failed" and S.fail_reason == "mech", "player mech death triggered failure modal")
draw()
reset_inputs(); pressed_map.interact = true; update(0.016) -- Retry from failed overlay!
assert(S.ui_mode == "playing" and S.stage == "mech_cockpit" and S.squad[S.career.active_crew].alive, "retry restored contract")
A.trigger_contract_failure("vip"); assert(S.ui_mode == "failed" and S.fail_reason == "vip")
reset_inputs(); pressed_map.jump = true; update(0.016) -- Abort from failed overlay!
assert(S.ui_mode == "playing" and S.stage == "station" and S.contract_phase == "NONE", "abort returned to station")
-- VIP death check inside check_contract_completion
S.solar.planets[1].contract.kind = "rescue"; S.selected_planet = 1
A.build_planet_surface(S.solar.planets[1]); A.enter_stage("mech_cockpit")
S.squad[S.career.active_crew].startup_stage = 3; S.vip.hp = 0.0; S.contract_phase = "ACTIVE"
update(0.016); assert(S.ui_mode == "failed" and S.fail_reason == "vip"); S.ui_mode = "playing"
-- All contracts done -> System Cleared debrief!
for pi = 1, #S.solar.planets do S.solar.planets[pi].contract.done = true end
S.contract_phase = "READY_PAYOUT"; A.enter_stage("station"); S.px, S.pz = 0.0, -5.0
reset_inputs(); pressed_map.interact = true; update(0.016)
assert(S.debrief and S.debrief.system_cleared, "all planets done set system_cleared debrief")
S.ui_mode = "debrief"; reset_inputs(); pressed_map.interact = true; update(0.016); assert(S.ui_mode == "playing")

-- Co-op Lobby: hello (ok + mod/proto mismatch), unregistered guard, pick_crew (ok + conflict), ready, rate limit, quick_comm, chat, disconnect + reconnect token, host mute & kick
local lob = A.lobby_create(4242, S.mod_checksum)
assert(A.lobby_handle_packet(lob, 10, { t = "ready", val = true }, 1.0).reason == "unregistered")
local r_bad_p = A.lobby_handle_packet(lob, 10, { t = "hello", proto = 999, checksum = S.mod_checksum }, 1.0)
assert(r_bad_p.t == "reject" and r_bad_p.reason == "mod_mismatch")
local r_bad_m = A.lobby_handle_packet(lob, 10, { t = "hello", proto = A.PROTO_VERSION, checksum = 12345 }, 1.0)
assert(r_bad_m.t == "reject" and r_bad_m.reason == "mod_mismatch")
local r_ok1 = A.lobby_handle_packet(lob, 1, { t = "hello", proto = A.PROTO_VERSION, checksum = S.mod_checksum, token = "tok_alice" }, 1.0)
local r_ok2 = A.lobby_handle_packet(lob, 2, { t = "hello", proto = A.PROTO_VERSION, checksum = S.mod_checksum, token = "tok_bob" }, 1.0)
assert(r_ok1.t == "lobby_ok" and r_ok2.t == "lobby_ok" and r_ok1.crew ~= r_ok2.crew)
assert(A.lobby_handle_packet(lob, 2, { t = "pick_crew", crew = r_ok1.crew }, 1.1).t == "crew_taken")
assert(A.lobby_handle_packet(lob, 2, { t = "pick_crew", crew = 4 }, 1.2).crew == 4)
assert(A.lobby_handle_packet(lob, 2, { t = "ready", val = true }, 1.3).ready == true)
assert(A.lobby_handle_packet(lob, 2, { t = "quick_comm", idx = 2 }, 1.4).t == "chat_bc")
assert(A.lobby_handle_packet(lob, 2, { t = "chat", msg = "Nuke em!" }, 1.5).msg == "Nuke em!")
assert(A.lobby_handle_packet(lob, 2, { t = "ping" }, 1.6).t == "ack")
-- Rate limit > 30 packets/sec
local rate_hit = false
for i = 1, 35 do
    if A.lobby_handle_packet(lob, 2, { t = "ready", val = (i % 2 == 0) }, 2.0).t == "rate_limited" then rate_hit = true end
end
assert(rate_hit, "server rate-limiter rejected >30 pkt/s spam")
-- Host mute + kick + invalid action/slot guards
assert(A.lobby_moderate(lob, 2, "mute"))
assert(A.lobby_handle_packet(lob, 2, { t = "chat", msg = "muted!" }, 4.0).t == "muted")
assert(not A.lobby_moderate(lob, 2, "bogus") and not A.lobby_moderate(lob, 999, "mute"))
assert(A.lobby_moderate(lob, 2, "kick") and #kicked_ids >= 1)
-- Disconnect AI takeover + reconnect token handback
assert(not A.lobby_disconnect(lob, 999, 10.0))
assert(A.lobby_disconnect(lob, 1, 10.0) and lob.slots[1].ai_takeover)
local rc = A.lobby_handle_packet(lob, 9, { t = "hello", proto = A.PROTO_VERSION, checksum = S.mod_checksum, token = "tok_alice" }, 25.0)
assert(rc.t == "lobby_ok" and rc.rejoined and rc.crew == r_ok1.crew)

-- Objectives across all 12 legs & 360-degree Radar CSV
for _, stg in ipairs({ "station", "shuttle_walk", "shuttle_fly", "jumpship", "dropship_walk", "dropship_fly", "mech_cockpit", "planet_eva" }) do
    S.stage = stg
    local ok_key = A.get_current_objective()
    assert(type(ok_key) == "string" and #ok_key > 0)
end
S.contract_phase = "BRIEFED"; S.stage = "station"; assert(A.get_current_objective() == "obj_board_shuttle")
S.stage = "shuttle_walk"; S.shuttle_dock = "jumpship"; assert(A.get_current_objective() == "obj_exit_shuttle")
S.stage = "jumpship"; S.jumpship_at_planet = true; assert(A.get_current_objective() == "obj_board_dropship")
S.contract_phase = "READY_PAYOUT"; assert(A.get_current_objective() == "obj_return_jumpship")
S.jumpship_at_planet = false; assert(A.get_current_objective() == "obj_return_station")
S.stage = "dropship_walk"; S.dropship_landed = true; assert(A.get_current_objective() == "obj_return_bridge")
S.dropship_landed = false; assert(A.get_current_objective() == "obj_return_jumpship")
S.contract_phase = "ACTIVE"; S.dropship_landed = true; assert(A.get_current_objective() == "obj_climb_gantry")
S.stage = "mech_cockpit"; S.squad[S.career.active_crew].startup_stage = 1; assert(A.get_current_objective() == "obj_startup")
S.squad[S.career.active_crew].startup_stage = 3; S.contract_phase = "EXTRACT"; assert(A.get_current_objective() == "obj_extract")
S.contract_phase = "ACTIVE"; S.solar.planets[1].contract.kind = "patrol"; S.beacons = { { x = 10, z = -10, scanned = false } }; assert(A.get_current_objective() == "obj_patrol")
S.solar.planets[1].contract.kind = "rescue"; S.vip.rescued = false; assert(A.get_current_objective() == "obj_rescue")
S.solar.planets[1].contract.kind = "fight"; assert(A.get_current_objective() == "obj_fight")
local rcsv = A.build_radar_csv(S.squad[S.career.active_crew])
assert(rcsv:find("D:", 1, true), "radar CSV includes dropship blip")

-- 5-bit Web->Lua Command Bus (cmds 1..31), ESC Pause, Gamepad Disconnect Auto-Pause, WebXR Comfort & Overlays
S.ui_mode = "playing"
for _, cmd in ipairs({ 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 29, 30, 31 }) do
    A.dispatch_web_cmd(cmd)
end
A.dispatch_web_cmd(21) -- toggle mute back off so subsequent melee/jukebox tests emit SFX
S.ui_mode = "playing"
-- Exercise bitmask decoder via p3_up/p3_down/p3_left/p3_right/p3_act (bits = 1+2+4+8+16 = 31)
S.split_count = 1; reset_inputs()
down_map.p3_up = true; down_map.p3_down = true; down_map.p3_left = true; down_map.p3_right = true; down_map.p3_act = true
update(0.016)
reset_inputs()
-- ESC (_unlock_mouse) pause & resume + draw overlays
pressed_map._unlock_mouse = true; update(0.016); assert(S.ui_mode == "paused"); draw()
reset_inputs(); pressed_map.down = true; update(0.016)
reset_inputs(); pressed_map.up = true; update(0.016)
reset_inputs(); pressed_map.interact = true; update(0.016); assert(S.ui_mode == "playing")
S.ui_mode = "credits"; draw(); S.ui_mode = "playing"
-- Gamepad input + disconnect auto-pause + WebXR active comfort
reset_inputs()
S.mp_cli = nil
gp_count = 1; gp_mx = 0.5; gp_my = 0.5; gp_lx = 0.2; gp_ly = 0.2
A.enter_stage("station"); update(0.016); assert(S.active_dev == "gamepad")
A.enter_stage("mech_cockpit"); S.squad[S.career.active_crew].startup_stage = 3; S.squad[S.career.active_crew].alive = true; update(0.016)
gp_count = 0; gp_mx = 0; gp_my = 0; gp_lx = 0; gp_ly = 0
update(0.016); assert(S.ui_mode == "paused", "gamepad disconnect auto-paused single-player")
S.ui_mode = "playing"; xr_active_flag = true; update(0.016); assert(S.active_dev == "xr"); xr_active_flag = false

-- 8. Phase 4: Heavy Metal Hard-Surface Mechs, 5 Bespoke Cockpits, Props & Zero-Heat Melee Cleave
A.build_planet_surface(S.solar.planets[1])
for ci = 1, 5 do
    S.career.active_crew = ci
    local cm = S.squad[ci]
    cm.alive = true; cm.startup_stage = 3; cm.heat = (ci == 4) and 60.0 or 10.0; cm.nukes = (ci == 2) and 2 or 1
    A.enter_stage("mech_cockpit")
    reset_inputs(); update(0.40) -- exercises bespoke cockpit rig, lighting, C6P lamps, DRDOOM charm & BLOODMAKER coolant mist
end
-- Melee cleave guards: non-blade C6P rejects, severed arm rejects, cooldown rejects
S.career.active_crew = 2
local c6p = S.squad[2]; c6p.startup_stage = 3; c6p.alive = true; c6p.melee_cd = 0.0
assert(not A.fire_mech_melee(c6p, S.enemies[1], "CT", S.pk.planet), "C6P has no blade")
-- XRAY left-arm Plasma Claymore cleave: 0 heat, severs enemy LA & kills on follow-up
S.career.active_crew = 1
A.enter_stage("mech_cockpit")
local xray = S.squad[1]; xray.startup_stage = 3; xray.alive = true; xray.heat = 12.0; xray.melee_cd = 0.0
local foe = S.enemies[1]; foe.alive = true; foe.x, foe.z = xray.x, xray.z - 10.0
foe.zones.LA.a = 10; foe.zones.LA.i = 10; foe.zones.LA.lost = false
assert(A.fire_mech_melee(xray, foe, "LA", S.pk.planet), "XRAY Claymore cleave hit & severed LA")
assert(xray.heat == 12.0 and xray.melee_anim_t > 0.0 and foe.zones.LA.lost, "zero heat gain + melee swing + limb severed")
assert(not A.fire_mech_melee(xray, foe, "CT", S.pk.planet), "melee cooldown blocks spam")
-- Kill enemy via BLOODMAKER right-arm Chainsword via cmd 28 + native p2_act
S.career.active_crew = 4
A.enter_stage("mech_cockpit")
local bm_m = S.squad[4]; bm_m.startup_stage = 3; bm_m.alive = true; bm_m.melee_cd = 0.0
foe.x, foe.z = bm_m.x, bm_m.z - 10.0; foe.zones.CT.a = 5; foe.zones.CT.i = 10
S.target_idx = 1; S.target_zone_idx = 2
A.dispatch_web_cmd(28)
assert(not foe.alive and bm_m.melee_anim_t > 0.0, "cmd 28 Chainsword cleave killed enemy")
-- Step visual animation while melee_anim_t > 0 and spin_ang > 0, plus native p2_act trigger & severed blade guard
bm_m.melee_cd = 0.0; bm_m.fire_cd = 0.25
reset_inputs(); pressed_map.p2_act = true; update(0.10)
bm_m.melee_cd = 0.0; bm_m.zones.RA.lost = true
assert(not A.fire_mech_melee(bm_m, nil, "CT", S.pk.planet), "severed blade arm blocks cleave")

-- 9. Phase 5: Heavy Metal "Rusty Reactor" Bar, 7 Articulated Characters, Active-Pilot Seat Swap & Dive-Bar FX
assert(S.bar_npcs and S.bar_npcs.jensy and S.bar_npcs.vex and #S.bar_npcs.crew == 5, "all 7 Heavy Metal bar characters spawned")
assert(#S.stage_pts == 6 and #S.stage_spots == 7, "6 point + 7 spot shady noir stage light pool allocated")
S.settings.reduced_motion = false
A.enter_stage("station")
S.px, S.pz = 0.0, 5.5
for tick = 1, 12 do
    reset_inputs()
    if tick == 2 or tick == 6 then pressed_map.switch_crew = true end
    update(0.95) -- exercises head look-at (near & far), Jensy/Vex/C6P/BLOODMAKER animations, smoke, sparks & airlock steam!
end
-- Walk near Vex & cycle planets to verify holo-planet refresh
S.px, S.pz = 0.0, -4.8; S.contract_phase = "NONE"
reset_inputs(); pressed_map.jump = true; update(0.10)
-- Move far away to exercise far-range idle head scan branch
S.px, S.pz = 10.0, 10.0
reset_inputs(); update(0.20)

-- 10. Phase 6: Heavy Metal Spacecraft (Orbital Shuttle, Jumpship, Union Dropship), Floodlight Reclamation & Flight Controls
assert(S.veh_lights and #S.veh_lights == 2, "captured both eng.space auto-created vehicle lights")
assert(S.stage_pts[1] == S.veh_lights[1] and S.stage_pts[2] == S.veh_lights[2], "reclaimed vehicle floodlights into stage_pts[1..2]")
assert(S.meshes.jumpship_ext and S.meshes.orb_station and S.meshes.shuttle_helm and S.meshes.ds_helm and S.meshes.ds_mech_bay, "all Heavy Metal spacecraft meshes loaded")
assert(S.texs.ship_trim and S.texs.ship_trim_n and S.sh_yoke and S.sh_lever and S.ds_lever, "ship trim normal map & animated flight controls spawned")
-- Exercise Shuttle live flight yoke & throttle animation + shady lighting
S.shuttle_dock = "station"
A.enter_stage("shuttle_fly")
reset_inputs(); down_map.up = true; down_map.right = true; down_map.jump = true; update(0.25)
-- Exercise Jumpship Submarine Bridge lighting & Orrery update
A.enter_stage("jumpship")
reset_inputs(); update(0.25)
-- Exercise Dropship Cathedral Mech Bay lighting, thrust lever, crimson strobe pulse & windshield re-entry flames
S.dropship_landed = false; S.settings.reduced_motion = false
eng.scene.set_pos(S.dropship.entity, 0.0, 24.0, 56.0)
A.enter_stage("dropship_fly")
reset_inputs(); down_map.jump = true; update(0.25)

-- 11. Phase 7: Redesigned Journey to the Jumpship ("The Orbital Gauntlet" — 232m 3-Act Highway!)
assert(S.meshes.orb_kf_ring_m and S.meshes.orb_gate and S.meshes.orb_mine and S.meshes.orb_wreck and S.meshes.orb_freighter and S.meshes.orb_pylons and S.meshes.orb_planet_ring and S.meshes.orb_streak_g, "all Phase 7 orbital gauntlet meshes loaded")
S.shuttle_dock = "station"; S.settings.reduced_motion = false
A.enter_stage("shuttle_fly")
assert(#S.orb_gates == 5 and #S.orb_mines == 6 and #S.orb_debris == 10 and #S.orb_freighters == 2 and #S.orb_streaks == 6, "3-Act orbital gauntlet setpieces spawned")
assert(S.shuttle.pos_z == 212.0 and S.shuttle_shield == 100 and S.sh_gates_hit == 0 and S.sh_mines_killed == 0, "gauntlet reset at Station dock z=212")
-- 11a. Fire twin nose autocannons: miss first (offset from mine/debris), then blast Mine #1 (+500 C-Bills) & Debris #3 (+150 C-Bills)
local cb0 = S.career.cbills
S.shuttle.pos_x = 0.0; S.shuttle.pos_z = 0.0
local fired, kind = A.fire_shuttle_cannon()
assert(fired and kind == nil, "cannon fires forward beams even when no target in cone")
assert(not A.fire_shuttle_cannon(), "cannon respects 0.22s fire cooldown")
S.sh_fire_cd = 0.0; S.shuttle.pos_x = 1.5; S.shuttle.pos_z = 160.0; S.shuttle.yaw_deg = 0.0; S.yaw = 0.0
fired, kind = A.fire_shuttle_cannon()
assert(fired and kind == "mine" and S.sh_mines_killed == 1 and S.career.cbills == cb0 + 500, "blasting crimson proximity mine awards +500 C-Bills")
S.sh_fire_cd = 0.0; S.shuttle.pos_x = -5.5; S.shuttle.pos_z = 166.0; S.shuttle.yaw_deg = 0.0
fired, kind = A.fire_shuttle_cannon()
assert(fired and kind == "debris" and S.career.cbills == cb0 + 650, "blasting hull-scrap asteroid awards +150 C-Bills")
-- 11b. Thread Slingshot Boost Gate #1 -> Overdrive + +400 C-Bills + shield boost
S.shuttle_shield = 70; S.shuttle.pos_x = 0.0; S.shuttle.pos_z = 168.5
A.step_orbital_gauntlet(0.05, 1.0, 0.0, false, false, false)
assert(S.sh_gates_hit == 1 and S.sh_boost_t > 1.5 and S.shuttle_shield == 85 and S.career.cbills == cb0 + 1050, "Slingshot Gate awards overdrive, +15% shield & +400 C-Bills")
draw() -- exercises native shuttle telemetry HUD branch (cyan)
-- 11c. Clip an active mine at low shield -> hits 0% -> triggers -500 C-Bill Paint-Scratch Deductible & 50% shield reboot (zero soft-lock!)
local col0 = S.collateral_cbills
S.shuttle_shield = 20; S.shuttle.pos_x = -9.0; S.shuttle.pos_z = 112.5
A.step_orbital_gauntlet(0.05, 0.5, 0.2, false, false, false)
assert(S.shuttle_shield == 50 and S.collateral_cbills == col0 + 500, "0% shield triggers 500 C-Bill deductible & reboots shields to 50%")
draw() -- exercises low-shield red HUD telemetry branch
-- 11d. Clip another mine with healthy shield (>25%) -> normal hull scrape without deductible
S.shuttle_shield = 80; S.shuttle.pos_x = 4.2; S.shuttle.pos_z = 94.5
A.step_orbital_gauntlet(0.05, 0.5, -0.3, true, false, false)
assert(S.shuttle_shield == 55 and S.sh_hit_t > 0.0, "mine collision reduces shield by 25% and triggers red alarm timer")
-- 11e. Reduced motion suppresses streaks & banking roll cleanly
S.settings.reduced_motion = true; S.shuttle.pos_x = 0.0; S.shuttle.pos_z = 60.0
A.step_orbital_gauntlet(0.05, 1.0, 1.0, false, false, false)
assert(math.abs(S.sh_roll) < 12.0, "reduced_motion dampens banking roll")
S.settings.reduced_motion = false
-- 11f. Act 3 Magnetic Tractor Capture & Clean Dock Bonus (+1,000 C-Bills when shield >= 75%)
S.shuttle_shield = 90; S.shuttle.pos_x = 6.0; S.shuttle.pos_z = -6.0
A.step_orbital_gauntlet(0.10, 1.0, 0.0, false, false, false)
assert(S.sh_tractor_said and S.shuttle.pos_x < 6.0, "Act 3 magnetic tractor centers shuttle laterally")
local cb_pre_dock = S.career.cbills
S.shuttle.pos_z = -19.2
A.step_orbital_gauntlet(0.05, 1.0, 0.0, false, false, false)
assert(S.stage == "shuttle_walk" and S.shuttle_dock == "jumpship" and S.career.cbills == cb_pre_dock + 1000, "clean manual arrival docks at Jumpship and awards +1,000 C-Bills")
-- 11g. Return leg (Jumpship -> Station) re-arms all gates & mines and freighter wrap-around works!
A.enter_stage("shuttle_fly")
assert(S.shuttle.pos_z == -20.0 and S.orb_gates[1].hit == false and S.orb_mines[1].alive == true, "return leg starts at z=-20 with fresh gates & mines")
S.orb_freighters[1].z = 11.0; S.orb_freighters[2].z = 201.0
reset_inputs(); down_map.up = true; update(0.10)
assert(S.orb_freighters[1].z >= 190.0 and S.orb_freighters[2].z <= 20.0, "orbital freighters wrap cleanly across corridor bounds")
S.stage_t = 1.0; reset_inputs(); pressed_map.interact = true; update(0.05)
assert(S.stage == "shuttle_walk" and S.shuttle_dock == "station", "Auto-Dock completes return leg to Space Station")

-- 12. Phase 8: 9-Room Full-Hull CoreUnit Jumpship & 3-Section Union Dropship (Clustered Streaming + Zero Leaks + Visual Cap <= 460)
assert(S.meshes.js_arch and S.meshes.js_mech_gate and S.meshes.js_forcefield and S.meshes.js_sh_crane
    and S.meshes.js_obs_window and S.meshes.js_bunk and S.meshes.js_cabin_desk and S.meshes.js_jukebox
    and S.meshes.js_pool_deck and S.meshes.js_pool_water and S.meshes.js_ds_collar and S.meshes.js_launch_hatch
    and S.meshes.js_kf_engine and S.meshes.js_kf_rings_m and S.meshes.ds_fusion_eng and S.meshes.ds_bridge_ramp,
    "all Phase 8 carrier hull & 3-section dropship meshes loaded")
assert(S.texs.sign_mechbay and S.texs.sign_dropship and S.texs.sign_quarters and S.texs.sign_mercmunch and S.texs.sign_hydropool,
    "all 5 Phase 8 Jumpship neon sign textures loaded")

-- 12a. Verify all 9 disjoint compartment rect mappings & 3 visual streaming clusters
local z_checks = {
    {   0.0,  31.0, "shuttle_bay",  "bow" },
    { -18.0,  17.5, "observation",  "bow" },
    {   0.0,  13.0, "bridge",       "bow" },
    { -24.0,   2.5, "quarters",     "hab" },
    { -20.2, -22.0, "cantina",      "hab" },
    {  22.5,   8.0, "leisure_pool", "hab" },
    {   0.0, -14.0, "mech_bay",     "ops" },
    {   0.0, -45.0, "dropship_bay", "ops" },
    {   0.0, -82.0, "engine_room",  "ops" },
}
for _, zc in ipairs(z_checks) do
    local zn = A.get_jumpship_zone(zc[1], zc[2])
    assert(zn == zc[3] and A.get_jumpship_cluster(zn) == zc[4], "zone/cluster mismatch for " .. zc[3])
end

-- 12b. Tour all 9 Jumpship rooms, triggers, HUD labels, Hydro-Pool wade dip & spinning K-F rings
S.shuttle_dock = "jumpship"
A.enter_stage("jumpship")
assert(S.js_zone == "shuttle_bay" and S.js_cluster == "bow" and #(S.js_shell_ents or {}) > 0, "Jumpship entered in Bow Shuttle Hangar")
-- Observation Deck vista scan + Hyper-Jump flips planet vista color
S.px, S.pz = -20.8, 17.5; reset_inputs(); pressed_map.interact = true; update(0.10); draw()
assert(S.js_zone == "observation" and S.act_pri == "SCAN VISTA")
S.px, S.pz = -7.2, 13.0; reset_inputs(); pressed_map.interact = true; update(0.10); draw()
assert(S.js_zone == "bridge" and S.jumpship_at_planet)
-- Port Hab-Corridor: test all 5 Pilot Cabins (XRAY, C6P, DRDOOM, BLOODMAKER, FOENX)
local cabin_zs = { 7.5, 2.5, -2.5, -7.5, -12.5 }
for ci = 1, 5 do
    S.px, S.pz = -27.5, cabin_zs[ci]
    reset_inputs(); pressed_map.interact = true; update(0.10)
    assert(S.js_zone == "quarters" and S.js_cluster == "hab" and S.career.active_crew == ci, "pilot cabin #" .. ci .. " selected crew")
end
draw()
-- MERC-MUNCH Ship Cantina espresso pull
S.px, S.pz = -20.2, -24.5; reset_inputs(); pressed_map.interact = true; update(0.10); draw()
assert(S.js_zone == "cantina" and S.act_pri == "ESPRESSO")
-- Starboard Leisure Lounge: Jukebox + Industrial Hydro-Pool wade dip (1.38m) & splash!
S.js_pool_quipped = false
S.px, S.pz = 31.2, 14.5; reset_inputs(); pressed_map.interact = true; update(0.10)
assert(S.js_zone == "leisure_pool" and S.act_pri == "JUKEBOX" and S.py == 1.65)
S.px, S.pz = 22.5, 8.0; reset_inputs(); pressed_map.interact = true; update(0.10); draw()
assert(S.py == 1.38 and S.js_pool_quipped and S.act_pri == "SPLASH!", "Hydro-Pool wade dip & splash worked")
-- Midship 18m Heavy Mech Bay: all 5 full-scale 14m mechs + Pilot Pad swap + BLOODMAKER Refit
S.px, S.pz = -6.5, -4.5; reset_inputs(); pressed_map.interact = true; update(0.10); draw()
assert(S.js_zone == "mech_bay" and S.js_cluster == "ops" and #(S.js_mech_bay_mechs or {}) == 5 and S.career.active_crew == 1)
S.career.cbills = 40000
S.px, S.pz = 9.2, -1.6; reset_inputs(); pressed_map.interact = true; update(0.10)
assert(S.act_pri == "REFIT 8K")
-- Stern Main K-F Hyper-Drive Engine Room: spinning brass rings (normal & reduced_motion) + inspect
S.settings.reduced_motion = false
S.px, S.pz = 0.0, -78.5; reset_inputs(); pressed_map.interact = true; update(0.10); draw()
assert(S.js_zone == "engine_room" and S.js_kf_rings ~= nil and S.act_pri == "CHECK K-F DRIVE")
S.settings.reduced_motion = true; reset_inputs(); update(0.10); S.settings.reduced_motion = false
-- Colossal 38m Dropship Hangar: beacon & ramp boarding -> 3-Section Dropship!
S.px, S.pz = 0.0, -34.0; reset_inputs(); update(0.10); draw()
assert(S.js_zone == "dropship_bay" and S.act_pri == "BOARD DROPSHIP")
-- Toggle Hyper-Jump beacon branch while js_ds_beacon is live (ops cluster), then board Dropship
S.px, S.pz = 0.0, -34.0; reset_inputs(); pressed_map.interact = true; update(0.10)
assert(S.stage == "dropship_walk" and #(S.ds_bay_mechs or {}) == 5, "boarded upgraded 3-section Dropship with all 5 full-scale mechs")
assert(S.js_cluster == nil and #(S.js_shell_ents or {}) == 0, "Jumpship visuals fully despawned upon leaving pocket")

-- 12c. Upgraded 3-Section Dropship: Upper Re-Entry Bridge Ramp elevation + Aft Fusion Engine + Smart Return to Dropship Hangar!
S.dropship_landed = false
S.px, S.pz = 0.0, 4.0; reset_inputs(); update(0.05); assert(math.abs(S.py - 1.65) < 0.01, "main deck floor height 1.65m")
S.px, S.pz = 0.0, -9.2; reset_inputs(); update(0.05); assert(S.py > 3.0 and S.py < 3.4, "smooth Upper Bridge ramp interpolation")
S.px, S.pz = 0.0, -14.0; reset_inputs(); update(0.05); assert(math.abs(S.py - 4.65) < 0.01, "Upper Bridge deck height 4.65m")
S.px, S.pz = 10.8, 14.6; reset_inputs(); pressed_map.interact = true; update(0.05)
assert(S.act_pri == "CHECK FUSION", "Dropship Aft Fusion Engine inspectable")
S.px, S.pz = 0.0, 14.5; reset_inputs(); pressed_map.interact = true; update(0.05)
assert(S.stage == "jumpship" and S.js_zone == "dropship_bay" and S.pz == -31.5 and #(S.ds_bay_mechs or {}) == 0,
    "exiting Dropship returns directly to Dropship Hangar and despawns Dropship visuals")

-- 12d. Zero visual leaks across repeated cluster swaps & strict ENG_MAX_ENT_VISUALS=512 safety cap!
A.sync_jumpship_visuals("bow")
local vis_bow_1 = _G._u_vis_n
A.sync_jumpship_visuals("hab")
A.sync_jumpship_visuals("ops")
A.sync_jumpship_visuals("bow")
assert(_G._u_vis_n == vis_bow_1, "zero visual leaks across bow->hab->ops->bow cluster swaps (" .. _G._u_vis_n .. " vs " .. vis_bow_1 .. ")")
A.sync_jumpship_visuals(nil)

-- 13. Phase 9: Atmospheric Combat Hell-Drop (dropship_fly), Corporate AA Flak Batteries & Heavy Metal Planetary Battlefields
assert(S.meshes.torsos_m.SAUCER and S.meshes.torsos_m.DREAD and S.meshes.pl_lz_pad and S.meshes.pl_aa_turret
    and S.meshes.pl_barricade and S.meshes.pl_fuel_rig and S.meshes.pl_beacon and S.meshes.pl_vip_pod
    and S.meshes.drop_cloud and S.meshes.drop_plasma_g and S.meshes.drop_flak and S.texs.sign_corpnuke,
    "all Phase 9 enemy _m, planetary fortification, contract & Hell-Drop meshes/textures loaded")

-- 13a. Atmospheric Combat Hell-Drop: nose point-defense flak intercept (+350 C-B), prow flak hit, 0% shield reboot & Feather-Touch Hot-LZ (+1,000 C-B)!
S.selected_planet = 1; S.dropship_landed = false; S.settings.reduced_motion = false
A.build_planet_surface(S.solar.planets[1])
assert(#(S.aa_turrets or {}) == 3 and S.lz_pad_glow ~= nil, "3 Corporate AA Flak Turrets & Octagonal Hot-LZ Pad spawned")
A.enter_stage("dropship_fly")
assert(S.ds_y == 54.0 and S.ds_shield == 100 and #(S.drop_flak or {}) == 6 and S.drop_plasma ~= nil, "Hell-Drop initialized at high altitude")
-- Miss shot first (aimed away from flak), cooldown check, then direct flak intercept!
S.yaw = -60.0; S.ds_x = 18.0
local df_ok, df_kind = A.fire_dropship_cannon()
assert(df_ok and df_kind == nil, "Dropship point-defense cannon fires forward tracers when off-target")
assert(not A.fire_dropship_cannon(), "Dropship cannon respects 0.22s cooldown")
local cb_d0 = S.career.cbills
S.ds_fire_cd = 0.0; S.yaw = 0.0; S.ds_x = S.drop_flak[1].x; S.ds_y = 54.0; S.ds_z = 118.0
df_ok, df_kind = A.fire_dropship_cannon()
assert(df_ok and df_kind == "flak" and S.ds_flak_killed == 1 and S.career.cbills == cb_d0 + 350, "blasting rising flak airburst awards +350 C-Bills")
draw() -- exercises cyan DROPSHIP telemetry HUD
-- Clip flak #2 at healthy shield (80 -> 55), then clip flak #3 at low shield (20 -> 50 reboot + 500 deductible!)
S.ds_shield = 80; S.ds_x = S.drop_flak[2].x; S.ds_y = 37.0; S.ds_z = 56.0 + (37.0 / 54.0) * 62.0
A.step_dropship_flight(0.02, 0.2, false, false, false)
assert(S.ds_shield == 55 and S.ds_hit_t > 0.0, "flak impact reduces heat-shield by 25% and pulses cabin warning")
local col_d0 = S.collateral_cbills
S.ds_shield = 20; S.ds_x = S.drop_flak[3].x; S.ds_y = 30.0; S.ds_z = 56.0 + (30.0 / 54.0) * 62.0
A.step_dropship_flight(0.02, -0.2, true, false, false)
assert(S.ds_shield == 50 and S.collateral_cbills == col_d0 + 500, "0% heat-shield bills 500 C-B deductible & reboots to 50%")
draw() -- exercises red DROPSHIP telemetry HUD
-- Feather-Touch Hot-LZ landing (shield >= 75% -> +1,000 C-Bills & despawns drop visuals!)
local cb_lz = S.career.cbills
S.ds_shield = 90; S.ds_x = 0.0; S.ds_y = 0.05
A.step_dropship_flight(0.05, 0.0, true, false, false)
assert(S.stage == "dropship_walk" and S.dropship_landed and S.career.cbills == cb_lz + 1000 and #(S.drop_ents or {}) == 0,
    "clean Hot-LZ touchdown awards +1,000 C-Bills and despawns drop FX")

-- 13b. Ground Synergy: destroy all 3 Corporate AA Flak Batteries (via primary cannon ray, melee cleave & Mini-Nuke) -> clear skyway on Hot-LZ Ascent!
S.career.active_crew = 1; A.enter_stage("mech_cockpit")
local xpm = S.squad[1]; xpm.alive = true; xpm.startup_stage = 3
-- Turret #1 (-34, -142): shoot directly with primary cannon when no mech target is passed
xpm.x, xpm.z = -34.0, -118.0; xpm.leg_yaw = 0.0; xpm.torso_yaw = 0.0
for _ = 1, 5 do xpm.fire_cd = 0.0; xpm.heat = 0.0; A.fire_mech_primary(xpm, nil, "CT", S.pk.planet) end
assert(not S.aa_turrets[1].alive, "Corporate AA Turret #1 destroyed by forward primary cannon fire")
-- Turret #2 (34, -142): cleave with XRAY plasma claymore
xpm.x, xpm.z = 34.0, -134.0; xpm.melee_cd = 0.0
A.fire_mech_melee(xpm, nil, "CT", S.pk.planet)
assert(not S.aa_turrets[2].alive, "Corporate AA Turret #2 slagged by Heavy Metal melee cleave")
-- Turret #3 (0, -248) + front skyscraper rooftop sign: nuke!
A.detonate_mini_nuke(S.voxels[1].x, S.voxels[1].z, S.pk.planet)
A.detonate_mini_nuke(0.0, -248.0, S.pk.planet)
assert(not S.aa_turrets[3].alive, "Corporate AA Turret #3 vaporized by J.E.N.S. Tactical Mini-Nuke")
-- Launch Hot-LZ Extraction Ascent -> all 6 flak shells silenced!
S.contract_phase = "EXTRACT"
A.enter_stage("dropship_fly")
for i = 1, #S.drop_flak do assert(not S.drop_flak[i].alive, "silenced AA batteries clear extraction skyway") end
reset_inputs(); down_map.jump = true; update(0.10) -- exercises update() dropship_fly handler
S.ds_y = 53.7
A.step_dropship_flight(0.05, 0.0, true, false, false)
assert(S.stage == "dropship_walk" and not S.dropship_landed and S.contract_phase == "READY_PAYOUT", "Hot-LZ ascent docks at Jumpship & marks READY_PAYOUT")

-- ---------------------------------------------------------------------------
-- 14. Phase 10: Infinite Streaming Frontiers, Maneuvering Combat, Plasma/Mortar Salvoes, OVERLORD Boss & Living Crew
-- ---------------------------------------------------------------------------
-- 14a. Biome Landmark coverage (Water/Swamp oilrig, Horror/Glacial obelisk, Volcanic/Desert smelter, Scrapyard/Megacity crane)
for _, b_test in ipairs({ "water", "horror_moon", "volcanic", "scrapyard" }) do
    local fake_pl = {
        seed = 9091, name = "Test-" .. b_test, biome_id = b_test, biome = S.data.biomes[b_test],
        threat_tier = 4, contract = { kind = "fight", title = "Sweep", payout = 40000, done = false },
    }
    A.build_planet_surface(fake_pl)
    A.update_planet_streaming(160.0, 160.0) -- odd sector sum spawns frontier biome landmark!
end

-- 14b. Unbounded Mech travel out to (1250m, -1800m) across 12+ streamed sectors + Frontier Salvage pickup + rim-clamped radar!
S.selected_planet = 1
S.dropship_landed = true
A.build_planet_surface(S.solar.planets[1])
A.enter_stage("mech_cockpit")
-- Verify calm LZ: all 5 squad mechs start cold (startup_stage == 0) and 0 plasma bolts exist at spawn!
for k = 1, 5 do assert(S.squad[k].startup_stage == 0, "CoreUnit squad starts cold on calm LZ") end
assert(#(S.plasma_bolts or {}) == 0 and #(S.mortars or {}) == 0, "0 immediate combat projectiles on LZ")
-- Complete 3-step startup -> wakes entire squad!
for _ = 1, 3 do reset_inputs(); pressed_map.interact = true; update(0.016) end
for k = 1, 5 do assert(S.squad[k].startup_stage == 3, "3-step startup brings all wingmen online") end

local fpm = S.squad[S.career.active_crew]
fpm.throttle_step = 3
fpm.x, fpm.z = 78.0, -78.0
for _ = 1, 10 do A.step_mech_sim(fpm, 0.25, { pocket = S.pk.planet }, 1.0, false) end
assert(fpm.z < -85.0, "hard [-82, +82] tabletop boundary clamp is gone!")

-- Stream across 10+ distant frontier sectors out to (1250, -1800) and claim a Frontier Salvage Pod!
local sal_before = S.career.cbills
local claimed_any = false
for step_i = 1, 12 do
    local wx, wz = step_i * 110.0, -step_i * 155.0
    fpm.x, fpm.z = wx, wz
    A.update_planet_streaming(wx, wz)
    for _, sec in pairs(S.pl_sectors or {}) do
        if sec.salvage and not claimed_any then
            local rcsv = A.build_radar_csv(fpm)
            assert(rcsv:find("S:"), "260m tactical radar emits 'S' blip for nearby Frontier Salvage Pod")
            fpm.zones.CT.a = fpm.zones.CT.a - 25.0
            A.update_planet_streaming(sec.salvage.x, sec.salvage.z)
            claimed_any = true
            break
        end
    end
end
assert(claimed_any and S.career.cbills >= sal_before + 1500, "Frontier Salvage Pod awards +1,500 C-Bills & armor patch")
local far_radar = A.build_radar_csv(fpm)
assert(far_radar:find("D:"), "Distant Dropship LZ stays rim-clamped on 260m radar at (1320, -1860)")

-- 14c. Squad Orders (ESCORT -> FOCUS -> HOLD -> ESCORT) + Maneuvering Enemy AI (SAUCER orbit, 80% heat discipline, Plasma & Mortars)!
A.build_planet_surface(S.solar.planets[1])
A.enter_stage("mech_cockpit")
for k = 1, 5 do S.squad[k].startup_stage = 3 end
fpm = S.squad[S.career.active_crew]
fpm.x, fpm.z = 0.0, -90.0; fpm.throttle_step = 3 -- Advance at full throttle into Forward Recon Picket range!
reset_inputs(); pressed_map.ui_order = true; update(0.20)
assert(S.squad_order == "focus", "ui_order switched squad order to FOCUS")
assert(A.cycle_squad_order() == "hold", "cycle_squad_order switched to HOLD")
reset_inputs(); update(0.20)
assert(A.cycle_squad_order() == "escort", "cycle_squad_order wrapped back to ESCORT")
reset_inputs(); update(1.20) -- Player Mech strides (emitting 'step' SFX) while wingmen fire suppression plasma bolts!

-- Verify SAUCER circle-strafes, flips orbit after 4.5s, and NEVER self-freezes into thermal shutdown (80% heat cap)!
local saucer = S.enemies[1]
saucer.alive = true; saucer.archetype = "SAUCER"; saucer.x, saucer.z = -12.0, -125.0; saucer.heat = 79.0
local dir0 = saucer.orbit_dir
for _ = 1, 25 do
    A.step_enemy_mech(saucer, fpm, 0.20, 1.0, S.pk.planet)
end
assert(saucer.orbit_dir == -dir0, "SAUCER Striker flipped circle-strafe orbit direction")
saucer.heat = 88.0; saucer.fire_cd = 0.0
local bolts_pre = #(S.plasma_bolts or {})
A.step_enemy_mech(saucer, fpm, 0.40, 1.0, S.pk.planet)
assert(#(S.plasma_bolts or {}) == bolts_pre and saucer.shutdown_t == 0.0, "Enemy thermal discipline holds primary fire >= 80% heat (0 self-shutdowns)")

-- Verify Traveling Plasma Bolts (near-miss flyby + direct hit limb sever & kill)!
for _, pb in ipairs(S.plasma_bolts or {}) do if pb.ent then eng.scene.despawn(pb.ent) end end
S.plasma_bolts = {}
saucer.heat = 10.0; saucer.fire_cd = 0.0; saucer.x, saucer.z = 0.0, -120.0
fpm.x, fpm.z = 0.0, -90.0; fpm.speed = 0.0
assert(A.spawn_plasma_bolt(saucer, fpm, "LA", S.pk.planet, 1.0), "spawned traveling 3D crimson plasma bolt")
-- Sidestep player 5.0m laterally so bolt flies past at 5.0m (>2.9m hit radius, <=6.5m near-miss radius!)
local nm_pre = S.fun.near_misses
fpm.x = 5.0
for _ = 1, 15 do A.step_projectiles(0.05) end
assert(S.fun.near_misses > nm_pre, "dodging traveling plasma bolt records combat near-miss")

-- Direct plasma bolt hit severing an arm & killing an enemy!
for _, pb in ipairs(S.plasma_bolts or {}) do if pb.ent then eng.scene.despawn(pb.ent) end end
S.plasma_bolts = {}
fpm.fire_cd = 0.0; fpm.heat = 0.0; saucer.speed = 0.0; saucer.x, saucer.z = 0.0, -110.0; fpm.x, fpm.z = 0.0, -90.0
saucer.zones.LA.a = 0; saucer.zones.LA.i = 2
A.spawn_plasma_bolt(fpm, saucer, "LA", S.pk.planet, 2.0)
for _ = 1, 12 do A.step_projectiles(0.04) end
assert(saucer.zones.LA.lost, "ally plasma bolt severed weakened enemy arm")
fpm.fire_cd = 0.0; saucer.zones.CT.a = 0; saucer.zones.CT.i = 2
A.spawn_plasma_bolt(fpm, saucer, "CT", S.pk.planet, 2.0)
for _ = 1, 12 do A.step_projectiles(0.04) end
assert(not saucer.alive, "plasma bolt CT kill resolved cleanly")

-- Verify Arcing Corporate Siege Mortar (2.0s ground danger ring splash hit + evasion near-miss)!
local dread = S.enemies[#S.enemies]
dread.alive = true; dread.archetype = "DREAD"; dread.mortar_cd = 0.0; dread.x, dread.z = 0.0, -195.0
fpm.x, fpm.z = 0.0, -140.0
local hp_pre = fpm.zones.CT.a
assert(A.launch_enemy_mortar(dread, fpm.x, fpm.z, S.pk.planet), "DREAD launched arcing siege mortar with ground danger ring")
for _ = 1, 22 do A.step_projectiles(0.10) end
assert(fpm.zones.CT.a < hp_pre, "standing inside 8m mortar danger ring takes splash damage")
-- Launch a second mortar and step outside 8.0m (to 10.5m) -> 0 damage + near-miss!
dread.mortar_cd = 0.0
local nm_m0 = S.fun.near_misses
assert(A.launch_enemy_mortar(dread, fpm.x, fpm.z, S.pk.planet))
fpm.x = fpm.x + 10.5
local hp_evade = fpm.zones.CT.a
for _ = 1, 22 do A.step_projectiles(0.10) end
assert(fpm.zones.CT.a == hp_evade and S.fun.near_misses > nm_m0, "throttling out of 8m mortar danger ring avoids splash & records near-miss")

-- 14d. Assassinate Contract + 1.28x Corporate OVERLORD Boss (+5,000 C-B) + 3D Mushroom Cloud Nuke lifecycle!
local boss_pl = {
    seed = 7777, name = "iron-throne", biome_id = "volcanic", biome = S.data.biomes.volcanic,
    threat_tier = 5, contract = { kind = "assassinate", title = "Assassinate Overlord", payout = 52000, done = false },
}
S.solar.planets[2] = boss_pl
S.selected_planet = 2
A.build_planet_surface(boss_pl)
A.enter_stage("mech_cockpit")
for k = 1, 5 do S.squad[k].startup_stage = 3 end
local boss = nil
for i = 1, #S.enemies do if S.enemies[i].is_boss then boss = S.enemies[i] end end
assert(boss and boss.archetype == "OVERLORD", "Assassinate contract spawned 1.28x Corporate OVERLORD Boss")
local okey = A.get_current_objective()
assert(okey == "obj_assassinate", "Assassinate contract objective points to OVERLORD Boss")
assert(A.build_radar_csv(S.squad[S.career.active_crew]):find("X:"), "Radar emits 'X' diamond blip for live OVERLORD Boss")

-- Detonate 5 Mini-Nukes to exercise crater ring-buffer cap (<=4) + 3.2s 3D mushroom stem/cap/shockwave lifecycle & Boss kill bounty!
S.settings.reduced_motion = false
local cb_boss0 = S.career.cbills
for nk = 1, 4 do A.detonate_mini_nuke(nk * 12.0, -160.0, S.pk.planet) end
boss.zones.CT.a = 0; boss.zones.CT.i = 10.0
A.detonate_mini_nuke(boss.x, boss.z, S.pk.planet)
assert(not boss.alive and S.career.cbills >= cb_boss0 + 5000, "Slaying OVERLORD Boss awards +5,000 C-Bill bounty")
assert(#(S.nuke_craters or {}) <= 4 and #(S.nuke_clouds or {}) <= 2, "Craters capped at 4 entities and 3D mushroom clouds capped at 2")
for _ = 1, 36 do A.step_projectiles(0.10) end
assert(#(S.nuke_clouds or {}) == 0, "3D nuclear mushroom clouds rise and despawn cleanly after 3.2s")
reset_inputs(); update(0.05)
assert(S.contract_phase == "EXTRACT", "Eliminating OVERLORD Boss completes Assassinate contract -> EXTRACT")

-- 14e. Living Off-Duty Jumpship Crewmates & Leisure Lounge Jukebox Track Cycling!
S.career.active_crew = 1
A.enter_stage("jumpship")
local juke0 = S.juke_track or 0
S.px, S.pz = 31.0, 14.2
reset_inputs(); pressed_map.interact = true; update(0.05)
assert(S.juke_track == (juke0 % 3) + 1, "Jumpship Heavy Metal Jukebox cycled track")
-- Walk to off-duty C6P in Jumpship Cantina (-21.2, -24.2) -> talk!
S.px, S.pz = -23.2, -22.0
reset_inputs(); update(0.05)
assert(S.act_pri:find("TALK"), "Approaching off-duty Jumpship crewmate prompts TALK")
reset_inputs(); pressed_map.interact = true; update(0.05)
-- Walk to Cantina ('hab' cluster) and Pilot Cabins to verify off-duty crew refresh on pilot switch!
S.px, S.pz = -27.5, 6.0
reset_inputs(); pressed_map.interact = true; update(0.05)
assert(S.career.active_crew == 1 and #(S.js_npcs or {}) >= 1, "Jumpship off-duty crewmates synced cleanly")

-- ---------------------------------------------------------------------------
-- 15. Phase 11: Reticle Gunnery, Directional Armor, Chassis Signatures, Jets/Dash,
--     LOCUST/SHADOW ECM, Boss Pylons, Hot-Drops, Silos, Weather, EMP Nukes, Salvage & Convoy/Defense
-- ---------------------------------------------------------------------------
S.settings.difficulty = "mercenary"
S.settings.assist_dmg = false
S.settings.assist_heat = false
S.selected_planet = 1
S.career.active_crew = 2 -- C6P
S.dropship_landed = true
A.build_planet_surface(S.solar.planets[1])
A.enter_stage("mech_cockpit")
for k = 1, 5 do S.squad[k].startup_stage = 3 end
local pm11 = S.squad[2]
local foe11 = S.enemies[1]
pm11.x, pm11.z, pm11.leg_yaw, pm11.torso_yaw = 0.0, -90.0, 0.0, 48.0
foe11.x, foe11.z, foe11.leg_yaw, foe11.torso_yaw = 0.0, -135.0, 180.0, 0.0

-- 15a. Reticle-Cone Gunnery (±18°) & Voxel Cover Chipping vs DRDOOM Railgun Pierce!
local hp_cone0 = foe11.zones.CT.a
assert(A.fire_mech_primary(pm11, foe11, "CT", S.pk.planet), "primary fires downrange even when target is outside ±18° cone")
assert(foe11.zones.CT.a == hp_cone0, "target outside ±18° reticle cone takes 0 auto-lock damage")
pm11.torso_yaw = 0.0; pm11.fire_cd = 0.0; pm11.heat = 0.0
local vox1 = S.voxels[1]
local chips0 = _G._u_vox_chips or 0
_G._u_ray_hit = { distance = 8.0, entity = vox1.ent, point = { vox1.x + 2.0, 3.0, vox1.z + 2.0 } }
assert(A.fire_mech_primary(pm11, foe11, "CT", S.pk.planet))
assert(foe11.zones.CT.a == hp_cone0 and (_G._u_vox_chips or 0) > chips0, "raycast cover blocks C6P cannon & chips 1.5m voxel divot")
-- Switch to DRDOOM (crew 3): railgun pierces light raycast cover at 1.4x range!
S.career.active_crew = 3
local doom = S.squad[3]
doom.x, doom.z, doom.leg_yaw, doom.torso_yaw, doom.fire_cd, doom.heat = 0.0, -90.0, 0.0, 0.0, 0.0, 0.0
assert(A.fire_mech_primary(doom, foe11, "CT", S.pk.planet))
assert(foe11.zones.CT.a < hp_cone0, "DRDOOM railgun pierces light raycast cover")
_G._u_ray_hit = nil
-- Also test plasma bolt blocked by raycast cover!
A.spawn_plasma_bolt(foe11, doom, "CT", S.pk.planet)
_G._u_ray_hit = { distance = 0.2, entity = vox1.ent, point = { 0.0, 4.0, -120.0 } }
A.step_projectiles(0.05)
assert(#(S.plasma_bolts or {}) == 0, "traveling plasma bolt blocked cleanly by raycast cover")
_G._u_ray_hit = nil

-- 15b. Directional Armor: 1.6x Rear Backstab (>120°) & 45°..120° Shield-Siding + FOENX 0.55x Bulwark!
local dummy_f = A.create_mech_state(1, true, 0.0, 0.0, 180.0, S.data, 0, nil, 1, "DREAD")
local dummy_b = A.create_mech_state(2, true, 0.0, 0.0, 0.0, S.data, 0, nil, 1, "DREAD")
A.resolve_directional_hit(0.0, 20.0, false, dummy_f, "CT", 20.0, S.pk.planet) -- Front (180° faces +Z)
A.resolve_directional_hit(0.0, 20.0, false, dummy_b, "CT", 20.0, S.pk.planet) -- Rear (0° faces -Z -> shot from +Z is 180° behind!)
local front_lost = dummy_f.zones.CT.max_a - dummy_f.zones.CT.a
local rear_lost  = dummy_b.zones.CT.max_a - dummy_b.zones.CT.a
assert(rear_lost > front_lost * 1.45, "rear-arc backstab (>120°) deals 1.6x bonus damage")
local foenx = S.squad[5]
foenx.x, foenx.z, foenx.leg_yaw, foenx.torso_yaw = 0.0, 0.0, 0.0, -75.0 -- Twist torso -75° so attacker at (0, -20) hits port LT shield!
local fx_ct0, fx_lt0 = foenx.zones.CT.a, foenx.zones.LT.a
local _, _, routed_z = A.resolve_directional_hit(0.0, -20.0, true, foenx, "CT", 30.0, S.pk.planet)
assert(routed_z == "LT" and foenx.zones.CT.a == fx_ct0 and (fx_lt0 - foenx.zones.LT.a) <= 18, "FOENX torso-twist routes CT hit onto port LT bulwark at 0.55x")

-- 15c. All 5 CoreUnit Chassis Weapon Signatures + Forced Enemy Reactor Shutdown & 1.35x HD Execution!
local sig_foe = S.enemies[1]
sig_foe.alive, sig_foe.x, sig_foe.z, sig_foe.leg_yaw, sig_foe.torso_yaw = true, 0.0, -120.0, 180.0, 0.0
for _, zn in ipairs({ "HD", "CT", "LT", "RT", "LA", "RA", "LL", "RL" }) do
    sig_foe.zones[zn].a = sig_foe.zones[zn].max_a
    sig_foe.zones[zn].i = sig_foe.zones[zn].max_i
    sig_foe.zones[zn].lost = false
end
S.career.active_crew = 1 -- XRAY: +25% vuln_t mark
S.squad[1].x, S.squad[1].z, S.squad[1].leg_yaw, S.squad[1].torso_yaw, S.squad[1].fire_cd = 0.0, -90.0, 0.0, 0.0, 0.0
assert(A.fire_mech_primary(S.squad[1], sig_foe, "CT", S.pk.planet) and sig_foe.vuln_t >= 4.0, "XRAY twin pulse marks target (+25% vuln_t)")
S.career.active_crew = 2 -- C6P: spooling rotary dakka
pm11.x, pm11.z, pm11.leg_yaw, pm11.torso_yaw, pm11.fire_cd, pm11.spool, pm11.heat = 0.0, -90.0, 0.0, 0.0, 0.0, 0.0, 0.0
A.fire_mech_primary(pm11, sig_foe, "CT", S.pk.planet)
local cd1 = pm11.fire_cd
pm11.fire_cd = 0.0; pm11.heat = 0.0
A.fire_mech_primary(pm11, sig_foe, "CT", S.pk.planet)
assert(pm11.spool > 0.5 and pm11.fire_cd < cd1, "C6P rotary cannons spool up and cut fire_cd")
S.career.active_crew = 4 -- BLOODMAKER: slag-flamer cooks enemy reactor >= 100% -> 3.2s slumped shutdown!
local bm = S.squad[4]
bm.x, bm.z, bm.leg_yaw, bm.torso_yaw, bm.fire_cd, bm.heat = 0.0, -95.0, 0.0, 0.0, 0.0, 0.0
sig_foe.heat = 90.0; sig_foe.shutdown_t = 0.0
assert(A.fire_mech_primary(bm, sig_foe, "CT", S.pk.planet) and sig_foe.shutdown_t >= 3.0, "BLOODMAKER slag-flamer forces enemy thermal reactor shutdown")
local hd_pre = sig_foe.zones.HD.a + sig_foe.zones.HD.i
A.resolve_directional_hit(0.0, -95.0, false, sig_foe, "HD", 15.0, S.pk.planet)
assert((hd_pre - (sig_foe.zones.HD.a + sig_foe.zones.HD.i)) >= 20, "cooked shutdown enemy takes 1.35x HD execution damage")
S.career.active_crew = 5 -- FOENX: self-mend on primary hit
foenx.x, foenx.z, foenx.leg_yaw, foenx.torso_yaw, foenx.fire_cd, foenx.heat = 0.0, -90.0, 0.0, 0.0, 0.0, 0.0
foenx.zones.LT.a = 10
local lt_b4 = foenx.zones.LT.a
A.fire_mech_primary(foenx, sig_foe, "CT", S.pk.planet)
assert(foenx.zones.LT.a > lt_b4, "FOENX primary hit nano-mends damaged armor")

-- 15d. Jump-Jets (0.45G Horror Moon), Lateral Vector Dash, LT->LA Cascade, Legging Stagger & [R] Cryo-Coolant Flush!
local moon_pl = {
    seed = 5150, name = "Phobos-X", biome_id = "horror_moon", biome = S.data.biomes.horror_moon,
    gravity_g = 0.45, threat_tier = 2, contract = { kind = "fight", title = "Moon Sweep", payout = 32000, done = false },
}
S.solar.planets[1] = moon_pl
S.selected_planet = 1
S.career.active_crew = 2
A.build_planet_surface(moon_pl)
A.enter_stage("mech_cockpit")
for k = 1, 5 do S.squad[k].startup_stage = 3 end
pm11 = S.squad[2]
pm11.x, pm11.z, pm11.jet_fuel = 0.0, -80.0, 100.0
for ei = 1, #S.enemies do S.enemies[ei].x, S.enemies[ei].z = 0.0, -245.0 end
-- Launch mortar at pm11's ground spot (hold order so wingman PD doesn't zap it!), then Jump-Jet above 3.5m!
S.squad_order = "hold"
local m_shooter = S.enemies[1]
m_shooter.mortar_cd = 0.0
assert(A.launch_enemy_mortar(m_shooter, pm11.x, pm11.z, S.pk.planet))
for _ = 1, 11 do
    reset_inputs(); down_map.ui_jet = true; update(0.20)
end
assert(pm11.y > 4.0 and #(S.mortars or {}) == 0 and pm11.zones.CT.a == pm11.zones.CT.max_a, "0.45G Jump-Jet flight clears 3.5m and evades mortar ground blast")
-- Land & test Double-Tap Left + ui_dash_r Lateral Vector Dash!
pm11.y, pm11.vy, pm11.jet_fuel = 0.0, 0.0, 100.0
local x_pre_dash = pm11.x
reset_inputs(); pressed_map.left = true; update(0.05)
reset_inputs(); pressed_map.left = true; update(0.10)
assert(pm11.dash_t > 0.0 and pm11.x < x_pre_dash, "double-tap A triggers port lateral vector dash")
pm11.dash_t, pm11.jet_fuel = 0.0, 100.0
local x_mid = pm11.x
reset_inputs(); pressed_map.ui_dash_r = true; update(0.15)
assert(pm11.x > x_mid, "ui_dash_r triggers starboard lateral vector dash")
-- Sub-system cascade (LT -> LA + +12 heat, RT -> RA) & Legging Stagger (LL -> stagger_t = 1.25)!
local casc_m = A.create_mech_state(1, true, 0.0, 0.0, 0.0, S.data, 0, nil, 1, "SAUCER")
local h0 = casc_m.heat
local lt_lost, _, casc_arm = A.apply_zone_damage(casc_m, "LT", 999.0)
assert(lt_lost and casc_arm == "LA" and casc_m.zones.LA.lost and casc_m.heat >= h0 + 12.0, "destroying LT cascades LA sever and +12 reactor heat")
local _, _, casc_ra = A.apply_zone_damage(casc_m, "RT", 999.0)
assert(casc_ra == "RA" and casc_m.zones.RA.lost, "destroying RT cascades RA sever")
A.apply_zone_damage(casc_m, "LL", 999.0)
assert(A.mech_speed_mult(casc_m) == 0.5 and casc_m.stagger_t >= 1.2, "destroying LL halves permanent speed and triggers 1.25s stagger")
-- Cryo-Coolant Flush ([R] / ui_coolant) clears shutdown & vents -55% heat!
pm11.heat = 96.0; pm11.shutdown_t = 2.5; pm11.coolant = 2
reset_inputs(); pressed_map.ui_coolant = true; update(0.05)
assert(pm11.shutdown_t == 0.0 and pm11.heat <= 42.0 and pm11.coolant == 1, "Cryo-Coolant Flush clears shutdown and vents 55% heat")

-- 15e. Mid-Air Mortar Skeet-Shoot (+150 C-B), ESCORT Wingman Auto-PD, & Directional Hit-Indicator Arc (@JENS_UI3)!
m_shooter.alive = true; m_shooter.mortar_cd = 0.0; m_shooter.x, m_shooter.z = 0.0, -130.0
pm11.x, pm11.z, pm11.y, pm11.leg_yaw, pm11.torso_yaw, pm11.fire_cd, pm11.heat = 0.0, -80.0, 0.0, 0.0, 0.0, 0.0, 0.0
assert(A.launch_enemy_mortar(m_shooter, 0.0, -86.0, S.pk.planet))
A.step_projectiles(0.50)
local cb_skeet0 = S.career.cbills
assert(A.fire_mech_primary(pm11, nil, "CT", S.pk.planet))
assert(#(S.mortars or {}) == 0 and S.career.cbills >= cb_skeet0 + 150, "mid-air mortar skeet-shoot destroys shell and awards +150 C-Bills")
-- Wingman ESCORT auto-PD intercepts incoming mortar!
S.squad_order = "escort"; S.ally_pd_cd = 0.0
S.squad[1].alive = true; S.squad[1].startup_stage = 3; S.squad[1].x, S.squad[1].z = -8.0, -82.0
m_shooter.mortar_cd = 0.0
assert(A.launch_enemy_mortar(m_shooter, 0.0, -84.0, S.pk.planet))
A.step_projectiles(0.40)
reset_inputs(); update(0.10)
assert(#(S.mortars or {}) == 0 and S.ally_pd_cd > 5.0, "ESCORT wingman point-defense laser intercepts incoming mortar")
-- Enemy flank hit populates S.last_hit_ang & @JENS_UI3 telemetry!
A.resolve_directional_hit(-25.0, -80.0, true, pm11, "LT", 8.0, S.pk.planet)
reset_inputs(); update(0.02)
local saw_ui3_hit = false
for i = #telemetry_logs, math.max(1, #telemetry_logs - 12), -1 do
    if telemetry_logs[i]:find("^@JENS_UI3|") and telemetry_logs[i]:match("^@JENS_UI3|%d+|%d+|%a+|%-?%d+|") then
        saw_ui3_hit = true; break
    end
end
assert(S.last_hit_t > 0.0 and saw_ui3_hit, "@JENS_UI3 emits directional hit angle for cockpit visor arc")

-- 15f. LOCUST Melee Berserker, SHADOW ECM Sniper (95m Jam vs 35m ECCM Burn-Through), OVERLORD Shield Pylons & Hot-Drop!
local patrol11_pl = {
    seed = 5252, name = "Shadow-Ridge", biome_id = "desert", biome = S.data.biomes.desert,
    gravity_g = 1.0, threat_tier = 5, contract = { kind = "patrol", title = "Patrol", payout = 42000, done = false },
}
S.solar.planets[1] = patrol11_pl
A.build_planet_surface(patrol11_pl) -- Spawns SAUCER, LOCUST (#2), SHADOW (#3), OVERLORD (#4)!
A.enter_stage("mech_cockpit")
for k = 1, 5 do S.squad[k].startup_stage = 3 end
pm11 = S.squad[S.career.active_crew]
local locust, shadow = S.enemies[2], S.enemies[3]
assert(locust.archetype == "LOCUST" and shadow.archetype == "SHADOW", "Tier-5 Patrol spawns both LOCUST Berserker and SHADOW ECM Sniper")
locust.x, locust.z = 0.0, -94.0
shadow.x, shadow.z = 0.0, -150.0
pm11.x, pm11.z = 0.0, -80.0 -- 14m from LOCUST (<=18.5m melee!) and 70m from SHADOW (in 35..95m ECM dome!)
reset_inputs(); update(0.25)
assert(locust.melee_cd > 0.0, "LOCUST Berserker rushes inside 18.5m and executes twin-scythe melee cleave")
assert(S.ecm_jammed == true, "SHADOW ECM Jamming Dome scrambles lock between 35m and 95m")
for _ = 1, 4 do A.step_enemy_mech(shadow, pm11, 0.25, 1.0, S.pk.planet, true) end
assert(#(S.plasma_bolts or {}) >= 1, "SHADOW ECM Sniper fires high-velocity 92 m/s violet sniper bolt after telegraph")
pm11.x, pm11.z = 0.0, -130.0 -- 20m from SHADOW (<=35m ECCM burn-through!)
reset_inputs(); update(0.10)
assert(S.ecm_jammed == false, "closing inside 35m burns through SHADOW ECM jamming")

-- Multi-Phase OVERLORD Boss Shield Pylons (0.20x DR -> destroy pylons -> <45% CT Enrage 3-mortar fan + Hot-Drop lifecycle)!
local boss11_pl = {
    seed = 8080, name = "Citadel-Prime", biome_id = "volcanic", biome = S.data.biomes.volcanic,
    gravity_g = 1.15, threat_tier = 4, contract = { kind = "assassinate", title = "Slay Overlord", payout = 54000, done = false },
}
S.solar.planets[2] = boss11_pl
S.selected_planet = 2
A.build_planet_surface(boss11_pl)
A.enter_stage("mech_cockpit")
for k = 1, 5 do S.squad[k].startup_stage = 3 end
pm11 = S.squad[S.career.active_crew]
local boss11 = nil
for i = 1, #S.enemies do if S.enemies[i].is_boss then boss11 = S.enemies[i] end end
assert(boss11 and A.count_live_pylons() == 3, "Tier-4 Assassinate spawns 3 Boss Shield Generator Pylons")
assert(A.build_radar_csv(pm11):find("P:"), "Radar emits 'P' blip for live Shield Pylons")
local b_ct0 = boss11.zones.CT.a
A.resolve_directional_hit(0.0, -200.0, false, boss11, "CT", 50.0, S.pk.planet)
local shielded_loss = b_ct0 - boss11.zones.CT.a
assert(shielded_loss <= 12, "live Shield Pylons grant 80% damage reduction to OVERLORD")
-- Shoot Pylon 1 with reticle primary fire, cleave Pylon 2 with melee, and overload Pylon 3 with Mk-II EMP Nuke!
local py1, py2, py3 = S.shield_pylons[1], S.shield_pylons[2], S.shield_pylons[3]
pm11.x, pm11.z, pm11.leg_yaw, pm11.torso_yaw = py1.x, py1.z + 10.0, 0.0, 0.0
for _ = 1, 6 do pm11.fire_cd = 0.0; pm11.heat = 0.0; A.fire_mech_primary(pm11, nil, "CT", S.pk.planet) end
assert(not py1.alive, "direct reticle fire destroys Shield Pylon #1")
S.career.active_crew = 1 -- XRAY has Claymore melee!
local xr = S.squad[1]
xr.x, xr.z, xr.leg_yaw, xr.torso_yaw = py2.x, py2.z + 8.0, 0.0, 0.0
xr.melee_cd = 0.0; A.fire_mech_melee(xr, nil, "CT", S.pk.planet)
assert(not py2.alive, "melee cleave shatters Shield Pylon #2")
-- Toggle Warhead to EMP ([G] / ui_warhead) and detonate on Pylon 3 + Voxel Tower -> $0 collateral fine!
S.collateral_cbills = 0
reset_inputs(); pressed_map.ui_warhead = true; update(0.02)
assert(S.nuke_type == "emp", "ui_warhead toggled warhead to Mk-II Clean EMP")
A.detonate_mini_nuke(py3.x, py3.z, S.pk.planet, "emp")
assert(not py3.alive and A.count_live_pylons() == 0 and S.collateral_cbills == 0, "Mk-II EMP overloads Pylon #3 with $0 collateral fine")
assert(boss11.shutdown_t >= 4.0 and boss11.emp_t >= 10.0, "Mk-II EMP stuns nearby enemy reactor for 4.5s")
reset_inputs(); pressed_map.p2_right = true; update(0.02)
assert(S.nuke_type == "fission", "p2_right toggled warhead back to Mk-IV Fission")
-- Trigger Boss Phase 2 (<45% CT HP) -> 3-mortar fan barrage + Corporate Hot-Drop lifecycle!
boss11.shutdown_t = 0.0; boss11.mortar_cd = 0.0; boss11.zones.CT.a = 0; boss11.zones.CT.i = math.floor(boss11.zones.CT.max_i * 0.30)
xr.x, xr.z = boss11.x, boss11.z + 55.0
A.step_enemy_mech(boss11, xr, 0.20, 1.0, S.pk.planet)
assert(boss11.enraged and #(S.mortars or {}) >= 3 and S.hotdrop ~= nil, "OVERLORD Phase 2 fires 3-mortar fan and summons Corporate Hot-Drop")
for _ = 1, 28 do A.step_hotdrop(0.20) end
assert(S.hotdrop == nil, "Corporate Assault Dropship descended, deployed hunter-killers, and ascended cleanly")

-- 15g. Cryo-Nitrogen & Promethium Silos + Volcanic Magma Vent Eruption + Glacial Rain & Molten Crater Heat!
local cryo_s, fuel_s = S.hazard_silos[1], S.hazard_silos[2]
xr.x, xr.z, xr.heat = cryo_s.x + 4.0, cryo_s.z, 75.0
local chill_foe = S.enemies[1]
chill_foe.alive = true; chill_foe.x, chill_foe.z, chill_foe.cryo_t = cryo_s.x - 4.0, cryo_s.z, 0.0
A.damage_hazard_silo(cryo_s, 99.0)
assert(xr.heat <= 26.0 and chill_foe.cryo_t >= 4.0 and A.mech_speed_mult(chill_foe) <= 0.5, "Cryo-Nitrogen Silo flash-cools ally and freezes enemy")
A.damage_hazard_silo(fuel_s, 99.0)
assert(#(S.molten_zones or {}) >= 1, "Volatile Promethium Silo spawns 10s burning hazard zone")
xr.x, xr.z, xr.y, xr.heat = fuel_s.x, fuel_s.z, 0.0, 20.0
A.step_mech_sim(xr, 0.50, { pocket = S.pk.planet }, 1.0, false)
assert(xr.heat > 28.0, "standing in burning/molten slag zone heats Mech reactor")
-- Volcanic telegraphed magma vent eruption!
S.vent_cd = 0.02; S.magma_vent = nil
A.step_planet_hazards_and_contracts(0.10)
assert(S.magma_vent ~= nil, "Volcanic biome telegraphs magma vent danger ring")
xr.x, xr.z, xr.y = S.magma_vent.x, S.magma_vent.z, 0.0
local h_vent0 = xr.heat
for _ = 1, 10 do A.step_planet_hazards_and_contracts(0.20) end
assert(S.magma_vent == nil and xr.heat > h_vent0 + 20.0, "Volcanic magma vent erupts after 1.8s telegraph")
-- Glacial storm rain & 140m sensor range!
local glac_pl = {
    seed = 6060, name = "Frost-9", biome_id = "glacial", biome = S.data.biomes.glacial,
    gravity_g = 1.0, threat_tier = 2, contract = { kind = "fight", title = "Glacial Sweep", payout = 34000, done = false },
}
S.solar.planets[2] = glac_pl
A.build_planet_surface(glac_pl)
local rain0 = _G._u_rain_steps or 0
A.step_planet_hazards_and_contracts(0.20)
assert((_G._u_rain_steps or 0) > rain0, "Glacial storm biome drives eng.sim.rain")
draw() -- Exercise Phase 11 cockpit HUD labels (JETS, COOL, FIS/EMP, WIND/ECM/SHLD)!

-- 15h. Precision Salvage Crates (HD Headcap), Wingman FOCUS Combo, & Kinetic Convoy / Defense Contracts (Win + Fail)!
A.enter_stage("mech_cockpit")
for k = 1, 5 do S.squad[k].startup_stage = 3 end
xr = S.squad[S.career.active_crew]
local sal_foe = S.enemies[1]
sal_foe.zones.HD.a = 0; sal_foe.zones.HD.i = 5
A.resolve_directional_hit(xr.x, xr.z, false, sal_foe, "HD", 40.0, S.pk.planet)
assert(not sal_foe.alive and not sal_foe.zones.CT.lost and #(S.salvage_crates or {}) >= 1, "HD headcap spawns intact Precision Salvage Crate")
local sc1 = S.salvage_crates[1]
local cb_sal0, nk_sal0 = S.career.cbills, xr.nukes
xr.x, xr.z = sc1.x, sc1.z
A.step_planet_hazards_and_contracts(0.10)
assert(sc1.claimed and S.career.cbills >= cb_sal0 + 2500 and xr.nukes == nk_sal0 + 1, "Precision Salvage Crate awards +2,500 C-B and +1 Mini-Nuke")

-- Wingman [Q] FOCUS Target Combo across squad!
S.focus_combo_cd = 0.0
local combo_tgt = S.enemies[2]
combo_tgt.alive = true; xr.zones.CT.a = xr.zones.CT.a - 20; xr.jet_fuel = 40.0
local n_combo = A.trigger_wingman_focus_combo(combo_tgt, S.pk.planet)
assert(n_combo >= 3 and xr.jet_fuel >= 70.0 and S.focus_combo_cd > 10.0, "Wingman FOCUS combo fires signature squad abilities")

-- Kinetic Contract #5: Armored Bullion Convoy Ambush (escape failure + all-destroyed victory)!
local conv_pl = {
    seed = 7171, name = "Dune-Run", biome_id = "desert", biome = S.data.biomes.desert,
    gravity_g = 1.0, threat_tier = 3, contract = { kind = "convoy", title = "Convoy Intercept: Dune-Run", payout = 46000, done = false },
}
S.solar.planets[1] = conv_pl
S.selected_planet = 1
A.build_planet_surface(conv_pl)
A.enter_stage("mech_cockpit")
for k = 1, 5 do S.squad[k].startup_stage = 3 end
assert(#(S.convoy or {}) == 3 and A.get_current_objective() == "obj_convoy" and A.build_radar_csv(S.squad[1]):find("C:"), "Convoy contract spawns 3 crawlers with 'C' radar blips")
S.convoy[1].z = -565.0
reset_inputs(); update(0.05)
assert(S.ui_mode == "failed" and S.fail_reason == "convoy", "Convoy escaping past -560m triggers convoy failure")
A.retry_contract()
for k = 1, 5 do S.squad[k].startup_stage = 3 end
for ci = 1, #S.convoy do A.damage_convoy_crawler(S.convoy[ci], 500.0) end
reset_inputs(); update(0.05)
assert(S.contract_phase == "EXTRACT", "Destroying all 3 Convoy Crawlers completes Convoy contract -> EXTRACT")

-- Kinetic Contract #6: Seismic Thumper Rig Defense (rig destroyed failure + Wave 2 Hot-Drop & timer victory)!
local def_pl = {
    seed = 8181, name = "Thump-Site", biome_id = "scrapyard", biome = S.data.biomes.scrapyard,
    gravity_g = 1.0, threat_tier = 3, contract = { kind = "defense", title = "Thumper Defense: Thump-Site", payout = 45000, done = false },
}
S.solar.planets[1] = def_pl
A.build_planet_surface(def_pl)
A.enter_stage("mech_cockpit")
for k = 1, 5 do S.squad[k].startup_stage = 3 end
assert(S.thumper and A.get_current_objective() == "obj_defense" and A.build_radar_csv(S.squad[1]):find("T:"), "Defense contract spawns Seismic Thumper with 'T' radar blip")
S.thumper.hp = 0.0
reset_inputs(); update(0.05)
assert(S.ui_mode == "failed" and S.fail_reason == "defense", "Destroyed Thumper Rig triggers defense failure")
A.retry_contract()
for k = 1, 5 do S.squad[k].startup_stage = 3 end
S.thumper.timer = 25.2
A.step_planet_hazards_and_contracts(0.50)
assert(S.thumper.wave == 2 and S.hotdrop ~= nil, "Thumper crossing 25s triggers Wave 2 Corporate Hot-Drop")
S.thumper.timer = 0.05
reset_inputs(); update(0.10)
assert(S.contract_phase == "EXTRACT", "Protecting Seismic Thumper to 0s completes Defense contract -> EXTRACT")

-- ---------------------------------------------------------------------------
-- 16. CoreUnit Arena Mode: 4 Maps, 5 Escalating Waves, Bot-vs-Bot AI, CRT Cabinets, 6-Bit Web Cmds & Clean Exit
-- ---------------------------------------------------------------------------
-- 16a. Diegetic CRT Arcade Cabinets in The Rusty Reactor Bar & Jumpship Hydro-Pool Lounge
S.arena = nil
local prev_pl16 = S.selected_planet
A.enter_stage("station")
S.px, S.pz = -9.4, -7.8
reset_inputs(); pressed_map.jump = true; update(0.05) -- cycles Arena map on Bar CRT cabinet
assert(A.arena_cfg().map_idx == 2, "Bar CRT Arcade [Space/Jump] cycles Arena map")
reset_inputs(); pressed_map.interact = true; update(0.05) -- launches Arena directly from Bar CRT!
assert(S.arena and S.arena.active and S.arena.map_idx == 2 and S.stage == "mech_cockpit", "Bar CRT Arcade deploys Arena Mode")
A.exit_arena()
assert(S.arena == nil and S.stage == "station" and S.selected_planet == prev_pl16, "A.exit_arena restores station & career planet")

-- Jumpship Leisure Hydro-Pool CRT Arcade cabinet
S.shuttle_dock = "jumpship"; A.enter_stage("jumpship")
S.px, S.pz = 31.2, 18.6
reset_inputs(); pressed_map.jump = true; update(0.05)
assert(A.arena_cfg().map_idx == 3, "Jumpship CRT Arcade cycles Arena map")
reset_inputs(); pressed_map.interact = true; update(0.05)
assert(S.arena and S.arena.active and S.arena.map_idx == 3, "Jumpship CRT Arcade deploys Arena Mode")
A.exit_arena()

-- 16b. 6-Bit Web Command Bus (ui_cmd_hi + p3_*) & Arena Config Commands 32..50
A.dispatch_web_cmd(33); A.dispatch_web_cmd(34); A.dispatch_web_cmd(35); A.dispatch_web_cmd(36); A.dispatch_web_cmd(50)
assert(A.arena_cfg().bot_watch == true and A.arena_cfg().bot_skill == "ace", "Arena cycle cmds 33..36 & 50 updated config")
A.dispatch_web_cmd(38); A.dispatch_web_cmd(46); A.dispatch_web_cmd(47) -- Map 1, FOENX (5), Solo (1)
assert(A.arena_cfg().map_idx == 1 and A.arena_cfg().crew_idx == 5 and A.arena_cfg().squad_size == 1, "Direct Arena select cmds 38/46/47 worked")
A.dispatch_web_cmd(48); assert(A.arena_cfg().squad_size == 3)
A.dispatch_web_cmd(49); assert(A.arena_cfg().squad_size == 5)
-- Test real 6-bit bitmask polling through poll_web_cmd (cmd 32 = ui_cmd_hi!)
reset_inputs(); down_map.ui_cmd_hi = true; update(0.02)
assert(S.arena and S.arena.active and S.stage == "mech_cockpit", "6-bit ui_cmd_hi bit 32 launched Arena via poll_web_cmd")
A.dispatch_web_cmd(36); A.dispatch_web_cmd(50) -- toggle live bot_watch & bot_skill while active
A.dispatch_web_cmd(3) -- Arena rematch via cmd 3
assert(S.arena and S.arena.active and S.arena.wave == 1, "cmd 3 triggers Arena rematch while active")
A.dispatch_web_cmd(4) -- Arena exit via cmd 4
assert(S.arena == nil and S.stage == "station", "cmd 4 triggers clean Arena exit while active")

-- 16c. Exercise all 4 Arena maps, Bot AI skills (novice/human/ace), Silos, Reinforcements, Pylons, Wave Clear & Arena Win/Fail HUD!
for mi = 1, 4 do
    local sz = (mi == 1) and 1 or ((mi == 2) and 3 or 5)
    local sk = (mi == 1) and "novice" or ((mi == 2) and "human" or "ace")
    A.build_arena_map({ map_idx = mi, crew_idx = mi, squad_size = sz, bot_watch = true, bot_skill = sk, seed = 6100 + mi })
    assert(S.arena and S.arena.active and #(S.arena.obstacles or {}) >= 4 and #(S.hazard_silos or {}) == 4, "Arena map #" .. mi .. " built cover & silos")
    assert(A.get_current_objective() == "obj_arena", "Arena reports obj_arena objective")
    -- Step Bot Watch & Player update() + draw() HUD
    reset_inputs(); update(0.25); draw()
    -- Trigger C6P solo nuke & FOENX solo/squad nano-weld + hazard avoidance + silo pop branches!
    local lead = S.squad[S.career.active_crew]
    if mi == 1 then
        assert(S.squad[1].parts ~= nil and S.squad[2].parts == nil and S.squad[3].parts == nil, "Solo Arena only spawns visuals for the deployed CoreUnit Mech")
        -- Exercise FOENX Solo self-weld + mortar/molten hazard evasion + novice branch
        A.build_arena_map({ map_idx = 1, crew_idx = 5, squad_size = 1, bot_watch = true, bot_skill = "human", seed = 6201 })
        local fm = S.squad[5]
        fm.zones.CT.a = math.floor(fm.zones.CT.max_a * 0.40); fm.fire_cd = 0.0; fm.heat = 10.0
        S.mortars = { { is_ally = false, tx = fm.x, tz = fm.z, rad = 8.0, t = 0.5, dur = 1.5, x0 = 0, z0 = -40 } }
        A.step_coreunit_bot(fm, 0.10, 1.0, S.pk.planet, "human", false)
        S.mortars = {}
        -- Also test C6P solo nuke branch & Cryo silo popping
        A.build_arena_map({ map_idx = 1, crew_idx = 2, squad_size = 1, bot_watch = true, bot_skill = "ace", seed = 6202 })
        local cm = S.squad[2]
        cm.heat = 70.0; cm.fire_cd = 0.0; cm.x, cm.z = S.hazard_silos[1].x + 5.0, S.hazard_silos[1].z
        A.step_coreunit_bot(cm, 0.10, 1.0, S.pk.planet, "ace", false)
    elseif mi == 3 then
        -- Exercise mid-wave reinforcement queue & wave clear resupply breather -> Wave 2!
        assert(#(S.arena.reinforce_q or {}) >= 1, "Squad Wave 1 has mid-wave reinforcement queue")
        for ei = 1, 3 do if S.enemies[ei] and S.enemies[ei].alive then A.apply_zone_damage(S.enemies[ei], "CT", 9999.0) end end
        A.step_arena_sim(0.10, false) -- deploys reinforcements!
        S.arena.reinforce_q = {}
        for ei = 1, #S.enemies do if S.enemies[ei] and S.enemies[ei].alive then A.apply_zone_damage(S.enemies[ei], "CT", 9999.0) end end
        A.step_arena_sim(0.10, false) -- triggers wave clear breather & resupply!
        assert(S.arena.wave_pause_t > 0.0, "Wave clear starts resupply breather")
        A.step_arena_sim(3.5, false) -- spawns Wave 2!
        assert(S.arena.wave == 2, "Wave 2 spawned after breather")
        -- Exercise Bot Watch Tab cycle + E manual takeover + Player mode Arena step!
        reset_inputs(); pressed_map.switch_crew = true; update(0.05)
        reset_inputs(); pressed_map.interact = true; update(0.05)
        assert(S.arena.bot_watch == false, "Pressing E in Bot Watch hands manual cockpit control to player")
        reset_inputs(); update(0.10); draw()
    end
end

-- 16d. Wave 5 Overlord + Shield Pylons -> Arena Champion Victory overlay (draw + Enter rematch) AND Arena Defeat overlay (draw + E exit)!
A.build_arena_map({ map_idx = 2, crew_idx = 1, squad_size = 5, bot_watch = true, bot_skill = "ace", seed = 6300 })
A.spawn_arena_wave(5, false)
assert(A.count_live_pylons() == 3, "Squad Wave 5 spawns 3 Shield Pylons")
-- Exercise bot targeting Shield Pylons (EMP nuke + cannon!)
local b1 = S.squad[1]; b1.fire_cd = 0.0; b1.nuke_cd = 0.0; b1.heat = 10.0; b1.nukes = 2
A.step_coreunit_bot(b1, 0.10, 1.0, S.pk.planet, "ace", false)
for pi = 1, #S.shield_pylons do A.damage_shield_pylon(S.shield_pylons[pi], 500.0) end
S.arena.reinforce_q = {}
for ei = 1, #S.enemies do if S.enemies[ei].alive then A.apply_zone_damage(S.enemies[ei], "CT", 9999.0) end end
A.step_arena_sim(0.10, false)
assert(S.arena.result == "win" and S.ui_mode == "arena_win" and S.arena.prize > 3500, "Clearing Wave 5 triggers Arena Champion victory")
draw()
reset_inputs(); pressed_map.jump = true; update(0.05) -- Space cycles Arena map & launches rematch!
assert(S.arena.active and S.ui_mode == "playing" and S.arena.wave == 1 and S.arena.map_idx == 3, "Space on Arena Win overlay launches next Arena map")
-- Trigger Arena Defeat overlay -> E retries -> trigger Defeat -> Tab exits cleanly back to Bar!
for si = 1, 5 do if S.squad[si] then S.squad[si].alive = false end end
A.step_arena_sim(0.10, false)
assert(S.arena.result == "fail" and S.ui_mode == "arena_fail", "All allies destroyed triggers Arena Defeat overlay")
draw()
reset_inputs(); pressed_map.interact = true; update(0.05)
assert(S.arena.active and S.ui_mode == "playing" and S.arena.wave == 1, "Interact on Arena overlay launches rematch")
for si = 1, 5 do if S.squad[si] then S.squad[si].alive = false end end
A.step_arena_sim(0.10, false)
reset_inputs(); pressed_map.switch_crew = true; update(0.05)
assert(S.arena == nil and S.stage == "station" and S.ui_mode == "playing", "Tab on Arena overlay returns cleanly to Bar")

-- 16e. Full CoreUnit 5-Role Doctrine verification (FOENX medic tether/heal, XRAY focus combo + vuln mark, BLOODMAKER peel, DRDOOM snipe, C6P nuke, custom waves & death_order)
local custom_w = { {
    label = "Stress Unit Test",
    squad = { "LOCUST", "SHADOW", "DREAD" },
    hp_scale = 1.0, dmg_scale = 1.0, pylons = 1, pylons_exact = 1, pylon_hp = 90,
    resupply = { heal = 0, coolant = 0, nukes = 0, silos = false },
} }
A.build_arena_map({ map_idx = 1, crew_idx = 1, squad_size = 5, bot_watch = true, bot_skill = "ace", seed = 6400, skip_vis = true, waves = custom_w, role_doctrine = true })
assert(S.arena.max_waves == 1 and S.arena.role_doctrine == true and #S.shield_pylons == 1, "custom stress wave + exact pylon count initialized")
-- DRDOOM counter-snipes Shield Pylon
local dr, py1 = S.squad[3], S.shield_pylons[1]
dr.x, dr.z, dr.fire_cd, dr.heat = py1.x, py1.z + 40.0, 0.0, 10.0
dr.leg_yaw, dr.torso_yaw = 0.0, 0.0
A.step_coreunit_bot(dr, 0.05, 1.0, S.pk.planet, "ace", true)
assert(S.arena.role_stats.snipes >= 1, "DRDOOM pylon snipe recorded in role_stats")
A.damage_shield_pylon(py1, 500.0) -- drop pylon so XRAY combo fires cleanly on unshielded enemies
-- XRAY marks & calls Focus Combo (sets +25% vuln_t on target even as caller_idx=1!)
local xr, em1 = S.squad[1], S.enemies[1]
S.focus_combo_cd = 0.0
A.step_coreunit_bot(xr, 0.05, 1.0, S.pk.planet, "ace", true)
assert(S.arena.role_stats.combos >= 1 and S.arena.focus_target and (S.arena.focus_target.vuln_t or 0) > 0, "XRAY Focus Combo applied +25% vuln mark")
-- FOENX chases wounded frontline ally (>42m) then beams Nano-Weld within 48m!
local fx, bm = S.squad[5], S.squad[4]
bm.zones.CT.a = math.floor(bm.zones.CT.max_a * 0.45)
fx.x, fx.z, fx.fire_cd, fx.bot_cd, fx.heat = bm.x + 58.0, bm.z, 0.0, 0.0, 10.0
A.step_coreunit_bot(fx, 0.05, 1.0, S.pk.planet, "ace", true)
assert(fx.bot_jet == true, "FOENX uses jump-jets to close >56m gap to wounded ally")
fx.x, fx.z, fx.fire_cd, fx.heat = bm.x + 25.0, bm.z, 0.0, 10.0
local h0 = S.arena.role_stats.heals
A.step_coreunit_bot(fx, 0.05, 1.0, S.pk.planet, "ace", true)
assert(S.arena.role_stats.heals > h0 and S.arena.role_stats.hp_healed >= 18, "FOENX Nano-Weld healed wounded ally")
-- BLOODMAKER peels enemy near FOENX with zero-heat melee cleave & C6P nukes enemy cluster!
em1.x, em1.z = fx.x + 8.0, fx.z
bm.x, bm.z, bm.melee_cd = em1.x + 6.0, em1.z, 0.0
A.step_coreunit_bot(bm, 0.05, 1.0, S.pk.planet, "ace", true)
assert(S.arena.role_stats.peels >= 1, "BLOODMAKER melee peel recorded")
local c6, em2, em3 = S.squad[2], S.enemies[2], S.enemies[3]
em2.x, em2.z = 0.0, -30.0
em3.x, em3.z = 4.0, -30.0
c6.x, c6.z, c6.nukes, c6.nuke_cd, c6.heat = 0.0, 10.0, 2, 0.0, 10.0
S.arena.nuke_cd = 0.0
A.step_coreunit_bot(c6, 0.05, 1.0, S.pk.planet, "ace", true)
assert(S.arena.role_stats.nukes_c6p >= 1, "C6P cluster Mini-Nuke recorded")
-- Enemy overheat + ally death_order tracking
local live_em = em3.alive and em3 or (em2.alive and em2 or em1)
if live_em and live_em.alive then
    live_em.heat = 95.0; live_em.shutdown_t = 0.0
    A.resolve_directional_hit(bm.x, bm.z, false, live_em, "CT", 10.0, S.pk.planet, 16.0)
    assert(S.arena.role_stats.overheats >= 1, "reactor overheat shutdown recorded")
end
A.resolve_directional_hit(0.0, -30.0, true, bm, "CT", 9999.0, S.pk.planet)
assert(#S.arena.death_order >= 1 and S.arena.death_order[1] == "BLOODMAKER", "casualty fall order recorded")
A.exit_arena()

assert(_G._u_peak_vis <= 488, "peak concurrent visuals stayed safely below ENG_MAX_ENT_VISUALS=512 (peak=" .. tostring(_G._u_peak_vis) .. ")")
local seen_sfx = {}
for i = 1, #sfx_logs do
    local kind, arg, seq = sfx_logs[i]:match("^@JENS_SFX|([^|]*)|([^|]*)|(%d+)$")
    assert(kind and tonumber(seq), "every @JENS_SFX log carries kind, arg, and anti-dedup sequence counter: " .. tostring(sfx_logs[i]))
    seen_sfx[kind] = (arg ~= "" and arg) or true
end
for _, req_k in ipairs({ "stage_station", "stage_mech_cockpit", "cleave", "jukebox", "nuke", "cannon", "step" }) do
    assert(seen_sfx[req_k], "emitted expected audio event: " .. req_k)
end
assert(type(seen_sfx.stage_mech_cockpit) == "string", "stage_mech_cockpit carries active planet biome_id for soundtrack routing")


