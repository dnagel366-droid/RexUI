-- ============================================================
-- RexUI_Config – Categories.lua
-- Linke Kategorien der Konfiguration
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

local CATEGORIES = {
    "Allgemein",
    "Komfort",
    "Actionbars",
    "Taschen",
    "Blizzard Skin",
    "Minimap",
    "Spieler",
    "Ziel",
    "Fokus",
    "Chat",
    "Farben",
    "Profile",
    "Import / Export",
}

-- ------------------------------------------------------------
-- KATEGORIE PANEL
-- ------------------------------------------------------------

function ConfigUI:CreateCategoryPanel()

    local panel = CreateFrame("Frame", nil, self.Window, "BackdropTemplate")
    panel:SetSize(210, 520)
    panel:SetPoint("TOPLEFT", 15, -60)

    RexUI:ApplyPanelStyle(panel)

panel:SetBackdropColor(0, 0, 0, 0)

panel:SetBackdropBorderColor(
    0.45,
    0.12,
    0.65,
    0.90
)

    self.Window.CategoryPanel = panel
end

-- ------------------------------------------------------------
-- KATEGORIE BUTTON DESIGN
-- ------------------------------------------------------------

function ConfigUI:UpdateCategoryButton(button, active)

    if not button then return end

    if active then
        button.Background:SetColorTexture(
    0.20,
    0.05,
    0.28,
    1
)
        button.Background:SetAlpha(0.90)
        button.Text:SetTextColor(RexUI:GetColor("highlight"))
    else
        button.Background:SetColorTexture(0, 0, 0, 0)
        button.Background:SetAlpha(0)
        button.Text:SetTextColor(RexUI:GetColor("text"))
    end
end

-- ------------------------------------------------------------
-- KATEGORIE BUTTON ERSTELLUNG
-- ------------------------------------------------------------

function ConfigUI:CreateCategoryButton(parent, text, index)

    local button = CreateFrame("Button", nil, parent)
    button:SetSize(180, 30)
    button:SetPoint("TOPLEFT", 15, -15 - ((index - 1) * 36))

    button.Background = button:CreateTexture(nil, "BACKGROUND")
    button.Background:SetAllPoints(button)
    button.Background:SetColorTexture(0, 0, 0, 0)

    button.Text = button:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    button.Text:SetPoint("LEFT", 10, 0)
    button.Text:SetText(text)
    button.Text:SetTextColor(RexUI:GetColor("text"))

    button:SetScript("OnEnter", function(self)
        if ConfigUI.CurrentCategory ~= text then
            self.Background:SetColorTexture(RexUI:GetColor("hover"))
            self.Background:SetAlpha(0.15)
        end
    end)

    button:SetScript("OnLeave", function(self)
        ConfigUI:UpdateCategoryButton(self, ConfigUI.CurrentCategory == text)
    end)

    button:SetScript("OnClick", function()
        ConfigUI:SetCategory(text)
    end)

    return button
end

-- ------------------------------------------------------------
-- KATEGORIEN ERSTELLEN
-- ------------------------------------------------------------

function ConfigUI:CreateCategories()

    self:CreateCategoryPanel()

    self.CategoryButtons = {}

    for index, name in ipairs(CATEGORIES) do
        local button = self:CreateCategoryButton(self.Window.CategoryPanel, name, index)
        self.CategoryButtons[name] = button
    end
end

-- ------------------------------------------------------------
-- KATEGORIE SETZEN
-- ------------------------------------------------------------

function ConfigUI:SetCategory(name)

    self.CurrentCategory = name

    if self.CategoryButtons then
        for categoryName, button in pairs(self.CategoryButtons) do
            self:UpdateCategoryButton(button, categoryName == name)
        end
    end

    if self.UpdateSettings then
        self:UpdateSettings(name)
    end
end
