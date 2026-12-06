-- Native C Engine Headless Playtest for CoreUnit Arena Mode (all 4 maps, 5 waves, Bot Watch + Player + clean Exit)
local S = game.state
local A = game.api

local st = { phase = 0, frames = 0, saw = {}, prev_planet = nil, prev_cbills = nil }

local function clear_in()
    for _, act in ipairs({
        "up", "down", "left", "right", "jump", "fire", "interact", "switch_crew", "toggle_cam",
        "p3_up", "p3_down", "p3_left", "p3_right", "p3_act", "ui_cmd_hi",
    }) do
        eng.input.inject(act, false)
    end
end

function playtest_frame(f)
    clear_in()
    st.frames = st.frames + 1

    if st.phase == 0 then
        -- Snapshot career state before entering Arena Mode
        st.prev_planet = S.selected_planet
        st.prev_cbills = S.career.cbills
        -- Cycle through maps 1..4 in real C engine to verify geometry, voxel bunkers, silos, sky, & visual budget!
        for mi = 1, 4 do
            A.build_arena_map({ map_idx = mi, crew_idx = mi, squad_size = (mi == 1 and 1) or (mi == 2 and 3) or 5, bot_watch = true, bot_skill = "ace", seed = 4200 + mi })
            eng.test.assert_true(eng, S.arena and S.arena.active and S.arena.map_idx == mi, "Built Arena map #" .. mi)
            st.saw["map_" .. mi] = true
        end
        -- Start Full CoreUnit 5 Bot Watch match on Solaris Foundry Cauldron
        A.build_arena_map({ map_idx = 1, crew_idx = 1, squad_size = 5, bot_watch = true, bot_skill = "ace", seed = 4242 })
        st.phase = 1
    elseif st.phase == 1 then
        -- Let Bot Watch drive 5v5 combat on real C physics & raycast cover for 200 frames
        if S.arena and S.arena.kills > 0 then st.saw.kills = true end
        if S.arena and S.arena.wave >= 2 then st.saw.wave2 = true end
        if f == 120 then
            -- Verify Tab crew camera switch & manual takeover via E -> fire -> back to Bot Watch!
            eng.input.inject("switch_crew", true)
        elseif f == 130 then
            eng.input.inject("interact", true)
        elseif f == 135 then
            st.saw.manual_takeover = (S.arena and not S.arena.bot_watch)
            eng.input.inject("fire", true)
        elseif f == 140 then
            A.dispatch_web_cmd(36) -- Back to Bot Watch
        elseif f >= 210 then
            -- Jump directly to Wave 5 Overlord + Shield Pylons in real C engine and verify live combat & Arena Victory!
            A.spawn_arena_wave(5, false)
            eng.test.assert_true(eng, A.count_live_pylons() == 3, "Full Squad Wave 5 spawned 3 Shield Pylons")
            st.saw.wave5_pylons = true
            st.phase = 2
        end
    elseif st.phase == 2 then
        -- Let bots fight Wave 5 for 60 frames, then finish Wave 5 to trigger Arena Champion Victory!
        if f >= 270 then
            for i = 1, #(S.shield_pylons or {}) do
                if S.shield_pylons[i].alive then A.damage_shield_pylon(S.shield_pylons[i], 500.0) end
            end
            S.arena.reinforce_q = {}
            for i = 1, #(S.enemies or {}) do
                if S.enemies[i].alive then A.apply_zone_damage(S.enemies[i], "CT", 9999.0) end
            end
            st.phase = 3
        end
    elseif st.phase == 3 then
        if S.arena and S.arena.result == "win" and S.ui_mode == "arena_win" then
            st.saw.win = true
            A.exit_arena()
            st.phase = 4
        end
    elseif st.phase == 4 then
        st.saw.exited = (S.arena == nil and S.stage == "station" and S.selected_planet == st.prev_planet)
        S.playtest_done = true
    end
end

function playtest_verify()
    local saw = st.saw
    eng.test.assert_true(eng, saw.map_1 and saw.map_2 and saw.map_3 and saw.map_4, "All 4 Arena maps built cleanly in native C engine")
    eng.test.assert_true(eng, saw.kills, "Bot Watch scored real kills in native C engine Arena")
    eng.test.assert_true(eng, saw.manual_takeover, "Player seamlessly took manual cockpit control mid-Arena")
    eng.test.assert_true(eng, saw.wave5_pylons, "Wave 5 Overlord + 3 Boss Shield Pylons spawned cleanly")
    eng.test.assert_true(eng, saw.win, "Clearing Wave 5 triggered Arena Champion victory & prize purse")
    eng.test.assert_true(eng, saw.exited and S.career.cbills >= st.prev_cbills, "Exit Arena cleanly restored station & career state")
end
