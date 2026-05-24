-- ============================================================
-- RexUI_ActionBars\Core.lua
-- Modulstart, Events und combat-sichere Deferred-Tasks.
-- ============================================================

local AddOnName, ns = ...
local RexUI = _G["RexUI"] or ns.RexUI

RexUI.ActionBars = RexUI.ActionBars or {}
local AB = RexUI.ActionBars

AB.Bars = AB.Bars or {}
AB.Buttons = AB.Buttons or {}
AB.Deferred = AB.Deferred or {}
AB.frame = AB.frame or CreateFrame("Frame")
AB.BindingOwner = AB.BindingOwner or CreateFrame("Frame", "RexUI_ActionBarBindOwner", UIParent)
AB.BindingOwner:SetSize(1, 1)
AB.BindingOwner:Show()
AB.HiddenFrame = AB.HiddenFrame or CreateFrame("Frame", nil, UIParent)
AB.HiddenFrame:SetSize(1, 1)
AB.HiddenFrame:SetPoint("BOTTOM", UIParent, "BOTTOM", 0, 0)
AB.HiddenFrame:Hide()

function AB:PatchActionButtonEventFrames()
    local eventFrames = {"ActionBarButtonEventsFrame", "MultiActionBar_ButtonEventsFrame"}
    for _, name in ipairs(eventFrames) do
        local frame = _G[name]
        if frame and frame.UnregisterAllEvents then
            securecall(frame.UnregisterAllEvents, frame)
            securecall(frame.SetScript, frame, "OnEvent", nil)
        end
    end
end

function AB:DetachNativeActionButton(btn)
    if not btn then return end

    securecall(btn.UnregisterAllEvents, btn)
    securecall(btn.SetScript, btn, "OnEvent", nil)
    securecall(btn.SetScript, btn, "OnUpdate", nil)
end

function AB:RunOutOfCombat(key, callback)
    if not InCombatLockdown() then
        callback()
        return
    end

    self.Deferred[key or callback] = callback
end

function AB:FlushDeferred()
    if InCombatLockdown() then return end

    local pending = self.Deferred
    self.Deferred = {}

    for _, callback in pairs(pending) do
        callback()
    end
end

function AB:HideBlizzardBars()
    if InCombatLockdown() then
        self:RunOutOfCombat("HideBlizzardBars", function()
            AB:HideBlizzardBars()
        end)
        return
    end

    local function disableBlizzardButton(button)
        if not button then return end

        securecall(button.UnregisterAllEvents, button)
        securecall(button.SetScript, button, "OnEvent", nil)
        securecall(button.SetScript, button, "OnUpdate", nil)
        securecall(button.SetAlpha, button, 0)
        securecall(button.EnableMouse, button, false)
        securecall(button.Hide, button)
    end

    local function disableBlizzardBarButtons(frameName, frame)
        if frame and frame.actionButtons and type(frame.actionButtons) == "table" then
            for _, button in pairs(frame.actionButtons) do
                disableBlizzardButton(button)
            end
        end

        if frameName then
            for i = 1, 12 do
                disableBlizzardButton(_G[frameName .. "Button" .. i])
            end
        end
    end

    local function disableNamedButtons(prefix, count)
        for i = 1, count do
            disableBlizzardButton(_G[prefix .. i])
        end
    end

    local function hideFrame(frame, frameName)
        if not frame then return end

        securecall(frame.SetParent, frame, AB.HiddenFrame)
        securecall(frame.Hide, frame)
        securecall(frame.SetAlpha, frame, 0)
        securecall(frame.EnableMouse, frame, false)

        if frame.Selection then
            securecall(frame.Selection.Hide, frame.Selection)
            securecall(frame.Selection.SetAlpha, frame.Selection, 0)
        end

        if frame.EndCaps then securecall(frame.EndCaps.Hide, frame.EndCaps) end
        if frame.BorderArt then securecall(frame.BorderArt.Hide, frame.BorderArt) end
        if frame.ArtContainer then securecall(frame.ArtContainer.Hide, frame.ArtContainer) end

        if frame.actionButtons and type(frame.actionButtons) == "table" then
            for _, button in pairs(frame.actionButtons) do
                disableBlizzardButton(button)
            end
        end
    end

    local function hideProtectedOverrideFrame(frame)
        if not frame then return end

        securecall(frame.SetParent, frame, AB.HiddenFrame)
        securecall(frame.Hide, frame)
        securecall(frame.SetAlpha, frame, 0)
        securecall(frame.EnableMouse, frame, false)
    end

    local frameNames = {
        "MainActionBar",
        "MainMenuBar",
        "MainMenuBarArtFrame",
        "MainMenuExpBar",
        "MainMenuBarMaxLevelBar",
        "StatusTrackingBarManager",
        "MicroButtonAndBagsBar",
        "MultiBarBottomLeft",
        "MultiBarBottomRight",
        "MultiBarLeft",
        "MultiBarRight",
        "StanceBar",
        "PetActionBar",
    }

    for _, name in ipairs(frameNames) do
        hideFrame(_G[name], name)
    end

    hideProtectedOverrideFrame(OverrideActionBar)
    hideProtectedOverrideFrame(PossessActionBar)
    hideProtectedOverrideFrame(VehicleMenuBar)

    if _G.ActionBarController then
        _G.ActionBarController:UnregisterAllEvents()
    end
