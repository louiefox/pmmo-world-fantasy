local px, pct = ui.px, ui.percent
local c = {
    ink="#0e1721", tile="#1b2b39", edge="#374958", paper="#f6f2e8", muted="#a9bec8",
    gold="#f3d28f", mint="#84e0cb", track="#344552", dim="#8397a4",
}
local function linear(a, b, angle)
    return {kind="linear", angle=angle or math.pi/2, stops={{color=a},{color=b}}}
end

local kit = ui.theme({
    menu={
        backgroundGradient=linear("#192b38","#0d1621",2.65), backdropColor="#03091199",
        borderWidth=px(1), borderGradient=linear("#b8a379","#405666",2.4), borderRadius=px(14),
        boxShadow=true, boxShadowY=px(10), boxShadowBlur=px(28), boxShadowColor="#020713aa",
    },
    scroll={
        smoothScroll=true, scrollbarWidth=px(4), scrollbarColor="#75989e", scrollbarTrackColor=c.ink,
        marginRight=px(-10), paddingRight=px(10),
    },
    text={fontSize=14, color=c.paper, flexShrink=1},
    button={
        backgroundColor=c.tile, hoverColor="#2a4150", pressedColor="#12212c", focusColor=c.gold,
        selectedColor="#204442", selectedTextColor=c.mint, selectedBorderColor="#5daf9f",
        disabledColor="#15222e", disabledTextColor=c.dim, disabledBorderColor="#293945",
        borderWidth=px(1), borderColor=c.edge, hoverBorderColor="#7496a1", borderRadius=px(7),
        cursor="pointer", alignItems="center",
    },
    field={
        backgroundColor=c.ink, color=c.paper, borderColor=c.edge, borderWidth=px(1),
        borderRadius=px(6), focusColor=c.mint, padding=px(8), height=px(36), fontSize=15,
    },
    portrait={
        borderWidth=px(1), borderColor=c.edge, borderRadius=px(10),
        backgroundGradient={kind="radial",stops={{color="#355259"},{color=c.ink}}},
    },
    meter={transition=0.24, color=c.gold, trackColor=c.track},
},{
    action={paddingX=px(10), paddingY=px(8), transition=0.12},
    slot={borderRadius=px(5), dropColor="#286553", dragCursor="grabbing", tooltipSide="right"},
    loot={transition=0.12},
    title={font="display", fontSize=24, color=c.gold},
    caption={fontSize=11, fontWeight=700, letterSpacing=px(1.5), color=c.muted},
    panel={
        backgroundGradient=linear("#192c39f7","#0b141fed",2.2),
        borderWidth=px(1), borderGradient=linear("#9a896a","#354a57",2.3), borderRadius=px(12),
        boxShadow=true, boxShadowBlur=px(14), boxShadowY=px(4), boxShadowColor="#030a1266",
    },
    card={flexDirection="column", padding=px(14), gap=px(10), backgroundColor=c.tile, borderRadius=px(9)},
})
local function divider(line)
    line.backgroundColor="#00000000"
    line.alignItems,line.gap="center",px(5)
    local function wing(a,b)
        ui.node(line,{flexGrow=1,height=px(1),backgroundGradient=linear(a,b)})
    end
    wing(c.edge,"#bd9e69")
    ui.shape(line,{shape="path",width=px(30),height=px(12),color=c.gold,
        path={{0,0.5},{0.35,0.39},{0.5,0},{0.65,0.39},{1,0.5},{0.65,0.61},{0.5,1},{0.35,0.61},{}}})
    wing("#bd9e69",c.edge)
end

local function progress(parent, goal, height)
    return kit.meter(parent,{
        width=pct(100), height=px(height), maximum=goal, segments=goal, segmentGap=px(3),
        fillGradient=linear("#4da899",c.mint),
    })
end

local function wallet(parent)
    local box=ui.node(parent,{alignItems="center",gap=px(8),maxWidth=pct(100),flexWrap="wrap"})
    local coins={}
    for i,color in ipairs({c.gold,"#d4e1f0","#f2a678"}) do
        local coin=ui.node(box,{alignItems="center",gap=px(3)})
        coins[i]={box=coin,count=kit.text(coin,{color=color})}
        ui.image(coin,{image="crown_coin",width=px(16),height=px(16),color=color})
    end
    return function(total)
        box.visible=total~=nil
        if not total then return end
        for i,n in ipairs({math.floor(total/10000),math.floor(total/100)%100,total%100}) do
            coins[i].box.visible=n>0 or (total==0 and i==3)
            coins[i].count.text=tostring(n)
        end
    end
end
local function balance(saved)
    return (saved.gold or 0)*10000+(saved.silver or 0)*100+(saved.copper or 0)
end
local function mapSize()
    return math.clamp(math.min(view.width*0.23,view.height*0.29),100,194)
end
shared.design={kit=kit,colors=c,linear=linear,divider=divider,progress=progress,wallet=wallet,balance=balance,mapSize=mapSize}
