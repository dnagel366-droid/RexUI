-- ============================================================
-- RexUI_ActionBars\Config.lua
-- ============================================================

local AddOnName, ns = ...
local RexUI = _G["RexUI"] or ns.RexUI

RexUI.ActionBars        = RexUI.ActionBars or {}
local AB                = RexUI.ActionBars
AB.Config               = AB.Config or {}

-- ============================================================
-- DEFAULT TEMPLATE
-- Wird von allen Bars geerbt - nur Abweichungen ueberschreiben
-- ============================================================

AB.Config.Defaults = {

    enabled      = true,
    slots        = 12,
    buttonSize   = 36,
    spacing      = 3,

    point        = "CENTER",
    relPoint     = "CENTER",
    x            = 0,
    y            = 0,

    scale        = 1.0,
    alpha        = 1.0,

    iconCrop     = 0.07,

    bgColor      = { 0.05, 0.05, 0.06, 0.85 },
    borderColor  = { 0.0,  0.0,  0.0,  0.9  },
    borderSize   = 1,
    hoverColor   = { 1.0,  1.0,  1.0,  0.18 },

    showHotkey   = true,
    showCount    = true,
    showCooldown = true,

    showCooldownSwipe   = true,
    showCooldownEdge    = false,
    showCooldownText    = true,
    cooldownSwipeAlpha  = 0.78,

    showProcGlow        = true,
    showAssistedCombat  = true,
    showNewAction       = true,
    overlayInset        = -2,
}

-- ============================================================
-- GET CONFIG
-- Gibt eine Bar-Config zurueck, fehlende Keys aus Defaults
-- ============================================================

function AB:GetConfig(key)
    local cfg    = AB.Config[key] or {}
    local def    = AB.Config.Defaults
    local result = {}
    for k, v in pairs(def) do
        result[k] = (cfg[k] ~= nil) and cfg[k] or v
    end
    for k, v in pairs(cfg) do
        result[k] = v
    end
    -- Alias: Settings.lua nutzt "buttons", intern heisst es "slots"
    result.buttons = result.buttons or result.slots
    result.rows    = result.rows    or 1
    return result
end

-- ============================================================
-- BAR 1-8
-- Slot-Mapping:
--   Bar1  ->  1-12
--   Bar2  -> 13-24
--   Bar3  -> 25-36
--   Bar4  -> 37-48
--   Bar5  -> 49-60
--   Bar6  -> 61-72
--   Bar7  -> 73-84
--   Bar8  -> 85-96
-- ============================================================

AB.Config.Bar1 = { enabled = true,  y = -260 }
AB.Config.Bar2 = { enabled = true,  y = -220 }
AB.Config.Bar3 = { enabled = true, y = -180 }
AB.Config.Bar4 = { enabled = true, y = -140 }
AB.Config.Bar5 = { enabled = true, y = -100 }
AB.Config.Bar6 = { enabled = true, y =  -60 }
AB.Config.Bar7 = { enabled = true, y =  -20 }
AB.Config.Bar8 = { enabled = true, y =   20 }


-- ============================================================
-- BAR REGISTRY
-- Reihenfolge und Slot-Offsets fuer Core.lua
-- ============================================================

AB.BarRegistry = {
    { key = "Bar1", offset =  0 },
    { key = "Bar2", offset = 12 },
    { key = "Bar3", offset = 24 },
    { key = "Bar4", offset = 36 },
    { key = "Bar5", offset = 48 },
    { key = "Bar6", offset = 60 },
    { key = "Bar7", offset = 72 },
    { key = "Bar8", offset = 84 },
}
