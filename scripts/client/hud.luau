local function state()
    local h = view.hud
    local s = view.saved
    local quests = {}
    for _, job in ipairs(shared.contracts) do
        table.insert(quests, {key = job.key, title = job.title, goal = job.goal, reward = job.reward,
            weekly = job.weekly == true, count = s[job.key] or 0, tracked = s["track_" .. job.key] ~= false})
    end
    ui.send("hud", {hp = h.hp, maxHp = h.maxHp, xp = h.xp, goal = h.goal, level = h.level,
        gold = s.gold or 0, silver = s.silver or 0, copper = s.copper or 0, quests = quests,
        area = view.data.area, hunts = view.data.hunts, jerky = view.profile.counts.jerky or 0,
        prompt = h.interaction, aiming = h.aiming, message = h.notice or h.reward or h.updated,
        invitation = view.data.incoming and not view.data.active and view.data.partner,
        dialogue = view.dialogue})
end
ui.receive("screen.ready", state)
hook.Add("Present", "Town.hud", state)

net.receive("questPaid", function()
    ui.send("reward", {key = net.readString()})
end)

hook.Add("Dialogue", "Town.talk", function()
    ui.send("menu", {name = "conversation"})
    state()
end)
