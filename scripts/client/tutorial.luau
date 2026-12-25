local px,pct=ui.px,ui.percent
local design=shared.design
local kit,c=design.kit,design.colors
local panel=ui.node(ui.hud(),{positionType="absolute",left=px(24),top=px(64),width=px(310),gap=px(8),
    padding=px(16),flexDirection="column",backgroundColor="#0f1214d0",borderColor=c.edge,borderWidth=px(1),
    borderLeftWidth=px(3),borderLeftColor=c.bronze})
local header=ui.node(panel,{alignItems="center",gap=px(9)})
ui.image(header,{image="lesson",width=px(18),height=px(18),color=c.bronze,flexShrink=0})
local title=kit.text(header,{flexGrow=1,fontSize=21},"title")
local count=kit.text(header,{fontSize=14,color=c.muted,flexShrink=0})
local text=kit.text(panel,{fontSize=16,lineHeight=1.4})
local skip=kit.text(panel,{text="Press K to skip",fontSize=13,color=c.muted})
local shown
hook.Add("Input","Tutorial.skip",function(key,down)
    if key~="K" or not down or view.menu or not shared.lesson() then return end
    net.start("skipTutorial")
    net.send()
end)
hook.Add("Present","Tutorial.panel",function()
    local lesson=shared.lesson()
    input.touch("K",lesson and not view.menu and "Skip" or nil)
    panel.visible=lesson~=nil and not view.menu and not view.hudHidden
    if not lesson then
        shown=nil
        return
    end
    if shown~=lesson.key then
        if shown then audio.play("quest_step") end
        shown=lesson.key
        title.text=lesson.title
        count.text=view.saved.tutorial.."/"..#shared.lessons
        ui.animate({target=panel,frames={
            {time=0,props={opacity=0,translateX=px(-14)}},
            {time=0.3,props={opacity=1,translateX=px(0)}},
        }})
    end
    -- Leave room for the minimap, which takes the right side of narrow screens.
    skip.visible=not view.touch
    text.text=view.touch and lesson.touch or lesson.text
    -- Stay above the thumb stick on a short screen.
    local small=view.touch and view.height<360
    panel.top,panel.padding,text.fontSize=px(small and 58 or 64),px(small and 9 or 16),small and 14 or 16
    panel.width=px(math.clamp(view.width-design.mapSize()-68,150,310))
end)
