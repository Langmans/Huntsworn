local _, ns = ...

-- The hunter's aspect as combat starts: a toast when it is the Cheetah or the Pack, with which
-- every hit dazes, and one when there is none. Each goes once an aspect to fight in is cast.
--
-- WoW: Forever hides the hunter's own buffs in combat, so the aspect is read from them out of
-- combat, at every change, and in combat follows the hunter's casts. An addon cannot switch the
-- aspect; the HuntswornAspect macro (made from the page) does, on the player's key.

---@type Addon
local Addon = ns
local L = Addon.L

---@type AddonAspects
local M = Addon:NewModule("Aspects")
M.title = L.ASPECTS_TITLE
M.description = L.ASPECTS_DESC
M.toastTypes = { daze = L.ASPECTS_TOASTTYPE_DAZE, missing = L.ASPECTS_TOASTTYPE_MISSING }
M.defaults = { profile = { daze = true, missing = true } }

local QUIET = 300 -- seconds between two toasts about a missing aspect
local QUESTION_MARK = 134400 -- the icon a macro gets when #showtooltip picks the spell's own

-- Every aspect with its ranks' spell IDs. The Viper is Burning Crusade's and Season of
-- Discovery's, the Falcon the latter's.
---@type table<string, number[]>
local RANKS = {
    hawk = { 13165, 14318, 14319, 14320, 14321, 14322, 25296, 27044 },
    monkey = { 13163 },
    cheetah = { 5118 },
    pack = { 13159 },
    beast = { 13161 },
    wild = { 20043, 20190, 27045 },
    viper = { 34074, 415423 },
    falcon = { 469145 },
}
-- The aspects a hit dazes in.
local RUNNING = { cheetah = true, pack = true }
-- What to fight in, the best first.
local FIGHTING = { "hawk", "monkey" }

---@type table<number, string>
local byID = {}
for aspect, ranks in pairs(RANKS) do
    for _, id in ipairs(ranks) do
        byID[id] = aspect
    end
end

---The settings of the profile in use.
---@return AddonAspectsSettings
function M:Settings()
    return self.db.profile --[[@as AddonAspectsSettings]]
end

---An aspect's name, as the client calls it; nil when the client does not have it.
---@param aspect string
---@return string?
local function Name(aspect)
    return (Addon.SpellInfo(RANKS[aspect][1]))
end

---Whether the hunter knows any rank of an aspect.
---@param aspect string
---@return boolean
local function Knows(aspect)
    for _, id in ipairs(RANKS[aspect]) do
        if Addon.KnowsSpell(id) then return true end
    end
    return false
end

---The aspect to fight in: the hawk, else the monkey; nil for a hunter who knows neither.
---@return string?
local function ToFightIn()
    for _, aspect in ipairs(FIGHTING) do
        if Knows(aspect) and Name(aspect) then return aspect end
    end
end

---Reads which aspect of the hunter's own is on; false for none. What was known stays while the
---client hides the buffs. Another hunter's Aspect of the Pack is not this one's to switch.
function M:Read()
    if C_Secrets and C_Secrets.ShouldAurasBeSecret() then return end
    self.aspect = false
    for aspect in pairs(RANKS) do
        local name = Name(aspect)
        local aura = name and C_UnitAuras.GetAuraDataBySpellName("player", name, "HELPFUL")
        if aura and (not aura.sourceUnit or aura.sourceUnit == "player") then self.aspect = aspect end
    end
end

---Takes away the toasts an aspect answers.
function M:Settle()
    if not RUNNING[self.aspect] then Addon:DropToast("Aspects:daze") end
    if self.aspect then Addon:DropToast("Aspects:missing") end
end

---The toast for `kind`.
---@param kind "daze"|"missing"
---@param better string? the aspect to switch to
---@return AddonToastInfo
function M:Toast(kind, better)
    local on = kind == "daze"
    local shown = on and self.aspect or better --[[@as string]]
    local _, icon = Addon.SpellInfo(RANKS[shown][1])
    return {
        key = "Aspects:" .. kind,
        type = "Aspects:" .. kind,
        source = self.title,
        title = on and L.ASPECTS_TOAST_DAZE:format(Name(shown)) or L.ASPECTS_TOAST_MISSING,
        text = on and L.ASPECTS_REASON_DAZE or L.ASPECTS_REASON_MISSING,
        hint = better and L.ASPECTS_HINT:format(Name(better)) or nil,
        icon = icon,
    }
end

---Combat starts: HUNTSWORN_ASPECT_AT_PULL for other addons when the aspect is a running one or
---there is none, and its toast. Without an aspect to fight in there is none to miss.
function M:PLAYER_REGEN_DISABLED()
    self:Read()
    local better = ToFightIn()
    ---@type "daze"|"missing"|nil
    local state
    if RUNNING[self.aspect] then
        state = "daze"
    elseif self.aspect == false and better then
        state = "missing"
    end
    if not state then return end
    Addon:SendMessage(Addon.messages.aspectAtPull, { module = self:GetName(), state = state })
    if not self:Settings()[state] then return end
    if state == "missing" then
        if self.toldMissing and GetTime() - self.toldMissing < QUIET then return end
        self.toldMissing = GetTime()
    end
    Addon:ShowToast(self:Toast(state, better))
end

-- The fight is over: a running aspect is fine again.
function M:PLAYER_REGEN_ENABLED()
    Addon:DropToasts("Aspects:")
end

---@param _ string the event
---@param unit string
function M:UNIT_AURA(_, unit)
    if unit ~= "player" then return end
    self:Read()
    self:Settle()
end

---An aspect the hunter cast is the one that is on.
---@param _ string the event
---@param unit string
---@param castGUID GameValue
---@param spellID GameValue
function M:UNIT_SPELLCAST_SUCCEEDED(_, unit, castGUID, spellID)
    if unit ~= "player" or not Addon.Readable(spellID) then return end
    local aspect = byID[spellID]
    if not aspect then return end
    self.aspect = aspect
    self:Settle()
end

-- The macro: "!" keeps a second press from switching the aspect off again.
---@return AddonMacro[]
function M:Macros()
    local fight, run = Name(ToFightIn() or "hawk"), Name("cheetah")
    if not fight or not run then return {} end
    return {
        {
            name = Addon.Global("Aspect"),
            icon = QUESTION_MARK,
            body = ("#showtooltip\n/cast [combat] !%s; !%s"):format(fight, run),
            desc = L.ASPECTS_MACRO:format(fight, run),
        },
    }
end

function M:OnEnable()
    local _, class = UnitClass("player")
    if class ~= "HUNTER" then return end
    self:RegisterEvent("PLAYER_REGEN_DISABLED")
    self:RegisterEvent("PLAYER_REGEN_ENABLED")
    self:RegisterEvent("UNIT_AURA")
    self:RegisterEvent("UNIT_SPELLCAST_SUCCEEDED")
    self:Read()
end

-- AceEvent drops the events by itself.
function M:OnDisable()
    Addon:DropToasts("Aspects:")
    self.aspect = nil
end
