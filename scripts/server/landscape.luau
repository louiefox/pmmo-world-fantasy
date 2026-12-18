local edge = landscape.field_limit + 0.45
local sections = math.ceil(2 * edge / 3.3)
local span = 2 * edge / sections
for side = 0, 3 do
    local yaw = side * math.pi / 2
    for i = 0, sections - 1 do
        local along = i * span - edge
        local x = along * math.cos(yaw) + edge * math.sin(yaw)
        local z = edge * math.cos(yaw) - along * math.sin(yaw)
        landscape.place("rail", x, 0, z, yaw, span / 3.3)
    end
end

-- Scatter loose stones around the hearth, leaving the fire itself clear.
for i = 1, 84 do
    local angle = i * 2.39996
    local radius = 1.65 + 4.15 * ((i * 37) % 83) / 83
    landscape.place("pebble", radius * math.cos(angle), 0, radius * math.sin(angle),
        angle % (2 * math.pi), 0.5 + 0.4 * (1 + math.sin(i)))
end
