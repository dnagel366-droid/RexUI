local AddOnName, ns = ...
local RexUI = _G["RexUI"] or ns.RexUI
if not RexUI then return end

RexUI.Minimap = RexUI.Minimap or {}
local M = RexUI.Minimap

M.DefaultConfig = {
    enabled = true,
    size = 160,
    borderSize = 1,
    showClock = true,
    showLocation = true,
    scrollZoom = true,
    hideTracking = false,
    hideCalendar = false,
    hideMail = false,
    queuePoint = "TOPRIGHT",
    queueRelPoint = "TOPRIGHT",
    queueX = -180,
    queueY = -180,
    queueScale = 1,
    point = "TOPRIGHT",
    relPoint = "TOPRIGHT",
    x = -10,
    y = -10,
}

local function copyConfig(defaults, saved)
    local cfg = {}
    for k, v in pairs(defaults) do
        cfg[k] = v
    end
    if type(saved) == "table" then
        for k, v in pairs(saved) do
            cfg[k] = v
        end
    end
    return cfg
end

local indicators = {}
local clockFrame, clockTicker, clockBg
local locationFrame
local pendingApply = false
local queueContainer

function M:GetConfig()
    local profile = RexUI.GetProfile and RexUI:GetProfile()
    return copyConfig(self.DefaultConfig, profile and profile.minimap)
end

function M:Save(key, value)
    local profile = RexUI.GetProfile and RexUI:GetProfile()
    if not profile then return end
    profile.minimap = profile.minimap or {}
    profile.minimap[key] = value
end

local function PermaHide(frame)
    if not frame then return end
    frame:Hide()
    frame:SetAlpha(0)
    hooksecurefunc(frame, "Show", function(self)
        self:Hide()
        self:SetAlpha(0)
    end)
end

local function KillBlizzardDecorations()
    local cluster = _G.MinimapCluster
    if cluster then
        cluster:SetAlpha(0)
        cluster:EnableMouse(false)
        PermaHide(cluster)
        PermaHide(cluster.BorderTop)
        PermaHide(cluster.ZoneTextButton)
        PermaHide(cluster.InstanceDifficulty)
    end

    if _G.MinimapBackdrop then PermaHide(_G.MinimapBackdrop) end

    if _G.MinimapCompassTexture then PermaHide(_G.MinimapCompassTexture) end

    if _G.ExpansionLandingPageMinimapButton then PermaHide(_G.ExpansionLandingPageMinimapButton) end

    local minimap = _G.Minimap
    if minimap then
        PermaHide(minimap.ZoomIn)
        PermaHide(minimap.ZoomOut)
        if minimap.ZoomHitArea then PermaHide(minimap.ZoomHitArea) end
    end

    local mm = _G.Minimap
    if mm then
        mm:SetMaskTexture("Interface\\BUTTONS\\WHITE8X8")
        _G.GetMinimapShape = function() return "SQUARE" end
    end

    if _G.HybridMinimap then
        _G.HybridMinimap.MapCanvas:SetUseMaskTexture(false)
        _G.HybridMinimap.CircleMask:SetTexture("Interface\\BUTTONS\\WHITE8X8")
        _G.HybridMinimap.MapCanvas:SetUseMaskTexture(true)
    end
end

local function HideBlizzardIndicators()
    local cluster = _G.MinimapCluster
    if not cluster then return end
    local indicator = cluster.IndicatorFrame
    if indicator then
        if indicator.MailFrame then
            indicator.MailFrame:SetAlpha(0)
            indicator.MailFrame:EnableMouse(false)
        end
        if indicator.CraftingOrderFrame then
            indicator.CraftingOrderFrame:SetAlpha(0)
            indicator.CraftingOrderFrame:EnableMouse(false)
        end
    end
end

local function ShowBlizzardIndicators()
    local cluster = _G.MinimapCluster
    if not cluster then return end
    local indicator = cluster.IndicatorFrame
    if indicator then
        if indicator.MailFrame then
            indicator.MailFrame:SetAlpha(1)
            indicator.MailFrame:EnableMouse(true)
        end
        if indicator.CraftingOrderFrame then
            indicator.CraftingOrderFrame:SetAlpha(1)
            indicator.CraftingOrderFrame:EnableMouse(true)
        end
    end
end

