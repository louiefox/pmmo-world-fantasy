local gold = "e7c38a"
local mint = "92c5b7"
local ivory = "fff5dd"
local ink = "141512"
local edge = "82745a"
local tile = "2c3530"
local brown = "443625"
local selected = nil
local rotated = false
local mode = "pack"
local page = 0
local mine = false
local records = nil
local feedback = ""
local review = ""
local trading = false
local rarities = {
    common = {fill = "494c4f", accent = "dadbd8"},
    uncommon = {fill = "275539", accent = "87df97"},
    rare = {fill = "254f80", accent = "87c4ff"},
    epic = {fill = "603780", accent = "d7a3ff"},
}

local function rarity(info)
    return rarities[info.rarity or "common"] or rarities.common
end

local function exchange(request)
    net.start("exchange")
    net.writeTable(request)
    net.send()
end

local copper = "e38a57"
local yellow = "ffda67"
local silver = "d4e1f0"

local function coin(right, y, amount, tint, size)
    local w = draw.measure(amount, size).width
    draw.icon(right-size/2, y-size*0.35, "crown_coin", size+2, tint)
    draw.label(right-size-6-w, y, w, amount, size, ivory, "right")
    return right-size-w-14
end

local function money(right, y, total, size)
    local g = math.floor(total / 10000)
    local s = math.floor(total / 100) % 100
    local c = total % 100
    if c > 0 or total == 0 then right = coin(right, y, c, copper, size) end
    if s > 0 then right = coin(right, y, s, silver, size) end
    if g > 0 then coin(right, y, g, yellow, size) end
end

local function purse(right, y, size)
    right = coin(right, y, view.saved.copper or 0, copper, size)
    right = coin(right, y, view.saved.silver or 0, silver, size)
    coin(right, y, view.saved.gold or 0, yellow, size)
end

hook.Add("DrawPurse", "Guild.purse", purse)
hook.Add("DrawMoney", "Guild.money", money)

local gesture = nil
local dragTurn = false
local snapped = false

local function findItem(id)
    if not view.storage then return end
    for _, item in ipairs(view.storage.entries) do
        if "i" .. item.id == id then return item end
    end
end

local function dragging()
    if mode ~= "pack" or not view.drag then return end
    local item = findItem(view.drag.id)
    if item and gesture ~= view.drag then
        gesture = view.drag
        dragTurn = item.rotated
        if selected and selected.id == item.id then dragTurn = rotated end
    end
    return item
end

local function dimensions(item, turn)
    local size = view.attachments[item.kind].size
    return size[turn and 2 or 1], size[turn and 1 or 2]
end

-- Keep the grabbed cell under the cursor through rotation and grid changes.
local function origin(item, x, y)
    local w, h = dimensions(item, item.rotated)
    local dx = math.floor(view.drag.grabX*w)
    local dy = math.floor(view.drag.grabY*h)
    if dragTurn == item.rotated then return x-dx, y-dy end
    if dragTurn then return x-(h-1-dy), y-dx end
    return x-dy, y-(w-1-dx)
end

local function ghost(item, x, y, w, h, tint)
    local info = view.attachments[item.kind]
    draw.rect(x, y, w, h, tint .. "cf")
    draw.rect(x+2, y+2, w-4, h-4, rarity(info).fill .. "ef")
    draw.model(x+w/2, y+h/2, info.model, math.min(w,h)-6, dragTurn)
end

local function dragPreview()
    if snapped then return end
    local item = dragging()
    if not item then return end
    local w, h = dimensions(item, dragTurn)
    local x = view.mouseX+12
    local y = view.mouseY+12
    if x+w*40 > view.width then x = view.mouseX-w*40-12 end
    if y+h*40 > view.height then y = view.mouseY-h*40-12 end
    ghost(item, x, y, w*40, h*40, gold)
end

local function open(tab)
    selected = nil
    feedback = ""
    review = ""
    trading = false
    mode = tab
    ui.open("satchel")
    ui.storage()
end

