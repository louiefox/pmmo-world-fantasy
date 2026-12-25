local px,pct=ui.px,ui.percent
local design=shared.design
local kit,c=design.kit,design.colors
local gold="#ffd479"

local root=kit.menu("map",{maxWidth=pct(97),maxHeight=pct(96),padding=px(20),gap=px(14),flexDirection="column"})
design.slab(root)
local function close() ui.closeMenu(root) end
root.onBack=close
local header=ui.node(root,{alignItems="center",gap=px(12),flexShrink=0})
ui.image(header,{image="map",width=px(24),height=px(24),color=c.bronze})
kit.text(header,{text="World map",flexGrow=1},"title")
design.iconButton(header,"close","Close",close,17)
local body=ui.node(root,{gap=px(20),flexShrink=1,minHeight=px(0)})

local land=ui.node(body,{flexShrink=0,overflow="hidden",borderWidth=px(1),borderColor=c.bronze,backgroundColor=c.ink})
ui.image(land,{image="map_land",imageFit="stretch",positionType="absolute",width=pct(100),height=pct(100)})
local limit=1
local function place(widget,x,z)
    widget.left=pct((x+limit)/(2*limit)*100)
    widget.top=pct((z+limit)/(2*limit)*100)
end
local function pin(image,size,color)
    return ui.image(land,{image=image,positionType="absolute",width=px(size),height=px(size),
        translateX=pct(-50),translateY=pct(-50),color=color})
end
local names={}
for i,spot in ipairs(shared.places) do
    local plate=ui.node(land,{positionType="absolute",translateX=pct(-50),translateY=pct(-50),
        paddingX=px(8),paddingY=px(1),backgroundColor="#0f1214b0"})
    names[i]={plate=plate,label=kit.text(plate,{text=spot.title,font="display",color=c.title,textWrap="none"})}
end
local fixed,people,marks={},{},{}
for i=1,8 do fixed[i]=pin("inn",18,c.title) end
for i=1,16 do people[i]=pin("point",9,"#9cc9f2") end
for i=1,#shared.contracts+1 do
    local box=ui.node(land,{positionType="absolute",width=px(34),height=px(34),translateX=pct(-50),translateY=pct(-50),
        alignItems="center",justifyContent="center",borderRadius=pct(50),backgroundColor="#0f1214d8",
        borderWidth=px(2),borderColor=gold})
    marks[i]={box=box,icon=ui.image(box,{width=px(20),height=px(20),color=gold})}
end
local arrow=pin("player_arrow",26,"#ffffff")

local side=kit.scroll(body,{flexShrink=1,flexGrow=1,minHeight=px(0),flexDirection="column"})
local list=ui.node(side,{width=pct(100),gap=px(10),flexDirection="column"})
local function heading(caption)
    return kit.text(list,{text=caption,font="display",fontSize=19,color=c.title,flexShrink=0})
end
heading("Quests")
local jobs={}
for i,job in ipairs(shared.contracts) do
    local row=ui.node(list,{gap=px(10),alignItems="center",flexShrink=0})
    ui.image(row,{image="quest_"..job.kind,width=px(24),height=px(24),color=gold,flexShrink=0})
    local lines=ui.node(row,{flexDirection="column",gap=px(2),flexShrink=1})
    kit.text(lines,{text=job.title,fontSize=16})
    jobs[i]={row=row,status=kit.text(lines,{fontSize=13,color=c.muted})}
end
heading("Sound").marginTop=px(8)
local switches={}
local function switch(key,caption)
    local b=kit.button(list,{label=caption,height=px(38),flexShrink=0},"action")
    local label=kit.text(b,{text=caption})
    b.onPress=function()
        net.start("setting")
        net.writeString(key)
        net.writeBool(not view.saved[key])
        net.send()
    end
    switches[key]={caption=caption,label=label}
end
switch("mute_music","Music")
switch("mute_ambience","Ambience")

hook.Add("Input","Map.toggle",function(key,down)
    if key~="N" or not down then return end
    if view.menu=="map" then
        close()
    elseif not view.menu and view.player.hp>0 then
        ui.openMenu(root,{"N"})
        if view.menu=="map" then
            net.start("mapOpened")
            net.send()
        end
    end
end)

local function titleOf(kind)
    for _,spot in ipairs(shared.places) do
        if spot.kind==kind then return spot.title end
    end
end
local function layout()
    local narrow=view.width<760
    local size=math.floor(narrow and math.min(view.width*0.97-42,view.height*0.55)
        or math.min(view.height*0.96-110,view.width*0.97-320,720))
    root.width=px(size+(narrow and 42 or 302))
    body.flexDirection=narrow and "column" or "row"
    land.width,land.height=px(size),px(size)
    for i,spot in ipairs(shared.places) do
        names[i].label.fontSize=size<420 and 12 or 17
        local at=ecs.find(spot.id).Position
        place(names[i].plate,at.x,at.z-14)
    end
end
hook.Add("Present","Map.contents",function()
    if view.menu~="map" then return end
    limit=view.map.field_limit
    layout()
    local used=0
    local function show(image,at,color)
        used+=1
        local icon=fixed[used]
        if not icon then return end
        icon.visible,icon.image,icon.color=true,image,color
        place(icon,at.x,at.z)
    end
    for _,station in ipairs(ecs.query({"Position","Station"})) do show(station.Station.icon,station.Position,c.title) end
    for _,gate in ipairs(ecs.query({"Position","Portal"})) do show("portal",gate.Position,"#cfc2ff") end
    for i=used+1,#fixed do fixed[i].visible=false end

    used=0
    for _,peer in ipairs(ecs.query({"Position","Player"})) do
        if peer.Player.id~=view.player.id and peer.Player.hp>0 and used<#people then
            used+=1
            people[used].visible=true
            place(people[used],peer.Position.x,peer.Position.z)
        end
    end
    for i=used+1,#people do people[i].visible=false end

    local goals=shared.goals()
    local pulse=1+0.07*math.sin(world.time()*4)
    for i,mark in ipairs(marks) do
        local goal=goals[i]
        mark.box.visible=goal~=nil
        if goal then
            mark.icon.image=goal.image
            mark.box.scale=pulse
            place(mark.box,goal.x,goal.z)
        end
    end
    place(arrow,view.player.x,view.player.z)
    arrow.rotate=-view.yaw

    for i,job in ipairs(shared.contracts) do
        local n=view.saved[job.key] or 0
        local done=n>=job.goal
        jobs[i].status.text=done and (job.weekly and "Complete this week" or "Complete today")
            or n.."/"..job.goal.."   "..titleOf(job.kind)
        jobs[i].row.opacity=done and 0.5 or 1
    end
    for key,s in pairs(switches) do s.label.text=s.caption..(view.saved[key] and ": off" or ": on") end
end)
