-- ============================================================
-- RexUI_Comfort – SellJunk.lua
-- Graue Gegenstände automatisch verkaufen
-- ============================================================

local ADDON_NAME, ns = ...

local RexUI =
    ns.RexUI

if not RexUI
or not RexUI.Comfort then
    return
end

local Comfort =
    RexUI.Comfort
-- ------------------------------------------------------------
-- LOKALE VARIABLEN
-- ------------------------------------------------------------

local SellJunk = CreateFrame("Frame")

-- ------------------------------------------------------------
-- PROFIL
-- ------------------------------------------------------------

local function IsEnabled()

    local profile = Comfort:GetProfile()
    if not profile then return false end

    return profile.sellJunk == true
end

-- ------------------------------------------------------------
-- VERKAUF
-- ------------------------------------------------------------

local function SellItems()

    if not IsEnabled() then
        return
    end

    local totalValue = 0

    for bag = 0, 4 do
        local numSlots = C_Container.GetContainerNumSlots(bag)

        for slot = 1, numSlots do

            local itemLink = C_Container.GetContainerItemLink(bag, slot)

            if itemLink then

                local _, _, quality, _, _, _, _, _, _, _, itemPrice = GetItemInfo(itemLink)

                if quality == 0 and itemPrice and itemPrice > 0 then

                    local itemInfo = C_Container.GetContainerItemInfo(bag, slot)

                    if itemInfo and itemInfo.stackCount then
                        totalValue = totalValue + (itemPrice * itemInfo.stackCount)
                    end

                    C_Container.UseContainerItem(bag, slot)
                end
            end
        end
    end

    if totalValue > 0 then

        local gold = math.floor(totalValue / 10000)
        local silver = math.floor((totalValue % 10000) / 100)

        RexUI:PrintMessage(
            "Graue Gegenstände verkauft für "
            .. gold .. "g "
            .. silver .. "s."
        )
    end
end

-- ------------------------------------------------------------
-- EVENTS
-- ------------------------------------------------------------

SellJunk:RegisterEvent("MERCHANT_SHOW")

SellJunk:SetScript("OnEvent", function()
    SellItems()
end)

-- ------------------------------------------------------------
-- REGISTRIERUNG
-- ------------------------------------------------------------

Comfort:RegisterModule("SellJunk", SellJunk)