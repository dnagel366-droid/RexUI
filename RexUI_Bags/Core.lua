local AddOnName, ns = ...
local RexUI = _G["RexUI"] or ns.RexUI
if not RexUI then return end

RexUI.Bags = RexUI.Bags or {}
local B = RexUI.Bags

local QUALITY_COLORS = {
    [0] = {0.5, 0.5, 0.5},
    [1] = {1.0, 1.0, 1.0},
    [2] = {0.12, 1.0, 0.12},
    [3] = {0.12, 0.42, 1.0},
    [4] = {0.64, 0.21, 0.93},
    [5] = {1.0, 0.5, 0.0},
    [6] = {0.88, 0.72, 0.16},
}

local bagFrame, mover, eventFrame
local bagButtons = {}
local updatingBagBar = false
local HideBlizzardFrames
local searchText = ""
local toggleButton
local hiddenBags = {}

local function GetConfig()
    local profile = RexUI:GetProfile()
    profile.bags = profile.bags or {}
    return profile.bags
end

local function Save(key, value)
    local profile = RexUI:GetProfile()
    if not profile then return end
    profile.bags = profile.bags or {}
    profile.bags[key] = value
end

local function GetMoneyText()
    local money = GetMoney and GetMoney() or 0
    local gold = math.floor(money / 10000)
    local silver = math.floor((money % 10000) / 100)
    local copper = money % 100
    return string.format("%s |TInterface\\MoneyFrame\\UI-GoldIcon:11:11:0:0|t %d |TInterface\\MoneyFrame\\UI-SilverIcon:11:11:0:0|t %d |TInterface\\MoneyFrame\\UI-CopperIcon:11:11:0:0|t",
        BreakUpLargeNumbers(gold), silver, copper)
end

local function GetDurabilityPercent()
    local totalCurrent, totalMax = 0, 0

    for slot = 1, 18 do
        local current, maximum = GetInventoryItemDurability(slot)
        if current and maximum and maximum > 0 then
            totalCurrent = totalCurrent + current
            totalMax = totalMax + maximum
        end
    end

    if totalMax == 0 then
        return nil
    end

    return math.floor(((totalCurrent / totalMax) * 100) + 0.5)
end

local function GetDurabilityText()
    local percent = GetDurabilityPercent()
    if not percent then
        return "Rüstung: --"
    end

    local color = "FF00FF66"
    if percent < 30 then
        color = "FFFF3333"
    elseif percent < 70 then
        color = "FFFFCC00"
    end

    return string.format("Rüstung: |c%s%d%%|r", color, percent)
end

local function SlotMatchesSearch(info)
    if searchText == "" then return true end
    if not info or not info.link then return false end

    local name = C_Item and C_Item.GetItemInfo and C_Item.GetItemInfo(info.link)
    if not name and GetItemInfo then
        name = GetItemInfo(info.link)
    end
    if not name then return true end

    return string.find(string.lower(name), string.lower(searchText), 1, true) ~= nil
end

local function GetQualityColor(quality)
    local c = QUALITY_COLORS[quality]
    if c then return c[1], c[2], c[3] end
    local r, g, b = GetItemQualityColor(quality)
    if r then return r, g, b end
    return 0.5, 0.5, 0.5
end

local function GetSlotInfo(bagID, slotIndex)
    local ok, info = pcall(C_Container.GetContainerItemInfo, bagID, slotIndex)
    local link
    local ok2, linkResult = pcall(C_Container.GetContainerItemLink, bagID, slotIndex)
    if ok2 then link = linkResult end

    info = ok and info or nil

    return {
        bagID = bagID,
        slotIndex = slotIndex,
        icon = info and info.iconFileID,
        count = info and info.stackCount,
        quality = (info and info.quality) or 0,
        isLocked = info and info.isLocked,
        link = link,
        cooldownStart = info and info.cooldownStartTime,
        cooldownDuration = info and info.cooldownDuration,
    }
end

