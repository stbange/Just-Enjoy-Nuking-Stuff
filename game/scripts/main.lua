-- Just Enjoy Nuking Stuff (J.E.N.S.) — Seamless 1st-Person Action-MechWarrior Parody
-- Powered by stbange/engine (unbaked external Lua 5.1 + bit.*). MIT Code / CC BY 4.0 Art.

local S = game.state
local A = {}
game.api = A

local ZONES = { "HD", "CT", "LT", "RT", "LA", "RA", "LL", "RL" }
local THROTTLE_FRACS = { [-1] = -0.33, [0] = 0.0, [1] = 0.33, [2] = 0.66, [3] = 1.0 }

-- ---------------------------------------------------------------------------
-- 1. Moddable Game Data Tables (overridable via eng.mod.on("jens:init_data"))
-- ---------------------------------------------------------------------------
function A.default_data()
    return {
        crew = {
            {
                id = 1, name = "Jack Ware", callsign = "XRAY", role = "Commander",
                chassis = "JM-80 Overlord", perk = "uplink", speed = 10.5, turn = 52.0,
                heatsinks = 14.0, start_nukes = 2, armor_mult = 1.10,
                color = { 0.24, 0.44, 0.72, 1.0 }, accent = { 0.96, 0.78, 0.22, 1.0 },
                plate = "assets/textures/callsign_xray.png",
            },
            {
                id = 2, name = "Meza Jocke", callsign = "C6P", role = "Weapons Specialist",
                chassis = "JM-95 DakkaPrime", perk = "nuker", speed = 9.0, turn = 46.0,
                heatsinks = 13.0, start_nukes = 4, armor_mult = 1.25,
                color = { 0.66, 0.30, 0.20, 1.0 }, accent = { 1.00, 0.72, 0.20, 1.0 },
                plate = "assets/textures/callsign_c6p.png",
            },
            {
                id = 3, name = "Dr Ben Hedges", callsign = "DRDOOM", role = "Pilot",
                chassis = "JM-55 WraithJet", perk = "ace", speed = 14.0, turn = 74.0,
                heatsinks = 13.5, start_nukes = 2, armor_mult = 0.90,
                color = { 0.20, 0.54, 0.32, 1.0 }, accent = { 0.45, 0.95, 0.56, 1.0 },
                plate = "assets/textures/callsign_drdoom.png",
            },
            {
                id = 4, name = "Balduin Makau", callsign = "BLOODMAKER", role = "Engineering",
                chassis = "JM-85 ForgeCrusher", perk = "cryo", speed = 9.8, turn = 50.0,
                heatsinks = 21.0, start_nukes = 2, armor_mult = 1.20,
                color = { 0.68, 0.16, 0.22, 1.0 }, accent = { 0.95, 0.34, 0.36, 1.0 },
                plate = "assets/textures/callsign_bloodmaker.png",
            },
            {
                id = 5, name = "Steve Strach", callsign = "FOENX", role = "Medic",
                chassis = "JM-65 Patchwork", perk = "medic", speed = 11.4, turn = 60.0,
                heatsinks = 15.0, start_nukes = 2, armor_mult = 1.00,
                color = { 0.18, 0.58, 0.60, 1.0 }, accent = { 0.42, 0.96, 0.88, 1.0 },
                plate = "assets/textures/callsign_foenx.png",
            },
        },
        biomes = {
            desert = {
                id = "desert", label = "Desert Planet", sky = "mars_dunes",
                heat_mod = 0.70, water = nil, fog_density = 0.011, fog_color = { 0.84, 0.56, 0.34 },
                ground = { 0.78, 0.54, 0.30, 1.0 }, tex = "stone_brick", sun = { 1.45, 1.24, 0.92 },
                temp_c = 46.0, moisture = 0.12, gravity_g = 0.95, vox_col = { 0.82, 0.64, 0.42, 1.0 },
            },
            horror_moon = {
                id = "horror_moon", label = "Horror Moon", sky = "starry_night",
                heat_mod = 1.25, water = nil, fog_density = 0.028, fog_color = { 0.16, 0.24, 0.22 },
                ground = { 0.22, 0.24, 0.28, 1.0 }, tex = "cobble", sun = { 0.55, 0.72, 0.68 },
                temp_c = -18.0, moisture = 0.40, gravity_g = 0.45, vox_col = { 0.34, 0.38, 0.42, 1.0 },
            },
            water = {
                id = "water", label = "Water Planet", sky = "alpine_day",
                heat_mod = 1.15, water = "coastal_clear", fog_density = 0.008, fog_color = { 0.56, 0.78, 0.92 },
                ground = { 0.46, 0.52, 0.44, 1.0 }, tex = "water_caustics", sun = { 1.35, 1.32, 1.24 },
                temp_c = 19.0, moisture = 0.95, gravity_g = 1.02, vox_col = { 0.58, 0.72, 0.78, 1.0 },
            },
            megacity = {
                id = "megacity", label = "Voxel Megacity", sky = "synthwave_city",
                heat_mod = 0.95, water = nil, fog_density = 0.012, fog_color = { 0.44, 0.18, 0.46 },
                ground = { 0.24, 0.26, 0.34, 1.0 }, tex = "sci_fi_panel", sun = { 1.22, 0.96, 1.32 },
                temp_c = 24.0, moisture = 0.42, gravity_g = 1.00, vox_col = { 0.46, 0.54, 0.74, 1.0 },
            },
            volcanic = {
                id = "volcanic", label = "Volcanic Foundry", sky = "sunset_mountains",
                heat_mod = 0.58, water = nil, fog_density = 0.015, fog_color = { 0.64, 0.26, 0.16 },
                ground = { 0.28, 0.18, 0.16, 1.0 }, tex = "lava_cracks", sun = { 1.50, 0.88, 0.56 },
                temp_c = 62.0, moisture = 0.08, gravity_g = 1.15, vox_col = { 0.40, 0.28, 0.26, 1.0 },
            },
            glacial = {
                id = "glacial", label = "Glacial Tundra", sky = "alpine_day",
                heat_mod = 1.40, water = nil, fog_density = 0.010, fog_color = { 0.76, 0.86, 0.96 },
                ground = { 0.82, 0.88, 0.95, 1.0 }, tex = "marble", sun = { 1.25, 1.32, 1.40 },
                temp_c = -32.0, moisture = 0.55, gravity_g = 0.90, vox_col = { 0.72, 0.84, 0.94, 1.0 },
            },
            swamp = {
                id = "swamp", label = "Acid Swamp", sky = "overcast_forest",
                heat_mod = 1.05, water = "murky_swamp", fog_density = 0.022, fog_color = { 0.30, 0.44, 0.26 },
                ground = { 0.26, 0.34, 0.22, 1.0 }, tex = "grass", sun = { 0.95, 1.08, 0.82 },
                temp_c = 29.0, moisture = 0.92, gravity_g = 0.98, vox_col = { 0.42, 0.48, 0.34, 1.0 },
            },
            scrapyard = {
                id = "scrapyard", label = "Scrapyard Moon", sky = "starry_night",
                heat_mod = 1.10, water = nil, fog_density = 0.014, fog_color = { 0.34, 0.26, 0.22 },
                ground = { 0.44, 0.34, 0.26, 1.0 }, tex = "rust_metal", sun = { 1.15, 0.96, 0.80 },
                temp_c = -4.0, moisture = 0.15, gravity_g = 0.55, vox_col = { 0.56, 0.40, 0.30, 1.0 },
            },
        },
        weapons = {
            primary = { damage = 22.0, heat = 11.0, cooldown = 0.36, range = 95.0 },
            mini_nuke = { damage = 95.0, heat = 28.0, cooldown = 1.60, blast_radius = 12.0, vox_radius = 3.2, collateral = 18500 },
            nano_weld = { heal = 18.0, heat = 6.0, cooldown = 0.45, range = 36.0 },
        },
        zone_base = {
            HD = { a = 24, i = 15 }, CT = { a = 68, i = 42 },
            LT = { a = 46, i = 28 }, RT = { a = 46, i = 28 },
            LA = { a = 34, i = 22 }, RA = { a = 34, i = 22 },
            LL = { a = 42, i = 26 }, RL = { a = 42, i = 26 },
        },
        voxel_tower = {
            "########\n#......#\n#......#\n#......#\n#......#\n#......#\n#......#\n###..###",
            "########\n#......#\n#......#\n#......#\n#......#\n#......#\n#......#\n###..###",
            "########\n########\n#......#\n#......#\n#......#\n#......#\n########\n########",
            "########\n#......#\n#......#\n#......#\n#......#\n#......#\n#......#\n########",
            "########\n#......#\n#......#\n#......#\n#......#\n#......#\n#......#\n########",
            "########\n########\n########\n########\n########\n########\n########\n########",
            "..####..\n..#..#..\n..#..#..\n..####..\n........\n........\n........\n........",
        },
        voxel_bunker = {
            "######\n#....#\n#....#\n#....#\n#....#\n##..##",
            "######\n#....#\n#....#\n#....#\n#....#\n##..##",
            "######\n######\n######\n######\n######\n######",
            ".####.\n.#..#.\n.#..#.\n.####.\n......\n......",
        },
    }
end

-- ---------------------------------------------------------------------------
-- 2. Procedural Solar System (5-10 Themed Worlds via eng.gen.*) & Contracts
-- ---------------------------------------------------------------------------
local BIOME_ORDER = { "desert", "horror_moon", "water", "megacity", "volcanic", "glacial", "swamp", "scrapyard" }
local KIND_TO_BIOME = {
    desert = "desert", ocean = "water", ice = "glacial", lava = "volcanic",
    rocky_barren = "scrapyard", terrestrial = "megacity", gas_giant = "horror_moon", ice_giant = "swamp",
}
local CONTRACT_KINDS = { "fight", "patrol", "rescue" }
local CORP_TAGS = { "MegaHOA Corp", "JensTek Legal", "SpaceTax Inc.", "Orbital Bureaucracy", "Periphery Coffee Co." }

