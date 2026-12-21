-- Workshop, quests, trade and auction share the satchel's request sequence.
local px = ui.px
local function build(menus,request,ledger)
    local button, text, row = menus.button, menus.text, menus.row
    local workshop = menus.section("workshop","WORKSHOP")
    menus.workshop = workshop
    shared.workshop = workshop.root
    local salvage, review = false,nil
    button(workshop.tabs,"Craft",function() salvage=false review=nil end)
    local breaking = button(workshop.tabs,"Salvage",function() salvage=true review=nil end)
    local function entries(parent,items,rows,describe,press)
        for i,it in ipairs(items) do
            local r=rows[i]
            if not r then
                local b,c=button(parent,"",nil)
                r={b=b,c=c}
                rows[i]=r
            end
            local title,key=describe(it)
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
        return ui.scroll(menus.pack.root,{height=px(250),gap=px(5),flexDirection="column",visible=false})
    end
    local contracts,trade,auction=page(),page(),page()
    local function show(target)
        for _,p in ipairs({pack,contracts,trade,auction}) do p.visible=p==target end
    end
    local function browse(page,mine)
        request("exchange",{op="browse",page=math.max(0,page),mine=mine})
    end
    button(tabs,"Gear",function() show(pack) end)
    button(tabs,"Quests",function() show(contracts) end)
    button(tabs,"Trade",function() show(trade) end)
    button(tabs,"Market",function() show(auction) browse(0,false) end)
    local function numeric(parent,label)
        text(parent,label)
        local field=ui.field(parent,{text="0",width=px(102),height=px(30),label=label,padding=px(5),fontSize=16,
            backgroundColor="#100e0c",overflow="hidden"})
        field.onChange=function(value)
            if #value>10 or (value~="" and not tonumber(value)) then field.text="0" end
        end
        return field
    end
    local market=row(auction)
    local price=numeric(market,"Copper")
    button(market,"Post selected",function()
        local it=menus.selected()
        if it then request("exchange",{op="post",itemId=it.id,price=tonumber(price.text)}) end
    end)
    button(market,"My listings",function() browse(0,true) end)
    button(market,"All",function() browse(0,false) end)
    local nav=row(auction)
    local current=text(nav,"")
    for _,a in ipairs({{"Back",-1},{"Refresh",0},{"Next",1}}) do
        button(nav,a[1],function()
            local _,page,mine=ledger()
            browse(page+a[2],mine)
        end)
    end
    local info=text(trade,"")
    local amounts=row(trade)
    local payment=numeric(amounts,"Offer in copper")
    local actions=row(trade)
    local function act(op)
        local it=menus.selected()
        request("exchange",{op=op,amount=tonumber(payment.text),itemId=it and it.id,version=view.data.version})
    end
    button(amounts,"Set",function() act("amount") end)
    button(amounts,"Offer selected",function() act("item") end)
    local accept=button(actions,"Accept invitation",function() act("accept") end)
    local confirm=button(actions,"Confirm trade",function() act("confirm") end)
    button(actions,"Cancel trade",function() act("cancel") end)
    hook.Add("MenuChanged","Market.open",function(name)
        if name=="inventory" then show(view.data.peer and trade or pack) end
        review,salvage=nil,false
    end)
    hook.Add("Present","Market.sync",function()
        local d=view.data
        if view.menu=="workshop" then
            local inn=d.station=="inn"
            breaking.visible=not inn
            if inn then salvage=false end
            local list=inn and shared.kitchen or salvage and shared.salvage or shared.forge
            entries(workshop.content,list,recipes,function(r)
                local cost=salvage and ("Yield  "..r.yieldKind) or (r.amount.." "..r.material..(r.secondary and " + "..r.extra.." "..r.secondary or ""))
                return (review==r.id and "Confirm salvage   " or "")..r.label.."     /     "..cost,tostring(salvage)..r.id
            end,function(r)
                if salvage and review~=r.id then review=r.id return end
                review=nil
                request("make",{id=r.id,salvage=salvage})
            end)
        elseif view.menu=="inventory" then
            if contracts.visible then
                entries(contracts,shared.contracts,quests,function(q)
                    local action=view.saved["track_"..q.key]==false and "Track" or "Untrack"
                    return action.."   "..q.title.."    "..(view.saved[q.key] or 0).."/"..q.goal.."    "..q.reward.." copper",q.key
                end,function(q) request("track",{key=q.key}) end)
            elseif auction.visible then
                local records,p,mine=ledger()
                current.text=(mine and "My listings" or "Market").."    Page "..(p+1)
                entries(auction,records,offers,function(r)
                    local op=r.sold and "collect" or r.mine and "reclaim" or "buy"
                    return op.."   "..r.kind.."    "..r.price.." copper",op..":"..r.id..":"..r.price
                end,function(r)
                    request("exchange",{op=r.sold and "collect" or r.mine and "reclaim" or "buy",record=r.id,kind=r.kind,price=r.price})
                end)
            elseif trade.visible then
                amounts.visible=d.active==true
                actions.visible=d.peer~=nil
                accept.visible=d.incoming==true and not d.active
                confirm.visible=d.active==true and not d.confirmed
                local theirs,ours={},{}
                for i=1,6 do
                    if d["kind"..i] then table.insert(theirs,d["kind"..i]) end
                    for _,it in ipairs(view.storage and view.storage.entries or {}) do
                        if d["item"..i]==it.id then table.insert(ours,it.kind) end
                    end
                end
                info.text=not d.peer and "Approach a player and press F to trade." or (d.partner or "Trade")..
                    "\nTheir offer   "..(d.asking or 0).." copper   "..table.concat(theirs,", ")..
                    "\nYour offer   "..(d.payment or 0).." copper   "..table.concat(ours,", ")..
                    "\n"..(d.accepted and "Partner confirmed" or "Awaiting partner")..(d.confirmed and "    /    Confirmed" or "")
            end
        end
    end)
end
shared.buildMarket = build
