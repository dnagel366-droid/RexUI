-- ============================================================
-- RexUI_ActionBars\Mover.lua
-- Wird von RexUI:Unlock() / RexUI:Lock() gesteuert
-- via AB:ShowMovers() / AB:HideMovers()
-- ============================================================

local AddOnName, ns = ...
local RexUI = _G["RexUI"] or ns.RexUI

local AB = RexUI and RexUI.ActionBars
if not AB then return end

-- ============================================================
-- MOVER FRAME ERSTELLEN
-- ============================================================

local function createMover(bar, barKey)

    if bar._mover then return bar._mover end

    local m = CreateFrame("Frame", nil, bar, "BackdropTemplate")
    m:SetAllPoints(bar)
    m:SetFrameLevel(bar:GetFrameLevel() + 10)

    m:SetBackdrop({
        bgFile   = "Interface\\Buttons\\WHITE8x8",
        edgeFile = "Interface\\Buttons\\WHITE8x8",
        edgeSize = 1,
    })
    m:SetBackdropColor(0.2, 0.6, 1, 0.2)
    m:SetBackdropBorderColor(0.2, 0.6, 1, 0.9)

    -- Label
    m.label = m:CreateFontString(nil, "OVERLAY")
    m.label:SetFont(STANDARD_TEXT_FONT, 9, "OUTLINE")
    m.label:SetPoint("CENTER")
    m.label:SetText(barKey)
    m.label:SetTextColor(1, 1, 1, 1)

    -- Drag
    bar:SetMovable(true)
    bar:SetClampedToScreen(true)
    m:EnableMouse(true)
    m:RegisterForDrag("LeftButton")

    m:SetScript("OnDragStart", function()
        m.dragged = true
        bar:StartMoving()
    end)

   m:SetScript("OnDragStop", function()

    bar:StopMovingOrSizing()

    local point, _, relPoint, x, y =
        bar:GetPoint()
		
	local profile =
    RexUIDB.profiles[RexUIDB.currentProfile]

profile.actionbars =
    profile.actionbars or {}

profile.actionbars[barKey] =
    profile.actionbars[barKey] or {}	

    x = math.floor((x or 0) + 0.5)
    y = math.floor((y or 0) + 0.5)

    -- ----------------------------------------------------
    -- STANCE BAR
    -- ----------------------------------------------------
AB.Config = AB.Config or {}
AB.Config[barKey] = AB.Config[barKey] or {}

AB.Config[barKey].point    = point
AB.Config[barKey].relPoint = relPoint
AB.Config[barKey].x        = x
AB.Config[barKey].y        = y

profile.actionbars[barKey] =
    profile.actionbars[barKey] or {}

profile.actionbars[barKey].point    = point
profile.actionbars[barKey].relPoint = relPoint
profile.actionbars[barKey].x        = x
profile.actionbars[barKey].y        = y

end)

m:SetScript("OnMouseUp", function()

    if m.dragged then
        m.dragged = false
        return
    end

    if RexUI.ConfigUI
    and RexUI.ConfigUI.OpenActionBarSettings then
        RexUI.ConfigUI:OpenActionBarSettings(barKey)
    end
end)

m:Hide()
bar._mover = m
return m
end

-- ============================================================
-- SHOW MOVERS  (aufgerufen von RexUI:Unlock)
-- ============================================================

function AB:ShowMovers()

    if InCombatLockdown() then
        AB:RunOutOfCombat("ShowMovers", function()
            AB:ShowMovers()
        end)
        return
    end

    for barKey, bar in pairs(AB.Bars) do
        local m = createMover(bar, barKey)
        m:Show()
        -- Buttons im Unlock-Modus deaktivieren (kein Taint)
        for _, btn in ipairs(bar.buttons or {}) do
            btn:EnableMouse(false)
        end
    end
end

-- ============================================================
-- HIDE MOVERS  (aufgerufen von RexUI:Lock)
-- ============================================================

function AB:HideMovers()

    if InCombatLockdown() then
        AB:RunOutOfCombat("HideMovers", function()
            AB:HideMovers()
        end)
        return
    end

    for barKey, bar in pairs(AB.Bars) do
        if bar._mover then
            bar._mover:Hide()
        end
        for _, btn in ipairs(bar.buttons or {}) do
            btn:EnableMouse(true)
        end
    end
end