hook.Add("Input", "Guild.open", function(key, down)
    if key == "Tab" and down and view.player.hp > 0 then
        open(view.data.peer and "trade" or "pack")
    end
end)

hook.Add("MenuKey", "Guild.keys", function(menu, key)
    if menu == "search" then
        if key == "Tab" then open("pack") end
    elseif menu == "satchel" then
        if key == "Tab" then ui.close()
        elseif key == "R" and dragging() then dragTurn = not dragTurn
        elseif key == "R" and selected then rotated = not rotated end
    end
end)

hook.Add("Update", "Guild.greet", function()
    if view.menu == "satchel" and mode == "trade" then
        if view.data.peer then trading = true
        elseif trading then
            mode = "pack"
            selected = nil
        end
    end
    if view.menu then return end
    for _, peer in ipairs(ecs.query({"Position", "Player"})) do
        if peer.Player.hp > 0 and vec3.distance(view.player, peer.Position) <= 3 then
            local invite = view.data.peer == peer.Player.id and view.data.incoming
            ui.interaction(peer.id, (invite and "Review trade with " or "Trade with ") .. peer.Player.name)
        end
    end
end)

hook.Add("Interact", "Guild.invite", function(id)
    local peer = ecs.find(id)
    if not peer or not peer.Player then return end
    open("trade")
    if not view.data.peer then exchange({op = "invite", player = peer.Player.id}) end
end)

hook.Add("Draw", "Guild.request", function()
    if view.data.incoming and not view.data.active and not view.hudHidden then
        local x = view.width/2 - 186
        draw.panel(x, 20, 372, 44, ink, gold)
        draw.label(x+12, 48, 348, view.data.partner .. " invites you to trade    [Tab]", 17, gold, "center")
    end
end)

local function browse(number, own)
    selected = nil
    page = number
    mine = own
    mode = "auction"
    records = nil
    feedback = "Reading the ledger..."
    exchange({op = "browse", mine = mine, page = page})
end

net.receive("exchangeResult", function()
    review = ""
    if net.readBool() then
        local number = net.readUInt(20)
        local own = net.readBool()
        if number == page and own == mine then
            local rows = {}
            for i = 1, net.readUInt(4) do
                local id = net.readString()
                local kind = net.readString()
                local price = net.readUInt(32)
                local ownListing = net.readBool()
                local sold = net.readBool()
                table.insert(rows, {id = id, kind = kind, price = price, mine = ownListing, sold = sold})
            end
            records = rows
            feedback = ""
        end
    else
        local success = net.readBool()
        feedback = net.readString()
        if success then
            selected = nil
            records = nil
            mode = "pack"
        end
    end
end)

local function contracts(x, weekly)
    draw.panel(x, 122, 450, 493, "20231f", edge)
    draw.icon(x+42, 165, weekly and "oath" or "paw", 32, gold)
    draw.text(x+75, 173, weekly and "Weekly" or "Daily", 26, ivory)
    draw.label(x+184, 170, 240, weekly and "Resets Monday at 00:00 UTC" or "Resets at 00:00 UTC", 14, mint, "right")
    local top = 205
    for _, job in ipairs(shared.contracts) do
        if (job.weekly == true) ~= weekly then continue end
        local count = view.saved[job.key] or 0
        local done = count >= job.goal
        local tracked = view.saved["track_" .. job.key] ~= false
        draw.rect(x+22, top, 406, 178, done and "263b32" or "2d2c24")
        draw.rect(x+22, top, 3, 178, done and mint or edge)
        draw.label(x+44, top+41, 280, job.title, 22, ivory, "left")
        draw.label(x+322, top+41, 84, count .. " / " .. job.goal, 17, mint, "right")
        draw.progress(x+44, top+65, 362, 6, count/job.goal, ink, done and mint or gold)
        draw.text(x+44, top+134, done and "Paid" or "Reward", 16, mint)
        money(x+235, top+134, job.reward, 18)
        if done then
            draw.label(x+230, top+134, 176, "Complete", 18, mint, "right")
        else
            draw.button("track_" .. job.key, x+270, top+106, 136, 42, tracked and "Untrack" or "Track", tracked and brown or tile, tracked and gold or mint, true)
        end
        top += 194
    end
