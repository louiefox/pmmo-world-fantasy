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
local hint = ""

local function exchange(request)
    net.start("exchange")
    net.writeTable(request)
    net.send()
end

local function money(n)
    local g = math.floor(n / 10000)
    local s = math.floor(n / 100) % 100
    return (g > 0 and g .. "g  " or "") .. (s > 0 and s .. "s  " or "") .. n % 100 .. "c"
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

local function journal()
    draw.panel(778, 92, 302, 532, "20231f", edge)
    draw.icon(813, 126, "oath", 34, gold)
    draw.text(841, 135, "Quests", 27, ivory)
    for i, job in ipairs(shared.contracts) do
        local top = 187 + (i-1)*100 + (job.weekly and 30 or 0)
        if i == 1 or i == 3 then
            draw.label(800, top-10, 257, job.weekly and "Weekly   /   Monday 00:00 UTC" or "Daily   /   00:00 UTC", 13, mint, "left")
        end
        local count = view.saved[job.key] or 0
        local done = count >= job.goal
        draw.rect(797, top, 264, 86, done and "263b32" or "2d2c24")
        draw.rect(797, top, 3, 86, done and mint or edge)
        draw.label(812, top+27, 235, job.title, 18, ivory, "left")
        draw.progress(812, top+39, 232, 5, count/job.goal, ink, done and mint or gold)
        draw.label(812, top+69, 116, money(job.reward), 14, gold, "left")
        draw.label(929, top+69, 116, done and "Paid" or count .. " / " .. job.goal, 14, mint, "right")
    end
end

local function offered(id)
    for i = 1, 6 do
        if view.data["item" .. i] == id then return true end
    end
    return false
end

local function grid(slot, x, y, width, height)
    local cell = height > 5 and 46 or 54
    for row = 0, height - 1 do
        for col = 0, width - 1 do
            draw.button(slot .. ":" .. col .. ":" .. row, x+col*cell, y+row*cell, 51, 51, "", "20271f", ivory, true)
        end
    end
    for _, item in ipairs(view.storage.entries) do
        if item.slot ~= slot then continue end
        local info = view.attachments[item.kind]
        local w = info.size[item.rotated and 2 or 1] * cell - 3
        local h = info.size[item.rotated and 1 or 2] * cell - 3
        local left = x + item.x*cell
        local top = y + item.y*cell
        local active = selected and selected.id == item.id
        if view.hovered == "i" .. item.id then
            hint = info.name .. "    /    " .. (info.rarity or "common")
        end
        local tradingItem = mode == "trade" and offered(item.id)
        draw.button("i" .. item.id, left, top, w, h, "", tradingItem and "386455" or active and "745335" or brown, ivory, true)
        draw.model(left+w/2, top+h/2-4, info.model, math.min(w,h)-6, item.rotated)
        draw.rect(left+5, top+h-5, w-10, 2, tradingItem and mint or info.tint)
        if w > 80 then draw.label(left+6, top+h-9, w-12, info.name, 13, ivory, "center") end
    end
end