local function AddBagSlots(slots, bagID)
    local ok, numSlots = pcall(C_Container.GetContainerNumSlots, bagID)
    if not ok then return end
    if not numSlots or numSlots <= 0 then return end

    for slotIndex = 1, numSlots do
        slots[#slots + 1] = GetSlotInfo(bagID, slotIndex)
    end
end

local function CollectSlots()
    local slots = {}

    for bagID = 0, 4 do
        if not hiddenBags[bagID] then
            AddBagSlots(slots, bagID)
        end
    end

    if not hiddenBags[5] then
        AddBagSlots(slots, 5)
    end

    if BankFrame and BankFrame:IsShown() then
        if not hiddenBags[-1] then
            AddBagSlots(slots, -1)
        end

        for bankSlot = 1, NUM_BANKBAGSLOTS or 7 do
            local ok, bagID = pcall(C_Container.GetBankBagSlot, bankSlot)
            if ok and bagID and not hiddenBags[bagID] then
                AddBagSlots(slots, bagID)
            end
        end
    end

    return slots
end

local function GetItemButtonParent(bagID)
    if not bagFrame or bagID == nil then return bagFrame end

    bagFrame.itemParents = bagFrame.itemParents or {}

    local parent = bagFrame.itemParents[bagID]
    if not parent then
        local suffix = bagID < 0 and ("Neg" .. math.abs(bagID)) or tostring(bagID)
        parent = CreateFrame("Frame", "RexUIBagItemParent" .. suffix, bagFrame)
        parent:SetAllPoints(bagFrame)
        bagFrame.itemParents[bagID] = parent
    end

    parent:SetID(bagID)
    parent:Show()
    return parent
end

local function CreateItemButton(index)
    -- ContainerFrameItemButtonTemplate: Blizzards eigenes sicheres Button-Template.
    -- UseContainerItem, PickupContainerItem etc. sind darin bereits im sicheren
    -- Kontext implementiert – kein ADDON_ACTION_FORBIDDEN moeglich.
    local btn = CreateFrame("ItemButton", "RexUIBagButton" .. index, bagFrame, "ContainerFrameItemButtonTemplate")
    btn:RegisterForClicks("AnyUp")
    btn:RegisterForDrag("LeftButton")

    -- Blizzard-Texturen entfernen, eigene Optik drueberlegen
    for _, region in ipairs({ btn:GetRegions() }) do
        if region.IsObjectType and region:IsObjectType("Texture") then
            region:SetTexture(nil)
            region:SetAlpha(0)
        end
    end

    btn.bg = btn:CreateTexture(nil, "BACKGROUND")
    btn.bg:SetAllPoints(btn)
    btn.bg:SetColorTexture(0.02, 0.015, 0.025, 0.92)

    -- icon: Blizzards eigenes NormalTexture-Icon nutzen
    btn.icon = btn.icon or btn.Icon
    if not btn.icon then
        btn.icon = btn:CreateTexture(nil, "ARTWORK")
    end
    btn.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    btn.icon:SetAlpha(1)
    btn.icon:ClearAllPoints()
    btn.icon:SetAllPoints(btn)

    btn.border = CreateFrame("Frame", nil, btn, "BackdropTemplate")
    btn.border:SetAllPoints(btn)
    btn.border:SetFrameLevel(btn:GetFrameLevel() + 2)
    btn.border:SetBackdrop({
        edgeFile = "Interface\\Buttons\\WHITE8x8",
        edgeSize = 1,
    })
    btn.border:SetBackdropBorderColor(0.3, 0.3, 0.3, 1)

    -- count: Blizzards eigenes Count-FontString nutzen falls vorhanden
    btn.count = btn.count or btn.Count
    if not btn.count then
        btn.count = btn:CreateFontString(nil, "OVERLAY")
        btn.count:SetFont(STANDARD_TEXT_FONT, 10, "OUTLINE")
        btn.count:SetTextColor(1, 1, 1, 1)
    end

    -- cooldown: vom Template bereits vorhanden als btn.Cooldown
    btn.cooldown = btn.Cooldown or CreateFrame("Cooldown", nil, btn, "CooldownFrameTemplate")
    btn.cooldown:SetDrawEdge(false)
    btn.cooldown:SetDrawSwipe(true)
    btn.cooldown:SetSwipeColor(0, 0, 0, 0.8)
    if btn.cooldown.SetHideCountdownNumbers then
        btn.cooldown:SetHideCountdownNumbers(false)
    end

    -- Tooltip: Blizzards OnEnter ist bereits im Template, wir erweitern per HookScript
    btn:HookScript("OnEnter", function(self)
        if not self.SlotID or not self.BagID then return end
        GameTooltip_SetDefaultAnchor(GameTooltip, self)
        GameTooltip:SetBagItem(self.BagID, self.SlotID)
        GameTooltip:Show()
    end)

    btn:HookScript("OnLeave", function()
        GameTooltip_Hide()
    end)

    return btn
end

local function GetBagSlotIcon(bagID)
    if bagID == 0 then
        return "Interface\\Buttons\\Button-Backpack-Up"
    end

    if ContainerIDToInventoryID and GetInventoryItemTexture then
        local invID = ContainerIDToInventoryID(bagID)
        local texture = invID and GetInventoryItemTexture("player", invID)
        if texture then return texture end
    end

    return "Interface\\Buttons\\Button-Backpack-Up"
end

local function CreateBagSlotButton(index, bagID)
    local btn = CreateFrame("Button", nil, bagFrame, "BackdropTemplate")
    btn.bagID = bagID
    btn:SetSize(22, 22)
    btn:SetFrameLevel(bagFrame:GetFrameLevel() + 6)
    btn:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        edgeSize = 1,
    })
    btn:SetBackdropColor(0.02, 0.015, 0.025, 0.95)
    btn:SetBackdropBorderColor(0.62, 0.12, 0.80, 0.95)

    btn.icon = btn:CreateTexture(nil, "ARTWORK")
    btn.icon:SetPoint("TOPLEFT", btn, "TOPLEFT", 1, -1)
    btn.icon:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", -1, 1)
    btn.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    btn.icon:SetTexture(GetBagSlotIcon(bagID))

    btn.check = btn:CreateTexture(nil, "OVERLAY")
    btn.check:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", 2, -2)
    btn.check:SetSize(10, 10)
    btn.check:SetAtlas("common-icon-checkmark")

    btn:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        local invID = bagID ~= 0 and ContainerIDToInventoryID and ContainerIDToInventoryID(bagID)
        local hasInventoryTooltip = invID and GameTooltip:SetInventoryItem("player", invID)
        if not hasInventoryTooltip then
            local name = bagID == 0 and BACKPACK_TOOLTIP or (C_Container and C_Container.GetBagName and C_Container.GetBagName(bagID))
            GameTooltip:AddLine(name or ("Tasche " .. tostring(bagID)))
        end
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine("Klicken: Tasche ein-/ausblenden", 0.7, 0.7, 0.7)
        GameTooltip:AddLine("Rechtsklick: alle Taschen anzeigen", 0.7, 0.7, 0.7)
        GameTooltip:Show()
    end)

    btn:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)

    btn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    btn:SetScript("OnClick", function(self, button)
        if button == "RightButton" then
            wipe(hiddenBags)
        else
            hiddenBags[self.bagID] = not hiddenBags[self.bagID] or nil
        end

        if B.UpdateLayout then
            B:UpdateLayout()
        end
    end)

    return btn
end

local function EnsureBagSlotButtons()
    if not bagFrame then return end

    bagFrame.bagSlotButtons = bagFrame.bagSlotButtons or {}

    for bagID = 0, 4 do
        if not bagFrame.bagSlotButtons[bagID + 1] then
            bagFrame.bagSlotButtons[bagID + 1] = CreateBagSlotButton(bagID + 1, bagID)
        end
    end
end

