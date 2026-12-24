local _, E=...
local owner="Errand Steward"

local function spf()
    return ShortestPathForever and ShortestPathForever.API
end
function E.Goal()
    local z=ZGV or ZygorGuidesViewer
    local w=z and z.Pointer and z.Pointer.DestinationWaypoint
    if w and not w.errandToken and w.type~="corpse" and E.options.arrow~="SPF" then
        local dest={map=w.m,x=w.x,y=w.y,title=w.title}
        if E.Valid(dest) then
            if C_Map.GetMapWorldSize then dest.w,dest.h=C_Map.GetMapWorldSize(dest.map) end
            return dest
        end
    end
    local api=spf()
    if api and api.Journey then
        local ok,j=pcall(api.Journey)
        if ok and j and j.owner~=owner and j.owner~="Daylight Guide Search" and E.Valid(j.goal) then
            -- The API returns a new snapshot. Cache world coordinates only on our copy.
            local g=j.goal
            local goal={map=g.map,x=g.x,y=g.y,title=g.title}
            if C_Map.GetMapWorldSize then goal.w,goal.h=C_Map.GetMapWorldSize(g.map) end
            return goal
        end
    end
end

local function zygor()
    local z=ZGV or ZygorGuidesViewer
    local p=z and z.Pointer
    if p and p.ArrowFrame and p.SavedPointsLoaded and p.SetWaypoint and p.RemoveWaypoint
        and z.db and z.db.profile and z.db.profile.arrowshow~=false then return z,p end
end

function E.Stop()
    local r=E.route
    if not r then return end
    E.route=nil
    if r.kind=="Zygor" then
        -- Zygor recycles waypoint tables. Identity alone cannot prove ownership.
        local p,w,z=r.pointer,r.waypoint,r.viewer
        if w.errandToken~=r.token then return end
        local active=p.DestinationWaypoint==w or (not p.DestinationWaypoint and p.ArrowFrame.waypoint==w)
        if active and z.LibRover and z.LibRover.Abort then
            pcall(z.LibRover.Abort,z.LibRover,"Errand finished","quiet")
        end
        pcall(p.RemoveWaypoint,p,w,"Errand finished",not active)
        if active and z.ShowWaypoints then pcall(z.ShowWaypoints,z) end
    elseif r.kind=="SPF" and r.api.Cancel then
        pcall(r.api.Cancel,owner)
    end
end

local function pointZygor(r)
    local z,p=zygor()
    if not z then return end
    local d=r.place
    local ok,w=pcall(p.SetWaypoint,p,d.map,d.x,d.y,
        {type="manual",title=r.title,findpath=z.db.profile.pathfinding==true,radius=5},true)
    if not ok or type(w)~="table" then return end
    r.token={}
    w.errandToken=r.token
    r.kind,r.pointer,r.waypoint,r.viewer="Zygor",p,w,z
    r.hadDestination=p.DestinationWaypoint==w
    return true
end

local function pointSPF(r)
    local api,d=spf(),r.place
    if not (api and api.Navigate) then return end
    local ok,result=pcall(api.Navigate,owner,d.map,d.x,d.y,r.title)
    if ok and result then r.kind,r.api="SPF",api; return true end
end

function E.Directions(r,here)
    local p=r.place
    local map=C_Map.GetMapInfo(p.map)
    local area=map and map.name or p.name
    local d=E.Distance(here,p)
    local range=d and (" · "..math.floor(d+0.5).." yd") or ""
    if d and d>5 and here.map==p.map and here.w and here.h then
        local x,y=(p.x-here.x)*here.w,(p.y-here.y)*here.h
        local dir=(math.abs(y)>math.abs(x)*0.414 and (y>0 and "S" or "N") or "")
            ..(math.abs(x)>math.abs(y)*0.414 and (x>0 and "E" or "W") or "")
        range=range.." "..dir
    end
    return ("%s  %.1f, %.1f%s"):format(area,p.x*100,p.y*100,range)
end

