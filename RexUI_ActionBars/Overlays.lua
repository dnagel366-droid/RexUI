-- ============================================================
-- RexUI_ActionBars\Overlays.lua
-- Skalierbare Button-Overlays ohne Blizzard-Globals zu killen.
-- ============================================================

local AddOnName, ns = ...
local RexUI = _G["RexUI"] or ns.RexUI

local AB = RexUI and RexUI.ActionBars
if not AB then return end

local nativeOverlayNames = {
    "SpellActivationAlert",
    "NewActionTexture",
    "AssistedCombatHighlightFrame",
    "AssistedCombatRotationFrame",
    "TargetReticleAnimFrame",
    "AutoCastOverlay",
    "AutoCastable",
}

local assistedNextSpellID
local assistedLastSpellID
local assistedLastSpellTime = 0
local assistedNilReads = 0
local ASSISTED_HOLD_TIME = 1.2
local ASSISTED_NIL_READS_TO_CLEAR = 8
local assistedRotationSpells = {}
local refreshAssistedCombatFromBlizzard
local BUTTON_SWIPE_TEXTURE = "Interface\\AddOns\\RexUI\\RexUI_ActionBars\\Media\\highlight-4"

local function ensureRexOverlay(btn, key, r, g, b, a, edgeSize)
    btn.rexOverlays = btn.rexOverlays or {}
    if btn.rexOverlays[key] then return btn.rexOverlays[key] end

    local glow = CreateFrame("Frame", nil, btn, "BackdropTemplate")
    glow:SetFrameLevel(btn:GetFrameLevel() + 4)
    glow:SetBackdrop({
        edgeFile = "Interface\\Buttons\\WHITE8x8",
        edgeSize = RexUI.PixelBorder and RexUI:PixelBorder(edgeSize or 2) or (edgeSize or 2),
    })
    glow:SetBackdropBorderColor(r, g, b, a or 0.95)
    glow:Hide()

    btn.rexOverlays[key] = glow
    return glow
end

local function styleRexOverlay(glow, r, g, b, a)
    if not glow then return end

    glow:SetBackdropBorderColor(r, g, b, a or 0.95)
end
local function positionDash(dash, side, offset, length, thickness, size)
    dash:ClearAllPoints()
    dash:SetSize(length, thickness)

    if side == 1 then
        dash:SetPoint("TOPLEFT", offset, 0)
    elseif side == 2 then
        dash:SetSize(thickness, length)
        dash:SetPoint("TOPRIGHT", 0, -offset)
    elseif side == 3 then
        dash:SetPoint("BOTTOMRIGHT", -offset, 0)
    else
        dash:SetSize(thickness, length)
        dash:SetPoint("BOTTOMLEFT", 0, offset)
    end
end

local function updateMarchingAssist(frame)
    local elapsed = GetTime() * 14
    local size = frame:GetWidth()
    if size <= 0 then return end

    local dashLength = math.max(3, math.floor(size * 0.12))
    local gap = dashLength + 7
    local thickness = RexUI.PixelBorder and RexUI:PixelBorder(1) or 1
    local count = #frame.dashes

    for index, dash in ipairs(frame.dashes) do
        local travel = (elapsed + (index - 1) * gap) % (size * 4)
        local side = math.floor(travel / size) + 1
        local offset = travel % size
        positionDash(dash, side, offset, dashLength, thickness, size)
        dash:SetVertexColor(0.25, 0.65, 1, 1)
        dash:SetAlpha(index <= count and 0.72 or 0)
    end
end

local function ensureAssistMarchingFrame(btn)
    if btn.rexAssistMarching then return btn.rexAssistMarching end

    local frame = CreateFrame("Frame", nil, btn)
    frame:SetFrameLevel(btn:GetFrameLevel() + 8)
    frame:SetAllPoints(btn)
    frame.dashes = {}

    for i = 1, 12 do
        local dash = frame:CreateTexture(nil, "OVERLAY", nil, 7)
        dash:SetColorTexture(0.25, 0.75, 1, 1)
        dash:SetBlendMode("ADD")
        frame.dashes[i] = dash
    end

    frame:SetScript("OnUpdate", updateMarchingAssist)
    frame:Hide()
    btn.rexAssistMarching = frame
    return frame
end

