-- Satchel and loot menus. The satchel script owns requests and their receipts.
local px,pct=ui.px,ui.percent
local positions={chestplate={0,0},gloves={0,1},leggings={0,2},boots={0,3},
    main={4,0},shield={4,1.5},backpack={4,3}}
local icons={chestplate="slot_jacket",gloves="slot_gloves",leggings="slot_legs",boots="slot_boots",
    main="slot_sword",shield="slot_shield",backpack="slot_pack"}
local packWidth=966
local rarity={common={"#233442","#9aaebb"},uncommon={"#254736","#78bf88"},
    rare={"#24496f","#6ca2f2"},epic={"#563679","#be92e7"}}
for tier,colors in pairs(rarity) do
    colors.title=tier:gsub("^%l",string.upper)
    colors.glow={kind="radial",stops={{color=colors[2].."70"},{color=colors[2].."08"}}}
end

function shared.buildPack(request,open)
    local kit,c=shared.design.kit,shared.design.colors
    local accent,edge,tile,paper=c.gold,c.edge,c.tile,c.paper
    local function row(parent)
        return ui.node(parent,{gap=px(9),alignItems="center",flexWrap="wrap"})
    end
    local function text(parent,caption,color,size)
        return ui.text(parent,{text=caption or "",fontSize=size or 14,color=color or paper,flexShrink=1})
    end
    local function heading(parent,title,size)
        local t=text(parent,title,accent,size or 19)
        t.font="display"
        return t
    end
    local function button(parent,title,press)
        local b=kit.button(parent,{alignItems="center",justifyContent="center",label=title},"action")
        local caption=text(b,title)
        b.onPress=press
        return b,caption
    end
    local function section(name,title,width)
        local root=kit.menu(name,{width=px(width or 640),maxWidth=pct(97),maxHeight=pct(96),padding=px(20),gap=px(12),
            flexDirection="column"})
        local header=row(root)
        local label=heading(header,title,24)
        local tabs=row(header)
        tabs.flexGrow,tabs.flexShrink=1,1
        root.onBack=function() ui.closeMenu(root) end
        button(header,"Close",root.onBack)
        local divider=ui.node(root,{height=px(1),backgroundColor=edge})
        local body=kit.scroll(root,{flexShrink=1,minHeight=px(0),flexDirection="column"})
        local content=ui.node(body,{width=pct(100),gap=px(6),flexDirection="column"})
        return {root=root,header=header,title=label,tabs=tabs,divider=divider,
            body=body,content=content,feedback=text(root,"",accent)}
    end
    local pack=section("inventory","Satchel",packWidth)
    local loot=section("loot","Loot",440)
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
    end
    local function select(item,x,y)
        picked,rotated=item.id,item.rotated==true
        grabX,grabY=x and x-item.x or 0,y and y-item.y or 0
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
    columns.justifyContent,columns.alignItems,columns.gap="center","start",px(18)
    pack.columns=columns
    local equipment=ui.node(columns,{flexDirection="column",gap=px(5)})
    local preview=ui.node(equipment,{positionType="absolute",flexDirection="column",gap=px(5)})
    kit.portrait(preview,{width=pct(100),height=px(0),flexGrow=1,label="Drag to rotate character"})
    local footer=ui.node(preview,{alignItems="center",justifyContent="center",height=px(36),gap=px(7),
        backgroundColor=c.ink,borderColor=edge,borderWidth=px(1),borderRadius=px(7)})
    ui.image(footer,{image="slot_shield",width=px(17),height=px(17),color=accent})
    kit.text(footer,{text="Armor",color=c.muted})
    local armour=kit.text(footer,{fontSize=17,fontWeight=700,color=accent})
    local bags=ui.node(columns,{flexDirection="column",gap=px(9)})
    local function storagePanel(title,slot)
        local box=ui.node(bags,{flexDirection="column",gap=px(5)})
        heading(box,title)
        local grid=ui.node(box,{overflow="hidden"})
        local art=ui.node(box,{positionType="absolute",left=px(0),bottom=px(0)})
        return {slot=slot,grid=grid,art=art,tiles={},items={},empty=text(box,"",paper,13)}
    end
    local pockets=storagePanel("Pockets","pockets")
    local backpack=storagePanel("Backpack","pack")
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
    local function paint(b,item,equipped)
        local data=item and info(item)
        local colors=data and rarity[data.rarity or "common"]
        local active=item and item.id==picked
        b.backgroundColor=colors and colors[1] or tile
        b.borderColor=active and accent or colors and colors[2] or edge
        local border=(active or colors) and 2 or 1
        b.dragId=item and not trading() and not view.storage.locked and tostring(item.id) or ""
        b.retainFocus=not trading()
        b.dragType=data and data.slot or "item"
        b.dragImage=data and data.model and "model_"..data.model or ""
        b.hoverBorderColor=equipped and item and accent or b.borderColor
        local armor=data and data.armor or 0
        b.tooltip=data and (data.name or item.kind) or equipped and b.label or ""
        b.tooltipSubtitle=colors and colors.title or ""
        b.tooltipAccent=colors and colors[2] or paper
        b.tooltipDetail=armor>0 and ("+"..armor.." Armor") or ""
        b.cursor=b.dragId~="" and "grab" or "pointer"
        if item and trading() then
            for i=1,6 do
                if view.data["item"..i]==item.id then b.borderColor="#92c5b7" border=2 break end
            end
        end
        b.borderWidth=px(border)
        return border,colors
    end
    local gears={}
    local function gear(key)
        local box=ui.node(equipment,{positionType="absolute",alignItems="center",flexDirection="column"})
        local b=kit.button(box,{alignItems="center",justifyContent="center",accepts=key},"slot")
        local empty=ui.image(b,{image=icons[key],color=paper,opacity=0.45,width=pct(64),height=pct(64)})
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
        local protection=0
        equipment.width,equipment.height=px(width*5),px(width*5)
        preview.left,preview.top,preview.width,preview.height=px(width+9),px(0),px(width*3-18),px(width*5)
        for _,key in ipairs(layout.slots) do
            if not gears[key] then gears[key]=gear(key) end
            local g,worn=gears[key],bySlot[key]
            local label=layout.labels and layout.labels[key] or key
            label=string.upper(string.sub(label,1,1))..string.sub(label,2)
            g.empty.visible,g.art.box.visible=not worn,worn~=nil
            g.b.label=label..(worn and "   "..(info(worn).name or worn.kind) or "")
            local border,colors=paint(g.b,worn,true)
            if g.colors~=colors then
                g.b.backgroundGradient=colors and colors.glow or false
                g.colors=colors
            end
            local pos=positions[key]
            g.box.left,g.box.top=px(pos[1]*width),px(math.round(pos[2]*width*4/3))
            g.box.width,g.b.width,g.b.height=px(width),px(width),px(width)
            if worn then
                draw(g.art,worn,0,0,width-2*border,width-2*border)
                protection+=info(worn).armor or 0
            end
        end
        armour.text=tostring(protection)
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
        p.grid.visible,p.art.visible,p.empty.visible=size>0,size>0,size==0
        p.art.width,p.art.height=px(cols*cell),px(rows*cell)
        p.grid.width,p.grid.height=px(cols*cell),px(rows*cell)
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
                    p.items[count]=artwork(p.art)
                    local box=p.items[count].box
                    box.outlineColor,box.borderRadius=accent,px(4)
                end
                local art=p.items[count]
                draw(art,item,item.x*cell+1,item.y*cell+1,w*cell-2,h*cell-2)
                -- One highlight over the artwork's footprint. Cells still own drag and drop.
                local over=hover and hover.panel==p and hover.id==item.id and (not picked or trading())
                art.box.backgroundColor=over and "#ffffff24" or "#00000000"
                art.box.outlineWidth=px(over and 2 or 0)
            end
        end
        for i=count+1,#p.items do p.items[i].box.visible=false end
        local item=find(picked)
        local left,top,dw,dh,valid
        if item and not trading() and hover and hover.panel==p then
            left,top,dw,dh,valid=placement(p,item,hover.x,hover.y)
        end
        for i=1,size do
            local t=p.tiles[i]
            if not t then
                local b=kit.button(p.grid,{positionType="absolute"},"slot")
                t={b=b,hoverColor=b.hoverColor or tile}
                p.tiles[i]=t
            end
            local x,y=(i-1)%cols,math.floor((i-1)/cols)
            local owner=occupants[i]
            local id=owner and owner.id
            if t.id~=id or t.x~=x or t.y~=y then bind(t,p,x,y,id) end
            local b=t.b
            b.visible=true
            b.label=owner and (info(owner).name or owner.kind) or (p.slot.." "..(x+1)..", "..(y+1))
            local extent=owner and cell or cell-1
            b.left,b.top,b.width,b.height=px(x*cell),px(y*cell),px(extent),px(extent)
            paint(b,owner)
            if dw and x>=left and y>=top and x<left+dw and y<top+dh then
                b.backgroundColor=valid and "#276b54" or "#7d3935"
            end
            b.tooltipGroup=id and tostring(id) or ""
            b.dropColor=b.backgroundColor
            b.hoverColor=owner and b.backgroundColor or t.hoverColor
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
        local available=math.min(view.width*0.97,packWidth)-46
        local bag=bySlot[layout.pack_slot]
        local width=layout.pack_width or 0
        local cols=math.max(width,layout.pockets[1],1)
        local cell=math.min(52,math.floor(available/cols))
        -- Match the portrait panel to eight grid rows. Wrap columns before cells get too small.
        local both=math.floor((available-18)/(8+cols))
        if both>=40 then cell=math.min(cell,both) end
        dress(layout,bySlot,math.min(83,math.floor(available/5),math.floor(cell*8/5)))
        grid(pockets,layout.pockets[1],layout.pockets[2],cell,entries)
        grid(backpack,width,bag and info(bag).pack_rows or 0,cell,entries)
        if picked and not find(picked) then reset() end
    end

    local lootTitle=text(loot.tabs,"",accent)
    local lootName=""
    local lootRows={}
    button(loot.tabs,"Take all",function() request("loot",{id="all"}) end)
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
                local b=kit.button(loot.content,{height=px(48),padding=px(5),alignItems="center",gap=px(10)},"loot")
                t={b=b,icon=ui.image(b,{width=px(36),height=px(36)}),name=text(b,"")}
                t.name.flexGrow=1
                text(b,"Take",accent)
                lootRows[i]=t
            end
            t.b.visible=true
            local id=tostring(it.id)
            if id~=t.id then
                t.id=id
                t.name.text=it.name or info(it).name or it.kind or id
                t.b.label="Take "..t.name.text
                t.icon.visible=info(it).model~=nil
                t.icon.image="model_"..(info(it).model or "")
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
    return {pack=pack,loot=loot,section=section,row=row,button=button,text=text,heading=heading,update=update,
        openLoot=openLoot,selected=function() return find(picked) end,reset=reset,rotate=rotate}
end
