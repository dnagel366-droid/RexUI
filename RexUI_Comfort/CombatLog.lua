-- ============================================================
-- RexUI_Comfort – CombatLog.lua
-- Automatisches Kampflog für Raid und Mythic+
-- ============================================================

local ADDON_NAME, ns = ...

local RexUI =
    ns.RexUI

if not RexUI
or not RexUI.Comfort then
    return
end

local Comfort =
    RexUI.Comfort

-- ------------------------------------------------------------
-- LOKALE VARIABLEN
-- ------------------------------------------------------------

local CombatLog = CreateFrame("Frame")
local lastState = nil

-- ------------------------------------------------------------
-- PROFIL
-- ------------------------------------------------------------

local function GetMode()

    local profile = Comfort:GetProfile()
    if not profile then
        return "OFF"
    end

    return profile.combatLogMode or "OFF"
end

-- ------------------------------------------------------------
-- INSTANZ PRÜFEN
-- ------------------------------------------------------------

local function ShouldEnableLog()

    local mode = GetMode()

    if mode == "OFF" then
        return false
    end

    local inInstance, instanceType = IsInInstance()

    if not inInstance then
        return false
    end

    local _, _, difficultyID = GetInstanceInfo()

    local isRaid = instanceType == "raid"
    local isMythicPlus = C_ChallengeMode and C_ChallengeMode.GetActiveKeystoneInfo and C_ChallengeMode.GetActiveKeystoneInfo()

    if mode == "RAID" and isRaid then
        return true
    end

    if mode == "MPLUS" and isMythicPlus then
        return true
    end

    if mode == "BOTH" and (isRaid or isMythicPlus) then
        return true
    end

    return false
end

-- ------------------------------------------------------------
-- KAMPFLOG AKTUALISIEREN
-- ------------------------------------------------------------

local function UpdateCombatLog()

    local enabled = ShouldEnableLog()

    if lastState == enabled then
        return
    end

    lastState = enabled

    LoggingCombat(enabled)

    if enabled then
        RexUI:PrintMessage("Kampflog aktiviert.")
    else
        RexUI:PrintMessage("Kampflog deaktiviert.")
    end
end

-- ------------------------------------------------------------
-- EVENTS
-- ------------------------------------------------------------

CombatLog:RegisterEvent("PLAYER_ENTERING_WORLD")
CombatLog:RegisterEvent("ZONE_CHANGED_NEW_AREA")
CombatLog:RegisterEvent("CHALLENGE_MODE_START")
CombatLog:RegisterEvent("CHALLENGE_MODE_COMPLETED")

CombatLog:SetScript("OnEvent", function()
    C_Timer.After(1, function()
        UpdateCombatLog()
    end)
end)

-- ------------------------------------------------------------
-- REGISTRIERUNG
-- ------------------------------------------------------------

Comfort:RegisterModule("CombatLog", CombatLog)