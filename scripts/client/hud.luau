local px,pct=ui.px,ui.percent
local design=shared.design
local kit,c=design.kit,design.colors
local root=ui.node(ui.hud(),{width=pct(100),height=pct(100)})
local function keycap(parent,key)
    local frame=ui.node(parent,{backgroundColor=c.ink,borderColor=c.bronze,borderWidth=px(1),
        minWidth=px(23),height=px(23),paddingX=px(6),alignItems="center",justifyContent="center"})
    return frame,kit.text(frame,{text=key,fontSize=13,color=c.title})
end
local function label(parent,size,color)
    return kit.text(parent,{fontSize=size,color=color},"shadowed")
end

local area=label(root,30,c.title)
area.font,area.positionType,area.left,area.top="display","absolute",px(24),px(16)

local stack=ui.node(root,{
    positionType="absolute",bottom=px(20),left=pct(50),translateX=pct(-50),
    width=px(410),maxWidth=pct(92),gap=px(14),alignItems="center",flexDirection="column",
})
local notice=ui.node(stack,{maxWidth=pct(100)})
local message=label(notice,18,c.title)
message.textAlign="center"
local hint=ui.node(stack,{maxWidth=pct(100),alignItems="center",gap=px(9)})
local cap,use=keycap(hint,"F")
cap.flexShrink=0
local prompt=label(hint,20)

local vitals=ui.node(stack,{width=pct(100),height=px(46),alignItems="center"})
local bars=ui.node(vitals,{flexGrow=1,flexShrink=1,marginLeft=px(22),gap=px(4),flexDirection="column"})
local normal=design.linear("#c04a38","#7a1a13",math.pi)
local critical=design.linear("#f0563f","#b01c14",math.pi)
local health=ui.node(bars,{width=pct(100),height=px(24),borderWidth=px(1),borderColor=c.bronze,alignItems="center"})
local hp=kit.meter(health,{label="Health",positionType="absolute",width=pct(100),height=pct(100),
    fillGradient=normal,trackColor="#0f1214d8",transition=0.16})
local life=ui.node(health,{positionType="absolute",left=px(30),height=pct(100),alignItems="center",gap=px(7)})
ui.image(life,{image="heart",width=px(14),height=px(14),color=c.title})
local points=label(life,17)
local xp=kit.meter(bars,{label="Experience",width=pct(100),height=px(4)})
local badge=ui.node(vitals,{positionType="absolute",left=px(0),width=px(44),height=px(44),
    alignItems="center",justifyContent="center"})
ui.node(badge,{positionType="absolute",left=px(6),top=px(6),width=px(32),height=px(32),rotate=math.pi/4,
    backgroundColor=c.ink,borderColor=c.bronze,borderWidth=px(1)})
local level=kit.text(badge,{fontSize=20},"title")

local shortcuts=ui.node(root,{positionType="absolute",right=px(24),gap=px(10)})
local function shortcut(key,image,color)
    local slot=ui.node(shortcuts,{width=px(58),height=px(58),alignItems="center",justifyContent="center",
        backgroundColor="#0f1214b8",borderColor=c.dim,borderWidth=px(1)})
    ui.image(slot,{image=image,width=px(34),height=px(34),color=color})
    local top=ui.node(slot,{positionType="absolute",top=px(-13),width=pct(100),justifyContent="center"})
    keycap(top,key)
    return slot
end
local jerky=shortcut("H","model_jerky","#ffffff")
local portions=label(jerky,16)
portions.positionType,portions.right,portions.bottom="absolute",px(5),px(2)
shortcut("M","map",c.title)
shortcut("Tab","slot_pack",c.title)

