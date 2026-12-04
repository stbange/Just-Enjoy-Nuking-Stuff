-- Visual Showcase Screenshot Capture Script (Atomic Bubble-Steel Visual QA)
local S = game.state
local A = game.api

function playtest_frame(f)
    if f == 6 then
        -- 1. "The Rusty Reactor" Space Station Bar (curved mahogany counter, barstools, bottles, booths, fans & neon signs)
        S.px, S.py, S.pz, S.yaw, S.pitch = -1.8, 1.95, 4.4, -14.0, -2.0
    elseif f == 9 then
        eng.capture.screenshot("01_station_cantina.png")
    elseif f == 14 then
        -- 2. Orbital Shuttle Cockpit tearing through the Act 2 Slingshot Gate & Crimson Minefield toward the Jumpship!
        S.shuttle_dock = "station"
        A.enter_stage("shuttle_fly")
        S.shuttle.pos_x = -8.2
        S.shuttle.pos_z = 144.0
        S.shuttle.yaw_deg = 4.0
        S.sh_boost_t = 1.6
        A.step_orbital_gauntlet(0.016, 1.0, 0.4, true, false, false)
        S.sh_fire_cd = 0.0
        A.fire_shuttle_cannon()
    elseif f == 16 then
        eng.capture.screenshot("02_shuttle_orbit.png")
    elseif f == 24 then
        -- 3. CoreUnit Jumpship Bridge & Rotating Brass Orrery Solar System Holomap
        A.enter_stage("jumpship")
        S.px, S.py, S.pz, S.yaw, S.pitch = 0.0, 2.35, 21.8, 0.0, -4.0
    elseif f == 27 then
        eng.capture.screenshot("03_jumpship_holomap.png")
    elseif f == 34 then
        -- 4. Monumental 3-Section Dropship Mech Bay (full-scale 14m CoreUnit Mechs + Elevated Upper Re-Entry Bridge!)
        A.enter_stage("dropship_walk")
        S.px, S.py, S.pz, S.yaw, S.pitch = 0.0, 4.2, 13.5, 4.0, -3.0
    elseif f == 37 then
        eng.capture.screenshot("04_dropship_mech_bay.png")
    elseif f == 44 then
        -- 5. Desert Planet Curved 1st-Person Cockpit + 3D Cannon Beams + Arcing Mini-Nuke + Voxel Fireball!
        S.selected_planet = 1
        S.career.active_crew = 2 -- C6P (4 Mini-Nukes)
        S.dropship_landed = true
        A.build_planet_surface(S.solar.planets[1])
        A.enter_stage("mech_cockpit")
        local pm = S.squad[2]
        pm.startup_stage = 3
        pm.x, pm.z, pm.leg_yaw, pm.torso_yaw = -14.0, 18.0, 0.0, 12.0
        pm.throttle_step = 2
        pm.heat = 64.0
        A.detonate_mini_nuke(-22.0, -10.0, S.pk.planet)
    elseif f == 46 then
        local pm = S.squad[2]
        pm.nuke_cd = 0.0
        A.fire_mech_nuke(pm, -8.0, -18.0, S.pk.planet) -- Launches visible arcing finned warhead!
        pm.fire_cd = 0.0
        A.fire_mech_primary(pm, S.enemies[1], "CT", S.pk.planet)
    elseif f == 52 then
        eng.capture.screenshot("05_mech_cockpit_nuke.png")
    elseif f == 60 then
        -- 6. Front Hero Lineup of all 5 Sculpted CoreUnit Mechs (XRAY, C6P, DRDOOM, BLOODMAKER, FOENX) on Water Planet!
        S.selected_planet = 3
        S.career.active_crew = 1 -- XRAY
        S.dropship_landed = true
        A.build_planet_surface(S.solar.planets[3])
        A.enter_stage("planet_eva")
        for i = 1, 5 do
            local m = S.squad[i]
            m.startup_stage = 3
            m.x = (i - 3) * 6.4
            m.z = 26.0 - math.abs(i - 3) * 1.4
            m.leg_yaw = 180.0 -- Face +Z toward camera so chest callsigns & distinct silhouettes shine!
            m.torso_yaw = (3 - i) * 6.0
        end
        S.px, S.py, S.pz, S.yaw, S.pitch = 0.0, 5.6, 46.5, 0.0, 4.0
    elseif f == 63 then
        -- Trigger sync on all 5 mechs via mech_cockpit update or planet_eva camera
        A.enter_stage("mech_cockpit")
        S.ext_cam = true
        local pm = S.squad[1]
        pm.x, pm.z, pm.leg_yaw, pm.torso_yaw = -12.8, 23.2, 180.0, 12.0
    elseif f == 64 then
        A.enter_stage("planet_eva")
        S.px, S.py, S.pz, S.yaw, S.pitch = 0.0, 5.8, 46.0, 0.0, 5.0
    elseif f == 66 then
        eng.capture.screenshot("06_water_planet_mechs.png")
    elseif f == 72 then
        -- 7. Voxel Megacity Neon Skyline + Sculpted Corporate Saucer/Dreadnought Duel + Beams & Nuke!
        S.selected_planet = 4
        S.dropship_landed = true
        A.build_planet_surface(S.solar.planets[4])
        A.enter_stage("mech_cockpit")
        local pm = S.squad[1]
        pm.startup_stage = 3
        pm.x, pm.z, pm.leg_yaw, pm.torso_yaw = 0.0, 20.0, 0.0, 0.0
        A.detonate_mini_nuke(22.0, -10.0, S.pk.planet)
        S.ext_cam = true
    elseif f == 75 then
        local pm = S.squad[1]
        pm.fire_cd = 0.0
        A.fire_mech_primary(pm, S.enemies[2] or S.enemies[1], "CT", S.pk.planet)
        pm.nuke_cd = 0.0
        A.fire_mech_nuke(pm, -16.0, -24.0, S.pk.planet)
    elseif f == 80 then
        eng.capture.screenshot("07_voxel_megacity_nuke.png")
    elseif f == 110 then
        S.playtest_done = true
    end
end

function playtest_verify()
    eng.test.assert_true(eng, S.nukes_detonated >= 2, "Showcase detonated Mini-Nukes on Desert & Megacity")
end
