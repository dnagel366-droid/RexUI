-- ============================================================
-- RexUI_ActionBars\Cooldowns.lua
-- FX/Cooldown Manager fuer RexUI ActionButtons.
-- ============================================================

local AddOnName, ns = ...
local RexUI = _G["RexUI"] or ns.RexUI

local AB = RexUI and RexUI.ActionBars
if not AB then return end

AB.Cooldowns = AB.Cooldowns or {}
local CD = AB.Cooldowns

local function getSpellName(spellID)
    if not spellID then return nil end

    if C_Spell and C_Spell.GetSpellInfo then
        local info = C_Spell.GetSpellInfo(spellID)
        return info and info.name
    end

    if GetSpellInfo then
        return GetSpellInfo(spellID)
    end
end

local function getItemName(itemID)
    if not itemID then return nil end

    if C_Item and C_Item.GetItemInfo then
        local itemName = C_Item.GetItemInfo(itemID)
        return itemName
    end

    if GetItemInfo then
        return GetItemInfo(itemID)
    end
end

local function getActionSpell(slot)
    if C_ActionBar and C_ActionBar.GetSpell then
        local ok, spellID = pcall(C_ActionBar.GetSpell, slot)
        if ok and spellID then return spellID end
    end

    if GetActionSpell then
        local ok, spellID = pcall(GetActionSpell, slot)
        if ok and spellID then return spellID end
    end
end

local function actionHasMountName(id, castName)
    if not id or not castName or not C_MountJournal then return false end

    if C_MountJournal.GetMountInfoByID then
        local ok, name, spellID = pcall(C_MountJournal.GetMountInfoByID, id)
        if ok and name == castName then return true end
    end

    if C_MountJournal.GetMountInfoBySpellID then
        local ok, name = pcall(C_MountJournal.GetMountInfoBySpellID, id)
        if ok and name == castName then return true end
    end

    return false
end
local function getActiveCastInfo()
    local name, _, _, startMS, endMS, _, _, _, spellID = UnitCastingInfo("player")
    if not name then
        name, _, _, startMS, endMS, _, _, spellID = UnitChannelInfo("player")
    end

    if not name or not startMS or not endMS or endMS <= startMS then
        return nil
    end

    return name, startMS / 1000, (endMS - startMS) / 1000, spellID
end

local function actionMatchesCast(slot, castName, castSpellID)
    if not slot or not castName then return false end

    local actionSpell = getActionSpell(slot)
    if actionSpell then
        if castSpellID and actionSpell == castSpellID then return true end
        if getSpellName(actionSpell) == castName then return true end
        if actionHasMountName(actionSpell, castName) then return true end
    end

    local actionType, id, subType = GetActionInfo(slot)
    if actionType == "spell" then
        if castSpellID and id == castSpellID then return true end
        if getSpellName(id) == castName then return true end
        return actionHasMountName(id, castName)
    elseif actionType == "item" then
        return getItemName(id) == castName
    elseif actionType == "macro" then
        if GetMacroSpell then
            local macroSpell = GetMacroSpell(id)
            if macroSpell then
                if castSpellID and macroSpell == castSpellID then return true end
                if getSpellName(macroSpell) == castName then return true end
                if actionHasMountName(macroSpell, castName) then return true end
            end
        end

        if GetMacroItem then
            local macroItem = GetMacroItem(id)
            if macroItem and getItemName(macroItem) == castName then
                return true
            end
        end
    elseif actionType == "companion" or actionType == "mount" then
        if castSpellID and id == castSpellID then return true end
        if getSpellName(id) == castName then return true end
        return actionHasMountName(id, castName)
    end

    local actionText = GetActionText and GetActionText(slot)
    return actionText == castName
end

local function asText(value)
    if value == nil then return "nil" end
    return tostring(value)
end

function CD:SetDebug(enabled)
    self.debug = enabled and true or false
end

function CD:IsDebugEnabled()
    return self.debug == true
end

