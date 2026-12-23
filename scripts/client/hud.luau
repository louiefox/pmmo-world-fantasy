local px,pct=ui.px,ui.percent
local design=shared.design
local kit,c=design.kit,design.colors
local root=ui.node(ui.hud(),{width=pct(100),height=pct(100)})
local function keycap(parent,key)
    local frame=ui.node(parent,{backgroundColor="#314653",borderRadius=px(5),paddingX=px(7),paddingY=px(3)})
    kit.text(frame,{text=key,fontSize=12,color=c.paper})
end

local location=kit.node(root,{
    positionType="absolute",left=px(16),top=px(16),maxWidth=pct(54),
    alignItems="center",gap=px(12),paddingX=px(15),paddingY=px(10),
},"panel")
local emblem=ui.image(location,{image="oath",width=px(40),height=px(40),color=c.gold})
local place=ui.node(location,{flexDirection="column",gap=px(4),flexShrink=1})
local area=kit.text(place,{color=c.paper},"title")
local camp=kit.text(place,{fontSize=13,color=c.muted})
local heal=ui.node(place,{gap=px(6),alignItems="center"})
keycap(heal,"H")
local jerky=kit.text(heal,{color=c.mint,fontSize=13})

local stack=ui.node(root,{
    positionType="absolute",bottom=px(16),left=pct(50),translateX=pct(-50),
    width=px(452),maxWidth=pct(94),gap=px(9),alignItems="center",flexDirection="column",
})
local function callout()
    return kit.node(stack,{maxWidth=pct(100),alignItems="center",gap=px(10),paddingX=px(15),paddingY=px(9)},"panel")
end
local notice=callout()
local message=kit.text(notice,{color=c.gold,textAlign="center"})
local hint=callout()
keycap(hint,"F")
local prompt=kit.text(hint,{})

local vitals=kit.node(stack,{
    width=pct(100),paddingX=px(14),paddingY=px(10),gap=px(14),alignItems="center",
},"panel")
local badge=ui.node(vitals,{
    width=px(62),height=px(62),alignItems="center",justifyContent="center",flexDirection="column",
    backgroundColor=c.ink,borderRadius=pct(50),
})
local xp=kit.meter(badge,{
    positionType="absolute",width=pct(100),height=pct(100),direction="clockwise",label="Experience",
    strokeWidth=px(4),fillGradient=design.linear("#d19653","#ffe2a0"),
})
local level=kit.text(badge,{fontSize=24,lineHeight=px(25)},"title")
kit.text(badge,{text="LEVEL",fontSize=9,letterSpacing=px(1)},"caption")
local bars=ui.node(vitals,{flexGrow=1,flexShrink=1,gap=px(6),flexDirection="column"})
local line=ui.node(bars,{gap=px(7),alignItems="center",flexWrap="wrap"})
ui.image(line,{image="heart",width=px(16),height=px(16),color="#ff9489"})
local life=kit.text(line,{flexGrow=1,fontSize=15})
local purse=design.wallet(line)
local normal=design.linear("#bc495a","#ff9480")
local critical=design.linear("#df2439","#ff6045")
local hp=kit.meter(bars,{label="Health",width=pct(100),height=px(8),borderRadius=px(4),overflow="hidden",
    fillGradient=normal,trackColor="#483440",transition=0.16})
local footer=ui.node(bars,{alignItems="center",justifyContent="spaceBetween",gap=px(6)})
local experience=kit.text(footer,{color=c.gold,fontSize=12})
local shortcut=kit.text(footer,{text="Tab   Satchel",color=c.muted,fontSize=12})

local tracked=kit.node(root,{
    positionType="absolute",right=px(16),padding=px(12),gap=px(10),flexDirection="column",
},"panel")
local heading=ui.node(tracked,{alignItems="center",gap=px(10)})
kit.text(heading,{text="QUESTS",color=c.gold},"caption")
ui.node(heading,{flexGrow=1,height=px(1),backgroundGradient=design.linear("#d6b779","#d6b77900")})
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
    local box=ui.node(tracked,{flexDirection="column",gap=px(5)})
    local row=ui.node(box,{alignItems="center",gap=px(4),justifyContent="spaceBetween"})
    local title=kit.text(row,{text=q.title})
    local count=kit.text(row,{color=c.mint,flexShrink=0})
    jobs[i]={box=box,title=title,count=count,progress=design.progress(box,q.goal,4)}
end
local aim=ui.node(root,{positionType="absolute",left=pct(50),top=pct(50),translateX=pct(-50),translateY=pct(-50),
    width=px(7),height=px(7),borderRadius=px(4),backgroundColor=c.gold,borderColor="#000000aa",borderWidth=px(1)})
