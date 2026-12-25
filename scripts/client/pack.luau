-- Satchel and loot menus. The satchel script owns requests and their receipts.
local px,pct=ui.px,ui.percent
-- Slot positions as fractions of a gear slot.
local positions={chestplate={0,0},leggings={0,1.33},gloves={3.57,0},boots={3.57,1.33},
    main={0.6,4.29},backpack={1.79,4.29},shield={2.98,4.29}}
local icons={chestplate="slot_jacket",gloves="slot_gloves",leggings="slot_legs",boots="slot_boots",
    main="slot_sword",shield="slot_shield",backpack="slot_pack"}
local packWidth,packHeight=1080,600

function shared.buildPack(request,open)
    local design=shared.design
    local kit,c,rarity=design.kit,design.colors,design.rarity
    local accent,paper=c.bronze,c.paper
    local function row(parent)
        return ui.node(parent,{gap=px(9),alignItems="center",flexWrap="wrap"})
    end
    local function text(parent,caption,color,size)
        return kit.text(parent,{text=caption or "",fontSize=size,color=color})
    end
    local function heading(parent,title,size)
        local t=text(parent,title,c.title,size or 20)
        t.font="display"
        return t
    end
    local function button(parent,title,press)
        local b=kit.button(parent,{label=title},"action")
        local caption=text(b,title)
        b.onPress=press
        return b,caption
    end
    local function section(name,title,width)
        local root=kit.menu(name,{width=px(width or 640),maxWidth=pct(97),maxHeight=pct(96),padding=px(24),
            flexDirection="column"})
        design.slab(root)
        local header=row(root)
        header.flexWrap,header.minHeight,header.flexShrink,header.gap="nowrap",px(48),0,px(18)
        local label=heading(header,title,26)
        local tabs=row(header)
        tabs.flexGrow,tabs.flexShrink,tabs.minWidth=1,1,px(0)
        root.onBack=function() ui.closeMenu(root) end
        design.iconButton(header,"close","Close",root.onBack,17)
        ui.node(root,{height=px(1),flexShrink=0,backgroundColor=c.line})
        local body=kit.scroll(root,{flexShrink=1,minHeight=px(0),marginTop=px(20),flexDirection="column"})
        local content=ui.node(body,{width=pct(100),gap=px(8),flexDirection="column"})
        local feedback=text(root,"",c.title)
        feedback.marginTop,feedback.flexShrink=px(10),0
        return {root=root,header=header,title=label,tabs=tabs,body=body,content=content,feedback=feedback}
    end
    -- An item's picture on its rarity background. Call the result with a kind to change it.
    local function picture(parent,size)
        local box=ui.node(parent,{width=px(size),height=px(size),flexShrink=0,alignItems="center",
            justifyContent="center",borderWidth=px(1)})
        local icon=ui.image(box,{width=pct(86),height=pct(86)})
        return function(kind)
            local data=view.attachments[kind] or {}
            local colors=rarity[data.rarity or "common"]
            box.borderColor,box.backgroundGradient=colors.edge,colors.glow
            icon.visible=data.model~=nil
            icon.image="model_"..(data.model or kind)
            return data.name or kind,colors
        end,box
    end
    local pack=section("inventory","Satchel",packWidth)
    local loot=section("loot","Loot",500)
    local picked,rotated,hover
    local grabX,grabY=0,0
    local function trading() return view.data.peer~=nil end
    local function info(item) return view.attachments[item.kind] or {} end
    local function find(id)
        if not id then return end
        for _,item in ipairs(view.storage and view.storage.entries or {}) do
            if item.id==id then return item end
        end
    end
    local function reset()
        picked,rotated,hover=nil,false,nil
        input.touch("R")
    end
    local function select(item,x,y)
        picked,rotated=item.id,item.rotated==true
        grabX,grabY=x and x-item.x or 0,y and y-item.y or 0
        if not trading() then input.touch("R","Rotate") end
    end
    local function dimensions(item,r)
        local size=info(item).size or {1,1}
        if r then return size[2],size[1] end
        return size[1],size[2]
    end
    local function move(where,x,y)
        local item=find(picked)
        if not item or trading() then return end
        request("move",{itemId=item.id,slot=where,x=x,y=y,rotated=rotated})
    end
    local function rotate()
        if picked and not trading() then rotated=not rotated end
    end
    -- Drag to move. A click only picks an item to offer in a trade.
    local function bindSource(b,pick)
        b.onPress=function() if trading() then pick() end end
        b.onDragStart=function() if not trading() then pick() end end
        b.onCancel=reset
    end
    local waiting=text(pack.content,"Opening pack…")
    local columns=row(pack.content)
    columns.justifyContent,columns.alignItems,columns.gap="center","start",px(48)
    pack.columns=columns
    local equipment=ui.node(columns,{flexShrink=0})
    local portrait=kit.portrait(equipment,{positionType="absolute",label="Drag to rotate character"})
    local protection=ui.node(equipment,{positionType="absolute",alignItems="center",justifyContent="center",gap=px(6)})
    ui.image(protection,{image="slot_shield",width=px(24),height=px(24),color=accent})
    local armour=kit.text(protection,{},"title")
    local bags=ui.node(columns,{flexDirection="column",gap=px(18),flexShrink=0})
    local function storagePanel(slot)
        local box=ui.node(bags,{flexDirection="column"})
        local grid=ui.node(box,{overflow="hidden"})
        local art=ui.node(box,{positionType="absolute",left=px(0),bottom=px(0)})
        local items=ui.node(art,{positionType="absolute",width=pct(100),height=pct(100)})
        local ghost=ui.node(art,{positionType="absolute",borderWidth=px(1),visible=false})
        return {slot=slot,grid=grid,art=art,layer=items,ghost=ghost,tiles={},items={},empty=text(box,"",c.muted)}
    end
    local backpack=storagePanel("pack")
    local pockets=storagePanel("pockets")
    backpack.empty.text="Equip a backpack to add space."

    local function artwork(parent)
        local box=ui.node(parent,{positionType="absolute",alignItems="center",justifyContent="center",overflow="hidden"})
        return {box=box,icon=ui.image(box,{flexShrink=0})}
    end
    local function draw(t,item,x,y,w,h)
        local data=info(item)
        t.box.visible=true
        t.box.left,t.box.top=px(x),px(y)
        t.box.width,t.box.height=px(w),px(h)
        local size=math.min(w,h)
        t.icon.width,t.icon.height=px(size),px(size)
        t.icon.visible=data.model~=nil
        t.icon.opacity=item.id==picked and not trading() and 0.4 or 1
        t.icon.image="model_"..(data.model or item.kind)
        t.icon.rotate=item.rotated and math.pi/2 or 0
    end
    local function offered(item)
        for i=1,6 do if view.data["item"..i]==item.id then return true end end
        return false
    end
    -- Fill a tile with the item's rarity and mark a picked or offered item.
    local function dressTile(node,item)
        local colors=rarity[info(item).rarity or "common"]
        local marked=trading() and (item.id==picked or offered(item))
        node.borderColor=marked and accent or colors.edge
        node.borderWidth=px(marked and 2 or 1)
        return colors
    end
    local function describe(b,item,equipped)
        local data=item and info(item)
        local colors=data and rarity[data.rarity or "common"]
        b.dragId=item and not trading() and not view.storage.locked and tostring(item.id) or ""
        b.retainFocus=not trading()
        b.dragType=data and data.slot or "item"
        b.dragImage=data and data.model and "model_"..data.model or ""
        local armor=data and data.armor or 0
        b.tooltip=data and (data.name or item.kind) or equipped and b.label or ""
        b.tooltipSubtitle=colors and colors~=rarity.common and colors.name or ""
        b.tooltipAccent=colors and colors.text or paper
        b.tooltipDetail=armor>0 and ("+"..armor.." Armor") or ""
        b.cursor=b.dragId~="" and "grab" or "pointer"
    end
    local gears={}
    local function gear(key)
        local box=ui.node(equipment,{positionType="absolute",alignItems="center",flexDirection="column"})
        local b=kit.button(box,{alignItems="center",justifyContent="center",accepts=key},"slot")
        local empty=ui.image(b,{image=icons[key],color=paper,opacity=0.22,width=pct(52),height=pct(52)})
        local art=artwork(b)
        bindSource(b,function()
            for _,it in ipairs(view.storage.entries) do if it.slot==key then select(it) return end end
        end)
        b.onDrop=function(offset)
            if offset.id==tostring(picked) then move(key,0,0) end
            reset()
        end
        return {box=box,b=b,empty=empty,art=art}
    end
    local function dress(layout,bySlot,width)
        local total=0
        equipment.width,equipment.height=px(width*4.57),px(width*5.29)
        portrait.left,portrait.width,portrait.height=px(width+10),px(width*2.57-20),px(width*4.29-14)
        protection.left,protection.top=px(width*3.57),px(width*2.75)
        protection.width,protection.height=px(width),px(width)
        for _,key in ipairs(layout.slots) do
            if not gears[key] then gears[key]=gear(key) end
            local g,worn=gears[key],bySlot[key]
            local label=layout.labels and layout.labels[key] or key
            label=string.upper(string.sub(label,1,1))..string.sub(label,2)
            g.empty.visible,g.art.box.visible=not worn,worn~=nil
            g.b.label=label..(worn and "   "..(info(worn).name or worn.kind) or "")
            describe(g.b,worn,true)
            local colors=worn and dressTile(g.b,worn)
            if not worn then g.b.borderColor,g.b.borderWidth=c.edge,px(1) end
            if g.colors~=colors then
                g.b.backgroundGradient=colors and colors.glow or false
                g.colors=colors
            end
            local pos=positions[key]
            g.box.left,g.box.top=px(math.round(pos[1]*width)),px(math.round(pos[2]*width))
            g.box.width,g.b.width,g.b.height=px(width),px(width),px(width)
            if worn then
                draw(g.art,worn,0,0,width-2,width-2)
                total+=info(worn).armor or 0
            end
        end
        armour.text=tostring(total)
    end
    -- Rotate the grabbed cell with the item so the preview and drop share an origin.
    local function placement(p,item,x,y)
        local dx,dy=grabX,grabY
        if rotated~=(item.rotated==true) then
            local w,h=dimensions(item,item.rotated)
            if rotated then dx,dy=h-1-dy,dx else dx,dy=dy,w-1-dx end
        end
        x,y=x-dx,y-dy
        local w,h=dimensions(item,rotated)
        local valid=x>=0 and y>=0 and x+w<=p.cols and y+h<=p.rows
        if valid then
            for row=y,y+h-1 do
                for col=x,x+w-1 do
                    local other=p.occupants[row*p.cols+col+1]
                    if other and other.id~=item.id then valid=false end
                end
            end
        end
        return x,y,w,h,valid
    end
    local function bind(t,p,x,y,id)
        local b=t.b
        if hover and hover.tile==t then hover=nil end
        t.id,t.x,t.y=id,x,y
        b.onHover=function(inside)
            if inside then hover={tile=t,panel=p,x=x,y=y,id=id}
            elseif hover and hover.tile==t then hover=nil end
        end
        bindSource(b,function()
            local current=find(id)
            if current then select(current,x,y) end
        end)
        b.onDrop=function(offset)
            local item=find(picked)
            if item and offset.id==tostring(picked) then
                local left,top,_,_,valid=placement(p,item,x,y)
                if valid then move(p.slot,left,top) end
            end
            reset()
        end
    end
    local function grid(p,cols,rows,cell,entries)
        local size=cols*rows
        local gap=3
        p.grid.visible,p.art.visible,p.empty.visible=size>0,size>0,size==0
        p.art.width,p.art.height=px(cols*cell-gap),px(rows*cell-gap)
        p.grid.width,p.grid.height=px(cols*cell-gap),px(rows*cell-gap)
        local occupants={}
        p.cols,p.rows,p.occupants=cols,rows,occupants
        local count=0
        for _,item in ipairs(entries) do
            if item.slot==p.slot then
                local w,h=dimensions(item,item.rotated)
                for y=item.y,item.y+h-1 do
                    for x=item.x,item.x+w-1 do occupants[y*cols+x+1]=item end
                end
                count+=1
                if not p.items[count] then
                    p.items[count]=artwork(p.layer)
                end
                local art=p.items[count]
                draw(art,item,item.x*cell,item.y*cell,w*cell-gap,h*cell-gap)
                local colors=dressTile(art.box,item)
                if art.colors~=colors then art.box.backgroundGradient,art.colors=colors.glow,colors end
                art.box.opacity=item.id==picked and not trading() and 0.45 or 1
                -- One highlight over the artwork's footprint. Cells still own drag and drop.
                if hover and hover.panel==p and hover.id==item.id and (not picked or trading()) then
                    art.box.borderColor=accent
                end
            end
        end
        for i=count+1,#p.items do p.items[i].box.visible=false end
        local item=find(picked)
        local left,top,dw,dh,valid
        if item and not trading() and hover and hover.panel==p then
            left,top,dw,dh,valid=placement(p,item,hover.x,hover.y)
        end
        local ghost=p.ghost
        ghost.visible=dw~=nil
        if dw then
            local x,y=math.max(0,left),math.max(0,top)
            local w,h=math.min(cols,left+dw)-x,math.min(rows,top+dh)-y
            ghost.left,ghost.top=px(x*cell),px(y*cell)
            ghost.width,ghost.height=px(math.max(0,w*cell-gap)),px(math.max(0,h*cell-gap))
            ghost.backgroundColor=valid and "#5f8a6470" or "#9a3b3270"
            ghost.borderColor=valid and "#9bd6aa" or "#e07a6c"
        end
        for i=1,size do
            local t=p.tiles[i]
            if not t then
                local b=kit.button(p.grid,{positionType="absolute"},"slot")
                t={b=b}
                p.tiles[i]=t
            end
            local x,y=(i-1)%cols,math.floor((i-1)/cols)
            local owner=occupants[i]
            local id=owner and owner.id
            if t.id~=id or t.x~=x or t.y~=y then bind(t,p,x,y,id) end
            local b=t.b
            b.visible=true
            b.label=owner and (info(owner).name or owner.kind) or (p.slot.." "..(x+1)..", "..(y+1))
            -- Cells under one item touch, so its tooltip and highlight never flicker between them.
            local extent=owner and cell or cell-gap
            b.left,b.top,b.width,b.height=px(x*cell),px(y*cell),px(extent),px(extent)
            describe(b,owner)
            b.tooltipGroup=id and tostring(id) or ""
        end
        for i=size+1,#p.tiles do
            local t=p.tiles[i]
            if t.x then
                if hover and hover.tile==t then hover=nil end
                t.x=nil t.b.onPress=nil t.b.onDrop=nil t.b.onHover=nil t.b.visible=false
                t.b.onDragStart=nil t.b.onCancel=nil
            end
        end
    end
    local function updatePack()
        local layout=view.profile and view.profile.layout
        local store=view.storage
        waiting.visible=not layout or not store or store.id~=0
        columns.visible=not waiting.visible
        if waiting.visible then return end
        local entries=store.entries or {}
        local bySlot={}
        for _,item in ipairs(entries) do bySlot[item.slot]=item end
        local padding=view.width<760 and 14 or 32
        pack.root.padding=px(padding)
        local available=math.min(view.width*0.97,packWidth+(trading() and 300 or 0))-2*padding-4
        local room=math.min(view.height*0.96,packHeight)-2*padding-74
        local bag=bySlot[layout.pack_slot]
        local width=layout.pack_width or 0
        local rows=bag and info(bag).pack_rows or 0
        local cols=math.max(width,layout.pockets[1],1)
        -- Gear, bags and a trade share one line until the cells get too small.
        local gear=5.9
        local cell=math.min(65,math.floor((room-18)/(rows+layout.pockets[2])))
        local both=math.floor((available-48)/(gear+cols))
        local three=trading() and math.floor((available-48*2-270)/(gear+cols)) or both
        if three>=40 then cell=math.max(40,math.min(cell,three))
        elseif both>=40 then cell=math.max(40,math.min(cell,both))
        else cell=math.min(56,math.floor(available/cols)) end
        dress(layout,bySlot,math.min(84,math.floor(available/4.57),math.floor(cell*gear/4.57)))
        grid(backpack,width,rows,cell,entries)
        grid(pockets,layout.pockets[1],layout.pockets[2],cell,entries)
        if picked and not find(picked) then reset() end
    end

    loot.title.visible=false
    local lootTitle=heading(loot.tabs,"",24)
    lootTitle.flexGrow=1
    local lootName=""
    local lootRows={}
    button(loot.tabs,"Take all",function() request("loot",{id="all"}) end).autofocus=true
    button(loot.tabs,"Pack",open)
    local function openLoot(container)
        lootName=container.title or "Container"
        ui.openMenu(loot.root,{"F"})
    end
    local function updateLoot()
        local store=view.storage
        local entries=store and store.external or {}
        lootTitle.text=lootName.."  "..(store and store.seconds or 0).."s"
        for i,it in ipairs(entries) do
            local t=lootRows[i]
            if not t then
                local b=kit.button(loot.content,{height=px(60),padding=px(6),gap=px(12),transition=0.12})
                t={b=b,show=picture(b,46),name=text(b,"",paper,16)}
                lootRows[i]=t
            end
            t.b.visible=true
            local id=tostring(it.id)
            if id~=t.id then
                t.id=id
                local name,colors=t.show(it.kind)
                t.name.text,t.name.color=it.name or name or id,colors.text
                t.b.label="Take "..t.name.text
                t.b.onPress=function() request("loot",{id=id}) end
            end
        end
        for i=#entries+1,#lootRows do
            local t=lootRows[i]
            if t.id then t.b.onPress=nil t.b.visible=false t.id=nil end
        end
    end
    local function update()
        if view.menu=="inventory" and pack.content.visible then updatePack()
        elseif view.menu=="loot" then updateLoot() end
    end
    return {pack=pack,loot=loot,section=section,row=row,button=button,text=text,heading=heading,picture=picture,update=update,
        openLoot=openLoot,selected=function() return find(picked) end,reset=reset,rotate=rotate}
end
