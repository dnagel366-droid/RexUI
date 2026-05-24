-- ============================================================
-- RexUI_ActionBars\PetBar.lua
-- Eigene Pet Action Bar - kein Blizzard Frame
-- Selber Aufbau wie StanceBar.lua
-- ============================================================

local AddOnName, ns = ...
local RexUI = _G["RexUI"] or ns.RexUI
local AB    = RexUI and RexUI.ActionBars
if not AB then return end

AB.PetBar = AB.PetBar or {}
local PB = AB.PetBar

local MAX_SLOTS = 10   -- WoW hat 10 Pet-Action-Slots

-- ============================================================
-- CONFIG
-- ============================================================

AB.Config["PetBar"] = AB.Config["PetBar"] or {}

local cfg = AB.Config["PetBar"]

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
cfg.y          = cfg.y          or -340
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

function PB:Create()

    if self.frame then return end

    local cfg = AB:GetConfig("PetBar")

    -- Gespeicherte Position aus Profil laden
    local profile = RexUIDB
        and RexUIDB.profiles
        and RexUIDB.profiles[RexUIDB.currentProfile]

    if profile
    and profile.actionbars
    and profile.actionbars["PetBar"] then

        local db = profile.actionbars["PetBar"]

        cfg.point    = db.point    or cfg.point
        cfg.relPoint = db.relPoint or cfg.relPoint
        cfg.x        = db.x        or cfg.x
        cfg.y        = db.y        or cfg.y
    end

    -- --------------------------------------------------------
    -- BAR FRAME
    -- --------------------------------------------------------

    local bar = CreateFrame("Frame", "RexUI_PetBar", UIParent)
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
            "RexUI_PetButton" .. i,
            bar,
            "PetActionButtonTemplate"
        )

        btn:SetSize(cfg.buttonSize, cfg.buttonSize)
        btn:RegisterForClicks("AnyUp", "AnyDown")
        btn:SetID(i)
        btn.actionIndex = i

  

        -- Initiale Position (wird von Update neu gesetzt)
        btn:SetPoint(
            "LEFT", bar, "LEFT",
            (i - 1) * (cfg.buttonSize + cfg.spacing), 0
        )

        -- ------------------------------------------------
        -- ICON
        -- ------------------------------------------------

        btn.icon = btn:CreateTexture(nil, "ARTWORK")
        btn.icon:SetPoint("TOPLEFT",     btn, "TOPLEFT",      2, -2)
        btn.icon:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", -2,  2)
        btn.icon:SetTexCoord(
            cfg.iconCrop, 1 - cfg.iconCrop,
            cfg.iconCrop, 1 - cfg.iconCrop
        )
        btn.icon:Show()

        -- ------------------------------------------------
        -- AUTOKAST-Indikator (kleines Dreieck oben-links)
        -- ------------------------------------------------

        btn.autoCast = btn:CreateTexture(nil, "OVERLAY")
        btn.autoCast:SetSize(8, 8)
        btn.autoCast:SetPoint("TOPLEFT", btn, "TOPLEFT", 1, -1)
        btn.autoCast:SetTexture("Interface\\Buttons\\UI-AutoCastableOverlay")
        btn.autoCast:SetTexCoord(0.05, 0.30, 0.05, 0.30)
        btn.autoCast:Hide()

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
		
        --[[
btn.cooldown = CreateFrame(
    "Cooldown",
    "RexUI_PetCD" .. i,
    btn,
    "CooldownFrameTemplate"
)
btn.cooldown:SetAllPoints(btn.icon)
btn.cooldown:SetDrawEdge(false)
btn.cooldown:SetSwipeColor(0, 0, 0, 0.8)
btn.cooldown:SetFrameLevel(btn:GetFrameLevel() + 1)
]]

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
            GameTooltip:SetPetAction(self.actionIndex)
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

    -- In AB.Bars eintragen fÃ¼r Mover/Mouseover
    AB.Bars["PetBar"] = bar

    PB:Update()
end

-- ============================================================
-- UPDATE
-- Icons, aktiver Slot, Cooldowns, AutoCast, Bar-GrÃ¶ÃŸe
-- ============================================================