local function CreateIndicatorBtn(name, upAtlas, overAtlas, downAtlas, onClick)
    local btn = CreateFrame("Button", nil, _G.Minimap)
    btn:SetSize(22, 22)
    btn:SetFrameLevel(_G.Minimap:GetFrameLevel() + 20)
    btn:EnableMouse(true)

    local bg = btn:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints(btn)
    bg:SetColorTexture(0, 0, 0, 0.8)

    local icon = btn:CreateTexture(nil, "ARTWORK")
    icon:SetPoint("TOPLEFT", btn, "TOPLEFT", 3, -3)
    icon:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", -3, 3)
    icon:SetAtlas(upAtlas)
    btn._icon = icon
    btn._upAtlas = upAtlas
    btn._overAtlas = overAtlas
    btn._downAtlas = downAtlas

    btn:SetScript("OnEnter", function(self)
        if self._overAtlas and self._icon then
            self._icon:SetAtlas(self._overAtlas)
        end
        if _G.GameTooltip then
            _G.GameTooltip:SetOwner(self, "ANCHOR_LEFT")
            _G.GameTooltip:AddLine(self._tooltip or name)
            _G.GameTooltip:Show()
        end
    end)
    btn:SetScript("OnLeave", function(self)
        if self._upAtlas and self._icon then
            self._icon:SetAtlas(self._upAtlas)
        end
        if _G.GameTooltip then
            _G.GameTooltip:Hide()
        end
    end)
    btn:SetScript("OnMouseDown", function(self)
        if self._downAtlas and self._icon then
            self._icon:SetAtlas(self._downAtlas)
        end
    end)
    btn:SetScript("OnMouseUp", function(self)
        local over = self:IsMouseOver()
        local atlas = over and self._overAtlas or self._upAtlas
        if atlas and self._icon then
            self._icon:SetAtlas(atlas)
        end
    end)

    if onClick then
        btn:SetScript("OnClick", onClick)
    end

    return btn
end

local function BuildIndicators()
    if indicators.calendar then return end

    local calDay = tonumber(date("%d")) or 1
    local calPrefix = "UI-HUD-Calendar-" .. calDay
    indicators.calendar = CreateIndicatorBtn("_gameTime",
        calPrefix .. "-Up",
        calPrefix .. "-Mouseover",
        calPrefix .. "-Down",
        function()
            if _G.ToggleCalendar then _G.ToggleCalendar() end
        end)
    indicators.calendar._tooltip = "Calendar"
    indicators.calendar._calDay = calDay

    indicators.mail = CreateIndicatorBtn("_mail",
        "UI-HUD-Minimap-Mail-Up",
        "UI-HUD-Minimap-Mail-Mouseover",
        nil, nil)
    indicators.mail._tooltip = _G.HAVE_MAIL or "New Mail"

end

local function SyncMailVisibility()
    if not indicators.mail then return end
    if _G.HasNewMail and _G.HasNewMail() then
        indicators.mail:Show()
    else
        indicators.mail:Hide()
    end
end

local function UpdateClock()
    if not clockFrame then return end
    local use24h = GetCVar("timeMgrUseMilitaryTime") == "1"
    local h, m = _G.GetGameTime()
    if use24h then
        clockFrame:SetText(format("%02d:%02d", h, m))
    else
        local ampm = h >= 12 and "PM" or "AM"
        h = h % 12
        if h == 0 then h = 12 end
        clockFrame:SetText(format("%d:%02d %s", h, m, ampm))
    end
end

local function UpdateLocation()
    if not locationFrame then return end
    if _G.InCombatLockdown() then return end
    local sub = _G.GetSubZoneText()
    local text = (sub and sub ~= "") and sub or (_G.GetZoneText() or "")
    locationFrame:SetText(text)
end

