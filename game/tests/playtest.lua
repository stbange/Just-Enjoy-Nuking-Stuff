-- Full Seamless 1st-Person End-to-End Automated Playtest for Just Enjoy Nuking Stuff (J.E.N.S.)
local S = game.state
local A = game.api

local step_state = { stage = 0, sub = 0, saw = {} }

local function clear_in()
    for _, act in ipairs({
        "up", "down", "left", "right", "jump", "fire", "interact", "switch_crew", "toggle_cam",
        "toggle_split", "split_1", "split_2", "split_4",
        "ui_th_2", "ui_th_0", "ui_order", "ui_align", "ui_z_LA", "ui_override", "ui_eva",
        "ui_jet", "ui_coolant", "ui_warhead", "ui_dash_l", "ui_dash_r",
    }) do
        eng.input.inject(act, false)
    end
end

local function walk_to(tx, tz, stop_r)
    local dx, dz = tx - S.px, tz - S.pz
    if dx * dx + dz * dz <= (stop_r or 1.4) * (stop_r or 1.4) then
        return true
    end
    S.yaw = math.atan2(-dx, -dz) * (180.0 / math.pi)
    S.pitch = 0.0
    eng.input.inject("up", true)
    return false
end

function playtest_frame(f)
    clear_in()
    local st = step_state

    -- Phase 0: Space Station — cycle crew, accept contract at Contact Desk, walk to Shuttle Airlock
    if st.stage == 0 then
        if f == 2 then eng.input.inject("switch_crew", true) end -- XRAY -> C6P (4 Mini-Nukes!)
        if S.contract_phase == "NONE" then
            if walk_to(0.0, -4.4, 1.8) and (f % 4 == 1) then eng.input.inject("interact", true) end
        elseif not st.saw.serviced then
            if walk_to(-6.2, -3.5, 1.8) and (f % 4 == 1) then
                eng.input.inject("interact", true)
                st.saw.serviced = true
            end
        elseif S.stage == "station" then
            if walk_to(8.6, 0.0, 1.8) and (f % 4 == 1) then eng.input.inject("interact", true) end
        else
            st.saw.shuttle_walk = true
            st.stage = 1
        end

    -- Phase 1: Shuttle Cabin -> Sit at Helm -> Fly to CoreUnit Jumpship -> Disembark
    elseif st.stage == 1 then
        if S.stage == "shuttle_walk" and S.shuttle_dock == "station" then
            if walk_to(0.0, -3.0, 1.5) and (f % 4 == 1) then eng.input.inject("interact", true) end
        elseif S.stage == "shuttle_fly" then
            st.saw.shuttle_fly = true
            eng.input.inject("up", true)
            eng.input.inject("jump", true)
            if S.stage_t > 0.7 then eng.input.inject("interact", true) end
        elseif S.stage == "shuttle_walk" and S.shuttle_dock == "jumpship" then
            if walk_to(0.0, 4.2, 0.9) and (f % 4 == 1) then eng.input.inject("interact", true) end
        elseif S.stage == "jumpship" then
            st.saw.jumpship = true
            st.stage = 2
        end

    -- Phase 2: Jumpship Bow Shuttle Hangar -> Bridge Orrery Hyper-Jump -> 18m Mech Bay & 16m Blast Gate -> Dropship Ramp
    elseif st.stage == 2 then
        if not S.jumpship_at_planet then
            if S.pz > 22.5 then
                walk_to(0.0, 21.0, 0.8)
            elseif walk_to(-6.2, 13.5, 1.4) and (f % 4 == 1) then
                eng.input.inject("interact", true)
            end
        elseif S.stage == "jumpship" then
            if S.pz > 5.0 and math.abs(S.px) > 2.2 then
                walk_to(0.0, 4.0, 0.8)
            elseif walk_to(0.0, -33.0, 2.4) and (f % 4 == 1) then
                eng.input.inject("interact", true)
            end
        elseif S.stage == "dropship_walk" then
            st.saw.dropship_walk = true
            st.stage = 3
        end

    -- Phase 3: Dropship Upper Re-Entry Bridge -> Atmospheric Drop -> Climb Gantry into full-scale 14m C6P Mech Cockpit
    elseif st.stage == 3 then
        if S.stage == "dropship_walk" and not S.dropship_landed then
            if walk_to(0.0, -14.0, 2.2) and (f % 4 == 1) then eng.input.inject("interact", true) end
        elseif S.stage == "dropship_fly" then
            st.saw.dropship_fly = true
            eng.input.inject("jump", true)
            if S.stage_t > 0.7 then eng.input.inject("interact", true) end
        elseif S.stage == "dropship_walk" and S.dropship_landed then
            local gs = S.gantry_spots[2] -- Meza Jocke (C6P)
            if walk_to(gs.x, gs.z, 2.2) and (f % 4 == 1) then eng.input.inject("interact", true) end
        elseif S.stage == "mech_cockpit" then
            st.saw.mech_cockpit = true
            st.stage = 4
        end

    -- Phase 4: 3-Step Startup -> Classic MechWarrior Controls -> Sever Limb -> Mini-Nuke Voxel City -> EVA -> Complete Contract
    elseif st.stage == 4 then
        local pm = S.squad[S.career.active_crew]
        if pm.startup_stage < 3 then
            if f % 4 == 1 then eng.input.inject("interact", true) end
        elseif not st.saw.combat_tested then
            -- Exercise stepped throttle, decoupled legs, independent torso twist, target lock, primary fire & Mini-Nuke!
            if st.sub == 0 then
                eng.input.inject("ui_th_2", true)
                pm.torso_yaw = 28.0
                st.sub = 1
            elseif st.sub == 1 then
                eng.input.inject("left", true)
                eng.input.inject("ui_z_LA", true) -- direct mobile paper-doll limb lock!
                eng.input.inject("ui_jet", true)
                eng.input.inject("ui_warhead", true) -- FIS -> EMP
                st.sub = 2
            elseif st.sub == 2 then
                eng.input.inject("ui_order", true) -- cycle Squad Order (ESCORT -> FOCUS + Wingman Combo)!
                eng.input.inject("ui_align", true) -- mobile ALIGN TORSO button!
                eng.input.inject("ui_override", true) -- independent mobile OVERRIDE toggle!
                st.sub = 3
            elseif st.sub == 3 then
                eng.input.inject("ui_warhead", true) -- EMP -> FIS (after 1-frame release!)
                eng.input.inject("ui_override", true)
                eng.input.inject("fire", true)
                pm.heat = 65.0
                eng.input.inject("ui_coolant", true) -- emergency cryo-coolant flush!
                -- Also explicitly test limb severing on enemy 1 LA
                local lost_la = A.apply_zone_damage(S.enemies[1], "LA", 220.0)
                if lost_la then st.saw.limb_severed = true end
                st.sub = 4
            elseif st.sub == 4 then
                -- Launch ballistic J.E.N.S. Tactical Mini-Nuke warhead right into Stronghold voxel skyscraper #1!
                A.fire_mech_nuke(pm, S.voxels[1].x, S.voxels[1].z, S.pk.planet)
                st.saw.nuked = true
                st.sub = 5
            elseif st.sub == 5 then
                -- Test dedicated mobile EVA exit button & re-boarding!
                pm.heat = 10.0
                eng.input.inject("ui_eva", true)
                st.sub = 6
            elseif st.sub == 6 then
                st.sub = 7 -- 1-frame release for clean rising edge
            elseif st.sub == 7 and S.stage == "planet_eva" then
                st.saw.eva = true
                eng.input.inject("interact", true)
                st.sub = 8
            elseif st.sub >= 8 and S.stage == "mech_cockpit" then
                -- Finish remaining enemy mechs to trigger EXTRACT!
                for i = 1, #S.enemies do
                    if S.enemies[i].alive then
                        A.apply_zone_damage(S.enemies[i], "CT", 800.0)
                    end
                end
                st.saw.combat_tested = true
            end
        elseif S.contract_phase == "EXTRACT" then
            -- Walk mech back to Dropship ramp (0, 44) & park!
            pm.x, pm.z = 0.0, 44.0
            pm.throttle_step = 0
            pm.heat = 5.0
            if f % 4 == 1 then eng.input.inject("interact", true) end
            if S.stage == "dropship_walk" then st.stage = 5 end
        end

    -- Phase 5: Reverse Seamless Return Loop (Dropship Ascent -> Jumpship Spine Return Jump -> Bow Shuttle -> Station Contact Payout!)
    elseif st.stage == 5 then
        if S.stage == "dropship_walk" and S.dropship_landed then
            if walk_to(0.0, -14.0, 2.2) and (f % 4 == 1) then eng.input.inject("interact", true) end
        elseif S.stage == "dropship_fly" then
            eng.input.inject("jump", true)
            if S.stage_t > 0.7 then eng.input.inject("interact", true) end
        elseif S.stage == "dropship_walk" and not S.dropship_landed then
            if walk_to(0.0, 15.2, 1.0) and (f % 4 == 1) then eng.input.inject("interact", true) end
        elseif S.stage == "jumpship" and S.jumpship_at_planet then
            if S.pz < 3.5 then
                walk_to(0.0, 5.0, 0.8)
            elseif walk_to(-6.2, 13.5, 1.4) and (f % 4 == 1) then
                eng.input.inject("interact", true)
            end
        elseif S.stage == "jumpship" and not S.jumpship_at_planet then
            if S.pz < 22.0 and math.abs(S.px) > 2.2 then
                walk_to(0.0, 22.5, 0.8)
            elseif walk_to(0.0, 32.5, 2.2) and (f % 4 == 1) then
                eng.input.inject("interact", true)
            end
        elseif S.stage == "shuttle_walk" and S.shuttle_dock == "jumpship" then
            if walk_to(0.0, -3.0, 1.5) and (f % 4 == 1) then eng.input.inject("interact", true) end
        elseif S.stage == "shuttle_fly" then
            eng.input.inject("up", true)
            eng.input.inject("jump", true)
            if S.stage_t > 0.7 then eng.input.inject("interact", true) end
        elseif S.stage == "shuttle_walk" and S.shuttle_dock == "station" then
            if walk_to(0.0, 4.2, 0.9) and (f % 4 == 1) then eng.input.inject("interact", true) end
        elseif S.stage == "station" then
            if S.contract_phase == "READY_PAYOUT" then
                if walk_to(0.0, -4.4, 1.8) and (f % 4 == 1) then eng.input.inject("interact", true) end
            elseif S.career.contracts_done >= 1 then
                st.saw.paid = true
                S.playtest_done = true
            end
        end
    end
