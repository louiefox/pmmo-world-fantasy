return function(event, player, subject, world)
    if event == "kill" and subject == "boar" then
        local count = (world.hunted or 0) + 1
        local action = {key = "hunted", value = count}
        if count % 10 == 0 then
            action.notice = "The camp has hunted " .. count .. " boars"
        end
        return action
    end
end
