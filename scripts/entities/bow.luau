local function bowPrefab(id, name, tint, attack, rarity)
    ecs.prefab(id, {
        Item = {name = name, width = 3, height = 1, slot = "main", tint = tint, rarity = rarity},
        Model = {id = id},
        Tool = {shoulder = true},
        Bow = attack,
    }, {
        stats = {damage = "Bow.damage", range = "Bow.range"},
        presentation = {
            grip = {0, 0.095, 0.27}, support = {-0.033, 0.065, -0.234}, muzzle = {0, 0.095, -0.625},
            projectile = "arrow",
        },
        replicate = {"Camera"},
    })
end

bowPrefab("bow", "Sunwood bow", "ffce67", {damage = 24, speed = 32, gravity = 5, range = 32, interval = 54})
bowPrefab("rune_bow", "Rune bow", "c193f0", {damage = 32, speed = 40, gravity = 4, range = 39, interval = 54}, "epic")

ecs.on("SecondaryPressed", {"Bow"}, function(bow)
    bow:set("Camera", {zoom = 1.35, sensitivity = 0.8})
end)

local function lower(bow)
    bow:remove("Camera")
end
ecs.on("SecondaryReleased", {"Bow"}, lower)
ecs.on("InputCancelled", {"Bow"}, lower)
ecs.on("Unequipped", {"Bow"}, lower)