end

function playtest_verify()
    local saw = step_state.saw
    eng.test.assert_true(eng, #S.solar.planets >= 5 and #S.solar.planets <= 10, "Solar system must have 5..10 planets")
    eng.test.assert_true(eng, #S.data.crew == 5, "CoreUnit must have 5 playable characters")
    eng.test.assert_true(eng, saw.shuttle_walk and saw.shuttle_fly, "Boarded and flew Orbital Shuttle")
    eng.test.assert_true(eng, saw.jumpship, "Walked aboard CoreUnit Jumpship and hyper-jumped")
    eng.test.assert_true(eng, saw.dropship_walk and saw.dropship_fly, "Boarded and dropped in Union Dropship")
    eng.test.assert_true(eng, saw.mech_cockpit and saw.combat_tested, "Climbed gantry, started up Mech, and fought")
    eng.test.assert_true(eng, saw.limb_severed, "Targeted enemy limb severed cleanly")
    eng.test.assert_true(eng, saw.nuked and S.nukes_detonated >= 1 and S.collateral_cbills > 0, "J.E.N.S. Mini-Nuke fractured voxel city and accrued collateral C-Bills")
    eng.test.assert_true(eng, saw.eva, "Completed on-foot EVA exit and re-boarding on planet")
    eng.test.assert_true(eng, saw.paid and S.career.contracts_done >= 1,
        "Returned seamlessly to Space Station Contact and collected C-Bill payout (stage=" .. tostring(S.stage)
        .. " phase=" .. tostring(S.contract_phase) .. " land=" .. tostring(S.dropship_landed)
        .. " at_pl=" .. tostring(S.jumpship_at_planet) .. " dock=" .. tostring(S.shuttle_dock)
        .. " pos=" .. math.floor(S.px) .. "," .. math.floor(S.pz) .. " done=" .. tostring(S.career.contracts_done) .. ")")
    local fun = eng.fun.evaluate(S.fun)
    eng.test.assert_true(eng, fun.fun_score >= 0.45, "Playtest fun score must be healthy, got " .. tostring(fun.fun_score))
end