local function LayoutIndicators(cfg)
    local minimap = _G.Minimap
    local sz = 22

    if not cfg.hideTracking then
        local track = _G.MiniMapTracking or (_G.MinimapCluster and _G.MinimapCluster.Tracking)
        if track then
            track:SetParent(minimap)
            track:SetSize(sz, sz)
            track:ClearAllPoints()
            track:SetPoint("TOPRIGHT", minimap, "TOPLEFT", 0, 0)
            track:SetAlpha(1)
            track:EnableMouse(true)
            track:Show()

            if not track._rexBg then
                local bg = track:CreateTexture(nil, "BACKGROUND")
                bg:SetColorTexture(0, 0, 0, 0.8)
                track._rexBg = bg
            end
            track._rexBg:SetAllPoints(track)
            track._rexBg:Show()
        end
    else
        local track = _G.MiniMapTracking or (_G.MinimapCluster and _G.MinimapCluster.Tracking)
        if track then
            track:Hide()
            track:SetParent(_G.MinimapCluster or _G.UIParent)
        end
    end

    local y = -sz
    for _, key in ipairs({ "calendar", "mail", "queue" }) do
        if key == "queue" then
            local qb = _G.QueueStatusButton or _G.QueueStatusMinimapButton
            if not qb then
                for _, parent in ipairs({ _G.UIParent, _G.Minimap, _G.MinimapCluster }) do
                    if parent then
                        for _, child in ipairs({ parent:GetChildren() }) do
                            local cn = child:GetName() or ""
                            if cn:match("QueueStatus") or cn:match("MatchmakingQueue") then
                                qb = child
                                break
                            end
                        end
                    end
                    if qb then break end
                end
            end
            if qb then
                if not queueContainer then
                    queueContainer = CreateFrame("Frame", nil, _G.UIParent)
                    queueContainer:SetSize(sz, sz)
                    queueContainer:SetFrameLevel(minimap:GetFrameLevel() + 20)
                end
                qb:SetParent(queueContainer)
                qb:ClearAllPoints()
                qb:SetAllPoints(queueContainer)
                qb:SetScale(1)
                qb:SetAlpha(1)
                qb:EnableMouse(true)

                if RexUI.Unlocked then
                    queueContainer:ClearAllPoints()
                    queueContainer:SetPoint(cfg.queuePoint or "CENTER", _G.UIParent, cfg.queueRelPoint or "CENTER", cfg.queueX or 0, cfg.queueY or 0)
                    queueContainer:SetScale(cfg.queueScale or 1)
                else
                    queueContainer:ClearAllPoints()
                    queueContainer:SetPoint("TOPRIGHT", minimap, "TOPLEFT", 0, y)
                    queueContainer:SetScale(0.8)
                end

                if qb:IsShown() then
                    queueContainer:Show()
                else
                    queueContainer:Hide()
                end

                if not queueContainer._rexBg then
                    local bg = queueContainer:CreateTexture(nil, "BACKGROUND")
                    bg:SetColorTexture(0, 0, 0, 0.8)
                    queueContainer._rexBg = bg
                end
                queueContainer._rexBg:SetAllPoints(queueContainer)
                queueContainer._rexBg:SetShown(qb:IsShown())

                if RexUI.Unlocked and not queueContainer._rexMover then
                    local m = CreateFrame("Frame", nil, queueContainer)
                    m:SetAllPoints(queueContainer)
                    m:SetFrameLevel(queueContainer:GetFrameLevel() + 50)
                    m:EnableMouse(true)
                    m:RegisterForDrag("LeftButton")
                    m.Bg = m:CreateTexture(nil, "BACKGROUND")
                    m.Bg:SetColorTexture(0.2, 0.6, 1, 0.3)
                    m.Bg:SetAllPoints(m)
                    m:SetScript("OnDragStart", function()
                        queueContainer:SetMovable(true)
                        queueContainer:StartMoving()
                    end)
                    m:SetScript("OnDragStop", function()
                        queueContainer:StopMovingOrSizing()
                        local point, _, relPoint, x, y = queueContainer:GetPoint()
                        if point then
                            M:Save("queuePoint", point)
                            M:Save("queueRelPoint", relPoint or point)
                            M:Save("queueX", math.floor((x or 0) + 0.5))
                            M:Save("queueY", math.floor((y or 0) + 0.5))
                        end
                    end)
                    m:SetScript("OnMouseUp", function()
                        if RexUI.ConfigUI and RexUI.ConfigUI.Open then
                            RexUI.ConfigUI:Open()
                            if RexUI.ConfigUI.SetCategory then
                                RexUI.ConfigUI:SetCategory("Minimap")
                            end
                        end
                    end)
                    m:Show()
                    queueContainer._rexMover = m
                end
                if queueContainer._rexMover then
                    if RexUI.Unlocked then
                        queueContainer._rexMover:Show()
                    else
                        queueContainer._rexMover:Hide()
                    end
                end
                y = y - sz
            end
        else
            local btn = indicators[key]
            if not btn then
                y = y - sz
            elseif cfg["hide" .. key:gsub("^%l", string.upper)] then
                btn:Hide()
                y = y - sz
            else
                btn:SetSize(sz, sz)
                btn:ClearAllPoints()
                btn:SetPoint("TOPRIGHT", minimap, "TOPLEFT", 0, y)
                btn:Show()
                y = y - sz
            end
        end
    end
end