function CD:DebugCastSnapshot()
    if not self:IsDebugEnabled() then return end

    local castName, castStart, castDuration, castSpellID = getActiveCastInfo()
    if not castName then
        print("|cff4cc9ff[RexUI CastDebug]|r kein aktiver Cast")
        return
    end

    print("|cff4cc9ff[RexUI CastDebug]|r Cast=" .. asText(castName) .. " spellID=" .. asText(castSpellID) .. " duration=" .. asText(castDuration))

    for slot, btn in pairs(AB.Buttons or {}) do
        if btn and btn.slot and HasAction and HasAction(btn.slot) then
            local actionType, id, subType = GetActionInfo(btn.slot)
            local actionSpell = getActionSpell(btn.slot)
            local actionText = GetActionText and GetActionText(btn.slot)
            local matched = actionMatchesCast(btn.slot, castName, castSpellID)

            if matched or actionType == "item" or actionType == "macro" or actionType == "mount" or actionType == "companion" then
                print("|cff4cc9ff[RexUI CastDebug]|r slot=" .. asText(btn.slot)
                    .. " bar=" .. asText(btn.rexBarKey)
                    .. " type=" .. asText(actionType)
                    .. " id=" .. asText(id)
                    .. " sub=" .. asText(subType)
                    .. " actionSpell=" .. asText(actionSpell)
                    .. " text=" .. asText(actionText)
                    .. " match=" .. asText(matched))
            end
        end
    end
end

function CD:UpdateAllForCast()
    self:UpdateAll()
    self:DebugCastSnapshot()

    C_Timer.After(0, function()
        if AB.Cooldowns then
            AB.Cooldowns:UpdateAll()
            AB.Cooldowns:DebugCastSnapshot()
        end
    end)

    C_Timer.After(0.05, function()
        if AB.Cooldowns then
            AB.Cooldowns:UpdateAll()
        end
    end)
end

local function getCooldownInfo(slot)
    if C_ActionBar and C_ActionBar.GetActionCooldown then
        local ok, info = pcall(C_ActionBar.GetActionCooldown, slot)
        if ok then
            return info
        end
    end

    if GetActionCooldown then
        local ok, startTime, duration, isActive, modRate = pcall(GetActionCooldown, slot)
        if ok then
            return {
                startTime = startTime,
                duration = duration,
                isActive = isActive,
                modRate = modRate,
            }
        end
    end
end

local function getCooldownDurationObject(slot)
    if C_ActionBar and C_ActionBar.GetActionCooldownDuration then
        local ok, durationObject = pcall(C_ActionBar.GetActionCooldownDuration, slot)
        if ok then
            return durationObject
        end
    end
end

local function getChargeInfo(slot)
    if C_ActionBar and C_ActionBar.GetActionCharges then
        local ok, info = pcall(C_ActionBar.GetActionCharges, slot)
        if ok then
            return info
        end
    end
end

local function getChargeDurationObject(slot)
    if C_ActionBar and C_ActionBar.GetActionChargeDuration then
        local ok, durationObject = pcall(C_ActionBar.GetActionChargeDuration, slot)
        if ok then
            return durationObject
        end
    end
end

local function clearCooldown(cooldown)
    if not cooldown then return end

    if cooldown.SetDrawSwipe then
        pcall(cooldown.SetDrawSwipe, cooldown, false)
    end
    if cooldown.SetDrawBling then
        pcall(cooldown.SetDrawBling, cooldown, false)
    end

    if cooldown.Clear then
        pcall(cooldown.Clear, cooldown)
    else
        pcall(cooldown.SetCooldown, cooldown, 0, 0)
    end
end

local function setCooldownSwipe(cooldown, shown, bling)
    if not cooldown then return end

    if cooldown.SetDrawSwipe then
        pcall(cooldown.SetDrawSwipe, cooldown, shown == true)
    end
    if cooldown.SetDrawBling then
        pcall(cooldown.SetDrawBling, cooldown, bling == true)
    end
end

local function hasPlainDuration(info)
    if not info or not info.duration or not info.startTime then return false end

    local ok, active = pcall(function()
        return info.duration > 0
    end)

    return ok and active == true
end

local function isActiveCooldown(info)
    if not info then return false end
    if info.isActive == true then return true end
    return hasPlainDuration(info)
end

