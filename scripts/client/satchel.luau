local pending = nil
local latest = 0
local resultEvent = "action.result"

local function integer(n, max)
    return type(n) == "number" and n >= 0 and n <= max and n % 1 == 0
end

local function finish(id, ok, reason)
    if pending ~= id then return end
    pending = nil
    ui.send(resultEvent, {requestId = id, ok = ok, reason = reason})
end

local function begin(request, event)
    if type(request) ~= "table" then return false end
    local id = request.requestId
    if not integer(id, 4294967295) or id <= latest or pending then return false end
    pending = id
    latest = id
    resultEvent = event
    return true
end

local revision = 0
local function snapshot()
    if not view.menu then return end
    revision += 1
    ui.send("inventory", {revision = revision, storage = view.storage, loot = view.loot, profile = view.profile,
        equipped = view.equipped, pending = pending, data = {station = view.data.station,
            partner = view.data.partner, peer = view.data.peer, version = view.data.version, incoming = view.data.incoming,
            active = view.data.active, confirmed = view.data.confirmed, accepted = view.data.accepted,
            asking = view.data.asking, payment = view.data.payment,
            item1 = view.data.item1, item2 = view.data.item2, item3 = view.data.item3, item4 = view.data.item4,
            item5 = view.data.item5, item6 = view.data.item6,
            kind1 = view.data.kind1, kind2 = view.data.kind2, kind3 = view.data.kind3, kind4 = view.data.kind4,
            kind5 = view.data.kind5, kind6 = view.data.kind6}})
end

local function open()
    if view.player.hp <= 0 then return end
    ui.send("menu", {name = "inventory"})
    ui.storage()
    snapshot()
end

hook.Add("Input", "Gear.open", function(key, down)
    if key == "Tab" and down then open() end
end)
hook.Add("Loot", "Gear.loot", function()
    ui.send("menu", {name = "loot"})
    snapshot()
end)
ui.receive("inventory.open", function()
    if view.menu == "loot" then open() end
end)
ui.receive("menu.close", function()
    ui.send("menu", {name = ""})
end)
hook.Add("Snapshot", "Gear.state", snapshot)
ui.receive("screen.ready", function()
    local catalog = {}
    for kind, item in pairs(view.attachments) do
        table.insert(catalog, {kind = kind, name = item.name or kind, model = item.model or kind,
            rarity = item.rarity or "common", width = item.size[1] or 1, height = item.size[2] or 1,
            slot = item.slot or "", armor = item.armor or 0, rows = item.pack_rows or 0})
    end
    ui.send("catalog", catalog)
    snapshot()
end)

local function findItem(id)
    if view.storage and view.storage.id == 0 then
        for _, item in ipairs(view.storage.entries) do
            if item.id == id then return item end
        end
    end
end

ui.receive("inventory.move", function(m)
    if not begin(m, "inventory.result") then return end
    local item = findItem(m.itemId)
    local slot = m.slot
    local grid = slot == "pack" or slot == "pockets" or (slot == "stash" and view.storage and view.storage.panel)
    if view.menu ~= "inventory" or not item or view.storage.locked or type(m.itemId) ~= "number"
        or type(slot) ~= "string" or not integer(m.x, 255) or not integer(m.y, 255)
        or type(m.rotated) ~= "boolean" or (not grid and (slot ~= view.attachments[item.kind].slot
        or not table.find(view.profile.layout.slots, slot) or m.x ~= 0 or m.y ~= 0)) then
        finish(m.requestId, false, "Invalid move")
        return
    end
    net.start("move")
    net.writeUInt(m.requestId, 32)
    net.writeDouble(item.id)
    net.writeString(slot)
    net.writeUInt(m.x, 8)
    net.writeUInt(m.y, 8)
    net.writeBool(m.rotated)
    net.send()
end)

ui.receive("loot.take", function(r)
    if not begin(r, "action.result") then return end
    if view.menu ~= "loot" or not view.loot or not view.storage or view.storage.id <= 0 or type(r.id) ~= "string" then
        finish(r.requestId, false, "Container unavailable")
        return
    end
    local found = r.id == "all"
    for _, item in ipairs(view.loot.entries) do
        if item.id == r.id then found = true end
    end
    if not found then
        finish(r.requestId, false, "Container unavailable")
        return
    end
    net.start("loot")
    net.writeUInt(r.requestId, 32)
    net.writeDouble(view.storage.id)
    net.writeString(r.id)
    net.send()
end)

net.receive("actionResult", function()
    local id = net.readUInt(32)
    local ok = net.readBool()
    local reason = net.readString()
    finish(id, ok, reason)
    snapshot()
end)