function A.generate_solar_system(seed, data)
    local sys_raw = eng.gen.star_system({ seed = seed })
    local count = math.max(5, math.min(10, #sys_raw.planets))
    if #sys_raw.planets < 5 then count = 5 + (seed % 4) end
    local planets = {}
    local must_have = { "desert", "horror_moon", "water", "megacity" }

    for i = 1, count do
        local src = sys_raw.planets[i]
        local pseed = src and src.seed or eng.gen.seed_derive(seed, "planet", i)
        local bkey
        if i <= #must_have then
            bkey = must_have[i]
        elseif src and KIND_TO_BIOME[src.kind] then
            bkey = KIND_TO_BIOME[src.kind]
        else
            bkey = BIOME_ORDER[((i + seed) % #BIOME_ORDER) + 1]
        end
        local b = data.biomes[bkey]
        local pname = src and src.name or eng.gen.name(pseed, "place")
        if bkey == "horror_moon" and src and src.moons and src.moons[1] then
            pname = src.moons[1].name .. " (Moon)"
        end
        local ckind = CONTRACT_KINDS[((i + seed - 1) % #CONTRACT_KINDS) + 1]
        local client = CORP_TAGS[((i + seed) % #CORP_TAGS) + 1]
        local payout = 30000 + (i * 5000)
        local title_map = {
            fight  = "Aggressive Restructuring on " .. pname,
            patrol = "Armed Neighborhood Watch on " .. pname,
            rescue = "VIP Espresso Extraction on " .. pname,
        }
        planets[i] = {
            idx = i,
            seed = pseed,
            name = pname,
            biome_id = bkey,
            biome = b,
            orbit_au = src and src.orbit_au or (0.6 + i * 0.55),
            gravity_g = b.gravity_g,
            contract = {
                id = i,
                kind = ckind,
                client = client,
                title = title_map[ckind],
                payout = payout,
                done = false,
            },
        }
    end
    return {
        seed = seed,
        name = sys_raw.name or eng.gen.name(seed, "place"),
        stars = sys_raw.stars,
        planets = planets,
    }
end

-- ---------------------------------------------------------------------------
-- 3. Persistent Mercenary Career (Save / Load / Repairs / Upgrades / Payout)
-- ---------------------------------------------------------------------------
function A.new_career(seed)
    return {
        system_seed = seed or 4242,
        cbills = 45000,
        contracts_done = 0,
        systems_cleared = 0,
        heatsink_lvl = 0,
        nuke_reserve = 6,
        total_collateral = 0,
        active_crew = 1,
    }
end

function A.save_career(career)
    return eng.save.write("jens_career", eng.mp.pack(career))
end

function A.load_career(seed)
    local raw = eng.save.read("jens_career")
    if not raw or raw == "" then return A.new_career(seed) end
    local t = eng.mp.unpack(raw)
    if not t.cbills then return A.new_career(seed) end
    return {
        system_seed = t.system_seed or seed or 4242,
        cbills = t.cbills or 45000,
        contracts_done = t.contracts_done or 0,
        systems_cleared = t.systems_cleared or 0,
        heatsink_lvl = t.heatsink_lvl or 0,
        nuke_reserve = t.nuke_reserve or 6,
        total_collateral = t.total_collateral or 0,
        active_crew = math.max(1, math.min(5, t.active_crew or 1)),
    }
end

function A.settle_payout(career, gross, collateral)
    local fine = math.min(math.floor(gross * 0.40), math.floor(collateral or 0))
    local net = math.max(10000, gross - fine)
    career.cbills = career.cbills + net
    career.contracts_done = career.contracts_done + 1
    career.total_collateral = career.total_collateral + (collateral or 0)
    return net, fine
end

function A.service_repair_and_restock(career, squad, data)
    local cost = 8000
    if career.cbills < cost then return false, "Need 8,000 C-Bills for full CoreUnit refit!" end
    career.cbills = career.cbills - cost
    career.nuke_reserve = career.nuke_reserve + 3
    if career.cbills >= 12000 and career.heatsink_lvl < 4 then
        career.cbills = career.cbills - 12000
        career.heatsink_lvl = career.heatsink_lvl + 1
    end
    for i = 1, #(squad or {}) do
        local m = squad[i]
        local mult = data.crew[m.crew_idx].armor_mult
        for z = 1, #ZONES do
            local zn = ZONES[z]
            local zb = data.zone_base[zn]
            m.zones[zn].a = math.floor(zb.a * mult)
            m.zones[zn].i = math.floor(zb.i * mult)
            m.zones[zn].lost = false
        end
        m.alive = true
        m.heat = 0.0
        m.shutdown_t = 0.0
        m.nukes = data.crew[m.crew_idx].start_nukes
    end
    return true, eng.i18n.t("quips_repair")
end

-- ---------------------------------------------------------------------------
-- 4. Classic MechWarrior Model: 8-Zone Health, Heat, Torso-Twist, Nukes
-- ---------------------------------------------------------------------------
function A.create_mech_state(crew_idx, is_enemy, x, z, yaw_deg, data, heatsink_lvl)
    local spec = is_enemy and {
        id = 0, name = "Corporate Enforcer", callsign = "CORP-" .. tostring(crew_idx),
        chassis = "ENF-60 Taxman", perk = "none", speed = 8.4, turn = 48.0,
        heatsinks = 12.0, start_nukes = 0, armor_mult = 0.72,
        color = { 0.42, 0.40, 0.44, 1.0 }, accent = { 0.95, 0.25, 0.22, 1.0 },
        plate = "assets/textures/sign_jens.png",
    } or data.crew[crew_idx]
    local zones = {}
    for z_i = 1, #ZONES do
        local zn = ZONES[z_i]
        local zb = data.zone_base[zn]
        zones[zn] = {
            a = math.floor(zb.a * spec.armor_mult),
            max_a = math.floor(zb.a * spec.armor_mult),
            i = math.floor(zb.i * spec.armor_mult),
            max_i = math.floor(zb.i * spec.armor_mult),
            lost = false,
        }
    end
    return {
        crew_idx = crew_idx,
        is_enemy = is_enemy,
        spec = spec,
        callsign = spec.callsign,
        x = x, y = 0.0, z = z,
        leg_yaw = yaw_deg or 0.0,
        torso_yaw = 0.0,
        arm_pitch = 0.0,
        throttle_step = 0,
        speed = 0.0,
        step_phase = 0.0,
        heat = 0.0,
        max_heat = 100.0,
        heatsinks = spec.heatsinks + (is_enemy and 0.0 or (heatsink_lvl or 0) * 2.5),
        override = false,
        shutdown_t = 0.0,
        startup_stage = is_enemy and 3 or 0,
        fire_cd = 0.0,
        nuke_cd = 0.0,
        nukes = spec.start_nukes,
        in_water = false,
        telegraph_t = 0.0,
        alive = true,
        zones = zones,
        parts = nil,
    }
end

function A.mech_speed_mult(m)
    local l = m.zones.LL.lost
    local r = m.zones.RL.lost
    if l and r then return 0.0 end
    if l or r then return 0.5 end
    return 1.0
end

function A.mech_weapons_online(m)
    local left_ok = not m.zones.LA.lost
    local right_ok = not m.zones.RA.lost
    return (left_ok and 1 or 0) + (right_ok and 1 or 0)
end

function A.step_mech_sim(m, dt, cmd, biome_heat_mod, water_submerged)
    if not m.alive then return false end
    m.fire_cd = math.max(0.0, m.fire_cd - dt)
    m.nuke_cd = math.max(0.0, m.nuke_cd - dt)
    m.in_water = water_submerged == true

    -- Heat dissipation (3x cooling when standing knee-deep in Gerstner water!)
    local cool_rate = m.heatsinks * (biome_heat_mod or 1.0) * (m.in_water and 3.0 or 1.0)
    m.heat = math.max(0.0, m.heat - cool_rate * dt)

    -- Thermal shutdown & Override check
    if m.heat >= m.max_heat then
        if m.override then
            local scorch = (m.heat - m.max_heat + 4.0) * 0.45 * dt
            m.zones.CT.i = math.max(1.0, m.zones.CT.i - scorch)
        elseif m.shutdown_t <= 0.0 then
            m.shutdown_t = 3.2
            m.throttle_step = 0
        end
    end

    if m.shutdown_t > 0.0 then
        m.shutdown_t = math.max(0.0, m.shutdown_t - dt)
        m.speed = m.speed * math.max(0.0, 1.0 - 4.0 * dt)
        return false
    end

    if m.startup_stage < 3 then
        m.throttle_step = 0
        m.speed = 0.0
        return false
    end

    cmd = cmd or {}
    if cmd.throttle_up then m.throttle_step = math.min(3, m.throttle_step + 1) end
    if cmd.throttle_down then m.throttle_step = math.max(-1, m.throttle_step - 1) end
    if cmd.full_stop then m.throttle_step = 0 end

    -- Decoupled leg yaw (A/D) vs independent upper-torso twist (Mouse / Right Stick)
    local turn_in = cmd.leg_turn or 0.0
    m.leg_yaw = m.leg_yaw - turn_in * m.spec.turn * dt
    if m.leg_yaw > 180.0 then m.leg_yaw = m.leg_yaw - 360.0 end
    if m.leg_yaw < -180.0 then m.leg_yaw = m.leg_yaw + 360.0 end

    if cmd.center_torso then
        m.torso_yaw = m.torso_yaw * math.max(0.0, 1.0 - 10.0 * dt)
        if math.abs(m.torso_yaw) < 1.5 then m.torso_yaw = 0.0 end
    else
        m.torso_yaw = eng.math.clamp(m.torso_yaw + (cmd.torso_dyaw or 0.0), -95.0, 95.0)
    end
    m.arm_pitch = eng.math.clamp(m.arm_pitch + (cmd.arm_dpitch or 0.0), -40.0, 45.0)

    local max_spd = m.spec.speed * A.mech_speed_mult(m)
    local tgt_spd = (THROTTLE_FRACS[m.throttle_step] or 0.0) * max_spd
    local diff = tgt_spd - m.speed
    local max_dv = 16.0 * dt
    if math.abs(diff) > max_dv then diff = (diff > 0) and max_dv or -max_dv end
    m.speed = m.speed + diff

    local rad = m.leg_yaw * (math.pi / 180.0)
    local dx = -math.sin(rad) * m.speed * dt
    local dz = -math.cos(rad) * m.speed * dt
    if cmd.pocket then
        local nx, nz = eng.physics.slide_move(cmd.pocket, m.x, 1.6, m.z, dx, dz, 2.2)
        m.x = eng.math.clamp(nx, -82.0, 82.0)
        m.z = eng.math.clamp(nz, -82.0, 82.0)
    else
        m.x = eng.math.clamp(m.x + dx, -82.0, 82.0)
        m.z = eng.math.clamp(m.z + dz, -82.0, 82.0)
    end

    local move_frac = math.min(1.0, (math.abs(m.speed) + math.abs(turn_in) * 2.0) / math.max(1.0, m.spec.speed))
    m.step_phase = m.step_phase + dt * 3.8 * move_frac
    return true
end

function A.apply_zone_damage(m, zone_name, dmg)
    if not m.alive then return false, false end
    local zn = m.zones[zone_name] and zone_name or "CT"
    local z = m.zones[zn]
    if z.lost then z = m.zones.CT; zn = "CT" end
    local rem = dmg
    if z.a > 0 then
        local hit_a = math.min(z.a, rem)
        z.a = z.a - hit_a
        rem = rem - hit_a
    end
    local limb_lost = false
    if rem > 0 then
        z.i = math.max(0.0, z.i - rem)
        if z.i <= 0.0 and not z.lost then
            z.lost = true
            limb_lost = true
        end
    end
    local killed = false
    if m.zones.CT.lost or m.zones.HD.lost or (m.zones.LL.lost and m.zones.RL.lost) then
        m.alive = false
        killed = true
    end
    return limb_lost, killed
end

function A.heal_weakest_zone(m, amount)
    if not m.alive then return nil end
    local best_k, best_frac = nil, 1.0
    for i = 1, #ZONES do
        local k = ZONES[i]
        local z = m.zones[k]
        if not z.lost and z.max_a > 0 then
            local f = z.a / z.max_a
            if f < best_frac then best_frac = f; best_k = k end
        end
    end
    if not best_k then return nil end
    local z = m.zones[best_k]
    z.a = math.min(z.max_a, z.a + amount)
    return best_k
end

-- ---------------------------------------------------------------------------
-- 5. Scene Construction Helpers (Static Colliders Before add_body, Callsigns)
-- ---------------------------------------------------------------------------
local function spawn_box(pocket, parent, name, pos, sz, mesh, opts, solid)
    local e = eng.scene.spawn(name)
    eng.scene.set_pocket(e, pocket)
    if parent then eng.scene.set_parent(e, parent) end
    eng.scene.set_pos(e, pos[1], pos[2], pos[3])
    eng.scene.set_scale(e, sz[1], sz[2], sz[3])
    eng.scene.set_mesh(e, mesh, opts)
    if solid then
        eng.physics.add_body(e, {
            shape = "aabb", motion = "static", pocket = pocket,
            half_extents = { sz[1] * 0.5, sz[2] * 0.5, sz[3] * 0.5 },
        })
    end
    return e
end

local function spawn_mech_visual(m, pocket, meshes, texs, pfx)
    local root = eng.scene.spawn(pfx .. "_root")
    eng.scene.set_pocket(root, pocket)
    eng.scene.set_pos(root, m.x, 0.0, m.z)
    eng.scene.set_rot_deg(root, 0.0, m.leg_yaw, 0.0)

    local col = m.spec.color
    local acc = m.spec.accent
    local dark = { 0.22, 0.25, 0.30, 1.0 }
    local mat_hull = { tex = texs.rivets, color = col, metallic = 0.52, roughness = 0.40, cast_shadow = true }
    local mat_dark = { color = dark, metallic = 0.65, roughness = 0.45, cast_shadow = true }
    local mat_acc = { color = acc, metallic = 0.45, roughness = 0.35, cast_shadow = true }

    -- Pelvis + articulated bipedal legs
    spawn_box(pocket, root, pfx .. "_pelvis", { 0.0, 5.1, 0.0 }, { 3.8, 1.1, 2.5 }, meshes.box, mat_dark, false)
    local hip_l = eng.scene.spawn(pfx .. "_hipl")
    eng.scene.set_pocket(hip_l, pocket); eng.scene.set_parent(hip_l, root); eng.scene.set_pos(hip_l, -1.7, 5.0, 0.0)
    spawn_box(pocket, hip_l, pfx .. "_thl", { 0.0, -1.25, 0.0 }, { 1.1, 2.5, 1.2 }, meshes.box, mat_hull, false)
    local knee_l = eng.scene.spawn(pfx .. "_kneel")
    eng.scene.set_pocket(knee_l, pocket); eng.scene.set_parent(knee_l, hip_l); eng.scene.set_pos(knee_l, 0.0, -2.5, 0.0)
    spawn_box(pocket, knee_l, pfx .. "_shl", { 0.0, -1.25, 0.0 }, { 0.95, 2.5, 1.0 }, meshes.box, mat_dark, false)
    spawn_box(pocket, knee_l, pfx .. "_btl", { 0.0, -2.35, -0.35 }, { 1.5, 0.55, 2.2 }, meshes.box, mat_acc, false)

    local hip_r = eng.scene.spawn(pfx .. "_hipr")
    eng.scene.set_pocket(hip_r, pocket); eng.scene.set_parent(hip_r, root); eng.scene.set_pos(hip_r, 1.7, 5.0, 0.0)
    spawn_box(pocket, hip_r, pfx .. "_thr", { 0.0, -1.25, 0.0 }, { 1.1, 2.5, 1.2 }, meshes.box, mat_hull, false)
    local knee_r = eng.scene.spawn(pfx .. "_kneer")
    eng.scene.set_pocket(knee_r, pocket); eng.scene.set_parent(knee_r, hip_r); eng.scene.set_pos(knee_r, 0.0, -2.5, 0.0)
    spawn_box(pocket, knee_r, pfx .. "_shr", { 0.0, -1.25, 0.0 }, { 0.95, 2.5, 1.0 }, meshes.box, mat_dark, false)
    spawn_box(pocket, knee_r, pfx .. "_btr", { 0.0, -2.35, -0.35 }, { 1.5, 0.55, 2.2 }, meshes.box, mat_acc, false)

    -- Upper Torso (rotates independently by torso_yaw!) + Visible Callsign Plates!
    local torso = eng.scene.spawn(pfx .. "_torso")
    eng.scene.set_pocket(torso, pocket); eng.scene.set_parent(torso, root); eng.scene.set_pos(torso, 0.0, 7.9, 0.0)
    spawn_box(pocket, torso, pfx .. "_chest", { 0.0, 0.0, 0.0 }, { 4.8, 4.1, 3.3 }, meshes.box, mat_hull, false)
    spawn_box(pocket, torso, pfx .. "_head", { 0.0, 2.8, -0.3 }, { 2.8, 1.5, 2.4 }, meshes.box, mat_acc, false)
    spawn_box(pocket, torso, pfx .. "_visor", { 0.0, 2.8, -1.52 }, { 2.1, 0.75, 0.14 }, meshes.box,
        { color = { 0.15, 0.92, 1.0, 1.0 }, emissive = { 0.35, 1.1, 1.3 }, roughness = 0.1 }, false)
    -- Front & Back High-Contrast Stenciled Callsign Plates (XRAY / C6P / DRDOOM / BLOODMAKER / FOENX)
    local plate_tex = texs.plates[m.callsign] or texs.sign_jens
    local mat_plate = { tex = plate_tex, color = { 1.0, 1.0, 1.0, 1.0 }, metallic = 0.12, roughness = 0.45 }
    spawn_box(pocket, torso, pfx .. "_plate_f", { 0.0, 0.3, -1.72 }, { 3.6, 1.4, 0.10 }, meshes.box, mat_plate, false)
    spawn_box(pocket, torso, pfx .. "_plate_b", { 0.0, 0.3,  1.72 }, { 3.6, 1.4, 0.10 }, meshes.box, mat_plate, false)

    -- Left & Right Armored Cannon Arms (hidden + detached as 6-DOF debris if blown off!)
    local arm_l = spawn_box(pocket, torso, pfx .. "_arml", { -3.05, -0.3, -0.9 }, { 0.92, 1.05, 3.8 }, meshes.box, mat_acc, false)
    spawn_box(pocket, arm_l, pfx .. "_brll", { 0.0, 0.0, -0.58 }, { 0.35, 0.35, 0.45 }, meshes.box, mat_dark, false)
    local arm_r = spawn_box(pocket, torso, pfx .. "_armr", {  3.05, -0.3, -0.9 }, { 0.92, 1.05, 3.8 }, meshes.box, mat_acc, false)
    spawn_box(pocket, arm_r, pfx .. "_brlr", { 0.0, 0.0, -0.58 }, { 0.35, 0.35, 0.45 }, meshes.box, mat_dark, false)
    spawn_box(pocket, torso, pfx .. "_srm", { 1.8, 2.4, -0.2 }, { 1.3, 1.2, 1.8 }, meshes.box, mat_dark, false)

    m.parts = {
        root = root, torso = torso, hip_l = hip_l, knee_l = knee_l,
        hip_r = hip_r, knee_r = knee_r, arm_l = arm_l, arm_r = arm_r,
        pocket = pocket,
    }
    return m.parts
end

local function sync_mech_visual(m)
    if not m.parts then return end
    local p = m.parts
    if not m.alive then
        eng.scene.set_pos(p.root, m.x, -3.2, m.z)
        eng.scene.set_rot_deg(p.root, 78.0, m.leg_yaw, 14.0)
        return
    end
    local bob = math.abs(math.sin(m.step_phase)) * 0.24 * math.min(1.0, math.abs(m.speed) / 4.0)
    eng.scene.set_pos(p.root, m.x, bob, m.z)
    eng.scene.set_rot_deg(p.root, 0.0, m.leg_yaw, 0.0)
    eng.scene.set_rot_deg(p.torso, 0.0, m.torso_yaw, 0.0)
    local stride = math.sin(m.step_phase) * 26.0 * math.min(1.0, math.abs(m.speed) / 4.0)
    eng.scene.set_rot_deg(p.hip_l, stride, 0.0, 0.0)
    eng.scene.set_rot_deg(p.knee_l, math.max(0.0, -stride * 0.8), 0.0, 0.0)
    eng.scene.set_rot_deg(p.hip_r, -stride, 0.0, 0.0)
    eng.scene.set_rot_deg(p.knee_r, math.max(0.0, stride * 0.8), 0.0, 0.0)
    if m.zones.LA.lost then eng.scene.set_scale(p.arm_l, 0.01, 0.01, 0.01) end
    if m.zones.RA.lost then eng.scene.set_scale(p.arm_r, 0.01, 0.01, 0.01) end
end

local function despawn_mech_visual(m)
    if not m.parts then return end
    eng.scene.despawn(m.parts.root)
    m.parts = nil
end

local function spawn_severed_limb(pocket, x, y, z, col)
    local deb = eng.scene.spawn("severed_limb")
    eng.scene.set_pocket(deb, pocket)
    eng.scene.set_pos(deb, x, y, z)
    eng.scene.set_scale(deb, 1.0, 1.0, 3.4)
    eng.scene.set_mesh(deb, S.meshes.cyl, { color = col, metallic = 0.5, roughness = 0.4, cast_shadow = true })
    local bid = eng.physics.add_body(deb, {
        shape = "aabb", motion = "dynamic", pocket = pocket,
        half_extents = { 0.5, 0.5, 1.7 }, density = 1800, freeze_rot = false,
    })
    eng.physics.apply_impulse(bid, eng.math.range(-18, 18), 14.0, eng.math.range(-18, 18), x + 0.4, y, z)
    S.planet_ents[#S.planet_ents + 1] = deb
end

local function say(msg, dur)
    S.comms_msg = msg
    S.comms_t = dur or 4.5
end

-- ---------------------------------------------------------------------------
-- 6. Build Persistent Pockets: Orbital, Station, Shuttle, Jumpship, Dropship, Cockpit
-- ---------------------------------------------------------------------------
local function build_room_shell(pocket, name, w, h, d, floor_col, wall_col, tex, light_col)
    local bm = S.meshes.box
    spawn_box(pocket, nil, name .. "_floor", { 0.0, -0.25, 0.0 }, { w, 0.5, d }, bm, { tex = tex, color = floor_col, roughness = 0.72 }, true)
    spawn_box(pocket, nil, name .. "_ceil", { 0.0, h + 0.25, 0.0 }, { w, 0.5, d }, bm, { color = wall_col, roughness = 0.8 }, false)
    spawn_box(pocket, nil, name .. "_n", { 0.0, h * 0.5, -d * 0.5 }, { w, h, 0.4 }, bm, { tex = tex, color = wall_col, roughness = 0.65 }, true)
    spawn_box(pocket, nil, name .. "_s", { 0.0, h * 0.5,  d * 0.5 }, { w, h, 0.4 }, bm, { tex = tex, color = wall_col, roughness = 0.65 }, true)
    spawn_box(pocket, nil, name .. "_w", { -w * 0.5, h * 0.5, 0.0 }, { 0.4, h, d }, bm, { tex = tex, color = wall_col, roughness = 0.65 }, true)
    spawn_box(pocket, nil, name .. "_e", {  w * 0.5, h * 0.5, 0.0 }, { 0.4, h, d }, bm, { tex = tex, color = wall_col, roughness = 0.65 }, true)
    eng.render.add_light({ type = "point", pocket = pocket, pos = { 0.0, h - 0.8, 0.0 }, color = light_col, range = math.max(w, d) * 1.4 })
end

local function build_static_universe()
    local bm, cm, sm = S.meshes.box, S.meshes.cyl, S.meshes.sph
    S.pk = {
        orbital  = eng.scene.register_pocket("world"),
        station  = eng.scene.register_pocket("station"),
        jumpship = eng.scene.register_pocket("jumpship"),
        planet   = eng.scene.register_pocket("planet"),
    }

    -- POCKET 0: Orbital Space (Pure Deep Starfield — Station Hub, Jumpship Hull, Looming Planet, Drifting Debris, Steerable Shuttle)
    eng.render.set_sky_fx({
        pocket = S.pk.orbital, reset = true,
        zenith = { 0.01, 0.02, 0.06 }, horizon = { 0.03, 0.05, 0.12 }, ground = { 0.01, 0.02, 0.05 },
        sun_dir = { -0.4, -0.5, -0.75 }, sun_color = { 1.0, 0.92, 0.78 }, sun_size = 0.04, sun_glow = 0.85,
        stars = 1.0, star_scale = 175.0,
    })
    eng.render.add_light({ type = "dir", pocket = S.pk.orbital, dir = { -0.4, -0.6, -0.7 }, color = { 1.35, 1.30, 1.20 }, shadow = true })
    spawn_box(S.pk.orbital, nil, "orb_station_hub", { 0.0, 2.0, 96.0 }, { 26.0, 12.0, 18.0 }, bm, { tex = S.texs.panel, color = { 0.42, 0.48, 0.58, 1.0 }, metallic = 0.6, roughness = 0.35 }, false)
    spawn_box(S.pk.orbital, nil, "orb_station_sign", { 0.0, 5.2, 86.8 }, { 10.0, 4.0, 0.3 }, bm, { tex = S.texs.sign_jens, color = { 1, 1, 1, 1 }, roughness = 0.4 }, false)
    spawn_box(S.pk.orbital, nil, "orb_jumpship_hull", { 0.0, 3.0, -48.0 }, { 18.0, 14.0, 44.0 }, bm, { tex = S.texs.rivets, color = { 0.36, 0.44, 0.52, 1.0 }, metallic = 0.65, roughness = 0.32 }, false)
    spawn_box(S.pk.orbital, nil, "orb_kf_ring", { 0.0, 3.0, -56.0 }, { 32.0, 32.0, 2.2 }, cm, { color = { 0.25, 0.85, 1.0, 0.72 }, emissive = { 0.4, 1.4, 1.8 }, roughness = 0.15 }, false)
    spawn_box(S.pk.orbital, nil, "orb_js_hangar", { 0.0, 1.5, -25.5 }, { 12.0, 8.0, 0.8 }, bm, { color = { 0.18, 0.92, 0.85, 0.65 }, emissive = { 0.2, 1.2, 1.1 } }, false)

    S.orb_planet_ent = eng.scene.spawn("orb_planet_backdrop")
    eng.scene.set_pocket(S.orb_planet_ent, S.pk.orbital)
    eng.scene.set_pos(S.orb_planet_ent, 24.0, -14.0, -170.0)
    eng.scene.set_scale(S.orb_planet_ent, 1.0, 1.0, 1.0)
    eng.scene.set_mesh(S.orb_planet_ent, eng.procgen.planet(42, 42.0, 8, 0.0), { color = { 0.85, 0.58, 0.36, 1.0 }, roughness = 0.78 })

    S.orb_debris = {}
    for i = 1, 8 do
        local dx = ((i % 2 == 0) and 1 or -1) * (6.0 + (i % 3) * 4.5)
        local dz = 68.0 - i * 10.5
        local de = spawn_box(S.pk.orbital, nil, "orb_debris_" .. i, { dx, 1.5 + (i % 3), dz }, { 2.6, 2.2, 2.6 }, sm, { tex = S.texs.rust, color = { 0.54, 0.44, 0.38, 1.0 }, roughness = 0.8 }, false)
        S.orb_debris[i] = { ent = de, x = dx, y = 1.5 + (i % 3), z = dz }
    end

    -- Steerable Orbital Shuttle (Pocket 2 via eng.space.create_steerable_vehicle!)
    local sh_hull = eng.scene.spawn("coreunit_shuttle")
    eng.scene.set_pocket(sh_hull, S.pk.orbital)
    eng.scene.set_pos(sh_hull, 0.0, 1.5, 78.0)
    spawn_box(S.pk.orbital, sh_hull, "shuttle_body", { 0.0, 0.0, 0.0 }, { 5.0, 2.8, 8.5 }, bm, { tex = S.texs.panel, color = { 0.88, 0.68, 0.20, 1.0 }, metallic = 0.55, roughness = 0.35 }, false)
    S.shuttle = eng.space.create_steerable_vehicle(eng, sh_hull, {
        pocket = "shuttle",
        interior_size = { 7.5, 3.6, 10.5 },
        door_size = { 1.8, 2.3 },
        hatch_local_pos = { 0.0, 1.0, 4.4 },
        windshield_local_pos = { 0.0, 0.8, -4.4 },
        windshield_size = { 4.8, 2.0 },
        side_windows = true,
        side_window_offset = { 2.7, 0.6, -0.5 },
        side_window_size = { 2.4, 1.4 },
        stations = { { name = "helm", pos = { 0.0, 0.0, -3.4 }, color = { 0.20, 0.88, 0.96, 1.0 } } },
        max_speed = 11.0, max_turn_deg = 52.0, accel = 16.0, inertial_sway = 0.14,
        mesh_id = bm,
    })
    S.pk.shuttle = S.shuttle.pocket_id
    S.shuttle_dock = "station" -- "station" or "jumpship"

    -- POCKET 1: Space Station Cantina & Contract Office
    build_room_shell(S.pk.station, "station", 22.0, 5.6, 22.0, { 0.30, 0.34, 0.40, 1.0 }, { 0.24, 0.28, 0.36, 1.0 }, S.texs.panel, { 1.40, 1.24, 1.05 })
    eng.render.add_light({ type = "point", pocket = S.pk.station, pos = { 0.0, 4.0, -7.2 }, color = { 1.15, 1.05, 0.92 }, range = 16.0 })
    spawn_box(S.pk.station, nil, "st_jens_sign", { 0.0, 3.6, -10.5 }, { 6.6, 2.6, 0.2 }, bm, { tex = S.texs.sign_jens, color = { 1, 1, 1, 1 }, roughness = 0.42 }, false)
    spawn_box(S.pk.station, nil, "st_contact_desk", { 0.0, 0.55, -6.2 }, { 4.8, 1.1, 1.4 }, bm, { color = { 0.22, 0.68, 0.58, 1.0 }, metallic = 0.5, roughness = 0.35 }, true)
    local contact_npc = eng.scene.spawn("station_contact")
    eng.scene.set_pocket(contact_npc, S.pk.station); eng.scene.set_pos(contact_npc, 0.0, 0.0, -7.6)
    eng.procgen.person(contact_npc, 707)
    spawn_box(S.pk.station, nil, "st_repair_kiosk", { -7.2, 0.9, -4.0 }, { 2.2, 1.8, 1.4 }, bm, { color = { 0.92, 0.54, 0.16, 1.0 }, emissive = { 0.30, 0.14, 0.04 } }, true)
    spawn_box(S.pk.station, nil, "st_airlock_frame", { 9.2, 1.6, 0.0 }, { 0.8, 3.2, 3.6 }, bm, { color = { 0.16, 0.84, 0.96, 1.0 }, emissive = { 0.18, 0.72, 0.92 } }, false)
    for ci = 1, 4 do
        local mate = eng.scene.spawn("cantina_crew_" .. ci)
        eng.scene.set_pocket(mate, S.pk.station)
        eng.scene.set_pos(mate, 5.2 + (ci % 2) * 2.2, 0.0, -5.5 + math.floor((ci - 1) / 2) * 2.6)
        eng.procgen.person(mate, 100 + ci * 17)
    end

    -- POCKET 3: CoreUnit Jumpship Hangar & Bridge (with 3D System Holomap of 5-10 planets!)
    build_room_shell(S.pk.jumpship, "jumpship", 26.0, 6.8, 30.0, { 0.25, 0.29, 0.35, 1.0 }, { 0.20, 0.24, 0.30, 1.0 }, S.texs.rivets, { 1.15, 1.25, 1.40 })
    eng.render.add_light({ type = "point", pocket = S.pk.jumpship, pos = { 0.0, 4.8, -10.5 }, color = { 0.85, 1.10, 1.35 }, range = 20.0 })
    spawn_box(S.pk.jumpship, nil, "js_banner", { 0.0, 4.6, -14.4 }, { 7.5, 2.8, 0.2 }, bm, { tex = S.texs.sign_coreunit, color = { 1, 1, 1, 1 }, roughness = 0.4 }, false)
    spawn_box(S.pk.jumpship, nil, "js_shuttle_pad", { 0.0, 0.06, 11.2 }, { 6.5, 0.12, 6.5 }, bm, { color = { 0.88, 0.66, 0.18, 1.0 }, roughness = 0.5 }, false)
    spawn_box(S.pk.jumpship, nil, "js_jump_console", { -7.0, 0.65, -4.5 }, { 2.4, 1.3, 1.6 }, bm, { color = { 0.20, 0.78, 1.0, 1.0 }, emissive = { 0.20, 0.65, 0.95 } }, true)
    spawn_box(S.pk.jumpship, nil, "js_eng_console", { 7.0, 0.65, -4.5 }, { 2.4, 1.3, 1.6 }, bm, { color = { 0.90, 0.38, 0.20, 1.0 }, emissive = { 0.30, 0.12, 0.05 } }, true)
    spawn_box(S.pk.jumpship, nil, "js_dropship_dock", { 0.0, 1.9, -14.2 }, { 4.2, 3.8, 0.7 }, bm, { color = { 0.96, 0.68, 0.16, 1.0 }, emissive = { 0.45, 0.28, 0.06 } }, false)
    spawn_box(S.pk.jumpship, nil, "js_holo_sun", { 0.0, 1.8, -4.5 }, { 0.9, 0.9, 0.9 }, sm, { color = { 1.0, 0.90, 0.35, 1.0 }, emissive = { 1.8, 1.4, 0.4 } }, false)
    S.holo_orbs = {}

    -- POCKET 4: Union-Parody Dropship (Steerable Vehicle with 5 Racked Callsign Mechs!)
    local ds_hull = eng.scene.spawn("coreunit_dropship")
    eng.scene.set_pocket(ds_hull, S.pk.planet)
    eng.scene.set_pos(ds_hull, 0.0, 32.0, 56.0)
    spawn_box(S.pk.planet, ds_hull, "ds_dome", { 0.0, 6.0, 0.0 }, { 16.0, 12.0, 18.0 }, cm, { tex = S.texs.rivets, color = { 0.44, 0.48, 0.54, 1.0 }, metallic = 0.6, roughness = 0.4, cast_shadow = true }, false)
    spawn_box(S.pk.planet, ds_hull, "ds_ramp", { 0.0, 0.25, -10.5 }, { 7.2, 0.4, 5.5 }, bm, { color = { 0.92, 0.72, 0.18, 1.0 }, metallic = 0.4, roughness = 0.5 }, false)
    S.dropship = eng.space.create_steerable_vehicle(eng, ds_hull, {
        pocket = "dropship",
        interior_size = { 22.0, 12.0, 26.0 },
        door_size = { 4.2, 4.0 },
        hatch_local_pos = { 0.0, 2.0, -9.5 },
        windshield_local_pos = { 0.0, 9.0, -9.2 },
        windshield_size = { 7.4, 3.0 },
        side_windows = true,
        side_window_offset = { 8.2, 8.5, 0.0 },
        side_window_size = { 4.4, 2.2 },
        stations = { { name = "helm", pos = { 0.0, 0.0, -9.6 }, color = { 0.95, 0.52, 0.18, 1.0 } } },
        max_speed = 14.0, max_turn_deg = 42.0, accel = 18.0, inertial_sway = 0.20,
        mesh_id = bm,
    })
    S.pk.dropship = S.dropship.pocket_id
    spawn_box(S.pk.dropship, nil, "ds_roof_full", { 0.0, 12.2, 0.0 }, { 22.4, 0.4, 26.4 }, bm, { tex = S.texs.rivets, color = { 0.18, 0.21, 0.26, 1.0 }, roughness = 0.7 }, false)
    eng.render.add_light({ type = "point", pocket = S.pk.dropship, pos = { 0.0, 9.5, 2.0 }, color = { 1.45, 1.30, 1.10 }, range = 34.0 })
    -- Five Gantry Mech Bays inside Dropship with Visible Callsigns (XRAY, C6P, DRDOOM, BLOODMAKER, FOENX)
    S.gantry_spots = {}
    for i = 1, 5 do
        local gx = (i <= 3) and -7.4 or 7.4
        local gz = (i <= 3) and (-4.0 + (i - 1) * 5.8) or (-1.5 + (i - 4) * 6.2)
        local c = S.data.crew[i]
        local gyaw = (gx < 0) and -90.0 or 90.0
        local bay_m = A.create_mech_state(i, false, gx, gz, gyaw, S.data, 0)
        local vp = spawn_mech_visual(bay_m, S.pk.dropship, S.meshes, S.texs, "bay_" .. c.callsign)
        eng.scene.set_scale(vp.root, 0.62, 0.62, 0.62)
        spawn_box(S.pk.dropship, nil, "gantry_pad_" .. i, { gx * 0.55, 0.12, gz }, { 2.4, 0.24, 2.6 }, bm,
            { tex = S.texs.plates[c.callsign], color = { 1, 1, 1, 1 }, roughness = 0.45 }, false)
        S.gantry_spots[i] = { crew_idx = i, x = gx * 0.55, z = gz, callsign = c.callsign }
    end

    -- POCKET 5: Armored 1st-Person Giant Mech Cockpit (with live stencil windshield parented dynamically to player mech torso!)
    S.pk.cockpit = eng.scene.register_pocket("mech_cockpit")
    build_room_shell(S.pk.cockpit, "cockpit", 4.2, 3.1, 4.4, { 0.14, 0.16, 0.20, 1.0 }, { 0.16, 0.19, 0.24, 1.0 }, S.texs.rivets, { 0.55, 0.85, 0.95 })
    -- Dashboard, Throttle Lever (Left), Glowing Red J.E.N.S. Nuke Console (Right)
    spawn_box(S.pk.cockpit, nil, "cp_dash", { 0.0, 0.65, -1.65 }, { 3.6, 0.9, 0.7 }, bm, { color = { 0.18, 0.22, 0.28, 1.0 }, metallic = 0.6, roughness = 0.35 }, false)
    spawn_box(S.pk.cockpit, nil, "cp_throttle", { -1.25, 1.18, -1.45 }, { 0.28, 0.36, 0.28 }, bm, { color = { 0.25, 0.90, 0.45, 1.0 }, emissive = { 0.15, 0.75, 0.35 } }, false)
    spawn_box(S.pk.cockpit, nil, "cp_nuke_btn", { 1.25, 1.18, -1.45 }, { 0.34, 0.30, 0.34 }, bm, { color = { 1.0, 0.16, 0.12, 1.0 }, emissive = { 1.6, 0.25, 0.15 } }, false)
    spawn_box(S.pk.cockpit, nil, "cp_strut_l", { -1.45, 1.8, -1.85 }, { 0.16, 1.6, 0.16 }, bm, { color = { 0.12, 0.14, 0.18, 1.0 } }, false)
    spawn_box(S.pk.cockpit, nil, "cp_strut_r", {  1.45, 1.8, -1.85 }, { 0.16, 1.6, 0.16 }, bm, { color = { 0.12, 0.14, 0.18, 1.0 } }, false)
    S.cockpit_light = eng.render.add_light({ type = "point", pocket = S.pk.cockpit, pos = { 0.0, 2.3, -1.0 }, color = { 0.35, 0.85, 1.10 }, range = 6.0 })
    S.cp_win_int = eng.scene.spawn("cp_win_int")
    eng.scene.set_pocket(S.cp_win_int, S.pk.cockpit); eng.scene.set_pos(S.cp_win_int, 0.0, 1.78, -1.96)
    S.cp_win_ext = eng.scene.spawn("cp_win_ext")
    eng.scene.set_pocket(S.cp_win_ext, S.pk.planet); eng.scene.set_pos(S.cp_win_ext, 0.0, 10.6, 40.0)
    eng.scene.set_rot_deg(S.cp_win_ext, 0.0, 180.0, 0.0)
    S.cp_portal = eng.portal.link(S.cp_win_int, S.cp_win_ext, 3.2, 1.45, 1.0, false, true)

    -- Shared Particle Emitters (Planck Blackbody Fire, Soot Smoke, Sparks)
    S.fx_fire = eng.fx.spawn(eng, "fire", 0, -50, 0, S.pk.planet, { rate = 0.0, size_start = 1.4, size_end = 2.6, life = 1.35, speed = 5.5, spread = 1.4 })
    S.fx_smoke = eng.fx.spawn(eng, "smoke", 0, -50, 0, S.pk.planet, { rate = 0.0, size_start = 1.8, size_end = 5.2, life = 2.60, speed = 3.2, spread = 1.6 })
    S.fx_sparks = eng.fx.spawn(eng, "sparks", 0, -50, 0, S.pk.planet, { rate = 0.0, size_start = 0.45, size_end = 0.12, life = 0.55, speed = 9.0, spread = 1.2 })
    S.fx_entry = eng.fx.spawn(eng, "fire", 0, 28, 46, S.pk.planet, { rate = 0.0, size_start = 1.2, size_end = 0.5, life = 0.5, speed = 10.0, spread = 1.2 })
end

local function rebuild_holomap()
    for i = 1, #S.holo_orbs do eng.scene.despawn(S.holo_orbs[i]) end
    S.holo_orbs = {}
    local planets = S.solar.planets
    for i = 1, #planets do
        local pl = planets[i]
        local ang = (i - 1) * (2.0 * math.pi / #planets)
        local rad = 1.6 + i * 0.45
        local e = spawn_box(S.pk.jumpship, nil, "holo_p_" .. i,
            { math.cos(ang) * rad, 1.8, -4.5 + math.sin(ang) * rad },
            { 0.34, 0.34, 0.34 }, S.meshes.sph,
            { color = pl.biome.ground, emissive = { pl.biome.ground[1] * 0.8, pl.biome.ground[2] * 0.8, pl.biome.ground[3] * 0.8 } }, false)
        S.holo_orbs[i] = e
    end
end

-- ---------------------------------------------------------------------------
-- 7. Build Procedural Planet Battlefield (eng.gen.planet + Voxel City + Biome FX)
-- ---------------------------------------------------------------------------
function A.build_planet_surface(pl)
    for i = 1, #(S.planet_ents or {}) do eng.scene.despawn(S.planet_ents[i]) end
    for i = 1, #(S.squad or {}) do despawn_mech_visual(S.squad[i]) end
    for i = 1, #(S.enemies or {}) do despawn_mech_visual(S.enemies[i]) end
    if S.chunk_streamer then S.chunk_streamer:clear() end

    S.planet_ents = {}
    S.voxels = {}
    S.beacons = {}
    S.vip = nil
    S.flashes = {}
    S.collateral_cbills = 0

    local b = pl.biome
    local pid = S.pk.planet
    eng.math.seed(pl.seed)
    eng.fx.sky(eng, b.sky, { pocket = pid })
    eng.render.set_retro({
        preset = "lowres_realism", pixel_height = 360, sharp_upscale = 1,
        ssao = 0.65, volumetric_fog = 0.48, fog_sun_scatter = 0.72,
        fog_density = b.fog_density, fog_color = b.fog_color, fog_height = 5.0, bloom = 0.40,
    })
    if not S.planet_sun_light then
        S.planet_sun_light = eng.render.add_light({ type = "dir", pocket = pid, dir = { -0.45, -0.82, -0.36 }, color = b.sun, shadow = true })
    else
        eng.render.set_light(S.planet_sun_light, { pocket = pid, dir = { -0.45, -0.82, -0.36 }, color = b.sun })
    end
    if b.water then
        eng.fx.water(eng, b.water, { level = -0.25 })
        eng.physics.set_fluid(pid, -0.25, 1000.0, 2.2, 0.6, 0.0, true)
    else
        eng.render.set_water(false)
        eng.physics.set_fluid(pid, -50.0, 1000.0, 0.0, 0.0, 0.0, false)
    end
    eng.physics.set_gravity(pid, 0.0, -9.81 * b.gravity_g, 0.0)

    -- 1. eng.gen.planet (Tier-2 hydrological) + lazy chunk streamer framing outer horizon cleanly below combat deck
    S.gen_planet = eng.gen.planet({ seed = pl.seed, tier = "hydrological", radius_km = 5200 })
    S.chunk_streamer = eng.gen.chunk_streamer(eng, S.gen_planet, { chunk_size = 48.0, radius = 1, grid_res = 8, pocket = "planet" })
    S.chunk_streamer:update(0.0, 0.0)
    for _, ch in pairs(S.chunk_streamer.loaded) do
        eng.scene.set_pos(ch.entity, 0.0, -9.5, 0.0)
    end

    -- 2. Main flat battlefield ground pad (y = -0.25, top at y = 0.0; lowered channel on water planets for knee-deep cooling!)
    local gtex = S.texs.biomes[b.tex] or S.texs.rivets
    local g_y = b.water and -0.58 or -0.25
    S.planet_ents[#S.planet_ents + 1] = spawn_box(pid, nil, "pl_ground", { 0.0, g_y, 0.0 }, { 176.0, 0.5, 176.0 }, S.meshes.box,
        { tex = gtex, color = b.ground, roughness = 0.84 }, true)
    if b.water then
        -- Raised dry island causeways + dropship landing apron above water level
        S.planet_ents[#S.planet_ents + 1] = spawn_box(pid, nil, "pl_lz_pad", { 0.0, -0.25, 44.0 }, { 34.0, 0.5, 34.0 }, S.meshes.box, { tex = S.texs.rivets, color = { 0.44, 0.48, 0.52, 1.0 }, roughness = 0.7 }, true)
        S.planet_ents[#S.planet_ents + 1] = spawn_box(pid, nil, "pl_isle_c", { 0.0, -0.25, -18.0 }, { 32.0, 0.5, 28.0 }, S.meshes.box, { tex = gtex, color = b.ground, roughness = 0.8 }, true)
    end

    -- 3. Six Destructible ASCII Voxel City Towers & Bunkers (fracturable by Autocannons & J.E.N.S. Mini-Nukes!)
    local bldg_coords = {
        { -22, -10, true }, { 22, -10, true }, { -26, -38, true },
        {  26, -38, true }, { -12,  14, false }, { 14,  14, false },
    }
    for i = 1, #bldg_coords do
        local bc = bldg_coords[i]
        local layers = bc[3] and S.data.voxel_tower or S.data.voxel_bunker
        local sx, sy, sz = bc[3] and 8 or 6, #layers, bc[3] and 8 or 6
        local vs = bc[3] and 1.35 or 1.25
        local mid, vid = eng.asset.voxel_ascii(layers, sx, sy, sz, vs)
        local ve = eng.scene.spawn("vox_bldg_" .. i)
        eng.scene.set_pocket(ve, pid)
        eng.scene.set_pos(ve, bc[1], 0.0, bc[2])
        eng.scene.set_mesh(ve, mid, { color = b.vox_col, metallic = 0.25, roughness = 0.70, cast_shadow = true })
        eng.physics.add_body(ve, { shape = "voxel", motion = "static", pocket = pid, voxel_id = vid })
        S.planet_ents[#S.planet_ents + 1] = ve
        S.voxels[i] = { ent = ve, vid = vid, x = bc[1], z = bc[2], sx = sx, sy = sy, sz = sz, vs = vs, hits = 0 }
    end

    -- 4. Procedural Flora via eng.gen.spawn_flora + Volcanic/Horror accent lights
    for i = 1, 6 do
        local fx = ((i % 2 == 0) and 1 or -1) * (34.0 + (i * 3.5))
        local fz = 36.0 - i * 14.0
        local fl = eng.gen.spawn_flora(eng, {
            seed = eng.gen.seed_derive(pl.seed, "flora", i),
            temp_c = b.temp_c, moisture = b.moisture, gravity_g = b.gravity_g,
            fantasy = (pl.biome_id == "horror_moon" or pl.biome_id == "glacial") and 0.85 or 0.15,
            pos = { fx, 0.0, fz }, pocket = "planet",
        })
        S.planet_ents[#S.planet_ents + 1] = fl.entity
    end
    if pl.biome_id == "volcanic" then
        S.planet_ents[#S.planet_ents + 1] = spawn_box(pid, nil, "volc_magma", { 0.0, 0.03, -24.0 }, { 14.0, 0.06, 10.0 }, S.meshes.box, eng.fx.material("lava"), false)
    end

    -- 5. Systemic Chemistry Fuel Depot (eng.sim) ignitable by Mini-Nukes & weapons!
    eng.sim.init({ gx = 8, gy = 4, gz = 8, cell_size = 0.75, origin = { -3.0, 0.0, -28.0 }, pocket = pid })
    eng.sim.fill_box(0, 0, 0, 7, 0, 7, "stone", pid)
    eng.sim.fill_box(2, 1, 2, 5, 1, 5, "oil", pid)
    eng.sim.fill_box(3, 2, 3, 4, 2, 4, "wood", pid)
    S.sim_ent = eng.scene.spawn("fuel_depot_sim")
    eng.scene.set_pocket(S.sim_ent, pid)
    eng.scene.set_pos(S.sim_ent, -3.0, 0.0, -28.0)
    eng.scene.set_mesh(S.sim_ent, eng.sim.build_mesh(true, pid), { color = { 1, 1, 1, 1 }, roughness = 0.78 })
    S.planet_ents[#S.planet_ents + 1] = S.sim_ent

    -- 6. Spawn CoreUnit Squad (all 5 mechs with visible callsigns!)
    S.squad = {}
    for i = 1, 5 do
        local ox = (i - 3) * 7.5
        local oz = 34.0 + math.abs(i - 3) * 2.5
        local m = A.create_mech_state(i, false, ox, oz, 0.0, S.data, S.career.heatsink_lvl)
        m.startup_stage = (i == S.career.active_crew) and 0 or 3
        spawn_mech_visual(m, pid, S.meshes, S.texs, "cu_" .. m.callsign)
        sync_mech_visual(m)
        S.squad[i] = m
    end

    -- 7. Spawn Enemy Mechs + Contract-Specific Objectives (Fight / Patrol / Rescue)
    S.enemies = {}
    local n_foes = (pl.contract.kind == "fight") and 3 or 2
    for i = 1, n_foes do
        local ex = (i - 2) * 16.0
        local ez = -26.0 - (i * 8.0)
        local em = A.create_mech_state(i, true, ex, ez, 180.0, S.data, 0)
        spawn_mech_visual(em, pid, S.meshes, S.texs, "foe_" .. i)
        sync_mech_visual(em)
        S.enemies[i] = em
    end

    if pl.contract.kind == "patrol" then
        local pts = { { -20.0, 6.0 }, { 20.0, -18.0 }, { 0.0, -44.0 } }
        for i = 1, #pts do
            local be = spawn_box(pid, nil, "patrol_bcn_" .. i, { pts[i][1], 2.2, pts[i][2] }, { 1.4, 4.4, 1.4 }, S.meshes.cyl,
                { color = { 0.18, 0.92, 1.0, 1.0 }, emissive = { 0.3, 1.2, 1.4 } }, false)
            S.planet_ents[#S.planet_ents + 1] = be
            S.beacons[i] = { ent = be, x = pts[i][1], z = pts[i][2], scanned = false }
        end
    elseif pl.contract.kind == "rescue" then
        local vp = spawn_box(pid, nil, "vip_pod", { 0.0, 1.5, -42.0 }, { 3.4, 3.0, 3.4 }, S.meshes.box,
            { color = { 0.22, 0.94, 0.48, 1.0 }, emissive = { 0.25, 1.1, 0.45 } }, false)
        S.planet_ents[#S.planet_ents + 1] = vp
        S.vip = { ent = vp, x = 0.0, z = -42.0, rescued = false }
    end

    S.target_idx = 1
    S.target_zone_idx = 2 -- Default CT; Tab cycles zones/targets
    S.contract_phase = "ACTIVE"
    eng.scene.set_pos(S.dropship.entity, 0.0, S.dropship_landed and 0.0 or 28.0, 56.0)
    eng.scene.set_mesh(S.orb_planet_ent, eng.procgen.planet(pl.seed, 42.0, 8, 0.0), { color = b.ground, roughness = 0.78 })
end

-- ---------------------------------------------------------------------------
-- 8. Combat Firing, Voxel Mini-Nukes & AI Wingmen / Hostiles
-- ---------------------------------------------------------------------------
function A.detonate_mini_nuke(x, z, pocket)
    local nw = S.data.weapons.mini_nuke
    local rad = nw.blast_radius
    eng.audio.play(S.sfx.nuke, x, 2.0, z, pocket)
    eng.physics.blast(pocket, x, 2.0, z, rad * 1.4, 36.0)
    eng.particles.set_pos(S.fx_fire, x, 2.0, z, pocket); eng.particles.burst(S.fx_fire, 64)
    eng.particles.set_pos(S.fx_smoke, x, 4.5, z, pocket); eng.particles.burst(S.fx_smoke, 48)
    eng.particles.set_pos(S.fx_sparks, x, 2.5, z, pocket); eng.particles.burst(S.fx_sparks, 42)
    S.flashes[#S.flashes + 1] = { x = x, y = 4.5, z = z, pocket = pocket, t = 1.4, max_t = 1.4, size = 14.0, tex = S.texs.sp_expl }

    -- Fracture every destructible voxel building inside blast radius (carves craters + topples 6-DOF chunks!)
    local buildings_hit = 0
    for i = 1, #(S.voxels or {}) do
        local vb = S.voxels[i]
        local d = eng.math.dist3(x, 0, z, vb.x, 0, vb.z)
        if d <= rad + 8.0 then
            local lx = eng.math.clamp(x - vb.x, 0.5, vb.sx * vb.vs - 0.5)
            local lz = eng.math.clamp(z - vb.z, 0.5, vb.sz * vb.vs - 0.5)
            eng.physics.fracture_voxel(vb.ent, vb.vid, lx, 2.4, lz, nw.vox_radius)
            vb.hits = vb.hits + 1
            buildings_hit = buildings_hit + 1
            S.collateral_cbills = S.collateral_cbills + nw.collateral
        end
    end

    -- Ignite systemic chemistry fuel depot if near blast!
    if eng.math.dist3(x, 0, z, 0.0, 0.0, -25.0) <= rad + 12.0 then
        eng.sim.set_temp(3, 1, 3, 820.0, pocket)
        eng.sim.ignite(3, 1, 3, pocket)
    end

    -- Splash damage across enemies
    local kills = 0
    for i = 1, #(S.enemies or {}) do
        local em = S.enemies[i]
        if em.alive then
            local d = eng.math.dist3(x, 0, z, em.x, 0, em.z)
            if d <= rad * 1.35 then
                local falloff = math.max(0.35, 1.0 - d / (rad * 1.5))
                local _, killed = A.apply_zone_damage(em, "CT", nw.damage * falloff)
                if killed then kills = kills + 1; sync_mech_visual(em) end
            end
        end
    end
    S.nukes_detonated = (S.nukes_detonated or 0) + 1
    say(eng.i18n.t("quips_nuke"), 4.2)
    return buildings_hit, kills
end

function A.fire_mech_primary(shooter, target, target_zone, pocket)
    if not shooter.alive or shooter.fire_cd > 0.0 or shooter.shutdown_t > 0.0 or shooter.startup_stage < 3 then
        return false
    end
    local w_online = A.mech_weapons_online(shooter)
    if w_online <= 0 then return false end
    local pw = S.data.weapons.primary
    shooter.fire_cd = pw.cooldown
    shooter.heat = shooter.heat + pw.heat * (w_online * 0.5 + 0.5)
    eng.audio.play(shooter.is_enemy and S.sfx.laser or S.sfx.cannon, shooter.x, 7.5, shooter.z, pocket)

    if not target or not target.alive then return true end
    local d = eng.math.dist3(shooter.x, 0, shooter.z, target.x, 0, target.z)
    if d > pw.range then return true end

    local dmg = pw.damage * (shooter.is_enemy and 0.62 or 1.0) * (w_online * 0.55 + 0.45)
    if shooter.is_enemy and math.abs(target.speed) >= 5.5 and eng.math.rand() < 0.35 then
        if S.fun then eng.fun.record_near_miss(S.fun) end
        return true
    end
    if not shooter.is_enemy and S.squad[1] and S.squad[1].alive then dmg = dmg * 1.15 end -- XRAY uplink bonus
    local zn = target_zone or ZONES[((math.floor(S.t * 10) + shooter.crew_idx) % #ZONES) + 1]
    local lost, killed = A.apply_zone_damage(target, zn, dmg)
    eng.particles.set_pos(S.fx_sparks, target.x, 7.2, target.z, pocket)
    eng.particles.burst(S.fx_sparks, 14)
    S.flashes[#S.flashes + 1] = { x = target.x, y = 7.4, z = target.z, pocket = pocket, t = 0.28, max_t = 0.28, size = 3.2, tex = S.texs.sp_expl }
    if lost and (zn == "LA" or zn == "RA") then
        spawn_severed_limb(pocket, target.x + (zn == "LA" and -2.6 or 2.6), 7.5, target.z, target.spec.accent)
        if not shooter.is_enemy then say(eng.i18n.t("quips_limb_lost"), 3.5) end
    end
    if killed then
        eng.audio.play(S.sfx.boom, target.x, 6.0, target.z, pocket)
        eng.particles.set_pos(S.fx_fire, target.x, 6.5, target.z, pocket); eng.particles.burst(S.fx_fire, 34)
        eng.physics.blast(pocket, target.x, 4.0, target.z, 10.0, 18.0)
        sync_mech_visual(target)
    end
    if not shooter.is_enemy and S.fun then eng.fun.record_action(S.fun, true) end
    return true
end

function A.fire_mech_nuke(shooter, aim_x, aim_z, pocket)
    if not shooter.alive or shooter.nukes <= 0 or shooter.nuke_cd > 0.0 or shooter.shutdown_t > 0.0 or shooter.startup_stage < 3 then
        return false
    end
    local nw = S.data.weapons.mini_nuke
    shooter.nukes = shooter.nukes - 1
    shooter.nuke_cd = nw.cooldown
    shooter.heat = shooter.heat + nw.heat
    A.detonate_mini_nuke(aim_x, aim_z, pocket)
    if S.fun then eng.fun.record_action(S.fun, true) end
    return true
end

local function find_nearest_alive(list, x, z)
    local best, bd = nil, 1e9
    for i = 1, #(list or {}) do
        local m = list[i]
        if m.alive then
            local d = eng.math.dist3(x, 0, z, m.x, 0, m.z)
            if d < bd then bd = d; best = m end
        end
    end
    return best, bd
end

local function step_ai_units(dt, b_heat)
    local pid = S.pk.planet
    local pmech = S.squad[S.career.active_crew]
    -- CoreUnit AI Wingmen (unfilled crew slots!)
    for i = 1, #S.squad do
        local m = S.squad[i]
        if i ~= S.career.active_crew and m.alive then
            local foe, fd = find_nearest_alive(S.enemies, m.x, m.z)
            local tx = pmech.x + (i - 3) * 8.0
            local tz = pmech.z + 4.0
            if foe and fd < 65.0 then tx, tz = foe.x, foe.z + 18.0 end
            local desired_yaw = math.atan2(-(tx - m.x), -(tz - m.z)) * (180.0 / math.pi)
            local dy = ((desired_yaw - m.leg_yaw + 540.0) % 360.0) - 180.0
            local dist_t = eng.math.dist3(m.x, 0, m.z, tx, 0, tz)
            m.throttle_step = (dist_t > 8.0) and 2 or 0
            local wy, wen = eng.render.water_height(m.x, m.z, pid)
            A.step_mech_sim(m, dt, { leg_turn = eng.math.clamp(-dy / 35.0, -1, 1), pocket = pid }, b_heat, wen and wy > -0.4)
            -- FOENX Medic Perk: welds damaged CoreUnit allies!
            if m.spec.perk == "medic" and m.fire_cd <= 0.0 and pmech.alive then
                local healed = A.heal_weakest_zone(pmech, S.data.weapons.nano_weld.heal)
                if healed then
                    m.fire_cd = 1.4
                    m.heat = m.heat + S.data.weapons.nano_weld.heat
                    say(eng.i18n.t("quips_weld"), 3.0)
                end
            elseif foe and fd < 65.0 and m.heat < 82.0 then
                A.fire_mech_primary(m, foe, "CT", pid)
            end
            sync_mech_visual(m)
        end
    end

    -- Hostile Enforcer Mechs (with >= 0.4s telegraph warning before shooting!)
    for i = 1, #S.enemies do
        local em = S.enemies[i]
        if em.alive then
            local tgt, td = find_nearest_alive(S.squad, em.x, em.z)
            if tgt then
                local desired_yaw = math.atan2(-(tgt.x - em.x), -(tgt.z - em.z)) * (180.0 / math.pi)
                local dy = ((desired_yaw - em.leg_yaw + 540.0) % 360.0) - 180.0
                em.throttle_step = (td > 24.0) and 2 or ((td < 14.0) and -1 or 1)
                A.step_mech_sim(em, dt, { leg_turn = eng.math.clamp(-dy / 35.0, -1, 1), pocket = pid }, b_heat, false)
                if td < 60.0 and em.fire_cd <= 0.0 then
                    em.telegraph_t = em.telegraph_t + dt
                    if em.telegraph_t >= 0.42 then
                        em.telegraph_t = 0.0
                        A.fire_mech_primary(em, tgt, nil, pid)
                        if tgt == pmech and S.fun then eng.fun.record_near_miss(S.fun) end
                    end
                end
            end
            sync_mech_visual(em)
        end
    end
end

-- ---------------------------------------------------------------------------
-- 9. Seamless First-Person Transitions (Zero-Shortcut State Machine)
-- ---------------------------------------------------------------------------
function A.enter_stage(stage)
    S.stage = stage
    S.stage_t = 0.0
    if stage == "station" then
        S.pocket = S.pk.station
        S.px, S.py, S.pz, S.yaw, S.pitch = 0.0, 1.65, 5.5, 0.0, 0.0
    elseif stage == "shuttle_walk" then
        S.pocket = S.pk.shuttle
        S.px, S.py, S.pz, S.yaw, S.pitch = 0.0, 1.65, 3.2, 0.0, 0.0
    elseif stage == "shuttle_fly" then
        S.pocket = S.pk.shuttle
        S.px, S.py, S.pz, S.yaw, S.pitch = 0.0, 1.72, -3.2, 0.0, 0.0
        S.transit_dur = (S.career.active_crew == 3) and 14.0 or 18.0
        say(eng.i18n.t("quips_shuttle"), 4.0)
    elseif stage == "jumpship" then
        S.pocket = S.pk.jumpship
        S.px, S.py, S.pz, S.yaw, S.pitch = 0.0, 1.65, 8.5, 0.0, 0.0
    elseif stage == "dropship_walk" then
        S.pocket = S.pk.dropship
        S.px, S.py, S.pz, S.yaw, S.pitch = 0.0, 1.65, 8.0, 0.0, 0.0
    elseif stage == "dropship_fly" then
        S.pocket = S.pk.dropship
        S.px, S.py, S.pz, S.yaw, S.pitch = 0.0, 2.2, -9.2, 0.0, -5.0
        S.transit_dur = (S.career.active_crew == 3) and 15.0 or 20.0
        say(eng.i18n.t("quips_drop"), 4.2)
    elseif stage == "mech_cockpit" then
        S.pocket = S.pk.cockpit
        S.px, S.py, S.pz, S.yaw, S.pitch = 0.0, 1.75, -0.2, 0.0, 0.0
        S.ext_cam = false
        local pm = S.squad[S.career.active_crew]
        if pm and pm.parts then
            eng.scene.set_parent(S.cp_win_ext, pm.parts.torso)
            eng.scene.set_pos(S.cp_win_ext, 0.0, 2.8, -1.75)
            eng.scene.set_rot_deg(S.cp_win_ext, 0.0, 180.0, 0.0)
        end
    elseif stage == "planet_eva" then
        S.pocket = S.pk.planet
        local pm = S.squad[S.career.active_crew]
        S.px, S.py, S.pz = pm.x, 1.65, pm.z - 4.2
        S.yaw, S.pitch = pm.leg_yaw, 0.0
    end
end

local function check_contract_completion()
    if S.contract_phase ~= "ACTIVE" then return end
    local pl = S.solar.planets[S.selected_planet]
    local c = pl.contract
    local done = false
    if c.kind == "fight" then
        done = (find_nearest_alive(S.enemies, 0, 0) == nil)
    elseif c.kind == "patrol" then
        done = true
        for i = 1, #S.beacons do
            local b = S.beacons[i]
            local pm = S.squad[S.career.active_crew]
            if not b.scanned and eng.math.dist3(pm.x, 0, pm.z, b.x, 0, b.z) < 10.0 then
                b.scanned = true
                eng.scene.set_mesh(b.ent, S.meshes.cyl, { color = { 0.25, 1.0, 0.40, 1.0 }, emissive = { 0.3, 1.3, 0.4 } })
                eng.audio.play(S.sfx.chime, b.x, 2.0, b.z, S.pk.planet)
            end
            if not b.scanned then done = false end
        end
    elseif c.kind == "rescue" and S.vip then
        local pm = S.squad[S.career.active_crew]
        local rx = (S.stage == "planet_eva") and S.px or pm.x
        local rz = (S.stage == "planet_eva") and S.pz or pm.z
        if not S.vip.rescued and eng.math.dist3(rx, 0, rz, S.vip.x, 0, S.vip.z) < 9.0 then
            S.vip.rescued = true
            eng.scene.set_scale(S.vip.ent, 0.01, 0.01, 0.01)
            eng.audio.play(S.sfx.chime, rx, 2.0, rz, S.pk.planet)
            say("VIP aboard! Return to the Dropship ramp!", 4.0)
        end
        done = S.vip.rescued
    end
    if done then
        S.contract_phase = "EXTRACT"
        pl.contract.done = true
        say(eng.i18n.t("quips_extract"), 5.0)
    end
end

-- ---------------------------------------------------------------------------
-- 10. Engine Lifecycle: init(), update(dt), draw()
-- ---------------------------------------------------------------------------
function init()
    eng.xr.set_mode("cockpit")
    eng.render.set_pipeline("forward")
    eng.input.set_mouse_lock(true)

    S.data = A.default_data()
    eng.mod.emit("jens:init_data", S.data)

    -- Cache all GPU meshes, textures, callsign plates & retro synth clips ONCE
    S.meshes = {
        box = eng.asset.box(1, 1, 1),
        cyl = eng.asset.cylinder(0.5, 0.5, 1.0, 10),
        sph = eng.asset.sphere(0.5, 10, 12),
    }
    S.texs = {
        rivets = eng.procgen.texture("metal_rivets", 101, 64),
        panel  = eng.procgen.texture("sci_fi_panel", 202, 64),
        rust   = eng.procgen.texture("rust_metal", 303, 64),
        biomes = {
            stone_brick    = eng.procgen.texture("stone_brick", 11, 64),
            cobble         = eng.procgen.texture("cobble", 12, 64),
            water_caustics = eng.procgen.texture("water_caustics", 13, 64),
            sci_fi_panel   = eng.procgen.texture("sci_fi_panel", 14, 64),
            lava_cracks    = eng.procgen.texture("lava_cracks", 15, 64),
            marble         = eng.procgen.texture("marble", 16, 64),
            grass          = eng.procgen.texture("grass", 17, 64),
            rust_metal     = eng.procgen.texture("rust_metal", 18, 64),
        },
        plates = {
            XRAY       = eng.asset.load_texture("assets/textures/callsign_xray.png", true),
            C6P        = eng.asset.load_texture("assets/textures/callsign_c6p.png", true),
            DRDOOM     = eng.asset.load_texture("assets/textures/callsign_drdoom.png", true),
            BLOODMAKER = eng.asset.load_texture("assets/textures/callsign_bloodmaker.png", true),
            FOENX      = eng.asset.load_texture("assets/textures/callsign_foenx.png", true),
        },
        sign_jens     = eng.asset.load_texture("assets/textures/sign_jens.png", true),
        sign_coreunit = eng.asset.load_texture("assets/textures/sign_coreunit.png", true),
        sp_nuke       = eng.asset.load_texture("assets/textures/sprite_nuke.png", true),
        sp_target     = eng.asset.load_texture("assets/textures/sprite_target.png", true),
        sp_vip        = eng.asset.load_texture("assets/textures/sprite_vip.png", true),
        sp_expl       = eng.asset.load_texture("assets/textures/sprite_explosion.png", true),
    }
    S.sfx = {
        cannon = eng.audio.synth("noise", 160, 0.16, 55),
        laser  = eng.audio.synth("saw", 640, 0.14, 240),
        nuke   = eng.audio.synth("noise", 95, 0.85, 22),
        boom   = eng.audio.synth("noise", 130, 0.45, 34),
        chime  = eng.audio.synth("sine", 520, 0.18, 880),
        step   = eng.audio.synth("triangle", 85, 0.10, 42),
    }

    S.career = A.load_career(4242)
    S.solar = A.generate_solar_system(S.career.system_seed, S.data)
    S.selected_planet = 1
    S.active_contract = nil
    S.contract_phase = "NONE" -- NONE | BRIEFED | ACTIVE | EXTRACT | READY_PAYOUT
    S.jumpship_at_planet = false
    S.dropship_landed = false
    S.split_count = 1
    S.ext_cam = false
    S.t = 0.0
    S.sim_acc = 0.0
    S.nukes_detonated = 0
    S.fun = eng.fun.new_tracker()
    S.prompt = ""

    build_static_universe()
    rebuild_holomap()
    A.build_planet_surface(S.solar.planets[S.selected_planet])

    -- Cross-Platform Multiplayer Setup (1-5P WebSocket Server / Client)
    if eng.net.is_server() then
        S.mp_srv = eng.mp.create_server(eng, {
            seed = S.career.system_seed, snapshot_hz = 20,
            on_join = function(cid, p) p.crew = ((cid - 1) % 5) + 1; p.pk = S.pk.station end,
            on_input = function(cid, p, pkt)
                p.x = pkt.x or p.x; p.y = pkt.y or p.y; p.z = pkt.z or p.z
                p.yaw = pkt.yaw or p.yaw; p.pk = pkt.pk or p.pk
            end,
        })
    else
        S.mp_srv = nil
        S.mp_cli = eng.mp.create_client(eng, {
            on_welcome = function(id, seed)
                S.career.active_crew = ((id - 1) % 5) + 1
                S.solar = A.generate_solar_system(seed, S.data)
                rebuild_holomap()
            end,
        })
        if S.mp_cli.url then S.mp_cli:connect() end
    end

    A.enter_stage("station")
    say(eng.i18n.t("quips_boot"), 5.0)
    eng.camera.set(S.px, S.py, S.pz, S.pitch, S.yaw, 0.0, S.pocket)
end

local function handle_split_toggles()
    if eng.input.pressed("toggle_split") then
        S.split_count = (S.split_count == 1) and 2 or 1
        eng.camera.set_split(S.split_count, (S.split_count == 2) and "vertical" or nil)
    elseif eng.input.pressed("split_1") then S.split_count = 1; eng.camera.set_split(1)
    elseif eng.input.pressed("split_2") then S.split_count = 2; eng.camera.set_split(2, "vertical")
    elseif eng.input.pressed("split_4") then S.split_count = 4; eng.camera.set_split(4, "grid4") end
end

local function walk_fp(dt, speed)
    local ny, np, dx, dz = eng.camera.fps_steer(S.yaw, S.pitch, speed, dt)
    S.yaw, S.pitch = ny, np
    local nx, nz = eng.physics.slide_move(S.pocket, S.px, S.py - 0.85, S.pz, dx, dz, 0.40)
    S.px, S.pz = nx, nz
    eng.fun.record_position(S.fun, S.px, S.pz, 3.0)
end

function update(dt)
    S.t = S.t + dt
    S.stage_t = S.stage_t + dt
    if S.comms_t > 0.0 then S.comms_t = math.max(0.0, S.comms_t - dt) end
    S.prompt = ""

    if S.mp_srv then S.mp_srv:step(dt); return end
    if S.mp_cli then
        S.mp_cli:step(dt, { x = S.px, y = S.py, z = S.pz, yaw = S.yaw, pk = S.pocket })
    end
    handle_split_toggles()

    -- Animate orbital debris & flash lifetimes
    for i = 1, #S.orb_debris do
        local d = S.orb_debris[i]
        eng.scene.set_rot_deg(d.ent, S.t * 18.0 + i * 20.0, S.t * 25.0, 0.0)
    end
    for i = #S.flashes, 1, -1 do
        S.flashes[i].t = S.flashes[i].t - dt
        if S.flashes[i].t <= 0.0 then table.remove(S.flashes, i) end
    end

    local use = eng.input.pressed("interact")
    local tab = eng.input.pressed("switch_crew")
    local fire = eng.input.pressed("fire")
    local nuke_btn = eng.input.pressed("jump")
    local cam_btn = eng.input.pressed("toggle_cam")

    if S.stage == "station" then
        walk_fp(dt, 5.5)
        if tab then
            S.career.active_crew = (S.career.active_crew % 5) + 1
            say("Selected CoreUnit Pilot: " .. S.data.crew[S.career.active_crew].name .. " (" .. S.data.crew[S.career.active_crew].callsign .. ")", 3.0)
        end
        if eng.math.dist3(S.px, 0, S.pz, 0.0, 0, -5.8) < 3.4 then
            local pl = S.solar.planets[S.selected_planet]
            if S.contract_phase == "READY_PAYOUT" then
                S.prompt = "[E] Collect Payout from Contact"
                if use then
                    local net, fine = A.settle_payout(S.career, pl.contract.payout, S.collateral_cbills)
                    A.save_career(S.career)
                    S.contract_phase = "NONE"
                    S.active_contract = nil
                    eng.audio.play(S.sfx.chime, 0, 1.5, -5.8, S.pk.station)
                    say("Paid " .. net .. " C-Bills (Crater Fine: -" .. fine .. ")! " .. eng.i18n.t("quips_payout"), 5.5)
                end
            else
                S.prompt = "[E] Accept Contract: " .. pl.contract.title .. " | [Space] Next Planet"
                if nuke_btn then S.selected_planet = (S.selected_planet % #S.solar.planets) + 1 end
                if use then
                    S.active_contract = pl.contract
                    S.contract_phase = "BRIEFED"
                    eng.audio.play(S.sfx.chime, 0, 1.5, -5.8, S.pk.station)
                    say(eng.i18n.t("quips_contract"), 4.5)
                end
            end
        elseif eng.math.dist3(S.px, 0, S.pz, -7.2, 0, -4.0) < 3.2 then
            S.prompt = "[E] Refit Mechs, Upgrade Sinks & Restock Nukes (8k) | [Space] New Star System"
            if use then
                local _, msg = A.service_repair_and_restock(S.career, S.squad, S.data)
                A.save_career(S.career)
                say(msg, 4.0)
            elseif nuke_btn then
                S.career.system_seed = S.career.system_seed + 137
                S.career.systems_cleared = S.career.systems_cleared + 1
                S.solar = A.generate_solar_system(S.career.system_seed, S.data)
                S.selected_planet = 1
                rebuild_holomap()
                A.save_career(S.career)
                say("Charted new system: " .. S.solar.name .. " (" .. #S.solar.planets .. " worlds)!", 4.5)
            end
        elseif eng.math.dist3(S.px, 0, S.pz, 9.2, 0, 0.0) < 3.0 then
            S.prompt = "[E] Board CoreUnit Orbital Shuttle"
            if use then S.shuttle_dock = "station"; A.enter_stage("shuttle_walk") end
        end

    elseif S.stage == "shuttle_walk" then
        walk_fp(dt, 4.6)
        if eng.math.dist3(S.px, 0, S.pz, 0.0, 0, -3.4) < 2.2 then
            S.prompt = "[E] Sit at Shuttle Helm & Launch"
            if use then A.enter_stage("shuttle_fly") end
        elseif S.pz >= 3.0 then
            S.prompt = "[E] Disembark Shuttle Ramp"
            if use then
                A.enter_stage((S.shuttle_dock == "station") and "station" or "jumpship")
            end
        end

    elseif S.stage == "shuttle_fly" then
        local mdx, mdy = eng.input.mouse_delta()
        S.yaw = eng.math.clamp(S.yaw - mdx * 0.14, -32.0, 32.0)
        S.pitch = eng.math.clamp(S.pitch - mdy * 0.14, -20.0, 20.0)
        local fwd = eng.input.down("up") and 1.0 or (eng.input.down("down") and -0.4 or 0.45)
        if eng.input.down("jump") then fwd = 1.35 end
        local turn = (eng.input.down("right") and 1.0 or 0.0) - (eng.input.down("left") and 1.0 or 0.0)
        local to_js = (S.shuttle_dock == "station")
        S.shuttle.yaw_deg = to_js and (turn * -18.0) or (180.0 + turn * -18.0)
        S.shuttle:set_helm_input(fwd, turn * 0.25)
        S.shuttle:step(dt)
        S.prompt = "[W/Space] Thrust [A/D] Dodge Debris [E] Auto-Dock (" .. tostring(math.floor(math.abs(S.shuttle.pos_z - (to_js and -22.0 or 78.0)))) .. "m)"
        local arrived = (to_js and S.shuttle.pos_z <= -18.0) or ((not to_js) and S.shuttle.pos_z >= 74.0) or (S.stage_t >= S.transit_dur)
        if arrived or (use and S.stage_t > 0.6) then
            S.shuttle_dock = to_js and "jumpship" or "station"
            S.shuttle.pos_z = to_js and -20.0 or 78.0
            S.shuttle:set_helm_input(0.0, 0.0)
            S.shuttle:step(0.016)
            eng.audio.play(S.sfx.chime, 0, 1.5, 0, S.pk.shuttle)
            A.enter_stage("shuttle_walk")
            say("Shuttle docked at " .. ((S.shuttle_dock == "jumpship") and "CoreUnit Jumpship!" or "Space Station!"), 3.5)
        end

    elseif S.stage == "jumpship" then
        walk_fp(dt, 5.4)
        if eng.math.dist3(S.px, 0, S.pz, -7.0, 0, -4.5) < 3.4 then
            local pl = S.solar.planets[S.selected_planet]
            S.prompt = "[Tab] Cycle Planet (" .. pl.name .. " - " .. pl.biome.label .. ") | [E] Pull Parody Hyper-Jump Lever"
            if tab then S.selected_planet = (S.selected_planet % #S.solar.planets) + 1 end
            if use then
                S.jumpship_at_planet = not S.jumpship_at_planet
                if S.jumpship_at_planet then A.build_planet_surface(pl) end
                eng.audio.play(S.sfx.boom, 0, 2.0, -4.5, S.pk.jumpship)
                say(S.jumpship_at_planet and (eng.i18n.t("quips_jump") .. " -> " .. pl.name) or "Hyper-Jumped back to Space Station orbit!", 4.5)
            end
        elseif eng.math.dist3(S.px, 0, S.pz, 7.0, 0, -4.5) < 3.4 then
            S.prompt = "[E] BLOODMAKER Engineering Refit & Nuke Restock (8,000 C-Bills)"
            if use then
                local _, msg = A.service_repair_and_restock(S.career, S.squad, S.data)
                A.save_career(S.career)
                say(msg, 3.8)
            end
        elseif eng.math.dist3(S.px, 0, S.pz, 0.0, 0, -13.2) < 3.4 then
            S.prompt = "[E] Board Union Dropship"
            if use then A.enter_stage("dropship_walk") end
        elseif eng.math.dist3(S.px, 0, S.pz, 0.0, 0, 11.2) < 3.4 then
            S.prompt = "[E] Board Orbital Shuttle"
            if use then S.shuttle_dock = "jumpship"; A.enter_stage("shuttle_walk") end
        end

    elseif S.stage == "dropship_walk" then
        walk_fp(dt, 5.2)
        if eng.math.dist3(S.px, 0, S.pz, 0.0, 0, -9.6) < 3.0 then
            S.prompt = S.dropship_landed and "[E] Dropship Bridge: Lift Off to Jumpship Orbit" or "[E] Dropship Bridge: Drop to Planet Surface"
            if use then A.enter_stage("dropship_fly") end
        elseif (not S.dropship_landed) and S.pz >= 8.2 then
            S.prompt = "[E] Return to CoreUnit Jumpship Hangar"
            if use then A.enter_stage("jumpship") end
        else
            for i = 1, #S.gantry_spots do
                local gs = S.gantry_spots[i]
                if eng.math.dist3(S.px, 0, S.pz, gs.x, 0, gs.z) < 2.8 then
                    S.prompt = "[E] Climb Gantry into " .. gs.callsign .. " (" .. S.data.crew[i].chassis .. ")"
                    if use then
                        S.career.active_crew = i
                        if not S.dropship_landed then
                            say("Land the Dropship from the Bridge before deploying Mechs!", 3.5)
                        else
                            S.squad[i].startup_stage = 0
                            A.enter_stage("mech_cockpit")
                        end
                    end
                    break
                end
            end
        end

    elseif S.stage == "dropship_fly" then
        local descending = not S.dropship_landed
        local target_y = descending and 0.0 or 32.0
        local cur_x, cur_y, cur_z = eng.scene.get_pos(S.dropship.entity)
        local step_y = (descending and -2.4 or 2.8) * (eng.input.down("jump") and 1.8 or 1.0) * dt
        local ny = descending and math.max(target_y, cur_y + step_y) or math.min(target_y, cur_y + step_y)
        eng.scene.set_pos(S.dropship.entity, cur_x, ny, cur_z)
        eng.portal.sync_kinematics(dt)
        if descending and ny > 2.0 then
            eng.particles.set_pos(S.fx_entry, cur_x, ny + 4.0, cur_z - 10.0, S.pk.planet)
            eng.particles.burst(S.fx_entry, 6)
        end
        S.prompt = (descending and "ATMOSPHERIC DROP: " or "ORBITAL ASCENT: ") .. tostring(math.floor(ny * 10)) .. "m | [Space] Burn [E] Touchdown/Dock"
        if (descending and ny <= 0.1) or ((not descending) and ny >= 31.8) or (use and S.stage_t > 0.6) then
            S.dropship_landed = descending
            eng.scene.set_pos(S.dropship.entity, 0.0, descending and 0.0 or 32.0, 56.0)
            eng.audio.play(S.sfx.boom, 0, 2.0, 56.0, S.pk.planet)
            if not descending and S.contract_phase == "EXTRACT" then S.contract_phase = "READY_PAYOUT" end
            A.enter_stage("dropship_walk")
            say(descending and "Touchdown! Ramp lowered — climb into your Mech gantry!" or "Docked in Jumpship! Walk aft to Jumpship Bridge!", 4.5)
        end

    elseif S.stage == "mech_cockpit" then
        local pm = S.squad[S.career.active_crew]
        local pl = S.solar.planets[S.selected_planet]
        if pm.startup_stage < 3 then
            S.prompt = "[E] Mech Startup (" .. pm.startup_stage .. "/3): Reactor -> Gyro -> Weapons"
            if use then
                pm.startup_stage = pm.startup_stage + 1
                eng.audio.play(S.sfx.chime, 0, 1.5, 0, S.pk.cockpit)
                local sk = { "quips_startup_1", "quips_startup_2", "quips_startup_3" }
                say(eng.i18n.t(sk[pm.startup_stage]), 3.0)
            end
        else
            local mdx, mdy = eng.input.mouse_delta()
            local lturn = (eng.input.down("right") and 1.0 or 0.0) - (eng.input.down("left") and 1.0 or 0.0)
            local center_t = false
            if cam_btn then
                if math.abs(pm.torso_yaw) > 4.0 then center_t = true else S.ext_cam = not S.ext_cam end
            end
            local wy, wen = eng.render.water_height(pm.x, pm.z, S.pk.planet)
            local prev_sh = pm.shutdown_t
            A.step_mech_sim(pm, dt, {
                throttle_up = eng.input.pressed("up"),
                throttle_down = eng.input.pressed("down"),
                leg_turn = lturn,
                torso_dyaw = -mdx * 0.22,
                arm_dpitch = -mdy * 0.16,
                center_torso = center_t,
                pocket = S.pk.planet,
            }, pl.biome.heat_mod, wen and wy > -0.4)
            if pm.shutdown_t > 0.0 and prev_sh <= 0.0 then say(eng.i18n.t("quips_shutdown"), 3.5) end
            if pm.heat >= 85.0 and pm.heat < 88.0 then say(eng.i18n.t("quips_heat_warn"), 3.0) end
            sync_mech_visual(pm)
            eng.portal.sync_kinematics(dt)
            eng.fun.record_position(S.fun, pm.x, pm.z, 6.0)

            -- Target & Component Cycling (Tab)
            if tab then
                S.target_zone_idx = (S.target_zone_idx % #ZONES) + 1
                if S.target_zone_idx == 1 and #S.enemies > 0 then
                    S.target_idx = (S.target_idx % #S.enemies) + 1
                end
            end
            local tgt = S.enemies[S.target_idx]
            if not tgt or not tgt.alive then
                tgt = find_nearest_alive(S.enemies, pm.x, pm.z)
                for i = 1, #S.enemies do if S.enemies[i] == tgt then S.target_idx = i end end
            end

            -- Weapons & J.E.N.S. Tactical Mini-Nuke
            if fire then
                if pm.spec.perk == "medic" and not tgt then
                    A.heal_weakest_zone(pm, S.data.weapons.nano_weld.heal)
                else
                    A.fire_mech_primary(pm, tgt, ZONES[S.target_zone_idx], S.pk.planet)
                end
            end
            if nuke_btn then
                local aim_rad = (pm.leg_yaw + pm.torso_yaw) * (math.pi / 180.0)
                local tx = tgt and tgt.x or (pm.x - math.sin(aim_rad) * 28.0)
                local tz = tgt and tgt.z or (pm.z - math.cos(aim_rad) * 28.0)
                A.fire_mech_nuke(pm, tx, tz, S.pk.planet)
            end

            -- Use (E): Heat Override when hot, Extract on Dropship ramp, or Power-Down EVA Exit at 0% throttle!
            local at_ramp = eng.math.dist3(pm.x, 0, pm.z, 0.0, 0, 44.0) < 10.5
            if pm.heat >= 85.0 or pm.shutdown_t > 0.0 then
                S.prompt = "[E] Toggle Heat Override (" .. (pm.override and "ON" or "OFF") .. ")"
                if use then
                    pm.override = not pm.override
                    if pm.override then pm.shutdown_t = 0.0; say(eng.i18n.t("quips_override"), 3.5) end
                end
            elseif at_ramp and S.contract_phase == "EXTRACT" then
                S.prompt = "[E] Park Mech in Dropship Bay & Climb Out"
                if use then pm.throttle_step = 0; A.enter_stage("dropship_walk") end
            elseif pm.throttle_step == 0 then
                S.prompt = "[E] Shut Down & Exit Mech On Foot (EVA) | [W/S] Throttle [Space] Mini-Nuke"
                if use then A.enter_stage("planet_eva") end
            end

            step_ai_units(dt, pl.biome.heat_mod)
            check_contract_completion()
            -- Step systemic chemistry fuel fire
            eng.sim.step(dt, S.pk.planet)
            S.sim_acc = S.sim_acc + dt
            if S.sim_acc >= 0.25 then
                S.sim_acc = 0.0
                eng.scene.set_mesh(S.sim_ent, eng.sim.build_mesh(true, S.pk.planet), { color = { 1, 1, 1, 1 }, roughness = 0.78 })
            end
        end

    elseif S.stage == "planet_eva" then
        walk_fp(dt, 5.2)
        local pm = S.squad[S.career.active_crew]
        check_contract_completion()
        if eng.math.dist3(S.px, 0, S.pz, pm.x, 0, pm.z) < 6.5 then
            S.prompt = "[E] Climb Gantry Back Into " .. pm.callsign .. " Cockpit"
            if use then A.enter_stage("mech_cockpit") end
        elseif eng.math.dist3(S.px, 0, S.pz, 0.0, 0, 45.0) < 7.0 then
            S.prompt = "[E] Walk Up Dropship Ramp"
            if use then A.enter_stage("dropship_walk") end
        end
    end

    -- Camera placement (Cockpit pocket OR Exterior 3rd-person callsign inspection cam OR 1st-person on foot!)
    if S.stage == "mech_cockpit" and S.ext_cam then
        local pm = S.squad[S.career.active_crew]
        local rad = (pm.leg_yaw + pm.torso_yaw) * (math.pi / 180.0)
        local cx = pm.x + math.sin(rad) * 18.0
        local cz = pm.z + math.cos(rad) * 18.0
        eng.camera.look_at(cx, 12.5, cz, pm.x, 7.8, pm.z, S.pk.planet)
    elseif S.stage == "mech_cockpit" then
        local pm = S.squad[S.career.active_crew]
        local sway_y = math.sin(pm.step_phase) * 0.05 * math.min(1.0, math.abs(pm.speed) / 5.0)
        eng.camera.set(S.px, S.py + sway_y, S.pz, pm.arm_pitch * 0.45, 0.0, sway_y * 18.0, S.pk.cockpit)
    else
        eng.camera.set(S.px, S.py, S.pz, S.pitch, S.yaw, 0.0, S.pocket)
    end

    -- Split-Screen Secondary Viewports (Players 2..4 see wingman cockpit/follow views!)
    for vi = 2, S.split_count do
        local wm = S.squad[vi]
        if wm then
            local rad = wm.leg_yaw * (math.pi / 180.0)
            eng.camera.look_at_view(vi, wm.x + math.sin(rad) * 14.0, 10.5, wm.z + math.cos(rad) * 14.0, wm.x, 7.2, wm.z, S.pk.planet)
        end
    end
end

local function zone_str(m)
    local out = {}
    for i = 1, #ZONES do
        local k = ZONES[i]
        local z = m.zones[k]
        out[i] = k .. ":" .. (z.lost and "XX" or tostring(math.floor(z.a)))
    end
    return table.concat(out, " ")
end

function draw()
    -- 3D Billboard Sprites (target lock diamonds, VIP beacons, explosions — always y >= 1.5m!)
    if S.stage == "mech_cockpit" or S.stage == "planet_eva" or S.stage == "dropship_fly" then
        local tgt = S.enemies[S.target_idx]
        if tgt and tgt.alive then
            eng.render.draw_sprite(tgt.x, 12.6, tgt.z, 2.8, 2.8, S.texs.sp_target, 1.0, 0.35, 0.25, S.pk.planet, true)
        end
        if S.vip and not S.vip.rescued then
            eng.render.draw_sprite(S.vip.x, 5.2, S.vip.z, 2.6, 2.6, S.texs.sp_vip, 0.35, 1.0, 0.55, S.pk.planet, false)
        end
        for i = 1, #S.flashes do
            local fl = S.flashes[i]
            local sc = fl.size * (0.4 + 0.6 * (fl.t / fl.max_t))
            eng.render.draw_sprite(fl.x, fl.y, fl.z, sc, sc, fl.tex, 1.0, 0.85, 0.45, fl.pocket, true)
        end
    end

    local crew = S.data.crew[S.career.active_crew]
    local pl = S.solar.planets[S.selected_planet]
    eng.ui.label(16, 14, eng.i18n.t("title") .. " | " .. crew.callsign .. " (" .. crew.name .. ") | " .. S.career.cbills .. " C-Bills", 0.92, { 1.0, 0.88, 0.35, 1.0 })
    eng.ui.label(16, 36, "SYSTEM: " .. S.solar.name .. " (" .. #S.solar.planets .. " worlds) | WORLD: " .. pl.name .. " [" .. pl.biome.label .. "] | CONTRACT: " .. S.contract_phase, 0.80, { 0.72, 0.92, 1.0, 1.0 })

    if S.stage == "mech_cockpit" then
        local pm = S.squad[S.career.active_crew]
        local thr_pct = math.floor((THROTTLE_FRACS[pm.throttle_step] or 0) * 100)
        local cool_tag = pm.in_water and " [WATER 3x COOL]" or ""
        local ov_tag = pm.override and " [OVERRIDE!]" or (pm.shutdown_t > 0 and " [SHUTDOWN]" or "")
        eng.ui.label(16, 60, "MECH: " .. pm.spec.chassis .. " | THROTTLE: " .. thr_pct .. "% | LEGS: " .. math.floor(pm.leg_yaw) .. "deg | TORSO: " .. math.floor(pm.torso_yaw) .. "deg", 0.84, { 0.45, 1.0, 0.62, 1.0 })
        eng.ui.label(16, 82, "HEAT: " .. math.floor(pm.heat) .. "% | J.E.N.S. MINI-NUKES: " .. pm.nukes .. " | COLLATERAL: " .. S.collateral_cbills .. " C-Bills" .. cool_tag .. ov_tag, 0.82, { 1.0, 0.56, 0.28, 1.0 })
        eng.ui.label(16, 104, "SELF  [" .. zone_str(pm) .. "]", 0.76, { 0.78, 0.95, 0.84, 1.0 })
        local tgt = S.enemies[S.target_idx]
        if tgt and tgt.alive then
            eng.ui.label(16, 124, "LOCK [" .. tgt.callsign .. " > " .. ZONES[S.target_zone_idx] .. "] [" .. zone_str(tgt) .. "]", 0.76, { 1.0, 0.46, 0.42, 1.0 })
        end
    else
        local pkey = "phase_" .. ((S.stage == "shuttle_walk" or S.stage == "shuttle_fly") and "shuttle"
            or ((S.stage == "dropship_walk" or S.stage == "dropship_fly") and "dropship" or S.stage))
        eng.ui.label(16, 60, "LOC: " .. eng.i18n.t(pkey) .. " | ACTIVE JOB: " .. (S.active_contract and S.active_contract.title or "Speak to Contact"), 0.82, { 0.65, 1.0, 0.78, 1.0 })
    end

    if S.prompt ~= "" then
        eng.ui.label(16, 152, ">> " .. S.prompt, 0.88, { 1.0, 0.96, 0.45, 1.0 })
    end
    if S.comms_t > 0.0 and S.comms_msg then
        eng.ui.label(16, 178, S.comms_msg, 0.80, { 0.96, 0.84, 0.98, 1.0 })
    end
end
