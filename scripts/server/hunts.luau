hook.Add("Kill", "Camp.boars", function(player, kind)
    if kind ~= "boar" then return end
    local hunted = (ecs.read("hunted") or 0) + 1
    ecs.save("hunted", hunted)
    if hunted % 10 == 0 then
        player:notice("The camp has hunted " .. hunted .. " boars")
    end
end)

hook.Add("Step", "Camp.visitors", function(tick, players, world)
    for _, player in ipairs(players) do
        player.view = {x = player.x, z = player.z}
        if player.hp > 0 and player.zones.camp then
            player.view.hunts = world.hunted or 0
        end
    end
end)