local reward=""
net.receive("questPaid",function()
    local key=net.readString()
    for _,q in ipairs(shared.contracts) do
        if q.key==key then
            reward=q.title.." complete   +"..q.reward.." copper"
            ui.animate({target=notice,frames={
                {time=0,props={opacity=0,translateY=px(8)}},
                {time=0.22,props={opacity=1,translateY=px(0)}},
            }})
        end
    end
    world.after("Town.paid",4,function() reward="" end)
end)
hook.Add("Present","Town.hud",function()
    root.visible=not view.menu and not view.hudHidden
    if not root.visible then return end
    local h,s,d=view.hud,view.saved,view.data
    local narrow=view.width<750
    level.text=tostring(h.level)
    life.text=h.hp.." / "..h.maxHp
    hp.value,hp.maximum=h.hp,math.max(1,h.maxHp)
    local low=h.hp<=h.maxHp*0.3
    hp.fillGradient=low and critical or normal
    life.color=low and "#ff9387" or c.paper
    xp.value,xp.maximum=h.xp or 0,math.max(1,h.goal or 1)
    experience.text=(h.xp or 0).." / "..(h.goal or 1).." XP"
    purse(design.balance(s))
    area.text,area.fontSize=d.area or "Wilderness",narrow and 18 or 24
    emblem.visible=view.width>480
    camp.visible=d.hunts~=nil
    if camp.visible then camp.text="Boars hunted   "..d.hunts end
    local count=(view.profile.counts or {}).jerky or 0
    heal.visible=count>0
    if heal.visible then jerky.text="Jerky  ×"..count end

    local size=design.mapSize()
    local short=view.height<460 and view.width<920
    local width=short and 174 or math.clamp(view.width*0.45,174,224)
    local compact=view.height<570 or width<190
    local font=(narrow or short) and 12 or 14
    local top=view.width<380 and 138 or 26+size
    tracked.top,tracked.width=px(top),px(width)
    tracked.gap,tracked.padding=px(compact and 5 or 10),px(compact and 8 or 12)
    heading.visible=not compact
    local active=false
    for i,q in ipairs(shared.contracts) do
        local job,n=jobs[i],s[q.key] or 0
        job.box.visible=s["track_"..q.key]~=false and n<q.goal
        job.title.fontSize,job.count.fontSize=font,font
        job.count.text=n.."/"..q.goal
        job.progress.value,job.progress.visible=n,not compact
        if job.box.visible then active=true end
    end
    tracked.visible=active
    trackerLeft=view.width-16-(active and math.max(width,size) or size)
    trackerBottom=active and top+trackerHeight or 16+size

    -- Leave the centre clear for aiming when prompts reach halfway up the screen.
    stack.alignItems=short and "start" or "center"
    stack.left,stack.translateX=short and px(16) or pct(50),short and px(0) or pct(-50)
    stack.width=px(short and math.clamp(trackerLeft-28,270,452) or 452)
    local limit=short and px(math.max(210,view.width/2-28)) or pct(100)
    notice.maxWidth,hint.maxWidth=limit,limit
    shortcut.visible=not short and view.width>=390

    aim.visible=h.aiming==true
    hint.visible=h.interaction~=nil and h.interaction~=""
    if hint.visible then prompt.text=h.interaction end
    message.text=reward~="" and reward or d.incoming and not d.active and "Trade invitation from "..d.partner.."   [Tab]"
        or h.notice or h.reward or h.updated or ""
    notice.visible=message.text~=""
end)

local conversation=kit.menu("conversation",{
    positionType="absolute",bottom=px(24),width=px(540),maxWidth=pct(94),maxHeight=pct(88),
    padding=px(22),gap=px(14),flexDirection="column",backdropColor="#03091155",
})
local header=ui.node(conversation,{gap=px(12),alignItems="center"})
ui.image(header,{image="npc",width=px(24),height=px(24),color=c.gold})
local title=kit.text(header,{flexGrow=1},"title")
local close=kit.button(header,{label="Leave"},"action")
kit.text(close,{text="Leave"})
close.onPress=function() ui.closeMenu(conversation) end
conversation.onBack=close.onPress
design.divider(ui.node(conversation,{height=px(1)}))
local answer=kit.text(conversation,{fontSize=16,lineHeight=1.5})
local choices
hook.Add("Dialogue","Town.talk",function(npc)
    ui.openMenu(conversation)
    if view.menu~="conversation" then return end
    title.text,answer.text=npc.title,npc.greeting or ""
    if choices then ui.destroy(choices) end
    choices=ui.node(conversation,{gap=px(6),flexDirection="column"})
    local selected
    for _,choice in ipairs(npc.choices) do
        local b=kit.button(choices,{label=choice.title,gap=px(10)},"action")
        kit.text(b,{text="›",fontSize=18,color=c.mint})
        kit.text(b,{text=choice.title,fontSize=15})
        b.onPress=function()
            if selected then selected.selected=false end
            selected,b.selected,answer.text=b,true,choice.reply
        end
    end
end)
ui.overlay({ink=c.ink,accent=c.gold,paper=c.paper,emblem="oath",font="display",labelPosition=labelPosition})
