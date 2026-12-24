local _,E=...
local W=370
local art="Interface\\Icons\\"
local icons={shopping="INV_Misc_Bag_10",vendor="INV_Misc_Coin_01",mailbox="INV_Letter_15",bank="INV_Box_01",
    auction="INV_Misc_Coin_02",repair="Trade_BlackSmithing",inn="INV_Drink_18",trainer="INV_Misc_Book_09"}
local set=E.SetCaption
local function at(widget,x,y,w,h)
    widget:ClearAllPoints()
    widget:SetPoint("TOPLEFT",x,-y)
    widget:SetSize(w,h)
    return widget
end
-- Measure at the actual skin's font size and the available width.
local function wrap(fs,value,minimum)
    fs:SetHeight(0)
    fs:SetText(value)
    local height=math.max(minimum,math.ceil(fs:GetStringHeight())+2)
    fs:SetHeight(height)
    return height
end
local function tip(b)
    local r=b.row
    if not r then return end
    GameTooltip:SetOwner(b,"ANCHOR_RIGHT")
    GameTooltip:AddLine(r.text,1,.82,.2,true)
    GameTooltip:AddLine(r.detail or E.names[r.service],1,1,1,true)
    for _,item in ipairs(r.items or {}) do GameTooltip:AddLine(item,.92,.76,.43,true) end
    if r.stock then GameTooltip:AddLine(r.stock,1,1,1,true) end
    if r.estimate then
        GameTooltip:AddLine("Training estimate. Some crafts may give no skill point.",.92,.76,.43,true)
    end
    if r.place then
        GameTooltip:AddLine(r.place.name.." · "..E.Directions(r,E.here),.45,.9,1,true)
        if r.place.approx then GameTooltip:AddLine("Approximate location",1,.8,.4) end
    end
    GameTooltip:AddLine("Click for directions",.35,1,.55)
    if r.manual then GameTooltip:AddLine("Right-click to mark done",.8,.8,.8) end
    GameTooltip:Show()
end
local function selectRow(row)
    E.Go(row)
    E.Draw()
end
local function edit(parent,x,y,w,limit)
    local b=at(CreateFrame("EditBox",nil,parent,"InputBoxTemplate"),x,y,w,26)
    b:SetAutoFocus(false)
    b:SetMaxLetters(limit)
    b:SetScript("OnEscapePressed",function(self) self:ClearFocus() end)
    return b
