local pending = nil
local latest = 0
local handlers, menus = {}, nil
local function feedback(message)
    for _,section in ipairs({menus.pack,menus.loot,menus.workshop}) do
        section.feedback.text = message
        section.feedback.visible = message ~= ""
    end
end
local function request(action, data)
    if pending then return end
    data.requestId = latest + 1
    handlers[action](data)
end

local function integer(n, max)
    return type(n) == "number" and n >= 0 and n <= max and n % 1 == 0
end

local function finish(id, ok, reason)
    if pending ~= id then return end
    pending = nil
    world.cancel("Gear.timeout")
    if reason == "" and not ok then reason = "Rejected" end
    feedback(reason or "")
    if ok then menus.reset() end
end

local function begin(request)
    if type(request) ~= "table" then return false end
    local id = request.requestId
    if not integer(id, 4294967295) or id <= latest or pending then return false end
    pending = id
    latest = id
    feedback("")
    world.every("Gear.timeout", 5, function()
        if pending == id then
            feedback("Refreshing result...")
            handlers.refresh({requestId=id})
        end
    end)
    return true
end

local function snapshot()
    menus.update()
end

local function open()
    if view.player.hp <= 0 then return end
    ui.openMenu(menus.pack.root)
    if view.menu == "inventory" then ui.storage() end
end
local c = shared.design.colors
menus = ui.inventory({
    title="Satchel", theme=shared.design.kit, scroll=true, tooltips=true, dragOnly=true,
    defaultRarity="common",
    accent=c.gold, edge=c.edge, tile=c.tile, paper=c.paper,
    equipment={chestplate={0,0},gloves={0,1},leggings={0,2},boots={0,3},
        main={4,0},shield={4,1.5},backpack={4,3}},
    slotIcons={chestplate="slot_jacket",gloves="slot_gloves",leggings="slot_legs",boots="slot_boots",
        main="slot_sword",shield="slot_shield",backpack="slot_pack"},
    previewFooter=function(parent)
        local px=ui.px
        local bar=ui.node(parent,{alignItems="center",justifyContent="center",height=px(36),gap=px(7),
            backgroundColor=c.ink,borderColor=c.edge,borderWidth=px(1),borderRadius=px(7)})
        ui.image(bar,{image="slot_shield",width=px(17),height=px(17),color=c.gold})
        shared.design.kit.text(bar,{text="Armor",color=c.muted})
        local value=shared.design.kit.text(bar,{fontSize=17,fontWeight=700,color=c.gold})
        return function(armor) value.text=tostring(armor) end
    end,
    request=request, feedback=feedback, open=open,
    trading=function() return view.data.peer~=nil end,
})
hook.Add("Input", "Gear.open", function(key, down)
    if key == "Tab" and down then open() end
    if key == "F" and down and view.menu == "loot" then request("loot",{id="all"}) end
    if key == "R" and down and view.menu == "inventory" then menus.rotate() end
end)
hook.Add("Loot", "Gear.loot", function() ui.openMenu(menus.loot.root) end)
hook.Add("MenuChanged", "Gear.reset", function()
    menus.reset()
    if not pending then feedback("") end
end)
hook.Add("Present", "Gear.state", snapshot)

local function findItem(id)
    if view.storage and view.storage.id == 0 then
        for _, item in ipairs(view.storage.entries) do
            if item.id == id then return item end
        end
    end
end

function handlers.move(m)
    if not begin(m) then return end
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
end

function handlers.loot(r)
    if not begin(r) then return end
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
end

net.receive("actionResult", function()
    local id = net.readUInt(32)
    local ok = net.readBool()
    local reason = net.readString()
    finish(id, ok, reason)
    snapshot()
end)

function handlers.refresh(r)
    if not pending or pending ~= r.requestId then
        snapshot()
        return
    end
    net.start("refreshUI")
    net.writeUInt(pending, 32)
    net.send()
end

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

local records, pageNumber, mineOnly = nil, 0, false
net.receive("exchangeResult", function()
    local id = net.readUInt(32)
    if id == 0 then
        local reason = net.readString()
        if reason ~= "" and view.menu == "inventory" then feedback(reason) end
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
        pageNumber, mineOnly = page, mine
        finish(id, true)
    else
        local ok = net.readBool()
        local reason = net.readString()
        if ok then records = nil end
        finish(id, ok, reason)
    end
    snapshot()
end)

function handlers.exchange(r)
    if not begin(r) then return end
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
        records, pageNumber, mineOnly = nil, r.page, r.mine
        exchange({requestId = id, op = op, page = r.page, mine = r.mine})
        return
    elseif op == "post" and item and integer(r.price, 4294967295) and r.price > 0 then
        exchange({requestId = id, op = op, id = item.id, kind = item.kind, price = r.price})
        return
    else
        for _, row in ipairs(records or {}) do
            local action = row.sold and "collect" or row.mine and "reclaim" or "buy"
            if row.id == r.record and op == action and row.price == r.price and row.kind == r.kind then
                exchange({requestId = id, op = op, record = row.id, price = row.price, kind = row.kind})
                return
            end
        end
    end
    finish(id, false, "Check the amount or refresh the listing")
end

function handlers.track(r)
    if not begin(r) then return end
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
end

function handlers.make(r)
    if not begin(r) then return end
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
end

shared.buildMarket(menus,request,function() return records,pageNumber,mineOnly,pending~=nil end)
for _,section in ipairs({menus.pack,menus.loot,menus.workshop}) do
    section.header.flexWrap="nowrap"
    section.tabs.minWidth=ui.px(0)
    shared.design.divider(section.divider)
end
feedback("")
