local ADDON_NAME, ns = ...

local RexUI = ns.RexUI

if not RexUI then return end

RexUI.Welcome = RexUI.Welcome or {}

local Welcome = RexUI.Welcome

function Welcome:Create()
    local frame = CreateFrame("Frame", "RexUIWelcomeFrame", UIParent, "BackdropTemplate")
    frame:SetSize(860, 700)
    frame:SetPoint("CENTER")
    frame:SetFrameStrata("DIALOG")

    local bg = frame:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    bg:SetTexture("Interface\\AddOns\\RexUI\\media\\welcome\\welcome")
    bg:SetAlpha(1)
    bg:SetTexCoord(0, 1, 0, 1)

    local editorButton = CreateFrame("Button", nil, frame, "BackdropTemplate")
    editorButton:SetSize(260, 42)
    editorButton:SetPoint("BOTTOM", 0, 20)
    editorButton:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        edgeSize = 1,
    })
    editorButton:SetBackdropColor(0.08, 0.02, 0.12, 0.95)
    editorButton:SetBackdropBorderColor(0.75, 0.20, 1.00, 0.90)

    local label = editorButton:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    label:SetPoint("CENTER")
    label:SetText("REXUI EDITOR")
    label:SetTextColor(0.85, 0.25, 1.00, 1)

    editorButton:SetScript("OnClick", function()
        frame:Hide()
        if RexUI.ConfigUI and RexUI.ConfigUI.Toggle then
            RexUI.ConfigUI:Toggle()
        else
            RexUI:PrintMessage("Config noch nicht geladen.")
        end
    end)

    frame:Hide()
    Welcome.frame = frame
end

function Welcome:Show()
    if not Welcome.frame then
        Welcome:Create()
    end
    Welcome.frame:Show()
end
