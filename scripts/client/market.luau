-- Workshop, quests, trade and auction share the satchel's request sequence.
local px = ui.px
local function build(menus,request,ledger)
    local accent="#e7c38a"
    local button, text, row = menus.button, menus.text, menus.row
    local workshop = menus.section("workshop","WORKSHOP")
    menus.workshop = workshop
    shared.workshop = workshop.root
    local salvage, review = false,nil
    button(workshop.tabs,"Craft",function() salvage=false review=nil end)
    local breaking = button(workshop.tabs,"Salvage",function() salvage=true review=nil end)
    local function money(parent)
        local box=row(parent)
        box.gap=px(5)
        local coins={}
        for _,color in ipairs({"#ffda67","#d4e1f0","#e38a57"}) do
            local coin=row(box)
            coin.gap=px(3)
            table.insert(coins,{box=coin,count=text(coin,"",color)})
            ui.image(coin,{image="crown_coin",width=px(17),height=px(17),color=color})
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
    local function entries(parent,items,rows,describe,press)
        for i,it in ipairs(items) do
            local r=rows[i]
            if not r then
                local b=ui.button(parent,{padding=px(6),gap=px(12),alignItems="center",borderWidth=px(1),
                    borderColor="#82745a",backgroundColor="#2c3530",hoverColor="#405449"})
                local icon=ui.image(b,{width=px(36),height=px(36)})
                local c=text(b,"")
                c.flexGrow=1
                r={b=b,c=c,icon=icon,price=it.price and money(b),action=text(b,"",accent)}
                rows[i]=r
            end
            local title,key,action,disabled=describe(it)
            if r.price then r.price(it.price) end
            r.b.enabled=not disabled
            r.action.color=disabled and "#928a77" or accent
            local item=view.attachments[it.kind or it.id]
            r.icon.visible=item~=nil and item.model~=nil
            if r.icon.visible then r.icon.image="model_"..item.model end
            r.action.text=action
            r.b.visible=true
            r.c.text,r.b.label=title,title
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
    local function page()
        return ui.node(menus.pack.root,{gap=px(10),flexDirection="column",visible=false})
    end
    local contracts,auction=page(),page()
    local trade=ui.node(menus.pack.columns,{width=px(242),maxWidth=ui.percent(100),gap=px(8),flexDirection="column"})
    local pages={pack,contracts,auction}
    local switches={}
    local function show(target)
        review=nil
        menus.reset()
        for i,p in ipairs(pages) do
            p.visible=p==target
            switches[i].borderColor=p==target and accent or "#82745a"
        end
    end
    local function browse(page,mine)
        review=nil
        request("exchange",{op="browse",page=math.max(0,page),mine=mine})
    end
    for i,title in ipairs({"Inventory","Quests","Auction house"}) do
        switches[i]=button(tabs,title,function()
            show(pages[i])
            if pages[i]==auction then browse(0,false) end
        end)
    end
    local purse=money(tabs)
    contracts.flexDirection,contracts.flexWrap,contracts.justifyContent="row","wrap","center"
    local daily,weekly
    for i,title in ipairs({"Daily","Weekly"}) do
        local col=ui.node(contracts,{flexDirection="column",width=px(290),maxWidth=ui.percent(100),gap=px(10)})
        menus.heading(col,title,24)
        if i==1 then daily=col else weekly=col end
    end
    for i,q in ipairs(shared.contracts) do
        local box=ui.node(q.weekly and weekly or daily,{flexDirection="column",padding=px(14),gap=px(8),backgroundColor="#2c3530"})
        local line=row(box)
        text(line,q.title).flexGrow=1
        local count=text(line,"",accent)
        local meter=ui.meter(box,{height=px(8),maximum=q.goal,color=accent,backgroundColor="#111511"})
        local actions=row(box)
        money(actions)(q.reward)
        actions.justifyContent="spaceBetween"
        local b,t=button(actions,"Track",function() request("track",{key=q.key}) end)
        quests[i]={count=count,meter=meter,button=b,caption=t}
    end
    local function numeric(parent,label)
        local field=ui.field(parent,{text="",inputMode="numeric",placeholder="Copper",maxLength=10,width=px(120),height=px(30),label=label,padding=px(5),fontSize=16,
            borderColor="#82745a",borderWidth=px(1),backgroundColor="#2c3530",overflow="hidden"})
        field.onChange=function(value)
            review=nil
            local n=tonumber(value)
            if value~="" and (not n or n<0 or n>4294967295 or n%1~=0) then field.text="" end
        end
        return field
    end
    local listing=row(menus.pack.actions)
    listing.flexWrap="nowrap"
    local price=numeric(listing,"Copper")
    local post,postText=button(listing,"List item",function()
        local it=menus.selected()
        if not it then return end
        local amount=tonumber(price.text) or 0
        if amount<1 then
            menus.pack.feedback.text="Enter a whole price in copper."
        elseif review~=it.id then
            review=it.id
        else
            review=nil
            request("exchange",{op="post",itemId=it.id,price=amount})
        end
    end)
    local total=money(menus.pack.actions)
    local nav=row(auction)
    button(nav,"Public",function() browse(0,false) end)
    button(nav,"My listings",function() browse(0,true) end)
    local function go(delta)
        local _,page,mine=ledger()
        browse(page+delta,mine)
    end
    button(nav,"Refresh",function() go(0) end)
    local prev=button(nav,"‹",function() go(-1) end)
    local current=text(nav,"")
    local nextPage=button(nav,"›",function() go(1) end)
    local empty=text(auction,"")
    local partner=menus.heading(trade,"",22)
    local invitation=text(trade,"Waiting for a reply…")
    local deal=ui.node(trade,{flexDirection="column",gap=px(7)})
    menus.heading(deal,"Their offer")
    local asking=money(deal)
    local theirs=text(deal,"")
    menus.heading(deal,"Your offer")
    local paid=money(deal)
    local ours=text(deal,"")
    local amounts=row(deal)
    local payment=numeric(amounts,"Copper")
    local function act(op)
        local it=menus.selected()
        request("exchange",{op=op,amount=tonumber(payment.text) or 0,itemId=it and it.id,version=view.data.version})
    end
    button(amounts,"Set",function() act("amount") end)
    local offer=button(deal,"Add / remove selection",function() act("item") end)
    local status=text(deal,"")
    local confirm,confirmText=button(deal,"Confirm trade",function() act("confirm") end)
    local accept=button(trade,"Accept trade",function() act("accept") end)
    button(trade,"Cancel trade",function() act("cancel") end)
    hook.Add("MenuChanged","Market.open",function(name)
        if name=="inventory" then show(pack) price.text,payment.text="","" end
        review,salvage=nil,false
    end)
    local previousItem
    hook.Add("Present","Market.sync",function()
        local d=view.data
        if view.menu=="workshop" then
            local inn=d.station=="inn"
            workshop.title.text=inn and "The inn" or "Forge"
            workshop.tabs.visible=not inn
            breaking.visible=not inn
            if inn then salvage=false end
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
            entries(workshop.content,list,recipes,function(r)
                local key=tostring(salvage)..r.id
                if salvage then
                    local protected=r.id=="sword" and (counts.sword or 0)<=1
                    return r.label.." ×"..available(r).."     Yield   1 "..r.yieldKind,key,
                        protected and "Protected" or review==r.id and "Confirm" or "Salvage",protected or pending
                end
                local function cost(id,n)
                    return id.." "..(counts[id] or 0).."/"..n
                end
                local detail=cost(r.material,r.amount)
                if r.secondary then detail=detail.."   ·   "..cost(r.secondary,r.extra) end
                local ready=(counts[r.material] or 0)>=r.amount and (not r.secondary or (counts[r.secondary] or 0)>=r.extra)
                return r.label.."     "..detail,key,inn and "Cook" or "Craft",not ready or pending
            end,function(r)
                if salvage and review~=r.id then review=r.id return end
                review=nil
                request("make",{id=r.id,salvage=salvage})
            end)
        elseif view.menu=="inventory" then
            local s=view.saved
            purse((s.gold or 0)*10000+(s.silver or 0)*100+(s.copper or 0))
            local records,p,mine,pending=ledger()
            local item=menus.selected()
            local selected=item and item.id
            if previousItem~=selected then
                previousItem,review=selected,nil
                price.text=""
            end
            local trading=d.peer~=nil
            if trading and not pack.visible then show(pack) end
            for _,tab in ipairs(switches) do
                tab.visible,tab.enabled=not trading,not pending
            end
            trade.visible=trading
            menus.pack.root.width=px(trading and 1182 or 922)
            listing.visible=not trading and item~=nil and (item.slot=="pack" or item.slot=="pockets")
            if not listing.visible then total(nil) else
                post.enabled=not pending
                postText.text=review==item.id and "Confirm listing" or "List item"
                post.label=postText.text
                total(review==item.id and tonumber(price.text) or nil)
            end
            if contracts.visible then
                for i,q in ipairs(shared.contracts) do
                    local job,count=quests[i],s[q.key] or 0
                    job.meter.value=count
                    job.count.text=count.." / "..q.goal
                    job.button.enabled=not pending and count<q.goal
                    job.caption.text=count>=q.goal and "Complete" or s["track_"..q.key]==false and "Track" or "Untrack"
                    job.button.label=job.caption.text
                end
            elseif auction.visible then
                nav.enabled=not pending
                prev.enabled,nextPage.enabled=p>0,records~=nil and #records>0
                current.text="Page "..(p+1)
                empty.visible=not records or #records==0
                empty.text=records and "No listings here." or pending and "Reading the ledger…" or "Refresh to see the latest listings."
                entries(auction,records or {},offers,function(r)
                    local op=r.sold and "collect" or r.mine and "reclaim" or "buy"
                    local data=view.attachments[r.kind]
                    return data and data.name or r.kind,op..":"..r.id..":"..r.price,review==r.id and "Confirm" or op,pending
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
                    theirs.text,ours.text=table.concat(incoming,"\n"),table.concat(outgoing,"\n")
                    offer.enabled=item~=nil
                    status.text=d.accepted and "Partner confirmed" or "Awaiting partner"
                    confirm.enabled=not d.confirmed
                    confirmText.text=d.confirmed and "Confirmed" or "Confirm trade"
                end
            end
        end
    end)
end
shared.buildMarket = build
