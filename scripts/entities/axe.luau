ecs.prefab("axe", {
    Item = {name = "Battle axe", width = 3, height = 1, slot = "main", tint = "62d8ff"},
    Model = {id = "axe", edge = 0.69, tip = 0.82},
    Tool = {aim_reach = 2.2},
    Blade = {damage = 20, reach = 2.2, half_angle_degrees = 70, interval_ticks = 30, impact_ticks = 12},
    Cleave = {damage = 24, reach = 2.2, half_angle_degrees = 95, interval_ticks = 56, impact_ticks = 26},
}, {stats = {damage = "Blade.damage", reach = "Blade.reach", cleave_damage = "Cleave.damage"}})

ecs.prefab("fang_axe", {
    Item = {name = "Fang axe", width = 3, height = 1, slot = "main", tint = "ff9567", rarity = "rare"},
    Model = {id = "fang_axe", edge = 0.69, tip = 0.82},
    Tool = {aim_reach = 2.2},
    Blade = {damage = 31, reach = 2.2, half_angle_degrees = 78, interval_ticks = 35, impact_ticks = 15},
    Cleave = {damage = 38, reach = 2.2, half_angle_degrees = 110, interval_ticks = 60, impact_ticks = 27},
}, {stats = {damage = "Blade.damage", reach = "Blade.reach", cleave_damage = "Cleave.damage"}})

ecs.on("SecondaryReleased", {"Cleave"}, function(axe)
    local attack = axe:get("Cleave")
    local held = axe:get("ToolInput").secondaryTicks
    attack.damage += math.min(14, math.floor(held / 3))
    axe:emit("Swing", attack)
end)
