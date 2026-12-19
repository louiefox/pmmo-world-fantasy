ecs.prefab("sword", {
    Item = {name = "Sword", width = 3, height = 1, slot = "main", tint = "62d8ff"},
    Model = {id = "sword", edge = 0.88, tip = 1.002},
    Tool = {aim_reach = 2.2},
    Blade = {damage = 20, reach = 2.2, half_angle_degrees = 70, interval_ticks = 30, impact_ticks = 12},
    Thrust = {damage = 30, reach = 2.7, half_angle_degrees = 30, interval_ticks = 44, impact_ticks = 17},
}, {stats = {damage = "Blade.damage", reach = "Blade.reach", thrust_damage = "Thrust.damage"}})

ecs.prefab("dawnblade", {
    Item = {name = "Dawnblade", width = 3, height = 1, slot = "main", tint = "ffce67", rarity = "rare"},
    Model = {id = "dawnblade", edge = 0.88, tip = 1.002},
    Tool = {aim_reach = 2.2},
    Blade = {damage = 26, reach = 2.2, half_angle_degrees = 70, interval_ticks = 28, impact_ticks = 11},
    Thrust = {damage = 39, reach = 2.7, half_angle_degrees = 30, interval_ticks = 42, impact_ticks = 16},
}, {stats = {damage = "Blade.damage", reach = "Blade.reach", thrust_damage = "Thrust.damage"}})

ecs.on("SecondaryPressed", {"Thrust"}, function(sword)
    sword:emit("Swing", sword:get("Thrust"))
end)
