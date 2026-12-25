local function balance(p)
    return (p.saved.gold or 0) * 10000 + (p.saved.silver or 0) * 100 + (p.saved.copper or 0)
end

local function purse(total)
    return {gold = math.floor(total / 10000), silver = math.floor(total / 100) % 100, copper = total % 100}
end

local function savePurse(p, total)
    for key, value in pairs(purse(total)) do
        if not p:save(key, value) then return false end
    end
    return true
end

function shared.pay(p, copper)
    return savePurse(p, balance(p) + copper)
end

local function reset(p, day)
    local week = math.floor((day + 3) / 7)
    if p.saved.huntDay == day then return end
    for _, job in ipairs(shared.contracts) do
        if not job.weekly or p.saved.huntWeek ~= week then p:save(job.key, 0) end
    end
    p:save("huntDay", day)
    p:save("huntWeek", week)
end

hook.Add("Kill", "Guild.bounties", function(p, kind)
    reset(p, math.floor(ecs.now() / 86400))
    for _, job in ipairs(shared.contracts) do
        local progress = p.saved[job.key] or 0
        if kind == job.kind and progress < job.goal then
            p:save(job.key, progress + 1)
            if progress + 1 == job.goal then
                assert(shared.pay(p, job.reward))
                net.start("questPaid")
                net.writeString(job.key)
                net.send(p)
            end
        end
    end
end)

net.receive("trackQuest", function(_, p)
    local request = net.readUInt(32)
    local key = net.readString()
    local tracked = net.readBool()
    local ok = false
    for _, job in ipairs(shared.contracts) do
        if job.key == key and not p.session_blocked and p.storage == 0 then
            ok = p:save("track_" .. key, tracked)
        end
    end
    net.start("actionResult")
    net.writeUInt(request, 32)
    net.writeBool(ok == true)
    net.writeString(ok and "" or "Could not save quest tracking")
    net.send(p)
end)

local deals, cooldown = {}, {}
local version = 0
local function revise(deal, tick)
    version += 1
    deal.version = version
    deal.expires = tick + HZ * (deal.active and 120 or 30)
    deal.a.ready, deal.b.ready = false, false
end

local function close(d)
    deals[d.a.id], deals[d.b.id] = nil, nil
end

local function near(a, b)
    return a and b and a.hp > 0 and b.hp > 0 and not a.seated and not b.seated
        and a.online and b.online and b.visible ~= false and vec3.distance(a, b) <= 3
end

hook.Add("Leave", "Guild.leave", function(id)
    if deals[id] then close(deals[id]) end
    cooldown[id] = nil
end)

hook.Add("Storage", "Guild.access", function(id, view, action)
    if not action then return true end
    if deals[id] and deals[id].active then return false end
    if view > 0 then return action == "take" or action == "take_all" end
    return action == "move"
end)

hook.Add("Step", "Guild.review", function(tick, players)
    local today = math.floor(ecs.now() / 86400)
    local online = {}
    for _, p in ipairs(players) do
        reset(p, today)
        online[p.id] = p
    end
    for _, p in ipairs(players) do
        local d = deals[p.id]
        if not d then continue end
        local a, b = online[d.a.id], online[d.b.id]
        if tick >= d.expires or not near(a,b) or a.storage ~= 0 or (d.active and b.storage ~= 0) then
            close(d)
            if a then a.notice = "Trade closed" end
            if b then b.notice = "Trade closed" end
            continue
        end
        local mine, other = d.a, d.b
        if mine.id ~= p.id then mine, other = other, mine end
        local info = {
            partner = online[other.id].name, peer = other.id, version = d.version,
            incoming = mine == d.b, active = d.active, confirmed = mine.ready, accepted = other.ready,
            payment = mine.amount, asking = other.amount,
        }
        for i, item in ipairs(mine.ids) do info["item" .. i] = item end
        for i, kind in ipairs(other.kinds) do info["kind" .. i] = kind end
        p.view = info
    end
end)

local function failure(message)
    return {error = message}
end

local function validAmount(n)
    return type(n) == "number" and n >= 0 and n <= 4294967295 and n % 1 == 0
end

local function itemKind(p, id)
    return shared.carried(p, id)
end

local function side(id)
    return {id = id, amount = 0, ids = {}, kinds = {}}
end

local function transfer(p, mine, other)
    if balance(p) < mine.amount then return end
    for i, id in ipairs(mine.ids) do
        if itemKind(p, id) ~= mine.kinds[i] then return end
    end
    local total = balance(p) - mine.amount + other.amount
    if total > 4294967295 then return end
    return savePurse(p, total)
end

