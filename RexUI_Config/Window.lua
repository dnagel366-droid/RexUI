-- ============================================================
-- RexUI_Config – Window.lua
-- Hauptfenster der Konfiguration
-- ============================================================

local ADDON_NAME, ns = ...

local RexUI =
    ns.RexUI

if not RexUI
or not RexUI.ConfigUI then
    return
end

local ConfigUI =
    RexUI.ConfigUI

-- ------------------------------------------------------------
-- LOKALE VARIABLEN
-- ------------------------------------------------------------

local WINDOW_NAME = "RexUIConfigWindow"

-- ------------------------------------------------------------
-- FENSTER ERSTELLUNG
-- ------------------------------------------------------------

function ConfigUI:CreateWindow()

    local frame = CreateFrame("Frame", WINDOW_NAME, UIParent, "BackdropTemplate")

    frame:SetSize(900, 600)
    frame:SetPoint("CENTER")
    frame:SetClampedToScreen(true)
	
	frame:SetFrameStrata("DIALOG")
    frame:SetFrameLevel(100)

    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")

    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", frame.StopMovingOrSizing)

    RexUI:ApplyPanelStyle(frame)

frame:SetBackdropColor(0, 0, 0, 0)

local bgFrame = CreateFrame("Frame", nil, frame)
bgFrame:SetAllPoints(frame)
bgFrame:SetFrameLevel(0)

local bgA = bgFrame:CreateTexture(nil, "BACKGROUND", nil, 0)
bgA:SetAllPoints(bgFrame)
bgA:SetTexture("Interface\\AddOns\\RexUI\\media\\background\\rex_bg")
bgA:SetAlpha(1)
bgA:SetTexCoord(0, 1, 0, 1)

local bgB = bgFrame:CreateTexture(nil, "BACKGROUND", nil, 1)
bgB:SetAllPoints(bgFrame)
bgB:SetAlpha(0)
bgB:SetTexCoord(0, 1, 0, 1)

frame.BgFrame = bgFrame
frame.BgA = bgA
frame.BgB = bgB

frame:SetBackdropBorderColor(
    0.75,
    0.20,
    1.00,
    0.90
)

    frame:Hide()

    self.Window = frame

    if not tContains(UISpecialFrames, WINDOW_NAME) then
        tinsert(UISpecialFrames, WINDOW_NAME)
    end

    self:CreateCloseButton()
	self:CreateMinimizeButton()

    self:CreateCategories()
    self:CreateSettingsPanel()
    self:SetCategory("Allgemein")
end

-- ------------------------------------------------------------
-- TITEL ERSTELLUNG
-- ------------------------------------------------------------

function ConfigUI:CreateTitle()

    local logo = self.Window:CreateTexture(nil, "ARTWORK")
    logo:SetSize(28, 28)
    logo:SetPoint("TOPLEFT", 18, -12)
    logo:SetTexture("Interface\\AddOns\\RexUI\\media\\logo")

    self.Window.Logo = logo

    local title = self.Window:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    title:SetPoint("TOP", self.Window, "TOP", 0, -18)
    title:SetText("RexUI Einstellungen")
    title:SetTextColor(
    0.85,
    0.25,
    1.00,
    1
)

    self.Window.Title = title
end

-- ------------------------------------------------------------
-- SCHLIEßEN BUTTON
-- ------------------------------------------------------------

function ConfigUI:CreateCloseButton()

    local button = CreateFrame("Button", nil, self.Window)
    button:SetSize(28, 28)
    button:SetPoint("TOPRIGHT", -12, -12)

    button.Text = button:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    button.Text:SetPoint("CENTER")
    button.Text:SetText("X")
    button.Text:SetTextColor(RexUI:GetColor("highlight"))

    button:SetScript("OnClick", function()
        ConfigUI:Close()
    end)

    self.Window.CloseButton = button
end

-- ------------------------------------------------------------
-- MINIMIEREN BUTTON
-- ------------------------------------------------------------

function ConfigUI:CreateMinimizeButton()

    local button = CreateFrame("Button", nil, self.Window)
    button:SetSize(28, 28)
    button:SetPoint("RIGHT", self.Window.CloseButton, "LEFT", -4, 0)

    button.Text = button:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    button.Text:SetPoint("CENTER")
    button.Text:SetText("_")
    button.Text:SetTextColor(RexUI:GetColor("highlight"))

    button:SetScript("OnClick", function()

        local window = ConfigUI.Window

        if not window then
            return
        end

        window.Minimized =
            not window.Minimized

        if window.Minimized then

            if window.CategoryPanel then
                window.CategoryPanel:Hide()
            end

            if window.SettingsPanel then
                window.SettingsPanel:Hide()
            end

            window:SetHeight(48)

        else

            if window.CategoryPanel then
                window.CategoryPanel:Show()
            end

            if window.SettingsPanel then
                window.SettingsPanel:Show()
            end

            window:SetHeight(600)
        end
    end)

    self.Window.MinimizeButton = button
end