function CD:Create(btn)
    if not btn then return end

    local cd = btn.cooldown
    if cd then
        cd:ClearAllPoints()
        cd:SetAllPoints(btn.icon or btn)
        cd:SetDrawEdge(false)
        cd:SetDrawSwipe(true)
        cd:SetDrawBling(true)
        cd:SetSwipeColor(0, 0, 0, 0.78)
        cd:SetFrameLevel(btn:GetFrameLevel() + 1)
        if cd.SetHideCountdownNumbers then
            cd:SetHideCountdownNumbers(false)
        end
    else
        cd = CreateFrame(
            "Cooldown",
            btn:GetName() and (btn:GetName() .. "Cooldown") or nil,
            btn,
            "CooldownFrameTemplate"
        )

        cd:SetAllPoints(btn.icon or btn)
        cd:SetDrawEdge(false)
        cd:SetDrawSwipe(true)
        cd:SetDrawBling(true)
        cd:SetSwipeColor(0, 0, 0, 0.78)
        cd:SetFrameLevel(btn:GetFrameLevel() + 1)

        if cd.SetHideCountdownNumbers then
            cd:SetHideCountdownNumbers(false)
        end

        btn.cooldown = cd
    end

    if not btn.chargeCooldown then
        local chargeCooldown = CreateFrame(
            "Cooldown",
            btn:GetName() and (btn:GetName() .. "ChargeCooldown") or nil,
            btn,
            "CooldownFrameTemplate"
        )

        chargeCooldown:SetAllPoints(btn.icon or btn)
        chargeCooldown:SetDrawEdge(false)
        chargeCooldown:SetDrawSwipe(true)
        chargeCooldown:SetDrawBling(false)
        chargeCooldown:SetSwipeColor(0, 0, 0, 0.50)
        chargeCooldown:SetFrameLevel(btn:GetFrameLevel() + 2)

        if chargeCooldown.SetHideCountdownNumbers then
            chargeCooldown:SetHideCountdownNumbers(false)
        end

        btn.chargeCooldown = chargeCooldown
    end
end

function CD:Style(btn, cfg)
    if not btn or not btn.cooldown then return end

    btn.cooldown:ClearAllPoints()
    btn.cooldown:SetAllPoints(btn.icon or btn)
    btn.cooldown:SetDrawEdge(cfg.showCooldownEdge == true)
    btn.cooldown:SetDrawSwipe(cfg.showCooldownSwipe ~= false)
    btn.cooldown:SetDrawBling(cfg.showCooldownSwipe ~= false)
    btn.cooldown:SetSwipeColor(0, 0, 0, cfg.cooldownSwipeAlpha or 0.78)
    btn.cooldown:SetFrameLevel(btn:GetFrameLevel() + 1)

    if btn.cooldown.SetHideCountdownNumbers then
        btn.cooldown:SetHideCountdownNumbers(cfg.showCooldownText == false)
    end

    if btn.chargeCooldown then
        btn.chargeCooldown:ClearAllPoints()
        btn.chargeCooldown:SetAllPoints(btn.icon or btn)
        btn.chargeCooldown:SetDrawEdge(cfg.showCooldownEdge == true)
        btn.chargeCooldown:SetDrawSwipe(cfg.showCooldownSwipe ~= false)
        btn.chargeCooldown:SetDrawBling(false)
        btn.chargeCooldown:SetSwipeColor(0, 0, 0, math.min((cfg.cooldownSwipeAlpha or 0.78), 0.55))
        btn.chargeCooldown:SetFrameLevel(btn:GetFrameLevel() + 2)

        if btn.chargeCooldown.SetHideCountdownNumbers then
            btn.chargeCooldown:SetHideCountdownNumbers(cfg.showCooldownText == false)
        end
    end
end


local function getSpellCastTime(spellID)
    if not spellID then return nil end

    if C_Spell and C_Spell.GetSpellInfo then
        local info = C_Spell.GetSpellInfo(spellID)
        if info and info.castTime and info.castTime > 0 then
            return info.castTime / 1000
        end
    end

    if GetSpellInfo then
        local _, _, _, castMS = GetSpellInfo(spellID)
        if castMS and castMS > 0 then
            return castMS / 1000
        end
    end
end

local function getItemSpell(itemID)
    if not itemID then return nil end

    if C_Item and C_Item.GetItemSpell then
        local spellName, spellID = C_Item.GetItemSpell(itemID)
        return spellID, spellName
    end

    if GetItemSpell then
        local spellName, spellID = GetItemSpell(itemID)
        return spellID, spellName
    end
end

local function getMountSpell(id)
    if not id or not C_MountJournal then return nil end

    if C_MountJournal.GetMountInfoByID then
        local ok, name, spellID = pcall(C_MountJournal.GetMountInfoByID, id)
        if ok then return spellID, name end
    end

    return nil
end

