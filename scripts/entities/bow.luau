ecs.prefab("bow", {
    Item = {name = "Sunwood bow", width = 3, height = 1, slot = "main", tint = "ffce67"},
    Model = {id = "bow"},
    Tool = {shoulder = true},
    Bow = {damage = 24, speed = 32, gravity = 5, range = 32, interval = 54},
}, {
    presentation = {
        grip = {0, 0.095, 0.27}, support = {-0.033, 0.065, -0.234}, muzzle = {0, 0.095, -0.625},
        projectile = "arrow",
    },
    replicate = {"Camera"},
})

ecs.on("SecondaryPressed", {"Bow"}, function(bow)
    bow:set("Camera", {zoom = 1.35, sensitivity = 0.8})
end)

local function lower(bow)
    bow:remove("Camera")
end
ecs.on("SecondaryReleased", {"Bow"}, lower)
ecs.on("InputCancelled", {"Bow"}, lower)
ecs.on("Unequipped", {"Bow"}, lower)