local function updateButtonSwipe(frame)
    local width = frame:GetWidth()
    if width <= 0 then return end

    local sweepWidth = math.max(7, math.floor(width * 0.42))
    local travel = (GetTime() * 32) % (width + sweepWidth)
    frame.sweep:ClearAllPoints()
    frame.sweep:SetPoint("TOPLEFT", frame, "TOPLEFT", travel - sweepWidth, 0)
    frame.sweep:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", travel - sweepWidth, 0)
    frame.sweep:SetWidth(sweepWidth)
end

local function ensureButtonSwipeFrame(btn)
    if btn.rexButtonSwipe then return btn.rexButtonSwipe end

    local frame = CreateFrame("Frame", nil, btn)
    frame:SetFrameLevel(btn:GetFrameLevel() + 7)
    frame:SetAllPoints(btn.icon or btn)
    if frame.SetClipsChildren then
        frame:SetClipsChildren(true)
    end

    frame.sweep = frame:CreateTexture(nil, "OVERLAY", nil, 7)
    frame.sweep:SetTexture(BUTTON_SWIPE_TEXTURE)
    frame.sweep:SetVertexColor(0.65, 0.95, 1, 0.50)
    frame.sweep:SetBlendMode("ADD")

    frame:SetScript("OnUpdate", updateButtonSwipe)
    frame:Hide()
    btn.rexButtonSwipe = frame
    return frame
end

local function isRexActionButton(btn)
    return btn and (
        btn.rexBarKey
        or btn.stanceIndex
        or btn.petIndex
        or btn:GetName() and string.match(btn:GetName(), "^RexUI_")
    )
end

local function hideNativeFrame(frame)
    if not frame then return end

    if frame.SetAlpha then pcall(frame.SetAlpha, frame, 0) end
    if frame.Hide then pcall(frame.Hide, frame) end
    if frame.EnableMouse then pcall(frame.EnableMouse, frame, false) end

    if frame.GetRegions then
        for i = 1, frame:GetNumRegions() do
            local region = select(i, frame:GetRegions())
            if region then
                if region.SetAlpha then pcall(region.SetAlpha, region, 0) end
                if region.Hide then pcall(region.Hide, region) end
            end
        end
    end

    if frame.GetChildren then
        for i = 1, frame:GetNumChildren() do
            hideNativeFrame(select(i, frame:GetChildren()))
        end
    end
end

local function getButtonSpellID(btn)
    if not btn then return nil end

    if btn.GetSpellId then
        local ok, spellID = pcall(btn.GetSpellId, btn)
        if ok and spellID then
            return spellID
        end
    end

    if btn.spellID then
        return btn.spellID
    end

    if not btn.slot then return nil end

    local actionType, id = GetActionInfo(btn.slot)
    if actionType == "spell" then
        return id
    end

    if actionType == "macro" and GetMacroSpell then
        return GetMacroSpell(id)
    end
end

local function rebuildAssistedRotationSpells()
    wipe(assistedRotationSpells)

    if AssistedCombatManager and AssistedCombatManager.rotationSpells then
        local foundSpells = false
        for spellID, active in pairs(AssistedCombatManager.rotationSpells) do
            if active then
                assistedRotationSpells[spellID] = true
                foundSpells = true
            end
        end

        if foundSpells then
            return
        end
    end

    if not C_AssistedCombat or not C_AssistedCombat.GetRotationSpells then
        return
    end

    local ok, spells = pcall(C_AssistedCombat.GetRotationSpells)
    if not ok or not spells then
        return
    end

    for _, spellID in ipairs(spells) do
        assistedRotationSpells[spellID] = true
    end
end

local function getButtonAssistedSpellID(btn)
    local id = getButtonSpellID(btn)
    if not id then return nil end

    if AssistedCombatManager and AssistedCombatManager.IsRotationSpell then
        local ok, isRotationSpell = pcall(
            AssistedCombatManager.IsRotationSpell,
            AssistedCombatManager,
            id
        )
        if ok and isRotationSpell then
            return id
        end
    end

    return assistedRotationSpells[id] and id or nil
end
local function isAssistedCombatActionButton(btn)
    if not btn or not btn.slot then return false end

    local actionType, _, subType = GetActionInfo(btn.slot)
    return actionType == "spell" and subType == "assistedcombat"
end

