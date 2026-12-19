local actions = {}
local function register(station, recipes)
    for _, recipe in ipairs(recipes) do
        local cost = {}
        for i = 3, #recipe, 2 do
            cost[recipe[i]] = recipe[i + 1]
        end
        actions[recipe[1]] = {station = station, cost = cost, result = {[recipe[1]] = 1},
            message = "Made " .. recipe[2]}
    end
end
register("forge", shared.forge)
register("inn", shared.kitchen)
for _, row in ipairs(shared.salvage) do
    actions["break_" .. row[1]] = {station = "forge", cost = {[row[1]] = 1}, result = {[row[3]] = 1},
        message = "Salvaged " .. row[2] .. " for 1 " .. row[3]}
end

hook.Add("MenuAction", "Workshop.exchange", function(player, id)
    local action = actions[id]
    if not action or player.hp <= 0 then return end
    if not player.zones[action.station] then
        player:notice("Move closer to the " .. action.station)
        return
    end
    if id == "break_bow" and player:count("bow") <= 1 then
        player:notice("Keep your last Sunwood bow")
        return
    end
    if player:exchange(action.cost, action.result) then
        player:notice(action.message)
    end
end)

input.bind("H")
hook.Add("Input", "Inn.eat", function(player, key)
    if key ~= "H" or player.hp <= 0 then return end
    if player.hp >= 100 then
        player:notice("Already at full health")
    elseif player:count("jerky") == 0 then
        player:notice("Cook boar meat at the inn first")
    elseif player:exchange({jerky = 1}, {}) then
        player:heal(35)
    end
end)