local function UpdateButton(btn, info)
    btn.BagID = info.bagID
    btn.SlotID = info.slotIndex
    btn:SetID(info.slotIndex)

    local parent = GetItemButtonParent(info.bagID)
    if parent and btn:GetParent() ~= parent then
        btn:SetParent(parent)
    end

    btn.icon:SetTexture(info.icon or nil)
    btn.icon:SetAlpha(1)
    btn.icon:SetDesaturated(info.isLocked and true or false)
    btn.icon:SetShown(info.icon ~= nil)

    local r, g, b = 0.23, 0.13, 0.24
    if info.icon and info.quality and info.quality > 1 then
        r, g, b = GetQualityColor(info.quality or 0)
    end
    btn.border:SetBackdropBorderColor(r, g, b, 1)

    if info.count and info.count > 1 then
        btn.count:SetText(info.count)
        btn.count:Show()
    else
        btn.count:SetText("")
        btn.count:Hide()
    end

    if info.cooldownDuration and info.cooldownDuration > 0 and info.cooldownStart then
        btn.cooldown:SetCooldown(info.cooldownStart, info.cooldownDuration)
        btn.cooldown:Show()
    else
        btn.cooldown:Hide()
    end

    btn:Show()
end

local function StripTextures(frame)
    if not frame or not frame.GetRegions then return end

    for _, region in ipairs({ frame:GetRegions() }) do
        if region and region.IsObjectType and region:IsObjectType("Texture") then
            region:SetTexture(nil)
            region:SetAlpha(0)
        end
    end
end

local function HideRegion(region)
    if region and region.Hide then
        region:Hide()
    elseif region and region.SetAlpha then
        region:SetAlpha(0)
    end
end

local function Clamp(value, minValue, maxValue)
    value = tonumber(value) or minValue
    if value < minValue then return minValue end
    if value > maxValue then return maxValue end
    return value
end

local function GetVisualSlotInset()
    return 1
end

local function GetBagFrameScale()
    local cfg = GetConfig()
    return Clamp(cfg.scale or 1, 0.5, 2)
end

local function GetLayoutMetrics()
    local scale = GetBagFrameScale()
    local size = math.floor((36 * scale) + 0.5)
    local spacing = math.max(1, math.floor((3 * scale) + 0.5))
    local topOffset = math.floor((50 * scale) + 0.5)
    local horizontalPadding = math.floor((10 * scale) + 0.5)
    local headerHeight = math.floor((55 * scale) + 0.5)
    local footerHeight = math.floor((22 * scale) + 0.5)

    return size, spacing, topOffset, horizontalPadding, headerHeight, footerHeight
end

local function StyleControlButton(button)
    if not button then return end

    if not button._rexControlSkinned then
        button._rexControlSkinned = true
        StripTextures(button)

        button.RexUIBackdrop = CreateFrame("Frame", nil, button, "BackdropTemplate")
        button.RexUIBackdrop:SetAllPoints(button)
        button.RexUIBackdrop:SetFrameLevel(math.max(0, button:GetFrameLevel() - 1))
        button.RexUIBackdrop:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\Buttons\\WHITE8X8",
            edgeSize = 1,
        })

        local icon = button.Icon or button.icon or button:GetNormalTexture()
        if icon then
            button.RexUIIcon = icon
            icon:ClearAllPoints()
            icon:SetPoint("TOPLEFT", button, "TOPLEFT", 3, -3)
            icon:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", -3, 3)
            icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
            icon:SetAlpha(1)
            icon:Show()
        end
    end

    button.RexUIBackdrop:SetBackdropColor(0.02, 0.015, 0.025, 0.95)
    button.RexUIBackdrop:SetBackdropBorderColor(0.62, 0.12, 0.80, 0.95)
end

local function StyleBlizzardItemButton(button)
    if not button or button._rexSkinned then return end
    button._rexSkinned = true

    StripTextures(button)

    if button.SetBackdrop then
        button:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\Buttons\\WHITE8X8",
            edgeSize = 1,
        })
        button:SetBackdropColor(0.02, 0.015, 0.025, 0.92)
        button:SetBackdropBorderColor(0.23, 0.13, 0.24, 0.95)
    elseif not button.RexUIBackdrop then
        button.RexUIBackdrop = CreateFrame("Frame", nil, button, "BackdropTemplate")
        button.RexUIBackdrop:SetAllPoints(button)
        button.RexUIBackdrop:SetFrameLevel(math.max(0, button:GetFrameLevel() - 1))
        button.RexUIBackdrop:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\Buttons\\WHITE8X8",
            edgeSize = 1,
        })
        button.RexUIBackdrop:SetBackdropColor(0.02, 0.015, 0.025, 0.92)
        button.RexUIBackdrop:SetBackdropBorderColor(0.23, 0.13, 0.24, 0.95)
    end

    local icon = button.icon or button.Icon
    if icon then
        button.RexUIIcon = icon
        icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
        icon:SetAlpha(1)
    end

    HideRegion(button.IconBorder)
    HideRegion(button.NormalTexture)
    HideRegion(button.NewItemTexture)
    HideRegion(button.BattlepayItemTexture)

    if button.searchOverlay and button.searchOverlay.SetColorTexture then
        button.searchOverlay:SetColorTexture(0, 0, 0, 0.75)
    end
end

local function ApplyBlizzardItemButtonConfig(button)
    local icon = button and (button.RexUIIcon or button.icon or button.Icon)
    if not icon then return end

    local inset = GetVisualSlotInset()
    icon:ClearAllPoints()
    icon:SetPoint("TOPLEFT", button, "TOPLEFT", inset, -inset)
    icon:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", -inset, inset)
end