local function pack()
    draw.text(38, 131, "Equipment", 23, gold)
    local rows = 0
    local found = false
    for i, slot in ipairs(view.profile.layout.slots) do
        local top = 148 + (i-1)*55
        local item = nil
        for _, entry in ipairs(view.storage.entries) do
            if entry.slot == slot then item = entry break end
        end
        local active = item and selected and selected.id == item.id
        draw.button(item and "i" .. item.id or slot, 38, top, 234, 50, "", active and brown or tile, ivory, true)
        local label = view.profile.layout.labels[slot] or slot
        draw.label(94, top+19, 157, string.upper(label), 11, mint, "left")
        if item then
            local info = view.attachments[item.kind]
            if slot == view.profile.layout.pack_slot then rows = info.pack_rows end
            draw.model(65, top+25, info.model, 42)
            draw.label(94, top+39, 161, info.name, 17, ivory, "left")
        else draw.label(94, top+39, 161, "Empty", 14, edge, "left") end
    end
    draw.line(291, 111, 291, 528, edge)
    draw.text(312, 131, "Pockets", 23, gold)
    grid("pockets", 312, 148, 4, 1)
    draw.text(312, 240, "Backpack", 23, gold)
    if rows == 0 then draw.text(312, 277, "Equip a pack to carry more.", 16, mint)
    else grid("pack", 312, 256, 8, rows) end
    if selected then
        for _, item in ipairs(view.storage.entries) do
            if item.id == selected.id and item.kind == selected.kind and item.slot == selected.slot then found = true break end
        end
        if not found then selected = nil end
    end
    draw.line(38, 543, 743, 543, edge)
    if not selected then
        draw.label(38, 576, 700, mode == "trade" and "Choose a carried item to add or remove it from your offer." or "Drag an item or select it, then choose a slot.    [R] Rotate", 16, mint, "left")
        return
    end
    local info = view.attachments[selected.kind]
    local detail = info.name .. "    " .. info.size[rotated and 2 or 1] .. " x " .. info.size[rotated and 1 or 2]
    if (info.armor or 0) > 0 then detail ..= "    Armor +" .. info.armor end
    if (info.pack_rows or 0) > 0 then detail ..= "    " .. info.pack_rows*8 .. " cells" end
    draw.label(38, 578, 318, detail, 16, ivory, "left")
    if mode == "trade" then
        draw.button("offer", 414, 554, 328, 36, offered(selected.id) and "Remove from offer" or "Add to offer", tile, mint, view.data.active)
    elseif selected.slot == "pack" or selected.slot == "pockets" then
        if info.slot then draw.button("equip", 365, 554, 87, 36, "Equip", tile, mint, true) end
        draw.text(465, 578, "Copper", 14, gold)
        draw.textInput("price", 524, 554, 102, 36, "")
        draw.button("post", 632, 554, 110, 36, review == "post" and "Confirm" or "List item", brown, gold, true)
    end
end

