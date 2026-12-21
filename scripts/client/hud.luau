local px,pct=ui.px,ui.percent
local ink,edge,paper,accent="#111511f5","#82745a","#fff5dd","#e7c38a"
local root=ui.node(ui.hud(),{width=pct(100),height=pct(100)})
local function label(parent,size,color,font)
    return ui.text(parent,{fontSize=size,color=color or paper,font=font})
end
local function panel(padding)
    return ui.node(root,{positionType="absolute",padding=px(padding),gap=px(14),alignItems="center",
        backgroundColor=ink,borderWidth=px(1),borderColor=edge,borderRadius=px(7)})
end
local location=panel(12)
location.left,location.top,location.maxWidth=px(16),px(16),pct(54)
local emblem=ui.image(location,{image="oath",width=px(40),height=px(40)})
local place=ui.node(location,{flexDirection="column",gap=px(3),flexShrink=1})
local area=label(place,22,paper,"display")
local camp=label(place,14,"#b9cfbf")

local vitals=panel(12)
vitals.left,vitals.bottom,vitals.translateX=pct(50),px(16),pct(-50)
vitals.width,vitals.maxWidth=px(430),pct(94)
local rim=ui.node(vitals,{width=px(62),height=px(62),borderColor=accent,borderRadius=px(31),borderWidth=px(1),padding=px(3)})
local badge=ui.node(rim,{width=pct(100),height=pct(100),borderColor=edge,borderWidth=px(1),borderRadius=px(28),
    flexDirection="column",alignItems="center",justifyContent="center"})
local level=label(badge,24,paper,"display")
label(badge,10,"#92c5b7").text="LEVEL"
local bars=ui.node(vitals,{flexGrow=1,flexShrink=1,gap=px(4),flexDirection="column"})
local line=ui.node(bars,{gap=px(8),alignItems="center",flexWrap="wrap"})
ui.image(line,{image="heart",width=px(19),height=px(19)})
local life=label(line,14)
life.flexGrow=1
local purse=ui.node(line,{gap=px(5),alignItems="center"})
local coins={}
for _,coin in ipairs({{"gold","#ffda67"},{"silver","#d4e1f0"},{"copper","#e38a57"}}) do
    local amount=ui.node(purse,{gap=px(5),alignItems="center"})
    coins[coin[1]]={box=amount,count=label(amount,14,coin[2])}
    ui.image(amount,{image="crown_coin",width=px(17),height=px(17),color=coin[2]})
end
local function meter(parent,height)
    return ui.meter(parent,{height=px(height),width=pct(100),borderRadius=px(4),overflow="hidden",color=accent,backgroundColor="#39423c"})
