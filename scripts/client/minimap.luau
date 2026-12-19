local mint = "55ebbd"
local gold = "ffce67"
local portal = "c6a1ff"
local tracks = "ff9672"
local npc = "91d7ff"
local ink = "172622"
local text = "f1ebd9"
local grid = "c5d8a41c"
local fence = "b19b6d"
local offsets = {-3, -2, -1, 0, 1, 2, 3}

hook.Add("Draw", "Camp.minimap", function()
    local x = view.data.x
    local z = view.data.z
    if x == nil or z == nil then return end

    -- Leave room for the voice and hunt panels on narrow screens.
    local radius = math.clamp(math.floor((view.width - 198) / 2), 58, 116)
    local centerX = view.width - 16 - radius
    local centerY = 16 + radius
    draw.circle(centerX, centerY, radius * 0.93, "344c39")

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
    local markers = 0
    for _, entity in ipairs(ecs.query({"Position"})) do
        if entity.NPC or entity.Tent or entity.Campfire or entity.Portal or entity.MobSpawn then
            markers += 1
            west = math.min(west, entity.Position.x)
            east = math.max(east, entity.Position.x)
            north = math.min(north, entity.Position.z)
            south = math.max(south, entity.Position.z)
        end
    end
    -- Fit the entire bounding diagonal inside the rim, including icon padding.
    local width = east - west
    local height = south - north
    local scale = 2 * (radius - 24) / math.sqrt(width * width + height * height)
    local midX = (west + east) / 2
    local midZ = (north + south) / 2
    local cx = centerX - midX * scale
    local cy = centerY - midZ * scale

    -- Reserve the player and legend, then allow the rim, camp and up to 14 grid lines.
    local reserve = 13
    if markers + reserve + 17 <= view.draw_remaining then
        local limit = view.map.field_limit
        local edge = limit * scale
        local inner = radius * 0.89
        local metres = 10
        if scale * 20 < inner / 3 then
            metres = 50
        elseif scale * 10 < inner / 3 then
            metres = 20
        end
        local gridX = math.floor(midX / metres + 0.5)
        local gridZ = math.floor(midZ / metres + 0.5)
        for _, offset in ipairs(offsets) do
            local gx = (gridX + offset) * metres
            local gz = (gridZ + offset) * metres
            local dx = (gx - midX) * scale
            local dy = (gz - midZ) * scale
            -- Intersect each chord with the field and highlight the fence.
            if math.abs(gx) <= limit and math.abs(dx) < inner then
                local half = math.sqrt(inner * inner - dx * dx)
                local y1 = math.max(cy - edge, centerY - half)
                local y2 = math.min(cy + edge, centerY + half)
                if y1 < y2 then
                    draw.line(centerX + dx, y1, centerX + dx, y2, math.abs(gx) == limit and fence or grid)
                end
            end
            if math.abs(gz) <= limit and math.abs(dy) < inner then
                local half = math.sqrt(inner * inner - dy * dy)
                local x1 = math.max(cx - edge, centerX - half)
                local x2 = math.min(cx + edge, centerX + half)
                if x1 < x2 then
                    draw.line(x1, centerY + dy, x2, centerY + dy, math.abs(gz) == limit and fence or grid)
                end
            end
        end
    end

    draw.icon(centerX, centerY, "compass", radius * 2, "ffffff")
    if camp then
        local mx = cx + (camp.west + camp.east) * scale / 2
        local my = cy + (camp.north + camp.south) * scale / 2
        local campRadius = math.min(camp.east - camp.west, camp.south - camp.north) * scale / 2
        draw.circle(mx, my, campRadius * 1.15, "8f865c66")
        draw.circle(mx, my, campRadius, "796345")
    end
    local size = math.clamp(scale * 3, 7, 12)
    for _, tent in ipairs(ecs.query({"Tent", "Position"})) do
        if view.draw_remaining > reserve then
            local tx = cx + tent.Position.x * scale
            local ty = cy + tent.Position.z * scale
            draw.icon(tx, ty - size * 0.4, "tent", size * 1.25, tent.Tent.color or text)
        end
    end
    for _, fire in ipairs(ecs.query({"Campfire", "Position"})) do
        if view.draw_remaining > reserve then
            draw.icon(cx + fire.Position.x * scale, cy + fire.Position.z * scale, "campfire", size, gold)
        end
    end
    for _, person in ipairs(ecs.query({"NPC", "Position"})) do
        if view.draw_remaining > reserve then
            draw.icon(cx + person.Position.x * scale, cy + person.Position.z * scale, "npc", size * 0.8, npc)
        end
    end
    for _, gate in ipairs(ecs.query({"Portal", "Position"})) do
        if view.draw_remaining > reserve then
            draw.icon(cx + gate.Position.x * scale, cy + gate.Position.z * scale, "portal", size, portal)
        end
    end
    for _, spawn in ipairs(ecs.query({"MobSpawn", "Position"})) do
        if view.draw_remaining > reserve then
            draw.icon(cx + spawn.Position.x * scale, cy + spawn.Position.z * scale, "paw", 9, tracks)
        end
    end

    local px = cx + x * scale
    local py = cy + z * scale
    draw.circle(px, py, 10, "55ebbd44")
    -- Positive world yaw turns west, while positive canvas rotation turns east.
    draw.icon(px, py, "player_arrow", 19, mint, -view.yaw)

    local left = view.width - 248
    local key = centerY + radius + 18
    draw.rect(left, key - 12, 232, 24, ink)
    draw.icon(left + 10, key, "player_arrow", 14, mint)
    draw.text(left + 18, key + 4, "You", 12, text)
    draw.icon(left + 48, key, "campfire", 13, gold)
    draw.text(left + 55, key + 4, "Camp", 12, text)
    draw.icon(left + 96, key, "npc", 12, npc)
    draw.text(left + 102, key + 4, "NPC", 12, text)
    draw.icon(left + 136, key, "portal", 12, portal)
    draw.text(left + 143, key + 4, "Portal", 12, text)
    draw.icon(left + 185, key, "paw", 10, tracks)
    draw.text(left + 191, key + 4, "Spawn", 12, text)
end)
