hook.Add("Draw", "Town.location", function()
    local area = view.data.area
    local food = view.items.jerky or 0
    if area then
        draw.rect(16, 16, 206, 36, "172622ed")
        draw.rect(16, 16, 4, 36, "ffce67")
        draw.text(32, 39, area, 15, "ffce67")
    end
    if view.data.hunts then
        draw.text(24, 75, "Boars hunted   " .. view.data.hunts, 15, "fff3d7")
    end
    if food > 0 then draw.text(24, 99, "[H] Jerky   x" .. food, 15, "fff3d7") end
end)