local function UpdateBlizzardItemButton(button)
    if not button then return end

    StyleBlizzardItemButton(button)
    ApplyBlizzardItemButtonConfig(button)

    local bagID = button.GetBagID and button:GetBagID()
    local slotID = button.GetID and button:GetID()
    if button.GetSlotAndBagID then
        slotID, bagID = button:GetSlotAndBagID()
    end

    local info = bagID and slotID and GetSlotInfo(bagID, slotID)
    if not info then return end

    local icon = button.RexUIIcon or button.icon or button.Icon
    if icon then
        if info.icon then
            icon:SetTexture(info.icon)
            icon:SetAlpha(1)
            icon:Show()
        else
            icon:SetTexture(nil)
            icon:SetAlpha(0)
            icon:Hide()
        end
    end

    HideRegion(button.IconQuestTexture)
    HideRegion(button.JunkIcon)
    HideRegion(button.UpgradeIcon)
    HideRegion(button.ItemContextOverlay)

    local r, g, b = 0.23, 0.13, 0.24
    if info.icon and info.quality and info.quality > 1 then
        r, g, b = GetQualityColor(info.quality or 0)
    end

    if button.SetBackdropBorderColor then
        button:SetBackdropBorderColor(r, g, b, 1)
    elseif button.RexUIBackdrop then
        button.RexUIBackdrop:SetBackdropBorderColor(r, g, b, 1)
    end
end

local function StyleBlizzardContainer(frame)
    if not frame then return end

    if not frame._rexContainerSkinned then
        frame._rexContainerSkinned = true

        StripTextures(frame)

        HideRegion(frame.Bg)
        HideRegion(frame.Background)
        HideRegion(frame.NineSlice)
        HideRegion(frame.TopTileStreaks)
        HideRegion(frame.Portrait)
        HideRegion(frame.PortraitContainer)

        if frame.TitleContainer then
            StripTextures(frame.TitleContainer)
            HideRegion(frame.TitleContainer.Background)
            HideRegion(frame.TitleContainer.Left)
            HideRegion(frame.TitleContainer.Middle)
            HideRegion(frame.TitleContainer.Right)
        end

        if not frame.RexUIPanel then
            frame.RexUIPanel = CreateFrame("Frame", nil, frame, "BackdropTemplate")
            frame.RexUIPanel:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)
            frame.RexUIPanel:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, 0)
            frame.RexUIPanel:SetFrameLevel(math.max(0, frame:GetFrameLevel() - 1))
            frame.RexUIPanel:SetBackdrop({
                bgFile = "Interface\\Buttons\\WHITE8X8",
                edgeFile = "Interface\\Buttons\\WHITE8X8",
                edgeSize = 1,
            })
        end

        frame.RexUIPanel:SetBackdropColor(0.02, 0.015, 0.025, 0.90)
        frame.RexUIPanel:SetBackdropBorderColor(0.62, 0.12, 0.80, 0.95)

        if frame.TitleContainer and frame.TitleContainer.TitleText then
            frame.TitleContainer.TitleText:SetTextColor(0.92, 0.20, 1.00, 1)
        end

        StyleControlButton(frame.CloseButton)
        StyleControlButton(frame.PortraitButton)
        if frame.PortraitButton then
            frame.PortraitButton:SetSize(frame == _G.ContainerFrameCombinedBags and 34 or 28, frame == _G.ContainerFrameCombinedBags and 34 or 28)
            frame.PortraitButton:ClearAllPoints()
            frame.PortraitButton:SetPoint("TOPLEFT", frame, "TOPLEFT", 6, -6)
        end

        if frame.UpdateItems then
            pcall(hooksecurefunc, frame, "UpdateItems", function(container)
                StyleBlizzardContainer(container)
            end)
        end
    end

    pcall(frame.SetScale, frame, GetBagFrameScale())

    if frame.RexUIPanel then
        frame.RexUIPanel:SetBackdropColor(0.02, 0.015, 0.025, 0.90)
        frame.RexUIPanel:SetBackdropBorderColor(0.62, 0.12, 0.80, 0.95)
    end

    if frame.EnumerateValidItems then
        for _, button in frame:EnumerateValidItems() do
            UpdateBlizzardItemButton(button)
        end
    end
end

local function SkinAllBlizzardBags()
    if C_CVar and C_CVar.SetCVar then
        C_CVar.SetCVar("combinedBags", "1")
    elseif SetCVar then
        SetCVar("combinedBags", "1")
    end

    for i = 1, NUM_CONTAINER_FRAMES or 5 do
        StyleBlizzardContainer(_G["ContainerFrame" .. i])
    end

    StyleBlizzardContainer(_G.ContainerFrameCombinedBags)

    if _G.BagItemSearchBox and not _G.BagItemSearchBox._rexSkinned then
        local searchBox = _G.BagItemSearchBox
        searchBox._rexSkinned = true

        StripTextures(searchBox)

        if not searchBox.RexUIBackdrop then
            searchBox.RexUIBackdrop = CreateFrame("Frame", nil, searchBox, "BackdropTemplate")
            searchBox.RexUIBackdrop:SetPoint("TOPLEFT", searchBox, "TOPLEFT", -2, 2)
            searchBox.RexUIBackdrop:SetPoint("BOTTOMRIGHT", searchBox, "BOTTOMRIGHT", 2, -2)
            searchBox.RexUIBackdrop:SetFrameLevel(math.max(0, searchBox:GetFrameLevel() - 1))
            searchBox.RexUIBackdrop:SetBackdrop({
                bgFile = "Interface\\Buttons\\WHITE8X8",
                edgeFile = "Interface\\Buttons\\WHITE8X8",
                edgeSize = 1,
            })
        end
    end

    if _G.BagItemSearchBox and _G.BagItemSearchBox.RexUIBackdrop then
        _G.BagItemSearchBox.RexUIBackdrop:SetBackdropColor(0.02, 0.015, 0.025, 0.92)
        _G.BagItemSearchBox.RexUIBackdrop:SetBackdropBorderColor(0.62, 0.12, 0.80, 0.95)
    end

    StyleControlButton(_G.BagItemAutoSortButton)
end

