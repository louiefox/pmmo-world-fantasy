return function(event, player, subject, world)
    if event == "zone_enter" and subject == "camp" then
        return {hud = tostring(world.hunted or 0), player_key = "in_camp", player_value = 1}
    elseif event == "zone_leave" and subject == "camp" then
        return {hud = "", player_key = "in_camp", player_value = 0}
    elseif event == "tick" and player.state.in_camp == 1 then
        return {hud = tostring(world.hunted or 0)}
    end
    if event == "kill" and subject == "boar" then
        local count = (world.hunted or 0) + 1
        local action = {key = "hunted", value = count}
        if count % 10 == 0 then
            action.notice = "The camp has hunted " .. count .. " boars"
        end
        return action
    end
end
