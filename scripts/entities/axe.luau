ecs.prefab("axe", {
    Item = {name = "Battle axe", width = 3, height = 1, slot = "main", tint = "62d8ff"},
    Model = {id = "axe", edge = 0.69, tip = 0.82},
    Tool = {aim_reach = 2.2},
    Blade = {damage = 20, reach = 2.2, half_angle_degrees = 70, interval_ticks = 30, impact_ticks = 12},
    Cleave = {damage = 24, reach = 2.2, half_angle_degrees = 95, interval_ticks = 56, impact_ticks = 26},
})

ecs.on("SecondaryReleased", {"Cleave"}, function(axe)
    local attack = axe:get("Cleave")
    local held = axe:get("ToolInput").secondaryTicks
    attack.damage += math.min(14, math.floor(held / 3))
    axe:emit("Swing", attack)
end)
