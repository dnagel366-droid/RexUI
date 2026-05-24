-------------------------------------------------------------------------------
--  RexUI_BlizzardSkin - Chat Reskin
--
--  Dark panel (chat + input), tab restyling, thin scrollbar,
--  sidebar icons, copy popup, portal flyout, URL detection,
--  idle fade, edit box history, timestamps.
-------------------------------------------------------------------------------
local ADDON_NAME, ns = ...
local RexUI = ns.RexUI
if not RexUI then return end

local Skin = RexUI.BlizzardSkin
if not Skin then return end

local min, max, floor, ceil, abs = math.min, math.max, math.floor, math.ceil, math.abs

-- Colors (neutral, no purple/magenta)
local BG_R, BG_G, BG_B, BG_A = 0.03, 0.045, 0.05, 0.70
local BORDER_A = 0.06
local ACCENT_R, ACCENT_G, ACCENT_B = 0.20, 0.60, 0.90

local C_MEDIA = "Interface\\AddOns\\RexUI\\media\\chat\\"
local SIDEBAR_ICONS = {
    friends  = C_MEDIA .. "chat_friends.png",
    copy     = C_MEDIA .. "chat_copy.png",
    portal   = C_MEDIA .. "chat_portal.png",
    voice    = C_MEDIA .. "chat_voice.png",
    settings = C_MEDIA .. "chat_settings.png",
    scroll   = C_MEDIA .. "chat_scroll2.png",
}

-- Per-frame data
local _cfd = setmetatable({}, { __mode = "k" })
local function CFD(cf)
    local d = _cfd[cf]
    if not d then d = {}; _cfd[cf] = d end
    return d
end

local _hiddenParent = CreateFrame("Frame")
_hiddenParent:Hide()

-- ----- CONFIG -----

local function GetChatCfg()
    local p = RexUI:GetProfile()
    p.blizzardSkin = p.blizzardSkin or {}
    p.blizzardSkin.chat = p.blizzardSkin.chat or {}
    return p.blizzardSkin.chat
end

local function IsEnabled()
    local p = RexUI:GetProfile()
    p.blizzardSkin = p.blizzardSkin or {}
    p.blizzardSkin.chat = p.blizzardSkin.chat or {}
    if p.blizzardSkin.enabled == false then return false end
    if p.blizzardSkin.chat.enabled == false then return false end
    return true
end

-- ----- HELPERS -----

local function StripBlizzard(f)
    if not f then return end
    for i = 1, select("#", f:GetRegions()) do
        local r = select(i, f:GetRegions())
        if r and r:IsObjectType("Texture") then r:SetAlpha(0) end
    end
end

local function GetFont()
    return STANDARD_TEXT_FONT
end

-- ----- TIMESTAMPS -----

local function ApplyTimestamps()
    local cfg = GetChatCfg()
    local fmt = cfg.timestampFormat or "%I:%M "
    if fmt ~= "blizzard" then SetCVar("showTimestamps", fmt) end
end

-- ----- VISIBILITY -----

local _visAlpha = 1
local _idleActive = false
local _idleFadeAlpha = 1
local _fadeFrame = CreateFrame("Frame")
_fadeFrame:Hide()
local _fadeTarget = 1
local _fadeCurrent = 1

local function GetIdleFadeAlpha()
    return 1 - (min(GetChatCfg().idleFadeStrength or 40, 99) / 100)
end

local function SetChatAlpha(alpha)
    _visAlpha = alpha
    _fadeTarget = alpha
    _fadeFrame:Show()
end

local function SetIdleFadeAlpha(alpha)
    _fadeTarget = min(alpha, _visAlpha)
    _fadeFrame:Show()
end

_fadeFrame:SetScript("OnUpdate", function(self, dt)
    if _fadeCurrent == _fadeTarget then self:Hide(); return end
    local speed = dt / (_fadeTarget > _fadeCurrent and 0.35 or 0.5)
    _fadeCurrent = _fadeTarget > _fadeCurrent and min(_fadeTarget, _fadeCurrent + speed) or max(_fadeTarget, _fadeCurrent - speed)

    for i = 1, 20 do
        local cf = _G["ChatFrame" .. i]
        if cf and CFD(cf).bg then
            cf:SetAlpha(_fadeCurrent)
            local eb = _G["ChatFrame" .. i .. "EditBox"]
            if eb and not eb:HasFocus() then eb:SetAlpha(_fadeCurrent) end
        end
    end
    if _G.GeneralDockManager then _G.GeneralDockManager:SetAlpha(_fadeCurrent) end
    local sb = CFD(_G.ChatFrame1).sidebar
    if sb then sb:SetAlpha(_fadeCurrent) end
end)

-- ----- TAB STYLING -----

local TAB_TEX_SUFFIXES = {
    "Left","Middle","Right",
    "SelectedLeft","SelectedMiddle","SelectedRight",
    "ActiveLeft","ActiveMiddle","ActiveRight",
    "HighlightLeft","HighlightMiddle","HighlightRight",
}

local function UpdateTabStyle(tab)
    if not tab or not CFD(tab).skinned then return end
    local cf = _G["ChatFrame" .. tab:GetID()]
    if not cf then return end
    local sel = GENERAL_CHAT_DOCK and FCFDock_GetSelectedWindow and FCFDock_GetSelectedWindow(GENERAL_CHAT_DOCK)
    local active = (cf == sel)
    if CFD(tab).tabText then
        CFD(tab).tabText:SetFont(GetFont(), 11, "")
        CFD(tab).tabText:SetPoint("CENTER", tab, "CENTER")
        CFD(tab).tabText:SetTextColor(1, 1, 1, active and 1 or 0.5)
    end
    if CFD(tab).bg then CFD(tab).bg:SetShown(not active) end
    if CFD(tab).activeBg then CFD(tab).activeBg:SetShown(active) end
    if CFD(tab).underline then CFD(tab).underline:SetShown(active) end
