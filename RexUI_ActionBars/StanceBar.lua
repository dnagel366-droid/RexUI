-- ============================================================
-- RexUI_ActionBars\StanceBar.lua
-- Eigene Stance Bar - kein Blizzard Frame
-- ============================================================

local AddOnName, ns = ...
local RexUI = _G["RexUI"] or ns.RexUI
local AB    = RexUI and RexUI.ActionBars
if not AB then return end

AB.StanceBar = AB.StanceBar or {}
local SB = AB.StanceBar

local MAX_SLOTS = 10

local function GetSpellName(spellID)
    if not spellID then return nil end

    if C_Spell and C_Spell.GetSpellInfo then
        local info = C_Spell.GetSpellInfo(spellID)
        if info and info.name then
            return info.name
        end
    end

    if C_Spell and C_Spell.GetSpellName then
        return C_Spell.GetSpellName(spellID)
    end

    if GetSpellInfo then
        return GetSpellInfo(spellID)
    end
end

-- ============================================================
-- CONFIG
-- ============================================================

AB.Config["StanceBar"] = AB.Config["StanceBar"] or {}

local cfg = AB.Config["StanceBar"]

cfg.enabled    = cfg.enabled    ~= nil and cfg.enabled    or true
cfg.buttonSize = cfg.buttonSize or 30
cfg.spacing    = cfg.spacing    or 3
cfg.scale      = cfg.scale      or 1
cfg.alpha      = cfg.alpha      or 1
cfg.rows       = cfg.rows       or 1
cfg.mouseover  = cfg.mouseover  or false
cfg.vertical   = cfg.vertical   or false
cfg.point      = cfg.point      or "CENTER"
cfg.relPoint   = cfg.relPoint   or "CENTER"
cfg.x          = cfg.x          or 0
cfg.y          = cfg.y          or -300
cfg.iconCrop   = cfg.iconCrop   or 0.07
cfg.borderColor = cfg.borderColor or { 0, 0, 0, 0.9 }
cfg.hoverColor  = cfg.hoverColor  or { 1, 1, 1, 0.18 }
cfg.bgColor     = cfg.bgColor     or { 0.05, 0.05, 0.06, 0.85 }
cfg.borderSize  = cfg.borderSize  or 1


-- ============================================================
-- HELPER: Show/Hide sicher aufrufen (kein Taint im Kampf)
-- ============================================================

local function SafeShow(btn)
    if InCombatLockdown() then
        C_Timer.After(0, function()
            if not InCombatLockdown() then
                btn:Show()
            end
        end)
    else
        btn:Show()
    end
end

local function SafeHide(btn)
    if InCombatLockdown() then
        C_Timer.After(0, function()
            if not InCombatLockdown() then
                btn:Hide()
            end
        end)
    else
        btn:Hide()
    end
end

-- ============================================================
-- CREATE
-- ============================================================

