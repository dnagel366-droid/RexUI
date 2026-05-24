-- ============================================================
-- RexUI_ActionBars\Layout.lua
-- Layout Engine - horizontal, vertikal, Grid
-- ============================================================

local AddOnName, ns = ...
local RexUI = _G["RexUI"] or ns.RexUI

local AB = RexUI and RexUI.ActionBars
if not AB then return end

-- ============================================================
-- LAYOUT BAR
-- cfg.rows     = 1        â†’ eine Reihe horizontal
-- cfg.rows     > 1        â†’ Grid (mehrere Reihen)
-- cfg.vertical = true     â†’ eine Spalte vertikal
-- ============================================================

function AB:LayoutBar(barKey)

    local bar = AB.Bars[barKey]
    if not bar then return end

    if InCombatLockdown() then
        AB:RunOutOfCombat("LayoutBar_" .. barKey, function()
            AB:LayoutBar(barKey)
        end)
        return
    end

    local cfg     = AB:GetConfig(barKey)
    local size    = cfg.buttonSize or 36
    local spacing = cfg.spacing    or 3
    local slots   = cfg.slots or (bar.buttons and #bar.buttons) or 0
    local rows    = cfg.vertical and slots or math.max(1, math.min(cfg.rows or 1, slots))

    -- --------------------------------------------------------
    -- HORIZONTAL / GRID / VERTIKAL
    -- --------------------------------------------------------

    local cols = math.ceil(slots / rows)

    for i, btn in ipairs(bar.buttons) do
	if i > slots then
    btn:Hide()
	else
    btn:Show()
end

        btn:SetSize(size, size)
        btn:ClearAllPoints()

        local col = (i-1) % cols
        local row = math.floor((i-1) / cols)

        btn:SetPoint("TOPLEFT", bar, "TOPLEFT",
             col * (size + spacing),
            -row * (size + spacing))
    end

    local barW = (cols  * size) + ((cols-1)  * spacing)
    local barH = (rows  * size) + ((rows-1)  * spacing)
    bar:SetSize(barW, barH)
end

-- ============================================================
-- LAYOUT ALL
-- ============================================================

function AB:LayoutAllBars()
    if InCombatLockdown() then
        AB:RunOutOfCombat("LayoutAllBars", function()
            AB:LayoutAllBars()
        end)
        return
    end

    for barKey in pairs(AB.Bars) do
        AB:LayoutBar(barKey)
    end
end

