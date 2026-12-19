ecs.prefab("wolf", {
    Rig = {id = "boar", aimHeight = 0.58},
    RigStyle = {labelHeight = 1.38},
    Model = {id = "wolf"},
    Nameplate = {text = "Greyfang wolf"},
    Health = {max = 48},
    Collider = {height = 1, radius = 0.4},
    Movement = {speed = 6.6, patrol = 1.55, pause = 1, leash = 13},
    Vision = {range = 11},
    Targeting = {mode = "hostile"},
    MeleeAttack = {damage = 13, reach = 1.52, height = 0.78, windup = 0.27, cooldown = 1.24},
    Lootable = {seconds = 50, drops = "wolf"},
    ReturnDelay = {seconds = 22},
    Wolf = {},
})

ecs.on("Spawned", {"Wolf"}, function(wolf)
    local p = wolf:get("Home")
    wolf:patrol({
        {x = p.x + 3, z = p.z - 2}, {x = p.x - 3, z = p.z - 1},
        {x = p.x - 2, z = p.z + 3}, {x = p.x + 2, z = p.z + 1},
    })
end)

ecs.prefab("crystalback", {
    Rig = {id = "boar", aimHeight = 0.62},
    RigStyle = {labelHeight = 1.72},
    Model = {id = "crystalback"},
    Nameplate = {text = "Crystalback"},
    Health = {max = 112},
    Collider = {height = 1.25, radius = 0.48},
    Movement = {speed = 2.85, leash = 10},
    ReturnHome = {},
    Vision = {range = 10},
    Targeting = {mode = "retaliate"},
    MeleeAttack = {damage = 28, reach = 1.95, height = 0.89, windup = 0.74, cooldown = 2.1},
    Lootable = {seconds = 60, drops = "crystalback"},
    ReturnDelay = {seconds = 30},
    Crystalback = {},
})

hook.Add("PartHit", "Frontier.weakness", function(hit)
    if hit.components.Crystalback then
        return {damage = math.round(hit.damage * (hit.part == "head" and 1.75 or 0.75))}
    elseif hit.components.Wolf then
        return {mark = true, damage = math.round(hit.damage * (hit.part == "head" and 1.5 or 1))}
    end
end)

ecs.prefab("raider", {
    Rig = {id = "human"},
    Appearance = {outfit = "rowan", hood = true, hair = "382930", color = "7b3033"},
    Nameplate = {text = "Ridge archer"},
    Inventory = {loadout = "raider", weapon = "main"},
    Health = {max = 74},
    Collider = {},
    Movement = {speed = 3.6, leash = 19},
    Vision = {range = 18},
    ReturnHome = {},
    Targeting = {mode = "hostile"},
    RangedAttack = {preferredRange = 12, spread = 0.035, reaction = 0.85, burst = 2, pause = 1.5},
    Lootable = {seconds = 60, drops = "raider"},
    ReturnDelay = {seconds = 35},
})