function PB:Update()

    local bar = self.frame
    if not bar then return end

    local cfg     = AB:GetConfig("PetBar")
    local hasPet  = UnitExists("pet") and UnitIsConnected("pet")
    local visible = 0

    for i, btn in ipairs(bar.buttons) do

        -- Korrekte Signatur laut Blizzard:
        -- name, texture, isToken, isActive, autoCastAllowed, autoCastEnabled, spellID
        local name, texture, isToken, isActive,
              isAutocastable, autoCastActive, spellID =
            GetPetActionInfo(i)

        local show = hasPet and (name ~= nil or texture ~= nil)

        if show then

            -- ------------------------------------------------
            -- ICON
            -- isToken=true  â†’ texture ist ein globaler Variablen-Name
            --                  z.B. "PET_ATTACK_TEXTURE"
            -- isToken=false â†’ texture ist direkter Pfad/FileID
            -- ------------------------------------------------

            if btn.icon then

                local resolvedTexture
                if isToken then
                    resolvedTexture = _G[texture]
                else
                    resolvedTexture = texture
                end

                btn.icon:SetTexture(
                    resolvedTexture or "Interface\\Icons\\INV_Misc_QuestionMark"
                )

                if resolvedTexture then
                    if GetPetActionSlotUsable(i) then
                        btn.icon:SetVertexColor(1, 1, 1)
                    else
                        btn.icon:SetVertexColor(0.4, 0.4, 0.4)
                    end
                    btn.icon:Show()
                else
                    btn.icon:Hide()
                end
            end

            -- ------------------------------------------------
            -- ACTIVE (Button gedrÃ¼ckt / aktive FÃ¤higkeit)
            -- ------------------------------------------------

            btn:SetChecked(isActive)

            if btn.border then
                if isActive then
                    btn.border:SetBackdropBorderColor(1, 1, 1, 1)
                else
                    btn.border:SetBackdropBorderColor(unpack(cfg.borderColor))
                end
            end

            -- ------------------------------------------------
            -- AUTOCAST-INDIKATOR
            -- ------------------------------------------------

            if btn.autoCast then
                if isAutocastable then
                    btn.autoCast:Show()
                    if autoCastActive then
                        btn.autoCast:SetVertexColor(1, 1, 0, 1)   -- gelb = aktiv
                    else
                        btn.autoCast:SetVertexColor(0.4, 0.4, 0.4, 1) -- grau = aus
                    end
                else
                    btn.autoCast:Hide()
                end
            end

        
            -- ------------------------------------------------
            -- SHOW
            -- ------------------------------------------------

            SafeShow(btn)
            visible = visible + 1

        else

            SafeHide(btn)

        end
    end

    -- --------------------------------------------------------
    -- LAYOUT  (ClearAllPoints/SetPoint sind im Kampf gesperrt)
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
        PB._pendingLayout = true
    else
        doLayout()
    end
end

-- ============================================================
-- EVENTS
-- ============================================================

PB.eventFrame = CreateFrame("Frame")
PB.eventFrame:RegisterEvent("PLAYER_LOGIN")
PB.eventFrame:RegisterEvent("PET_BAR_UPDATE")
PB.eventFrame:RegisterEvent("PET_BAR_UPDATE_COOLDOWN")
PB.eventFrame:RegisterEvent("PET_BAR_HIDEGRID")
PB.eventFrame:RegisterEvent("PET_BAR_SHOWGRID")
PB.eventFrame:RegisterEvent("UNIT_PET")
PB.eventFrame:RegisterEvent("UNIT_FLAGS")
PB.eventFrame:RegisterEvent("PLAYER_REGEN_ENABLED")

PB.eventFrame:SetScript("OnEvent", function(_, event, arg1)

    if event == "PLAYER_LOGIN" then

        PB:Create()

        C_Timer.After(0.2, function()
            PB:Update()
        end)

        return
    end

    -- FIX: Kein Update wenn OverrideActionBar aktiv ist
    -- (Fahrzeuge, Drachen-Reiten etc.) - verhindert Taint auf Blizzard Cooldowns
    if OverrideActionBar and OverrideActionBar:IsShown() then
        return
    end

    -- UNIT_PET / UNIT_FLAGS nur fÃ¼r den eigenen Charakter auswerten
    if (event == "UNIT_PET" or event == "UNIT_FLAGS")
    and arg1 ~= "player" then
        return
    end

    -- Nach Kampfende Layout + Show/Hide nachholen
    if event == "PLAYER_REGEN_ENABLED" then
        C_Timer.After(0, function()
            PB:Update()
            PB._pendingLayout = false
        end)
        return
    end

    PB:Update()
end)
