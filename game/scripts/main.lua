-- Just Enjoy Nuking Stuff (J.E.N.S.) — Seamless 1st-Person Action-MechWarrior Parody
-- Powered by stbange/engine (unbaked external Lua 5.1 + bit.*). MIT Code / CC BY 4.0 Art.

local S = game.state
local A = {}
game.api = A

local ZONES = { "HD", "CT", "LT", "RT", "LA", "RA", "LL", "RL" }
local THROTTLE_FRACS = { [-1] = -0.33, [0] = 0.0, [1] = 0.33, [2] = 0.66, [3] = 1.0 }
A.VERSION = "0.3.0"
A.ENGINE_VERSION = "0.2.0"
A.SAVE_VERSION = 2
A.PROTO_VERSION = 3

local DIFFICULTY_MODS = {
    action    = { enemy_dmg = 0.70, enemy_hp = 0.85, payout = 0.90 },
    mercenary = { enemy_dmg = 1.00, enemy_hp = 1.00, payout = 1.00 },
    hardcore  = { enemy_dmg = 1.35, enemy_hp = 1.25, payout = 1.25 },
}
local COMMENDATIONS = {
    { id = "first_payday",  label = "Invoice Settled",           check = function(c) return c.contracts_done >= 1 end },
    { id = "nuke_happy",    label = "Unscheduled Parking Lot",   check = function(c) return (c.nukes_launched or 0) >= 1 end },
    { id = "osha_fine",     label = "OSHA Violation of the Month", check = function(c) return (c.total_collateral or 0) >= 15000 end },
    { id = "disarming",     label = "Disarming Personality",     check = function(c) return (c.limbs_severed or 0) >= 1 end },
    { id = "system_clear",  label = "Sector Liquidated",         check = function(c) return (c.systems_cleared or 0) >= 1 end },
    { id = "upgrade_junkie", label = "Voided Warranty",          check = function(c) return (c.heatsink_lvl or 0) + (c.armor_lvl or 0) + (c.gyro_lvl or 0) + (c.nuke_rack_lvl or 0) >= 1 end },
}
local QUICK_COMMS = {
    "NUKING TARGET!", "NEED NANO-WELD!", "INCOMING!", "MY LEG!", "FOLLOW ME!", "PAYDAY!"
}

function A.format_num(n, lang)
    local neg = (n or 0) < 0
    local s = tostring(math.floor(math.abs(n or 0) + 0.5))
    local sep = (lang == "de") and "." or ","
    local out = s:reverse():gsub("(%d%d%d)", "%1" .. sep):reverse()
    if out:sub(1, 1) == sep then out = out:sub(2) end
    return (neg and "-" or "") .. out
end

function A.default_settings()
    return {
        pixel_height = 360,
        brightness = 1.0,
        master_vol = 0.85,
        music_vol = 0.55,
        sfx_vol = 0.90,
        voice_vol = 0.90,
        muted = false,
        mouse_sens = 1.0,
        touch_sens = 1.0,
        invert_y = false,
        haptics = true,
        difficulty = "mercenary",
        lang = "en",
        hud_scale = 1.0,
        head_bob = 1.0,
        reduced_motion = false,
        colorblind = "none",
        sub_size = 1.0,
        hold_fire_toggle = false,
        left_handed_deck = false,
        assist_heat = false,
        assist_dmg = false,
        guided_on = false,
    }
end

function A.save_settings(cfg)
    return eng.save.write("jens_settings", eng.mp.pack(cfg or A.default_settings()))
end

function A.load_settings()
    local def = A.default_settings()
    local ok, raw = pcall(eng.save.read, "jens_settings")
    if not ok or not raw or raw == "" then return def end
    local ok2, t = pcall(eng.mp.unpack, raw)
    if not ok2 or type(t) ~= "table" then return def end
    for k, v in pairs(def) do
        if type(t[k]) == type(v) then def[k] = t[k] end
    end
    if not DIFFICULTY_MODS[def.difficulty] then def.difficulty = "mercenary" end
    if def.lang ~= "de" then def.lang = "en" end
    def.pixel_height = (def.pixel_height == 240 or def.pixel_height == 480) and def.pixel_height or 360
    def.brightness = eng.math.clamp(def.brightness, 0.7, 1.5)
    def.mouse_sens = eng.math.clamp(def.mouse_sens, 0.4, 2.2)
    def.touch_sens = eng.math.clamp(def.touch_sens, 0.5, 2.0)
    def.hud_scale = eng.math.clamp(def.hud_scale, 0.85, 1.4)
    return def
end

function A.reset_settings()
    S.settings = A.default_settings()
    A.save_settings(S.settings)
    if A.apply_settings_live then A.apply_settings_live() end
    return S.settings
end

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
                id = "desert", label = "Desert Planet", sky = "sunset_mountains",
                heat_mod = 0.70, water = nil, fog_density = 0.015, fog_color = { 0.42, 0.24, 0.14 },
                ground = { 0.56, 0.36, 0.20, 1.0 }, tex = "stone_brick", sun = { 1.15, 0.84, 0.54 },
                temp_c = 46.0, moisture = 0.12, gravity_g = 0.95, vox_col = { 0.62, 0.46, 0.32, 1.0 },
            },
            horror_moon = {
                id = "horror_moon", label = "Horror Moon", sky = "starry_night",
                heat_mod = 1.25, water = nil, fog_density = 0.032, fog_color = { 0.06, 0.11, 0.10 },
                ground = { 0.16, 0.18, 0.22, 1.0 }, tex = "cobble", sun = { 0.36, 0.52, 0.48 },
                temp_c = -18.0, moisture = 0.40, gravity_g = 0.45, vox_col = { 0.24, 0.28, 0.32, 1.0 },
            },
            water = {
                id = "water", label = "Water Planet", sky = "overcast_forest",
                heat_mod = 1.15, water = "coastal_clear", fog_density = 0.014, fog_color = { 0.24, 0.38, 0.48 },
                ground = { 0.32, 0.38, 0.34, 1.0 }, tex = "water_caustics", sun = { 0.98, 0.98, 0.92 },
                temp_c = 19.0, moisture = 0.95, gravity_g = 1.02, vox_col = { 0.42, 0.54, 0.60, 1.0 },
            },
            megacity = {
                id = "megacity", label = "Voxel Megacity", sky = "synthwave_city",
                heat_mod = 0.95, water = nil, fog_density = 0.018, fog_color = { 0.14, 0.06, 0.22 },
                ground = { 0.16, 0.18, 0.24, 1.0 }, tex = "sci_fi_panel", sun = { 0.78, 0.58, 0.92 },
                temp_c = 24.0, moisture = 0.42, gravity_g = 1.00, vox_col = { 0.32, 0.38, 0.54, 1.0 },
            },
            volcanic = {
                id = "volcanic", label = "Volcanic Foundry", sky = "sunset_mountains",
                heat_mod = 0.58, water = nil, fog_density = 0.022, fog_color = { 0.28, 0.10, 0.07 },
                ground = { 0.20, 0.12, 0.11, 1.0 }, tex = "lava_cracks", sun = { 1.10, 0.56, 0.32 },
                temp_c = 62.0, moisture = 0.08, gravity_g = 1.15, vox_col = { 0.28, 0.20, 0.19, 1.0 },
            },
            glacial = {
                id = "glacial", label = "Glacial Tundra", sky = "overcast_forest",
                heat_mod = 1.40, water = nil, fog_density = 0.015, fog_color = { 0.34, 0.44, 0.56 },
                ground = { 0.58, 0.66, 0.74, 1.0 }, tex = "marble", sun = { 0.88, 0.96, 1.08 },
                temp_c = -32.0, moisture = 0.55, gravity_g = 0.90, vox_col = { 0.52, 0.62, 0.72, 1.0 },
            },
            swamp = {
                id = "swamp", label = "Acid Swamp", sky = "overcast_forest",
                heat_mod = 1.05, water = "murky_swamp", fog_density = 0.028, fog_color = { 0.12, 0.20, 0.12 },
                ground = { 0.18, 0.24, 0.16, 1.0 }, tex = "grass", sun = { 0.68, 0.80, 0.56 },
                temp_c = 29.0, moisture = 0.92, gravity_g = 0.98, vox_col = { 0.28, 0.34, 0.24, 1.0 },
            },
            scrapyard = {
                id = "scrapyard", label = "Scrapyard Moon", sky = "starry_night",
                heat_mod = 1.10, water = nil, fog_density = 0.020, fog_color = { 0.14, 0.11, 0.10 },
                ground = { 0.28, 0.22, 0.18, 1.0 }, tex = "rust_metal", sun = { 0.82, 0.66, 0.52 },
                temp_c = -4.0, moisture = 0.15, gravity_g = 0.55, vox_col = { 0.38, 0.28, 0.22, 1.0 },
            },
        },
        weapons = {
            primary = { damage = 15.5, heat = 9.5, cooldown = 0.36, range = 125.0 },
            mini_nuke = { damage = 125.0, heat = 28.0, cooldown = 1.60, blast_radius = 14.0, vox_radius = 3.4, collateral = 18500 },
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
        voxel_blueprints = {
            hq_stepped = { sx = 8, sz = 8, vs = 1.38, layers = {
                "########\n#......#\n#......#\n#......#\n#......#\n#......#\n#......#\n###..###",
                "########\n#......#\n#......#\n#......#\n#......#\n#......#\n#......#\n###..###",
                "########\n########\n#......#\n#......#\n#......#\n#......#\n########\n########",
                ".######.\n.#....#.\n.#....#.\n.#....#.\n.#....#.\n.#....#.\n.######.\n........",
                ".######.\n.#....#.\n.#....#.\n.#....#.\n.#....#.\n.#....#.\n.######.\n........",
                ".######.\n.######.\n.######.\n.######.\n.######.\n.######.\n.######.\n........",
                "..####..\n..#..#..\n..#..#..\n..####..\n........\n........\n........\n........",
                "...##...\n...##...\n........\n........\n........\n........\n........\n........",
            } },
            twin_silo = { sx = 8, sz = 8, vs = 1.35, layers = {
                "###..###\n#.#..#.#\n###..###\n........\n########\n#......#\n#......#\n###..###",
                "###..###\n#.#..#.#\n###..###\n........\n########\n#......#\n#......#\n###..###",
                "########\n#.#..#.#\n########\n........\n########\n########\n########\n########",
                "###..###\n#.#..#.#\n###..###\n........\n..####..\n..#..#..\n..####..\n........",
                "###..###\n#.#..#.#\n###..###\n........\n..####..\n..####..\n........\n........",
                ".#....#.\n.#....#.\n........\n........\n........\n........\n........\n........",
            } },
            arch_gate = { sx = 8, sz = 8, vs = 1.35, layers = {
                "###..###\n#.#..#.#\n###..###\n###..###\n###..###\n###..###\n#.#..#.#\n###..###",
                "###..###\n#.#..#.#\n###..###\n........\n........\n###..###\n#.#..#.#\n###..###",
                "###..###\n###..###\n###..###\n........\n........\n###..###\n###..###\n###..###",
                "########\n########\n########\n########\n########\n########\n########\n########",
                ".######.\n.#....#.\n.######.\n........\n........\n.######.\n.#....#.\n.######.",
                "..####..\n..####..\n........\n........\n........\n........\n..####..\n..####..",
            } },
            courtyard = { sx = 8, sz = 8, vs = 1.32, layers = {
                "########\n#......#\n#..##..#\n#..##..#\n#..##..#\n#......#\n#......#\n###..###",
                "########\n#......#\n#..##..#\n#..##..#\n#..##..#\n#......#\n#......#\n###..###",
                "#.#..#.#\n........\n...##...\n...##...\n...##...\n........\n........\n#.#..#.#",
                "........\n........\n..####..\n..####..\n..####..\n........\n........\n........",
                "........\n........\n...##...\n...##...\n........\n........\n........\n........",
            } },
            fort_bunker = { sx = 6, sz = 6, vs = 1.30, layers = {
                "######\n#....#\n#....#\n#....#\n#....#\n##..##",
                "######\n#....#\n#....#\n#....#\n#....#\n##..##",
                "######\n######\n######\n######\n######\n######",
                "#.##.#\n......\n#....#\n#....#\n......\n#.##.#",
            } },
            comm_spire = { sx = 6, sz = 6, vs = 1.28, layers = {
                "######\n#....#\n#....#\n#....#\n#....#\n##..##",
                "######\n######\n#....#\n#....#\n######\n######",
                ".####.\n.#..#.\n.#..#.\n.#..#.\n.####.\n......",
                ".####.\n.####.\n.####.\n.####.\n......\n......",
                "..##..\n..##..\n..##..\n......\n......\n......",
                "..##..\n..##..\n......\n......\n......\n......",
                "..#...\n......\n......\n......\n......\n......",
            } },
        },
        arena_maps = {
            {
                id = "cauldron", name = "Solaris Foundry Cauldron", biome_id = "volcanic",
                radius = 76.0, heat_mod = 0.90, gravity_g = 1.05, wind_x = 0.0, landmark = "smelter",
                cover = {
                    { x = -28.0, z = -26.0, kind = "voxel", bp = "fort_bunker" },
                    { x =  20.0, z = -26.0, kind = "voxel", bp = "fort_bunker" },
                    { x = -28.0, z =  18.0, kind = "voxel", bp = "fort_bunker" },
                    { x =  20.0, z =  18.0, kind = "voxel", bp = "fort_bunker" },
                    { x =   0.0, z =   0.0, kind = "mesa",  w = 13.0, h = 9.5, yaw = 18.0 },
                },
                silos = {
                    { x = -34.0, z =  0.0, kind = "cryo" }, { x =  34.0, z =  0.0, kind = "cryo" },
                    { x =   0.0, z = -30.0, kind = "fuel" }, { x =   0.0, z =  30.0, kind = "fuel" },
                },
            },
            {
                id = "cryo_bowl", name = "Glacial Reactor Colosseum", biome_id = "glacial",
                radius = 80.0, heat_mod = 1.08, gravity_g = 0.90, wind_x = 0.0, landmark = "obelisk",
                cover = {
                    { x = -32.0, z = -6.0, kind = "voxel", bp = "arch_gate" },
                    { x =  22.0, z = -6.0, kind = "voxel", bp = "arch_gate" },
                    { x =   0.0, z = -28.0, kind = "mesa", w = 13.0, h = 8.0, yaw = 0.0 },
                    { x =   0.0, z =  26.0, kind = "mesa", w = 13.0, h = 8.0, yaw = 0.0 },
                },
                silos = {
                    { x = -22.0, z = -34.0, kind = "fuel" }, { x =  22.0, z = -34.0, kind = "cryo" },
                    { x =   0.0, z =   0.0, kind = "cryo" }, { x = -36.0, z =  22.0, kind = "fuel" },
                },
            },
            {
                id = "neon_grid", name = "Megacity Kill-Box", biome_id = "megacity",
                radius = 80.0, heat_mod = 0.96, gravity_g = 1.00, wind_x = 0.0, landmark = "gantry",
                cover = {
                    { x = -28.0, z = -26.0, kind = "voxel", bp = "hq_stepped" },
                    { x =  18.0, z = -26.0, kind = "voxel", bp = "twin_silo" },
                    { x = -28.0, z =  16.0, kind = "voxel", bp = "courtyard" },
                    { x =  18.0, z =  16.0, kind = "voxel", bp = "comm_spire" },
                },
                silos = {
                    { x =   0.0, z = -18.0, kind = "fuel" }, { x =   0.0, z =  18.0, kind = "cryo" },
                    { x = -36.0, z =   0.0, kind = "cryo" }, { x =  36.0, z =   0.0, kind = "fuel" },
                },
            },
            {
                id = "lowg_crater", name = "Scrapyard Moon Pit", biome_id = "scrapyard",
                radius = 82.0, heat_mod = 1.04, gravity_g = 0.52, wind_x = 2.8, landmark = "gantry",
                cover = {
                    { x = -30.0, z = -22.0, kind = "mesa",  w = 16.0, h = 9.0, yaw = 32.0 },
                    { x =  30.0, z = -22.0, kind = "mesa",  w = 16.0, h = 9.0, yaw = -28.0 },
                    { x = -24.0, z =  20.0, kind = "voxel", bp = "fort_bunker" },
                    { x =  18.0, z =  20.0, kind = "voxel", bp = "fort_bunker" },
                },
                silos = {
                    { x =   0.0, z = -26.0, kind = "fuel" }, { x = -34.0, z =   2.0, kind = "cryo" },
                    { x =  34.0, z =   2.0, kind = "fuel" }, { x =   0.0, z =  28.0, kind = "cryo" },
                },
            },
        },
        arena_size_scale = {
            [1] = { hp = 0.91, dmg = 0.90, pylons = 2, pylon_hp = 68.0, heal_mul = 1.28, nuke_cap = 3 },
            [3] = { hp = 1.07, dmg = 1.03, pylons = 2, pylon_hp = 78.0, heal_mul = 1.08, nuke_cap = 1 },
            [5] = { hp = 1.36, dmg = 1.27, pylons = 3, pylon_hp = 98.0, heal_mul = 0.96, nuke_cap = 1 },
        },
        arena_waves = {
            {
                label = "Wave 1: Recon Picket",
                solo  = { "SAUCER", "LOCUST" },
                lance = { "SAUCER", "SAUCER", "LOCUST", "LOCUST" },
                squad = { "SAUCER", "SAUCER", "LOCUST", "LOCUST", "SHADOW" },
                reinforce_lance = { "SAUCER" },
                reinforce_squad = { "LOCUST", "SAUCER" },
                hp_scale = 0.86, dmg_scale = 0.86, pylons = 0,
                resupply = { heal = 26.0, coolant = 1, nukes = 0, silos = false },
            },
            {
                label = "Wave 2: Flank & ECM Ambush",
                solo  = { "LOCUST", "SHADOW" },
                lance = { "LOCUST", "LOCUST", "SHADOW", "DREAD" },
                squad = { "LOCUST", "LOCUST", "SHADOW", "SHADOW", "DREAD" },
                reinforce_lance = { "SAUCER", "LOCUST" },
                reinforce_squad = { "SAUCER", "LOCUST", "DREAD" },
                hp_scale = 0.93, dmg_scale = 0.94, pylons = 0,
                resupply = { heal = 30.0, coolant = 1, nukes = 1, silos = false },
            },
            {
                label = "Wave 3: Combined-Arms Hammer",
                solo  = { "LOCUST", "DREAD" },
                lance = { "SAUCER", "SHADOW", "DREAD", "DREAD" },
                squad = { "LOCUST", "SHADOW", "DREAD", "DREAD", "DREAD" },
                reinforce_lance = { "LOCUST", "SHADOW" },
                reinforce_squad = { "LOCUST", "SHADOW", "DREAD" },
                hp_scale = 1.00, dmg_scale = 1.00, pylons = 0,
                resupply = { heal = 36.0, coolant = 1, nukes = 1, silos = true },
            },
            {
                label = "Wave 4: Heavy Corporate Siege",
                solo  = { "LOCUST", "SHADOW", "DREAD" },
                lance = { "LOCUST", "SHADOW", "SHADOW", "DREAD", "DREAD" },
                squad = { "LOCUST", "SHADOW", "DREAD", "DREAD", "DREAD" },
                reinforce_lance = { "LOCUST", "DREAD" },
                reinforce_squad = { "LOCUST", "SHADOW", "DREAD", "DREAD" },
                hp_scale = 1.04, dmg_scale = 1.04, pylons = 0,
                resupply = { heal = 44.0, coolant = 2, nukes = 1, silos = true },
            },
            {
                label = "Wave 5: Overlord Executive Finale",
                solo  = { "LOCUST", "OVERLORD" },
                lance = { "LOCUST", "SHADOW", "DREAD", "OVERLORD" },
                squad = { "LOCUST", "SHADOW", "DREAD", "DREAD", "OVERLORD" },
                reinforce_lance = { "LOCUST", "SHADOW" },
                reinforce_squad = { "LOCUST", "SHADOW", "DREAD" },
                hp_scale = 1.00, dmg_scale = 1.04, pylons = 2,
                resupply = { heal = 0.0, coolant = 0, nukes = 0, silos = false },
            },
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
local CONTRACT_KINDS = { "fight", "patrol", "rescue", "assassinate", "convoy", "defense" }
local CORP_TAGS = { "MegaHOA Corp", "JensTek Legal", "SpaceTax Inc.", "Orbital Bureaucracy", "Periphery Coffee Co." }

function A.generate_solar_system(seed, data, sys_tier)
    local tier = math.max(1, math.floor(sys_tier or 1))
    local sys_raw = eng.gen.star_system({ seed = seed })
    local count = math.max(5, math.min(10, #sys_raw.planets))
    if #sys_raw.planets < 5 then count = 5 + (seed % 4) end
    local planets = {}
    local must_have = { "desert", "horror_moon", "water", "megacity" }
    local dmod = DIFFICULTY_MODS[S.settings and S.settings.difficulty or "mercenary"] or DIFFICULTY_MODS.mercenary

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
        local ckind = (i == 1) and "fight" or CONTRACT_KINDS[((i - 2 + seed) % #CONTRACT_KINDS) + 1]
        local client = CORP_TAGS[((i + seed) % #CORP_TAGS) + 1]
        local bonus = ((ckind == "assassinate") and 8000) or (((ckind == "convoy" or ckind == "defense") and 5500) or 0)
        local payout = math.floor((30000 + (i * 5000) + bonus) * (1.0 + 0.20 * (tier - 1)) * dmod.payout)
        local title_map = {
            fight       = "Aggressive Restructuring on " .. pname,
            patrol      = "Armed Neighborhood Watch on " .. pname,
            rescue      = "VIP Espresso Extraction on " .. pname,
            assassinate = "Boardroom Decapitation on " .. pname,
            convoy      = "Armored Bullion Convoy Ambush on " .. pname,
            defense     = "Seismic Thumper Defense on " .. pname,
        }
        planets[i] = {
            idx = i,
            seed = pseed,
            name = pname,
            biome_id = bkey,
            biome = b,
            orbit_au = src and src.orbit_au or (0.6 + i * 0.55),
            gravity_g = b.gravity_g,
            threat_tier = tier + math.floor((i - 1) / 3),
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
        tier = tier,
        name = sys_raw.name or eng.gen.name(seed, "place"),
        stars = sys_raw.stars,
        planets = planets,
    }
end

-- ---------------------------------------------------------------------------
-- 3. Persistent Mercenary Career (Multi-Slot Saves, Versioning, Refits, Stats)
-- ---------------------------------------------------------------------------
function A.new_career(seed, slot)
    return {
        save_version = A.SAVE_VERSION,
        slot = math.max(1, math.min(3, slot or 1)),
        system_seed = seed or 4242,
        cbills = 45000,
        contracts_done = 0,
        systems_cleared = 0,
        heatsink_lvl = 0,
        armor_lvl = 0,
        gyro_lvl = 0,
        nuke_rack_lvl = 0,
        nuke_reserve = 6,
        total_collateral = 0,
        kills = 0,
        limbs_severed = 0,
        nukes_launched = 0,
        commendations = "",
        guided_done = false,
        active_crew = 1,
    }
end

local function slot_key(slot)
    return "jens_slot_" .. tostring(math.max(1, math.min(3, slot or 1)))
end

function A.save_career(career, slot)
    local sl = math.max(1, math.min(3, slot or (career and career.slot) or 1))
    career.slot = sl
    career.save_version = A.SAVE_VERSION
    local packed = eng.mp.pack(career)
    local ok = eng.save.write(slot_key(sl), packed)
    if sl == 1 then eng.save.write("jens_career", packed) end
    S.saving_t = 2.0
    return ok
end

function A.load_career(seed, slot)
    local sl = math.max(1, math.min(3, slot or 1))
    local okr, raw = pcall(eng.save.read, slot_key(sl))
    if (not okr or not raw or raw == "") and sl == 1 then
        okr, raw = pcall(eng.save.read, "jens_career")
    end
    if not okr or not raw or raw == "" then return A.new_career(seed, sl), false end
    local oku, t = pcall(eng.mp.unpack, raw)
    if not oku or type(t) ~= "table" or type(t.cbills) ~= "number" or (t.save_version and t.save_version > A.SAVE_VERSION) then
        return A.new_career(seed, sl), true -- corrupt/incompatible recovered cleanly
    end
    local c = A.new_career(seed, sl)
    for k, v in pairs(c) do
        if type(t[k]) == type(v) then c[k] = t[k] end
    end
    c.save_version = A.SAVE_VERSION
    c.slot = sl
    c.active_crew = math.max(1, math.min(5, math.floor(c.active_crew or 1)))
    return c, false
end

function A.list_save_slots()
    local out = {}
    for sl = 1, 3 do
        local raw = eng.save.read(slot_key(sl))
        if (not raw or raw == "") and sl == 1 then raw = eng.save.read("jens_career") end
        local t = (raw and raw ~= "") and eng.mp.unpack(raw) or nil
        if t and type(t.cbills) == "number" then
            out[sl] = {
                slot = sl, exists = true, cbills = t.cbills,
                contracts_done = t.contracts_done or 0,
                active_crew = math.max(1, math.min(5, t.active_crew or 1)),
                system_seed = t.system_seed or 4242,
            }
        else
            out[sl] = { slot = sl, exists = false, cbills = 0, contracts_done = 0, active_crew = 1, system_seed = 4242 }
        end
    end
    return out
end

function A.export_career(career)
    return eng.mp.pack(career or A.new_career(4242, 1))
end

function A.import_career(raw, slot)
    if type(raw) ~= "string" or raw == "" then return nil, false end
    local ok, t = pcall(eng.mp.unpack, raw)
    if not ok or type(t) ~= "table" or type(t.cbills) ~= "number" or (t.save_version and t.save_version > A.SAVE_VERSION) then
        return nil, false
    end
    local c = A.new_career(t.system_seed or 4242, slot or 1)
    for k, v in pairs(c) do
        if type(t[k]) == type(v) then c[k] = t[k] end
    end
    c.save_version = A.SAVE_VERSION
    c.slot = math.max(1, math.min(3, slot or 1))
    A.save_career(c, c.slot)
    return c, true
end

function A.check_commendations(career)
    local unlocked = {}
    local cur = "," .. tostring(career.commendations or "") .. ","
    for i = 1, #COMMENDATIONS do
        local cm = COMMENDATIONS[i]
        if not cur:find("," .. cm.id .. ",", 1, true) and cm.check(career) then
            career.commendations = (career.commendations == "" and cm.id) or (career.commendations .. "," .. cm.id)
            cur = cur .. cm.id .. ","
            unlocked[#unlocked + 1] = cm.label
        end
    end
    return unlocked
end

function A.settle_payout(career, gross, collateral)
    local fine = math.min(math.floor(gross * 0.40), math.floor(collateral or 0))
    local net = math.max(10000, gross - fine)
    career.cbills = career.cbills + net
    career.contracts_done = career.contracts_done + 1
    career.total_collateral = career.total_collateral + (collateral or 0)
    A.check_commendations(career)
    return net, fine
end

function A.service_repair_and_restock(career, squad, data, upgrade_kind)
    local kind = upgrade_kind or "full"
    if kind == "armor" then
        if career.cbills < 10000 or (career.armor_lvl or 0) >= 3 then
            return false, "Armor Plating requires 10,000 C-B (max Lv3)!"
        end
        career.cbills = career.cbills - 10000
        career.armor_lvl = (career.armor_lvl or 0) + 1
        A.check_commendations(career)
        return true, "BLOODMAKER: Bubble-Steel Armor Plating upgraded to Lv" .. career.armor_lvl .. "!"
    elseif kind == "gyro" then
        if career.cbills < 10000 or (career.gyro_lvl or 0) >= 3 then
            return false, "Gyro Stabilizers require 10,000 C-B (max Lv3)!"
        end
        career.cbills = career.cbills - 10000
        career.gyro_lvl = (career.gyro_lvl or 0) + 1
        A.check_commendations(career)
        return true, "BLOODMAKER: Gyro Stabilizers tuned to Lv" .. career.gyro_lvl .. "!"
    elseif kind == "nuke_rack" then
        if career.cbills < 12000 or (career.nuke_rack_lvl or 0) >= 2 then
            return false, "Dorsal Nuke Rack requires 12,000 C-B (max Lv2)!"
        end
        career.cbills = career.cbills - 12000
        career.nuke_rack_lvl = (career.nuke_rack_lvl or 0) + 1
        A.check_commendations(career)
        return true, "C6P: Dorsal Mini-Nuke Rack expanded to Lv" .. career.nuke_rack_lvl .. " (+1 warhead/drop)!"
    end

    local cost = 8000
    if career.cbills < cost then return false, "Need 8,000 C-Bills for full CoreUnit refit!" end
    career.cbills = career.cbills - cost
    career.nuke_reserve = career.nuke_reserve + 3
    if career.cbills >= 12000 and career.heatsink_lvl < 4 then
        career.cbills = career.cbills - 12000
        career.heatsink_lvl = career.heatsink_lvl + 1
    end
    local am_bonus = 1.0 + 0.12 * (career.armor_lvl or 0)
    for i = 1, #(squad or {}) do
        local m = squad[i]
        local mult = data.crew[m.crew_idx].armor_mult * am_bonus
        for z = 1, #ZONES do
            local zn = ZONES[z]
            local zb = data.zone_base[zn]
            m.zones[zn].a = math.floor(zb.a * mult)
            m.zones[zn].max_a = math.floor(zb.a * mult)
            m.zones[zn].i = math.floor(zb.i * mult)
            m.zones[zn].max_i = math.floor(zb.i * mult)
            m.zones[zn].lost = false
        end
        m.alive = true
        m.heat = 0.0
        m.shutdown_t = 0.0
        m.jet_fuel = 100.0
        m.coolant = 1 + ((career.heatsink_lvl >= 2) and 1 or 0)
        m.nukes = data.crew[m.crew_idx].start_nukes + (career.nuke_rack_lvl or 0)
    end
    A.check_commendations(career)
    return true, eng.i18n.t("quips_repair")
end

-- ---------------------------------------------------------------------------
-- 4. Classic MechWarrior Model: 8-Zone Health, Heat, Torso-Twist, Nukes
-- ---------------------------------------------------------------------------
function A.create_mech_state(crew_idx, is_enemy, x, z, yaw_deg, data, heatsink_lvl, upgrades, sys_tier, archetype)
    local up = upgrades or {}
    local tier = math.max(1, math.floor(sys_tier or 1))
    local dmod = DIFFICULTY_MODS[S.settings and S.settings.difficulty or "mercenary"] or DIFFICULTY_MODS.mercenary
    local enemy_scale = (1.0 + 0.18 * (tier - 1)) * dmod.enemy_hp
    local arch = nil
    local base_spec
    if is_enemy then
        arch = archetype or ((crew_idx % 2 == 1) and "SAUCER" or "DREAD")
        if arch == "OVERLORD" then
            base_spec = {
                id = 0, name = "Corporate Overlord", callsign = "OVERLORD",
                chassis = "EXEC-100 Overlord", perk = "boss", speed = 8.4, turn = 44.0,
                heatsinks = 20.0, start_nukes = 0, armor_mult = 3.10 * enemy_scale,
                color = { 0.22, 0.20, 0.24, 1.0 }, accent = { 1.00, 0.78, 0.20, 1.0 },
                plate = "assets/textures/sign_jens.png",
            }
        elseif arch == "LOCUST" then
            base_spec = {
                id = 0, name = "Corporate Locust Berserker", callsign = "LOCUST-" .. tostring(crew_idx),
                chassis = "LCT-35 Scythe", perk = "rusher", speed = 16.2, turn = 86.0,
                heatsinks = 14.0, start_nukes = 0, armor_mult = 1.05 * enemy_scale,
                color = { 0.48, 0.22, 0.24, 1.0 }, accent = { 1.00, 0.20, 0.22, 1.0 },
                plate = "assets/textures/sign_jens.png",
            }
        elseif arch == "SHADOW" then
            base_spec = {
                id = 0, name = "Corporate Shadow ECM Sniper", callsign = "SHADOW-" .. tostring(crew_idx),
                chassis = "SHD-65 Radome", perk = "ecm_sniper", speed = 10.6, turn = 58.0,
                heatsinks = 15.5, start_nukes = 0, armor_mult = 1.35 * enemy_scale,
                color = { 0.30, 0.28, 0.42, 1.0 }, accent = { 0.78, 0.28, 1.00, 1.0 },
                plate = "assets/textures/sign_jens.png",
            }
        elseif arch == "DREAD" then
            base_spec = {
                id = 0, name = "Corporate Siege Enforcer", callsign = "CORP-" .. tostring(crew_idx),
                chassis = "ENF-85 Siege Taxman", perk = "siege", speed = 9.2, turn = 48.0,
                heatsinks = 16.0, start_nukes = 0, armor_mult = 2.05 * enemy_scale,
                color = { 0.42, 0.40, 0.44, 1.0 }, accent = { 0.95, 0.25, 0.22, 1.0 },
                plate = "assets/textures/sign_jens.png",
            }
        else
            base_spec = {
                id = 0, name = "Corporate Recon Striker", callsign = "CORP-" .. tostring(crew_idx),
                chassis = "ENF-55 Wasp Striker", perk = "striker", speed = 13.0, turn = 68.0,
                heatsinks = 15.0, start_nukes = 0, armor_mult = 1.50 * enemy_scale,
                color = { 0.46, 0.44, 0.50, 1.0 }, accent = { 0.95, 0.25, 0.22, 1.0 },
                plate = "assets/textures/sign_jens.png",
            }
        end
    else
        base_spec = data.crew[crew_idx]
    end
    local gyro_mul = is_enemy and 1.0 or (1.0 + 0.12 * (up.gyro_lvl or 0))
    local armor_mul = base_spec.armor_mult * (is_enemy and 1.0 or (1.0 + 0.12 * (up.armor_lvl or 0)))
    local spec = {
        id = base_spec.id, name = base_spec.name, callsign = base_spec.callsign,
        chassis = base_spec.chassis, perk = base_spec.perk,
        speed = base_spec.speed * gyro_mul, turn = base_spec.turn * gyro_mul,
        heatsinks = base_spec.heatsinks, start_nukes = base_spec.start_nukes,
        armor_mult = armor_mul, color = base_spec.color, accent = base_spec.accent, plate = base_spec.plate,
    }
    local zones = {}
    for z_i = 1, #ZONES do
        local zn = ZONES[z_i]
        local zb = data.zone_base[zn]
        zones[zn] = {
            a = math.floor(zb.a * armor_mul),
            max_a = math.floor(zb.a * armor_mul),
            i = math.floor(zb.i * armor_mul),
            max_i = math.floor(zb.i * armor_mul),
            lost = false,
        }
    end
    local hs_lvl = heatsink_lvl or (up.heatsink_lvl or 0)
    return {
        crew_idx = crew_idx,
        is_enemy = is_enemy,
        archetype = arch,
        is_boss = (arch == "OVERLORD"),
        has_ecm = (arch == "SHADOW"),
        enraged = false,
        spec = spec,
        callsign = spec.callsign,
        x = x, y = 0.0, z = z, vy = 0.0,
        leg_yaw = yaw_deg or 0.0,
        torso_yaw = 0.0,
        arm_pitch = 0.0,
        throttle_step = 0,
        speed = 0.0,
        step_phase = 0.0,
        last_step_half = 0,
        heat = 0.0,
        max_heat = 100.0,
        heatsinks = spec.heatsinks + (is_enemy and 0.0 or hs_lvl * 2.5),
        override = false,
        shutdown_t = 0.0,
        startup_stage = is_enemy and 3 or 0,
        fire_cd = 0.0,
        nuke_cd = 0.0,
        melee_cd = 0.0,
        melee_anim_t = 0.0,
        mortar_cd = 2.0 + (crew_idx % 3) * 1.4,
        orbit_dir = ((crew_idx % 2 == 0) and 1.0 or -1.0),
        maneuver_t = (crew_idx % 4) * 1.1,
        alerted = false,
        spin_ang = 0.0,
        spool = 0.0,
        jet_fuel = 100.0,
        dash_vx = 0.0,
        dash_vz = 0.0,
        dash_t = 0.0,
        stagger_t = 0.0,
        cryo_t = 0.0,
        vuln_t = 0.0,
        emp_t = 0.0,
        coolant = is_enemy and 0 or (1 + ((hs_lvl >= 2) and 1 or 0)),
        fire_mode = "alpha", -- alpha | chain
        chain_arm = 0,
        nukes = spec.start_nukes + (is_enemy and 0 or (up.nuke_rack_lvl or 0)),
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
    local base = (l or r) and 0.5 or 1.0
    if (m.cryo_t or 0.0) > 0.0 then base = base * 0.50 end
    return base
end

function A.mech_weapons_online(m)
    local left_ok = not m.zones.LA.lost
    local right_ok = not m.zones.RA.lost
    return (left_ok and 1 or 0) + (right_ok and 1 or 0)
end

function A.use_coolant_flush(m)
    if not m or not m.alive or (m.coolant or 0) <= 0 or m.heat <= 5.0 then return false end
    m.coolant = m.coolant - 1
    m.heat = math.max(0.0, m.heat - 55.0)
    m.shutdown_t = 0.0
    return true
end

function A.toggle_nuke_warhead()
    S.nuke_type = (S.nuke_type == "emp") and "fission" or "emp"
    return S.nuke_type
end

function A.step_mech_sim(m, dt, cmd, biome_heat_mod, water_submerged)
    if not m.alive then return false end
    m.fire_cd = math.max(0.0, m.fire_cd - dt)
    m.nuke_cd = math.max(0.0, m.nuke_cd - dt)
    m.melee_cd = math.max(0.0, (m.melee_cd or 0.0) - dt)
    m.melee_anim_t = math.max(0.0, (m.melee_anim_t or 0.0) - dt)
    m.mortar_cd = math.max(0.0, (m.mortar_cd or 0.0) - dt)
    m.stagger_t = math.max(0.0, (m.stagger_t or 0.0) - dt)
    m.cryo_t = math.max(0.0, (m.cryo_t or 0.0) - dt)
    m.vuln_t = math.max(0.0, (m.vuln_t or 0.0) - dt)
    m.emp_t = math.max(0.0, (m.emp_t or 0.0) - dt)
    m.dash_t = math.max(0.0, (m.dash_t or 0.0) - dt)
    if m.fire_cd <= 0.0 then m.spool = math.max(0.0, (m.spool or 0.0) - 0.45 * dt) end
    if m.fire_cd > 0.0 then m.spin_ang = ((m.spin_ang or 0.0) + 720.0 * dt) % 360.0 end
    m.in_water = water_submerged == true

    -- Molten nuke craters & burning promethium/fuel patches superheat Mechs standing inside them!
    local in_slag = false
    if (m.y or 0.0) < 2.2 then
        for i = 1, #(S.molten_zones or {}) do
            local mz = S.molten_zones[i]
            if eng.math.dist3(m.x, 0, m.z, mz.x, 0, mz.z) <= mz.rad then
                m.heat = m.heat + (mz.heat_rate or 26.0) * dt
                in_slag = true
            end
        end
    end

    -- Heat dissipation (3x cooling in Gerstner water, +20% in Glacial/Swamp rain!)
    local ar_on = S.arena and S.arena.active
    local pl = S.solar and S.solar.planets and S.solar.planets[S.selected_planet or 1]
    local bid = ar_on and S.arena.biome_id or (pl and pl.biome_id)
    local rain_bonus = (bid == "glacial" or bid == "swamp") and 1.20 or 1.0
    local cool_rate = m.heatsinks * (biome_heat_mod or 1.0) * rain_bonus * (m.in_water and 3.0 or 1.0)
    if not in_slag then
        m.heat = math.max(0.0, m.heat - cool_rate * dt)
    end

    -- Thermal shutdown & Override check (applies to BOTH Player AND overheated Corporate Enemies!)
    if m.heat >= m.max_heat then
        if m.override and not m.is_enemy then
            local scorch = (m.heat - m.max_heat + 4.0) * 0.45 * dt
            m.zones.CT.i = math.max(1.0, m.zones.CT.i - scorch)
        elseif m.shutdown_t <= 0.0 then
            m.shutdown_t = 3.2
            m.throttle_step = 0
            if m.is_enemy then m.heat = 72.0 end
        end
    end

    local g_mult = ar_on and (S.arena.gravity_g or 1.0) or ((pl and pl.gravity_g) or 1.0)
    if m.shutdown_t > 0.0 then
        m.shutdown_t = math.max(0.0, m.shutdown_t - dt)
        m.speed = m.speed * math.max(0.0, 1.0 - 4.0 * dt)
        if (m.y or 0.0) > 0.0 then
            m.vy = (m.vy or 0.0) - 9.81 * g_mult * dt
            m.y = math.max(0.0, m.y + m.vy * dt)
            if m.y <= 0.0 then m.vy = 0.0 end
        end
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
    local turn_mult = ((m.stagger_t or 0.0) > 0.0 and 0.40 or 1.0) * (((m.cryo_t or 0.0) > 0.0) and 0.65 or 1.0)
    m.leg_yaw = m.leg_yaw - turn_in * m.spec.turn * turn_mult * dt
    if m.leg_yaw > 180.0 then m.leg_yaw = m.leg_yaw - 360.0 end
    if m.leg_yaw < -180.0 then m.leg_yaw = m.leg_yaw + 360.0 end

    if cmd.center_torso then
        m.torso_yaw = m.torso_yaw * math.max(0.0, 1.0 - 10.0 * dt)
        if math.abs(m.torso_yaw) < 1.5 then m.torso_yaw = 0.0 end
    else
        m.torso_yaw = eng.math.clamp(m.torso_yaw + (cmd.torso_dyaw or 0.0), -95.0, 95.0)
    end
    m.arm_pitch = eng.math.clamp(m.arm_pitch + (cmd.arm_dpitch or 0.0), -40.0, 45.0)

    -- Jump-Jets (vertical burn) & Lateral Vector Thruster Dash!
    local rad = m.leg_yaw * (math.pi / 180.0)
    if cmd.dash_dir and cmd.dash_dir ~= 0 and (m.dash_t or 0.0) <= 0.0 and (m.jet_fuel or 0.0) >= 32.0 then
        m.jet_fuel = m.jet_fuel - 32.0
        m.dash_t = 0.34
        m.dash_vx = math.cos(rad) * cmd.dash_dir * 21.0
        m.dash_vz = -math.sin(rad) * cmd.dash_dir * 21.0
        m.vy = math.max(m.vy or 0.0, 3.4)
        m.heat = m.heat + 3.0
    end
    if cmd.jet and (m.jet_fuel or 0.0) > 4.0 then
        local is_agile = (m.callsign == "DRDOOM" or m.callsign == "FOENX")
        m.jet_fuel = math.max(0.0, (m.jet_fuel or 0.0) - 42.0 * dt)
        m.heat = m.heat + 6.5 * dt
        local thrust = is_agile and 26.0 or 18.5
        local cap_vy = is_agile and 11.5 or 7.0
        m.vy = math.min(cap_vy, (m.vy or 0.0) + thrust * dt)
    elseif (m.y or 0.0) <= 0.02 and (m.dash_t or 0.0) <= 0.0 then
        m.jet_fuel = math.min(100.0, (m.jet_fuel or 100.0) + 24.0 * dt)
    end
    m.y = (m.y or 0.0) + (m.vy or 0.0) * dt
    if m.y > 0.0 then
        m.vy = (m.vy or 0.0) - 9.81 * g_mult * dt
        if m.y < 0.0 then m.y = 0.0; m.vy = 0.0 end
    else
        m.y = 0.0; m.vy = 0.0
    end

    local slag_mul = in_slag and 0.70 or 1.0
    local stag_mul = ((m.stagger_t or 0.0) > 0.0) and 0.35 or 1.0
    local max_spd = m.spec.speed * A.mech_speed_mult(m) * stag_mul * slag_mul
    local tgt_spd = (THROTTLE_FRACS[m.throttle_step] or 0.0) * max_spd
    local diff = tgt_spd - m.speed
    local max_dv = 16.0 * dt
    if math.abs(diff) > max_dv then diff = (diff > 0) and max_dv or -max_dv end
    m.speed = m.speed + diff

    local dx = -math.sin(rad) * m.speed * dt + (((m.dash_t or 0.0) > 0.0) and (m.dash_vx * dt) or 0.0)
    local dz = -math.cos(rad) * m.speed * dt + (((m.dash_t or 0.0) > 0.0) and (m.dash_vz * dt) or 0.0)
    if cmd.pocket then
        local slide_y = math.max(1.6, (m.y or 0.0) + 1.6)
        local nx, nz = eng.physics.slide_move(cmd.pocket, m.x, slide_y, m.z, dx, dz, 2.2)
        m.x, m.z = nx, nz
    else
        m.x = m.x + dx
        m.z = m.z + dz
    end
    if ar_on then
        local mr = (S.arena.radius or 78.0) - 3.5
        local r2 = m.x * m.x + m.z * m.z
        if r2 > mr * mr then
            local inv_r = mr / math.sqrt(r2)
            m.x, m.z = m.x * inv_r, m.z * inv_r
        end
    end

    local move_frac = math.min(1.0, (math.abs(m.speed) + math.abs(turn_in) * 2.0) / math.max(1.0, m.spec.speed))
    if (m.y or 0.0) <= 0.25 then
        m.step_phase = m.step_phase + dt * 3.8 * move_frac
    end
    return true
end

function A.apply_zone_damage(m, zone_name, dmg)
    if not m.alive then return false, false, nil end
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
    local cascade_arm = nil
    if rem > 0 then
        z.i = math.max(0.0, z.i - rem)
        if z.i <= 0.0 and not z.lost then
            z.lost = true
            limb_lost = true
            -- Side-torso cascade severing outer weapon arm + legging stagger!
            if zn == "LT" and not m.zones.LA.lost then
                m.zones.LA.a, m.zones.LA.i, m.zones.LA.lost = 0, 0, true
                m.heat = math.min(m.max_heat, m.heat + 12.0)
                cascade_arm = "LA"
            elseif zn == "RT" and not m.zones.RA.lost then
                m.zones.RA.a, m.zones.RA.i, m.zones.RA.lost = 0, 0, true
                m.heat = math.min(m.max_heat, m.heat + 12.0)
                cascade_arm = "RA"
            elseif zn == "LL" or zn == "RL" then
                m.stagger_t = 1.25
            end
        end
    end
    local killed = false
    if m.zones.CT.lost or m.zones.HD.lost or (m.zones.LL.lost and m.zones.RL.lost) then
        m.alive = false
        killed = true
    end
    return limb_lost, killed, cascade_arm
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

local function spawn_mesh(pocket, parent, name, pos, sz, rot, mesh, opts, solid)
    local e = eng.scene.spawn(name)
    eng.scene.set_pocket(e, pocket)
    if parent then eng.scene.set_parent(e, parent) end
    eng.scene.set_pos(e, pos[1], pos[2], pos[3])
    if rot then eng.scene.set_rot_deg(e, rot[1], rot[2], rot[3]) end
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

local function spawn_collider(pocket, name, pos, sz)
    local e = eng.scene.spawn(name)
    eng.scene.set_pocket(e, pocket)
    eng.scene.set_pos(e, pos[1], pos[2], pos[3])
    eng.physics.add_body(e, {
        shape = "aabb", motion = "static", pocket = pocket,
        half_extents = { sz[1] * 0.5, sz[2] * 0.5, sz[3] * 0.5 },
    })
    return e
end

local CHASSIS_RIG = {
    XRAY       = { leg = "knight", arm_l = "claymore",     arm_r = "rotary",      ax = 3.10, ay = 0.35, az = -0.35, cy = 2.55, cz = -1.96, has_melee = true,  melee_side = "L", gc = { 1.00, 0.72, 0.18, 1.0 }, ge = { 2.2, 1.35, 0.25 } },
    C6P        = { leg = "siege",  arm_l = "rotary",       arm_r = "rotary",      ax = 3.30, ay = 0.25, az = -0.35, cy = 2.38, cz = -2.56, has_melee = false, melee_side = nil, gc = { 1.00, 0.55, 0.12, 1.0 }, ge = { 2.2, 0.95, 0.15 } },
    DRDOOM     = { leg = "digit",  arm_l = "rail_blade",   arm_r = "rail_blade",  ax = 2.75, ay = 0.30, az = -0.45, cy = 2.25, cz = -3.15, has_melee = true,  melee_side = "R", gc = { 0.22, 0.96, 1.00, 1.0 }, ge = { 0.35, 1.9, 2.20 } },
    BLOODMAKER = { leg = "siege",  arm_l = "slag_flamer",  arm_r = "chainsword",  ax = 3.35, ay = 0.20, az = -0.35, cy = 2.35, cz = -2.22, has_melee = true,  melee_side = "R", gc = { 1.00, 0.36, 0.10, 1.0 }, ge = { 2.4, 0.72, 0.15 } },
    FOENX      = { leg = "knight", arm_l = "medic_shield", arm_r = "halberd",     ax = 2.95, ay = 0.35, az = -0.35, cy = 2.50, cz = -1.70, has_melee = true,  melee_side = "R", gc = { 0.18, 1.00, 0.62, 1.0 }, ge = { 0.25, 2.1, 1.15 } },
    SAUCER     = { leg = "digit",  arm_l = "rail_blade",   arm_r = "rail_blade",  ax = 2.65, ay = 0.40, az = -0.35, cy = 1.60, cz = -2.25, has_melee = false, melee_side = nil, gc = { 1.00, 0.18, 0.16, 1.0 }, ge = { 2.0, 0.25, 0.18 } },
    LOCUST     = { leg = "digit",  arm_l = "rail_blade",   arm_r = "rail_blade",  ax = 2.45, ay = 0.35, az = -0.40, cy = 1.45, cz = -2.10, has_melee = true,  melee_side = "R", root_scale = 0.84, gc = { 1.00, 0.14, 0.24, 1.0 }, ge = { 2.6, 0.20, 0.32 } },
    SHADOW     = { leg = "digit",  arm_l = "rail_blade",   arm_r = "rotary",      ax = 2.65, ay = 0.38, az = -0.35, cy = 1.75, cz = -2.15, has_melee = false, melee_side = nil, root_scale = 0.96, gc = { 0.78, 0.24, 1.00, 1.0 }, ge = { 2.1, 0.35, 2.80 } },
    DREAD      = { leg = "siege",  arm_l = "rotary",       arm_r = "rotary",      ax = 3.05, ay = 0.25, az = -0.40, cy = 1.80, cz = -2.20, has_melee = false, melee_side = nil, gc = { 1.00, 0.18, 0.16, 1.0 }, ge = { 2.0, 0.25, 0.18 } },
    OVERLORD   = { leg = "siege",  arm_l = "rotary",       arm_r = "slag_flamer", ax = 3.35, ay = 0.45, az = -0.35, cy = 2.35, cz = -2.40, has_melee = false, melee_side = nil, root_scale = 1.28, gc = { 1.00, 0.22, 0.14, 1.0 }, ge = { 2.8, 0.35, 0.18 } },
}
A.CHASSIS_RIG = CHASSIS_RIG

-- 5 Bespoke CoreUnit Primary Weapon Signatures (multipliers preserve external mod scaling!)
local CHASSIS_WEAPONS = {
    XRAY       = { dmg = 1.08, cd = 1.00, range = 1.05, heat = 0.95, mark = 4.0,  col = { 0.45, 0.92, 1.0, 1.0 }, em = { 0.60, 1.65, 2.10 }, w = 0.26 },
    C6P        = { dmg = 0.76, cd = 0.88, range = 1.00, heat = 0.68, spool = true, col = { 1.00, 0.78, 0.25, 1.0 }, em = { 2.20, 1.35, 0.28 }, w = 0.22 },
    DRDOOM     = { dmg = 1.62, cd = 1.62, range = 1.40, heat = 1.25, rail = true,  col = { 0.28, 1.00, 0.88, 1.0 }, em = { 0.45, 2.50, 2.20 }, w = 0.32 },
    BLOODMAKER = { dmg = 0.92, cd = 0.90, range = 0.82, heat = 0.72, eheat = 16.0, col = { 1.00, 0.46, 0.14, 1.0 }, em = { 2.60, 0.85, 0.18 }, w = 0.38 },
    FOENX      = { dmg = 0.98, cd = 0.95, range = 1.05, heat = 0.84, mend = 2.5,   col = { 0.26, 1.00, 0.66, 1.0 }, em = { 0.35, 2.15, 1.15 }, w = 0.24 },
}
A.CHASSIS_WEAPONS = CHASSIS_WEAPONS

local LEG_RIG = {
    knight = { th = "leg_knight_th", sh = "leg_knight_sh", hx = 1.65, hy = 4.92, kdy = -2.15, ty = 7.25 },
    siege  = { th = "leg_siege_th",  sh = "leg_siege_sh",  hx = 1.92, hy = 4.98, kdy = -2.14, ty = 7.35 },
    digit  = { th = "leg_digit_th",  sh = "leg_digit_sh",  hx = 1.62, hy = 4.69, kdy = -2.05, ty = 6.95 },
}

local function spawn_mech_visual(m, pocket, meshes, texs, pfx)
    local ents = {}
    local function add(e) ents[#ents + 1] = e; return e end
    local root = add(eng.scene.spawn(pfx .. "_root"))
    eng.scene.set_pocket(root, pocket)
    eng.scene.set_pos(root, m.x, 0.0, m.z)
    eng.scene.set_rot_deg(root, 0.0, m.leg_yaw, 0.0)

    local ckey = m.is_enemy and (m.archetype or ((m.crew_idx % 2 == 1) and "SAUCER" or "DREAD")) or m.callsign
    local rig = CHASSIS_RIG[ckey] or CHASSIS_RIG.XRAY
    local rsc = rig.root_scale or 1.0
    eng.scene.set_scale(root, rsc, rsc, rsc)
    local lrig = LEG_RIG[rig.leg]
    local hull_tex = m.is_enemy and texs.hulls.CORP or (texs.hulls[m.callsign] or texs.hulls.XRAY)
    local hull_n = texs.hulls_n and (m.is_enemy and texs.hulls_n.CORP or (texs.hulls_n[m.callsign] or texs.hulls_n.XRAY))
    local is_ceramic = (ckey == "FOENX")
    local hcol = (ckey == "OVERLORD" and { 0.56, 0.52, 0.60, 1.0 })
        or (ckey == "SHADOW" and { 0.58, 0.54, 0.72, 1.0 })
        or (ckey == "LOCUST" and { 0.86, 0.58, 0.58, 1.0 })
        or { 1.0, 1.0, 1.0, 1.0 }
    local mcol = (ckey == "OVERLORD") and { 1.00, 0.80, 0.28, 1.0 } or { 0.88, 0.90, 0.94, 1.0 }
    local mat_hull = { tex = hull_tex, normal_tex = hull_n, color = hcol, metallic = is_ceramic and 0.18 or 0.36, roughness = is_ceramic and 0.24 or 0.46, cast_shadow = true }
    local mat_metal = { tex = hull_tex, normal_tex = hull_n, color = mcol, metallic = 0.88, roughness = 0.20, cast_shadow = true }
    local mat_glow = { color = rig.gc, emissive = rig.ge, metallic = 0.15, roughness = 0.08 }

    -- Heavy Metal angular pelvis + chassis-specific articulated bipedal / digitigrade legs
    add(spawn_mesh(pocket, root, pfx .. "_pelvis", { 0.0, lrig.hy + 0.05, 0.0 }, { 1.0, 1.0, 1.0 }, nil, meshes.pelvis, mat_hull, false))
    local hip_l = add(eng.scene.spawn(pfx .. "_hipl"))
    eng.scene.set_pocket(hip_l, pocket); eng.scene.set_parent(hip_l, root); eng.scene.set_pos(hip_l, -lrig.hx, lrig.hy, 0.0)
    add(spawn_mesh(pocket, hip_l, pfx .. "_thl", { 0.0, 0.0, 0.0 }, { 1.0, 1.0, 1.0 }, nil, meshes[lrig.th], mat_hull, false))
    local knee_l = add(eng.scene.spawn(pfx .. "_kneel"))
    eng.scene.set_pocket(knee_l, pocket); eng.scene.set_parent(knee_l, hip_l); eng.scene.set_pos(knee_l, 0.0, lrig.kdy, 0.0)
    add(spawn_mesh(pocket, knee_l, pfx .. "_shl", { 0.0, 0.0, 0.0 }, { 1.0, 1.0, 1.0 }, nil, meshes[lrig.sh], mat_hull, false))

    local hip_r = add(eng.scene.spawn(pfx .. "_hipr"))
    eng.scene.set_pocket(hip_r, pocket); eng.scene.set_parent(hip_r, root); eng.scene.set_pos(hip_r, lrig.hx, lrig.hy, 0.0)
    add(spawn_mesh(pocket, hip_r, pfx .. "_thr", { 0.0, 0.0, 0.0 }, { 1.0, 1.0, 1.0 }, nil, meshes[lrig.th], mat_hull, false))
    local knee_r = add(eng.scene.spawn(pfx .. "_kneer"))
    eng.scene.set_pocket(knee_r, pocket); eng.scene.set_parent(knee_r, hip_r); eng.scene.set_pos(knee_r, 0.0, lrig.kdy, 0.0)
    add(spawn_mesh(pocket, knee_r, pfx .. "_shr", { 0.0, 0.0, 0.0 }, { 1.0, 1.0, 1.0 }, nil, meshes[lrig.sh], mat_hull, false))

    -- Multi-material Heavy Metal Upper Torso (armor + bare chrome/chains/exhausts + HDR emissive visor/reactor)
    local torso = add(eng.scene.spawn(pfx .. "_torso"))
    eng.scene.set_pocket(torso, pocket); eng.scene.set_parent(torso, root); eng.scene.set_pos(torso, 0.0, lrig.ty, 0.0)
    add(spawn_mesh(pocket, torso, pfx .. "_body", { 0.0, 0.0, 0.0 }, { 1.0, 1.0, 1.0 }, nil, meshes.torsos[ckey] or meshes.torsos.DREAD, mat_hull, false))
    if meshes.torsos_m and meshes.torsos_m[ckey] then
        add(spawn_mesh(pocket, torso, pfx .. "_bodym", { 0.0, 0.0, 0.0 }, { 1.0, 1.0, 1.0 }, nil, meshes.torsos_m[ckey], mat_metal, false))
    end
    if meshes.torsos_g and meshes.torsos_g[ckey] then
        add(spawn_mesh(pocket, torso, pfx .. "_bodyg", { 0.0, 0.0, 0.0 }, { 1.0, 1.0, 1.0 }, nil, meshes.torsos_g[ckey], mat_glow, false))
    end
    local nukes_ent = nil
    if ckey == "C6P" and meshes.c6p_nukes then
        nukes_ent = add(spawn_mesh(pocket, torso, pfx .. "_nukes", { 0.0, 0.0, 0.0 }, { 1.0, 1.0, 1.0 }, nil, meshes.c6p_nukes, mat_hull, false))
    end

    -- Oversized Heavy Metal Weapon Arms (spinning rotary cannons + blazing plasma swords/chainsword/halberd)
    local function attach_arm(tag, aname, sx)
        local amesh = (meshes.arms and meshes.arms[aname]) or meshes.arm_gatling
        local ae = add(spawn_mesh(pocket, torso, pfx .. "_arm" .. tag, { sx, rig.ay, rig.az }, { 1.0, 1.0, 1.0 }, nil, amesh, mat_hull, false))
        if meshes.arms and meshes.arms[aname .. "_g"] then
            add(spawn_mesh(pocket, ae, pfx .. "_arm" .. tag .. "g", { 0.0, 0.0, 0.0 }, { 1.0, 1.0, 1.0 }, nil, meshes.arms[aname .. "_g"], mat_glow, false))
        end
        local spin = nil
        if aname == "rotary" and meshes.arms and meshes.arms.rotary_spin then
            spin = add(spawn_mesh(pocket, ae, pfx .. "_spin" .. tag, { 0.0, 0.0, 0.0 }, { 1.0, 1.0, 1.0 }, nil, meshes.arms.rotary_spin, mat_metal, false))
        end
        return ae, spin
    end
    local arm_l, spin_l = attach_arm("l", rig.arm_l, -rig.ax)
    local arm_r, spin_r = attach_arm("r", rig.arm_r,  rig.ax)

    m.parts = {
        root = root, torso = torso, hip_l = hip_l, knee_l = knee_l,
        hip_r = hip_r, knee_r = knee_r, arm_l = arm_l, arm_r = arm_r,
        spin_l = spin_l, spin_r = spin_r, nukes_ent = nukes_ent,
        rig = rig, pocket = pocket, ents = ents,
    }
    return m.parts
end

local function sync_mech_visual(m)
    if not m.parts then return end
    local p = m.parts
    local rsc = (p.rig and p.rig.root_scale) or 1.0
    if not m.alive then
        eng.scene.set_pos(p.root, m.x, -3.2 * rsc, m.z)
        eng.scene.set_rot_deg(p.root, 78.0, m.leg_yaw, 14.0)
        return
    end
    local bob = ((m.y or 0.0) <= 0.15) and (math.abs(math.sin(m.step_phase)) * 0.24 * math.min(1.0, math.abs(m.speed) / 4.0)) or 0.0
    local limp_roll = (m.zones.LL.lost and -6.5) or (m.zones.RL.lost and 6.5) or 0.0
    if (m.stagger_t or 0.0) > 0.0 then limp_roll = limp_roll + math.sin((S.t or 0.0) * 28.0) * 8.0 end
    eng.scene.set_pos(p.root, m.x, (m.y or 0.0) + bob, m.z)
    eng.scene.set_rot_deg(p.root, 0.0, m.leg_yaw, limp_roll)
    local slump = ((m.shutdown_t or 0.0) > 0.0) and 26.0 or 0.0
    eng.scene.set_rot_deg(p.torso, slump, m.torso_yaw, 0.0)
    local stride = ((m.y or 0.0) > 0.25) and 18.0 or (math.sin(m.step_phase) * 26.0 * math.min(1.0, math.abs(m.speed) / 4.0))
    eng.scene.set_rot_deg(p.hip_l, stride, 0.0, 0.0)
    eng.scene.set_rot_deg(p.knee_l, math.max(0.0, -stride * 0.8), 0.0, 0.0)
    eng.scene.set_rot_deg(p.hip_r, -stride, 0.0, 0.0)
    eng.scene.set_rot_deg(p.knee_r, math.max(0.0, stride * 0.8), 0.0, 0.0)
    if p.nukes_ent then
        local ns = (m.nukes > 0) and 1.0 or 0.01
        eng.scene.set_scale(p.nukes_ent, ns, ns, ns)
    end
    local sang = m.spin_ang or 0.0
    if p.spin_l then eng.scene.set_rot_deg(p.spin_l, 0.0, 0.0, sang) end
    if p.spin_r then eng.scene.set_rot_deg(p.spin_r, 0.0, 0.0, -sang) end
    local ap = (m.arm_pitch or 0.0) * 0.45
    local lp, ly, rp, ry = ap, 0.0, ap, 0.0
    if (m.melee_anim_t or 0.0) > 0.0 and p.rig and p.rig.has_melee then
        local sw = math.sin((1.0 - math.min(1.0, m.melee_anim_t / 0.34)) * math.pi)
        if p.rig.melee_side == "L" then lp, ly = ap + sw * 48.0, -sw * 54.0
        else rp, ry = ap + sw * 48.0, sw * 54.0 end
    end
    eng.scene.set_rot_deg(p.arm_l, lp, ly, 0.0)
    eng.scene.set_rot_deg(p.arm_r, rp, ry, 0.0)
    if m.zones.LA.lost then eng.scene.set_scale(p.arm_l, 0.01, 0.01, 0.01) end
    if m.zones.RA.lost then eng.scene.set_scale(p.arm_r, 0.01, 0.01, 0.01) end
end

local function despawn_mech_visual(m)
    if not m.parts then return end
    local ents = m.parts.ents
    for i = #ents, 1, -1 do eng.scene.despawn(ents[i]) end
    m.parts = nil
end

local function spawn_severed_limb(pocket, x, y, z, col)
    if S.arena and S.arena.skip_vis then return end
    local deb = eng.scene.spawn("severed_limb")
    eng.scene.set_pocket(deb, pocket)
    eng.scene.set_pos(deb, x, y, z)
    eng.scene.set_scale(deb, 0.9, 0.9, 0.9)
    eng.scene.set_mesh(deb, S.meshes.arm_gatling or S.meshes.cyl, { tex = S.texs.hulls.CORP, color = col, metallic = 0.5, roughness = 0.4, cast_shadow = true })
    local bid = eng.physics.add_body(deb, {
        shape = "aabb", motion = "dynamic", pocket = pocket,
        half_extents = { 0.5, 0.5, 1.5 }, density = 1800, freeze_rot = false,
    })
    eng.physics.apply_impulse(bid, eng.math.range(-18, 18), 14.0, eng.math.range(-18, 18), x + 0.4, y, z)
    S.planet_ents[#S.planet_ents + 1] = deb
end

local function spawn_beam(pocket, x0, y0, z0, x1, y1, z1, col, em, width, dur)
    if (S.arena and S.arena.skip_vis) or not S.meshes or not S.meshes.box then return end
    local dx, dy, dz = x1 - x0, y1 - y0, z1 - z0
    local len = math.sqrt(dx * dx + dy * dy + dz * dz)
    if len < 0.2 then return end
    local yaw = math.atan2(-dx, -dz) * (180.0 / math.pi)
    local pitch = math.atan2(dy, math.sqrt(dx * dx + dz * dz)) * (180.0 / math.pi)
    local be = eng.scene.spawn("wpn_beam")
    eng.scene.set_pocket(be, pocket)
    eng.scene.set_pos(be, (x0 + x1) * 0.5, (y0 + y1) * 0.5, (z0 + z1) * 0.5)
    eng.scene.set_rot_deg(be, pitch, yaw, 0.0)
    eng.scene.set_scale(be, width, width, len)
    eng.scene.set_mesh(be, S.meshes.box, { color = col, emissive = em, roughness = 0.08 })
    S.beams = S.beams or {}
    while #S.beams >= 14 do
        eng.scene.despawn(S.beams[1].ent)
        table.remove(S.beams, 1)
    end
    S.beams[#S.beams + 1] = { ent = be, t = dur or 0.14, max_t = dur or 0.14, w = width, len = len }
end

local emit_sfx, say

function A.count_live_pylons()
    local n = 0
    for i = 1, #(S.shield_pylons or {}) do
        if S.shield_pylons[i].alive then n = n + 1 end
    end
    return n
end

function A.spawn_precision_salvage(x, z, pocket)
    S.salvage_crates = S.salvage_crates or {}
    if #S.salvage_crates >= 4 then return nil end
    local mesh = (S.meshes and S.meshes.pl_salvage_crate_g) or (S.meshes and S.meshes.box)
    local ce = nil
    if mesh and not (S.arena and S.arena.skip_vis) then
        ce = spawn_mesh(pocket, nil, "prec_salvage", { x, 0.0, z }, { 1.0, 1.0, 1.0 }, nil, mesh,
            { color = { 1.0, 0.86, 0.22, 1.0 }, emissive = { 2.8, 1.95, 0.30 }, roughness = 0.12 }, false)
        S.planet_ents[#S.planet_ents + 1] = ce
    end
    local cr = { ent = ce, x = x, z = z, claimed = false }
    S.salvage_crates[#S.salvage_crates + 1] = cr
    return cr
end

function A.resolve_directional_hit(shooter_x, shooter_z, shooter_enemy, target, zn, dmg, pocket, extra_heat)
    if not target or not target.alive then return false, false, zn end
    local cfg = S.settings
    local pmech = S.squad and S.career and S.squad[S.career.active_crew]
    local hit_zn = zn or "CT"
    local f_yaw = (target.leg_yaw or 0.0) + (target.torso_yaw or 0.0)
    local rel = 0.0
    if shooter_x and shooter_z then
        local in_yaw = math.atan2(-(shooter_x - target.x), -(shooter_z - target.z)) * (180.0 / math.pi)
        rel = ((in_yaw - f_yaw + 540.0) % 360.0) - 180.0
    end
    local arel = math.abs(rel)
    local is_backstab = false
    if shooter_x and arel > 120.0 then
        dmg = dmg * 1.60
        is_backstab = true
    elseif shooter_x and arel >= 45.0 and arel <= 120.0 and (hit_zn == "CT" or hit_zn == "HD") then
        local side_z = (rel > 0.0) and "LT" or "RT"
        if target.zones[side_z] and not target.zones[side_z].lost then
            hit_zn = side_z
            local shield_mul = (target.callsign == "FOENX" and side_z == "LT" and not target.zones.LA.lost) and 0.55 or 0.85
            dmg = dmg * shield_mul
            if target == pmech and (S.shield_quip_cd or 0.0) <= 0.0 then
                S.shield_quip_cd = 6.0
                say(eng.i18n.t("quips_shield_side"), 2.8)
            end
        end
    end

    if target.is_boss and A.count_live_pylons() > 0 then
        dmg = dmg * 0.20
    end
    if (target.vuln_t or 0.0) > 0.0 then dmg = dmg * 1.25 end
    if (target.cryo_t or 0.0) > 0.0 then dmg = dmg * 1.30 end
    if (target.shutdown_t or 0.0) > 0.0 and (hit_zn == "HD" or extra_heat == "melee") then
        dmg = dmg * 1.35
    end
    if type(extra_heat) == "number" and extra_heat > 0.0 then
        local prev_sh = target.shutdown_t or 0.0
        target.heat = target.heat + extra_heat
        if target.is_enemy and target.heat >= target.max_heat and prev_sh <= 0.0 then
            target.shutdown_t = 3.2
            target.throttle_step = 0
            target.heat = 72.0
            sync_mech_visual(target)
            if S.arena and S.arena.role_stats then S.arena.role_stats.overheats = S.arena.role_stats.overheats + 1 end
            say(eng.i18n.t("quips_enemy_shutdown"), 3.6)
        end
    end

    local lost, killed, cascade_arm = A.apply_zone_damage(target, hit_zn, dmg)
    local zy = (hit_zn == "HD" and 9.8) or ((hit_zn == "LL" or hit_zn == "RL") and 3.2) or 7.4 + (target.y or 0.0)
    local zx = target.x + ((hit_zn == "LA" or hit_zn == "LL") and -2.1 or ((hit_zn == "RA" or hit_zn == "RL") and 2.1 or 0.0))
    if S.fx_sparks and not (S.arena and S.arena.skip_vis) then eng.particles.set_pos(S.fx_sparks, zx, zy, target.z, pocket); eng.particles.burst(S.fx_sparks, is_backstab and 24 or 12) end
    if not (cfg and cfg.reduced_motion) and not (S.arena and S.arena.skip_vis) then
        S.flashes[#S.flashes + 1] = { x = zx, y = zy, z = target.z, pocket = pocket, t = 0.26, max_t = 0.26, size = is_backstab and 4.4 or 3.0, tex = S.texs and S.texs.sp_expl }
    end
    if is_backstab and (not shooter_enemy) and (S.backstab_cd or 0.0) <= 0.0 then
        S.backstab_cd = 5.0
        say(eng.i18n.t("quips_backstab"), 3.2)
    end
    if shooter_enemy and pmech and target == pmech then
        S.last_hit_ang = math.floor(rel + 0.5)
        S.last_hit_t = 0.95
        emit_sfx("hit", S.sfx and S.sfx.shear, target.x, 6.0, target.z, pocket)
    end
    if (lost and (hit_zn == "LA" or hit_zn == "RA")) or cascade_arm then
        local arm_z = cascade_arm or hit_zn
        spawn_severed_limb(pocket, target.x + (arm_z == "LA" and -2.6 or 2.6), 7.5, target.z, target.spec.accent)
        emit_sfx("limb", S.sfx and S.sfx.shear, target.x, 7.5, target.z, pocket)
        if not shooter_enemy then
            if S.career then S.career.limbs_severed = (S.career.limbs_severed or 0) + 1; A.check_commendations(S.career) end
            if S.mission_stats then S.mission_stats.limbs = S.mission_stats.limbs + 1 end
            say(eng.i18n.t("quips_limb_lost"), 3.5)
        end
    end
    if killed then
        emit_sfx("boom", S.sfx and S.sfx.boom, target.x, 6.0, target.z, pocket)
        if S.fx_fire and not (S.arena and S.arena.skip_vis) then eng.particles.set_pos(S.fx_fire, target.x, 6.5, target.z, pocket); eng.particles.burst(S.fx_fire, 34) end
        eng.physics.blast(pocket, target.x, 4.0, target.z, 10.0, 18.0)
        sync_mech_visual(target)
        if target.is_enemy and (target.zones.HD.lost or (target.zones.LL.lost and target.zones.RL.lost)) and not target.zones.CT.lost then
            A.spawn_precision_salvage(target.x, target.z, pocket)
        end
        if S.arena and S.arena.active then
            if target.is_enemy then
                local pts = target.is_boss and 1200 or ((target.archetype == "DREAD" or target.archetype == "SHADOW") and 450 or 300)
                S.arena.score = (S.arena.score or 0) + pts
                S.arena.kills = (S.arena.kills or 0) + 1
            else
                S.arena.ally_losses = (S.arena.ally_losses or 0) + 1
                if S.arena.death_order then S.arena.death_order[#S.arena.death_order + 1] = target.callsign end
            end
        end
        if not shooter_enemy then
            if S.career then
                S.career.kills = (S.career.kills or 0) + 1
                if target.is_boss and not (S.arena and S.arena.active) then
                    S.career.cbills = S.career.cbills + 5000
                    say(eng.i18n.t("quips_boss_kill"), 4.5)
                end
            end
            if S.mission_stats then S.mission_stats.kills = S.mission_stats.kills + 1 end
        end
    end
    return lost, killed, hit_zn
end

function A.step_projectiles(dt)
    S.last_hit_t = math.max(0.0, (S.last_hit_t or 0.0) - dt)
    S.backstab_cd = math.max(0.0, (S.backstab_cd or 0.0) - dt)
    S.shield_quip_cd = math.max(0.0, (S.shield_quip_cd or 0.0) - dt)
    S.focus_combo_cd = math.max(0.0, (S.focus_combo_cd or 0.0) - dt)
    for i = #(S.molten_zones or {}), 1, -1 do
        S.molten_zones[i].t = S.molten_zones[i].t - dt
        if S.molten_zones[i].t <= 0.0 then table.remove(S.molten_zones, i) end
    end
    for i = #(S.beams or {}), 1, -1 do
        local b = S.beams[i]
        b.t = b.t - dt
        if b.t <= 0.0 then
            eng.scene.despawn(b.ent)
            table.remove(S.beams, i)
        else
            local w = b.w * (b.t / b.max_t)
            eng.scene.set_scale(b.ent, w, w, b.len)
        end
    end
    -- Traveling 3D Plasma Bolts (raycast-blocked by canyon mesas & voxel skyscrapers!)
    local pmech = S.squad and S.career and S.squad[S.career.active_crew]
    for i = #(S.plasma_bolts or {}), 1, -1 do
        local b = S.plasma_bolts[i]
        b.t = b.t + dt
        local x0, y0, z0 = b.x, b.y, b.z
        local dx, dy, dz = b.vx * dt, b.vy * dt, b.vz * dt
        local slen = math.sqrt(dx * dx + dy * dy + dz * dz)
        local blocked = false
        if slen > 0.01 and y0 > 0.8 and eng.physics.raycast then
            local hit = eng.physics.raycast(b.pocket, x0, y0, z0, dx / slen, dy / slen, dz / slen, slen + 0.35)
            if hit and (not hit.distance or hit.distance <= slen + 0.35) then
                blocked = true
                local hp = hit.point
                if S.fx_sparks then
                    eng.particles.set_pos(S.fx_sparks, (hp and hp[1]) or x0, (hp and hp[2]) or y0, (hp and hp[3]) or z0, b.pocket)
                    eng.particles.burst(S.fx_sparks, 8)
                end
            end
        end
        b.x, b.y, b.z = x0 + dx, y0 + dy, z0 + dz
        if b.ent then eng.scene.set_pos(b.ent, b.x, b.y, b.z) end
        local hit_tgt = nil
        if not blocked then
            local list = b.is_enemy and S.squad or S.enemies
            for k = 1, #(list or {}) do
                local m = list[k]
                if m.alive then
                    local r = (m.is_boss and 4.8 or 3.6)
                    local mdx, mdz = b.x - m.x, b.z - m.z
                    local base_y = m.y or 0.0
                    if (mdx * mdx + mdz * mdz) <= (r * r) and b.y >= base_y + 0.4 and b.y <= base_y + (m.is_boss and 14.5 or 11.5) then
                        hit_tgt = m
                        break
                    end
                end
            end
            -- Enemy plasma on Defense contracts can also hit the Seismic Thumper Rig!
            if (not hit_tgt) and b.is_enemy and S.thumper and S.thumper.hp > 0 then
                local tdx, tdz = b.x - S.thumper.x, b.z - S.thumper.z
                if (tdx * tdx + tdz * tdz) <= 18.0 and b.y <= 14.0 then
                    S.thumper.hp = math.max(0.0, S.thumper.hp - b.dmg * 0.65)
                    blocked = true
                end
            end
        end
        if (not hit_tgt) and (not blocked) and b.is_enemy and pmech and pmech.alive and not b.near_missed then
            local pdx, pdz = b.x - pmech.x, b.z - pmech.z
            local d2 = pdx * pdx + pdz * pdz
            if d2 <= 64.0 and (pdx * b.vx + pdz * b.vz) > 0.0 then
                b.near_missed = true
                if S.fun then eng.fun.record_near_miss(S.fun) end
            end
        end
        if blocked or hit_tgt or b.t >= b.max_t or b.y <= 0.1 then
            if hit_tgt then
                local zn = b.zone or ZONES[((math.floor((S.t or 0) * 10) + i) % #ZONES) + 1]
                A.resolve_directional_hit(b.ox or x0, b.oz or z0, b.is_enemy, hit_tgt, zn, b.dmg, b.pocket, b.heat_add)
            end
            if b.ent then eng.scene.despawn(b.ent) end
            table.remove(S.plasma_bolts, i)
        end
    end
    -- Arcing Corporate Siege Mortars (drifted by Desert crosswind, interceptable mid-air, jump-jettable!)
    for i = #(S.mortars or {}), 1, -1 do
        local mr = S.mortars[i]
        mr.t = mr.t + dt
        if (S.wind_x or 0.0) ~= 0.0 then
            mr.tx = mr.tx + S.wind_x * 0.22 * dt
        end
        local u = math.min(1.0, mr.t / mr.dur)
        local mx = mr.x0 + (mr.tx - mr.x0) * u
        local mz = mr.z0 + (mr.tz - mr.z0) * u
        local my = mr.y0 * (1.0 - u) + 0.4 * u + mr.arc_h * 4.0 * u * (1.0 - u)
        mr.cx, mr.cy, mr.cz = mx, my, mz
        if mr.ent then
            eng.scene.set_pos(mr.ent, mx, my, mz)
            eng.scene.set_rot_deg(mr.ent, (0.5 - u) * 75.0, mr.yaw, mr.t * 360.0)
        end
        if mr.ring_ent then
            local pulse = mr.rad * (0.92 + 0.08 * math.sin(mr.t * 18.0))
            eng.scene.set_pos(mr.ring_ent, mr.tx, 0.06, mr.tz)
            eng.scene.set_scale(mr.ring_ent, pulse, 1.0, pulse)
            eng.scene.set_rot_deg(mr.ring_ent, 0.0, mr.t * 55.0, 0.0)
        end
        if u >= 1.0 then
            if mr.ent then eng.scene.despawn(mr.ent) end
            if mr.ring_ent then eng.scene.despawn(mr.ring_ent) end
            emit_sfx("boom", S.sfx and S.sfx.boom, mr.tx, 1.5, mr.tz, mr.pocket)
            if S.fx_fire then eng.particles.set_pos(S.fx_fire, mr.tx, 1.5, mr.tz, mr.pocket); eng.particles.burst(S.fx_fire, 24) end
            if S.fx_smoke then eng.particles.set_pos(S.fx_smoke, mr.tx, 2.5, mr.tz, mr.pocket); eng.particles.burst(S.fx_smoke, 18) end
            local hit_player = false
            local list = mr.is_ally and S.enemies or S.squad
            for k = 1, #(list or {}) do
                local m = list[k]
                if m.alive and (m.y or 0.0) <= 3.5 then
                    local d = eng.math.dist3(mr.tx, 0, mr.tz, m.x, 0, m.z)
                    if d <= mr.rad then
                        local fall = math.max(0.4, 1.0 - d / (mr.rad * 1.15))
                        A.resolve_directional_hit(mr.x0, mr.z0, not mr.is_ally, m, (d < mr.rad * 0.45) and "CT" or "LL", mr.dmg * fall, mr.pocket)
                        if m == pmech then hit_player = true; S.nuke_shake_t = 0.45 end
                    end
                end
            end
            if (not mr.is_ally) and (not hit_player) and pmech and pmech.alive and eng.math.dist3(mr.tx, 0, mr.tz, pmech.x, 0, pmech.z) <= mr.rad + 9.0 then
                if S.fun then eng.fun.record_near_miss(S.fun) end
            end
            table.remove(S.mortars, i)
        end
    end
    for i = #(S.warheads or {}), 1, -1 do
        local w = S.warheads[i]
        w.t = w.t + dt
        if (S.wind_x or 0.0) ~= 0.0 then w.tx = w.tx + S.wind_x * 0.35 * dt end
        local u = math.min(1.0, w.t / w.dur)
        local wx = w.x0 + (w.tx - w.x0) * u
        local wz = w.z0 + (w.tz - w.z0) * u
        local wy = w.y0 * (1.0 - u) + w.ty * u + w.arc_h * 4.0 * u * (1.0 - u)
        if w.ent then
            local vx = (w.tx - w.x0) / w.dur
            local vz = (w.tz - w.z0) / w.dur
            local vy = ((w.ty - w.y0) + w.arc_h * 4.0 * (1.0 - 2.0 * u)) / w.dur
            local yaw = math.atan2(-vx, -vz) * (180.0 / math.pi)
            local pitch = math.atan2(vy, math.max(0.01, math.sqrt(vx * vx + vz * vz))) * (180.0 / math.pi)
            eng.scene.set_pos(w.ent, wx, wy, wz)
            eng.scene.set_rot_deg(w.ent, pitch, yaw, w.t * 540.0)
            if S.fx_smoke then
                eng.particles.set_pos(S.fx_smoke, wx, wy, wz, w.pocket)
                eng.particles.burst(S.fx_smoke, 2)
            end
        end
        if u >= 1.0 then
            if w.ent then eng.scene.despawn(w.ent) end
            table.remove(S.warheads, i)
            A.detonate_mini_nuke(w.tx, w.tz, w.pocket, w.kind)
        end
    end
    -- Signature 3D Nuclear Mushroom Cloud + Expanding Supersonic Shockwave Ring!
    for i = #(S.nuke_clouds or {}), 1, -1 do
        local nc = S.nuke_clouds[i]
        nc.t = nc.t + dt
        local u = nc.t / nc.dur
        if u >= 1.0 then
            if nc.stem then eng.scene.despawn(nc.stem) end
            if nc.cap then eng.scene.despawn(nc.cap) end
            if nc.wave then eng.scene.despawn(nc.wave) end
            table.remove(S.nuke_clouds, i)
        else
            local rise = math.min(1.0, u * 2.2)
            local fade = (u > 0.72) and math.max(0.05, (1.0 - u) / 0.28) or 1.0
            if nc.stem then
                eng.scene.set_scale(nc.stem, (0.45 + 0.75 * rise) * fade, (0.20 + 1.15 * rise) * fade, (0.45 + 0.75 * rise) * fade)
                eng.scene.set_rot_deg(nc.stem, 0.0, nc.t * 28.0, 0.0)
            end
            if nc.cap then
                eng.scene.set_pos(nc.cap, nc.x, 2.5 + rise * 15.5 + u * 3.5, nc.z)
                local cs = (0.30 + 1.18 * math.min(1.0, u * 1.8)) * fade
                eng.scene.set_scale(nc.cap, cs, cs * 0.92, cs)
                eng.scene.set_rot_deg(nc.cap, 0.0, -nc.t * 22.0, 0.0)
            end
            if nc.wave then
                if u <= 0.52 then
                    local wr = 2.0 + (u / 0.52) * 34.0
                    eng.scene.set_scale(nc.wave, wr, math.max(0.2, 1.2 - u * 1.8), wr)
                else
                    eng.scene.despawn(nc.wave)
                    nc.wave = nil
                end
            end
        end
    end
end

emit_sfx = function(kind, clip, x, y, z, pocket, voice_txt)
    local cfg = S.settings
    if not (cfg and cfg.muted) then
        if clip then
            eng.audio.play(clip, x or 0, y or 1.5, z or 0, pocket or S.pocket)
            if S.sfx and S.sfx.sub and (kind == "nuke" or kind == "boom" or kind == "cannon" or kind == "step" or kind == "cleave") then
                eng.audio.play(S.sfx.sub, x or 0, y or 1.5, z or 0, pocket or S.pocket)
            end
        end
        S.sfx_seq = ((S.sfx_seq or 0) % 9999) + 1
        eng.log.info("@JENS_SFX|" .. tostring(kind) .. "|" .. tostring(voice_txt or "") .. "|" .. tostring(S.sfx_seq))
    end
end

say = function(msg, dur)
    S.comms_msg = msg
    S.comms_t = dur or 4.5
    S.comms_log = S.comms_log or {}
    S.comms_log[#S.comms_log + 1] = string.format("[%02d:%02d] %s", math.floor((S.t or 0) / 60), math.floor((S.t or 0) % 60), tostring(msg))
    if #S.comms_log > 40 then table.remove(S.comms_log, 1) end
    local sm = tostring(msg)
    if sm:find("Bitchin' Jensy", 1, true) or sm:find("XRAY:", 1, true) or sm:find("C6P:", 1, true)
        or sm:find("DRDOOM:", 1, true) or sm:find("BLOODMAKER:", 1, true) or sm:find("FOENX:", 1, true) then
        emit_sfx("voice", S.sfx and S.sfx.radio, 0, 1.5, 0, S.pocket, sm:gsub("|", "/"))
    end
end

-- ---------------------------------------------------------------------------
-- 6. Build Persistent Pockets: Orbital, Station, Shuttle, Jumpship, Dropship, Cockpit
-- ---------------------------------------------------------------------------
local function set_dark_indoor_sky(pocket)
    eng.render.set_sky_fx({
        pocket = pocket, reset = true,
        zenith = { 0.004, 0.005, 0.010 }, horizon = { 0.008, 0.010, 0.016 }, ground = { 0.003, 0.003, 0.005 },
        sun_color = { 0.0, 0.0, 0.0 }, sun_size = 0.0, sun_glow = 0.0,
    })
end

local function spawn_pendant_lamp(pocket, name, x, y, z, ceil_y, bulb_em)
    local cord_h = math.max(0.2, ceil_y - y)
    spawn_box(pocket, nil, name .. "_cord", { x, y + cord_h * 0.5, z }, { 0.05, cord_h, 0.05 }, S.meshes.cyl,
        { color = { 0.08, 0.08, 0.10, 1.0 }, metallic = 0.6, roughness = 0.5 }, false)
    spawn_box(pocket, nil, name .. "_shade", { x, y, z }, { 0.52, 0.22, 0.52 }, S.meshes.cyl,
        { color = { 0.12, 0.10, 0.10, 1.0 }, metallic = 0.55, roughness = 0.42 }, false)
    spawn_box(pocket, nil, name .. "_bulb", { x, y - 0.12, z }, { 0.20, 0.14, 0.20 }, S.meshes.sph,
        { color = { 1.0, 0.94, 0.80, 1.0 }, emissive = bulb_em, roughness = 0.12 }, false)
end

local function build_room_shell(pocket, name, w, h, d, floor_col, wall_col, tex, floor_tex, floor_n, wall_n, floor_wet)
    local bm = S.meshes.box
    set_dark_indoor_sky(pocket)
    local ceil_col = { wall_col[1] * 0.55, wall_col[2] * 0.55, wall_col[3] * 0.60, 1.0 }
    spawn_box(pocket, nil, name .. "_floor", { 0.0, -0.25, 0.0 }, { w, 0.5, d }, bm,
        { tex = floor_tex or tex, normal_tex = floor_n, color = floor_col, metallic = floor_wet and 0.24 or 0.0, roughness = floor_wet and 0.54 or 0.68, wetness = floor_wet or 0.0 }, true)
    spawn_box(pocket, nil, name .. "_ceil", { 0.0, h + 0.25, 0.0 }, { w, 0.5, d }, bm, { color = ceil_col, roughness = 0.88 }, false)
    spawn_box(pocket, nil, name .. "_n", { 0.0, h * 0.5, -d * 0.5 }, { w, h, 0.4 }, bm, { tex = tex, normal_tex = wall_n, color = wall_col, roughness = 0.72 }, true)
    spawn_box(pocket, nil, name .. "_s", { 0.0, h * 0.5,  d * 0.5 }, { w, h, 0.4 }, bm, { tex = tex, normal_tex = wall_n, color = wall_col, roughness = 0.72 }, true)
    spawn_box(pocket, nil, name .. "_w", { -w * 0.5, h * 0.5, 0.0 }, { 0.4, h, d }, bm, { tex = tex, normal_tex = wall_n, color = wall_col, roughness = 0.72 }, true)
    spawn_box(pocket, nil, name .. "_e", {  w * 0.5, h * 0.5, 0.0 }, { 0.4, h, d }, bm, { tex = tex, normal_tex = wall_n, color = wall_col, roughness = 0.72 }, true)
end

local BAR_NPC_SPECS = {
    jensy = {
        tag = "jensy", pos = { 4.70, 0.16, -5.85 }, yaw = 135.0, pose = "stand", cyber = true, prop_r = "mug",
        jacket = { 0.48, 0.26, 0.16, 1.0 }, metal = { 0.88, 0.92, 0.96, 1.0 }, skin = { 0.78, 0.56, 0.44, 1.0 },
        hair = "buzz", hair_col = { 0.24, 0.16, 0.12, 1.0 }, visor = "wide",
        vc = { 1.0, 0.74, 0.18, 1.0 }, ve = { 1.5, 0.95, 0.20 }, gc = { 1.0, 0.72, 0.18, 1.0 }, ge = { 1.3, 0.85, 0.18 },
    },
    vex = {
        tag = "vex", pos = { -0.30, 0.08, -7.28 }, yaw = 180.0, pose = "sit",
        jacket = { 0.16, 0.17, 0.22, 1.0 }, metal = { 0.86, 0.90, 0.95, 1.0 }, skin = { 0.84, 0.68, 0.58, 1.0 },
        hair = "swept", hair_col = { 0.08, 0.08, 0.10, 1.0 }, visor = "shades",
        vc = { 1.0, 0.16, 0.22, 1.0 }, ve = { 1.9, 0.20, 0.28 }, gc = { 0.22, 0.96, 1.0, 1.0 }, ge = { 0.26, 1.25, 1.45 },
    },
    crew = {
        [1] = { -- XRAY (Jack Ware)
            tag = "xray", pos = { 1.95, 0.28, -6.10 }, yaw = -90.0, pose = "sit", prop_r = "mug",
            jacket = { 0.18, 0.36, 0.80, 1.0 }, metal = { 0.94, 0.74, 0.26, 1.0 }, skin = { 0.84, 0.65, 0.52, 1.0 },
            hair = "swept", hair_col = { 0.38, 0.24, 0.14, 1.0 }, visor = "monocle",
            vc = { 1.0, 0.78, 0.20, 1.0 }, ve = { 1.7, 1.05, 0.20 }, gc = { 1.0, 0.76, 0.20, 1.0 }, ge = { 1.3, 0.85, 0.18 },
        },
        [2] = { -- C6P (Meza Jocke)
            tag = "c6p", pos = { 5.00, 0.28, -1.75 }, yaw = -24.0, pose = "sit", prop_r = "mug",
            jacket = { 0.78, 0.34, 0.16, 1.0 }, metal = { 0.86, 0.78, 0.36, 1.0 }, skin = { 0.86, 0.62, 0.48, 1.0 },
            hair = nil, hair_col = { 0.2, 0.2, 0.2, 1.0 }, visor = "goggles",
            vc = { 1.0, 0.74, 0.16, 1.0 }, ve = { 1.7, 1.00, 0.16 }, gc = { 1.0, 0.58, 0.14, 1.0 }, ge = { 1.4, 0.70, 0.14 },
        },
        [3] = { -- DRDOOM (Dr Ben Hedges)
            tag = "drdoom", pos = { -7.80, 0.0, -0.54 }, yaw = 180.0, pose = "sit",
            jacket = { 0.34, 0.44, 0.24, 1.0 }, metal = { 0.84, 0.88, 0.92, 1.0 }, skin = { 0.84, 0.66, 0.54, 1.0 },
            hair = "swept", hair_col = { 0.28, 0.20, 0.14, 1.0 }, visor = "shades",
            vc = { 0.20, 0.95, 1.0, 1.0 }, ve = { 0.28, 1.55, 1.80 }, gc = { 0.20, 0.95, 1.0, 1.0 }, ge = { 0.26, 1.35, 1.55 },
        },
        [4] = { -- BLOODMAKER (Balduin Makau)
            tag = "bloodmaker", pos = { -6.38, 0.0, -4.15 }, yaw = 68.0, pose = "stand", bare_arms = true, prop_l = "wrench", prop_r = "wrench",
            jacket = { 0.68, 0.16, 0.18, 1.0 }, metal = { 0.90, 0.68, 0.24, 1.0 }, skin = { 0.34, 0.20, 0.14, 1.0 },
            hair = "buzz", hair_col = { 0.08, 0.08, 0.10, 1.0 }, visor = "goggles",
            vc = { 1.0, 0.44, 0.12, 1.0 }, ve = { 1.8, 0.62, 0.14 }, gc = { 0.24, 0.94, 1.0, 1.0 }, ge = { 0.30, 1.40, 1.65 },
        },
        [5] = { -- FOENX (Steve Strach)
            tag = "foenx", pos = { -7.80, 0.0, 3.26 }, yaw = 180.0, pose = "sit",
            jacket = { 0.92, 0.95, 0.96, 1.0 }, metal = { 0.84, 0.88, 0.92, 1.0 }, skin = { 0.86, 0.72, 0.60, 1.0 },
            hair = "swept", hair_col = { 0.62, 0.88, 0.74, 1.0 }, visor = "wide",
            vc = { 0.20, 1.0, 0.60, 1.0 }, ve = { 0.26, 1.65, 0.95 }, gc = { 0.20, 1.0, 0.56, 1.0 }, ge = { 0.26, 1.65, 0.88 },
        },
    },
}

local function spawn_bar_npc(pocket, spec)
    local m = S.meshes.npcs
    if not m then return nil end
    local ents = {}
    local function add(e) ents[#ents + 1] = e; return e end
    local pfx = "npc_" .. spec.tag
    local root = add(eng.scene.spawn(pfx .. "_root"))
    eng.scene.set_pocket(root, pocket)
    eng.scene.set_pos(root, spec.pos[1], spec.pos[2], spec.pos[3])
    eng.scene.set_rot_deg(root, 0.0, spec.yaw, 0.0)

    local nt, nn = S.texs.npc_atlas, S.texs.npc_atlas_n
    local mat_legs = { tex = nt, normal_tex = nn, color = { 0.22, 0.24, 0.28, 1.0 }, metallic = 0.18, roughness = 0.62, cast_shadow = true }
    local mat_jkt  = { tex = nt, normal_tex = nn, color = spec.jacket, metallic = (spec.tag == "foenx") and 0.18 or 0.12, roughness = 0.54, cast_shadow = true }
    local mat_met  = { tex = nt, normal_tex = nn, color = spec.metal, metallic = 0.88, roughness = 0.20, cast_shadow = true }
    local mat_skin = { tex = nt, color = spec.skin, metallic = 0.04, roughness = 0.66, cast_shadow = true }
    local mat_glow = { color = spec.gc, emissive = spec.ge, roughness = 0.10 }
    local mat_vis  = { color = spec.vc, emissive = spec.ve, roughness = 0.08 }

    local leg_mesh = (spec.pose == "sit") and m.legs_sit or m.legs_stand
    add(spawn_mesh(pocket, root, pfx .. "_legs", { 0.0, 0.0, 0.0 }, { 1.0, 1.0, 1.0 }, nil, leg_mesh, mat_legs, false))

    local ty = (spec.pose == "sit") and 0.52 or 0.90
    local torso = add(eng.scene.spawn(pfx .. "_torso"))
    eng.scene.set_pocket(torso, pocket); eng.scene.set_parent(torso, root); eng.scene.set_pos(torso, 0.0, ty, 0.0)
    local tm = m.torsos[spec.tag]
    if tm then
        add(spawn_mesh(pocket, torso, pfx .. "_ta", { 0.0, 0.0, 0.0 }, { 1.0, 1.0, 1.0 }, nil, tm.a, mat_jkt, false))
        add(spawn_mesh(pocket, torso, pfx .. "_tm", { 0.0, 0.0, 0.0 }, { 1.0, 1.0, 1.0 }, nil, tm.m, mat_met, false))
        add(spawn_mesh(pocket, torso, pfx .. "_tg", { 0.0, 0.0, 0.0 }, { 1.0, 1.0, 1.0 }, nil, tm.g, mat_glow, false))
    end

    local head = add(eng.scene.spawn(pfx .. "_head"))
    eng.scene.set_pocket(head, pocket); eng.scene.set_parent(head, torso); eng.scene.set_pos(head, 0.0, 0.56, 0.0)
    add(spawn_mesh(pocket, head, pfx .. "_hd", { 0.0, 0.0, 0.0 }, { 1.0, 1.0, 1.0 }, nil, m.head, mat_skin, false))
    if spec.hair and m.hair[spec.hair] then
        add(spawn_mesh(pocket, head, pfx .. "_hr", { 0.0, 0.0, 0.0 }, { 1.0, 1.0, 1.0 }, nil, m.hair[spec.hair],
            { tex = nt, color = spec.hair_col, roughness = 0.72 }, false))
    end
    if spec.visor and m.visor[spec.visor] then
        add(spawn_mesh(pocket, head, pfx .. "_vs", { 0.0, 0.0, 0.0 }, { 1.0, 1.0, 1.0 }, nil, m.visor[spec.visor], mat_vis, false))
    end

    local arm_mesh = spec.cyber and m.arm_cyber or m.arm
    local arm_mat = spec.cyber and mat_met or (spec.bare_arms and mat_skin or mat_jkt)
    local sx = (spec.tag == "c6p" or spec.tag == "bloodmaker") and 0.36 or 0.30
    local arm_l = add(spawn_mesh(pocket, torso, pfx .. "_arml", { -sx, 0.44, 0.0 }, { 1.0, 1.0, 1.0 }, nil, arm_mesh, arm_mat, false))
    local arm_r = add(spawn_mesh(pocket, torso, pfx .. "_armr", {  sx, 0.44, 0.0 }, { 1.0, 1.0, 1.0 }, nil, arm_mesh, arm_mat, false))
    local function attach_prop(parent_arm, kind, side_tag)
        if kind == "mug" and S.meshes.bar_mug then
            add(spawn_mesh(pocket, parent_arm, pfx .. "_mug" .. side_tag, { 0.0, -0.34, -0.34 }, { 1.0, 1.0, 1.0 }, nil, S.meshes.bar_mug, mat_met, false))
            add(spawn_mesh(pocket, parent_arm, pfx .. "_mugg" .. side_tag, { 0.0, -0.34, -0.34 }, { 1.0, 1.0, 1.0 }, nil, S.meshes.bar_mug_g,
                { color = { 1.0, 0.80, 0.24, 1.0 }, emissive = { 1.35, 0.92, 0.22 }, roughness = 0.14 }, false))
        elseif kind == "wrench" and m.wrench then
            add(spawn_mesh(pocket, parent_arm, pfx .. "_wr" .. side_tag, { 0.0, -0.36, -0.32 }, { 1.0, 1.0, 1.0 }, nil, m.wrench, mat_met, false))
        end
    end
    attach_prop(arm_l, spec.prop_l, "l")
    attach_prop(arm_r, spec.prop_r, "r")

    return { root = root, torso = torso, head = head, arm_l = arm_l, arm_r = arm_r, spec = spec, ents = ents }
end

local function sync_station_crew()
    if not S.bar_npcs or not S.bar_npcs.crew then return end
    local act = (S.career and S.career.active_crew) or 1
    for i = 1, 5 do
        local npc = S.bar_npcs.crew[i]
        if npc then
            local p = npc.spec.pos
            eng.scene.set_pos(npc.root, p[1], (i == act) and -80.0 or p[2], p[3])
        end
    end
    if S.bar_fixer_planet and S.solar and S.solar.planets[S.selected_planet] then
        local gc = S.solar.planets[S.selected_planet].biome.ground
        eng.scene.set_mesh(S.bar_fixer_planet, S.meshes.sph, {
            color = gc, emissive = { gc[1] * 0.75, gc[2] * 0.75, gc[3] * 0.75 }, roughness = 0.15,
        })
    end
end

local function step_station_npcs(dt)
    local t = S.t or 0.0
    local rm = S.settings and S.settings.reduced_motion
    if S.bar_fixer_planet then
        eng.scene.set_rot_deg(S.bar_fixer_planet, 12.0, t * 42.0, 0.0)
    end
    if S.bar_refit_holo then
        eng.scene.set_rot_deg(S.bar_refit_holo, 0.0, t * 38.0, 0.0)
    end
    local function look_head(npc)
        if not npc then return end
        local p = npc.spec.pos
        local dx, dz = S.px - p[1], S.pz - p[3]
        if dx * dx + dz * dz < 81.0 then
            local want = math.atan2(-dx, -dz) * (180.0 / math.pi)
            local rel = ((want - npc.spec.yaw + 540.0) % 360.0) - 180.0
            eng.scene.set_rot_deg(npc.head, 0.0, eng.math.clamp(rel, -52.0, 52.0), 0.0)
        else
            eng.scene.set_rot_deg(npc.head, 0.0, math.sin(t * 0.6 + p[1]) * 14.0, 0.0)
        end
    end
    if S.bar_npcs then
        local j = S.bar_npcs.jensy
        if j then
            look_head(j)
            eng.scene.set_rot_deg(j.arm_l, -36.0, math.sin(t * 2.6) * 24.0, 0.0)  -- Wiping bar counter
            eng.scene.set_rot_deg(j.arm_r, -50.0 + math.sin(t * 1.5) * 14.0, 0.0, 0.0)  -- Hoisting glowing mug
        end
        local v = S.bar_npcs.vex
        if v then
            look_head(v)
            eng.scene.set_rot_deg(v.arm_l, -18.0 + math.sin(t * 1.8) * 5.0, 8.0, 0.0)
            eng.scene.set_rot_deg(v.arm_r, -18.0 - math.sin(t * 1.8) * 5.0, -8.0, 0.0)
        end
        local act = (S.career and S.career.active_crew) or 1
        for i = 1, 5 do
            local cn = S.bar_npcs.crew[i]
            if cn and i ~= act then
                look_head(cn)
                if i == 2 then
                    -- C6P hoists his foaming mug in cheers!
                    eng.scene.set_rot_deg(cn.arm_r, -42.0 + math.sin(t * 1.4) * 24.0, 0.0, 0.0)
                elseif i == 4 then
                    -- BLOODMAKER hammers/wrenches at the Refit Workbench!
                    eng.scene.set_rot_deg(cn.arm_r, -28.0 + math.sin(t * 3.8) * 26.0, 0.0, 0.0)
                    eng.scene.set_rot_deg(cn.arm_l, -18.0, 12.0, 0.0)
                else
                    eng.scene.set_rot_deg(cn.arm_r, -16.0 + math.sin(t * 1.1 + i) * 8.0, 0.0, 0.0)
                end
            end
        end
    end
    -- Subtle dive-bar ambient smoke wisp, welding sparks & airlock steam (respects reduced_motion!)
    if not rm then
        S.bar_fx_acc = (S.bar_fx_acc or 0.0) + dt
        if S.bar_fx_acc >= 0.90 then
            S.bar_fx_acc = 0.0
            S.bar_fx_tick = (S.bar_fx_tick or 0) + 1
            if S.fx_bar_smoke then eng.particles.burst(S.fx_bar_smoke, 1) end
            if S.fx_bar_sparks and (S.bar_fx_tick % 3 == 0) and ((S.career and S.career.active_crew or 1) ~= 4) then
                eng.particles.burst(S.fx_bar_sparks, 5)
            end
            if S.fx_bar_steam and (S.bar_fx_tick % 4 == 0) then eng.particles.burst(S.fx_bar_steam, 2) end
        end
    end
end

local function build_static_universe()
    local bm, cm, sm = S.meshes.box, S.meshes.cyl, S.meshes.sph
    S.pk = {
        orbital  = eng.scene.register_pocket("world"),
        station  = eng.scene.register_pocket("station"),
        jumpship = eng.scene.register_pocket("jumpship"),
        planet   = eng.scene.register_pocket("planet"),
    }

    -- Reclaim eng.space auto-created white vehicle ceiling floodlights so cabins stay shady & total persist lights <= 15/16!
    S.veh_lights = {}
    local eng_veh = {
        scene = eng.scene, physics = eng.physics, portal = eng.portal, math = eng.math, asset = eng.asset,
        render = { add_light = function(d) local id = eng.render.add_light(d); S.veh_lights[#S.veh_lights + 1] = id; return id end },
    }
    local mat_ship   = { tex = S.texs.ship_trim, normal_tex = S.texs.ship_trim_n, color = { 0.92, 0.94, 0.98, 1.0 }, metallic = 0.54, roughness = 0.34, cast_shadow = true }
    local mat_ship_m = { tex = S.texs.ship_trim, normal_tex = S.texs.ship_trim_n, color = { 0.88, 0.90, 0.94, 1.0 }, metallic = 0.88, roughness = 0.22, cast_shadow = true }
    local mat_deck   = { tex = S.texs.bar_floor, normal_tex = S.texs.bar_floor_n, color = { 0.34, 0.38, 0.44, 1.0 }, metallic = 0.42, roughness = 0.46, wetness = 0.26 }
    local mat_cp_int = { tex = S.texs.cockpit_trim, normal_tex = S.texs.cockpit_trim_n, color = { 0.72, 0.76, 0.82, 1.0 }, metallic = 0.52, roughness = 0.34, cast_shadow = true }
    local mat_cp_m   = { tex = S.texs.cockpit_trim, normal_tex = S.texs.cockpit_trim_n, color = { 0.88, 0.90, 0.94, 1.0 }, metallic = 0.86, roughness = 0.22 }
    local mat_crt_cy = { tex = S.texs.cockpit_trim, color = { 0.55, 0.88, 0.95, 1.0 }, emissive = { 0.09, 0.28, 0.34 }, roughness = 0.14 }
    local mat_crt_am = { tex = S.texs.cockpit_trim, color = { 0.95, 0.72, 0.35, 1.0 }, emissive = { 0.30, 0.16, 0.05 }, roughness = 0.14 }
    local mat_g_cyan = { color = { 0.22, 0.96, 1.0, 1.0 }, emissive = { 0.30, 1.95, 2.35 }, roughness = 0.10 }
    local mat_g_amb  = { color = { 1.0, 0.72, 0.20, 1.0 }, emissive = { 2.10, 1.15, 0.22 }, roughness = 0.10 }
    local mat_g_red  = { color = { 1.0, 0.24, 0.12, 1.0 }, emissive = { 2.40, 0.35, 0.14 }, roughness = 0.10 }

    -- POCKET 0: Orbital Space (Heavy Metal Station Drum, Colossal Jumpship + Cyan K-F Ring, Jagged Debris & Iron Dart Shuttle!)
    eng.render.set_sky_fx({
        pocket = S.pk.orbital, reset = true,
        zenith = { 0.01, 0.02, 0.05 }, horizon = { 0.02, 0.03, 0.08 }, ground = { 0.01, 0.01, 0.03 },
        sun_dir = { -0.45, -0.55, -0.70 }, sun_color = { 0.95, 0.85, 0.72 }, sun_size = 0.04, sun_glow = 0.75,
        stars = 1.0, star_scale = 175.0,
    })
    S.orb_sun_light = eng.render.add_light({ type = "dir", pocket = S.pk.orbital, dir = { -0.45, -0.55, -0.70 }, color = { 1.15, 1.05, 0.94 }, shadow = true })
    S.orb_mats = {
        ship = mat_ship, ship_m = mat_ship_m, cyan = mat_g_cyan, amb = mat_g_amb, red = mat_g_red,
        gate_ok = { color = { 0.32, 1.0, 0.54, 1.0 }, emissive = { 0.45, 2.35, 0.95 }, roughness = 0.10 },
        ring    = { tex = S.texs.ship_trim, color = { 1.18, 0.94, 0.56, 1.0 }, roughness = 0.60 },
        streak  = { color = { 0.72, 0.96, 1.0, 1.0 }, emissive = { 1.4, 2.35, 3.0 }, roughness = 0.08 },
    }
    S.orb_mat_gate_cy = mat_g_cyan
    S.orb_mat_gate_ok = S.orb_mats.gate_ok
    S.orb_ents, S.orb_gates, S.orb_mines, S.orb_debris, S.orb_freighters, S.orb_streaks = {}, {}, {}, {}, {}, {}

    -- Enlarged Golden-Ochre Ringed Gas Giant dominating the upper-left orbital sky
    S.orb_planet_ent = eng.scene.spawn("orb_planet_backdrop")
    eng.scene.set_pocket(S.orb_planet_ent, S.pk.orbital)
    eng.scene.set_pos(S.orb_planet_ent, -46.0, 34.0, -230.0)
    eng.scene.set_scale(S.orb_planet_ent, 1.85, 1.85, 1.85)
    eng.scene.set_mesh(S.orb_planet_ent, eng.procgen.planet(42, 42.0, 8, 0.0), { color = { 0.86, 0.64, 0.34, 1.0 }, roughness = 0.74 })

    -- Steerable Heavy Metal Orbital Shuttle ("IRON DART" — Multi-Material Exterior + Walkable Shady Flight Deck!)
    local sh_hull = eng.scene.spawn("coreunit_shuttle")
    eng.scene.set_pocket(sh_hull, S.pk.orbital)
    eng.scene.set_pos(sh_hull, 0.0, 1.5, 212.0)
    spawn_mesh(S.pk.orbital, sh_hull, "shuttle_body", { 0.0, 0.0, 0.0 }, { 1.12, 1.12, 1.12 }, nil, S.meshes.shuttle, mat_ship, false)
    if S.meshes.shuttle_m then spawn_mesh(S.pk.orbital, sh_hull, "shuttle_m", { 0.0, 0.0, 0.0 }, { 1.12, 1.12, 1.12 }, nil, S.meshes.shuttle_m, mat_ship_m, false) end
    if S.meshes.shuttle_g then spawn_mesh(S.pk.orbital, sh_hull, "shuttle_g", { 0.0, 0.0, 0.0 }, { 1.12, 1.12, 1.12 }, nil, S.meshes.shuttle_g, mat_g_amb, false) end
    if S.meshes.shuttle_thruster_g then spawn_mesh(S.pk.orbital, sh_hull, "shuttle_tg", { 0.0, 0.0, 0.0 }, { 1.12, 1.12, 1.12 }, nil, S.meshes.shuttle_thruster_g, mat_g_cyan, false) end
    S.shuttle = eng.space.create_steerable_vehicle(eng_veh, sh_hull, {
        pocket = "shuttle",
        interior_size = { 7.5, 3.6, 10.5 },
        door_size = { 1.8, 2.3 },
        hatch_local_pos = { 0.0, 0.9, 3.6 },
        windshield_local_pos = { 0.0, 1.48, -3.45 },
        windshield_size = { 4.8, 2.0 },
        side_windows = true,
        side_window_offset = { 2.08, 0.55, 0.2 },
        side_window_size = { 2.4, 1.4 },
        stations = { { name = "helm", pos = { 0.0, 0.0, -3.4 }, color = { 0.06, 0.07, 0.09, 1.0 } } },
        wall_color = { 0.06, 0.07, 0.09, 1.0 },
        deck_color = { 0.05, 0.06, 0.08, 1.0 },
        max_speed = 20.0, max_turn_deg = 56.0, accel = 28.0, inertial_sway = 0.14,
        mesh_id = bm,
    })
    S.pk.shuttle = S.shuttle.pocket_id
    set_dark_indoor_sky(S.pk.shuttle)
    if S.shuttle.stations and S.shuttle.stations[1] then eng.scene.set_pos(S.shuttle.stations[1].ent, 0.0, -80.0, 0.0) end
    spawn_box(S.pk.shuttle, nil, "sh_deck_plate", { 0.0, 0.01, 0.0 }, { 7.2, 0.04, 10.2 }, bm, mat_deck, false)
    if S.meshes.shuttle_ribs then
        spawn_mesh(S.pk.shuttle, nil, "sh_ribs",   { 0.0, 0.0, 0.0 }, { 1.0, 1.0, 1.0 }, nil, S.meshes.shuttle_ribs, mat_cp_int, false)
        spawn_mesh(S.pk.shuttle, nil, "sh_ribs_m", { 0.0, 0.0, 0.0 }, { 1.0, 1.0, 1.0 }, nil, S.meshes.shuttle_ribs_m, mat_cp_m, false)
    end
    if S.meshes.shuttle_win_frame then spawn_mesh(S.pk.shuttle, nil, "sh_wframe", { 0.0, 0.0, 0.0 }, { 1.0, 1.0, 1.0 }, nil, S.meshes.shuttle_win_frame, mat_cp_int, false) end
    if S.meshes.shuttle_helm then
        spawn_mesh(S.pk.shuttle, nil, "sh_helm",   { 0.0, 0.0, 0.0 }, { 1.0, 1.0, 1.0 }, nil, S.meshes.shuttle_helm, mat_cp_int, false)
        spawn_mesh(S.pk.shuttle, nil, "sh_helm_m", { 0.0, 0.0, 0.0 }, { 1.0, 1.0, 1.0 }, nil, S.meshes.shuttle_helm_m, mat_cp_m, false)
        spawn_mesh(S.pk.shuttle, nil, "sh_helm_g", { 0.0, 0.0, 0.0 }, { 1.0, 1.0, 1.0 }, nil, S.meshes.shuttle_helm_g, mat_crt_cy, false)
    end
    if S.meshes.shuttle_props then
        spawn_mesh(S.pk.shuttle, nil, "sh_props",   { 0.0, 0.0, 0.0 }, { 1.0, 1.0, 1.0 }, nil, S.meshes.shuttle_props, mat_ship, false)
        spawn_mesh(S.pk.shuttle, nil, "sh_props_m", { 0.0, 0.0, 0.0 }, { 1.0, 1.0, 1.0 }, nil, S.meshes.shuttle_props_m, mat_cp_m, false)
    end
    S.sh_yoke = S.meshes.cp_yoke and spawn_mesh(S.pk.shuttle, nil, "sh_yoke", { 0.0, 0.90, -3.96 }, { 0.90, 0.90, 0.90 }, nil, S.meshes.cp_yoke, mat_cp_m, false) or nil
    S.sh_lever = S.meshes.cp_lever and spawn_mesh(S.pk.shuttle, nil, "sh_lever", { 0.92, 1.06, -4.16 }, { 0.85, 0.85, 0.85 }, nil, S.meshes.cp_lever, mat_cp_m, false) or nil
    S.shuttle_dock = "station" -- "station" or "jumpship"

    -- POCKET 1: "The Rusty Reactor" Heavy Metal Shady Noir Space Dive Bar (Lit ONLY by Neons, Holo & Table Spotlights!)
    local mat_bar = { tex = S.texs.bar_trim, normal_tex = S.texs.bar_trim_n, color = { 0.86, 0.80, 0.76, 1.0 }, metallic = 0.24, roughness = 0.40, cast_shadow = true }
    local mat_bar_wet = { tex = S.texs.bar_trim, normal_tex = S.texs.bar_trim_n, color = { 0.88, 0.82, 0.78, 1.0 }, metallic = 0.22, roughness = 0.34, wetness = 0.48, cast_shadow = true }
    local mat_bar_m = { tex = S.texs.bar_trim, normal_tex = S.texs.bar_trim_n, color = { 0.92, 0.88, 0.82, 1.0 }, metallic = 0.88, roughness = 0.20, cast_shadow = true }
    local mat_rib = { tex = S.texs.bar_trim, normal_tex = S.texs.bar_trim_n, color = { 0.36, 0.34, 0.38, 1.0 }, metallic = 0.42, roughness = 0.56 }
    local mat_cockpit = { tex = S.texs.cockpit_trim, normal_tex = S.texs.cockpit_trim_n, color = { 0.68, 0.72, 0.76, 1.0 }, metallic = 0.48, roughness = 0.36, cast_shadow = true }
    build_room_shell(S.pk.station, "station", 22.0, 5.8, 22.0, { 0.34, 0.36, 0.42, 1.0 }, { 0.14, 0.13, 0.16, 1.0 },
        S.texs.bar_floor, S.texs.bar_floor, S.texs.bar_floor_n, S.texs.bar_floor_n, 0.34)
    -- Heavy Metal riveted bulkhead ribs + exposed brass pipes + hanging iron chains + 2 rotating exhaust fans
    for _, rz in ipairs({ -8.0, -2.5, 3.0, 8.5 }) do
        spawn_mesh(S.pk.station, nil, "st_rib_" .. tostring(rz), { 0.0, 0.0, rz }, { 1.0, 1.0, 1.0 }, nil, S.meshes.rib_arch, mat_rib, false)
        if S.meshes.rib_arch_m then
            spawn_mesh(S.pk.station, nil, "st_ribm_" .. tostring(rz), { 0.0, 0.0, rz }, { 1.0, 1.0, 1.0 }, nil, S.meshes.rib_arch_m, mat_bar_m, false)
        end
    end
    S.bar_fans = {
        spawn_mesh(S.pk.station, nil, "st_fan_l", { -3.2, 5.15, -2.5 }, { 1.0, 1.0, 1.0 }, nil, S.meshes.fan, mat_rib, false),
        spawn_mesh(S.pk.station, nil, "st_fan_r", {  2.2, 5.15,  2.8 }, { 1.0, 1.0, 1.0 }, nil, S.meshes.fan, mat_rib, false),
    }
    -- 45-degree Chamfered Heavy Metal L-Bar Counter (wet mahogany top, brass footrail, neon under-lip & Uranium Reactor Beer Tap!)
    spawn_mesh(S.pk.station, nil, "st_bar_counter", { 0.0, 0.0, 0.0 }, { 1.0, 1.0, 1.0 }, nil, S.meshes.bar_counter, mat_bar_wet, false)
    if S.meshes.bar_counter_m then spawn_mesh(S.pk.station, nil, "st_bar_m", { 0.0, 0.0, 0.0 }, { 1.0, 1.0, 1.0 }, nil, S.meshes.bar_counter_m, mat_bar_m, false) end
    if S.meshes.bar_counter_g then
        spawn_mesh(S.pk.station, nil, "st_bar_g", { 0.0, 0.0, 0.0 }, { 1.0, 1.0, 1.0 }, nil, S.meshes.bar_counter_g,
            { color = { 1.0, 0.68, 0.18, 1.0 }, emissive = { 2.0, 1.10, 0.20 }, roughness = 0.08 }, false)
    end
    -- Electric cyan neon accent strip under the 45-degree corner lip!
    spawn_mesh(S.pk.station, nil, "st_neon_corner", { 3.32, 0.98, -3.10 }, { 1.15, 0.06, 0.06 }, { 0.0, -45.0, 0.0 }, bm,
        { color = { 0.18, 0.96, 1.0, 1.0 }, emissive = { 0.25, 2.10, 2.50 }, roughness = 0.08 }, false)
    if S.meshes.bar_reactor_tap_g then
        spawn_mesh(S.pk.station, nil, "st_reactor_tap", { 0.0, 0.0, 0.0 }, { 1.0, 1.0, 1.0 }, nil, S.meshes.bar_reactor_tap_g,
            { color = { 0.22, 1.0, 0.36, 1.0 }, emissive = { 0.30, 2.50, 0.55 }, roughness = 0.08 }, false)
    end
    -- Invisible physics-only L-bar colliders (zero ugly boxes poking out!)
    spawn_collider(S.pk.station, "st_bar_col_a", { 3.20, 0.55, -7.00 }, { 1.25, 1.1, 6.0 })
    spawn_collider(S.pk.station, "st_bar_col_b", { 7.35, 0.55, -2.95 }, { 6.0, 1.1, 1.25 })
    -- 5 Faceted Swivel Barstools + Glowing Fusion-Ale Mugs on Counter
    local stool_pts = { { 1.95, -8.2 }, { 1.95, -6.1 }, { 2.55, -2.55 }, { 5.00, -1.75 }, { 7.20, -1.75 } }
    for si = 1, #stool_pts do
        spawn_mesh(S.pk.station, nil, "st_stool_" .. si, { stool_pts[si][1], 0.0, stool_pts[si][2] }, { 1.0, 1.0, 1.0 }, nil, S.meshes.barstool, mat_bar, false)
        if S.meshes.barstool_m then
            spawn_mesh(S.pk.station, nil, "st_stoolm_" .. si, { stool_pts[si][1], 0.0, stool_pts[si][2] }, { 1.0, 1.0, 1.0 }, nil, S.meshes.barstool_m, mat_bar_m, false)
        end
    end
    for mi, mp in ipairs({ { 2.82, 1.12, -8.15 }, { 7.15, 1.12, -2.58 }, { -8.05, 0.86, 0.25 }, { -8.05, 0.86, 4.05 } }) do
        if S.meshes.bar_mug then
            spawn_mesh(S.pk.station, nil, "st_mug_" .. mi, mp, { 1.0, 1.0, 1.0 }, nil, S.meshes.bar_mug, mat_bar_m, false)
            spawn_mesh(S.pk.station, nil, "st_mugg_" .. mi, mp, { 1.0, 1.0, 1.0 }, nil, S.meshes.bar_mug_g,
                { color = (mi == 4) and { 0.22, 1.0, 0.62, 1.0 } or { 1.0, 0.78, 0.22, 1.0 },
                  emissive = (mi == 4) and { 0.25, 1.55, 0.85 } or { 1.40, 0.90, 0.20 }, roughness = 0.12 }, false)
        end
    end
    -- 3-Tier Backlit Glowing Liquor Shelves (9 bottle clusters + colorful neon strips!) & Mounted Mech Skull Trophy
    for sy_i, sy in ipairs({ 1.48, 2.15, 2.82 }) do
        spawn_box(S.pk.station, nil, "st_shelf_" .. sy_i, { 6.8, sy, -10.32 }, { 5.4, 0.08, 0.56 }, bm, mat_bar_m, false)
    end
    spawn_box(S.pk.station, nil, "st_neon_bar_mag", { 6.8, 3.05, -10.56 }, { 5.2, 0.07, 0.07 }, bm, { color = { 1.0, 0.16, 0.68, 1.0 }, emissive = { 2.6, 0.30, 1.45 } }, false)
    spawn_box(S.pk.station, nil, "st_neon_bar_cyn", { 6.8, 2.38, -10.56 }, { 5.2, 0.07, 0.07 }, bm, { color = { 0.18, 0.96, 1.0, 1.0 }, emissive = { 0.25, 2.2, 2.6 } }, false)
    spawn_box(S.pk.station, nil, "st_neon_bar_amb", { 6.8, 1.72, -10.56 }, { 5.2, 0.07, 0.07 }, bm, { color = { 1.0, 0.68, 0.18, 1.0 }, emissive = { 2.2, 1.2, 0.20 } }, false)
    local btl_mats = {
        eng.fx.material("emerald", { emissive = { 0.12, 1.05, 0.42 } }),
        eng.fx.material("ruby",    { emissive = { 1.25, 0.14, 0.28 } }),
        eng.fx.material("gold",    { emissive = { 1.15, 0.78, 0.12 } }),
        eng.fx.material("crystal", { emissive = { 0.26, 0.92, 1.25 } }),
    }
    for row = 1, 3 do
        local by = ({ 1.52, 2.19, 2.86 })[row]
        for col = 1, 3 do
            local bx = 4.9 + (col - 1) * 1.9
            spawn_mesh(S.pk.station, nil, "st_btl_" .. row .. "_" .. col, { bx, by, -10.22 }, { 1.0, 1.0, 1.0 }, nil,
                S.meshes.bottles, btl_mats[((row + col) % 4) + 1], false)
        end
    end
    if S.meshes.bar_trophy then
        spawn_mesh(S.pk.station, nil, "st_trophy", { 2.55, 3.25, -10.65 }, { 1.0, 1.0, 1.0 }, nil, S.meshes.bar_trophy,
            { tex = S.texs.hulls.CORP, normal_tex = S.texs.hulls_n and S.texs.hulls_n.CORP, color = { 0.85, 0.85, 0.88, 1.0 }, metallic = 0.55, roughness = 0.38 }, false)
        spawn_mesh(S.pk.station, nil, "st_trophy_g", { 2.55, 3.25, -10.65 }, { 1.0, 1.0, 1.0 }, nil, S.meshes.bar_trophy_g,
            { color = { 1.0, 0.18, 0.16, 1.0 }, emissive = { 2.6, 0.24, 0.18 }, roughness = 0.08 }, false)
    end
    -- Bolted Steel & Tufted Oxblood Leather Diner Booths along Left Wall + Tight Downward Pendant Spotlights
    for di, dz in ipairs({ 0.4, 4.2, 8.0 }) do
        spawn_mesh(S.pk.station, nil, "st_booth_" .. di, { -8.1, 0.0, dz }, { 1.0, 1.0, 1.0 }, nil, S.meshes.booth, mat_bar, false)
        if S.meshes.booth_m then spawn_mesh(S.pk.station, nil, "st_boothm_" .. di, { -8.1, 0.0, dz }, { 1.0, 1.0, 1.0 }, nil, S.meshes.booth_m, mat_bar_m, false) end
        spawn_pendant_lamp(S.pk.station, "st_lamp_b" .. di, -7.8, 3.65, dz, 5.8, { 2.6, 1.45, 0.55 })
    end
    spawn_pendant_lamp(S.pk.station, "st_lamp_fixer", -0.3, 3.72, -6.2, 5.8, { 2.9, 1.85, 0.65 })
    spawn_pendant_lamp(S.pk.station, "st_lamp_bar",    3.5, 3.72, -4.8, 5.8, { 2.8, 1.70, 0.62 })
    spawn_pendant_lamp(S.pk.station, "st_lamp_bar2",   5.2, 3.72, -2.0, 5.8, { 2.6, 1.55, 0.58 })
    -- Heavy Metal CRT Arcade Cabinet (Front-Left) + Pitch-Dark Steel Neon Sign Boards Framed by Glowing 3D Neon Tubes!
    spawn_mesh(S.pk.station, nil, "st_arcade_cab", { -9.4, 0.0, -7.8 }, { 1.0, 1.0, 1.0 }, nil, S.meshes.bar_arcade or bm, mat_cockpit, false)
    if S.meshes.bar_arcade_g then
        spawn_mesh(S.pk.station, nil, "st_arcade_crt", { -9.4, 0.0, -7.8 }, { 1.0, 1.0, 1.0 }, nil, S.meshes.bar_arcade_g,
            { color = { 0.24, 0.96, 1.0, 1.0 }, emissive = { 0.35, 1.75, 1.95 }, roughness = 0.10 }, false)
    end
    spawn_collider(S.pk.station, "st_arcade_col", { -9.4, 1.05, -7.8 }, { 1.1, 2.1, 1.1 })
    spawn_box(S.pk.station, nil, "st_jens_sign", { -0.4, 3.95, -10.55 }, { 5.2, 1.95, 0.16 }, bm,
        { tex = S.texs.neon_jens, color = { 1.55, 1.55, 1.55, 1.0 }, roughness = 0.24 }, false)
    spawn_box(S.pk.station, nil, "st_jens_ntop", { -0.4, 4.94, -10.44 }, { 5.26, 0.07, 0.07 }, bm, { color = { 1.0, 0.18, 0.70, 1.0 }, emissive = { 2.8, 0.28, 1.65 } }, false)
    spawn_box(S.pk.station, nil, "st_jens_nbot", { -0.4, 2.96, -10.44 }, { 5.26, 0.07, 0.07 }, bm, { color = { 0.18, 0.96, 1.0, 1.0 }, emissive = { 0.24, 2.20, 2.70 } }, false)
    spawn_box(S.pk.station, nil, "st_nonuke_sign", { 6.6, 4.10, -10.55 }, { 4.2, 1.60, 0.16 }, bm,
        { tex = S.texs.neon_nonukes, color = { 1.55, 1.55, 1.55, 1.0 }, roughness = 0.24 }, false)
    spawn_box(S.pk.station, nil, "st_nonuke_ntop", { 6.6, 4.92, -10.44 }, { 4.26, 0.07, 0.07 }, bm, { color = { 1.0, 0.26, 0.14, 1.0 }, emissive = { 2.8, 0.45, 0.16 } }, false)
    spawn_box(S.pk.station, nil, "st_nonuke_nbot", { 6.6, 3.28, -10.44 }, { 4.26, 0.07, 0.07 }, bm, { color = { 1.0, 0.48, 0.14, 1.0 }, emissive = { 2.4, 0.85, 0.16 } }, false)
    -- Vex's Open-Front Shady Fixer Contact Booth + Glowing Holo-Planet Contract Dossier & Ashtray (Center-Front)
    spawn_mesh(S.pk.station, nil, "st_contact_desk", { -0.3, 0.0, -6.4 }, { 1.05, 1.0, 0.95 }, nil, S.meshes.fixer_booth or S.meshes.booth, mat_bar, false)
    if S.meshes.fixer_booth_m then spawn_mesh(S.pk.station, nil, "st_contact_deskm", { -0.3, 0.0, -6.4 }, { 1.05, 1.0, 0.95 }, nil, S.meshes.fixer_booth_m, mat_bar_m, false) end
    spawn_collider(S.pk.station, "st_contact_col", { -0.3, 0.5, -6.4 }, { 2.3, 1.0, 1.35 })
    if S.meshes.bar_fixer_holo then
        spawn_mesh(S.pk.station, nil, "st_fixer_holo", { -0.3, 0.86, -6.4 }, { 1.0, 1.0, 1.0 }, nil, S.meshes.bar_fixer_holo, mat_bar_m, false)
        spawn_mesh(S.pk.station, nil, "st_fixer_holog", { -0.3, 0.86, -6.4 }, { 1.0, 1.0, 1.0 }, nil, S.meshes.bar_fixer_holo_g,
            { color = { 0.24, 0.96, 1.0, 1.0 }, emissive = { 0.32, 1.55, 1.85 }, roughness = 0.10 }, false)
    end
    S.bar_fixer_planet = spawn_mesh(S.pk.station, nil, "st_fixer_planet", { -0.3, 1.16, -6.32 }, { 0.20, 0.20, 0.20 }, nil, sm,
        { color = { 0.30, 0.95, 1.0, 1.0 }, emissive = { 0.30, 1.15, 1.40 }, roughness = 0.14 }, false)
    -- BLOODMAKER's Heavy Metal Mech Refit Workbench + Rotating Cyan Mech Hologram (Front-Left)
    spawn_mesh(S.pk.station, nil, "st_repair_kiosk", { -7.4, 0.0, -4.2 }, { 1.0, 1.0, 1.0 }, nil, S.meshes.bar_refit or bm, mat_bar, false)
    if S.meshes.bar_refit_m then spawn_mesh(S.pk.station, nil, "st_repair_m", { -7.4, 0.0, -4.2 }, { 1.0, 1.0, 1.0 }, nil, S.meshes.bar_refit_m, mat_bar_m, false) end
    if S.meshes.bar_refit_g then
        spawn_mesh(S.pk.station, nil, "st_repair_g", { -7.4, 0.0, -4.2 }, { 1.0, 1.0, 1.0 }, nil, S.meshes.bar_refit_g,
            { color = { 0.24, 0.96, 1.0, 1.0 }, emissive = { 0.35, 1.85, 2.15 }, roughness = 0.08 }, false)
    end
    spawn_collider(S.pk.station, "st_repair_col", { -7.5, 0.9, -4.2 }, { 1.3, 1.8, 2.8 })
    S.bar_refit_holo = spawn_mesh(S.pk.station, nil, "st_refit_holo", { -7.48, 1.52, -2.15 }, { 0.14, 0.14, 0.14 }, nil, S.meshes.torsos.XRAY,
        { color = { 0.24, 0.96, 1.0, 0.85 }, emissive = { 0.30, 1.45, 1.80 }, roughness = 0.10 }, false)
    -- Bolted Heavy Metal Circular Iris Airlock (Right Wall -> Orbital Shuttle)
    spawn_mesh(S.pk.station, nil, "st_airlock_iris", { 10.4, 0.0, 0.0 }, { 1.0, 1.0, 1.0 }, nil, S.meshes.iris, mat_cockpit, false)
    if S.meshes.iris_m then spawn_mesh(S.pk.station, nil, "st_airlock_m", { 10.4, 0.0, 0.0 }, { 1.0, 1.0, 1.0 }, nil, S.meshes.iris_m, mat_bar_m, false) end
    if S.meshes.iris_g then
        spawn_mesh(S.pk.station, nil, "st_airlock_g", { 10.4, 0.0, 0.0 }, { 1.0, 1.0, 1.0 }, nil, S.meshes.iris_g,
            { color = { 0.24, 0.96, 1.0, 1.0 }, emissive = { 0.35, 1.85, 2.15 }, roughness = 0.08 }, false)
    end
    -- Seven Articulated Multi-Material Heavy Metal Bar Characters (Bitchin' Jensy, Vex, & all 5 CoreUnit Pilots!)
    S.bar_npcs = {
        jensy = spawn_bar_npc(S.pk.station, BAR_NPC_SPECS.jensy),
        vex   = spawn_bar_npc(S.pk.station, BAR_NPC_SPECS.vex),
        crew  = {},
    }
    for ci = 1, 5 do
        S.bar_npcs.crew[ci] = spawn_bar_npc(S.pk.station, BAR_NPC_SPECS.crew[ci])
    end
    sync_station_crew()

    -- Shared Carrier & Dropship PBR Materials (reused by clustered Jumpship streaming & Dropship bay streaming!)
    S.js_mats = {
        ship = mat_ship, ship_m = mat_ship_m, deck = mat_deck,
        cp_int = mat_cp_int, cp_m = mat_cp_m, crt_cy = mat_crt_cy, crt_am = mat_crt_am,
        cyan = mat_g_cyan, amb = mat_g_amb, red = mat_g_red,
        em   = { color = { 0.22, 1.0, 0.56, 1.0 }, emissive = { 0.30, 2.35, 1.05 }, roughness = 0.10 },
        pool = { color = { 0.14, 0.96, 0.92, 1.0 }, emissive = { 0.22, 1.85, 1.95 }, roughness = 0.08, wetness = 0.9 },
        mag  = { color = { 1.0, 0.22, 0.74, 1.0 }, emissive = { 2.4, 0.35, 1.75 }, roughness = 0.10 },
        bar  = mat_bar, bar_m = mat_bar_m, rib = mat_rib, cockpit = mat_cockpit,
        wall = { tex = S.texs.bar_floor, normal_tex = S.texs.bar_floor_n, color = { 0.16, 0.18, 0.23, 1.0 }, metallic = 0.26, roughness = 0.68 },
        ceil = { color = { 0.08, 0.09, 0.12, 1.0 }, roughness = 0.90 },
        dark = { color = { 0.01, 0.012, 0.02, 1.0 }, roughness = 0.95 },
        haz  = { color = { 0.92, 0.72, 0.14, 1.0 }, roughness = 0.42 },
    }

    -- POCKET 3: Full-Hull 9-Room CoreUnit Command Carrier (142m Bow +46 to Stern -96; permanent physics colliders, streamed visuals!)
    set_dark_indoor_sky(S.pk.jumpship)
    S.js_floor_specs = {
        -- Floors & ceilings covering all 9 disjoint hull compartments cleanly with zero overlap
        { {   0.0, -0.25,  35.0 }, { 22.0, 0.5, 22.0 }, "deck" }, -- 1. Bow Shuttle Hangar floor
        { {   0.0,  9.75,  35.0 }, { 22.0, 0.5, 22.0 }, "ceil" },
        { { -17.5, -0.25,  17.5 }, { 13.0, 0.5, 13.0 }, "deck" }, -- 2. Observation Room floor
        { { -17.5,  6.75,  17.5 }, { 13.0, 0.5, 13.0 }, "ceil" },
        { {   0.0, -0.25,  13.0 }, { 22.0, 0.5, 22.0 }, "deck" }, -- 3. Command Bridge floor
        { {   0.0,  8.25,  13.0 }, { 22.0, 0.5, 22.0 }, "ceil" },
        { { -13.2, -0.25,   6.4 }, {  4.6, 0.5,  8.2 }, "deck" }, -- 4a. Hab Entry Vestibule
        { { -13.2,  4.85,   6.4 }, {  4.6, 0.5,  8.2 }, "ceil" },
        { { -23.7, -0.25,  -2.8 }, { 16.8, 0.5, 26.6 }, "deck" }, -- 4b. Hab Corridor + 5 Pilot Cabins
        { { -23.7,  4.85,  -2.8 }, { 16.8, 0.5, 26.6 }, "ceil" },
        { { -21.2, -0.25, -22.0 }, { 11.8, 0.5, 12.2 }, "deck" }, -- 5. MERC-MUNCH Cantina
        { { -21.2,  5.45, -22.0 }, { 11.8, 0.5, 12.2 }, "ceil" },
        { {  22.0, -0.25,  13.2 }, { 22.0, 0.5, 21.8 }, "deck" }, -- 6. Starboard Leisure & Hydro-Pool
        { {  22.0,  6.45,  13.2 }, { 22.0, 0.5, 21.8 }, "ceil" },
        { {   0.0, -0.25, -13.0 }, { 30.0, 0.5, 30.0 }, "deck" }, -- 7. 18m Heavy Mech Bay
        { {   0.0, 18.25, -13.0 }, { 30.0, 0.5, 30.0 }, "ceil" },
        { {   0.0, -0.25, -51.0 }, { 44.0, 0.5, 46.0 }, "deck" }, -- 8. 38m Colossal Dropship Hangar
        { {   0.0, 38.25, -51.0 }, { 44.0, 0.5, 46.0 }, "ceil" },
        { {   0.0, -0.25, -85.0 }, { 30.0, 0.5, 22.0 }, "deck" }, -- 9. Stern K-F Engine Room
        { {   0.0, 18.25, -85.0 }, { 30.0, 0.5, 22.0 }, "ceil" },
    }
    -- Permanent physics-only floor slab + outer hull & archway partition wall specs (zero blocked doors!)
    spawn_collider(S.pk.jumpship, "js_floor_col", { 0.0, -0.25, -25.0 }, { 70.0, 0.5, 150.0 })
    S.js_wall_specs = {
        -- Bow Shuttle Hangar outer walls & z=+24 Bridge partition (clear bore x=-3.6..+3.6, y=0..5.4)
        { {   0.0,  4.75,  46.2 }, { 22.4,  9.5,  0.4 }, "dark" },
        { { -11.2,  4.75,  35.0 }, {  0.4,  9.5, 22.4 }, "wall" },
        { {  11.2,  4.75,  35.0 }, {  0.4,  9.5, 22.4 }, "wall" },
        { {  -7.4,  4.75,  24.0 }, {  7.6,  9.5,  0.6 }, "wall" },
        { {   7.4,  4.75,  24.0 }, {  7.6,  9.5,  0.6 }, "wall" },
        { {   0.0,  7.45,  24.0 }, {  7.2,  4.1,  0.6 }, "wall", false }, -- upper doorway header
        -- Observation Room north/south walls (west viewport is open visually with invisible collider!)
        { { -17.5,  3.25,  24.2 }, { 13.4,  6.5,  0.4 }, "wall" },
        { { -17.5,  3.25,  10.8 }, { 13.4,  6.5,  0.5 }, "wall" },
        -- Command Bridge port partition x=-11 (doors at z=14..21 Obs & z=3.2..9.8 Hab)
        { { -11.0,  4.00,  22.5 }, {  0.6,  8.0,  3.0 }, "wall" },
        { { -11.0,  4.00,  11.9 }, {  0.6,  8.0,  4.2 }, "wall" },
        { { -11.0,  4.00,   2.6 }, {  0.6,  8.0,  1.2 }, "wall" },
        { { -11.0,  6.70,  13.0 }, {  0.6,  2.6, 22.0 }, "wall", false },
        -- Command Bridge stbd partition x=+11 (door at z=8.0..15.0 Leisure/Pool)
        { {  11.0,  4.00,  19.5 }, {  0.6,  8.0,  9.0 }, "wall" },
        { {  11.0,  4.00,   5.0 }, {  0.6,  8.0,  6.0 }, "wall" },
        { {  11.0,  6.70,  11.5 }, {  0.6,  2.6,  7.0 }, "wall", false },
        -- Bridge -> 18m Mech Bay partition z=+2 (clear bore x=-3.6..+3.6, y=0..5.4)
        { {  -9.4,  9.00,   2.0 }, { 11.6, 18.0,  0.6 }, "wall" },
        { {   9.4,  9.00,   2.0 }, { 11.6, 18.0,  0.6 }, "wall" },
        { {   0.0, 11.70,   2.0 }, {  7.2, 12.6,  0.6 }, "wall", false },
        -- Port Hab-Corridor + 5 Private Pilot Cabins outer hull & cabin dividers
        { { -32.2,  2.30,  -2.8 }, {  0.4,  4.6, 26.8 }, "wall" },
        { { -28.0,  2.30,  10.6 }, {  8.4,  4.6,  0.4 }, "wall" },
        { { -13.2,  2.30,   2.2 }, {  4.6,  4.6,  0.4 }, "wall" },
        { { -28.2,  2.30,   5.0 }, {  7.6,  4.6,  0.28 }, "wall" }, -- XRAY | C6P divider
        { { -28.2,  2.30,   0.0 }, {  7.6,  4.6,  0.28 }, "wall" }, -- C6P | DRDOOM divider
        { { -28.2,  2.30,  -5.0 }, {  7.6,  4.6,  0.28 }, "wall" }, -- DRDOOM | BLOODMAKER divider
        { { -28.2,  2.30, -10.0 }, {  7.6,  4.6,  0.28 }, "wall" }, -- BLOODMAKER | FOENX divider
        { { -27.4,  2.30, -16.0 }, {  9.6,  4.6,  0.5 }, "wall" },  -- Hab -> Cantina left jamb (door x=-22.6..-16.8)
        { { -16.1,  2.30, -16.0 }, {  1.4,  4.6,  0.5 }, "wall" },  -- Hab -> Cantina right jamb
        -- MERC-MUNCH Cantina west & south walls
        { { -27.2,  2.60, -22.0 }, {  0.4,  5.2, 12.4 }, "wall" },
        { { -21.2,  2.60, -28.2 }, { 12.2,  5.2,  0.4 }, "wall" },
        -- Starboard Leisure Lounge & Hydro-Pool outer hull walls
        { {  22.0,  3.10,  24.2 }, { 22.4,  6.2,  0.4 }, "wall" },
        { {  22.0,  3.10,   2.2 }, { 22.4,  6.2,  0.4 }, "wall" },
        { {  33.2,  3.10,  13.2 }, {  0.4,  6.2, 22.4 }, "wall" },
        -- 18m Heavy Mech Bay flanks & z=-28 Giant 16m x 14m Mech-Transit Blast Gate partition (clear bore x=-7..+7, y=0..16!)
        { { -15.2,  9.00, -13.0 }, {  0.4, 18.0, 30.4 }, "wall" },
        { {  15.2,  9.00, -13.0 }, {  0.4, 18.0, 30.4 }, "wall" },
        { { -14.6, 19.00, -28.4 }, { 15.2, 38.0,  0.6 }, "wall" },
        { {  14.6, 19.00, -28.4 }, { 15.2, 38.0,  0.6 }, "wall" },
        { {   0.0, 27.00, -28.4 }, { 14.0, 22.0,  0.6 }, "wall", false },
        -- 38m Colossal Dropship Hangar flanks & z=-74 Engine Room partition (clear bore x=-3.6..+3.6, y=0..5.4)
        { { -22.2, 19.00, -51.0 }, {  0.4, 38.0, 46.4 }, "wall" },
        { {  22.2, 19.00, -51.0 }, {  0.4, 38.0, 46.4 }, "wall" },
        { { -12.9, 19.00, -74.0 }, { 18.6, 38.0,  0.8 }, "wall" },
        { {  12.9, 19.00, -74.0 }, { 18.6, 38.0,  0.8 }, "wall" },
        { {   0.0, 21.70, -74.0 }, {  7.2, 32.6,  0.8 }, "wall", false },
        -- Stern K-F Engine Room flanks & aft bulkhead
        { { -15.2,  9.00, -85.0 }, {  0.4, 18.0, 22.4 }, "wall" },
        { {  15.2,  9.00, -85.0 }, {  0.4, 18.0, 22.4 }, "wall" },
        { {   0.0,  9.00, -96.2 }, { 30.8, 18.0,  0.4 }, "wall" },
    }
    for i = 1, #S.js_wall_specs do
        local ws = S.js_wall_specs[i]
        if ws[4] ~= false then
            spawn_collider(S.pk.jumpship, "js_wcol_" .. i, ws[1], ws[2])
        end
    end
    -- Permanent prop colliders (Observation glass, Parked Shuttle hull, Orrery pedestal, Nav Console, Dropship belly & K-F Core!)
    spawn_collider(S.pk.jumpship, "js_obs_glass_col", { -23.2, 3.25,  17.5 }, {  0.8,  6.5, 13.0 })
    spawn_collider(S.pk.jumpship, "js_sh_hull_col",   {   0.0, 1.60,  38.5 }, {  6.0,  3.2,  7.0 })
    spawn_collider(S.pk.jumpship, "js_orr_col",       {   0.0, 0.70,  13.0 }, {  2.2,  1.4,  2.2 })
    spawn_collider(S.pk.jumpship, "js_nav_col",       {  -7.2, 0.65,  13.0 }, {  2.4,  1.3,  1.4 })
    spawn_collider(S.pk.jumpship, "js_ds_hull_col",   {   0.0, 8.00, -52.5 }, { 26.0, 16.0, 23.0 })
    spawn_collider(S.pk.jumpship, "js_kf_core_col",   {   0.0, 4.00, -85.0 }, {  9.6,  8.0,  9.6 })
    S.js_shell_ents, S.js_cluster_ents, S.js_mech_bay_mechs, S.holo_orbs = {}, {}, {}, {}
    S.js_cluster, S.js_zone, S.js_pool_quipped = nil, "shuttle_bay", false
    S.orrery_ent, S.js_kf_rings, S.js_ds_beacon, S.js_obs_planet = nil, nil, nil, nil

    -- POCKET 4: Monumental 3-Section Union Spheroid Dropship (34x20x36m: True 1.0x 14m Mechs + Aft Fusion Engine + Upper Re-Entry Bridge!)
    local ds_hull = eng.scene.spawn("coreunit_dropship")
    eng.scene.set_pocket(ds_hull, S.pk.planet)
    eng.scene.set_pos(ds_hull, 0.0, 32.0, 56.0)
    spawn_mesh(S.pk.planet, ds_hull, "ds_dome", { 0.0, 0.0, 0.0 }, { 1.75, 1.75, 1.75 }, nil, S.meshes.dropship, mat_ship, false)
    if S.meshes.dropship_m then spawn_mesh(S.pk.planet, ds_hull, "ds_dome_m", { 0.0, 0.0, 0.0 }, { 1.75, 1.75, 1.75 }, nil, S.meshes.dropship_m, mat_ship_m, false) end
    if S.meshes.dropship_g then spawn_mesh(S.pk.planet, ds_hull, "ds_dome_g", { 0.0, 0.0, 0.0 }, { 1.75, 1.75, 1.75 }, nil, S.meshes.dropship_g, mat_g_amb, false) end
    spawn_box(S.pk.planet, ds_hull, "ds_ramp", { 0.0, 0.25, -14.2 }, { 9.2, 0.45, 7.6 }, bm, mat_ship, false)
    S.dropship = eng.space.create_steerable_vehicle(eng_veh, ds_hull, {
        pocket = "dropship",
        interior_size = { 34.0, 20.0, 36.0 },
        door_size = { 8.0, 6.4 },
        hatch_local_pos = { 0.0, 3.2, -14.5 },
        windshield_y = 6.0,
        windshield_local_pos = { 0.0, 16.5, -14.5 },
        windshield_size = { 9.2, 3.4 },
        side_windows = true,
        side_window_offset = { 12.2, 11.5, 0.0 },
        side_window_size = { 4.8, 2.4 },
        stations = { { name = "helm", pos = { 0.0, 3.0, -15.4 }, color = { 0.06, 0.07, 0.09, 1.0 } } },
        wall_color = { 0.05, 0.06, 0.08, 1.0 },
        deck_color = { 0.04, 0.05, 0.07, 1.0 },
        max_speed = 14.0, max_turn_deg = 42.0, accel = 18.0, inertial_sway = 0.20,
        mesh_id = bm,
    })
    S.pk.dropship = S.dropship.pocket_id
    set_dark_indoor_sky(S.pk.dropship)
    if S.dropship.stations and S.dropship.stations[1] then eng.scene.set_pos(S.dropship.stations[1].ent, 0.0, -80.0, 0.0) end
    spawn_box(S.pk.dropship, nil, "ds_roof_full", { 0.0, 20.1, 0.0 }, { 34.4, 0.4, 36.4 }, bm, mat_deck, false)
    spawn_box(S.pk.dropship, nil, "ds_deck_plate", { 0.0, 0.01, 0.0 }, { 33.6, 0.04, 35.6 }, bm, mat_deck, false)
    for _, hx in ipairs({ -4.8, 4.8 }) do
        spawn_box(S.pk.dropship, nil, "ds_haz_" .. tostring(hx), { hx, 0.04, 2.5 }, { 0.55, 0.03, 28.0 }, bm, S.js_mats.haz, false)
    end
    for _, rz in ipairs({ -11.5, -3.5, 4.5, 12.5 }) do
        if S.meshes.ds_rib then
            spawn_mesh(S.pk.dropship, nil, "ds_rib_" .. tostring(rz),  { 0.0, 0.0, rz }, { 1.54, 1.66, 1.0 }, nil, S.meshes.ds_rib, mat_ship, false)
            spawn_mesh(S.pk.dropship, nil, "ds_ribm_" .. tostring(rz), { 0.0, 0.0, rz }, { 1.54, 1.66, 1.0 }, nil, S.meshes.ds_rib_m, mat_cp_m, false)
            spawn_mesh(S.pk.dropship, nil, "ds_ribg_" .. tostring(rz), { 0.0, 0.0, rz }, { 1.54, 1.66, 1.0 }, nil, S.meshes.ds_rib_g, mat_g_red, false)
        end
    end
    if S.meshes.ds_win_frame then spawn_mesh(S.pk.dropship, nil, "ds_wframe", { 0.0, 0.0, 0.0 }, { 1.0, 1.0, 1.0 }, nil, S.meshes.ds_win_frame, mat_cp_int, false) end
    if S.meshes.ds_bridge_ramp then spawn_mesh(S.pk.dropship, nil, "ds_bridge_ramp", { 0.0, 0.0, 0.0 }, { 1.0, 1.0, 1.0 }, nil, S.meshes.ds_bridge_ramp, mat_ship, false) end
    if S.meshes.ds_helm then
        spawn_mesh(S.pk.dropship, nil, "ds_helm",   { 0.0, 3.0, -15.4 }, { 1.0, 1.0, 1.0 }, nil, S.meshes.ds_helm, mat_cp_int, false)
        spawn_mesh(S.pk.dropship, nil, "ds_helm_m", { 0.0, 3.0, -15.4 }, { 1.0, 1.0, 1.0 }, nil, S.meshes.ds_helm_m, mat_cp_m, false)
        spawn_mesh(S.pk.dropship, nil, "ds_helm_g", { 0.0, 3.0, -15.4 }, { 1.0, 1.0, 1.0 }, nil, S.meshes.ds_helm_g, mat_crt_cy, false)
    end
    S.ds_lever = S.meshes.cp_lever and spawn_mesh(S.pk.dropship, nil, "ds_lever", { 0.0, 4.18, -15.6 }, { 1.15, 1.15, 1.15 }, nil, S.meshes.cp_lever, mat_cp_m, false) or nil
    -- Five Full-Scale 14m CoreUnit Mech Gantry Callsign Pads (bay mechs + Aft Fusion Engine stream via A.sync_dropship_visuals!)
    S.gantry_spots = {}
    local ds_slots = { { -11.2, -5.0 }, { -11.2, 2.0 }, { -11.2, 9.0 }, { 11.2, -2.0 }, { 11.2, 6.0 } }
    for i = 1, 5 do
        local gx, gz = ds_slots[i][1], ds_slots[i][2]
        local px = (gx < 0) and -6.8 or 6.8
        local c = S.data.crew[i]
        spawn_box(S.pk.dropship, nil, "gantry_pad_" .. i, { px, 0.12, gz }, { 2.8, 0.24, 3.0 }, bm,
            { tex = S.texs.plates[c.callsign], color = { 1, 1, 1, 1 }, roughness = 0.45 }, false)
        S.gantry_spots[i] = { crew_idx = i, x = px, z = gz, mx = gx, mz = gz, callsign = c.callsign }
    end
    S.ds_stream_ents, S.ds_bay_mechs = {}, {}

    -- POCKET 5: Five Bespoke Heavy Metal 1st-Person Cockpits (Shady Armored Cabs Lit by Chassis Instrument Glow!)
    S.pk.cockpit = eng.scene.register_pocket("mech_cockpit")
    build_room_shell(S.pk.cockpit, "cockpit", 4.4, 3.1, 4.4, { 0.05, 0.06, 0.08, 1.0 }, { 0.05, 0.06, 0.09, 1.0 }, S.texs.rivets)
    local cp_keys = { "XRAY", "C6P", "DRDOOM", "BLOODMAKER", "FOENX" }
    S.cp_rigs = {}
    S.cp_c6p_lamps = {}
    S.cp_drdoom_charm = nil
    for i = 1, 5 do
        local ck = cp_keys[i]
        local crig = CHASSIS_RIG[ck]
        local root = eng.scene.spawn("cp_rig_" .. ck)
        eng.scene.set_pocket(root, S.pk.cockpit)
        eng.scene.set_pos(root, 0.0, (i == 1) and 0.0 or -80.0, 0.0)
        local cpm = S.meshes.cockpits and S.meshes.cockpits[i]
        if cpm then
            local mat_a = {
                tex = S.texs.hulls[ck] or S.texs.cockpit_trim, normal_tex = S.texs.cockpit_trim_n,
                color = { 0.86, 0.88, 0.90, 1.0 }, metallic = (ck == "FOENX") and 0.22 or 0.44, roughness = (ck == "FOENX") and 0.26 or 0.42,
            }
            local mat_m = {
                tex = S.texs.cockpit_trim, normal_tex = S.texs.cockpit_trim_n,
                color = { 0.88, 0.90, 0.94, 1.0 }, metallic = 0.88, roughness = 0.20,
            }
            local mat_g = {
                tex = S.texs.cockpit_trim,
                color = { crig.gc[1] * 0.65, crig.gc[2] * 0.65, crig.gc[3] * 0.65, 1.0 },
                emissive = { crig.ge[1] * 0.28, crig.ge[2] * 0.28, crig.ge[3] * 0.28 },
                roughness = 0.14,
            }
            spawn_mesh(S.pk.cockpit, root, "cp_a_" .. ck, { 0.0, 0.0, 0.0 }, { 1.0, 1.0, 1.0 }, nil, cpm.a, mat_a, false)
            spawn_mesh(S.pk.cockpit, root, "cp_m_" .. ck, { 0.0, 0.0, 0.0 }, { 1.0, 1.0, 1.0 }, nil, cpm.m, mat_m, false)
            spawn_mesh(S.pk.cockpit, root, "cp_g_" .. ck, { 0.0, 0.0, 0.0 }, { 1.0, 1.0, 1.0 }, nil, cpm.g, mat_g, false)
        end
        if i == 2 then
            for k = 1, 4 do
                S.cp_c6p_lamps[k] = spawn_box(S.pk.cockpit, root, "cp_c6p_lamp_" .. k,
                    { -0.68 + (k - 1) * 0.45, 0.96, -1.62 }, { 0.09, 0.36, 0.09 }, cm,
                    { color = { 1.0, 0.16, 0.10, 1.0 }, emissive = { 1.4, 0.18, 0.10 }, roughness = 0.12 }, false)
            end
        elseif i == 3 and S.meshes.cp_charm then
            S.cp_drdoom_charm = spawn_mesh(S.pk.cockpit, root, "cp_drdoom_charm", { 0.42, 2.52, -1.52 }, { 1.0, 1.0, 1.0 }, nil,
                S.meshes.cp_charm, { color = { 0.92, 0.74, 0.24, 1.0 }, emissive = { 0.08, 0.28, 0.18 }, metallic = 0.85, roughness = 0.22 }, false)
        end
        S.cp_rigs[i] = root
    end
    local mat_cp_metal = { tex = S.texs.cockpit_trim, normal_tex = S.texs.cockpit_trim_n, color = { 0.86, 0.88, 0.92, 1.0 }, metallic = 0.82, roughness = 0.24 }
    S.cp_lever_ent = spawn_mesh(S.pk.cockpit, nil, "cp_lever", { -1.22, 0.92, -1.32 }, { 1.0, 1.0, 1.0 }, nil, S.meshes.cp_lever, mat_cp_metal, false)
    S.cp_yoke_ent = S.meshes.cp_yoke and spawn_mesh(S.pk.cockpit, nil, "cp_yoke", { 0.0, 0.46, -1.06 }, { 1.0, 1.0, 1.0 }, nil, S.meshes.cp_yoke, mat_cp_metal, false) or nil
    S.cp_sw_ents = {}
    S.cp_sw_leds = {}
    for k = 1, 3 do
        local sx = (k - 2) * 0.32
        if S.meshes.cp_sw then
            S.cp_sw_ents[k] = spawn_mesh(S.pk.cockpit, nil, "cp_sw_" .. k, { sx, 2.66, -1.48 }, { 1.0, 1.0, 1.0 }, { 32.0, 0.0, 0.0 }, S.meshes.cp_sw, mat_cp_metal, false)
        end
        S.cp_sw_leds[k] = spawn_mesh(S.pk.cockpit, nil, "cp_sw_led_" .. k, { sx, 2.58, -1.58 }, { 0.08, 0.08, 0.08 }, nil, sm,
            { color = { 1.0, 0.22, 0.16, 1.0 }, emissive = { 1.8, 0.24, 0.16 }, roughness = 0.12 }, false)
    end
    spawn_mesh(S.pk.cockpit, nil, "cp_nuke_btn", { 1.22, 1.04, -1.32 }, { 0.28, 0.16, 0.28 }, nil, sm,
        { color = { 1.0, 0.14, 0.10, 1.0 }, emissive = { 2.0, 0.22, 0.14 }, roughness = 0.15 }, false)
    S.cp_nuke_lid = spawn_box(S.pk.cockpit, nil, "cp_nuke_lid", { 1.22, 1.16, -1.46 }, { 0.44, 0.05, 0.44 }, bm,
        eng.fx.material("glass", { color = { 0.85, 0.96, 1.0, 0.42 } }), false)
    S.cp_win_int = eng.scene.spawn("cp_win_int")
    eng.scene.set_pocket(S.cp_win_int, S.pk.cockpit); eng.scene.set_pos(S.cp_win_int, 0.0, 1.78, -1.96)
    S.cp_win_ext = eng.scene.spawn("cp_win_ext")
    eng.scene.set_pocket(S.cp_win_ext, S.pk.planet); eng.scene.set_pos(S.cp_win_ext, 0.0, 10.6, 40.0)
    eng.scene.set_rot_deg(S.cp_win_ext, 0.0, 180.0, 0.0)
    S.cp_portal = eng.portal.link(S.cp_win_int, S.cp_win_ext, 3.2, 1.45, 1.0, false, true)
    S.cp_last_sw = -1
    S.cp_mist_acc = 0.0

    -- Stage-Pooled Single-Source Practical Lights (reuses S.veh_lights[1..2] -> 6 pt + 7 spot + 2 dir = 15 <= 16 persist_lights cap!)
    S.stage_pts = {}
    for i = 1, 6 do
        S.stage_pts[i] = (S.veh_lights and S.veh_lights[i]) or eng.render.add_light({ type = "point", pocket = S.pk.station, pos = { 0, -100, 0 }, color = { 0, 0, 0 }, range = 0.1 })
    end
    S.stage_spots = {}
    for i = 1, 7 do
        S.stage_spots[i] = eng.render.add_light({ type = "spot", pocket = S.pk.station, pos = { 0, -100, 0 }, dir = { 0, -1, 0 }, color = { 0, 0, 0 }, range = 0.1, cone = 0.84 })
    end

    -- Shared Particle Emitters (Planck Blackbody Fire, Soot Smoke, Sparks, Cockpit Coolant Mist & Dive-Bar FX)
    S.fx_fire = eng.fx.spawn(eng, "fire", 0, -50, 0, S.pk.planet, { rate = 0.0, size_start = 1.4, size_end = 2.6, life = 1.35, speed = 5.5, spread = 1.4 })
    S.fx_smoke = eng.fx.spawn(eng, "smoke", 0, -50, 0, S.pk.planet, { rate = 0.0, size_start = 1.8, size_end = 5.2, life = 2.60, speed = 3.2, spread = 1.6 })
    S.fx_sparks = eng.fx.spawn(eng, "sparks", 0, -50, 0, S.pk.planet, { rate = 0.0, size_start = 0.45, size_end = 0.12, life = 0.55, speed = 9.0, spread = 1.2 })
    S.fx_entry = eng.fx.spawn(eng, "fire", 0, 28, 46, S.pk.planet, { rate = 0.0, size_start = 1.2, size_end = 0.5, life = 0.5, speed = 10.0, spread = 1.2 })
    S.fx_cp_mist = eng.fx.spawn(eng, "smoke", -1.35, 1.35, -1.25, S.pk.cockpit, { rate = 0.0, size_start = 0.12, size_end = 0.34, life = 0.85, speed = 0.50, spread = 0.35 })
    S.fx_bar_smoke = eng.fx.spawn(eng, "smoke", -0.92, 0.94, -6.28, S.pk.station, { rate = 0.0, size_start = 0.08, size_end = 0.28, life = 1.50, speed = 0.36, spread = 0.14 })
    S.fx_bar_sparks = eng.fx.spawn(eng, "sparks", -7.25, 1.12, -4.20, S.pk.station, { rate = 0.0, size_start = 0.10, size_end = 0.03, life = 0.42, speed = 2.6, spread = 0.75 })
    S.fx_bar_steam = eng.fx.spawn(eng, "smoke", 9.95, 0.65, 1.35, S.pk.station, { rate = 0.0, size_start = 0.16, size_end = 0.48, life = 1.05, speed = 0.85, spread = 0.45 })
end

local JS_PILOT_CABINS = {
    { id = 1, cz =   7.5, callsign = "XRAY",       quip = "quips_cabin_xray",       gc = { 0.45, 0.78, 1.0, 1.0 }, ge = { 0.7, 1.4, 2.2 } },
    { id = 2, cz =   2.5, callsign = "C6P",        quip = "quips_cabin_c6p",        gc = { 1.0, 0.65, 0.16, 1.0 }, ge = { 2.2, 1.2, 0.25 } },
    { id = 3, cz =  -2.5, callsign = "DRDOOM",     quip = "quips_cabin_drdoom",     gc = { 0.22, 0.96, 1.0, 1.0 }, ge = { 0.3, 1.9, 2.2 } },
    { id = 4, cz =  -7.5, callsign = "BLOODMAKER", quip = "quips_cabin_bloodmaker", gc = { 1.0, 0.28, 0.18, 1.0 }, ge = { 2.3, 0.45, 0.25 } },
    { id = 5, cz = -12.5, callsign = "FOENX",      quip = "quips_cabin_foenx",      gc = { 0.22, 1.0, 0.60, 1.0 }, ge = { 0.3, 2.0, 1.1 } },
}
local JS_MECH_BAY_SLOTS = {
    { id = 1, mx = -10.8, mz =  -4.5, px = -6.5, pz =  -4.5, yaw = -90.0 },
    { id = 2, mx = -10.8, mz = -13.0, px = -6.5, pz = -13.0, yaw = -90.0 },
    { id = 3, mx = -10.8, mz = -21.5, px = -6.5, pz = -21.5, yaw = -90.0 },
    { id = 4, mx =  10.8, mz =  -9.0, px =  6.5, pz =  -9.0, yaw =  90.0 },
    { id = 5, mx =  10.8, mz = -19.0, px =  6.5, pz = -19.0, yaw =  90.0 },
}

function A.get_jumpship_zone(x, z)
    if z >= 24.0 then return "shuttle_bay" end
    if z <= -74.0 then return "engine_room" end
    if z <= -28.0 then return "dropship_bay" end
    if z <= 2.0 then
        if x < -15.2 then return (z <= -16.0) and "cantina" or "quarters" end
        return "mech_bay"
    end
    if x < -11.0 then return (z >= 10.8) and "observation" or "quarters" end
    if x > 11.0 then return "leisure_pool" end
    return "bridge"
end

function A.get_jumpship_cluster(zone)
    if zone == "quarters" or zone == "cantina" or zone == "leisure_pool" then return "hab" end
    if zone == "mech_bay" or zone == "dropship_bay" or zone == "engine_room" then return "ops" end
    return "bow"
end

local function rebuild_holomap()
    for i = 1, #(S.holo_orbs or {}) do eng.scene.despawn(S.holo_orbs[i]) end
    S.holo_orbs = {}
    if S.js_cluster ~= "bow" and S.js_cluster ~= "hab" then return end
    local planets = S.solar and S.solar.planets or {}
    for i = 1, #planets do
        local pl = planets[i]
        local ang = (i - 1) * (2.0 * math.pi / #planets)
        local rad = 1.6 + i * 0.45
        local e = spawn_box(S.pk.jumpship, nil, "holo_p_" .. i,
            { math.cos(ang) * rad, 2.35, 13.0 + math.sin(ang) * rad },
            { 0.34, 0.34, 0.34 }, S.meshes.sph,
            { color = pl.biome.ground, emissive = { pl.biome.ground[1] * 0.8, pl.biome.ground[2] * 0.8, pl.biome.ground[3] * 0.8 } }, false)
        S.holo_orbs[i] = e
    end
end

function A.sync_drop_visuals(want)
    if not want then
        for i = #(S.drop_ents or {}), 1, -1 do eng.scene.despawn(S.drop_ents[i]) end
        S.drop_ents, S.drop_clouds, S.drop_flak, S.drop_plasma = {}, {}, {}, nil
        if S.dropship and S.dropship.entity then eng.scene.set_rot_deg(S.dropship.entity, 0.0, 0.0, 0.0) end
        return
    end
    if #(S.drop_ents or {}) > 0 or not S.js_mats then return end
    local pk, m = S.pk.planet, S.js_mats
    local ents, clouds, flak = {}, {}, {}
    local function add(e) ents[#ents + 1] = e; return e end
    if S.meshes.drop_cloud then
        local cmat = { color = { 0.58, 0.62, 0.70, 0.86 }, emissive = { 0.08, 0.09, 0.12 }, roughness = 0.92 }
        clouds[1] = add(spawn_mesh(pk, nil, "drp_cld_1", { 0.0, 38.0, 92.0 }, { 1.0, 1.0, 1.0 }, nil, S.meshes.drop_cloud, cmat, false))
        clouds[2] = add(spawn_mesh(pk, nil, "drp_cld_2", { 0.0, 20.0, 72.0 }, { 0.88, 1.0, 0.88 }, { 0.0, 25.0, 0.0 }, S.meshes.drop_cloud, cmat, false))
    end
    if S.meshes.drop_plasma_g and S.dropship and S.dropship.entity then
        S.drop_plasma = add(spawn_mesh(pk, S.dropship.entity, "drp_plasma", { 0.0, 0.0, 0.0 }, { 1.0, 1.0, 1.0 }, nil, S.meshes.drop_plasma_g,
            { color = { 1.0, 0.68, 0.24, 1.0 }, emissive = { 3.6, 1.45, 0.30 }, roughness = 0.10 }, false))
    end
    if S.meshes.drop_flak then
        local fmat = { color = { 1.0, 0.32, 0.16, 1.0 }, emissive = { 3.2, 0.72, 0.22 }, roughness = 0.12 }
        for i = 1, 6 do
            local fr = add(eng.scene.spawn("drp_flk_r_" .. i))
            eng.scene.set_pocket(fr, pk); eng.scene.set_pos(fr, 0.0, -180.0, 0.0)
            add(spawn_mesh(pk, fr, "drp_flk_" .. i,  { 0.0, 0.0, 0.0 }, { 1.45, 1.45, 1.45 }, nil, S.meshes.drop_flak, m.ship, false))
            add(spawn_mesh(pk, fr, "drp_flkg_" .. i, { 0.0, 0.0, 0.0 }, { 1.45, 1.45, 1.45 }, nil, S.meshes.drop_flak_g, fmat, false))
            flak[i] = { ent = fr, x = 0.0, y = -180.0, z = 0.0, alive = false, lane = ((i - 1) % 3) + 1 }
        end
    end
    S.drop_ents, S.drop_clouds, S.drop_flak = ents, clouds, flak
end

local function clear_planet_visuals()
    A.sync_drop_visuals(false)
    for _, sec in pairs(S.pl_sectors or {}) do
        for i = #(sec.ents or {}), 1, -1 do eng.scene.despawn(sec.ents[i]) end
    end
    for i = 1, #(S.planet_ents or {}) do eng.scene.despawn(S.planet_ents[i]) end
    for i = 1, #(S.beams or {}) do eng.scene.despawn(S.beams[i].ent) end
    for i = 1, #(S.plasma_bolts or {}) do if S.plasma_bolts[i].ent then eng.scene.despawn(S.plasma_bolts[i].ent) end end
    for i = 1, #(S.mortars or {}) do
        if S.mortars[i].ent then eng.scene.despawn(S.mortars[i].ent) end
        if S.mortars[i].ring_ent then eng.scene.despawn(S.mortars[i].ring_ent) end
    end
    for i = 1, #(S.nuke_clouds or {}) do
        local nc = S.nuke_clouds[i]
        if nc.stem then eng.scene.despawn(nc.stem) end
        if nc.cap then eng.scene.despawn(nc.cap) end
        if nc.wave then eng.scene.despawn(nc.wave) end
    end
    for i = 1, #(S.nuke_craters or {}) do eng.scene.despawn(S.nuke_craters[i]) end
    for i = 1, #(S.warheads or {}) do if S.warheads[i].ent then eng.scene.despawn(S.warheads[i].ent) end end
    if S.hotdrop and S.hotdrop.ents then
        for i = 1, #S.hotdrop.ents do eng.scene.despawn(S.hotdrop.ents[i]) end
    end
    if S.magma_vent and S.magma_vent.ring_ent then eng.scene.despawn(S.magma_vent.ring_ent) end
    for i = 1, #(S.squad or {}) do despawn_mech_visual(S.squad[i]) end
    for i = 1, #(S.enemies or {}) do despawn_mech_visual(S.enemies[i]) end
    if S.chunk_streamer then S.chunk_streamer:clear() end
    S.planet_ents, S.pl_sectors, S.pl_ground_tiles, S.pl_horizon_ent = {}, {}, {}, nil
    S.pl_snap_gx, S.pl_snap_gz = nil, nil
    S.beams, S.plasma_bolts, S.mortars, S.nuke_clouds, S.nuke_craters, S.warheads = {}, {}, {}, {}, {}, {}
    S.aa_turrets, S.lz_pad_glow = {}, nil
    S.shield_pylons, S.hazard_silos, S.salvage_crates, S.convoy, S.molten_zones = {}, {}, {}, {}, {}
    S.thumper, S.hotdrop, S.magma_vent = nil, nil, nil
end

local function sync_planet_squad_visuals(want)
    local ar_on = S.arena and S.arena.active
    for i = 1, #(S.squad or {}) do
        local m = S.squad[i]
        if want and ((not ar_on) or m.alive) then
            if not m.parts then
                spawn_mech_visual(m, S.pk.planet, S.meshes, S.texs, "cu_" .. m.callsign)
                sync_mech_visual(m)
            end
        elseif m.parts then
            despawn_mech_visual(m)
        end
    end
end

function A.sync_dropship_visuals(want)
    if not want then
        for i = #(S.ds_bay_mechs or {}), 1, -1 do despawn_mech_visual(S.ds_bay_mechs[i]) end
        for i = #(S.ds_stream_ents or {}), 1, -1 do eng.scene.despawn(S.ds_stream_ents[i]) end
        S.ds_bay_mechs, S.ds_stream_ents = {}, {}
        return
    end
    if #(S.ds_stream_ents or {}) > 0 or not S.js_mats then return end
    local pk, m = S.pk.dropship, S.js_mats
    local ents, bay_mechs = {}, {}
    local function add(e) ents[#ents + 1] = e; return e end
    -- All 5 CoreUnit Mechs at true 1.0x full scale (14m tall) in oversized 1.38x bolted gantry clamps!
    for i = 1, #(S.gantry_spots or {}) do
        local gs = S.gantry_spots[i]
        local gx, gz = gs.mx, gs.mz
        local gyaw = (gx < 0) and -90.0 or 90.0
        local bay_m = A.create_mech_state(i, false, gx, gz, gyaw, S.data, 0)
        spawn_mech_visual(bay_m, pk, S.meshes, S.texs, "dsbay_" .. gs.callsign)
        bay_mechs[#bay_mechs + 1] = bay_m
        if S.meshes.ds_mech_bay then
            local brot = (gx < 0) and { 0.0, 0.0, 0.0 } or { 0.0, 180.0, 0.0 }
            add(spawn_mesh(pk, nil, "ds_bay_" .. i,  { gx, 0.0, gz }, { 1.38, 1.38, 1.38 }, brot, S.meshes.ds_mech_bay, m.ship, false))
            add(spawn_mesh(pk, nil, "ds_baym_" .. i, { gx, 0.0, gz }, { 1.38, 1.38, 1.38 }, brot, S.meshes.ds_mech_bay_m, m.cp_m, false))
        end
    end
    -- Aft Dropship Fusion Engine Room (starboard-aft blazing orange Fusion Core + twin chrome turbines + port console!)
    if S.meshes.ds_fusion_eng then
        add(spawn_mesh(pk, nil, "ds_feng",   { 10.8, 0.0, 14.6 }, { 0.92, 1.0, 0.92 }, nil, S.meshes.ds_fusion_eng, m.ship, false))
        add(spawn_mesh(pk, nil, "ds_feng_m", { 10.8, 0.0, 14.6 }, { 0.92, 1.0, 0.92 }, nil, S.meshes.ds_fusion_eng_m, m.ship_m, false))
        add(spawn_mesh(pk, nil, "ds_feng_g", { 10.8, 0.0, 14.6 }, { 0.92, 1.0, 0.92 }, nil, S.meshes.ds_fusion_eng_g, m.amb, false))
    end
    if S.meshes.js_console then
        add(spawn_mesh(pk, nil, "ds_eng_con",  { -10.8, 0.0, 15.2 }, { 1.0, 1.0, 1.0 }, { 0.0, 28.0, 0.0 }, S.meshes.js_console, m.cp_int, false))
        add(spawn_mesh(pk, nil, "ds_eng_cong", { -10.8, 0.0, 15.2 }, { 1.0, 1.0, 1.0 }, { 0.0, 28.0, 0.0 }, S.meshes.js_console_g, m.crt_am, false))
    end
    S.ds_stream_ents, S.ds_bay_mechs = ents, bay_mechs
end

local JS_CREW_POSTS = {
    bow = {
        { id = 3, pos = { -19.2, 0.16, 16.5 }, yaw = -90.0, pose = "stand" },
    },
    hab = {
        { id = 2, pos = { -21.2, 0.0, -24.2 }, yaw = 155.0, pose = "stand" },
    },
    ops = {
        { id = 4, pos = {   8.6, 0.16,  -2.2 }, yaw = -90.0, pose = "stand" },
    },
}

function A.sync_jumpship_visuals(cluster)
    local function despawn_cluster()
        for i = #(S.js_mech_bay_mechs or {}), 1, -1 do despawn_mech_visual(S.js_mech_bay_mechs[i]) end
        for i = #(S.js_cluster_ents or {}), 1, -1 do eng.scene.despawn(S.js_cluster_ents[i]) end
        for i = #(S.holo_orbs or {}), 1, -1 do eng.scene.despawn(S.holo_orbs[i]) end
        S.js_mech_bay_mechs, S.js_cluster_ents, S.holo_orbs, S.js_npcs = {}, {}, {}, {}
        S.orrery_ent, S.js_kf_rings, S.js_ds_beacon, S.js_obs_planet = nil, nil, nil, nil
    end
    if not cluster then
        despawn_cluster()
        for i = #(S.js_shell_ents or {}), 1, -1 do eng.scene.despawn(S.js_shell_ents[i]) end
        S.js_shell_ents, S.js_cluster = {}, nil
        return
    end
    if not S.js_mats then return end
    local pk, m = S.pk.jumpship, S.js_mats
    local bm, sm = S.meshes.box, S.meshes.sph
    -- 1. Build permanent carrier hull shell visuals ONCE while inside Jumpship
    if #(S.js_shell_ents or {}) == 0 then
        local sh = {}
        for i = 1, #(S.js_floor_specs or {}) do
            local fs = S.js_floor_specs[i]
            sh[#sh + 1] = spawn_box(pk, nil, "js_fl_" .. i, fs[1], fs[2], bm, m[fs[3]], false)
        end
        for i = 1, #(S.js_wall_specs or {}) do
            local ws = S.js_wall_specs[i]
            sh[#sh + 1] = spawn_box(pk, nil, "js_wl_" .. i, ws[1], ws[2], bm, m[ws[3]], false)
        end
        S.js_shell_ents = sh
    end
    if S.js_cluster == cluster then return end
    despawn_cluster()
    S.js_cluster = cluster

    local ents = {}
    local function add(e) ents[#ents + 1] = e; return e end
    local function add_arch(tag, pos, rot, sc, gmat)
        if not S.meshes.js_arch then return end
        local s = sc or { 1.0, 1.0, 1.0 }
        add(spawn_mesh(pk, nil, "jsa_" .. tag,  pos, s, rot, S.meshes.js_arch, m.ship, false))
        add(spawn_mesh(pk, nil, "jsam_" .. tag, pos, s, rot, S.meshes.js_arch_m, m.cp_m, false))
        add(spawn_mesh(pk, nil, "jsag_" .. tag, pos, s, rot, S.meshes.js_arch_g, gmat or m.amb, false))
    end
    local function add_sign(tag, pos, sz, rot, tex)
        if not tex then return end
        add(spawn_mesh(pk, nil, "jss_" .. tag, pos, sz, rot, bm, { tex = tex, color = { 1.48, 1.48, 1.48, 1.0 }, roughness = 0.22 }, false))
    end

    if cluster == "bow" or cluster == "hab" then
        -- Shared Forward Command Bridge Orrery centerpiece & doorway archways!
        if S.meshes.js_orrery_base then
            add(spawn_mesh(pk, nil, "js_orr_b",  { 0.0, 0.0, 13.0 }, { 1.0, 1.0, 1.0 }, nil, S.meshes.js_orrery_base, m.cp_int, false))
            add(spawn_mesh(pk, nil, "js_orr_bm", { 0.0, 0.0, 13.0 }, { 1.0, 1.0, 1.0 }, nil, S.meshes.js_orrery_base_m, m.bar_m, false))
            add(spawn_mesh(pk, nil, "js_orr_bg", { 0.0, 0.0, 13.0 }, { 1.0, 1.0, 1.0 }, nil, S.meshes.js_orrery_base_g, m.amb, false))
        end
        add(spawn_box(pk, nil, "js_holo_sun", { 0.0, 2.35, 13.0 }, { 0.9, 0.9, 0.9 }, sm, { color = { 1.0, 0.90, 0.35, 1.0 }, emissive = { 2.2, 1.6, 0.45 } }, false))
        S.orrery_ent = add(spawn_mesh(pk, nil, "js_orr_rings", { 0.0, 2.35, 13.0 }, { 1.0, 1.0, 1.0 }, nil, S.meshes.orrery, eng.fx.material("gold"), false))
        add_arch("br_hab",  { -11.0, 0.0,  6.5 }, { 0.0, 90.0, 0.0 }, { 0.86, 0.74, 1.0 }, m.cyan)
        add_arch("br_pool", {  11.0, 0.0, 11.5 }, { 0.0, 90.0, 0.0 }, nil, m.pool)
        add_arch("br_mech", {   0.0, 0.0,  2.0 }, nil, nil, m.amb)
        add_sign("core",    {   0.0, 6.65, 23.45 }, { 5.4, 1.72, 0.16 }, nil, S.texs.sign_coreunit)
        add_sign("mech",    {   0.0, 6.80,  2.48 }, { 5.2, 1.65, 0.16 }, nil, S.texs.sign_mechbay)
        add_sign("qtr",     { -10.52, 5.25,  6.5 }, { 3.8, 1.25, 0.16 }, { 0.0,  90.0, 0.0 }, S.texs.sign_quarters)
        add_sign("pool",    {  10.52, 6.25, 11.5 }, { 4.4, 1.45, 0.16 }, { 0.0, -90.0, 0.0 }, S.texs.sign_hydropool)
        rebuild_holomap()
    end

    if cluster == "bow" then
        add_arch("br_sh",  {   0.0, 0.0, 24.0 }, nil, nil, m.cyan)
        add_arch("br_obs", { -11.0, 0.0, 17.5 }, { 0.0, 90.0, 0.0 }, nil, m.cyan)
        -- Distant Mech-Transit Blast Gate silhouette visible down the central spine!
        if S.meshes.js_mech_gate then
            add(spawn_mesh(pk, nil, "js_mg_far",  { 0.0, 0.0, -28.0 }, { 1.0, 1.0, 1.0 }, nil, S.meshes.js_mech_gate, m.ship, false))
            add(spawn_mesh(pk, nil, "js_mgg_far", { 0.0, 0.0, -28.0 }, { 1.0, 1.0, 1.0 }, nil, S.meshes.js_mech_gate_g, m.red, false))
        end
        -- Command Bridge ribs + Port Jump Nav Console & Starboard Ops Console
        for _, rz in ipairs({ 7.0, 19.0 }) do
            if S.meshes.js_rib then
                add(spawn_mesh(pk, nil, "js_rib_" .. rz,  { 0.0, 0.0, rz }, { 0.84, 1.15, 1.0 }, nil, S.meshes.js_rib, m.cp_int, false))
                add(spawn_mesh(pk, nil, "js_ribm_" .. rz, { 0.0, 0.0, rz }, { 0.84, 1.15, 1.0 }, nil, S.meshes.js_rib_m, m.cp_m, false))
            end
        end
        if S.meshes.js_console then
            add(spawn_mesh(pk, nil, "js_nav_c",  { -7.2, 0.0, 13.0 }, { 1.0, 1.0, 1.0 }, { 0.0, -42.0, 0.0 }, S.meshes.js_console, m.cp_int, false))
            add(spawn_mesh(pk, nil, "js_nav_cm", { -7.2, 0.0, 13.0 }, { 1.0, 1.0, 1.0 }, { 0.0, -42.0, 0.0 }, S.meshes.js_console_m, m.cp_m, false))
            add(spawn_mesh(pk, nil, "js_nav_cg", { -7.2, 0.0, 13.0 }, { 1.0, 1.0, 1.0 }, { 0.0, -42.0, 0.0 }, S.meshes.js_console_g, m.crt_cy, false))
            add(spawn_mesh(pk, nil, "js_ops_c",  {  7.2, 0.0, 17.8 }, { 1.0, 1.0, 1.0 }, { 0.0,  42.0, 0.0 }, S.meshes.js_console, m.cp_int, false))
            add(spawn_mesh(pk, nil, "js_ops_cm", {  7.2, 0.0, 17.8 }, { 1.0, 1.0, 1.0 }, { 0.0,  42.0, 0.0 }, S.meshes.js_console_m, m.cp_m, false))
            add(spawn_mesh(pk, nil, "js_ops_cg", {  7.2, 0.0, 17.8 }, { 1.0, 1.0, 1.0 }, { 0.0,  42.0, 0.0 }, S.meshes.js_console_g, m.crt_am, false))
        end
        -- 1. Bow Orbital Shuttle Hangar: Cyan Forcefield Mouth, Rail Crane, Landing Pad & Full-Scale 1.0x Parked Shuttle!
        if S.meshes.js_forcefield then
            add(spawn_mesh(pk, nil, "js_ff",  { 0.0, 0.0, 45.2 }, { 1.0, 1.0, 1.0 }, nil, S.meshes.js_forcefield, m.ship, false))
            add(spawn_mesh(pk, nil, "js_ffg", { 0.0, 0.0, 45.2 }, { 1.0, 1.0, 1.0 }, nil, S.meshes.js_forcefield_g, m.cyan, false))
        end
        if S.meshes.js_sh_crane then add(spawn_mesh(pk, nil, "js_sh_crane", { 0.0, 0.0, 36.0 }, { 1.0, 1.0, 1.0 }, nil, S.meshes.js_sh_crane, m.ship, false)) end
        if S.meshes.js_pad then
            add(spawn_mesh(pk, nil, "js_sh_pad",  { 0.0, 0.0, 37.5 }, { 1.18, 1.0, 1.18 }, nil, S.meshes.js_pad, m.ship, false))
            add(spawn_mesh(pk, nil, "js_sh_padg", { 0.0, 0.0, 37.5 }, { 1.18, 1.0, 1.18 }, nil, S.meshes.js_pad_g, m.cyan, false))
        end
        add(spawn_mesh(pk, nil, "js_sh_body", { 0.0, 1.45, 37.5 }, { 1.0, 1.0, 1.0 }, { 0.0, 180.0, 0.0 }, S.meshes.shuttle, m.ship, false))
        if S.meshes.shuttle_m then add(spawn_mesh(pk, nil, "js_sh_m", { 0.0, 1.45, 37.5 }, { 1.0, 1.0, 1.0 }, { 0.0, 180.0, 0.0 }, S.meshes.shuttle_m, m.ship_m, false)) end
        if S.meshes.shuttle_g then add(spawn_mesh(pk, nil, "js_sh_g", { 0.0, 1.45, 37.5 }, { 1.0, 1.0, 1.0 }, { 0.0, 180.0, 0.0 }, S.meshes.shuttle_g, m.amb, false)) end
        if S.meshes.shuttle_thruster_g then add(spawn_mesh(pk, nil, "js_sh_tg", { 0.0, 1.45, 37.5 }, { 1.0, 1.0, 1.0 }, { 0.0, 180.0, 0.0 }, S.meshes.shuttle_thruster_g, m.cyan, false)) end
        -- 2. Panoramic Observation Room: 3-Bay Armored Window + Deep Space Vista Box + 3D Ringed Target Planet & Stars!
        if S.meshes.js_obs_window then
            add(spawn_mesh(pk, nil, "js_obs_w",  { -23.55, 0.0, 17.5 }, { 1.0, 1.0, 1.0 }, nil, S.meshes.js_obs_window, m.ship, false))
            add(spawn_mesh(pk, nil, "js_obs_wm", { -23.55, 0.0, 17.5 }, { 1.0, 1.0, 1.0 }, nil, S.meshes.js_obs_window_m, m.cp_m, false))
        end
        add(spawn_box(pk, nil, "js_obs_bg", { -38.5, 3.5, 17.5 }, { 0.4, 18.0, 28.0 }, bm, m.dark, false))
        add(spawn_box(pk, nil, "js_obs_bn", { -31.5, 3.5, 25.0 }, { 15.0, 18.0, 0.4 }, bm, m.dark, false))
        add(spawn_box(pk, nil, "js_obs_bs", { -31.5, 3.5, 10.0 }, { 15.0, 18.0, 0.4 }, bm, m.dark, false))
        local pl = S.solar and S.solar.planets[S.selected_planet or 1]
        local pcol = (S.jumpship_at_planet and pl and pl.biome.ground) or { 0.88, 0.64, 0.34, 1.0 }
        S.js_obs_planet = add(spawn_mesh(pk, nil, "js_obs_planet", { -33.2, 4.2, 17.5 }, { 5.4, 5.4, 5.4 }, nil, sm,
            { color = pcol, emissive = { pcol[1] * 0.25, pcol[2] * 0.22, pcol[3] * 0.16 }, roughness = 0.68 }, false))
        if S.meshes.orb_planet_ring then
            add(spawn_mesh(pk, nil, "js_obs_ring", { -33.2, 4.2, 17.5 }, { 0.070, 0.070, 0.070 }, { 22.0, 18.0, -28.0 }, S.meshes.orb_planet_ring,
                { tex = S.texs.ship_trim, color = { 1.18, 0.94, 0.56, 1.0 }, emissive = { 0.32, 0.24, 0.12 }, roughness = 0.55 }, false))
        end
        for si, sp in ipairs({ { -37.2, 7.6, 12.2 }, { -37.2, 6.2, 22.8 }, { -37.2, 2.2, 11.4 }, { -37.2, 5.4, 21.0 }, { -37.2, 6.8, 14.5 }, { -37.2, 1.8, 23.2 } }) do
            add(spawn_box(pk, nil, "js_star_" .. si, sp, { 0.24, 0.24, 0.24 }, sm, { color = { 1, 1, 1, 1 }, emissive = { 2.6, 2.8, 3.1 } }, false))
        end

    elseif cluster == "hab" then
        add_arch("hab_can", { -19.7, 0.0, -16.0 }, nil, { 0.80, 0.74, 1.0 }, m.amb)
        -- 4. Five Personalized Private Pilot Quarters (bunks, dual-CRT desks, callsign plaques & bespoke hero keepsakes!)
        for i = 1, #JS_PILOT_CABINS do
            local cb = JS_PILOT_CABINS[i]
            local gmat = { color = cb.gc, emissive = cb.ge, roughness = 0.10 }
            if S.meshes.js_bunk then
                add(spawn_mesh(pk, nil, "js_bk_" .. i,  { -29.2, 0.0, cb.cz + 1.55 }, { 1.0, 1.0, 1.0 }, nil, S.meshes.js_bunk, m.ship, false))
                add(spawn_mesh(pk, nil, "js_bkm_" .. i, { -29.2, 0.0, cb.cz + 1.55 }, { 1.0, 1.0, 1.0 }, nil, S.meshes.js_bunk_m, m.cp_m, false))
            end
            if S.meshes.js_cabin_desk then
                add(spawn_mesh(pk, nil, "js_dk_" .. i,  { -28.4, 0.0, cb.cz - 1.75 }, { 1.0, 1.0, 1.0 }, nil, S.meshes.js_cabin_desk, m.cp_int, false))
                add(spawn_mesh(pk, nil, "js_dkg_" .. i, { -28.4, 0.0, cb.cz - 1.75 }, { 1.0, 1.0, 1.0 }, nil, S.meshes.js_cabin_desk_g, gmat, false))
            end
            add(spawn_mesh(pk, nil, "js_cpl_" .. i, { -24.15, 2.35, cb.cz + 1.65 }, { 1.45, 0.72, 0.10 }, { 0.0, 90.0, 0.0 }, bm,
                { tex = S.texs.plates[cb.callsign], color = { 1.25, 1.25, 1.25, 1.0 }, roughness = 0.35 }, false))
            -- Unique personal keepsake prop in each pilot's room!
            if i == 1 then
                add(spawn_mesh(pk, nil, "js_keep_1", { -30.5, 1.45, cb.cz - 1.5 }, { 0.24, 0.24, 0.24 }, nil, S.meshes.orrery, eng.fx.material("gold"), false))
            elseif i == 2 and S.meshes.proj_nuke then
                add(spawn_mesh(pk, nil, "js_keep_2", { -30.6, 0.72, cb.cz - 0.1 }, { 0.72, 0.72, 0.72 }, { 0.0, 45.0, 0.0 }, S.meshes.proj_nuke, m.ship, false))
            elseif i == 3 and S.meshes.cp_charm then
                add(spawn_mesh(pk, nil, "js_keep_3", { -28.4, 2.85, cb.cz - 1.2 }, { 1.8, 1.8, 1.8 }, nil, S.meshes.cp_charm, gmat, false))
            elseif i == 4 and S.meshes.npcs and S.meshes.npcs.wrench then
                add(spawn_mesh(pk, nil, "js_keep_4", { -30.8, 0.95, cb.cz - 0.1 }, { 1.9, 1.9, 1.9 }, { 0.0, 90.0, 35.0 }, S.meshes.npcs.wrench, m.ship_m, false))
            else
                add(spawn_box(pk, nil, "js_keep_5", { -30.6, 1.25, cb.cz - 1.4 }, { 0.45, 0.45, 0.45 }, sm, gmat, false))
            end
        end
        -- 5. "MERC-MUNCH" Ship Cantina (booths, espresso reactor bar counter, neon sign!)
        for bi, bz in ipairs({ -19.5, -24.2 }) do
            add(spawn_mesh(pk, nil, "js_can_b_" .. bi,  { -24.8, 0.0, bz }, { 1.0, 1.0, 1.0 }, nil, S.meshes.booth, m.bar, false))
            if S.meshes.booth_m then add(spawn_mesh(pk, nil, "js_can_bm_" .. bi, { -24.8, 0.0, bz }, { 1.0, 1.0, 1.0 }, nil, S.meshes.booth_m, m.bar_m, false)) end
        end
        add(spawn_box(pk, nil, "js_can_bar", { -20.2, 0.55, -26.4 }, { 6.2, 1.1, 1.3 }, bm, m.bar, false))
        add(spawn_box(pk, nil, "js_can_strip", { -20.2, 1.04, -25.72 }, { 6.0, 0.07, 0.07 }, bm, m.cyan, false))
        if S.meshes.bar_mug then
            add(spawn_mesh(pk, nil, "js_can_mug",  { -20.2, 1.12, -26.2 }, { 1.2, 1.2, 1.2 }, nil, S.meshes.bar_mug, m.bar_m, false))
            add(spawn_mesh(pk, nil, "js_can_mugg", { -20.2, 1.12, -26.2 }, { 1.2, 1.2, 1.2 }, nil, S.meshes.bar_mug_g, m.cyan, false))
        end
        add_sign("mercmunch", { -20.5, 3.65, -27.55 }, { 5.2, 1.75, 0.16 }, nil, S.texs.sign_mercmunch)
        -- 6. Starboard Leisure Lounge & Glowing Electric-Turquoise Industrial Hydro-Pool!
        for ai, az in ipairs({ 17.5, 19.8 }) do
            if S.meshes.bar_arcade then
                add(spawn_mesh(pk, nil, "js_arc_" .. ai,  { 31.4, 0.0, az }, { 1.0, 1.0, 1.0 }, { 0.0, 180.0, 0.0 }, S.meshes.bar_arcade, m.cockpit, false))
                add(spawn_mesh(pk, nil, "js_arcg_" .. ai, { 31.4, 0.0, az }, { 1.0, 1.0, 1.0 }, { 0.0, 180.0, 0.0 }, S.meshes.bar_arcade_g, m.cyan, false))
            end
        end
        if S.meshes.js_jukebox then
            add(spawn_mesh(pk, nil, "js_juke",  { 31.2, 0.0, 14.5 }, { 1.0, 1.0, 1.0 }, { 0.0, -90.0, 0.0 }, S.meshes.js_jukebox, m.bar, false))
            add(spawn_mesh(pk, nil, "js_jukeg", { 31.2, 0.0, 14.5 }, { 1.0, 1.0, 1.0 }, { 0.0, -90.0, 0.0 }, S.meshes.js_jukebox_g, m.mag, false))
        end
        if S.meshes.js_pool_deck then
            add(spawn_mesh(pk, nil, "js_pool_d",  { 22.5, 0.0, 8.0 }, { 1.0, 1.0, 1.0 }, nil, S.meshes.js_pool_deck, m.ship, false))
            add(spawn_mesh(pk, nil, "js_pool_dm", { 22.5, 0.0, 8.0 }, { 1.0, 1.0, 1.0 }, nil, S.meshes.js_pool_deck_m, eng.fx.material("gold"), false))
            add(spawn_mesh(pk, nil, "js_pool_w",  { 22.5, 0.0, 8.0 }, { 1.0, 1.0, 1.0 }, nil, S.meshes.js_pool_water, m.pool, false))
        end
        add_sign("hpool_w", { 32.72, 4.45, 8.5 }, { 5.2, 1.80, 0.16 }, { 0.0, -90.0, 0.0 }, S.texs.sign_hydropool)

    elseif cluster == "ops" then
        add_arch("ops_br",  { 0.0, 0.0,   2.0 }, nil, nil, m.amb)
        add_arch("ops_eng", { 0.0, 0.0, -74.0 }, nil, nil, m.cyan)
        -- Distant Bridge Orrery silhouette visible looking forward through the z=+2 doorway!
        add(spawn_box(pk, nil, "js_orr_far", { 0.0, 2.35, 13.0 }, { 0.9, 0.9, 0.9 }, sm, { color = { 1.0, 0.90, 0.35, 1.0 }, emissive = { 2.2, 1.6, 0.45 } }, false))
        -- 7. Midship 18m Heavy Mech Bay: Yellow-Black Mech-Transit Runway, 5 Full-Scale 1.0x 14m Mechs & BLOODMAKER Refit!
        for _, hx in ipairs({ -5.8, 5.8 }) do
            add(spawn_box(pk, nil, "js_mrun_" .. tostring(hx), { hx, 0.03, -16.5 }, { 0.65, 0.04, 35.0 }, bm, m.haz, false))
        end
        local mb_mechs = {}
        for i = 1, #JS_MECH_BAY_SLOTS do
            local sl = JS_MECH_BAY_SLOTS[i]
            local c = S.data.crew[sl.id]
            local bm_st = A.create_mech_state(sl.id, false, sl.mx, sl.mz, sl.yaw, S.data, 0)
            spawn_mech_visual(bm_st, pk, S.meshes, S.texs, "jsmb_" .. c.callsign)
            mb_mechs[#mb_mechs + 1] = bm_st
            if S.meshes.ds_mech_bay then
                local brot = (sl.mx < 0) and { 0.0, 0.0, 0.0 } or { 0.0, 180.0, 0.0 }
                add(spawn_mesh(pk, nil, "js_gnt_" .. i,  { sl.mx, 0.0, sl.mz }, { 1.38, 1.38, 1.38 }, brot, S.meshes.ds_mech_bay, m.ship, false))
                add(spawn_mesh(pk, nil, "js_gntm_" .. i, { sl.mx, 0.0, sl.mz }, { 1.38, 1.38, 1.38 }, brot, S.meshes.ds_mech_bay_m, m.cp_m, false))
            end
            add(spawn_box(pk, nil, "js_mpad_" .. i, { sl.px, 0.12, sl.pz }, { 2.6, 0.24, 2.8 }, bm,
                { tex = S.texs.plates[c.callsign], color = { 1, 1, 1, 1 }, roughness = 0.45 }, false))
        end
        S.js_mech_bay_mechs = mb_mechs
        if S.meshes.bar_refit then
            add(spawn_mesh(pk, nil, "js_refit",  { 10.6, 0.0, -1.6 }, { 1.0, 1.0, 1.0 }, { 0.0, 180.0, 0.0 }, S.meshes.bar_refit, m.bar, false))
            add(spawn_mesh(pk, nil, "js_refitm", { 10.6, 0.0, -1.6 }, { 1.0, 1.0, 1.0 }, { 0.0, 180.0, 0.0 }, S.meshes.bar_refit_m, m.bar_m, false))
            add(spawn_mesh(pk, nil, "js_refitg", { 10.6, 0.0, -1.6 }, { 1.0, 1.0, 1.0 }, { 0.0, 180.0, 0.0 }, S.meshes.bar_refit_g, m.cyan, false))
        end
        -- Colossal Open 16m x 14m Mech-Transit Blast Gate at z = -28!
        if S.meshes.js_mech_gate then
            add(spawn_mesh(pk, nil, "js_mg",  { 0.0, 0.0, -28.0 }, { 1.0, 1.0, 1.0 }, nil, S.meshes.js_mech_gate, m.ship, false))
            add(spawn_mesh(pk, nil, "js_mgm", { 0.0, 0.0, -28.0 }, { 1.0, 1.0, 1.0 }, nil, S.meshes.js_mech_gate_m, m.cp_m, false))
            add(spawn_mesh(pk, nil, "js_mgg", { 0.0, 0.0, -28.0 }, { 1.0, 1.0, 1.0 }, nil, S.meshes.js_mech_gate_g, m.red, false))
        end
        add_sign("ds_silo", { 0.0, 16.5, -26.8 }, { 7.6, 2.5, 0.22 }, nil, S.texs.sign_dropship)
        -- 8. Mid-Aft Colossal 38m Dropship Docking Hangar: Monumental 2.2x (~36m) Union Spheroid Dropship + Hydraulic Clamps & 10m Ramp!
        add(spawn_mesh(pk, nil, "js_ds_hull",  { 0.0, 0.0, -52.0 }, { 2.2, 2.2, 2.2 }, nil, S.meshes.dropship, m.ship, false))
        if S.meshes.dropship_m then add(spawn_mesh(pk, nil, "js_ds_hullm", { 0.0, 0.0, -52.0 }, { 2.2, 2.2, 2.2 }, nil, S.meshes.dropship_m, m.ship_m, false)) end
        if S.meshes.dropship_g then add(spawn_mesh(pk, nil, "js_ds_hullg", { 0.0, 0.0, -52.0 }, { 2.2, 2.2, 2.2 }, nil, S.meshes.dropship_g, m.amb, false)) end
        if S.meshes.js_ds_collar then
            add(spawn_mesh(pk, nil, "js_dsc",  { 0.0, 0.0, -52.0 }, { 1.0, 1.0, 1.0 }, nil, S.meshes.js_ds_collar, m.ship, false))
            add(spawn_mesh(pk, nil, "js_dscm", { 0.0, 0.0, -52.0 }, { 1.0, 1.0, 1.0 }, nil, S.meshes.js_ds_collar_m, m.ship_m, false))
            S.js_ds_beacon = add(spawn_mesh(pk, nil, "js_dscg", { 0.0, 0.0, -52.0 }, { 1.0, 1.0, 1.0 }, nil, S.meshes.js_ds_collar_g,
                S.jumpship_at_planet and m.em or m.amb, false))
        end
        if S.meshes.js_launch_hatch then
            add(spawn_mesh(pk, nil, "js_lh",  { 0.0, 36.2, -52.0 }, { 1.0, 1.0, 1.0 }, nil, S.meshes.js_launch_hatch, m.ship, false))
            add(spawn_mesh(pk, nil, "js_lhm", { 0.0, 36.2, -52.0 }, { 1.0, 1.0, 1.0 }, nil, S.meshes.js_launch_hatch_m, m.ship_m, false))
        end
        -- 9. Stern Main K-F Hyper-Drive Engine Room: 17m Blazing Cyan Plasma Core + Spinning Brass Induction Rings!
        if S.meshes.js_kf_engine then
            add(spawn_mesh(pk, nil, "js_kfe",  { 0.0, 0.0, -85.0 }, { 1.0, 1.0, 1.0 }, nil, S.meshes.js_kf_engine, m.ship, false))
            add(spawn_mesh(pk, nil, "js_kfem", { 0.0, 0.0, -85.0 }, { 1.0, 1.0, 1.0 }, nil, S.meshes.js_kf_engine_m, m.ship_m, false))
            add(spawn_mesh(pk, nil, "js_kfeg", { 0.0, 0.0, -85.0 }, { 1.0, 1.0, 1.0 }, nil, S.meshes.js_kf_engine_g, m.cyan, false))
        end
        if S.meshes.js_kf_rings_m then
            S.js_kf_rings = add(spawn_mesh(pk, nil, "js_kfr", { 0.0, 8.8, -85.0 }, { 1.0, 1.0, 1.0 }, nil, S.meshes.js_kf_rings_m, eng.fx.material("gold"), false))
        end
        if S.meshes.js_console then
            add(spawn_mesh(pk, nil, "js_kfc",  { -8.5, 0.0, -79.0 }, { 1.0, 1.0, 1.0 }, { 0.0, -35.0, 0.0 }, S.meshes.js_console, m.cp_int, false))
            add(spawn_mesh(pk, nil, "js_kfcg", { -8.5, 0.0, -79.0 }, { 1.0, 1.0, 1.0 }, { 0.0, -35.0, 0.0 }, S.meshes.js_console_g, m.crt_am, false))
        end
    end

    -- Living Off-Duty CoreUnit Crewmates hanging out across the Jumpship!
    local js_npcs = {}
    local act_crew = (S.career and S.career.active_crew) or 1
    for _, post in ipairs(JS_CREW_POSTS[cluster] or {}) do
        if post.id ~= act_crew and BAR_NPC_SPECS.crew[post.id] then
            local src = BAR_NPC_SPECS.crew[post.id]
            local cspec = {
                tag = src.tag, pos = post.pos, yaw = post.yaw, pose = post.pose,
                cyber = src.cyber, bare_arms = src.bare_arms, prop_l = src.prop_l, prop_r = src.prop_r,
                jacket = src.jacket, metal = src.metal, skin = src.skin,
                hair = src.hair, hair_col = src.hair_col, visor = src.visor,
                vc = src.vc, ve = src.ve, gc = src.gc, ge = src.ge,
            }
            local npc = spawn_bar_npc(pk, cspec)
            if npc and npc.ents then
                for k = 1, #npc.ents do add(npc.ents[k]) end
                js_npcs[#js_npcs + 1] = { id = post.id, x = post.pos[1], z = post.pos[3] }
            end
        end
    end
    S.js_npcs = js_npcs
    S.js_cluster_ents = ents
end

function A.sync_orbital_visuals(want)
    if not want then
        local ents = S.orb_ents or {}
        for i = #ents, 1, -1 do eng.scene.despawn(ents[i]) end
        S.orb_ents, S.orb_gates, S.orb_mines, S.orb_debris, S.orb_freighters, S.orb_streaks = {}, {}, {}, {}, {}, {}
        S.orb_kf_ring, S.orb_planet_ring = nil, nil
        return
    end
    if #(S.orb_ents or {}) > 0 or not S.orb_mats then return end
    A.sync_jumpship_visuals(nil)
    A.sync_dropship_visuals(false)
    clear_planet_visuals()
    local bm, sm = S.meshes.box, S.meshes.sph
    local m = S.orb_mats
    local ents = {}
    local function add(e) ents[#ents + 1] = e; return e end
    add(spawn_mesh(S.pk.orbital, nil, "orb_station_hub", { 0.0, 2.0, 232.0 }, { 1.0, 1.0, 1.0 }, nil, S.meshes.orb_station or bm, m.ship, false))
    if S.meshes.orb_station_m then add(spawn_mesh(S.pk.orbital, nil, "orb_station_m", { 0.0, 2.0, 232.0 }, { 1.0, 1.0, 1.0 }, nil, S.meshes.orb_station_m, m.ship_m, false)) end
    if S.meshes.orb_station_g then add(spawn_mesh(S.pk.orbital, nil, "orb_station_g", { 0.0, 2.0, 232.0 }, { 1.0, 1.0, 1.0 }, nil, S.meshes.orb_station_g, m.amb, false)) end
    add(spawn_box(S.pk.orbital, nil, "orb_station_sign", { 0.0, 6.4, 219.2 }, { 10.0, 3.8, 0.3 }, bm, { tex = S.texs.sign_jens, color = { 1.1, 1.1, 1.1, 1 }, roughness = 0.35 }, false))
    add(spawn_mesh(S.pk.orbital, nil, "orb_jumpship_hull", { 0.0, 3.0, -48.0 }, { 1.0, 1.0, 1.0 }, nil, S.meshes.jumpship_ext or bm, m.ship, false))
    if S.meshes.jumpship_ext_m then add(spawn_mesh(S.pk.orbital, nil, "orb_jumpship_m", { 0.0, 3.0, -48.0 }, { 1.0, 1.0, 1.0 }, nil, S.meshes.jumpship_ext_m, m.ship_m, false)) end
    if S.meshes.jumpship_ext_g then add(spawn_mesh(S.pk.orbital, nil, "orb_jumpship_g", { 0.0, 3.0, -48.0 }, { 1.0, 1.0, 1.0 }, nil, S.meshes.jumpship_ext_g, m.cyan, false)) end
    S.orb_kf_ring = add(eng.scene.spawn("orb_kf_ring_root"))
    eng.scene.set_pocket(S.orb_kf_ring, S.pk.orbital); eng.scene.set_pos(S.orb_kf_ring, 0.0, 3.0, -55.0)
    if S.meshes.orb_kf_ring_m then add(spawn_mesh(S.pk.orbital, S.orb_kf_ring, "orb_kf_m", { 0.0, 0.0, 0.0 }, { 1.32, 1.32, 1.15 }, nil, S.meshes.orb_kf_ring_m, m.ship_m, false)) end
    if S.meshes.orb_kf_ring_g then add(spawn_mesh(S.pk.orbital, S.orb_kf_ring, "orb_kf_g", { 0.0, 0.0, 0.0 }, { 1.32, 1.32, 1.15 }, nil, S.meshes.orb_kf_ring_g, m.cyan, false)) end
    if S.meshes.orb_pylons then
        add(spawn_mesh(S.pk.orbital, nil, "orb_pylons", { 0.0, 3.0, -10.5 }, { 1.0, 1.0, 1.0 }, nil, S.meshes.orb_pylons, m.ship, false))
        add(spawn_mesh(S.pk.orbital, nil, "orb_pylons_g", { 0.0, 3.0, -10.5 }, { 1.0, 1.0, 1.0 }, nil, S.meshes.orb_pylons_g, m.cyan, false))
    end
    if S.meshes.orb_planet_ring and S.orb_planet_ent then
        S.orb_planet_ring = add(spawn_mesh(S.pk.orbital, S.orb_planet_ent, "orb_planet_ring", { 0.0, 0.0, 0.0 }, { 1.0, 1.0, 1.0 }, { 18.0, 0.0, -24.0 }, S.meshes.orb_planet_ring, m.ring, false))
    end
    local gate_pts = { { 0.0, 2.2, 168.0 }, { -8.5, 2.2, 126.0 }, { 8.5, 2.2, 82.0 }, { -7.5, 2.2, 42.0 }, { 0.0, 2.2, 8.0 } }
    S.orb_gates = {}
    for i = 1, #gate_pts do
        local gp = gate_pts[i]
        if S.meshes.orb_gate then
            add(spawn_mesh(S.pk.orbital, nil, "orb_gate_" .. i, gp, { 1.0, 1.0, 1.0 }, nil, S.meshes.orb_gate, m.ship, false))
            add(spawn_mesh(S.pk.orbital, nil, "orb_gate_m_" .. i, gp, { 1.0, 1.0, 1.0 }, nil, S.meshes.orb_gate_m, m.ship_m, false))
            local gg = add(spawn_mesh(S.pk.orbital, nil, "orb_gate_g_" .. i, gp, { 1.0, 1.0, 1.0 }, nil, S.meshes.orb_gate_g, m.cyan, false))
            S.orb_gates[i] = { x = gp[1], y = gp[2], z = gp[3], glow = gg, hit = false }
        end
    end
    local mat_mine_hull = { tex = S.texs.ship_trim, normal_tex = S.texs.ship_trim_n, color = { 0.86, 0.34, 0.32, 1.0 }, metallic = 0.62, roughness = 0.32, cast_shadow = true }
    local mat_mine_eye  = { color = { 1.0, 0.08, 0.06, 1.0 }, emissive = { 3.4, 0.12, 0.08 }, roughness = 0.08 }
    local mine_pts = { { 1.5, 2.2, 146.0 }, { -9.0, 2.3, 112.0 }, { 4.2, 2.1, 94.0 }, { 7.8, 2.3, 64.0 }, { -6.5, 2.2, 48.0 }, { 1.0, 2.2, 24.0 } }
    S.orb_mines = {}
    for i = 1, #mine_pts do
        local mp = mine_pts[i]
        local mr = add(eng.scene.spawn("orb_mine_r_" .. i))
        eng.scene.set_pocket(mr, S.pk.orbital); eng.scene.set_pos(mr, mp[1], mp[2], mp[3])
        add(spawn_mesh(S.pk.orbital, mr, "orb_mine_" .. i, { 0.0, 0.0, 0.0 }, { 1.0, 1.0, 1.0 }, nil, S.meshes.orb_mine or sm, mat_mine_hull, false))
        if S.meshes.orb_mine_g then add(spawn_mesh(S.pk.orbital, mr, "orb_mine_g_" .. i, { 0.0, 0.0, 0.0 }, { 1.0, 1.0, 1.0 }, nil, S.meshes.orb_mine_g, mat_mine_eye, false)) end
        S.orb_mines[i] = { ent = mr, x = mp[1], y = mp[2], z = mp[3], ox = mp[1], oy = mp[2], oz = mp[3], alive = true }
    end
    local deb_pts = {
        { -12.0, 2.2, 186.0 }, { 12.5, 1.8, 174.0 }, { -5.5, 2.4, 154.0 }, { 13.0, 2.6, 134.0 }, { 5.2, 2.0, 118.0 },
        { -13.5, 2.5, 100.0 }, { -4.8, 2.2,  74.0 }, { 13.2, 1.9,  56.0 }, { 5.4, 2.3,  34.0 }, { -11.5, 2.1, 18.0 },
    }
    S.orb_debris = {}
    for i = 1, #deb_pts do
        local dp = deb_pts[i]
        local de = add(spawn_mesh(S.pk.orbital, nil, "orb_debris_" .. i, dp, { 1.45, 1.45, 1.45 }, nil, S.meshes.orb_debris or sm, m.ship, false))
        S.orb_debris[i] = { ent = de, x = dp[1], y = dp[2], z = dp[3], ox = dp[1], oy = dp[2], oz = dp[3], alive = true }
    end
    local wreck_specs = {
        { pos = { -26.0, 4.5, 134.0 }, rot = {  8.0,  14.0, -18.0 } },
        { pos = {  27.0, 2.0,  96.0 }, rot = { -6.0, -16.0,  22.0 } },
        { pos = { -25.0, 1.5,  56.0 }, rot = { 10.0,  12.0,  15.0 } },
        { pos = {  26.0, 4.0,  22.0 }, rot = { -8.0, -14.0, -16.0 } },
    }
    if S.meshes.orb_wreck then
        for i = 1, #wreck_specs do
            local ws = wreck_specs[i]
            add(spawn_mesh(S.pk.orbital, nil, "orb_wreck_" .. i, ws.pos, { 1.0, 1.0, 1.0 }, ws.rot, S.meshes.orb_wreck, m.ship, false))
            add(spawn_mesh(S.pk.orbital, nil, "orb_wreck_m_" .. i, ws.pos, { 1.0, 1.0, 1.0 }, ws.rot, S.meshes.orb_wreck_m, m.ship_m, false))
            add(spawn_mesh(S.pk.orbital, nil, "orb_wreck_g_" .. i, ws.pos, { 1.0, 1.0, 1.0 }, ws.rot, S.meshes.orb_wreck_g, m.amb, false))
        end
    end
    S.orb_freighters = {}
    if S.meshes.orb_freighter then
        local fr_specs = { { x = -24.5, y = -2.5, z = 182.0, vz = -9.5, yaw = 0.0 }, { x = 25.0, y = 5.5, z = 44.0, vz = 8.5, yaw = 180.0 } }
        for i = 1, #fr_specs do
            local fs = fr_specs[i]
            local frr = add(eng.scene.spawn("orb_fr_r_" .. i))
            eng.scene.set_pocket(frr, S.pk.orbital); eng.scene.set_pos(frr, fs.x, fs.y, fs.z); eng.scene.set_rot_deg(frr, 0.0, fs.yaw, 0.0)
            add(spawn_mesh(S.pk.orbital, frr, "orb_fr_" .. i, { 0.0, 0.0, 0.0 }, { 1.0, 1.0, 1.0 }, nil, S.meshes.orb_freighter, m.ship, false))
            add(spawn_mesh(S.pk.orbital, frr, "orb_fr_m_" .. i, { 0.0, 0.0, 0.0 }, { 1.0, 1.0, 1.0 }, nil, S.meshes.orb_freighter_m, m.ship_m, false))
            add(spawn_mesh(S.pk.orbital, frr, "orb_fr_g_" .. i, { 0.0, 0.0, 0.0 }, { 1.0, 1.0, 1.0 }, nil, S.meshes.orb_freighter_g, m.amb, false))
            S.orb_freighters[i] = { ent = frr, x = fs.x, y = fs.y, z = fs.z, vz = fs.vz }
        end
    end
    S.orb_streaks = {}
    if S.meshes.orb_streak_g then
        local st_offs = { { -5.4, 3.6 }, { 5.4, 3.6 }, { -7.2, 1.2 }, { 7.2, 1.2 }, { -4.4, -1.0 }, { 4.4, -1.0 } }
        for i = 1, #st_offs do
            local se = add(spawn_mesh(S.pk.orbital, nil, "orb_streak_" .. i, { 0.0, -180.0, 0.0 }, { 1.0, 1.0, 1.0 }, nil, S.meshes.orb_streak_g, m.streak, false))
            S.orb_streaks[i] = { ent = se, ox = st_offs[i][1], oy = st_offs[i][2], phase = (i - 1) / #st_offs }
        end
    end
    S.orb_ents = ents
end

-- ---------------------------------------------------------------------------
-- 7. Build Infinite Procedural Planet Frontier (Sliding Ground + ∞ Sectors + Stronghold)
-- ---------------------------------------------------------------------------
local VOX_BP_ORDER = { "hq_stepped", "twin_silo", "courtyard", "arch_gate", "fort_bunker", "comm_spire" }

local function spawn_biome_landmark(pid, b_id, x, z, yaw, mat_ship, mat_m, mat_glow, add_fn)
    local rot = { 0.0, yaw or 0.0, 0.0 }
    if (b_id == "water" or b_id == "swamp") and S.meshes.pl_oilrig then
        add_fn(spawn_mesh(pid, nil, "lm_rig",  { x, 0.0, z }, { 1.0, 1.0, 1.0 }, rot, S.meshes.pl_oilrig, mat_ship, true))
        add_fn(spawn_mesh(pid, nil, "lm_rigm", { x, 0.0, z }, { 1.0, 1.0, 1.0 }, rot, S.meshes.pl_oilrig_m, mat_m, false))
    elseif (b_id == "horror_moon" or b_id == "glacial") and S.meshes.pl_obelisk then
        add_fn(spawn_mesh(pid, nil, "lm_ob",  { x, 0.0, z }, { 1.0, 1.0, 1.0 }, rot, S.meshes.pl_obelisk, mat_ship, true))
        add_fn(spawn_mesh(pid, nil, "lm_obg", { x, 0.0, z }, { 1.0, 1.0, 1.0 }, rot, S.meshes.pl_obelisk_g, mat_glow, false))
    elseif (b_id == "volcanic" or b_id == "desert") and S.meshes.pl_smelter then
        add_fn(spawn_mesh(pid, nil, "lm_sm",  { x, 0.0, z }, { 1.0, 1.0, 1.0 }, rot, S.meshes.pl_smelter, mat_ship, true))
        add_fn(spawn_mesh(pid, nil, "lm_smm", { x, 0.0, z }, { 1.0, 1.0, 1.0 }, rot, S.meshes.pl_smelter_m, mat_m, false))
        add_fn(spawn_mesh(pid, nil, "lm_smg", { x, 0.0, z }, { 1.0, 1.0, 1.0 }, rot, S.meshes.pl_smelter_g, mat_glow, false))
    elseif S.meshes.pl_gantry_crane then
        add_fn(spawn_mesh(pid, nil, "lm_gc",  { x, 0.0, z }, { 1.0, 1.0, 1.0 }, rot, S.meshes.pl_gantry_crane, mat_ship, true))
        add_fn(spawn_mesh(pid, nil, "lm_gcm", { x, 0.0, z }, { 1.0, 1.0, 1.0 }, rot, S.meshes.pl_gantry_crane_m, mat_m, false))
    end
end

function A.update_planet_streaming(wx, wz)
    if S.arena and S.arena.active then return end
    local pl = S.solar and S.solar.planets[S.selected_planet or 1]
    if not pl or not S.pl_ground_tiles or #S.pl_ground_tiles < 9 then return end
    local pid = S.pk.planet
    local b = pl.biome
    local g_y = b.water and -0.58 or -0.25

    -- 1. Snap 3x3 240m UV-tiled ground collider grid + 4.2km mountain horizon skirt around (wx, wz) (zero seam, zero cutoff!)
    local tile_sz = 240.0
    local gx0 = math.floor(wx / tile_sz + 0.5) * tile_sz
    local gz0 = math.floor(wz / tile_sz + 0.5) * tile_sz
    if gx0 ~= S.pl_snap_gx or gz0 ~= S.pl_snap_gz then
        S.pl_snap_gx, S.pl_snap_gz = gx0, gz0
        local ti = 1
        for dz = -1, 1 do
            for dx = -1, 1 do
                eng.scene.set_pos(S.pl_ground_tiles[ti], gx0 + dx * tile_sz, g_y, gz0 + dz * tile_sz)
                ti = ti + 1
            end
        end
        if S.pl_horizon_ent then
            eng.scene.set_pos(S.pl_horizon_ent, gx0, g_y + 0.18, gz0)
        end
    end

    -- 2. Infinite Coordinate-Hashed 160m Frontier Sector Streamer (0 runtime GPU mesh allocations!)
    local sec_sz = 160.0
    local csx = math.floor(wx / sec_sz + 0.5)
    local csz = math.floor(wz / sec_sz + 0.5)
    S.pl_sectors = S.pl_sectors or {}
    S.salvage_claimed = S.salvage_claimed or {}

    for key, sec in pairs(S.pl_sectors) do
        if math.abs(sec.sx - csx) > 1 or math.abs(sec.sz - csz) > 1 then
            for i = #(sec.ents or {}), 1, -1 do eng.scene.despawn(sec.ents[i]) end
            S.pl_sectors[key] = nil
        end
    end

    local pm = S.js_mats or {}
    local gtex = S.texs.biomes[b.tex] or S.texs.rivets
    local mat_rock = { tex = gtex, color = { b.ground[1] * 1.12, b.ground[2] * 1.08, b.ground[3] * 1.04, 1.0 }, roughness = 0.86, cast_shadow = true }
    local mat_ship = pm.ship or { tex = S.texs.ship_trim, color = { 0.88, 0.90, 0.94, 1.0 }, metallic = 0.48, roughness = 0.42 }
    local mat_m    = pm.ship_m or { tex = S.texs.ship_trim, color = { 0.92, 0.94, 0.98, 1.0 }, metallic = 0.86, roughness = 0.20 }
    local mat_cy   = pm.cyan or { color = { 0.24, 0.95, 1.0, 1.0 }, emissive = { 0.40, 2.1, 2.6 }, roughness = 0.10 }
    local mat_amb  = pm.amb  or { color = { 1.0, 0.65, 0.18, 1.0 }, emissive = { 2.0, 1.1, 0.25 }, roughness = 0.12 }

    for dz = -1, 1 do
        for dx = -1, 1 do
            local sx, sz = csx + dx, csz + dz
            local is_core = (sx == 0 and sz >= -2 and sz <= 0)
            local key = tostring(sx) .. ":" .. tostring(sz)
            if (not is_core) and (not S.pl_sectors[key]) then
                local h = math.abs(eng.gen.seed_coord(pl.seed, "fsec", sx, sz))
                local cx, cz = sx * sec_sz, sz * sec_sz
                local sents = {}
                local function add_se(e) sents[#sents + 1] = e; return e end

                -- Natural canyon mesa / ridge formation per frontier sector
                local ox1 = ((h % 71) - 35) * 1.35
                local oz1 = ((math.floor(h / 71) % 71) - 35) * 1.35
                local mh1 = 8.0 + (h % 6) * 1.2
                local mw1 = 18.0 + (h % 5) * 2.4
                local use_mesa = ((sx + sz) % 2 == 0)
                add_se(spawn_mesh(pid, nil, "fs_ms_" .. key, { cx + ox1, mh1 * 0.5, cz + oz1 },
                    { mw1, mh1, use_mesa and mw1 or 10.5 }, { 0.0, (h % 12) * 30.0, 0.0 },
                    use_mesa and (S.meshes.pl_mesa or S.meshes.box) or (S.meshes.pl_ridge or S.meshes.box), mat_rock, true))

                -- Biome signature landmark in key frontier sectors
                if (math.abs(sx) % 2 == 1) and (math.abs(sz) % 2 == 0) then
                    local lg = (pl.biome_id == "volcanic" or pl.biome_id == "desert") and mat_amb or mat_cy
                    spawn_biome_landmark(pid, pl.biome_id, cx - ox1 * 0.5, cz + oz1 * 0.5 - 32.0, (h % 8) * 45.0, mat_ship, mat_m, lg, add_se)
                end

                -- Frontier Salvage Supply Pod (+1,500 C-Bills & +20 armor patch when discovered!)
                local sal = nil
                if ((math.abs(sx * 7 + sz * 13) % 3) == 0) and (not S.salvage_claimed[key]) and S.meshes.pl_vip_pod then
                    local px, pz = cx + ((h % 31) - 15) * 1.6, cz - ((math.floor(h / 31) % 31) - 15) * 1.6
                    local pe = add_se(spawn_mesh(pid, nil, "fs_sal_" .. key, { px, 0.0, pz }, { 0.76, 0.76, 0.76 }, nil, S.meshes.pl_vip_pod_g or S.meshes.pl_vip_pod, mat_cy, false))
                    sal = { key = key, x = px, z = pz, ent = pe }
                end
                S.pl_sectors[key] = { sx = sx, sz = sz, ents = sents, salvage = sal }
            end
        end
    end

    -- Check Frontier Salvage Pod pickup by Mech or EVA pilot!
    local pmech = S.squad and S.career and S.squad[S.career.active_crew]
    for _, sec in pairs(S.pl_sectors) do
        local sal = sec.salvage
        if sal and not S.salvage_claimed[sal.key] and eng.math.dist3(wx, 0, wz, sal.x, 0, sal.z) <= 9.5 then
            S.salvage_claimed[sal.key] = true
            if sal.ent then eng.scene.set_scale(sal.ent, 0.01, 0.01, 0.01) end
            if sal.glow then eng.scene.set_scale(sal.glow, 0.01, 0.01, 0.01) end
            sec.salvage = nil
            if S.career then S.career.cbills = S.career.cbills + 1500 end
            if pmech and pmech.alive then A.heal_weakest_zone(pmech, 20.0) end
            emit_sfx("chime", S.sfx and S.sfx.chime, sal.x, 2.0, sal.z, pid)
            say(eng.i18n.t("quips_salvage"), 3.8)
        end
    end
end

function A.build_planet_surface(pl)
    A.sync_orbital_visuals(false)
    A.sync_jumpship_visuals(nil)
    A.sync_dropship_visuals(false)
    S.planet_needs_build = false
    clear_planet_visuals()
    S.voxels = {}
    S.beacons = {}
    S.vip = nil
    S.flashes = {}
    S.salvage_claimed = {}
    S.squad_order = "escort"
    S.hold_x, S.hold_z = 0.0, 38.0
    S.nuke_shake_t = 0.0
    S.collateral_cbills = 0
    S.nuke_type = S.nuke_type or "fission"
    S.wind_x = (pl.biome_id == "desert") and (((pl.seed % 2 == 0) and 1.0 or -1.0) * 4.5) or 0.0
    S.ecm_jammed, S.ecm_said, S.hotdrop_done = false, false, false
    S.pylon_beam_acc, S.vent_cd = 0.0, 5.5

    local b = pl.biome
    local pid = S.pk.planet
    eng.math.seed(pl.seed)
    eng.fx.sky(eng, b.sky, { pocket = pid })
    eng.render.set_retro({
        preset = "lowres_realism", pixel_height = 360, sharp_upscale = 1,
        ssao = 0.78, volumetric_fog = 0.48, fog_sun_scatter = 0.65,
        fog_density = b.fog_density * 0.72, fog_color = b.fog_color, fog_height = 6.5, bloom = 0.46,
    })
    eng.render.set_parallax({
        { kind = "mountains", height = 0.18, speed = 0.04, color = { b.fog_color[1] * 0.72, b.fog_color[2] * 0.72, b.fog_color[3] * 0.76, 0.90 }, seed = pl.seed + 1 },
        { kind = (pl.biome_id == "megacity") and "city" or "hills", height = 0.11, speed = 0.09, color = { b.ground[1] * 0.55, b.ground[2] * 0.55, b.ground[3] * 0.58, 0.95 }, seed = pl.seed + 7 },
    }, pid)
    if not S.planet_sun_light then
        S.planet_sun_light = eng.render.add_light({ type = "dir", pocket = pid, dir = { -0.58, -0.50, -0.64 }, color = b.sun, shadow = true })
    else
        eng.render.set_light(S.planet_sun_light, { pocket = pid, dir = { -0.58, -0.50, -0.64 }, color = b.sun })
    end
    if b.water then
        eng.fx.water(eng, b.water, { level = -0.25 })
        eng.physics.set_fluid(pid, -0.25, 1000.0, 2.2, 0.6, 0.0, true)
    else
        eng.render.set_water(false)
        eng.physics.set_fluid(pid, -50.0, 1000.0, 0.0, 0.0, 0.0, false)
    end
    eng.physics.set_gravity(pid, 0.0, -9.81 * b.gravity_g, 0.0)
    if eng.physics.set_wind then eng.physics.set_wind(pid, S.wind_x, 0.0, 0.0) end
    if eng.sim.set_wind then eng.sim.set_wind(S.wind_x, 0.0, 0.0, pid) end

    -- 1. Planetary climate/geology model + Seamless Sliding 3x3 240m Ground Grid (720x720m floor) & 4.2km Mountain Horizon Skirt!
    S.gen_planet = eng.gen.planet({ seed = pl.seed, tier = "hydrological", radius_km = 5200 })
    local function add_pe(e) S.planet_ents[#S.planet_ents + 1] = e; return e end
    local gtex = S.texs.biomes[b.tex] or S.texs.rivets
    local g_y = b.water and -0.58 or -0.25
    local gmat = { tex = gtex, color = b.ground, roughness = 0.84 }
    local gmesh = S.meshes.pl_ground_tile or S.meshes.box
    S.pl_ground_tiles = {}
    for dz = -1, 1 do
        for dx = -1, 1 do
            S.pl_ground_tiles[#S.pl_ground_tiles + 1] = add_pe(spawn_mesh(pid, nil, "pl_gt_" .. (#S.pl_ground_tiles + 1),
                { dx * 240.0, g_y, dz * 240.0 }, { 240.0, 0.5, 240.0 }, nil, gmesh, gmat, true))
        end
    end
    S.pl_snap_gx, S.pl_snap_gz = 0.0, 0.0
    if S.meshes.pl_horizon_skirt then
        S.pl_horizon_ent = add_pe(spawn_mesh(pid, nil, "pl_hskirt", { 0.0, g_y + 0.18, 0.0 }, { 1.0, 1.0, 1.0 }, nil, S.meshes.pl_horizon_skirt,
            { tex = gtex, color = { b.ground[1] * 0.92, b.ground[2] * 0.90, b.ground[3] * 0.90, 1.0 }, roughness = 0.92 }, false))
    end
    if b.water then
        add_pe(spawn_box(pid, nil, "pl_lz_isl", { 0.0, -0.25, 52.0 }, { 44.0, 0.5, 46.0 }, S.meshes.box, { tex = S.texs.rivets, color = { 0.44, 0.48, 0.52, 1.0 }, roughness = 0.7 }, true))
        add_pe(spawn_box(pid, nil, "pl_isle_ap", { 0.0, -0.25, -95.0 }, { 34.0, 0.5, 38.0 }, S.meshes.box, { tex = gtex, color = b.ground, roughness = 0.8 }, true))
        add_pe(spawn_box(pid, nil, "pl_isle_sh", { 0.0, -0.25, -205.0 }, { 92.0, 0.5, 110.0 }, S.meshes.box, { tex = gtex, color = b.ground, roughness = 0.8 }, true))
    end

    local pm = S.js_mats or {}
    local mat_pl_ship = pm.ship or { tex = S.texs.ship_trim, normal_tex = S.texs.ship_trim_n, color = { 0.88, 0.90, 0.94, 1.0 }, metallic = 0.48, roughness = 0.42 }
    local mat_pl_m    = pm.ship_m or { tex = S.texs.ship_trim, normal_tex = S.texs.ship_trim_n, color = { 0.92, 0.94, 0.98, 1.0 }, metallic = 0.86, roughness = 0.20 }
    local mat_pl_amb  = pm.amb or { color = { 1.0, 0.65, 0.18, 1.0 }, emissive = { 2.0, 1.1, 0.25 }, roughness = 0.12 }
    local mat_pl_em   = pm.em  or { color = { 0.22, 1.0, 0.62, 1.0 }, emissive = { 0.35, 2.2, 1.15 }, roughness = 0.12 }
    local mat_pl_red  = pm.red or { color = { 1.0, 0.20, 0.14, 1.0 }, emissive = { 2.4, 0.30, 0.18 }, roughness = 0.12 }
    local mat_pl_cy   = pm.cyan or { color = { 0.24, 0.95, 1.0, 1.0 }, emissive = { 0.40, 2.1, 2.6 }, roughness = 0.10 }
    local mat_rock    = { tex = gtex, color = { b.ground[1] * 1.12, b.ground[2] * 1.08, b.ground[3] * 1.04, 1.0 }, roughness = 0.86, cast_shadow = true }

    -- 2. Sector (0, 0) Calm Drop Zone (z = +56) + Sector (0, -1) Canyon Approach Mesas & Barricades (z = -42..-130)!
    if S.meshes.pl_lz_pad then
        add_pe(spawn_mesh(pid, nil, "pl_lz_p",  { 0.0, 0.01, 56.0 }, { 1.0, 1.0, 1.0 }, nil, S.meshes.pl_lz_pad, mat_pl_ship, false))
        add_pe(spawn_mesh(pid, nil, "pl_lz_pm", { 0.0, 0.01, 56.0 }, { 1.0, 1.0, 1.0 }, nil, S.meshes.pl_lz_pad_m, mat_pl_m, false))
        S.lz_pad_glow = add_pe(spawn_mesh(pid, nil, "pl_lz_pg", { 0.0, 0.01, 56.0 }, { 1.0, 1.0, 1.0 }, nil, S.meshes.pl_lz_pad_g,
            S.dropship_landed and mat_pl_em or mat_pl_amb, false))
    end
    for mi, mp in ipairs({
        { -38.0, -52.0, 22.0, 9.5, 18.0 }, {  38.0, -58.0, 24.0, 11.0, -25.0 },
        { -34.0, -122.0, 20.0, 8.5, 42.0 }, {  36.0, -128.0, 22.0, 10.0, -35.0 },
    }) do
        local mmesh = (mi % 2 == 1) and (S.meshes.pl_mesa or S.meshes.box) or (S.meshes.pl_ridge or S.meshes.box)
        add_pe(spawn_mesh(pid, nil, "pl_cyn_" .. mi, { mp[1], mp[4] * 0.5, mp[2] }, { mp[3], mp[4], mp[3] * 0.85 }, { 0.0, mp[5], 0.0 }, mmesh, mat_rock, true))
    end
    if S.meshes.pl_barricade then
        for bi, bp in ipairs({ { -18.0, -68.0, 16.0 }, { 18.0, -104.0, -18.0 } }) do
            add_pe(spawn_mesh(pid, nil, "pl_bar_" .. bi,  { bp[1], 0.0, bp[2] }, { 1.0, 1.0, 1.0 }, { 0.0, bp[3], 0.0 }, S.meshes.pl_barricade, mat_pl_ship, false))
            add_pe(spawn_mesh(pid, nil, "pl_barm_" .. bi, { bp[1], 0.0, bp[2] }, { 1.0, 1.0, 1.0 }, { 0.0, bp[3], 0.0 }, S.meshes.pl_barricade_m, mat_pl_m, false))
        end
    end

    -- 2b. Shootable Cryo-Nitrogen Silos (cyan) & Volatile Promethium Silos (orange) across Picket & Stronghold!
    S.hazard_silos = {}
    local silo_specs = {
        { -20.0, -110.0, "cryo" }, {  20.0, -126.0, "fuel" },
        {  22.0, -198.0, "cryo" }, { -22.0, -214.0, "fuel" },
    }
    local smesh = S.meshes.pl_cryo_silo or S.meshes.cyl
    local sgmesh = S.meshes.pl_cryo_silo_g or S.meshes.cyl
    for si = 1, #silo_specs do
        local sp = silo_specs[si]
        local sr = add_pe(eng.scene.spawn("pl_silo_r_" .. si))
        eng.scene.set_pocket(sr, pid); eng.scene.set_pos(sr, sp[1], 0.0, sp[2])
        add_pe(spawn_mesh(pid, sr, "pl_silo_" .. si,  { 0.0, 0.0, 0.0 }, { 1.0, 1.0, 1.0 }, nil, smesh, mat_pl_ship, false))
        add_pe(spawn_mesh(pid, sr, "pl_silog_" .. si, { 0.0, 0.0, 0.0 }, { 1.0, 1.0, 1.0 }, nil, sgmesh, (sp[3] == "cryo") and mat_pl_cy or mat_pl_amb, false))
        S.hazard_silos[si] = { root = sr, x = sp[1], z = sp[2], kind = sp[3], hp = 35.0, alive = true }
    end

    -- 3. Sector (0, -2) Corporate Stronghold (z = -142..-250): AA Batteries, 6 Multi-Shape Voxel Towers & Biome Landmark!
    S.aa_turrets = {}
    if S.meshes.pl_aa_turret then
        for ai, ap in ipairs({ { -34.0, -142.0, 165.0 }, { 34.0, -142.0, -165.0 }, { 0.0, -248.0, 180.0 } }) do
            local ar = add_pe(eng.scene.spawn("pl_aa_r_" .. ai))
            eng.scene.set_pocket(ar, pid); eng.scene.set_pos(ar, ap[1], 0.0, ap[2]); eng.scene.set_rot_deg(ar, 0.0, ap[3], 0.0)
            add_pe(spawn_mesh(pid, ar, "pl_aa_" .. ai,  { 0.0, 0.0, 0.0 }, { 1.0, 1.0, 1.0 }, nil, S.meshes.pl_aa_turret, mat_pl_ship, false))
            local abm = add_pe(spawn_mesh(pid, ar, "pl_aam_" .. ai, { 0.0, 0.0, 0.0 }, { 1.0, 1.0, 1.0 }, nil, S.meshes.pl_aa_turret_m, mat_pl_m, false))
            local ag  = add_pe(spawn_mesh(pid, ar, "pl_aag_" .. ai, { 0.0, 0.0, 0.0 }, { 1.0, 1.0, 1.0 }, nil, S.meshes.pl_aa_turret_g, mat_pl_red, false))
            S.aa_turrets[ai] = { root = ar, barrels = abm, glow = ag, x = ap[1], z = ap[2], hp = 80.0, alive = true }
        end
    end
    spawn_biome_landmark(pid, pl.biome_id, -42.0, -205.0, 30.0, mat_pl_ship, mat_pl_m,
        (pl.biome_id == "volcanic" or pl.biome_id == "desert") and mat_pl_amb or mat_pl_cy, add_pe)

    local bldg_coords = {
        { -24, -185, 1 }, { 24, -185, 2 }, { -28, -232, 3 },
        {  28, -232, 4 }, { -16, -148, 5 }, { 16, -148, 6 },
    }
    local bps = S.data.voxel_blueprints or {}
    for i = 1, #bldg_coords do
        local bc = bldg_coords[i]
        local bpk = VOX_BP_ORDER[bc[3]]
        local bp = bps[bpk]
        local layers = bp and bp.layers or ((i <= 4) and S.data.voxel_tower or S.data.voxel_bunker)
        local sx = bp and bp.sx or ((i <= 4) and 8 or 6)
        local sz = bp and bp.sz or ((i <= 4) and 8 or 6)
        local sy = #layers
        local vs = bp and bp.vs or ((i <= 4) and 1.35 or 1.25)
        local mid, vid = eng.asset.voxel_ascii(layers, sx, sy, sz, vs)
        local ve = eng.scene.spawn("vox_bldg_" .. i)
        eng.scene.set_pocket(ve, pid)
        eng.scene.set_pos(ve, bc[1], 0.0, bc[2])
        eng.scene.set_mesh(ve, mid, { color = b.vox_col, metallic = 0.25, roughness = 0.70, cast_shadow = true })
        eng.physics.add_body(ve, { shape = "voxel", motion = "static", pocket = pid, voxel_id = vid })
        add_pe(ve)
        local sign_e = nil
        if (i == 1 or i == 2) and S.texs.sign_corpnuke then
            sign_e = add_pe(spawn_mesh(pid, nil, "vox_sign_" .. i,
                { bc[1] + sx * vs * 0.5, sy * vs + 1.45, bc[2] + sz * vs - 0.25 }, { 7.6, 2.5, 0.24 }, nil, S.meshes.box,
                { tex = S.texs.sign_corpnuke, color = { 1.50, 1.50, 1.50, 1.0 }, roughness = 0.20 }, false))
        end
        S.voxels[i] = { ent = ve, vid = vid, x = bc[1], z = bc[2], sx = sx, sy = sy, sz = sz, vs = vs, hits = 0, sign_ent = sign_e }
    end

    -- 4. Procedural Flora lining the approach corridor + Volcanic magma pool
    for i = 1, 4 do
        local fx = ((i % 2 == 0) and 1 or -1) * (44.0 + (i * 3.5))
        local fz = 20.0 - i * 48.0
        local fl = eng.gen.spawn_flora(eng, {
            seed = eng.gen.seed_derive(pl.seed, "flora", i),
            temp_c = b.temp_c, moisture = b.moisture, gravity_g = b.gravity_g,
            fantasy = (pl.biome_id == "horror_moon" or pl.biome_id == "glacial") and 0.85 or 0.15,
            pos = { fx, 0.0, fz }, pocket = "planet",
        })
        add_pe(fl.entity)
    end
    if pl.biome_id == "volcanic" then
        add_pe(spawn_box(pid, nil, "volc_magma", { 0.0, 0.03, -205.0 }, { 16.0, 0.06, 12.0 }, S.meshes.box, eng.fx.material("lava"), false))
    end

    -- 5. Systemic Chemistry Fuel Depot (eng.sim) + Hard-Surface Refinery Containment Rig inside Stronghold!
    eng.sim.init({ gx = 8, gy = 4, gz = 8, cell_size = 0.75, origin = { -3.0, 0.0, -208.0 }, pocket = pid })
    eng.sim.fill_box(0, 0, 0, 7, 0, 7, "stone", pid)
    eng.sim.fill_box(2, 1, 2, 5, 1, 5, "oil", pid)
    eng.sim.fill_box(3, 2, 3, 4, 2, 4, "wood", pid)
    S.sim_ent = eng.scene.spawn("fuel_depot_sim")
    eng.scene.set_pocket(S.sim_ent, pid)
    eng.scene.set_pos(S.sim_ent, -3.0, 0.0, -208.0)
    eng.scene.set_mesh(S.sim_ent, eng.sim.build_mesh(true, pid), { color = { 1, 1, 1, 1 }, roughness = 0.78 })
    add_pe(S.sim_ent)
    if S.meshes.pl_fuel_rig then
        add_pe(spawn_mesh(pid, nil, "pl_frig",  { 0.0, 0.0, -205.0 }, { 1.0, 1.0, 1.0 }, nil, S.meshes.pl_fuel_rig, mat_pl_ship, false))
        add_pe(spawn_mesh(pid, nil, "pl_frigm", { 0.0, 0.0, -205.0 }, { 1.0, 1.0, 1.0 }, nil, S.meshes.pl_fuel_rig_m, mat_pl_m, false))
    end

    -- 6. Spawn CoreUnit Squad on Calm LZ Apron (all 5 Mechs start cold until player completes 3-step startup!)
    S.squad = {}
    for i = 1, 5 do
        local ox = (i - 3) * 8.2
        local oz = 38.0 + math.abs(i - 3) * 2.5
        local m = A.create_mech_state(i, false, ox, oz, 0.0, S.data, S.career.heatsink_lvl, S.career, 1)
        m.startup_stage = 0
        spawn_mech_visual(m, pid, S.meshes, S.texs, "cu_" .. m.callsign)
        sync_mech_visual(m)
        S.squad[i] = m
    end

    -- 7. Staged Combined-Arms Enemy Deployment (SAUCER Strikers, LOCUST Berserkers, SHADOW ECM Snipers, DREAD & OVERLORD Boss)!
    S.enemies = {}
    local tier = pl.threat_tier or 1
    local ckind = pl.contract.kind
    local want_boss = (ckind == "assassinate") or (tier >= 4)
    local base_foes = (ckind == "fight" or ckind == "assassinate" or ckind == "defense") and 3 or 2
    local n_foes = math.min(5, base_foes + math.floor((tier - 1) / 2))
    local scouts = (n_foes >= 3) and 2 or 1
    for i = 1, n_foes do
        local ex, ez, arch
        if i <= scouts then
            ex = (scouts == 1) and 0.0 or ((i == 1) and -16.0 or 16.0)
            ez = -115.0 - (i - 1) * 9.0
            arch = (i == 2) and "LOCUST" or "SAUCER"
        elseif want_boss and i == n_foes then
            ex, ez, arch = 0.0, -234.0, "OVERLORD"
        elseif i == 3 and (n_foes >= 4 or ckind == "patrol" or ckind == "defense" or ((pl.idx or 1) >= 2 and pl.seed % 2 == 0)) then
            ex, ez, arch = 22.0, -184.0, "SHADOW"
        else
            ex = ((i % 2 == 0) and 1 or -1) * 20.0
            ez = -196.0 - (i - scouts) * 12.0
            arch = "DREAD"
        end
        local em = A.create_mech_state(i, true, ex, ez, 180.0, S.data, 0, nil, tier, arch)
        spawn_mech_visual(em, pid, S.meshes, S.texs, "foe_" .. i)
        sync_mech_visual(em)
        S.enemies[i] = em
    end

    -- 7b. Multi-Phase OVERLORD Boss Shield Generator Pylons (80% DR until destroyed or EMP'd!)
    S.shield_pylons = {}
    if want_boss then
        local py_pts = { { -18.0, -226.0 }, { 18.0, -226.0 }, { 0.0, -248.0 } }
        local n_py = (tier >= 3) and 3 or 2
        local pmesh  = S.meshes.pl_shield_pylon or S.meshes.cyl
        local pmmesh = S.meshes.pl_shield_pylon_m or S.meshes.cyl
        local pgmesh = S.meshes.pl_shield_pylon_g or S.meshes.cyl
        for pi = 1, n_py do
            local px, pz = py_pts[pi][1], py_pts[pi][2]
            local pr = add_pe(eng.scene.spawn("pl_py_r_" .. pi))
            eng.scene.set_pocket(pr, pid); eng.scene.set_pos(pr, px, 0.0, pz)
            add_pe(spawn_mesh(pid, pr, "pl_py_" .. pi,  { 0.0, 0.0, 0.0 }, { 1.0, 1.0, 1.0 }, nil, pmesh, mat_pl_ship, false))
            local pm_e = add_pe(spawn_mesh(pid, pr, "pl_pym_" .. pi, { 0.0, 0.0, 0.0 }, { 1.0, 1.0, 1.0 }, nil, pmmesh, mat_pl_m, false))
            local pg_e = add_pe(spawn_mesh(pid, pr, "pl_pyg_" .. pi, { 0.0, 0.0, 0.0 }, { 1.0, 1.0, 1.0 }, nil, pgmesh, mat_pl_cy, false))
            S.shield_pylons[pi] = { root = pr, metal = pm_e, glow = pg_e, x = px, z = pz, hp = 90.0, alive = true }
        end
    end

    if ckind == "patrol" then
        local pts = { { -26.0, -88.0 }, { 26.0, -168.0 }, { 0.0, -240.0 } }
        for i = 1, #pts do
            local bx, bz = pts[i][1], pts[i][2]
            local be
            if S.meshes.pl_beacon then
                add_pe(spawn_mesh(pid, nil, "patrol_b_" .. i,  { bx, 0.0, bz }, { 1.0, 1.0, 1.0 }, nil, S.meshes.pl_beacon, mat_pl_ship, false))
                add_pe(spawn_mesh(pid, nil, "patrol_bm_" .. i, { bx, 0.0, bz }, { 1.0, 1.0, 1.0 }, nil, S.meshes.pl_beacon_m, mat_pl_m, false))
                be = add_pe(spawn_mesh(pid, nil, "patrol_bg_" .. i, { bx, 0.0, bz }, { 1.0, 1.0, 1.0 }, nil, S.meshes.pl_beacon_g, mat_pl_cy, false))
            else
                be = add_pe(spawn_box(pid, nil, "patrol_bcn_" .. i, { bx, 2.2, bz }, { 1.4, 4.4, 1.4 }, S.meshes.cyl, mat_pl_cy, false))
            end
            S.beacons[i] = { ent = be, x = bx, z = bz, scanned = false }
        end
    elseif ckind == "rescue" then
        if S.meshes.pl_vip_pod then
            local vpr = add_pe(eng.scene.spawn("vip_pod_root"))
            eng.scene.set_pocket(vpr, pid); eng.scene.set_pos(vpr, 0.0, 0.0, -222.0)
            add_pe(spawn_mesh(pid, vpr, "vip_pod_a", { 0.0, 0.0, 0.0 }, { 1.0, 1.0, 1.0 }, nil, S.meshes.pl_vip_pod, mat_pl_ship, false))
            add_pe(spawn_mesh(pid, vpr, "vip_pod_m", { 0.0, 0.0, 0.0 }, { 1.0, 1.0, 1.0 }, nil, S.meshes.pl_vip_pod_m, mat_pl_m, false))
            add_pe(spawn_mesh(pid, vpr, "vip_pod_g", { 0.0, 0.0, 0.0 }, { 1.0, 1.0, 1.0 }, nil, S.meshes.pl_vip_pod_g, mat_pl_em, false))
            S.vip = { ent = vpr, x = 0.0, z = -222.0, rescued = false, hp = 60.0 }
        else
            local vp = add_pe(spawn_box(pid, nil, "vip_pod", { 0.0, 1.5, -222.0 }, { 3.4, 3.0, 3.4 }, S.meshes.box, mat_pl_em, false))
            S.vip = { ent = vp, x = 0.0, z = -222.0, rescued = false, hp = 60.0 }
        end
    elseif ckind == "convoy" then
        S.convoy = {}
        local cmesh = S.meshes.pl_convoy_crawler or S.meshes.box
        local cgmesh = S.meshes.pl_convoy_crawler_g or S.meshes.box
        for ci = 1, 3 do
            local cx, cz = -4.0 + (ci - 2) * 5.0, -132.0 - (ci - 1) * 24.0
            local cr = add_pe(eng.scene.spawn("convoy_r_" .. ci))
            eng.scene.set_pocket(cr, pid); eng.scene.set_pos(cr, cx, 0.0, cz)
            add_pe(spawn_mesh(pid, cr, "convoy_a_" .. ci, { 0.0, 0.0, 0.0 }, { 1.0, 1.0, 1.0 }, nil, cmesh, mat_pl_ship, false))
            local cg = add_pe(spawn_mesh(pid, cr, "convoy_g_" .. ci, { 0.0, 0.0, 0.0 }, { 1.0, 1.0, 1.0 }, nil, cgmesh, mat_pl_amb, false))
            S.convoy[ci] = { root = cr, glow = cg, x = cx, z = cz, vz = -5.6, escape_z = -560.0, hp = 125.0, alive = true }
        end
    elseif ckind == "defense" then
        local tmesh = S.meshes.pl_thumper or S.meshes.cyl
        local tgmesh = S.meshes.pl_thumper_g or S.meshes.cyl
        local tr = add_pe(eng.scene.spawn("thumper_root"))
        eng.scene.set_pocket(tr, pid); eng.scene.set_pos(tr, 0.0, 0.0, -108.0)
        add_pe(spawn_mesh(pid, tr, "thumper_a", { 0.0, 0.0, 0.0 }, { 1.0, 1.0, 1.0 }, nil, tmesh, mat_pl_ship, false))
        local tg = add_pe(spawn_mesh(pid, tr, "thumper_g", { 0.0, 0.0, 0.0 }, { 1.0, 1.0, 1.0 }, nil, tgmesh, mat_pl_cy, false))
        S.thumper = { root = tr, glow = tg, x = 0.0, z = -108.0, hp = 260.0, max_hp = 260.0, timer = 48.0, max_t = 48.0, wave = 1 }
    end

    A.update_planet_streaming(0.0, 38.0)
    S.mission_stats = { kills = 0, limbs = 0, nukes = 0, start_t = S.t or 0.0 }
    S.target_idx = 1
    S.target_zone_idx = 2 -- Default CT; Tab cycles zones/targets
    S.contract_phase = "ACTIVE"
    S.scout_said, S.boss_said, S.mortar_said = false, false, false
    eng.scene.set_pos(S.dropship.entity, 0.0, S.dropship_landed and 0.0 or 28.0, 56.0)
    eng.scene.set_mesh(S.orb_planet_ent, eng.procgen.planet(pl.seed, 42.0, 8, 0.0), { color = b.ground, roughness = 0.78 })
end

-- ---------------------------------------------------------------------------
-- 8. Combat Firing, 3D Plasma/Mortar Salvoes, Mushroom-Cloud Nukes & Flanking AI
-- ---------------------------------------------------------------------------
function A.damage_aa_turret(tur, dmg)
    if not tur or not tur.alive then return false end
    tur.hp = tur.hp - dmg
    if S.fx_sparks then eng.particles.set_pos(S.fx_sparks, tur.x, 3.4, tur.z, S.pk.planet); eng.particles.burst(S.fx_sparks, 14) end
    if tur.hp > 0.0 then return false end
    tur.alive = false
    if tur.barrels then eng.scene.set_pos(tur.barrels, 0.0, -90.0, 0.0) end
    if tur.glow then eng.scene.set_pos(tur.glow, 0.0, -90.0, 0.0) end
    emit_sfx("boom", S.sfx and S.sfx.boom, tur.x, 3.5, tur.z, S.pk.planet)
    if S.fx_fire then eng.particles.set_pos(S.fx_fire, tur.x, 3.2, tur.z, S.pk.planet); eng.particles.burst(S.fx_fire, 28) end
    if S.fx_smoke then eng.particles.set_pos(S.fx_smoke, tur.x, 4.0, tur.z, S.pk.planet); eng.particles.burst(S.fx_smoke, 22) end
    if S.career then S.career.cbills = S.career.cbills + 600 end
    say(eng.i18n.t("quips_aa_kill"), 3.8)
    return true
end

function A.damage_shield_pylon(py, dmg)
    if not py or not py.alive then return false end
    py.hp = py.hp - dmg
    if S.fx_sparks then eng.particles.set_pos(S.fx_sparks, py.x, 5.5, py.z, S.pk.planet); eng.particles.burst(S.fx_sparks, 16) end
    if py.hp > 0.0 then return false end
    py.alive = false
    if py.metal then eng.scene.set_pos(py.metal, 0.0, -90.0, 0.0) end
    if py.glow then eng.scene.set_pos(py.glow, 0.0, -90.0, 0.0) end
    emit_sfx("boom", S.sfx and S.sfx.boom, py.x, 5.0, py.z, S.pk.planet)
    if S.fx_fire then eng.particles.set_pos(S.fx_fire, py.x, 4.5, py.z, S.pk.planet); eng.particles.burst(S.fx_fire, 26) end
    if S.career then S.career.cbills = S.career.cbills + 400 end
    say(eng.i18n.t("quips_pylon_down"), 3.6)
    return true
end

function A.damage_hazard_silo(silo, dmg)
    if not silo or not silo.alive then return false end
    silo.hp = silo.hp - dmg
    local pid = S.pk.planet
    if S.fx_sparks then eng.particles.set_pos(S.fx_sparks, silo.x, 3.0, silo.z, pid); eng.particles.burst(S.fx_sparks, 10) end
    if silo.hp > 0.0 then return false end
    silo.alive = false
    if silo.root then eng.scene.set_scale(silo.root, 0.01, 0.01, 0.01) end
    emit_sfx("boom", S.sfx and S.sfx.boom, silo.x, 3.0, silo.z, pid)
    if silo.kind == "cryo" then
        if S.fx_smoke then eng.particles.set_pos(S.fx_smoke, silo.x, 2.5, silo.z, pid); eng.particles.burst(S.fx_smoke, 30) end
        for i = 1, #(S.squad or {}) do
            local m = S.squad[i]
            if m.alive and eng.math.dist3(silo.x, 0, silo.z, m.x, 0, m.z) <= 18.0 then
                m.heat = math.max(0.0, m.heat - 50.0)
                m.shutdown_t = 0.0
            end
        end
        for i = 1, #(S.enemies or {}) do
            local em = S.enemies[i]
            if em.alive and eng.math.dist3(silo.x, 0, silo.z, em.x, 0, em.z) <= 18.0 then
                em.cryo_t = 4.5
                em.alerted = true
            end
        end
        say(eng.i18n.t("quips_cryo_silo"), 3.6)
    else
        eng.physics.blast(pid, silo.x, 2.0, silo.z, 16.0, 26.0)
        if S.fx_fire then eng.particles.set_pos(S.fx_fire, silo.x, 2.5, silo.z, pid); eng.particles.burst(S.fx_fire, 38) end
        S.molten_zones = S.molten_zones or {}
        if #S.molten_zones >= 4 then table.remove(S.molten_zones, 1) end
        S.molten_zones[#S.molten_zones + 1] = { x = silo.x, z = silo.z, rad = 11.0, heat_rate = 24.0, t = 10.0 }
        for i = 1, #(S.enemies or {}) do
            local em = S.enemies[i]
            if em.alive and eng.math.dist3(silo.x, 0, silo.z, em.x, 0, em.z) <= 16.0 then
                em.alerted = true
                A.resolve_directional_hit(silo.x, silo.z, false, em, "CT", 38.0, pid, 24.0)
            end
        end
        say(eng.i18n.t("quips_fuel_silo"), 3.6)
    end
    return true
end

function A.damage_convoy_crawler(cr, dmg)
    if not cr or not cr.alive then return false end
    cr.hp = cr.hp - dmg
    local pid = S.pk.planet
    if S.fx_sparks then eng.particles.set_pos(S.fx_sparks, cr.x, 2.8, cr.z, pid); eng.particles.burst(S.fx_sparks, 14) end
    if cr.hp > 0.0 then return false end
    cr.alive = false
    if cr.root then
        eng.scene.set_pos(cr.root, cr.x, -0.9, cr.z)
        eng.scene.set_rot_deg(cr.root, 6.0, 0.0, 18.0)
    end
    if cr.glow then eng.scene.set_pos(cr.glow, 0.0, -90.0, 0.0) end
    emit_sfx("boom", S.sfx and S.sfx.boom, cr.x, 2.5, cr.z, pid)
    if S.fx_fire then eng.particles.set_pos(S.fx_fire, cr.x, 2.5, cr.z, pid); eng.particles.burst(S.fx_fire, 32) end
    if S.career then S.career.cbills = S.career.cbills + 1200 end
    return true
end

function A.trigger_hotdrop(hx, hz)
    if S.hotdrop_done or S.hotdrop then return false end
    S.hotdrop_done = true
    local pid = S.pk.planet
    local pm = S.js_mats or {}
    local ents = {}
    local dr = eng.scene.spawn("corp_hotdrop")
    eng.scene.set_pocket(dr, pid)
    eng.scene.set_pos(dr, hx, 56.0, hz)
    ents[#ents + 1] = dr
    if S.meshes and S.meshes.dropship then
        ents[#ents + 1] = spawn_mesh(pid, dr, "chd_body", { 0, 0, 0 }, { 1.18, 1.18, 1.18 }, nil, S.meshes.dropship,
            pm.ship or { color = { 0.42, 0.40, 0.46, 1.0 }, roughness = 0.45 }, false)
    end
    if S.meshes and S.meshes.dropship_g then
        ents[#ents + 1] = spawn_mesh(pid, dr, "chd_glow", { 0, 0, 0 }, { 1.18, 1.18, 1.18 }, nil, S.meshes.dropship_g,
            pm.red or { color = { 1.0, 0.20, 0.14, 1.0 }, emissive = { 2.8, 0.30, 0.18 }, roughness = 0.10 }, false)
    end
    S.hotdrop = { root = dr, ents = ents, x = hx, z = hz, t = 0.0, deployed = false }
    emit_sfx("alarm", S.sfx and S.sfx.alarm, hx, 18.0, hz, pid)
    say(eng.i18n.t("quips_hotdrop"), 4.2)
    return true
end

function A.step_hotdrop(dt)
    local hd = S.hotdrop
    if not hd then return end
    hd.t = hd.t + dt
    local pid = S.pk.planet
    if hd.t < 2.8 then
        local y = 56.0 - (hd.t / 2.8) * 51.0
        eng.scene.set_pos(hd.root, hd.x, y, hd.z)
        eng.scene.set_rot_deg(hd.root, 0.0, hd.t * 45.0, 0.0)
    elseif not hd.deployed then
        hd.deployed = true
        eng.scene.set_pos(hd.root, hd.x, 5.0, hd.z)
        if S.fx_smoke then eng.particles.set_pos(S.fx_smoke, hd.x, 1.5, hd.z, pid); eng.particles.burst(S.fx_smoke, 24) end
        local pl = S.solar and S.solar.planets and S.solar.planets[S.selected_planet or 1]
        local tier = (pl and pl.threat_tier) or 1
        local drop_archs = { "LOCUST", "SAUCER" }
        for di = 1, #drop_archs do
            local slot_i = nil
            for k = 1, #(S.enemies or {}) do
                if not S.enemies[k].alive then
                    despawn_mech_visual(S.enemies[k])
                    slot_i = k
                    break
                end
            end
            if (not slot_i) and #(S.enemies or {}) < 5 then
                slot_i = #(S.enemies or {}) + 1
            end
            if slot_i then
                local dx = (di == 1) and -8.5 or 8.5
                local em = A.create_mech_state(slot_i, true, hd.x + dx, hd.z, 180.0, S.data, 0, nil, tier, drop_archs[di])
                em.alerted = true
                spawn_mech_visual(em, pid, S.meshes, S.texs, "hd_foe_" .. slot_i .. "_" .. math.floor((S.t or 0) * 10))
                sync_mech_visual(em)
                S.enemies[slot_i] = em
            end
        end
    elseif hd.t < 5.0 then
        local y = 5.0 + ((hd.t - 2.8) / 2.2) * 58.0
        eng.scene.set_pos(hd.root, hd.x, y, hd.z)
    else
        for i = 1, #(hd.ents or {}) do eng.scene.despawn(hd.ents[i]) end
        S.hotdrop = nil
    end
end

function A.step_planet_hazards_and_contracts(dt)
    local pid = S.pk.planet
    local pl = S.solar and S.solar.planets and S.solar.planets[S.selected_planet or 1]
    local pmech = S.squad and S.career and S.squad[S.career.active_crew]
    local active_run = pmech and pmech.startup_stage >= 3
    A.step_hotdrop(dt)

    -- 1. Boss Shield Pylon energy tether beams onto live OVERLORD!
    S.pylon_beam_acc = (S.pylon_beam_acc or 0.0) + dt
    if S.pylon_beam_acc >= 0.42 then
        S.pylon_beam_acc = 0.0
        local boss = nil
        for i = 1, #(S.enemies or {}) do
            if S.enemies[i].is_boss and S.enemies[i].alive then boss = S.enemies[i]; break end
        end
        if boss then
            for i = 1, #(S.shield_pylons or {}) do
                local py = S.shield_pylons[i]
                if py.alive then
                    spawn_beam(pid, py.x, 8.2, py.z, boss.x, 9.5 + (boss.y or 0.0), boss.z,
                        { 0.28, 0.96, 1.0, 1.0 }, { 0.45, 2.2, 2.8 }, 0.22, 0.36)
                end
            end
        end
    end

    -- 2. Active Biome Weather: Glacial/Swamp storm rain, Desert wind gusts & Volcanic telegraphed magma vents!
    local ar_on = S.arena and S.arena.active
    local skip_vis = S.arena and S.arena.skip_vis
    local bid = ar_on and S.arena.biome_id or (pl and pl.biome_id)
    if bid then
        if (bid == "glacial" or bid == "swamp") and eng.sim.rain and not skip_vis then
            eng.sim.rain(0.65, dt, pid)
        elseif bid == "desert" then
            S.wind_x = math.sin((S.t or 0.0) * 0.35 + ((pl and pl.seed or 7) % 7)) * 4.5
            if eng.physics.set_wind then eng.physics.set_wind(pid, S.wind_x, 0.0, 0.0) end
        elseif bid == "volcanic" and active_run then
            if S.magma_vent then
                local mv = S.magma_vent
                mv.t = mv.t + dt
                if mv.ring_ent then
                    local sc = 7.2 * (0.85 + 0.15 * math.sin(mv.t * 22.0))
                    eng.scene.set_scale(mv.ring_ent, sc, 1.0, sc)
                end
                if mv.t >= 1.8 then
                    if mv.ring_ent then eng.scene.despawn(mv.ring_ent) end
                    emit_sfx("boom", S.sfx and S.sfx.boom, mv.x, 1.0, mv.z, pid)
                    if S.fx_fire and not skip_vis then eng.particles.set_pos(S.fx_fire, mv.x, 1.2, mv.z, pid); eng.particles.burst(S.fx_fire, 32) end
                    for k = 1, #(S.squad or {}) do
                        local m = S.squad[k]
                        if m.alive and (m.y or 0.0) <= 2.5 and eng.math.dist3(mv.x, 0, mv.z, m.x, 0, m.z) <= 7.2 then
                            m.heat = m.heat + 28.0
                            A.apply_zone_damage(m, "LL", 16.0)
                        end
                    end
                    for k = 1, #(S.enemies or {}) do
                        local em = S.enemies[k]
                        if em.alive and eng.math.dist3(mv.x, 0, mv.z, em.x, 0, em.z) <= 7.2 then
                            A.resolve_directional_hit(mv.x, mv.z, false, em, "LL", 18.0, pid, 30.0)
                        end
                    end
                    S.magma_vent = nil
                end
            else
                S.vent_cd = (S.vent_cd or 7.5) - dt
                if S.vent_cd <= 0.0 then
                    S.vent_cd = ar_on and 10.5 or 8.5
                    local vx = pmech.x + eng.math.range(-18.0, 18.0)
                    local vz = pmech.z - eng.math.range(12.0, 32.0)
                    if ar_on then
                        local mr = (S.arena.radius or 76.0) - 14.0
                        local rr = math.sqrt(vx * vx + vz * vz)
                        if rr > mr then vx, vz = vx * (mr / rr), vz * (mr / rr) end
                    end
                    local rmesh = (not skip_vis) and ((S.meshes and S.meshes.fx_danger_ring_g) or (S.meshes and S.meshes.cyl)) or nil
                    local re = rmesh and spawn_mesh(pid, nil, "magma_ring", { vx, 0.07, vz }, { 7.2, 1.0, 7.2 }, nil, rmesh,
                        { color = { 1.0, 0.58, 0.12, 1.0 }, emissive = { 3.2, 1.25, 0.18 }, roughness = 0.10 }, false) or nil
                    S.magma_vent = { x = vx, z = vz, t = 0.0, ring_ent = re }
                end
            end
        end
    end

    -- 3. Precision Salvage Crate pickup (+2,500 C-B, +25 Armor, +1 Mini-Nuke)!
    local rx = (S.stage == "planet_eva") and S.px or (pmech and pmech.x)
    local rz = (S.stage == "planet_eva") and S.pz or (pmech and pmech.z)
    if rx and rz then
        for i = 1, #(S.salvage_crates or {}) do
            local sc = S.salvage_crates[i]
            if (not sc.claimed) and eng.math.dist3(rx, 0, rz, sc.x, 0, sc.z) <= 10.5 then
                sc.claimed = true
                if sc.ent then eng.scene.set_scale(sc.ent, 0.01, 0.01, 0.01) end
                if ar_on then S.arena.score = (S.arena.score or 0) + 500
                elseif S.career then S.career.cbills = S.career.cbills + 2500 end
                if pmech and pmech.alive then
                    A.heal_weakest_zone(pmech, 25.0)
                    pmech.nukes = (pmech.nukes or 0) + 1
                end
                emit_sfx("chime", S.sfx and S.sfx.chime, sc.x, 1.8, sc.z, pid)
                say(eng.i18n.t("quips_prec_salvage"), 3.8)
            end
        end
    end

    -- 4. Kinetic Frontier Contracts: Armored Convoy Crawlers & Seismic Thumper Defense Waves!
    if active_run and (not ar_on) and S.contract_phase == "ACTIVE" then
        for i = 1, #(S.convoy or {}) do
            local cr = S.convoy[i]
            if cr.alive then
                cr.z = cr.z + cr.vz * dt
                if cr.root then eng.scene.set_pos(cr.root, cr.x, 0.0, cr.z) end
            end
        end
        if S.thumper and S.thumper.hp > 0.0 then
            S.thumper.timer = math.max(0.0, S.thumper.timer - dt)
            if S.thumper.root then
                eng.scene.set_pos(S.thumper.root, S.thumper.x, math.abs(math.sin((S.t or 0.0) * 6.0)) * 0.35, S.thumper.z)
            end
            for i = 1, #(S.enemies or {}) do
                if S.enemies[i].alive then S.enemies[i].alerted = true end
            end
            if S.thumper.timer <= 25.0 and S.thumper.wave == 1 then
                S.thumper.wave = 2
                A.trigger_hotdrop(26.0, -142.0)
            end
        end
    end
end

function A.detonate_mini_nuke(x, z, pocket, warhead_kind)
    local nw = S.data.weapons.mini_nuke
    local rad = nw.blast_radius
    local is_emp = (warhead_kind == "emp")
    local rm = S.settings and S.settings.reduced_motion
    local ar_on = S.arena and S.arena.active
    local skip_vis = S.arena and S.arena.skip_vis
    emit_sfx("nuke", S.sfx and S.sfx.nuke, x, 2.0, z, pocket)
    eng.physics.blast(pocket, x, 2.0, z, rad * 1.4, is_emp and 18.0 or 36.0)
    if not skip_vis then
        if not is_emp then
            eng.particles.set_pos(S.fx_fire, x, 2.0, z, pocket); eng.particles.burst(S.fx_fire, rm and 16 or 64)
            eng.particles.set_pos(S.fx_smoke, x, 4.5, z, pocket); eng.particles.burst(S.fx_smoke, rm and 18 or 48)
        end
        eng.particles.set_pos(S.fx_sparks, x, 2.5, z, pocket); eng.particles.burst(S.fx_sparks, rm and 14 or 48)
        if not rm then
            S.flashes[#S.flashes + 1] = { x = x, y = 4.5, z = z, pocket = pocket, t = 1.4, max_t = 1.4, size = 14.0, tex = S.texs.sp_expl }
            S.nuke_shake_t = is_emp and 0.45 or 0.85
        end
    end

    -- Spawn persistent scorched slag crater (+ 12s Molten Hazard Zone for Fission!) & 3D Mushroom Cloud!
    if not is_emp then
        S.molten_zones = S.molten_zones or {}
        if #S.molten_zones >= 4 then table.remove(S.molten_zones, 1) end
        S.molten_zones[#S.molten_zones + 1] = { x = x, z = z, rad = 11.5, heat_rate = 26.0, t = 12.0 }
        if (not skip_vis) and S.meshes and S.meshes.nuke_crater then
            S.nuke_craters = S.nuke_craters or {}
            while #S.nuke_craters > 2 do
                eng.scene.despawn(S.nuke_craters[1])
                table.remove(S.nuke_craters, 1)
            end
            local pm = S.js_mats or {}
            S.nuke_craters[#S.nuke_craters + 1] = spawn_mesh(pocket, nil, "nk_crat", { x, 0.02, z }, { 1.0, 1.0, 1.0 }, nil,
                S.meshes.nuke_crater, pm.dark or { color = { 0.12, 0.10, 0.10, 1.0 }, roughness = 0.92 }, false)
            S.nuke_craters[#S.nuke_craters + 1] = spawn_mesh(pocket, nil, "nk_cratg", { x, 0.03, z }, { 1.0, 1.0, 1.0 }, nil,
                S.meshes.nuke_crater_g, { color = { 1.0, 0.42, 0.12, 1.0 }, emissive = { 2.6, 0.85, 0.18 }, roughness = 0.18 }, false)
        end
    end
    if (not rm) and (not skip_vis) and S.meshes and S.meshes.nuke_stem_g then
        S.nuke_clouds = S.nuke_clouds or {}
        while #S.nuke_clouds >= 2 do
            local old = table.remove(S.nuke_clouds, 1)
            if old.stem then eng.scene.despawn(old.stem) end
            if old.cap then eng.scene.despawn(old.cap) end
            if old.wave then eng.scene.despawn(old.wave) end
        end
        local m_stem = is_emp and { color = { 0.28, 0.92, 1.0, 1.0 }, emissive = { 0.55, 2.8, 3.8 }, roughness = 0.10 }
            or { color = { 1.0, 0.66, 0.22, 1.0 }, emissive = { 3.6, 1.55, 0.35 }, roughness = 0.12 }
        local m_cap  = is_emp and { color = { 0.62, 0.42, 1.0, 1.0 }, emissive = { 1.85, 1.25, 4.0 }, roughness = 0.12 }
            or { color = { 1.0, 0.76, 0.32, 1.0 }, emissive = { 4.2, 2.05, 0.52 }, roughness = 0.14 }
        local m_wav  = is_emp and { color = { 0.35, 0.98, 1.0, 1.0 }, emissive = { 0.85, 3.2, 4.2 }, roughness = 0.08 }
            or { color = { 1.0, 0.86, 0.55, 1.0 }, emissive = { 3.0, 2.10, 1.15 }, roughness = 0.10 }
        local stem = spawn_mesh(pocket, nil, "nk_stem", { x, 0.0, z }, { 0.45, 0.25, 0.45 }, nil, S.meshes.nuke_stem_g, m_stem, false)
        local cap  = spawn_mesh(pocket, nil, "nk_cap",  { x, 3.0, z }, { 0.35, 0.32, 0.35 }, nil, S.meshes.nuke_cap_g, m_cap, false)
        local wave = spawn_mesh(pocket, nil, "nk_wave", { x, 0.05, z }, { 2.0, 1.0, 2.0 }, nil, S.meshes.nuke_wave_g, m_wav, false)
        S.nuke_clouds[#S.nuke_clouds + 1] = { x = x, z = z, stem = stem, cap = cap, wave = wave, t = 0.0, dur = 3.2 }
    end

    -- Fracture destructible voxel buildings ONLY on Fission warheads (Mk-II EMP & Arena incur $0 collateral fine!)
    local buildings_hit = 0
    if not is_emp then
        for i = 1, #(S.voxels or {}) do
            local vb = S.voxels[i]
            local d = eng.math.dist3(x, 0, z, vb.x, 0, vb.z)
            if d <= rad + 8.0 then
                local lx = eng.math.clamp(x - vb.x, 0.5, vb.sx * vb.vs - 0.5)
                local lz = eng.math.clamp(z - vb.z, 0.5, vb.sz * vb.vs - 0.5)
                if not skip_vis then eng.physics.fracture_voxel(vb.ent, vb.vid, lx, 2.4, lz, nw.vox_radius) end
                vb.hits = vb.hits + 1
                if vb.sign_ent then eng.scene.set_pos(vb.sign_ent, 0.0, -90.0, 0.0) end
                buildings_hit = buildings_hit + 1
                if not ar_on then S.collateral_cbills = S.collateral_cbills + nw.collateral end
            end
        end
        if (not ar_on) and eng.math.dist3(x, 0, z, 0.0, 0.0, -205.0) <= rad + 14.0 then
            eng.sim.set_temp(3, 1, 3, 820.0, pocket)
            eng.sim.ignite(3, 1, 3, pocket)
        end
        for i = 1, #(S.hazard_silos or {}) do
            local sl = S.hazard_silos[i]
            if sl.alive and eng.math.dist3(x, 0, z, sl.x, 0, sl.z) <= rad * 1.35 then
                A.damage_hazard_silo(sl, nw.damage)
            end
        end
        for i = 1, #(S.convoy or {}) do
            local cr = S.convoy[i]
            if cr.alive and eng.math.dist3(x, 0, z, cr.x, 0, cr.z) <= rad * 1.35 then
                A.damage_convoy_crawler(cr, nw.damage)
            end
        end
    end

    -- Both Fission and Mk-II EMP overload Corporate Shield Pylons & AA Flak Batteries!
    local py_rad = is_emp and (rad * 1.65) or (rad * 1.35)
    for i = 1, #(S.shield_pylons or {}) do
        local py = S.shield_pylons[i]
        if py.alive and eng.math.dist3(x, 0, z, py.x, 0, py.z) <= py_rad then
            A.damage_shield_pylon(py, is_emp and 999.0 or nw.damage)
        end
    end
    for i = 1, #(S.aa_turrets or {}) do
        local at = S.aa_turrets[i]
        if at.alive and eng.math.dist3(x, 0, z, at.x, 0, at.z) <= rad * 1.40 then
            A.damage_aa_turret(at, nw.damage)
        end
    end

    -- Splash damage / EMP Reactor Overload across enemies!
    local kills = 0
    local foe_rad = is_emp and (rad * 1.55) or (rad * 1.35)
    for i = 1, #(S.enemies or {}) do
        local em = S.enemies[i]
        if em.alive then
            local d = eng.math.dist3(x, 0, z, em.x, 0, em.z)
            if d <= 170.0 then em.alerted = true end
            if d <= foe_rad then
                local killed
                if is_emp then
                    em.emp_t = 12.0
                    em.shutdown_t = 4.5
                    em.throttle_step = 0
                    _, killed = A.apply_zone_damage(em, "CT", 35.0)
                    sync_mech_visual(em)
                else
                    local falloff = math.max(0.35, 1.0 - d / (rad * 1.5))
                    local sh_mul = (em.is_boss and A.count_live_pylons() > 0) and 0.20 or 1.0
                    _, killed = A.apply_zone_damage(em, "CT", nw.damage * falloff * sh_mul)
                    if killed then sync_mech_visual(em) end
                end
                if killed then
                    kills = kills + 1
                    if ar_on then
                        S.arena.score = (S.arena.score or 0) + (em.is_boss and 1200 or 350)
                        S.arena.kills = (S.arena.kills or 0) + 1
                    elseif em.is_boss and S.career then
                        S.career.cbills = S.career.cbills + 5000
                        say(eng.i18n.t("quips_boss_kill"), 4.5)
                    end
                end
            end
        end
    end
    if (not is_emp) and S.vip and not S.vip.rescued and eng.math.dist3(x, 0, z, S.vip.x, 0, S.vip.z) <= rad * 0.75 then
        S.vip.hp = math.max(0.0, (S.vip.hp or 60.0) - nw.damage)
    end
    S.nukes_detonated = (S.nukes_detonated or 0) + 1
    if S.career then
        S.career.nukes_launched = (S.career.nukes_launched or 0) + 1
        S.career.kills = (S.career.kills or 0) + kills
        A.check_commendations(S.career)
    end
    if S.mission_stats then
        S.mission_stats.nukes = S.mission_stats.nukes + 1
        S.mission_stats.kills = S.mission_stats.kills + kills
    end
    say(eng.i18n.t(is_emp and "quips_emp_nuke" or "quips_nuke"), 4.2)
    return buildings_hit, kills
end

function A.spawn_plasma_bolt(shooter, target, zone_name, pocket, dmg_scale, extra_heat, spd_override)
    if not shooter or not shooter.alive or not target or not target.alive then return false end
    local w_online = A.mech_weapons_online(shooter)
    if w_online <= 0 or shooter.fire_cd > 0.0 or shooter.shutdown_t > 0.0 then return false end
    local pw = S.data.weapons.primary
    local cfg = S.settings
    local dmod = DIFFICULTY_MODS[cfg and cfg.difficulty or "mercenary"] or DIFFICULTY_MODS.mercenary
    local is_shadow = (shooter.archetype == "SHADOW")
    shooter.fire_cd = pw.cooldown * (shooter.is_boss and 0.78 or (is_shadow and 1.45 or 1.05))
    shooter.heat = shooter.heat + pw.heat * 0.78
    emit_sfx("laser", S.sfx and S.sfx.laser, shooter.x, 7.5, shooter.z, pocket)

    local rad = (shooter.leg_yaw + shooter.torso_yaw) * (math.pi / 180.0)
    local side = ((shooter.chain_arm or 0) == 0) and -2.4 or 2.4
    shooter.chain_arm = 1 - (shooter.chain_arm or 0)
    local ox = shooter.x + math.cos(rad) * side - math.sin(rad) * 2.4
    local oz = shooter.z - math.sin(rad) * side - math.cos(rad) * 2.4
    local oy = (shooter.is_boss and 9.4 or 7.4) + (shooter.y or 0.0)

    local spd = spd_override or (is_shadow and 92.0 or 64.0)
    local dist = math.max(1.0, eng.math.dist3(ox, 0, oz, target.x, 0, target.z))
    local lead_t = math.min(1.4, (dist / spd) * 0.65)
    local trad = target.leg_yaw * (math.pi / 180.0)
    local tvx = -math.sin(trad) * (target.speed or 0.0)
    local tvz = -math.cos(trad) * (target.speed or 0.0)
    local tx = target.x + tvx * lead_t
    local tz = target.z + tvz * lead_t
    local ty = 6.8 + (target.y or 0.0)
    local dx, dy, dz = tx - ox, ty - oy, tz - oz
    local len = math.max(0.1, math.sqrt(dx * dx + dy * dy + dz * dz))
    local vx, vy, vz = (dx / len) * spd, (dy / len) * spd, (dz / len) * spd
    local yaw = math.atan2(-vx, -vz) * (180.0 / math.pi)
    local pitch = math.atan2(vy, math.max(0.01, math.sqrt(vx * vx + vz * vz))) * (180.0 / math.pi)

    local bmesh = (not (S.arena and S.arena.skip_vis)) and ((S.meshes and S.meshes.proj_plasma_g) or (S.meshes and S.meshes.box)) or nil
    local bmat = is_shadow and { color = { 0.85, 0.30, 1.0, 1.0 }, emissive = { 2.8, 0.45, 3.8 }, roughness = 0.08 }
        or (shooter.is_enemy
            and { color = { 1.0, 0.26, 0.18, 1.0 }, emissive = { 3.4, 0.45, 0.25 }, roughness = 0.08 }
            or  { color = { 0.32, 0.95, 1.0, 1.0 }, emissive = { 0.55, 2.4, 3.0 }, roughness = 0.08 })
    local be = bmesh and spawn_mesh(pocket, nil, "plasma_bolt", { ox, oy, oz }, { 1.25, 1.25, 1.45 }, { pitch, yaw, 0.0 }, bmesh, bmat, false) or nil
    local dmg = pw.damage * (shooter.is_enemy and (0.72 * dmod.enemy_dmg * (shooter.arena_dmg_scale or 1.0)) or 1.0) * (w_online * 0.5 + 0.5) * (dmg_scale or (is_shadow and 1.35 or 1.0))
    if shooter.is_boss then dmg = dmg * 1.25 end
    if shooter.is_enemy and cfg and cfg.assist_dmg then dmg = dmg * 0.50 end
    S.plasma_bolts = S.plasma_bolts or {}
    S.plasma_bolts[#S.plasma_bolts + 1] = {
        ent = be, pocket = pocket, is_enemy = shooter.is_enemy,
        ox = shooter.x, oz = shooter.z,
        x = ox, y = oy, z = oz, vx = vx, vy = vy, vz = vz,
        dmg = dmg, heat_add = extra_heat, zone = zone_name, t = 0.0, max_t = 2.4, near_missed = false,
    }
    return true
end

function A.launch_enemy_mortar(shooter, tx, tz, pocket, is_ally)
    if not shooter or not shooter.alive or shooter.shutdown_t > 0.0 then return false end
    if (not is_ally) and (shooter.mortar_cd or 0.0) > 0.0 then return false end
    if not is_ally then shooter.mortar_cd = shooter.is_boss and 3.8 or 5.6 end
    emit_sfx("cannon", S.sfx and S.sfx.cannon, shooter.x, 9.5, shooter.z, pocket)
    local cfg = S.settings
    local dmod = DIFFICULTY_MODS[cfg and cfg.difficulty or "mercenary"] or DIFFICULTY_MODS.mercenary
    local dmg = is_ally and 34.0 or ((shooter.is_boss and 36.0 or 28.0) * dmod.enemy_dmg * (shooter.arena_dmg_scale or 1.0) * ((cfg and cfg.assist_dmg) and 0.50 or 1.0))
    local rad = is_ally and 7.5 or 8.0
    local yaw = math.atan2(-(tx - shooter.x), -(tz - shooter.z)) * (180.0 / math.pi)
    local skip_vis = S.arena and S.arena.skip_vis
    local mmesh = (not skip_vis) and ((S.meshes and S.meshes.proj_mortar) or (S.meshes and S.meshes.cyl)) or nil
    local rmesh = (not skip_vis) and ((S.meshes and S.meshes.fx_danger_ring_g) or (S.meshes and S.meshes.cyl)) or nil
    local me = mmesh and spawn_mesh(pocket, nil, "mortar_sh", { shooter.x, 10.5, shooter.z }, { 1.3, 1.3, 1.3 }, { 45.0, yaw, 0.0 },
        mmesh, { tex = S.texs and S.texs.hulls.CORP, color = { 1, 1, 1, 1 }, roughness = 0.35 }, false) or nil
    local rmat = is_ally
        and { color = { 0.25, 0.95, 1.0, 1.0 }, emissive = { 0.45, 2.2, 2.8 }, roughness = 0.10 }
        or  { color = { 1.0, 0.18, 0.14, 1.0 }, emissive = { 3.2, 0.32, 0.20 }, roughness = 0.10 }
    local re = rmesh and spawn_mesh(pocket, nil, "mortar_ring", { tx, 0.06, tz }, { rad, 1.0, rad }, nil, rmesh, rmat, false) or nil
    S.mortars = S.mortars or {}
    S.mortars[#S.mortars + 1] = {
        ent = me, ring_ent = re, pocket = pocket, is_ally = (is_ally == true),
        x0 = shooter.x, y0 = 10.5, z0 = shooter.z, cx = shooter.x, cy = 10.5, cz = shooter.z,
        tx = tx, tz = tz, yaw = yaw, arc_h = is_ally and 15.0 or 20.0,
        rad = rad, dmg = dmg, t = 0.0, dur = is_ally and 1.35 or 2.0,
    }
    if (not is_ally) and (not S.mortar_said) then
        S.mortar_said = true
        say(eng.i18n.t("quips_mortar_warn"), 3.6)
    end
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

function A.trigger_wingman_focus_combo(target, pocket, caller_idx)
    if (S.focus_combo_cd or 0.0) > 0.0 or not S.squad or not S.career then return 0 end
    local act_i = caller_idx or S.career.active_crew
    local pm = S.squad[act_i]
    local tgt = target
    if (not tgt) or (not tgt.alive) then
        tgt = find_nearest_alive(S.enemies, pm and pm.x or 0.0, pm and pm.z or 0.0)
    end
    local fired = 0
    if act_i == 1 and tgt then
        tgt.vuln_t = math.max(tgt.vuln_t or 0.0, 6.0)
    end
    for i = 1, #S.squad do
        local m = S.squad[i]
        if i ~= act_i and m.alive and m.startup_stage >= 3 then
            if i == 1 and tgt then
                tgt.vuln_t = 6.0
                spawn_beam(pocket, m.x, 8.2, m.z, tgt.x, 9.5, tgt.z, { 1.0, 0.82, 0.22, 1.0 }, { 2.4, 1.8, 0.30 }, 0.18, 0.28)
                fired = fired + 1
            elseif i == 2 and tgt then
                A.launch_enemy_mortar(m, tgt.x, tgt.z, pocket, true)
                fired = fired + 1
            elseif i == 3 and tgt then
                spawn_beam(pocket, m.x, 7.6, m.z, tgt.x, 9.8, tgt.z, { 0.25, 1.0, 0.92, 1.0 }, { 0.45, 2.6, 2.4 }, 0.30, 0.22)
                A.resolve_directional_hit(m.x, m.z, false, tgt, "HD", 20.0, pocket)
                fired = fired + 1
            elseif i == 4 and tgt then
                m.fire_cd = 0.0
                A.spawn_plasma_bolt(m, tgt, "CT", pocket, 0.90, 18.0, 78.0)
                fired = fired + 1
            elseif i == 5 then
                local hurt, best_f = (pm and pm.alive) and pm or nil, 1.01
                for k = 1, #S.squad do
                    local sm = S.squad[k]
                    if sm.alive and sm ~= m then
                        local f = sm.zones.CT.a / math.max(1.0, sm.zones.CT.max_a)
                        if f < best_f then best_f = f; hurt = sm end
                    end
                end
                if hurt then
                    A.heal_weakest_zone(hurt, 18.0)
                    hurt.jet_fuel = math.min(100.0, (hurt.jet_fuel or 0.0) + 35.0)
                    if S.arena and S.arena.role_stats then
                        S.arena.role_stats.heals = S.arena.role_stats.heals + 1
                        S.arena.role_stats.hp_healed = S.arena.role_stats.hp_healed + 18.0
                    end
                    spawn_beam(pocket, m.x, 7.6, m.z, hurt.x, 7.6, hurt.z, { 0.25, 1.0, 0.72, 1.0 }, { 0.35, 2.0, 1.2 }, 0.22, 0.26)
                    fired = fired + 1
                end
            end
        end
    end
    if fired > 0 then S.focus_combo_cd = 12.0 end
    return fired
end

function A.cycle_squad_order()
    local nxt = { escort = "focus", focus = "hold", hold = "escort" }
    S.squad_order = nxt[S.squad_order or "escort"] or "escort"
    local pm = S.squad and S.career and S.squad[S.career.active_crew]
    if S.squad_order == "hold" and pm then S.hold_x, S.hold_z = pm.x, pm.z end
    if S.squad_order == "focus" and S.pk and S.pk.planet then
        local tgt = S.enemies and S.enemies[S.target_idx]
        A.trigger_wingman_focus_combo(tgt, S.pk.planet)
    end
    local qk = { escort = "quips_ord_escort", focus = "quips_ord_focus", hold = "quips_ord_hold" }
    emit_sfx("chime", S.sfx and S.sfx.chime, 0, 1.5, 0, S.pocket)
    say(eng.i18n.t(qk[S.squad_order]), 3.5)
    return S.squad_order
end

function A.fire_mech_primary(shooter, target, target_zone, pocket, dmg_scale, bypass_cone)
    if not shooter.alive or shooter.fire_cd > 0.0 or shooter.shutdown_t > 0.0 or shooter.startup_stage < 3 then
        return false
    end
    local w_online = A.mech_weapons_online(shooter)
    if w_online <= 0 then return false end
    local pw = S.data.weapons.primary
    local cfg = S.settings
    local cw = (not shooter.is_enemy) and CHASSIS_WEAPONS[shooter.callsign] or nil
    local is_chain = (not shooter.is_enemy) and (shooter.fire_mode == "chain")
    local dmod = DIFFICULTY_MODS[cfg and cfg.difficulty or "mercenary"] or DIFFICULTY_MODS.mercenary
    local heat_mul = (not shooter.is_enemy and cfg and cfg.assist_heat) and 0.55 or 1.0

    local spool_mul = 1.0
    if cw and cw.spool then
        shooter.spool = math.min(1.0, (shooter.spool or 0.0) + 0.28)
        spool_mul = 1.0 - 0.45 * shooter.spool
    end
    local eff_range = pw.range * ((cw and cw.range) or 1.0)
    local pl = S.solar and S.solar.planets and S.solar.planets[S.selected_planet or 1]
    local bid = (S.arena and S.arena.active) and S.arena.biome_id or (pl and pl.biome_id)
    if (bid == "glacial" or bid == "swamp") and not (cw and cw.rail) then
        eff_range = math.min(eff_range, 108.0)
    end
    shooter.fire_cd = pw.cooldown * ((cw and cw.cd) or 1.0) * spool_mul * (is_chain and 0.62 or 1.0)
    shooter.heat = shooter.heat + pw.heat * ((cw and cw.heat) or 1.0) * (is_chain and 0.48 or (w_online * 0.5 + 0.5)) * heat_mul
    if is_chain then shooter.chain_arm = 1 - (shooter.chain_arm or 0) end
    emit_sfx(shooter.is_enemy and "laser" or "cannon", shooter.is_enemy and (S.sfx and S.sfx.laser) or (S.sfx and S.sfx.cannon), shooter.x, 7.5, shooter.z, pocket)

    local rad = (shooter.leg_yaw + shooter.torso_yaw) * (math.pi / 180.0)
    local fx, fz = -math.sin(rad), -math.cos(rad)
    local side = is_chain and ((shooter.chain_arm == 0) and -2.4 or 2.4) or 2.4
    local mx = shooter.x + math.cos(rad) * side + fx * 2.2
    local my = 7.4 + (shooter.y or 0.0)
    local mz = shooter.z - math.sin(rad) * side + fz * 2.2
    local bcol = shooter.is_enemy and { 1.0, 0.25, 0.20, 1.0 } or ((cw and cw.col) or { 0.35, 0.95, 1.0, 1.0 })
    local bem  = shooter.is_enemy and { 1.8, 0.30, 0.22 } or ((cw and cw.em) or { 0.50, 1.55, 1.80 })
    local bw   = (cw and cw.w) or 0.26

    -- 1. Mid-air Corporate Siege Mortar skeet-shooting (+150 C-Bills)!
    if not shooter.is_enemy then
        for mi = #(S.mortars or {}), 1, -1 do
            local mr = S.mortars[mi]
            if not mr.is_ally then
                local vx, vz = (mr.cx or mr.tx) - shooter.x, (mr.cz or mr.tz) - shooter.z
                local fwd_d = vx * fx + vz * fz
                local lat_d = math.abs(vx * (-fz) + vz * fx)
                if fwd_d > 3.0 and fwd_d <= eff_range and lat_d <= 6.0 and (mr.cy or 8.0) >= 2.2 then
                    spawn_beam(pocket, mx, my, mz, mr.cx or mr.tx, mr.cy or 8.0, mr.cz or mr.tz, bcol, bem, bw, 0.16)
                    if mr.ent then eng.scene.despawn(mr.ent) end
                    if mr.ring_ent then eng.scene.despawn(mr.ring_ent) end
                    if S.fx_sparks and not (S.arena and S.arena.skip_vis) then eng.particles.set_pos(S.fx_sparks, mr.cx or mr.tx, mr.cy or 8.0, mr.cz or mr.tz, pocket); eng.particles.burst(S.fx_sparks, 18) end
                    table.remove(S.mortars, mi)
                    if S.arena and S.arena.active then S.arena.score = (S.arena.score or 0) + 150
                    elseif S.career then S.career.cbills = S.career.cbills + 150 end
                    say(eng.i18n.t("quips_mortar_shoot"), 2.8)
                    if S.fun then eng.fun.record_action(S.fun, true) end
                    return true
                end
            end
        end
    end

    -- 2. Reticle-Cone check for active player Mech in cockpit (±18° normal, ±32° Action/Assist)!
    local is_player_act = (not shooter.is_enemy) and S.squad and S.career and (shooter == S.squad[S.career.active_crew]) and (S.stage == "mech_cockpit")
    if is_player_act and (not bypass_cone) and target and target.alive then
        local t_yaw = math.atan2(-(target.x - shooter.x), -(target.z - shooter.z)) * (180.0 / math.pi)
        local aim_yaw = shooter.leg_yaw + shooter.torso_yaw
        local diff_y = ((t_yaw - aim_yaw + 540.0) % 360.0) - 180.0
        local cone = ((cfg and (cfg.assist_dmg or cfg.difficulty == "action")) and 32.0 or 18.0)
        if math.abs(diff_y) > cone then target = nil end
    end

    local function chip_voxel_cover(hit)
        if not hit or not hit.point or (S.arena and S.arena.skip_vis) then return end
        local hx, hy, hz = hit.point[1], hit.point[2], hit.point[3]
        if S.fx_sparks then eng.particles.set_pos(S.fx_sparks, hx, hy, hz, pocket); eng.particles.burst(S.fx_sparks, 10) end
        for vi = 1, #(S.voxels or {}) do
            local vb = S.voxels[vi]
            if hit.entity == vb.ent or (math.abs(hx - (vb.x + vb.sx * vb.vs * 0.5)) <= vb.sx * vb.vs * 0.65 and math.abs(hz - (vb.z + vb.sz * vb.vs * 0.5)) <= vb.sz * vb.vs * 0.65) then
                local lx = eng.math.clamp(hx - vb.x, 0.4, vb.sx * vb.vs - 0.4)
                local ly = eng.math.clamp(hy, 0.5, vb.sy * vb.vs - 0.4)
                local lz = eng.math.clamp(hz - vb.z, 0.4, vb.sz * vb.vs - 0.4)
                eng.physics.fracture_voxel(vb.ent, vb.vid, lx, ly, lz, 1.5)
                break
            end
        end
    end

    -- 3. Direct reticle ray against battlefield props (Shield Pylons, Silos, Convoy Crawlers, AA Turrets & Voxel Cover) when no Mech target in cone!
    if not target or not target.alive then
        local base_prop_dmg = pw.damage * ((cw and cw.dmg) or 1.0) * 1.45
        local best_fn, best_obj, best_x, best_y, best_z, best_d = nil, nil, 0, 0, 0, eff_range
        local function check_props(list, py_h, fn)
            for i = 1, #(list or {}) do
                local pr = list[i]
                if pr.alive then
                    local vx, vz = pr.x - shooter.x, pr.z - shooter.z
                    local fwd_d = vx * fx + vz * fz
                    local lat_d = math.abs(vx * (-fz) + vz * fx)
                    if fwd_d > 2.0 and fwd_d <= best_d and lat_d <= 4.2 then
                        best_d, best_obj, best_fn, best_x, best_y, best_z = fwd_d, pr, fn, pr.x, py_h, pr.z
                    end
                end
            end
        end
        if not shooter.is_enemy then
            check_props(S.shield_pylons, 5.2, A.damage_shield_pylon)
            check_props(S.hazard_silos, 3.0, A.damage_hazard_silo)
            check_props(S.convoy, 2.8, A.damage_convoy_crawler)
            check_props(S.aa_turrets, 3.2, A.damage_aa_turret)
        end
        if best_obj and best_fn then
            spawn_beam(pocket, mx, my, mz, best_x, best_y, best_z, bcol, bem, bw, 0.15)
            best_fn(best_obj, base_prop_dmg)
            if S.fun then eng.fun.record_action(S.fun, true) end
            return true
        end
        local end_x, end_y, end_z = mx + fx * 48.0, my - 0.2, mz + fz * 48.0
        if eng.physics.raycast then
            local hit = eng.physics.raycast(pocket, mx, my, mz, fx, 0.0, fz, 48.0)
            if hit and hit.point then
                end_x, end_y, end_z = hit.point[1], hit.point[2], hit.point[3]
                chip_voxel_cover(hit)
            end
        end
        spawn_beam(pocket, mx, my, mz, end_x, end_y, end_z, bcol, bem, bw, 0.14)
        return true
    end

    local d = eng.math.dist3(shooter.x, 0, shooter.z, target.x, 0, target.z)
    if d > eff_range then
        spawn_beam(pocket, mx, my, mz, target.x, 7.4, target.z, bcol, bem, 0.20, 0.12)
        return true
    end

    if target.is_enemy then target.alerted = true end
    local zn = target_zone or ZONES[((math.floor(S.t * 10) + shooter.crew_idx) % #ZONES) + 1]
    local zy = ((zn == "HD" and 9.8) or ((zn == "LL" or zn == "RL") and 3.2) or 7.4) + (target.y or 0.0)
    local zx = target.x + ((zn == "LA" or zn == "LL") and -2.1 or ((zn == "RA" or zn == "RL") and 2.1 or 0.0))

    -- 4. Physics raycast line-of-sight check (mesas & skyscrapers block cannon beams unless DRDOOM railgun pierces light cover)!
    if eng.physics.raycast and not (cw and cw.rail) then
        local rdx, rdy, rdz = zx - mx, zy - my, target.z - mz
        local rlen = math.sqrt(rdx * rdx + rdy * rdy + rdz * rdz)
        if rlen > 4.0 then
            local hit = eng.physics.raycast(pocket, mx, my, mz, rdx / rlen, rdy / rlen, rdz / rlen, rlen - 2.6)
            if hit and (not hit.distance or hit.distance < rlen - 2.6) then
                local hp = hit.point
                spawn_beam(pocket, mx, my, mz, (hp and hp[1]) or mx, (hp and hp[2]) or my, (hp and hp[3]) or mz, bcol, bem, bw, 0.14)
                chip_voxel_cover(hit)
                return true
            end
        end
    end

    spawn_beam(pocket, mx, my, mz, zx, zy, target.z, bcol, bem, bw, 0.15)
    local dmg = pw.damage * ((cw and cw.dmg) or 1.0) * (shooter.is_enemy and (0.62 * dmod.enemy_dmg * (shooter.arena_dmg_scale or 1.0)) or 1.0)
        * (is_chain and 0.62 or (w_online * 0.55 + 0.45)) * (dmg_scale or 1.0)
    if shooter.is_enemy and cfg and cfg.assist_dmg then dmg = dmg * 0.50 end
    if shooter.is_enemy and math.abs(target.speed) >= 5.5 and eng.math.rand() < 0.35 then
        if S.fun then eng.fun.record_near_miss(S.fun) end
        return true
    end
    if not shooter.is_enemy and S.squad and S.squad[1] and S.squad[1].alive then dmg = dmg * 1.15 end
    if cw and cw.mark and target.is_enemy then target.vuln_t = math.max(target.vuln_t or 0.0, cw.mark) end
    if cw and cw.mend then A.heal_weakest_zone(shooter, cw.mend) end
    A.resolve_directional_hit(shooter.x, shooter.z, shooter.is_enemy, target, zn, dmg, pocket, cw and cw.eheat)
    if not shooter.is_enemy and S.fun then eng.fun.record_action(S.fun, true) end
    return true
end

function A.fire_mech_melee(shooter, target, target_zone, pocket)
    if not shooter or not shooter.alive or (shooter.melee_cd or 0.0) > 0.0 or shooter.shutdown_t > 0.0 or shooter.startup_stage < 3 then
        return false
    end
    local ckey = shooter.is_enemy and shooter.archetype or shooter.callsign
    local rig = CHASSIS_RIG[ckey]
    if not rig or not rig.has_melee then return false end
    local bzone = (rig.melee_side == "L") and "LA" or "RA"
    if shooter.zones[bzone].lost then return false end

    -- Zero-heat Heavy Metal blade cleave (Claymore / Raptor Blades / Chainsword / Plasma Halberd / LOCUST Scythes)
    shooter.melee_cd = shooter.is_enemy and 1.55 or 0.85
    shooter.melee_anim_t = 0.34
    emit_sfx("cleave", S.sfx and (S.sfx.cleave or S.sfx.shear), shooter.x, 7.6, shooter.z, pocket)

    local rad = (shooter.leg_yaw + shooter.torso_yaw) * (math.pi / 180.0)
    local fx, fz = -math.sin(rad), -math.cos(rad)
    local rx, rz = math.cos(rad), -math.sin(rad)
    local ax0, az0 = shooter.x + fx * 4.8 - rx * 4.6, shooter.z + fz * 4.8 - rz * 4.6
    local ax1, az1 = shooter.x + fx * 6.2 + rx * 4.6, shooter.z + fz * 6.2 + rz * 4.6
    spawn_beam(pocket, ax0, 7.2 + (shooter.y or 0.0), az0, ax1, 8.1 + (shooter.y or 0.0), az1, rig.gc, rig.ge, 0.56, 0.26)
    sync_mech_visual(shooter)

    if not shooter.is_enemy then
        for i = 1, #(S.aa_turrets or {}) do
            local at = S.aa_turrets[i]
            if at.alive and eng.math.dist3(shooter.x, 0, shooter.z, at.x, 0, at.z) <= 18.0 then A.damage_aa_turret(at, 85.0) end
        end
        for i = 1, #(S.shield_pylons or {}) do
            local py = S.shield_pylons[i]
            if py.alive and eng.math.dist3(shooter.x, 0, shooter.z, py.x, 0, py.z) <= 18.0 then A.damage_shield_pylon(py, 95.0) end
        end
        for i = 1, #(S.hazard_silos or {}) do
            local sl = S.hazard_silos[i]
            if sl.alive and eng.math.dist3(shooter.x, 0, shooter.z, sl.x, 0, sl.z) <= 18.0 then A.damage_hazard_silo(sl, 60.0) end
        end
        for i = 1, #(S.convoy or {}) do
            local cr = S.convoy[i]
            if cr.alive and eng.math.dist3(shooter.x, 0, shooter.z, cr.x, 0, cr.z) <= 18.0 then A.damage_convoy_crawler(cr, 90.0) end
        end
    end
    if target and target.alive and eng.math.dist3(shooter.x, 0, shooter.z, target.x, 0, target.z) <= 20.0 then
        if target.is_enemy then target.alerted = true end
        local zn = target_zone or "CT"
        local cfg = S.settings
        local dmod = DIFFICULTY_MODS[cfg and cfg.difficulty or "mercenary"] or DIFFICULTY_MODS.mercenary
        local dmg = shooter.is_enemy
            and (22.0 * dmod.enemy_dmg * (shooter.arena_dmg_scale or 1.0) * ((cfg and cfg.assist_dmg) and 0.50 or 1.0))
            or  (58.0 * ((S.squad and S.squad[1] and S.squad[1].alive) and 1.15 or 1.0))
        A.resolve_directional_hit(shooter.x, shooter.z, shooter.is_enemy, target, zn, dmg, pocket, "melee")
        if not shooter.is_enemy then say(eng.i18n.t("quips_cleave"), 2.8) end
    end
    if not shooter.is_enemy and S.fun then eng.fun.record_action(S.fun, true) end
    return true
end

function A.fire_mech_nuke(shooter, aim_x, aim_z, pocket, instant, warhead_kind)
    if not shooter.alive or shooter.nukes <= 0 or shooter.nuke_cd > 0.0 or shooter.shutdown_t > 0.0 or shooter.startup_stage < 3 then
        return false
    end
    local nw = S.data.weapons.mini_nuke
    local wkind = warhead_kind or S.nuke_type or "fission"
    shooter.nukes = shooter.nukes - 1
    shooter.nuke_cd = nw.cooldown
    local heat_mul = (S.settings and S.settings.assist_heat) and 0.55 or 1.0
    shooter.heat = shooter.heat + nw.heat * (wkind == "emp" and 0.65 or 1.0) * heat_mul
    if instant or (S.arena and S.arena.skip_vis) or not S.meshes or not S.meshes.proj_nuke then
        A.detonate_mini_nuke(aim_x, aim_z, pocket, wkind)
    else
        emit_sfx("nuke_launch", S.sfx and S.sfx.cannon, shooter.x, 9.8, shooter.z, pocket)
        local wmat = (wkind == "emp")
            and { color = { 0.35, 0.92, 1.0, 1.0 }, emissive = { 0.45, 1.9, 2.6 }, roughness = 0.16, cast_shadow = true }
            or  { tex = S.texs.hulls.C6P, color = { 1, 1, 1, 1 }, metallic = 0.45, roughness = 0.32, cast_shadow = true }
        local we = spawn_mesh(pocket, nil, "mini_nuke_warhead", { shooter.x, 10.2 + (shooter.y or 0.0), shooter.z }, { 1.45, 1.45, 1.45 }, nil,
            S.meshes.proj_nuke, wmat, false)
        S.warheads = S.warheads or {}
        S.warheads[#S.warheads + 1] = {
            ent = we, pocket = pocket, kind = wkind,
            x0 = shooter.x, y0 = 10.2 + (shooter.y or 0.0), z0 = shooter.z,
            tx = aim_x, ty = 1.2, tz = aim_z,
            arc_h = 11.5, t = 0.0, dur = 0.40,
        }
    end
    if S.fun then eng.fun.record_action(S.fun, true) end
    return true
end

function A.step_enemy_mech(em, tgt, dt, b_heat, pid, skip_vis)
    if not em or not em.alive or not tgt or not tgt.alive then return end
    local td = eng.math.dist3(em.x, 0, em.z, tgt.x, 0, tgt.z)
    local alert_r = (em.archetype == "SHADOW") and 160.0 or 135.0
    if (not em.alerted) and td > alert_r then
        em.throttle_step = 0
        A.step_mech_sim(em, dt, { pocket = pid }, b_heat, false)
        if not skip_vis then sync_mech_visual(em) end
        return
    end
    if not em.alerted then
        em.alerted = true
        if em.is_boss and not S.boss_said then
            S.boss_said = true
            say(eng.i18n.t("quips_boss_spot"), 4.2)
        elseif not S.scout_said then
            S.scout_said = true
            say(eng.i18n.t("quips_scout_spot"), 3.8)
        end
    end

    -- Multi-Phase OVERLORD Boss Enrage (< 45% CT HP triggers 3-mortar fan barrage + Hot-Drop reinforcements!)
    if em.is_boss and not em.enraged then
        local ct = em.zones.CT
        local frac = (ct.a + ct.i) / math.max(1.0, ct.max_a + ct.max_i)
        if frac < 0.45 then
            em.enraged = true
            if not (S.arena and S.arena.active) then A.trigger_hotdrop(em.x + 28.0, em.z + 34.0) end
        end
    end

    -- Periodic orbit-flip / weave timer so enemies flank, rush, or kite dynamically!
    em.maneuver_t = (em.maneuver_t or 0.0) + dt
    local period = (em.archetype == "LOCUST" and 1.8) or ((em.archetype == "SAUCER") and 4.5 or 3.6)
    if em.maneuver_t >= period then
        em.maneuver_t = 0.0
        em.orbit_dir = -(em.orbit_dir or 1.0)
    end

    local aim_x, aim_z = tgt.x, tgt.z
    if S.thumper and S.thumper.hp > 0.0 and eng.math.dist3(em.x, 0, em.z, S.thumper.x, 0, S.thumper.z) + 14.0 < td then
        aim_x, aim_z = S.thumper.x, S.thumper.z
    end
    local bearing = math.atan2(-(aim_x - em.x), -(aim_z - em.z)) * (180.0 / math.pi)
    local desired_leg_yaw = bearing
    local thr = 3
    if em.archetype == "LOCUST" then
        -- Twin-Blade Berserker: high-speed zig-zag sprint straight inside 16m melee cleave range!
        local off = (td > 18.0) and (22.0 * em.orbit_dir) or (55.0 * em.orbit_dir)
        desired_leg_yaw = bearing + off
        thr = (td < 11.0) and 2 or 3
    elseif em.archetype == "SHADOW" then
        -- ECM Sniper: kites back at 92..138m!
        local off = (td < 86.0) and (145.0 * em.orbit_dir) or ((td > 136.0) and (20.0 * em.orbit_dir) or (82.0 * em.orbit_dir))
        desired_leg_yaw = bearing + off
        thr = 3
    elseif em.archetype == "SAUCER" then
        local off = (td > 62.0) and (28.0 * em.orbit_dir) or ((td < 32.0) and (112.0 * em.orbit_dir) or (68.0 * em.orbit_dir))
        desired_leg_yaw = bearing + off
        thr = 3
    else
        local off = (td > 48.0) and (30.0 * em.orbit_dir) or (75.0 * em.orbit_dir)
        desired_leg_yaw = bearing + off
        thr = (td < 24.0) and 2 or 3
    end
    local leg_dy = ((desired_leg_yaw - em.leg_yaw + 540.0) % 360.0) - 180.0
    em.throttle_step = thr

    local want_torso = ((bearing - em.leg_yaw + 540.0) % 360.0) - 180.0
    local torso_step = eng.math.clamp(want_torso - em.torso_yaw, -95.0 * dt, 95.0 * dt)
    A.step_mech_sim(em, dt, {
        leg_turn = eng.math.clamp(-leg_dy / 28.0, -1.0, 1.0),
        torso_dyaw = torso_step,
        pocket = pid,
    }, b_heat, false)

    if em.shutdown_t <= 0.0 then
        if em.archetype == "LOCUST" and td <= 18.5 and (em.melee_cd or 0.0) <= 0.0 then
            A.fire_mech_melee(em, tgt, nil, pid)
        end
        local max_fire_d = (em.archetype == "SHADOW") and 155.0 or 122.0
        local tel_dur = (em.archetype == "SHADOW") and 0.68 or 0.36
        if td <= max_fire_d and em.heat < 80.0 and em.fire_cd <= 0.0 then
            em.telegraph_t = (em.telegraph_t or 0.0) + dt
            if em.archetype == "SHADOW" and em.telegraph_t > 0.25 and not skip_vis then
                spawn_beam(pid, em.x, 8.2, em.z, tgt.x, 7.2, tgt.z, { 0.85, 0.22, 1.0, 0.7 }, { 1.8, 0.25, 2.4 }, 0.06, 0.06)
            end
            if em.telegraph_t >= tel_dur then
                em.telegraph_t = 0.0
                A.spawn_plasma_bolt(em, tgt, nil, pid)
            end
        end
        if (em.archetype == "DREAD" or em.is_boss) and td <= 130.0 and td >= 18.0 and (em.mortar_cd or 0.0) <= 0.0 then
            A.launch_enemy_mortar(em, aim_x, aim_z, pid)
            if em.is_boss and em.enraged then
                em.mortar_cd = 0.0
                A.launch_enemy_mortar(em, aim_x - 11.5, aim_z + 4.0, pid, false)
                em.mortar_cd = 0.0
                A.launch_enemy_mortar(em, aim_x + 11.5, aim_z - 4.0, pid, false)
                em.mortar_cd = 4.2
            end
        end
    end
    if not skip_vis then sync_mech_visual(em) end
end

local function step_ai_units(dt, b_heat)
    local pid = S.pk.planet
    local pmech = S.squad[S.career.active_crew]
    local ord = S.squad_order or "escort"
    local locked_tgt = S.enemies and S.enemies[S.target_idx]
    if locked_tgt and not locked_tgt.alive then locked_tgt = nil end
    S.ally_pd_cd = math.max(0.0, (S.ally_pd_cd or 0.0) - dt)

    -- Evaluate SHADOW ECM Jamming Dome (active within 95m unless player closes inside 35m ECCM burn-through, EMPs, or headcaps HD!)
    local jammed = false
    if pmech and pmech.alive then
        for i = 1, #(S.enemies or {}) do
            local em = S.enemies[i]
            if em.alive and em.has_ecm and (not em.zones.HD.lost) and (em.emp_t or 0.0) <= 0.0 and em.shutdown_t <= 0.0 then
                local d = eng.math.dist3(pmech.x, 0, pmech.z, em.x, 0, em.z)
                if d <= 95.0 and d > 35.0 then jammed = true; break end
            end
        end
    end
    S.ecm_jammed = jammed
    if jammed and not S.ecm_said then
        S.ecm_said = true
        say(eng.i18n.t("quips_ecm_jam"), 3.8)
    end

    -- CoreUnit AI Wingmen (stay cold until player finishes startup; obey ESCORT / FOCUS / HOLD orders + ESCORT Mortar PD!)
    for i = 1, #S.squad do
        local m = S.squad[i]
        if i ~= S.career.active_crew and m.alive and m.startup_stage >= 3 then
            local foe, fd = find_nearest_alive(S.enemies, m.x, m.z)
            if ord == "focus" and locked_tgt then
                foe = locked_tgt
                fd = eng.math.dist3(m.x, 0, m.z, foe.x, 0, foe.z)
            end
            local flank_x = ((i < S.career.active_crew) and -1 or 1) * (12.0 + (i % 2) * 8.0)
            local tx, tz = pmech.x + flank_x, pmech.z + 8.0
            if ord == "hold" then
                tx, tz = (S.hold_x or 0.0) + flank_x, (S.hold_z or 38.0)
            elseif ord == "focus" and foe and fd < 160.0 then
                tx, tz = foe.x + flank_x, foe.z + 34.0
            elseif foe and foe.alerted and fd < 95.0 then
                tx, tz = foe.x + flank_x * 1.2, foe.z + 40.0
            end
            local desired_yaw = math.atan2(-(tx - m.x), -(tz - m.z)) * (180.0 / math.pi)
            local dy = ((desired_yaw - m.leg_yaw + 540.0) % 360.0) - 180.0
            local dist_t = eng.math.dist3(m.x, 0, m.z, tx, 0, tz)
            m.throttle_step = (dist_t > 16.0) and 3 or ((dist_t > 7.0) and 2 or 0)
            local wy, wen = eng.render.water_height(m.x, m.z, pid)
            A.step_mech_sim(m, dt, { leg_turn = eng.math.clamp(-dy / 32.0, -1, 1), pocket = pid }, b_heat, wen and wy > -0.4)

            if ord == "escort" and S.ally_pd_cd <= 0.0 and #(S.mortars or {}) > 0 then
                local mr = S.mortars[#S.mortars]
                if (not mr.is_ally) and (mr.cy or 8.0) > 4.0 and eng.math.dist3(m.x, 0, m.z, mr.cx or mr.tx, 0, mr.cz or mr.tz) <= 90.0 then
                    S.ally_pd_cd = 7.0
                    spawn_beam(pid, m.x, 7.8, m.z, mr.cx or mr.tx, mr.cy or 8.0, mr.cz or mr.tz, { 0.35, 0.95, 1.0, 1.0 }, { 0.5, 2.0, 2.5 }, 0.18, 0.18)
                    if mr.ent then eng.scene.despawn(mr.ent) end
                    if mr.ring_ent then eng.scene.despawn(mr.ring_ent) end
                    table.remove(S.mortars, #S.mortars)
                end
            end

            if m.spec.perk == "medic" and m.fire_cd <= 0.0 and pmech.alive then
                local healed = A.heal_weakest_zone(pmech, S.data.weapons.nano_weld.heal)
                if healed then
                    m.fire_cd = 1.4
                    m.heat = m.heat + S.data.weapons.nano_weld.heat
                    spawn_beam(pid, m.x, 7.6, m.z, pmech.x, 7.6, pmech.z, { 0.25, 1.0, 0.72, 1.0 }, { 0.35, 1.8, 1.1 }, 0.22, 0.25)
                    say(eng.i18n.t("quips_weld"), 3.0)
                end
            elseif foe and (foe.alerted or ord == "focus") and fd < 110.0 and m.heat < 78.0 and m.fire_cd <= 0.0 then
                local zn = (ord == "focus") and ZONES[S.target_zone_idx or 2] or ZONES[((i + math.floor(S.t * 3)) % #ZONES) + 1]
                local wscale = (ord == "focus") and 0.78 or 0.32
                A.fire_mech_primary(m, foe, zn, pid, wscale, true)
                m.fire_cd = (ord == "focus") and 0.68 or 1.20
            end
            sync_mech_visual(m)
        end
    end

    -- Hostile Corporate Mechs (prioritize active player when within duel distance so player feels real incoming fire!)
    for i = 1, #S.enemies do
        local em = S.enemies[i]
        if em.alive then
            local tgt, best_score = nil, 1e9
            for k = 1, #S.squad do
                local sm = S.squad[k]
                if sm.alive then
                    local d = eng.math.dist3(em.x, 0, em.z, sm.x, 0, sm.z)
                    local score = (sm == pmech) and (d * 0.62) or d
                    if score < best_score then best_score = score; tgt = sm end
                end
            end
            if tgt then A.step_enemy_mech(em, tgt, dt, b_heat, pid) end
        end
    end
end

-- ---------------------------------------------------------------------------
-- 8b. CoreUnit Arena Mode (4 Maps, 5 Escalating Waves & Tactical Bot Pilots)
-- ---------------------------------------------------------------------------
local ARENA_BOT_SKILLS = { "novice", "human", "ace" }

function A.arena_cfg()
    if not S.arena_cfg then
        S.arena_cfg = { map_idx = 1, crew_idx = 1, squad_size = 5, bot_watch = false, bot_skill = "human" }
    end
    return S.arena_cfg
end

local function spawn_arena_silos(amap, skip_vis)
    local pid = S.pk.planet
    for i = 1, #(S.hazard_silos or {}) do
        if S.hazard_silos[i].root then eng.scene.despawn(S.hazard_silos[i].root) end
    end
    S.hazard_silos = {}
    local pm = S.js_mats or {}
    local mat_ship = pm.ship or { color = { 0.88, 0.90, 0.94, 1.0 }, metallic = 0.48, roughness = 0.42 }
    local mat_cy   = pm.cyan or { color = { 0.24, 0.95, 1.0, 1.0 }, emissive = { 0.40, 2.1, 2.6 }, roughness = 0.10 }
    local mat_amb  = pm.amb  or { color = { 1.0, 0.65, 0.18, 1.0 }, emissive = { 2.0, 1.1, 0.25 }, roughness = 0.12 }
    local smesh = (not skip_vis) and ((S.meshes and S.meshes.pl_cryo_silo) or (S.meshes and S.meshes.cyl)) or nil
    local sgmesh = (not skip_vis) and ((S.meshes and S.meshes.pl_cryo_silo_g) or (S.meshes and S.meshes.cyl)) or nil
    for si = 1, #(amap.silos or {}) do
        local sp = amap.silos[si]
        local sr = nil
        if smesh then
            sr = eng.scene.spawn("ar_silo_r_" .. si)
            eng.scene.set_pocket(sr, pid); eng.scene.set_pos(sr, sp.x, 0.0, sp.z)
            S.planet_ents[#S.planet_ents + 1] = sr
            S.planet_ents[#S.planet_ents + 1] = spawn_mesh(pid, sr, "ar_silo_" .. si, { 0, 0, 0 }, { 1, 1, 1 }, nil, smesh, mat_ship, false)
            if sgmesh then
                S.planet_ents[#S.planet_ents + 1] = spawn_mesh(pid, sr, "ar_silog_" .. si, { 0, 0, 0 }, { 1, 1, 1 }, nil, sgmesh, (sp.kind == "cryo") and mat_cy or mat_amb, false)
            end
        end
        S.hazard_silos[si] = { root = sr, x = sp.x, z = sp.z, kind = sp.kind, hp = 35.0, alive = true }
    end
end

local function scale_enemy_for_wave(em, hp_scale, dmg_scale)
    local hs = hp_scale or 1.0
    if hs ~= 1.0 then
        for zi = 1, #ZONES do
            local z = em.zones[ZONES[zi]]
            z.a = math.max(4, math.floor(z.a * hs + 0.5))
            z.max_a = z.a
            z.i = math.max(4, math.floor(z.i * hs + 0.5))
            z.max_i = z.i
        end
    end
    em.arena_dmg_scale = dmg_scale or 1.0
    em.alerted = true
    return em
end

local function pick_arena_spawn(slot_idx, total_slots, radius, ax, az)
    local spread = (total_slots > 1) and ((slot_idx - 1) / (total_slots - 1) - 0.5) or 0.0
    local ang = spread * 2.15 -- fan across North/East/West bays
    local r = radius - 13.0
    local sx, sz = math.sin(ang) * r, -math.cos(ang) * r
    if eng.math.dist3(sx, 0, sz, ax, 0, az) < 42.0 then
        sx, sz = -sx, -sz
    end
    local yaw = math.atan2(-(ax - sx), -(az - sz)) * (180.0 / math.pi)
    return sx, sz, yaw
end

function A.spawn_arena_wave(wave_idx, skip_vis, custom_wd)
    if not S.arena or not S.arena.active then return false end
    local waves = S.arena.custom_waves or S.data.arena_waves or {}
    local wd = custom_wd or waves[wave_idx]
    if not wd then return false end
    local pid = S.pk.planet
    for i = 1, #(S.enemies or {}) do despawn_mech_visual(S.enemies[i]) end
    for i = 1, #(S.shield_pylons or {}) do
        if S.shield_pylons[i].root then eng.scene.despawn(S.shield_pylons[i].root) end
    end
    S.enemies = {}
    S.shield_pylons = {}
    S.arena.wave = wave_idx
    S.arena.active_wd = wd
    S.arena.wave_label = wd.label or ("Wave " .. tostring(wave_idx))
    S.arena.reinforce_q = {}

    local sz_key = (S.arena.squad_size == 1) and "solo" or ((S.arena.squad_size == 3) and "lance" or "squad")
    local sc_map = S.data.arena_size_scale or {}
    local sz_sc = sc_map[S.arena.squad_size] or { hp = 1.0, dmg = 1.0, pylons = 2, pylon_hp = 85.0, heal_mul = 1.0, nuke_cap = 4 }
    local roster = wd[sz_key] or wd.solo
    local rq = (sz_key == "squad" and wd.reinforce_squad) or (sz_key == "lance" and wd.reinforce_lance) or {}
    for i = 1, #rq do S.arena.reinforce_q[i] = rq[i] end

    local ax, az, n_alive = 0.0, 32.0, 0
    for i = 1, #(S.squad or {}) do
        if S.squad[i].alive then ax, az, n_alive = ax + S.squad[i].x, az + S.squad[i].z, n_alive + 1 end
    end
    if n_alive > 0 then ax, az = ax / n_alive, az / n_alive end

    local r = S.arena.radius or 78.0
    local eff_hp = (wd.hp_scale or 1.0) * (sz_sc.hp or 1.0)
    local eff_dmg = (wd.dmg_scale or 1.0) * (sz_sc.dmg or 1.0)
    for i = 1, math.min(5, #roster) do
        local ex, ez, eyaw = pick_arena_spawn(i, math.min(5, #roster), r, ax, az)
        local em = A.create_mech_state(i, true, ex, ez, eyaw, S.data, 0, nil, 1, roster[i])
        scale_enemy_for_wave(em, eff_hp, eff_dmg)
        if not skip_vis then
            spawn_mech_visual(em, pid, S.meshes, S.texs, "ar_foe_" .. wave_idx .. "_" .. i)
            sync_mech_visual(em)
        end
        S.enemies[i] = em
    end

    local n_py = ((wd.pylons or 0) > 0) and (wd.pylons_exact or sz_sc.pylons or wd.pylons) or 0
    if n_py > 0 then
        local py_pts = { { -22.0, -(r - 22.0) }, { 22.0, -(r - 22.0) }, { 0.0, -(r - 16.0) } }
        local pm = S.js_mats or {}
        local mat_ship = pm.ship or { color = { 0.88, 0.90, 0.94, 1.0 }, metallic = 0.48, roughness = 0.42 }
        local mat_m    = pm.ship_m or { color = { 0.92, 0.94, 0.98, 1.0 }, metallic = 0.86, roughness = 0.20 }
        local mat_cy   = pm.cyan or { color = { 0.24, 0.95, 1.0, 1.0 }, emissive = { 0.40, 2.1, 2.6 }, roughness = 0.10 }
        local pmesh  = (not skip_vis) and ((S.meshes and S.meshes.pl_shield_pylon) or (S.meshes and S.meshes.cyl)) or nil
        local pmmesh = (not skip_vis) and ((S.meshes and S.meshes.pl_shield_pylon_m) or (S.meshes and S.meshes.cyl)) or nil
        local pgmesh = (not skip_vis) and ((S.meshes and S.meshes.pl_shield_pylon_g) or (S.meshes and S.meshes.cyl)) or nil
        for pi = 1, math.min(n_py, #py_pts) do
            local px, pz = py_pts[pi][1], py_pts[pi][2]
            local pr, pg = nil, nil
            if pmesh then
                pr = eng.scene.spawn("ar_py_r_" .. wave_idx .. "_" .. pi)
                eng.scene.set_pocket(pr, pid); eng.scene.set_pos(pr, px, 0.0, pz)
                S.planet_ents[#S.planet_ents + 1] = pr
                S.planet_ents[#S.planet_ents + 1] = spawn_mesh(pid, pr, "ar_py_" .. pi, { 0, 0, 0 }, { 1, 1, 1 }, nil, pmesh, mat_ship, false)
                if pmmesh then S.planet_ents[#S.planet_ents + 1] = spawn_mesh(pid, pr, "ar_pym_" .. pi, { 0, 0, 0 }, { 1, 1, 1 }, nil, pmmesh, mat_m, false) end
                if pgmesh then pg = spawn_mesh(pid, pr, "ar_pyg_" .. pi, { 0, 0, 0 }, { 1, 1, 1 }, nil, pgmesh, mat_cy, false); S.planet_ents[#S.planet_ents + 1] = pg end
            end
            S.shield_pylons[pi] = { root = pr, glow = pg, x = px, z = pz, hp = (wd.pylon_hp or sz_sc.pylon_hp or 85.0), alive = true }
        end
    end

    S.target_idx = 1
    S.target_zone_idx = 2
    if not skip_vis then
        emit_sfx("alarm", S.sfx and S.sfx.alarm, 0, 2.0, 0, pid)
        say("ARENA " .. S.arena.wave_label .. " (" .. tostring(#roster + #S.arena.reinforce_q) .. " Hostiles)!", 3.8)
    end
    return true
end

function A.build_arena_map(opts)
    opts = opts or {}
    local cfg = A.arena_cfg()
    local maps = S.data.arena_maps or {}
    local map_idx = eng.math.clamp(math.floor(opts.map_idx or cfg.map_idx or 1), 1, math.max(1, #maps))
    local crew_idx = eng.math.clamp(math.floor(opts.crew_idx or cfg.crew_idx or (S.career and S.career.active_crew) or 1), 1, 5)
    local squad_size = opts.squad_size or cfg.squad_size or 5
    if squad_size ~= 1 and squad_size ~= 3 and squad_size ~= 5 then squad_size = 5 end
    local bot_watch = (opts.bot_watch ~= nil) and (opts.bot_watch == true) or (cfg.bot_watch == true)
    local bot_skill = opts.bot_skill or cfg.bot_skill or "human"
    local skip_vis = opts.skip_vis == true
    local seed = opts.seed or (7100 + map_idx * 97 + squad_size * 13)

    cfg.map_idx, cfg.crew_idx, cfg.squad_size, cfg.bot_watch, cfg.bot_skill = map_idx, crew_idx, squad_size, bot_watch, bot_skill
    local amap = maps[map_idx] or maps[1]
    local b = S.data.biomes[amap.biome_id] or S.data.biomes.volcanic
    local pid = S.pk.planet

    local prev = (S.arena and S.arena.prev) or {
        planet = S.selected_planet or 1,
        contract_phase = S.contract_phase or "NONE",
        dropship_landed = S.dropship_landed == true,
        active_crew = (S.career and S.career.active_crew) or 1,
    }
    if not skip_vis then
        A.sync_orbital_visuals(false)
        A.sync_jumpship_visuals(nil)
        A.sync_dropship_visuals(false)
        A.sync_drop_visuals(false)
        clear_planet_visuals()
    else
        S.beams, S.plasma_bolts, S.mortars, S.warheads, S.molten_zones, S.flashes = {}, {}, {}, {}, {}, {}
        S.salvage_crates, S.aa_turrets, S.convoy, S.beacons, S.voxels = {}, {}, {}, {}, {}
        S.vip, S.thumper, S.hotdrop, S.magma_vent = nil, nil, nil, nil
    end

    local wave_list = opts.waves or S.data.arena_waves or {}
    S.arena = {
        active = true, skip_vis = skip_vis, map_idx = map_idx, map_id = amap.id, map_name = amap.name,
        biome_id = amap.biome_id, heat_mod = amap.heat_mod or b.heat_mod, gravity_g = amap.gravity_g or b.gravity_g,
        radius = amap.radius or 78.0, squad_size = squad_size, bot_watch = bot_watch, bot_skill = bot_skill,
        wave = 1, max_waves = #wave_list, custom_waves = opts.waves, active_wd = nil, wave_label = "", wave_pause_t = 0.0,
        score = 0, kills = 0, ally_losses = 0, prize = 0, time = 0.0, result = nil, nuke_cd = 0.0,
        role_doctrine = (opts.role_doctrine ~= false), focus_target = nil,
        role_stats = { heals = 0, hp_healed = 0, combos = 0, marks = 0, nukes_c6p = 0, snipes = 0, peels = 0, overheats = 0 },
        death_order = {}, reinforce_q = {}, obstacles = {}, prev = prev,
    }
    S.focus_combo_cd = 0.0
    S.planet_needs_build = false
    S.voxels = {}
    S.beacons = {}
    S.convoy = {}
    S.aa_turrets = {}
    S.vip, S.thumper, S.hotdrop, S.magma_vent = nil, nil, nil, nil
    S.squad_order = "focus"
    S.hold_x, S.hold_z = 0.0, 36.0
    S.collateral_cbills = 0
    S.nuke_type = "fission"
    S.wind_x = amap.wind_x or 0.0
    S.ecm_jammed, S.ecm_said, S.hotdrop_done = false, false, false
    S.pylon_beam_acc, S.vent_cd = 0.0, 6.5
    S.career.active_crew = crew_idx
    eng.math.seed(seed)

    local function add_pe(e) S.planet_ents[#S.planet_ents + 1] = e; return e end
    if not skip_vis then
        eng.fx.sky(eng, b.sky, { pocket = pid })
        eng.render.set_retro({
            preset = "lowres_realism", pixel_height = (S.settings and S.settings.pixel_height) or 360, sharp_upscale = 1,
            ssao = 0.78, volumetric_fog = 0.44, fog_sun_scatter = 0.62,
            fog_density = b.fog_density * 0.65, fog_color = b.fog_color, fog_height = 6.5, bloom = 0.48,
        })
        eng.render.set_water(false)
        eng.physics.set_fluid(pid, -50.0, 1000.0, 0.0, 0.0, 0.0, false)
        eng.physics.set_gravity(pid, 0.0, -9.81 * S.arena.gravity_g, 0.0)
        if eng.physics.set_wind then eng.physics.set_wind(pid, S.wind_x, 0.0, 0.0) end
        if not S.planet_sun_light then
            S.planet_sun_light = eng.render.add_light({ type = "dir", pocket = pid, dir = { -0.55, -0.54, -0.62 }, color = b.sun, shadow = true })
        else
            eng.render.set_light(S.planet_sun_light, { pocket = pid, dir = { -0.55, -0.54, -0.62 }, color = b.sun })
        end
        local gtex = (S.texs and S.texs.biomes and S.texs.biomes[b.tex]) or (S.texs and S.texs.rivets)
        local gmat = { tex = gtex, color = b.ground, roughness = 0.82 }
        add_pe(spawn_mesh(pid, nil, "ar_floor", { 0.0, -0.25, 0.0 }, { 220.0, 0.5, 220.0 }, nil, (S.meshes and S.meshes.pl_ground_tile) or S.meshes.box, gmat, true))
        if S.meshes and S.meshes.pl_horizon_skirt then
            add_pe(spawn_mesh(pid, nil, "ar_hskirt", { 0.0, -0.08, 0.0 }, { 1.0, 1.0, 1.0 }, nil, S.meshes.pl_horizon_skirt,
                { tex = gtex, color = { b.ground[1] * 0.88, b.ground[2] * 0.86, b.ground[3] * 0.88, 1.0 }, roughness = 0.92 }, false))
        end
        local pm = S.js_mats or {}
        local mat_ship = pm.ship or { color = { 0.88, 0.90, 0.94, 1.0 }, metallic = 0.48, roughness = 0.42 }
        local mat_m    = pm.ship_m or { color = { 0.92, 0.94, 0.98, 1.0 }, metallic = 0.86, roughness = 0.20 }
        local mat_cy   = pm.cyan or { color = { 0.24, 0.95, 1.0, 1.0 }, emissive = { 0.40, 2.1, 2.6 }, roughness = 0.10 }
        local mat_amb  = pm.amb  or { color = { 1.0, 0.65, 0.18, 1.0 }, emissive = { 2.0, 1.1, 0.25 }, roughness = 0.12 }
        local mat_rock = { tex = gtex, color = { b.ground[1] * 1.12, b.ground[2] * 1.08, b.ground[3] * 1.04, 1.0 }, roughness = 0.86, cast_shadow = true }

        -- Enclosed Colosseum Ring Wall (12 perimeter mesas/barricades around radius!)
        local wr = S.arena.radius + 4.0
        for ri = 1, 12 do
            local ang = (ri - 1) * (math.pi * 2.0 / 12.0)
            local wx, wz = math.sin(ang) * wr, math.cos(ang) * wr
            local wmesh = (ri % 2 == 1) and ((S.meshes and S.meshes.pl_mesa) or S.meshes.box) or ((S.meshes and S.meshes.pl_ridge) or S.meshes.box)
            add_pe(spawn_mesh(pid, nil, "ar_wall_" .. ri, { wx, 5.5, wz }, { 24.0, 11.0, 12.0 }, { 0.0, ang * (180.0 / math.pi), 0.0 }, wmesh, mat_rock, true))
        end
        spawn_biome_landmark(pid, amap.biome_id, 0.0, -(S.arena.radius - 6.0), 0.0, mat_ship, mat_m, (amap.biome_id == "volcanic") and mat_amb or mat_cy, add_pe)
        if amap.biome_id == "volcanic" then
            add_pe(spawn_box(pid, nil, "ar_lava", { 0.0, 0.03, 0.0 }, { 14.0, 0.06, 14.0 }, S.meshes.box, eng.fx.material("lava"), false))
        end
    end

    -- Build tactical Arena cover blocks (voxel bunkers/towers + rock mesas) & record exact AABBs for sim parity!
    local bps = S.data.voxel_blueprints or {}
    local gtex = (S.texs and S.texs.biomes and S.texs.biomes[b.tex]) or (S.texs and S.texs.rivets)
    local mat_rock = { tex = gtex, color = { b.ground[1] * 1.12, b.ground[2] * 1.08, b.ground[3] * 1.04, 1.0 }, roughness = 0.86, cast_shadow = true }
    for ci = 1, #(amap.cover or {}) do
        local cv = amap.cover[ci]
        if cv.kind == "voxel" then
            local bp = bps[cv.bp] or bps.fort_bunker
            local sx, sz, sy, vs = bp.sx or 6, bp.sz or 6, #bp.layers, bp.vs or 1.30
            S.arena.obstacles[#S.arena.obstacles + 1] = {
                x0 = cv.x, x1 = cv.x + sx * vs, y0 = 0.0, y1 = sy * vs, z0 = cv.z, z1 = cv.z + sz * vs,
            }
            if not skip_vis then
                local mid, vid = eng.asset.voxel_ascii(bp.layers, sx, sy, sz, vs)
                local ve = add_pe(eng.scene.spawn("ar_vox_" .. ci))
                eng.scene.set_pocket(ve, pid); eng.scene.set_pos(ve, cv.x, 0.0, cv.z)
                eng.scene.set_mesh(ve, mid, { color = b.vox_col, metallic = 0.25, roughness = 0.70, cast_shadow = true })
                eng.physics.add_body(ve, { shape = "voxel", motion = "static", pocket = pid, voxel_id = vid })
                S.voxels[#S.voxels + 1] = { ent = ve, vid = vid, x = cv.x, z = cv.z, sx = sx, sy = sy, sz = sz, vs = vs, hits = 0 }
            end
        else
            local hw, hh = (cv.w or 14.0) * 0.5, (cv.h or 9.0)
            S.arena.obstacles[#S.arena.obstacles + 1] = {
                x0 = cv.x - hw, x1 = cv.x + hw, y0 = 0.0, y1 = hh, z0 = cv.z - hw * 0.85, z1 = cv.z + hw * 0.85,
            }
            if not skip_vis then
                local mmesh = (S.meshes and S.meshes.pl_mesa) or S.meshes.box
                add_pe(spawn_mesh(pid, nil, "ar_cov_" .. ci, { cv.x, hh * 0.5, cv.z }, { cv.w or 14.0, hh, (cv.w or 14.0) * 0.85 }, { 0.0, cv.yaw or 0.0, 0.0 }, mmesh, mat_rock, true))
            end
        end
    end
    spawn_arena_silos(amap, skip_vis)

    -- Deploy selected CoreUnit Mechs (Solo 1, Lance 3, or Full CoreUnit 5) hot & tournament-calibrated!
    local active_set = {}
    active_set[crew_idx] = true
    local deployed = { crew_idx }
    for step = 1, 4 do
        if #deployed >= squad_size then break end
        local idx = ((crew_idx - 1 + step) % 5) + 1
        active_set[idx] = true
        deployed[#deployed + 1] = idx
    end
    local sz_sc = (S.data.arena_size_scale and S.data.arena_size_scale[squad_size]) or { nuke_cap = 4 }
    local arena_up = { armor_lvl = 1, gyro_lvl = 1, nuke_rack_lvl = 0 }
    S.squad = {}
    local slot_n = 0
    for i = 1, 5 do
        local is_dep = active_set[i] == true
        if is_dep then slot_n = slot_n + 1 end
        local ox = is_dep and ((slot_n - (squad_size + 1) * 0.5) * 11.0) or 0.0
        local oz = (S.arena.radius - 22.0) + math.abs(ox) * 0.14
        local m = A.create_mech_state(i, false, ox, oz, 0.0, S.data, 2, arena_up, 1)
        m.startup_stage = 3
        m.alive = is_dep
        m.bot_cd = 0.0
        if squad_size > 1 then
            local cap = (i == 2) and (sz_sc.nuke_cap + 1) or sz_sc.nuke_cap
            m.nukes = math.min(m.nukes, cap)
        end
        if is_dep and not skip_vis then
            spawn_mech_visual(m, pid, S.meshes, S.texs, "ar_cu_" .. m.callsign)
            sync_mech_visual(m)
        end
        S.squad[i] = m
    end

    if S.dropship and S.dropship.entity and not skip_vis then
        eng.scene.set_pos(S.dropship.entity, 0.0, -90.0, 0.0)
    end
    S.mission_stats = { kills = 0, limbs = 0, nukes = 0, start_t = S.t or 0.0 }
    A.spawn_arena_wave(1, skip_vis)
    S.ui_mode = "playing"
    if not skip_vis then
        A.enter_stage("mech_cockpit")
        S.ext_cam = bot_watch
        eng.input.set_mouse_lock(not bot_watch)
    end
    return true
end

local function mech_min_armor_frac(sm)
    local best = 1.0
    for i = 1, #ZONES do
        local k = ZONES[i]
        local z = sm.zones[k]
        if (not z.lost) and z.max_a > 0 then
            local f = z.a / z.max_a
            if k == "CT" or k == "HD" then f = f * 0.88 end
            if f < best then best = f end
        end
    end
    return best
end

function A.step_coreunit_bot(m, dt, b_heat, pid, skill, skip_vis)
    if not m or not m.alive then return end
    local sk = skill or "human"
    local ar = S.arena
    local role_on = (sk ~= "novice") and ((not ar) or ar.role_doctrine ~= false)
    local rs = ar and ar.role_stats
    m.bot_cd = math.max(0.0, (m.bot_cd or 0.0) - dt)

    -- 1. Role-aware target selection (Shield Pylons -> XRAY focus mark -> role priority: DRDOOM counter-snipes SHADOW, BLOODMAKER peels LOCUST off FOENX/DRDOOM!)
    local tgt, best_d, tgt_pylon = nil, 1e9, nil
    if sk ~= "novice" and A.count_live_pylons() > 0 then
        local pbest = 1e9
        for pi = 1, #(S.shield_pylons or {}) do
            local py = S.shield_pylons[pi]
            if py.alive then
                local d = eng.math.dist3(m.x, 0, m.z, py.x, 0, py.z)
                if d < pbest then pbest = d; tgt_pylon = py end
            end
        end
    end
    local focus_t = (role_on and ar and ar.focus_target and ar.focus_target.alive) and ar.focus_target or nil
    local foenx = (S.squad and S.squad[5] and S.squad[5].alive) and S.squad[5] or nil
    local drdoom = (S.squad and S.squad[3] and S.squad[3].alive) and S.squad[3] or nil
    local best_score = 1e9
    for i = 1, #(S.enemies or {}) do
        local em = S.enemies[i]
        if em.alive then
            local d = eng.math.dist3(m.x, 0, m.z, em.x, 0, em.z)
            local pri = 1.0
            if sk ~= "novice" then
                if em.archetype == "SHADOW" then pri = (role_on and m.callsign == "DRDOOM") and 0.42 or 0.68
                elseif em.archetype == "LOCUST" and d < 36.0 then pri = 0.62
                elseif em.is_boss and A.count_live_pylons() > 0 then pri = 1.65
                elseif (em.shutdown_t or 0.0) > 0.0 then pri = 0.68 end
                if role_on then
                    if m.callsign == "BLOODMAKER" then
                        if (foenx and eng.math.dist3(em.x, 0, em.z, foenx.x, 0, foenx.z) <= 28.0)
                            or (drdoom and eng.math.dist3(em.x, 0, em.z, drdoom.x, 0, drdoom.z) <= 26.0) then
                            pri = pri * 0.42
                        elseif em.archetype == "DREAD" or em.is_boss then
                            pri = pri * 0.78
                        end
                    elseif m.callsign == "C6P" and ar and ar.squad_size > 1 and (em.archetype == "DREAD" or em.is_boss) then
                        pri = pri * 0.78
                    end
                    if focus_t and em == focus_t and m.callsign ~= "DRDOOM" then
                        pri = pri * ((m.callsign == "C6P") and 0.56 or 0.68)
                    end
                end
                local ct = em.zones.CT
                pri = pri * (0.72 + 0.28 * ((ct.a + ct.i) / math.max(1.0, ct.max_a + ct.max_i)))
            end
            if d * pri < best_score then best_score = d * pri; best_d = d; tgt = em end
        end
    end
    if role_on and m.callsign == "XRAY" and ar and tgt then
        if not (tgt.is_boss and A.count_live_pylons() > 0) then ar.focus_target = tgt end
        local ctgt = (ar.focus_target and ar.focus_target.alive) and ar.focus_target or tgt
        if ar.squad_size >= 3 and (S.focus_combo_cd or 0.0) <= 0.0 and ctgt and ctgt.alive and not (ctgt.is_boss and A.count_live_pylons() > 0) then
            if A.trigger_wingman_focus_combo(ctgt, pid, 1) > 0 and rs then rs.combos = rs.combos + 1 end
        end
    end

    -- 2. FOENX Medic Role: locate most wounded ally across ALL 8 armor zones so FOENX actively shadows & heals them!
    local heal_tgt, heal_d = nil, 1e9
    if m.spec.perk == "medic" and role_on then
        local worst_f = 0.84
        for k = 1, #(S.squad or {}) do
            local sm = S.squad[k]
            if sm.alive and sm ~= m then
                local f = mech_min_armor_frac(sm)
                if f < worst_f then
                    worst_f = f
                    heal_tgt = sm
                    heal_d = eng.math.dist3(m.x, 0, m.z, sm.x, 0, sm.z)
                end
            end
        end
        if ((not heal_tgt) or worst_f > 0.52) and m.heat < 68.0 then
            if (m.zones.CT.a / math.max(1.0, m.zones.CT.max_a)) < 0.62 then heal_tgt, heal_d = m, 0.0 end
        end
    end

    if not tgt and not tgt_pylon then
        A.step_mech_sim(m, dt, { pocket = pid, full_stop = true }, b_heat, false)
        if not skip_vis then sync_mech_visual(m) end
        return
    end

    -- 3. Check hazards: incoming enemy mortars, volcanic vents, and molten slag zones!
    local in_danger, dgx, dgz = false, 0.0, 0.0
    for mi = 1, #(S.mortars or {}) do
        local mr = S.mortars[mi]
        if (not mr.is_ally) and eng.math.dist3(m.x, 0, m.z, mr.tx, 0, mr.tz) <= mr.rad + 2.5 then
            in_danger, dgx, dgz = true, mr.tx, mr.tz; break
        end
    end
    if (not in_danger) and S.magma_vent and eng.math.dist3(m.x, 0, m.z, S.magma_vent.x, 0, S.magma_vent.z) <= 8.5 then
        in_danger, dgx, dgz = true, S.magma_vent.x, S.magma_vent.z
    end
    if (not in_danger) then
        for zi = 1, #(S.molten_zones or {}) do
            local mz = S.molten_zones[zi]
            if eng.math.dist3(m.x, 0, m.z, mz.x, 0, mz.z) <= mz.rad + 1.5 then
                in_danger, dgx, dgz = true, mz.x, mz.z; break
            end
        end
    end

    local aim_x = tgt_pylon and tgt_pylon.x or tgt.x
    local aim_z = tgt_pylon and tgt_pylon.z or tgt.z
    local aim_d = eng.math.dist3(m.x, 0, m.z, aim_x, 0, aim_z)
    local bearing = math.atan2(-(aim_x - m.x), -(aim_z - m.z)) * (180.0 / math.pi)

    if m.bot_cd <= 0.0 then
        m.bot_cd = (sk == "novice") and 0.45 or ((sk == "human") and 0.18 or 0.0)
        m.bot_orbit_t = (m.bot_orbit_t or 0.0) + math.max(dt, m.bot_cd)
        if m.bot_orbit_t >= 3.2 then m.bot_orbit_t = 0.0; m.orbit_dir = -(m.orbit_dir or 1.0) end
        local pref_min, pref_max = 36.0, 62.0
        if m.callsign == "DRDOOM" then pref_min, pref_max = 58.0, 94.0
        elseif m.callsign == "BLOODMAKER" then pref_min, pref_max = 16.0, 34.0
        elseif m.callsign == "C6P" then pref_min, pref_max = 34.0, 58.0
        elseif m.callsign == "FOENX" then pref_min, pref_max = 38.0, 64.0 end
        if in_danger and (sk ~= "novice" or eng.math.rand() < 0.25) then
            local away = math.atan2(-(m.x - dgx), -(m.z - dgz)) * (180.0 / math.pi)
            m.bot_leg_yaw = away
            m.bot_jet = (m.jet_fuel > 24.0)
            m.bot_dash = (sk ~= "novice" and (m.dash_t or 0.0) <= 0.0 and m.jet_fuel >= 36.0) and ((m.orbit_dir or 1.0) > 0 and 1 or -1) or 0
        elseif heal_tgt and heal_tgt ~= m and heal_d > 42.0 then
            -- FOENX stays at safe 38-46m Nano-Weld standoff behind the frontline instead of diving into melee!
            m.bot_leg_yaw = math.atan2(-(heal_tgt.x - m.x), -(heal_tgt.z - m.z)) * (180.0 / math.pi)
            m.bot_jet = (heal_d > 56.0 and m.jet_fuel > 34.0)
            m.bot_dash = 0
        else
            m.bot_jet = false
            m.bot_dash = 0
            local leg_off = 68.0 * (m.orbit_dir or 1.0)
            if aim_d > pref_max then leg_off = 22.0 * (m.orbit_dir or 1.0)
            elseif aim_d < pref_min then leg_off = 124.0 * (m.orbit_dir or 1.0) end
            m.bot_leg_yaw = bearing + leg_off
        end
        local jitter = (sk == "novice") and eng.math.range(-22.0, 22.0) or ((sk == "human") and eng.math.range(-5.0, 5.0) or 0.0)
        m.bot_aim_yaw = bearing + jitter
        if m.callsign == "C6P" then m.fire_mode = (m.heat > 40.0 and sk ~= "novice") and "chain" or "alpha" end
    end

    local leg_dy = (((m.bot_leg_yaw or bearing) - m.leg_yaw + 540.0) % 360.0) - 180.0
    -- Shield-siding on FOENX while cannon is cooling down or while channeling Nano-Weld!
    local want_torso_world = m.bot_aim_yaw or bearing
    if m.callsign == "FOENX" and sk ~= "novice" and (m.fire_cd > 0.14 or (heal_tgt and heal_tgt ~= m and heal_d <= 48.0)) and not m.zones.LT.lost then
        want_torso_world = bearing - ((sk == "ace") and 68.0 or 58.0)
    end
    local want_torso = ((want_torso_world - m.leg_yaw + 540.0) % 360.0) - 180.0
    local max_tturn = (sk == "novice") and 75.0 or 145.0
    local t_step = eng.math.clamp(want_torso - m.torso_yaw, -max_tturn * dt, max_tturn * dt)
    m.throttle_step = (sk == "novice" and (math.floor((S.t or 0) * 2) % 3 == 0)) and 1 or 3

    local dash_d = m.bot_dash or 0
    m.bot_dash = 0
    A.step_mech_sim(m, dt, {
        leg_turn = eng.math.clamp(-leg_dy / 22.0, -1.0, 1.0),
        torso_dyaw = t_step,
        jet = m.bot_jet == true,
        dash_dir = dash_d,
        pocket = pid,
    }, b_heat, false)

    -- 4. Emergency Cryo-Coolant Flush
    local cool_thr = (sk == "novice") and 94.0 or ((sk == "human") and 74.0 or 70.0)
    if (m.coolant or 0) > 0 and m.heat >= cool_thr then
        A.use_coolant_flush(m)
    end

    -- 5. FOENX Active Nano-Weld Repair Beam (heals any wounded zone at real spec cadence!)
    if heal_tgt and m.fire_cd <= 0.0 and m.heat < 82.0 and heal_d <= 48.0 then
        local nw = S.data.weapons.nano_weld
        if A.heal_weakest_zone(heal_tgt, nw.heal) then
            m.fire_cd = (heal_tgt == m) and 1.20 or ((sk == "ace") and 0.55 or 0.72)
            m.heat = m.heat + nw.heat
            if rs then rs.heals = rs.heals + 1; rs.hp_healed = rs.hp_healed + nw.heal end
            if heal_tgt ~= m then
                spawn_beam(pid, m.x, 7.6, m.z, heal_tgt.x, 7.6, heal_tgt.z, { 0.25, 1.0, 0.72, 1.0 }, { 0.35, 1.8, 1.1 }, 0.22, 0.25)
            end
        end
    end

    -- 6. Tactical Mini-Nuke (C6P Weapons Specialist takes cluster/pylon priority; squad-shared nuke_cd prevents overlap!)
    local ar_ncd = (ar and ar.nuke_cd) or 0.0
    if m.nukes > 0 and m.nuke_cd <= 0.0 and ar_ncd <= 0.0 and m.heat < 74.0 and sk ~= "novice" then
        local wkind, nx, nz = nil, nil, nil
        if tgt_pylon and aim_d <= 95.0 then
            wkind, nx, nz = "emp", tgt_pylon.x, tgt_pylon.z
        elseif tgt and best_d <= 92.0 then
            local near_n = 0
            for ei = 1, #(S.enemies or {}) do
                local oe = S.enemies[ei]
                if oe.alive and eng.math.dist3(tgt.x, 0, tgt.z, oe.x, 0, oe.z) <= 18.0 then near_n = near_n + 1 end
            end
            local c6p_solo_nuke = (m.callsign == "C6P" and ar and ar.squad_size == 1 and m.nukes >= 2 and (tgt.archetype == "DREAD" or tgt.archetype == "SHADOW"))
            if (near_n >= 2) or (tgt.is_boss and A.count_live_pylons() == 0) or c6p_solo_nuke or (sk == "ace" and tgt.archetype == "DREAD" and m.nukes >= 2) then
                wkind = (tgt.archetype == "SHADOW" or (sk == "ace" and near_n >= 3 and m.heat > 56.0)) and "emp" or "fission"
                nx, nz = tgt.x, tgt.z
            end
        end
        if wkind and nx then
            if A.fire_mech_nuke(m, nx, nz, pid, skip_vis, wkind) and ar then
                ar.nuke_cd = (ar.squad_size > 1) and 5.0 or 1.5
                if rs and m.callsign == "C6P" then rs.nukes_c6p = rs.nukes_c6p + 1 end
            end
        end
    end

    -- 7. Tactical Hazard Silo popping on ace/human!
    if sk ~= "novice" and m.fire_cd <= 0.0 and m.heat < 82.0 then
        for si = 1, #(S.hazard_silos or {}) do
            local sl = S.hazard_silos[si]
            if sl.alive then
                local sd = eng.math.dist3(m.x, 0, m.z, sl.x, 0, sl.z)
                if sd <= 88.0 then
                    local want_pop = (sl.kind == "cryo" and m.heat >= 64.0 and sd <= 18.0)
                    if (not want_pop) and sl.kind == "fuel" then
                        for ei = 1, #(S.enemies or {}) do
                            local em = S.enemies[ei]
                            if em.alive and eng.math.dist3(sl.x, 0, sl.z, em.x, 0, em.z) <= 13.5 then want_pop = true; break end
                        end
                    end
                    if want_pop then
                        local sy = math.atan2(-(sl.x - m.x), -(sl.z - m.z)) * (180.0 / math.pi)
                        m.torso_yaw = eng.math.clamp(((sy - m.leg_yaw + 540.0) % 360.0) - 180.0, -95.0, 95.0)
                        A.fire_mech_primary(m, nil, nil, pid, 1.0, false)
                        break
                    end
                end
            end
        end
    end

    -- 8. Close-range Heavy Metal Melee Cleave (zero heat! BLOODMAKER vanguard & peel specialist!)
    if tgt and best_d <= 19.0 and (m.melee_cd or 0.0) <= 0.0 and sk ~= "novice" then
        if A.fire_mech_melee(m, tgt, (tgt.shutdown_t > 0.0) and "HD" or "CT", pid) and rs and m.callsign == "BLOODMAKER" then
            rs.peels = rs.peels + 1
        end
    end

    -- 9. Primary Cannon Fire (honors real reticle aim cone & raycast cover!)
    local max_h = (sk == "novice") and 94.0 or ((sk == "human") and 86.0 or 88.0)
    if m.fire_cd <= 0.0 and m.heat < max_h then
        if tgt_pylon and aim_d <= 122.0 then
            local py_yaw = math.atan2(-(tgt_pylon.x - m.x), -(tgt_pylon.z - m.z)) * (180.0 / math.pi)
            local diff_py = math.abs(((py_yaw - (m.leg_yaw + m.torso_yaw) + 540.0) % 360.0) - 180.0)
            if diff_py <= 12.0 and A.fire_mech_primary(m, nil, nil, pid, 1.0, false) and rs and m.callsign == "DRDOOM" then
                rs.snipes = rs.snipes + 1
            end
        elseif tgt then
            local zn = "CT"
            if sk == "ace" then
                if (tgt.shutdown_t or 0.0) > 0.0 or tgt.archetype == "SHADOW" then zn = "HD"
                elseif tgt.archetype == "DREAD" and not tgt.zones.RA.lost and tgt.zones.CT.a > 55 then zn = "RA" end
            elseif sk == "novice" then
                zn = ZONES[(math.floor((S.t or 0) * 5 + m.crew_idx) % #ZONES) + 1]
            end
            if A.fire_mech_primary(m, tgt, zn, pid, 1.0, false) and rs then
                if m.callsign == "XRAY" then rs.marks = rs.marks + 1
                elseif m.callsign == "DRDOOM" and (tgt.archetype == "SHADOW" or tgt.is_boss or best_d >= 52.0) then rs.snipes = rs.snipes + 1 end
            end
        end
    end
    if not skip_vis then sync_mech_visual(m) end
end

function A.step_arena_sim(dt, skip_vis)
    local ar = S.arena
    if not ar or not ar.active or ar.result then return end
    local pid = S.pk.planet
    local b_heat = ar.heat_mod or 1.0
    ar.time = ar.time + dt
    ar.nuke_cd = math.max(0.0, (ar.nuke_cd or 0.0) - dt)
    if skip_vis then
        S.t = (S.t or 0.0) + dt
        A.step_projectiles(dt)
    end
    A.step_planet_hazards_and_contracts(dt)

    -- Evaluate SHADOW ECM Dome for HUD/Player!
    local pmech = S.squad[S.career.active_crew]
    local jammed = false
    if pmech and pmech.alive then
        for i = 1, #(S.enemies or {}) do
            local em = S.enemies[i]
            if em.alive and em.has_ecm and (not em.zones.HD.lost) and (em.emp_t or 0.0) <= 0.0 and em.shutdown_t <= 0.0 then
                local d = eng.math.dist3(pmech.x, 0, pmech.z, em.x, 0, em.z)
                if d <= 95.0 and d > 35.0 then jammed = true; break end
            end
        end
    end
    S.ecm_jammed = jammed

    -- Auto-transfer active pilot control to next surviving CoreUnit Mech if active Mech goes down!
    local live_allies = 0
    local first_alive = nil
    for i = 1, #(S.squad or {}) do
        if S.squad[i].alive then
            live_allies = live_allies + 1
            if not first_alive then first_alive = i end
        end
    end
    if live_allies == 0 then
        ar.result = "fail"
        ar.prize = ar.wave * 600
        if not skip_vis then
            S.career.cbills = (S.career.cbills or 0) + ar.prize
            S.ui_mode = "arena_fail"
            eng.input.set_mouse_lock(false)
            emit_sfx("fail", S.sfx and S.sfx.alarm, 0, 1.5, 0, S.pocket)
            say(eng.i18n.t("quips_arena_fail"), 4.8)
        end
        return
    end
    if (not pmech or not pmech.alive) and first_alive then
        S.career.active_crew = first_alive
        pmech = S.squad[first_alive]
        if not skip_vis then sync_active_cockpit() end
    end

    -- Step CoreUnit Mechs (Bot Watch drives ALL deployed Mechs; Player mode drives wingmen with tactical CoreUnit AI!)
    for i = 1, #(S.squad or {}) do
        local m = S.squad[i]
        if m.alive then
            if ar.bot_watch or skip_vis or i ~= S.career.active_crew then
                local sk = (ar.bot_watch or skip_vis) and ar.bot_skill or "human"
                A.step_coreunit_bot(m, dt, b_heat, pid, sk, skip_vis)
            end
        end
    end

    -- Step Live Enemy Mechs (real A.step_enemy_mech; SHADOW snipers prioritize support FOENX/XRAY!)
    local live_foes = 0
    for i = 1, #(S.enemies or {}) do
        local em = S.enemies[i]
        if em.alive then
            live_foes = live_foes + 1
            local tgt, best_score = nil, 1e9
            for k = 1, #(S.squad or {}) do
                local sm = S.squad[k]
                if sm.alive then
                    local d = eng.math.dist3(em.x, 0, em.z, sm.x, 0, sm.z)
                    local score = ((not ar.bot_watch) and sm == pmech) and (d * 0.72) or d
                    if em.archetype == "SHADOW" and (sm.callsign == "FOENX" or sm.callsign == "XRAY") then
                        score = score * 0.88
                    end
                    if score < best_score then best_score = score; tgt = sm end
                end
            end
            if tgt then A.step_enemy_mech(em, tgt, dt, b_heat, pid, skip_vis) end
        end
    end

    -- Deploy queued mid-wave reinforcements when <= 3 enemies remain (keeps <= 5 live enemy rigs always!)
    local sc_map = S.data.arena_size_scale or {}
    local sz_sc = sc_map[ar.squad_size] or { hp = 1.0, dmg = 1.0, heal_mul = 1.0, nuke_cap = 4 }
    local waves_src = ar.custom_waves or S.data.arena_waves
    if live_foes <= 3 and #(ar.reinforce_q or {}) > 0 then
        local wd = ar.active_wd or waves_src[ar.wave]
        local eff_hp = (wd and wd.hp_scale or 1.0) * (sz_sc.hp or 1.0)
        local eff_dmg = (wd and wd.dmg_scale or 1.0) * (sz_sc.dmg or 1.0)
        local r = ar.radius or 78.0
        local ax, az = pmech and pmech.x or 0.0, pmech and pmech.z or 0.0
        while live_foes < 5 and #ar.reinforce_q > 0 do
            local arch = table.remove(ar.reinforce_q, 1)
            local slot_i = nil
            for k = 1, #S.enemies do
                if not S.enemies[k].alive then
                    despawn_mech_visual(S.enemies[k])
                    slot_i = k
                    break
                end
            end
            if not slot_i and #S.enemies < 5 then slot_i = #S.enemies + 1 end
            if slot_i then
                local ex, ez, eyaw = pick_arena_spawn(slot_i, 5, r, ax, az)
                local em = A.create_mech_state(slot_i, true, ex, ez, eyaw, S.data, 0, nil, 1, arch)
                scale_enemy_for_wave(em, eff_hp, eff_dmg)
                if not skip_vis then
                    spawn_mech_visual(em, pid, S.meshes, S.texs, "ar_rf_" .. ar.wave .. "_" .. slot_i .. "_" .. math.floor((S.t or 0) * 10))
                    sync_mech_visual(em)
                end
                S.enemies[slot_i] = em
                live_foes = live_foes + 1
            else
                break
            end
        end
    end

    -- Wave Clear -> Breather & Field Resupply -> Next Wave OR Arena Champion Victory!
    if live_foes == 0 and #(ar.reinforce_q or {}) == 0 then
        if ar.wave >= ar.max_waves then
            ar.result = "win"
            ar.score = ar.score + 2000 + live_allies * 400
            ar.prize = 3500 + ar.score
            if not skip_vis then
                S.career.cbills = (S.career.cbills or 0) + ar.prize
                A.save_career(S.career)
                S.ui_mode = "arena_win"
                eng.input.set_mouse_lock(false)
                emit_sfx("payout", S.sfx and S.sfx.chime, 0, 1.5, 0, S.pocket)
                say(eng.i18n.t("quips_arena_win"), 5.2)
            end
            return
        end
        if ar.wave_pause_t <= 0.0 then
            local wd = ar.active_wd or waves_src[ar.wave]
            local res = wd and wd.resupply or {}
            local hmul = sz_sc.heal_mul or 1.0
            ar.score = ar.score + ar.wave * 500
            for i = 1, #(S.squad or {}) do
                local m = S.squad[i]
                if m.alive then
                    if (res.heal or 0.0) > 0.0 then
                        A.heal_weakest_zone(m, res.heal * hmul)
                        A.heal_weakest_zone(m, res.heal * 0.65 * hmul)
                    end
                    m.heat = math.max(0.0, m.heat - 35.0)
                    m.jet_fuel = 100.0
                    m.coolant = math.min(3, (m.coolant or 0) + (res.coolant or 0))
                    local grant_n = (ar.squad_size == 1 or i == S.career.active_crew or i == 2) and (res.nukes or 0) or 0
                    m.nukes = math.min(sz_sc.nuke_cap and math.max(2, sz_sc.nuke_cap) or 4, (m.nukes or 0) + grant_n)
                end
            end
            if res.silos then
                local amap = S.data.arena_maps[ar.map_idx]
                if amap then spawn_arena_silos(amap, skip_vis) end
            end
            ar.wave_pause_t = skip_vis and 0.05 or 3.2
            if not skip_vis then
                emit_sfx("chime", S.sfx and S.sfx.chime, 0, 1.5, 0, S.pocket)
                say(eng.i18n.t("quips_arena_wave_clear"), 3.0)
            end
        else
            ar.wave_pause_t = ar.wave_pause_t - dt
            if ar.wave_pause_t <= 0.0 then
                ar.wave_pause_t = 0.0
                A.spawn_arena_wave(ar.wave + 1, skip_vis)
            end
        end
    end
end

function A.exit_arena()
    local prev = S.arena and S.arena.prev
    S.arena = nil
    clear_planet_visuals()
    if prev then
        S.selected_planet = prev.planet or 1
        S.contract_phase = prev.contract_phase or "NONE"
        S.dropship_landed = prev.dropship_landed == true
        if S.career then S.career.active_crew = prev.active_crew or 1 end
    end
    S.planet_needs_build = true
    S.ui_mode = "playing"
    A.enter_stage("station")
    eng.input.set_mouse_lock(true)
    return true
end

-- ---------------------------------------------------------------------------
-- 9. Seamless First-Person Transitions (Zero-Shortcut State Machine)
-- ---------------------------------------------------------------------------
local function apply_stage_lighting(stage)
    if not S.stage_pts or not S.stage_spots then return end
    local cfg = S.settings
    local ph = (cfg and cfg.pixel_height) or 360
    local br = (cfg and cfg.brightness) or 1.0
    local rm = cfg and cfg.reduced_motion
    local function park_all()
        for i = 1, #S.stage_pts do
            eng.render.set_light(S.stage_pts[i], { pocket = S.pk.station, pos = { 0, -100, 0 }, color = { 0, 0, 0 }, range = 0.1 })
        end
        for i = 1, #S.stage_spots do
            eng.render.set_light(S.stage_spots[i], { pocket = S.pk.station, pos = { 0, -100, 0 }, dir = { 0, -1, 0 }, color = { 0, 0, 0 }, range = 0.1, cone = 0.85 })
        end
    end
    local function set_pt(i, pk, pos, col, rng)
        eng.render.set_light(S.stage_pts[i], { pocket = pk, pos = pos, color = { col[1] * br, col[2] * br, col[3] * br }, range = rng })
    end
    local function set_sp(i, pk, pos, dir, col, rng, cone)
        eng.render.set_light(S.stage_spots[i], { pocket = pk, pos = pos, dir = dir, color = { col[1] * br, col[2] * br, col[3] * br }, range = rng, cone = cone })
    end

    park_all()
    if stage == "station" then
        eng.render.set_retro({
            preset = "lowres_realism", pixel_height = ph, sharp_upscale = 1,
            ssao = 0.86, volumetric_fog = 0.48, fog_sun_scatter = 0.0,
            fog_density = 0.026, fog_color = { 0.018, 0.014, 0.026 }, fog_height = 5.5, bloom = rm and 0.30 or 0.62,
        })
        -- Shady single-source practical lighting ONLY (zero global ceiling floodlight!):
        -- 6 localized neon/holo/reactor point lights + 7 tight downward pendant spotlights!
        set_pt(1, S.pk.station, {  6.6, 3.65, -9.1 }, { 3.80, 1.15, 1.55 }, 8.5) -- Back-bar & NO NUKES neon wash
        set_pt(2, S.pk.station, {  4.8, 2.05, -9.2 }, { 0.26, 2.55, 3.10 }, 8.2) -- Back-bar electric cyan shelf
        set_pt(3, S.pk.station, {  4.4, 1.75, -3.1 }, { 0.30, 2.50, 0.85 }, 5.0) -- Reactor beer tap uranium green
        set_pt(4, S.pk.station, { -0.4, 3.95, -9.1 }, { 3.60, 2.35, 3.10 }, 8.2) -- J.E.N.S. neon sign wash
        set_pt(5, S.pk.station, { -7.2, 1.85, -3.4 }, { 0.22, 2.30, 2.65 }, 7.2) -- Refit Mech hologram cyan spill
        set_pt(6, S.pk.station, {  9.6, 2.10,  0.0 }, { 0.35, 1.65, 2.10 }, 6.5) -- Iris Airlock rim glow
        set_sp(1, S.pk.station, { -0.3, 3.35, -6.3 }, { 0, -1, 0 }, { 5.6, 3.30, 1.15 }, 6.4, 0.88) -- Vex Fixer booth cone
        set_sp(2, S.pk.station, {  3.5, 3.35, -4.9 }, { 0, -1, 0 }, { 4.8, 2.80, 1.05 }, 6.8, 0.84) -- Jensy & bar corner cone
        set_sp(3, S.pk.station, { -7.8, 3.25,  0.4 }, { 0, -1, 0 }, { 5.0, 2.50, 0.90 }, 5.8, 0.86) -- Booth #1 (DRDOOM)
        set_sp(4, S.pk.station, { -7.8, 3.25,  4.2 }, { 0, -1, 0 }, { 5.0, 2.50, 0.90 }, 5.8, 0.86) -- Booth #2 (FOENX)
        set_sp(5, S.pk.station, { -7.8, 3.25,  8.0 }, { 0, -1, 0 }, { 4.4, 2.20, 0.80 }, 5.6, 0.86) -- Booth #3 foreground
        set_sp(6, S.pk.station, { -8.5, 3.20, -7.8 }, { -0.2, -1, 0 }, { 0.65, 2.10, 2.50 }, 5.5, 0.82) -- Arcade CRT cone
        set_sp(7, S.pk.station, {  5.2, 3.35, -2.0 }, { 0, -1, 0 }, { 4.4, 2.45, 0.95 }, 6.2, 0.85) -- Barstool #4 (C6P)
    elseif stage == "jumpship" then
        eng.render.set_retro({
            preset = "lowres_realism", pixel_height = ph, sharp_upscale = 1,
            ssao = 0.84, volumetric_fog = 0.36, fog_sun_scatter = 0.0,
            fog_density = 0.012, fog_color = { 0.012, 0.016, 0.026 }, fog_height = 14.0, bloom = rm and 0.28 or 0.56,
        })
        local z = S.js_zone or A.get_jumpship_zone(S.px or 0.0, S.pz or 13.0)
        local pk = S.pk.jumpship
        if z == "shuttle_bay" then
            set_pt(1, pk, {  0.0, 4.5, 43.2 }, { 0.45, 3.20, 4.00 }, 18.0) -- Cyan Bow Forcefield wash
            set_pt(2, pk, {  0.0, 3.2, 34.0 }, { 2.40, 1.40, 0.55 }, 14.0) -- Shuttle bay warm rim
            set_pt(3, pk, {  0.0, 3.8, 23.0 }, { 1.80, 1.20, 0.45 }, 12.0) -- Bridge doorway spill
            set_sp(1, pk, {  0.0, 8.6, 37.5 }, { 0, -1, 0 }, { 4.6, 3.0, 1.15 }, 13.0, 0.78)
            set_sp(2, pk, { -7.5, 7.2, 37.5 }, { 0, -1, 0 }, { 3.0, 1.7, 0.65 }, 12.0, 0.80)
            set_sp(3, pk, {  7.5, 7.2, 37.5 }, { 0, -1, 0 }, { 0.6, 2.2, 2.90 }, 12.0, 0.80)
        elseif z == "observation" then
            set_pt(1, pk, { -29.5, 4.5, 17.5 }, { 3.60, 2.40, 1.10 }, 18.0) -- Ringed Gas Giant vista key
            set_pt(2, pk, { -22.0, 3.8, 17.5 }, { 0.45, 1.65, 2.45 }, 13.0) -- Armored viewport starlight rim
            set_pt(3, pk, { -11.5, 3.2, 17.5 }, { 2.20, 1.40, 0.55 }, 10.0) -- Bridge doorway warm spill
            set_sp(1, pk, { -20.0, 5.8, 14.3 }, { 0, -1, 0 }, { 2.6, 1.6, 0.65 }, 9.5, 0.82)
            set_sp(2, pk, { -20.0, 5.8, 20.7 }, { 0, -1, 0 }, { 2.6, 1.6, 0.65 }, 9.5, 0.82)
        elseif z == "quarters" then
            set_pt(1, pk, { -27.5, 2.6,   7.5 }, { 0.85, 1.55, 3.20 }, 9.0) -- XRAY royal blue cabin
            set_pt(2, pk, { -27.5, 2.6,   2.5 }, { 3.20, 1.65, 0.45 }, 9.0) -- C6P amber ordnance cabin
            set_pt(3, pk, { -27.5, 2.6,  -2.5 }, { 0.45, 2.80, 2.40 }, 9.0) -- DRDOOM cyber-cyan cabin
            set_pt(4, pk, { -27.5, 2.6,  -7.5 }, { 3.20, 0.65, 0.45 }, 9.0) -- BLOODMAKER forge cabin
            set_pt(5, pk, { -27.5, 2.6, -12.5 }, { 0.45, 2.90, 1.65 }, 9.0) -- FOENX emerald medic cabin
            set_pt(6, pk, { -19.7, 3.2, -16.5 }, { 2.80, 1.40, 0.65 }, 11.0) -- Cantina doorway spill
            set_sp(1, pk, { -19.5, 4.3,   6.5 }, { 0, -1, 0 }, { 3.0, 1.9, 0.85 }, 9.0, 0.82)
            set_sp(2, pk, { -19.5, 4.3,  -2.5 }, { 0, -1, 0 }, { 3.0, 1.9, 0.85 }, 9.0, 0.82)
            set_sp(3, pk, { -19.5, 4.3, -11.5 }, { 0, -1, 0 }, { 3.0, 1.9, 0.85 }, 9.0, 0.82)
        elseif z == "cantina" then
            set_pt(1, pk, { -20.5, 3.6, -26.5 }, { 3.60, 1.15, 1.45 }, 11.0) -- MERC-MUNCH neon sign
            set_pt(2, pk, { -20.2, 2.2, -25.0 }, { 0.40, 2.40, 2.90 },  9.0) -- Espresso reactor bar cyan
            set_pt(3, pk, { -19.7, 3.2, -16.5 }, { 2.00, 1.30, 0.55 },  9.0) -- Hab doorway spill
            set_sp(1, pk, { -24.4, 4.2, -19.5 }, { 0, -1, 0 }, { 4.6, 2.5, 0.90 }, 8.5, 0.84)
            set_sp(2, pk, { -24.4, 4.2, -24.2 }, { 0, -1, 0 }, { 4.6, 2.5, 0.90 }, 8.5, 0.84)
            set_sp(3, pk, { -19.5, 4.4, -22.0 }, { 0, -1, 0 }, { 3.8, 2.2, 0.85 }, 9.5, 0.82)
        elseif z == "leisure_pool" then
            set_pt(1, pk, { 22.5, 1.8,  8.0 }, { 0.35, 3.80, 3.60 }, 16.0) -- Electric-turquoise Hydro-Pool caustics
            set_pt(2, pk, { 30.2, 2.4, 14.5 }, { 3.40, 0.95, 2.60 }, 10.5) -- Heavy Metal Jukebox neon
            set_pt(3, pk, { 30.2, 2.2, 18.6 }, { 0.40, 2.40, 3.20 },  9.5) -- Arcade CRT glow
            set_pt(4, pk, { 31.2, 4.2,  8.5 }, { 0.45, 3.00, 2.80 }, 11.0) -- HYDRO-POOL sign wash
            set_sp(1, pk, { 19.0, 5.6,  8.0 }, { 0, -1, 0 }, { 1.4, 3.0, 2.90 }, 11.0, 0.78)
            set_sp(2, pk, { 26.0, 5.6,  8.0 }, { 0, -1, 0 }, { 1.4, 3.0, 2.90 }, 11.0, 0.78)
            set_sp(3, pk, { 22.5, 5.6, 14.5 }, { 0, -1, 0 }, { 3.8, 2.2, 0.85 }, 10.5, 0.80)
        elseif z == "mech_bay" then
            set_pt(1, pk, {   0.0, 13.5, -26.5 }, { 3.40, 0.85, 0.35 }, 22.0) -- 16m Mech-Transit Blast Gate beacon
            set_pt(2, pk, {   9.8,  2.6,  -1.8 }, { 0.45, 2.40, 3.00 }, 10.0) -- BLOODMAKER Refit cyan holo
            set_pt(3, pk, {   0.0, 14.0, -44.0 }, { 4.20, 2.20, 0.85 }, 30.0) -- Colossal Dropship key visible through gate!
            set_sp(1, pk, { -10.5, 16.5,  -4.5 }, { 0, -1, 0 }, { 5.8, 3.6, 1.45 }, 22.0, 0.78) -- XRAY 14m Mech
            set_sp(2, pk, { -10.5, 16.5, -13.0 }, { 0, -1, 0 }, { 5.8, 3.4, 1.35 }, 22.0, 0.78) -- C6P 14m Mech
            set_sp(3, pk, { -10.5, 16.5, -21.5 }, { 0, -1, 0 }, { 4.2, 4.6, 2.80 }, 22.0, 0.78) -- DRDOOM 14m Mech
            set_sp(4, pk, {  10.5, 16.5,  -9.0 }, { 0, -1, 0 }, { 5.8, 2.8, 1.15 }, 22.0, 0.78) -- BLOODMAKER 14m Mech
            set_sp(5, pk, {  10.5, 16.5, -19.0 }, { 0, -1, 0 }, { 3.8, 4.8, 3.60 }, 22.0, 0.78) -- FOENX 14m Mech
            set_sp(6, pk, {   0.0, 16.5, -14.0 }, { 0, -1, 0 }, { 3.8, 2.6, 1.10 }, 22.0, 0.74) -- Mech-Transit Runway
        elseif z == "dropship_bay" then
            set_pt(1, pk, {   0.0, 26.0, -40.0 }, { 5.20, 3.20, 1.40 }, 38.0) -- 36m Union Dropship hero key
            set_pt(2, pk, {   0.0,  4.2, -33.8 }, S.jumpship_at_planet and { 0.45, 3.20, 2.20 } or { 3.20, 1.80, 0.45 }, 16.0)
            set_pt(3, pk, { -18.0, 14.0, -52.0 }, { 3.40, 0.65, 0.25 }, 24.0) -- Port crimson strobe
            set_pt(4, pk, {  18.0, 14.0, -52.0 }, { 3.40, 0.65, 0.25 }, 24.0) -- Starboard crimson strobe
            set_pt(5, pk, {   0.0,  8.0, -75.0 }, { 0.55, 2.80, 3.60 }, 22.0) -- Stern K-F Engine cyan spill
            set_sp(1, pk, {   0.0, 35.0, -52.0 }, { 0, -1, 0 }, { 6.2, 3.8, 1.60 }, 42.0, 0.72) -- Launch silo hatch spot
            set_sp(2, pk, {   0.0, 18.0, -34.0 }, { 0, -1, 0 }, { 4.8, 3.2, 1.40 }, 24.0, 0.78) -- 10m Mech Loading Ramp
            set_sp(3, pk, {   0.0, 16.0, -18.0 }, { 0, -1, 0 }, { 3.8, 2.4, 1.00 }, 24.0, 0.78) -- Mech Bay back-glow
        elseif z == "engine_room" then
            set_pt(1, pk, {  0.0,  9.0, -85.0 }, { 0.65, 4.20, 5.20 }, 24.0) -- Roaring K-F cyan plasma core
            set_pt(2, pk, {  0.0,  3.2, -79.5 }, { 0.45, 2.80, 3.60 }, 16.0) -- Lower core glow
            set_pt(3, pk, { -8.5,  3.4, -79.0 }, { 3.20, 1.75, 0.45 }, 12.0) -- Amber reactor console
            set_pt(4, pk, {  8.5,  8.5, -85.0 }, { 3.00, 1.55, 0.38 }, 16.0) -- Brass coolant manifolds
            set_sp(1, pk, {  0.0, 17.2, -85.0 }, { 0, -1, 0 }, { 1.2, 3.6, 4.80 }, 22.0, 0.75)
            set_sp(2, pk, { -7.5, 14.0, -85.0 }, { 0, -1, 0 }, { 3.6, 2.2, 0.85 }, 18.0, 0.80)
            set_sp(3, pk, {  7.5, 14.0, -85.0 }, { 0, -1, 0 }, { 3.6, 2.2, 0.85 }, 18.0, 0.80)
        else -- "bridge"
            set_pt(1, pk, {  0.0, 2.8, 13.0 }, { 3.60, 2.40, 0.68 }, 14.0) -- Golden Brass Orrery sun
            set_pt(2, pk, {  0.0, 5.2, 22.8 }, { 0.40, 2.10, 2.90 }, 12.0) -- Bow Shuttle Hangar cyan spill
            set_pt(3, pk, {  0.0, 4.8,  2.8 }, { 2.60, 1.35, 0.45 }, 11.0) -- Aft Mech Bay warm spill
            set_pt(4, pk, { 10.2, 3.4, 11.5 }, { 0.35, 2.30, 2.20 }, 10.0) -- Hydro-Pool turquoise spill
            set_sp(1, pk, { -7.2, 5.8, 13.0 }, { 0, -1, 0 }, { 0.55, 2.8, 3.40 }, 10.5, 0.82) -- Jump Nav console
            set_sp(2, pk, {  7.2, 5.8, 17.8 }, { 0, -1, 0 }, { 3.20, 1.8, 0.55 }, 10.5, 0.82) -- Carrier Ops console
            set_sp(3, pk, {  0.0, 7.2, 13.0 }, { 0, -1, 0 }, { 3.80, 2.5, 0.85 }, 11.0, 0.78) -- Orrery overhead key
        end
    elseif stage == "dropship_walk" or stage == "dropship_fly" then
        eng.render.set_retro({
            preset = "lowres_realism", pixel_height = ph, sharp_upscale = 1,
            ssao = 0.86, volumetric_fog = 0.40, fog_sun_scatter = 0.0,
            fog_density = 0.015, fog_color = { 0.014, 0.012, 0.018 }, fog_height = 16.0, bloom = rm and 0.28 or 0.58,
        })
        set_pt(1, S.pk.dropship, {   0.0, 16.5,   2.0 }, { 3.20, 0.55, 0.20 }, 24.0) -- Crimson overhead cathedral drop strobes
        set_pt(2, S.pk.dropship, {   0.0,  5.2, -14.8 }, { 0.45, 2.25, 2.85 }, 12.0) -- Upper Re-Entry Bridge cyan CRT glow
        set_pt(3, S.pk.dropship, {  10.8,  5.2,  14.2 }, { 4.20, 1.95, 0.42 }, 18.0) -- Aft Fusion Engine Room blazing orange core!
        set_pt(4, S.pk.dropship, {  -9.5,  3.2,  14.8 }, { 2.40, 0.75, 0.25 }, 12.0) -- Aft ramp & engineering console glow
        set_sp(1, S.pk.dropship, { -10.5, 17.5,  -5.0 }, { 0, -1, 0 }, { 5.8, 3.4, 1.35 }, 22.0, 0.80) -- XRAY 14m Mech bay
        set_sp(2, S.pk.dropship, { -10.5, 17.5,   2.0 }, { 0, -1, 0 }, { 5.8, 3.4, 1.35 }, 22.0, 0.80) -- C6P 14m Mech bay
        set_sp(3, S.pk.dropship, { -10.5, 17.5,   9.0 }, { 0, -1, 0 }, { 4.5, 4.4, 2.60 }, 22.0, 0.80) -- DRDOOM 14m Mech bay
        set_sp(4, S.pk.dropship, {  10.5, 17.5,  -2.0 }, { 0, -1, 0 }, { 5.8, 2.8, 1.15 }, 22.0, 0.80) -- BLOODMAKER 14m Mech bay
        set_sp(5, S.pk.dropship, {  10.5, 17.5,   6.0 }, { 0, -1, 0 }, { 4.0, 4.6, 3.40 }, 22.0, 0.80) -- FOENX 14m Mech bay
        set_sp(6, S.pk.dropship, {   0.0, 17.5,  -9.5 }, { 0, -1, 0 }, { 3.8, 2.6, 1.25 }, 22.0, 0.78) -- Upper Bridge ramp key
    elseif stage == "shuttle_walk" or stage == "shuttle_fly" then
        eng.render.set_retro({
            preset = "lowres_realism", pixel_height = ph, sharp_upscale = 1,
            ssao = 0.82, volumetric_fog = 0.28, fog_sun_scatter = 0.0,
            fog_density = 0.008, fog_color = { 0.010, 0.014, 0.024 }, fog_height = 4.0, bloom = rm and 0.26 or 0.54,
        })
        set_pt(1, S.pk.shuttle, { -0.85, 1.55, -3.75 }, { 0.32, 1.85, 2.35 }, 5.6) -- Port cyan nav radar console glow
        set_pt(2, S.pk.shuttle, {  0.90, 1.55, -3.75 }, { 2.05, 1.10, 0.28 }, 5.2) -- Starboard amber thruster gauge glow
        set_sp(1, S.pk.shuttle, {  0.00, 3.15,  2.85 }, { 0, -1, 0 }, { 2.30, 1.35, 0.48 }, 5.8, 0.78) -- Aft airlock hatch spotlight
    else
        local pl = S.solar and S.solar.planets[S.selected_planet]
        local b = (S.arena and S.arena.active) and S.data.biomes[S.arena.biome_id] or (pl and pl.biome)
        if b then
            eng.render.set_retro({
                preset = "lowres_realism", pixel_height = ph, sharp_upscale = 1,
                ssao = 0.78, volumetric_fog = 0.45, fog_sun_scatter = 0.65,
                fog_density = b.fog_density, fog_color = b.fog_color, fog_height = 5.0, bloom = rm and 0.22 or 0.46,
            })
        end
        local cp_lights = {
            [1] = { { 1.35, 0.78, 0.22 }, { 0.25, 0.85, 1.15 } }, -- XRAY: warm amber + CRT cyan
            [2] = { { 1.85, 0.24, 0.14 }, { 1.25, 0.58, 0.14 } }, -- C6P: blazing nuke crimson + industrial amber
            [3] = { { 0.22, 1.35, 1.55 }, { 0.18, 0.95, 0.55 } }, -- DRDOOM: cyber cyan + emerald trim
            [4] = { { 1.80, 0.42, 0.12 }, { 0.22, 1.15, 1.40 } }, -- BLOODMAKER: furnace orange + cryo cyan
            [5] = { { 0.22, 1.45, 0.85 }, { 0.88, 1.05, 1.10 } }, -- FOENX: sterile medical emerald + crisp white-mint
        }
        local cl = cp_lights[S.career and S.career.active_crew or 1] or cp_lights[1]
        set_pt(1, S.pk.cockpit, { -0.35, 1.52, -1.32 }, cl[1], 3.4)
        set_pt(2, S.pk.cockpit, {  1.10, 1.32, -1.28 }, cl[2], 2.6)
    end
end

local function sync_active_cockpit()
    if not S.cp_rigs then return end
    local act = (S.career and S.career.active_crew) or 1
    for i = 1, #S.cp_rigs do
        eng.scene.set_pos(S.cp_rigs[i], 0.0, (i == act) and 0.0 or -80.0, 0.0)
    end
    local pm = S.squad and S.squad[act]
    if pm and pm.parts and S.cp_win_ext then
        local rig = pm.parts.rig or CHASSIS_RIG.XRAY
        eng.scene.set_parent(S.cp_win_ext, pm.parts.torso)
        eng.scene.set_pos(S.cp_win_ext, 0.0, rig.cy or 2.50, rig.cz or -1.96)
        eng.scene.set_rot_deg(S.cp_win_ext, 0.0, 180.0, 0.0)
    end
    S.cp_last_sw = -1
end

function A.apply_settings_live()
    local cfg = S.settings or A.default_settings()
    eng.i18n.set_lang(cfg.lang)
    if S.stage then apply_stage_lighting(S.stage) end
end

local function hide_orbital_streaks()
    for i = 1, #(S.orb_streaks or {}) do
        eng.scene.set_pos(S.orb_streaks[i].ent, 0.0, -180.0, 0.0)
    end
end

local function burst_orbital_boom(x, y, z, big)
    local rm = S.settings and S.settings.reduced_motion
    if S.fx_fire then eng.particles.set_pos(S.fx_fire, x, y, z, S.pk.orbital); eng.particles.burst(S.fx_fire, rm and 8 or (big and 28 or 14)) end
    if S.fx_sparks then eng.particles.set_pos(S.fx_sparks, x, y, z, S.pk.orbital); eng.particles.burst(S.fx_sparks, rm and 6 or (big and 22 or 12)) end
    S.sh_boom_t = 0.30
    S.sh_boom_pos = { x, y, z }
end

function A.reset_orbital_gauntlet()
    S.shuttle_shield = 100
    S.sh_boost_t, S.sh_hit_t, S.sh_boom_t, S.sh_fire_cd, S.sh_roll = 0.0, 0.0, 0.0, 0.0, 0.0
    S.sh_boom_pos = { 0.0, -180.0, 0.0 }
    S.sh_gates_hit, S.sh_mines_killed = 0, 0
    S.sh_tractor_said = false
    for i = 1, #(S.orb_gates or {}) do
        local g = S.orb_gates[i]
        g.hit = false
        if g.glow and S.meshes and S.meshes.orb_gate_g and S.orb_mat_gate_cy then
            eng.scene.set_mesh(g.glow, S.meshes.orb_gate_g, S.orb_mat_gate_cy)
        end
    end
    for i = 1, #(S.orb_mines or {}) do
        local m = S.orb_mines[i]
        m.alive, m.x, m.y, m.z = true, m.ox, m.oy, m.oz
        eng.scene.set_pos(m.ent, m.ox, m.oy, m.oz)
    end
    for i = 1, #(S.orb_debris or {}) do
        local d = S.orb_debris[i]
        d.alive, d.x, d.y, d.z = true, d.ox, d.oy, d.oz
        eng.scene.set_pos(d.ent, d.ox, d.oy, d.oz)
    end
    if S.shuttle then
        local to_js = (S.shuttle_dock == "station")
        S.shuttle.pos_x = 0.0
        S.shuttle.pos_z = to_js and 212.0 or -20.0
        S.shuttle.yaw_deg = to_js and 0.0 or 180.0
        S.shuttle.speed = 0.0
        local by = S.shuttle.base_y or 1.5
        eng.scene.set_pos(S.shuttle.entity, 0.0, by, S.shuttle.pos_z)
        eng.scene.set_rot_deg(S.shuttle.entity, 0.0, S.shuttle.yaw_deg, 0.0)
        eng.portal.sync_kinematics(0.016)
    end
end

function A.fire_shuttle_cannon()
    if (S.sh_fire_cd or 0.0) > 0.0 or not S.shuttle then return false, nil end
    S.sh_fire_cd = 0.22
    local rad = (S.shuttle.yaw_deg + (S.yaw or 0.0) * 0.45) * (math.pi / 180.0)
    local fx, fz = -math.sin(rad), -math.cos(rad)
    local rx, rz = math.cos(rad), -math.sin(rad)
    local sx, sy, sz = S.shuttle.pos_x, (S.shuttle.base_y or 1.5) + 0.1, S.shuttle.pos_z
    local best_item, best_kind, best_d = nil, nil, 70.0
    local function scan(list, kind)
        for i = 1, #(list or {}) do
            local it = list[i]
            if it.alive then
                local dx, dz = it.x - sx, it.z - sz
                local along = dx * fx + dz * fz
                local perp = math.abs(dx * rx + dz * rz)
                if along >= 4.0 and along < best_d and perp <= 5.2 then
                    best_item, best_kind, best_d = it, kind, along
                end
            end
        end
    end
    scan(S.orb_mines, "mine")
    scan(S.orb_debris, "debris")
    local tx = best_item and best_item.x or (sx + fx * 58.0)
    local ty = best_item and best_item.y or (sy + 0.5)
    local tz = best_item and best_item.z or (sz + fz * 58.0)
    local bcol, bem = { 0.45, 0.96, 1.0, 1.0 }, { 0.95, 2.20, 2.80 }
    for _, side in ipairs({ -1.65, 1.65 }) do
        local ox = sx + fx * 4.6 + rx * side
        local oz = sz + fz * 4.6 + rz * side
        spawn_beam(S.pk.orbital, ox, sy - 0.15, oz, tx, ty, tz, bcol, bem, 0.22, 0.16)
    end
    emit_sfx("laser", S.sfx and S.sfx.laser, 0, 1.5, -3.5, S.pk.shuttle)
    if best_item then
        best_item.alive = false
        eng.scene.set_pos(best_item.ent, best_item.ox, -180.0, best_item.oz)
        burst_orbital_boom(tx, ty, tz, best_kind == "mine")
        emit_sfx("boom", S.sfx and S.sfx.boom, 0, 1.5, -4.0, S.pk.shuttle)
        if best_kind == "mine" then
            S.sh_mines_killed = (S.sh_mines_killed or 0) + 1
            S.career.cbills = S.career.cbills + 500
            say(eng.i18n.t("quips_orb_mine"), 2.8)
        else
            S.career.cbills = S.career.cbills + 150
        end
    end
    return true, best_kind
end

function A.step_orbital_gauntlet(dt, fwd, turn, boost, fire_held, use)
    local rm = S.settings and S.settings.reduced_motion
    S.sh_fire_cd = math.max(0.0, (S.sh_fire_cd or 0.0) - dt)
    S.sh_boost_t = math.max(0.0, (S.sh_boost_t or 0.0) - dt)
    S.sh_hit_t   = math.max(0.0, (S.sh_hit_t   or 0.0) - dt)
    S.sh_boom_t  = math.max(0.0, (S.sh_boom_t  or 0.0) - dt)
    if fire_held then A.fire_shuttle_cannon() end

    local to_js = (S.shuttle_dock == "station")
    local target_z = to_js and -20.0 or 212.0
    local in_tractor = (to_js and S.shuttle.pos_z <= -4.0) or ((not to_js) and S.shuttle.pos_z >= 196.0)
    if in_tractor then
        S.shuttle.pos_x = S.shuttle.pos_x * math.max(0.0, 1.0 - dt * 5.0)
        turn = turn * 0.25
        if not S.sh_tractor_said then
            S.sh_tractor_said = true
            say(eng.i18n.t("quips_orb_tractor"), 3.0)
        end
    end
    local eff_fwd = (S.sh_boost_t > 0.0) and 1.65 or (boost and 1.45 or fwd)
    S.shuttle.yaw_deg = (to_js and 0.0 or 180.0) + turn * -18.0
    S.shuttle:set_helm_input(eff_fwd, turn * 0.22)
    S.shuttle:step(dt)
    S.shuttle.pos_x = eng.math.clamp(S.shuttle.pos_x, -16.5, 16.5)

    local target_roll = (rm or in_tractor) and 0.0 or (-turn * 12.0)
    S.sh_roll = (S.sh_roll or 0.0) + (target_roll - (S.sh_roll or 0.0)) * math.min(1.0, dt * 8.0)
    local jolt = ((not rm) and S.sh_hit_t > 0.0) and (math.sin(S.t * 48.0) * 0.16 * (S.sh_hit_t / 0.35)) or 0.0
    local sh_by = S.shuttle.base_y or 1.5
    eng.scene.set_pos(S.shuttle.entity, S.shuttle.pos_x + jolt, sh_by, S.shuttle.pos_z)
    eng.scene.set_rot_deg(S.shuttle.entity, 0.0, S.shuttle.yaw_deg, S.sh_roll)
    eng.portal.sync_kinematics(dt)

    -- Slingshot Boost Gate crossing + next gate beacon lookup
    local next_gate, best_gd = nil, 999.0
    for i = 1, #(S.orb_gates or {}) do
        local g = S.orb_gates[i]
        if not g.hit then
            local dz = math.abs(S.shuttle.pos_z - g.z)
            local dx = math.abs(S.shuttle.pos_x - g.x)
            if dz <= 3.6 and dx <= 5.8 then
                g.hit = true
                if g.glow and S.meshes and S.meshes.orb_gate_g and S.orb_mat_gate_ok then
                    eng.scene.set_mesh(g.glow, S.meshes.orb_gate_g, S.orb_mat_gate_ok)
                end
                S.sh_gates_hit = (S.sh_gates_hit or 0) + 1
                S.sh_boost_t = 2.2
                S.shuttle_shield = math.min(100, (S.shuttle_shield or 100) + 15)
                S.career.cbills = S.career.cbills + 400
                emit_sfx("chime", S.sfx and S.sfx.chime, 0, 1.5, 0, S.pk.shuttle)
                say(eng.i18n.t("quips_orb_gate"), 2.8)
            else
                local ahead = to_js and (S.shuttle.pos_z - g.z) or (g.z - S.shuttle.pos_z)
                if ahead > 0.0 and ahead < best_gd then next_gate, best_gd = g, ahead end
            end
        end
    end

    -- Proximity Mine & Scrap Asteroid hull collision checks (zero soft-lock: deductible at 0% shield!)
    local function check_hits(list, rad, dmg, big)
        for i = 1, #(list or {}) do
            local it = list[i]
            if it.alive then
                local dx, dz = S.shuttle.pos_x - it.x, S.shuttle.pos_z - it.z
                if (dx * dx + dz * dz) <= (rad * rad) then
                    it.alive = false
                    eng.scene.set_pos(it.ent, it.ox, -180.0, it.oz)
                    burst_orbital_boom(it.x, it.y, it.z, big)
                    S.sh_hit_t = 0.35
                    S.shuttle_shield = (S.shuttle_shield or 100) - dmg
                    emit_sfx("boom", S.sfx and S.sfx.boom, 0, 1.5, -2.0, S.pk.shuttle)
                    if S.shuttle_shield <= 0 then
                        S.shuttle_shield = 50
                        S.collateral_cbills = (S.collateral_cbills or 0) + 500
                        S.career.cbills = math.max(0, S.career.cbills - 500)
                        say(eng.i18n.t("quips_orb_deduct"), 3.2)
                    else
                        say(eng.i18n.t("quips_orb_hit"), 2.6)
                    end
                end
            end
        end
    end
    check_hits(S.orb_mines, 3.4, 25, true)
    check_hits(S.orb_debris, 2.6, 15, false)

    -- High-speed plasma star-streaks rushing past the windshield (suppressed under reduced_motion)
    if rm then
        hide_orbital_streaks()
    else
        local dir_z = to_js and -1.0 or 1.0
        local spd_mul = (S.sh_boost_t > 0.0) and 2.1 or (boost and 1.55 or 1.0)
        for i = 1, #(S.orb_streaks or {}) do
            local sk = S.orb_streaks[i]
            sk.phase = (sk.phase + dt * 1.45 * spd_mul) % 1.0
            local z_off = (42.0 - sk.phase * 56.0) * dir_z
            eng.scene.set_pos(sk.ent, S.shuttle.pos_x + sk.ox, sh_by + sk.oy, S.shuttle.pos_z + z_off)
            eng.scene.set_scale(sk.ent, 1.0, 1.0, 0.75 + spd_mul * 0.55)
        end
    end

    -- 4-Light Orbital Choreography reusing unused S.stage_pts[3..6] (stays strictly 15/16 persist lights!)
    if S.stage_pts and #S.stage_pts >= 6 then
        local br = (S.settings and S.settings.brightness) or 1.0
        if (not rm) and S.sh_hit_t > 0.0 then
            eng.render.set_light(S.stage_pts[3], { pocket = S.pk.shuttle, pos = { 0.0, 2.2, -2.5 }, color = { 3.2 * br, 0.35 * br, 0.18 * br }, range = 7.5 })
        elseif (not rm) and S.sh_boost_t > 0.0 then
            eng.render.set_light(S.stage_pts[3], { pocket = S.pk.shuttle, pos = { 0.0, 2.1, -2.8 }, color = { 0.35 * br, 2.2 * br, 2.9 * br }, range = 7.5 })
        else
            eng.render.set_light(S.stage_pts[3], { pocket = S.pk.station, pos = { 0, -100, 0 }, color = { 0, 0, 0 }, range = 0.1 })
        end
        if next_gate then
            eng.render.set_light(S.stage_pts[4], { pocket = S.pk.orbital, pos = { next_gate.x, next_gate.y + 0.5, next_gate.z }, color = { 0.55 * br, 2.8 * br, 3.6 * br }, range = 28.0 })
        else
            eng.render.set_light(S.stage_pts[4], { pocket = S.pk.station, pos = { 0, -100, 0 }, color = { 0, 0, 0 }, range = 0.1 })
        end
        if S.sh_boom_t > 0.0 and S.sh_boom_pos then
            local k = S.sh_boom_t / 0.30
            eng.render.set_light(S.stage_pts[5], { pocket = S.pk.orbital, pos = S.sh_boom_pos, color = { 4.2 * k * br, 1.8 * k * br, 0.35 * k * br }, range = 24.0 })
        else
            eng.render.set_light(S.stage_pts[5], { pocket = S.pk.station, pos = { 0, -100, 0 }, color = { 0, 0, 0 }, range = 0.1 })
        end
        local bpos = to_js and { 0.0, 3.0, -16.0 } or { 0.0, 2.5, 214.0 }
        local bcol = to_js and { 0.45 * br, 2.6 * br, 3.4 * br } or { 2.8 * br, 1.6 * br, 0.45 * br }
        eng.render.set_light(S.stage_pts[6], { pocket = S.pk.orbital, pos = bpos, color = bcol, range = 34.0 })
    end

    if S.sh_yoke then eng.scene.set_rot_deg(S.sh_yoke, -eff_fwd * 8.0, 0.0, turn * -28.0) end
    if S.sh_lever then eng.scene.set_rot_deg(S.sh_lever, -eff_fwd * 20.0, 0.0, 0.0) end

    local dist_m = math.floor(math.abs(S.shuttle.pos_z - target_z))
    local tag = in_tractor and " TRC" or ((S.sh_boost_t > 0.0) and " OVR" or "")
    S.act_sub = string.format("SHLD %d%% G%d/%d M%d/%d%s", S.shuttle_shield or 100, S.sh_gates_hit or 0, #(S.orb_gates or {}), S.sh_mines_killed or 0, #(S.orb_mines or {}), tag)
    S.prompt = "[Click] Cannon [W/Space] Boost [A/D] Bank [E] Auto-Dock (" .. tostring(dist_m) .. "m)"
    S.act_pri = "AUTO-DOCK"

    local arrived = (to_js and S.shuttle.pos_z <= -18.5) or ((not to_js) and S.shuttle.pos_z >= 210.0) or (S.stage_t >= S.transit_dur)
    if arrived or (use and S.stage_t > 0.6) then
        local clean_bonus = arrived and (S.shuttle_shield or 0) >= 75
        S.shuttle_dock = to_js and "jumpship" or "station"
        S.shuttle.pos_x = 0.0
        S.shuttle.pos_z = to_js and -20.0 or 212.0
        S.shuttle.yaw_deg = to_js and 0.0 or 180.0
        S.sh_roll = 0.0
        S.shuttle:set_helm_input(0.0, 0.0)
        S.shuttle:step(0.016)
        hide_orbital_streaks()
        emit_sfx("chime", S.sfx and S.sfx.chime, 0, 1.5, 0, S.pk.shuttle)
        A.enter_stage("shuttle_walk")
        if clean_bonus then
            S.career.cbills = S.career.cbills + 1000
            say(eng.i18n.t("quips_orb_clean"), 3.8)
        else
            say("Shuttle docked at " .. ((S.shuttle_dock == "jumpship") and "CoreUnit Jumpship!" or "Space Station!"), 3.5)
        end
    end
end

local function burst_drop_boom(x, y, z)
    local rm = S.settings and S.settings.reduced_motion
    if S.fx_fire then eng.particles.set_pos(S.fx_fire, x, y, z, S.pk.planet); eng.particles.burst(S.fx_fire, rm and 8 or 24) end
    if S.fx_sparks then eng.particles.set_pos(S.fx_sparks, x, y, z, S.pk.planet); eng.particles.burst(S.fx_sparks, rm and 6 or 18) end
    if (not rm) and S.texs and S.texs.sp_expl then
        S.flashes[#S.flashes + 1] = { x = x, y = y, z = z, pocket = S.pk.planet, t = 0.42, max_t = 0.42, size = 6.2, tex = S.texs.sp_expl }
    end
    S.ds_boom_t = 0.30
    S.ds_boom_pos = { x, y, z }
end

function A.reset_dropship_flight()
    local descending = not S.dropship_landed
    S.ds_x = 0.0
    S.ds_y = descending and 54.0 or 0.0
    S.ds_z = descending and 118.0 or 56.0
    S.ds_roll, S.ds_fire_cd, S.ds_hit_t, S.ds_boom_t = 0.0, 0.0, 0.0, 0.0
    S.ds_shield = 100
    S.ds_flak_killed = 0
    local live_aa = 0
    for i = 1, #(S.aa_turrets or {}) do
        if S.aa_turrets[i].alive then live_aa = live_aa + 1 end
    end
    local xs = { -8.5, 8.0, -2.5, 9.5, -6.5, 2.0 }
    local bys = { 44.0, 37.0, 30.0, 23.0, 16.0, 10.0 }
    for i = 1, #(S.drop_flak or {}) do
        local fk = S.drop_flak[i]
        local lane_ok = true
        if (not descending) and S.aa_turrets and S.aa_turrets[fk.lane] then
            lane_ok = S.aa_turrets[fk.lane].alive
        end
        fk.x = xs[i] or 0.0
        fk.y = (bys[i] or 20.0) + 15.0
        fk.z = 56.0 + ((bys[i] or 20.0) / 54.0) * 62.0 - 20.0
        fk.alive = lane_ok
        eng.scene.set_pos(fk.ent, fk.x, lane_ok and fk.y or -180.0, fk.z)
    end
    if S.dropship and S.dropship.entity then
        eng.scene.set_pos(S.dropship.entity, S.ds_x, S.ds_y, S.ds_z)
        eng.scene.set_rot_deg(S.dropship.entity, descending and -13.0 or 12.0, 0.0, 0.0)
        eng.portal.sync_kinematics(0.016)
    end
    if (not descending) and live_aa == 0 and #(S.aa_turrets or {}) > 0 then
        say(eng.i18n.t("quips_drop_clear"), 3.8)
    end
end

function A.fire_dropship_cannon()
    if (S.ds_fire_cd or 0.0) > 0.0 then return false, nil end
    S.ds_fire_cd = 0.22
    emit_sfx("laser", S.sfx and S.sfx.laser, 0, 5.2, -14.8, S.pk.dropship)
    local rad = (S.yaw or 0.0) * (math.pi / 180.0)
    local fx, fz = -math.sin(rad), -math.cos(rad)
    local rx, rz = math.cos(rad), -math.sin(rad)
    local px, py, pz = S.ds_x or 0.0, (S.ds_y or 24.0) + 15.2, (S.ds_z or 80.0) - 14.8
    local hit_fk, best_d = nil, 76.0
    for i = 1, #(S.drop_flak or {}) do
        local fk = S.drop_flak[i]
        if fk.alive then
            local vx, vy, vz = fk.x - px, fk.y - py, fk.z - pz
            local fwd_d = vx * fx + vz * fz
            local lat_d = math.abs(vx * rx + vz * rz)
            if fwd_d > 2.0 and fwd_d < best_d and lat_d <= 6.8 and math.abs(vy) <= 18.0 then
                hit_fk, best_d = fk, fwd_d
            end
        end
    end
    local tx, ty, tz = px + fx * 54.0, py - 12.0, pz + fz * 54.0
    if hit_fk then tx, ty, tz = hit_fk.x, hit_fk.y, hit_fk.z end
    local bcol, bem = { 1.0, 0.72, 0.24, 1.0 }, { 2.4, 1.35, 0.30 }
    spawn_beam(S.pk.planet, px - rx * 3.0, py - 0.8, pz - rz * 3.0, tx, ty, tz, bcol, bem, 0.24, 0.16)
    spawn_beam(S.pk.planet, px + rx * 3.0, py - 0.8, pz + rz * 3.0, tx, ty, tz, bcol, bem, 0.24, 0.16)
    if hit_fk then
        hit_fk.alive = false
        eng.scene.set_pos(hit_fk.ent, hit_fk.x, -180.0, hit_fk.z)
        burst_drop_boom(hit_fk.x, hit_fk.y, hit_fk.z)
        emit_sfx("boom", S.sfx and S.sfx.boom, 0, 5.0, -15.0, S.pk.dropship)
        S.ds_flak_killed = (S.ds_flak_killed or 0) + 1
        S.career.cbills = S.career.cbills + 350
        say(eng.i18n.t("quips_drop_flak"), 2.8)
        return true, "flak"
    end
    return true, nil
end

function A.step_dropship_flight(dt, turn, burn, fire_held, use)
    local rm = S.settings and S.settings.reduced_motion
    local descending = not S.dropship_landed
    S.ds_fire_cd = math.max(0.0, (S.ds_fire_cd or 0.0) - dt)
    S.ds_hit_t   = math.max(0.0, (S.ds_hit_t   or 0.0) - dt)
    S.ds_boom_t  = math.max(0.0, (S.ds_boom_t  or 0.0) - dt)
    if fire_held then A.fire_dropship_cannon() end

    local vy
    if descending then
        vy = ((S.ds_y or 54.0) < 15.0 and burn) and -2.6 or (burn and -8.6 or -4.5)
        S.ds_y = math.max(0.0, (S.ds_y or 54.0) + vy * dt)
    else
        vy = burn and 9.4 or 5.4
        S.ds_y = math.min(54.0, (S.ds_y or 0.0) + vy * dt)
    end
    S.ds_z = 56.0 + (S.ds_y / 54.0) * 62.0
    S.ds_x = eng.math.clamp((S.ds_x or 0.0) + (turn or 0.0) * 18.0 * dt, -18.0, 18.0)
    if descending and S.ds_y < 9.0 then
        S.ds_x = S.ds_x * math.max(0.0, 1.0 - dt * 4.5)
    end

    local tgt_roll = rm and 0.0 or (-(turn or 0.0) * 10.0)
    S.ds_roll = (S.ds_roll or 0.0) + (tgt_roll - (S.ds_roll or 0.0)) * math.min(1.0, dt * 7.5)
    local dpitch = descending and (-13.0 * math.min(1.0, S.ds_y / 14.0)) or 12.0
    local jolt = ((not rm) and S.ds_hit_t > 0.0) and (math.sin(S.t * 46.0) * 0.24 * (S.ds_hit_t / 0.35)) or 0.0
    eng.scene.set_pos(S.dropship.entity, S.ds_x + jolt, S.ds_y, S.ds_z)
    eng.scene.set_rot_deg(S.dropship.entity, dpitch, (turn or 0.0) * -8.0, S.ds_roll)
    eng.portal.sync_kinematics(dt)

    if S.ds_lever then eng.scene.set_rot_deg(S.ds_lever, (descending and 1 or -1) * (burn and 30.0 or 16.0), 0.0, 0.0) end
    if S.drop_plasma then
        local show_pl = descending and S.ds_y > 6.0 and (not rm)
        eng.scene.set_pos(S.drop_plasma, 0.0, show_pl and 0.0 or -180.0, 0.0)
    end
    if descending and S.ds_y > 4.0 and S.fx_entry then
        for _, fxo in ipairs({ -3.8, 3.8 }) do
            eng.particles.set_pos(S.fx_entry, S.ds_x + fxo, S.ds_y + 15.8, S.ds_z - 16.0, S.pk.planet)
            eng.particles.burst(S.fx_entry, rm and 1 or 3)
        end
    end

    -- Spin flak airbursts & resolve Dropship prow heat-shield impacts (zero soft-lock!)
    local prow_y, prow_z = S.ds_y + 15.0, S.ds_z - 20.0
    for i = 1, #(S.drop_flak or {}) do
        local fk = S.drop_flak[i]
        if fk.alive then
            eng.scene.set_rot_deg(fk.ent, S.t * 36.0 + i * 25.0, S.t * 48.0, 0.0)
            local dx, dy, dz = S.ds_x - fk.x, prow_y - fk.y, prow_z - fk.z
            if (dx * dx + dy * dy + dz * dz) <= 27.0 then
                fk.alive = false
                eng.scene.set_pos(fk.ent, fk.x, -180.0, fk.z)
                burst_drop_boom(fk.x, fk.y, fk.z)
                S.ds_hit_t = 0.35
                S.ds_shield = (S.ds_shield or 100) - 25
                emit_sfx("boom", S.sfx and S.sfx.boom, 0, 5.0, -14.0, S.pk.dropship)
                if S.ds_shield <= 0 then
                    S.ds_shield = 50
                    S.collateral_cbills = (S.collateral_cbills or 0) + 500
                    S.career.cbills = math.max(0, S.career.cbills - 500)
                    say(eng.i18n.t("quips_drop_deduct"), 3.2)
                else
                    say(eng.i18n.t("quips_drop_hit"), 2.6)
                end
            end
        end
    end

    -- Dynamic Dropship cabin & exterior re-entry/flak lighting reusing S.stage_pts[1, 5, 6] (stays strictly 15/16 lights!)
    if S.stage_pts and #S.stage_pts >= 6 then
        local br = (S.settings and S.settings.brightness) or 1.0
        if not rm then
            local p = (S.ds_hit_t > 0.0) and 1.45 or (0.65 + 0.55 * math.sin((S.t or 0.0) * 7.5))
            eng.render.set_light(S.stage_pts[1], { color = { 2.8 * p * br, 0.45 * p * br, 0.14 * p * br } })
        end
        if descending and S.ds_y > 6.0 and (not rm) then
            eng.render.set_light(S.stage_pts[5], { pocket = S.pk.planet, pos = { S.ds_x, S.ds_y + 16.5, S.ds_z - 17.5 }, color = { 4.4 * br, 1.85 * br, 0.42 * br }, range = 26.0 })
        else
            eng.render.set_light(S.stage_pts[5], { pocket = S.pk.station, pos = { 0, -100, 0 }, color = { 0, 0, 0 }, range = 0.1 })
        end
        if S.ds_boom_t > 0.0 and S.ds_boom_pos then
            local k = S.ds_boom_t / 0.30
            eng.render.set_light(S.stage_pts[6], { pocket = S.pk.planet, pos = S.ds_boom_pos, color = { 4.2 * k * br, 1.5 * k * br, 0.32 * k * br }, range = 28.0 })
        else
            eng.render.set_light(S.stage_pts[6], { pocket = S.pk.planet, pos = { 0.0, 3.0, 56.0 }, color = { 0.35 * br, 2.6 * br, 1.4 * br }, range = 28.0 })
        end
    end

    local alt_m = math.floor(S.ds_y * 25.0)
    S.act_sub = string.format("ALT %dm SHLD %d%% FLK %d/6%s", alt_m, S.ds_shield or 100, S.ds_flak_killed or 0, burn and " BRN" or "")
    S.prompt = "[Click] Flak PD [A/D] Jink [Space] " .. (descending and (S.ds_y < 15.0 and "Retro-Cushion" or "Fast Dive") or "Afterburner") .. " [E] " .. (descending and "Touchdown" or "Dock") .. " (" .. tostring(alt_m) .. "m)"
    S.act_pri = descending and "TOUCHDOWN" or "DOCK JUMPSHIP"

    local arrived = (descending and S.ds_y <= 0.1) or ((not descending) and S.ds_y >= 53.8) or (S.stage_t >= (S.transit_dur or 20.0))
    if arrived or (use and S.stage_t > 0.6) then
        local clean_lz = descending and arrived and (S.ds_shield or 0) >= 75
        S.dropship_landed = descending
        S.ds_x, S.ds_y, S.ds_z, S.ds_roll = 0.0, descending and 0.0 or 32.0, 56.0, 0.0
        eng.scene.set_pos(S.dropship.entity, 0.0, S.ds_y, 56.0)
        eng.scene.set_rot_deg(S.dropship.entity, 0.0, 0.0, 0.0)
        eng.portal.sync_kinematics(0.016)
        A.sync_drop_visuals(false)
        if S.lz_pad_glow and S.meshes.pl_lz_pad_g and S.js_mats then
            eng.scene.set_mesh(S.lz_pad_glow, S.meshes.pl_lz_pad_g, descending and S.js_mats.em or S.js_mats.amb)
        end
        if descending and S.fx_smoke then
            eng.particles.set_pos(S.fx_smoke, 0.0, 1.2, 56.0, S.pk.planet); eng.particles.burst(S.fx_smoke, rm and 8 or 28)
        end
        emit_sfx("boom", S.sfx and S.sfx.boom, 0, 2.0, 56.0, S.pk.planet)
        if not descending and S.contract_phase == "EXTRACT" then S.contract_phase = "READY_PAYOUT" end
        A.enter_stage("dropship_walk")
        if clean_lz then
            S.career.cbills = S.career.cbills + 1000
            say(eng.i18n.t("quips_drop_clean"), 4.2)
        else
            say(descending and "Touchdown! Ramp lowered — climb into your Mech gantry!" or "Docked in Jumpship! Walk aft to Jumpship Bridge!", 4.5)
        end
    end
end

function A.enter_stage(stage)
    local prev_stage = S.stage
    S.stage = stage
    S.stage_t = 0.0
    if stage == "station" then
        S.pocket = S.pk.station
        S.px, S.py, S.pz, S.yaw, S.pitch = 0.0, 1.65, 5.5, 0.0, 0.0
        A.sync_orbital_visuals(false)
        A.sync_jumpship_visuals(nil)
        A.sync_dropship_visuals(false)
        A.sync_drop_visuals(false)
        sync_station_crew()
    elseif stage == "shuttle_walk" then
        S.pocket = S.pk.shuttle
        S.px, S.py, S.pz, S.yaw, S.pitch = 0.0, 1.65, 3.2, 0.0, 0.0
        A.sync_orbital_visuals(true)
        hide_orbital_streaks()
    elseif stage == "shuttle_fly" then
        S.pocket = S.pk.shuttle
        S.px, S.py, S.pz, S.yaw, S.pitch = 0.0, 1.72, -3.2, 0.0, 0.0
        S.transit_dur = (S.career.active_crew == 3) and 22.0 or 26.0
        A.sync_orbital_visuals(true)
        A.reset_orbital_gauntlet()
        say(eng.i18n.t("quips_shuttle"), 4.0)
    elseif stage == "jumpship" then
        S.pocket = S.pk.jumpship
        A.sync_orbital_visuals(false)
        A.sync_dropship_visuals(false)
        clear_planet_visuals()
        if prev_stage == "dropship_walk" or prev_stage == "dropship_fly" then
            S.px, S.py, S.pz, S.yaw, S.pitch = 0.0, 1.65, -31.5, 180.0, 0.0
        else
            S.px, S.py, S.pz, S.yaw, S.pitch = 0.0, 1.65, 31.0, 0.0, 0.0
        end
        S.js_zone = A.get_jumpship_zone(S.px, S.pz)
        S.js_pool_quipped = false
        A.sync_jumpship_visuals(A.get_jumpship_cluster(S.js_zone))
    elseif stage == "dropship_walk" then
        S.pocket = S.pk.dropship
        A.sync_orbital_visuals(false)
        A.sync_jumpship_visuals(nil)
        A.sync_drop_visuals(false)
        if S.planet_needs_build or #(S.planet_ents or {}) == 0 then
            A.build_planet_surface(S.solar.planets[S.selected_planet])
        end
        sync_planet_squad_visuals(false)
        A.sync_dropship_visuals(true)
        S.px, S.py, S.pz, S.yaw, S.pitch = 0.0, 1.65, 12.0, 0.0, 0.0
    elseif stage == "dropship_fly" then
        S.pocket = S.pk.dropship
        A.sync_orbital_visuals(false)
        A.sync_jumpship_visuals(nil)
        if S.planet_needs_build or #(S.planet_ents or {}) == 0 then
            A.build_planet_surface(S.solar.planets[S.selected_planet])
        end
        sync_planet_squad_visuals(false)
        A.sync_dropship_visuals(true)
        A.sync_drop_visuals(true)
        S.px, S.py, S.pz, S.yaw, S.pitch = 0.0, 5.35, -14.2, 0.0, -6.0
        S.transit_dur = (S.career.active_crew == 3) and 15.0 or 20.0
        A.reset_dropship_flight()
        say(eng.i18n.t("quips_drop"), 4.2)
    elseif stage == "mech_cockpit" then
        S.pocket = S.pk.cockpit
        A.sync_orbital_visuals(false)
        A.sync_jumpship_visuals(nil)
        A.sync_dropship_visuals(false)
        A.sync_drop_visuals(false)
        if (not (S.arena and S.arena.active)) and (S.planet_needs_build or #(S.planet_ents or {}) == 0) then
            A.build_planet_surface(S.solar.planets[S.selected_planet])
        end
        sync_planet_squad_visuals(true)
        S.px, S.py, S.pz, S.yaw, S.pitch = 0.0, 1.75, -0.2, 0.0, 0.0
        S.ext_cam = false
        sync_active_cockpit()
    elseif stage == "planet_eva" then
        S.pocket = S.pk.planet
        A.sync_orbital_visuals(false)
        A.sync_jumpship_visuals(nil)
        A.sync_dropship_visuals(false)
        A.sync_drop_visuals(false)
        sync_planet_squad_visuals(true)
        local pm = S.squad[S.career.active_crew]
        S.px, S.py, S.pz = pm.x, 1.65, pm.z - 4.2
        S.yaw, S.pitch = pm.leg_yaw, 0.0
    end
    apply_stage_lighting(stage)
    local pl = S.solar and S.solar.planets and S.solar.planets[S.selected_planet or 1]
    local bid = (S.arena and S.arena.active) and S.arena.biome_id or (pl and pl.biome_id or "")
    emit_sfx("stage_" .. tostring(stage), nil, 0, 1.5, 0, S.pocket, bid)
end

function A.trigger_contract_failure(reason)
    S.contract_phase = "FAILED"
    S.fail_reason = reason or "mech"
    S.ui_mode = "failed"
    eng.input.set_mouse_lock(false)
    emit_sfx("fail", S.sfx and S.sfx.alarm, 0, 1.5, 0, S.pocket)
    local qmap = { vip = "quips_fail_vip", convoy = "quips_fail_convoy", defense = "quips_fail_defense" }
    say(eng.i18n.t(qmap[reason] or "quips_fail_mech"), 5.5)
end

function A.retry_contract()
    local pl = S.solar.planets[S.selected_planet]
    S.dropship_landed = true
    A.build_planet_surface(pl)
    for k = 1, #S.squad do S.squad[k].startup_stage = 3 end
    S.ui_mode = "playing"
    S.fail_reason = nil
    A.enter_stage("mech_cockpit")
    eng.input.set_mouse_lock(true)
end

function A.abort_contract()
    S.career.cbills = math.max(0, S.career.cbills - 4000)
    S.contract_phase = "NONE"
    S.active_contract = nil
    S.jumpship_at_planet = false
    S.dropship_landed = false
    S.ui_mode = "playing"
    S.fail_reason = nil
    A.save_career(S.career)
    A.enter_stage("station")
end

local function check_contract_completion()
    if S.contract_phase ~= "ACTIVE" then return end
    local pl = S.solar.planets[S.selected_planet]
    local c = pl.contract
    local pm = S.squad[S.career.active_crew]
    if pm and not pm.alive then
        A.trigger_contract_failure("mech")
        return
    end
    if c.kind == "rescue" and S.vip and not S.vip.rescued and (S.vip.hp or 60.0) <= 0.0 then
        A.trigger_contract_failure("vip")
        return
    end
    if c.kind == "defense" and S.thumper and S.thumper.hp <= 0.0 then
        A.trigger_contract_failure("defense")
        return
    end
    if c.kind == "convoy" then
        for i = 1, #(S.convoy or {}) do
            local cr = S.convoy[i]
            if cr.alive and cr.z <= (cr.escape_z or -560.0) then
                A.trigger_contract_failure("convoy")
                return
            end
        end
    end
    local done = false
    if c.kind == "fight" then
        done = (find_nearest_alive(S.enemies, 0, 0) == nil)
    elseif c.kind == "assassinate" then
        local boss_alive, has_boss = false, false
        for i = 1, #(S.enemies or {}) do
            local em = S.enemies[i]
            if em.is_boss then
                has_boss = true
                if em.alive then boss_alive = true end
            end
        end
        done = has_boss and (not boss_alive) or (find_nearest_alive(S.enemies, 0, 0) == nil)
    elseif c.kind == "patrol" then
        done = true
        for i = 1, #S.beacons do
            local b = S.beacons[i]
            if not b.scanned and eng.math.dist3(pm.x, 0, pm.z, b.x, 0, b.z) < 10.0 then
                b.scanned = true
                eng.scene.set_mesh(b.ent, S.meshes.pl_beacon_g or S.meshes.cyl,
                    { color = { 0.25, 1.0, 0.50, 1.0 }, emissive = { 0.35, 2.2, 0.85 }, roughness = 0.10 })
                emit_sfx("chime", S.sfx and S.sfx.chime, b.x, 2.0, b.z, S.pk.planet)
            end
            if not b.scanned then done = false end
        end
        if done then A.trigger_hotdrop(pm.x + 28.0, pm.z + 36.0) end
    elseif c.kind == "rescue" and S.vip then
        local rx = (S.stage == "planet_eva") and S.px or pm.x
        local rz = (S.stage == "planet_eva") and S.pz or pm.z
        if not S.vip.rescued and eng.math.dist3(rx, 0, rz, S.vip.x, 0, S.vip.z) < 9.0 then
            S.vip.rescued = true
            eng.scene.set_scale(S.vip.ent, 0.01, 0.01, 0.01)
            emit_sfx("chime", S.sfx and S.sfx.chime, rx, 2.0, rz, S.pk.planet)
            A.trigger_hotdrop(rx - 28.0, rz + 36.0)
            say("VIP aboard! Return to the Dropship ramp!", 4.0)
        end
        done = S.vip.rescued
    elseif c.kind == "convoy" then
        done = #(S.convoy or {}) > 0
        for i = 1, #(S.convoy or {}) do
            if S.convoy[i].alive then done = false; break end
        end
    elseif c.kind == "defense" and S.thumper then
        done = (S.thumper.timer <= 0.0) or (S.thumper.wave >= 2 and find_nearest_alive(S.enemies, 0, 0) == nil)
    end
    if done then
        S.contract_phase = "EXTRACT"
        pl.contract.done = true
        say(eng.i18n.t("quips_extract"), 5.0)
    end
end

-- ---------------------------------------------------------------------------
-- 10. Co-op Lobby, Mod Checksum, Reconnect Takeover & Quick-Comms
-- ---------------------------------------------------------------------------
function A.calc_mod_checksum(data)
    local d = data or A.default_data()
    local w = d.weapons
    local h = A.PROTO_VERSION * 131 + math.floor((w.primary.damage or 0) * 10) * 31
        + math.floor((w.primary.heat or 0) * 10) * 17
        + math.floor((w.mini_nuke.damage or 0) * 10) * 13
        + math.floor((w.mini_nuke.blast_radius or 0) * 10) * 7
        + #d.crew * 97
    return h % 1000000
end

function A.lobby_create(seed, checksum)
    return {
        seed = seed or 4242,
        proto = A.PROTO_VERSION,
        checksum = checksum or A.calc_mod_checksum(S.data),
        slots = {},      -- cid -> { cid, crew, ready, token, rate_t, rate_n, muted, connected }
        tokens = {},     -- token -> { crew, last_seen }
        chat = {},
        started = false,
    }
end

local function lobby_crew_taken(lobby, crew_idx, ignore_cid)
    for cid, p in pairs(lobby.slots) do
        if cid ~= ignore_cid and p.connected and p.crew == crew_idx then return true end
    end
    return false
end

function A.lobby_handle_packet(lobby, cid, pkt, now_t)
    now_t = now_t or 0.0
    if pkt.t == "hello" then
        if (pkt.proto or 0) ~= lobby.proto or (pkt.checksum or -1) ~= lobby.checksum then
            return { t = "reject", reason = "mod_mismatch" }
        end
        local rec = pkt.token and lobby.tokens[pkt.token]
        local crew = nil
        if rec and (now_t - rec.last_seen) <= 120.0 and not lobby_crew_taken(lobby, rec.crew, cid) then
            crew = rec.crew
        else
            for i = 1, 5 do
                if not lobby_crew_taken(lobby, i, cid) then crew = i; break end
            end
        end
        crew = crew or (((cid - 1) % 5) + 1)
        local tok = (pkt.token and pkt.token ~= "") and pkt.token or ("T" .. tostring(cid) .. "_" .. tostring(crew))
        lobby.slots[cid] = { cid = cid, crew = crew, ready = false, token = tok, rate_t = now_t, rate_n = 0, muted = false, connected = true }
        lobby.tokens[tok] = { crew = crew, last_seen = now_t }
        return { t = "lobby_ok", id = cid, crew = crew, token = tok, seed = lobby.seed, rejoined = (rec ~= nil) }
    end
    local slot = lobby.slots[cid]
    if not slot then return { t = "reject", reason = "unregistered" } end
    if now_t - slot.rate_t >= 1.0 then slot.rate_t = now_t; slot.rate_n = 0 end
    slot.rate_n = slot.rate_n + 1
    if slot.rate_n > 30 then return { t = "rate_limited" } end
    if pkt.t == "pick_crew" then
        local want = math.max(1, math.min(5, math.floor(pkt.crew or 1)))
        if lobby_crew_taken(lobby, want, cid) then return { t = "crew_taken", crew = want } end
        slot.crew = want
        lobby.tokens[slot.token] = { crew = want, last_seen = now_t }
        return { t = "crew_set", id = cid, crew = want }
    elseif pkt.t == "ready" then
        slot.ready = (pkt.val == true or pkt.val == 1)
        return { t = "ready_set", id = cid, ready = slot.ready }
    elseif pkt.t == "chat" or pkt.t == "quick_comm" then
        if slot.muted then return { t = "muted" } end
        local txt = (pkt.t == "quick_comm") and (QUICK_COMMS[pkt.idx or 1] or QUICK_COMMS[1]) or tostring(pkt.msg or "")
        txt = txt:sub(1, 96)
        lobby.chat[#lobby.chat + 1] = { cid = cid, crew = slot.crew, msg = txt }
        if #lobby.chat > 24 then table.remove(lobby.chat, 1) end
        return { t = "chat_bc", id = cid, crew = slot.crew, msg = txt }
    end
    return { t = "ack" }
end

function A.lobby_disconnect(lobby, cid, now_t)
    local slot = lobby.slots[cid]
    if not slot then return false end
    slot.connected = false
    slot.ai_takeover = true
    lobby.tokens[slot.token] = { crew = slot.crew, last_seen = now_t or 0.0 }
    return true
end

function A.lobby_moderate(lobby, cid, action)
    local slot = lobby.slots[cid]
    if not slot then return false end
    if action == "mute" then slot.muted = not slot.muted; return true end
    if action == "kick" then
        lobby.slots[cid] = nil
        if eng.net and eng.net.kick then eng.net.kick(cid) end
        return true
    end
    return false
end

-- ---------------------------------------------------------------------------
-- 11. Objective Waypoints, Tactical Radar & Engine Lifecycle
-- ---------------------------------------------------------------------------
function A.get_current_objective()
    local st = S.stage
    local ph = S.contract_phase
    local pl = S.solar and S.solar.planets[S.selected_planet]
    if st == "station" then
        if ph == "NONE" or ph == "READY_PAYOUT" then return "obj_accept", 0.0, 2.5, -5.8, S.pk and S.pk.station end
        return "obj_board_shuttle", 9.2, 2.2, 0.0, S.pk and S.pk.station
    elseif st == "shuttle_walk" then
        if (ph == "BRIEFED" and S.shuttle_dock == "station") or (ph == "READY_PAYOUT" and S.shuttle_dock == "jumpship") then
            return "obj_fly_shuttle", 0.0, 2.0, -3.4, S.pk and S.pk.shuttle
        end
        return "obj_exit_shuttle", 0.0, 2.0, 3.6, S.pk and S.pk.shuttle
    elseif st == "shuttle_fly" then
        return (S.shuttle_dock == "station") and "obj_fly_shuttle" or "obj_return_station", 0.0, 2.0, (S.shuttle_dock == "station") and -20.0 or 212.0, S.pk and S.pk.orbital
    elseif st == "jumpship" then
        if ph == "READY_PAYOUT" then
            if S.jumpship_at_planet then return "obj_return_jumpship", -7.2, 2.4, 13.0, S.pk and S.pk.jumpship end
            return "obj_return_station", 0.0, 2.4, 33.0, S.pk and S.pk.jumpship
        end
        if not S.jumpship_at_planet then return "obj_holomap", -7.2, 2.4, 13.0, S.pk and S.pk.jumpship end
        return "obj_board_dropship", 0.0, 2.4, -34.0, S.pk and S.pk.jumpship
    elseif st == "dropship_walk" then
        if ph == "EXTRACT" or ph == "READY_PAYOUT" then
            if S.dropship_landed then return "obj_return_bridge", 0.0, 5.4, -15.0, S.pk and S.pk.dropship end
            return "obj_return_jumpship", 0.0, 2.4, 14.8, S.pk and S.pk.dropship
        end
        if not S.dropship_landed then return "obj_drop_planet", 0.0, 5.4, -15.0, S.pk and S.pk.dropship end
        local gs = S.gantry_spots and S.gantry_spots[S.career and S.career.active_crew or 1]
        return "obj_climb_gantry", gs and gs.x or 0.0, 2.4, gs and gs.z or 0.0, S.pk and S.pk.dropship
    elseif st == "dropship_fly" then
        return S.dropship_landed and "obj_return_bridge" or "obj_drop_planet", 0.0, 4.0, 56.0, S.pk and S.pk.planet
    else
        local pm = S.squad and S.squad[S.career and S.career.active_crew or 1]
        if S.arena and S.arena.active then
            local foe = find_nearest_alive(S.enemies, pm and pm.x or 0, pm and pm.z or 0)
            return "obj_arena", foe and foe.x or 0.0, 10.0, foe and foe.z or -40.0, S.pk and S.pk.planet
        end
        if pm and pm.startup_stage < 3 then return "obj_startup", 0.0, 2.0, -1.5, S.pk and S.pk.cockpit end
        if ph == "EXTRACT" then return "obj_extract", 0.0, 6.0, 44.0, S.pk and S.pk.planet end
        local kind = pl and pl.contract and pl.contract.kind or "fight"
        if kind == "patrol" then
            for i = 1, #(S.beacons or {}) do
                if not S.beacons[i].scanned then return "obj_patrol", S.beacons[i].x, 5.5, S.beacons[i].z, S.pk and S.pk.planet end
            end
        elseif kind == "rescue" and S.vip and not S.vip.rescued then
            return "obj_rescue", S.vip.x, 5.2, S.vip.z, S.pk and S.pk.planet
        elseif kind == "assassinate" then
            for i = 1, #(S.enemies or {}) do
                if S.enemies[i].is_boss and S.enemies[i].alive then
                    return "obj_assassinate", S.enemies[i].x, 12.0, S.enemies[i].z, S.pk and S.pk.planet
                end
            end
        elseif kind == "convoy" then
            for i = 1, #(S.convoy or {}) do
                if S.convoy[i].alive then return "obj_convoy", S.convoy[i].x, 4.5, S.convoy[i].z, S.pk and S.pk.planet end
            end
        elseif kind == "defense" and S.thumper then
            return "obj_defense", S.thumper.x, 8.0, S.thumper.z, S.pk and S.pk.planet
        end
        local foe = find_nearest_alive(S.enemies, pm and pm.x or 0, pm and pm.z or 0)
        return "obj_fight", foe and foe.x or 0.0, 10.0, foe and foe.z or -115.0, S.pk and S.pk.planet
    end
end

function A.build_radar_csv(pm)
    if not pm then return "" end
    local rad = (pm.leg_yaw + pm.torso_yaw) * (math.pi / 180.0)
    local cr, sr = math.cos(rad), math.sin(rad)
    local ar_on = S.arena and S.arena.active
    local pl = S.solar and S.solar.planets and S.solar.planets[S.selected_planet or 1]
    local bid = ar_on and S.arena.biome_id or (pl and pl.biome_id)
    local range = ar_on and ((S.arena.radius or 80.0) * 1.35) or ((bid == "glacial" or bid == "swamp") and 140.0 or 260.0)
    local out = {}
    local function add_blip(tag, wx, wz)
        local dx, dz = wx - pm.x, wz - pm.z
        local rx = (dx * cr - dz * sr) / range
        local rz = (dx * sr + dz * cr) / range
        local d = math.sqrt(rx * rx + rz * rz)
        if d > 1.0 then rx, rz = rx / d, rz / d end
        out[#out + 1] = string.format("%s:%.2f,%.2f", tag, rx, rz)
    end
    for i = 1, #(S.enemies or {}) do
        local em = S.enemies[i]
        if em.alive then add_blip(em.is_boss and "X" or "E", em.x, em.z) end
    end
    for i = 1, #(S.squad or {}) do
        if i ~= S.career.active_crew and S.squad[i].alive then add_blip("A", S.squad[i].x, S.squad[i].z) end
    end
    for i = 1, #(S.shield_pylons or {}) do
        if S.shield_pylons[i].alive then add_blip("P", S.shield_pylons[i].x, S.shield_pylons[i].z) end
    end
    for i = 1, #(S.convoy or {}) do
        if S.convoy[i].alive then add_blip("C", S.convoy[i].x, S.convoy[i].z) end
    end
    if S.thumper and S.thumper.hp > 0 then add_blip("T", S.thumper.x, S.thumper.z) end
    for i = 1, #(S.beacons or {}) do
        if not S.beacons[i].scanned then add_blip("B", S.beacons[i].x, S.beacons[i].z) end
    end
    if S.vip and not S.vip.rescued then add_blip("V", S.vip.x, S.vip.z) end
    for i = 1, #(S.salvage_crates or {}) do
        if not S.salvage_crates[i].claimed then add_blip("S", S.salvage_crates[i].x, S.salvage_crates[i].z) end
    end
    for _, sec in pairs(S.pl_sectors or {}) do
        local sal = sec.salvage
        if sal and not (S.salvage_claimed and S.salvage_claimed[sal.key]) then
            add_blip("S", sal.x, sal.z)
        end
    end
    if not ar_on then add_blip("D", 0.0, 44.0) end
    return table.concat(out, ";")
end

function init()
    eng.xr.set_mode("cockpit")
    eng.render.set_pipeline("forward")
    eng.input.set_mouse_lock(true)

    S.settings = A.load_settings()
    eng.i18n.set_lang(S.settings.lang)

    S.data = A.default_data()
    local mod_ok, mod_err = pcall(eng.mod.emit, "jens:init_data", S.data)
    if not mod_ok then S.last_error = tostring(mod_err); eng.log.error("Mod hook error: " .. S.last_error) end
    S.mod_checksum = A.calc_mod_checksum(S.data)

    -- Cache all GPU meshes (Heavy Metal hard-surface multi-material .obj rigs + 5 bespoke cockpits) & normal maps ONCE
    S.meshes = {
        box           = eng.asset.box(1, 1, 1),
        cyl           = eng.asset.cylinder(0.5, 0.5, 1.0, 10),
        sph           = eng.asset.sphere(0.5, 12, 14),
        pelvis        = eng.asset.load_mesh("assets/meshes/mech_pelvis_round.obj"),
        leg_knight_th = eng.asset.load_mesh("assets/meshes/leg_knight_thigh.obj"),
        leg_knight_sh = eng.asset.load_mesh("assets/meshes/leg_knight_shin.obj"),
        leg_siege_th  = eng.asset.load_mesh("assets/meshes/leg_siege_thigh.obj"),
        leg_siege_sh  = eng.asset.load_mesh("assets/meshes/leg_siege_shin.obj"),
        leg_digit_th  = eng.asset.load_mesh("assets/meshes/leg_digit_thigh.obj"),
        leg_digit_sh  = eng.asset.load_mesh("assets/meshes/leg_digit_shin.obj"),
        torsos = {
            XRAY       = eng.asset.load_mesh("assets/meshes/torso_xray.obj"),
            C6P        = eng.asset.load_mesh("assets/meshes/torso_c6p.obj"),
            DRDOOM     = eng.asset.load_mesh("assets/meshes/torso_drdoom.obj"),
            BLOODMAKER = eng.asset.load_mesh("assets/meshes/torso_bloodmaker.obj"),
            FOENX      = eng.asset.load_mesh("assets/meshes/torso_foenx.obj"),
            SAUCER     = eng.asset.load_mesh("assets/meshes/torso_enemy_saucer.obj"),
            LOCUST     = eng.asset.load_mesh("assets/meshes/torso_enemy_locust.obj"),
            SHADOW     = eng.asset.load_mesh("assets/meshes/torso_enemy_shadow.obj"),
            DREAD      = eng.asset.load_mesh("assets/meshes/torso_enemy_dread.obj"),
            OVERLORD   = eng.asset.load_mesh("assets/meshes/torso_enemy_overlord.obj"),
        },
        torsos_m = {
            XRAY       = eng.asset.load_mesh("assets/meshes/torso_xray_m.obj"),
            C6P        = eng.asset.load_mesh("assets/meshes/torso_c6p_m.obj"),
            DRDOOM     = eng.asset.load_mesh("assets/meshes/torso_drdoom_m.obj"),
            BLOODMAKER = eng.asset.load_mesh("assets/meshes/torso_bloodmaker_m.obj"),
            FOENX      = eng.asset.load_mesh("assets/meshes/torso_foenx_m.obj"),
            SAUCER     = eng.asset.load_mesh("assets/meshes/torso_enemy_saucer_m.obj"),
            LOCUST     = eng.asset.load_mesh("assets/meshes/torso_enemy_locust_m.obj"),
            SHADOW     = eng.asset.load_mesh("assets/meshes/torso_enemy_shadow_m.obj"),
            DREAD      = eng.asset.load_mesh("assets/meshes/torso_enemy_dread_m.obj"),
            OVERLORD   = eng.asset.load_mesh("assets/meshes/torso_enemy_overlord_m.obj"),
        },
        torsos_g = {
            XRAY       = eng.asset.load_mesh("assets/meshes/torso_xray_g.obj"),
            C6P        = eng.asset.load_mesh("assets/meshes/torso_c6p_g.obj"),
            DRDOOM     = eng.asset.load_mesh("assets/meshes/torso_drdoom_g.obj"),
            BLOODMAKER = eng.asset.load_mesh("assets/meshes/torso_bloodmaker_g.obj"),
            FOENX      = eng.asset.load_mesh("assets/meshes/torso_foenx_g.obj"),
            SAUCER     = eng.asset.load_mesh("assets/meshes/torso_enemy_saucer_g.obj"),
            LOCUST     = eng.asset.load_mesh("assets/meshes/torso_enemy_locust_g.obj"),
            SHADOW     = eng.asset.load_mesh("assets/meshes/torso_enemy_shadow_g.obj"),
            DREAD      = eng.asset.load_mesh("assets/meshes/torso_enemy_dread_g.obj"),
            OVERLORD   = eng.asset.load_mesh("assets/meshes/torso_enemy_overlord_g.obj"),
        },
        c6p_nukes     = eng.asset.load_mesh("assets/meshes/torso_c6p_nukes.obj"),
        arm_gatling   = eng.asset.load_mesh("assets/meshes/arm_rotary_gatling.obj"),
        arms = {
            rotary         = eng.asset.load_mesh("assets/meshes/arm_rotary_gatling.obj"),
            rotary_spin    = eng.asset.load_mesh("assets/meshes/arm_rotary_spin.obj"),
            claymore       = eng.asset.load_mesh("assets/meshes/arm_claymore.obj"),
            claymore_g     = eng.asset.load_mesh("assets/meshes/arm_claymore_g.obj"),
            rail_blade     = eng.asset.load_mesh("assets/meshes/arm_rail_blade.obj"),
            rail_blade_g   = eng.asset.load_mesh("assets/meshes/arm_rail_blade_g.obj"),
            chainsword     = eng.asset.load_mesh("assets/meshes/arm_chainsword.obj"),
            chainsword_g   = eng.asset.load_mesh("assets/meshes/arm_chainsword_g.obj"),
            slag_flamer    = eng.asset.load_mesh("assets/meshes/arm_slag_flamer.obj"),
            slag_flamer_g  = eng.asset.load_mesh("assets/meshes/arm_slag_flamer_g.obj"),
            halberd        = eng.asset.load_mesh("assets/meshes/arm_plasma_halberd.obj"),
            halberd_g      = eng.asset.load_mesh("assets/meshes/arm_plasma_halberd_g.obj"),
            medic_shield   = eng.asset.load_mesh("assets/meshes/arm_medic_shield.obj"),
            medic_shield_g = eng.asset.load_mesh("assets/meshes/arm_medic_shield_g.obj"),
        },
        cockpits = {
            { a = eng.asset.load_mesh("assets/meshes/cp_xray.obj"),       m = eng.asset.load_mesh("assets/meshes/cp_xray_m.obj"),       g = eng.asset.load_mesh("assets/meshes/cp_xray_g.obj") },
            { a = eng.asset.load_mesh("assets/meshes/cp_c6p.obj"),        m = eng.asset.load_mesh("assets/meshes/cp_c6p_m.obj"),        g = eng.asset.load_mesh("assets/meshes/cp_c6p_g.obj") },
            { a = eng.asset.load_mesh("assets/meshes/cp_drdoom.obj"),     m = eng.asset.load_mesh("assets/meshes/cp_drdoom_m.obj"),     g = eng.asset.load_mesh("assets/meshes/cp_drdoom_g.obj") },
            { a = eng.asset.load_mesh("assets/meshes/cp_bloodmaker.obj"), m = eng.asset.load_mesh("assets/meshes/cp_bloodmaker_m.obj"), g = eng.asset.load_mesh("assets/meshes/cp_bloodmaker_g.obj") },
            { a = eng.asset.load_mesh("assets/meshes/cp_foenx.obj"),      m = eng.asset.load_mesh("assets/meshes/cp_foenx_m.obj"),      g = eng.asset.load_mesh("assets/meshes/cp_foenx_g.obj") },
        },
        cp_yoke       = eng.asset.load_mesh("assets/meshes/cp_yoke_stick.obj"),
        cp_sw         = eng.asset.load_mesh("assets/meshes/cp_switch_lever.obj"),
        cp_charm      = eng.asset.load_mesh("assets/meshes/cp_drdoom_charm.obj"),
        proj_nuke     = eng.asset.load_mesh("assets/meshes/proj_mini_nuke.obj"),
        rib_arch          = eng.asset.load_mesh("assets/meshes/station_rib_arch.obj"),
        rib_arch_m        = eng.asset.load_mesh("assets/meshes/station_rib_arch_m.obj"),
        bar_counter       = eng.asset.load_mesh("assets/meshes/bar_counter_curved.obj"),
        bar_counter_m     = eng.asset.load_mesh("assets/meshes/bar_counter_m.obj"),
        bar_counter_g     = eng.asset.load_mesh("assets/meshes/bar_counter_g.obj"),
        bar_reactor_tap_g = eng.asset.load_mesh("assets/meshes/bar_reactor_tap_g.obj"),
        bar_trophy        = eng.asset.load_mesh("assets/meshes/bar_mech_trophy.obj"),
        bar_trophy_g      = eng.asset.load_mesh("assets/meshes/bar_mech_trophy_g.obj"),
        barstool          = eng.asset.load_mesh("assets/meshes/barstool_round.obj"),
        barstool_m        = eng.asset.load_mesh("assets/meshes/barstool_m.obj"),
        booth             = eng.asset.load_mesh("assets/meshes/diner_booth.obj"),
        booth_m           = eng.asset.load_mesh("assets/meshes/diner_booth_m.obj"),
        bar_refit         = eng.asset.load_mesh("assets/meshes/bar_refit_bench.obj"),
        bar_refit_m       = eng.asset.load_mesh("assets/meshes/bar_refit_bench_m.obj"),
        bar_refit_g       = eng.asset.load_mesh("assets/meshes/bar_refit_bench_g.obj"),
        fixer_booth       = eng.asset.load_mesh("assets/meshes/fixer_booth.obj"),
        fixer_booth_m     = eng.asset.load_mesh("assets/meshes/fixer_booth_m.obj"),
        bar_arcade        = eng.asset.load_mesh("assets/meshes/bar_arcade.obj"),
        bar_arcade_g      = eng.asset.load_mesh("assets/meshes/bar_arcade_g.obj"),
        bar_mug           = eng.asset.load_mesh("assets/meshes/bar_mug.obj"),
        bar_mug_g         = eng.asset.load_mesh("assets/meshes/bar_mug_g.obj"),
        bar_fixer_holo    = eng.asset.load_mesh("assets/meshes/bar_fixer_holo.obj"),
        bar_fixer_holo_g  = eng.asset.load_mesh("assets/meshes/bar_fixer_holo_g.obj"),
        bottles           = eng.asset.load_mesh("assets/meshes/bottle_trio.obj"),
        fan               = eng.asset.load_mesh("assets/meshes/ceiling_fan.obj"),
        iris              = eng.asset.load_mesh("assets/meshes/iris_airlock.obj"),
        iris_m            = eng.asset.load_mesh("assets/meshes/iris_airlock_m.obj"),
        iris_g            = eng.asset.load_mesh("assets/meshes/iris_airlock_g.obj"),
        npcs = {
            legs_stand = eng.asset.load_mesh("assets/meshes/npc_legs_stand.obj"),
            legs_sit   = eng.asset.load_mesh("assets/meshes/npc_legs_sit.obj"),
            head       = eng.asset.load_mesh("assets/meshes/npc_head.obj"),
            arm        = eng.asset.load_mesh("assets/meshes/npc_arm.obj"),
            arm_cyber  = eng.asset.load_mesh("assets/meshes/npc_arm_cyber.obj"),
            wrench     = eng.asset.load_mesh("assets/meshes/npc_wrench.obj"),
            hair = {
                swept = eng.asset.load_mesh("assets/meshes/npc_hair_swept.obj"),
                buzz  = eng.asset.load_mesh("assets/meshes/npc_hair_buzz.obj"),
            },
            visor = {
                wide    = eng.asset.load_mesh("assets/meshes/npc_visor_wide.obj"),
                shades  = eng.asset.load_mesh("assets/meshes/npc_visor_shades.obj"),
                monocle = eng.asset.load_mesh("assets/meshes/npc_visor_monocle.obj"),
                goggles = eng.asset.load_mesh("assets/meshes/npc_visor_goggles.obj"),
            },
            torsos = {
                jensy      = { a = eng.asset.load_mesh("assets/meshes/npc_jensy.obj"),      m = eng.asset.load_mesh("assets/meshes/npc_jensy_m.obj"),      g = eng.asset.load_mesh("assets/meshes/npc_jensy_g.obj") },
                vex        = { a = eng.asset.load_mesh("assets/meshes/npc_vex.obj"),        m = eng.asset.load_mesh("assets/meshes/npc_vex_m.obj"),        g = eng.asset.load_mesh("assets/meshes/npc_vex_g.obj") },
                xray       = { a = eng.asset.load_mesh("assets/meshes/npc_xray.obj"),       m = eng.asset.load_mesh("assets/meshes/npc_xray_m.obj"),       g = eng.asset.load_mesh("assets/meshes/npc_xray_g.obj") },
                c6p        = { a = eng.asset.load_mesh("assets/meshes/npc_c6p.obj"),        m = eng.asset.load_mesh("assets/meshes/npc_c6p_m.obj"),        g = eng.asset.load_mesh("assets/meshes/npc_c6p_g.obj") },
                drdoom     = { a = eng.asset.load_mesh("assets/meshes/npc_drdoom.obj"),     m = eng.asset.load_mesh("assets/meshes/npc_drdoom_m.obj"),     g = eng.asset.load_mesh("assets/meshes/npc_drdoom_g.obj") },
                bloodmaker = { a = eng.asset.load_mesh("assets/meshes/npc_bloodmaker.obj"), m = eng.asset.load_mesh("assets/meshes/npc_bloodmaker_m.obj"), g = eng.asset.load_mesh("assets/meshes/npc_bloodmaker_g.obj") },
                foenx      = { a = eng.asset.load_mesh("assets/meshes/npc_foenx.obj"),      m = eng.asset.load_mesh("assets/meshes/npc_foenx_m.obj"),      g = eng.asset.load_mesh("assets/meshes/npc_foenx_g.obj") },
            },
        },
        cp_lever           = eng.asset.load_mesh("assets/meshes/cockpit_throttle_lever.obj"),
        shuttle            = eng.asset.load_mesh("assets/meshes/shuttle_sleek.obj"),
        shuttle_m          = eng.asset.load_mesh("assets/meshes/shuttle_sleek_m.obj"),
        shuttle_g          = eng.asset.load_mesh("assets/meshes/shuttle_sleek_g.obj"),
        shuttle_thruster_g = eng.asset.load_mesh("assets/meshes/shuttle_thruster_g.obj"),
        shuttle_ribs       = eng.asset.load_mesh("assets/meshes/shuttle_ribs.obj"),
        shuttle_ribs_m     = eng.asset.load_mesh("assets/meshes/shuttle_ribs_m.obj"),
        shuttle_win_frame  = eng.asset.load_mesh("assets/meshes/shuttle_win_frame.obj"),
        shuttle_helm       = eng.asset.load_mesh("assets/meshes/shuttle_helm.obj"),
        shuttle_helm_m     = eng.asset.load_mesh("assets/meshes/shuttle_helm_m.obj"),
        shuttle_helm_g     = eng.asset.load_mesh("assets/meshes/shuttle_helm_g.obj"),
        shuttle_props      = eng.asset.load_mesh("assets/meshes/shuttle_props.obj"),
        shuttle_props_m    = eng.asset.load_mesh("assets/meshes/shuttle_props_m.obj"),
        jumpship_ext       = eng.asset.load_mesh("assets/meshes/jumpship_ext.obj"),
        jumpship_ext_m     = eng.asset.load_mesh("assets/meshes/jumpship_ext_m.obj"),
        jumpship_ext_g     = eng.asset.load_mesh("assets/meshes/jumpship_ext_g.obj"),
        orb_station        = eng.asset.load_mesh("assets/meshes/orb_station.obj"),
        orb_station_m      = eng.asset.load_mesh("assets/meshes/orb_station_m.obj"),
        orb_station_g      = eng.asset.load_mesh("assets/meshes/orb_station_g.obj"),
        orb_debris         = eng.asset.load_mesh("assets/meshes/orb_debris.obj"),
        orb_kf_ring_m      = eng.asset.load_mesh("assets/meshes/orb_kf_ring_m.obj"),
        orb_kf_ring_g      = eng.asset.load_mesh("assets/meshes/orb_kf_ring_g.obj"),
        orb_gate           = eng.asset.load_mesh("assets/meshes/orb_gate.obj"),
        orb_gate_m         = eng.asset.load_mesh("assets/meshes/orb_gate_m.obj"),
        orb_gate_g         = eng.asset.load_mesh("assets/meshes/orb_gate_g.obj"),
        orb_mine           = eng.asset.load_mesh("assets/meshes/orb_mine.obj"),
        orb_mine_g         = eng.asset.load_mesh("assets/meshes/orb_mine_g.obj"),
        orb_wreck          = eng.asset.load_mesh("assets/meshes/orb_wreck.obj"),
        orb_wreck_m        = eng.asset.load_mesh("assets/meshes/orb_wreck_m.obj"),
        orb_wreck_g        = eng.asset.load_mesh("assets/meshes/orb_wreck_g.obj"),
        orb_freighter      = eng.asset.load_mesh("assets/meshes/orb_freighter.obj"),
        orb_freighter_m    = eng.asset.load_mesh("assets/meshes/orb_freighter_m.obj"),
        orb_freighter_g    = eng.asset.load_mesh("assets/meshes/orb_freighter_g.obj"),
        orb_pylons         = eng.asset.load_mesh("assets/meshes/orb_pylons.obj"),
        orb_pylons_g       = eng.asset.load_mesh("assets/meshes/orb_pylons_g.obj"),
        orb_planet_ring    = eng.asset.load_mesh("assets/meshes/orb_planet_ring.obj"),
        orb_streak_g       = eng.asset.load_mesh("assets/meshes/orb_streak_g.obj"),
        js_rib             = eng.asset.load_mesh("assets/meshes/js_rib_arch.obj"),
        js_rib_m           = eng.asset.load_mesh("assets/meshes/js_rib_arch_m.obj"),
        js_orrery_base     = eng.asset.load_mesh("assets/meshes/js_orrery_base.obj"),
        js_orrery_base_m   = eng.asset.load_mesh("assets/meshes/js_orrery_base_m.obj"),
        js_orrery_base_g   = eng.asset.load_mesh("assets/meshes/js_orrery_base_g.obj"),
        js_console         = eng.asset.load_mesh("assets/meshes/js_console.obj"),
        js_console_m       = eng.asset.load_mesh("assets/meshes/js_console_m.obj"),
        js_console_g       = eng.asset.load_mesh("assets/meshes/js_console_g.obj"),
        js_pad             = eng.asset.load_mesh("assets/meshes/js_pad.obj"),
        js_pad_g           = eng.asset.load_mesh("assets/meshes/js_pad_g.obj"),
        js_arch            = eng.asset.load_mesh("assets/meshes/js_arch.obj"),
        js_arch_m          = eng.asset.load_mesh("assets/meshes/js_arch_m.obj"),
        js_arch_g          = eng.asset.load_mesh("assets/meshes/js_arch_g.obj"),
        js_mech_gate       = eng.asset.load_mesh("assets/meshes/js_mech_gate.obj"),
        js_mech_gate_m     = eng.asset.load_mesh("assets/meshes/js_mech_gate_m.obj"),
        js_mech_gate_g     = eng.asset.load_mesh("assets/meshes/js_mech_gate_g.obj"),
        js_forcefield      = eng.asset.load_mesh("assets/meshes/js_forcefield.obj"),
        js_forcefield_g    = eng.asset.load_mesh("assets/meshes/js_forcefield_g.obj"),
        js_sh_crane        = eng.asset.load_mesh("assets/meshes/js_sh_crane.obj"),
        js_obs_window      = eng.asset.load_mesh("assets/meshes/js_obs_window.obj"),
        js_obs_window_m    = eng.asset.load_mesh("assets/meshes/js_obs_window_m.obj"),
        js_bunk            = eng.asset.load_mesh("assets/meshes/js_bunk.obj"),
        js_bunk_m          = eng.asset.load_mesh("assets/meshes/js_bunk_m.obj"),
        js_cabin_desk      = eng.asset.load_mesh("assets/meshes/js_cabin_desk.obj"),
        js_cabin_desk_g    = eng.asset.load_mesh("assets/meshes/js_cabin_desk_g.obj"),
        js_jukebox         = eng.asset.load_mesh("assets/meshes/js_jukebox.obj"),
        js_jukebox_g       = eng.asset.load_mesh("assets/meshes/js_jukebox_g.obj"),
        js_pool_deck       = eng.asset.load_mesh("assets/meshes/js_pool_deck.obj"),
        js_pool_deck_m     = eng.asset.load_mesh("assets/meshes/js_pool_deck_m.obj"),
        js_pool_water      = eng.asset.load_mesh("assets/meshes/js_pool_water.obj"),
        js_ds_collar       = eng.asset.load_mesh("assets/meshes/js_ds_collar.obj"),
        js_ds_collar_m     = eng.asset.load_mesh("assets/meshes/js_ds_collar_m.obj"),
        js_ds_collar_g     = eng.asset.load_mesh("assets/meshes/js_ds_collar_g.obj"),
        js_launch_hatch    = eng.asset.load_mesh("assets/meshes/js_launch_hatch.obj"),
        js_launch_hatch_m  = eng.asset.load_mesh("assets/meshes/js_launch_hatch_m.obj"),
        js_kf_engine       = eng.asset.load_mesh("assets/meshes/js_kf_engine.obj"),
        js_kf_engine_m     = eng.asset.load_mesh("assets/meshes/js_kf_engine_m.obj"),
        js_kf_engine_g     = eng.asset.load_mesh("assets/meshes/js_kf_engine_g.obj"),
        js_kf_rings_m      = eng.asset.load_mesh("assets/meshes/js_kf_rings_m.obj"),
        dropship           = eng.asset.load_mesh("assets/meshes/dropship_union.obj"),
        dropship_m         = eng.asset.load_mesh("assets/meshes/dropship_union_m.obj"),
        dropship_g         = eng.asset.load_mesh("assets/meshes/dropship_union_g.obj"),
        ds_rib             = eng.asset.load_mesh("assets/meshes/ds_rib_arch.obj"),
        ds_rib_m           = eng.asset.load_mesh("assets/meshes/ds_rib_arch_m.obj"),
        ds_rib_g           = eng.asset.load_mesh("assets/meshes/ds_rib_arch_g.obj"),
        ds_mech_bay        = eng.asset.load_mesh("assets/meshes/ds_mech_bay.obj"),
        ds_mech_bay_m      = eng.asset.load_mesh("assets/meshes/ds_mech_bay_m.obj"),
        ds_mech_bay_g      = eng.asset.load_mesh("assets/meshes/ds_mech_bay_g.obj"),
        ds_helm            = eng.asset.load_mesh("assets/meshes/ds_helm.obj"),
        ds_helm_m          = eng.asset.load_mesh("assets/meshes/ds_helm_m.obj"),
        ds_helm_g          = eng.asset.load_mesh("assets/meshes/ds_helm_g.obj"),
        ds_win_frame       = eng.asset.load_mesh("assets/meshes/ds_win_frame.obj"),
        ds_fusion_eng      = eng.asset.load_mesh("assets/meshes/ds_fusion_eng.obj"),
        ds_fusion_eng_m    = eng.asset.load_mesh("assets/meshes/ds_fusion_eng_m.obj"),
        ds_fusion_eng_g    = eng.asset.load_mesh("assets/meshes/ds_fusion_eng_g.obj"),
        ds_bridge_ramp     = eng.asset.load_mesh("assets/meshes/ds_bridge_ramp.obj"),
        pl_lz_pad          = eng.asset.load_mesh("assets/meshes/pl_lz_pad.obj"),
        pl_lz_pad_m        = eng.asset.load_mesh("assets/meshes/pl_lz_pad_m.obj"),
        pl_lz_pad_g        = eng.asset.load_mesh("assets/meshes/pl_lz_pad_g.obj"),
        pl_aa_turret       = eng.asset.load_mesh("assets/meshes/pl_aa_turret.obj"),
        pl_aa_turret_m     = eng.asset.load_mesh("assets/meshes/pl_aa_turret_m.obj"),
        pl_aa_turret_g     = eng.asset.load_mesh("assets/meshes/pl_aa_turret_g.obj"),
        pl_barricade       = eng.asset.load_mesh("assets/meshes/pl_barricade.obj"),
        pl_barricade_m     = eng.asset.load_mesh("assets/meshes/pl_barricade_m.obj"),
        pl_fuel_rig        = eng.asset.load_mesh("assets/meshes/pl_fuel_rig.obj"),
        pl_fuel_rig_m      = eng.asset.load_mesh("assets/meshes/pl_fuel_rig_m.obj"),
        pl_beacon          = eng.asset.load_mesh("assets/meshes/pl_beacon.obj"),
        pl_beacon_m        = eng.asset.load_mesh("assets/meshes/pl_beacon_m.obj"),
        pl_beacon_g        = eng.asset.load_mesh("assets/meshes/pl_beacon_g.obj"),
        pl_vip_pod         = eng.asset.load_mesh("assets/meshes/pl_vip_pod.obj"),
        pl_vip_pod_m       = eng.asset.load_mesh("assets/meshes/pl_vip_pod_m.obj"),
        pl_vip_pod_g       = eng.asset.load_mesh("assets/meshes/pl_vip_pod_g.obj"),
        pl_ground_tile     = eng.asset.load_mesh("assets/meshes/pl_ground_tile.obj"),
        pl_horizon_skirt   = eng.asset.load_mesh("assets/meshes/pl_horizon_skirt.obj"),
        pl_mesa            = eng.asset.load_mesh("assets/meshes/pl_mesa.obj"),
        pl_ridge           = eng.asset.load_mesh("assets/meshes/pl_ridge.obj"),
        pl_oilrig          = eng.asset.load_mesh("assets/meshes/pl_oilrig.obj"),
        pl_oilrig_m        = eng.asset.load_mesh("assets/meshes/pl_oilrig_m.obj"),
        pl_obelisk         = eng.asset.load_mesh("assets/meshes/pl_obelisk.obj"),
        pl_obelisk_g       = eng.asset.load_mesh("assets/meshes/pl_obelisk_g.obj"),
        pl_smelter         = eng.asset.load_mesh("assets/meshes/pl_smelter.obj"),
        pl_smelter_m       = eng.asset.load_mesh("assets/meshes/pl_smelter_m.obj"),
        pl_smelter_g       = eng.asset.load_mesh("assets/meshes/pl_smelter_g.obj"),
        pl_gantry_crane    = eng.asset.load_mesh("assets/meshes/pl_gantry_crane.obj"),
        pl_gantry_crane_m  = eng.asset.load_mesh("assets/meshes/pl_gantry_crane_m.obj"),
        pl_shield_pylon    = eng.asset.load_mesh("assets/meshes/pl_shield_pylon.obj"),
        pl_shield_pylon_m  = eng.asset.load_mesh("assets/meshes/pl_shield_pylon_m.obj"),
        pl_shield_pylon_g  = eng.asset.load_mesh("assets/meshes/pl_shield_pylon_g.obj"),
        pl_cryo_silo       = eng.asset.load_mesh("assets/meshes/pl_cryo_silo.obj"),
        pl_cryo_silo_g     = eng.asset.load_mesh("assets/meshes/pl_cryo_silo_g.obj"),
        pl_salvage_crate_g = eng.asset.load_mesh("assets/meshes/pl_salvage_crate_g.obj"),
        pl_convoy_crawler  = eng.asset.load_mesh("assets/meshes/pl_convoy_crawler.obj"),
        pl_convoy_crawler_g = eng.asset.load_mesh("assets/meshes/pl_convoy_crawler_g.obj"),
        pl_thumper         = eng.asset.load_mesh("assets/meshes/pl_thumper.obj"),
        pl_thumper_g       = eng.asset.load_mesh("assets/meshes/pl_thumper_g.obj"),
        proj_plasma_g      = eng.asset.load_mesh("assets/meshes/proj_plasma_g.obj"),
        proj_mortar        = eng.asset.load_mesh("assets/meshes/proj_mortar.obj"),
        fx_danger_ring_g   = eng.asset.load_mesh("assets/meshes/fx_danger_ring_g.obj"),
        nuke_stem_g        = eng.asset.load_mesh("assets/meshes/nuke_stem_g.obj"),
        nuke_cap_g         = eng.asset.load_mesh("assets/meshes/nuke_cap_g.obj"),
        nuke_wave_g        = eng.asset.load_mesh("assets/meshes/nuke_wave_g.obj"),
        nuke_crater        = eng.asset.load_mesh("assets/meshes/nuke_crater.obj"),
        nuke_crater_g      = eng.asset.load_mesh("assets/meshes/nuke_crater_g.obj"),
        drop_cloud         = eng.asset.load_mesh("assets/meshes/drop_cloud_ring.obj"),
        drop_plasma_g      = eng.asset.load_mesh("assets/meshes/drop_plasma_g.obj"),
        drop_flak          = eng.asset.load_mesh("assets/meshes/drop_flak.obj"),
        drop_flak_g        = eng.asset.load_mesh("assets/meshes/drop_flak_g.obj"),
        orrery             = eng.asset.load_mesh("assets/meshes/orrery_rings.obj"),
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
            wood_planks    = eng.procgen.texture("wood_planks", 19, 64),
        },
        hulls = {
            XRAY       = eng.asset.load_texture("assets/textures/hull_xray.png", false),
            C6P        = eng.asset.load_texture("assets/textures/hull_c6p.png", false),
            DRDOOM     = eng.asset.load_texture("assets/textures/hull_drdoom.png", false),
            BLOODMAKER = eng.asset.load_texture("assets/textures/hull_bloodmaker.png", false),
            FOENX      = eng.asset.load_texture("assets/textures/hull_foenx.png", false),
            CORP       = eng.asset.load_texture("assets/textures/hull_corp.png", false),
        },
        hulls_n = {
            XRAY       = eng.asset.load_texture("assets/textures/hull_xray_n.png", false),
            C6P        = eng.asset.load_texture("assets/textures/hull_c6p_n.png", false),
            DRDOOM     = eng.asset.load_texture("assets/textures/hull_drdoom_n.png", false),
            BLOODMAKER = eng.asset.load_texture("assets/textures/hull_bloodmaker_n.png", false),
            FOENX      = eng.asset.load_texture("assets/textures/hull_foenx_n.png", false),
            CORP       = eng.asset.load_texture("assets/textures/hull_corp_n.png", false),
        },
        bar_trim       = eng.asset.load_texture("assets/textures/bar_trim.png", false),
        bar_trim_n     = eng.asset.load_texture("assets/textures/bar_trim_n.png", false),
        bar_floor      = eng.asset.load_texture("assets/textures/bar_floor.png", false),
        bar_floor_n    = eng.asset.load_texture("assets/textures/bar_floor_n.png", false),
        npc_atlas      = eng.asset.load_texture("assets/textures/npc_atlas.png", false),
        npc_atlas_n    = eng.asset.load_texture("assets/textures/npc_atlas_n.png", false),
        cockpit_trim   = eng.asset.load_texture("assets/textures/cockpit_trim.png", false),
        cockpit_trim_n = eng.asset.load_texture("assets/textures/cockpit_trim_n.png", false),
        ship_trim      = eng.asset.load_texture("assets/textures/ship_trim.png", false),
        ship_trim_n    = eng.asset.load_texture("assets/textures/ship_trim_n.png", false),
        neon_jens      = eng.asset.load_texture("assets/textures/neon_jens.png", false),
        neon_nonukes   = eng.asset.load_texture("assets/textures/neon_nonukes.png", false),
        plates = {
            XRAY       = eng.asset.load_texture("assets/textures/callsign_xray.png", true),
            C6P        = eng.asset.load_texture("assets/textures/callsign_c6p.png", true),
            DRDOOM     = eng.asset.load_texture("assets/textures/callsign_drdoom.png", true),
            BLOODMAKER = eng.asset.load_texture("assets/textures/callsign_bloodmaker.png", true),
            FOENX      = eng.asset.load_texture("assets/textures/callsign_foenx.png", true),
        },
        sign_jens      = eng.asset.load_texture("assets/textures/sign_jens.png", true),
        sign_coreunit  = eng.asset.load_texture("assets/textures/sign_coreunit.png", false),
        sign_mechbay   = eng.asset.load_texture("assets/textures/sign_mechbay.png", false),
        sign_dropship  = eng.asset.load_texture("assets/textures/sign_dropship.png", false),
        sign_quarters  = eng.asset.load_texture("assets/textures/sign_quarters.png", false),
        sign_mercmunch = eng.asset.load_texture("assets/textures/sign_mercmunch.png", false),
        sign_hydropool = eng.asset.load_texture("assets/textures/sign_hydropool.png", false),
        sign_corpnuke  = eng.asset.load_texture("assets/textures/sign_corpnuke.png", false),
        sp_nuke        = eng.asset.load_texture("assets/textures/sprite_nuke.png", true),
        sp_target      = eng.asset.load_texture("assets/textures/sprite_target.png", true),
        sp_vip         = eng.asset.load_texture("assets/textures/sprite_vip.png", true),
        sp_expl        = eng.asset.load_texture("assets/textures/sprite_explosion.png", true),
    }
    S.sfx = {
        sub    = eng.audio.synth("sine", 58, 0.24, 24),
        cannon = eng.audio.synth("noise", 135, 0.20, 42),
        laser  = eng.audio.synth("saw", 580, 0.16, 190),
        cleave = eng.audio.synth("saw", 190, 0.24, 48),
        nuke   = eng.audio.synth("noise", 82, 0.95, 20),
        boom   = eng.audio.synth("noise", 115, 0.52, 28),
        chime  = eng.audio.synth("sine", 520, 0.18, 880),
        step   = eng.audio.synth("triangle", 68, 0.16, 28),
        shear  = eng.audio.synth("noise", 380, 0.24, 82),
        alarm  = eng.audio.synth("square", 720, 0.22, 480),
        radio  = eng.audio.synth("sine", 920, 0.08, 680),
    }

    local loaded_career, was_corrupt = A.load_career(4242, 1)
    S.career = loaded_career
    S.corrupt_notice = was_corrupt
    S.solar = A.generate_solar_system(S.career.system_seed, S.data, (S.career.systems_cleared or 0) + 1)
    S.selected_planet = 1
    S.active_contract = nil
    S.contract_phase = "NONE" -- NONE | BRIEFED | ACTIVE | EXTRACT | READY_PAYOUT | FAILED
    S.jumpship_at_planet = false
    S.dropship_landed = false
    S.split_count = 1
    S.ext_cam = false
    S.ui_mode = "playing"
    S.menu_cursor = 1
    S.debrief = nil
    S.fail_reason = nil
    S.saving_t = 0.0
    S.t = 0.0
    S.sim_acc = 0.0
    S.nukes_detonated = 0
    S.fun = eng.fun.new_tracker()
    S.prompt = ""
    S.act_pri = ""
    S.act_sub = ""
    S.last_ui_telemetry = ""
    S.last_ui_msg = ""
    S.prev_down = {}
    S.prev_web_cmd = 0
    S.active_dev = "kbm"
    S.prev_gp_count = eng.input.gamepad_count and eng.input.gamepad_count() or 0
    S.comms_log = {}
    S.quick_comm_idx = 0
    S.fire_latched = false
    S.lobby = A.lobby_create(S.career.system_seed, S.mod_checksum)

    build_static_universe()
    rebuild_holomap()
    A.build_planet_surface(S.solar.planets[S.selected_planet])

    -- Cross-Platform Multiplayer Setup (1-5P WebSocket Server / Client)
    if eng.net.is_server() then
        S.mp_srv = eng.mp.create_server(eng, {
            seed = S.career.system_seed, snapshot_hz = 20,
            on_join = function(cid, p) p.crew = ((cid - 1) % 5) + 1; p.pk = S.pk.station end,
            on_leave = function(cid) A.lobby_disconnect(S.lobby, cid, S.t) end,
            on_input = function(cid, p, pkt)
                if pkt.t == "hello" or pkt.t == "pick_crew" or pkt.t == "ready" or pkt.t == "chat" or pkt.t == "quick_comm" then
                    local rep = A.lobby_handle_packet(S.lobby, cid, pkt, S.t)
                    eng.net.send_to(cid, eng.mp.pack(rep), true)
                    return
                end
                p.x = pkt.x or p.x; p.y = pkt.y or p.y; p.z = pkt.z or p.z
                p.yaw = pkt.yaw or p.yaw; p.pk = pkt.pk or p.pk
            end,
        })
    else
        S.mp_srv = nil
        S.mp_cli = eng.mp.create_client(eng, {
            on_welcome = function(id, seed)
                S.career.active_crew = ((id - 1) % 5) + 1
                S.solar = A.generate_solar_system(seed, S.data, 1)
                rebuild_holomap()
                eng.net.send("client", eng.mp.pack({ t = "hello", proto = A.PROTO_VERSION, checksum = S.mod_checksum }), true)
            end,
        })
        if S.mp_cli.url then S.mp_cli:connect() end
    end

    A.enter_stage("station")
    if S.corrupt_notice then say(eng.i18n.t("quips_corrupt"), 5.5) else say(eng.i18n.t("quips_boot"), 5.0) end
    eng.camera.set(S.px, S.py, S.pz, S.pitch, S.yaw, 0.0, S.pocket)
end

-- Rising-edge helper: WebAssembly `eng_web_inject_action` runs between rAF ticks before `eng_input_begin_frame` copies `prev_down = curr_down`.
local function act_pressed(a)
    local d = eng.input.down(a)
    local p = eng.input.pressed(a) or (d and not S.prev_down[a])
    if S.prev_down[a] == nil then S.prev_down[a] = false end
    return p
end

local function sync_prev_down()
    for k in pairs(S.prev_down) do
        S.prev_down[k] = eng.input.down(k)
    end
end

local function ui_pressed(k)
    return act_pressed("ui_" .. k)
end

local function ui_down(k)
    return eng.input.down("ui_" .. k)
end

local function handle_split_toggles()
    if act_pressed("toggle_split") then
        S.split_count = (S.split_count == 1) and 2 or 1
        eng.camera.set_split(S.split_count, (S.split_count == 2) and "vertical" or nil)
    elseif act_pressed("split_1") then S.split_count = 1; eng.camera.set_split(1)
    elseif act_pressed("split_2") then S.split_count = 2; eng.camera.set_split(2, "vertical")
    elseif act_pressed("split_4") then S.split_count = 4; eng.camera.set_split(4, "grid4") end
end

local function read_gamepad_axes()
    if not eng.input.player_move or not eng.input.player_look then return 0.0, 0.0, 0.0, 0.0 end
    if eng.input.player_has_gamepad and not eng.input.player_has_gamepad(1) then return 0.0, 0.0, 0.0, 0.0 end
    local mx, my = eng.input.player_move(1)
    local lx, ly = eng.input.player_look(1)
    return mx or 0.0, my or 0.0, lx or 0.0, ly or 0.0
end

local function mobile_look_delta(dt)
    local cfg = S.settings
    local ts = (cfg and cfg.touch_sens) or 1.0
    local inv = (cfg and cfg.invert_y) and -1.0 or 1.0
    local lx = (ui_down("look_r") and 1.0 or 0.0) - (ui_down("look_l") and 1.0 or 0.0)
    local ly = (ui_down("look_d") and 1.0 or 0.0) - (ui_down("look_u") and 1.0 or 0.0)
    local mul = ui_down("look_fast") and 2.35 or 1.0
    return lx * 115.0 * mul * ts * dt, ly * 78.0 * mul * ts * inv * dt
end

local function walk_fp(dt, speed)
    local cfg = S.settings
    local ms = (cfg and cfg.mouse_sens) or 1.0
    local ny, np, dx, dz = eng.camera.fps_steer(S.yaw, S.pitch, speed, dt, 0.22 * ms)
    local gmx, gmy, glx, gly = read_gamepad_axes()
    local inv = (cfg and cfg.invert_y) and -1.0 or 1.0
    local myaw, mpitch = mobile_look_delta(dt)
    S.yaw = ny - myaw - glx * 125.0 * dt
    local pitch_delta = (np - S.pitch) * inv - mpitch - gly * 85.0 * inv * dt
    S.pitch = eng.math.clamp(S.pitch + pitch_delta, -80.0, 80.0)
    if math.abs(gmx) > 0.12 or math.abs(gmy) > 0.12 then
        local rad = S.yaw * (math.pi / 180.0)
        dx = dx + (gmx * math.cos(rad) + gmy * math.sin(rad)) * speed * dt
        dz = dz + (-gmx * math.sin(rad) + gmy * math.cos(rad)) * speed * dt
        S.active_dev = "gamepad"
    end
    local nx, nz = eng.physics.slide_move(S.pocket, S.px, S.py - 0.85, S.pz, dx, dz, 0.40)
    S.px, S.pz = nx, nz
    eng.fun.record_position(S.fun, S.px, S.pz, 3.0)
end

-- 5-bit Web->Lua command bus over built-in p3_* slots (0 new engine actions; active when split_count < 3)
function A.dispatch_web_cmd(cmd)
    if cmd == 1 then
        S.ui_mode = (S.ui_mode == "paused") and "playing" or "paused"
        eng.input.set_mouse_lock(S.ui_mode == "playing")
    elseif cmd == 2 then
        S.ui_mode = "playing"
        S.debrief = nil
        eng.input.set_mouse_lock(true)
    elseif cmd == 3 then
        if S.arena and S.arena.active then A.build_arena_map() else A.retry_contract() end
    elseif cmd == 4 then
        if S.arena and S.arena.active then A.exit_arena() else A.abort_contract() end
    elseif cmd == 5 then
        local sl = S.career.slot or 1
        S.career = A.new_career(4242 + sl * 71, sl)
        A.save_career(S.career, sl)
        S.solar = A.generate_solar_system(S.career.system_seed, S.data, 1)
        S.selected_planet = 1; S.contract_phase = "NONE"; S.active_contract = nil
        S.jumpship_at_planet = false; S.dropship_landed = false; S.ui_mode = "playing"
        rebuild_holomap(); A.enter_stage("station")
        say(eng.i18n.t("quips_intro"), 6.0)
    elseif cmd == 6 then
        local pm = S.squad and S.squad[S.career.active_crew]
        if pm then
            pm.fire_mode = (pm.fire_mode == "alpha") and "chain" or "alpha"
            emit_sfx("ui", S.sfx and S.sfx.chime)
        end
    elseif cmd == 7 then
        S.settings.lang = (S.settings.lang == "en") and "de" or "en"
        A.save_settings(S.settings); A.apply_settings_live()
    elseif cmd == 8 then
        local order = { action = "mercenary", mercenary = "hardcore", hardcore = "action" }
        S.settings.difficulty = order[S.settings.difficulty] or "mercenary"
        A.save_settings(S.settings)
    elseif cmd == 9 then
        S.settings.reduced_motion = not S.settings.reduced_motion
        A.save_settings(S.settings); A.apply_settings_live()
    elseif cmd == 10 then
        S.settings.invert_y = not S.settings.invert_y
        A.save_settings(S.settings)
    elseif cmd == 11 then
        local q = { [240] = 360, [360] = 480, [480] = 240 }
        S.settings.pixel_height = q[S.settings.pixel_height] or 360
        A.save_settings(S.settings); A.apply_settings_live()
    elseif cmd == 12 then
        local nb = S.settings.brightness + 0.15
        S.settings.brightness = (nb > 1.46) and 0.70 or nb
        A.save_settings(S.settings); A.apply_settings_live()
    elseif cmd == 13 then
        local nt = S.settings.touch_sens + 0.25
        S.settings.touch_sens = (nt > 1.80) and 0.50 or nt
        A.save_settings(S.settings)
    elseif cmd == 14 then
        local next_sl = ((S.career.slot or 1) % 3) + 1
        S.career = A.load_career(4242 + next_sl * 71, next_sl)
        S.solar = A.generate_solar_system(S.career.system_seed, S.data, (S.career.systems_cleared or 0) + 1)
        S.selected_planet = 1; S.contract_phase = "NONE"; rebuild_holomap(); A.enter_stage("station")
    elseif cmd == 15 then
        A.reset_settings()
    elseif cmd == 16 then S.ui_mode = (S.ui_mode == "help") and "playing" or "help"
    elseif cmd == 17 then S.ui_mode = (S.ui_mode == "credits") and "playing" or "credits"
    elseif cmd == 18 then S.ui_mode = (S.ui_mode == "comms") and "playing" or "comms"
    elseif cmd == 19 then S.settings.assist_heat = not S.settings.assist_heat; A.save_settings(S.settings)
    elseif cmd == 20 then S.settings.assist_dmg = not S.settings.assist_dmg; A.save_settings(S.settings)
    elseif cmd == 21 then S.settings.muted = not S.settings.muted; A.save_settings(S.settings)
    elseif cmd == 22 then local _, m = A.service_repair_and_restock(S.career, S.squad, S.data, "armor"); A.save_career(S.career); say(m, 3.8)
    elseif cmd == 23 then local _, m = A.service_repair_and_restock(S.career, S.squad, S.data, "gyro"); A.save_career(S.career); say(m, 3.8)
    elseif cmd == 24 then local _, m = A.service_repair_and_restock(S.career, S.squad, S.data, "nuke_rack"); A.save_career(S.career); say(m, 3.8)
    elseif cmd == 25 then
        S.lobby_ready = not S.lobby_ready
        if S.mp_cli and S.mp_cli.connected then eng.net.send("client", eng.mp.pack({ t = "ready", val = S.lobby_ready }), true) end
    elseif cmd == 26 then
        S.settings.guided_on = not S.settings.guided_on; A.save_settings(S.settings)
    elseif cmd == 27 then S.ui_mode = (S.ui_mode == "settings") and "playing" or "settings"
    elseif cmd == 28 then
        if S.stage == "mech_cockpit" and S.squad then
            local pm = S.squad[S.career.active_crew]
            local tgt = S.enemies and S.enemies[S.target_idx]
            if not tgt or not tgt.alive then tgt = find_nearest_alive(S.enemies, pm.x, pm.z) end
            A.fire_mech_melee(pm, tgt, ZONES[S.target_zone_idx], S.pk.planet)
        end
    elseif cmd == 29 then
        if S.ui_mode == "playing" and not (S.mp_cli and S.mp_cli.connected) then S.ui_mode = "paused" end
    elseif cmd == 30 then
        S.quick_comm_idx = ((S.quick_comm_idx or 0) % #QUICK_COMMS) + 1
        local msg = S.data.crew[S.career.active_crew].callsign .. ": '" .. QUICK_COMMS[S.quick_comm_idx] .. "'"
        say(msg, 3.5)
        if S.mp_cli and S.mp_cli.connected then eng.net.send("client", eng.mp.pack({ t = "quick_comm", idx = S.quick_comm_idx }), true) end
    elseif cmd == 31 then
        S.pitch = 0.0
        local pm = S.squad and S.squad[S.career.active_crew]
        if pm then pm.arm_pitch = 0.0; pm.torso_yaw = 0.0 end
    elseif cmd == 32 then
        A.build_arena_map()
    elseif cmd == 33 then
        local c = A.arena_cfg()
        c.map_idx = (c.map_idx % #(S.data.arena_maps or { 1 })) + 1
    elseif cmd == 34 then
        local c = A.arena_cfg()
        c.crew_idx = (c.crew_idx % 5) + 1
    elseif cmd == 35 then
        local c = A.arena_cfg()
        c.squad_size = (c.squad_size == 1) and 3 or ((c.squad_size == 3) and 5 or 1)
    elseif cmd == 36 then
        local c = A.arena_cfg()
        c.bot_watch = not c.bot_watch
        if S.arena and S.arena.active then
            S.arena.bot_watch = c.bot_watch
            S.ext_cam = c.bot_watch
        end
    elseif cmd == 37 then
        if S.arena and S.arena.active then A.exit_arena() end
    elseif cmd >= 38 and cmd <= 41 then
        A.arena_cfg().map_idx = cmd - 37
    elseif cmd >= 42 and cmd <= 46 then
        A.arena_cfg().crew_idx = cmd - 41
    elseif cmd == 47 then A.arena_cfg().squad_size = 1
    elseif cmd == 48 then A.arena_cfg().squad_size = 3
    elseif cmd == 49 then A.arena_cfg().squad_size = 5
    elseif cmd == 50 then
        local c = A.arena_cfg()
        local nxt = { novice = "human", human = "ace", ace = "novice" }
        c.bot_skill = nxt[c.bot_skill or "human"] or "human"
        if S.arena and S.arena.active then S.arena.bot_skill = c.bot_skill end
    end
end

local function poll_web_cmd()
    if S.split_count >= 3 then return end
    local bits = (eng.input.down("p3_up") and 1 or 0)
        + (eng.input.down("p3_down") and 2 or 0)
        + (eng.input.down("p3_left") and 4 or 0)
        + (eng.input.down("p3_right") and 8 or 0)
        + (eng.input.down("p3_act") and 16 or 0)
        + (ui_down("cmd_hi") and 32 or 0)
    if bits > 0 and bits ~= S.prev_web_cmd then
        A.dispatch_web_cmd(bits)
    end
    S.prev_web_cmd = bits
end

local function zones_pct_csv(m)
    if not m then return "" end
    local out = {}
    for i = 1, #ZONES do
        local k = ZONES[i]
        local z = m.zones[k]
        local pct = z.lost and "XX" or tostring(math.max(0, math.floor((z.a / math.max(1, z.max_a)) * 100 + 0.5)))
        out[i] = k .. ":" .. pct
    end
    return table.concat(out, ",")
end

local function clean_pipe(s)
    return (tostring(s or ""):gsub("|", "/"):gsub("\n", " "))
end

local function emit_ui_telemetry()
    local crew = S.data.crew[S.career.active_crew]
    local pl = S.solar.planets[S.selected_planet]
    local pm = S.squad and S.squad[S.career.active_crew]
    local tgt = S.enemies and S.enemies[S.target_idx]
    if tgt and not tgt.alive then tgt = nil end
    local thr_pct = pm and math.floor((THROTTLE_FRACS[pm.throttle_step] or 0) * 100) or 0
    local obj_key = A.get_current_objective()
    local cfg = S.settings or A.default_settings()
    local ar = S.arena
    local ar_on = ar and ar.active
    local acfg = A.arena_cfg()
    local settings_csv = table.concat({
        cfg.lang, cfg.difficulty, tostring(cfg.pixel_height), string.format("%.2f", cfg.brightness),
        cfg.reduced_motion and "1" or "0", cfg.invert_y and "1" or "0", string.format("%.2f", cfg.touch_sens),
        cfg.assist_heat and "1" or "0", cfg.assist_dmg and "1" or "0", cfg.muted and "1" or "0", tostring(S.career.slot or 1),
    }, ",")
    local deb_csv = ""
    if S.debrief then
        deb_csv = table.concat({
            tostring(S.debrief.gross), tostring(S.debrief.fine), tostring(S.debrief.net),
            tostring(S.debrief.kills), tostring(S.debrief.limbs), tostring(S.debrief.nukes),
            S.debrief.system_cleared and "1" or "0",
        }, ",")
    end
    local world_lbl = ar_on and ("ARENA: " .. (ar.map_name or "CAULDRON") .. " [W" .. ar.wave .. "/" .. ar.max_waves .. "]")
        or (pl.name .. " (" .. pl.biome.label .. ")")
    local fields = {
        S.stage,
        crew.callsign,
        tostring(S.career.cbills),
        clean_pipe(world_lbl),
        ar_on and ("ARENA_W" .. tostring(ar.wave)) or S.contract_phase,
        tostring(thr_pct),
        tostring(pm and math.floor(pm.leg_yaw + 0.5) or 0),
        tostring(pm and math.floor(pm.torso_yaw + 0.5) or 0),
        tostring(pm and math.floor(pm.heat + 0.5) or 0),
        (pm and pm.override) and "1" or "0",
        (pm and pm.shutdown_t > 0.0) and "1" or "0",
        (pm and pm.in_water) and "1" or "0",
        tostring(pm and pm.nukes or 0),
        tostring(pm and pm.startup_stage or 0),
        S.ext_cam and "1" or "0",
        tgt and tgt.callsign or "NONE",
        ZONES[S.target_zone_idx or 2] or "CT",
        zones_pct_csv(tgt),
        clean_pipe(S.act_pri),
        clean_pipe(S.act_sub),
        tostring(math.floor(S.yaw + 0.5)),
        tostring(math.floor(S.pitch + 0.5)),
        string.format("%.1f,%.1f", S.px, S.pz),
    }
    local payload = table.concat(fields, "|")
    if payload ~= S.last_ui_telemetry then
        S.last_ui_telemetry = payload
        eng.log.info("@JENS_UI|" .. payload)
    end
    -- Separate <256B packets for Phase 3 telemetry (eng_log_entry_t.message is 256 bytes)
    local payload2 = table.concat({
        zones_pct_csv(pm),
        obj_key or "obj_accept",
        S.ui_mode or "playing",
        pm and pm.fire_mode or "alpha",
        (S.saving_t or 0) > 0 and "1" or "0",
        settings_csv,
        deb_csv,
        S.fail_reason or "",
        S.active_dev or "kbm",
        clean_pipe(S.career.commendations or ""),
    }, "|")
    if payload2 ~= S.last_ui_telemetry2 then
        S.last_ui_telemetry2 = payload2
        eng.log.info("@JENS_UI2|" .. payload2)
    end
    local foes_n = 0
    if ar_on then
        for i = 1, #(S.enemies or {}) do if S.enemies[i].alive then foes_n = foes_n + 1 end end
        foes_n = foes_n + #(ar.reinforce_q or {})
    end
    local arena_csv = table.concat({
        ar_on and "1" or "0",
        tostring(ar_on and ar.map_idx or acfg.map_idx),
        tostring(ar_on and ar.wave or 0),
        tostring(ar_on and ar.max_waves or #(S.data.arena_waves or {})),
        tostring(foes_n),
        tostring(ar_on and ar.squad_size or acfg.squad_size),
        (ar_on and ar.bot_watch or acfg.bot_watch) and "1" or "0",
        tostring(ar_on and ar.bot_skill or acfg.bot_skill),
        tostring(ar_on and (ar.score or 0) or 0),
        tostring(ar_on and (ar.prize or 0) or 0),
        tostring(acfg.crew_idx or 1),
    }, ",")
    local payload3 = table.concat({
        tostring(pm and math.floor((pm.jet_fuel or 100.0) + 0.5) or 100),
        tostring(pm and (pm.coolant or 0) or 0),
        S.nuke_type or "fission",
        ((S.last_hit_t or 0.0) > 0.05) and tostring(S.last_hit_ang or 0) or "",
        S.ecm_jammed and "1" or "0",
        tostring(A.count_live_pylons()),
        string.format("%.1f", S.wind_x or 0.0),
        arena_csv,
    }, "|")
    if payload3 ~= S.last_ui_telemetry3 then
        S.last_ui_telemetry3 = payload3
        eng.log.info("@JENS_UI3|" .. payload3)
    end
    local radar = (S.stage == "mech_cockpit" or S.stage == "planet_eva") and A.build_radar_csv(pm) or ""
    if radar ~= S.last_ui_radar then
        S.last_ui_radar = radar
        eng.log.info("@JENS_RADAR|" .. radar)
    end
    local msg = (S.comms_t > 0.0 and S.comms_msg) and clean_pipe(S.comms_msg) or clean_pipe(S.prompt)
    if msg ~= S.last_ui_msg then
        S.last_ui_msg = msg
        eng.log.info("@JENS_MSG|" .. msg)
    end
end

function update(dt)
    S.t = S.t + dt
    if S.comms_t > 0.0 then S.comms_t = math.max(0.0, S.comms_t - dt) end
    if (S.saving_t or 0.0) > 0.0 then S.saving_t = math.max(0.0, S.saving_t - dt) end
    if (S.nuke_shake_t or 0.0) > 0.0 then S.nuke_shake_t = math.max(0.0, S.nuke_shake_t - dt) end
    S.prompt = ""
    S.act_pri = ""
    S.act_sub = ""

    if S.mp_srv then S.mp_srv:step(dt); return end
    if S.mp_cli then
        S.mp_cli:step(dt, { x = S.px, y = S.py, z = S.pz, yaw = S.yaw, pk = S.pocket })
    end

    -- Track active input device & auto-pause single-player on active gamepad disconnect
    if eng.xr and eng.xr.is_active and eng.xr.is_active() then
        S.active_dev = "xr"
    elseif ui_down("deck_active") then
        S.active_dev = "touch"
    end
    if eng.input.gamepad_count then
        local gpc = eng.input.gamepad_count()
        if S.prev_gp_count > 0 and gpc == 0 and S.ui_mode == "playing" and not (S.mp_cli and S.mp_cli.connected) then
            S.ui_mode = "paused"
            say(eng.i18n.t("quips_gp_disc"), 5.0)
        end
        S.prev_gp_count = gpc
    end

    poll_web_cmd()
    if act_pressed("_unlock_mouse") and not ui_down("deck_active") then
        S.ui_mode = (S.ui_mode == "playing") and "paused" or "playing"
    end

    if ui_pressed("demo_combat") then
        S.ui_mode = "playing"
        S.selected_planet = 1; S.career.active_crew = 2; S.dropship_landed = true
        A.build_planet_surface(S.solar.planets[1]); A.enter_stage("mech_cockpit")
        for k = 1, #S.squad do S.squad[k].startup_stage = 3 end
        local dm = S.squad[2]; dm.x, dm.z, dm.torso_yaw = -14.0, -90.0, 14.0
        dm.throttle_step = 2; dm.heat = 18.0; S.target_zone_idx = 6
        A.update_planet_streaming(dm.x, dm.z)
        A.apply_zone_damage(S.enemies[1], "LA", 90.0); A.apply_zone_damage(S.enemies[1], "RA", 20.0)
        A.detonate_mini_nuke(S.voxels[1].x, S.voxels[1].z, S.pk.planet)
        A.fire_mech_nuke(dm, -8.0, -120.0, S.pk.planet); dm.nuke_cd = 0.0; A.fire_mech_primary(dm, S.enemies[1], "RA", S.pk.planet)
    end

    -- Non-playing overlay modes (Pause / Failure / Debrief / Arena Win/Fail / Settings / Help / Credits / Comms)
    if S.ui_mode ~= "playing" then
        if act_pressed("up") then S.menu_cursor = math.max(1, (S.menu_cursor or 1) - 1) end
        if act_pressed("down") then S.menu_cursor = math.min(5, (S.menu_cursor or 1) + 1) end
        if S.ui_mode == "failed" then
            if act_pressed("interact") or act_pressed("fire") then A.retry_contract()
            elseif act_pressed("jump") then A.abort_contract() end
        elseif S.ui_mode == "arena_win" or S.ui_mode == "arena_fail" then
            if act_pressed("interact") or act_pressed("fire") then A.build_arena_map()
            elseif act_pressed("jump") then
                local c = A.arena_cfg()
                c.map_idx = (c.map_idx % #(S.data.arena_maps or { 1 })) + 1
                A.build_arena_map()
            elseif act_pressed("switch_crew") then A.exit_arena() end
        elseif S.ui_mode == "debrief" then
            if act_pressed("interact") or act_pressed("fire") or act_pressed("jump") then S.ui_mode = "playing"; S.debrief = nil end
        elseif S.ui_mode == "paused" then
            if act_pressed("interact") or act_pressed("fire") then S.ui_mode = "playing"; eng.input.set_mouse_lock(true) end
        end
        emit_ui_telemetry()
        sync_prev_down()
        return
    end

    S.stage_t = S.stage_t + dt
    handle_split_toggles()

    -- Animate orbital setpieces (spinning K-F ring, mines, patrolling freighters, debris), bar fans, orrery & beams!
    local rm_anim = S.settings and S.settings.reduced_motion
    if S.orb_kf_ring then
        eng.scene.set_rot_deg(S.orb_kf_ring, 0.0, 0.0, rm_anim and 0.0 or (S.t * 14.0))
    end
    for i = 1, #(S.orb_mines or {}) do
        local m = S.orb_mines[i]
        if m.alive then eng.scene.set_rot_deg(m.ent, 0.0, 0.0, S.t * 22.0 + i * 35.0) end
    end
    for i = 1, #(S.orb_freighters or {}) do
        local fr = S.orb_freighters[i]
        fr.z = fr.z + fr.vz * dt
        if fr.z < 12.0 then fr.z = 200.0 elseif fr.z > 200.0 then fr.z = 12.0 end
        eng.scene.set_pos(fr.ent, fr.x, fr.y, fr.z)
    end
    for i = 1, #S.orb_debris do
        local d = S.orb_debris[i]
        if d.alive ~= false then eng.scene.set_rot_deg(d.ent, S.t * 18.0 + i * 20.0, S.t * 25.0, 0.0) end
    end
    for i = 1, #(S.bar_fans or {}) do
        eng.scene.set_rot_deg(S.bar_fans[i], 0.0, S.t * 145.0 * ((i == 1) and 1.0 or -1.0), 0.0)
    end
    if S.orrery_ent then
        eng.scene.set_rot_deg(S.orrery_ent, math.sin(S.t * 0.5) * 14.0, S.t * 22.0, math.cos(S.t * 0.4) * 10.0)
    end
    if S.js_kf_rings then
        eng.scene.set_rot_deg(S.js_kf_rings, rm_anim and 0.0 or (math.sin(S.t * 0.9) * 8.0), rm_anim and 0.0 or (S.t * 32.0), 0.0)
    end
    for i = #S.flashes, 1, -1 do
        S.flashes[i].t = S.flashes[i].t - dt
        if S.flashes[i].t <= 0.0 then table.remove(S.flashes, i) end
    end
    A.step_projectiles(dt)

    local use = act_pressed("interact")
    local tab = act_pressed("switch_crew")
    local fire = act_pressed("fire")
    local nuke_btn = act_pressed("jump")
    local sub_btn = nuke_btn
    local cam_btn = act_pressed("toggle_cam")

    if S.stage == "station" then
        walk_fp(dt, 5.5)
        step_station_npcs(dt)
        if tab then
            S.career.active_crew = (S.career.active_crew % 5) + 1
            sync_station_crew()
            say("Selected CoreUnit Pilot: " .. S.data.crew[S.career.active_crew].name .. " (" .. S.data.crew[S.career.active_crew].callsign .. ")", 3.0)
        end
        if eng.math.dist3(S.px, 0, S.pz, 0.0, 0, -5.8) < 3.4 then
            local pl = S.solar.planets[S.selected_planet]
            if S.contract_phase == "READY_PAYOUT" then
                S.prompt = "[E] Collect Payout from Contact"
                S.act_pri = "COLLECT PAYOUT"
                if use then
                    local net, fine = A.settle_payout(S.career, pl.contract.payout, S.collateral_cbills)
                    local all_done = true
                    for pi = 1, #S.solar.planets do
                        if not S.solar.planets[pi].contract.done then all_done = false; break end
                    end
                    S.debrief = {
                        gross = pl.contract.payout, fine = fine, net = net,
                        kills = S.mission_stats and S.mission_stats.kills or 0,
                        limbs = S.mission_stats and S.mission_stats.limbs or 0,
                        nukes = S.mission_stats and S.mission_stats.nukes or 0,
                        system_cleared = all_done,
                    }
                    A.save_career(S.career)
                    S.contract_phase = "NONE"
                    S.active_contract = nil
                    emit_sfx("payout", S.sfx and S.sfx.chime, 0, 1.5, -5.8, S.pk.station)
                    if all_done then
                        say(eng.i18n.t("quips_sys_clear"), 6.0)
                    else
                        say("Paid " .. A.format_num(net, S.settings.lang) .. " C-Bills (Crater Fine: -" .. A.format_num(fine, S.settings.lang) .. ")! " .. eng.i18n.t("quips_payout"), 5.5)
                    end
                end
            else
                S.prompt = "[E] Accept Contract: " .. pl.contract.title .. " | [Space] Next Planet"
                S.act_pri = "ACCEPT CONTRACT"
                S.act_sub = "NEXT PLANET"
                if sub_btn then S.selected_planet = (S.selected_planet % #S.solar.planets) + 1; sync_station_crew() end
                if use then
                    S.active_contract = pl.contract
                    S.contract_phase = "BRIEFED"
                    emit_sfx("chime", S.sfx and S.sfx.chime, 0, 1.5, -5.8, S.pk.station)
                    say(eng.i18n.t("quips_contract"), 4.5)
                end
            end
        elseif eng.math.dist3(S.px, 0, S.pz, -7.2, 0, -4.0) < 3.2 then
            S.prompt = "[E] Refit Mechs, Upgrade Sinks & Restock Nukes (8k) | [Space] New Star System"
            S.act_pri = "REFIT 8K"
            S.act_sub = "NEW SYSTEM"
            if use then
                local _, msg = A.service_repair_and_restock(S.career, S.squad, S.data)
                A.save_career(S.career)
                say(msg, 4.0)
            elseif sub_btn then
                S.career.system_seed = S.career.system_seed + 137
                S.career.systems_cleared = S.career.systems_cleared + 1
                A.check_commendations(S.career)
                S.solar = A.generate_solar_system(S.career.system_seed, S.data, S.career.systems_cleared + 1)
                S.selected_planet = 1
                rebuild_holomap()
                A.save_career(S.career)
                say("Charted new system: " .. S.solar.name .. " (" .. #S.solar.planets .. " worlds)!", 4.5)
            end
        elseif eng.math.dist3(S.px, 0, S.pz, 9.2, 0, 0.0) < 3.0 then
            S.prompt = "[E] Board CoreUnit Orbital Shuttle"
            S.act_pri = "BOARD SHUTTLE"
            if use then S.shuttle_dock = "station"; A.enter_stage("shuttle_walk") end
        elseif eng.math.dist3(S.px, 0, S.pz, -9.4, 0, -7.8) < 3.0 then
            local ac = A.arena_cfg()
            local am = S.data.arena_maps[ac.map_idx] or S.data.arena_maps[1]
            S.prompt = "[E] Combat Sim Arena: " .. am.name .. " (" .. ac.squad_size .. " Mechs) | [Space] Next Map"
            S.act_pri = "LAUNCH ARENA"
            S.act_sub = "NEXT MAP"
            if sub_btn then ac.map_idx = (ac.map_idx % #S.data.arena_maps) + 1 end
            if use then ac.crew_idx = S.career.active_crew; A.build_arena_map() end
        end

    elseif S.stage == "shuttle_walk" then
        walk_fp(dt, 4.6)
        if eng.math.dist3(S.px, 0, S.pz, 0.0, 0, -3.4) < 2.2 then
            S.prompt = "[E] Sit at Shuttle Helm & Launch"
            S.act_pri = "LAUNCH SHUTTLE"
            if use then A.enter_stage("shuttle_fly") end
        elseif S.pz >= 3.0 then
            S.prompt = "[E] Disembark Shuttle Ramp"
            S.act_pri = "DISEMBARK"
            if use then
                A.enter_stage((S.shuttle_dock == "station") and "station" or "jumpship")
            end
        end

    elseif S.stage == "shuttle_fly" then
        local mdx, mdy = eng.input.mouse_delta()
        local gmx, _, glx, gly = read_gamepad_axes()
        local inv = (S.settings and S.settings.invert_y) and -1.0 or 1.0
        local myaw, mpitch = mobile_look_delta(dt)
        S.yaw = eng.math.clamp(S.yaw - mdx * 0.14 - myaw * 0.65 - glx * 45.0 * dt, -32.0, 32.0)
        S.pitch = eng.math.clamp(S.pitch - mdy * 0.14 * inv - mpitch * 0.65 - gly * 35.0 * inv * dt, -20.0, 20.0)
        local fwd = eng.input.down("up") and 1.0 or (eng.input.down("down") and -0.4 or 0.55)
        local turn = eng.math.clamp((eng.input.down("right") and 1.0 or 0.0) - (eng.input.down("left") and 1.0 or 0.0) + gmx, -1.0, 1.0)
        A.step_orbital_gauntlet(dt, fwd, turn, eng.input.down("jump"), fire or eng.input.down("fire"), use)

    elseif S.stage == "jumpship" then
        walk_fp(dt, 11.5)
        local z = A.get_jumpship_zone(S.px, S.pz)
        if z ~= S.js_zone then
            S.js_zone = z
            A.sync_jumpship_visuals(A.get_jumpship_cluster(z))
            apply_stage_lighting("jumpship")
        end
        -- Subtle shallow-water wade dip & one-shot banter inside the recessed Industrial Hydro-Pool!
        local in_pool = (z == "leisure_pool" and S.px >= 17.2 and S.px <= 27.8 and S.pz >= 5.1 and S.pz <= 10.9)
        S.py = in_pool and 1.38 or 1.65
        if in_pool and not S.js_pool_quipped then
            S.js_pool_quipped = true
            emit_sfx("chime", S.sfx and S.sfx.chime, S.px, 1.2, S.pz, S.pk.jumpship)
            say(eng.i18n.t("quips_pool"), 3.8)
        end

        if eng.math.dist3(S.px, 0, S.pz, -7.2, 0, 13.0) < 3.6 then
            local pl = S.solar.planets[S.selected_planet]
            S.prompt = "[Tab] Cycle Planet (" .. pl.name .. " - " .. pl.biome.label .. ") | [E] Pull Parody Hyper-Jump Lever"
            S.act_pri = "HYPER-JUMP"
            S.act_sub = "NEXT PLANET"
            if tab or sub_btn then S.selected_planet = (S.selected_planet % #S.solar.planets) + 1 end
            if use then
                S.jumpship_at_planet = not S.jumpship_at_planet
                S.planet_needs_build = S.jumpship_at_planet
                if S.js_obs_planet then
                    local pcol = (S.jumpship_at_planet and pl and pl.biome.ground) or { 0.88, 0.64, 0.34, 1.0 }
                    eng.scene.set_mesh(S.js_obs_planet, S.meshes.sph,
                        { color = pcol, emissive = { pcol[1] * 0.25, pcol[2] * 0.22, pcol[3] * 0.16 }, roughness = 0.68 })
                end
                if S.js_ds_beacon and S.meshes.js_ds_collar_g and S.js_mats then
                    eng.scene.set_mesh(S.js_ds_beacon, S.meshes.js_ds_collar_g, S.jumpship_at_planet and S.js_mats.em or S.js_mats.amb)
                end
                emit_sfx("boom", S.sfx and S.sfx.boom, 0, 2.0, 13.0, S.pk.jumpship)
                say(S.jumpship_at_planet and (eng.i18n.t("quips_jump") .. " -> " .. pl.name) or "Hyper-Jumped back to Space Station orbit!", 4.5)
            end
        elseif eng.math.dist3(S.px, 0, S.pz, 0.0, 0, 33.0) < 4.0 then
            S.prompt = "[E] Board CoreUnit Orbital Shuttle"
            S.act_pri = "BOARD SHUTTLE"
            if use then S.shuttle_dock = "jumpship"; A.enter_stage("shuttle_walk") end
        elseif eng.math.dist3(S.px, 0, S.pz, 0.0, 0, -34.0) < 4.8 then
            S.prompt = "[E] Walk Up Loading Ramp -> Board Union Dropship"
            S.act_pri = "BOARD DROPSHIP"
            if use then A.enter_stage("dropship_walk") end
        elseif eng.math.dist3(S.px, 0, S.pz, 9.2, 0, -1.6) < 3.8 then
            S.prompt = "[E] BLOODMAKER Heavy Mech Bay Refit & Nuke Restock (8,000 C-Bills)"
            S.act_pri = "REFIT 8K"
            if use then
                local _, msg = A.service_repair_and_restock(S.career, S.squad, S.data)
                A.save_career(S.career)
                say(msg, 3.8)
            end
        elseif eng.math.dist3(S.px, 0, S.pz, -20.8, 0, 17.5) < 4.2 then
            local pl = S.solar.planets[S.selected_planet]
            S.prompt = "[E] Scan Panoramic Orbital Vista (" .. pl.name .. ")"
            S.act_pri = "SCAN VISTA"
            if use then emit_sfx("chime", S.sfx and S.sfx.chime, -21.0, 2.0, 17.5, S.pk.jumpship); say(eng.i18n.t("quips_obs"), 4.0) end
        elseif eng.math.dist3(S.px, 0, S.pz, -20.2, 0, -24.5) < 3.8 then
            S.prompt = "[E] Pull MERC-MUNCH Reactor Espresso"
            S.act_pri = "ESPRESSO"
            if use then emit_sfx("chime", S.sfx and S.sfx.chime, -20.2, 1.5, -24.5, S.pk.jumpship); say(eng.i18n.t("quips_cantina"), 4.0) end
        elseif eng.math.dist3(S.px, 0, S.pz, 31.2, 0, 14.5) < 3.8 then
            S.prompt = "[E] Spin Heavy Metal Jukebox"
            S.act_pri = "JUKEBOX"
            if use then
                S.juke_track = ((S.juke_track or 0) % 3) + 1
                emit_sfx("jukebox", S.sfx and S.sfx.chime, 31.2, 1.8, 14.5, S.pk.jumpship, tostring(S.juke_track))
                say(eng.i18n.t("quips_jukebox") .. " [TRACK " .. tostring(S.juke_track) .. "/3]", 4.0)
            end
        elseif eng.math.dist3(S.px, 0, S.pz, 31.2, 0, 18.6) < 3.4 then
            local ac = A.arena_cfg()
            local am = S.data.arena_maps[ac.map_idx] or S.data.arena_maps[1]
            S.prompt = "[E] Combat Sim Arena: " .. am.name .. " (" .. ac.squad_size .. " Mechs) | [Space] Next Map"
            S.act_pri = "LAUNCH ARENA"
            S.act_sub = "NEXT MAP"
            if sub_btn then ac.map_idx = (ac.map_idx % #S.data.arena_maps) + 1 end
            if use then ac.crew_idx = S.career.active_crew; A.build_arena_map() end
        elseif in_pool then
            S.prompt = "[E] 0.8G Hydro-Pool Cannonball Splash!"
            S.act_pri = "SPLASH!"
            if use then emit_sfx("chime", S.sfx and S.sfx.chime, S.px, 1.2, S.pz, S.pk.jumpship); say(eng.i18n.t("quips_pool"), 3.8) end
        elseif eng.math.dist3(S.px, 0, S.pz, 0.0, 0, -78.5) < 4.6 then
            S.prompt = "[E] Inspect Kearny-Fuchida Hyper-Drive Core"
            S.act_pri = "CHECK K-F DRIVE"
            if use then emit_sfx("chime", S.sfx and S.sfx.chime, 0.0, 4.0, -82.0, S.pk.jumpship); say(eng.i18n.t("quips_kf_engine"), 4.2) end
        elseif z == "quarters" then
            for i = 1, #JS_PILOT_CABINS do
                local cb = JS_PILOT_CABINS[i]
                if eng.math.dist3(S.px, 0, S.pz, -27.5, 0, cb.cz) < 3.6 then
                    local cr = S.data.crew[cb.id]
                    S.prompt = "[E] Pilot Cabin: Select " .. cr.callsign .. " (" .. cr.name .. ")"
                    S.act_pri = "PILOT " .. cr.callsign
                    if use then
                        S.career.active_crew = cb.id
                        S.js_cluster = nil
                        A.sync_jumpship_visuals(A.get_jumpship_cluster(z))
                        emit_sfx("chime", S.sfx and S.sfx.chime, S.px, 1.6, S.pz, S.pk.jumpship)
                        say(eng.i18n.t(cb.quip), 4.0)
                    end
                    break
                end
            end
        elseif z == "mech_bay" then
            for i = 1, #JS_MECH_BAY_SLOTS do
                local sl = JS_MECH_BAY_SLOTS[i]
                if eng.math.dist3(S.px, 0, S.pz, sl.px, 0, sl.pz) < 3.0 then
                    local cr = S.data.crew[sl.id]
                    S.prompt = "[E] Assign Active Mech: " .. cr.callsign .. " (" .. cr.chassis .. ")"
                    S.act_pri = "SELECT " .. cr.callsign
                    if use then
                        S.career.active_crew = sl.id
                        S.js_cluster = nil
                        A.sync_jumpship_visuals(A.get_jumpship_cluster(z))
                        emit_sfx("chime", S.sfx and S.sfx.chime, sl.px, 1.5, sl.pz, S.pk.jumpship)
                        say("Active CoreUnit Mech set to " .. cr.callsign .. " — walk straight aft to board the Union Dropship!", 3.8)
                    end
                    break
                end
            end
        end
        if S.prompt == "" then
            for i = 1, #(S.js_npcs or {}) do
                local npc = S.js_npcs[i]
                if eng.math.dist3(S.px, 0, S.pz, npc.x, 0, npc.z) < 3.2 then
                    local cr = S.data.crew[npc.id]
                    S.prompt = "[E] Talk to Off-Duty Pilot " .. cr.callsign
                    S.act_pri = "TALK " .. cr.callsign
                    if use then say(cr.callsign .. ": " .. eng.i18n.t("quips_js_crew"), 3.8) end
                    break
                end
            end
        end

    elseif S.stage == "dropship_walk" then
        walk_fp(dt, 8.5)
        -- Smoothly elevate eye height up the central steel ramp onto the y=3.0m Upper Re-Entry Command Bridge!
        local deck_y = 0.0
        if S.pz <= -12.2 and math.abs(S.px) <= 6.5 then
            deck_y = 3.0
        elseif S.pz < -6.2 and S.pz > -12.2 and math.abs(S.px) <= 3.8 then
            deck_y = ((-6.2 - S.pz) / 6.0) * 3.0
        end
        S.py = deck_y + 1.65
        if eng.math.dist3(S.px, 0, S.pz, 0.0, 0, -14.6) < 3.6 then
            S.prompt = S.dropship_landed and "[E] Dropship Bridge: Lift Off to Jumpship Orbit" or "[E] Dropship Bridge: Drop to Planet Surface"
            S.act_pri = S.dropship_landed and "LIFT OFF" or "LAUNCH DROP"
            if use then A.enter_stage("dropship_fly") end
        elseif eng.math.dist3(S.px, 0, S.pz, 10.8, 0, 14.6) < 5.2 then
            S.prompt = "[E] Inspect Dropship Aft Fusion Engine Core"
            S.act_pri = "CHECK FUSION"
            if use then emit_sfx("chime", S.sfx and S.sfx.chime, 10.8, 3.0, 14.6, S.pk.dropship); say(eng.i18n.t("quips_ds_engine"), 4.0) end
        elseif (not S.dropship_landed) and S.pz >= 13.5 then
            S.prompt = "[E] Return to CoreUnit Jumpship Hangar"
            S.act_pri = "EXIT TO JUMPSHIP"
            if use then A.enter_stage("jumpship") end
        else
            for i = 1, #S.gantry_spots do
                local gs = S.gantry_spots[i]
                if eng.math.dist3(S.px, 0, S.pz, gs.x, 0, gs.z) < 3.2 then
                    local cr = S.data.crew[i]
                    S.prompt = "[E] Climb Gantry into " .. gs.callsign .. " (" .. cr.chassis .. " | GRP1:Arms GRP2:Nukes)"
                    S.act_pri = "CLIMB INTO " .. gs.callsign
                    if use then
                        S.career.active_crew = i
                        if not S.dropship_landed then
                            say("Land the Dropship from the Upper Bridge before deploying Mechs!", 3.5)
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
        local mdx, mdy = eng.input.mouse_delta()
        local gmx, _, glx, gly = read_gamepad_axes()
        local inv = (S.settings and S.settings.invert_y) and -1.0 or 1.0
        local myaw, mpitch = mobile_look_delta(dt)
        S.yaw = eng.math.clamp(S.yaw - mdx * 0.14 - myaw * 0.65 - glx * 45.0 * dt, -28.0, 28.0)
        S.pitch = eng.math.clamp(S.pitch - mdy * 0.14 * inv - mpitch * 0.65 - gly * 35.0 * inv * dt, -22.0, 14.0)
        local turn = eng.math.clamp((eng.input.down("right") and 1.0 or 0.0) - (eng.input.down("left") and 1.0 or 0.0) + gmx, -1.0, 1.0)
        A.step_dropship_flight(dt, turn, eng.input.down("jump") or eng.input.down("up"), fire or eng.input.down("fire"), use)
        A.update_planet_streaming(S.ds_x or 0.0, S.ds_z or 56.0)

    elseif S.stage == "mech_cockpit" then
        local pm = S.squad[S.career.active_crew]
        local pl = S.solar.planets[S.selected_planet]
        if ui_pressed("cam") then S.ext_cam = not S.ext_cam end
        if S.cp_last_sw ~= pm.startup_stage and S.cp_sw_ents and S.cp_sw_leds then
            S.cp_last_sw = pm.startup_stage
            for k = 1, 3 do
                local on = pm.startup_stage >= k
                if S.cp_sw_ents[k] then eng.scene.set_rot_deg(S.cp_sw_ents[k], on and -38.0 or 32.0, 0.0, 0.0) end
                if S.cp_sw_leds[k] then
                    eng.scene.set_mesh(S.cp_sw_leds[k], S.meshes.sph, on
                        and { color = { 0.24, 1.0, 0.65, 1.0 }, emissive = { 0.35, 2.0, 1.15 }, roughness = 0.10 }
                        or  { color = { 1.0, 0.22, 0.16, 1.0 }, emissive = { 1.8, 0.24, 0.16 }, roughness = 0.12 })
                end
            end
        end
        if pm.startup_stage < 3 then
            local sw_labels = { "1. IGNITE REACTOR", "2. SPIN UP GYRO", "3. ARM WEAPONS" }
            S.prompt = "[E] Mech Startup (" .. pm.startup_stage .. "/3): Reactor -> Gyro -> Weapons"
            S.act_pri = sw_labels[pm.startup_stage + 1]
            if use then
                pm.startup_stage = pm.startup_stage + 1
                if pm.startup_stage >= 3 then
                    for k = 1, #S.squad do S.squad[k].startup_stage = 3 end
                end
                emit_sfx("startup", S.sfx and S.sfx.chime, 0, 1.5, 0, S.pk.cockpit)
                local sk = { "quips_startup_1", "quips_startup_2", "quips_startup_3" }
                say(eng.i18n.t(sk[pm.startup_stage]), 3.0)
            end
        elseif S.arena and S.arena.active and S.arena.bot_watch then
            -- Live AI-vs-AI Arena Spectator Mode (Tab cycles watched live CoreUnit Mech, C toggles 3rd-person/Cockpit, E takes manual control!)
            if cam_btn then S.ext_cam = not S.ext_cam end
            if tab or ui_pressed("next_tgt") then
                for step = 1, 5 do
                    local cand = ((S.career.active_crew - 1 + step) % 5) + 1
                    if S.squad[cand] and S.squad[cand].alive then
                        S.career.active_crew = cand
                        sync_active_cockpit()
                        break
                    end
                end
            end
            S.prompt = "[E] Take Manual Control | [Tab] Next CoreUnit Mech | [C] Toggle Cam | BOT: " .. string.upper(S.arena.bot_skill or "human")
            S.act_pri = "TAKE CONTROL"
            if use then S.arena.bot_watch = false; A.arena_cfg().bot_watch = false; S.ext_cam = false; eng.input.set_mouse_lock(true) end
            A.step_arena_sim(dt, false)
            eng.portal.sync_kinematics(dt)
        else
            -- Direct Mobile Deck Throttle Rail detents, Squad Order, Jump-Jets, Lateral Dash, Coolant Flush & Warhead Toggle!
            local ar_on = S.arena and S.arena.active
            if ui_pressed("th_m1") then pm.throttle_step = -1 end
            if ui_pressed("th_0")  then pm.throttle_step = 0 end
            if ui_pressed("th_1")  then pm.throttle_step = 1 end
            if ui_pressed("th_2")  then pm.throttle_step = 2 end
            if ui_pressed("th_3")  then pm.throttle_step = 3 end
            if ui_pressed("order") or (S.split_count < 2 and act_pressed("p2_up")) then
                A.cycle_squad_order()
            end
            local want_cool = ui_pressed("coolant") or (S.split_count < 2 and (act_pressed("p2_down") or (eng.input.player_pressed and eng.input.player_pressed(4, "act"))))
            if want_cool and A.use_coolant_flush(pm) then
                if S.fx_cp_mist then eng.particles.burst(S.fx_cp_mist, 6) end
                emit_sfx("chime", S.sfx and S.sfx.chime, 0, 1.5, 0, S.pk.cockpit)
                say(eng.i18n.t("quips_coolant"), 3.2)
            end
            local want_wh = ui_pressed("warhead") or (S.split_count < 2 and (act_pressed("p2_right") or (eng.input.player_pressed and eng.input.player_pressed(4, "down"))))
            if want_wh then
                A.toggle_nuke_warhead()
                emit_sfx("ui", S.sfx and S.sfx.chime, 0, 1.5, 0, S.pk.cockpit)
            end
            S.act_sub = "ORD:" .. string.upper(S.squad_order or "escort")

            local dash_dir = 0
            if act_pressed("left") then
                if (S.t - (S.tap_l_t or -9.0)) <= 0.28 then dash_dir = -1 end
                S.tap_l_t = S.t
            elseif act_pressed("right") then
                if (S.t - (S.tap_r_t or -9.0)) <= 0.28 then dash_dir = 1 end
                S.tap_r_t = S.t
            end
            if ui_pressed("dash_l") then dash_dir = -1 elseif ui_pressed("dash_r") then dash_dir = 1 end
            local want_jet = ui_down("jet") or (S.split_count < 2 and eng.input.down("p2_left"))

            local cfg = S.settings
            local ms = (cfg and cfg.mouse_sens) or 1.0
            local inv = (cfg and cfg.invert_y) and -1.0 or 1.0
            local mdx, mdy = eng.input.mouse_delta()
            local gmx, _, glx, gly = read_gamepad_axes()
            local myaw, mpitch = mobile_look_delta(dt)
            local lturn = (eng.input.down("right") and 1.0 or 0.0) - (eng.input.down("left") and 1.0 or 0.0) + gmx
            local center_t = false
            if ui_pressed("align") then
                pm.torso_yaw = 0.0
                center_t = true
            elseif cam_btn then
                if math.abs(pm.torso_yaw) > 4.0 then center_t = true else S.ext_cam = not S.ext_cam end
            end
            if ui_pressed("override") then
                pm.override = not pm.override
                if pm.override then pm.shutdown_t = 0.0; say(eng.i18n.t("quips_override"), 3.5) end
            end

            local wy, wen = eng.render.water_height(pm.x, pm.z, S.pk.planet)
            local prev_sh = pm.shutdown_t
            local heat_mod = ar_on and (S.arena.heat_mod or 1.0) or pl.biome.heat_mod
            A.step_mech_sim(pm, dt, {
                throttle_up = act_pressed("up"),
                throttle_down = act_pressed("down"),
                leg_turn = eng.math.clamp(lturn, -1.0, 1.0),
                torso_dyaw = -mdx * 0.22 * ms - myaw - glx * 115.0 * dt,
                arm_dpitch = -mdy * 0.16 * ms * inv - mpitch - gly * 75.0 * inv * dt,
                center_torso = center_t,
                jet = want_jet,
                dash_dir = dash_dir,
                pocket = S.pk.planet,
            }, heat_mod, wen and wy > -0.4)
            A.update_planet_streaming(pm.x, pm.z)
            -- Heavy bipedal footstep audio/haptic thud on gait half-cycles!
            local step_half = math.floor(pm.step_phase / math.pi)
            if step_half ~= (pm.last_step_half or 0) and math.abs(pm.speed) > 1.0 and (pm.y or 0.0) <= 0.2 then
                pm.last_step_half = step_half
                emit_sfx("step", S.sfx and S.sfx.step, pm.x, 0.5, pm.z, S.pk.planet)
            end
            if pm.shutdown_t > 0.0 and prev_sh <= 0.0 then
                emit_sfx("alarm", S.sfx and S.sfx.alarm, 0, 1.5, 0, S.pk.cockpit)
                say(eng.i18n.t("quips_shutdown"), 3.5)
            end
            if pm.heat >= 85.0 and pm.heat < 88.0 then
                emit_sfx("heat", S.sfx and S.sfx.alarm, 0, 1.5, 0, S.pk.cockpit)
                say(eng.i18n.t("quips_heat_warn"), 3.0)
            end
            sync_mech_visual(pm)
            eng.portal.sync_kinematics(dt)
            eng.fun.record_position(S.fun, pm.x, pm.z, 6.0)

            -- Sync physical 1st-person throttle, yoke, nuke lid, C6P lamps, DRDOOM charm & BLOODMAKER mist!
            if S.cp_lever_ent then eng.scene.set_rot_deg(S.cp_lever_ent, -pm.throttle_step * 18.0, 0.0, 0.0) end
            if S.cp_yoke_ent then eng.scene.set_rot_deg(S.cp_yoke_ent, pm.arm_pitch * 0.45, 0.0, -pm.torso_yaw * 0.35) end
            if S.cp_nuke_lid then
                local lid_open = (pm.nukes > 0 and pm.nuke_cd <= 0.0) and -62.0 or 0.0
                eng.scene.set_rot_deg(S.cp_nuke_lid, lid_open, 0.0, 0.0)
            end
            if S.career.active_crew == 2 and S.cp_c6p_lamps then
                for k = 1, #S.cp_c6p_lamps do
                    local ls = (pm.nukes >= k) and 1.0 or 0.01
                    eng.scene.set_scale(S.cp_c6p_lamps[k], 0.09 * ls, 0.36 * ls, 0.09 * ls)
                end
            elseif S.career.active_crew == 3 and S.cp_drdoom_charm then
                eng.scene.set_rot_deg(S.cp_drdoom_charm, 0.0, 0.0, math.sin(pm.step_phase) * 22.0)
            elseif S.career.active_crew == 4 and S.fx_cp_mist and pm.heat > 45.0 then
                S.cp_mist_acc = (S.cp_mist_acc or 0.0) + dt
                if S.cp_mist_acc >= 0.35 then S.cp_mist_acc = 0.0; eng.particles.burst(S.fx_cp_mist, 1) end
            end

            -- Target & Component Cycling (Tab or direct Paper-Doll zone taps!)
            if tab then
                S.target_zone_idx = (S.target_zone_idx % #ZONES) + 1
                if S.target_zone_idx == 1 and #S.enemies > 0 then
                    S.target_idx = (S.target_idx % #S.enemies) + 1
                end
            end
            if ui_pressed("next_tgt") and #S.enemies > 0 then
                S.target_idx = (S.target_idx % #S.enemies) + 1
            end
            for zi = 1, #ZONES do
                if ui_pressed("z_" .. ZONES[zi]) then S.target_zone_idx = zi end
            end
            local tgt = S.enemies[S.target_idx]
            if not tgt or not tgt.alive then
                tgt = find_nearest_alive(S.enemies, pm.x, pm.z)
                for i = 1, #S.enemies do if S.enemies[i] == tgt then S.target_idx = i end end
            end

            -- Weapons (continuous hold or toggle-fire accessibility!), Heavy Metal Cleave & Tactical Mini-Nuke
            if cfg and cfg.hold_fire_toggle and fire then S.fire_latched = not S.fire_latched end
            local want_fire = (cfg and cfg.hold_fire_toggle) and S.fire_latched or (fire or eng.input.down("fire"))
            local eff_zn = S.ecm_jammed and ZONES[((math.floor(S.t * 13) % #ZONES) + 1)] or ZONES[S.target_zone_idx]
            if want_fire then
                if pm.spec.perk == "medic" and not tgt then
                    if pm.fire_cd <= 0.0 then
                        pm.fire_cd = S.data.weapons.nano_weld.cooldown
                        A.heal_weakest_zone(pm, S.data.weapons.nano_weld.heal)
                    end
                else
                    A.fire_mech_primary(pm, tgt, eff_zn, S.pk.planet)
                end
            end
            if S.split_count < 2 and act_pressed("p2_act") then
                A.fire_mech_melee(pm, tgt, eff_zn, S.pk.planet)
            end
            if nuke_btn then
                local aim_rad = (pm.leg_yaw + pm.torso_yaw) * (math.pi / 180.0)
                local tx = tgt and tgt.x or (pm.x - math.sin(aim_rad) * 28.0)
                local tz = tgt and tgt.z or (pm.z - math.cos(aim_rad) * 28.0)
                A.fire_mech_nuke(pm, tx, tz, S.pk.planet)
            end

            -- Use (E) or dedicated Mobile EVA button!
            local at_ramp = (not ar_on) and eng.math.dist3(pm.x, 0, pm.z, 0.0, 0, 44.0) < 10.5
            if ui_pressed("eva") then
                if ar_on then
                    A.exit_arena()
                else
                    pm.throttle_step = 0
                    A.enter_stage((at_ramp and S.contract_phase == "EXTRACT") and "dropship_walk" or "planet_eva")
                end
            elseif pm.heat >= 85.0 or pm.shutdown_t > 0.0 then
                S.prompt = "[E] Toggle Heat Override (" .. (pm.override and "ON" or "OFF") .. ") | [R] Coolant (" .. (pm.coolant or 0) .. ")"
                S.act_pri = "OVERRIDE"
                if use then
                    pm.override = not pm.override
                    if pm.override then pm.shutdown_t = 0.0; say(eng.i18n.t("quips_override"), 3.5) end
                end
            elseif at_ramp and S.contract_phase == "EXTRACT" then
                S.prompt = "[E] Park Mech in Dropship Bay & Climb Out"
                S.act_pri = "PARK IN DROPSHIP"
                if use then pm.throttle_step = 0; A.enter_stage("dropship_walk") end
            elseif (not ar_on) and pm.throttle_step == 0 then
                S.prompt = "[E] Exit Mech (EVA) | [W/S] Throttle [Shift/J] Jets [R] Coolant [G] FIS/EMP [Space] Nuke"
                S.act_pri = "EXIT MECH (EVA)"
                if use then A.enter_stage("planet_eva") end
            end

            if ar_on then
                A.step_arena_sim(dt, false)
            else
                A.step_planet_hazards_and_contracts(dt)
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
        end

    elseif S.stage == "planet_eva" then
        walk_fp(dt, 5.2)
        local pm = S.squad[S.career.active_crew]
        local pl = S.solar.planets[S.selected_planet]
        A.update_planet_streaming(S.px, S.pz)
        A.step_planet_hazards_and_contracts(dt)
        step_ai_units(dt, pl.biome.heat_mod)
        check_contract_completion()
        if eng.math.dist3(S.px, 0, S.pz, pm.x, 0, pm.z) < 6.5 then
            S.prompt = "[E] Climb Gantry Back Into " .. pm.callsign .. " Cockpit"
            S.act_pri = "BOARD " .. pm.callsign
            if use then A.enter_stage("mech_cockpit") end
        elseif eng.math.dist3(S.px, 0, S.pz, 0.0, 0, 45.0) < 7.0 then
            S.prompt = "[E] Walk Up Dropship Ramp"
            S.act_pri = "BOARD DROPSHIP"
            if use then A.enter_stage("dropship_walk") end
        end
    end

    -- Camera placement (Cockpit pocket OR Exterior 3rd-person OR 1st-person; WebXR/Reduced-Motion zeroes gait bob & blast shake!)
    local vr_on = eng.xr and eng.xr.is_active and eng.xr.is_active()
    local rm_cam = vr_on or (S.settings and S.settings.reduced_motion)
    local bob_mul = rm_cam and 0.0 or ((S.settings and S.settings.head_bob) or 1.0)
    if S.stage == "mech_cockpit" and S.ext_cam then
        local pm = S.squad[S.career.active_crew]
        eng.scene.set_pos(S.cp_win_ext, 0.0, -80.0, 0.0)
        local rad = (pm.leg_yaw + pm.torso_yaw) * (math.pi / 180.0)
        local cx = pm.x + math.sin(rad) * 18.0
        local cz = pm.z + math.cos(rad) * 18.0
        local py = pm.y or 0.0
        eng.camera.look_at(cx, 12.5 + py, cz, pm.x, 7.8 + py, pm.z, S.pk.planet)
    elseif S.stage == "mech_cockpit" then
        local pm = S.squad[S.career.active_crew]
        local rig = (pm and pm.parts and pm.parts.rig) or CHASSIS_RIG.XRAY
        eng.scene.set_pos(S.cp_win_ext, 0.0, rig.cy or 2.50, rig.cz or -1.96)
        local sway_y = math.sin(pm.step_phase) * 0.05 * math.min(1.0, math.abs(pm.speed) / 5.0) * bob_mul
        local nshake = ((not rm_cam) and (S.nuke_shake_t or 0.0) > 0.0) and (math.sin(S.t * 52.0) * 0.14 * S.nuke_shake_t) or 0.0
        eng.camera.set(S.px, S.py + sway_y + nshake, S.pz, pm.arm_pitch * 0.45, 0.0, (sway_y * 18.0) + (nshake * 22.0), S.pk.cockpit)
    else
        eng.scene.set_pos(S.cp_win_ext, 0.0, -80.0, 0.0)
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

    emit_ui_telemetry()
    sync_prev_down()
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
    -- 3D World-Space Objective Waypoint & Combat Sprites (always y >= 1.5m!)
    local obj_key, wx, wy, wz, wpk = A.get_current_objective()
    if wpk and wpk == S.pocket and S.stage ~= "mech_cockpit" and S.texs and S.texs.sp_vip then
        local pulse = 0.85 + 0.25 * math.sin(S.t * 4.5)
        eng.render.draw_sprite(wx, wy + 0.35 * pulse, wz, 0.9 * pulse, 0.9 * pulse, S.texs.sp_vip, 1.0, 0.82, 0.25, wpk, false)
    end
    if S.stage == "mech_cockpit" or S.stage == "planet_eva" or S.stage == "dropship_fly" then
        local tgt = S.enemies[S.target_idx]
        if tgt and tgt.alive then
            eng.render.draw_sprite(tgt.x, 12.6 + (tgt.y or 0.0), tgt.z, 2.8, 2.8, S.texs.sp_target, 1.0, 0.35, 0.25, S.pk.planet, true)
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

    if ui_down("deck_active") then return end

    local cfg = S.settings or A.default_settings()
    local sc = cfg.hud_scale or 1.0
    local crew = S.data.crew[S.career.active_crew]
    local pl = S.solar.planets[S.selected_planet]
    local ar = S.arena
    local ar_on = ar and ar.active
    eng.ui.label(16, 14, eng.i18n.t("title") .. " v" .. A.VERSION .. " | " .. crew.callsign .. " (" .. crew.name .. ") | " .. A.format_num(S.career.cbills, cfg.lang) .. " C-Bills", 0.88 * sc, { 1.0, 0.88, 0.35, 1.0 })
    if ar_on then
        local foes_n = #(ar.reinforce_q or {})
        for i = 1, #(S.enemies or {}) do if S.enemies[i].alive then foes_n = foes_n + 1 end end
        local btag = ar.bot_watch and (" | BOT:" .. string.upper(ar.bot_skill or "human")) or ""
        eng.ui.label(16, 36, "ARENA: " .. ar.map_name .. " | WAVE " .. ar.wave .. "/" .. ar.max_waves .. " | FOES: " .. foes_n .. " | SCORE: " .. A.format_num(ar.score or 0, cfg.lang) .. btag, 0.80 * sc, { 1.0, 0.78, 0.25, 1.0 })
    else
        eng.ui.label(16, 36, "SYSTEM: " .. S.solar.name .. " | WORLD: " .. pl.name .. " [" .. pl.biome.label .. "] | OBJ: " .. eng.i18n.t(obj_key), 0.78 * sc, { 0.72, 0.92, 1.0, 1.0 })
    end

    if S.stage == "mech_cockpit" then
        local pm = S.squad[S.career.active_crew]
        local thr_pct = math.floor((THROTTLE_FRACS[pm.throttle_step] or 0) * 100)
        local cool_tag = pm.in_water and " [WATER 3x]" or ""
        local ov_tag = pm.override and " [OVERRIDE!]" or (pm.shutdown_t > 0 and " [SHUTDOWN]" or "")
        local ord_tag = " [ORD:" .. string.upper(S.squad_order or "escort") .. "]"
        local wh_tag = (S.nuke_type == "emp") and "EMP" or "FIS"
        local env_tag = (math.abs(S.wind_x or 0.0) > 0.4 and string.format(" [WIND:%.1f]", S.wind_x)) or ""
        local ecm_tag = S.ecm_jammed and " [ECM JAM!]" or ""
        local pyl_n = A.count_live_pylons()
        local pyl_tag = (pyl_n > 0) and (" [SHLD PYL:" .. pyl_n .. "]") or ""
        local hit_tag = ((S.last_hit_t or 0.0) > 0.05) and (((S.last_hit_ang or 0) < 0) and " [<<< HIT]" or " [HIT >>>]") or ""
        eng.ui.label(16, 60, "MECH: " .. pm.spec.chassis .. " [" .. string.upper(pm.fire_mode or "alpha") .. "]" .. ord_tag .. " | THR: " .. thr_pct .. "% | JETS: " .. math.floor(pm.jet_fuel or 100) .. "% | TORSO: " .. math.floor(pm.torso_yaw) .. "deg", 0.80 * sc, { 0.45, 1.0, 0.62, 1.0 })
        eng.ui.label(16, 82, "HEAT: " .. math.floor(pm.heat) .. "% [COOL:" .. (pm.coolant or 0) .. "] | NUKES: " .. pm.nukes .. " [" .. wh_tag .. "] | FINE: " .. A.format_num(S.collateral_cbills, cfg.lang) .. cool_tag .. ov_tag .. env_tag .. hit_tag, 0.78 * sc, { 1.0, 0.56, 0.28, 1.0 })
        eng.ui.label(16, 104, "SELF  [" .. zone_str(pm) .. "]", 0.74 * sc, { 0.78, 0.95, 0.84, 1.0 })
        local tgt = S.enemies[S.target_idx]
        if tgt and tgt.alive then
            eng.ui.label(16, 124, "LOCK [" .. tgt.callsign .. " > " .. (S.ecm_jammed and "??" or ZONES[S.target_zone_idx]) .. "]" .. ecm_tag .. pyl_tag .. " [" .. zone_str(tgt) .. "]", 0.74 * sc, { 1.0, 0.46, 0.42, 1.0 })
        end
    else
        local pkey = "phase_" .. ((S.stage == "shuttle_walk" or S.stage == "shuttle_fly") and "shuttle"
            or ((S.stage == "dropship_walk" or S.stage == "dropship_fly") and "dropship" or S.stage))
        local loc_str = eng.i18n.t(pkey)
        local zmap = {
            shuttle_bay = "zone_js_shuttle_bay", observation = "zone_js_observation", bridge = "zone_js_bridge",
            quarters = "zone_js_quarters", cantina = "zone_js_cantina", leisure_pool = "zone_js_leisure_pool",
            mech_bay = "zone_js_mech_bay", dropship_bay = "zone_js_dropship_bay", engine_room = "zone_js_engine_room",
        }
        if S.stage == "jumpship" and S.js_zone and zmap[S.js_zone] then
            loc_str = loc_str .. " - " .. eng.i18n.t(zmap[S.js_zone])
        end
        eng.ui.label(16, 60, "LOC: " .. loc_str .. " | ACTIVE JOB: " .. (S.active_contract and S.active_contract.title or eng.i18n.t("obj_accept")), 0.80 * sc, { 0.65, 1.0, 0.78, 1.0 })
        if (S.stage == "shuttle_fly" or S.stage == "dropship_fly") and S.act_sub ~= "" then
            local shld = (S.stage == "shuttle_fly") and (S.shuttle_shield or 100) or (S.ds_shield or 100)
            local scol = (shld <= 50) and { 1.0, 0.42, 0.34, 1.0 } or { 0.42, 0.96, 1.0, 1.0 }
            eng.ui.label(16, 84, ((S.stage == "shuttle_fly") and "SHUTTLE: " or "DROPSHIP: ") .. S.act_sub, 0.82 * sc, scol)
        end
    end

    if (S.saving_t or 0) > 0 then
        eng.ui.label(16, 206, eng.i18n.t("hud_saving"), 0.78 * sc, { 0.42, 1.0, 0.75, 1.0 })
    end
    if S.prompt ~= "" then
        eng.ui.label(16, 152, ">> " .. S.prompt, 0.86 * sc, { 1.0, 0.96, 0.45, 1.0 })
    end
    if S.comms_t > 0.0 and S.comms_msg then
        eng.ui.label(16, 178, S.comms_msg, 0.78 * sc, { 0.96, 0.84, 0.98, 1.0 })
    end
    if S.ui_mode == "paused" then
        eng.ui.label(120, 240, "=== " .. eng.i18n.t("menu_paused") .. " === [E/Enter] " .. eng.i18n.t("menu_resume") .. " | [ESC] Toggle", 0.95 * sc, { 1.0, 0.86, 0.25, 1.0 })
    elseif S.ui_mode == "failed" then
        eng.ui.label(120, 240, "=== " .. eng.i18n.t("menu_failed") .. " === [E/Enter] " .. eng.i18n.t("menu_retry") .. " | [Space] " .. eng.i18n.t("menu_abort"), 0.92 * sc, { 1.0, 0.35, 0.30, 1.0 })
    elseif S.ui_mode == "arena_win" then
        eng.ui.label(100, 240, "=== " .. eng.i18n.t("arena_win_title") .. " === SCORE: " .. A.format_num(ar and ar.score or 0, cfg.lang) .. " | [E] Retry | [Space] Next Map | [Tab] Exit", 0.92 * sc, { 0.32, 1.0, 0.65, 1.0 })
    elseif S.ui_mode == "arena_fail" then
        eng.ui.label(100, 240, "=== " .. eng.i18n.t("arena_fail_title") .. " === WAVE " .. tostring(ar and ar.wave or 1) .. " | [E] Retry | [Space] Next Map | [Tab] Exit", 0.92 * sc, { 1.0, 0.38, 0.30, 1.0 })
    elseif S.ui_mode == "credits" then
        eng.ui.label(40, 240, eng.i18n.t("cred_body"), 0.74 * sc, { 0.82, 0.94, 1.0, 1.0 })
    end
end

