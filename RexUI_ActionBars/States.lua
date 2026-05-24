-- ============================================================
-- RexUI_ActionBars\States.lua
-- Paging fuer Bar1 (Seiten 1-8 per Keybind/Modifier)
-- ============================================================

local AddOnName, ns = ...
local RexUI = _G["RexUI"] or ns.RexUI

local AB = RexUI.ActionBars
if not AB then return end

-- ============================================================
-- AKTUELLER PAGE STATE
-- ============================================================

AB.CurrentPage = 1

local NUM_NORMAL_PAGES = NUM_ACTIONBAR_PAGES or 6
local BUTTONS_PER_PAGE = NUM_ACTIONBAR_BUTTONS or 12

local function GetBonusOffset()
    if C_ActionBar and C_ActionBar.GetBonusBarOffset then
        local ok, offset = pcall(C_ActionBar.GetBonusBarOffset)
        if ok and offset then
            return offset
        end
    end

    if GetBonusBarOffset then
        local ok, offset = pcall(GetBonusBarOffset)
        if ok and offset then
            return offset
        end
    end

    return 0
end

local function GetVehiclePage()
    if C_ActionBar and C_ActionBar.GetVehicleBarIndex then
        local ok, page = pcall(C_ActionBar.GetVehicleBarIndex)
        if ok and page and page > 0 then
            return page
        end
    end

    if GetVehicleBarIndex then
        local ok, page = pcall(GetVehicleBarIndex)
        if ok and page and page > 0 then
            return page
        end
    end

    return 12
end

local function GetOverridePage()
    if C_ActionBar and C_ActionBar.GetOverrideBarIndex then
        local ok, page = pcall(C_ActionBar.GetOverrideBarIndex)
        if ok and page and page > 0 then
            return page
        end
    end

    if GetOverrideBarIndex then
        local ok, page = pcall(GetOverrideBarIndex)
        if ok and page and page > 0 then
            return page
        end
    end

    return 14
end


local function GetTempShapeshiftPage()
    if C_ActionBar and C_ActionBar.GetTempShapeshiftBarIndex then
        local ok, page = pcall(C_ActionBar.GetTempShapeshiftBarIndex)
        if ok and page and page > 0 then
            return page
        end
    end

    if GetTempShapeshiftBarIndex then
        local ok, page = pcall(GetTempShapeshiftBarIndex)
        if ok and page and page > 0 then
            return page
        end
    end

    return NUM_NORMAL_PAGES + 1
end

local function BuildBar1PageConditions()
    local overridePage = GetOverridePage()
    local vehiclePage = GetVehiclePage()
    local shapeshiftPage = GetTempShapeshiftPage()

    return string.format(
        "[overridebar] %d; [vehicleui][possessbar] %d; [shapeshift] %d; [bar:2] 2; [bar:3] 3; [bar:4] 4; [bar:5] 5; [bar:6] 6; [bonusbar:5] 11; 1",
        overridePage,
        vehiclePage,
        shapeshiftPage
    )
end
local function IsActive(name)
    local fn = _G[name] or (C_ActionBar and C_ActionBar[name])
    if fn then
        local ok, active = pcall(fn)
        return ok and active
    end

    return false
end

function AB:GetEffectivePage()
    if IsActive("HasOverrideActionBar") then
        return GetOverridePage(), 0
    end

    if IsActive("HasVehicleActionBar") or IsActive("HasPossessBar") then
        return GetVehiclePage(), 0
    end

    local bonusOffset = GetBonusOffset()

    if bonusOffset and bonusOffset > 0 then
        return NUM_NORMAL_PAGES + bonusOffset, bonusOffset
    end

    local page = GetActionBarPage and GetActionBarPage() or 1
    return page, 0
end

local function ApplyPage(page)
    local bar = AB.Bars["Bar1"]
    if not bar then return end

    local offset = (page - 1) * BUTTONS_PER_PAGE

    for i, btn in ipairs(bar.buttons) do
        local slot = offset + i

        btn.slot = slot
        btn.action = slot
        if not InCombatLockdown() then
            btn:SetID(slot)
            btn:SetAttribute("action", slot)
        end

        if EventRegistry then
            EventRegistry:TriggerEvent("ActionButton.OnActionChanged", btn)
        end
    end

    AB:UpdateAllButtons()

    if AB.PageDisplay then
        AB.PageDisplay:SetText(page)
    end

    if AB.UpdateBar1Bindings then
        AB:UpdateBar1Bindings()
    end
end

