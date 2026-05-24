local AddOnName, ns = ...
local RexUI = _G["RexUI"] or ns.RexUI
if not RexUI then return end

RexUI.MicroMenu = RexUI.MicroMenu or {}
local MM = RexUI.MicroMenu

MM.DefaultConfig = {
    enabled = true,
    point = "BOTTOM",
    relPoint = "BOTTOM",
    x = 0,
    y = 40,
}

local function copyConfig(defaults, saved)
    local cfg = {}
    for k, v in pairs(defaults) do
        cfg[k] = v
    end
    if type(saved) == "table" then
        for k, v in pairs(saved) do
            cfg[k] = v
        end
    end
    return cfg
end

function MM:GetConfig()
    local profile = RexUI.GetProfile and RexUI:GetProfile()
    return copyConfig(self.DefaultConfig, profile and profile.microMenu)
end

function MM:Save(key, value)
    local profile = RexUI.GetProfile and RexUI:GetProfile()
    if not profile then return end
    profile.microMenu = profile.microMenu or {}
    profile.microMenu[key] = value
end

function MM:Update()
    local cfg = self:GetConfig()
    local menu = _G.MicroMenuContainer or _G.MicroMenu
    if not menu then return end

    if cfg.enabled == false then
        menu:SetAlpha(1)
        menu:EnableMouse(true)
        if self.Mover then self.Mover:Hide() end
        return
    end

    menu:SetAlpha(1)

    if self.Mover then
        self.Mover:Show()
    end
end

function MM:CreateMover()
    if self.Mover then return end

    local menu = _G.MicroMenuContainer or _G.MicroMenu
    if not menu then return end

    local mover = CreateFrame("Frame", nil, menu)
    mover:SetAllPoints(menu)
    mover:SetFrameLevel(menu:GetFrameLevel() + 10)
    mover:EnableMouse(true)
    mover:RegisterForDrag("LeftButton")

    mover.Bg = mover:CreateTexture(nil, "BACKGROUND")
    mover.Bg:SetColorTexture(0.2, 0.6, 1, 0.2)
    mover.Bg:SetAllPoints(mover)

    mover.Label = mover:CreateFontString(nil, "OVERLAY")
    mover.Label:SetFont(STANDARD_TEXT_FONT, 9, "OUTLINE")
    mover.Label:SetPoint("CENTER")
    mover.Label:SetText("MicroMenu")

    mover:SetScript("OnDragStart", function()
        mover.dragged = true
        menu:SetMovable(true)
        menu:StartMoving()
    end)

    mover:SetScript("OnDragStop", function()
        menu:StopMovingOrSizing()
        local point, _, relPoint, x, y = menu:GetPoint()
        if point then
            MM:Save("point", point)
            MM:Save("relPoint", relPoint or point)
            MM:Save("x", math.floor((x or 0) + 0.5))
            MM:Save("y", math.floor((y or 0) + 0.5))
        end
    end)

    mover:SetScript("OnMouseUp", function()
        if mover.dragged then
            mover.dragged = false
            return
        end
        if RexUI.ConfigUI and RexUI.ConfigUI.OpenMicroMenuSettings then
            RexUI.ConfigUI:OpenMicroMenuSettings()
        end
    end)

    mover:Hide()
    self.Mover = mover
end

function MM:ShowMover()
    if self.Mover then self.Mover:Show() end
end

function MM:HideMover()
    if self.Mover then self.Mover:Hide() end
end

function MM:Initialize()
    local menu = _G.MicroMenuContainer or _G.MicroMenu
    if not menu then return end

    self:CreateMover()
    self:Update()

    hooksecurefunc("UpdateMicroButtons", function()
        MM:Update()
    end)
end

local initFrame = CreateFrame("Frame")
initFrame:RegisterEvent("PLAYER_LOGIN")
initFrame:SetScript("OnEvent", function(self)
    self:UnregisterAllEvents()
    if RexUI.MicroMenu then
        RexUI.MicroMenu:Initialize()
    end
end)
