-- Workshop, quests, trade and auction share the satchel's request sequence.
local px = ui.px
local function build(menus,request,ledger)
    local design=shared.design
    local kit,c,money=design.kit,design.colors,design.wallet
    local button,text,row,picture=menus.button,menus.text,menus.row,menus.picture
    local workshop = menus.section("workshop","Workshop")
    menus.workshop = workshop
    shared.workshop = workshop.root
    local function choice(parent,title,press)
        local b=kit.button(parent,{label=title},"view")
        text(b,title,c.muted,17)
        b.onPress=press
        return b
    end
    local salvage,review=false,nil
    local craft=choice(workshop.tabs,"Craft",function() salvage=false review=nil end)
    craft.autofocus=true
    local breaking=choice(workshop.tabs,"Salvage",function() salvage=true review=nil end)
    local noSalvage=text(workshop.content,"No stowed equipment to salvage.",c.muted)
    local function entries(parent,items,rows,describe,press)
        for i,it in ipairs(items) do
            local r=rows[i]
            if not r then
                local b=kit.button(parent,{padding=px(10),gap=px(14),transition=0.12})
                local show=picture(b,48)
                local info=ui.node(b,{flexGrow=1,flexShrink=1,minWidth=px(0),gap=px(3),flexDirection="column"})
                r={b=b,show=show,title=text(info,"",c.paper,17),detail=text(info,"",c.muted,15),
                    action=text(b,"",c.title)}
                r.action.flexShrink=0
                rows[i]=r
            end
            local title,key,action,disabled,detail=describe(it)
            r.b.enabled=not disabled
            r.action.color=disabled and c.dim or c.title
            r.b.selected=review==it.id
            r.detail.text=detail
            r.action.text=action
            r.b.visible=true
            r.title.text,r.b.label=title,action.."  "..title
            if r.key~=key then
                r.key=key
                local _,colors=r.show(it.id)
                r.title.color=colors.text
                r.b.onPress=function() press(it) end
            end
        end
        for i=#items+1,#rows do
            local r=rows[i]
            if r.key then r.b.onPress=nil r.b.visible=false r.key=nil end
        end
    end
    local recipes,offers,quests={},{},{}
    local tabs=menus.pack.tabs
    local pack=menus.pack.content
    menus.pack.root.height=px(600)
    menus.pack.body.flexGrow=1
    local function page()
        return ui.node(menus.pack.body,{gap=px(16),flexDirection="column",visible=false})
    end
    local contracts,auction=page(),page()
    local trade=kit.node(menus.pack.columns,{width=px(270),maxWidth=ui.percent(100),flexDirection="column",
        padding=px(16),gap=px(10)},"card")
    local pages={pack,contracts,auction}
    local switches={}
    local selling,saleId=false,nil
    local function show(target)
        review=nil
        selling,saleId=false,nil
        menus.reset()
        for i,p in ipairs(pages) do
            p.visible=p==target
            local tab,active=switches[i],p==target
            tab.button.selected,tab.name.visible,tab.line.visible=active,active,active
            tab.icon.color=active and c.bronze or c.muted
            tab.button.tooltip=active and "" or tab.button.label
        end
    end
    local function browse(page,mine)
        review=nil
        selling,saleId=false,nil
        request("exchange",{op="browse",page=math.max(0,page),mine=mine})
    end
    for i,tab in ipairs({{"Inventory","slot_pack"},{"Quests","quest_scroll"},{"Auction house","gavel"}}) do
        local b=kit.button(tabs,{label=tab[1],height=px(48),paddingX=px(8),gap=px(13),tooltipSide="bottom",
            autofocus=i==1},"quiet")
        local icon=ui.image(b,{image=tab[2],width=px(26),height=px(26),flexShrink=0})
        local name=menus.heading(b,tab[1],26)
        local line=ui.node(b,{positionType="absolute",left=px(0),bottom=px(-1),width=ui.percent(100),height=px(2),
            backgroundColor=c.bronze})
        switches[i]={button=b,icon=icon,name=name,line=line}
        b.onPress=function()
            show(pages[i])
            if pages[i]==auction then browse(0,false) end
        end
    end
    tabs.flexWrap,tabs.gap="nowrap",px(10)
    ui.node(tabs,{flexGrow=1})
    local purse,purseBox=money(tabs)
    contracts.flexDirection,contracts.flexWrap,contracts.gap="row","wrap",px(32)
    local columns={}
    for i,title in ipairs({"Daily","Weekly"}) do
        columns[i]=ui.node(contracts,{flexDirection="column",gap=px(14)})
        menus.heading(columns[i],title,26)
    end
    for i,q in ipairs(shared.contracts) do
        local box=kit.node(columns[q.weekly and 2 or 1],{alignItems="center",gap=px(16),paddingX=px(20),
            height=px(100)},"card")
        local icon=ui.image(box,{image="quest_"..q.kind,width=px(44),height=px(44),color=c.title,flexShrink=0})
        local details=ui.node(box,{flexDirection="column",flexGrow=1,flexShrink=1,minWidth=px(0),gap=px(10)})
        local top=ui.node(details,{alignItems="center",justifyContent="spaceBetween",gap=px(10)})
        text(top,q.title,c.paper,18)
        money(top)(q.reward)
        local bottom=ui.node(details,{alignItems="center",gap=px(12)})
        local meter=design.progress(bottom,q.goal,7)
        local count=text(bottom,"",c.paper)
        count.flexShrink=0
        local b=kit.button(box,{width=px(44),height=px(44),justifyContent="center",flexShrink=0,transition=0.12})
        local pin=ui.image(b,{image="pin",width=px(26),height=px(26)})
        b.onPress=function() request("track",{key=q.key}) end
        quests[i]={count=count,meter=meter,button=b,pin=pin,box=box,icon=icon}
    end
    local nav=row(auction)
    nav.gap=px(4)
    local public=choice(nav,"Browse",function() browse(0,false) end)
    local own=choice(nav,"My listings",function() browse(0,true) end)
    local sell=choice(nav,"Sell",function() selling,saleId,review=true,nil,nil end)
    ui.node(nav,{flexGrow=1})
    local paging=ui.node(nav,{alignItems="center",gap=px(6)})
    local function go(delta)
        local _,page,mine=ledger()
        browse(page+delta,mine)
    end
    design.iconButton(paging,"refresh","Refresh",function() go(0) end,22).marginRight=px(16)
    local prev,prevIcon=design.iconButton(paging,"chevron_left","Previous page",function() go(-1) end,22)
    local current=text(paging,"",c.paper,17)
    local nextPage,nextIcon=design.iconButton(paging,"chevron_right","Next page",function() go(1) end,22)
    local empty=text(auction,"",c.muted,17)

    -- The price is the buy button. A second press confirms it.
    local results=ui.node(auction,{flexWrap="wrap",columnGap=px(16),rowGap=px(12)})
    local function listings(records,pending,width,tight)
        for i,record in ipairs(records) do
            local r=offers[i]
            if not r then
                local box=kit.node(results,{alignItems="center",gap=px(14),padding=px(10),paddingRight=px(12),
                    height=px(80)},"card")
                local show,tile=picture(box,58)
                r={box=box,show=show,tile=tile,name=text(box,"",c.paper,18)}
                r.name.flexGrow,r.name.minWidth=1,px(0)
                r.price,r.priceBox=money(box)
                r.b=kit.button(box,{height=px(44),minWidth=px(96),flexShrink=0},"action")
                r.cost=money(r.b)
                r.action=text(r.b,"",c.paper,17)
                offers[i]=r
            end
            local op=record.sold and "collect" or record.mine and "reclaim" or "buy"
            local key,confirming=op..":"..record.id..":"..record.price,review==record.id
            local plain=op=="buy" and not confirming
            r.box.visible,r.box.width=true,width
            r.box.borderColor=confirming and c.bronze or c.edge
            r.b.selected,r.b.enabled=confirming,not pending
            r.tile.visible=plain or not tight
            r.price(not plain and record.price or nil)
            r.cost(plain and record.price or nil)
            r.action.visible=not plain
            r.action.text=confirming and "Confirm" or op=="collect" and "Collect" or "Reclaim"
            if r.key~=key then
                r.key=key
                local name,colors=r.show(record.kind)
                r.name.text,r.name.color=name,colors.text
                r.b.label=string.upper(string.sub(op,1,1))..string.sub(op,2).."  "..name
                r.b.onPress=function()
                    if review~=record.id then review=record.id return end
                    review=nil
                    request("exchange",{op=op,record=record.id,kind=record.kind,price=record.price})
                end
            end
        end
        for i=#records+1,#offers do
            local r=offers[i]
            if r.key then r.b.onPress=nil r.box.visible=false r.key=nil end
        end
    end

    local sales=ui.node(auction,{flexWrap="wrap",gap=px(24),alignItems="start"})
    local shelf=ui.node(sales,{flexWrap="wrap",gap=px(12)})
    local stock={}
    local listing=kit.node(sales,{flexDirection="column",alignItems="center",justifyContent="center",
        gap=px(18),padding=px(20)},"card")
    local showSale=picture(listing,136)
    local saleName=menus.heading(listing,"",28)
    local price=design.amount(listing,"Price",72,function() review=nil end)
    local post=kit.button(listing,{width=px(220),maxWidth=ui.percent(100),height=px(48),gap=px(12),
        backgroundColor=c.bronze,borderColor=c.bronze,hoverColor="#dba56c",pressedColor="#a97844",
        selectedColor=c.title,selectedBorderColor=c.title},"action")
    ui.image(post,{image="gavel",width=px(20),height=px(20),color="#15181a"})
    local postText=text(post,"","#15181a",18)
    post.onPress=function()
        if not saleId then return end
        local total=price.read()
        if total<1 or total>4294967295 then
            menus.pack.feedback.text="Enter a price first."
            menus.pack.feedback.visible=true
        elseif review~=saleId then
            review=saleId
        else
            review=nil
            request("exchange",{op="post",itemId=saleId,price=total})
        end
    end
    local function updateSales(pending,inner)
        local items,selected={},nil
        for _,it in ipairs(view.storage and view.storage.entries or {}) do
            if it.slot=="pack" or it.slot=="pockets" then
                table.insert(items,it)
                if saleId==it.id then selected=it end
            end
        end
        sales.enabled=not pending
        empty.visible=#items==0
        empty.text="Nothing in your bags to sell."
        listing.visible=selected~=nil
        local wide=inner>=700
        shelf.width=px(wide and math.floor(inner*0.45) or inner)
        listing.width=px(wide and inner-24-math.floor(inner*0.45) or inner)
        if selected then
            local name,colors=showSale(selected.kind)
            saleName.text,saleName.color=name,colors.text
            postText.text=review==saleId and "Confirm" or "List item"
            post.label,post.selected=postText.text,review==saleId
        end
        for i,it in ipairs(items) do
            local t=stock[i]
            if not t then
                local b=kit.button(shelf,{width=px(92),height=px(92),justifyContent="center",tooltipSide="right",
                    backgroundColor=c.clear,borderColor=c.clear,selectedColor=c.clear},nil)
                t={b=b,show=picture(b,84)}
                stock[i]=t
            end
            t.b.visible,t.b.selected=true,saleId==it.id
            if t.id~=it.id then
                t.id=it.id
                local name,colors=t.show(it.kind)
                t.b.label,t.b.tooltip,t.b.tooltipAccent=name,name,colors.text
                t.b.onPress=function()
                    saleId,review=it.id,nil
                    price.clear()
                end
            end
        end
        for i=#items+1,#stock do
            local t=stock[i]
            if t.id then t.b.onPress=nil t.b.visible=false t.id=nil end
        end
    end
    local partner=menus.heading(trade,"",24)
    local invitation=text(trade,"Waiting for a reply…",c.muted)
    local deal=ui.node(trade,{flexDirection="column",gap=px(7)})
    menus.heading(deal,"Their offer")
    local asking=money(deal)
    local theirs=text(deal,"",c.muted)
    menus.heading(deal,"Your offer")
    local paid=money(deal)
    local ours=text(deal,"",c.muted)
    local payment=design.amount(deal,"Offer",46)
    local function act(op)
        local it=menus.selected()
        request("exchange",{op=op,amount=payment.read(),itemId=it and it.id,version=view.data.version})
    end
    button(deal,"Set coins",function() act("amount") end)
    local offer=button(deal,"Add / remove selection",function() act("item") end)
    local status=text(deal,"",c.title)
    local decide=ui.node(trade,{gap=px(8)})
    local confirm,confirmText=button(decide,"Confirm",function() act("confirm") end)
    local accept=button(decide,"Accept",function() act("accept") end)
    local cancel=button(decide,"Cancel",function() act("cancel") end)
    for _,b in ipairs({confirm,accept,cancel}) do b.flexGrow=1 end
    hook.Add("MenuChanged","Market.open",function(name)
        if name=="inventory" then show(pack) price.clear() payment.clear() end
        review,salvage=nil,false
    end)
    hook.Add("Present","Market.sync",function()
        local d=view.data
        if view.menu=="workshop" then
            local inn=d.station=="inn"
            workshop.title.text=inn and "The inn" or "Forge"
            workshop.tabs.visible=not inn
            breaking.visible=not inn
            if inn then salvage=false end
            craft.selected,breaking.selected=not salvage,salvage
            local counts,gear=view.profile.counts or {},view.equipped or {}
            local function available(recipe)
                return (counts[recipe.id] or 0)-(gear[recipe.slot]==recipe.id and 1 or 0)
            end
            local list=inn and shared.kitchen or shared.forge
            if salvage then
                list={}
                for _,recipe in ipairs(shared.salvage) do
                    if available(recipe)>0 then table.insert(list,recipe) end
                end
            end
            local _,_,_,pending=ledger()
            noSalvage.visible=salvage and #list==0
            entries(workshop.content,list,recipes,function(r)
                local key=tostring(salvage)..r.id
                if salvage then
                    local protected=r.id=="sword" and (counts.sword or 0)<=1
                    return r.label.." ×"..available(r),key,
                        protected and "Protected" or review==r.id and "Confirm" or "Salvage",protected or pending,
                        "Yields 1 "..r.yieldKind
                end
                local function cost(id,n)
                    return ((view.attachments[id] or {}).name or id).."  "..(counts[id] or 0).."/"..n
                end
                local detail=cost(r.material,r.amount)
                if r.secondary then detail=detail.."   ·   "..cost(r.secondary,r.extra) end
                local ready=(counts[r.material] or 0)>=r.amount and (not r.secondary or (counts[r.secondary] or 0)>=r.extra)
                return r.label,key,inn and "Cook" or "Craft",not ready or pending,detail
            end,function(r)
                if salvage and review~=r.id then review=r.id return end
                review=nil
                request("make",{id=r.id,salvage=salvage})
            end)
        elseif view.menu=="inventory" then
            local s=view.saved
            purse(design.balance(s))
            local records,p,mine,pending=ledger()
            local trading=d.peer~=nil
            if trading and not pack.visible then show(pack)
            elseif trading~=trade.visible then menus.reset() end
            for _,tab in ipairs(switches) do
                tab.button.visible,tab.button.enabled=not trading,not pending
                tab.name.fontSize=view.width<760 and 19 or 26
                tab.name.visible=tab.button.selected and view.width>=400
            end
            purseBox.visible=view.width>=480
            local wide=trading and 1380 or 1080
            -- The spare pixels keep columns side by side when the UI scale rounds them up.
            local inner=math.floor(math.min(view.width*0.97,wide))-(view.width<760 and 28 or 64)-5
            trade.visible=trading
            menus.pack.title.visible,menus.pack.title.text=trading,"Trade"
            menus.pack.root.width=px(wide)
            -- Messages sit in the bottom padding when there is room, so they never push the gear slots.
            local roomy=view.width>=760
            menus.pack.feedback.positionType=roomy and "absolute" or "relative"
            menus.pack.feedback.left,menus.pack.feedback.bottom=px(roomy and 32 or 0),px(roomy and 7 or 0)
            if contracts.visible then
                for _,column in ipairs(columns) do
                    column.width=px(inner>=700 and math.floor((inner-32)/2) or inner)
                end
                for i,q in ipairs(shared.contracts) do
                    local job,count=quests[i],s[q.key] or 0
                    local tight=inner<340
                    job.box.paddingX,job.box.gap=px(tight and 8 or 20),px(tight and 8 or 16)
                    job.icon.width,job.icon.height=px(tight and 28 or 44),px(tight and 28 or 44)
                    local tracked=count<q.goal and s["track_"..q.key]~=false
                    job.meter.value=count
                    job.count.text=count>=q.goal and "Complete" or count.."/"..q.goal
                    job.button.visible=count<q.goal
                    job.button.label=(tracked and "Untrack  " or "Track  ")..q.title
                    job.button.selected=tracked
                    job.pin.color=tracked and "#15181a" or c.muted
                end
            elseif auction.visible then
                public.selected,own.selected,sell.selected=not selling and not mine,not selling and mine,selling
                sales.visible,paging.visible,results.visible=selling,not selling,not selling
                nav.enabled=not pending
                if selling then updateSales(pending,inner) return end
                prev.enabled,nextPage.enabled=p>0,records~=nil and #records>0
                prevIcon.color=prev.enabled and c.title or c.dim
                nextIcon.color=nextPage.enabled and c.title or c.dim
                current.text=tostring(p+1)
                empty.visible=not records or #records==0
                empty.text=records and "No listings here." or pending and "Reading the ledger…" or "Refresh to see the latest listings."
                listings(records or {},pending,px(inner>=700 and math.floor((inner-16)/2) or inner),inner<340)
            elseif trading then
                partner.text=d.partner or "Trade"
                invitation.visible=not d.active and not d.incoming
                trade.enabled=not pending
                accept.visible=d.incoming==true and not d.active
                deal.visible,confirm.visible=d.active==true,d.active==true
                if d.active then
                    asking(d.asking or 0)
                    paid(d.payment or 0)
                    local function name(kind)
                        return (view.attachments[kind] or {}).name or kind
                    end
                    local incoming,outgoing={},{}
                    for i=1,6 do
                        if d["kind"..i] then table.insert(incoming,name(d["kind"..i])) end
                        for _,it in ipairs(view.storage and view.storage.entries or {}) do
                            if d["item"..i]==it.id then table.insert(outgoing,name(it.kind)) end
                        end
                    end
                    theirs.text=#incoming>0 and table.concat(incoming,"\n") or "No items offered"
                    ours.text=#outgoing>0 and table.concat(outgoing,"\n") or "No items offered"
                    offer.enabled=menus.selected()~=nil
                    status.text=d.accepted and "Partner confirmed" or "Awaiting partner"
                    confirm.enabled=not d.confirmed
                    confirmText.text=d.confirmed and "Confirmed" or "Confirm"
                    confirm.label,confirm.selected=confirmText.text,d.confirmed==true
                end
            end
        end
    end)
end
shared.buildMarket = build