end

local function journal()
    contracts(36, false)
    contracts(514, true)
    draw.label(36, 651, 928, "Tracked quests appear on your HUD until complete. Rewards are paid automatically.", 16, mint, "center")
end

local function offered(id)
    for i = 1, 6 do
        if view.data["item" .. i] == id then return true end
    end
    return false
end

local function fits(item, slot, x, y, w, h, width, height)
    if x < 0 or y < 0 or x+w > width or y+h > height then return false end
    for _, other in ipairs(view.storage.entries) do
        if other.slot ~= slot or other.id == item.id then continue end
        local a, b = dimensions(other, other.rotated)
        if x < other.x+a and other.x < x+w and y < other.y+b and other.y < y+h then return false end
    end
    return true
end

local function itemSlot(item, x, y, w, h, held, match)
    local info = view.attachments[item.kind]
    local active = selected and selected.id == item.id
    local tradingItem = mode == "trade" and offered(item.id)
    if held == item then draw.opacity(0.32) end
    if match or tradingItem or active then
        draw.rect(x-1, y-1, w+2, h+2, active and gold or mint)
    end
    draw.button("i" .. item.id, x, y, w, h, "", rarity(info).fill, ivory, true)
    draw.model(x+w/2, y+h/2, info.model, math.min(w,h)-6, item.rotated)
    if held == item then draw.opacity(1) end
end

local function grid(slot, x, y, width, height, held)
    local cell = height > 5 and 52 or 56
    for row = 0, height - 1 do
        for col = 0, width - 1 do
            draw.button(slot .. ":" .. col .. ":" .. row, x+col*cell, y+row*cell, cell-3, cell-3, "", "20271f", ivory, true)
        end
    end
    for _, item in ipairs(view.storage.entries) do
        if item.slot ~= slot then continue end
        local cols, rows = dimensions(item, item.rotated)
        itemSlot(item, x+item.x*cell, y+item.y*cell, cols*cell-3, rows*cell-3, held, false)
    end
    if not held or not view.hovered then return end
    local target = string.split(view.hovered, ":")
    if target[1] ~= slot or #target ~= 3 then return end
    local col, row = origin(held, tonumber(target[2]), tonumber(target[3]))
    local w, h = dimensions(held, dragTurn)
    local valid = fits(held, slot, col, row, w, h, width, height)
    if col >= 0 and row >= 0 and col+w <= width and row+h <= height then
        ghost(held, x+col*cell, y+row*cell, w*cell-3, h*cell-3, valid and mint or "ff8870")
        snapped = true
    end
end

local equipment = {
    {slot = "chestplate", label = "Jacket", icon = "travel_jacket", x = 36, y = 188},
    {slot = "leggings", label = "Belt", icon = "travel_belt", x = 36, y = 342},
    {slot = "gloves", label = "Gloves", icon = "travel_gloves", x = 388, y = 188},
    {slot = "boots", label = "Boots", icon = "travel_boots", x = 388, y = 342},
    {slot = "main", label = "Weapon", icon = "sword", x = 124, y = 480},
    {slot = "backpack", label = "Backpack", icon = "small_pack", x = 212, y = 480},
    {slot = "shield", label = "Shield", icon = "shield", x = 300, y = 480},
}

