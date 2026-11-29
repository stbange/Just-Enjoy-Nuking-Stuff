-- Example external mod for Just Enjoy Nuking Stuff (J.E.N.S.)
-- Launch with: ./engine/build/engine --repo-root engine --game game --mod mods/big_bada_boom
eng.mod.on("jens:init_data", function(data)
    if data and data.weapons and data.weapons.mini_nuke then
        data.weapons.mini_nuke.blast_radius = 15.0
        data.weapons.mini_nuke.damage = 140.0
    end
    if data and data.crew then
        for i = 1, #data.crew do
            data.crew[i].start_nukes = (data.crew[i].start_nukes or 2) + 2
        end
    end
    eng.log.info("Mod 'big_bada_boom' loaded: +2 Mini-Nukes & bigger voxel craters!")
end)