end
local hp,xp=meter(bars,9),meter(bars,5)
local tracked=ui.node(root,{positionType="absolute",right=px(16),gap=px(7),flexDirection="column"})
local trackerLeft,trackerBottom=0,0
local function labelPosition(a)
    -- Keep nameplates on the nearest free side of the compass and tracked quests.
    local halfWidth=math.clamp(#a.text*4,36,110)
    local left=trackerLeft-halfWidth-6
    local below=trackerBottom+(a.hp>=0 and 34 or 24)
    if a.x<=left or a.y>=below then return a.x,a.y end
    if below-a.y<a.x-left then return a.x,below end
    return left,a.y
end
local jobs={}
for i,q in ipairs(shared.contracts) do
    local box=ui.node(tracked,{flexDirection="column",gap=px(2)})
    local row=ui.node(box,{alignItems="center",gap=px(2),justifyContent="spaceBetween"})
    local title,count=label(row,13),label(row,13,accent)
    title.text,title.textShadow,title.flexShrink=q.title,true,1
    count.textShadow=true
    local progress=meter(box,5)
    progress.maximum=q.goal
    jobs[i]={box=box,title=title,count=count,progress=progress}
end
local function callout(bottom)
    local box=panel(9)
    box.left,box.bottom,box.translateX,box.maxWidth=pct(50),px(bottom),pct(-50),pct(90)
    return box,label(box,14,accent)
end
local hint,prompt=callout(112)
local notice,message=callout(160)
local aim=ui.node(root,{positionType="absolute",left=pct(50),top=pct(50),translateX=pct(-50),translateY=pct(-50),
    width=px(7),height=px(7),borderRadius=px(4),backgroundColor=accent,borderColor="#000000aa",borderWidth=px(1)})
local reward=""
net.receive("questPaid",function()
    local key=net.readString()
    for _,q in ipairs(shared.contracts) do
        if q.key==key then reward=q.title.." complete   +"..q.reward.." copper" end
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
    hp.color=h.hp<=h.maxHp*0.3 and "#f47663" or "#92c5b7"
    xp.value,xp.maximum=h.xp or 0,math.max(1,h.goal or 1)
    for key,coin in pairs(coins) do
        coin.box.visible=(s[key] or 0)>0 or key=="copper" and (s.gold or 0)+(s.silver or 0)==0
        coin.count.text=tostring(s[key] or 0)
    end
    area.text,area.fontSize=d.area or "Wilderness",narrow and 16 or 22
    emblem.visible=view.width>480
    local jerky=(view.profile.counts or {}).jerky or 0
    local lines={}
    if d.hunts~=nil then table.insert(lines,"Boars hunted   "..d.hunts) end
    if jerky>0 then table.insert(lines,"[H] Jerky   ×"..jerky) end
    camp.text,camp.visible=table.concat(lines,"\n"),#lines>0
    local size=math.clamp(math.min(view.width*0.24,view.height*0.32),104,210)
    local width=math.max(size,math.min(174,view.width*0.4))
    trackerLeft,trackerBottom=view.width-width-16,23+size
    tracked.top,tracked.width=px(trackerBottom),px(width)
    for i,q in ipairs(shared.contracts) do
        local job,count=jobs[i],s[q.key] or 0
        job.box.visible=s["track_"..q.key]~=false and count<q.goal
        if job.box.visible then trackerBottom+=narrow and 28 or 31 end
        job.title.fontSize,job.count.fontSize=narrow and 11 or 13,narrow and 11 or 13
        job.count.text=count.." / "..q.goal
        job.progress.value=count
    end
    aim.visible=h.aiming==true
    hint.visible=h.interaction~=nil and h.interaction~=""
    if hint.visible then prompt.text="[F]   "..h.interaction end
    message.text=reward~="" and reward or d.incoming and not d.active and "Trade invitation from "..d.partner.."   [Tab]"
        or h.notice or h.reward or h.updated or ""
    notice.visible=message.text~=""
end)

local conversation=ui.menu("conversation",{positionType="absolute",bottom=px(24),width=px(510),maxWidth=pct(95),borderWidth=px(1),borderColor=edge,padding=px(22),gap=px(12),backgroundColor=ink,flexDirection="column"})
local title=label(conversation,22,accent,"display")
local answer=label(conversation,16)
local choices=ui.node(conversation,{gap=px(5),flexDirection="column"})
local close=ui.button(conversation,{padding=px(8),label="Leave",backgroundColor="#2c3530"})
label(close,15).text="Leave"
close.onPress=function() ui.closeMenu(conversation) end
hook.Add("Dialogue","Town.talk",function(npc)
    ui.openMenu(conversation)
    if view.menu~="conversation" then return end
    title.text,answer.text=npc.title,npc.greeting or ""
    ui.destroy(choices)
    choices=ui.node(conversation,{gap=px(5),flexDirection="column"})
    for _,choice in ipairs(npc.choices) do
        local b=ui.button(choices,{padding=px(8),label=choice.title,backgroundColor="#2c3530",hoverColor="#43584b"})
        label(b,15).text=choice.title
        b.onPress=function() answer.text=choice.reply end
    end
end)
ui.overlay({ink=ink,accent=accent,paper=paper,emblem="oath",font="display",labelPosition=labelPosition})