local tracked=ui.node(root,{positionType="absolute",right=px(20),gap=px(10),flexDirection="column"})
local trackerLeft,trackerBottom,trackerHeight=0,0,0
tracked.onLayout=function(bounds) trackerHeight=bounds.height end
local function labelPosition(a)
    local left=trackerLeft-math.clamp(#a.text*4,36,110)-6
    local below=trackerBottom+(a.hp>=0 and 34 or 24)
    if a.x<=left or a.y>=below then return a.x,a.y end
    if below-a.y<a.x-left then return a.x,below end
    return left,a.y
end
local jobs={}
for i,q in ipairs(shared.contracts) do
    local row=ui.node(tracked,{alignItems="center",gap=px(9),height=px(26)})
    ui.image(row,{image="quest_"..q.kind,width=px(24),height=px(24),color=c.title,flexShrink=0})
    local meter=design.progress(row,q.goal,5)
    local count=label(row,17)
    count.width,count.textAlign,count.flexShrink=px(40),"right",0
    jobs[i]={row=row,meter=meter,count=count}
end
local aim=ui.node(root,{positionType="absolute",left=pct(50),top=pct(50),translateX=pct(-50),translateY=pct(-50),
    width=px(7),height=px(7),borderRadius=px(4),backgroundColor=c.title,borderColor="#000000aa",borderWidth=px(1)})
local news=""
local supply
local function announce(text,seconds)
    news=text
    ui.animate({target=notice,frames={
        {time=0,props={opacity=0,translateY=px(8)}},
        {time=0.22,props={opacity=1,translateY=px(0)}},
    }})
    world.after("Town.news",seconds,function() news="" end)
end
net.receive("questPaid",function()
    local key=net.readString()
    for _,q in ipairs(shared.contracts) do
        if q.key==key then
            announce(q.title.." complete   +"..q.reward.." copper",4)
            audio.play("quest_done")
        end
    end
end)
net.receive("tutorialDone",function()
    announce("You are ready for the road   +"..shared.lessonReward.." copper",5)
    audio.play("quest_done")
end)
hook.Add("Present","Town.hud",function()
    local playing=not view.menu
    input.touch("Mouse2",playing and "Thrust" or nil)
    input.touch("M",playing and "Map" or nil)
    root.visible=playing and not view.hudHidden
    if not root.visible then return end
    local h,s,d=view.hud,view.saved,view.data
    local narrow=view.width<760
    level.text=tostring(h.level)
    points.text=tostring(h.hp)
    hp.value,hp.maximum=h.hp,math.max(1,h.maxHp)
    hp.fillGradient=h.hp<=h.maxHp*0.3 and critical or normal
    xp.value,xp.maximum=h.xp or 0,math.max(1,h.goal or 1)
    local count=(view.profile.counts or {}).jerky or 0
    if supply and count<supply and not view.menu then audio.play("eat") end
    supply=count
    jerky.visible=count>0
    input.touch("H",count>0 and "Eat" or nil)
    portions.text=tostring(count)

    local size=design.mapSize()
    area.text,area.fontSize=d.area or "Wilderness",narrow and 20 or 30
    local touch=view.touch
    local left=touch and touch.topLeft.width+12 or 24
    area.left,area.maxWidth=px(left),px(view.width-size-40-left)
    local active=false
    local top=(touch and 28 or 38)+size
    local floor=touch and view.height-touch.bottomRight.height or view.height
    tracked.top,tracked.width=px(top),px(size)
    local space=view.height<570 and 1 or 10
    tracked.gap=px(space)
    local rows=0
    for i,q in ipairs(shared.contracts) do
        local job,n=jobs[i],s[q.key] or 0
        local open=s["track_"..q.key]~=false and n<q.goal
        -- Drop the rows that would sit under the touch buttons.
        job.row.visible=open and top+rows*(26+space)+26<=floor
        job.count.text=n.."/"..q.goal
        job.meter.value=n
        if job.row.visible then active,rows=true,rows+1 end
        -- The tracker shows icons, so name a quest when it moves forward.
        if job.seen and n>job.seen and n<q.goal then
            announce(q.title.."   "..n.."/"..q.goal,3)
            audio.play("quest_step")
        end
        job.seen=n
    end
    tracked.visible=active
    trackerLeft=view.width-24-size
    trackerBottom=active and top+trackerHeight or 24+size

    -- Leave the centre clear for aiming when prompts reach halfway up the screen.
    local short=view.height<460 and view.width<920
    stack.alignItems=short and "start" or "center"
    stack.left,stack.translateX=short and px(16) or pct(50),short and px(0) or pct(-50)
    stack.width=px(short and math.clamp(view.width-192,240,410) or 410)
    local limit=short and px(math.max(210,view.width/2-28)) or pct(100)
    notice.maxWidth,hint.maxWidth=limit,limit
    shortcuts.bottom=px(narrow and not short and 124 or 24)
    shortcuts.visible=not touch
    stack.bottom=px(20)
    if touch then
        -- Sit between the thumb controls, or on top of them when the screen is too narrow.
        local gap=view.width-touch.bottomLeft.width-touch.bottomRight.width
        local between=gap>=150
        local room=math.min(410,between and gap-16 or view.width-24)
        stack.alignItems,stack.translateX="center",pct(-50)
        stack.left=between and px(touch.bottomLeft.width+gap/2) or pct(50)
        stack.width,stack.bottom=px(room),px(between and 12 or touch.bottomRight.height+12)
        notice.maxWidth,hint.maxWidth=pct(100),pct(100)
    end
    use.text=touch and "Use" or "F"

    aim.visible=h.aiming==true
    hint.visible=h.interaction~=nil and h.interaction~=""
    if hint.visible then prompt.text=h.interaction end
    message.text=news~="" and news or d.incoming and not d.active and "Trade invitation from "..d.partner..(view.touch and "   [Bag]" or "   [Tab]")
        or h.notice or h.reward or h.updated or ""
    notice.visible=message.text~=""
end)

local conversation=kit.menu("conversation",{
    positionType="absolute",bottom=px(24),width=px(540),maxWidth=pct(94),maxHeight=pct(88),
    padding=px(24),gap=px(16),flexDirection="column",backdropColor="#06080a55",
})
design.slab(conversation)
local header=ui.node(conversation,{gap=px(12),alignItems="center"})
ui.image(header,{image="npc",width=px(24),height=px(24),color=c.bronze})
local title=kit.text(header,{flexGrow=1},"title")
conversation.onBack=function() ui.closeMenu(conversation) end
design.iconButton(header,"close","Leave",conversation.onBack,16)
ui.node(conversation,{height=px(1),flexShrink=0,backgroundColor=c.line})
local answer=kit.text(conversation,{fontSize=18,lineHeight=1.5})
local choices
hook.Add("Dialogue","Town.talk",function(npc)
    ui.openMenu(conversation)
    if view.menu~="conversation" then return end
    title.text,answer.text=npc.title,npc.greeting or ""
    if choices then ui.destroy(choices) end
    choices=ui.node(conversation,{gap=px(8),flexDirection="column"})
    local selected
    for i,choice in ipairs(npc.choices) do
        local b=kit.button(choices,{label=choice.title,justifyContent="start",autofocus=i==1},"action")
        kit.text(b,{text=choice.title,fontSize=17})
        b.onPress=function()
            if selected then selected.selected=false end
            selected,b.selected,answer.text=b,true,choice.reply
        end
    end
end)
ui.overlay({ink=c.ink,accent=c.bronze,paper=c.paper,emblem="oath",font="body",labelPosition=labelPosition})