end

function AB:IsOverrideActive()
    local checks = {
        "HasOverrideActionBar",
        "HasVehicleActionBar",
        "HasPossessBar",
    }

    for _, name in ipairs(checks) do
        local fn = _G[name]
        if fn then
            local ok, active = pcall(fn)
            if ok and active then
                return true
            end
        end
    end

    return false
end

function AB:UpdateOverrideVisibility()
    if InCombatLockdown() then
        self:RunOutOfCombat("UpdateOverrideVisibility", function()
            AB:UpdateOverrideVisibility()
        end)
        return
    end

    local overrideActive = self:IsOverrideActive()

    for barKey, bar in pairs(self.Bars or {}) do
        if overrideActive then
            if barKey == "Bar1" then
                local cfg = self.GetConfig and self:GetConfig(barKey)
                bar:SetShown(not cfg or cfg.enabled ~= false)
            else
                bar:Hide()
            end
        else
            local cfg = self.GetConfig and self:GetConfig(barKey)
            bar:SetShown(not cfg or cfg.enabled ~= false)
        end
    end

    if overrideActive then
        pcall(self.HideBlizzardBars, self)

        local frames = {
            ExtraAbilityContainer,
        }

        for _, frame in ipairs(frames) do
            if frame then
                pcall(frame.SetParent, frame, UIParent)
                pcall(frame.SetScale, frame, 1)
                pcall(frame.SetAlpha, frame, 1)
                pcall(frame.Show, frame)
            end
        end
    end
end