local function forEachRexActionButton(callback)
    local seen = {}

    for _, bar in pairs(AB.Bars or {}) do
        for _, btn in ipairs(bar.buttons or {}) do
            if btn and not seen[btn] then
                seen[btn] = true
                callback(btn)
            end
        end
    end

    for _, btn in pairs(AB.Buttons or {}) do
        if btn and not seen[btn] then
            seen[btn] = true
            callback(btn)
        end
    end
end

local function hasAssistedCombatActionButton()
    local found = false
    forEachRexActionButton(function(btn)
        if isAssistedCombatActionButton(btn) then
            found = true
        end
    end)

    return found
end

local function setAssistedStateForSpell(spellID)
    assistedNextSpellID = spellID

    forEachRexActionButton(function(btn)
        local btnSpellID = getButtonAssistedSpellID(btn)
        local active = spellID and btnSpellID == spellID or false

        btn.rexAssistActive = active == true
        btn.rexAssistAlternative = false

        local cfg = btn.rexBarKey and AB:GetConfig(btn.rexBarKey) or AB:GetConfig("Defaults")
        AB:UpdateButtonOverlays(btn, cfg)
    end)
end

local function isAssistedCombatActive()
    if GetCVarBool and GetCVarBool("assistedCombatHighlight") then
        return true
    end

    if C_ActionBar and C_ActionBar.HasAssistedCombatActionButtons then
        local ok, hasButtons = pcall(C_ActionBar.HasAssistedCombatActionButtons)
        return ok and hasButtons == true
    end

    return false
end

local function suppressNativeOverlay(btn, name)
    local frame = btn and btn[name]
    if not frame then return end

    btn.rexOverlayStates = btn.rexOverlayStates or {}

    if not frame._rexSuppressed then
        frame._rexSuppressed = true

        frame:HookScript("OnShow", function(self)
            btn.rexOverlayStates[name] = true
            self._rexSuppressing = true
            hideNativeFrame(self)
            self._rexSuppressing = nil

            C_Timer.After(0, function()
                if AB.UpdateButtonOverlays then
                    local cfg = btn.rexBarKey and AB:GetConfig(btn.rexBarKey) or AB:GetConfig("Defaults")
                    AB:UpdateButtonOverlays(btn, cfg)
                end
            end)
        end)

        frame:HookScript("OnHide", function(self)
            if self._rexSuppressing then return end

            btn.rexOverlayStates[name] = false
            C_Timer.After(0, function()
                if AB.UpdateButtonOverlays then
                    local cfg = btn.rexBarKey and AB:GetConfig(btn.rexBarKey) or AB:GetConfig("Defaults")
                    AB:UpdateButtonOverlays(btn, cfg)
                end
            end)
        end)
    end

    if frame.IsShown and frame:IsShown() then
        btn.rexOverlayStates[name] = true
        frame._rexSuppressing = true
        hideNativeFrame(frame)
        frame._rexSuppressing = nil
    else
        hideNativeFrame(frame)
    end
end

function AB:RefreshAssistedCombatOverlays(force)
    refreshAssistedCombatFromBlizzard(force)
end

function AB:UpdateButtonOverlays(btn, cfg)
    if not btn or not cfg then return end

    local inset = cfg.overlayInset or -6
    local showProcGlow = cfg.showProcGlow ~= false
    local showAssisted = cfg.showAssistedCombat ~= false
    local showNewAction = cfg.showNewAction ~= false
    local spellID = getButtonSpellID(btn)
    local states = btn.rexOverlayStates or {}

    for _, regionName in ipairs({
        "Border",
        "BorderShadow",
        "SpellHighlightTexture",
        "HighlightTexture",
        "NewActionTexture",
        "Flash",
        "AutoCastable",
    }) do
        hideNativeFrame(btn[regionName])
    end

    if btn.Flash then
        btn.Flash:SetTexture(nil)
    end

    if C_SpellActivationOverlay
        and C_SpellActivationOverlay.IsSpellOverlayed
        and spellID then
        btn.rexProcActive = C_SpellActivationOverlay.IsSpellOverlayed(spellID) == true
    end

    for _, name in ipairs(nativeOverlayNames) do
        suppressNativeOverlay(btn, name)
    end

    local procGlow = ensureRexOverlay(btn, "proc", 0.15, 0.65, 1, 0.95, 2)
    procGlow:Hide()

    local procSwipe = ensureButtonSwipeFrame(btn)
    procSwipe:ClearAllPoints()
    procSwipe:SetAllPoints(btn.icon or btn)
    procSwipe:SetShown(showProcGlow and btn.rexProcActive == true)

    local assistGlow = ensureRexOverlay(btn, "assist", 0.20, 0.60, 0.95, 0.90, 2)
    assistGlow:Hide()
    local assistActive = showAssisted and btn.rexAssistActive == true

    if btn.rexAssistSwipe then
        btn.rexAssistSwipe:Hide()
    end

    local assistMarching = ensureAssistMarchingFrame(btn)
    assistMarching:ClearAllPoints()
    assistMarching:SetPoint("TOPLEFT", btn, "TOPLEFT", 1, -1)
    assistMarching:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", -1, 1)
    assistMarching:SetShown(assistActive)

    local newActionGlow = ensureRexOverlay(btn, "newAction", 1, 1, 1, 0.85, 1)
    newActionGlow:ClearAllPoints()
    newActionGlow:SetPoint("TOPLEFT", btn, "TOPLEFT", inset + 2, -(inset + 2))
    newActionGlow:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", -(inset + 2), inset + 2)
    newActionGlow:SetShown(showNewAction and states.NewActionTexture == true)

    if AB.Cooldowns and AB.Cooldowns.Style and btn.cooldown then
        AB.Cooldowns:Style(btn, cfg)
    end