local function ApplyBorder(cfg)
    local minimap = _G.Minimap
    local r, g, b = 0, 0, 0

    if not minimap.RexUIBorder then
        local border = CreateFrame("Frame", nil, minimap, "BackdropTemplate")
        border:SetPoint("TOPLEFT", minimap, "TOPLEFT", -(cfg.borderSize or 1), (cfg.borderSize or 1))
        border:SetPoint("BOTTOMRIGHT", minimap, "BOTTOMRIGHT", (cfg.borderSize or 1), -(cfg.borderSize or 1))
        border:SetBackdrop({
            edgeFile = "Interface\\Buttons\\WHITE8X8",
            edgeSize = cfg.borderSize or 1,
        })
        border:SetBackdropBorderColor(r, g, b, 0.9)
        border:SetFrameLevel(minimap:GetFrameLevel() + 5)
        minimap.RexUIBorder = border
    else
        minimap.RexUIBorder:SetBackdropBorderColor(r, g, b, 0.9)
        minimap.RexUIBorder:SetPoint("TOPLEFT", minimap, "TOPLEFT", -cfg.borderSize, cfg.borderSize)
        minimap.RexUIBorder:SetPoint("BOTTOMRIGHT", minimap, "BOTTOMRIGHT", cfg.borderSize, -cfg.borderSize)
        minimap.RexUIBorder:SetBackdrop({ edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = cfg.borderSize })
    end

    if not minimap.RexUIBg then
        local bg = CreateFrame("Frame", nil, minimap, "BackdropTemplate")
        bg:SetAllPoints(minimap)
        bg:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8" })
        bg:SetBackdropColor(0, 0, 0, 1)
        bg:SetFrameLevel(minimap:GetFrameLevel() - 1)
        minimap.RexUIBg = bg
    end
end

local function ApplyClock(cfg)
    local minimap = _G.Minimap
    if cfg.showClock then
        if not clockBg then
            clockBg = CreateFrame("Button", nil, minimap, "BackdropTemplate")
            clockBg:SetSize(80, 16)
            clockBg:SetBackdrop({ bgFile = "Interface\\ChatFrame\\ChatFrameBackground" })
            clockBg:SetBackdropColor(0, 0, 0, 0.8)
            clockBg:SetFrameLevel(minimap:GetFrameLevel() + 25)
            clockBg:RegisterForClicks("AnyUp")
            clockBg:SetScript("OnClick", function()
                if _G.ToggleTimeManager then _G.ToggleTimeManager() end
            end)

            local fs = clockBg:CreateFontString(nil, "OVERLAY")
            fs:SetFont("Fonts\\FRIZQT__.TTF", 10, "OUTLINE")
            fs:SetPoint("CENTER", clockBg, "CENTER", 0, 0)
            fs:SetTextColor(1, 1, 1, 0.9)
            clockFrame = fs

            clockTicker = C_Timer.NewTicker(10, UpdateClock)

            local cvFrame = CreateFrame("Frame")
            cvFrame:RegisterEvent("CVAR_UPDATE")
            cvFrame:SetScript("OnEvent", function(_, _, cvar)
                if cvar == "timeMgrUseMilitaryTime" then UpdateClock() end
            end)
        end
        clockBg:ClearAllPoints()
        clockBg:SetPoint("TOP", minimap, "TOP", 0, -2)
        clockBg:Show()
        clockFrame:Show()
        UpdateClock()
    else
        if clockBg then clockBg:Hide() end
        if clockFrame then clockFrame:Hide() end
    end
end

local function ApplyLocation(cfg)
    local minimap = _G.Minimap
    if cfg.showLocation then
        if not locationFrame then
            locationFrame = minimap:CreateFontString(nil, "OVERLAY")
            locationFrame:SetFont("Fonts\\FRIZQT__.TTF", 10, "OUTLINE")
            locationFrame:SetTextColor(1, 1, 1, 0.9)
            locationFrame:SetJustifyH("CENTER")

            local zf = CreateFrame("Frame")
            zf:RegisterEvent("ZONE_CHANGED")
            zf:RegisterEvent("ZONE_CHANGED_INDOORS")
            zf:RegisterEvent("ZONE_CHANGED_NEW_AREA")
            zf:SetScript("OnEvent", UpdateLocation)
        end
        locationFrame:ClearAllPoints()
        locationFrame:SetPoint("BOTTOM", minimap, "BOTTOM", 0, 4)
        locationFrame:SetWidth(cfg.size - 20)
        locationFrame:Show()
        UpdateLocation()
    else
        if locationFrame then locationFrame:Hide() end
    end
end

local function SetupScrollZoom(cfg)
    local minimap = _G.Minimap
    if cfg.scrollZoom then
        minimap:EnableMouseWheel(true)
        if not M._zoomHooked then
            M._zoomHooked = true
            minimap:HookScript("OnMouseWheel", function(self, delta)
                local zoom = self:GetZoom()
                if delta > 0 then
                    zoom = math.min(zoom + 1, 5)
                else
                    zoom = math.max(zoom - 1, 0)
                end
                self:SetZoom(zoom)
            end)
        end
    else
        minimap:EnableMouseWheel(false)
    end
end

