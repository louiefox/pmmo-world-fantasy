local px=ui.px
local box=ui.node(ui.hud(),{positionType="absolute",left=px(16),top=px(20),width=px(164),height=px(164),
    backgroundColor="#191811e6",borderRadius=px(82),overflow="hidden"})
ui.image(box,{image="compass",width=px(164),height=px(164)})
local player=ui.image(box,{image="player_arrow",positionType="absolute",width=px(18),height=px(18),top=px(73),left=px(73)})
local icons={}
local function map()
    box.visible=not view.menu and not view.hudHidden
    if view.menu then return end
    local markers = {}
    for _, station in ipairs(ecs.query({"Position", "Station"})) do
        table.insert(markers, {x = station.Position.x, z = station.Position.z, icon = station.Station.icon})
    end
    for _, gate in ipairs(ecs.query({"Position", "Portal"})) do
        table.insert(markers, {x = gate.Position.x, z = gate.Position.z, icon = "portal"})
    end
    for _, actor in ipairs(ecs.nearby(view.player, 30, {"Actor"})) do
        if actor.NPC or actor.Health then
            table.insert(markers, {x = actor.Position.x, z = actor.Position.z, icon = actor.NPC and "npc" or "paw"})
        end
    end
    player.rotate=-view.yaw
    local allowed={forge=true,inn=true,portal=true,npc=true,paw=true}
    for i,m in ipairs(markers) do
        local icon=icons[i]
        if not icon then
            icon=ui.image(box,{positionType="absolute",width=px(13),height=px(13)})
            icons[i]=icon
        end
        local x,z=m.x-view.player.x,m.z-view.player.z
        local scale=math.min(2.2,69/math.max(1,math.sqrt(x*x+z*z)))
        icon.image=allowed[m.icon] and m.icon or "npc"
        icon.left,icon.top=px(76+x*scale),px(76+z*scale)
        icon.visible=true
    end
    for i=#markers+1,#icons do icons[i].visible=false end
end
hook.Add("Present", "Town.map", map)
