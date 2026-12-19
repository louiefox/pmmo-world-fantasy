hook.Add("Draw", "Town.location", function()
    local area = view.data.area
    local station = view.data.station
    local food = view.items.jerky or 0
    if area then
        draw.rect(16, 80, 206, 36, "172622ed")
        draw.rect(16, 80, 4, 36, "ffce67")
        draw.text(32, 103, area, 15, "ffce67")
    end
    if station then
        draw.text(24, 139, station == "inn" and "[C] Cook at the inn" or "[C] Craft / salvage", 16, "a9f6da")
    elseif view.data.hunts then
        draw.text(24, 139, "Boars hunted   " .. view.data.hunts, 15, "fff3d7")
    end
    if food > 0 then draw.text(24, 165, "[H] Jerky   x" .. food, 15, "fff3d7") end
end)
