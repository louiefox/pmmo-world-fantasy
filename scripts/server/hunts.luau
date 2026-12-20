ecs.on("Spawned", {"Actor", "Appearance"}, function(actor)
    if actor:has("BodyShape") then return end
    actor:set("BodyShape", {
        build = math.random(0, 100),
        fullness = math.random(0, 100),
    })
end)

ecs.on("Spawned", {"Patrol", "Movement"}, function(actor)
    local home = actor:get("Home")
    local yaw = (math.random() * 2 - 1) * math.pi
    actor:set("Position", {x = home.x, z = home.z, yaw = yaw})

    -- Starting at home makes the first pause apply before taking a step.
    local movement = actor:get("Movement")
    movement.pause *= 0.35 + math.random() * 1.4
    actor:set("Movement", movement)
    local route = {home}
    local radius = actor:get("Patrol").radius
    local count = math.random(3, 5)
    local turn = (math.random(2) == 1 and -1 or 1) * 2 * math.pi / count
    for i = 1, count do
        local distance = radius * (0.6 + 0.4 * math.random())
        local point = {x = home.x - math.sin(yaw) * distance, z = home.z - math.cos(yaw) * distance}
        route[#route + 1] = world.randomWalkablePoint(point, radius * 0.2) or home
        yaw += turn
    end
    actor:patrol(route)
end)

local rareArmour = {
    {"warden_belt", "Warden belt"},
    {"warden_gloves", "Warden gloves"},
    {"warden_boots", "Warden boots"},
}

hook.Add("Kill", "Town.rareArmour", function(player, kind)
    if kind ~= "skeleton" then return end
    local item = rareArmour[math.random(12)]
    if not item then return end
    if shared.grant(player, item[1]) then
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
