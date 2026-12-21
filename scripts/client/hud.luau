local px,pct=ui.px,ui.percent
local root=ui.node(ui.hud(),{width=pct(100),height=pct(100)})
local function label(parent,size,color)
    return ui.text(parent,{fontSize=size,color=color or "#f9ebce",font="display"})
end
local function panel(width)
    return ui.node(root,{positionType="absolute",width=px(width),padding=px(12),gap=px(5),
        backgroundColor="#1d1814ed",borderRadius=px(8),flexDirection="column"})
end
local vitals=panel(248)
vitals.left,vitals.bottom=px(18),px(20)
local line=ui.node(vitals,{gap=px(8)})
ui.image(line,{image="heart",width=px(21),height=px(21)})
local life=label(line,16)
local hp=ui.meter(vitals,{width=pct(100),height=px(7),color="#d55653",backgroundColor="#572c26"})
local xp=ui.meter(vitals,{width=pct(100),height=px(4),color="#e8b35d",backgroundColor="#604c2e"})
local coins=label(vitals,14,"#f3cf85")
local tracked=panel(252)
tracked.right,tracked.top=px(18),px(24)
local area=label(tracked,18,"#f3cf85")
local quests=label(tracked,14)
local hint=panel(340)
hint.bottom=px(22)
local prompt=label(hint,15)
local notice=label(hint,14,"#ffcd79")
local aim=ui.text(root,{positionType="absolute",left=pct(50),top=pct(50),text="+",fontSize=22})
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
    life.text="Lv "..h.level.."    "..h.hp.." / "..h.maxHp.." HP"
    hp.value,hp.maximum=h.hp,math.max(1,h.maxHp)
    xp.value,xp.maximum=h.xp or 0,math.max(1,h.goal or 1)
    coins.text=(s.gold or 0).."g   "..(s.silver or 0).."s   "..(s.copper or 0).."c      Jerky  "..((view.profile.counts or {}).jerky or 0)
    area.text=d.area or "Quests"
    local lines={}
    for _,q in ipairs(shared.contracts) do
        if s["track_"..q.key]~=false then table.insert(lines,q.title.."    "..(s[q.key] or 0).." / "..q.goal) end
    end
    quests.text=table.concat(lines,"\n")
    hint.left=px(view.width/2-170)
    aim.visible=h.aiming==true
    prompt.text=d.incoming and not d.active and "Trade invitation from "..d.partner
        or h.interaction~="" and "[F]   "..h.interaction or "[Tab]    Satchel and quests"
    notice.text=h.notice or h.reward or h.updated or reward
end)

local conversation=ui.menu("conversation",{width=px(460),padding=px(22),gap=px(12),backgroundColor="#211a13",flexDirection="column"})
local title=label(conversation,22,"#f3cf85")
local answer=label(conversation,16)
local choices=ui.node(conversation,{gap=px(5),flexDirection="column"})
local close=ui.button(conversation,{padding=px(8),label="Leave",backgroundColor="#513c27"})
label(close,15).text="Leave"
close.onPress=function() ui.closeMenu(conversation) end
hook.Add("Dialogue","Town.talk",function(npc)
    ui.openMenu(conversation)
    if view.menu~="conversation" then return end
    title.text,answer.text=npc.title,npc.greeting or ""
    ui.destroy(choices)
    choices=ui.node(conversation,{gap=px(5),flexDirection="column"})
    for _,choice in ipairs(npc.choices) do
        local b=ui.button(choices,{padding=px(8),label=choice.title,backgroundColor="#392c20",hoverColor="#674b31"})
        label(b,15).text=choice.title
        b.onPress=function() answer.text=choice.reply end
    end
end)
ui.overlay()