ui.receive("action.refresh", function(r)
    if not pending or pending ~= r.requestId then
        snapshot()
        return
    end
    net.start("refreshUI")
    net.writeUInt(pending, 32)
    net.send()
end)

hook.Add("Update", "Guild.greet", function()
    if view.menu then return end
    for _, peer in ipairs(ecs.query({"Position", "Player"})) do
        if peer.Player.hp > 0 and vec3.distance(view.player, peer.Position) <= 3 then
            local invite = view.data.peer == peer.Player.id and view.data.incoming
            ui.interaction(peer.id, (invite and "Review trade with " or "Trade with ") .. peer.Player.name)
        end
    end
end)

local function exchange(request)
    net.start("exchange")
    net.writeTable(request)
    net.send()
end

hook.Add("Interact", "Guild.invite", function(id)
    local peer = ecs.find(id)
    if not peer.Player then return end
    open()
    if not view.data.peer then exchange({op = "invite", player = peer.Player.id, requestId = 0}) end
end)

local records = {}
net.receive("exchangeResult", function()
    local id = net.readUInt(32)
    if id == 0 then
        local reason = net.readString()
        if reason ~= "" and view.menu == "inventory" then ui.send("invite", {reason = reason}) end
        return
    end
    if id ~= pending then return end
    if net.readBool() then
        local page = net.readUInt(20)
        local mine = net.readBool()
        records = {}
        for i = 1, net.readUInt(4) do
            local key = net.readString()
            local kind = net.readString()
            local price = net.readUInt(32)
            local own = net.readBool()
            local sold = net.readBool()
            table.insert(records, {id = key, kind = kind, price = price, mine = own, sold = sold})
        end
        ui.send("ledger", {page = page, mine = mine, rows = records})
        finish(id, true, "")
    else
        local ok = net.readBool()
        local reason = net.readString()
        if ok then records = {} end
        finish(id, ok, reason)
    end
    snapshot()
end)

ui.receive("exchange", function(r)
    if not begin(r, "action.result") then return end
    local op = r.op
    local id = r.requestId
    local item = findItem(r.itemId)
    if view.menu ~= "inventory" or not view.storage or view.storage.id ~= 0 then
        finish(id, false, "Open your pack first")
        return
    end
    if view.data.peer then
        if r.version ~= view.data.version then
            finish(id, false, "Review the latest offer")
            return
        end
        if op == "item" and item then
            exchange({requestId = id, op = op, id = item.id, version = r.version})
            return
        elseif op == "amount" and integer(r.amount, 4294967295) then
            exchange({requestId = id, op = op, amount = r.amount, version = r.version})
            return
        elseif op == "cancel" or op == "confirm" or op == "accept" then
            exchange({requestId = id, op = op, version = r.version})
            return
        end
    elseif op == "browse" and type(r.mine) == "boolean" and integer(r.page, 1000000) then
        exchange({requestId = id, op = op, page = r.page, mine = r.mine})
        return
    elseif op == "post" and item and integer(r.price, 4294967295) and r.price > 0 then
        exchange({requestId = id, op = op, id = item.id, kind = item.kind, price = r.price})
        return
    else
        for _, row in ipairs(records) do
            local action = row.sold and "collect" or row.mine and "reclaim" or "buy"
            if row.id == r.record and op == action and row.price == r.price and row.kind == r.kind then
                exchange({requestId = id, op = op, record = row.id, price = row.price, kind = row.kind})
                return
            end
        end
    end
    finish(id, false, "Check the amount or refresh the listing")
end)

ui.receive("quest.track", function(r)
    if not begin(r, "action.result") then return end
    for _, job in ipairs(shared.contracts) do
        if view.menu == "inventory" and r.key == job.key then
            net.start("trackQuest")
            net.writeUInt(r.requestId, 32)
            net.writeString(job.key)
            net.writeBool(view.saved["track_" .. job.key] == false)
            net.send()
            return
        end
    end
    finish(r.requestId, false, "Invalid quest")
end)

ui.receive("workshop.make", function(r)
    if not begin(r, "action.result") then return end
    local station = view.data.station
    local recipes = station == "inn" and shared.kitchen or r.salvage and shared.salvage or shared.forge
    for _, row in ipairs(recipes) do
        if view.menu == "workshop" and station and r.id == row.id then
            net.start("workshop")
            net.writeUInt(r.requestId, 32)
            net.writeString(r.salvage and "break_" .. row.id or row.id)
            net.send()
            return
        end
    end
    finish(r.requestId, false, "Recipe unavailable")
end)