end

local function UpdateAllTabs()
    for i = 1, 20 do
        local tab = _G["ChatFrame" .. i .. "Tab"]
        if tab and CFD(tab).skinned then UpdateTabStyle(tab) end
    end
end

local function SkinTab(cf)
    local name = cf:GetName()
    if not name then return end
    local tab = _G[name .. "Tab"]
    if not tab or CFD(tab).skinned then return end
    CFD(tab).skinned = true

    for _, s in ipairs(TAB_TEX_SUFFIXES) do
        local tex = _G[name .. "Tab" .. s] or tab[s]
        if tex and tex.SetTexture then tex:SetTexture(nil) end
    end
    local hl = tab:GetHighlightTexture()
    if hl then hl:SetTexture(nil) end
    if tab.conversationIcon then tab.conversationIcon:SetParent(_hiddenParent) end

    CFD(tab).bg = tab:CreateTexture(nil, "BACKGROUND")
    CFD(tab).bg:SetAllPoints()
    CFD(tab).bg:SetColorTexture(BG_R, BG_G, BG_B, BG_A * 0.5)

    CFD(tab).activeBg = tab:CreateTexture(nil, "BACKGROUND")
    CFD(tab).activeBg:SetAllPoints()
    CFD(tab).activeBg:SetColorTexture(BG_R, BG_G, BG_B, BG_A)
    CFD(tab).activeBg:Hide()

    CFD(tab).tabText = tab:GetFontString()
    tab:SetPushedTextOffset(0, 0)

    local ul = tab:CreateTexture(nil, "OVERLAY")
    ul:SetHeight(2)
    ul:SetPoint("BOTTOMLEFT", tab, "BOTTOMLEFT", 2, 0)
    ul:SetPoint("BOTTOMRIGHT", tab, "BOTTOMRIGHT", -2, 0)
    ul:SetColorTexture(ACCENT_R, ACCENT_G, ACCENT_B, 1)
    ul:Hide()
    CFD(tab).underline = ul

    hooksecurefunc(tab, "SetAlpha", function(self, a, skip)
        if skip or self.alerting then return end
        local _cf = _G["ChatFrame" .. self:GetID()]
        local sel = GENERAL_CHAT_DOCK and FCFDock_GetSelectedWindow and FCFDock_GetSelectedWindow(GENERAL_CHAT_DOCK)
        self:SetAlpha((_cf and _cf == sel) and 1 or 0.5, true)
    end)

    UpdateTabStyle(tab)
end

-- ----- EDIT BOX -----