function CD:StartActionCast(btn)
    if not btn or not btn.slot or not btn.cooldown then return end

    local castName, castStart, castDuration, castSpellID = getActiveCastInfo()
    if castName and actionMatchesCast(btn.slot, castName, castSpellID) then
        pcall(btn.cooldown.SetCooldown, btn.cooldown, castStart, castDuration)
        return true
    end

    local actionType, id = GetActionInfo(btn.slot)
    local spellID = getActionSpell(btn.slot)

    if not spellID then
        if actionType == "item" then
            spellID = getItemSpell(id)
        elseif actionType == "macro" then
            if GetMacroSpell then
                spellID = GetMacroSpell(id)
            end
            if not spellID and GetMacroItem then
                local macroItem = GetMacroItem(id)
                spellID = getItemSpell(macroItem)
            end
        elseif actionType == "mount" or actionType == "companion" then
            spellID = getMountSpell(id)
        elseif actionType == "spell" then
            spellID = id
        end
    end

    local duration = getSpellCastTime(spellID)
    if duration and duration > 0 then
        pcall(btn.cooldown.SetCooldown, btn.cooldown, GetTime(), duration)
        return true
    end
end
function CD:Update(btn)
    if not btn or not btn.slot or not btn.cooldown then return end

    local castName, castStart, castDuration, castSpellID = getActiveCastInfo()
    if castName and actionMatchesCast(btn.slot, castName, castSpellID) then
        pcall(btn.cooldown.SetCooldown, btn.cooldown, castStart, castDuration)
        clearCooldown(btn.chargeCooldown)
        return
    end

    local info = getCooldownInfo(btn.slot)
    local durationObject = getCooldownDurationObject(btn.slot)

    if durationObject and isActiveCooldown(info) and btn.cooldown.SetCooldownFromDurationObject then
        local showSwipe = not (info and info.isOnGCD == true)

        local ok = pcall(btn.cooldown.SetCooldownFromDurationObject, btn.cooldown, durationObject)
        if not ok then
            clearCooldown(btn.cooldown)
        else
            setCooldownSwipe(btn.cooldown, showSwipe, showSwipe)
        end
    elseif hasPlainDuration(info) then
        local showSwipe = not (info and info.isOnGCD == true)
        local st, dur = info.startTime, info.duration
        if type(st) == "number" and type(dur) == "number" then
            pcall(btn.cooldown.SetCooldown, btn.cooldown, st, dur)
        else
            clearCooldown(btn.cooldown)
        end
        setCooldownSwipe(btn.cooldown, showSwipe, showSwipe)
    elseif isActiveCooldown(info) then
        setCooldownSwipe(btn.cooldown, not (info and info.isOnGCD == true), not (info and info.isOnGCD == true))
    else
        clearCooldown(btn.cooldown)
    end

    if btn.icon and info then
        btn.icon:SetDesaturated((isActiveCooldown(info) and info.isOnGCD == false) or false)
    end

    local chargeInfo = getChargeInfo(btn.slot)
    if chargeInfo and chargeInfo.maxCharges and chargeInfo.maxCharges > 1 then
        local chargeDurationObject = getChargeDurationObject(btn.slot)
        if chargeDurationObject and isActiveCooldown(chargeInfo) and btn.chargeCooldown and btn.chargeCooldown.SetCooldownFromDurationObject then
            local ok = pcall(btn.chargeCooldown.SetCooldownFromDurationObject, btn.chargeCooldown, chargeDurationObject)
            if not ok then
                clearCooldown(btn.chargeCooldown)
            else
                setCooldownSwipe(btn.chargeCooldown, true, false)
            end
        elseif hasPlainDuration(chargeInfo) and btn.chargeCooldown then
            local st, dur = chargeInfo.startTime, chargeInfo.duration
            if type(st) == "number" and type(dur) == "number" then
                pcall(btn.chargeCooldown.SetCooldown, btn.chargeCooldown, st, dur)
            else
                clearCooldown(btn.chargeCooldown)
            end
            setCooldownSwipe(btn.chargeCooldown, true, false)
        elseif isActiveCooldown(chargeInfo) then
            setCooldownSwipe(btn.chargeCooldown, true, false)
        else
            clearCooldown(btn.chargeCooldown)
        end
    else
        clearCooldown(btn.chargeCooldown)
    end
end

function CD:UpdateAll()
    for _, btn in pairs(AB.Buttons or {}) do
        self:Update(btn)
    end
end



