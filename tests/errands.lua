-- Boot the shipped TOC with no addon dependencies. The fixture deliberately
-- has no catch-all for misspelled frame methods.
strmatch=string.match
local root=arg[1] or "."
local frames,api,timers={},{},{}
local function noop() end
for _,k in ipairs({"SetFrameStrata","SetClampedToScreen","SetPoint","ClearAllPoints","EnableMouse","SetMovable",
    "RegisterForDrag","StartMoving","StopMovingOrSizing","EnableMouseWheel","SetTextColor","SetWordWrap",
    "SetJustifyV","SetJustifyH","SetAllPoints","SetColorTexture","SetBackdrop","SetBackdropColor",
    "SetBackdropBorderColor","SetTexture","SetTexCoord","SetNumeric","SetAutoFocus","ClearFocus",
    "SetMaxLetters","RegisterForClicks","SetEnabled","SetFont"}) do api[k]=noop end
function api:SetTexture(v) self.texture=v end
function api:SetWordWrap(v) self.wrap=v end
function api:SetPoint(_,x,y) self.x,self.y=x,y end
function api:GetStringHeight()
    return 14*(self.wrap and math.max(1,math.ceil(#self:GetText()*6/self.w)) or 1)
end
function api:SetScript(k,f) self[k]=f end
function api:SetSize(w,h) self.w,self.h=w,h end
function api:SetWidth(w) self.w=w end
function api:SetHeight(h) self.h=h end
function api:SetText(t) self.text=t end
function api:GetText() return self.text or "" end
function api:Show() self.visible=true end
function api:Hide() self.visible=false end
function api:SetShown(on) self.visible=on end
function api:IsShown() return self.visible end
function api:RegisterEvent(name) self.events[name]=true end
function api:UnregisterEvent(name) self.events[name]=nil end
function api:CreateFontString() return CreateFrame("Text",nil,self) end
function api:CreateTexture() return CreateFrame("Texture",nil,self) end
function CreateFrame(kind,name,parent)
    local b=setmetatable({events={},parent=parent},{__index=api})
    frames[#frames+1]=b
    return b
end
local function event(name,arg)
    for _,f in ipairs(frames) do if f.events[name] then f:OnEvent(name,arg) end end
    local pending=timers
    timers={}
    for _,fn in ipairs(pending) do fn() end
end
local clock,map,x,y,area,side,combat,taxi,life,mail,cap=1234,1453,.55,.8,"","Alliance",false,false,35,true,75
local function tick()
    clock=clock+2
    for _,f in ipairs(frames) do if f.OnUpdate then f:OnUpdate(2) end end
end
function GetTime() return clock end
time=GetTime
function UnitClass() return "Priest","PRIEST",5 end
function UnitLevel() return 20 end
function UnitName(u) return u=="npc" and "Merchant" or "Player" end
function UnitGUID() return "player1" end
function UnitFactionGroup() return side end
function InCombatLockdown() return combat end
function UnitOnTaxi() return taxi end
function UnitIsPlayer() return false end
function IsLoggedIn() return false end
function IsInInstance() return false end
function UnitIsDeadOrGhost() return false end
function IsResting() return false end
function GetZoneText() return "Stormwind" end
function GetSubZoneText() return area end
function GetInventoryItemDurability(i) if i==4 then return life,100 end end
function HasNewMail() return mail end
function GetProfessions() return nil,nil,nil,3 end
function GetProfessionInfo() return "Cooking",1,54,cap,nil,nil,185 end
function GetMerchantNumItems() return 2 end
function GetMerchantItemID(i) return i==1 and 2321 or 2678 end
function CanMerchantRepair() return true end
C_Map={GetBestMapForUnit=function() return map end,
    GetPlayerMapPosition=function() return {GetXY=function() return x,y end} end,
    GetMapWorldSize=function() return 1000,1000 end,
    GetMapInfo=function() return {name="City"} end}
local stock={}
C_Container={GetContainerNumSlots=function(i) return i==0 and #stock or 0 end,
    GetContainerItemInfo=function(_,i) return stock[i] end}
C_Item={GetItemInfo=function(id) return id==2321 and "Fine Thread" or id==2678 and "Mild Spices" or "Cloth" end,
    GetItemCount=function(id)
        local n=0
        for _,s in ipairs(stock) do if s.itemID==id then n=n+s.stackCount end end
        return n
    end}
function securecallfunction(f,...) return f(...) end
GameTooltip={Hide=noop,SetOwner=noop,AddLine=noop,AddDoubleLine=noop,Show=noop}
UIParent=CreateFrame("Frame")
C_Timer={After=function(_,fn) timers[#timers+1]=fn end}
SlashCmdList,UISpecialFrames={},{}
Settings={RegisterCanvasLayoutCategory=function(p) return p end,RegisterAddOnCategory=function(p) Settings.panel=p end}
local E={}
for line in io.lines(root.."/ErrandSteward.toc") do
    local file=line:match("^([^#].-%.lua)")
    if file then assert(loadfile(root.."/"..file:gsub("\\","/")))("ErrandSteward",E) end
end
local calls=0
local function check(expr,msg) calls=calls+1; assert(expr,msg or tostring(calls)) end
local function row(key)
    for i,r in ipairs(E.rows) do if key==r.key then return r,i end end
end
E.Warn=function(_,err) error(err) end
event("ADDON_LOADED","ErrandSteward")
local decisionsChanged
if arg[2]=="burst" then
    BagSteward={OnDecisionsChanged=function(cb) decisionsChanged=cb end}
end
event("PLAYER_LOGIN")
event("PLAYER_ENTERING_WORLD")
if decisionsChanged then
    local reviews,who=0,"Tailor"
    stock={{itemID=2321,stackCount=7,hyperlink="link"}}
    BagSteward.Decision=function()
        return {verdict="Send to alt",altMaterial={name=who,count=7},item={name="Fine Thread"}}
    end
    MailStewardOrderAPI={OutgoingSuggestions=function()
        reviews=reviews+1
        return {{itemID=2321,bag=0,slot=1,count=7,recipient=who,link="link"}}
    end}
    E.Open("list")
    for i=1,42 do decisionsChanged(); event("noop"); tick() end
    check(reviews==1,"unchanged advice must not trigger outgoing reviews")
    who="Smith"
    decisionsChanged()
    tick()
    event("noop")
    check(reviews==2 and row("outgoing:smith") and not row("outgoing:tailor"),
        "recipient change is handled once even if movement precedes the timer")
    stock={}
    event("BAG_UPDATE_DELAYED")
    check(not row("outgoing:smith"),"departed stacks are removed")
    print("Idle scan burst and recipient changes passed",calls)
    return
end
local f=E.frame
check(f.visible and Settings.panel and E.broker)
check(row("repair").place.approx and row("mail") and row("skill185") and row("drink") and row("food"))
local _,i=row("repair")
f.list.rows[i]:OnClick("LeftButton")
check(E.route and E.route.kind=="Panel" and f.list.status.text:find("yd"))
life,mail,cap=100,false,150
stock={{itemID=117,stackCount=4},{itemID=159,stackCount=3}}
event("BAG_UPDATE_DELAYED")
check(#E.rows==0 and not E.route and not f.visible)
life=32
event("UPDATE_INVENTORY_DURABILITY")
check(f.visible)
E.Dismiss(); tick()
check(not f.visible)
map=1429; tick(); tick(); tick(); tick()
map=1453; tick()
check(f.visible)
combat=true; event("PLAYER_REGEN_DISABLED"); check(not f.visible)
combat=false; event("PLAYER_REGEN_ENABLED"); check(f.visible)
taxi=true; tick(); check(not f.visible); taxi=false
E.broker:OnClick("RightButton")
check(f.config.visible)
f.config.controls[1]:OnClick()
check(not E.options.auto)
f.config.controls[2]:OnClick()
check(E.options.arrow=="Zygor")
for _,b in ipairs(frames) do if b.parent==f.config and b.text=="Reset" then b:OnClick() end end
check(E.options.auto and E.options.arrow=="Auto")
E.Open("edit")
check(not E.Add(nil,"bad",10))
check(E.Add(nil,"|Hitem:2321:0|h[Fine Thread]|h",12))
check(E.Add(nil,"2321",12) and #E.db.notes==1)
E.Open("list")
check(row("item2321").text:find("Buy 12",1,true))
stock[3]={itemID=2321,stackCount=12}
event("BAG_UPDATE_DELAYED")
check(not row("item2321") and #E.db.notes==0)
for i=1,8 do E.Add("mailbox","Reminder "..i) end
f.list:OnMouseWheel(-1); check(E.offset==1)
local count=#E.db.notes
f.list.rows[2]:OnClick("RightButton")
check(#E.db.notes==count-1)
E.db.notes={}
map,side,area=1454,"Alliance",""; E.Dismiss(); tick()
check(not f.visible)
side="Horde"; event("ZONE_CHANGED_NEW_AREA"); check(f.visible)
map,area=1413,"The Crossroads"; event("MERCHANT_SHOW")
area=""; tick()
check(row("repair").priority==1 and row("repair").place.learned)
x=.75; tick(); check(not f.visible)
x=.55; tick(); check(f.visible)
print("Clean install, interaction and proximity passed",calls)

local r=row("repair")
local p={ArrowFrame={},SavedPointsLoaded=true}
local restores,removed,aborts=0,0,0
function p:SetWaypoint(m,a,b,data,show)
    check(m==map and a==x and b==y and show and not data.cleartype)
    self.DestinationWaypoint=data
    return data
end
function p:RemoveWaypoint(w,reason,keep)
    removed=removed+1
    if not keep then check(self.DestinationWaypoint==w); self.DestinationWaypoint=nil end
end
ZGV={Pointer=p,db={profile={pathfinding=true}},LibRover={Abort=function() aborts=aborts+1 end},
    ShowWaypoints=function() restores=restores+1 end}
f.list.rows[1]:OnClick("LeftButton")
check(E.route.kind=="Zygor" and p.DestinationWaypoint.findpath)
tick()
check(removed==1 and restores==1 and aborts==1 and not E.route and row("repair"))
E.Go(r); local replacement={}
p.DestinationWaypoint=replacement
E.Stop()
check(p.DestinationWaypoint==replacement and restores==1 and aborts==1)
E.Go(r); E.route.waypoint.errandToken=nil; E.Stop(); check(removed==2)
ZGV.db.profile.arrowshow=false; E.Go(r); check(E.route.kind=="Panel")
E.Stop(); ZGV=nil
local owner,goal
ShortestPathForever={API={Navigate=function(o) owner=o; return true end,
    Journey=function() return {goal=goal} end,Cancel=function(o) if o==owner then owner=nil end end}}
E.Go(r); check(owner=="Errand Steward"); owner="mine"; E.Stop(); check(owner=="mine")
goal={map=map,x=.55,y=.8}
x=.9; tick(); check(row("repair").nearGoal and f.visible)
goal=nil; tick(); check(not f.visible)
ShortestPathForever=nil
x=.55
local query
GuideStewardOwner="ForeverGuide"
SlashCmdList.DAYLIGHTGUIDEFIND=function(s) query=s end
E.Go({key="q",query="repair",service="repair",text="Never parse me"})
check(query=="repair")
GuideStewardOwner=nil; SlashCmdList.DAYLIGHTGUIDEFIND=nil
print("Arrow selection, arrival and route replacement passed",calls)

life=100; stock[3]=nil
local request={fulfiller=true,id=14,itemID=2592,name="Wool Cloth",requester="Tailor",withdraw=8,carried=3,kind="shopping"}
MailStewardOrderAPI={OpenOrders=function() return {request} end}
E.Open("list")
check(row("check14") and not row("bank14") and row("send14"))
AltSteward={db={},Characters=function() return {{guid="other"},{guid="player1"}} end,
    Inventory=function(c,key)
        check(c.guid=="player1" and key=="bank")
        return {at=10,items={{id=2592,count=5}}}
    end}
E.Refresh()
check(row("bank14").text:find("Withdraw 5") and row("shop14").text:find("3 ×"))
request.fulfiller=false; E.Refresh(); check(not row("send14") and not row("bank14"))
AltSteward,MailStewardOrderAPI=nil,nil
local project={name="Tailoring",stages={{materials={[2321]={need=12}}},{materials={[2321]={need=1000}}}}}
ProfessionStewardAPI={GetMaterialDemand=function() return {projects={one=project}} end}
E.Refresh()
check(row("item2321").text=="Buy 12 × Fine Thread")
stock[3]={itemID=2321,stackCount=7}; event("BAG_UPDATE_DELAYED")
check(row("item2321").text=="Buy 5 × Fine Thread")
local purchase=row("item2321")
project.name="First Aid training"
project.stages[1]={recipe="Simple Poultice",to=132,materials={[2678]={need=42}}}
E.Refresh()
local spices=row("item2678")
check(spices and spices.estimate and spices.text=="Buy ~42 × Mild Spices" and spices.detail=="First Aid · Simple Poultice")
project.stages[1]={materials={[2321]={need=12}}}
project.name="Tailoring"
project.unavailable=true; E.Refresh(); check(not row("item2321"))
ProfessionStewardAPI=nil
BagSteward={Decision=function(_,slot)
    return {verdict=({"AH","Vendor","Bank"})[slot],item={name="Goods"}}
end}
E.Refresh()
check(row("reviewAH") and row("reviewVendor") and row("reviewBank"))
local sale=row("reviewVendor")
check(sale.text=="Sell 1 stack" and sale.detail=="Bag Steward" and sale.items[1]:find("Goods ×"))
local previous,view,offset=E.rows,E.view,E.offset
E.rows,E.view,E.offset={purchase,sale},"list",0
E.Draw()
local a,b=E.frame.list.rows[1],E.frame.list.rows[2]
check(a.icon.texture and b.icon.texture and a.icon.texture~=b.icon.texture)
local tipLines={}
GameTooltip.AddLine=function(_,line) tipLines[line]=true end
b:OnEnter()
check(tipLines[sale.items[1]])
GameTooltip.AddLine=noop
local normalHeight=E.frame.h
local title,detail=purchase.text,purchase.detail
purchase.text,purchase.detail=string.rep("Long title ",7),string.rep("Long detail ",7)
E.Draw()
check(a.main.h>18 and a.detail.h>16 and E.frame.h>normalHeight)
check(-b.y>=-a.y+a.h and -E.frame.list.foot.y>=-b.y+b.h)
purchase.text,purchase.detail=title,detail
E.Draw()
check(E.frame.h==normalHeight)
local originalPlace=purchase.place
purchase.place=nil
E.Draw()
check(a.detail.text:find("No known seller"))
purchase.place=originalPlace
E.rows,E.view,E.offset=previous,view,offset
E.Draw()
project.unavailable=false
ProfessionStewardAPI={GetMaterialDemand=function() return {projects={project}} end}
MailStewardOrderAPI={OpenOrders=function() request.fulfiller=true; return {request} end}
E.Refresh()
check(row("item2321") and not row("reviewBank") and row("send14") and row("reviewAH"))
event("PLAYER_LOGOUT")
check(ErrandStewardProfilesDB.version==1)
print("Steward integrations and persistence passed",calls)

for city,lines in pairs(E.cityTrainers) do
    for _,caps in pairs(lines) do
        for _,name in pairs(caps) do
            local p=E.trainerPoints[name]
            check(p and p[1]==city and E.Valid({map=p[1],x=p[2]/100,y=p[3]/100}),name)
        end
    end
end
MailStewardOrderAPI.MaterialStatus=function() return {requesterGUID="player1",outstanding={[2321]=2}} end
E.Refresh()
check(row("item2321").text=="Buy 3 × Fine Thread")
local count=C_Item.GetItemCount
C_Item.GetItemCount=function(id,bank)
    local inBank=({[2321]=2,[2592]=8})[id] or 0
    return count(id)+(bank and inBank or 0)
end
event("BANKFRAME_OPENED")
check(row("bank14") and not row("shop14") and row("withdraw2321") and row("item2321").text=="Buy 1 × Fine Thread")
event("BANKFRAME_CLOSED")
C_Item.GetItemCount=count
check(row("check14") and row("item2321").text=="Buy 3 × Fine Thread")
BagSteward,ProfessionStewardAPI,MailStewardOrderAPI=nil,nil,nil
E.Open("edit")
GetCursorInfo=function() return "item",2321 end
local cleared
ClearCursor=function() cleared=true end
f.edit.input:OnReceiveDrag()
check(cleared and f.edit.input:GetText()=="2321" and f.edit.qty.visible)
f.edit.qty:SetText("24")
f.edit.input:OnEnterPressed()
check(#E.db.notes==1 and E.db.notes[1].n==24)
E.Remove(E.db.notes[1].id)
E.Open("list")
ShortestPathForeverDB={nearbyRead={key="faction=H",flags={VENDOR=1},
    npcs={[1]={name="Bread seller",flags=1,spawns={{1413,.57,.8}}}},
    items={[117]={name="Bread",vendors={1}}}}}
stock[1].stackCount=1
function GetMacroIndexByName(name) return name=="Kit Food" and 125 or 0 end
function GetMacroInfo() return "Kit Food",1,"#showtooltip\n# Macro Steward\n/use [nocombat,@player] item:117" end
E.Refresh()
check(row("food").query=="117" and row("food").place.name=="Bread seller")
ShortestPathForeverDB.nearbyRead.key="faction=A"
check(#E.FindVendorLocations("117")==0)
ShortestPathForeverDB=nil
ZGV={Pointer=p,db={profile={pathfinding=false}},ShowWaypoints=function() restores=restores+1 end}
p.DestinationWaypoint={m=map,x=x,y=y,type="way"}
check(E.Goal().map==map)
ShortestPathForever={API={Navigate=function(o) owner=o; return true end,Cancel=function() owner=nil end}}
GuideStewardOwner="ForeverGuide"
ForeverGuide={RoutingProvider=function() return "spf" end}
E.options.arrow="Zygor"
E.Go(r); check(E.route.kind=="Zygor" and not p.DestinationWaypoint.findpath)
E.Stop()
E.options.arrow="SPF"; E.Go(r); check(E.route.kind=="SPF")
E.Stop()
E.options.arrow="Panel"; E.Go(r); check(E.route.kind=="Panel" and not owner)
E.Stop()
E.options.arrow="Auto"; E.Go(r); check(E.route.kind=="SPF")
E.Stop()
ZGV,ShortestPathForever,GuideStewardOwner,ForeverGuide=nil,nil,nil,nil
print("Capital trainers, orders, drag and drop, Kit Food and multiple arrows passed",calls)

-- Drive an actual town list through arrivals, partial purchases and repairs.
do
    local list=f.list
    local function start()
        list.go:OnClick()
        check(E.route and E.route.tour and list.go.text=="Stop tour" and list.last.text=="Skip")
    end
    local function repair()
        life=100
        event("UPDATE_INVENTORY_DURABILITY")
        tick()
    end
    E.db.notes={}
    stock={{itemID=117,stackCount=4},{itemID=159,stackCount=4}}
    x,y,area,life,mail=.55,.8,"The Crossroads",20,false
    E.options.arrow="Panel"
    E.Open("list")
    check(E.Add(nil,"2321",10))
    start()
    check(E.route.key=="item2321" and list.rows[1].main.text:find("Now"))
    tick()
    check(E.route.close and list.status.text:find("Finish"))
    stock[3]={itemID=2321,stackCount=4}
    event("BAG_UPDATE_DELAYED"); tick()
    check(E.route.key=="item2321" and row("item2321").text:find("Buy 6"))
    stock[3].stackCount=10
    event("BAG_UPDATE_DELAYED")
    check(E.route.confirmAt)
    tick()
    check(E.route.key=="repair" and E.route.tour)
    repair()
    check(not E.route and list.go.text=="Show me around" and list.last.text=="Dismiss")

    life=20
    E.Add("vendor","Check for limited stock")
    start()
    local skipped=E.route.key
    list.last:OnClick()
    check(E.route.key~=skipped and row(skipped))
    list.last:OnClick()
    check(not E.route and #E.rows==2)
    start()
    list.go:OnClick()
    check(not E.route and #E.rows==2)
    start()
    local _,index=row("repair")
    list.rows[index]:OnClick("LeftButton")
    check(E.route and not E.route.tour)
    repair()
    check(not E.route and #E.rows==1)
    life=20; E.Refresh()
    start()
    list.rows[1]:OnClick("RightButton")
    tick()
    check(E.route.key=="repair" and #E.db.notes==0)
    life=100; event("UPDATE_INVENTORY_DURABILITY")
    life=20; tick()
    check(E.route and E.route.key=="repair" and not E.route.confirmAt)
    E.Stop()

    -- A tour owns its direct waypoint even with the guide search installed.
    local callsToGuide=0
    GuideStewardOwner="ForeverGuide"
    SlashCmdList.DAYLIGHTGUIDEFIND=function() callsToGuide=callsToGuide+1 end
    E.options.arrow="Auto"
    ZGV={Pointer=p,db={profile={pathfinding=false}}}
    E.Add("vendor","Browse")
    start()
    tick()
    check(E.route.kind=="Zygor" and callsToGuide==0)
    E.Remove(E.db.notes[1].id); tick()
    check(E.route.key=="repair" and E.route.kind=="Zygor")
    local other={}
    p.DestinationWaypoint=other
    tick()
    check(not E.route and p.DestinationWaypoint==other)
    ZGV,GuideStewardOwner,SlashCmdList.DAYLIGHTGUIDEFIND=nil,nil,nil

    local live,reason,foreign
    ShortestPathForever={API={
        Navigate=function(o) live=o; reason=nil; return true end,
        CurrentStop=function(o) if live==o then return 1 end end,
        Ended=function() return reason end,
        Journey=function() return foreign end,
        Cancel=function(o) if live==o then live=nil end end}}
    E.options.arrow="SPF"
    E.Add("vendor","Check inventory")
    start()
    live,reason=nil,"arrived"; tick()
    check(E.route.arrived and E.route.tour)
    E.Remove(E.db.notes[1].id); tick()
    check(E.route.key=="repair" and live=="Errand Steward")
    live,reason=nil,"replaced"; tick()
    check(not E.route)
    start()
    live,reason,foreign=nil,"arrived",{owner="another addon"}
    tick()
    check(not E.route and not live)
    E.options.arrow="Auto"
    ShortestPathForever=nil
end
print("Town tours, skip, one-off directions and manual replacement passed",calls)

do
    local previous=stock
    stock={{itemID=2321,stackCount=7,hyperlink="link"},{itemID=2321,stackCount=2},{itemID=2678,stackCount=4}}
    local first={itemID=2321,bag=0,slot=1,count=7,recipient="Tailor",reason="Materials",link="link"}
    local second={itemID=2678,bag=0,slot=3,count=4,recipient="Tailor"}
    local suggestions={first,first,second}
    MailStewardOrderAPI={OutgoingSuggestions=function() return suggestions end}
    E.Open("list")
    local key="outgoing:tailor"
    local delivery=row(key)
    check(delivery and delivery.service=="mailbox" and delivery.text=="Mail 2 stacks to Tailor")
    check(#delivery.items==2 and delivery.items[1]=="7 × Fine Thread · Materials")
    BagSteward={Decision=function(_,slot)
        return {verdict=slot==3 and "Send to alt" or "Vendor"}
    end,AltUpgrade=function() return {name="Other"} end}
    event("BAG_UPDATE_DELAYED")
    check(row(key) and row("reviewVendor").text=="Sell 1 stack" and not row("alt0-3"))
    suggestions={first}
    event("MAIL_SEND_INFO_UPDATE")
    check(row(key).text=="Mail 7 × Fine Thread to Tailor" and not row("alt0-3"))
    MailStewardOrderAPI.OpenOrders=function()
        return {{id=6,fulfiller=true,requester="Requester",itemID=2321,carried=7}}
    end
    E.Refresh()
    check(row("send6") and not row(key) and not row("reviewVendor"))
    MailStewardOrderAPI.OpenOrders=nil
    first.link="stale";E.Refresh();check(not row(key))
    first.link="link";first.count=2;E.Refresh();check(not row(key))
    first.count=7;first.recipient="Player";E.Refresh();check(not row(key))
    first.recipient="Tailor"; E.options.mail=false;E.Refresh();check(not row(key) and not row("alt0-3"))
    MailStewardOrderAPI=nil; E.options.mail=true;E.Refresh()
    check(row("alt0-3").text:find("to Other") and not row(key))
    BagSteward=nil;stock=previous;E.Dismiss()
end
local function skin()
    E.CreateWindow()
    E.Open("settings")
    check(E.frame.config:IsShown())
    E.Open("list")
    check(E.frame.list:IsShown())
    E.Dismiss()
end
EllesmereUI={}
skin()
EllesmereUI=nil
DaylightUI={API={major=1,Skin=noop,Text=api.CreateFontString,Colors=function()return {} end,Accent=function()return 1,1,1 end}}
skin()
DaylightUI=nil
C_AddOns={IsAddOnLoaded=function() return true end}
ForeverForge={Widgets={},Config={GetStore=function()return {Get=noop} end},
    Media={Palette=function()return {} end,CreatePanel=noop,Label=function(_,p)return p:CreateFontString() end}}
skin()
print("Optional UI fixtures passed",calls)