function B:Refresh()
    self:UpdateBagBar()
    if bagFrame and bagFrame:IsShown() then
        self:UpdateLayout()
        HideBlizzardFrames()
    end

    if C_Timer and C_Timer.After then
        C_Timer.After(0, function()
            B:UpdateBagBar()
            if bagFrame and bagFrame:IsShown() then
                B:UpdateLayout()
                HideBlizzardFrames()
            end
        end)
    end
end

local function StyleBagBarButton(button)
    if not button then return end

    if not button._rexBagBarSkinned then
        button._rexBagBarSkinned = true
        StripTextures(button)

        if not button.RexUIBackdrop then
            button.RexUIBackdrop = CreateFrame("Frame", nil, button, "BackdropTemplate")
            button.RexUIBackdrop:SetAllPoints(button)
            button.RexUIBackdrop:SetFrameLevel(math.max(0, button:GetFrameLevel() - 1))
            button.RexUIBackdrop:SetBackdrop({
                bgFile = "Interface\\Buttons\\WHITE8X8",
                edgeFile = "Interface\\Buttons\\WHITE8X8",
                edgeSize = 1,
            })
        end

        local icon = button.icon or button.Icon or button:GetNormalTexture()
        if icon then
            button.RexUIIcon = icon
            icon:ClearAllPoints()
            icon:SetPoint("TOPLEFT", button, "TOPLEFT", 2, -2)
            icon:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", -2, 2)
            icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
            icon:SetAlpha(1)
        end

        HideRegion(button.IconBorder)
        HideRegion(button.NormalTexture)
        HideRegion(button.HighlightTexture)
    end

    if button.RexUIBackdrop then
        button.RexUIBackdrop:SetBackdropColor(0.05, 0.05, 0.06, 0.85)
        button.RexUIBackdrop:SetBackdropBorderColor(RexUI:GetColor("border"))
    end
end

local function HideBagBarButton(button)
    if not button then return end
    button:Hide()
    button:SetAlpha(0)
    button:EnableMouse(false)
end

function B:UpdateBagBar()
    if InCombatLockdown and InCombatLockdown() then return end
    if updatingBagBar then return end
    updatingBagBar = true

    local bar = _G.BagsBar
    if bar then
        bar:Hide()
        bar:SetAlpha(0)
        bar:EnableMouse(false)
    end

    HideBagBarButton(_G.MainMenuBarBackpackButton)
    HideBagBarButton(_G.BagBarExpandToggle)

    if _G.MainMenuBarBagManager and _G.MainMenuBarBagManager.EnumerateBagButtons then
        for _, bagButton in _G.MainMenuBarBagManager:EnumerateBagButtons() do
            HideBagBarButton(bagButton)
        end
    end

    updatingBagBar = false
end

