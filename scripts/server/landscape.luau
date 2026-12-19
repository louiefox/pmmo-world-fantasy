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

-- Lay alternating rings of setts around the well and edge the four roads.
for ring = 1, 3 do
    local count = 12 + ring * 6
    local radius = 1.25 + ring * 0.53
    for i = 1, count do
        local angle = (i + ring * 0.5) * math.pi * 2 / count
        landscape.place("sett", radius * math.sin(angle), 0, radius * math.cos(angle), angle)
    end
end
for side = 0, 3 do
    local angle = side * math.pi / 2
    for i = 1, 64 do
        local along = 12 + i * 0.58
        local across = (1.4 + 0.25 * math.sin(i * 17)) * (i % 2 == 0 and 1 or -1)
        landscape.place("pebble", along * math.cos(angle) - across * math.sin(angle), 0,
            along * math.sin(angle) + across * math.cos(angle), i, 0.55 + 0.28 * math.sin(i))
    end
end
