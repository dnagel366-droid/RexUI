-- ============================================================
-- RexUI_Config – Widgets.lua
-- Wiederverwendbare Elemente der Konfiguration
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
-- ÜBERSCHRIFT
-- ------------------------------------------------------------

function ConfigUI:CreateHeader(parent, text, x, y)

    local header = parent:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    header:SetPoint("TOPLEFT", x or 20, y or -20)
    header:SetText(text or "")
    header:SetTextColor(RexUI:GetColor("highlight"))

    return header
end

-- ------------------------------------------------------------
-- BESCHREIBUNG
-- ------------------------------------------------------------

function ConfigUI:CreateDescription(parent, text, x, y)

    local desc = parent:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    desc:SetPoint("TOPLEFT", x or 20, y or -50)
    desc:SetWidth(540)
    desc:SetJustifyH("LEFT")
    desc:SetText(text or "")
    desc:SetTextColor(RexUI:GetColor("mutedText"))

    return desc
end

-- ------------------------------------------------------------
-- TRENNLINIE
-- ------------------------------------------------------------

function ConfigUI:CreateDivider(parent, x, y, width)

    local line = parent:CreateTexture(nil, "ARTWORK")
    line:SetPoint("TOPLEFT", x or 20, y or -80)
    line:SetSize(width or 540, 1)
    line:SetColorTexture(RexUI:GetColor("border"))
    line:SetAlpha(0.45)

    return line
end

-- ------------------------------------------------------------
-- BUTTON
-- ------------------------------------------------------------

function ConfigUI:CreateButton(parent, text, x, y, width, height, callback)

    local button = CreateFrame("Button", nil, parent)
    button:SetSize(width or 160, height or 30)
    button:SetPoint("TOPLEFT", x or 20, y or -100)

    button.Background = button:CreateTexture(nil, "BACKGROUND")
    button.Background:SetAllPoints(button)
    button.Background:SetColorTexture(
    0.20,
    0.05,
    0.28,
    1
)

    button.Border = button:CreateTexture(nil, "BORDER")
    button.Border:SetPoint("TOPLEFT", button, "TOPLEFT", 0, 0)
    button.Border:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", 0, 0)
    button.Border:SetColorTexture(RexUI:GetColor("border"))
    button.Border:SetAlpha(0.35)

    button.Text = button:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    button.Text:SetPoint("CENTER")
    button.Text:SetText(text or "Button")
    button.Text:SetTextColor(RexUI:GetColor("text"))

    button:SetScript("OnEnter", function(self)
        self.Background:SetColorTexture(
    0.35,
    0.10,
    0.45,
    1
)
        self.Background:SetAlpha(0.18)
        self.Text:SetTextColor(RexUI:GetColor("highlight"))
    end)

    button:SetScript("OnLeave", function(self)
        self.Background:SetColorTexture(RexUI:GetColor("panel"))
        self.Background:SetAlpha(1)
        self.Text:SetTextColor(RexUI:GetColor("text"))
    end)

    button:SetScript("OnClick", function()
        if callback then
            callback()
        end
    end)

    return button
end

-- ------------------------------------------------------------
-- CHECKBOX
-- ------------------------------------------------------------

function ConfigUI:CreateCheckbox(parent, text, x, y, checked, callback)

    local box = CreateFrame("Button", nil, parent)
    box:SetSize(22, 22)
    box:SetPoint("TOPLEFT", x or 20, y or -100)

    box.Background = box:CreateTexture(nil, "BACKGROUND")
    box.Background:SetAllPoints(box)
	box.Background:SetColorTexture(
    0.12,
    0.04,
    0.18,
    1
)

    box.Border = box:CreateTexture(nil, "BORDER")
    box.Border:SetPoint("TOPLEFT", box, "TOPLEFT", 0, 0)
    box.Border:SetPoint("BOTTOMRIGHT", box, "BOTTOMRIGHT", 0, 0)
    box.Border:SetColorTexture(
    0.45,
    0.12,
    0.65,
    0.90
)
    box.Border:SetAlpha(0.85)

    box.Inner = box:CreateTexture(nil, "ARTWORK")
    box.Inner:SetPoint("TOPLEFT", 5, -5)
    box.Inner:SetPoint("BOTTOMRIGHT", -5, 5)
    box.Inner:SetColorTexture(
    0.85,
    0.25,
    1.00,
    1
)

    box.Checked = checked == true
    box.Inner:SetShown(box.Checked)

    box.Label = parent:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    box.Label:SetPoint("LEFT", box, "RIGHT", 12, 0)
    box.Label:SetText(text or "")
    box.Label:SetTextColor(RexUI:GetColor("text"))

    box:SetScript("OnEnter", function(self)
        self.Border:SetAlpha(1)
    end)

    box:SetScript("OnLeave", function(self)
        self.Border:SetAlpha(0.85)
    end)

    box:SetScript("OnClick", function(self)

        self.Checked = not self.Checked
        self.Inner:SetShown(self.Checked)

        if callback then
            callback(self.Checked)
        end
    end)

    return box
