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
