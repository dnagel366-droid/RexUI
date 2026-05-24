-- ============================================================
-- RexUI_ActionBars\Styling.lua
-- ============================================================

local AddOnName, ns = ...
local RexUI = _G["RexUI"] or ns.RexUI

local AB = RexUI.ActionBars
if not AB then return end

-- ============================================================
-- STYLE BUTTON
-- Erwartet: btn mit btn.icon, btn.cooldown (bereits erstellt)
-- ============================================================

function AB:StyleButton(btn, cfg)

    if not btn or not cfg then return end

    -- --------------------------------------------------------
    -- BLIZZARD TEXTUREN ENTFERNEN
    -- --------------------------------------------------------

    -- nur aufrufen wenn die Methode existiert
    local function safeClear(method)
        if btn[method] then
            pcall(btn[method], btn, "")
        end
    end

    safeClear("SetNormalTexture")
    safeClear("SetPushedTexture")
    safeClear("SetHighlightTexture")
    safeClear("SetCheckedTexture")

    -- sicherheitshalber alpha = 0 auf allen Blizzard-Layers
    for _, method in ipairs({
        "GetNormalTexture",
        "GetHighlightTexture",
        "GetPushedTexture",
        "GetCheckedTexture",
    }) do
        if btn[method] then
            local ok, tex = pcall(btn[method], btn)
            if ok and tex then
                tex:SetAlpha(0)
                tex:Hide()
            end
        end
    end

    -- --------------------------------------------------------
    -- HINTERGRUND (unter dem Icon)
    -- --------------------------------------------------------

    if not btn.bg then

        btn.bg = btn:CreateTexture(nil, "BACKGROUND", nil, -8)
        btn.bg:SetAllPoints(btn)
        btn.bg:SetColorTexture(unpack(cfg.bgColor))
    end

    -- --------------------------------------------------------
    -- ICON
    -- --------------------------------------------------------

    if btn.icon then

        btn.icon:ClearAllPoints()
        btn.icon:SetPoint("TOPLEFT",     btn, "TOPLEFT",     2, -2)
        btn.icon:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", -2,  2)
        btn.icon:SetTexCoord(
            cfg.iconCrop,
            1 - cfg.iconCrop,
            cfg.iconCrop,
            1 - cfg.iconCrop
        )
        btn.icon:SetDrawLayer("ARTWORK", 0)
        btn.icon:SetAlpha(1)
        btn.icon:Show()
    end

    -- --------------------------------------------------------
    -- RAND (BackdropTemplate)
    -- --------------------------------------------------------

    if not btn.border then

        btn.border = CreateFrame("Frame", nil, btn, "BackdropTemplate")
        btn.border:SetAllPoints(btn)
        btn.border:SetFrameLevel(btn:GetFrameLevel() + 2)
    end

    btn.border:SetBackdrop({
        edgeFile = "Interface\\Buttons\\WHITE8x8",
        edgeSize = RexUI.PixelBorder and RexUI:PixelBorder(cfg.borderSize) or cfg.borderSize,
    })
    btn.border:SetBackdropBorderColor(unpack(cfg.borderColor))

    -- --------------------------------------------------------
    -- HOVER HIGHLIGHT
    -- --------------------------------------------------------

    if not btn.hover then

        btn.hover = btn:CreateTexture(nil, "HIGHLIGHT")
        btn.hover:SetAllPoints(btn)
        btn.hover:SetColorTexture(unpack(cfg.hoverColor))
        btn.hover:SetBlendMode("ADD")
    end

    -- --------------------------------------------------------
    -- CLICK / PUSHED FEEDBACK
    -- --------------------------------------------------------

    if not btn.pushedOverlay then
        btn.pushedOverlay = btn:CreateTexture(nil, "OVERLAY", nil, 1)
        btn.pushedOverlay:SetAllPoints(btn.icon or btn)
        btn.pushedOverlay:SetColorTexture(1, 1, 1, 0.22)
        btn.pushedOverlay:SetBlendMode("ADD")
        btn.pushedOverlay:SetAlpha(0)
    end

    -- --------------------------------------------------------
    -- COOLDOWN
    -- --------------------------------------------------------

    if btn.cooldown and cfg.showCooldown then

        btn.cooldown:SetAllPoints(btn.icon or btn)
        btn.cooldown:SetDrawEdge(false)
        btn.cooldown:SetHideCountdownNumbers(false)
        btn.cooldown:SetSwipeColor(0, 0, 0, 0.8)
        btn.cooldown:SetFrameLevel(btn:GetFrameLevel() + 1)
    end

    -- --------------------------------------------------------
    -- HOTKEY TEXT
    -- --------------------------------------------------------

    if not btn.hotkeyText then
        btn.hotkeyText = btn:CreateFontString(nil, "OVERLAY")
    end
    btn.hotkeyText:SetFont(STANDARD_TEXT_FONT, 8, "OUTLINE")
    btn.hotkeyText:SetPoint("TOPRIGHT", btn, "TOPRIGHT", -2, -2)
    btn.hotkeyText:SetTextColor(0.75, 0.75, 0.75, 1)
    btn.hotkeyText:SetAlpha(cfg.showHotkey and 1 or 0)

    -- --------------------------------------------------------
    -- COUNT TEXT (Stack-Anzahl)
    -- --------------------------------------------------------

    if not btn.countText then
        btn.countText = btn:CreateFontString(nil, "OVERLAY")
    end
    btn.countText:SetFont(STANDARD_TEXT_FONT, 7, "OUTLINE")
    btn.countText:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", -1, 1)
    btn.countText:SetJustifyH("RIGHT")
    btn.countText:SetTextColor(1, 1, 1, 1)
    btn.countText:SetAlpha(cfg.showCount and 1 or 0)

    -- --------------------------------------------------------
    -- HOVER SCRIPTS  (Border-Farbe)
    -- --------------------------------------------------------

    if not btn._styledHooks then

        btn._styledHooks = true

        btn:HookScript("OnEnter", function(self)
            if self.border then
                self.border:SetBackdropBorderColor(
                    cfg.hoverColor[1],
                    cfg.hoverColor[2],
                    cfg.hoverColor[3],
                    1
                )
            end
        end)

        btn:HookScript("OnLeave", function(self)
            if self.border then
                self.border:SetBackdropBorderColor(unpack(cfg.borderColor))
            end
        end)
    end
end
