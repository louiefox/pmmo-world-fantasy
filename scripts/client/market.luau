-- Workshop, quests, trade and auction share the satchel's request sequence.
local px = ui.px
local function build(menus,request,ledger)
    local design=shared.design
    local kit,c,money=design.kit,design.colors,design.wallet
    local button, text, row = menus.button, menus.text, menus.row
    local workshop = menus.section("workshop","Workshop")
    menus.workshop = workshop
    shared.workshop = workshop.root
    local salvage, review = false,nil
    local craft=button(workshop.tabs,"Craft",function() salvage=false review=nil end)
    local breaking = button(workshop.tabs,"Salvage",function() salvage=true review=nil end)
    local noSalvage=text(workshop.content,"No stowed equipment to salvage.",c.muted)
    local function entries(parent,items,rows,describe,press)
        for i,it in ipairs(items) do
            local r=rows[i]
            if not r then
                local b=kit.button(parent,{padding=px(10),gap=px(12),transition=0.12})
                local icon=ui.image(b,{width=px(40),height=px(40)})
                local info=ui.node(b,{flexGrow=1,flexShrink=1,minWidth=px(0),gap=px(4),flexDirection="column"})
                r={b=b,info=info,title=text(info,"",c.paper,15),detail=text(info,"",c.muted,13),
                    icon=icon,price=it.price and money(info),action=text(b,"",c.mint)}
                r.action.flexShrink=0
                rows[i]=r
            end
            local title,key,action,disabled,detail=describe(it)
            if r.price then
                local narrow=view.width<520
                r.info.flexDirection=narrow and "column" or "row"
                r.info.alignItems=narrow and "start" or "center"
                r.info.justifyContent="spaceBetween"
                r.price(it.price)
            end
            r.b.enabled=not disabled
            r.action.color=disabled and c.dim or c.mint
            r.b.selected=review==it.id
            r.detail.text,r.detail.visible=detail or "",detail~=nil
            local item=view.attachments[it.kind or it.id]
            r.icon.visible=item~=nil and item.model~=nil
            if r.icon.visible then r.icon.image="model_"..item.model end
            r.action.text=action
            r.b.visible=true
            r.title.text,r.b.label=title,action.."  "..title
            if r.key~=key then
                r.key=key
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
    menus.pack.root.height=px(560)
    menus.pack.body.flexGrow=1
    local function page()
        return ui.node(menus.pack.body,{gap=px(10),flexDirection="column",visible=false})
    end
    local contracts,auction=page(),page()
    local trade=kit.node(menus.pack.columns,{width=px(242),maxWidth=ui.percent(100)},"card")
    local pages={pack,contracts,auction}
    local switches,tabIcons={},{}
    local selling,saleId=false,nil
    local function show(target)
        review=nil
        selling,saleId=false,nil
        menus.reset()
        for i,p in ipairs(pages) do
            p.visible=p==target
            switches[i].selected=p==target
            tabIcons[i].color=p==target and c.mint or c.gold
        end
    end
    local function browse(page,mine)
        review=nil
        selling,saleId=false,nil
        request("exchange",{op="browse",page=math.max(0,page),mine=mine})
    end
    for i,tab in ipairs({{"Inventory","slot_pack"},{"Quests","quest_scroll"},{"Auction house","gavel"}}) do
        local b=kit.button(tabs,{label=tab[1],gap=px(6),justifyContent="center"},"action")
        switches[i]=b
        tabIcons[i]=ui.image(b,{image=tab[2],width=px(18),height=px(18),color=c.gold})
        text(b,tab[1])
        b.onPress=function()
            show(pages[i])
            if pages[i]==auction then browse(0,false) end
        end
    end
    local purse=money(tabs)
    contracts.flexDirection,contracts.flexWrap,contracts.justifyContent="row","wrap","center"
    local daily,weekly
    for i,title in ipairs({"Daily","Weekly"}) do
        local col=ui.node(contracts,{flexDirection="column",width=px(326),maxWidth=ui.percent(100),gap=px(10)})
        menus.heading(col,title,24)
        if i==1 then daily=col else weekly=col end
    end
    for i,q in ipairs(shared.contracts) do
        local box=kit.node(q.weekly and weekly or daily,{},"card")
        local line=row(box)
        text(line,q.title,c.paper,16).flexGrow=1
        local count=text(line,"",c.mint)
        local meter=design.progress(box,q.goal,6)
        local actions=row(box)
        money(actions)(q.reward)
        actions.justifyContent="spaceBetween"
        local b,t=button(actions,"Track",function() request("track",{key=q.key}) end)
        quests[i]={count=count,meter=meter,button=b,caption=t}
    end
    local function numeric(parent,label)
        local field=kit.field(parent,{text="",inputMode="numeric",placeholder="Copper",maxLength=10,
            width=px(112),label=label,overflow="hidden"})
        field.onChange=function(value)
            review=nil
            local n=tonumber(value)
            if value~="" and (not n or n<0 or n>4294967295 or n%1~=0) then field.text="" end
        end
        return field
    end
    local nav=row(auction)
    local public=button(nav,"Public",function() browse(0,false) end)
    local own=button(nav,"My listings",function() browse(0,true) end)
    local sell=button(nav,"Sell",function() selling,saleId,review=true,nil,nil end)
    local paging=row(nav)
    local sales=ui.node(auction,{flexDirection="column",gap=px(10)})
    local stock={}
    local listing=row(sales)
    local saleName=text(listing,"",c.gold)
    local price=numeric(listing,"Copper")
    local post,postText=button(listing,"List item",function()
        if not saleId then return end
        local amount=tonumber(price.text) or 0
        if amount<1 then
            menus.pack.feedback.text="Enter a whole price in copper."
            menus.pack.feedback.visible=true
        elseif review~=saleId then
            review=saleId
        else
            review=nil
            request("exchange",{op="post",itemId=saleId,price=amount})
        end
    end)
    local total=money(listing)
    local function go(delta)
        local _,page,mine=ledger()
        browse(page+delta,mine)
    end
    button(paging,"Refresh",function() go(0) end)
    local prev=button(paging,"Prev",function() go(-1) end)
    local current=text(paging,"")
    local nextPage=button(paging,"Next",function() go(1) end)
    local empty=text(auction,"",c.muted)
    local results=ui.node(auction,{flexDirection="column",gap=px(10)})
    local function updateSales(pending)
        local items,selected={},nil
        for _,it in ipairs(view.storage and view.storage.entries or {}) do
            if it.slot=="pack" or it.slot=="pockets" then
                table.insert(items,it)
                if saleId==it.id then selected=it end
            end
        end
        sales.enabled=not pending
        empty.visible=#items==0
        empty.text="No stowed items to list."
        listing.visible=selected~=nil
        if selected then
            saleName.text=view.attachments[selected.kind].name
            postText.text=review==saleId and "Confirm listing" or "List item"
            post.label,post.selected=postText.text,review==saleId
            total(review==saleId and tonumber(price.text) or nil)
        end
        entries(sales,items,stock,function(it)
            return view.attachments[it.kind].name,it.id,saleId==it.id and "Selected" or "Select",pending
        end,function(it)
            saleId,review=it.id,nil
            price.text=""
        end)
    end
    local partner=menus.heading(trade,"",22)
    local invitation=text(trade,"Waiting for a reply…",c.muted)
    local deal=ui.node(trade,{flexDirection="column",gap=px(7)})
    menus.heading(deal,"Their offer")
    local asking=money(deal)
    local theirs=text(deal,"",c.muted)
    menus.heading(deal,"Your offer")
    local paid=money(deal)
    local ours=text(deal,"",c.muted)
    local amounts=row(deal)
    local payment=numeric(amounts,"Copper")
    local function act(op)
        local it=menus.selected()
        request("exchange",{op=op,amount=tonumber(payment.text) or 0,itemId=it and it.id,version=view.data.version})
    end
    button(amounts,"Set",function() act("amount") end)
    local offer=button(deal,"Add / remove selection",function() act("item") end)
    local status=text(deal,"",c.mint)
    local confirm,confirmText=button(deal,"Confirm trade",function() act("confirm") end)
    local accept=button(trade,"Accept trade",function() act("accept") end)
    button(trade,"Cancel trade",function() act("cancel") end)
    hook.Add("MenuChanged","Market.open",function(name)
        if name=="inventory" then show(pack) price.text,payment.text="","" end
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
                tab.visible,tab.enabled=not trading,not pending
            end
            trade.visible=trading
            menus.pack.title.visible=trading or view.width>=800
            menus.pack.title.text=trading and "Trade" or "Satchel"
            menus.pack.root.width=px(trading and 1182 or 922)
            if contracts.visible then
                for i,q in ipairs(shared.contracts) do
                    local job,count=quests[i],s[q.key] or 0
                    job.meter.value=count
                    job.count.text=count.." / "..q.goal
                    job.button.enabled=not pending and count<q.goal
                    job.caption.text=count>=q.goal and "Complete" or s["track_"..q.key]==false and "Track" or "Untrack"
                    job.button.label=job.caption.text
                    job.button.selected=count<q.goal and s["track_"..q.key]~=false
                end
            elseif auction.visible then
                public.selected,own.selected,sell.selected=not selling and not mine,not selling and mine,selling
                sales.visible,paging.visible,results.visible=selling,not selling,not selling
                nav.enabled=not pending
                if selling then updateSales(pending) return end
                prev.enabled,nextPage.enabled=p>0,records~=nil and #records>0
                current.text="Page "..(p+1)
                empty.visible=not records or #records==0
                empty.text=records and "No listings here." or pending and "Reading the ledger…" or "Refresh to see the latest listings."
                entries(results,records or {},offers,function(r)
                    local op=r.sold and "collect" or r.mine and "reclaim" or "buy"
                    local data=view.attachments[r.kind]
                    local action=string.upper(string.sub(op,1,1))..string.sub(op,2)
                    return data and data.name or r.kind,op..":"..r.id..":"..r.price,review==r.id and "Confirm" or action,pending
                end,function(r)
                    if review~=r.id then review=r.id return end
                    review=nil
                    request("exchange",{op=r.sold and "collect" or r.mine and "reclaim" or "buy",record=r.id,kind=r.kind,price=r.price})
                end)
            elseif trading then
                partner.text=d.partner or "Trade"
                invitation.visible=not d.active and not d.incoming
                trade.enabled=not pending
                accept.visible=d.incoming==true and not d.active
                deal.visible=d.active==true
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
                    confirmText.text=d.confirmed and "Confirmed" or "Confirm trade"
                    confirm.label,confirm.selected=confirmText.text,d.confirmed==true
                end
            end
        end
    end)
end
shared.buildMarket = build
