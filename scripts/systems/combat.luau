hook.Add("WeaponHit", "Combat.armor", function(_, attacker, victim, _, damage, weapon)
    if attacker < 0 and victim.id > 0 and weapon == "melee" and victim.armor ~= nil then
        return math.max(0, damage - victim.armor)
    end
end)

local function use(tool, interval)
    local tick = tool:get("ToolInput").tick
    local cooldown = tool:get("Cooldown")
    if not tool:has("Aim") or cooldown and cooldown.ready > tick then return false end
    tool:set("Cooldown", {ready = tick + interval})
    return true
end

ecs.on("PrimaryPressed", {"Blade"}, function(tool)
    tool:emit("Swing", tool:get("Blade"))
end)

ecs.on("Swing", {"Blade", "ToolInput"}, function(tool, attack)
    if use(tool, attack.interval_ticks) then tool:sweep(attack) end
end)

ecs.system({"Bow", "ToolInput"}, function(tool)
    local input = tool:get("ToolInput")
    if not input.primaryPressed and not input.primaryHeld then return end
    local bow = tool:get("Bow")
    if use(tool, bow.interval) then
        tool:cast({damage = bow.damage, range = bow.range, speed = bow.speed, interval_ticks = bow.interval,
            components = {Gravity = {acceleration = bow.gravity}}})
    end
end)

ecs.system({"Projectile", "Gravity", "Velocity"}, function(arrow, dt)
    local velocity = arrow:get("Velocity")
    velocity.y -= arrow:get("Gravity").acceleration * dt
    arrow:set("Velocity", velocity)
end)
