local addon,E=...
E.defaults={auto=true,repair=true,threshold=40,training=true,mail=true,supplies=true,minimum=3,
    bags=true,orders=true,projects=true,arrow="Auto",ahead=true}
E.fields={
    {"auto","Auto show"},{"arrow","Arrow",{"Auto","Zygor","SPF","Panel"}},
    {"repair","Repairs"},{"threshold","Repair at",{10,20,30,40,50,60,70,80,90,100},"%"},
    {"supplies","Food & drink"},{"minimum","Below",{1,2,3,5,10,15,20}},
    {"training","Training"},{"mail","Mailbox"},{"orders","Mail orders"},{"projects","Projects"},
    {"bags","Bag advice"},{"ahead","Route preview"},
}
local function initialize()
    ErrandStewardCharDB=ErrandStewardCharDB or {}
    E.db=ErrandStewardCharDB
    local db=E.db
    db.notes,db.places,db.options=db.notes or {},db.places or {},db.options or {}
    E.options=db.options
    for k,v in pairs(E.defaults) do if E.options[k]==nil then E.options[k]=v end end
    E.offset=0
end

local warned={}
function E.Warn(key,err)
    if warned[key] then return end
    warned[key]=true
    print("|cffffcc66Errand Steward|r · "..tostring(err))
end

function E.Remove(id)
    for i,r in ipairs(E.db.notes) do
        if r.id==id then table.remove(E.db.notes,i); break end
    end
    E.Refresh()
end

function E.Add(service,text,n)
    text=text:match("^%s*(.-)%s*$")
    local r={}
    if service then
        text=text:gsub("|",""):gsub("%c"," ")
        if text=="" then return false,"Enter a short reminder." end
        r.service,r.text=service,text
    else
        r.item=tonumber(text:match("item:(%d+)") or text:match("^%d+$"))
        if not r.item or r.item<1 or r.item>2147483647 then return false,"Paste an item link or enter the item ID." end
        if not n or n<1 or n>9999 or n%1~=0 then return false,"Enter the total you want in your bags." end
        r.n=n
        for _,old in ipairs(E.db.notes) do
            if old.item==r.item then old.n=n; E.Refresh(); return true,"Updated shopping target." end
        end
    end
    E.db.serial=(E.db.serial or 0)+1
    r.id=E.db.serial
    table.insert(E.db.notes,r)
    E.Refresh()
    return true,r.item and "Added until you have enough in your bags." or "Added. Mark it done when finished."
end

local function purchased()
    local count=C_Item and C_Item.GetItemCount or GetItemCount
    if not count then return end
    for i=#E.db.notes,1,-1 do
        local r=E.db.notes[i]
        if r.item and (count(r.item,false,false,false) or 0)>=r.n then table.remove(E.db.notes,i) end
    end
end
local function unavailable()
    return InCombatLockdown() or UnitIsDeadOrGhost("player") or UnitOnTaxi("player") or IsInInstance()