local function SetupMiddleClickMenu()
    local menuFrame, menuOpen

    local menuItems = {
        { text = _G.CHARACTER_BUTTON, microButton = "CharacterMicroButton" },
        { text = _G.SPELLBOOK_ABILITIES_BUTTON, microButton = "PlayerSpellsMicroButton" },
        { text = _G.TALENTS_BUTTON, microButton = "TalentMicroButton" },
        { text = "Taschen", fn = function()
            if _G.ToggleAllBags then
                _G.ToggleAllBags()
            elseif _G.OpenAllBags then
                _G.OpenAllBags()
            end
        end },
        { divider = true },
        { text = _G.SOCIAL_BUTTON, microButton = "QuickJoinToastButton" },
        { text = _G.GUILD, microButton = "GuildMicroButton" },
        { text = _G.LFG_TITLE, microButton = "LFDMicroButton" },
        { divider = true },
        { text = _G.ACHIEVEMENT_BUTTON, microButton = "AchievementMicroButton" },
        { text = _G.COLLECTIONS, microButton = "CollectionsMicroButton" },
        { text = _G.QUESTLOG_BUTTON, microButton = "QuestLogMicroButton" },
        { text = _G.ENCOUNTER_JOURNAL, microButton = "EJMicroButton" },
        { divider = true },
        { text = _G.MAINMENU_BUTTON, fn = function() _G.ToggleFrame(_G.GameMenuFrame) end },
        { text = _G.HELP_BUTTON, microButton = "HelpMicroButton" },
    }

    local function SetMenuVisible(visible)
        if not menuFrame then return end
        menuOpen = visible
        menuFrame:ClearAllPoints()
        if visible then
            menuFrame:SetClampedToScreen(true)
            menuFrame:SetPoint("TOPRIGHT", _G.Minimap, "TOPLEFT", -4, 0)
        else
            menuFrame:SetClampedToScreen(false)
            menuFrame:SetPoint("TOPLEFT", _G.UIParent, "TOPRIGHT", 10000, 0)
        end
    end

    local function BuildMenu()
        if menuFrame then return end

        menuFrame = CreateFrame("Frame", nil, _G.UIParent, "BackdropTemplate")
        menuFrame:SetFrameStrata("TOOLTIP")
        menuFrame:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\Buttons\\WHITE8X8",
            edgeSize = 1,
        })
        menuFrame:SetBackdropColor(0.05, 0.05, 0.05, 0.97)
        menuFrame:SetBackdropBorderColor(0.3, 0.3, 0.3, 1)
        menuFrame:EnableMouse(true)

        menuFrame:RegisterEvent("GLOBAL_MOUSE_DOWN")
        menuFrame:SetScript("OnEvent", function(self, event)
            if event == "GLOBAL_MOUSE_DOWN" and menuOpen then
                if not self:IsMouseOver() then SetMenuVisible(false) end
            end
        end)

        local y = -6
        local MENU_WIDTH = 160
        local BUTTON_H = 20
        local DIVIDER_H = 9

        for _, item in ipairs(menuItems) do
            if item.divider then
                local div = menuFrame:CreateTexture(nil, "ARTWORK")
                div:SetPoint("TOPLEFT", menuFrame, "TOPLEFT", 8, y - 4)
                div:SetPoint("TOPRIGHT", menuFrame, "TOPRIGHT", -8, y - 4)
                div:SetHeight(1)
                div:SetColorTexture(0.3, 0.3, 0.3, 0.6)
                y = y - DIVIDER_H
            elseif item.fn then
                local btn = CreateFrame("Button", nil, menuFrame)
                btn:SetPoint("TOPLEFT", menuFrame, "TOPLEFT", 1, y)
                btn:SetPoint("TOPRIGHT", menuFrame, "TOPRIGHT", -1, y)
                btn:SetHeight(BUTTON_H)

                local hl = btn:CreateTexture(nil, "HIGHLIGHT")
                hl:SetAllPoints()
                hl:SetColorTexture(1, 1, 1, 0.08)

                local label = btn:CreateFontString(nil, "OVERLAY")
                label:SetFont("Fonts\\FRIZQT__.TTF", 11)
                label:SetShadowOffset(1, -1)
                label:SetShadowColor(0, 0, 0, 1)
                label:SetPoint("LEFT", btn, "LEFT", 10, 0)
                label:SetTextColor(0.9, 0.9, 0.9)
                label:SetText(item.text)

                local fn = item.fn
                btn:SetScript("OnClick", function()
                    SetMenuVisible(false)
                    fn()
                end)

                y = y - BUTTON_H
            else
                local microRef = item.microButton and _G[item.microButton]
                if not microRef then
                    y = y - BUTTON_H
                else
                    local btn = CreateFrame("Button", nil, menuFrame, "SecureActionButtonTemplate,SecureHandlerStateTemplate")
                    btn:SetPoint("TOPLEFT", menuFrame, "TOPLEFT", 1, y)
                    btn:SetPoint("TOPRIGHT", menuFrame, "TOPRIGHT", -1, y)
                    btn:SetHeight(BUTTON_H)

                    btn:SetAttribute("*clickbutton1", microRef)
                    btn:SetAttribute("useOnKeyDown", false)
                    btn:SetAttribute("*type1", "click")
                    btn:EnableMouse(true)
                    btn:RegisterForClicks("AnyUp")

                    RegisterStateDriver(btn, "comlock", "[combat] combat; safe")
                    btn:SetAttribute("_onstate-comlock", [[
                        if newstate == 'combat' then
                            self:SetAttribute('*type1', nil)
                            self:EnableMouse(false)
                        else
                            self:SetAttribute('*type1', 'click')
                            self:EnableMouse(true)
                        end
                    ]])

                    local hl = btn:CreateTexture(nil, "HIGHLIGHT")
                    hl:SetAllPoints()
                    hl:SetColorTexture(1, 1, 1, 0.08)

                    local label = btn:CreateFontString(nil, "OVERLAY")
                    label:SetFont("Fonts\\FRIZQT__.TTF", 11)
                    label:SetShadowOffset(1, -1)
                    label:SetShadowColor(0, 0, 0, 1)
                    label:SetPoint("LEFT", btn, "LEFT", 10, 0)
                    label:SetTextColor(0.9, 0.9, 0.9)
                    label:SetText(item.text)

                    btn:HookScript("OnClick", function()
                        C_Timer.After(0, function() SetMenuVisible(false) end)
                    end)

                    y = y - BUTTON_H
                end
            end
        end

        menuFrame:SetSize(MENU_WIDTH, -y + 6)
        SetMenuVisible(false)
    end

    BuildMenu()

    if not M._middleClickHooked then
        M._middleClickHooked = true
        _G.Minimap:HookScript("OnMouseUp", function(_, btn)
            if btn == "MiddleButton" then
                if not _G.InCombatLockdown() then
                    SetMenuVisible(not menuOpen)
                end
            end
        end)
    end
