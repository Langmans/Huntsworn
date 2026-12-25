local _, ns = ...

-- Aspect Check's page in the settings window (Huntsworn > Aspect Check): a switch per toast, and the
-- macro.

---@type Addon
local Addon = ns
local L = Addon.L
local M = Addon:GetModule("Aspects") --[[@as AddonAspects]]

---@return table
function M:GetOptions()
    local dazeGet, dazeSet = Addon:Setting(M, "daze")
    local missingGet, missingSet = Addon:Setting(M, "missing")
    return {
        args = {
            daze = {
                type = "toggle",
                name = L.ASPECTS_OPTION_DAZE,
                order = 1,
                width = "full",
                get = dazeGet,
                set = dazeSet,
            },
            missing = {
                type = "toggle",
                name = L.ASPECTS_OPTION_MISSING,
                desc = L.ASPECTS_OPTION_MISSING_DESC,
                order = 2,
                width = "full",
                get = missingGet,
                set = missingSet,
            },
            macro = {
                type = "execute",
                name = L.ASPECTS_OPTION_MACRO,
                desc = L.ASPECTS_OPTION_MACRO_DESC,
                order = 3,
                func = function()
                    Addon:CreateMacros(M, true)
                end,
            },
        },
    }
end