function AB:LoadProfileSettings()
    local profile = RexUI:GetProfile()
    if not profile then return end

    profile.actionbars = profile.actionbars or {}

    local function clampNumber(value, minValue, maxValue, fallback, integer)
        value = tonumber(value)

        if not value then
            return fallback
        end

        value = math.max(minValue, math.min(maxValue, value))

        if integer then
            value = math.floor(value + 0.5)
        end

        return value
    end

    local function sanitizeBarData(barKey, savedData)
        if type(savedData) ~= "table" then
            profile.actionbars[barKey] = nil
            return nil
        end

        local validPoints = {
            TOPLEFT = true,
            TOP = true,
            TOPRIGHT = true,
            LEFT = true,
            CENTER = true,
            RIGHT = true,
            BOTTOMLEFT = true,
            BOTTOM = true,
            BOTTOMRIGHT = true,
        }

        savedData.slots = clampNumber(savedData.slots or savedData.buttons, 1, 12, nil, true)
        savedData.buttons = savedData.slots
        savedData.buttonSize = clampNumber(savedData.buttonSize, 20, 60, nil, true)
        savedData.spacing = clampNumber(savedData.spacing, 0, 20, nil, true)
        savedData.scale = clampNumber(savedData.scale, 0.5, 2, nil, false)
        savedData.alpha = clampNumber(savedData.alpha, 0.05, 1, nil, false)
        savedData.rows = clampNumber(savedData.rows, 1, 12, nil, true)

        if savedData.x ~= nil then
            savedData.x = clampNumber(savedData.x, -5000, 5000, 0, true)
        end

        if savedData.y ~= nil then
            savedData.y = clampNumber(savedData.y, -5000, 5000, 0, true)
        end

        if savedData.enabled ~= nil then
            savedData.enabled = savedData.enabled == true
        end

        if savedData.vertical ~= nil then
            savedData.vertical = savedData.vertical == true
        end

        if savedData.mouseover ~= nil then
            savedData.mouseover = savedData.mouseover == true
        end

        if savedData.point ~= nil and not validPoints[savedData.point] then
            savedData.point = nil
        end

        if savedData.relPoint ~= nil and not validPoints[savedData.relPoint] then
            savedData.relPoint = nil
        end

        return savedData
    end

    for barKey, savedData in pairs(profile.actionbars) do
        if AB.Config and AB.Config[barKey] then
            savedData = sanitizeBarData(barKey, savedData)

            if savedData then
                for key, value in pairs(savedData) do
                    if value ~= nil then
                        AB.Config[barKey][key] = value
                    end
                end
            end
        end
    end
end

function AB:Initialize()
	if self.initialized then return end
	self.initialized = true

	-- self:PatchActionButtonEventFrames()
	self:HideBlizzardBars()
    self:LoadProfileSettings()

    for _, entry in ipairs(AB.BarRegistry or {}) do
        local cfg = AB:GetConfig(entry.key)

        if cfg.enabled then
            AB:CreateBar(entry.key, cfg, entry.offset)

            local bar = AB.Bars[entry.key]
            if bar and cfg.mouseover and AB.Mouseover and AB.Mouseover.Apply then
                AB.Mouseover:Apply(bar)
            end
        end
    end

    if AB.LayoutAllBars then
        AB:LayoutAllBars()
    end

    if AB.InitStates then
        AB:InitStates()
    end

    if AB.UpdateAllButtons then
        AB:UpdateAllButtons()
    end

    if AB.UpdateAllButtonOverlays then
        AB:UpdateAllButtonOverlays()
    end

    AB:UpdateOverrideVisibility()

    C_Timer.After(0, function() AB:HideBlizzardBars() end)
    C_Timer.After(2, function() AB:HideBlizzardBars() end)
    C_Timer.After(2.1, function() AB:UpdateOverrideVisibility() end)

    print("|cFF00FFFF[RexUI]|r ActionBars geladen.")
end

AB.frame:RegisterEvent("PLAYER_LOGIN")
AB.frame:RegisterEvent("ACTIONBAR_SLOT_CHANGED")
AB.frame:RegisterEvent("ACTIONBAR_UPDATE_STATE")
AB.frame:RegisterEvent("ACTIONBAR_UPDATE_USABLE")
AB.frame:RegisterEvent("ACTIONBAR_UPDATE_COOLDOWN")
AB.frame:RegisterEvent("ACTIONBAR_PAGE_CHANGED")
AB.frame:RegisterEvent("UPDATE_BINDINGS")
AB.frame:RegisterEvent("PLAYER_ENTERING_WORLD")
AB.frame:RegisterEvent("PLAYER_REGEN_ENABLED")
AB.frame:RegisterEvent("UPDATE_OVERRIDE_ACTIONBAR")
AB.frame:RegisterEvent("UPDATE_VEHICLE_ACTIONBAR")
AB.frame:RegisterEvent("UPDATE_POSSESS_BAR")
AB.frame:RegisterEvent("UPDATE_BONUS_ACTIONBAR")
AB.frame:RegisterEvent("UPDATE_SHAPESHIFT_FORM")
AB.frame:RegisterEvent("UPDATE_SHAPESHIFT_FORMS")
AB.frame:RegisterEvent("UNIT_ENTERED_VEHICLE")
AB.frame:RegisterEvent("UNIT_EXITED_VEHICLE")
AB.frame:RegisterUnitEvent("UNIT_SPELLCAST_START", "player")
AB.frame:RegisterUnitEvent("UNIT_SPELLCAST_STOP", "player")
AB.frame:RegisterUnitEvent("UNIT_SPELLCAST_FAILED", "player")
AB.frame:RegisterUnitEvent("UNIT_SPELLCAST_INTERRUPTED", "player")
AB.frame:RegisterUnitEvent("UNIT_SPELLCAST_CHANNEL_START", "player")
AB.frame:RegisterUnitEvent("UNIT_SPELLCAST_CHANNEL_STOP", "player")
AB.frame:RegisterUnitEvent("UNIT_SPELLCAST_DELAYED", "player")
AB.frame:RegisterUnitEvent("UNIT_SPELLCAST_CHANNEL_UPDATE", "player")

