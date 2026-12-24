local _, E=...
E.services={"vendor","mailbox","bank","auction","repair","inn","trainer"}
E.names={vendor="Vendor",mailbox="Mailbox",bank="Bank",auction="Auction house",repair="Repairs",inn="Inn",trainer="Trainer"}
local faction={[1453]="Alliance",[1454]="Horde",[1455]="Alliance",[1456]="Horde",[1457]="Alliance",[1458]="Horde"}
-- English subzones are a fallback outside the capital maps. Rest areas and
-- observed service coordinates also work on localized clients.
local towns={}
local function settlements(side,list)
    for name in list:gmatch("[^;]+") do towns[name]=side end
end
settlements("Alliance","Goldshire;Westbrook Garrison;Lakeshire;Sentinel Hill;Darkshire;Menethil Harbor;Thelsamar;Kharanos;Southshore;Refuge Pointe;Aerie Peak;Auberdine;Dolanaar;Astranaar;Nijel's Point;Feathermoon Stronghold;Theramore Isle;Chillwind Camp;Nethergarde Keep")
settlements("Horde","Razor Hill;Sen'jin Village;Bloodhoof Village;Brill;The Sepulcher;Tarren Mill;Hammerfall;Revantusk Village;The Crossroads;Camp Taurajo;Sun Rock Retreat;Splintertree Post;Zoram'gar Outpost;Shadowprey Village;Camp Mojache;Freewind Post;Grom'gol Base Camp;Stonard;Kargath;The Bulwark")
settlements("Both","Booty Bay;Ratchet;Everlook;Gadgetzan;Light's Hope Chapel;Cenarion Hold;Marshal's Refuge;Thorium Point;Nighthaven")
local auctionTowns={["Booty Bay"]=true,Everlook=true,Gadgetzan=true}
local function valid(p)
    return p and type(p.map)=="number" and p.map>0 and type(p.x)=="number" and type(p.y)=="number"
        and p.x>=0 and p.y>=0 and p.x<=1 and p.y<=1 and p.x+p.y>0
end
E.Valid=valid

function E.Here()
    local map=C_Map.GetBestMapForUnit("player")
    local pos=map and C_Map.GetPlayerMapPosition(map,"player")
    local here={map=map}
    if pos then here.x,here.y=pos:GetXY() end
    local area,side=GetSubZoneText(),UnitFactionGroup("player")
    if faction[map]==side and side then
        here.city=map
        here.town=GetZoneText()
        here.ah=true
    elseif not faction[map] then
        if towns[area]=="Both" or (side and towns[area]==side) then
            here.town,here.ah=area,auctionTowns[area]
        elseif IsResting() and not IsInInstance() then
            here.town=area~="" and area or GetZoneText()
        end
    end
    if valid(here) and C_Map.GetMapWorldSize then here.w,here.h=C_Map.GetMapWorldSize(map) end
    return here
end

local function world(p)
    if p.wx then return true end
    if not (C_Map.GetWorldPosFromMapPos and CreateVector2D) then return end
    local i,v=C_Map.GetWorldPosFromMapPos(p.map,CreateVector2D(p.x,p.y))
    if i and v then p.instance=i; p.wx,p.wy=v:GetXY(); return true end
end

function E.Distance(a,b)
    if not valid(a) or not valid(b) then return end
    if a.map==b.map and a.w and a.h and a.w>0 and a.h>0 then
        return math.sqrt(((a.x-b.x)*a.w)^2+((a.y-b.y)*a.h)^2)
    elseif world(a) and world(b) and a.instance==b.instance then
        return math.sqrt((a.wx-b.wx)^2+(a.wy-b.wy)^2)
    end
end

-- Remember the player's interaction point, never a moving merchant out in the field.
local cache={}
function E.Remember(service,here)
    if not valid(here) or IsInInstance() then return end
    if service=="vendor" and (not here.town or UnitIsPlayer("npc")) then return end
    local saved=E.db.places
    local name=service=="vendor" and UnitName("npc") or E.names[service]
    local key=service..":"..here.map..":"..(name or "")..":"..math.floor(here.x*100)..":"..math.floor(here.y*100)
    local p={map=here.map,x=here.x,y=here.y,name=name or E.names[service],service=service,at=time()}
    if service=="vendor" then
        p.repair=CanMerchantRepair()
        p.items={}
        for i=1,GetMerchantNumItems() do
            local id=GetMerchantItemID and GetMerchantItemID(i)
            if not id and GetMerchantItemLink then id=tonumber((GetMerchantItemLink(i) or ""):match("item:(%d+)")) end
            if id then p.items[id]=true end
        end
        if not next(p.items) and saved[key] then p.items=saved[key].items end
    end
    local count,old=0,nil
    for k,v in pairs(saved) do
        local d=E.Distance(here,v)
        if service==v.service and v.name==p.name and d and d<12 then saved[k]=nil
        else
            count=count+1
            if not old or saved[old].at>v.at then old=k end
        end
    end
    if count>=160 then saved[old]=nil end
    saved[key]=p
    cache={}