end
local function page(delta)
    E.offset=math.max(0,math.min(math.max(0,#E.rows-5),E.offset+delta))
    E.Draw()
end

function E.CreateWindow()
    local _,_,skin,label,action,highlight=E.Appearance()
    local f=CreateFrame("Frame","ErrandStewardFrame",UIParent,"BackdropTemplate")
    E.frame=f
    f:Hide()
    f:SetSize(W,230)
    f:SetFrameStrata("DIALOG")
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart",function(self) self:StartMoving() end)
    f:SetScript("OnDragStop",function(self)
        self:StopMovingOrSizing()
        E.db.x,E.db.y=self:GetLeft(),self:GetTop()-UIParent:GetHeight()
        self:ClearAllPoints()
        self:SetPoint("TOPLEFT",UIParent,"TOPLEFT",E.db.x,E.db.y)
    end)
    function E.Position()
        f:ClearAllPoints()
        if E.db.x and E.db.y then f:SetPoint("TOPLEFT",UIParent,"TOPLEFT",E.db.x,E.db.y)
        else f:SetPoint("TOPLEFT",UIParent,"TOPLEFT",28,-140) end
    end
    E.Position()
    skin(f)
    local function text(parent,x,y,w,h,value,font)
        local fs=at(label(parent,value,font),x,y,w,h)
        fs:SetWordWrap(false)
        return fs
    end
    local function button(parent,x,y,w,value,fn)
        local b=at(action(parent,value,w,24),x,y,w,24)
        set(b,value)
        b:SetScript("OnClick",fn)
        return b
    end
    f.title=text(f,14,10,214,23,"While you're here","GameFontNormalLarge")
    f.settings=button(f,230,10,88,"Settings",function() E.Open(E.view=="settings" and "list" or "settings") end)
    button(f,326,10,31,"X",E.Dismiss)
    local function pane()
        local p=CreateFrame("Frame",nil,f)
        p:SetAllPoints()
        return p
    end
    local list=pane()
    f.list=list
    list:EnableMouseWheel(true)
    list:SetScript("OnMouseWheel",function(_,delta) page(delta>0 and -1 or 1) end)
    list.sub=text(list,15,36,280,18,"","GameFontHighlightSmall")
    list.prev=button(list,287,35,32,"<",function() page(-5) end)
    list.next=button(list,325,35,32,">",function() page(5) end)
    list.rows={}
    for i=1,5 do
        local b=at(CreateFrame("Button",nil,list),10,61+(i-1)*41,W-20,40)
        list.rows[i]=b
        highlight(b)
        b.icon=at(b:CreateTexture(nil,"ARTWORK"),4,5,29,29)
        b.icon:SetTexCoord(.07,.93,.07,.93)
        b.main=text(b,42,2,302,18,"","GameFontHighlight")
        b.detail=text(b,42,21,300,16,"","GameFontHighlightSmall")
        b.main:SetWordWrap(true)
        b.detail:SetWordWrap(true)
        b:RegisterForClicks("LeftButtonUp","RightButtonUp")
        b:SetScript("OnEnter",tip)
        b:SetScript("OnLeave",function() GameTooltip:Hide() end)
        b:SetScript("OnClick",function(self,mouse)
            if mouse=="LeftButton" then selectRow(self.row)
            elseif self.row.manual then GameTooltip:Hide(); E.Remove(self.row.manual) end
        end)
    end
    list.empty=text(list,15,68,W-30,28,"No errands right now.","GameFontHighlight")
    list.foot=CreateFrame("Frame",nil,list)
    list.status=text(list.foot,4,0,339,19,"","GameFontHighlightSmall")
    list.go=button(list.foot,0,24,144,"Show me around",function()
        GameTooltip:Hide()
        if E.route then E.Stop(); E.Draw(); return end
        E.StartTour()
        E.Draw()
    end)
    list.go:SetScript("OnEnter",function(self)
        GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
        GameTooltip:AddLine(E.route and "Stop directions" or "Show me around",1,.82,.2)
        GameTooltip:AddLine(E.route and "Leave the remaining errands on your list."
            or "Start at the nearest known stop. Finish or skip an errand to get directions to the next one.",1,1,1,true)
        GameTooltip:Show()
    end)
    list.go:SetScript("OnLeave",function() GameTooltip:Hide() end)
    button(list.foot,151,24,100,"My errands",function() E.Open("edit") end)
    list.last=button(list.foot,258,24,90,"Dismiss",function()
        if E.route and E.route.tour then E.Skip() else E.Dismiss() end
    end)

    local s=pane()
    f.config=s
    s.controls={}
    for i,option in ipairs(E.fields) do
        local key,title,values=unpack(option)
        local b=button(s,14+(i-1)%2*174,48+math.floor((i-1)/2)*31,168,title,function()
            if InCombatLockdown() then return end
            local current=E.options[key]
            if values then
                for j,v in ipairs(values) do
                    if v==current then E.options[key]=values[j%#values+1]; break end
                end
            else E.options[key]=not current end
            E.Refresh()
        end)
        s.controls[i]=b
    end
    button(s,14,249,104,"Profiles",E.ShowProfiles)
    button(s,126,249,112,"What's New",E.ShowWhatsNew)
    button(s,246,249,110,"Reset",function()
        E.db.x,E.db.y=nil,nil
        for key,value in pairs(E.defaults) do E.options[key]=value end
        E.Position()
        E.Refresh()
    end)
    text(s,16,282,340,18,"Reset restores options and position. Your list stays.","GameFontHighlightSmall")
    button(s,14,309,165,"My errands",function() E.Open("edit") end)
    button(s,187,309,169,"Show all errands",function() E.Open("list") end)

    local m=pane()
    f.edit=m
    m.index=1
    m.kind=button(m,14,46,150,"Vendor",function()
        m.index=m.index%(#E.services+1)+1
        E.Draw()
    end)
    m.hint=text(m,172,48,184,21,"Click to change stop","GameFontHighlightSmall")
    m.input=edit(m,20,81,252,90)
    m.qty=edit(m,229,81,41,4)
    m.qty:SetNumeric(true)
    m.qty:SetText("1")
    local function add()
        local service=E.services[m.index]
        local ok,why=E.Add(service,m.input:GetText(),tonumber(m.qty:GetText()))
        if ok then
            m.input:SetText("")
            m.input:ClearFocus()
            m.offset=math.max(0,#E.db.notes-4)
        end
        m.info:SetText(why)
        E.Draw()
    end
    m.input:SetScript("OnReceiveDrag",function(self)
        if InCombatLockdown() then return end
        local kind,id=GetCursorInfo()
        if kind=="item" and id then
            ClearCursor()
            m.index=#E.services+1
            self:SetText(tostring(id))
            m.info:SetText(E.ItemName(id).." · Set the target quantity and click Add.")
            E.Draw()
        end
    end)
    m.input:SetScript("OnEnterPressed",add)
    button(m,280,82,76,"Add",add)
    m.info=text(m,15,114,342,22,"Type a reminder or drag an item into the box.","GameFontHighlightSmall")
    m.offset=0
    m.notes={}
    for i=1,4 do
        local b=button(m,284,143+(i-1)*32,70,"Done",function(self) E.Remove(self.id) end)
        b.note=text(m,15,143+(i-1)*32,260,24,"","GameFontHighlight")
        m.notes[i]=b
    end
    m:EnableMouseWheel(true)
    m:SetScript("OnMouseWheel",function(_,delta) m.offset=m.offset+(delta>0 and -1 or 1); E.Draw() end)
    button(m,14,280,74,"<",function() m.offset=m.offset-4; E.Draw() end)
    button(m,94,280,74,">",function() m.offset=m.offset+4; E.Draw() end)
    button(m,180,280,174,"Show all errands",function() E.Open("list") end)
end

function E.Draw()
    local f=E.frame
    if not f then return end
    local s,m,list=f.config,f.edit,f.list
    local config,editMode=E.view=="settings",E.view=="edit"
    s:SetShown(config)
    m:SetShown(editMode)
    list:SetShown(not config and not editMode)
    set(f.settings,config and "Back" or "Settings")
    f.title:SetText(config and "Errand Steward" or editMode and "My errands" or E.view and "All errands"
        or E.here.town and "While you're here" or E.rows[1] and E.rows[1].nearGoal and "On your way" or "Nearby")
    if config then
        f:SetHeight(348)
        for i,option in ipairs(E.fields) do
            local v=E.options[option[1]]
            set(s.controls[i],option[2].."  "..(type(v)=="boolean" and (v and "On" or "Off") or tostring(v))..(option[4] or ""))
        end
    elseif editMode then
        f:SetHeight(320)
        local service=E.services[m.index]
        set(m.kind,E.names[service] or "Shopping")
        m.input:SetWidth(service and 252 or 194)
        m.qty:SetShown(not service)
        m.hint:SetText(service and "Click to change stop" or "Item link or ID  ·  Target")
        local notes=E.db.notes
        m.offset=math.max(0,math.min(m.offset,#notes-4))
        for i,b in ipairs(m.notes) do
            local r=notes[m.offset+i]
            b:SetShown(r~=nil)
            b.note:SetShown(r~=nil)
            if r then
                b.id=r.id
                b.note:SetText(r.item and (r.n.." × "..E.ItemName(r.item)) or E.names[r.service].." · "..r.text)
            end
        end
    else
        local n=#E.rows
        E.offset=math.max(0,math.min(E.offset,n-5))
        list.prev:SetShown(n>5)
        list.next:SetShown(n>5)
        list.sub:SetText((E.here.town or GetZoneText()).."   ·   "..(n>5 and (E.offset+1).."-"..(E.offset+5).." / " or "")..n..(n==1 and " errand" or " errands"))
        list.empty:SetShown(n==0)
        local y=61
        for i,b in ipairs(list.rows) do
            local r=E.rows[E.offset+i]
            b.row=r
            b:SetShown(r~=nil)
            if r then
                b.icon:SetTexture(art..icons[r.shopping and "shopping" or r.service])
                local active=E.route and E.route.tour and E.route.key==r.key
                local titleHeight=wrap(b.main,active and ("|cff66ffaaNow|r  "..r.text) or r.text,18)
                local range=r.distance and (" · "..math.floor(r.distance+.5).." yd") or ""
                local place=r.place and r.place.name or E.names[r.service]
                if r.service=="trainer" then place="Trainer" end
                if r.shopping and not r.place then place="No known seller" end
                if r.nearGoal then place="Near destination · "..place; range="" end
                local detailHeight=wrap(b.detail,place..range.."  ·  "..r.detail,16)
                at(b.detail,42,3+titleHeight,300,detailHeight)
                local height=6+titleHeight+detailHeight
                at(b,10,y,W-20,height)
                y=y+height+1
                if r.priority==1 then b.detail:SetTextColor(.41,1,.64) else b.detail:SetTextColor(.92,.76,.43) end
            end
        end
        y=n==0 and 103 or y+1
        at(list.foot,11,y,348,51)
        f:SetHeight(y+61)
        local r=E.route
        local tour=r and r.tour
        list.status:SetText(tour and r.close and "Finish this errand or skip to the next stop."
            or r and (r.kind.." · "..(r.place.approx and "~ " or "")..E.Directions(r,E.here)) or E.message or
            (n==0 and "Add a reminder under My errands." or "Click a stop for directions."))
        set(list.go,tour and "Stop tour" or r and "Stop directions" or "Show me around")
        set(list.last,tour and "Skip" or "Dismiss")
        list.go:SetEnabled(r~=nil or n>0)
    end
end