-- ============================================================
-- BAR1 KEYBINDS
-- ============================================================

function AB:UpdateBar1Bindings()
    local bar = AB.Bars["Bar1"]
    if not bar or InCombatLockdown() then
        return
    end

    local owner = AB.BindingOwner or bar
    ClearOverrideBindings(owner)

    local seenKeys = {}

    local function bindKeysToButton(bindingName, buttonName)
        for index = 1, select("#", GetBindingKey(bindingName)) do
            local key = select(index, GetBindingKey(bindingName))

            if key and not seenKeys[key] then
                seenKeys[key] = true
                SetOverrideBindingClick(
                    owner,
                    true,
                    key,
                    buttonName,
                    "LeftButton"
                )
            end
        end
    end

    for i, btn in ipairs(bar.buttons or {}) do
        local buttonName = btn and btn:GetName()

        if buttonName then
            bindKeysToButton("ACTIONBUTTON" .. i, buttonName)
            bindKeysToButton("OVERRIDEACTIONBUTTON" .. i, buttonName)
            bindKeysToButton("VEHICLEACTIONBUTTON" .. i, buttonName)
            bindKeysToButton("POSSESSBUTTON" .. i, buttonName)
        end
    end
end

function AB:QueueBar1BindingUpdate()
    if InCombatLockdown() then
        return
    end

    self:UpdateBar1Bindings()

    C_Timer.After(0, function()
        if AB.UpdateBar1Bindings then
            AB:UpdateBar1Bindings()
        end
    end)

    C_Timer.After(0.15, function()
        if AB.UpdateBar1Bindings then
            AB:UpdateBar1Bindings()
        end
    end)
end

-- ============================================================
-- SET PAGE
-- Wechselt Bar1 auf eine andere Actionbar-Seite (1-8).
-- Aendert die Slot-Nummern der Bar1-Buttons live.
-- ============================================================

function AB:SetPage(page)

    page = math.max(1, page)

    if AB.CurrentPage == page then return end

    AB.CurrentPage = page

    ApplyPage(page)
end

-- ============================================================
-- GET PAGE
-- ============================================================

function AB:GetPage()
    return AB.CurrentPage
end

-- ============================================================
-- PAGE DISPLAY (kleiner Text ueber Bar1)
-- Wird in Initialize() erstellt wenn Bar1 existiert
-- ============================================================

function AB:CreatePageDisplay()

    local bar = AB.Bars["Bar1"]
    if not bar then return end

    if AB.PageDisplay then return end

    local fs = bar:CreateFontString(nil, "OVERLAY")
    fs:SetFont(STANDARD_TEXT_FONT, 9, "OUTLINE")
    fs:SetPoint("BOTTOM", bar, "TOP", 0, 2)
    fs:SetTextColor(0.6, 0.6, 0.6, 0.8)
    fs:SetText("1")

    AB.PageDisplay = fs
end

-- ============================================================
-- KEYBIND SUPPORT
-- Registriert ACTIONBAR_PAGE_CHANGED Event und
-- liest Blizzard-seitigen Page-Wechsel (z.B. per
-- GetActionBarPage()) aus.
-- ============================================================

function AB:InitStates()

    AB:CreatePageDisplay()

    -- Blizzard-seitigen Page-State inkl. Bonus/Form-State initial setzen
    local page = AB:GetEffectivePage()
    AB.CurrentPage = page

    if AB.PageDisplay then
        AB.PageDisplay:SetText(page)
    end

    if AB.InitSecurePageDriver then
        AB:InitSecurePageDriver()
    end

    ApplyPage(page)
end


function AB:InitSecurePageDriver()
    local bar = AB.Bars["Bar1"]
    if not bar or not RegisterStateDriver then return end

    if not bar._rexPageDriverScripted then
        bar:SetAttribute("_onstate-page", [[
            local page = tonumber(newstate) or 1
            self:SetAttribute("state", page)

            for i = 1, 12 do
                local button = self:GetFrameRef("button" .. i)
                if button then
                    button:SetAttribute("action", ((page - 1) * 12) + i)
                end
            end
        ]])
        bar._rexPageDriverScripted = true
    end

    RegisterStateDriver(bar, "page", BuildBar1PageConditions())
end
-- ============================================================
-- EVENT: ACTIONBAR_PAGE_CHANGED
-- Wird von Core.lua weitergeleitet
-- ============================================================

function AB:OnPageChanged()

    local page = AB:GetEffectivePage()

    AB.CurrentPage = page

    ApplyPage(page)
end