end
-- ------------------------------------------------------------
-- TOGGLE (alias for CreateCheckbox)
-- ------------------------------------------------------------

ConfigUI.CreateToggle = ConfigUI.CreateCheckbox
-- ------------------------------------------------------------
-- SLIDER
-- ------------------------------------------------------------

function ConfigUI:CreateSlider(parent, text, x, y, minValue, maxValue, value, step, callback)

    minValue = minValue or 0
    maxValue = maxValue or 100
    step = step or 1

    local function normalizeValue(rawValue)
        local finalValue =
            tonumber(rawValue)
            or minValue

        finalValue =
            math.max(
                minValue,
                math.min(maxValue, finalValue)
            )

        if step and step >= 1 then
            finalValue =
                math.floor(finalValue + 0.5)
        else
            finalValue =
                tonumber(
                    string.format("%.2f", finalValue)
                )
        end

        return finalValue
    end

    value =
        normalizeValue(value)

    local label = parent:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    label:SetPoint("TOPLEFT", x or 20, y or -100)
    label:SetText(text or "")
    label:SetTextColor(RexUI:GetColor("text"))

    local slider = CreateFrame("Slider", nil, parent, "OptionsSliderTemplate")
    slider:SetPoint("TOPLEFT", x or 20, (y or -100) - 28)
    slider:SetWidth(220)

    slider:SetMinMaxValues(minValue, maxValue)
    slider:SetValueStep(step)
    slider:SetObeyStepOnDrag(true)
    slider:SetValue(value)

    slider.Text:SetText("")
    slider.Low:SetText("")
    slider.High:SetText("")

    -- --------------------------------------------------------
    -- VALUE BOX
    -- --------------------------------------------------------

    local valueBox = CreateFrame("EditBox", nil, parent, "BackdropTemplate")

    valueBox:SetSize(55, 24)

    valueBox:SetPoint(
        "LEFT",
        slider,
        "RIGHT",
        18,
        0
    )

    valueBox:SetAutoFocus(false)

    valueBox:SetFontObject("GameFontNormal")

    valueBox:SetTextInsets(6, 6, 0, 0)

    valueBox:SetText(
        tostring(value)
    )

    valueBox:SetBackdrop({

        bgFile = "Interface\\Buttons\\WHITE8X8",

        edgeFile = "Interface\\Buttons\\WHITE8X8",

        edgeSize = 1,
    })

    valueBox:SetBackdropColor(
        0.08,
        0.02,
        0.12,
        1
    )

    valueBox:SetBackdropBorderColor(
        0.45,
        0.12,
        0.65,
        0.90
    )

    valueBox:SetTextColor(
        1,
        1,
        1,
        1
    )

    -- --------------------------------------------------------
    -- SLIDER UPDATE
    -- --------------------------------------------------------

    slider:SetScript("OnValueChanged", function(self, newValue)

        local finalValue =
            normalizeValue(newValue)

        valueBox:SetText(
            tostring(finalValue)
        )

        if callback then
            callback(finalValue)
        end
    end)

    -- --------------------------------------------------------
    -- EDITBOX UPDATE
    -- --------------------------------------------------------

    valueBox:SetScript("OnEnterPressed", function(self)

        local entered =
            tonumber(self:GetText())

        if not entered then
            return
        end

        slider:SetValue(
            normalizeValue(entered)
        )

        self:ClearFocus()
    end)

    return slider
end
