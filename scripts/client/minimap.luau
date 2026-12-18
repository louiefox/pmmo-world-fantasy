local mint = "55ebbd"
local gold = "ffce67"
local portal = "c6a1ff"
local tracks = "ff9672"
local npc = "91d7ff"
local ink = "172622"
local text = "f1ebd9"

hook.Add("Draw", "Camp.minimap", function()
    local x = view.data.x
    local z = view.data.z
    if x == nil or z == nil then return end

    local left = view.width - 252
    local top = 88
    if view.width < 488 then top = 126 end
    draw.rect(left, top, 236, 188, "615e50")
    draw.rect(left + 1, top + 1, 234, 186, ink)

    -- Fit the campsite, hunting grounds and player, with north toward negative Z.
    local west = x - 4
    local east = x + 4
    local north = z - 4
    local south = z + 4
    local camp = view.map.zones.camp
    if camp then
        west = math.min(west, camp.west)
        east = math.max(east, camp.east)
        north = math.min(north, camp.north)
        south = math.max(south, camp.south)
    end
    local markerCalls = 0
    for _, entity in ipairs(ecs.query({"Position"})) do
        if entity.NPC or entity.Tent or entity.Campfire or entity.Portal or entity.MobSpawn then
            markerCalls += 1
            if entity.Tent or entity.Campfire or entity.Portal then markerCalls += 1 end
            west = math.min(west, entity.Position.x)
            east = math.max(east, entity.Position.x)
            north = math.min(north, entity.Position.z)
            south = math.max(south, entity.Position.z)
        end
    end
    local scale = math.min(168 / (east - west), 128 / (south - north))
    local cx = left + 118 - (west + east) * scale / 2
    local cy = top + 82 - (north + south) * scale / 2

    -- Clip the meadow to the fence at the edge of the field.
    local edge = view.map.field_limit * scale
    local x1 = math.max(left + 6, cx - edge)
    local x2 = math.min(left + 230, cx + edge)
    local y1 = math.max(top + 6, cy - edge)
    local y2 = math.min(top + 158, cy + edge)
    draw.rect(x1, y1, x2 - x1, y2 - y1, "344c39")

    -- Keep the player and legend visible. The grid, compass and camp use up to 15 calls.
    local reserve = 14
    local crowded = markerCalls + reserve + 15 > view.draw_remaining
    if not crowded then
        local metres = 10
        if scale < 1.9 then
            metres = 40
        elseif scale < 3.8 then
            metres = 20
        end
        local step = metres * scale
        local gx = cx + math.ceil((x1 - cx) / step) * step
        local gy = cy + math.ceil((y1 - cy) / step) * step
        local grid = "c5d8a41c"
        draw.line(gx, y1, gx, y2, grid)
        if gx + step < x2 then draw.line(gx + step, y1, gx + step, y2, grid) end
        if gx + 2 * step < x2 then draw.line(gx + 2 * step, y1, gx + 2 * step, y2, grid) end
        if gx + 3 * step < x2 then draw.line(gx + 3 * step, y1, gx + 3 * step, y2, grid) end
        if gx + 4 * step < x2 then draw.line(gx + 4 * step, y1, gx + 4 * step, y2, grid) end
        if gx + 5 * step < x2 then draw.line(gx + 5 * step, y1, gx + 5 * step, y2, grid) end
        draw.line(x1, gy, x2, gy, grid)
        if gy + step < y2 then draw.line(x1, gy + step, x2, gy + step, grid) end
        if gy + 2 * step < y2 then draw.line(x1, gy + 2 * step, x2, gy + 2 * step, grid) end
        if gy + 3 * step < y2 then draw.line(x1, gy + 3 * step, x2, gy + 3 * step, grid) end
    end

    draw.line(left + 14, top + 21, left + 18, top + 12, gold)
    draw.line(left + 18, top + 12, left + 22, top + 21, gold)
    draw.text(left + 13, top + 35, "N", 13, text)

    if camp then
        local mx = cx + (camp.west + camp.east) * scale / 2
        local my = cy + (camp.north + camp.south) * scale / 2
        local radius = math.min(camp.east - camp.west, camp.south - camp.north) * scale / 2
        draw.circle(mx, my, radius * 1.15, "8f865c66")
        draw.circle(mx, my, radius, "796345")
    end
    if crowded then reserve -= 1 end
    for _, tent in ipairs(ecs.query({"Tent", "Position"})) do
        if view.draw_remaining >= reserve + 2 then
            local tx = cx + tent.Position.x * scale
            local ty = cy + tent.Position.z * scale
            local size = math.clamp(scale * 1.25, 2, 5)
            local color = tent.Tent.color or text
            draw.line(tx - size, ty + 1, tx, ty - size, color)
            draw.line(tx, ty - size, tx + size, ty + 1, color)
        end
    end
    for _, fire in ipairs(ecs.query({"Campfire", "Position"})) do
        if view.draw_remaining >= reserve + 2 then
            local fx = cx + fire.Position.x * scale
            local fy = cy + fire.Position.z * scale
            draw.circle(fx, fy, 6, ink)
            draw.circle(fx, fy, 4, gold)
        end
    end
    for _, person in ipairs(ecs.query({"NPC", "Position"})) do
        if view.draw_remaining > reserve then
            draw.circle(cx + person.Position.x * scale, cy + person.Position.z * scale, 2.5, npc)
        end
    end
    for _, gate in ipairs(ecs.query({"Portal", "Position"})) do
        if view.draw_remaining > reserve then
            local gateX = cx + gate.Position.x * scale
            local gateY = cy + gate.Position.z * scale
            draw.circle(gateX, gateY, 4, portal)
            if not crowded and view.draw_remaining > reserve then
                draw.circle(gateX, gateY, 2, ink)
            end
        end
    end
    for _, spawn in ipairs(ecs.query({"MobSpawn", "Position"})) do
        if view.draw_remaining > reserve then
            draw.circle(cx + spawn.Position.x * scale, cy + spawn.Position.z * scale, 3, tracks)
        end
    end

    local px = cx + x * scale
    local py = cy + z * scale
    draw.circle(px, py, 9, "55ebbd44")
    draw.circle(px, py, 6, ink)
    draw.circle(px, py, 4, mint)

    local key = top + 173
    draw.circle(left + 10, key, 4, mint)
    draw.text(left + 17, key + 4, "You", 12, text)
    draw.circle(left + 48, key, 4, gold)
    draw.text(left + 55, key + 4, "Camp", 12, text)
    draw.circle(left + 96, key, 2.5, npc)
    draw.text(left + 102, key + 4, "NPC", 12, text)
    draw.circle(left + 136, key, 4, portal)
    if not crowded then draw.circle(left + 136, key, 2, ink) end
    draw.text(left + 143, key + 4, "Portal", 12, text)
    draw.circle(left + 185, key, 3, tracks)
    draw.text(left + 191, key + 4, "Spawn", 12, text)
end)