end

local function SetupSyncHooks()
    if M._syncHooked then return end
    M._syncHooked = true

    local cluster = _G.MinimapCluster
    local indicator = cluster and cluster.IndicatorFrame
    local mailFrame = indicator and indicator.MailFrame

    if mailFrame then
        hooksecurefunc(mailFrame, "Show", SyncMailVisibility)
        hooksecurefunc(mailFrame, "Hide", SyncMailVisibility)
    end

    local mailPoll = CreateFrame("Frame")
    mailPoll:RegisterEvent("PLAYER_ENTERING_WORLD")
    mailPoll:RegisterEvent("UPDATE_PENDING_MAIL")
    mailPoll:SetScript("OnEvent", SyncMailVisibility)
end

-- ============================================================

function M:Apply(cfg)
    if _G.InCombatLockdown() then
        pendingApply = true
        return
    end

    cfg = cfg or self:GetConfig()
    local minimap = _G.Minimap
    if not minimap then return end

    minimap:SetParent(_G.UIParent)
    minimap:SetFrameStrata("LOW")
    minimap:SetFrameLevel(10)

    if minimap.SetFixedFrameStrata then minimap:SetFixedFrameStrata(true) end
    if minimap.SetFixedFrameLevel then minimap:SetFixedFrameLevel(true) end

    local sz = cfg.size or 160
    minimap:SetSize(sz, sz)
    minimap:SetScale(1)

    minimap:ClearAllPoints()
    minimap:SetPoint(cfg.point or "TOPRIGHT", _G.UIParent, cfg.relPoint or "TOPRIGHT", cfg.x or -10, cfg.y or -10)

    KillBlizzardDecorations()
    ApplyBorder(cfg)
    BuildIndicators()

    local addonComp = _G.AddonCompartmentFrame
    if addonComp then
        addonComp:SetParent(minimap)
        addonComp:ClearAllPoints()
        addonComp:SetPoint("TOPRIGHT", minimap, "TOPRIGHT", -2, -2)
        addonComp:SetFrameLevel(minimap:GetFrameLevel() + 15)
        addonComp:Show()
    end

    if not M._queueHooked then
        M._queueHooked = true
        local eventFrame = CreateFrame("Frame")
        eventFrame:RegisterEvent("ADDON_LOADED")
        eventFrame:RegisterEvent("LFG_UPDATE")
        eventFrame:RegisterEvent("LFG_PROPOSAL_SHOW")
        eventFrame:RegisterEvent("LFG_PROPOSAL_FAILED")
        eventFrame:SetScript("OnEvent", function(_, event, arg1)
            if (event == "ADDON_LOADED" and (arg1 == "Blizzard_QueueStatusFrame" or arg1 == "Blizzard_MatchmakingQueueDisplay")) or event ~= "ADDON_LOADED" then
                local qb = _G.QueueStatusButton or _G.QueueStatusMinimapButton
                if not qb then
                    for _, parent in ipairs({ _G.UIParent, _G.Minimap, _G.MinimapCluster }) do
                        if parent then
                            for _, child in ipairs({ parent:GetChildren() }) do
                                local cn = child:GetName() or ""
                                if cn:match("QueueStatus") or cn:match("MatchmakingQueue") then
                                    qb = child
                                    break
                                end
                            end
                        end
                        if qb then break end
                    end
                end
                if qb then
                    LayoutIndicators(cfg)
                end
            end
        end)
    end
    
    HideBlizzardIndicators()
    LayoutIndicators(cfg)
    ApplyClock(cfg)
    ApplyLocation(cfg)
    SetupScrollZoom(cfg)
    SetupMiddleClickMenu()
    SetupSyncHooks()
    SyncMailVisibility()

    local zoom = minimap:GetZoom()
    minimap:SetZoom(zoom > 0 and 0 or 1)
    minimap:SetZoom(zoom)
