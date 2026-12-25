local px,pct=ui.px,ui.percent
local design=shared.design
local c=design.colors
local frame=ui.node(ui.hud(),{positionType="absolute",right=px(20),top=px(24)})
local box=ui.node(frame,{width=pct(100),height=pct(100),
    backgroundGradient={kind="radial",stops={{color="#3a4038"},{color="#1a201f"}}},
    borderRadius=pct(50),overflow="hidden",mask="circle",boxShadow=true,boxShadowBlur=px(16),
    boxShadowY=px(4),boxShadowColor="#00000080"})
local grid={}
for i=1,6 do
    local function line()
        return ui.node(box,{positionType="absolute",backgroundColor="#f3dcbd12"})
    end
    grid[i]={line(),line()}
end
local field=ui.node(box,{positionType="absolute",borderWidth=px(1),borderColor="#c9935a80"})
local townArea=ui.node(box,{positionType="absolute",backgroundColor="#e8c27a26",borderWidth=px(1),
    borderColor="#e8c27a55",borderRadius=pct(50)})
local layer=ui.node(box,{positionType="absolute",width=pct(100),height=pct(100)})
local icons={}
local colors={quest="#ffd479",inn=c.title,forge=c.title,portal="#cfc2ff",npc="#ffd9a0",paw="#ff9c86"}
local player=ui.image(box,{image="player_arrow",positionType="absolute",width=pct(12),height=pct(12),top=pct(44),left=pct(44)})
ui.image(frame,{image="compass",positionType="absolute",left=pct(-5),top=pct(-5),width=pct(110),height=pct(110)})
local function map()
    frame.visible=not view.menu and not view.hudHidden
    if not frame.visible then return end
    local size=design.mapSize()
    frame.width,frame.height=px(size),px(size)
    local x,z=view.player.x,view.player.z
    local limit=view.map.field_limit
    local scale=size/60
    field.left,field.top=px((30-limit-x)*scale),px((30-limit-z)*scale)
    field.width,field.height=px(2*limit*scale),px(2*limit*scale)
    for i,pair in ipairs(grid) do
        for axis,line in ipairs(pair) do
            local offset=(i-3)*10-((axis==1 and x or z)+limit)%10
            local length=math.sqrt(math.max(0,29*29-offset*offset))
            local a,b=px((30+offset)*scale),px((30-length)*scale)
            if axis==1 then
                line.left,line.top,line.width,line.height=a,b,px(1),px(2*length*scale)
            else
                line.left,line.top,line.width,line.height=b,a,px(2*length*scale),px(1)
            end
        end
    end
    local count=0
    local function marker(pos,kind,radius,image)
        if not colors[kind] then return end
        local dx,dz=pos.x-x,pos.z-z
        local distance=math.sqrt(dx*dx+dz*dz)
        if radius then
            if distance<=26 and radius>0 then
                townArea.visible=true
                townArea.left,townArea.top=px((30+dx-radius)*scale),px((30+dz-radius)*scale)
                townArea.width,townArea.height=px(2*radius*scale),px(2*radius*scale)
                return
            end
            local k=math.min(1,26/math.max(1,distance))
            dx,dz=dx*k,dz*k
        elseif distance>29 then return end
        count+=1
        local icon=icons[count]
        if not icon then
            icon=ui.image(layer,{positionType="absolute",width=pct(9),height=pct(9)})
            icons[count]=icon
        end
        icon.visible,icon.image,icon.color=true,image or kind,colors[kind]
        icon.left,icon.top=px(size*0.455+dx*scale),px(size*0.455+dz*scale)
    end
    local town=ecs.find("town")
    townArea.visible=false
    if town and town.Position then
        local trigger=town.Trigger or {}
        marker(town.Position,"inn",math.min(trigger.width or 0,trigger.depth or 0)/2)
    end
    for _,station in ipairs(ecs.query({"Position","Station"})) do marker(station.Position,station.Station.icon) end
    for _,gate in ipairs(ecs.query({"Position","Portal"})) do marker(gate.Position,"portal") end
    for _,goal in ipairs(shared.goals()) do marker(goal,"quest",0,goal.image) end
    for _,actor in ipairs(ecs.nearby(view.player,30,{"Actor"})) do
        if actor.NPC or actor.Health then marker(actor.Position,actor.NPC and "npc" or "paw") end
    end
    for i=count+1,#icons do icons[i].visible=false end
    player.rotate=-view.yaw
end
hook.Add("Present","Town.map",map)
