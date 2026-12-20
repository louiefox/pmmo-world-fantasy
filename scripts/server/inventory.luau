local config = world.data.inventory
local items, layout, panels, options = world.attachments, config.view, config.panels, config.options
local pack = layout.pack_slot
local function equipped(slot)
    return table.find(layout.slots, slot) ~= nil
end

for kind, item in pairs(items) do
    assert(item.name and #item.name <= 80 and #item.tint == 6, kind)
    assert(item.size[1] >= 1 and item.size[2] >= 1, kind)
    assert(not item.slot or equipped(item.slot), kind)
    assert((item.slot == pack) == ((item.pack_rows or 0) > 0), kind)
end

local function find(rows, id)
    for index, row in ipairs(rows) do
        if row.id == id then return row, index end
    end
end

local function worn(rows, slot, external)
    for _, row in ipairs(rows) do
        if row.slot == slot and row.external == external then return row end
    end
end

local function grid(rows, slot, external)
    if slot == "pockets" then return layout.pockets[1], layout.pockets[2] end
    if slot == "pack" then
        local bag = worn(rows, pack, external)
        return layout.pack_width, bag and items[bag.kind].pack_rows or 0
    end
    if slot == "loot" and external then return layout.loot[1], layout.loot[2] end
    if panels[slot] and not external then return panels[slot].width, panels[slot].height end
    return 0, 0
end

local function size(row)
    local s = items[row.kind].size
    if row.rotated then return s[2], s[1] end
    return s[1], s[2]
end

local function fits(rows, row)
    if row.slot == "deferred" then return not row.external end
    if equipped(row.slot) then
        local old = worn(rows, row.slot, row.external)
        return items[row.kind].slot == row.slot and (not old or old == row)
    end
    local cols, lines = grid(rows, row.slot, row.external)
    local w, h = size(row)
    if row.x < 0 or row.y < 0 or row.x + w > cols or row.y + h > lines then return false end
    for _, other in ipairs(rows) do
        if other ~= row and other.slot == row.slot and other.external == row.external then
            local a, b = size(other)
            if row.x < other.x + a and other.x < row.x + w and row.y < other.y + b and other.y < row.y + h then
                return false
            end
        end
    end
    return true
end

local function valid(rows)
    for _, row in ipairs(rows) do
        if not fits(rows, row) then return false end
    end
    return true
end

local function position(row, slot, x, y, rotated)
    row.slot, row.x, row.y, row.rotated = slot, x or 0, y or 0, rotated or false
end

local function space(rows, row, slot)
    local width, height = grid(rows, slot, row.external)
    for pass = 1, 2 do
        for y = 0, height - 1 do
            for x = 0, width - 1 do
                position(row, slot, x, y, pass == 2)
                if fits(rows, row) then return true end
            end
        end
    end
    return false
end

local function stow(rows, row)
    return space(rows, row, "pack") or space(rows, row, "pockets")
end

local function add(rows, kind, equip)
    local info = items[kind]
    if not info then return false end
    local row = {kind = kind}
    if equip then
        if not info.slot then return false end
        position(row, info.slot)
        if not fits(rows, row) then return false end
    elseif not stow(rows, row) then return false end
    table.insert(rows, row)
    return true
end

local function take(rows, id, all)
    local changed = false
    for phase = 1, 3 do
        for _, row in ipairs(rows) do
            if not row.external or not (all or row.id == id) then continue end
            local loaded = row.slot == pack
            local order = loaded and worn(rows, pack) and 3 or equipped(row.slot) and 1 or 2
            if phase ~= order then continue end
            local slot = items[row.kind].slot
            if slot and not worn(rows, slot) then
                row.external = nil
                position(row, slot)
                if loaded then
                    for _, child in ipairs(rows) do
                        if child.slot == "pack" then child.external = nil end
                    end
                end
                changed = true
            else
                local old = table.clone(row)
                row.external = nil
                if stow(rows, row) and valid(rows) then
                    changed = true
                else
                    row.external = true
                    position(row, old.slot, old.x, old.y, old.rotated)
                end
            end
        end
    end
    return changed
end

local function move(rows, args)
    local data = args.data
    if args.shared then
        if args.action == "take_all" then return take(rows, nil, true) end
        if args.action == "take" and type(data.id) == "string" then
            return take(rows, tonumber(data.id), false)
        end
        return false
    end
    if args.action ~= "move" then return false end
    local id, slot, x, y, rotated = data.id, data.slot, data.x, data.y, data.rotated
    if type(id) ~= "number" or type(slot) ~= "string" then return false end
    local row = find(rows, id)
    if not row or row.external or slot == "loot" or slot == "deferred" then return false end
    if type(x) ~= "number" or type(y) ~= "number" or x % 1 ~= 0 or y % 1 ~= 0 or type(rotated) ~= "boolean" then return false end
    for _, name in ipairs({row.slot, slot}) do
        if panels[name] and (args.shared or args.panel ~= name) then return false end
    end
    if equipped(slot) then
        local previous = worn(rows, slot)
        if previous then position(previous, row.slot, row.x, row.y, row.rotated) end
        position(row, slot)
    else
        position(row, slot, x, y, rotated)
    end
    return true
end

local function restore(rows)
    local replaced, pending = {}, {}
    for i = #rows, 1, -1 do
        local row = rows[i]
        local new = options.replacements and options.replacements[row.kind]
        if row.slot == "deferred" then
            table.remove(rows, i)
            table.insert(pending, row)
        elseif options.retired and table.find(options.retired, row.kind) then
            table.remove(rows, i)
        elseif new and not panels[row.slot] and row.slot ~= "pack" and row.slot ~= "pockets" then
            table.remove(rows, i)
            if not replaced[new] then
                replaced[new] = true
                row.kind = new
                table.insert(pending, row)
            end
        else
            row.kind = new or row.kind
            position(row, row.slot, row.x, row.y, row.rotated)
        end
    end
    for _, row in ipairs(pending) do
        position(row, items[row.kind].slot)
        if not fits(rows, row) and not stow(rows, row) then
            -- Retry legacy gear on the next restore when the player has space.
            position(row, "deferred")
        end
        table.insert(rows, row)
    end
    return true
end

local function detach(rows, ids)
    local removed = {}
    for _, id in ipairs(ids) do
        local row, i = find(rows, id)
        if not row or equipped(row.slot) or panels[row.slot] then return false end
        table.insert(removed, row)
        table.remove(rows, i)
        if table.find(options.keep_last, row.kind) then
            local another = false
            for _, other in ipairs(rows) do
                if other.kind == row.kind and not panels[other.slot] then another = true end
            end
            if not another then return false end
        end
    end
    return removed
end

local function craft(rows, args)
    for kind, amount in pairs(args.cost) do
        for _ = 1, amount do
            local found = false
            for i, row in ipairs(rows) do
                if row.kind == kind and not equipped(row.slot) and not panels[row.slot] then
                    table.remove(rows, i)
                    found = true
                    break
                end
            end
            if not found then return false end
        end
    end
    for kind, amount in pairs(args.result) do
        for _ = 1, amount do
            if not add(rows, kind) then return false end
        end
    end
    return true
end

local function copyRows(source)
    local rows = world.array()
    for _, row in ipairs(source) do table.insert(rows, table.clone(row)) end
    return rows
end

local function identify(rows)
    local seen, entities = {}, {}
    for _, row in ipairs(rows) do
        if not items[row.kind] then return false end
        if not row.id or seen[row.id] then row.id = world.handle() end
        row.instance = row.instance or {id = world.uid()}
        if seen[row.id] or entities[row.instance.id] then return false end
        seen[row.id], entities[row.instance.id] = true, true
        position(row, row.slot, row.x, row.y, row.rotated)
    end
    return true
end

local function save(p, rows)
    return identify(rows) and valid(rows) and p:save("inventory", rows)
end

function shared.count(p, kind)
    local count = 0
    for _, row in ipairs(p.saved.inventory) do
        if row.kind == kind and not panels[row.slot] then count += 1 end
    end
    return count
end

function shared.grant(p, kind, equip)
    local rows = copyRows(p.saved.inventory)
    return add(rows, kind, equip) and save(p, rows)
end

function shared.craft(p, cost, result)
    local rows = copyRows(p.saved.inventory)
    return craft(rows, {cost = cost, result = result}) and save(p, rows)
end

function shared.carried(p, id)
    local row = find(p.saved.inventory, id)
    if row and (row.slot == "pack" or row.slot == "pockets") then return row.kind end
end

function shared.removeOffer(p, ids)
    local rows = copyRows(p.saved.inventory)
    local removed = detach(rows, ids)
    if removed and save(p, rows) then return removed end
end

function shared.receiveOffer(p, incoming)
    local rows = copyRows(p.saved.inventory)
    for _, source in ipairs(incoming) do
        local row = table.clone(source)
        if not items[row.kind] or not stow(rows, row) then return false end
        table.insert(rows, row)
    end
    return save(p, rows)
end

local function visible(row)
    return {id = row.id, kind = row.kind, slot = row.slot, x = row.x, y = row.y, rotated = row.rotated}
end

local function container(rows)
    local view, gear = world.array(), {}
    for _, row in ipairs(rows) do
        table.insert(view, visible(row))
        if equipped(row.slot) then gear[row.slot] = row.kind end
    end
    return {state = rows, view = view, gear = gear, empty = #rows == 0}
end

hook.Add("Container", "Gear.drops", function(source, payload)
    local rows = world.array()
    if source == "supply" then
        for _, kind in ipairs(payload) do
            local row = {kind = kind, external = true}
            assert(space(rows, row, "loot"), "Loot does not fit")
            table.insert(rows, row)
        end
    else
        for _, row in ipairs(payload.source) do
            if not equipped(row.slot) then table.insert(rows, row) end
        end
        for _, row in ipairs(payload.mounts) do table.insert(rows, row) end
    end
    assert(identify(rows) and valid(rows), "Invalid drops")
    return container(rows)
end)

local function result(p, request, ok, message)
    net.start("actionResult")
    net.writeUInt(request, 32)
    net.writeBool(ok == true)
    net.writeString(message)
    net.send(p)
end

net.receive("refreshUI", function(_, p)
    if p.session_blocked then return end
    result(p, net.readUInt(32), false, "Outcome unknown. Check the refreshed inventory and listings.")
end)

net.receive("move", function(_, p)
    local request = net.readUInt(32)
    local id = net.readDouble()
    local slot = net.readString()
    local x, y = net.readUInt(8), net.readUInt(8)
    local rotated = net.readBool()
    local ok = request > 0 and not p.session_blocked and p.hp > 0 and not p.seated and p.storage == 0
        and p:editStorage(0, "move", {id = id, slot = slot, x = x, y = y, rotated = rotated})
    result(p, request, ok, ok and "" or "Cannot move that item")
end)

net.receive("loot", function(_, p)
    local request = net.readUInt(32)
    local view = net.readDouble()
    local id = net.readString()
    local ok = request > 0 and not p.session_blocked and p.hp > 0 and not p.seated
        and view > 0 and view == p.storage and p:editStorage(view, id == "all" and "take_all" or "take", {id = id})
    result(p, request, ok, ok and "" or "Cannot take that item")
end)

hook.Add("Profile", "Gear.profile", function(p, event, args)
    local rows = p.saved.inventory
    local other
    if event == "restore" then
        rows = rows or copyRows(config.initial)
        assert(restore(rows), "Unable to restore equipment")
        assert(save(p, rows), "Invalid saved inventory")
    elseif event == "edit" then
        args.panel = p.panel
        args.shared = args.external ~= nil
        for _, row in ipairs(args.external or {}) do
            row.external = true
            table.insert(rows, row)
        end
        if not move(rows, args) or not valid(rows) then return end
        if args.shared then
            local owned, left = world.array(), world.array()
            for _, row in ipairs(rows) do
                table.insert(row.external and left or owned, row)
            end
            rows, other = owned, container(left)
        end
        if not save(p, rows) then return end
    elseif event == "tools" then
        for _, tool in ipairs(args) do
            for _, row in ipairs(rows) do
                if row.instance.id == tool.entity then row.instance.changes = tool.changes end
            end
        end
        assert(p:save("inventory", rows))
    end

    local mounts, entries, counts = world.array(), world.array(), {}
    for _, row in ipairs(rows) do
        if equipped(row.slot) then
            table.insert(mounts, {id = row.id, kind = row.kind, instance = row.instance})
        end
        if not panels[row.slot] then counts[row.kind] = (counts[row.kind] or 0) + 1 end
        if not panels[row.slot] or row.slot == p.panel then table.insert(entries, visible(row)) end
    end
    return {mounts = mounts, active = layout.active_slot, container = other,
        storage = {entries = entries, panel = panels[p.panel]},
        view = {layout = layout, counts = counts}}
end)