end

function M:RestoreBlizzard()
    local minimap = _G.Minimap
    if not minimap then return end

    minimap:SetParent(_G.MinimapCluster or _G.UIParent)
    minimap:SetFrameStrata("MEDIUM")
    minimap:SetFrameLevel(0)

    if minimap.SetFixedFrameStrata then minimap:SetFixedFrameStrata(false) end
    if minimap.SetFixedFrameLevel then minimap:SetFixedFrameLevel(false) end

    if _G.MinimapCluster then
        _G.MinimapCluster:SetAlpha(1)
        _G.MinimapCluster:EnableMouse(true)
        if _G.MinimapCluster.BorderTop then _G.MinimapCluster.BorderTop:Show() end
        if _G.MinimapCluster.ZoneTextButton then _G.MinimapCluster.ZoneTextButton:Show() end
    end

    local addonComp = _G.AddonCompartmentFrame
    if addonComp then
        addonComp:SetParent(_G.MinimapCluster or _G.UIParent)
    end

    local track = _G.MiniMapTracking or (_G.MinimapCluster and _G.MinimapCluster.Tracking)
    if track then
        if track._rexBg then track._rexBg:Hide() end
        track:SetParent(_G.MinimapCluster or _G.UIParent)
        track:SetAlpha(1)
        track:EnableMouse(true)
    end

    local qb = _G.QueueStatusButton or _G.QueueStatusMinimapButton
    if not qb then
        for _, parent in ipairs({ _G.UIParent, _G.Minimap, _G.MinimapCluster }) do
            if parent then
                for _, child in ipairs({ parent:GetChildren() }) do
                    local cn = child:GetName() or ""
                    if cn:match("QueueStatus") or cn:match("MatchmakingQueue") then
                        qb = child
                        break
                    end
                end
            end
            if qb then break end
        end
    end
    if qb then
        if queueContainer and queueContainer._rexBg then queueContainer._rexBg:Hide() end
        qb:SetParent(_G.MinimapCluster or _G.UIParent)
        qb:SetScale(1)
        qb:SetAlpha(1)
        qb:EnableMouse(true)
    end
    if queueContainer then
        if queueContainer._rexMover then queueContainer._rexMover:Hide() end
        queueContainer:Hide()
    end

    if _G.MinimapBackdrop then _G.MinimapBackdrop:Show(); _G.MinimapBackdrop:SetAlpha(1) end
    if _G.MinimapCompassTexture then _G.MinimapCompassTexture:Show(); _G.MinimapCompassTexture:SetAlpha(1) end

    if minimap.ZoomIn then minimap.ZoomIn:Show(); minimap.ZoomIn:SetAlpha(1) end
    if minimap.ZoomOut then minimap.ZoomOut:Show(); minimap.ZoomOut:SetAlpha(1) end
    if minimap.ZoomHitArea then minimap.ZoomHitArea:Show(); minimap.ZoomHitArea:SetAlpha(1) end

    ShowBlizzardIndicators()

    for _, btn in pairs(indicators) do
        if btn then btn:Hide() end
    end

    if clockBg then clockBg:Hide() end
    if locationFrame then locationFrame:Hide() end
    if clockTicker then clockTicker:Cancel(); clockTicker = nil end

    minimap:SetMaskTexture("Interface\\MINIMAP\\UI-Minimap-Background")
    _G.GetMinimapShape = nil

    if _G.HybridMinimap then
        _G.HybridMinimap.MapCanvas:SetUseMaskTexture(false)
        _G.HybridMinimap.CircleMask:SetTexture("Interface\\MINIMAP\\UI-Minimap-Background")
        _G.HybridMinimap.MapCanvas:SetUseMaskTexture(true)
    end

    minimap:EnableMouseWheel(false)
