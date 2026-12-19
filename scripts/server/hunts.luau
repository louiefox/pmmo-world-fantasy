local rareArmour = {
    {"viking_leggings", "Viking leggings"},
    {"spiked_pads", "Spiked pads"},
    {"fur_boots", "Fur boots"},
}

hook.Add("Kill", "Town.rareArmour", function(player, kind)
    if kind ~= "skeleton" then return end
    local item = rareArmour[math.random(12)]
    if not item then return end
    if player:giveItem(item[1]) then
        player:notice("Recovered " .. item[2])
    else
        player:notice("No room for " .. item[2])
    end
end)

hook.Add("Kill", "Town.boars", function(player, kind)
    if kind ~= "boar" then return end
    local hunted = (ecs.read("hunted") or 0) + 1
    ecs.save("hunted", hunted)
    if hunted % 10 == 0 then
        player:notice("The town has hunted " .. hunted .. " boars")
    end
end)

local places = {
    ridge = "Ridge Outpost", town = "Emberwell Square", meadow = "Briar Meadow", ruins = "The Old Barrows",
    pines = "Greyfang Pines", quarry = "Starfall Quarry",
}
hook.Add("Step", "Town.visitors", function(tick, players, world)
    for _, player in ipairs(players) do
        local view = {}
        player.view = view
        if player.hp > 0 then
            for zone, title in pairs(places) do
                if player:inside(zone) then
                    view.area = title
                    if zone == "town" then
                        view.hunts = world.hunted or 0
                        if player:inside("forge") then view.station = "forge" end
                        if player:inside("inn") then view.station = "inn" end
                    end
                    break
                end
            end
        end
    end
end)

hook.Add("Death", "Return.start", function(player)
    if not player:timer("return", 1.5) then player:respawn() end
end)

hook.Add("Timer", "Return.finish", function(player, id)
    if id == "return" then player:respawn() end
end)

ecs.on("Died", {"ReturnDelay"}, function(actor)
    local id = actor.id
    local scheduled = world.after(id, actor:get("ReturnDelay").seconds, function()
        local dead = ecs.find(id)
        if dead and dead:has("Dead") then dead:respawn() end
    end)
    if not scheduled then actor:respawn() end
end)