function SB:Create()



    if self.frame then return end

    local cfg = AB:GetConfig("StanceBar")

    local profile = RexUIDB
        and RexUIDB.profiles
        and RexUIDB.profiles[RexUIDB.currentProfile]

    if profile
    and profile.actionbars
    and profile.actionbars["StanceBar"] then

        local db = profile.actionbars["StanceBar"]

        cfg.point    = db.point    or cfg.point
        cfg.relPoint = db.relPoint or cfg.relPoint
        cfg.x        = db.x        or cfg.x
        cfg.y        = db.y        or cfg.y
    end
    -- --------------------------------------------------------
    -- BAR FRAME
    -- --------------------------------------------------------

    local bar = CreateFrame("Frame", "RexUI_StanceBar", UIParent)
    bar:SetFrameStrata("MEDIUM")
    bar:SetPoint(cfg.point, UIParent, cfg.relPoint, cfg.x, cfg.y)
    bar:SetSize(MAX_SLOTS * (cfg.buttonSize + cfg.spacing), cfg.buttonSize)
    bar:SetScale(cfg.scale)
    bar:SetAlpha(cfg.alpha)
    bar:SetMovable(true)
    bar:SetClampedToScreen(true)

    bar.buttons = {}

    -- --------------------------------------------------------
    -- BUTTONS
    -- --------------------------------------------------------

    for i = 1, MAX_SLOTS do

        local btn = CreateFrame(
            "CheckButton",
            "RexUI_StanceButton" .. i,
            bar,
            "SecureActionButtonTemplate"
        )

        btn:SetSize(cfg.buttonSize, cfg.buttonSize)
        btn:RegisterForClicks("AnyUp", "AnyDown")
        btn:SetID(i)
        btn.stanceIndex = i
        btn.rexBarKey = "StanceBar"

        btn:SetAttribute("type", "spell")

        -- Position (wird von Update neu gesetzt)
        btn:SetPoint("LEFT", bar, "LEFT", (i-1) * (cfg.buttonSize + cfg.spacing), 0)

        -- ------------------------------------------------
        -- ICON
        -- ------------------------------------------------

        btn.icon = btn:CreateTexture(nil, "ARTWORK")
        btn.icon:SetPoint("TOPLEFT",     btn, "TOPLEFT",     2, -2)
        btn.icon:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", -2, 2)
        btn.icon:SetTexCoord(
            cfg.iconCrop, 1 - cfg.iconCrop,
            cfg.iconCrop, 1 - cfg.iconCrop
        )
        btn.icon:Show()

        -- ------------------------------------------------
        -- HINTERGRUND
        -- ------------------------------------------------

        btn.bg = btn:CreateTexture(nil, "BACKGROUND")
        btn.bg:SetAllPoints(btn)
        btn.bg:SetColorTexture(unpack(cfg.bgColor))

        -- ------------------------------------------------
        -- BORDER
        -- ------------------------------------------------

        btn.border = CreateFrame("Frame", nil, btn, "BackdropTemplate")
        btn.border:SetAllPoints(btn)
        btn.border:SetFrameLevel(btn:GetFrameLevel() + 2)
        btn.border:SetBackdrop({
            edgeFile = "Interface\\Buttons\\WHITE8x8",
            edgeSize = RexUI.PixelBorder and RexUI:PixelBorder(cfg.borderSize) or cfg.borderSize,
        })
        btn.border:SetBackdropBorderColor(unpack(cfg.borderColor))

        -- ------------------------------------------------
        -- HOVER
        -- ------------------------------------------------

        btn.hover = btn:CreateTexture(nil, "HIGHLIGHT")
        btn.hover:SetAllPoints(btn)
        btn.hover:SetColorTexture(unpack(cfg.hoverColor))
        btn.hover:SetBlendMode("ADD")

        -- ------------------------------------------------
        -- COOLDOWN
        -- ------------------------------------------------

        btn.cooldown = CreateFrame(
            "Cooldown",
            "RexUI_StanceCD" .. i,
            btn,
            "CooldownFrameTemplate"
        )
        btn.cooldown:SetAllPoints(btn.icon)
        btn.cooldown:SetDrawEdge(false)
        btn.cooldown:SetSwipeColor(0, 0, 0, 0.8)
        btn.cooldown:SetFrameLevel(btn:GetFrameLevel() + 1)

        -- Klick wird vom SecureActionButtonTemplate ueber sichere Attribute ausgefuehrt.

        -- ------------------------------------------------
        -- TOOLTIP
        -- ------------------------------------------------

        btn:SetScript("OnEnter", function(self)
            btn.border:SetBackdropBorderColor(
                cfg.hoverColor[1],
                cfg.hoverColor[2],
                cfg.hoverColor[3],
                1
            )
            GameTooltip_SetDefaultAnchor(GameTooltip, self)
            GameTooltip:SetShapeshift(self.stanceIndex)
            GameTooltip:Show()
        end)

        btn:SetScript("OnLeave", function(self)
            btn.border:SetBackdropBorderColor(unpack(cfg.borderColor))
            GameTooltip_Hide()
        end)

        btn:Hide()
        bar.buttons[i] = btn
    end

    self.frame = bar

    -- Auch in AB.Bars eintragen fuer Mover/Mouseover
    AB.Bars["StanceBar"] = bar

    SB:Update()
end

-- ============================================================
-- UPDATE
-- Icons, aktive Form, Cooldowns, Bar-Groesse
-- ============================================================

