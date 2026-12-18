local mint = "55ebbd"
local gold = "ffce67"
local portal = "c6a1ff"
local tracks = "ff9672"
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
    local west = math.min(-17, x - 4)
    local east = math.max(17, x + 4)
    local north = math.min(-16, z - 4)
    local south = math.max(16, z + 4)
    local scale = math.min(168 / (east - west), 128 / (south - north))
    local cx = left + 118 - (west + east) * scale / 2
    local cy = top + 82 - (north + south) * scale / 2

    -- Clip the meadow to the fence at the edge of the field.
    local edge = 100 * scale
    local x1 = math.max(left + 6, cx - edge)
    local x2 = math.min(left + 230, cx + edge)
    local y1 = math.max(top + 6, cy - edge)
    local y2 = math.min(top + 158, cy + edge)
    draw.rect(x1, y1, x2 - x1, y2 - y1, "344c39")

    -- Keep grid lines anchored to world coordinates as the scale changes.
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

    draw.line(left + 14, top + 21, left + 18, top + 12, gold)
    draw.line(left + 18, top + 12, left + 22, top + 21, gold)
    draw.text(left + 13, top + 35, "N", 13, text)

    -- Static boar spawns from maps/campsite.json.
    draw.circle(cx - 9 * scale, cy - 16 * scale, 3, tracks)
    draw.circle(cx + 9 * scale, cy - 16 * scale, 3, tracks)
    draw.circle(cx - 17 * scale, cy - scale, 3, tracks)
    draw.circle(cx + 17 * scale, cy + scale, 3, tracks)
    draw.circle(cx - 9 * scale, cy + 14 * scale, 3, tracks)
    draw.circle(cx + 6 * scale, cy + 16 * scale, 3, tracks)

    draw.circle(cx, cy, 7 * scale, "8f865c66")
    draw.circle(cx, cy, 5.8 * scale, "796345")
    if scale >= 2.5 then
        local row = cy - 3.5 * scale
        local tent = 5 * scale
        draw.line(cx - tent - 5, row + 3, cx - tent, row - 4, "68d7c5")
        draw.line(cx - tent, row - 4, cx - tent + 5, row + 3, "68d7c5")
        draw.line(cx + tent - 5, row + 3, cx + tent, row - 4, "ff925c")
        draw.line(cx + tent, row - 4, cx + tent + 5, row + 3, "ff925c")
    end
    draw.circle(cx, cy, 6, ink)
    draw.circle(cx, cy, 4, gold)
    local gateX = cx + 5 * scale
    local gateY = cy + 1.1 * scale
    draw.circle(gateX, gateY, 4, portal)
    draw.circle(gateX, gateY, 2, ink)

    local px = cx + x * scale
    local py = cy + z * scale
    draw.circle(px, py, 9, "55ebbd44")
    draw.circle(px, py, 6, ink)
    draw.circle(px, py, 4, mint)

    local key = top + 173
    draw.circle(left + 13, key, 4, mint)
    draw.text(left + 21, key + 4, "You", 12, text)
    draw.circle(left + 52, key, 4, gold)
    draw.text(left + 60, key + 4, "Camp", 12, text)
    draw.circle(left + 104, key, 4, portal)
    draw.circle(left + 104, key, 2, ink)
    draw.text(left + 112, key + 4, "Portal", 12, text)
    draw.circle(left + 155, key, 3, tracks)
    draw.text(left + 163, key + 4, "Boar spawn", 12, text)
end)