end
local elapsed,goal,hereKey,dirty,lastVisit=0,nil,nil,true,nil
local previous,previousGoal,plannedAt
local function update(rebuild)
    if not E.frame then return end
    if InCombatLockdown() then E.frame:Hide(); dirty=true; return end
    if unavailable() and not E.view then E.frame:Hide(); plannedAt=nil; return end
    local here=E.Here()
    if not here.map then E.frame:Hide(); return end
    E.here=here
    local now=GetTime()
    local moveKey=here.map..":"..tostring(here.town)
    local changed=rebuild or dirty or hereKey~=moveKey or (E.retry and now>=E.retry)
    if E.route and E.route.confirmAt and now>=E.route.confirmAt then changed=true end
    if changed then
        dirty=false
        hereKey=moveKey
        E.pending=false
        purchased()
        E.all=E.Collect(here.city)
        E.retry=E.pending and now+1.1 or nil
    end
    if E.options.ahead and #E.all>0 then goal=E.Goal() else goal=nil end
    -- Avoid walking service catalogues and rewriting labels while parked.
    local function same(a,b)
        return a==b or (a and b and a.map==b.map and a.x==b.x and a.y==b.y)
    end
    if not changed and not E.route and not E.dismissed and same(previous,here) and same(previousGoal,goal)
        and plannedAt and now-plannedAt<5 then return end
    previous,previousGoal,plannedAt=here,goal,now
    local nearby=E.Plan(E.all,here,goal,false)
    E.CheckRoute(here,E.all,nearby)
    if E.pending and not E.retry then E.retry=now+1.1 end
    local visit=here.town and ("town:"..here.map..":"..here.town)
    if not visit and nearby[1] then
        visit=nearby[1].nearGoal and ("goal:"..goal.map..":"..math.floor(goal.x*100)..":"..math.floor(goal.y*100)) or "near:"..here.map
    end
    if not visit then
        if not lastVisit or now-lastVisit>6 then E.dismissed=nil end
    else
        lastVisit=now
        if E.dismissed and E.dismissed~=visit then E.dismissed=nil end
    end
    E.visit=visit
    E.rows=E.view and E.Plan(E.all,here,goal,true) or nearby
    if E.broker then E.broker.text=#nearby.." / "..#E.all end
    local visible=E.view or (E.options.auto and not E.dismissed and (#nearby>0 or E.route))
    if visible then
        if not E.frame:IsShown() then E.frame:Show() end
        E.Draw()
    else E.frame:Hide() end
end
function E.Refresh() update(true) end
function E.Open(view)
    if not E.frame or InCombatLockdown() then return end
    E.view,E.offset,E.dismissed,E.message=view or "list",0,nil,nil
    E.Refresh()
end
function E.Dismiss()
    E.view,E.offset,E.dismissed,E.message=nil,0,E.visit or true,nil
    plannedAt=nil
    E.frame:Hide()
end
function ErrandSteward_Open(_,mouse)
    if not E.frame then return end
    if mouse=="RightButton" then E.Open("settings")
    elseif E.view and E.frame:IsShown() then E.Dismiss()
    else E.Open("list") end
end
SLASH_ERRANDSTEWARD1="/errands"
SLASH_ERRANDSTEWARD2="/errandsteward"
SlashCmdList.ERRANDSTEWARD=function(input)
    if input=="settings" then E.Open("settings")
    elseif input=="add" then E.Open("edit")
    elseif input=="stop" and not InCombatLockdown() then E.Stop(); E.Refresh()
    else ErrandSteward_Open() end
end

local function register()
    local ldb=LibStub("LibDataBroker-1.1",true)
    if ldb then
        E.broker=ldb:NewDataObject("Errand Steward",{type="data source",label="Errand Steward",text="0 / 0",
            icon="Interface\\Icons\\INV_Misc_Note_01",OnClick=ErrandSteward_Open,
            OnTooltipShow=function(tip)
                tip:AddLine("Errand Steward")
                tip:AddDoubleLine("Nearby or on your way",E.broker.text.." total",.4,.9,1,1,.85,.3)
                for i,r in ipairs(E.rows or {}) do if i<=5 then tip:AddLine(r.text,1,1,1,true) end end
                tip:AddDoubleLine("Left-click","All errands")
                tip:AddDoubleLine("Right-click","Settings")
            end})
    end
    if not (Settings and Settings.RegisterCanvasLayoutCategory) then return end
    local panel=CreateFrame("Frame")
    local title=panel:CreateFontString(nil,"ARTWORK","GameFontNormalLarge")
    title:SetPoint("TOPLEFT",16,-16)
    title:SetText("Errand Steward")
    for i,item in ipairs({{"All errands","list"},{"My errands","edit"},{"Settings","settings"},
        {"Profiles",E.ShowProfiles},{"What's New",E.ShowWhatsNew}}) do
        local b=CreateFrame("Button",nil,panel,"UIPanelButtonTemplate")
        b:SetPoint("TOPLEFT",16,-20-i*33)
        b:SetSize(200,26)
        b:SetText(item[1])
        b:SetScript("OnClick",function()
            if InCombatLockdown() then return end
            if SettingsPanel and SettingsPanel:IsShown() and HideUIPanel then HideUIPanel(SettingsPanel) end
            if type(item[2])=="function" then item[2]() else E.Open(item[2]) end
        end)
    end
    Settings.RegisterAddOnCategory(Settings.RegisterCanvasLayoutCategory(panel,"Errand Steward"))
end

local events=CreateFrame("Frame")
local queued=false
local function queue()
    dirty=true
    if queued or not E.frame then return end
    queued=true
    C_Timer.After(.35,function()
        queued=false
        -- The position tick or a manual refresh may have consumed this batch.
        if dirty then update(false) end
    end)
end
local visits={MERCHANT_SHOW="vendor",BANKFRAME_OPENED="bank",MAIL_SHOW="mailbox",AUCTION_HOUSE_SHOW="auction"}
events:RegisterEvent("ADDON_LOADED")
events:RegisterEvent("PLAYER_LOGIN")
events:SetScript("OnEvent",function(self,event,name)
    if event=="ADDON_LOADED" then
        if name~=addon then return end
        self:UnregisterEvent("ADDON_LOADED")
        initialize()
    elseif event=="PLAYER_LOGIN" then
        E.CreateWindow()
        register()
        for _,v in ipairs({"PLAYER_ENTERING_WORLD","PLAYER_REGEN_ENABLED","PLAYER_REGEN_DISABLED",
            "PLAYER_ALIVE","PLAYER_UNGHOST","PLAYER_LOGOUT","ZONE_CHANGED","ZONE_CHANGED_INDOORS",
            "ZONE_CHANGED_NEW_AREA","PLAYER_UPDATE_RESTING","BAG_UPDATE_DELAYED","UPDATE_INVENTORY_DURABILITY",
            "PLAYER_EQUIPMENT_CHANGED","SKILL_LINES_CHANGED","PLAYER_LEVEL_UP","UPDATE_PENDING_MAIL",
            "MAIL_INBOX_UPDATE","MAIL_SEND_INFO_UPDATE","MAIL_SEND_SUCCESS","MAIL_CLOSED","BANKFRAME_CLOSED","PLAYERBANKSLOTS_CHANGED",
            "TRAINER_CLOSED","GET_ITEM_INFO_RECEIVED","UPDATE_MACROS","MERCHANT_CLOSED"}) do self:RegisterEvent(v) end
        for v in pairs(visits) do self:RegisterEvent(v) end
        local mail=MailStewardOrderAPI
        if mail and mail.OnOrdersChanged then pcall(mail.OnOrdersChanged,queue) end
        if mail and mail.OnOutgoingChanged then pcall(mail.OnOutgoingChanged,queue) end
        if BagSteward and BagSteward.OnDecisionsChanged then
            pcall(BagSteward.OnDecisionsChanged,function()
                if not dirty and E.AdviceChanged() then queue() end
            end)
        end
        if ProfessionStewardAPI and ProfessionStewardAPI.OnMaterialPlansChanged then pcall(ProfessionStewardAPI.OnMaterialPlansChanged,queue) end
        self:SetScript("OnUpdate",function(_,dt)
            elapsed=elapsed+dt
            if elapsed>=1 then elapsed=0; update(false) end
        end)
        queue()
    elseif event=="PLAYER_LOGOUT" then
        if not InCombatLockdown() then E.Stop() end
    elseif event=="PLAYER_REGEN_DISABLED" then E.frame:Hide()
    else
        if event=="GET_ITEM_INFO_RECEIVED" then
            if E.waiting[name]~=true then return end
            E.waiting[name]="seen"
        elseif event=="BANKFRAME_OPENED" then E.bankOpen=true
        elseif event=="BANKFRAME_CLOSED" or event=="PLAYER_ENTERING_WORLD" then E.bankOpen=nil end
        if visits[event] and not InCombatLockdown() then
            local ok,err=pcall(E.Remember,visits[event],E.Here())
            if not ok then E.Warn(E.Remember,err) end
        end
        queue()
    end
end)
E.RegisterProfiles({
    title="Errand Steward",note="Reminder options and arrow preferences transfer. Lists, positions and visits stay on this character.",
    defaults=E.defaults,rules={threshold={10,100,true},minimum={1,20,true},arrow={"Auto","Zygor","SPF","Panel"}},
    ready=function() return E.options~=nil end,
    read=function() return E.options end,
    write=function(v)
        for k,value in pairs(v) do E.options[k]=value end
        E.Refresh()
    end,
})
