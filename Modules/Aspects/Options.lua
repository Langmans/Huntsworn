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
    local atPullGet, atPullSet = Addon:Setting(M, "dazeAtPull")
    local missingGet, missingSet = Addon:Setting(M, "missing")
    return {
        args = {
            daze = {
                type = "toggle",
                name = L.ASPECTS_OPTION_DAZE,
                desc = L.ASPECTS_OPTION_DAZE_DESC,
                order = 1,
                width = "full",
                get = dazeGet,
                set = dazeSet,
            },
            dazeAtPull = {
                type = "toggle",
                name = L.ASPECTS_OPTION_AT_PULL,
                desc = L.ASPECTS_OPTION_AT_PULL_DESC,
                order = 2,
                width = "full",
                disabled = function()
                    return not M:Settings().daze
                end,
                get = atPullGet,
                set = atPullSet,
            },
            missing = {
                type = "toggle",
                name = L.ASPECTS_OPTION_MISSING,
                desc = L.ASPECTS_OPTION_MISSING_DESC,
                order = 3,
                width = "full",
                get = missingGet,
                set = missingSet,
            },
            macro = {
                type = "execute",
                name = L.ASPECTS_OPTION_MACRO,
                desc = L.ASPECTS_OPTION_MACRO_DESC,
                order = 4,
                func = function()
                    Addon:CreateMacros(M, true)
                end,
            },
        },
    }
end