function B:UpdateLayout()
    if not bagFrame then return end

    local cfg = GetConfig()
    local size, spacing, topOffset, horizontalPadding, headerHeight, footerHeight = GetLayoutMetrics()
    EnsureBagSlotButtons()

    local items = CollectSlots()
    local numItems = #items

    if numItems == 0 then
        bagFrame:SetScale(1)
        bagFrame:SetSize(180, 60)
        bagFrame:Show()
        return
    end

    local cols = math.max(1, math.ceil(math.sqrt(numItems)))
    local rows = math.ceil(numItems / cols)

    for i = #bagButtons + 1, numItems do
        bagButtons[i] = CreateItemButton(i)
    end

    for i = 1, numItems do
        local btn = bagButtons[i]
        btn:SetSize(size, size)

        local col = (i - 1) % cols
        local row = math.floor((i - 1) / cols)
        btn:ClearAllPoints()
        btn:SetPoint("TOPLEFT", bagFrame, "TOPLEFT", horizontalPadding + col * (size + spacing), -topOffset - row * (size + spacing))

        btn.icon:ClearAllPoints()
        btn.icon:SetPoint("TOPLEFT", btn, "TOPLEFT", 1, -1)
        btn.icon:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", -1, 1)

        btn.cooldown:ClearAllPoints()
        btn.cooldown:SetAllPoints(btn.icon)

        btn.count:ClearAllPoints()
        btn.count:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", -2, 2)

        UpdateButton(btn, items[i])
        if SlotMatchesSearch(items[i]) then
            btn:SetAlpha(1)
        else
            btn:SetAlpha(0.25)
        end
    end

    for i = numItems + 1, #bagButtons do
        bagButtons[i]:Hide()
    end

    local gridW = horizontalPadding * 2 + cols * (size + spacing) - spacing
    local gridH = headerHeight + rows * (size + spacing) - spacing + footerHeight
    bagFrame:SetScale(1)
    bagFrame:SetSize(gridW + 10, gridH + 10)
    if bagFrame.closeButton then
        local controlSize = math.max(18, math.floor((22 * GetBagFrameScale()) + 0.5))
        bagFrame.closeButton:SetSize(controlSize, controlSize)
        bagFrame.closeButton:ClearAllPoints()
        bagFrame.closeButton:SetPoint("TOPRIGHT", bagFrame, "TOPRIGHT", -4, -4)
    end
    if bagFrame.sortButton and bagFrame.closeButton then
        local controlSize = math.max(18, math.floor((22 * GetBagFrameScale()) + 0.5))
        bagFrame.sortButton:SetSize(controlSize, controlSize)
        bagFrame.sortButton:ClearAllPoints()
        bagFrame.sortButton:SetPoint("TOPRIGHT", bagFrame.closeButton, "TOPLEFT", -4, 0)
    end
    if bagFrame.bagSlotButtons and bagFrame.sortButton then
        local controlSize = math.max(18, math.floor((22 * GetBagFrameScale()) + 0.5))
        local anchor = bagFrame.sortButton
        for _, btn in ipairs(bagFrame.bagSlotButtons) do
            btn:SetFrameLevel(bagFrame:GetFrameLevel() + 6)
            btn:SetSize(controlSize, controlSize)
            btn.icon:ClearAllPoints()
            btn.icon:SetPoint("TOPLEFT", btn, "TOPLEFT", 1, -1)
            btn.icon:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", -1, 1)
            btn.icon:SetTexture(GetBagSlotIcon(btn.bagID))
            if btn.check then
                btn.check:SetShown(not hiddenBags[btn.bagID])
            end
            btn:SetAlpha(hiddenBags[btn.bagID] and 0.45 or 1)
            btn:ClearAllPoints()
            btn:SetPoint("TOPRIGHT", anchor, "TOPLEFT", -4, 0)
            btn:Show()
            anchor = btn
        end
    end
    if bagFrame.searchBox then
        local controlsWidth = 0
        if bagFrame.closeButton then controlsWidth = controlsWidth + bagFrame.closeButton:GetWidth() + 4 end
        if bagFrame.sortButton then controlsWidth = controlsWidth + bagFrame.sortButton:GetWidth() + 4 end
        if bagFrame.bagSlotButtons then
            controlsWidth = controlsWidth + (#bagFrame.bagSlotButtons * (math.max(18, math.floor((22 * GetBagFrameScale()) + 0.5)) + 4))
        end

        bagFrame.searchBox:ClearAllPoints()
        bagFrame.searchBox:SetPoint("TOPLEFT", bagFrame, "TOPLEFT", horizontalPadding, -math.max(22, math.floor((24 * GetBagFrameScale()) + 0.5)))
        bagFrame.searchBox:SetSize(math.max(90, math.min(180, gridW - controlsWidth - 24)), math.max(16, math.floor((18 * GetBagFrameScale()) + 0.5)))
    end
    if bagFrame.moneyText then
        bagFrame.moneyText:SetText(GetMoneyText())
    end
    if bagFrame.durabilityText then
        bagFrame.durabilityText:SetText(GetDurabilityText())
    end
    bagFrame:Show()
end

local _rexBagHandling = false
local lastShowAt = 0

local function HideBlizzardContainerFrame(frame)
    if not frame or not frame:IsShown() then return end
    frame._rexBagSuppressHide = true
    frame:Hide()
    frame._rexBagSuppressHide = nil
end

function HideBlizzardFrames()
    for i = 1, NUM_CONTAINER_FRAMES or 5 do
        HideBlizzardContainerFrame(_G["ContainerFrame" .. i])
    end

    HideBlizzardContainerFrame(_G.ContainerFrameCombinedBags)
end

local function ShowBagFrame()
    if not bagFrame then return end
    lastShowAt = GetTime and GetTime() or 0
    if PlaySound and SOUNDKIT and SOUNDKIT.IG_BACKPACK_OPEN then
        PlaySound(SOUNDKIT.IG_BACKPACK_OPEN)
    end
    B:UpdateBagBar()
    B:UpdateLayout()
    bagFrame:Show()
    HideBlizzardFrames()

    if C_Timer and C_Timer.After then
        C_Timer.After(0, function()
            B:UpdateBagBar()
            if bagFrame and bagFrame:IsShown() then
                B:UpdateLayout()
                HideBlizzardFrames()
            end
        end)
    end
end

local function HideBagFrame()
    local now = GetTime and GetTime() or 0
    if now - lastShowAt < 0.15 then return end

    if bagFrame then
        bagFrame:Hide()
        if PlaySound and SOUNDKIT and SOUNDKIT.IG_BACKPACK_CLOSE then
            PlaySound(SOUNDKIT.IG_BACKPACK_CLOSE)
        end
    end
end

function B:Toggle()
    if not bagFrame then return end
    if bagFrame:IsShown() then
        lastShowAt = 0
        HideBagFrame()
    else
        ShowBagFrame()
    end
end

local function SetupBlizzardHooks()
    local hooked = false
    for i = 1, NUM_CONTAINER_FRAMES or 5 do
        local f = _G["ContainerFrame" .. i]
        if f and not f._rexBagHooked then
            f._rexBagHooked = true
            hooked = true
            f:HookScript("OnShow", function()
                if _rexBagHandling or not bagFrame then return end
                _rexBagHandling = true
                ShowBagFrame()
                _rexBagHandling = false
            end)
            f:HookScript("OnHide", function(self)
                if self and self._rexBagSuppressHide then return end
                if _rexBagHandling or not bagFrame then return end
                HideBagFrame()
            end)
        end
    end
    local comb = _G.ContainerFrameCombinedBags
    if comb and not comb._rexBagHooked then
        comb._rexBagHooked = true
        hooked = true
        comb:HookScript("OnShow", function()
            if _rexBagHandling or not bagFrame then return end
            _rexBagHandling = true
            ShowBagFrame()
            _rexBagHandling = false
        end)
        comb:HookScript("OnHide", function(self)
            if self and self._rexBagSuppressHide then return end
            if _rexBagHandling or not bagFrame then return end
            HideBagFrame()
        end)
    end
    return hooked
end

local function InstallHooks()
    pcall(hooksecurefunc, "ContainerFrame_GenerateFrame", function()
        SetupBlizzardHooks()
        B:UpdateBagBar()
        if bagFrame and bagFrame:IsShown() then
            HideBlizzardFrames()
        end
    end)

    pcall(hooksecurefunc, "ContainerFrame_Update", function()
        SetupBlizzardHooks()
        B:UpdateBagBar()
        if bagFrame and bagFrame:IsShown() then
            HideBlizzardFrames()
        end
    end)

    if _G.BagsBar and _G.BagsBar.Layout then
        pcall(hooksecurefunc, _G.BagsBar, "Layout", function()
            B:UpdateBagBar()
        end)
    end

    if _G.MainMenuBarBagManager and _G.MainMenuBarBagManager.OnExpandBarChanged then
        pcall(hooksecurefunc, _G.MainMenuBarBagManager, "OnExpandBarChanged", function()
            B:UpdateBagBar()
        end)
    end

    pcall(hooksecurefunc, "OpenAllBags", function()
        if not bagFrame then return end
        SetupBlizzardHooks()
        ShowBagFrame()
    end)

    pcall(hooksecurefunc, "CloseAllBags", function()
        HideBagFrame()
    end)

    pcall(hooksecurefunc, "CloseBag", function()
        HideBagFrame()
    end)

    pcall(hooksecurefunc, "OpenBankFrame", function()
        if not bagFrame then return end
        SetupBlizzardHooks()
        ShowBagFrame()
    end)

    pcall(hooksecurefunc, "CloseBankFrame", function()
        if bagFrame and bagFrame:IsShown() then
            B:UpdateLayout()
        end
    end)
end

function B:CreateMover()
    if mover then return end
    if InCombatLockdown() then return end
    if not bagFrame then return end

    bagFrame:SetMovable(true)
    bagFrame:SetClampedToScreen(true)

    mover = CreateFrame("Frame", nil, bagFrame, "BackdropTemplate")
    mover:SetAllPoints(bagFrame)
    mover:SetFrameLevel(bagFrame:GetFrameLevel() + 10)

    mover:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        edgeSize = 1,
    })
    mover:SetBackdropColor(0.2, 0.6, 1, 0.2)
    mover:SetBackdropBorderColor(0.2, 0.6, 1, 0.9)

    local label = mover:CreateFontString(nil, "OVERLAY")
    label:SetFont(STANDARD_TEXT_FONT, 11, "OUTLINE")
    label:SetPoint("TOP", mover, "TOP", 0, -8)
    label:SetText("Taschen")
    label:SetTextColor(1, 1, 1, 1)

    mover:EnableMouse(true)
    mover:RegisterForDrag("LeftButton")

    mover:SetScript("OnDragStart", function()
        mover.dragged = true
        bagFrame:StartMoving()
    end)

    mover:SetScript("OnDragStop", function()
        bagFrame:StopMovingOrSizing()
        local point, _, relPoint, x, y = bagFrame:GetPoint()
        if point then
            Save("bagPoint", point)
            Save("bagRelPoint", relPoint or point)
            Save("bagX", math.floor((x or 0) + 0.5))
            Save("bagY", math.floor((y or 0) + 0.5))
        end
    end)

    mover:SetScript("OnMouseUp", function(self)
        if self.dragged then
            self.dragged = false
            return
        end
        if RexUI.ConfigUI and RexUI.ConfigUI.Open then
            RexUI.ConfigUI:Open()
            if RexUI.ConfigUI.SetCategory then
                RexUI.ConfigUI:SetCategory("Taschen")
            end
        end
    end)

    mover:Hide()
