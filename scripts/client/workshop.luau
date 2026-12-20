local page = 1
local selected = ""
local mint = "85e4bf"
local gold = "ffce67"
local ink = "152423"
local pale = "fff3d7"
local tile = "2d4743"

hook.Add("Update", "Workshop.offer", function()
    if not view.data.station then return end
    for _, station in ipairs(ecs.query({"Position", "Object", "Station"})) do
        if station.Object.prefab == view.data.station then
            ui.interaction(station.id, view.data.station == "inn" and "Cook at the inn" or "Craft / salvage")
        end
    end
end)

hook.Add("Interact", "Workshop.open", function(id)
    local station = ecs.find(id)
    if not station or not station.Station or station.Object.prefab ~= view.data.station then return end
    selected = ""
    page = 1
    ui.open("craft")
end)

hook.Add("Update", "Workshop.leave", function()
    if (view.menu == "craft" or view.menu == "salvage") and not view.data.station then ui.close() end
end)

hook.Add("DrawMenu", "Workshop.menu", function(menu)
    if menu ~= "craft" and menu ~= "salvage" then return end
    local inn = view.data.station == "inn"
    local salvage = menu == "salvage"
    local rows = inn and shared.kitchen or salvage and shared.salvage or shared.forge
    local w = math.min(570, view.width - 24)
    local h = inn and 226 or math.min(470, view.height - 24)
    local x = (view.width - w) / 2
    local y = (view.height - h) / 2
    local step = (h - 160) / (inn and 1 or 6)
    draw.rect(0, 0, view.width, view.height, "091011ab")
    draw.rect(x, y, w, h, ink)
    draw.rect(x, y, w, 3, gold)
    draw.text(x+20, y+34, inn and "The Copper Kettle" or "Ember Forge", 22, gold)
    draw.button("close", x+w-90, y+12, 72, 30, "Close", tile, pale, true)
    if inn then
        draw.text(x+20, y+75, "Press H on the trail to eat one portion.", 15, pale)
    else
        draw.button("craft", x+20, y+54, 104, 32, "Craft", salvage and tile or mint, salvage and pale or ink, true)
        draw.button("salvage", x+130, y+54, 104, 32, "Salvage", salvage and mint or tile, salvage and ink or pale, true)
    end
    local total = 0
    for _, row in ipairs(rows) do
        local id = row.id
        local count = view.items[id] or 0
        if salvage and view.equipped[row.slot] == id then count -= 1 end
        if not salvage or count > 0 then
            total += 1
            local i = total - (page-1)*6
            if i >= 1 and i <= 6 then
                local top = y+97+(i-1)*step
                local ready = true
                local detail = ""
                local label = row.label
                local verb = inn and "Cook" or "Craft"
                if salvage then
                    label ..= "   x" .. count
                    detail = "Yield   1 " .. row.yieldKind
                    id = "break_" .. id
                    ready = id ~= "break_sword" or view.items.sword > 1
                    verb = ready and (selected == id and "Confirm" or "Salvage") or "Protected"
                else
                    local have = view.items[row.material] or 0
                    detail = row.material .. "  " .. have .. "/" .. row.amount
                    ready = have >= row.amount
                    if row.secondary then
                        local extra = view.items[row.secondary] or 0
                        detail ..= "     " .. row.secondary .. "  " .. extra .. "/" .. row.extra
                        ready = ready and extra >= row.extra
                    end
                end
                draw.rect(x+18, top, w-36, step-4, "223734")
                draw.text(x+30, top+step*0.38, label, 15, pale)
                draw.text(x+30, top+step*0.77, detail, 13, ready and mint or "e2ae90")
                draw.button(id, x+w-124, top+4, 100, step-12, verb, salvage and gold or mint, ink, ready)
            end
        end
    end
    local pages = math.max(1, math.ceil(total / 6))
    page = math.min(page, pages)
    if total == 0 then draw.text(x+24, y+134, "No spare equipment in your pack or pockets.", 15, pale) end
    draw.text(x+20, y+h-25, salvage and "Equipped gear is safe" or "Materials   held / needed", 14, mint)
    if pages > 1 then
        draw.button("prev", x+w-168, y+h-46, 42, 32, "<", tile, pale, page > 1)
        draw.text(x+w-110, y+h-25, page .. " / " .. pages, 15, pale)
        draw.button("next", x+w-62, y+h-46, 42, 32, ">", tile, pale, page < pages)
    end
end)

hook.Add("Click", "Workshop.choose", function(menu, id)
    if menu ~= "craft" and menu ~= "salvage" then return end
    if id == "close" then ui.close()
    elseif id == "prev" then page -= 1
    elseif id == "next" then page += 1
    elseif id == "craft" then
        page = 1
        ui.open("craft")
    elseif id == "salvage" then
        page = 1
        ui.open("salvage")
    elseif menu == "salvage" and selected ~= id then
        selected = id
        return
    else
        net.send("workshop", {action = id})
    end
    selected = ""
end)
