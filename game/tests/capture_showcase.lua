-- Visual Showcase Screenshot Capture Script (all iconic views for visual QA)
local S = game.state
local A = game.api

function playtest_frame(f)
    if f == 6 then
        -- 1. Space Station Cantina (J.E.N.S. sign, Contact Desk, Repair Kiosk, CoreUnit Crew)
        S.px, S.py, S.pz, S.yaw, S.pitch = 0.0, 1.65, 3.6, 0.0, 2.0
    elseif f == 8 then
        eng.capture.screenshot("01_station_cantina.png")
    elseif f == 14 then
        -- 2. Orbital Shuttle Cockpit looking through stencil windshield at Jumpship, Debris & Planet
        A.enter_stage("shuttle_fly")
        S.shuttle.pos_z = 36.0
        S.shuttle:step(0.016)
    elseif f == 17 then
        eng.capture.screenshot("02_shuttle_orbit.png")
    elseif f == 24 then
        -- 3. CoreUnit Jumpship Bridge & Glowing 3D Solar System Holomap (5-10 planets)
        A.enter_stage("jumpship")
        S.px, S.py, S.pz, S.yaw, S.pitch = 0.0, 2.1, 4.8, 0.0, -3.0
    elseif f == 27 then
        eng.capture.screenshot("03_jumpship_holomap.png")
    elseif f == 34 then
        -- 4. Dropship Mech Bay showing racked CoreUnit Mechs with XRAY / C6P / DRDOOM / BLOODMAKER / FOENX plates
        A.enter_stage("dropship_walk")
        S.px, S.py, S.pz, S.yaw, S.pitch = 0.6, 3.0, 9.2, 12.0, 4.0
    elseif f == 37 then
        eng.capture.screenshot("04_dropship_mech_bay.png")
    elseif f == 44 then
        -- 5. Desert Planet 1st-Person Mech Cockpit + J.E.N.S. Tactical Mini-Nuke Fireball & Voxel Destruction!
        S.selected_planet = 1
        S.career.active_crew = 2 -- C6P
        S.dropship_landed = true
        A.build_planet_surface(S.solar.planets[1])
        A.enter_stage("mech_cockpit")
        local pm = S.squad[2]
        pm.startup_stage = 3
        pm.x, pm.z, pm.leg_yaw, pm.torso_yaw = -14.0, 16.0, 0.0, 14.0
        pm.throttle_step = 2
        pm.heat = 68.0
        A.fire_mech_nuke(pm, -22.0, -10.0, S.pk.planet)
    elseif f == 48 then
        eng.capture.screenshot("05_mech_cockpit_nuke.png")
    elseif f == 55 then
        -- 6. Exterior View of CoreUnit Mechs (XRAY, C6P, DRDOOM, BLOODMAKER, FOENX) on Water Planet with Gerstner Waves!
        S.selected_planet = 3
        S.career.active_crew = 1 -- XRAY
        S.dropship_landed = true
        A.build_planet_surface(S.solar.planets[3])
        A.enter_stage("mech_cockpit")
        local pm = S.squad[1]
        pm.startup_stage = 3
        pm.x, pm.z, pm.leg_yaw, pm.torso_yaw = 0.0, 20.0, 180.0, 0.0
        S.ext_cam = true
    elseif f == 60 then
        eng.capture.screenshot("06_water_planet_mechs.png")
    elseif f == 66 then
        -- 7. Horror Moon eerie volumetric fog & Voxel Megacity Neon Skyline
        S.selected_planet = 4 -- Neon Voxel Megacity
        S.dropship_landed = true
        A.build_planet_surface(S.solar.planets[4])
        A.enter_stage("mech_cockpit")
        local pm = S.squad[1]
        pm.startup_stage = 3
        pm.x, pm.z, pm.leg_yaw, pm.torso_yaw = 0.0, 22.0, 0.0, 0.0
        A.fire_mech_nuke(pm, 22.0, -10.0, S.pk.planet)
        S.ext_cam = true
    elseif f == 71 then
        eng.capture.screenshot("07_voxel_megacity_nuke.png")
        S.playtest_done = true
    end
end

function playtest_verify()
    eng.test.assert_true(eng, S.nukes_detonated >= 2, "Showcase detonated Mini-Nukes on Desert & Megacity")
end
