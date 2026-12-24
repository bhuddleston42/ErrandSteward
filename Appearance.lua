-- Shared Steward window styling, scoped to this addon.
local _, E=...
local function appearance()
    local forge=ForeverForge
    if not (forge and forge.Media and forge.Widgets and forge.Config and C_AddOns
        and C_AddOns.IsAddOnLoaded("ForeverForge_UI")) then forge=nil end
    local day=not forge and DaylightUI and DaylightUI.API
    if not (day and day.major==1 and day.Skin and day.Text and day.Colors and day.Accent) then day=nil end
    local eui=not forge and not day and EllesmereUI
    local theme=forge and "Forge" or day and "Daylight" or eui and "EUI" or "Blizzard"
    local media,look
    local accent,body,muted={1,.82,.24},{1,.97,.9},{.78,.74,.66}
    if forge then
        media=forge.Media
        local key=forge.Config:GetStore("ui"):Get("look","suite")
        look=media.skins and media.skins[key] and key or media.look
        local pal=media:Palette(look)
        accent,body,muted=pal.accent or accent,pal.text or body,pal.textMuted or muted
    elseif day then
        local ink=day.Colors()
        accent,body,muted={day.Accent()},ink.TEXT or body,ink.LABEL or muted
    elseif eui then
        local c=eui.ELLESMERE_GREEN or {r=.05,g=.82,b=.62}
        accent=eui.GetAccentColor and {eui.GetAccentColor()} or {c.r,c.g,c.b}
    end
    local function panel(frame,inset)
        if forge then media:CreatePanel(frame,inset and "inset" or "panel",nil,look)
        elseif day then day.Skin(frame,{window=not inset,noBevel=inset,bgAlpha=1})
        elseif eui then
            local bg=frame:CreateTexture(nil,"BACKGROUND")
            bg:SetAllPoints()
            local v=inset and .078 or .035
            bg:SetColorTexture(v,v,v+.008,.98)
            if eui.PP and eui.PP.CreateBorder then eui.PP.CreateBorder(frame,0,0,0,.95,1,"BORDER",1) end
            local edge=frame:CreateTexture(nil,"BORDER")
            edge:SetPoint("TOPLEFT",1,-1)
            edge:SetPoint("TOPRIGHT",-1,-1)
            edge:SetHeight(1)
            edge:SetColorTexture(accent[1],accent[2],accent[3],inset and .28 or .95)
        else
            frame:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Tooltips\\UI-Tooltip-Border",
                edgeSize=12,insets={left=2,right=2,top=2,bottom=2}})
            frame:SetBackdropColor(.065,.05,.035,1)
            frame:SetBackdropBorderColor(.87,.72,.49,1)
        end
    end
    local function label(parent,value,font)
        local large=font=="GameFontNormalLarge"
        local small=font=="GameFontHighlightSmall" or font=="GameFontRedSmall"
        local color=font=="GameFontRedSmall" and {1,.38,.32}
            or (large or font=="GameFontNormal") and accent or small and muted or body
        local fs
        if forge then
            fs=media:Label(parent,value,large and "display" or "body",large and 15 or small and 12 or 13,color,nil,look)
        elseif day then
            fs=day.Text(parent,large and "head" or small and "small" or "body","LEFT")
        else
            fs=parent:CreateFontString(nil,"OVERLAY",font or "GameFontHighlight")
            if eui and eui.GetFontPath then
                fs:SetFont(eui.GetFontPath(),large and 15 or small and 12 or 13,
                    eui.GetFontOutlineFlag and eui.GetFontOutlineFlag() or "")
            end
        end
        fs:SetTextColor(unpack(color))
        fs:SetText(value)
        fs:SetJustifyH("LEFT")
        return fs
    end
    local function highlight(b)
        local hi=b:CreateTexture(nil,"HIGHLIGHT")
        hi:SetAllPoints()
        hi:SetColorTexture(accent[1],accent[2],accent[3],.19)
    end
    local function action(parent,value,w,h)
        if day and day.Button then
            local b=day.Button(parent,value,h)
            b.profileText=b.text
            return b
        elseif forge and forge.Widgets.Button then
            return forge.Widgets:Button(parent,value,"ghost",w,h)
        elseif theme=="Blizzard" then
            return CreateFrame("Button",nil,parent,"UIPanelButtonTemplate")
        end
        local b=CreateFrame("Button",nil,parent,"BackdropTemplate")
        b:SetSize(w,h)
        panel(b,true)
        b.profileText=label(b,value,"GameFontNormal")
        b.profileText:SetPoint("CENTER")
        highlight(b)
        return b
    end
    return theme,accent,panel,label,action,highlight
end

local function setButtonText(b,value)
    if b.profileText then b.profileText:SetText(value) else b:SetText(value) end
end
E.Appearance,E.SetCaption=appearance,setButtonText