local function SkinEditBox(cf)
    local name = cf:GetName()
    if not name then return end
    local eb = _G[name .. "EditBox"]
    if not eb or CFD(eb).skinned then return end
    CFD(eb).skinned = true

    for _, tn in ipairs({
        name.."EditBoxLeft", name.."EditBoxMid", name.."EditBoxRight",
        name.."EditBoxFocusLeft", name.."EditBoxFocusMid", name.."EditBoxFocusRight",
    }) do
        local tex = _G[tn]
        if tex then tex:SetAlpha(0) end
    end
    if eb.focusLeft then eb.focusLeft:SetAlpha(0) end
    if eb.focusMid then eb.focusMid:SetAlpha(0) end
    if eb.focusRight then eb.focusRight:SetAlpha(0) end

    eb:SetFont(GetFont(), 12, "")
    eb:SetTextInsets(6, 6, 0, 0)
    eb:SetAltArrowKeyMode(false)

    -- Background behind edit box (same dimensions as chat bg)
    if not CFD(eb).ebBg then
        local ebg = CreateFrame("Frame", nil, eb)
        ebg:SetPoint("TOPLEFT", eb, "TOPLEFT", -8, 2)
        ebg:SetPoint("BOTTOMRIGHT", eb, "BOTTOMRIGHT", 4, -6)
        ebg:SetFrameLevel(max(0, eb:GetFrameLevel() - 1))
        local ebt = ebg:CreateTexture(nil, "BACKGROUND")
        ebt:SetAllPoints()
        local ea = GetChatCfg().ebAlpha
        ebt:SetColorTexture(BG_R, BG_G, BG_B, ea or 0.50)
        local ebb = Skin:CreateBorder(ebg)
        ebb:SetAllPoints()
        Skin:SetBorderColor(ebb, {1, 1, 1, BORDER_A})
        CFD(eb).ebBg = ebg
        CFD(eb).ebBgTex = ebt
    end

    -- History
    if not CFD(eb).history then
        CFD(eb).history = {}
        CFD(eb).histIdx = 0
        hooksecurefunc(eb, "AddHistoryLine", function(self, text)
            if not text or text == "" then return end
            local h = CFD(self).history
            if h[#h] ~= text then
                h[#h + 1] = text
                if #h > 50 then tremove(h, 1) end
            end
        end)
        eb:HookScript("OnKeyDown", function(self, key)
            if key ~= "UP" and key ~= "DOWN" then return end
            local h = CFD(self).history
            if #h == 0 then return end
            if key == "UP" then
                CFD(self).histIdx = min(CFD(self).histIdx + 1, #h)
            else
                CFD(self).histIdx = max(CFD(self).histIdx - 1, 0)
            end
            if CFD(self).histIdx == 0 then
                self:SetText("")
            else
                self:SetText(h[#h - CFD(self).histIdx + 1])
            end
        end)
        eb:HookScript("OnEditFocusLost", function() CFD(eb).histIdx = 0 end)
    end
end

-- ----- SCROLLBAR -----

local function SkinScrollBar(cf)
    if CFD(cf).scrollTrack then return end
    local blizSB = cf.ScrollBar
    if not blizSB then return end

    blizSB:UnregisterAllEvents()
    blizSB:SetParent(_hiddenParent)
    blizSB:Hide()

    local track = CreateFrame("Button", nil, cf)
    track:SetWidth(6)
    track:SetPoint("TOPRIGHT", cf, "TOPRIGHT", -2, -2)
    track:SetPoint("BOTTOMRIGHT", cf, "BOTTOMRIGHT", -2, 2)
    track:SetFrameLevel(cf:GetFrameLevel() + 10)

    local thumb = track:CreateTexture(nil, "OVERLAY")
    thumb:SetColorTexture(1, 1, 1, 0.25)
    thumb:SetWidth(3)

    local hovered, dragging, dragOffY = false, false, 0
    track:SetAlpha(0)

    track:SetScript("OnEnter", function() hovered = true; track:SetAlpha(0.8) end)
    track:SetScript("OnLeave", function()
        if not dragging then hovered = false; track:SetAlpha(0) end
    end)

    local function Upd()
        local pct = blizSB.GetScrollPercentage and blizSB:GetScrollPercentage()
        local ext = blizSB.GetVisibleExtentPercentage and blizSB:GetVisibleExtentPercentage()
        if not pct or not ext or ext >= 1 then thumb:Hide(); return end
        local th = track:GetHeight()
        local umh = max(20, th * ext)
        thumb:SetHeight(umh)
        thumb:ClearAllPoints()
        thumb:SetPoint("TOP", track, "TOP", 0, -(th - umh) * pct)
        thumb:Show()
    end

    track:SetScript("OnUpdate", function()
        if dragging then
            if not IsMouseButtonDown("LeftButton") then
                dragging = false
                if not track:IsMouseOver() then track:SetAlpha(0); hovered = false end
                return
            end
            local _, cy = GetCursorPosition()
            local es = track:GetEffectiveScale()
            local tTop = track:GetTop() or 0
            local ext = blizSB.GetVisibleExtentPercentage and blizSB:GetVisibleExtentPercentage() or 1
            local th = track:GetHeight()
            local umh = max(20, th * ext)
            local localY = (cy / es) - (tTop - th) - dragOffY
            local pctNew = max(0, min(1, 1 - localY / (th - umh)))
            if blizSB.SetScrollPercentage then blizSB:SetScrollPercentage(pctNew) end
            Upd()
            return
        end
        if hovered then Upd() end
    end)
    track:SetScript("OnMouseDown", function(self, b)
        if b ~= "LeftButton" then return end
        dragging = true
        local _, cy = GetCursorPosition()
        local s = self:GetEffectiveScale()
        local tTop = self:GetTop()
        if not tTop then return end
        local ext = blizSB.GetVisibleExtentPercentage and blizSB:GetVisibleExtentPercentage() or 1
        local th = self:GetHeight()
        local umh = max(20, th * ext)
        local localY = cy / s - (tTop - th)
        dragOffY = 0
        local pct = blizSB.GetScrollPercentage and blizSB:GetScrollPercentage() or 0
        local thumbTop = th - (th - umh) * pct
        dragOffY = localY - (thumbTop - umh/2)
    end)
    track:SetScript("OnMouseUp", function() dragging = false end)

    CFD(cf).scrollTrack = track
end

-- ----- COPY POPUP -----

local copyDimmer, copyPopup

local function ReadChatText()
    local sel = GENERAL_CHAT_DOCK and FCFDock_GetSelectedWindow and FCFDock_GetSelectedWindow(GENERAL_CHAT_DOCK)
    local cf = sel or ChatFrame1
    if not cf or not cf.GetNumMessages then return "" end
    local n = cf:GetNumMessages()
    if n == 0 then return "" end
    local lines = {}
    for i = 1, n do
        local ok, text = pcall(cf.GetMessageInfo, cf, i)
        if ok and text then
            text = text:gsub("|H.-|h(.-)|h", "%1"):gsub("|T.-|t", ""):gsub("|A.-|a", ""):gsub("|K.-|k", "")
            lines[#lines + 1] = text
        end
    end
    return table.concat(lines, "\n")
end

local function ShowCopyPopup()
    if not copyDimmer then
        local POP_W, POP_H = 520, 340
        copyDimmer = CreateFrame("Frame", nil, UIParent)
        copyDimmer:SetFrameStrata("FULLSCREEN_DIALOG")
        copyDimmer:SetAllPoints(UIParent)
        copyDimmer:EnableMouse(true)

        local dim = copyDimmer:CreateTexture(nil, "BACKGROUND")
        dim:SetAllPoints()
        dim:SetColorTexture(0, 0, 0, 0.25)

        copyPopup = CreateFrame("Frame", nil, copyDimmer)
        copyPopup:SetSize(POP_W, POP_H)
        copyPopup:SetPoint("CENTER", UIParent, "CENTER", 0, 60)
        copyPopup:SetFrameStrata("FULLSCREEN_DIALOG")

        local bg = copyPopup:CreateTexture(nil, "BACKGROUND")
        bg:SetAllPoints()
        bg:SetColorTexture(0.06, 0.08, 0.10, 0.95)

        local bdr = Skin:CreateBorder(copyPopup)
        bdr:SetAllPoints()
        Skin:SetBorderColor(bdr, {1, 1, 1, 0.10})

        local textBox = CreateFrame("Frame", nil, copyPopup, "ScrollingEditBoxTemplate")
        textBox:SetPoint("TOPLEFT", copyPopup, "TOPLEFT", 20, -20)
        textBox:SetPoint("BOTTOMRIGHT", copyPopup, "BOTTOMRIGHT", -20, -40)

        local editBox = textBox:GetEditBox()
        editBox:SetFont(GetFont(), 12, "")
        editBox:SetTextColor(1, 1, 1, 0.75)
        editBox:SetScript("OnEscapePressed", function() editBox:ClearFocus(); copyDimmer:Hide() end)
        editBox:SetScript("OnChar", function(self)
            if self._ro then self:SetText(self._ro); self:HighlightText() end
        end)

        local closeBtn = CreateFrame("Button", nil, copyPopup)
        closeBtn:SetSize(80, 24)
        closeBtn:SetPoint("BOTTOM", copyPopup, "BOTTOM", 0, 10)
        local ct = closeBtn:CreateFontString(nil, "OVERLAY")
        ct:SetFont(GetFont(), 10, "")
        ct:SetTextColor(1, 1, 1, 0.6)
        ct:SetPoint("CENTER")
        ct:SetText("Close")
        local cbg = closeBtn:CreateTexture(nil, "BACKGROUND")
        cbg:SetAllPoints()
        cbg:SetColorTexture(0.10, 0.12, 0.16, 1)
        closeBtn:SetScript("OnClick", function() copyDimmer:Hide() end)
        closeBtn:HookScript("OnEnter", function() ct:SetTextColor(1, 1, 1, 0.9) end)
        closeBtn:HookScript("OnLeave", function() ct:SetTextColor(1, 1, 1, 0.6) end)

        copyDimmer:SetScript("OnMouseDown", function()
            if not copyPopup:IsMouseOver() then copyDimmer:Hide() end
        end)

        copyPopup._textBox = textBox
        copyPopup._editBox = editBox
    end

    local text = ReadChatText()
    if text == "" then text = "(No chat history)" end
    copyPopup._textBox:SetText(text)
    copyPopup._editBox._ro = text
    copyDimmer:Show()
    C_Timer.After(0.05, function()
        copyPopup._editBox:SetFocus()
        copyPopup._editBox:HighlightText()
    end)
end

-- ----- PORTAL FLYOUT -----

local PORTAL_SPELLS = { 1254400, 1254572, 1254563, 1254559, 159898, 1254555, 1254551, 393273 }
local PORTAL_SHORT = { [1254400]="WRS", [1254572]="MT", [1254563]="NPX", [1254559]="MC", [159898]="SR", [1254555]="PoS", [1254551]="SoT", [393273]="AA" }

local portalFlyout, portalBtns, hearthBtns

local function RefreshPortals()
    if not portalBtns then return end
    for _, btn in ipairs(portalBtns) do
        local known = IsPlayerSpell(btn.spellID)
        btn.icon:SetDesaturated(not known)
        btn.icon:SetAlpha(known and 1 or 0.4)
        if known then
            local cd = C_Spell.GetSpellCooldown(btn.spellID)
            if cd and cd.duration and cd.duration > 0 and type(cd.startTime) == "number" then
                btn.cd:SetCooldown(cd.startTime, cd.duration)
            else btn.cd:Clear() end
        else btn.cd:Clear() end
    end
    if hearthBtns then
        for _, btn in ipairs(hearthBtns) do
            if btn._type == "spell" then
                local cd = C_Spell.GetSpellCooldown(btn._id)
                if cd and cd.duration and cd.duration > 0 and type(cd.startTime) == "number" then btn.cd:SetCooldown(cd.startTime, cd.duration)
                else btn.cd:Clear() end
            elseif btn._type == "item" then
                local ok, st, dur = pcall(GetItemCooldown, btn._id)
                if ok and st and dur and dur > 0 then btn.cd:SetCooldown(st, dur)
                else btn.cd:Clear() end
            end
        end
    end
end

local function ResolveHearth()
    if not hearthBtns then return end
    if not C_Spell or not C_Spell.GetSpellInfo then return end

    local info = C_Spell.GetSpellInfo(8690)
    if not info then
        for _, btn in ipairs(hearthBtns) do btn:Hide() end
        return
    end

    -- Button 1: Hearthstone spell
    local b1 = hearthBtns[1]
    if b1 then
        b1._type, b1._id = "spell", 8690
        b1.icon:SetTexture(info.iconID or 0)
        b1.icon:SetTexCoord(6/64, 58/64, 6/64, 58/64)
        b1:SetAttribute("type", "macro")
        b1:SetAttribute("macrotext", "/cast Hearthstone")
    end

    -- Button 2 + 3: ohne zuverlaessigen Resolver ausgeblendet
    for i = 2, #hearthBtns do
        local btn = hearthBtns[i]
        if btn then btn:Hide() end
    end
end

local function CreatePortalFlyout()
    if portalFlyout then return portalFlyout end

    local BS, SP, PD, COLS = 32, 1, 2, 4
    local ROWS = ceil(#PORTAL_SPELLS / COLS)
    local W = PD*2 + BS*COLS + SP*(COLS-1) + SP + BS + PD

    portalFlyout = CreateFrame("Frame", nil, UIParent)
    portalFlyout:SetSize(W, PD*2 + BS*ROWS + SP*(ROWS-1))
    portalFlyout:SetFrameStrata("DIALOG")
    portalFlyout:SetFrameLevel(100)

    local bg = portalFlyout:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints(); bg:SetColorTexture(BG_R, BG_G, BG_B, 0.95)
    local bdr = Skin:CreateBorder(portalFlyout)
    bdr:SetAllPoints()
    Skin:SetBorderColor(bdr, {1, 1, 1, BORDER_A})

    local guard = CreateFrame("Frame"); guard:RegisterEvent("PLAYER_REGEN_DISABLED")
    guard:SetScript("OnEvent", function() portalFlyout:Hide() end)

    portalBtns = {}
    for i, sid in ipairs(PORTAL_SPELLS) do
        local col, row = (i-1)%COLS, floor((i-1)/COLS)
        local btn = CreateFrame("Button", nil, portalFlyout, "SecureActionButtonTemplate")
        btn:SetSize(BS, BS)
        btn:SetPoint("TOPLEFT", portalFlyout, "TOPLEFT", PD+col*(BS+SP), -(PD+row*(BS+SP)))
        btn.spellID = sid

        local icon = btn:CreateTexture(nil, "ARTWORK")
        icon:SetAllPoints()
        icon:SetTexCoord(6/64, 58/64, 6/64, 58/64)
        local si = C_Spell.GetSpellInfo(sid)
        if si then icon:SetTexture(si.iconID) end
        btn.icon = icon

        local b2 = Skin:CreateBorder(btn)
        b2:SetAllPoints()
        Skin:SetBorderColor(b2, {0, 0, 0, 1})

        local cd = CreateFrame("Cooldown", nil, btn, "CooldownFrameTemplate")
        cd:SetAllPoints(); cd:SetHideCountdownNumbers(true); cd:SetDrawSwipe(true); cd:SetDrawBling(false); cd:SetDrawEdge(false)
        btn.cd = cd

        local hov = btn:CreateTexture(nil, "HIGHLIGHT")
        hov:SetAllPoints(); hov:SetColorTexture(1, 1, 1, 0.20)

        local lbl = btn:CreateFontString(nil, "OVERLAY")
        lbl:SetFont(GetFont(), 7, "OUTLINE")
        lbl:SetPoint("BOTTOM", btn, "BOTTOM", 0, 2)
        lbl:SetTextColor(1, 1, 1, 0.8)
        lbl:SetText(PORTAL_SHORT[sid] or "")

        btn:RegisterForClicks("AnyUp", "AnyDown")
        btn:SetAttribute("type", "spell")
        btn:SetAttribute("spell", sid)
        btn:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetSpellByID(self.spellID); GameTooltip:Show()
        end)
        btn:SetScript("OnLeave", function() GameTooltip:Hide() end)
        portalBtns[i] = btn
    end

    -- Hearth buttons
    local HS_N = 3
    hearthBtns = {}
    local hsX = PD + COLS*BS + (COLS-1)*SP + SP
    for i = 1, HS_N do
        local btn = CreateFrame("Button", nil, portalFlyout, "SecureActionButtonTemplate")
        btn:SetSize(BS, BS)
        btn:SetPoint("TOPLEFT", portalFlyout, "TOPLEFT", hsX, -(PD + (i-1)*(BS+SP)))
        local icon = btn:CreateTexture(nil, "ARTWORK")
        icon:SetAllPoints(); icon:SetTexCoord(6/64, 58/64, 6/64, 58/64)
        btn.icon = icon
        local b2 = Skin:CreateBorder(btn)
        b2:SetAllPoints()
        Skin:SetBorderColor(b2, {0, 0, 0, 1})
        local cd = CreateFrame("Cooldown", nil, btn, "CooldownFrameTemplate")
        cd:SetAllPoints(); cd:SetHideCountdownNumbers(true); cd:SetDrawSwipe(true); cd:SetDrawBling(false); cd:SetDrawEdge(false)
        btn.cd = cd
        local hov = btn:CreateTexture(nil, "HIGHLIGHT")
        hov:SetAllPoints(); hov:SetColorTexture(1, 1, 1, 0.20)
        btn:RegisterForClicks("AnyUp", "AnyDown")
        btn:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            if self._type == "spell" then GameTooltip:SetSpellByID(self._id)
            elseif self._type == "item" then GameTooltip:SetItemByID(self._id)
            elseif self._type == "housing" then GameTooltip:AddLine("Housing Dashboard")
            end; GameTooltip:Show()
        end)
        btn:SetScript("OnLeave", function() GameTooltip:Hide() end)
        btn:HookScript("PostClick", function(self)
            if self._type == "housing" and HousingFramesUtil and HousingFramesUtil.ToggleHousingDashboard then
                HousingFramesUtil.ToggleHousingDashboard()
                portalFlyout:Hide()
            end
        end)
        hearthBtns[i] = btn
    end

    portalFlyout:SetScript("OnShow", function(self)
        self:RegisterEvent("SPELL_UPDATE_COOLDOWN")
        RefreshPortals(); ResolveHearth()
    end)
    portalFlyout:SetScript("OnHide", function(self) self:UnregisterAllEvents() end)
    portalFlyout:SetScript("OnEvent", function(self, ev)
        if ev == "SPELL_UPDATE_COOLDOWN" then RefreshPortals() end
    end)

    return portalFlyout
end

local function TogglePortalFlyout(anchor)
    if InCombatLockdown() then return end
    local f = CreatePortalFlyout()
    if f:IsShown() then f:Hide(); return end
    local bs = anchor:GetEffectiveScale()
    local fs = f:GetEffectiveScale()
    local bRight = anchor:GetRight() * bs
    local bTop = anchor:GetTop() * bs
    f:ClearAllPoints()
    f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", (bRight+4)/fs, (bTop+4)/fs)
    f:Show()
end

-- ----- URL DETECTION -----

local function ContainsURL(text)
    if not text then return false end
    return text:find("://", 1, true) or text:find("www.", 1, true)
end

local function WrapURLs(text)
    if not text then return text end
    local patterns = {
        "%f[%S](%a[%w+.-]+://%S+)", "^(%a[%w+.-]+://%S+)",
        "%f[%S](www%.[-%w_%%]+%.%a%a+/%S+)", "^(www%.[-%w_%%]+%.%a%a+/%S+)",
        "%f[%S](www%.[-%w_%%]+%.%a%a+)", "^(www%.[-%w_%%]+%.%a%a+)",
    }
    local hex = "|cff3399ff"
    for _, p in ipairs(patterns) do
        text = text:gsub(p, hex .. "|H" .. ADDON_NAME .. "url:%1|h[%1]|h|r")
    end
    return text
end

hooksecurefunc("SetItemRef", function(link)
    local url = link and link:match("^" .. ADDON_NAME .. "url:(.+)$")
    if url then
        local popup = CreateFrame("Frame", nil, UIParent)
        popup:SetFrameStrata("DIALOG"); popup:SetFrameLevel(500)
        popup:SetSize(340, 44); popup:EnableMouse(true)
        local bg = popup:CreateTexture(nil, "BACKGROUND")
        bg:SetAllPoints(); bg:SetColorTexture(0.06, 0.08, 0.10, 0.97)
        local bdr = Skin:CreateBorder(popup)
        bdr:SetAllPoints()
        Skin:SetBorderColor(bdr, {1, 1, 1, 0.10})
        local hint = popup:CreateFontString(nil, "OVERLAY")
        hint:SetFont(GetFont(), 8, ""); hint:SetTextColor(1, 1, 1, 0.5)
        hint:SetPoint("TOP", popup, "TOP", 0, -4); hint:SetText("Ctrl+C to copy, click to close")
        local eb = CreateFrame("EditBox", nil, popup)
        eb:SetSize(300, 16); eb:SetPoint("TOP", hint, "BOTTOM", 0, -3)
        eb:SetFont(GetFont(), 11, ""); eb:SetAutoFocus(false); eb:SetJustifyH("CENTER")
        eb:SetText(url); eb:HighlightText()
        local ebg = eb:CreateTexture(nil, "BACKGROUND")
        ebg:SetColorTexture(0.10, 0.12, 0.16, 1)
        ebg:SetPoint("TOPLEFT", -6, 4); ebg:SetPoint("BOTTOMRIGHT", 6, -4)
        eb:SetScript("OnEscapePressed", function() eb:ClearFocus(); popup:Hide() end)
        eb:SetScript("OnKeyDown", function(_, k) if k == "C" and IsControlKeyDown() then C_Timer.After(0.1, function() popup:Hide() end) end end)
        local cx, cy = GetCursorPosition()
        local s = UIParent:GetEffectiveScale()
        popup:SetPoint("BOTTOM", UIParent, "BOTTOMLEFT", cx/s, cy/s + 10)
        popup:Show(); eb:SetFocus(); eb:HighlightText()
    end
end)

-- ----- SIDEBAR -----

local function CreateSidebar()
    local cf1 = _G.ChatFrame1
    if not cf1 or CFD(cf1).sidebar then return end

    local side = CreateFrame("Frame", nil, UIParent)
    side:SetWidth(36)
    local sbg = side:CreateTexture(nil, "BACKGROUND")
    sbg:SetAllPoints(); sbg:SetColorTexture(BG_R, BG_G, BG_B, BG_A)
    local sdiv = side:CreateTexture(nil, "OVERLAY")
    sdiv:SetWidth(1); sdiv:SetColorTexture(1, 1, 1, BORDER_A)
    CFD(cf1).sidebar = side
    CFD(cf1).sidebarDiv = sdiv

    local GAP = 8
    local function MkBtn(tex, sz)
        sz = sz or 20
        local b = CreateFrame("Button", nil, side)
        b:SetSize(sz, sz)
        local ic = b:CreateTexture(nil, "OVERLAY")
        ic:SetAllPoints(); ic:SetTexture(tex)
        ic:SetDesaturated(true); ic:SetVertexColor(1, 1, 1, 0.4)
        b._icon = ic
        b:HookScript("OnEnter", function() ic:SetVertexColor(1, 1, 1, 0.9) end)
        b:HookScript("OnLeave", function() ic:SetVertexColor(1, 1, 1, 0.4) end)
        return b
    end

    local cfg = GetChatCfg()
    local sidebarBtns = {}
    local lastBtn

    local function AddSideBtn(key, tex, sz, onClick)
        if cfg["show" .. key] == false then return lastBtn end
        local btn = MkBtn(tex, sz or 20)
        if lastBtn then
            btn:SetPoint("TOP", lastBtn, "BOTTOM", 0, -GAP)
        else
            btn:SetPoint("TOP", side, "TOP", 0, -GAP)
        end
        btn:SetScript("OnClick", onClick)
        CFD(cf1)[key:lower() .. "Btn"] = btn
        sidebarBtns[#sidebarBtns + 1] = btn
        lastBtn = btn
        return btn
    end

    AddSideBtn("friends", SIDEBAR_ICONS.friends, 24, function()
        if InCombatLockdown() then UIErrorsFrame:AddMessage(ERR_NOT_IN_COMBAT, 1, 0.3, 0.3, 1); return end
        ToggleFriendsFrame()
    end)
    AddSideBtn("copy", SIDEBAR_ICONS.copy, 20, ShowCopyPopup)
    AddSideBtn("portals", SIDEBAR_ICONS.portal, 24, function(self) TogglePortalFlyout(self) end)
    AddSideBtn("voice", SIDEBAR_ICONS.voice, 20, function()
        if InCombatLockdown() then return end
        ToggleChannelFrame()
    end)
    AddSideBtn("settings", SIDEBAR_ICONS.settings, 20, function()
        if InCombatLockdown() then return end
        RexUI.ConfigUI:Toggle()
    end)
    AddSideBtn("scroll", SIDEBAR_ICONS.scroll, 20, function()
        if ChatFrame1 and ChatFrame1.ScrollBar and ChatFrame1.ScrollBar.SetScrollPercentage then
            ChatFrame1.ScrollBar:SetScrollPercentage(1)
        end
    end)

    if #sidebarBtns > 0 then
        local scrollBtn = CFD(cf1).scrollBtn
        if scrollBtn then scrollBtn:SetPoint("BOTTOM", side, "BOTTOM", 0, -GAP) end
    end

    local function Repos()
        local bg = CFD(cf1).bg
        if not bg then return end
        side:ClearAllPoints()
        side:SetPoint("TOPRIGHT", bg, "TOPLEFT", 0, 0)
        side:SetPoint("BOTTOMRIGHT", bg, "BOTTOMLEFT", 0, 0)
        sdiv:ClearAllPoints()
        sdiv:SetPoint("TOPRIGHT", side, "TOPRIGHT", 0, 0)
        sdiv:SetPoint("BOTTOMRIGHT", side, "BOTTOMRIGHT", 0, 0)
    end
    C_Timer.After(0, Repos)
    cf1:HookScript("OnShow", Repos)
end

-- ----- IDLE FADE -----

local function SetupIdleFade()
    local idleTimer
    local function StartIdle()
        if _idleActive then return end
        _idleActive = true
        SetIdleFadeAlpha(GetIdleFadeAlpha())
    end
    local function CancelIdle()
        _idleActive = false
        if idleTimer then idleTimer:Cancel(); idleTimer = nil end
        SetIdleFadeAlpha(1)
    end
    local function ResetIdle()
        local cfg = GetChatCfg()
        if cfg.visibility == "never" then return end
        CancelIdle()
        idleTimer = C_Timer.NewTimer(cfg.idleFadeDelay or 15, StartIdle)
    end

    local evtFrame = CreateFrame("Frame")
    local msgEvents = {
        "CHAT_MSG_SAY","CHAT_MSG_YELL","CHAT_MSG_PARTY","CHAT_MSG_PARTY_LEADER",
        "CHAT_MSG_RAID","CHAT_MSG_RAID_LEADER","CHAT_MSG_RAID_WARNING",
        "CHAT_MSG_INSTANCE_CHAT","CHAT_MSG_INSTANCE_CHAT_LEADER",
        "CHAT_MSG_GUILD","CHAT_MSG_OFFICER","CHAT_MSG_WHISPER","CHAT_MSG_WHISPER_INFORM",
        "CHAT_MSG_BN_WHISPER","CHAT_MSG_BN_WHISPER_INFORM","CHAT_MSG_CHANNEL",
    }
    for _, ev in ipairs(msgEvents) do evtFrame:RegisterEvent(ev) end
    evtFrame:SetScript("OnEvent", ResetIdle)

    for i = 1, 20 do
        local eb = _G["ChatFrame" .. i .. "EditBox"]
        if eb then
            eb:HookScript("OnEditFocusGained", ResetIdle)
            eb:HookScript("OnTextChanged", ResetIdle)
        end
    end

    ResetIdle()
end

-- ----- MAIN SKIN -----

local _skinned = {}

local function SkinChatFrame(cf)
    if not cf or _skinned[cf] then return end
    _skinned[cf] = true
    local name = cf:GetName()
    if not name then return end

    -- Background panel
    if not CFD(cf).bg then
        local bg = CreateFrame("Frame", nil, cf)
        bg:SetPoint("TOPLEFT", cf, "TOPLEFT", -8, 2)
        bg:SetPoint("BOTTOMRIGHT", cf, "BOTTOMRIGHT", 4, -6)
        bg:SetFrameLevel(max(0, cf:GetFrameLevel() - 1))

        local tex = bg:CreateTexture(nil, "BACKGROUND")
        tex:SetAllPoints()
        local ba = GetChatCfg().bgAlpha
        tex:SetColorTexture(BG_R, BG_G, BG_B, ba or BG_A)

        local bdr = Skin:CreateBorder(bg)
        bdr:SetAllPoints(); bdr:SetFrameLevel(bg:GetFrameLevel() + 1)
        Skin:SetBorderColor(bdr, {1, 1, 1, BORDER_A})
        CFD(cf).bg = bg
        CFD(cf).bgTex = tex
    end

    -- Font
    cf:SetFont(GetFont(), 12, "")
    if cf.SetShadowOffset then cf:SetShadowOffset(1, -1) end
    if cf.SetShadowColor then cf:SetShadowColor(0, 0, 0, 0.8) end
    cf:SetFading(false)

    -- FontStringContainer
    local fsc = cf.FontStringContainer
    if fsc then
        fsc:ClearAllPoints()
        fsc:SetPoint("TOPLEFT", cf, "TOPLEFT", 0, -4)
        fsc:SetPoint("BOTTOMRIGHT", cf, "BOTTOMRIGHT", 0, 0)
    end

    -- Strip chrome
    StripBlizzard(cf)
    if cf.Background then cf.Background:SetAlpha(0) end
    for _, s in ipairs({"BottomButton","DownButton","UpButton","MinimizeButton"}) do
        local btn = _G[name .. s]
        if btn then btn:SetAlpha(0); btn:EnableMouse(false) end
    end
    if cf.ScrollToBottomButton then cf.ScrollToBottomButton:SetParent(_hiddenParent) end
    local btnFrame = _G[name .. "ButtonFrame"]
    if btnFrame then btnFrame:SetParent(_hiddenParent) end

    -- Resize button
    local res = _G[name .. "ResizeButton"]
    if res then
        StripBlizzard(res)
        local rt = res:CreateTexture(nil, "OVERLAY")
        rt:SetColorTexture(1, 1, 1, 0.15)
        rt:SetPoint("BOTTOMRIGHT", res, "BOTTOMRIGHT", -2, 2)
        rt:SetSize(10, 10)
        res:SetSize(14, 14)
        res:ClearAllPoints()
        res:SetPoint("BOTTOMRIGHT", CFD(cf).bg or cf, "BOTTOMRIGHT", -4, 4)
        res:SetFrameStrata("HIGH")
        res:SetAlpha(0.1)
        res:HookScript("OnEnter", function() res:SetAlpha(0.5) end)
        res:HookScript("OnLeave", function() res:SetAlpha(0.1) end)
    end

    -- Edit box
    SkinEditBox(cf)

    -- Tab
    SkinTab(cf)

    -- Scrollbar
    SkinScrollBar(cf)

    -- Combat Log filter bar
    if name == "ChatFrame2" then
        local qbf = _G.CombatLogQuickButtonFrame_Custom
        if qbf and not CFD(qbf).done then
            CFD(qbf).done = true
            StripBlizzard(qbf)
            qbf:ClearAllPoints()
            qbf:SetPoint("BOTTOMLEFT", cf, "TOPLEFT", -8, 2)
            qbf:SetPoint("BOTTOMRIGHT", cf, "TOPRIGHT", 8, 2)
            qbf:SetHeight(22)
            local qbg = qbf:CreateTexture(nil, "BACKGROUND")
            qbg:SetAllPoints(); qbg:SetColorTexture(BG_R, BG_G, BG_B, 1)
            local qdiv = qbf:CreateTexture(nil, "OVERLAY")
            qdiv:SetHeight(1); qdiv:SetColorTexture(1, 1, 1, BORDER_A)
            qdiv:SetPoint("BOTTOMLEFT", qbf, "BOTTOMLEFT", 0, 0)
            qdiv:SetPoint("BOTTOMRIGHT", qbf, "BOTTOMRIGHT", 0, 0)
            for i = 1, select("#", qbf:GetChildren()) do
                local btn = select(i, qbf:GetChildren())
                if btn and (btn:IsObjectType("CheckButton") or btn:IsObjectType("Button")) then
                    StripBlizzard(btn)
                    local fs = btn:GetFontString()
                    if fs then fs:SetFont(GetFont(), 11, "") end
                end
            end
        end
    end
end

-- ----- INIT -----

local function SkinChat()
    if not IsEnabled() then RexUI:PrintMessage("Chat disabled"); return end

    local count = 0
    for i = 1, 20 do
        local cf = _G["ChatFrame" .. i]
        if cf then SkinChatFrame(cf); count = count + 1 end
    end
    RexUI:PrintMessage("Chat skinned " .. count .. " frames")

    CreateSidebar()

    -- Tab hooks
    if FCFDock_SelectWindow then
        hooksecurefunc("FCFDock_SelectWindow", function() C_Timer.After(0, UpdateAllTabs) end)
    end
    if FCF_Close then
        hooksecurefunc("FCF_Close", function() C_Timer.After(0, UpdateAllTabs) end)
    end
    if FCF_OpenTemporaryWindow then
        hooksecurefunc("FCF_OpenTemporaryWindow", function()
            C_Timer.After(0, function()
                for i = 11, 20 do
                    local cf = _G["ChatFrame" .. i]
                    if cf and not _skinned[cf] then SkinChatFrame(cf) end
                end
                UpdateAllTabs()
            end)
        end)
    end

    -- Hide Blizzard buttons
    for _, fn in ipairs({"QuickJoinToastButton","ChatFrameMenuButton","ChatFrameChannelButton",
        "ChatFrameToggleVoiceDeafenButton","ChatFrameToggleVoiceMuteButton"}) do
        local f = _G[fn]
        if f then f:SetAlpha(0); f:EnableMouse(false) end
    end

    -- Hide Blizzard social bar
    local sb = _G.ChatFrameSocialButtons
    if sb then sb:SetAlpha(0); sb:EnableMouse(false) end

    -- URL filter
    local urlEvents = {
        "CHAT_MSG_SAY","CHAT_MSG_YELL","CHAT_MSG_GUILD","CHAT_MSG_OFFICER",
        "CHAT_MSG_PARTY","CHAT_MSG_PARTY_LEADER","CHAT_MSG_RAID","CHAT_MSG_RAID_LEADER",
        "CHAT_MSG_INSTANCE_CHAT","CHAT_MSG_INSTANCE_CHAT_LEADER",
        "CHAT_MSG_WHISPER","CHAT_MSG_WHISPER_INFORM","CHAT_MSG_BN_WHISPER",
        "CHAT_MSG_BN_WHISPER_INFORM","CHAT_MSG_CHANNEL",
    }
    local function UrlFilter(self, ev, msg, ...)
        if not msg or not ContainsURL(msg) then return false end
        return false, WrapURLs(msg), ...
    end
    for _, ev in ipairs(urlEvents) do
        ChatFrame_AddMessageEventFilter(ev, UrlFilter)
    end

    ApplyTimestamps()
    SetupIdleFade()

    if _G.GeneralDockManager then _G.GeneralDockManager:SetAlpha(1) end
    UpdateAllTabs()
end

function Skin:RefreshChatConfig()
    if not IsEnabled() then return end
    local cfg = GetChatCfg()
    -- Apply bg alpha to all chat frames
    for i = 1, NUM_CHAT_WINDOWS or 7 do
        local cf = _G["ChatFrame" .. i]
        if cf and CFD(cf).bgTex then
            CFD(cf).bgTex:SetColorTexture(BG_R, BG_G, BG_B, cfg.bgAlpha or BG_A)
        end
        -- Apply edit box bg alpha
        local eb = _G["ChatFrame" .. i .. "EditBox"]
        if eb and CFD(eb) and CFD(eb).ebBgTex then
            CFD(eb).ebBgTex:SetColorTexture(BG_R, BG_G, BG_B, cfg.ebAlpha or 0.50)
        end
        -- Apply input position (removed - FCF_SetInputPosition unavailable in this WoW version)
    end
end

function Skin:HookChat()
    if self.ChatHooked then return end
    self.ChatHooked = true
    local ok, err = pcall(SkinChat)
    if not ok then RexUI:PrintMessage("Chat error: " .. tostring(err)) end
end
