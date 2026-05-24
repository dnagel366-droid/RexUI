-- ============================================================
-- RexUI_ActionBars\Buttons.lua
-- ============================================================

local AddOnName, ns = ...
local RexUI = _G["RexUI"] or ns.RexUI

local AB = RexUI.ActionBars
if not AB then return end

local function ClearHotkeyRegion(region)
    if not region then return end

    if region.rexClearingHotkey then return end
    region.rexClearingHotkey = true

    if region.SetText then region:SetText("") end
    if region.SetAlpha then region:SetAlpha(0) end
    if region.Hide then region:Hide() end

    region.rexClearingHotkey = nil
end

local function HideNativeHotkey(btn)
    if not btn then return end

    local regions = {
        btn.hotkey,
        btn.HotKey,
    }

    local name = btn.GetName and btn:GetName()
    if name then
        regions[#regions + 1] = _G[name .. "HotKey"]
    end

    if btn.TextOverlayContainer then
        regions[#regions + 1] = btn.TextOverlayContainer.HotKey
        if name then
            regions[#regions + 1] = _G[name .. "TextOverlayContainerHotKey"]
        end
    end

    btn.rexNativeHotkeys = btn.rexNativeHotkeys or {}

    for _, region in ipairs(regions) do
        if region then
            btn.rexNativeHotkeys[region] = true

            ClearHotkeyRegion(region)

            if not region.rexRangeDotSuppressed then
                region.rexRangeDotSuppressed = true

                if region.Show then
                    hooksecurefunc(region, "Show", function(self)
                        ClearHotkeyRegion(self)
                    end)
                end

                if region.SetText then
                    hooksecurefunc(region, "SetText", function(self, text)
                        if text and text ~= "" and not self.rexClearingHotkey then
                            ClearHotkeyRegion(self)
                        end
                    end)
                end
            end
        end
    end

    if not btn.rexNativeHotkeyOnUpdate then
        btn.rexNativeHotkeyOnUpdate = true

        btn:HookScript("OnUpdate", function(self)
            HideNativeHotkey(self)

            if not self.rexNativeHotkeys then return end

            for region in pairs(self.rexNativeHotkeys) do
                ClearHotkeyRegion(region)
            end
        end)
    end
end

function AB:IsActionbarLocked()
    local profile = RexUI.GetProfile and RexUI:GetProfile()
    local comfort = profile and profile.comfort

    return comfort and comfort.actionbarLock ~= false
end

function AB:SetActionbarLocked(locked)
    local profile = RexUI.GetProfile and RexUI:GetProfile()
    if not profile then return end

    profile.comfort = profile.comfort or {}
    profile.comfort.actionbarLock = locked ~= false

    if InCombatLockdown() then
        AB:RunOutOfCombat("SetActionbarLocked", function()
            AB:SetActionbarLocked(locked)
        end)
        return
    end

    for _, btn in pairs(AB.Buttons or {}) do
        btn:SetAttribute("buttonlock", profile.comfort.actionbarLock and true or nil)
    end
end

-- DetachNativeActionButton is defined in RexUI_ActionBars/Core.lua

function AB:CursorHasAction()
    if CursorHasItem and CursorHasItem() then return true end
    if CursorHasSpell and CursorHasSpell() then return true end
    if CursorHasMacro and CursorHasMacro() then return true end

    return false
end

function AB:PickupButtonAction(btn)
    if not btn or InCombatLockdown() then return end
    if AB:IsActionbarLocked() and not IsModifiedClick("PICKUPACTION") then return end
    if not btn.slot or not HasAction(btn.slot) then return end

    PickupAction(btn.slot)
    AB:UpdateButton(btn)
end

function AB:PlaceButtonAction(btn)
    if not btn or InCombatLockdown() then return end
    if not btn.slot or not AB:CursorHasAction() then return end

    PlaceAction(btn.slot)
    btn.action = btn.slot
    AB:UpdateButton(btn)

    if EventRegistry then
        EventRegistry:TriggerEvent("ActionButton.OnActionChanged", btn)
    end

    C_Timer.After(0, function()
        if AB.UpdateAllButtons then
            AB:UpdateAllButtons()
        end
    end)
end

function AB:EnableButtonDragDrop(btn)
    if not btn then return end

    btn:RegisterForDrag("LeftButton")

    btn:SetScript("OnDragStart", function(self)
        if InCombatLockdown() then return end
        if not IsShiftKeyDown() then return end
        if not self.slot then return end
        if not HasAction(self.slot) then return end

        PickupAction(self.slot)
    end)

    btn:SetScript("OnReceiveDrag", function(self)
        if InCombatLockdown() then return end
        if not self.slot then return end

        PlaceAction(self.slot)
        self.action = self.slot

        if AB.UpdateButton then
            AB:UpdateButton(self)
        end
        if AB.UpdateAllButtons then
            C_Timer.After(0, function()
                AB:UpdateAllButtons()
            end)
        end
    end)
end

function AB:PlayButtonPress(btn, down)
    if not btn then return end

    if btn.pushedOverlay then
        btn.pushedOverlay:SetAlpha(down and 0.28 or 0)
    end

    if btn.icon then
        if down then
            btn.icon:ClearAllPoints()
            btn.icon:SetPoint("TOPLEFT", btn, "TOPLEFT", 3, -3)
            btn.icon:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", -1, 1)
        else
            btn.icon:ClearAllPoints()
            btn.icon:SetPoint("TOPLEFT", btn, "TOPLEFT", 2, -2)
            btn.icon:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", -2, 2)
        end
    end
end

function AB:EnableButtonFeedback(btn)
    if not btn or btn.rexFeedbackEnabled then return end
    btn.rexFeedbackEnabled = true

    btn:HookScript("OnMouseDown", function(self, button)
        if button == "LeftButton" then
            AB:PlayButtonPress(self, true)
        end
    end)

    btn:HookScript("OnMouseUp", function(self)
        AB:PlayButtonPress(self, false)

        -- Blizzard steuert Cooldown-Updates selbst (via OnEvent)
        -- Kein AB.Cooldowns:Update oder StartActionCast mehr
    end)
end

-- ============================================================
-- CREATE BAR
-- Baut einen kompletten Bar-Frame mit Buttons.
--
-- barKey   = string   z.B. "MainBar"
-- cfg      = table    AB.Config.MainBar / AB.Config.Bar2
-- slotOffset = number  0 fÃ¼r MainBar, 12 fÃ¼r Bar2, usw.
-- ============================================================

function AB:CreateBar(barKey, cfg, slotOffset)

    if not cfg or not cfg.enabled then return end

    if InCombatLockdown() then
        AB:RunOutOfCombat("CreateBar_" .. barKey, function()
            AB:CreateBar(barKey, cfg, slotOffset)
        end)
        return
    end

    slotOffset = slotOffset or 0

    -- --------------------------------------------------------
    -- ALTE BAR ENTFERNEN (falls nach Addon-Update noch vorhanden)
    -- --------------------------------------------------------

    local oldBar = AB.Bars[barKey] or _G["RexUI_" .. barKey]
    if oldBar then
        oldBar:Hide()
        oldBar:SetParent(nil)
        for _, btn in ipairs(oldBar.buttons or {}) do
            if btn and btn.UnregisterAllEvents then
                btn:UnregisterAllEvents()
            end
            AB.Buttons[btn.slot] = nil
        end
        oldBar.buttons = nil
        AB.Bars[barKey] = nil
    end

    -- --------------------------------------------------------
    -- BAR FRAME
    -- --------------------------------------------------------

    local barWidth =
        (cfg.buttonSize * cfg.slots)
        + (cfg.spacing   * (cfg.slots - 1))

    local bar = CreateFrame(
        "Frame",
        "RexUI_" .. barKey,
        UIParent,
        "SecureHandlerStateTemplate"
    )

    bar:SetSize(barWidth, cfg.buttonSize)
    bar:SetPoint(cfg.point, UIParent, cfg.relPoint, cfg.x, cfg.y)
    bar:SetScale(cfg.scale)
    bar:SetAlpha(cfg.alpha)
    bar:SetFrameStrata("MEDIUM")

    -- --------------------------------------------------------
    -- BUTTONS
    -- --------------------------------------------------------

    bar.buttons = {}

    -- Underdrücke harmlose ActionButton-Init-Fehler (SetCooldown nil
    -- während CreateFrame bevor das Slot-Attribut gesetzt ist)
    local _handler = geterrorhandler()
    seterrorhandler(function() end)

    for i = 1, cfg.slots do

        local slot = slotOffset + i

        local btn = CreateFrame(
            "CheckButton",
            "RexUI_" .. barKey .. "Button" .. i,
            bar,
            "SecureActionButtonTemplate"
        )

        -- btn.UpdateButtonArt bleibt aktiv (Retail benötigt es für Art-Update)
        btn:SetScript("OnEnter", function(self)
            if self.slot then
                GameTooltip_SetDefaultAnchor(GameTooltip, self)
                GameTooltip:SetAction(self.slot)
                GameTooltip:Show()
            end
        end)
        btn:SetScript("OnLeave", function()
            GameTooltip_Hide()
        end)

        btn:SetSize(cfg.buttonSize, cfg.buttonSize)
        btn:RegisterForClicks("AnyUp", "AnyDown")
        btn:SetAttribute("type",   "action")
        btn:SetAttribute("action", slot)
        btn:SetAttribute("rexIndex", i)

        btn:SetID(slot)

        btn.slot = slot
        btn.action = slot
        btn.rexIndex = i
        btn.rexBarKey = barKey

        if barKey == "Bar1" and SecureHandlerSetFrameRef then
            SecureHandlerSetFrameRef(bar, "button" .. i, btn)
        end

        -- AB:DetachNativeActionButton(btn)

        if i == 1 then
            btn:SetPoint("LEFT", bar, "LEFT", 0, 0)
        else
            btn:SetPoint("LEFT", bar.buttons[i - 1], "RIGHT", cfg.spacing, 0)
        end

        btn.icon =
            btn.icon
            or btn.Icon
            or _G[btn:GetName() .. "Icon"]
            or btn:CreateTexture(nil, "ARTWORK")
        btn.icon:SetDrawLayer("ARTWORK", 0)
        btn.icon:SetPoint("TOPLEFT",     btn, "TOPLEFT",     2, -2)
        btn.icon:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", -2,  2)
        btn.icon:Show()

        if AB.Cooldowns and AB.Cooldowns.Create then
            AB.Cooldowns:Create(btn)
        end

        AB:StyleButton(btn, cfg)
        AB:EnableButtonDragDrop(btn)
        AB:EnableButtonFeedback(btn)
        if AB.Cooldowns and AB.Cooldowns.Style then
            AB.Cooldowns:Style(btn, cfg)
        end
        if AB.UpdateButtonOverlays then
            AB:UpdateButtonOverlays(btn, cfg)
        end

        bar.buttons[i] = btn
        AB.Buttons[slot] = btn
    end

    seterrorhandler(_handler)

    AB.Bars[barKey] = bar

    return bar
end

-- ============================================================
-- UPDATE SINGLE BUTTON
-- Liest den aktuellen Zustand aus der Blizzard-API und
-- aktualisiert Icon, Count, Hotkey, Usable-Tint.
-- ============================================================

function AB:UpdateButton(btn)

    if not btn then return end

   local name = btn:GetName()

if name and (
    name:find("Override")
    or name:find("Vehicle")
    or name:find("Possess")
    or name:find("ExtraAction")
) then
    return
end

local slot = btn.slot
if not slot then return end

    -- --------------------------------------------------------
    -- ICON
    -- --------------------------------------------------------

    local ok, texture = pcall(GetActionTexture, slot)
    if not ok then texture = nil end

    if btn.icon then
        if texture then
            btn.icon:SetTexture(texture)
            btn.icon:SetAlpha(1)
        else
            btn.icon:SetTexture(nil)
            btn.icon:SetAlpha(1)
        end
    end

    -- --------------------------------------------------------
    -- USABLE  (grau wenn nicht benutzbar / kein Mana)
    -- --------------------------------------------------------

    local hasAction = pcall(HasAction, slot) and HasAction(slot)

    if hasAction and btn.icon then

        local okU, isUsable, notEnoughMana = pcall(IsUsableAction, slot)

        if okU then
            if isUsable then
                btn.icon:SetVertexColor(1, 1, 1, 1)
            elseif notEnoughMana then
                btn.icon:SetVertexColor(0.5, 0.5, 1, 1)
            else
                btn.icon:SetVertexColor(0.4, 0.4, 0.4, 1)
            end
        else
            btn.icon:SetVertexColor(1, 1, 1, 1)
        end
    end

    -- --------------------------------------------------------
    -- COUNT (Stacks / Charges)
    -- --------------------------------------------------------

    if btn.countText then
        btn.countText:SetText("")
    end

    HideNativeHotkey(btn)

    -- --------------------------------------------------------
    -- HOTKEY
    -- --------------------------------------------------------

    if btn.hotkeyText then

        local key = GetBindingKey("ACTIONBUTTON" .. slot)

        if key then
            -- KÃ¼rze z.B. "CTRL-1" â†’ "^1",  "SHIFT-F1" â†’ "+F1"
            key = key:gsub("CTRL%-",  "^")
            key = key:gsub("SHIFT%-", "+")
            key = key:gsub("ALT%-",   "~")
            btn.hotkeyText:SetText(key ~= "." and key or "")
        else
            btn.hotkeyText:SetText("")
        end
    end

    if AB.Cooldowns and AB.Cooldowns.Update then
        AB.Cooldowns:Update(btn)
    end

    if AB.UpdateButtonOverlays then
        local cfg = btn.rexBarKey and AB:GetConfig(btn.rexBarKey) or AB:GetConfig("Defaults")
        AB:UpdateButtonOverlays(btn, cfg)
    end
end

-- ============================================================
-- UPDATE ALL BUTTONS
-- ============================================================

function AB:UpdateAllButtons()

    for _, btn in pairs(AB.Buttons) do
        AB:UpdateButton(btn)
    end
end

-- ============================================================
-- UPDATE BAR
-- Wird vom ConfigUI aufgerufen wenn Slider/Checkboxen geaendert
-- werden. Wendet Config live auf den Bar-Frame an.
-- ============================================================

function AB:UpdateBar(barKey)

    if not barKey then return end

    if InCombatLockdown() then
        AB:RunOutOfCombat("UpdateBar_" .. barKey, function()
            AB:UpdateBar(barKey)
        end)
        return
    end

    local bar = AB.Bars[barKey]
    local cfg = AB:GetConfig(barKey)

    if barKey == "PetBar" or barKey == "StanceBar" then
        local module
        if barKey == "PetBar" then
            module = AB.PetBar
        else
            module = AB.StanceBar
        end

        if not bar and cfg.enabled ~= false and module and module.Create then
            module:Create()
            bar = AB.Bars[barKey]
        end

        if bar then
            bar:SetShown(cfg.enabled ~= false)
            bar:SetScale(cfg.scale or 1)

            if not cfg.mouseover then
                bar:SetAlpha(cfg.alpha or 1)
            end

            if cfg.mouseover then
                if AB.Mouseover and AB.Mouseover.Apply then
                    AB.Mouseover:Apply(bar)
                end
            elseif AB.Mouseover and AB.Mouseover.Remove then
                AB.Mouseover:Remove(bar)
            end
        end

        if cfg.enabled ~= false and module and module.Update then
            module:Update()
        end

        return
    end

    -- --------------------------------------------------------
    -- BAR EXISTIERT NOCH NICHT â†’ erstellen
    -- --------------------------------------------------------

    if not bar then

        if cfg.enabled then

            -- Offset aus BarRegistry holen
            local offset = 0

            for _, entry in ipairs(AB.BarRegistry or {}) do
                if entry.key == barKey then
                    offset = entry.offset
                    break
                end
            end

            AB:CreateBar(barKey, cfg, offset)
        end

        return
    end

    -- --------------------------------------------------------
    -- ENABLED
    -- --------------------------------------------------------

    bar:SetShown(cfg.enabled ~= false)

    if not cfg.enabled then return end

    -- --------------------------------------------------------
    -- BUTTON SIZE + SPACING â†’ Layout neu berechnen
    -- --------------------------------------------------------

    local size    = cfg.buttonSize or 36
    local spacing = cfg.spacing    or 3
    local slots   = cfg.slots      or 12

    for i, btn in ipairs(bar.buttons) do

        btn:SetSize(size, size)
        btn:ClearAllPoints()

        if i == 1 then
            btn:SetPoint("LEFT", bar, "LEFT", 0, 0)
        else
            btn:SetPoint("LEFT", bar.buttons[i - 1], "RIGHT", spacing, 0)
        end

        -- Icon-Crop neu setzen
        if btn.icon then
            btn.icon:SetPoint("TOPLEFT",     btn, "TOPLEFT",     2, -2)
            btn.icon:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", -2,  2)
        end

        -- Border neu setzen
        if btn.border then
            btn.border:SetBackdropBorderColor(
                cfg.borderColor[1],
                cfg.borderColor[2],
                cfg.borderColor[3],
                cfg.borderColor[4]
            )
        end

        -- Hotkey Sichtbarkeit
        if btn.hotkeyText then
            btn.hotkeyText:SetAlpha(cfg.showHotkey and 1 or 0)
        end

        if AB.Cooldowns and AB.Cooldowns.Style then
            AB.Cooldowns:Style(btn, cfg)
        end
        if AB.UpdateButtonOverlays then
            AB:UpdateButtonOverlays(btn, cfg)
        end
    end

    -- --------------------------------------------------------
    -- LAYOUT (Grid/Rows) neu berechnen
    -- --------------------------------------------------------

    if AB.LayoutBar then
        AB:LayoutBar(barKey)
    else
        -- Fallback: einfaches horizontales Layout
        local width = (size * slots) + (spacing * (slots - 1))
        bar:SetSize(width, size)
    end

    -- --------------------------------------------------------
    -- SCALE / ALPHA
    -- --------------------------------------------------------

    bar:SetScale(cfg.scale or 1)

    -- Alpha nur setzen wenn kein Mouseover aktiv
    if not cfg.mouseover then
        bar:SetAlpha(cfg.alpha or 1)
    end

    -- --------------------------------------------------------
    -- MOUSEOVER
    -- --------------------------------------------------------

    if cfg.mouseover then
        if AB.Mouseover and AB.Mouseover.Apply then
            AB.Mouseover:Apply(bar)
        end
    else
        if AB.Mouseover and AB.Mouseover.Remove then
            AB.Mouseover:Remove(bar)
        end
    end

    -- --------------------------------------------------------
    -- BUTTONS AKTUALISIEREN
    -- --------------------------------------------------------

    for _, btn in ipairs(bar.buttons) do
        AB:UpdateButton(btn)
    end
end




