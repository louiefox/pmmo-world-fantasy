hook.Add("WeaponHit", "Combat.armor", function(_, attacker, victim, _, damage, weapon)
    if attacker < 0 and victim.id > 0 and weapon == "melee" and victim.equipped then
        local armor = 0
        for _, piece in pairs(victim.equipped) do
            armor += piece.properties.armor or 0
        end
        return math.max(0, damage - armor)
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