end

function B:ShowMover()
    if InCombatLockdown() then
        if RexUI.ActionBars and RexUI.ActionBars.RunOutOfCombat then
            RexUI.ActionBars:RunOutOfCombat("BagsShowMover", function()
                B:ShowMover()
            end)
        end
        return
    end

    if not bagFrame then return end

    bagFrame:Show()
    B:CreateMover()
    if mover then
        mover:SetAllPoints(bagFrame)
        mover:Show()
    end
end

function B:HideMover()
    if mover then
        mover:Hide()
    end
end

function B:ApplyBindings()
    if not toggleButton then return end
    if InCombatLockdown and InCombatLockdown() then return end

    ClearOverrideBindings(toggleButton)

    local function bindCommand(command)
        local key1, key2 = GetBindingKey(command)
        if key1 then
            SetOverrideBindingClick(toggleButton, false, key1, toggleButton:GetName(), "LeftButton")
        end
        if key2 then
            SetOverrideBindingClick(toggleButton, false, key2, toggleButton:GetName(), "LeftButton")
        end
    end

    bindCommand("OPENALLBAGS")
    bindCommand("TOGGLEBACKPACK")
end

function B:Initialize()
    if self._initialized then return end
    self._initialized = true

    if C_CVar and C_CVar.SetCVar then
        C_CVar.SetCVar("combinedBags", "1")
    elseif SetCVar then
        SetCVar("combinedBags", "1")
    end

    local profile = RexUI:GetProfile()
    if profile then
        profile.bags = profile.bags or {}
    end

    bagFrame = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
    bagFrame:SetFrameStrata("MEDIUM")
    bagFrame:SetFrameLevel(10)
    bagFrame:SetClampedToScreen(true)

    bagFrame:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        edgeSize = 1,
    })
    bagFrame:SetBackdropColor(0.02, 0.015, 0.025, 0.92)
    bagFrame:SetBackdropBorderColor(0.62, 0.12, 0.80, 0.95)

    local cfg = GetConfig()
    bagFrame:SetPoint(cfg.bagPoint or "CENTER", UIParent, cfg.bagRelPoint or "CENTER", cfg.bagX or 0, cfg.bagY or 0)

    local title = bagFrame:CreateFontString(nil, "OVERLAY")
    title:SetFont(STANDARD_TEXT_FONT, 11, "OUTLINE")
    title:SetPoint("TOP", bagFrame, "TOP", 0, -5)
    title:SetText("Taschen")
    title:SetTextColor(0.92, 0.20, 1.00, 1)
    bagFrame.title = title

    local close = CreateFrame("Button", nil, bagFrame, "BackdropTemplate")
    close:SetSize(18, 18)
    close:SetPoint("TOPRIGHT", bagFrame, "TOPRIGHT", -4, -4)
    close:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        edgeSize = 1,
    })
    close:SetBackdropColor(0.02, 0.015, 0.025, 0.95)
    close:SetBackdropBorderColor(0.62, 0.12, 0.80, 0.95)
    close.text = close:CreateFontString(nil, "OVERLAY")
    close.text:SetFont(STANDARD_TEXT_FONT, 12, "OUTLINE")
    close.text:SetPoint("CENTER")
    close.text:SetText("x")
    close.text:SetTextColor(0.92, 0.20, 1.00, 1)
    close:SetScript("OnClick", function()
        HideBagFrame()
    end)
    bagFrame.closeButton = close

    local sort = CreateFrame("Button", nil, bagFrame, "BackdropTemplate")
    sort:SetSize(18, 18)
    sort:SetPoint("TOPRIGHT", close, "TOPLEFT", -4, 0)
    sort:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        edgeSize = 1,
    })
    sort:SetBackdropColor(0.02, 0.015, 0.025, 0.95)
    sort:SetBackdropBorderColor(0.62, 0.12, 0.80, 0.95)
    sort.icon = sort:CreateTexture(nil, "ARTWORK")
    sort.icon:SetPoint("TOPLEFT", sort, "TOPLEFT", 3, -3)
    sort.icon:SetPoint("BOTTOMRIGHT", sort, "BOTTOMRIGHT", -3, 3)
    sort.icon:SetAtlas("bags-button-autosort-up")
    sort:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine("Taschen sortieren")
        GameTooltip:AddLine("Klick: alle Taschen automatisch sortieren", 0.7, 0.7, 0.7)
        GameTooltip:Show()
    end)
    sort:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)
    sort:SetScript("OnClick", function()
        if C_Container and C_Container.SortBags then
            C_Container.SortBags()
        end
    end)
    bagFrame.sortButton = sort

    EnsureBagSlotButtons()

    toggleButton = CreateFrame("Button", "RexUIBagsToggleButton", UIParent)
    toggleButton:SetSize(1, 1)
    toggleButton:SetPoint("TOPLEFT", UIParent, "TOPLEFT", -10, 10)
    toggleButton:SetAlpha(0)
    toggleButton:RegisterForClicks("AnyUp")
    toggleButton:SetScript("OnClick", function()
        B:Toggle()
    end)
    toggleButton:Show()

    local searchBox = CreateFrame("EditBox", nil, bagFrame, "BackdropTemplate")
    searchBox:SetSize(160, 18)
    searchBox:SetPoint("TOPLEFT", bagFrame, "TOPLEFT", 10, -24)
    searchBox:SetAutoFocus(false)
    searchBox:SetFontObject(GameFontNormalSmall)
    searchBox:SetTextInsets(8, 8, 2, 2)
    searchBox:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        edgeSize = 1,
    })
    searchBox:SetBackdropColor(0.02, 0.015, 0.025, 0.95)
    searchBox:SetBackdropBorderColor(0.62, 0.12, 0.80, 0.95)
    searchBox:SetTextColor(0.9, 0.9, 0.9, 1)
    searchBox:SetScript("OnEscapePressed", function(self)
        self:SetText("")
        self:ClearFocus()
    end)
    searchBox:SetScript("OnTextChanged", function(self)
        searchText = self:GetText() or ""
        if B.UpdateLayout then
            B:UpdateLayout()
        end
    end)
    searchBox.placeholder = searchBox:CreateFontString(nil, "OVERLAY")
    searchBox.placeholder:SetFont(STANDARD_TEXT_FONT, 10)
    searchBox.placeholder:SetPoint("LEFT", searchBox, "LEFT", 8, 0)
    searchBox.placeholder:SetText("Suchen")
    searchBox.placeholder:SetTextColor(0.55, 0.55, 0.55, 1)
    searchBox:HookScript("OnTextChanged", function(self)
        searchBox.placeholder:SetShown((self:GetText() or "") == "")
    end)
    bagFrame.searchBox = searchBox

    local moneyText = bagFrame:CreateFontString(nil, "OVERLAY")
    moneyText:SetFont(STANDARD_TEXT_FONT, 11, "OUTLINE")
    moneyText:SetPoint("BOTTOMRIGHT", bagFrame, "BOTTOMRIGHT", -8, 6)
    moneyText:SetTextColor(1, 0.82, 0, 1)
    moneyText:SetText(GetMoneyText())
    bagFrame.moneyText = moneyText

    local durabilityText = bagFrame:CreateFontString(nil, "OVERLAY")
    durabilityText:SetFont(STANDARD_TEXT_FONT, 11, "OUTLINE")
    durabilityText:SetPoint("BOTTOMLEFT", bagFrame, "BOTTOMLEFT", 8, 6)
    durabilityText:SetTextColor(0.9, 0.9, 0.9, 1)
    durabilityText:SetText(GetDurabilityText())
    bagFrame.durabilityText = durabilityText

    bagFrame:Hide()

    eventFrame = CreateFrame("Frame")
    eventFrame:RegisterEvent("BAG_UPDATE")
    eventFrame:RegisterEvent("BAG_UPDATE_COOLDOWN")
    eventFrame:RegisterEvent("BANKFRAME_OPENED")
    eventFrame:RegisterEvent("BANKFRAME_CLOSED")
    eventFrame:RegisterEvent("ITEM_UNLOCKED")
    eventFrame:RegisterEvent("PLAYER_MONEY")
    eventFrame:RegisterEvent("UPDATE_INVENTORY_DURABILITY")
    eventFrame:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
    eventFrame:RegisterEvent("UPDATE_BINDINGS")
    eventFrame:RegisterEvent("PLAYER_REGEN_ENABLED")

    eventFrame:SetScript("OnEvent", function(_, event)
        if event == "UPDATE_BINDINGS" or event == "PLAYER_REGEN_ENABLED" then
            B:ApplyBindings()
        end

        if not bagFrame or not bagFrame:IsShown() then return end
        if InCombatLockdown() then return end
        B:UpdateLayout()
    end)

    SetupBlizzardHooks()
    InstallHooks()
    B:UpdateBagBar()
    B:ApplyBindings()

    if C_Timer and C_Timer.After then
        C_Timer.After(0, function()
            B:UpdateBagBar()
        end)
    end
end

local initFrame = CreateFrame("Frame")
initFrame:RegisterEvent("PLAYER_LOGIN")
initFrame:SetScript("OnEvent", function()
    initFrame:UnregisterAllEvents()
    if RexUI.Bags then
        RexUI.Bags:Initialize()
    end
end)
