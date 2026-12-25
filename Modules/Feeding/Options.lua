local _, ns = ...

-- Feeding's page in the settings window (Huntsworn > Feeding): a switch per toast, buying at a
-- vendor, and the button's place back beside the pet frame.

---@type Addon
local Addon = ns
local L = Addon.L
local M = Addon:GetModule("Feeding") --[[@as AddonFeeding]]

---A toggle for one setting.
---@param key "content"|"unhappy"|"noFood"|"buy"
---@param name string
---@param order number
---@param desc string?
---@return table
local function Toggle(key, name, order, desc)
    local get, set = Addon:Setting(M, key)
    return { type = "toggle", name = name, desc = desc, order = order, width = "full", get = get, set = set }
end

---@return table
function M:GetOptions()
    local keepGet, keepSet = Addon:Setting(M, "keep")
    return {
        args = {
            content = Toggle("content", L.FEEDING_OPTION_CONTENT, 1),
            unhappy = Toggle("unhappy", L.FEEDING_OPTION_UNHAPPY, 2),
            noFood = Toggle("noFood", L.FEEDING_OPTION_NOFOOD, 3),
            buy = Toggle("buy", L.FEEDING_OPTION_BUY, 4, L.FEEDING_OPTION_BUY_DESC),
            keep = {
                type = "range",
                name = L.FEEDING_OPTION_KEEP,
                desc = L.FEEDING_OPTION_KEEP_DESC,
                order = 5,
                min = 5,
                max = 100,
                step = 5,
                get = keepGet,
                set = keepSet,
            },
            resetPosition = {
                type = "execute",
                name = L.FEEDING_OPTION_RESET,
                order = 6,
                func = function()
                    M:Settings().position = nil
                    M:PlaceButton()
                end,
            },
        },
    }
end
