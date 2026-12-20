hook.Add("Draw", "Town.location", function()
    if view.hudHidden then return end
    local area = view.data.area
    local food = view.profile.counts.jerky or 0
    if not area and not view.data.hunts and food <= 0 then return end
    local radius = math.clamp(math.floor((view.width - 240) / 2), 48, 100)
    local width = math.min(244, view.width - 48 - radius * 2)
    local height = 54
    if view.data.hunts then height += 26 end
    if food > 0 then height += 26 end
    draw.panel(16, 16, width, height, "111311e8", "82745a")
    draw.icon(46, 43, "oath", 38, "e7c38a")
    draw.label(72, 50, width - 68, area or "Wilderness", width < 216 and 17 or 20, "fff5dd", "left")
    local y = 84
    if view.data.hunts then
        draw.icon(46, y - 5, "paw", 16, "92c5b7")
        draw.text(72, y, "Boars hunted", 13, "bcb7a9")
        draw.label(16, y, width - 18, view.data.hunts, 17, "fff5dd", "right")
        y += 26
    end
    if food > 0 then
        draw.text(35, y, "[H]", 13, "e7c38a")
        draw.text(72, y, "Jerky", 13, "bcb7a9")
        draw.label(16, y, width - 18, "x" .. food, 17, "fff5dd", "right")
    end
end)
