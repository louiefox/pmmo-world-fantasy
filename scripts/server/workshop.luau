local actions = {}
local function register(station, recipes)
    for _, recipe in ipairs(recipes) do
        local cost = {[recipe.material] = recipe.amount}
        if recipe.secondary then cost[recipe.secondary] = recipe.extra end
        actions[recipe.id] = {station = station, cost = cost, result = {[recipe.id] = 1},
            message = "Made " .. recipe.label}
    end
end
register("forge", shared.forge)
register("inn", shared.kitchen)
for _, row in ipairs(shared.salvage) do
    actions["break_" .. row.id] = {station = "forge", cost = {[row.id] = 1}, result = {[row.yieldKind] = 1},
        message = "Salvaged " .. row.label .. " for 1 " .. row.yieldKind}
end

net.receive("workshop", function(_, player)
    if player.session_blocked or player.seated or player.storage_open then return end
    local id = net.readString()
    local action = actions[id]
    if not action or player.hp <= 0 then return end
    if not player:inside(action.station) then
        player:notice("Move closer to the " .. action.station)
        return
    end
    if id == "break_sword" and shared.count(player, "sword") <= 1 then
        player:notice("Keep your last sword")
        return
    end
    if shared.craft(player, action.cost, action.result) then
        player:notice(action.message)
    else
        player:notice("Check ingredients and free space")
    end
end)

input.bind("H")
hook.Add("Input", "Inn.eat", function(player, key)
    if key ~= "H" or player.hp <= 0 then return end
    if player.hp >= 100 then
        player:notice("Already at full health")
    elseif shared.count(player, "jerky") == 0 then
        player:notice("Cook boar meat at the inn first")
    elseif shared.craft(player, {jerky = 1}, {}) then
        player:heal(35)
    end
end)
