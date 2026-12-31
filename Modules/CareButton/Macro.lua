local _, ns = ...

-- The HuntswornCare macro: `#showtooltip` and the button's own `/use` line, so it casts what the
-- button casts without going through it. Huntsworn makes it once per character (Core\Macro.lua). Its
-- cast line follows the button: macro conditions cannot see a dead pet whose body is gone, so the
-- line is rewritten whenever `petdead` changes, and when the macros change. The player's own lines
-- stay.

---@type Addon
local Addon = ns
local M = Addon:GetModule("CareButton") --[[@as AddonCareButton]]

local macro = Addon:NewMacro(M, {
    name = "Care",
    head = "#showtooltip",
    -- Left as it is for a hunter without Call Pet: all characters may share it, and a line without
    -- spells is not known as the module's again.
    Text = function()
        return Addon.KnowsSpell(M.CALL_PET) and M:MacroText(M:PetDead())
    end,
    ---The same line with /cast does the same, so it counts as its own too.
    ---@param line string
    ---@return boolean
    Ours = function(line)
        return M:IsCareLine((line:gsub("^/cast ", "/use ")))
    end,
    desc = Addon.L.CAREBUTTON_MACRO,
})

---Rewrites the macro's cast line when it no longer matches the button; after combat when in it.
function M:UpdateMacro()
    macro:Update()
end
