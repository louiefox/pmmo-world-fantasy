local starts = {}

local function current(player)
    return shared.lessons[player.saved.tutorial or 0]
end

local function finish(player, key)
    local lesson = current(player)
    if not lesson or lesson.key ~= key then return end
    local index = player.saved.tutorial + 1
    if shared.lessons[index] then
        player:save("tutorial", index)
    elseif player:save("tutorial", 0) and shared.pay(player, shared.lessonReward) then
        net.start("tutorialDone")
        net.send(player)
    end
end

local function veteran(player)
    local saved = player.saved
    if (saved.gold or 0) + (saved.silver or 0) + (saved.copper or 0) > 0 then return true end
    for _, job in ipairs(shared.contracts) do
        if (saved[job.key] or 0) > 0 then return true end
    end
    return false
end

hook.Add("Tick", "Tutorial.progress", function(player)
    if player.session_blocked then return end
    if player.saved.tutorial == nil then
        player:save("tutorial", veteran(player) and 0 or 1)
        return
    end
    local lesson = current(player)
    if not lesson then
        starts[player.id] = nil
        return
    end
    if lesson.key == "walk" then
        local from = starts[player.id]
        if not from then
            starts[player.id] = {x = player.x, z = player.z}
        elseif vec2.distanceXZ(from, player) > 4 then
            finish(player, "walk")
        end
    elseif lesson.key == "travel" then
        if player:inside(lesson.place) then finish(player, "travel") end
    elseif lesson.key == "loot" then
        if shared.count(player, "meat") > 0 then finish(player, "loot") end
    elseif lesson.key == "cook" then
        if shared.count(player, "jerky") > 0 then finish(player, "cook") end
    end
end)

hook.Add("Talk", "Tutorial.talk", function(player, npc)
    if npc == "mira" then finish(player, "talk") end
end)

hook.Add("Kill", "Tutorial.hunt", function(player, kind)
    if kind == "boar" then finish(player, "hunt") end
end)

hook.Add("Leave", "Tutorial.leave", function(id) starts[id] = nil end)

net.receive("mapOpened", function(_, player) finish(player, "map") end)

net.receive("skipTutorial", function(_, player)
    if not player.session_blocked and current(player) then player:save("tutorial", 0) end
end)

local settings = {mute_music = true, mute_ambience = true}
net.receive("setting", function(_, player)
    local key = net.readString()
    local value = net.readBool()
    if settings[key] and not player.session_blocked then player:save(key, value) end
end)
