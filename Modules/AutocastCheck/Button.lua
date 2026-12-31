local _, ns = ...

-- The key that sets Growl and Cower as fits. Only a macro or a secure button the player presses may
-- change autocast, so this is a secure button whose macro text always holds the two lines for what
-- fits now; the module rewrites them outside combat (a secure button cannot change in it). The
-- HuntswornAutocast macro, for an action bar, holds the same two lines itself: a /click from a
-- macro runs no macro text (a macro inside a macro), so it is kept in step the same way. Only its
-- /petautocaston and /petautocastoff lines (or an old /click of this button) are rewritten; the
-- player's own lines stay, and a macro with none of ours is left alone.

---@type Addon
local Addon = ns
local L = Addon.L
local M = Addon:GetModule("AutocastCheck") --[[@as AddonAutocastCheck]]

local CLICK = "/click " .. Addon.Global("AutocastButton")
local BEAST_TRAINING_ICON = 132162 -- Ability_Hunter_BeastTraining

local button = CreateFrame("Button", Addon.Global("AutocastButton"), UIParent, "SecureActionButtonTemplate")
button:RegisterForClicks("AnyUp", "AnyDown")
-- The ability the button's lines put on autocast, nil while it has none; and whether they put the
-- other one on too (Cower while learning it).
---@type ("growl"|"cower")?, boolean
local on, both = nil, false

local macro = Addon:NewMacro(M, {
    name = "Autocast",
    icon = BEAST_TRAINING_ICON,
    Text = function()
        return M:WantedLines()
    end,
    ---@param line string
    ---@return boolean
    Ours = function(line)
        local lower = line:lower()
        return lower:find("^/petautocaston ") ~= nil or lower:find("^/petautocastoff ") ~= nil or line == CLICK
    end,
    desc = L.AUTOCAST_MACRO_AUTOCAST,
})

---Puts the lines for what fits now on the button and in the macro, or takes them off the button
---while the module is off or the character is no hunter; after combat when in it.
function M:ApplyButton()
    Addon:OutOfCombat("AutocastCheck:button", function()
        local _, class = UnitClass("player")
        if self:IsEnabled() and class == "HUNTER" then
            on, both = (self:Wanted()), self:LearningCower()
            -- On the key's release, as a key binding's click comes.
            button:SetAttribute("useOnKeyDown", false)
            button:SetAttribute("type", "macro")
            button:SetAttribute("macrotext", self:WantedLines())
            macro:Update()
        else
            on, both = nil, false
            button:SetAttribute("type", nil)
            button:SetAttribute("macrotext", nil)
        end
    end)
end

-- The lines change autocast without a word; this says what they set. After the secure click, on
-- the release only: that is when the lines run.
---@param _ Button
---@param _mouse string
---@param down boolean
button:HookScript("OnClick", function(_, _mouse, down)
    if down or not on then return end
    local other = on == "growl" and "cower" or "growl"
    M:Print((both and L.AUTOCAST_SET_BOTH or L.AUTOCAST_SET):format(M.Spell(M.SPELLS[on]), M.Spell(M.SPELLS[other])))
end)

_G["BINDING_NAME_CLICK " .. Addon.Global("AutocastButton") .. ":LeftButton"] = L.AUTOCAST_BINDING
