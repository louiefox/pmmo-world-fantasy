local gold = "e7c38a"
local leaf = "92c5b7"
local ivory = "fff5dd"
local ink = "111311f5"
local edge = "82745a"
local tile = "2c3530"

local paid = nil
local paidUntil = 0
net.receive("questPaid", function()
    local key = net.readString()
    for _, job in ipairs(shared.contracts) do
        if job.key == key then
            paid = job
            paidUntil = world.time() + 3
            return
        end
    end
end)

hook.Add("Draw", "Town.hud", function()
    if view.hudHidden then return end
    local h = view.hud
    local cx = view.width / 2
    local y = view.height - 88
    local width = math.min(422, view.width - 32)
    local x = cx - width / 2
    local tint = h.hp <= h.maxHp * 0.3 and "f47663" or leaf
    draw.panel(x, y, width, 70, ink, edge)
    draw.circle(x + 37, y + 35, 30, edge)
    draw.circle(x + 37, y + 35, 28, "20231f")
    draw.circle(x + 37, y + 35, 25, gold)
    draw.circle(x + 37, y + 35, 24, "24251f")
    draw.label(x + 14, y + 34, 46, h.level, 23, ivory, "center")
    draw.label(x + 14, y + 48, 46, "LEVEL", 10, leaf, "center")
    local compact = width < 396
    local narrow = width < 344
    draw.icon(x + 89, y + (narrow and 14 or 23), "heart", narrow and 16 or 24, tint)
    draw.label(x + 107, y + (narrow and 19 or 29), 86, h.hp .. " / " .. h.maxHp, compact and 15 or 19, ivory, "left")
    hook.Run("DrawPurse", x + width - 18, y + (narrow and 34 or 29), compact and 12 or 16)
    draw.progress(x + 78, y + 39, width - 96, 9, h.hp / math.max(1, h.maxHp), "303e3a", tint)
    draw.progress(x + 78, y + 54, width - 96, 3, h.xp / math.max(1, h.goal), "504635", gold)
    if h.aiming then
        draw.circle(cx, view.height / 2, 4, ink)
        draw.circle(cx, view.height / 2, 2, ivory)
    end
    if h.interaction ~= "" then
        draw.panel(x + 16, y - 49, width - 32, 39, ink, edge)
        draw.circle(x + 39, y - 30, 13, gold)
        draw.label(x + 26, y - 24, 26, "F", 17, ink, "center")
        draw.label(x + 60, y - 23, width - 90, h.interaction, 18, ivory, "center")
    end
    local message = h.notice or h.reward or h.updated
    if paid and world.time() < paidUntil then
        draw.panel(x, y - 92, width, 34, ink, edge)
        draw.label(x + 14, y - 70, width - 134, paid.title .. " complete", 14, leaf, "left")
        hook.Run("DrawMoney", x + width - 14, y - 70, paid.reward, 15)
    elseif message then
        draw.panel(x, y - 92, width, 34, ink, edge)
        draw.label(x + 8, y - 70, width - 16, message, 14, gold, "center")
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
            draw.progress(tag.x - 36, tag.y, 72, 5, tag.hp / tag.maxHp, ink, tag.kind == "player" and leaf or "dc7356")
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
    draw.rect(0, 0, view.width, view.height, "090b093f")
    draw.panel(x, y, w, 178 + rows * 36, ink, edge)
    draw.icon(x + 34, y + 28, "oath", 34, gold)
    draw.label(x + 60, y + 35, w - 78, npc.title, 24, ivory, "left")
    draw.paragraph(x + 20, y + 60, w - 40, reply, 15, ivory, 4)
    for i, choice in ipairs(npc.choices) do
        draw.button("reply" .. i, x + 16, y + 126 + (i - 1) * 36, w - 32, 31, choice.title, tile, ivory, true)
    end
    draw.button("leave", x + 16, y + 126 + rows * 36, w - 32, 32, "Goodbye", "393125", gold, true)
end)

hook.Add("Click", "Town.answer", function(menu, id)
    if menu ~= "conversation" then return end
    if id == "leave" then ui.close() return end
    for i, choice in ipairs(view.dialogue.choices) do
        if id == "reply" .. i then reply = choice.reply end
    end
end)

hook.Add("DrawCursor", "Town.pointer", function(menu)
    if menu == "satchel" then hook.Run("SatchelCursor") end
    draw.icon(view.mouseX + 10, view.mouseY + 10, "point", 24, ivory)
end)

hook.Add("DrawTransition", "Town.journey", function(trip)
    draw.rect(0, 0, view.width, view.height, "10120f")
    local y = view.height / 2
    local x = view.width / 2
    draw.circle(x, y - 50, 63 + math.sin(trip.elapsed * 3) * 2, "413c2e")
    draw.circle(x, y - 50, 60, "1e201b")
    draw.icon(x, y - 50, "oath", 98, gold)
    draw.label(12, y + 52, view.width - 24, trip.destination, 32, ivory, "center")
    draw.progress(x - 112, y + 78, 224, 3, trip.progress, "40392e", leaf)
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
    local count = #loot.entries
    local height = math.clamp(count, 1, rows) * 40 + 138
    local x = (view.width - w) / 2
    local y = (view.height - rows * 40 - 138) / 2
    draw.rect(0, 0, view.width, view.height, "090b0973")
    draw.panel(x, y, w, height, ink, edge)
    draw.icon(x + 32, y + 27, "crown_coin", 25, gold)
    draw.label(x + 56, y + 35, w - 150, loot.title, 22, ivory, "left")
    draw.button("leave", x + w - 86, y + 12, 70, 30, "Close", "393125", gold, true)
    if loot.loading then
        draw.label(x, y + 82, w, "Searching...", 17, leaf, "center")
        return
    end
    if count <= rows then first = 1
    elseif first > count then first = math.max(1, first - rows) end
    for i = first, math.min(first + rows - 1, count) do
        local item = loot.entries[i]
        local info = view.attachments and view.attachments[item.kind]
        draw.button(item.id, x + 16, y + 54 + (i - first) * 40, w - 32, 35, info.name, tile, info and info.tint or ivory, true)
    end
    if count == 0 then draw.label(x, y + 82, w, "Empty", 15, ivory, "center") end
    local bottom = y + height
    draw.line(x + 18, bottom - 79, x + w - 18, bottom - 79, edge)
    draw.label(x + 18, bottom - 55, w - 36, loot.feedback, 14, gold, "left")
    draw.text(x + 18, bottom - 22, "[Tab]   Manage items", 14, leaf)
    if count > rows then
        draw.button("prev", x + w - 106, bottom - 42, 40, 30, "<", tile, ivory, first > 1)
        draw.button("next", x + w - 60, bottom - 42, 40, 30, ">", tile, ivory, first + rows <= count)
    end
end)

local function take(id)
    if not view.storage or view.storage.id <= 0 then return end
    net.start("loot")
    net.writeDouble(view.storage.id)
    net.writeString(id)
    net.send()
end

hook.Add("MenuKey", "Loot.takeAll", function(menu, key)
    if menu == "search" and key == "F" then take("all") end
end)

hook.Add("Click", "Town.take", function(menu, id)
    if menu ~= "search" then return end
    local rows = math.clamp(math.floor((view.height - 164) / 40), 1, 8)
    if id == "leave" then ui.close()
    elseif id == "prev" then first = math.max(1, first - rows)
    elseif id == "next" then first += rows
    else take(id) end
end)
