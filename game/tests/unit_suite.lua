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

local telemetry_logs = {}
eng = {
    log = {
        info = function(msg)
            if type(msg) == "string" and msg:find("@JENS_UI|", 1, true) then
                telemetry_logs[#telemetry_logs + 1] = msg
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
        set_mouse_lock = function() return true end,
        mouse_delta = function() return mouse_dx, mouse_dy end,
    },
    xr = { set_mode = function() end },
    scene = {
        spawn = function() next_ent = next_ent + 1; pos_map[next_ent] = { 0, 0, 0 }; return next_ent end,
        despawn = function() return true end,
        set_pocket = function() end,
        get_pocket = function() return 0 end,
        set_parent = function() end,
        set_pos = function(e, x, y, z) pos_map[e] = { x, y, z } end,
        get_pos = function(e) local p = pos_map[e] or { 0, 0, 0 }; return p[1], p[2], p[3] end,
        set_rot_deg = function() end,
        set_scale = function() end,
        set_mesh = function() end,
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
        set_water = function(opts) water_enabled = (opts ~= false); if type(opts) == "table" and opts.level then water_lvl = opts.level end end,
        water_height = function() return water_lvl, water_enabled end,
        add_light = function() return 1 end,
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
        fracture_voxel = function() return { 1 } end,
        slide_move = function(_, x, _, z, dx, dz) return x + dx, z + dz end,
        set_gravity = function() end,
        set_fluid = function() end,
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
    },
    save = {
        write = function(slot, data) saved_slots[slot] = data; return true end,
        read = function(slot) return saved_slots[slot] end,
    },
    i18n = { t = function(k) return locale_tbl[k] or k end },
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
        create_steerable_vehicle = function(_, ent, cfg)
            local v = {
                entity = ent, pocket_id = eng.scene.register_pocket(cfg.pocket),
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
S.px, S.pz = -7.0, -4.5
reset_inputs(); pressed_map.switch_crew = true; update(0.016)
reset_inputs(); pressed_map.interact = true; update(0.016)
assert(S.jumpship_at_planet)
S.px, S.pz = 7.0, -4.5; reset_inputs(); pressed_map.interact = true; update(0.016)
S.px, S.pz = 0.0, 11.2; reset_inputs(); pressed_map.interact = true; update(0.016)
assert(S.stage == "shuttle_walk")
A.enter_stage("jumpship")
S.px, S.pz = 0.0, -13.0; reset_inputs(); pressed_map.interact = true; update(0.016)
assert(S.stage == "dropship_walk")

-- Exercise Dropship Walk: Gantry guard before landing, Return to Jumpship, Bridge Drop, Gantry Climb!
S.dropship_landed = false
S.px, S.pz = S.gantry_spots[1].x, S.gantry_spots[1].z; reset_inputs(); pressed_map.interact = true; update(0.016)
S.px, S.pz = 0.0, 9.0; reset_inputs(); pressed_map.interact = true; update(0.016); assert(S.stage == "jumpship")
A.enter_stage("dropship_walk")
S.px, S.pz = 0.0, -9.5; reset_inputs(); pressed_map.interact = true; update(0.016); assert(S.stage == "dropship_fly")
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
S.enemies[1].x = 0.0
-- Active combat loop: primary fire (including arm sever + kill), Mini-Nuke on voxel tower, AI wingmen + FOENX heal + hostile telegraph, ext_cam, split_2, draw!
S.enemies[1].zones.LA.a = 0; S.enemies[1].zones.LA.i = 5
assert(A.fire_mech_primary(pm, S.enemies[1], "LA", S.pk.planet))
pm.fire_cd = 0.0
S.enemies[1].zones.CT.a = 0; S.enemies[1].zones.CT.i = 5
assert(A.fire_mech_primary(pm, S.enemies[1], "CT", S.pk.planet))
pm.fire_cd = 0.0
A.detonate_mini_nuke(-22.0, -10.0, S.pk.planet)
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
A.enter_stage("jumpship"); S.px, S.pz = -7.0, -4.5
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
