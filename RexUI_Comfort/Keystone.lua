-- ============================================================
-- RexUI_Comfort – Keystone.lua
-- Keystone automatisch einsetzen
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

local Keystone = CreateFrame("Frame")

-- ------------------------------------------------------------
-- PROFIL
-- ------------------------------------------------------------

local function IsEnabled()

    local profile = Comfort:GetProfile()
    if not profile then
        return false
    end

    return profile.autoInsertKeystone == true
end

-- ------------------------------------------------------------
-- KEYSTONE
-- ------------------------------------------------------------

local function InsertKeystone()

    if not IsEnabled() then
        return
    end

    RexUI:PrintMessage("Keystone automatisch einsetzen ist vorbereitet, aber noch nicht aktiv.")
end

-- ------------------------------------------------------------
-- EVENTS
-- ------------------------------------------------------------

Keystone:RegisterEvent("CHALLENGE_MODE_START")

Keystone:SetScript("OnEvent", function()
    InsertKeystone()
end)

-- ------------------------------------------------------------
-- REGISTRIERUNG
-- ------------------------------------------------------------

Comfort:RegisterModule("Keystone", Keystone)