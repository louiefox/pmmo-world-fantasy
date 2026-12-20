local mint = "92c5b7"
local gold = "e7c38a"
local portal = "c6a1ff"
local tracks = "eb926d"
local npc = "cbeade"
local grid = "c5d8a41c"
local fence = "b19b6d"
local offsets = {-3, -2, -1, 0, 1, 2, 3}

local function trackedQuests(right, y)
    local width = math.min(208, math.floor(view.width*0.48))
    local left = right-width
    local step = math.clamp(math.floor((view.height-y-100)/#shared.contracts), 23, 39)
    for _, job in ipairs(shared.contracts) do
        local count = view.saved[job.key] or 0
        if view.saved["track_" .. job.key] == false or count >= job.goal then continue end
        local progress = count .. " / " .. job.goal
        draw.label(left+1, y+15, width-47, job.title, 14, "080c09", "left")
        draw.label(right-44, y+15, 45, progress, 14, "080c09", "right")
        draw.label(left, y+14, width-47, job.title, 14, "fff5dd", "left")
        draw.label(right-45, y+14, 45, progress, 14, gold, "right")
        draw.progress(left, y+19, width, 3, count/job.goal, "141512cf", gold)
        y += step
    end
end

hook.Add("Draw", "Town.minimap", function()
    if view.hudHidden then return end
    local x = view.player.x
    local z = view.player.z
    if x == nil or z == nil then return end

    -- Leave room for the location on narrow screens.
    local radius = math.clamp(math.floor((view.width - 240) / 2), 48, 100)
    local centerX = view.width - 16 - radius
    local centerY = 16 + radius
    trackedQuests(centerX+radius, centerY+radius+14)
    draw.circle(centerX, centerY, radius * 0.93, "1d2924")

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

    local town = ecs.find("town")
    if town and town.Position and town.Trigger then
        local dx = (town.Position.x - x) * scale
        local dy = (town.Position.z - z) * scale
        local distance = math.sqrt(dx*dx + dy*dy)
        local townRadius = math.min(town.Trigger.width, town.Trigger.depth) * scale / 2
        if distance + townRadius <= inner then
            draw.circle(centerX+dx, centerY+dy, townRadius, "746144")
        elseif distance > inner then
            draw.icon(centerX+dx*inner*0.88/distance, centerY+dy*inner*0.88/distance, "inn", 15, gold)
        end
    end

    -- Reserve one draw for the compass and two for the player marker.
    local reserve = 3
    local size = math.clamp(scale * 3.5, 9, 12)
    for _, station in ipairs(ecs.query({"Position", "Station"})) do
        local dx = (station.Position.x - x) * scale
        local dy = (station.Position.z - z) * scale
        if dx*dx + dy*dy <= (inner-size)*(inner-size) then
            draw.icon(centerX+dx, centerY+dy, station.Station.icon, size*1.45, gold)
        end
    end
    for _, gate in ipairs(ecs.query({"Position", "Portal"})) do
        local dx = (gate.Position.x - x) * scale
        local dy = (gate.Position.z - z) * scale
        if dx*dx + dy*dy <= (inner-size)*(inner-size) then
            draw.icon(centerX+dx, centerY+dy, "portal", size, portal)
        end
    end
    for _, entity in ipairs(ecs.query({"Position", "Actor"})) do
        local dx = (entity.Position.x - x) * scale
        local dy = (entity.Position.z - z) * scale
        local padding = size * 0.5
        if view.draw_remaining > reserve and dx*dx + dy*dy <= (inner-padding)*(inner-padding) then
            if entity.NPC then
                draw.icon(centerX+dx, centerY+dy, "npc", size*0.9, npc)
            elseif entity.Health then
                draw.icon(centerX+dx, centerY+dy, "paw", size, tracks)
            end
        end
    end

    draw.icon(centerX, centerY, "compass", radius * 2, "ffffff")
    draw.circle(centerX, centerY, 10, "92c5b744")
    -- Positive world yaw turns west, while positive canvas rotation turns east.
    draw.icon(centerX, centerY, "player_arrow", 19, mint, -view.yaw)
end)