hook.Add("SatchelCursor", "Guild.cursor", function()
    if mode ~= "pack" and mode ~= "trade" then return end
    if view.drag then dragPreview() return end
    local box = view.hoverBounds
    if not box then return end
    local item = findItem(view.hovered)
    if not item then return end
    local info = view.attachments[item.kind]
    local accent = rarity(info).accent
    local width = math.min(226, view.width-16)
    local x = box.x+box.width+10
    if x+width > view.width-8 then x = math.max(8, box.x-width-10) end
    local category = string.upper(info.rarity or "common")
    for _, slot in ipairs(equipment) do
        if slot.slot == info.slot then category ..= "   /   " .. slot.label break end
    end
    local detail = ""
    if (info.armor or 0) > 0 then detail = "Armor +" .. info.armor end
    if (info.pack_rows or 0) > 0 then
        if detail ~= "" then detail ..= "      " end
        detail ..= info.pack_rows*view.profile.layout.pack_width .. " cells"
    end
    local height = detail == "" and 75 or 102
    local y = math.clamp(box.y, 8, math.max(8, view.height-height-8))
    draw.panel(x, y, width, height, "141512fa", accent)
    draw.label(x+16, y+31, width-32, info.name, 20, ivory, "left")
    draw.label(x+16, y+56, width-32, category, 13, accent, "left")
    if detail ~= "" then draw.label(x+16, y+83, width-32, detail, 15, mint, "left") end
end)

local function outfit(held)
    local rows = 0
    local armor = 0
    draw.text(36, 129, "Equipment", 23, gold)
    draw.rect(123, 143, 250, 326, edge)
    draw.portrait(123, 143, 250, 326)
    for _, box in ipairs(equipment) do
        local item = nil
        for _, entry in ipairs(view.storage.entries) do
            if entry.slot == box.slot then item = entry break end
        end
        local match = held and view.attachments[held.kind].slot == box.slot
        if item then
            local info = view.attachments[item.kind]
            itemSlot(item, box.x, box.y, 72, 72, held, match)
            armor += info.armor or 0
            if box.slot == view.profile.layout.pack_slot then rows = info.pack_rows end
        else
            draw.button(box.slot, box.x, box.y, 72, 72, "", match and "386455" or tile, ivory, true)
            draw.opacity(0.28)
            draw.model(box.x+36, box.y+36, box.icon, 60)
            draw.opacity(1)
        end
    end
    draw.label(248, 128, 212, armor .. " armor", 17, mint, "right")
    return rows
end

local function pack()
    local held = dragging()
    local rows = outfit(held)
    draw.line(486, 112, 486, 552, edge)
    draw.text(516, 129, "Pockets", 23, gold)
    grid("pockets", 516, 143, 4, 1, held)
    draw.text(516, 229, "Backpack", 23, gold)
    if rows == 0 then draw.text(516, 276, "Equip a pack to carry more.", 16, mint)
    else grid("pack", 516, 240, view.profile.layout.pack_width, rows, held) end
    if selected then
        local current = findItem("i" .. selected.id)
        if not current or current.kind ~= selected.kind or current.slot ~= selected.slot then selected = nil end
    end
    if held or not selected then return end
    local info = view.attachments[selected.kind]
    if mode == "trade" then
        draw.button("offer", 636, 585, 328, 36, offered(selected.id) and "Remove from offer" or "Add to offer", tile, mint, view.data.active)
    elseif selected.slot == "pack" or selected.slot == "pockets" then
        if info.slot then draw.button("equip", 516, 585, 112, 36, "Equip", tile, mint, true) end
        draw.icon(683, 603, "crown_coin", 23, copper)
        draw.textInput("price", 704, 585, 128, 36, "")
        draw.button("post", 840, 585, 124, 36, review == "post" and "Confirm" or "List item", brown, gold, true)
    end
end