function E.Go(row,tour)
    if not row or InCombatLockdown() or UnitIsDeadOrGhost("player") then return end
    if E.route and E.route.tour and not tour then E.Stop() end
    local mode=E.options.arrow
    if not row.place and row.service=="vendor" and tonumber(row.query) then
        E.message="No known seller. Check the auction house."
        return
    end
    local guide=SlashCmdList.DAYLIGHTGUIDEFIND
    -- A standalone search belongs to Guide Steward. A tour must own its
    -- waypoint so it can detect replacement and advance to the next stop.
    if not tour and mode=="Auto" and guide and GuideStewardOwner and not row.nearGoal
        and (not row.place or (not row.place.learned and not row.place.approx)) then
        -- Send only fixed service keys, numbered item IDs or bundled trainer names.
        -- Never pass a player's note to a command parser.
        E.Stop()
        local ok=pcall(guide,row.query)
        if ok then E.message="Guide Steward · "..E.names[row.service]; return end
    end
    if not E.Valid(row.place) then
        E.message="Location unknown. Visit this service to remember it."
        return
    end
    E.Stop()
    local r={key=row.key,tour=tour,place=row.place,title=row.place.name.." · "..row.text,kind="Panel"}
    if mode=="Auto" then
        local g=ForeverGuide
        local provider=g and g.RoutingProvider and g.RoutingProvider()
        if not provider and GuideStewardOwner and DaylightUI and DaylightUI.GetModule then
            local ok,module=pcall(DaylightUI.GetModule,DaylightUI,"DaylightGuideRouting")
            if ok and module and module.db then provider=module.db.provider end
        end
        if provider=="spf" then pointSPF(r)
        elseif not pointZygor(r) then pointSPF(r) end
    elseif mode=="Zygor" then pointZygor(r)
    elseif mode=="SPF" then pointSPF(r) end
    E.route=r
    if tour then E.offset=0 end
    E.message=nil
end

local function nextStop(rows,visited)
    for _,row in ipairs(rows) do
        if not visited[row.key] and E.Valid(row.place) then
            E.Go(row,visited)
            return
        end
    end
    E.Stop()
    E.message="No more stops with known locations."
end

function E.StartTour()
    nextStop(E.rows,{})
end

function E.Skip()
    if E.route and E.route.tour and not InCombatLockdown() then
        E.route.skip=true
        E.Refresh()
    end
end

function E.CheckRoute(here,rows,nearby)
    local r=E.route
    if not r then return end
    if r.waypoint and r.waypoint.errandToken~=r.token then E.route=nil; return end
    if r.pointer and (r.pointer.DestinationWaypoint or (r.tour and r.hadDestination))
        and r.pointer.DestinationWaypoint~=r.waypoint then
        E.Stop()
        return
    end
    local d=E.Distance(here,r.place)
    local close=d and d<=(r.place.approx and 12 or 5)
    if r.pointer and r.pointer.DestinationWaypoint==r.waypoint then r.hadDestination=true end
    if r.api and r.api.CurrentStop and not r.api.CurrentStop(owner) then
        -- SPF releases the arrow on arrival. Cancellation or a new destination
        -- ends the tour, even if it happens while the vendor window is open.
        local reason=r.api.Ended and r.api.Ended(owner)
        if not r.tour or not (reason=="arrived" or (not r.api.Ended and close))
            or (r.api.Journey and r.api.Journey()) then
            E.route=nil
            return
        end
        r.arrived=true
    end
    if not r.tour and close then E.Stop(); return end
    r.close=close or r.arrived
    if not r.skip then
        -- Test the complete task list. Leaving the proximity filter, arriving
        -- or partially filling a shopping target never completes the task.
        for _,row in ipairs(rows) do
            if row.key==r.key then r.confirmAt=nil; return end
        end
        if not r.tour then E.Stop(); return end
        -- Re-read the bags and optional providers after a transient update.
        r.confirmAt=r.confirmAt or GetTime()+0.65
        if GetTime()<r.confirmAt then return end
    end
    if UnitIsDeadOrGhost("player") or UnitOnTaxi("player") or IsInInstance() then return end
    r.tour[r.key]=true
    nextStop(nearby,r.tour)
end
