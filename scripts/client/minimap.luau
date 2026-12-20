local function map()
    if view.menu then return end
    local markers = {}
    for _, station in ipairs(ecs.query({"Position", "Station"})) do
        table.insert(markers, {x = station.Position.x, z = station.Position.z, icon = station.Station.icon})
    end
    for _, gate in ipairs(ecs.query({"Position", "Portal"})) do
        table.insert(markers, {x = gate.Position.x, z = gate.Position.z, icon = "portal"})
    end
    for _, actor in ipairs(ecs.nearby(view.player, 30, {"Actor"})) do
        if actor.NPC or actor.Health then
            table.insert(markers, {x = actor.Position.x, z = actor.Position.z, icon = actor.NPC and "npc" or "paw"})
        end
    end
    local town = ecs.find("town")
    ui.send("minimap", {x = view.player.x, z = view.player.z, yaw = view.yaw, limit = view.map.field_limit,
        markers = markers, town = town.Position, radius = math.min(town.Trigger.width or 0, town.Trigger.depth or 0) / 2})
end
ui.receive("screen.ready", map)
hook.Add("Present", "Town.map", map)