AB.frame:SetScript("OnEvent", function(_, event, unit)
    if event == "PLAYER_LOGIN" then
        AB:Initialize()
        return
    end

    C_Timer.After(0, function()
        if not AB.UpdateAllButtons then return end

        if event == "PLAYER_REGEN_ENABLED" then
            AB:FlushDeferred()
            AB:UpdateAllButtons()

            if AB.UpdateAllButtonOverlays then
                AB:UpdateAllButtonOverlays()
            end

            if AB.QueueBar1BindingUpdate then
                AB:QueueBar1BindingUpdate()
            elseif AB.UpdateBar1Bindings then
                AB:UpdateBar1Bindings()
            end

            AB:UpdateOverrideVisibility()
            return
        end

        if event == "ACTIONBAR_PAGE_CHANGED" then
            if AB.OnPageChanged then
                AB:OnPageChanged()
            end
            return
        end

        if event == "UPDATE_BINDINGS" then
            if AB.QueueBar1BindingUpdate then
                AB:QueueBar1BindingUpdate()
            elseif AB.UpdateBar1Bindings then
                AB:UpdateBar1Bindings()
            end

            AB:UpdateAllButtons()
            return
        end

        -- Cast-Events: Blizzard secure buttons zeigen Cast-Balken selbst
        if event == "UNIT_SPELLCAST_START"
        or event == "UNIT_SPELLCAST_CHANNEL_START"
        or event == "UNIT_SPELLCAST_DELAYED"
        or event == "UNIT_SPELLCAST_CHANNEL_UPDATE" then
            return
        end

        if event == "UNIT_SPELLCAST_STOP"
        or event == "UNIT_SPELLCAST_FAILED"
        or event == "UNIT_SPELLCAST_INTERRUPTED"
        or event == "UNIT_SPELLCAST_CHANNEL_STOP" then
            return
        end

        if event == "ACTIONBAR_UPDATE_COOLDOWN" then
            if AB.UpdateAllButtons then
                AB:UpdateAllButtons()
            end
            return
        end

        if event == "UPDATE_OVERRIDE_ACTIONBAR"
        or event == "UPDATE_VEHICLE_ACTIONBAR"
        or event == "UPDATE_POSSESS_BAR"
        or event == "UPDATE_BONUS_ACTIONBAR"
        or event == "UPDATE_SHAPESHIFT_FORM"
        or event == "UPDATE_SHAPESHIFT_FORMS"
        or event == "UNIT_ENTERED_VEHICLE"
        or event == "UNIT_EXITED_VEHICLE"
        or event == "PLAYER_ENTERING_WORLD" then
            AB:HideBlizzardBars()
            if AB.OnPageChanged then
                AB:OnPageChanged()
            end
            AB:UpdateOverrideVisibility()
            if AB.QueueBar1BindingUpdate then
                AB:QueueBar1BindingUpdate()
            end
            AB:UpdateAllButtons()
            return
        end

        AB:UpdateAllButtons()
    end)
end)





