hook.Add("Update", "Workshop.offer", function()
    if view.menu == "workshop" and (not view.data.station or view.player.hp <= 0) then
        ui.send("menu", {name = ""})
    end
    if not view.data.station then return end
    for _, station in ipairs(ecs.query({"Position", "Object", "Station"})) do
        if station.Object.prefab == view.data.station then
            ui.interaction(station.id, view.data.station == "inn" and "Cook at the inn" or "Craft / salvage")
        end
    end
end)

hook.Add("Interact", "Workshop.open", function(id)
    local station = ecs.find(id)
    if station.Station and station.Object.prefab == view.data.station then
        ui.send("menu", {name = "workshop"})
    end
end)

ui.receive("screen.ready", function()
    ui.send("recipes", {forge = shared.forge, inn = shared.kitchen, salvage = shared.salvage})
end)