function SB:Update()

    local bar = self.frame
    if not bar then return end

    local cfg = AB:GetConfig("StanceBar")
    local numForms = GetNumShapeshiftForms() or 0
    local visible  = 0

    for i, btn in ipairs(bar.buttons) do

        if i <= numForms then

            local texture, isActive, isCastable, spellID =
                GetShapeshiftFormInfo(i)

            btn.spellID = spellID

            -- ------------------------------------------------
            -- ICON
            -- ------------------------------------------------

            if btn.icon then

                btn.icon:SetTexture(texture)

                btn.icon:SetVertexColor(
                    isCastable and 1 or 0.4,
                    isCastable and 1 or 0.4,
                    isCastable and 1 or 0.4
                )
            end

            -- ------------------------------------------------
            -- SECURE ACTION
            -- ------------------------------------------------

            if not InCombatLockdown() then
                local spellName = GetSpellName(spellID)
                local _, classFile = UnitClass("player")

                if classFile == "PRIEST" and spellName then
                    btn:SetAttribute("type", "macro")
                    btn:SetAttribute("macrotext", "/cast [noform] " .. spellName .. "\n/cancelaura [form] " .. spellName)
                    btn:SetAttribute("spell", nil)
                else
                    btn:SetAttribute("type", "spell")
                    btn:SetAttribute("spell", spellID)
                    btn:SetAttribute("macrotext", nil)
                end
            end

            -- ------------------------------------------------
            -- ACTIVE
            -- ------------------------------------------------

            btn:SetChecked(isActive)

            if btn.border then

                if isActive then
                    btn.border:SetBackdropBorderColor(
                        1, 1, 1, 1
                    )
                else
                    btn.border:SetBackdropBorderColor(
                        unpack(cfg.borderColor)
                    )
                end
            end

            -- ------------------------------------------------
            -- COOLDOWN
            -- ------------------------------------------------

            if btn.cooldown then

                local start, duration, enable =
                    GetShapeshiftFormCooldown(i)

                if duration and duration > 0 then
                    pcall(btn.cooldown.SetCooldown, btn.cooldown, start or 0, duration, enable)
                elseif btn.cooldown.Clear then
                    pcall(btn.cooldown.Clear, btn.cooldown)
                else
                    pcall(btn.cooldown.SetCooldown, btn.cooldown, 0, 0)
                end
            end

            -- ------------------------------------------------
            -- SHOW  (FIX: SafeShow statt btn:Show())
            -- ------------------------------------------------

            if AB.UpdateButtonOverlays then
                AB:UpdateButtonOverlays(btn, cfg)
            end

            SafeShow(btn)

            visible = visible + 1

        else

            btn.spellID = nil
            btn.rexAssistActive = false
            if AB.UpdateButtonOverlays then
                AB:UpdateButtonOverlays(btn, cfg)
            end

            -- FIX: SafeHide statt btn:Hide()
            SafeHide(btn)

        end
    end

    -- --------------------------------------------------------
    -- BAR SIZE + LAYOUT
    -- FIX: ClearAllPoints/SetPoint/SetSize sind im Kampf gesperrt
    -- --------------------------------------------------------

    local function doLayout()
        if visible <= 0 then
            bar:SetSize(1, 1)
            return
        end

        local size = cfg.buttonSize or 30
        local spacing = cfg.spacing or 3
        local rows = cfg.vertical and visible or math.max(1, math.min(cfg.rows or 1, visible))
        local cols = math.ceil(visible / rows)
        local shown = 0

        for _, btn in ipairs(bar.buttons) do
            if btn:IsShown() then
                shown = shown + 1
                btn:SetSize(size, size)
                btn:ClearAllPoints()

                local col = (shown - 1) % cols
                local row = math.floor((shown - 1) / cols)
                btn:SetPoint("TOPLEFT", bar, "TOPLEFT", col * (size + spacing), -row * (size + spacing))
            end
        end

        bar:SetSize(
            (cols * size) + ((cols - 1) * spacing),
            (rows * size) + ((rows - 1) * spacing)
        )
    end
    if InCombatLockdown() then
        -- Layout nach Kampfende nachholen (PLAYER_REGEN_ENABLED)
        SB._pendingLayout = true
    else
        doLayout()
    end
end

-- ============================================================
-- EVENTS
-- ============================================================

SB.eventFrame = CreateFrame("Frame")
SB.eventFrame:RegisterEvent("PLAYER_LOGIN")
SB.eventFrame:RegisterEvent("UPDATE_SHAPESHIFT_FORMS")
SB.eventFrame:RegisterEvent("UPDATE_SHAPESHIFT_FORM")
SB.eventFrame:RegisterEvent("UPDATE_SHAPESHIFT_COOLDOWN")
-- FIX: PLAYER_REGEN_ENABLED abonnieren um nach Kampf nachzuziehen
SB.eventFrame:RegisterEvent("PLAYER_REGEN_ENABLED")

SB.eventFrame:SetScript("OnEvent", function(_, event)

    if event == "PLAYER_LOGIN" then

        SB:Create()

        C_Timer.After(0.2, function()
            SB:Update()
        end)

        return
    end

    -- FIX: Nach Kampfende Show/Hide + Layout nachholen
    if event == "PLAYER_REGEN_ENABLED" then
        C_Timer.After(0, function()
            SB:Update()
            SB._pendingLayout = false
        end)
        return
    end

    SB:Update()
end)

