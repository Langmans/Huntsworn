local _, ns = ...

-- Buying food at a vendor: when one opens that sells food the pet eats, enough of it to have the
-- page's number in the bags. The food with the most happiness a bite, of that the lowest level: the
-- cheapest that does. The bags' food that gives as much counts; Well Fed food does not, and is never
-- bought. No more than the hunter's money and free bag slots allow.

---@type Addon
local Addon = ns
local L = Addon.L
local M = Addon:GetModule("Feeding") --[[@as AddonFeeding]]

-- The vendor's food the client still has to load, by item ID.
---@type table<number, true>
local loading = {}
-- Whether a vendor is open whose food has not been bought yet.
local undecided = false

---The happiness a bite of the vendor's item gives the pet, and its level: 0 for what the pet does
---not eat or makes the hunter Well Fed. Nil while the client loads the item; then the vendor is
---looked at again.
---@param itemID number
---@param petLevel number
---@return number? bite
---@return number level
local function Judge(itemID, petLevel)
    if not Addon.C.PetInfo.CanPetEatItem(itemID) then return 0, 0 end
    local level = select(4, C_Item.GetItemInfo(itemID))
    if level then return M.MakesWellFed(itemID) and 0 or M.Bite(level, petLevel), level end
    if not loading[itemID] then
        loading[itemID] = true
        Addon.WhenItemLoaded(itemID, function()
            loading[itemID] = nil
            if undecided and M:IsEnabled() then M:BuyFood() end
        end)
    end
    return nil, 0
end

---The vendor's best food for the pet: its index in the vendor's list, item ID and happiness a bite.
---Nil when it sells none; `waiting` while some of it is still loading.
---@param petLevel number
---@return number? index
---@return number? itemID
---@return number bite
---@return boolean waiting
local function BestOnSale(petLevel)
    ---@type number?, number?, number?
    local index, itemID, lowest
    local best, waiting = 0, false
    for i = 1, GetMerchantNumItems() do
        local id = GetMerchantItemID(i)
        if id and Addon.VendorPrice(i) then
            local bite, level = Judge(id, petLevel)
            if not bite then
                waiting = true
            elseif bite > best or (bite > 0 and bite == best and level < lowest) then
                index, itemID, best, lowest = i, id, bite, level
            end
        end
    end
    return index, itemID, best, waiting
end

---How much of the bags' food gives at least `bite`, Well Fed food left out.
---@param bite number
---@return number
local function Carried(bite)
    local count = 0
    for _, food in ipairs(M:Foods()) do
        if food.bite >= bite and not food.wellFed then count = count + food.count end
    end
    return count
end

---The free slots of the ordinary bags; a quiver or an herb bag holds no food.
---@return number
local function FreeSlots()
    local slots = 0
    for bag = 0, NUM_BAG_SLOTS do
        local free, bagType = C_Container.GetContainerNumFreeSlots(bag)
        if bagType == 0 then slots = slots + free end
    end
    return slots
end

---Buys what the bags lack of the open vendor's best food, in whole bundles, and says so in chat.
function M:BuyFood()
    undecided = false
    local petLevel = UnitExists("pet") and UnitLevel("pet")
    if not petLevel then return end
    local index, itemID, bite, waiting = BestOnSale(petLevel)
    undecided = waiting
    if waiting or not index or not itemID then return end
    local price, bundle, available = Addon.VendorPrice(index)
    ---@cast price number
    ---@cast bundle number
    local need = math.ceil((self:Settings().keep - Carried(bite)) / bundle)
    if price > 0 then need = math.min(need, math.floor(GetMoney() / price)) end
    if available and available >= 0 then need = math.min(need, available) end
    local stack = select(8, C_Item.GetItemInfo(itemID)) or bundle
    local count = math.min(need, math.floor(FreeSlots() * stack / bundle)) * bundle
    if count <= 0 then return end
    Addon.BuyStacks(index, count, stack)
    self:Print(L.FEEDING_BOUGHT:format(count, C_Item.GetItemInfo(itemID)))
end

function M:MERCHANT_SHOW()
    if self:Settings().buy and Addon.KnowsSpell(M.FEED_PET) then self:BuyFood() end
end

function M:MERCHANT_CLOSED()
    undecided = false
end