end

-- Coarse landmarks for a first visit without a location database.
-- Columns are repair/vendor, inn, bank, auction house, mailbox, sewing supplies.
local landmarks={
    [1453]={6468,6075,6481,6172,6276,5382},
    [1454]={4868,5468,5069,5663,5170,6351},
    [1455]={3666,1851,3558,2472,3365,4328},
    [1456]={4162,4665,4859,4052,4559,4445},
    [1457]={5946,6716,3942,5652,4242,6522},
    [1458]={6142,6838,6643,6852,6838,7130},
}
local column={vendor=1,repair=1,inn=2,bank=3,auction=4,mailbox=5,["2320"]=6,["2321"]=6}
local function landmark(query,map)
    local t=E.trainerPoints[query]
    if t and t[1]==map then return {map=map,x=t[2]/100,y=t[3]/100,name=query,approx=true} end
    local pair=landmarks[map] and landmarks[map][column[query]]
    if pair then
        return {map=map,x=math.floor(pair/100)/100,y=pair%100/100,
            name=E.names[query] or "Tailoring supplies",approx=true}
    end
end

local function lookup(query)
    local cached=cache[query]
    if cached and cached.untilTime>GetTime() then return cached.points end
    local g=type(ForeverGuide)=="table" and ForeverGuide or E
    local mail=query=="mailbox"
    local fn=mail and (g.FindMailboxes or E.FindMailboxes) or g.FindVendorLocations or E.FindVendorLocations
    local ok,list,why,pending=pcall(fn,query)
    local points={}
    if ok and type(list)=="table" then
        for _,p in ipairs(list or {}) do
            if valid(p) and (not tonumber(query) or p.item) then
                points[#points+1]={map=p.map,x=p.x,y=p.y,name=mail and "Mailbox" or p.name}
            end
        end
    elseif not ok then E.Warn(fn,list) end
    for _,p in pairs(E.db.places) do
        if query==p.service or (query=="repair" and p.repair) or (p.items and p.items[tonumber(query)]) then
            points[#points+1]={map=p.map,x=p.x,y=p.y,name=p.name,learned=true}
        end
    end
    points.byMap={}
    for _,p in ipairs(points) do
        local byMap=points.byMap[p.map] or {}
        byMap[#byMap+1]=p
        points.byMap[p.map]=byMap
    end
    cache[query]={points=points,untilTime=GetTime()+(pending and 1 or why and 30 or 300)}
    if pending then E.pending=true end
    return points
end

-- Reuse results between movements. Only query items that actually have a shortfall.
function E.Sold(id)
    return column[tostring(id)]~=nil or #lookup(tostring(id))>0
end

local function nearest(here,list,anyMap)
    local best,dist
    for _,p in ipairs(list.byMap[here.map] or {}) do
        local d=E.Distance(here,p)
        if d and (not dist or d<dist) then best,dist=p,d end
    end
    -- A local search runs every second. Cross-map conversion is only needed
    -- for the full list or outdoors, where towns can straddle a map edge.
    if not best and valid(here) and (anyMap or not here.city) then
        for _,p in ipairs(list) do
            if p.map~=here.map then
                local d=E.Distance(here,p)
                if d and (not dist or d<dist) then best,dist=p,d end
            end
        end
    end
    return best,dist
end

function E.Plan(all,here,goal,showAll)
    local rows={}
    for _,r in ipairs(all) do
        local list=lookup(r.query)
        local p,d=nearest(here,list,showAll)
        if not p or (here.city and p.map~=here.city) then
            local fallback=landmark(r.query,here.city)
            if fallback then p,d=fallback,E.Distance(here,fallback) end
        end
        local close=d and d<=80
        local localStop=close or (here.town and ((here.city and p and p.map==here.city)
            or (d and d<=220) or (not p and (r.service~="auction" or here.ah) and (r.service~="bank" or here.city))))
        if not p and tonumber(r.query) and not r.manual and r.service=="vendor" then localStop=false end
        local nearGoal
        if goal and not localStop then
            local atGoal,away=nearest(goal,list)
            if (not atGoal or atGoal.map~=goal.map) and faction[goal.map]==UnitFactionGroup("player") then
                local fallback=landmark(r.query,goal.map)
                if fallback then atGoal,away=fallback,E.Distance(goal,fallback) end
            end
            if away and away<=100 then p,d=atGoal,E.Distance(here,atGoal); nearGoal=true end
        end
        if localStop or showAll or nearGoal then
            r.place,r.distance,r.nearGoal=p,d,nearGoal
            r.priority=close and 1 or localStop and 2 or nearGoal and 3 or 4
            rows[#rows+1]=r
        end
    end
    table.sort(rows,function(a,b)
        if a.priority~=b.priority then return a.priority<b.priority end
        if a.distance~=b.distance then return (a.distance or math.huge)<(b.distance or math.huge) end
        return a.key<b.key
    end)
    return rows
end
