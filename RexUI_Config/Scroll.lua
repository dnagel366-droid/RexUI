-- ============================================================
-- RexUI_Config – Scroll.lua
-- Scrollbereich der Einstellungen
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
-- SCROLLFRAME ERSTELLUNG
-- ------------------------------------------------------------

function ConfigUI:CreateScrollFrame(parent)

    local scrollFrame = CreateFrame("ScrollFrame", nil, parent, "UIPanelScrollFrameTemplate")

    scrollFrame:SetPoint("TOPLEFT", 10, -10)
    scrollFrame:SetPoint("BOTTOMRIGHT", -30, 10)

    local content = CreateFrame("Frame", nil, scrollFrame)

    content:SetSize(1, 1)

    scrollFrame:SetScrollChild(content)

    return scrollFrame, content
end