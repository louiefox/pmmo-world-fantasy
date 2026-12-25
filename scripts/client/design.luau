local px, pct = ui.px, ui.percent
local c = {
    ink="#0f1214", tile="#14181b", edge="#3a4145", line="#565d61", paper="#f1ece4", muted="#b0b8b8",
    dim="#6e7477", bronze="#c9935a", title="#f3dcbd", track="#0a0c0dd0", clear="#00000000",
}
local coinColors = {"#e8c27a","#cfd4dc","#dd9a6c"}
-- Border, text and background for each item tier.
local rarity = {
    common={edge=c.line, text=c.paper, inner="#394146", outer="#1c2124"},
    uncommon={edge="#7dbb8c", text="#9bd6aa", inner="#34553f", outer="#15241a"},
    rare={edge="#6fa8dc", text="#9cc9f2", inner="#2b4a6b", outer="#111a22"},
    epic={edge="#ab82e6", text="#cdb0f7", inner="#4a3a68", outer="#17131f"},
}
for tier,colors in pairs(rarity) do
    colors.name=tier:gsub("^%l",string.upper)
    colors.glow={kind="radial",stops={{color=colors.inner},{color=colors.outer}}}
end
local function linear(a, b, angle)
    return {kind="linear", angle=angle or math.pi/2, stops={{color=a},{color=b}}}
end

local kit = ui.theme({
    menu={
        backgroundColor="#23282b", backdropColor="#06080a99", borderWidth=px(1), borderColor=c.bronze,
        boxShadow=true, boxShadowY=px(12), boxShadowBlur=px(36), boxShadowColor="#000000b0",
        tooltipFont="body", tooltipColor=c.ink, tooltipBorderColor=c.line, tooltipTextColor=c.paper,
        tooltipDetailColor=c.title, tooltipRadius=px(0),
    },
    scroll={
        smoothScroll=true, scrollbarWidth=px(4), scrollbarColor=c.dim, scrollbarTrackColor=c.ink,
        marginRight=px(-10), paddingRight=px(10),
    },
    text={font="body", fontSize=16, color=c.paper, flexShrink=1},
    button={
        backgroundColor=c.tile, hoverColor="#22282c", pressedColor=c.ink, focusColor=c.bronze,
        selectedColor=c.bronze, selectedTextColor="#15181a", selectedBorderColor=c.bronze,
        disabledColor="#15191bb0", disabledTextColor=c.dim, disabledBorderColor=c.edge,
        borderWidth=px(1), borderColor=c.line, hoverBorderColor=c.bronze,
        cursor="pointer", alignItems="center",
    },
    field={
        color=c.paper, focusColor=c.clear, height=px(24), font="body", fontSize=18, textAlign="center",
    },
    portrait={backdrop=false},
    meter={transition=0.24, color=c.bronze, trackColor=c.track},
},{
    action={paddingX=px(16), paddingY=px(10), justifyContent="center", transition=0.12},
    quiet={backgroundColor=c.clear, borderColor=c.clear, hoverBorderColor=c.clear, disabledColor=c.clear,
        disabledBorderColor=c.clear, selectedColor=c.clear, selectedBorderColor=c.clear,
        selectedTextColor=c.title, hoverColor="#ffffff12", focusColor=c.dim, disabledTextColor=c.title, justifyContent="center", transition=0.12},
    view={backgroundColor=c.clear, borderColor=c.clear, hoverBorderColor=c.edge, selectedColor=c.ink,
        selectedTextColor=c.title, selectedBorderColor=c.dim, paddingX=px(17), height=px(42),
        justifyContent="center", transition=0.12},
    slot={backgroundColor=c.tile, borderColor=c.edge, dropColor="#3c4a3e", dragCursor="grabbing", tooltipSide="right"},
    title={font="display", fontSize=26, color=c.title},
    shadowed={textShadow=true, textShadowX=px(0), textShadowY=px(2), textShadowColor="#000000d0",
        textOutlineWidth=px(1), textOutlineColor="#0a0c0d90"},
    card={backgroundColor="#0f1214a0", borderWidth=px(1), borderColor=c.edge},
})

-- Lay the stone texture behind a menu's contents.
local function slab(menu)
    ui.image(menu,{image="stone",imageFit="tile",positionType="absolute",left=px(0),top=px(0),
        width=pct(100),height=pct(100)})
end
local function iconButton(parent,image,label,press,size)
    local b=kit.button(parent,{label=label,width=px(40),height=px(40),flexShrink=0},"quiet")
    local icon=ui.image(b,{image=image,width=px(size or 20),height=px(size or 20),color=c.title})
    b.onPress=press
    return b,icon
end
local function progress(parent, goal, height)
    return kit.meter(parent,{flexGrow=1, flexShrink=1, minWidth=px(0), height=px(height), maximum=goal})
end

local function wallet(parent)
    local box=ui.node(parent,{alignItems="center",gap=px(12),flexShrink=0})
    local coins={}
    for i,color in ipairs(coinColors) do
        local coin=ui.node(box,{alignItems="center",gap=px(5)})
        coins[i]={box=coin}
        ui.image(coin,{image="crown_coin",width=px(16),height=px(16),color=color})
        coins[i].count=kit.text(coin,{color=color,fontSize=16,flexShrink=0})
    end
    return function(total)
        box.visible=total~=nil
        if not total then return end
        for i,n in ipairs({math.floor(total/10000),math.floor(total/100)%100,total%100}) do
            coins[i].box.visible=n>0 or (total==0 and i==3)
            coins[i].count.text=tostring(n)
        end
    end,box
end
-- Separate gold, silver and copper fields that read as one amount in copper.
local function amount(parent,label,width,changed)
    local box=ui.node(parent,{alignItems="center",justifyContent="center",gap=px(width<60 and 7 or 16)})
    local fields={}
    for i,name in ipairs({"gold","silver","copper"}) do
        local coin=ui.node(box,{alignItems="center",gap=px(width<60 and 3 or 7)})
        local frame=ui.node(coin,{width=px(width),height=px(44),paddingX=px(5),alignItems="center",
            backgroundColor=c.ink,borderColor=c.line,borderWidth=px(1)})
        local field=kit.field(frame,{text="",inputMode="numeric",placeholder="0",maxLength=i==1 and 6 or 2,
            width=pct(100),label=label.." in "..name,overflow="hidden"})
        ui.image(coin,{image="crown_coin",width=px(16),height=px(16),color=coinColors[i]})
        field.onChange=function(value)
            local n=tonumber(value)
            if value~="" and (not n or n<0 or n%1~=0) then field.text="" end
            if changed then changed() end
        end
        fields[i]=field
    end
    return {
        read=function()
            local function n(i) return tonumber(fields[i].text) or 0 end
            return n(1)*10000+n(2)*100+n(3)
        end,
        clear=function() for _,field in ipairs(fields) do field.text="" end end,
    }
end
local function balance(saved)
    return (saved.gold or 0)*10000+(saved.silver or 0)*100+(saved.copper or 0)
end
local function mapSize()
    return math.clamp(math.min(view.width*0.23,view.height*0.25),96,180)
end
shared.design={kit=kit,colors=c,rarity=rarity,linear=linear,slab=slab,iconButton=iconButton,progress=progress,
    wallet=wallet,amount=amount,balance=balance,mapSize=mapSize}
