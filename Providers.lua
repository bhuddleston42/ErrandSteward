local _, E = ...
E.waiting={}
local function itemName(id)
    local get = C_Item and C_Item.GetItemInfo or GetItemInfo
    local name = get and get(id)
    if not name and not E.waiting[id] and C_Item and C_Item.RequestLoadItemDataByID then
        E.waiting[id]=true
        C_Item.RequestLoadItemDataByID(id)
    end
    return name or ("Item "..id)
end

E.ItemName=itemName
local mana = {MAGE=true, PRIEST=true, DRUID=true, SHAMAN=true, WARLOCK=true, PALADIN=true, HUNTER=true}
local function usable(d)
    local _, _, class = UnitClass("player")
    if not d or d.areas or d.firstAid or (d.level or 1)>UnitLevel("player") then return false end
    return not d.classes or (class and bit.band(d.classes,2^(class-1))~=0)
end

local function inventory()
    local stock, totals, slots = {}, {food=0,drink=0}, {}
    for bag=0,NUM_BAG_SLOTS or 4 do
        for slot=1,(C_Container.GetContainerNumSlots(bag) or 0) do
            local info=C_Container.GetContainerItemInfo(bag,slot)
            if info and info.itemID and info.stackCount then
                local id,n=info.itemID,info.stackCount
                stock[id]=(stock[id] or 0)+n
                slots[#slots+1]={bag,slot,id,info.hyperlink,n}
                local d=E.items[id]
                if usable(d) then
                    for kind in pairs(totals) do if d[kind] then totals[kind]=totals[kind]+n end end
                end
            end
        end
    end
    return stock,totals,slots
end

local lines={["First Aid"]=129,Blacksmithing=164,Leatherworking=165,Alchemy=171,Herbalism=182,
    Cooking=185,Smelting=186,Mining=186,Tailoring=197,Engineering=202,Enchanting=333,Fishing=356,Skinning=393}
local function training(out,city)
    local trainers=E.cityTrainers[city]
    if not trainers or not GetProfessions or not GetProfessionInfo then return end
    for _,index in pairs({GetProfessions()}) do
        local name,_,rank,cap,_,_,reported=GetProfessionInfo(index)
        local line=lines[name] or reported
        if line==2942 then line=129 end
        local trainer=trainers[line] and trainers[line][cap]
        local level=trainer and E.trainerLevels[line][cap]
        if level and rank and rank>=cap-25 and rank<=cap and UnitLevel("player")>=level then
            out("skill"..line,"trainer","Train "..name.."  ·  "..rank.."/"..cap,trainer,trainer)
        end
    end
end

-- Only use current character bank observations. Consume each recorded unit once.
local function bankStock()
    if E.bankOpen then
        local count=C_Item and C_Item.GetItemCount or GetItemCount
        if count then
            -- A lazy table avoids a full bank scan. Allocations write back the remainder.
            return setmetatable({}, {__index=function(t,id)
                local total,bags=count(id,true,false,false),count(id,false,false,false)
                if not total or not bags then return nil end
                local n=math.max(0,total-bags)
                t[id]=n
                return n
            end})
        end
    end
    local a=AltSteward
    if not (a and a.db and a.Characters and a.Inventory) then return end
    for _,char in ipairs(a.Characters()) do
        if char.guid==UnitGUID("player") then
            local bank=a.Inventory(char,"bank")
            if not bank or not bank.at or not bank.items then return end
            local stock={}
            for _,s in ipairs(bank.items) do
                if s.id and s.count then stock[s.id]=(stock[s.id] or 0)+s.count end
            end
            return stock
        end
    end
end

local function bankLabel()
    return E.bankOpen and "In bank" or "Last bank count"
end
local function orders(out,bank,covered)
    local api=MailStewardOrderAPI
    if not (api and api.OpenOrders) then return end
    for _,r in ipairs(api.OpenOrders()) do
        if r.fulfiller and not r.mine then
            local id,name=r.itemID,r.name or itemName(r.itemID)
            local who=r.requester or "the requester"
            covered[id]=true
            local send=(r.carried or 0)+(r.staged or 0)
            if send>0 then
                out("send"..r.id,"mailbox","Mail "..send.." × "..name.." to "..who,"Mail Steward order")
            end
            local need=r.withdraw or 0
            if need>0 then
                local take=math.min(need,bank and bank[id] or 0)
                if take>0 then
                    bank[id]=bank[id]-take
                    out("bank"..r.id,"bank","Withdraw "..take.." × "..name,"For "..who.." · "..bankLabel())
                elseif not bank and r.kind~="craft" then
                    out("check"..r.id,"bank","Check bank for "..need.." × "..name,"For "..who.." · Stock unknown")
                end
                if bank and need>take and r.kind=="shopping" then
                    out("shop"..r.id,"auction","Look for "..(need-take).." × "..name,"Shopping order for "..who)
                end
            end
        end
    end
end

-- Explicit orders and shopping targets take priority. An outgoing review
-- owns only the matching stacks, even when other copies share the item ID.
local function outgoing(out,slots,covered,routed)
    local api=MailStewardOrderAPI
    if not (api and api.OutgoingSuggestions) then return end
    local suggestions=api.OutgoingSuggestions()
    if type(suggestions)~="table" then return end
    local bySlot,groups={},{}
    local me=UnitName("player"):lower()
    for _,s in ipairs(slots) do bySlot[s[1]..":"..s[2]]=s end
    for _,r in ipairs(suggestions) do
        local s=bySlot[tostring(r.bag)..":"..tostring(r.slot)]
        local who=type(r.recipient)=="string" and r.recipient:match("^%s*(.-)%s*$")
        if s and not routed[s] and not covered[s[3]] and r.itemID==s[3] and r.count==s[5]
            and (not r.link or r.link==s[4]) and who and who~="" and who:lower()~=me then
            local key=who:lower()
            local group=groups[key] or {who=who,items={}}
            groups[key],routed[s]=group,true
            local item=r.count.." × "..itemName(r.itemID)
            group.items[#group.items+1]=item..(r.reason and " · "..r.reason or "")
            group.single=item
        end
    end
    for key,group in pairs(groups) do
        local n=#group.items
        local what=n==1 and group.single or (n.." stacks")
        local row=out("outgoing:"..key,"mailbox","Mail "..what.." to "..group.who,"Mail Steward")
        row.items=group.items
    end
end

-- Compare the decisions the checklist and outgoing review consume. A bag
-- scan can finish without changing any of them. Fresh tables alone do not
-- mean that mail needs to be valued again.
local lastSlots
local function decisionKey(row)
    if not row then return "" end
    local first=row.allocations and row.allocations[1]
    local to=row.altEquipmentUpgrade or row.altBagUpgrade or row.altRecipe or row.altMaterial
        or (first and first.claim and first.claim.recipient)
    if type(to)~="table" then to=nil end
    return table.concat({row.verdict or "",row.reason or "",row.split and 1 or 0,
        row.ignored and 1 or 0,row.altMailExcluded and 1 or 0,row.vendor or "",
        row.auctionNet or "",row.auctionGain or "",to and to.name or "",
        to and to.count or "",to and to.slotName or "",row.item and row.item.name or ""},"\031")
end
function E.AdviceChanged()
    if not (E.options.bags or E.options.mail) then return false end
    local b=BagSteward
    if not lastSlots or not (b and b.Decision) then return true end
    for _,s in ipairs(lastSlots) do
        if s.advice~=decisionKey(b.Decision(unpack(s,1,5))) then return true end
    end
    return false
end

local function advice(out,slots,covered,status,routed)
    local b=BagSteward
    if not (b and b.Decision) then return end
    local groups={}
    -- Older companions expose only Bag Steward's advice. With Mail Steward's
    -- review available, honor skipped recipients and unchecked stacks.
    local fallback=E.options.mail and not (MailStewardOrderAPI and MailStewardOrderAPI.OutgoingSuggestions)
    for _,s in ipairs(slots) do
        local row=not routed[s] and b.Decision(unpack(s,1,5))
        if row and not row.split and not row.ignored and not row.altMailExcluded and not covered[s[3]] then
            local v=row.verdict
            if v=="Send to alt" and fallback then
                local first=row.allocations and row.allocations[1]
                local recipient=(b.AltUpgrade and b.AltUpgrade(row)) or (first and first.claim and first.claim.recipient)
                local who=type(recipient)=="table" and recipient.name
                local name=row.item and row.item.name or itemName(s[3])
                out("alt"..s[1].."-"..s[2],"mailbox","Mail "..s[5].." × "..name..(who and " to "..who or ""),
                    row.reason or "Bag Steward suggestion")
            elseif v=="Vendor" or v=="AH" or v=="Bank" then
                local list=groups[v] or {}
                groups[v]=list
                list[#list+1]=(row.item and row.item.name or itemName(s[3])).." × "..s[5]
            end
        end
    end
    for v,list in pairs(groups) do
        local service=({AH="auction",Bank="bank",Vendor="vendor"})[v]
        local verb=({AH="Auction",Bank="Bank",Vendor="Sell"})[v]
        if v=="Bank" and fallback and status and status.bankName and status.bankGUID and status.bankGUID~=UnitGUID("player") then
            service,verb="mailbox","Mail to "..status.bankName.." ·"
        end
        local row=out("review"..v,service,verb.." "..#list..(#list==1 and " stack" or " stacks"),"Bag Steward")
        row.items=list
    end
end

local function materials(want)
    local api=ProfessionStewardAPI
    if not (api and api.GetMaterialDemand) then return end
    local report=api.GetMaterialDemand(UnitGUID("player"))
    for _,project in pairs(report and report.projects or {}) do
        local stage=not project.unavailable and project.stages and project.stages[1]
        if stage and not stage.partial then
            for id,m in pairs(stage.materials) do
                if m.need and m.need>0 then
                    local line=want[id] or {n=0}
                    line.n=line.n+m.need
                    local reason=project.name or stage.recipe or "Crafting"
                    if stage.to and stage.recipe then
                        reason=reason:gsub(" training$","").." · "..stage.recipe
                        line.estimate=true
                    end
                    line.why=line.why and "Current projects" or reason
                    want[id]=line
                end
            end
        end
    end
end

-- A Kit macro can suggest which item to buy, never how many are in the bags.
local function kitChoice(kind,stock)
    if not (GetMacroIndexByName and GetMacroInfo) then return end
    local index=GetMacroIndexByName(kind=="food" and "Kit Food" or "Kit Drink")
    if not index or index<=0 then return end
    local _,_,body=GetMacroInfo(index)
    if not body or not body:find("^#showtooltip\n# Macro Steward\n") then return end
    for id in body:gmatch("item:(%d+)") do
        id=tonumber(id)
        local d=E.items[id]
        if stock[id] and usable(d) and d[kind] and not d.conjured and E.Sold(id) then return id end
    end
end

local function supplies(out,stock,totals,skip)
    local class=select(2,UnitClass("player"))
    for _,kind in ipairs({"food","drink"}) do
        if not skip[kind] and totals[kind]<E.options.minimum and (kind=="food" or mana[class]) then
            local id=kitChoice(kind,stock)
            local label=id and (" · Kit pick "..itemName(id)) or ""
            out(kind,"inn","Restock "..kind.."  ·  "..totals[kind].." left",
                "Usable "..kind.." in bags"..label,id and tostring(id))
        end
    end
end

function E.Collect(city)
    local rows,stock,totals,slots={},inventory()
    local want,covered,skip={},{},{}
    local function out(key,service,text,detail,query,manual)
        rows[#rows+1]={key=key,service=service,text=text,detail=detail,query=query or service,manual=manual}
        return rows[#rows]
    end
    local function collect(fn,...)
        local ok,err=pcall(fn,...)
        if not ok then E.Warn(fn,err) end
    end
    local opt=E.options
    if opt.repair then
        local low=100
        for i=1,18 do
            local current,max=GetInventoryItemDurability(i)
            if current and max and max>0 then low=math.min(low,math.floor(current*100/max)) end
        end
        if low<=opt.threshold then out("repair","repair","Repair equipment  ·  "..low.."%","Lowest equipped durability") end
    end
    if opt.training then collect(training,out,city) end
    if opt.mail and HasNewMail and HasNewMail() then out("mail","mailbox","Pick up mail","New mail waiting") end
    local bank,status
    if opt.orders and MailStewardOrderAPI and MailStewardOrderAPI.MaterialStatus then
        local ok,v=pcall(MailStewardOrderAPI.MaterialStatus)
        if ok and type(v)=="table" and v.requesterGUID==UnitGUID("player") then status=v end
    end
    if opt.orders or opt.projects or #E.db.notes>0 then
        local ok,values=pcall(bankStock)
        if ok then bank=values else E.Warn(bankStock,values) end
    end
    if opt.orders then collect(orders,out,bank,covered) end
    if opt.projects then collect(materials,want) end
    for _,r in ipairs(E.db.notes) do
        if r.item then
            local line=want[r.item] or {n=0}
            if r.n>=line.n then line.estimate=nil end
            line.n=math.max(line.n,r.n)
            line.note=r.id
            line.why=line.why or "Your shopping list"
            want[r.item]=line
            local d=E.items[r.item]
            if d and d.food then skip.food=true end
            if d and d.drink then skip.drink=true end
        else
            out("note"..r.id,r.service,r.text,"Your reminder",nil,r.id)
        end
    end
    for id,line in pairs(want) do
        local pending=not line.note and status and status.outstanding and status.outstanding[id] or 0
        local need=line.n-(stock[id] or 0)-pending
        covered[id]=true
        if need>0 then
            local amount=math.min(need,bank and bank[id] or 0)
            if amount>0 then
                out("withdraw"..id,"bank","Withdraw "..amount.." × "..itemName(id),line.why.." · "..bankLabel())
            end
            if need>amount then
                local sold=E.Sold(id)
                local qty=(line.estimate and "~" or "")..(need-amount)
                local row=out("item"..id,"vendor",(sold and "Buy " or "Find ")..qty.." × "..itemName(id),
                    line.why,tostring(id),line.note)
                row.shopping=true
                row.stock=(stock[id] or 0).." in bags"
                row.estimate=line.estimate
            end
        end
    end
    if opt.supplies then collect(supplies,out,stock,totals,skip) end
    lastSlots=nil
    if (opt.bags or opt.mail) and BagSteward and BagSteward.Decision then
        for _,s in ipairs(slots) do
            s.advice=decisionKey(BagSteward.Decision(unpack(s,1,5)))
        end
        lastSlots=slots
    end
    local routed={}
    if opt.mail then collect(outgoing,out,slots,covered,routed) end
    if opt.bags then collect(advice,out,slots,covered,status,routed) end
    return rows
end
