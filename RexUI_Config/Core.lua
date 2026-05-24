-- ============================================================
-- RexUI_Config – Core.lua
-- Konfigurationssystem
-- ============================================================

local RexUI = _G["RexUI"]

if not RexUI then
    return
end

RexUI.ConfigUI = {}
local ConfigUI = RexUI.ConfigUI

-- ------------------------------------------------------------
-- LOKALE VARIABLEN
-- ------------------------------------------------------------

ConfigUI.Window = nil

-- ------------------------------------------------------------
-- FENSTER ÖFFNEN
-- ------------------------------------------------------------

function ConfigUI:Open()

    if not self.Window then
        return
    end

    self.Window:Show()
end

-- ------------------------------------------------------------
-- FENSTER SCHLIEßEN
-- ------------------------------------------------------------

function ConfigUI:Close()

    if not self.Window then
        return
    end

    self.Window:Hide()
end

-- ------------------------------------------------------------
-- FENSTER UMSCHALTEN
-- ------------------------------------------------------------

function ConfigUI:Toggle()

    if not self.Window then
        return
    end

    if self.Window:IsShown() then
        self:Close()
    else
        self:Open()
    end
end

-- ------------------------------------------------------------
-- DIREKT ZU EINER EINSTELLUNGSSEITE
-- ------------------------------------------------------------

function ConfigUI:OpenActionBarSettings(barKey)

    self.selectedBar = barKey or self.selectedBar or "Bar1"
    self:Open()

    if self.SetCategory then
        self:SetCategory("Actionbars")
    end
end

function ConfigUI:OpenMicroMenuSettings()

    self.selectedBar = "MicroMenu"
    self:Open()

    if self.SetCategory then
        self:SetCategory("Actionbars")
    end
end

-- ------------------------------------------------------------
-- INITIALISIERUNG
-- ------------------------------------------------------------

function ConfigUI:Init()

    if self.CreateWindow then
        self:CreateWindow()
    end
end

-- ------------------------------------------------------------
-- START
-- Warten auf PLAYER_LOGIN damit alle Module (inkl. ActionBars)
-- vollstaendig geladen sind bevor das ConfigUI gebaut wird.
-- ------------------------------------------------------------

local initFrame = CreateFrame("Frame")
initFrame:RegisterEvent("PLAYER_LOGIN")
initFrame:SetScript("OnEvent", function(self)
    self:UnregisterAllEvents()
    if RexUI.ConfigUI and RexUI.ConfigUI.Init then
        RexUI.ConfigUI:Init()
    end
end)
-- ------------------------------------------------------------
-- RESET POPUP
-- ------------------------------------------------------------

StaticPopupDialogs["REXUI_RESET"] = {

    text = "RexUI wirklich zurücksetzen?",

    button1 = "Ja",

    button2 = "Nein",

    OnAccept = function()

        RexUIDB = nil

        ReloadUI()
    end,

    timeout = 0,

    whileDead = true,

    hideOnEscape = true,

    preferredIndex = 3,
}
