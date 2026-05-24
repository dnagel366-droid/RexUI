-- ============================================================
-- RexUI_ActionBars\Mouseover.lua
-- Fade in/out fuer Bars mit mouseover = true
-- ============================================================

local AddOnName, ns = ...
local RexUI = _G["RexUI"] or ns.RexUI

local AB = RexUI and RexUI.ActionBars
if not AB then return end

AB.Mouseover = AB.Mouseover or {}
local MO = AB.Mouseover

local FADE_IN  = 0.15
local FADE_OUT = 0.4
local HOLD     = 0.5

-- ============================================================
-- FADE
-- ============================================================

local function fade(bar, toAlpha, duration)

    if bar._fadeTicker then
        bar._fadeTicker:Cancel()
        bar._fadeTicker = nil
    end

    if duration <= 0 then
        bar:SetAlpha(toAlpha)
        return
    end

    local from    = bar:GetAlpha()
    local elapsed = 0

    bar._fadeTicker = C_Timer.NewTicker(0.016, function(t)
        elapsed = elapsed + 0.016
        local pct = math.min(elapsed / duration, 1)
        bar:SetAlpha(from + (toAlpha - from) * pct)
        if pct >= 1 then
            t:Cancel()
            bar._fadeTicker = nil
        end
    end)
end

-- ============================================================
-- APPLY
-- ============================================================

function MO:Apply(bar)

    if not bar or bar._mouseoverApplied then return end
    bar._mouseoverApplied = true

    bar:SetAlpha(0)

    local function onEnter()

    if not bar._mouseoverApplied then
        return
    end

    if bar._fadeTimer then
        bar._fadeTimer:Cancel()
    end

    fade(bar, 1, FADE_IN)
end

   local function onLeave()

    if not bar._mouseoverApplied then
        return
    end

    if bar._fadeTimer then
        bar._fadeTimer:Cancel()
    end

    bar._fadeTimer = C_Timer.After(HOLD, function()

        if not bar._mouseoverApplied then
            return
        end

        if not MouseIsOver(bar) then
            fade(bar, 0, FADE_OUT)
        end
    end)
end

    -- Tracker ueber der gesamten Bar
    if not bar._tracker then
        local t = CreateFrame("Frame", nil, bar)
        t:SetAllPoints(bar)
        t:SetFrameLevel(bar:GetFrameLevel() - 1)
        t:SetScript("OnEnter", onEnter)
        t:SetScript("OnLeave", onLeave)
        bar._tracker = t
    end

    for _, btn in ipairs(bar.buttons or {}) do
        if not btn._mouseoverHooked then
            btn._mouseoverHooked = true
            btn:HookScript("OnEnter", onEnter)
            btn:HookScript("OnLeave", function()
                C_Timer.After(0.05, function()
                    if not MouseIsOver(bar) then
                        onLeave()
                    end
                end)
            end)
        end
    end
end

-- ============================================================
-- REMOVE
-- ============================================================

function MO:Remove(bar)

    if not bar then return end
    bar._mouseoverApplied = false

    if bar._fadeTicker then bar._fadeTicker:Cancel(); bar._fadeTicker = nil end
    if bar._fadeTimer  then bar._fadeTimer:Cancel();  bar._fadeTimer  = nil end
    if bar._tracker    then bar._tracker:Hide(); bar._tracker:SetParent(nil); bar._tracker = nil end

    for _, btn in ipairs(bar.buttons or {}) do
        btn._mouseoverHooked = nil
    end

    bar:SetAlpha(1)
end

-- ============================================================
-- COMBAT: Mouseover Bars im Kampf immer zeigen
-- ============================================================

local f = CreateFrame("Frame")
f:RegisterEvent("PLAYER_REGEN_DISABLED")
f:RegisterEvent("PLAYER_REGEN_ENABLED")
f:SetScript("OnEvent", function(_, event)

    for barKey, bar in pairs(AB.Bars) do
        local cfg = AB.Config[barKey]
        if cfg and cfg.mouseover then
            if event == "PLAYER_REGEN_DISABLED" then
                if bar._fadeTicker then bar._fadeTicker:Cancel() end
                if bar._fadeTimer  then bar._fadeTimer:Cancel()  end
                bar:SetAlpha(1)
            else
                C_Timer.After(2, function()
                    if not MouseIsOver(bar) then
                        fade(bar, 0, FADE_OUT)
                    end
                end)
            end
        end
    end
end)