local function auction()
    draw.button("public", 38, 112, 150, 37, "Browse", mine and tile or gold, mine and ivory or ink, true)
    draw.button("mine", 195, 112, 150, 37, "My listings", mine and gold or tile, mine and ink or ivory, true)
    draw.button("refresh", 615, 112, 124, 37, "Refresh", tile, mint, true)
    if not records then return end
    for i = 1, math.min(6, #records) do
        local row = records[i]
        local top = 167 + (i-1)*61
        local info = view.attachments[row.kind]
        local caption = row.sold and "Collect" or row.mine and "Reclaim" or "Buy"
        draw.rect(38, top, 701, 56, i % 2 == 0 and tile or "23251e")
        if info then draw.model(68, top+28, info.model, 46) end
        draw.label(108, top+34, 237, info and info.name or row.kind, 18, ivory, "left")
        draw.label(350, top+34, 224, money(row.price), 16, gold, "right")
        draw.button(row.id, 601, top+10, 125, 36, review == row.id and "Confirm" or caption, brown, gold, true)
    end
    if #records == 0 then draw.label(38, 332, 701, "No listings on this page", 22, mint, "center") end
    draw.button("prev", 554, 552, 44, 35, "<", tile, ivory, page > 0)
    draw.label(598, 576, 96, "Page " .. page+1, 15, mint, "center")
    draw.button("next", 694, 552, 44, 35, ">", tile, ivory, #records > 6)
    draw.label(38, 575, 485, "Select an item in your inventory to list it for sale.", 15, mint, "left")
end

local function trade()
    local d = view.data
    draw.panel(778, 92, 302, 532, "20231f", edge)
    draw.label(801, 137, 255, d.partner or "Trade", 24, gold, "center")
    if not d.peer then
        draw.label(796, 215, 267, feedback ~= "" and feedback or "Sending invitation...", 15, ivory, "center")
        return
    end
    if not d.active then
        draw.label(796, 221, 267, d.incoming and "Trade with this player?" or "Waiting for acceptance", 19, ivory, "center")
        if d.incoming then draw.button("accept", 800, 260, 258, 38, "Accept", mint, ink, true) end
    else
        draw.label(800, 177, 255, d.accepted and "Their offer   /   Confirmed" or "Their offer", 17, mint, "left")
        draw.label(800, 205, 255, money(d.asking), 17, gold, "left")
        for i = 1, 6 do
            local kind = d["kind" .. i]
            if kind then
                local info = view.attachments[kind]
                draw.label(802, 208+23*i, 250, info and info.name or kind, 15, ivory, "left")
            end
        end
        draw.line(800, 360, 1058, 360, edge)
        draw.label(800, 390, 255, "Yours   /   " .. money(d.payment), 17, gold, "left")
        draw.label(800, 414, 255, "Highlighted items and copper", 14, mint, "left")
        draw.textInput("payment", 800, 427, 139, 36, "0")
        draw.button("amount", 947, 427, 111, 36, "Set copper", tile, gold, true)
        draw.button("confirm", 800, 493, 258, 41, d.confirmed and "Confirmed" or "Confirm trade", mint, ink, not d.confirmed)
    end
    draw.button("cancel", 800, 552, 258, 38, d.incoming and not d.active and "Decline" or "Cancel", brown, gold, true)
end

hook.Add("DrawMenu", "Guild.satchel", function(menu)
    if menu ~= "satchel" then return end
    draw.rect(0, 0, view.width, view.height, "080b09bd")
    draw.fit(1100, 650)
    draw.panel(8, 8, 1084, 634, "141512fa", edge)
    draw.icon(51, 53, "crown_coin", 36, gold)
    draw.button("pack", 88, 32, 146, 42, "Inventory", mode == "pack" and gold or tile, mode == "pack" and ink or ivory, mode ~= "trade" or not view.data.peer)
    draw.button("auction", 241, 32, 171, 42, "Auction house", mode == "auction" and gold or tile, mode == "auction" and ink or ivory, mode ~= "trade")
    draw.label(438, 60, 478, (view.saved.gold or 0) .. " gold     " .. (view.saved.silver or 0) .. " silver     " .. (view.saved.copper or 0) .. " copper", 19, gold, "right")
    draw.button("exit", 950, 33, 115, 40, "Close   Tab", brown, gold, true)
    draw.line(36, 92, 742, 92, edge)
    hint = ""
    if mode == "trade" then trade() else journal() end
    if mode == "auction" then auction()
    elseif view.storage then pack()
    else draw.text(38, 145, "Opening your pack...", 18, mint) end
    draw.label(38, 617, 706, feedback ~= "" and feedback or view.hud.notice or hint, 15, gold, "left")
end)

local function findItem(id)
    if not view.storage then return end
    for _, item in ipairs(view.storage.entries) do
        if "i" .. item.id == id then return item end
    end
end

local function move(target)
    if not selected or mode ~= "pack" then return end
    local parts = string.split(target, ":")
    local slot = parts[1]
    if slot == "equip" then slot = view.attachments[selected.kind].slot end
    if #parts == 3 or table.find(view.profile.layout.slots, slot) then
        net.start("move")
        net.writeDouble(selected.id)
        net.writeString(slot)
        net.writeUInt(tonumber(parts[2]) or 0, 8)
        net.writeUInt(tonumber(parts[3]) or 0, 8)
        net.writeBool(rotated)
        net.send()
        selected = nil
    end
end

hook.Add("Drop", "Guild.drop", function(menu, source, target)
    if menu ~= "satchel" or mode ~= "pack" then return end
    selected = findItem(source)
    review = ""
    if not selected then return end
    rotated = selected.rotated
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
    elseif id == "pack" then
        selected = nil
        mode = "pack"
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
            feedback = "List " .. view.attachments[selected.kind].name .. " for " .. money(price) .. "?"
        else
            exchange({op = "post", id = selected.id, kind = selected.kind, price = price})
            review = ""
        end
    else move(id) end
end)
