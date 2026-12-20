local punch = {damage = 12, reach = 1, cooldown = 1.25, windup = 0.25, animation = "punch"}
local bite = {damage = 7, reach = 0.65, cooldown = 1.67, windup = 0.25, animation = "bite"}

ecs.prefab("skeleton", {
    Nameplate = {text = "Skeleton"},
    Model = {id = "skeleton", meshSet = "skeleton"},
    Rig = {id = "skeleton"},
    Collider = {},
    Movement = {speed = 3.35, patrol = 0.92, pause = 2.6, leash = 7},
    Vision = {range = 5},
    Patrol = {radius = 2.3},
    Targeting = {mode = "hostile"},
    Health = {max = 29},
    RigStyle = {breakOnDeath = true},
    Skeleton = {},
    MeleeAttack = punch,
    Lootable = {seconds = 45, drops = "skeleton"},
    ReturnDelay = {seconds = 10},
})

local vital = {skull = true, neck = true, spine = true, lumbar = true, pelvis = true}
hook.Add("PartHit", "Skeleton.bones", function(hit)
    if not hit.components.Skeleton then return end
    return {detach = true, shatter = true, damage = 1, lethal = vital[hit.part], restore = 8}
end)

local function adapt(e)
    local left, right = e:hasPart("left_hand"), e:hasPart("right_hand")
    local legs = (e:hasPart("left_shin") and 1 or 0) + (e:hasPart("right_shin") and 1 or 0)
    if legs == 0 or not (left or right or e:hasPart("jaw")) then
        e:die()
        return
    end
    local injured = not (e:hasPart("left_foot") and e:hasPart("right_foot"))
    local movement = e:get("Movement")
    movement.speed = legs == 1 and 1.45 or injured and 2.25 or 3.35
    e:set("Movement", movement)
    if left and right then
        e:set("MeleeAttack", punch)
    elseif left or right then
        e:set("MeleeAttack", {damage = 12, reach = 1, cooldown = 1.5, windup = 0.25,
            animation = left and "punch_left" or "punch"})
    else
        e:set("MeleeAttack", bite)
    end
end
ecs.on("PartDestroyed", {"Skeleton"}, adapt)
ecs.on("PartsRestored", {"Skeleton"}, function(e)
    local health = e:get("Health")
    health.current = health.max
    e:set("Health", health)
    adapt(e)
end)
