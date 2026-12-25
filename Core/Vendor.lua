local _, ns = ...

-- Buying at an open vendor, for the modules that do (Ammo, Feeding).

---@type Addon
local Addon = ns

---What the vendor asks for its item at `index`; nil for one the hunter cannot buy for gold: a
---reputation it does not reach (Burning Crusade's Warden's Arrow), or a price in tokens (Halaa's
---ammo). WoW: Forever gives the item as a table; the classic clients as GetMerchantItemInfo's
---returns.
---@param index number
---@return number? price in copper, for one bundle
---@return number? bundle how many come at once
---@return number? available how many the vendor has; -1 without a limit
function Addon.VendorPrice(index)
    if C_MerchantFrame and C_MerchantFrame.GetItemInfo then
        local info = C_MerchantFrame.GetItemInfo(index)
        if not info or not info.isPurchasable or info.hasExtendedCost then return nil end
        return info.price, info.stackCount, info.numAvailable
    end
    ---@diagnostic disable-next-line: wrong-flavor-api
    local _, _, price, bundle, available, purchasable, _, extendedCost = GetMerchantItemInfo(index)
    if purchasable == false or extendedCost then return nil end
    return price, bundle, available
end

---Buys `count` of the vendor's item at `index`, a stack at a time.
---@param index number
---@param count number
---@param stack number
function Addon.BuyStacks(index, count, stack)
    while count > 0 do
        local quantity = math.min(count, stack)
        BuyMerchantItem(index, quantity)
        count = count - quantity
    end
end
