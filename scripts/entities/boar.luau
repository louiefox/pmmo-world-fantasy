ecs.prefab("boar", {
    Rig = {id = "boar", aimHeight = 0.55},
    RigStyle = {labelHeight = 1.17},
    Boar = {},
    Reward = {xp = 25},
    Recovery = {delay = 4, pause = 1},
    Model = {id = "boar"},
    Nameplate = {text = "Wild boar"},
    Health = {max = 60},
    Movement = {speed = 4.2, patrol = 0.85, pause = 2, leash = 9},
    Collider = {height = 0.94, radius = 0.43},
    Faction = {id = "wildlife"},
    Vision = {range = 9},
    Targeting = {mode = "retaliate"},
    MeleeAttack = {damage = 10, reach = 1.45, height = 0.76, lowHeight = 0.44, lowDamage = 8, windup = 0.5, cooldown = 1.5},
    Lootable = {seconds = 60, drops = "boar"},
    Respawn = {seconds = 10},
})

ecs.on("Spawned", {"Boar"}, function(e)
    local p = e:get("Home")
    e:patrol({
        {x = p.x + 1.6, z = p.z + 0.8}, {x = p.x - 1.4, z = p.z + 1.3},
        {x = p.x - 0.8, z = p.z - 1.2}, {x = p.x + 1.2, z = p.z - 0.9},
    })
end)

local legs = {leg0 = true, leg1 = true, leg2 = true, leg3 = true}
hook.Add("PartHit", "Boar.injuries", function(hit)
    if not hit.components.Boar then return end
    if legs[hit.part] then return {detach = true, mark = true} end
    local multiplier = hit.part == "head" and (hit.projectile and 2 or 1.5) or 1
    return {mark = true, damage = math.round(hit.damage * multiplier)}
end)

local function adapt(boar)
    local lost = 0
    for leg in pairs(legs) do
        if not boar:hasPart(leg) then lost += 1 end
    end
    local movement = boar:get("Movement")
    movement.clip = lost > 0 and "limp" or "walk"
    movement.speed = 4.2 - 0.65 * lost
    movement.patrol = math.max(0, 0.85 - 0.65 * lost)
    boar:set("Movement", movement)
    local bite = boar:get("MeleeAttack")
    bite.height = 0.76 - 0.05 * lost
    boar:set("MeleeAttack", bite)
end
ecs.on("PartDestroyed", {"Boar"}, adapt)
ecs.on("PartsRestored", {"Boar"}, adapt)
ecs.on("Recovered", {"Boar"}, function(boar) boar:restoreParts() end)
