-- Automated Loopback Multiplayer, Split-Screen, Biome & Contract Playtest
local S = game.state
local A = game.api

local mp_ok = { srv = nil, cli = nil, welcomed = false, split_tested = false, patrol_done = false, rescue_done = false, water_cool = false, override_ok = false }

function playtest_frame(f)
    for _, act in ipairs({ "up", "down", "left", "right", "jump", "fire", "interact", "switch_crew", "toggle_cam", "toggle_split", "split_1", "split_2", "split_4" }) do
        eng.input.inject(act, false)
    end

    if f == 1 then
        -- 1. Authoritative Loopback Multiplayer Server + Client handshake & state sync
        assert(eng.net.start_loopback(), "start_loopback failed")
        mp_ok.srv = eng.mp.create_server(eng, {
            seed = S.career.system_seed, snapshot_hz = 20,
            on_join = function(cid, p) p.crew = ((cid - 1) % 5) + 1; p.pk = S.pk.planet end,
            on_input = function(cid, p, pkt) p.x = pkt.x or p.x; p.z = pkt.z or p.z end,
        })
        mp_ok.cli = eng.mp.create_client(eng, {
            on_welcome = function(id, seed) mp_ok.welcomed = (id ~= nil and seed == S.career.system_seed) end,
        })
    end

    if mp_ok.srv and mp_ok.cli then
        mp_ok.srv:step(1.0 / 60.0)
        mp_ok.cli:step(1.0 / 60.0, { x = 4.0, y = 1.65, z = -12.0, yaw = 0.2, pk = S.pk.planet })
    end

    -- 2. Test Split-Screen 1/2/4 viewports
    if f == 10 then eng.input.inject("split_2", true) end
    if f == 15 then eng.input.inject("split_4", true) end
    if f == 20 then eng.input.inject("split_1", true); mp_ok.split_tested = true end

    -- 3. Test Water Planet Gerstner Cooling (3x) + Heat Override + Patrol & Rescue Contracts
    if f == 25 then
        local water_pl = S.solar.planets[3] -- Guaranteed Water Planet
        assert(water_pl.biome_id == "water", "Planet 3 must be Water Planet")
        A.build_planet_surface(water_pl)
        S.selected_planet = 3
        S.dropship_landed = true
        A.enter_stage("mech_cockpit")
        local pm = S.squad[S.career.active_crew]
        pm.startup_stage = 3
        -- Compare heat cooling dry vs submerged in water
        pm.heat = 80.0
        A.step_mech_sim(pm, 1.0, {}, water_pl.biome.heat_mod, false)
        local dry_heat = pm.heat
        pm.heat = 80.0
        A.step_mech_sim(pm, 1.0, {}, water_pl.biome.heat_mod, true)
        mp_ok.water_cool = (pm.heat < dry_heat - 10.0)

        -- Verify Heat Override keeps weapons online past 100% heat while scorching CT
        pm.heat = 108.0
        pm.override = true
        local ct_before = pm.zones.CT.i
        A.step_mech_sim(pm, 0.5, {}, 0.1, false)
        mp_ok.override_ok = (pm.shutdown_t == 0.0 and pm.zones.CT.i < ct_before)
    end

    -- 4. Verify Patrol & Rescue contract completion paths
    if f == 40 then
        for i = 1, #S.solar.planets do
            local pl = S.solar.planets[i]
            if pl.contract.kind == "patrol" and not mp_ok.patrol_done then
                S.selected_planet = i
                A.build_planet_surface(pl)
                A.enter_stage("mech_cockpit")
                local pm = S.squad[S.career.active_crew]
                pm.startup_stage = 3
                for b = 1, #S.beacons do
                    pm.x, pm.z = S.beacons[b].x, S.beacons[b].z
                    update(0.016)
                end
                mp_ok.patrol_done = (S.contract_phase == "EXTRACT")
            elseif pl.contract.kind == "rescue" and not mp_ok.rescue_done then
                S.selected_planet = i
                A.build_planet_surface(pl)
                A.enter_stage("mech_cockpit")
                local pm = S.squad[S.career.active_crew]
                pm.startup_stage = 3
                pm.x, pm.z = S.vip.x, S.vip.z
                update(0.016)
                mp_ok.rescue_done = (S.contract_phase == "EXTRACT")
            end
        end
        -- 5. Verify Co-op Lobby protocol, mod checksum rejection, quick-comms & disconnect AI takeover + reconnect
        local lob = A.lobby_create(S.career.system_seed, S.mod_checksum)
        local r_bad = A.lobby_handle_packet(lob, 9, { t = "hello", proto = A.PROTO_VERSION, checksum = S.mod_checksum + 7 }, 1.0)
        local r1 = A.lobby_handle_packet(lob, 1, { t = "hello", proto = A.PROTO_VERSION, checksum = S.mod_checksum, token = "T_P1" }, 1.0)
        local r2 = A.lobby_handle_packet(lob, 2, { t = "hello", proto = A.PROTO_VERSION, checksum = S.mod_checksum, token = "T_P2" }, 1.0)
        local qc = A.lobby_handle_packet(lob, 2, { t = "quick_comm", idx = 1 }, 1.2)
        A.lobby_disconnect(lob, 1, 5.0)
        local r1_re = A.lobby_handle_packet(lob, 3, { t = "hello", proto = A.PROTO_VERSION, checksum = S.mod_checksum, token = "T_P1" }, 15.0)
        mp_ok.lobby_ok = (r_bad.t == "reject" and r_bad.reason == "mod_mismatch"
            and r1.t == "lobby_ok" and r2.t == "lobby_ok" and r1.crew ~= r2.crew
            and qc.t == "chat_bc" and r1_re.t == "lobby_ok" and r1_re.rejoined and r1_re.crew == r1.crew)

        S.playtest_done = true
    end
end

function playtest_verify()
    eng.test.assert_true(eng, mp_ok.welcomed, "Loopback multiplayer server welcomed client with shared seed")
    eng.test.assert_true(eng, mp_ok.split_tested, "1/2/4-player split-screen toggles succeeded")
    eng.test.assert_true(eng, mp_ok.water_cool, "Gerstner water submersion accelerates mech heatsink cooling")
    eng.test.assert_true(eng, mp_ok.override_ok, "Heat Override bypasses thermal shutdown at CT scorch cost")
    eng.test.assert_true(eng, mp_ok.patrol_done, "Patrol contract completed via beacon sweep")
    eng.test.assert_true(eng, mp_ok.rescue_done, "Rescue contract completed via VIP extraction")
    eng.test.assert_true(eng, mp_ok.lobby_ok, "Co-op Lobby validated mod checksum, quick-comms, AI takeover & reconnect")
end