end

function AB:UpdateAllButtonOverlays()
    for _, btn in pairs(AB.Buttons or {}) do
        local cfg = btn.rexBarKey and AB:GetConfig(btn.rexBarKey) or AB:GetConfig("Defaults")
        AB:UpdateButtonOverlays(btn, cfg)
    end
end

local function setProcState(spellID, active)
    if not spellID then return end

    for _, btn in pairs(AB.Buttons or {}) do
        local btnSpellID = getButtonSpellID(btn)
        if btnSpellID == spellID then
            btn.rexProcActive = active == true
            local cfg = btn.rexBarKey and AB:GetConfig(btn.rexBarKey) or AB:GetConfig("Defaults")
            AB:UpdateButtonOverlays(btn, cfg)
        end
    end
end

local function getBlizzardAssistedSpellID()
    if not isAssistedCombatActive() then
        if assistedLastSpellID and UnitAffectingCombat and UnitAffectingCombat("player") then
            assistedNilReads = math.min(assistedNilReads + 1, ASSISTED_NIL_READS_TO_CLEAR)
            if assistedNilReads < ASSISTED_NIL_READS_TO_CLEAR then
                return assistedLastSpellID
            end
        end

        assistedLastSpellID = nil
        assistedLastSpellTime = 0
        assistedNilReads = 0
        return nil
    end

    -- Blizzard's manager uses its own visible-button candidate list. RexUI bars are
    -- detached from those event frames, so query the recommendation directly for
    -- our visual overlay without replacing Blizzard's manager logic.
    if C_AssistedCombat and C_AssistedCombat.GetNextCastSpell then
        local ok, spellID = pcall(C_AssistedCombat.GetNextCastSpell, false)
        if ok and type(spellID) == "number" then
            assistedLastSpellID = spellID
            assistedLastSpellTime = GetTime()
            assistedNilReads = 0
            return spellID
        end
    end

    if assistedLastSpellID and (GetTime() - assistedLastSpellTime) <= ASSISTED_HOLD_TIME then
        return assistedLastSpellID
    end

    assistedNilReads = assistedNilReads + 1
    if assistedLastSpellID and assistedNilReads < ASSISTED_NIL_READS_TO_CLEAR then
        return assistedLastSpellID
    end

    assistedLastSpellID = nil
    assistedLastSpellTime = 0
    assistedNilReads = 0
    return nil
end
function refreshAssistedCombatFromBlizzard(force)
    local spellID = getBlizzardAssistedSpellID()
    if not force and spellID == assistedNextSpellID then
        return
    end

    setAssistedStateForSpell(spellID)
end

