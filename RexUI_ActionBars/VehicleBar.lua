-- ============================================================
-- RexUI_ActionBars\VehicleBar.lua
-- Vehicle/Override handling is owned by Bar1 secure paging.
-- This module intentionally does not style or move Blizzard frames.
-- ============================================================

local AddOnName, ns = ...
local RexUI = _G["RexUI"] or ns.RexUI
local AB = RexUI and RexUI.ActionBars
if not AB then return end

AB.VehicleBar = AB.VehicleBar or {}
local VB = AB.VehicleBar

AB.Config["VehicleBar"] = AB.Config["VehicleBar"] or {}

function VB:IsActive()
    local checks = {
        "HasOverrideActionBar",
        "HasVehicleActionBar",
        "HasPossessBar",
    }

    for _, name in ipairs(checks) do
        local fn = _G[name]
        if fn then
            local ok, active = pcall(fn)
            if ok and active then
                return true
            end
        end
    end

    return false
end

function VB:Update()
    return
end

function VB:Layout()
    return
end
