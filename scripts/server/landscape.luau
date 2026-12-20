if landscape.alignToGround then
    landscape.alignToGround("outcrop")
    landscape.alignToGround("pebble")
    landscape.alignToGround("bracken")
    landscape.alignToGround("tussock")
end

local edge = landscape.field_limit + 0.45
local sections = math.ceil(2 * edge / 3.3)
local span = 2 * edge / sections
for side = 0, 3 do
    local yaw = side * math.pi / 2
    for i = 0, sections - 1 do
        local along = i * span - edge
        local x = along * math.cos(yaw) + edge * math.sin(yaw)
        local z = edge * math.cos(yaw) - along * math.sin(yaw)
        local endHeight = landscape.height(x + span * math.cos(yaw), z - span * math.sin(yaw))
        local slope = (endHeight - landscape.height(x, z)) / span
        landscape.place("rail", x, 0, z, yaw, span / 3.3, {slope = slope})
    end
end

local pine = {visual = "fir", collider = {radius = 0.25, height = 2.4}}
local oak = {visual = "oak", collider = {radius = 0.39, height = 3.2}}
local rock = {visual = "outcrop", collider = {radius = 1.25, height = 1.45}}

-- Jitter a grid so trunks stay separated. Keep layout randomness local to each grove.
local function grove(model, seed, x0, z0, width, depth, columns, rows, small, large)
    local function draw()
        seed = seed * 48271 % 2147483647
        return seed / 2147483647
    end
    local jitter = model == rock and 0.32 or 0.59
    for row = 1, rows do
        for col = 1, columns do
            local x = x0 + (col - 0.5 + jitter * (draw() - 0.5)) * width / columns
            local z = z0 + (row - 0.5 + jitter * (draw() - 0.5)) * depth / rows
            local scale = small + (large - small) * draw()
            landscape.place(model.visual, x, 0, z, draw() * math.pi * 2, scale, model)
        end
    end
end

for side = -1, 1, 2 do
    grove(pine, 72 + side, 14 * side, 32, 18 * side, 44, 5, 11, 0.78, 1.62)
    grove(pine, 82 + side, 18 * side, -86, 10 * side, 46, 3, 6, 0.51, 1.15)
    grove(pine, 66 + side, 19 * side, -27, 16 * side, 8, 5, 2, 0.81, 1.45)
    grove(oak, 92 + side, -79, 20 * side, 42, 10 * side, 7, 2, 0.72, 1.45)
    grove(rock, 95 + side, 37, 17 * side, 42, 9 * side, 10, 2, 0.58, 1.43)
    grove(rock, 132 + side, 20 * side, 22, 12 * side, 9, 3, 2, 0.51, 1.09)
end
grove(pine, 108, -29, 77, 58, 10, 14, 3, 0.87, 1.5)
grove(oak, 243, -87, -19, 9, 38, 2, 6, 0.91, 1.42)
grove(rock, 301, 79, -20, 9, 40, 2, 10, 0.65, 1.35)

-- Lay alternating rings of setts around the well and edge the four roads.
for ring = 1, 3 do
    local count = 12 + ring * 6
    local radius = 1.25 + ring * 0.53
    for i = 1, count do
        local angle = (i + ring * 0.5) * math.pi * 2 / count
        landscape.place("sett", radius * math.sin(angle), 0, radius * math.cos(angle), angle,
            0.97 + 0.035 * math.sin(7.3 * i + ring))
    end
end
for side = 0, 3 do
    local angle = side * math.pi / 2
    for i = 1, 64 do
        local along = 12 + i * 0.64 + 0.27 * math.sin(8.2 * i + side)
        local across = (1.53 + 0.38 * math.sin(i * 17 + side)) * (i % 2 == 0 and 1 or -1)
        landscape.place("pebble", along * math.cos(angle) - across * math.sin(angle), 0,
            along * math.sin(angle) + across * math.cos(angle), i, 0.55 + 0.28 * math.sin(i))
    end
end
