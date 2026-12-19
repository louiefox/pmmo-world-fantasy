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

    -- North is negative Z. The grid and landmarks scroll under the player.
    local inner = radius * 0.89
    local scale = inner / 30
    local limit = view.map.field_limit
    local edge = limit * scale
    local cx = centerX - x * scale
    local cy = centerY - z * scale
    local metres = 10
    local gridX = math.floor(x / metres + 0.5)
    local gridZ = math.floor(z / metres + 0.5)
    for _, offset in ipairs(offsets) do
        local gx = (gridX + offset) * metres
        local gz = (gridZ + offset) * metres
        local dx = (gx - x) * scale
        local dy = (gz - z) * scale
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

    local camp = view.map.zones.camp
    if camp then
        local dx = ((camp.west + camp.east) / 2 - x) * scale
        local dy = ((camp.north + camp.south) / 2 - z) * scale
        local campRadius = math.min(camp.east - camp.west, camp.south - camp.north) * scale / 2
        if math.sqrt(dx * dx + dy * dy) + campRadius * 1.15 <= inner then
            draw.circle(centerX + dx, centerY + dy, campRadius * 1.15, "8f865c66")
            draw.circle(centerX + dx, centerY + dy, campRadius, "796345")
        end
    end

    -- Keep icons inside the rim and reserve the compass, player and legend.
    local reserve = 14
    local size = math.clamp(scale * 3, 7, 12)
    for _, entity in ipairs(ecs.query({"Position"})) do
        local dx = (entity.Position.x - x) * scale
        local dy = (entity.Position.z - z) * scale
        local padding = entity.Tent and size * 1.1 or math.max(size, 9) * 0.5
        if view.draw_remaining > reserve and dx * dx + dy * dy <= (inner - padding) * (inner - padding) then
            local mx = centerX + dx
            local my = centerY + dy
            if entity.Tent then
                draw.icon(mx, my - size * 0.4, "tent", size * 1.25, entity.Tent.color or text)
            elseif entity.Campfire then
                draw.icon(mx, my, "campfire", size, gold)
            elseif entity.NPC then
                draw.icon(mx, my, "npc", size * 0.8, npc)
            elseif entity.Portal then
                draw.icon(mx, my, "portal", size, portal)
            elseif entity.Actor and entity.Health then
                draw.icon(mx, my, "paw", 9, tracks)
            end
        end
    end

    draw.icon(centerX, centerY, "compass", radius * 2, "ffffff")
    draw.circle(centerX, centerY, 10, "55ebbd44")
    -- Positive world yaw turns west, while positive canvas rotation turns east.
    draw.icon(centerX, centerY, "player_arrow", 19, mint, -view.yaw)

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
    draw.text(left + 191, key + 4, "Enemy", 12, text)
end)