end

function M:CreateMover()
    if self.Mover then return end

    local minimap = _G.Minimap
    if not minimap then return end

    local mover = CreateFrame("Frame", nil, minimap)
    mover:SetAllPoints(minimap)
    mover:SetFrameLevel(minimap:GetFrameLevel() + 50)
    mover:EnableMouse(true)
    mover:RegisterForDrag("LeftButton")

    mover.Bg = mover:CreateTexture(nil, "BACKGROUND")
    mover.Bg:SetColorTexture(0.2, 0.6, 1, 0.2)
    mover.Bg:SetAllPoints(mover)

    mover.Label = mover:CreateFontString(nil, "OVERLAY")
    mover.Label:SetFont("Fonts\\FRIZQT__.TTF", 9, "OUTLINE")
    mover.Label:SetPoint("CENTER")
    mover.Label:SetText("Minimap")

    mover:SetScript("OnDragStart", function()
        mover.dragged = true
        minimap:SetMovable(true)
        minimap:StartMoving()
    end)

    mover:SetScript("OnDragStop", function()
        minimap:StopMovingOrSizing()
        local point, _, relPoint, x, y = minimap:GetPoint()
        if point then
            M:Save("point", point)
            M:Save("relPoint", relPoint or point)
            M:Save("x", math.floor((x or 0) + 0.5))
            M:Save("y", math.floor((y or 0) + 0.5))
        end
    end)

    mover:SetScript("OnMouseUp", function()
        if mover.dragged then
            mover.dragged = false
            return
        end
        if RexUI.ConfigUI and RexUI.ConfigUI.Open then
            RexUI.ConfigUI:Open()
            if RexUI.ConfigUI.SetCategory then
                RexUI.ConfigUI:SetCategory("Minimap")
            end
        end
    end)

    mover:Hide()
    self.Mover = mover
end

function M:ShowMover()
    if self.Mover then self.Mover:Show() end
    if queueContainer and queueContainer._rexMover then
        queueContainer._rexMover:Show()
    elseif queueContainer then
        local m = CreateFrame("Frame", nil, queueContainer)
        m:SetAllPoints(queueContainer)
        m:SetFrameLevel(queueContainer:GetFrameLevel() + 50)
        m:EnableMouse(true)
        m:RegisterForDrag("LeftButton")
        m.Bg = m:CreateTexture(nil, "BACKGROUND")
        m.Bg:SetColorTexture(0.2, 0.6, 1, 0.3)
        m.Bg:SetAllPoints(m)
        m:SetScript("OnDragStart", function()
            queueContainer:SetMovable(true)
            queueContainer:StartMoving()
        end)
        m:SetScript("OnDragStop", function()
            queueContainer:StopMovingOrSizing()
            local point, _, relPoint, x, y = queueContainer:GetPoint()
            if point then
                M:Save("queuePoint", point)
                M:Save("queueRelPoint", relPoint or point)
                M:Save("queueX", math.floor((x or 0) + 0.5))
                M:Save("queueY", math.floor((y or 0) + 0.5))
            end
        end)
        m:SetScript("OnMouseUp", function()
            if RexUI.ConfigUI and RexUI.ConfigUI.Open then
                RexUI.ConfigUI:Open()
                if RexUI.ConfigUI.SetCategory then
                    RexUI.ConfigUI:SetCategory("Minimap")
                end
            end
        end)
        m:Show()
        queueContainer._rexMover = m
    end
end

function M:HideMover()
    if self.Mover then self.Mover:Hide() end
    if queueContainer and queueContainer._rexMover then
        queueContainer._rexMover:Hide()
    end
end

function M:Update()
    local cfg = self:GetConfig()
    local minimap = _G.Minimap
    if not minimap then return end

    if cfg.enabled == false then
        self:RestoreBlizzard()
        self:HideMover()
        return
    end

    self:Apply(cfg)
    self:CreateMover()

    if RexUI.Unlocked then
        self:ShowMover()
    end
end

function M:Initialize()
    local minimap = _G.Minimap
    if not minimap then return end

    local cfg = self:GetConfig()

    if cfg.enabled ~= false then
        self:Apply(cfg)
        self:CreateMover()
    end

    local combatFrame = CreateFrame("Frame")
    combatFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
    combatFrame:SetScript("OnEvent", function()
        if pendingApply then
            pendingApply = false
            self:Update()
        end
    end)
end

local initFrame = CreateFrame("Frame")
initFrame:RegisterEvent("PLAYER_LOGIN")
initFrame:SetScript("OnEvent", function(self)
    self:UnregisterAllEvents()
    if RexUI.Minimap then
        RexUI.Minimap:Initialize()
    end
end)