local function installAssistedCombatOnUpdateOverride()
    if not AssistedCombatManager or AssistedCombatManager._rexOnUpdateOverride then return end
    if not C_AssistedCombat or not C_AssistedCombat.GetNextCastSpell then return end

    AssistedCombatManager._rexOnUpdateOverride = true
    AssistedCombatManager.OnUpdate = function(self, elapsed)
        self.updateTimeLeft = (self.updateTimeLeft or 0) - elapsed
        if self.updateTimeLeft > 0 then
            return
        end

        local rate = self.GetUpdateRate and self:GetUpdateRate() or 0.12
        self.updateTimeLeft = math.max(0.05, math.min(rate or 0.12, 1))

        local ok, spellID = pcall(C_AssistedCombat.GetNextCastSpell, false)
        if not ok then
            spellID = nil
        end

        if spellID ~= self.lastNextCastSpellID then
            self.lastNextCastSpellID = spellID
            if self.UpdateAllAssistedHighlightFramesForSpell then
                self:UpdateAllAssistedHighlightFramesForSpell(spellID)
            end
            if EventRegistry then
                EventRegistry:TriggerEvent("AssistedCombatManager.OnAssistedHighlightSpellChange")
            end
        end
    end
end
local eventFrame = CreateFrame("Frame")
eventFrame:RegisterEvent("SPELL_ACTIVATION_OVERLAY_GLOW_SHOW")
eventFrame:RegisterEvent("SPELL_ACTIVATION_OVERLAY_GLOW_HIDE")
eventFrame:RegisterEvent("SPELLS_CHANGED")
eventFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
eventFrame:RegisterEvent("ACTIONBAR_SLOT_CHANGED")
eventFrame:RegisterEvent("UPDATE_SHAPESHIFT_FORM")
eventFrame:RegisterEvent("UPDATE_SHAPESHIFT_FORMS")
eventFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
eventFrame:RegisterEvent("PLAYER_REGEN_DISABLED")
eventFrame:SetScript("OnEvent", function(_, event, arg1)
    if event == "SPELL_ACTIVATION_OVERLAY_GLOW_SHOW" or event == "SPELL_ACTIVATION_OVERLAY_GLOW_HIDE" then
        setProcState(arg1, event == "SPELL_ACTIVATION_OVERLAY_GLOW_SHOW")
        refreshAssistedCombatFromBlizzard()
        return
    end

    if event == "SPELLS_CHANGED" or event == "PLAYER_ENTERING_WORLD" then
        rebuildAssistedRotationSpells()
    end

    refreshAssistedCombatFromBlizzard(event == "ACTIONBAR_SLOT_CHANGED")
end)

installAssistedCombatOnUpdateOverride()

if EventRegistry then
    EventRegistry:RegisterCallback("AssistedCombatManager.RotationSpellsUpdated", function()
        rebuildAssistedRotationSpells()
        refreshAssistedCombatFromBlizzard()
    end)

    EventRegistry:RegisterCallback("AssistedCombatManager.OnAssistedHighlightSpellChange", function()
        refreshAssistedCombatFromBlizzard()
    end)

    EventRegistry:RegisterCallback("AssistedCombatManager.OnSetUseAssistedHighlight", function()
        refreshAssistedCombatFromBlizzard()
    end)

    EventRegistry:RegisterCallback("ActionButton.OnActionChanged", function()
        if C_Timer then
            C_Timer.After(0, function()
                refreshAssistedCombatFromBlizzard(true)
            end)
        else
            refreshAssistedCombatFromBlizzard(true)
        end
    end)
end


if AssistedCombatManager and AssistedCombatManager.UpdateAllAssistedHighlightFramesForSpell and hooksecurefunc then
    hooksecurefunc(AssistedCombatManager, "UpdateAllAssistedHighlightFramesForSpell", function()
        C_Timer.After(0, function()
            refreshAssistedCombatFromBlizzard()
        end)
    end)
end

if AssistedCombatManager and AssistedCombatManager.SetAssistedHighlightFrameShown and hooksecurefunc then
    hooksecurefunc(AssistedCombatManager, "SetAssistedHighlightFrameShown", function(_, actionButton)
        if isRexActionButton(actionButton) and actionButton.AssistedCombatHighlightFrame then
            hideNativeFrame(actionButton.AssistedCombatHighlightFrame)
        end
    end)
end

eventFrame:SetScript("OnUpdate", function(self, elapsed)
    self.elapsed = (self.elapsed or 0) + elapsed

    local rate = 0.12
    if AssistedCombatManager and AssistedCombatManager.GetUpdateRate then
        rate = AssistedCombatManager:GetUpdateRate() or rate
    elseif GetCVar then
        rate = tonumber(GetCVar("assistedCombatIconUpdateRate")) or rate
    end
    rate = math.max(0.05, math.min(rate, 1))

    if self.elapsed < rate then
        return
    end

    self.elapsed = 0
    refreshAssistedCombatFromBlizzard()
end)