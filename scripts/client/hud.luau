local gold = "ffce67"
local leaf = "55ebbd"
local ivory = "fff3d7"
local ink = "101e1bf2"

hook.Add("Draw", "Town.hud", function()
    if view.hudHidden then return end
    local h = view.hud
    local cx = view.width / 2
    local y = view.height - 72
    local width = math.min(320, view.width - 36)
    local x = cx - width / 2
    draw.rect(x, y, width, 56, ink)
    draw.line(x, y, x + width, y, "a3854e")
    draw.circle(x + 26, y + 28, 19, gold)
    draw.circle(x + 26, y + 28, 17, "213932")
    draw.label(x + 7, y + 34, 38, h.level, 16, ivory, "center")
    local tint = h.hp <= h.maxHp * 0.3 and "ff745e" or leaf
    draw.text(x + 56, y + 21, h.hp .. " / " .. h.maxHp .. " HP", 14, ivory)
    if h.coins >= 0 then
        draw.label(x + width - 114, y + 21, 100, h.coins .. " gold", 13, gold, "right")
    end
    draw.progress(x + 56, y + 29, width - 70, 8, h.hp / math.max(1, h.maxHp), "364c45", tint)
    draw.progress(x + 56, y + 42, width - 70, 3, h.xp / math.max(1, h.goal), "544733", gold)
    if h.aiming then
        draw.circle(cx, view.height / 2, 4, ink)
        draw.circle(cx, view.height / 2, 2, ivory)
    end
    if h.interaction ~= "" then
        draw.rect(x, y - 44, width, 33, ink)
        draw.label(x, y - 22, width, "[F]   " .. h.interaction, 15, leaf, "center")
    end
    local message = h.notice or h.reward or h.updated
    if message then
        draw.rect(x, y - 84, width, 32, ink)
        draw.label(x + 6, y - 62, width - 12, message, 14, gold, "center")
    end
    for _, tag in ipairs(view.labels) do
        if view.draw_remaining < 82 then break end
        local color = tag.kind == "npc" and leaf or gold
        if tag.kind == "player" then color = tag.color end
        if tag.text ~= "" then
            draw.label(tag.x - 109, tag.y - 8, 220, tag.text, 14, "08120d", "center")
            draw.label(tag.x - 110, tag.y - 9, 220, tag.text, 14, color, "center")
        end
        if tag.maxHp > 0 then
            draw.progress(tag.x - 36, tag.y, 72, 5, tag.hp / tag.maxHp, ink, tag.kind == "player" and leaf or "f08056")
        end
    end
end)

local reply = nil
hook.Add("Dialogue", "Town.talk", function(npc)
    reply = npc.greeting
    ui.open("conversation")
end)

hook.Add("DrawMenu", "Town.conversation", function(menu)
    if menu ~= "conversation" then return end
    local npc = view.dialogue
    local w = math.min(view.width - 24, 500)
    local x = (view.width - w) / 2
    local rows = #npc.choices
    local y = math.max(8, view.height - 204 - rows * 36)
    draw.rect(x, y, w, 178 + rows * 36, ink)
    draw.line(x, y, x + w, y, gold)
    draw.text(x + 18, y + 30, npc.title, 20, gold)
    draw.paragraph(x + 18, y + 58, w - 36, reply, 15, ivory, 4)
    for i, choice in ipairs(npc.choices) do
        draw.button("reply" .. i, x + 16, y + 126 + (i - 1) * 36, w - 32, 31, choice.title, "29463c", ivory, true)
    end
    draw.button("leave", x + 16, y + 126 + rows * 36, w - 32, 32, "Goodbye", "473b28", gold, true)
end)

hook.Add("Click", "Town.answer", function(menu, id)
    if menu ~= "conversation" then return end
    if id == "leave" then ui.close() return end
    for i, choice in ipairs(view.dialogue.choices) do
        if id == "reply" .. i then reply = choice.reply end
    end
end)

hook.Add("DrawCursor", "Town.pointer", function()
    draw.circle(view.mouseX, view.mouseY, 6, ink)
    draw.circle(view.mouseX, view.mouseY, 4, gold)
    draw.circle(view.mouseX, view.mouseY, 2, ivory)
end)

hook.Add("DrawTransition", "Town.journey", function(trip)
    draw.rect(0, 0, view.width, view.height, "10221c")
    local y = view.height / 2
    draw.label(0, y, view.width, trip.destination, 26, gold, "center")
    draw.progress(view.width / 2 - 96, y + 24, 192, 3, trip.progress, "344c39", leaf)
end)

local first = 1
hook.Add("Loot", "Town.search", function()
    first = 1
    ui.open("search")
end)

hook.Add("DrawMenu", "Town.search", function(menu)
    if menu ~= "search" then return end
    local loot = view.loot
    local w = math.min(394, view.width - 24)
    local rows = math.clamp(math.floor((view.height - 164) / 40), 1, 8)
    local height = rows * 40 + 138
    local x = (view.width - w) / 2
    local y = (view.height - height) / 2
    draw.rect(x, y, w, height, ink)
    draw.line(x, y, x + w, y, gold)
    draw.label(x + 18, y + 34, w - 110, loot.title, 19, gold, "left")
    draw.button("leave", x + w - 86, y + 12, 70, 30, "Close", "473b28", ivory, true)
    if loot.loading then return end
    local count = #loot.items
    if first > count then first = math.max(1, first - rows) end
    for i = first, math.min(first + rows - 1, count) do
        local item = loot.items[i]
        draw.button(item.id, x + 16, y + 54 + (i - first) * 40, w - 32, 35, item.name, "29463c", ivory, true)
    end
    if count == 0 then draw.label(x, y + 82, w, "Empty", 15, ivory, "center") end
    local bottom = y + height
    draw.text(x + 18, bottom - 55, loot.feedback, 14, gold)
    draw.text(x + 18, bottom - 22, "[Tab]   Manage items", 14, leaf)
    draw.button("prev", x + w - 106, bottom - 42, 40, 30, "<", "29463c", ivory, first > 1)
    draw.button("next", x + w - 60, bottom - 42, 40, 30, ">", "29463c", ivory, first + rows <= count)
end)

hook.Add("Click", "Town.take", function(menu, id)
    if menu ~= "search" then return end
    local rows = math.clamp(math.floor((view.height - 164) / 40), 1, 8)
    if id == "leave" then ui.close()
    elseif id == "prev" then first = math.max(1, first - rows)
    elseif id == "next" then first += rows
    else ui.takeLoot(id) end
end)