local function trade(p, request, players, d)
    if not d then
        local target = players[request.player]
        if request.op ~= "invite" or target == p or not near(p, target) then
            return failure("Stand near the other signed-in player")
        end
        if deals[target.id] then return failure("Player is busy") end
        if p.tick < (cooldown[p.id] or 0) then return failure("Wait before inviting again") end
        cooldown[p.id] = p.tick + HZ * 10
        d = {a = side(p.id), b = side(target.id), active = false}
        deals[p.id], deals[target.id] = d, d
        revise(d, p.tick)
        return
    end
    local mine, other = d.a, d.b
    if mine.id ~= p.id then mine, other = other, mine end
    local partner = players[other.id]
    if request.version ~= d.version then return failure("Review the latest offer") end
    if p.tick >= d.expires or not near(p, partner) then
        close(d)
        return failure("Trade closed")
    end
    if partner.storage ~= 0 then return failure("Waiting for a reply") end
    if not d.active then
        if request.op ~= "accept" or mine ~= d.b then return failure("Waiting for acceptance") end
        d.active = true
    elseif request.op == "item" then
        local kind = itemKind(p, request.id)
        if not kind then return failure("Choose a carried item") end
        local index = table.find(mine.ids, request.id)
        if index then
            table.remove(mine.ids, index)
            table.remove(mine.kinds, index)
        elseif #mine.ids < 6 then
            mine.ids[#mine.ids+1] = request.id
            mine.kinds[#mine.kinds+1] = kind
        else return failure("Offer up to six items") end
    elseif request.op == "amount" then
        if not validAmount(request.amount) or request.amount > balance(p) then return failure("Check your purse") end
        mine.amount = request.amount
    elseif request.op == "confirm" then
        if #mine.ids + #other.ids + mine.amount + other.amount == 0 then return failure("Nothing offered") end
        mine.ready = true
        if not other.ready then return end
        local first, second = transfer(p,mine,other), transfer(partner,other,mine)
        close(d)
        if not first or not second then return failure("Offer changed") end
        local outgoing = shared.removeOffer(p, mine.ids)
        local incoming = shared.removeOffer(partner, other.ids)
        if not outgoing or not incoming then return failure("Cannot transfer selection") end
        if not shared.receiveOffer(p, incoming) or not shared.receiveOffer(partner, outgoing) then
            return failure("Not enough space for this trade")
        end
        return {updates = {p.id, partner.id}, message = "Trade complete"}
    else return failure("Trade in progress") end
    revise(d, p.tick)
end

local function respond(p, reply)
    net.start("exchangeResult")
    net.writeUInt(reply.requestId or 0, 32)
    if not reply.requestId or reply.requestId == 0 then
        net.writeString(reply.error or reply.success or "")
        net.send(p)
        return
    end
    net.writeBool(reply.rows ~= nil)
    if reply.rows then
        net.writeUInt(reply.page, 20)
        net.writeBool(reply.mine)
        net.writeUInt(#reply.rows, 4)
        for _, row in ipairs(reply.rows) do
            net.writeString(row.id)
            net.writeString(row.data.kind)
            net.writeUInt(row.data.price, 32)
            net.writeBool(row.mine)
            net.writeBool(row.bucket == "sold")
        end
    else
        net.writeBool(reply.success ~= nil)
        net.writeString(reply.error or reply.success or "")
    end
    net.send(p)
end

hook.Add("CommitResult", "Guild.result", respond)

net.receive("exchange", function(_, p)
    local request = net.readTable()
    if not validAmount(request.requestId) or (request.requestId == 0 and request.op ~= "invite") then return end
    if request.op == "cancel" then
        local deal = deals[p.id]
        if deal and deal.version == request.version then
            close(deal)
            respond(p, {requestId = request.requestId, success = "Trade closed"})
            return
        end
    elseif not p.session_blocked and p.hp > 0 and not p.seated and p.storage == 0 and p:commit(request) then
        return
    end
    respond(p, {requestId = request.requestId, error = "Action unavailable"})
end)

hook.Add("Commit", "Guild.exchange", function(id, request, players, rows)
    local p = players[id]
    if not p or p.hp <= 0 or p.seated or p.storage ~= 0 then return failure("Open your pack first") end
    local op = request.op
    if deals[id] or op == "invite" then return trade(p, request, players, deals[id]) end
    if op == "browse" then
        if not validAmount(request.page) then return failure("Invalid page") end
        return {read = "auction", page = request.page, mine = request.mine == true}
    end
    if op == "post" then
        if not validAmount(request.price) or request.price == 0 then return failure("Enter a price in copper") end
        if itemKind(p, request.id) ~= request.kind or not request.kind then return failure("Item changed") end
        local removed = shared.removeOffer(p, {request.id})
        if not removed then return failure("Cannot list that item") end
        return {updates = {id}, bucket = "auction",
            data = {price = request.price, kind = request.kind}, private_data = removed[1], message = "Item listed"}
    end
    for _, row in ipairs(rows) do
        if row.id ~= request.record or row.data.kind ~= request.kind or row.data.price ~= request.price then continue end
        local price = row.data.price
        if op == "buy" and not row.mine and row.bucket == "auction" then
            if balance(p) < price then return failure("Not enough money") end
            if not row.private_data or not shared.receiveOffer(p, {row.private_data}) then return failure("Cannot fit this item") end
            if not savePurse(p, balance(p) - price) then return failure("Cannot update purse") end
            return {updates = {id}, record = row.id,
                bucket = "sold", message = "Purchase complete"}
        elseif op == "reclaim" and row.mine and row.bucket == "auction" then
            if not row.private_data or not shared.receiveOffer(p, {row.private_data}) then return failure("Cannot fit this item") end
            return {updates = {id}, record = row.id, message = "Item returned"}
        elseif op == "collect" and row.mine and row.bucket == "sold" then
            if balance(p) + price > 4294967295 then return failure("Purse full") end
            if not savePurse(p, balance(p) + price) then return failure("Cannot update purse") end
            return {updates = {id}, record = row.id, message = "Proceeds collected"}
        end
    end
    return failure("Refresh the auction house")
end)