local function auction()
    draw.button("public", 36, 116, 150, 37, "Browse", mine and tile or gold, mine and ivory or ink, true)
    draw.button("mine", 194, 116, 150, 37, "My listings", mine and gold or tile, mine and ink or ivory, true)
    draw.button("refresh", 840, 116, 124, 37, "Refresh", tile, mint, true)
    if not records then return end
    for i = 1, math.min(6, #records) do
        local row = records[i]
        local top = 171 + (i-1)*65
        local info = view.attachments[row.kind]
        local caption = row.sold and "Collect" or row.mine and "Reclaim" or "Buy"
        draw.rect(36, top, 928, 60, i % 2 == 0 and tile or "23251e")
        if info then draw.model(68, top+30, info.model, 50) end
        draw.label(108, top+36, 406, info and info.name or row.kind, 18, ivory, "left")
        money(790, top+36, row.price, 17)
        draw.button(row.id, 824, top+12, 125, 36, review == row.id and "Confirm" or caption, brown, gold, true)
    end
    if #records == 0 then draw.label(36, 342, 928, "No listings on this page", 22, mint, "center") end
    draw.button("prev", 780, 582, 44, 35, "<", tile, ivory, page > 0)
    draw.label(824, 606, 96, "Page " .. page+1, 15, mint, "center")
    draw.button("next", 920, 582, 44, 35, ">", tile, ivory, #records > 6)
    draw.label(36, 606, 600, "Select an item in your inventory to list it for sale.", 15, mint, "left")
end

local function trade()
    local d = view.data
    local x = 1010
    draw.panel(x-22, 110, 302, 535, "20231f", edge)
    draw.label(x, 153, 258, d.partner or "Trade", 24, gold, "center")
    if not d.peer then
        draw.label(x, 215, 258, feedback ~= "" and feedback or "Sending invitation...", 15, ivory, "center")
        return
    end
    if not d.active then
        draw.label(x, 221, 258, d.incoming and "Trade with this player?" or "Waiting for acceptance", 19, ivory, "center")
        if d.incoming then draw.button("accept", x, 260, 258, 38, "Accept", mint, ink, true) end
    else
        draw.label(x, 192, 258, d.accepted and "Their offer   /   Confirmed" or "Their offer", 17, mint, "left")
        money(x+258, 220, d.asking, 17)
        for i = 1, 6 do
            local kind = d["kind" .. i]
            if kind then
                local info = view.attachments[kind]
                draw.label(x, 225+23*i, 258, info and info.name or kind, 15, ivory, "left")
            end
        end
        draw.line(x, 380, x+258, 380, edge)
        draw.text(x, 409, "Your offer", 17, mint)
        money(x+258, 435, d.payment, 17)
        draw.icon(x+12, 468, "crown_coin", 22, copper)
        draw.textInput("payment", x+30, 450, 130, 36, "0")
        draw.button("amount", x+168, 450, 90, 36, "Set", tile, gold, true)
        draw.button("confirm", x, 512, 258, 41, d.confirmed and "Confirmed" or "Confirm trade", mint, ink, not d.confirmed)
    end
    draw.button("cancel", x, 574, 258, 38, d.incoming and not d.active and "Decline" or "Cancel", brown, gold, true)
end

local function tab(id, label, x, width)
    local active = mode == id
    local enabled = mode ~= "trade" or (id == "pack" and not view.data.peer)
    draw.button(id, x, 32, width, 42, label, active and gold or tile, active and ink or ivory, enabled)
end

hook.Add("DrawMenu", "Guild.satchel", function(menu)
    if menu ~= "satchel" then return end
    local width = mode == "trade" and 1326 or 1000
    local message = feedback ~= "" and feedback or view.hud.notice
    local actions = selected and (selected.slot == "pack" or selected.slot == "pockets")
    local height = 670
    if mode == "pack" then height = (actions or message) and 634 or 572 end
    draw.rect(0, 0, view.width, view.height, "080b09bd")
    draw.fit(width, 686)
    draw.panel(8, 8, width-16, height, "141512fa", edge)
    tab("pack", "Inventory", 36, 144)
    tab("quests", "Quests", 188, 122)
    tab("auction", "Auction house", 318, 171)
    purse(width-184, 60, 19)
    draw.button("exit", width-151, 33, 115, 40, "Close   Tab", brown, gold, true)
    draw.line(36, 92, width-36, 92, edge)
    snapped = false
    if mode == "quests" then journal() return end
    if mode == "trade" then trade() end
    if mode == "auction" then auction()
    elseif view.storage then pack()
    else draw.text(38, 145, "Opening your pack...", 18, mint) end
    if review == "post" and selected and not view.drag then
        draw.label(36, 609, 237, "Confirm listing price", 15, gold, "left")
        money(460, 609, tonumber(view.values.price) or 0, 16)
    elseif message then
        draw.label(36, mode == "pack" and 609 or 650, mode == "pack" and 450 or 928, message, 15, gold, "left")
    end
end)

local function move(target)
    if not selected or mode ~= "pack" then return end
    local parts = string.split(target, ":")
    local slot = parts[1]
    if slot == "equip" then slot = view.attachments[selected.kind].slot end
    local x, y = 0, 0
    if #parts == 3 then
        x = tonumber(parts[2])
        y = tonumber(parts[3])
        if view.drag and view.drag.id == "i" .. selected.id then
            local col, row = origin(selected, x, y)
            x = col
            y = row
        end
        if x < 0 or y < 0 then feedback = "Not enough space here." return end
    elseif not table.find(view.profile.layout.slots, slot) then return end
    net.start("move")
    net.writeDouble(selected.id)
    net.writeString(slot)
    net.writeUInt(x, 8)
    net.writeUInt(y, 8)
    net.writeBool(rotated)
    net.send()
    selected = nil
end

hook.Add("Drop", "Guild.drop", function(menu, source, target)
    if menu ~= "satchel" or mode ~= "pack" then return end
    local held = dragging() or findItem(source)
    if not held then return end
    selected = held
    rotated = held.rotated
    if view.drag then rotated = dragTurn end
    review = ""
    feedback = ""
    local other = findItem(target)
    move(other and other.slot or target)
end)

hook.Add("Change", "Guild.price", function(menu, id)
    if menu == "satchel" and id == "price" then review = "" end
end)

hook.Add("Click", "Guild.choose", function(menu, id)
    if menu ~= "satchel" then return end
    feedback = ""
    if review ~= id then review = "" end
    if id == "exit" then ui.close() return end
    local item = findItem(id)
    if item then
        if selected and selected.id == item.id then selected = nil
        else
            selected = item
            rotated = item.rotated
        end
        return
    end
    if mode == "trade" then
        if not view.data.peer and id == "pack" then mode = "pack" return end
        local version = view.data.version
        if id == "offer" and selected then
            exchange({op = "item", version = version, id = selected.id})
            selected = nil
        elseif id == "amount" then
            local amount = tonumber(view.values.payment) or -1
            if amount < 0 or amount > 4294967295 or amount % 1 ~= 0 then
                feedback = "Enter a whole number of copper."
                return
            end
            exchange({op = "amount", version = version, amount = amount})
        elseif id == "accept" or id == "confirm" or id == "cancel" then
            exchange({op = id, version = version})
            if id == "cancel" then ui.close() end
        end
    elseif id == "pack" or id == "quests" then
        selected = nil
        mode = id
    elseif mode == "quests" and id ~= "auction" then
        for _, job in ipairs(shared.contracts) do
            if id ~= "track_" .. job.key then continue end
            net.start("trackQuest")
            net.writeString(job.key)
            net.writeBool(view.saved[id] == false)
            net.send()
            return
        end
    elseif id == "auction" or id == "public" then browse(0, false)
    elseif id == "mine" then browse(0, true)
    elseif id == "refresh" then browse(page, mine)
    elseif id == "prev" then browse(page-1, mine)
    elseif id == "next" then browse(page+1, mine)
    elseif mode == "auction" and records then
        for _, row in ipairs(records) do
            if id ~= row.id then continue end
            if review ~= id then review = id return end
            local op = row.sold and "collect" or row.mine and "reclaim" or "buy"
            exchange({op = op, record = row.id, price = row.price, kind = row.kind})
            review = ""
            return
        end
    elseif id == "post" and selected then
        local price = tonumber(view.values.price) or 0
        if price <= 0 or price > 4294967295 or price % 1 ~= 0 then feedback = "Enter a whole number of copper." return end
        if review ~= id then
            review = id
        else
            exchange({op = "post", id = selected.id, kind = selected.kind, price = price})
            review = ""
        end
    else move(id) end
end)
